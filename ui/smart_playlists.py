"""Streamlit rule editor and live results for smart playlists."""

import streamlit as st
from core.library import load_library
from core.playlist import (
    create_smart_playlist, update_smart_playlist, delete_playlist,
    load_playlists, resolve_playlist_tracks, account_events,
)
from core.smart_playlists import evaluate
from core.sources import is_local_track, track_platform, PLATFORMS, SOURCE_LABELS
from core.player import start_local_collection
from ui.components import render_external_link

FIELDS = {
    "Título": "title", "Artista": "artist", "Álbum": "album",
    "Gênero": "genre", "Formato": "format", "Duração": "duration",
    "Favorita": "favorite", "Metadados incompletos": "missing_metadata",
    "Origem": "source_type", "Plataforma": "platform",
    "Reproduções": "plays", "Última reprodução": "last_played_days", "Nunca tocada": "never_played",
}
MAX_SUBGROUPS = 5
SORTS = {"Título": "title", "Artista": "artist", "Álbum": "album", "Duração": "duration", "Formato": "format"}


def selected_label(mapping, value):
    return next((label for label, code in mapping.items() if code == value), next(iter(mapping)))


def rule_editor(prefix, index, initial):
    st.markdown(f"**Regra {index + 1}**")
    base = f"{prefix}_rule_{index}"
    options = list(FIELDS)
    label = st.selectbox(
        "Campo", options,
        index=options.index(selected_label(FIELDS, initial.get("field", "favorite"))),
        key=f"{base}_field",
    )
    field = FIELDS[label]
    key = f"{base}_{field}"
    original = initial if initial.get("field") == field else {}
    if field == "plays":
        operators = {"No mínimo": "gte", "No máximo": "lte"}
        value = int(st.number_input("Número de reproduções", min_value=0, max_value=100000,
                                    value=int(original.get("value", 5)), step=1, key=f"{key}_value"))
    elif field == "last_played_days":
        operators = {"Tocada nos últimos": "within", "Sem tocar há pelo menos": "older"}
        value = int(st.number_input("Dias", min_value=1, max_value=3650, value=int(original.get("value", 30)),
                                    step=1, key=f"{key}_value"))
    elif field in ("favorite", "missing_metadata", "never_played"):
        value = st.selectbox("Valor", ["Sim", "Não"], index=0 if original.get("value", True) else 1, key=f"{key}_value")
        return {"field": field, "operator": "equals", "value": value == "Sim"}
    elif field == "duration":
        operators = {"No mínimo": "gte", "No máximo": "lte"}
        default = float(original.get("value", 300))
        value = st.number_input("Duração em segundos", min_value=0.0, value=default, step=1.0, key=f"{key}_value")
    elif field in ("source_type", "platform"):
        operators = {"É igual a": "equals", "É diferente de": "not_equals"}
        mapping = SOURCE_LABELS if field == "source_type" else {value: value for value in PLATFORMS}
        labels = list(mapping)
        default = selected_label(mapping, original.get("value"))
        label = st.selectbox("Origem da regra" if field == "source_type" else "Plataforma da regra",
                             labels, index=labels.index(default), key=f"{key}_value")
        value = mapping[label]
    elif field == "format":
        operators = {"É igual a": "equals", "É diferente de": "not_equals"}
        formats = ["mp3", "wav", "flac"]
        value = st.selectbox("Formato da regra", formats, index=formats.index(original.get("value", "mp3")), key=f"{key}_value")
    else:
        operators = {"Contém": "contains", "É igual a": "equals", "Não contém": "not_contains"}
        value = st.text_input("Texto da regra", value=original.get("value", ""), max_chars=200, key=f"{key}_value")
    labels = list(operators)
    operator = st.selectbox(
        "Comparação", labels,
        index=labels.index(selected_label(operators, original.get("operator"))),
        key=f"{key}_operator",
    )
    return {"field": field, "operator": operators[operator], "value": value}


DEFAULT_RULE = {"field": "favorite", "operator": "equals", "value": True}
MATCHES = ["Todas (E)", "Qualquer uma (OU)"]


def _split(initial):
    """Top-level rules, top-level match and subgroups of a v1 or v2 definition."""
    if initial.get("version") == 2:
        items = initial["group"]["items"]
        return ([item for item in items if "items" not in item] or [DEFAULT_RULE], initial["group"]["match"],
                [item for item in items if "items" in item])
    return initial["rules"], initial.get("match", "all"), []


def rules_editor(prefix, rules, label="Quantidade de regras"):
    count = st.number_input(label, min_value=1, max_value=20, value=len(rules), step=1, key=f"{prefix}_count")
    return [rule_editor(prefix, index, rules[index] if index < len(rules) else DEFAULT_RULE) for index in range(int(count))]


def subgroup_editor(prefix, index, initial):
    with st.container(border=True):
        st.markdown(f"**Subgrupo {index + 1}**")
        base = f"{prefix}_group_{index}"
        match = st.selectbox("Combinar regras do subgrupo", MATCHES, index=1 if initial.get("match") == "any" else 0, key=f"{base}_match")
        rules = [item for item in initial.get("items", []) if "items" not in item] or [DEFAULT_RULE]
        items = rules_editor(base, rules, "Regras do subgrupo")
        return {"match": "all" if match.startswith("Todas") else "any", "items": items}


