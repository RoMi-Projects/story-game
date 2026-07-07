extends NarratedScene
class_name CombatScene
## A one-action creature encounter built on `NarratedScene`. On top of the shared
## narration it adds the keyboard-driven action menu (arrows move focus, interact
## presses), the lock while a turn plays out, and the routes back to the garden
## (win / escape) or home to the house (a loss, via `GameState.send_home()`).
## Concrete encounters — the mouse, the cat, the ghost — wire their own buttons and
## outcomes. Each keeps a `MessagePanel/Message` label and a `MenuPanel`.

const GARDEN := "res://scenes/world/garden.tscn"

@onready var _menu: Panel = $MenuPanel

var _busy := false


func _ready() -> void:
	super()
	Music.play_battle()
	_focus_menu.call_deferred()


# Whatever the outcome — win, escape or a loss — leaving the fight returns to a
# world scene, so restore the map theme as the fight scene is freed.
func _exit_tree() -> void:
	if is_instance_valid(Music):
		Music.play_map()


func _on_interact() -> void:
	_press_focused_button()


func _take_player_turn(action: Callable) -> void:
	if _busy:
		return
	_busy = true
	_menu.visible = false
	await action.call()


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
