extends Node

const HOUSE_PATH := "res://scenes/world/house.tscn"
const TRAP := "Mouse Trap"

var _step := 0
var _wait := 0

func _physics_process(_delta: float) -> void:
	_wait += 1
	var scene := get_tree().current_scene
	if scene == null:
		return
	match _step:
		0:
			if scene.name == "House" and _wait > 10:
				_setup(scene)
		1:
			_press_then_expect("pickup",
				func(): return _traps() == 1 and not Inventory.has_item(TRAP),
				"F places the carried trap")
		2:
			_press_then_expect("pickup",
				func(): return _traps() == 0 and Inventory.has_item(TRAP),
				"F picks the placed trap back up")
		3:
			_press_then_expect("pickup",
				func(): return _traps() == 1,
				"the same trap can be placed again")
		4:
			_press_then_expect("interact",
				func(): return _traps() == 0 and Inventory.has_item(TRAP),
				"Space picks it up too")
		5:
			_press_then_expect("pickup",
				func(): return _traps() == 1,
				"placed once more for the snap test")
		6:
			if _wait == 5:
				QuestManager.accept()
				QuestManager.take_bag()
				QuestManager.collect_piece("probe_piece")
				var trap = get_tree().get_first_node_in_group("mouse_trap")
				_player().global_position = trap.global_position + Vector2(0, -7)
			if _wait > 20:
				_step = 7
				_wait = 0
		7:
			if scene.name == "House" and _player() != null \
					and _player().global_position.distance_to(Vector2(200, 96)) < 2.0:
				if GameState.placed_trap_cells(HOUSE_PATH).is_empty() and _traps() == 0 \
						and QuestManager.pieces_collected() == 0:
					print("PROBE snap destroyed the trap and cleared the store")
					print("PROBE ALL OK")
					get_tree().quit(0)
				else:
					_fail("snap left the trap or the store behind")
			elif _wait > 400:
				_fail("the snap never sent the player home")

func _setup(scene: Node) -> void:
	scene.get_node("Desi").queue_free()
	Inventory.add_item(TRAP, "probe", null)
	_player().global_position = Vector2(160, 120)
	_player().face_towards(Vector2.DOWN)
	_step = 1
	_wait = 0

func _press_then_expect(action: String, passed: Callable, label: String) -> void:
	if _wait == 5:
		_press(action)
	if _wait > 30:
		if passed.call():
			print("PROBE ok: ", label)
			_step += 1
			_wait = 0
		else:
			_fail(label)

func _press(action: String) -> void:
	_send(action, true)
	_release_later(action)

func _release_later(action: String) -> void:
	await get_tree().process_frame
	_send(action, false)

func _send(action: String, pressed: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = pressed
	Input.parse_input_event(event)

func _traps() -> int:
	return get_tree().get_nodes_in_group("mouse_trap").filter(
		func(trap): return is_instance_valid(trap)).size()

func _player() -> Node2D:
	return get_tree().get_first_node_in_group("player")

func _fail(label: String) -> void:
	print("PROBE FAIL at step ", _step, ": ", label,
		" | traps=", _traps(), " has_item=", Inventory.has_item(TRAP))
	var player = _player()
	if player != null:
		var grid = WorldGrid.of(player)
		var target = grid.to_cell(player.feet_position() + player.facing_vector() * 16)
		print("PROBE dbg: target=", target, " free=", grid.is_free(target, Vector2i.ONE),
			" pickup_target=", InteractionManager.has_pickup_target(),
			" frozen=", player.frozen, " pos=", player.global_position)
		print("PROBE dbg2: in_range=", InteractionManager._in_range,
			" nearest_pick=", InteractionManager._nearest_interactable(true))
		var trap = get_tree().get_first_node_in_group("mouse_trap")
		if trap != null:
			print("PROBE dbg3: pickable=", trap.pickable, " can=", trap.can_pick_up())
			trap.on_secondary()
			print("PROBE dbg3: after on_secondary has_item=", Inventory.has_item(TRAP))
	get_tree().quit(1)
