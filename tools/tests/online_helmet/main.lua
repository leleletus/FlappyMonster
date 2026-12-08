-- tools/tests/online_helmet — casco de Gummy y pez globo ONLINE: un cliente
-- real (OnlineAdventureState, con su predicción) + un bot contra un servidor
-- LOCAL, en un nivel pequeño (level.json de esta carpeta):
--   A. el jugador cae sobre un Gummy con casco y rebota encima unos segundos:
--      rebota (sonido helmetBounce predicho), el casco sigue, sin daño;
--   B. ground pound encima: el Gummy muere, el casco se rompe (helmetBreak
--      llega del servidor), sin daño;
--   C. anda hasta el estanque del pez globo: se hincha y pincha (pufferPrick
--      del servidor, -1 de vida), sin morir;
--   D. vuelve al CASCO del jugador (objeto `helmet`), lo coge (ARRIBA) y se lo pone (agachado): el estado propio
--      del servidor lo trae puesto y el objeto desaparece;
--   E. otra vez al pez globo: el pinchazo rompe el casco (helmetBreak) sin quitar vida;
--   F. salta sobre el BOTÓN TEMPORIZADOR: el cliente ve los rompibles convertidos en estrellas, el tiempo (`ts`) y la
--      música timer_switch; a los 3 s vuelven a ser bloques.
--   G. ZONA DE GRAVEDAD baja (columnas 2-3, a la izquierda: a la derecha está la meta de la carrera): salta dentro — sube como en la baja (≥ 150 px), la
--      predicción no se corrige (como mucho 2 correcciones), suena gravityIn y todo va más lento (Sound.worldRate < 1).
--   H. BLOQUE TRUENO: se sube encima y le da un ground pound: revienta (thunderBlast del servidor), el Crabby del túnel de
--      debajo sale despedido y el jugador no pierde vida.
--   I. CINTA TRANSPORTADORA (en el suelo, columnas 5-7, hacia la derecha): quieto encima, lo lleva ≥ 1 casilla y la
--      predicción no se corrige (como mucho 2 correcciones).
--
--   tools/tests/run.sh online_helmet LEVEL=tools/tests/online_helmet/level.json
io.stdout:setvbuf("no")
love.filesystem.setSymlinksEnabled(true)
lovesize = require 'libs/lovesize'
Timer    = require 'libs/timer'
require 'settings'
Input = require 'input'
Sound = require 'src/audio/Sound'
StateMachine = require 'src/core/StateMachine'
NC = require 'src/network/NetworkClient'
Notify = require 'src/ui/Notify'
local sock = require 'libs/sock'
local bitser = require 'libs/bitser'
local P = require 'src/network/Protocol'
local OnlineAdventureState = require 'src/states/online/OnlineAdventureState'
local LEVEL = os.getenv('LEVEL')
local t, st = 0, nil
local stub = P.newInputStub()
local bot = { seq = 0, acc = 0, bits = {} }
local heard = {}
local T = { phase = 'wait' }

local fails = 0
local function check(name, ok, msg)
    print(('%-10s %s  %s'):format(name, ok and 'OK   ' or 'FALLA', msg))
    if not ok then fails = fails + 1 end
end

