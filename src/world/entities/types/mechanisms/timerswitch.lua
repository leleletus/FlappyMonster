-- El BOTÓN TEMPORIZADOR (`timerswitch`, 2026-12-07, el usuario; docs/design/new-objects-2026-12.md § 3): un botón
-- suelto que se CARGA (systems/Carry, como la caja pequeña) y se PULSA SALTÁNDOLE ENCIMA o con un GROUND POUND (los
-- enemigos y lanzarlo no). Pulsado: se aplasta, suena y se GASTA (desaparece para siempre) y durante `time` s los
-- bloques rompibles del nivel son estrellas (src/world/systems/TimerSwitch.lua). Otro pulsado con el tiempo en marcha
-- vuelve a empezar la cuenta.
-- Arte: assets/images/mechanisms/timerswitch/button-Sheet.png (2 cuadros 14x12: arriba / aplastado), de
-- tools/art/world/make_timer_switch.py. Sonido: timerPress (tools/sounds/props.py).
local Entity       = require 'src/world/entities/base/Entity'
local Interactions = require 'src/world/entities/base/Interactions'
local SmallBox     = require('src/world/entities/types/items/box')[2].class
local TimerSwitch  = require 'src/world/systems/TimerSwitch'

local Btn = Entity.extend(SmallBox, { debugColor = { 1, 0.75, 0.2 },
    hitbox = { outerW = 1, outerH = 1, innerW = 1, innerH = 1 } })

local S = GUMMY_SCALE
local ART_W, ART_H = 14, 12
local PRESS_T = 0.35          -- s aplastado antes de desaparecer

Btn.solidFull = false
Btn.BREAK_LAND, Btn.BREAK_WALL = math.huge, math.huge
Btn.weight, Btn.PUSH_K = 1, 0
function Btn.sizePx() return ART_W * S, ART_H * S end
function Btn:isSolidBody() return false end
function Btn:pushable() return false end
function Btn:isObstacle() return false end
function Btn:onBlastHit() end
function Btn:canBeCarried() return self.state == 'rest' end

-- Pulsado: el tiempo empieza (en un jugador y en el servidor) y el botón se gasta
function Btn:press()
    if self.state ~= 'rest' then return false end
    self.state, self.deadTimer, self.vx, self.vy = 'pressed', 0, 0, 0
    Sound.play('timerPress')
    if self.levelRef then TimerSwitch.activate(self.levelRef, self.props.time or 10) end
    return true
end

-- Saltarle encima (cayendo, con los pies por encima de su mitad): rebota y lo pulsa
local PB, EB = {}, {}
function Btn:interact(pa)
    if self.state ~= 'rest' then return nil end
    local p, b = pa:getOuterBounds(PB), self:getOuterBounds(EB)
    if not (p.x < b.x + b.w and p.x + p.w > b.x and p.y < b.y + b.h and p.y + p.h > b.y) then return nil end
    if (pa.vy or 0) >= 0 and p.y + p.h <= b.y + b.h * 0.6 then
        return 'bounce', -math.abs(ADV_JUMP_VEL) * Interactions.BOUNCE
    end
    return nil
end
function Btn:onBounced(pa) self:press() end
-- Ground pound encima: lo pulsa
function Btn:onPound(pa, z)
    if self.state ~= 'rest' then return false end
    local b = self:getOuterBounds(EB)
    if z.x < b.x + b.w and z.x + z.w > b.x and z.y < b.y + b.h + 4 and z.y + z.h > b.y - 4 then return self:press() end
    return false
end

function Btn:updateCustom(dt, level)
    self.levelRef = level
    if self.state == 'pressed' then
        self.deadTimer = self.deadTimer + dt
        if self.deadTimer >= PRESS_T then self.state, self.alive = 'used', false end
        return true
    end
    if self.state == 'used' then self.alive = false; return true end      -- (gastado para siempre: no reaparece)
    return SmallBox.updateCustom(self, dt, level)
end

-- ── Dibujo ────────────────────────────────────────────────────────────────────
local sheet
function Btn:render(camX, camY)
    if self.state ~= 'rest' and self.state ~= 'carried' and self.state ~= 'pressed' then return end
    sheet = sheet or require('src/fx/SpriteStrip').load('assets/images/mechanisms/timerswitch/button-Sheet.png', ART_W)
    local a = 1
    if self.state == 'pressed' then a = 1 - math.max(0, (self.deadTimer - PRESS_T * 0.5) / (PRESS_T * 0.5)) end
    love.graphics.setColor(1, 1, 1, a)
    sheet:draw(self.state == 'pressed' and 2 or 1, math.floor(self.x - camX + 0.5), math.floor(self.y - camY + 0.5), 0, S, S)
    love.graphics.setColor(1, 1, 1, 1)
end

return {
    name = 'timerswitch', label = 'Botón temporizador', category = 'Mecanismos', class = Btn,
    description = 'Botón que se carga (ARRIBA) y se pulsa saltándole encima o con un ground pound: se gasta y durante '
               .. 'un tiempo los bloques rompibles son estrellas; al acabar, las que quedan vuelven a ser bloques.',
    defaults = { movement = 'static', respawn = 5 },
    props = {
        { key = 'time', kind = 'number', label = 'Tiempo (s)', group = 'Botón', default = 10, min = 3, max = 30, step = 1,
          help = 'Lo que duran los bloques rompibles convertidos en estrellas' },
        { key = 'respawn', kind = 'number', label = 'Reaparece tras (s)', group = 'Botón', default = 5, min = 1, max = 60, step = 0.5,
          help = 'Perdido en pinchos, lava o fuera del nivel: vuelve a su sitio (pulsado, no vuelve)' },
    },
    editor = { sprite = 'assets/images/mechanisms/timerswitch/button-Sheet.png' },
}
