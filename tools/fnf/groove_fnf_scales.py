#!/usr/bin/env python3
# tools/fnf/groove_fnf_scales.py — las ESCALAS CROMÁTICAS de voz del mod de FNF (docs/design/fnf-groove-mod.md): el cangrejo y el
# monstruo "cantan" con voces de verdad de unos clips que dio el usuario (no están en el repo ni se suben). NO SE HA ESCUCHADO.
# Las reglas del usuario (su experiencia haciendo escalas para FNF) y la práctica de la comunidad (GameBanana, Chromatic Scale Generator):
#   · VARIAS sílabas por personaje, y se TURNAN POR LAS TECLAS (nota i → sílaba i mod N), como las escalas de FNF
#   · todas las sílabas NIVELADAS a la misma altura de base antes de hacer la escala (aplanadas cuadro a cuadro a la raíz: sin la
#     deriva ni el vibrato de quien las dijo) — si no, desafinan entre sí
#   · cada muestra EMPIEZA SONANDO: ni un instante de silencio delante (si no, en la canción las notas llegan tarde)
#   · largas: la vocal sostenida dura de sobra para las notas largas (HOLD s)
#   · que no se confundan: cada personaje, otra fuente, otro formante y otro machacado
#   cangrejo  DDDD.wav: sílabas con D (ataque seco, como un slap); formantes 4 semitonos abajo (grande); 11025 Hz, 6 bits
#   monstruo  AEIOU.wav: las cinco vocales largas, limpias; formantes 7 semitonos arriba (pequeño); 16000 Hz, 4 bits
# El resto de la altura se mueve conservando formantes (rubberband -F). Salida en ~/FlappyMonster_pruebas/fnf_groove/escalas/<quién>/:
#   <nota>.wav           LA ESCALA: una muestra por nota, DO2..FA6
#   <sílaba>/<nota>.wav  cada sílaba en todas las notas (para cambiar el reparto sin rehacer nada)
#   ../escala_<quién>.ogg  la escala seguida;  ../silabas_<quién>.ogg  cada sílaba ya nivelada, antes de la escala
#   ~/.venvs/fm-music/bin/python tools/fnf/groove_fnf_scales.py
import json, os, subprocess, tempfile
import numpy as np
import librosa, soundfile as sf
from scipy.ndimage import median_filter

DL = os.path.expanduser('~/Descargas')
OUT = os.path.expanduser('~/FlappyMonster_pruebas/fnf_groove/escalas')
SR = 44100
LO, HI = 36, 89                                                      # DO2 .. FA6 (la voz del monstruo llega a MI6)
HOLD = 1.5                                                           # s de cada sílaba (la canción sostiene hasta ~0,6 s)
GATE_DB = -20                                                        # dónde empieza a sonar: 20 dB bajo el pico (más abajo cogía
                                                                     # el aliento de antes de la vocal: 0,6 s en la A)
# (archivo, desde s, hasta s): cada sílaba sostenida, del análisis (altura estable, sonora)
SOURCES = {
    'crab': ('DDDD.wav', [(0.00, 4.18), (5.36, 10.74), (11.62, 15.59), (16.85, 25.03), (25.77, 29.13)]),
    'monster': ('AEIOU.wav', [(0.22, 6.69), (8.24, 14.90), (16.04, 22.21), (23.36, 32.11), (33.00, 41.11)]),
}
VOICE = {'crab': dict(root=43, formant=-4, hz=11025, bits=6), 'monster': dict(root=43, formant=7, hz=16000, bits=4)}


def start_at_sound(x, db=GATE_DB):
    """corta todo lo de delante del primer instante que suena (y 1 ms de entrada, para que no chasquee)"""
    pk = np.abs(x).max()
    i = int(np.argmax(np.abs(x) > pk * 10 ** (db / 20)))
    x = x[i:].copy()
    f = min(len(x), int(0.001 * SR)); x[:f] *= np.linspace(0, 1, f)
    return x


def flatten(z, target_midi):
    """nivela la altura: lectura con velocidad variable para que cada cuadro quede en target (sin deriva ni vibrato)"""
    hop = 256
    f0, vf, _ = librosa.pyin(z, fmin=55, fmax=700, sr=SR, hop_length=hop, frame_length=2048)
    f0 = np.where(vf, f0, np.nan)
    med = np.nanmedian(f0)
    f0 = np.where(np.abs(12 * np.log2(f0 / med)) > 3, np.nan, f0)   # (saltos de octava del detector: fuera)
    idx = np.arange(len(f0))
    good = ~np.isnan(f0)
    f0 = np.interp(idx, idx[good], f0[good])                         # (la consonante toma la altura de su vocal)
    f0 = median_filter(f0, 5)
    rate = np.interp(np.arange(len(z)) / hop, idx, librosa.midi_to_hz(target_midi) / f0)
    pos = np.cumsum(rate)
    pos = pos[pos < len(z) - 1]
    return np.interp(pos, np.arange(len(z)), z)


def rubberband(z, semis=0.0, formant=False):
    with tempfile.TemporaryDirectory() as d:
        i, o = os.path.join(d, 'i.wav'), os.path.join(d, 'o.wav')
        sf.write(i, z, SR)
        cmd = ['rubberband', '-q', '-p', f'{semis:.4f}', '--fine']
        if formant: cmd.append('-F')
        subprocess.run(cmd + [i, o], check=True, capture_output=True)
        return sf.read(o)[0]


