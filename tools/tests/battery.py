#!/usr/bin/env python3
# tools/tests/battery.py — la BATERÍA de pruebas en paralelo, con barra de progreso.
#
#   tools/tests/run.sh all                    la batería entera (tools/tests/battery.txt)
#   tools/tests/run.sh batch "mechanics" "flyers SEED=3" ...   solo esas pruebas, igual de repartidas
#   tools/tests/run.sh watch                  la barra de progreso de la que esté en marcha (en una terminal)
#
# Cómo va más rápido que la de antes (12 min → ~4):
#  - PUESTOS (FM_JOBS a la vez): cada uno con su FM_TEST_SLOT → su puerto, su carpeta de guardado, su carpeta de
#    actualizaciones y su registro del servidor (run.sh). Así los arneses ONLINE, que antes iban todos uno detrás de
#    otro (~11 min seguidos: un solo puerto), van a la vez como los demás.
#  - Las más LARGAS primero: los tiempos de la última vez (~/.cache/flappymonster/test_times.json) deciden el orden; la
#    batería acaba cuando acaba la más larga, no por una larga que empezó la última.
#  - Las variantes de un mismo arnés que NO es online no van a la vez (pueden tocar los mismos archivos del repo).
#  - `solo: ` en battery.txt (las que miden tiempos): al final, sin nada más a la vez.
#
# Progreso: un archivo de estado (${TMPDIR}/fm_tests_status.json) que lee `run.sh watch`. Si la batería no corre en una
# terminal (la lanza Claude), abre sola una ventana con la barra (macOS: Terminal; Linux: la terminal que haya);
# FM_WATCH=0 = sin ventana. En la salida normal, una línea por prueba acabada: [n/N %] OK/FALLA prueba (s) · queda ~.
import json, os, platform, re, shlex, shutil, subprocess, sys, tempfile, threading, time

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
TMP = os.environ.get('TMPDIR', '/tmp')
STATUS = os.path.join(TMP, 'fm_tests_status.json')
CACHE = os.path.join(os.path.expanduser('~'), '.cache', 'flappymonster', 'test_times.json')
DEFAULT_EST = 30.0
NOISE = re.compile(r'^\s*$|^\[warning\]|^\(la pantalla|^\s*\(ya hay otro')


def harness(test):
    return test.split()[0]


def realtime_list():
    try:
        return {l.strip() for l in open(os.path.join(ROOT, 'tools/tests/realtime.txt'), encoding='utf-8')
                if l.strip() and not l.startswith('#')}
    except Exception:
        return set()


REALTIME = realtime_list()


def fast_ok(test, alone):
    # (modo rápido: todo menos lo online, lo que mide tiempos y lo de realtime.txt; FM_TEST_FAST=0 lo apaga)
    if os.environ.get('FM_TEST_FAST') == '0' or alone:
        return False
    h = harness(test)
    return not (h.startswith('online_') or h == 'update_boot' or h in REALTIME)


def parallel_ok(test):
    # (online: cada puesto con su puerto y sus carpetas; nada que compartir)
    h = harness(test)
    return h.startswith('online_') or h == 'update_boot'


def load_list(path):
    tests, alone = [], []
    for line in open(path, encoding='utf-8'):
        line = line.strip()
        if not line or line.startswith('#'):
            continue
        if line.startswith('solo:'):
            alone.append(line[5:].strip())
        else:
            tests.append(line)
    return tests, alone


def load_times():
    try:
        return json.load(open(CACHE))
    except Exception:
        return {}


def save_times(times):
    try:
        os.makedirs(os.path.dirname(CACHE), exist_ok=True)
        json.dump(times, open(CACHE, 'w'), indent=0, sort_keys=True)
    except Exception:
        pass


def fmt_s(s):
    s = int(max(0, s))
    return f'{s // 60}m{s % 60:02d}s' if s >= 60 else f'{s}s'