def definition_editor(prefix, initial=None):
    initial = initial or {"rules": [DEFAULT_RULE]}
    rules, top_match, groups = _split(initial)
    result = rules_editor(prefix, rules)
    st.caption("Textos ignoram maiúsculas e acentos. Duração é medida em segundos.")
    group_count = st.number_input("Subgrupos (grupos de regras com E/OU próprios)", min_value=0, max_value=MAX_SUBGROUPS,
                                  value=len(groups), step=1, key=f"{prefix}_groups")
    subgroups = [subgroup_editor(prefix, index, groups[index] if index < len(groups) else {"match": "any"})
                 for index in range(int(group_count))]
    match = st.selectbox("Combinar regras", MATCHES, index=1 if top_match == "any" else 0, key=f"{prefix}_match")
    labels = list(SORTS)
    sort = st.selectbox("Ordenar resultados por", labels, index=labels.index(selected_label(SORTS, initial.get("sort", "title"))), key=f"{prefix}_sort")
    descending = st.checkbox("Resultados em ordem decrescente", value=initial.get("descending", False), key=f"{prefix}_descending")
    limit = st.number_input("Máximo de faixas (0 = sem limite)", min_value=0, max_value=10000, value=initial.get("limit", 0), step=1, key=f"{prefix}_limit")
    options = {"sort": SORTS[sort], "descending": descending, "limit": int(limit)}
    combine = "all" if match.startswith("Todas") else "any"
    if subgroups:
        return dict({"version": 2, "group": {"match": combine, "items": result + subgroups}}, **options)
    return dict({"rules": result, "match": combine}, **options)


def show_tracks(tracks):
    st.caption(f"{len(tracks)} faixa(s) correspondem às regras.")
    if not tracks:
        st.info("Nenhuma faixa corresponde. Importe músicas ou ajuste as regras.")
        return
    st.dataframe(
        [{"Título": t.get("title", ""), "Artista": t.get("artist", ""), "Álbum": t.get("album", ""), "Duração": t.get("duration_str", ""), "Plataforma": track_platform(t)} for t in tracks],
        hide_index=True, use_container_width=True,
    )
    links = [track for track in tracks if not is_local_track(track)]
    if links:
        with st.expander("Abrir links da seleção"):
            for track in links:
                st.text(f"{track.get('title', '')} · {track_platform(track)}")
                render_external_link(track)


def render_smart_playlists(player):
    st.subheader("Playlists inteligentes")
    feedback = st.session_state.pop("smart_playback_feedback", None)
    if feedback:
        st.info(feedback)
    st.caption("Salve regras para selecionar músicas automaticamente. Novas faixas compatíveis entram na próxima consulta; a fila já tocando permanece como foi iniciada.")
    library = load_library()
    with st.expander("Criar playlist inteligente"):
        name = st.text_input("Nome da playlist inteligente", max_chars=100, key="smart_new_name")
        definition = definition_editor("smart_new")
        if st.button("Pré-visualizar seleção", key="smart_new_preview"):
            try:
                show_tracks(evaluate(definition, library, account_events()))
            except ValueError as error:
                st.error(str(error))
        if st.button("Salvar playlist inteligente", key="smart_new_save"):
            try:
                create_smart_playlist(name, definition)
                st.session_state.playlists = load_playlists()
                st.rerun()
            except ValueError as error:
                st.error(str(error))
    playlists = [p for p in load_playlists() if p.get("type") == "smart"]
    if not playlists:
        st.info("Você ainda não criou playlists inteligentes.")
        return
    lookup = {p["id"]: p for p in playlists}
    identity = st.selectbox("Playlist inteligente", list(lookup), format_func=lambda value: lookup[value]["name"], key="smart_selected")
    playlist = lookup[identity]
    warning = st.session_state.get("smart_playback_warning")
    if warning and warning[0] == identity:
        st.warning(warning[1])
    try:
        tracks = resolve_playlist_tracks(playlist, library)
    except ValueError as error:
        st.error(f"Regras inválidas: {error}. Edite a playlist para corrigir.")
        tracks = []
    show_tracks(tracks)
    from ui.playlist_io import render_playlist_export
    render_playlist_export(playlist, tracks)
    if st.button("Reproduzir seleção inteligente", disabled=not tracks):
        if not any(is_local_track(track) for track in tracks):
            st.session_state.smart_playback_warning = (
                identity, "Não há faixas locais nesta seleção. Abra os links nos serviços."
            )
            st.rerun()
        else:
            st.session_state.pop("smart_playback_warning", None)
            started, skipped = start_local_collection(player, tracks)
            if started:
                if skipped:
                    st.session_state.smart_playback_feedback = (
                        f"{skipped} link(s) excluído(s) da fila local. Abra-os nos serviços."
                    )
                st.rerun()
            else:
                st.warning("Não foi possível reproduzir o áudio. Confira o arquivo local.")
    with st.expander("Editar regras e nome"):
        name = st.text_input("Nome", value=playlist["name"], max_chars=100, key=f"smart_edit_{identity}_name")
        definition = definition_editor(f"smart_edit_{identity}", playlist["definition"])
        if st.button("Salvar alterações da inteligente", key=f"smart_edit_{identity}_save"):
            try:
                update_smart_playlist(identity, name, definition)
                st.session_state.pop("smart_playback_warning", None)
                st.session_state.playlists = load_playlists()
                st.rerun()
            except ValueError as error:
                st.error(str(error))
    if st.button("Excluir playlist inteligente", key=f"smart_delete_{identity}"):
        delete_playlist(identity)
        st.session_state.playlists = load_playlists()
        st.rerun()
