"""Lyrics upload and preview for the track that is playing."""

import streamlit as st
from core.lyrics import delete_lyrics, save_lyrics, track_lyrics


def render_lyrics_manager(track):
    with st.popover("📝 Letra desta música", use_container_width=True):
        lyrics = track_lyrics(track)
        if lyrics:
            kind = "sincronizada" if lyrics["synced"] else "sem tempo"
            st.caption(f"Letra {kind} ({len(lyrics['lines'])} linhas), fonte: {lyrics['source']}.")
        else:
            st.caption("Sem letra. Envie um .lrc ou coloque um .lrc com o mesmo nome ao lado do áudio.")
        upload = st.file_uploader("Arquivo de letra (.lrc ou .txt)", type=["lrc", "txt"], key=f"lyrics_upload_{track['id']}")
        if st.button("💾 Salvar letra", key=f"lyrics_save_{track['id']}", disabled=upload is None):
            try:
                parsed = save_lyrics(track["id"], upload.getvalue())
            except ValueError as error:
                st.error(str(error))
            else:
                st.toast(f"Letra salva: {len(parsed['lines'])} linhas.")
                st.rerun()
        if lyrics and lyrics["source"] == "upload":
            if st.button("🗑 Remover letra enviada", key=f"lyrics_delete_{track['id']}"):
                delete_lyrics(track["id"])
                st.rerun()
