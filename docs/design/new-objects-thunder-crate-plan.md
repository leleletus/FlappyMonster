# Thunder Crate — implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:executing-plans. Steps use checkbox (`- [ ]`) syntax.

**Goal:** a carryable `thunder_crate` that, hit hard, ground-pounded or thrown into an enemy, explodes in lightning:
enemies within ~4 tiles fly off spinning, bosses take one hit, players are never hurt.

**Architecture:** two generic options in `Explosions.blast` (`safe`, `bossHit`); the crate is a `SmallBox` subclass
(items/box.lua exports its classes) in `items/thundercrate.lua` that overrides `breakApart` to explode instead of
breaking. Everything runs in the shared simulation (SP / server); clients see it through snapshots and fx / sound
events, like the bomb.

**Tech:** LÖVE 11 / Lua; tests only through `tools/tests/run.sh`.

**Spec:** [new-objects-2026-12.md § 5](new-objects-2026-12.md#5-blast-block-the-users-words-a-pow-block)

## Global constraints

- Radii (tiles): `kill = 4, hurt = 4, push = 5` with `safe = true, bossHit = true`.
- Triggers = SmallBox's: `BREAK_LAND 650`, `BREAK_WALL 500`, ground pound, deadly ground; + thrown into an enemy /
  boss while airborne (`thrownBy` set). Out of the level: silent respawn, no blast.
- Prop `respawn`: default 8, min 0, max 60; 0 = never comes back.
- Editor: label `Bloque Trueno`, category `Objetos`, description in Spanish.
- Art: `tools/art/world/make_thunder_crate.py --apply` → `assets/images/mechanisms/thunder/` (crate 12×12 ×3 frames at
  ×4; bolt fx 32×32 ×4 frames).
- Sounds (`tools/sounds/props.py`): `thunderBlast`, `thunderCrackle` (carried, every ~0.6 s).
- Network: `Protocol.VERSION` 133 → 134; `version.txt` 0.5.252 → 0.5.253.

## Review Focus

1. A crate exploding next to the player who threw it: no damage, no shove, no invulnerability change.
2. A crate inside another crate's blast: chains (explodes), does not just break.
3. Boss already invulnerable: no hit, no crash; boss in intro / dormant: nothing.
4. `respawn = 0`: after exploding it is gone for good (`alive = false`), online too.
5. Carried crate when the carrier takes damage / dies: dropped, no blast.

---

### Task 1: `Explosions.blast` options `safe` and `bossHit`
**Files:** `src/world/systems/Explosions.lua`; test `tools/tests/mechanics/main.lua` case `trueno_explosion`.
- [ ] Test: in a room, `Explosions.blast(level, x, y, {kill=4, hurt=4, push=5, safe=true, bossHit=true})` with a
  player 1 tile away (hp unchanged, vx/vy unchanged, not dying), a Crabby 3 tiles away (`dead_fling`), a Gummy 4.5
  tiles away (knocked, alive), a boss (`gianthopper`, made active) 2 tiles away (hp − 1); without the options the
  player at 1 tile is hurt (sanity). Run → FAIL.
- [ ] Implement: `safe` skips the players loop; `bossHit`: an entity with `def.boss` and `damage` within `hurtR` →
  `e:damage(1, 'blast')` (instead of `onBlastHit`). Run → OK.
- [ ] Commit.

### Task 2: the Thunder Crate
**Files:** create `src/world/entities/types/items/thundercrate.lua` (+ name in `Entities.lua` TYPES);
`items/box.lua` exposes `Box`, `SmallBox` (as `Box.SmallBox`) for subclassing; art via the generator.
- [ ] Tests (mechanics): `trueno_golpes` (thrown to the floor from 2 tiles up / into a wall running → explodes and a
  Crabby 3 tiles away flies off; gently put down → nothing; ground pound on it → explodes; on spikes → explodes);
  `trueno_lanzado` (thrown into a Crabby → explodes); `trueno_cadena` (two crates 2 tiles apart: one goes off, the
  other too); `trueno_reaparece` (respawn 8 → back at its start; respawn 0 → `alive == false` for good); `trueno_jugador`
  (the thrower standing at 1 tile: hp unchanged). Run → FAIL.
- [ ] Implement: `breakApart(quiet)` → quiet (out of level) = SmallBox behaviour without blast; else state `blast`,
  `Explosions.blast(level, x, y, RADII, self)`, fx `thunder_blast`, sound `thunderBlast`, then 'gone' / `alive=false`
  per `respawn`; `onBlastHit` → explode; thrown-hit check in `updateCustom` while `thrownBy` and not on ground;
  `render` with the crate sheet (frame 2 while carried, 3 flash at the blast).
- [ ] Run → OK; `run.sh project_check` → OK. Commit.

### Task 3: sounds, fx, capture
- [ ] `thunderBlast`, `thunderCrackle` in `tools/sounds/props.py` + `assets/sounds/index.json`; fx `thunder_blast`
  (the bolt sheet) in the fx catalog; `run.sh sounds NAMES=thunderBlast,thunderCrackle` → OK.
- [ ] `SHOT_TRUENO=1` capture (crate at rest, carried, the blast mid-way) → look at it. Commit.

### Task 4: online, docs, release
- [ ] `online_helmet` phase H: the client throws a crate at a Gummy: it dies (fly-off) and the client's hp is unchanged.
- [ ] Protocol 134, version 0.5.253; docs: `docs/gameplay/carry-and-push.md` (Thunder Crate section),
  `docs/entities/traps-and-mechanisms.md` or the items page, netcode v134, design status, test README rows;
  `run.sh docs_reference`, `project_check`, `run.sh all` → TODO OK; commit, push, deploy.
