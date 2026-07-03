extends HuntingCharacter
## The garden mouse. The hunt itself (wander, chase, combat on touch) comes from
## `HuntingCharacter`; this adds the garden specifics: the mouse stays gone after
## a fight until the player has been home — and for good once a mouse trap
## catches it (see `GameState`) — and it never leaves the garden roam box.


func _ready() -> void:
	add_to_group("mouse")
	super()


func _may_hunt() -> bool:
	return GameState.is_active("mouse")


func _physics_process(delta: float) -> void:
	super(delta)
	_clamp_inside_garden()


func _clamp_inside_garden() -> void:
	global_position.x = clampf(global_position.x, roam_min.x, roam_max.x)
	global_position.y = clampf(global_position.y, roam_min.y, roam_max.y)
