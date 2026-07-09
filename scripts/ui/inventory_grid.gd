extends GridContainer
class_name InventoryGrid
## A grid of square slots showing the bag's contents (one texture per item, a ⭐
## badge on quest items). Owns the selection cursor; the menu drives it with
## `move_cursor()` and reads back `selected_index()`. Rebuilds on inventory change.

const COLUMNS := 5
const ROWS := 3
const SLOT_COUNT := COLUMNS * ROWS
const SLOT_SIZE := Vector2(22, 22)
const STAR := preload("res://assets/star.png")

const FRAME_COLOR := Color(0.16, 0.15, 0.2, 1)
const CURSOR_COLOR := Color(0.84, 0.7, 0.38, 1)

var _slots: Array[Panel] = []
var _cursor := 0
# The yellow cursor only shows while the grid has focus; on the tab bar it hides.
var _cursor_active := false


func _ready() -> void:
	columns = COLUMNS
	add_theme_constant_override("h_separation", 2)
	add_theme_constant_override("v_separation", 2)
	_build_slots()
	Inventory.changed.connect(refresh)
	refresh()


## Move the cursor by a grid delta. Returns false when the move would leave the
## grid past the top edge, so the caller can hand focus back to the tab bar.
func move_cursor(delta: Vector2i) -> bool:
	var col := _cursor % COLUMNS + delta.x
	var row := _cursor / COLUMNS + delta.y
	if row < 0:
		return false
	if col < 0 or col >= COLUMNS or row >= ROWS:
		return true
	_cursor = row * COLUMNS + col
	_paint_cursor()
	return true


## Take focus: show the cursor starting on the first slot.
func enter() -> void:
	_cursor_active = true
	_cursor = 0
	_paint_cursor()


## Give focus back to the tab bar: hide the cursor entirely.
func leave() -> void:
	_cursor_active = false
	_paint_cursor()


func selected_index() -> int:
	return _cursor


func selected_entry() -> Dictionary:
	if _cursor < Inventory.items.size():
		return Inventory.items[_cursor]
	return {}


func _build_slots() -> void:
	for i in SLOT_COUNT:
		var slot := _new_slot()
		add_child(slot)
		_slots.append(slot)
	_paint_cursor()


func _new_slot() -> Panel:
	var slot := Panel.new()
	slot.custom_minimum_size = SLOT_SIZE
	var image := TextureRect.new()
	image.name = "Image"
	image.set_anchors_preset(Control.PRESET_FULL_RECT)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	slot.add_child(image)
	var star := TextureRect.new()
	star.name = "Star"
	star.texture = STAR
	star.custom_minimum_size = Vector2(7, 7)
	star.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	star.visible = false
	slot.add_child(star)
	return slot


func refresh() -> void:
	for i in SLOT_COUNT:
		var entry: Dictionary = Inventory.items[i] if i < Inventory.items.size() else {}
		var image: TextureRect = _slots[i].get_node("Image")
		var star: TextureRect = _slots[i].get_node("Star")
		image.texture = entry.get("texture", null)
		star.visible = entry.get("quest", false)
	_paint_cursor()


func _paint_cursor() -> void:
	for i in SLOT_COUNT:
		_slots[i].add_theme_stylebox_override("panel", _frame(_cursor_active and i == _cursor))


func _frame(selected: bool) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = FRAME_COLOR
	box.set_border_width_all(1)
	box.border_color = CURSOR_COLOR if selected else Color(0, 0, 0, 0)
	return box
