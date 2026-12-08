#!/usr/bin/env python3
# tools/sounds/props.py — los SONIDOS de lo nuevo aprobado en 0.5.67 (diseño en curso): el Soplón, la Balanza, la Caja,
# la Semilla, la Ventisca y el Géiser. Síntesis sencilla de 8 bits (ruido filtrado, cuadradas y senos con envolventes), como tools/sounds/mechanics.py.
#   python3 tools/sounds/props.py            → vistas previas (.wav) en FlappyMonster_pruebas/nuevos/sonidos/
#   python3 tools/sounds/props.py --apply    → assets/sounds/props/*.wav   (--only a,b: solo esos)
# Se comprueban con números: NO se han escuchado.
import os, sys, wave
import numpy as np
from scipy.signal import butter, sosfilt

SR = 22050
rng = np.random.default_rng(67)
ROOT = os.path.normpath(os.path.join(os.path.dirname(__file__), '..', '..'))
PRUEBAS = os.path.join(os.environ.get('FM_PRUEBAS', os.path.expanduser('~/FlappyMonster_pruebas')), 'nuevos', 'sonidos')
OUT = os.path.join(ROOT, 'assets', 'sounds', 'props')


def n_(d): return int(SR * d)
def t_(d): return np.arange(n_(d)) / SR
def noise(d): return rng.uniform(-1, 1, n_(d))
def band(x, lo, hi): return sosfilt(butter(2, [lo, hi], btype='band', fs=SR, output='sos'), x)
def low(x, f): return sosfilt(butter(2, f, btype='low', fs=SR, output='sos'), x)
def env(n, a=0.005, d=0.1):
    t = np.arange(n) / SR
    return np.clip(t / max(a, 1e-6), 0, 1) * np.exp(-t / d)
def sweep(f0, f1, d, wave='sin', duty=0.5):
    f = np.geomspace(f0, f1, n_(d)) if f0 > 0 and f1 > 0 else np.linspace(f0, f1, n_(d))
    ph = np.cumsum(f) / SR
    return np.sin(2 * np.pi * ph) if wave == 'sin' else np.where(ph % 1 < duty, 1.0, -1.0)
def pad(x, n): return np.concatenate([x, np.zeros(max(0, n - len(x)))])
def mix(*ps):
    n = max(len(p) for p in ps)
    return sum(pad(p, n) for p in ps)
def at(x, d): return np.concatenate([np.zeros(n_(d)), x])


def save(path, x, peak=0.8):
    x = x / (np.max(np.abs(x)) + 1e-9) * peak
    k = min(len(x), n_(0.004)); x[-k:] *= np.linspace(1, 0, k)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with wave.open(path, 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x * 32767).astype('<i2').tobytes())
    print(f'  {os.path.basename(path):24s} {len(x) / SR:.2f} s')


# ── EL SOPLÓN ──
def gust_inhale():
    """Inspira: aire que sube de tono y de fuerza (0,9 s) y una notita que sube (se hincha)"""
    d = 0.9
    x = noise(d)
    out = np.zeros(n_(d))
    for i in range(0, n_(d), 512):                           # (un paso-banda que sube: aspirar)
        u = i / n_(d)
        seg = band(x[i:i + 512 + 256], 300 + 1600 * u, 900 + 2600 * u)[:512]
        out[i:i + len(seg)] += seg * (0.2 + 0.8 * u)
    tone = sweep(220, 440, d, 'sq', 0.25) * np.linspace(0, 0.15, n_(d))
    return out + tone
def gust_blow():
    """Sopla: una racha que empieza fuerte y se va, con un silbido que baja (0,7 s)"""
    d = 0.7
    x = band(noise(d), 500, 4200) * env(n_(d), 0.01, 0.28)
    whistle = sweep(1400, 700, d) * env(n_(d), 0.02, 0.2) * 0.25
    return x + whistle
