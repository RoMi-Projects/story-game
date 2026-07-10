extends SceneTree
## Headless regression suite for the game.
##
## Run locally or in CI with:
##   godot --headless --script res://tests/run_tests.gd
##
## Every check prints a PASS/FAIL line. The process exits non-zero if any check
## fails, so the GitHub pipeline can block a PR that breaks one of these.

var _passed := 0
var _failed := 0


# Stand-ins for interactables: one that can only be inspected, one that can also
# be picked up. Used to test how the pickup button chooses its target.
class _InspectOnly extends Node2D:
	func on_primary() -> void: pass

class _Pickable extends Node2D:
	func on_primary() -> void: pass
	func on_secondary() -> void: pass


func _initialize() -> void:
	_test_quest_advances_through_every_step()
	_test_quest_ignores_out_of_order_steps()
	_test_pieces_are_counted_once_and_remembered()
	_test_world_holds_exactly_enough_pieces()
	_test_desi_has_a_walk_spritesheet()
	_test_character_faces_its_movement_direction()
	_test_throwing_the_bag_resets_the_collection()
	_test_combat_odds_match_the_design()
	_test_cat_combat_odds_match_the_design()
	_test_ghost_combat_odds_match_the_design()
	_test_ghost_questions_are_well_formed()
	_test_basement_holds_a_ghost()
	_test_mouse_respawn_is_remembered_across_areas()
	_test_trapped_creatures_stay_gone_for_good()
	_test_hunters_share_the_chase_behaviour()
	_test_inventory_answers_what_it_holds()
	_test_inventory_fills_up_at_its_cap()
	_test_inventory_removes_by_index()
	_test_placed_traps_are_remembered_per_scene()
	_test_mouse_trap_is_a_shared_walkable_object()
	_test_world_scenes_restore_placed_traps()
	_test_basement_maze_is_armed()
	_test_garden_holds_a_mouse()
	_test_garden_holds_a_cat()
	_test_road_traffic_is_paced_and_even()
	_test_a_car_hit_takes_the_shared_defeat_route()
	_test_the_road_carries_traffic_and_the_bin()
	_test_the_garden_gate_leads_to_the_road()
	_test_the_road_has_a_neighbour_to_play()
	_test_connect_four_stacks_and_detects_wins()
	_test_loris_takes_or_blocks_the_winning_move()
	_test_the_minigame_reuses_the_narration_base()
	_test_map_music_loops_across_the_world()
	_test_bedroom_holds_desis_chair()
	_test_world_uses_tilemap_walls()
	_test_world_tileset_has_physics()
	_test_doors_are_walkable_wall_openings()
	_test_world_grid_maps_cells_and_footprints()
	_test_world_grid_tracks_occupancy()
	_test_wall_objects_are_inspectable_fixtures()
	_test_trash_pieces_block_their_tile()
	_test_pickup_targets_the_nearest_pickable()
	_test_mouse_has_a_walk_spritesheet()
	_test_cat_has_a_walk_spritesheet()
	_test_build_mode_starts_hidden_and_toggles()
	_test_build_mode_grid_matches_tile_size()
	_test_build_mode_input_is_mapped()
	_test_build_mode_lists_commands()
	_test_inventory_marks_quest_items()
	_test_inventory_removes_delivered_items()
	_test_ui_font_is_a_crisp_bitmap()
	_test_theme_gives_popups_a_background()
	_test_theme_highlights_the_focused_button()
	await _test_item_popup_reads_clearly()
	await _test_item_popup_fits_text_without_scrolling()
	await _test_dialogue_advances_through_its_lines()
	await _test_item_action_menu_opens_with_choices()
	_report()
	quit(1 if _failed > 0 else 0)


func _check(label: String, condition: bool) -> void:
	if condition:
		_passed += 1
	else:
		_failed += 1
	print(("PASS " if condition else "FAIL ") + label)


func _report() -> void:
	print("\n%d passed, %d failed" % [_passed, _failed])


# --- quest state machine -------------------------------------------------------

func _test_quest_advances_through_every_step() -> void:
	var quest = load("res://scripts/autoload/quest_manager.gd").new()
	_check("quest starts not started", quest.state == quest.State.NOT_STARTED)
	quest.accept()
	_check("talking to Desi accepts the quest", quest.is_active() and quest.state == quest.State.ACCEPTED)
	quest.take_bag()
	_check("grabbing the empty bag starts the collecting phase", quest.is_carrying())
	for index in quest.TRASH_TOTAL:
		quest.collect_piece("piece_%d" % index)
	_check("bagging every piece fills the counter", quest.all_pieces_collected())
	quest.deliver_trash()
	_check("dumping the full bag reaches the delivered step", quest.state == quest.State.DELIVERED)
	quest.turn_in()
	_check("thanking Desi completes the quest", quest.is_completed() and not quest.is_active())
	quest.free()


func _test_quest_ignores_out_of_order_steps() -> void:
	var quest = load("res://scripts/autoload/quest_manager.gd").new()
	quest.take_bag()
	_check("the bag cannot be grabbed before the quest is accepted", quest.state == quest.State.NOT_STARTED)
	quest.accept()
	quest.collect_piece("too_early")
	_check("trash cannot be collected before the bag is grabbed", quest.pieces_collected() == 0)
	quest.take_bag()
	quest.collect_piece("only_one")
	quest.deliver_trash()
	_check("the bag cannot be delivered before every piece is found", quest.state == quest.State.COLLECTING)
	quest.free()


