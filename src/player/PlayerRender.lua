-- src/player/PlayerRender.lua
-- PARTE de src/player/PlayerAdventure.lua: el dibujo del jugador (sprites, parpadeo, hielo, borde de contraste).
-- La carga PlayerAdventure.lua con require(...)(PlayerAdventure, P): añade sus funciones a la tabla PlayerAdventure. P = lo que
-- antes eran locales del archivo y comparten las partes.
local DeadEyes = require 'src/player/DeadEyes'

return function(PlayerAdventure, P)
local SPRITE_H, SQUASH_K = P.SPRITE_H, P.SQUASH_K

-- ── Render ────────────────────────────────────────────────────────────────────
local IceEncase            -- (solo dibujo: se carga al dibujar el hielo)
local Edge
local PS = require 'src/player/PlayerSprite'       -- (el sprite del monstruo: animaciones por nombre)
local function loadSprites() end

-- EL BORDE de contraste (src/fx/Edge.lua): el cuerpo (con el hielo y el escudo) va por Edge.draw; lo que no es el
-- cuerpo — ráfagas, estrellitas — sin borde: Edge.over (encima) / Edge.direct (las de detrás)
local function bodyShifted(dx, dy, self, camX, camY) self:_renderBody(camX - dx, camY - dy) end
function PlayerAdventure:render(camX, camY)
    Edge = Edge or require 'src/fx/Edge'
    Edge.over(self.renderBursts, self, camX, camY)    -- (las ráfagas del ataque especial: niveles Flappy — PlayerFlight.lua —)
    if self.gulped and not self.dying and (self.gulpKind or 0) == 0 then return end      -- (tragado por una planta: no se ve — PlayerGulp.lua —)
    Edge.draw(self, self.x, self.y, bodyShifted, self, camX, camY)
end

function PlayerAdventure:_renderBody(camX, camY)
    -- (acaba de subir un escalón bajo andando: se dibuja lo que le falta por "subir" — stepVis, PlayerCollision —)
    local vis = (not self.dying and self.stepVis) or 0
    if vis > 0 then camY = camY - math.floor(vis + 0.5) end
    local img
    if self.dying then
        img = PS.rec('dead')
    elseif self.frame == 5 then
        img = PS.rec('crouch')
    else
        img = PS.recOf(self, self.frame)          -- (las de una sola vez, desde que empezó la pose)
    end
    local iw=img.w; local ih=img.h
    -- (power-up PEQUEÑO: el sprite a ×4 — la densidad de los objetos; a ×3 se vería más fino que todo lo demás —, la caja
    -- sí a la mitad; FANTASMA: medio transparente — PlayerPowerups.lua —)
    local s=((self.sizeK or 1) < 1 and 4 or PLAYER_SCALE)*self.puff
    local r, g, b = PlayerAdventure.hurtTint(self.dying and 0 or self.hurtT)
    local ghostA = (not self.dying and self.hasEffect and self:hasEffect('ghost')) and 0.5 or 1
    -- (en la VICTORIA es invulnerable pero se ve normal, sin parpadeo: el usuario, 2026-11-17)
    love.graphics.setColor(r, g, b, PlayerAdventure.invulnAlpha(not self.dying and not self.victory and self.invT or 0) * ghostA)
    local squashed = not self.dying and (self.squashT or 0) > 0
    local iced = not self.dying and (self.iceT or 0) > 0
    local stunned = not self.dying and (self.stunT or 0) > 0
    if stunned then                                  -- (aturdido: las estrellitas de DETRÁS de la cabeza, antes del cuerpo)
        local cr, cg, cb, ca = love.graphics.getColor()
        Edge.direct(PlayerAdventure.drawStunStars, self.x - camX, self.y - camY, squashed, 'back')
        love.graphics.setColor(cr, cg, cb, ca)
    end
    if iced then                                     -- (congelado: el cuerpo teñido de hielo)
        IceEncase = IceEncase or require 'src/fx/IceEncase'
        local sh = IceEncase.tint()
        if sh then love.graphics.setShader(sh) end
    end
    local hf, hx, hy, hsx, hsy, hox, hoy             -- (dónde quedó el cuerpo: el CASCO va encima con lo mismo)
    if squashed then
        -- Aplastado: agachado y achatado de arriba abajo, con los pies en el suelo
        local cr = PS.rec('crouch')
        hf, hx, hy, hsx, hsy, hox, hoy = cr, math.floor(self.x-camX), math.floor(self.y-camY+SPRITE_H/2), s*self.facing, s*SQUASH_K, iw/2, ih
        PS.draw(cr, hx, hy, 0, hsx, hsy, hox, hoy)
    else
        -- (al aterrizar fuerte: un achatado corto, con los pies en su sitio — landSq, PlayerAdventure —)
        local q = (not self.dying and self.landSq or 0)
        local sx, sy = s * (1 + 0.14 * q), s * (1 - 0.16 * q)
        local dy = (s - sy) * ih / 2
        hf, hx, hy, hsx, hsy, hox, hoy = img, math.floor(self.x-camX), math.floor(self.y-camY+dy), sx*self.facing, sy, iw/2, ih/2
        PS.draw(img, hx, hy, 0, hsx, hsy, hox, hoy)
    end
    if self.helmet and not self.dying then
        PlayerAdventure.drawHelmet(hf, hx, hy, hsx, hsy, hox, hoy, (self.helmetBonkT or 0) / 0.25)
    end
    if iced then love.graphics.setShader() end
    if self.dying then
        DeadEyes.draw(math.floor(self.x-camX), math.floor(self.y-camY), s, self.facing)
    elseif stunned then
        Edge.over(PlayerAdventure.drawStunStars, self.x - camX, self.y - camY, squashed, 'front')
    end
    if not self.dying and (self.iceT or 0) > 0 then
        PlayerAdventure.drawIce(math.floor(self.x-camX), math.floor(self.y-camY), love.timer.getTime(), self.iceT,
                                self.crouching or squashed)
    end
    if self.shield and not self.dying then PlayerAdventure.drawShield(self.x - camX, self.y - camY) end
