class_name Ui
extends RefCounted
## The game's look and its building blocks. Every helper translates its text.

const PAGE := Color("080e17") # behind everything
const NAV := Color("0b131e")
const CARD := Color("0f1822") # panels
const RAISED := Color("16212e") # buttons and fields
const LINE := Color("1d2936")
const EDGE := Color("2c3b4b") # the border of something to press or fill in
const INK := Color("e8eef5")
const SOFT := Color("93a4b8")
const FAINT := Color("66788c")
const ACCENT := Color("f97316") # what can be pressed, and what belongs to the player
const LINK := Color("ff9548")
const ON_ACCENT := Color("1a0d03")
const AMBER := Color("f0b23a") # time and attention
const GOOD := Color("37c98a")
const BAD := Color("ff6b61")
## orange, blue, aqua, yellow, magenta, green, violet, red: neighbours stay apart for every kind of colour vision
const SERIES := [Color("e76624"), Color("338ced"), Color("00a888"), Color("d28e05"), Color("e24d8b"), Color("0aac23"), Color("9887ef"), Color("eb6263")]

static var body: Font
static var bold: Font
static var head: Font

static func fonts() -> void:
	if body != null:
		return
	body = _font(["Inter", "Segoe UI Variable Text", "Segoe UI", "Noto Sans", "Ubuntu", "Helvetica Neue", "Arial"], 400)
	bold = _font(["Inter", "Segoe UI Variable Text", "Segoe UI", "Noto Sans", "Ubuntu", "Helvetica Neue", "Arial"], 600)
	head = _font(["Inter", "Segoe UI Variable Display", "Segoe UI", "Noto Sans", "Ubuntu", "Helvetica Neue", "Arial"], 600)

static func _font(names: Array, weight: int) -> Font:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(names)
	f.font_weight = weight
	f.antialiasing = TextServer.FONT_ANTIALIASING_LCD if OS.has_feature("windows") else TextServer.FONT_ANTIALIASING_GRAY
	var v := FontVariation.new()
	v.base_font = f
	v.opentype_features = {"tnum": 1} # figures of equal width don't jump while time runs
	return v

