# Bonus matches and the bot

Each world has one optional **bonus**: a King-of-the-Hill arena played against an expert BOT. It opens when the
world's boss is beaten and does not count for progress. The same match runs in Free Play for any level with point
zones and no finish.

**Files:** `src/story/BonusMatch.lua` (the match inside `AdventureState`), `src/ai/Bot.lua` (decisions),
`src/ai/BotNav.lua` (navigation graph built with the REAL player physics; `assets/nav/<level>.json`),
`src/world/systems/PointAreas.lua` (zones), `src/story/Score.lua` (`bonus`), `src/story/Run.lua` (`bonusResult`).

**The bot in one paragraph:** a real `PlayerAdventure` driven by input bits at a fixed 1/60 step. Scoring comes
first: it goes to the active zone and holds it; it attacks (jumps on you and ground-pounds, launching you far) only
if you are in its zone or scoring within its chase radius; it presses ON/OFF Activators when that gives it floor or
takes yours; it never ground-pounds breakable floor; it waits out floods. It is immortal. Hostility scales with the
difficulty (`botRest`, `botChase`, `botCount`: two bots on Xtra Extreme).

**Reused by the menus' background race** ([menus](../architecture/menus.md)) with three options that the bonus does
not use: `opts.goal(bot, level)` → goal nodes, kind, approach x (an own goal instead of the point zones: the finish;
no attacks, no Activators; near the goal it walks to the approach x until it touches the finish); `opts.mortal` (it
can be hurt and die like the player); `opts.dodge` (CAUTION: with an enemy within `GUARD_R` tiles it simulates what
it is about to do on a ghost copy of the player with the real physics — `Bot:_safe` — and, if it would get hurt,
plays the first safe of: jump forward, double jump, hop, wait, jump in place, back off).

**Data rule for every level with point zones** (checked by `bot_nav`): enemies respawn and give 40 % of their
points; no extra-life items; the level's music is its island's `_bonus` track.

