extends Character
## The player character.
##
## Movement and the walk animation come from `Character`; this script only adds
## what is player-specific: reading input, placing itself at the spawn point
## after a door transition, swapping to the carry spritesheet while holding the
## trash bag, and putting a carried mouse trap down on the cell it faces.

const DEFAULT_SHEET := preload("res://assets/player_spritesheet.png")
const CARRY_SHEET := preload("res://assets/player_carry_spritesheet.png")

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
func place_trap() -> void:
	if frozen or not Inventory.has_item(MouseTrap.ITEM_NAME):
		return
	var traps := get_tree().get_first_node_in_group("placed_traps")
	var grid := WorldGrid.of(self)
	if traps == null or grid == null:
		return
	var target := grid.to_cell(feet_position() + facing_vector() * WorldGrid.TILE)
	if grid.is_free(target, Vector2i.ONE) and traps.place(target):
		Inventory.remove_item(MouseTrap.ITEM_NAME)


func _apply_spawn() -> void:
	if GameState.has_spawn():
		global_position = GameState.take_spawn()


func _update_spritesheet() -> void:
	_sprite.texture = CARRY_SHEET if QuestManager.is_carrying() else DEFAULT_SHEET
