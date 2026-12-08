# Player helmet — implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:executing-plans (or subagent-driven-development). Steps use
> checkbox (`- [ ]`) syntax.

**Goal:** a `helmet` item the designer places; the player carries it, puts it on, and it absorbs one hit of anything
and makes falling things bounce off the head.

**Architecture:** a carryable item entity with a new generic carry trait `wearable` (+ hook `onWear(pa)`); the
player's `helmet` flag and its rules live in a new player part `src/player/PlayerHelmet.lua`, hooked into
`takeDamage` / `hurt` / `die` / `squash` right after the shield; the head bounce is one new generic result
`'headbonk'` in `Interactions` (base rule, any entity). Online: one own-state bit + one snapshot flag.

**Tech:** LÖVE 11 / Lua; tests through `tools/tests/run.sh` only.

**Spec:** [new-objects-2026-12.md § 1](new-objects-2026-12.md#1-helmet-the-users-words)

## Global constraints

- Golden rule 1: everything below except rendering is shared simulation (SP, server, online prediction); no
  `love.graphics` / real `Input` / real `Sound` outside render functions (fx via `Entity.emitFx`, sounds via `Sound.play`
  as the shield does).
- Golden rule 2: the head bounce and `wearable` are BASE rules; no type copies another's code.
- Rule 7: the helmet is never saved; respawn, death and level end clear it.
- Art: `assets/images/enemies/gummy/casco.png` as is, drawn at `GUMMY_SCALE` (4); integer positions.
- The antennae stick out ABOVE the helmet (the user).
- Network: `Protocol.VERSION` 129 → 130, `version.txt` 0.5.248 → 0.5.249.
- Editor label Spanish: `Casco`, category `Objetos` (same as `box`); description in Spanish.
- Comments and commit messages in Spanish.

## Decision the builder must keep (my call, told to the user)

**Putting it on = HOLD crouch 0.25 s while carrying it, without pressing UP.** Reason: CROUCH + UP must still put it
down (the user); a crouch press that equips at once would make that impossible. A crouch already held when picking it
up does not count: the hold starts from a fresh press.

## Review focus

1. Crouch held while picking the helmet up → must NOT equip instantly (test `casco_poner`).
2. Already wearing one and carrying another → crouch-hold does nothing, keeps carrying (`casco_poner`).
3. Drowning with a helmet → helmet breaks, drown timers reset exactly like the shield (`casco_golpes`).
4. Swallowed by the Carnivorous Plant → the first bite is absorbed by the helmet (`casco_golpes`).
5. Respawn after death / checkpoint → no helmet (`casco_golpes`).

---

### Task 1: the helmet item + `wearable` carry trait + wearing it

**Files:**
- Create: `src/world/entities/types/items/helmet.lua`
- Create: `src/player/PlayerHelmet.lua` (part of `PlayerAdventure`, loaded like `PlayerPowerups.lua`)
- Modify: `src/world/systems/Carry.lua` (header comment + `Carry.step`), `src/player/PlayerAdventure.lua` (load the
  part; init `o.helmet=false, o.wearHoldT=0`; set `wearReq` in the input step near line 554; clear in `respawn`)
- Test: `tools/tests/mechanics/main.lua` case `casco_poner`

**Interfaces — produces:**
- class trait `wearable = true`, hook `e:onWear(pa)` → the item is consumed (`alive = false`, `carriedBy` cleared).
- `PlayerAdventure:canWear()` → `not self.helmet`; `PlayerAdventure:wearHelmet()` sets `self.helmet = true`, puff,
  `Sound.play('helmetBounce')`.
- `pa.wearReq` (bool, set for one step when the 0.25 s hold completes; `WEAR_HOLD = 0.25` in PlayerAdventure).
- `Carry.step`: new branch before the throw branch — `held and pa.wearReq and held.wearable and pa:canWear()` →
  `release`, `held:onWear(pa)`.
- Item: `name='helmet'`, sprite drawn like a resting Gummy helmet, `carryable = true`, `wearable = true`; physics like
  `box` (falls, rests).

- [ ] **Step 1: failing test `casco_poner`** in a `room(24, 9, ...)` with `{ type='helmet', col=8, row=8 }`:
  grab (as `cases.cargar`) → `h.carriedBy == pa`; hold `stub.state.crouch` 0.4 s → `pa.helmet == true`,
  `h.alive == false`; second room: crouch held BEFORE grabbing, keep holding 0.1 s after → `pa.helmet == false`;
  third room: grab, crouch + `grab_pressed` within 0.1 s → helmet on the floor (`carriedBy == nil`, `alive`),
  `pa.helmet == false`; fourth: `pa.helmet = true` beforehand, grab another, hold 0.4 s → still carried.
- [ ] **Step 2:** `tools/tests/run.sh mechanics ONLY=casco_poner` → FAIL (unknown type `helmet`).
- [ ] **Step 3:** implement the files above; add a row to the mechanics header comment and to
  `tools/tests/README.md` (`mechanics` row).
- [ ] **Step 4:** `run.sh mechanics ONLY=casco_poner,cargar` → both OK.
- [ ] **Step 5:** commit (Spanish message).

### Task 2: the helmet absorbs one hit of anything

**Files:** Modify `src/player/PlayerHelmet.lua`, `src/player/PlayerAdventure.lua` (`takeDamage`, `hurt`,
`die`). Test: `casco_golpes`.

**Interfaces — produces:** `PlayerAdventure:breakHelmet()`: `helmet = false`, invulnerability
`1.6 * Difficulty.k('invuln')`, `hurtT, hitNow = HURT_FLASH, true`, `Sound.play('helmetBreak')`,
`Entity.emitFx('helmet_break', x, headY)`. In each of the three functions the helmet branch sits right AFTER the
shield branch and is identical to it (same knockback in `hurt`, same drown reset and hop in `die`, `force` not
stopped). Order: shield, then helmet.

- [ ] **Step 1: failing test `casco_golpes`**: with helmet, a Gummy from the side → `hp` unchanged, `helmet == false`,
  invulnerable; after invulnerability ends a second side hit → `hp - 1`. With helmet, `pa:die()` (spikes) → alive,
  `helmet == false`; `pa:die(nil, true)` → dying. Shield + helmet → first hit: `shield == false`, `helmet == true`.
  Helmet + drowning (`die(true)`) → alive, `drownTimer == 0`. Helmet + plant swallow → after the first bite `hp`
  unchanged, `helmet == false`. Death then `respawn()` → `helmet == false`.
- [ ] **Step 2:** run → FAIL. **Step 3:** implement. **Step 4:** `run.sh mechanics ONLY=casco_golpes,fuente_base` OK.
- [ ] **Step 5:** commit.

### Task 3: falling things bounce off the helmet

**Files:** Modify `src/world/entities/base/Interactions.lua` (doc header + `check` + `run`),
`src/world/entities/base/Entity.lua` (default `Entity:headBonk(pa)`), `src/player/PlayerGroundPound.lua`
(`squash`), `src/world/entities/types/traps/spikefall.lua` (its own `onHeadBonk`). Test: `casco_cabeza`.

**Interfaces — produces:**
- `Interactions.onHead(pa, e)` → true when `e` comes DOWN onto the head: `(e.vy or 0) > 0`, `e`'s outer bottom is
  within the top third of `pa`'s outer box, and `e.x` within `pa`'s outer width.
- In `check`, after every other rule: `if pa.helmet and (r=='hurt' or r=='kill') and Interactions.onHead(pa, e)
  then return 'headbonk' end`.
- In `run`: `'headbonk'` → `(e.onHeadBonk or Entity.headBonk)(e, pa)`, `Sound.play('helmetBounce')`,
  `pa.helmetBonkT = 0.25` (render only); the helmet stays.
- `Entity:headBonk(pa)`: `vy = -max(260, |vy| * 0.5)`, `vx = ±240` away from `pa.x`, `onGround = false`.
- `SpikeFall:onHeadBonk(pa)` (the user, 2026-12-07: not a plain vanish): new state `'bonked'` = the same motion and
  spin as the enemies' fly-off death (`dead_fling`: `FLING_VX/VY`, `FLING_T`, exported from `Entity`), NOT a real
  death; at the end → its `'vanish'` → `'regrow'` at home, as always (`rainspike` inherits it).
- Ceiling Crabbies falling spike-first (`drop_fall`: spike cover and the ice Crabby's icicle): `Crabby:onHeadBonk`
  pushes it sideways (`vx = ±240`, `vy = -260`) and it keeps its fall, sticking into the floor as usual.
- Boss attacks (falling icicles of bosses, boss bodies) are NOT head bonks: they break the helmet as a normal hit.
- `squash(dirX)`: with `helmet` → no stun / no squash; hop `vy = -240`, bonk sound; helmet stays; returns `false`.

- [ ] **Step 1: failing test `casco_cabeza`**: helmet + a `spikefall` triggered above → no `hp` loss, helmet intact,
  spike goes `'bonked'` and later back to `'armed'` at home; a ceiling `crabby` (spike cover) and a `crabby_ice`
  (icicle cover) dropping on the head → no `hp` loss, helmet intact, the crab ends `drop_stuck` to one side; same with a thrown `bombobject` falling on the head (no hurt, it bounces sideways) and a
  `crabbytramp` landing on the player (`squashT == 0`, `stunT == 0`); WITHOUT helmet the same spikefall kills
  (control). Side hit with helmet still breaks it (not a head bonk).
- [ ] **Step 2:** run → FAIL. **Step 3:** implement. **Step 4:** `run.sh mechanics` (whole harness: Interactions is
  shared by everything) → OK.
- [ ] **Step 5:** commit.

### Task 4: drawing it (antennae over the helmet) + editor

**Files:** Modify `src/player/PlayerRender.lua` (after the body, before the shield bubble), the editor's item
palette if items are not auto-listed (check `docs/levels/editor.md`). Preview:
`~/FlappyMonster_pruebas/casco/vista_previa.png`.

**Decisions:** `casco.png` at `GUMMY_SCALE`, its bottom edge on the monster's head row (find it in `monstrito1.png`:
the first row of the head below the antennae), following crouch / squash / ground-pound / action poses by the same
offsets the body uses; bonk squish as the Gummy's (`1 + 0.12k`, `1 - 0.18k`). The antennae: after the helmet, redraw
the current frame's antenna rows only (a `Quad` of rows 0..N of the frame; no stencils, rule 9). Flip with `facing`.

- [ ] **Step 1:** implement; `luajit -bl` syntax check on changed files.
- [ ] **Step 2:** capture idle / walk / crouch / jump / ground pound with a helmet into the preview (extend
  `mechanics` `SHOT_PROPS=1` with a `casco` row — no ad-hoc script); look at it.
- [ ] **Step 3:** commit.

### Task 5: online

**Files:** `src/network/Protocol.lua` (`F_HELMET = 512` in own state; `P.PF_HELMET = 1024`; VERSION 130 + history
line), `server/srv/broadcast.lua` (player flags) (set `PF_HELMET`), `src/states/online/OnlineAdventureNet.lua` (player flags)
(`helmet = band(d[6], PF_HELMET) ~= 0`), `src/player/OnlinePlayer.lua` (draw it with the same render function as
Task 4), `version.txt`. Test: extend `tools/tests/online_helmet` (+ its `level.json`) with case "casco del jugador".

- [ ] **Step 1: failing online test**: bot carries and puts on a helmet; the client sees `helmet` on it; a
  pufferfish prick breaks it with no hp loss; the local player's predicted helmet matches the server's own state.
- [ ] **Step 2:** run `run.sh online_helmet LEVEL=tools/tests/online_helmet/level.json` → FAIL.
  **Step 3:** implement. **Step 4:** run → OK.
- [ ] **Step 5:** commit.

### Task 6: docs, reference, battery, release

- [ ] `docs/gameplay/player.md` (helmet section + history: the user's verdicts from the spec),
  `docs/gameplay/carry-and-push.md` (`wearable`, `onWear`, the hold rule), `docs/entities/overview.md` (`headbonk`,
  `onHeadBonk`), `docs/architecture/netcode.md` (v130), the spec's status table → "built 0.5.249, not played",
  `docs/design/README.md` row.
- [ ] `run.sh docs_reference`, `run.sh project_check`, then `run.sh all` → ends "TODO OK".
- [ ] Commit, `git fetch`, `git log HEAD..origin/master` empty, push. Deploy: from Linux (the user; Mac deploy broken).
- [ ] Tell the user what only a person can judge: the look on the monster, the 0.25 s hold, the bonk feel.