func _test_world_holds_exactly_enough_pieces() -> void:
	var placed := _count_pieces("res://scenes/world/house.tscn") \
		+ _count_pieces("res://scenes/world/garden.tscn") \
		+ _count_pieces("res://scenes/world/bedroom.tscn") \
		+ _count_pieces("res://scenes/world/basement.tscn") \
		+ _count_pieces("res://scenes/world/second_floor.tscn")
	var quest = load("res://scripts/autoload/quest_manager.gd").new()
	_check("the scattered pieces plus Loris's stake make up TRASH_TOTAL",
		placed == quest.TRASH_TOTAL - quest.STAKED_PIECES and quest.STAKED_PIECES == 3)
	quest.free()


func _count_pieces(scene_path: String) -> int:
	var count := 0
	for line in FileAccess.get_file_as_string(scene_path).split("\n"):
		if line.begins_with("piece_id = "):
			count += 1
	return count


func _test_character_faces_its_movement_direction() -> void:
	# The shared walking logic the player and Desi both reuse from Character.
	var character := Character.new()
	character.face_towards(Vector2.RIGHT)
	var right_ok: bool = character._facing == "right"
	character.face_towards(Vector2.UP)
	var up_ok: bool = character._facing == "up"
	character.face_towards(Vector2(0.3, -0.9))
	var dominant_axis_ok: bool = character._facing == "up"
	_check("a character faces its dominant movement axis", right_ok and up_ok and dominant_axis_ok)
	character.free()


func _test_desi_has_a_walk_spritesheet() -> void:
	var sheet: Texture2D = load("res://assets/desi_spritesheet.png")
	_check("Desi has a 4-direction walk spritesheet (4 rows x 4 frames)",
		sheet.get_width() == FRAME_WIDTH * 4 and sheet.get_height() == FRAME_HEIGHT * 4)


const FRAME_WIDTH := 16
const FRAME_HEIGHT := 24


func _test_pieces_are_counted_once_and_remembered() -> void:
	var quest = load("res://scripts/autoload/quest_manager.gd").new()
	quest.accept()
	quest.take_bag()
	quest.collect_piece("house_1")
	quest.collect_piece("house_1")
	_check("the same piece is only counted once", quest.pieces_collected() == 1)
	_check("a bagged piece stays remembered across scenes", quest.is_piece_collected("house_1"))
	quest.free()


# --- combat --------------------------------------------------------------------

func _test_throwing_the_bag_resets_the_collection() -> void:
	var quest = load("res://scripts/autoload/quest_manager.gd").new()
	quest.accept()
	quest.take_bag()
	quest.collect_piece("garden_1")
	quest.collect_piece("garden_2")
	quest.drop_bag()
	_check("missing the throw empties the haul",
		quest.pieces_collected() == 0 and not quest.is_piece_collected("garden_1"))
	_check("a dropped bag sends the player back for a new one",
		quest.state == quest.State.ACCEPTED and not quest.is_carrying())
	quest.free()


func _test_combat_odds_match_the_design() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20240601
	var trials := 4000
	_check("running escapes about 95% of the time",
		_is_near(_ratio_over_trials(CombatRules.run_escapes, rng, trials), CombatRules.RUN_ESCAPE_CHANCE))
	_check("screaming scares the mouse about half the time",
		_is_near(_ratio_over_trials(CombatRules.scream_scares_mouse, rng, trials), CombatRules.SCREAM_FLEE_CHANCE))
	_check("a thrown bag connects about 30% of the time",
		_is_near(_ratio_over_trials(CombatRules.throw_hits, rng, trials), CombatRules.THROW_HIT_CHANCE))
	_check("the mouse charges about 15% of the time",
		_is_near(_ratio_over_trials(CombatRules.mouse_charges, rng, trials), CombatRules.MOUSE_CHARGE_CHANCE))


func _test_cat_combat_odds_match_the_design() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20240601
	var trials := 4000
	_check("petting the cat works about 20% of the time",
		_is_near(_ratio_over_trials(CombatRules.cat_pet_succeeds, rng, trials), CombatRules.PET_SUCCESS_CHANCE))
	_check("calling the cat draws it closer about half the time",
		_is_near(_ratio_over_trials(CombatRules.cat_approaches, rng, trials), CombatRules.CALL_APPROACH_CHANCE))
	_check("the cat breaks the bag about half the time",
		_is_near(_ratio_over_trials(CombatRules.cat_breaks_bag, rng, trials), CombatRules.CAT_BREAKS_BAG_CHANCE))


func _test_ghost_combat_odds_match_the_design() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20240601
	var trials := 4000
	_check("screaming scares the ghost about half the time",
		_is_near(_ratio_over_trials(CombatRules.scream_scares_ghost, rng, trials), CombatRules.GHOST_FLEE_CHANCE))
	_check("the ghost catches the player about half the time",
		_is_near(_ratio_over_trials(CombatRules.ghost_catches, rng, trials), CombatRules.GHOST_CATCH_CHANCE))


