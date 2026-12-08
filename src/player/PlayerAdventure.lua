-- src/player/PlayerAdventure.lua
local Difficulty = require 'src/core/Difficulty'
local Class = require 'libs/class'
local DeadEyes = require 'src/player/DeadEyes'
local Tiles = require 'src/world/tiles/Tiles'
local Floods = require 'src/world/systems/Floods'
local Push = require 'src/world/systems/Push'
local Gravity = require 'src/world/systems/Gravity'
local HardLaunch = require 'src/world/systems/HardLaunch'
local PlayerAdventure = Class:new()
local P = {}        -- locales de archivo que comparten las partes (ver abajo "Partes")
local dropPlatformTop, ICE_FREE_INV, ICE_MASH, loadSprites      -- (de las partes: se rellenan al cargarlas)


local WALK_FPS   = 8
local FALL_FPS   = 6
-- SALTO VARIABLE (0.5.188): soltar SALTAR mientras sube corta el salto a JUMP_CUT × la velocidad de salida (un salto
-- corto para afinar). Solo si se vio el botón MANTENIDO tras saltar: lo que solo "pulsa" (cinemáticas, bots que pulsan
-- un fotograma) salta entero como siempre. Online: el bit de mantener viaja en el input (cliente = servidor).
local JUMP_CUT = 0.45
-- ANDAR y CORRER (0.5.190, el usuario: «por defecto un poco más lento y con un botón corre, un poco más rápido que
-- ahora»; los probadores se quejaban de que no podía correr): × ADV_MOVE_SPD (240). Con `moveK` en el jugador, esa
-- velocidad fija y sin correr: los bots, los actores de las cinemáticas, el Espejo — sus movimientos, grafos y
-- coreografías se hicieron a 240 —
PlayerAdventure.WALK_K, PlayerAdventure.RUN_K = 0.9, 1.11     -- (correr: 1.10 → 1.11, el usuario: «un 1 % más»)
local function moveK(self)
    if self.moveK then return self.moveK end
    return Input.down('run') and PlayerAdventure.RUN_K or PlayerAdventure.WALK_K
end
-- POLVO y APLASTARSE al caer (solo dibujo): aterrizar más rápido que LAND_DUST_VY levanta polvo; LAND_SQ_VY o más, un
-- achatado corto (landSq: 1 → 0 en LAND_SQ_T s). Dar la vuelta corriendo en el suelo: polvo de derrape.
local LAND_DUST_VY, LAND_SQ_VY, LAND_SQ_T = 420, 650, 0.16
-- CAÍDA FUERTE: a más de LAND_HARD_VY (≈ 4,9 casillas de caída; un doble salto desde el mismo suelo llega a ≈ 800) sale su pose,
-- el monstruo se queda parado lo que dura (landStopT: ni anda ni salta) y suena un golpe, más fuerte y grave cuanto
-- más alta la caída. Los bots y actores (moveK) no se paran: sus grafos cuentan con seguir andando.
local LAND_HARD_VY, LAND_HARD_MAX, LAND_POSE_T = 1000, 1600, 0.28
local PUFF_SCALE = 1.15
local PUFF_SPD   = 14

-- Escalón bajo subido andando (PlayerCollision, STEP_MAX): el sprite se queda `stepVis` px más abajo y lo recupera a
-- STEP_EASE px/s (16 px en 3 fotogramas: sin salto brusco). Solo dibujo: no viaja por la red ni cambia la física
local STEP_EASE = 320

local DEATH_FREEZE_TIME = 0.05
local DEATH_JUMP_VEL    = -560
local DEATH_FALL_DIST   = WINDOW_H + 100

-- La física dentro de líquidos (gravedad, salto, velocidad, arrastre) y la de
-- cada superficie (fricción, cintas...) viene del MATERIAL del tile:
-- src/world/tiles/materials/.

-- Contacto con materiales 'hurt': invulnerabilidad tras recibir daño
-- INVULNERABILIDAD (un solo sistema, sea cual sea la causa): mientras dura
-- (invT) no recibe daño, no muere salvo ahogado o por el límite de tiempo, no
-- le empujan, atraviesa a los jefes y PARPADEA (también para los demás
-- jugadores online: PF_INVULN). La dan reaparecer (SPAWN_INV) y cualquier
-- golpe que no mata (HIT_INV): nadie encadena golpes ni atrapa en una esquina.
local HIT_INV     = 1.6
local HURT_FLASH  = 0.5      -- s del destello rojo al recibir un golpe
-- Al reaparecer: invulnerable a TODO (parpadea) durante este tiempo
local SPAWN_INV     = 2.5
PlayerAdventure.SPAWN_INV = SPAWN_INV

-- Ahogamiento
local DROWN_TOTAL     = 20     -- segundos hasta empezar drowning.ogg
local DROWN_CHIME_INT = 5      -- intervalo de chime de advertencia (s)
local DROWN_CHIMES    = 3      -- número de chimes antes de drowning
local DROWN_AUDIO_DUR = 12     -- duración de drowning.ogg (s) — mata al final

-- HUD aire: barra única
local AIR_BAR_W  = 160
local AIR_BAR_H  = 12

-- Ground pound: agacharse en el aire → se frena un instante y cae en picado
local GP_WINDUP     = 0.22     -- s suspendido en el aire antes de caer
local GP_SPEED      = 1500     -- px/s de caída (bajo el agua ×GP_WATER)
local GP_WATER      = 0.55
-- Empujón que reciben otros jugadores cerca del impacto (online)
local JUMP_BUFFER   = 0.1     -- s que se recuerda un salto pulsado en el aire sin saltos (Protocol: estado propio)
local GP_PUSH_VX    = 900
local GP_PUSH_VY    = -420
local GP_STUN       = 0.8      -- s aturdido (sin control)

-- Efectos visuales (partículas): los pone el juego; el servidor los reenvía
-- a los clientes y la re-simulación de la predicción los silencia.
PlayerAdventure.fx = nil       -- function(kind, x, y, player)
local function fx(self, kind, x, y)
    if PlayerAdventure.fx then PlayerAdventure.fx(kind, x, y, self) end
end

-- Bajar por plataformas traspasables
local DROP_DELAY = 0.25    -- s agachado sobre la plataforma antes de atravesarla
local DROP_PUSH  = 60      -- empujoncito hacia abajo al empezar a caer

