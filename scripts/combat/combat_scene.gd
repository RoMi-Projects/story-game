extends Control
class_name CombatScene
## Shared scaffolding for a one-action creature encounter: seeding the dice,
## narrating lines the player advances with the interact button, locking the
## action menu while a turn plays out, and the routes back to the garden
## (win / escape) or home to the house (a loss). Concrete encounters — the mouse,
## the cat — wire their own buttons and outcomes on top. Both keep a
## `MessagePanel/Message` label and a `MenuPanel` so this base can drive them.
## The menu is keyboard-driven: arrows move the focus, interact presses.

signal _advanced

const GARDEN := "res://scenes/world/garden.tscn"
const HOUSE := "res://scenes/world/house.tscn"
const HOUSE_SPAWN := Vector2(48, 142)

@onready var _message: Label = $MessagePanel/Message
@onready var _menu: Panel = $MenuPanel

var _rng := RandomNumberGenerator.new()
var _busy := false
var _awaiting_advance := false
var _continue_prompt: Label


func _ready() -> void:
	_rng.randomize()
	_continue_prompt = _build_continue_prompt()
	_focus_menu.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo() or not event.is_action_pressed("interact"):
		return
	get_viewport().set_input_as_handled()
	if _awaiting_advance:
		_awaiting_advance = false
		_advanced.emit()
	else:
		_press_focused_button()


func _take_player_turn(action: Callable) -> void:
	if _busy:
		return
	_busy = true
	_menu.visible = false
	await action.call()


func _announce(text: String) -> void:
	_message.text = text
	_continue_prompt.visible = true
	_awaiting_advance = true
	await _advanced
	_continue_prompt.visible = false


# Space and Enter press the focused button natively (`ui_accept`); this routes the
# remaining interact key (E) the same way, and recovers a lost focus.
func _press_focused_button() -> void:
	if not _menu.visible:
		return
	var focused := get_viewport().gui_get_focus_owner()
	if focused is BaseButton:
		focused.pressed.emit()
	else:
		_focus_menu()


func _focus_menu() -> void:
	for child in _menu.get_children():
		if child is Button and child.visible:
			child.grab_focus()
			return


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


func _lose_bag() -> void:
	Inventory.remove_item(QuestManager.TRASH_ITEM)
	QuestManager.drop_bag()


func _return_to_garden() -> void:
	get_tree().change_scene_to_file.call_deferred(GARDEN)


func _retreat_to_house(enemy: String) -> void:
	GameState.flag_loss(enemy)
	GameState.set_spawn(HOUSE_SPAWN)
	get_tree().change_scene_to_file.call_deferred(HOUSE)
