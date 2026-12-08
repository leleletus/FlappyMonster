-- LA CINTA TRANSPORTADORA (2026-12-08, el usuario; docs/design/new-objects-2026-12.md § 6, docs/gameplay/carry-and-push.md):
-- una cinta mecánica con las placas girando alrededor de los engranajes que LLEVA lo que está de pie encima (jugadores,
-- enemigos, objetos; los jefes no: Entity:canRideBelt). Se coloca en un extremo y se arrastra el otro (`corner`):
--   * PLANA (`flat`): una fila de casillas; `dir` 1 = hacia la derecha, -1 = hacia la izquierda.
--   * DIAGONAL (`diag`) a 45°, como una ESCALERA MECÁNICA (el usuario: el juego no tiene rampas): UNA pieza RAMPA
--     (`topAt(x)`: su cara de arriba en cada x, de un solo sentido) que sube hacia el lado del otro extremo; `dir` 1 =
--     sube, -1 = baja. Solo existe aquí: PlayerCollision apoya al jugador en su línea, Level:bodyAt la da sólida solo
--     por debajo de ella (las entidades) y StepUp / Carry no la cuentan. (La primera versión, una escalera de peldaños
--     de 16 px, atascaba al jugador entre dos peldaños al bajar: es más ancho que uno.)
-- Lo sólido son PIEZAS (bodyParts: como los platillos de la Balanza) con la velocidad de su superficie `surfaceVx`
-- (px/s): el jugador la suma a lo que le mueve el cuerpo que pisa (PlayerAdventure, `standBody`) — un jugador, el
-- servidor y la predicción del cliente, igual —; a las entidades las mueve la cinta en su paso (un jugador y el servidor).
-- Los Activadores ON/OFF conectados (`activatable`, prop `id`, herramienta Conectar del editor) la INVIERTEN (el
-- usuario): va al revés mientras su señal no sea la del principio del nivel. Red: el sentido en su netPack.
local Entity = require 'src/world/entities/base/Entity'

local Conv = Entity.extend(Entity, { debugColor = { 0.7, 0.7, 0.75 },
    hitbox = { outerW = 1, outerH = 1, innerW = 1, innerH = 1 } })

local T = TILE_PX
local FEET = 3                  -- px de margen: los pies en la cara de arriba de una pieza
Conv.THICK = T                  -- px: el grueso (en vertical) de la cinta diagonal, como la plana
Conv.wantsLevel = true
function Conv.sizePx() return T, T end

local function sgn(v) return (v > 0 and 1) or (v < 0 and -1) or 0 end
local function num(v, d) v = tonumber(v); return v and math.floor(v) or d end