local DIR_UP    = 0
local DIR_DOWN  = 1
local DIR_LEFT  = 2
local DIR_RIGHT = 3

-- ── Hitboxes ──────────────────────────────────────────────────────────────────
local SPRITE_H   = 16 * PLAYER_SCALE
local OUTER_W    = 9  * PLAYER_SCALE * 0.72
local OUTER_H    = SPRITE_H * 0.78
local OUTER_YOFF = SPRITE_H / 2 - OUTER_H / 2
local INNER_W    = OUTER_W * 0.60
local INNER_H    = OUTER_H * 0.65

-- Hitbox agachado: más baja, misma anchura
local CROUCH_OUTER_H  = OUTER_H * 0.50
local CROUCH_OUTER_YOFF = SPRITE_H / 2 - CROUCH_OUTER_H / 2
local CROUCH_INNER_H  = INNER_H * 0.50

-- Aplastado: aún más bajo (el sprite agachado se dibuja aplastado a SQUASH_K)
local SQUASH_K        = 0.55
local SQUASH_OUTER_H  = CROUCH_OUTER_H * SQUASH_K
local SQUASH_INNER_H  = CROUCH_INNER_H * SQUASH_K
PlayerAdventure.SQUASH_K = SQUASH_K

local Noise = require 'src/world/systems/Noise'       -- (ruidos que oyen los enemigos: pasos, saltos, ground pound...)

function PlayerAdventure:new(x, y)
    loadSprites()
    local o = setmetatable({}, self)
    self.__index = self
    o.x=x; o.y=y; o.vx=0; o.vy=0
    o.w=OUTER_W; o.h=OUTER_H
    o.onGround=false; o.alive=true; o.inWater=false
    o.dying=false; o.deathPhase=nil; o.deathTimer=0; o.deathY=0
    o.facing=1; o.jumpsLeft=2
    o.animT=0; o.frame=3; o.puff=1
    o.lives=3; o.spawnX=x; o.spawnY=y
    o.charge=0               -- (carga del ataque especial: niveles Flappy — PlayerFlight.lua —)
    o.effects={}; o.shield=false; o.sizeK=1   -- (POWER-UPS: PlayerPowerups.lua)
    o.helmet=false; o.wearHoldT=nil         -- (el CASCO: PlayerHelmet.lua)
    o.prevInWater = false   -- para detectar entrada/salida del agua
    -- Ahogamiento
    o.drownTimer  = 0      -- segundos con cabeza bajo agua
    o.drownChime  = 0      -- chimes ya emitidos
    o.drownPhase  = 'none' -- 'none' | 'warning' | 'drowning' | 'dead'
    o.drownAudT   = 0      -- tiempo transcurrido en fase 'drowning'
    o.drownDead   = false  -- bandera: matar en el próximo frame
    -- Animación barra de aire
    o.airBarAlpha = 0
    o.airBarBobT  = 0
    o.airBarBobOn = false
    o.airBarShakeX= 0
    o.hp=3; o.hpMax=3; o.showHpBar=false
    o.crouching=false
    o.dropHoldT=0         -- tiempo agachado sobre una plataforma traspasable
    o.dropping=false      -- atravesando una plataforma traspasable hacia abajo
    o.dropTop=0           -- Y de la cara superior de la plataforma que se atraviesa
    o.liquid=nil          -- material líquido en el que está (nil = fuera)
    o.prevLiquid=nil
    o.groundDef=nil       -- tipo de tile sobre el que está de pie (material de suelo)
    o.hurtT=0             -- destello rojo tras un golpe (solo dibujo)
    o.gpPhase=nil         -- ground pound: nil | 'windup' | 'fall'
    o.gpT=0
    o.gpLanded=false      -- true SOLO en el paso en que impactó (lo leen juego/servidor)
    o.stunT=0             -- aturdido (empujado por un ground pound ajeno)
    o.invT=0              -- invulnerable (reaparecer, tras un golpe...: ver HIT_INV)
    o.squashT=0           -- aplastado (agachado y aturdido)
    o.iceT=0              -- congelado en un bloque de hielo (congelador)
    o.frostT=0            -- s seguidos en agua HELADA (PlayerAir: updateFrost; al llegar a su límite se congela)
    o.gulped=false        -- tragado por una Planta carnívora (PlayerGulp.lua): gulpMash pulsaciones, gulpBiteT, gulpNx/Ny
    o.gulpMash=0; o.gulpBiteT=0; o.gulpNx=0; o.gulpNy=-1; o.gulpKind=0
    o.ctrlLockT=0         -- sin control un instante (lanzado de lado por un trampolín)
    o.lightOn=false       -- linterna (niveles a oscuras): encendida
    o.lightBat=1          -- batería 0..1
    o.lightCd=0           -- s sin poder encenderla (agotada / apagada por un golpe)
    return o
end

-- Caja exterior de un jugador DE PIE con el centro del sprite en (x, y)
-- (jugadores remotos online, de los que solo se conoce la posición)
function PlayerAdventure.outerBoxAt(x, y)
    return { x = x - OUTER_W / 2, y = y + OUTER_YOFF - OUTER_H / 2, w = OUTER_W, h = OUTER_H }
end

-- `into` (opcional): rellena esa tabla en vez de crear una (lo usan los bucles de cada fotograma: Interactions)
function PlayerAdventure:getOuterBounds(into)
    local b = into or {}
    if self.crouching then
        -- Agachado (o aplastado): hitbox más baja, alineada al suelo
        local h = ((self.squashT or 0) > 0) and SQUASH_OUTER_H or CROUCH_OUTER_H
        local normalBot = self.y + OUTER_YOFF + OUTER_H/2
        b.x, b.y, b.w, b.h = self.x-self.w/2, normalBot - h, self.w, h
        return b
    end
    b.x, b.y, b.w, b.h = self.x-self.w/2, self.y+OUTER_YOFF*(self.sizeK or 1)-self.h/2, self.w, self.h
    return b
