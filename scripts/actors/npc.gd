extends InteractiveCharacter
## Desi: the quest-giver. Movement, wandering, interaction registration and the
## dialogue helper all come from `InteractiveCharacter`; this script adds her
## behaviour: stopping to face and talk to the player when they come near, and a
## head marker / portrait / dialogue that all depend on the trash quest's state.

const ANGRY := preload("res://assets/desi_portrait.png")
const KISS := preload("res://assets/desi_kiss.png")
const WINK := preload("res://assets/desi_wink.png")
const SMILE := preload("res://assets/desi_smile.png")
const EXCLAIM := preload("res://assets/marker_exclaim.png")
const CHECK := preload("res://assets/marker_check.png")
const HEART := preload("res://assets/heart.png")

const SPEAKER := "Desi"
const HEART_SECONDS := 1.6

# The quest-giving intro, shown one popup at a time. The quest is accepted after
# the last line.
const INTRO_LINES := [
	"This house is a pigsty! There's trash absolutely everywhere.",
	"Grab a bag from the kitchen and pick up every last piece!",
]

@onready var _marker: Node2D = $QuestMarker
@onready var _heart: Sprite2D = $Heart

var _loss_enemy := ""
var _approaching_after_loss := false


func _ready() -> void:
	super()
	add_to_group("npc")
	QuestManager.changed.connect(_refresh_marker)
	_heart.texture = HEART
	_heart.visible = false
	_refresh_marker()
	_pick_new_target()
	# Being back in the house gives every suppressed creature another go.
	GameState.activate_all()
	_loss_enemy = GameState.take_loss()
	_approaching_after_loss = _loss_enemy != ""
	if _approaching_after_loss:
		# The player stays put until Desi has walked over and had her word.
		_set_player_frozen.call_deferred(true)


func _physics_process(delta: float) -> void:
	if _approaching_after_loss:
		_approach_player_after_loss(delta)
		return
	if player_in_range():
		_stop_and_face_player()
		return
	wander(delta)


func _approach_player_after_loss(delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player == null:
		_approaching_after_loss = false
		return
	var to_player: Vector2 = player.global_position - global_position
	if to_player.length() <= arrival_distance + 12.0:
		stop_walking()
		face_towards(to_player)
		_say(SMILE, _loss_line())
		_set_player_frozen(false)
		_approaching_after_loss = false
		return
	walk(to_player.normalized(), delta)


func _set_player_frozen(frozen: bool) -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player != null:
		player.frozen = frozen


func _loss_line() -> String:
	match _loss_enemy:
		"cat":
			return "Baby scared you off again?"
		"ghost":
			return "Let me guess - the basement ghost scared you again?"
		"trap":
			return "Snapped by a mouse trap? Maybe stop carpeting the house with them, love."
		"car":
			return "Pay attention to the road when you're crossing it!"
		_:
			return "You saw the mouse again?"


## Called by a mouse trap she just stepped on.
func react_to_trap() -> void:
	stop_walking()
	_say(ANGRY, "Ouch! A mouse trap?! Roberto, you leave your stuff absolutely everywhere!")


func _stop_and_face_player() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player != null:
		face_towards(player.global_position - global_position)
	stop_walking()


func on_primary() -> void:
	match QuestManager.state:
		QuestManager.State.NOT_STARTED:
			_give_the_quest()
		QuestManager.State.ACCEPTED, QuestManager.State.COLLECTING:
			_say(ANGRY, "The trash won't pick itself up, you know.")
		QuestManager.State.DELIVERED:
			_say(KISS, "Finally! Thank you, my hero. *mwah*")
			_pop_heart()
			QuestManager.turn_in()
		QuestManager.State.COMPLETED:
			_say(WINK, "Next time don't make me ask you!")


# Lay out the whole briefing as one sequence the player reads through, and accept
# the quest right away so the kitchen trash can lights up its marker as a guide.
func _give_the_quest() -> void:
	_say_lines(ANGRY, INTRO_LINES)
	QuestManager.accept()


func _refresh_marker() -> void:
	match QuestManager.state:
		QuestManager.State.NOT_STARTED:
			_marker.show_icon(EXCLAIM)
		QuestManager.State.DELIVERED:
			_marker.show_icon(CHECK)
		_:
			_marker.hide_icon()


func _pop_heart() -> void:
	_heart.visible = true
	await get_tree().create_timer(HEART_SECONDS).timeout
	if is_instance_valid(self):
		_heart.visible = false


func _speaker() -> String:
	return SPEAKER
