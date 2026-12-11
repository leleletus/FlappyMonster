-- tools/fnf/export — los FOTOGRAMAS de los personajes del mod de FNF (docs/design/fnf-groove-mod.md), dibujados con el CÓDIGO
-- DEL JUEGO: el cangrejo con su pose() y drawBody() de groovecrab_stage.lua (el reloj de la canción y la nota que canta,
-- simulados), el monstruo con sus cuadros duel_* y el estirar y aplastar de src/ui/RhythmDuel.lua. Así se ven 1:1, con el
-- estirar y aplastar ya dentro de cada cuadro (en FNF no hay código que lo haga).
-- A LA ESCALA DE LA ARENA: el monstruo a 6 px de pantalla por píxel de arte (el jugador en el mundo, PLAYER_SCALE) y el cangrejo a
-- 10 (el jefe en el mundo, GC.MS), porque el escenario de FNF es la arena del juego dibujada a su tamaño (MODE=stage).
-- MODE=stage → el ESCENARIO: lo quieto (cielo, plano de fondo, casillas y pista apagada) dibujado por el juego, y los datos que
-- el script del escenario necesita para animar lo demás como el juego (stage.json).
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
    local k = 1                                -- (drawBody dibuja a GC.MS por píxel de arte: su tamaño en la arena)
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
    local W, H, FX, FY = 520, 420, 260, 410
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

