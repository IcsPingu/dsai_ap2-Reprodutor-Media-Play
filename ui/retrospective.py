"""Retrospective page: yearly or monthly summary with charts."""

from datetime import date
import streamlit as st
from core.library import load_library
from core.listening_history import history_state
from core.i18n import t
from core.retrospective import MONTHS, available_periods, retrospective


def _chart(title, values, label):
    st.markdown(f"##### {title}")
    st.bar_chart([{label: key, "Reproduções": value} for key, value in values.items()],
                 x=label, y="Reproduções", sort=False, height=220)


def _ranking(title, rows):
    st.markdown(f"##### {title}")
    if rows:
        st.dataframe([{"": row["name"], "Reproduções": row["plays"]} for row in rows], hide_index=True, width="stretch")
    else:
        st.caption("Sem dados suficientes.")


def render_retrospective():
    st.subheader("🎁 Retrospectiva")
    try:
        events = history_state()["events"]
    except ValueError as error:
        st.error(str(error))
        return
    summary, goals = st.tabs([t("Resumo"), t("Conquistas e metas")])
    with goals:
        from ui.achievements import render_achievements
        render_achievements(events)
    with summary:
        _summary(events)


def _summary(events):
    years, months = available_periods(events)
    if not years:
        st.info("Ainda não há reproduções confirmadas. Ouça algumas músicas e volte aqui.")
        return
    options = [(year, None) for year in years] + months
    label = lambda item: str(item[0]) if item[1] is None else f"{MONTHS[item[1] - 1]}/{item[0]}"
    year, month = st.selectbox("Período", options, format_func=label, key="retrospective_period")
    data = retrospective(events, load_library(), year, month)
    change = f"{data['change']:+d}% vs. período anterior" if data["change"] is not None else None
    columns = st.columns(5)
    columns[0].metric("Reproduções", data["plays"], change)
    columns[1].metric("Minutos ouvidos", data["minutes"])
    columns[2].metric("Músicas", data["tracks"])
    columns[3].metric("Artistas", data["artists"])
    columns[4].metric("Álbuns", data["albums"])
    highlights = []
    if data["top_day"]:
        day = date.fromisoformat(data["top_day"]["date"]).strftime("%d/%m/%Y")
        highlights.append(f"**Dia mais ativo:** {day} ({data['top_day']['plays']} reproduções)")
    highlights.append(f"**Maior sequência:** {data['streak']} dia(s) seguidos ouvindo música")
    if data["first"]:
        highlights.append(f"**Primeira música do período:** {data['first']}")
    if data["discovery"]:
        highlights.append(f"**Descoberta do período:** {data['discovery']}")
    st.markdown("\n".join(f"- {line}" for line in highlights))
    left, right = st.columns(2)
    with left:
        _ranking("Top músicas", data["top_tracks"])
        _ranking("Top álbuns", data["top_albums"])
    with right:
        _ranking("Top artistas", data["top_artists"])
        _ranking("Top gêneros", data["top_genres"])
    _chart("Reproduções por " + ("dia" if month else "mês"), data["by_period"], "Dia" if month else "Mês")
    left, right = st.columns(2)
    with left:
        _chart("Por dia da semana", data["by_weekday"], "Dia da semana")
    with right:
        _chart("Por hora do dia", data["by_hour"], "Hora")
