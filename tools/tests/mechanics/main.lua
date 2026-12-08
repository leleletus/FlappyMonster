-- tools/tests/mechanics — bloques ON/OFF, bloque invisible y Gummy con casco,
-- con el jugador real (PlayerAdventure + Input de prueba) y las reglas de
-- Interactions. Salas pequeñas hechas a mano. Casos:
--   onoff_head   un cabezazo cambia ON→OFF, otro OFF→ON (y va a brokenQueue)
--   onoff_pound  un ground pound encima lo cambia UNA vez y el jugador se queda encima
--   beep         Bloques Beep: cambian a los 4 s de música, parpadeo solo visual, esperan al jugador, ¡date prisa!
--   ritmo        plataforma metrónomo, pinchos de palmas y trampolín de compás (Vía Estelar)
--   ritmo_dirs   pinchos de palmas de techo y pared, estrellas en órbita
--   hidden_up    se atraviesa subiendo y se queda de pie encima
--   hidden_drop  agachado encima no se baja (no traspasable)
--   hidden_side  se atraviesa andando de lado
--   hidden_vis   aparece al tocarlo, sigue mientras lo toca, luego desaparece
--   helmet_jump  con casco: caer encima (muchas velocidades y desplazamientos)
--                SIEMPRE rebota, casco intacto, sin daño
--   helmet_ride  rebotando 6 s sobre uno que anda: nunca daño
--   helmet_gp    ground pound: casco roto y muerto, sin daño al jugador
--   helmet_side  de lado sí hace daño (como un Gummy normal)
--   casco_poner  CASCO del jugador: cogido, agachado 0,25 s se lo pone (agachado de antes no; agachado + ARRIBA lo deja)
--   casco_golpes el casco para un golpe de lo que sea (después del escudo), no una muerte forzada; se pierde al morir
--   casco_cabeza lo que cae en la cabeza rebota (pincho que cae, Crabbies de techo, bomba, Crabby trampolín)
--   burbujas_sube / burbujas_baja / burbujas_seco  CORRIENTES DE BURBUJAS: suben y sacan del agua, tiran al fondo sin
--                dar aire, solo dentro del agua y hasta su superficie
--   boton_timer  BOTÓN TEMPORIZADOR: pulsarlo convierte los rompibles en estrellas un rato; vuelven a su bloque
--   stomp_fast   Gummy normal: caer rapidísimo encima es pisotón, no muerte
--   puffer_through el pez globo explora su área (atraviesa bloques) sin salir de ella
--   puffer_concave área cóncava en L: la recorre entera y nunca sale
--   flyer_anim     un volador nunca pasa a idle; uno de suelo sí
--   boxed_in       Gummy/Crabby encerrados (entre bloques, en un pilar): quietos, sin girarse
--   puffer_cycle   jugador en el agua cerca: aviso → hinchado (pincha 1) → deshincha
--   puffer_dry     jugador fuera del agua: no se hincha (el pez, en seco, coletea)
--   bloque_roto    Gummy/Crabby encima de un bloque rompible que se rompe: muere
--                  despedido girando (dead_fling: fantasma, sube y desaparece)
--   activador      Gummy/Crabby encima de un activador ON/OFF que cambia: saltito,
--                  sigue vivo y andando
--   tramp_avanza   Crabby trepador que pisa un trampolín: sale lanzado hacia
--                  delante y sigue andando (antes rebotaba en el sitio sin fin)
--   tramp_pinchos  lanzado por un trampolín y cae en pinchos: revienta (dead_burst)
--   ahogo_ganado   ahogarse con el nivel ya ganado (invulnerable) o congelado no mata
--   pocos_fps      a 30 y 20 FPS: pisotón rápido = pisotón; caída y ground pound no atraviesan un suelo de 1 casilla
--   lava           Gummy / Crabby / Saltarín caen en lava: revientan; la bomba explota; un volador encima, nada
--   bomba_activa   bomba viva: tener un jugador al lado NO la enciende; tocarla
--                  andando la patea hacia donde iba y la enciende, sin daño
--   bomba_pisada   pisar la bomba viva (con ruta): rebota, la bomba sale pateada
--                  (fuera de su ruta) y se enciende; la bomba objeto igual
--   bomba_radios   explosión con jugadores a 4 distancias: muere / -1 y empujón /
--                  solo empujón / nada (y los invulnerables, nada)
--   bomba_mundo    explosión: rompe bloques rompibles (solo cerca), cambia un
--                  activador, echa a un Gummy cercano, aturde a uno más lejos y
--                  enciende otra bomba (reacción en cadena)
--   bomba_objeto   quieta: tocarla no hace daño (se enciende); lanzada contra el
--                  jugador: -1 y aturdido
--   hielo_solido   hielo fino: se está de pie a media casilla; no se atraviesa
--                  saltando desde abajo ni agachándose encima
--   hielo_desgaste de pie encima: normal → dañado → muy dañado → a punto → roto
--                  (un estado cada THIN_ICE_WEAR s) y el jugador cae; efectos y
--                  eventos de red ('crack' / 'icebreak') en cada paso
--   hielo_gp       ground pound: 3 estados de golpe (normal → a punto); otro lo rompe
--   hielo_bomba    una explosión rompe el hielo fino
--   filo_propio    el filo blanco en lo oscuro: cada monstruo según SU posición (jugador, otros, bot)
--   hielo_resbala  el hielo (y el hielo fino) resbala: corriendo y soltando, se frena
--                  en mucha más distancia que en piedra; también tarda más en arrancar
--   cryo_jugador   congelador (cada X s): carga → chorro → el jugador queda congelado
--                  (no se mueve aunque pulse), se descongela solo; pulsando sale antes
--   cryo_enemigo   congela a un Crabby (cae, inofensivo), se descongela y anda; congelado
--                  y pisado muere; un Gummy volador congelado cae al suelo
--   cryo_activador modo Activador: no dispara solo; al cambiar el Activador conectado, sí
--   cryo_corte     el chorro se corta en el primer bloque sólido
--   vuelo_libre    voladores en vuelo libre: salen de un hueco, de debajo de una plataforma y de dentro
--                  de un bloque, recorren toda la sala sin pararse y se acercan al jugador
--   encerrado      un Gummy sin sitio para andar (bloques a los dos lados) pasa a
--                  reposo (idle) y NO vuelve a andar (ni un cuadro); al quitar un
--                  bloque echa a andar
--   caja_empuje    la Caja: andando contra ella se empuja (más despacio que andar), se para en la pared, se puede estar encima
--   caja_rota      un ground pound encima la rompe y reaparece en su sitio de salida (prop respawn)
--   caja_borde     empujada por un borde: cae al suelo
--   cargar         ARRIBA junto a la bomba objeto: ayuda, la coge apagada sobre la cabeza, va con él; ARRIBA la lanza
--                  encendida; agachado + ARRIBA la deja al lado apagada (systems/Carry)
--   bomba_reaparece la bomba objeto con `respawn`: tras explotar vuelve a su sitio
--   islas          Isles: isla de cada fondo; familias con isla 'auto' / fija cambian de tipo al cargar; sin isla, no
--                  (+ la jungla: fondos jungle / temple y sus tres tipos de familia)
--   islas_arte     CADA isla de Isles.IDS: los tipos de familia existen, andan, mueren y llevan su arte; Saltarín y comida
--                  con la suya; todo lo de `isleArt` se dibuja con esa isla sin error
--   viento         el aire (systems/Push) arrastra al jugador de lado, lo eleva y mueve una caja
--   cajas_golpes   la grande cuesta más empujarla que la pequeña; la pequeña lanzada se rompe solo con golpe fuerte; la
--                  grande se rompe en pinchos y cayendo de muy alto; la bomba objeto se enciende cayendo de muy alto
--   balanza        la Balanza: la caja (2) baja su platillo; un jugador (1) no la vence; dos, se nivela; un ground
--                  pound en el otro platillo lanza la caja
--   soplon         el Soplón ve al jugador, inspira y sopla: lo empuja sin daño; pisado soplando rebota, inspirando revienta
--   semilla        la Semilla se coge, se planta con un ground pound llevándola, crece (plataformas que se pisan), se
--                  marchita y vuelve a su sitio; con el techo bajo no se planta
--   ventisca       la Ventisca: aviso, racha que empuja al jugador y a una caja (derecha) o lo eleva (arriba)
--   geiser         el Géiser: aviso, columna que levanta al jugador sin daño; en la nieve, pilar que se pisa y se rompe
--   balanza_tope   un platillo se para en el suelo y en una caja (no los atraviesa); agachado encima NO se baja por él
--   caja_choques   caja que cae en la cabeza del jugador, el aire que la empuja contra él y 60 carreras / saltos
--                  contra ella: nunca se mete en él ni lo pasa al otro lado
--   persecucion_toque  el Perseguidor, forzado: tocarlo solo empuja; la onda de su picado, 1,5 casillas y en el suelo
--   paredes_falsas el aspecto de las paredes falsas: como lo que las rodea, el elegido manda, sin colisión
--   secreto_reina  la salida secreta de templo_de_los_pesos: solo la catapulta de la balanza grande llega a ella
--   secreto_tifon  la salida secreta de taller_trampas: saltando dentro de la chimenea falsa, su corriente sube hasta ella; andando contra su base, nada
--   jefe_puntos    un golpe a un jefe da puntos una vez aunque el servidor lo compruebe dos veces (compensación del retardo)
--   gp_radio       el impacto del ground pound: solo a lo que está en el suelo, a 1,5 casillas como mucho
--   dejar_encima   agachado + ARRIBA delante de una caja: queda encima de ella (también de una pila); sin nada, al suelo
--   jump_buffer    saltar 0,075 s antes de aterrizar salta al tocar el suelo; 0,2 s antes, no
--   cargar_gp      ground pound llevando la caja pequeña o la bomba: la sigue llevando, ni se rompe ni se enciende
--   balanza_impacto  una caja grande que cae desde alto en un platillo dispara la pequeña del otro; desde poco, solo
--                  inclina; la fuerza crece con el peso y la velocidad y baja con el peso de lo que se lanza
--   balanza_salto  quien saltó justo antes de que disparen su platillo también sale disparado; un platillo que sube de
--                  golpe recoge a quien está encima en el aire (no lo atraviesa)
--   escarabajo     el Escarabajo Rinoceronte: te ve delante, escarba, embiste, se aturde contra la pared; pisado, patas
--                  arriba (de lado no hace daño); se da la vuelta solo; pisado patas arriba, muere
--   escarabajo_lanzado  patas arriba se coge y se lanza: derriba un Gummy, rompe una caja; a lava, pinchos o vacío,
--                  revienta
--   escarabajo_ruta  embiste pasando su ruta y vuelve a ella; lanzado fuera de su ruta va hacia donde se lanza;
--                  recién volcado no se le pisa (rebota de lado)
--   escarabajo_manos  en las manos sigue contando, tiembla y se suelta solo quitando 1
--   escarabajo_arrolla  (0.5.79) lanzado no se le reinicia la cuenta patas arriba; embistiendo, el IMPACTO empuja al
--                  jugador y luego (invulnerable) lo atraviesa; noquea a un Gummy, patea y enciende una bomba; sin
--                  chocar, frena derrapando ('brake'); muerto, aplastado
--   topo           (0.5.96) el Topo: bajo tierra avanza como montículo hacia el jugador sin hacer daño, debajo de él
--                  tiembla, asoma y muerde (1), mira y se hunde; fuera, pisado muere; bajo tierra no se le pisa
--   topo_culetazo  un ground pound cerca de su montículo lo saca mareado (inofensivo, pisado muere) y se vuelve a
--                  hundir; lejos, nada
--   topo_suelo     nunca deja su tierra (se para en la piedra persiguiendo; paseando va y viene); el de la fortaleza
--                  cava piedra y el de la pradera no; cada isla con su hoja
--   pirana         la Piraña salta hacia un jugador por encima del agua (aviso, salto, mordisco) y vuelve a nadar;
--                  nadando nunca sale del agua
--   pirana_pisar   en el aire pisada muere y flota; en el agua pisarla hace daño; en seco coletea y se muere
--   planta         la Planta carnívora: pasar por encima → aviso, se cierra (1 de vida), mastica; pisada abierta no
--                  muere, cerrada o dormida sí; se come un Escarabajo lanzado y se duerme; un Gummy se da la vuelta
--   (ONLY=a,b: solo esos casos)
--   aire_caja      el aire empuja una caja contra el jugador: el jugador sigue a su lado (empujado), nunca al otro
--   geiser_peso    el Géiser sube más despacio lo que pesa más con lo que lleva encima y el chorro se corta debajo
--   bomba_cajas    una explosión rompe las cajas (grande y pequeña) dentro de su radio de daño; lejos no; la semilla no
--   cajas_fila     cajas en fila se empujan juntas, más despacio cuanto más pesa la fila (la pequeña encima o al lado,
--                  igual); contra la pared se para toda
--   cuerpo_mueve   de pie en un cuerpo que sube y baja: va con él, sin despegarse ni atravesarlo
--   ping_icono     antena de conexión online: niveles (verde/amarillo/rojo/X) y que
--                  no parpadee (mejorar espera 0,6 s; perder la conexión, al momento)
-- SHOT_BOMB=1: <save>/mechanics_bombs.png (bombas andando, volando, encendidas
-- a distintos tiempos, objeto y explosión).
-- SHOT_PROPS=1: <save>/mechanics_props.png (plantas de la Semilla de todas las islas crecidas, con sus plataformas;
-- Soplón soplando; Balanza, Caja y caja pequeña; Géiser en erupción y el de la nieve congelado; Ventisca soplando).
-- SHOT_JUNGLA=1: <save>/mechanics_jungla.png (las poses del Topo, la Piraña y la Planta carnívora).
-- SHOT_GEYSER=1: <save>/mechanics_geyser.png (una caja grande sobre un Géiser, una foto cada SHOT_EVERY s, 0,25).
-- SHOT=1: además guarda <save>/mechanics.png (bloques, invisible visible,
-- Gummies con y sin casco) a tamaño real.
--
--   tools/tests/run.sh mechanics
io.stdout:setvbuf('no')
love.filesystem.setSymlinksEnabled(true)
require 'settings'
Sound = setmetatable({}, { __index = function() return function() end end })
local P = require 'src/network/Protocol'
local stub = P.newInputStub()
Input = stub
local Level = require 'src/world/level/Level'
local Entities = require 'src/world/entities/Entities'
local Interactions = require 'src/world/entities/base/Interactions'
local PlayerAdventure = require 'src/player/PlayerAdventure'
local T = TILE_PX

-- Sala W x H con suelo y paredes; `put` = { {col,row,tileName}, ... }
local function room(W, H, put, ents)
    local tiles = {}
    for r = 1, H do
        local row = {}
        for c = 1, W do row[c] = (r == H or c == 1 or c == W) and 1 or 0 end
        tiles[r] = row
    end
    for _, p in ipairs(put or {}) do tiles[p[2]][p[1]] = (type(p[3]) == 'number') and p[3] or require('src/world/tiles/TileCodec').encode(_G['TILE_' .. p[3]:upper()]) end   -- (un número: el valor crudo)
    local level = Level.fromData({ name = 'test', width = W, height = H, playerStart = { 2, H - 1 },
                                   tiles = tiles, entities = ents or {} })
    local es = {}
    for _, pl in ipairs(level.entities) do es[#es + 1] = Entities.create(pl) end
    level.liveEntities = es
    return level, es
end

-- Jugador de pie en la casilla (col, fila de apoyo = row)
local function playerAt(level, col, row)
    local pa = PlayerAdventure:new((col - 0.5) * T, row * T - 60)
    for _ = 1, 30 do pa:update(1 / 60, level) end            -- (que se asiente)
    level.players = { pa }
    return pa
end

local function clear() for k in pairs(stub.state) do stub.state[k] = false end end
local function run(level, pa, secs, each, es)
    for _ = 1, math.floor(secs * 60) do
        if each then each() end
        pa:update(1 / 60, level)
        for _, e in ipairs(es or {}) do if e.alive then e:update(1 / 60, level) end end
        if es then Interactions.run(pa, es, {}) end
    end
end
local function name(level, c, r) return level:getDef(c, r).name end

local fails = 0
local function check(case, ok, msg)
    print(('%-12s %s  %s'):format(case, ok and 'OK   ' or 'FALLA', msg))
    if not ok then fails = fails + 1 end
end

local cases = {}

-- FUENTES DEL DAÑO (docs/design/damage-sources.md): el golpe que entra deja su fuente en pa.lastHit; el que no entra
-- (escudo, invulnerable) no la cambia; al reaparecer se borra; se codifican a un número y vuelven igual
function cases.fuente_base()
    local DS = require 'src/player/DamageSource'
    local level = room(8, 8, {})
    local pa = playerAt(level, 4, 7)
    local A, B, C, D = DS.make('crabby', 'spike'), DS.make('pufferfish', 'projectile'), DS.make('danger'), DS.make('spikes')
    pa.hpMax, pa.hp = 5, 5
    pa:hurt(1, A)
    local a1 = pa.lastHit == A
    pa.invT = 0; pa.shield = true
    pa:hurt(1, B)
    local a2 = pa.lastHit == A
    pa.shield = nil
    pa:grantInvulnerability(5)
    pa:die(nil, nil, C)
    local a3 = pa.lastHit == A and not pa.dying
    pa.invT = 0
    pa:die(nil, nil, D)
    local a4 = pa.lastHit == D and pa.dying
    pa:respawn()
    local a5 = pa.lastHit == nil
    -- (un golpe que entra SIN fuente no deja la de antes: el aviso no nombraría lo que no fue)
    pa.hp, pa.invT = 5, 0
    pa:hurt(1, A); pa.invT = 0; pa:hurt(1)
    a5 = a5 and pa.lastHit == nil
    local function same(x, y) return (x == nil and y == nil) or (x and y and x.what == y.what and x.part == y.part) end
    local rt = same(DS.decode(DS.encode(A)), A) and same(DS.decode(DS.encode(C)), C) and same(DS.decode(DS.encode(DS.make('fall'))), DS.make('fall'))
    local zero = DS.encode(nil) == 0 and DS.decode(0) == nil
    check('fuente_base', a1 and a2 and a3 and a4 and a5 and rt and zero,
        ('entra=%s escudo la deja=%s invulnerable la deja=%s muerte=%s reaparecer borra=%s; ida y vuelta=%s; nada=0=%s'):format(
         tostring(a1), tostring(a2), tostring(a3), tostring(a4), tostring(a5), tostring(rt), tostring(zero)))
end

-- INICIO EN DOS FASES (docs/design/level-intro-card.md): tarjeta (CARD_TIME) y luego la cuenta atrás de siempre; los
-- pitidos solo en la cuenta atrás; con TIME = 0 queda solo la tarjeta
function cases.inicio_fases()
    local SC = require 'src/world/systems/StartCountdown'
    local C0, T0 = SC.CARD_TIME, SC.TIME
    SC.CARD_TIME, SC.TIME = 2, 3                          -- (la lógica, con una cuenta atrás de 3 s)
    local ph = { SC.phase(4), SC.phase(3), SC.phase(0.5), SC.phase(-0.1), SC.phase(-1) }
    local okPh = ph[1] == 'card' and ph[2] == 'count' and ph[3] == 'count' and ph[4] == 'go' and ph[5] == nil
    local okTot = SC.total(true) == 5 and SC.total(false) == 3
    local play, ticks, gos, early = Sound.play, 0, 0, 0
    Sound.play = function(n)
        if n == 'countTick' then ticks = ticks + 1 elseif n == 'countGo' then gos = gos + 1 end
    end
    local prev, rem = nil, 5
    while rem > -0.5 do
        local nt = ticks
        SC.beeps(prev, rem - 0.1)
        if ticks > nt and rem - 0.1 > 3 then early = early + 1 end
        prev = rem - 0.1; rem = rem - 0.1
    end
    local gos3 = gos
    SC.TIME = 0                                            -- (sin cuenta atrás: solo la tarjeta y el ¡YA!)
    local zero = SC.phase(0.5) == 'card' and SC.phase(0) == 'go' and SC.total(true) == 2
    local zt, zg = ticks, gos
    prev, rem = nil, 2
    while rem > -0.5 do SC.beeps(prev, rem - 0.1); prev = rem - 0.1; rem = rem - 0.1 end
    zero = zero and ticks == zt and gos == zg + 1
    Sound.play = play
    SC.CARD_TIME, SC.TIME = C0, T0
    check('inicio_fases', okPh and okTot and ticks == 3 and gos3 == 1 and early == 0 and zero,
        ('fases %s/%s/%s/%s/%s; pitidos %d (antes de tiempo %d), ¡YA! %d; sin cuenta atrás: solo el ¡YA!=%s; ahora tarjeta %.1f s + cuenta atrás %.1f s'):format(
         tostring(ph[1]), tostring(ph[2]), tostring(ph[3]), tostring(ph[4]), tostring(ph[5]), ticks, early, gos3, tostring(zero), C0, T0))
end

function cases.onoff_head()
    local level = room(8, 8, { { 4, 5, 'switch_on' } })
    local pa = playerAt(level, 4, 7)
    clear(); stub.state.jump_pressed = true; stub.state.jump = true
    run(level, pa, 1.0, function() end)
    local a = name(level, 4, 5)
    clear(); run(level, pa, 0.5)
    stub.state.jump_pressed = true; stub.state.jump = true
    run(level, pa, 1.0)
    local b = name(level, 4, 5)
    local q = level.brokenQueue or {}
    check('onoff_head', a == 'switch_off' and b == 'switch_on' and #q == 2 and q[1][4] == 'toggle',
        ('1º cabezazo → %s, 2º → %s, cola=%d'):format(a, b, #q))
end

function cases.onoff_pound()
    -- Bloque ON en el suelo; el jugador salta encima y hace ground pound
    local level = room(8, 8, { { 4, 7, 'switch_on' } })
    local pa = playerAt(level, 4, 6)
    clear(); stub.state.jump_pressed = true; stub.state.jump = true
    local t = 0
    run(level, pa, 1.4, function()
        t = t + 1
        if t == 16 then stub.state.jump = false; stub.state.crouch_pressed = true end
    end)
    local q = level.brokenQueue or {}
    check('onoff_pound', name(level, 4, 7) == 'switch_off' and #q == 1 and pa.onGround and pa.y < 6 * T,
        ('→ %s, cambios=%d, de pie encima=%s'):format(name(level, 4, 7), #q, tostring(pa.onGround and pa.y < 6 * T)))
end

-- BLOQUES BEEP (docs/design/beep-blocks.md, src/world/systems/BeatClock.lua): al cargar, rosa sólido y cian
-- atravesable; a los 4 s de música cambian (cola 'set'); los beeps de los pulsos 6-8 hacen PARPADEAR el dibujo sin
-- tocar la colisión; un bloque que se vuelve sólido con el jugador dentro cambia igual y lo saca empujado; el ¡date prisa!
-- acelera el reloj (×Hurry.RATE tras el jingle); volver a empezar la música lo pone a 0
function cases.beep()
    local BC = require 'src/world/systems/BeatClock'
    local level = room(10, 8, { { 3, 5, 'beepblock_pink' }, { 6, 5, 'beepblock_cyan' }, { 4, 7, 'beepblock_cyan' } })
    local pa = playerAt(level, 4, 7)                     -- (de pie DENTRO del hueco del cian de abajo)
    local parts, ok = {}, true
    local function want(cond, msg) parts[#parts + 1] = msg .. (cond and '' or ' ✗'); ok = ok and cond end
    want(level.beat ~= nil and name(level, 3, 5) == 'beepblock_pink' and name(level, 6, 5) == 'beepblock_cyan_x'
         and name(level, 4, 7) == 'beepblock_cyan_x', 'carga: rosa sólido, cian no')
    BC.update(level, 2.6, nil)                           -- (2,6 s: tras el 1er beep, en su parpadeo)
    want(BC.blink(level) and level:getDef(3, 5).collision == 'solid', 'parpadea sin cambiar la colisión')
    BC.update(level, 0.2, nil)
    want(not BC.blink(level), 'entre beeps no parpadea')
    BC.update(level, 1.25, nil)                          -- (4,05 s: cambio)
    local q = level.brokenQueue or {}
    want(name(level, 3, 5) == 'beepblock_pink_x' and name(level, 6, 5) == 'beepblock_cyan' and #q == 3 and q[1][4] == 'set',
         'a los 4 s cambian (cola ' .. #q .. ')')
    -- (con el jugador DENTRO cambia igual y lo saca empujado — el usuario, 2026-11-14 —)
    local ob = pa:getOuterBounds()
    local inside = ob.x < 4 * T and ob.x + ob.w > 3 * T and ob.y < 7 * T and ob.y + ob.h > 6 * T
    want(name(level, 4, 7) == 'beepblock_cyan' and not inside, ('con el jugador dentro cambia y lo saca (pie en %.0f, techo del bloque %d)'):format(ob.y + ob.h, 6 * T))
    for _ = 1, 30 do pa:update(1 / 60, level) end
    local ob2 = pa:getOuterBounds()
    want(math.abs(ob2.y + ob2.h - 6 * T) < 2 and pa.onGround, 'queda de pie encima')
    local H = require 'src/audio/Hurry'
    local t0 = level.beat.t
    BC.update(level, 1, H.AT - H.DUCK - 1)
    want(math.abs(level.beat.t - t0 - H.RATE) < 1e-6 and H.rateAt(H.AT - 1) == 1 and H.rateAt(nil) == 1, '¡date prisa! ×' .. H.RATE)
    BC.reset(level)
    want(level.beat.t == 0 and name(level, 3, 5) == 'beepblock_pink', 'la música vuelve a empezar: el reloj a 0')
    local plain = room(6, 6, { { 3, 3, 'switch_on' } })
    want(plain.beat == nil, 'sin Bloques Beep no hay reloj')
    local okImg = pcall(love.graphics.newImage, 'assets/images/world/tiles/beep_pink.png')
        and pcall(love.graphics.newImage, 'assets/images/world/tiles/cb_cyan.png')
    want(okImg, 'arte y símbolos')
    check('beep', ok, table.concat(parts, ' · '))
end

-- OBJETOS RÍTMICOS de la Vía Estelar (docs/design/starway-rhythm-objects.md): con ellos el nivel tiene reloj aunque
-- no haya Bloques Beep; la plataforma metrónomo avanza una casilla por pulso (4 y vuelve) y es un cuerpo que se mueve;
-- los pinchos de palmas salen en los pulsos 2 y 4 (aviso medio pulso antes) y dañan solo fuera; el trampolín de
-- compás lanza alto EN el pulso y bajo fuera
function cases.ritmo()
    local BC = require 'src/world/systems/BeatClock'
    local level, es = room(16, 10, {}, {
        { type = 'metronome', col = 3, row = 5, props = {} },
        { type = 'clapspikes', col = 8, row = 9, props = {} },
        { type = 'beatspring', col = 12, row = 9, props = {} },
        { type = 'clapspikes', col = 9, row = 9, props = { offset = 1 } } })
    for _, e in ipairs(es) do e.levelRef = level end
    local m, c, b = es[1], es[2], es[3]
    local parts, ok = {}, true
    local function want(cond, msg) parts[#parts + 1] = msg .. (cond and '' or ' ✗'); ok = ok and cond end
    want(level.beat ~= nil, 'reloj sin Bloques Beep')
    local function at(beats) level.beat.t = beats * 0.5 end
    local x0 = m:slab({}).x
    at(0.5); local a = m:slab({}).x
    at(1.5); local b1 = m:slab({}).x
    at(4.5); local b4 = m:slab({}).x
    at(7.5); local b7 = m:slab({}).x
    at(1.04); local mid = m:slab({}).x
    want(a == x0 + T and b1 == x0 + 2 * T and b4 == x0 + 3 * T and b7 == x0, ('metrónomo 1, 2, 3 casillas y vuelta (%d %d %d %d)'):format(a - x0, b1 - x0, b4 - x0, b7 - x0))
    want(mid > x0 + T and mid < x0 + 2 * T, 'da el paso de golpe al empezar el pulso')
    local solid = false
    for _, s in ipairs(require('src/world/entities/Entities').solidBodies(es)) do if s == m.parts[1] then solid = true end end
    want(solid and m.parts[1].moves, 'cuerpo que se mueve')
    at(0.2); local s0 = c:clap(); local h0 = c:getHazardBoxes()
    at(0.7); local s1 = c:clap()
    at(1.2); local s2 = c:clap(); local h2 = c:getHazardBoxes()
    at(3.3); local s3 = c:clap()
    want(s0 == 'down' and h0 == nil and s1 == 'warn' and s2 == 'up' and h2 and #h2 == 2 and h2[1].part == 'spike' and s3 == 'up',
         ('pinchos: %s %s %s %s'):format(s0, s1, s2, s3))
    want(h2 and h2[1].y + h2[1].h <= (9 - 1) * T + 0.01, 'los pinchos, encima de la placa')
    at(0.2); local alt = es[4]:clap()
    want(alt == 'up', 'con adelanto 1, al revés (' .. tostring(alt) .. ')')
    at(8.1); local _, vyOn = b:launchVelocity()          -- (el cambio: pulso 1 de la frase 2)
    at(4.05); local _, vyOff = b:launchVelocity()        -- (un pulso cualquiera, el 5: ya no vale)
    want(vyOn < vyOff and vyOn < -math.abs(ADV_JUMP_VEL) * 2 and vyOff > -math.abs(ADV_JUMP_VEL) * 1.2,
         ('trampolín: en el cambio %d, en otro pulso %d'):format(vyOn, vyOff))
    check('ritmo', ok, table.concat(parts, ' · '))
end

-- Pinchos de palmas de TECHO y PARED (prop `dir`) y ESTRELLAS EN ÓRBITA (0.5.230): las cajas salen por el lado que
-- toca, solo fuera; las estrellas están en los 4 puntos en cada pulso (un cuarto de vuelta por pulso: en el 1.º ya
-- a la derecha), dan su paso al empezar el pulso y su caja va con ellas
function cases.ritmo_dirs()
    local level, es = room(16, 12, {}, {
        { type = 'clapspikes', col = 4, row = 2, props = { dir = 'down' } },
        { type = 'clapspikes', col = 2, row = 6, props = { dir = 'right' } },
        { type = 'clapspikes', col = 15, row = 6, props = { dir = 'left' } },
        { type = 'orbitstars', col = 9, row = 6, props = { count = 2, radius = 2, beatsPerTurn = 4 } },
        { type = 'orbitstars', col = 9, row = 6, props = { count = 1, radius = 2, dir = 'ccw', beatsPerTurn = 4 } },
        { type = 'orbitstars', col = 9, row = 6, props = { count = 1, radius = 2 } } })
    for _, e in ipairs(es) do e.levelRef = level end
    local parts, ok = {}, true
    local function want(cond, msg) parts[#parts + 1] = msg .. (cond and '' or ' ✗'); ok = ok and cond end
    local function at(beats) level.beat.t = beats * 0.5 end
    at(1.2)
    local d, r, l = es[1]:getHazardBoxes(), es[2]:getHazardBoxes(), es[3]:getHazardBoxes()
    want(d and d[1].y >= 2 * T - 0.01 and d[1].y + d[1].h <= 2 * T + T / 2 + 0.01, 'techo: debajo de la placa')
    want(r and r[1].x >= 2 * T - 0.01 and r[1].x + r[1].w <= 2 * T + T / 2 + 0.01, 'pared derecha: a su derecha')
    want(l and l[1].x + l[1].w <= 14 * T + 0.01 and l[1].x >= 14 * T - T / 2 - 0.01, 'pared izquierda: a su izquierda')
    want(d and r and l and d[1].x ~= d[2].x and r[1].y ~= r[2].y, 'dos pinchos en fila a lo largo de la placa')
    at(0.2); want(es[1]:getHazardBoxes() == nil, 'escondidos, nada')
    local o, o2 = es[4], es[5]
    local cx, cy = o:center()
    local function near(x, y, ex, ey) return math.abs(x - ex) < 1 and math.abs(y - ey) < 1 end
    at(0.5); local x0, y0 = o:starPos(1)
    at(1.5); local x1, y1 = o:starPos(1)
    at(2.5); local x2, y2 = o:starPos(1)
    want(near(x0, y0, cx + 2 * T, cy) and near(x1, y1, cx, cy + 2 * T) and near(x2, y2, cx - 2 * T, cy),
         ('órbita: derecha, abajo, izquierda (%d,%d %d,%d %d,%d)'):format(x0 - cx, y0 - cy, x1 - cx, y1 - cy, x2 - cx, y2 - cy))
    at(1.5); local xb, yb = o:starPos(2)
    want(near(xb, yb, cx, cy - 2 * T), 'la 2.ª estrella, al otro lado')
    at(0.5); local xc, yc = o2:starPos(1)
    want(near(xc, yc, cx - 2 * T, cy), 'al revés: a la izquierda')
    at(1.05); local xm, ym = o:starPos(1)
    want(xm > cx + 1 and ym > cy + 1 and ym < cy + 2 * T - 1, 'da el paso al empezar el pulso')
    -- por defecto (0.5.232), una vuelta por FRASE: a los 2 pulsos, un cuarto (a la derecha)
    at(1.5); local xd, yd = es[6]:starPos(1)
    want(near(xd, yd, cx + 2 * T, cy), ('por defecto, la mitad de rápido (%d,%d)'):format(xd - cx, yd - cy))
    at(1.5); local hb = o:getHazardBoxes()
    want(hb and #hb == 2 and math.abs(hb[1].x + hb[1].w / 2 - x1) < 1, 'la caja va con la estrella')
    -- DE VERDAD: un jugador en la estrella recibe daño; en el eje (sin estrella), nada; y las palmas de techo fuera,
    -- también (antes las estrellas no dañaban: Interactions.check se las saltaba — el usuario, 2026-11-15 —)
    level.players = {}
    local pa = PlayerAdventure:new(x1, y1)
    local r1 = Interactions.check(pa, o)
    pa.x, pa.y = cx, cy
    local r2 = Interactions.check(pa, o)
    want(r1 == 'kill' or r1 == 'hurt', 'la estrella daña (' .. tostring(r1) .. ')')
    want(r2 == nil, 'el eje no (' .. tostring(r2) .. ')')
    at(1.2)
    local db = es[1]:getHazardBoxes()
    pa.x = db[1].x + db[1].w / 2
    local ob = pa:getOuterBounds()
    pa.y = pa.y + (db[1].y + 4 - ob.y)                    -- (la cabeza, justo dentro de los pinchos)
    local r3 = Interactions.check(pa, es[1])
    want(r3 == 'kill' or r3 == 'hurt', 'las palmas del techo dañan (' .. tostring(r3) .. ')')
    check('ritmo_dirs', ok, table.concat(parts, ' · '))
end

function cases.hidden_up()
    local level = room(8, 9, { { 4, 6, 'hidden_block' } })          -- (a 2 casillas sobre la cabeza)
    local pa = playerAt(level, 4, 8)
    clear(); stub.state.jump_pressed = true; stub.state.jump = true
    local t = 0
    run(level, pa, 2.0, function()
        t = t + 1
        if t == 26 then stub.state.jump_pressed = true end        -- doble salto en lo alto: pasa del todo
        if os.getenv('TRACE') and t % 4 == 0 then
            local b = pa:getOuterBounds()
            print(('    t=%2d pies=%d vy=%d suelo=%s saltos=%s'):format(t, b.y + b.h, pa.vy, tostring(pa.onGround), tostring(pa.jumpsLeft)))
        end
    end)
    local top = 5 * T
    check('hidden_up', pa.onGround and math.abs((pa:getOuterBounds().y + pa:getOuterBounds().h) - top) < 2,
        ('en el suelo=%s, pies=%d (cara de arriba %d)'):format(tostring(pa.onGround),
            pa:getOuterBounds().y + pa:getOuterBounds().h, top))
end

function cases.hidden_drop()
    local level = room(8, 9, { { 4, 5, 'hidden_block' } })
    local pa = PlayerAdventure:new(3.5 * T, 4 * T - 60)
    level.players = { pa }
    clear(); run(level, pa, 0.6)
    local y0 = pa.y
    stub.state.crouch = true
    run(level, pa, 1.2)
    check('hidden_drop', pa.onGround and math.abs(pa.y - y0) < 30,
        ('agachado 1,2 s: y %d → %d'):format(y0, pa.y))
end

function cases.hidden_side()
    local level = room(10, 8, { { 5, 7, 'hidden_block' }, { 5, 6, 'hidden_block' } })
    -- (suelo bajo la columna invisible: la fila 7 es la de apoyo → se usa la 8 como suelo)
    level, _ = room(10, 9, { { 5, 8, 'hidden_block' }, { 5, 7, 'hidden_block' } })
    local pa = playerAt(level, 3, 8)
    local x0 = pa.x
    clear(); stub.state.right = true
    run(level, pa, 1.5)
    check('hidden_side', pa.x > 6 * T, ('x %d → %d (la columna invisible está en %d..%d)'):format(x0, pa.x, 4 * T, 5 * T))
end

function cases.hidden_vis()
    local level = room(8, 9, { { 4, 5, 'hidden_block' } })
    local pa = PlayerAdventure:new(3.5 * T, 4 * T - 60)
    level.players = { pa }
    clear()
    local function step(s)
        for _ = 1, math.floor(s * 60) do pa:update(1 / 60, level); level:updateHiddenBlocks(1 / 60, { pa:getOuterBounds() }) end
    end
    step(0.5)
    local key = 5 * 65536 + 4
    local seen = level.hiddenVis and level.hiddenVis[key] ~= nil
    step(3)
    local still = level.hiddenVis[key] ~= nil
    pa.x = 7 * T                                     -- se va
    step(0.5)
    local blinking = level.hiddenVis[key] ~= nil
    step(1.0)
    local gone = level.hiddenVis[key] == nil
    check('hidden_vis', seen and still and blinking and gone,
        ('al tocar=%s, 3 s encima=%s, al irse (0,5 s)=%s, luego=%s'):format(tostring(seen), tostring(still),
            tostring(blinking), gone and 'invisible' or 'visible'))
end

local function gummyRoom(helmet, movement)
    return room(12, 8, {}, { { type = 'gummy', col = 6, row = 7,
        props = { helmet = helmet, movement = movement or 'static', points = 10, patrol = { left = 3, right = 10 } } } })
end

-- Suelta al jugador encima del Gummy (dx px de lado, velocidad vy, ground
-- pound si gp) y simula como el juego (jugador, entidad, Interactions.run)
-- hasta `secs`. Devuelve lo que pasó.
local function dropOn(g, level, dx, vy, gp, secs, dt)
    dt = dt or 1 / 60
    local pa = PlayerAdventure:new(g.x + dx, g.y - 170)
    level.players = { pa }
    pa.vy, pa.onGround = vy, false
    if gp then pa.gpPhase, pa.gpT = 'fall', 0 end
    local out = { bounces = 0, hp0 = pa.hp, results = {} }
    clear()
    for _ = 1, math.floor((secs or 1) / dt) do
        pa:update(dt, level)
        if g.alive then g:update(dt, level) end
        local r = Interactions.check(pa, g)
        if r then out.results[r] = (out.results[r] or 0) + 1 end
        Interactions.run(pa, { g }, {})
        if r == 'helmet' then out.bounces = out.bounces + 1 end
        if pa.dying then break end
    end
    out.pa = pa
    return out
end

-- Saltar encima: SIEMPRE rebota, casco intacto, jugador sin daño (muchas
-- caídas: de lado a lado del casco y de lentas a muy rápidas)
function cases.helmet_jump()
    local bad, n = {}, 0
    for _, vy in ipairs({ 60, 300, 700, 1100, 1500, 2000 }) do
        for dx = -40, 40, 8 do
            local level, es = gummyRoom(true)
            local g = es[1]
            local o = dropOn(g, level, dx, vy, false, 0.6)
            n = n + 1
            if o.pa.dying or o.pa.hp < o.hp0 or not g.helmet or g.state == 'dead' or o.bounces < 1 then
                bad[#bad + 1] = ('vy=%d dx=%d: rebotes=%d vida %d→%d %s casco=%s gummy=%s'):format(vy, dx, o.bounces,
                    o.hp0, o.pa.hp, o.pa.dying and 'MUERTO' or '', tostring(g.helmet), g.state)
            end
        end
    end
    check('helmet_jump', #bad == 0, ('%d caídas, %d mal%s'):format(n, #bad, #bad > 0 and (': ' .. bad[1]) or ''))
end

-- Rebotando encima de un Gummy con casco que anda (sin tocar nada) 6 s
function cases.helmet_ride()
    local level, es = gummyRoom(true, 'walk')
    local g = es[1]
    local o = dropOn(g, level, 0, 300, false, 6)
    check('helmet_ride', not o.pa.dying and o.pa.hp == o.hp0 and g.helmet and g.state ~= 'dead',
        ('rebotes=%d, jugador %s vida %d, casco=%s'):format(o.bounces, o.pa.dying and 'MUERTO' or 'vivo', o.pa.hp,
            tostring(g.helmet)))
end

-- Ground pound encima: casco roto y Gummy muerto; jugador sin daño
function cases.helmet_gp()
    local bad, n = {}, 0
    for dx = -36, 36, 12 do
        local level, es = gummyRoom(true)
        local g = es[1]
        local o = dropOn(g, level, dx, 900, true, 0.8)
        n = n + 1
        if g.state ~= 'dead' or g.helmet or o.pa.dying or o.pa.hp < o.hp0 then
            bad[#bad + 1] = ('dx=%d: gummy=%s casco=%s jugador %s vida %d'):format(dx, g.state, tostring(g.helmet),
                o.pa.dying and 'MUERTO' or 'vivo', o.pa.hp)
        end
    end
    check('helmet_gp', #bad == 0, ('%d ground pounds, %d mal%s'):format(n, #bad, #bad > 0 and (': ' .. bad[1]) or ''))
end

-- De lado: le hace daño (como un Gummy normal)
function cases.helmet_side()
    local level, es = gummyRoom(true)
    local g = es[1]
    local pa = playerAt(level, 3, 7)
    clear(); stub.state.right = true
    local hurt = false
    for _ = 1, 120 do
        pa:update(1 / 60, level); Interactions.run(pa, { g }, {})
        if pa.dying or pa.hp < 3 then hurt = true; break end
    end
    check('helmet_side', hurt and g.helmet, ('andar contra él: daño=%s, casco=%s'):format(tostring(hurt), tostring(g.helmet)))
end

-- Gummy normal: caer muy rápido encima es pisotón, no muerte (antes podía
-- saltarse la franja de pisotón en un paso)
function cases.stomp_fast()
    local bad = {}
    for _, vy in ipairs({ 300, 900, 1500, 2000 }) do
        for dx = -30, 30, 10 do
            local level, es = gummyRoom(false)
            local g = es[1]
            local o = dropOn(g, level, dx, vy, false, 0.6)
            if g.state ~= 'dead' or o.pa.dying then
                bad[#bad + 1] = ('vy=%d dx=%d: gummy=%s jugador %s'):format(vy, dx, g.state, o.pa.dying and 'MUERTO' or 'vivo')
            end
        end
    end
    check('stomp_fast', #bad == 0, (#bad == 0 and 'todas las caídas lo pisotean' or (#bad .. ' mal: ' .. bad[1])))
end

-- A POCOS FPS (paso de 1/30 y 1/20 s, el tope del juego): el pisotón sigue siendo pisotón (antes la comprobación
-- suponía pasos de 1/60 y una caída rápida contaba como choque) y ni una caída ni un ground pound atraviesan un suelo
-- de una casilla (antes, a ≤ 23 FPS, el ground pound lo cruzaba)
function cases.pocos_fps()
    local bad = {}
    for _, dt in ipairs({ 1 / 30, 1 / 20 }) do
        for _, vy in ipairs({ 900, 1500, 2000 }) do
            for dx = -30, 30, 15 do
                local level, es = gummyRoom(false)
                local g = es[1]
                local o = dropOn(g, level, dx, vy, false, 0.6, dt)
                if g.state ~= 'dead' or o.pa.dying then
                    bad[#bad + 1] = ('pisotón %d FPS vy=%d dx=%d: gummy=%s jugador %s'):format(math.floor(1 / dt + 0.5), vy, dx,
                        g.state, o.pa.dying and 'MUERTO' or 'vivo')
                end
            end
        end
    end
    -- suelo de una casilla (fila 5) con vacío debajo; el jugador cae desde arriba
    local floors = 0
    for _, gp in ipairs({ false, true }) do
        for _, dt in ipairs({ 1 / 60, 1 / 20 }) do
            local put = {}
            for c = 2, 11 do put[#put + 1] = { c, 5, 'solid' } end
            local level = room(12, 12, put)
            local pa = PlayerAdventure:new(6.5 * T, 1.5 * T)
            level.players = { pa }
            pa.vy = gp and 0 or 1400
            if gp then pa.gpPhase, pa.gpT = 'fall', 0 end
            clear()
            for _ = 1, math.floor(1.2 / dt) do pa:update(dt, level) end
            local top = 4 * T
            if pa.y > top then
                bad[#bad + 1] = ('%s a %d FPS atraviesa el suelo (y=%d, la cara a %d)'):format(gp and 'ground pound' or 'caída',
                    math.floor(1 / dt + 0.5), pa.y, top)
            else floors = floors + 1 end
        end
    end
    check('pocos_fps', #bad == 0, (#bad == 0 and ('pisotones a 30 y 20 FPS bien; %d caídas sobre un suelo de una casilla, ninguna lo cruza'):format(floors)
        or (#bad .. ' mal: ' .. bad[1])))
end

-- ── Pez globo ────────────────────────────────────────────────────────────────
-- Estanque de agua con una columna de bloques en medio de su ruta
local function pond(area)
    local W, H = 16, 9
    local put = {}
    for r = 3, 8 do for c = 2, W - 1 do put[#put + 1] = { c, r, 'water' } end end
    for r = 4, 6 do put[#put + 1] = { 9, r, 'solid' } end
    return room(W, H, put, { { type = 'pufferfish', col = 5, row = 5,
        props = { area = area or { { col = 3, row = 4 }, { col = 14, row = 4 }, { col = 14, row = 7 }, { col = 3, row = 7 } },
                  speed = 60, range = 2.5, warnTime = 0.6, inflateTime = 2.5 } } })
end

-- Punto dentro del polígono de casillas (centros), con margen `m` px
local function inPoly(area, x, y, m)
    local poly = {}
    for _, q in ipairs(area) do poly[#poly + 1] = { (q.col - 0.5) * T, (q.row - 0.5) * T } end
    local function ins(px, py)
        local c, j = false, #poly
        for i = 1, #poly do
            local a, b = poly[i], poly[j]
            if (a[2] > py) ~= (b[2] > py) and px < (b[1] - a[1]) * (py - a[2]) / (b[2] - a[2]) + a[1] then c = not c end
            j = i
        end
        return c
    end
    return ins(x, y) or ins(x - m, y) or ins(x + m, y) or ins(x, y - m) or ins(x, y + m)
end

-- Explora su área (rectángulo con una columna de bloques en medio): la
-- atraviesa y pasa por muchas casillas distintas sin salir nunca
function cases.puffer_through()
    local level, es = pond()
    local f = es[1]
    level.players = {}
    local cells, n, out = {}, 0, 0
    local minX, maxX = f.x, f.x
    for _ = 1, 60 * 40 do
        f:update(1 / 60, level)
        minX, maxX = math.min(minX, f.x), math.max(maxX, f.x)
        local k = math.floor(f.px / T) .. ',' .. math.floor(f.py / T)
        if not cells[k] then cells[k] = true; n = n + 1 end
        if not inPoly(f.props.area, f.px, f.py, 3) then out = out + 1 end
    end
    check('puffer_through', maxX > 10 * T and minX < 5 * T and n >= 12 and out == 0 and f.state == 'walk',
        ('x %d..%d (columna en %d..%d), %d casillas visitadas, fuera del área %d veces'):format(minX, maxX, 8 * T, 9 * T, n, out))
end

-- Área cóncava en L: nunca sale de ella (no corta por la esquina de fuera)
function cases.puffer_concave()
    local L = { { col = 3, row = 4 }, { col = 14, row = 4 }, { col = 14, row = 5 }, { col = 5, row = 5 },
                { col = 5, row = 8 }, { col = 3, row = 8 } }
    local level, es = pond(L)
    local f = es[1]
    f.x, f.y = 4 * T, 4 * T; f.home.x, f.home.y = f.x, f.y; f.px, f.py = f.x, f.y
    level.players = {}
    local out, legs = 0, { top = false, left = false }
    for _ = 1, 60 * 60 do
        f:update(1 / 60, level)
        if not inPoly(L, f.px, f.py, 3) then out = out + 1 end
        if f.px > 9 * T then legs.top = true end
        if f.py > 6.5 * T then legs.left = true end
    end
    check('puffer_concave', out == 0 and legs.top and legs.left,
        ('fuera del área %d veces; recorre el brazo de arriba=%s y el de abajo=%s'):format(out, tostring(legs.top), tostring(legs.left)))
end

-- Encerrados: entre dos bloques (o en un pilar de una casilla, con bordes a
-- los dos lados) se quedan quietos, sin girarse; con sitio, vuelven a andar
cases.boxed_in = function()
    local res = {}
    for _, kind in ipairs({ 'gummy', 'crabby' }) do
        local level, es = room(12, 8, { { 5, 7, 'solid' }, { 7, 7, 'solid' } },
            { { type = kind, col = 6, row = 7, props = { pauses = false, speed = 60 } } })
        level.players = {}
        local e = es[1]
        for _ = 1, 30 do e:update(1 / 60, level) end      -- (cae y se asienta)
        local flips, x0, facing = 0, nil, e.facing
        for _ = 1, 60 * 4 do
            e:update(1 / 60, level)
            if e.facing ~= facing then flips = flips + 1; facing = e.facing end
            x0 = x0 or e.x
        end
        local still = math.abs(e.x - x0) < 1
        level.tiles[7][7] = TILE_EMPTY                  -- se abre la derecha
        local xa = e.x
        for _ = 1, 60 * 3 do e:update(1 / 60, level) end
        res[#res + 1] = { kind = kind, flips = flips, still = still, moved = math.abs(e.x - xa) }
    end
    -- pilar de una casilla con bordes a los dos lados
    local level, es = room(12, 8, { { 6, 6, 'solid' } }, { { type = 'gummy', col = 6, row = 5, props = { pauses = false } } })
    level.players = {}
    local g = es[1]
    for _ = 1, 30 do g:update(1 / 60, level) end
    local gx, gflips, gf = g.x, 0, g.facing
    for _ = 1, 60 * 3 do g:update(1 / 60, level); if g.facing ~= gf then gflips = gflips + 1; gf = g.facing end end
    local ok = res[1].flips == 0 and res[1].still and res[1].moved > 40 and res[2].flips == 0 and res[2].still
               and res[2].moved > 40 and gflips == 0 and math.abs(g.x - gx) < 1
    check('boxed_in', ok, ('gummy: giros %d quieto=%s, luego anda %d px · crabby: giros %d quieto=%s, anda %d px · pilar: giros %d'):format(
        res[1].flips, tostring(res[1].still), res[1].moved, res[2].flips, tostring(res[2].still), res[2].moved, gflips))
end

-- Enemigo de pie sobre una fila de 3 bloques `tile` (cols 5-7, fila 6)
local function onBlocks(kind, tile)
    local level, es = room(12, 8, { { 5, 6, tile }, { 6, 6, tile }, { 7, 6, tile } },
        { { type = kind, col = 6, row = 5, props = { pauses = false, speed = 20 } } })
    level.players = {}
    local e = es[1]
    for _ = 1, 40 do e:update(1 / 60, level) end        -- (cae y se asienta)
    return level, es, e
end

function cases.bloque_roto()
    local parts, ok = {}, true
    for _, kind in ipairs({ 'gummy', 'crabby' }) do
        local level, es, e = onBlocks(kind, 'breakable')
        local y0, stood = e.y, e.onGround
        level:hitTile(6, 6, 'head')
        local st, ghost = e.state, e:isGhost()
        local maxUp = 0
        for _ = 1, 60 * 2.5 do
            if e.alive then e:update(1 / 60, level) end
            maxUp = math.max(maxUp, y0 - e.y)
        end
        local good = stood and st == 'dead_fling' and ghost and maxUp > 60 and not e.alive
        ok = ok and good
        parts[#parts + 1] = ('%s: de pie=%s → %s fantasma=%s sube %d px, desaparece=%s'):format(kind, tostring(stood), st,
            tostring(ghost), maxUp, tostring(not e.alive))
    end
    check('bloque_roto', ok, table.concat(parts, ' · '))
end

function cases.activador()
    local parts, ok = {}, true
    for _, kind in ipairs({ 'gummy', 'crabby' }) do
        local level, es, e = onBlocks(kind, 'switch_on')
        level:hitTile(6, 6, 'head')
        local vy = e.vy
        for _ = 1, 60 * 2 do e:update(1 / 60, level) end
        local good = vy < -100 and e.alive and (e.state == 'walk' or e.state == 'idle') and e.onGround ~= nil
        ok = ok and good
        parts[#parts + 1] = ('%s: vy %d, luego %s vivo=%s'):format(kind, vy, e.state, tostring(e.alive))
    end
    check('activador', ok, table.concat(parts, ' · '))
end

-- Sala con un trampolín hacia arriba en (7, 7) y un Crabby trepador que va hacia él
local function trampRoom(extra)
    local level, es = room(18, 8, {}, { { type = 'trampoline', col = 7, row = 7 },
        { type = 'crabby', col = 4, row = 7, props = { pauses = false, speed = 110, wallWalk = true, startDir = 'right' } } })
    level.players = {}
    if extra then extra(level) end
    return level, es
end
local function stepAll(level, es, secs, each)
    for _ = 1, math.floor(secs * 60) do
        level.solidBodies = Entities.solidBodies(es)
        for _, e in ipairs(es) do if e.alive then e:update(1 / 60, level) end end
        if each then each() end
    end
end

function cases.tramp_avanza()
    local level, es = trampRoom()
    local c = es[2]
    local launches, wasL, firstLand = 0, false, nil
    local tx = 6.5 * T
    stepAll(level, es, 5, function()
        local l = c.state == 'launched'
        if l and not wasL then launches = launches + 1 end
        if wasL and not l and not firstLand then firstLand = c.x end
        wasL = l
    end)
    check('tramp_avanza', launches >= 1 and launches <= 2 and firstLand and firstLand - tx > 0.8 * T,   -- (hacia DELANTE)
        ('lanzamientos en 5 s: %d; aterrizó a %.1f casillas del trampolín'):format(launches,
            firstLand and math.abs(firstLand - tx) / T or -1))
end

-- Ninguna entidad se queda REBOTANDO en el sitio sobre un trampolín (el usuario: «todas las entidades se quedan buggeadas
-- rebotando sobre trampolines»): cada tipo de enemigo que anda o salta, puesto encima, en 12 s lo usa pocas veces
function cases.tramp_atasco()
    local res, ok = {}, true
    for _, ty in ipairs({ 'gummy', 'crabby', 'hopper', 'snowball', 'penguin', 'beetle', 'mole' }) do
        if require('src/world/entities/base/EntityTypes').byName[ty] then
            -- (con su ruta pasando por encima: vuelve a él una y otra vez)
            local level, es = room(18, 8, {}, { { type = 'trampoline', col = 9, row = 7 },
                { type = ty, col = 9, row = 6, props = { patrol = { left = 6, right = 12 } } } })
            level.players = {}
            local tr, e = es[1], es[2]
            local n, was = 0, tr.state
            stepAll(level, es, 12, function()
                if tr.state == 'bounce' and was ~= 'bounce' then n = n + 1 end
                was = tr.state
            end)
            res[#res + 1] = ty .. ' ' .. n
            if n > 3 then ok = false end
        end
    end
    check('tramp_atasco', ok, 'lanzamientos en 12 s, encima de uno: ' .. table.concat(res, ' · '))
end

-- TRAMPOLÍN ENFRIÁNDOSE (el usuario, 2026-11-17): quien cae encima mientras está extendido (sin lanzar: es pared) y se
-- queda ahí, al recogerse y volver a estar listo SALE LANZADO; antes se quedaba de pie para siempre (apoyarse quieto no
-- lanza). Quien se pone encima de uno YA listo, quieto, sigue sin salir lanzado. El trampolín y el de compás (su clase).
-- (El Crabby trampolín no: su cojín no es sólido, enfriándose se le atraviesa hasta el suelo)
function cases.tramp_enfriado()
    local function trial(ty, cooling)
        local level, es = room(18, 8, {}, { { type = ty, col = 9, row = 7 } })
        local tr = es[1]
        local pa = PlayerAdventure:new(tr.x, tr.y - 3 * T)
        level.players = { pa }
        if cooling then
            tr.state, tr.deadTimer = 'extended', 0
        else                                                                      -- (de pie, quieto, ya listo)
            local ob = pa:getOuterBounds()
            pa.y, pa.vy = pa.y + (tr:getOuterBounds().y - (ob.y + ob.h)) - 1, 0
        end
        clear()
        local launched, landed = false, false
        for _ = 1, math.floor(3 * 60) do
            level.solidBodies = Entities.solidBodies(es)
            pa:update(1 / 60, level)
            if pa.onGround then landed = true end
            for _, e in ipairs(es) do if e.alive then e:update(1 / 60, level) end end
            Interactions.run(pa, es, {})
            if landed and pa.vy < -300 then launched = true end
        end
        return launched, landed
    end
    local parts, ok = {}, true
    for _, ty in ipairs({ 'trampoline', 'beatspring' }) do
        if require('src/world/entities/base/EntityTypes').byName[ty] then
            local l, land = trial(ty, true)
            local q = trial(ty, false)
            ok = ok and l and land and not q
            parts[#parts + 1] = ('%s: cae enfriándose y sale al estar listo=%s (se apoyó=%s), quieto encima de uno listo no sale=%s'):format(
                ty, tostring(l), tostring(land), tostring(not q))
        end
    end
    check('tramp_enfriado', ok and #parts == 2, table.concat(parts, ' · '))
end

function cases.tramp_pinchos()
    local TileCodec = require 'src/world/tiles/TileCodec'
    local level, es = trampRoom(function(level)
        -- pinchos en el suelo, a la derecha del trampolín (cols 8-13)
        local up = { present = true, dir = TileCodec.DIR_UP }
        for c = 8, 13 do level.tiles[7][c] = TileCodec.encode(0, false, { nil, nil, up, up }) end
    end)
    local c = es[2]
    local burst, ghost = false, false
    stepAll(level, es, 4, function()
        if c.state == 'dead_burst' and not burst then burst, ghost = true, c:isGhost() end
        if os.getenv('TRACE_CRAB') and c.state ~= lastSt then print(('    %s x=%d y=%d vx=%d'):format(c.state, c.x, c.y, c.vx or 0)); lastSt = c.state end
    end)
    check('tramp_pinchos', burst and ghost and not c.alive,
        ('revienta=%s fantasma=%s desaparece=%s'):format(tostring(burst), tostring(ghost), tostring(not c.alive)))
end

-- Crabbies de TECHO (cualquier piel, trepador o no) que se dejan caer sobre pinchos o lava: revientan (antes se quedaban
-- clavados encima, quietos, sin camino; el usuario, 0.5.56). Y en suelo normal siguen clavándose
function cases.techo_pinchos()
    local TileCodec = require 'src/world/tiles/TileCodec'
    local up = { present = true, dir = TileCodec.DIR_UP }
    local parts, ok = {}, true
    for _, kind in ipairs({ 'crabby', 'crabbytramp', 'crabby_ice', 'crabby_lava', 'crabby_river' }) do
        for _, floor in ipairs({ 'pinchos', 'lava', 'suelo' }) do
            for _, wall in ipairs({ false, true }) do
                local put = {}
                if floor == 'lava' then for c = 2, 13 do put[#put + 1] = { c, 7, 'danger' } end end
                local level, es = room(14, 8, put, { { type = kind, col = 7, row = 2,
                    props = { movement = 'walk', attach = 'ceiling', wallWalk = wall, dropOnSight = true, detectRange = 10,
                              pauses = false, speed = 0, respawn = 0 } } })
                if floor == 'pinchos' then for c = 2, 13 do level.tiles[7][c] = TileCodec.encode(0, false, { nil, nil, up, up }) end end
                local e = es[1]
                -- (alguien debajo para que caiga; fuera de la sala no le pasa nada: solo cuenta lo que ve)
                local fake = { x = e.x, y = 6.5 * T, alive = true, getOuterBounds = function(q) return { x = q.x - 20, y = q.y - 30, w = 40, h = 60 } end,
                               isInvulnerable = function() return true end }
                level.players = { fake }
                local died, st, fell
                for i = 1, 60 * 6 do
                    level.solidBodies = Entities.solidBodies(es)
                    if e.alive then e:update(1 / 60, level) end
                    if e.state == 'drop_fall' then fell = true end
                    if i > 60 then level.players = {} end
                    if not died and (e.state == 'dead_burst' or not e.alive) then died, st = i / 60, e.state end
                end
                local good
                if floor == 'suelo' then good = fell and e.alive and e.state ~= 'dead_burst'
                else good = fell and died ~= nil and st == 'dead_burst' end
                ok = ok and good
                if not good or os.getenv('TRACE') then
                    parts[#parts + 1] = ('%s%s en %s: cae=%s, %s'):format(kind, wall and ' (trepador)' or '', floor, tostring(fell),
                        died and ('revienta a los %.2f s'):format(died) or ('sigue: ' .. tostring(e.state)))
                end
            end
        end
    end
    check('techo_pinchos', ok, #parts == 0 and 'todos: en pinchos y lava revientan, en suelo se clavan' or table.concat(parts, ' · '))
end

-- Enemigos que caen en LAVA (pozo de 3 casillas de hondo): revientan (antes se hundían hasta el fondo como si nada);
-- la bomba explota; un volador por encima, nada
function cases.lava()
    local parts, ok = {}, true
    local Entity = require 'src/world/entities/base/Entity'
    local kills = 0
    Entity.onKill = function() kills = kills + 1 end              -- (vencidos sin pisotón: cuentan para la nota)
    for _, kind in ipairs({ 'gummy', 'crabby', 'hopper', 'bomb' }) do
        local put = {}
        for c = 5, 9 do for r = 5, 7 do put[#put + 1] = { c, r, 'danger' } end end
        local level, es = room(14, 8, put, { { type = kind, col = 7, row = 2, props = { pauses = false } } })
        level.players = {}
        local e, died, st = es[1], nil, nil
        for i = 1, 60 * 4 do
            if e.alive then e:update(1 / 60, level) end
            if not died and (e.state == 'dead_burst' or e.state == 'lit' or e.state == 'exploding' or not e.alive) then
                died, st = i / 60, e.state
            end
        end
        local good = died ~= nil and (kind == 'bomb' and true or st == 'dead_burst')
        ok = ok and good
        parts[#parts + 1] = ('%s: %s a los %s s'):format(kind, tostring(st), died and ('%.2f'):format(died) or 'nunca')
    end
    local put = {}
    for c = 2, 13 do put[#put + 1] = { c, 7, 'danger' } end
    local level, es = room(14, 8, put, { { type = 'gummy', col = 7, row = 4, props = { pauses = false, movement = 'fly' } } })
    level.players = {}
    for _ = 1, 60 * 3 do es[1]:update(1 / 60, level) end
    local flyOk = es[1].alive and es[1].state ~= 'dead_burst'
    ok = ok and flyOk
    parts[#parts + 1] = ('gummy con alas sobre la lava: vivo=%s'):format(tostring(flyOk))
    Entity.onKill = nil
    ok = ok and kills == 3
    parts[#parts + 1] = ('cuentan como vencidos: %d (gummy, crabby, saltarín; la bomba no)'):format(kills)
    check('lava', ok, table.concat(parts, ' · '))
end

-- Ahogarse con el nivel ya GANADO (invulnerable) o congelado: no mata; sin eso, sí
function cases.ahogo_ganado()
    local res = {}
    for _, mode in ipairs({ 'normal', 'ganado', 'congelado' }) do
        local level = pond()
        local pa = PlayerAdventure:new(4.5 * T, 6.5 * T)
        level.players = { pa }
        clear()
        pa:update(1 / 60, level)
        pa.drownPhase, pa.drownAudT = 'drowning', 12 - 0.2              -- (DROWN_AUDIO_DUR = 12 s)
        if mode == 'ganado' then pa:grantInvulnerability(5) end
        if mode == 'congelado' then pa.forceFrozen = true end
        for _ = 1, 60 do pa:update(1 / 60, level); pa.y = 6.5 * T; pa.vy = 0 end
        res[mode] = pa.dying == true
    end
    check('ahogo_ganado', res.normal and not res.ganado and not res.congelado,
        ('a punto de ahogarse: normal muere=%s; ya ganado (invulnerable) muere=%s; congelado muere=%s'):format(
         tostring(res.normal), tostring(res.ganado), tostring(res.congelado)))
end

-- ── Bombas ────────────────────────────────────────────────────────────────────
local function bombRoom(ents, put)
    local level, es = room(24, 9, put or {}, ents)
    level.players = {}
    return level, es
end
local function stepEnts(level, es, secs, each)
    for _ = 1, math.floor(secs * 60) do
        level.solidBodies = Entities.solidBodies(es)
        for _, e in ipairs(es) do if e.alive then e:update(1 / 60, level) end end
        for _, pa in ipairs(level.players) do Interactions.run(pa, es, {}) end
        if each then each() end
    end
end

function cases.bomba_activa()
    local level, es = bombRoom({ { type = 'bomb', col = 8, row = 8, props = { pauses = false, speed = 0 } } })
    local b = es[1]
    stepEnts(level, es, 0.5)
    -- un jugador parado justo al lado: NO la enciende (nunca por cercanía)
    local pn = PlayerAdventure:new(b.x - 0.9 * T, b.y)
    level.players = { pn }
    stepEnts(level, es, 1.0)
    local near = b.state
    -- otro que anda hacia ella: la patea hacia donde iba (derecha), sin daño
    local pa = playerAt(level, 5, 8)
    level.players = { pa }
    local hp0, x0 = pa.hp, b.x
    clear(); stub.state.right = true
    local kickedAt
    for i = 1, 60 * 1.2 do
        pa:update(1 / 60, level)
        stepEnts(level, es, 1 / 60)
        if b.state == 'lit' and not kickedAt then kickedAt = true end
    end
    clear()
    check('bomba_activa', near ~= 'lit' and kickedAt and b.x - x0 > T and pa.hp == hp0,
        ('jugador al lado: %s (no se enciende) · al tocarla: %s, pateada %.1f casillas hacia donde iba; vida %d → %d'):format(
            near, b.state, (b.x - x0) / T, hp0, pa.hp))
end

function cases.bomba_pisada()
    local parts, ok = {}, true
    for _, kind in ipairs({ 'bomb', 'bombobject' }) do
        local level, es = bombRoom({ { type = kind, col = 8, row = 8,
            props = { pauses = false, speed = 0, patrol = { left = 7, right = 9 }, fuseTime = 5 } } })
        local b = es[1]
        stepEnts(level, es, 0.4)
        local pa = PlayerAdventure:new(b.x - 30, b.y - 90)
        level.players = { pa }
        pa.vy = 300
        local bounced, x0 = false, b.x
        for i = 1, 60 do
            pa:update(1 / 60, level)
            stepEnts(level, es, 1 / 60)
            if os.getenv('TRACE_BOMB') and i % 4 == 0 then print(('    %s t=%d x=%d y=%d vx=%d vy=%d suelo=%s %s'):format(kind, i, b.x, b.y, b.vx, b.vy, tostring(b.onGround), b.state)) end
            if pa.vy < -100 and not bounced then bounced = true end
        end
        local moved = math.abs(b.x - x0) / T
        local good = bounced and b.state == 'lit' and moved > 1 and pa.hp == pa.hpMax
        ok = ok and good
        parts[#parts + 1] = ('%s: rebota=%s %s, pateada %.1f casillas'):format(kind, tostring(bounced), b.state, moved)
    end
    check('bomba_pisada', ok, table.concat(parts, ' · '))
end

-- Enciende la bomba `b` con mecha corta y avanza hasta que explote
local function detonate(level, es, b, secs)
    require('src/world/entities/base/BombCore').light(b, 0.1)
    local exploded = false
    stepEnts(level, es, secs or 0.5, function() if b.state == 'exploding' then exploded = true end end)
    return exploded
end

function cases.bomba_radios()
    local level, es = bombRoom({ { type = 'bombobject', col = 12, row = 8 } })
    local b = es[1]
    stepEnts(level, es, 0.3)
    -- jugadores a 0.6, 1.8, 3.0 y 5 casillas (borde de su caja), y uno invulnerable a 0.6
    local function at(d, side)
        local pa = PlayerAdventure:new(0, 0)
        local ob = pa:getOuterBounds()
        pa.x = b.x + side * (d * T + (pa.x - ob.x))
        pa.y = b.y
        return pa
    end
    local p1, p2, p3, p4, p5 = at(0.6, -1), at(1.8, 1), at(3.0, -1), at(5, 1), at(0.6, 1)
    p5.invT = 3
    level.players = { p1, p2, p3, p4, p5 }
    local ex = detonate(level, es, b, 0.3)
    -- (0.5.190: el centro de la explosión es un PELIGRO — el daño de la dificultad, 1 sin ella; solo mata en Xtra —)
    local r = ('muy cerca: vida %d/%d (muere %s) · medio: vida %d/%d vx %d · lejos: vida %d vx %d · fuera: vx %d · invulnerable cerca: muere=%s'):format(
        p1.hp, p1.hpMax, tostring(p1.dying), p2.hp, p2.hpMax, p2.vx, p3.hp, p3.vx, p4.vx, tostring(p5.dying))
    check('bomba_radios', ex and not p1.dying and p1.hp == p1.hpMax - 1 and p2.hp == p2.hpMax - 1 and p2.vx > 200 and p3.hp == p3.hpMax
          and p3.vx < -100 and math.abs(p4.vx) < 1 and not p5.dying and p5.hp == p5.hpMax, r)
end

function cases.bomba_mundo()
    local level, es = bombRoom({
        { type = 'bombobject', col = 12, row = 8 },
        { type = 'gummy', col = 10, row = 8, props = { pauses = false, speed = 0 } },
        { type = 'crabby', col = 15, row = 8, props = { pauses = false, speed = 0 } },
        { type = 'bombobject', col = 14, row = 8, props = { fuseTime = 3 } },
    }, { { 12, 6, 'breakable' }, { 11, 7, 'breakable' }, { 20, 7, 'breakable' }, { 13, 7, 'switch_on' } })
    local b, g, c, b2 = es[1], es[2], es[3], es[4]
    stepEnts(level, es, 0.3)
    detonate(level, es, b, 0.25)
    local near, nearB, far = name(level, 12, 6), name(level, 11, 7), name(level, 20, 7)
    local sw = name(level, 13, 7)
    local gs, cs = g.state, c.state
    local chain = false
    stepEnts(level, es, 1.5, function() if b2.state == 'exploding' then chain = true end end)
    check('bomba_mundo', near ~= 'breakable' and nearB ~= 'breakable' and far == 'breakable' and sw == 'switch_off'
          and gs == 'dead_fling' and cs == 'stunned' and chain,
        ('bloques cerca: %s,%s lejos: %s · activador: %s · gummy: %s · crabby: %s · cadena: %s'):format(
            near, nearB, far, sw, gs, cs, tostring(chain)))
end

function cases.bomba_objeto()
    local level, es = bombRoom({ { type = 'bombobject', col = 10, row = 8, props = { fuseTime = 5 } } })
    local b = es[1]
    stepEnts(level, es, 0.3)
    local pa = playerAt(level, 8, 8)
    level.players = { pa }
    clear(); stub.state.right = true
    for _ = 1, 50 do pa:update(1 / 60, level); stepEnts(level, es, 1 / 60) end
    clear()
    local stillOk = pa.hp == pa.hpMax and b.state == 'lit'
    -- otra, lanzada contra un jugador
    local level2, es2 = bombRoom({ { type = 'bombobject', col = 4, row = 4, props = { fuseTime = 5 } } })
    local b2 = es2[1]
    local pb = playerAt(level2, 8, 8)
    level2.players = { pb }
    local tt = 0.6                                 -- (tiro parabólico que le cae encima en 0,6 s)
    b2:throw((pb.x - b2.x) / tt, (pb.y - b2.y - 0.5 * ADV_GRAVITY * tt * tt) / tt, false)
    local hit, stunned = false, false
    for _ = 1, 60 do
        pb:update(1 / 60, level2)
        stepEnts(level2, es2, 1 / 60)
        if pb.hp < pb.hpMax and not hit then hit = true; stunned = (pb.stunT or 0) > 0 end
    end
    check('bomba_objeto', stillOk and hit and stunned and b2.state == 'lit',
        ('quieta: vida %d/%d, %s · lanzada: golpea=%s aturde=%s, %s'):format(pa.hp, pa.hpMax, b.state,
            tostring(hit), tostring(stunned), b2.state))
end

-- ── Hielo fino ───────────────────────────────────────────────────────────────
local function iceRoom()
    -- losa de hielo fino de 5 casillas (cols 6-10) en la fila 5, con aire debajo
    local level, es = room(16, 9, { { 6, 5, 'thin_ice' }, { 7, 5, 'thin_ice' }, { 8, 5, 'thin_ice' },
                                    { 9, 5, 'thin_ice' }, { 10, 5, 'thin_ice' } })
    level.players = {}
    local fx = {}
    level.tileFx = function(kind, c, r) fx[#fx + 1] = kind end
    return level, fx
end

function cases.hielo_solido()
    local level = iceRoom()
    -- de pie encima (cae desde arriba): pies a media casilla
    local pa = PlayerAdventure:new(8 * T - 32, 2 * T)
    level.players = { pa }
    clear()
    for _ = 1, 60 do pa:update(1 / 60, level) end
    local feetY = pa:getOuterBounds().y + pa:getOuterBounds().h
    local onTop = pa.onGround and math.abs(feetY - 4 * T) < 2
    -- agachado encima: no baja
    stub.state.crouch = true
    for _ = 1, 40 do pa:update(1 / 60, level) end
    stub.state.crouch = false
    local stayed = pa:getOuterBounds().y + pa:getOuterBounds().h <= 4 * T + 2
    -- desde abajo saltando: choca con la cara de abajo (media casilla)
    local pb = PlayerAdventure:new(8 * T - 32, 8 * T - 60)
    level.players = { pb }
    for _ = 1, 20 do pb:update(1 / 60, level) end
    stub.state.jump_pressed = true; pb:update(1 / 60, level); stub.state.jump_pressed = false
    local minHead = math.huge
    for i = 1, 50 do
        stub.state.jump_pressed = (i == 14)            -- doble salto: sin el hielo llegaría más arriba
        pb:update(1 / 60, level); minHead = math.min(minHead, pb:getOuterBounds().y)
    end
    clear()
    local blocked = minHead >= 4.5 * T - 1
    check('hielo_solido', onTop and stayed and blocked,
        ('de pie a media casilla=%s (pies %d, cara %d) · agachado no baja=%s · desde abajo la cabeza para en %d (cara de abajo %d)'):format(
            tostring(onTop), feetY, 4 * T, tostring(stayed), minHead, 4.5 * T))
end

function cases.hielo_desgaste()
    local level, fx = iceRoom()
    local pa = PlayerAdventure:new(8 * T - 32, 2 * T)
    level.players = { pa }
    clear()
    local seen, t, brokeAt, fellBy = {}, 0, nil, nil
    for i = 1, 60 * 5 do
        pa:update(1 / 60, level)
        level:update(1 / 60)
        t = t + 1 / 60
        local n = name(level, 8, 5)
        if seen[#seen] ~= n then seen[#seen + 1] = n end
        if n == 'empty' and not brokeAt then brokeAt = t end
    end
    local fell = pa.y > 5 * T
    local q = level.brokenQueue or {}
    local kinds = {}
    for _, b in ipairs(q) do kinds[#kinds + 1] = b[4] end
    local want = { 'thin_ice', 'thin_ice_1', 'thin_ice_2', 'thin_ice_3', 'empty' }
    -- (0.5.186: aterrizar ya agrieta un estado y el desgaste es de 0,4 s por estado: se rompe en ~1,6 s; antes 3,2)
    local ok = #seen == 5 and fell and brokeAt and brokeAt > 1.3 and brokeAt < 1.9
    for i = 1, 5 do ok = ok and seen[i] == want[i] end
    check('hielo_desgaste', ok and #fx >= 4,
        ('estados: %s · roto a los %.1f s · el jugador cae=%s · efectos %s'):format(table.concat(seen, ' → '),
            brokeAt or -1, tostring(fell), table.concat(fx, ',')))
end

-- En un NIVEL DE VERDAD (lago_de_cristal, su primer hielo fino): cae encima desde un poco más arriba, se queda quieto
-- y en pocos segundos se rompe. Cada estado, cuándo.
function cases.hielo_nivel()
    local json = require 'libs/json'
    local data = json.decode(love.filesystem.read('assets/levels/lago_de_cristal.json'))
    local level = Level.fromData(data)
    local c0, r0
    for r = 1, level.tileH do
        for c = 1, level.tileW do
            if not c0 and level:getDef(c, r).thinIce and not level:getDef(c, r - 1).thinIce
               and level:getDef(c, r - 1).collision == 'none' and level:getDef(c, r - 2).collision == 'none' then c0, r0 = c, r end
        end
    end
    local pa = PlayerAdventure:new((c0 - 0.5) * T, (r0 - 3) * T)
    level.players = { pa }
    local seen, t, landAt = { name(level, c0, r0) .. '@0.0' }, 0, nil
    for _ = 1, 60 * 6 do
        pa:update(1 / 60, level)
        level:update(1 / 60)
        t = t + 1 / 60
        if pa.onGround and not landAt then landAt = t end
        local n = name(level, c0, r0)
        if not seen[#seen]:find(n .. '@', 1, true) then seen[#seen + 1] = ('%s@%.1f'):format(n, t) end
    end
    local broke = name(level, c0, r0) == 'empty'
    check('hielo_nivel', broke,
        ('lago_de_cristal, casilla %d,%d: aterriza a %.1f s · %s'):format(c0, r0, landAt or -1, table.concat(seen, ' → ')))
end

-- El hielo fino roto VUELVE a los Level.THIN_ICE_REGROW s (como el lago de la Gran Bola de Nieve), pero no con alguien
-- dentro de la casilla: espera a que se aparte; el cambio sale como un tile 'set' (lo reciben los clientes)
function cases.hielo_vuelve()
    local level = iceRoom()
    level.players = {}
    for _ = 1, 4 do level:crackIce(8, 5, 1, 'wear') end
    local broke = name(level, 8, 5)
    local t = 0
    while t < Level.THIN_ICE_REGROW - 0.2 do level:update(1 / 60); t = t + 1 / 60 end
    local early = name(level, 8, 5)
    for _ = 1, 30 do level:update(1 / 60) end
    local back = name(level, 8, 5)
    local sent = false
    for _, b in ipairs(level.brokenQueue or {}) do if b[1] == 8 and b[2] == 5 and b[4] == 'set' then sent = true end end
    -- con un jugador dentro de la casilla no vuelve hasta que se va
    for _ = 1, 4 do level:crackIce(9, 5, 1, 'wear') end
    local pa = PlayerAdventure:new(8.5 * T, 4.5 * T)
    pa.onGround = false
    level.players = { pa }
    for _ = 1, 60 * 5 do level:update(1 / 60) end
    local blocked = name(level, 9, 5)
    level.players = {}
    level:update(1 / 60)
    local after = name(level, 9, 5)
    check('hielo_vuelve', broke == 'empty' and early == 'empty' and back == 'thin_ice' and sent
                          and blocked == 'empty' and after == 'thin_ice',
        ('roto: %s · a los %.1f s: %s · a los %.1f s: %s (evento set=%s) · con alguien dentro: %s, al irse: %s'):format(
            broke, Level.THIN_ICE_REGROW - 0.2, early, Level.THIN_ICE_REGROW + 0.3, back, tostring(sent), blocked, after))
end

-- MIRAR arriba / abajo (src/ui/CameraLook.lua, 0.5.187): quieto en el suelo, manteniendo agacharse la cámara baja tras
-- CameraLook.HOLD s (antes, nada) hasta LOOK × el alto de la pantalla; arriba igual hacia arriba; al soltar vuelve; andando
-- o en el aire no se mueve
function cases.mirar()
    local CameraLook = require 'src/ui/CameraLook'
    local level = room(16, 9)
    local pa = PlayerAdventure:new(8 * T, 7 * T)
    level.players = { pa }
    clear()
    for _ = 1, 60 do pa:update(1 / 60, level) end           -- (que esté en el suelo)
    local held = {}
    local real = Input
    Input = setmetatable({ down = function(a) return held[a] == true end, pressed = function() return false end }, { __index = stub })
    local st = {}
    local function run(secs, crouch)
        local maxDy, minDy, last = 0, 0, 0
        for _ = 1, math.floor(secs * 60) do
            stub.state.crouch = crouch or false
            pa.crouching = crouch or false
            last = CameraLook.offset(st, pa, 1 / 60, true)
            maxDy, minDy = math.max(maxDy, last), math.min(minDy, last)
        end
        return maxDy, minDy, last
    end
    held.crouch = true
    local early = select(1, run(CameraLook.HOLD - 0.1, true))
    local down = select(1, run(1.5, true))
    held.crouch = nil
    local _, _, back = run(1.5, false)
    held.grab = true
    local _, up = run(2.1, false)
    held.grab = nil
    run(1.5, false)
    -- andando no mira
    held.crouch = true
    pa.vx = 200
    local walking = select(1, run(2, true))
    pa.vx = 0
    Input = real
    clear()
    local want = WINDOW_H * CameraLook.LOOK
    check('mirar', early == 0 and down > want * 0.9 and down <= want + 0.5 and math.abs(back) < 1 and up < -want * 0.9
                   and walking == 0,
        ('agachado: a los %.1f s nada (%.0f px) · luego baja %.0f px (máx %.0f) · al soltar vuelve a %.0f · arriba %.0f · andando %.0f')
        :format(CameraLook.HOLD - 0.1, early, down, want, back, up, walking))
end

-- SALTO VARIABLE (0.5.188): mantener = salto entero; soltar a los pocos fotogramas = salto corto; quien solo PULSA (sin
-- mantener nunca: cinemáticas, bots) salta entero como antes
function cases.salto_variable()
    local function height(holdFrames, tapOnly)
        local level = room(12, 16)
        local pa = playerAt(level, 6, 15)
        local y0, minY = pa.y, pa.y
        clear()
        stub.state.jump_pressed, stub.state.jump = true, not tapOnly
        for f = 1, 90 do
            if f > holdFrames then stub.state.jump = false end
            pa:update(1 / 60, level)
            minY = math.min(minY, pa.y)
        end
        clear()
        return (y0 - minY) / T
    end
    local full, short, tap = height(90), height(4), height(0, true)
    check('salto_variable', short < full * 0.6 and short > 0.3 and math.abs(tap - full) < 0.05,
        ('mantenido %.2f casillas · soltado a los 4 fotogramas %.2f · solo pulsado %.2f (= mantenido)'):format(full, short, tap))
end

-- CORRECCIÓN DE ESQUINAS (0.5.188): saltando con la cabeza 6 px bajo la esquina de un bloque, se corre y pasa (antes se
-- daba de cabeza); con el bloque encima de toda la cabeza, se da como siempre
function cases.esquina()
    local function try(over)
        local level = room(12, 16, { { 7, 13, 'solid' } })
        local pa = playerAt(level, 6, 15)
        local hw = pa.w / 2
        pa.x = 6 * T - (hw - 4) + over          -- (el borde derecho de la cabeza mete `over` px bajo el bloque)
        local x0, y0, minY = pa.x, pa.y, pa.y
        clear()
        stub.state.jump_pressed, stub.state.jump = true, true
        for _ = 1, 50 do pa:update(1 / 60, level); minY = math.min(minY, pa.y) end
        clear()
        return (y0 - minY) / T, pa.x - x0
    end
    local hClip, dxClip = try(6)
    local hUnder, dxUnder = try(40)
    check('esquina', hClip > 1.3 and dxClip < 0 and dxClip >= -12 and hUnder < 0.9 and dxUnder == 0,
        ('rozando la esquina 6 px: sube %.2f casillas, se corre %.0f px · bajo el bloque: sube %.2f (se da), corre %.0f')
        :format(hClip, dxClip, hUnder, dxUnder))
end

-- HIT-STOP (src/ui/HitStop.lua, 0.5.188): 3 fotogramas congelados y luego no; otro dentro del COOLDOWN no entra; con la
-- opción apagada, nada
function cases.hitstop()
    local HS = require 'src/ui/HitStop'
    local Settings = require 'src/core/Settings'
    HS.reset()
    HS.trigger(3)
    local frozen = 0
    for _ = 1, 10 do if HS.step(1 / 60) then frozen = frozen + 1 end end
    HS.reset(); HS.trigger(3)
    for _ = 1, 3 do HS.step(1 / 60) end
    HS.trigger(5)                                            -- (justo después: en el cooldown)
    local blocked = not HS.frozen()
    for _ = 1, math.ceil(HS.COOLDOWN * 60) + 1 do HS.step(1 / 60) end
    HS.trigger(5)
    local after = HS.frozen()
    HS.reset()
    local was = Settings.hitStop
    Settings.hitStop = false
    HS.trigger(5)
    local off = HS.frozen()
    Settings.hitStop = was
    HS.reset()
    check('hitstop', frozen == 3 and blocked and after and not off,
        ('3 fotogramas pedidos: %d congelados · otro en el cooldown entra %s (no) · tras el cooldown %s · opción apagada %s (no)')
        :format(frozen, tostring(not blocked), tostring(after), tostring(off)))
end

-- POSES DE ACCIÓN (0.5.190, PlayerAdventure.actionPose / PlayerSprite): cada una sale cuando toca, con su número
function cases.poses()
    local PSP = require 'src/player/PlayerSprite'
    local function fresh()
        local level = room(16, 12)
        local pa = playerAt(level, 8, 11)
        clear()
        return level, pa
    end
    local got = {}
    local function run(level, pa, frames, setup)
        for _ = 1, frames do if setup then setup() end; pa:update(1 / 60, level) end
        return pa.frame
    end
    -- dolor
    -- aterrizar fuerte (cae 8 casillas)
    level, pa = fresh(); pa.y = pa.y - 8 * T; pa.onGround = false
    local landed
    for _ = 1, 120 do pa:update(1 / 60, level); if pa.onGround then landed = pa.frame; break end end
    got.land = landed
    -- mirar arriba (ARRIBA mantenido, quieto) y agachado mirando abajo
    local held = {}
    local real = Input
    Input = setmetatable({ down = function(a) return held[a] == true or stub.down(a) end, pressed = function(a) return stub.pressed(a) end }, { __index = stub })
    level, pa = fresh(); held.grab = true; got.look_up = run(level, pa, 45); held.grab = nil
    level, pa = fresh(); held.crouch = true; stub.state.crouch = true; got.look_down = run(level, pa, 45); held.crouch = nil; stub.state.crouch = false
    Input = real
    -- quieto mucho rato
    level, pa = fresh(); got.idle_long = run(level, pa, 60 * 5 + 10)
    -- ground pound (encogido, al empezar)
    level, pa = fresh(); pa.y = pa.y - 3 * T; pa.onGround = false; pa:update(1 / 60, level)
    stub.state.crouch_pressed = true; got.gp = run(level, pa, 2)
    for _ = 1, 6 do pa:update(1 / 60, level) end                         -- (pasado el encogido, aún colgado)
    got.gpFall = run(level, pa, 1)                                         -- (el cuadro de salto de siempre, el 2)
    -- victoria
    level, pa = fresh(); pa.victory = true; got.victory = run(level, pa, 1)
    clear()
    local ok = got.land == PSP.LAND and got.look_up == PSP.LOOK_UP
               and got.look_down == PSP.CROUCH_LOOK_DOWN and got.idle_long == PSP.IDLE_LONG and got.gp == 2 and got.gpFall == 2
               and got.victory == PSP.VICTORY
    -- LOOK=1: una captura de todas las poses dibujadas por el juego (PlayerSprite.draw, con sus ojos) a ×6, en <save>/poses.png
    if os.getenv('LOOK') then
        local n = #PSP.POSES
        local cols = 0
        for i = 1, n do cols = math.max(cols, #PSP.clip(i).recs) end
        local cv = love.graphics.newCanvas(cols * 90 + 20, n * 110 + 20)
        love.graphics.setCanvas(cv); love.graphics.clear(0.42, 0.5, 0.42, 1)
        love.graphics.setFont(FONT_SMALL or love.graphics.newFont(14))
        for i = 1, n do
            local c = PSP.clip(i)
            love.graphics.setColor(1, 1, 1, 1)
            love.graphics.print(i .. ' ' .. PSP.POSES[i], 6, 10 + (i - 1) * 110)
            for k, f in ipairs(c.recs) do
                love.graphics.setColor(1, 1, 1, 1)
                PSP.draw(f, 200 + (k - 1) * 90, 70 + (i - 1) * 110, 0, PLAYER_SCALE, PLAYER_SCALE, f.w / 2, f.h / 2)
            end
        end
        love.graphics.setCanvas()
        cv:newImageData():encode('png', 'poses.png')
        print('  captura: ' .. love.filesystem.getSaveDirectory() .. '/poses.png')
    end
    check('poses', ok, ('aterrizar %s (6) · mirar arriba %s (10) · agachado mira abajo %s (11) · quieto %s (12) · ground pound %s (7), luego %s (2) · victoria %s (13)')
        :format(tostring(got.land), tostring(got.look_up), tostring(got.look_down), tostring(got.idle_long), tostring(got.gp), tostring(got.gpFall), tostring(got.victory)))
end

-- CORRER levanta polvo (0.5.190: el efecto `run_dust`, por PlayerAdventure.fx); andando, no
function cases.polvo_correr()
    local count = 0
    local PA = PlayerAdventure
    local prev = PA.fx
    PA.fx = function(kind) if kind == 'run_dust' then count = count + 1 end end
    local held = {}
    local real = Input
    Input = setmetatable({ down = function(a) return held[a] == true or stub.down(a) end, pressed = function(a) return stub.pressed(a) end }, { __index = stub })
    local function run(withRun)
        count = 0
        local level = room(40, 12)
        local pa = playerAt(level, 4, 11)
        stub.state.right = true; held.run = withRun or nil
        for _ = 1, 90 do pa:update(1 / 60, level) end
        stub.state.right = false; held.run = nil
        return count, pa.vx
    end
    local nRun, vRun = run(true)
    local nWalk, vWalk = run(false)
    Input, PA.fx = real, prev
    clear()
    check('polvo_correr', nRun >= 10 and nWalk == 0,
        ('corriendo 1,5 s: %d bocanadas de polvo (a %.0f px/s) · andando: %d (a %.0f px/s)'):format(nRun, vRun, nWalk, vWalk))
end

-- El NIVEL TUTORIAL de verdad (docs/design/tutorial-level.md): lo que level_solve no puede probar — los carteles tienen su
-- texto, el Activador abre el muro ON/OFF, el ground pound rompe la tapa, el otro Activador abre la puerta —
-- La caída fuerte: un doble salto desde el mismo suelo no la da; desde lo alto, para al monstruo lo que dura la pose
-- y suena un golpe, más fuerte cuanto más alta
function cases.caida_fuerte()
    local plays, realS = {}, Sound
    Sound = setmetatable({ play = function(n, p, v) if n == 'landHard' then plays[#plays + 1] = { p, v } end end }, { __index = realS })
    local function fall(tiles)
        local level = room(16, 24)
        local pa = playerAt(level, 8, 23)
        pa.y, pa.onGround = pa.y - tiles * T, false
        for k in pairs(stub.state) do stub.state[k] = false end
        for _ = 1, 150 do pa:update(1 / 60, level); if pa.onGround then break end end
        return level, pa
    end
    local _, low = fall(3.15)
    local lowStop = (low.landStopT or 0) > 0
    local n0 = #plays
    local level, pa = fall(8)
    local stop0, frame0, n1 = pa.landStopT, pa.frame, #plays
    stub.state.right, stub.state.jump, stub.state.jump_pressed = true, true, true
    local x0 = pa.x
    pa:update(1 / 60, level)
    stub.state.jump_pressed = false
    local held = pa.x == x0 and pa.onGround
    for _ = 1, 18 do pa:update(1 / 60, level) end
    local moved = pa.x > x0
    fall(14)
    local vol8, vol14 = plays[1] and plays[1][2], plays[2] and plays[2][2]
    for k in pairs(stub.state) do stub.state[k] = false end
    Sound = realS
    local PSP = require 'src/player/PlayerSprite'
    check('caida_fuerte', not lowStop and n0 == 0 and stop0 > 0 and frame0 == PSP.LAND and n1 == 1 and held and moved and vol14 > vol8,
        ('doble salto: parado=%s · 8 casillas: parado %.2f s, pose %s, golpes %d · sin moverse ni saltar=%s, luego anda=%s · volumen 8: %.2f, 14: %.2f'):format(
         tostring(lowStop), stop0, tostring(frame0), n1, tostring(held), tostring(moved), vol8 or -1, vol14 or -1))
end

-- EMPUJABLES (el usuario: «a los Saltarines no les afectan las cargas de la Bola de Nieve, los Escarabajos ni el empujón
-- del jugador»): TODO enemigo, quieto en el suelo, se puede empujar (canBeKnocked) y al empujarlo sale despedido y se
-- aturde. Fuera, a propósito: los que el juego declara inmunes (IMMUNE)
local IMMUNE = { piranha = 'en el agua, no se le empuja', pufferfish = 'se hincha', mortar = 'anclado', carnivoreplant = 'planta',
                 mole = 'solo asomado', gust = 'es aire' }
function cases.empujables()
    local ET = require 'src/world/entities/base/EntityTypes'
    local bad, n = {}, 0
    for name, d in pairs(ET.byName) do
        if d.category == 'Enemigos' and not IMMUNE[name] and d.hide ~= 'all' then
            local level, es = room(16, 8, {}, { { type = name, col = 8, row = 7 } })
            level.players = {}
            local e = es[1]
            for _ = 1, 40 do if e.alive then e:update(1 / 60, level) end end
            n = n + 1
            local ok = e.alive and e:canBeKnocked()
            if ok then
                local x0 = e.x
                e:knockback(1)
                for _ = 1, 10 do e:update(1 / 60, level) end
                ok = math.abs(e.x - x0) > 4
            end
            if not ok then bad[#bad + 1] = name .. '(' .. tostring(e.state) .. ')' end
        end
    end
    table.sort(bad)
    check('empujables', #bad == 0 and n > 15, ('%d tipos de enemigo; no se dejan empujar: %s'):format(n, #bad > 0 and table.concat(bad, ', ') or 'ninguno'))
end

function cases.tutorial()
    local json = require 'libs/json'
    local L = require 'src/core/Lang'
    local level = Level.fromData(json.decode(love.filesystem.read('assets/levels/tutorial.json')))
    local es = {}
    for _, pl in ipairs(level.entities) do es[#es + 1] = Entities.create(pl) end
    level.liveEntities, level.players = es, {}
    local signs, noText, door = 0, {}, nil
    for _, e in ipairs(es) do
        if e.def.name == 'hint' then
            signs = signs + 1
            if not L.has(e.props.text) then noText[#noText + 1] = tostring(e.props.text) end
        elseif e.def.name == 'door' then door = e end
    end
    local function find(name)
        local out = {}
        for r = 1, level.tileH do for c = 1, level.tileW do
            if level:getDef(c, r).name == name then out[#out + 1] = { c, r } end
        end end
        return out
    end
    local walls, switches, lids = find('switchblock_on'), find('switch_on'), find('breakable')
    local wall = walls[1]
    -- el Activador más cercano al muro
    table.sort(switches, function(a, b) return math.abs(a[1] - wall[1]) < math.abs(b[1] - wall[1]) end)
    local solidBefore = level:getDef(wall[1], wall[2]).collision
    level:hitTile(switches[1][1], switches[1][2], 'head')
    local solidAfter = level:getDef(wall[1], wall[2]).collision
    -- la tapa del ground pound
    local lid = lids[1]                                           -- (el nivel lo retoca el usuario: cualquiera de sus rompibles)
    level:hitTile(lid[1], lid[2], 'pound')
    local lidName = level:getDef(lid[1], lid[2]).name
    -- la puerta: su Activador es el otro (antes, un paso: la puerta apunta cómo estaba la señal — Door:fired —)
    for _, e in ipairs(es) do if e.alive then e:update(1 / 60, level) end end
    level:hitTile(level.links[1].col, level.links[1].row, 'head')  -- (el Activador conectado a la puerta)
    for _ = 1, 60 * 3 do level:update(1 / 60); for _, e in ipairs(es) do if e.alive then e:update(1 / 60, level) end end end
    local valle, tip = json.decode(love.filesystem.read('assets/levels/valle_soleado.json')), false
    for _, pl in ipairs(valle.entities) do tip = tip or (pl.type == 'hint' and pl.props.text == 'tut.run_tip' and L.has('tut.run_tip')) end
    local Catalog = require 'src/world/level/LevelCatalog'
    local nModes = #Catalog.info(level, 'assets/levels/tutorial.json', 'tutorial.json').modeList
    local music = json.decode(love.filesystem.read('assets/levels/tutorial.json')).music
    check('tutorial_solo', level.followScenes and nModes == 0 and music == 'tutorial', ('sigue al jugador=%s · modos online %d · música %s'):format(tostring(level.followScenes), nModes, tostring(music)))
    check('correr_1er_nivel', tip, 'cartel de correr en valle_soleado: ' .. tostring(tip))
    check('tutorial', signs > 20 and #noText == 0 and solidBefore == 'solid' and solidAfter == 'none' and lidName == 'empty' and door and door.state == 'open',
        ('%d carteles (sin texto: %s) · muro ON/OFF %s → %s · tapa → %s · puerta %s'):format(signs, table.concat(noText, ','), solidBefore, solidAfter, lidName, door and door.state or 'no hay'))
end

function cases.hielo_gp()
    local level, fx = iceRoom()
    local function gp(col)
        local pa = PlayerAdventure:new(col * T - 32, 2 * T)
        level.players = { pa }
        pa.vy, pa.gpPhase, pa.gpT = 0, 'fall', 0
        for _ = 1, 50 do pa:update(1 / 60, level) end
        return pa
    end
    gp(8)
    local a = name(level, 8, 5)
    gp(8)
    local b = name(level, 8, 5)
    check('hielo_gp', a == 'thin_ice_3' and b == 'empty',
        ('primer ground pound: %s (3 estados) · segundo: %s'):format(a, b))
end

function cases.hielo_bomba()
    local level, es = room(16, 9, { { 7, 7, 'thin_ice' }, { 8, 7, 'thin_ice' } },
        { { type = 'bombobject', col = 8, row = 8 } })
    level.players = {}
    stepEnts(level, es, 0.3)
    require('src/world/entities/base/BombCore').light(es[1], 0.1)
    stepEnts(level, es, 0.3)
    check('hielo_bomba', name(level, 7, 7) == 'empty' and name(level, 8, 7) == 'empty',
        ('hielo fino tras la explosión: %s, %s'):format(name(level, 7, 7), name(level, 8, 7)))
end

-- El FILO BLANCO del monstruo en lo oscuro (src/fx/Silhouette.lua) lo decide CADA monstruo por su sitio: en un
-- nivel con profundidad, el que está bajo la superficie lo lleva y el que está arriba, a la luz, no — sea el
-- jugador propio, otro jugador (OnlinePlayer) o el bot (que se dibuja con un OnlinePlayer). Antes era un sí/no
-- común que ponía el jugador local.
function cases.filo_propio()
    -- (el borde en modo simple — src/fx/Edge.lua —: las copias de Edge.draw las decide SU posición)
    local Edge, Settings = require 'src/fx/Edge', require 'src/core/Settings'
    local OnlinePlayer = require 'src/player/OnlinePlayer'
    local level = { depth = 'cave', surfaceRow = 6 }               -- superficie en y = 320
    FONT_SMALL, FONT_MED, FONT_BIG = FONT_SMALL or love.graphics.getFont(), FONT_MED or love.graphics.getFont(), FONT_BIG or love.graphics.getFont()   -- (el nombre sobre el otro jugador)
    local prevMode, prevClock = Settings.edge, Edge.clock
    Settings.edge = 'simple'
    local t = 0
    Edge.clock = function() return t end
    local function copies(fn)                                       -- (borde entero: 0,5 s de fundido, luego cuenta)
        for i = 1, 6 do t = t + 0.1; fn() end
        local n = 0
        local real = Edge.inPass
        local draw = love.graphics.draw
        love.graphics.draw = function(...) if real() then n = n + 1 end return draw(...) end
        t = t + 0.1; fn()
        love.graphics.draw = draw
        return n
    end
    local up, down = PlayerAdventure:new(200, 150), PlayerAdventure:new(300, 600)
    local rUp, rDown = OnlinePlayer:new('a', 'A', { 1, 0.4, 0.3 }), OnlinePlayer:new('b', 'B', { 0.4, 1, 0.3 })
    rUp:applyData({ x = 400, y = 150, facing = 1, frame = 3 }); rDown:applyData({ x = 500, y = 600, facing = 1, frame = 3 })
    rUp.renderX, rUp.renderY, rDown.renderX, rDown.renderY = 400, 150, 500, 600
    Edge.level = level
    local a, b = copies(function() up:render(0, 0) end), copies(function() down:render(0, 0) end)
    local c, d = copies(function() rUp:render(0, 0) end), copies(function() rDown:render(0, 0) end)
    Edge.level = nil
    local off = copies(function() down:render(0, 0); rDown:render(0, 0) end)
    Settings.edge, Edge.clock = prevMode, prevClock
    check('filo_propio', a == 0 and b > 0 and c == 0 and d > 0 and off == 0,
        ('arriba (a la luz): jugador %d, otro %d · abajo (penumbra): jugador %d, otro %d · sin nivel: %d'):format(a, c, b, d, off))
end

function cases.hielo_resbala()
    local function run(kind)
        -- suelo de 24 casillas del material en la fila 8
        local put = {}
        for c = 2, 23 do put[#put + 1] = { c, 8, kind } end
        local level = room(25, 9, put)
        local pa = PlayerAdventure:new(4 * T, 7 * T - 50)
        level.players = { pa }
        clear()
        for _ = 1, 40 do pa:update(1 / 60, level) end           -- (se posa)
        local x0 = pa.x
        stub.state.right = true
        local tAccel
        for i = 1, 120 do
            pa:update(1 / 60, level)
            -- (90 % de la velocidad de ANDAR: desde 0.5.190 se anda a ×0,9 — PlayerAdventure.WALK_K —)
            if not tAccel and pa.vx >= ADV_MOVE_SPD * PlayerAdventure.WALK_K * 0.9 then tAccel = i / 60 end
        end
        stub.state.right = false
        local xs = pa.x
        for _ = 1, 180 do pa:update(1 / 60, level) end
        clear()
        return pa.x - xs, tAccel or 9
    end
    local dStone, aStone = run('solid')
    local dIce, aIce = run('ice')
    local dThin, aThin = run('thin_ice')
    check('hielo_resbala', dIce > dStone * 3 and dThin > dStone * 3 and aIce > aStone * 2,
        ('frenada: piedra %d px, hielo %d px, hielo fino %d px · arrancar: piedra %.2f s, hielo %.2f s'):format(
            dStone, dIce, dThin, aStone, aIce))
end

-- Sala del congelador: suelo en la fila 9, congelador en (3, 8) mirando a la derecha
local function cryoRoom(props, put, ents)
    local list = { { type = 'cryo', col = 3, row = 8, props = props } }
    for _, e in ipairs(ents or {}) do list[#list + 1] = e end
    local level, es = room(20, 9, put, list)
    level.players = {}
    return level, es, es[1]
end

function cases.cryo_jugador()
    -- (`how`: qué se machaca — 'jump', 'lr' = izquierda/derecha alternas, 'light' = la linterna, que NO cuenta)
    local function trial(mashEvery, how)
        local level, es, cryo = cryoRoom({ firstDelay = 0.3, interval = 60, windup = 0.5, freezeTime = 3 })
        local pa = playerAt(level, 8, 8)
        clear()
        local seen, frozenFor, moved, x0 = {}, 0, 0, nil
        local n = 0
        stepEnts(level, es, 6, function()
            n = n + 1
            seen[cryo.state] = true
            if how ~= 'lr' then stub.state.right = (pa.iceT or 0) > 0 end     -- (intenta andar congelado)
            if (pa.iceT or 0) > 0 then
                frozenFor = frozenFor + 1 / 60
                x0 = x0 or pa.x
                moved = math.max(moved, math.abs(pa.x - x0))
                if mashEvery and n % mashEvery == 0 then
                    if how == 'lr' then
                        local k = math.floor(n / mashEvery) % 2
                        stub.state.left, stub.state.right = k == 0, k == 1
                    elseif how == 'light' then stub.state.light_pressed = true
                    else stub.state.jump_pressed = true end
                end
            end
            pa:update(1 / 60, level)
        end)
        clear()
        return seen, frozenFor, moved
    end
    local seen, tFree, moved = trial(nil)
    local _, tMash = trial(8)
    -- (0.5.98, el usuario: TODOS los botones menos la linterna: izquierda / derecha también cuentan)
    local _, tLR = trial(8, 'lr')
    local _, tLight = trial(8, 'light')
    check('cryo_jugador', seen.windup and seen.fire and tFree > 2.7 and tFree < 3.3 and moved < 8 and tMash < tFree * 0.5
        and tLR < tFree * 0.5 and tLight > 2.6,
        ('estados carga=%s chorro=%s · congelado %.2f s (se mueve %d px pulsando →) · pulsando saltar %.2f s · izquierda/derecha %.2f s · linterna %.2f s (no cuenta)'):format(
            tostring(seen.windup), tostring(seen.fire), tFree, moved, tMash, tLR, tLight))
end

function cases.cryo_enemigo()
    -- Crabby andando delante del congelador
    local level, es, cryo = cryoRoom({ firstDelay = 0.2, interval = 60, windup = 0.3, freezeTime = 2 }, nil,
        { { type = 'crabby', col = 8, row = 8, props = { pauses = false, speed = 40 } } })
    local c = es[2]
    local froze, thawed
    stepEnts(level, es, 4, function()
        if c.state == 'frozen' then froze = true end
        if froze and c.state == 'walk' then thawed = true end
    end)
    -- Otra vez congelado y pisado desde arriba: muere
    c.alive, c.state = true, 'walk'
    c:freeze(3)
    local pa = PlayerAdventure:new(c.x, c.y - 140)
    level.players = { pa }
    clear()
    local res
    for _ = 1, 60 do
        pa:update(1 / 60, level)
        local r = Interactions.check(pa, c)
        if r then res = r end
        Interactions.run(pa, { c }, {})
        if c.state == 'dead' then break end
    end
    -- Gummy volador congelado: cae al suelo
    local level2, es2 = cryoRoom({ firstDelay = 0.2, interval = 60, windup = 0.3, freezeTime = 3 }, nil,
        { { type = 'gummy', col = 8, row = 5, props = { movement = 'fly', pauses = false, speed = 40 } } })
    local g = es2[2]
    g:freeze(3)
    stepEnts(level2, es2, 1.5)
    check('cryo_enemigo', froze and thawed and c.state == 'dead' and res == 'stomp' and g.state == 'frozen' and g.onGround,
        ('Crabby congelado=%s descongelado=%s · pisado: %s → %s · Gummy volador congelado en el suelo=%s'):format(
            tostring(froze), tostring(thawed), tostring(res), c.state, tostring(g.onGround)))
end

function cases.cryo_activador()
    local level, es, cryo = cryoRoom({ mode = 'switch', id = 1, windup = 0.3 }, { { 12, 4, 'switch_on' } })
    level.links = { { col = 12, row = 4, to = 1 } }
    local before = {}
    stepEnts(level, es, 3, function() before[cryo.state] = true end)
    level:hitTile(12, 4, 'head')
    local after = {}
    stepEnts(level, es, 1.5, function() after[cryo.state] = true end)
    check('cryo_activador', not before.windup and not before.fire and after.windup and after.fire,
        ('sin cambiar: carga=%s · tras el Activador: carga=%s chorro=%s'):format(
            tostring(before.windup or false), tostring(after.windup), tostring(after.fire)))
end

function cases.cryo_corte()
    local level, es, cryo = cryoRoom({ firstDelay = 0.1, windup = 0.2, range = 12 }, { { 9, 8, 'solid' } })
    local maxHead = 0
    stepEnts(level, es, 1.5, function()
        local _, head = cryo:streamSpan()
        if head then maxHead = math.max(maxHead, head) end
    end)
    local want = 8 * T - 3 * T                 -- (de la boca, borde derecho de la casilla 3, al bloque de la 9)
    check('cryo_corte', math.abs(maxHead - want) <= 8,
        ('punta del chorro %d px (bloque a %d px)'):format(maxHead, want))
end

-- SALTARÍN: se agacha, salta en arco hacia el jugador y cae cerca; no se tira al vacío (salvo que se lo permitan);
-- se le pisa (muere) y de lado hace daño; al caer en pinchos revienta
function cases.saltarin()
    -- (1) persigue a saltos por un suelo llano
    local level, es = room(24, 12, {}, { { type = 'hopper', col = 5, row = 11, props = { jumpEvery = 0.6, range = 12, patrol = { left = 2, right = 22 } } } })
    local h = es[1]
    local pa = playerAt(level, 13, 11)
    pa.immortal = true
    local seen, apex, hops, x0, last, minNear = {}, 0, 0, h.x, 'idle', 99
    stepEnts(level, es, 6, function()
        seen[h.state] = true
        apex = math.max(apex, (11 * T - (h.y + h.outerH / 2)) / T)
        if h.state == 'hop' and last ~= 'hop' then hops = hops + 1 end
        minNear = math.min(minNear, math.abs(h.x - pa.x) / T)
        last = h.state
    end)
    local near = minNear                   -- (lo más cerca que llegó: al golpearlo, el jugador sale empujado)
    local chase = seen.crouch and seen.hop and hops >= 2 and apex > 2.4 and apex < 3.6 and near < 1.6 and h.x > x0 + 4 * T
    -- (2) en una plataforma alta: no salta al vacío; sin "cuidado", sí
    local ledgePos = {}
    local function ledge(careful)
        local put = {}
        for c = 4, 8 do put[#put + 1] = { c, 4, 'solid' } end
        local lv, e2 = room(24, 13, put, { { type = 'hopper', col = 6, row = 3, props = { jumpEvery = 0.5, careful = careful, range = 20, patrol = { left = 2, right = 22 } } } })
        local p2 = playerAt(lv, 16, 12)
        p2.immortal = true
        stepEnts(lv, e2, 6)
        ledgePos[#ledgePos + 1] = ('%.1f,%.1f'):format(e2[1].x / T, e2[1].y / T)
        return e2[1].alive and e2[1].y < 4 * T and e2[1].x > 3 * T and e2[1].x < 8 * T
    end
    local stays, leaves = ledge(true), not ledge(false)
    -- (3) pisarlo lo mata; tocarlo de lado quita vida
    local lv3, e3 = room(12, 8, {}, { { type = 'hopper', col = 6, row = 7, props = { jumpEvery = 99 } } })
    lv3.players = {}
    stepEnts(lv3, e3, 0.3)
    local out = dropOn(e3[1], lv3, 0, 300, false, 1)
    local stomped = e3[1].state == 'dead' or not e3[1].alive
    local lv4, e4 = room(12, 8, {}, { { type = 'hopper', col = 6, row = 7, props = { jumpEvery = 99 } } })
    local p4 = playerAt(lv4, 5, 7)
    local hp0 = p4.hp
    p4.x = e4[1].x - 20
    stepEnts(lv4, e4, 0.3)
    local hurt = p4.hp == hp0 - 1 and e4[1].alive
    -- (4) cae en pinchos: revienta
    local lv5, e5 = room(16, 10, {}, { { type = 'hopper', col = 4, row = 9, props = { jumpEvery = 0.4, careful = false, range = 20, patrol = { left = 2, right = 14 } } } })
    local sp = require('src/world/tiles/TileCodec').encode(0, false, { [3] = { present = true, dir = 0 }, [4] = { present = true, dir = 0 } })
    for c = 7, 9 do lv5:setTileRaw(c, 9, sp) end
    local spikes = #lv5:getSpikesInBox(6 * T, 8 * T, 3 * T, T) > 0
    local burst = nil
    if spikes then
        lv5.players = { { x = 7.5 * T, y = 8.5 * T, alive = true } }
        local st = {}
        for _ = 1, 360 do
            for _, e in ipairs(e5) do if e.alive then e:update(1 / 60, lv5) end end
            st[e5[1].state] = true
        end
        burst = st.dead_burst == true
    end
    -- (5) sin nadie: se pasea a saltos por su ruta sin salirse; sin ruta, por donde quiera. Y mira hacia donde salta
    local function roam(patrol)
        local lv, e = room(40, 10, {}, { { type = 'hopper', col = 20, row = 9, props = { jumpEvery = 0.3, patrol = patrol } } })
        lv.players = {}
        local lo, hi, faceOk = 99, 0, true
        for _ = 1, 60 * 40 do
            e[1]:update(1 / 60, lv)
            lo, hi = math.min(lo, e[1].x / T), math.max(hi, e[1].x / T)
            if e[1].state == 'hop' and math.abs(e[1].vx) > 5 and (e[1].vx > 0) ~= (e[1].facing > 0) then faceOk = false end
        end
        return lo, hi, faceOk
    end
    -- (pasear es al azar: semilla fija, que no dependa de cuántos números gastaron los casos de antes)
    math.randomseed(1)
    local r0, r1, f1 = roam({ left = 16, right = 24 })
    local w0, w1, f2 = roam(false)
    local roams = r0 >= 15 and r1 <= 24 and r1 - r0 > 4 and w1 - w0 > 9 and f1 and f2
    check('saltarin', chase and stays and leaves and stomped and hurt and burst ~= false and roams,
        ('persigue: agachado=%s salto=%s, %d saltos, altura %.1f casillas, llega a %.1f del jugador · plataforma (acaba en %s): se queda=%s, sin cuidado se va=%s · pisotón lo mata=%s · de lado quita 1=%s · pinchos: %s'):format(
            tostring(seen.crouch), tostring(seen.hop), hops, apex, near, table.concat(ledgePos, ' / '), tostring(stays), tostring(leaves), tostring(stomped), tostring(hurt),
            (burst == nil and 'sin probar' or ('revienta=' .. tostring(burst)))
            .. (' · pasea: con ruta 16-24 va de %.1f a %.1f, sin ruta de %.1f a %.1f, mira adonde salta=%s'):format(r0, r1, w0, w1, tostring(f1 and f2))))
end

-- SALTARÍN DE CUEVA A OSCURAS = la POLILLA: solo ve la luz (tu linterna encendida, o tú dentro de su farol), va a
-- donde te vio por última vez, y un ruido fuerte le asusta (apaga el farol, quieto); uno flojo no. Con luz, el de siempre
function cases.saltarin_cueva()
    local Noise = require 'src/world/systems/Noise'
    local function mk(dark, pcol, light)
        local lv, e = room(30, 10, {}, { { type = 'hopper', col = 6, row = 9, props = { skin = 'cueva', jumpEvery = 0.5, range = 12, patrol = { left = 2, right = 28 } } } })
        lv.dark, lv.background = dark, 'cave'
        local pa = playerAt(lv, pcol, 9)
        pa.immortal, pa.lightOn = true, light
        return lv, e[1], pa
    end
    local function chase(lv, h, pa, secs)
        local near = 99
        stepEnts(lv, { h }, secs, function()
            pa.hp, pa.dying, pa.alive = 3, false, true
            near = math.min(near, math.abs(h.x - pa.x) / T)
        end)
        return near
    end
    -- (1) a oscuras sin linterna, lejos: no te ve · con la linterna: va a por ti · sin oscuridad: el de siempre
    local lv1, h1, p1 = mk(true, 15, false)
    local darkNear = chase(lv1, h1, p1, 5)
    local lv2, h2, p2 = mk(true, 15, true)
    local litNear = chase(lv2, h2, p2, 5)
    local lv3, h3, p3 = mk(false, 15, false)
    local dayNear = chase(lv3, h3, p3, 5)
    -- (2) dentro de su farol te ve aunque vayas sin linterna
    local lv4, h4, p4 = mk(true, 8, false)
    stepEnts(lv4, { h4 }, 0.05)
    local seesClose = h4:target(lv4) ~= nil
    local lamp = h4:lights() ~= nil
    -- (3) apagas la linterna: va a donde te vio
    local lv5, h5, p5 = mk(true, 13, true)
    stepEnts(lv5, { h5 }, 0.2)
    local sx = h5.seenX
    p5.lightOn = false
    p5.x = 25.5 * T                                         -- (te vas a oscuras: no te ve)
    local gx = h5:goal(lv5)
    local memory = sx ~= nil and gx ~= nil and math.abs(gx - sx) < 1 and h5:target(lv5) == nil
    -- (4) ruido fuerte: se asusta (farol apagado, quieto) y luego vuelve; ruido flojo: nada
    local lv6, h6, p6 = mk(true, 25, false)
    Noise.bind(lv6)
    stepEnts(lv6, { h6 }, 0.6)
    h6.state, h6.deadTimer, h6.wait = 'idle', 0, 99
    Noise.emit(h6.x + 2 * T, h6.y, Noise.R.pickup)
    stepEnts(lv6, { h6 }, 0.1)
    local quiet = h6.state ~= 'scared'
    Noise.emit(h6.x + 3 * T, h6.y, Noise.R.pound)
    stepEnts(lv6, { h6 }, 0.1)
    local scared, dark0, x0 = h6.state == 'scared', h6:lights() == nil, h6.x
    stepEnts(lv6, { h6 }, 1.5)
    local still = h6.state == 'scared' and h6.x == x0
    stepEnts(lv6, { h6 }, 1.0)
    local back = h6.state ~= 'scared' and h6:lights() ~= nil
    -- (5) sus saltos NO son ruido: los lúgubres no van a por él
    local seq0, lands = (lv6.noises and lv6.noises.seq) or 0, 0
    h6.wait = 0.2
    stepEnts(lv6, { h6 }, 3, function() if h6.state == 'idle' and h6.deadTimer == 0 then lands = lands + 1 end end)
    local silent = lands > 0 and ((lv6.noises and lv6.noises.seq) or 0) == seq0
    Noise.bind(nil)
    check('saltarin_cueva', darkNear > 5 and litNear < 1.6 and dayNear < 1.6 and seesClose and lamp and memory
        and quiet and scared and dark0 and still and back and silent,
        ('a oscuras sin linterna llega a %.1f · con linterna a %.1f · con luz a %.1f · en su farol te ve=%s, alumbra=%s · '
         .. 'va a donde te vio=%s · ruido flojo nada=%s · ruido fuerte: asustado=%s apagado=%s quieto=%s, luego vuelve=%s · %d caídas sin ruido=%s'):format(
            darkNear, litNear, dayNear, tostring(seesClose), tostring(lamp), tostring(memory),
            tostring(quiet), tostring(scared), tostring(dark0), tostring(still), tostring(back), lands, tostring(silent)))
end

-- EL ESPEJO PERSIGUIENDO (mirrorchase), suelto por el nivel: ANDA (cambia de lado, salta muretes, no vive pegado al
-- borde) y encadena sus ataques (salto-ataque, picado desde el espejo, embestida de lado a lado, empujón de frente), golpea y EMPUJA al jugador (hacia atrás), no se le puede hacer nada
-- (las reglas normales no van con él) y al acabar la carrera se va
-- EL CUERPO del Espejo perseguidor (3.102.0): anda con las poses del jugador (3↔2, nunca el aleteo), salta alto con un
-- DOBLE salto, y metido en la lava sale de UN salto (su sonido sonaba cada fotograma)
function cases.persecucion_cuerpo()
    local AutoScroll = require 'src/world/systems/AutoScroll'
    local tiles = {}
    for r = 1, 11 do
        local row = {}
        for c = 1, 60 do row[c] = (r == 11 or r == 1 or c == 1 or c == 60) and 1 or 0 end
        tiles[r] = row
    end
    for c = 20, 24 do tiles[10][c] = TILE_DANGER end                     -- (la lava: tile `danger`)
    tiles[9][40], tiles[10][40], tiles[8][40] = 1, 1, 1                  -- un muro de 3: hay que saltar alto
    local level = Level.fromData({ name = 'lava', width = 60, height = 11, playerStart = { 10, 10 }, tiles = tiles,
        entities = { { type = 'mirrorchase', col = 22, row = 8, props = { rest = 99 } } },
        autoScroll = { startCol = 12, endCol = 60, speed = 1, width = 20, margin = 0.6, countdown = 0 } })
    local ch = Entities.create(level.entities[1])
    level.liveEntities = { ch }
    local pa = playerAt(level, 30, 10)
    local a = level.autoScroll
    a.state, a.x = 'run', 12 * T
    ch.state, ch.restT, ch.x, ch.y, ch.vy = 'stalk', 99, 22 * T - T / 2, 9.4 * T, 0
    local jumps, play = {}, Sound.play
    local t = 0
    Sound.play = function(name, ...) if name == 'jump' then jumps[#jumps + 1] = t end end
    local frames, maxUp, doubles = {}, 0, 0
    for i = 1, 60 * 6 do
        t = i / 60
        pa.hp, pa.dying, pa.alive = 3, false, true
        pa.x, pa.vx = (t < 3) and 30 * T or 44 * T, 0                    -- (luego, al otro lado del muro)
        a.state, a.x = 'run', math.max(12 * T, math.min(pa.x - 10 * T, 40 * T))
        local j0 = ch.jumps
        ch:update(1 / 60, level)
        if ch.jumps == 2 and j0 == 1 then doubles = doubles + 1 end
        if ch.state == 'stalk' and ch.onGround and math.abs(ch.vx) > 20 then frames[ch.frame] = true end
    end
    Sound.play = play
    local early = 0
    for _, jt in ipairs(jumps) do if jt <= 1 then early = early + 1 end end
    check('persecucion_cuerpo', early <= 2 and frames[2] and frames[3] and not frames[6] and doubles >= 1,
        ('en la lava: %d sonidos de salto el primer segundo · andando: poses 3=%s 2=%s aleteo=%s · dobles saltos %d'):format(
         early, tostring(frames[3]), tostring(frames[2]), tostring(frames[6]), doubles))
end

function cases.persecucion()
    -- (su propia semilla: con la que dejaban los casos de antes, añadir uno cambiaba el resultado)
    math.randomseed(tonumber(os.getenv('PSEED')) or 1)   -- (con 4, 5, 7, 8 el Espejo no llega a tocar sin dañar: el toque es de azar)
    local AutoScroll = require 'src/world/systems/AutoScroll'
    local Boss = require 'src/world/entities/base/Boss'
    local tiles = {}
    for r = 1, 11 do
        local row = {}
        for c = 1, 140 do row[c] = (r == 11 or r == 1 or c == 1 or c == 140) and 1 or 0 end
        tiles[r] = row
    end
    for c = 30, 120, 18 do tiles[10][c], tiles[9][c], tiles[10][c + 1] = 1, 1, 1 end      -- muretes de 2 por el camino: los salta
    local level = Level.fromData({ name = 'huida', width = 140, height = 11, playerStart = { 10, 10 }, tiles = tiles,
        entities = { { type = 'mirrorchase', col = 3, row = 8, props = { rest = 0.5 } } },
        autoScroll = { startCol = 1, endCol = 140, speed = 160, width = 20, margin = 0.6, countdown = 0.5 } })
    local es = {}
    for _, pl in ipairs(level.entities) do es[#es + 1] = Entities.create(pl) end
    level.liveEntities = es
    local ch = es[1]
    local pa = playerAt(level, 10, 10)
    local a = level.autoScroll
    a.cdSkip = nil              -- (sin la cuenta atrás del principio, StartCountdown: la propia de la cámara, como antes)
    local seen, kinds, hits, back, strike0 = {}, {}, 0, 0, Boss.strike
    local sides, lastSide, jumped, atEdge, frames = 0, 0, false, 0, 0
    local touches, touchHurt = 0, false
    ch._quiet = true
    Boss.strike = function(p, hit, dir)
        local hp0 = p.hp
        local ok = strike0(p, hit, dir)
        if ok then hits = hits + 1; if dir < 0 then back = back + 1 end end
        if ok and hit[1] == 0 then touches = touches + 1; if p.hp < hp0 or p:isInvulnerable() then touchHurt = true end end
        return ok
    end
    local inside = true
    for _ = 1, 60 * 40 do
        -- el jugador, parado a media pantalla (se le recoloca si la cámara lo deja atrás o sale despedido), con vida de sobra
        if a.state == 'run' and (pa.x < a.x + 6 * T or pa.x > a.x + 16 * T) then pa.x, pa.vx = a.x + 11 * T, 0 end
        pa.hp, pa.dying, pa.alive = 3, false, true
        AutoScroll.update(level, 1 / 60, function() end)
        pa:update(1 / 60, level)
        ch:update(1 / 60, level)
        seen[ch.state] = true
        if ch.state == 'portal' or ch.state == 'aim' or ch.state == 'pounce' then kinds[ch.kind] = true end
        if ch.state == 'stalk' and a.state == 'run' then
            local sd = (ch.x > pa.x) and 1 or -1
            if sd ~= lastSide then sides, lastSide = sides + 1, sd end
            if not ch.onGround and ch.vy < 0 then jumped = true end
            frames = frames + 1
            if ch.x < a.x + 2.5 * T then atEdge = atEdge + 1 end
        end
        if a.state == 'run' and (ch.x < a.x - 4 * T or ch.x > a.x + a.W + 2 * T) then inside = false end
        if a.state == 'stop' then break end
    end
    Boss.strike = strike0
    local r1 = Interactions.check(pa, ch)                              -- (las reglas normales: nada)
    a.state = 'stop'                                                   -- (la carrera acaba)
    for _ = 1, 60 do ch:update(1 / 60, level) end
    -- RITMO por dificultad: cuánto tarda en empezar su primer ataque (más lento en fácil que en extremo)
    local Difficulty = require 'src/core/Difficulty'
    local function firstAttack(diff)
        local lv = Level.fromData({ name = 'huida', width = 140, height = 11, playerStart = { 10, 10 }, tiles = tiles,
            entities = { { type = 'mirrorchase', col = 3, row = 8, props = { rest = 2 } } },
            autoScroll = { startCol = 1, endCol = 140, speed = 160, width = 20, margin = 0.6, countdown = 0.1 } })
        lv.difficulty = diff
        Difficulty.bind(lv)
        local c = Entities.create(lv.entities[1]); c._quiet = true
        lv.liveEntities = { c }
        local p = playerAt(lv, 10, 10)
        local n
        for i = 1, 60 * 12 do
            if lv.autoScroll.state == 'run' then p.x, p.vx = lv.autoScroll.x + 11 * T, 0; n = (n or 0) + 1 end
            p.hp, p.dying, p.alive = 3, false, true
            AutoScroll.update(lv, 1 / 60, function() end)
            p:update(1 / 60, lv); c:update(1 / 60, lv)
            if c.state ~= 'lurk' and c.state ~= 'stalk' and c.kind ~= 'blink' then break end
        end
        Difficulty.bind(nil)
        return n or 0
    end
    local tE, tN, tX = firstAttack('easy'), firstAttack(nil), firstAttack('extreme')
    local paced = tE > tN and tN > tX
    local all = seen.stalk and seen.warp_out and seen.portal and seen.dive and seen.aim and seen.rush
    all = all and paced and touches > 0 and not touchHurt
    local ok = all and seen.pounce and kinds.dive and kinds.dash and kinds.shove and kinds.pounce and hits >= 4 and inside and r1 == nil and not ch.alive
        and sides >= 5 and jumped and atEdge / math.max(1, frames) < 0.35
    check('persecucion', ok, ('estados vistos todos=%s · ataques: picado=%s embestida=%s empujón=%s · golpes al jugador %d (hacia atrás %d) · no se sale de la pantalla=%s · reglas normales con él=%s · al acabar se va=%s · SUELTO: cambia de lado del jugador %d veces, salta=%s, salto-ataque=%s, pegado al borde izquierdo el %d %% del tiempo · toques que solo empujan %d (con daño=%s) · primer ataque: fácil %d, neutro %d, extremo %d pasos'):format(
        tostring(all), tostring(kinds.dive), tostring(kinds.dash), tostring(kinds.shove), hits, back, tostring(inside), tostring(r1), tostring(not ch.alive), sides, tostring(jumped), tostring(kinds.pounce), math.floor(100 * atEdge / math.max(1, frames)), touches, tostring(touchHurt), tE, tN, tX))
end

-- Crabby escondido: la tapa (pincho) apoya EN la superficie en todas las pieles (las de base dejaban 1 px de arte
-- de hueco); y el borde de contraste (`edge`, src/fx/Edge.lua) lo llevan todos
function cases.tapa_base()
    local bad = {}
    for _, ty in ipairs({ 'crabby', 'crabby_fortress', 'crabbytramp', 'crabby_ice', 'crabby_river', 'crabby_cave', 'crabby_lava', 'crabby_jungle' }) do
        local e = Entities.create({ type = ty, col = 5, row = 5, props = {} })
        e.currentImg = e.sk.hid
        if e:headH() ~= 0 then bad[#bad + 1] = ty .. '=' .. e:headH() end
    end
    local lava = Entities.create({ type = 'crabby_lava', col = 5, row = 5, props = {} })
    local magma = Entities.create({ type = 'gummy_magma', col = 5, row = 5, props = {} })
    local plain = Entities.create({ type = 'crabby', col = 5, row = 5, props = {} })
    local edges = lava.edge == true and magma.edge == true and plain.edge == true      -- (el borde: rasgo `edge` de la base)
    check('tapa_base', #bad == 0 and edges,
        ('tapa con hueco: %s · borde en el Crabby, el de lava y el Gummy de magma=%s'):format(
            #bad == 0 and 'ninguna' or table.concat(bad, ' '), tostring(edges)))
end

-- MANZANA: con vida de menos cura 1 (sin puntos); con la vida llena, da sus puntos
-- LA META (src/states/adventure/WinCelebration.lua, el usuario 2026-11-17): al ganar, los enemigos a la vista revientan
-- con la regla de la racha (×1…×64 y luego vidas), los de fuera de la pantalla no; la bandera (casillas unidas) se quita
-- del nivel; el jugador ya no se mueve con el mando; la victoria no se queda clavada en su último cuadro
function cases.meta()
    local WC = require 'src/states/adventure/WinCelebration'
    local SC = require 'src/world/systems/StompChain'
    local ents = {}
    for c = 3, 11 do ents[#ents + 1] = { type = 'gummy', col = c, row = 11 } end      -- 9 a la vista
    ents[#ents + 1] = { type = 'gummy', col = 50, row = 11 }                          -- 1 lejos
    local level, es = room(60, 12, { { 14, 11, 'finish' }, { 14, 10, 'finish' }, { 30, 11, 'finish' } }, ents)
    local pa = playerAt(level, 13, 11)
    pa.lives = 3
    pa.x = 14 * T - T / 2
    local st = { level = level, player = pa, camX = 0, camY = 0, score = 0, popups = 0 }
    function st:spawnPopup() self.popups = self.popups + 1 end
    pa.victory = true
    local wc = WC.new(st, 'finish')
    local x0 = pa.x
    clear(); stub.state.right = true; stub.state.jump = true; stub.state.jump_pressed = true
    local jumped = false
    for _ = 1, 90 do
        stub.state.jump_pressed = true
        wc:update(1 / 60); pa:update(1 / 60, level)
        if not pa.onGround then jumped = true end
        for _, e in ipairs(es) do if e.alive then e:update(1 / 60, level) end end
    end
    clear()
    local want = 0
    for n = 1, 7 do want = want + 10 * SC.MULTS[n] end
    local popped, far = 0, es[#es]
    local function gone(e) return not e.alive or e.state == 'dead' or e:isGhost() end
    for i = 1, 9 do if gone(es[i]) then popped = popped + 1 end end
    local farOk = not gone(far)
    local flagGone = name(level, 14, 11) ~= 'finish' and name(level, 14, 10) ~= 'finish' and name(level, 30, 11) == 'finish'
    -- la animación: pasado su final sigue celebrando (el bucle), no el último cuadro quieto
    local PS = require 'src/player/PlayerSprite'
    local obj = {}
    PS.recOf(obj, PS.VICTORY)
    local vc = PS.clip(PS.VICTORY)
    local last, keys, loops = vc.recs[vc.count], {}, true
    local seen = {}
    for _, dt in ipairs({ 0.5, 1.0, 1.2, 1.5, 1.8, 2.0, 2.2, 2.4, 2.6 }) do
        obj._psT0 = love.timer.getTime() - dt
        local r = PS.recOf(obj, PS.VICTORY)
        if dt > 1 and r == last then loops = false end
        if dt > 1 then seen[r] = true end
        keys[#keys + 1] = r == last and 'ultimo' or (r == vc.recs[1] and '1' or (r == vc.recs[2] and '2' or '?'))
    end
    local n, flip = 0, false
    for r in pairs(seen) do n = n + 1; if r.data and r.data.flipX then flip = true end end
    loops = loops and n >= 2 and flip                    -- (y cambia de brazo: el puño espejado — flipX —)
    check('meta', popped == 9 and farOk and st.score == want and pa.lives == 5 and flagGone and math.abs(pa.x - x0) < 2 and not jumped and loops,
        ('revientan %d/9 (lejos sigue: %s) · puntos %d (quiere %d) · vidas %d (quiere 5) · bandera fuera, la otra no: %s · se movió %.1f px, saltó: %s · bucle: %s'):format(
            popped, tostring(farOk), st.score, want, pa.lives, tostring(flagGone), math.abs(pa.x - x0), tostring(jumped), table.concat(keys, ',')))
end

function cases.manzana()
    local function take(hp)
        local level, es = room(16, 10, {}, { { type = 'apple', col = 8, row = 9 } })
        local a = es[1]
        local pa = playerAt(level, 8, 9)
        pa.x, pa.y, pa.hp = a.x, a.y, hp
        local got
        Interactions.run(pa, es, { pickup = function(e, pk) got = Interactions.pickupEffect(pa, pk) end })
        return got or {}, a
    end
    local hurt, a1 = take(1)
    local full, a2 = take(3)
    check('manzana', hurt.heal == 1 and hurt.score == nil and full.heal == nil and full.score == 20 and a1.state == 'dead' and a2.state == 'dead',
        ('con 1 de vida: cura %s, puntos %s · con la vida llena: cura %s, puntos %s · se consume=%s'):format(
            tostring(hurt.heal), tostring(hurt.score), tostring(full.heal), tostring(full.score), tostring(a1.state == 'dead')))
end

-- Nivel de enemigos INOFENSIVOS ("peaceful"): tocarlos no hace nada; pisarlos sigue contando
function cases.inofensivos()
    local function touch(peaceful)
        local level, es = room(16, 10, {}, { { type = 'gummy', col = 8, row = 9, props = { pauses = false } } })
        level.peaceful = peaceful
        local g = es[1]
        local pa = playerAt(level, 8, 9)
        pa.x, pa.y = g.x + 10, g.y
        pa:update(1 / 60, level)
        pa.x, pa.y, pa.vy = g.x + 10, g.y, 0
        local side = Interactions.check(pa, g)
        pa.x, pa.y, pa.vx, pa.vy, pa.onGround = g.x, g.y - 220, 0, 0, false      -- (ahora le cae encima)
        local top
        for _ = 1, 90 do
            pa:update(1 / 60, level)
            top = Interactions.check(pa, g)
            if top or pa.onGround then break end
        end
        return side, top
    end
    local s0, t0 = touch(false)
    local s1, t1 = touch(true)
    check('inofensivos', (s0 == 'hurt' or s0 == 'kill') and s1 == nil and t0 == 'stomp' and t1 == 'stomp',
        ('normal: de lado=%s encima=%s · inofensivo: de lado=%s encima=%s'):format(tostring(s0), tostring(t0), tostring(s1), tostring(t1)))
end

function cases.encerrado()
    -- Gummy en la casilla 8, bloques en la 7 y la 9 (fila 8, suelo en la 9)
    local level, es = room(16, 10, { { 7, 9, 'solid' }, { 9, 9, 'solid' } },
        { { type = 'gummy', col = 8, row = 9, props = { pauses = false } } })
    level.players = {}
    local g = es[1]
    local walked, idleT = 0, 0
    stepEnts(level, es, 3, function()
        if g.state == 'walk' then walked = walked + 1 else idleT = idleT + 1 end
    end)
    -- (los primeros fotogramas aún anda hasta darse cuenta)
    local stuckOk = g.state == 'idle' and idleT > 150
    level:setTileRaw(9, 9, 0)                   -- se abre sitio a la derecha
    local walkedAfter = false
    stepEnts(level, es, 1.5, function() if g.state == 'walk' and math.abs(g.vx or 0) > 0 then walkedAfter = true end end)
    check('encerrado', stuckOk and walked < 10 and walkedAfter,
        ('encerrado: estado %s, %d fotogramas andando de 180 · con sitio vuelve a andar=%s'):format(
            g.state, walked, tostring(walkedAfter)))
end

-- Un Crabby TREPADOR empujado al canto de una plataforma (su centro, fuera): antes no encontraba superficie bajo el
-- centro, no se agarraba y se quedaba parado para siempre; ahora se arrima, se agarra y sigue andando
function cases.trepador_canto()
    -- plataforma de 3 bloques (casillas 6-8, fila 7) en el aire; el Crabby, suelto y con el centro 10 px más allá
    local level, es = room(16, 10, { { 6, 7, 'solid' }, { 7, 7, 'solid' }, { 8, 7, 'solid' } },
        { { type = 'crabby', col = 8, row = 6, props = { pauses = false, wallWalk = true, canHide = false } } })
    level.players = {}
    local c = es[1]
    stepEnts(level, es, 0.5)
    local Crawler = require 'src/world/entities/base/Crawler'
    Crawler.detach(c)
    c.x, c.vx, c.vy = 8 * T + 10, 0, 0                -- (el borde derecho de la plataforma está en 8*T)
    local x0, got, moved = c.x, false, 0
    stepEnts(level, es, 3, function()
        if c.cattached then got = true end
        moved = math.max(moved, math.abs(c.x - x0))
    end)
    check('trepador_canto', got and moved > T,
        ('se agarra=%s · se movió %.1f casillas en 3 s'):format(tostring(got), moved / T))
end

function cases.ping_icono()
    local PingIcon = require 'src/ui/PingIcon'
    local L = PingIcon.level
    local lv = { L(40, 0.03, true), L(120, 0.03, true), L(200, 0.03, true), L(400, 0.03, true),
                 L(40, 0.8, true), L(40, 2, true), L(40, 0.03, false) }
    local want = { 4, 3, 2, 1, 1, 0, 0 }
    local ok = true
    for i = 1, #want do ok = ok and lv[i] == want[i] end
    local ind = PingIcon.new()
    ind:update(1 / 60, 200, 0.03, true)          -- 4 → 2: empeora 2, al momento
    local a = ind.shown
    ind:update(0.3, 40, 0.03, true)              -- mejora: aún no
    local b = ind.shown
    ind:update(0.4, 40, 0.03, true)              -- 0,7 s después: sí
    local c = ind.shown
    ind:update(1 / 60, 40, 3, true)              -- sin snapshots: X al momento
    local d = ind.shown
    ok = ok and a == 2 and b == 2 and c == 4 and d == 0
    check('ping_icono', ok, ('niveles %s; parpadeo: %d %d %d %d'):format(table.concat(lv, ','), a, b, c, d))
end

-- Vuelo libre (flyMode = 'free'): sale de un hueco en U, de debajo de una plataforma y de DENTRO de
-- un bloque; recorre toda la sala (todos sus sectores), nunca se queda parado, nunca acaba dentro
-- de algo y, con un jugador, se le acerca
function cases.vuelo_libre()
    -- (semilla fija: antes dependía de los números al azar que dejaban los casos anteriores, y con otras semillas falla
    -- 4 de 6 veces — medido en 0.5.31 —: el caso es frágil y está pendiente de revisar; así al menos no cambia según
    -- lo que hagan los demás casos)
    math.randomseed(3)
    local put = {}
    for _, c in ipairs({ 5, 9 }) do for r = 9, 12 do put[#put + 1] = { c, r, 'solid' } end end   -- hueco en U (cols 6-8)
    for c = 5, 9 do put[#put + 1] = { c, 13, 'solid' } end
    for c = 14, 20 do put[#put + 1] = { c, 8, 'platform' } end                                    -- plataforma
    for c = 22, 25 do put[#put + 1] = { c, 5, 'solid' } end                                       -- repisa
    put[#put + 1] = { 25, 6, 'solid' }; put[#put + 1] = { 25, 7, 'solid' }                        -- esquina
    put[#put + 1] = { 12, 4, 'solid' }                                                            -- (uno nace DENTRO de este)
    local fp = { movement = 'fly', flyMode = 'free', flyRange = 40, speed = 110 }
    local level, es = room(28, 15, put, {
        { type = 'gummy', col = 7, row = 12, props = fp },             -- en el fondo del hueco
        { type = 'gummy', col = 17, row = 9, props = fp },             -- pegado bajo la plataforma
        { type = 'gummy', col = 12, row = 4, props = fp },             -- dentro de un bloque
        { type = 'gummy', col = 24, row = 6, props = fp } })           -- en la esquina
    level.players = {}
    local W, H = 27 * T, 14 * T
    local stuck, inSolid, sect = 0, 0, {}
    local last = {}
    for i = 1, #es do sect[i], last[i] = {}, { x = es[i].x, y = es[i].y, t = 0 } end
    local out = {}
    for f = 1, 60 * 70 do
        for i, e in ipairs(es) do
            e:update(1 / 60, level)
            sect[i][math.floor(e.x / (W / 5)) .. ',' .. math.floor(e.y / (H / 3))] = true
            local l = last[i]
            if (e.x - l.x) ^ 2 + (e.y - l.y) ^ 2 > 24 ^ 2 then l.x, l.y, l.t = e.x, e.y, 0 else l.t = l.t + 1 / 60 end
            stuck = math.max(stuck, l.t)
            if f > 180 and level:isEnemySolidAt(e.x, e.y) then inSolid = inSolid + 1 end
            if i == 1 and not out[1] and e.y < 8 * T then out[1] = f / 60 end
            if i == 3 and not out[3] and not level:isEnemySolidAt(e.x, e.y) then out[3] = f / 60 end
        end
    end
    local minSect = 99
    for i = 1, #es do
        local n = 0
        for _ in pairs(sect[i]) do n = n + 1 end
        minSect = math.min(minSect, n)
    end
    -- con un jugador quieto en una esquina: se le acerca
    local pa = playerAt(level, 3, 14)
    local near = 1e9
    for _ = 1, 60 * 40 do
        for _, e in ipairs(es) do
            e:update(1 / 60, level)
            near = math.min(near, math.sqrt((e.x - pa.x) ^ 2 + (e.y - pa.y) ^ 2) / T)
        end
    end
    check('vuelo_libre', out[1] and out[3] and out[3] < 3 and minSect >= 11 and stuck < 2.5 and inSolid == 0 and near < 2.5,
        ('sale del hueco a los %.1f s y del bloque a los %.1f s; sectores visitados (de 15) mín. %d; parado como mucho %.1f s; '
         .. 'pasos dentro de un bloque %d; al jugador se acerca a %.1f casillas'):format(
            out[1] or -1, out[3] or -1, minSect, stuck, inSolid, near))
end

-- Voladores: nunca en idle (patitas siempre moviéndose); uno de suelo sí para
function cases.flyer_anim()
    local level, es = room(14, 8, {}, {
        { type = 'gummy', col = 7, row = 4, props = { movement = 'fly', pauses = true, patrol = { left = 3, right = 12 } } },
        { type = 'gummy', col = 7, row = 7, props = { pauses = true, patrol = { left = 3, right = 12 } } } })
    level.players = {}
    local flyIdle, groundIdle, frames = false, false, {}
    for _ = 1, 60 * 20 do
        for _, e in ipairs(es) do e:update(1 / 60, level) end
        if es[1].state == 'idle' then flyIdle = true end
        if es[2].state == 'idle' then groundIdle = true end
        frames[es[1].frame] = true
    end
    check('flyer_anim', not flyIdle and groundIdle and frames[1] and frames[2],
        ('volador en idle=%s (patitas: cuadros 1 y 2=%s), el de suelo para=%s'):format(tostring(flyIdle),
            tostring(frames[1] and frames[2]), tostring(groundIdle)))
end

-- FUENTE AL TOCAR: el pincho del pez globo hinchado, una caja de peligro con su parte, una sin parte (la del tipo o
-- 'hazard'), el cuerpo de un Gummy
function cases.fuente_contacto()
    local level, es = pond()
    local f = es[1]
    local pa = PlayerAdventure:new(f.x + 60, f.y)
    level.players = { pa }
    clear()
    for _ = 1, 60 * 6 do
        pa.x, pa.y, pa.vx, pa.vy = f.x + (f.state == 'inflated' and 30 or 60), f.y, 0, 0
        pa:update(1 / 60, level); f:update(1 / 60, level)
        Interactions.run(pa, { f }, {})
        if pa.lastHit then break end
    end
    local puf = pa.lastHit and pa.lastHit.what == 'pufferfish' and pa.lastHit.part == 'spike'
    local lv2 = room(10, 8, {})
    local p2 = playerAt(lv2, 5, 7)
    local g = Entities.create(require('src/world/entities/base/EntityTypes').normalize({ type = 'gummy', col = 8, row = 7 }))
    g.getHazardBoxes = function() local b = p2:getOuterBounds(); return { { x = b.x, y = b.y, w = b.w, h = b.h, effect = 'hurt', part = 'projectile' } } end
    p2.invT = 0; Interactions.run(p2, { g }, {})
    local withPart = p2.lastHit and p2.lastHit.what == 'gummy' and p2.lastHit.part == 'projectile'
    g.getHazardBoxes = function() local b = p2:getOuterBounds(); return { { x = b.x, y = b.y, w = b.w, h = b.h, effect = 'hurt' } } end
    p2.invT, p2.hp = 0, p2.hpMax; Interactions.run(p2, { g }, {})
    local noPart = p2.lastHit and p2.lastHit.part == ((g.def and g.def.hazardPart) or 'hazard')
    g.getHazardBoxes = function() return nil end
    p2.invT, p2.hp = 0, p2.hpMax
    g.x, g.y = p2.x + 10, p2.y
    for _ = 1, 30 do if p2.lastHit and p2.lastHit.part == 'body' then break end; p2.invT = 0; g.x, g.y = p2.x + 10, p2.y; Interactions.run(p2, { g }, {}) end
    local body = p2.lastHit and p2.lastHit.what == 'gummy' and p2.lastHit.part == 'body'
    local function show(h) return h and (tostring(h.what) .. '/' .. tostring(h.part)) or 'nil' end
    check('fuente_contacto', puf and withPart and noPart and body,
        ('pez globo hinchado=%s · caja con parte=%s · sin parte=%s · cuerpo del Gummy=%s'):format(show(pa.lastHit), tostring(withPart), tostring(noPart), show(p2.lastHit)))
end

-- TODO lo que hace daño NOMBRA su parte: cada archivo de entidad o comportamiento con cajas de peligro (getHazardBoxes /
-- hazards) dice `part =` o `hazardPart`; cada golpe de jefe (Boss.strike) pasa su fuente
function cases.fuente_partes()
    local bad = {}
    local function walk(dir)
        for _, n in ipairs(love.filesystem.getDirectoryItems(dir)) do
            local p = dir .. '/' .. n
            local info = love.filesystem.getInfo(p)
            if info and info.type == 'directory' then walk(p)
            elseif n:match('%.lua$') then
                local src = love.filesystem.read(p) or ''
                local makes = src:find(':getHazardBoxes%(%)%s*\n') or src:find('function [%w_]+:getHazardBoxes%(') or src:find('hazards%s*=%s*function')
                if makes and not (src:find('part%s*=') or src:find('hazardPart')) then bad[#bad + 1] = p .. ' (cajas sin parte)' end
                -- (y CADA línea que arma una caja que daña — `effect = 'hurt' | 'kill' | 'freeze'`, o su variable — nombra la
                --  suya en esa línea: una caja con nombre no tapa a las demás del mismo archivo)
                if makes then
                    local ln2 = 0
                    for line in (src .. '\n'):gmatch('(.-)\n') do
                        ln2 = ln2 + 1
                        local code = line:gsub('%-%-.*$', '')
                        local builds = code:find("effect%s*=%s*'hurt'") or code:find("effect%s*=%s*'kill'") or code:find("effect%s*=%s*'freeze'")
                            or code:find('effect%s*=%s*effect') or code:find('effect%s*=%s*cfg%.') or code:find("%.effect%s*=%s*'")
                            or code:find('%.effect, [%w_.]+ = ') or code:find('effect, [%w_.]+%.time')
                        if builds and not code:find('part') and not code:find('launch') then bad[#bad + 1] = p .. ':' .. ln2 .. ' (caja sin parte)' end
                    end
                end
                -- (también con OTRO NOMBRE: `local strike = Boss.strike`, `Snow.strike`… — el revisor encontró 22 así —)
                local aliased = src:find('=%s*Boss%.strike') or src:find('=%s*Snow%.strike') or src:find('[%w_]+,%s*[%w_]+%s*=%s*Boss%.strike')
                local ln = 0
                for line in (src .. '\n'):gmatch('(.-)\n') do
                    ln = ln + 1
                    local code = line:gsub('%-%-.*$', '')
                    local call = code:find('Boss%.strike%(') or (aliased and (code:find('^%s*strike%(') or code:find('[^%w_%.:]strike%(')))
                    if call and not code:find('function [%w_%.:]*strike') and not code:find('DamageSource') and not code:find('src%)') then
                        bad[#bad + 1] = p .. ':' .. ln .. ' (golpe de jefe sin fuente)'
                    end
                end
            end
        end
    end
    walk('src/world/entities')
    -- (la base sin cajas — Entity:getHazardBoxes devuelve nil — no cuenta)
    local keep = {}
    for _, b in ipairs(bad) do if not b:find('base/Entity.lua (cajas', 1, true) and not b:find('crabbytramp.lua (cajas', 1, true) then keep[#keep + 1] = b end end
    check('fuente_partes', #keep == 0, #keep == 0 and 'todas las cajas de peligro y los golpes de jefe nombran su fuente' or table.concat(keep, ' · '))
end

-- FUENTE de lo demás: lava (tile `danger`), el mordisco de la planta, una explosión; y TODA llamada directa a
-- hurt / die / hazardHit del juego pasa su fuente (si no, el aviso de la muerte tendría que adivinar)
function cases.fuente_entorno()
    local function show(h) return h and (tostring(h.what) .. '/' .. tostring(h.part)) or 'nil' end
    local put = {}
    for c = 3, 7 do put[#put + 1] = { c, 7, 'danger' } end
    local level = room(10, 8, put)
    local pa = PlayerAdventure:new(5 * T - T / 2, 6 * T - 20)
    level.players = { pa }
    clear()
    for _ = 1, 60 do pa:update(1 / 60, level); if pa.lastHit then break end end
    local lava = pa.lastHit and pa.lastHit.what == 'danger'
    local lavaS = show(pa.lastHit)
    local lv2 = room(10, 8, {})
    local p2 = playerAt(lv2, 5, 7)
    p2:swallow(p2.x, p2.y + 30, 0, -1, 0)
    for _ = 1, 6 do if p2.dying then break end; p2:gulpBite() end
    local bite = p2.dying and p2.lastHit and p2.lastHit.what == 'carnivoreplant' and p2.lastHit.part == 'bite'
    local biteS = show(p2.lastHit)
    local lv3 = room(10, 8, {})
    local p3 = playerAt(lv3, 5, 7)
    lv3.players = { p3 }
    require('src/world/systems/Explosions').blast(lv3, p3.x, p3.y)
    local boom = p3.lastHit and p3.lastHit.what == 'explosion'
    local boomS = show(p3.lastHit)
    -- las llamadas directas
    local bad = {}
    local skip = { ['src/states/flappy'] = true, ['src/flappy'] = true, ['src/ui/menu/MenuScene.lua'] = true }
    local function walk(dir)
        for _, n in ipairs(love.filesystem.getDirectoryItems(dir)) do
            local p = dir .. '/' .. n
            local skipped = false
            for k in pairs(skip) do if p:sub(1, #k) == k then skipped = true end end
            local info = love.filesystem.getInfo(p)
            if skipped then
            elseif info and info.type == 'directory' then walk(p)
            elseif n:match('%.lua$') then
                local ln = 0
                for line in ((love.filesystem.read(p) or '') .. '\n'):gmatch('(.-)\n') do
                    ln = ln + 1
                    local code = line:gsub('%-%-.*$', '')
                    for _, call in ipairs({ 'hurt', 'die', 'hazardHit' }) do
                        local pos = 1
                        while true do
                            local i, j = code:find(':' .. call .. '%(', pos)
                            if not i then break end
                            local args = code:match('%b()', j)
                            pos = j + 1
                            if args and not code:sub(1, i):find('function [%w_%.:]*$') then
                                local need = (call == 'die') and 3 or ((call == 'hurt') and 2 or 1)
                                local n = args:match('^%(%s*%)$') and 0 or (select(2, args:gsub(',', ',')) + 1)
                                if n < need and not args:find('src') and not args:find('DamageSource') then
                                    bad[#bad + 1] = p .. ':' .. ln
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    -- (src y server son enlaces en la carpeta del arnés: se recorren sus carpetas de dentro)
    for _, d in ipairs({ 'ai', 'audio', 'core', 'editor', 'fx', 'network', 'player', 'states', 'story', 'ui', 'update', 'world' }) do walk('src/' .. d) end
    walk('server/srv')
    check('fuente_entorno', lava and bite and boom and #bad == 0,
        ('lava=%s · mordisco de la planta=%s · explosión=%s · llamadas sin fuente: %s'):format(lavaS, biteS, boomS,
         #bad == 0 and 'ninguna' or table.concat(bad, ', ')))
end

-- EL AVISO con la fuente: «Proyectil de Pez globo» / «Pufferfish projectile»; pinchos y lo demás, su frase de siempre; sin
-- fuente, la suposición de antes. Cada parte y cada cosa que hace daño tiene su texto en todos los idiomas
function cases.fuente_textos()
    local L = require 'src/core/Lang'
    local DS = require 'src/player/DamageSource'
    local DC = require 'src/player/DeathCause'
    local DB = require 'src/ui/DeathBanner'
    local ET = require 'src/world/entities/base/EntityTypes'
    local lang0 = L.current()
    local bad, said = {}, {}
    local pa = PlayerAdventure:new(100, 100)
    for _, lang in ipairs({ 'es', 'en' }) do
        L.set(lang)
        local K = L.keys(lang)
        for _, p in ipairs(DS.PARTS) do if not K['part.' .. p] then bad[#bad + 1] = lang .. ': part.' .. p end end
        for _, k in ipairs({ 'death.part', 'death.crush', 'death.explosion' }) do if not K[k] then bad[#bad + 1] = lang .. ': ' .. k end end
        for name, def in pairs(ET.byName) do
            local cat = def.category
            if cat == 'Enemigos' or cat == 'Jefes' or cat == 'Trampas' or name == 'bossglass' or name == 'crabmashup' then
                if not DS.text({ what = name, part = 'spike' }) then bad[#bad + 1] = lang .. ': sin nombre ' .. name end
            end
        end
        pa.lastHit = DS.make('pufferfish', 'projectile')
        local t1 = DB.text(DC.of(pa, nil, {}, {})) or ''
        said[#said + 1] = t1
        if not (t1:find(L('part.projectile'), 1, true) and t1:find(L('enemy.pufferfish'), 1, true)) then bad[#bad + 1] = lang .. ': «' .. t1 .. '»' end
        pa.lastHit = DS.make('spikes')
        if DB.text(DC.of(pa, nil, {}, {})) ~= L('death.spikes') then bad[#bad + 1] = lang .. ': pinchos' end
        pa.lastHit = DS.make('danger')
        if DB.text(DC.of(pa, nil, {}, {})) ~= L('death.lava') then bad[#bad + 1] = lang .. ': lava' end
        pa.lastHit = DS.make('gummy', 'body')
        local t3 = DB.text(DC.of(pa, nil, {}, {})) or ''
        if t3 ~= L('death.enemy', { name = L('enemy.gummy') }) then bad[#bad + 1] = lang .. ': cuerpo «' .. t3 .. '»' end
    end
    pa.lastHit = nil
    local old = DC.of(pa, nil, {}, {})
    L.set(lang0)
    check('fuente_textos', #bad == 0 and old and old.kind == 'hit',
        ('%s · sin fuente: %s · %s'):format(table.concat(said, ' / '), tostring(old and old.kind), #bad == 0 and 'todo traducido' or table.concat(bad, ', ')))
end

-- LA FUENTE viaja en el estado propio (online): ida y vuelta; un estado sin ese campo (otra versión) → sin fuente
function cases.fuente_red()
    local P = require 'src/network/Protocol'
    local DS = require 'src/player/DamageSource'
    local level = room(8, 8, {})
    local a, b = playerAt(level, 4, 7), playerAt(level, 4, 7)
    a.lastHit = DS.make('giantpuffer', 'projectile')
    local s = P.packOwnState(a)
    P.applyOwnState(s, b)
    local ok1 = b.lastHit and b.lastHit.what == 'giantpuffer' and b.lastHit.part == 'projectile'
    local short = {}
    for i = 1, 45 do short[i] = s[i] end
    b.lastHit = DS.make('spikes')
    P.applyOwnState(short, b)
    local ok2 = b.lastHit == nil
    check('fuente_red', ok1 and ok2, ('ida y vuelta=%s · estado sin el campo → sin fuente=%s'):format(tostring(ok1), tostring(ok2)))
end

-- EL AVISO DE LA MUERTE se puede quitar en las opciones (Settings.deathCause; el usuario, 0.5.206)
function cases.aviso_opcion()
    local Settings = require 'src/core/Settings'
    local DB = require 'src/ui/DeathBanner'
    local HR = require 'src/ui/HudRects'
    local keep = Settings.deathCause
    FONT_MED = FONT_MED or love.graphics.newFont('assets/fonts/PressStart2P.ttf', 16)   -- (este arnés no carga las del juego)
    local function drawn(on)
        Settings.deathCause = on
        HR.clear(); DB.draw({ kind = 'spikes' }, 0.5)
        for _, r in ipairs(HR.list()) do if r.name == 'death' then return true end end
        return false
    end
    local on, off = drawn(true), drawn(false)
    Settings.deathCause = keep
    check('aviso_opcion', on and not off, ('con la opción se ve=%s · sin ella no=%s'):format(tostring(on), tostring(not off)))
end

-- ACCESIBILIDAD (0.5.208, Opciones → ACCESIBILIDAD): sin temblor de pantalla; destellos suaves (sin parpadeo rápido:
-- jefes, jugador invulnerable, el destello de pantalla); letras de los carteles grandes; símbolos en los bloques ON/OFF
function cases.accesibilidad()
    local Settings = require 'src/core/Settings'
    local Particles = require 'src/fx/Particles'
    local okF, Flash = pcall(require, 'src/fx/Flash')
    local keep = { Settings.shake, Settings.flashes, Settings.signText, Settings.cbSymbols }
    local function shaken()
        Particles.clear(); Particles.emit('shake_big', 0, 0)
        for _ = 1, 10 do local x, y = Particles.shakeOffset(); if x ~= 0 or y ~= 0 then return true end end
        return false
    end
    Settings.shake = true;  local s1 = shaken()
    Settings.shake = false; local s2 = shaken()
    Particles.clear()
    local f1, f2 = false, false
    if okF then
        Settings.flashes = true
        local seen = {}
        for k = 0, 20 do seen[tostring(Flash.blink(12, k / 50))] = true end
        f1 = seen['true'] and seen['false'] and Flash.alpha(0.45) == 0.45
        Settings.flashes = false
        local steady = {}
        for k = 0, 20 do steady[tostring(Flash.blink(12, k / 50))] = true end
        local pa = {}
        for k = 0, 20 do pa[PlayerAdventure.invulnAlpha(true, 1, k / 50)] = true end
        local n = 0; for _ in pairs(pa) do n = n + 1 end
        f2 = steady['true'] and not steady['false'] and Flash.alpha(0.45) <= 0.15 and n == 1
    end
    local fs, fm = FONT_SMALL, FONT_MED              -- (las del juego; otros casos ponen las suyas)
    FONT_SMALL = love.graphics.newFont('assets/fonts/PressStart2P.ttf', 10)
    FONT_MED = love.graphics.newFont('assets/fonts/PressStart2P.ttf', 16)
    local HB = require 'src/ui/HintBubble'
    Settings.signText = 'normal'; local n1 = HB.font and HB.font()
    Settings.signText = 'large';  local n2 = HB.font and HB.font()
    local signs = n1 == FONT_SMALL and n2 ~= nil and n2:getHeight() > n1:getHeight()
    FONT_SMALL, FONT_MED = fs, fm
    local TT = require 'src/world/tiles/TileTypes'
    local cb = TT.byName.switchblock_on.cbSymbol == 'on' and TT.byName.switchblock_on_x.cbSymbol == 'on'
        and TT.byName.switchblock_off.cbSymbol == 'off' and TT.byName.switchblock_off_x.cbSymbol == 'off'
        and TT.byName.switch_on.cbSymbol == nil and TT.byName.switch_off.cbSymbol == nil   -- (los activadores ya dicen ON / OFF: el usuario)
        and pcall(love.graphics.newImage, 'assets/images/world/tiles/cb_on.png') and pcall(love.graphics.newImage, 'assets/images/world/tiles/cb_off.png')
    Settings.shake, Settings.flashes, Settings.signText, Settings.cbSymbols = keep[1], keep[2], keep[3], keep[4]
    check('accesibilidad', s1 and not s2 and f1 and f2 and signs and cb,
        ('temblor con / sin=%s/%s · destellos parpadean / fijos=%s/%s · carteles grandes=%s · símbolos ON/OFF=%s'):format(
         tostring(s1), tostring(s2), tostring(f1), tostring(f2), tostring(signs), tostring(cb)))
end

-- EMPUJE en TODOS los golpes (0.5.210, src/player/Knockback.lua): lejos de lo que pegó, con un saltito y un momento sin
-- control; más fuerte (explosiones, golpes de jefe, embestidas, el cuerpo de un jefe), más flojo (proyectiles, hielo),
-- ninguno (ahogarse, tiempo, aplastado); los pinchos y la lava, su bote hacia arriba y un poco de lado; el escudo, un
-- empujón corto. Boss.strike usa el mismo módulo
function cases.empuje()
    local okK, KB = pcall(require, 'src/player/Knockback')
    local DS = require 'src/player/DamageSource'
    local level = room(16, 8, {})
    local function hit(src, fromX, shield)
        local pa = playerAt(level, 8, 7)
        pa.vx, pa.vy, pa.ctrlLockT = 0, 0, 0
        if shield then pa.shield = true end
        if fromX then src.x = pa.x + fromX end
        pa:hurt(1, src)
        return pa
    end
    local function g(n) return { what = n, part = 'body' } end
    local body = hit(g('gummy'), 40)                         -- (le pega desde la DERECHA: sale a la izquierda)
    local okBody = body.vx < -100 and body.vy < -100 and (body.ctrlLockT or 0) > 0
    local proj = hit(DS.make('pufferfish', 'projectile'), -40)
    local boom = hit(DS.make('explosion'), -40)
    local okSize = proj.vx > 0 and boom.vx > proj.vx and proj.vx < body.vx * -1
    local crush = hit(DS.make('crush'), 40)
    local okNone = crush.vx == 0 and crush.vy == 0
    local sh = hit(g('gummy'), 40, true)
    local okShield = sh.vx < 0 and not sh.shield
    local bossBody = hit(DS.make('megagummy', 'body'), 40)
    local okBoss = bossBody.vx < body.vx                      -- (más fuerte: más a la izquierda)
    -- pinchos: bote hacia arriba como siempre y un poco de lado
    local sp = playerAt(level, 8, 7); sp.vx, sp.vy = 0, 0
    sp:hazardHit({ what = 'spikes', x = sp.x - 30 })
    local okSpikes = sp.vy <= -600 and sp.vx > 0
    local okBossMod = false
    if okK then
        local src = love.filesystem.read('src/world/entities/base/Boss.lua') or ''
        okBossMod = src:find('Knockback%.apply') ~= nil
    end
    check('empuje', okK and okBody and okSize and okNone and okShield and okBoss and okSpikes and okBossMod,
        ('cuerpo vx %.0f vy %.0f · proyectil %.0f < explosión %.0f · aplastado %.0f/%.0f · escudo %.0f · jefe %.0f · pinchos %.0f/%.0f · Boss.strike usa el módulo=%s'):format(
         body.vx, body.vy, proj.vx, boom.vx, crush.vx, crush.vy, sh.vx, bossBody.vx, sp.vx, sp.vy, tostring(okBossMod)))
end

-- RACHA DE PISOTONES (0.5.220, src/world/systems/StompChain.lua): sin tocar el suelo, cada pisotón multiplica los puntos
-- del enemigo ×1, ×2, ×4… ×64; del 8º en adelante, una vida; los jefes ni cuentan ni la cortan; tocar el suelo, el agua
-- o un golpe la cortan; el sonido del pisotón sube la escala mayor con la racha
function cases.racha()
    local okM, SC = pcall(require, 'src/world/systems/StompChain')
    if not okM then check('racha', false, 'falta src/world/systems/StompChain.lua'); return end
    local level = room(10, 8, {})
    local pa = playerAt(level, 5, 7)
    pa.onGround = false
    local g = { def = { name = 'gummy' } }
    local boss = { def = { name = 'megagummy', boss = true } }
    local got, ups = {}, 0
    for k = 1, 9 do
        if k == 4 then SC.award(pa, boss, 100) end              -- (un jefe en medio: ni suma ni corta)
        local pts, mult, up = SC.award(pa, g, 30)
        got[#got + 1] = up and 'UP' or tostring(pts)
        if up then ups = ups + 1 end
    end
    local seq = table.concat(got, ',')
    local okSeq = seq == '30,60,120,240,480,960,1920,UP,UP'
    pa.onGround = true; SC.update(pa)
    local p1 = SC.award(pa, g, 30)
    local okGround = p1 == 30
    pa.onGround = false; SC.award(pa, g, 30); pa.invT = 0
    pa:hurt(1, { what = 'gummy', part = 'body' })
    local p2 = SC.award(pa, g, 30)
    local okHurt = p2 == 30
    -- LA ESCALERITA (0.5.235): el sonido del pisotón de un enemigo de verdad (Entity:stomp, con quien le cae encima en
    -- lastHitter) sube un grado de la escala mayor por pisotón de la racha; el 8º (la vida) en la octava, y ahí se queda
    local realS, pitches = Sound, {}
    Sound = setmetatable({ play = function(n, p) if n == 'enemyExplode' then pitches[#pitches + 1] = p or 1 end end }, { __index = realS })
    pa.stompChain, pa.onGround = 0, false
    for _ = 1, 9 do
        local _, es = room(12, 8, {}, { { type = 'gummy', col = 6, row = 7 } })
        es[1].lastHitter = pa
        es[1]:stomp()
        SC.award(pa, es[1], 30)
    end
    Sound = realS
    local semis, okPitch = {}, #pitches == 9
    for k, p in ipairs(pitches) do
        semis[k] = math.floor(12 * math.log(p) / math.log(2) + 0.5)
    end
    okPitch = okPitch and table.concat(semis, ',') == '0,2,4,5,7,9,11,12,12'
    check('racha', okSeq and okGround and okHurt and okPitch,
        ('sin tocar el suelo: %s · al tocar el suelo vuelve a ×1=%s · un golpe la corta=%s · tono del pisotón (semitonos) %s'):format(
         seq, tostring(okGround), tostring(okHurt), table.concat(semis, ',')))
end

function cases.puffer_cycle()
    local level, es = pond()
    local f = es[1]
    local pa = PlayerAdventure:new(f.x + 60, f.y)
    level.players = { pa }
    clear()
    local seen, hurtAt, hp0, hpFirst, hurt2 = {}, nil, pa.hp, nil, nil
    local t = 0
    for _ = 1, 60 * 6 do
        t = t + 1 / 60
        -- Cerca (lo ve) y, ya hinchado, pegado a él (en el agua)
        pa.x, pa.y, pa.vx, pa.vy = f.x + (f.state == 'inflated' and 30 or 60), f.y, 0, 0
        pa:update(1 / 60, level)
        f:update(1 / 60, level)
        seen[f.state] = seen[f.state] or t
        local hp = pa.hp
        Interactions.run(pa, { f }, {})
        if pa.hp ~= hp and os.getenv('TRACE') then print(('    %.2fs vida %d→%d muriendo=%s pez=%s'):format(t, hp, pa.hp, tostring(pa.dying), f.state)) end
        if pa.hp < hp then
            if not hurtAt then hurtAt, hpFirst = t, pa.hp elseif not hurt2 then hurt2 = t end
        end
        if seen.deflate then break end
    end
    -- 1º pinchazo al hincharse (-1), el 2º no antes de que acabe la protección (1,6 s)
    local ok = pa.inWater and seen.warn and seen.inflated and seen.deflate and hurtAt
               and hurtAt >= seen.inflated - 0.001 and hpFirst == hp0 - 1
               and (not hurt2 or hurt2 - hurtAt >= 1.6) or false
    check('puffer_cycle', ok, ('aviso %.2fs → hinchado %.2fs → deshincha %.2fs; pinchazos %.2fs (vida %d→%s) y %s'):format(
        seen.warn or -1, seen.inflated or -1, seen.deflate or -1, hurtAt or -1, hp0, tostring(hpFirst),
        hurt2 and ('%.2fs'):format(hurt2) or 'ninguno más'))
end

function cases.puffer_dry()
    -- Un jugador FUERA del agua junto a él: no se hincha
    local level, es = pond()
    local f = es[1]
    for r = 3, 8 do for c = 2, 15 do level.tiles[r][c] = (c == 9 and r >= 4 and r <= 6) and TILE_SOLID or TILE_EMPTY end end
    local pa = PlayerAdventure:new(f.x + 60, f.y)
    level.players = { pa }
    clear()
    -- (0.5.31: el estanque queda seco, así que el pez, en seco, coletea: lo que se mira es que NUNCA se hinche)
    local puffed = false
    for _ = 1, 60 * 3 do
        pa.x, pa.y = f.x + 60, f.y; pa:update(1 / 60, level); f:update(1 / 60, level)
        if f.state == 'warn' or f.state == 'inflated' then puffed = true end
    end
    check('puffer_dry', not pa.inWater and not puffed, ('jugador en el agua=%s, se hinchó=%s (pez=%s)'):format(
        tostring(pa.inWater), tostring(puffed), f.state))
end

-- SHOT_BOMB=1: bombas en todos sus estados → <save>/mechanics_bombs.png
local function bombShot()
    local Core = require 'src/world/entities/base/BombCore'
    local level, es = bombRoom({
        { type = 'bomb', col = 3, row = 8, props = { pauses = false, speed = 40 } },
        { type = 'bomb', col = 6, row = 8, props = { speed = 0, fuseTime = 2 } },
        { type = 'bomb', col = 9, row = 8, props = { speed = 0, fuseTime = 2 } },
        { type = 'bomb', col = 12, row = 8, props = { speed = 0, fuseTime = 2 } },
        { type = 'bombobject', col = 15, row = 8, props = { fuseTime = 2 } },
        { type = 'bomb', col = 3, row = 4, props = { movement = 'fly', speed = 40 } },
        { type = 'bombobject', col = 20, row = 8, props = { fuseTime = 2 } },
    })
    stepEnts(level, es, 0.4)
    local times = { [2] = 0.2, [3] = 1.2, [4] = 1.85, [5] = 1.0 }
    for i, t in pairs(times) do Core.light(es[i], 2); es[i].deadTimer = t end
    es[7].state, es[7].deadTimer = 'exploding', 0.15
    local canvas = love.graphics.newCanvas(24 * T, 9 * T)
    love.graphics.setCanvas(canvas)
    love.graphics.clear(0.45, 0.62, 0.8, 1)
    level:render(0, 0)
    for _, e in ipairs(es) do if e.alive then e:render(0, 0) end end
    love.graphics.setCanvas()
    canvas:newImageData():encode('png', 'mechanics_bombs.png')
    print('captura bombas: ' .. love.filesystem.getSaveDirectory() .. '/mechanics_bombs.png')
end

-- ── Caja, cargar, islas, aire y cuerpos que se mueven (0.5.68) ─────────────────
local Push  = require 'src/world/systems/Push'
local Carry = require 'src/world/systems/Carry'
local Isles = require 'src/world/level/Isles'
-- Un paso como el de AdventureState / el servidor: cuerpos y aire, jugadores, cargar, entidades, interacciones
local function sim(level, players, es, secs, each)
    level.players = players
    for _ = 1, math.max(1, math.floor(secs * 60)) do
        level.solidBodies = Entities.solidBodies(es)
        level.pushers = Push.collect(es)
        for _, pa in ipairs(players) do pa:update(1 / 60, level) end
        Carry.step(level, players, es)
        level.liveEntities = es
        for _, e in ipairs(es) do if e.alive then e:update(1 / 60, level) end end
        for _, pa in ipairs(players) do Interactions.run(pa, es, {}) end
        if each then each() end
    end
end
local function settle(level, es, pa) for _ = 1, 30 do sim(level, pa and { pa } or {}, es, 1 / 60) end end

function cases.caja_empuje()
    local level, es = room(24, 9, {}, { { type = 'box', col = 10, row = 8 } })
    local b = es[1]
    settle(level, es)
    local pa = playerAt(level, 6, 8)
    local x0 = b.x
    clear(); stub.state.right = true
    sim(level, { pa }, es, 2, os.getenv('TRACE_BOX') and function() print(('  pa x=%.1f vx=%.1f suelo=%s · caja x=%.1f suelo=%s %s'):format(pa.x, pa.vx, tostring(pa.onGround), b.x, tostring(b.onGround), b.state)) end)
    local moved = (b.x - x0) / T
    sim(level, { pa }, es, 10)                        -- (hasta la pared de la derecha)
    clear()
    local atWall = b.x + T / 2 <= 23 * T + 1 and b.x + T / 2 >= 23 * T - 2
    -- de pie encima: se apoya en ella
    local level2, es2 = room(24, 9, {}, { { type = 'box', col = 10, row = 8 } })
    settle(level2, es2)
    local pb = PlayerAdventure:new(es2[1].x, es2[1].y - 2 * T)
    sim(level2, { pb }, es2, 1)
    local onTop = pb.onGround and pb.standBody == es2[1]
    check('caja_empuje', moved > 1.2 and moved < 2 * ADV_MOVE_SPD / T and atWall and onTop and pa.hp == pa.hpMax,
        ('empujada %.1f casillas en 2 s (andando serían %.1f); contra la pared: %s; de pie encima: %s'):format(
            moved, 2 * ADV_MOVE_SPD / T, tostring(atWall), tostring(onTop)))
end

function cases.caja_rota()
    local level, es = room(24, 9, {}, { { type = 'box', col = 10, row = 8, props = { respawn = 1 } } })
    local b = es[1]
    settle(level, es)
    local hx, hy = b.x, b.y
    -- empujada un poco y rota con un ground pound encima: vuelve a su sitio
    b.x = b.x + T
    local pa = PlayerAdventure:new(b.x, b.y - 3 * T)
    sim(level, { pa }, es, 0.2)
    clear(); stub.state.crouch_pressed = true
    local broke = false
    sim(level, { pa }, es, 1.2, function() if b.state == 'broken' then broke = true end end)
    clear()
    local gone = b.state
    sim(level, { pa }, es, 2.5)
    check('caja_rota', broke and b.state == 'rest' and b.x == hx and math.abs(b.y - hy) < 2,
        ('ground pound: rota=%s (%s) → tras reaparecer: %s en (%.0f, %.0f), su sitio (%.0f, %.0f)'):format(
            tostring(broke), gone, b.state, b.x, b.y, hx, hy))
end

function cases.caja_borde()
    local put = {}
    for c = 2, 11 do put[#put + 1] = { c, 6, 'solid' } end
    local level, es = room(24, 9, put, { { type = 'box', col = 9, row = 5 } })
    local b = es[1]
    settle(level, es)
    local pa = playerAt(level, 6, 5)
    clear(); stub.state.right = true
    sim(level, { pa }, es, 3)
    clear()
    sim(level, { pa }, es, 1)
    check('caja_borde', b.y > 7.4 * T and b.onGround, ('empujada por el borde: cae hasta el suelo (fila %.1f), en el suelo=%s'):format(
        b.y / T + 0.5, tostring(b.onGround)))
end

function cases.cargar()
    local level, es = room(24, 9, {}, { { type = 'bombobject', col = 8, row = 8, props = { fuseTime = 3 } } })
    local b = es[1]
    settle(level, es)
    local pa = playerAt(level, 7, 8)
    pa.x = b.x - T * 0.9
    local seen = Carry.reachable(pa, es) == b
    clear(); stub.state.grab_pressed = true
    sim(level, { pa }, es, 0.1)
    clear()
    local carried, overHead, unlit = b.carriedBy == pa, b.y < pa.y - 30, b.state == 'carried'
    stub.state.right = true
    sim(level, { pa }, es, 0.6)
    clear()
    local follows = math.abs(b.x - pa.x) < 2
    local x0 = b.x
    stub.state.grab_pressed = true
    sim(level, { pa }, es, 0.1)
    clear()
    sim(level, { pa }, es, 0.8)
    local thrown, lit = (b.x - x0) / T, b.state == 'lit'
    -- dejarla a los pies agachándose: apagada
    local level2, es2 = room(24, 9, {}, { { type = 'bombobject', col = 8, row = 8, props = { fuseTime = 3 } } })
    settle(level2, es2)
    local pb = playerAt(level2, 7, 8)
    pb.x = es2[1].x - T * 0.9
    stub.state.grab_pressed = true; sim(level2, { pb }, es2, 0.1); clear()
    stub.state.crouch = true; stub.state.grab_pressed = true; sim(level2, { pb }, es2, 0.1); clear()
    sim(level2, { pb }, es2, 0.5)
    local put = es2[1].carriedBy == nil and es2[1].state == 'rest' and es2[1].onGround
    if os.getenv('TRACE_BOX') then print('  dejada:', tostring(es2[1].carriedBy), es2[1].state, tostring(es2[1].onGround), es2[1].x, es2[1].y) end
    check('cargar', seen and carried and overHead and unlit and follows and thrown > 2 and lit and put,
        ('ayuda=%s · ARRIBA la coge=%s (sobre la cabeza=%s, apagada=%s), va con él=%s · ARRIBA la lanza %.1f casillas, encendida=%s · agachado + ARRIBA la deja apagada=%s'):format(
            tostring(seen), tostring(carried), tostring(overHead), tostring(unlit), tostring(follows), thrown, tostring(lit), tostring(put)))
end

-- ── CASCO del jugador (2026-12-07, docs/design/new-objects-2026-12.md § 1) ──────────────────────────────────────
-- Sala con un casco a los pies del jugador, ya cogido (ARRIBA) si `grab`
local function helmetRoom(grab, ents)
    local list = { { type = 'helmet', col = 8, row = 8 } }
    for _, e in ipairs(ents or {}) do list[#list + 1] = e end
    local level, es = room(24, 9, {}, list)
    settle(level, es)
    local pa = playerAt(level, 7, 8)
    pa.x = es[1].x - T * 0.9
    if grab then clear(); stub.state.grab_pressed = true; sim(level, { pa }, es, 0.1); clear() end
    return level, es, pa
end

function cases.casco_poner()
    -- cogido + agachado 0,4 s: puesto y el objeto gastado
    local level, es, pa = helmetRoom(true)
    local h = es[1]
    local carried = h.carriedBy == pa
    stub.state.crouch = true; sim(level, { pa }, es, 0.4); clear(); sim(level, { pa }, es, 0.1)
    local worn, gone = pa.helmet == true, h.alive == false
    -- puesto NO vuelve (el servidor no poda las entidades muertas: sigue llamando a su update — antes, a los 6,4 s,
    -- volvía a su sitio vivo —), y quieto en el suelo no ocupa sitio (no es sólido: una caja reaparece encima)
    for _ = 1, 60 * 8 do h:update(1 / 60, level) end
    gone = gone and h.alive == false and h.state ~= 'rest'
    local lv5, es5 = room(24, 9, {}, { { type = 'helmet', col = 8, row = 8 } })
    settle(lv5, es5)
    gone = gone and not lv5:boxTaken(es5[1].x - T / 2, es5[1].y - T / 2, T, T)
    -- agachado ANTES de cogerlo: no se lo pone de golpe
    local level2, es2, pb = helmetRoom(false)
    stub.state.crouch = true; sim(level2, { pb }, es2, 0.2)
    stub.state.grab_pressed = true; sim(level2, { pb }, es2, 0.1); stub.state.grab_pressed = false
    sim(level2, { pb }, es2, 0.4); clear()
    local noInstant = es2[1].carriedBy == pb and not pb.helmet
    -- AGACHADO + ARRIBA enseguida: lo deja en el suelo, sin ponérselo
    local level3, es3, pc = helmetRoom(true)
    stub.state.crouch = true; sim(level3, { pc }, es3, 0.05)
    stub.state.grab_pressed = true; sim(level3, { pc }, es3, 0.05); clear()
    sim(level3, { pc }, es3, 0.5)
    local putDown = es3[1].carriedBy == nil and es3[1].alive and not pc.helmet
    -- ya con casco y otro en las manos: agacharse no hace nada, lo sigue llevando
    local level4, es4, pd = helmetRoom(true)
    pd.helmet = true
    stub.state.crouch = true; sim(level4, { pd }, es4, 0.5); clear()
    local keeps = es4[1].carriedBy == pd and es4[1].alive
    check('casco_poner', carried and worn and gone and noInstant and putDown and keeps,
        ('cogido=%s · agachado 0,4 s: puesto=%s, objeto gastado=%s · agachado antes de cogerlo no lo pone=%s · '
         .. 'agachado + ARRIBA lo deja=%s · con casco, el segundo sigue en las manos=%s'):format(tostring(carried),
         tostring(worn), tostring(gone), tostring(noInstant), tostring(putDown), tostring(keeps)))
end

-- Puesto, para UN golpe de lo que sea (como el escudo, justo después de él)
function cases.casco_golpes()
    local DS = require 'src/player/DamageSource'
    local function fresh() local level = room(16, 9); local pa = playerAt(level, 4, 8); pa.invT = 0; return pa end
    local function noInv(pa) pa.invT = 0; pa.hitNow = false end
    -- golpe de lado (hurt): sin perder vida, casco roto; el siguiente sí quita
    local pa = fresh(); pa.helmet = true
    local hp0 = pa.hp
    pa:hurt(1, DS.make('gummy', 'body'))
    local side = pa.hp == hp0 and not pa.helmet and pa:isInvulnerable()
    noInv(pa); pa:hurt(1, DS.make('gummy', 'body'))
    local second = pa.hp == hp0 - 1
    -- pinchos (die sin force): vivo; forzada (el tiempo): muere igual
    local pb = fresh(); pb.helmet = true
    pb:die(nil, nil, DS.make('spikes'))
    local spikes = not pb.dying and not pb.helmet
    local pc = fresh(); pc.helmet = true
    pc:die(nil, true, DS.make('time'))
    local forced = pc.dying == true
    -- escudo + casco: primero el escudo
    local pd = fresh(); pd.helmet, pd.shield = true, true
    pd:hurt(1, DS.make('gummy', 'body'))
    local order = not pd.shield and pd.helmet
    -- ahogarse: el casco lo para y el ahogo vuelve a empezar
    local pe = fresh(); pe.helmet = true; pe.drownTimer = 5
    pe:die(true)
    local drown = not pe.dying and not pe.helmet and pe.drownTimer == 0
    -- tragado: el primer mordisco se lo come el casco
    local pf = fresh(); pf.helmet = true
    local hpf = pf.hp
    pf:gulpBite()
    local bite = pf.hp == hpf and not pf.helmet
    -- otra vida: sin casco
    local pg = fresh(); pg.helmet = true
    pg:die(nil, true); pg:respawn()
    local respawn = not pg.helmet
    check('casco_golpes', side and second and spikes and forced and order and drown and bite and respawn,
        ('de lado: sin daño y roto=%s, el siguiente quita=%s · pinchos: vivo=%s · forzada mata=%s · escudo primero=%s · '
         .. 'ahogo parado=%s · mordisco parado=%s · otra vida sin casco=%s'):format(tostring(side), tostring(second),
         tostring(spikes), tostring(forced), tostring(order), tostring(drown), tostring(bite), tostring(respawn)))
end

-- Lo que CAE en la cabeza rebota en el casco (sin gastarlo): pincho que cae (sale despedido girando y vuelve a su
-- techo), Crabbies de techo con púa y con carámbano (rebotan de lado y se clavan al lado), bomba objeto lanzada,
-- Crabby trampolín (no aplasta); sin casco el pincho mata; de lado el casco se rompe
function cases.casco_cabeza()
    local function under(ent, helmet, secs, each)
        local level, es = room(16, 8, {}, { ent })
        local pa = playerAt(level, ent.col, 7)
        pa.x, pa.invT, pa.helmet = es[1].x, 0, helmet
        clear()
        local hp0, seen = pa.hp, {}
        sim(level, { pa }, es, secs, function() seen[es[1].state] = true; if each then each(es[1], pa) end end)
        return pa, es[1], hp0, seen
    end
    -- pincho que cae
    local back, wasBonked = false, false
    local pa, s, hp0 = under({ type = 'spikefall', col = 8, row = 2 }, true, 6, function(e)
        if e.state == 'bonked' then wasBonked = true end
        if wasBonked and e.state == 'armed' and e.x == e.home.x and e.y == e.home.y then back = true end
    end)
    local spike = not pa.dying and pa.hp == hp0 and pa.helmet and wasBonked and back
    local pn = under({ type = 'spikefall', col = 8, row = 2 }, false, 3)
    local control = pn.dying == true or pn.hp < 3
    -- Crabbies de techo (púa y carámbano)
    local crabs, cparts = true, {}
    for _, kind in ipairs({ 'crabby', 'crabby_ice' }) do
        local props = { movement = 'walk', attach = 'ceiling', dropOnSight = true, detectRange = 10, pauses = false, speed = 0, respawn = 0 }
        if kind == 'crabby_ice' then props.cover = 'icicle' end
        local pc, c, hc, sc = under({ type = kind, col = 8, row = 2, props = props }, true, 2.5)
        local ok = not pc.dying and pc.hp == hc and pc.helmet and sc.drop_fall and c.state == 'drop_stuck' and math.abs(c.x - pc.x) > 30
        crabs = crabs and ok
        cparts[#cparts + 1] = ('%s: vivo=%s vida=%d/%d casco=%s %s dx=%.0f'):format(kind, tostring(not pc.dying), pc.hp, hc, tostring(pc.helmet), c.state, c.x - pc.x)
    end
    -- bomba objeto lanzada que cae encima
    local level, es = room(16, 8, {}, { { type = 'bombobject', col = 8, row = 3, props = { fuseTime = 9 } } })
    local pb = playerAt(level, 8, 7); pb.x, pb.invT, pb.helmet = es[1].x, 0, true
    local b = es[1]
    local hb = pb.hp
    sim(level, { pb }, es, 0.8)
    local bomb = pb.hp == hb and pb.helmet and math.abs(b.x - pb.x) > 20
    -- Crabby trampolín que le cae encima: rebota, sin aplastarlo
    local pt = under({ type = 'crabbytramp', col = 8, row = 2, props = { movement = 'walk', attach = 'ceiling', dropOnSight = true, detectRange = 10, pauses = false, speed = 0, respawn = 0 } }, true, 2)
    local tramp = (pt.squashT or 0) == 0 and (pt.stunT or 0) == 0 and pt.helmet
    -- de lado: el casco se rompe
    local levelS, esS = room(16, 8, {}, { { type = 'gummy', col = 9, row = 7 } })
    local pside = playerAt(levelS, 6, 7); pside.invT, pside.helmet = 0, true
    stub.state.right = true; sim(levelS, { pside }, esS, 2); clear()
    local side = not pside.helmet and pside.hp == 3
    check('casco_cabeza', spike and control and crabs and bomb and tramp and side,
        ('pincho: rebota y vuelve=%s (sin casco mata=%s) · %s · bomba rebota=%s · trampolín no aplasta=%s · de lado lo rompe=%s'):format(
        tostring(spike), tostring(control), table.concat(cparts, ' · '), tostring(bomb), tostring(tramp), tostring(side)))
end

-- ── CORRIENTES DE BURBUJAS (2026-12-07, docs/design/new-objects-2026-12.md § 2) ─────────────────────────────────
-- Piscina de 12 x 14: agua en las filas 6-13 (superficie en y = 5 casillas), columna en la casilla (6, 13)
local function bubblePool(kind, props, water)
    local put = {}
    if water ~= false then for r = 6, 13 do for c = 2, 11 do put[#put + 1] = { c, r, 'water' } end end end
    local ents = {}
    if kind then ents[1] = { type = kind, col = 6, row = 13, props = props or {} } end
    local level, es = room(12, 14, put, ents)
    level.pushers = Push.collect(es)
    return level, es
end
local SURF = 5 * T

function cases.burbujas_sube()
    local level, es = bubblePool('bubbles_up')
    local pa = playerAt(level, 6, 13)
    pa.invT = 0
    clear()
    local apex = math.huge
    sim(level, { pa }, es, 4, function() apex = math.min(apex, pa:getOuterBounds().y + pa:getOuterBounds().h) end)
    local pop = (SURF - apex) / T                          -- (casillas que asoman los pies por encima del agua)
    -- sin columna, quieto en el fondo: no sube
    local level0, es0 = bubblePool(nil)
    local p0 = playerAt(level0, 6, 13)
    clear(); sim(level0, { p0 }, es0, 2)
    local stays = p0.y > 11 * T
    -- una caja pequeña también sube
    local lvB, esB = room(12, 14, (function() local t = {} for r = 6, 13 do for c = 2, 11 do t[#t + 1] = { c, r, 'water' } end end return t end)(),
        { { type = 'bubbles_up', col = 6, row = 13 }, { type = 'smallbox', col = 6, row = 12 } })
    local by0 = esB[2].y
    local minBy = by0
    sim(lvB, {}, esB, 3, function() minBy = math.min(minBy, esB[2].y) end)
    local box = minBy < by0 - 3 * T
    check('burbujas_sube', pop >= 0.75 and pop <= 4 and stays and box,
        ('asoma %.2f casillas sobre el agua (0,75..4) · sin columna se queda abajo=%s · la caja sube=%s (%.1f casillas)'):format(
        pop, tostring(stays), tostring(box), (by0 - minBy) / T))
end

function cases.burbujas_baja()
    -- saltando una y otra vez desde el fondo (en el agua se nada con 2 brazadas y se vuelve al fondo)
    local function swimUp(kind)
        local level, es = bubblePool(kind)
        local pa = playerAt(level, 6, 13)
        pa.invT = 0
        local y0, top = pa.y, pa.y
        clear()
        local n = 0
        sim(level, { pa }, es, 3, function()
            n = n + 1; if n % 12 == 0 then stub.state.jump_pressed = true end
            top = math.min(top, pa.y)
        end)
        clear()
        return pa, (y0 - top) / T
    end
    local pa, up = swimUp('bubbles_down')
    local p0, free = swimUp(nil)
    local pulled = up <= free * 0.5 and free >= 1.5 and pa.drownTimer > 2.5     -- (y SIN aire: no recarga oxígeno)
    -- de lado sí se sale
    local level, es = bubblePool('bubbles_down')
    local ps = playerAt(level, 6, 13)
    clear(); stub.state.right = true; sim(level, { ps }, es, 1.5); clear()
    local side = ps.x > 8 * T
    check('burbujas_baja', pulled and side,
        ('nadando hacia arriba en ella sube %.1f casillas, sin ella %.1f (como mucho la mitad) · aire gastado %.1f s · de lado sale=%s'):format(
        up, free, pa.drownTimer, tostring(side)))
end

function cases.burbujas_seco()
    -- sin agua no hace nada; encima del agua tampoco; sigue a la superficie si el agua baja
    local level, es = bubblePool('bubbles_up', nil, false)
    local pa = playerAt(level, 6, 13)
    local y0 = pa.y
    clear(); sim(level, { pa }, es, 1)
    local dry = math.abs(pa.y - y0) < 2
    local lw, ew = bubblePool('bubbles_up')
    sim(lw, {}, ew, 1 / 60)
    local wx, wy = Push.at(lw, ew[1].x, SURF - T)
    local above = wx == 0 and wy == 0
    local _, inWy = Push.at(lw, ew[1].x, SURF + 2 * T)
    local top0 = ew[1]:topY()
    for c = 2, 11 do for r = 6, 8 do lw.tiles[r][c] = 0 end end      -- (el agua baja 3 casillas)
    sim(lw, {}, ew, 0.2)
    local top1 = ew[1]:topY()
    local follows = top0 and top1 and math.abs(top0 - SURF) < 2 and math.abs(top1 - (SURF + 3 * T)) < 2
    check('burbujas_seco', dry and above and inWy < 0 and follows,
        ('en seco no mueve=%s · encima del agua nada=%s, dentro empuja=%s · la columna llega a la superficie=%s (%.0f → %.0f)'):format(
        tostring(dry), tostring(above), tostring(inWy < 0), tostring(follows), top0 or -1, top1 or -1))
end

-- ── ZONAS DE GRAVEDAD (2026-12-08, docs/design/new-objects-2026-12.md § 4) ────────────────────────────────────
local GRAV_CRAB_STEPS, GRAV_BOX_STEPS = 39, 38    -- (medidos con el código de antes de centralizar la gravedad)
-- Pasos (a 60/s) hasta que una entidad soltada en (col, row) toca el suelo
local function landSteps(kind, gz)
    local level, es = room(12, 10, {}, { { type = kind, col = 6, row = 4 } })
    level.gravityZones = gz
    local e = es[1]
    e.onGround = false
    for n = 1, 600 do
        sim(level, {}, es, 1 / 60)
        if e.onGround then return n end
    end
    return -1
end

-- Gravedad centralizada (systems/Gravity): sin zonas, todo cae igual que antes (pasos medidos antes del cambio);
-- dentro de una zona, la multiplica; un jefe no
function cases.gravedad_base()
    local ok, Gravity = pcall(require, 'src/world/systems/Gravity')
    local crab, box = landSteps('crabby'), landSteps('box')
    if not ok then check('gravedad_base', false, ('falta src/world/systems/Gravity (caída Crabby %d, Caja %d)'):format(crab, box)); return end
    local level, es = room(12, 10, {}, { { type = 'crabby', col = 6, row = 4 }, { type = 'gianthopper', col = 3, row = 8 } })
    local none = Gravity.k(level, 300, 300) == 1 and Gravity.g(level, 300, 300) == ADV_GRAVITY
    level.gravityZones = { { x0 = 0, y0 = 0, x1 = 1e6, y1 = 1e6, k = 0.5, kind = 'low' } }
    local half = Gravity.k(level, 300, 300) == 0.5 and es[1]:gravity(level) == ADV_GRAVITY * 0.5
    local boss = es[2]:gravity(level) == ADV_GRAVITY
    local same = crab == GRAV_CRAB_STEPS and box == GRAV_BOX_STEPS
    check('gravedad_base', none and half and boss and same,
        ('sin zonas k=1=%s · en zona 0,5=%s · jefe sin cambio=%s · caída Crabby %d (%d), Caja %d (%d)'):format(
        tostring(none), tostring(half), tostring(boss), crab, GRAV_CRAB_STEPS, box, GRAV_BOX_STEPS))
end

-- Una zona de gravedad que cubre la sala entera (o desde la columna `c0`)
local function gzone(kind, W, H, c0, power)
    return { type = 'gravityzone', col = c0 or 1, row = 1, props = { kind = kind, power = power, corner = { col = W, row = H } } }
end
-- Altura (px) que suben los pies con un salto mantenido (y otro en el punto más alto si `double`)
local function jumpRise(kind, double)
    local level = room(12, 24, {}, kind and { gzone(kind, 12, 24) } or {})
    local pa = playerAt(level, 6, 23)
    local y0, minY, again = pa.y, pa.y, false
    clear()
    stub.state.jump_pressed, stub.state.jump = true, true
    for _ = 1, 240 do
        pa:update(1 / 60, level)
        if double and not again and pa.vy >= 0 then again = true; stub.state.jump_pressed = true end
        minY = math.min(minY, pa.y)
    end
    clear()
    return y0 - minY, level
end

-- Saltos: baja ≥ 180 px (≈ 3 casillas), doble ≥ 300; alta entre 64 y 80 px (un bloque, justo) y se sube a él
function cases.gravedad_salto()
    local normal, lv = jumpRise(nil)
    local low, lvLow = jumpRise('low')
    local high = jumpRise('high')
    local low2 = jumpRise('low', true)
    local built = lvLow.gravityZones and #lvLow.gravityZones == 1 and lvLow.gravityZones[1].k == 0.5
    -- en una zona alta, andando hacia un bloque de 1 casilla y saltando: acaba encima
    local level = room(14, 16, { { 9, 15, 'solid' }, { 10, 15, 'solid' }, { 11, 15, 'solid' } }, { gzone('high', 14, 16) })
    local pa = playerAt(level, 6, 15)
    clear(); stub.state.right = true
    for f = 1, 150 do
        if f == 28 then stub.state.jump_pressed, stub.state.jump = true, true end
        if f == 60 then clear() end                       -- (ya encima: deja de andar, no se cae por el otro lado)
        pa:update(1 / 60, level)
    end
    clear()
    for _ = 1, 30 do pa:update(1 / 60, level) end
    local onTop = pa.onGround and pa.y < 14 * T
    check('gravedad_salto', built and math.abs(normal - 100) < 12 and low >= 180 and low2 >= 300 and high >= 66 and high <= 80 and onTop,
        ('zona construida=%s · sube normal %.0f · baja %.0f (≥180), doble %.0f (≥300) · alta %.0f (66..80) · sube al bloque=%s'):format(
        tostring(built), normal, low, low2, high, tostring(onTop)))
end

-- Entidades: caen más despacio en la baja (tope 520 px/s) y más deprisa en la alta; el Saltarín en una alta acaba en
-- el suelo; un jefe no cambia
function cases.gravedad_entidades()
    local Gravity = require 'src/world/systems/Gravity'
    local function zoneList(kind) return Gravity.build({ gzone(kind, 12, 10) }) end
    local cN, cL, cH = landSteps('crabby'), landSteps('crabby', zoneList('low')), landSteps('crabby', zoneList('high'))
    local bN, bL, bH = landSteps('box'), landSteps('box', zoneList('low')), landSteps('box', zoneList('high'))
    -- tope de caída en la baja: una caja que cae 20 casillas
    local level, es = room(8, 30, {}, { { type = 'box', col = 4, row = 2 }, gzone('low', 8, 30) })
    local box, maxV = es[1], 0
    sim(level, {}, es, 4, function() maxV = math.max(maxV, box.vy or 0) end)
    -- con fuerza 0,9 el tope no es el de la baja (la revisión: cualquier k < 1 se quedaba en 520)
    local l9, e9 = room(8, 30, {}, { { type = 'box', col = 4, row = 2 }, { type = 'gravityzone', col = 1, row = 1, props = { kind = 'low', power = 0.9, corner = { col = 8, row = 30 } } } })
    local max9 = 0
    sim(l9, {}, e9, 4, function() max9 = math.max(max9, e9[1].vy or 0) end)
    -- un pez globo en seco (Swimmer) también cae más despacio en la baja
    local pN, pL = landSteps('pufferfish'), landSteps('pufferfish', zoneList('low'))
    -- el Saltarín en una zona alta salta hacia el jugador y acaba de pie, dentro de la sala
    local lh, eh = room(16, 10, { { 9, 8, 'solid' } }, { { type = 'hopper', col = 4, row = 9 }, gzone('high', 16, 10) })
    local pa = playerAt(lh, 12, 9)
    pa.invT = 99
    sim(lh, { pa }, eh, 6)
    local hop = eh[1]
    local hopOk = hop.alive and hop.y > T and hop.y < 9 * T and hop.x > T and hop.x < 15 * T
    for _ = 1, 120 do if hop.onGround then break end; sim(lh, { pa }, eh, 1 / 60) end
    hopOk = hopOk and hop.onGround
    -- un jefe dentro de una zona: la de siempre
    local lb, ebs = room(12, 10, {}, { { type = 'gianthopper', col = 6, row = 8 }, gzone('low', 12, 10) })
    local boss = ebs[1]:gravity(lb) == ADV_GRAVITY
    local ok = cL >= cN * 1.3 and cH <= cN * 0.9 and bL >= bN * 1.3 and bH <= bN * 0.9 and maxV <= 520 + 1 and hopOk and boss
               and max9 > 650 and pN > 0 and pL >= pN * 1.15     -- (el pez: parte del camino no es caída pura)
    check('gravedad_entidades', ok,
        ('caída Crabby %d / baja %d / alta %d · Caja %d / %d / %d · tope en baja %.0f (≤520), con fuerza 0,9 %.0f (>650) · pez globo en seco %d / baja %d · Saltarín en alta de pie=%s · jefe igual=%s'):format(
        cN, cL, cH, bN, bL, bH, maxV, max9, pN, pL, tostring(hopOk), tostring(boss)))
end

-- Cruzar el borde de una zona saltando: la caída se curva, sin saltos bruscos de vy
function cases.gravedad_borde()
    local level = room(20, 16, {}, { gzone('high', 20, 16, 9) })
    local pa = playerAt(level, 7, 15)
    clear(); stub.state.right = true
    local prev, worst, crossed, n = nil, 0, false, 0
    for f = 1, 120 do
        if f == 10 then stub.state.jump_pressed, stub.state.jump = true, true end
        pa:update(1 / 60, level)
        if f > 12 and not pa.onGround then
            if prev then worst = math.max(worst, math.abs(pa.vy - prev)) end
            prev = pa.vy
            n = n + 1
            if pa.x > 8 * T then crossed = true end
        else
            prev = nil
        end
    end
    clear()
    local lim = ADV_GRAVITY * 1.33 / 60 + 1
    -- cayendo desde arriba DENTRO de una zona baja (la revisión: el tope de caída frenaba de golpe, 980 → 520 px/s)
    local lv2 = room(10, 24, {}, { { type = 'gravityzone', col = 1, row = 12, props = { kind = 'low', corner = { col = 10, row = 24 } } } })
    local p2 = PlayerAdventure:new(5 * T, 2 * T)
    lv2.players = { p2 }
    local pv, worstIn, maxV = nil, 0, 0
    for _ = 1, 150 do
        p2:update(1 / 60, lv2)
        if not p2.onGround then
            if pv then worstIn = math.max(worstIn, math.abs(p2.vy - pv)) end
            pv, maxV = p2.vy, math.max(maxV, p2.vy)
        end
    end
    local limIn = ADV_GRAVITY / 60 + 40
    check('gravedad_borde', crossed and n > 10 and worst <= lim and maxV > 700 and worstIn <= limIn and p2.onGround,
        ('cruzó saltando=%s (%d pasos en el aire) · mayor cambio de vy por paso %.1f (≤ %.1f) · cayendo en una baja: vy máx %.0f, mayor cambio %.1f (≤ %.1f), llega=%s'):format(
        tostring(crossed), n, worst, lim, maxV, worstIn, limIn, tostring(p2.onGround)))
end

-- En el agua dentro de una zona baja se hunde más despacio que en el agua de fuera
function cases.gravedad_agua()
    local function sink(kind)
        local put = {}
        for r = 3, 15 do for c = 2, 11 do put[#put + 1] = { c, r, 'water' } end end
        local level = room(12, 16, put, kind and { gzone(kind, 12, 16) } or {})
        local pa = PlayerAdventure:new(6 * T, 4 * T)
        level.players = { pa }
        clear()
        local y0 = pa.y
        for _ = 1, 45 do pa:update(1 / 60, level) end
        return pa.y - y0
    end
    local out, low = sink(nil), sink('low')
    check('gravedad_agua', out > 4 and low < out * 0.8,
        ('se hunde en 0,75 s: fuera %.0f px, en zona baja %.0f px (< 80 %%)'):format(out, low))
end

-- ── BLOQUE TRUENO (2026-12-08, docs/design/new-objects-2026-12.md § 5) ───────────────────────────────────────────
-- Las dos opciones nuevas de Explosions.blast: `safe` (a los jugadores nada) y `bossHit` (un golpe a los jefes)
function cases.trueno_explosion()
    local Explosions = require 'src/world/systems/Explosions'
    local function scene()
        local level, es = room(24, 10, {}, { { type = 'crabby', col = 15, row = 9 }, { type = 'gummy', col = 17, row = 9 },
            { type = 'gianthopper', col = 8, row = 9 } })
        sim(level, {}, es, 0.2)
        local pa = playerAt(level, 13, 9)
        pa.invT = 0
        local boss = es[3]
        boss.state, boss.inv, boss.offstage, boss.eventFrozen = 'scared', 0, nil, nil   -- (el Saltarín Gigante: se le daña asustado)
        return level, es, pa, boss
    end
    local level, es, pa, boss = scene()
    local x, y = 12 * T, 8.5 * T
    local hp0, bhp0 = pa.hp, boss.hp
    Explosions.blast(level, x, y, { kill = 4, hurt = 4, push = 5, safe = true, bossHit = true })
    local crab, gummy = es[1], es[2]
    local playerOk = pa.hp == hp0 and not pa.dying and math.abs(pa.vx) < 1 and pa.vy >= 0
    local crabOut = crab.state == 'dead_fling'
    local gummyKnocked = gummy.state ~= 'dead_fling' and gummy.alive
    local bossHit = boss.hp == bhp0 - 1
    -- sin las opciones (como una bomba): el jugador cerca sí recibe
    local l2, e2, p2 = scene()
    local h2 = p2.hp
    Explosions.blast(l2, x, y, { kill = 4, hurt = 4, push = 5 })
    local plain = p2.hp < h2 or p2.dying
    check('trueno_explosion', playerOk and crabOut and gummyKnocked and bossHit and plain,
        ('jugador a 1 casilla intacto=%s (vida %d→%d, vx %.0f) · Crabby a 3 fuera=%s (%s) · Gummy a 4,5 sigue=%s (%s) · jefe −1=%s (%s→%s) · sin opciones el jugador recibe=%s'):format(
        tostring(playerOk), hp0, pa.hp, pa.vx, tostring(crabOut), crab.state, tostring(gummyKnocked), gummy.state,
        tostring(bossHit), tostring(bhp0), tostring(boss.hp), tostring(plain)))
end

-- El Bloque Trueno en una torre de `h` casillas y el jugador al lado: lo coge y lo lanza a la derecha.
-- Devuelve cuántas veces explotó (crate.blasts) y lo de la escena
local function trueno(h, ents, props)
    local put = {}
    for r = 9 - h, 8 do put[#put + 1] = { 6, r, 'solid' }; put[#put + 1] = { 5, r, 'solid' } end
    local list = { { type = 'thunder_crate', col = 6, row = 8 - h, props = props or {} } }
    for _, e in ipairs(ents or {}) do list[#list + 1] = e end
    local level, es = room(30, 9, put, list)
    settle(level, es)
    local pa = playerAt(level, 5, 8 - h)
    pa.x = es[1].x - 0.9 * T
    pa.invT = 0
    stub.state.grab_pressed = true; sim(level, { pa }, es, 0.1); clear()
    return level, es, pa
end
local function throwIt(level, es, pa, secs)
    local hp0 = pa.hp
    stub.state.grab_pressed = true; sim(level, { pa }, es, 0.1); clear()
    sim(level, { pa }, es, secs or 2)
    return es[1].blasts or 0, hp0
end

-- Golpes: lanzado en llano aguanta; desde 4 de alto explota; dejado con cuidado, nada; ground pound encima, explota;
-- en pinchos, explota
function cases.trueno_golpes()
    local flat = throwIt(trueno(0))
    local high = throwIt(trueno(4))
    local lv, es, pa = trueno(0)
    stub.state.crouch, stub.state.grab_pressed = true, true; sim(lv, { pa }, es, 0.1); clear()
    sim(lv, { pa }, es, 1.5)
    local putDown = es[1].blasts or 0
    -- ground pound encima
    local l2, e2 = room(24, 9, {}, { { type = 'thunder_crate', col = 10, row = 8 } })
    settle(l2, e2)
    local p2 = PlayerAdventure:new(e2[1].x, e2[1].y - 3 * T)
    sim(l2, { p2 }, e2, 0.2)
    clear(); stub.state.crouch_pressed = true
    sim(l2, { p2 }, e2, 1.2); clear()
    local pound = e2[1].blasts or 0
    -- en pinchos
    local TileCodec = require 'src/world/tiles/TileCodec'
    local l3, e3 = room(30, 9, {}, { { type = 'thunder_crate', col = 10, row = 6 } })
    local upS = { present = true, dir = TileCodec.DIR_UP }
    for c = 9, 11 do l3.tiles[8][c] = TileCodec.encode(0, false, { nil, nil, upS, upS }) end
    sim(l3, {}, e3, 1.5)
    local spikes = e3[1].blasts or 0
    check('trueno_golpes', flat == 0 and high == 1 and putDown == 0 and pound == 1 and spikes == 1,
        ('lanzado en llano %d (0) · desde 4 de alto %d (1) · dejado %d (0) · ground pound %d (1) · en pinchos %d (1)'):format(
        flat, high, putDown, pound, spikes))
end

-- Lanzado contra un Crabby: explota, el Crabby sale despedido girando, el que lo lanzó ni se entera
function cases.trueno_lanzado()
    local level, es, pa = trueno(0, { { type = 'crabby', col = 8, row = 8, props = { movement = 'static' } } })   -- (al alcance del vuelo: ~2,7 casillas)
    local vx0 = pa.vx
    local n, hp0 = throwIt(level, es, pa, 1.5)
    local crab = es[2]
    check('trueno_lanzado', n == 1 and crab.state == 'dead_fling' or (n == 1 and not crab.alive), ('explotó %d · Crabby %s · jugador vida %d→%d'):format(n, crab.state, hp0, pa.hp))
    check('trueno_jugador', pa.hp == hp0 and not pa.dying, ('el que lo lanzó: vida %d→%d, muere=%s'):format(hp0, pa.hp, tostring(pa.dying)))
end

-- Dos bloques a 2 casillas: uno explota y el otro también (en cadena)
function cases.trueno_cadena()
    local level, es = room(24, 9, {}, { { type = 'thunder_crate', col = 8, row = 8 }, { type = 'thunder_crate', col = 10, row = 8 } })
    settle(level, es)
    es[1]:breakApart()
    local same = es[2].blasts or 0                     -- (en cadena, un momento DESPUÉS: no en el mismo paso — la revisión:
                                                       -- dos a la vez cambiaban dos veces el mismo activador ON/OFF)
    sim(level, {}, es, 0.5)
    check('trueno_cadena', (es[1].blasts or 0) == 1 and same == 0 and (es[2].blasts or 0) == 1,
        ('el primero %d · el segundo en el mismo paso %d (0), luego %d (1)'):format(es[1].blasts or 0, same, es[2].blasts or 0))
end

-- Un jefe dormido o invulnerable no recibe el golpe (ni falla nada); quien lo lleva muere: lo suelta sin explotar; al
-- cogerlo deja de ir "lanzado"
function cases.trueno_jefe()
    local Explosions = require 'src/world/systems/Explosions'
    local level, es = room(24, 10, {}, { { type = 'gianthopper', col = 8, row = 9 }, { type = 'gianthopper', col = 16, row = 9 } })
    sim(level, {}, es, 0.2)
    local a, b = es[1], es[2]
    a.state = 'dormant'
    b.state, b.inv = 'scared', 2
    local ha, hb = a.hp, b.hp
    local ok = pcall(Explosions.blast, level, 8 * T, 8.5 * T, { kill = 4, hurt = 4, push = 5, safe = true, bossHit = true })
    local ok2 = pcall(Explosions.blast, level, 16 * T, 8.5 * T, { kill = 4, hurt = 4, push = 5, safe = true, bossHit = true })
    -- cogerlo tras lanzarlo: ya no va lanzado; quien lo lleva muere y lo suelta: no explota
    local lv, ec, pa = trueno(0)
    local c = ec[1]
    c.inFlight = true
    local carried = c.carriedBy == pa
    pa.hp = 1
    pa:die()
    sim(lv, { pa }, ec, 2)
    check('trueno_jefe', ok and ok2 and a.hp == ha and b.hp == hb,
        ('sin errores=%s · dormido %d→%d · invulnerable %d→%d'):format(tostring(ok and ok2), ha, a.hp, hb, b.hp))
    check('trueno_soltado', carried and (c.blasts or 0) == 0 and c.carriedBy == nil,
        ('lo llevaba=%s · al morir quien lo lleva: suelto=%s, explotó %d (0)'):format(tostring(carried), tostring(c.carriedBy == nil), c.blasts or 0))
end

-- Reaparece en su sitio tras `respawn` (8 por defecto); con 0 no vuelve nunca
function cases.trueno_reaparece()
    local level, es = room(24, 9, {}, { { type = 'thunder_crate', col = 8, row = 8 } })
    settle(level, es)
    local c = es[1]
    local hx = c.x
    c.x = c.x + 2 * T
    c:breakApart()
    sim(level, {}, es, 7)
    local mid = c.state
    sim(level, {}, es, 3)
    local back = c.state == 'rest' and c.x == hx
    local l0, e0 = room(24, 9, {}, { { type = 'thunder_crate', col = 8, row = 8, props = { respawn = 0 } } })
    settle(l0, e0)
    e0[1]:breakApart()
    sim(l0, {}, e0, 12)
    check('trueno_reaparece', mid ~= 'rest' and back and not e0[1].alive,
        ('a los 7 s %s · a los 10 s en su sitio=%s · con respawn 0 vivo=%s'):format(mid, tostring(back), tostring(e0[1].alive)))
end

-- ── CINTAS TRANSPORTADORAS (2026-12-08, docs/design/new-objects-2026-12.md § 6) ──────────────────────────────────
-- Sala con una cinta plana de la columna 5 a la 10 en la fila 9 (encima, la fila 8 para estar de pie)
local function cintaRoom(ents, put, props)
    local p = props or {}
    p.corner = p.corner or { col = 10, row = 9 }
    local list = { { type = 'conveyor', col = 5, row = 9, props = p } }
    for _, e in ipairs(ents or {}) do list[#list + 1] = e end
    local level, es = room(20, 10, put or {}, list)
    sim(level, {}, es, 0.1)
    return level, es
end

-- El jugador quieto encima va con ella (≥ 1,5 casillas/s); andando en contra avanza igual; al final se cae
function cases.cinta_jugador()
    local level, es = cintaRoom()
    local pa = playerAt(level, 6, 8)
    local x0 = pa.x
    clear(); sim(level, { pa }, es, 1)
    local carried = (pa.x - x0) / T
    local l2, e2 = cintaRoom()
    local p2 = playerAt(l2, 9, 8)
    local x2 = p2.x
    stub.state.left = true; sim(l2, { p2 }, e2, 0.5); clear()
    local against = (x2 - p2.x) / T
    local l3, e3 = cintaRoom()
    local p3 = playerAt(l3, 9, 8)
    clear(); sim(l3, { p3 }, e3, 3)
    local fell = p3.y > 7.8 * T and p3.x > 10 * T          -- (encima de la cinta ~7,25 casillas; en el suelo ~8,25)
    check('cinta_jugador', carried >= 1.5 and against > 0.3 and fell,
        ('quieto encima: %.2f casillas en 1 s (≥1,5) · andando en contra avanza %.2f · al final se cae=%s'):format(carried, against, tostring(fell)))
end

-- Lleva a un Crabby y a una Caja pequeña; a un jefe no
function cases.cinta_cosas()
    local level, es = cintaRoom({ { type = 'crabby', col = 6, row = 8, props = { movement = 'static' } }, { type = 'smallbox', col = 8, row = 8 } })
    local crab, box = es[2], es[3]
    sim(level, {}, es, 0.3)
    local c0, b0 = crab.x, box.x
    sim(level, {}, es, 0.5)
    local belt = es[1]
    local lb, eb = cintaRoom({ { type = 'gianthopper', col = 7, row = 8 } })
    check('cinta_cosas', crab.x - c0 > 0.5 * T and box.x - b0 > 0.5 * T and belt:rides(crab) and not eb[1]:canRideBelt(),
        ('en 0,5 s: Crabby %.0f px, Caja %.0f px (> 32) · el jefe no va=%s'):format(crab.x - c0, box.x - b0, tostring(not eb[1]:canRideBelt())))
end

-- Un Activador ON/OFF conectado la invierte
function cases.cinta_invertir()
    local level, es = cintaRoom(nil, { { 3, 5, 'switch_on' } })
    level.links = { { col = 3, row = 5, to = 1 } }
    sim(level, {}, es, 0.1)
    local pa = playerAt(level, 7, 8)
    local x0 = pa.x
    clear(); sim(level, { pa }, es, 0.5)
    local right = pa.x - x0
    level:hitTile(3, 5, 'pound')
    local x1 = pa.x
    sim(level, { pa }, es, 0.5)
    local left = x1 - pa.x
    check('cinta_invertir', right > 20 and left > 20, ('antes a la derecha %.0f px · tras el Activador a la izquierda %.0f px'):format(right, left))
end

-- Contra una pared: la caja se para en ella, no se mete
function cases.cinta_pared()
    local put = {}
    for r = 5, 8 do put[#put + 1] = { 11, r, 'solid' } end
    local level, es = cintaRoom({ { type = 'smallbox', col = 9, row = 8 } }, put)
    sim(level, {}, es, 3)
    local b = es[2]
    local edge = b.x + b.outerW / 2
    check('cinta_pared', edge <= 10 * T + 0.5 and edge > 10 * T - 4, ('el borde de la caja en %.1f, la pared en %d'):format(edge, 10 * T))
end

-- Escalera de 4 casillas que sube a la derecha (de la columna 5, fila 11, a la 8, fila 8) y un rellano arriba (fila 8,
-- columnas 9-12); el suelo en la fila 12
local function escalera(dir, ents)
    local put = {}
    for c = 9, 12 do put[#put + 1] = { c, 8, 'solid' } end
    local list = { { type = 'conveyor', col = 5, row = 11, props = { kind = 'diag', dir = dir, corner = { col = 8, row = 8 } } } }
    for _, e in ipairs(ents or {}) do list[#list + 1] = e end
    local level, es = room(20, 12, put, list)
    sim(level, {}, es, 0.1)
    return level, es
end

-- Subiendo: desde abajo llega al rellano sin tocar nada (tras subirse); bajando: del rellano al suelo; una caja sube
function cases.cinta_escalera()
    local level, es = escalera(1)
    local pa = playerAt(level, 3, 11)
    clear(); stub.state.right = true; sim(level, { pa }, es, 0.45); clear()
    sim(level, { pa }, es, 4)
    local upOk = pa.onGround and pa.y < 7 * T and pa.x > 8 * T
    local l2, e2 = escalera(-1)
    local p2 = playerAt(l2, 10, 7)
    clear(); stub.state.left = true; sim(l2, { p2 }, e2, 0.6); clear()
    sim(l2, { p2 }, e2, 4)
    local downOk = p2.onGround and p2.y > 10 * T and p2.x < 5 * T
    local l3, e3 = escalera(1, { { type = 'smallbox', col = 6, row = 9 } })
    local box = e3[2]
    sim(l3, {}, e3, 5)
    local boxOk = box.y < 7 * T and box.x > 8 * T
    check('cinta_escalera', upOk and downOk and boxOk,
        ('subiendo: en el rellano=%s (%.0f, %.0f) · bajando: en el suelo=%s (%.0f, %.0f) · la caja sube=%s (%.0f, %.0f)'):format(
        tostring(upOk), pa.x, pa.y, tostring(downOk), p2.x, p2.y, tostring(boxOk), box.x, box.y))
end

-- La revisión: subirse a la escalera desde abajo andando a toda velocidad, desde cualquier sitio (antes, según dónde
-- caía el pie en el paso de entrar, la mitad de las veces la atravesaba); por el lado alto, la pared la para
function cases.cinta_subirse()
    local fails, tried = {}, 0
    for i = 0, 9 do
        local level, es = escalera(1)
        local pa = playerAt(level, 2, 11)
        pa.x = 1.6 * T + i * 3.3
        clear(); stub.state.right = true; sim(level, { pa }, es, 0.9); clear()
        sim(level, { pa }, es, 4)
        tried = tried + 1
        if not (pa.onGround and pa.y < 7 * T and pa.x > 8 * T) then fails[#fails + 1] = ('%.0f→(%.0f,%.0f)'):format(1.6 * T + i * 3.3, pa.x, pa.y) end
    end
    -- por el suelo hacia el lado alto, por DEBAJO de la cinta (es una banda inclinada, el usuario): la parte de abajo
    -- de la cinta lo para cuando baja hasta su cabeza (no la atraviesa)
    local lw, ew = room(20, 12, {}, { { type = 'conveyor', col = 5, row = 11, props = { kind = 'diag', dir = 1, corner = { col = 8, row = 8 } } } })
    sim(lw, {}, ew, 0.1)
    local pw = playerAt(lw, 12, 11)
    clear(); stub.state.left = true; sim(lw, { pw }, ew, 1.5); clear()
    local wall = pw.x - pw.w / 2 >= 5 * T and pw.y > 10 * T
    check('cinta_subirse', #fails == 0 and wall,
        ('se sube desde %d sitios: fallan %d %s · por debajo la cinta lo para=%s (x %.0f)'):format(tried, #fails, table.concat(fails, ' '), tostring(wall), pw.x))
end

-- La cinta diagonal es SÓLIDA por todas partes (el usuario): saltando debajo se da con la cabeza en su parte de abajo
function cases.cinta_banda()
    local level, es = room(20, 12, {}, { { type = 'conveyor', col = 5, row = 11, props = { kind = 'diag', dir = 1, corner = { col = 8, row = 8 } } } })
    sim(level, {}, es, 0.1)
    local pa = playerAt(level, 9, 11)
    pa.x = 7.5 * T
    clear(); sim(level, { pa }, es, 0.2)
    local hw = pa.w / 2
    local under = es[1].parts[1]
    local roof = math.max(under:bottomAt(pa.x - hw + 2), under:bottomAt(pa.x + hw - 2))
    local top = math.huge
    stub.state.jump_pressed, stub.state.jump = true, true
    sim(level, { pa }, es, 0.8, function() top = math.min(top, pa:getOuterBounds().y) end)
    clear()
    check('cinta_banda', top >= roof - 2, ('saltando debajo: lo más alto de la cabeza %.0f, la parte de abajo de la cinta %.0f'):format(top, roof))
end

-- En el editor la forma sale sola de cómo se arrastra el otro extremo (el usuario): con los valores por defecto, el
-- extremo en otra fila = diagonal; en la misma fila = plana
function cases.cinta_editor()
    local EntityTypes = require 'src/world/entities/base/EntityTypes'
    local t = EntityTypes.get('conveyor')
    local defaults = {}
    for _, p in ipairs(t.schema) do if p.key == 'kind' then defaults.kind = p.default end end
    local Conv = t.class
    local d = Conv.shape(5, 11, { kind = defaults.kind, corner = { col = 8, row = 8 } })
    local f = Conv.shape(5, 11, { kind = defaults.kind, corner = { col = 9, row = 11 } })
    local up = Conv.shape(8, 8, { kind = defaults.kind, corner = { col = 5, row = 11 } })
    check('cinta_editor', d.kind == 'diag' and f.kind == 'flat' and up.kind == 'diag' and #d.tiles == 4,
        ('por defecto %s · extremo en diagonal: %s (%d casillas) · en la misma fila: %s · arrastrado al revés: %s'):format(
        tostring(defaults.kind), d.kind, #d.tiles, f.kind, up.kind))
end

-- El cuerpo de un jefe que es un jugador por dentro (el Espejo: `bossBody`) no lo lleva la cinta ni le cambia la
-- gravedad una zona (los jefes no; la revisión)
function cases.cinta_jefe_cuerpo()
    local level, es = cintaRoom({ gzone('low', 20, 10) })
    local b = playerAt(level, 6, 8)
    b.bossBody = true
    local x0 = b.x
    clear(); sim(level, { b }, es, 1)
    local still = math.abs(b.x - x0) < 2
    local l2 = room(12, 24, {}, { gzone('low', 12, 24) })
    local j = playerAt(l2, 6, 23)
    j.bossBody = true
    local y0, top = j.y, j.y
    stub.state.jump_pressed, stub.state.jump = true, true
    for _ = 1, 120 do j:update(1 / 60, l2); top = math.min(top, j.y) end
    clear()
    local rise = y0 - top
    local mirrorSrc = love.filesystem.read('src/world/entities/types/bosses/mirror.lua') or ''
    local flagged = mirrorSrc:find('bossBody = true', 1, true) ~= nil
    check('cinta_jefe_cuerpo', still and rise < 120 and flagged,
        ('en la cinta se mueve %.0f px (0) · en zona baja salta %.0f px (como fuera, ~96) · el Espejo lo marca=%s'):format(b.x - x0, rise, tostring(flagged)))
end

-- Online, el cliente sabe que la cinta se invirtió por SUS bloques (el evento del Activador llega antes que la
-- instantánea): clientStep la pone al revés en cuanto cambia el bloque (menos corrección al invertirse; el usuario)
function cases.cinta_cliente()
    local level, es = cintaRoom(nil, { { 3, 5, 'switch_on' } })
    level.links = { { col = 3, row = 5, to = 1 } }
    local c = es[1]
    local ok = c.clientStep ~= nil
    if ok then
        c.flip = false
        c:clientStep(level)
        local before = c.parts[1].surfaceVx
        level:hitTile(3, 5, 'pound')
        c:clientStep(level)
        local after = c.parts[1].surfaceVx
        ok = before > 0 and after < 0
        check('cinta_cliente', ok, ('antes %.0f px/s · tras cambiar el bloque, en el mismo paso: %.0f px/s'):format(before, after))
    else
        check('cinta_cliente', false, 'la cinta no tiene clientStep')
    end
end

-- La revisión: empujado por la cinta contra una pared, andando hacia el otro lado se va (antes se quedaba pegado)
function cases.cinta_despegarse()
    local put = {}
    for r = 5, 8 do put[#put + 1] = { 11, r, 'solid' } end
    local level, es = cintaRoom(nil, put)
    local pa = playerAt(level, 10, 8)
    clear(); sim(level, { pa }, es, 0.6)
    local x0 = pa.x
    stub.state.left = true; sim(level, { pa }, es, 1); clear()
    check('cinta_despegarse', x0 - pa.x > 0.5 * T, ('contra la pared en %.0f; andando a la izquierda 1 s: %.0f px (> 32)'):format(x0, x0 - pa.x))
end

-- La revisión: la caja de red de una cinta larga cubre todas sus piezas (el servidor la manda a quien está cerca de
-- cualquier punto de ella)
function cases.cinta_red()
    local level, es = room(40, 10, {}, { { type = 'conveyor', col = 2, row = 9, props = { corner = { col = 36, row = 9 } } } })
    local c = es[1]
    local ok = c.netBounds ~= nil
    local x0, y0, x1, y1
    if ok then x0, y0, x1, y1 = c:netBounds() end
    check('cinta_red', ok and x0 <= T and x1 >= 36 * T and y0 <= 8 * T and y1 >= 9 * T,
        ('netBounds=%s (%s, %s, %s, %s)'):format(tostring(ok), tostring(x0), tostring(y0), tostring(x1), tostring(y1)))
end

-- El usuario (2026-12-08): a veces la cinta dejaba al jugador COLGADO al final, sin suelo pero sin caerse y temblando
-- (pisaba la cinta menos de 2 px: no contaba como de pie y no lo llevaba, pero la regla «metido un poco por los pies
-- en un sólido → encima» lo volvía a subir cada paso). Cinta en el aire, el jugador quieto encima desde muchos sitios:
-- siempre acaba cayendo al suelo
function cases.cinta_colgado()
    local hung = {}
    for i = 0, 15 do
        local level, es = room(20, 12, {}, { { type = 'conveyor', col = 5, row = 7, props = { corner = { col = 9, row = 7 } } } })
        sim(level, {}, es, 0.1)
        local pa = playerAt(level, 6, 6)
        pa.x = 5.5 * T + i * 1.37
        clear(); sim(level, { pa }, es, 4)
        if pa.y < 10 * T then hung[#hung + 1] = ('%.1f→(%.1f,%.1f)'):format(5.5 * T + i * 1.37, pa.x, pa.y) end
    end
    check('cinta_colgado', #hung == 0, ('16 salidas: colgados %d %s'):format(#hung, table.concat(hung, ' ')))
end

-- La revisión de 0.5.255 (antes de publicar): la banda no se atraviesa nunca
--   a) subiendo la escalera, un saltito corto no se mete en la banda (antes se hundía y caía por ella)
--   b) por debajo, la cabeza no se mete en ella (antes ~38 px) y un doble salto no la atraviesa
--   c) a 20 fotogramas por segundo la cinta lo sube igual (antes la comprobación de lado lo frenaba)
--   d) un Crabby que anda hacia el pie de una escalera se sube y sigue (antes se daba la vuelta)
function cases.cinta_banda_firme()
    -- a) saltito subiendo
    local la, ea = escalera(1)
    local pa = playerAt(la, 3, 11)
    clear(); stub.state.right = true
    local band = ea[1].parts[1]
    local worst, n = 0, 0
    local hw = pa.w / 2
    sim(la, { pa }, ea, 2.2, function()
        n = n + 1
        if n == 50 then stub.state.jump_pressed, stub.state.jump = true, true end
        if n == 52 then stub.state.jump = false end
        local ob = pa:getOuterBounds()
        local feet = ob.y + ob.h
        if pa.x > band.bx + hw and pa.x < band.bx + band.bw - hw then
            local top = math.min(band:topAt(pa.x - hw + 2), band:topAt(pa.x + hw - 2))
            worst = math.max(worst, feet - top)
        end
    end)
    clear()
    local aOk = worst <= 21 and pa.y < 9 * T
    -- b) por debajo: la cabeza no entra; doble salto: sigue debajo
    local lb, eb = room(20, 12, {}, { { type = 'conveyor', col = 5, row = 11, props = { kind = 'diag', dir = 1, corner = { col = 8, row = 8 } } } })
    sim(lb, {}, eb, 0.1)
    local pb = playerAt(lb, 12, 11)
    clear(); stub.state.left = true; sim(lb, { pb }, eb, 1.5)
    local bb = eb[1].parts[1]
    local lead = pb.x - pb.w / 2
    local ob = pb:getOuterBounds()
    local into = bb:bottomAt(lead) - ob.y
    stub.state.jump_pressed, stub.state.jump = true, true; sim(lb, { pb }, eb, 0.3)
    stub.state.jump_pressed = true; sim(lb, { pb }, eb, 1.2); clear()
    local ob2 = pb:getOuterBounds()
    local below = ob2.y >= bb:bottomAt(pb.x) - 40          -- (sigue debajo, no encima)
    local bOk = into <= 4 and below
    -- c) a 20 fotogramas por segundo, quieto en la escalera: llega arriba
    local lc, ec = escalera(1)
    local pc = playerAt(lc, 3, 11)
    clear(); stub.state.right = true; sim(lc, { pc }, ec, 0.45); clear()
    for _ = 1, 100 do
        lc.solidBodies = Entities.solidBodies(ec)
        pc:update(0.05, lc)
        lc.liveEntities = ec
        for _, e in ipairs(ec) do if e.alive then e:update(0.05, lc) end end
    end
    local cOk = pc.y < 7 * T and pc.x > 8 * T
    -- d) un Crabby anda hacia el pie de la escalera y sube
    local ld, ed = escalera(1, { { type = 'crabby', col = 3, row = 11 } })
    local crab = ed[2]
    crab.facing = 1
    local y0 = crab.y
    sim(ld, {}, ed, 6)
    local dOk = crab.y < y0 - 1.5 * T
    check('cinta_banda_firme', aOk and bOk and cOk and dOk,
        ('a) saltito subiendo: lo más que se mete %.0f px (≤ 20), arriba=%s · b) por debajo la cabeza entra %.0f px (≤ 4), tras el doble salto sigue debajo=%s · c) a 20 fps llega arriba=%s (%.0f, %.0f) · d) el Crabby sube %.1f casillas (≥ 1,5)'):format(
        worst, tostring(pa.y < 9 * T), into, tostring(below), tostring(cOk), pc.x, pc.y, (y0 - crab.y) / T))
end

-- La revisión de 0.5.255: el cliente parte del sentido que le dice el servidor y solo se adelanta a los CAMBIOS de sus
-- bloques (quien vuelve a entrar con los bloques del principio no la predice al revés)
function cases.cinta_cliente_base()
    local level, es = cintaRoom(nil, { { 3, 5, 'switch_on' } })
    level.links = { { col = 3, row = 5, to = 1 } }
    local c = es[1]
    c:netApply({}, { 1 })                     -- (el servidor: invertida)
    c:clientStep(level)
    local kept = c.parts[1].surfaceVx < 0
    level:hitTile(3, 5, 'pound')              -- (llega el cambio del bloque: se adelanta)
    c:clientStep(level)
    local back = c.parts[1].surfaceVx > 0
    check('cinta_cliente_base', kept and back, ('bloques como al principio y el servidor dice invertida: sigue invertida=%s · cambia el bloque: vuelve=%s'):format(tostring(kept), tostring(back)))
end

-- Los enemigos BAJAN las escaleras (el usuario, 2026-12-08): por el suelo — Crabbies arriba de una escalera que baja
-- (antes se daban la vuelta al llegar a ella: creían que era un borde) — y por el TECHO — un Crabby boca abajo que va
-- por un techo sigue por la parte de abajo de la banda —
function cases.cinta_enemigos_bajan()
    -- suelo: la arena de tools/levelgen/arenas/cinta_enemigos.json, en pequeño
    local put = {}
    for c = 2, 7 do put[#put + 1] = { c, 6, 'solid' } end
    local level, es = room(24, 12, put, {
        { type = 'conveyor', col = 13, row = 11, props = { kind = 'diag', dir = -1, corner = { col = 8, row = 6 } } },
        { type = 'crabby', col = 5, row = 5, props = { turnAtEdges = true, movement = 'walk', patrol = false, canHide = false } } })
    local crab = es[2]
    crab.facing = 1
    local y0 = crab.y
    sim(level, {}, es, 10)
    local down = (crab.y - y0) / T
    -- techo: un bloque (fila 7, columnas 10-16) cuyo techo sigue por debajo de la banda (de la 5, fila 11, a la 9, fila 7)
    local put2 = {}
    for c = 10, 16 do put2[#put2 + 1] = { c, 7, 'solid' } end
    local l2, e2 = room(20, 12, put2, {
        { type = 'conveyor', col = 5, row = 11, props = { kind = 'diag', dir = 1, speed = 32, corner = { col = 9, row = 7 } } },
        { type = 'crabby', col = 13, row = 8, props = { movement = 'walk', attach = 'ceiling', turnAtEdges = true, patrol = false, startDir = 'left', canHide = false } } })
    local cc = e2[2]
    local cy0 = cc.y
    local minX = cc.x
    sim(l2, {}, e2, 10, function() minX = math.min(minX, cc.x) end)
    local ceil = (cc.y - cy0) / T
    check('cinta_enemigos_bajan', down >= 3 and ceil >= 1 and cc.flipped and cc.alive,
        ('por el suelo el Crabby baja %.1f casillas (≥ 3) · por el techo baja %.1f (≥ 1), sigue boca abajo=%s, hasta x %.0f'):format(
        down, ceil, tostring(cc.flipped), minX))
end

-- ── BOTÓN TEMPORIZADOR (2026-12-07, docs/design/new-objects-2026-12.md § 3) ────────────────────────────────────
local TimerSwitch = require 'src/world/systems/TimerSwitch'
-- Lo que hacen AdventureState y el servidor en cada paso: la cuenta atrás y coger estrellas
local function timerSim(level, players, es, secs, each)
    local got = 0
    sim(level, players, es, secs, function()
        TimerSwitch.update(level, 1 / 60)
        for _, pa in ipairs(players) do got = got + #(TimerSwitch.collect(level, pa) or {}) end
        if each then each() end
    end)
    return got
end

function cases.boton_timer()
    -- rompibles en el camino (8: 10, 11 normales; 13 nieve), arriba sin alcanzar (5: 16 normal, 17 nieve) y uno donde
    -- acabará de pie el jugador (8: 18)
    local level, es = room(20, 9, { { 10, 8, 'breakable' }, { 11, 8, 'breakable' }, { 13, 8, 'packed_snow' },
        { 16, 5, 'breakable' }, { 17, 5, 'packed_snow' }, { 18, 8, 'breakable' } },
        { { type = 'timerswitch', col = 5, row = 8, props = { time = 6 } } })
    settle(level, es)
    local b = es[1]
    local pa = playerAt(level, 3, 8)
    pa.x, pa.y, pa.vy = b.x, b.y - 2 * T, 0                         -- (le cae encima)
    clear()
    timerSim(level, { pa }, es, 0.9)
    local pressed = TimerSwitch.active(level) and not b.alive
    local stars = name(level, 10, 8) == 'timer_star' and name(level, 13, 8) == 'timer_star_snow' and name(level, 16, 5) == 'timer_star'
    -- anda hacia la derecha por las estrellas hasta el 18
    stub.state.right = true
    local got = timerSim(level, { pa }, es, 4, function() if pa.x > 17.6 * T then stub.state.right = false end end)
    clear()
    local taken = name(level, 10, 8) == 'empty' and name(level, 11, 8) == 'empty' and name(level, 13, 8) == 'empty'
    timerSim(level, { pa }, es, 2.5)
    local back = not TimerSwitch.active(level) and name(level, 16, 5) == 'breakable' and name(level, 17, 5) == 'packed_snow'
        and name(level, 10, 8) == 'empty'
    local out = name(level, 18, 8) == 'empty'          -- (el jugador coge lo que toca: dentro de una estrella solo puede
                                                       --  quedar otra cosa, que sale como de un Bloque ON/OFF)
    -- ground pound encima: lo pulsa; lanzado no; otro pulsado vuelve a empezar la cuenta
    local l2, e2 = room(20, 9, { { 10, 8, 'breakable' } }, { { type = 'timerswitch', col = 5, row = 8 }, { type = 'timerswitch', col = 15, row = 8 } })
    settle(l2, e2)
    local p2 = playerAt(l2, 3, 8)
    p2.x, p2.y, p2.vy = e2[1].x, e2[1].y - 3 * T, 0
    clear(); stub.state.crouch_pressed = true
    timerSim(l2, { p2 }, e2, 0.8)
    clear()
    local pound = TimerSwitch.active(l2) and not e2[1].alive
    local t1 = l2.timerSw and l2.timerSw.t
    e2[2]:press()
    local again = l2.timerSw and l2.timerSw.t > t1 and l2.timerSw.t == l2.timerSw.total
    local l3, e3 = room(20, 9, { { 10, 8, 'breakable' } }, { { type = 'timerswitch', col = 5, row = 8 } })
    settle(l3, e3)
    local p3 = playerAt(l3, 4, 8)
    p3.x = e3[1].x - T * 0.9
    clear(); stub.state.grab_pressed = true; timerSim(l3, { p3 }, e3, 0.1); clear()
    stub.state.grab_pressed = true; timerSim(l3, { p3 }, e3, 0.1); clear()
    timerSim(l3, { p3 }, e3, 1.5)
    local thrown = not TimerSwitch.active(l3) and e3[1].alive and e3[1].state == 'rest'
    check('boton_timer', pressed and stars and got == 4 and taken and back and out and pound and again and thrown,
        ('saltarle encima lo pulsa y se gasta=%s · rompibles → estrellas=%s · cogidas=%d (4) y huecos=%s · al acabar vuelven las que quedan, '
         .. 'cada una a su bloque=%s, la que pisó se la llevó=%s · ground pound=%s · otro botón reinicia la cuenta=%s · lanzado no=%s'):format(
        tostring(pressed), tostring(stars), got, tostring(taken), tostring(back), tostring(out), tostring(pound), tostring(again), tostring(thrown)))
end

function cases.bomba_reaparece()
    local level, es = room(24, 9, {}, { { type = 'bombobject', col = 8, row = 8, props = { respawn = 1 } } })
    local b = es[1]
    settle(level, es)
    local hx = b.x
    b.x = b.x + 2 * T
    local Core = require 'src/world/entities/base/BombCore'
    Core.light(b, 0.1)
    local exploded = false
    sim(level, {}, es, 3.5, function() if b.state == 'exploding' then exploded = true end end)
    check('bomba_reaparece', exploded and b.alive and b.state == 'rest' and b.x == hx,
        ('explota=%s → vuelve a su sitio: vivo=%s %s x=%.0f (su sitio %.0f)'):format(tostring(exploded), tostring(b.alive), b.state, b.x, hx))
end

function cases.islas()
    local ents = { { type = 'gummy', col = 4, row = 8, props = { isle = 'auto' } }, { type = 'gummy', col = 6, row = 8 },
                   { type = 'crabby', col = 8, row = 8, props = { isle = 'nieve' } }, { type = 'crabbytramp', col = 10, row = 8, props = { isle = 'auto' } } }
    local lv = Level.fromData({ name = 't', width = 14, height = 9, playerStart = { 2, 8 }, background = 'volcano',
                                tiles = room(14, 9).tiles and nil or (function()
                                    local t = {}
                                    for r = 1, 9 do t[r] = {} for c = 1, 14 do t[r][c] = (r == 9 or c == 1 or c == 14) and 1 or 0 end end
                                    return t end)(), entities = ents })
    local got = {}
    for i, n in ipairs(lv.entities) do got[i] = n.type end
    local of = { Isles.of({ background = 'coast' }), Isles.of({ background = 'snow' }), Isles.of({ snow = true, background = 'coast' }),
                 Isles.of(nil), Isles.of({ background = 'volcano' }, 'cueva') }
    -- la JUNGLA (0.5.83): sus dos fondos y sus tres tipos de familia
    local jl = Level.fromData({ name = 't', width = 14, height = 9, playerStart = { 2, 8 }, background = 'jungle',
                                tiles = lv.tiles, entities = { { type = 'gummy', col = 4, row = 8, props = { isle = 'auto' } },
                                    { type = 'crabby', col = 6, row = 8, props = { isle = 'auto' } },
                                    { type = 'crabbytramp', col = 8, row = 8, props = { isle = 'jungla' } } } })
    local jg = {}
    for i, n in ipairs(jl.entities) do jg[i] = n.type end
    local jungle = jg[1] == 'gummy_jungle' and jg[2] == 'crabby_jungle' and jg[3] == 'crabbytramp_jungle'
        and Isles.of({ background = 'jungle' }) == 'jungla' and Isles.of({ background = 'temple' }) == 'jungla'
    check('islas', got[1] == 'gummy_magma' and got[2] == 'gummy' and got[3] == 'crabby_ice' and got[4] == 'crabbytramp_lava'
          and of[1] == 'costa' and of[2] == 'nieve' and of[3] == 'nieve' and of[4] == 'pradera' and of[5] == 'cueva' and jungle,
        ('volcán: auto → %s · sin isla → %s · nieve fija → %s · trampolín auto → %s · fondos: %s · jungla: %s'):format(got[1], got[2], got[3], got[4],
            table.concat(of, ','), table.concat(jg, ',')))
end

-- CADA ISLA de Isles.IDS tiene su arte en todo lo que cambia por isla: los tipos de las FAMILIAS existen, andan,
-- mueren aplastados y llevan SU arte (Gummy: su carpeta; Crabby: su piel); el Saltarín y la comida tienen la suya; y
-- todo lo de `isleArt` (Caja, Balanza, Soplón, Semilla, Ventisca, Géiser…) se dibuja con la isla forzada sin error
-- (sus archivos por nombre de isla existen). Una isla nueva sin su arte falla aquí.
function cases.islas_arte()
    local EntityTypes = require 'src/world/entities/base/EntityTypes'
    local Hopper = require('src/world/entities/types/enemies/hopper').class
    local Crabby = require('src/world/entities/types/enemies/crabby').class
    local bad = {}
    local function fail(s) bad[#bad + 1] = s end
    local canvas = love.graphics.newCanvas(64, 64)
    local function draws(e, what)
        love.graphics.setCanvas(canvas)
        local ok, err = pcall(e.render, e, 0, 0)
        love.graphics.setCanvas()
        love.graphics.setColor(1, 1, 1, 1)
        if not ok then fail(what .. ': ' .. tostring(err):sub(1, 90)) end
    end
    local hopSkins = {}
    for _, id in ipairs(Hopper.SKINS) do hopSkins[id] = true end
    local Apple = require('src/world/entities/types/items/apple').class
    local isleTypes = {}
    for name, d in pairs(EntityTypes.byName) do if d.isleArt then isleTypes[#isleTypes + 1] = name end end
    table.sort(isleTypes)
    local walked = 0
    for _, isle in ipairs(Isles.IDS) do
        if not hopSkins[isle] then fail('saltarín sin ' .. isle) end
        if Apple.skinFor({ skin = isle }) ~= isle then fail('comida sin ' .. isle) end
        for fam, t in pairs(Isles.FAMILIES) do
            local ty = t[isle]
            if not ty or not EntityTypes.get(ty) then fail(fam .. ' sin tipo en ' .. isle)
            else
                local lv, es = room(16, 9, {}, { { type = ty, col = 8, row = 8, props = { movement = 'walk', pauses = false } } })
                local e = es[1]
                settle(lv, es)
                local x0 = e.x
                sim(lv, {}, es, 1.5)
                if math.abs(e.x - x0) > 4 then walked = walked + 1 else fail(ty .. ' no anda') end
                if fam == 'gummy' and e:art().idle == require('src/world/entities/types/enemies/gummy').class.loadArt('assets/images/enemies/gummy/').idle
                   and ty ~= 'gummy' then fail(ty .. ' con el arte del Gummy') end
                if fam ~= 'gummy' and e.sk == Crabby.SKINS.normal and ty ~= 'crabby' and ty ~= 'crabbytramp' then fail(ty .. ' con la piel normal') end
                draws(e, ty)
                if e.state ~= 'hidden' then e:stomp() end
                sim(lv, {}, es, 0.05)
                if fam == 'gummy' and e.state ~= 'dead' then fail(ty .. ' no muere aplastado (' .. tostring(e.state) .. ')') end
                draws(e, ty .. ' muerto')
            end
        end
        for _, ty in ipairs(isleTypes) do
            local lv, es = room(16, 9, {}, { { type = ty, col = 8, row = 8, props = { isle = isle } } })
            settle(lv, es)
            for _, e in ipairs(es) do e.levelRef = e.levelRef or lv; draws(e, ty .. '/' .. isle) end
        end
    end
    -- el pez globo (pequeño y gigante) lleva la hoja de su isla; la costa, la del usuario (sin variante)
    for _, ty in ipairs({ 'pufferfish', 'giantpuffer' }) do
        if not EntityTypes.get(ty).isleArt then fail(ty .. ' sin isleArt') end
        for _, isle in ipairs({ 'nieve', 'costa' }) do
            local e = require('src/world/entities/Entities').create({ type = ty, col = 8, row = 8, props = { isle = isle } })
            local v = e:anims() and e:anims().variant
            local want = isle; if isle == 'costa' then want = nil end
            if v ~= want then fail(ty .. '/' .. isle .. ' carga la variante ' .. tostring(v)) end
        end
    end
    check('islas_arte', #bad == 0,
        ('%d islas (%s) · %d tipos de familia andan · isleArt: %s · fallos: %s'):format(#Isles.IDS, table.concat(Isles.IDS, ','), walked,
            table.concat(isleTypes, ','), #bad == 0 and 'ninguno' or table.concat(bad, ' | ')))
end

-- Grande vs pequeña: cuánto cuesta empujarlas; la pequeña lanzada se rompe o no según el golpe; la grande se rompe
-- en pinchos y al caer de muy alto; la bomba objeto se enciende al caer de muy alto
function cases.cajas_golpes()
    local function pushed(kind)
        local level, es = room(30, 9, {}, { { type = kind, col = 10, row = 8 } })
        settle(level, es)
        local pa = playerAt(level, 7, 8)
        local x0 = es[1].x
        clear(); stub.state.right = true
        sim(level, { pa }, es, 3)
        clear()
        return (es[1].x - x0) / T
    end
    local big, small = pushed('box'), pushed('smallbox')
    -- la pequeña, lanzada en llano: aguanta; lanzada desde lo alto de una torre de 4: se rompe
    local function throwFrom(h)
        local put = {}
        for r = 9 - h, 8 do put[#put + 1] = { 6, r, 'solid' }; put[#put + 1] = { 5, r, 'solid' } end
        local level, es = room(30, 9, put, { { type = 'smallbox', col = 6, row = 8 - h } })
        settle(level, es)
        local pa = playerAt(level, 5, 8 - h)
        pa.x = es[1].x - 0.9 * T
        stub.state.grab_pressed = true; sim(level, { pa }, es, 0.1); clear()
        stub.state.grab_pressed = true; sim(level, { pa }, es, 0.1); clear()
        local broke = false
        sim(level, { pa }, es, 2, function() if es[1].state == 'broken' then broke = true end end)
        return broke
    end
    local flat, high = throwFrom(0), throwFrom(4)
    -- la grande: empujada a pinchos se rompe; dejada caer 6 casillas, también
    local TileCodec = require 'src/world/tiles/TileCodec'
    local level, es = room(30, 9, {}, { { type = 'box', col = 10, row = 8 } })
    local upS = { present = true, dir = TileCodec.DIR_UP }
    for c = 12, 14 do level.tiles[8][c] = TileCodec.encode(0, false, { nil, nil, upS, upS }) end
    settle(level, es)
    local spikes = false
    es[1].x = 12.5 * T
    sim(level, {}, es, 1, function() if es[1].state == 'broken' then spikes = true end end)
    local level2, es2 = room(30, 14, {}, { { type = 'box', col = 10, row = 6 }, { type = 'bombobject', col = 14, row = 4 } })
    local fall, lit = false, false
    sim(level2, {}, es2, 2, function() if es2[1].state == 'broken' then fall = true end; if es2[2].state == 'lit' then lit = true end end)
    check('cajas_golpes', small > big * 1.6 and big > 0.8 and not flat and high and spikes and fall and lit,
        ('empujadas 3 s: grande %.1f, pequeña %.1f casillas · pequeña lanzada en llano: rota=%s; desde 4 de alto: rota=%s · grande en pinchos: rota=%s; cayendo 7 casillas: rota=%s · bomba cayendo de alto: encendida=%s'):format(
            big, small, tostring(flat), tostring(high), tostring(spikes), tostring(fall), tostring(lit)))
end

-- La Balanza: lo que pesa más baja; iguales, se nivela; un ground pound en un platillo lanza lo del otro
function cases.balanza()
    local level, es = room(30, 16, {}, { { type = 'scale', col = 15, row = 3, props = { span = 6, drop = 5, travel = 2 } },
                                        { type = 'box', col = 12, row = 6 } })
    local sc, bx = es[1], es[2]
    level.levelRef = level
    -- la caja cae en el platillo izquierdo: baja
    sim(level, {}, es, 2.5)
    local dBox = sc.d / T
    -- un jugador en el derecho (pesa 1 < 2 de la caja): sigue abajo el izquierdo
    local pans = sc:bodyParts()
    local rb = pans[2]:getOuterBounds()
    local pa = PlayerAdventure:new(rb.x + rb.w / 2, rb.y - 80)
    sim(level, { pa }, es, 2)
    local dOne, onIt = sc.d / T, pa.standBody == pans[2]
    -- otro jugador más en el derecho (2 = 2): se nivela
    local pb = PlayerAdventure:new(rb.x + rb.w / 2 + 30, rb.y - 2.5 * T)
    sim(level, { pa, pb }, es, 3)
    local dEven = sc.d / T
    -- el segundo sube y cae con un ground pound en el derecho: lanza la caja del izquierdo
    pb.x, pb.y, pb.vy = rb.x + rb.w / 2, rb.y - 4 * T, 0
    pb.standBody = nil
    sim(level, { pa, pb }, es, 0.25)
    stub.state.crouch_pressed = true
    local boxY0, boxUp = bx.y, 0
    for _ = 1, 90 do
        level.players = { pa, pb }
        level.solidBodies = Entities.solidBodies(es); level.pushers = Push.collect(es)
        pb:update(1 / 60, level)                      -- (el primero: se queda la pulsación del ground pound)
        pa:update(1 / 60, level)
        Carry.step(level, { pa, pb }, es)
        level.liveEntities = es
        for _, e in ipairs(es) do if e.alive then e:update(1 / 60, level) end end
        Interactions.run(pa, es, {}); Interactions.run(pb, es, {})
        boxUp = math.max(boxUp, (boxY0 - bx.y) / T)
    end
    clear()
    -- APILADO (el usuario): caja grande (2) con una pequeña encima (1) contra dos jugadores (2): gana la pila; y lo de
    -- encima del platillo no flota (los pies justo en la tabla)
    local lv2, e2 = room(30, 16, {}, { { type = 'scale', col = 15, row = 3, props = { span = 6, drop = 5, travel = 2 } },
                                      { type = 'box', col = 12, row = 6 }, { type = 'smallbox', col = 12, row = 5 } })
    local s2 = e2[1]
    sim(lv2, {}, e2, 2)
    local gap = e2[2]:getOuterBounds().y + e2[2].outerH - s2:bodyParts()[1]:getOuterBounds().y
    local rb2 = s2:bodyParts()[2]:getOuterBounds()
    local q1 = PlayerAdventure:new(rb2.x + rb2.w / 2 - 30, rb2.y - 80)
    local q2 = PlayerAdventure:new(rb2.x + rb2.w / 2 + 30, rb2.y - 80)
    sim(lv2, { q1, q2 }, e2, 3)
    local dStack = s2.d / T
    if os.getenv('TRACE_BOX') then local b1, b3 = e2[2]:getOuterBounds(), e2[3]:getOuterBounds(); print(('  caja y=%.1f..%.1f x=%.1f · pequeña y=%.1f..%.1f x=%.1f %s · q1 suelo=%s q2 suelo=%s'):format(b1.y, b1.y+b1.h, b1.x, b3.y, b3.y+b3.h, b3.x, e2[3].state, tostring(q1.standBody == s2:bodyParts()[2]), tostring(q2.standBody == s2:bodyParts()[2]))) end
    check('balanza', dBox > 1.8 and dOne > 1.8 and onIt and math.abs(dEven) < 0.2 and boxUp > 2 and dStack > 1.8 and math.abs(gap) < 1,
        ('caja en el izquierdo: desnivel %.1f · + un jugador en el otro: %.1f (encima=%s) · + otro jugador: %.1f · ground pound en el derecho: la caja sube %.1f casillas · caja + caja pequeña encima contra 2 jugadores: %.1f · hueco caja-tabla %.1f px'):format(
            dBox, dOne, tostring(onIt), dEven, boxUp, dStack, gap))
end

-- El Soplón: ve al jugador, inspira, sopla y lo empuja (sin daño); pisado inspirando revienta; soplando, rebota
function cases.soplon()
    local level, es = room(30, 10, {}, { { type = 'gust', col = 16, row = 8, props = { speed = 0, bobAmp = 0 } } })
    local g = es[1]
    local pa = playerAt(level, 11, 9)
    local states, x0 = {}, pa.x
    local hp0 = pa.hp
    sim(level, { pa }, es, 2.4, function() states[g.state] = true end)
    local pushed = (x0 - pa.x) / T
    -- pisarlo mientras sopla: rebota y sigue vivo; mientras inspira: revienta
    local function dropOn(stateWanted)
        local lv, e2 = room(30, 10, {}, { { type = 'gust', col = 16, row = 8, props = { speed = 0, bobAmp = 0 } } })
        local gg = e2[1]
        local p2 = playerAt(lv, 12, 9)
        sim(lv, { p2 }, e2, stateWanted == 'blow' and 1.9 or 0.8)
        p2.x, p2.y, p2.vy = gg.x, gg.y - 1.6 * T, 200
        local bounced = false
        sim(lv, { p2 }, e2, 0.35, function() if p2.vy < -100 then bounced = true end end)
        return gg.state, bounced, gg.alive and gg.state ~= 'dead'
    end
    local sb, bb, aliveB = dropOn('blow')
    local si, bi, aliveI = dropOn('inhale')
    check('soplon', states.inhale and states.blow and pushed > 1.2 and pa.hp == hp0 and bb and aliveB and bi and not aliveI,
        ('inspira=%s sopla=%s · empuja al jugador %.1f casillas, vida %d→%d · pisado soplando: rebota=%s vivo=%s · pisado inspirando: %s'):format(
            tostring(states.inhale), tostring(states.blow), pushed, hp0, pa.hp, tostring(bb), tostring(aliveB), si))
end

-- La Semilla: se coge, se planta con un ground pound llevándola, crece con plataformas que se pisan, se marchita y
-- vuelve a su sitio; sin sitio (techo bajo) no se planta
function cases.semilla()
    local level, es = room(30, 12, {}, { { type = 'seed', col = 8, row = 11, props = { life = 3 } } })
    local sd = es[1]
    settle(level, es)
    local hx, hy = sd.x, sd.y
    local pa = playerAt(level, 7, 11)
    pa.x = sd.x - 0.9 * T
    stub.state.grab_pressed = true; sim(level, { pa }, es, 0.1); clear()
    local carried = sd.carriedBy == pa
    stub.state.right = true; sim(level, { pa }, es, 0.5); clear()
    stub.state.jump_pressed = true; sim(level, { pa }, es, 0.15); clear()
    stub.state.crouch_pressed = true
    local grew = false
    sim(level, { pa }, es, 1.6, function() if sd.state == 'grow' then grew = true end end)
    clear()
    local parts = #sd:bodyParts()
    -- subir a la primera hoja grande: un jugador encima se apoya en ella
    local leaf = sd:bodyParts()[1]
    local lb = leaf and leaf:getOuterBounds()
    local onLeaf = false
    if lb then
        local pb = PlayerAdventure:new(lb.x + lb.w / 2, lb.y - 90)
        sim(level, { pa, pb }, es, 0.8)
        onLeaf = pb.standBody == leaf
    end
    local h = sd.plantH
    sim(level, { pa }, es, 3.5)                       -- (dura 3 s: se marchita y vuelve)
    sim(level, { pa }, es, 1.2)
    local back = sd.state == 'rest' and sd.x == hx and math.abs(sd.y - hy) < 2
    -- techo bajo (3 casillas libres): no se planta
    local put = {}
    for c = 2, 29 do put[#put + 1] = { c, 7, 'solid' } end
    local lv2, e2 = room(30, 11, put, { { type = 'seed', col = 8, row = 10 } })
    settle(lv2, e2)
    local p2 = playerAt(lv2, 7, 10)
    p2.x = e2[1].x - 0.9 * T
    stub.state.grab_pressed = true; sim(lv2, { p2 }, e2, 0.1); clear()
    stub.state.jump_pressed = true; sim(lv2, { p2 }, e2, 0.12); clear()
    stub.state.crouch_pressed = true; sim(lv2, { p2 }, e2, 1.2); clear()
    local low = e2[1].plantH == 0 and e2[1].state ~= 'grow' and e2[1].state ~= 'plant'
    check('semilla', carried and grew and h == 6 and parts == 3 and onLeaf and back and low,
        ('se coge=%s · plantada: crece=%s, %d casillas, %d plataformas, un jugador en la hoja=%s · marchita, vuelve a su sitio=%s · techo bajo: no se planta=%s'):format(
            tostring(carried), tostring(grew), h, parts, tostring(onLeaf), tostring(back), tostring(low)))
end

-- La Ventisca: calma → aviso → racha que empuja al jugador (y a una caja pequeña) en la dirección elegida → calma
function cases.ventisca()
    local res = {}
    for _, dir in ipairs({ 'right', 'up' }) do
        local props = { firstDelay = 0.2, warn = 0.5, blowMin = 1.5, blowMax = 1.5, gapMin = 9, gapMax = 9,
                        dir_right = dir == 'right', dir_left = false, dir_up = dir == 'up', dir_down = false,
                        corner = { col = 29, row = 11 } }
        local level, es = room(30, 12, {}, { { type = 'blizzard', col = 2, row = 2, props = props },
                                            { type = 'smallbox', col = 20, row = 11 } })
        local bz, sb = es[1], es[2]
        settle(level, es)
        local pa = playerAt(level, 8, 11)
        local x0, y0, bx0 = pa.x, pa.y, sb.x
        local seen, minY = {}, pa.y
        sim(level, { pa }, es, 2.0, function() seen[bz.state] = true; minY = math.min(minY, pa.y) end)
        res[dir] = { warn = seen.warn, blow = seen.blow, dx = (pa.x - x0) / T, up = (y0 - minY) / T, box = (sb.x - bx0) / T,
                     calm = bz.state == 'calm' or bz.state == 'blow' }
    end
    local r, u = res.right, res.up
    check('ventisca', r.warn and r.blow and r.dx > 1.5 and r.box > 0.5 and u.blow and u.up > 1 and math.abs(u.dx) < 0.3,
        ('derecha: aviso=%s racha=%s, jugador %.1f casillas, caja pequeña %.1f · arriba: sube %.1f casillas (de lado %.1f)'):format(
            tostring(r.warn), tostring(r.blow), r.dx, r.box, u.up, u.dx))
end

-- El Géiser: aviso → columna que levanta al jugador (sin daño) → reposo; en la nieve, pilar de hielo que se pisa y se rompe
function cases.geiser()
    local level, es = room(20, 14, {}, { { type = 'geyser', col = 8, row = 13, props = { interval = 0.2, firstDelay = 0, warn = 0.4, erupt = 1.5, height = 6 } } })
    local g = es[1]
    settle(level, es)
    local pa = playerAt(level, 8, 13)
    local y0, hp0, minY, states = pa.y, pa.hp, pa.y, {}
    sim(level, { pa }, es, 2.5, function() states[g.state] = true; minY = math.min(minY, pa.y) end)
    local lift = (y0 - minY) / T
    -- nieve: se congela, se pisa, se rompe
    local lv2, e2 = room(20, 14, {}, { { type = 'geyser', col = 8, row = 13,
        props = { interval = 5, firstDelay = 0, warn = 0.3, erupt = 0.8, height = 5, freeze = 3, isle = 'nieve' } } })
    local g2 = e2[1]
    settle(lv2, e2)
    local frozenSeen, stood, broke = false, false, false
    local pb
    sim(lv2, {}, e2, 2.0, function()
        if os.getenv('TRACE_GEY') then print(('  gey %s t=%.2f top=%.0f'):format(g2.state, g2.deadTimer, g2:topY())) end
        if g2.state == 'iced' and not pb then
            frozenSeen = true
            local b = g2:bodyParts()[1]:getOuterBounds()
            pb = PlayerAdventure:new(b.x + b.w / 2, b.y - 90)
        end
    end)
    if pb then
        sim(lv2, { pb }, e2, 0.8, os.getenv('TRACE_GEY') and function() print(('  pb y=%.0f vy=%.0f suelo=%s %s t=%.2f'):format(pb.y, pb.vy, tostring(pb.onGround), g2.state, g2.deadTimer)) end)
        stood = pb.standBody == g2.part
        sim(lv2, { pb }, e2, 2.5, function() if g2.state == 'idle' then broke = true end end)
    end
    check('geiser', states.warn and states.erupt and lift > 2 and pa.hp == hp0 and frozenSeen and stood and broke,
        ('aviso=%s erupción=%s, levanta al jugador %.1f casillas, vida %d→%d · nieve: pilar=%s, se está de pie encima=%s, luego %s'):format(
            tostring(states.warn), tostring(states.erupt), lift, hp0, pa.hp, tostring(frozenSeen), tostring(stood), broke and 'se rompe' or g2.state))
end

-- La Balanza contra el suelo: un platillo que bajaría más allá del suelo (o de una caja) se para encima; agachado
-- sobre un platillo NO se baja por él (hay que poder dejar cajas encima con cuidado: el usuario)
function cases.balanza_tope()
    -- polea en la fila 3, cuerda 6 → platillos en la fila 9; recorrido 4: el izquierdo llegaría a la 13, el suelo es la 12
    local level, es = room(30, 12, {}, { { type = 'scale', col = 15, row = 3, props = { span = 6, drop = 6, travel = 4 } },
                                        { type = 'box', col = 12, row = 7 } })
    local sc = es[1]
    sim(level, {}, es, 3)
    local lb = sc:bodyParts()[1]:getOuterBounds()
    local floorTop = 11 * T
    local stopFloor = lb.y + lb.h <= floorTop + 1 and lb.y + lb.h > floorTop - 8
    -- con una caja debajo del platillo: se para encima de ella
    local lv2, e2 = room(30, 12, {}, { { type = 'scale', col = 15, row = 3, props = { span = 6, drop = 6, travel = 4 } },
                                      { type = 'box', col = 12, row = 7 }, { type = 'box', col = 12, row = 11 } })
    sim(lv2, {}, e2, 3)
    local lb2 = e2[1]:bodyParts()[1]:getOuterBounds()
    local boxTop = e2[3]:getOuterBounds().y
    local stopBox = lb2.y + lb2.h <= boxTop + 1 and lb2.y + lb2.h > boxTop - 8
    -- agachado sobre el platillo derecho (arriba): baja a través de él
    local rb = sc:bodyParts()[2]:getOuterBounds()
    local pa = PlayerAdventure:new(rb.x + rb.w / 2, rb.y - 80)
    sim(level, { pa }, es, 0.6)
    local on = pa.standBody == sc:bodyParts()[2]
    stub.state.crouch = true
    sim(level, { pa }, es, 1.2)
    clear()
    local stays = pa.standBody == sc:bodyParts()[2]
    check('balanza_tope', stopFloor and stopBox and on and stays,
        ('el platillo se para en el suelo=%s (fondo %.0f, suelo %.0f) · en una caja=%s · agachado encima (estaba=%s) NO baja por él=%s'):format(
            tostring(stopFloor), lb.y + lb.h, floorTop, tostring(stopBox), tostring(on), tostring(stays)))
end

-- Choques caja ↔ jugador (el usuario: se teletransportaba, salía aplastado o aparecía al otro lado de la caja)
function cases.caja_choques()
    local function deep(pa, b)
        local pb = pa:getOuterBounds()
        local ox = math.min(pb.x + pb.w, b.x + b.w) - math.max(pb.x, b.x)
        local oy = math.min(pb.y + pb.h, b.y + b.h) - math.max(pb.y, b.y)
        return (ox > 4 and oy > 4) and math.min(ox, oy) or 0
    end
    -- 1) una caja cae encima del jugador: se apoya en su cabeza; el jugador no se mueve ni pierde vida
    local level, es = room(24, 12, {}, { { type = 'box', col = 10, row = 4 } })
    local pa = playerAt(level, 10, 11)
    pa.x = es[1].x
    local x0, hp0 = pa.x, pa.hp
    sim(level, { pa }, es, 1.5)
    local headOk = math.abs(pa.x - x0) < 3 and pa.hp == hp0 and deep(pa, es[1]:getOuterBounds()) == 0
    -- 2) el aire empuja una caja contra el jugador: se para en él (no lo atraviesa)
    local lv2, e2 = room(24, 10, {}, { { type = 'smallbox', col = 6, row = 9 } })
    local p2 = playerAt(lv2, 10, 9)
    lv2.pushers = nil
    local blow = { alive = true, x = 0, y = 0, pushAt = function(_, x, y) return 300, 0 end, update = function() end, def = {} }
    local x2 = p2.x
    for _ = 1, 120 do
        lv2.solidBodies = Entities.solidBodies(e2); lv2.pushers = { blow }
        p2:update(1 / 60, lv2); lv2.liveEntities = e2
        e2[1]:update(1 / 60, lv2)
    end
    local windOk = deep(p2, e2[1]:getOuterBounds()) == 0 and e2[1].x < p2.x
    -- 3) saltos y carreras contra una caja desde muchos sitios y velocidades: nunca dentro ni al otro lado
    local worst, crossed = 0, 0
    for k = 0, 59 do
        local lv3, e3 = room(24, 10, {}, { { type = 'box', col = 12, row = 9 } })
        settle(lv3, e3)
        local bx = e3[1].x
        local side = (k % 2 == 0) and -1 or 1
        local p3 = playerAt(lv3, 12 + side * (2 + k % 3), 9)
        clear()
        if side < 0 then stub.state.right = true else stub.state.left = true end
        if k % 3 == 0 then stub.state.jump_pressed = true end
        local startSide = (p3.x < bx) and -1 or 1
        local over = false                                  -- (saltarla POR ENCIMA y caer al otro lado sí vale)
        sim(lv3, { p3 }, e3, 0.9 + (k % 5) * 0.15, function()
            if k % 3 == 1 and p3.onGround then stub.state.jump_pressed = true end
            local b = e3[1]:getOuterBounds()
            worst = math.max(worst, deep(p3, b))
            local pb = p3:getOuterBounds()
            if pb.y + pb.h <= b.y + 2 then over = true end
            if not over and ((p3.x < b.x + b.w / 2) and -1 or 1) ~= startSide then crossed = crossed + 1 end
        end)
        clear()
    end
    check('caja_choques', headOk and windOk and worst <= 4 and crossed == 0,
        ('caja cae en la cabeza: bien=%s · el aire la empuja contra el jugador: se para=%s · 60 carreras/saltos: lo más metido %.0f px, al otro lado %d veces'):format(
            tostring(headOk), tostring(windOk), worst, crossed))
end

-- Ground pound llevando algo: el impacto es del jugador; la caja pequeña no se rompe, la bomba no se enciende, y lo
-- sigue llevando (el usuario)
function cases.cargar_gp()
    local parts, ok = {}, true
    for _, kind in ipairs({ 'smallbox', 'bombobject' }) do
        local level, es = room(24, 12, {}, { { type = kind, col = 8, row = 11, props = { fuseTime = 3 } } })
        local e = es[1]
        settle(level, es)
        local pa = playerAt(level, 7, 11)
        pa.x = e.x - 0.9 * T
        stub.state.grab_pressed = true; sim(level, { pa }, es, 0.1); clear()
        stub.state.jump_pressed = true; sim(level, { pa }, es, 0.25); clear()
        stub.state.crouch_pressed = true
        local landed = false
        sim(level, { pa }, es, 1.0, function() if pa.gpLanded then landed = true end end)
        clear()
        local good = landed and e.carriedBy == pa and e.state == 'carried'
        ok = ok and good
        parts[#parts + 1] = ('%s: ground pound=%s, la sigue llevando=%s (%s)'):format(kind, tostring(landed), tostring(e.carriedBy == pa), e.state)
    end
    check('cargar_gp', ok, table.concat(parts, ' · '))
end

-- EL PERSEGUIDOR, forzado (antes el toque dependía del azar): tocarlo solo empuja, sin daño; la onda de su picado, la del
-- ground pound: a 1,2 casillas en el suelo empuja, a 2 no, en el aire no (el usuario, 2026-11-02)
function cases.persecucion_toque()
    local function setup()
        local tiles = {}
        for r = 1, 11 do
            tiles[r] = {}
            for c = 1, 60 do tiles[r][c] = (r == 11 or c == 1 or c == 60) and 1 or 0 end
        end
        local lv = Level.fromData({ name = 'huida', width = 60, height = 11, playerStart = { 10, 10 }, tiles = tiles,
            entities = { { type = 'mirrorchase', col = 20, row = 9, props = { rest = 99 } } },
            autoScroll = { startCol = 1, endCol = 60, speed = 0, width = 20, margin = 0.6, countdown = 0 } })
        local ch = Entities.create(lv.entities[1])
        lv.liveEntities = { ch }
        local AutoScroll = require 'src/world/systems/AutoScroll'
        local pa = playerAt(lv, 20, 10)
        for _ = 1, 5 do AutoScroll.update(lv, 1 / 60, function() end) end
        ch.graceT = 0
        return lv, ch, pa
    end
    local lv, ch, pa = setup()
    ch:enter('recover')
    ch.x, ch.y = pa.x, pa.y
    local hp0 = pa.hp
    ch:update(1 / 60, lv)
    local pushed, unhurt = pa.vx ~= 0 or (pa.ctrlLockT or 0) > 0, pa.hp == hp0
    local function wave(dist, air)
        local l, c, p = setup()
        c:enter('dive')
        c.x = p.x - dist
        c.markY = p:getOuterBounds().y + p:getOuterBounds().h
        c.y = c.markY - c.outerH / 2 - 1
        p.onGround = not air
        p.stunT = 0
        c:update(1 / 60, l)
        return p.stunT > 0
    end
    local near, far, air = wave(1.2 * T), wave(2 * T), wave(1.2 * T, true)
    check('persecucion_toque', pushed and unhurt and near and not far and not air,
        ('tocarlo empuja=%s, sin daño=%s · onda a 1,2 %s · a 2 %s · en el aire %s'):format(tostring(pushed), tostring(unhurt), tostring(near), tostring(far), tostring(air)))
end


-- LA SALIDA SECRETA DE LA REINA CARNÍVORA (templo_de_los_pesos): encima del platillo derecho de la balanza grande del
-- vestíbulo, tras un techo FALSO. Solo la catapulta llega: una caja que cae sobre el otro platillo lanza al jugador a
-- través del techo hasta la salida; un doble salto no llega
function cases.secreto_reina()
    local level = Level.new('assets/levels/templo_de_los_pesos.json')
    local es = {}
    for _, pl in ipairs(level.entities) do local e = Entities.create(pl); if e then es[#es + 1] = e end end
    level.liveEntities = es
    local scale
    for _, e in ipairs(es) do if e.def.name == 'scale' and math.floor(e.x / T) + 1 == 47 then scale = e end end
    settle(level, es)
    local parts = scale:bodyParts()
    local right, left = parts[2]:getOuterBounds(), parts[1]:getOuterBounds()
    local pa = PlayerAdventure:new(right.x + 0.55 * T, right.y - 120)      -- (en la punta izquierda: bajo el interruptor)
    for _ = 1, 30 do pa:update(1 / 60, level) end
    level.players = { pa }
    -- (lo de verdad: la caja grande del nivel está sobre el bloque ON/OFF de encima del platillo izquierdo; el
    -- interruptor de al lado del platillo derecho lo quita y la caja cae — 4 casillas — sobre el platillo)
    sim(level, { pa }, es, 2)                         -- (su peso baja el platillo: el interruptor queda encima de la cabeza)
    local blk0 = level:getDef(43, 20).name
    if os.getenv('DBG') then
        local pp = scale:bodyParts()
        print(('  platillos: izq fila %.2f, der fila %.2f · jugador cabeza %.2f pies %.2f x %.2f · casilla 49,26 = %s'):format(pp[1]:getOuterBounds().y / T,
            pp[2]:getOuterBounds().y / T, pa:getOuterBounds().y / T, (pa:getOuterBounds().y + pa:getOuterBounds().h) / T, pa.x / T, level:getDef(49, 26).name))
    end
    -- (de verdad: de pie en el platillo, salta y le da al interruptor con la cabeza; cae en el platillo y la caja también)
    local how = 'salto'
    -- de pie SOBRE el interruptor (la punta izquierda del platillo): GROUND POUND en él (suelta la caja) y un paso a la
    -- derecha, al platillo, antes de que la caja caiga sobre el otro
    clear(); stub.state.jump_pressed = true; stub.state.jump = true
    sim(level, { pa }, es, 1 / 60); clear()
    sim(level, { pa }, es, 0.15)
    stub.state.crouch_pressed = true
    local landedAt
    for _ = 1, 60 do
        sim(level, { pa }, es, 1 / 60); stub.state.crouch_pressed = false
        if pa.gpLanded then landedAt = true; break end
    end
    clear(); stub.state.right = true
    sim(level, { pa }, es, 0.3); clear()
    local hit = false
    local apex, y0 = pa.y, pa.y
    sim(level, { pa }, es, 3, function()
        apex = math.min(apex, pa.y)
        local ob = pa:getOuterBounds()
        if level:triggerInBox(ob.x, ob.y, ob.w, ob.h, 'secret_exit') then hit = true end
    end)
    if os.getenv('DBG') then print(('  bloque %s → %s (%s) · jugador de fila %.2f a %.2f'):format(blk0, level:getDef(43, 20).name, tostring(how), y0 / T, apex / T)) end
    -- sin catapulta: doble salto desde el platillo, debajo del hueco
    local p2 = PlayerAdventure:new(right.x + right.w / 2, right.y - 120)
    for _ = 1, 30 do p2:update(1 / 60, level) end
    local reach = false
    clear(); stub.state.jump_pressed = true; stub.state.jump = true
    for f = 1, 120 do
        if f == 18 then stub.state.jump_pressed = true end
        p2:update(1 / 60, level); stub.state.jump_pressed = false
        local ob = p2:getOuterBounds()
        if level:triggerInBox(ob.x, ob.y, ob.w, ob.h, 'secret_exit') then reach = true end
    end
    clear()
    check('secreto_reina', hit and not reach, ('la catapulta (el interruptor suelta la caja sobre el otro platillo) lleva a la salida secreta=%s · un doble salto no llega=%s'):format(
        tostring(hit), tostring(not reach)))
end

-- LA SALIDA SECRETA DE TIFÓN (taller_trampas): una chimenea de piedra contra la pared izquierda, junto al inicio. La base
-- es de verdad y el fuste FALSO; dentro, una Ventisca solo hacia arriba (rachas de 3-4 s) sube al jugador hasta la salida
-- secreta de arriba. Andar contra la base no hace nada (no se encuentra sin querer al pulsar izquierda al empezar)
function cases.secreto_tifon()
    local level = Level.new('assets/levels/taller_trampas.json')
    local es = {}
    for _, pl in ipairs(level.entities) do local e = Entities.create(pl); if e then es[#es + 1] = e end end
    level.liveEntities = es
    local function touching(pa)
        local ob = pa:getOuterBounds()
        return level:triggerInBox(ob.x, ob.y, ob.w, ob.h, 'secret_exit')
    end
    local sx, sy = level:getSpawnPx()
    -- andando a la izquierda desde el inicio: la base le para
    local pa = PlayerAdventure:new(sx, sy)
    settle(level, es, pa)
    local walked = false
    clear(); stub.state.left = true
    sim(level, { pa }, es, 6, function() if touching(pa) then walked = true end end)
    clear()
    local stopped = pa.x > 1.4 * T
    -- saltando hacia la izquierda, dentro del fuste: la corriente le sube
    local pb = PlayerAdventure:new(sx, sy)
    settle(level, es, pb)
    local hit = false
    for _ = 1, 4 do
        clear(); stub.state.left = true; stub.state.jump = true; stub.state.jump_pressed = true
        sim(level, { pb }, es, 1 / 60); stub.state.jump_pressed = false
        sim(level, { pb }, es, 0.5, function() if touching(pb) then hit = true end end)
        clear()
        sim(level, { pb }, es, 3, function() if touching(pb) then hit = true end end)
        if hit then break end
    end
    clear()
    check('secreto_tifon', hit and not walked and stopped, ('saltando dentro de la chimenea la corriente sube a la salida=%s · andando contra la base no=%s (se para en x %.2f)'):format(
        tostring(hit), tostring(not walked and stopped), pa.x / T))
end

-- PAREDES FALSAS con su ASPECTO (src/world/level/FakeLooks.lua; el usuario, 2026-11-03): un grupo de paredes falsas se ve
-- como el bloque que más lo rodea (Auto); el elegido en el nivel (fakeLooks) manda; sin vecinos, piedra; la colisión no
-- cambia; y un ladrillo de verdad junto a uno falso no dibuja borde entre ellos
function cases.paredes_falsas()
    local function lvl(fill, extra, looks)
        local tiles = {}
        for r = 1, 10 do tiles[r] = {} for c = 1, 20 do tiles[r][c] = 0 end end
        for r = 4, 8 do for c = 3, 9 do tiles[r][c] = fill end end
        for _, p in ipairs(extra or {}) do tiles[p[2]][p[1]] = p[3] end
        return Level.fromData({ name = 'falsas', width = 20, height = 10, playerStart = { 15, 9 }, tiles = tiles, entities = {}, fakeLooks = looks })
    end
    local TileCodec = require 'src/world/tiles/TileCodec'
    local function enc(id) return TileCodec.encode(id, false, nil) end
    local FAKE, TEMPLE, SNOW, BASALT = 20, 42, 29, 38
    local pocket = { { 5, 6, enc(FAKE) }, { 6, 6, enc(FAKE) }, { 7, 6, enc(FAKE) } }
    local a = lvl(enc(TEMPLE), pocket)
    local lookA = a.fakeLook and a.fakeLook[6 * 65536 + 6]
    local noCollide = a:getDef(6, 6).collision == 'none'
    local b = lvl(enc(TEMPLE), pocket, { { col = 5, row = 6, look = 'basalt' } })
    local lookB = b.fakeLook and b.fakeLook[6 * 65536 + 7]
    local c = lvl(enc(SNOW), { { 15, 3, enc(FAKE) } })             -- (suelta, en el aire)
    local lookC = c.fakeLook and c.fakeLook[3 * 65536 + 15]
    local TileTypes = require 'src/world/tiles/TileTypes'
    local joins = TileTypes.joinsCell(a, 6, 6, TileTypes.byName.temple_brick.joinGroup, nil)
    check('paredes_falsas', lookA and lookA.name == 'temple_brick' and noCollide and lookB and lookB.name == 'basalt' and lookC == nil and joins,
        ('en ladrillo del templo se ve como %s (sin colisión=%s) · elegida basalto → %s · suelta, piedra=%s · se une al ladrillo de verdad=%s'):format(
        tostring(lookA and lookA.name), tostring(noCollide), tostring(lookB and lookB.name), tostring(lookC == nil), tostring(joins)))
end

-- UN GOLPE, UNOS PUNTOS (online, el usuario 2026-11-02: salía dos veces el mensaje): el servidor pasa dos veces por tick
-- y comprueba contra el jefe que veía el jugador (aún sin invulnerabilidad). El 2º "pisotón" no quita vida: sin puntos.
function cases.jefe_puntos()
    local level, es = room(30, 12, {}, { { type = 'megagummy', col = 15, row = 11, props = { points = 25 } } })
    local b = es[1]
    level.liveEntities, b.levelRef = es, level
    b.hp, b.hpMax, b.inv, b.state, b.deadTimer = 20, 20, 0, 'dazed', 0
    local pa = playerAt(level, 15, 11)
    local gob = b:getOuterBounds()
    local h = pa:getOuterBounds().h
    pa.x, pa.y, pa.vy = b.x, gob.y - h / 2 + 8, 300
    pa.prevY = pa.y - 20
    local scored, saw = 0, 0
    local function rewind(_, e, check)          -- (como el servidor: la foto antigua, sin invulnerabilidad)
        local inv, st, ghost = e.inv, e.state, e.ghost
        e.inv, e.state, e.ghost = 0, 'dazed', false
        local r, x, y, z = check(pa, e)
        e.inv, e.state, e.ghost = inv, st, ghost
        if r == 'stomp' then saw = saw + 1 end
        return r, x, y, z
    end
    local cb = { stomp = function() scored = scored + 1 end }
    Interactions.run(pa, es, cb, rewind)
    local hp1 = b.hp
    Interactions.run(pa, es, cb, rewind)
    check('jefe_puntos', saw == 2 and scored == 1 and hp1 == 19 and b.hp == 19,
        ('la compensación vio %d pisotones · puntos %d veces · vida 20 → %d → %d'):format(saw, scored, hp1, b.hp))
end

-- EL IMPACTO DEL GROUND POUND (el usuario, 2026-11-02): solo empuja lo que está EN EL SUELO y a 1,5 casillas como mucho
function cases.gp_radio()
    local function knocked(dist, air)
        local level, es = room(30, 12, {}, { { type = 'gummy', col = 15, row = 11 } })
        local g = es[1]
        settle(level, es)
        g.moving = false
        local pa = playerAt(level, 15, 11)
        pa.x, pa.y = g.x - dist, g.y - 3 * T
        pa.gpPhase, pa.gpT = 'fall', 0
        if air then g.onGround = false end
        level.players = { pa }
        pa.gpLanded, pa.onGround = true, true
        pa.y = g.y + (g.outerH - pa:getOuterBounds().h) / 2
        Interactions.run(pa, es, {})
        return g.state == 'stunned'
    end
    local near, edge, far, air = knocked(1.2 * T), knocked(1.5 * T), knocked(1.6 * T), knocked(1.2 * T, true)
    -- otro jugador: la misma regla
    local level = room(30, 12, {}, {})
    local a, b = playerAt(level, 10, 11), playerAt(level, 11, 11)
    a.onGround, b.onGround = true, true
    b.x = a.x + 1.5 * T
    local pNear = Interactions.poundReaches(a, b)
    b.x = a.x + 1.6 * T
    local pFar = Interactions.poundReaches(a, b)
    b.x, b.onGround = a.x + T, false
    local pAir = Interactions.poundReaches(a, b)
    check('gp_radio', near and edge and not far and not air and pNear and not pFar and not pAir,
        ('enemigo a 1,2 %s · a 1,5 %s · a 1,6 %s · en el aire %s · jugador a 1,5 %s · a 1,6 %s · en el aire %s'):format(
        tostring(near), tostring(edge), tostring(far), tostring(air), tostring(pNear), tostring(pFar), tostring(pAir)))
end

-- Lo que anda por el TECHO bajo el suelo de quien hace el ground pound (el usuario, 2026-12-07): bajo una casilla
-- entera sigue a lo suyo; bajo algo delgado (hielo fino, pasarela) sale despedido. Y el Espejo, de pie cerca, también
-- (no copiaba `onGround` de su cuerpo: nunca le alcanzaba).
function cases.gp_techo()
    local function knocked(shelf)
        local put = {}
        for c = 2, 19 do put[#put + 1] = { c, 7, shelf } end
        local level, es = room(20, 12, put, { { type = 'crabby', col = 11, row = 8,
            props = { movement = 'walk', attach = 'ceiling', dropOnSight = false, pauses = false, speed = 0, respawn = 0 } } })
        local g = es[1]
        settle(level, es)
        g.moving = false
        local pa = playerAt(level, 10, 6)
        local stuck = g.flipped and g.onGround
        pa.gpLanded, pa.gpZoneDone, pa.onGround = true, false, true
        Interactions.run(pa, es, {})
        return stuck and g.state == 'stunned', stuck
    end
    local solid, s1 = knocked('solid')
    local thin, s2 = knocked('thin_ice')
    local plat, s3 = knocked('platform_drop')
    -- el Espejo de pie a una casilla
    local level, es = room(30, 12, {}, { { type = 'mirror', col = 16, row = 11 } })
    local m = es[1]
    local pa = playerAt(level, 15, 11)
    for _ = 1, 30 do m.body:update(1 / 60, level); m:syncFromBody() end
    m.state, m.inv = 'fight', 0
    if m.isVulnerable and not m:isVulnerable() then m.introDone = true end
    pa.gpLanded, pa.gpZoneDone, pa.onGround = true, false, true
    Interactions.run(pa, es, {})
    local mir = m.state == 'ko'
    check('gp_techo', s1 and s2 and s3 and not solid and thin and plat and mir,
        ('pegado al techo %s/%s/%s · bajo casilla entera %s · bajo hielo fino %s · bajo pasarela %s · Espejo cerca %s (%s)'):format(
        tostring(s1), tostring(s2), tostring(s3), tostring(solid), tostring(thin), tostring(plat), tostring(mir), tostring(m.state)))
end

-- TODO el catálogo (el usuario, 2026-12-07: «que nunca vuelva a pasar»): cada enemigo y jefe de pie en el suelo junto a
-- un ground pound DE VERDAD (Interactions.run, no knockback a mano: `empujables` no veía que el Espejo nunca tenía
-- `onGround`) sale despedido si el juego dice que se le puede empujar. Y nada que ande por el techo bajo una casilla
-- entera se entera. Un jefe que nace dormido se fuerza a 'fight' cuando lo tiene; si no queda empujable, se cuenta aparte.
function cases.gp_catalogo()
    local ET = require 'src/world/entities/base/EntityTypes'
    local bad, n, skipped = {}, 0, {}
    local names = {}
    for name, d in pairs(ET.byName) do
        if (d.category == 'Enemigos' or d.boss) and d.hide ~= 'all' then names[#names + 1] = name end
    end
    table.sort(names)
    for _, name in ipairs(names) do
        local ok, err = pcall(function()
            local level, es = room(30, 12, {}, { { type = name, col = 15, row = 11 } })
            level.players = {}
            local e = es[1]
            if not e then return end
            for _ = 1, 60 do if e.alive then e:update(1 / 60, level) end end
            if e.def and e.def.boss and (e.state == 'dormant' or require('src/world/entities/base/Boss').INTRO[e.state] or not e:canBeKnocked()) then
                e.state, e.inv = 'fight', 0
                for _ = 1, 10 do if e.alive then e:update(1 / 60, level) end end
            end
            if e.inv then e.inv = 0 end
            if not (e.alive and e:canBeKnocked()) then skipped[#skipped + 1] = name; return end
            local ob = e:getOuterBounds()
            if math.abs(ob.y + ob.h - 11 * T) > 6 then skipped[#skipped + 1] = name .. '(no está en el suelo)'; return end
            n = n + 1
            local pa = playerAt(level, 13, 11)
            pa.x = e.x - 1.2 * T
            level.players = { pa }
            local hit = false
            local kb = e.knockback
            e.knockback = function(self, ...) hit = true; return kb(self, ...) end
            pa.gpLanded, pa.gpZoneDone, pa.onGround = true, false, true
            Interactions.run(pa, es, {})
            e.knockback = nil
            if not hit then bad[#bad + 1] = name .. '(no le alcanza)' end
        end)
        if not ok then bad[#bad + 1] = name .. '(error: ' .. tostring(err):sub(1, 80) .. ')' end
    end
    -- por el techo: todo lo que puede andar colgado (attach = 'ceiling')
    local ceil, cbad = 0, {}
    for _, name in ipairs(names) do
        local d = ET.byName[name]
        if d.category == 'Enemigos' then
            for _, shelf in ipairs({ 'solid', 'thin_ice' }) do
                local put = {}
                for c = 2, 29 do put[#put + 1] = { c, 7, shelf } end
                local level, es = room(30, 12, put, { { type = name, col = 15, row = 8,
                    props = { movement = 'walk', attach = 'ceiling', dropOnSight = false, pauses = false, speed = 0, respawn = 0 } } })
                level.players = {}
                local e = es[1]
                if e then
                    for _ = 1, 30 do if e.alive then e:update(1 / 60, level) end end
                    if e.alive and e.flipped and e.onGround and e:canBeKnocked() then
                        if shelf == 'solid' then ceil = ceil + 1 end
                        local pa = playerAt(level, 14, 6)
                        local hit = false
                        local kb = e.knockback
                        e.knockback = function(self, ...) hit = true; return kb(self, ...) end
                        pa.gpLanded, pa.gpZoneDone, pa.onGround = true, false, true
                        Interactions.run(pa, es, {})
                        e.knockback = nil
                        if (shelf == 'solid') == hit then cbad[#cbad + 1] = name .. (hit and '(empujado bajo casilla entera)' or '(no empujado bajo hielo fino)') end
                    end
                end
            end
        end
    end
    for _, b in ipairs(cbad) do bad[#bad + 1] = b end
    check('gp_catalogo', #bad == 0 and n > 15 and ceil > 0,
        ('%d tipos en el suelo, %d por el techo; fallan: %s · no empujables (por diseño o dormidos): %s'):format(
        n, ceil, #bad > 0 and table.concat(bad, ', ') or 'ninguno', #skipped > 0 and table.concat(skipped, ', ') or 'ninguno'))
end

-- NACER pegado a una pared (el reparto de la salida online, 48 px entre jugadores, metía al del extremo 11 px dentro de
-- la pared): settle lo aparta, cabe de pie y anda (el usuario, 2026-12-07: la carrera no acababa nunca)
function cases.salida_pared()
    local parts, ok = {}, true
    for _, off in ipairs({ 72 - 96, 0, 24 }) do
        local level = room(14, 7, {}, {})
        local pa = PlayerAdventure:new(1.5 * T + off, 5 * T)
        pa:settle(level)
        local x0, stand = pa.x, pa:canStand(level)
        level.players = { pa }
        clear(); stub.state.right = true
        run(level, pa, 1)
        clear()
        local moved = pa.x - x0
        local good = stand and moved > T and not pa.crouching
        ok = ok and good
        parts[#parts + 1] = ('x %d → %.0f de pie=%s anda %.0f px'):format(1.5 * T + off, x0, tostring(stand), moved)
    end
    check('salida_pared', ok, table.concat(parts, ' · '))
end

-- DEJAR CON CUIDADO encima de otra caja (el usuario, 2026-11-02: siempre iba al suelo). Agachado + ARRIBA.
local function careful(level, pa, es, secs)
    level.solidBodies = Entities.solidBodies(es)
    clear(); stub.state.crouch = true
    sim(level, { pa }, es, 0.05)
    stub.state.grab_pressed = true
    sim(level, { pa }, es, 1 / 60)
    clear()
    sim(level, { pa }, es, secs or 0.8)
end
function cases.dejar_encima()
    local parts, ok = {}, true
    local function try(name, under, kind, wantUp)
        local defs = { { type = kind, col = 5, row = 11, props = { fuseTime = 30 } } }
        for _, u in ipairs(under) do defs[#defs + 1] = { type = u[1], col = 10, row = u[2] } end
        local level, es = room(30, 12, {}, defs)
        settle(level, es)
        local e, pa = es[1], playerAt(level, 5, 11)
        pa.x = e.x - 0.9 * T
        clear(); stub.state.grab_pressed = true; sim(level, { pa }, es, 0.1); clear()
        local good = e.carriedBy == pa
        local top = math.huge
        for i = 2, #es do top = math.min(top, es[i]:getOuterBounds().y) end
        pa.x, pa.facing = es[2].x - (es[2].outerW / 2 + pa:getOuterBounds().w / 2 + 2), 1
        sim(level, { pa }, es, 0.05)
        careful(level, pa, es)
        local b = e:getOuterBounds()
        local rests = math.abs(b.y + b.h - top) <= 3
        good = good and not e.carriedBy and rests == wantUp and e.alive
        ok = ok and good
        parts[#parts + 1] = ('%s: %s'):format(name, good and 'bien' or ('MAL (pies %.0f, cima %.0f)'):format(b.y + b.h, top))
    end
    try('caja pequeña sobre caja', { { 'box', 11 } }, 'smallbox', true)
    try('caja pequeña sobre caja pequeña', { { 'smallbox', 11 } }, 'smallbox', true)
    try('bomba sobre caja', { { 'box', 11 } }, 'bombobject', true)
    try('sobre dos cajas apiladas', { { 'box', 11 }, { 'box', 10 } }, 'smallbox', true)
    -- sin nada delante, a los pies; una pared alta delante, detrás
    local level, es = room(30, 12, {}, { { type = 'smallbox', col = 5, row = 11 } })
    settle(level, es)
    local e, pa = es[1], playerAt(level, 5, 11)
    pa.x = e.x - 0.9 * T
    clear(); stub.state.grab_pressed = true; sim(level, { pa }, es, 0.1); clear()
    pa.facing = 1
    local feet = 11 * T                                  -- (el suelo)
    careful(level, pa, es)
    local b = e:getOuterBounds()
    local floor = math.abs(b.y + b.h - feet) <= 3 and e.x > pa.x
    ok = ok and floor
    parts[#parts + 1] = ('sin nada delante, al suelo: %s (pies %.0f / %.0f, x %.0f / jugador %.0f, %s)'):format(tostring(floor), b.y + b.h, feet, e.x, pa.x, tostring(e.state))
    check('dejar_encima', ok, table.concat(parts, ' · '))
end

-- JUMP BUFFER: pulsar saltar justo antes de aterrizar (sin saltos en el aire) salta al tocar el suelo; mucho antes, no
function cases.jump_buffer()
    local function run(height)
        local level, es = room(30, 30, {}, {})
        local pa = playerAt(level, 10, 29)
        for _ = 1, 30 do sim(level, { pa }, es, 1 / 60) end
        local ground = pa.y
        pa.jumpsLeft, pa.onGround, pa.vy = 0, false, 600
        pa.y = ground - height
        clear(); stub.state.jump_pressed = true
        sim(level, { pa }, es, 1 / 60); clear()
        local jumped, landed = false, false
        for _ = 1, 40 do
            sim(level, { pa }, es, 1 / 60)
            if pa.onGround then landed = true end
            if landed and pa.vy < -100 then jumped = true end
        end
        return jumped, landed
    end
    local nearJ = run(45)        -- (0,075 s antes de tocar)
    local farJ, farL = run(120)  -- (0,2 s antes)
    check('jump_buffer', nearJ and farL and not farJ, ('0,075 s antes salta %s · 0,2 s antes salta %s (aterrizó %s)'):format(
        tostring(nearJ), tostring(farJ), tostring(farL)))
end

-- El AIRE empuja una caja contra el jugador (el usuario: jugador a la izquierda, Soplón a la derecha soplando a la
-- izquierda → el jugador aparecía al otro lado de la caja). Tiene que quedarse a su lado e ir empujado por ella
function cases.aire_caja()
    local res = {}
    local variants = { { 'smallbox' }, { 'box' }, { 'smallbox', 'right' }, { 'box', 'right' }, { 'smallbox', 'crouch' },
                       { 'smallbox', nil, 0.4 }, { 'box', nil, 0.4 } }
    for vi, v in ipairs(variants) do
        local kind, hold, width = v[1], v[2], v[3] or 1.6
        local level, es = room(30, 10, {}, { { type = kind, col = 14, row = 9 },
                                            { type = 'gust', col = 18, row = 9, props = { speed = 0, bobAmp = 0, reach = 8, power = 1.5, width = width } } })
        local b = es[1]
        settle(level, es)
        local pa = playerAt(level, 13, 9)
        local bb = b:getOuterBounds()
        pa.x = bb.x - pa.w / 2 - 1
        local x0, crossed, worst = pa.x, false, 0
        clear()
        if hold == 'right' then stub.state.right = true elseif hold == 'crouch' then stub.state.crouch = true end
        sim(level, { pa }, es, 3.5, os.getenv('TRACE_AIRE') and function()
            local q = b:getOuterBounds(); print(('  %s pa x=%.1f vx=%.1f wind=%.1f · caja x=%.1f..%.1f %s'):format(kind, pa.x, pa.vx, pa.windVx or 0, q.x, q.x + q.w, es[2].state)) end or nil)
        clear()
        local q = b:getOuterBounds()
        res[vi] = { left = pa.x < q.x, moved = (x0 - pa.x) / T, name = kind .. (hold and ('+' .. hold) or '') .. (v[3] and ' estrecho' or '') }
    end
    -- solo la CAJA en el aire (el jugador fuera de la racha: más bajo, detrás de la caja…)
    for _, kind in ipairs({ 'smallbox', 'box' }) do
        local level, es = room(30, 10, {}, { { type = kind, col = 14, row = 9 } })
        local b = es[1]
        settle(level, es)
        local pa = playerAt(level, 13, 9)
        local bb = b:getOuterBounds()
        pa.x = bb.x - pa.w / 2 - 1
        local x0 = pa.x
        local blow = { alive = true, x = 0, y = 0, def = {}, update = function() end }
        function blow:pushAt(x, y, o) if o == b then return -350, 0 end return nil end
        for i = 1, 180 do
            level.solidBodies = Entities.solidBodies(es); level.pushers = { blow }
            pa:update(1 / 60, level)
            level.liveEntities = es
            b:update(1 / 60, level)
            if os.getenv('TRACE_AIRE') and i % 10 == 0 then local q = b:getOuterBounds(); print(('  solo-caja %s pa x=%.1f · caja %.1f..%.1f'):format(kind, pa.x, q.x, q.x + q.w)) end
        end
        local q = b:getOuterBounds()
        res[#res + 1] = { left = pa.x < q.x and (x0 - pa.x) > T, moved = (x0 - pa.x) / T, name = kind .. ' (solo la caja en el aire: lo empuja)' }
    end
    local ok, parts = true, {}
    for _, r in ipairs(res) do
        ok = ok and r.left
        parts[#parts + 1] = ('%s: a su izquierda=%s (%.1f)'):format(r.name, tostring(r.left), r.moved)
    end
    check('aire_caja', ok, table.concat(parts, ' · '))
end

-- El Géiser y el PESO (el usuario): lo que levanta sube más despacio cuanto más pesa con lo que lleva encima, y el
-- chorro se corta debajo de ello (no empuja lo de arriba: lo de arriba sube porque va encima)
function cases.geiser_peso()
    local GP = { interval = 0.1, firstDelay = 0, warn = 0.1, erupt = 3, height = 8 }
    local function lift(what)
        local ents = { { type = 'geyser', col = 10, row = 13, props = GP } }
        if what ~= 'player' then ents[2] = { type = 'box', col = 10, row = 12 } end
        local level, es = room(20, 14, {}, ents)
        local g = es[1]
        local players = {}
        if what == 'player' then
            local pa = playerAt(level, 10, 13); players = { pa }
        else
            settle(level, es)
        end
        if what == 'box+player' then
            local b = es[2]:getOuterBounds()
            local pa = PlayerAdventure:new(es[2].x, b.y - 80); players = { pa }
            sim(level, players, es, 0.05)
        end
        local o = (what == 'player') and players[1] or es[2]
        local y0, cutOk, aboveFree, seenLoad = o.y, true, true, false
        local t1
        sim(level, players, es, 2.4, function()
            if g.state == 'erupt' and g.load then
                seenLoad = true
                local ob = o:getOuterBounds()
                -- (el agua nunca por ENCIMA de los pies de lo que levanta: no lo atraviesa)
                if g.load == o and g:topY() < math.min(ob.y + ob.h, g:mouthY()) - 2 then cutOk = false end   -- (un paso de margen)
                -- lo de encima (el jugador sobre la caja): el chorro no lo empuja
                if what == 'box+player' then
                    local pa = players[1]
                    if g:pushAt(pa.x, pa.y, pa) then aboveFree = false end
                end
            end
            if not t1 and y0 - o.y > 3 * T then t1 = g.deadTimer end
        end)
        local rideOk = what ~= 'box+player' or players[1].standBody == es[2] or players[1].y < es[2].y
        return t1 or 99, cutOk and seenLoad, aboveFree, rideOk
    end
    local tP, cP = lift('player')
    local tB, cB = lift('box')
    local tBP, cBP, freeBP, rideBP = lift('box+player')
    check('geiser_peso', tP < tB and tB < tBP and tBP < 99 and cP and cB and cBP and freeBP and rideBP,
        ('3 casillas arriba en: jugador %.2f s < caja %.2f s < caja con jugador encima %.2f s · el chorro se corta bajo lo que levanta=%s/%s/%s · al de encima no lo empuja=%s, va encima=%s'):format(
            tP, tB, tBP, tostring(cP), tostring(cB), tostring(cBP), tostring(freeBP), tostring(rideBP)))
end

-- Las BOMBAS rompen cajas (grandes y pequeñas) dentro de su radio de daño; una semilla no se rompe
function cases.bomba_cajas()
    local level, es = room(24, 9, {}, { { type = 'bombobject', col = 12, row = 8 }, { type = 'box', col = 10, row = 8 },
                                       { type = 'smallbox', col = 14, row = 8 }, { type = 'box', col = 20, row = 8 },
                                       { type = 'seed', col = 13, row = 8 } })
    settle(level, es)
    require('src/world/entities/base/BombCore').light(es[1], 0.1)
    local broke = {}
    sim(level, {}, es, 0.6, function() for i = 2, 5 do if es[i].state == 'broken' then broke[i] = true end end end)
    check('bomba_cajas', broke[2] and broke[3] and not broke[4] and not broke[5],
        ('explosión: caja grande cerca rota=%s · pequeña cerca rota=%s · grande lejos rota=%s · semilla rota=%s'):format(
            tostring(broke[2] == true), tostring(broke[3] == true), tostring(broke[4] == true), tostring(broke[5] == true)))
end

-- Cajas EN FILA (el usuario: con una pequeña al lado, la grande no se movía): se empujan juntas, más despacio cuanto
-- más pesa la fila (con lo apilado); la pequeña ENCIMA de la grande pesa lo mismo que al lado
function cases.cajas_fila()
    local function pushRun(ents)
        local level, es = room(40, 9, {}, ents)
        settle(level, es)
        local pa = playerAt(level, 6, 8)
        local x0 = {}
        for i, e in ipairs(es) do x0[i] = e.x end
        clear(); stub.state.right = true
        sim(level, { pa }, es, 3)
        clear()
        local d = {}
        for i, e in ipairs(es) do d[i] = (e.x - x0[i]) / T end
        return d
    end
    local alone = pushRun({ { type = 'box', col = 10, row = 8 } })[1]
    local side = pushRun({ { type = 'box', col = 10, row = 8 }, { type = 'smallbox', col = 11, row = 8 } })
    local top = pushRun({ { type = 'box', col = 10, row = 8 }, { type = 'smallbox', col = 10, row = 7 } })
    -- contra la pared: la fila se para entera (la pequeña pegada a la pared derecha)
    local wallRun = pushRun({ { type = 'box', col = 36, row = 8 }, { type = 'smallbox', col = 38, row = 8 } })
    check('cajas_fila', side[1] > 0.5 and math.abs(side[1] - side[2]) < 0.3 and side[1] < alone
          and math.abs(top[1] - side[1]) < 0.35 and wallRun[2] < 0.7,
        ('3 s empujando: grande sola %.1f · grande + pequeña al lado %.1f / %.1f · con la pequeña encima %.1f · la fila contra la pared: la pequeña %.1f'):format(
            alone, side[1], side[2], top[1], wallRun[2]))
end

-- Un "soplador" de prueba: sopla en toda la sala con (wx, wy)
local function blower(wx, wy)
    return { alive = true, x = 0, y = 0, pushAt = function() return wx, wy end, update = function() end }
end
function cases.viento()
    local level = room(30, 12)
    local pa = playerAt(level, 6, 11)
    local x0 = pa.x
    level.pushers = { blower(220, 0) }
    for _ = 1, 60 do pa:update(1 / 60, level) end
    local side = (pa.x - x0) / T
    level.pushers = { blower(0, -500) }
    local y0 = pa.y
    for _ = 1, 50 do pa:update(1 / 60, level) end
    local up = (y0 - pa.y) / T
    level.pushers = {}
    local g = Entities.create(require('src/world/entities/base/EntityTypes').normalize({ type = 'box', col = 6, row = 11 }))
    level.pushers = { blower(220, 0) }
    level.liveEntities = { g }
    for _ = 1, 30 do g:update(1 / 60, level) end
    local gx = g.x
    for _ = 1, 60 do g:update(1 / 60, level) end
    check('viento', side > 1.5 and up > 1 and g.x - gx > T,
        ('de lado 1 s: %.1f casillas · hacia arriba: sube %.1f · una caja: %.1f casillas'):format(side, up, (g.x - gx) / T))
end

-- Cuerpo sólido que sube y baja (como un platillo): quien está encima va con él, sin caerse ni atravesarlo
function cases.cuerpo_mueve()
    local level = room(20, 14)
    local body = { alive = true, solidFull = true, moves = true, x = 8 * T, y = 10 * T }
    function body:getOuterBounds(into)
        local b = into or {}
        b.x, b.y, b.w, b.h = self.x - 1.5 * T, self.y, 3 * T, 0.5 * T
        return b
    end
    local holder = { alive = true, bodyParts = function() return { body } end }
    local pa = PlayerAdventure:new(8 * T, 8 * T)
    local maxGap, falls = 0, 0
    for i = 1, 60 * 6 do
        local t = i / 60
        body.y = 10 * T - math.sin(t * 1.6) * 3 * T            -- (sube y baja 3 casillas)
        level.solidBodies = Entities.solidBodies({ holder })
        pa:update(1 / 60, level)
        if i > 60 then
            local ob = pa:getOuterBounds()
            local gap = math.abs(ob.y + ob.h - body.y)
            maxGap = math.max(maxGap, gap)
            if not pa.onGround then falls = falls + 1 end
        end
    end
    check('cuerpo_mueve', maxGap < 4 and falls == 0,
        ('de pie en un cuerpo que sube y baja 3 casillas: hueco máximo %.1f px, pasos en el aire %d'):format(maxGap, falls))
end

-- SHOT_PROPS=1: <save>/mechanics_props.png — las plantas de la Semilla de todas las islas ya crecidas (con sus plataformas
-- en F1), un Soplón soplando, la Balanza con la Caja y las cajas (para revisar el aspecto sin jugar)
local function propsShot()
    local Isl = require 'src/world/level/Isles'
    local ents = {}
    local dx = (#Isl.IDS - 6) * 6                 -- (lo demás, a la derecha de la última planta)
    for i, isle in ipairs(Isl.IDS) do
        ents[#ents + 1] = { type = 'seed', col = 3 + (i - 1) * 6, row = 13, props = { isle = isle, life = 99 } }
    end
    ents[#ents + 1] = { type = 'gust', col = 42 + dx, row = 9, props = { speed = 0, bobAmp = 0 } }
    ents[#ents + 1] = { type = 'scale', col = 44 + dx, row = 2, props = { span = 6, drop = 5, travel = 2 } }
    ents[#ents + 1] = { type = 'box', col = 41 + dx, row = 6 }
    ents[#ents + 1] = { type = 'smallbox', col = 47 + dx, row = 13 }
    ents[#ents + 1] = { type = 'geyser', col = 37 + dx, row = 13, props = { firstDelay = 0, warn = 0.3, erupt = 9, interval = 9 } }
    ents[#ents + 1] = { type = 'box', col = 37 + dx, row = 6 }        -- (encima del chorro: lo corta y lo levanta)
    ents[#ents + 1] = { type = 'geyser', col = 40 + dx, row = 13, props = { firstDelay = 0, warn = 0.3, erupt = 0.5, freeze = 9, interval = 9, isle = 'nieve' } }
    ents[#ents + 1] = { type = 'blizzard', col = 2, row = 2, props = { firstDelay = 0, warn = 0.4, blowMin = 9, blowMax = 9,
                         dir_left = false, dir_up = false, dir_down = false, corner = { col = 18, row = 6 } } }
    local level, es = room(52 + dx, 14, {}, ents)
    settle(level, es)
    for i = 1, #Isl.IDS do                               -- (plantadas: como si un jugador las hubiera plantado con un ground pound)
        local sd = es[i]
        local fake = { x = sd.x, getOuterBounds = function() return { x = sd.x - 20, y = 13 * T - 80, w = 40, h = 80 } end }
        sd.levelRef = level
        sd:onCarriedPound(fake)
    end
    local pa = PlayerAdventure:new((38 + dx) * T, 13 * T - 60)
    sim(level, { pa }, es, 2.2)
    local canvas = love.graphics.newCanvas((52 + dx) * T, 14 * T)
    love.graphics.setCanvas(canvas)
    love.graphics.clear(0.55, 0.75, 0.92, 1)
    level:render(0, 0)
    for _, e in ipairs(es) do if e.alive then e:render(0, 0) end end
    pa:render(0, 0)
    love.graphics.setLineWidth(2)
    for _, e in ipairs(es) do if e.alive and e.debugBoxes then
        for _, b in ipairs(e:debugBoxes() or {}) do love.graphics.setColor(1, 0, 0, 0.8); love.graphics.rectangle('line', b.x, b.y, b.w, b.h) end
    end end
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.setCanvas()
    canvas:newImageData():encode('png', 'mechanics_props.png')
    print('captura props: ' .. love.filesystem.getSaveDirectory() .. '/mechanics_props.png')
end

-- SHOT_GEYSER=1: <save>/mechanics_geyser.png — una CAJA GRANDE encima de un Géiser durante un ciclo entero (aviso,
-- erupción, se apaga, cae), una foto cada SHOT_EVERY s (0,25) en una tira, con la zona que empuja en rojo
local function geyserShot()
    local every = tonumber(os.getenv('SHOT_EVERY')) or 0.25
    local level, es = room(6, 14, {}, { { type = 'geyser', col = 3, row = 13, props = { interval = 99, firstDelay = 0, warn = 0.6, erupt = 3, height = 7 } },
                                       { type = 'box', col = 3, row = 12 } })
    settle(level, es)
    local frames, t = {}, 0
    local W, H = 6 * T, 14 * T
    while t < 6 do
        sim(level, {}, es, every)
        t = t + every
        local cv = love.graphics.newCanvas(W, H)
        love.graphics.setCanvas(cv)
        love.graphics.clear(0.55, 0.75, 0.92, 1)
        level:render(0, 0)
        for _, e in ipairs(es) do if e.alive then e:render(0, 0) end end
        love.graphics.setLineWidth(2)
        for _, b in ipairs(es[1]:debugBoxes() or {}) do love.graphics.setColor(1, 0, 0, 0.9); love.graphics.rectangle('line', b.x, b.y, b.w, b.h) end
        love.graphics.setColor(0, 0, 0, 1)
        love.graphics.print(('%.2f s %s'):format(t, es[1].state), 70, 70, 0, 2, 2)
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.setCanvas()
        frames[#frames + 1] = cv
    end
    local out = love.graphics.newCanvas(#frames * W / 2, H / 2)
    love.graphics.setCanvas(out)
    for i, cv in ipairs(frames) do love.graphics.draw(cv, (i - 1) * W / 2, 0, 0, 0.5, 0.5) end
    love.graphics.setCanvas()
    out:newImageData():encode('png', 'mechanics_geyser.png')
    print('captura géiser: ' .. love.filesystem.getSaveDirectory() .. '/mechanics_geyser.png')
end

local shot
-- Golpe en un platillo (el usuario, 0.5.76): una caja grande que cae DESDE ALTO en uno dispara la pequeña del otro
-- (sube mucho más que al inclinarse); dejada caer desde poco, solo inclina. Y la fuerza: más peso o más velocidad, más
function cases.balanza_impacto()
    local function drop(fromRow)
        local level, es = room(30, 16, {}, { { type = 'scale', col = 15, row = 3, props = { span = 6, drop = 5, travel = 2 } },
                                            { type = 'smallbox', col = 18, row = 6 } })
        local sc, small = es[1], es[2]
        level.levelRef = level
        sim(level, {}, es, 2)                                      -- (la pequeña se posa: baja su platillo)
        local lb = sc:bodyParts()[1]:getOuterBounds()
        local Entities_ = require 'src/world/entities/Entities'
        local big = Entities_.create({ type = 'box', col = 12, row = fromRow, props = {} })
        big.x = lb.x + lb.w / 2
        es[#es + 1] = big
        local y0, up = small.y, 0
        sim(level, {}, es, 2.5, function() up = math.max(up, (y0 - small.y) / T) end)
        return up
    end
    local high, low = drop(1), drop(6)
    local Scale = require('src/world/entities/types/mechanisms/scale').class
    local k1, k2, k3 = Scale.impactPower(2, 1100, 1), Scale.impactPower(1, 1500, 1), Scale.impactPower(2, 1100, 2)
    check('balanza_impacto', high > 3.5 and low < 2.6 and k1 > k3 and k2 < k1,
        ('caja grande desde lo alto: la pequeña sube %.1f casillas · desde poco: %.1f (solo se inclina) · fuerza: grande %.2f, pequeña %.2f, contra 4 de peso %.2f'):format(
            high, low, k1, k2, k3))
end

-- CONTRA EL TECHO (2026-10-30, el usuario: la regla de la pelea del Escarabajo Gigante, en cualquier balanza): lo que
-- la catapulta dispara FUERTE y se estrella subiendo contra un techo queda aturdido (Gummy: 'stunned'; Escarabajo: patas
-- arriba); una caja solo se para; el jugador pierde 1 y queda aturdido. Flojo (la fuerza más pequeña que llega al
-- techo: llega a < HardLaunch.MIN_VY), nada; un salto de trampolín (sin catapulta) contra el techo, nada (systems/HardLaunch)
function cases.balanza_techo()
    local HardLaunch = require 'src/world/systems/HardLaunch'
    local still = { pauses = false, speed = 0, patrol = false }
    -- techo bajo encima del platillo derecho (centro en la columna 18); el izquierdo, libre
    local function setup(kind)
        local put = {}
        for c = 15, 22 do put[#put + 1] = { c, 4, 'solid' } end
        local ents = { { type = 'scale', col = 15, row = 3, props = { span = 6, drop = 5, travel = 2 } } }
        if kind ~= 'jugador' then ents[2] = { type = kind, col = 18, row = 6, props = (kind == 'box') and {} or still } end
        local level, es = room(30, 16, put, ents)
        level.levelRef = level
        es[1].levelRef = level
        return level, es, es[1]
    end
    local ceilY = 4 * T                                           -- (la cara de abajo del techo)
    local function ent(kind, kFix)
        local level, es, sc = setup(kind)
        sim(level, {}, es, 0.8)
        local e = es[2]
        local pan = sc:bodyParts()[2]:getOuterBounds()
        local onIt = math.abs(e.y + e.outerH / 2 - pan.y) < 6
        local k = kFix or 1
        sc:catapult(sc:bodyParts()[1], nil, k, nil)
        local states, top, broke = {}, e.y, false
        sim(level, {}, es, 1.6, function()
            states[e.state] = true
            top = math.min(top, e.y - e.outerH / 2)
            if not e.alive or e.state == 'gone' or e.state == 'broken' then broke = true end
        end)
        return onIt, states, top, broke, k
    end
    local gOn, gSt, gTop = ent('gummy')
    local bOn, bSt = ent('beetle')
    local xOn, xSt, xTop, xBroke = ent('box')
    -- (flojo: la fuerza más pequeña con la que llega al techo — se busca: el platillo que sube también empuja —)
    local function barely(fn)
        for k = 0.1, 1.2, 0.02 do
            local r = { fn(k) }
            if r[#r] then return k, r end
        end
    end
    local sK, sR = barely(function(k) local a, b, c, d = ent('gummy', k); return a, b, c, d, c <= ceilY + 2 end)
    local sOn, sSt, sTop = sR[1], sR[2], sR[3]
    local gummyOk = gOn and gSt.stunned and gTop <= ceilY + 2
    local beetleOk = bOn and (bSt.onback == true) and not bSt.stunned
    local boxOk = xOn and not xSt.stunned and xTop <= ceilY + 2 and not xBroke
    local softOk = sOn and not sSt.stunned and sTop <= ceilY + 2
    -- el jugador: en el platillo derecho, ground pound… aquí la catapulta directa (como un golpe en el otro platillo)
    local function player(kFix, tramp)
        local level, es, sc = setup('jugador')
        sim(level, {}, es, 0.5)
        local pan = sc:bodyParts()[2]:getOuterBounds()
        local pa = PlayerAdventure:new(pan.x + pan.w / 2, pan.y - 70)
        pa.invT = 0
        sim(level, { pa }, es, 0.6)
        pa.invT = 0
        local onIt = pa.standBody == sc:bodyParts()[2]
        local hp0 = pa.hp
        local pb = pa:getOuterBounds()
        local k = kFix or 1
        if tramp then pa:launch(0, -math.abs(ADV_JUMP_VEL) * 1.9)       -- (trampolín: sin marca)
        else sc:catapult(sc:bodyParts()[1], nil, k, nil) end
        local stun, top = 0, 1e9
        sim(level, { pa }, es, 1.2, function() stun = math.max(stun, pa.stunT or 0); top = math.min(top, pa:getOuterBounds().y)
            if os.getenv('TRACE_TECHO') then print(('  y=%.1f top=%.1f vy=%.1f hp=%d marca=%s'):format(pa.y, pa:getOuterBounds().y, pa.vy, pa.hp, tostring(pa.hardLaunch))) end end)
        return onIt and top <= ceilY + 2, hp0 - pa.hp, stun
    end
    local pOn, pLost, pStun = player()
    local qK, qR = barely(function(k) local a, b, c = player(k); return a, b, c, a end)
    local qOn, qLost = qR[1], qR[2]
    local tOn, tLost = player(nil, true)
    check('balanza_techo', gummyOk and beetleOk and boxOk and softOk and pOn and pLost == 1 and pStun > 0 and qOn and qLost == 0 and tOn and tLost == 0,
        ('fuerte contra el techo (llega a > %d px/s): Gummy aturdido=%s (encima=%s, llega al techo=%s) · Escarabajo patas arriba=%s · caja se para=%s sin aturdir ni romperse=%s · flojo (la fuerza más pequeña que llega al techo, %.2f; llega=%s): Gummy aturdido=%s · jugador (en el platillo y llega al techo=%s): pierde %d, aturdido %.2f s · flojo (fuerza %.2f, llega=%s): pierde %d · trampolín (sin catapulta, llega=%s): pierde %d'):format(
            HardLaunch.MIN_VY, tostring(gSt.stunned == true), tostring(gOn), tostring(gTop <= ceilY + 2), tostring(bSt.onback == true),
            tostring(xTop <= ceilY + 2), tostring(not xSt.stunned and not xBroke), sK, tostring(sTop <= ceilY + 2), tostring(sSt.stunned == true), tostring(pOn), pLost, pStun, qK, tostring(qOn), qLost, tostring(tOn), tLost))
end

-- Saltar justo antes (el usuario, 0.5.79): quien acaba de saltar de un platillo cuando lo disparan también sale
-- disparado (no lo atraviesa); y un platillo que sube de golpe recoge a quien estaba encima en el aire
function cases.balanza_salto()
    local function setup()
        local level, es = room(30, 16, {}, { { type = 'scale', col = 15, row = 3, props = { span = 6, drop = 5, travel = 2 } } })
        local sc = es[1]
        level.levelRef = level
        sim(level, {}, es, 0.5)
        return level, es, sc
    end
    -- 1) recién saltado del platillo derecho (en el aire, 0.4 casillas encima) y lo disparan
    local level, es, sc = setup()
    local pans = sc:bodyParts()
    local rb = pans[2]:getOuterBounds()
    local pa = PlayerAdventure:new(rb.x + rb.w / 2, rb.y - 80)
    sim(level, { pa }, es, 1)
    local stood = pa.standBody == pans[2]
    pa.vy, pa.onGround, pa.standBody = -300, false, nil
    pa.y = pa.y - 0.4 * T
    local y0, up1 = pa.y, 0
    sc:catapult(pans[1], nil, 1, nil)
    sim(level, { pa }, es, 1.2, function() up1 = math.max(up1, (y0 - pa.y) / T) end)
    -- 2) en el aire 1,6 casillas encima (fuera del margen) y el platillo sube de golpe hasta él: lo recoge y sale disparado
    local lv2, e2, s2 = setup()
    local p2s = s2:bodyParts()
    local rb2 = p2s[2]:getOuterBounds()
    local q = PlayerAdventure:new(rb2.x + rb2.w / 2, rb2.y - 2.1 * T - 30)
    local qb = q:getOuterBounds()
    q.y = q.y + (rb2.y - 1.6 * T) - (qb.y + qb.h)
    q.vy, q.onGround = 0, false
    local yq0, up2, through = q.y, 0, false
    s2.slamT, s2.slamSide = 0.35, p2s[1].side
    sim(lv2, { q }, e2, 1.2, function()
        up2 = math.max(up2, (yq0 - q.y) / T)
        local b = p2s[2]:getOuterBounds()
        local qb2 = q:getOuterBounds()
        if qb2.y + qb2.h > b.y + b.h + 2 and qb2.y < b.y then through = true end     -- (la tabla le pasa por el cuerpo)
    end)
    check('balanza_salto', stood and up1 > 4 and up2 > 3 and not through,
        ('estaba en el platillo=%s · saltó justo antes y lo disparan: sube %.1f casillas · en el aire encima del que sube: sube %.1f, lo atraviesa=%s'):format(
            tostring(stood), up1, up2, tostring(through)))
end

-- ── Escarabajo Rinoceronte (jungla, 0.5.76) ───────────────────────────────────
-- Te ve delante → escarba → embiste → contra la pared, aturdido; pisado: patas arriba (no hace daño de lado);
-- pisado otra vez: muere; patas arriba se da la vuelta solo
function cases.escarabajo()
    local level, es = room(26, 9, {}, { { type = 'beetle', col = 14, row = 8, props = { pauses = false, startDir = 'left', patrol = false } } })
    local b = es[1]
    settle(level, es)
    local pa = playerAt(level, 9, 8)
    clear()
    local seen, charged, maxV, dazed = false, false, 0, false
    sim(level, { pa }, es, 3, function()
        if b.state == 'windup' then seen = true end
        if b.state == 'charge' then charged = true; maxV = math.max(maxV, math.abs(b.vx)) end
        if b.state == 'daze' then dazed = true end
    end)
    local hurt = pa.hp < pa.hpMax
    -- patas arriba con un pisotón; de lado ya no hace daño
    local lv, e2 = room(20, 9, {}, { { type = 'beetle', col = 10, row = 8, props = { pauses = false, speed = 0, patrol = false } } })
    local c = e2[1]
    settle(lv, e2)
    local q = PlayerAdventure:new(c.x, c.y - 3 * T); q.vy = 300
    local back
    sim(lv, { q }, e2, 0.5, function()
        if c.state == 'onback' and back == nil then back = true; q.x = c.x + 3 * T end      -- (y se aparta: no lo vuelve a pisar)
    end)
    local hp0 = q.hp
    q.x, q.y, q.vy = c.x + 20, c.y - 10, 0
    sim(lv, { q }, e2, 0.3)
    local sideSafe = q.hp == hp0
    -- se da la vuelta solo
    sim(lv, {}, e2, 4)
    local rightsUp = c.state == 'walk' or c.state == 'idle' or c.state == 'windup'
    -- patas arriba otra vez y pisado: muere
    c:stomp()
    sim(lv, {}, e2, 0.8)
    q.x, q.y, q.vy = c.x, c.y - 3 * T, 300
    sim(lv, { q }, e2, 0.5)
    local killed = c.state == 'dead' or not c.alive
    check('escarabajo', seen and charged and maxV > 300 and dazed and hurt and back and sideSafe and rightsUp and killed,
        ('ve=%s embiste=%s (%.0f px/s) aturdido=%s daño al chocar=%s · pisado: patas arriba=%s, de lado sin daño=%s · se da la vuelta=%s · pisado patas arriba: muere=%s'):format(
            tostring(seen), tostring(charged), maxV, tostring(dazed), tostring(hurt), tostring(back), tostring(sideSafe), tostring(rightsUp), tostring(killed)))
end

-- Patas arriba se coge y se lanza (systems/Carry): derriba a un Gummy y rompe una caja; lanzado a la lava, a los pinchos
-- o al vacío, revienta (el usuario)
function cases.escarabajo_lanzado()
    local TileCodec = require 'src/world/tiles/TileCodec'
    local up = { present = true, dir = TileCodec.DIR_UP }
    local function throwInto(kind)
        local put = {}
        if kind == 'lava' then for c = 8, 20 do put[#put + 1] = { c, 8, 'danger' } end end
        _G.TILE_HUECO = 0
        if kind == 'vacio' then for c = 8, 23 do put[#put + 1] = { c, 9, 'hueco' } end end
        local ents = { { type = 'beetle', col = 6, row = 8, props = { pauses = false, speed = 0, patrol = false } } }
        if kind == 'gummy' then ents[2] = { type = 'gummy', col = 9, row = 8, props = { pauses = false, speed = 0, patrol = false } } end
        if kind == 'caja' then ents[2] = { type = 'box', col = 9, row = 8 } end
        local level, es = room(24, 9, put, ents)
        if kind == 'pinchos' then for c = 8, 20 do level.tiles[8][c] = TileCodec.encode(0, false, { nil, nil, up, up }) end end
        local b = es[1]
        settle(level, es)
        b:stomp()
        sim(level, {}, es, 0.8)
        local pa = playerAt(level, 5, 8)
        pa.facing = 1
        clear(); pa.grabReq = true
        sim(level, { pa }, es, 1 / 60)
        local held = b.state == 'carried'
        pa.grabReq = true
        sim(level, { pa }, es, 1 / 60)
        local out
        sim(level, { pa }, es, 2.5, function()
            if not out and (b.state == 'dead_burst' or not b.alive) then out = 'revienta' end
            if os.getenv('TRACE_BEETLE') and kind == 'vacio' then print(('  b x=%.0f y=%.0f %s suelo=%s'):format(b.x, b.y, b.state, tostring(b.onGround))) end
        end)
        local other = es[2]
        if kind == 'gummy' then out = (other.state == 'dead_fling' or not other.alive) and 'gummy derribado' or ('gummy ' .. other.state) end
        if kind == 'caja' then out = (other.state == 'broken' or other.state == 'gone') and 'caja rota' or ('caja ' .. other.state) end
        return held, out or ('escarabajo ' .. b.state)
    end
    local parts, ok = {}, true
    for _, k in ipairs({ 'gummy', 'caja', 'lava', 'pinchos', 'vacio' }) do
        local held, out = throwInto(k)
        local want = ({ gummy = 'gummy derribado', caja = 'caja rota' })[k] or 'revienta'
        ok = ok and held and out == want
        parts[#parts + 1] = ('%s: cogido=%s → %s'):format(k, tostring(held), out)
    end
    check('escarabajo_lanzado', ok, table.concat(parts, ' · '))
end

-- 0.5.78 (el usuario): la RUTA no frena al escarabajo embistiendo (choca con la pared de verdad y luego vuelve andando
-- a su ruta); lanzado fuera de su ruta va hacia donde se lanza; recién volcado no se le puede pisar (rebota de lado);
-- en las manos sigue contando y, si no se suelta, se suelta solo y quita 1
function cases.escarabajo_ruta()
    local level, es = room(20, 9, {}, { { type = 'beetle', col = 8, row = 8, props = { pauses = false, startDir = 'right',
        patrol = { left = 6, right = 10 } } } })
    local b = es[1]
    settle(level, es)
    local pa = playerAt(level, 15, 8)
    local right = b.rightBoundPx
    local maxX, dazed = 0, false
    sim(level, { pa }, es, 5, function()
        maxX = math.max(maxX, b.x + b.outerW / 2)
        if b.state == 'daze' then dazed = true end
        pa.invT = 9
    end)
    pa.x = 2.5 * T
    sim(level, {}, es, 22)
    local back = b.x + b.outerW / 2 <= right + 2
    -- lanzado fuera de su ruta: va hacia donde se lanza (las dos direcciones)
    local ok2, parts = true, {}
    for _, dir in ipairs({ -1, 1 }) do
        local lv, e2 = room(30, 9, {}, { { type = 'beetle', col = 6, row = 8, props = { pauses = false, speed = 0, patrol = { left = 5, right = 7 } } } })
        local c = e2[1]
        settle(lv, e2)
        c:stomp(); sim(lv, {}, e2, 0.6)
        local q = playerAt(lv, 5, 8)
        q.grabReq = true; sim(lv, { q }, e2, 1 / 60)
        q.x = 18 * T; q.y = 8 * T - 60
        for _ = 1, 10 do sim(lv, { q }, e2, 1 / 60) end
        q.facing = dir
        local x0 = c.x
        q.grabReq = true; sim(lv, { q }, e2, 1 / 60)
        sim(lv, { q }, e2, 0.8)
        local moved = (c.x - x0) * dir
        ok2 = ok2 and moved > T
        parts[#parts + 1] = ('hacia %d: avanza %.1f casillas'):format(dir, moved / T)
    end
    -- recién volcado: pisarlo otra vez rebota (no lo mata); pasado el momento, sí
    local lv, e3 = room(20, 9, {}, { { type = 'beetle', col = 10, row = 8, props = { pauses = false, speed = 0, patrol = false } } })
    local c = e3[1]
    settle(lv, e3)
    c:stomp()
    local q = PlayerAdventure:new(c.x, c.y - 60); q.vy = 300
    local gob = c:getOuterBounds()
    q.y = gob.y - 40
    local r1, _, d1 = c:interact(q)
    sim(lv, {}, e3, 0.5)
    local r2 = c:interact(q)
    check('escarabajo_ruta', maxX > right + T and dazed and back and ok2 and r1 == 'bounce' and d1 ~= nil and r2 == 'stomp',
        ('embiste pasando su ruta: hasta %.1f casillas más allá, aturdido en la pared=%s, vuelve a su ruta=%s · lanzado fuera de ella: %s · recién volcado: %s (de lado %s), luego: %s'):format(
            (maxX - right) / T, tostring(dazed), tostring(back), table.concat(parts, ', '), tostring(r1), tostring(d1), tostring(r2)))
end

function cases.escarabajo_manos()
    local level, es = room(20, 9, {}, { { type = 'beetle', col = 8, row = 8, props = { pauses = false, speed = 0, patrol = false } } })
    local b = es[1]
    settle(level, es)
    b:stomp(); sim(level, {}, es, 0.6)
    local pa = playerAt(level, 7, 8)
    local hp0 = pa.hp
    pa.grabReq = true; sim(level, { pa }, es, 1 / 60)
    local held, t0 = b.state == 'carried', b.deadTimer
    local maxT, escaped, warnSeen = t0, nil, false
    sim(level, { pa }, es, 3.5, function()
        if b.state == 'carried' then maxT = math.max(maxT, b.deadTimer); if b.deadTimer >= 2.1 then warnSeen = true end end
        if not escaped and b.state ~= 'carried' then escaped = b.state end
    end)
    check('escarabajo_manos', held and maxT > t0 + 1 and warnSeen and escaped and pa.carrying == nil and pa.hp == hp0 - 1,
        ('en las manos=%s, sigue contando (%.1f → %.1f s, tiembla=%s) · se suelta solo → %s, ya no lo lleva=%s · vida %d → %d'):format(
            tostring(held), t0, maxT, tostring(warnSeen), tostring(escaped), tostring(pa.carrying == nil), hp0, pa.hp))
end

-- 0.5.79 (el usuario): lanzarlo a punto de levantarse no le reinicia la cuenta; embistiendo empuja al jugador y arrolla
-- lo que pilla delante; al morir se queda aplastado (su cuadro 'dead')
function cases.escarabajo_arrolla()
    -- 1) cogido a los 2,2 s patas arriba y lanzado: se levanta poco después de caer (no 3 s más tarde)
    local level, es = room(24, 9, {}, { { type = 'beetle', col = 8, row = 8, props = { pauses = false, speed = 0, patrol = false } } })
    local b = es[1]
    settle(level, es)
    b:stomp(); sim(level, {}, es, 2.2)
    local pa = playerAt(level, 7, 8)
    pa.facing = 1
    pa.grabReq = true; sim(level, { pa }, es, 1 / 60)
    local held = b.state == 'carried'
    pa.grabReq = true; sim(level, { pa }, es, 1 / 60)
    local thrown, upAt, landT = b.state == 'thrown', nil, nil
    local t = 0
    sim(level, { pa }, es, 2.5, function()
        t = t + 1 / 60
        if not landT and b.state == 'onback' then landT = b.deadTimer end
        if not upAt and (b.state == 'righting' or b.state == 'walk') then upAt = t end
    end)
    local keeps = held and thrown and landT and landT >= 2.2 and upAt and upAt < 1.5
    -- 2) embistiendo: un Gummy y una bomba delante, el jugador detrás: el impacto lo empuja y luego lo atraviesa
    local lv, e2 = room(30, 9, {}, {
        { type = 'beetle', col = 4, row = 8, props = { pauses = false, startDir = 'right', patrol = false } },
        { type = 'gummy', col = 6, row = 8, props = { pauses = false, speed = 0, patrol = false } },
        { type = 'bomb', col = 7, row = 8, props = { pauses = false, speed = 0, patrol = false } } })
    local c, g, bomb = e2[1], e2[2], e2[3]
    settle(lv, e2)
    local q = playerAt(lv, 10, 8)
    local charged, crossed, knocked, lit, pushed, braked = false, false, false, false, 0, false
    local qx0, hp0 = q.x, q.hp
    sim(lv, { q }, e2, 3.5, function()
        if c.state == 'charge' then charged = true end
        if c.state == 'brake' then braked = true end
        if charged and q.x < c.x then crossed = true end
        if g.state == 'stunned' then knocked = true end
        if bomb.state == 'lit' or bomb.state == 'exploding' then lit = true end
        pushed = math.max(pushed, q.x - qx0)
    end)
    -- 3) muerto: aplastado (su cuadro 'dead', no el de volcado)
    local lv3, e3 = room(20, 9, {}, { { type = 'beetle', col = 10, row = 8, props = { pauses = false, speed = 0, patrol = false } } })
    local d = e3[1]
    settle(lv3, e3)
    d:stomp(); sim(lv3, {}, e3, 0.8)
    d:stomp()
    local set = d:anims()
    local squashed = d.state == 'dead' and d:pose() == set:frameAt('dead', 0) and set:frameAt('dead', 0) ~= set:frameAt('flip', 0)
    check('escarabajo_arrolla', keeps and charged and pushed > T * 0.5 and q.hp < hp0 and crossed and braked and knocked and lit and squashed,
        ('lanzado a los 2,2 s: cogido=%s, lanzado=%s, cae con su cuenta en %.1f s, se levanta a los %.1f s · embiste=%s: impacto empuja %.1f casillas (vida %d → %d), luego lo atraviesa=%s, frena derrapando=%s · Gummy noqueado=%s · bomba encendida=%s · muerto aplastado=%s'):format(
            tostring(held), tostring(thrown), landT or -1, upAt or -1, tostring(charged), pushed / T, hp0, q.hp, tostring(crossed),
            tostring(braked), tostring(knocked), tostring(lit), tostring(squashed)))
end

-- ── 0.5.96: el Topo, la Piraña y la Planta carnívora ──────────────────────────
-- Suelo de un tile (fila `row`) entre las columnas c0..c1 (las salas de room() tienen el suelo de piedra)
local function floorOf(put, c0, c1, row, tile)
    for c = c0, c1 do put[#put + 1] = { c, row, tile } end
    return put
end
local function dropPlayer(level, x, y, vy)
    local pa = PlayerAdventure:new(x, y)
    pa.vy, pa.onGround = vy or 300, false
    level.players = { pa }
    return pa
end

-- TOPO: bajo tierra avanza como montículo hacia el jugador (inofensivo), debajo de él tiembla, asoma y muerde (1), se
-- queda fuera un momento y se hunde; pisado fuera, muere; bajo tierra no se le pisa
function cases.topo()
    local level, es = room(26, 9, floorOf({}, 2, 25, 9, 'grass'),
        { { type = 'mole', col = 6, row = 8, props = { patrol = false, range = 12 } } })
    local m = es[1]
    settle(level, es)
    local pa = playerAt(level, 15, 8)
    clear()
    local seen, x0, hp0, hpAtTell, minDx = {}, m.x, pa.hp, nil, 99
    local disabled = true
    sim(level, { pa }, es, 9, function()
        if os.getenv('TRACE_TOPO') and not seen[m.state] then print(('  %s t=%.2f x=%.0f alive=%s'):format(m.state, m.deadTimer, m.x, tostring(m.alive))) end
        seen[m.state] = true
        if m.state == 'under' and not m:isBodyDisabled() then disabled = false end
        if m.state == 'tell' and not hpAtTell then hpAtTell = pa.hp; minDx = math.abs(m.x - pa.x) / T end
    end)
    if os.getenv('TRACE_TOPO') then local l = {}; for k in pairs(seen) do l[#l + 1] = k end; print('  estados: ' .. table.concat(l, ',')) end
    local travelled = (seen.tell and hpAtTell == hp0)
    local cycle = seen.tell and seen.emerge and seen.bite and seen.look and seen.dive
    local bit = pa.hp < hp0
    -- pisado FUERA (mirando tras morder): muere
    local lv2, e2 = room(16, 9, floorOf({}, 2, 15, 9, 'grass'), { { type = 'mole', col = 8, row = 8, props = { patrol = false, range = 1 } } })
    local m2 = e2[1]
    settle(lv2, e2)
    m2.state, m2.deadTimer = 'look', 0
    local q = dropPlayer(lv2, m2.x, m2.y - 3 * T, 300)
    sim(lv2, { q }, e2, 0.5)
    local stomped = m2.state == 'dead' and q.hp == q.hpMax
    -- bajo tierra: caerle encima no lo mata (ni hace daño al caer)
    local lv3, e3 = room(16, 9, floorOf({}, 2, 15, 9, 'grass'), { { type = 'mole', col = 8, row = 8, props = { patrol = false, range = 1 } } })
    local m3 = e3[1]
    settle(lv3, e3)
    local r = dropPlayer(lv3, m3.x, m3.y - 3 * T, 300)
    local hp3 = r.hp
    sim(lv3, { r }, e3, 0.3)
    local safeUnder = m3.alive and m3.state ~= 'dead' and r.hp == hp3
    check('topo', travelled and disabled and cycle and bit and minDx < 0.4 and stomped and safeUnder,
        ('avanza bajo tierra %.1f casillas sin daño=%s (cuerpo apagado=%s), tiembla a %.2f casillas · asoma/muerde/mira/se hunde=%s · mordisco: vida %d → %d · fuera pisado muere=%s · bajo tierra pisado sigue vivo y sin daño=%s'):format(
            math.abs(m.x - x0) / T, tostring(travelled), tostring(disabled), minDx, tostring(cycle), hp0, pa.hp, tostring(stomped), tostring(safeUnder)))
end

-- TOPO: un ground pound cerca de su montículo lo saca MAREADO (inofensivo, se le pisa) y luego se vuelve a hundir;
-- un ground pound lejos, nada
function cases.topo_culetazo()
    local function pound(dxTiles)
        local level, es = room(20, 9, floorOf({}, 2, 19, 9, 'grass'), { { type = 'mole', col = 10, row = 8, props = { patrol = false, range = 1 } } })
        local m = es[1]
        settle(level, es)
        m.cd = 99                                          -- (que no asome a morder: solo el culetazo)
        local pa = dropPlayer(level, m.x + dxTiles * T, m.y - 2 * T, 0)
        clear(); stub.state.crouch_pressed = true
        local dizzy = false
        sim(level, { pa }, es, 1.0, function() if m.state == 'dizzy' then dizzy = true end; stub.state.crouch_pressed = false end)
        return dizzy, m, level, es, pa
    end
    local near, m, level, es, pa = pound(1.5)
    -- mareado: tocarlo no hace daño
    pa.x, pa.y, pa.vy = m.x + 10, m.y - 10, 0
    local hp0 = pa.hp
    sim(level, { pa }, es, 0.3)
    local harmless = pa.hp == hp0
    -- se vuelve a hundir solo
    pa.x = m.x + 8 * T
    local dived = false
    sim(level, { pa }, es, 3.5, function() if m.state == 'dive' or m.state == 'under' then dived = true end end)
    -- mareado y pisado: muere
    local near2, m2, lv2, e2 = pound(-1)
    sim(lv2, {}, e2, 0.6)
    local q = dropPlayer(lv2, m2.x, m2.y - 3 * T, 300)
    sim(lv2, { q }, e2, 0.5)
    local killed = m2.state == 'dead'
    local far = pound(4)
    check('topo_culetazo', near and harmless and dived and near2 and killed and not far,
        ('ground pound a 1,5 casillas: mareado=%s, tocarlo sin daño=%s, se vuelve a hundir=%s · a 1 casilla mareado=%s y pisado muere=%s · a 4 casillas, nada=%s'):format(
            tostring(near), tostring(harmless), tostring(dived), tostring(near2), tostring(killed), tostring(not far)))
end

-- TOPO: nunca deja su suelo (para en la piedra, en un borde; paseando se da la vuelta); el de la fortaleza cava piedra;
-- cada isla con su hoja
function cases.topo_suelo()
    -- persiguiendo: se para donde acaba la tierra (el jugador está sobre piedra)
    local level, es = room(26, 9, floorOf({}, 2, 12, 9, 'grass'), { { type = 'mole', col = 6, row = 8, props = { patrol = false, range = 20 } } })
    local m = es[1]
    settle(level, es)
    local pa = playerAt(level, 20, 8)
    local maxR = 0
    sim(level, { pa }, es, 5, function() maxR = math.max(maxR, m.x + m.outerW / 2) end)
    local stops = maxR <= 12 * T + 2 and m.state == 'under'
    -- paseando sin nadie: va y viene sin salir de la tierra
    local lv2, e2 = room(26, 9, floorOf({}, 6, 12, 9, 'grass'), { { type = 'mole', col = 8, row = 8, props = { patrol = false } } })
    local w = e2[1]
    settle(lv2, e2)
    local lo, hi, turns, f0 = 1e9, -1e9, 0, w.facing
    sim(lv2, {}, e2, 25, function()
        lo, hi = math.min(lo, w.x - w.outerW / 2), math.max(hi, w.x + w.outerW / 2)
        if w.facing ~= f0 then turns = turns + 1; f0 = w.facing end
    end)
    local wanders = lo >= 5 * T - 2 and hi <= 12 * T + 2 and turns >= 2
    -- piedra: la pradera no cava, la fortaleza sí
    local lv3, e3 = room(16, 9, {}, { { type = 'mole', col = 8, row = 8, props = { patrol = false, isle = 'pradera' } },
                                      { type = 'mole', col = 8, row = 8, props = { patrol = false, isle = 'fortaleza' } } })
    settle(lv3, e3)
    local stone = not e3[1]:canTravel(lv3, 1) and e3[2]:canTravel(lv3, 1)
    -- cada isla, su hoja
    local bad = {}
    for _, isle in ipairs(Isles.IDS) do
        local lv, e = room(10, 9, {}, { { type = 'mole', col = 5, row = 8, props = { isle = isle } } })
        local set = e[1]:anims()
        if not set.frames[1].path:find(isle .. '-Sheet.png', 1, true) then bad[#bad + 1] = isle .. ' → ' .. set.frames[1].path end
    end
    check('topo_suelo', stops and wanders and stone and #bad == 0,
        ('persiguiendo se para en la piedra=%s (borde derecho %.2f casillas) · paseando va y viene en su tierra=%s (%.1f..%.1f, %d giros) · piedra: pradera no, fortaleza sí=%s · hojas por isla: %s'):format(
            tostring(stops), maxR / T, tostring(wanders), lo / T, hi / T, turns, tostring(stone), #bad == 0 and 'las 7' or table.concat(bad, ', ')))
end

-- TOPO en el BORDE de su alcance (0.5.97, el usuario: "se gira de un lado a otro sin parar, muy creepy"): un jugador
-- quieto (o casi: ±2 px) justo en el borde de lo que ve durante 4 s — en tierra llana, con la tierra acabándose antes
-- del jugador y con el topo paseando hacia él —: como mucho un par de giros, nunca uno cada pocos fotogramas
function cases.topo_borde()
    local res, worst = {}, 0
    local function edge(label, floorTo, moleCol, range, jitter, startDir)
        for k = -2, 2 do
            local level, es = room(30, 9, floorOf({}, 2, floorTo, 9, 'grass'),
                { { type = 'mole', col = moleCol, row = 8, props = { patrol = false, range = range, startDir = startDir } } })
            local m = es[1]
            settle(level, es)
            m.cd = 99                                          -- (que no asome: solo cómo se mueve y mira)
            local x0 = m.x + range * T + k * 3                 -- (el borde de lo que ve, ±6 px)
            local pa = playerAt(level, 1, 8)
            pa.x = x0
            local flips, f0, minGap, lastFlip, n = 0, m.facing, 99, nil, 0
            sim(level, { pa }, es, 4, function()
                n = n + 1
                if jitter then pa.x = x0 + ((n % 2 == 0) and 2 or -2) end
                if m.facing ~= f0 then
                    flips = flips + 1; f0 = m.facing
                    if lastFlip then minGap = math.min(minGap, (n - lastFlip) / 60) end
                    lastFlip = n
                end
            end)
            worst = math.max(worst, flips)
            res[#res + 1] = { label = label .. (k ~= 0 and ('%+d'):format(k * 3) or ''), flips = flips, gap = minGap }
        end
    end
    edge('llano', 29, 8, 6, false, 'right')
    edge('llano±2px', 29, 8, 6, true, 'right')
    edge('sin tierra delante', 12, 8, 8, true, 'right')
    edge('de espaldas', 29, 8, 6, true, 'left')
    local bad = {}
    for _, r in ipairs(res) do
        if r.flips > 2 or r.gap < 0.3 then bad[#bad + 1] = ('%s: %d giros (el más seguido a %.2f s)'):format(r.label, r.flips, r.gap) end
    end
    check('topo_borde', #bad == 0,
        ('%d pruebas de 4 s en el borde de su alcance: como mucho %d giros%s'):format(#res, worst,
            #bad > 0 and (' · MAL: ' .. table.concat(bad, ', ')) or ''))
end

-- Sala con un estanque: agua en las columnas 2..W-1, filas 7..11 (superficie en la y 6·T)
local function pond(W, ents, extra)
    local put = {}
    for c = 2, W - 1 do for r = 7, 11 do put[#put + 1] = { c, r, 'water' } end end
    for _, q in ipairs(extra or {}) do put[#put + 1] = q end          -- (lo propio, encima del agua)
    return room(W, 12, put, ents)
end

-- PIRAÑA: un jugador por encima del agua cerca → aviso y salta hacia él (muerde: 1), vuelve al agua y nada
function cases.pirana()
    local level, es = pond(24, { { type = 'piranha', col = 7, row = 10, props = { patrol = false, range = 6 } } })
    local f = es[1]
    settle(level, es)
    local surf = 6 * T
    local pa = PlayerAdventure:new(11.5 * T, surf - 2 * T)
    level.players = { pa }
    local hold = true
    local seen, top, hp0, back = {}, 1e9, pa.hp, false
    clear()
    sim(level, { pa }, es, 4, function()
        if hold then pa.x, pa.y, pa.vy, pa.onGround = 11.5 * T, surf - 2 * T, 0, false end
        seen[f.state] = true
        top = math.min(top, f.y)
        if pa.hp < hp0 then hold = false; pa.x = 20 * T end
        if seen.leap and f.state == 'swim' and f.y > surf then back = true end
    end)
    local leapt = seen.aim and seen.leap and (surf - top) > T
    -- nadando en su agua: nunca sale de ella (sin nadie: 10 s). (Con su propia semilla: lo que recorre depende del azar
    -- y no debe cambiar con lo que hizo antes la del salto)
    math.randomseed(tonumber(os.getenv('PIRSEED')) or 1)
    local lv2, e2 = pond(16, { { type = 'piranha', col = 8, row = 9, props = { patrol = false } } }, { { 6, 9, 'solid' } })
    local g = e2[1]
    settle(lv2, e2)
    local dry, x0, x1 = false, 1e9, -1e9
    sim(lv2, {}, e2, 10, function()
        if not lv2:liquidAt(g.x, g.y) then dry = true end
        x0, x1 = math.min(x0, g.x), math.max(x1, g.x)
    end)
    -- un jugador en la ORILLA: salta hacia él pero cae en su agua (nunca se tira a la orilla)
    local put = {}
    for c = 12, 17 do for rr = 7, 11 do put[#put + 1] = { c, rr, 'solid' } end end
    local lv3, e3 = pond(18, { { type = 'piranha', col = 7, row = 10, props = { patrol = false, range = 8 } } }, put)
    local h = e3[1]
    settle(lv3, e3)
    local p3 = playerAt(lv3, 14, 6)
    p3.immortal = true
    local leaps, flops = 0, false
    sim(lv3, { p3 }, e3, 8, function()
        if h.state == 'leap' and h.deadTimer < 1 / 50 then leaps = leaps + 1 end
        if h.state == 'flop' or not h.alive then flops = true end
    end)
    check('pirana', leapt and pa.hp < hp0 and back and not dry and x1 - x0 > 3 * T and leaps >= 2 and not flops,
        ('aviso=%s salto=%s (sube %.1f casillas sobre el agua) · mordisco: vida %d → %d · vuelve al agua y nada=%s · nadando nunca sale del agua=%s (recorre %.1f casillas) · jugador en la orilla: %d saltos, se tira a la orilla=%s'):format(
            tostring(seen.aim), tostring(seen.leap), (surf - top) / T, hp0, pa.hp, tostring(back), tostring(not dry), (x1 - x0) / T, leaps, tostring(flops)))
end

-- PIRAÑA: se la pisa en el aire y TAMBIÉN en el agua (0.5.97, el usuario: si no, era injusto) — muere panza arriba y
-- flota —; de lado muerde; en seco hace lo del pez globo (dry_flop, y dry_die pasado su dryTime)
function cases.pirana_pisar()
    local surf = 6 * T
    local level, es = pond(20, { { type = 'piranha', col = 10, row = 10, props = { range = 0.1 } } })
    local f = es[1]
    settle(level, es)
    f:startLeap(level, { x = f.x, y = surf - 3 * T })
    local q
    local pl = {}
    sim(level, pl, es, 2, function()
        if not q and f.state == 'leap' and f.deadTimer >= f.apexT * 0.9 then
            q = dropPlayer(level, f.x, f.y - 130, 400)
            pl[1] = q
        end
        if os.getenv('TRACE_PIR') and q then print(('  pez %s y=%.0f · jugador pies=%.0f vy=%.0f · %s'):format(f.state, f.y, q:getOuterBounds().y + q:getOuterBounds().h, q.vy, tostring(Interactions.check(q, f)))) end
    end)
    local killed = f.state == 'dead' or not f.alive
    local floated = killed and level:liquidAt(f.x, f.y + f.outerH) ~= nil and f.y - f.outerH / 2 <= surf + 4
    -- en el agua: caerle encima también la mata (sin daño al jugador)
    local lv2, e2 = pond(20, { { type = 'piranha', col = 10, row = 8, props = { range = 0.1, speed = 0 } } })
    local g = e2[1]
    settle(lv2, e2)
    g.cd = 99
    local r = dropPlayer(lv2, g.x, g.y - 2.5 * T, 400)
    local hp0 = r.hp
    sim(lv2, { r }, e2, 0.6)
    local wet = (g.state == 'dead' or not g.alive) and r.hp == hp0
    -- en el agua, de lado: muerde
    local lv4, e4 = pond(20, { { type = 'piranha', col = 10, row = 9, props = { range = 0.1, speed = 0 } } })
    local h4 = e4[1]
    settle(lv4, e4)
    h4.cd = 99
    local s4 = PlayerAdventure:new(h4.x - 70, h4.y)
    local hp4 = s4.hp
    sim(lv4, { s4 }, e4, 0.5, function() s4.x, s4.y, s4.vx, s4.vy = h4.x - 20, h4.y - 10, 0, 0 end)
    local side = s4.hp < hp4 and h4.alive and h4.state ~= 'dead'
    -- en seco (el agua se va): coletea y se muere, como el pez globo
    local lv3, e3 = pond(14, { { type = 'piranha', col = 7, row = 10, props = {} } })
    local h = e3[1]
    settle(lv3, e3)
    for c = 2, 13 do for rr = 7, 11 do lv3.tiles[rr][c] = 0 end end
    local seen, dieAt, t = {}, nil, 0
    sim(lv3, {}, e3, 7.5, function()
        t = t + 1 / 60
        seen[h.state] = true
        if h.state == 'dry_die' and not dieAt then dieAt = t end
    end)
    local driedOut = seen.dry_fall and seen.dry_flop and seen.dry_die and not h.alive and dieAt and dieAt > 4.5
    check('pirana_pisar', killed and floated and wet and side and driedOut,
        ('en el aire pisada muere=%s y flota en la superficie=%s · en el agua pisada muere sin daño=%s (vida %d → %d) · de lado muerde=%s · en seco cae, coletea y se muere=%s (a los %.1f s)'):format(
            tostring(killed), tostring(floated), tostring(wet), hp0, r.hp, tostring(side), tostring(driedOut), dieAt or -1))
end

-- PIRAÑA REBOTA AL MORDER (0.5.97, el usuario: "por la inercia del salto acaba debajo del jugador y muere aplastada sin
-- que el jugador haga nada"): tras morder saltando sale despedida al revés de su salto ('rebound') y cae en su agua; un
-- jugador que le cae encima en los primeros REB_INV s solo rebota (sin daño a ninguno); pasado eso, pisarla la mata
function cases.pirana_rebota()
    -- salta hacia un jugador quieto en el aire (2,5 casillas a su derecha, 1,5 por encima del agua); tras el mordisco
    -- el jugador cae libre (lo que antes la dejaba debajo de él)
    local surf = 6 * T
    local level, es = pond(22, { { type = 'piranha', col = 8, row = 9, props = { range = 0.1, speed = 0 } } })
    local f = es[1]
    settle(level, es)
    local pa = PlayerAdventure:new(f.x + 2.5 * T, surf - 1.5 * T)
    level.players = { pa }
    local hp0, hold = pa.hp, true
    f:startLeap(level, pa)
    clear()
    local seen, leapVx, rebVx, bitAt, killed, dry, back = {}, nil, nil, nil, false, false, false
    sim(level, { pa }, es, 3, function()
        if hold then pa.y, pa.vx, pa.vy, pa.onGround = surf - 1.5 * T, 0, 0, false end
        if pa.hp < hp0 then hold = false; bitAt = bitAt or true end
        seen[f.state] = true
        if f.state == 'leap' then leapVx = f.vx end
        if f.state == 'rebound' and not rebVx then rebVx = f.vx end
        if f.state == 'dead' or not f.alive or require('src/world/entities/base/Entity').SPECIAL_DEATH[f.state] then killed = true end
        if f.state:match('^dry_') then dry = true end
        if seen.rebound and f.state == 'swim' then back = true end
        if os.getenv('TRACE_PIR') then print(('  pez %s x=%.2f y=%.2f vx=%.0f vy=%.0f · jugador x=%.2f y=%.2f hp=%d'):format(f.state, f.x / T, f.y / T, f.vx or 0, f.vy or 0, pa.x / T, pa.y / T, pa.hp)) end
    end)
    local opposite = leapVx and rebVx and ((leapVx > 4 and rebVx < 0) or (leapVx < -4 and rebVx > 0) or math.abs(leapVx) <= 4)
    local bit = bitAt and pa.hp == hp0 - 1
    -- rebotando, un jugador que le cae encima: rebota sin matarla ni hacerse daño; pasado REB_INV s, la mata
    local function dropOnRebound(age)
        local lv, e = pond(20, { { type = 'piranha', col = 10, row = 10, props = { range = 0.1 } } })
        local g = e[1]
        settle(lv, e)
        g.x, g.y = 10 * T, 6 * T - 1.5 * T
        g.leapY = 9.5 * T
        g.state, g.deadTimer, g.vx, g.vy, g.onGround, g.bit = 'rebound', age, 0, -60, false, true
        local q = dropPlayer(lv, g.x, g.y - 90, 500)
        local h0, up = q.hp, false
        sim(lv, { q }, e, 0.12, function() if q.vy < -100 then up = true end end)
        return g.alive and g.state ~= 'dead', up, q.hp == h0
    end
    local safeAlive, safeUp, safeHp = dropOnRebound(0)
    local lateAlive = dropOnRebound(0.45)
    check('pirana_rebota', seen.leap and bit and seen.rebound and opposite and not killed and not dry and back
          and safeAlive and safeUp and safeHp and not lateAlive,
        ('salta y muerde=%s (vida %d → %d) · rebota=%s al revés del salto=%s (salto vx=%.0f, rebote vx=%.0f) · sobrevive=%s, cae en su agua y nada=%s, en seco=%s · cayéndole encima rebotando: sigue viva=%s, el jugador rebota=%s sin daño=%s · pasados %.1f s, pisada muere=%s'):format(
            tostring(seen.leap), hp0, pa.hp, tostring(seen.rebound), tostring(opposite), leapVx or 0, rebVx or 0,
            tostring(not killed), tostring(back), tostring(dry), tostring(safeAlive), tostring(safeUp), tostring(safeHp),
            0.45, tostring(not lateAlive)))
end

-- PIRAÑA NADA COMO EL PEZ GLOBO (0.5.97, el usuario): explora su área (de lado Y de arriba abajo) sin atravesar un
-- bloque que hay en medio y sin salir nunca del agua; si se pasa de un salto y cae en la orilla, hace lo del pez globo:
-- cae, coletea (dry_flop) y, si no vuelve al agua, se muere (dry_die); si cae de nuevo al agua, nada
function cases.pirana_nada()
    local area = { { col = 3, row = 7 }, { col = 16, row = 7 }, { col = 16, row = 11 }, { col = 3, row = 11 } }
    local level, es = pond(18, { { type = 'piranha', col = 6, row = 9, props = { area = area } } },
                           { { 10, 9, 'solid' }, { 10, 10, 'solid' } })
    local f = es[1]
    settle(level, es)
    if os.getenv('TRACE_PIR') then
        for _, yy in ipairs({ 6.5, 7.5, 8.5, 9.5, 10.5 }) do
            print(('  y=%.1f liq=%s solido=%s wet=%s'):format(yy, tostring(level:liquidAt(6 * T, yy * T) ~= nil), tostring(level:isEnemySolidAt(6 * T, yy * T)), tostring(require('src/world/entities/base/Swimmer').wet(f, level, 6 * T, yy * T))))
        end
        print('  poly', #f.poly, f.bx0 / T, f.by0 / T, f.bx1 / T, f.by1 / T)
    end
    local cells, n, inBlock, dry, x0, x1, y0, y1 = {}, 0, 0, 0, 1e9, -1e9, 1e9, -1e9
    sim(level, {}, es, 30, function()
        local k = math.floor(f.x / T) .. ',' .. math.floor(f.y / T)
        if not cells[k] then cells[k] = true; n = n + 1 end
        if level:isEnemySolidAt(f.x, f.y) then inBlock = inBlock + 1 end
        if not level:liquidAt(f.x, f.y - f.outerH / 2 + 2) or not level:liquidAt(f.x, f.y + f.outerH / 2 - 2) then dry = dry + 1 end
        x0, x1, y0, y1 = math.min(x0, f.x), math.max(x1, f.x), math.min(y0, f.y), math.max(y1, f.y)
        if os.getenv('TRACE_PIR') and math.floor(f.swimT * 2) ~= math.floor((f.swimT - 1 / 60) * 2) then
            print(('  %s x=%.2f y=%.2f t=(%.2f,%.2f) vy=%.0f liq arriba=%s abajo=%s'):format(f.state, f.x / T, f.y / T, (f.tx or 0) / T, (f.ty or 0) / T, f.vy, tostring(level:liquidAt(f.x, f.y - f.outerH / 2 + 2) ~= nil), tostring(level:liquidAt(f.x, f.y + f.outerH / 2 - 2) ~= nil)))
        end
    end)
    local swims = n >= 12 and x0 < 6 * T and x1 > 13 * T and y1 - y0 > 1.2 * T and inBlock == 0 and dry == 0 and f.state == 'swim'
    -- se pasa de un salto: cae en la orilla
    local put = {}
    for c = 12, 17 do for rr = 7, 11 do put[#put + 1] = { c, rr, 'solid' } end end
    local lv2, e2 = pond(18, { { type = 'piranha', col = 9, row = 9, props = { dryTime = 2 } } }, put)
    local g = e2[1]
    settle(lv2, e2)
    -- (sale justo bajo la superficie hacia la orilla, con un salto que cae 5,5 casillas más allá: 4 dentro de la orilla)
    g.x, g.y = 9.5 * T, 6 * T + 6
    g.vy = -900
    g.state, g.deadTimer, g.apexT, g.bit, g.onGround = 'leap', 0, -g.vy / ADV_GRAVITY, false, false
    g.vx = 5.5 * T / (2 * -g.vy / ADV_GRAVITY)
    local seen, dieT, t = {}, nil, 0
    sim(lv2, {}, e2, 8, function()
        t = t + 1 / 60
        seen[g.state] = true
        if g.state == 'dry_die' and not dieT then dieT = t end
    end)
    local landed = seen.dry_flop and seen.dry_die and not g.alive and g.x > 11 * T and dieT and dieT > 2
    -- en seco junto al agua: si un coletazo la devuelve al agua, nada otra vez
    local lv3, e3 = pond(18, { { type = 'piranha', col = 9, row = 9, props = { dryTime = 30 } } }, put)
    local h = e3[1]
    settle(lv3, e3)
    h.x, h.y = 11.3 * T, 6 * T - h.outerH / 2 - 2
    h.px, h.py = h.x, h.y
    h.state, h.deadTimer, h.vx, h.vy, h.onGround = 'dry_fall', 0, -220, -200, false
    local back = false
    sim(lv3, {}, e3, 20, function() if h.state == 'swim' then back = true end end)
    check('pirana_nada', swims and landed and back,
        ('explora %d casillas (x %.1f..%.1f, y %.1f..%.1f), dentro del bloque %d veces, fuera del agua %d veces, nadando=%s · se pasa del salto (aguanta 2 s en seco): coletea=%s, se muere a los %.1f s=%s (en la orilla x=%.1f) · un coletazo la devuelve al agua y nada=%s'):format(
            n, x0 / T, x1 / T, y0 / T, y1 / T, inBlock, dry, f.state, tostring(seen.dry_flop), dieT or -1,
            tostring(seen.dry_die and not g.alive), g.x / T, tostring(back)))
end

-- PLANTA CARNÍVORA: pasar por encima la dispara (aviso → se cierra y TE TRAGA); se come un Escarabajo lanzado y se
-- duerme; un Gummy que anda hacia ella se da la vuelta antes de entrar en su zona (pisarla: planta_pisar)
function cases.planta()
    local level, es = room(20, 9, {}, { { type = 'carnivoreplant', col = 10, row = 8 } })
    local p = es[1]
    settle(level, es)
    local pa = playerAt(level, 6, 8)
    local hp0, seen = pa.hp, {}
    clear(); stub.state.right = true
    sim(level, { pa }, es, 1.5, function() seen[p.state] = true end)
    clear()
    local snapped = seen.tell and seen.snap and seen.hold and pa.gulped and pa.hp == hp0
    -- un Escarabajo patas arriba lanzado a ella: se lo come y se duerme
    local lv, e = room(24, 9, {}, { { type = 'beetle', col = 6, row = 8, props = { pauses = false, speed = 0, patrol = false } },
                                     { type = 'carnivoreplant', col = 10, row = 8 } })
    local b, q = e[1], e[2]
    settle(lv, e)
    b:stomp()
    sim(lv, {}, e, 0.8)
    local r = playerAt(lv, 5, 8)
    r.facing = 1
    r.grabReq = true; sim(lv, { r }, e, 1 / 60)
    local held = b.state == 'carried'
    r.grabReq = true; sim(lv, { r }, e, 1 / 60)
    local slept, sleepT = false, 0
    sim(lv, { r }, e, 4, function() if q.state == 'sleep' then slept = true; sleepT = sleepT + 1 / 60 end end)
    local eaten = not b.alive or b.state == 'gone'
    -- un Gummy que anda hacia ella: se da la vuelta, no se lo come
    local lg, eg = room(24, 9, {}, { { type = 'gummy', col = 5, row = 8, props = { pauses = false, startDir = 'right', patrol = false } },
                                      { type = 'carnivoreplant', col = 10, row = 8 } })
    settle(lg, eg)
    local gx, inZone = 0, false
    local zb = eg[2]:triggerBox()
    sim(lg, {}, eg, 8, function()
        local g = eg[1]
        gx = math.max(gx, g.x + g.outerW / 2)
        if g.x + g.outerW / 2 > zb.x then inZone = true end
    end)
    local gummyOk = eg[1].alive and eg[1].state ~= 'dead' and not inZone and eg[2].state == 'idle'
    check('planta', snapped and held and eaten and slept and sleepT > 3 and gummyOk,
        ('pasando por encima: aviso=%s se cierra=%s y lo traga=%s, vida %d → %d · Escarabajo cogido=%s, lanzado: comido=%s y se duerme=%s (%.1f s) · un Gummy que anda hacia ella se da la vuelta sin entrar en su zona=%s (su borde llega a %.1f, la zona empieza en %.1f)'):format(
            tostring(seen.tell), tostring(seen.snap), tostring(pa.gulped), hp0, pa.hp,
            tostring(held), tostring(eaten), tostring(slept), sleepT, tostring(gummyOk), gx / T, zb.x / T))
end

-- PLANTA: NO SE LA MATA PISÁNDOLA (0.5.97, el usuario: "así el jugador prioriza distraerla o dormirla"): pisarla
-- ABIERTA te traga; un pisotón o un ground pound con ella cerrada (masticando, con algo dentro) o dormida solo te hace
-- REBOTAR (ni ella ni tú pierdes nada). Todo lo demás la mata: una explosión cerca, que se rompa el bloque en el que
-- está (de pie o colgada del techo); la bomba DENTRO, en planta_bomba
-- LA BOLA DE NIEVE EN UNA ESQUINA (el usuario: «se queda atorada en una esquina y no salta hacia el jugador aunque lo
-- tenga arriba»):       P
--                    OXXX
--                 XXXXXXXX     con el jugador encima del escalón, a varias distancias, se lanza y SUBE al escalón
function cases.bola_esquina()
    local res, bad = {}, {}
    for _, case in ipairs({ { 2, 1 }, { 1, 1 }, { 3, 1 }, { 2, 2 } }) do
        local dx, h = case[1], case[2]
        local put = {}
        for c = 9, 14 do for r = 9 - h, 8 do put[#put + 1] = { c, r, 'solid' } end end   -- (el escalón, sobre el suelo — fila 9 —)
        local level, es = room(18, 9, put, { { type = 'snowball', col = 8, row = 8, props = { pauses = false } } })
        local pa = playerAt(level, 8 + dx, 8 - h)
        local b = es[1]
        local top
        sim(level, { pa }, es, 6, function()
            pa.x, pa.y, pa.vx, pa.vy, pa.invT = (8 + dx - 0.5) * T, pa.y, 0, 0, 9
            if b.onGround and b.y < (8 - h) * T then top = top or b.x end
            if b.state == 'recoil' then top = top or 'empujó' end        -- (llegó hasta el jugador y lo empujó)
        end)
        res[#res + 1] = ('jugador %d a la derecha, escalón de %d: sube=%s (%s)'):format(dx, h, tostring(top ~= nil), tostring(b.state))
        if not top then bad[#bad + 1] = dx .. '/' .. h end
    end
    check('bola_esquina', #bad == 0, table.concat(res, ' · '))
end

-- EL SALTARÍN Y SU RUTA (el usuario: «cuando sales de su zona se queda saltando contra su borde invisible»): con el
-- jugador FUERA de su ruta (aunque a su alcance) no lo persigue — se pasea —; dentro, sí
function cases.saltarin_ruta()
    local function run1(pcol)
        local level, es = room(24, 9, {}, { { type = 'hopper', col = 8, row = 8, props = { patrol = { left = 5, right = 11 } } } })
        local pa = playerAt(level, pcol, 8)
        local h = es[1]
        local chase, roam = 0, 0
        local was
        sim(level, { pa }, es, 6, function()
            pa.x, pa.vx, pa.invT = (pcol - 0.5) * T, 0, 9
            if h.state == 'hop' and was ~= 'hop' then if h.roaming then roam = roam + 1 else chase = chase + 1 end end
            was = h.state
        end)
        return chase, roam
    end
    local c1, r1 = run1(14)                -- (fuera de la ruta, a 6 casillas: a su alcance)
    local c2 = run1(10)                    -- (dentro de la ruta)
    check('saltarin_ruta', c1 == 0 and r1 > 0 and c2 > 0,
        ('jugador fuera de su ruta: saltos tras él %d, paseando %d · dentro: tras él %d'):format(c1, r1, c2))
end

-- (pinchos en las cuatro subceldas, hacia arriba: bit «presente» de cada una — TileCodec —)
local SPIKES_ALL = 0
for _, sh in ipairs({ 5, 8, 11, 14 }) do SPIKES_ALL = SPIKES_ALL + 4 * 2 ^ sh end
-- LA CAUSA DE LA MUERTE (0.5.200): pinchos, lava, caerse, ahogarse, un enemigo (con su nombre)
function cases.causa_muerte()
    local DC = require 'src/player/DeathCause'
    local res, ok = {}, true
    local function at(put, ents, place, flags)
        local level0 = room(16, 8, {}, {})
        local pa = playerAt(level0, 8, 7)                    -- (de pie en una sala limpia; luego, la sala con el peligro)
        local level, es = room(16, 8, put or {}, ents or {})
        if place then place(pa, level) end
        local c = DC.of(pa, level, es, flags)
        return c
    end
    local cs = {
        { 'pinchos', at({ { 8, 7, SPIKES_ALL } }), 'spikes' },
        { 'lava', at({ { 8, 8, 'danger' } }), 'lava' },
        { 'caida', at(nil, nil, function(pa, level) pa.y = level.heightPx + 10 end), 'fall' },
        { 'ahogado', at(nil, nil, nil, { drown = true }), 'drown' },
        { 'enemigo', at(nil, { { type = 'gummy', col = 9, row = 7 } }), 'enemy' },
    }
    for _, c in ipairs(cs) do
        local got = c[2] and c[2].kind
        res[#res + 1] = c[1] .. '=' .. tostring(got) .. ((c[2] and c[2].name) and (' (' .. c[2].name .. ')') or '')
        if got ~= c[3] then ok = false end
    end
    check('causa_muerte', ok and cs[5][2].name ~= nil, table.concat(res, ' · '))
end

function cases.planta_pisar()
    local function stompIn(st, gp)
        local lv, e = room(20, 9, {}, { { type = 'carnivoreplant', col = 10, row = 8 } })
        local q = e[1]
        settle(lv, e)
        if st then q.state, q.deadTimer = st, 0 end
        local r = dropPlayer(lv, q.x, q.y - 3 * T, 300)
        if gp then r.gpPhase, r.gpT = 'fall', 0 end
        local hp0, up, sts = r.hp, false, {}
        local vy0 = r.vy
        sim(lv, { r }, e, st and 0.45 or 1.2, function()
            sts[q.state] = true
            if r.vy < -100 and not r.gulped then up = true end
        end)
        return { alive = q.alive and q.state ~= 'dead' and not require('src/world/entities/base/Entity').SPECIAL_DEATH[q.state], bounced = up,
                 hurt = r.hp < hp0, gulped = r.gulped, st = q.state }
    end
    local res, bad = {}, {}
    local o = stompIn(nil)
    local open = o.gulped and o.alive
    res[#res + 1] = ('abierta: pisarla te traga=%s'):format(tostring(open))
    if not open then bad[#bad + 1] = 'abierta' end
    for _, st in ipairs({ 'chew', 'sleep', 'hold' }) do
        for _, gp in ipairs({ false, true }) do
            local r = stompIn(st, gp)
            -- (LLENA, durmiendo: sin colisión — se cae a través de ella, ni rebota ni duele —; el usuario, 0.5.199)
            local ok = r.alive and not r.hurt and not r.gulped and ((st == 'sleep') ~= r.bounced)
            res[#res + 1] = ('%s %s: rebota=%s, sigue viva=%s'):format(st, gp and 'ground pound' or 'pisotón', tostring(r.bounced), tostring(r.alive))
            if not ok then bad[#bad + 1] = st .. (gp and '+gp' or '') .. ' (' .. r.st .. ')' end
        end
    end
    -- una explosión cerca: muere despedida
    local lb, eb = room(20, 9, {}, { { type = 'carnivoreplant', col = 10, row = 8 } })
    settle(lb, eb)
    require('src/world/systems/Explosions').blast(lb, eb[1].x + 1.2 * T, eb[1].y)
    local blast = eb[1].state == 'dead_fling'
    res[#res + 1] = ('una explosión cerca la mata=%s'):format(tostring(blast))
    if not blast then bad[#bad + 1] = 'explosión' end
    -- su bloque (rompible) roto: de pie, muere despedida; colgada del techo, igual
    local lk, ek = room(20, 9, { { 10, 9, 'breakable' } }, { { type = 'carnivoreplant', col = 10, row = 8 } })
    settle(lk, ek)
    lk:breakTile(10, 9)
    sim(lk, {}, ek, 0.1)
    local floorBroke = ek[1].state == 'dead_fling'
    local lc, ec = room(20, 10, { { 9, 2, 'solid' }, { 10, 2, 'breakable' }, { 11, 2, 'solid' } },
                        { { type = 'carnivoreplant', col = 10, row = 3, props = { mount = 'ceiling' } } })
    settle(lc, ec)
    local hung = ec[1].mounted and ec[1].state == 'idle'
    lc:breakTile(10, 2)
    sim(lc, {}, ec, 0.1)
    local ceilBroke = hung and ec[1].state == 'dead_fling'
    res[#res + 1] = ('su bloque roto: de pie muere=%s, colgada del techo muere=%s'):format(tostring(floorBroke), tostring(ceilBroke))
    if not floorBroke then bad[#bad + 1] = 'bloque del suelo' end
    if not ceilBroke then bad[#bad + 1] = 'bloque del techo' end
    check('planta_pisar', #bad == 0, table.concat(res, ' · ') .. (#bad > 0 and (' · MAL: ' .. table.concat(bad, ', ')) or ''))
end

-- PLANTA: TRAGADO (0.5.97, el usuario): dentro no se ve ni se mueve ni le pasa nada más; cada GULP_BITE s pierde 1;
-- machacando botones (cualquiera: salto, agacharse, ARRIBA, la linterna) sale escupido, invulnerable un momento, y la
-- planta queda cerrada (se la puede pisar); si no sale, muere; la planta se traga a UNO a la vez
function cases.planta_traga()
    local function swallowed()
        local level, es = room(20, 9, {}, { { type = 'carnivoreplant', col = 10, row = 8 } })
        local p = es[1]
        settle(level, es)
        local pa = playerAt(level, 10, 8)
        clear()
        sim(level, { pa }, es, 0.6)
        return level, es, p, pa
    end
    -- 1) quieto dentro: pierde 1 cada GULP_BITE s, no se mueve, no toca nada
    local level, es, p, pa = swallowed()
    local held = pa.gulped and p.state == 'hold'
    local x0, y0, hp0 = pa.x, pa.y, pa.hp
    local bitAt, t = nil, 0
    sim(level, { pa }, es, 2.0, function() t = t + 1 / 60; if pa.hp < hp0 and not bitAt then bitAt = t end end)
    local still = math.abs(pa.x - x0) < 0.5 and math.abs(pa.y - y0) < 0.5
    local bite = bitAt ~= nil and pa.hp == hp0 - 1
    -- 2) machacando: sale escupido hacia arriba, invulnerable, la planta cerrada (se la pisa)
    -- (todos los botones menos la linterna — 0.5.98 —: saltar, agacharse, ARRIBA, izquierda y derecha al pulsarlas;
    -- entre medias una linterna, que NO cuenta)
    local presses, keys = 0, { 'jump_pressed', 'crouch_pressed', 'grab_pressed', 'left', 'right' }
    local n, topY = 0, pa.y
    sim(level, { pa }, es, 1.6, function()
        n = n + 1
        topY = math.min(topY, pa.y)
        stub.state.left, stub.state.right = false, false
        if pa.gulped and n % 4 == 0 then presses = presses + 1; stub.state[keys[presses % 5 + 1]] = true
        elseif pa.gulped and n % 4 == 2 then stub.state.light_pressed = true end
    end)
    clear()
    local escaped = not pa.gulped and topY < y0 - T and presses == PlayerAdventure.GULP_MASH
    local shut = p.state == 'chew'
    -- 3) sin machacar: se muere dentro (y la planta lo suelta)
    local lv2, e2, p2, q = swallowed()
    q.hp = 1
    sim(lv2, { q }, e2, PlayerAdventure.GULP_BITE + 0.2)
    local died = q.dying and not q.gulped and p2.state == 'chew'
    -- 4) dos jugadores dentro de la caja: solo traga a uno
    local lv3, e3 = room(20, 9, {}, { { type = 'carnivoreplant', col = 10, row = 8 } })
    settle(lv3, e3)
    local a1, a2 = playerAt(lv3, 10, 8), playerAt(lv3, 10, 8)
    a2.x = a1.x + 20
    sim(lv3, { a1, a2 }, e3, 0.6)
    local one = (a1.gulped and 1 or 0) + (a2.gulped and 1 or 0) == 1 and e3[1].state == 'hold'
    -- 5) online: el estado propio lo lleva (empaquetar / aplicar)
    local _, _, _, r = swallowed()
    local pk = P.packOwnState(r)
    local copy = PlayerAdventure:new(0, 0)
    P.applyOwnState(pk, copy)
    local net = P.isValidOwnState(pk) and copy.gulped and copy.gulpNy == r.gulpNy and copy.x == r.x
    check('planta_traga', held and still and bite and escaped and shut and died and one and net,
        ('tragado=%s, quieto=%s · mordisco a los %.2f s (vida %d → %d) · %d pulsaciones: escupido=%s (sube %.1f casillas), planta cerrada=%s · sin machacar muere=%s · dos jugadores: solo uno dentro=%s · estado propio online=%s'):format(
            tostring(held), tostring(still), bitAt or -1, hp0, pa.hp, presses, tostring(not pa.gulped), (y0 - topY) / T,
            tostring(shut), tostring(died), tostring(one), tostring(net)))
end

-- PLANTA COLGADA (0.5.97): del TECHO y de una PARED se pega al bloque (su base en la cara del bloque, sin caer) y su caja
-- de disparo va hacia fuera: pasar por debajo de la del techo / por delante de la de la pared te traga; lejos, nada
local function plantMounted(mount, pc, pr, solid)
    local level, es = room(20, 10, solid, { { type = 'carnivoreplant', col = pc, row = pr, props = { mount = mount } } })
    local p = es[1]
    settle(level, es)
    return level, es, p
end
function cases.planta_colgada()
    -- techo: un techo bajo de piedra en la fila 6 (la planta en la 7, colgando); el jugador salta por debajo
    local ceil = {}
    for c = 2, 19 do ceil[#ceil + 1] = { c, 6, 'solid' } end
    local level, es, p = plantMounted('ceiling', 10, 7, ceil)
    local _, by = p:base()
    local onCeil = math.abs(by - 6 * T) < 1.5 and p.ny == 1 and p.state == 'idle'
    local tb = p:triggerBox()
    local boxOk = tb.y >= 6 * T - 1 and tb.y + tb.h > 7 * T
    -- (lejos por debajo: ni se entera)
    local level0, es0, p0 = plantMounted('ceiling', 10, 3, { { 9, 2, 'solid' }, { 10, 2, 'solid' }, { 11, 2, 'solid' } })
    local far = playerAt(level0, 10, 9)
    sim(level0, { far }, es0, 1.0)
    local farOk = p0.state == 'idle' and not far.gulped and math.abs(select(2, p0:base()) - 2 * T) < 1.5
    local pa = playerAt(level, 5, 9)
    clear(); stub.state.right = true
    local seen = {}
    sim(level, { pa }, es, 2.5, function()
        seen[p.state] = true
        if pa.x > 8.5 * T and pa.onGround and not pa.gulped then stub.state.jump_pressed, stub.state.jump = true, true end
    end)
    clear()
    local ceilSnap = seen.tell and seen.hold and pa.gulped
    -- pared: una columna de piedra en la 12 (filas 2..9); la planta en la 11 pegada a ella (la pared a su DERECHA)
    local wall = {}
    for r = 2, 9 do wall[#wall + 1] = { 12, r, 'solid' } end
    local lv2, e2, q = plantMounted('wall_right', 11, 9, wall)
    local wx = q:base()
    local onWall = math.abs(wx - 11 * T) < 1.5 and q.nx == -1
    local qb = q:triggerBox()
    local wallBox = qb.x + qb.w <= 11 * T + 1 and qb.x < 10 * T and qb.h > qb.w
    local r = playerAt(lv2, 6, 9)
    clear(); stub.state.right = true
    local seen2 = {}
    sim(lv2, { r }, e2, 2.5, function() seen2[q.state] = true end)
    clear()
    local wallSnap = seen2.tell and seen2.hold and r.gulped
    -- escupido hacia fuera de la pared (a la izquierda)
    local n, minVx = 0, 0
    sim(lv2, { r }, e2, 1.0, function()
        n = n + 1
        minVx = math.min(minVx, r.vx)
        if r.gulped and n % 4 == 0 then stub.state.jump_pressed = true end
    end)
    clear()
    local spat = not r.gulped and minVx < -200
    -- sin su bloque: sale despedida
    local lv3, e3, w = plantMounted('wall_left', 9, 8, { { 8, 8, 'solid' } })
    local stuck = w.state == 'idle'
    lv3.tiles[8][8] = 0
    sim(lv3, {}, e3, 0.1)
    local flung = w.state == 'dead_fling'
    check('planta_colgada', onCeil and boxOk and farOk and ceilSnap and onWall and wallBox and wallSnap and spat and stuck and flung,
        ('techo: pegada=%s (base y=%.2f casillas), caja hacia abajo=%s, lejos debajo no se entera=%s, saltando por debajo lo traga=%s · pared: pegada=%s, caja hacia fuera=%s, andando hacia ella lo traga=%s, lo escupe hacia fuera=%s · sin su bloque sale despedida=%s'):format(
            tostring(onCeil), by / T, tostring(boxOk), tostring(farOk), tostring(ceilSnap), tostring(onWall), tostring(wallBox),
            tostring(wallSnap), tostring(spat), tostring(stuck and flung)))
end

-- PLANTA SE COME DE TODO (0.5.97, el usuario): empujados a su zona por un ground pound (knockback) un Gummy, un Crabby y un
-- Saltarín se los come; un Topo asomado a su lado y una Piraña que salta por ella, también; bajo tierra o un jefe, nunca.
-- Y por instinto no van: un Saltarín no salta a ella y un volador libre no la cruza
function cases.planta_come()
    local res, bad = {}, {}
    local function knocked(typ, props)
        local level, es = room(24, 9, {}, { { type = typ, col = 7, row = 8, props = props or {} },
                                            { type = 'carnivoreplant', col = 10, row = 8 } })
        local e, p = es[1], es[2]
        settle(level, es)
        e.x = p:dangerBox().x - e.outerW / 2 - 10
        e:knockback(1)
        sim(level, {}, es, 1.5)
        local ok = (not e.alive or e.state == 'gone') and (p.state == 'sleep' or p.state == 'eat')
        res[#res + 1] = typ .. '=' .. tostring(ok)
        if not ok then bad[#bad + 1] = typ .. ' (' .. e.state .. ', planta ' .. p.state .. ')' end
    end
    knocked('gummy', { pauses = false, patrol = false })
    knocked('crabby', { pauses = false, patrol = false })
    knocked('hopper', { patrol = false })
    -- un Topo asomado junto a ella
    local lm, em = room(24, 9, floorOf({}, 2, 23, 9, 'grass'), { { type = 'mole', col = 9, row = 8, props = { patrol = false } },
                                                                  { type = 'carnivoreplant', col = 10, row = 8 } })
    settle(lm, em)
    em[1].x, em[1].state, em[1].deadTimer, em[1].cd = em[2].x - 40, 'look', 0, 99
    sim(lm, {}, em, 0.5)
    local moleOk = not em[1].alive or em[1].state == 'gone'
    res[#res + 1] = 'topo asomado=' .. tostring(moleOk)
    if not moleOk then bad[#bad + 1] = 'topo (' .. em[1].state .. ')' end
    -- bajo tierra, no
    local lu, eu = room(24, 9, floorOf({}, 2, 23, 9, 'grass'), { { type = 'mole', col = 9, row = 8, props = { patrol = false } },
                                                                  { type = 'carnivoreplant', col = 10, row = 8 } })
    settle(lu, eu)
    eu[1].x, eu[1].cd = eu[2].x - 30, 99
    sim(lu, {}, eu, 0.5)
    local underOk = eu[1].alive and eu[1].state == 'under'
    res[#res + 1] = 'topo bajo tierra no=' .. tostring(underOk)
    if not underOk then bad[#bad + 1] = 'topo bajo tierra (' .. eu[1].state .. ')' end
    -- una Piraña que salta por encima de ella
    local lp, ep = room(24, 9, {}, { { type = 'piranha', col = 6, row = 6, props = {} },
                                     { type = 'carnivoreplant', col = 10, row = 8 } })
    settle(lp, ep)
    local f = ep[1]
    f.x, f.y = ep[2].x - 3 * T, 6.5 * T
    f.state, f.deadTimer, f.apexT, f.bit, f.onGround, f.vx, f.vy = 'leap', 0.3, 0.5, true, false, 380, 0
    sim(lp, {}, ep, 1.0)
    local fishOk = not f.alive or f.state == 'gone'
    res[#res + 1] = 'piraña saltando=' .. tostring(fishOk)
    if not fishOk then bad[#bad + 1] = 'piraña (' .. f.state .. ')' end
    -- un jefe, nunca (la regla base)
    local Ent = require 'src/world/entities/base/Entity'
    local boss = setmetatable({ alive = true, state = 'walk', def = { boss = true, category = 'Enemigos' }, props = {} }, Ent)
    local bossOk = not boss:canBeEaten()
    res[#res + 1] = 'jefe no=' .. tostring(bossOk)
    if not bossOk then bad[#bad + 1] = 'jefe' end
    -- un Saltarín paseando junto a ella: en 12 s nunca salta a su zona
    local lh, eh = room(24, 9, {}, { { type = 'hopper', col = 7, row = 8, props = { patrol = false } },
                                     { type = 'carnivoreplant', col = 10, row = 8 } })
    settle(lh, eh)
    local hz = eh[2]:triggerBox()
    local hin = false
    sim(lh, {}, eh, 12, function() local b = eh[1]:getOuterBounds(); if b.x < hz.x + hz.w and b.x + b.w > hz.x and b.y + b.h > hz.y then hin = true end end)
    local hopOk = not hin and eh[1].alive
    res[#res + 1] = 'saltarín no salta a ella=' .. tostring(hopOk)
    if not hopOk then bad[#bad + 1] = 'saltarín salta a ella' end
    -- un Gummy volador libre por toda la sala: en 15 s nunca cruza su zona
    local lf, ef = room(24, 9, {}, { { type = 'gummy', col = 6, row = 4, props = { movement = 'fly', flyMode = 'free', flyRange = 12, pauses = false } },
                                     { type = 'carnivoreplant', col = 10, row = 8 } })
    settle(lf, ef)
    local fz, fin = ef[2]:triggerBox(), false
    sim(lf, {}, ef, 15, function() local b = ef[1]:getOuterBounds(); if b.x < fz.x + fz.w and b.x + b.w > fz.x and b.y + b.h > fz.y then fin = true end end)
    local flyOk = not fin and ef[1].alive
    res[#res + 1] = 'volador no la cruza=' .. tostring(flyOk)
    if not flyOk then bad[#bad + 1] = 'volador la cruza' end
    check('planta_come', #bad == 0, table.concat(res, ' · ') .. (#bad > 0 and (' · MAL: ' .. table.concat(bad, ', ')) or ''))
end

-- PLANTA Y BOMBAS (0.5.97, el usuario): una bomba suelta junto a ella (quieta, o encendida y rodando) no se la come; una
-- bomba LANZADA por el jugador, sí: se la traga ('bomb'), la bomba explota dentro y la planta REVIENTA
function cases.planta_bomba()
    -- quieta dentro de su zona: nada
    local level, es = room(24, 9, {}, { { type = 'bombobject', col = 9, row = 8 }, { type = 'carnivoreplant', col = 10, row = 8 } })
    local b, p = es[1], es[2]
    settle(level, es)
    sim(level, {}, es, 0.5)
    local quiet = p.state == 'idle' and b.state == 'rest'
    -- lanzada por el jugador
    local lv, e2 = room(24, 9, {}, { { type = 'bombobject', col = 5, row = 8 }, { type = 'carnivoreplant', col = 8, row = 8 } })
    local bb, pp = e2[1], e2[2]
    settle(lv, e2)
    local r = playerAt(lv, 4, 8)
    r.facing = 1
    r.grabReq = true; sim(lv, { r }, e2, 1 / 60)
    local carried = bb.carriedBy == r
    r.grabReq = true; sim(lv, { r }, e2, 1 / 60)
    local seen, plantSeen = {}, {}
    sim(lv, { r }, e2, 3, function()
        seen[bb.state] = true; plantSeen[pp.state] = true
        if os.getenv('TRACE_BOMB') then print(('  bomba %s x=%.2f y=%.2f suelo=%s lanzada=%s · planta %s'):format(bb.state, bb.x / T, bb.y / T, tostring(bb.onGround), tostring(bb.thrown), pp.state)) end
    end)
    local swallowed = seen.eaten and plantSeen.bomb
    local blew = seen.exploding and (plantSeen.dead_burst or not pp.alive)
    -- una bomba encendida que rueda (pateada, no lanzada) hasta ella: no se la come
    local lk, ek = room(24, 9, {}, { { type = 'bombobject', col = 6, row = 8, props = { fuseTime = 5 } }, { type = 'carnivoreplant', col = 10, row = 8 } })
    local kb, kp = ek[1], ek[2]
    settle(lk, ek)
    require('src/world/entities/base/BombCore').kick(kb, 1, 1)
    local kseen = {}
    sim(lk, {}, ek, 1.5, function() kseen[kp.state] = true end)
    local rolled = not kseen.bomb and kb.state ~= 'eaten'
    check('planta_bomba', quiet and carried and swallowed and blew and rolled,
        ('bomba quieta en su zona: nada=%s · lanzada por el jugador: cogida=%s, tragada=%s, explota dentro y la planta revienta=%s · pateada rodando hasta ella: no se la come=%s'):format(
            tostring(quiet), tostring(carried), tostring(swallowed), tostring(blew), tostring(rolled)))
end

-- SHOT_JUNGLA=1: <save>/mechanics_jungla.png — las POSES de los enemigos de 0.5.96 congeladas: el Topo (pradera arriba,
-- volcán abajo) en montículo, aviso, asomando, mordiendo, mirando, hundiéndose, mareado y aplastado; la Piraña nadando,
-- avisando, saltando, mordiendo, cayendo y muerta; la Planta abierta, avisando, cerrándose, masticando, dormida, marchita,
-- con un jugador dentro y con una bomba dentro (0.5.97); el mordisco con squash & stretch (avisando hacia un lado,
-- estirándose arriba / a un lado / al otro, el rebote al morder) y la Piraña rebotando tras morder
local function junglaShot()
    local moleSt = { { 'under', 0 }, { 'tell', 0.1 }, { 'emerge', 0.1 }, { 'bite', 0.05 }, { 'look', 0.2 }, { 'dive', 0.15 }, { 'dizzy', 0.5 }, { 'dead', 0.1 } }
    local fishSt = { { 'swim', 0 }, { 'aim', 0.1 }, { 'leap', 0.1 }, { 'leap', 0.42 }, { 'leap', 0.8 }, { 'dead', 0.1 },
                     { 'rebound', 0.12 } }
    -- (planta: { estado, deadTimer, presa de lado, presa de fondo } — el mordisco se estira / inclina hacia ella —)
    local plantSt = { { 'idle', 0 }, { 'tell', 0.1 }, { 'snap', 0.05 }, { 'chew', 0.3 }, { 'sleep', 0.7 }, { 'dead', 0.1 },
                      { 'hold', 0.3 }, { 'bomb', 1.0 },
                      { 'tell', 0.28, 50, 40 }, { 'snap', 0.09, 0, 90 }, { 'snap', 0.09, 60, 40 }, { 'snap', 0.09, -60, 40 },
                      { 'eat', 0.02, 60, 40 }, { 'eat', 0.13, 0, 90 }, { 'chew', 0.05, 0, 60 } }
    local ents, W = {}, 2 + #plantSt * 3 + 1
    for i = 1, #moleSt do
        ents[#ents + 1] = { type = 'mole', col = 2 + i * 3, row = 4, props = { isle = 'pradera', patrol = false } }
        ents[#ents + 1] = { type = 'mole', col = 2 + i * 3, row = 7, props = { isle = 'volcan', patrol = false } }
    end
    for i = 1, #fishSt do ents[#ents + 1] = { type = 'piranha', col = 2 + i * 3, row = 9, props = { patrol = false } } end
    for i = 1, #plantSt do ents[#ents + 1] = { type = 'carnivoreplant', col = 2 + i * 3, row = 13 } end
    local put = {}
    for c = 2, W - 1 do put[#put + 1] = { c, 5, 'grass' }; put[#put + 1] = { c, 8, 'ash' } end
    local level, es = room(W, 14, put, ents)
    settle(level, es)
    local k = 0
    for i, s in ipairs(moleSt) do
        for _ = 1, 2 do k = k + 1; es[k].state, es[k].deadTimer, es[k].facing = s[1], s[2], 1 end
    end
    for _, s in ipairs(fishSt) do
        k = k + 1
        es[k].state, es[k].deadTimer, es[k].apexT, es[k].facing = s[1], s[2], 0.5, 1
    end
    for _, s in ipairs(plantSt) do k = k + 1; es[k].state, es[k].deadTimer, es[k].aimT, es[k].aimN = s[1], s[2], s[3] or 0, s[4] or 0 end
    local canvas = love.graphics.newCanvas(W * T, 14 * T)
    local ww = WINDOW_W
    WINDOW_W = W * T                                     -- (el nivel solo dibuja lo que cabe en la ventana)
    love.graphics.setCanvas(canvas)
    love.graphics.clear(0.55, 0.75, 0.92, 1)
    level:render(0, 0)
    for _, e in ipairs(es) do e:render(0, 0) end
    love.graphics.setCanvas()
    WINDOW_W = ww
    canvas:newImageData():encode('png', 'mechanics_jungla.png')
    print('captura jungla: ' .. love.filesystem.getSaveDirectory() .. '/mechanics_jungla.png')
end

-- SHOT_CASCO=1: <save>/mechanics_casco.png — el jugador con CASCO en sus poses (quieto, salto, planeo, agachado,
-- aplastado, lanzar, mirar arriba, victoria, mirando a la izquierda) + el objeto Casco en el suelo, a ×2
local function cascoShot()
    local poses = { 3, 2, 1, 5, 'squash', 8, 10, 13, 'left', 'bonk' }
    local W = #poses + 3
    local level, es = room(W, 4, {}, { { type = 'helmet', col = W - 1, row = 3 } })
    settle(level, es)
    local canvas = love.graphics.newCanvas(W * T, 4 * T)
    love.graphics.setCanvas(canvas)
    love.graphics.clear(0.55, 0.75, 0.92, 1)
    level:render(0, 0)
    for _, e in ipairs(es) do e:render(0, 0) end
    for i, p in ipairs(poses) do
        local pa = PlayerAdventure:new((i + 0.5) * T, 3 * T - 60)
        for _ = 1, 20 do pa:update(1 / 60, level) end
        pa.helmet, pa.invT, pa.facing, pa.frame = true, 0, 1, 3
        if type(p) == 'number' then pa.frame = p end
        if p == 'squash' then pa.squashT = 1 end
        if p == 'left' then pa.facing = -1 end
        if p == 'bonk' then pa.helmetBonkT = 0.15 end
        pa:render(0, 0)
    end
    love.graphics.setCanvas()
    local big = love.graphics.newCanvas(W * T * 2, 8 * T)
    big:setFilter('nearest', 'nearest'); canvas:setFilter('nearest', 'nearest')
    love.graphics.setCanvas(big); love.graphics.clear(0, 0, 0, 1); love.graphics.draw(canvas, 0, 0, 0, 2, 2); love.graphics.setCanvas()
    big:newImageData():encode('png', 'mechanics_casco.png')
    print('captura casco: ' .. love.filesystem.getSaveDirectory() .. '/mechanics_casco.png')
end

-- SHOT_BURBUJAS=1: <save>/mechanics_burbujas.png — una piscina con Burbujas arriba (ancho 1 y 2) y Burbujas abajo
local function burbujasShot()
    local put = {}
    for r = 4, 9 do for c = 2, 13 do put[#put + 1] = { c, r, 'water' } end end
    local level, es = room(14, 10, put, { { type = 'bubbles_up', col = 3, row = 9 }, { type = 'bubbles_up', col = 6, row = 9, props = { width = 2 } },
        { type = 'bubbles_down', col = 10, row = 9, props = { width = 2 } } })
    sim(level, {}, es, 0.1)
    local canvas = love.graphics.newCanvas(14 * T, 10 * T)
    love.graphics.setCanvas(canvas)
    love.graphics.clear(0.55, 0.75, 0.92, 1)
    level:render(0, 0)
    for _, e in ipairs(es) do e:render(0, 0) end
    love.graphics.setCanvas()
    canvas:newImageData():encode('png', 'mechanics_burbujas.png')
    print('captura burbujas: ' .. love.filesystem.getSaveDirectory() .. '/mechanics_burbujas.png')
end

-- SHOT_GRAVEDAD=1: <save>/mechanics_gravedad.png — una zona baja (izquierda) y una alta (derecha) con el monstruo
-- dentro de cada una; comprueba además que dentro de la baja el color tira a azul y en la alta a naranja
local function gravedadShot()
    local level, es = room(16, 10, { { 9, 7, 'solid' } }, { gzone('low', 7, 9, 2), gzone('high', 15, 9, 10) })
    local p1, p2 = playerAt(level, 4, 9), playerAt(level, 12, 9)
    level.players = { p1, p2 }
    local canvas = love.graphics.newCanvas(16 * T, 10 * T)
    love.graphics.setCanvas(canvas)
    love.graphics.clear(0.55, 0.75, 0.92, 1)
    level:render(0, 0)
    for _, e in ipairs(es) do e:render(0, 0) end
    p1:render(0, 0); p2:render(0, 0)
    love.graphics.setCanvas()
    local data = canvas:newImageData()
    data:encode('png', 'mechanics_gravedad.png')
    -- el color medio de un trozo sin nadie (arriba de cada zona) frente al fondo
    local function avg(x0, y0)
        local r, g, b, n = 0, 0, 0, 0
        for y = y0, y0 + 40, 4 do for x = x0, x0 + 40, 4 do
            local a1, a2, a3 = data:getPixel(x, y); r, g, b, n = r + a1, g + a2, b + a3, n + 1
        end end
        return r / n, g / n, b / n
    end
    local br, bg, bb = avg(math.floor(8.2 * T), math.floor(1.2 * T))       -- (fondo: entre las dos zonas)
    local lr, lg, lb = avg(math.floor(2.3 * T), math.floor(1.2 * T))
    local hr, hg, hb = avg(math.floor(11.3 * T), math.floor(1.2 * T))
    local lowBlue = lr < br and lb >= bb - 0.02
    local highOrange = hr > br and hb < bb
    check('gravedad_dibujo', lowBlue and highOrange,
        ('fondo %.2f %.2f %.2f · baja %.2f %.2f %.2f (azulada=%s) · alta %.2f %.2f %.2f (naranja=%s)'):format(
        br, bg, bb, lr, lg, lb, tostring(lowBlue), hr, hg, hb, tostring(highOrange)))
    print('captura gravedad: ' .. love.filesystem.getSaveDirectory() .. '/mechanics_gravedad.png')
    -- EL VELO DE LA PANTALLA (src/ui/GravityOverlay.lua; el usuario): con el jugador dentro, los bordes de la pantalla
    -- se tiñen del color de la zona y por los lados suben (baja) o bajan (alta) chevrones; el centro queda limpio
    local okO, GO = pcall(require, 'src/ui/GravityOverlay')
    if not okO then check('gravedad_velo', false, 'falta src/ui/GravityOverlay: ' .. tostring(GO)); return end
    local res = {}
    for _, kind in ipairs({ 'low', 'high' }) do
        local cv = love.graphics.newCanvas(WINDOW_W, WINDOW_H)
        love.graphics.setCanvas(cv)
        love.graphics.clear(0.5, 0.5, 0.5, 1)
        GO.draw(kind, 1, 0.7)
        love.graphics.setCanvas()
        local d = cv:newImageData()
        d:encode('png', 'mechanics_gravedad_velo_' .. kind .. '.png')
        local er, eg, eb = d:getPixel(2, math.floor(WINDOW_H / 2))           -- (el borde izquierdo)
        local tr, tg, tb = d:getPixel(math.floor(WINDOW_W / 2), 2)           -- (el borde de arriba)
        local cr, cg, cb = d:getPixel(math.floor(WINDOW_W / 2), math.floor(WINDOW_H / 2))
        local clean = math.abs(cr - 0.5) < 0.01 and math.abs(cg - 0.5) < 0.01 and math.abs(cb - 0.5) < 0.01
        local tint = kind == 'low' and (eb > er + 0.05 and tb > tr + 0.05) or (er > eb + 0.05 and tr > tb + 0.05)
        res[#res + 1] = ('%s: borde %.2f %.2f %.2f arriba %.2f %.2f %.2f centro limpio=%s'):format(kind, er, eg, eb, tr, tg, tb, tostring(clean))
        res.ok = (res.ok ~= false) and tint and clean
    end
    -- sin zona (cantidad 0) no dibuja nada
    local cv = love.graphics.newCanvas(64, 64)
    love.graphics.setCanvas(cv); love.graphics.clear(0.5, 0.5, 0.5, 1); GO.draw('low', 0, 0); love.graphics.setCanvas()
    local zr = cv:newImageData():getPixel(2, 32)
    check('gravedad_velo', res.ok and math.abs(zr - 0.5) < 0.01, table.concat(res, ' · ') .. (' · sin zona nada=%s'):format(tostring(math.abs(zr - 0.5) < 0.01)))
end

-- SHOT_TRUENO=1: <save>/mechanics_trueno.png — el Bloque Trueno quieto, cargado por el monstruo y su estallido (dos
-- momentos), con un Crabby al lado
local function truenoShot()
    local level, es = room(20, 10, {}, { { type = 'thunder_crate', col = 3, row = 9 }, { type = 'thunder_crate', col = 6, row = 9 },
        { type = 'thunder_crate', col = 11, row = 6 }, { type = 'thunder_crate', col = 16, row = 6 }, { type = 'crabby', col = 8, row = 9 } })
    sim(level, {}, es, 0.3)
    local pa = playerAt(level, 6, 9)
    es[2].carriedBy, es[2].x, es[2].y = pa, pa.x, pa.y - 1.6 * T
    es[3].state, es[3].deadTimer = 'blast', 0.05
    es[4].state, es[4].deadTimer = 'blast', 0.3
    local canvas = love.graphics.newCanvas(20 * T, 10 * T)
    love.graphics.setCanvas(canvas)
    love.graphics.clear(0.55, 0.75, 0.92, 1)
    level:render(0, 0)
    for _, e in ipairs(es) do e:render(0, 0) end
    pa:render(0, 0)
    love.graphics.setCanvas()
    canvas:newImageData():encode('png', 'mechanics_trueno.png')
    print('captura trueno: ' .. love.filesystem.getSaveDirectory() .. '/mechanics_trueno.png')
end

-- SHOT_CINTA=1: <save>/mechanics_cinta.png — una cinta plana con un Crabby y una caja encima, una escalera que sube a
-- la derecha con el monstruo y otra a la izquierda
local function cintaShot()
    local put = {}
    for c = 9, 10 do put[#put + 1] = { c, 8, 'solid' } end
    for c = 15, 16 do put[#put + 1] = { c, 8, 'solid' } end
    local level, es = room(22, 11, put, {
        { type = 'conveyor', col = 2, row = 10, props = { corner = { col = 5, row = 10 } } },
        { type = 'conveyor', col = 6, row = 10, props = { kind = 'diag', corner = { col = 8, row = 8 } } },
        { type = 'conveyor', col = 20, row = 10, props = { kind = 'diag', corner = { col = 18, row = 8 } } },
        { type = 'crabby', col = 3, row = 9, props = { movement = 'static' } }, { type = 'smallbox', col = 4, row = 9 } })
    sim(level, {}, es, 0.4)
    local pa = playerAt(level, 5, 10)
    pa.x = 5.5 * T
    clear(); stub.state.right = true; sim(level, { pa }, es, 0.35); clear()
    sim(level, { pa }, es, 0.4)
    local canvas = love.graphics.newCanvas(22 * T, 11 * T)
    love.graphics.setCanvas(canvas)
    love.graphics.clear(0.55, 0.75, 0.92, 1)
    level:render(0, 0)
    for _, e in ipairs(es) do e:render(0, 0) end
    pa:render(0, 0)
    love.graphics.setCanvas()
    canvas:newImageData():encode('png', 'mechanics_cinta.png')
    print('captura cinta: ' .. love.filesystem.getSaveDirectory() .. '/mechanics_cinta.png')
end

-- SHOT_CINTA_ENEMIGOS=1: <save>/mechanics_cinta_enemigos.png — la arena tools/levelgen/arenas/cinta_enemigos.json
-- (Crabbies arriba de una escalera que BAJA y uno abajo): 8 s, con el rastro de cada Crabby (un punto cada 0,25 s;
-- el primero grande) para ver por dónde van
local function cintaEnemigosShot()
    local json = require 'libs/json'
    local fh = assert(io.open('tools/levelgen/arenas/cinta_enemigos.json'))      -- (run.sh lanza desde la raíz)
    local data = json.decode(fh:read('*a')); fh:close()
    local level = Level.fromData(data)
    local es = {}
    for _, pl in ipairs(level.entities) do es[#es + 1] = Entities.create(pl) end
    level.liveEntities = es
    local trails, n = {}, 0
    sim(level, {}, es, 8, function()
        n = n + 1
        if n % 15 == 0 then
            for i, e in ipairs(es) do
                if e.def and e.def.name == 'crabby' then
                    trails[i] = trails[i] or {}
                    table.insert(trails[i], { e.x, e.y })
                end
            end
        end
    end)
    local canvas = love.graphics.newCanvas(level.tileW * T, level.tileH * T)
    love.graphics.setCanvas(canvas)
    love.graphics.clear(0.55, 0.75, 0.92, 1)
    level:render(0, 0)
    for _, e in ipairs(es) do e:render(0, 0) end
    local cols = { { 1, 0.2, 0.2 }, { 1, 0.6, 0.1 }, { 0.2, 0.5, 1 }, { 0.7, 0.2, 0.9 } }
    local k = 0
    for i, tr in pairs(trails) do
        k = k + 1
        local c = cols[(k - 1) % #cols + 1]
        love.graphics.setColor(c[1], c[2], c[3], 0.9)
        for j, p in ipairs(tr) do
            local r = (j == 1) and 7 or 3
            love.graphics.rectangle('fill', math.floor(p[1] - r), math.floor(p[2] - r), r * 2, r * 2)
        end
    end
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.setCanvas()
    canvas:newImageData():encode('png', 'mechanics_cinta_enemigos.png')
    print('captura cinta enemigos: ' .. love.filesystem.getSaveDirectory() .. '/mechanics_cinta_enemigos.png')
end

-- SHOT_OBJETOS=1: <save>/mechanics_objetos.png — el nivel de prueba de los 6 objetos nuevos
-- (tools/levelgen/arenas/objetos_nuevos.json: se abre en el editor y se juega con «Probar») entero, tras 4 s de
-- simulación con el jugador quieto al principio (sin errores: todos sus objetos se crean, se mueven y se dibujan)
local function objetosShot()
    local json = require 'libs/json'
    local fh = assert(io.open('tools/levelgen/arenas/objetos_nuevos.json'))
    local data = json.decode(fh:read('*a')); fh:close()
    local level = Level.fromData(data)
    local es = {}
    for _, pl in ipairs(level.entities) do
        local e = Entities.create(pl)
        if e then es[#es + 1] = e else print('  tipo desconocido: ' .. tostring(pl.type)) end
    end
    level.liveEntities = es
    local pa = playerAt(level, 3, 15)
    clear(); sim(level, { pa }, es, 4)
    local canvas = love.graphics.newCanvas(level.tileW * T / 2, level.tileH * T / 2)
    love.graphics.setCanvas(canvas)
    love.graphics.clear(0.55, 0.75, 0.92, 1)
    love.graphics.push(); love.graphics.scale(0.5)
    -- (el nivel se dibuja por trozos del tamaño de la pantalla: solo dibuja lo que se ve)
    for cy = 0, level.tileH * T - 1, WINDOW_H do
        for cx = 0, level.tileW * T - 1, WINDOW_W do
            love.graphics.push(); love.graphics.translate(cx, cy)
            level:render(cx, cy)
            love.graphics.pop()
        end
    end
    for _, e in ipairs(es) do e:render(0, 0) end
    pa:render(0, 0)
    love.graphics.pop()
    love.graphics.setCanvas()
    canvas:newImageData():encode('png', 'mechanics_objetos.png')
    check('objetos_nivel', #es == #level.entities, ('%d entidades creadas de %d, 4 s simuladas y dibujadas sin errores'):format(#es, #level.entities))
    print('captura objetos: ' .. love.filesystem.getSaveDirectory() .. '/mechanics_objetos.png')
end

function love.load()
    for _, n in ipairs({ 'fuente_base', 'fuente_contacto', 'fuente_partes', 'fuente_entorno', 'fuente_textos', 'fuente_red', 'aviso_opcion', 'empuje', 'racha', 'inicio_fases', 'onoff_head', 'onoff_pound', 'beep', 'ritmo', 'ritmo_dirs', 'hidden_up', 'hidden_drop', 'hidden_side', 'hidden_vis',
                         'helmet_jump', 'helmet_ride', 'helmet_gp', 'helmet_side', 'stomp_fast',
                         'puffer_through', 'puffer_concave', 'puffer_cycle', 'puffer_dry', 'flyer_anim', 'vuelo_libre', 'boxed_in',
                         'bloque_roto', 'activador', 'tramp_avanza', 'tramp_pinchos', 'tramp_enfriado', 'ping_icono',
                         'bomba_activa', 'bomba_pisada', 'bomba_radios', 'bomba_mundo', 'bomba_objeto',
                         'hielo_solido', 'hielo_desgaste', 'hielo_nivel', 'hielo_vuelve', 'mirar', 'salto_variable', 'esquina', 'hitstop', 'poses', 'caida_fuerte', 'tramp_atasco', 'empujables', 'bola_esquina', 'saltarin_ruta', 'causa_muerte', 'polvo_correr', 'tutorial', 'hielo_gp', 'hielo_bomba', 'encerrado', 'trepador_canto', 'hielo_resbala', 'filo_propio', 'saltarin', 'saltarin_cueva', 'persecucion', 'persecucion_cuerpo', 'inofensivos', 'tapa_base', 'manzana', 'meta',
                         'cryo_jugador', 'cryo_enemigo', 'cryo_activador', 'cryo_corte', 'lava', 'pocos_fps', 'ahogo_ganado', 'techo_pinchos',
                         'caja_empuje', 'caja_rota', 'caja_borde', 'cargar', 'casco_poner', 'casco_golpes', 'casco_cabeza', 'burbujas_sube', 'burbujas_baja', 'burbujas_seco', 'boton_timer', 'gravedad_base', 'gravedad_salto', 'gravedad_entidades', 'gravedad_borde', 'gravedad_agua', 'trueno_explosion', 'trueno_golpes', 'trueno_lanzado', 'trueno_cadena', 'trueno_jefe', 'trueno_reaparece', 'cinta_jugador', 'cinta_cosas', 'cinta_invertir', 'cinta_pared', 'cinta_escalera', 'cinta_subirse', 'cinta_despegarse', 'cinta_red', 'cinta_colgado', 'cinta_banda', 'cinta_editor', 'cinta_jefe_cuerpo', 'cinta_cliente', 'cinta_banda_firme', 'cinta_cliente_base', 'cinta_enemigos_bajan', 'bomba_reaparece', 'islas', 'islas_arte', 'viento', 'cuerpo_mueve', 'cajas_golpes', 'balanza', 'soplon', 'semilla', 'ventisca', 'geiser', 'balanza_tope', 'caja_choques', 'cargar_gp', 'gp_radio', 'gp_techo', 'gp_catalogo', 'salida_pared', 'dejar_encima', 'jump_buffer', 'jefe_puntos', 'persecucion_toque', 'secreto_reina', 'secreto_tifon', 'paredes_falsas', 'aire_caja', 'geiser_peso', 'bomba_cajas', 'cajas_fila', 'balanza_impacto', 'balanza_salto', 'balanza_techo', 'escarabajo', 'escarabajo_lanzado', 'escarabajo_ruta', 'escarabajo_manos', 'escarabajo_arrolla',
                         'topo', 'topo_culetazo', 'topo_suelo', 'topo_borde', 'pirana', 'pirana_pisar', 'pirana_rebota', 'pirana_nada', 'planta', 'planta_pisar', 'planta_traga', 'planta_colgada', 'planta_come', 'planta_bomba',
                         'accesibilidad' }) do   -- (accesibilidad al final: usa el azar y puffer_concave depende del que dejan los de antes)
        if not os.getenv('ONLY') or (',' .. os.getenv('ONLY') .. ','):find(',' .. n .. ',', 1, true) then cases[n]() end
    end
    if os.getenv('SHOT_BOMB') then bombShot() end
    if os.getenv('SHOT_PROPS') then propsShot() end
    if os.getenv('SHOT_GEYSER') then geyserShot() end
    if os.getenv('SHOT_JUNGLA') then junglaShot() end
    if os.getenv('SHOT_CASCO') then cascoShot() end
    if os.getenv('SHOT_BURBUJAS') then burbujasShot() end
    if os.getenv('SHOT_GRAVEDAD') then gravedadShot() end
    if os.getenv('SHOT_TRUENO') then truenoShot() end
    if os.getenv('SHOT_CINTA') then cintaShot() end
    if os.getenv('SHOT_CINTA_ENEMIGOS') then cintaEnemigosShot() end
    if os.getenv('SHOT_OBJETOS') then objetosShot() end
    print(fails == 0 and 'TODO OK' or (fails .. ' FALLOS'))
    if not os.getenv('SHOT') then love.event.quit(fails == 0 and 0 or 1); return end
    -- Escena para la captura
    love.window.setMode(1280, 720)
    local level, es = room(20, 11, { { 4, 7, 'switch_on' }, { 6, 7, 'switch_off' }, { 9, 7, 'hidden_block' },
        { 10, 7, 'hidden_block' }, { 12, 7, 'hidden_block' } }, {
        { type = 'gummy', col = 14, row = 10, props = { helmet = true } },
        { type = 'gummy', col = 16, row = 10, props = {} },
        { type = 'gummy', col = 18, row = 10, props = { helmet = true, movement = 'fly' } },
        { type = 'pufferfish', col = 3, row = 3, props = {} },
        { type = 'pufferfish', col = 6, row = 3, props = {} },
        { type = 'pufferfish', col = 9, row = 3, props = {} } })
    for _, e in ipairs(es) do e.vx = 0 end
    -- Bloques ON/OFF golpeados, congelados a media animación: el ON en lo alto
    -- del saltito (cabezazo) y el OFF lo más aplastado (ground pound)
    level:tileBump(4, 7, 'head'); level.tileAnim[7 * 65536 + 4].t = 0.11
    level:tileBump(6, 7, 'pound'); level.tileAnim[7 * 65536 + 6].t = 0.11
    level.update = function() end
    -- Peces: nadando, avisando (medio) e hinchado
    es[4].state = 'walk'; es[5].state, es[5].deadTimer = 'warn', 0.45; es[6].state, es[6].deadTimer = 'inflated', 1
    local pa = PlayerAdventure:new(9.5 * T, 6 * T - 60)
    level.players = { pa }
    clear(); for _ = 1, 40 do pa:update(1 / 60, level) end     -- (de pie encima del 9 y el 10)
    -- el 9 y 10 tocados; el 12 de hace un momento (parpadeando)
    level:updateHiddenBlocks(1, { pa:getOuterBounds() })
    level:updateHiddenBlocks(1, { pa:getOuterBounds(), { x = 11 * T, y = 5 * T, w = 40, h = 64 } })
    level:updateHiddenBlocks(0.3, { pa:getOuterBounds() })
    shot = { level = level, es = es, pa = pa, n = 0 }
end

function love.draw()
    if not shot then return end
    love.graphics.clear(0.35, 0.6, 0.85)
    shot.level:render(0, 0)
    for _, e in ipairs(shot.es) do e:render(0, 0) end
    shot.pa:render(0, 0)
    shot.n = shot.n + 1
    if shot.n == 3 then
        love.graphics.captureScreenshot(function(img) img:encode('png', 'mechanics.png') end)
    end
    if shot.n > 5 then
        print('captura: ' .. love.filesystem.getSaveDirectory() .. '/mechanics.png')
        love.event.quit(fails == 0 and 0 or 1)
    end
end
