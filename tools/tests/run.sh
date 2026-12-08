#!/usr/bin/env bash
# tools/tests/run.sh — lanza un arnés de tools/tests con todo lo que necesita.
# Desde la raíz del repo:
#
#   tools/tests/run.sh <arnés> [VAR=valor ...] [-- args del arnés]
#   tools/tests/run.sh all                       # la batería (tools/tests/battery.txt, en paralelo: battery.py)
#   tools/tests/run.sh batch "mechanics" "flyers SEED=3"   # solo esas, igual de repartidas y con barra
#   tools/tests/run.sh watch                     # la barra de progreso de la batería en marcha
#
# - Los arneses online (online_smoke, online_boss) arrancan un servidor LOCAL
#   NUEVO para cada ejecución (uno reutilizado arrastra conexiones viejas),
#   esperan a que escuche y lo paran al acabar. Nunca el servidor real.
# - LEVEL= / PLAY=tools/levelgen/arenas/x.json (una arena de prueba, fuera de
#   assets/levels): se copia temporalmente a assets/levels/zz_tmp_*.json (el
#   servidor ignora los que empiezan por _) y se borra al acabar.
# - Borra server/published si no existía antes (lo crea el servidor local).
#
# Ejemplos:
#   tools/tests/run.sh crawler_drop SUMMON=1
#   tools/tests/run.sh online_boss LEVEL=tools/levelgen/arenas/jefe_cangrejo.json NOSHOTS=1
#   tools/tests/run.sh online_smoke LEVEL=assets/levels/isla_flotante.json MODE=koth
#   tools/tests/run.sh level_solve -- assets/levels/carrera01.json
set -u
cd "$(dirname "$0")/../.." || exit 1
# (el juego no se pausa al perder el foco de la ventana: game.lua love.focus)
export FM_TEST=1
# SIN VENTANAS a la vista (FM_TEST_SHOW=1 para verlas), igual en macOS y Linux:
#  - Linux con gamescope: cada arnés en una pantalla SIN SALIDA de gamescope (`--backend headless`) dibujando con la
#    TARJETA GRÁFICA (2026-11-12, el usuario: con xvfb la batería ponía la CPU a 100 °C — xvfb no tiene GPU y Mesa dibuja
#    con llvmpipe en la CPU, con todos los núcleos por arnés —). gamescope le da al juego su propio DISPLAY y le quita
#    WAYLAND_DISPLAY: nada sale en el escritorio. FM_TEST_XVFB=1 = xvfb como antes.
#  - Linux con xvfb-run (sin gamescope): pantalla VIRTUAL (invisible; las capturas salen exactas), dibujo en la CPU con
#    LP_NUM_THREADS hilos por arnés (2: con 8 arneses a la vez, 16 hilos; antes cada uno usaba todos los núcleos y se
#    pisaban); también en una sesión Wayland (se le quita WAYLAND_DISPLAY y se fuerza SDL a X11: si no, la ventana salía
#    en el escritorio).
#  - macOS (y Linux sin ninguno): ventanas FUERA DE LA PANTALLA (src/core/TestWindow.lua: dibujan y capturan igual);
#    en macOS además no roban el foco ni salen en el Dock (SDL_MAC_BACKGROUND_APP).
XVFB=0
GPU=0
export LP_NUM_THREADS=${LP_NUM_THREADS:-2}
if [ -z "${FM_TEST_SHOW:-}" ]; then
    if [ "$(uname)" = Darwin ]; then
        export FM_TEST_HIDE=1 SDL_MAC_BACKGROUND_APP=1
    elif [ -z "${FM_TEST_XVFB:-}" ] && command -v gamescope >/dev/null; then
        GPU=1
    elif command -v xvfb-run >/dev/null; then
        XVFB=1
    else
        export FM_TEST_HIDE=1
    fi