end

-- El CASCO puesto (src/player/PlayerHelmet.lua): el MISMO casco del Gummy (assets/images/enemies/gummy/casco.png, ×4
-- como en el Gummy, a la escala del cuerpo) sentado en la CABEZA — más abajo que las antenas — y las ANTENAS se
-- vuelven a pintar encima: salen por fuera del casco (el usuario: le da identidad). La cabeza de cada cuadro se busca en
-- su imagen (la primera fila con HEAD_MIN píxeles: encima solo están las antenas), así sigue a todas las poses.
-- `f, x, y, sx, sy, ox, oy` = lo mismo con lo que se dibujó el cuerpo (PS.draw); `bonk` 1..0 = el "bonk" al rebotar.
local helmetImg, helmetQuad
local HELMET_AX, HELMET_AY = 7.5, 2.5    -- (px de casco.png que van sobre el centro del borde de arriba de la cabeza: el casco
                                         -- empieza 6 px por encima y las antenas sobresalen; los lados bajan junto a la cara)
local HEAD_MIN = 5
local heads = setmetatable({}, { __mode = 'k' })
local function headOf(f)
    local h = heads[f]
    if h then return h end
    h = { row = 0, cx = (f.w or 9) / 2, ant = nil }
    local ok, data = pcall(love.image.newImageData, f.data and f.data.image or '')
    if ok and data then
        local qx, qy, qw, qh = f.quad:getViewport()
        for r = 0, qh - 1 do
            local n, sum = 0, 0
            for c = 0, qw - 1 do
                local _, _, _, a = data:getPixel(qx + c, qy + r)
                if a > 0 then n, sum = n + 1, sum + c end
            end
            if n >= HEAD_MIN then h.row, h.cx = r, sum / n + 0.5; break end
        end
        if h.row > 0 then h.ant = love.graphics.newQuad(qx, qy, qw, h.row, f.image:getDimensions()) end
    end
    heads[f] = h
    return h
end
function PlayerAdventure.drawHelmet(f, x, y, sx, sy, ox, oy, bonk)
    if not (f and f.image) then return end
    if not helmetImg then
        helmetImg = love.graphics.newImage('assets/images/enemies/gummy/casco.png')
        helmetImg:setFilter('nearest', 'nearest')
    end
    if f.data and f.data.flipX then sx = -sx end
    local h = headOf(f)
    local k = GUMMY_SCALE / PLAYER_SCALE                       -- (el casco a ×4 cuando el cuerpo va a ×6)
    local b = math.max(0, bonk or 0)
    local cx = x + (h.cx - ox) * sx
    local top = y + (h.row - oy) * sy
    local r, g, bl, a = love.graphics.getColor()
    love.graphics.draw(helmetImg, math.floor(cx + 0.5), math.floor(top + b * 4 + 0.5), 0,
        sx * k * (1 + 0.12 * b), math.abs(sy) * k * (1 - 0.18 * b), HELMET_AX, HELMET_AY)
    if h.ant then                                             -- (las antenas, por encima del casco)
        love.graphics.setColor(r, g, bl, a)
        love.graphics.draw(f.image, h.ant, x, y, 0, sx, sy, ox, oy)
    end