func _test_ghost_questions_are_well_formed() -> void:
	var questions: Array = load("res://scripts/combat/ghost_combat.gd").QUESTIONS
	_check("the ghost has exactly ten trivia questions", questions.size() == 10)
	var broken := 0
	for entry in questions:
		if entry["answers"].size() != 3:
			broken += 1
		elif entry["correct"] < 0 or entry["correct"] >= entry["answers"].size():
			broken += 1
	_check("every question offers three answers and a valid correct one", broken == 0)


func _test_basement_holds_a_ghost() -> void:
	var basement := FileAccess.get_file_as_string("res://scenes/world/basement.tscn")
	_check("the basement contains the ghost", basement.contains("scenes/actors/ghost.tscn"))
	var ghost := FileAccess.get_file_as_string("res://scenes/actors/ghost.tscn")
	_check("the ghost points at its combat scene",
		ghost.contains("scenes/combat/ghost_combat.tscn"))
	_check("the ghost floats free of walls and traps", ghost.contains("collision_layer = 0"))
	var ghost_base = load("res://scripts/actors/ghost.gd").get_base_script()
	_check("the ghost hunts through the shared HuntingCharacter",
		ghost_base == load("res://scripts/core/hunting_character.gd"))


func _ratio_over_trials(roll: Callable, rng: RandomNumberGenerator, trials: int) -> float:
	var hits := 0
	for _trial in trials:
		if roll.call(rng):
			hits += 1
	return float(hits) / float(trials)


func _is_near(actual: float, expected: float) -> bool:
	return absf(actual - expected) <= 0.04


func _test_mouse_respawn_is_remembered_across_areas() -> void:
	var state = load("res://scripts/autoload/game_state.gd").new()
	_check("the mouse starts out roaming the garden", state.is_active("mouse"))
	state.suppress("mouse")
	_check("after a fight the mouse stays gone this visit", not state.is_active("mouse"))
	state.activate_all()
	_check("returning through the house brings the mouse back", state.is_active("mouse"))
	state.flag_loss("mouse")
	_check("a loss names the culprit for Desi once", state.take_loss() == "mouse")
	_check("the loss flag clears after it is read", state.take_loss() == "")
	state.free()


func _test_trapped_creatures_stay_gone_for_good() -> void:
	var state = load("res://scripts/autoload/game_state.gd").new()
	state.flag_trapped("mouse")
	state.activate_all()
	_check("a trapped mouse never comes back", not state.is_active("mouse"))
	_check("trapping one creature leaves the others active", state.is_active("ghost"))
	state.free()


func _test_hunters_share_the_chase_behaviour() -> void:
	var hunter = load("res://scripts/core/hunting_character.gd").new()
	_check("a hunter may hunt unless a subclass says otherwise", hunter._may_hunt())
	_check("a hunter notices the player before touching them",
		hunter.detect_range > hunter.touch_range)
	hunter.free()
	var mouse_base = load("res://scripts/actors/mouse.gd").get_base_script()
	_check("the mouse hunts through the shared HuntingCharacter",
		mouse_base == load("res://scripts/core/hunting_character.gd"))
	var mouse_scene := FileAccess.get_file_as_string("res://scenes/actors/mouse.tscn")
	_check("the mouse points at its combat scene",
		mouse_scene.contains("scenes/combat/combat.tscn"))


func _test_inventory_answers_what_it_holds() -> void:
	var inventory = load("res://scripts/autoload/inventory.gd").new()
	inventory.add_item("Mouse Trap", "snap", null)
	_check("the inventory knows an item it holds", inventory.has_item("Mouse Trap"))
	_check("the inventory denies an item it lacks", not inventory.has_item("Cheese"))
	inventory.free()


func _test_inventory_fills_up_at_its_cap() -> void:
	var inventory = load("res://scripts/autoload/inventory.gd").new()
	for i in inventory.MAX_ITEMS - 1:
		inventory.add_item("Junk %d" % i, "", null)
	_check("a bag below its cap has room", not inventory.is_full())
	inventory.add_item("Last", "", null)
	_check("a bag at its cap is full", inventory.is_full())
	inventory.free()


func _test_inventory_removes_by_index() -> void:
	var inventory = load("res://scripts/autoload/inventory.gd").new()
	inventory.add_item("Mouse Trap", "", null)
	inventory.add_item("Mouse Trap", "", null)
	inventory.add_item("Sofa", "", null)
	inventory.remove_at(1)
	_check("removing by index drops exactly one entry", inventory.items.size() == 2)
	_check("removing by index keeps the other same-named item", inventory.has_item("Mouse Trap"))
	_check("removing by index leaves untouched items", inventory.has_item("Sofa"))
	inventory.remove_at(9)
	_check("removing an out-of-range index is a no-op", inventory.items.size() == 2)
	inventory.free()


