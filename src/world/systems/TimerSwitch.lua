-- src/world/systems/TimerSwitch.lua
-- El BOTÓN TEMPORIZADOR (2026-12-07, el usuario; docs/design/new-objects-2026-12.md § 3): al pulsarlo (el botón:
-- entities/types/mechanisms/timerswitch.lua), durante `secs` s cada BLOQUE ROMPIBLE del nivel (el normal y la nieve
-- prensada: tiles con `breakable`) es una ESTRELLA (tiles timer_star*) que se atraviesa y se coge tocándola (puntos
-- como una estrella: no cuenta en las estrellas del nivel). Al acabarse el tiempo, las que nadie cogió vuelven a ser el
-- MISMO bloque (con quien esté dentro empujado fuera, como los Bloques ON/OFF); las cogidas dejan un hueco. Otra
-- pulsación con él en marcha vuelve a empezar la cuenta. Solo bloques → estrellas (las estrellas del nivel no cambian:
-- el usuario).
-- Simulación compartida (un jugador y el servidor): activate / update / collect cambian tiles con Level:setTileRaw y
-- los apuntan en brokenQueue (`set`; `star` = cogida) → evento `tile` online. El tiempo que queda viaja en la
-- instantánea (`ts`: netPack / netApply) para el parpadeo y la música del cliente. La MÚSICA (audio: solo los estados
-- que suenan, nunca el servidor): pausa la del nivel y suena `timer_switch` cada vez más deprisa.
local TileCodec = require 'src/world/tiles/TileCodec'
local TileTypes = require 'src/world/tiles/TileTypes'

local TS = {}
TS.SCORE = 25                 -- puntos de cada estrella (como la estrella de siempre)
TS.BLINK = 2                  -- s finales en los que parpadean
local RATE_FROM, RATE_TO = 1.0, 1.35   -- la música: de esta velocidad a esta…
local FAST_LAST = 4                    -- … en estos últimos segundos (antes va a RATE_FROM)

local STAR_OF = { breakable = 'timer_star', packed_snow = 'timer_star_snow' }

local function queue(level, c, r, v, kind)
    level.brokenQueue = level.brokenQueue or {}
    table.insert(level.brokenQueue, { c, r, v, kind })
end

function TS.active(level) return level.timerSw ~= nil end

-- Pulsado: `secs` s. Ya en marcha: vuelve a empezar la cuenta
function TS.activate(level, secs)
    if level.canBreak == false then return end                      -- (el cliente online: lo decide el servidor)
    secs = secs or 10
    if level.timerSw then level.timerSw.t, level.timerSw.total = secs, secs; return end
    local cells = {}
    for r = 1, level.tileH do
        for c = 1, level.tileW do
            local raw = level:getRaw(c, r)
            local d = level:getDef(c, r)
            local to = d.breakable and STAR_OF[d.name] and TileTypes.byName[STAR_OF[d.name]]
            if to then
                local _, water, spikes = TileCodec.decode(raw)
                local new = TileCodec.encode(to.id, water, spikes)
                cells[#cells + 1] = { c, r, raw }
                level:setTileRaw(c, r, new)
                queue(level, c, r, new, 'set')
            end
        end
    end
    level.timerSw = { t = secs, total = secs, cells = cells }
end

-- Cada paso (una vez): cuenta atrás; al acabar, las estrellas que quedan vuelven a su bloque
function TS.update(level, dt)
    local ts = level.timerSw
    if not ts or level.canBreak == false then return end
    ts.t = ts.t - dt
    if ts.t > 0 then return end
    for _, cell in ipairs(ts.cells or {}) do
        local c, r, back = cell[1], cell[2], cell[3]
        if level:getDef(c, r).timerStar then
            level:setTileRaw(c, r, back)
            queue(level, c, r, back, 'set')
            level:pushOutOfCell(c, r)
        end
    end
    level.timerSw = nil
end

-- Las estrellas que toca `pa` (su caja): se cogen (la casilla queda vacía, con su agua). Devuelve una lista de
-- { x, y } (el centro de cada una), o nil
local B = {}
function TS.collect(level, pa)
    if not level.timerSw or level.canBreak == false or pa.dying or pa.alive == false then return nil end
    local b = pa:getOuterBounds(B)
    local T = TILE_PX
    local got
    for r = math.floor(b.y / T) + 1, math.floor((b.y + b.h - 1) / T) + 1 do
        for c = math.floor(b.x / T) + 1, math.floor((b.x + b.w - 1) / T) + 1 do
            if level:getDef(c, r).timerStar then
                local _, water = TileCodec.decode(level:getRaw(c, r))
                local new = TileCodec.encode(0, water)
                level:setTileRaw(c, r, new)
                queue(level, c, r, new, 'star')
                got = got or {}
                got[#got + 1] = { (c - 0.5) * T, (r - 0.5) * T }
            end
        end
    end
    return got
end

-- ── Red: el tiempo que queda (nil = parado) ──────────────────────────────────
function TS.netPack(level) return level.timerSw and math.floor(level.timerSw.t * 100 + 0.5) or nil end
function TS.netApply(level, v)
    if v then
        level.timerSw = level.timerSw or {}
        level.timerSw.t = v / 100
        level.timerSw.total = math.max(level.timerSw.total or 0, v / 100)
    else
        level.timerSw = nil
    end
end

-- ── La música (solo los estados que suenan: un jugador y el cliente online) ───
-- `state.timerMusic` = si está sonando la del botón. Al acabar, vuelve la del nivel.
function TS.audio(level, state)
    local ts = level.timerSw
    if ts and not state.timerMusic then
        state.timerMusic, state.timerPrevRate = true, Sound.musicRate()     -- (la del ¡date prisa!, si iba)
        Sound.playMusic('timer_switch')
    elseif not ts and state.timerMusic then
        state.timerMusic = false
        Sound.setMusicRate(state.timerPrevRate or 1)
        Sound.playMusic('level')                                          -- (vuelve a empezar: la del nivel)
        return
    end
    if ts then
        -- (reaparecer vuelve a poner la del nivel: vuelve la del botón; otra cosa — ahogarse, un jefe — manda)
        if Sound.isMusicPlaying and Sound.isMusicPlaying('level') then
            Sound.playMusic('timer_switch')
        end
        local k = math.max(0, math.min(1, 1 - ts.t / FAST_LAST))
        Sound.setMusicRate((state.timerPrevRate or 1) * (RATE_FROM + (RATE_TO - RATE_FROM) * k))
    end
end

return TS
