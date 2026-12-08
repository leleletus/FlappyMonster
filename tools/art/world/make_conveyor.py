#!/usr/bin/env python3
# tools/art/world/make_conveyor.py — el arte de la CINTA TRANSPORTADORA (2026-12-08,
# src/world/entities/types/mechanisms/conveyor.lua). Casillas de 16x16 (a ×4 = una casilla), 4 cuadros: las placas
# avanzan 1 px por cuadro (la cinta elige el cuadro con su velocidad: 4 px de arte = un ciclo).
#   flat-Sheet.png  64x48: filas = extremo izquierdo (engranaje), tramo, extremo derecho; columnas = los 4 cuadros.
#                   Arriba la cinta con sus placas (van hacia la derecha), abajo vuelven (hacia la izquierda), en medio
#                   el bastidor con remaches; en los extremos la cinta da la vuelta alrededor del engranaje, que gira.
#   diag-Sheet.png  64x32: la cinta DIAGONAL (el usuario: la misma cinta, inclinada — no una rampa —), 4 cuadros de
#                   16x32 por casilla: la banda a 45° (sube a la derecha; a la izquierda se dibuja volteada) con las
#                   mismas franjas que la plana — placas, bastidor con remaches, placas de vuelta —, dibujada en
#                   diagonal pixel a pixel (sin girar la imagen: la regla de los píxeles)
#   gear-Sheet.png  64x16: el engranaje de un extremo con la cinta dando la vuelta, 4 cuadros (los dos extremos de la
#                   diagonal)
#   python3 tools/art/world/make_conveyor.py            → vista previa en FlappyMonster_pruebas/cinta/
#   python3 tools/art/world/make_conveyor.py --apply    → assets/images/mechanisms/conveyor/
import os, sys, math
from PIL import Image

ROOT = os.path.normpath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))
APPLY = '--apply' in sys.argv
OUT = os.path.join(ROOT, 'assets', 'images', 'mechanisms', 'conveyor') if APPLY else \
      os.path.join(os.path.expanduser('~/FlappyMonster_pruebas'), 'cinta')
T = (0, 0, 0, 0)
O = (30, 30, 38, 255)        # contorno
P1 = (150, 156, 168, 255)    # placa
P2 = (96, 100, 112, 255)     # junta entre placas
F1 = (214, 150, 52, 255)     # bastidor (amarillo de máquina)
F2 = (160, 104, 34, 255)     # bastidor en sombra
RV = (250, 220, 140, 255)    # remache
G1 = (120, 126, 140, 255)    # engranaje
G2 = (70, 74, 86, 255)       # engranaje en sombra
HUB = (230, 200, 90, 255)    # eje


def plates(i, f, back=False):
    """¿Placa (True) o junta en la posición i, cuadro f? Ciclo de 4: 3 de placa y 1 de junta"""
    k = (i - f) % 4 if not back else (i + f) % 4
    return k != 0


def gear(img, cx, cy, f):
    """Engranaje de radio 6 con 8 dientes que gira un octavo de diente por cuadro"""
    for y in range(16):
        for x in range(16):
            dx, dy = x + 0.5 - cx, y + 0.5 - cy
            r = math.hypot(dx, dy)
            a = math.atan2(dy, dx) + f * (math.pi / 16)
            tooth = (math.floor(a / (2 * math.pi) * 16) % 2) == 0
            if r <= 2: img.putpixel((x, y), HUB)
            elif r <= 4.6: img.putpixel((x, y), G1 if (dx + dy) < 0 else G2)
            elif r <= 6.2 and tooth: img.putpixel((x, y), G1)


