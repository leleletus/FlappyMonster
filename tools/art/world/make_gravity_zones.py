#!/usr/bin/env python3
# tools/art/world/make_gravity_zones.py — el arte de las ZONAS DE GRAVEDAD (2026-12-08,
# src/world/entities/types/mechanisms/gravityzone.lua, systems/Gravity.render). Por tipo (low = baja, azulada; high =
# alta, naranja):
#   <kind>-tile.png        16x16 relleno que se repite (casi transparente: un velo con una trama de puntos)
#   <kind>-edge.png        16x4  borde (tramos rectos) que se repite por los cuatro lados (girado en los verticales)
#   <kind>-motes-Sheet.png partículas, 3 cuadros: baja = motas 4x4 que suben; alta = rayas 4x6 que caen
#   <kind>-icon.png        16x16 icono del editor (flecha hacia arriba ligera / hacia abajo pesada)
# Se dibujan a ×4 (GUMMY_SCALE): una casilla = 16 px de arte. Pixel art, bordes duros (docs/art/style-rules.md).
#   python3 tools/art/world/make_gravity_zones.py            → vista previa en FlappyMonster_pruebas/gravedad/
#   python3 tools/art/world/make_gravity_zones.py --apply    → assets/images/mechanisms/gravity/
import os, sys
from PIL import Image

ROOT = os.path.normpath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))
OUT = os.path.join(ROOT, 'assets', 'images', 'mechanisms', 'gravity') if '--apply' in sys.argv else \
      os.path.join(os.path.expanduser('~/FlappyMonster_pruebas'), 'gravedad')
T = (0, 0, 0, 0)

PAL = {
    'low':  {'veil': (110, 150, 255, 34), 'dot': (170, 200, 255, 70), 'edge': (150, 190, 255, 190),
             'edge2': (90, 120, 220, 150), 'a': (235, 245, 255, 255), 'b': (170, 205, 255, 230), 'c': (110, 150, 240, 200),
             'o': (30, 40, 80, 255)},
    'high': {'veil': (255, 140, 50, 34), 'dot': (255, 190, 120, 70), 'edge': (255, 170, 80, 190),
             'edge2': (210, 100, 40, 150), 'a': (255, 240, 200, 255), 'b': (255, 180, 90, 230), 'c': (230, 110, 40, 200),
             'o': (70, 30, 10, 255)},
}

# trama del relleno: puntos sueltos sobre el velo (16x16)
TILE_DOTS = [(3, 2), (11, 5), (6, 9), (14, 12), (1, 13), (9, 15)]
# borde 16x4: una línea sólida arriba y tramos discontinuos debajo (hacia dentro)
EDGE = [
    'EEEEEEEEEEEEEEEE',
    'eeee....eeee....',
    '................',
    '................',
]
# motas de la baja (4x4): grande, mediana, pequeña
MOTES = [
    ['.ab.', 'abbc', 'bbcc', '.cc.'],
    ['....', '.ab.', '.bc.', '....'],
    ['....', '.a..', '....', '....'],
]
# rayas de la alta (4x6): larga, media, corta (caen: la cabeza abajo)
STREAKS = [
    ['.c..', '.c..', '.b..', '.b..', '.a..', '.a..'],
    ['....', '....', '.c..', '.b..', '.a..', '.a..'],
    ['....', '....', '....', '.c..', '.b..', '.a..'],
]
# iconos 16x16: flecha hacia arriba con plumas (baja) / flecha gruesa hacia abajo con peso (alta)
ICON = {
    'low': [
        '.......oo.......',
        '......oaao......',
        '.....oaaaao.....',
        '....oaabbaao....',
        '...ooooabooooo..',
        '......oabo......',
        '......oabo......',
        '......oabo......',
        '......oabo......',
        '..o...oabo...o..',
        '.oco..oabo..oco.',
        '..o...oabo...o..',
        '......oabo......',
        '......oooo......',
        '...o........o...',
        '..oco......oco..',
    ],
    'high': [
        '....oooooooo....',
        '....obbbbbbo....',
        '....oaabbbco....',
        '....oooooooo....',
        '......oabo......',
        '......oabo......',
        '......oabo......',
        '..ooooobboooo...',
        '..oaabbbbbbcco..',
        '...oaabbbbcco...',
        '....oaabbbco....',
        '.....oabbco.....',
        '......obco......',
        '.......oo.......',
        '................',
        '..oooooooooooo..',
    ],
}


def put(img, rows, p, ox=0, oy=0, keymap=None):
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch == '.': continue
            img.putpixel((ox + x, oy + y), p[keymap.get(ch, ch) if keymap else ch])


def make(kind):
    p = PAL[kind]
    os.makedirs(OUT, exist_ok=True)
    tile = Image.new('RGBA', (16, 16), p['veil'])
    for x, y in TILE_DOTS: tile.putpixel((x, y), p['dot'])
    tile.save(os.path.join(OUT, f'{kind}-tile.png'))
    edge = Image.new('RGBA', (16, 4), T)
    put(edge, EDGE, p, keymap={'E': 'edge', 'e': 'edge2'})
    edge.save(os.path.join(OUT, f'{kind}-edge.png'))
    if kind == 'low':
        sheet = Image.new('RGBA', (12, 4), T)
        for i, m in enumerate(MOTES): put(sheet, m, p, ox=i * 4)
    else:
        sheet = Image.new('RGBA', (12, 6), T)
        for i, m in enumerate(STREAKS): put(sheet, m, p, ox=i * 4)
    sheet.save(os.path.join(OUT, f'{kind}-motes-Sheet.png'))
    icon = Image.new('RGBA', (16, 16), T)
    put(icon, ICON[kind], p)
    icon.save(os.path.join(OUT, f'{kind}-icon.png'))
    print('  ', kind, '→', OUT)


if __name__ == '__main__':
    for k in ('low', 'high'): make(k)
