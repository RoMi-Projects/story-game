extends Character
class_name HuntingCharacter
## A wandering creature that hunts the player: it strolls its roam box until the
## player comes inside `detect_range`, chases them, and on touch saves the
## player's spot and swaps to its combat scene. The garden mouse and the basement
## ghost both extend this; a subclass decides *whether* it may hunt at all
## (`_may_hunt()`, e.g. suppressed after a fight) and can add its own movement
## constraints on top.

@export_file("*.tscn") var combat_scene := ""
@export var detect_range := 70.0
@export var touch_range := 10.0

var _engaged := false


func _ready() -> void:
	if not _may_hunt():
		queue_free()
		return
	_pick_new_target()


func _physics_process(delta: float) -> void:
	if _engaged:
		return
	var player := get_tree().get_first_node_in_group("player")
	if player == null:
		wander(delta)
		return
	var to_player: Vector2 = player.global_position - global_position
	if to_player.length() <= touch_range:
		_start_combat(player)
	elif to_player.length() <= detect_range:
		walk(to_player.normalized(), delta)
	else:
		wander(delta)


func _may_hunt() -> bool:
	return true


func _start_combat(player: Node) -> void:
	_engaged = true
	stop_walking()
	# Remember where the player stood so the area restores them after the fight.
	GameState.set_spawn(player.global_position)
	get_tree().change_scene_to_file.call_deferred(combat_scene)
