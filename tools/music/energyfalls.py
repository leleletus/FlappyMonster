#!/usr/bin/env python3
# tools/music/energyfalls.py — "ENERGY FALLS": tema nuevo a partir del prototipo recuperado del usuario
# (~/Escritorio/ENERGYFALLS/cancion_recuperada_limpia (1).mid: 185 BPM, Re menor, 48 compases — A en Re menor con
# "nota larga + carrerilla de corcheas" sobre Rem Sib Fa Do, B igual medio tono abajo, C un arpegio de semicorcheas en
# Mi mayor que sube un tono a Fa# mayor). PREVIAS para que el usuario elija; no toca assets/ ni el index.json.
# Se comprueba con números: NO SE HA ESCUCHADO.
#
# LO QUE SE QUEDA DEL PROTOTIPO (regla 10 de la guía: su ritmo y su perfil, el resto propio):
#   · el TEMA: un compás de nota larga y un compás de carrerilla que gira y salta arriba; aquí en 3+3+2 (el ritmo de la
#     banda) y con las notas de paso entrando y saliendo por grado.
#   · el GANCHO del estribillo: la escala que sube en semicorcheas y CAE (la "cascada": energy falls).
#   · la SUBIDA de tono del último estribillo (+2: Re menor → Mi menor), con su vuelta compuesta (T).
# LO DE LA CASA: pulso 2A03 con barrido de duty, sierra VRC6, triángulo de sub-bajo, colchón N163, remolino de pulso,
#   SLAP de los jefes con patrones de funk (groove_island.py), DPCM y ruido; la llamada (La-Re-Fa-La) en la fanfarria de
#   la intro; un giro oscuro (el napolitano Mi♭ → La7 en la vuelta); silencio antes de cada estribillo.
#
# LA FORMA (Re menor, 180 BPM; compás = 1,333 s = 58 800 muestras): intro 8 (10,7 s) + bucle 76 (101,3 s)
#   INTRO 8  el gancho del estribillo de adelanto en un pulso fino con eco (1-4), LA LLAMADA en la sierra (5-7), golpes
#            0 3 6 y medio compás vacío (8; igual que el final del bucle: la costura es la misma entrada).
#   A 16     LA ESTROFA: el tema (pregunta Rem Sib Fa Do · respuesta Rem Sib Solm La7); slap funk, acordes a contratiempo.
#   P 8      EL PRE-ESTRIBILLO: notas largas que suben en 3+3+2, la banda pica en 3+3+2; redoble; La7 y silencio.
#   C 16     EL ESTRIBILLO (el drop): el gancho, bombo a negras, remolino, colchón, triángulo de sub.
#   S 8      SOLO DE SLAP: la banda pica y deja hablar al bajo.
#   D 8      LA SUBIDA: la sierra con el tema en notas largas, la batería crece; Si7 y silencio.
#   C' 16    EL ESTRIBILLO EN MI MENOR (+2), con todo.
#   T 4      LA VUELTA: Do · Sib · Mi♭ (el giro oscuro) · La7 — la melodía cae por los acordes y acaba como la intro.
#
# DOS VARIANTES (misma composición y banda; otra voz):
#   A "chip"     (de la casa) estrofa en el pulso del 2A03, estribillo pulso + sierra VRC6 a la octava.
#   B "synth"    (como sonaba el prototipo) la melodía en el Lead 2 Sawtooth GM (y Square en la estrofa) con el pulso
#                del chip debajo; colchón Polysynth GM en los estribillos.
#
#   ~/.venvs/fm-music/bin/python tools/music/energyfalls.py [A B] → previas en FlappyMonster_pruebas/musica/energyfalls/
#   REPORT=1 → solo números · INSTALL=1 ENERGYFALLS=A|B → assets/music/bosses/energyfalls_intro|_loop.ogg (sin elegir aún)
import os, sys
import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
import famicom as F
from famicom import SR, Chan
import gloomy_nes as GN
import jungla_nes as J
import worlds_nes as W
import montana_nes as M
import groove_island as GI
import tuffi as T                                                    # (su Rig: slap, sierras, remolino; y CH4 para los acordes con 7ª)
import gm as GM

PRUEBAS = os.path.expanduser('~/FlappyMonster_pruebas/musica/energyfalls')
TRACK = 'energyfalls'
BPM, LUFS, CEILING = 180, -10.0, 0.70
VNAME = {'A': 'chip', 'B': 'synth'}
SCALE_DM = {2, 4, 5, 7, 9, 10, 0}                                    # Re menor natural (Do# solo en La7, Mi♭ solo en su acorde)
SCALE_EM = {(p + 2) % 12 for p in SCALE_DM}                          # (el estribillo subido)
SHARP = ['C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B']


def tr(txt, k):
    """la misma frase k semitonos arriba"""
    out = []
    for tok in txt.split():
        (_, st, n, d), = W.P(1, tok)
        n += k
        out.append(f'{st}:{SHARP[n % 12]}{n // 12 - 1}/{d}')
    return ' '.join(out)