def gust_pop():
    """Revienta: un 'pop' corto y un soplo que se escapa"""
    pop = sweep(900, 180, 0.06) * env(n_(0.06), 0.001, 0.02)
    puff = band(noise(0.35), 400, 3000) * env(n_(0.35), 0.003, 0.09) * 0.7
    return mix(pop, at(puff, 0.02))


# ── LA BALANZA ──
# (v2, el usuario: "no suena a lo que es, más mecánico, cadena / cuerda / madera")
def clink(f, d=0.05):
    """Un eslabón contra otro: chasquido de metal (ruido agudo) y un anillo corto inarmónico"""
    tt = t_(d)
    ring = (np.sin(2 * np.pi * f * tt) + 0.6 * np.sin(2 * np.pi * f * 2.76 * tt) + 0.3 * np.sin(2 * np.pi * f * 5.4 * tt))
    return band(noise(d), 2500, 8000) * env(n_(d), 0.0005, 0.006) * 0.8 + ring * env(n_(d), 0.0005, 0.018) * 0.35
def knock(f=180, d=0.09):
    """Golpe de MADERA: hueco y seco (dos modos y un poco de ruido de tabla)"""
    tt = t_(d)
    body = np.sin(2 * np.pi * f * tt) + 0.5 * np.sin(2 * np.pi * f * 2.3 * tt)
    return body * env(n_(d), 0.001, 0.025) + band(noise(d), 300, 2500) * env(n_(d), 0.0005, 0.008) * 0.6
def rope_creak(d, f0=95, f1=130):
    """La CUERDA que roza la polea: pulsos de fricción (se agarra y se suelta) a ~100 Hz, nasales"""
    f = np.geomspace(f0, f1, n_(d)) * (1 + 0.08 * np.sin(2 * np.pi * 5 * t_(d)))
    ph = np.cumsum(f) / SR
    pulses = np.exp(-((ph % 1) * 9)) * (0.6 + 0.4 * rng.random(n_(d)) ** 3)
    return band(pulses - pulses.mean(), 250, 2200) * np.sin(np.pi * np.linspace(0, 1, n_(d))) ** 0.5
def scale_creak():
    """La Balanza se mueve (se repite cada ~0,45 s): la cuerda cruje en la polea, la cadena tintinea, la madera da
    un golpecito"""
    d = 0.45
    parts = [rope_creak(d) * 0.9, at(knock(150, 0.08) * 0.5, 0.0)]
    for k in range(6):
        parts.append(at(clink(2300 + rng.uniform(-300, 500)) * rng.uniform(0.4, 0.8), 0.04 + k * 0.06 + rng.uniform(0, 0.03)))
    return mix(*parts)
def scale_launch():
    """Catapulta: el GOLPE de madera del platillo, la cadena que se sacude de golpe y la cuerda que da un latigazo"""
    parts = [knock(120, 0.14) * 1.0, at(knock(240, 0.06) * 0.5, 0.012)]
    for k in range(10):                                                      # (la cadena, un tirón)
        parts.append(at(clink(2000 + rng.uniform(-200, 900)) * (0.9 - k * 0.07), 0.02 + k * 0.022 + rng.uniform(0, 0.01)))
    whip = band(noise(0.18), 900, 5000) * np.linspace(0, 1, n_(0.18)) ** 2 * env(n_(0.18), 0.12, 0.05)
    twang = sweep(85, 160, 0.3, 'sq', 0.15) * env(n_(0.3), 0.002, 0.1) * 0.35   # (la cuerda tensa)
    return mix(*parts, at(whip * 0.5, 0.0), at(low(twang, 1200), 0.02))


# ── LA CAJA ──
def box_push():
    """Arrastrarla: un roce granulado (se repite mientras se empuja), 0,4 s"""
    d = 0.4
    g = band(noise(d), 120, 900)
    grit = (rng.random(n_(d)) < 0.004) * rng.uniform(-1, 1, n_(d)) * 3
    return (g + band(grit, 800, 3000)) * (0.6 + 0.4 * np.sin(2 * np.pi * 9 * t_(d)) ** 2)
