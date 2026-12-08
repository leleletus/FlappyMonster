#!/usr/bin/env python3
# tools/art/world/make_thunder_crate.py — el arte del BLOQUE TRUENO (2026-12-08, el bloque explosivo: se carga y,
# golpeado fuerte o con un ground pound, revienta en rayos y manda a volar a los enemigos de alrededor;
# docs/design/new-objects-2026-12.md § 5). Una caja de madera con flejes de cobre y una runa de rayo.
#   crate-Sheet.png  12x12, 3 cuadros: quieta · cargada (la runa brilla y salta una chispa) · golpe (destello)
#   bolt-Sheet.png   32x32, 4 cuadros: el estallido (rayos que salen del centro y se apagan)
#   python3 tools/art/world/make_thunder_crate.py            → vista previa en FlappyMonster_pruebas/bloque_explosivo/
#   python3 tools/art/world/make_thunder_crate.py --apply    → assets/images/mechanisms/thunder/
import os, sys, random
from PIL import Image

ROOT = os.path.normpath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))
APPLY = '--apply' in sys.argv
OUT = os.path.join(ROOT, 'assets', 'images', 'mechanisms', 'thunder') if APPLY else \
      os.path.join(os.path.expanduser('~/FlappyMonster_pruebas'), 'bloque_explosivo')
T = (0, 0, 0, 0)

PAL = {
    'o': (38, 26, 32, 255),     # contorno
    'W': (168, 110, 64, 255),   # madera
    'w': (122, 76, 46, 255),    # junta de las tablas
    'K': (226, 146, 74, 255),   # fleje de cobre
    'k': (150, 84, 46, 255),    # remache
    'Y': (255, 214, 70, 255),   # runa
    'y': (255, 248, 196, 255),  # runa brillando
    'B': (130, 214, 255, 255),  # chispa
    'b': (236, 250, 255, 255),  # destello
}
# el rayo de la runa (x, y) dentro de 12x12
BOLT = [(7, 2), (6, 3), (7, 3), (5, 4), (6, 4), (4, 5), (5, 5), (6, 5), (7, 5), (6, 6), (7, 6), (5, 7), (6, 7),
        (4, 8), (5, 8), (4, 9)]


def crate(kind):
    im = Image.new('RGBA', (12, 12), T)
    for y in range(12):
        for x in range(12):
            if x in (0, 11) or y in (0, 11): c = 'o'
            elif y in (1, 10): c = 'k' if x in (2, 9) else 'K'
            else: c = 'w' if x in (3, 8) else 'W'
            im.putpixel((x, y), PAL[c])
    rune = {'idle': 'Y', 'charged': 'y', 'hit': 'b'}[kind]
    for x, y in BOLT: im.putpixel((x, y), PAL[rune])
    if kind == 'charged':                      # una chispa en dos esquinas
        for x, y in ((1, 2), (2, 1), (10, 9), (9, 10)): im.putpixel((x, y), PAL['B'])
    if kind == 'hit':
        for x in range(1, 11):
            for y in (1, 10): im.putpixel((x, y), PAL['b'])
    return im


def bolts(i):
    """El estallido: 8 rayos en zigzag desde el centro (línea continua, centro claro y borde azul); crecen, luego se
    apagan desde dentro y quedan trozos sueltos"""
    from PIL import ImageDraw
    im = Image.new('RGBA', (32, 32), T)
    rng = random.Random(7)
    L = [7, 12, 15, 15][i]
    paths = []
    for k in range(8):
        ang = k * 3.14159 / 4 + rng.uniform(-0.15, 0.15)
        pts, r = [(15.5, 15.5)], 0
        while r < L:
            r += 3
            side = (-1) ** len(pts) * 1.6
            import math
            pts.append((15.5 + math.cos(ang) * r - math.sin(ang) * side, 15.5 + math.sin(ang) * r + math.cos(ang) * side))
        paths.append(pts)
    d = ImageDraw.Draw(im)
    for pts in paths:
        segs = list(zip(pts, pts[1:]))
        if i >= 2: segs = segs[1:]                       # (se apaga desde dentro)
        if i == 3: segs = segs[1::2]                     # (y quedan trozos)
        for a, b in segs: d.line([a, b], fill=PAL['B'], width=3)
    for pts in paths:
        segs = list(zip(pts, pts[1:]))
        if i >= 2: segs = segs[1:]
        if i == 3: segs = segs[1::2]
        for a, b in segs: d.line([a, b], fill=PAL['b'], width=1)
    if i == 0:
        d.rectangle([13, 13, 18, 18], fill=PAL['b'])     # (el destello del centro)
    return im


def sheet(frames, w, h):
    s = Image.new('RGBA', (w * len(frames), h), T)
    for i, f in enumerate(frames): s.paste(f, (i * w, 0))
    return s


def main():
    os.makedirs(OUT, exist_ok=True)
    crates = [crate(k) for k in ('idle', 'charged', 'hit')]
    blasts = [bolts(i) for i in range(4)]
    sheet(crates, 12, 12).save(os.path.join(OUT, 'crate-Sheet.png'))
    sheet(blasts, 32, 32).save(os.path.join(OUT, 'bolt-Sheet.png'))
    if APPLY:
        print('  →', OUT); return
    W, H = 900, 560
    pv = Image.new('RGBA', (W, H), (138, 192, 235, 255))
    for x in range(W):
        for y in range(470, H): pv.putpixel((x, y), (96, 70, 52, 255) if y > 478 else (110, 170, 70, 255))
    for i, c in enumerate(crates):
        pv.alpha_composite(c.resize((120, 120), Image.NEAREST), (30 + i * 150, 30))
    mon = Image.open(os.path.join(ROOT, 'assets/images/player/monstrito1.png')).convert('RGBA').resize((54, 96), Image.NEAREST)
    box = Image.open(os.path.join(ROOT, 'assets/images/mechanisms/box/costa-small.png')).convert('RGBA').resize((40, 40), Image.NEAREST)
    pv.alpha_composite(crates[0].resize((48, 48), Image.NEAREST), (80, 470 - 48))
    pv.alpha_composite(box, (150, 470 - 40))
    pv.alpha_composite(mon, (260, 470 - 96))
    pv.alpha_composite(crates[1].resize((48, 48), Image.NEAREST), (263, 470 - 96 - 44))
    drum = os.path.join(OUT, 'drum-Sheet.png')                       # (el Tambor Sísmico al lado, para comparar)
    if os.path.exists(drum):
        d = Image.open(drum).convert('RGBA').crop((0, 0, 12, 12)).resize((48, 48), Image.NEAREST)
        pv.alpha_composite(d, (200, 470 - 48))
    for i, s in enumerate(blasts):
        pv.alpha_composite(s.resize((128, 128), Image.NEAREST), (370 + i * 130, 300))
    pv.save(os.path.join(OUT, 'vista_previa_trueno.png'))
    print('  vista previa →', os.path.join(OUT, 'vista_previa_trueno.png'))


if __name__ == '__main__':
    main()
