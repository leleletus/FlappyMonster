-- tools/tests/sounds — los sonidos del juego, de verdad (src/audio/Sound.lua):
--  1. todo nombre usado en el código con Sound.play / playAt / playTracked
--     ('literal') está cargado (un nombre mal escrito no sonaría nunca);
--  2. los sonidos de NAMES (por defecto, los nuevos) se reproducen: la fuente
--     arranca y suena;
--  6. zonas de gravedad: dentro todo más lento, con eco y ambiente; fuera y al dejar la partida, vuelve
--  3. volumen tras la ganancia de Sound.GAIN (tramo más fuerte de 100 ms, como
--     se midió la mezcla): debe quedar en [-15, -8] dBFS (los de LOUD, grandes
--     explosiones, hasta -4 dBFS).
--
--   tools/tests/run.sh sounds                       (NAMES=a,b,c para otros)
io.stdout:setvbuf('no')
-- Sonidos que PUEDEN ir más fuertes que el resto (explosiones grandes)
LOUD = { bombBlast = true }
love.filesystem.setSymlinksEnabled(true)
require 'settings'
Sound = require 'src/audio/Sound'

local NAMES = os.getenv('NAMES') or
    'switchOn,switchOff,helmetBounce,helmetBreak,pufferWarn,pufferInflate,pufferDeflate,pufferPrick,cryoWindup,cryoBlast,cryoFreeze,cryoFree,snowLaugh,snowRoar,snowSpit,snowSplat,snowRoll,snowLand,snowSlam,snowCrash,snowDizzy,snowCrack,snowBurst,snowFlee,snowIntroRoll,snowBreath,netFire,netSnare,netSnag,pedalSqueak,propWhir,balloonPop,clawServo,bombLob,leakHiss,clawOpen,clawSnap'

local fails = 0
local function check(ok, msg)
    print((ok and 'OK     ' or 'FALLA  ') .. msg)
    if not ok then fails = fails + 1 end
end