function love.load()
    love.graphics.setDefaultFilter('nearest', 'nearest')
    lovesize.set(1280, 720)
    FONT_SMALL = love.graphics.newFont('assets/fonts/PressStart2P.ttf', 10)
    FONT_MED   = love.graphics.newFont('assets/fonts/PressStart2P.ttf', 16)
    FONT_BIG   = love.graphics.newFont('assets/fonts/PressStart2P.ttf', 28)
    Input.load(); Sound.load(); love.audio.setVolume(0)
    -- Qué suena en el cliente (predicho o llegado del servidor)
    -- (Sound.playAt también pasa por Sound.play: se cuenta una vez)
    local play = Sound.play
    Sound.play = function(n, ...) heard[n] = (heard[n] or 0) + 1; return play(n, ...) end
    local Done = { new = function() return setmetatable({}, { __index = { enter = function() end,
        update = function() end, render = function() end, exit = function() end } }) end }
    gStateMachine = StateMachine:new({ online_adventure = function() return OnlineAdventureState:new() end,
                                       online_results = function() return Done.new() end,
                                       online_room = function() return Done.new() end })
    NC:on('login_success', function() NC:send('create_room', { name = 'Casco', maxPlayers = 4 }) end)
    NC:on('room_error', function(d) print('room_error', d.key, d.msg) end)
    local phase = 0
    NC:on('room_update', function(d)
        if not st and d.state == 'IN_GAME' then gStateMachine:change('online_adventure', { room = d }); st = gStateMachine:_top() end
        if phase == 0 then phase = 1
            NC:send('set_mode', { mode = 'race', level = LEVEL })
            bot.roomId = d.id end        -- (el bot entra cuando haya iniciado sesión)
    end)
    NC:connect('localhost', (tonumber(os.getenv('FM_PORT')) or 22122), 'Cliente')        -- (nunca el servidor real)
    bot.c = sock.newClient('localhost', (tonumber(os.getenv('FM_PORT')) or 22122), P.CHANNELS)
    bot.c:setSerialization(bitser.dumps, bitser.loads)
    bot.c:on('game_init', function() bot.inGame = true; bot.c:send('level_loaded', {}) end)   -- (cargado: el servidor espera a todos)
    bot.c:on('login_success', function() bot.logged = true end)
    bot.c:connect()
end

local function ofType(name)
    for _, er in pairs(st.enemyRenderers or {}) do if er.def and er.def.name == name and er.alive ~= false then return er end end
end
local function gummy() return ofType('gummy') end

local function finish()
    print(fails == 0 and 'TODO OK' or (fails .. ' FALLOS'))
    love.event.quit(fails == 0 and 0 or 1)
end

