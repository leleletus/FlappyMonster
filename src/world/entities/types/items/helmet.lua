-- El CASCO (`helmet`, 2026-12-07, el usuario: docs/design/new-objects-2026-12.md § 1). Solo donde lo pone el
-- diseñador del nivel (los Gummies con casco NO lo sueltan: para matarlos hay que romperlo con un ground pound).
-- Se CARGA (systems/Carry: ARRIBA) como la caja pequeña (hereda su física: cae, rebota, frena); con él en las manos,
-- MANTENER AGACHADO WEAR_HOLD s (PlayerAdventure) SE LO PONE (rasgo `wearable` + onWear). Puesto: para UN golpe de lo
-- que sea y lo que le cae en la cabeza rebota (src/player/PlayerHelmet.lua). Lanzado no se rompe; en pinchos, lava o
-- fuera del nivel desaparece y vuelve a su sitio tras `respawn` s. Puesto, se gasta: no vuelve.
-- Arte: el MISMO casco del Gummy (assets/images/enemies/gummy/casco.png), a GUMMY_SCALE.
local Entity   = require 'src/world/entities/base/Entity'
local SmallBox = require('src/world/entities/types/items/box')[2].class

local Helmet = Entity.extend(SmallBox, { debugColor = { 0.95, 0.75, 0.2 },
    hitbox = { outerW = 1, outerH = 1, innerW = 1, innerH = 1 } })

local S = GUMMY_SCALE
local ART_X, ART_Y, ART_W, ART_H = 1, 1, 13, 6     -- (px de casco.png con pintura: la caja del objeto)

Helmet.solidFull = false                 -- (la Caja lo es; el Casco no ocupa sitio: Level:boxTaken, pushOutOfCell)
Helmet.wearable = true                   -- (systems/Carry: agachado un momento con él en las manos se lo pone)
Helmet.BREAK_LAND, Helmet.BREAK_WALL = math.huge, math.huge
Helmet.weight, Helmet.PUSH_K = 0.5, 0
function Helmet.sizePx() return ART_W * S, ART_H * S end
function Helmet:isSolidBody() return false end
function Helmet:pushable() return false end
function Helmet:isObstacle() return false end
function Helmet:onPound() return false end
function Helmet:onBlastHit() end

-- Se lo pone `pa`: el objeto se gasta PARA SIEMPRE (estado 'worn', fuera de la muerte de las entidades: con 'dead' el
-- servidor — que no poda las muertas y las sigue actualizando — lo devolvía a su sitio a los `respawn` s)
function Helmet:onWear(pa)
    pa:wearHelmet()
    self.state, self.vx, self.vy = 'worn', 0, 0
    self.alive = false
end
function Helmet:updateCustom(dt, level)
    if self.state == 'worn' then self.alive = false; return true end
    return SmallBox.updateCustom(self, dt, level)
end

-- ── Dibujo ────────────────────────────────────────────────────────────────────
local img, quad
function Helmet:render(camX, camY)
    if self.state ~= 'rest' and self.state ~= 'carried' then return end
    if not img then
        img = love.graphics.newImage('assets/images/enemies/gummy/casco.png')
        img:setFilter('nearest', 'nearest')
        quad = love.graphics.newQuad(ART_X, ART_Y, ART_W, ART_H, img:getDimensions())
    end
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(img, quad, math.floor(self.x - camX - ART_W * S / 2 + 0.5),
                       math.floor(self.y - camY - ART_H * S / 2 + 0.5), 0, S, S)
end

return {
    name = 'helmet', label = 'Casco', category = 'Objetos', class = Helmet,
    description = 'Casco para el jugador: se carga (ARRIBA) y, con él en las manos, se pone manteniendo agachado. '
               .. 'Para un golpe de lo que sea y lo que cae en la cabeza rebota.',
    defaults = { movement = 'static', respawn = 5 },
    props = {
        { key = 'respawn', kind = 'number', label = 'Reaparece tras (s)', group = 'Casco', default = 5, min = 1, max = 60, step = 0.5,
          help = 'Perdido en pinchos, lava o fuera del nivel: vuelve a su sitio tras este tiempo (puesto, no vuelve)' },
    },
    editor = { sprite = 'assets/images/enemies/gummy/casco.png' },
}
