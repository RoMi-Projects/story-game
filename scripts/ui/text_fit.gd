class_name TextFit
## Fits a Label's text inside the label's fixed box without scrolling.
##
## Steps the font size down from the theme size until the wrapped text fits the
## box. The bitmap pixel font gets unreadable when scaled too far, so the size
## never drops below MIN_FONT_SIZE — past that limit trailing words are trimmed
## and the text ends with an ellipsis instead.

const MIN_FONT_SIZE := 5
const ELLIPSIS := "..."


static func fit(label: Label, text: String) -> void:
	label.remove_theme_font_size_override("font_size")
	var font := label.get_theme_font("font")
	var largest := label.get_theme_font_size("font_size")
	var size := largest
	while size > MIN_FONT_SIZE and not _fits(label, font, text, size):
		size -= 1
	if size < largest:
		label.add_theme_font_size_override("font_size", size)
	label.text = text if _fits(label, font, text, size) else _trimmed(label, font, text, size)


static func _fits(label: Label, font: Font, text: String, font_size: int) -> bool:
	var height := font.get_multiline_string_size(
		text, HORIZONTAL_ALIGNMENT_LEFT, label.size.x, font_size).y
	return height <= label.size.y


static func _trimmed(label: Label, font: Font, text: String, font_size: int) -> String:
	var words := text.split(" ")
	while words.size() > 1:
		words.remove_at(words.size() - 1)
		var candidate := " ".join(words) + ELLIPSIS
		if _fits(label, font, candidate, font_size):
			return candidate
	return words[0] + ELLIPSIS
