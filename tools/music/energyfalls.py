#!/usr/bin/env python3
# tools/music/energyfalls.py — "ENERGY FALLS" (v2): la canción recuperada del usuario, arreglada para el juego.
# PREVIAS para que el usuario elija; no toca assets/ ni el index.json. Se comprueba con números: NO SE HA ESCUCHADO.
#
# LAS FUENTES (originales fuera del repo: ~/FlappyMonster_originals/music/energyfalls/):
#   · tools/music/mid/energyfalls_prototipo.mid = la reconstrucción del usuario (185 BPM, Re menor, 48 compases): de
#     ella salen TAL CUAL la forma, el bajo (sus notas y su ritmo), la batería (cada golpe), los acordes del colchón
#     (sus voicings), los arpegios de la sección C y los barridos de pitch bend. Solo cambia el instrumento.
#   · la MELODÍA (compases 1-32): el RITMO del "acapela" del usuario (cacaacapela.wav: compases que alternan
#     2+3+3+3+3+2 — golpes 0 2 5 8 11 14 — y ocho corcheas) y las NOTAS del audio recuperado: la pista "other" de
#     demucs, blanqueada (menos la mediana de 2 compases por semitono: fuera el colchón) y plegada a clases de nota (la
#     melodía suena en tres octavas), leída en la 2ª semicorchea de cada nota (el sintetizador ataca lento). La voz no
#     está afinada (comprime los saltos): ajustar sus notas a la escala daba un 60 % de notas que no son las del audio;
#     así, 85 % (96 % entre las dos más fuertes; el resto es el colchón que se cuela). B = A medio tono abajo.
#
# LA FORMA (185 BPM; compás = 1,297 s): intro 4 + bucle 72 compases (5,2 s + 93,4 s)
#   INTRO 4  el groove del prototipo (compases 5-8: Fa Fa Do Do) sin melodía; un barrido que sube a la A.
#   A 16     el tema en Re menor (Rem Sib Fa Do ×2) — compases 1-16 del prototipo.
#   B 16     el tema medio tono abajo (Do#m La Mi Si · Do#m La Do Re) — compases 17-32 (los 29-32: el respiro de bombos).
#   C 16     los ARPEGIOS en Mi mayor y luego Fa# mayor — compases 33-48; acaba en Do# → Fa como el prototipo vuelve a Re.
#   D 8      RESPIRO (nuevo): los arpegios de C llevados a Re menor sobre Rem Sib Fa Do, la batería de los compases
#            29-32, el bajo en notas largas; redoble y barrido que sube.
#   A' 16    el tema con todo: la melodía con sus capas de octava (como la pista 2 del prototipo), hats en semicorcheas.
#
# TRES VARIANTES (todo igual menos el instrumento de la melodía y del arpegio central):
#   A "cuadrada"  dos pulsos del 2A03 (50 % y 25 %, el segundo desafinado unos centésimos: más ancho), vibrato.
#   B "sierra"    la sierra del VRC6 (la del prototipo era un Lead Saw), una octava abajo, con eco.
#   B2 "sierra_real" (la elegida por el usuario, 2026-12-02: B, pero con la melodía tal cual) la sierra en la octava REAL
#                 de la melodía (Fa5-Mi6, como el acapela y el prototipo) y SIN eco: el eco a 3 semicorcheas repetía cada
#                 nota encima de la siguiente y emborronaba el 2+3+3.
#   C "n163"      una onda N163 brillante (muchos armónicos, como un supersaw de chip), vibrato.
#   A, B y C con eco (3 semicorcheas) abierto en estéreo.
#
#   ~/.venvs/fm-music/bin/python tools/music/energyfalls.py [A B C] → previas en FlappyMonster_pruebas/musica/energyfalls/
#   REPORT=1 → solo números · INSTALL=1 ENERGYFALLS=A|B|B2|C → assets/music/bosses/energyfalls_intro|_loop.ogg (sin elegir)
import os, sys
import numpy as np
import mido

sys.path.insert(0, os.path.dirname(__file__))
import famicom as F
from famicom import SR, Chan, Noise, play, wavetable
import tentacle_nes as TN
import gloomy_nes as GN
import jungla_nes as J
import montana_nes as M
import tuffi as T                                                    # (su Rig: slap, sierra, pulsos; y CH4: acordes con 7ª)
import gm as GM

HERE = os.path.dirname(os.path.abspath(__file__))
PROTO = os.path.join(HERE, 'mid', 'energyfalls_prototipo.mid')
ORIG = os.path.expanduser('~/FlappyMonster_originals/music/energyfalls')
PRUEBAS = os.path.expanduser('~/FlappyMonster_pruebas/musica/energyfalls')
TRACK = 'energyfalls'
BPM, LUFS, CEILING = 185, -10.0, 0.70
VNAME = {'A': 'cuadrada', 'B': 'sierra', 'B2': 'sierra_real', 'C': 'n163'}
SCALE = {2, 4, 5, 7, 9, 10, 0}


# ══ LA MELODÍA (del acapela) ═══════════════════════════════════════════════════════════════════════════════════════
def r1(a, b, c, d, e, f):
    """compás 2+3+3+3+3+2 (golpes 0 2 5 8 11 14)"""
    return f"0:{a}/2 2:{b}/3 5:{c}/3 8:{d}/3 11:{e}/3 14:{f}/2"


def r2(*n):
    """ocho corcheas"""
    return ' '.join(f'{2 * i}:{x}/2' for i, x in enumerate(n))


