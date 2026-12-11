-- tools/fnf/export — los FOTOGRAMAS de los personajes del mod de FNF (docs/design/fnf-groove-mod.md), dibujados con el CÓDIGO
-- DEL JUEGO: el cangrejo con su pose() y drawBody() de groovecrab_stage.lua (el reloj de la canción y la nota que canta,
-- simulados), el monstruo con sus cuadros duel_* y el estirar y aplastar de src/ui/RhythmDuel.lua. Así se ven 1:1, con el
-- estirar y aplastar ya dentro de cada cuadro (en FNF no hay código que lo haga).
-- A 6 px de pantalla por píxel de arte (la semana pixel de FNF: escala 6), los dos igual (una sola densidad de píxel).
-- Guarda <save>/frames/<personaje>/<animación>/<n>.png y <save>/frames/manifest.json; tools/fnf/groove_fnf_chars.py los
-- junta en atlas Sparrow. Lo lanza ese script:  love tools/fnf/export
io.stdout:setvbuf('no')
love.filesystem.setSymlinksEnabled(true)
require 'settings'
Sound = setmetatable({}, { __index = function() return function() end end })
local P = require 'src/network/Protocol'
Input = P.newInputStub()
local json = require 'libs/json'

local PX = 6                                   -- px de pantalla por píxel de arte
local FPS = 24
local simT = 0
love.timer.getTime = function() return simT end

local manifest = { fps = FPS, px = PX, chars = {} }

local function save(canvas, char, anim, i)
    local dir = 'frames/' .. char .. '/' .. anim
    love.filesystem.createDirectory(dir)
    canvas:newImageData():encode('png', dir .. '/' .. string.format('%02d', i) .. '.png')
end

local function shoot(char, W, H, feetX, feetY, anim, n, draw, opts)
    local cv = love.graphics.newCanvas(W, H)
    for i = 0, n - 1 do
        love.graphics.setCanvas(cv)
        love.graphics.clear(0, 0, 0, 0)
        love.graphics.setColor(1, 1, 1, 1)
        draw(i / FPS, feetX, feetY)
        love.graphics.setCanvas()
        save(cv, char, anim, i)
    end
    local c = manifest.chars[char] or { w = W, h = H, feet = { feetX, feetY }, anims = {} }
    manifest.chars[char] = c
    c.anims[anim] = { frames = n, loop = opts and opts.loop or false }
end

-- ══ EL CANGREJO ═══════════════════════════════════════════════════════════════════════════════════════════════════════
local function crab()
    local def = require 'src/world/entities/types/bosses/groovecrab'
    local GC = def.class
    GC.loadAssets()
    local BEAT, BAR = GC.BEAT or 0.4, GC.BAR or 1.6
    local k = PX / GC.MS                       -- (drawBody dibuja a GC.MS por píxel de arte)
    local o = setmetatable({ state = 'groove', songT = 0, inv = 0, facing = 1 }, { __index = GC })
    local sing
    o.singNow = function() if sing then return sing[1], sing[2] end end
    o.duelLive = function() return true end
    -- como GC:drawDuelCast, pero MIRANDO A LA DERECHA (en FNF el rival está a la izquierda y mira al jugador); las poses de
    -- izquierda y derecha llevan su propia dirección (p.face) y siguen señalando a su lado de la pantalla
    local function draw(fx, fy)
        local p = o:pose()
        local f = p.face or 1
        love.graphics.push()
        love.graphics.translate(math.floor(fx + p.jx * k), math.floor(fy))
        love.graphics.scale(k, k)
        o:drawBody(0, 0, p, f, 1, o.state, simT)
        love.graphics.pop()
    end
    local W, H, FX, FY = 360, 300, 180, 290
    -- el baile: un tiempo cada uno (tiempo par / impar), como danceLeft / danceRight de FNF
    local beatN = math.ceil(BEAT * FPS)
    for j, name in ipairs({ 'danceLeft', 'danceRight' }) do
        shoot('crab', W, H, FX, FY, name, beatN, function(t, x, y)
            sing = nil; o.songT = (j - 1) * BEAT + t; simT = o.songT; draw(x, y)
        end)
    end
    -- cantando cada flecha: desde la nota hasta que suelta la pose (SING_HOLD 0,32 s)
    for lane, name in ipairs({ 'singLEFT', 'singDOWN', 'singUP', 'singRIGHT' }) do
        shoot('crab', W, H, FX, FY, name, 8, function(t, x, y)
            o.songT = 0.01; simT = t; sing = { lane, t }; draw(x, y)
        end)
    end
    sing = nil
    -- el ICONO (32x32, a 1 px por píxel de arte): bailando, sin aplastar; perdiendo, NOQUEADO (ojos en X, sin trampolín)
    local k0 = k
    k = 1 / GC.MS
    shoot('crab_icon', 32, 32, 16, 30, 'normal', 1, function(t, x, y) sing = nil; o.state = 'groove'; o.songT = 0.2; simT = 0.2; draw(x, y) end)
    shoot('crab_icon', 32, 32, 16, 30, 'losing', 1, function(t, x, y)
        o.state = 'stunned'; o.deadTimer = 2.0; simT = 0; draw(x, y); o.state = 'groove'; o.deadTimer = nil
    end)
    k = k0