static func box(color: Color, radius := 8, border := Color.TRANSPARENT, pad := Vector2(12, 8), width := 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	if border.a > 0.0:
		s.border_color = border
		s.set_border_width_all(width)
	s.content_margin_left = pad.x
	s.content_margin_right = pad.x
	s.content_margin_top = pad.y
	s.content_margin_bottom = pad.y
	return s

static func theme() -> Theme:
	fonts()
	var t := Theme.new()
	t.default_font = body
	t.default_font_size = 15
	t.set_color("font_color", "Label", INK)
	var focus := box(Color.TRANSPARENT, 8, ACCENT, Vector2(12, 7), 2)
	focus.draw_center = false
	for c in ["Button", "OptionButton"]:
		t.set_stylebox("normal", c, box(RAISED, 7, EDGE, Vector2(13, 6)))
		t.set_stylebox("hover", c, box(Color("1c2937"), 7, ACCENT, Vector2(13, 6)))
		t.set_stylebox("pressed", c, box(Color("33241a"), 7, ACCENT, Vector2(13, 6)))
		t.set_stylebox("disabled", c, box(Color("111a25"), 7, LINE, Vector2(13, 6)))
		t.set_stylebox("focus", c, focus)
		for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			t.set_color(k, c, INK)
		t.set_color("font_disabled_color", c, FAINT)
	t.set_stylebox("normal", "LineEdit", box(Color("0b131d"), 7, EDGE, Vector2(11, 7)))
	t.set_stylebox("focus", "LineEdit", focus)
	t.set_color("font_color", "LineEdit", INK)
	t.set_color("font_placeholder_color", "LineEdit", FAINT)
	t.set_color("caret_color", "LineEdit", INK)
	t.set_color("selection_color", "LineEdit", Color("7a3d12"))
	t.set_stylebox("panel", "PopupMenu", box(Color("131e2a"), 8, EDGE, Vector2(8, 8)))
	t.set_stylebox("hover", "PopupMenu", box(Color("33241a"), 5, Color.TRANSPARENT, Vector2(6, 3)))
	t.set_color("font_color", "PopupMenu", INK)
	t.set_color("font_hover_color", "PopupMenu", INK)
	t.set_color("font_disabled_color", "PopupMenu", FAINT)
	t.set_constant("v_separation", "PopupMenu", 9)
	t.set_constant("h_separation", "PopupMenu", 8)
	var none := Image.create(12, 12, false, Image.FORMAT_RGBA8)
	t.set_icon("radio_unchecked", "PopupMenu", ImageTexture.create_from_image(none))
	t.set_icon("radio_checked", "PopupMenu", _dot())
	t.set_stylebox("panel", "TooltipPanel", box(Color("1c2937"), 6, EDGE, Vector2(10, 6)))
	t.set_color("font_color", "TooltipLabel", INK)
	t.set_font_size("font_size", "TooltipLabel", 14)
	for c in ["CheckBox", "CheckButton"]:
		for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			t.set_color(k, c, INK)
		t.set_color("font_disabled_color", c, FAINT)
		t.set_stylebox("focus", c, focus)
		for k in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
			t.set_stylebox(k, c, box(Color.TRANSPARENT if k != "hover" else Color("16212e"), 7, Color.TRANSPARENT, Vector2(2, 5)))
	for on in [true, false]:
		for off in [true, false]:
			t.set_icon(("checked" if on else "unchecked") + ("_disabled" if off else ""), "CheckButton", _switch(on, off))
	t.set_stylebox("grabber_area", "HSlider", box(ACCENT, 3, Color.TRANSPARENT, Vector2(3, 3)))
	t.set_stylebox("grabber_area_highlight", "HSlider", box(ACCENT, 3, Color.TRANSPARENT, Vector2(3, 3)))
	t.set_stylebox("slider", "HSlider", box(Color("243242"), 3, Color.TRANSPARENT, Vector2(3, 3)))
	for c in ["VScrollBar", "HScrollBar"]:
		t.set_stylebox("scroll", c, box(Color.TRANSPARENT, 4, Color.TRANSPARENT, Vector2(4, 4)))
		t.set_stylebox("grabber", c, box(Color("2b3a4a"), 4, Color.TRANSPARENT, Vector2(4, 4)))
		t.set_stylebox("grabber_highlight", c, box(Color("44586d"), 4, Color.TRANSPARENT, Vector2(4, 4)))
		t.set_stylebox("grabber_pressed", c, box(ACCENT, 4, Color.TRANSPARENT, Vector2(4, 4)))
	return t

## Stands before the entry of a list that is chosen now.
static func _dot() -> ImageTexture:
	var im := Image.create(48, 48, false, Image.FORMAT_RGBA8)
	for y in 48:
		for x in 48:
			var d := Vector2(x + 0.5, y + 0.5).distance_to(Vector2(24, 24))
			im.set_pixel(x, y, Color(ACCENT, clampf(14.0 - d, 0.0, 1.0)))
	im.resize(12, 12, Image.INTERPOLATE_LANCZOS)
	return ImageTexture.create_from_image(im)

## The picture of a switch: a pill with its knob on the side it stands.
static func _switch(on: bool, off: bool) -> ImageTexture:
	var k := 3 # drawn larger, then shrunk, for smooth edges
	var im := Image.create(38 * k, 20 * k, false, Image.FORMAT_RGBA8)
	var back := ACCENT if on else Color("2c3b4b")
	var knob := Color("fff4ea") if on else Color("a9b8c8")
	if off:
		back = back.lerp(CARD, 0.6)
		knob = knob.lerp(CARD, 0.5)
	for y in im.get_height():
		for x in im.get_width():
			var p := Vector2(x + 0.5, y + 0.5) / k
			var c := Color(back, 0.0)
			if p.distance_to(Vector2(clampf(p.x, 10.0, 28.0), 10.0)) <= 9.5:
				c = back
			if p.distance_to(Vector2(28.0 if on else 10.0, 10.0)) <= 6.8:
				c = knob
			im.set_pixel(x, y, c)
	im.resize(38, 20, Image.INTERPOLATE_LANCZOS)
	return ImageTexture.create_from_image(im)

# ---------- text ----------

static func text(s: String, vars := {}, size := 15, color := INK, font: Font = null) -> Label:
	var l := Label.new()
	l.text = T.t(s, vars)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if font != null:
		l.add_theme_font_override("font", font)
	return l

static func para(s: String, vars := {}, size := 15, color := INK) -> Label:
	var l := text(s, vars, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.custom_minimum_size.x = 60
	return l

static func soft(s: String, vars := {}, size := 14) -> Label:
	return para(s, vars, size, SOFT)

static func title(s: String, vars := {}, size := 19) -> Label:
	return text(s, vars, size, INK, head)

static func strong(s: String, vars := {}, size := 15, color := INK) -> Label:
	return text(s, vars, size, color, bold)

# ---------- layout ----------

static func col(items := [], gap := 10) -> VBoxContainer:
	var b := VBoxContainer.new()
	b.add_theme_constant_override("separation", gap)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i in items:
		b.add_child(i)
	return b

static func row(items := [], gap := 10) -> HBoxContainer:
	var b := HBoxContainer.new()
	b.add_theme_constant_override("separation", gap)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i in items:
		if i is Label:
			i.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.add_child(i)
	return b

static func flow(items := [], gap := 8) -> HFlowContainer:
	var b := HFlowContainer.new()
	b.add_theme_constant_override("h_separation", gap)
	b.add_theme_constant_override("v_separation", gap)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i in items:
		b.add_child(i)
	return b

static func grow(c: Control, ratio := 1.0) -> Control:
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_stretch_ratio = ratio
	return c

static func gap(h := 6.0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	return c

static func space() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return c

static func rule() -> ColorRect:
	var r := ColorRect.new()
	r.color = LINE
	r.custom_minimum_size = Vector2(0, 1)
	return r

static func panel(items: Array, pad := 18, gap_ := 10, color := CARD) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(color, 10, LINE if color == CARD else Color.TRANSPARENT, Vector2(pad, pad - 2)))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_child(col(items, gap_))
	return p

static func section(name: String, items: Array, vars := {}) -> PanelContainer:
	return panel([title(name, vars)] + items)

## Figures side by side in one band: [[label, value, note, color], ...]
static func figures(list: Array) -> PanelContainer:
	var r := row([], 0)
	for i in list.size():
		var f: Array = list[i]
		if i > 0:
			var v := ColorRect.new()
			v.color = LINE
			v.custom_minimum_size = Vector2(1, 0)
			r.add_child(v)
		var c := col([text(f[0], {}, 14, SOFT), text(f[1], {}, 23, f[3] if f.size() > 3 else INK, head)], 0)
		if f.size() > 2 and f[2] != "":
			c.add_child(text(f[2], {}, 13, SOFT))
		for l in c.get_children():
			l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			l.clip_text = true
			l.tooltip_text = l.text
			l.mouse_filter = Control.MOUSE_FILTER_PASS
		var m := MarginContainer.new()
		m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		m.add_theme_constant_override("margin_left", 0 if i == 0 else 16)
		m.add_theme_constant_override("margin_right", 12)
		m.add_child(c)
		r.add_child(m)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(CARD, 10, LINE, Vector2(18, 12)))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_child(r)
	return p

# ---------- controls ----------

static func button(s: String, action: Callable, kind := "", vars := {}) -> Button:
	var b := Button.new()
	b.text = T.t(s, vars)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(action)
	if kind == "main":
		b.add_theme_font_override("font", bold)
		b.add_theme_stylebox_override("normal", box(ACCENT, 7, Color.TRANSPARENT, Vector2(15, 7)))
		b.add_theme_stylebox_override("hover", box(Color("ff8a3d"), 7, Color.TRANSPARENT, Vector2(15, 7)))
		b.add_theme_stylebox_override("pressed", box(Color("d9620f"), 7, Color.TRANSPARENT, Vector2(15, 7)))
		for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(k, ON_ACCENT)
	elif kind == "danger":
		for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(k, BAD)
	elif kind == "link":
		b.add_theme_stylebox_override("normal", box(Color.TRANSPARENT, 5, Color.TRANSPARENT, Vector2(0, 2)))
		b.add_theme_stylebox_override("hover", box(Color("1c2937"), 5, Color.TRANSPARENT, Vector2(0, 2)))
		b.add_theme_stylebox_override("pressed", box(Color("33241a"), 5, Color.TRANSPARENT, Vector2(0, 2)))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(k, LINK)
	return b

static func disabled(b: Button, why: String) -> Button:
	if why != "":
		b.disabled = true
		b.tooltip_text = T.t(why)
	return b

## list: {key: text} in order. action gets the key.
static func pick(list: Dictionary, now: Variant, action: Callable) -> OptionButton:
	var o := OptionButton.new()
	var keys := list.keys()
	for i in keys.size():
		o.add_item(T.t(str(list[keys[i]])), i)
		if keys[i] == now:
			o.select(i)
	o.item_selected.connect(func(i): action.call(keys[i]))
	o.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	o.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	o.clip_text = true
	o.custom_minimum_size.x = 130
	var list_ := o.get_popup()
	list_.allow_search = true # typing the first letters jumps to an entry
	list_.about_to_popup.connect(func(): # never as high as the window: it rolls instead
		list_.max_size = Vector2i(100000, int(minf(o.get_viewport_rect().size.y * 0.55, 420.0) * o.get_window().content_scale_factor)))
	return o

static func entry(value: String, action: Callable, hint := "") -> LineEdit:
	var e := LineEdit.new()
	e.text = value
	e.placeholder_text = T.t(hint)
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	e.custom_minimum_size.x = 90
	e.text_changed.connect(action)
	return e

## A number typed or stepped. action gets the value after Enter, a step, or as soon as
## the player goes on to something else. The mark "typed" stands for text nobody has got yet.
static func number(value: float, low: float, high: float, step: float, action: Callable, full := "This is the most that is possible at the moment.") -> HBoxContainer:
	var e := LineEdit.new()
	var places := 0 if step >= 1.0 else 2
	var set_to := func(v: float):
		v = clampf(v, low, high)
		e.text = String.num(v, places)
		e.set_meta("typed", false)
		action.call(v)
	var take := func():
		if e.get_meta("typed", false):
			set_to.call(snappedf(read(e.text, value, places == 0), 1.0 if places == 0 else 0.01))
	e.text = String.num(value, places)
	e.set_meta("typed", false)
	e.custom_minimum_size.x = 96
	e.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	e.text_changed.connect(func(_s): e.set_meta("typed", true))
	e.focus_exited.connect(take)
	e.text_submitted.connect(func(_s): e.release_focus()) # the space bar belongs to time again
	var by := func(d: float): set_to.call(snappedf(read(e.text, value, places == 0) + d, step))
	# at its end, a button says so instead of staying silent
	return row([disabled(button("−", func(): by.call(-step)), "It can't be less than that." if value <= low else ""), e, disabled(button("+", func(): by.call(step)), full if value >= high else "")], 4)

## What somebody means by "1500", "1.500", "1 500" or "2,5"; without any number, what was there before.
static func read(s: String, before: float, whole: bool) -> float:
	s = s.replace(" ", "")
	if whole:
		var parts := s.replace(",", ".").split(".")
		if parts.size() > 1 and parts[0] != "" and Array(parts).slice(1).all(func(p): return p.length() == 3):
			s = "".join(parts)
	s = s.replace(",", ".")
	return s.to_float() if s.is_valid_float() else before

## A value between nothing and everything, such as a loudness.
static func slider(value: float, action: Callable, say := T.pct, step := 5.0) -> Control:
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 100.0
	s.step = step
	s.value = value * 100.0
	s.custom_minimum_size = Vector2(120, 26)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var n := text(say.call(value), {}, 14, SOFT)
	n.custom_minimum_size.x = 46
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	s.value_changed.connect(func(v: float):
		n.text = say.call(v / 100.0)
		action.call(v / 100.0))
	return row([grow(s), n], 10)

static func field(name: String, control: Control, help := "") -> VBoxContainer:
	var c := col([strong(name, {}, 14), control] if name != "" else [control], 4)
	if help != "":
		c.add_child(soft(help, {}, 13))
	return c

static func check(name: String, on: bool, action: Callable) -> CheckButton:
	var c := CheckButton.new()
	c.text = T.t(name)
	c.button_pressed = on
	c.toggled.connect(action)
	return c

static func bar(part: float, color := ACCENT, height := 8.0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(60, height)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.draw.connect(func():
		c.draw_style_box(box(Color("1d2936"), int(height / 2.0), Color.TRANSPARENT, Vector2.ZERO), Rect2(Vector2.ZERO, c.size))
		var w: float = clampf(part, 0.0, 1.0) * c.size.x
		if w > 1.0:
			c.draw_style_box(box(color, int(height / 2.0), Color.TRANSPARENT, Vector2.ZERO), Rect2(0, 0, maxf(w, height), c.size.y)))
	return c

## A named bar with its value. Without a name (in tables) the value stands beside the bar.
static func meter(name: String, value: String, part: float, color := ACCENT, vars := {}) -> Control:
	if name == "":
		var v := text(value, {}, 14)
		v.custom_minimum_size.x = 34
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		return row([v, bar(part, color)], 8)
	return col([row([grow(text(name, vars, 14, SOFT)), text(value, {}, 14, INK, bold)]), bar(part, color)], 4)

static func chip(s: String, color := SOFT, vars := {}) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(color.lerp(CARD, 0.8), 6, color.lerp(CARD, 0.45), Vector2(8, 2)))
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	p.add_child(text(s, vars, 13, color.lightened(0.22), bold))
	return p

## Two lines in one table cell: the first is cut when it's too long, the second wraps.
static func pair(first: String, second: String) -> VBoxContainer:
	var l := text(first, {}, 14)
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.tooltip_text = l.text
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	return col([l, soft(second, {}, 13)], 0)

## heads: [[text, width share, right?], ...]; rows: arrays of strings or controls.
static func table(heads: Array, rows: Array, empty := "Nothing here yet.") -> Control:
	if rows.is_empty():
		return soft(empty)
	var out := col([], 0)
	var line := func(cells: Array, header: bool) -> HBoxContainer:
		var r := row([], 12)
		for i in heads.size():
			var h: Array = heads[i]
			var c: Variant = cells[i]
			var cell: Control
			if c is PanelContainer:
				cell = row([c]) # a tag keeps its own width
			elif c is Control:
				cell = c
				if c is Label and h.size() > 2 and h[2]:
					c.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			else:
				var l := text(str(c), {}, 14, SOFT if header else INK, bold if header else null)
				l.clip_text = true
				l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
				l.tooltip_text = l.text
				l.mouse_filter = Control.MOUSE_FILTER_PASS
				if h.size() > 2 and h[2]:
					l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
				cell = l
			cell.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cell.size_flags_stretch_ratio = h[1]
			cell.custom_minimum_size.x = maxf(cell.custom_minimum_size.x, 30.0)
			r.add_child(cell)
		var m := MarginContainer.new()
		m.add_theme_constant_override("margin_top", 5)
		m.add_theme_constant_override("margin_bottom", 5)
		m.add_child(r)
		var h := HBoxContainer.new()
		h.add_child(m)
		m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		return h
	var named := heads.any(func(h): return h[0] != "")
	if named:
		out.add_child(line.call(heads.map(func(h): return h[0]), true))
	for r in rows:
		if named or out.get_child_count() > 0:
			out.add_child(rule())
		out.add_child(line.call(r, false))
	return out

static func scroll(content: Control) -> ScrollContainer:
	var s := ScrollContainer.new()
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var m := MarginContainer.new()
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.add_theme_constant_override("margin_right", 12)
	m.add_child(content)
	s.add_child(m)
	return s

static func score_color(v: float) -> Color:
	return GOOD if v >= 60.0 else (AMBER if v >= 40.0 else BAD)

## A small drawn portrait, the same for the same person every time.
static func face(seed_: int, size := 40.0, wears := Color.TRANSPARENT) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(size, size)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.draw.connect(func():
		if Look.own(seed_):
			_own_face(c, Look.unpack(seed_), size / 40.0, wears)
			return
		var r := RandomNumberGenerator.new()
		r.seed = seed_ * 7919 + 13
		var u: float = size / 40.0
		var skin: Color = [Color("f3cfb3"), Color("e3b18c"), Color("c98d63"), Color("9a6440"), Color("6b4329")][r.randi() % 5]
		var hair: Color = [Color("2a211d"), Color("5a3a22"), Color("a4672f"), Color("d8b46a"), Color("6d7478"), Color("8c3b26")][r.randi() % 6]
		var shirt: Color = SERIES[r.randi() % 8].darkened(0.1)
		if wears.a > 0.0:
			shirt = wears
		var style := r.randi() % 5
		c.draw_circle(Vector2(20, 20) * u, 20 * u, Color.from_hsv(r.randf(), 0.13, 0.95), true, -1.0, true)
		if style == 1 or style == 3:
			c.draw_circle(Vector2(20, 20) * u, 11.5 * u, hair, true, -1.0, true)
			c.draw_rect(Rect2(8.5 * u, 20 * u, 23 * u, 9 * u), hair)
		var body_ := PackedVector2Array()
		for i in 13:
			var a := PI + PI * i / 12.0
			body_.append(Vector2(20, 38) * u + Vector2(cos(a) * 13.0, sin(a) * 10.0) * u)
		c.draw_colored_polygon(body_, shirt)
		c.draw_rect(Rect2(17 * u, 24 * u, 6 * u, 7 * u), skin.darkened(0.08))
		c.draw_circle(Vector2(20, 18.5) * u, 8.6 * u, skin, true, -1.0, true)
		var cap := PackedVector2Array()
		for i in 13:
			var a := PI + PI * i / 12.0
			cap.append(Vector2(20, 17) * u + Vector2(cos(a) * 9.2, sin(a) * (8.6 if style != 2 else 10.5)) * u)
		if style != 4:
			c.draw_colored_polygon(cap, hair)
		c.draw_circle(Vector2(17, 20) * u, 1.1 * u, INK, true, -1.0, true)
		c.draw_circle(Vector2(23, 20) * u, 1.1 * u, INK, true, -1.0, true)
		if r.randi() % 4 == 0:
			c.draw_arc(Vector2(17, 20) * u, 2.7 * u, 0, TAU, 16, INK, u, true)
			c.draw_arc(Vector2(23, 20) * u, 2.7 * u, 0, TAU, 16, INK, u, true)
		c.draw_arc(Vector2(20, 21.6) * u, 3.0 * u, 0.5, PI - 0.5, 8, INK, u, true))
	return c

## A face the player put together: the same colours, more kinds of hair, and a beard.
static func _own_face(c: Control, d: Dictionary, u: float, wears: Color) -> void:
	var skin: Color = [Color("f3cfb3"), Color("e3b18c"), Color("c98d63"), Color("9a6440"), Color("6b4329")][d.skin]
	var hair: Color = [Color("2a211d"), Color("5a3a22"), Color("a4672f"), Color("d8b46a"), Color("6d7478"), Color("8c3b26")][d.hair]
	var shirt: Color = wears if wears.a > 0.0 else SERIES[d.shirt].darkened(0.1)
	c.draw_circle(Vector2(20, 20) * u, 20 * u, Color.from_hsv(d.shirt / 8.0, 0.13, 0.95), true, -1.0, true)
	if d.cut == 1:
		c.draw_circle(Vector2(20, 20) * u, 11.5 * u, hair, true, -1.0, true)
		c.draw_rect(Rect2(8.5 * u, 20 * u, 23 * u, 9 * u), hair)
	if d.cut == 2:
		c.draw_circle(Vector2(20, 6.6) * u, 4.4 * u, hair, true, -1.0, true)
	var body_ := PackedVector2Array()
	for i in 13:
		var a := PI + PI * i / 12.0
		body_.append(Vector2(20, 38) * u + Vector2(cos(a) * 13.0, sin(a) * 10.0) * u)
	c.draw_colored_polygon(body_, shirt)
	c.draw_rect(Rect2(17 * u, 24 * u, 6 * u, 7 * u), skin.darkened(0.08))
	c.draw_circle(Vector2(20, 18.5) * u, 8.6 * u, skin, true, -1.0, true)
	if d.beard:
		var beard := PackedVector2Array()
		for i in 13:
			var a := PI * i / 12.0
			beard.append(Vector2(20, 19.5) * u + Vector2(cos(a) * 8.4, sin(a) * 8.8) * u)
		c.draw_colored_polygon(beard, hair.lerp(skin, 0.12))
		c.draw_circle(Vector2(20, 19.2) * u, 6.3 * u, skin, true, -1.0, true)
	var cap := PackedVector2Array()
	for i in 13:
		var a := PI + PI * i / 12.0
		cap.append(Vector2(20, 17) * u + Vector2(cos(a) * 9.2, sin(a) * 8.6) * u)
	match d.cut:
		3:
			for i in 8:
				var a := PI + PI * i / 7.0
				c.draw_circle(Vector2(20, 15.5) * u + Vector2(cos(a) * 8.0, sin(a) * 6.4) * u, 3.7 * u, hair, true, -1.0, true)
		4:
			c.draw_colored_polygon(cap, hair.lerp(skin, 0.45))
		5:
			c.draw_colored_polygon(cap, hair)
			c.draw_circle(Vector2(25.5, 12.4) * u, 4.4 * u, hair, true, -1.0, true)
		_:
			c.draw_colored_polygon(cap, hair)
	for x in [17.0, 23.0]:
		c.draw_circle(Vector2(x, 20) * u, 1.1 * u, INK if skin.get_luminance() < 0.2 else Color("1d2229"), true, -1.0, true)
		if d.glasses == 1:
			c.draw_arc(Vector2(x, 20) * u, 2.7 * u, 0, TAU, 16, Color("1d2229"), u, true)
		elif d.glasses == 2:
			c.draw_rect(Rect2((x - 2.9) * u, 18.0 * u, 5.8 * u, 4.2 * u), Color("1d2229"), false, u)
	if d.glasses:
		c.draw_line(Vector2(19.5, 19.8) * u, Vector2(20.5, 19.8) * u, Color("1d2229"), u)
	c.draw_arc(Vector2(20, 21.6) * u, 3.0 * u, 0.5, PI - 0.5, 8, Color("1d2229"), u, true)

## The company's mark: one of six shapes in its colour.
static func draw_mark(c: CanvasItem, kind: int, color: Color, at: Vector2, s: float) -> void:
	var p := func(list: Array) -> PackedVector2Array: return PackedVector2Array(list.map(func(v): return at + v * s))
	match kind % 6:
		0:
			c.draw_colored_polygon(p.call([Vector2(0, -1), Vector2(0.87, -0.5), Vector2(0.87, 0.5), Vector2(0, 1), Vector2(-0.87, 0.5), Vector2(-0.87, -0.5)]), color)
			c.draw_circle(at, s * 0.36, Color.WHITE, true, -1.0, true)
		1:
			for i in 3:
				c.draw_rect(Rect2(at + Vector2(-0.9 + i * 0.65, 0.9 - (i + 1) * 0.6) * s, Vector2(0.5, (i + 1) * 0.6) * s), color)
		2:
			c.draw_circle(at, s, color, true, -1.0, true)
			c.draw_circle(at + Vector2(0.32, -0.32) * s, s * 0.5, Color.WHITE, true, -1.0, true)
		3:
			c.draw_colored_polygon(p.call([Vector2(0, -1), Vector2(1, 0.8), Vector2(0, 0.35), Vector2(-1, 0.8)]), color)
		4:
			for i in 4:
				var a := TAU * i / 4.0 + PI / 4.0
				c.draw_circle(at + Vector2(cos(a), sin(a)) * s * 0.58, s * 0.4, color, true, -1.0, true)
		5:
			c.draw_arc(at, s * 0.75, 0.6, TAU - 0.6, 32, color, s * 0.38, true)
			c.draw_circle(at, s * 0.24, color, true, -1.0, true)

static func mark(kind: int, color: Color, size := 34.0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(size, size)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.draw.connect(func(): draw_mark(c, kind, color, c.size / 2.0, minf(c.size.x, c.size.y) * 0.46))
	return c
