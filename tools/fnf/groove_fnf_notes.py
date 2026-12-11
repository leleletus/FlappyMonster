#!/usr/bin/env python3
# tools/fnf/groove_fnf_notes.py — LAS FLECHAS del mod de FNF (docs/design/fnf-groove-mod.md): el estilo de notas 'flappymonster' de
# V-Slice con las texturas del duelo de ritmo del juego (assets/images/ui/rhythm/, src/ui/RhythmDuel.lua):
#   strums-Sheet      las quietas (grises)              → staticX
#   strums_hit-Sheet  pulsada (con el borde de color)    → pressedX
#   notes-Sheet       la nota (rellena)                  → noteX y, al acertar, confirmX
#   splash-Sheet      el impacto: 3 cuadros por carril   → la salpicadura (a la velocidad del juego: SPLASH_T 0,16 s)
#   las NOTAS LARGAS (el juego no tiene): nuevas, con los colores de cada flecha (relleno, brillo, sombra y el contorno oscuro),
#   en el formato de las de la semana pixel de FNF (8 columnas de 9 px: tramo y final de cada carril, izquierda abajo arriba derecha)
# A ×4 (24 px: 96 en pantalla, casi los 102 de la semana pixel). Lo demás (cuenta atrás, puntuaciones) sale del estilo 'pixel'.
#   python3 tools/fnf/groove_fnf_notes.py   (INSTALL=1 → el mod)
import copy, json, os
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
RH = f'{ROOT}/assets/images/ui/rhythm'
FNF = os.path.expanduser('~/Descargas/funkin-vslice')
MOD = f'{FNF}/mods/flappymonster'
OUT = MOD if os.environ.get('INSTALL') else os.path.expanduser('~/FlappyMonster_pruebas/fnf_groove/notas')
DIRS = ['Left', 'Down', 'Up', 'Right']
SCALE = 4.0
OUTLINE = (24, 20, 38, 255)
# (relleno, brillo, sombra) de cada flecha, de notes-Sheet.png
COLS = [((236, 72, 153), (255, 170, 214), (160, 32, 104)), ((56, 200, 232), (176, 240, 255), (24, 120, 170)),
        ((92, 214, 92), (190, 250, 170), (36, 140, 70)), ((250, 204, 46), (255, 240, 160), (190, 130, 20))]
SPLASH_NAMES = ['pink', 'cyan', 'green', 'yellow']


def arrows():
    strums = Image.open(f'{RH}/strums-Sheet.png').convert('RGBA')
    hit = Image.open(f'{RH}/strums_hit-Sheet.png').convert('RGBA')
    notes = Image.open(f'{RH}/notes-Sheet.png').convert('RGBA')
    sheet = Image.new('RGBA', (96, 72), (0, 0, 0, 0))
    sheet.paste(strums, (0, 0)); sheet.paste(hit, (0, 24)); sheet.paste(notes, (0, 48))
    xml = ['<?xml version="1.0" encoding="utf-8"?>', '<TextureAtlas imagePath="fm-arrows.png">']
    for i, d in enumerate(DIRS):
        x = i * 24
        for name, y in ((f'static{d}0001', 0), (f'note{d}0001', 48), (f'pressed{d}0001', 24), (f'pressed{d}0002', 24),
                        (f'confirm{d}0001', 48), (f'confirm{d}0002', 48)):
            xml.append(f'\t<SubTexture name="{name}" x="{x}" y="{y}" width="24" height="24"/>')
    xml.append('</TextureAtlas>')
    return sheet, '\n'.join(xml) + '\n'


def holds():
    """8 columnas de 9x6: tramo y final de cada carril. El tramo: contorno, brillo a la izquierda, relleno, sombra a la derecha;
    el final se redondea y se cierra con el contorno"""
    W, H = 9, 6
    im = Image.new('RGBA', (8 * W, H), (0, 0, 0, 0))
    px = im.load()
    for l, (fill, light, shade) in enumerate(COLS):
        row = [None, OUTLINE, light + (255,), fill + (255,), fill + (255,), fill + (255,), shade + (255,), OUTLINE, None]
        x0 = 2 * l * W
        for y in range(H):
            for x in range(W):
                if row[x]: px[x0 + x, y] = row[x]
        x1 = x0 + W
        for y in range(3):
            for x in range(W):
                if row[x]: px[x1 + x, y] = row[x]
        for x, c in zip(range(1, 8), [None, OUTLINE, light + (255,), fill + (255,), shade + (255,), OUTLINE, None]):
            if c: px[x1 + x, 3] = c
        for x in range(3, 6): px[x1 + x, 4] = OUTLINE
    return im


def splashes():
    sp = Image.open(f'{RH}/splash-Sheet.png').convert('RGBA')        # 3 cuadros de 48 por fila, una fila por carril
    xml = ['<?xml version="1.0" encoding="utf-8"?>', '<TextureAtlas imagePath="fm-splash.png">']
    for l, n in enumerate(SPLASH_NAMES):
        for f in range(3):
            xml.append(f'\t<SubTexture name="{n}1{f:04d}" x="{f * 48}" y="{l * 48}" width="48" height="48"/>')
    xml.append('</TextureAtlas>')
    return sp, '\n'.join(xml) + '\n'


def style():
    base = json.load(open(f'{FNF}/assets/data/notestyles/pixel.json'))
    a = base['assets']
    s = {'version': base['version'], 'name': 'FlappyMonster', 'author': 'FlappyMonster', 'fallback': 'pixel', 'assets': {}}
    n = copy.deepcopy(a['note']); n.update(assetPath='notes/fm-arrows', scale=SCALE)
    st = copy.deepcopy(a['noteStrumline']); st.update(assetPath='notes/fm-arrows', scale=SCALE)
    h = copy.deepcopy(a['holdNote']); h.update(assetPath='notes/fm-holds', scale=SCALE)
    sp = copy.deepcopy(a['noteSplash']); sp.update(assetPath='notes/fm-splash', scale=3.0 * SCALE / 3.0)
    sp['data'].update(framerateDefault=19, framerateVariance=0, blendMode='normal')
    for l, d in enumerate(['left', 'down', 'up', 'right']):
        sp['data'][f'{d}Splashes'] = [{'prefix': f'{SPLASH_NAMES[l]}1'}]
    s['assets'] = {'note': n, 'noteStrumline': st, 'holdNote': h, 'noteSplash': sp,
                   'holdNoteCover': {'assetPath': None, 'data': {'enabled': False}}}
    return s


def main():
    os.makedirs(f'{OUT}/images/notes', exist_ok=True)
    sheet, xml = arrows()
    sheet.save(f'{OUT}/images/notes/fm-arrows.png'); open(f'{OUT}/images/notes/fm-arrows.xml', 'w').write(xml)
    holds().save(f'{OUT}/images/notes/fm-holds.png')
    sp, sxml = splashes()
    sp.save(f'{OUT}/images/notes/fm-splash.png'); open(f'{OUT}/images/notes/fm-splash.xml', 'w').write(sxml)
    os.makedirs(f'{OUT}/data/notestyles', exist_ok=True)
    json.dump(style(), open(f'{OUT}/data/notestyles/flappymonster.json', 'w'), indent=1)
    holds().resize((72 * 12, 6 * 12), Image.NEAREST).save(f'{os.path.expanduser("~/FlappyMonster_pruebas/fnf_groove")}/notas_largas_x12.png')
    print(f'  estilo flappymonster: flechas, notas largas (nuevas), salpicaduras → {OUT}')


if __name__ == '__main__':
    main()
