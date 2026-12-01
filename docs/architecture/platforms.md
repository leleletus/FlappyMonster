# Screens, scaling and platforms (PC / Switch / Android)

The game runs on PC (Linux / Windows), Nintendo Switch (homebrew, LÖVE port) and Android. One code base; what differs
is the screen shape, the input device and how updates reach the device.

**Files:** `src/ui/View.lua` (logical resolution, gameplay lock), `libs/lovesize.lua` (scale + letterbox),
`src/ui/Clip.lua` (clipping that respects the scale), `src/ui/TouchControls.lua` (on-screen controls),
`input.lua` (keyboard / gamepad / touch → actions), `Makefile` + `resources/` (builds: `make lovefile`, `win64`,
`switch`, `switch2` (Switch 2 homebrew with kaiHEN: `resources/switch2/`, see its `dependencies.txt`), `android`). **Harnesses:** `touch_layout`, `sp_boss MOBILE=1`, `story_flow` (three screen widths).

Actions (`input.lua`): `move_left`, `move_right`, `jump`, `crouch`, `light` (levels); `nav_up/down/left/right`,
`confirm`, `back`, `pause`, `resume` (menus); `flap` (Flappy mode). The game uses the Nintendo layout natively (on an Xbox pad A / B are swapped: a known open item).

## Details

- The game draws in a LOGICAL resolution: height 720, width `WINDOW_W` = 720 ×
  aspect (clamped 4:3..21:9) — 1280 on PC/Switch, e.g. 1600 on a 20:9 phone,
  960 on a 4:3 tablet. That is for MENUS only: inside a level (`AdventureState`,
  `OnlineAdventureState` enter/exit → `src/ui/View.lua` `lockGameplay/unlock`) the view
  is FIXED at 1280x720, scaled with letterbox bands, so every device sees exactly the
  same area (boss arenas!). `View.apply()` in `love.load`/`love.resize`. `main.lua` sets it in `love.load` AND `love.resize` (the
  PC window is resizable; Android rotates). **Never compute layout from
  `WINDOW_W/H` at file load time** (a `local X = WINDOW_W - ...` at the top of a
  module keeps 1280 forever): compute it when drawing (see
  `OnlineRoomState:_layout`, `ModeSelectMenu` `fit()`/`panelX()`).

- `lovesize` scales/letterboxes and sets a SCREEN-pixel scissor. So:
  (1) when rendering into a canvas, `love.graphics.origin()` AND
  `setScissor()` first, restore after (scene canvas in Adventure/Online states,
  level thumbnails in ModeSelectMenu); (2) to clip UI use `src/ui/Clip.lua`
  (`Clip.push(x,y,w,h)` / `Clip.pop()`: transformed + intersected scissor).
  Don't use stencils (Switch/Android backbuffers may lack a stencil buffer).

- Mouse/touch → logical coords in `main.lua` with the same scale as lovesize.

- **The player's own layout (0.5.207, [design](../design/touch-editor.md)):** Settings → CONTROLS → EDIT TOUCH CONTROLS
  (`src/states/menu/TouchEditorState.lua`): drag each button (d-pad, jump, run, extra), a SIZE per button (60–160 %),
  one OPACITY (20–100 %), RESET, DONE. Saved as `Settings.touchLayout` (`{ pad/jump/run/extra = {fx, fy, size}, alpha,
  moved }`, fractions of the screen) in `options.cfg`. `TouchControls.layout(sw, sh[, custom])` applies it; with
  `moved`, each button answers in a circle around it (`ZONE_K` 1.35, the d-pad `PAD_ZONE_K` 1.5, nearest wins; the
  d-pad still slides) instead of the half-screen zones; `clampLayout` keeps every button inside, below the HUD strip
  (`TOP_FRAC`) and without overlaps (the dragged one first). The editor's panel sits in that top strip, where no button
  can go.