func _test_placed_traps_are_remembered_per_scene() -> void:
	var state = load("res://scripts/autoload/game_state.gd").new()
	state.record_trap("res://scenes/world/house.tscn", Vector2i(4, 5))
	state.record_trap("res://scenes/world/house.tscn", Vector2i(4, 5))
	state.record_trap("res://scenes/world/garden.tscn", Vector2i(2, 2))
	_check("a scene lists exactly the traps placed in it",
		state.placed_trap_cells("res://scenes/world/house.tscn") == [Vector2i(4, 5)])
	state.forget_trap("res://scenes/world/house.tscn", Vector2i(4, 5))
	_check("a picked-up trap is forgotten",
		state.placed_trap_cells("res://scenes/world/house.tscn").is_empty())
	_check("other scenes keep their traps",
		state.placed_trap_cells("res://scenes/world/garden.tscn") == [Vector2i(2, 2)])
	state.free()


func _test_mouse_trap_is_a_shared_walkable_object() -> void:
	var trap_script = load("res://scripts/world/mouse_trap.gd")
	_check("the trap reuses the QuestObject scaffolding",
		trap_script.get_base_script() == load("res://scripts/quest/quest_object.gd"))
	var scene := FileAccess.get_file_as_string("res://scenes/world/mouse_trap.tscn")
	_check("the trap has a snap trigger for feet on the plate", scene.contains("SnapTrigger"))
	_check("the snap trigger watches the player and the critters",
		scene.contains("collision_mask = 3"))
	var critters := FileAccess.get_file_as_string("res://scenes/actors/mouse.tscn") \
		+ FileAccess.get_file_as_string("res://scenes/actors/cat.tscn")
	_check("the mouse and the cat sit on the critter layer traps watch",
		critters.count("collision_layer = 2") == 2)


func _test_world_scenes_restore_placed_traps() -> void:
	var missing := []
	for scene_path in ["res://scenes/world/house.tscn", "res://scenes/world/garden.tscn",
			"res://scenes/world/bedroom.tscn", "res://scenes/world/basement.tscn"]:
		if not FileAccess.get_file_as_string(scene_path).contains("placed_traps.gd"):
			missing.append(scene_path)
	_check("every world scene restores the placed traps", missing.is_empty())


func _test_basement_maze_is_armed() -> void:
	var basement := FileAccess.get_file_as_string("res://scenes/world/basement.tscn")
	_check("the labyrinth walls are mouse traps",
		basement.contains("scenes/world/mouse_trap.tscn"))
	_check("exactly six supply traps hide among them, identical to the rest",
		basement.count("pickable = true") == 6)
	_check("the maze hides six quest trash pieces",
		_count_pieces("res://scenes/world/basement.tscn") == 6)
	var house := FileAccess.get_file_as_string("res://scenes/world/house.tscn")
	_check("the house holds the basement door",
		house.contains("scenes/world/basement.tscn"))


func _test_build_mode_starts_hidden_and_toggles() -> void:
	var build = load("res://scripts/autoload/build_mode.gd").new()
	get_root().add_child(build)
	_check("the build-mode grid is hidden until asked for",
		not build.is_enabled() and not build.grid_is_visible())
	build.toggle()
	_check("toggling build mode shows the grid", build.is_enabled() and build.grid_is_visible())
	build.toggle()
	_check("toggling again hides the grid", not build.is_enabled() and not build.grid_is_visible())
	build.free()


func _test_build_mode_grid_matches_tile_size() -> void:
	var build = load("res://scripts/autoload/build_mode.gd").new()
	_check("the grid uses the world's 16px tile size", build.TILE == 16)
	_check("a 320px-wide world is exactly 20 tiles across", 320 / build.TILE == 20)
	build.free()


func _test_build_mode_input_is_mapped() -> void:
	var settings := FileAccess.get_file_as_string("res://project.godot")
	_check("build mode has a toggle key bound", settings.contains("toggle_build_mode={"))


func _test_build_mode_lists_commands() -> void:
	var build = load("res://scripts/autoload/build_mode.gd").new()
	_check("build mode advertises the key commands as a legend", build.COMMANDS.size() >= 4)
	build.free()


func _test_garden_holds_a_mouse() -> void:
	var garden := FileAccess.get_file_as_string("res://scenes/world/garden.tscn")
	_check("the garden contains a mouse to fight", garden.contains("scenes/actors/mouse.tscn"))


func _test_garden_holds_a_cat() -> void:
	var garden := FileAccess.get_file_as_string("res://scenes/world/garden.tscn")
	_check("the garden contains Baby the cat", garden.contains("scenes/actors/cat.tscn"))


func _test_road_traffic_is_paced_and_even() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20240601
	_check("cars head each way about half the time",
		_is_near(_ratio_over_trials(RoadTraffic.goes_right, rng, 4000), RoadTraffic.RIGHTBOUND_CHANCE))
	var out_of_range := 0
	for _trial in 4000:
		var gap := RoadTraffic.next_gap(rng)
		if gap < RoadTraffic.MIN_GAP_SECONDS or gap > RoadTraffic.MAX_GAP_SECONDS:
			out_of_range += 1
	_check("the gap between cars stays within its pacing window", out_of_range == 0)


