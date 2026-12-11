#!/usr/bin/env python3
# tools/fnf/groove_fnf_music.py — LA MÚSICA DEL MOD DE FNF del Cangrejo Groove (docs/design/fnf-groove-mod.md). SOLO para el mod:
# no toca assets/ (el tema del juego y su chart siguen iguales). Se comprueba con números: NO SE HA ESCUCHADO.
#
#   Inst            el tema instalado (groove_mejora.py, variante B "la_pista") con su bajo y su batería cambiados por los de
#                   Mega Drive (groove_md.py: FM1 slap, DAC bombo/caja/timbales, ruido charles/platos); el bajo sigue entero
#   Voices-fm-groovecrab / Voices-fm-monster   las VOCES (fm-: FNF ya tiene un personaje 'monster'): las notas del chart (assets/charts/groove.json, 'full') con la altura del
#                   bajo, repartidas por secciones (PARTS): el cangrejo una octava encima del bajo, el monstruo dos; a dúo, los dos
#   + un golpe final (en FNF la canción acaba, no vuelve al bucle)
#
#   ~/.venvs/fm-music/bin/python tools/fnf/groove_fnf_music.py            → previas en ~/FlappyMonster_pruebas/fnf_groove/
#   AUDITION=1 → una frase de la voz con cada instrumento candidato (para elegir de oído)
#   INSTALL=1  → ~/Descargas/funkin-vslice/mods/flappymonster/songs/groove/
#   Las voces son instrumentos GM (CRAB_GM=65 saxo alto, MONSTER_GM=80 square lead: programas 0-127 para cambiarlos).
#   VOICES=fm → instrumentos FM de Sonic 1 (CRAB="Labyrinth Zone:0" MONSTER="Title Screen:0"; peor, el usuario)
#   VOICES=clip → con las escalas de voz de groove_fnf_scales.py (DESCARTADAS por el usuario: desafinadas; se quedan por si acaso)
# Depende de dos cosas FUERA del repo (no se suben): el emulador de Mega Drive de ~/FlappyMonster_pruebas/mirror_chase_md y
# los instrumentos de Sonic 1 que lee (~/Escritorio/Sonic/out/furnace/Sonic 1).
import json, os, subprocess, sys
import numpy as np
from scipy.signal import butter, sosfilt

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, 'tools/music'))
sys.path.insert(0, os.path.expanduser('~/FlappyMonster_pruebas/groove_md'))
sys.path.insert(0, os.path.expanduser('~/FlappyMonster_pruebas/mirror_chase_md'))
import famicom as F
import gloomy_nes as GN
import slap_boss as SB
import groove_mejora as GM
import groove_md as MDG
import mirror_chase_md as MDL
from mirror_chase_md import MD, voice, psg_env, SR

BPM, S16, BAR = SB.BPM, SB.S16, SB.BAR
PRUEBAS = os.path.expanduser('~/FlappyMonster_pruebas/fnf_groove')
MOD_SONG = os.path.expanduser('~/Descargas/funkin-vslice/mods/flappymonster/songs/groove')
CHART = os.path.join(ROOT, 'assets/charts/groove.json')
TAIL = 3.0                                                            # s después del golpe final
END_BAR = 93                                                          # (el golpe final: el tiempo 1 después del último compás)

# ══ QUIÉN CANTA: compases de la canción (desde 1) → 'crab' | 'monster' | 'duo' ══════════════════════════════════════
def _parts():
    p = {}
    def put(a, b, who):
        for x in range(a, b + 1): p[x] = who
    put(1, 4, 'crab'); put(5, 8, 'monster')                          # I
    for k in range(8):                                                # A: de 2 en 2, el cangrejo primero
        put(9 + 2 * k, 10 + 2 * k, 'crab' if k % 2 == 0 else 'monster')
    put(24, 24, 'duo')
    for k in range(4):                                                # B: de 4 en 4
        put(25 + 4 * k, 28 + 4 * k, 'crab' if k % 2 == 0 else 'monster')
    put(40, 40, 'duo')
    for x in range(41, 49): p[x] = 'crab' if x % 2 == 1 else 'monster'   # K: el solo, compás a compás
    put(49, 50, 'crab'); put(51, 52, 'monster'); put(53, 56, 'duo')  # S
    put(57, 72, 'duo')                                                # C
    put(73, 80, 'crab'); put(81, 86, 'monster'); put(87, 88, 'duo')  # D
    put(89, 92, 'duo')                                                # O
    return p


