-- src/ui/GravityOverlay.lua
-- EL VELO DE LA PANTALLA en una zona de gravedad (2026-12-08, idea del usuario; docs/gameplay/gravity.md): con el
-- jugador local dentro, los BORDES de la pantalla se tiñen del color de la zona (azulado la baja, rojizo anaranjado la
-- alta) y por los LADOS (izquierda y derecha) pasan CHEVRONES semitransparentes (el usuario los prefirió a flechas)
-- de ese color, más claros, que SUBEN (baja: todo flota) o BAJAN (alta: todo pesa). Entra y sale con la rampa del sonido (GravityAudio.view: cantidad 0..1).
-- Solo dibujo, encima del mundo y debajo del HUD; arte blanco que se tiñe (assets/images/mechanisms/gravity/overlay-*).
local GravityOverlay = {}

local DIR = 'assets/images/mechanisms/gravity/'
local COLOR = { low = { 0.45, 0.65, 1 }, high = { 1, 0.45, 0.2 } }
local EDGE_K   = 0.12       -- × el lado corto de la pantalla: lo que entra el velo desde cada borde
local EDGE_A   = 0.55       -- opacidad del velo (con la cantidad entera)
local ARROW_S  = 4          -- escala de los chevrones (8x5 de arte → 32x20 px)
local ARROW_A  = 0.7
local ARROW_V  = 90         -- px/s
local ARROWS   = 6          -- por lado

local imgs = {}
local function img(name)
    if imgs[name] == nil then
        local path = DIR .. name
        imgs[name] = love.filesystem.getInfo(path) and love.graphics.newImage(path) or false
        if imgs[name] then imgs[name]:setFilter('nearest', 'nearest') end
    end
    return imgs[name] or nil
end

-- kind = 'low' | 'high'; amount = 0..1 (0 = nada); t = reloj en s (los chevrones se mueven con él)
function GravityOverlay.draw(kind, amount, t)
    if not kind or not amount or amount <= 0 then return end
    local c = COLOR[kind] or COLOR.low
    local W, H = WINDOW_W, WINDOW_H
    local edge = img('overlay-edge.png')
    if edge then
        local th = math.floor(math.min(W, H) * EDGE_K)
        local ew, eh = edge:getDimensions()
        love.graphics.setColor(c[1], c[2], c[3], EDGE_A * amount)
        love.graphics.draw(edge, 0, 0, 0, W / ew, th / eh)                       -- arriba
        love.graphics.draw(edge, W, H, math.pi, W / ew, th / eh)                 -- abajo
        love.graphics.draw(edge, 0, H, -math.pi / 2, H / ew, th / eh)            -- izquierda
        love.graphics.draw(edge, W, 0, math.pi / 2, H / ew, th / eh)             -- derecha
    end
    local arrow = img('overlay-chevron.png')
    if arrow then
        local up = kind ~= 'high'
        local aw, ah = arrow:getWidth() * ARROW_S, arrow:getHeight() * ARROW_S
        local gap = (H + ah) / ARROWS
        local margin = math.floor(math.min(W, H) * EDGE_K * 0.35)
        love.graphics.setColor(c[1] * 0.6 + 0.4, c[2] * 0.6 + 0.4, c[3] * 0.6 + 0.4, ARROW_A * amount)   -- (más claros que el velo)
        for i = 0, ARROWS - 1 do
            local u = ((t or 0) * ARROW_V + i * gap) % (H + ah)
            local y = math.floor(up and (H - u) or (u - ah))
            for side = 0, 1 do
                local x = side == 0 and margin or (W - margin - aw)
                if up then love.graphics.draw(arrow, x, y, 0, ARROW_S, ARROW_S)
                else love.graphics.draw(arrow, x + aw, y + ah, math.pi, ARROW_S, ARROW_S) end
            end
        end
    end
    love.graphics.setColor(1, 1, 1, 1)
end

return GravityOverlay
