extends Area2D
## A doorway the player cannot pass yet. The door art is a solid closed-door wall
## tile, so the player bumps into it; this trigger sits on the floor in front of
## the door and shows a one-line message instead of changing scene, mirroring the
## way Door registers a body but stopping short of the transition.

@export_multiline var message := ""
# Tiles the trigger spans, sized just like Door's opening.
@export var opening := Vector2i(1, 1)

var _dialogue_box: Node = null

@onready var _shape: CollisionShape2D = $Shape


func _ready() -> void:
	_size_to_opening()
	body_entered.connect(_on_body_entered)


func _size_to_opening() -> void:
	var rect := RectangleShape2D.new()
	rect.size = Vector2(opening) * WorldGrid.TILE - Vector2(2, 2)
	_shape.shape = rect


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return
	var dialogue := _dialogue()
	if dialogue != null and not dialogue.is_open():
		dialogue.open("Roberto", null, message)


func _dialogue() -> Node:
	if _dialogue_box == null:
		_dialogue_box = get_tree().get_first_node_in_group("dialogue_box")
	return _dialogue_box
