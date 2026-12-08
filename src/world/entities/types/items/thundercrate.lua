-- EL BLOQUE TRUENO (2026-12-08, el usuario; docs/design/new-objects-2026-12.md § 5, docs/gameplay/carry-and-push.md):
-- una caja de madera con flejes de cobre y una runa de rayo que SE CARGA y se lanza como la Caja pequeña (es una de
-- ellas: hereda sus golpes, su peso, el aire y su reaparición) y que, donde la Caja pequeña se rompería — contra el
-- suelo o una pared con fuerza, un ground pound encima, pinchos o lava — o LANZADA CONTRA un enemigo o un jefe,
-- REVIENTA EN RAYOS (systems/Explosions con `safe` y `bossHit`):
--   * los enemigos en ~4 casillas salen despedidos girando (la muerte despedida), en el aire también;
--   * los jefes dentro: UN golpe (Boss:damage: solo en su ventana, con su invulnerabilidad);
--   * a los JUGADORES nada, ni empujón (el usuario), tampoco a los demás online;
--   * rompibles, activadores ON/OFF, bombas y otros Bloques Trueno: como una bomba (en cadena).
-- Fuera del nivel no explota: reaparece. `respawn` s después vuelve a su sitio (0 = no vuelve: un arma de una vez).
-- Arte (tools/art/world/make_thunder_crate.py): assets/images/mechanisms/thunder/crate-Sheet.png (12x12: quieto,
-- cargado, destello) y bolt-Sheet.png (128x128 a ×4, 4 cuadros: los rayos hasta el radio). Sonidos thunderBlast, thunderCrackle (cargado).
-- Red: lo de la Caja (estado, tiempo, sitio); el dibujo del estallido solo depende de `state` + `deadTimer`.
local Entity     = require 'src/world/entities/base/Entity'
local Explosions = require 'src/world/systems/Explosions'
local SmallBox   = require('src/world/entities/types/items/box')[2].class

local TC = Entity.extend(SmallBox, { debugColor = { 1, 0.8, 0.3 } })

local S        = GUMMY_SCALE
TC.RADII       = { kill = 4, hurt = 4, push = 5, safe = true, bossHit = true }
local BLAST_T  = 0.45            -- s del estallido (los rayos) antes de irse / esperar a reaparecer
local HIT_V    = 200             -- px/s: lanzado, a más que esto contra un enemigo o un jefe, revienta
local CRACKLE  = 0.6             -- s entre chisporroteos llevándolo
local CHAIN_T  = 0.15            -- s: otra explosión lo alcanza y revienta un momento DESPUÉS (en cascada, como las
                                 -- bombas; la revisión: dos a la vez cambiaban dos veces el mismo activador ON/OFF)

function TC.sizePx() return 12 * S, 12 * S end

-- Explotar (lo que en la Caja pequeña era romperse). `quiet` = se fue del nivel: sin explosión, solo reaparece
function TC:breakApart(quiet)
    if self.state ~= 'rest' then return end
    self.vx, self.vy, self.inFlight = 0, 0, false
    self.chainT = nil
    if quiet then self:finishDeath(); return end
    self.blasts = (self.blasts or 0) + 1
    self.state, self.deadTimer = 'blast', 0
    Sound.play('thunderBlast')
    Entity.emitFx('block_break', self.x - self.outerW / 2, self.y - self.outerH / 2)
    if self.levelRef then Explosions.blast(self.levelRef, self.x, self.y, TC.RADII, self) end
end
function TC:onBlastHit()                                  -- (otra explosión: en cadena, un momento después)
    if self.state == 'rest' and not self.chainT then self.chainT = CHAIN_T end
end
function TC:onLava() self:breakApart() end               -- (la Caja se iba sin ruido: este revienta)

function TC:onThrow(pa, vx, vy)
    SmallBox.onThrow(self, pa, vx, vy)
    self.inFlight = true
end
-- Cogido o dejado: ya no va "lanzado" (si no, soltado al morir quien lo lleva reventaría contra un enemigo)
function TC:onPickUp() self.crackleT, self.inFlight = 0, false end
function TC:onPutDown() self.inFlight = false end

