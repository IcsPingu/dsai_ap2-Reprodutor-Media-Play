"""Retrospective page: yearly or monthly summary with charts."""

from datetime import date
import streamlit as st
from core.library import load_library
from core.listening_history import history_state
from core.i18n import N_, t
from core.retrospective import MONTHS, available_periods, retrospective


def _chart(title, values, label):
    st.markdown(f"##### {t(title)}")
    plays, label = t("Reproduções"), t(label)
    st.bar_chart([{label: t(key), plays: value} for key, value in values.items()],
                 x=label, y=plays, sort=False, height=220)


def _ranking(title, rows):
    st.markdown(f"##### {t(title)}")
    if rows:
        st.dataframe([{"": row["name"], t("Reproduções"): row["plays"]} for row in rows], hide_index=True, width="stretch")
    else:
        st.caption(t("Sem dados suficientes."))


def render_retrospective():
    st.subheader(t("🎁 Retrospectiva"))
    try:
        events = history_state()["events"]
    except ValueError as error:
        st.error(t(str(error)))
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
        st.info(t("Ainda não há reproduções confirmadas. Ouça algumas músicas e volte aqui."))
        return
    options = [(year, None) for year in years] + months
    label = lambda item: str(item[0]) if item[1] is None else f"{t(MONTHS[item[1] - 1])}/{item[0]}"
    year, month = st.selectbox(t("Período"), options, format_func=label, key="retrospective_period")
    data = retrospective(events, load_library(), year, month)
    change = f"{data['change']:+d}% vs. período anterior" if data["change"] is not None else None
    columns = st.columns(5)
    columns[0].metric(t("Reproduções"), data["plays"], change)
    columns[1].metric(t("Minutos ouvidos"), data["minutes"])
    columns[2].metric(t("Músicas"), data["tracks"])
    columns[3].metric(t("Artistas"), data["artists"])
    columns[4].metric(t("Álbuns"), data["albums"])
    highlights = []
    if data["top_day"]:
        day = date.fromisoformat(data["top_day"]["date"]).strftime("%d/%m/%Y")
        highlights.append(t("**Dia mais ativo:** {day} ({plays} reproduções)", day=day, plays=data['top_day']['plays']))
    highlights.append(t("**Maior sequência:** {days} dia(s) seguidos ouvindo música", days=data['streak']))
    if data["first"]:
        highlights.append(t("**Primeira música do período:** {track}", track=data['first']))
    if data["discovery"]:
        highlights.append(t("**Descoberta do período:** {track}", track=data['discovery']))
    st.markdown("\n".join(f"- {line}" for line in highlights))
    left, right = st.columns(2)
    with left:
        _ranking(N_("Top músicas"), data["top_tracks"])
        _ranking(N_("Top álbuns"), data["top_albums"])
    with right:
        _ranking(N_("Top artistas"), data["top_artists"])
        _ranking(N_("Top gêneros"), data["top_genres"])
    _chart(N_("Reproduções por dia") if month else N_("Reproduções por mês"), data["by_period"], N_("Dia") if month else N_("Mês"))
    left, right = st.columns(2)
    with left:
        _chart(N_("Por dia da semana"), data["by_weekday"], N_("Dia da semana"))
    with right:
        _chart(N_("Por hora do dia"), data["by_hour"], N_("Hora"))
