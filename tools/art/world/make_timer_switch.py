#!/usr/bin/env python3
# tools/art/world/make_timer_switch.py — el arte del BOTÓN TEMPORIZADOR (2026-12-07,
# src/world/entities/types/mechanisms/timerswitch.lua): tira de 2 cuadros 14x12 — 1 arriba (cúpula dorada con un reloj
# en la base), 2 aplastado (pulsado).
#   python3 tools/art/world/make_timer_switch.py            → vista previa en FlappyMonster_pruebas/boton_timer/
#   python3 tools/art/world/make_timer_switch.py --apply    → assets/images/mechanisms/timerswitch/
import os, sys
from PIL import Image

ROOT = os.path.normpath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))
OUT = os.path.join(ROOT, 'assets', 'images', 'mechanisms', 'timerswitch') if '--apply' in sys.argv else \
      os.path.join(os.path.expanduser('~/FlappyMonster_pruebas'), 'boton_timer')
C = {'o': (30, 24, 30, 255), 'y': (250, 196, 52, 255), 'Y': (255, 236, 140, 255), 'd': (196, 126, 30, 255),
     'g': (92, 96, 110, 255), 'G': (140, 146, 160, 255), 'w': (240, 240, 236, 255), 'k': (30, 24, 30, 255)}
UP = [
    '...oooooooo...',
    '..oYYyyyyyyo..',
    '.oYyyyyyyyydo.',
    '.oyyyyyyyyydo.',
    '.oyyyyyyyyddo.',
    '.oddddddddddo.',
    'oooooooooooooo',
    'oGGGGwwwwGGGGo',
    'oGggwwkwwwggGo',
    'oGggwwkkkwggGo',
    'oGggggwwwgggGo',
    'oooooooooooooo',
]
DOWN = [
    '..............',
    '..............',
    '..............',
    '..............',
    '..............',
    '...oooooooo...',
    'ooYyyyyyyyddoo',
    'oGGGGwwwwGGGGo',
    'oGggwwkwwwggGo',
    'oGggwwkkkwggGo',
    'oGggggwwwgggGo',
    'oooooooooooooo',
]

if __name__ == '__main__':
    im = Image.new('RGBA', (28, 12), (0, 0, 0, 0))
    for f, rows in enumerate((UP, DOWN)):
        for y, row in enumerate(rows):
            for x, ch in enumerate(row):
                if ch != '.': im.putpixel((f * 14 + x, y), C[ch])
    os.makedirs(OUT, exist_ok=True)
    im.save(os.path.join(OUT, 'button-Sheet.png'))
    print('  →', OUT)