class Battery:
    def __init__(self, tests, alone, jobs):
        self.times = load_times()
        self.tests, self.alone, self.jobs = tests, alone, jobs
        self.total = len(tests) + len(alone)
        self.logs = tempfile.mkdtemp(prefix='fm_tests.', dir=TMP)
        self.lock = threading.Lock()
        self.pending = sorted(tests, key=lambda t: -self.est(t))
        self.busy = set()               # arneses en marcha (los que no pueden ir a la vez)
        self.running = {}               # slot → info
        self.finished = []              # {test, secs, ok, log}
        self.t0 = time.time()
        self.state = 'running'
        self.idx = {t: i for i, t in enumerate(tests + alone)}

    def est(self, t):
        return float(self.times.get(t, DEFAULT_EST))

    # ── estado ────────────────────────────────────────────────────────────────
    def eta(self):
        now = time.time()
        left = sum(self.est(t) for t in self.pending) + sum(self.est(t) for t in self.alone_left())
        run_left = [max(1.0, r['est'] - (now - r['start'])) for r in self.running.values()]
        par = (left + sum(run_left)) / max(1, self.jobs)
        longest = max([self.est(t) for t in self.pending] + run_left + [0])
        return max(par, longest) + sum(self.est(t) for t in self.alone_left())

    def alone_left(self):
        done = {f['test'] for f in self.finished}
        return [t for t in self.alone if t not in done and not any(r['test'] == t for r in self.running.values())]

    def write_status(self):
        with self.lock:
            st = {
                'pid': os.getpid(), 'state': self.state, 'started': self.t0, 'now': time.time(),
                'jobs': self.jobs, 'total': self.total, 'done': len(self.finished),
                'failed': [f['test'] for f in self.finished if not f['ok']],
                'eta': self.eta() if self.state == 'running' else 0, 'logs': self.logs,
                'running': [dict(r, slot=s) for s, r in sorted(self.running.items())],
                'finished': self.finished[-12:],
            }
        tmp = STATUS + '.tmp'
        with open(tmp, 'w') as f:
            json.dump(st, f)
        os.replace(tmp, STATUS)

    # ── una prueba ────────────────────────────────────────────────────────────
    def run_test(self, test, slot):
        log = os.path.join(self.logs, f'{self.idx[test]:03d}_{re.sub(r"[^A-Za-z0-9_.=-]+", "_", test)[:80]}.log')
        info = {'test': test, 'start': time.time(), 'est': self.est(test), 'last': ''}
        with self.lock:
            self.running[slot] = info
        env = dict(os.environ, FM_TEST_SLOT=str(slot), FM_BATTERY='1',
                   FM_TEST_FAST='1' if fast_ok(test, test in self.alone) else '0')
        env.pop('FM_PORT', None); env.pop('FM_PUBLISH_DIR', None)
        p = subprocess.Popen(['bash', os.path.join(ROOT, 'tools/tests/run.sh')] + shlex.split(test), cwd=ROOT, env=env,
                             stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, errors='replace', bufsize=1)
        with open(log, 'w') as f:
            for line in p.stdout:
                f.write(line)
                ln = line.rstrip()
                if not NOISE.match(ln):
                    info['last'] = ln[:160]
        rc = p.wait()
        secs = time.time() - info['start']
        ok = rc == 0
        with self.lock:
            del self.running[slot]
            self.finished.append({'test': test, 'secs': round(secs, 1), 'ok': ok, 'log': log})
            if ok:      # (solo los tiempos buenos: uno que falla pronto no debe pasar por corto)
                old = self.times.get(test)
                self.times[test] = round(secs if old is None else 0.5 * old + 0.5 * secs, 1)
            n = len(self.finished)
        pct = 100 * n // self.total
        print(f'[{n:>3}/{self.total} {pct:>3}%] {"OK   " if ok else "FALLA"} {test}  ({secs:.0f} s) · queda ~{fmt_s(self.eta())}',
              flush=True)

    def worker(self, slot):
        while True:
            with self.lock:
                pick = None
                for t in self.pending:
                    if parallel_ok(t) or harness(t) not in self.busy:
                        pick = t
                        break
                if pick is None and not self.pending:
                    return
                if pick is not None:
                    self.pending.remove(pick)
                    if not parallel_ok(pick):
                        self.busy.add(harness(pick))
            if pick is None:
                time.sleep(0.2)
                continue
            try:
                self.run_test(pick, slot)
            finally:
                with self.lock:
                    self.busy.discard(harness(pick))

    def run(self):
        stop = threading.Event()

        def status_loop():
            while not stop.is_set():
                try:
                    self.write_status()
                except Exception:
                    pass
                stop.wait(0.5)

        st = threading.Thread(target=status_loop, daemon=True)
        st.start()
        print(f'════ {self.total} pruebas, {self.jobs} a la vez · ~{fmt_s(self.eta())} · progreso: tools/tests/run.sh watch',
              flush=True)
        ws = [threading.Thread(target=self.worker, args=(k + 1,)) for k in range(min(self.jobs, max(1, len(self.tests))))]
        for w in ws:
            w.start()
        for w in ws:
            w.join()
        for t in self.alone:            # (las que miden tiempos: solas)
            self.run_test(t, 1)
        self.state = 'done'
        stop.set()
        self.write_status()
        save_times(self.times)
        return self.report()

    def report(self):
        fails = [f for f in self.finished if not f['ok']]
        for f in fails:
            print(f'════ {f["test"]}   ({f["secs"]:.0f} s)')
            try:
                lines = [l.rstrip('\n') for l in open(f['log'], errors='replace')]
            except Exception:
                lines = []
            for l in lines[-15:]:
                print(l)
            print(f'!! FALLA: {f["test"]}   (registro: {f["log"]})')
        slow = sorted(self.finished, key=lambda f: -f['secs'])[:5]
        print('════ las más largas: ' + ' · '.join(f'{f["test"].split()[0]} {f["secs"]:.0f} s' for f in slow))
        print(f'════ {time.time() - self.t0:.0f} s en total, {self.jobs} a la vez (registros completos: {self.logs})')
        if fails:
            print(f'════ HAY FALLOS ({len(fails)}): ' + ', '.join(f['test'] for f in fails))
            return 1
        print('════ TODO OK')
        return 0


