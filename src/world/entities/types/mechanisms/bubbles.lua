-- CORRIENTES DE BURBUJAS (2026-12-07, el usuario — guiño a Minecraft —; docs/design/new-objects-2026-12.md § 2):
-- `bubbles_up` (Burbujas arriba) EMPUJA HACIA ARRIBA y al llegar a la superficie te saca un poco del agua; `bubbles_down`
-- (Burbujas abajo) TIRA HACIA EL FONDO (se sale nadando de lado; hacia arriba cuesta muchísimo). Se colocan en el fondo
-- de una piscina (la casilla de encima del suelo) y SOLO FUNCIONAN DENTRO DEL AGUA: la columna sube sola desde su base
-- hasta la SUPERFICIE (agua de casillas e inundaciones: Level:waterSurfaceAt; un bloque la corta; si el agua baja, baja
-- con ella). NINGUNA recarga oxígeno (el usuario: la de abajo es un peligro de verdad). Ancho 1-3 casillas, fuerza.
-- Afecta a TODO lo que tiene física: es un "soplador" de systems/Push (pushAt) que solo empuja donde hay agua, así va
-- igual en un jugador, en el servidor y en la predicción del cliente (sin red propia: todo sale del nivel y del agua).
-- Arte: assets/images/mechanisms/bubbles/ (tools/art/world/make_bubble_columns.py): up-base.png / down-base.png (16x6),
-- up-bubbles-Sheet.png / down-bubbles-Sheet.png (3 burbujas 4x4). Sonido (solo dibujo, cerca y en pantalla):
-- bubblesUp / bubblesDown (tools/sounds/props.py).
local Entity = require 'src/world/entities/base/Entity'

local Bub = Entity.extend(Entity, { debugColor = { 0.4, 0.85, 1 },
    hitbox = { outerW = 1, outerH = 0.25, innerW = 1, innerH = 0.25 } })

local S       = GUMMY_SCALE
local UP_V    = 950          -- px/s: la velocidad hacia la que lleva lo que sube (× power): asoma ~1 casilla fuera del agua
local UP_SHARP = 2.5         -- lo brusco (systems/Push)
local DOWN_V  = 1000         -- px/s (× power): con la aceleración de Push, nadar hacia arriba no le gana
local TOP_EVERY = 0.05       -- s: cada cuánto se vuelve a medir la superficie (sube y baja con las inundaciones)
local SND_EVERY = 0.55       -- s entre borboteos (cerca y en pantalla)

Bub.wantsLevel = true
function Bub.sizePx() return TILE_PX, TILE_PX / 4 end

function Bub:init()
    self.moving, self.flying, self.vx, self.vy = false, true, 0, 0
    self.width = math.max(1, math.min(3, math.floor(self.props.width or 1)))
    self.cellBottom = self.row * TILE_PX
    self.x = (self.col - 1 + self.width / 2) * TILE_PX
    self.y = self.cellBottom - TILE_PX / 8
    self.state, self.deadTimer = 'idle', 0
end
function Bub:canBeStomped() return false end
function Bub:canBeKnocked() return false end
function Bub:canFreeze() return false end
function Bub:isObstacle() return false end
function Bub:isGhost() return true end
function Bub:interact() return nil end
function Bub:updateCustom(dt, level)
    self.levelRef = level
    self._top, self._topAt, self._topLv = level:waterSurfaceAt(self.x, self.cellBottom - 4), love.timer.getTime(), level
    return true
end
function Bub:netAtRest() return true end
function Bub:netPack() return nil end
function Bub:netApply() end

-- La cara de arriba de la columna: la superficie del agua sobre su base (nil = en seco). Un jugador y el servidor la
-- miden en cada paso (updateCustom); el cliente, que no simula la entidad, cada TOP_EVERY s
function Bub:topY()
    local level = self.levelRef
    if not level then return nil end
    local now = love.timer.getTime()
    if self._topAt and now - self._topAt < TOP_EVERY and self._topLv == level then return self._top end
    self._topAt, self._topLv = now, level
    self._top = level:waterSurfaceAt(self.x, self.cellBottom - 4)
    return self._top
end

-- systems/Push: el agua que empuja en (x, y). Solo dentro de su ancho, entre la superficie y su base y en el agua
function Bub:pushAt(x, y, o)
    if math.abs(x - self.x) > self.width * TILE_PX / 2 then return nil end
    if y > self.cellBottom then return nil end
    local top = self:topY()
    if not top or y < top then return nil end
    if not self.levelRef:liquidAt(x, y) then return nil end
    local k = self.props.power or 1
    if self.dir < 0 then return 0, -UP_V * k, UP_SHARP end
    return 0, DOWN_V * k, 1
end

