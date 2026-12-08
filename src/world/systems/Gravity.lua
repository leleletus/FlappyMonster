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
Gravity.HIGH         = 1.44    -- zona alta: un salto sube un bloque, pero justo (el usuario)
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

return Gravity
