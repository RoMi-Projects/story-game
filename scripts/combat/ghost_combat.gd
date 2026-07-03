extends CombatScene
## The basement ghost encounter. One player action: scream (a coin flip to scare
## it off, like the mouse), throw the trash bag (it sails straight through — the
## haul is always lost), or talk. Talking earns a Lord of the Rings trivia
## question with three answers: the right one dissolves the ghost for this
## visit, the wrong one sends the player home to Desi's teasing. If the action doesn't settle it, the ghost
## takes its turn and either catches the player or melts away.

const BASEMENT := "res://scenes/world/basement.tscn"

# The ghost is a Lord of the Rings buff. Keep the strings ASCII-only (the
# bitmap font has no accented glyphs) and short enough for the message panel.
const QUESTIONS := [
	{
		"question": "\"Who forged the One Ring?\"",
		"answers": ["Saruman", "Sauron", "Gandalf"],
		"correct": 1,
	},
	{
		"question": "\"Where must the One Ring be destroyed?\"",
		"answers": ["Mount Doom", "Weathertop", "Isengard"],
		"correct": 0,
	},
	{
		"question": "\"What was Gollum called before the Ring?\"",
		"answers": ["Grima", "Deagol", "Smeagol"],
		"correct": 2,
	},
	{
		"question": "\"Who slew the Witch-king of Angmar?\"",
		"answers": ["Eowyn", "Aragorn", "Legolas"],
		"correct": 0,
	},
	{
		"question": "\"What is the name of Frodo's gardener?\"",
		"answers": ["Peregrin Took", "Samwise Gamgee", "Fredegar Bolger"],
		"correct": 1,
	},
	{
		"question": "\"Which sword did Bilbo pass to Frodo?\"",
		"answers": ["Sting", "Glamdring", "Narsil"],
		"correct": 0,
	},
	{
		"question": "\"How many rings were given to the elves?\"",
		"answers": ["Seven", "Nine", "Three"],
		"correct": 2,
	},
	{
		"question": "\"What do the hobbits call their homeland?\"",
		"answers": ["Bree", "The Shire", "Rivendell"],
		"correct": 1,
	},
	{
		"question": "\"Who is Boromir's younger brother?\"",
		"answers": ["Faramir", "Denethor", "Theoden"],
		"correct": 0,
	},
	{
		"question": "\"What beast did Gandalf face in Moria?\"",
		"answers": ["A dragon", "A cave troll", "A Balrog"],
		"correct": 2,
	},
]

@onready var _scream_button: Button = $MenuPanel/ScreamButton
@onready var _throw_button: Button = $MenuPanel/ThrowButton
@onready var _talk_button: Button = $MenuPanel/TalkButton
@onready var _answers_panel: Panel = $AnswersPanel

var _question := {}


func _ready() -> void:
	super()
	_scream_button.pressed.connect(_on_scream)
	_throw_button.pressed.connect(_on_throw)
	_talk_button.pressed.connect(_on_talk)
	var buttons := _answer_buttons()
	for index in buttons.size():
		buttons[index].pressed.connect(_on_answer.bind(index))
	_throw_button.visible = QuestManager.is_carrying()
	_message.text = "A pale ghost swirls out of the dark and blocks the maze!"


func _on_scream() -> void:
	await _take_player_turn(_scream)


func _on_throw() -> void:
	await _take_player_turn(_throw)


func _on_talk() -> void:
	await _take_player_turn(_talk)


func _scream() -> void:
	await _announce("You scream into the dark at the top of your lungs!")
	if CombatRules.scream_scares_ghost(_rng):
		await _announce("The ghost shivers, thins out, and is gone. For now.")
		_banish_for_visit()
	else:
		await _announce("Your scream echoes back at you. The ghost grins wider.")
		await _ghost_turn()


func _throw() -> void:
	await _announce("You hurl the trash bag at the ghost!")
	QuestManager.spill_bag()
	await _announce("It sails right through! The bag bursts and your trash scatters.")
	await _ghost_turn()


func _talk() -> void:
	_question = QUESTIONS[_rng.randi_range(0, QUESTIONS.size() - 1)]
	await _announce("\"A question first, living one,\" it whispers.")
	await _announce(_question["question"])
	_open_answers()


func _open_answers() -> void:
	var buttons := _answer_buttons()
	for index in buttons.size():
		buttons[index].text = _question["answers"][index]
	_menu = _answers_panel
	_answers_panel.visible = true
	_focus_menu()


func _on_answer(index: int) -> void:
	_answers_panel.visible = false
	if index == _question["correct"]:
		await _announce("The ghost sighs, satisfied, and dissolves into the cold air.")
		_banish_for_visit()
	else:
		await _announce("\"Wroooong!\" it howls, and chases you out of the basement!")
		GameState.send_home("ghost")


func _ghost_turn() -> void:
	if CombatRules.ghost_catches(_rng):
		await _announce("Cold hands close in! You bolt upstairs and don't look back.")
		GameState.send_home("ghost")
	else:
		await _announce("The ghost loses interest and melts into the wall.")
		_banish_for_visit()


func _banish_for_visit() -> void:
	GameState.suppress("ghost")
	_return_to(BASEMENT)


func _answer_buttons() -> Array:
	return [$AnswersPanel/Answer1, $AnswersPanel/Answer2, $AnswersPanel/Answer3]