PARTS = _parts()
OCT = {'crab': 12, 'monster': 24}


def parse_voice(s, default):
    s = s or default
    song, n = s.rsplit(':', 1)
    return voice(song, int(n)), s


V_CRAB, CRAB_NAME = parse_voice(os.environ.get('CRAB'), 'Labyrinth Zone:0')        # (1ª prueba: Spring Yard Zone:0)
V_MON, MON_NAME = parse_voice(os.environ.get('MONSTER'), 'Title Screen:0')        # (1ª prueba: Green Hill Zone:2)


def bass_map():
    m, b0 = {}, 0
    for name, bars, h, rl in GM.sections('B'):
        for i, t in enumerate(bars):
            for st, n, d, vl in SB.BL(t): m[(b0 + i + 1, st)] = (n, d, vl)
        b0 += len(bars)
    return m


def chart_notes(diff='full'):
    """[(compás desde 1, semicorchea, carril, nota MIDI del bajo, duración en semicorcheas, fuerza)]"""
    c = json.load(open(CHART))['charts'][diff]
    bm = bass_map()
    out = []
    for cb, row in c.items():
        for k in range(0, len(row), 2):
            b, st = int(cb) + 1, row[k]
            n, d, vl = bm[(b, st)]
            out.append((b, st, row[k + 1], n, d, vl))
    return sorted(out)


HOOK_BARS = range(73, 88)                                             # D "la pista" (menos su último compás, que es la bajada)


def voice_notes():
    """LO QUE CANTAN las voces (y lo que charteará el mod): el chart del juego, con la altura del bajo; en D "la pista" (la sección
    nueva, de notas largas en el instrumental) cantan su GANCHO, con sus notas largas (el usuario: ahí, y solo ahí, notas largas).
    Misma forma que chart_notes; `n` es la altura "de bajo": la voz suma OCT[quién] (el gancho va 3 octavas abajo: el cangrejo lo
    canta 2 octavas por debajo, el monstruo una). El chart del juego ya sigue el gancho en D: sus flechas se quedan."""
    ch = chart_notes()
    lane = {(b, st): l for b, st, l, n, d, v in ch}
    out = [x for x in ch if x[0] not in HOOK_BARS]
    for b in HOOK_BARS:
        k = b - HOOK_BARS[0]
        for _, st, n, d in GM.W.P(b, GM.HOOK[k % 8]):
            out.append((b, st, lane.get((b, st)), n - 36, d, 120 if st % 4 == 2 else 100))
    return sorted(out, key=lambda x: (x[0], x[1]))


def tv(b, st):
    return (b - 1) * BAR + st * S16


# ══ EL INSTRUMENTAL ════════════════════════════════════════════════════════════════════════════════════════════════
CHIP_OUT = ('bass', 'kick', 'snare', 'hat', 'ohat', 'crash', 'toms', 'nrise', 'conga')   # (los pone la Mega Drive)


def inst():
    real_fold = GN.fold
    GN.fold = lambda y, n, at=0: y                                    # sin bucle: la cola se queda al final
    try:
        _, n, at, S, g, info = GM.build('B')
    finally:
        GN.fold = real_fold
    NB = info['NB']
    L = int(round((NB * BAR + TAIL) * SR))
    fit = lambda x: np.pad(x, (0, max(0, L - len(x))))[:L]
    S = {k: fit(v) for k, v in S.items()}
    chip_bass = S['bass'] * g['bass']
    keep = [k for k in S if k not in CHIP_OUT]
    x = sum(S[k] * g[k] for k in keep)
    sd = lambda k, w: S[k] * g[k] * w if k in S else 0.0             # (el mismo estéreo que groove_mejora)
    side = sd('stabs', 0.35) - sd('scr', 0.5) + sd('pad', 0.3) + sd('spark', 0.5) - sd('hits', 0.15) \
        + sd('guit', 0.4) - sd('clav', 0.4) - sd('cow', 0.3) + sd('strings', 0.25) - sd('choir', 0.2) + sd('brass', 0.15) - sd('shak', 0.3)
    chip = np.stack([x + side, x - side], 1)

    # la Mega Drive: bajo, batería y ruido de groove_md.py, + el golpe final
    md, hits, NB2, role, starts = MDG.arrange()
    assert NB2 == NB
    r, q = SB.ch('Em')
    base = 64 + (r - 64) % 12
    t = tv(END_BAR, 0)
    for ch_, nn in zip((3, 4), (base + q[1], base + q[2])): md.note(t, t + BAR * 0.9, ch_, nn, 6)
    md.note(t, t + BAR * 0.9, 0, 40, 0)                               # el slap: Mi grave
    md.psg(t, t + len(SB.CRASH) / 60.0, 3, 0, list(SB.CRASH), att=0, noise=0xE4)
    hits += [(t, 'Kick', 1.0, 1.0), (t + 0.001, 'Timpani', MDG.tr(40), 1.0)]
    st = MDL.render(md, hits, NB * BAR + TAIL, MDG.STEMS)
    st = {k: np.pad(v, ((0, max(0, L - len(v))), (0, 0)))[:L] for k, v in st.items() if k in ('bass', 'drums', 'noise')}
    mono = {k: v.mean(1) for k, v in st.items()}
    gm = GN.level(mono, {k: MDG.LV[k] for k in st}, 'bass')
    # el bajo de Mega Drive, tan fuerte como el slap que sustituye (RMS mientras suena); la batería, en proporción
    k_ = GN.rms_on(chip_bass) / GN.rms_on(mono['bass'] * gm['bass'])
    mdmix = sum(st[k] * gm[k] for k in st) * k_
    y = chip + mdmix
    y = sosfilt(butter(1, 30, btype='high', fs=SR, output='sos'), y, axis=0)
    return y, chip_bass, NB, starts


