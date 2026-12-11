# tools/ — development tools (never shipped to players)

Run everything from the repo root. Documentation: `docs/README.md`. Python tools use PIL (art), numpy / soundfile
(sounds) and the venv `~/.venvs/fm-music` (music).

| Folder | What | Read first |
|---|---|---|
| `tests/` | every test harness + `run.sh` | `tools/tests/README.md`, `docs/testing/harnesses.md` |
| `art/` | image generators (their PNGs are committed) | `docs/art/generators.md` (**hand-edited list**) |
| `sounds/` | sound-effect generators → `assets/sounds/` | `docs/audio/sound.md` |
| `music/` | Famicom engine + track generators → `assets/music/` | `docs/audio/music-catalog.md`, `docs/audio/music-guide.md` |
| `levelgen/` | level builders, retheme, test arenas | `docs/levels/generator-and-solver.md` (**read the DANGER note**) |
| `anim/` | generators of animation sets (`assets/anim/`, one per image folder): sheets as named animations, loose images, the Crabby family, `split_states.py` (one animation per state) and `port_names.py` (the data steps of the move to by-name animations) | `docs/art/animation.md` |
| `video/` | OST presentation videos | `docs/tools/ost-videos.md` |
| `fnf/` | the Friday Night Funkin' V-Slice mod of the Groove duel (music, chart, sprites, stage) → `~/Descargas/funkin-vslice/mods/flappymonster/`; never `assets/` | `docs/design/fnf-groove-mod.md` |
| `legal/` | `make_licenses.py` → `assets/legal/THIRD_PARTY_LICENSES.txt` (the full third-party license texts; `OFL-1.1.txt` = the font's) | `docs/story/credits.md` |
| `story/` | `test_saves.py`: story save slots already advanced to a level (to test something late in the story) | `docs/story/cinematics.md` |
| `deploy_server.sh` | update the game server after a push (`--status` = look only) | `docs/architecture/updates-and-release.md` |

## Two machines: Linux and Mac

Every path is relative to the home folder (`~`, the same user on both), so the tools run unchanged on either:
previews in `~/FlappyMonster_pruebas/`, originals in `~/FlappyMonster_originals/` (env `FM_PRUEBAS` / `FM_PREVIEWS`
override where a tool reads them), fonts by NAME (`ImageFont.truetype('DejaVuSans.ttf')`: PIL finds them in the system
fonts on both), the GM soundfont from wherever `pretty_midi` is installed (`FM_SF_GM` overrides). Setup:

| | Linux | Mac |
|---|---|---|
| art generators | `/usr/bin/python3` (PIL, numpy) | `~/.venvs/fm-music/bin/python` (the system `python3` has no packages) |
| music / sounds | `~/.venvs/fm-music` | `~/.venvs/fm` (pillow numpy scipy mido soundfile pretty_midi), linked as `~/.venvs/fm-music` |
| images | ImageMagick | `brew install imagemagick` |
| soundfont | `~/.local/share/soundfonts/GeneralUser-GS.sf2` | the same file, copied to the same path |
| fonts | DejaVu (system) | `brew install --cask font-dejavu` |
| test battery | xvfb-run / gamescope | `love` directly (`run.sh` picks it); `edge_look` `estelar` fails on the Mac's GPU |
| deploy | `tools/deploy_server.sh` | not from the Mac (ssh) |

## Three traps

1. `python3 tools/levelgen/build.py --all` rewrites EVERY generated level. Without `--only <level>` or `--all` it refuses
   to run (since 2026-11-02).
2. `python3 tools/levelgen/retheme.py --all` runs over every THEMES level. Without level names or `--all` it refuses to
   write anything (since 2026-11-02; `--dry` and `--decor` without `--fix` only look). An unknown flag stops it without
   touching anything; `--bg` refuses to run without names or `--bg-all`.
3. Several art generators would overwrite sprites the user has since hand-edited. Check `docs/art/generators.md`.

## art/

`lib/originals.py` — where the originals of redesigned images live (outside the repo). Scripts add `tools/art/lib`
and their own folder to `sys.path`; scripts that import each other sit in the same folder.

| Script | Writes (under `assets/images/` unless noted) | Re-run? |
|---|---|---|
| `enemies/make_crab_redesign.py` | restyle of Crabbies, trampolines and ALL spikes from the originals | not re-run since the reorganisation |
| `enemies/make_gummy_redesign.py` | restyle of Gummies, helmet, wings | not re-run |
| `enemies/make_pufferfish.py` | `enemies/pufferfish/` (design A "Arena", the user's pick; B and C kept in the script) | safe to re-run |
| `enemies/make_bomb_fuses.py` | `enemies/bomb/*-rope-Sheet.png`, `*-fuse-Sheet.png` (the rope, unlit and burning, matched to each bomb of the user's body sheets) and the animations of the set `enemies/bomb` | yes (`--apply`); re-run when the body sheets change; rewrites that set's animations |
| `enemies/make_bomb_redesign.py` | `enemies/bomb/explosion-Sheet.png` only (the bodies are the user's) | yes (`--apply`) |
| `enemies/make_enemy_designs.py` | design PROPOSALS (previews) — and the pixel maps other scripts import | previews only |
| `enemies/make_variant_skins.py` | `enemies/gummy_magma/`, `gummy_cave/`, `gummy_fortress/`, `crabby_fortress/` | **NO: gummy_fortress is hand-edited** |
| `enemies/make_crab_species.py` | `enemies/crabby_river/`, `crabby_lava/`, `crabby_cave/` | **NO: lava legs are hand-edited** |
| `enemies/make_hopper_sprites.py --apply` | `enemies/hopper/<island>-Sheet.png` | yes (verified identical) |
| `enemies/make_penguin.py [--apply A or B] [--force]` | the Frozen Coast's Penguin: `enemies/penguin/penguin-Sheet.png` and its anim set `assets/anim/enemies/penguin.json`; without flags, designs A «Torpedo» and B «Zancos» as previews (+ a mockup on ice with the player) in `FlappyMonster_pruebas/pinguino/`. B applied 2026-10-29 (the user was away) | yes (never overwrites the sheet without `--force`; never touches an existing anim set) |
| `enemies/make_jungle_enemies.py [--apply --mole A --piranha B --plant B]` | the three 0.5.96 enemies: `enemies/mole/<island>-Sheet.png` (7 islands), `enemies/piranha/piranha-Sheet.png`, `enemies/carnivoreplant/plant-Sheet.png`, their anim sets `assets/anim/enemies/{mole,piranha,carnivoreplant}.json` and the sleeping "z" `bosses/common/sleep_z.png` (+ `sleep_z` in `bosses/common`); without flags, designs A and B of each as previews in `FlappyMonster_pruebas/enemigos_nuevos/`. The user chose mole A, piranha B, plant B (2026-10-29) | yes (never overwrites a sheet without `--force`; never touches an existing anim set) |
| `music/groove_chart.py` | the Groove Crab's rhythm duel chart, from the installed score: `assets/charts/groove.json` |
| `art/ui/make_rhythm.py` | the rhythm duel's strums and notes: `assets/images/ui/rhythm/` |
| `sounds/plant_bites.py` | the plants' bites (`plantBite`, `queenBite`): previews; `--apply` writes `assets/sounds/` |
| `bosses/make_carnivorous_queen.py` | the Carnivorous Queen: previews of the 4 looks; `--apply` writes look A to `assets/` |
| `enemies/make_scorpion.py` | the volcano scorpion and the Triple Strike Scorpion boss (tails and arms as live segments); design C chosen; `--apply` writes `assets/`, `--all` compares the 4 designs |
| `enemies/make_jungle_skins.py --apply` | the jungle island (`jungla`) variants: `enemies/gummy_jungle/`, `crabby_jungle/`, `jungla-…` of hopper, gust (+ row 7 of `gust/wind-Sheet.png`), box, scale, geyser, wind, seed, `items/food_jungla.png` (previews in `FlappyMonster_pruebas/jungla/variantes/`) | yes (never overwrites without `--force`) |
| `enemies/make_icecrabby_sprites.py`, `make_icecrabby_claws.py` | `enemies/crabby_ice/` | **NO: bodies hand-edited** |
| `enemies/make_gummy_variants.py` | `enemies/gummy_ice/` (`--apply-helado`), `bosses/megagummy/` (`--apply-mega`) | not re-run |
| `enemies/make_crown_broken.py` | `bosses/megagummy/crown_broken.png` (the King's broken crown after his defeat, from `crown.png`'s colours) | safe to re-run |
| `enemies/make_gloomy_sprites.py` | `enemies/gloomy/`, `bosses/megagloomy/` | **NO: Mega Gloomy sheets hand-edited** |
| `enemies/make_enemy_extras.py` | crushed Crabby frames, the guard's parachute, the icicle field | not re-run (never the Mega's claws) |
| `bosses/make_icecrab_sprites.py` | `bosses/megacrabby_ice/` | **NO: bodies hand-edited** |
| `bosses/make_snowboss_sprites.py`, `make_snowboss_cracks.py` | `bosses/snowboss/` | not re-run |
| `bosses/make_verity_body.py --apply` | `bosses/snowboss/verity/body-Sheet.png` from the user's palette | when the user edits Verity's palette |
| `world/make_terrain.py`, `make_world_art.py`, `make_snow_sprites.py`, `make_biome_art.py` | `world/tiles/`, mortar, checkpoints, lava, volcano and meadow art | terrain yes (verified); **make_world_art NO for checkpoints (hand-edited)** |
| `world/make_frozen_tiles.py [--apply] [--snow A\|B] [--ice A\|B] [--seam A\|B]` | the layered snow and ice (`world/tiles/snow*`, `ice*`, the snow seam `snow_spill`) and the frozen pack (`frost_brick`, `ice_rock`, `ice_brick`, `glacier_ice`, `snow_brick`, `frost_top`, `ice_pillar*`, `frost_window`, `frost_platform`, `ice_ledge`); sheet in `FlappyMonster_pruebas/tiles_helados/paquete/` | yes (nothing hand-edited yet) |
| `world/make_sky.py` | `world/sky/` | yes (verified) |
| `world/make_decorations.py` | `world/decorations/` | not re-run (never overwrites without `--force`) |
| `world/make_jungle_decor.py [--apply [--force]]` | `world/decorations/jungle/` (the `jungle_set`) + `fx/` jungle_leaf, firefly, pollen, mist, drip, and their animations in `assets/anim/world/decorations/jungle.json` / `fx.json`; the frog, toucan and monkey are drawn but never applied (`NOT_APPLIED`); previews in `FlappyMonster_pruebas/selva/decoraciones/` | yes (never overwrites without `--force`; animations only added) |
| `world/make_big_trees.py [--apply [--force]] [name …]` | big trees and extras per island in `world/decorations/<meadow\|tropical\|ice\|volcano\|cave\|fortress>/` (palms: `tropical/<name>/trunk\|coconuts\|fronds.png`) and their animations; previews in `FlappyMonster_pruebas/arboles/` | yes (never overwrites without `--force`; animations only added) |
| `world/make_jungle_sky.py [--apply]` | the JUNGLE sky (`world/sky/jungle_far/mid/near/top`, depth `temple_far/mid/top/wall`, 4 frames APPENDED to `gradients.png`) and tiles (`world/tiles/mud`, `jungle_grass`, `jungle_blades`, `temple_brick`, `temple_moss`, `jungle_platform`); previews in `FlappyMonster_pruebas/selva/fondo/` | yes (never overwrites; re-running `make_sky.py` drops the 4 gradient frames: run this again after it) |
| `world/make_ice_spikes.py`, `make_cryo_sprites.py`, `make_cryo_parts.py`, `make_cryo_chain.py` | `traps/spikes/spike_ice.png`, `traps/cryo/` | spikes and chain yes (verified) |
| `world/make_food_sprites.py` | `items/food_<island>.png` (never the user's apple) | yes (verified) |
| `items/make_cage.py [--apply] [--preview DIR]` | the caged flappy: `items/cage/cage-Sheet.png`, `flappies-Sheet.png` (8 variants), `lamp.png`; preview `FlappyMonster_pruebas/jaulas/vista_previa.png` (plain Python) | yes |
| `ui/make_sprites.py`, `make_story_icons.py` | `ui/touch/`, `ui/ping/`, `ui/icons/` | yes (verified) |
| `ui/make_menu_ui.py` | `ui/menus/title_logo.png` + `.json` (from `logo.png`, never written), `ui/menus/button.png` + `.json`, `ui/menus/panel.png`, `ui/menus/box.png`, `ui/menus/cursor.png`, `ui/menus/cartridge.png` + `.json`, `ui/menus/cart_labels.png` | yes |
| `fx/make_lights.py` | `fx/light_disc.png`, `fx/light_rings.png`, `fx/light_halo.png` (the lights of the darkness canvas, `src/fx/Darkness.lua`) | yes |
| `fx/make_fades.py` | `fx/fade_edge.png` (the stepped fade mask of the credits' live stages, `src/story/LiveStage.lua`) | yes |
| `ui/make_mtvemo_logo.py [--apply]` | without flags: the logo proposals A-D as GIFs in `FlappyMonster_pruebas/logo_mtvemo/`; `--apply`: `assets/startup/logo_anim.png` + `.json`, `sky.png`, `stars.png` (design D, the boot intro) | yes |
| `enemies/make_claudio_extras.py [parpadeo] [baile]` | `enemies/claudio/claudio_blink.png`, `claudio_dance-Sheet.png` (from the user's `claudio_idle.png`; only the eyes / the arms change) | yes |
| `ui/make_player_redesign.py`, `make_flappy_redesign.py` | `player/`, the Mirror's pieces, `flappy/` | not re-run |
| `story/make_overworld.py` | `assets/story/overworld.json` + `story/` map sprites | deterministic; not re-run (it also writes the map's `cannons`; re-running it rewrites `overworld.json` identically except for what you changed) |
| `story/make_cannon.py` | `story/cannon/` (the world map's circus cannon: barrel at 0-90°, the corked one, carriage, smoke, flash, spark) + `FlappyMonster_pruebas/canones/hoja.png` | yes |
| `story/make_mirror_shards.py --apply`, `make_story_fx.py` | `story/mirror/`, `story/fx/` | yes (verified) |

"Verified" = executed on 2026-10-07 after the reorganisation and the output was pixel-identical to the committed
files. "Not re-run" = paths were updated mechanically and the script compiles, but it was not executed: review the
diff of whatever it writes.

## sounds/

One script per family, each writes WAVs into `assets/sounds/<group>/`: `ambience.py`, `bomb.py`, `cryo.py`,
`gloomy.py`, `groove.py` (the Groove Crab's crowd: cheer, boo), `hopper.py`, `ice.py`, `items.py`, `jungle_enemies.py` (mole, piranha and carnivorous plant: dig, pop, bite, piranha bite, plant rustle / snap / crunch), `penguin.py` (the Penguin's squawk and belly slide), `jungle.py` (the jungle ambience + the brazier fire; without `--apply` it writes previews and a 40 s level mix to `FlappyMonster_pruebas/selva/sonidos/`), `water.py` (drowning music, alarm, gasp, glug, extra life), `startup.py` (the logo melody), `mechanics.py`, `megacrabby.py`, `megagummy.py`, `mirror.py`,
`snowboss.py`, `story.py`, `map_cannon.py` (the world map's cannon: load, fuse, boom, whoosh, land), `ui.py` (entering a level, the start countdown), `hurry.py` (the hurry-up alarm; `VARIANTES=1` = the three candidates), `jingles.py` (the remastered fanfare, finish and sad trombone). After generating: register the sound and its gain in `src/audio/Sound.lua`, then
`tools/tests/run.sh sounds NAMES=…`.

## music/

See the generator table in `docs/audio/music-catalog.md`. `famicom.py` (engine), `tentacle_nes.py` and
`gloomy_nes.py` are imported by the others. After ANY track change: `python tools/music/levels.py`. Audit / A/B previews of a `worlds_nes.py` track: `revisar.py`, `previas_ab.py`.

## levelgen/

`lib.py`, `levels_*.py` (builders), `build.py --only <level>`, `add_hoppers.py <levels>` (run once per level), `retheme.py <levels>` (`retheme.py --bg <levels> [--out <dir>]`:
the background-plane structures per island, `retheme_bg.py`; generated content listed in `bg_gen/<level>.json`), `add_apples.py <levels>`,
`make_sets.py` (film sets), `make_credits_sets.py` (the live stages of the credits: `assets/story/sets/credits_*.json`), `arenas/` (test arenas and their `make_*.py`; `make_nuevos_enemigos.py` = a mole of each island, a river with piranhas and carnivorous plants with a beetle to feed them; `make_decoraciones.py` = the showcase of every decoration, from `docs/reference/decorations-and-modes.md`).