- **Touch controls in levels** (`src/ui/TouchControls.lua`, shared by Adventure/OnlineAdventure):
  drawn in SCREEN pixels after lovesize (`game.lua` calls `top:drawScreen()`), so on wide phones
  they sit in the black letterbox bands. D-pad (left: ←/→/↓, diagonals ↓+dir for the crouch
  jump; ↓ in the air = ground pound) + big jump button (right). Touch zones = the whole lower
  left/right halves (finger direction from the pad centre, slide allowed); above 30 % of the
  height nothing counts (HUD/pause). Sprites `assets/images/ui/touch/dpad-Sheet.png` (7 frames
  40x40) and `jump-Sheet.png` (2 frames 32x32) from `tools/art/ui/make_sprites.py`, integer scale,
  D-pad ≈ 30 % / jump ≈ 22 % of the screen height (the user found 40 % too big), 0.38 alpha over
  the game (0.7 in bands). Harness `touch_layout` (8 phone/tablet sizes) and `sp_boss MOBILE=1`.
- The EXTRA button above the jump button: the flashlight in dark levels, the SPECIAL ATTACK in Flappy levels
  (`TC.update(active, 'light' | 'special')`, 0.5.169). Flappy levels also have the power-up BAG in the top HUD band
  (`FlappyHud.bagRect`: opens the quick wheel — [powerups](../gameplay/powerups.md)).

- Testing other screens: run the REAL main.lua from a scratch app with a
  custom window size and `love.system.getOS = function() return 'Android' end`
  (Input.isMobile), plus a local server/bot for the online menus.

- Vibration (0.5.188): `src/core/Rumble.lua` — `Rumble.play(strength, seconds)` drives every gamepad that supports
  it (`Joystick:setVibration`, both motors) and, on Android / iOS without one, `love.system.vibrate` for the strong
  hits only (the manifest already has VIBRATE). Off with Settings → VIBRATION. Never verified on a Switch or a phone.
- Input devices (0.5.10, review): `Input.lastDevice` (keyboard / mouse / gamepad / touch; a stick move > 0.6 counts as
  gamepad; the Switch starts on gamepad; Android's Back arrives as escape and no longer switches to keyboard, which
  hid the touch controls). `Input.usingPad()` decides the labels: `Input.label(action)` and `Input.hints()` (the keys
  of every menu hint: `{ok} {back} {arrows} {lr} {ud} {up} {down} {diff} {del} {alt}` (`{alt}` = the light button as a
  menu's secondary action: the Collection on the story map), keyboard words from the `keys.*`
  language keys, pad = Nintendo layout `[A]` confirm / `[B]` back / `[Y]` light) — before, labels went by platform
  only, so a PC pad showed `[Enter]` and the Switch / Android showed PC keys written into the texts. Hints are hidden
  while using touch. Pads: `love.joystickremoved` releases the pad and the next connected one is used (a re-plugged
  or swapped pad used to stay dead). Menu arrows REPEAT when held (`nav_*`: after 0.38 s, every 0.09 s; in
  `Input.pressed`). With a pad: X / Y deletes a letter in text fields and confirming an empty name reopens the
  system keyboard; X / Y (twice) deletes a story slot. Touch: the update screen skips on a tap, the hub's
  "connecting" window cancels on a tap, the room list selects on a tap / joins on a second tap / scrolls by dragging.
  Harnesses `free_play` (`ayudas`), `online_menus` (`lista_dedo`, `sala_volver`, `crear_mando`).
- 0.5.13, the user (Android): the touch buttons flickered and the hints asked for pad buttons. Cause: Android exposes
  the ACCELEROMETER as a joystick; since 0.5.10 any joystick axis switched `lastDevice` to gamepad. Now only real pads
  count (`Input.isPad` = connected and `isGamepad()`; the pad used is `Input.firstPad()`), and `conf.lua` sets
  `t.accelerometerjoystick = false` (reaches devices with a new install). Key hints are not drawn at all while using
  touch (`MenuList.footer`; results say "Toca para continuar"). Harness `free_play` (`acelerometro`).
