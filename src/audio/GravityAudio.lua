-- src/audio/GravityAudio.lua
-- EL SONIDO DENTRO DE UNA ZONA DE GRAVEDAD (2026-12-08, el usuario; docs/gameplay/gravity.md): mientras el jugador
-- LOCAL está dentro, TODO lo que suena va más lento (Sound.setWorldRate: efectos, ecos, bucles y la música), con el
-- eco de las cuevas (Sound.setZoneEcho) y el ambiente de su tipo en bucle; al entrar `gravityIn`, al salir
-- `gravityOut`. El cambio de ritmo es una rampa corta (no un salto).
-- Solo en el cliente (AdventureState y OnlineAdventureState, en su update): cada jugador lo oye por SU posición; el
-- servidor no lo usa. En niveles con reloj de compás (Bloques Beep: level.beat) la música no se frena — el reloj y los
-- bloques siguen la posición de la música —; los efectos sí.
local Gravity = require 'src/world/systems/Gravity'

local GravityAudio = {}

GravityAudio.RATE = 0.8      -- × el tono de todo dentro de una zona (las dos)
local RAMP = 0.3             -- s de la rampa de entrada / salida
local AMB = { low = 'gravityLowAmb', high = 'gravityHighAmb' }
local AMB_VOL = 0.5          -- × su volumen: el ambiente va por debajo de todo (como el de las islas)

local st = { kind = nil, last = nil, rate = 1, match = -1, t = 0 }

local function stopAmb()
    for _, name in pairs(AMB) do Sound.loop(name, false) end
end

-- Todo como fuera de las zonas, sin sonar (al cargar un nivel; Sound.leaveMatch ya lo deja así)
function GravityAudio.reset()
    st.kind, st.rate = nil, 1
    stopAmb()
    Sound.setWorldRate(1)
    Sound.setZoneEcho(0)
end

-- Cada fotograma, con el jugador local (nil o muriendo = fuera)
function GravityAudio.update(level, pa, dt)
    if st.match ~= Sound.matchCount() then       -- (se dejó la partida desde la última vez: empieza de cero, sin sonar)
        st.match, st.kind, st.rate = Sound.matchCount(), nil, 1
    end
    local z = (pa and not pa.dying) and Gravity.zoneAt(level, pa.x, pa.y) or nil
    local kind = z and z.kind or nil
    st.t = st.t + dt
    if kind then st.last = kind end
    if kind ~= st.kind then
        Sound.play(kind and 'gravityIn' or 'gravityOut')
        st.kind = kind
    end
    if not kind and st.rate == 1 then          -- (fuera y ya normal: nada que hacer, no pisa a nadie)
        if st.amb then stopAmb(); st.amb = false end
        return
    end
    local target = kind and GravityAudio.RATE or 1
    local step = (1 - GravityAudio.RATE) * dt / RAMP
    if st.rate < target then st.rate = math.min(target, st.rate + step) else st.rate = math.max(target, st.rate - step) end
    Sound.setWorldRate(st.rate, not (level and level.beat))
    Sound.setZoneEcho(kind and 1 or 0)
    for k, name in pairs(AMB) do Sound.loop(name, k == kind, nil, nil, AMB_VOL) end
    st.amb = kind ~= nil
end

-- Para el velo de la pantalla (src/ui/GravityOverlay.lua): el tipo (el de la última zona, para el fundido de salida),
-- cuánto (0..1, con la rampa del sonido) y el reloj de sus flechas
function GravityAudio.view()
    if st.match ~= Sound.matchCount() then return nil, 0, 0 end
    return st.last, (1 - st.rate) / (1 - GravityAudio.RATE), st.t
end

return GravityAudio
