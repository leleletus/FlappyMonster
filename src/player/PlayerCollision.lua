-- src/player/PlayerCollision.lua
-- PARTE de src/player/PlayerAdventure.lua: moverse y chocar con el nivel (bloques, plataformas, cuerpos sólidos, paredes de arena) y los pinchos.
-- La carga PlayerAdventure.lua con require(...)(PlayerAdventure, P): añade sus funciones a la tabla PlayerAdventure. P = lo que
-- antes eran locales del archivo y comparten las partes.

local StepUp = require 'src/world/level/StepUp'

return function(PlayerAdventure, P)
local fx, DIR_UP, DIR_DOWN, DIR_LEFT, DIR_RIGHT, OUTER_YOFF = P.fx, P.DIR_UP, P.DIR_DOWN, P.DIR_LEFT, P.DIR_RIGHT, P.OUTER_YOFF
local INNER_W, INNER_H = P.INNER_W, P.INNER_H

-- ── Colisión ──────────────────────────────────────────────────────────────────
-- Todo se consulta al nivel por TIPO de tile (colisión, hitbox, material); aquí
-- no se nombra ningún tile concreto.

-- Si el jugador (en el suelo) está apoyado SOLO sobre plataformas
-- traspasables, devuelve la Y de su cara superior; si algo no traspasable lo
-- sostiene (sólido, plataforma normal...), devuelve nil.
local function dropPlatformTop(pa, level)
    local ob    = pa:getOuterBounds()
    local footY = ob.y + ob.h + 2
    -- (de pie en un CUERPO traspasable — un platillo de la Balanza: `oneway` + `dropThrough` —: su cara)
    local sb = pa.standBody
    if sb and sb.oneway and sb.dropThrough and sb.alive ~= false then return sb:getOuterBounds().y end
    local top
    for _, cx in ipairs({ pa.x - pa.w/2 + 4, pa.x, pa.x + pa.w/2 - 4 }) do
        local t = level:getDefAt(cx, footY)
        if t.collision == 'oneway' and t.dropThrough then
            top = math.floor(footY / TILE_PX) * TILE_PX + t.hitbox.y * TILE_PX
        elseif t.collision ~= 'none' then
            return nil
        end
    end
    return top
end

-- Comprueba si un pincho dado (dir, pos) realmente golpea al jugador
-- basado en la dirección: la punta debe apuntar hacia el centro del jugador
local function spikeHitsPlayer(spike, pb)
    -- Centro del jugador
    local pcx = pb.x + pb.w/2
    local pcy = pb.y + pb.h/2
    -- Centro del pincho
    local scx = spike.x + spike.w/2
    local scy = spike.y + spike.h/2

    if spike.dir == DIR_UP    then return pcy < scy   end   -- punta hacia arriba, jugador encima
    if spike.dir == DIR_DOWN  then return pcy > scy   end
    if spike.dir == DIR_LEFT  then return pcx < scx   end
    if spike.dir == DIR_RIGHT then return pcx > scx   end
    return true
end

-- ESCALONES BAJOS (src/world/level/StepUp.lua; el usuario, 2026-10-29: «cuando en frente tenga un escalón menor a cierta
-- altura, podrá pasarlo sin necesidad de saltar»). De pie y moviéndose de lado contra algo cuya cara de arriba está como
-- mucho STEP_MAX px por encima de los pies, con sitio encima, se sube a él sin perder velocidad.
-- 16 px: las casillas y los bloques pequeños tienen la cara de arriba cada 32 px, así que NINGÚN escalón hecho de
-- casillas cambia (un bloque pequeño, 32, y una casilla, 64, siguen pidiendo un salto: las paredes son paredes); solo
-- cuentan los desniveles "sueltos" entre un cuerpo que se mueve y el suelo (la cabina del teleférico queda 4 px bajo su
-- estación). Es ~1/5 del alto del monstruo (75 px). Una tabla de la Balanza apoyada en el suelo (24 px) o un Iceberg
-- vacío (≈19 px sobre el agua) siguen siendo un escalón de verdad: se salta o se empuja como antes.
PlayerAdventure.STEP_MAX = 16
-- Se SUBE cuando el borde de delante ya está STEP_FOOT px encima del escalón: los pies se apoyan en una casilla desde
-- que pisan 4 px de ella (el aterrizaje mira de x-hw+4 a x+hw-4); subido antes, se caía otra vez abajo. Mientras
-- tanto el escalón no le para (se mete esos px en su esquina, que no se ve).
local CHY_P, CHX_P = {}, {}   -- (puntos de choque de cada lado, reutilizados: se recorren enseguida)
local SPIKE_OB, SPIKE_L = {}, {}   -- (caja y pinchos del paso: reutilizados)
local OB_B = {}            -- (caja de un cuerpo sólido, rellenada al probarlo: sin basura por paso; solo lectura)
local STEP_FOOT = 4
-- (lo que se subió se DIBUJA subiendo en unos fotogramas: `stepVis`, PlayerAdventure STEP_EASE / PlayerRender)

