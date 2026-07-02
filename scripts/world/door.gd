extends Area2D
## Walking into this door loads another area and places the player at a spawn.
## The door art is a doorway tile baked into the wall; this node is only the
## trigger, sized to the tiles the opening spans.

@export_file("*.tscn") var target_scene := ""
@export var target_spawn := Vector2.ZERO
# Tiles the doorway spans (2x1 for the wide garden door, 1x1 for the bedroom).
@export var opening := Vector2i(2, 1)

var _triggered := false

@onready var _shape: CollisionShape2D = $Shape


func _ready() -> void:
	_size_to_opening()
	body_entered.connect(_on_body_entered)


func _size_to_opening() -> void:
	var rect := RectangleShape2D.new()
	rect.size = Vector2(opening) * WorldGrid.TILE - Vector2(2, 2)
	_shape.shape = rect


func _on_body_entered(body: Node2D) -> void:
	if _triggered or not body.is_in_group("player"):
		return
	_triggered = true
	GameState.set_spawn(target_spawn)
	# Scene changes can't run during the physics callback that fires this signal.
	get_tree().change_scene_to_file.call_deferred(target_scene)