function love.update(dt)
    t = t + dt
    Timer.update(dt); Sound.update(dt); NC:update(dt); bot.c:update()
    if not bot.hello and bot.c:isConnected() then bot.hello = true; bot.c:send('hello', { v = P.VERSION, name = 'Bot' }) end
    if bot.logged and bot.roomId and not bot.joined then
        bot.joined = true; bot.c:send('join_room', { id = bot.roomId }); bot.readyAt = t + 1.2 end
    if bot.readyAt and t > bot.readyAt then bot.readyAt = nil
        bot.c:send('set_ready', { ready = true }); NC:send('set_ready', { ready = true }); bot.startAt = t + 0.6 end
    if bot.startAt and t > bot.startAt then bot.startAt = nil; NC:send('start_game', {}) end
    if bot.inGame then        -- el bot: quieto (manda "nada" de vez en cuando)
        bot.acc = bot.acc + dt
        while bot.acc >= P.TICK_DT do bot.acc = bot.acc - P.TICK_DT; bot.seq = bot.seq + 1
            if bot.seq % 30 == 0 then table.insert(bot.bits, P.encodeInput(false, false, false, false, false, false)) end end
        if #bot.bits > 0 then bot.c:send('in', { s = bot.seq - #bot.bits + 1, b = bot.bits }); bot.bits = {} end
    end

    -- ── Prueba (sobre el jugador propio) ──────────────────────────────────────
    local s = stub.state
    local pa = st and st.localPaInit and st.localPa
    if pa then
        local g = gummy()
        T.minHp = math.min(T.minHp or 99, pa.hp)
        T.died = T.died or pa.dying
        if T.phase == 'wait' then
            -- (tras el inicio entero — tarjeta y cuenta atrás, StartCountdown —: antes todo está quieto)
            if (st:_startRemaining() or 0) <= 0 then T.phase, T.t0, T.hp0 = 'A', t, pa.hp end
        elseif T.phase == 'A' and t - T.t0 > 6 then
            check('rebote', (heard.helmetBounce or 0) >= 2 and g and g.helmet and g.alive and not T.died and T.minHp == T.hp0,
                ('rebotes oídos=%d, casco=%s, jugador %s, vida mínima %d/%d'):format(heard.helmetBounce or 0,
                    tostring(g and g.helmet), T.died and 'MUERTO' or 'vivo', T.minHp, T.hp0))
            T.phase = 'B'
        elseif T.phase == 'B' then
            -- Ground pound al caer de un rebote, con el Gummy debajo
            if not T.gpAt and not pa.onGround and pa.vy > 0 and g and pa.y < g.y - 90 then
                s.crouch_pressed = true; T.gpAt = t
            end
            if T.gpAt and t - T.gpAt > 1.5 then
                local dead = not g or not g.alive or g.state == 'dead'
                check('gp', dead and not (g and g.helmet) and (heard.helmetBreak or 0) >= 1 and not T.died and T.minHp == T.hp0,
                    ('gummy %s, casco=%s, helmetBreak oído=%d, jugador %s vida %d'):format(dead and 'muerto' or 'VIVO',
                        tostring(g and g.helmet), heard.helmetBreak or 0, T.died and 'MUERTO' or 'vivo', pa.hp))
                T.phase, T.t1, T.hpC = 'C', t, pa.hp
            end
        elseif T.phase == 'C' then
            s.right = true
            if pa.hp < T.hpC and not T.prickAt then T.prickAt = t end
            if pa.hp < T.hpC and not T.src then T.src = pa.lastHit end      -- (la FUENTE que mandó el servidor: src/player/DamageSource.lua)
            if (T.prickAt and t - T.prickAt > 1.0) or t - T.t1 > 12 then
                s.right = false
                check('pez', T.prickAt ~= nil and (heard.pufferPrick or 0) >= 1 and (heard.pufferInflate or 0) >= 1
                    and not pa.dying and pa.hp == T.hpC - 1 and T.src and T.src.what == 'pufferfish' and T.src.part == 'spike',
                    ('se hinchó=%d, pufferPrick oído=%d, vida %d→%d, %s; fuente del servidor %s/%s'):format(heard.pufferInflate or 0,
                        heard.pufferPrick or 0, T.hpC, pa.hp, pa.dying and 'MUERTO' or 'vivo', tostring(T.src and T.src.what), tostring(T.src and T.src.part)))
                T.phase, T.t2 = 'D', t
            end
        elseif T.phase == 'D' then
            -- al casco: cogerlo y ponérselo
            local h = ofType('helmet')
            if not T.grabbed then
                if h and math.abs(h.x - pa.x) > 30 then s.left, s.right = h.x < pa.x, h.x > pa.x
                    s.jump = math.abs(pa.vx or 0) < 20 and (t * 3) % 1 < 0.5          -- (sale del estanque del pez a saltos)
                    if s.jump and not T.jumpHeld then s.jump_pressed = true end; T.jumpHeld = s.jump
                else s.left, s.right, s.jump = false, false, false
                    if pa.onGround then s.grab_pressed = true; T.grabbed = t end end
            elseif t - T.grabbed > 0.4 and t - T.grabbed < 1.2 then s.crouch = true
            elseif t - T.grabbed >= 1.2 then
                s.crouch = false
                T.wornAt = T.wornAt or t
                if t - T.wornAt > 0.6 then
                    check('casco_puesto', pa.helmet == true and ofType('helmet') == nil,
                        ('casco puesto (estado propio)=%s, objeto=%s'):format(tostring(pa.helmet), ofType('helmet') and 'SIGUE' or 'gastado'))
                    T.phase, T.t3, T.hpE, T.breaks = 'E', t, pa.hp, heard.helmetBreak or 0
                end
            end
            if t - T.t2 > 15 then check('casco_puesto', false, 'no llegó al casco'); T.phase, T.t3, T.hpE, T.breaks = 'E', t, pa.hp, heard.helmetBreak or 0 end
        elseif T.phase == 'E' then
            s.right = true
            if not pa.helmet and not T.brokeAt then T.brokeAt, T.hpBroke = t, pa.hp end
            if (T.brokeAt and t - T.brokeAt > 0.5) or t - T.t3 > 12 then
                s.right = false
                check('casco_roto', T.brokeAt ~= nil and T.hpBroke == T.hpE and (heard.helmetBreak or 0) > T.breaks and not pa.dying,
                    ('roto=%s, vida %d→%s, helmetBreak oído=%d→%d'):format(tostring(T.brokeAt ~= nil), T.hpE, tostring(T.hpBroke),
                        T.breaks, heard.helmetBreak or 0))
                T.phase, T.t4 = 'F', t
            end
        elseif T.phase == 'F' then
            local b = ofType('timerswitch')
            local lv = st.level
            if b and not T.jumped then
                s.right, s.left = b.x > pa.x + 50, b.x < pa.x - 120
                local stuck = (s.right or s.left) and math.abs(pa.vx or 0) < 20 and (t * 3) % 1 < 0.5   -- (sale del estanque a saltos)
                if stuck and not T.jumpHeld then s.jump_pressed = true end; T.jumpHeld = stuck; s.jump = stuck
                if not s.right and not s.left and pa.onGround then s.jump_pressed = true; T.jumped = t; s.right = true end
            elseif T.jumped and t - T.jumped > 0.25 then s.right = false end
            if lv.timerSw and not T.onAt then T.onAt = t end
            if T.onAt and T.tune == nil and t - T.onAt > 0.5 then     -- (los tiles llegan en eventos, el tiempo en la foto)
                T.tune = Sound.isMusicPlaying('timer_switch')
                T.stars = lv:getDef(13, 4).name == 'timer_star' and lv:getDef(15, 4).name == 'timer_star'
            end
            if (T.onAt and t - T.onAt > 4) or t - T.t4 > 14 then
                s.right = false
                check('boton_timer', T.onAt ~= nil and T.stars and T.tune and not lv.timerSw and lv:getDef(14, 4).name == 'breakable'
                    and ofType('timerswitch') == nil,
                    ('pulsado=%s · estrellas en el cliente=%s · música del botón=%s · al acabar vuelven los bloques=%s · botón gastado=%s'):format(
                    tostring(T.onAt ~= nil), tostring(T.stars), tostring(T.tune), tostring(not lv.timerSw and lv:getDef(14, 4).name == 'breakable'),
                    tostring(ofType('timerswitch') == nil)))
                T.phase, T.t5 = 'G', t
            end
        elseif T.phase == 'G' then
            -- a la izquierda del todo (la zona: columnas 2-3) y saltar ahí dentro tres veces
            local zx = 2 * TILE_PX
            if not T.inAt then
                s.left = true
                local stuck = math.abs(pa.vx or 0) < 20 and (t * 3) % 1 < 0.5
                if stuck and not T.jumpHeld then s.jump_pressed = true end; T.jumpHeld = stuck; s.jump = stuck
                if math.abs(pa.x - zx) < 40 and pa.onGround then
                    s.left, s.jump = false, false
                    T.inAt, T.corr0, T.floorY, T.top = t, st.predictor.corrections, pa.y, pa.y
                end
            else
                local k = math.floor((t - T.inAt) / 1.5)            -- (un salto cada 1,5 s, mantenido)
                s.jump = k < 3 and (t - T.inAt) % 1.5 < 0.6
                if s.jump and not T.jumpHeld then s.jump_pressed = true end; T.jumpHeld = s.jump
                T.top = math.min(T.top, pa.y)
                T.slow = math.min(T.slow or 1, Sound.worldRate())
            end
            if (T.inAt and t - T.inAt > 5) or t - T.t5 > 15 then
                s.jump, s.left = false, false
                local rise = T.floorY and (T.floorY - T.top) or 0
                local dc = T.corr0 and (st.predictor.corrections - T.corr0) or 99
                check('gravedad', T.inAt ~= nil and rise >= 150 and dc <= 2 and (heard.gravityIn or 0) >= 1 and (T.slow or 1) < 0.85,
                    ('en la zona=%s · sube %.0f px (≥150) · correcciones %d (≤2) · gravityIn oído=%d · ritmo del sonido %.2f'):format(
                    tostring(T.inAt ~= nil), rise, dc, heard.gravityIn or 0, T.slow or 1))
                T.phase, T.t6, T.hpH = 'H', t, pa.hp
            end
        elseif T.phase == 'H' then
            local c = ofType('thunder_crate')
            T.crabSeen = T.crabSeen or ofType('crabby') ~= nil           -- (que estuviera: si no, "fuera" no dice nada)
            if c and c.state ~= 'blast' and not T.poundAt then
                -- hasta el bloque, saltar encima y, cayendo sobre él, ground pound
                local dx = c.x - pa.x
                s.right, s.left = dx > 8, dx < -8                -- (también en el aire: hasta quedar encima)
                if math.abs(dx) <= 70 and pa.onGround and not T.hopAt then s.jump_pressed, s.jump = true, true; T.hopAt = t end
                if T.hopAt and not pa.onGround and pa.vy > 0 and math.abs(dx) < 20 and pa.y < c.y - 40 then
                    s.jump, s.right, s.left = false, false, false
                    s.crouch_pressed = true; T.poundAt = t
                end
                if T.hopAt and t - T.hopAt > 1.5 then T.hopAt = nil; s.jump = false end      -- (otra vez)
            end
            T.blastSeen = T.blastSeen or (c and c.state == 'blast') or false
            if (T.poundAt and t - T.poundAt > 1.5) or t - T.t6 > 14 then
                s.right, s.left, s.jump = false, false, false
                local crab = ofType('crabby')
                check('trueno', T.blastSeen and (heard.thunderBlast or 0) >= 1 and T.crabSeen and (crab == nil or crab.state == 'dead_fling') and pa.hp == T.hpH and not pa.dying,
                    ('reventó=%s (thunderBlast oído=%d) · Crabby del túnel %s · vida %d→%d'):format(tostring(T.blastSeen),
                    heard.thunderBlast or 0, crab and crab.state or 'fuera', T.hpH, pa.hp))
                T.phase, T.t7 = 'I', t
            end
        elseif T.phase == 'I' then
            -- a la cinta (columna 5,5) y quieto encima
            if not T.beltAt then
                local tx = 4.6 * TILE_PX
                s.right, s.left = pa.x < tx - 10, pa.x > tx + 10
                if not s.right and not s.left and pa.onGround and pa.standBody and pa.standBody.surfaceVx then
                    T.beltAt, T.x0, T.corrI = t, pa.x, st.predictor.corrections
                end
            end
            if (T.beltAt and t - T.beltAt > 1.2) or t - T.t7 > 12 then
                s.right, s.left = false, false
                local moved = T.x0 and (pa.x - T.x0) / TILE_PX or 0
                local dc = T.corrI and (st.predictor.corrections - T.corrI) or 99
                check('cinta', T.beltAt ~= nil and moved >= 1 and dc <= 2,
                    ('encima=%s · lo llevó %.2f casillas (≥1) · correcciones %d (≤2)'):format(tostring(T.beltAt ~= nil), moved, dc))
                finish()
            end
        end
    end
    if t > 120 then print('tiempo agotado en la fase ' .. T.phase); fails = fails + 1; finish() end

    Input = setmetatable({ pressed = stub.pressed, down = stub.down }, { __index = package.loaded['input'] })
    if gStateMachine:_top() then gStateMachine:update(dt) end
    Input = package.loaded['input']
end

function love.draw()
    lovesize.begin()
    if gStateMachine:_top() then gStateMachine:render() end
    lovesize.finish()
end