func _test_a_car_hit_takes_the_shared_defeat_route() -> void:
	var car := FileAccess.get_file_as_string("res://scripts/world/car.gd")
	_check("a car spills the whole bag and sends the player home",
		car.contains("QuestManager.spill_bag()") and car.contains("GameState.send_home(\"car\")"))
	var scene := FileAccess.get_file_as_string("res://scenes/world/car.tscn")
	_check("the car only detects the player and carries no physics body",
		scene.contains("collision_mask = 1") and scene.contains("collision_layer = 0"))
	var state = load("res://scripts/autoload/game_state.gd").new()
	state.flag_loss("car")
	_check("a car loss names itself as the culprit for Desi", state.take_loss() == "car")
	state.free()
	var desi := FileAccess.get_file_as_string("res://scripts/actors/npc.gd")
	_check("Desi scolds the player about the road after a car loss",
		desi.contains("Pay attention to the road"))


func _test_the_road_carries_traffic_and_the_bin() -> void:
	var road := FileAccess.get_file_as_string("res://scenes/world/road.tscn")
	_check("the road runs a car spawner", road.contains("scripts/world/car_spawner.gd"))
	_check("the trash bin lives across the road", road.contains("scenes/quest/trash_container.tscn"))
	_check("the road has a gate back to the garden",
		road.contains("scenes/world/garden.tscn"))
	_check("the road builds walls from a TileMapLayer and wires the WorldGrid",
		road.contains("type=\"TileMapLayer\"") and road.contains("world_grid"))


func _test_the_garden_gate_leads_to_the_road() -> void:
	var garden := FileAccess.get_file_as_string("res://scenes/world/garden.tscn")
	_check("a gate in the garden leads out to the road", garden.contains("scenes/world/road.tscn"))
	_check("the bin no longer sits in the garden",
		not garden.contains("scenes/quest/trash_container.tscn"))


func _test_the_road_has_a_neighbour_to_play() -> void:
	var road := FileAccess.get_file_as_string("res://scenes/world/road.tscn")
	_check("Loris waits on the road", road.contains("scenes/actors/loris.tscn"))
	var loris_base = load("res://scripts/actors/loris.gd").get_base_script()
	_check("Loris is a talk-to InteractiveCharacter",
		loris_base == load("res://scripts/core/interactive_character.gd"))
	var loris := FileAccess.get_file_as_string("res://scripts/actors/loris.gd")
	_check("talking to Loris opens the Flush 4 game",
		loris.contains("scenes/minigame/connect_four_scene.tscn"))
	var sheet: Texture2D = load("res://assets/loris_spritesheet.png")
	_check("Loris has a 4-direction walk spritesheet (4 rows x 4 frames)",
		sheet.get_width() == FRAME_WIDTH * 4 and sheet.get_height() == FRAME_HEIGHT * 4)


func _test_connect_four_stacks_and_detects_wins() -> void:
	var game := ConnectFour.new()
	_check("a disc settles on the bottom row", game.drop(0, ConnectFour.PLAYER) == ConnectFour.ROWS - 1)
	_check("the next disc stacks on top", game.drop(0, ConnectFour.PLAYER) == ConnectFour.ROWS - 2)

	var vertical := ConnectFour.new()
	for _drop in ConnectFour.CONNECT:
		vertical.drop(2, ConnectFour.PLAYER)
	_check("four stacked discs win vertically", vertical.winner() == ConnectFour.PLAYER)

	var horizontal := ConnectFour.new()
	for col in ConnectFour.CONNECT:
		horizontal.drop(col, ConnectFour.PLAYER)
	_check("four discs in a row win horizontally", horizontal.winner() == ConnectFour.PLAYER)

	var diagonal := _staircase_win()
	_check("four discs on a diagonal win", diagonal.winner() == ConnectFour.PLAYER)

	var full := ConnectFour.new()
	for col in ConnectFour.COLS:
		for row in ConnectFour.ROWS:
			full.drop(col, ConnectFour.PLAYER if (col + row) % 2 == 0 else ConnectFour.RIVAL)
	_check("a filled board reports itself full", full.is_full() and not full.can_drop(0))


func _staircase_win() -> ConnectFour:
	# Player discs at (5,0),(4,1),(3,2),(2,3) — a diagonal — over rival filler.
	var game := ConnectFour.new()
	game.drop(0, ConnectFour.PLAYER)
	for _pad in 1:
		game.drop(1, ConnectFour.RIVAL)
	game.drop(1, ConnectFour.PLAYER)
	for _pad in 2:
		game.drop(2, ConnectFour.RIVAL)
	game.drop(2, ConnectFour.PLAYER)
	for _pad in 3:
		game.drop(3, ConnectFour.RIVAL)
	game.drop(3, ConnectFour.PLAYER)
	return game


func _test_loris_takes_or_blocks_the_winning_move() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20240601

	var can_win := ConnectFour.new()
	for _drop in 3:
		can_win.drop(2, ConnectFour.RIVAL)
	_check("Loris takes an immediate win", can_win.choose_ai_move(rng) == 2)

	var must_block := ConnectFour.new()
	for col in 3:
		must_block.drop(col, ConnectFour.PLAYER)
	_check("Loris blocks the player's immediate win", must_block.choose_ai_move(rng) == 3)


