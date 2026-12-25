class_name Handset
extends Control
## What customers see of a product: its icon among others, and its first page.
## In the years before clever telephones, both are windows on a monitor.

var look := {}
var title := ""
var line := "" # what is written on the first page
var page := false # the first page, or the icon among the others
var persona := {}
var _t := 0.0

static func of(look_: Dictionary, title_: String, page_: bool, line_ := "", persona_ := {}) -> Handset:
	var h := Handset.new()
	h.look = look_
	h.title = title_
	h.page = page_
	h.line = line_
	h.persona = persona_
	h.custom_minimum_size = Vector2(212, 408) if Era.year >= 2008.0 else Vector2(320, 250)
	h.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return h

func _process(delta: float) -> void:
	_t += delta
	if is_visible_in_tree() and look.get("glyph", "") == "face":
		queue_redraw()

static func _panel(c: CanvasItem, r: Rect2, color: Color, radius: float, edge := Color.TRANSPARENT, wide := 0, shadow := 0) -> void:
	var b := StyleBoxFlat.new()
	b.bg_color = color
	b.set_corner_radius_all(int(radius))
	b.border_color = edge
	b.set_border_width_all(wide)
	b.shadow_size = shadow
	b.shadow_color = Color(0, 0, 0, 0.28)
	b.shadow_offset = Vector2(0, shadow * 0.4)
	b.anti_aliasing_size = 0.8
	c.draw_style_box(b, r)

## The icon itself, in the manner of its time.
static func icon(c: CanvasItem, r: Rect2, d: Dictionary, persona_ := {}, t := 0.0) -> void:
	var a := Color(d.a)
	var b := Color(d.b)
	var s := r.size.x
	match d.style:
		"pixel":
			c.draw_rect(r, a.darkened(0.45))
			c.draw_rect(r.grow(-s * 0.06), a)
			c.draw_rect(Rect2(r.position + Vector2(s, s) * 0.06, Vector2(s * 0.88, s * 0.06)), a.lightened(0.35))
		"gloss":
			_panel(c, r, a.darkened(0.12), s * 0.2, a.darkened(0.4), 1)
			_panel(c, Rect2(r.position + Vector2(s * 0.04, s * 0.03), Vector2(s * 0.92, s * 0.44)), Color(1, 1, 1, 0.34), s * 0.18)
		"flat": _panel(c, r, a, s * 0.2)
		"soft":
			_panel(c, r, a, s * 0.26, Color.TRANSPARENT, 0, int(s * 0.13))
			_panel(c, Rect2(r.position, Vector2(s, s * 0.5)), Color(1, 1, 1, 0.07), s * 0.26)
		"glass":
			_panel(c, r, Color(a, 0.72), s * 0.28, Color(1, 1, 1, 0.55), maxi(1, int(s * 0.02)), int(s * 0.08))
			_panel(c, r.grow(-s * 0.13), Color(1, 1, 1, 0.13), s * 0.2)
		"paper":
			_panel(c, r, a, s * 0.1, b.lerp(a, 0.25), maxi(1, int(s * 0.03)))
	if d.glyph == "face" and persona_.get("on", false):
		Mask.paint(c, persona_, r.get_center() + Vector2(0, s * 0.04), s * 0.29, t)
	else:
		glyph(c, d.glyph, r.get_center(), s * 0.3, b)

