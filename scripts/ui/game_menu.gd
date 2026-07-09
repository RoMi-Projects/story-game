extends CanvasLayer
## The single pause-menu that opens with `toggle_menu` and holds two tabs:
## the inventory grid and the quest list. Everything is driven by the arrows,
## the interact button, and ui_cancel; opening it pauses the game so the world
## freezes while the player manages the bag.
##
## Focus walks a small stack: the tab bar (← → switch tab, Down/interact enter
## the inventory) → the item grid (arrows move, interact opens the actions) →
## the action pop-up (Place / Trash / Cancel).

enum Tab { INVENTORY, QUEST }
enum Focus { TABS, GRID, ACTION }

const ACTIVE_COLOR := Color(0.84, 0.7, 0.38, 1)
const IDLE_COLOR := Color(0.6, 0.6, 0.65, 1)

var _tab := Tab.INVENTORY
var _focus := Focus.TABS

@onready var _panel: Panel = $Panel
@onready var _inv_tab: Label = $Panel/Tabs/InventoryTab
@onready var _quest_tab: Label = $Panel/Tabs/QuestTab
@onready var _grid: InventoryGrid = $Panel/InventoryGrid
@onready var _quests: QuestListView = $Panel/QuestView
@onready var _action: ItemActionMenu = $Panel/ActionMenu


func _ready() -> void:
	_close()


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("toggle_menu"):
		_toggle()
		return
	if not _panel.visible:
		return
	if Input.is_action_just_pressed("ui_cancel") or Input.is_action_just_pressed("pickup"):
		_back()
		return
	match _focus:
		Focus.TABS:
			_tabs_input()
		Focus.GRID:
			_grid_input()
		Focus.ACTION:
			_action_input()


func _toggle() -> void:
	if _panel.visible:
		_close()
	else:
		_open()


func _open() -> void:
	_panel.visible = true
	_tab = Tab.INVENTORY
	_focus = Focus.TABS
	_action.hide()
	_grid.leave()
	_show_tab()
	get_tree().paused = true


func _close() -> void:
	_panel.visible = false
	_action.hide()
	get_tree().paused = false


func _back() -> void:
	match _focus:
		Focus.ACTION:
			_to_grid()
		Focus.GRID:
			_focus = Focus.TABS
		Focus.TABS:
			_close()


func _tabs_input() -> void:
	var dir := _direction()
	if dir.x != 0:
		_tab = Tab.QUEST if _tab == Tab.INVENTORY else Tab.INVENTORY
		_show_tab()
	elif _tab == Tab.INVENTORY and (dir.y > 0 or _interacted()):
		_enter_grid()


func _grid_input() -> void:
	var dir := _direction()
	if dir != Vector2i.ZERO and not _grid.move_cursor(dir):
		_grid.leave()
		_focus = Focus.TABS
	elif _interacted() and not _grid.selected_entry().is_empty():
		_action.open(_grid.selected_entry().get("quest", false))
		_focus = Focus.ACTION


func _enter_grid() -> void:
	_grid.enter()
	_focus = Focus.GRID


func _action_input() -> void:
	var dir := _direction()
	if dir.y != 0:
		_action.move(dir.y)
	elif _interacted():
		_run_action(_action.chosen())


func _run_action(action: ItemActionMenu.Action) -> void:
	match action:
		ItemActionMenu.Action.PLACE:
			_close()
			if not _place_selected():
				InteractionManager.player_says("I can't place it here.")
		ItemActionMenu.Action.TRASH:
			Inventory.remove_at(_grid.selected_index())
			_to_grid()
		ItemActionMenu.Action.CANCEL:
			_to_grid()


func _place_selected() -> bool:
	var player := get_tree().get_first_node_in_group("player")
	if player == null:
		return false
	return player.place_item(_grid.selected_index())


func _to_grid() -> void:
	_action.hide()
	_focus = Focus.GRID


func _show_tab() -> void:
	_grid.visible = _tab == Tab.INVENTORY
	_quests.visible = _tab == Tab.QUEST
	_inv_tab.add_theme_color_override("font_color", ACTIVE_COLOR if _tab == Tab.INVENTORY else IDLE_COLOR)
	_quest_tab.add_theme_color_override("font_color", ACTIVE_COLOR if _tab == Tab.QUEST else IDLE_COLOR)


func _direction() -> Vector2i:
	var dir := Vector2i.ZERO
	if Input.is_action_just_pressed("move_left"):
		dir.x -= 1
	elif Input.is_action_just_pressed("move_right"):
		dir.x += 1
	if Input.is_action_just_pressed("move_up"):
		dir.y -= 1
	elif Input.is_action_just_pressed("move_down"):
		dir.y += 1
	return dir


func _interacted() -> bool:
	return Input.is_action_just_pressed("interact")
