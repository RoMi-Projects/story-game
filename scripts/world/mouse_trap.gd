extends QuestObject
class_name MouseTrap
## One mouse trap for every use: the basement labyrinth walls, the pickable
## supply hidden among them, and the traps the player places around the world.
## It sits on a walkable cell; whoever steps on the plate decides the outcome:
## the player spills the whole trash haul and is sent home, Desi complains about
## the mess, the mouse is caught for good — and in every case the snapped trap
## is destroyed. The cat just hops over it. Pickable traps move like furniture:
## either the interact or the pickup button pockets them, as often as you like.

const ITEM_NAME := "Mouse Trap"
const ITEM_DESCRIPTION := "Armed and twitchy. Whatever you do, don't step on it."
const SPRUNG_TEXTURE := preload("res://assets/mouse_trap_sprung.png")
const SNAP_LINGER_SECONDS := 0.8
# Traps reach further than other objects: you must be able to grab one from a
# whole tile away — any closer and you'd be standing on the snap plate.
const PICKUP_MARGIN := 20.0

@export var pickable := false

var _snapping := false

@onready var _trigger: Area2D = $SnapTrigger


func _ready() -> void:
	solid = false
	add_to_group("mouse_trap")
	super()
	_area_shape.shape = _rect(WorldGrid.interaction_extent(_footprint, PICKUP_MARGIN))
	_trigger.body_entered.connect(_on_snap_body)


func on_primary() -> void:
	if _snapping:
		return
	if pickable:
		_pick_up()
	else:
		_toggle_info()


## The pickup button works on a pickable trap too, so moving a trap around
## feels exactly like moving furniture.
func on_secondary() -> void:
	if can_pick_up():
		_pick_up()


func can_pick_up() -> bool:
	return pickable and not _snapping


func item_name() -> String:
	return ITEM_NAME


func description() -> String:
	return ITEM_DESCRIPTION


func _pick_up() -> void:
	if Inventory.is_full():
		_flash_popup("Your bag is full!")
		return
	var popup := _popup()
	if popup != null:
		popup.close()
	Inventory.add_item(ITEM_NAME, ITEM_DESCRIPTION, texture)
	_destroy()


func _on_snap_body(body: Node2D) -> void:
	if _snapping:
		return
	if body.is_in_group("player"):
		_snap_player()
	elif body.is_in_group("npc"):
		_snap_npc(body)
	elif body.is_in_group("mouse"):
		_catch_mouse(body)
	elif body.is_in_group("cat"):
		body.hop_over(global_position)


func _snap_player() -> void:
	_snapping = true
	_spring()
	QuestManager.spill_bag()
	GameState.send_home("trap")
	_destroy()


func _snap_npc(npc: Node) -> void:
	_snapping = true
	_spring()
	npc.react_to_trap()
	_crumble()


func _catch_mouse(mouse: Node) -> void:
	_snapping = true
	GameState.flag_trapped("mouse")
	mouse.queue_free()
	_destroy()


func _spring() -> void:
	_sprite.texture = SPRUNG_TEXTURE


## Show the sprung bar for a beat, then disappear — a triggered trap is spent.
func _crumble() -> void:
	InteractionManager.unregister(self)
	await get_tree().create_timer(SNAP_LINGER_SECONDS).timeout
	if is_instance_valid(self):
		_destroy()


func _destroy() -> void:
	InteractionManager.unregister(self)
	_forget_placement()
	queue_free()


func _forget_placement() -> void:
	var traps := get_tree().get_first_node_in_group("placed_traps")
	if traps != null:
		traps.forget(cell)
