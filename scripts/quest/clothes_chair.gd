extends QuestObject
## Desi's chair, permanently buried under her clothes. While carrying the trash
## bag the primary button bags a piece of trash off the pile — once per bag. If
## the bag is lost, `QuestManager.drop_bag()` returns the piece to the chair.
## The chair stays messy through the whole game.

@export var piece_id: String


func on_primary() -> void:
	if QuestManager.is_carrying() and not QuestManager.is_piece_collected(piece_id):
		_bag_from_the_pile()
	else:
		_toggle_info()


func item_name() -> String:
	return "Desi's Chair"


func description() -> String:
	return "Desi's side of the bed. The chair wears her clothes more often than she does - it's always a bit messy."


func _bag_from_the_pile() -> void:
	QuestManager.collect_piece(piece_id)
	_flash_popup("You grab the worst of the pile and bag it. The chair looks no tidier.")