end
function PlayerAdventure:getInnerBounds()
    if self.crouching then
        local h = ((self.squashT or 0) > 0) and SQUASH_INNER_H or CROUCH_INNER_H
        local normalBot = self.y + OUTER_YOFF + OUTER_H/2
        local crouchTop = normalBot - h
        return {x=self.x-INNER_W/2, y=crouchTop, w=INNER_W, h=h}
    end
    local k = self.sizeK or 1                                   -- (power-up PEQUEÑO: media caja)
    return {x=self.x-INNER_W*k/2, y=self.y-INNER_H*k/2, w=INNER_W*k, h=INNER_H*k}
end

function PlayerAdventure:getHeadPoint()
    local ob = self:getOuterBounds()
    return ob.x + ob.w * 0.5, ob.y + ob.h * 0.05
end

-- Apoya al jugador en el suelo que tiene justo debajo (al empezar el nivel). El inicio (Level:getSpawnPx) es el
-- CENTRO de una casilla y la caja del monstruo baja más de media casilla: aparecía metido en el suelo hasta el
-- primer paso de física, que lo saca; con la cuenta atrás (todo congelado, StartCountdown) se veía así 3 s. Mira las
-- dos casillas de debajo como el aterrizaje de moveAndCollide (la cara de arriba de su hitbox); sin suelo, no toca nada.
function PlayerAdventure:settle(level)
    local T = TILE_PX
    local row = math.floor(self.y / T)                     -- (fila de la casilla de inicio, desde 0)
    local best
    for _, px in ipairs({ self.x - self.w/2 + 4, self.x, self.x + self.w/2 - 4 }) do
        for k = 1, 2 do
            local py = (row + k) * T + T - 1                   -- (el fondo de la casilla: también pilla losas bajas)
            local t = level:collisionAt(px, py, true)
            if t then
                local top = (row + k) * T + t.hitbox.y * T
                if not best or top < best then best = top end
                break
            end
        end
    end
    if best then
        self.y = best - OUTER_H / 2 - OUTER_YOFF
        self.spawnY = self.y
    end
    self:unstickSides(level)
end

-- De LADO, fuera de las paredes: si un costado de la caja de pie está dentro de algo sólido (y el otro no), se aparta
-- hasta salir. El reparto de la salida online (48 px entre jugadores, server/srv/sim.lua) metía al del extremo 11 px
-- DENTRO de la pared junto a la salida: no cabía de pie (canStand), se quedaba agachado para siempre y agachado no se
-- anda (el usuario, 2026-12-07: la carrera de online_menus no acababa nunca). Una casilla como mucho.
local function sideSolid(level, px, top, foot)
    local py = top + 1
    while true do
        if level:collisionAt(px, py) then return true end
        if py >= foot - 2 then return false end
        py = math.min(py + 12, foot - 2)
    end
end
function PlayerAdventure:unstickSides(level)
    local x0 = self.x
    for _ = 1, TILE_PX do
        local foot = self.y + OUTER_YOFF + OUTER_H / 2
        local top = foot - OUTER_H
        local l = sideSolid(level, self.x - self.w / 2 + 1, top, foot)
        local r = sideSolid(level, self.x + self.w / 2 - 1, top, foot)
        if l == r then break end
        self.x = self.x + (l and 1 or -1)
    end
    if self.x ~= x0 and self.spawnX then self.spawnX = self.x end
end

-- ¿Cabe de pie? (la hitbox de pie, con los mismos pies, no toca nada sólido).
-- Agachado en un hueco de 1 casilla de alto no hay sitio: sigue agachado.
function PlayerAdventure:canStand(level)
    local foot = self.y + OUTER_YOFF + OUTER_H / 2
    local top  = foot - OUTER_H
    for _, px in ipairs({ self.x - self.w/2 + 4, self.x, self.x + self.w/2 - 4 }) do
        local py = top + 1
        while true do
            if level:collisionAt(px, py) then return false end
            if py >= foot - 2 then break end
            py = math.min(py + 12, foot - 2)
        end
    end
    return true
end

-- ── Acciones ──────────────────────────────────────────────────────────────────
function PlayerAdventure:jump()
    if self.jumpsLeft > 0 then
        local vel = ADV_JUMP_VEL * (self.inWater and self.liquid.jumpMult or 1.0) * (self.jumpMult or 1)
        self.vy=vel; self.jumpsLeft=self.jumpsLeft-1
        self.puff=PUFF_SCALE; Sound.play('jump')
        self.jumpV0, self.jumpHeldSeen = vel, false              -- (SALTO VARIABLE: ver update)
    end
end

-- Lo que el MUNDO le hace a un jugador (un jefe le cae encima, la cámara
-- automática lo deja atrás...) suena como suyo: online, su cliente lo genera
-- al ver bajar su vida. El servidor pone aquí cómo atribuirlo.
PlayerAdventure.soundOwner = nil      -- function(pa, fn)
function PlayerAdventure.asOwner(pa, fn)
    if PlayerAdventure.soundOwner then return PlayerAdventure.soundOwner(pa, fn) end
    return fn()
end

-- ¿Invulnerable? (por lo que sea: reaparecer, un golpe reciente...)
-- (congelado en la entrada de un jefe también: sin control, nada le hace daño)
-- (tragado por una planta también: dentro, solo le hace daño ella — PlayerGulp.lua —)
function PlayerAdventure:isInvulnerable() return (self.invT or 0) > 0 or self.frozen == true or self.gulped == true end
-- Da invulnerabilidad `t` s (se queda con la que dure más)
function PlayerAdventure:grantInvulnerability(t)
    self.invT = math.max(self.invT or 0, t)
end
-- ¿No se le puede empujar ahora? Invulnerable, salvo el empujón que acompaña
-- al MISMO golpe (hitNow: solo durante el paso en que lo recibió)
function PlayerAdventure:isPushProtected()
    return self:isInvulnerable() and not self.hitNow
end

