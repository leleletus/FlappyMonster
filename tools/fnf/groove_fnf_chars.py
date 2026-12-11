#!/usr/bin/env python3
# tools/fnf/groove_fnf_chars.py — los PERSONAJES del mod de FNF (docs/design/fnf-groove-mod.md): el cangrejo (el rival) y el monstruo
# (el jugador), con los fotogramas que dibuja el propio juego (tools/fnf/export: su código, a 6 px por píxel de arte, con el estirar
# y aplastar dentro), juntados en atlas Sparrow (PNG + XML; cada cuadro recortado, con frameX/frameY para que todos midan lo mismo
# y los pies no se muevan; los repetidos, una sola vez) y su JSON de personaje de V-Slice.
#   python3 tools/fnf/groove_fnf_chars.py           → ~/FlappyMonster_pruebas/fnf_groove/personajes/ (+ hoja de revisión)
#   INSTALL=1 → ~/Descargas/funkin-vslice/mods/flappymonster/ (images/characters/, data/characters/)
import hashlib, json, os, subprocess
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
FRAMES = os.path.expanduser('~/.local/share/love/fm_fnf_export/frames')
MOD = os.path.expanduser('~/Descargas/funkin-vslice/mods/flappymonster')
OUT = MOD if os.environ.get('INSTALL') else os.path.expanduser('~/FlappyMonster_pruebas/fnf_groove/personajes')
CHARS = {
    'crab': dict(id='fm-groovecrab', name='Groove Crab', singTime=3.2,       # (el juego: SING_HOLD 0,32 s; 1 paso = 0,1 s)
                 order=['danceLeft', 'danceRight', 'singLEFT', 'singDOWN', 'singUP', 'singRIGHT']),
    'monster': dict(id='fm-monster', name='Monster (FlappyMonster)', singTime=3.4,   # (RhythmDuel: HOLD_OK 0,34 s)
                    order=['danceLeft', 'danceRight', 'singLEFT', 'singDOWN', 'singUP', 'singRIGHT', 'singLEFTmiss',
                           'singDOWNmiss', 'singUPmiss', 'singRIGHTmiss', 'firstDeath', 'deathLoop', 'deathConfirm']),
}
ATLAS_W = 2048


def export_frames():
    env = dict(os.environ, FM_TEST_HIDE='1')
    subprocess.run(['love', os.path.join(ROOT, 'tools/fnf/export')], check=True, env=env, capture_output=True)