# compases "largos" (pares): UNA nota repetida en 2+3+3+3+3+2 (el audio la sostiene; la voz la re-ataca) y la nota de
# paso al final; los de salto (5-6, 7-8) suben a la 5ª / la 8ª del acorde. Impares: ocho corcheas, leídas del audio
# recuperado (la segunda semicorchea de cada corchea, tras el ataque lento del sintetizador) y que la voz confirma.
# B es A medio tono abajo nota por nota (el audio de B es el más limpio, y coincide con el MIDI del prototipo).
A = [r1('F5', 'F5', 'F5', 'F5', 'F5', 'G5'), r2('A5', 'Bb5', 'A5', 'G5', 'A5', 'Bb5', 'C6', 'D6'),          # Rem
     r1('F5', 'F5', 'F5', 'F5', 'F5', 'G5'), r2('A5', 'Bb5', 'A5', 'G5', 'C6', 'Bb5', 'A5', 'Bb5'),         # Sib
     r1('F5', 'C6', 'C6', 'F5', 'F5', 'G5'), r2('A5', 'Bb5', 'A5', 'G5', 'C6', 'Bb5', 'A5', 'G5'),          # Famaj7
     r1('E5', 'C6', 'C6', 'E5', 'E5', 'F5'), r2('G5', 'A5', 'G5', 'F5', 'Bb5', 'A5', 'G5', 'F5')]           # Do
A = A * 2
B = [r1('E5', 'E5', 'E5', 'E5', 'E5', 'F#5'), r2('G#5', 'A5', 'G#5', 'F#5', 'G#5', 'A5', 'B5', 'C#6'),       # Do#m
     r1('E5', 'E5', 'E5', 'E5', 'E5', 'F#5'), r2('G#5', 'A5', 'G#5', 'F#5', 'B5', 'A5', 'E5', 'A5'),        # La (el Mi grave: el audio y el MIDI)
     r1('E5', 'B5', 'B5', 'E5', 'E5', 'F#5'), r2('G#5', 'A5', 'G#5', 'F#5', 'B5', 'A5', 'G#5', 'F#5'),     # Mi
     r1('D#5', 'B5', 'B5', 'D#5', 'D#5', 'E5'), r2('F#5', 'G#5', 'F#5', 'E5', 'A5', 'G#5', 'F#5', 'E5'),    # Si · Fa#ø/Do
     r1('E5', 'E5', 'E5', 'E5', 'E5', 'F#5'), r2('G#5', 'A5', 'G#5', 'F#5', 'G#5', 'A5', 'B5', 'C#6'),     # Do#m
     r1('E5', 'E5', 'E5', 'E5', 'E5', 'F#5'), r2('G#5', 'A5', 'G#5', 'F#5', 'B5', 'A5', 'E5', 'A5'),        # La (el Mi grave: el audio y el MIDI)
     r1('E5', 'B5', 'B5', 'E5', 'E5', 'F#5'), r2('G5', 'A5', 'G5', 'F#5', 'B5', 'A5', 'G5', 'F#5'),         # Domaj7
     r1('D5', 'B5', 'B5', 'D5', 'D5', 'E5'), r2('F#5', 'G5', 'F#5', 'E5', 'A5', 'G5', 'F#5', 'E5')]         # Re

# ══ LA ARMONÍA (la del colchón del prototipo, para las comprobaciones) ═════════════════════════════════════════════
H_IN = "Fmaj7 F C C"
H_A = "Dm Dm Bb Bb Fmaj7 F C C Dm Dm Bb Bb Fmaj7 F C C"
H_B = "C#m C#m A A E E B F#m7 C#m C#m A A Cmaj7 C D D"               # (el 24: Fa# La Do Mi sobre Do, como Fa#ø)
H_C = "E E E|A E A C A|C#m A|E F# F# E F# B D|C# B B|C#"
H_D = "Dm Dm Bb Bb F F C C"
# compás de la canción → compás del prototipo (0 = el primero) para el bajo, la batería, el colchón y el arpegio
SRC = {'intro': [4, 5, 6, 7], 'A': list(range(16)), 'B': list(range(16, 32)), 'C': list(range(32, 48)),
       'A2': list(range(16))}
D_DRUMS = [28, 29, 28, 29, 28, 29, 30, 31]
D_PAD = list(range(8))


def sections(v):
    return [('intro', H_IN, [''] * 4, 16, ''), ('A', H_A, A, 16, ''), ('B', H_B, B, 16, ''),
            ('C', H_C, [''] * 16, 16, ''), ('D', H_D, [''] * 8, 16, ''), ('A2', H_A, A, 16, '')]


J.TRACKS[TRACK] = dict(secs=sections, bpm=BPM, scale=SCALE, tonic=(2, J.MIN), lufs=LUFS, variants=tuple(VNAME),
                       title='Energy Falls', vname=VNAME)


