"""Discover page: most played, forgotten, never played and similar tracks."""

from datetime import datetime
import streamlit as st
from core.library import load_library
from core.listening_history import LOCAL_ZONE, history_state
from core.playlist import load_playlists
from core.recommendations import forgotten, most_played, never_played, similar_to
from core.sources import is_local_track


def track_actions(player, track, caption, key):
    """Linha com Tocar e Adicionar à fila, reaproveitada por Descobrir e Retrospectiva."""
    with st.container(border=True):
        st.text(f"{track.get('title', 'Sem título')} — {track.get('artist', '')}")
        st.caption(caption)
        first, second = st.columns(2)
        if first.button("▶ Tocar", key=f"{key}_play_{track['id']}"):
            if player.play(track):
                st.rerun()
            st.error("Não foi possível abrir o arquivo.")
        if second.button("Adicionar à fila", key=f"{key}_enqueue_{track['id']}"):
            player.enqueue(track)
            st.toast("Música adicionada ao final da fila.")
            st.rerun()


def _date(value):
    return datetime.fromisoformat(value).astimezone(LOCAL_ZONE).strftime("%d/%m/%Y")


def render_discover(player):
    st.subheader("✨ Descobrir")
    st.caption("Sugestões a partir do seu histórico, das suas playlists e dos metadados. Só faixas locais.")
    try:
        events = history_state()["events"]
    except ValueError as error:
        st.error(str(error))
        return
    library = load_library()
    limit = st.slider("Quantidade por lista", 3, 30, 10, key="discover_limit")
    top, stale, similar = st.tabs(["Mais tocadas", "Esquecidas", "Parecidas com"])
    with top:
        rows = most_played(events, library, limit)
        if not rows:
            st.info("Ouça algumas músicas para ver as mais tocadas.")
        for row in rows:
            track_actions(player, row["track"], f"{row['plays']} reprodução(ões) · última em {_date(row['last_played'])}", "top")
    with stale:
        days = st.slider("Sem tocar há pelo menos (dias)", 7, 365, 30, key="discover_days")
        rows = forgotten(events, library, days, limit=limit)
        if not rows:
            st.info(f"Nenhuma música ouvida antes ficou {days} dias sem tocar.")
        for row in rows:
            track_actions(player, row["track"], f"{row['plays']} reprodução(ões) · há {row['days_ago']} dias", "stale")
        st.markdown("#### Nunca tocadas")
        pending = never_played(events, library, limit)
        if not pending:
            st.caption("Todas as faixas locais já foram ouvidas.")
        for track in pending:
            track_actions(player, track, "Ainda sem reprodução confirmada", "never")
    with similar:
        local = [track for track in library if is_local_track(track)]
        if not local:
            st.info("Importe músicas locais para ver sugestões.")
            return
        current = player.get_current_track()
        ids = [track["id"] for track in local]
        default = ids.index(current["id"]) if current and current["id"] in ids else 0
        labels = {track["id"]: f"{track.get('title', '')} — {track.get('artist', '')}" for track in local}
        seed = st.selectbox("Parecidas com", ids, index=default, format_func=labels.get, key="discover_seed")
        rows = similar_to(seed, library, load_playlists(), events, limit)
        if not rows:
            st.info("Nenhuma faixa parecida encontrada. Preencha artista, álbum ou gênero para melhorar.")
        for row in rows:
            track_actions(player, row["track"], f"Pontuação {row['score']}: " + ", ".join(row["reasons"]), "similar")
