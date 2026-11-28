"""Download and upload controls for M3U, PLS and JSON playlists."""

import streamlit as st
from core.playlist import load_playlists
from core.playlist_io import FORMATS, export_playlist, import_playlist

MIME = {"m3u": "audio/x-mpegurl", "pls": "audio/x-scpls", "json": "application/json"}


def render_playlist_export(playlist, tracks):
    columns = st.columns(len(FORMATS))
    safe = "".join(c if c.isalnum() or c in " -_" else "_" for c in playlist["name"]).strip() or "playlist"
    for column, kind in zip(columns, FORMATS):
        column.download_button(
            f"⬇ {kind.upper()}", export_playlist(playlist["name"], tracks, kind),
            file_name=f"{safe}.{kind}", mime=MIME[kind], key=f"export_{kind}_{playlist['id']}",
            use_container_width=True,
        )


def render_playlist_import(library):
    with st.expander("📥 Importar playlist (M3U, PLS ou JSON)"):
        upload = st.file_uploader("Arquivo de playlist", type=list(FORMATS) + ["m3u8"], key="playlist_import_file")
        path_map = st.text_area(
            "Mapeamento de caminhos (opcional)", key="playlist_import_map",
            placeholder="C:\\Musicas => /home/eu/Musicas",
            help="Uma regra por linha. Os caminhos só são comparados com a biblioteca, nunca abertos.",
        )
        if st.button("Importar playlist", disabled=upload is None, key="playlist_import_button"):
            try:
                playlist, missing = import_playlist(upload.getvalue(), upload.name, library, path_map)
            except ValueError as error:
                st.error(str(error))
                return
            st.session_state.playlists = load_playlists()
            st.session_state.playlist_import_result = (playlist["name"], len(playlist["track_ids"]), missing)
            st.rerun()
        result = st.session_state.pop("playlist_import_result", None)
        if result:
            name, count, missing = result
            st.success(f"Playlist '{name}' criada com {count} faixa(s).")
            if missing:
                st.warning(f"{len(missing)} entrada(s) sem correspondência na biblioteca:")
                st.dataframe([{"Título": e.get("title", ""), "Artista": e.get("artist", ""), "Local": e.get("location", "")}
                              for e in missing[:200]], hide_index=True, use_container_width=True)
