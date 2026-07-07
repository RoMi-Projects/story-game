extends Control
class_name NarratedScene
## Shared scaffolding for a full-screen scene that narrates lines the player
## advances with the interact button: a seeded RNG, a `MessagePanel/Message` label,
## the blinking `>` continue prompt, and the route back to a world scene. The
## creature fights (`CombatScene`) and the Connect Four minigame both build on this;
## each supplies its own interactive body by overriding `_on_interact()`.

signal _advanced

@onready var _message: Label = $MessagePanel/Message

var _rng := RandomNumberGenerator.new()
var _awaiting_advance := false
var _continue_prompt: Label


func _ready() -> void:
	_rng.randomize()
	_continue_prompt = _build_continue_prompt()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo() or not event.is_action_pressed("interact"):
		return
	get_viewport().set_input_as_handled()
	if _awaiting_advance:
		_awaiting_advance = false
		_advanced.emit()
	else:
		_on_interact()


## The interact button when no line is waiting to be advanced. Subclasses act here.
func _on_interact() -> void:
	pass


func _announce(text: String) -> void:
	_message.text = text
	_continue_prompt.visible = true
	_awaiting_advance = true
	await _advanced
	_continue_prompt.visible = false


func _return_to(scene_path: String) -> void:
	get_tree().change_scene_to_file.call_deferred(scene_path)


func _build_continue_prompt() -> Label:
	var prompt := Label.new()
	prompt.text = ">"
	prompt.visible = false
	var panel: Panel = $MessagePanel
	panel.add_child(prompt)
	prompt.position = panel.size - Vector2(12.0, 14.0)
	_blink(prompt)
	return prompt


func _blink(prompt: Label) -> void:
	var tween := prompt.create_tween().set_loops()
	tween.tween_property(prompt, "modulate:a", 0.15, 0.35)
	tween.tween_property(prompt, "modulate:a", 1.0, 0.35)