fi
# (la pantalla del arnés: gamescope sin salida con la GPU, o una pantalla virtual de xvfb; -a busca una libre y el número
# de partida al azar evita que dos arneses en paralelo choquen)
screen_runner() {
    if [ $GPU = 1 ]; then
        runner=(timeout "${TEST_TIMEOUT:-900}" gamescope --backend headless -W 1920 -H 1080 -- env -u WAYLAND_DISPLAY SDL_VIDEODRIVER=x11 love)
    else
        runner=(timeout "${TEST_TIMEOUT:-900}" env -u WAYLAND_DISPLAY SDL_VIDEODRIVER=x11 xvfb-run -a -n $((100 + RANDOM % 800)) -s "-screen 0 1920x1080x24" love)
    fi
}
# PUESTO de la batería en paralelo (tools/tests/battery.py pone FM_TEST_SLOT): cada puesto con su puerto, su carpeta de
# guardado (src/core/TestWindow.lua), su carpeta de actualizaciones publicadas y su registro del servidor; así los
# arneses ONLINE también van a la vez. Sin puesto (a mano), todo como siempre: puerto 22122.
SLOT=${FM_TEST_SLOT:-}
if [ -n "$SLOT" ]; then
    export FM_PORT=${FM_PORT:-$((22200 + SLOT))}
    export FM_PUBLISH_DIR=${FM_PUBLISH_DIR:-${TMPDIR:-/tmp}/fm_tests_pub_w$SLOT}
fi
PORT=${FM_PORT:-22122}
SRVLOG=/tmp/fm_test_server${SLOT:+_w$SLOT}.log
# ¿Escucha el servidor local? (ss en Linux; lsof en macOS, donde no hay ss y se esperaban 10 s enteros)
port_up() {
    if command -v ss >/dev/null; then ss -lun 2>/dev/null | grep -q ":$PORT "
    else lsof -nP -iUDP:"$PORT" >/dev/null 2>&1; fi
}
# Para el servidor que ocupe NUESTRO puerto (solo ese: los de los otros puestos siguen)
kill_port() {
    local pids
    if command -v lsof >/dev/null; then pids=$(lsof -t -nP -iUDP:"$PORT" 2>/dev/null)
    else pids=$(ss -lunp 2>/dev/null | grep ":$PORT " | grep -o 'pid=[0-9]*' | cut -d= -f2); fi
    [ -n "$pids" ] && kill ${1:-} $pids 2>/dev/null
}
ROOT=$(pwd)

