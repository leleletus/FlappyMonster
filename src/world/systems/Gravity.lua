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
Gravity.LOW_FALL_MAX = 520     -- px/s: hasta dónde acelera la gravedad al caer en una zona baja (×0,5); con otra k < 1,
                               -- × √(k / 0,5) (con 0,9 ≈ 700: no salta de golpe a "sin tope" en k = 1)
Gravity.LOW_EASE     = 4       -- 1/s: lo que entra MÁS deprisa que el tope (cayendo de arriba, lanzado) frena suave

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

-- El tope de caída de la gravedad baja con el multiplicador k (nil con k ≥ 1: sin tope propio)
function Gravity.lowCap(k)
    if (k or 1) >= 1 then return nil end
    return Gravity.LOW_FALL_MAX * math.sqrt(k / Gravity.LOW)
end

-- UN PASO DE CAÍDA (hacia abajo): vy + `add` (la gravedad de este paso, px/s) sin pasar de `cap` (el de siempre de
-- quien cae, nil = ninguno). En gravedad baja la gravedad no acelera más allá de Gravity.lowCap(k); lo que ya iba más
-- deprisa (entró cayendo de arriba, un trampolín, un lanzamiento) NO se corta de golpe: frena suave hacia el tope
-- (la revisión: el corte de 980 a 520 px/s en un paso se veía como un frenazo en el aire). Sin zonas (k = 1) es
-- exactamente min(vy + add, cap), como antes
function Gravity.fall(vy, add, k, cap, dt)
    local lc = Gravity.lowCap(k)
    if lc and vy > lc then
        vy = vy - (vy - lc) * math.min(1, Gravity.LOW_EASE * dt)
    else
        vy = vy + add
        if lc and vy > lc then vy = lc end
    end
    if cap and vy > cap then vy = cap end
    return vy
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

-- Las zonas que se ven: un velo del color de su tipo (azulado la baja, naranja la alta) con su trama, un borde
-- duro alrededor y PARTÍCULAS que dicen hacia dónde tira: motas que suben despacio (baja) o rayas que caen deprisa
-- (alta). Solo dependen del reloj: iguales en todas partes, sin nada que guardar
local S = 4                                         -- (GUMMY_SCALE: 16 px de arte = una casilla)
local MOTE = { low = { w = 4, h = 4, v = -34, sway = 10 }, high = { w = 4, h = 6, v = 240, sway = 0 } }
local quads = {}
local function tiled(im, w, h)
    local key = tostring(im) .. w .. 'x' .. h
    if not quads[key] then
        im:setWrap('repeat', 'repeat')
        quads[key] = love.graphics.newQuad(0, 0, w, h, im:getDimensions())
    end
    return quads[key]
end

local frames = {}
local function frameQuad(sheet, kind, fr, m)
    local key = kind .. fr
    if not frames[key] then frames[key] = love.graphics.newQuad((fr - 1) * m.w, 0, m.w, m.h, sheet:getDimensions()) end
    return frames[key]
end

function Gravity.render(level, camX, camY)
    local zs = level and level.gravityZones
    if not zs or not zs[1] then return end
    local W, H = WINDOW_W, WINDOW_H
    local now = love.timer.getTime()
    for zi, z in ipairs(zs) do
        local vx0, vy0 = math.max(z.x0, camX), math.max(z.y0, camY)
        local vx1, vy1 = math.min(z.x1, camX + W), math.min(z.y1, camY + H)
        if vx1 > vx0 and vy1 > vy0 then
            local kind = z.kind == 'high' and 'high' or 'low'
            local tile, edge = img(DIR .. kind .. '-tile.png'), img(DIR .. kind .. '-edge.png')
            local sheet = img(DIR .. kind .. '-motes-Sheet.png')
            love.graphics.setColor(1, 1, 1, 1)
            -- el velo: la parte que se ve, alineada con la zona (la trama no "nada" al mover la cámara)
            if tile then
                local ox, oy = (vx0 - z.x0) / S, (vy0 - z.y0) / S
                local q = tiled(tile, math.ceil((vx1 - vx0) / S), math.ceil((vy1 - vy0) / S))
                q:setViewport(ox, oy, math.ceil((vx1 - vx0) / S), math.ceil((vy1 - vy0) / S), tile:getDimensions())
                love.graphics.draw(tile, q, math.floor(vx0 - camX), math.floor(vy0 - camY), 0, S, S)
            end
            -- el borde: arriba, abajo (girado), izquierda y derecha (girados), hacia dentro
            if edge then
                local ew = (z.x1 - z.x0) / S
                local eh = (z.y1 - z.y0) / S
                local qh, qv = tiled(edge, ew, 4), tiled(edge, eh, 4)
                local x0, y0 = math.floor(z.x0 - camX), math.floor(z.y0 - camY)
                local x1, y1 = math.floor(z.x1 - camX), math.floor(z.y1 - camY)
                love.graphics.draw(edge, qh, x0, y0, 0, S, S)
                love.graphics.draw(edge, qh, x1, y1, math.pi, S, S)
                love.graphics.draw(edge, qv, x0, y1, -math.pi / 2, S, S)
                love.graphics.draw(edge, qv, x1, y0, math.pi / 2, S, S)
            end
            -- las partículas: una cada ~2 casillas², en columnas fijas; recorren la zona en bucle
            if sheet then
                local m = MOTE[kind]
                local zw, zh = z.x1 - z.x0, z.y1 - z.y0
                local n = math.max(2, math.floor(zw * zh / (TILE_PX * TILE_PX * 2)))
                local span = zh + m.h * S
                for i = 1, n do
                    local hx = (i * 0.7548777 + zi * 0.31) % 1      -- (secuencia R2: repartidas sin amontonarse)
                    local hy = (i * 0.5698403 + zi * 0.17) % 1
                    local fr = 1 + (i % 3)
                    local speed = m.v * (0.7 + 0.6 * ((i * 37) % 10) / 10)
                    local u = (hy * span + now * speed) % span
                    local py = (m.v < 0) and (z.y1 - u) or (z.y0 - m.h * S + u)
                    local px = z.x0 + hx * (zw - m.w * S) + (m.sway > 0 and math.sin(now * 1.3 + i) * m.sway or 0)
                    if px >= vx0 - 32 and px <= vx1 and py >= vy0 - 32 and py <= vy1
                       and py >= z.y0 and py + m.h * S <= z.y1 then                 -- (enteras dentro de la zona)
                        love.graphics.setColor(1, 1, 1, 0.85)
                        love.graphics.draw(sheet, frameQuad(sheet, kind, fr, m), math.floor(px - camX), math.floor(py - camY), 0, S, S)
                    end
                end
            end
            love.graphics.setColor(1, 1, 1, 1)
        end
    end
end

return Gravity
