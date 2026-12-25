class_name Finder
extends Control
## The search: a field in the middle of the window that finds pages, people,
## models, products and rivals. Enter opens the first, Escape closes it.

var app: App
var search: LineEdit
var found: VBoxContainer
var _first := Callable()

func _init(app_: App) -> void:
	app = app_
	z_index = 15
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dark := ColorRect.new()
	dark.color = Color(0.01, 0.02, 0.04, 0.55)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dark)
	dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: app.close_finder())
	search = LineEdit.new()
	search.name = "Search"
	search.placeholder_text = T.t("Search pages, people, models and rivals")
	search.add_theme_font_size_override("font_size", 18)
	search.custom_minimum_size.y = 46
	search.text_changed.connect(func(_s): _look())
	search.text_submitted.connect(func(_s): if _first.is_valid(): _first.call())
	search.gui_input.connect(func(e):
		if e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
			app.close_finder()
			accept_event())
	found = Ui.col([], 2)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Ui.box(Ui.CARD, 16, Ui.EDGE, Vector2(16, 16)))
	p.custom_minimum_size.x = 600
	p.add_child(Ui.col([search, found], 10))
	p.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.offset_top = 110
	add_child(p)
	search.grab_focus()
	_look()

func _look() -> void:
	for c in found.get_children():
		found.remove_child(c)
		c.queue_free()
	_first = Callable()
	var hits: Array = Menu.find(Game.w, search.text)
	if search.text.strip_edges() == "":
		found.add_child(Ui.soft("Type a few letters. Enter opens the first result.", {}, 13))
		return
	for h in hits:
		var act := func():
			app.close_finder()
			app.go(h[1], h[2]) if h[2] != null else app.go(h[1])
		if not _first.is_valid():
			_first = act
		found.add_child(_line(h, act))
	if hits.is_empty():
		found.add_child(Ui.soft("Nothing has that name."))

func _line(h: Array, act: Callable) -> Button:
	var b := Button.new()
	b.text = h[0]
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.clip_text = true
	var id: String = {"person": "people", "model": "registry", "rival": "rivals"}.get(h[1], h[1])
	for x in ["normal", "hover", "pressed"]:
		var s := Ui.box(Color.TRANSPARENT if x == "normal" else Ui.RAISED, 9, Color.TRANSPARENT, Vector2(12, 8))
		s.content_margin_left = 48
		b.add_theme_stylebox_override(x, s)
	b.pressed.connect(act)
	var tint := Color(Menu.COLORS.get(Menu.group_of(id), "4f9bf0"))
	b.draw.connect(func():
		Icons.draw(b, id, Vector2(14, (b.size.y - 20.0) / 2.0), 20.0, tint, 1.6)
		var g := T.t(Menu.group_of(id))
		b.draw_string(Ui.body, Vector2(b.size.x - Ui.body.get_string_size(g, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x - 14, b.size.y / 2.0 + 4), g, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Ui.FAINT))
	return b