static func glyph(c: CanvasItem, kind: String, at: Vector2, s: float, color: Color) -> void:
	var w := maxf(1.5, s * 0.17)
	var line := func(p: Array) -> void:
		var q := PackedVector2Array()
		for i in range(0, p.size(), 2):
			q.append(at + Vector2(p[i], p[i + 1]) * s)
		c.draw_polyline(q, color, w, true)
	match kind:
		"bubble":
			_panel(c, Rect2(at + Vector2(-0.95, -0.8) * s, Vector2(1.9, 1.3) * s), color, s * 0.35)
			c.draw_colored_polygon(PackedVector2Array([at + Vector2(-0.5, 0.4) * s, at + Vector2(0.1, 0.4) * s, at + Vector2(-0.6, 0.98) * s]), color)
		"spark":
			var q := PackedVector2Array()
			for i in 8:
				q.append(at + Vector2.from_angle(TAU * i / 8.0 - PI / 2.0) * s * (1.05 if i % 2 == 0 else 0.3))
			c.draw_colored_polygon(q, color)
		"code":
			line.call([-0.45, -0.6, -1.0, 0.0, -0.45, 0.6])
			line.call([0.45, -0.6, 1.0, 0.0, 0.45, 0.6])
			line.call([0.18, -0.75, -0.18, 0.75])
		"book":
			line.call([0.0, -0.55, -0.45, -0.75, -1.0, -0.65, -1.0, 0.6, -0.45, 0.5, 0.0, 0.7, 0.45, 0.5, 1.0, 0.6, 1.0, -0.65, 0.45, -0.75, 0.0, -0.55, 0.0, 0.7])
		"bars":
			for k in 3:
				var h: float = [0.8, 1.7, 1.25][k]
				_panel(c, Rect2(at + Vector2(-0.9 + k * 0.65, 0.85 - h) * s, Vector2(0.46, h) * s), color, s * 0.08)
		"brush":
			line.call([0.95, -0.95, 0.1, 0.1])
			c.draw_circle(at + Vector2(-0.25, 0.42) * s, s * 0.4, color, true, -1.0, true)
			c.draw_colored_polygon(PackedVector2Array([at + Vector2(-0.6, 0.25) * s, at + Vector2(-0.3, 0.8) * s, at + Vector2(-1.0, 0.95) * s]), color)
		"wave":
			for k in 5:
				var h: float = [0.35, 0.95, 0.6, 0.85, 0.3][k]
				line.call([-0.9 + k * 0.45, -h, -0.9 + k * 0.45, h])
		"case":
			_panel(c, Rect2(at + Vector2(-1.0, -0.5) * s, Vector2(2.0, 1.35) * s), color, s * 0.18)
			line.call([-0.38, -0.5, -0.38, -0.9, 0.38, -0.9, 0.38, -0.5])
		"flask":
			line.call([-0.3, -0.95, -0.3, -0.2, -0.85, 0.75, -0.7, 0.95, 0.7, 0.95, 0.85, 0.75, 0.3, -0.2, 0.3, -0.95])
			line.call([-0.5, -0.95, 0.5, -0.95])
			line.call([-0.55, 0.4, 0.55, 0.4])
		"gear":
			for i in 8:
				var d := Vector2.from_angle(TAU * i / 8.0)
				c.draw_line(at + d * s * 0.6, at + d * s * 1.02, color, w * 1.7, true)
			c.draw_arc(at, s * 0.55, 0, TAU, 32, color, w * 1.6, true)
		"heart":
			var q := PackedVector2Array()
			for i in 40:
				var a := TAU * i / 40.0
				q.append(at + Vector2(pow(sin(a), 3.0) * 16.0, -(13.0 * cos(a) - 5.0 * cos(2 * a) - 2.0 * cos(3 * a) - cos(4 * a))) / 17.0 * s)
			c.draw_colored_polygon(q, color)
		"arm":
			line.call([-0.9, 0.95, 0.1, 0.95])
			line.call([-0.4, 0.95, -0.4, 0.2, 0.25, -0.65, 0.85, -0.3])
			for p in [Vector2(-0.4, 0.2), Vector2(0.25, -0.65)]:
				c.draw_circle(at + p * s, s * 0.2, color, true, -1.0, true)
			line.call([0.75, 0.05, 0.85, -0.3, 1.1, -0.1])
		"star":
			c.draw_circle(at, s * 0.52, color, true, -1.0, true)
			var q := PackedVector2Array()
			for i in 33:
				var a := TAU * i / 32.0
				q.append(at + Vector2(cos(a) * 1.08, sin(a) * 0.32).rotated(-0.42) * s)
			c.draw_polyline(q, color, w * 0.62, true)
		_: c.draw_circle(at, s * 0.8, color, true, -1.0, true)

