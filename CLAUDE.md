# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

A Stardew Valley–style 2D pixel game in **Godot 4.7** (GDScript), targeting Steam
then mobile. **All art is generated procedurally** by Python/Pillow scripts — never
hand-edit files under `assets/`; change the generator and regenerate.

## Commands

```sh
# Regenerate all art (after editing tools/*.py)
python3 -m pip install Pillow        # one time
python3 tools/generate_assets.py     # rewrites assets/*.png (incl. the bitmap font)

# Import assets headlessly (run once after generating, before tests)
godot --headless --import

# Run the full regression suite (exits non-zero on any failure)
godot --headless --script res://tests/run_tests.gd

# Smoke-boot the game headlessly
godot --headless --quit-after 120

# Open the editor / run the game
godot --path .                       # then press F5
```

There is no single-test runner: `tests/run_tests.gd` is one `SceneTree` script
that calls every `_test_*` method from `_initialize()`. To run a subset, comment
out calls in `_initialize()` or add a temporary script. CI
(`.github/workflows/tests.yml`) runs the suite + smoke-boot on every PR and on
`main`.

## Architecture

**Pixel-perfect rendering.** Viewport is 320×180 upscaled to 1280×720 with
`stretch/mode=canvas_items` and Nearest texture filtering. Keep art at native
pixel sizes and integer scales or it blurs.

**Bitmap UI font.** `tools/pixel_font.py` draws `assets/font.png` + a BMFont
`assets/font.fnt`, imported as a fixed-size FontFile so text stays crisp. The
theme `assets/ui_theme.tres` sets it as `default_font` with `default_font_size=7`
(must match the `.fnt` size to render 1:1). Setting `gui/theme/custom` **replaces**
Godot's default theme entirely, so `ui_theme.tres` must define Panel/Button
styleboxes itself — otherwise popups lose their background.

**Autoload singletons** (in `project.godot` `[autoload]`, persist across scenes):
- `InteractionManager` — each frame, routes the `interact`/`pickup` buttons to the
  single *nearest* registered interactable. Objects register/unregister themselves
  on the player entering/leaving their `Area2D`. An interactable must expose
  `on_primary()` + `global_position`; `on_secondary()` is optional (furniture
  pickup).
- `QuestManager` — the "Take Out the Trash" quest state machine
  (`NOT_STARTED→ACCEPTED→COLLECTING→DELIVERED→COMPLETED`). Tracks the collected
  trash piece IDs; transitions are guarded (`_advance(next, required)` no-ops if
  not in the required state). Emits `changed`; objects/markers/HUD subscribe.
- `Inventory` — picked-up items, with a quest-item flag (⭐) and `has_item()`.
- `GameState` — cross-scene state: the player spawn for a door change; creature
  suppression (`suppress`/`is_active` per creature name, cleared by
  `activate_all()` in `Desi._ready`; `flag_trapped` is permanent — a
  trap-caught mouse never returns); the placed-mouse-trap store
  (`record_trap`/`forget_trap`/`placed_trap_cells` per scene path); and
  `send_home(enemy)`, the one defeat route (flag the loss for Desi, spawn on
  the cell left of the sofa, change to the house).
- `BuildMode` — a dev tool: the `toggle_build_mode` key (B) shows/hides a
  screen-space `CanvasLayer` overlay drawing the 16px tile grid (`TILE`) with
  column/row indices, to make hand-placing nodes in the `.tscn` files easy. It
  aligns 1:1 only because the camera shows the whole 320×180 world unscrolled.
