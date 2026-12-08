# Secret moves (2026-11-24) — draft, not built

Three hidden moves for the monster in Adventure (platform mode). The game never explains them. Chosen by the user
from a list of 10 (2026-11-24): **belly slide, wall bounce, hover**. Rejected / not chosen: super pound jump, triple
flap, spinning drill, roar, combo rebound, dash, charged throw.

Status: being designed with the user. Open questions are marked **OPEN**.

## The three moves (the user's words first)

### 1. Belly slide
Crouch while running → the monster slides on its belly. Goes through 1-tile-high gaps and knocks over small enemies.

What the code does today: crouching on the ground stops walking (`PlayerAdventure.update`, "Agachado en el suelo no
se anda"); the crouched hitbox already exists and fits 1-tile tunnels (`canStand`).

### 2. Wall bounce
Jump against a wall while falling → it pushes off to the other side. **Only once** before touching the ground again.

What the code does today: any jump press in the air spends the double jump (`jumpsLeft`); there is no wall contact
flag for the player.

### 3. Hover
Hold jump while falling → it floats for a few seconds. The user: **"almost no extra height, it only keeps the height
a few seconds longer"**. By magic (the monster has no wings).

What the code does today: players often keep jump held after a jump (variable jump reads it while rising), so "hold
jump while falling" alone would fire by accident on almost every jump.

## Shared rules (from the project)

- Same simulation in single player, the server and the online client (prediction): new own-state fields →
  `Protocol.VERSION` + 1, `version.txt` bump.
- New poses / sounds are real asset files; the poses join `assets/anim/player.json` (the user hand-edits player
  sprites: never overwrite them).
- Not in Flappy levels (flight mode).
- Docs: `docs/gameplay/player.md` gets a section when built; tests in the `mechanics` harness.

## OPEN

- Available from the start (just never explained) or unlocked somewhere?
- Input for each move and how it shares buttons with double jump / ground pound / crouch.
- Numbers (slide length, bounce force, hover time), looks and sounds.
- Bots, online, Free Play, editor tests.
