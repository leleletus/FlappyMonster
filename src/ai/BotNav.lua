-- src/ai/BotNav.lua
-- NAVEGACIÓN de los bots (rivales del modo historia: las arenas de Rey de la Colina). Un GRAFO por nivel,
-- hecho con la física REAL del jugador (PlayerAdventure), sin aproximaciones:
--   nodos   = casillas donde se puede estar de pie (Level:isStandable): { c, r, x, y }
--   aristas = cómo ir de una a otra: 'walk' (a la de al lado, misma fila) o un MOVIMIENTO grabado (saltar, doble
--             salto, dejarse caer, bajar de una plataforma...): la lista de inputs por fotograma (bits del
--             Protocol, comprimidos en tramos) que, desde quieto en el centro de su casilla, lleva a otra
--   Se construye una vez por nivel, FUERA del juego (tools/tests/bot_nav BUILD=1 → assets/nav/<nivel>.json:
--   simular ~27 movimientos desde cada casilla es demasiado para hacerlo al cargar) y el juego solo lo lee.
--   Si el nivel cambia (otro `sig`), el harness lo avisa y hay que reconstruirlo.
--   BotNav.build(level)            → grafo (lento: segundos)
--   BotNav.load(name, level)       → grafo o nil (sin archivo o de otra versión del nivel)
--   BotNav.nodeAt(g, x, y)         → nodo donde está algo de pie en (x, y) (o el más cercano de esa fila)
--   BotNav.path(g, from, goals[, avoid, skip]) → lista de aristas (Dijkstra por fotogramas) hasta cualquiera de
--                                  `goals`; skip(u, e) = true descarta una arista (las que el bot vio fallar)
--   BotNav.track(g, level)         → pone al día los nodos de los CUERPOS QUE SE MUEVEN (ver abajo)
--   BotNav.standable(g, n, level)  → ¿se puede estar de pie en ese nodo AHORA? (casilla con suelo / cuerpo ahí)
-- CUERPOS QUE SE MUEVEN (0.5.99; los platillos de la Balanza: la zona de puntos `ride` del bonus de la jungla va
-- montada en uno): su cara de arriba también son nodos (`body` = qué cuerpo, `top` = dónde estaba su cara al
-- grabarlos). Un cuerpo con dueño que tenga `navPoses()` / `navPose(p)` (la Balanza: cuánto baja un platillo) se
-- graba en cada POSE —una por fila que recorre—: los nodos de esa pose son las casillas donde queda su cara y sus
-- aristas se graban con él ahí. En la partida (`track`), un nodo de cuerpo vale solo si la cara del cuerpo está
-- AHORA en su fila, y su x / y siguen al cuerpo: el bot planea hasta el platillo esté donde esté.
local SIDES = { -1, 1 }        -- (izquierda y derecha: constante, sin una tabla nueva en cada vuelta)
local P = require 'src/network/Protocol'
local json = require 'libs/json'

local BotNav = { VERSION = 3, DIR = 'assets/nav/' }    -- (3: los objetos sólidos — morteros, trampolines — cuentan)

local T = function() return TILE_PX end
local DT = 1 / 60

-- ── Firma del nivel (para saber si el grafo está al día) ──────────────────────
function BotNav.signature(level)
    local h = 0
    for r = 1, level.tileH do
        for c = 1, level.tileW do
            h = (h * 31 + (level:getRaw(c, r) or 0) % 1000003) % 2147483647
        end
    end
    -- (y dónde está cada entidad colocada: mover un mortero o un trampolín — objetos sólidos — cambia por dónde se pasa)
    for _, pl in ipairs(level.entities or {}) do
        if pl.type ~= 'hint' then                     -- (un cartel de ayuda no cambia por dónde se pasa)
        local k = 0
        for i = 1, #tostring(pl.type) do k = (k * 131 + tostring(pl.type):byte(i)) % 1000003 end
        h = (h * 31 + k + (pl.col or 0) * 7919 + (pl.row or 0) * 104729 + (pl.sub or 0)) % 2147483647
        end
    end
    return tostring(h) .. ':' .. level.tileW .. 'x' .. level.tileH