**After changing an arena:** `tools/tests/run.sh bot_nav BUILD=1` rebuilds the nav files (they also rebuild on the
device when stale). **Harnesses:** `bot_nav`, `story_flow bonus`. Zones on a moving body (the Scale pan of the jungle
bonus): [below](#zones-that-ride-a-moving-body-0599).

## The match and the bot

- **Stage 8 ✔ — BONUS: King of the Hill vs the BOT.** One optional bonus per world (`Worlds.LIST[w].bonus`,
  `Worlds.bonus(w)`; NOT in `Worlds.nodes`: it doesn't count for progress or unlocks): pradera isla_flotante, costa
  cala_de_los_muelles, fortaleza ciudadela_alterna, nieve lago_de_cristal, cuevas cripta_del_silencio (dark), final
  cantera_real (rethemed volcano). Opens when the world's boss is beaten (`Run.bonusState(w)`); FIRST win = +1 life +1000 points
  (`Run.bonusResult`, save field `bonus[id] = {won, best, played}`). Map: a blue "B" node on a short branch from the
  castle (`overworld.json worlds[i].bonus`; in `StoryMapState` it is stop n+1 of its world: `mapNodes` / `stateOf`).
  MATCH = `src/story/BonusMatch.lua` inside AdventureState (`args.bonus = { onEnd }`): `BonusMatch.TIME` 60 s (story and
  Free Play; ONLINE King of the Hill = 100 s: koth `DEFAULT_TIME` and every arena's `matchTime`), HOSTILITY BY
  DIFFICULTY (`Difficulty` `botRest` × the rest between ground pounds, `botChase` tiles, `botCount`): easy 3.5 / 3,
  normal 2 / 5, hard and no difficulty 1 / 7 (the user's reference), extreme 0.7 / 10, Xtra the same with TWO bots
  (second one from the centre; the score to beat is the BEST bot's; `bonus.bots`), both score
  from the point zones, more points wins (tie = not won), HUD "TÚ n · clock · BOT n"; your adventure lives are NOT
  used (99, never written back); your ground pound near the bot shoves it too.
  THE BOT (`src/ai/Bot.lua`; user's brief: its job is to keep you from sitting in the zone, by ground pounds; IMMORTAL
  for simplicity — `pa.immortal`: hits, knockback and enemies still affect it, but no HP loss, death or drowning; a
  kill = a hop + blink): a real `PlayerAdventure` driven by input bits each frame. If you are in a zone and its cooldown
  is over it hunts you through the nav graph and, within `ATTACK_R`, jumps at you and GROUND-POUNDS on top: `Bot:push`
  launches you far (`PUSH_VX` 1150) with a short stun; then `attackCd` (`ATTACK_CD` 0.45 s × 0.7-1.5 / the difficulty's
  `enemyPace`). VERY HOSTILE (user): it also chases you when you are within `CHASE_R` 7 tiles even outside a zone, and
  attacks whenever you are in range, whatever it was doing.
  Otherwise it goes to the best zone that has FLOOR NOW (`Bot.pickZone`: more points first, all-thin-ice zones
  penalised, ON/OFF floors re-checked every second) and holds it. NAVIGATION (`src/ai/BotNav.lua`): a graph per level
  built with the REAL physics — nodes = standable cells, edges = walk to the next cell or a recorded MACRO (≈30 input
  sequences from each cell: jumps, double jumps at several timings, drops, walk-offs; trampolines included via their
  `interact`) → `assets/nav/<level>.json` (`run.sh bot_nav BUILD=1`, ~1 s per arena; signature of the tiles: stale →
  the game rebuilds it on entering). Levels with ON/OFF blocks are built in BOTH states and merged; at run time edges
  whose target has no floor now are skipped, an edge that fails twice is banned 15 s, and with no path it brute-forces
  toward the goal jumping. The bot runs at a FIXED 1/60 step inside (`Bot:step` accumulates the real dt): the macros
  were recorded per frame at 60 Hz, and with the game's variable dt they landed elsewhere — in the user's first test
  the bot never reached a zone while the harness (exact 1/60) passed; the harness now feeds an irregular dt and
  `story_flow` checks in the real game that the bot scores. The graph is only the MAP of possible moves: what the bot does is decided every frame
  (where you are, the level's state) plus some chance (rest between attacks × 0.8-1.6, it roams to a random cell of
  its zone every few seconds). FREE PLAY: a level with point zones and no finish starts as a match vs the bot too
  (`FreePlayState:_play`; arenas without a nav file build it on entering). Harness `bot_nav` (per arena: reaches a zone and stays; with a dummy player in the zone it
  must push it ≥ 3 times in 40 s) and `story_flow bonus`.

- **BOT 3.69.0 (user: "prioritize points; it melts down in water; it doesn't press the ON/OFF activator")** —
  PRIORITIES (`Bot:_goal`): scoring comes first. In a zone it never leaves to chase you: it attacks only if you are in
  ITS zone; outside a zone it goes to the best zone, or to throw you out of yours if you are scoring within its chase
  radius; an equal-value zone it already holds is not abandoned for the "best" one. It never ground-pounds over
  BREAKABLE floor (`breakableUnder`: it used to break its own zone floor and fall in — cantera_real, whose spike pit
  the user then turned into a pit with drop-through STAIRS; there the bot just holds the zone). ACTIVATORS
  (`_switchPlan`, `activators`, `flippedZones`): the bot evaluates the zones' floors with the switch blocks flipped
  and goes to press the activator (head bump from the node 2-3 rows below, or ground pound from on top; mode
  'press', `SWITCH_CD` 6 s) when that gives a better zone, or takes YOUR zone's floor away while leaving it one at
  least as good and it is not standing in yours (ciudadela_alterna's only mechanic). WATER: the nav graph is recorded
  with every flood at its MINIMUM level; `flooded()` = covered by a flood that is ABOVE its minimum → such nodes are
  not zone nodes nor path targets, and if the bot itself is in it → `_water`: swim to the nearest dry node and, with
  no progress for `WATER_TRY` 2.2 s (a pit you can't leave at high water), WAIT still (`kind = 'wait'`) until the
  surface drops `WATER_DROP` 24 px (or 15 s). Static water tiles are part of the graph as before.
  NAV v3 (`BotNav.VERSION`): the signature now includes every entity placement (moving a mortar/trampoline makes
  the file stale) and cells occupied by a solid object are not nodes (the bot pushed against a mortar for 5 s).
  KOTH DATA RULE, enforced by the harness (`bot_nav` `datos`): in every level with point zones stompable enemies
  respawn and give floor(40 %) of their type's points — Crabbies / Gloomies 15 → 6, Gummies 10 → 4 (several arenas
  had Gummies at 6 and Trampoline Crabbies at 5: fixed, also in `levels_batch2.py` `K` / `KG`).
  Harness `bot_nav`: floods now ADVANCE, plus `cebo` (a dummy standing OUTSIDE the zones: the bot stays in),
  `agua` (jump presses per second while in flood water), activator presses, breakable floor.

- 3.64.3 (bonus match): the lives counter is NOT drawn in a bonus (it showed "x99": internally the bonus gives the
  player 99 lives so dying is only a respawn and never a Game Over, and adventure lives are untouched); when the match
  ends the player is FROZEN — no control, invulnerable — until the screen leaves (`pa.forceFrozen`, honoured by
  `PlayerAdventure:update` like a boss intro; before, you could still move and even die under the result banner).
  Free Play bonus matches share the same code. Harness `story_flow bonus` checks the freeze.

## Results and rewards

- BONUS RESULTS: a bonus (KOTH vs bot) now ends in `story_results` — made generic: `args.rows` ({label, value fn, points, max}), `args.title`, `summary.rewards` (list) — instead of a notice on the map. `Score.bonus(stats)` (`BONUS_WEIGHTS`: duel 50 = your points / (2 × the bot's), items 15, enemies 15 = kills / 5, falls 20; LOSING caps the rating at 49 = D) → `Run.bonusResult` returns the summary: match points × difficulty (only when won), rewards = first win `Score.BONUS_WIN` (+1 life +1000) and the first win with each grade `BONUS_GRADE_REWARD` (S +1 life, A +500); save fields `bonus[id].rating/grade/wonGrade`. `AdventureState.stats.items / itemsTotal` = pickups taken / in the level.

- NO EXTRA LIFE in any level with point zones (the reward gives the lives): cripta_del_silencio's became an apple, the KOTH arenas in `levels_batch2.py` place apples, and `bot_nav` `datos` fails on an `extralife` in an arena.

- (1) BONUS RESULTS: the "enemies" row is gone (they always respawn in arenas) → "time in the zone" (`stats.zoneT`, `Score.BONUS_WEIGHTS.zone` 15 = seconds inside the active zone / half the match).

## Wind (0.5.72)

Things that blow tell where they will blow (`windArea()`: the Gust while inhaling / blowing, the Geyser while warning /
erupting). The bot (`src/ai/Bot.lua`, `windy` / `calmNodes`) does not pick zone cells inside a wind area while the
zone has others, steps out of it inside the zone when it catches it, and while following its route WAITS before a
step that enters the wind (not counted as stuck) — the user asked for the bot to be taught rather than removing the
Gusts from the arenas. Gusts in point-zone arenas follow the arena rule (respawn, 40 % of their points: 6). The
`bot_nav` harness now simulates the air too (`level.pushers`, like AdventureState).

### The avalanche over the zone (2026-10-29, `la_cima`)

The Frozen Mountains bonus **La Cima** (`la_cima`, "The Summit", generator `tools/levelgen/levels_montanas_bonus.py`;
48x18, music `montana_bonus`, background `snow`, day; NOT yet in `Worlds.lua`: the integrator adds it) puts its only
point zone (cols 22-27) on the summit right under an **avalanche chute** of the same width, hanging from a glacier
lip on the top frame: first warning at 8 s, then every 15 s (warn 1.6 s, 3 s of snow). Nobody can score while it
pours; the two cells on each side of the summit are the cover. Left: valley, two steps, the shoulder, a **cable car**
(2 cabins, ping-pong, valley col 4 → shoulder col 18, decks 60 px above the floor and the summit). Right: ice-rock
steps down to a valley with a slippery ice lake, two ice ledges (a star). Two **Snowballs** (shoulder, right step)
and an icy Gummy, all respawning at 40 % (8 / 4); two stars, an apple.

**How the bot plays it (generic: any `windArea()` that covers a WHOLE zone):**
- The avalanche says where it will pour (`Avalanche:windArea()`: the band down to its lowest column, while warning,
  pouring and draining), like the Gust and the Geyser.
- When EVERY cell of its zone is in a wind area (`calmNodes` 3rd value), `_goal` returns `shelter`: the nearest
  standable cells outside the zone and out of the wind within 6 tiles across / 3 up or down (`shelterNodes`); there it
  stands still (`approach`), and goes back when the area clears. Waiting there does not count toward `GIVE_UP`.
- It does not hunt you, nor jump at you, while you stand in a wind area and it does not (the snow throws you out
  anyway; before, it followed you into the chute).
- Before this the bot (immortal) simply stood in the chute and kept SCORING while it poured: its hits never recoil it
  (`Interactions` calls `onHurtPlayer` only when the hit takes HP).

**Harness** `bot_nav` (`la_cima` is in its default list, 13 arenas): `alud` — the time with the whole zone under the
snow does not count for "inside n %"; alone, the torrent may catch the bot at most once (it catches it 0 times;
hunting a dummy that stands in the zone, 1-4); `shelter` is not "stuck". Seeds 1-3 and starts in the left valley,
the right valley and the high ice ledge: arrives in 7-14 s, inside 70-76 %, 0 hits alone. The nav graph has 21 cabin
nodes (cable car poses) but in those runs the bot climbs on foot; riding the cable car is not verified.

## Zones that ride a moving body (0.5.99)

The jungle bonus **El Claro de la Balanza** (`claro_de_la_balanza`, generator `tools/levelgen/levels_jungle_bonus.py`)
puts its only point zone on the left pan of a big Scale: a `pointarea` with `ride` sticks to the moving body right
under it (`PointAreas.follow`, see [game modes](../gameplay/game-modes.md)). Whoever stands on that pan sinks it
(±2.5 tiles: `travel`); someone on the other pan lifts it.

**How the bot plays it (generic: any moving body, any `ride` zone):**
- **Nav graph** (`BotNav.buildPoses`): the top face of every MOVING body (`moves`: Scale pans, a Box) is also nodes
  (`body` = which body — `type@col,row#part`, stable between the build and the match —, `top` / `bx` = where the body
  was when they were recorded). An entity whose body moves along a known range says so with `navPoses()` /
  `navPose(p)` (the Scale: level, both ends and one pose per tile in between — every row the pan crosses gets nodes):
  the graph is recorded once per pose; pose 1 (rest) is the usual graph, the other poses only add the NEW body nodes
  (rows not seen yet) and their edges (simulated only from body nodes and cells within 9 tiles of a body). A level
  without moving bodies builds exactly the same graph as before (checked byte for byte on isla_flotante and
  ciudadela_alterna).
- **At run time** (`BotNav.track`, every `think` and `pickZone`): a body node is valid only while its body's top is
  in its row NOW (`BotNav.standable`, used everywhere `isStandable` was), and its x / y follow the body. Body-node rows
  use nodeAt's own rule (feet minus the player box offset) — with `floor(top / 64)` the pan at rest mapped to a
  different row than the bot standing on it and no edge onto the levelled pan was ever recorded. `nodeAt` gives the
  valid node of the next row when the rider lags a step behind a pan that just crossed a row (the bot used to leave
  the zone by the ledge to "re-enter" it).
- A `ride` zone recomputes its nodes every call (others: every second). Everything else is the normal bot: it
  plans to the pan wherever it is, holds it, and ground-pounds a rival standing on it.

**Arena tweak (0.5.99, needed to be playable at all):** the low ledges were 4 tiles from the pans — the levelled pan,
where the zone starts, was out of reach for the bot and only a pixel-perfect jump for a player. Now the low ledges
(row 13) end 1 tile from each pan and two inner high ledges (row 10, cols 11-14 / 34-37) reach the RAISED pan.
Arena data rule: plants 20 → 8 points and respawn 8 s, Gummies 10 → 4.

**Harness** `bot_nav` (the arena is in its default list): `montada` — while scoring the bot stands ON the pan
(100 %) and the zone moves with it (160 px); `contrapeso` — a dummy hops on and off the OTHER pan every 4 s (the zone
moves 320 px while the bot approaches or rides): it arrives in 3.6 s and is inside 94 % (6 seeds); `caza` pushes the
dummy off the pan 22 times.

## The new objects of 2026-12 (0.5.255)

The user: "the bot must know them". The graph is recorded with the REAL physics, so whatever changes movement must be
in the level while recording (`BotNav.buildOne`):
- **Gravity zones**: level data (`level.gravityZones`): already counted.
- **Conveyor belts**: their parts (static, with `surfaceVx`) are solid bodies while recording, and their top faces are
  `static` nodes (always standable; on the escalator, along its line). The bot settles on a node with the belts
  STOPPED (otherwise the belt carried it to another cell and the node was dropped) and records its moves with them
  running. Saved in the nav file as node field 9 = 1.
- **Pushers** (bubble columns, wind): `level.pushers` is filled while recording.
- **Objects** (Thunder Crate, helmet, timer button): the bot uses no objects (not the boxes either): not done.
Test: `run.sh bot_nav FRESH=1 -- nuevos.json` (`tools/tests/bot_nav/nuevos.json`: the zone is only reachable by
riding an escalator and jumping in a low-gravity zone; the graph is built in memory).

## History and decisions (dated notes)

Kept because they record WHY things are the way they are and what was tried and rejected. Where a note
conflicts with the sections above, the sections above describe the current behaviour.

- BOT, 3.64.0 (user: in cumbre_cangrejo "the bot had a stroke: the whole match jumping in one place"): (1) that
  arena had NO nav file and its only way up needs a 5-tile gap jump: new macros in `BotNav` v2 (`VERSION` 2 → every nav
  rebuilt): the 2nd jump exactly at the apex, and LONG jumps (2nd jump late) with a +400 cost `PENALTY` — last resort,
  they are tight (in isla_flotante one failed and dropped the bot off the graph). (2) Recorded moves now start from
  the EXACT cell centre (`pa.x = from.x` once within 5 px). (3) NEVER stuck: with no path for `Bot.GIVE_UP` 2.5 s
  (airborne time counts) it WANDERS to a random reachable cell for 4-7 s and tries again; chasing you keeps priority.
  (4) Harness `bot_nav` now runs ALL 11 levels with point zones (6 story bonuses + coliseo_pinchos, cascada_dorada,
  cumbre_cangrejo, marea_alta, rebote_real) and fails if the bot stays within 40 px outside a zone for 6 s.
  cumbre_cangrejo itself: renamed "Peñón del Cangrejo" / "Crab Rock" (it is a beach level: sand, crabs, coast sky),
  music costa_1, its stray snow_pile removed (file id unchanged).

- 3.64.2: (1) RULE: every level with point zones (KOTH) plays its island's BONUS track — cumbre_cangrejo, cascada_dorada,
  marea_alta, rebote_real → `costa_bonus`, coliseo_pinchos → `fortaleza_bonus` (the six story bonuses already did).
  (2) CLIMBER ON AN EDGE: a wall-walking Crabby shoved so its centre ends beyond the platform edge (another enemy, a
  hit) never re-attached — `Crawler.attach` looks for the surface under the CENTRE — and stood there forever as if it
  had nowhere to go. `Crawler.edgeRescue(e, level, dt)`: with no surface under the centre but some under its box, it
  walks toward that side until it can attach (Crabby `crawlWalk`, Gloomy). Harness `mechanics trepador_canto`.
  (3) BOT bouncing on a Crabby trampolín: airborne it gave no input and kept bouncing until the crab left; after 0.9 s
  without touching ground (`airT`) it steers toward its goal (or sideways if right under it) to get off.
- 0.5.49 (the user: "fix all the bot failures"; and the credits bot "jumps many times without moving, only the sound,
  trembles"; the fixes also reach the menu background, the same `src/ai/Bot.lua`): `bot_nav` failed on
  `lago_de_cristal`, `cascada_dorada` and `cripta_del_silencio`. Cripta's graph was stale since 0.5.39 (rebuilt). The
  other two depended on LUCK (`SEED=n` now fixes it per game: they passed or failed by seed) and had real causes:
  (1) `zoneNodes` preferred "firm" ground (not thin ice) and in lago_de_cristal the zone reaches the lake BED under the
  thin ice — unreachable until the ice breaks: the bot wandered half the stop; underwater cells are never "firm" now;
  (2) in cascada_dorada the flood covers the zone: the bot swam off to dry land elsewhere, the falling water left it at
  the bottom of the level and it took half the match to climb back — inside the active zone (you also score swimming)
  it now stays, and if knocked out of it while the zone is flooded it swims back. Generic fixes: the dodge GHOST is
  silent (its simulated jumps played real sounds); at an `approach` point it stands still (it trembled between that
  point and the tile centre); the brute-force jump does the second jump when needed (stuck at a pond bottom); being
  pushed back against its input (a solid body) counts as stuck at once (it trembled against the Mega Crabby), and a
  blocked walk tries one hop and then waits. Over 6 extra seeds 1 arena fails once (a crab knocks it off the flooded
  zone and it waits underwater): accepted as play, not a bug.
