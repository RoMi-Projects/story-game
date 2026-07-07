extends InteractiveCharacter
## Loris, the neighbour who stands at his table on the road's north verge. Talk to
## him and he pulls you into his Connect Four ("Flush 4") obsession — the challenge
## itself, the banter and the stakes all live in `connect_four_scene.gd`. He never
## roams, so there's no movement to add; interaction registration and dialogue come
## straight from `InteractiveCharacter`.

const GAME_SCENE := "res://scenes/minigame/connect_four_scene.tscn"
const SPEAKER := "Loris"


func _ready() -> void:
	super()
	add_to_group("loris")


func on_primary() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player != null:
		# Remember where the player stood so the road restores them after the game.
		GameState.set_spawn(player.global_position)
	get_tree().change_scene_to_file.call_deferred(GAME_SCENE)


func _speaker() -> String:
	return SPEAKER