# ══ LAS VOCES ══════════════════════════════════════════════════════════════════════════════════════════════════════
def voices(notes, NB, v_crab=V_CRAB, v_mon=V_MON):
    """una Mega Drive por personaje (FM1), cada nota del chart con la altura del bajo + su octava; pop / normal = dos volúmenes"""
    out = {}
    for who, vc in (('crab', v_crab), ('monster', v_mon)):
        md = MD()
        md.autotune = True
        md.w(0, 0, 0x22, 0); md.w(0, 0, 0x27, 0); md.w(0, 0, 0x2B, 0)
        md.set_voice(0, 0, vc, 6)
        cnt = 0
        for b, st, lane, n, d, vl in notes:
            if PARTS.get(b) not in (who, 'duo'): continue
            att = 0 if vl >= 120 else 4
            gate = 0.97 if b in HOOK_BARS else 0.9                    # (el gancho, ligado: sus notas largas suenan largas)
            md.note(tv(b, st), tv(b, st) + max(1, d) * S16 * gate, 0, n + OCT[who], att)
            cnt += 1
        s = MDL.render(md, [], NB * BAR + TAIL, (('v', 1, 0),))['v']
        out[who] = (s, cnt)
    return out


GM_VOICE = {'crab': int(os.environ.get('CRAB_GM', 65)),               # saxo alto: la "llamada" funky del cangrejo
            'monster': int(os.environ.get('MONSTER_GM', 80))}         # square lead: pequeño y de píxel


def voices_gm(notes, NB):
    """las voces con instrumentos GM (el banco GeneralUser GS de las capas GM del tema), uno por personaje y de familias distintas
    (el usuario: cualquier instrumento sirve; los de Mega Drive no pegaban). Cada voz, adelantada lo que tarda en atacar"""
    import montana_nes as MN
    L = int((NB * BAR + TAIL) * SR)
    out = {}
    for who in ('crab', 'monster'):
        r, cnt = MN.Rec(GM_VOICE[who]), 0
        for b, st, lane, n, d, vl in notes:
            if PARTS.get(b) not in (who, 'duo'): continue
            gate = 0.97 if b in HOOK_BARS else 0.85
            r.add(tv(b, st), tv(b, st) + max(1, d) * S16 * gate, n + OCT[who], 112 if vl >= 120 else 92)
            cnt += 1
        adv = MN.attack_smp(r, 0.5)
        y = r.render(L + adv)
        y = np.concatenate([y[adv:], np.zeros(adv)])[:L]
        pan = -0.25 if who == 'crab' else 0.25                       # (como en FNF: el rival a la izquierda, el jugador a la derecha)
        out[who] = (np.stack([y * (1 - pan), y * (1 + pan)], 1), cnt)
    return out


SCALES = os.path.expanduser('~/FlappyMonster_pruebas/fnf_groove/escalas')   # (groove_fnf_scales.py)


HOLD_MAX = 6                                                          # semicorcheas que puede sostenerse una nota (0,6 s)


