# Gravity zones — implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:executing-plans (or subagent-driven-development). Steps use
> checkbox (`- [ ]`) syntax.

**Goal:** a `gravityzone` area (low ×0.5 / high ×1.44) that changes only gravity for players, enemies and objects
inside it, with its own look, enter / leave sounds and a slowed, echoing soundscape for the local player.

**Architecture:** first a pure refactor: gravity becomes one module, `src/world/systems/Gravity.lua`, and every
non-boss falling body goes through `Entity:gravity` / `Entity:applyGravity` (the player through `Gravity.k`), with no
behaviour change. Then the zones are LEVEL DATA built from the placements (like point zones: `Level.lua` builds
`level.gravityZones`), so single player, the server and the online prediction compute the same gravity with no
snapshot fields. Audio is client-only (`src/audio/GravityAudio.lua`, driven by the states).

**Tech:** LÖVE 11 / Lua; tests only through `tools/tests/run.sh`.

**Spec:** [new-objects-2026-12.md § 4](new-objects-2026-12.md#4-gravity-zones-the-users-words)

## Global constraints

- Golden rule 1: `Gravity` is shared simulation (no `love.graphics`, no real Sound); drawing lives in render
  functions; `GravityAudio` runs only in the client states.
- Golden rule 2: the zone multiplier is applied in the BASE (Entity helpers, Push-style); types only call the helper.
- Bosses (`def.boss`) and their attacks keep `ADV_GRAVITY` (the user). Visual-only arcs (geyser, box debris) too.
- Values: `Gravity.LOW = 0.5`, `Gravity.HIGH = 1.44` (single jump peak ≈ 70 px: clears a 64 px block only just),
  `Gravity.LOW_FALL_MAX = 520` px/s (top fall speed of any body inside a low zone). Prop `power` overrides the preset.
- Rule 4: zone art and the 4 sounds are committed files made by generators.
- Network: `Protocol.VERSION` 132 → 133, `version.txt` 0.5.251 → 0.5.252.
- Editor (Spanish): label `Zona de gravedad`, category `Mecanismos`, props `corner` (point), `kind`
  (`low`/`high`, shown "Baja"/"Alta"), `power` (0 = preset; 0.2-3).
- Comments and commit messages in Spanish.

## Builder's calls (told to the user)

- In levels with a beat clock (`level.beat`) the MUSIC is not slowed (the clock follows the music's position); sound
  effects still are.
- "Inside" = the body's centre (`x, y`) in the rectangle.

## Review Focus

1. A zone edge crossed mid-jump: the arc bends smoothly, no snap of `vy` (`gravedad_borde`).
2. Leap / ram / hopper enemies jumping inside a high zone must still land where they aimed, or at least never get
   stuck in a ceiling (`gravedad_entidades` checks a Hopper lands on the floor in a high zone).
3. Leaving the level while inside a zone → pitch, echo and ambience back to normal (`gravedad_sonido`).
4. The Hurry ("¡date prisa!") and the Timer button music rate combine with the zone rate, none undoes the other
   (`gravedad_sonido`).
5. Online: the client predicting a low-gravity jump gets no corrections (`online_helmet` phase G).

---

### Task 1: the Gravity module + refactor with NO behaviour change

**Files:**
- Create: `src/world/systems/Gravity.lua`
- Modify: `src/world/entities/base/Entity.lua` (the 8 `ADV_GRAVITY` sites), `BombCore.lua`, `Sled.lua`,
  `behaviors/leap.lua`, `behaviors/ram.lua`; types `gloomy`, `crabby_ice`, `hopper`, `mortar` (falling projectile),
  `crabbytramp`, `beetle`, `spikefall`, `piranha`, `box` (physics line only), `crabby`, `iceberg`;
  `src/player/PlayerAdventure.lua:674` (multiply `gravM` by `Gravity.k`). Leave: every `types/bosses/*`, `Boss.lua`,
  `DataBoss.lua`, `geyser.lua`/`box.lua` particle arcs, the death jump at `PlayerAdventure.lua:537`.
- Test: `tools/tests/mechanics/main.lua` case `gravedad_base`

**Interfaces — produces:**
- `Gravity.k(level, x, y) -> number` (1 with no zone; product of the zones containing the point).
- `Gravity.g(level, x, y) -> number` = `ADV_GRAVITY * Gravity.k(...)`.
- `Gravity.fallMax(cap, k) -> number|nil`: `cap` unchanged when `k >= 1`; `min(cap or inf, LOW_FALL_MAX)` when `k < 1`.
- `Entity:gravity(level) -> number`: `ADV_GRAVITY` for `def.boss`, else `Gravity.g(level or self.levelRef, self.x, self.y)`.
- `Entity:applyGravity(level, dt, cap, mult)`: `vy += gravity * dt * (mult or 1) * (flipped and -1 or 1)`, clamped by
  `Gravity.fallMax(cap, k)` when moving down.
- `level.gravityZones` (list, may be nil): read by `Gravity.k`; filled in Task 2.

- [ ] **Step 1:** case `gravedad_base`: a room with no zones → `Gravity.k == 1` everywhere; a Crabby dropped from 4
  tiles and a Box dropped from 4 tiles land on the same step as recorded before the refactor (record the landing
  step counts with the current code first, hard-code them in the test); a level with
  `gravityZones = {{x0=0,y0=0,x1=1e6,y1=1e6,k=0.5}}` gives `Gravity.k == 0.5` and a boss entity still `ADV_GRAVITY`.
- [ ] **Step 2:** `run.sh mechanics ONLY=gravedad_base` → FAIL (module missing).
- [ ] **Step 3:** write `Gravity.lua`, the two Entity helpers, and switch the listed sites to them (arc formulas use
  `e:gravity(level)` instead of `ADV_GRAVITY`).
- [ ] **Step 4:** `run.sh mechanics ONLY=gravedad_base` → OK; then `run.sh all` → ends `TODO OK` (behaviour unchanged).
- [ ] **Step 5:** commit "Gravedad centralizada (1/5): systems/Gravity…".

### Task 2: the zone — entity, level data, physics

**Files:**
- Create: `src/world/entities/types/mechanisms/gravityzone.lua` (placement only, like `pointarea.lua`: ghost, never
  sent, `rectOf` like `blizzard.lua`, props in Global constraints; editor `drawEditorOverlay` shows the rectangle)
- Modify: `Gravity.lua` (+ `Gravity.build(placements) -> list of {x0,y0,x1,y1,k,kind}`), `src/world/level/Level.lua`
  (next to `PointAreas.build`: `self.gravityZones = Gravity.build(self.entities)`), the entity catalog list
- Test: mechanics cases `gravedad_salto`, `gravedad_entidades`, `gravedad_borde`, `gravedad_agua`

**Interfaces — consumes:** Task 1. **Produces:** `level.gravityZones` entries `{x0, y0, x1, y1, k, kind}` (px).

- [ ] **Step 1:** tests:
  - `gravedad_salto`: single jump feet rise: normal ≈ 100 px (sanity), low ≥ 180 px, high between 64 and 80 px; in a
    high zone the player standing next to a 1-tile step gets on top with one jump; with the double jump, low ≥ 300 px.
  - `gravedad_entidades`: a Box and a Crabby fall 4 tiles: low takes ≥ 1.3× the normal time, high ≤ 0.9×; in low the
    fall speed never exceeds 520; a Hopper in a high zone ends on the floor (not in a block); a boss (any `def.boss`
    type placed in the zone) falls like outside.
  - `gravedad_borde`: jumping across the zone edge: no single-step change of `vy` larger than `ADV_GRAVITY*1.44/60+1`.
  - `gravedad_agua`: in water inside a low zone the sink speed is lower than in water outside.
- [ ] **Step 2:** `run.sh mechanics ONLY=gravedad_salto,gravedad_entidades,gravedad_borde,gravedad_agua` → FAIL.
- [ ] **Step 3:** implement; tune `HIGH` only if `gravedad_salto` says the step is missed / cleared too easily.
- [ ] **Step 4:** same command → OK; `run.sh project_check` → OK.
- [ ] **Step 5:** commit "Zonas de gravedad (2/5): …".

### Task 3: look — art, level render, editor

**Files:**
- Create: `tools/art/world/make_gravity_zones.py` → `assets/images/mechanisms/gravity/low-fill.png`,
  `high-fill.png` (16×16 tileable, mostly transparent, hard-edged), `low-edge.png`/`high-edge.png` (16×16 border
  tile), `low-motes-Sheet.png` (bluish motes, 3 frames 4×4) and `high-streaks-Sheet.png` (orange streaks, 3 frames
  2×6); scale `GUMMY_SCALE`.
- Modify: `Gravity.lua` (+ `Gravity.render(level, camX, camY)`, render-only, visible part only, particles a pure
  function of time — low drifts up, high falls), `src/world/level/LevelRender.lua` (next to `PointAreas.render`),
  `gravityzone.lua` (editor icon), `tools/tests/mechanics/main.lua` (`SHOT_GRAVEDAD=1` → `<save>/mechanics_gravedad.png`)
- Preview for the user: `~/FlappyMonster_pruebas/gravedad/vista_previa.png`.

- [ ] **Step 1:** generator + assets; `run.sh mechanics SHOT_GRAVEDAD=1` produces the capture; look at it.
- [ ] **Step 2:** `run.sh project_check` → OK (asset paths); `love . --editor` opens with the object (`run.sh editor_open`).
- [ ] **Step 3:** commit "Zonas de gravedad (3/5): arte…".

### Task 4: sound — slowdown, echo, ambience, enter / leave

**Files:**
- Create: `src/audio/GravityAudio.lua` (`GravityAudio.update(level, pa, dt)`, `GravityAudio.reset()`); sounds via
  `tools/sounds/props.py`: `gravityIn`, `gravityOut`, `gravityLowAmb`, `gravityHighAmb` (loops) + their index rows.
- Modify: `src/audio/Sound.lua`: `Sound.setWorldRate(r)` — multiplies the pitch of every `Sound.play`/echo clone/loop
  and the music (`musicRate * worldRate`, applied wherever music pitch is set; `setMusicPitch` keeps multiplying);
  `Sound.setZoneEcho(k)` (effective echo = max(level echo, zone echo)); `Sound.leaveMatch` resets both.
  `AdventureState` and `OnlineAdventureState` update: call `GravityAudio.update(self.level, <local player>, dt)`.
- Behaviour: entering → `gravityIn`, ramp world rate to 0.8 over 0.3 s, zone echo 1, the kind's ambience loop;
  leaving → `gravityOut`, ramp back to 1, echo 0, loop off. `level.beat` → music rate untouched.
- Test: mechanics case `gravedad_sonido` (with the harness's Sound): inside → `Sound` world rate ≤ 0.81 after 0.5 s,
  echo on, ambience loop on; outside → 1, off; Hurry on + inside → music pitch = `Hurry.RATE * 0.8`; with a beat
  clock the music pitch stays the clock's; `Sound.leaveMatch()` → 1, echo off, loop off.

- [ ] **Step 1:** write `gravedad_sonido`; run → FAIL.
- [ ] **Step 2:** sounds (generator, index), `Sound` changes, `GravityAudio`, the two state hooks.
- [ ] **Step 3:** `run.sh mechanics ONLY=gravedad_sonido` → OK.
- [ ] **Step 4:** commit "Zonas de gravedad (4/5): sonido…" (sounds not listened to: say so).

### Task 5: online, docs, release

**Files:**
- Modify: `src/network/Protocol.lua` (VERSION 133), `version.txt` (0.5.252), `tools/tests/online_helmet/level.json` (a
  low zone) + its harness phase G (the client jumps inside it: corrections stay as in phase A; server and client
  agree on the apex within 8 px).
- Docs: a new page `docs/gameplay/gravity.md` (skeleton: what · files · data · SP / server / client · how to extend · tests ·
  decisions with the user's verdicts) + a line in `docs/README.md` and CLAUDE.md's docs table; `docs/audio/sound.md`
  (world rate, zone echo); `docs/entities/overview.md` (the gravity helpers); `docs/architecture/netcode.md` (v133);
  `tools/tests/README.md` rows; design doc + README status "built 0.5.252, not played".
- [ ] **Step 1:** `run.sh online_helmet LEVEL=tools/tests/online_helmet/level.json` → OK.
- [ ] **Step 2:** `run.sh docs_reference`, `run.sh project_check` → OK; `run.sh all` → `TODO OK`.
- [ ] **Step 3:** commit, fetch / check `origin/master`, push, `tools/deploy_server.sh`; report version + commit.