end

-- ── Movimientos (bits por fotograma) ──────────────────────────────────────────
local L, R, J, JP, C, CP = P.IN_LEFT, P.IN_RIGHT, P.IN_JUMP, P.IN_JUMP_P, P.IN_CROUCH, P.IN_CROUCH_P
local MAXF = 150
local FULL_HOLD = 60             -- fotogramas: más que lo que dura la subida de un salto (salto entero)

-- d = -1/0/1, hold = fotogramas con el salto pulsado, dirFrom/dirTo = cuándo se mantiene la dirección,
-- dbl = fotograma del 2º salto (nil = sin), dropThrough = agacharse para bajar de una plataforma
local function macro(d, hold, dirFrom, dirTo, dbl, kind)
    local bits = {}
    for f = 0, MAXF - 1 do
        local b = 0
        if kind == 'walkoff' then
            b = (d < 0) and L or R
        elseif kind == 'drop' then
            b = C + (f == 0 and CP or 0)
        else
            -- (el salto se MANTIENE al menos FULL_HOLD fotogramas: desde el salto variable — 0.5.188 — soltarlo antes lo
            -- corta, y los grafos guardados — assets/nav/ — se hicieron con saltos enteros; así salen idénticos)
            if f < math.max(hold, FULL_HOLD) then b = b + J + (f == 0 and JP or 0) end
            if dbl and f >= dbl and f < dbl + FULL_HOLD then b = b + J + (f == dbl and JP or 0) end
            if d ~= 0 and f >= dirFrom and f < dirTo then b = b + ((d < 0) and L or R) end
        end
        bits[f + 1] = b
    end
    return bits
end

