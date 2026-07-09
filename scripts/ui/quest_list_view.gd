extends VBoxContainer
class_name QuestListView
## Renders the active quest and its current objective. Subscribes to the
## QuestManager so the list always reflects the live quest state. Reused by the
## game menu's Quest tab (and any other place that wants to show quest progress).

const TITLE_COLOR := Color(0.84, 0.7, 0.38, 1)
const DONE_COLOR := Color(0.55, 0.8, 0.55, 1)


func _ready() -> void:
	QuestManager.changed.connect(rebuild)
	rebuild()


func rebuild() -> void:
	for entry in get_children():
		entry.queue_free()
	if QuestManager.state == QuestManager.State.NOT_STARTED:
		add_child(_line("(no active quests)", Color.WHITE))
		return
	add_child(_line(QuestManager.TITLE, TITLE_COLOR))
	if QuestManager.is_completed():
		add_child(_line("Completed!", DONE_COLOR))
	else:
		add_child(_line(QuestManager.objective_text(), Color.WHITE))


func _line(text: String, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(180, 0)
	return label
