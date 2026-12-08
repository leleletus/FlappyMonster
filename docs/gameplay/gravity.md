# Gravity and gravity zones

**What:** gravity lives in one module, [`src/world/systems/Gravity.lua`](../../src/world/systems/Gravity.lua). It
answers "how strong is gravity here?" for any point in the level: `ADV_GRAVITY` (1600 px/s²) × the multiplier of the
**gravity zones** containing that point. A gravity zone (`gravityzone`, editor "Zona de gravedad") is a rectangle that
changes ONLY gravity, never speed, for everything inside it. A body is inside when its centre is.

| Kind | × gravity | Single jump | Notes |
|---|---|---|---|
| low (`low`, "Baja") | 0.5 | ~197 px (≈3 tiles), double ~394 | gravity stops accelerating at 520 px/s (`Gravity.LOW_FALL_MAX`; × √(k/0.5) for other k < 1): floaty; anything faster (falling in from above, launched) eases down (`LOW_EASE` 4/s), never snaps |
| high (`high`, "Alta") | 1.33 | ~71 px: clears a 1-tile block, only just | |

Bosses and their attacks are never affected (the user), nor a boss's player body (the Mirror: `bossBody`). Inside water the zone multiplies the water's own gravity.

## Files

| File | What |
|---|---|
| `src/world/systems/Gravity.lua` | `Gravity.k / g / lowCap / fall` (one downward step with the caps), `Gravity.build / fromPlacement / zoneAt`, the zone's drawing (`Gravity.render`, `Gravity.drawIcon`) |
| `src/world/entities/base/Entity.lua` | `Entity:gravity(level)` (bosses → `ADV_GRAVITY`), `Entity:applyGravity(level, dt, cap, mult, dir)` |
| `src/world/entities/types/mechanisms/gravityzone.lua` | the editor object: placement only (like the point zone) |
| `src/player/PlayerAdventure.lua` (`_update`) | the player's gravity = liquid × `Gravity.k`, with the low-zone fall cap |
| `src/audio/GravityAudio.lua` | the sound inside a zone (client only) and `GravityAudio.view()` for the overlay |
| `src/ui/GravityOverlay.lua` | the screen overlay: tinted edges and side chevrons |
| `src/audio/Sound.lua` | `Sound.setWorldRate`, `Sound.setZoneEcho`, `Sound.worldRate`, `Sound.echoLevel`, `Sound.matchCount` |
| `tools/art/world/make_gravity_zones.py` → `assets/images/mechanisms/gravity/` | veil tile, edge, motes / streaks, editor icons, overlay edge + chevron |
| `tools/sounds/props.py` → `assets/sounds/props/gravity_*.wav` | `gravityIn`, `gravityOut`, `gravityLowAmb`, `gravityHighAmb` (not listened to) |

## Data

Level JSON entity `gravityzone`: the entity's cell is the top-left corner, prop `corner {col,row}` the bottom-right
(drag the box in the editor); `kind` (`low` | `high`); `power` (0 = the kind's preset, else the multiplier, 0.2-3).
`Level.lua` builds `level.gravityZones = Gravity.build(self.entities)`: a list of `{x0, y0, x1, y1, k, kind}` in px,
nil without zones. Overlapping zones multiply.

## Single player / server / client

- **Simulation** (all three): zones are level data, the same everywhere; nothing travels in snapshots. The online
  prediction computes the same gravity, so there are no corrections (`online_helmet` phase G: 0).
- **Who reads gravity:** the player; every base fall (walking, stunned, launched, frozen, drop, fling, skyfall,
  `Entity:fall`), `BombCore`, `Sled`, the `leap` and `ram` behaviours' arcs, and the types with their own fall
  (Crabby and family, Gloomy, Hopper, Beetle, Piranha, Mortar projectiles, Spike fall, Box, Iceberg). Left on
  `ADV_GRAVITY` on purpose: every boss file, `Boss.lua`, `DataBoss.lua`, the player's death jump, and drawing-only
  arcs (geyser / box debris particles). Fish stranded on land (`Swimmer`) fall with their own dry gravity × the zone.
- **Look** (render only, `Level:render`): a translucent veil of the kind's colour (bluish low, orange high) with a dot
  pattern, a hard dashed edge, and particles that show the pull: motes drifting up (low), streaks falling (high).
- **Sound** (client only, by the LOCAL player's position; `AdventureState` / `OnlineAdventureState` update):
  entering plays `gravityIn`, leaving `gravityOut`; inside, every sound and the music go to ×0.8 pitch over a 0.3 s
  ramp (`Sound.setWorldRate`), the cave echo comes on (`Sound.setZoneEcho`, the larger of level and zone echo) and the
  kind's ambience loops at half volume. With a beat clock (`level.beat`) the music is NOT slowed (the beep blocks
  follow the music's position); effects still are. Online, the level-music resync pauses while the rate is not 1.
  `Sound.leaveMatch` resets everything (`matchCount` makes `GravityAudio` start over without a sound).
- **Screen overlay** (the user's idea): while inside, the screen edges are tinted the zone's colour and lighter
  chevrons run up (low) or down (high) the left and right sides; it fades with the sound ramp. Drawn above the world,
  below the HUD.

## How to extend

- Another kind: a preset in `Gravity` (`fromPlacement`), an option in `gravityzone.lua`'s `kind`, its art row in the
  generator (`PAL`, motes), its colour in `GravityOverlay.COLOR`, its ambience in `GravityAudio.AMB`.
- A new falling body: call `self:applyGravity(level, dt, cap)`; a jump arc: use `self:gravity(level)`, never
  `ADV_GRAVITY` (bosses already get `ADV_GRAVITY` back from `Entity:gravity`).

## Tests

`run.sh mechanics`: `gravedad_base` (no zones = the old fall, step for step; boss unchanged), `gravedad_salto`,
`gravedad_entidades`, `gravedad_borde`, `gravedad_agua`; `SHOT_GRAVEDAD=1` → `<save>/mechanics_gravedad.png` +
`gravedad_dibujo` (tint per zone) and `gravedad_velo` (the overlay, `mechanics_gravedad_velo_{low,high}.png`).
`run.sh sounds`: the zone slowdown, echo, ambience, Hurry, beat clock and `leaveMatch`. `run.sh online_helmet`
phase G (`LEVEL=tools/tests/online_helmet/level.json`).

## History and decisions

- 2026-12-08, the user: two kinds, only gravity changes, every entity, size and kind easy to set; sound on entering
  and leaving; all game sound slows down inside with echo and a zone ambience. Gravity centralized first (approach A,
  the user picked it over "base + player only" and "swap the global per entity"). **Bosses are not affected.**
  High gravity: "a jump clears one block, but only just" — ×1.44 measured 65 px and missed the block, so ×1.33.
- 2026-12-08, the user, while it was being built: the screen overlay (tinted edges + side arrows), then **chevrons
  instead of arrows**.
- 2026-12-08, review: the low-zone cap first CLAMPED vy (980 → 520 px/s in one frame when falling in from above, and
  it cut trampoline / launch speeds); now gravity just stops adding at the cap and faster bodies ease down. The cap
  scales with k (a 0.9 zone no longer jumps to 520). Swimmer (dry fish) was missed and converted.
- Not judged by a person yet: the feel of both kinds, the look, the sounds (made by numbers, not listened to).
