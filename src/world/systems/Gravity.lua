-- src/world/systems/Gravity.lua
-- LA GRAVEDAD, en un solo sitio (2026-12-08, el usuario: centralizada, sin espaguetis; docs/gameplay/gravity.md).
-- Responde "¿cómo de fuerte tira la gravedad aquí?" para cualquier punto del nivel: ADV_GRAVITY × el multiplicador de
-- las ZONAS DE GRAVEDAD que lo contienen (`level.gravityZones`, datos del nivel: iguales en un jugador, en el servidor
-- y en la predicción del cliente, sin nada en las instantáneas). Sin zonas, k = 1 y todo cae como siempre.
--
-- Quién la usa:
--   * el jugador (PlayerAdventure._update: × la del líquido en el que está)
--   * toda entidad que cae: Entity:gravity(level) / Entity:applyGravity(level, dt, cap, mult, dir) (la base), también
--     las fórmulas de los saltos (leap, ram, el Saltarín, la Piraña, el Gloomy…: e:gravity(level))
--   * NO los jefes ni sus ataques (el usuario): siguen con ADV_GRAVITY (Entity:gravity lo decide por `def.boss`)
-- Solo simulación: nada de dibujo ni de sonido aquí.
local Gravity = {}

Gravity.LOW          = 0.5     -- zona baja: todo cae más despacio y salta más (~3 casillas con un salto)
Gravity.HIGH         = 1.33    -- zona alta: un salto sube un bloque, pero justo (el usuario; ~72 px de 96)
Gravity.LOW_FALL_MAX = 520     -- px/s: lo más rápido que cae cualquier cuerpo dentro de una zona baja

-- Multiplicador en (x, y): el producto de las zonas que contienen el punto (1 = ninguna)
function Gravity.k(level, x, y)
    local zs = level and level.gravityZones
    if not zs or not zs[1] or not x or not y then return 1 end
    local k = 1
    for i = 1, #zs do
        local z = zs[i]
        if x >= z.x0 and x < z.x1 and y >= z.y0 and y < z.y1 then k = k * z.k end
    end
    return k
end

-- La gravedad (px/s²) en (x, y)
function Gravity.g(level, x, y) return ADV_GRAVITY * Gravity.k(level, x, y) end

-- La velocidad máxima de caída con el multiplicador k: la de siempre (`cap`, nil = sin tope) salvo en gravedad baja,
-- donde nunca pasa de LOW_FALL_MAX (cae flotando)
function Gravity.fallMax(cap, k)
    if (k or 1) >= 1 then return cap end
    return math.min(cap or math.huge, Gravity.LOW_FALL_MAX)
end

-- ── Las zonas (datos del nivel) ──────────────────────────────────────────────
local function num(v, d) v = tonumber(v); return v and math.floor(v) or d end

-- Una colocación 'gravityzone' → { x0, y0, x1, y1 (px), k, kind }: la casilla de la entidad es la esquina de arriba a
-- la izquierda y `corner` la de abajo a la derecha (como la Ventisca); `power` > 0 sustituye al del tipo
function Gravity.fromPlacement(pl)
    local p = pl.props or {}
    local cr = type(p.corner) == 'table' and p.corner or {}
    local c0, c1 = math.min(pl.col, num(cr.col, pl.col)), math.max(pl.col, num(cr.col, pl.col))
    local r0, r1 = math.min(pl.row, num(cr.row, pl.row)), math.max(pl.row, num(cr.row, pl.row))
    local T = TILE_PX
    local kind = (p.kind == 'high') and 'high' or 'low'
    local power = tonumber(p.power) or 0
    local k = power > 0 and power or (kind == 'high' and Gravity.HIGH or Gravity.LOW)
    return { x0 = (c0 - 1) * T, y0 = (r0 - 1) * T, x1 = c1 * T, y1 = r1 * T, k = k, kind = kind }
end

-- Las zonas de un nivel, de sus colocaciones (Level.lua: un jugador, servidor y cliente igual); nil si no tiene
function Gravity.build(placements)
    local out
    for _, pl in ipairs(placements or {}) do
        if pl.type == 'gravityzone' then
            out = out or {}
            out[#out + 1] = Gravity.fromPlacement(pl)
        end
    end
    return out
end

-- La zona (la primera) que contiene el punto, o nil (el sonido de dentro: src/audio/GravityAudio.lua)
function Gravity.zoneAt(level, x, y)
    for _, z in ipairs(level and level.gravityZones or {}) do
        if x >= z.x0 and x < z.x1 and y >= z.y0 and y < z.y1 then return z end
    end
end

-- ── Dibujo (solo en render) ───────────────────────────────────────────────────
local imgs = {}
local function img(path)
    if imgs[path] == nil then
        imgs[path] = love.filesystem.getInfo(path) and love.graphics.newImage(path) or false
        if imgs[path] then imgs[path]:setFilter('nearest', 'nearest') end
    end
    return imgs[path] or nil
end
local DIR = 'assets/images/mechanisms/gravity/'

-- Icono del editor (16x16 de arte escalado a `s` px)
function Gravity.drawIcon(kind, x, y, s)
    local im = img(DIR .. ((kind == 'high') and 'high' or 'low') .. '-icon.png')
    if not im then return end
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(im, math.floor(x), math.floor(y), 0, s / 16, s / 16)
end

return Gravity