run_one() {
    local name=$1; shift
    local envs=() args=() tmp="" server_pid="" had_pub=1 rc out
    out=$(mktemp "${TMPDIR:-/tmp}/fm_test_out.XXXXXX")
    while [ $# -gt 0 ]; do
        case "$1" in
            --) shift; args=("$@"); break ;;
            *=*) envs+=("$1") ;;
            *) args+=("$1") ;;
        esac
        shift
    done
    [ -d "tools/tests/$name" ] || { echo "No existe el arnés tools/tests/$name"; return 2; }
    # UNO A LA VEZ por arnés: dos copias del mismo arnés comparten su carpeta de guardado y una borra la partida de la
    # otra a medias (el usuario, 2026-10-30: una que se fue al fondo y otra lanzada a mano se pisaron y el arnés
    # "falló" sin culpa). La segunda ESPERA, y lo dice, a que acabe la primera.
    local lockfd
    command -v flock >/dev/null || flock() { :; }    # (macOS no lo trae: sin esta espera)
    exec {lockfd}>"${TMPDIR:-/tmp}/fm_test_lock.$name${SLOT:+_w$SLOT}"
    if ! flock -n "$lockfd"; then echo "   (ya hay otro $name en marcha: espero a que acabe)"; flock "$lockfd"; fi
    # Arena de prueba fuera de assets/levels → copia temporal
    local i
    for i in "${!envs[@]}"; do
        local v=${envs[$i]}
        if [[ ( $v == LEVEL=* || $v == PLAY=* || $v == META=* ) && $v != *=assets/levels/* ]]; then
            local key=${v%%=*} src=${v#*=}
            tmp="assets/levels/zz_tmp_${SLOT:+w${SLOT}_}$(basename "$src")"
            cp "$src" "$tmp" || return 2
            envs[$i]="$key=$tmp"
        fi
    done
    if [[ $name == online_* ]]; then
        # (solo los online crean server/published: los demás, que pueden ir en paralelo, no lo tocan)
        [ -d server/published ] || had_pub=0
        # (el de la prueba anterior tiene que haber SOLTADO el puerto: si no, el nuevo no arranca y la prueba habla con
        # el viejo, que se está cerrando — con lsof en macOS se veía el puerto "listo" al momento)
        kill_port
        for _ in $(seq 1 20); do port_up || break; sleep 0.25; done
        port_up && { kill_port -9; sleep 0.5; }
        export FM_SERVER=localhost      # (los arneses online nunca hablan con el servidor real)
        # (FM_TEST_*: también para el servidor; solo este arnés)
        local srv_env=()
        for i in "${!envs[@]}"; do [[ ${envs[$i]} == FM_TEST_* || ${envs[$i]} == FM_PERF=* ]] && srv_env+=("${envs[$i]}"); done   # (FM_PERF: el rendimiento del servidor, docs/testing/performance.md)
        env ${srv_env[@]+"${srv_env[@]}"} love server --headless > "$SRVLOG" 2>&1 &
        server_pid=$!
        for _ in $(seq 1 80); do port_up && break; sleep 0.1; done
    fi
    # (un error de LÖVE deja la pantalla de error abierta: límite de tiempo)
    local runner=(timeout "${TEST_TIMEOUT:-900}" love)
    # (pantalla virtual: -a busca una libre; el número de partida al azar evita que dos arneses en paralelo choquen)
    if [ $GPU = 1 ] || [ $XVFB = 1 ] || { [ "$name" = level_solve ] && command -v xvfb-run >/dev/null; }; then
        # (en una sesión WAYLAND el SDL de LÖVE prefiere Wayland y abría la ventana en el escritorio de verdad aunque
        # corriera dentro de xvfb — el usuario, 2026-10-28 —: sin WAYLAND_DISPLAY y con el vídeo forzado a X11, la
        # ventana va a la pantalla del arnés)
        screen_runner
    fi
    env "${envs[@]}" "${runner[@]}" "tools/tests/$name" "${args[@]}" 2>&1 \
        | grep -v "^\[warning\] Tried to activate trigger\|^\[gamescope\]\|^No CAP_SYS_NICE\|^Performance will be affected\|^(EE) failed to read Wayland events\|^The XKEYBOARD keymap compiler\|^Errors from xkbcomp\|^> " | tee "$out"
    rc=${PIPESTATUS[0]}
    # (muchos arneses a la vez: a veces la pantalla del arnés no está lista y SDL no arranca — "x11 not available" —;
    # eso no es un fallo del arnés: se repite UNA vez, en otra pantalla)
    if grep -q "Could not initialize SDL video subsystem" "$out"; then
        echo "   (la pantalla del arnés no arrancó: se repite una vez)"
        [ ${#runner[@]} -gt 3 ] && screen_runner
        sleep 1
        env "${envs[@]}" "${runner[@]}" "tools/tests/$name" "${args[@]}" 2>&1 \
            | grep -v "^\[warning\] Tried to activate trigger\|^\[gamescope\]\|^No CAP_SYS_NICE\|^Performance will be affected\|^(EE) failed to read Wayland events\|^The XKEYBOARD keymap compiler\|^Errors from xkbcomp\|^> " | tee "$out"
        rc=${PIPESTATUS[0]}
    fi
    grep -q "^Error: \|stack traceback" "$out" && { echo "!! error de Lua en el arnés"; rc=1; }
    rm -f "$out"
    [ "$rc" = 124 ] && echo "!! tiempo agotado (TEST_TIMEOUT=${TEST_TIMEOUT:-900} s)"
    if [ -n "$server_pid" ]; then
        kill "$server_pid" 2>/dev/null; kill_port
        for _ in $(seq 1 40); do kill -0 "$server_pid" 2>/dev/null || break; sleep 0.1; done
        kill -9 "$server_pid" 2>/dev/null
        if grep -qi "error\|traceback" "$SRVLOG"; then
            echo "!! errores en el servidor ($SRVLOG):"; grep -i -A5 "error\|traceback" "$SRVLOG" | head -20
            rc=1
        fi
    fi
    [ -n "$tmp" ] && rm -f "$tmp"
    [ $had_pub = 0 ] && rm -rf server/published
    flock -u "$lockfd"; exec {lockfd}>&-
    return $rc
}

# Batería, lotes y la barra de progreso: tools/tests/battery.py (lista en tools/tests/battery.txt). En paralelo, las más
# largas primero, cada puesto con su puerto y sus carpetas (FM_TEST_SLOT, arriba); FM_JOBS a la vez.
case "${1:-}" in
    all)   exec python3 tools/tests/battery.py ;;
    batch) shift; exec python3 tools/tests/battery.py --batch "$@" ;;
    watch) exec python3 tools/tests/battery.py --watch ;;
esac
[ $# -ge 1 ] || { sed -n '2,20p' "$0"; exit 2; }
run_one "$@"
