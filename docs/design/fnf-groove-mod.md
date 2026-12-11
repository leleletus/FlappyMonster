# FNF mod: the Groove Crab duel in Friday Night Funkin' V-Slice (2026-12-11)

The user's idea: a real mod for FNF V-Slice (`~/Descargas/funkin-vslice/`, 0.8.x, Polymod, no recompiling) that brings the
Groove Crab's rhythm duel (`src/ui/RhythmDuel.lua`, [groovecrab](../bosses/groovecrab.md)) to FNF with the game's own look,
so it looks and feels the same in both games.

## Decisions (the user)

- **Nothing in the game changes.** The remix, the voices and the per-side chart exist only in the mod. `groove_intro/loop.ogg`
  and `assets/charts/groove.json` stay as they are.
- **Music: a LIGHT remix** of the installed theme (`tools/music/groove_mejora.py`, variant B "la_pista"): its bass and drums
  are swapped for the Mega Drive version (`~/FlappyMonster_pruebas/groove_md/groove_md.py`, `ONLY=bass,drums,noise`). The
  bass stays in the instrumental, exactly as it is, together with everything else.
- **Voices:** derived FROM THE BASS and split in two. The crab and the monster each get a different instrument and each
  "sings" their own part: clear call and response (Sonic style), plus duet sections where both sing. In FNF, missing a note
  mutes your voice stem, so the split has to be audible.
- **Chart:** the existing chart (`full` / `normal` / `easy` → FNF hard / normal / easy) re-charted per section: opponent
  notes when the crab sings, player notes when the monster sings, both in duets.
- **Week type: pixel** (like week 6), with the game's sprites scaled up. Note: the base game's pixel week is drawn WITHOUT
  antialiasing (nearest-neighbour ×6); the mod does the same.
- **Characters:** the in-game duel sprites and animations ported 1:1. Squash and stretch is baked into the exported frames
  (Sparrow atlases), not recreated in a script.
- **No girlfriend** in the speaker spot.
- **Icons:** new pixel icons for the crab and the monster (normal + losing).
- **Stage:** the Groove fight stage ported 1:1 (layers + atlases, beat sync in a stage script).
- **Camera / events:** V-Slice's own events (FocusCamera, ZoomCamera, SetCameraBop, PlayAnimation); scripts from the local
  Sonic.exe port only where needed, credited.
- **Location:** generators in `tools/fnf/`, output to `~/Descargas/funkin-vslice/mods/flappymonster/`.

## Song form (variant B, 92 bars at 150 BPM) and the proposed split

| Bars | Section | Who sings |
|---|---|---|
| 1-8 | I intro | crab 1-4, monster 5-8 |
| 9-24 | A riff | 2-bar trades, crab first; bar 24 (fill) duet |
| 25-40 | B high bass | 4-bar trades, crab first; bar 40 duet |
| 41-48 | K solo (stops) | 1-bar trades: crab odd, monster even |
| 49-56 | S build | crab 49-50, monster 51-52, duet 53-56 |
| 57-72 | C climax | duet |
| 73-88 | D "la pista" | crab 73-80, monster 81-88; 87-88 duet |
| 89-92 | O out | duet, then a final hit (the FNF song ends instead of looping) |

Voices: the crab one octave above the bass, the monster two octaves above, so a duet is an octave. Only the notes that are
in the chart are sung (ghost notes stay in the bass).

## Build order

1. Music: Inst + `Voices-groovecrab` + `Voices-monster` (previews to `~/FlappyMonster_pruebas/fnf_groove/`).
2. Chart + metadata + events (camera follows who sings).
3. Characters (atlases with baked squash and stretch, offsets).
4. Stage.
5. Icons, week, freeplay, polish.

## Step 1 status: music (previews, not listened to)

`tools/fnf/groove_fnf_music.py` (its header lists the options). Inst = the chip + GM layers of `groove_mejora.build('B')`
without its bass and kit (and congas: the MD drums play them on the timpani) + the MD bass / drums / noise of
`groove_md.arrange()`, the MD bass matched to the RMS of the slap it replaces, + a final hit at bar 93; no loop fold (the
song ends). Voices = the 845 notes of the `full` chart with the bass's pitch: crab 565 notes (Spring Yard Zone voice 0,
+1 octave), monster 543 (Green Hill Zone voice 2, +2 octaves), -2 dB from the bass. Mastering: one gain and ONE limiter
envelope computed over every combination FNF can play (inst alone, + each voice, + both) and applied to the three stems:
-10.1 LUFS, every file below 0.94 after OGG. `AUDITION=1` renders the A voice with 10 Sonic 1 instruments to choose from.