func _test_the_minigame_reuses_the_narration_base() -> void:
	var narrated = load("res://scripts/core/narrated_scene.gd")
	_check("the creature fights build on the shared NarratedScene",
		load("res://scripts/combat/combat_scene.gd").get_base_script() == narrated)
	_check("the Flush 4 minigame reuses the same NarratedScene",
		load("res://scripts/minigame/connect_four_scene.gd").get_base_script() == narrated)


func _test_map_music_loops_across_the_world() -> void:
	var settings := FileAccess.get_file_as_string("res://project.godot")
	_check("the soundtrack is an autoload so it survives scene changes",
		settings.contains("Music=\"*res://scripts/autoload/music.gd\""))
	var map: AudioStream = load("res://assets/music_map.mp3")
	var battle: AudioStream = load("res://assets/music_battle.mp3")
	_check("both the map and battle themes are real audio over eight seconds long",
		map is AudioStreamMP3 and map.get_length() > 8.0
		and battle is AudioStreamMP3 and battle.get_length() > 8.0)
	var music = load("res://scripts/autoload/music.gd").new()
	var looped = music._looping(map)
	_check("the autoload sets a theme to loop", looped.loop)
	music.free()
	var combat := FileAccess.get_file_as_string("res://scripts/combat/combat_scene.gd")
	_check("the creature fights swap to the battle theme and restore the map theme",
		combat.contains("Music.play_battle()") and combat.contains("Music.play_map()"))


func _test_bedroom_holds_desis_chair() -> void:
	var bedroom := FileAccess.get_file_as_string("res://scenes/world/bedroom.tscn")
	_check("the bedroom contains Desi's clothes chair as a trash piece",
		bedroom.contains("scenes/quest/clothes_chair.tscn") and bedroom.contains("piece_id = \"bedroom_4\""))


# --- grid world ----------------------------------------------------------------

func _test_world_uses_tilemap_walls() -> void:
	for path in ["res://scenes/world/house.tscn", "res://scenes/world/garden.tscn",
			"res://scenes/world/bedroom.tscn", "res://scenes/world/basement.tscn"]:
		var text := FileAccess.get_file_as_string(path)
		_check(path + " builds walls from a TileMapLayer", text.contains("type=\"TileMapLayer\""))
		_check(path + " dropped the hardcoded wall rectangles",
			not text.contains("WallHorizontal") and not text.contains("FenceHorizontal"))
		_check(path + " wires the WorldGrid occupancy service", text.contains("world_grid"))


func _test_world_tileset_has_physics() -> void:
	var tileset: TileSet = load("res://assets/world_tileset.tres")
	_check("the world tileset loads", tileset != null)
	_check("solid tiles carry a physics layer", tileset.get_physics_layers_count() >= 1)


const DOOR_LEFT := Vector2i(7, 0)
const DOOR_RIGHT := Vector2i(8, 0)
const DOOR_SMALL := Vector2i(9, 0)


func _test_doors_are_walkable_wall_openings() -> void:
	var tileset: TileSet = load("res://assets/world_tileset.tres")
	var source := tileset.get_source(0) as TileSetAtlasSource
	_check("door tiles exist in the atlas", source.has_tile(DOOR_LEFT)
		and source.has_tile(DOOR_RIGHT) and source.has_tile(DOOR_SMALL))
	_check("door tiles are walkable openings (no collision)",
		source.get_tile_data(DOOR_LEFT, 0).get_collision_polygons_count(0) == 0
		and source.get_tile_data(DOOR_SMALL, 0).get_collision_polygons_count(0) == 0)
	var house := _walls_of("res://scenes/world/house.tscn")
	var garden := _walls_of("res://scenes/world/garden.tscn")
	var bedroom := _walls_of("res://scenes/world/bedroom.tscn")
	var basement := _walls_of("res://scenes/world/basement.tscn")
	_check("the house bottom wall holds the garden doorway",
		house.get_cell_atlas_coords(Vector2i(2, 10)) == DOOR_LEFT
		and house.get_cell_atlas_coords(Vector2i(3, 10)) == DOOR_RIGHT)
	_check("the house left wall holds the small bedroom doorway",
		house.get_cell_atlas_coords(Vector2i(0, 9)) == DOOR_SMALL)
	_check("the house bottom wall holds the small basement doorway",
		house.get_cell_atlas_coords(Vector2i(16, 10)) == DOOR_SMALL)
	_check("the garden north edge is the house wall with its doorway",
		garden.get_cell_atlas_coords(Vector2i(0, 0)) == Vector2i.ZERO
		and garden.get_cell_atlas_coords(Vector2i(9, 0)) == DOOR_LEFT
		and garden.get_cell_atlas_coords(Vector2i(10, 0)) == DOOR_RIGHT)
	_check("the bedroom right wall holds the doorway back to the house",
		bedroom.get_cell_atlas_coords(Vector2i(19, 9)) == DOOR_SMALL)
	_check("the basement top wall holds the doorway back up to the house",
		basement.get_cell_atlas_coords(Vector2i(16, 0)) == DOOR_SMALL)
	house.free()
	garden.free()
	bedroom.free()
	basement.free()