-- INMORTAL (`immortal = true`: los bots rivales del modo historia, src/ai/Bot.lua): los golpes y los empujones
-- le llegan (destello, invulnerable un momento, sale despedido), pero ni pierde vida ni muere ni se ahoga.
function PlayerAdventure:takeDamage(src)
    if self.dying or not self.alive or self:isInvulnerable() then return false end
    if self.immortal then return false end
    if self.shield then self:breakShield(); return false end        -- (power-up ESCUDO: PlayerPowerups.lua)
    if self.helmet then self:breakHelmet(); return false end        -- (el CASCO, después del escudo: PlayerHelmet.lua)
    self.hp=self.hp-1
    self.lastHit = src                                             -- (de dónde vino: src/player/DamageSource.lua; sin fuente,
                                                                   --  nada: el aviso no nombra un golpe de antes)
    if self.hp<=0 then self.hp=self.hpMax; self:die(nil, nil, src); return true end
    Sound.play('dies'); Noise.emit(self.x, self.y, Noise.R.hurt, nil, 'hurt'); return false     -- (from 'hurt': el Saltarín Gigante no se asusta de esto)
end

-- Golpe de `n` de vida (1 por defecto): tiles 'hurt', entidades onTouch='hurt',
-- jefes... Si no lo mata, queda invulnerable HIT_INV s. true si lo mató. `src` = de dónde vino ({ what, part }:
-- src/player/DamageSource.lua): queda en `lastHit` si el golpe entra (el aviso de la muerte lo nombra).
function PlayerAdventure:hurt(n, src)
    if self.dying or not self.alive or self:isInvulnerable() then return false end
    local KB = require 'src/player/Knockback'
    if self.shield and not self.immortal then
        self:breakShield()                                          -- (el ESCUDO para el golpe ENTERO…)
        if KB.of(src) then KB.apply(self, KB.dirFrom(self, src), KB.PROFILES.weak) end   -- (…con un empujón corto)
        return false
    end
    if self.helmet and not self.immortal then
        self:breakHelmet()                                          -- (el CASCO, igual que el escudo: PlayerHelmet.lua)
        if KB.of(src) then KB.apply(self, KB.dirFrom(self, src), KB.PROFILES.weak) end
        return false
    end
    for _ = 1, math.max(1, n or 1) do
        if self:takeDamage(src) then return true end
    end
    self:grantInvulnerability(HIT_INV * Difficulty.k('invuln'))
    self.hurtT, self.hitNow = HURT_FLASH, true
    self.stompChain = 0                                             -- (un golpe corta la racha de pisotones)
    KB.hit(self, src)                                               -- (TODO golpe empuja lejos de lo que pegó: Knockback)
    return false
end

-- Devuelve false si no murió (invulnerable tras reaparecer). `force` = muere
-- igual (límite de tiempo del nivel).
function PlayerAdventure:die(drownDeath, force, src)
    if self.dying then return end
    if self.immortal then                                  -- (pinchos, lava, un aplastón: un bote y sigue)
        if self:isInvulnerable() then return false end
        self.vy, self.onGround = -620, false
        self.gpPhase, self.gpT = nil, 0
        self:grantInvulnerability(1.2)
        self.hurtT, self.hitNow = HURT_FLASH, true
        Sound.play('dies')
        return false
    end
    if self:isInvulnerable() and not drownDeath and not force then return false end
    -- ESCUDO (power-up): para pinchos, lava y ahogarse; las muertes FORZADAS (quedarse atrás, el límite de tiempo) no
    if (self.shield or self.helmet) and not force then
        if self.shield then self:breakShield() else self:breakHelmet() end   -- (el CASCO, después del escudo)
        self.vy, self.onGround = -620, false
        self.gpPhase, self.gpT = nil, 0
        if drownDeath then
            self.drownTimer=0; self.drownChime=0; self.drownPhase='none'; self.drownAudT=0; self.drownDead=false
            Sound.stopTracked('drowning')
        end
        return false
    end
    self.dying=true; self.vx=0; self.vy=0
    self.helmet=false                                              -- (muere: pierde el CASCO)
    self.lastHit = src                                             -- (de qué murió; sin fuente, se adivina: DeathCause)
    self.deathFlags = { drown = drownDeath == true, force = force == true }   -- (src/player/DeathCause.lua: de qué murió)
    self.gpPhase=nil; self.stunT=0; self.squashT=0; self.iceT=0; self.gulped=false; self.gulpMash=0; self.frostT=0
    self.deathPhase='freeze'; self.deathTimer=0; self.deathY=self.y
    if not drownDeath then
        Sound.play('dies2')
    end
    -- Limpiar estado de ahogamiento sea cual sea la causa de muerte
    self.drownTimer=0; self.drownChime=0; self.drownPhase='none'
    self.drownAudT=0; self.drownDead=false
    Sound.stopTracked('drowning')
    self.airBarAlpha=0; self.airBarBobT=0; self.airBarBobOn=false; self.airBarShakeX=0
end

-- La dificultad del nivel (src/core/Difficulty.lua) en lo que es del jugador: su vida. Lo llama quien lo
-- crea, con el nivel ya enlazado (un jugador, el servidor y el cliente: los tres igual).
function PlayerAdventure:applyDifficulty()
    self.hpMax = Difficulty.k('playerHp', 3)
    self.hp = self.hpMax
end

-- Pinchos y lava (y los demás PELIGROS): quitan `hazardDmg` de vida según la dificultad — 0 = matan (Xtra extremo) —:
-- hacen daño y te sacan de un bote hacia arriba (para poder salir del foso). true = ha muerto.
function PlayerAdventure:hazardHit(src)
    local dmg = Difficulty.k('hazardDmg', 1)                -- (0 = mata de un toque: Xtra extremo; Difficulty.lua)
    if dmg <= 0 then return self:die(nil, nil, src) ~= false end
    if self:isInvulnerable() then return false end
    if self:hurt(dmg, src) then return true end
    -- (pinchos y lava: el bote hacia ARRIBA de siempre — para salir del foso — y un poco de lado, lejos de ellos)
    self.vx = (src and src.x) and require('src/player/Knockback').dirFrom(self, src) * 160 or self.vx
    self.vy, self.onGround = -620, false
    self.gpPhase, self.gpT = nil, 0
    return false
end