def box_land():
    """Cae al suelo: golpe hueco"""
    body = sweep(140, 60, 0.18) * env(n_(0.18), 0.001, 0.06)
    knock = band(noise(0.06), 300, 1500) * env(n_(0.06), 0.001, 0.015) * 0.6
    return mix(body, knock)
def box_break():
    """Se rompe: crujido de astillas en ráfaga y trozos que caen"""
    crack = band(noise(0.08), 1200, 6000) * env(n_(0.08), 0.001, 0.02)
    crunch = band(noise(0.3), 200, 1800) * env(n_(0.3), 0.002, 0.08) * 0.8
    bits = [at(band(noise(0.04), 900, 3500) * env(n_(0.04), 0.001, 0.012) * 0.5, 0.12 + i * 0.07) for i in range(4)]
    return mix(crack, crunch, *bits)


# ── LA SEMILLA ──
def seed_pickup():
    """Cogerla: dos notas brillantes que suben"""
    a = sweep(784, 784, 0.07, 'sq', 0.25) * env(n_(0.07), 0.002, 0.05)
    b = sweep(1175, 1175, 0.12, 'sq', 0.25) * env(n_(0.12), 0.002, 0.08)
    return mix(a, at(b, 0.06))
def seed_plant():
    """Plantarla: golpe en la tierra y un susurro"""
    thud = sweep(120, 55, 0.12) * env(n_(0.12), 0.001, 0.05)
    rustle = band(noise(0.2), 2000, 6000) * env(n_(0.2), 0.01, 0.06) * 0.4
    return mix(thud, at(rustle, 0.04))
def seed_grow():
    """Crece: un arpegio que sube con un roce de hojas (≈1 s)"""
    notes = [262, 330, 392, 523, 659, 784]
    parts = [at(sweep(f, f, 0.12, 'sq', 0.25) * env(n_(0.12), 0.002, 0.07) * 0.6, i * 0.13) for i, f in enumerate(notes)]
    leaves = band(noise(0.9), 1800, 5000) * env(n_(0.9), 0.05, 0.4) * 0.25
    return mix(leaves, *parts)
def seed_wilt():
    """Se marchita: notas que bajan, blandas"""
    notes = [523, 440, 349, 262]
    return mix(*[at(sweep(f, f * 0.94, 0.16) * env(n_(0.16), 0.01, 0.1), i * 0.14) for i, f in enumerate(notes)])


# ── LA VENTISCA ──
def wind_warn():
    """El aviso: un silbido que sube y crece (1,0 s), con un aire grave debajo"""
    d = 1.0
    whistle = sweep(500, 1300, d) * np.linspace(0.05, 0.4, n_(d))
    air = band(noise(d), 200, 900) * np.linspace(0.1, 0.6, n_(d))
    return whistle + air
def wind_gust():
    """La racha (se repite mientras sopla, 1,2 s): aire fuerte con remolinos"""
    d = 1.2
    x = band(noise(d), 250, 2400) * (0.7 + 0.3 * np.sin(2 * np.pi * 3.1 * t_(d)))
    howl = sweep(340, 300, d) * 0.12 * (0.5 + 0.5 * np.sin(2 * np.pi * 0.9 * t_(d)))
    k = n_(0.08); x[:k] *= np.linspace(0, 1, k); x[-k:] *= np.linspace(1, 0, k)
    return x + howl


# ── EL GÉISER ──
def geyser_rumble():
    """El aviso: borboteo grave que crece (0,9 s)"""
    d = 0.9
    rum = low(noise(d), 160) * np.linspace(0.3, 1.0, n_(d)) * 3
    pops = [at(sweep(220 + 40 * i, 120, 0.05) * env(n_(0.05), 0.001, 0.02) * 0.5, 0.1 + i * 0.12) for i in range(6)]
    return mix(rum, *pops)
def geyser_burst():
    """La erupción de AGUA: golpe y chorro que sale (1,0 s)"""
    boom = sweep(110, 50, 0.15) * env(n_(0.15), 0.001, 0.06)
    jet = band(noise(1.0), 600, 6000) * env(n_(1.0), 0.01, 0.45)
    return mix(boom, jet * 0.8)