def resample(z, semis):
    """el sampler de tracker: leer más rápido o más lento (mueve altura y formantes a la vez)"""
    r = 2 ** (semis / 12)
    return np.interp(np.arange(0, len(z) - 1, r), np.arange(len(z)), z)


def crush(z, hz, bits):
    step = SR / hz
    idx = (np.floor(np.arange(len(z)) / step) * step).astype(int)
    z = z[np.minimum(idx, len(z) - 1)]
    q = 2 ** (bits - 1)
    return np.round(z * q) / q


def pitch_of(z):
    f0, vf, _ = librosa.pyin(z[:int(1.0 * SR)], fmin=55, fmax=1500, sr=SR, hop_length=512)
    return float(np.nanmedian(librosa.hz_to_midi(f0[vf]))) if vf.any() else float('nan')


def pitch_sd(z):
    f0, vf, _ = librosa.pyin(z[:int(1.0 * SR)], fmin=55, fmax=700, sr=SR, hop_length=512)
    m = librosa.hz_to_midi(f0[vf])
    return float(np.std(m - np.median(m))) if len(m) > 2 else float('nan')


def note_name(m):
    return librosa.midi_to_note(m, unicode=False).replace('#', 's')


def enc(path, x):
    with tempfile.TemporaryDirectory() as t:
        w = os.path.join(t, 'x.wav'); sf.write(w, x, SR)
        subprocess.run(['ffmpeg', '-v', 'quiet', '-y', '-i', w, '-c:a', 'libvorbis', '-q:a', '6', path], check=True)
    print('  ' + path)


def build(who):
    v = VOICE[who]
    fn, cuts = SOURCES[who]
    y, _ = librosa.load(os.path.join(DL, fn), sr=SR, mono=True)
    d = os.path.join(OUT, who)
    os.makedirs(d, exist_ok=True)
    info, lvl = [], []
    for k, (a, b) in enumerate(cuts):
        z = start_at_sound(y[int(a * SR):int(b * SR)])[:int((HOLD + 0.3) * SR)]
        before, sd0 = pitch_of(z), pitch_sd(z)
        z = flatten(z, v['root'])                                    # 1. todas a la misma altura de base
        after, sd1 = pitch_of(z), pitch_sd(z)
        z = resample(z, v['formant'])                                # 2. el formante del personaje (y la altura con él)
        base = v['root'] + v['formant']
        z = start_at_sound(z)[:int(HOLD * SR)]
        fo = int(0.05 * SR); z[-fo:] *= np.linspace(1, 0, fo)
        lvl.append(z / (np.sqrt(np.mean(z[:int(0.5 * SR)] ** 2)) + 1e-9) * 0.15)
        cd = os.path.join(d, f'{k:02d}')
        os.makedirs(cd, exist_ok=True)
        for m in range(LO, HI + 1):
            x = rubberband(z, m - base, formant=True)                # 3. la nota, con los formantes quietos
            x = start_at_sound(x)                                     # (rubberband puede dejar algo de silencio delante)
            x = x / (np.sqrt(np.mean(x[:int(0.4 * SR)] ** 2)) + 1e-9) * 0.2
            x = np.clip(crush(x, v['hz'], v['bits']), -0.98, 0.98)
            x = x[int(np.argmax(np.abs(x) >= 2 / 2 ** (v['bits'] - 1))):]   # (el machacado pone a cero la entrada suave: fuera)
            sf.write(os.path.join(cd, f'{note_name(m)}.wav'), x.astype(np.float32), SR, subtype='PCM_16')
        info.append(dict(silaba=k, archivo=fn, desde=a, hasta=b, altura=round(before, 2), base=base))
        print(f'  {who} {k:02d}: {fn} {a:.2f}-{b:.2f} s; altura {before:.2f} (±{sd0:.2f}) → nivelada {after:.2f} (±{sd1:.2f}); '
              f'formante {v["formant"]:+d}')
    n = len(cuts)
    seq = []
    for i, m in enumerate(range(LO, HI + 1)):                        # la escala: nota i → sílaba i mod N
        x, _ = sf.read(os.path.join(d, f'{i % n:02d}', f'{note_name(m)}.wav'))
        sf.write(os.path.join(d, f'{note_name(m)}.wav'), x.astype(np.float32), SR, subtype='PCM_16')
        g = x[:int(0.45 * SR)].copy(); g[-200:] *= np.linspace(1, 0, 200)
        seq += [g, np.zeros(int(0.05 * SR))]
    lead = [int(np.argmax(np.abs(sf.read(os.path.join(d, f'{note_name(m)}.wav'))[0]) > 0)) / SR * 1000 for m in range(LO, HI + 1)]
    print(f'  {who}: silencio delante de cada nota, como mucho {max(lead):.1f} ms')
    json.dump(dict(voz=v, silabas=info, notas=[note_name(LO), note_name(HI)]), open(os.path.join(d, 'clips.json'), 'w'), indent=1)
    enc(os.path.join(OUT, f'escala_{who}.ogg'), np.concatenate(seq))
    enc(os.path.join(OUT, f'silabas_{who}.ogg'), np.concatenate([np.concatenate([z, np.zeros(int(0.3 * SR))]) for z in lvl]))


def main():
    for who in SOURCES: build(who)


if __name__ == '__main__':
    main()