function PlayerAdventure:respawn()
    self.x=self.spawnX; self.y=self.spawnY
    self.vx=0; self.vy=0; self.onGround=false; self.jumpsLeft=2
    self.dying=false; self.alive=true; self.deathPhase=nil; self.deathTimer=0
    self.lastHit=nil                                              -- (la fuente del último golpe: otra vida)
    self.frame=3; self.puff=1; self.hp=self.hpMax; self.inWater=false
    self.crouching=false; self.dropHoldT=0; self.dropping=false; self.dropTop=0
    self.liquid=nil; self.prevLiquid=nil; self.groundDef=nil; self.hurtT=0
    self.drownTimer=0; self.drownChime=0; self.drownPhase='none'
    self.drownAudT=0; self.drownDead=false
    self.prevInWater=false
    self.splashSt='out'; self.splashCD=0
    self.gpPhase=nil; self.gpT=0; self.gpLanded=false; self.jumpBufT=0; self.landStopT=0; self.stunT=0; self.squashT=0; self.ctrlLockT=0; self.iceT=0
    self.frostT=0; self.stepVis=0; self.hardLaunch=nil; self.hardBy=nil
    self.gulped=false; self.gulpMash=0; self.gulpBiteT=0
    self.lightOn=false; self.lightBat=1; self.lightCd=0
    self.bursts=nil          -- (las ráfagas del ataque especial en vuelo no siguen tras reaparecer)
    self.helmet=false; self.wearHoldT=nil                         -- (el CASCO no sigue en otra vida: PlayerHelmet.lua)
    self:grantInvulnerability(SPAWN_INV * Difficulty.k('invuln'))
    Sound.stopTracked('drowning')
    Sound.playMusic('level')
    self.airBarAlpha=0; self.airBarBobT=0; self.airBarBobOn=false; self.airBarShakeX=0
end


-- ── Update ────────────────────────────────────────────────────────────────────
-- Entrada de un jefe: el jugador se queda sin control (se lee un Input vacío;
-- la gravedad y lo demás siguen). Igual en un jugador, servidor y predicción.
local FROZEN_INPUT = { pressed = function() return false end, down = function() return false end }
function PlayerAdventure:update(dt, level)
    self.prevY = self.y              -- (dónde estaba al empezar el paso: el pisotón mira si los pies venían de arriba)
    require('src/world/systems/StompChain').update(self)          -- (la racha de pisotones: en el suelo o el agua, se corta)
    self.peaceful = level ~= nil and level.peaceful == true          -- (nivel de enemigos inofensivos)
    self.flight = level ~= nil and level.flappy == true              -- (nivel Flappy: vuela — PlayerFlight.lua —)
    self.frozen = level ~= nil and level.frozenAt ~= nil and not self.dying and level:frozenAt(self.x, self.y)
    -- (`forceFrozen`: lo pone quien lleva la partida cuando ya ha terminado — el bonus contra el bot —: sin control
    -- e invulnerable, como en la entrada de un jefe)
    if self.forceFrozen and not self.dying then self.frozen = true end
    -- Tragado por una planta carnívora: machacar botones para salir (PlayerGulp.lua)
    if self.gulped and not self.dying then return self:updateGulped(dt, level, FROZEN_INPUT) end
    if (self.iceT or 0) > 0 and not self.dying then
        -- Congelado: las pulsaciones rompen el hielo antes; el cuerpo se queda en
        -- su pose (cuadro y escala) y resbala/cae como un bloque
        self.iceT = math.max(0, self.iceT - dt - self:mashPresses() * ICE_MASH)
        if self.onGround then self.vx = self.vx * math.max(0, 1 - 1.5 * dt) end
        local frame, puff, crouch = self.frame, self.puff, self.crouching
        local real = Input
        Input = setmetatable(FROZEN_INPUT, { __index = real })
        local ok, err = pcall(self._update, self, dt, level)
        Input = real
        if not ok then error(err, 0) end
        if self.iceT > 0 and not self.dying then
            self.frame, self.puff, self.crouching = frame, puff, crouch
        elseif not self.dying then
            -- Se rompe el hielo
            self:grantInvulnerability(ICE_FREE_INV)
            Sound.play('cryoFree')
            fx(self, 'ice_shatter', self.x, self.y)
        end
        return
    end
    if self.victory and not self.dying then
        -- META (el usuario, 2026-11-17: «al llegar no debe poder controlarlo»): sin mando, pero con la inercia que traía
        -- (frena como al soltar el mando y cae si estaba en el aire) — no se para en seco como `frozen` —
        local real = Input
        Input = setmetatable(FROZEN_INPUT, { __index = real })
        local ok, err = pcall(self._update, self, dt, level)
        Input = real
        if not ok then error(err, 0) end
        return
    end
    if self.frozen then
        -- (quieto de verdad: sin la inercia que traía; la gravedad sigue)
        if not self.stunT or self.stunT <= 0 then self.vx = 0 end
        local real = Input
        Input = setmetatable(FROZEN_INPUT, { __index = real })
        local ok, err = pcall(self._update, self, dt, level)
        Input = real
        if not ok then error(err, 0) end
        return
    end
    return self:_update(dt, level)
end

-- ── Linterna (niveles a oscuras: level.dark) ─────────────────────────────────
-- Se enciende y apaga con 'light'. Encendida gasta batería (LIGHT_TIME s de luz seguida); apagada
-- se recarga (LIGHT_RECHARGE s de vacía a llena). Si se AGOTA se apaga sola y no se puede volver
-- a encender en LIGHT_COOL s (y hasta entonces no recarga). Parte de la simulación (los Crabbies
-- lúgubres huyen de ella): va en el estado propio (31-33) y los demás la ven con PF_LIGHT.
local LIGHT_TIME, LIGHT_RECHARGE, LIGHT_COOL, LIGHT_MIN = 7.0, 9.0, 3.5, 0.12
PlayerAdventure.LIGHT_TIME, PlayerAdventure.LIGHT_COOL = LIGHT_TIME, LIGHT_COOL
function PlayerAdventure:updateLight(dt, level, pressed)
    if not (level and level.dark) then
        self.lightOn = false
        return
    end
    if (self.lightCd or 0) > 0 then self.lightCd = math.max(0, self.lightCd - dt) end
    if pressed then
        if self.lightOn then
            self.lightOn = false
            Sound.play('lightOff')
        elseif self.lightCd <= 0 and (self.lightBat or 1) >= LIGHT_MIN then
            self.lightOn = true
            Sound.play('lightOn')
        else
            Sound.play('lightDead')
        end
    end
    if self.lightOn then
        self.lightBat = (self.lightBat or 1) - dt / LIGHT_TIME
        if self.lightBat <= 0 then
            self.lightBat, self.lightOn, self.lightCd = 0, false, LIGHT_COOL
            Sound.play('lightOut')
        end
    elseif self.lightCd <= 0 then
        self.lightBat = math.min(1, (self.lightBat or 1) + dt / LIGHT_RECHARGE)
    end