# ══ EL PROTOTIPO ════════════════════════════════════════════════════════════════════════════════════════════════════
def load_proto():
    """{pista: {compás: [(semicorchea, nota, duración en semicorcheas, velocidad)]}}"""
    m = mido.MidiFile(PROTO)
    tpb16 = m.ticks_per_beat / 4
    out = {}
    for ti, tr in enumerate(m.tracks):
        now, on, ev = 0, {}, {}
        for x in tr:
            now += x.time
            if x.type == 'note_on' and x.velocity > 0: on[(x.channel, x.note)] = (now, x.velocity)
            elif x.type in ('note_off', 'note_on') and (x.channel, x.note) in on:
                s, vel = on.pop((x.channel, x.note))
                q = s / tpb16
                ev.setdefault(int(q // 16), []).append((q % 16, x.note, (now - s) / tpb16, vel))
        out[ti] = ev
    return out


P = load_proto()
BASS, PAD, ARP, DRUMS = P[5], P[4], P[3], P[7]

# ══ EL REPARTO ══════════════════════════════════════════════════════════════════════════════════════════════════════
M.WAVES.append(wavetable([1.0, 0.75, 0.6, 0.5, 0.42, 0.36, 0.3, 0.26, 0.22, 0.19, 0.16, 0.14]))   # brillante (casi sierra)
W_BRIGHT = len(M.WAVES) - 1
I_SQ = {'vol': [15, 14, 13, 13, 12, 12], 'sus': 12, 'vib': (16, 0.16, 5.6), 'duty': 0.5}
I_SQ2 = {'vol': [11, 10, 10, 9, 9, 9], 'sus': 9, 'vib': (16, 0.16, 5.6), 'duty': 0.25}
I_SAW = {'vol': [15, 14, 14, 13, 13, 12], 'sus': 12, 'vib': (16, 0.16, 5.6)}
I_N163 = {'vol': [13, 15, 14, 13, 13, 12], 'sus': 12, 'vib': (16, 0.18, 5.6), 'duty': W_BRIGHT}
I_THIN = {'vol': [8, 7, 6, 6, 5, 5], 'sus': 5, 'duty': 0.125}
I_ARP_LO = {'vol': [10, 8, 6, 5, 4], 'sus': 4, 'duty': 0.25}
I_ARP_TOP = {'vol': [8, 6, 4, 3, 2], 'sus': 2, 'duty': 0.125}
I_PAD = {'vol': [2, 3, 4, 5, 5, 5], 'sus': 5, 'vib': (24, 0.1, 4.5), 'duty': 1}
I_TRI = J.I_TRI
LEADS = ('lead', 'lead2', 'sawlead', 'cm', 'dbl', 'tri2')


class Rig(T.Rig):
    def __init__(self, sg):
        super().__init__(sg)
        NF = len(self.Cn['lead'].f)
        for k in ('lead2', 'tri2', 'pad3', 'fx', 'sk1', 'sk2', 'sk3', 'arp2', 'tom'): self.Cn[k] = Chan(NF)
        self.NZ['shk'] = Noise(NF); self.NZ['shk'].exact = True
        self.NZ['hat'].exact = True

    def mel(self, v, b, st, n, d, short=False):
        """una nota con el instrumento de la melodía de la variante (short: el arpegio, sin vibrato)"""
        g, rel = (0.8, 1) if short else (0.97, 2)
        nv = lambda i: dict(i, vib=(0, 0, 0)) if short else i
        if v == 'A':
            self.chip('lead', b, st, n, d, nv(I_SQ), gate=g, release=rel)
            self.chip('lead2', b, st, n + 0.08, d, nv(I_SQ2), gate=g, release=rel)
        elif v in ('B', 'B2'):                                           # (B2: en la octava real de la melodía)
            self.chip('sawlead', b, st, n - (12 if v == 'B' else 0), d, nv(I_SAW), q=F.q_saw, gate=g, release=rel)
        else:
            self.chip('cm', b, st, n, d, nv(I_N163), q=F.q_n163, gate=g, release=rel)

    def sweep(self, b, st, n, semis, frames, vol=12):
        """un barrido de pitch (los pitch bend del prototipo): un pulso que cae (o sube) `semis` en `frames` cuadros"""
        inst = {'vol': [int(x) for x in np.linspace(vol, 2, frames).round()], 'sus': 0, 'duty': 0.25,
                'drop': list(np.linspace(0, semis, frames))}
        play(self.Cn['fx'], self.sg.t(b, st), self.sg.t(b, st) + frames / F.FPS, n, inst, release=1)

    def clap(self, b, st, g=1.0):
        """la palmada del prototipo: ruido con dos ataques + el cuerpo DPCM flojo"""
        t = self.sg.t(b, st)
        self.NZ['snare'].hit(t, 3, [max(1, int(x * g + 0.5)) for x in (13, 6, 12, 9, 6, 4, 2, 1)])
        self.hit(self.sn, TN.SNARE_BODY, t, 0.5 * g)

    def ohat(self, b, st, g=1.0):
        self.NZ['hat'].hit(self.sg.t(b, st), 0, [max(1, int(x * g + 0.5)) for x in (8, 7, 6, 5, 4, 3, 3, 2, 2, 1, 1)])

    def chat(self, b, st, g=1.0):
        self.NZ['hat'].hit(self.sg.t(b, st), 0, [max(1, int(x * g + 0.5)) for x in (6, 3, 1)])


# ══ EL ARREGLO ══════════════════════════════════════════════════════════════════════════════════════════════════════
def drums(sg, R, b, src, extra_hats=False):
    """la batería del prototipo, golpe a golpe (2026-12-03, la reinstrumentación "más limpia": el bombo sigue siendo el
    DPCM de la casa; palmada, caja, hats y platillo, del kit GM con cada golpe cortado al entrar el siguiente, como
    los temas de jefe aprobados — antes eran ruido del 2A03)"""
    hats = set()
    for st, n, d, vel in DRUMS.get(src, []):
        g = vel / 110
        if n == 36: R.kick(b, st, g)
        elif n == 39:
            R.dr('clap', b, st, 39, min(127, vel + 6)); R.hit(R.sn, TN.SNARE_BODY, sg.t(b, st), 0.35 * g)
        elif n == 38: R.dr('gsn', b, st, 38, int(50 + 60 * g * (st / 15)))
        elif n == 46: R.dr('ghat', b, st, 46, int(80 * g)); hats.add(st)
        elif n == 42: R.dr('ghat', b, st, 42, int(90 * g)); hats.add(st)
        elif n == 49: R.dr('gcrash', b, st, 49, 100)
    if extra_hats:
        for st in range(1, 16, 2):
            if st not in hats: R.dr('ghat', b, st, 42, 52)


def bass(sg, R, b, src):
    """el bajo del prototipo (sus notas y su ritmo): el slap de los jefes y un triángulo debajo, como el 808"""
    for st, n, d, vel in BASS.get(src, []):
        R.sl(b, st, n, d, min(127, vel + 8))
        R.chip('bass', b, st, n, d, I_TRI, q=F.q_tri, gate=0.95, release=1)


def pad(sg, R, b, src):
    """(solo donde la canción va ligera: en las partes llenas el colchón son las cuerdas)"""
    """el colchón del prototipo en tres voces N163 (las tres notas más altas de su voicing, sin rozar la melodía)"""
    groups = {}
    for st, n, d, vel in PAD.get(src, []): groups.setdefault((st, d), []).append(n)
    for (st, d), ns in groups.items():
        ns = sorted(x for x in ns if 50 <= x <= 72)[-3:]            # (el cuerpo: 150-500 Hz)
        free = [x for x in ns if not R.rub(b, int(st), x, int(d), voice=LEADS)]
        for j, x in enumerate(free):
            R.chip(('pad1', 'pad2', 'pad3')[j], b, int(st), x, int(round(d)), I_PAD, q=F.q_n163, gate=0.98, release=6)


# LA SEGUNDA MELODÍA (sección C, 0:47 del original): el prototipo repite la misma escalera de Mi mayor (Fa# mayor en la
# segunda mitad) aunque el colchón cambie de acorde, y la apila en QUINTAS JUSTAS paralelas (Re#-La#, Mi#-Do). El audio
# recuperado sigue a los acordes: sobre Domaj7 (compás 38) suenan Sol y Re naturales, sobre Remaj7 (46) La natural,
# sobre Mi (43) Mi natural, y en Fa# no hay Do natural. Así que: cada nota de la escalera se lleva a la escala del acorde
# que suena (ARP_FIX) y la voz de arriba es la 5ª DE LA ESCALA (no la justa). La línea que canta es la de abajo (la que
# el audio deja más fuerte): esa va con el instrumento de la melodía.
SCALE_E = [4, 6, 8, 9, 11, 1, 3]
SCALE_FS = [6, 8, 10, 11, 1, 3, 5]
ARP_FIX = {(37, 0): {8: 7, 3: 2, 1: 0},                              # Domaj7/Mi: Sol, Re y Do naturales
           (42, 0): {5: 4}, (42, 1): {5: 4},                         # Mi(add9): Mi natural
           (45, 0): {10: 9, 5: 4},                                   # Remaj7: La y Mi naturales
           (45, 1): {5: 4}}


def arp_scale(src, half):
    base = SCALE_E if src < 40 else SCALE_FS
    fx = ARP_FIX.get((src, half), {})
    return [fx.get(p, p) for p in base]


def arp_note(n, sc):
    """la nota de la escalera en la escala del acorde (y su grado)"""
    base = SCALE_E if sc[0] == 4 else SCALE_FS
    pc = n % 12
    if pc not in base: return n, None
    k = base.index(pc)
    return n + ((sc[k] - pc + 6) % 12 - 6), k


def arp(sg, R, b, src, v):
    """la segunda melodía: la línea de abajo de la escalera con el instrumento de la melodía; su 5ª de la escala (pulso
    25 %) y su octava (pulso 12,5 %) encima, flojas"""
    by = {}
    for st, n, d, vel in ARP.get(src, []): by.setdefault(st, []).append((n, d))
    for st, ns in by.items():
        st = int(st)
        sc = arp_scale(src, 0 if st < 8 else 1)
        n0, d = min(ns)
        d = max(1, int(round(d)))
        n, k = arp_note(n0, sc)
        R.mel(v, b, st, n, d, short=True)
        R.notes.setdefault('arp', []).append((sg.q(b, st), sg.q(b, st + d), n))
        R.chip('cm', b, st, n + 12, d, I_BELL, q=F.q_n163, gate=0.8, release=1)      # (la octava: campana N163)


E_MAJ = [4, 6, 8, 9, 11, 1, 3]
D_MIN = [2, 4, 5, 7, 9, 10, 0]


def arp_dm(sg, R, b, k, v):
    """el respiro: el arpegio de los compases 33-34 llevado por grados a Re menor, desde la raíz de cada acorde"""
    src = 32 + (k - 1) % 2
    root_deg = {2: 0, 10: 5, 5: 2, 0: 6}[sg.chord(b, 0)[0]]
    by = {}
    for st, n, d, vel in ARP.get(src, []): by.setdefault(st, []).append((n, d))
    for st, ns in sorted(by.items()):
        n, d = min(ns)
        pc = n % 12 if n % 12 in E_MAJ else (n - 1) % 12                   # (el La# de Si mayor: como el La)
        steps = E_MAJ.index(pc) + 7 * ((n - 64) // 12) + root_deg
        x = 62 + 12 * (steps // 7) + (D_MIN[steps % 7] - 2) % 12
        while x > 86: x -= 12
        while x < 62: x += 12
        st, d = int(st), max(1, int(round(d)))
        R.mel(v, b, st, x, d, short=True)


def play_melody(sg, R, v):
    for b, st, n, d in sg.mel:
        tag, k = sg.tag[b - 1], sg.pos[b - 1]
        R.mel(v, b, st, n, d)
        if (tag in ('A', 'B') and k > 8) or tag == 'A2':
            R.chip('dbl', b, st, n + 12, d, I_THIN, gate=0.95, release=2)            # (la capa de octava de arriba)


def rise(sg, R, b):
    """el barrido que sube dos octavas en dos compases (el del final del prototipo)"""
    R.sweep(b, 0, 60, 24, int(2 * sg.BAR * F.FPS), 11)


# ══ EL RELLENO (2026-12-03, el usuario: "la canción está prácticamente vacía, casi nada de acompañamiento,
# instrumentación ni percusión"): capas nuevas sobre los acordes REALES del colchón del prototipo y su pulso; el bajo y
# la batería del prototipo siguen tal cual debajo. Crecen por secciones (DENS: 1 poco … 4 todo).
# LA REINSTRUMENTACIÓN (2026-12-03, el usuario: "más limpia, manteniendo el estilo retro/chiptune con toques modernos como
# el slap"; como Groove, Tuffi y Vendaval): el chip canta y da color (la sierra, la campana N163, los barridos, el bombo
# DPCM), lo moderno acompaña limpio — clavinet funk a contratiempo, cuerdas de colchón, golpes de metal sintético,
# percusión GM cortada. Un solo colchón a la vez y una sola voz de arpegio (antes: tres colchones y pulsos zumbando).
I_BELL = {'vol': [11, 8, 6, 4, 3, 2, 1], 'sus': 0, 'duty': 0}        # (onda 0 del N163: caja de música)
CLAV, STRINGS, SYNBRASS = 7, 48, 62
M.TIGHT_KEYS = M.TIGHT_KEYS + ('clav', 'bstab', 'ghat', 'clap')


def dens(tag, k):
    if tag == 'intro': return 1 if k <= 2 else 2
    if tag == 'A': return 2 if k <= 8 else 3
    if tag == 'B': return 1 if k >= 13 else 3                            # (13-16: el respiro de bombos del prototipo)
    if tag == 'C': return 3
    if tag == 'D': return 1 if k <= 4 else 2
    return 4                                                             # A'


def pad_at(src, st):
    """las notas del colchón del prototipo que suenan en (compás, semicorchea)"""
    best = []
    for s0, n, d, vel in PAD.get(src, []):
        if s0 <= st < s0 + d + 0.5: best.append(n)
    return sorted(set(best))


def voiced(pcs, lo, nn):
    out, x = [], lo
    while len(out) < nn and x < lo + 24:
        if x % 12 in pcs: out.append(x)
        x += 1
    return out


def stabs(sg, R, b, src, lvl):
    """el clavinet funk a contratiempo (las corcheas débiles), bajo la melodía, sin rozarla"""
    sts = (2, 6, 10, 14) if lvl < 4 else (2, 3, 6, 10, 11, 14)
    for st in sts:
        pcs = {n % 12 for n in pad_at(src, st)}
        if not pcs: continue
        ns = [n for n in voiced(pcs, 55, 4) if not R.rub(b, st, n, 1, voice=LEADS)][:3]
        for n in ns:
            R.gm('clav', CLAV, b, st, n, 1, 96 if st % 4 == 2 else 74, gate=0.55)


def arp16(sg, R, b, src):
    """semicorcheas por las notas del acorde (sube y baja) en la campana del N163, bajo la melodía"""
    for st in range(16):
        pcs = {n % 12 for n in pad_at(src, st)}
        if not pcs: continue
        tones = voiced(pcs, 62, 4)
        n = tones[(0, 1, 2, 3, 2, 1, 2, 3)[st % 8] % len(tones)]
        if not R.rub(b, st, n, 1, voice=LEADS): R.chip('cm', b, st, n, 1, I_BELL, q=F.q_n163, gate=0.8, release=1)


def pops(sg, R, b, src):
    """el slap: la misma nota del bajo del prototipo, y su octava en el contratiempo (pop flojo)"""
    for st, n, d, vel in BASS.get(src, []):
        if d >= 3: R.sl(b, st + 2, n + 12, 1, 78)


def hats(sg, R, b, src, lvl):
    """hats cerrados GM donde el prototipo no tiene; shaker en semicorcheas (3+) y pandereta en 2 y 4 (4)"""
    have = {int(st) for st, n, d, vel in DRUMS.get(src, []) if n in (42, 46)}
    for st in range(16):
        if st in have: continue
        if st % 4 == 2: R.dr('ghat', b, st, 42, 72)
        elif st % 2 == 1 and lvl >= 3: R.dr('ghat', b, st, 42, 44)
    if lvl >= 3:
        for st in range(16): R.dr('gshk', b, st, 82, 70 if st % 2 else 46)
    if lvl >= 4:
        for st in (4, 12): R.dr('tamb', b, st, 54, 78)


def toms(sg, R, b):
    """redoble de toms GM al final de la frase"""
    for i, st in enumerate((12, 13, 14, 15)):
        R.dr('gtom', b, st, (50, 48, 47, 45)[i], 96 + 6 * i)


def revcym(sg, R, b):
    """platillo al revés que llega al tiempo 1 del compás b"""
    t = sg.t(b, 0)
    R.gmt('revcym', 119, t - 1.35, t + 0.05, 60, 84)


def fill(sg, R, b, tag, k, L, src, dsrc=None):
    """src = el compás del prototipo de donde salen los acordes; dsrc = el de la batería (el respiro las mezcla)"""
    dsrc = src if dsrc is None else dsrc
    lvl = dens(tag, k)
    hats(sg, R, b, dsrc, lvl)
    if lvl >= 2: stabs(sg, R, b, src, lvl); pops(sg, R, b, src)
    if lvl >= 3 and tag != 'C': arp16(sg, R, b, src)
    if lvl >= 3: M.pad_gm(sg, R, b, STRINGS, 72 if lvl == 3 else 82, key='strings', lo=55)
    if lvl >= 3 and k % 8 == 1: R.chord_gm('bstab', SYNBRASS, b, 0, 3, 104, 55, nn=3, gate=0.7)
    if k % 8 == 0 and tag != 'D' and not any(n == 38 for st, n, d, vel in DRUMS.get(dsrc, [])): toms(sg, R, b)
    if k % 8 == 1 and k > 1: R.dr('gcrash', b, 0, 49, 96)


def arrange(sg, R, v):
    play_melody(sg, R, v)
    for b0 in sg.starts[1:]:
        if b0 > 1: revcym(sg, R, b0)
    for b in range(1, sg.NB + 1):
        tag, k, L = sg.tag[b - 1], sg.pos[b - 1], sg.slen[b - 1]
        if tag == 'D':
            drums(sg, R, b, D_DRUMS[k - 1])
            r = sg.chord(b, 0)[0]
            if k % 2 == 1:                                                   # (el bajo, en notas largas)
                n = 34 + (r - 34) % 12
                R.sl(b, 0, n, 30, 104); R.chip('bass', b, 0, n, 30, I_TRI, q=F.q_tri, gate=0.97, release=2)
            pad(sg, R, b, D_PAD[k - 1])
            arp_dm(sg, R, b, k, v)
            fill(sg, R, b, tag, k, L, D_PAD[k - 1], D_DRUMS[k - 1])
            if k == 1: R.dr('gcrash', b, 0, 49, 96)
            if k == L - 1: rise(sg, R, b)
            continue
        src = SRC[tag][k - 1]
        drums(sg, R, b, src, extra_hats=(tag == 'A2'))
        bass(sg, R, b, src)
        if dens(tag, k) <= 2: pad(sg, R, b, src)
        if tag == 'C': arp(sg, R, b, src, v)
        fill(sg, R, b, tag, k, L, src)
        if k == 1 and tag in ('A', 'B', 'C', 'A2'):                           # (los barridos que caen, como el prototipo)
            for i, n in enumerate({'A': (81, 82, 82), 'A2': (81, 82, 82), 'B': (80, 81, 81), 'C': (83,)}[tag]):
                R.sweep(b, 4 * i, n, -12, 18, 10)
        if tag in ('intro', 'C') and k == L - 1: rise(sg, R, b)


# ══ LA MEZCLA ═══════════════════════════════════════════════════════════════════════════════════════════════════════
LV = {'lead': 0, 'dbl': -11, 'pad': -8, 'fx': -12, 'bass': -2, 'tri': -10, 'kick': -3, 'snare': -6, 'crash': -9,
      'clav': -5, 'strings': -6, 'bstab': -7, 'cm': -11, 'clap': -2, 'gsn': -4, 'ghat': -10, 'gshk': -14, 'tamb': -13,
      'gtom': -5, 'gcrash': -8, 'revcym': -10}
LEAD_GROUP = ('lead',)
DRUM_GROUP = ('kick', 'snare', 'crash', 'clap', 'gsn', 'ghat', 'gshk', 'tamb', 'gtom', 'gcrash', 'revcym')
ACC_GROUP = ('dbl', 'pad', 'fx', 'tri', 'clav', 'strings', 'bstab', 'cm')
BACKING = 3.5


def build(v):
    sg = J.Song(TRACK, v)
    R = Rig(sg)
    arrange(sg, R, v)
    n = int(round(sg.NB * sg.BAR * SR))
    at = int(round(sg.INTRO * sg.BAR * SR))
    L = n + 5 * SR
    S = M.render_stems(R, n, L, True, at / SR)
    def cut(x):
        x = x[:L] - np.mean(x[:n])
        return np.concatenate([x, np.zeros(L - len(x))]) if len(x) < L else x
    has = lambda k: np.abs(R.Cn[k].v).max() > 0
    if 'bass' in S: S['tri'] = S.pop('bass')
    y = GM.cached(R.slap, L)
    S['bass'] = np.concatenate([y[M.GM_LAT:], np.zeros(M.GM_LAT)])
    if v == 'A':
        S['lead'] = S['lead'] + 0.55 * cut(F.pulse_dac(F.render_pulse(R.Cn['lead2'])))
    elif v in ('B', 'B2'):
        S['lead'] = cut(F.render_saw(R.Cn['sawlead']) * 0.0035)
    else:
        S['lead'] = S.pop('cm')
    for k in ('swirl', 'solo', 'fx'):
        if has(k): S[k] = cut(F.pulse_dac(F.render_pulse(R.Cn[k])))
    if has('tri2'): S['tri2'] = cut(F.tnd_dac(F.render_tri(R.Cn['tri2']) / 8227.0))
    if has('pad3'): S['pad'] = S.get('pad', 0) + cut(F.render_wave(R.Cn['pad3'], M.WAVES) * 0.0075)
    S['stab'] = sum(cut(F.pulse_dac(F.render_pulse(R.Cn[k]))) for k in ('sk1', 'sk2', 'sk3'))
    if has('arp2'): S['arp2'] = cut(F.pulse_dac(F.render_pulse(R.Cn['arp2'])))
    if has('tom'): S['tom'] = cut(F.tnd_dac(F.render_tri(R.Cn['tom']) / 8227.0))
    S['shk'] = cut(F.tnd_dac(R.NZ['shk'].render() / 22638.0 * 12))
    from scipy.signal import butter, sosfilt
    hp = butter(2, 30, btype='high', fs=SR, output='sos')
    S = {k: sosfilt(hp, x) for k, x in S.items() if np.abs(x).max() > 0}
    g = GN.level(S, {k: LV.get(k, -10) + (0 if k in LEAD_GROUP else BACKING) for k in S}, 'lead')
    # el eco de la melodía (3 semicorcheas), abierto: las repeticiones van a los lados
    s16 = 60.0 / BPM / 4
    wet = GN.delay(S['lead'], 3 * s16, 0.32, 3, 4500)[:L] - S['lead'] if v != 'B2' else np.zeros(L)   # (B2: sin eco)
    x = sum(S[k] * g[k] for k in S) + 0.35 * wet * g['lead']
    sd = lambda k, w: S[k] * g[k] * w if k in S else 0.0
    side = 0.45 * wet * g['lead'] + sd('pad', 0.25) - sd('dbl', 0.2) + sd('fx', 0.4) + sd('clav', 0.3) \
        - sd('strings', 0.25) + sd('cm', 0.35) + sd('ghat', 0.3) - sd('gshk', 0.35) + sd('tamb', 0.3) - sd('gtom', 0.25) \
        + sd('bstab', 0.15)
    st = np.stack([GN.fold(x + side, n, at), GN.fold(x - side, n, at)], 1)
    st = F.master(st, lufs=LUFS, ceiling=CEILING)
    S = {k: GN.fold(s, n, at) for k, s in S.items()}
    return sg, R, S, g, st, n, at


# ══ INFORME (números: NO se ha escuchado) ═══════════════════════════════════════════════════════════════════════════
def report(v, sg, R, S, g, y, n, at):
    mn = T.melody_numbers(sg)
    print(f'── {TRACK} {v} melodía: {mn["notes"]} notas {mn["lo"]}-{mn["hi"]} · del acorde {100 * mn["ct"]:.0f} % · por grado {100 * mn["step"]:.0f} % · '
          f'repetidas {100 * mn["rep"]:.0f} % · a contratiempo {100 * mn["off"]:.0f} %')
    tot = sum(np.mean((S[k][:n] * g[k]) ** 2) for k in S)
    grp = lambda ks: 100 * sum(np.mean((S[k][:n] * g[k]) ** 2) for k in ks if k in S) / tot
    lufs = F.loudness(y)
    print(f'  intro {at / SR:.2f} s + bucle {(n - at) / SR:.2f} s ({(n - at) / (sg.BAR * SR):.4f} compases) · {lufs:.1f} LUFS, pico {np.abs(y).max():.2f}')
    print(f'  energía: melodía {grp(LEAD_GROUP):.0f} %, batería {grp(DRUM_GROUP):.0f} %, bajo {grp(("bass",)):.0f} %, acompañamiento {grp(ACC_GROUP):.0f} %')
    print('  ' + ' '.join(f'{k} {100 * np.mean((S[k][:n] * g[k]) ** 2) / tot:.1f}' for k in sorted(S, key=lambda k: -np.mean((S[k][:n] * g[k]) ** 2))))
    tot_cl = 0
    for k, notes in R.notes.items():
        if k in LEADS or k == 'arp' or not notes: continue
        cl = [c for c in J.clashes(sg, sg.mel, notes) if not all(T._pc(x) in sg.tones(c[0], c[1]) for x in c[2:])]
        tot_cl += len(cl)
        if cl: print(f'    choques melodía / {k} (≥ corchea): {len(cl)} {cl[:6]}')
    print(f'    choques melodía / resto: {tot_cl}')
    span = lambda b0, L_: (int((b0 - 1) * sg.BAR * SR), int((b0 - 1 + L_) * sg.BAR * SR))
    def db(a, b_):
        z = sum(S[k][a:b_] * g[k] for k in S)
        return 10 * np.log10(np.mean(np.asarray(z) ** 2) + 1e-12)
    r_ = db(*span(sg.starts[1], 16))
    secs = ' '.join(f'{sg.tag[b0 - 1]} {db(*span(b0, sg.slen[b0 - 1])) - r_:+.1f}' for b0 in sg.starts)
    print('  sonoridad por sección vs A (dB): ' + secs)
    return dict(lufs=lufs, loop=n - at, intro=at, ncl=tot_cl, lead=grp(LEAD_GROUP), peak=np.abs(y).max(), secs=secs)


# ══ LA COMPROBACIÓN DE LA MELODÍA: tu voz a un lado, la melodía transcrita al otro, sobre la canción recuperada ══════
def check_preview(sg, path, left='cacaacapela.wav'):
    """los compases 1-32 a 185 BPM como el prototipo: izquierda = el acapela, derecha = la melodía (un pulso simple),
    y la canción recuperada flojita en el centro"""
    import soundfile as sf
    va, _ = sf.read(os.path.join(ORIG, left))
    so, _ = sf.read(os.path.join(ORIG, 'audio [music].wav'))
    va = va.mean(1) if va.ndim == 2 else va
    so = so.mean(1) if so.ndim == 2 else so
    Lm = int(32 * sg.BAR * SR) + SR
    ch = Chan(F.frames_for(Lm / SR + 1))
    a0 = sg.starts[1]
    for b, st, n, d in sg.mel:
        if a0 <= b < a0 + 32:
            t0 = (b - a0) * sg.BAR + st * sg.BAR / 16
            play(ch, t0, t0 + d * sg.BAR / 16 * 0.9, n, {'vol': [12, 11, 10, 10], 'sus': 10, 'duty': 0.5}, release=1)
    mel = F.pulse_dac(F.render_pulse(ch))
    fit = lambda z: np.concatenate([z, np.zeros(Lm)])[:Lm]
    va, so, mel = fit(va), fit(so), fit(mel)
    norm = lambda z: z / (np.sqrt(np.mean(z ** 2)) + 1e-9)
    bg = 0.15 if left == 'cacaacapela.wav' else 0.0
    y = np.stack([0.6 * norm(va) + bg * norm(so), 0.35 * norm(mel) + bg * norm(so)], 1)
    J.enc(0.5 * y / np.abs(y).max(), path)


def check_arp(path):
    """la segunda melodía (compases 33-48 del original, 0:41-1:02): izquierda la canción recuperada, derecha la línea
    de abajo de la escalera ya corregida (un pulso simple)"""
    import soundfile as sf
    so, _ = sf.read(os.path.join(ORIG, 'audio [music].wav'))
    so = so.mean(1) if so.ndim == 2 else so
    BAR = 4 * 60.0 / BPM
    t0, Lm = 32 * BAR, int(16 * BAR * SR) + SR
    ch = Chan(F.frames_for(Lm / SR + 1))
    for src in range(32, 48):
        for st, n0, d, vel in ARP.get(src, []):
            if n0 != min(x[1] for x in ARP[src] if x[0] == st): continue
            n, _ = arp_note(n0, arp_scale(src, 0 if st < 8 else 1))
            t = (src - 32) * BAR + st * BAR / 16
            play(ch, t, t + d * BAR / 16 * 0.85, n, {'vol': [12, 10, 8, 7], 'sus': 7, 'duty': 0.5}, release=1)
    mel = F.pulse_dac(F.render_pulse(ch))
    fit = lambda z: np.concatenate([z, np.zeros(Lm)])[:Lm]
    so, mel = fit(so[int(t0 * SR):]), fit(mel)
    norm = lambda z: z / (np.sqrt(np.mean(z ** 2)) + 1e-9)
    y = np.stack([0.6 * norm(so), 0.35 * norm(mel)], 1)
    J.enc(0.5 * y / np.abs(y).max(), path)


def mmss(t):
    return f'{int(t // 60)}:{t % 60:04.1f}'


DESC = {'intro': 'INTRO: el groove del prototipo (Fa Fa Do Do) sin melodía; barrido que sube',
        'A': 'A: el tema en Re menor (tu melodía), bajo y batería del prototipo',
        'B': 'B: el tema medio tono abajo (Do#m…), los compases de bombos y el redoble',
        'C': 'C: los arpegios en Mi y Fa# mayor; vuelve a Re como el prototipo',
        'D': 'D: RESPIRO (nuevo): los arpegios en Re menor, bajo largo; barrido que sube',
        'A2': "A': el tema con todo: capas de octava arriba y abajo, hats en semicorcheas"}


def readme(sg, nums):
    t = ['ENERGY FALLS v2 — tu canción recuperada, arreglada para el juego',
         'tools/music/energyfalls.py. NO SE HA ESCUCHADO: comprobado solo con números. El oído es el tuyo.',
         '',
         'De tu MIDI salen tal cual: la forma, el BAJO (notas y ritmo: el slap y un triángulo debajo, como el 808),',
         'la BATERÍA (cada golpe: bombo DPCM, palmada, hats y platillos de ruido), los acordes del colchón (N163), los',
         'arpegios de C y los barridos de pitch bend (pulsos que caen / suben). La MELODÍA (A y B) sale de tu acapela:',
         'el ritmo y el contorno de tu voz, las notas ajustadas a la tonalidad y a los acordes de la canción.',
         '',
         'COMPRUEBA PRIMERO LA MELODÍA: energyfalls_melodia_vs_cancion.ogg = compases 1-32 a 185 BPM; izquierda la',
         'canción recuperada, derecha la melodía transcrita (un pulso simple). (_vs_tu_voz: lo mismo con tu acapela.)',
         'Si una nota no es, dime el compás (o el segundo) y cómo debería ir.',
         '',
         'LAS TRES VARIANTES (todo igual menos el instrumento de la melodía y del arpegio):',
         '  A cuadrada  dos pulsos del 2A03 (50 % + 25 % algo desafinado), vibrato',
         '  B sierra    la sierra del VRC6 (tu prototipo era un Lead Saw), una octava abajo y con eco',
         '  B2 sierra_real  la misma sierra en la octava REAL de tu melodía y SIN eco (las notas de la comparación, tal cual)',
         '  C n163      una onda N163 brillante, casi un supersaw de chip',
         '  (A, B y C con eco de 3 semicorcheas abierto en estéreo)',
         '',
         'ARCHIVOS: energyfalls_<v>_preview.ogg / .mp3 (intro + el bucle dos veces), _intro.ogg, _loop.ogg, .mid.',
         '',
         'SECCIONES (tiempos de la previa):']
    for b0 in sg.starts:
        t.append(f'  {mmss((b0 - 1) * sg.BAR)}  {DESC[sg.tag[b0 - 1]]}')
    lp = (sg.NB - sg.INTRO) * sg.BAR
    t.append(f'  {mmss(sg.NB * sg.BAR)}  el bucle empieza otra vez (+ {mmss(lp)})')
    t += ['', 'NÚMEROS:'] + nums
    return '\n'.join(t) + '\n'


if __name__ == '__main__':
    which = [a for a in sys.argv[1:] if a in VNAME] or list(VNAME)
    if os.environ.get('INSTALL'): which = [os.environ['ENERGYFALLS']]
    os.makedirs(PRUEBAS, exist_ok=True)
    nums = []
    for v in which:
        sg, R, S, g, y, n, at = build(v)
        r = report(v, sg, R, S, g, y, n, at)
        nums.append(f'  {v} {VNAME[v]}: intro {r["intro"] / SR:.2f} s + bucle {r["loop"] / SR:.2f} s, {r["lufs"]:.1f} LUFS, '
                    f'melodía {r["lead"]:.0f} % de la energía; choques {r["ncl"]}; secciones (dB frente a A): {r["secs"]}')
        if os.environ.get('REPORT'): continue
        if os.environ.get('INSTALL'):
            J.export(y, at, os.path.join(F.MUSIC_DIR, 'bosses', TRACK))
            J.write_mid(os.path.join(HERE, 'mid', TRACK + '.mid'), sg, R)
            print(f'  instalada {v} {VNAME[v]} en assets/music/bosses/{TRACK}_intro|_loop.ogg')
            continue
        base = os.path.join(PRUEBAS, f'{TRACK}_{v}_{VNAME[v]}')
        J.export(y, at, base)
        pv = np.concatenate([y, y[at:]])
        J.enc(pv, base + '_preview.ogg')
        T.enc_mp3(pv, base + '_preview.mp3')
        J.write_mid(base + '.mid', sg, R)
    if not os.environ.get('REPORT') and not os.environ.get('INSTALL'):
        for f in os.listdir(PRUEBAS):
            if '_chip' in f or '_synth' in f or f.endswith('_costura.ogg'): os.remove(os.path.join(PRUEBAS, f))   # (la v1)
        if os.path.isdir(ORIG):
            check_preview(sg, os.path.join(PRUEBAS, 'energyfalls_melodia_vs_tu_voz.ogg'))
            check_preview(sg, os.path.join(PRUEBAS, 'energyfalls_melodia_vs_cancion.ogg'), 'audio [music].wav')
            check_arp(os.path.join(PRUEBAS, 'energyfalls_melodia2_vs_cancion.ogg'))
        with open(os.path.join(PRUEBAS, 'LEEME.txt'), 'w') as f:
            f.write(readme(sg, nums))
        print(f'  previas en {PRUEBAS}')