-- Nombres usados en el código (se lee el repo: run.sh lanza desde la raíz)
local function usedNames()
    local names, files = {}, {}
    local p = io.popen('{ git ls-files; git ls-files -o --exclude-standard; } | grep "\\.lua$" | grep -v "^resources/\\|^tools/"')
    for f in p:lines() do files[#files + 1] = f end
    p:close()
    for _, f in ipairs(files) do
        local fh = io.open(f)
        if fh then
            local src = fh:read('*a'); fh:close()
            for _, fn in ipairs({ 'play', 'playAt', 'playTracked' }) do     -- (playMusic = música, no efectos)
                for name in src:gmatch('Sound%.' .. fn .. "%(%s*'([%w_]+)'") do names[name] = names[name] or f end
                for name in src:gmatch('Sound%.' .. fn .. '%(%s*"([%w_]+)"') do names[name] = names[name] or f end
            end
        end
    end
    return names
end

-- dBFS del tramo más fuerte de 100 ms, con la ganancia aplicada
local function loudness(path, gain)
    local sd = love.sound.newSoundData(path)
    local n, ch, sr = sd:getSampleCount(), sd:getChannelCount(), sd:getSampleRate()
    local win, best = math.floor(sr * 0.1), 0
    local sq = {}
    for i = 0, n - 1 do
        local v = 0
        for c = 1, ch do v = v + sd:getSample(i, c) end
        v = math.max(-1, math.min(1, v / ch * gain))
        sq[i + 1] = v * v
    end
    local acc = 0
    for i = 1, n do
        acc = acc + sq[i]
        if i > win then acc = acc - sq[i - win] end
        if i >= math.min(win, n) then best = math.max(best, acc / math.min(win, i)) end
    end
    return 10 * math.log10(best + 1e-12)
end

local introTracks, cur, started, switched, clock, left = {}, 1, false, nil, 0, 0

function love.load()
    Sound.load()
    love.audio.setVolume(0)            -- (se reproducen de verdad, pero en silencio)
    -- 1. nombres usados en el código
    local missing = {}
    for name, f in pairs(usedNames()) do
        if not Sound.source(name) then missing[#missing + 1] = name .. ' (' .. f .. ')' end
    end
    table.sort(missing)
    check(#missing == 0, 'nombres usados en el código y cargados' ..
        (#missing > 0 and (': FALTAN ' .. table.concat(missing, ', ')) or ''))
    -- 2 y 3. los sonidos pedidos
    for name in NAMES:gmatch('[^,]+') do
        local src, path = Sound.source(name)
        if not src then
            check(false, name .. ': no está cargado')
        else
            local c = src:clone(); c:play()
            local playing = c:isPlaying(); c:stop()
            local g = Sound.GAIN[name] or 1
            local db = loudness(path, g)
            local top = LOUD[name] and -4 or -8
            check(playing and db >= -15 and db <= top,
                ('%-14s suena=%s  GAIN=%.2f  %.1f dBFS  (%s)'):format(name, tostring(playing), g, db, path))
        end
    end
    -- 6. ZONAS DE GRAVEDAD (src/audio/GravityAudio.lua, 2026-12-08): dentro, todo más lento (0,8), eco y su ambiente;
    --    con el ¡date prisa! la música va a su ritmo × 0,8; con reloj de compás la música no se toca; al salir y al
    --    dejar la partida, todo vuelve
    local okGA, GA = pcall(require, 'src/audio/GravityAudio')
    if not okGA then
        check(false, 'gravedad: falta src/audio/GravityAudio (' .. tostring(GA) .. ')')
    else
        local function steps(level, pa, n) for _ = 1, n do GA.update(level, pa, 1 / 60); Sound.update(1 / 60) end end
        local function mpitch() local src = Sound.source(Sound.musicPosition() or '') return src and src:getPitch() or -1 end
        local level = { gravityZones = { { x0 = 0, y0 = 0, x1 = 1000, y1 = 1000, k = 0.5, kind = 'low' } } }
        local pa = { x = 100, y = 100 }
        Sound.playMusic('map_pradera')
        steps(level, pa, 40)
        local inRate, inEcho, inAmb, inMus = Sound.worldRate(), Sound.echoLevel(), Sound.isPlaying('gravityLowAmb'), mpitch()
        Sound.setMusicRate(1.25)
        steps(level, pa, 2)
        local hurry = mpitch()
        Sound.setMusicRate(1)
        pa.x = 5000
        steps(level, pa, 40)
        local outRate, outEcho, outAmb, outMus = Sound.worldRate(), Sound.echoLevel(), Sound.isPlaying('gravityLowAmb'), mpitch()
        -- con reloj de compás (Bloques Beep): la música sigue a su ritmo, los efectos sí se frenan
        level.beat = {}
        pa.x = 100
        steps(level, pa, 40)
        local beatRate, beatMus = Sound.worldRate(), mpitch()
        Sound.leaveMatch()
        local leftRate, leftEcho, leftAmb = Sound.worldRate(), Sound.echoLevel(), Sound.isPlaying('gravityLowAmb')
        Sound.stopMusic()
        check(inRate <= 0.81 and inEcho > 0 and inAmb and math.abs(inMus - 0.8) < 0.02 and math.abs(hurry - 1.0) < 0.02
              and outRate == 1 and outEcho == 0 and not outAmb and math.abs(outMus - 1) < 0.001
              and beatRate <= 0.81 and math.abs(beatMus - 1) < 0.001 and leftRate == 1 and leftEcho == 0 and not leftAmb,
            ('gravedad: dentro ritmo %.2f eco %.2f ambiente=%s música %.2f (con prisa ×1,25: %.2f) · fuera %.2f / %.2f / %s / %.2f'
             .. ' · con compás efectos %.2f música %.2f · al dejar la partida %.2f / %.2f / %s'):format(inRate, inEcho,
            tostring(inAmb), inMus, hurry, outRate, outEcho, tostring(outAmb), outMus, beatRate, beatMus, leftRate, leftEcho, tostring(leftAmb)))
    end
    -- 4. pistas con INTRO + BUCLE: la intro suena una vez y el bucle entra pegado a su final (love.update)
    local Music = require 'src/audio/Music'
    for _, tr in ipairs(Music.list) do
        if tr.intro and not tr.pending then table.insert(introTracks, tr.id) end
    end
end

-- Cada pista: se coloca la intro a 0.3 s de su final y se mira, frame a frame, cuándo entra el bucle
-- 5. el FUNDIDO CRUZADO del mapa (Sound.switchMusic, 0.5.95): de map_pradera a map_costa a mitad de canción — las
--    dos suenan a la vez en el MISMO punto, una bajando y la otra subiendo, y al acabar solo queda la nueva
local xf
local function crossfade(dt)
    if not xf then
        Sound.playMusic('map_pradera')
        Sound.source('map_pradera'):seek(10)
        xf = { t = 0, phase = 0 }
        return false
    end
    xf.t = xf.t + dt
    Sound.update(dt)
    local a, b = Sound.source('map_pradera'), Sound.source('map_costa')
    if xf.phase == 0 and xf.t > 0.2 then
        Sound.switchMusic('map_costa')
        xf.phase, xf.t0, xf.va0 = 1, xf.t, a:getVolume()
    elseif xf.phase == 1 and xf.t - xf.t0 > Sound.XFADE * 0.5 then
        xf.mid = { both = a:isPlaying() and b:isPlaying(), va = a:getVolume(), vb = b:getVolume(),
                   gap = math.abs(a:tell() - b:tell()) }
        xf.phase = 2
    elseif xf.phase == 2 and xf.t - xf.t0 > Sound.XFADE + 0.3 then
        local m = xf.mid
        local name = Sound.musicPosition()
        check(m.both and m.va < xf.va0 and m.va > 0.05 and m.vb > 0.05 and m.gap < 0.05 and not a:isPlaying() and name == 'map_costa',
            ('fundido del mapa: a medio camino suenan las dos=%s (pradera %.2f → %.2f, costa %.2f, desfase %.0f ms); al acabar solo %s, la de antes parada=%s')
                :format(tostring(m.both), xf.va0, m.va, m.vb, m.gap * 1000, tostring(name), tostring(not a:isPlaying())))
        Sound.stopMusic()
        return true
    end
    return false
end

function love.update(dt)
    local id = introTracks[cur]
    if not id then
        if not (xf and xf.done) then
            if crossfade(dt) then xf.done = true end
            return
        end
        print(fails == 0 and 'TODO OK' or (fails .. ' FALLOS'))
        return love.event.quit(fails == 0 and 0 or 1)
    end
    if not started then
        Sound.playMusic(id)
        local src = Sound.source(id)
        src:seek(src:getDuration() - 0.3)
        started, clock, left = true, 0, 0.3
        return
    end
    clock = clock + dt
    local src = Sound.source(id)
    local before = src:isPlaying() and (src:getDuration() - src:tell()) or -1     -- lo que le quedaba a la intro
    Sound.update(dt)
    local _, pos, part = Sound.musicPosition()
    if part == 'bucle' and not switched then
        switched = { left = before, pos = pos }
    end
    if switched and clock > 0.9 then
        local _, p2, part2 = Sound.musicPosition()
        check(switched.left <= 0.03 and switched.pos <= 0.03 and part2 == 'bucle' and not src:isPlaying(),
            ('%-22s intro → bucle: a la intro le quedaban %.0f ms, el bucle sigue (%.2f s) y la intro paró=%s')
                :format(id, switched.left * 1000, p2 or -1, tostring(not src:isPlaying())))
        Sound.stopMusic()
        cur, started, switched = cur + 1, false, nil
    elseif clock > 3 then
        check(false, id .. ': el bucle no llegó a entrar')
        Sound.stopMusic()
        cur, started, switched = cur + 1, false, nil
    end
end