# ══ LA ARMONÍA ═════════════════════════════════════════════════════════════════════════════════════════════════════
H_IN = "Bb C Dm Dm Dm Dm Bb|C A7"
H_A = "Dm Dm Bb Bb F F C C Dm Dm Bb Bb Gm Gm A7 A7"
H_P = "Bb C Am Dm Bb C Gm A7"
H_C = "Bb C Dm Dm Bb C A7 A7 Bb C Dm Dm Gm A7 Dm Dm"
H_S = "Dm Dm Bb C Dm Dm Gm A7"
H_D = "Dm Dm Bb Bb C C B7 B7"                                        # (Do → Si7: el bajo baja medio tono; Si7 → Do como La7 → Sib)
H_C2 = "C D Em Em C D B7 B7 C D Em Em Am B7 Em Em"                  # el estribillo en Mi menor
H_T = "C Bb Eb A7"                                                   # el GIRO OSCURO: Mi♭ (napolitano de Re) → La7

# ══ LA MELODÍA ═════════════════════════════════════════════════════════════════════════════════════════════════════
# el tema: compás largo (nota larga y una cola 3+3+2) + compás de carrerilla (gira, salta y deja una nota de paso)
A1 = "0:F5/10 10:E5/1 11:F5/3 14:G5/2"
A2 = "0:A5/2 2:Bb5/1 3:A5/3 6:G5/2 8:A5/3 11:D6/3 14:C6/2"
A3 = "0:Bb5/10 10:A5/1 11:Bb5/3 14:C6/2"
A4 = "0:D6/2 2:C6/1 3:D6/3 6:C6/2 8:D6/3 11:F6/3 14:D6/2"
VERSE = [A1, A2, A3, A4,
         "0:C6/6 6:A5/2 8:F5/6 14:G5/2",                             # Fa: baja por el acorde (el La-Sol-Fa del prototipo)
         "0:A5/2 2:Bb5/1 3:A5/3 6:F5/2 8:A5/3 11:C6/3 14:D6/2",
         "0:E6/10 10:D6/1 11:C6/3 14:D6/2",                          # Do: el Mi largo del prototipo
         "0:E6/2 2:F6/1 3:E6/3 6:D6/2 8:C6/3 11:G5/3 14:E5/2",
         A1, A2, A3, A4,
         "0:D6/6 6:Bb5/2 8:G5/6 14:A5/2",                            # Solm
         "0:Bb5/2 2:C6/1 3:Bb5/3 6:G5/2 8:Bb5/3 11:D6/3 14:D6/2",
         "0:C#6/6 6:E6/2 8:A5/6 14:G5/2",                            # La7
         "0:A5/3 3:C#6/3 6:E6/2 8:G6/4 12:E6/2 14:C#6/2"]

PRE = ["0:D6/3 3:F6/3 6:D6/10",                                      # notas largas que suben, en 3+3+2
       "0:E6/3 3:G6/3 6:E6/10",
       "0:C6/3 3:E6/3 6:A6/10",
       "0:A6/3 3:F6/3 6:D6/8 14:E6/2",
       "0:F6/3 3:D6/3 6:F6/10",
       "0:G6/3 3:E6/3 6:G6/8 14:A6/2",
       "0:Bb6/6 6:A6/2 8:G6/4 12:D6/4",
       "0:C#6/3 3:E6/3 6:A6/2"]                                      # (y medio compás vacío: el respiro antes del drop)

# el GANCHO: la escala sube en semicorcheas y cae
CA = "0:Bb5/1 1:C6/1 2:D6/1 3:E6/1 4:F6/1 5:G6/1 6:F6/2 8:D6/3 11:F6/3 14:Bb5/2"
CB = "0:C6/1 1:D6/1 2:E6/1 3:F6/1 4:G6/1 5:A6/1 6:G6/2 8:E6/3 11:G6/3 14:A6/2"
CC = "0:A6/6 6:F6/2 8:D6/3 11:F6/3 14:E6/2"
CD = "0:D6/2 2:E6/1 3:F6/3 6:E6/2 8:D6/2 10:C6/1 11:D6/3 14:C6/2"
CHORUS = [CA, CB, CC, CD, CA, CB,
          "0:A6/1 1:G6/1 2:F6/1 3:E6/1 4:C#6/2 6:E6/2 8:A6/3 11:G6/3 14:E6/2",     # La7: la cascada hacia abajo
          "0:C#6/6 6:E6/2 8:A5/6 14:A5/2",
          CA, CB, CC, CD,
          "0:Bb5/1 1:C6/1 2:D6/1 3:E6/1 4:F6/1 5:G6/1 6:A6/2 8:Bb6/3 11:G6/3 14:D6/2",   # Solm
          "0:C#6/1 1:D6/1 2:E6/1 3:F6/1 4:G6/1 5:A6/1 6:Bb6/2 8:A6/3 11:E6/3 14:C#6/2",  # La7 (el Sib: b9 de vecino)
          "0:D6/10 10:E6/1 11:F6/3 14:E6/2",
          "0:D6/2 2:E6/1 3:F6/3 6:D6/2 8:A5/3 11:D6/3"]
CHORUS2 = [tr(x, 2) for x in CHORUS]