end

function PlayerAdventure:_update(dt, level)
    self.hitNow = nil
    if self.dying then
        self.deathTimer=self.deathTimer+dt
        if self.deathPhase=='freeze' then
            if self.deathTimer>=DEATH_FREEZE_TIME then
                self.deathPhase='jump'; self.deathTimer=0; self.vy=DEATH_JUMP_VEL
            end
        elseif self.deathPhase=='jump' or self.deathPhase=='fall' then
            self.vy=self.vy+ADV_GRAVITY*dt; self.y=self.y+self.vy*dt
            if self.vy>0 then self.deathPhase='fall' end
            if self.y>self.deathY+DEATH_FALL_DIST then self.alive=false end
        end
        return
    end

    self.gpLanded = false
    if (self.stepVis or 0) > 0 then self.stepVis = math.max(0, self.stepVis - STEP_EASE * dt) end
    if self.stunT > 0 then self.stunT = math.max(0, self.stunT - dt) end
    if (self.invT or 0) > 0 then self.invT = math.max(0, self.invT - dt) end
    if (self.squashT or 0) > 0 then self.squashT = math.max(0, self.squashT - dt) end
    self:tickEffects(dt, level)                                    -- (power-ups con tiempo: PlayerPowerups.lua)
    local stunned = self.stunT > 0
    if (self.ctrlLockT or 0) > 0 then self.ctrlLockT = math.max(0, self.ctrlLockT - dt) end
    if (self.landStopT or 0) > 0 then self.landStopT = math.max(0, self.landStopT - dt) end
    local stopped = (self.landStopT or 0) > 0                -- (parado por una caída fuerte)
    local locked = stunned or stopped or (self.ctrlLockT or 0) > 0      -- sin control (lanzado de lado)

    -- Input de este paso (los "recién pulsado" se leen UNA vez: el stub de red
    -- los consume). Se apunta lo que el jugador PULSA, pueda o no hacerlo:
    -- el jefe espejo lo reproduce con retardo (ver entities/types/mirror.lua).
    local pJump, pCrouch = Input.pressed('jump'), Input.pressed('crouch')
    self:updateLight(dt, level, Input.pressed('light'))
    -- CARGAR (systems/Carry, tras el paso de los jugadores): ARRIBA coge / lanza; AGACHADO + ARRIBA, con cuidado:
    -- lo deja al lado en vez de lanzarlo (el usuario: para no hacer explotar nada)
    if Input.pressed('grab') and not stunned then self.grabReq, self.grabCareful = true, Input.down('crouch') end
    local hCrouch = Input.down('crouch')
    self:updateWear(dt, hCrouch, self.grabReq)      -- (ponerse lo que se lleva: PlayerHelmet.lua)
    local inX = Input.down('move_left') and -1 or (Input.down('move_right') and 1 or 0)
    self.inMoveX, self.inCrouch = inX, hCrouch
    if pJump   then self.inJumpN   = (self.inJumpN or 0) + 1 end
    if pCrouch then self.inCrouchN = (self.inCrouchN or 0) + 1 end
    -- Nivel Flappy: vuela (aletear y moverse a los lados dentro de la ventana) — PlayerFlight.lua —
    if self.flight then return self:updateFlight(dt, level, pJump, inX) end

    -- Ground pound: agacharse (pulsar) en el aire o nadando
    if pCrouch and not self.onGround and not stunned
       and not self.gpPhase and not self.dropping
       and (not self.crouching or self:canStand(level)) then     -- (en un túnel bajo no cabe)
        self.gpPhase, self.gpT = 'windup', 0
        self.vx, self.vy = 0, 0
        self.crouching = false
        self.puff = PUFF_SCALE
        Sound.play('gpStart')
        fx(self, 'gp_start', self.x, self.y)
    end
    if self.gpPhase then
        self:updateGroundPound(dt, level)
        self:actionPose(dt, 0)
        return
    end

    local moveX=0
    -- Agacharse: en el suelo (también bajo el agua) no se anda, pero se puede
    -- saltar (salto agachado). En el aire solo sigue agachado quien saltó
    -- agachado, mientras mantenga agachar. Sin sitio para ponerse de pie
    -- (hueco de 1 casilla de alto) sigue agachado pase lo que pase.
    local wantCrouch = hCrouch
    if self.onGround then
        self.crouching = (wantCrouch and not stunned) or (self.squashT or 0) > 0   -- (aplastado: aunque esté aturdido)
    else
        self.crouching = self.crouching and wantCrouch
    end
    if not self.crouching and not self:canStand(level) then self.crouching = true end

    -- Bajar por plataforma traspasable: hay que MANTENER agachado DROP_DELAY
    -- segundos (margen contra agachados accidentales). Las plataformas no
    -- traspasables nunca dejan bajar.
    local dropTop = (self.crouching and self.onGround) and dropPlatformTop(self, level) or nil
    if dropTop then
        self.dropHoldT = self.dropHoldT + dt
        if self.dropHoldT >= DROP_DELAY then
            self.dropHoldT = 0
            self.dropping  = true
            self.dropTop   = dropTop
            self.onGround  = false
            self.crouching = false
            self.vy        = DROP_PUSH
        end
    else
        self.dropHoldT = 0
    end

    -- Agachado en el suelo no se anda; en el aire (salto agachado) sí se dirige
    if (not self.crouching or not self.onGround) and not locked then
        if Input.down('move_right') then moveX=1 end
        if Input.down('move_left')  then moveX=-1 end
    end
    -- SALTO VARIABLE: soltar mientras sube corta el salto (solo si se vio mantenido tras saltar)
    if self.jumpV0 and not self.onGround and self.vy < 0 then
        if Input.down('jump') then
            self.jumpHeldSeen = true
        elseif self.jumpHeldSeen then
            local cut = self.jumpV0 * JUMP_CUT
            if self.vy < cut then self.vy = cut end
            self.jumpV0 = nil
        end
    elseif self.onGround or self.vy >= 0 then
        self.jumpV0 = nil
    end
    -- JUMP BUFFER (~0,1 s): saltar justo antes de tocar el suelo, sin saltos en el aire que gastar, salta al aterrizar
    local wantJump = pJump
    if pJump and not stunned and self.jumpsLeft <= 0 and not self.onGround then
        self.jumpBufT = JUMP_BUFFER
    elseif (self.jumpBufT or 0) > 0 then
        self.jumpBufT = math.max(0, self.jumpBufT - dt)
        if self.onGround and self.jumpsLeft > 0 and not stunned then wantJump, self.jumpBufT = true, 0 end
    end
    if wantJump and not stunned and not stopped then
        local crouchJump = self.crouching and self.onGround and (self.squashT or 0) <= 0
        if not self.crouching or crouchJump then
            self:jump()
            -- Salto agachado con dirección: sale ya lanzado hacia ese lado
            if crouchJump and inX ~= 0 and not locked then
                local liqM = (self.inWater and self.liquid) and self.liquid.speedMult or 1
                self.vx = inX * ADV_MOVE_SPD * moveK(self) * liqM * (self.speedMult or 1)
                self.facing = inX
            end
        end
    end

    -- Materiales: el líquido en el que está y la superficie que pisa
    local liq    = self.inWater and self.liquid or nil
    local ground = (self.onGround and self.groundDef) and self.groundDef.mat or nil
    local speedM = liq and liq.speedMult   or 1.0
    -- (las zonas de gravedad: systems/Gravity; el cuerpo de un jefe — el Espejo, `bossBody` — no: los jefes no)
    local gravK  = self.bossBody and 1 or Gravity.k(level, self.x, self.y)
    local gravM  = (liq and liq.gravityMult or 1.0) * gravK
    local fric   = self.onGround and ADV_FRICTION * (ground and ground.friction or 1) or ADV_AIR_FRIC
    local walkM  = ground and ground.speedMult or 1
    local convey = ground and ground.conveyor  or 0

    if self.hurtT > 0 then self.hurtT = math.max(0, self.hurtT - dt) end

    -- (lanzado de lado: el impulso se mantiene mientras dura el bloqueo)
    if (self.ctrlLockT or 0) <= 0 and not stopped then
        self.vx = self.vx + (moveX*ADV_MOVE_SPD*moveK(self)*speedM*walkM*(self.speedMult or 1) - self.vx)*fric*dt
    end
    self.vy = Gravity.fall(self.vy, ADV_GRAVITY*gravM*dt, gravK, nil, dt)     -- (en gravedad baja cae flotando: systems/Gravity)
    if liq then self.vy=self.vy+(-self.vy*liq.drag*dt) end

    -- (resaca: el agua que baja arrastra hacia un lado — Floods.currentAt; igual en la predicción online)
    local current = (liq and level.floods and level.floods[1]) and Floods.currentAt(level, self.x, self.y) or 0
    -- (de pie sobre un cuerpo que se mueve — un platillo de la Balanza, una caja empujada —: se va con él;
    -- Entities.solidBodies mide cuánto se movió)
    local ride = self.standBody
    local rdx, rdy = 0, 0
    if ride and ride.alive ~= false and ride.moves then rdx, rdy = ride.stepDx or 0, ride.stepDy or 0 end
    -- (de pie en una Cinta transportadora: su superficie lo lleva — `surfaceVx`, mechanisms/conveyor.lua —; en la
    -- escalera, la regla de los escalones bajos lo sube peldaño a peldaño)
    if ride and ride.alive ~= false and ride.surfaceVx and ride.surfaceVx ~= 0 and not self.bossBody then rdx = rdx + ride.surfaceVx * dt end
    self.rideBody, self.standBody = ride, nil
    local wind = Push.player(self, level, dt)       -- (el aire que sopla: Soplón, Ventisca, Géiser — systems/Push)
    local vyMove, wasGround, wasGP = self.vy, self.onGround, self.gpPhase
    self:moveSteps(level, (self.vx + convey + current + wind)*dt + rdx, self.vy*dt + rdy)
    -- (solo dibujo: polvo al aterrizar fuerte y un achatado corto; polvo al derrapar dando la vuelta)
    local feetY = self.y + OUTER_YOFF * (self.sizeK or 1) + self.h / 2
    if self.onGround and not wasGround and not self.inWater then
        if vyMove > LAND_DUST_VY then fx(self, 'land_dust', self.x, feetY) end
        if vyMove > LAND_SQ_VY then self.landSq = 1 end
        if vyMove > LAND_HARD_VY and not wasGP and not self.moveK then
            local k = math.min(1, (vyMove - LAND_HARD_VY) / (LAND_HARD_MAX - LAND_HARD_VY))
            self.landPoseT, self.landStopT, self.vx = LAND_POSE_T, LAND_POSE_T, 0           -- (y su pose: actionPose)
            Sound.play('landHard', 1.1 - 0.25 * k, 0.6 + 0.4 * k)
        end
    end
    if self.onGround and moveX ~= 0 and self.vx * moveX < -ADV_MOVE_SPD * 0.5 and not self.inWater then
        self.skidT = (self.skidT or 0) - dt
        if self.skidT <= 0 then self.skidT = 0.07; fx(self, 'skid_dust', self.x - moveX * 10, feetY) end
    end
    if (self.landSq or 0) > 0 then self.landSq = math.max(0, self.landSq - dt / LAND_SQ_T) end
    -- CORRIENDO por el suelo: polvito detrás (que se vea la diferencia con andar; el usuario). Solo dibujo
    if self.onGround and not self.inWater and not self.moveK and Input.down('run')
       and math.abs(self.vx) > ADV_MOVE_SPD * PlayerAdventure.WALK_K * 1.05 then
        self.runDustT = (self.runDustT or 0) - dt
        if self.runDustT <= 0 then
            self.runDustT = 0.06
            fx(self, 'run_dust', self.x - (self.vx > 0 and 1 or -1) * 14, feetY)
        end
    end
    self.rideBody = nil
    -- (disparado fuerte por una catapulta contra el techo: pierde 1 y queda aturdido — systems/HardLaunch)
    if self.hardLaunch then HardLaunch.player(self, level, vyMove) end

    self:updateSplash(dt, level)
    self.prevInWater = self.inWater
    self.prevLiquid  = self.liquid

    if self.vx>20 then self.facing=1 elseif self.vx<-20 then self.facing=-1 end

    local moving  = math.abs(self.vx)>20
    local falling = not self.onGround and self.vy>0
    local rising  = not self.onGround and self.vy<0

    if rising then
        self.frame=2; self.animT=0
    elseif falling then
        self.animT=self.animT+dt
        if self.animT>=1/FALL_FPS then
            self.animT=self.animT-1/FALL_FPS
            self.frame=(self.frame==1) and 3 or 1
        end
    elseif self.crouching then
        self.frame=5; self.animT=0   -- frame agachado
    elseif moving then
        self.animT=self.animT+dt
        if self.animT>=1/WALK_FPS then
            self.animT=self.animT-1/WALK_FPS
            self.frame=(self.frame==3) and 2 or 3
            if self.frame==3 then self.puff=1.08; Sound.play('step') end
        end
    else
        self.frame=3; self.animT=0
    end

    -- Aplastado: agachado (sprite) desde el golpe, también en el saltito; y
    -- el salto agachado también se ve agachado
    if (self.squashT or 0) > 0 or self.crouching then self.frame, self.animT = 5, 0 end
    self:actionPose(dt, moveX)

    self.puff=self.puff+(1-self.puff)*PUFF_SPD*dt

    self:updateDrowning(dt, level)
    self:updateFrost(dt, level)
    self:updateAirBarAnim(dt)
