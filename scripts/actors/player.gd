extends Character
## The player character.
##
## Movement and the walk animation come from `Character`; this script only adds
## what is player-specific: reading input, placing itself at the spawn point
## after a door transition, swapping to the carry spritesheet while holding the
## trash bag, and putting a carried mouse trap down on the cell it faces.

const DEFAULT_SHEET := preload("res://assets/player_spritesheet.png")
const CARRY_SHEET := preload("res://assets/player_carry_spritesheet.png")
const PLACEABLE_ITEM := preload("res://scenes/world/placeable_item.tscn")

# While frozen the player ignores all input (set by Desi while she walks over
# to have a word after a loss).
var frozen := false


func _ready() -> void:
	add_to_group("player")
	_apply_spawn()
	QuestManager.changed.connect(_update_spritesheet)
	_update_spritesheet()


func _physics_process(delta: float) -> void:
	if frozen:
		stop_walking()
		return
	walk(Input.get_vector("move_left", "move_right", "move_up", "move_down"), delta)


## Called by the InteractionManager when the pickup button finds nothing to
## grab: set a carried mouse trap down on the free cell the player faces.
func place_trap() -> bool:
	if frozen or not Inventory.has_item(MouseTrap.ITEM_NAME):
		return false
	if not _arm_trap_ahead(WorldGrid.of(self), Vector2i.ONE):
		return false
	Inventory.remove_item(MouseTrap.ITEM_NAME)
	return true


## Called by the inventory menu's "Place into the world" action. Traps are armed
## on the faced cell; anything else spawns as furniture there. A blocked cell
## leaves the item in the bag (returns false, item unchanged).
func place_item(index: int) -> bool:
	if frozen or index < 0 or index >= Inventory.items.size():
		return false
	var entry := Inventory.items[index]
	var placed := _place_entry_ahead(entry)
	if placed:
		Inventory.remove_at(index)
	return placed


func _place_entry_ahead(entry: Dictionary) -> bool:
	var grid := WorldGrid.of(self)
	if grid == null:
		return false
	if entry["name"] == MouseTrap.ITEM_NAME:
		return _arm_trap_ahead(grid, Vector2i.ONE)
	return _spawn_furniture_ahead(grid, entry)


func _arm_trap_ahead(grid: WorldGrid, footprint: Vector2i) -> bool:
	var traps := get_tree().get_first_node_in_group("placed_traps")
	if traps == null or grid == null:
		return false
	var target := _faced_cell(grid)
	return grid.is_free(target, footprint) and traps.place(target)


func _spawn_furniture_ahead(grid: WorldGrid, entry: Dictionary) -> bool:
	var footprint := WorldGrid.footprint_of(entry["texture"])
	var target := _faced_cell(grid)
	if not grid.is_free(target, footprint):
		return false
	var item := PLACEABLE_ITEM.instantiate()
	item.item_name = entry["name"]
	item.description = entry["description"]
	item.texture = entry["texture"]
	item.cell = target
	get_tree().current_scene.add_child(item)
	return true


func _faced_cell(grid: WorldGrid) -> Vector2i:
	return grid.to_cell(feet_position() + facing_vector() * WorldGrid.TILE)


func _apply_spawn() -> void:
	if GameState.has_spawn():
		global_position = GameState.take_spawn()


func _update_spritesheet() -> void:
	_sprite.texture = CARRY_SHEET if QuestManager.is_carrying() else DEFAULT_SHEET
