# Conveyor belts — implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:executing-plans. Steps use checkbox (`- [ ]`) syntax.

**Goal:** a `conveyor` object, horizontal or a 45° escalator, that carries players, enemies and objects standing on
it (not bosses) and that ON/OFF switches reverse.

**Architecture:** `src/world/entities/types/mechanisms/conveyor.lua`, an entity with solid `bodyParts()` (horizontal: one
part the belt's length × 1 tile; diagonal: a staircase of 16×16 px parts, 4 per tile). Every part carries the
generic field `surfaceVx` (px/s, signed; 0 when off). Players: `PlayerAdventure._update` adds
`standBody.surfaceVx * dt` to its ride offset (`rdx`), so the low-step rule (StepUp, solid bodies included) climbs the
diagonal steps. Entities: the belt's own update moves the entities whose feet rest on a part (horizontal `dx`; on
the escalator `dx` and the stair's `dy`), like the Cable car carries its riders. Direction = `props.dir` flipped when
its linked activators' `level:signal(id)` differs from the level's start (pure function of the tiles: SP / server);
the flip travels in the netPack for the client.

**Tech:** LÖVE 11 / Lua; tests only through `tools/tests/run.sh`.

**Spec:** [new-objects-2026-12.md § 6](new-objects-2026-12.md#6-conveyor-belts-the-users-words)

## Global constraints

- Props: `corner` (point: the far end; horizontal = same row, diagonal = col and row change equally — the editor
  drags it, `Conveyor.shape` snaps it), `kind` (`flat` | `diag`), `dir` (1 right / -1 left; on a diagonal, +1 = up
  the slope), `speed` (px/s, default 128, 32-400), `id` (activatable, default 1).
- 45° only; up-right if the corner is up-right of the start, up-left if up-left.
- Bosses (`def.boss`) are never carried; players carried only while standing on a part (`standBody`).
- Art: `tools/art/world/make_conveyor.py` → `assets/images/mechanisms/conveyor/` (16×16 tiles at ×4: flat end /
  middle / end, diagonal step tile; 4 animation frames each).
- Network: `Protocol.VERSION` 134 → 135; `version.txt` 0.5.253 → 0.5.254. Editor label Spanish `Cinta transportadora`.

## Review Focus

1. A player walking AGAINST a belt: still moves (slower), never stuck.
2. A belt ending at a wall: riders pile against the wall, nothing is pushed into it.
3. Reversal while someone stands on it: direction changes next step, no teleport.
4. A Box (solidFull) on a belt with a player standing on the Box: both move together.
5. Online: the client predicting its own player on a belt gets no corrections.

---

### Task 1: the flat belt — parts, carrying, reversal
**Files:** create `src/world/entities/types/mechanisms/conveyor.lua` (+ `Entities.lua` TYPES); modify
`src/player/PlayerAdventure.lua` (`rdx += ride.surfaceVx * dt`); tests in `tools/tests/mechanics/main.lua`.
- [ ] Tests: `cinta_jugador` (standing still on a 6-tile belt going right: moves ≥ 1.5 tiles/s; walking against it:
  still advances left; reaching the end: falls off), `cinta_cosas` (a Crabby and a smallbox on it move with it; a
  boss on it does not), `cinta_invertir` (switch an activator linked to it: next steps go the other way),
  `cinta_pared` (belt into a wall: the box stops at the wall, not inside it). Run → FAIL.
- [ ] Implement; run → OK; commit.

### Task 2: the diagonal escalator
- [ ] Tests: `cinta_escalera` (a 4-tile up-right escalator going up: a player standing at the bottom ends on the top
  landing within 4 s without pressing anything; going down: from the top reaches the bottom; a smallbox is carried
  up too). Run → FAIL. Implement (stair parts, entity `dy`); run → OK; commit.

### Task 3: look, editor, capture
- [ ] Generator + assets; `render` (plates move with time × direction; still when speed 0); editor overlay (the
  shape while dragging) and icon; `SHOT_CINTA=1` capture → look at it; `run.sh editor_open`; commit.

### Task 4: online, docs, release
- [ ] `online_helmet` phase I: the client stands on a belt and is carried ≥ 1 tile, corrections ≤ 2.
- [ ] Protocol 135, version 0.5.254; docs (`docs/gameplay/carry-and-push.md` "Conveyor belts" section; netcode v135;
  design status; test README); `docs_reference`, `project_check`, `run.sh all` → TODO OK; review; push; deploy.
