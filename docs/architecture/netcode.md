# Online: server, protocol, prediction

The online mode is **server-authoritative**. Clients send numbered inputs; the server simulates every room at a fixed
60 Hz step and sends snapshots (30 Hz, unreliable) plus reliable tick-stamped events; each client predicts only its
own player and reconciles against the last input the server acknowledges. Everything else is interpolated in the past.

**Files**

| File | Role |
|---|---|
| `server/main.lua` | the server's entry: constants and anti-abuse limits, stubs (`Sound`, `Input`, headless images), the shared state table `S`, the console, the main loop (`guarded` per room) |
| `server/srv/util.lua` · `catalog.lua` | log, ids, client lookup, text validation · the level catalog |
| `server/srv/sim.lua` | a room's simulation: create it, lag compensation (`checkPlayerEnemyCollisions`), `stepPlayer`, `stepRoom` |
| `server/srv/broadcast.lua` | room updates, `game_init`, events, snapshots, end of a game |
| `server/srv/lobby.lua` | connections and every client message (rooms, admin, inputs) |
| `server/updates.lua` | publishes and serves game updates (see [updates-and-release](updates-and-release.md)) |
| `src/network/Protocol.lua` | `VERSION`, tick constants, input bits, own-state pack / apply / validate, player flags, `SHARED_SOUNDS` / `PRIVATE_SOUNDS`, the `Input` stub |
| `src/network/NetworkClient.lua` | the `NC` singleton: `NC:connect`, `NC:on / off`, `NC:send`, `NC.myId` |
| `src/network/Resolver.lua` | DNS lookup in a thread |
| `src/network/Predictor.lua` | local prediction + reconciliation (the re-simulation is silent) |
| `src/network/SnapshotBuffer.lua` | interpolation buffer for everything remote |
| `src/network/NameFilter.lua` · `NameWords.lua` | player-name rules, shared by client and server · its word lists (data; harness `name_filter`) |
| `src/states/online/OnlineAdventureState.lua` (+ `OnlineAdventureNet`, `…Render`, `…Hud`) | the in-match client |
| `src/player/OnlinePlayer.lua` | draws the other players |

**Rules when you touch anything that crosses the network**

- A new player field that affects physics goes into `Protocol.packOwnState / applyOwnState / isValidOwnState`.
- An entity sends its own data with `netPack()` / reads it with `netApply(a, b, f)` (bosses: `netPackExtra`);
  entities at rest are not sent at all (`netAtRest()` / `netRest()`).