FANFARE = ["", "", "", "",                                           # (1-4: el gancho de adelanto, ver TEASER)
           "0:A4/3 3:D5/3 6:F5/2 8:A5/8",                            # LA LLAMADA (La-Re-Fa-La) sobre Rem, en 3+3+2
           "0:A5/3 3:F5/3 6:A5/2 8:D6/6 14:C6/2",
           "0:Bb5/3 3:D6/3 6:F6/2 8:E6/3 11:C6/3 14:G5/2",          # Sib | Do
           "0:A5/3 3:C#6/3 6:E6/2"]                                  # los golpes 0 3 6 y medio compás vacío
TEASER = [CA, CB, CC, "0:D6/2 2:E6/1 3:F6/3 6:E6/2 8:D6/3 11:A5/3"]

BUILD = ["0:F5/3 3:A5/3 6:D6/10",
         "0:A5/3 3:F5/3 6:D5/10",
         "0:D5/3 3:F5/3 6:Bb5/10",
         "0:Bb5/3 3:F5/3 6:D6/10",
         "0:E6/3 3:G6/3 6:E6/2 8:C6/8",
         "0:G5/3 3:C6/3 6:E6/2 8:G6/8",
         "0:F#6/3 3:D#6/3 6:B5/2 8:A6/8",
         "0:F#6/3 3:D#6/3 6:B5/2"]                                   # (Si7, golpes y silencio: entra el estribillo subido)

TURN = ["0:G6/6 6:E6/2 8:C6/8",                                      # la melodía cae por los acordes
        "0:F6/6 6:D6/2 8:Bb5/8",
        "0:G6/4 4:Eb6/4 8:Bb5/4 12:G5/4",                            # Mi♭: el giro oscuro
        FANFARE[7]]                                                  # = el último compás de la intro (la costura)


def sections(v):
    return [('intro', H_IN, [t or f for t, f in zip(TEASER + [''] * 4, FANFARE)], 16, ''),
            ('A', H_A, VERSE, 16, ''), ('P', H_P, PRE, 16, ''), ('C', H_C, CHORUS, 16, ''),
            ('S', H_S, [''] * 8, 16, ''), ('D', H_D, BUILD, 16, ''), ('C2', H_C2, CHORUS2, 16, ''),
            ('T', H_T, TURN, 16, '')]


J.TRACKS[TRACK] = dict(secs=sections, bpm=BPM, scale=SCALE_DM, tonic=(2, J.MIN), lufs=LUFS, variants=tuple(VNAME),
                       title='Energy Falls', vname=VNAME)


def section_scale(sg, b):
    tag, k = sg.tag[b - 1], sg.pos[b - 1]
    return SCALE_EM if tag == 'C2' or (tag == 'D' and k >= 7) else SCALE_DM


# ══ EL REPARTO ══════════════════════════════════════════════════════════════════════════════════════════════════════
GM_SQUARE, GM_SAW, GM_POLY, GM_BRASS, REV_CYM = 80, 81, 90, 62, 119
I_LEAD = J.I_PULSE                                                   # pulso 12,5 → 50 % con vibrato en las largas
I_SAW = T.I_SAW_LEAD
I_TEASE = {'vol': [12, 10, 8, 7, 6], 'sus': 6, 'duty': 0.125}
I_SKANK = {'vol': [11, 8, 5, 3, 1], 'sus': 0, 'duty': 0.25}
I_STAB = {'vol': [14, 12, 9, 6, 3, 1], 'sus': 0, 'duty': 0.5}
I_TRI = J.I_TRI
LEADS = T.LEADS
SUB_LO = 38


class Rig(T.Rig):
    """el Rig de Tuffi (slap, sierra, remolino, solo) + dos canales de acordes a contratiempo"""
    def __init__(self, sg):
        super().__init__(sg)
        NF = len(self.Cn['lead'].f)
        for k in ('sk1', 'sk2'): self.Cn[k] = Chan(NF)

    def slap_bar(self, b, pat, vel=1.0):
        """un compás de slap con un patrón de groove_island (dos acordes: medio patrón cada uno)"""
        sg = self.sg
        (r1, q1), (r2, q2) = sg.chords[b - 1]
        nxt = (sg.chords[b][0] if b < sg.NB else sg.chords[sg.INTRO][0])[0]
        if (r1, q1) != (r2, q2):
            notes = GI.bass_bar(r1, q1, GI.HALF, r2) + [(st + 8, n, d, v) for st, n, d, v in GI.bass_bar(r2, q2, GI.HALF, nxt)]
        else:
            notes = GI.bass_bar(r1, q1, GI.PAT[pat], nxt)
        for st, n, d, v in notes:
            self.sl(b, st, n, d, int(min(127, v * vel)))

    def skank(self, b, sts, inst=I_SKANK, d=1, lo=62):
        """el acorde (3ª y 5ª, o 5ª y 8ª si choca) en los contratiempos, sin rozar la melodía"""
        for st in sts:
            r, q = self.sg.chord(b, st)
            cand = [n for n in M.place(None, (r, q), lo)[1:5] if not self.rub(b, st, n, d, voice=LEADS)][:2]
            for j, n in enumerate(cand):
                self.chip(('sk1', 'sk2')[j], b, st, n, d, inst, gate=0.9, release=1)

    def sub(self, b, sts=(0, 4, 8, 12), d=4):
        """el triángulo: la raíz por debajo del slap"""
        for st in sts:
            r = self.sg.chord(b, st)[0]
            self.chip('bass', b, st, SUB_LO + (r - SUB_LO) % 12, d, I_TRI, q=F.q_tri, gate=0.92, release=1)
            self.notes.setdefault('tri', []).append((self.sg.q(b, st), self.sg.q(b, st + d), SUB_LO + (r - SUB_LO) % 12))

    def ohat(self, b, st, g=1.0):
        self.NZ['hat'].hit(self.sg.t(b, st), 0, [max(1, int(v * g + 0.5)) for v in (7, 6, 5, 4, 3, 3, 2, 2, 1, 1)])

    def chat(self, b, st, g=1.0):
        self.NZ['hat'].hit(self.sg.t(b, st), 0, [max(1, int(v * g + 0.5)) for v in J.HAT])

    def revcym(self, b, vel=92):
        """platillo al revés que llega a su punta al acabar el compás b"""
        t = self.sg.t(b, 16)
        self.gmt('revcym', REV_CYM, t - 1.35, t + 0.1, 60, vel)