end

-- La BURBUJA del power-up ESCUDO (assets/images/fx/shield.png, tools/art/ui/make_powerups.py): ×4, late un poco
local shieldImg
function PlayerAdventure.drawShield(sx, sy)
    if not shieldImg then
        shieldImg = love.graphics.newImage('assets/images/fx/shield.png')
        shieldImg:setFilter('nearest', 'nearest')
    end
    local k = 4                                                -- (siempre ×4: la densidad de los objetos)
    love.graphics.setColor(1, 1, 1, 0.75 + 0.2 * math.sin(love.timer.getTime() * 5))
    love.graphics.draw(shieldImg, math.floor(sx), math.floor(sy), 0, k, k, 14, 14)
    love.graphics.setColor(1, 1, 1, 1)
end

-- Bloque de hielo alrededor del jugador congelado (x, y = centro en pantalla).
-- También para jugadores remotos (sin `left`: no parpadea al final).
function PlayerAdventure.drawIce(sx, sy, t, left, crouched)
    IceEncase = IceEncase or require 'src/fx/IceEncase'
    -- (todo el dibujo, antenas incluidas: 9 px de arte de ancho, 16 de alto / 9 agachado)
    local w, h = 9 * PLAYER_SCALE, (crouched and 9 or 16) * PLAYER_SCALE
    IceEncase.draw(sx - w / 2, sy + SPRITE_H / 2 - h, w, h - 2, t, left)
end

-- Destello rojo al recibir un golpe. También para jugadores remotos.
function PlayerAdventure.hurtTint(hurtT, a)
    if (hurtT or 0) > 0 and math.floor(love.timer.getTime() * 12) % 2 == 0 then
        return 1, 0.22, 0.22, a or 1
    end
    return 1, 1, 1, a or 1
end

-- Parpadeo (transparencia) mientras es invulnerable (por lo que sea)
function PlayerAdventure.invulnAlpha(invT, a, t)
    if invT == true or (tonumber(invT) or 0) > 0 then
        local Flash = require 'src/fx/Flash'
        if not Flash.on() then return (a or 1) * 0.6 end      -- (sin destellos: medio transparente fijo, sin parpadeo)
        if math.floor((t or love.timer.getTime()) * 15) % 2 == 0 then return (a or 1) * 0.25 end
    end
    return a or 1
end

-- Estrellitas girando en corro alrededor de la cabeza (aturdido). También para jugadores remotos y el Espejo.
-- squashed = aplastado: la cabeza está mucho más abajo (sprite agachado, 9 filas visibles, achatado a SQUASH_K).
-- part = 'back' | 'front' (o nada = todas): el corro da la vuelta a la cabeza, así que las que pasan por DETRÁS se
-- dibujan antes del cuerpo y las de DELANTE después (en una sola pasada encima parecía un halo plano). Las de
-- detrás, un poco más pequeñas y apagadas. (`StunRing.split`: la misma regla que el corro de los jefes.)
function PlayerAdventure.drawStunStars(sx, sy, squashed, part)
    local StunRing = require 'src/fx/StunRing'
    local headY = squashed and (sy + SPRITE_H / 2 - 9 * PLAYER_SCALE * SQUASH_K) or (sy - SPRITE_H / 2)
    for _, p in ipairs(StunRing.points(3, 6, part)) do
        local x = math.floor(sx + p.x * 22)
        local y = math.floor(headY - 10 + p.y * 6)
        local k = p.back and 3 or 4                                -- (las de detrás, más pequeñas…)
        love.graphics.setColor(1, 0.9, 0.3, p.back and 0.7 or 1)  -- (…y apagadas)
        love.graphics.rectangle('fill', x - k, y - 1, 2 * k, 2)
        love.graphics.rectangle('fill', x - 1, y - k, 2, 2 * k)
    end
    love.graphics.setColor(1, 1, 1, 1)
end

P.loadSprites = loadSprites
end