def flat_piece(kind, f):
    im = Image.new('RGBA', (16, 16), T)
    # bastidor
    for y in range(5, 11):
        for x in range(16):
            im.putpixel((x, y), F2 if y in (5, 10) else F1)
    for x in (3, 11):
        im.putpixel((x, 7), RV); im.putpixel((x, 8), RV)
    # cinta de arriba (va a la derecha) y de abajo (vuelve)
    for x in range(16):
        im.putpixel((x, 4), G2); im.putpixel((x, 11), G2)       # (la sombra entre la cinta y el bastidor)
        im.putpixel((x, 0), O)
        for y in (1, 2): im.putpixel((x, y), P1 if plates(x, f) else P2)
        im.putpixel((x, 3), O)
        im.putpixel((x, 12), O)
        for y in (13, 14): im.putpixel((x, y), P1 if plates(x, f, back=True) else P2)
        im.putpixel((x, 15), O)
    if kind != 'mid':
        # el extremo: la cinta da la vuelta (se borra la esquina) y el engranaje
        for y in range(16):
            for x in range(16):
                ex = x if kind == 'left' else 15 - x
                dx, dy = ex + 0.5 - 8, y + 0.5 - 8
                if ex < 8 and math.hypot(dx, dy) > 8: im.putpixel((x, y), T)
                elif ex < 8 and math.hypot(dx, dy) > 6.6:
                    a = math.atan2(dy, dx)
                    im.putpixel((x, y), P1 if (math.floor(a * 8 / math.pi + f) % 4) else P2)
                elif ex < 8 and math.hypot(dx, dy) > 5.9: im.putpixel((x, y), O)
                elif ex < 8: im.putpixel((x, y), T)
        gear(im, 8, 8, f if kind == 'left' else -f)
    return im


def diag_piece(f):
    """Una casilla de la cinta diagonal (16 de ancho, 32 de alto): en cada columna x la cara de arriba está en 15 - x
    y la banda baja 16 px con las franjas de la plana; las placas avanzan a lo largo de la diagonal"""
    im = Image.new('RGBA', (16, 32), T)
    for x in range(16):
        top = 15 - x
        for d in range(16):
            y = top + d
            if d in (0, 3, 12, 15): c = O
            elif d in (1, 2): c = P1 if plates(x - d, f) else P2
            elif d in (13, 14): c = P1 if plates(x - d, f, back=True) else P2
            elif d in (4, 11): c = G2
            elif d in (5, 10): c = F2
            else: c = RV if ((x % 8) == 3 and d in (7, 8)) else F1
            im.putpixel((x, y), c)
    return im


def gear_piece(f):
    """Un extremo: el engranaje y, alrededor, la cinta dando la vuelta (anillo de placas)"""
    im = Image.new('RGBA', (16, 16), T)
    for y in range(16):
        for x in range(16):
            dx, dy = x + 0.5 - 8, y + 0.5 - 8
            r = math.hypot(dx, dy)
            if 6.6 < r <= 8:
                a = math.atan2(dy, dx)
                im.putpixel((x, y), P1 if (math.floor(a * 8 / math.pi + f) % 4) else P2)
            elif 5.9 < r <= 6.6:
                im.putpixel((x, y), O)
    gear(im, 8, 8, f)
    return im


def main():
    os.makedirs(OUT, exist_ok=True)
    flat = Image.new('RGBA', (64, 48), T)
    for row, kind in enumerate(('left', 'mid', 'right')):
        for f in range(4): flat.paste(flat_piece(kind, f), (f * 16, row * 16))
    flat.save(os.path.join(OUT, 'flat-Sheet.png'))
    diag = Image.new('RGBA', (64, 32), T)
    for f in range(4): diag.paste(diag_piece(f), (f * 16, 0))
    diag.save(os.path.join(OUT, 'diag-Sheet.png'))
    gs = Image.new('RGBA', (64, 16), T)
    for f in range(4): gs.paste(gear_piece(f), (f * 16, 0))
    gs.save(os.path.join(OUT, 'gear-Sheet.png'))
    if APPLY:
        print('  →', OUT); return
    # vista previa: una cinta plana de 5 y una escalera de 3 a ×4
    pv = Image.new('RGBA', (640, 320), (138, 192, 235, 255))
    big = lambda im: im.resize((64, 64), Image.NEAREST)
    for i, kind in enumerate(('left', 'mid', 'mid', 'mid', 'right')):
        pv.alpha_composite(big(flat_piece(kind, 0)), (32 + i * 64, 220))
    for i in range(3):
        pv.alpha_composite(diag_piece(0).resize((64, 128), Image.NEAREST), (380 + i * 64, 220 - i * 64))
    pv.alpha_composite(big(gear_piece(0)), (380 - 32, 220 + 64 - 32))
    pv.alpha_composite(big(gear_piece(0)), (380 + 3 * 64 - 32, 220 - 2 * 64 - 32))
    pv.save(os.path.join(OUT, 'vista_previa.png'))
    print('  vista previa →', os.path.join(OUT, 'vista_previa.png'))


if __name__ == '__main__':
    main()
