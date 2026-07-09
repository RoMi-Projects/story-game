extends Node
## Routes the primary and secondary buttons to the nearest interactable.
##
## Interactables (NPCs, furniture) register themselves while the player is
## within their interaction area. Each frame the player presses a button, this
## manager forwards it to the closest one, so two nearby objects never both
## react to the same press.
##
## An interactable must expose `on_primary()` and `global_position`; an
## `on_secondary()` is optional (e.g. furniture can be picked up, Desi cannot).

const PLAYER_NAME := "Roberto"
const PLAYER_PORTRAIT := preload("res://assets/player_portrait.png")

var _in_range: Array[Node] = []
var _player: Node2D = null


func register(interactable: Node) -> void:
	if interactable not in _in_range:
		_in_range.append(interactable)


func unregister(interactable: Node) -> void:
	_in_range.erase(interactable)


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("interact"):
		# A conversation popup owns the primary press: it walks to the next line,
		# or closes on the last one, so you never re-trigger the speaker (or start
		# a fight) while reading.
		if _advance_open_dialogue():
			return
		var target := _nearest_interactable()
		if target != null:
			target.on_primary()
	elif Input.is_action_just_pressed("pickup"):
		# Pick the nearest object that can actually be picked up, so a non-pickable
		# object standing between you and the furniture (a trash piece, a wall
		# fixture) doesn't swallow the press. With nothing in reach the press
		# falls through to placing a carried mouse trap. Routing both outcomes
		# here keeps the button single-consumer: one press can never pick a trap
		# up and put it straight back down.
		var target := _nearest_interactable(true)
		if target != null:
			target.on_secondary()
		elif not _place_carried_trap() and _nearest_interactable() != null:
			_announce_cannot_pick_up()


func _place_carried_trap() -> bool:
	var player := _get_player()
	if player != null and player.has_method("place_trap"):
		return player.place_trap()
	return false


# Nothing in reach could be picked up, yet the player pressed pickup next to an
# object (a trash can, a wall fixture): let Roberto say so instead of a silent no-op.
func _announce_cannot_pick_up() -> void:
	player_says("I can't pick up this.")


## Put a line in Roberto's mouth in the dialogue box. Shared by every place the
## player needs to voice why an action didn't happen (bad pickup, blocked placement).
func player_says(message: String) -> void:
	var dialogue := _dialogue_box()
	if dialogue != null:
		dialogue.open(PLAYER_NAME, PLAYER_PORTRAIT, message)


func _advance_open_dialogue() -> bool:
	var dialogue := _dialogue_box()
	if dialogue != null and dialogue.is_open():
		dialogue.advance()
		return true
	return false


func _dialogue_box() -> Node:
	if not is_inside_tree():
		return null
	return get_tree().get_first_node_in_group("dialogue_box")


func _nearest_interactable(must_pick_up := false) -> Node:
	_drop_freed_interactables()
	var player := _get_player()
	var nearest: Node = null
	var nearest_distance := INF
	for interactable in _in_range:
		if must_pick_up and not _can_pick_up(interactable):
			continue
		if player == null:
			return interactable
		var distance: float = player.global_position.distance_squared_to(interactable.global_position)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest = interactable
	return nearest


# An object is a pickup target when it has `on_secondary()`; an optional
# `can_pick_up()` lets it refuse case by case (a fixed mouse trap says no, so it
# never swallows the pickup press meant for something else).
func _can_pick_up(interactable: Node) -> bool:
	if not interactable.has_method("on_secondary"):
		return false
	if interactable.has_method("can_pick_up"):
		return interactable.can_pick_up()
	return true


func _drop_freed_interactables() -> void:
	_in_range = _in_range.filter(func(item): return is_instance_valid(item))


func _get_player() -> Node2D:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") if is_inside_tree() else null
	return _player