- Any incompatible change (own state, an entity's packed fields, a new entity type, the entities a level creates)
  ⇒ `Protocol.VERSION` + 1 **and** bump `version.txt`, or old clients cannot join. The server refuses other versions
  and the client then goes to the update screen.
- The snapshot only carries entities near each player (`NEAR_X` × `NEAR_Y` around the entity's `x, y`). An entity
  that spans a large area declares `netBounds()` → `x0, y0, x1, y1` and is sent to anyone within NEAR of that box
  instead (the Cable car: its whole cable). Keep `x, y` inside the box (the client's "missing = at rest" check uses it).
- Level-wide systems that are a pure function of a clock (floods, the moving point zone, auto-scroll) send only the
  clock / state code in the snapshot (`fc`, `zc`, `sc`, `bz`).
- Network data comes from untrusted clients: the server never rebuilds metatables from it, rate-limits every
  message (`on` wrapper) and requires login.

**Harnesses:** `online_smoke` (a bot + a real client; `LEVEL=`, `MODE=`, `WATCH=`, `WANT=`, `DIFF=`),
`online_boss`, `online_helmet`. `tools/tests/run.sh` starts a fresh local server for each.

**Parts (2026-11-02):** `server/main.lua` loads `server/srv/*.lua` with `require('srv.' .. part)(S)`. They share one table `S`:
the room / player tables, the sound-stub state (`S.soundEvents`, `S.soundOwner`, `S.emitX / emitY`, `S.currentSim`), the game modules
loaded in `love.load` (`S.Level`, `S.Entities`…) and each part's functions (`S.log`, `S.pushEvent`…). A part reads constants
once at load (`local MAX_BUDGET = S.MAX_BUDGET`), and mutable state and functions from other parts always through `S`.

## Connection

- Networking: `NC:connect` resolves the server name in a thread
  (`src/network/Resolver.lua`, LuaSocket) — ENet's own DNS lookup blocks the
  main thread (froze the Switch on reconnect). Failed/closed clients destroy
  their ENet host (deferred to the next `NC:update`). Peer timeout 10 s.

- In-match connection indicator: `src/ui/PingIcon.lua`, sprites `assets/images/ui/ping/ping-Sheet.png`
  (5 frames 20x12: 0 = red X, 1..4 bars; bottom-left, bottom-CENTRE when touch controls show): level from ENet RTT AND the age of the last snapshot (RTT freezes when packets
  stop): 4 green, 3-2 yellow, 1 red, 0 = red X (no snapshot for 1.5 s / disconnected);
  improves after 0.6 s, big drops at once. `OnlineAdventureState.lastSnapAt`.

## Server simulation and messages

- `initRoomSim(room)`: Level + `Entities.create` for each placement →
  `sim.enemies`; one `playerSims[pid] = {pa, idx, queue, score, isSpectator,...}`.

- `stepRoom`: countdown, level clock and the 10-minute limit, then **`Sim.step`** (`src/world/systems/Sim.lua`: the
  ONE step order, shared with single player since 0.5.185) with the server's hooks (`makeSimHooks`): `players` = per
  player `processPlayerInputs` → `stepPlayer` (decodes bits into the Input stub, `pa:update`,
  death→lives/respawn/spectate, `checkPlayerEnemyCollisions` with lag-compensation rewind, mode triggers), then
  `level.players = active`; `afterEntities` = test damage + the rewind history; `interactions` = collisions again.
  After the step: broken tiles to everyone, sound events merged, mode tick / end-of-round. **A new step goes in
  Sim.step**, never in one of the two loops.

- Robustness (0.5.8): each room's step + snapshot runs under `xpcall` (`guarded` in `server/main.lua`): a Lua error
  logs `ERROR en la sala …` with its traceback and ends only that match (before, it took the whole server down).
  `tools/deploy_server.sh` runs the server in a restart loop inside its screen. Inputs more than `MAX_SEQ_AHEAD` (180)
  ahead of the last processed one mean the client kept counting through a network stall: the server jumps to them
  (queue cleared) instead of dropping them — before, a 3–6 s stall froze that player for the rest of the match
  (harness `online_smoke STALL=4.5`).

- Sounds: `Sound.play(name)` on server → `{type='sound', sound, playerId}` event.
  `playerId` = the player whose step caused it (client skips its own, since the
  prediction already played it). Entity sounds get `playerId=nil` → everybody.
  Sound events carry only a name (no pitch). Sounds in
  `Protocol.PRIVATE_SOUNDS` (e.g. 'waterWarning', the drowning alarm) are never
  broadcast: only their owner hears them, from its own prediction.

- Snapshot `"s"` (30 Hz, unreliable): `p` players `{idx,x,y,facing,frame,flags,
  lives,hp,score,drown,air%,place}`, `e` entities `{x,y,facing,state,frame,alive,
  deadTimer*100,breatheT*100,flipped, ...netPack()}`, `md` mode hud, plus own
  state `o`/ack `a` for the receiver.

- Events `"ev"` (reliable, tick-stamped): sound, score, tile, fx, pickup,
  checkpoint, finish, spectate, air_collected, round_end (+ custom).

- `game_init` sends roster (idx,id,name,color) + the level JSON text + `cd` (start countdown ticks).

- Start (v64, v117): the server first waits for every starting player's `level_loaded` (8 s after the first, 20 s
  max), then sends `round_start` and simulates nothing until `startTicks` (intro card + countdown; inputs drained and
  acked); the client predicts those inputs without moving. See [start-countdown](../gameplay/start-countdown.md).

Server load (0.5.11): the level catalog keeps each level's info with its file's modtime (a rescan only loads new or
changed levels — before, every 10 s it rebuilt all 44 with previews on the match thread) and builds the
`level_catalog` message once per scan; a client gets at most one every 2 s (`GET_LEVELS_EVERY`). Update chunks go
through a bandwidth budget in `server/updates.lua` (2 MB/s per client, 8 MB/s in total, 8 queued requests per client;
what does not fit waits and leaves in `Updates.update`) — the download protocol is unchanged (harness
`online_update`). Wrong room passwords are counted per IP (`joinLocks`), not per connection. Remote players' health
bars use the room's max HP (4 on Easy).

Snapshot size (0.5.11): each player gets only the entities within `NEAR_X` × `NEAR_Y` (1400 × 1000 px) of them;
bosses always; spectators everything. The client already treats a missing entry as "at rest" (`netRest`). Before,
`laberinto_submarino` (107 moving entities) sent 2.2 KB snapshots: over the MTU (~1200 B) lua-enet cannot send
unreliable fragments, so ENet sent them as RELIABLE fragments (head-of-line blocking on `CH_STATE`, the inputs'
channel). Now ~0.4 KB. `FM_PERF=1` logs the mean / max snapshot size and how many go over 1200 B.
Blocks broken by a player are sent as `tile` events WITH that `playerId` right after their step, so that client
applies them at once; and a client predicting a ground pound onto a breakable block keeps falling (no false
impact) until the event arrives.

Network scaling: entities whose `netAtRest()` is true (e.g. hanging spikes)
are NOT sent in snapshots; the client calls `netRest()` for missing entries
(the level with 293 entities sends ~540-byte snapshots).

## Client

Client (`OnlineAdventureState`): builds `enemyRenderers` from the level (same
indices as server `sim.enemies`), applies interpolated snapshot data to them,
predicts the local player with `Predictor`, processes events at their render
tick (own-player events immediately). Player colors: `PLAYER_COLORS` in server,
delivered in roster → `self.roster[idx].color`.

- Any NEW field that affects physics must be added to
  `Protocol.packOwnState/applyOwnState/isValidOwnState` (and VERSION bumped),
  otherwise reconciliation desyncs.

## Entities near each player (and the flickering boss walls)

The server sends each player only the entities within `Protocol.NEAR_X / NEAR_Y` (1400 × 1000 px) of where that
player LOOKS (bosses always): the player's position, frozen while dying (the death animation jumps and falls up to
500 px below the level while the camera stays). The client treats an entity that did not come as "at rest"
(`Entity:netRest`) only if it is within that range of its own camera (minus 300 px); farther away it keeps its last
state. 0.5.62, the user: "boss walls sometimes blink for a frame" — the distance was measured from the falling body,
so the walls above stopped coming, were put to rest (= hidden) and came back on respawn.

An entity class with `netAlways = true` always travels, like a boss (the Mega Mashup director sits far from everyone: without
this the client stayed on the first seam, 2026-11-02).

## Sounds over the network

What a boss does when hit goes out with no owner (`Interactions.hit` → `asWorld`): clients do not predict boss sounds, so a
sound tagged with the hitter was dropped by the hitter's own client (the user, 2026-11-02).

**Lag compensation rule:** `checkPlayerEnemyCollisions` restores every scalar field of the entity after the check, and runs
twice per tick. So `interact` must not leave its result in a field of the entity (King Gummy's touched piece did: only one
piece took damage, immortal online), and a rewound "stomp" may hit a boss that is really invulnerable: points only when its
`hp` went down.

- Sounds decided only by the server (the causing client doesn't predict them) go in
  `Protocol.SHARED_SOUNDS` (helmetBreak, pufferPrick): the server sends them with no
  owner, so everybody hears them. New sounds: `tools/sounds/mechanics.py` (switch,
  helmet, puffer), levelled with `Sound.GAIN` to ≈ -12 dBFS (harness `sounds`).

## Projectiles

- Projectiles: there is no global projectile system; an entity owns its
  projectiles (list), exposes them as hazard boxes and sends them in
  `netPack` with a stable id so the client interpolates them (see mortar).

## Player names and room administration

- **Player NAMES (3.67.0)** — `src/network/NameFilter.lua`, shared by client and server: 3-14 characters, only
  unaccented letters, digits, `-` and `_` (no spaces), at least one letter, and no blocked word. `NameFilter.check(name)`
  → ok | false, 'short' | 'long' | 'chars' | 'blocked'; `typed(text)` strips what can't be typed (login field);
  `isBlocked(text)` (also applied to ROOM names → default name). Words: `BLOCKED` (found INSIDE the name), `EXACT` (only
  as the whole name or a token: short words that occur in innocent ones), `RESERVED` (admin, mod, server...), `ALLOWED`
  (innocent words containing a blocked one). Before comparing, the name is NORMALISED: lower case, leetspeak (4→a 3→e
  1→i 0→o 5→s 7→t), separators removed, repeated letters collapsed — "P_U_T_4", "puuuta", "PuT4" all match "puta".
  To maintain: add the word in lower case, no accents, no doubled letters. The client validates before sending
  (`login.name_short|long|chars|blocked`); the server validates again in `hello` (`srv.bad_name` / `srv.name_blocked`).
  Harness `lang_names nombres` (33 bad / 32 good) and `online_smoke` (a disguised name is rejected by the server).

- **Give admin (3.67.0)**: message `give_admin { playerId }` (server `adminTarget`: sender must be the admin, target in
  the room, not self) → `room.adminId = target`, announce `srv.new_host`, `room_update` to everyone; works in any room
  state. Client: first option of the player menu in the room ("DAR ADMIN" / "GIVE ADMIN", `PMENU_ADMIN`). No in-match
  UI. `online_smoke` checks the round trip (client → bot → client).

- **Watching a running match (2026-11-02)** — `join_room` on a room IN_GAME no longer fails: the player joins as a
  spectator (`addPlayerSim(..., late = true)`: no lives, `ps.late` keeps them out of this round's results), gets their own
  `game_init` (`late = true`: the HUD says `oadv.watching`) and plays from the next round like anyone in the room.
- **Rejoining after a cut (2026-11-02)** — every `game_init` carries a `rejoin` token (per player, per match). If the
  connection drops mid-match the server keeps the player in the room and in the sim, standing still (`ps.away`), for
  60 s (`REJOIN_T`, `S.checkAway` every `PING_TICK`); the room is deleted at once if nobody connected is left, and away
  players leave at the end of the round. The client keeps the token (`NC.rejoin`, cleared at `round_end` or when leaving):
  the connection-lost screen offers BACK TO THE MATCH, which logs in again by itself (`online_login { auto = true }`)
  sending `hello { rejoin }`; the server matches token + name, gives the new connection the old player id, resets its
  input sequence (`resumePlayerSim`) and sends `room_update` + that player's `game_init`. Harness: `online_menus`
  `mirar`, `volver`.
- **Records and the daily challenge (2026-11-03)** — `server/srv/records.lua`. `records.json` (server save folder) keeps
  the 10 best Race times per level (best per name) and, per UTC day, the daily board (last 7 days); written at the end of
  every Race round from its finishers (`S.recordRound`, from `sim.lua`). The daily level is one Race level without
  bosses, picked from the date (`S.dailyLevel`: a hash of `YYYY-MM-DD` over the sorted list). `join_daily` = the SOLO challenge: a private room of one (`room.solo`, in no list) with that
  level (race, fixed). `create_room { daily = true }` = a DAILY CLUB room (`S.makeDaily`: race, today's level);
  `get_rooms { daily = true }` lists only today's club rooms and plain `get_rooms` only rooms without `daily`
  (`S.roomListed`). Daily rooms can start with ONE player and their mode, level and difficulty cannot be changed
  (`srv.daily_fixed`); club rooms' finishes count for the daily board too. `get_records {}` → the index (each level with its best + the
  daily); `get_records { level }` → its top 10. Client: the online menu after login (`OnlineMenuState`: rooms · daily challenge · records), `OnlineRecordsState`. Harness:
  `online_menus META=…` `records`, `diario`.
- **Block and report (2026-11-02)** — in the room, ANY player opens another player's menu (the admin also has give
  admin / kick / ban). BLOCK is local: the name goes to `Settings.blocked` (options.cfg) and `src/network/Blocks.lua`
  shows `room.blocked_name` instead of it everywhere (room list, name over the player, HUD, banners, results, the Mega
  Mashup ranking); nobody is told. REPORT sends `report_player { playerId }` (same room only); the server appends a line
  to `reports.log` in its save folder (UTC time, room, reporter, reported name + id + the first two parts of the IP) and
  answers `reported` (`again = true` within 10 min for the same pair). Reports are read by hand: there is no moderation
  tool. Harness: `online_menus` `bloquear`.

## Protocol version history

v124: an ON/OFF or Beep block that turns solid with someone inside switches anyway and pushes them out (`Level:pushOutOfCell`; the client pushes its predicted player on the `set` event): predicted physics changed.
v125: new type `orbitstars` (Orbiting stars) and the clap spikes' `dir` prop (ceilings and walls); both run on the beat clock, nothing new travels.
v126: new boss type `metrogolem` (Metronome Golem) with its netPack `{phase, landX, theta0, wavesOn}`; its pendulum runs on the beat clock.
v127: the Metronome Golem's netPack adds `landSurf, waveL, waveR`; the beat clock follows the tempo of a boss zone's own track (`bpm` in the music index).
v128: the Metronome Golem's chimes: state `chime` and its falling notes in the netPack.
v136: the diagonal belt is a solid band (`bottomAt`), the belt's start signal in its netPack, `clientStep` (the client reads the belt's direction from its own blocks), the Mirror's body (`bossBody`) ignores belts and gravity zones.
v135: conveyor belts: new type `conveyor` (parts with `surfaceVx`, the escalator's `topAt` ramp; its `flip` in the netPack); the predicted physics changes on a belt.
v134: the Thunder Crate: new type `thunder_crate` (state `blast`), `thunderBlast` added to `SHARED_SOUNDS`.
v133: gravity zones: new type `gravityzone`, level data built from the placements (`level.gravityZones`, [gravity](../gameplay/gravity.md)); nothing travels, but predicted gravity changes inside a zone.
v132: the timer button: new type `timerswitch`, tiles 69-70 (`timer_star`, `timer_star_snow`), snapshot field `ts` (time left ×100, nil = stopped), tile event kind `star` (a star taken; the points come in a `pickup` event).
v131: bubble columns: new types `bubbles_up`, `bubbles_down` (a Push pusher in water; nothing of their own travels).
v130: the player's HELMET (0.5.249): new type `helmet`, own-state flag `F_HELMET` (512), snapshot flag `PF_HELMET` (1024), interaction result `headbonk`, the falling spike's state `bonked` ([player](../gameplay/player.md#helmet-2026-12-07)).

v123: the star island (`estelar`): new types `gummy_star`, `crabby_star`, `crabbytramp_star`; the Starway tile pack (61-68).

v122: the Starway rhythm objects (new types `metronome`, `clapspikes`, `beatspring`): no netPack of their own, their
state comes from the beat clock (`bt`).

v121: the crystal BEEP BLOCKS (tiles 45-48) and their beat clock: the snapshot carries `bt` (the clock in centiseconds,
`BeatClock.netPack`); the client applies it with half the ping as lead and moves only when it is > 0.06 s off. Block
swaps travel as `tile k='set'` events like the ON/OFF Blocks ([tiles-and-blocks](../gameplay/tiles-and-blocks.md#beep-blocks-05221)).

v119: own state index 46 = the last hit's source (`DamageSource.encode`): the client's death message names what hit it.

v118: the start's lengths change (intro card 5 s, countdown 0): server and client must agree on `StartCountdown`.

v117: the level start WAITS for every player to load — client → server `level_loaded`, server → room `round_start { start }`; `game_init` sends `start` (nil while waiting) and `card` instead of `cd` — and the intro card before the countdown ([start](../gameplay/start-countdown.md)).

v116: own-state `landStopT` (43, before `jumpV0`), the stop after a hard landing; `landHard` is a shared sound.

v115 running: input bit `IN_RUN` 256 (held; `IN_MAX` 511, `IN_HELD_MASK` 271); walking ×0.9, running ×1.11; the player's action poses (`frame` 6-13); enemies hurt instead of killing and hazards scale (the predicted result of touching them changes).
v114 variable jump height (own state 43-44: take-off speed, held seen) and corner correction: the predicted physics changes.
v113 the carryable snowball (`snowball_ball`, new type: a reserve of every Snowball, so another entity list) and broken thin ice that grows back (a `set` tile event).
v111 Tifón (`tifon`, new type: the fortress secret boss; wind side, swap, zone bounds, marks, arcs and hail in its netPack; its `pushAt` runs on the client too) and the level `tejados_del_tifon`.
v110 records and the daily challenge (`get_records` → `records`, `join_daily`, `daily` in room updates and the room list).
v112 the daily challenge solo (`join_daily` = a room of one, `solo` in room updates) and the daily club (`create_room` /
`get_rooms` with `daily`; separate lists).
v109 report_player, joining a running match to watch, rejoining after a cut (`hello.rejoin`, `game_init.rejoin / late`).
v108 `rhythm_pose` (client → server → the rest of the room): each player's hit / miss pose in the rhythm duel.
v107 Groove Crab: new state `buck`, its trampoline launches to a fixed height with no air jump, `backT` in its netPack.
v106 jump buffer in the own state, ground pound of 1.5 tiles.

Kept in the comment at the top of `src/network/Protocol.lua` (one line per version). Current: **91**. Milestones:
v12 launches · v14 crouch jump · v16 King of the Hill · v18 Mega Crabby · v21 one invulnerability system · v22 ON/OFF
and invisible blocks, helmet, pufferfish · v24 subtiles · v25 connected floods · v27 ON/OFF blocks · v28 generic boss
intros · v32 bombs · v33 snow / ice · v36 freezer · v38 Snowball Boss, zone phases · v39-40 icy crabs · v41 Gummy
King · v43 dark levels, flashlight, Gloomy · v46 Mega Gloomy · v48-52 Hopper and island variants · v53-54 Mirror
chase · v55 apple / heal pickup · v56 moving point zone clock, difficulty chosen by the host · v57 Claudio (first data-driven type shipped) · v58 boss-fight help on Extreme / Xtra Extreme (`bossdrops` director + its reserve appended to the entity list) · v59 Xtra Extreme: one angry boss (`bossFury`) instead of two · v60 new boss defeats (they flee giant: new dying_* states) · v64 start countdown (world frozen, `cd` in `game_init`) · v65 cave Hopper in the dark = the moth (new `scared` state) · v66 Hoppers replace some Gloomies in the dark caves · v67 Giant Hopper (caves boss) · v68-69 The Groove (secret boss) · v70 The Groove phase 2 (DJ decks, bass drop; no conga) · v71 Groove Crab: crowd mood in its netPack, bursts on death (`dying_burst`) · v72 Crab Mega Mashup: the `crabmashup` director (new type, own netPack: phase, music piece and point, turns, offstage crabs, hazards, stats, scene), event props on bosses, `bossdrops` also on event levels · v73 Mega Gloomy's light meter in its netPack · v74 carrying (input bit `IN_GRAB_P` 128 = UP; a carryable entity's carrier index at position 10 of its entry), the air (`windVx`, own-state 34), Box / small box / Scale (new types), respawning bomb objects in 3 levels, island families ([carry-and-push](../gameplay/carry-and-push.md)) · v75 the Geyser pushes sharply (a 3rd `pushAt` value: the predicted physics changed), Scale pans stop on blocks · v76 the Geyser's cut height and load weight in its netPack (`pushAt` gets who it pushes) · v77 the Geyser sends its water top `jetY` (a simulated state); the Box its push factor (row + weight) · v78 Gusts in 27 levels and the Blizzard in `torre_viento` (other entity lists) · v79-89 the Rhino Beetle, the Giant Rhino Beetle and the jungle island (details in `Protocol.lua`) · v90 the Mole, the Piranha and the Carnivorous Plant (new types; the piranha sends the time to the top of its leap in its netPack) · v91 the Carnivorous Plant swallows the player (own state: flag `F_GULP` 256 and indices 35-38 `gulpMash`, `gulpBiteT`, `gulpNx`, `gulpNy`; others see `PF_GULP` 512 — [player](../gameplay/player.md#swallowed-by-a-carnivorous-plant)), hangs from ceilings and walls (prop `mount`), eats everything and bursts with a thrown bomb (plant state `bomb`, bomb state `eaten`); the Piranha swims like the pufferfish and its dry states are the pufferfish's `dry_*` (no more `flop`). · v92 mashing counts every button but the flashlight (`mashL`/`mashR`, own-state 39) · v93 point zones that ride a moving body (`ride`) and the jungle levels · v94 the frozen islands: new types `iceberg`, `avalanche`, `cablecar`, `penguin`, `snowball` (behaviour `ram`, hazard effect `launch`), tiles 50-58 (the frozen pack), `frostT` (own-state 40, freezing water), `netBounds` in the snapshot filter (big entities such as a whole cable reach every player near any part of them). · v95 the player's automatic STEP-UP (steps up to 16 px climbed walking: `src/world/level/StepUp.lua`; predicted physics changed). · v96 the activatable DOOR (`door`, new type; how open it is, in px, in its netPack) and the three doors of `templo_de_los_pesos`. · v97 the Scorpion and the Triple Strike Scorpion (new types), who holds a caught player in the own state (`gulpKind`, index 41) · v98 the Triple Strike Scorpion's body can be walked through (predicted physics changes) · v99 the Triple Strike Scorpion climbs walls (`wall` in its netPack), a player caught by its pincer is visible (no `PF_GULP`) · v100 the Groove follows a longer song (section D in its `SONG`) · v101 the Carnivorous Queen (new type; mouths and seeds in its netPack) · v102 she bites, floor vines and seeking mouths (netPack changes) · v103 Lanzas lunge and camp (netPack changes) · v104 the Queen's bite pose (netPack changes) · v105 the Groove Crab's rhythm duel (netPack changes, `rhythm_result` from the client)
