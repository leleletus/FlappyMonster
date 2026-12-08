#!/usr/bin/env python3
# tools/music/temporizador.py
# La música del BOTÓN TEMPORIZADOR (id `timer_switch`, "¡Corre, Corre!"): mientras dura el botón, la música del nivel
# se para y suena ESTE bucle corto; el juego lo acelera al acabarse el tiempo (velocidad de 1,0 a ~1,35, y con ella
# el tono). Pieza ORIGINAL de la casa (no imita la melodía de ningún juego).
# Re mayor, 168 BPM (15 750 muestras por pulso, exacto), 4 compases = 16 pulsos = 252 000 muestras = 5,714 s,
# un solo archivo que se repite, sin intro; la cola se dobla sobre el principio (bucle sin costura).
# Acordes (por medio compás): Re · Re | Sol · Sol | Si m · Si m | SI♭ (el giro oscuro, ♭VI) · La7 (vuelve a Re).
# Melodía: un motivo de 2 tiempos en tresillo 3+3+2 que sube en secuencia; el compás 4 sube por el La7 hacia el
# La del principio (el bucle "tira" hacia delante).
# Pensada para ir acelerada: bajo de triángulo en el registro medio (Sol2-Fa#3, nada de barro grave), corcheas
# con octava, acordes cortos a contratiempo, caja en 2 y 4, y un TIC-TAC metálico en cada pulso (el reloj).
#   ~/.venvs/fm-music/bin/python tools/music/temporizador.py      previas en FlappyMonster_pruebas/boton_timer/
#   REPORT=1 …                                                    solo números
#   INSTALL=1 …                                                   escribe assets/music/jingles/timer_switch.ogg + mid/timer_switch.mid
# NO se ha escuchado: solo números.
import os, sys
import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
import famicom as F
from famicom import SR, Chan, Noise, play, q_tri
import tentacle_nes as TN
import gloomy_nes as GN
import worldmap_nes as W

BPM = 168
BEAT_SMP = 15750                          # 44 100 × 60 / 168, exacto
S16 = BEAT_SMP / SR / 4
BAR = 16 * S16
NB = 4
N = NB * 4 * BEAT_SMP                     # 252 000 muestras
MAJ, MIN, DOM = W.MAJ, W.MIN, W.DOM
D, G, A, B_, BB = 2, 7, 9, 11, 10
PRUEBAS = os.path.join(os.environ.get('FM_PRUEBAS', os.path.expanduser('~/FlappyMonster_pruebas')), 'boton_timer')

# Acordes por medio compás (raíz, calidad)
CHORDS = [(D, MAJ), (D, MAJ), (G, MAJ), (G, MAJ), (B_, MIN), (B_, MIN), (BB, MAJ), (A, DOM)]

# ── La melodía (compás, semicorchea, nota MIDI, duración en semicorcheas) ────────────────────────────────────
MEL = [
    # 1 Re: tresillo La-Fa#-La, y bordado Si-La que baja por Fa#-Mi
    (1, 0, 81, 3), (1, 3, 78, 3), (1, 6, 81, 2), (1, 8, 83, 2), (1, 10, 81, 2), (1, 12, 78, 2), (1, 14, 76, 2),
    # 2 Sol: el mismo dibujo, una tercera abajo (Re-Si-Re, Mi-Re-Si) y salta a la 5ª
    (2, 0, 74, 3), (2, 3, 71, 3), (2, 6, 74, 2), (2, 8, 76, 2), (2, 10, 74, 2), (2, 12, 71, 2), (2, 14, 74, 2),
    # 3 Si m: más alto (Fa#-Re-Fa#, Sol-Fa#-Re) y Do# de paso hacia el Re
    (3, 0, 78, 3), (3, 3, 74, 3), (3, 6, 78, 2), (3, 8, 79, 2), (3, 10, 78, 2), (3, 12, 74, 2), (3, 14, 73, 2),
    # 4 Si♭ (Re-Fa-SI♭ larga) → La7 (La-Mi-Sol, que sube por paso al La del compás 1)
    (4, 0, 74, 2), (4, 2, 77, 2), (4, 4, 82, 4), (4, 8, 81, 3), (4, 11, 76, 3), (4, 14, 79, 2),
]


def tval(b, st): return (b - 1) * BAR + st * S16