-- La forma desde la colocación: { kind, tiles = { {c, r}, ... } (de abajo a arriba en la diagonal), ux (hacia dónde
-- sube la diagonal: 1 derecha, -1 izquierda), c0, c1, row (la plana) }
function Conv.shape(col, row, props)
    local p = props or {}
    local cr = type(p.corner) == 'table' and p.corner or { col = col + 5, row = row }
    local cc, rr = num(cr.col, col), num(cr.row, row)
    local dc, dr = cc - col, rr - row
    -- (`auto`, por defecto: la forma sale de dónde se arrastra el otro extremo — otra fila = diagonal —; el usuario)
    local diag = p.kind == 'diag' or ((p.kind == nil or p.kind == 'auto') and dr ~= 0)
    local sh = { kind = diag and 'diag' or 'flat', tiles = {} }
    if not diag then
        sh.c0, sh.c1, sh.row = math.min(col, cc), math.max(col, cc), row
        for c = sh.c0, sh.c1 do sh.tiles[#sh.tiles + 1] = { c, row } end
        return sh
    end
    local n = math.max(math.abs(dc), math.abs(dr)) + 1
    local sx, sy = sgn(dc) ~= 0 and sgn(dc) or 1, sgn(dr) ~= 0 and sgn(dr) or -1
    -- (de abajo a arriba: si el otro extremo está más abajo, se empieza por él)
    local bc, br = col, row
    if sy > 0 then bc, br, sx = col + (n - 1) * sx, row + (n - 1), -sx end
    sh.ux = sx
    for i = 0, n - 1 do sh.tiles[#sh.tiles + 1] = { bc + i * sx, br - i } end
    return sh
end

-- Una pieza sólida (caja en px); `surfaceVx` lo pone la cinta cada paso
local function partBounds(p, out)
    out = out or {}
    out.x, out.y, out.w, out.h = p.bx, p.by, p.bw, p.bh
    return out
end
local function newPart(self, x, y, w, h)
    return { bx = x, by = y, bw = w, bh = h, getOuterBounds = partBounds, solidFull = true, alive = true,
             owner = self, belt = self, surfaceVx = 0 }
end

function Conv:init()
    self.moving, self.flying, self.vx, self.vy = false, true, 0, 0
    self.state, self.deadTimer = 'idle', 0
    self.flip = false
    local sh = Conv.shape(self.col, self.row, self.props)
    self.shapeInfo = sh
    self.parts = {}
    if sh.kind == 'flat' then
        self.parts[1] = newPart(self, (sh.c0 - 1) * T, (sh.row - 1) * T, (sh.c1 - sh.c0 + 1) * T, T)
    else
        -- una BANDA INCLINADA (el usuario: la misma cinta, inclinada; sólida por todas partes): su cara de arriba va de
        -- la esquina de abajo de la primera casilla (su borde del lado contrario a la subida) a la de arriba de la
        -- última; su parte de abajo, THICK px más abajo. Sólida entre las dos líneas; los extremos, de canto
        local n, lo = #sh.tiles, sh.tiles[1]
        local xLow = (sh.ux > 0) and ((lo[1] - 1) * T) or (lo[1] * T)          -- (donde la línea está más abajo)
        local yLow = lo[2] * T
        local x0 = (sh.ux > 0) and xLow or (xLow - n * T)
        local part = newPart(self, x0, yLow - n * T, n * T, n * T + Conv.THICK)
        part.ramp = true
        local ux = sh.ux
        part.topAt = function(_, x)
            local d = math.max(0, math.min(n * T, (x - xLow) * ux))
            return yLow - d
        end
        part.bottomAt = function(p, x) return p:topAt(x) + Conv.THICK end
        self.parts[1] = part
        sh.xLow, sh.yLow, sh.n = xLow, yLow, n
    end
    -- (su sitio para el editor y la red: el centro de la primera casilla)
    local t1 = sh.tiles[1]
    self.x, self.y = (t1[1] - 0.5) * T, (t1[2] - 0.5) * T
end

function Conv:bodyParts() return self.parts end
function Conv:canBeStomped() return false end
function Conv:canBeKnocked() return false end
function Conv:canBePushed() return false end
function Conv:canFreeze() return false end
function Conv:canRideBelt() return false end
function Conv:isObstacle() return false end
function Conv:isGhost() return true end            -- (lo sólido son sus piezas)
function Conv:interact() return nil end
function Conv:onBlastHit() end

-- La velocidad de lado de su superficie (px/s): sentido × invertida por sus Activadores × su lado de subida
function Conv:surfaceSpeed()
    local d = (self.props.dir or 1) >= 0 and 1 or -1
    if self.flip then d = -d end
    local v = d * (self.props.speed or 128)
    if self.shapeInfo.kind == 'diag' then v = v * self.shapeInfo.ux end
    return v
end

-- La cara de arriba de la pieza bajo `e`: en la rampa, el punto más alto bajo sus pies (como el jugador)
local function topUnder(p, x, hw)
    if not p.topAt then return p.by end
    return math.min(p:topAt(x - hw + 2), p:topAt(x + hw - 2))
end

-- ¿Lleva a `e`? (con los pies en la cara de arriba de alguna pieza; ni ella, ni un jefe, ni lo cargado)
local RB = {}                    -- (la caja de quien se mira: una tabla para todas, sin basura cada paso)
function Conv:rides(e)
    if e == self or not e.alive or e.state == 'carried' or e.carriedBy or e.flying then return false end
    if e.canRideBelt and not e:canRideBelt() then return false end
    local b = e:getOuterBounds(RB)
    local feet = b.y + b.h
    for _, p in ipairs(self.parts) do
        local top = topUnder(p, e.x, b.w / 2)
        if math.abs(feet - top) <= (p.topAt and FEET + 6 or FEET) and b.x < p.bx + p.bw and b.x + b.w > p.bx then return p end
    end
    return false
end

-- Lleva a las entidades que están encima: de lado; subiendo la escalera, además, hacia arriba un peldaño a la vez
function Conv:carry(level, dt)
    local v = self:surfaceSpeed()
    if v == 0 then return end
    local dx = v * dt
    -- (antes de nada, lo que está cerca de su caja — la revisión: cada cinta miraba cada entidad, cada paso —)
    local bb = self.bbox
    if not bb then bb = { self:netBounds() }; self.bbox = bb end
    local x0, y0, x1, y1 = bb[1] - 2 * T, bb[2] - 3 * T, bb[3] + 2 * T, bb[4] + T
    for _, e in ipairs(level.liveEntities or {}) do
        local ex, ey = e.x or 0, e.y or 0
        local p = ex > x0 and ex < x1 and ey > y0 and ey < y1 and e ~= self and e.def and self:rides(e)
        if p then
            local vx, f, g = e.vx, e.facing, e.onGround
            if p.topAt then
                -- en la rampa: primero a la altura de la línea donde va a estar (sin pasar por un techo), luego de lado
                local hw, hh = e.outerW / 2, e.outerH / 2
                local ny = topUnder(p, e.x + dx, hw) - hh
                if ny < e.y then e:moveAndCollide(level, 0, ny - e.y) end
                e:moveAndCollide(level, dx, 0)
                local ty = topUnder(p, e.x, hw) - hh
                if ty > e.y then e.y = ty end                                    -- (bajando: pegado a la línea)
            else
                e:moveAndCollide(level, dx, 0)
            end
            e.vx, e.facing, e.onGround = vx, f, g
        end
    end
end

-- Invertida mientras la señal de sus Activadores no sea la del principio (solo si tiene alguno conectado). La señal sale
-- de los bloques del nivel: el servidor / un jugador y también el cliente (sus bloques le llegan por eventos, antes
-- que la instantánea)
function Conv:readSignal(level)
    if level.links and level.links[1] then
        local sig = level:signal(self.props.id or 1)
        if self.sig0 == nil then self.sig0 = sig end
        self.flip = sig ~= self.sig0
    end
    local v = self:surfaceSpeed()
    for _, p in ipairs(self.parts) do p.surfaceVx = v end
end

function Conv:updateCustom(dt, level)
    self.levelRef = level
    self:readSignal(level)
    self:carry(level, dt)
    return true
end

-- En el cliente online, cada fotograma (OnlineAdventureState): el sentido lo dice el SERVIDOR (netApply / netRest) y el
-- cliente solo se ADELANTA a los cambios de sus bloques (el evento del Activador llega antes que la instantánea: al
-- invertirse, la corrección era de ~40 px; el usuario). Solo los cambios: quien vuelve a entrar tiene los bloques del
-- principio y lo de antes ya se lo dice el servidor (la revisión). Tras adelantarse, CLIENT_HOLD s sin hacer caso a
-- las instantáneas que aún no lo saben
local CLIENT_HOLD = 0.5
function Conv:clientStep(level)
    if level.links and level.links[1] then
        local sig = level:signal(self.props.id or 1)
        if self.cSig == nil then self.cSig = sig end
        if sig ~= self.cSig then
            self.cSig, self.flip = sig, not self.flip
            self.cHoldUntil = love.timer.getTime() + CLIENT_HOLD
        end
    end
    local v = self:surfaceSpeed()
    for _, p in ipairs(self.parts) do p.surfaceVx = v end
end
local function clientHolds(self) return self.cHoldUntil and love.timer.getTime() < self.cHoldUntil end

-- ── Red: el sentido (invertida o no) ────────────────────────────────────────────
function Conv:netAtRest() return not self.flip end
function Conv:netRest()
    if clientHolds(self) then return end
    self.flip = false
    local v = self:surfaceSpeed()
    for _, p in ipairs(self.parts) do p.surfaceVx = v end
end
function Conv:netPack() return { self.flip and 1 or 0 } end
function Conv:netApply(a, b)
    if not clientHolds(self) then self.flip = (b[1] or 0) == 1 end
    local v = self:surfaceSpeed()
    for _, p in ipairs(self.parts) do p.surfaceVx = v end
end

-- La caja de todas sus piezas (la revisión: medida desde su primera casilla, una cinta larga no le llegaba a quien
-- estaba en la otra punta — server/srv/broadcast.lua y la vuelta al reposo del cliente miran esto —)
function Conv:netBounds()
    local x0, y0, x1, y1 = math.huge, math.huge, -math.huge, -math.huge
    for _, p in ipairs(self.parts) do
        x0, y0 = math.min(x0, p.bx), math.min(y0, p.by)
        x1, y1 = math.max(x1, p.bx + p.bw), math.max(y1, p.by + p.bh)
    end
    return x0, y0, x1, y1
end

function Conv:debugBoxes()
    local out = {}
    for _, p in ipairs(self.parts) do out[#out + 1] = { x = p.bx, y = p.by, w = p.bw, h = p.bh, kind = 'area' } end
    return out
end

-- ── Dibujo (las placas avanzan con su velocidad; solo dibujo) ─────────────────────
local S = GUMMY_SCALE
local sheets = {}
local function strip(name, w)
    if not sheets[name] then sheets[name] = require('src/fx/SpriteStrip').load('assets/images/mechanisms/conveyor/' .. name, w) end
    return sheets[name]
end
local flatQ = {}
local function flatImg()
    if not flatQ.img then
        flatQ.img = love.graphics.newImage('assets/images/mechanisms/conveyor/flat-Sheet.png')
        flatQ.img:setFilter('nearest', 'nearest')
        for row = 0, 2 do
            for f = 0, 3 do flatQ[row * 4 + f + 1] = love.graphics.newQuad(f * 16, row * 16, 16, 16, flatQ.img:getDimensions()) end
        end
    end
    return flatQ
end

-- El cuadro de las placas: avanzan 1 px de arte cada S px de su superficie (de 4 en 4: un ciclo)
function Conv:beltFrame()
    local v = (self.props.speed or 128) * ((self.props.dir or 1) >= 0 and 1 or -1) * (self.flip and -1 or 1)
    return math.floor(love.timer.getTime() * v / S) % 4
end

function Conv:render(camX, camY)
    local sh = self.shapeInfo
    if not sh then return end
    local f = self:beltFrame()
    love.graphics.setColor(1, 1, 1, 1)
    if sh.kind == 'flat' then
        local q = flatImg()
        local n = #sh.tiles
        for i, t in ipairs(sh.tiles) do
            local row = (i == 1) and 0 or ((i == n) and 2 or 1)
            local x, y = math.floor((t[1] - 1) * T - camX), math.floor((t[2] - 1) * T - camY)
            love.graphics.draw(q.img, q[row * 4 + f + 1], x, y, 0, S, S)
        end
        return
    end
    -- la DIAGONAL: la misma cinta inclinada (el usuario): un trozo de 16x32 por casilla (la banda baja una casilla
    -- más) y un engranaje en cada punta, en el centro de la banda
    local d, g = strip('diag-Sheet.png', 16), strip('gear-Sheet.png', 16)
    local ux = sh.ux
    for _, t in ipairs(sh.tiles) do
        local x, y = math.floor((t[1] - 1) * T - camX), math.floor((t[2] - 1) * T - camY)
        d:draw(f + 1, x + T / 2, y + T, 0, S * ux, S)
    end
    local half = Conv.THICK / 2
    g:draw(f + 1, math.floor(sh.xLow - camX), math.floor(sh.yLow + half - camY), 0, S, S)
    g:draw(f + 1, math.floor(sh.xLow + ux * sh.n * T - camX), math.floor(sh.yLow - sh.n * T + half - camY), 0, S, S)
end

-- El editor: la forma mientras se arrastra el otro extremo (el cuerpo lo dibuja `render`)
function Conv.drawEditorOverlay(props, cx, cy, zoom, ctx)
    if not ctx then return end
    local col = math.floor((cx + ctx.camX) / ctx.t) + 1
    local row = math.floor((cy + ctx.camY) / ctx.t) + 1
    local sh = Conv.shape(col, row, props)
    love.graphics.setColor(1, 0.75, 0.25, 0.9)
    love.graphics.setLineWidth(2 / zoom)
    for _, t in ipairs(sh.tiles) do
        love.graphics.rectangle('line', (t[1] - 1) * ctx.t - ctx.camX, (t[2] - 1) * ctx.t - ctx.camY, ctx.t, ctx.t)
    end
    love.graphics.setColor(1, 1, 1, 1)
end

local function drawIcon(x, y, s)
    local q = flatImg()
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(q.img, q[5], x, y, 0, s / 16, s / 16)
end

return {
    name = 'conveyor', label = 'Cinta transportadora', category = 'Mecanismos', class = Conv,
    description = 'Cinta que lleva lo que está encima (jugadores, enemigos, objetos; no a los jefes). Plana o en '
               .. 'diagonal a 45° como una escalera mecánica. Los Activadores ON/OFF conectados la invierten. Arrastra '
               .. 'el otro extremo para el largo.',
    hide = 'all', defaults = { movement = 'static' },
    activatable = true,
    props = {
        { key = 'corner', kind = 'point', label = 'Otro extremo', group = 'Cinta',
          default = function(d) return { col = (d.col or 1) + 5, row = d.row or 1 } end,
          help = 'Arrastra la cajita: en la misma fila, plana; en diagonal (tantas columnas como filas), escalera' },
        { key = 'kind', kind = 'enum', label = 'Forma', group = 'Cinta', default = 'auto',
          options = { { value = 'auto', label = 'Según el extremo' }, { value = 'flat', label = 'Plana' },
                      { value = 'diag', label = 'Diagonal (escalera)' } },
          help = 'Según el extremo: en la misma fila, plana; en otra fila, diagonal a 45°' },
        { key = 'dir', kind = 'enum', label = 'Sentido', group = 'Cinta', default = 1,
          options = { { value = 1, label = 'Derecha / sube' }, { value = -1, label = 'Izquierda / baja' } } },
        { key = 'speed', kind = 'number', label = 'Velocidad (px/s)', group = 'Cinta', default = 128, min = 32, max = 400, step = 8,
          help = '128 = 2 casillas por segundo (algo menos que andar: se puede ir en contra)' },
    },
    editor = { draw = drawIcon },
}
