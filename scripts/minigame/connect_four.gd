class_name ConnectFour
extends RefCounted
## The rules of Connect Four ("Flush 4"), kept pure and separate from the minigame
## scene so the board, the win check and Loris's moves can be unit-tested without a
## scene. Tokens drop to the lowest free row of a column; four in a line
## (horizontal, vertical or either diagonal) wins. Loris's `choose_ai_move` takes a
## `RandomNumberGenerator` so tests can seed it, mirroring `CombatRules`.

const COLS := 7
const ROWS := 6
const CONNECT := 4

const EMPTY := 0
const PLAYER := 1  # red, dropped by the human
const RIVAL := 2   # yellow, dropped by Loris

const DIRECTIONS := [[0, 1], [1, 0], [1, 1], [1, -1]]

var _cells := []


func _init() -> void:
	reset()


func reset() -> void:
	_cells = []
	for row in ROWS:
		_cells.append([])
		for col in COLS:
			_cells[row].append(EMPTY)


func cell(row: int, col: int) -> int:
	return _cells[row][col]


func can_drop(col: int) -> bool:
	return col >= 0 and col < COLS and _cells[0][col] == EMPTY


func valid_columns() -> Array:
	var columns := []
	for col in COLS:
		if can_drop(col):
			columns.append(col)
	return columns


func is_full() -> bool:
	return valid_columns().is_empty()


## Drop a token into a column; returns the row it settled in, or -1 if the column
## was full or out of range.
func drop(col: int, token: int) -> int:
	if col < 0 or col >= COLS:
		return -1
	for row in range(ROWS - 1, -1, -1):
		if _cells[row][col] == EMPTY:
			_cells[row][col] = token
			return row
	return -1


## The token forming a four-in-a-line, or EMPTY if the board has no winner yet.
func winner() -> int:
	for row in ROWS:
		for col in COLS:
			var token: int = _cells[row][col]
			if token != EMPTY and _has_line_from(row, col, token):
				return token
	return EMPTY


func _has_line_from(row: int, col: int, token: int) -> bool:
	for direction in DIRECTIONS:
		if _line_length(row, col, direction[0], direction[1], token):
			return true
	return false


func _line_length(row: int, col: int, delta_row: int, delta_col: int, token: int) -> bool:
	for step in CONNECT:
		var scan_row := row + delta_row * step
		var scan_col := col + delta_col * step
		if scan_row < 0 or scan_row >= ROWS or scan_col < 0 or scan_col >= COLS:
			return false
		if _cells[scan_row][scan_col] != token:
			return false
	return true


## Would dropping `token` into `col` win outright? Checked without leaving a mark.
func wins_with(col: int, token: int) -> bool:
	var row := drop(col, token)
	if row == -1:
		return false
	var won := winner() == token
	_cells[row][col] = EMPTY
	return won


## Loris on Easy: take an immediate win, else block the player's immediate win,
## else drop somewhere at random.
func choose_ai_move(rng: RandomNumberGenerator) -> int:
	var columns := valid_columns()
	if columns.is_empty():
		return -1
	for col in columns:
		if wins_with(col, RIVAL):
			return col
	for col in columns:
		if wins_with(col, PLAYER):
			return col
	return columns[rng.randi_range(0, columns.size() - 1)]
