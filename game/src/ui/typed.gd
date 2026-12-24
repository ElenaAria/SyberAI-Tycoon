class_name Typed
extends Label
## Words that appear one after the other, as if somebody were writing them.
## The time they began is kept outside, so a redrawn screen goes on where it was.

var born := 0
var pace := 38.0 # letters a second

static func of(s: String, born_: int, size_ := 15, color := Ui.INK) -> Typed:
	var l := Typed.new()
	l.text = s
	l.born = born_
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_font_size_override("font_size", size_)
	l.add_theme_color_override("font_color", color)
	l.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	l._show()
	return l

func _show() -> void:
	var n := int((Time.get_ticks_msec() - born) / 1000.0 * pace)
	visible_characters = n if n < text.length() else -1
	set_process(visible_characters >= 0)

func _process(_delta: float) -> void:
	_show()
