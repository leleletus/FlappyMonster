# Testing without a human

**Always start here — never rebuild a test setup by hand.** Every harness is a small LÖVE app in `tools/tests/<name>/`
(symlinks to `src`, `assets`, `libs`, `settings.lua`, `input.lua`) and runs through ONE command from the repo root:

```
tools/tests/run.sh all                              # the battery (parallel, no visible windows), exit 0 / 1, ends with "TODO OK"
tools/tests/run.sh batch "mechanics" "flyers SEED=3"  # just those, scheduled the same way, with progress
tools/tests/run.sh watch                            # live progress bar of the running battery
tools/tests/run.sh <harness> [VAR=val ...] [-- args]
```

`tools/tests/README.md` is the table of every harness: what it checks, how to run it, its variables. `run.sh` starts
and stops a FRESH local server for `online_*`, copies test arenas to a temporary level file, applies a timeout and
flags Lua errors in the harness or the server.

**Which to run:** gameplay / core change → `run.sh all`. Visual-only change → syntax check + the targeted capture.
After moving, renaming or deleting files → `project_check` (first in the battery). After adding a type, level or
track → `docs_reference` (the battery runs it with `CHECK=1`). Hitbox drawing → `FM_HITBOX=1 run.sh all`.

**When a test needs something new, extend the HARNESS and its README row** — never work around it in a scratch copy.

Syntax check of everything:
`for f in $(git ls-files '*.lua' | grep -v resources/); do [ -L "$f" ] || luajit -bl "$f" >/dev/null || echo "$f"; done`

**What no harness can judge:** how something feels to play, how music sounds, whether art looks right. Say so at
every hand-off.

## The runner — details

`run.sh` starts / stops a FRESH local server for `online_*` (a reused one keeps stale peers → bots never join), copies
`tools/levelgen/arenas/*.json` to a temporary `assets/levels/zz_tmp_*` (the server ignores `_*` names), cleans
`server/published`, applies a timeout (a LÖVE error screen never exits) and flags Lua errors (`Error:` lines,
tracebacks) in the harness or the server log.

**No windows in the user's way, in parallel (2026-10-27, the user: the flashing windows made the computer unusable
and the battery took 20+ min):** Linux with `gamescope` → every harness on a headless gamescope display drawing with the GPU (2026-11-12: under xvfb Mesa draws on the CPU with `llvmpipe`, all cores per harness, and the battery ran the CPU at 100 °C; `FM_TEST_XVFB=1` forces xvfb, with `LP_NUM_THREADS=2`); Linux with `xvfb-run` only → every harness on a virtual display; macOS (and Linux without
xvfb) → windows open OFF-SCREEN and borderless (`src/core/TestWindow.lua`, called at the end of every harness
`conf.lua`; it also wraps later `setMode` calls); drawing and screenshots are unchanged (verified on macOS). On macOS
`SDL_MAC_BACKGROUND_APP=1` stops them stealing focus and showing in the Dock. `FM_TEST_SHOW=1` shows them.