def steam_hiss():
    """VAPOR / humo (fortaleza, cueva, volcán): siseo agudo (1,0 s)"""
    x = band(noise(1.0), 3000, 9000) * env(n_(1.0), 0.02, 0.5)
    return x + low(noise(1.0), 300) * env(n_(1.0), 0.01, 0.2) * 0.6
def ice_freeze():
    """Nieve: el chorro se CONGELA — crujidos que suben"""
    cr = [at(band(noise(0.03), 2500, 8000) * env(n_(0.03), 0.001, 0.008), i * 0.05) for i in range(8)]
    ring = sweep(1500, 1900, 0.4) * env(n_(0.4), 0.005, 0.18) * 0.3
    return mix(ring, *cr)


# ── LAS CORRIENTES DE BURBUJAS (2026-12-07) ──
def bubbles_up():
    """Arriba: 4 blups que SUBEN de tono, agua suave detrás (0,5 s)"""
    pops = [at(sweep(380 + 90 * i, 900 + 140 * i, 0.06) * env(n_(0.06), 0.002, 0.03) * 0.5, 0.03 + i * 0.11) for i in range(4)]
    return mix(low(noise(0.5), 500) * env(n_(0.5), 0.05, 0.25) * 0.5, *pops)
def bubbles_down():
    """Abajo: blups graves que BAJAN de tono y un remolino sordo (0,5 s)"""
    pops = [at(sweep(520 - 60 * i, 180, 0.08) * env(n_(0.08), 0.002, 0.04) * 0.5, 0.02 + i * 0.12) for i in range(4)]
    swirl = low(noise(0.5), 220) * (0.6 + 0.4 * np.sin(2 * np.pi * 6 * t_(0.5))) * env(n_(0.5), 0.05, 0.3)
    return mix(swirl, *pops)

# ── EL BOTÓN TEMPORIZADOR (2026-12-07) ──
def timer_press():
    """Pulsado: clac grave + tres notas que suben (0,45 s)"""
    clack = band(noise(0.04), 300, 2500) * env(n_(0.04), 0.001, 0.012)
    notes = [at(sweep(f, f, 0.08, 'sq', 0.25) * env(n_(0.08), 0.002, 0.05) * 0.35, 0.04 + i * 0.09) for i, f in enumerate((523, 659, 784))]
    return mix(clack, *notes)

# ── LAS ZONAS DE GRAVEDAD (2026-12-08) ──
def gravity_in():
    """Entrar: un «uuuíp» que sube ondulando, con aire (0,45 s)"""
    d = 0.45
    tone = sweep(260, 720, d) * (0.8 + 0.2 * np.sin(2 * np.pi * 9 * t_(d))) * env(n_(d), 0.03, 0.22) * 0.5
    air = band(noise(d), 600, 3000) * env(n_(d), 0.08, 0.15) * 0.25
    return mix(tone, air)
def gravity_out():
    """Salir: lo mismo al revés, bajando (0,4 s)"""
    d = 0.4
    tone = sweep(720, 240, d) * (0.8 + 0.2 * np.sin(2 * np.pi * 9 * t_(d))) * env(n_(d), 0.01, 0.2) * 0.5
    air = band(noise(d), 500, 2500) * env(n_(d), 0.01, 0.12) * 0.25
    return mix(tone, air)
def _looped(x, fade=0.5):
    """Bucle sin costura: el final se funde con el principio"""
    k = n_(fade)
    head, body, tail = x[:k], x[k:-k], x[-k:]
    w = np.linspace(0, 1, k)
    return np.concatenate([tail * (1 - w) + head * w, body])