-- ── Dibujo (y el borboteo: solo dibujo, en el cliente) ───────────────────────
local imgs = {}
local function art(kind)
    if not imgs[kind] then
        local SpriteStrip = require 'src/fx/SpriteStrip'
        local D = 'assets/images/mechanisms/bubbles/'
        imgs[kind] = { base = SpriteStrip.load(D .. kind .. '-base.png', 16), bub = SpriteStrip.load(D .. kind .. '-bubbles-Sheet.png', 4) }
    end
    return imgs[kind]
end
-- Azar fijo por número (igual en todos los clientes)
local function hash(a, b)
    local v = math.sin(a * 12.9898 + b * 78.233) * 43758.5453
    return v - math.floor(v)
end

function Bub:render(camX, camY)
    local kind = self.dir < 0 and 'up' or 'down'
    local a = art(kind)
    local w = self.width * TILE_PX
    local x0 = self.x - w / 2
    love.graphics.setColor(1, 1, 1, 1)
    for i = 0, self.width - 1 do
        a.base:draw(1, math.floor(x0 + (i + 0.5) * TILE_PX - camX), math.floor(self.cellBottom - 3 * S - camY), 0, S, S)
    end
    local top = (not EDITOR_VIEW) and self:topY() or (self.cellBottom - 3 * TILE_PX)
    if not top then return end
    local h = self.cellBottom - 6 * S - top
    if h <= 4 then return end
    local t = love.timer.getTime()
    local n = math.floor(self.width * h / TILE_PX * 3) + 2
    local spd = 150 * (self.props.power or 1)
    for i = 1, n do
        local r1, r2, r3 = hash(i, self.col), hash(self.row, i), hash(i, i + self.col)
        local p = (r1 + t * spd / h) % 1                              -- 0..1 a lo largo de la columna
        if self.dir > 0 then p = 1 - p end                            -- (abajo: bajan)
        local by = self.cellBottom - 6 * S - p * h
        local sway = math.sin(t * (2 + r3 * 2) + i) * (self.dir < 0 and 4 or 10) * (0.4 + p)
        local bx = x0 + 6 + r2 * (w - 12) + sway
        local fr = 1 + math.floor(r3 * 3)
        local alpha = math.min(1, math.min(p, 1 - p) * 6)
        love.graphics.setColor(1, 1, 1, alpha)
        a.bub:draw(fr, math.floor(bx - camX), math.floor(by - camY), 0, S * 0.75, S * 0.75)
    end
    love.graphics.setColor(1, 1, 1, 1)
    -- el borboteo: cerca de la cámara y en pantalla (el sonido es local de cada cliente: no viaja)
    if not EDITOR_VIEW and Sound.playAt then
        local sx = self.x - camX
        if sx > -TILE_PX and sx < WINDOW_W + TILE_PX then
            self.sndT = (self.sndT or 0) - love.timer.getDelta()
            if self.sndT <= 0 then
                self.sndT = SND_EVERY * (0.8 + hash(self.col, math.floor(t)) * 0.4)
                Sound.playAt(self.dir < 0 and 'bubblesUp' or 'bubblesDown', self.x, (self.cellBottom + top) / 2)
            end
        end
    end
end

local Up   = Entity.extend(Bub, {}); Up.dir = -1
local Down = Entity.extend(Bub, { debugColor = { 0.2, 0.4, 0.8 } }); Down.dir = 1

local function props(group)
    return {
        { key = 'width', kind = 'int', label = 'Ancho (casillas)', group = group, default = 1, min = 1, max = 3, step = 1,
          help = 'Casillas de ancho hacia la derecha; el alto llega solo hasta la superficie del agua' },
        { key = 'power', kind = 'number', label = 'Fuerza', group = group, default = 1, min = 0.4, max = 2, step = 0.05 },
    }
end

return { {
    name = 'bubbles_up', label = 'Burbujas arriba', category = 'Mecanismos', class = Up,
    description = 'Corriente de burbujas que EMPUJA HACIA ARRIBA todo lo que hay dentro (solo bajo el agua) y en la '
               .. 'superficie lo saca un poco. Va del fondo a la superficie sola. No da oxígeno.',
    defaults = { movement = 'static' },
    props = props('Burbujas'),
    editor = { sprite = 'assets/images/mechanisms/bubbles/up-base.png' },
}, {
    name = 'bubbles_down', label = 'Burbujas abajo', category = 'Mecanismos', class = Down,
    description = 'Corriente de burbujas que TIRA HACIA EL FONDO todo lo que hay dentro (solo bajo el agua); se sale '
               .. 'nadando de lado. Va del fondo a la superficie sola. No da oxígeno.',
    defaults = { movement = 'static' },
    props = props('Burbujas'),
    editor = { sprite = 'assets/images/mechanisms/bubbles/down-base.png' },
} }
