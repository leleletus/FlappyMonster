-- src/core/TestWindow.lua
-- Las VENTANAS de las pruebas (tools/tests): con FM_TEST_HIDE=1 (lo pone tools/tests/run.sh; FM_TEST_SHOW=1 para
-- verlas) se abren SIN BORDE y FUERA DE LA PANTALLA: siguen dibujando y las capturas (captureScreenshot, canvas) salen
-- igual, pero ya no aparecen ventanas parpadeando encima de lo que hace el usuario (en macOS, además, run.sh pone
-- SDL_MAC_BACKGROUND_APP=1: no roban el foco ni salen en el Dock). Fuera de las pruebas no hace nada.
-- Cada tools/tests/<arnés>/conf.lua termina con `require('src/core/TestWindow').conf(t)`. Con FM_TEST, además, un error
-- de Lua termina la prueba al momento (ver TW.conf).
local TW = {}

local OFF = -30000

local function hide(flags)
    flags = flags or {}
    flags.borderless, flags.x, flags.y = true, OFF, OFF
    return flags
end

function TW.conf(t)
    -- (la batería en paralelo — tools/tests/battery.py — da a cada puesto FM_TEST_SLOT: su propia carpeta de guardado,
    -- y así dos variantes del mismo arnés pueden ir a la vez sin pisarse la partida)
    local slot = os.getenv('FM_TEST_SLOT')
    if slot and slot ~= '' and t.identity then t.identity = t.identity .. '_w' .. slot end
    if os.getenv('FM_TEST_FAST') == '1' then
        if t.window then t.window.vsync = 0 end
        love.run = TW.fastRun
    end
    -- Un ERROR de Lua en una prueba (run.sh pone FM_TEST): se imprime y la prueba SALE (código 1) en vez de quedarse en
    -- la pantalla de error hasta el límite de tiempo (15 min perdidos por arnés roto). run.sh lo detecta por el texto.
    if os.getenv('FM_TEST') then
        love.errorhandler = function(msg)
            print('Error: ' .. tostring(msg))
            print(debug.traceback('', 2))
            io.stdout:flush()
            return function() return 1 end
        end
    end
    if not os.getenv('FM_TEST_HIDE') or os.getenv('FM_TEST_SHOW') then return end
    if t.window then hide(t.window) end
    -- (lo que el arnés o el juego cambie DESPUÉS con setMode / updateMode — p. ej. una captura a 1280x720 — también
    -- fuera de la pantalla: se envuelven en cuanto se carga love.window)
    local mt = getmetatable(love) or {}
    local prev = mt.__newindex
    mt.__newindex = function(tbl, k, v)
        if k == 'window' and type(v) == 'table' and not v._fmHidden then
            v._fmHidden = true
            local setMode, updateMode, setPosition = v.setMode, v.updateMode, v.setPosition
            v.setMode = function(w, h, flags) return setMode(w, h, hide(flags)) end
            if updateMode then v.updateMode = function(w, h, flags) return updateMode(w, h, hide(flags)) end end
            if setPosition then v.setPosition = function() end end
        end
        if prev then prev(tbl, k, v) else rawset(tbl, k, v) end
    end
    setmetatable(love, mt)
end

-- MODO RÁPIDO (FM_TEST_FAST=1: tools/tests/battery.py se lo pone a los arneses de tools/tests/fast.txt): el juego
-- avanza a pasos FIJOS de 1/60 s tan deprisa como pueda la máquina (sin vsync), y el reloj (getTime, getDelta, getFPS)
-- es el del juego, no el de la pared: para el arnés y el juego todo pasa como a 60 fotogramas por segundo exactos,
-- solo que en menos tiempo de verdad. NUNCA en los online (el servidor va a su ritmo de verdad) ni en los que miden
-- tiempos. Mismo bucle que el love.run de LÖVE 11, con dt fijo.
local DT = 1 / 60
function TW.fastRun()
    local frames = 0
    local timer = love.timer
    if timer then
        local t0 = timer.getTime()
        timer.getTime = function() return t0 + frames * DT end
        timer.getDelta = function() return DT end
        timer.getFPS = function() return 60 end
        timer.getAverageDelta = function() return DT end
    end
    if love.load then love.load(love.arg.parseGameArguments(arg), arg) end
    if timer then timer.step() end
    return function()
        if love.event then
            love.event.pump()
            for name, a, b, c, d, e, f in love.event.poll() do
                if name == 'quit' then
                    if not love.quit or not love.quit() then return a or 0 end
                end
                love.handlers[name](a, b, c, d, e, f)
            end
        end
        if timer then timer.step() end
        frames = frames + 1
        if love.update then love.update(DT) end
        if love.graphics and love.graphics.isActive() then
            if love.window and love.window.getVSync and love.window.getVSync() ~= 0 then love.window.setVSync(0) end
            love.graphics.origin()
            love.graphics.clear(love.graphics.getBackgroundColor())
            if love.draw then love.draw() end
            love.graphics.present()
        end
    end
end

return TW