-- ¿Puede subir un escalón andando? En el suelo (y sin estar saltando), de pie, sin nadar, ni bajando por una plataforma,
-- ni en un ground pound, congelado, tragado o quieto en la entrada de un jefe.
function PlayerAdventure:canStepUp()
    return self.onGround and (self.vy or 0) >= 0 and not self.crouching and not self.inWater and not self.dropping
       and not self.gpPhase and (self.iceT or 0) <= 0 and not self.gulped and not self.frozen and not self.dying
end

-- Mover en TROZOS de como mucho MOVE_STEP px: a pocos FPS (dt hasta 0.05) un paso de 75 px (ground pound) metía los
-- pies en la celda de DEBAJO de un suelo de una casilla y se atravesaba. Tras chocar en un eje, ese eje ya no sigue
-- (no rompe dos bloques de cabeza ni empuja la pared otra vez). A 60 FPS (y en el servidor) es un solo trozo.
-- (corrección de esquinas: ¿solo un borde de la cabeza toca techo, el centro no, y corriéndose hasta CORNER_PX hacia el
-- otro lado ya no toca nada — ni con la cabeza ni de lado —? → cuánto correrse; si no, nil)
local CORNER_PX = 12
local function cornerNudge(level, x, top, foot, hw)
    local L, R = x - hw + 4, x + hw - 4
    if level:collisionAt(x, top) then return nil end
    local hitL, hitR = level:collisionAt(L, top) ~= nil, level:collisionAt(R, top) ~= nil
    if hitL == hitR then return nil end
    local dir = hitL and 1 or -1
    for d = 2, CORNER_PX, 2 do
        local nx = x + dir * d
        local free = not level:collisionAt(nx - hw + 4, top) and not level:collisionAt(nx + hw - 4, top)
        local side = nx + dir * hw
        if free and not level:collisionAt(side, top + 4) and not level:collisionAt(side, (top + foot) / 2)
           and not level:collisionAt(side, foot - 4) then
            return dir * d
        end
    end
    return nil
end

local MOVE_STEP = 30
function PlayerAdventure:moveSteps(level, dx, dy)
    local n = math.ceil(math.max(math.abs(dx), math.abs(dy)) / MOVE_STEP)
    if n <= 1 then return self:moveAndCollide(level, dx, dy) end
    local sx, sy = dx / n, dy / n
    for _ = 1, n do
        local vx0, vy0 = self.vx, self.vy
        self:moveAndCollide(level, sx, sy)
        if self.dying then return end
        if sx ~= 0 and self.vx == 0 and vx0 ~= 0 then sx = 0 end
        if sy ~= 0 and (self.vy == 0 or (vy0 > 0) ~= (self.vy > 0)) then sy = 0 end
        if sx == 0 and sy == 0 then return end
    end
end