- `Music` (`extends AudioStreamPlayer`) — the looping soundtrack. Being an
  autoload, one player persists across scene changes and switches theme by context:
  `play_map()` (the default, `assets/music_map.mp3`) while roaming, and
  `play_battle()` (`assets/music_battle.mp3`) during the creature fights —
  `CombatScene._ready` asks for the battle theme and its `_exit_tree` restores the
  map theme, so every fight outcome returns to map music. `_looping()` flips the
  `AudioStreamMP3.loop` flag (split out so it's unit-testable). Both are
  hand-supplied MP3s — the lone exception to the "all assets are generated
  procedurally" rule.

**World construction (16px grid).** Walls/fences are a **`TileMapLayer`** named
`Walls` in each world scene, driven by `assets/world_tileset.tres` (atlas
`tileset_atlas.png`, tiles: wall / wall_window / wall_portrait / fence / floor /
grass / path / wall_door_left / wall_door_right / wall_door_small). Collision
comes from the TileSet's physics layer — there are **no hardcoded wall
rectangles**. A wall-mounted object *is* a wall tile: the window and portrait are
the `wall_window`/`wall_portrait` tiles (rule: a wall object re-skins its wall
cell). Doors follow the same rule: each exit is a **doorway baked into the wall**
(`wall_door_*`, no physics = a walkable opening) with a spriteless `Door` Area2D
trigger sitting in the gap, sized by its `opening` export (2×1 tiles for the
house↔garden doorway, 1×1 `wall_door_small` for the house↔bedroom and
house↔basement ones). The house's bottom wall and the garden's north edge (the
house's outside wall) share the wide doorway; the bedroom sits behind the bottom
of the house's left wall; the basement hangs under the right half of the house's
bottom wall (its entrance is in the basement's top wall). Each
`Door.target_spawn` places the player just inside the *other* side's opening, so
the geography stays coherent. Floor/grass/path stay as repeating background
sprites (no physics). The TileMap is committed and **editor-paintable**; the cell bytes
(`tile_map_data`) are generated by `tools/generate_walls.py` /
`tools/generate_basement.py` (paste the printed literals), not hand-typed.
- `WorldGrid` (`scripts/world/world_grid.gd`, one per scene, group `world_grid`) —
  the occupancy service: `to_cell`/`to_world`/`snap`, `footprint_of(texture)`
  (ceil to whole tiles), and `is_free`/`register`/`release` over a blocked-cell set
  seeded from the wall `TileMapLayer`. This is the API a future Sims-like
  move/placement mode queries; it is lazy so object↔grid `_ready` order is moot.
- `PlaceableItem` snaps to its `cell` (derived from the authored position when
  left at `-1,-1`), sizes its collision to its **tile footprint** (auto from the
  texture, or `footprint_override`), registers that footprint with `WorldGrid`
  when `solid`, and releases it on pickup. `art_offset` lets a big sprite overflow
  into a neighbouring free cell.
- `WallFixture` (`scripts/world/wall_fixture.gd`, `scenes/world/wall_fixture.tscn`)
  — a spriteless, non-blocking node placed over a wall-object cell purely so the
  player can inspect it (the picture lives in the wall tile).
- `InteractableArea` (`scripts/world/interactable_area.gd`) — a drop-in child
  Area2D that registers its parent with `InteractionManager` on player
  enter/exit. Reused by `PlaceableItem` and `WallFixture` so that logic lives once.
- `MouseTrap` (`scripts/world/mouse_trap.gd`, `extends QuestObject`, non-solid) —
  ONE trap class for the basement labyrinth walls, the pickable supply hidden
  among them, and player-placed traps. A foot-sized `SnapTrigger` Area2D
  (mask 3: player/Desi layer 1 + critter layer 2) decides by group: player →
  `spill_bag()` + `send_home("trap")`; `"npc"` (Desi) → springs +
  `desi.react_to_trap()`; `"mouse"` → mouse freed + `flag_trapped("mouse")`;
  `"cat"` → `cat.hop_over()` (arc tween, never triggers). **Every snap destroys
  the trap** (Desi's lingers `SNAP_LINGER_SECONDS` showing the sprung bar). The
  ghost (layer 0) is invisible to it. `pickable` traps move like furniture:
  primary *or* pickup button pockets them (`on_secondary` + the optional
  `can_pick_up()` protocol keeps fixed traps from swallowing the pickup press),
  and their interaction reach is widened to `PICKUP_MARGIN` (20px — a full
  tile) because any closer would be standing on the snap plate.
- `PlacedTraps` (`scripts/world/placed_traps.gd`, one Node2D per world scene,
  group `placed_traps`) — respawns the player-placed traps of its scene from the
  `GameState` store on `_ready`; `place(cell)`/`forget(cell)` keep the store in
  sync. The `pickup` button is **single-consumer**: `InteractionManager` routes
  it to the nearest pickable, or falls through to `Player.place_trap()` (the
  faced free cell, `WorldGrid.is_free`) — never both, so one press can't pick a
  trap up and put it straight back down.

**The basement maze** (`scenes/world/basement.tscn`): a Pac-Man-style labyrinth
whose corridors are drawn by ~53 walkable-but-deadly `MouseTrap` cells (only the
perimeter is solid wall). 6 of those traps are `pickable = true` supply (they
respawn every visit — the scene simply reloads them); 6 quest trash pieces
(`basement_1..6`) hide in the corridors; the collisionless `Ghost` hunts the
player. The maze layout is generated and BFS-verified by
`tools/generate_basement.py` (all floor reachable from the entrance, every trash piece and
supply trap adjacent to reachable floor) — regenerate the node list there rather
than hand-editing 50 trap positions.

**Class hierarchy (reuse-driven):**
- `Character` (`scripts/core/character.gd`, `extends CharacterBody2D`) — shared
  walking, facing, 4-row×4-frame walk-cycle animation, **and `wander(delta)`**
  (roam-box strolling, tuned by the `@export`ed `roam_min`/`roam_max`/`pause_*`
  set per scene). **`Player`, and (via `InteractiveCharacter`)
  `Desi` and `Cat` all extend this**; a new walking character should too and just
  decide *where* to walk. Also provides `facing_vector()`/`feet_position()`
  (used to place a carried mouse trap on the faced cell). (`Mouse` and `Cat` run
  with `collision_layer = 2` — the critter bit, watched only by trap
  triggers — and `mask = 0`, so they never fight the physics engine; the `Ghost`
  runs fully on layer 0 and floats over everything.)
- `HuntingCharacter` (`scripts/core/hunting_character.gd`, `extends Character`)
  — a wanderer that chases the player inside `detect_range` and swaps to its
  `combat_scene` on touch; subclasses override `_may_hunt()` (checked against
  `GameState.is_active`). **The garden `Mouse` and the basement `Ghost` extend
  it.**
- `InteractiveCharacter` (`scripts/core/interactive_character.gd`, `extends
  Character`) — a walking character the player can talk to: it registers with
  `InteractionManager` while the player is inside its `InteractionArea` and offers
  a `_say()` dialogue helper. **`Desi` (npc) and `Cat` (Baby) extend it**;
  subclasses override `on_primary()` + `_speaker()` (and optional
  `_on_player_entered/exited()` hooks).
- `QuestObject` (`scripts/quest/quest_object.gd`, `extends StaticBody2D`) — solid
  inspect/use objects (trash can, container). Owns sprite + interaction
  registration + inspect popup + a quest marker shown when `_wants_marker()` is
  true. Like `PlaceableItem` it grid-snaps via `WorldGrid.place()` (shared
  placement maths), sizing its `Collision` to its tile footprint and registering
  occupancy. Subclasses define `on_primary()`, `item_name()`, `description()`,
  `_wants_marker()`. `TrashPiece` extends it too and now **blocks its tile like
  any other object** (it releases the cell when bagged).

**Narrated full-screen scenes.** `NarratedScene`
(`scripts/core/narrated_scene.gd`, `extends Control`) is the shared base for a
scene that narrates lines the player advances with `interact`: the dice seed, the
`MessagePanel/Message` label, the press-to-advance `_announce()` (a blinking `>`,
no timer), and `_return_to(scene_path)`. Subclasses supply their interactive body
by overriding `_on_interact()`. Both the creature fights (`CombatScene`) and the
Loris minigame (`ConnectFourGame`) build on it.

**Combat.** Both encounters share `CombatScene` (`scripts/combat/combat_scene.gd`,
`extends NarratedScene`), which adds the keyboard-driven menu (arrows move
button focus — grabbed on ready — and the `interact` action presses via
`_on_interact`; Space/Enter work natively via `ui_accept`), the menu lock, and the routes home
(`_return_to(scene_path)` for a win/escape; `GameState.send_home(enemy)` +
`QuestManager.spill_bag()` for losses). The button focus
highlight is the `Button/styles/focus` stylebox in `assets/ui_theme.tres`. Each fight is **one player action**, then — if
unresolved — **one enemy turn**, then it ends; there is no multi-round loop. The
odds live in `scripts/combat/combat_rules.gd` as pure static functions taking a
`RandomNumberGenerator`, so they're unit-tested without a scene.
- **Mouse** (`combat.gd` / `combat.tscn`): the `Mouse` *chases* (via
  `HuntingCharacter`) and, on contact, swaps scenes. Actions: throw bag / scream
  / run. A non-loss returns to the garden with the mouse suppressed
  (`GameState.suppress("mouse")`); a loss goes to the house. A missed throw
  calls `QuestManager.spill_bag()` (count → 0).
- **Cat / Baby** (`cat.gd` + `cat_combat.gd` / `cat_combat.tscn`): the `Cat` is an
  `InteractiveCharacter`; her fight starts **on interaction, only while
  `QuestManager.is_carrying()`** (otherwise she just meows with an angry
  portrait). Actions: pet (20% win → happy sprite swap) / call / go away. On the
  cat turn she may **break the bag** (50%): `_lose_bag()` + retreat to the house.
  Baby is *not* suppressed — she stays in the garden.

- **Ghost** (`ghost.gd` + `ghost_combat.gd` / `ghost_combat.tscn`): hunts the
  player through the basement maze (collisionless — walls and traps mean nothing
  to it). Actions: scream (50% flee) / throw bag (**always** misses:
  `spill_bag()`) / talk — a Lord of the Rings trivia question from the 10-entry `QUESTIONS` pool swaps `_menu` to a
  3-button `AnswersPanel` (same keyboard/focus machinery); right answer banishes
  it for the visit, wrong answer is a loss. Its turn: 50% it catches you
  (loss), else it melts away. It is only suppressed per visit
  (`GameState.suppress("ghost")`) so it **always comes back** after the player
  has been home.

- **Car** (`car.gd` + `car.tscn`, no combat): the garden's south fence has a gate
  (a `wall_door` opening + `gate.png` posts) leading through a `Door` to
  `scenes/world/road.tscn`, where the **trash container now lives on the far
  verge** — so from `COLLECTING` on, delivering means crossing traffic. A
  `CarSpawner` (`scripts/world/car_spawner.gd`) drops cars into two opposing lanes
  (top lane →, bottom lane ←) at random gaps; the pacing/direction dice are the
  pure `RoadTraffic` (`scripts/world/road_traffic.gd`), unit-tested like
  `CombatRules`. A `Car` is a detection-only `Area2D` (`collision_layer = 0`,
  mask 1 — the player) that slides straight across and frees itself off-screen;
  touching the player takes the shared defeat route (`QuestManager.spill_bag()` +
  `GameState.send_home("car")`).

Losses set `GameState.flag_loss(enemy)` ("mouse"/"cat"/"ghost"/"trap"/"car" — the
last two set outside combat, by a snapped mouse trap and a passing car); `Desi._ready`
(house only) calls `activate_all()` and consumes `take_loss()` to walk over and
react to the right culprit.

**Cross-scene state.** Trash pieces live in `scenes/world/house.tscn`,
`scenes/world/garden.tscn`, `scenes/world/bedroom.tscn`,
`scenes/world/basement.tscn`, and `scenes/world/second_floor.tscn`, each with an
`@export piece_id`. On `_ready` a piece frees itself if its ID is already
collected in `QuestManager`, so collected trash stays gone across the door
transition. A piece doesn't have to be a `TrashPiece` node that frees itself:
the bedroom's `ClothesChair` (`scripts/quest/clothes_chair.gd`) stays in the
world — and stays messy — its `piece_id` simply counts once per bag (a lost bag
returns it via `drop_bag()`). `TRASH_TOTAL` is 23: 20 pieces scattered through the
world plus `QuestManager.STAKED_PIECES` (3) won from Loris; a test asserts the world
holds exactly the scattered 20.

**The second floor** (`scenes/world/second_floor.tscn`): a walled landing above
the living room. Stairs are a **floor sprite + `Door` trigger** pair (rather than
a wall doorway): the house's `StairsUp` (`stairs_up.png`) `Door` climbs here, and
this scene's `StairsDown` (`stairs_down.png`) `Door` returns to the house, each
`target_spawn` set beside the other's stairs. Three rooms are locked for now —
Desi's office (left wall), the bathroom (top wall), the guest room (right wall).
Each is a solid `wall_door_closed` tile (atlas index 10, styled as a shut door but
keeping wall collision — the window/portrait rule) with a `LockedDoor`
(`scripts/world/locked_door.gd`, `scenes/world/locked_door.tscn`) on the floor in
front: walking up shows its `message` via the `DialogueBox` instead of changing
scene. Holds two trash pieces (`second_floor_1..2`) and a couple of new furniture
sprites (`bookshelf.png`, `potted_plant.png`).

**Loris & the Flush 4 minigame.** `Loris` (`scripts/actors/loris.gd`, `extends
InteractiveCharacter`) stands on the road's north verge. Talking to him (anytime)
opens `scenes/minigame/connect_four_scene.tscn` — `ConnectFourGame`
(`scripts/minigame/connect_four_scene.gd`, `extends NarratedScene`): a Connect
Four board where ← → slide a column cursor and `interact` drops a red disc, then
Loris answers yellow. The rules and Loris's move live in the pure `ConnectFour`
(`scripts/minigame/connect_four.gd`, unit-tested like `CombatRules`; Loris on Easy
takes a win, else blocks, else plays random). Winning **while carrying the bag**
awards his three staked pieces (`loris_1..3`) via `QuestManager.collect_piece`, so
beating him is required to reach 21 (re-winnable — a lost bag un-collects them);
winning otherwise is just a friendly game. Either result returns to the road.

**Project layout.** Code and scenes are grouped by **domain**, with matching
subfolders under `scripts/` and `scenes/`: `autoload/` and `core/` (scripts only),
`actors/`, `world/`, `quest/`, `combat/`, `ui/`. File names are **snake_case**
throughout (scenes too: `house.tscn`, not `House.tscn`). `assets/` stays flat
(generated). The main scene is `scenes/world/house.tscn`; `garden.tscn`,
`bedroom.tscn`, `basement.tscn`, `road.tscn` and `second_floor.tscn` are reached via `Door` nodes that set `GameState` spawn then
`change_scene_to_file`. Most
`scenes/<domain>/x.tscn` has a sibling `scripts/<domain>/x.gd`. References between
files are explicit `res://` paths, so when moving a file, rewrite every reference
to it (in `.tscn`/`.tres`, `project.godot`, and `tests/`) and reimport.

## Conventions specific to this repo

- `tools/*.py` use **4-space indentation** (not tabs); `.gd`/`.tscn` files use tabs.
- `.tscn` files are hand-authored text — when adding nodes, keep `load_steps` and
  `ext_resource` IDs consistent.
- In `--script` SceneTree mode, autoload globals are **not** bound. Tests load the
  autoload scripts directly with `load("res://scripts/<domain>/x.gd").new()` (e.g.
  `scripts/autoload/quest_manager.gd`) instead of referencing the
  `QuestManager`/`Inventory` globals.
- Adding/removing trash pieces means updating the count in the world scenes and
  `QuestManager.TRASH_TOTAL` (the world-count test enforces they agree).

## graphify

This project has a knowledge graph at graphify-out/ with god nodes, community structure, and cross-file relationships.

Rules:
- For codebase questions, first run `graphify query "<question>"` when graphify-out/graph.json exists. Use `graphify path "<A>" "<B>"` for relationships and `graphify explain "<concept>"` for focused concepts. These return a scoped subgraph, usually much smaller than GRAPH_REPORT.md or raw grep output.
- If graphify-out/wiki/index.md exists, use it for broad navigation instead of raw source browsing.
- Read graphify-out/GRAPH_REPORT.md only for broad architecture review or when query/path/explain do not surface enough context.
- After modifying code, run `graphify update .` to keep the graph current (AST-only, no API cost).
