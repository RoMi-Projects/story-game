extends Panel
class_name ItemActionMenu
## The little pop-up that appears over a selected bag item: Place / Trash / Cancel
## for ordinary items, just Cancel for quest items (so the quest can't be broken).
## Owns its own cursor; the game menu drives it and reads back the chosen action.

enum Action { PLACE, TRASH, CANCEL }

const NORMAL_COLOR := Color.WHITE
const CURSOR_COLOR := Color(0.84, 0.7, 0.38, 1)

var _actions: Array[Action] = []
var _cursor := 0
var _rows: VBoxContainer


func _ready() -> void:
	_rows = VBoxContainer.new()
	_rows.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rows.offset_left = 4
	_rows.offset_top = 3
	add_child(_rows)
	hide()


func open(is_quest_item: bool) -> void:
	if is_quest_item:
		_actions = [Action.CANCEL]
	else:
		_actions = [Action.PLACE, Action.TRASH, Action.CANCEL]
	_cursor = 0
	_rebuild()
	show()


func move(delta: int) -> void:
	_cursor = clampi(_cursor + delta, 0, _actions.size() - 1)
	_paint_cursor()


func chosen() -> Action:
	return _actions[_cursor]


func _rebuild() -> void:
	# Free the old rows now (not deferred) so the fresh first option, not a
	# lingering stale one, is the row the cursor highlights.
	for row in _rows.get_children():
		row.free()
	for action in _actions:
		var label := Label.new()
		label.text = _label_for(action)
		_rows.add_child(label)
	_paint_cursor()


func _paint_cursor() -> void:
	for i in _rows.get_child_count():
		var label: Label = _rows.get_child(i)
		label.add_theme_color_override("font_color", CURSOR_COLOR if i == _cursor else NORMAL_COLOR)


func _label_for(action: Action) -> String:
	match action:
		Action.PLACE:
			return "Place into the world"
		Action.TRASH:
			return "Trash"
		_:
			return "Cancel"
