class_name Mask
extends Control
## The face of the company's models, drawn from a few choices: as a picture
## that blinks and looks around, and as a figure for the 3D world.

const SHAPES := {"orb": "Ball", "cube": "Cube", "drop": "Drop", "cat": "Cat", "star": "Star", "ghost": "Ghost", "cloud": "Cloud", "bean": "Bean"}
const EYES := {"dots": "Dots", "big": "Big and round", "bars": "Two lines", "sleepy": "Sleepy", "visor": "Visor", "one": "Only one"}
const MOUTHS := {"smile": "Smile", "calm": "Straight", "open": "Laughing", "cat": "Like a cat", "none": "No mouth"}
const EXTRAS := {"none": "Nothing", "antenna": "Antenna", "leaf": "Leaf", "glasses": "Glasses", "bow": "Bow tie", "cap": "Cap", "crown": "Crown", "cheeks": "Red cheeks"}
const COLORS := ["4f9bf0", "2fb39a", "8d79d6", "e8743b", "e25d7c", "f2b632", "5f6b7a", "76b84e", "f4f6f8", "2a2f3a"]
const DARK := Color("1b222d")

var who := {}
var talking := 0.0 # how long it still moves its mouth
var _t := 0.0

static func of(p: Dictionary, size_ := 40.0) -> Mask:
	var m := Mask.new()
	m.who = p
	m.custom_minimum_size = Vector2(size_, size_)
	m.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m._t = absi(hash(p.get("name", ""))) % 100 / 10.0
	return m

func _process(delta: float) -> void:
	_t += delta
	talking = maxf(0.0, talking - delta)
	if is_visible_in_tree():
		queue_redraw()

func _draw() -> void:
	paint(self, who, size / 2.0 + Vector2(0, size.y * 0.06), minf(size.x, size.y) * 0.4, _t, talking)