# ── la ventana con la barra ──────────────────────────────────────────────────
def open_watch_window():
    if os.environ.get('FM_WATCH', '1') == '0' or sys.stdout.isatty():
        return
    cmd = f'cd {shlex.quote(ROOT)} && tools/tests/run.sh watch'
    try:
        if platform.system() == 'Darwin':
            subprocess.Popen(['osascript', '-e', f'tell application "Terminal" to do script {json.dumps(cmd)}'],
                             stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        elif os.environ.get('DISPLAY') or os.environ.get('WAYLAND_DISPLAY'):
            for term, pre in (('gnome-terminal', ['--']), ('konsole', ['-e']), ('kitty', []), ('alacritty', ['-e']),
                              ('x-terminal-emulator', ['-e']), ('xterm', ['-e'])):
                if shutil.which(term):
                    subprocess.Popen([term] + pre + ['bash', '-c', cmd], stdout=subprocess.DEVNULL,
                                     stderr=subprocess.DEVNULL, start_new_session=True)
                    break
    except Exception:
        pass


def bar(frac, width):
    frac = max(0.0, min(1.0, frac))
    full = int(frac * width)
    return '█' * full + '░' * (width - full)


def watch():
    G, R, Y, D, B, X = '\033[32m', '\033[31m', '\033[33m', '\033[2m', '\033[1m', '\033[0m'
    sys.stdout.write('\033[?25l')
    seen_pid = None
    try:
        while True:
            try:
                st = json.load(open(STATUS))
            except Exception:
                st = None
            cols = shutil.get_terminal_size((100, 30)).columns
            out = ['\033[H\033[2J']
            if not st:
                out.append('Esperando a una batería (tools/tests/run.sh all)…')
            else:
                seen_pid = seen_pid or st['pid']
                now = time.time() if st['state'] == 'running' else st['now']
                done, total = st['done'], st['total']
                nf = len(st['failed'])
                w = max(10, cols - 30)
                col = R if nf else G
                out.append(f'{B}FlappyMonster · pruebas{X}   {st["jobs"]} a la vez   transcurrido {fmt_s(now - st["started"])}'
                           + (f'   queda ~{fmt_s(st["eta"])}' if st['state'] == 'running' else '   TERMINADA'))
                out.append('')
                out.append(f'{col}{bar(done / max(1, total), w)}{X} {B}{done}/{total}  {100 * done // max(1, total)}%{X}')
                out.append(f'{G}✓ {done - nf} bien{X}   ' + (f'{R}✗ {nf} fallan{X}' if nf else f'{D}✗ 0 fallan{X}'))
                out.append('')
                if st['running']:
                    out.append(f'{B}En marcha:{X}')
                    for r in st['running']:
                        el = now - r['start']
                        fr = el / max(1.0, r['est'])
                        over = f'{Y}+{fmt_s(el - r["est"])}{X}' if fr > 1 else f'{fmt_s(el)}/{fmt_s(r["est"])}'
                        out.append(f' {r["slot"]:>2} {bar(fr, 12)} {over:>11}  {B}{r["test"][:cols - 32]}{X}')
                        if r.get('last'):
                            out.append(f'    {D}{r["last"][:cols - 6]}{X}')
                    out.append('')
                if st['failed']:
                    out.append(f'{R}{B}Fallan:{X}')
                    for t in st['failed']:
                        out.append(f'  {R}✗ {t[:cols - 6]}{X}')
                    out.append('')
                out.append(f'{B}Últimas:{X}')
                for f in reversed(st['finished'][-8:]):
                    mark = f'{G}✓{X}' if f['ok'] else f'{R}✗{X}'
                    out.append(f'  {mark} {f["secs"]:>5.0f} s  {f["test"][:cols - 16]}')
                if st['state'] == 'done':
                    out.append('')
                    out.append((f'{R}{B}HAY FALLOS{X}' if nf else f'{G}{B}TODO OK{X}') + f'   registros: {st["logs"]}')
            sys.stdout.write('\n'.join(out) + '\n')
            sys.stdout.flush()
            if st and st['state'] == 'done' and seen_pid:
                break
            time.sleep(0.5)
    except KeyboardInterrupt:
        pass
    finally:
        sys.stdout.write('\033[?25h')
    try:
        input('\n(Enter para cerrar)')
    except (EOFError, KeyboardInterrupt):
        pass


def main():
    args = sys.argv[1:]
    if args and args[0] == '--watch':
        return watch()
    cpus = os.cpu_count() or 2
    # (macOS dibuja con la GPU: la mitad de los núcleos; Linux sin GPU dibuja en la CPU — xvfb —: la cuarta parte, el
    # usuario 2026-11-12, la máquina ardía)
    default = cpus // 2 if platform.system() == 'Darwin' else cpus // 4
    jobs = max(1, int(os.environ.get('FM_JOBS') or default))
    if args and args[0] == '--batch':
        tests, alone = args[1:], []
    else:
        tests, alone = load_list(os.path.join(ROOT, 'tools/tests/battery.txt'))
    if not tests and not alone:
        print('Nada que probar')
        return 2
    b = Battery(tests, alone, jobs)
    try:
        b.write_status()
    except Exception:
        pass
    open_watch_window()
    return b.run()


if __name__ == '__main__':
    sys.exit(main() or 0)