function PlayerAdventure:moveAndCollide(level, dx, dy)
    local T      = TILE_PX
    -- Caja con la que choca: la de pie o, agachado, la baja (mismos pies)
    local yoff, hh = OUTER_YOFF * (self.sizeK or 1), self.h/2           -- (sizeK: power-up PEQUEÑO)
    if self.crouching then
        local ob = self:getOuterBounds()
        hh = ob.h / 2
        yoff = ob.y + hh - self.y
    end
    local x, y   = self.x, self.y+yoff
    local hw     = self.w/2
    -- Choque de este paso contra un cuerpo sólido: { o, face, speed }. Cara
    -- del CUERPO que se tocó ('top', 'bottom', 'left', 'right') y velocidad
    -- con la que se llegó (los trampolines la usan para saber si rebotar).
    self.bodyHit = nil

    -- Cuerpos sólidos con los que choca (también los mira el escalón)
    local bodies
    if self.solidAgainst then bodies = self.solidAgainst(level)
    elseif not self:isInvulnerable() then bodies = level.solidBodies
    elseif level.solidBodies then
        -- Invulnerable: atraviesa a los jefes, pero no los objetos sólidos (morteros...)
        bodies = {}
        for _, o in ipairs(level.solidBodies) do if o.solidFull then bodies[#bodies+1] = o end end
    end

    -- X: al chocar, pegarse al borde de la hitbox del tile
    x = x + dx
    -- (escalón bajo delante: primero se sube — StepUp —; así el paso de lado ya no choca con él)
    -- (lift: lo que sube en este paso; pend: escalón de esa altura en el que aún está entrando — STEP_FOOT —)
    local lift, pend = 0, 0
    if dx ~= 0 and self:canStepUp() then
        local dir = dx > 0 and 1 or -1
        local h, face = StepUp.lift(level, x - hw, x + hw, y - hh, y + hh, dir, PlayerAdventure.STEP_MAX,
                                    bodies, STEP_FOOT + 0.5, self, self.rideBody)
        if h and ((dir > 0) and (x + hw - face) or (face - (x - hw))) >= STEP_FOOT then
            lift = h
            y = y - lift
            self.stepVis = math.min(PlayerAdventure.STEP_MAX, math.max(self.stepVis or 0, lift))
        elseif h then
            pend = h
        end
    end
    -- (con varios choques manda la cara más restrictiva: con subtiles, medio
    -- tile y un tile entero pueden tener caras distintas en la misma columna)
    -- (entrando en un escalón bajo, lo que hay por debajo de su cara no le para)
    local chy = level.samples and level:samples(y-hh+4, y+hh-math.max(4, pend+1), CHY_P) or {y-hh+4, y, y+hh-math.max(4, pend+1)}
    if dx > 0 then
        local edge
        for _,py in ipairs(chy) do
            local t = level:collisionAt(x+hw, py)
            if t then
                local e = math.floor((x+hw)/T)*T + t.hitbox.x*T
                if not edge or e < edge then edge = e end
            end
        end
        -- (solo se anula la velocidad que va HACIA la pared: empujado contra ella por algo de fuera — una Cinta
        -- transportadora, el viento —, la que ya va al otro lado se conserva y se puede ir; la revisión de 0.5.254)
        if edge then x = edge - hw; if self.vx > 0 then self.vx = 0 end end
    elseif dx < 0 then
        local edge
        for _,py in ipairs(chy) do
            local t = level:collisionAt(x-hw, py)
            if t then
                local e = t.fullHitbox and math.ceil((x-hw)/T)*T
                          or math.floor((x-hw)/T)*T + (t.hitbox.x + t.hitbox.w)*T
                if not edge or e > edge then edge = e end
            end
        end
        if edge then x = edge + hw; if self.vx < 0 then self.vx = 0 end end
    end

    -- Cuerpos sólidos (p. ej. el jefe espejo): de lado se chocan y se paran,
    -- sin empujones. Desde arriba no (eso es pisar / caer encima).
    local x0 = self.x
    if bodies then
        for _, o in ipairs(bodies) do
            -- (las plataformas de un solo sentido — `oneway`: hojas de la Semilla — no chocan de lado; el cuerpo en el
            -- que va montado tampoco: al subir se le mete por los pies)
            -- (ni el escalón bajo en el que está entrando: pend)
            if o ~= self and not o.dying and o.alive ~= false and not o.oneway and not o.topAt and o ~= self.rideBody
               and not (pend > 0 and o.solidFull and o:getOuterBounds(OB_B).y >= y + hh - pend - 0.5) then
                local ob = o:getOuterBounds(OB_B)
                local myTop, myBot = y - hh, y + hh
                -- Solapan en vertical "de lado": en los sólidos completos (solidFull,
                -- p. ej. el mortero) de verdad; en los demás, sin contar la zona de
                -- la cabeza (eso es pisarlo) ni los pies
                local sideTop = o.solidFull and (ob.y + 1) or (ob.y + ob.h * 0.35 + 10)
                local sideBot = o.solidFull and (ob.y + ob.h - 1) or (ob.y + ob.h - 8)
                if myBot > sideTop and myTop < sideBot
                   and x + hw > ob.x and x - hw < ob.x + ob.w then
                    -- (con margen: pegado a su cara por un redondeo contaba como «ya dentro» y lo separaba)
                    local was = x0 + hw > ob.x + 0.5 and x0 - hw < ob.x + ob.w - 0.5
                    if not was and dx ~= 0 then
                        -- (algo que se EMPUJA — la Caja —: andando por el suelo contra ella, se mueve lo que pueda y el
                        -- jugador se queda pegado a su cara sin perder el paso)
                        local pushed = 0
                        -- (solo ANDANDO hacia ella: parado a su lado — un resto de velocidad — no la empuja ni suena; el usuario)
                        -- (lo que flota — el Iceberg, `pushInWater` — también se empuja nadando contra él)
                        if o.pushBy and (self.onGround or (o.pushInWater and self.inWater)) and (self.inMoveX or 0) == ((dx > 0) and 1 or -1) then
                            local over = (dx > 0) and (x + hw - ob.x) or (x - hw - (ob.x + ob.w))
                            pushed = o:pushBy(self, over)
                            if pushed and pushed ~= 0 then self.pushPoseT = 0.15 end      -- (la pose de empujar)
                            ob = o:getOuterBounds()
                        end
                        -- Choque al moverse: se queda pegado a su costado
                        x = (dx > 0) and (ob.x - hw) or (ob.x + ob.w + hw)
                        self.bodyHit = { o = o, face = (dx > 0) and 'left' or 'right', speed = math.abs(self.vx) }
                        if pushed == 0 and self.vx * dx > 0 then self.vx = 0 end
                    -- (con más de 2 px de pie encima, como para contar de pie: con menos — al borde de una Cinta
                    -- transportadora — se quedaba colgado temblando, subido cada paso sin pisarla; el usuario, 0.5.255)
                    elseif was and o.solidFull and (y + hh) - ob.y <= 28 and (y + hh) - ob.y < math.min(x + hw - ob.x, ob.x + ob.w - (x - hw))
                           and math.min(x + hw - ob.x, ob.x + ob.w - (x - hw)) > 2 then
                        -- (un sólido completo — una caja — metido solo un poco por los pies: se sube ENCIMA, no se sale
                        -- de lado: así nunca aparece al otro lado ni se teletransporta; el usuario)
                        y = ob.y - hh
                        if (self.vy or 0) > 0 then self.vy = 0 end
                    elseif was then
                        -- Ya estaban metidos (p. ej. cayó a su lado): se separan poco a poco, sin atravesar paredes,
                        -- por donde MENOS está metido (con un sólido completo; los jefes, hacia su lado más cercano)
                        local dir = (x < ob.x + ob.w / 2) and -1 or 1
                        if o.solidFull then dir = ((x + hw - ob.x) < (ob.x + ob.w - (x - hw))) and -1 or 1 end
                        if dx * dir < 0 then x = x - dx end        -- no avanzar hacia dentro
                        local nx = x + dir * 3
                        if not level:collisionAt(nx + dir * hw, y) then x = nx end
                        if (self.vx or 0) * dir < 0 then self.vx = 0 end
                    end
                end
            end
        end
    end

    -- Una BANDA inclinada (`topAt` + `bottomAt`: la Cinta transportadora diagonal, sólida por todas partes; el usuario):
    -- de lado, si se mete en ella más de lo que sube un escalón, no avanza (pisándola o subiéndose a ella, sí: eso lo
    -- arregla el apoyo de abajo)
    if bodies and dx ~= 0 then
        for _, o in ipairs(bodies) do
            if o.topAt and o.bottomAt and o.alive ~= false and o ~= self and o ~= self.rideBody then   -- (montado en ella, no)
                local ob = o:getOuterBounds(OB_B)
                local a, b = math.max(x - hw, ob.x), math.min(x + hw, ob.x + ob.w)
                if a < b then
                    local ta, tb = o:topAt(a), o:topAt(b)
                    local tMin, tMax = math.min(ta, tb), math.max(ta, tb)
                    local feet, head = y + hh, y - hh
                    local th = o:bottomAt(a) - ta
                    if tMin < feet - 20 and tMax + th > head + 2 and tMin > head - th then
                        x = x0
                        if self.vx * dx > 0 then self.vx = 0 end
                    end
                end
            end
        end
    end

    -- Zona de jefe activa: paredes invisibles (no se puede salir del área).
    -- La zona se mira desde donde ESTABA: ningún empujón la atraviesa.
    local arena = level.arenaAt and (level:arenaAt(x0, y) or level:arenaAt(x, y))
    if arena then
        if x - hw < arena.x0 then x = arena.x0 + hw; self.vx = 0 end
        if x + hw > arena.x1 then x = arena.x1 - hw; self.vx = 0 end
    end

    -- Y
    local prevFoot = self.y + yoff - OUTER_YOFF + hh - lift     -- (misma referencia que de pie; subido el escalón)
    y = y + dy
    local groundTop                                     -- (la cara de la casilla en la que se apoya, si alguna)
    self.onGround = false
    self.groundDef = nil
    local chx = level.samples and level:samples(x-hw+4, x+hw-4, CHX_P) or {x-hw+4, x, x+hw-4}
    if dy > 0 then
        local best, bestT
        for _,px in ipairs(chx) do
            -- (una losa fina cuenta desde su cara hasta el fondo de la celda: un
            -- paso rápido no la atraviesa; abajo se comprueba que venía de arriba)
            local t = level:collisionAt(px, y+hh, true) or level:onewayCellAt(px, y+hh)
            if t then
                local top = math.floor((y+hh)/T)*T + t.hitbox.y*T
                local ok = true
                if t.collision == 'oneway' then
                    -- Bajando a través de ESTA plataforma traspasable: no colisionar
                    local passing = self.dropping and t.dropThrough and top==self.dropTop
                    -- `passAbove` (y del mundo): las plataformas cuya cara está por ENCIMA se atraviesan cayendo (un
                    -- jefe que salta a por alguien que está debajo: types/bosses/mirror.lua). Los bloques, no
                    if self.passAbove and top < self.passAbove - 8 then passing = true end
                    ok = not passing and prevFoot<=top+2
                end
                if ok and (not best or top < best) then best, bestT = top, t end
            end
        end
        if best then
            y=best-hh
            self.vy=0; self.onGround=true; self.jumpsLeft=2
            self.groundDef=bestT
            groundTop = best
        end
    elseif dy < 0 then
        -- CORRECCIÓN DE ESQUINAS (0.5.188): subiendo, si la cabeza solo roza una esquina de techo con un borde (el centro
        -- libre), se corre hasta CORNER_PX hacia el lado libre y sigue subiendo, en vez de darse de cabeza
        if not self.crouching then
            local nx = cornerNudge(level, x, y - hh, y + hh, hw)
            if nx then x = x + nx end
        end
        -- El centro primero: si hay un bloque rompible sobre la cabeza, es el que se rompe
        local heads = {x, x-hw+4, x+hw-4}
        if level.subSolid then for _, px in ipairs(chx) do heads[#heads+1] = px end end
        for _,px in ipairs(heads) do
            local t = level:collisionAt(px, y-hh)
            if t then
                local edge = t.fullHitbox and math.ceil((y-hh)/T)*T
                             or math.floor((y-hh)/T)*T + (t.hitbox.y + t.hitbox.h)*T
                if level.subSolid then
                    -- (subtiles: la cara más baja de todas las que toca)
                    for _, qx in ipairs(heads) do
                        local u = level:collisionAt(qx, y-hh)
                        if u and not u.fullHitbox then
                            edge = math.max(edge, math.floor((y-hh)/T)*T + (u.hitbox.y + u.hitbox.h)*T)
                        elseif u then
                            edge = math.max(edge, math.ceil((y-hh)/T)*T)
                        end
                    end
                end
                y = edge + hh; self.vy=0
                -- Cabezazo: rompe bloques rompibles y cambia los ON/OFF (desde abajo)
                local c, r = math.floor(px/T)+1, math.floor((y-hh-2)/T)+1
                local how = (t.breakable or t.toggle or t.thinIce) and level:hitTile(c, r, 'head')
                if how == 'crack' then
                    -- (hielo fino: los efectos los hace crackIce / el evento del servidor)
                elseif how == 'break' then
                    if not t.thinIce then fx(self, 'block_break', (c-1)*T, (r-1)*T) end
                elseif how == 'toggle' then
                    fx(self, 'switch_hit', (c-1)*T, (r-1)*T)
                elseif not self.crouching then       -- (saltitos agachado en un túnel: sin "bonk")
                    Sound.play('headBump')
                end
                break
            end
        end
    end

    -- Sólidos completos (solidFull): se puede estar de pie encima y darse con
    -- la cabeza por debajo, como con un bloque
    if bodies then
        local footWas = self.y + yoff + hh - lift
        local headWas = self.y + yoff - hh - lift
        for _, o in ipairs(bodies) do
            if o.solidFull and o ~= self and o.alive ~= false then
                local ob = o:getOuterBounds(OB_B)
                -- (una RAMPA — `topAt(x)`: la escalera de la Cinta transportadora, mechanisms/conveyor.lua —: su cara de
                -- arriba es el punto MÁS ALTO bajo sus pies — como quien pisa un peldaño —; de un solo sentido, sin cara de
                -- abajo ni de lado)
                -- ¿Venía por encima? En la rampa se mira la línea donde ESTABA (la revisión: con la de donde está, al entrar
                -- andando el pie de delante ya quedaba por debajo y la atravesaba la mitad de las veces)
                local ramp = o.topAt ~= nil
                local wasTop = ob.y
                if ramp then
                    ob.y = math.min(o:topAt(x - hw + 2), o:topAt(x + hw - 2))
                    wasTop = math.min(o:topAt(self.x - hw + 2), o:topAt(self.x + hw - 2))
                end
                if x + hw - 2 > ob.x and x - hw + 2 < ob.x + ob.w then
                    -- (montado en él y sin saltar: aunque suba o baje, sigue encima; un cuerpo que sube
                    -- `stepDy` px se ha metido eso en los pies)
                    local riding = o == self.rideBody and self.vy >= 0 and lift == 0   -- (subiendo un escalón: lo deja)
                    local up = math.max(0, -(o.stepDy or 0)) + (riding and (ramp and 16 or 8) or 0)
                    -- (bajando a través de este cuerpo traspasable: no se apoya en él)
                    local passing = self.dropping and o.oneway and o.dropThrough and math.abs(ob.y - (self.dropTop or -1e9)) < 40
                    if passing then riding = false end
                    -- (apoyado ya en algo MÁS ALTO — una casilla, otro cuerpo —: manda lo más alto; si no, montado en
                    -- la cabina que queda unos px por debajo de su estación, lo volvía a bajar a ella al subir el escalón)
                    local higher = groundTop and groundTop < ob.y - 0.5
                    if not passing and not higher and (dy > 0 or riding) and (footWas <= wasTop + 2 + up or (ramp and self.vy >= 0 and y + hh <= ob.y + 20))
                       and y + hh >= ob.y - (riding and (ramp and 16 or 8) or 0) then
                        -- (en la BANDA, bajando con los pies metidos como mucho lo que sube un escalón también se apoya:
                        -- la revisión — un saltito subiendo la escalera dejaba los pies bajo la línea y la atravesaba —)
                        self.bodyHit = { o = o, face = 'top', speed = self.vy }
                        y = ob.y - hh; self.vy = 0; self.onGround = true; self.jumpsLeft = 2
                        self.groundDef = nil
                        self.standBody = o
                        groundTop = ob.y
                    elseif dy < 0 and o.bottomAt then
                        -- (por debajo de la banda: su parte de abajo, la más baja sobre la cabeza)
                        local roof = math.max(o:bottomAt(x - hw + 2), o:bottomAt(x + hw - 2))
                        local roofWas = math.max(o:bottomAt(self.x - hw + 2), o:bottomAt(self.x + hw - 2))
                        if headWas >= roofWas - 2 and y - hh < roof then
                            self.bodyHit = { o = o, face = 'bottom', speed = -self.vy }
                            y = roof + hh; self.vy = 0
                            Sound.play('headBump')
                        end
                    elseif dy < 0 and not o.oneway and not ramp and headWas >= ob.y + ob.h - 2 and y - hh <= ob.y + ob.h then
                        self.bodyHit = { o = o, face = 'bottom', speed = -self.vy }
                        y = ob.y + ob.h + hh; self.vy = 0
                        if not o.bouncyFace then Sound.play('headBump') end
                    end
                end
            end
        end
    end

    -- Techo invisible de la zona de jefe
    if arena and y - hh < arena.y0 then y = arena.y0 + hh; if self.vy < 0 then self.vy = 0 end end

    self.x, self.y = x, y-yoff

    -- Fin de la bajada: los pies ya pasaron la zona en la que la plataforma
    -- volvería a "atraparlos" (prevFoot se mide OUTER_YOFF más arriba que los
    -- pies reales, más el margen de 2px del aterrizaje), o aterrizó en otra cosa.
    if self.dropping and (self.onGround or y + hh > self.dropTop + OUTER_YOFF + 4) then
        self.dropping = false
    end

    -- Contacto (hitbox interna) con materiales que matan o dañan
    local sk = self.sizeK or 1
    local iw2, ih2 = INNER_W*sk/2, INNER_H*sk/2
    local iy = self.y+OUTER_YOFF*sk
    if self.crouching then                      -- agachado: la caja interna baja
        local ib = self:getInnerBounds()
        ih2, iy = ib.h/2, ib.y + ib.h/2
    end
    local corners={
        {x-iw2+2,iy-ih2+2},{x+iw2-2,iy-ih2+2},
        {x-iw2+2,iy+ih2-2},{x+iw2-2,iy+ih2-2},
    }
    for _,c in ipairs(corners) do
        local t = level:contactAt(c[1],c[2])
        if t then
            if t.mat.contact == 'kill' and self:hazardHit(require('src/player/DamageSource').make(t.name, nil, (math.floor(c[1] / TILE_PX) + 0.5) * TILE_PX)) then return end   -- (la lava: tile `danger`)
            if t.mat.contact == 'hurt' and not self:ghostPasses(t) and self:hurt(1, require('src/player/DamageSource').make(t.name, nil, (math.floor(c[1] / TILE_PX) + 0.5) * TILE_PX)) then return end   -- (FANTASMA: PlayerPowerups)
        end
    end

    -- Pinchos: usar outer bounds contra getSpikesInBox
    local ob = self:getOuterBounds(SPIKE_OB)
    local spikeList = level:getSpikesInBox(ob.x, ob.y, ob.w, ob.h, SPIKE_L)
    for _, sp in ipairs(spikeList) do
        if spikeHitsPlayer(sp, ob) and self:hazardHit(require('src/player/DamageSource').make('spikes', nil, sp.x + sp.w / 2)) then return end
    end

    -- Líquidos
    self.liquid  = level:liquidInBox(ob.x, ob.y, ob.w, ob.h)
    self.inWater = self.liquid ~= nil
    if self.inWater and self.onGround then self.jumpsLeft=2 end
end

P.dropPlatformTop = dropPlatformTop
end
