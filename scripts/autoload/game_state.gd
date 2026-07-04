extends Node
## Carries small bits of state across area (scene) changes.
##
## A door sets the spawn for the next scene; the player reads and clears it on
## `_ready`. If none is set (e.g. first launch), the player keeps the position
## placed in the scene. It also tracks the creatures that are currently gone —
## suppressed for this visit (they return once the player has been home) or
## trapped for good — and which creature, if any, just beat the player, so Desi
## can react to the right culprit. `send_home()` is the one defeat route every
## loss (combat or mouse trap) takes back to the living room.

const HOUSE := "res://scenes/world/house.tscn"
const HOUSE_SPAWN := Vector2(200, 96)

var _spawn := Vector2.ZERO
var _has_spawn := false

var _suppressed := {}
var _trapped := {}
var _loss_enemy := ""
var _placed_traps := {}


func set_spawn(position: Vector2) -> void:
	_spawn = position
	_has_spawn = true


func has_spawn() -> bool:
	return _has_spawn


func take_spawn() -> Vector2:
	_has_spawn = false
	return _spawn


func is_active(creature: String) -> bool:
	return not _suppressed.has(creature) and not _trapped.has(creature)


## The creature stays away until the player has been home (`activate_all`).
func suppress(creature: String) -> void:
	_suppressed[creature] = true


## A trapped creature never comes back (the mouse caught by a mouse trap).
func flag_trapped(creature: String) -> void:
	_trapped[creature] = true


## Coming home wipes the per-visit suppressions; trapped creatures stay gone.
func activate_all() -> void:
	_suppressed.clear()


func flag_loss(enemy: String) -> void:
	_loss_enemy = enemy


## Returns the creature that last beat the player ("mouse" / "cat" / ...), then
## clears it. An empty string means there is no unread loss.
func take_loss() -> String:
	var enemy := _loss_enemy
	_loss_enemy = ""
	return enemy


## The cells holding player-placed mouse traps, per scene, so a placed trap is
## still there when the player walks back into the area.
func placed_trap_cells(scene_path: String) -> Array:
	return _placed_traps.get(scene_path, {}).keys()


func record_trap(scene_path: String, cell: Vector2i) -> void:
	if not _placed_traps.has(scene_path):
		_placed_traps[scene_path] = {}
	_placed_traps[scene_path][cell] = true


func forget_trap(scene_path: String, cell: Vector2i) -> void:
	if _placed_traps.has(scene_path):
		_placed_traps[scene_path].erase(cell)


## The shared defeat route: remember the culprit for Desi and wake up back in
## the living room, on the free cell just left of the sofa.
func send_home(enemy: String) -> void:
	flag_loss(enemy)
	set_spawn(HOUSE_SPAWN)
	get_tree().change_scene_to_file.call_deferred(HOUSE)