def voices_clip(notes, NB):
    """las voces con las ESCALAS de voz (groove_fnf_scales.py, una muestra por tecla, como las escalas de FNF). LEGATO: cada nota se
    sostiene hasta la siguiente del mismo personaje (HOLD_MAX como mucho; nunca menos de lo que dura en el bajo) y cae en 30 ms;
    así las notas largas suenan largas"""
    import soundfile as sf
    import librosa
    L = int((NB * BAR + TAIL) * SR)
    out = {}
    for who in ('crab', 'monster'):
        mine = [x for x in notes if PARTS.get(x[0]) in (who, 'duo')]
        buf, cache = np.zeros(L), {}
        for j, (b, st, lane, n, d, vl) in enumerate(mine):
            m = n + OCT[who]
            if m not in cache:
                nm = librosa.midi_to_note(m, unicode=False).replace('#', 's')
                cache[m] = sf.read(os.path.join(SCALES, who, nm + '.wav'))[0]
            t0 = tv(b, st)
            gap = (tv(*mine[j + 1][:2]) - t0) / S16 if j + 1 < len(mine) else HOLD_MAX
            hold = max(d, min(gap, HOLD_MAX)) * S16
            x = cache[m][:int(hold * SR)].copy()
            fo = min(len(x), int(0.03 * SR)); x[-fo:] *= np.linspace(1, 0, fo)
            i = int(t0 * SR)
            g = 1.0 if vl >= 120 else 0.8
            buf[i:i + len(x)] += x[:L - i] * g
        pan = -0.25 if who == 'crab' else 0.25                       # (como en FNF: el rival a la izquierda, el jugador a la derecha)
        out[who] = (np.stack([buf * (1 - pan), buf * (1 + pan)], 1), len(mine))
    return out


def write_ogg(path, y):
    wav = path[:-4] + '.wav'
    F.write_wav(wav, y)
    subprocess.run(['ffmpeg', '-v', 'quiet', '-y', '-i', wav, '-c:a', 'libvorbis', '-q:a', '6', path], check=True)
    os.remove(wav)
    print('  ' + path)


VOICE_DB = -6.0                                                       # cada voz respecto al INSTRUMENTAL entero (RMS mientras suena).
# (el usuario: a -2 dB del bajo casi no se oían; a 0 dB del instrumental, en el juego "brutalmente fuertes", la inst casi no se notaba)
TARGET_LUFS, CEIL = -10.0, 0.85                                  # (techo bajo: el OGG sube los picos)


def limiter(x, ceil=CEIL, look=0.005, rel=0.08):
    """ganancia (columna) que deja el pico de `x` en `ceil`: mínimo adelantado `look` s y vuelta suave en `rel` s"""
    from scipy.ndimage import minimum_filter1d
    pk = np.abs(x).max(1)
    g = np.minimum(1.0, ceil / np.maximum(pk, 1e-9))
    w = max(1, int(look * SR))
    g = minimum_filter1d(g, 2 * w + 1)
    a = np.exp(-1.0 / (rel * SR))
    from scipy.signal import lfilter
    sm = lfilter([1 - a], [1, -a], g - 1.0) + 1.0                     # (suaviza la vuelta)
    g = np.minimum(g, minimum_filter1d(sm, 2 * w + 1))
    return g[:, None]


def audition():
    """la voz de A (compases 9-16) con cada candidato, uno detrás de otro; el orden va en LEEME_audicion.txt"""
    cands = ['Spring Yard Zone:0', 'Green Hill Zone:2', 'Labyrinth Zone:0', 'Labyrinth Zone:4', 'Star Light Zone:0',
             'Marble Zone:3', 'Scrap Brain Zone:2', 'Final Zone:3', 'Title Screen:0', 'Special Stage:3']
    notes = [x for x in chart_notes() if 9 <= x[0] <= 16]
    seg = int(8 * BAR * SR)
    parts, txt = [], []
    for i, c in enumerate(cands):
        vc, _ = parse_voice(c, c)
        md = MD(); md.autotune = True
        md.w(0, 0, 0x22, 0); md.w(0, 0, 0x27, 0); md.w(0, 0, 0x2B, 0)
        md.set_voice(0, 0, vc, 6)
        for b, st, lane, n, d, vl in notes:
            md.note(tv(b - 8, st), tv(b - 8, st) + max(1, d) * S16 * 0.9, 0, n + 12, 0 if vl >= 120 else 4)
        s = MDL.render(md, [], 8 * BAR + 0.5, (('v', 1, 0),))['v'][:seg]
        s = s / (np.sqrt(np.mean(s ** 2)) + 1e-9) * 0.12
        parts.append(s)
        txt.append(f'{i * 8 * BAR // 60:.0f}:{i * 8 * BAR % 60:04.1f}  {c}')
    os.makedirs(PRUEBAS, exist_ok=True)
    write_ogg(os.path.join(PRUEBAS, 'audicion_voces.ogg'), np.concatenate(parts))
    open(os.path.join(PRUEBAS, 'LEEME_audicion.txt'), 'w').write(
        'La voz de A (compases 9-16, una octava encima del bajo, sin acompañamiento) con cada instrumento de Sonic 1.\n'
        'NO SE HA ESCUCHADO. Elige uno para el cangrejo y otro para el monstruo.\n\n' + '\n'.join(txt) + '\n')
    print('\n'.join(txt))


