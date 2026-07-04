extends HuntingCharacter
## The basement ghost. The hunt (wander, chase, combat on touch) comes from
## `HuntingCharacter`; the ghost only adds who it is: it runs with no collision,
## so walls and mouse traps mean nothing to it, and once screamed off or talked
## away it stays gone for the visit — it drifts back in after the player has
## been home (see `GameState`). It always comes back eventually.


func _may_hunt() -> bool:
	return GameState.is_active("ghost")
