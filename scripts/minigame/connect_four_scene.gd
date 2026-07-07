extends NarratedScene
class_name ConnectFourGame
## Loris's Connect Four ("Flush 4") challenge. The narration, continue prompt and
## return route come from `NarratedScene`; the rules and Loris's moves come from the
## pure `ConnectFour`. This layer is only the board on screen and the input: the
## left/right arrows slide a cursor between columns and the interact button drops a
## red disc, then Loris answers with a yellow one. Win while carrying the trash bag
## and his three staked pieces (`loris_1..3`) join your haul; otherwise it is just a
## friendly game. Either way it ends back on the road.

const ROAD := "res://scenes/world/road.tscn"
const EMPTY_CELL := preload("res://assets/connect4_empty.png")
const RED_CELL := preload("res://assets/connect4_red.png")
const YELLOW_CELL := preload("res://assets/connect4_yellow.png")
const CURSOR := preload("res://assets/connect4_cursor.png")

const CELL_SIZE := 20
const CURSOR_LIFT := 10
const PROMPT := "Your move! Arrows to aim, the interact button to drop."

# Loris's three staked trash pieces, awarded on a win while the quest is on.
const STAKED_PIECES := ["loris_1", "loris_2", "loris_3"]

const INTRO := [
	"Ah, Roberto! Sit, sit. You find me in ruins.",
	"Flush 4 - four little discs in a row - it has utterly consumed me. I no longer sleep.",
	"Beat me and I part with my three prize pieces of trash. Lose, and you'll hear how it went.",
]

@onready var _board: Control = $Board

var _game := ConnectFour.new()
var _cells := []      # _cells[row][col] -> TextureRect
var _cursor: TextureRect
var _column := 3
var _can_play := false


func _ready() -> void:
	super()
	_build_board()
	_run_intro()


func _unhandled_input(event: InputEvent) -> void:
	if _can_play and event.is_action_pressed("ui_left"):
		get_viewport().set_input_as_handled()
		_move_cursor(-1)
	elif _can_play and event.is_action_pressed("ui_right"):
		get_viewport().set_input_as_handled()
		_move_cursor(1)
	elif _can_play and event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_drop_player_disc()
	else:
		super(event)


func _on_interact() -> void:
	if _can_play:
		_drop_player_disc()


func _build_board() -> void:
	for row in ConnectFour.ROWS:
		_cells.append([])
		for col in ConnectFour.COLS:
			var tile := TextureRect.new()
			tile.texture = EMPTY_CELL
			tile.position = Vector2(col * CELL_SIZE, row * CELL_SIZE)
			_board.add_child(tile)
			_cells[row].append(tile)
	_cursor = TextureRect.new()
	_cursor.texture = CURSOR
	_board.add_child(_cursor)
	_place_cursor()


func _run_intro() -> void:
	for line in INTRO:
		await _announce(line)
	_message.text = PROMPT
	_can_play = true


func _move_cursor(step: int) -> void:
	_column = clampi(_column + step, 0, ConnectFour.COLS - 1)
	_place_cursor()


func _place_cursor() -> void:
	_cursor.position = Vector2(_column * CELL_SIZE, -CURSOR_LIFT)


func _drop_player_disc() -> void:
	if not _game.can_drop(_column):
		return
	_can_play = false
	_paint(_game.drop(_column, ConnectFour.PLAYER), _column, RED_CELL)
	if _game.winner() == ConnectFour.PLAYER:
		await _finish_win()
	elif _game.is_full():
		await _finish_draw()
	else:
		await _take_loris_turn()


func _take_loris_turn() -> void:
	await _announce("Loris strokes his moustache and drops a disc.")
	var col := _game.choose_ai_move(_rng)
	_paint(_game.drop(col, ConnectFour.RIVAL), col, YELLOW_CELL)
	if _game.winner() == ConnectFour.RIVAL:
		await _finish_loss()
	elif _game.is_full():
		await _finish_draw()
	else:
		_message.text = PROMPT
		_can_play = true


func _finish_win() -> void:
	if _award_staked_pieces():
		await _announce("Four in a row! Loris gapes. \"Impressed, Roberto. Take my three prize pieces - you earned them.\"")
	else:
		await _announce("Four in a row! \"A fine game, Roberto,\" Loris sighs. \"A fine game.\"")
	_return_to(ROAD)


func _finish_loss() -> void:
	await _announce("Loris slaps down four in a row and cackles. \"I'm simply built for this, Roberto! Come again soon.\"")
	_return_to(ROAD)


func _finish_draw() -> void:
	await _announce("The board fills with no winner. \"A draw! My nerves won't survive a rematch tonight,\" says Loris.")
	_return_to(ROAD)


## Hand over Loris's three pieces, but only for a real quest win that hasn't already
## been claimed. Returns whether the trash actually changed hands.
func _award_staked_pieces() -> bool:
	if not QuestManager.is_carrying() or QuestManager.is_piece_collected(STAKED_PIECES[0]):
		return false
	for piece_id in STAKED_PIECES:
		QuestManager.collect_piece(piece_id)
	return true


func _paint(row: int, col: int, texture: Texture2D) -> void:
	_cells[row][col].texture = texture
