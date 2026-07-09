extends CanvasLayer
## A message box pinned to the bottom of the screen.
##
## Shows a speaker's portrait, name, and a line of text. A speaker can hand it a
## single line or a whole sequence: the player walks a multi-line conversation
## forward with the primary button, and the press after the last line closes it.
## Speakers open it through the "dialogue_box" group, so they need no reference.

@onready var _panel: Panel = $Panel
@onready var _portrait: TextureRect = $Panel/Portrait
@onready var _name_label: Label = $Panel/NameLabel
@onready var _message_label: Label = $Panel/MessageLabel

var _pending: Array = []


func _ready() -> void:
	add_to_group("dialogue_box")
	close()


func open(speaker_name: String, portrait: Texture2D, message: String) -> void:
	open_lines(speaker_name, portrait, [message])


func open_lines(speaker_name: String, portrait: Texture2D, lines: Array) -> void:
	_name_label.text = speaker_name
	_portrait.texture = portrait
	_pending = lines.duplicate()
	_panel.visible = true
	_show_next()


## The primary button while the box is open: reveal the next line, or close the
## box once the last line has been read.
func advance() -> void:
	if _pending.is_empty():
		close()
	else:
		_show_next()


func close() -> void:
	_panel.visible = false


func is_open() -> bool:
	return _panel.visible


func _show_next() -> void:
	_message_label.text = _pending.pop_front()
