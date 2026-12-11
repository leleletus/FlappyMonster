#!/usr/bin/env python3
# tools/fnf/groove_fnf_stage.py — EL ESCENARIO del mod de FNF (docs/design/fnf-groove-mod.md): la arena del Cangrejo Groove 1:1.
#   · lo QUIETO lo dibuja el propio juego (tools/fnf/export MODE=stage): el cielo de noche de la costa, el plano de fondo, las
#     casillas con sus decoraciones, la pista de baile apagada y las decoraciones de delante, a su tamaño de pantalla
#   · lo que se MUEVE al compás (ecualizador, láseres, motas, bola de discoteca, fuegos artificiales, las dos filas de público con
#     sus barras de luz y pinzas, los bafles con sus aros y notas, los focos) lo anima el script del escenario
#     (scripts/stages/groove-stage.hxc) con LAS MISMAS CUENTAS que groovecrab_stage.lua (GC:renderBack, drawCrowd,
#     drawFireworks, drawSpotlights) y las imágenes del juego (copiadas tal cual), del reloj de la canción
#   · los fuegos artificiales salen del chart del juego (fácil a la izquierda, normal a la derecha), como en la arena
#   python3 tools/fnf/groove_fnf_stage.py            → ~/FlappyMonster_pruebas/fnf_groove/escenario/
#   INSTALL=1 → el mod
import json, math, os, shutil, subprocess
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SAVE = os.path.expanduser('~/.local/share/love/fm_fnf_export/stage')
MOD = os.path.expanduser('~/Descargas/funkin-vslice/mods/flappymonster')
OUT = MOD if os.environ.get('INSTALL') else os.path.expanduser('~/FlappyMonster_pruebas/fnf_groove/escenario')
IMG = f'{OUT}/images/groove'
GC_DIR = f'{ROOT}/assets/images/bosses/groovecrab'
SPECIES = ['crabby', 'crabby_river', 'crabby_cave', 'crabby_fortress', 'crabby_ice', 'crabby_lava']
S16 = 0.1
# dónde están los personajes, en la zona (0 = borde izquierdo, 1 = derecho): el cangrejo (rival) a la izquierda, el monstruo a la
# derecha; sus pies en el suelo de la arena. Sus cuadros (groove_fnf_chars.py) llevan los pies a 10 / 6 px del borde de abajo
CRAB_AT, MONSTER_AT = 0.30, 0.72
CRAB_FEET_PAD, MONSTER_FEET_PAD = 10, 6
CAMERA_ZOOM = 1.0
# la CÁMARA (la lleva el script): a quién mira (punto respecto a sus pies) y con qué zoom; en los dúos, al centro y más abierta
CAM = {'crab': [110, -170, 1.12], 'monster': [-90, -120, 1.35], 'duo': [0, -150, 0.92], 'nudge': 26, 'lerp': 3.0}


def export():
    env = dict(os.environ, FM_TEST_HIDE='1', MODE='stage')
    subprocess.run(['love', os.path.join(ROOT, 'tools/fnf/export')], check=True, env=env, capture_output=True)
    return json.load(open(f'{SAVE}/stage.json'))


def copy(src, name):
    shutil.copy(src, f'{IMG}/{name}')


def night_bake(src, dst, night):
    """la NOCHE del juego (src/fx/Darkness.lua, ánimo 'night'): un mapa de luz que se MULTIPLICA sobre la escena; en esta arena
    es un solo color (no hay luces), así que lo quieto se multiplica aquí y lo que se mueve lo tiñe el script con el mismo color"""
    im = Image.open(src).convert('RGBA')
    r, g, b, a = im.split()
    r, g, b = (ch.point(lambda v, k=k: round(v * k)) for ch, k in zip((r, g, b), night))
    Image.merge('RGBA', (r, g, b, a)).save(dst)