# ══ LA MELODÍA, según la variante ═══════════════════════════════════════════════════════════════════════════════════
def play_melody(sg, R, v):
    for b, st, n, d in sg.mel:
        tag, k = sg.tag[b - 1], sg.pos[b - 1]
        if tag == 'intro' and k <= 4:                                    # el gancho de adelanto, fino y con eco
            R.chip('solo', b, st, n, d, I_TEASE, release=1, gate=0.8)
            continue
        saw = tag in ('intro', 'P', 'D', 'T', 'C', 'C2')
        pulse = tag in ('A', 'P', 'C', 'C2', 'T') or (tag == 'D' and k >= 5)
        if v == 'A':
            if pulse: R.chip('lead', b, st, n, d, I_LEAD, release=2)
            if saw: R.chip('sawlead', b, st, n - 12, d, I_SAW, q=F.q_saw, release=3)
        else:
            prog = GM_SQUARE if tag == 'A' else GM_SAW
            R.gm('lead', prog, b, st, n, d, 108 if tag in ('C', 'C2') else 100, gate=0.92)
            R.chip('lead', b, st, n, d, I_LEAD, release=2)                # (el chip debajo: render_stems lo pone a 0,45)
        if (tag == 'A' and k > 8) or tag == 'C2' or (tag == 'C' and k > 8):
            R.chip('dbl', b, st, n + 12, d, J.I_DBL, release=2)


# ══ LA BATERÍA ══════════════════════════════════════════════════════════════════════════════════════════════════════
def dr_verse(sg, R, b, k):
    """la estrofa: bombo 0 6 10, caja 4 12, hats en corcheas con los contratiempos abiertos"""
    for st in (0, 6, 10): R.kick(b, st, 1.0 if st == 0 else 0.8)
    for st in (4, 12): R.snare(b, st, 0.9)
    if k % 2 == 0: R.snare(b, 15, 0.35)
    for st in range(0, 16, 2):
        R.ohat(b, st, 0.7) if st % 4 == 2 else R.chat(b, st, 0.8)


def dr_four(sg, R, b, k, big=False):
    """el estribillo: bombo a negras, caja 4 12, semicorcheas de ruido y abiertos a contratiempo (como el prototipo)"""
    for st in (0, 4, 8, 12): R.kick(b, st, 1.0)
    if big or k % 2 == 0: R.kick(b, 14, 0.7)
    for st in (4, 12): R.snare(b, st, 1.0)
    for st in range(16):
        if st % 4 == 2: R.ohat(b, st, 0.85)
        elif st % 2 == 1: R.chat(b, st, 0.5 if not big else 0.7)


def dr_hits(sg, R, b, sts=(0, 6, 12), snare_on=True):
    for st in sts:
        R.kick(b, st, 1.0)
        if snare_on: R.snare(b, st, 0.8)


def stop_bar(sg, R, b):
    """golpes 0 3 6 (la banda entera) y medio compás vacío con el platillo al revés: la intro y el final del bucle, el
    final del pre-estribillo y de la subida"""
    r = sg.chord(b, 0)[0]
    lo = 41 + (r - 5) % 12
    for i, st in enumerate((0, 3, 6)):
        R.sl(b, st, lo + (0, 12, 7)[i], 2, 110 + 4 * i)
        R.kick(b, st); R.snare(b, st, 0.7 + 0.1 * i)
        R.chip('bass', b, st, SUB_LO + (r - SUB_LO) % 12, 2, I_TRI, q=F.q_tri, gate=0.9, release=1)
        R.skank(b, (st,), I_STAB, d=2, lo=60)
    R.crash(b, 0)
    R.revcym(b)


def roll(sg, R, b, st0=8, g0=0.35):
    for st in range(st0, 16): R.snare(b, st, g0 + (1 - g0) * (st - st0) / max(1, 15 - st0))