func _draw() -> void:
	if look.is_empty():
		return
	var phone := Era.year >= 2008.0
	var r := Rect2(Vector2.ZERO, size)
	if phone:
		_panel(self, r, Color("0b0e13"), 30, Color("3a4454"), 2)
		r = r.grow(-9)
		_panel(self, r, _ground(), 22)
	else:
		_panel(self, r, Color("c9c3b4"), 8, Color("8e8878"), 2)
		r = r.grow(-14)
		draw_rect(r, _ground())
		draw_rect(Rect2(r.position, Vector2(r.size.x, 18)), Color("3c5a8c"))
		draw_string(Ui.bold, r.position + Vector2(7, 14), title if page else T.t("Desktop"), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 40, 11, Color.WHITE)
		draw_rect(Rect2(r.end.x - 16, r.position.y + 3, 12, 12), Color("c9c3b4"))
		r = Rect2(r.position + Vector2(0, 18), r.size - Vector2(0, 18))
	if page:
		_first(r)
	else:
		_desk(r, phone)

func _ground() -> Color:
	if not page:
		return Color("24384f")
	return {"glass": Color(look.a).lerp(Color("e9eef5"), 0.78), "paper": Color("f3eee2"), "pixel": Color("e4e2da")}.get(look.style, Color("fbfcfd"))

func _desk(r: Rect2, phone: bool) -> void:
	for k in 2: # hills at the lower edge
		var hill := PackedVector2Array()
		for i in 25:
			hill.append(Vector2(r.position.x + r.size.x * i / 24.0, r.end.y - 48 + k * 14 - sin(i * 0.33 + k * 1.7) * 9.0))
		hill.append(Vector2(r.end.x, r.end.y - 21))
		hill.append(Vector2(r.position.x, r.end.y - 21))
		draw_colored_polygon(hill, Color("35546b").darkened(k * 0.16))
	var ground := StyleBoxFlat.new()
	ground.bg_color = Color("35546b").darkened(0.16)
	ground.corner_radius_bottom_left = 22 if phone else 0
	ground.corner_radius_bottom_right = 22 if phone else 0
	draw_style_box(ground, Rect2(r.position.x, r.end.y - 22, r.size.x, 22))
	var wide := 3 if phone else 4
	var s := 46.0
	var gap := (r.size.x - wide * s) / (wide + 1)
	var others := ["5f6b7a", "9aa3ad", "4d7a5f", "a08560", "6d5f8a", "8a5f5f", "4f7a8a"]
	for k in (9 if phone else 8):
		var at := r.position + Vector2(gap + (k % wide) * (s + gap), 34 + (k / wide) * 78)
		if k == 4:
			icon(self, Rect2(at, Vector2(s, s)), look, persona, _t)
			var n := title.left(13)
			var w := Ui.bold.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
			draw_string(Ui.bold, at + Vector2((s - w) / 2.0, s + 15), n, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.WHITE)
		else:
			_panel(self, Rect2(at, Vector2(s, s)), Color(others[(k * 3) % others.size()], 0.72), 10)
			_panel(self, Rect2(at + Vector2(11, 15), Vector2(24, 5)), Color(1, 1, 1, 0.32), 2)
			_panel(self, Rect2(at + Vector2(11, 25), Vector2(16, 5)), Color(1, 1, 1, 0.24), 2)
			_panel(self, Rect2(at + Vector2(8, s + 7), Vector2(30, 4)), Color(1, 1, 1, 0.22), 2)