-- ══ EL ESCENARIO ══════════════════════════════════════════════════════════════════════════════════════════════════════
local function stage()
    local Level = require 'src/world/level/Level'
    local Entities = require 'src/world/entities/Entities'
    local BossZones = require 'src/world/systems/BossZones'
    local PlayerAdventure = require 'src/player/PlayerAdventure'
    local Sky = require 'src/fx/Sky'
    local level = Level.fromData(json.decode(love.filesystem.read('assets/levels/isla_del_groove.json')))
    local ents = {}
    for _, pl in ipairs(level.entities) do ents[#ents + 1] = Entities.create(pl) end
    level.liveEntities = ents
    local ctrl = BossZones.newController(level, ents)
    local boss
    for _, e in ipairs(ents) do if e.def.name == 'groovecrab' then boss = e end end
    local z = boss.zone
    local pa = PlayerAdventure:new(z.x0 + 3 * TILE_PX, z.y1 - 60)
    level.players = { pa }
    -- hasta que pelea (el escenario entero, bailando)
    local dt, t = 1 / 60, 0
    while t < 30 and not (z.state == 'fight' and boss.state == 'groove') do
        t = t + dt; simT = t
        pa:update(dt, level); pa.invT = 9
        level.solidBodies = Entities.solidBodies(ents)
        ctrl:update(dt)
        for _, e in ipairs(ents) do if e.alive then e:update(dt, level) end end
    end
    -- (y 8 s más de pelea: los muros y el techo de la zona se cierran al poco de empezar)
    local t1 = t + 8
    while t < t1 do
        t = t + dt; simT = t
        pa:update(dt, level); pa.invT = 9; pa.x = boss.x + 5 * TILE_PX
        level.solidBodies = Entities.solidBodies(ents)
        ctrl:update(dt)
        for _, e in ipairs(ents) do if e.alive then e:update(dt, level) end end
    end
    local T = TILE_PX
    local zx0, zx1, zy0 = boss:zoneBounds()
    local fy = boss.floorY
    -- lo que se ve: la zona y 6 casillas a cada lado (el público y los bafles se salen de ella), del techo de la zona menos 5
    -- casillas (la bola cuelga por encima) al suelo más 3
    local vx, vy = math.floor(zx0 - 6 * T), math.floor(zy0 - 5 * T)
    local vw, vh = math.floor(zx1 + 6 * T) - vx, math.floor(fy + 3 * T) - vy
    local ww, wh = WINDOW_W, WINDOW_H
    WINDOW_W, WINDOW_H = vw, vh
    local cv = love.graphics.newCanvas(vw, vh)
    local function layer(name, draw)
        love.graphics.setCanvas(cv); love.graphics.clear(0, 0, 0, 0); love.graphics.setColor(1, 1, 1, 1)
        draw()
        love.graphics.setCanvas()
        love.filesystem.createDirectory('stage')
        cv:newImageData():encode('png', 'stage/' .. name .. '.png')
    end
    simT = 0
    layer('sky', function() Sky.render(level, vx, vy) end)
    layer('backplane', function() level:renderBackPlane(vx, vy) end)
    -- (las casillas y, encima, los MUROS de la zona — entidades bosswall, cerrados en la pelea —)
    layer('tiles', function()
        level:render(vx, vy, true); level:renderFoliageBack(vx, vy)
        for _, e in ipairs(ents) do if e.alive and e.def.name == 'bosswall' then e:render(vx, vy) end end
    end)
    layer('front', function() level:renderFoliage(vx, vy) end)
    layer('floor', function() local fn = boss.floorNow; boss.floorNow = function() return nil end; boss:drawFloor(vx, vy); boss.floorNow = fn end)
    -- LA NOCHE: el mapa de luz que el juego MULTIPLICA sobre la escena (src/fx/Darkness.lua: ánimo 'night' y las luces que haya)
    local Darkness = require 'src/fx/Darkness'
    if Darkness.build(level, vx, vy, {}, ents) then
        local lc = Darkness.lightCanvas(level)
        layer('night', function() love.graphics.setColor(1, 1, 1, 1); love.graphics.draw(lc, 0, 0, 0, 4, 4) end)
    end
    -- referencias: la escena entera del juego en 4 momentos de un compás (para comparar con FNF)
    for i = 0, 3 do
        boss.songT = 8 * 1.6 + i * 0.4 + 0.05; simT = boss.songT
        layer('ref_' .. i, function()
            Sky.render(level, vx, vy); level:renderBackPlane(vx, vy); boss:renderBack(vx, vy); level:render(vx, vy, true)
            for _, e in ipairs(ents) do if e.alive and e.def.name == 'bosswall' then e:render(vx, vy) end end
            boss:drawFloor(vx, vy); boss:drawSpotlights(vx, vy); level:renderFoliage(vx, vy)
            if Darkness.lightCanvas(level) then
                love.graphics.setBlendMode('multiply', 'premultiplied'); love.graphics.setColor(1, 1, 1, 1)
                love.graphics.draw(Darkness.lightCanvas(level), 0, 0, 0, 4, 4); love.graphics.setBlendMode('alpha')
            end
        end)
    end
    -- la PISTA de cada compás de la canción (GC:floorNow: el ataque de las baldosas — en FNF no hace daño —): { compás, {encendidas} }
    local floorT = {}
    for b = 1, 92 do
        boss.songT = (b - 1) * 1.6 + 0.05
        local f = boss:floorNow()
        if f then
            local lit = {}
            for i, on in pairs(f.lit) do if on then lit[#lit + 1] = i end end
            table.sort(lit)
            floorT[#floorT + 1] = { b, lit }
        end
    end
    -- la 2ª FASE: las plataformas (bloques de fase) y los platos de DJ encima
    boss.phase = 2
    for _, e in ipairs(ents) do if e.def.name == 'phaseblock' and e.props then e.props.phase = 2 end end
    -- (sus casillas puestas a mano, sin PhaseBlocks.update: sin el saltito ni las chispas de cuando aparecen)
    local rects = {}
    for _, pb in ipairs(level.phaseBlocks or {}) do
        local c0, r0, c1, r1 = 1e9, 1e9, -1e9, -1e9
        for _, cell in ipairs(pb.cells) do
            c0, r0, c1, r1 = math.min(c0, cell.c), math.min(r0, cell.r), math.max(c1, cell.c), math.max(r1, cell.r)
            level.tiles[cell.r][cell.c] = cell.raw
        end
        rects[#rects + 1] = { (c0 - 1) * T - vx, (r0 - 1) * T - vy, (c1 - c0 + 1) * T, (r1 - r0 + 1) * T }
    end
    layer('platforms', function()
        for _, r in ipairs(rects) do
            love.graphics.setScissor(r[1], r[2], r[3], r[4]); level:render(vx, vy, true); love.graphics.setScissor()
        end
    end)
    local decks = boss:findDecks(level) or {}
    local deckXY = {}
    for _, d in ipairs(decks) do deckXY[#deckXY + 1] = { d.x - vx, d.y - vy } end
    WINDOW_W, WINDOW_H = ww, wh
    local n, px0 = boss:panels()
    -- las pinzas de los cangrejos del público (Crabby.SKINS[..].claw)
    local Crabby = require('src/world/entities/base/EntityTypes').get('crabby')
    local claws = {}
    for _, sp in ipairs({ 'crabby', 'crabby_river', 'crabby_cave', 'crabby_fortress', 'crabby_ice', 'crabby_lava' }) do
        local skin = sp:match('^crabby_(%a+)$')
        local c = skin and Crabby.class.SKINS[skin] and Crabby.class.SKINS[skin].claw
        claws[#claws + 1] = c and { file = c.file, w = c.w, x = c.x, y = c.y, inset = c.inset } or false
    end
    manifest.stage = { view = { vx, vy, vw, vh }, zone = { zx0, zx1, zy0 }, floorY = fy, T = T, bossX = boss.x,
                       panels = { n, px0 }, claws = claws, playerScale = PLAYER_SCALE, ms = boss.MS or 10,
                       ballDy = boss.BALL_DY, floor = floorT, platforms = rects, decks = deckXY,
                       night = require('src/fx/Darkness').MOODS.night.amb }
end

function love.load()
    love.graphics.setDefaultFilter('nearest', 'nearest')
    if os.getenv('MODE') == 'stage' then
        stage()
        love.filesystem.write('stage/stage.json', json.encode(manifest.stage))
        print('escenario en ' .. love.filesystem.getSaveDirectory() .. '/stage')
        love.event.quit(0)
        return
    end
    crab()
    monster()
    love.filesystem.write('frames/manifest.json', json.encode(manifest))
    print('fotogramas en ' .. love.filesystem.getSaveDirectory() .. '/frames')
    love.event.quit(0)
end