# ══ LAS SECCIONES ═══════════════════════════════════════════════════════════════════════════════════════════════════
def bar_intro(sg, R, b, k, L, v):
    if k == L: return stop_bar(sg, R, b)
    if k <= 2:                                                           # el gancho solo, con un bombo
        R.kick(b, 0, 0.8)
        if k == 2: R.kick(b, 8, 0.6)
        return
    if k <= 4:                                                           # entra el slap y el triángulo
        R.slap_bar(b, 'space', 0.9)
        R.kick(b, 0); R.kick(b, 8, 0.8); R.snare(b, 8, 0.7)
        for st in range(0, 16, 2): R.chat(b, st, 0.6)
        if k == 4: roll(sg, R, b, 12, 0.4)
        return
    if k == 5: R.crash(b)                                                # la llamada, con la banda
    R.slap_bar(b, 'groove')
    R.sub(b, (0, 8), 8)
    dr_verse(sg, R, b, k)
    M.pad_chip(sg, R, b)
    if k == L - 1: roll(sg, R, b, 8, 0.4)


def bar_verse(sg, R, b, k, L, v):
    R.slap_bar(b, ('space', 'groove', 'space', 'push')[(k - 1) % 4])
    dr_verse(sg, R, b, k)
    R.skank(b, (2, 6, 10, 14))
    if k > 8: M.pad_chip(sg, R, b)
    if k == 1: R.crash(b)
    if k == 9: R.crash(b); R.sub(b, (0,), 8)
    if k == L: roll(sg, R, b, 12, 0.5)


def bar_pre(sg, R, b, k, L, v):
    if k == L: return stop_bar(sg, R, b)
    lo = 41 + (sg.chord(b, 0)[0] - 5) % 12
    for st, dg, d, vel in ((0, 0, 3, 118), (3, 0, 1, 50), (6, 12, 3, 120), (9, 0, 1, 50), (12, 7, 2, 116), (14, 12, 2, 104)):
        R.sl(b, st, lo + dg, d, vel)
    dr_hits(sg, R, b, (0, 6, 12), snare_on=False)
    R.snare(b, 4, 0.9); R.snare(b, 12, 0.9)
    for st in range(0, 16, 2): R.chat(b, st, 0.7)
    R.skank(b, (0, 6, 12), I_STAB, d=2, lo=60)
    M.pad_chip(sg, R, b)
    if v == 'B':
        for st in (0, 6, 12): R.chord_gm('stab', GM_BRASS, b, st, 2, 96, 55, nn=3, gate=0.6)
    if k == 1: R.crash(b)
    if k == L - 1: roll(sg, R, b, 0, 0.3)
    elif k >= 5: roll(sg, R, b, 14, 0.5)


def bar_chorus(sg, R, b, k, L, v, big=False):
    R.slap_bar(b, ('push', 'groove', 'hammer', 'groove')[(k - 1) % 4] if not big else ('hammer', 'push')[(k - 1) % 2])
    R.sub(b)
    dr_four(sg, R, b, k, big)
    T.swirl16(sg, R, b)
    M.pad_chip(sg, R, b)
    R.skank(b, (2, 6, 10, 14), lo=60)
    if v == 'B': M.pad_gm(sg, R, b, GM_POLY, 72 if not big else 80, key='poly', lo=55)
    if k in (1, 9): R.crash(b)
    if big and k in (5, 13): R.crash(b)
    if k == L and not big: roll(sg, R, b, 12, 0.5)
    if k == L and big: roll(sg, R, b, 8, 0.4)


def bar_solo(sg, R, b, k, L, v):
    """el slap habla; la banda pica con él"""
    R.slap_bar(b, ('lick', 'hammer', 'lick', 'stop', 'lick', 'hammer', 'stop', 'stop')[k - 1], 1.05)
    for st in (0, 6, 8): R.kick(b, st, 0.9 if st else 1.0)
    for st in (4, 12): R.snare(b, st, 0.85)
    for st in (7, 15): R.snare(b, st, 0.25)
    for st in range(0, 16, 2): R.chat(b, st, 0.7)
    R.skank(b, (0, 10) if k % 2 else (6,), I_STAB, d=2, lo=60)
    if k == 1: R.crash(b)
    if k == L: roll(sg, R, b, 8, 0.4)


def bar_build(sg, R, b, k, L, v):
    if k == L: return stop_bar(sg, R, b)
    R.slap_bar(b, 'groove' if k <= 4 else 'hammer')
    M.pad_chip(sg, R, b)
    if k <= 2:
        R.kick(b, 0); R.kick(b, 10, 0.7); R.snare(b, 8, 0.9)
        for st in (0, 4, 8, 12): R.chat(b, st, 0.7)
    elif k <= 4:
        for st in (0, 4, 8, 12): R.kick(b, st, 0.9)
        for st in (4, 12): R.snare(b, st, 0.9)
        for st in range(0, 16, 2): R.chat(b, st, 0.7)
    else:
        for st in (0, 4, 8, 12): R.kick(b, st)
        for st in range(0, 16, 2 if k <= 6 else 1): R.snare(b, st, 0.35 + 0.1 * (k - 5) + 0.02 * st)
        T.swirl16(sg, R, b)
    if k in (1, 5): R.crash(b)