end

-- ══ EL MONSTRUO ═══════════════════════════════════════════════════════════════════════════════════════════════════════
local function monster()
    local PS = require 'src/player/PlayerSprite'
    local DeadEyes = require 'src/player/DeadEyes'
    local W, H, FX, FY = 160, 150, 80, 144
    local function frame(name, fr, qx, qy, x, y)
        local clip = PS.clip(name)
        local rec = clip and clip.recs[math.min(#clip.recs, fr)]
        love.graphics.draw(rec.image, rec.quad, x, y, 0, PX * qx, PX * qy, math.floor(rec.w / 2), rec.h)
    end
    -- el ICONO (32x32, a 2 px por píxel de arte): el de bailar; perdiendo, el del fallo (morado, ojos en raya)
    local function iconFrame(name, x, y)
        local rec = PS.clip(name).recs[1]
        love.graphics.draw(rec.image, rec.quad, x, y, 0, 2, 2, math.floor(rec.w / 2), rec.h)
    end
    shoot('monster_icon', 32, 32, 16, 32, 'normal', 1, function(t, x, y) iconFrame('duel_idle', x, y) end)
    shoot('monster_icon', 32, 32, 16, 32, 'losing', 1, function(t, x, y) iconFrame('duel_miss_down', x, y) end)
    -- el baile (RhythmDuel: un botecito por tiempo, los dos cuadros de duel_idle alternando)
    local BEAT = 0.4
    for j, name in ipairs({ 'danceLeft', 'danceRight' }) do
        shoot('monster', W, H, FX, FY, name, math.ceil(BEAT * FPS), function(t, x, y)
            local ub = math.max(0, 1 - (t / BEAT) / 0.3)
            frame('duel_idle', j, 1 + 0.04 * ub, 1 - 0.05 * ub, x, y)
        end)
    end
    -- acierto y fallo (RhythmDuel: HOLD_OK 0,34 s, HOLD_MISS 0,45 s; el estirar y aplastar dura 0,22 s)
    local DIRS = { 'left', 'down', 'up', 'right' }
    local NAME = { 'LEFT', 'DOWN', 'UP', 'RIGHT' }
    for l, dir in ipairs(DIRS) do
        shoot('monster', W, H, FX, FY, 'sing' .. NAME[l], 9, function(t, x, y)
            local u = math.max(0, 1 - t / 0.22)
            local qx, qy
            if dir == 'up' then qx, qy = 1 - 0.07 * u, 1 + 0.12 * u
            elseif dir == 'down' then qx, qy = 1 + 0.1 * u, 1 - 0.14 * u
            else qx, qy = 1 + 0.08 * u, 1 - 0.06 * u end
            frame('duel_' .. dir, 1, qx, qy, x, y)
        end)
        shoot('monster', W, H, FX, FY, 'sing' .. NAME[l] .. 'miss', 11, function(t, x, y)
            local u = math.max(0, 1 - t / 0.22)
            frame('duel_miss_' .. dir, 1, 1 + 0.06 * u, 1 - 0.08 * u, x, y)
        end)
    end
    -- la muerte: el cuadro `dead` del juego con sus ojos en X (PlayerRender + DeadEyes); cae aplastándose y se queda
    local function dead(qx, qy, x, y, white)
        local rec = PS.rec('dead')
        local cy = y - math.floor(rec.h * PX * qy / 2)
        love.graphics.draw(rec.image, rec.quad, x, cy, 0, PX * qx, PX * qy, rec.w / 2, rec.h / 2)
        DeadEyes.draw(x, cy, PX, 1)
        if white and white > 0 then                 -- (al reintentar: se ilumina, como el destello de FNF)
            love.graphics.setBlendMode('add')
            love.graphics.setColor(white, white, white, 1)
            love.graphics.draw(rec.image, rec.quad, x, cy, 0, PX * qx, PX * qy, rec.w / 2, rec.h / 2)
            love.graphics.setBlendMode('alpha')
            love.graphics.setColor(1, 1, 1, 1)
        end
    end
    shoot('monster', W, H, FX, FY, 'firstDeath', 24, function(t, x, y)
        local u = math.max(0, 1 - t / 0.35)
        dead(1 + 0.25 * u * u, 1 - 0.3 * u * u, x, y)
    end)
    shoot('monster', W, H, FX, FY, 'deathLoop', 2, function(t, x, y) dead(1, 1, x, y) end, { loop = true })
    shoot('monster', W, H, FX, FY, 'deathConfirm', 18, function(t, x, y)
        local u = math.max(0, 1 - t / 0.5)
        dead(1 + 0.05 * u, 1 + 0.05 * u, x, y, u)
    end)
end

function love.load()
    love.graphics.setDefaultFilter('nearest', 'nearest')
    crab()
    monster()
    love.filesystem.write('frames/manifest.json', json.encode(manifest))
    print('fotogramas en ' .. love.filesystem.getSaveDirectory() .. '/frames')
    love.event.quit(0)
end
