extends InteractiveCharacter
## Baby, the garden cat. She wanders the garden like the other creatures and stops
## to eye the player when they come near. Interact with her normally and she just
## meows, crossly. Interact while you're carrying the trash bag and she turns the
## encounter into a fight (see `cat_combat.gd`). Movement, wandering, interaction
## registration and dialogue all come from `InteractiveCharacter`.

const COMBAT_SCENE := "res://scenes/combat/cat_combat.tscn"
const ANGRY := preload("res://assets/cat_angry.png")
const SPEAKER := "Baby"
const HOP_SECONDS := 0.5
const HOP_DISTANCE := 20.0
const HOP_HEIGHT := 8.0

var _engaged := false
var _hopping := false


func _ready() -> void:
	super()
	add_to_group("cat")
	_pick_new_target()


func _physics_process(delta: float) -> void:
	if _engaged or _hopping or player_in_range():
		stop_walking()
		return
	wander(delta)


## Called by a mouse trap the cat walked into: she gracefully jumps it, landing
## on the far side, and never sets it off.
func hop_over(obstacle: Vector2) -> void:
	if _hopping:
		return
	_hopping = true
	var through := (obstacle - global_position).normalized()
	if through == Vector2.ZERO:
		through = Vector2.DOWN
	var jump := create_tween()
	jump.tween_property(self, "global_position", obstacle + through * HOP_DISTANCE, HOP_SECONDS)
	var arc := create_tween()
	arc.tween_property(_sprite, "position:y", _sprite.position.y - HOP_HEIGHT, HOP_SECONDS / 2)
	arc.tween_property(_sprite, "position:y", _sprite.position.y, HOP_SECONDS / 2)
	await jump.finished
	_hopping = false


func on_primary() -> void:
	if QuestManager.is_carrying():
		_start_combat()
	else:
		_say(ANGRY, "Meow.")


func _start_combat() -> void:
	_engaged = true
	stop_walking()
	var player := get_tree().get_first_node_in_group("player")
	if player != null:
		# Remember where the player stood so the garden restores them afterwards.
		GameState.set_spawn(player.global_position)
	get_tree().change_scene_to_file.call_deferred(COMBAT_SCENE)


func _speaker() -> String:
	return SPEAKER