def bar_turn(sg, R, b, k, L, v):
    if k == L: return stop_bar(sg, R, b)
    R.slap_bar(b, ('sing', 'sing', 'sing2')[k - 1])
    R.sub(b, (0, 8), 8)
    for st in (0, 4, 8, 12): R.kick(b, st, 0.9)
    for st in (4, 12): R.snare(b, st)
    for st in range(0, 16, 2): R.ohat(b, st, 0.6) if st % 4 == 2 else R.chat(b, st, 0.7)
    M.pad_chip(sg, R, b)
    if v == 'B': M.pad_gm(sg, R, b, GM_POLY, 72, key='poly', lo=55)
    if k == 1: R.crash(b)
    if k == 3: R.crash(b); R.orch(b, 0, 100)                             # (Mi♭: el golpe)
    if k == L - 1: roll(sg, R, b, 8, 0.4)


def arrange(sg, R, v):
    play_melody(sg, R, v)
    for b in range(1, sg.NB + 1):
        tag, k, L = sg.tag[b - 1], sg.pos[b - 1], sg.slen[b - 1]
        {'intro': bar_intro, 'A': bar_verse, 'P': bar_pre, 'S': bar_solo, 'D': bar_build, 'T': bar_turn,
         'C': bar_chorus, 'C2': lambda *a: bar_chorus(*a, big=True)}[tag](sg, R, b, k, L, v)


# ══ LA MEZCLA ═══════════════════════════════════════════════════════════════════════════════════════════════════════
LV = {'lead': 0, 'saw': -5, 'solo': -2, 'dbl': -11, 'skank': -9, 'swirl': -10, 'pad': -10, 'poly': -11, 'stab': -9,
      'bass': -1, 'tri': -6, 'kick': -2, 'snare': 0, 'hat': -9, 'crash': -6, 'revcym': -8, 'hit': -6}
LEAD_GROUP = ('lead', 'saw', 'solo')
DRUM_GROUP = ('kick', 'snare', 'hat', 'crash', 'revcym')
ACC_GROUP = ('dbl', 'skank', 'swirl', 'pad', 'poly', 'stab', 'hit', 'tri')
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
    if 'bass' in S: S['tri'] = S.pop('bass')
    y = GM.cached(R.slap, L)
    S['bass'] = np.concatenate([y[M.GM_LAT:], np.zeros(M.GM_LAT)])
    if np.abs(R.Cn['sawlead'].v).max() > 0: S['saw'] = cut(F.render_saw(R.Cn['sawlead']) * 0.0035)
    for k in ('swirl', 'solo'):
        if np.abs(R.Cn[k].v).max() > 0: S[k] = cut(F.pulse_dac(F.render_pulse(R.Cn[k])))
    S['skank'] = cut(F.pulse_dac(F.render_pulse(R.Cn['sk1']))) + cut(F.pulse_dac(F.render_pulse(R.Cn['sk2'])))
    if 'solo' in S:                                                    # (el eco de la casa: 3 semicorcheas)
        S['solo'] = GN.delay(S['solo'], 3 * 60.0 / BPM / 4, 0.35, 3, 4000)[:L]
    from scipy.signal import butter, sosfilt
    hp = butter(2, 30, btype='high', fs=SR, output='sos')
    S = {k: sosfilt(hp, x) for k, x in S.items() if np.abs(x).max() > 0}
    g = GN.level(S, {k: LV.get(k, -10) + (0 if k in LEAD_GROUP else BACKING) for k in S}, 'lead')
    x = sum(S[k] * g[k] for k in S)
    sd = lambda k, w: S[k] * g[k] * w if k in S else 0.0
    side = sd('skank', 0.3) - sd('swirl', 0.35) + sd('pad', 0.2) - sd('poly', 0.2) + sd('hat', 0.25) \
        - sd('dbl', 0.15) + sd('saw', 0.08) - sd('solo', 0.25) + sd('stab', 0.2)
    Lx, Rx = x + side, x - side
    st = np.stack([GN.fold(Lx, n, at), GN.fold(Rx, n, at)], 1)
    st = F.master(st, lufs=LUFS, ceiling=CEILING)
    S = {k: GN.fold(s, n, at) for k, s in S.items()}
    return sg, R, S, g, st, n, at


# ══ INFORME (números: NO se ha escuchado) ═══════════════════════════════════════════════════════════════════════════
def melody_check(sg):
    """las comprobaciones de la guía (largas fuera del acorde, sueltas, fuera de escala) con la escala de cada sección"""
    lb, lo, out = [], [], []
    for scale, pick in ((SCALE_DM, lambda b: section_scale(sg, b) is SCALE_DM), (SCALE_EM, lambda b: section_scale(sg, b) is SCALE_EM)):
        mel = [m for m in sg.mel if pick(m[0])]
        if not mel: continue
        sg.scale = scale
        a, b_, c, _ = J.check(sg, mel)
        lb += a; lo += b_; out += c
    sg.scale = SCALE_DM
    return lb, lo, out