**Voices are General MIDI instruments** (GeneralUser GS, the soundfont of the song's GM layers): crab = alto sax (65), monster =
square lead (80), from different families; at **-6 dB from the instrumental** (RMS while sounding; measured -5.7 / -5.3).
Mega Drive voices were not a request and sounded off (the user); they stay behind `VOICES=fm`. In **D "la pista"** — the new section, with long notes in the instrumental — the voices sing
its HOOK with its long notes instead of the 16th-note disco bass (`voice_notes()`; the game's chart already follows the hook
there, so the arrows stay). Only there: the user does not want every section to end on a long note.

## Step 2 status: chart (built, not played)

`tools/fnf/groove_fnf_chart.py` writes `groove-chart.json` + `groove-metadata.json`. Each difficulty is the game's chart
(easy / normal / full → easy / normal / hard) with its arrows; each bar goes to the crab (lanes 4-7), the monster (0-3) or
both (duet), from the same `PARTS` table that splits the voices. Holds only in D (hook notes of 2+ sixteenths). Hard 1108
notes (crab 565, monster 543), normal 867, easy 368; 96 holds (51 on easy). Events: FocusCamera on whoever sings (duets keep
the camera until the stage gives a centre point, `DUO_CAM`), SetCameraBop growing with the song. Speeds 1.6 / 1.9 / 2.3.
Character ids `fm-groovecrab` and `fm-monster` (FNF already has a `monster`); the voice files are `Voices-<id>.ogg`.
`INSTALL=1` also writes the mod skeleton (`_polymod_meta.json`, a week); `TEST=1` uses bf-pixel vs senpai on the school
stage, so the chart can be played before our characters exist (installed that way on 2026-12-11).

## Step 3 status: characters and icons (built, not seen in FNF)

`tools/fnf/export/` is a LÖVE program (symlinks to the game, like the capture harnesses) that draws every frame with the
GAME'S OWN CODE at 6 screen px per art pixel: the crab through `GC:pose()` + `GC:drawBody()` (song clock and sung note
faked), facing right toward the player (its left / right poses keep pointing to their side of the screen); the monster
from its `duel_*` frames with RhythmDuel's squash and stretch. Squash is baked into the frames. Animations: `danceLeft` /
`danceRight` (one beat each, alternating like Spooky Kids), `sing<DIR>` (crab 8 frames = SING_HOLD 0.32 s; monster 9 =
0.34 s), monster `sing<DIR>miss` (0.45 s), `firstDeath` / `deathLoop` / `deathConfirm` (the game's `dead` frame + DeadEyes).
`tools/fnf/groove_fnf_chars.py` runs it, trims each frame (frameX/frameY keep one logical size so the feet never move),
dedupes, packs Sparrow atlases (`images/characters/fm-*.png/.xml`) and writes the V-Slice character JSON (`isPixel`,
`scale` 1 because the frames are already ×6, `singTime` 3.2 / 3.4 steps). Icons `images/icons/icon-fm-*.png` (64×32, pixel):
the crab dancing / knocked out at 1×, the monster dancing / missing at 2×, with a 1 px outline (light for the monster,
which is almost black). The crab is wider than 32 px: its claws are cut by the icon's edge. FNF parses both characters
(checked in its log). `groove_fnf_chart.py TEST=1` now uses our characters on the base `school` stage until ours exists.

## Step 4 status: the stage (built; parses in FNF, not played)

`tools/fnf/groove_fnf_stage.py`. The arena of `isla_del_groove` (boss zone + 6 tiles each side, 2304×1152 from world
(2688, -192)) at the game's screen scale. STATIC layers drawn by the game (`tools/fnf/export MODE=stage`, the real level and
boss in its fight): `sky` (Sky.render, night coast), `backplane`, `tiles` (+ back foliage), `floor` (dance floor, unlit),
`front` (front foliage, over the characters); plus `ref_0..3.png`, the whole scene as the game draws it on 4 beats, to compare.
MOVING parts: the stage script `scripts/stages/groove-stage.hxc`, generated from `tools/fnf/groove-stage.hxc.in` with the
constants of the export, repeats the formulas of `groovecrab_stage.lua` on the song clock (`Conductor.songPosition`):
equalizer (26 bars), 4 lasers, 14 motes, chain + disco ball, fireworks from the game's chart (easy left, normal right; 951,
`data/groove/fireworks.json`), the two crowd rows (crab species with their claws raising glowsticks, Gummies; no
cheer / boo mood), speakers with kick frame, rings and floating notes, and the two spotlight cones aimed at the crab. It
uses the game's sprite files copied as they are; what the game draws with primitives became images (a white pixel,
`ring-Sheet` with one frame per radius, `flash`, `cone0/1`). Lua's floored `%` is reproduced (`pmod`). Characters: crab
x 845, monster x 1490, feet on the arena floor (y 960; their frames carry the feet 10 / 6 px above the bottom). Camera zoom
0.72; duets focus between them (`DUO_CAM`). Not ported: the attack effects of the fight (floor columns, decks, notes and
golden note, waves), the intro rise of the stage, the crowd's cheer / boo.