local MACROS
local PENALTY = {}             -- movimiento → coste extra (los arriesgados: último recurso)
local function macros()
    if MACROS then return MACROS end
    MACROS = {}
    local function add(m) MACROS[#MACROS + 1] = m end
    for _, d in ipairs(SIDES) do
        add(macro(d, 0, 0, MAXF, nil, 'walkoff'))
        for _, hold in ipairs({ 6, 30 }) do
            for _, dirTo in ipairs({ MAXF, 14 }) do
                add(macro(d, hold, 0, dirTo))
                add(macro(d, hold, 0, dirTo, 18))
            end
        end
        add(macro(d, 30, 12, MAXF))                   -- sube recto y luego se mete (borde de arriba)
        add(macro(d, 30, 12, MAXF, 18))
        add(macro(d, 30, 26, MAXF, 20))               -- doble salto alto y luego de lado
        add(macro(d, 30, 30, MAXF, 28))               -- el 2º salto en lo más alto: lo máximo que sube (3 casillas)
        add(macro(d, 30, 36, MAXF, 34))
        add(macro(d, 30, 0, MAXF, 28))
        -- (v2) el 2º salto EXACTO en lo más alto (cuadro 21): los 3 bloques justos — con el de antes (28) se quedaba
        -- a 2 px y en cumbre_cangrejo el bot no subía nunca a las plataformas: saltaba sin parar en el sitio
        add(macro(d, 30, 24, MAXF, 21))
        add(macro(d, 30, 32, MAXF, 21))
        -- (v2) saltos LARGOS: el 2º salto tarde, casi al volver a la altura de salida (huecos de 5 casillas: en
        -- cumbre_cangrejo es la única forma de pasar de los salientes a las plataformas). Son JUSTOS — en
        -- isla_flotante el bot falló uno y cayó fuera del grafo —, así que cuestan mucho: solo se usan si no hay otra ruta
        for _, at in ipairs({ 36, 41 }) do
            local m = macro(d, 30, 0, MAXF, at)
            PENALTY[m] = 400
            add(m)
        end
    end
    for _, hold in ipairs({ 6, 30 }) do
        add(macro(0, hold, 0, 0))
        add(macro(0, hold, 0, 0, 18))
    end
    add(macro(0, 30, 0, 0, 21))                       -- (v2) recto hacia arriba, lo máximo
    add(macro(0, 0, 0, 0, nil, 'drop'))
    return MACROS
end

local function rle(bits, n)
    local out, last, cnt = {}, nil, 0
    for i = 1, n do
        if bits[i] == last then cnt = cnt + 1
        else
            if last then out[#out + 1] = { last, cnt } end
            last, cnt = bits[i], 1
        end
    end
    if last then out[#out + 1] = { last, cnt } end
    return out
end

-- bits del fotograma f (1..) de una arista grabada
function BotNav.bitsAt(edge, f)
    local k = 0
    for _, run in ipairs(edge.seq) do
        k = k + run[2]
        if f <= k then return run[1] end
    end
    return 0
end

-- ── Nodos ─────────────────────────────────────────────────────────────────────
local function nodeId(c, r) return r * 4096 + c end

local function feetRow(pa)
    local ob = pa:getOuterBounds()
    return math.floor((ob.y + ob.h - 2) / TILE_PX) + 1
end

local function cellNode(g, c, r)
    if g.nodes[nodeId(c, r)] then return nodeId(c, r) end
    for _, dc in ipairs(SIDES) do
        if g.nodes[nodeId(c + dc, r)] then return nodeId(c + dc, r) end
    end
    return nil
end
function BotNav.nodeAt(g, x, y, h)
    local c = math.floor(x / TILE_PX) + 1
    local r = math.floor((y + (h or 0) / 2 - 2) / TILE_PX) + 1
    local id = cellNode(g, c, r)
    -- (de pie en un cuerpo que se mueve, justo al cambiar de fila: quien va encima lo sigue un paso después — se
    -- mueve con él en su update siguiente — y caía en el nodo de la fila de antes, que ya no vale: el bot "salía" de
    -- la zona por la cornisa para volver a entrar. El de la fila de al lado que SÍ vale ahora)
    if g.bodyNodes and g.bodyNodes[1] then
        local n = id and g.nodes[id]
        if not n or (n.body and not n.live) then
            for _, dr in ipairs(SIDES) do
                local alt = cellNode(g, c, r + dr)
                if alt and g.nodes[alt].body and g.nodes[alt].live then return alt end
            end
        end
    end
    return id
end

-- ── Cuerpos que se mueven ─────────────────────────────────────────────────────
-- Qué cuerpo es (estable entre la construcción y la partida: tipo y casilla de su colocación + qué pieza)
local function bodyKey(owner, i)
    return ('%s@%d,%d#%d'):format(tostring(owner.typeName), owner.col or 0, owner.row or 0, i)
end
-- Los cuerpos que se mueven de una lista de entidades: { {key, body, owner} }
local function movingBodies(ents)
    local out = {}
    for _, e in ipairs(ents or {}) do
        if e.alive ~= false then
            if e.solidFull and e.moves then out[#out + 1] = { key = bodyKey(e, 0), body = e, owner = e } end
            if e.bodyParts then
                for i, p in ipairs(e:bodyParts()) do
                    if p.moves and p.alive ~= false then out[#out + 1] = { key = bodyKey(e, i), body = p, owner = e } end
                end
            end
        end
    end
    return out
end
BotNav._movingBodies = movingBodies

-- La fila en que nodeAt pone a quien está de pie en una cara a la altura `y` (nodeAt mira pa.y + h/2: los pies menos
-- el desfase de la caja del jugador; en el suelo de casillas da igual, en una cara a media casilla no)
local YOFF
local function rowOfTop(y)
    if not YOFF then
        local PlayerAdventure = require 'src/player/PlayerAdventure'
        local p = PlayerAdventure:new(0, 0)
        p.moveK = 1                    -- (los bots van a 240 siempre: los grafos guardados se hicieron así)
        local ob = p:getOuterBounds()
        YOFF = (ob.y + ob.h) - (p.y + ob.h / 2)
    end
    return math.floor((y - YOFF - 2) / TILE_PX) + 1
end

-- La clave de un cuerpo de level.solidBodies (se guarda en él)
local function keyOfLive(o)
    if o._navKey then return o._navKey end
    if o.owner and o.owner.bodyParts then
        for i, p in ipairs(o.owner:bodyParts()) do if p == o then o._navKey = bodyKey(o.owner, i) end end
    else o._navKey = bodyKey(o, 0) end
    return o._navKey
end

-- Pone al día los nodos de cuerpo: dónde están ahora (x / y siguen al cuerpo) y si valen (su cara en su fila)
local TRB = {}
function BotNav.track(g, level)
    if not g.bodyNodes then
        g.bodyNodes = {}
        for id, n in pairs(g.nodes) do if n.body then g.bodyNodes[#g.bodyNodes + 1] = n; n.x0, n.y0 = n.x, n.y end end
    end
    if #g.bodyNodes == 0 then return end
    local live = {}
    for _, o in ipairs(level.solidBodies or {}) do
        if o.moves and o.alive ~= false then live[keyOfLive(o)] = o end
    end
    for _, n in ipairs(g.bodyNodes) do
        local o = live[n.body]
        if o then
            local b = o:getOuterBounds(TRB)
            n.x, n.y = n.x0 + (b.x - n.bx), (n.y0 or 0) + (b.y - n.top)
            n.live = rowOfTop(b.y) == n.r
        else n.live = false end
    end
end

function BotNav.standable(g, n, level)
    if n.body then return n.live == true end
    if n.static then return true end                       -- (en una cinta transportadora: siempre)
    return level:isStandable(n.c, n.r)
end

-- ── Construcción (física real) ────────────────────────────────────────────────
-- Bloques ON/OFF (switchBlock): el grafo se hace con todos ACTIVOS y con todos INACTIVOS y se juntan (el
-- bot no sabe en qué estado estarán; si una arista no vale ahora, se atasca, la penaliza y replanea)
local function switchCells(level)
    local TileTypes = require 'src/world/tiles/TileTypes'
    local TileCodec = require 'src/world/tiles/TileCodec'
    local out = {}
    for r = 1, level.tileH do
        for c = 1, level.tileW do
            local raw = level:getRaw(c, r)
            local def = TileTypes.get(TileCodec.id(raw))
            if def and def.switchBlock then out[#out + 1] = { c, r, raw, def } end
        end
    end
    return out
end

local function setSwitches(level, cells, active)
    local TileTypes = require 'src/world/tiles/TileTypes'
    local TileCodec = require 'src/world/tiles/TileCodec'
    for _, k in ipairs(cells) do
        local c, r, raw, def = k[1], k[2], k[3], k[4]
        local want = (def.switchBlock.active == active) and def or TileTypes.byName[def.switchBlock.other]
        local _, wet, spikes = TileCodec.decode(raw)
        level.tiles[r][c] = TileCodec.encode(want.id, wet, spikes)
    end
end

BotNav._switchCells, BotNav._setSwitches = switchCells, setSwitches

function BotNav.build(level, opts)
    local cells = switchCells(level)
    if #cells == 0 then return BotNav.buildPoses(level, opts) end
    setSwitches(level, cells, true)
    local a = BotNav.buildPoses(level, opts)
    setSwitches(level, cells, false)
    local b = BotNav.buildPoses(level, opts)
    for _, k in ipairs(cells) do level.tiles[k[2]][k[1]] = k[3] end
    a.sig = BotNav.signature(level)
    for id, n in pairs(b.nodes) do a.nodes[id] = a.nodes[id] or n end
    for id, list in pairs(b.edges) do
        local mine = a.edges[id] or {}
        a.edges[id] = mine
        for _, e in ipairs(list) do
            local found
            for _, f in ipairs(mine) do if f.to == e.to then found = f end end
            if not found then mine[#mine + 1] = e elseif e.cost < found.cost then found.cost, found.seq, found.walk = e.cost, e.seq, e.walk end
        end
    end
    a.stats.nodes, a.stats.steps = a.stats.nodes + b.stats.nodes, a.stats.steps + b.stats.steps
    return a
end

-- Con CUERPOS QUE SE MUEVEN: una pasada por POSE (las de `navPoses()` de su dueño; la primera, la de reposo, es el
-- grafo de siempre) y de las demás solo se toman los nodos de cuerpo NUEVOS (filas que el cuerpo no tenía) y sus
-- aristas. Sin cuerpos que se muevan, como siempre (el mismo grafo).
function BotNav.buildPoses(level, opts)
    local Entities = require 'src/world/entities/Entities'
    local ents = {}
    for _, pl in ipairs(level.entities or {}) do
        local ok, e = pcall(Entities.create, pl)
        if ok and e then ents[#ents + 1] = e end
    end
    if #movingBodies(ents) == 0 then return BotNav.buildOne(level, opts) end
    local posers, passes = {}, 1
    for _, e in ipairs(ents) do
        if e.navPoses and e.navPose then
            local list = e:navPoses()
            if list and #list > 0 then posers[#posers + 1] = { e = e, poses = list }; passes = math.max(passes, #list) end
        end
    end
    local function pose(i) for _, p in ipairs(posers) do p.e:navPose(p.poses[math.min(i, #p.poses)]) end end
    pose(1)
    local g = BotNav.buildOne(level, opts, ents)
    for i = 2, passes do
        pose(i)
        local gi = BotNav.buildOne(level, opts, ents, true)
        local fresh = {}
        for id, n in pairs(gi.nodes) do
            if n.body and n.y and not g.nodes[id] then g.nodes[id], fresh[id] = n, true; g.stats.nodes = g.stats.nodes + 1 end
        end
        local function usable(id) return fresh[id] or (g.nodes[id] ~= nil and not g.nodes[id].body) end
        for from, list in pairs(gi.edges) do
            if usable(from) then
                for _, e in ipairs(list) do
                    if (fresh[from] or fresh[e.to]) and usable(e.to) then
                        local mine = g.edges[from] or {}
                        g.edges[from] = mine
                        local found
                        for _, f in ipairs(mine) do if f.to == e.to then found = f end end
                        if not found then mine[#mine + 1] = e elseif e.cost < found.cost then found.cost, found.seq, found.walk = e.cost, e.seq, e.walk end
                    end
                end
            end
        end
        g.stats.steps = g.stats.steps + gi.stats.steps
    end
    pose(1)
    return g
end

-- ents: las entidades ya creadas (buildPoses; si no, se crean aquí). nearOnly: solo se graban movimientos desde los
-- nodos de cuerpo y las casillas cerca de un cuerpo que se mueve (las demás pasadas de buildPoses)
local NEAR = 9                 -- casillas
function BotNav.buildOne(level, opts, ents, nearOnly)
    opts = opts or {}
    local PlayerAdventure = require 'src/player/PlayerAdventure'
    local stub = P.newInputStub()
    local realInput, realSound = Input, Sound
    Sound = setmetatable({}, { __index = function() return function() end end })
    Input = stub
    local g = { version = BotNav.VERSION, sig = BotNav.signature(level), nodes = {}, edges = {} }
    -- (el nivel NO cambia mientras se simula: ni bloques rotos ni Activadores pulsados por los saltos de prueba)
    local canBreak = level.canBreak
    level.canBreak = false
    for r = 2, level.tileH - 1 do
        for c = 2, level.tileW - 1 do
            if level:isStandable(c, r) then
                g.nodes[nodeId(c, r)] = { c = c, r = r, x = (c - 0.5) * TILE_PX }
            end
        end
    end
    local pa = PlayerAdventure:new(0, 0)
    pa.moveK = 1                       -- (los bots van a 240 siempre: los grafos guardados se hicieron así)
    level.players = { pa }
    -- objetos SÓLIDOS del nivel (trampolines, morteros): con sus caras de rebote. Un trampolín siempre "listo"
    -- (se pregunta su interact, sin gastarlo); en la partida, si está recargando, la arista falla y se descarta
    local Entities = require 'src/world/entities/Entities'
    local bodies = {}
    local created = ents
    if not created then
        created = {}
        for _, pl in ipairs(level.entities or {}) do
            local ok, e = pcall(Entities.create, pl)
            if ok and e then created[#created + 1] = e end
        end
    end
    for _, e in ipairs(created) do
        if e.wantsLevel then e.levelRef = level end
        if e.solidFull then bodies[#bodies + 1] = e end
    end
    -- (lo nuevo de 2026-12, para que el bot lo sepa — el usuario —: las CINTAS TRANSPORTADORAS son suelo con su
    -- velocidad — piezas quietas con `surfaceVx` — y lo que EMPUJA — las corrientes de burbujas, el viento — cuenta en
    -- la física con la que se graban los movimientos; las zonas de gravedad ya cuentan solas: son del nivel)
    local statics = {}
    for _, e in ipairs(created) do
        if e.bodyParts and e.alive ~= false then
            for _, p in ipairs(e:bodyParts()) do
                if p.surfaceVx ~= nil and not p.moves and p.alive ~= false then
                    p.surfaceVx = e.surfaceSpeed and e:surfaceSpeed() or 0
                    statics[#statics + 1] = p
                end
            end
        end
    end
    level.pushers = require('src/world/systems/Push').collect(created)
    -- (y las PIEZAS que se mueven — los platillos de la Balanza —, en su pose: se pisan como en la partida)
    local moving = movingBodies(ents)
    local all = {}
    for _, e in ipairs(bodies) do all[#all + 1] = e end
    for _, mb in ipairs(moving) do if mb.body ~= mb.owner then all[#all + 1] = mb.body end end
    for _, p in ipairs(statics) do all[#all + 1] = p end
    level.solidBodies = all
    -- Las casillas OCUPADAS por un objeto sólido (un mortero, un trampolín) no son sitios donde estar ni por donde
    -- andar: el bot se quedaba empujando contra el mortero (cantera_real)
    for id, n in pairs(g.nodes) do
        local cy = (n.r - 0.5) * TILE_PX
        for _, e in ipairs(bodies) do
            local ok, ob = pcall(e.getOuterBounds, e)
            if ok and ob and n.x > ob.x - 10 and n.x < ob.x + ob.w + 10 and cy > ob.y - 4 and cy < ob.y + ob.h + 4 then
                g.nodes[id] = nil
                break
            end
        end
    end
    -- la cara de arriba de cada cuerpo que se mueve: nodos (en las casillas que cubre, en la fila de sus pies)
    local near = {}
    for _, mb in ipairs(moving) do
        local b = mb.body:getOuterBounds()
        local r = rowOfTop(b.y)
        for c = math.floor(b.x / TILE_PX) + 1, math.floor((b.x + b.w) / TILE_PX) + 1 do
            local x, id = (c - 0.5) * TILE_PX, nodeId(c, r)
            if x >= b.x + 8 and x <= b.x + b.w - 8 and not g.nodes[id] and r >= 2 and r <= level.tileH - 1
               and level:getDef(c, r).collision ~= 'solid' then
                g.nodes[id] = { c = c, r = r, x = x, body = mb.key, top = b.y, bx = b.x }
            end
        end
        near[#near + 1] = { b.x / TILE_PX - NEAR, (b.x + b.w) / TILE_PX + NEAR, b.y / TILE_PX - NEAR, b.y / TILE_PX + NEAR }
    end
    -- la cara de arriba de cada cinta: nodos QUIETOS (`static`: siempre se puede estar; en la diagonal, en su línea)
    for _, p in ipairs(statics) do
        local b = p:getOuterBounds()
        for c = math.floor(b.x / TILE_PX) + 1, math.floor((b.x + b.w - 1) / TILE_PX) + 1 do
            local x = (c - 0.5) * TILE_PX
            if x >= b.x + 8 and x <= b.x + b.w - 8 then
                local top = p.topAt and math.min(p:topAt(x - 16), p:topAt(x + 16)) or b.y
                local r = rowOfTop(top)
                local id = nodeId(c, r)
                if not g.nodes[id] and r >= 2 and r <= level.tileH - 1 and level:getDef(c, r).collision ~= 'solid' then
                    g.nodes[id] = { c = c, r = r, x = x, static = true, top = top }
                end
            end
        end
    end
    local function isNear(n)
        if n.body then return true end
        for _, q in ipairs(near) do
            if n.c >= q[1] and n.c <= q[2] + 1 and n.r >= q[3] and n.r <= q[4] + 1 then return true end
        end
        return false
    end
    local function step()
        pa:update(DT, level)
        for _, e in ipairs(bodies) do
            if e.interact then
                local res, vx, vy, jumps = e:interact(pa)
                if res == 'launch' then pa:launch(vx, vy, jumps) end
            end
        end
    end
    local h = pa:getOuterBounds().h
    local ob0 = pa:getOuterBounds()
    local feetOff = ob0.y + ob0.h - pa.y              -- (de pa.y a sus pies)
    local count, steps = 0, 0
    for id, n in pairs(g.nodes) do
      if nearOnly and not isNear(n) then
        -- (otra pose de buildPoses: lo lejos de los cuerpos ya está grabado en la primera)
      else
        -- estado de partida: quieto en el centro de su casilla, ya asentado
        -- (se deja caer desde un poco más arriba: empezar con la caja metida en el suelo lo atravesaba)
        -- (en un cuerpo: desde un poco por encima de su cara)
        pa.x, pa.y, pa.vx, pa.vy = n.x, (n.body or n.static) and (n.top - feetOff - 12) or ((n.r - 1) * TILE_PX - 12), 0, 0
        pa.onGround, pa.jumpsLeft, pa.dying, pa.alive = false, 2, false, true
        P.decodeInput(0, stub.state)
        -- (asentarse con las cintas QUIETAS: si no, la cinta se lo llevaba a otra casilla y el nodo se perdía; los
        -- movimientos se graban luego con ellas en marcha)
        for _, p in ipairs(statics) do p.surfaceVx0, p.surfaceVx = p.surfaceVx, 0 end
        for _ = 1, 40 do step() end
        for _, p in ipairs(statics) do p.surfaceVx = p.surfaceVx0 end
        local ob = pa:getOuterBounds()
        if pa.onGround and ((n.body or n.static) and rowOfTop(ob.y + ob.h) == n.r or (not n.body and not n.static and feetRow(pa) == n.r)) then
            n.y = pa.y
            local s0 = P.packOwnState(pa)
            local out = {}
            g.edges[id] = out
            -- caminar a la de al lado (sin simular: la ejecución lo corrige en bucle cerrado)
            for _, dc in ipairs(SIDES) do
                local to = nodeId(n.c + dc, n.r)
                if g.nodes[to] then out[#out + 1] = { to = to, cost = math.ceil(TILE_PX / ADV_MOVE_SPD * 60), walk = dc } end
            end
            -- movimientos grabados
            local best = {}
            -- un movimiento desde `dx` px del centro de la casilla → fotograma en que aterriza y dónde
            local function try(bits, dx)
                P.applyOwnState(s0, pa)
                pa.x = pa.x + dx
                pa.dying, pa.alive = false, true
                local air = false
                for f = 1, MAXF do
                    P.decodeInput(bits[f], stub.state)
                    step()
                    steps = steps + 1
                    if pa.dying or pa.alive == false or (pa.hurtT or 0) > 0 then return nil end
                    if not pa.onGround then air = true
                    elseif air and f > 3 then
                        return f, BotNav.nodeAt(g, pa.x, pa.y, h)
                    end
                end
            end
            for _, bits in ipairs(macros()) do
                local landed, to = try(bits, 0)
                if landed then
                    if to and to ~= id then
                        local cost = landed + 6 + (PENALTY[bits] or 0)
                        if not best[to] or cost < best[to].cost then
                            best[to] = { to = to, cost = cost, seq = rle(bits, landed) }
                        end
                    end
                end
            end
            for _, e in pairs(best) do out[#out + 1] = e end
            count = count + 1
        else
            g.nodes[id] = nil
        end
      end
    end
    for id, list in pairs(g.edges) do
        for i = #list, 1, -1 do if not g.nodes[list[i].to] then table.remove(list, i) end end
    end
    Input, Sound = realInput, realSound
    level.canBreak = canBreak
    level.solidBodies = nil
    g.stats = { nodes = count, steps = steps }
    return g
end

-- ── Archivo ───────────────────────────────────────────────────────────────────
function BotNav.encode(g)
    local nodes, edges = {}, {}
    for id, n in pairs(g.nodes) do
        nodes[#nodes + 1] = { id, n.c, n.r, math.floor(n.x), math.floor(n.y or 0) }
        if n.body then                                 -- (nodo de un cuerpo que se mueve: cuál y dónde estaba al grabarlo)
            local t = nodes[#nodes]
            t[6], t[7], t[8] = n.body, math.floor(n.top + 0.5), math.floor(n.bx + 0.5)
        elseif n.static then                           -- (nodo de una cinta transportadora)
            local t = nodes[#nodes]
            t[6], t[7], t[8], t[9] = 0, math.floor(n.top + 0.5), 0, 1
        end
    end
    for id, list in pairs(g.edges) do
        for _, e in ipairs(list) do edges[#edges + 1] = { id, e.to, e.cost, e.walk or 0, e.seq or 0 } end
    end
    table.sort(nodes, function(a, b) return a[1] < b[1] end)
    table.sort(edges, function(a, b) return a[1] < b[1] or (a[1] == b[1] and a[2] < b[2]) end)
    return json.encode({ version = g.version, sig = g.sig, nodes = nodes, edges = edges })
end

function BotNav.decode(text)
    local ok, d = pcall(json.decode, text)
    if not ok or type(d) ~= 'table' or d.version ~= BotNav.VERSION then return nil end
    local g = { version = d.version, sig = d.sig, nodes = {}, edges = {} }
    for _, n in ipairs(d.nodes) do
        local st = n[9] == 1
        g.nodes[n[1]] = { c = n[2], r = n[3], x = n[4], y = n[5], body = (not st) and n[6] or nil, top = n[7], bx = n[8], static = st or nil }
    end
    for _, e in ipairs(d.edges) do
        local list = g.edges[e[1]] or {}
        g.edges[e[1]] = list
        list[#list + 1] = { to = e[2], cost = e[3], walk = (e[4] ~= 0) and e[4] or nil, seq = (type(e[5]) == 'table') and e[5] or nil }
    end
    return g
end

function BotNav.load(name, level)
    local ok, text = pcall(love.filesystem.read, BotNav.DIR .. name .. '.json')
    if not ok or not text then return nil end
    local g = BotNav.decode(text)
    if g and level and g.sig ~= BotNav.signature(level) then g.stale = true end
    return g
end

-- ── Camino más corto (en fotogramas) a cualquiera de `goals` (set de ids) ────
function BotNav.path(g, from, goals, avoid, skip)
    if not from or not g.nodes[from] then return nil end
    if goals[from] then return {} end
    local dist, prev, prevE = { [from] = 0 }, {}, {}
    local open = { from }
    while #open > 0 do
        -- (pocos cientos de nodos: búsqueda lineal del mínimo, sin montículo)
        local bi, bd = 1, dist[open[1]]
        for i = 2, #open do if dist[open[i]] < bd then bi, bd = i, dist[open[i]] end end
        local u = table.remove(open, bi)
        if goals[u] then
            local list, v = {}, u
            while v ~= from do table.insert(list, 1, prevE[v]); v = prev[v] end
            return list, bd
        end
        for _, e in ipairs(g.edges[u] or {}) do
          if not (skip and skip(u, e)) then
            local nd = bd + e.cost + ((avoid and avoid[e.to]) or 0)
            if not dist[e.to] or nd < dist[e.to] then
                if not dist[e.to] then open[#open + 1] = e.to end
                dist[e.to], prev[e.to], prevE[e.to] = nd, u, e
            end
          end
        end
    end
    return nil
end

return BotNav
