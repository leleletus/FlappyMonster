#!/usr/bin/env python3
# tools/art/world/make_bubble_columns.py — el arte de las CORRIENTES DE BURBUJAS (2026-12-07,
# src/world/entities/types/mechanisms/bubbles.lua): la base de cada una (16x6: una rejilla de piedra con agujeros) y sus
# burbujas (tira de 3 cuadros 4x4). Arriba: burbujas claras, base con brillo turquesa. Abajo: burbujas oscuras, base
# con un remolino oscuro.
#   python3 tools/art/world/make_bubble_columns.py            → vista previa en FlappyMonster_pruebas/burbujas/
#   python3 tools/art/world/make_bubble_columns.py --apply    → assets/images/mechanisms/bubbles/
import os, sys
from PIL import Image

ROOT = os.path.normpath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))
OUT = os.path.join(ROOT, 'assets', 'images', 'mechanisms', 'bubbles') if '--apply' in sys.argv else \
      os.path.join(os.path.expanduser('~/FlappyMonster_pruebas'), 'burbujas')
T = (0, 0, 0, 0)

PAL = {
    'up':   {'o': (24, 30, 44, 255), 'd': (58, 66, 84, 255), 'm': (92, 102, 120, 255), 'l': (128, 138, 154, 255),
             'g': (96, 226, 224, 255), 'G': (190, 255, 250, 255),
             'b1': (220, 246, 255, 255), 'b2': (150, 210, 245, 255), 'b3': (90, 160, 220, 255)},
    'down': {'o': (18, 20, 34, 255), 'd': (44, 46, 66, 255), 'm': (70, 72, 96, 255), 'l': (100, 102, 128, 255),
             'g': (40, 52, 120, 255), 'G': (84, 96, 170, 255),
             'b1': (120, 140, 200, 255), 'b2': (70, 90, 160, 255), 'b3': (34, 44, 100, 255)},
}
# la base: rejilla de 16x6 ('.' vacío; g/G = lo que sale por los agujeros)
BASE = [
    '..oooooooooooo..',
    '.oGmgmmGmmgmGmo.',
    'oolgldlgldlgldoo',
    'odmmmmmmmmmmmmdo',
    'oddmdddmdddmddoo',
    'oooooooooooooooo',
]
# burbujas 4x4: grande, mediana, pequeña
BUBS = [
    ['.ab.', 'a..b', 'b..c', '.cc.'],
    ['....', '.ab.', '.bc.', '....'],
    ['....', '.a..', '....', '....'],
]


def make(kind):
    p = PAL[kind]
    base = Image.new('RGBA', (16, 6), T)
    for y, row in enumerate(BASE):
        for x, ch in enumerate(row):
            if ch != '.': base.putpixel((x, y), p[ch])
    sheet = Image.new('RGBA', (12, 4), T)
    for i, b in enumerate(BUBS):
        for y, row in enumerate(b):
            for x, ch in enumerate(row):
                if ch != '.': sheet.putpixel((i * 4 + x, y), p[{'a': 'b1', 'b': 'b2', 'c': 'b3'}[ch]])
    os.makedirs(OUT, exist_ok=True)
    base.save(os.path.join(OUT, f'{kind}-base.png'))
    sheet.save(os.path.join(OUT, f'{kind}-bubbles-Sheet.png'))
    print('  ', kind, '→', OUT)


if __name__ == '__main__':
    for k in ('up', 'down'): make(k)