def chord_at(b, st): return CHORDS[(b - 1) * 2 + (st // 8)]


def pcs(ch): return {(ch[0] + iv) % 12 for iv in tuple(ch[1]) + (7,)}        # (La7 = La-Do#-Sol en W.DOM: la 5ª cuenta)


def check_melody():
    """Reglas de la casa: notas largas (≥ 3 semicorcheas) del acorde; una nota fuera del acorde llega y sale por
    paso y dura < 3 semicorcheas; más de la mitad de las notas a contratiempo; números de la melodía"""
    seq = [(b, st, n, d) for b, st, n, d in MEL]
    bad, inch, steps, longs = [], 0, 0, 0
    for i, (b, st, n, d) in enumerate(seq):
        inc = n % 12 in pcs(chord_at(b, st))
        inch += inc
        longs += d >= 3
        prv, nxt = seq[i - 1][2], seq[(i + 1) % len(seq)][2]
        if d >= 3 and not inc: bad.append(f'larga fuera del acorde: compás {b} st {st}')
        if not inc and (abs(n - prv) > 2 or abs(nxt - n) > 2 or d >= 3):
            bad.append(f'nota de paso mal resuelta: compás {b} st {st} ({n})')
    for i in range(len(seq)):
        steps += 0 < abs(seq[(i + 1) % len(seq)][2] - seq[i][2]) <= 2
    off = sum(st % 4 != 0 for _, st, _, _ in seq)
    k = len(seq)
    print(f'  melodía: {k} notas, a contratiempo {100 * off / k:.0f} %, del acorde {100 * inch / k:.0f} %, '
          f'por paso {100 * steps / k:.0f} %, largas {100 * longs / k:.0f} %, ámbito {min(x[2] for x in seq)}-{max(x[2] for x in seq)}')
    assert not bad, bad
    assert off * 2 > k
    return seq


# ── Instrumentos ─────────────────────────────────────────────────────────────────────────────────────────────
I_LEAD = W.I_LEAD                                                         # pulso 25 → 50 %, vibrato en las largas
I_HI = {'vol': [8, 8, 7, 7, 6], 'sus': 6, 'duty': 0.125, 'vib': (12, 0.18, 5.6)}   # 12,5 % una octava arriba
I_STAB = {'vol': [11, 8, 5, 3, 1], 'sus': 0, 'duty': 0.25}
TICK = [6, 3, 1]                                                          # tic-tac: ruido corto (metálico)
TOCK = [5, 2, 1]


def build():
    NF = F.frames_for(NB * BAR + 3)
    Cn = {k: Chan(NF) for k in ('lead', 'lead2', 'stab1', 'stab2', 'bass')}
    NZ = {k: Noise(NF) for k in ('hat', 'snare', 'tick')}
    for z in NZ.values():
        z.exact = True
    NS = int(NF * F.FRAME_S) + SR
    kick = np.zeros(NS)
    sn = np.zeros(NS)

    def drum(buf, s, t, g):
        i = int(round(t * SR))
        buf[i:i + len(s)] += s[:max(0, min(len(s), NS - i))] * g

    for b, st, n, d in check_melody():
        t0 = tval(b, st)
        t1 = t0 + d * S16 * 0.9
        play(Cn['lead'], t0, t1, n - 12, I_LEAD, release=2)
        play(Cn['lead2'], t0, t1, n, I_HI, release=2)
    for b in range(1, NB + 1):
        for st in range(0, 16, 2):                                          # bajo: corcheas raíz-octava
            r, q = chord_at(b, st)
            root = 43 + (r - 43) % 12                                       # Sol2..Fa#3: claro aun acelerado
            play(Cn['bass'], tval(b, st), tval(b, st) + 1.6 * S16, root + (12 if st % 4 == 2 else 0), W.I_TRI, q=q_tri, release=0)
        for st in (2, 6, 10, 14):                                           # acordes cortos a contratiempo
            r, q = chord_at(b, st)
            notes = [62 + (r - 62) % 12 + iv for iv in q]
            play(Cn['stab1'], tval(b, st), tval(b, st) + S16, notes[1], I_STAB, release=1)
            play(Cn['stab2'], tval(b, st), tval(b, st) + S16, notes[2], I_STAB, release=1)
        for st in range(16):
            tt = tval(b, st)
            if st in (0, 8) or (b == 4 and st == 10): drum(kick, TN.KICK, tt, 0.6)
            if st in (4, 12): NZ['snare'].hit(tt, 4, W.SNARE_N); drum(sn, TN.SNARE_BODY, tt, 0.35)
            if b == 4 and st in (13, 14, 15): NZ['snare'].hit(tt, 5, [9, 6, 3, 1]); drum(sn, TN.SNARE_BODY, tt, 0.2)   # redoble hacia el bucle
            if st % 4 == 2: NZ['hat'].hit(tt, 0, W.HAT, short=0)
            if st % 4 == 0: NZ['tick'].hit(tt, 2 if st % 8 == 0 else 4, TICK if st % 8 == 0 else TOCK, short=1)

    cut = lambda x: x[:N + 2 * SR] - np.mean(x[:N])
    pulse = lambda ch: cut(F.pulse_dac(F.render_pulse(Cn[ch])))
    base = F.tnd_dac(np.full(NS, 64 / 22638.0))
    S = {'lead': pulse('lead'), 'lead2': pulse('lead2'), 'stab': pulse('stab1') + pulse('stab2'),
         'bass': cut(F.tnd_dac(F.render_tri(Cn['bass']) / 8227.0)),
         'kick': cut(F.tnd_dac((kick + 64) / 22638.0) - base),
         'snare': cut(F.tnd_dac((sn + 64) / 22638.0) - base) + cut(F.tnd_dac(NZ['snare'].render() / 22638.0 * 12)),
         'hat': cut(F.tnd_dac(NZ['hat'].render() / 22638.0 * 12)),
         'tick': cut(F.tnd_dac(NZ['tick'].render() / 22638.0 * 12))}
    LV = {'lead': 0, 'lead2': -9, 'stab': 0, 'bass': +2, 'kick': +3, 'snare': 0, 'hat': -7, 'tick': -5}   # (lead ≤ ~17 % de la energía: regla de la casa)
    S = {k: GN.fold(v, N) for k, v in S.items()}
    g = GN.level(S, LV, 'lead')
    from scipy.signal import butter, sosfilt
    x = sosfilt(butter(2, 70, btype='high', fs=SR, output='sos'), sum(S[k] * g[k] for k in S))   # nada de barro grave
    side = 0.3 * (S['stab'] * g['stab'] * 0.5) + 0.3 * S['hat'] * g['hat']
    y = F.master(np.stack([x + side, x - side], 1), lufs=-11.5)
    GN.report('timer_switch', y, S, g, N)
    return y, S, g


def numbers(y, S, g):
    """Lo que se comprueba: duración exacta, costura del bucle, energía del lead, graves"""
    assert len(y) == N, len(y)
    m = y.mean(1)
    seam = abs(m[0] - m[-1])
    step = np.percentile(np.abs(np.diff(m)), 99.9)
    print(f'  bucle: {len(y)} muestras = {len(y) / SR:.4f} s ({NB} compases a {BPM} BPM); salto en la costura {seam:.4f} '
          f'(p99,9 de los saltos entre muestras {step:.4f})')
    tot = sum(np.mean((S[k] * g[k]) ** 2) for k in S)
    lead = sum(np.mean((S[k] * g[k]) ** 2) for k in ('lead', 'lead2')) / tot
    spec = np.abs(np.fft.rfft(m)) ** 2
    fr = np.fft.rfftfreq(len(m), 1 / SR)
    low = spec[fr < 120].sum() / spec.sum()
    print(f'  lead (+octava) {100 * lead:.0f} % de la energía; graves < 120 Hz {100 * low:.1f} % del espectro')
    assert seam < max(0.05, 3 * step)
    for rate in (1.0, 1.35):
        print(f'  a velocidad {rate}: {len(y) / SR / rate:.2f} s por vuelta, {BPM * rate:.0f} BPM')


def escribe_mid():
    import mido
    mid = mido.MidiFile(ticks_per_beat=480)
    tr = mido.MidiTrack()
    mid.tracks.append(tr)
    tr.append(mido.MetaMessage('set_tempo', tempo=int(60e6 / BPM), time=0))
    tr.append(mido.MetaMessage('key_signature', key='D', time=0))
    ev = []
    for b, st, n, d in MEL:
        t = ((b - 1) * 16 + st) * 120
        ev += [(t, 'note_on', n), (t + d * 120, 'note_off', n)]
    ev.sort(key=lambda e: (e[0], e[1] == 'note_on'))
    t = 0
    for tt, kind, n in ev:
        tr.append(mido.Message(kind, note=n, velocity=96, time=tt - t))
        t = tt
    mid.save(F.out('timer_switch', 'mid'))
    print('  ' + F.out('timer_switch', 'mid'))


def acelerada(y, vueltas=6):
    """Previa de cómo lo pone el juego: la velocidad (y el tono) sube de 1,0 a 1,35 en las últimas vueltas"""
    x = np.concatenate([y] * vueltas)
    n = len(x)
    rate = np.ones(n)
    k0 = n // 2
    rate[k0:] = np.linspace(1.0, 1.35, n - k0)
    pos = np.cumsum(rate)
    pos = pos[pos < n - 1]
    return np.stack([np.interp(pos, np.arange(n), x[:, c]) for c in range(2)], 1)


if __name__ == '__main__':
    print(f'¡Corre, Corre! (timer_switch): {BPM} BPM, {NB} compases ({N / SR:.3f} s)')
    y, S, g = build()
    numbers(y, S, g)
    if os.environ.get('REPORT'):
        sys.exit()
    os.makedirs(PRUEBAS, exist_ok=True)
    import jungla_nes as J
    J.enc(np.concatenate([y] * 4), os.path.join(PRUEBAS, 'timer_switch_x4.ogg'))
    J.enc(acelerada(y), os.path.join(PRUEBAS, 'timer_switch_acelerando.ogg'))
    open(os.path.join(PRUEBAS, 'LEEME.txt'), 'w').write(
        'timer_switch "¡Corre, Corre!" (boton temporizador). NO se ha escuchado: solo numeros.\n'
        'timer_switch_x4.ogg        = el bucle cuatro veces (5,714 s cada vuelta, 168 BPM, Re mayor)\n'
        'timer_switch_acelerando.ogg = 6 vueltas; desde la mitad la velocidad (y el tono) sube de 1,0 a 1,35 como en el juego\n'
        'Generador: tools/music/temporizador.py (INSTALL=1 escribe assets/music/jingles/timer_switch.ogg)\n')
    print(f'  previas en {PRUEBAS}/')
    if os.environ.get('INSTALL'):
        GN.export('timer_switch', y)
        escribe_mid()