func _walls_of(scene_path: String) -> TileMapLayer:
	var state := (load(scene_path) as PackedScene).get_state()
	for node in state.get_node_count():
		if String(state.get_node_name(node)) != "Walls":
			continue
		var layer := TileMapLayer.new()
		for property in state.get_node_property_count(node):
			layer.set(state.get_node_property_name(node, property),
				state.get_node_property_value(node, property))
		return layer
	return null


func _test_world_grid_maps_cells_and_footprints() -> void:
	var grid = load("res://scripts/world/world_grid.gd").new()
	_check("a pixel maps to its 16px cell", grid.to_cell(Vector2(40, 20)) == Vector2i(2, 1))
	_check("a cell maps back to its top-left pixel", grid.to_world(Vector2i(2, 1)) == Vector2(32, 16))
	var counter: Texture2D = load("res://assets/kitchen_counter.png")
	_check("a 48x28 sprite needs a 3x2 footprint", WorldGrid.footprint_of(counter) == Vector2i(3, 2))
	grid.free()


func _test_world_grid_tracks_occupancy() -> void:
	var grid = load("res://scripts/world/world_grid.gd").new()
	_check("an empty cell starts free", grid.is_free(Vector2i(5, 5), Vector2i(1, 1)))
	grid.register(Vector2i(5, 5), Vector2i(2, 1))
	_check("a registered cell is no longer free", not grid.is_free(Vector2i(5, 5), Vector2i(1, 1)))
	_check("an overlapping placement is blocked", not grid.is_free(Vector2i(6, 5), Vector2i(2, 2)))
	_check("a clear neighbour stays free", grid.is_free(Vector2i(5, 6), Vector2i(1, 1)))
	grid.release(Vector2i(5, 5), Vector2i(2, 1))
	_check("releasing frees the cells again", grid.is_free(Vector2i(5, 5), Vector2i(2, 1)))
	grid.free()


func _test_wall_objects_are_inspectable_fixtures() -> void:
	var house := FileAccess.get_file_as_string("res://scenes/world/house.tscn")
	_check("the window/portrait are inspectable wall fixtures",
		house.contains("scenes/world/wall_fixture.tscn"))
	var placeable := FileAccess.get_file_as_string("res://scenes/world/placeable_item.tscn")
	_check("furniture reuses the shared InteractableArea component",
		placeable.contains("scripts/world/interactable_area.gd"))


func _test_trash_pieces_block_their_tile() -> void:
	var piece := FileAccess.get_file_as_string("res://scenes/quest/trash_piece.tscn")
	_check("a trash piece has a collision body so it blocks its tile",
		piece.contains("name=\"Collision\""))


func _test_pickup_targets_the_nearest_pickable() -> void:
	var manager = load("res://scripts/autoload/interaction_manager.gd").new()
	get_root().add_child(manager)
	var player := Node2D.new()
	player.add_to_group("player")
	get_root().add_child(player)
	var inspect_only := _InspectOnly.new()
	inspect_only.global_position = Vector2(6, 0)
	get_root().add_child(inspect_only)
	var pickable := _Pickable.new()
	pickable.global_position = Vector2(24, 0)
	get_root().add_child(pickable)
	manager.register(inspect_only)
	manager.register(pickable)
	_check("interact targets the closest interactable",
		manager._nearest_interactable() == inspect_only)
	_check("pickup skips the closer non-pickable and finds the pickable one",
		manager._nearest_interactable(true) == pickable)
	manager.free()
	player.free()
	inspect_only.free()
	pickable.free()


func _test_mouse_has_a_walk_spritesheet() -> void:
	var sheet: Texture2D = load("res://assets/mouse_spritesheet.png")
	_check("the mouse has a 4-direction walk spritesheet (4 rows x 4 frames)",
		sheet.get_width() == FRAME_WIDTH * 4 and sheet.get_height() == FRAME_HEIGHT * 4)


func _test_cat_has_a_walk_spritesheet() -> void:
	var sheet: Texture2D = load("res://assets/cat_spritesheet.png")
	_check("Baby the cat has a 4-direction walk spritesheet (4 rows x 4 frames)",
		sheet.get_width() == FRAME_WIDTH * 4 and sheet.get_height() == FRAME_HEIGHT * 4)


# --- inventory -----------------------------------------------------------------

func _test_inventory_marks_quest_items() -> void:
	var inventory = load("res://scripts/autoload/inventory.gd").new()
	inventory.add_item("Trash Bag", "A fragrant bag of trash.", null, true)
	inventory.add_item("Cozy Rug", "It ties the room together.", null)
	_check("a quest item is flagged so it shows a star", inventory.items[0]["quest"] == true)
	_check("a normal item is not flagged as a quest item", inventory.items[1]["quest"] == false)
	inventory.free()


func _test_inventory_removes_delivered_items() -> void:
	var inventory = load("res://scripts/autoload/inventory.gd").new()
	inventory.add_item("Trash Bag", "A fragrant bag of trash.", null, true)
	inventory.remove_item("Trash Bag")
	_check("delivering the bag removes it from the inventory", inventory.items.is_empty())
	inventory.free()


# --- fonts and theme -----------------------------------------------------------

