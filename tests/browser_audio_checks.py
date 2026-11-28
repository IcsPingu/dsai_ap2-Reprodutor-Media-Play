"""Browser checks for lyrics highlighting and the optional Web Audio graph."""

from playwright.sync_api import expect

LRC = "[00:00.50]Primeira linha\n[00:01.50]Segunda linha\n[00:25]Final"


def prepare_lyrics(tracks):
    from core.lyrics import save_lyrics
    for track in tracks:
        save_lyrics(track["id"], LRC)


def check_lyrics(frame, audio):
    lyrics = frame.locator('#lyrics')
    expect(lyrics).to_be_visible()
    expect(lyrics.locator('li')).to_have_count(3)
    audio.evaluate('(a) => {a.currentTime=1.6; a.play();}')
    expect(lyrics.locator('li[aria-current="true"]')).to_have_text('Segunda linha')
    audio.evaluate('(a) => {a.currentTime=0.6;}')
    expect(lyrics.locator('li[aria-current="true"]')).to_have_text('Primeira linha')
    # Ajustes padrão não criam AudioContext: a reprodução segue sem Web Audio.
    assert audio.evaluate('() => audioGraph === null')


def _apply_bass_preset(page, audio, attempts=3):
    """Reruns do player podem fechar o dropdown ou descartar um clique; repetir."""
    from browser_flow import choose_rule_option
    ready = expect(page.get_by_test_id('stApp'))
    for attempt in range(attempts):
        choose_rule_option(page, 'eq_preset', 'Graves')
        normalize = page.get_by_role('checkbox', name='Normalizar volume entre faixas')
        if not normalize.is_checked():
            page.get_by_text('Normalizar volume entre faixas', exact=True).click()
        ready.to_have_attribute('data-test-script-state', 'notRunning')
        page.get_by_role('button', name='Aplicar ajustes de áudio').click()
        applied = audio.evaluate('''async () => {
            for(let i=0;i<100 && !(audioGraph && audioGraph.filters[0].gain.value===6 && settings.normalize);i++)
                await new Promise(r=>setTimeout(r,50));
            return Boolean(audioGraph && settings.normalize);
        }''')
        if applied:
            return
    raise AssertionError('Equalizer settings were not applied')


def check_equalizer(page, audio):
    page.get_by_text('🎧 Tocando Agora', exact=True).click()
    page.get_by_text('🎚️ Equalizador e volume').click()
    _apply_bass_preset(page, audio)
    assert audio.evaluate('() => audioGraph !== null && audioGraph.filters.length === 5'), 'Equalizer graph missing'
    assert audio.evaluate('() => audioGraph.filters[0].gain.value === 6 && audioGraph.filters[4].type === "highshelf"')
    audio.evaluate('(a) => {a.currentTime=3; a.play();}')
    page.wait_for_timeout(600)
    state = audio.evaluate('(a) => ({paused:a.paused, time:a.currentTime, context:audioGraph.context.state})')
    assert not state['paused'] and state['time'] > 3.2 and state['context'] == 'running', state
    # Normalização mede a faixa no navegador quando não há ReplayGain na tag.
    audio.evaluate('''async () => {
        for(let i=0;i<60 && !loudness.get(tracks[index].id);i++) await new Promise(r=>setTimeout(r,50));
    }''')
    assert audio.evaluate('() => loudness.get(tracks[index].id) > 0'), 'Loudness was not measured'
