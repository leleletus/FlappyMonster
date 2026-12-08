# Six new objects (2026-12-07)

The user's ideas for six new level objects. They are independent: designed and built **one at a time**, easiest and
most useful first. Order agreed with the user: **helmet → bubble columns → timer button → gravity zones → blast block
→ conveyors**. Status per object in the table; details below, filled in as each one is designed.

| # | Object | Status |
|---|---|---|
| 1 | Helmet for the player | **built 0.5.249**, not played yet ([player](../gameplay/player.md#helmet-2026-12-07)) |
| 2 | Bubble columns (up / down) | **built 0.5.250**, not played ([water-and-floods](../gameplay/water-and-floods.md#bubble-columns-2026-12-07)) |
| 3 | Timer button | **built 0.5.251**, not played ([tiles-and-blocks](../gameplay/tiles-and-blocks.md#hitting-blocks-breakable-onoff-activators-and-onoff-blocks)) |
| 4 | Gravity zones (low / high) | **built 0.5.252**, not played ([gravity](../gameplay/gravity.md)) |
| 5 | Blast block → **Thunder Crate** | **built 0.5.253**, not played ([carry-and-push](../gameplay/carry-and-push.md#the-thunder-crate-thunder_crate-05253)) |
| 6 | Conveyor belts (horizontal + diagonal escalator) | **built 0.5.254**, not played ([carry-and-push](../gameplay/carry-and-push.md#conveyor-belts-conveyor-05254)) |

## 1. Helmet (the user's words)

Like the helmets Gummies wear, the player can find a helmet: **carry it, and while carrying it press crouch to put
it on**. Worn, it **absorbs one hit of ANYTHING**, and **whatever falls on the head bounces off it**.

What exists: the shield power-up already absorbs the next hit of any kind (`breakShield`, `docs/gameplay/powerups.md`);
carrying is `src/world/systems/Carry.lua` (CROUCH + UP already means "put down", so crouch alone is free to mean
"put on"); the Gummy helmet's bounce rules live in `gummy.lua`.

### Approved design (the user, 2026-12-07)

- **Source:** ONLY where the level designer places it (an editor item). Gummies never drop theirs: the only way to
  kill a helmeted Gummy is a ground pound, which breaks the helmet (the user).
- **Pick up / put on:** carried like a box (`carryable`); while carrying it, **crouch puts it on**; CROUCH + UP still
  puts it down.
- **Worn:** absorbs **one hit of anything** (enemies, spikes, lava, drowning), shield rules: forced deaths (camera,
  time limit) are not stopped. On breaking: the Gummy's break effect (`helmet_break` fx + `helmetBreak` sound) or one
  like it, plus the usual short invulnerability.
- **Head bounce:** anything that falls on the head (falling spikes, rain spikes, snowballs, boxes, bombs…) bounces
  off sideways with a "bonk"; the helmet is NOT used up by that.
- **Lasts** until it breaks, the player dies or the level ends; never saved (Rule 7).
- **With a shield power-up:** the shield takes the hit first, then the helmet.
- **Online:** works online (own state + the item entity) → `Protocol.VERSION` + 1.
- **Look:** literally the Gummy's sprite (`assets/images/enemies/gummy/casco.png`) unless something visual or
  technical forces a variant. It sits on the monster's **HEAD, which is lower than the antennae: the antennae stick
  out ABOVE the helmet** (that is the monster's identity — the user). If the helmet's own art would cover them, the
  antennae are drawn over it. The monster is 9 px wide at ×6 (54 px); the helmet at the Gummy's ×4 is about as wide.

- **Falling spike blocked** (the user, 2026-12-07): flies off with the enemies' fly-off death motion (spinning), then
  regrows as usual. **Ceiling Crabbies** (spike / icicle) dropping on the head bounce off sideways and stick in the
  floor beside the player. Boss attacks break the helmet like any hit (Claude's call).
- **Putting it on = hold crouch 0.25 s** while carrying (Claude's call, so CROUCH + UP can still put it down).

### Left to the builder

The exact scale / offset per animation frame (crouch, ground pound, swim…), the bounce strength of falling things,
the editor category and label (Spanish), the "grab" / "put on" tooltip text (translated rows).

### Can only be judged by a person

The look on the monster (a preview goes to `~/FlappyMonster_pruebas/casco/vista_previa.png`), the feel of the bonk.

## 2. Bubble columns (the user's words)

A Minecraft nod. **Up columns** push up, **down (sucking) columns** pull down. Placed in the editor, they **only work
under water** and affect **every entity**. Builds on the water / flood code (`docs/gameplay/water-and-floods.md`).

### Approved design (the user, 2026-12-07)

- **Two editor objects**, "Burbujas arriba" (`bubbles_up`) and "Burbujas abajo" (`bubbles_down`), placed on the floor of
  a pool. Editor props: **width** (1-3 tiles) and **strength**.
- **Height by itself:** from its base up to the water surface (tile water and floods alike); a block cuts it; it follows
  a flood that rises or drops. Out of water (above the surface, dry pool) it does nothing.
- **Up:** lifts everything with physics (player, enemies, boxes, bombs…) and at the surface **pops it out** a little
  (enough to reach a low ledge). **Down:** pulls everything to the bottom; swimming out sideways works, swimming up
  through it is very hard.
- **Air: NEITHER column refills oxygen** (the user: the down column stays a real drowning threat).
- Built on `systems/Push` (a "pusher" that only pushes in water): single player, server and online prediction alike.
- Look: rising bubbles (up) / darker bubbles swirling down (down), new art files; a soft bubbling sound near each
  (new sound files). Different from the existing oxygen **vents** (those give air bubbles).

## 3. Timer button (the user's words)

Works like a timed switch: hit once, it is **used up and disappears**; for a while the **breakable blocks** (normal
and packed snow) **turn into stars** (our coins; stars already give points), and when time runs out they turn back
into blocks. While it runs, a **simple tune plays that speeds up** as time runs out. Likely reuses the tile `toggle`
mechanism of ON/OFF blocks (`Level:hitTile`, tile events online). To decide: do stars also turn into blocks, what
happens to stars picked up (Rule 7: points count only when the level is finished).

### Approved design (the user, 2026-12-07)

Carryable button, pressed by jumping on it or a ground pound, used up; `time` 10 s (3-30) in the editor; every
breakable block (brick, packed snow) becomes a star, untaken ones return to the same block; +25 points each, not
counted in the level's stars; the level music pauses for an accelerating original tune; a second press restarts the
count; online for everyone. **Only blocks → stars** (the user: level stars do not turn into blocks).

## 4. Gravity zones (the user's words)

Two kinds, **low** and **high**. They change **only gravity**, not speed, for the player and **every entity** inside:
low = everything falls slower and jumps higher; high = the opposite. In the editor, **size and kind easy to set**.
**Sound on entering, another on leaving.** Inside either zone **all game sound slows down** (not only music), with
**echo / reverb** and a **zone ambience**. Risk: LÖVE's audio effects (reverb) may not exist on Switch / Android;
fallback = pitch + a baked echo / ambience asset.

### Approved design (the user, 2026-12-08)

- **Centralized gravity first (approach A, the user picked it):** one module `src/world/systems/Gravity.lua` answers
  "how strong is gravity here" for any point; every falling body uses one base helper (`Entity:gravity(level)`,
  `Entity:applyGravity(level, dt, cap)`) and the jump-arc formulas (leap, ram, hopper, piranha, gloomy) read it.
  Built as a refactor with NO behaviour change first (full battery), then the zones on top. Rejected: only the base +
  player (enemies with their own physics would ignore zones, the spaghetti stays); swapping the global per entity
  (fragile, breaks online prediction).
- **Bosses are NOT affected** (the user), nor their attacks: they keep `ADV_GRAVITY`.
- **Editor:** one object "Zona de gravedad" (`gravityzone`), prop **kind** (baja / alta), sized by dragging its corner
  (like the Blizzard / point zone); optional strength that defaults to the kind's preset.
- **Strength:** low ×0.5 (a jump reaches ~3 blocks, double jump ~5; slower fall with a lower top fall speed); high
  ×1.33 (**a single jump clears 1 block, but only just** — the user; ~×1.4 measured 65 px and missed the block, 1.33 rises 71 px).
- **Affects** players, enemies, objects (boxes, bombs, helmet…) and falling projectiles, by the **centre** of each body;
  in water it multiplies the water's own gravity. Only gravity changes, never speed.
- **Look:** a translucent hard-edged area with slow particles: low = soft bluish motes drifting up, high = orange
  streaks falling. New art files (Rule 4).
- **Sound:** a sound on entering, another on leaving (new files). While the LOCAL player is inside: every sound and the
  music slow to ~0.8 pitch, the cave echo comes on and a zone ambience loop plays; the same in both kinds. Online each
  player hears it by their own position.
- **Online:** zones are level data (built from the placements like point zones): the server and the prediction compute
  the same gravity, no corrections. New entity type → `Protocol.VERSION` + 1.
- **Screen overlay (the user, 2026-12-08, while it was being built):** with the local player inside, the screen
  EDGES are tinted the zone's colour (bluish low, reddish orange high) and semi-transparent **chevrons** (the user
  preferred chevrons to arrows) of that colour run up (low) or down (high) the left and right sides. Fades in and out
  with the sound ramp.
- *Builder's call (told to the user):* in levels with a beat clock (beep blocks) the music is NOT slowed — the clock
  and the blocks follow the music's position, so slowing it would break the beat; sound effects still slow.

## 5. Blast block (the user's words: "a POW block")

**Carryable**; **slammed hard against something or ground-pounded**, it **explodes wildly and kills everything near**,
using the enemies' **fly-off death** (not the usual one). Needs an **original name and look** (project rule: no
recreation of another game's objects).

### Approved design (the user, 2026-12-08)

- **Name and look: Bloque Trueno / Thunder Crate** (`thunder_crate`). The user saw previews of the Seismic Drum and the
  Thunder Crate and picked the crate: a wooden crate with copper bands and a yellow lightning rune; carried, the rune
  glows and blue sparks jump at its corners; on impact a white flash; the blast is 8 zigzag electric arcs that go out
  and fade (`tools/art/world/make_thunder_crate.py`; previews in `FlappyMonster_pruebas/bloque_explosivo/`).
  Rejected: Seismic Drum (preview made), Magma Heart, Burst Crystal, Rumble Cube.
- **Built as a variant of the small box (approach A, the user):** carried with UP, thrown; it goes off when the small
  box would break — floor > 650 px/s, wall > 500 px/s, a ground pound on it, spikes, lava — and when THROWN into an
  enemy or a boss. Falling out of the level: respawns silently. Rejected: on top of the bomb object (fuse, smoke to
  undo), a data enemy.
- **Never hurts players** (the user): no damage, no shove, other players online included.
- **Enemies within ~4 tiles** fly off spinning (the enemies' fly-off death, `dieFling`), in the air too; breakable
  blocks break and ON/OFF switches flip like a bomb's; other bombs light, other crates chain.
- **Bosses: one hit** (the user), through `Boss:damage` (its invulnerability and phases apply).
- **Respawn:** back at its start after `respawn` s (default 8; **0 = never**, so a designer can make it a one-off weapon
  in a boss arena — Claude's proposal, not objected to).
- Built on two new generic options of `Explosions.blast`: `safe` (players untouched) and `bossHit` (one hit to bosses).
- Sounds (new, not listened to): a thunder crack; a crackle while carried.

## 6. Conveyor belts (the user's words)

Mechanical belts that move side to side and **carry any entity**. The sprite shows the **plates turning around the
gears**. **Horizontal and diagonal** (never vertical). Diagonal depends on how slopes work for the player: to check.

### Approved design (the user, 2026-12-08)

- **The game has no slopes**, so the diagonal belt works like an **escalator** (the user): it carries whatever stands on
  it up or down in small 16 px steps (the existing low-step rule climbs them), not a smooth ramp. Rejected: a real
  slope system for the whole game.
- **One editor object "Cinta transportadora"** (`conveyor`), placed and dragged to its length: **horizontal**, or
  **diagonal at 45°** (up to the right or up to the left). Props: direction, speed (default 2 tiles/s = 128 px/s, a
  bit slower than walking: you can walk against it). Solid: you stand on it; what reaches the end drops off.
- **Carries** players, enemies and objects (boxes, bombs, Thunder Crates, the helmet…); **not bosses** (like the
  gravity zones; Claude's proposal, not objected to).
- **ON/OFF switches REVERSE it** (the user), through the editor's usual "Conectar" links (`activatable`, prop `id`).
- **Approach A (the user):** an object with solid BODY PARTS (like the Scale's pans) — horizontal = one part, diagonal
  = a staircase of 16 px parts — and a generic "surface speed" on solid bodies: whatever stands on a part moves with
  it (players through `standBody`, entities through the belt). Rejected: B, tiles with the old material `conveyor`
  hook (player only, the diagonal would need new mini-step tiles, gears hard to draw across tiles).
- Look: one continuous belt with gears at both ends and plates turning around them (new art files); the diagonal
  one drawn as escalator steps (no rotated pixels).
- *Built differently (2026-12-08):* the escalator is physically a smooth 45° line instead of 16 px steps (the 39 px
  player wedged between two 16 px steps going down). Then **the user** (same day, after testing 0.5.254): the belt
  left the player hanging jittering at its end (fixed); **the diagonal must be the same belt tilted, not a triangular
  ramp, and solid everywhere**; the editor picks flat / diagonal by itself from the dragged end; the bot must know
  every new object (belts, bubble columns, gravity zones: done; it uses no objects); smooth the online reversal and
  optimise. Asked Claude's proposal about bosses on belts: Claude proposed NO (hand-tuned attacks; like gravity zones)
  — waiting for the user. Asked to SEE the "enemies don't walk down an escalator" issue: arena
  `tools/levelgen/arenas/cinta_enemigos.json` + capture `SHOT_CINTA_ENEMIGOS=1`.
- Then **the user**: enemies must walk down escalators, on the floor AND on the ceiling (done 0.5.256), and a TEST
  LEVEL to try the six objects: `tools/levelgen/arenas/objetos_nuevos.json` (open it with
  `love . --editor tools/levelgen/arenas/objetos_nuevos.json` and play with «Probar», F5): helmet → falling spikes and a
  lava tile; bubble columns in a sunken pool (one lifts you to a ledge with a star, one pulls you down, a box); timer
  button → a floor-to-ceiling wall of breakables and stars in the air; low zone with a 5-tile ledge and a Hopper, high
  zone with steps and a box; two Thunder Crates and a pen of Crabbies and Gummies, a breakable wall; belts (one with a
  box, one reversed by the ON/OFF activator above it), an escalator up to a landing and one down with Crabbies walking
  down it and one upside down under the landing and the escalator; the goal. Signs `test.*` (translations). Capture:
  `SHOT_OBJETOS=1` (and check `objetos_nivel`). No full battery this time (the user: the PC overheats): targeted
  harnesses only.