def pack(who, c, man):
    m = man['chars'][who]
    W, H = m['w'], m['h']
    uniq, frames = {}, []                                            # (hash → recorte) · (nombre, hash, x0, y0)
    for anim in c['order']:
        for i in range(m['anims'][anim]['frames']):
            im = Image.open(f'{FRAMES}/{who}/{anim}/{i:02d}.png').convert('RGBA')
            bb = im.getbbox() or (0, 0, 1, 1)
            crop = im.crop(bb)
            h = hashlib.md5(crop.tobytes() + bytes(str(crop.size), 'ascii')).hexdigest()
            uniq.setdefault(h, crop)
            frames.append((f'{anim} instance 1{i:04d}', h, bb[0], bb[1]))
    # estantes: de más alto a más bajo
    pos, x, y, row = {}, 0, 0, 0
    for h, im in sorted(uniq.items(), key=lambda kv: -kv[1].size[1]):
        w_, h_ = im.size
        if x + w_ > ATLAS_W: x, y, row = 0, y + row + 2, 0
        pos[h] = (x, y); x += w_ + 2; row = max(row, h_)
    atlas = Image.new('RGBA', (ATLAS_W, y + row), (0, 0, 0, 0))
    for h, (px, py) in pos.items(): atlas.paste(uniq[h], (px, py))
    atlas = atlas.crop((0, 0, max(px + uniq[h].size[0] for h, (px, py) in pos.items()), atlas.size[1]))
    os.makedirs(f'{OUT}/images/characters', exist_ok=True)
    atlas.save(f'{OUT}/images/characters/{c["id"]}.png')
    xml = ['<?xml version="1.0" encoding="utf-8"?>', f'<TextureAtlas imagePath="{c["id"]}.png">']
    for name, h, x0, y0 in frames:
        px, py = pos[h]; w_, h_ = uniq[h].size
        xml.append(f'\t<SubTexture name="{name}" x="{px}" y="{py}" width="{w_}" height="{h_}" '
                   f'frameX="{-x0}" frameY="{-y0}" frameWidth="{W}" frameHeight="{H}"/>')
    xml.append('</TextureAtlas>')
    open(f'{OUT}/images/characters/{c["id"]}.xml', 'w').write('\n'.join(xml) + '\n')
    anims = []
    for anim in c['order']:
        a = {'name': anim, 'prefix': f'{anim} instance 1', 'frameRate': man['fps'], 'offsets': [0, 0]}
        if m['anims'][anim]['loop']: a['looped'] = True
        anims.append(a)
    data = {'version': '1.0.1', 'name': c['name'], 'assetPath': f'characters/{c["id"]}', 'renderType': 'sparrow',
            'singTime': c['singTime'], 'isPixel': True, 'scale': 1, 'flipX': False, 'startingAnimation': 'danceRight',
            'healthIcon': {'id': c['id'], 'isPixel': True}, 'animations': anims}
    if who == 'monster': data['death'] = {'cameraOffsets': [0, 0]}
    os.makedirs(f'{OUT}/data/characters', exist_ok=True)
    json.dump(data, open(f'{OUT}/data/characters/{c["id"]}.json', 'w'), indent=1)
    print(f'  {c["id"]}: {len(frames)} cuadros ({len(uniq)} distintos), cuadro {W}x{H}, atlas {atlas.size[0]}x{atlas.size[1]}, '
          f'{len(anims)} animaciones')
    return atlas


OUTLINE = {'crab': (27, 16, 54, 255), 'monster': (232, 224, 255, 255)}   # (el monstruo es casi negro: contorno claro)


def outline(im, col):
    """1 px de contorno alrededor de lo opaco (en cruz, como los iconos pixel de FNF)"""
    a = im.getchannel('A').point(lambda v: 255 if v > 0 else 0)
    out = Image.new('RGBA', im.size, (0, 0, 0, 0))
    ring = Image.new('L', im.size, 0)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        ring.paste(255, (0, 0), a.transform(im.size, Image.AFFINE, (1, 0, -dx, 0, 1, -dy)))
    out.paste(Image.new('RGBA', im.size, col), (0, 0), ring)
    out.alpha_composite(im)
    return out


def icons():
    """icon-<id>.png: 64x32, normal y perdiendo (los iconos pixel de FNF), dibujados por el juego (export: *_icon)"""
    os.makedirs(f'{OUT}/images/icons', exist_ok=True)
    for who, c in CHARS.items():
        out = Image.new('RGBA', (64, 32), (0, 0, 0, 0))
        for i, st in enumerate(('normal', 'losing')):
            im = Image.open(f'{FRAMES}/{who}_icon/{st}/00.png').convert('RGBA')
            out.paste(outline(im, OUTLINE[who]), (32 * i, 0))
        out.save(f'{OUT}/images/icons/icon-{c["id"]}.png')
        out.resize((64 * 6, 32 * 6), Image.NEAREST).save(f'{PREVIEW}/icono_{who}_x6.png')
    if os.environ.get('INSTALL'):                                     # (el icono del mod en la lista de mods: el monstruo)
        Image.open(f'{OUT}/images/icons/icon-fm-monster.png').crop((0, 0, 32, 32)).resize((128, 128), Image.NEAREST) \
            .save(f'{MOD}/_polymod_icon.png')
    print(f'  iconos: {", ".join(c["id"] for c in CHARS.values())}')


PREVIEW = os.path.expanduser('~/FlappyMonster_pruebas/fnf_groove/personajes')


def main():
    export_frames()
    man = json.load(open(f'{FRAMES}/manifest.json'))
    os.makedirs(PREVIEW, exist_ok=True)
    for who, c in CHARS.items(): pack(who, c, man)
    icons()
    print(f'  → {OUT}')


if __name__ == '__main__':
    main()