end

-- ── POSES DE ACCIÓN (0.5.190, el usuario aprobó cada una — src/player/PlayerSprite.lua, docs/gameplay/player.md —): al
-- final del paso, encima del cuadro de siempre, por prioridad. Solo es el NÚMERO de la pose (lo visual: viaja como
-- `frame`); no cambia nada de la simulación. Los actores de las cinemáticas (`basicPoses`) no las usan: sus películas
-- se aprobaron con las poses de siempre
local PSP = require 'src/player/PlayerSprite'
local LOOK_HOLD, IDLE_LONG_AT, IDLE_LONG_T = 0.6, 5, 1.25
local function tick(self, k, dt) local v = self[k]; if v and v > 0 then self[k] = math.max(0, v - dt) end end
function PlayerAdventure:actionPose(dt, moveX)
    if self.dying or self.basicPoses or self.flight then return end
    for _, k in ipairs({ 'landPoseT', 'throwPoseT', 'pushPoseT' }) do tick(self, k, dt) end
    local still = self.onGround and math.abs(self.vx or 0) < 20 and not self.inWater
    self.lookUpT = (still and not self.crouching and not self.carrying and Input.down('grab')) and (self.lookUpT or 0) + dt or 0
    self.lookDownT = (still and self.crouching and Input.down('crouch')) and (self.lookDownT or 0) + dt or 0
    local idle = still and not self.crouching and (moveX or 0) == 0 and self.frame == 3 and not self.carrying
    self.idleLongT = idle and (self.idleLongT or 0) + dt or 0
    local p
    if self.victory then p = PSP.VICTORY
    elseif self.gpPhase then p = 2                                -- (el ground pound: el cuadro de salto de siempre)
    elseif (self.throwPoseT or 0) > 0 then p = PSP.THROW
    elseif self.onGround and not self.inWater and (self.landPoseT or 0) > 0 then p = PSP.LAND
    elseif self.onGround and (self.pushPoseT or 0) > 0 then p = PSP.PUSH
    elseif self.lookUpT >= LOOK_HOLD then p = PSP.LOOK_UP
    elseif self.lookDownT >= LOOK_HOLD then p = PSP.CROUCH_LOOK_DOWN
    elseif self.idleLongT >= IDLE_LONG_AT then
        p = PSP.IDLE_LONG
        if self.idleLongT >= IDLE_LONG_AT + IDLE_LONG_T then self.idleLongT = 0 end   -- (y vuelta a esperar)
    end
    if p then self.frame = p end