static func _outline(shape: String, t := 0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 72:
		var a := TAU * i / 72.0
		var c := cos(a)
		var s := sin(a)
		var p := Vector2(c, s)
		match shape:
			"cube": p = p / pow(pow(absf(c), 5.0) + pow(absf(s), 5.0), 0.2) * 0.92
			"drop": p = Vector2(c * (1.0 if s > 0.0 else pow(1.0 + s, 0.62)) * 0.94, s * (0.94 if s > 0.0 else 1.24) + 0.05)
			"cat": p = p / pow(pow(absf(c), 2.5) + pow(absf(s), 2.5), 0.4) * Vector2(1.02, 0.9) + Vector2(0, 0.08)
			"star": p = p * (0.86 + 0.2 * cos(5.0 * (a + PI / 2.0)))
			"ghost":
				p = Vector2(c * 0.92, s) if s < 0.0 else Vector2(clampf(c * 1.5, -1.0, 1.0) * 0.92, minf(1.0, s * 2.2) * (0.9 + 0.09 * cos(c * 9.0 + t * 2.5)))
			"cloud": p = Vector2(c * 1.1, s * 0.86) * (0.88 + 0.13 * absf(sin(a * 3.0 + 0.5)))
			"bean": p = Vector2(c * 0.8 + 0.12 * cos(s * 1.8) - 0.06, s * 1.04)
		out.append(p)
	return out

static func _fill(c: CanvasItem, pts: PackedVector2Array, at: Vector2, k: Vector2, color: Color) -> void:
	var q := PackedVector2Array()
	for p in pts:
		q.append(at + p * k)
	c.draw_colored_polygon(q, color)
	q.append(q[0])
	c.draw_polyline(q, color, 1.2, true)

static func paint(c: CanvasItem, p: Dictionary, at: Vector2, s: float, t := 0.0, talk := 0.0) -> void:
	var body := Color(p.get("color", COLORS[0]))
	var light := Color(p.get("light", "eaf4ff"))
	var shape: String = p.get("shape", "orb")
	var extra: String = p.get("extra", "none")
	var bob := Vector2(0, sin(t * 1.6) * s * 0.03)
	at += bob
	var pts := _outline(shape, t)
	if extra == "antenna":
		var tip := at + Vector2(sin(t * 2.1) * s * 0.08, -s * 1.48)
		c.draw_line(at + Vector2(0, -s * 0.8), tip, body.darkened(0.35), maxf(1.5, s * 0.07), true)
		c.draw_circle(tip, s * 0.15, light, true, -1.0, true)
	if shape == "cat":
		for x in [-1.0, 1.0]:
			c.draw_colored_polygon(PackedVector2Array([at + Vector2(x * 0.96, -0.25) * s, at + Vector2(x * 0.9, -1.16) * s, at + Vector2(x * 0.3, -0.76) * s]), body)
			c.draw_colored_polygon(PackedVector2Array([at + Vector2(x * 0.84, -0.45) * s, at + Vector2(x * 0.82, -0.94) * s, at + Vector2(x * 0.48, -0.7) * s]), light.lerp(body, 0.35))
	_fill(c, pts, at + Vector2(0, s * 0.05), Vector2(s, s), body.darkened(0.28))
	_fill(c, pts, at - Vector2(0, s * 0.02), Vector2(s, s) * 0.97, body)
	_fill(c, _outline("orb"), at + Vector2(-0.38, -0.5) * s, Vector2(0.3, 0.16) * s, Color(body.lightened(0.45), 0.55))
	var blink := 0.12 if fmod(t, 4.3) < 0.13 or fmod(t + 1.9, 9.7) < 0.12 else 1.0
	var glance := Vector2(sin(t * 0.43) * 0.05, sin(t * 0.31) * 0.03) * s
	var ink := DARK if body.get_luminance() > 0.13 else light
	var eyes: String = p.get("eyes", "dots")
	match eyes:
		"visor":
			var r := Rect2(at + Vector2(-0.66, -0.34) * s, Vector2(1.32, 0.46) * s)
			var b := StyleBoxFlat.new()
			b.bg_color = DARK
			b.set_corner_radius_all(int(s * 0.2))
			c.draw_style_box(b, r)
			for x in [-0.3, 0.3]:
				c.draw_circle(at + Vector2(x, -0.11) * s + glance, s * 0.1 * maxf(blink, 0.3), light, true, -1.0, true)
		"one":
			_fill(c, _outline("orb"), at + Vector2(0, -0.14) * s, Vector2(0.36, 0.36 * blink) * s, light)
			if blink > 0.5:
				c.draw_circle(at + Vector2(0, -0.14) * s + glance * 1.8, s * 0.17, DARK, true, -1.0, true)
		_:
			for x in [-0.36, 0.36]:
				var e := at + Vector2(x, -0.12) * s
				match eyes:
					"big":
						_fill(c, _outline("orb"), e, Vector2(0.25, 0.27 * blink) * s, Color.WHITE)
						if blink > 0.5:
							c.draw_circle(e + glance * 1.5, s * 0.14, DARK, true, -1.0, true)
							c.draw_circle(e + glance * 1.5 + Vector2(-0.05, -0.05) * s, s * 0.045, Color.WHITE, true, -1.0, true)
					"bars": c.draw_line(e + glance + Vector2(0, -0.17 * blink) * s, e + glance + Vector2(0, 0.17 * blink) * s, ink, maxf(2.0, s * 0.13), true)
					"sleepy": c.draw_arc(e + Vector2(0, -0.04) * s, s * 0.17, 0.25, PI - 0.25, 14, ink, maxf(1.6, s * 0.075), true)
					_: _fill(c, _outline("orb"), e + glance, Vector2(0.12, 0.15 * blink) * s, ink)
	var m := at + Vector2(0, 0.34) * s
	var wide := maxf(1.6, s * 0.075)
	if talk > 0.0:
		_fill(c, _outline("orb"), m + Vector2(0, 0.03) * s, Vector2(0.17, 0.05 + 0.1 * absf(sin(t * 13.0))) * s, ink)
	else:
		match p.get("mouth", "smile"):
			"smile": c.draw_arc(m - Vector2(0, 0.12) * s, s * 0.27, 0.45, PI - 0.45, 18, ink, wide, true)
			"calm": c.draw_line(m - Vector2(0.18, 0) * s, m + Vector2(0.18, 0) * s, ink, wide, true)
			"open":
				var half := PackedVector2Array()
				for i in 19:
					half.append(m + Vector2(cos(PI * i / 18.0) * 0.27, sin(PI * i / 18.0) * 0.24 - 0.05) * s)
				c.draw_colored_polygon(half, ink)
				c.draw_circle(m + Vector2(0, 0.1) * s, s * 0.075, Color("e2606b"), true, -1.0, true)
			"cat":
				for x in [-0.11, 0.11]:
					c.draw_arc(m + Vector2(x, -0.04) * s, s * 0.11, 0.0, PI, 12, ink, wide * 0.9, true)
	match extra:
		"cheeks":
			for x in [-0.62, 0.62]:
				_fill(c, _outline("orb"), at + Vector2(x, 0.18) * s, Vector2(0.14, 0.09) * s, Color("f0718a", 0.75))
		"glasses":
			for x in [-0.36, 0.36]:
				c.draw_arc(at + Vector2(x, -0.12) * s, s * 0.29, 0, TAU, 28, DARK if body.get_luminance() > 0.2 else Color("dfe5ec"), wide * 0.8, true)
			c.draw_line(at + Vector2(-0.08, -0.14) * s, at + Vector2(0.08, -0.14) * s, DARK if body.get_luminance() > 0.2 else Color("dfe5ec"), wide * 0.8, true)
		"bow":
			var q := at + Vector2(0, 0.86) * s
			for x in [-1.0, 1.0]:
				c.draw_colored_polygon(PackedVector2Array([q, q + Vector2(x * 0.36, -0.2) * s, q + Vector2(x * 0.36, 0.2) * s]), Color("d8443f"))
			c.draw_circle(q, s * 0.09, Color("a92f2b"), true, -1.0, true)
		"leaf":
			var q := at + Vector2(0, -0.86) * s
			c.draw_line(q + Vector2(0, 0.1) * s, q + Vector2(0.02, -0.26) * s, Color("4b7d38"), wide, true)
			for x in [-1.0, 1.0]:
				_fill(c, _outline("orb"), q + Vector2(x * 0.22, -0.32 + sin(t * 1.7 + x) * 0.02) * s, Vector2(0.24, 0.12) * s, Color("76b84e").darkened(0.12 if x < 0.0 else 0.0))
		"cap":
			var half := PackedVector2Array()
			for i in 19:
				half.append(at + Vector2(-cos(PI * i / 18.0) * 0.72, -sin(PI * i / 18.0) * 0.52 - 0.52) * s)
			c.draw_colored_polygon(half, Color("d8443f"))
			c.draw_line(at + Vector2(-0.1, -0.52) * s, at + Vector2(1.08, -0.46) * s, Color("a92f2b"), s * 0.13, true)
		"crown":
			var q := PackedVector2Array()
			for x in [[-0.48, -0.72], [-0.56, -1.22], [-0.24, -0.98], [0.0, -1.32], [0.24, -0.98], [0.56, -1.22], [0.48, -0.72]]:
				q.append(at + Vector2(x[0], x[1]) * s)
			c.draw_colored_polygon(q, Color("f2b632"))
			for x in [-0.56, 0.0, 0.56]:
				c.draw_circle(at + Vector2(x, -1.24 if x != 0.0 else -1.34) * s, s * 0.07, Color("ffd97a"), true, -1.0, true)

# ---------- in three dimensions ----------

## The same character as a figure about 1.3 high, looking towards +z, standing on y = 0 of the mold's place.
static func figure(m: Mold, p: Dictionary, at: Vector3, k := 1.0) -> void:
	var body := Color(p.get("color", COLORS[0]))
	var light := Color(p.get("light", "eaf4ff"))
	var c := at + Vector3(0, 0.66, 0) * k
	var deep := 0.44
	m.look(0.38, 0.05)
	match p.get("shape", "orb"):
		"cube": m.box(c, Vector3(0.96, 0.94, 0.86) * k, body, 0.16 * k)
		"drop":
			m.ball(c - Vector3(0, 0.05, 0) * k, Vector3(0.48, 0.46, 0.46) * k, body, 24)
			m.rod(c + Vector3(0, 0.2, 0) * k, c + Vector3(0, 0.72, 0) * k, 0.39 * k, body, 24, 0.02 * k)
		"cat":
			m.ball(c, Vector3(0.52, 0.46, 0.45) * k, body, 24)
			for x in [-1.0, 1.0]:
				m.rod(c + Vector3(x * 0.28, 0.24, 0) * k, c + Vector3(x * 0.42, 0.66, 0) * k, 0.18 * k, body, 14, 0.02 * k)
		"star":
			m.ball(c, Vector3(0.4, 0.4, 0.38) * k, body, 20)
			for i in 5:
				var a := PI / 2.0 + TAU * i / 5.0
				m.rod(c + Vector3(cos(a), sin(a), 0) * 0.2 * k, c + Vector3(cos(a), sin(a), 0) * 0.62 * k, 0.26 * k, body, 14, 0.08 * k)
		"ghost":
			m.ball(c + Vector3(0, 0.08, 0) * k, Vector3(0.46, 0.46, 0.44) * k, body, 24)
			m.rod(c + Vector3(0, 0.08, 0) * k, c - Vector3(0, 0.42, 0) * k, 0.46 * k, body, 24, 0.48 * k)
			for i in 7:
				var a := TAU * i / 7.0
				m.ball(c + Vector3(cos(a) * 0.37, -0.44, sin(a) * 0.37) * k, Vector3(0.13, 0.12, 0.13) * k, body, 10)
		"cloud":
			m.ball(c, Vector3(0.46, 0.4, 0.42) * k, body, 20)
			for q in [Vector3(-0.38, -0.12, 0), Vector3(0.38, -0.12, 0), Vector3(-0.22, 0.24, -0.04), Vector3(0.24, 0.2, -0.04), Vector3(0, -0.2, 0.06)]:
				m.ball(c + q * k, Vector3(0.28, 0.25, 0.28) * k, body, 16)
		"bean":
			m.ball(c + Vector3(0.04, 0.16, 0) * k, Vector3(0.38, 0.42, 0.38) * k, body, 22)
			m.ball(c + Vector3(-0.02, -0.18, 0) * k, Vector3(0.42, 0.4, 0.4) * k, body, 22)
			deep = 0.38
		_: m.ball(c, Vector3(0.48, 0.48, 0.46) * k, body, 26)
	if p.get("shape", "") == "star":
		deep = 0.36
	for x in [-1.0, 1.0]: # small hands and feet
		m.ball(c + Vector3(x * 0.62, -0.1, 0.08) * k, Vector3(0.12, 0.12, 0.12) * k, body.darkened(0.12), 12)
		m.ball(at + Vector3(x * 0.2, 0.08, 0.06) * k, Vector3(0.15, 0.09, 0.19) * k, body.darkened(0.25), 12)
	var ink := DARK if body.get_luminance() > 0.13 else light
	var front := c + Vector3(0, 0.05, deep) * k
	match p.get("eyes", "dots"):
		"visor":
			m.look(0.1, 0.3).ball(front - Vector3(0, 0, 0.12) * k, Vector3(0.38, 0.15, 0.16) * k, DARK, 20)
			m.look(0.3, 0.0, 1.2)
			for x in [-0.14, 0.14]:
				m.ball(front + Vector3(x, 0, 0.02) * k, Vector3(0.05, 0.05, 0.03) * k, light, 10)
		"one":
			m.look(0.2).ball(front - Vector3(0, 0, 0.05) * k, Vector3(0.18, 0.18, 0.1) * k, Color.WHITE, 18)
			m.ball(front + Vector3(0, 0, 0.04) * k, Vector3(0.09, 0.09, 0.03) * k, DARK, 14)
		_:
			var big: bool = p.get("eyes", "") == "big"
			for x in [-0.17, 0.17]:
				var q := front + Vector3(x, 0, -0.045) * k
				if big:
					m.look(0.2).ball(q, Vector3(0.12, 0.13, 0.07) * k, Color.WHITE, 16)
				m.look(0.15).ball(q + Vector3(0, 0, 0.035 if not big else 0.055) * k, Vector3(0.055, 0.02 if p.get("eyes", "") == "sleepy" else (0.09 if p.get("eyes", "") == "bars" else 0.065), 0.03) * k, ink if not big else DARK, 12)
	m.look(0.3)
	var lip := front + Vector3(0, -0.2, -0.02) * k
	match p.get("mouth", "smile"):
		"calm": m.box(lip, Vector3(0.17, 0.025, 0.04) * k, ink, 0.01 * k)
		"open": m.ball(lip, Vector3(0.1, 0.075, 0.045) * k, ink, 14)
		"none": pass
		_:
			for i in 7:
				var a := PI * (0.18 + 0.64 * i / 6.0)
				m.ball(lip + Vector3(cos(a) * 0.12, 0.07 - sin(a) * 0.1, 0) * k, Vector3(0.026, 0.026, 0.035) * k, ink, 6)
	match p.get("extra", "none"):
		"antenna":
			m.look(0.4, 0.5).rod(c + Vector3(0, 0.42, 0) * k, c + Vector3(0.03, 0.72, 0) * k, 0.022 * k, body.darkened(0.4), 8)
			m.look(0.3, 0.0, 1.3).ball(c + Vector3(0.03, 0.76, 0) * k, Vector3(0.07, 0.07, 0.07) * k, light, 12)
		"leaf":
			m.look(0.7).rod(c + Vector3(0, 0.42, 0) * k, c + Vector3(0, 0.62, 0) * k, 0.02 * k, Color("4b7d38"), 6)
			for x in [-1.0, 1.0]:
				m.ball(c + Vector3(x * 0.13, 0.64, 0) * k, Vector3(0.14, 0.03, 0.07) * k, Color("76b84e"), 12)
		"cap":
			m.look(0.8).ball(c + Vector3(0, 0.3, 0) * k, Vector3(0.4, 0.27, 0.4) * k, Color("d8443f"), 18)
			m.box(c + Vector3(0, 0.3, 0.44) * k, Vector3(0.44, 0.03, 0.26) * k, Color("a92f2b"), 0.01 * k)
		"crown":
			m.look(0.25, 0.8).rod(c + Vector3(0, 0.38, 0) * k, c + Vector3(0, 0.56, 0) * k, 0.24 * k, Color("f2b632"), 18, 0.27 * k)
			for i in 6:
				var a := TAU * i / 6.0
				m.rod(c + Vector3(cos(a) * 0.25, 0.54, sin(a) * 0.25) * k, c + Vector3(cos(a) * 0.27, 0.7, sin(a) * 0.27) * k, 0.06 * k, Color("f2b632"), 6, 0.005 * k)
		"bow":
			for x in [-1.0, 1.0]:
				m.look(0.7).ball(c + Vector3(x * 0.12, -0.36, 0.33) * k, Vector3(0.12, 0.08, 0.05) * k, Color("d8443f"), 10)
		"glasses":
			m.look(0.3, 0.4)
			for x in [-0.17, 0.17]:
				for i in 16:
					var a := TAU * i / 16.0
					m.ball(front + Vector3(x + cos(a) * 0.14, sin(a) * 0.14, 0.02) * k, Vector3(0.022, 0.022, 0.022) * k, DARK, 6)
		"cheeks":
			for x in [-0.3, 0.3]:
				m.look(0.9).ball(front + Vector3(x, -0.12, -0.13) * k, Vector3(0.07, 0.045, 0.03) * k, Color("f0718a"), 10)