-- ¿Lanzado y en el aire contra un enemigo o un jefe?
local function hitsSomeone(self, level)
    if math.abs(self.vx or 0) + math.abs(self.vy or 0) < HIT_V then return false end
    local b = self:getOuterBounds()
    for _, e in ipairs(level.liveEntities or {}) do
        if e ~= self and e.alive and e.state ~= 'dead' and e.state ~= 'carried' and not Entity.SPECIAL_DEATH[e.state]
           and not (e.isGhost and e:isGhost()) and e.def and (e.def.category == 'Enemigos' or e.def.boss) then
            local o = e:getOuterBounds()
            if b.x < o.x + o.w and b.x + b.w > o.x and b.y < o.y + o.h and b.y + b.h > o.y then return true end
        end
    end
    return false
end

function TC:updateCustom(dt, level)
    self.levelRef = level
    if self.state == 'blast' then
        self.deadTimer = self.deadTimer + dt
        if self.deadTimer >= BLAST_T then self.deadTimer = 0; self:finishDeath() end
        return true
    end
    if self.chainT then
        self.chainT = self.chainT - dt
        if self.chainT <= 0 then self.chainT = nil; self:breakApart(); return true end
    end
    if self.state == 'rest' and self.inFlight then
        if hitsSomeone(self, level) then self:breakApart(); return true end
        if self.onGround then self.inFlight = false end
    end
    return SmallBox.updateCustom(self, dt, level)
end


-- ── Dibujo ────────────────────────────────────────────────────────────────────
local sheets = {}
local function sheet(name, w)
    if not sheets[name] then sheets[name] = require('src/fx/SpriteStrip').load('assets/images/mechanisms/thunder/' .. name, w) end
    return sheets[name]
end

function TC:render(camX, camY)
    local x, y = math.floor(self.x - camX + 0.5), math.floor(self.y - camY + 0.5)
    love.graphics.setColor(1, 1, 1, 1)
    if self.state == 'blast' then
        local t = self.deadTimer or 0
        if t < 0.08 then sheet('crate-Sheet.png', 12):draw(3, x, y, 0, S, S) end        -- (el destello)
        local fr = math.min(4, 1 + math.floor(t / BLAST_T * 4))
        sheet('bolt-Sheet.png', 128):draw(fr, x, y, 0, S, S)                             -- (128 de arte ×4: el radio)
        return
    end
    if self.state == 'gone' then return end
    local carried = self.state == 'carried' or self.carriedBy ~= nil or (self.carrierIdx or 0) > 0
    if carried then
        self.crackleT = (self.crackleT or 0) - love.timer.getDelta()
        if self.crackleT <= 0 then
            self.crackleT = CRACKLE
            Sound.withEmitter(self.x, self.y, Sound.play, 'thunderCrackle', 0.9 + math.random() * 0.2, 0.6)
        end
    end
    sheet('crate-Sheet.png', 12):draw(carried and 2 or 1, x, y, 0, S, S)
end

return {
    name = 'thunder_crate', label = 'Bloque Trueno', category = 'Objetos', class = TC,
    description = 'Caja que se carga (ARRIBA): golpeada fuerte, con un ground pound o lanzada contra un enemigo, '
               .. 'revienta en rayos: los enemigos de alrededor salen volando, a los jefes les quita un golpe y a los '
               .. 'jugadores no les hace nada. Reaparece en su sitio (0 = nunca).',
    defaults = { movement = 'static', respawn = 8 },
    props = {
        { key = 'respawn', kind = 'number', label = 'Reaparece tras (s)', group = 'Bloque Trueno', default = 8, min = 0, max = 60,
          step = 0.5, help = 'Tras explotar vuelve a su sitio tras este tiempo; 0 = no vuelve (un arma de una vez)' },
    },
    editor = { sprite = 'assets/images/mechanisms/thunder/crate-Sheet.png', frameW = 12 },
}