**The battery runner** (`tools/tests/battery.py`, list in `tools/tests/battery.txt`; 2026-12-07, the user: "I have no
idea what is going on" + "make it much faster": 706 s → ~230 s on the Mac, same coverage):
- **Slots** (`FM_JOBS` at once; macOS half the cores, Linux a quarter): each gets `FM_TEST_SLOT` → its own port
  (`FM_PORT`, read by `settings.lua` and `server/main.lua`), save folder (identity suffix `_w<slot>`, `TestWindow.conf`;
  the server's in `server/conf.lua`), update-publish folder (`FM_PUBLISH_DIR`, `server/updates.lua`) and server log. So
  ONLINE harnesses run in parallel (before: one port, ~11 min in a row). Variants of the same non-online harness never
  overlap (they may touch the same repo files). 7 slots made `online_boss gummy_trozos` miss its deadline: the default
  is measured.
- **Longest first**, from the previous run's times (`~/.cache/flappymonster/test_times.json`).
- **Fast mode** (`FM_TEST_FAST=1`, `TestWindow.fastRun`): fixed 1/60 s steps without vsync and the game clock behind
  `love.timer.getTime/getDelta/getFPS` — the harness sees exactly 60 fps, in less wall time (story_flow 242 → 63 s).
  Everything except online, `update_boot`, `solo:` and `tools/tests/realtime.txt` (e.g. `sounds`, real audio).
- **Progress**: one line per finished test, plus a status file (`$TMPDIR/fm_tests_status.json`) drawn by `run.sh watch`
  (bar, n/N, %, ETA, each slot's test with elapsed vs expected and its last output line, failures). When not run from a
  terminal (Claude), it opens that view in a terminal window by itself; `FM_WATCH=0` = no window.
- Arena copies `zz_tmp_*` of other tests come and go meanwhile: a harness that walks every level must skip them.
- Found with the clean per-slot save folders (2026-12-07): `online_menus records` had passed only thanks to a record
  left in the real `server` save folder on 2026-11-03; the race had not finished since (a bot spawned inside the wall:
  `PlayerAdventure:unstickSides`, docs/gameplay/player.md). Fixed; the check now also requires the race to end. The
  daily level skips `zz_tmp_*` copies (they changed the pick between two requests while other tests ran).
The list of harnesses is `tools/tests/README.md` (not repeated here).
While working through a long list of fixes, run the targeted harnesses per change and the full battery once per large
group, right before releasing it (the user's preference, 2026-10-20). `tools/` is not shipped (.love / updates).

## Writing a new harness: low-level notes

- Headless sim (no window): a scratch LÖVE app with `t.window=false`,
  `package.path` pointing at the repo, `love.filesystem.read` patched to read
  from the repo and a stub `love.graphics.newImage` (like server headless).

- Screenshots: scratch LÖVE app with symlinks to `assets src libs settings.lua
  input.lua`, `love.filesystem.setSymlinksEnabled(true)`, drive the real state
  with a `Protocol.newInputStub()` as `Input`, `love.graphics.captureScreenshot`
  (files land in `~/.local/share/love/<identity>/` — delete afterwards).

- Online: `love server --headless` + bot clients using `libs/sock.lua` + bitser
  (hello → create_room → set_mode{mode,level} → join_room → set_ready →
  start_game → send `in` {s, b}). Kill the server afterwards (`ss -lunp | grep 22122`).

- Bots: send `in` only when there are new inputs, or the server kicks them
  for flooding.

## Test levels and arenas

- Test levels: boss test arenas are NOT game levels any more (not in the editor
  or the server): `tools/levelgen/arenas/jefe_espejo.json` (mirror boss, mortars),
  `MiniBossArena.json` (Nave Malvada; the user's layout), `jefe_cangrejo.json`
  (Mega Crabby) — small, the boss is in view at once; pass them to `run.sh` as
  `LEVEL=tools/levelgen/arenas/x.json`. Real boss levels: ruta_del_espejo,
  fortaleza_malvada, guarida_cangrejo_rey (default of the boss harnesses; sp_boss
  teleports the player into the arena).
  `assets/levels/lluvia_pinchos.json` (race, auto-scroll + spike rain),
  `assets/levels/rebote_real.json` (King of the Hill: all 4 trampolines +
  both Trampoline Crabbies), `assets/levels/cumbre_cangrejo.json` (KOTH:
  wall-walking Crabbies), `assets/levels/marea_alta.json` (KOTH: floods).
  For online tests of a KOTH level add a `pointarea` to a temp copy.

## Play recorder (how the user really plays a level)

- **Play recorder** (dev): `FM_RECORD=1 love .` → single-player runs are logged to
  `<save>/recordings/<level name>_<date>.csv` (every 0.1 s: cell, px, hp, lives, in
  water, air used; events: daño/muerte with a guessed cause ahogado/pincho/pez/enemigo,
  reaparece, checkpoint, meta). `src/core/PlayRecorder.lua`, hooked in AdventureState. To
  analyse how the user plays a level (editor → F5 also records).