def main():
    if os.environ.get('AUDITION'):
        return audition()
    notes = voice_notes()
    y, chip_bass, NB, starts = inst()
    L = len(y)
    VO = os.environ.get('VOICES', 'gm')
    V = voices_clip(notes, NB) if VO == 'clip' else voices(notes, NB) if VO == 'fm' else voices_gm(notes, NB)
    ref = GN.rms_on(y.mean(1))
    vo = {}
    for who, (s, cnt) in V.items():
        s = np.pad(s, ((0, max(0, L - len(s))), (0, 0)))[:L]
        vo[who] = s * (ref * 10 ** (VOICE_DB / 20) / GN.rms_on(s.mean(1)))
    # un solo nivel para las tres pistas (FNF las suma a 1:1): la mezcla entera a TARGET_LUFS y UN limitador calculado sobre la
    # suma, cuya ganancia se aplica igual a las tres (así la suma limitada es exactamente la mezcla limitada)
    full = y + vo['crab'] + vo['monster']
    # (y cualquier combinación que FNF puede sonar: fallando, una voz se calla)
    lim = lambda y, vo: np.minimum.reduce([limiter(y), limiter(vo['crab']), limiter(vo['monster']), limiter(y + vo['crab']), limiter(y + vo['monster']), limiter(y + vo['crab'] + vo['monster'])])
    for _ in range(3):
        gain = 10 ** ((TARGET_LUFS - F.loudness(full * lim(y, vo))) / 20)
        y, vo = y * gain, {k: v * gain for k, v in vo.items()}
        full = y + vo['crab'] + vo['monster']
    env = lim(y, vo)
    y, vo = y * env, {k: v * env for k, v in vo.items()}
    full = y + vo['crab'] + vo['monster']
    print(f'── groove (mod FNF): {NB} compases + golpe final, {L / SR:.1f} s, mezcla {F.loudness(full):.1f} LUFS, pico {np.abs(full).max():.2f}')
    vn = ('escala de voz',) * 2 if VO == 'clip' else (CRAB_NAME, MON_NAME) if VO == 'fm' else tuple(f'GM {GM_VOICE[w]}' for w in ('crab', 'monster'))
    print(f'  voces: cangrejo {V["crab"][1]} notas ({vn[0]}, +{OCT["crab"]}), monstruo {V["monster"][1]} notas ({vn[1]}, +{OCT["monster"]}); '
          f'línea de voz {len(notes)} notas (gancho en D)')
    on = lambda z: 100 * np.mean(np.abs(z.mean(1)) > 0.01)
    print(f'  inst pico {np.abs(y).max():.2f}; voz cangrejo pico {np.abs(vo["crab"]).max():.2f} (suena {on(vo["crab"]):.0f} %), '
          f'monstruo pico {np.abs(vo["monster"]).max():.2f} (suena {on(vo["monster"]):.0f} %)')
    for who in ('crab', 'monster', 'duo'):
        print(f'  {who}: compases {sum(1 for v in PARTS.values() if v == who)}')
    out = MOD_SONG if os.environ.get('INSTALL') else PRUEBAS
    os.makedirs(out, exist_ok=True)
    write_ogg(os.path.join(out, 'Inst.ogg'), y)
    write_ogg(os.path.join(out, 'Voices-fm-groovecrab.ogg'), vo['crab'])
    write_ogg(os.path.join(out, 'Voices-fm-monster.ogg'), vo['monster'])
    if not os.environ.get('INSTALL'):
        write_ogg(os.path.join(PRUEBAS, 'mezcla_completa.ogg'), full)
        write_ogg(os.path.join(PRUEBAS, 'sin_monstruo_fallando.ogg'), y + vo['crab'])


if __name__ == '__main__':
    main()