func _test_ui_font_is_a_crisp_bitmap() -> void:
	var theme: Theme = load("res://assets/ui_theme.tres")
	var font: Font = theme.default_font
	var size: int = theme.default_font_size
	_check("the UI uses the bitmap pixel font", font.get_font_name() == "font")
	var width: float = font.get_string_size("AAAA", HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	_check("the font renders 1:1 at its native size (stays crisp)", is_equal_approx(width, 24.0))
	_check("the unreadable tiny font is gone", not FileAccess.file_exists("res://assets/font_small.fnt"))


func _test_theme_gives_popups_a_background() -> void:
	var theme: Theme = load("res://assets/ui_theme.tres")
	var panel := theme.get_stylebox("panel", "Panel") as StyleBoxFlat
	_check("popups have an opaque panel background", panel != null and panel.bg_color.a > 0.9)
	_check("buttons keep a visible style", theme.get_stylebox("normal", "Button") != null)


func _test_theme_highlights_the_focused_button() -> void:
	var theme: Theme = load("res://assets/ui_theme.tres")
	var focus := theme.get_stylebox("focus", "Button") as StyleBoxFlat
	_check("the keyboard-selected button shows a bright border",
		focus != null and focus.border_color.a > 0.9 and focus.border_width_top > 0)


# --- item popup ----------------------------------------------------------------

func _test_item_action_menu_opens_with_choices() -> void:
	var menu = load("res://scripts/ui/item_action_menu.gd").new()
	get_root().add_child(menu)
	await process_frame
	menu.open(false)
	_check("the action menu shows itself when opened", menu.visible)
	_check("an ordinary item starts on Place", menu.chosen() == ItemActionMenu.Action.PLACE)
	_check("opening highlights the first option", _first_action_highlighted(menu))
	menu.open(false)
	_check("reopening leaves no stale rows", menu.get_child(0).get_child_count() == 3)
	_check("reopening still highlights the first option", _first_action_highlighted(menu))
	menu.open(true)
	_check("a quest item offers only Cancel", menu.chosen() == ItemActionMenu.Action.CANCEL)
	menu.free()


func _first_action_highlighted(menu) -> bool:
	var first: Label = menu.get_child(0).get_child(0)
	return first.get_theme_color("font_color") == ItemActionMenu.CURSOR_COLOR


func _test_dialogue_advances_through_its_lines() -> void:
	var box = load("res://scenes/ui/dialogue_box.tscn").instantiate()
	get_root().add_child(box)
	await process_frame
	var message := box.get_node("Panel/MessageLabel") as Label
	box.open_lines("Desi", null, ["This house is a pigsty!", "Grab a bag and clean up!"])
	_check("a multi-line popup opens on its first line", message.text == "This house is a pigsty!")
	box.advance()
	_check("the primary button reveals the next line", message.text == "Grab a bag and clean up!")
	_check("the popup stays open while lines remain", box.is_open())
	box.advance()
	_check("the primary button closes the popup after the last line", not box.is_open())
	box.open("Roberto", null, "I can't pick up this.")
	_check("a single-line popup opens", box.is_open() and message.text == "I can't pick up this.")
	box.advance()
	_check("the primary button closes a single-line popup", not box.is_open())
	box.free()


func _test_item_popup_reads_clearly() -> void:
	var popup = load("res://scenes/ui/item_popup.tscn").instantiate()
	get_root().add_child(popup)
	await process_frame
	var label := popup.get_node("Panel/DescriptionLabel") as Label
	popup.show_item("Kitchen Counter",
		"Where culinary dreams meet last night's unwashed dishes.",
		load("res://assets/kitchen_counter.png"))
	for _frame in 5:
		await process_frame
	_check("the description uses the main font, not a tiny one",
		label.get_theme_font("font").get_font_name() == "font")
	_check("a normal description keeps the native font size",
		label.get_theme_font_size("font_size") == 7)
	_check("the popup dropped its scroll container",
		popup.get_node_or_null("Panel/DescriptionScroll") == null)
	popup.free()


func _test_item_popup_fits_text_without_scrolling() -> void:
	var popup = load("res://scenes/ui/item_popup.tscn").instantiate()
	get_root().add_child(popup)
	await process_frame
	var label := popup.get_node("Panel/DescriptionLabel") as Label
	popup.show_item("Chair", "This chair has seen more laundry than the washing machine " +
		"and it keeps every sweater warm for weeks on end no matter the season.", null)
	var shrunk: int = label.get_theme_font_size("font_size")
	_check("a long description shrinks the font to fit the box",
		shrunk < 7 and shrunk >= TextFit.MIN_FONT_SIZE and _text_height(label, shrunk) <= label.size.y)
	var essay := ""
	for _sentence in 40:
		essay += "endless rambling words about furniture "
	popup.show_item("Chair", essay, null)
	var capped: int = label.get_theme_font_size("font_size")
	_check("the font never shrinks below the readable minimum", capped == TextFit.MIN_FONT_SIZE)
	_check("past the limit the text is cut short with an ellipsis",
		label.text.ends_with(TextFit.ELLIPSIS) and _text_height(label, capped) <= label.size.y)
	popup.free()


func _text_height(label: Label, font_size: int) -> float:
	return label.get_theme_font("font").get_multiline_string_size(
		label.text, HORIZONTAL_ALIGNMENT_LEFT, label.size.x, font_size).y
