# Carrying, pushing, air and moving platforms

Four generic systems from 0.5.68 that the new props (Box, Scale, Gust, Seed, Blizzard, Geyser —
[new-props-plan](../entities/new-props-plan.md)) are built on. A type only **switches them on**; none of them names a
concrete type.

**Files**

| File | Role |
|---|---|
| `src/world/systems/Carry.lua` | CARRYING: pick up / carry over the head / throw / put down, the "grab" tooltip |
| `src/world/systems/Push.lua` | AIR: whatever blows pushes players and everything with physics, without damage |
| `src/world/entities/Entities.lua` (`solidBodies`) | BODY PARTS and MOVING BODIES (measures `stepDx/stepDy`) |
| `src/player/PlayerCollision.lua` | riding a moving body, one-way bodies, pushing a body (`pushBy`) |
| `src/world/systems/HardLaunch.lua` | HARD LAUNCHES: whatever a catapult fires and smashes hard into a ceiling is stunned (a player is hurt) |
| `src/world/systems/Weight.lua` | WEIGHT of what is on top of something, stacked included (Scale pans, what a Geyser lifts) |
| `src/world/level/Isles.lua` | which ISLAND a level is: art per island and island FAMILIES of types (see below) |
| `src/world/entities/types/items/box.lua` | the Box (`box`, pushed) and the small box (`smallbox`, carried) |
| `src/world/entities/types/mechanisms/iceberg.lua` | the Iceberg (`iceberg`): floats on the water, pushed / blown, sinks under weight (below) |
| `tools/art/ui/make_prompts.py` | the tooltip sprite `assets/images/ui/prompts/grab-Sheet.png` (keyboard, pad, touch); also `mash-Sheet.png`, the MASH prompt of a swallowed / frozen player ([player](player.md#swallowed-by-a-carnivorous-plant)) |

## Carrying (`Carry`)

- **Controls (the user, 0.5.68):** the new action **`grab` = UP** (Up arrow, W, D-pad up, stick up; on touch the
  D-pad's up). UP no longer jumps: jump is Space / the jump button only. Next to something carryable, a tooltip with
  the UP button of the device in use (keyboard key, D-pad, touch D-pad) bobs over it. UP picks it up (also while
  crouching) and carries it over the head; UP again THROWS it forward (farther while running); CROUCH + UP puts it
  down CAREFULLY beside the player (in front; behind if there is a wall; never touching the player: a bomb lights when
  touched) — "so nothing blows up". Whatever is in front and within reach (`STACK_UP`, 2 tiles above the feet) supports it:
  a box up to `NEAR_BOX` px away (it lands fully on top, on a stack too), a Scale pan, a step of terrain. A ground pound while carrying: the PLAYER takes the impact and keeps carrying it (a box does not break, a bomb
  does not light: the user, 0.5.69); only a type with `onCarriedPound` uses it (the Seed is planted). Dying drops it.
- **A type switches it on** with `carryable = true` (class) and optional hooks `canBeCarried()`, `onPickUp(pa)`,
  `onThrow(pa, vx, vy)`, `onPutDown(pa)`, `onCarriedPound(pa)`, `onWear(pa)` (trait `wearable`: holding CROUCH
  `PlayerAdventure.WEAR_HOLD` s with it in the hands, without UP, puts it ON — `pa.wearReq`, only if `pa:canWear()`; the
  Helmet, [player](player.md#helmet-2026-12-07)), `whileCarried(dt, level)` (0.5.78: the Rhino Beetle keeps
  kicking and counting in the hands and breaks free). While carried: state `'carried'`, `e.carriedBy` (sim),
  `e.carrierIdx` (network), `Entity:update` only follows the carrier, no interactions, the air ignores it. A thrown
  object does not hit its thrower for 0.5 s (`thrownBy` / `thrownT`, checked in `Interactions.check`).
- **Carryable today:** the snowball a Snowball leaves when it dies (`snowball_ball`, thrown it turns to snow on the first thing it touches and knocks down a stompable enemy: [enemies](../entities/enemies.md)), the bomb object (picked up UNLIT, lit when thrown; put down carefully it stays unlit) and the
  small box and the Seed (`types/items/seed.lua`): carried, it is PLANTED with a ground pound on firm ground; a plant
  of its island grows in 1 s (4-6 tiles: what fits; fewer than 4, nothing) with big leaves and a crown to stand on
  (one-way body parts, positions measured on the drawing by `make_seed_plants.py` into `<isle>-plant<h>.json`); it wilts
  after `life` s or when its planter plants another, and the seed goes back to its spot. The cave mushroom gives light.
- **SP / server / client:** the player only records the request (`pa.grabReq`, `pa.grabCareful`); `Carry.step` runs
  after the players move (AdventureState, `stepRoom`). The input travels as `Protocol.IN_GRAB_P` (128). In
  snapshots a carryable entity has its carrier index at position 10 (its own `netPack` data starts at 11). The client
  draws what IT carries on its predicted player (`Carry.clientFollow`), the rest from snapshots.

## Pushing and weight (the Box)

- A body with `pushBy(pa, dx)` is pushed when a player WALKS into its side on the ground: it moves (its own
  collisions) by `dx × PUSH_K` and the player stays against its face without losing speed. Since 0.5.71 the speed
  is `0.8 ÷` the weight of the whole ROW of boxes being pushed with their stacks (big 0.4, small 0.8, big + small 0.27). Online the pusher's client moves it ahead (`predX`) while the server says it is the
  pusher.
- `weight` = what it counts on a Scale pan (big box 2, small box and a player 1).
- **Breaking** (both boxes; the user): a ground pound on it, spikes / lava, falling out of the level and a hard
  landing (`BREAK_LAND`: big 1000 px/s ≈ 5 tiles of fall — a Scale launch, a cliff —, small 650: a throw on flat
  ground survives, from a ledge it breaks); the small one also against a wall (`BREAK_WALL` 500). Every broken box
  REAPPEARS at its starting spot after `respawn` s (no level can soft-lock).
- The bomb object lights on a hard impact too (`IMPACT_V` 850 px/s, ground or wall) and can now respawn (prop
  `respawn`); the levels that used a standing LIVE bomb for that (`pradera_explosiva`, `cantera_dinamita`,
  `caldera_roja`, two credits sets) now use a respawning bomb object.

## The Thunder Crate (`thunder_crate`, 0.5.253)

The blast block (the user, 2026-12-08; [design](../design/new-objects-2026-12.md)). File
`src/world/entities/types/items/thundercrate.lua`: a **subclass of the small box**, so it is carried, thrown, pushed,
weighed and blown like one. Where the small box would BREAK (floor > 650 px/s, wall > 500 px/s, a ground pound on it,
spikes, lava) — and when THROWN into an enemy or a boss while in the air (> 200 px/s, `inFlight` from `onThrow` until
it lands) — it **explodes in lightning**: `Explosions.blast(level, x, y, { kill = 4, hurt = 4, push = 5, safe = true,
bossHit = true }, self)`:
- enemies within 4 tiles fly off spinning (`dieFling`), in the air too; 4-5 tiles: knocked and stunned;
- bosses within 4 tiles: ONE hit (`Boss:damage(1, 'blast')` — only in their vulnerable window, with their
  invulnerability: the Giant Hopper only while `scared`, the Mega Crabby only `stuck`…);
- players: **nothing**, no damage, no shove (`safe`; the user), every player online;
- blocks / switches / bombs / other crates: like a bomb (breakables break, ON/OFF flips, bombs light); another crate
  in the blast goes off 0.15 s later (`CHAIN_T`, a cascade like bombs: the review found two crates in the same step
  flipped the same switch twice).
Out of the level it does not explode: it just respawns. State `blast` (0.45 s: the arcs, drawn from `deadTimer`,
`bolt-Sheet.png` 128×128 art at ×4 = the radius), then `respawn` s (default 8; **0 = never**, `alive = false`).
Carried it shows the charged frame and crackles (`thunderCrackle`, render only). `thunderBlast` is a SHARED sound
(`Protocol.SHARED_SOUNDS`): the server decides the blast, so the player who caused it must hear it too.
Art and sounds: `tools/art/world/make_thunder_crate.py`, `tools/sounds/props.py` (not listened to).

## Conveyor belts (`conveyor`, 0.5.254)

The user's belts (2026-12-08; [design](../design/new-objects-2026-12.md)). File
`src/world/entities/types/mechanisms/conveyor.lua`. One object placed at one end, the other end dragged (`corner`):
- **Flat** (`kind = 'flat'`): one solid BODY PART the belt's length × 1 tile. `dir` 1 = right, -1 = left.
- **Diagonal** (`kind = 'diag'`), 45°, an **escalator** (the game has no slopes; the user). Since 0.5.255 it is the
  **same belt tilted** (the user: not a triangular ramp): ONE body part that is a **band** — `topAt(x)` its top line,
  `bottomAt(x)` = top + `Conv.THICK` (64 px) its underside — **solid everywhere** (the user): you stand on the top,
  hit your head on the underside, and walking into it from the side stops you (more than a step deep). `dir` 1 = up,
  -1 = down. Only the belt has bands: `PlayerCollision` rests the player on the HIGHEST point of the top line under
  its feet (like standing on a step; riding tolerance 16 px), decides "came from above" with the line where the player
  WAS (walking on at full speed went through it half the time) — or, falling, with the feet up to 20 px inside it (a
  short hop while climbing left the feet under the line and went through the band) —, head-bumps on the underside
  and blocks sideways entry (not while riding it: at low frame rates it braked the ride); `Level:bodyAt` makes it solid between its two lines and returns the touching point as the side face (an
  entity stops where it touched); `StepUp` and `Carry` ignore it. Drawn natively at 45° (`diag-Sheet.png` 16×32 per
  tile, same stripes as the flat belt) with a gear at each end (`gear-Sheet.png`). History: a staircase of 16 px
  blocks wedged the 39 px player between two steps; then a solid triangle (the frame was walkable from below); then
  the band.
- **Editor:** `kind = 'auto'` (default): the shape follows where the other end is dragged — same row = flat, another
  row = diagonal (the user).
- **Carrying:** every part has `surfaceVx` (px/s). Players: `PlayerAdventure._update` adds `standBody.surfaceVx × dt`
  to the ride offset (single player, server and the online prediction alike; 0 corrections in `online_helmet`).
  Entities (not bosses: `Entity:canRideBelt`; nothing carried, flying or the belt itself): the belt moves those whose
  feet rest on a part (`Conv:carry`, on the band along the line; only entities near its box are checked, with reused
  tables). A box carried into a wall stops at it; a player pushed against a wall walks away from it (PlayerCollision
  only cancels the speed that points INTO a face). At the very end of a belt the player no longer hangs jittering (the
  "lift on top when slightly embedded" rule asks for the same 2 px as standing; the user's report, 0.5.255).
  A boss's player body (the Mirror: `bossBody`) is never carried.
- **Enemies walk the escalator, on the floor and on the ceiling** (the user, 0.5.256): for walkers (`Entity`
  `groundAhead`, `freeRoom`, `canGo`, `probe`) a band ahead counts as floor even when it goes down or up at 45° (as
  far as they look ahead), and a band at a step's height (≥ 20 px, half their width + 10) doesn't block them; upside
  down they follow its underside. They also see boxes and belts as floor now (before, only tiles). Note: enemies
  have a default ROUTE of ±3 columns (`patrol`): to let them roam onto a belt, switch "Ruta con límites" off.
- **Network:** `netBounds()` = the box of all its parts (the server sends it to whoever is near any part, and the
  client's return-to-rest check uses it: a long belt used to be measured from its first tile only).
- **Reversal:** `activatable` (prop `id`, the editor's Connect tool): reversed while `level:signal(id)` differs from
  the level's start (`readSignal`). Travels in its netPack (`flip`). The online client takes the direction from the
  SERVER and only anticipates CHANGES of its own blocks (`clientStep`, called by OnlineAdventureState for any entity
  that has it): a tile event arrives before the snapshot, so reversing while riding corrects less; for 0.5 s after
  anticipating it ignores snapshots that don't know yet. Only changes: a rejoining player has the start blocks.
- Speed `speed` (default 128 px/s = 2 tiles/s, walking is 240: you can walk against it). Look: plates moving with the
  speed (reversed when it runs backwards), gears turning at the ends; the escalator band with its steps and the
  frame (`tools/art/world/make_conveyor.py`).

## Moving bodies and body parts

- `bodyParts()` on an entity → extra solid bodies (tables with `getOuterBounds`, `solidFull`, `alive`, optional
  `oneway` = only from above, `moves`). The Scale pans and the Seed's leaves are parts.
- `moves = true`: `Entities.solidBodies` measures how far the body moved since last time (`stepDx`, `stepDy`; once per
  step in SP / server, once per frame on the client). A player standing on it (`pa.standBody`) moves with it the next
  step (`rideBody`): it can go up and down without the player falling through or floating. Walking between a body and
  the ground (or another body) over a seam of ≤ 16 px needs no jump: [low steps](player.md#low-steps-step-up)
  (2026-10-29); the highest support under the feet wins. Entities standing on
  something that moves are carried by whoever moves it (the Box rides another box; the Scale moves what is on its pans).
- A SLED (`entities/base/Sled.lua`, the dazed Penguin) is such a part that only exists in some states and carries its
  rider at speed: the rider is found with `pa.standBody == part`; the part reappearing does not drag anyone for what
  it moved while it was gone (`lastBX` reset). [enemies](../entities/enemies.md#penguin-penguin-pingüino--frozen-coast).
- FREE-PATH moving platform (2026-10-29): the Cable car (`mechanisms/cablecar.lua`,
  [traps-and-mechanisms](../entities/traps-and-mechanisms.md)) — one-way
  deck parts that follow a polyline (ping-pong or loop), sideways and up / down. Players ride them with `rideBody`
  (which already takes `stepDx` as well as `stepDy`); entities resting on a deck are moved by the cable car itself,
  except types with the class field `ridesMoving = true`, which follow the moving body under them on their own (the
  Box: its `carry = under.stepDx`) — so nothing is moved twice. Use it for mine carts, rafts, elevators: a type that
  moves along a path only needs body parts with `moves = true`.
- The BOT's nav graph has nodes on top of moving bodies too (0.5.99); an owner whose body moves along a known range
  exposes `navPoses()` / `navPose(p)` (the Scale: one pose per tile of `travel`) so the graph is recorded at each pose:
  [bonus and bot](../story/bonus-and-bot.md#zones-that-ride-a-moving-body-0599).

## The Iceberg (floating ice)

The Frozen Coast's floe (2026-10-29; the user's approved design, [frozen-islands-design](../design/archive/frozen-islands-design.md) §A 1,
with his corrections: icebergs do NOT crack and do NOT drift on their own). `mechanisms/iceberg.lua`, placed on its
TOP-LEFT cell; props `width` 1-8, `height` 1-3 (tiles), `capacity` (weight it holds, default 1.5: a player floats, a
player + a small box / a carried beetle sinks it), `float` (tiles above the water when empty, 0.3), `sinkDepth` (tiles
under the surface when sunk, 1).
- It is a CLASS OF THE BOX (`Entity.extend(Box)`): it inherits pushing in a row by weight (`Box:pushBy`, its client
  prediction and `pusherIdx` / `pushK` in the netPack), `Box:tickPush` (who pushes it, shared) and never moving into a
  player (`Box:moveAndCollide`: it shoves them or rests on their head). It is solid (`solidFull`), a moving body
  (`moves`) and ride-able: players with `standBody`, entities resting on it are moved by it (sideways only those
  without `ridesMoving`; up first when it rises, so a box on top never blocks it).
- FLOATING: `Level:waterSurfaceAt(x, y)` (LevelWater: tile water, waterlogged and floods at once, cut by a block above)
  under three points of its underside; with water it springs to `top = surface − float × (1 − 0.75 × min(1, weight /
  capacity))` (the damping follows the water's own speed: it rides a tide without lagging) and bobs 2 px; without water
  it falls and rests on the bottom (state `ground`). Someone landing on it dips it (`DIP` per weight unit); a ground pound
  on it dunks it a moment. OVERLOAD (`Weight.stack` > `capacity`): `warn` (shakes, `icebergCreak`, 0.7 s) → `sunk`
  (`icebergSink`; top `sinkDepth` under the surface: riders get wet — freezing water…) → back to `float` 0.35 s after
  the weight drops (`waterSplashOut`).
- SIDEWAYS only when PUSHED (walking into it on the ground, or SWIMMING into it: class field `pushInWater`, honoured by
  `PlayerCollision` and `Box:pushBy`; or a box / another iceberg pushed into it — the row) or BLOWN (`Push.at` over its
  top, approached with inertia, less with weight; it opts out of `Push.entity` with `canBePushed() = false`). Released,
  it GLIDES at the speed it was pushed and slows with the water drag (0.9 / s); walls and other icebergs stop it. Never
  moves by itself (harness `quieto`). Stranded on the bottom it stops at once.
- Wide bodies: the class field `denseProbe = true` makes `Entity:moveAndCollide` probe every half tile along a side (3
  points missed a one-tile pillar under an 8-tile floe).
- Online: x, y and the state travel in the snapshot (always: it bobs; stranded at home it is at rest); the client
  draws it and predicts the push like the Box; riders use `stepDx/stepDy` as on any moving body. The BOT's nav graph
  does not record its poses (its position depends on the water and pushes: no fixed `navPoses`).
- Art: `assets/images/mechanisms/iceberg/h<h>-w<w>-<1|2>.png` (every size, two variants alternating by cell; flat
  facets like the Frozen Coast background berg, smooth lit top face) from `tools/art/world/make_iceberg.py`; sounds from
  `tools/sounds/iceberg.py`.

## Air (`Push`)

- An entity that blows declares `pushAt(x, y)` → wind velocity `(wx, wy)` px/s at that point; `Push.collect` gathers
  them into `level.pushers` next to `solidBodies` (SP, server, and the client's prediction from snapshot state, so
  the player's prediction matches).
- Sideways the air DRAGS (added to the player's movement with a little inertia, `pa.windVx`); upward it slows the fall
  and lifts towards `wy`; downward it accelerates down. Entities: `Push.canPush` (enemies and objects with physics;
  not bosses, fixed pickups, reserve, carried or clinging ones) × `windK` (big box 0.4: heavy).

## Islands (`Isles`)

One generic module for everything that changes with the island (the user: one method for everything):
- `Isles.of(level, forced)` = the level's island from its background (`Isles.BY_BACKGROUND`; snow / ice spikes win;
  none = meadow). Used by the Hopper (prop `skin`), the food, the boxes and every new prop.
- A type with `isleArt = true` gets the editor prop `isle` (Auto / an island) and loads `<folder>/<isle>-….png`.
- FAMILIES (`Isles.FAMILIES`: gummy, crabby, crabbytramp → the type of each island) get the prop `isle` with `self`
  by default (nothing changes in old levels); `auto` or an island swaps the placement for that island's type when
  the level loads (`Isles.resolveAll` in `Level`, same in SP / server / client). A new family = one line.
- Islands (`Isles.IDS`, in this order — it is also the row order of `enemies/gust/wind-Sheet.png`): pradera, costa,
  fortaleza, nieve, cueva, volcan, jungla. What changes by island: the Gummy / Crabby / trampoline Crabby families, the
  Hopper (`Hopper.SKINS` + its anim-set variant), the food (`apple.lua` `FILES`), and every `isleArt` type — Box and small
  Box, Scale, Gust (+ its wind row), Seed, Blizzard, Geyser (`KIND`: water / steam / smoke; jungle = water), the Mole
  (0.5.96: its anim-set variant `enemies/mole` + the stone of its island it can dig, `EXTRA_DIG`), the pufferfish and the
  Giant Pufferfish (0.5.237: anim-set variants of `enemies/pufferfish` — the COAST is the base, the user's sheet — and
  the boss spine `bosses/giantpuffer/<isle>-spine.png`; `tools/art/enemies/make_puffer_skins.py`).
- **A new island** = its id in `Isles.IDS` / `NAMES` / `BY_BACKGROUND` / `FAMILIES`, then the ART by name in every
  folder above (`<isle>-….png`), the anim sets that list per-island images (`enemies/hopper.json` frame + variant,
  `items.json` food frame, `enemies/gummy.json` variant, a new `enemies/crabby_<skin>.json`), `Hopper.SKINS`, `apple.lua`
  `FILES`, `geyser.lua` `KIND` and the editor options (`skinOpts`). `mechanics islas_arte` fails while any of it is
  missing. The jungle (0.5.83) was added this way: `tools/art/enemies/make_jungle_skins.py --apply` (box tied with
  lianas, mossy temple-slab scale with a liana rope and carved pulley, misty gust with a leaf and petals, leafy
  blizzard gusts, turquoise spring geyser in a mossy stone rim, cacao-pod seed growing into a liana with monstera
  leaves and a magenta flower, bananas).

## Weight (`Weight`)

`Weight.stack(base, level, except)` → players standing on `base` (or on the stack), entities resting on it, and their
total weight; `Weight.total(o, level, isPlayer)` = `o` + its stack. A player weighs 1 + what they carry; an entity its
`weight` (1 by default); flyers, carried things, bosses and ghosts nothing. Used by the Scale pans and the Geyser.

## Hard launches into a ceiling (`HardLaunch`)

The Giant Beetle fight's rule, for EVERY catapult (2026-10-30). `Scale:catapult` and `Scale:sweepPlayers` mark what
they fire (`HardLaunch.mark(o, by)`, right after its `launch`, which clears any old mark; any other catapult just calls
`mark` too). The mark lasts until the body stops rising. If, rising faster than **`HardLaunch.MIN_VY` 250 px/s**,
something ABOVE stops it dead (a tile, a ceiling, a solid body):

- **an entity** in the base `'launched'` state → `e:onCeilingSmash(vy, level)`. `Entity`'s version: `headBump` +
  small shake and, if `canBeKnocked()`, its own **`knockback(0)`** (the base daze: `'stunned'` with the star ring, then it
  carries on; each type with its own version — the Rhino Beetle falls on its back). What cannot be knocked (a box,
  which the catapult moves without `launch`; a beetle already on its back) just stops. A type overrides
  `onCeilingSmash` for its own reaction: the Giant Beetle's version is its shake + debris before its `'tumble'` →
  `'flipped'` (its fight is unchanged; bosses are fired through `onScaleLaunch`, never marked).
- **a player** (`HardLaunch.player`, from `PlayerAdventure:update` after moving) → `headBump`, a small shake and, unless
  invulnerable, **−1** (`hurt`: normal rules, invulnerability after) plus the Giant Beetle's `HIT_CEIL` reaction: pushed
  down at 260 px/s, 0.3 s without control, 0.6 s dazed (`stunT`). If the launch came from a boss that tracks whom it
  fired (`by.onScaleCatapult`: the Giant Beetle's slam), that boss deals the hit itself (`GB:updateShot`) and this
  does nothing — no double hit.

Same threshold as the beetle fight ("hard" = still rising at > 250 px/s when stopped). A trampoline or a normal jump
into a ceiling is never marked. **Online**: server-authoritative and no new state: the catapult is not predicted (the
server moves the pans and launches), so the hit reaches the client in its own state (`hp`, `hurtT`, `invT`, `stunT`,
`ctrlLockT`) and the hp drop plays the hurt sound, like the beetle's ceiling hit; a client never holds a mark. No
protocol bump (but the simulated behaviour changed: an older server would not stun / hurt).

## Tests

`mechanics`: `caja_empuje`, `caja_rota`, `caja_borde`, `cajas_golpes`, `cargar`, `bomba_reaparece`, `islas`, `islas_arte` (every
island has its art in everything above), `viento`,
`cuerpo_mueve`, `balanza`, `balanza_tope`, `balanza_impacto` (a hard landing on a pan fires the other one),
`balanza_techo` (fired hard into a low ceiling: a Gummy is stunned, a Rhino Beetle lands on its back, a box just stops; the
player loses 1 and is dazed; the weakest launch that still reaches the ceiling and a trampoline launch do nothing),
`escarabajo_lanzado` (the Rhino Beetle on its back is carried and thrown), `casco_poner` (the Helmet: put on by holding
crouch; crouch + UP puts it down). `cablecar_rules` (riding the Cable car
through corners and turnarounds, a box and a Gummy on a deck, `onWeight`). `iceberg_rules` (floating on tile water and
floods, following a tide, riding, sinking under weight and recovering, never drifting, pushed walking and swimming,
blown, stopping at walls and other icebergs, a box riding it, online parity).

## History and decisions

- 2026-11-02 (the user): "no lo puedo poner sobre otra caja, lo cual limita bastante el gameplay": a careful put-down always
  went level with the player's feet → it now rests on what is in front (`Carry.spotAt`). Tested: `mechanics dejar_encima`.
- 2026-10-30 (the user): "La mecánica de la balanza que usa el boss para hacerle daño al jugador y que usa el jugador
  también para hacerle daño a él no se debe quedar solo en la pelea del boss: en cualquier otra circunstancia en la que
  se use una balanza como catapulta, si se lanza muy fuerte a cualquier entidad contra el techo, ésta debería quedar
  aturdida (y en el caso del jugador, recibir daño)." → `HardLaunch` (above): a base rule with the beetle fight's
  threshold and player reaction; the Giant Beetle keeps its own reaction as its `onCeilingSmash` override. Side effect
  in the beetle arena: a co-op player fired by the OTHER player's ground pound (or by a hard impact) into the ceiling
  now loses 1 too (before only the boss's slam hurt).
- 0.5.71 (the user): boxes in a ROW are pushed together (a small box beside a big one blocked it like a wall), at
  `0.8 ÷` the weight of the whole row with what each carries (big alone 0.4, small 0.8, big + small 0.27; the push
  factor travels in the Box netPack so the pusher's client predicts it); bombs break boxes in their damage radius
  (`onBlastHit`; the Seed is immune); the Geyser jet became a real simulated column (see traps-and-mechanisms).
- 0.5.70 (the user): the air pushing a box against a player teleported the player to the box's far side → a box moved
  by something else SHOVES the player along (their own collision; a wall stops both). `pushAt(x, y, o)` gets WHO it
  pushes and may return a 4th value `true` (its weight already counted: no × `windK`). The Geyser lifts the first thing
  in its column slower the heavier it is with its stack, and its jet is cut at that thing's underside.
- 0.5.69 (the user, after trying it): a box made its push sound just by standing next to it → only walking TOWARD
  it pushes (`inMoveX`); the carried object a bit higher (10 px); the Geyser was slow → `pushAt` may return a third
  value, how SHARP the push is (× the rate it reaches the air speed; Geyser 10 with 1050 px/s: explosive), plus more
  foam and steam; Scale pans went through the floor → they stop on blocks, platforms and boxes (enemies pass
  through); `dropThrough` on one-way bodies lets a crouching player drop through one (supported, but the pans do NOT
  use it: the user, boxes have to be placed on them carefully). Box ↔ player collisions healed (the user: teleports,
  squashes, appearing on the other side): a box never moves INTO a player (falling it rests on their head; the air,
  pushing and the Scale stop at them), it does not respawn on an occupied spot, and a player overlapping a solid body
  steps on top when only the feet are in, otherwise leaves by the shallowest side. A ground pound while carrying keeps
  the object (the player takes the impact).

- 0.5.68 (the user): UP picks up / throws (it used to jump too — the user thought it was free; chosen: UP only
  grabs); bomb picked up unlit, lit when thrown; crouch + UP = put down carefully instead of throwing; a small box
  that can be carried and breaks depending on the impact; bomb objects respawn and light on a hard impact; the big box
  also breaks on spikes, lava and big falls, and is much heavier to push than the small one; one generic island module.
- 0.5.76 (the user): the scale's catapult is GENERAL — anything heavy landing hard on a pan fires what the other pan
  carries, by weight and speed (not only a ground pound or a boss): `Scale.impactPower` ([traps-and-mechanisms](../entities/traps-and-mechanisms.md)).
  A first threshold (500 px/s, power 0.45) made a box dropped one tile onto a pan jolt it and split a stack: raised to
  750 px/s and 0.6. The Rhino Beetle on its back is a carryable (`carryable`, thrown = it knocks enemies down and breaks
  boxes; it explodes in lava, on spikes or in the void).
