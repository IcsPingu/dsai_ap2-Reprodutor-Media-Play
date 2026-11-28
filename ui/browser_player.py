"""Browser owns timing, transport and queue completion; Python supplies media."""

import base64
from pathlib import Path
import streamlit as st
import streamlit.components.v1 as components
from core.audio_formats import audio_mime_type
from core.library import resolve_filepath
from core.sources import is_local_track
from core.user_storage import user_directory, select_user
from core.listening_history import history_state, record_confirmation
from core.lyrics import track_lyrics
from core.audio_settings import load_audio_settings, replaygain_db, track_gain

_component = components.declare_component("media_play_browser", path=str(Path(__file__).parent / "browser_player"))


TRANSPORT_KEY = "browser_transport"
HISTORY_MENU = "📊 Histórico"


def _mime(track, path):
    # Episódios de podcast podem ser M4A/OGG, fora dos formatos da biblioteca.
    return track.get("mime_type") if track.get("podcast") else audio_mime_type(path)


def _save_podcast_progress(player, event):
    """Guardar o ponto de retomada sem gravar a cada evento de tempo."""
    track = player.get_current_track() if hasattr(player, "get_current_track") else None
    if not isinstance(track, dict) or not track.get("podcast"):
        return
    try:
        position = float(event.get("position", 0))
    except (TypeError, ValueError):
        return
    saved = st.session_state.get("podcast_progress", {})
    last = saved.get(track["id"])
    if last is not None and abs(position - last) < 5 and event.get("status") == "playing":
        return
    from core.podcasts import save_progress
    save_progress(track["id"], position, track.get("duration", 0))
    st.session_state["podcast_progress"] = dict(saved, **{track["id"]: position})


def handle_browser_event():
    """Aplicar o evento do componente antes do rerun que ele dispara.

    O componente fica fora de st.fragment: dentro de um fragmento, reruns
    completos podem fazer o Streamlit recriar o iframe e o elemento de áudio.
    Tratar o evento no callback evita um segundo rerun só para refletir o estado.
    """
    event = st.session_state.get(TRANSPORT_KEY)
    if not isinstance(event, dict) or event.get("sequence") == st.session_state.get("audio_event_sequence"):
        return
    st.session_state["audio_event_sequence"] = event.get("sequence")
    player = st.session_state.get("player")
    if player is None:
        return
    select_user(st.session_state.get("identity"))
    _record_history(event.get("history", []))
    if player.apply_browser_feedback(event):
        _save_podcast_progress(player, event)


def _record_history(confirmations):
    if user_directory() is None or not isinstance(confirmations, list):
        return
    try:
        if not history_state()["generation"]:
            return
    except ValueError as error:
        st.session_state["history_error"] = str(error)
        return
    acknowledgements = st.session_state.get("history_acknowledgements", [])
    for confirmation in confirmations[:50]:
        if not isinstance(confirmation, dict) or not isinstance(confirmation.get("attempt_id"), str):
            continue
        try:
            record_confirmation(confirmation)
        except ValueError as error:
            st.session_state["history_error"] = str(error)
            break
        if confirmation["attempt_id"] not in acknowledgements:
            acknowledgements = (acknowledgements + [confirmation["attempt_id"]])[-100:]
    st.session_state["history_acknowledgements"] = acknowledgements


def render_browser_player(player):
    select_user(st.session_state.get("identity"))
    generation = None
    if user_directory() is not None:
        try:
            generation = history_state()["generation"]
        except ValueError as error:
            st.error(str(error))
    error = st.session_state.pop("history_error", None)
    if error:
        st.error(error)
    queue = []
    # Ganhos editados na biblioteca valem também para faixas já na fila.
    library = {item["id"]: item for item in st.session_state.get("library") or []}
    for track in player.queue:
        if not is_local_track(track):
            continue
        path = resolve_filepath(track.get("filepath", ""))
        if not path or not Path(path).is_file():
            st.warning(f"Arquivo indisponível: {track.get('title', '')}")
            continue
        content = Path(path).read_bytes()
        queue.append({
            "id": track["id"], "title": track.get("title", ""),
            "entry_id": track["_queue_id"], "duration": track.get("duration", 0),
            "src": f"data:{_mime(track, path)};base64,{base64.b64encode(content).decode()}",
            "lyrics": track_lyrics(dict(track, filepath=path)),
            "gain_db": track_gain(library.get(track["id"], track)),
            "replaygain": replaygain_db(path),
        })
    track = player.get_current_track()
    _component(
        queue=queue, selected=track["_queue_id"] if track else None,
        queue_version=player.queue_version,
        command=player.command_version, playing=player.is_playing and not player.is_paused,
        action=getattr(player, "last_action", None),
        history_generation=generation,
        history_acknowledgements=st.session_state.get("history_acknowledgements", []),
        # Confirmações só disparam rerun próprio com a aba Histórico aberta; nas
        # demais abas seguem no próximo evento de transporte e não fecham editores.
        history_live=st.session_state.get("navigation_menu") == HISTORY_MENU,
        audio_settings=load_audio_settings(),
        position=player._paused_at_pos, volume=player.volume,
        repeat=player.repeat_mode, key=TRANSPORT_KEY, default=None,
        on_change=handle_browser_event,
    )