def images(st, crab_xy):
    os.makedirs(f'{IMG}/crowd', exist_ok=True)
    for n in ('sky', 'backplane', 'tiles', 'floor', 'front', 'platforms'): night_bake(f'{SAVE}/{n}.png', f'{IMG}/{n}.png', st['night'])
    for n in ('discoball-Sheet', 'speaker-Sheet', 'note-Sheet', 'firework-Sheet', 'glowstick-Sheet', 'panel-Sheet', 'deck-Sheet',
              'led-Sheet', 'arrow'):
        copy(f'{GC_DIR}/{n}.png', f'{n}.png')
    # el triángulo de "¡ojo!" que sube desde una baldosa (GC:drawFloor: polígono 28x18)
    tri = Image.new('RGBA', (28, 18), (0, 0, 0, 0))
    ImageDraw.Draw(tri).polygon([(0, 18), (28, 18), (14, 0)], fill=(255, 255, 255, 255))
    tri.save(f'{IMG}/warn.png')
    # los sonidos del público (assets/sounds/bosses/groove: vítores y abucheos), en OGG para FNF
    os.makedirs(f'{OUT}/sounds/groove', exist_ok=True)
    for n in ('cheer', 'boo'):
        subprocess.run(['ffmpeg', '-v', 'quiet', '-y', '-i', f'{ROOT}/assets/sounds/bosses/groove/{n}.wav', '-c:a', 'libvorbis',
                        '-q:a', '5', f'{OUT}/sounds/groove/{n}.ogg'], check=True)
    sizes = {'crab': [], 'gummy': []}                                 # (listas: el script no tiene Reflect)
    for sp in SPECIES:
        row = []
        for f in (1, 2, 3):
            src = f'{ROOT}/assets/images/enemies/{sp}/crab{f}.png'
            copy(src, f'crowd/{sp}_crab{f}.png'); row.append(list(Image.open(src).size))
        sizes['crab'].append(row)
    for f in (1, 2):
        src = f'{ROOT}/assets/images/enemies/gummy/gummy{f}.png'
        copy(src, f'crowd/gummy{f}.png'); sizes['gummy'].append(list(Image.open(src).size))
    claws = []
    for sp, c in zip(SPECIES, st['claws']):
        if c:
            src = f'{ROOT}/{c["file"]}'
            copy(src, f'crowd/{sp}_claw.png')
            im = Image.open(src)
            claws.append(dict(c, n=im.size[0] // c['w'], h=im.size[1]))
        else:
            claws.append(None)
    # lo que el juego dibuja con primitivas, como imágenes: el píxel blanco (barras, láseres, motas, cadena), los aros de los bafles
    # (radio 60 + 160·tiempo durante medio tiempo, trazo de 4 px: un cuadro por radio), el fogonazo (círculo de radio 70)
    Image.new('RGBA', (1, 1), (255, 255, 255, 255)).save(f'{IMG}/px.png')
    radii = list(range(60, 141, 4))
    ring = Image.new('RGBA', (2 * 144 * len(radii), 2 * 144), (0, 0, 0, 0))
    d = ImageDraw.Draw(ring)
    for i, r in enumerate(radii):
        cx = i * 288 + 144
        d.ellipse((cx - r - 2, 144 - r - 2, cx + r + 2, 144 + r + 2), outline=(255, 255, 255, 255), width=4)
    ring.save(f'{IMG}/ring-Sheet.png')
    fl = Image.new('RGBA', (140, 140), (0, 0, 0, 0))
    ImageDraw.Draw(fl).ellipse((0, 0, 139, 139), fill=(255, 255, 255, 255))
    fl.save(f'{IMG}/flash.png')
    # los focos: dos conos desde arriba hacia el cangrejo (GC:drawSpotlights), en el sistema de la vista
    vx, vy, vw, vh = st['view']
    zx0, zx1, zy0 = st['zone']
    T = st['T']
    fx, fy = crab_xy
    cones = []
    for i, sx0 in enumerate((zx0 + T, zx1 - T)):
        x0, y0 = math.floor(sx0 - vx), math.floor(zy0 - 2 * T - vy)
        pts = [(x0 - 16, y0), (x0 + 16, y0), (fx + 1.4 * T, fy), (fx - 1.4 * T, fy)]
        bx0, by0 = math.floor(min(p[0] for p in pts)), math.floor(min(p[1] for p in pts))
        bx1, by1 = math.ceil(max(p[0] for p in pts)), math.ceil(max(p[1] for p in pts))
        im = Image.new('RGBA', (bx1 - bx0 + 1, by1 - by0 + 1), (0, 0, 0, 0))
        ImageDraw.Draw(im).polygon([(x - bx0, y - by0) for x, y in pts], fill=(255, 255, 255, 255))
        im.save(f'{IMG}/cone{i}.png')
        cones.append([bx0, by0])
    return sizes, claws, radii, cones


def fireworks():
    """cada nota del chart fácil (mitad izquierda) y normal (derecha): [semicorchea absoluta, carril 1-4, lado 1-2]"""
    c = json.load(open(f'{ROOT}/assets/charts/groove.json'))['charts']
    out = []
    for side, name in ((1, 'easy'), (2, 'normal')):
        for cb, row in c[name].items():
            for j in range(0, len(row), 2):
                out.append([int(cb) * 16 + row[j], row[j + 1] + 1, side])
    return sorted(out)


def main():
    st = export()
    vx, vy, vw, vh = st['view']
    zx0, zx1, zy0 = st['zone']
    fy = st['floorY']
    crab_x = round(zx0 + (zx1 - zx0) * CRAB_AT - vx)
    mon_x = round(zx0 + (zx1 - zx0) * MONSTER_AT - vx)
    feet = fy - vy
    os.makedirs(IMG, exist_ok=True)
    sizes, claws, radii, cones = images(st, (crab_x, feet))
    os.makedirs(f'{OUT}/data/groove', exist_ok=True)
    fw = fireworks()
    json.dump(fw, open(f'{OUT}/data/groove/fireworks.json', 'w'))
    stage = {
        'version': '1.0.0', 'name': 'Groove Crab Arena (FlappyMonster)', 'cameraZoom': CAMERA_ZOOM, 'props': [],
        'characters': {
            'bf': {'zIndex': 300, 'position': [mon_x, feet + MONSTER_FEET_PAD], 'cameraOffsets': [-120, -40]},
            'dad': {'zIndex': 200, 'position': [crab_x, feet + CRAB_FEET_PAD], 'cameraOffsets': [120, -40]},
            'gf': {'zIndex': 100, 'position': [round((crab_x + mon_x) / 2), feet], 'cameraOffsets': [0, 0]},
        },
    }
    os.makedirs(f'{OUT}/data/stages', exist_ok=True)
    json.dump(stage, open(f'{OUT}/data/stages/groove-stage.json', 'w'), indent=1)
    consts = {
        'VIEW_X': vx, 'VIEW_Y': vy, 'ZX0': zx0, 'ZX1': zx1, 'ZY0': zy0, 'FLOOR_Y': fy, 'T': st['T'],
        'SIZES_CRAB': sizes['crab'], 'SIZES_GUMMY': sizes['gummy'], 'CLAWS': claws, 'RADII': radii, 'CONES': cones,
        'NIGHT': st['night'], 'BALL_DY': st['ballDy'], 'PANELS': st['panels'], 'FLOOR': st['floor'],
        'PLATFORMS': st['platforms'], 'DECKS': st['decks'],
        'CRAB_X': crab_x, 'MON_X': mon_x, 'FEET': feet, 'CAM': CAM,
    }
    tpl = open(f'{ROOT}/tools/fnf/groove-stage.hxc.in').read()
    os.makedirs(f'{OUT}/scripts/stages', exist_ok=True)
    open(f'{OUT}/scripts/stages/groove-stage.hxc', 'w').write(tpl.replace('/*CONSTS*/', json.dumps(consts)))
    # la referencia del juego, para comparar
    for i in range(4): shutil.copy(f'{SAVE}/ref_{i}.png', f'{OUT}/data/groove/ref_{i}.png') if not os.environ.get('INSTALL') else None
    print(f'  vista {vw}x{vh} (desde {vx},{vy}); suelo y = {feet}; cangrejo x = {crab_x}, monstruo x = {mon_x}; '
          f'{len(fw)} fuegos; pista en {len(st["floor"])} compases; {len(st["decks"])} platos → {OUT}')
    return crab_x, mon_x, feet


if __name__ == '__main__':
    main()