def report(v, sg, R, S, g, y, n, at):
    lb, lo, out = melody_check(sg)
    for name, tags in (('todo', None), ('estrofa', ('A',)), ('estribillo', ('C',)), ('pre + subida', ('P', 'D'))):
        mn = T.melody_numbers(sg, tags)
        print(f'── {TRACK} {v} {name}: {mn["notes"]} notas {mn["lo"]}-{mn["hi"]} · del acorde {100 * mn["ct"]:.0f} % · por grado {100 * mn["step"]:.0f} % · '
              f'repetidas {100 * mn["rep"]:.0f} % · largas {100 * mn["long"]:.0f} % · a contratiempo {100 * mn["off"]:.0f} %')
    print(f'    largas fuera del acorde: {lb or "ninguna"}')
    print(f'    sueltas: {lo or "ninguna"}')
    print(f'    fuera de escala: {out or "ninguna"}')
    tot = sum(np.mean((S[k][:n] * g[k]) ** 2) for k in S)
    grp = lambda ks: 100 * sum(np.mean((S[k][:n] * g[k]) ** 2) for k in ks if k in S) / tot
    bar = sg.BAR * SR
    lufs = F.loudness(y)
    print(f'  {sg.NB} compases: intro {sg.INTRO} = {at} muestras ({at / SR:.2f} s) + bucle {sg.NB - sg.INTRO} = {n - at} muestras ({(n - at) / SR:.2f} s) · {lufs:.1f} LUFS, pico {np.abs(y).max():.2f}')
    print(f'  energía: melodía {grp(LEAD_GROUP):.0f} %, batería {grp(DRUM_GROUP):.0f} %, bajo {grp(("bass",)):.0f} %, acompañamiento {grp(ACC_GROUP):.0f} %')
    print('  ' + ' '.join(f'{k} {100 * np.mean((S[k][:n] * g[k]) ** 2) / tot:.1f}' for k in sorted(S, key=lambda k: -np.mean((S[k][:n] * g[k]) ** 2))))
    from scipy.signal import butter, sosfilt
    bp = butter(2, [1000, 5000], btype='band', fs=SR, output='sos')
    rms = lambda z: np.sqrt(np.mean(sosfilt(bp, z[at:n]) ** 2))
    lead = sum(S[k] * g[k] for k in LEAD_GROUP if k in S)
    print('    en 1-5 kHz, frente a la melodía: ' + ' '.join(f'{k} {100 * rms(S[k] * g[k]) / rms(lead):.0f} %' for k in S if k not in LEAD_GROUP and rms(S[k] * g[k]) / rms(lead) > 0.2))
    tot_cl = 0
    for k, notes in R.notes.items():
        if k in LEADS or not notes: continue
        cl = [c for c in J.clashes(sg, sg.mel, notes) if not all(T._pc(x) in sg.tones(c[0], c[1]) for x in c[2:])]
        tot_cl += len(cl)
        if cl: print(f'    choques melodía / {k} (≥ corchea): {len(cl)} {cl[:6]}')
    print(f'    choques totales melodía / resto: {tot_cl}')
    ln, bars, jr, dbs, ji, dbi = M.seam_numbers(y, at, bar, [(b0 - 1) * sg.BAR * SR for b0 in sg.starts[2:]])
    print(f'  BUCLE: {ln} muestras = {bars:.4f} compases; costura: salto {jr:.2f}× el de otro tiempo 1 de sección, {dbs:+.1f} dB; intro → bucle {ji:.2f}×, {dbi:+.1f} dB')
    span = lambda b0, L_: (int((b0 - 1) * sg.BAR * SR), int((b0 - 1 + L_) * sg.BAR * SR))
    def db(a, b_):
        z = sum(S[k][a:b_] * g[k] for k in S)
        return 10 * np.log10(np.mean(np.asarray(z) ** 2) + 1e-12)
    r_ = db(*span(sg.starts[1], 16))
    secs = ' '.join(f'{sg.tag[b0 - 1]} {db(*span(b0, sg.slen[b0 - 1])) - r_:+.1f}' for b0 in sg.starts)
    print('  sonoridad por sección vs A (dB): ' + secs)
    w = int(0.025 * SR)
    env = lambda z: np.sqrt(np.convolve(z.mean(1) ** 2, np.ones(w) / w, mode='valid')[::w])
    a_, b_ = env(y[at - int(bar):at]), env(y[n - int(bar):n])
    same = np.corrcoef(a_, b_)[0, 1]
    print(f'  el último compás de la intro y el del bucle (envolvente de 25 ms): correlación {same:.3f}, {20 * np.log10(b_.mean() / a_.mean()):+.2f} dB')
    return dict(lufs=lufs, loop=n - at, intro=at, bars=bars, jr=jr, nlb=len(lb), nlo=len(lo), nout=len(out), ncl=tot_cl,
                mn=T.melody_numbers(sg), lead=grp(LEAD_GROUP), peak=np.abs(y).max(), secs=secs, same=same)


def mmss(t):
    return f'{int(t // 60)}:{t % 60:04.1f}'


