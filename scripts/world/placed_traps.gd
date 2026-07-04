extends Node2D
## Keeps the player-placed mouse traps of one scene alive across area changes.
## On ready it respawns this scene's placed traps from `GameState`; `place()`
## drops a new trap on a cell and records it; `forget()` clears a cell when its
## trap is picked back up or disappears with a caught mouse.

const TRAP_SCENE := preload("res://scenes/world/mouse_trap.tscn")


func _ready() -> void:
	add_to_group("placed_traps")
	for cell in GameState.placed_trap_cells(_scene_path()):
		_spawn(cell)


## Drops a trap on `cell` and remembers it. Returns false when the cell already
## holds a trap, so the caller keeps the inventory item.
func place(cell: Vector2i) -> bool:
	if _trap_at(cell) != null:
		return false
	GameState.record_trap(_scene_path(), cell)
	_spawn(cell)
	return true


func forget(cell: Vector2i) -> void:
	GameState.forget_trap(_scene_path(), cell)


func _spawn(cell: Vector2i) -> void:
	var trap := TRAP_SCENE.instantiate()
	trap.cell = cell
	trap.pickable = true
	add_child(trap)


func _trap_at(cell: Vector2i) -> Node:
	for trap in get_tree().get_nodes_in_group("mouse_trap"):
		if trap.cell == cell:
			return trap
	return null


func _scene_path() -> String:
	return get_tree().current_scene.scene_file_path
