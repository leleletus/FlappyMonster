-- src/player/PlayerHelmet.lua
-- PARTE de src/player/PlayerAdventure.lua: el CASCO del jugador (2026-12-07, el usuario;
-- docs/design/new-objects-2026-12.md § 1, docs/gameplay/player.md). Simulación compartida (golden rule 1): estado y
-- reglas, sin dibujo (el dibujo: PlayerRender).
--   · PONÉRSELO: con un objeto `wearable` en las manos (el Casco, items/helmet.lua), MANTENER AGACHADO WEAR_HOLD s sin
--     pulsar ARRIBA → pa.wearReq → systems/Carry llama a su onWear. Cuenta desde una pulsación NUEVA con él ya en las
--     manos (agachado de antes, no) y ARRIBA la corta (AGACHADO + ARRIBA sigue siendo dejarlo con cuidado).
--   · PUESTO (`helmet`): para UN golpe de lo que sea igual que el escudo (takeDamage, hurt, die sin `force`), justo
--     DESPUÉS del escudo (primero se gasta el escudo). Se rompe con el efecto y el sonido del casco del Gummy.
--   · LO QUE CAE EN LA CABEZA rebota sin gastarlo (Interactions 'headbonk', squash).
--   · Se pierde al morir; no se guarda nunca (regla 7).
return function(PlayerAdventure, P)
local HURT_FLASH = P.HURT_FLASH
local WEAR_HOLD = 0.25                   -- s agachado con él en las manos para ponérselo
PlayerAdventure.WEAR_HOLD = WEAR_HOLD
local Entity = require 'src/world/entities/base/Entity'

function PlayerAdventure:canWear() return not self.helmet and not self.dying end

-- Cada paso (input): cuenta lo que lleva agachado con algo que se pone en las manos
-- (la pulsación NUEVA se mira con lo mantenido del paso anterior, no con Input.pressed: el stub de red de las pruebas y
--  del servidor solo da "recién pulsado" de algunas acciones)
function PlayerAdventure:updateWear(dt, holdCrouch, grab)
    if (self.helmetBonkT or 0) > 0 then self.helmetBonkT = self.helmetBonkT - dt end
    local held, fresh = self.carrying, holdCrouch and not self.wearPrevCrouch
    self.wearPrevCrouch = holdCrouch
    if not (held and held.wearable) or grab or not holdCrouch then self.wearHoldT = nil; return end
    if fresh and not self.wearHoldT then self.wearHoldT = 0 end
    if not self.wearHoldT then return end
    self.wearHoldT = self.wearHoldT + dt
    if self.wearHoldT >= WEAR_HOLD - 1e-6 then self.wearReq, self.wearHoldT = true, nil end
end

function PlayerAdventure:wearHelmet()
    self.helmet = true
    self.puff = P.PUFF_SCALE
    Sound.play('helmetBounce')
end

-- Algo le rebotó en el casco (Interactions 'headbonk', squash): el casco sigue; el "bonk" se ve (helmetBonkT, dibujo)
function PlayerAdventure:helmetBonk()
    self.helmetBonkT = 0.25
    Sound.play('helmetBounce')
end

-- Lo que APLASTA cayendo encima (el Crabby trampolín: no los jefes) pregunta esto antes: con casco rebota en él (un
-- saltito, ni aplastado ni aturdido ni daño) y devuelve true
function PlayerAdventure:headBonked()
    if not self.helmet or self.dying then return false end
    self.vy, self.onGround = -240, false
    self:helmetBonk()
    return true
end

-- Para un golpe: se rompe, invulnerable como tras un golpe, destello, sin perder nada
function PlayerAdventure:breakHelmet()
    self.helmet = false
    self:grantInvulnerability(1.6 * require('src/core/Difficulty').k('invuln'))
    self.hurtT, self.hitNow = HURT_FLASH, true
    Sound.play('helmetBreak')
    local b = self:getOuterBounds()
    Entity.emitFx('helmet_break', self.x, b.y + 8)
end
end
