-- ESTRELLA DEL BOTÓN TEMPORIZADOR (2026-12-07, docs/design/new-objects-2026-12.md § 3): mientras corre el Botón
-- temporizador, cada bloque rompible del nivel es una de estas (src/world/systems/TimerSwitch.lua): se atraviesa y
-- tocarla la coge (puntos como una estrella, no cuenta en las estrellas del nivel). Una por bloque de origen, para
-- volver al MISMO al acabarse el tiempo (`timerStar.back`). Los 2 últimos segundos parpadea. No se colocan a mano.
-- Dibujo: la estrella de siempre (assets/images/items/star.png) a ×4, girando como ella.
local img
local function draw(t, ctx)
    if not img then img = love.graphics.newImage('assets/images/items/star.png'); img:setFilter('nearest', 'nearest') end
    local ts = ctx.level and ctx.level.timerSw
    local time = love.timer.getTime()
    if ts and ts.t < 2 and (time * 8) % 1 < 0.35 then return end         -- (los 2 últimos segundos: parpadea)
    local phase = ((ctx.col or 0) * 0.37 + (ctx.row or 0) * 0.71)
    local sx = math.cos(time * 3 + phase)
    if math.abs(sx) < 0.15 then sx = sx < 0 and -0.15 or 0.15 end
    local k = ctx.size / 16
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(img, math.floor(ctx.x + ctx.size / 2), math.floor(ctx.y + ctx.size / 2 + math.sin(time * 2.5 + phase) * 3),
        0, k * sx, k, img:getWidth() / 2, img:getHeight() / 2)
end
local function def(id, name, label, back)
    return { id = id, name = name, label = label, category = 'Mecanismos', collision = 'none', material = 'default',
             enemySolid = false, editorHide = true, timerStar = { back = back }, editorColor = { 1, 0.9, 0.3 }, draw = draw }
end
return {
    def(69, 'timer_star', 'Estrella del botón (de bloque rompible)', 'breakable'),
    def(70, 'timer_star_snow', 'Estrella del botón (de nieve prensada)', 'packed_snow'),
}