## Polish round 1 (2026-12-11, after the user's first play)

The user's report: script errors (`Reflect` does not exist in V-Slice scripts; `camZoom` and `camera` clash with `Stage`'s
own fields), everything out of size and place, the camera wrong, boss walls missing, the spotlight cones solid white
(the script stopped before tinting them), no night, no effects. Fixed:
- **Night:** the game's `Darkness` light map for this arena is one colour (0.46, 0.52, 0.78), so the static layers are
  multiplied in the generator and every moving sprite and both characters are tinted with it in the script (exactly
  what the game's multiply does).
- **Walls:** the `bosswall` entities (closed 8 s into the fight) are drawn into the tiles layer. This level has no rock
  ceiling, only the spike row, which was already there.
- **Camera:** the stage script drives it (no FocusCamera events): crab, monster or, in duets, the middle with a wider
  zoom (the Sonic.exe port's "middle camera"), nudged toward the arrow being sung; zooms 1.12 / 1.35 / 0.92
  (`CAM` in `groove_fnf_stage.py`). Who sings each bar: `data/groove/parts.json`, written by the chart tool.
- **Fight events that do no harm in FNF:** the dance-floor attack (its 24 bars sampled from `GC:floorNow`: warning,
  ghost, arrow, light columns), the phase-2 platforms with the DJ decks rising and spinning (bars 57-64 and 73-80, left
  deck on the 2nd bar, right on the 4th, LED countdown), the crowd's mood with its sounds (on the crab's side, as in the
  game: your misses get a CHEER, every 50-note streak a BOO).
- **Note style `flappymonster`:** the duel's strums / pressed / notes / splash textures (×4), new hold pieces in each
  arrow's colours (FNF pixel layout), splash at the game's speed; countdown and ratings fall back to `pixel`
  (`tools/fnf/groove_fnf_notes.py`).
- **Game fixes asked for by the user** (in the game too, 0.5.257): the crab's glasses glint no longer jumps while
  singing; the disco ball hangs below the fight ceiling (`GC.BALL_DY`). Plus a crash found on the way (golden note).
Still not ported: the crab's attacks with projectiles (notes, golden note, waves), the bass drop, the stage's intro rise.

## Dependencies outside the repo

The Mega Drive renderer (`~/FlappyMonster_pruebas/mirror_chase_md/`) and the Sonic 1 FM instrument dumps
(`~/Escritorio/Sonic/out/furnace/Sonic 1/`) are not in the repo and must not be committed. `tools/fnf/` imports them from
those paths.

## Not verifiable without a person

How it sounds (music is checked by numbers only), how it feels to play, how the sprites and stage look in FNF.

## History

- 2026-12-11: proposal accepted; the user's answers are in Decisions above.
- 2026-12-11: first voices = FM (Spring Yard 0 / Green Hill 2). The user then asked for real voices: chromatic scales cut
  from clips they recorded (`tools/fnf/groove_fnf_scales.py`, kept behind `VOICES=clip`). Their rules for a good FNF
  chromatic, from experience: several clips, all levelled to one base pitch first, no silence before the sound (or notes
  land late), long held vowels for long notes, vocals loud. Community practice found: syllables cycle across the keys,
  pitch flattened per key with formants kept. Even with all that, the vowels sounded **out of tune and out of place**, and
  "every section ending on a long note" was a misreading (legato holds everywhere; the user meant only D). **Rejected:**
  back to FM instruments, new ones.