def gravity_low_amb():
    """Ambiente de la baja: colchón aéreo de dos senos que respiran + aire suave (bucle de 4 s)"""
    d = 4.5
    t = t_(d)
    pad = (np.sin(2 * np.pi * 220 * t) + 0.6 * np.sin(2 * np.pi * 331 * t) + 0.3 * np.sin(2 * np.pi * 440.5 * t))
    pad *= 0.55 + 0.45 * np.sin(2 * np.pi * 0.5 * t)
    air = band(noise(d), 800, 2400) * (0.5 + 0.5 * np.sin(2 * np.pi * 0.25 * t + 1)) * 0.35
    return _looped(pad * 0.4 + air)
def gravity_high_amb():
    """Ambiente de la alta: zumbido grave y pesado que late despacio (bucle de 4 s)"""
    d = 4.5
    t = t_(d)
    drone = np.sin(2 * np.pi * 55 * t) + 0.7 * np.sin(2 * np.pi * 82.5 * t) + 0.25 * np.sign(np.sin(2 * np.pi * 110 * t))
    drone = low(drone, 400) * (0.6 + 0.4 * np.abs(np.sin(2 * np.pi * 0.75 * t)))
    rumble = low(noise(d), 160) * 0.5
    return _looped(drone * 0.5 + rumble)

# ── EL BLOQUE TRUENO (2026-12-08) ──
def thunder_blast():
    """Revienta: chasquido eléctrico seco + trueno grave que retumba (0,9 s)"""
    d = 0.9
    crack = band(noise(0.06), 1500, 7000) * env(n_(0.06), 0.0005, 0.02)
    zap = sweep(1800, 300, 0.18, 'sq', 0.3) * env(n_(0.18), 0.001, 0.07) * 0.5
    boom = low(noise(d), 180) * env(n_(d), 0.01, 0.35) * 1.4
    roll = low(noise(d), 90) * (0.6 + 0.4 * np.sin(2 * np.pi * 7 * t_(d))) * env(n_(d), 0.08, 0.4)
    return mix(crack, zap, at(boom, 0.02), at(roll, 0.06))
def thunder_crackle():
    """Llevándolo: chisporroteo corto (0,25 s)"""
    d = 0.25
    sp = band(noise(d), 2500, 8000) * (rng.uniform(0, 1, n_(d)) > 0.93) * env(n_(d), 0.002, 0.12)
    buzz = sweep(220, 220, d, 'sq', 0.2) * env(n_(d), 0.01, 0.06) * 0.25
    return mix(sp, buzz)


SOUNDS = {
    'thunder_blast': thunder_blast, 'thunder_crackle': thunder_crackle,
    'gravity_in': gravity_in, 'gravity_out': gravity_out, 'gravity_low_amb': gravity_low_amb, 'gravity_high_amb': gravity_high_amb,
    'timer_press': timer_press,
    'bubbles_up': bubbles_up, 'bubbles_down': bubbles_down,
    'wind_warn': wind_warn, 'wind_gust': wind_gust,
    'geyser_rumble': geyser_rumble, 'geyser_burst': geyser_burst, 'steam_hiss': steam_hiss, 'ice_freeze': ice_freeze,
    'gust_inhale': gust_inhale, 'gust_blow': gust_blow, 'gust_pop': gust_pop,
    'scale_creak': scale_creak, 'scale_launch': scale_launch,
    'box_push': box_push, 'box_land': box_land, 'box_break': box_break,
    'seed_pickup': seed_pickup, 'seed_plant': seed_plant, 'seed_grow': seed_grow, 'seed_wilt': seed_wilt,
}

if __name__ == '__main__':
    # --only a,b: solo esos (los demás no se tocan). Cada sonido con SU azar (semilla por nombre): cambiar uno ya no
    # cambia el ruido de los que van detrás
    import zlib
    dst = OUT if '--apply' in sys.argv else PRUEBAS
    only = None
    if '--only' in sys.argv: only = set(sys.argv[sys.argv.index('--only') + 1].split(','))
    for name, fn in SOUNDS.items():
        if only and name not in only: continue
        rng = np.random.default_rng(zlib.crc32(name.encode()))
        save(os.path.join(dst, name + '.wav'), fn())
    print('  en ' + dst)