end

-- ── Partes (el resto de PlayerAdventure.lua, por sistemas) ────────────────────
P.PUFF_SCALE = PUFF_SCALE; P.PUFF_SPD = PUFF_SPD; P.DROWN_TOTAL = DROWN_TOTAL; P.DROWN_CHIME_INT = DROWN_CHIME_INT; P.DROWN_CHIMES = DROWN_CHIMES
P.DROWN_AUDIO_DUR = DROWN_AUDIO_DUR; P.AIR_BAR_W = AIR_BAR_W; P.AIR_BAR_H = AIR_BAR_H; P.GP_WINDUP = GP_WINDUP; P.GP_SPEED = GP_SPEED
P.GP_WATER = GP_WATER; P.GP_PUSH_VX = GP_PUSH_VX; P.GP_PUSH_VY = GP_PUSH_VY; P.GP_STUN = GP_STUN; P.fx = fx
P.DIR_UP = DIR_UP; P.DIR_DOWN = DIR_DOWN; P.DIR_LEFT = DIR_LEFT; P.DIR_RIGHT = DIR_RIGHT; P.SPRITE_H = SPRITE_H
P.OUTER_YOFF = OUTER_YOFF; P.OUTER_W = OUTER_W; P.OUTER_H = OUTER_H; P.HURT_FLASH = HURT_FLASH; P.INNER_W = INNER_W; P.INNER_H = INNER_H; P.SQUASH_K = SQUASH_K
require('src/player/PlayerCollision')(PlayerAdventure, P)
require('src/player/PlayerAir')(PlayerAdventure, P)
require('src/player/PlayerGroundPound')(PlayerAdventure, P)
require('src/player/PlayerRender')(PlayerAdventure, P)
require('src/player/PlayerGulp')(PlayerAdventure, P)
require('src/player/PlayerFlight')(PlayerAdventure, P)
require('src/player/PlayerPowerups')(PlayerAdventure, P)
require('src/player/PlayerHelmet')(PlayerAdventure, P)
dropPlatformTop, ICE_FREE_INV, ICE_MASH, loadSprites = P.dropPlatformTop, P.ICE_FREE_INV, P.ICE_MASH, P.loadSprites

return PlayerAdventure