func _first(r: Rect2) -> void:
	var a := Color(look.a)
	var b := Color(look.b)
	var ink := Color("1d2530")
	var pale := a.lerp(Color.WHITE, 0.84)
	var round_: float = {"pixel": 0.0, "gloss": 7.0, "flat": 8.0, "soft": 14.0, "glass": 16.0, "paper": 3.0}[look.style]
	var shade: int = 5 if look.style in ["soft", "glass"] else 0
	var edge := Color(a.darkened(0.3), 0.5) if look.style in ["pixel", "paper", "gloss"] else Color.TRANSPARENT
	var block := func(x: float, y: float, w: float, h: float, c: Color) -> void:
		_panel(self, Rect2(r.position + Vector2(x, y), Vector2(w, h)), c, round_, edge, 1 if edge.a > 0.0 else 0, shade)
	var wide := r.size.x
	block.call(0, 0, wide, 44, a)
	icon(self, Rect2(r.position + Vector2(10, 9), Vector2(26, 26)), {"a": Color(b, 1.0).to_html(false), "b": a.to_html(false), "style": "flat", "glyph": look.glyph}, persona, _t)
	draw_string(Ui.bold, r.position + Vector2(44, 28), title, HORIZONTAL_ALIGNMENT_LEFT, wide - 54, 14, b)
	var y := 62.0
	var low := r.size.y - 12.0
	match look.page:
		"talk":
			var face := persona.get("on", false) as bool
			if face:
				Mask.paint(self, persona, r.position + Vector2(wide / 2.0, y + 44), 27.0, _t)
				y += 86
			else:
				y += 30
			var f := Ui.body
			draw_multiline_string(f, r.position + Vector2(18, y + 14), line, HORIZONTAL_ALIGNMENT_CENTER, wide - 36, 13, 3, ink)
			block.call(14, low - 40, wide - 28, 34, pale)
			draw_circle(r.position + Vector2(wide - 32, low - 23), 10, a, true, -1.0, true)
		"tiles":
			var h := (low - y - 16) / 3.0
			for k in 5:
				var full := k == 0
				var at := Vector2(14 if full or k % 2 == 1 else wide / 2.0 + 4, y + (0.0 if full else ((k - 1) / 2 + 1) * (h + 6)))
				block.call(at.x, at.y, wide - 28 if full else wide / 2.0 - 18, h, a.lerp(b, 0.12 * k) if full else pale.lerp(a, 0.1 * k))
				glyph(self, look.glyph if full and look.glyph != "face" else ["heart", "book", "wave", "brush", "bubble"][k], r.position + at + Vector2((wide - 28 if full else wide / 2.0 - 18) / 2.0, h / 2.0), minf(17.0, h * 0.26), b if full else a.darkened(0.15))
		"board":
			for k in 2:
				block.call(14 + k * (wide / 2.0 - 10), y, wide / 2.0 - 18, 52, pale)
				draw_string(Ui.bold, r.position + Vector2(24 + k * (wide / 2.0 - 10), y + 34), ["84 %", "1,207"][k], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, a.darkened(0.25))
			block.call(14, y + 60, wide - 28, low - y - 66, pale)
			var q := PackedVector2Array()
			for k in 12:
				q.append(r.position + Vector2(26 + k * (wide - 52) / 11.0, low - 24 - (low - y - 116) * [0.1, 0.2, 0.16, 0.35, 0.3, 0.5, 0.44, 0.6, 0.72, 0.66, 0.86, 0.95][k]))
			draw_polyline(q, a, 2.5, true)
		"gallery":
			var h := (low - y - 12) / 3.0
			for k in 6:
				var at := Vector2(14 + (k % 2) * (wide / 2.0 - 10), y + k / 2 * (h + 6))
				block.call(at.x, at.y, wide / 2.0 - 18, h, a.lerp([Color("f2b632"), Color("2fb39a"), Color("8d79d6"), Color("e25d7c"), Color("4f9bf0"), Color("76b84e")][k], 0.55))
				draw_circle(r.position + at + Vector2(wide / 4.0 - 9, h * 0.62), h * 0.24, Color(1, 1, 1, 0.3), true, -1.0, true)
		"steps":
			block.call(14, y, wide - 28, 8, pale)
			_panel(self, Rect2(r.position + Vector2(14, y), Vector2((wide - 28) * 0.4, 8)), a, 4)
			draw_multiline_string(Ui.bold, r.position + Vector2(18, y + 36), line, HORIZONTAL_ALIGNMENT_LEFT, wide - 36, 13, 3, ink)
			for k in 3:
				if y + 84 + k * 42 < low - 44:
					block.call(14, y + 80 + k * 42, wide - 28, 34, pale if k != 1 else a.lerp(Color.WHITE, 0.55))
					draw_circle(r.position + Vector2(32, y + 97 + k * 42), 6, a, k == 1, -1.0 if k == 1 else 1.5, true)
			block.call(wide / 2.0 - 4, low - 36, wide / 2.0 - 10, 30, a)