DESC = {'intro': 'INTRO: el gancho del estribillo de adelanto (pulso fino con eco); LA LLAMADA en la sierra; golpes y silencio',
        'A': 'A: LA ESTROFA — el tema (nota larga + carrerilla), slap funk, acordes a contratiempo',
        'P': 'P: PRE-ESTRIBILLO — notas largas que suben en 3+3+2, la banda pica; redoble, golpes y silencio',
        'C': 'C: ESTRIBILLO (el drop) — el gancho que sube y cae, bombo a negras, remolino, triángulo de sub',
        'S': 'S: SOLO DE SLAP — la banda pica y el bajo habla',
        'D': 'D: LA SUBIDA — la sierra en notas largas, la batería crece; Si7, golpes y silencio',
        'C2': "C': ESTRIBILLO EN MI MENOR (+2 semitonos) con todo",
        'T': 'T: LA VUELTA — Do · Sib · Mi♭ (el giro oscuro) · La7; acaba como la intro'}


def readme(sg, nums):
    t = ['ENERGY FALLS — tema nuevo a partir de tu prototipo recuperado (cancion_recuperada_limpia.mid)',
         'tools/music/energyfalls.py. NO SE HA ESCUCHADO: comprobado solo con números. El oído es el tuyo.',
         '',
         'Re menor, 180 BPM (el prototipo iba a 185). Del prototipo quedan: el tema (nota larga + carrerilla) sobre',
         'Rem Sib Fa Do, el gancho de semicorcheas del estribillo y la subida de tono del último estribillo. Lo demás es nuevo:',
         'ritmo 3+3+2, notas de paso por grado, pre-estribillo, solo de slap, la vuelta compuesta al principio.',
         'Reparto: pulso 2A03 (barrido de duty), sierra VRC6, triángulo de sub, colchón N163, remolino de pulso, acordes a',
         'contratiempo, SLAP de los jefes (patrones de funk), bombo y caja DPCM, ruido.',
         '',
         'LAS DOS VARIANTES (misma composición y banda; otra voz):',
         '  A chip   la melodía en el pulso del chip; en pre-estribillo y estribillo, con la sierra VRC6 a la octava.',
         '  B synth  la melodía en Lead Sawtooth / Square GM (como el prototipo) con el chip debajo; colchón Polysynth.',
         '',
         'ARCHIVOS: energyfalls_<v>_preview.ogg / .mp3 (intro + el bucle dos veces), _intro.ogg, _loop.ogg, _costura.ogg',
         '(fin del bucle → principio), .mid.',
         '',
         'SECCIONES (tiempos de la previa):']
    for b0 in sg.starts:
        t.append(f'  {mmss((b0 - 1) * sg.BAR)}  {DESC[sg.tag[b0 - 1]]}')
    lp = (sg.NB - sg.INTRO) * sg.BAR
    t.append(f'  {mmss(sg.NB * sg.BAR)}  el bucle empieza otra vez (segunda vuelta: mismas secciones + {mmss(lp)})')
    t += ['', 'NÚMEROS:'] + nums
    t += ['', 'A JUZGAR DE OÍDO: si la melodía engancha; el estribillo subido (C\') y la vuelta a Re menor (T → A);',
          'el solo de slap; el volumen del remolino y del bombo a negras; y dónde va en el juego (jefe, nivel, menú…).']
    return '\n'.join(t) + '\n'


if __name__ == '__main__':
    which = [a for a in sys.argv[1:] if a in VNAME] or list(VNAME)
    if os.environ.get('INSTALL'): which = [os.environ['ENERGYFALLS']]
    os.makedirs(PRUEBAS, exist_ok=True)
    nums = []
    for v in which:
        sg, R, S, g, y, n, at = build(v)
        r = report(v, sg, R, S, g, y, n, at)
        nums.append(f'  {v} {VNAME[v]}: intro {r["intro"] / SR:.2f} s + bucle {r["loop"] / SR:.2f} s ({r["bars"]:.4f} compases), '
                    f'{r["lufs"]:.1f} LUFS, pico {r["peak"]:.2f}; melodía {r["lead"]:.0f} % de la energía; choques {r["ncl"]}')
        nums.append(f'      secciones (dB frente a A): {r["secs"]}')
        if os.environ.get('REPORT'): continue
        if os.environ.get('INSTALL'):
            J.export(y, at, os.path.join(F.MUSIC_DIR, 'bosses', TRACK))
            J.write_mid(os.path.join(os.path.dirname(__file__), 'mid', TRACK + '.mid'), sg, R)
            print(f'  instalada {v} {VNAME[v]} en assets/music/bosses/{TRACK}_intro|_loop.ogg')
            continue
        base = os.path.join(PRUEBAS, f'{TRACK}_{v}_{VNAME[v]}')
        J.export(y, at, base)
        pv = np.concatenate([y, y[at:]])
        J.enc(pv, base + '_preview.ogg')
        T.enc_mp3(pv, base + '_preview.mp3')
        w = 8 * SR
        J.enc(np.concatenate([y[n - w:n], y[at:at + w]]), base + '_costura.ogg')
        J.write_mid(base + '.mid', sg, R)
    if not os.environ.get('REPORT') and not os.environ.get('INSTALL'):
        with open(os.path.join(PRUEBAS, 'LEEME.txt'), 'w') as f:
            f.write(readme(sg, nums))
        print(f'  previas en {PRUEBAS}')
