class_name Cartoon
extends Control
## The drawing of the week: a few strokes of ink, always by the same hand.

const INK := Color("241f18")
var kind := "cat"

static func of(kind_: String) -> Cartoon:
	var c := Cartoon.new()
	c.kind = kind_
	c.custom_minimum_size = Vector2(300, 196)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return c

func _l(p: Array, wide := 2.0, color := INK) -> void:
	var q := PackedVector2Array()
	for i in range(0, p.size(), 2):
		q.append(_o + Vector2(p[i], p[i + 1]))
	draw_polyline(q, color, wide, true)

var _o := Vector2.ZERO

func _c(x: float, y: float, r: float, full := false) -> void:
	if full:
		draw_circle(_o + Vector2(x, y), r, INK, true, -1.0, true)
	else:
		draw_arc(_o + Vector2(x, y), r, 0, TAU, 32, INK, 2.0, true)

func _a(x: float, y: float, r: float, from: float, to: float, wide := 2.0) -> void:
	draw_arc(_o + Vector2(x, y), r, from, to, 24, INK, wide, true)

## Shade: slanted lines, as with a pen.
func _hatch(x: float, y: float, w: float, h: float, step := 7.0) -> void:
	var d := 0.0
	while d < w + h:
		var a := Vector2(minf(d, w), maxf(0.0, d - w))
		var b := Vector2(maxf(0.0, d - h), minf(d, h))
		draw_line(_o + Vector2(x, y) + a, _o + Vector2(x, y) + b, Color(INK, 0.55), 1.1, true)
		d += step

## Somebody: a round head, a long nose, and a coat.
func _man(x: float, y: float, s := 1.0, left := false, arm := Vector2(20, -6), sad := false) -> void:
	var f := -1.0 if left else 1.0
	var was := _o
	_o += Vector2(x, y)
	_c(0, -62 * s, 12 * s)
	_l([11 * f * s, -64 * s, 19 * f * s, -61 * s, 11 * f * s, -58 * s])
	_c(5 * f * s, -66 * s, 1.6 * s, true)
	_a(4 * f * s, (-50 if sad else -57) * s, 4 * s, PI + 0.3 if sad else 0.3, TAU - 0.3 if sad else PI - 0.3, 1.5)
	_l([-9 * f * s, -72 * s, -3 * f * s, -77 * s, 5 * f * s, -75 * s], 2.4)
	_l([-4 * s, -50 * s, -13 * s, -14 * s, 13 * s, -14 * s, 4 * s, -50 * s, -4 * s, -50 * s])
	_l([-6 * s, -14 * s, -7 * s, 0, -1 * s, 0])
	_l([6 * s, -14 * s, 6 * s, 0, 12 * s, 0])
	_l([2 * f * s, -42 * s, (2 * f + arm.x * f * 0.6) * s, (-36 + arm.y * 0.4) * s, (2 * f + arm.x * f) * s, (-38 + arm.y) * s])
	_o = was

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("f7f2e4"))
	draw_rect(Rect2(Vector2.ZERO, size), INK, false, 1.6)
	_o = Vector2((size.x - 300.0) / 2.0, (size.y - 196.0) / 2.0)
	_l([16, 172, 90, 174, 180, 171, 284, 173], 1.6)
	match kind:
		"fire":
			_l([170, 172, 170, 52, 236, 52, 236, 172])
			for k in 5:
				_l([178, 68 + k * 21, 228, 68 + k * 21], 1.5)
				_c(222, 76 + k * 21, 2, true)
			for q in [[182, 50, 16], [204, 46, 24], [224, 50, 15]]:
				_l([q[0] - 9, q[1], q[0] - 6, q[1] - q[2] * 0.6, q[0] - 1, q[1] - q[2] * 0.4, q[0] + 2, q[1] - q[2] * 1.3, q[0] + 8, q[1] - q[2] * 0.5, q[0] + 10, q[1]])
			_hatch(172, 54, 12, 116)
			_man(92, 172, 1.15, false, Vector2(26, -8))
			_l([122, 122, 142, 120, 140, 138, 124, 138, 122, 122])
			_l([142, 124, 158, 114])
			for k in 3: _c(163 + k * 4, 118 + k * 7, 1.6, true)
		"cat":
			_l([60, 150, 240, 150, 252, 172, 48, 172, 60, 150])
			for r in 2:
				for k in 13: _l([72 + k * 13 - r * 4, 156 + r * 8, 79 + k * 13 - r * 4, 156 + r * 8], 3.0)
			_l([104, 146, 98, 112, 120, 96, 164, 98, 184, 116, 182, 147])
			_c(112, 88, 20)
			_l([96, 76, 94, 54, 108, 69])
			_l([118, 69, 132, 54, 129, 78])
			_a(105, 88, 4, 0.2, PI - 0.2)
			_a(119, 88, 4, 0.2, PI - 0.2)
			_l([110, 95, 112, 97, 114, 95])
			for k in 2:
				_l([94, 93 + k * 5, 78, 91 + k * 7], 1.2)
				_l([130, 93 + k * 5, 146, 91 + k * 7], 1.2)
			_l([182, 138, 206, 128, 212, 104, 202, 96])
			_hatch(126, 104, 50, 40, 9.0)
			_l([196, 60, 214, 60, 200, 76, 218, 76], 2.2)
			_l([222, 38, 234, 38, 224, 50, 236, 50], 1.8)
		"ladder":
			_l([34, 172, 74, 150, 104, 158, 142, 110, 170, 118, 214, 44, 262, 8], 3.4)
			_l([176, 172, 214, 40], 1.8)
			_l([198, 172, 232, 44], 1.8)
			for k in 7: _l([180 + k * 5.2, 156 - k * 18, 201 + k * 4.6, 156 - k * 18], 1.5)
			_man(212, 92, 0.72, false, Vector2(16, -22))
			_man(98, 172, 0.9, false, Vector2(10, 14))
			_l([112, 148, 112, 158, 120, 158, 120, 148, 112, 148], 1.6)
		"robot":
			_l([196, 172, 196, 60, 258, 60, 258, 172])
			_c(206, 120, 2.6, true)
			_hatch(198, 62, 16, 108)
			_man(228, 172, 1.0, true, Vector2(8, 12))
			_l([88, 146, 88, 100, 132, 100, 132, 146, 88, 146])
			_l([92, 96, 92, 66, 128, 66, 128, 96, 92, 96])
			_c(103, 80, 4, true)
			_c(118, 80, 4, true)
			_l([104, 90, 116, 90])
			_l([110, 66, 110, 54])
			_c(110, 50, 4)
			_c(98, 158, 11)
			_c(122, 158, 11)
			_l([132, 114, 150, 108, 164, 110])
			_l([164, 118, 166, 94], 1.6)
			for q in [[160, 88], [168, 84], [173, 91]]: _c(q[0], q[1], 5)
		"rain":
			for q in [[118, 52, 20], [144, 42, 26], [174, 50, 21]]: _a(q[0], q[1], q[2], PI * 0.86, TAU + 0.35)
			_l([100, 60, 196, 60])
			_hatch(116, 36, 60, 22, 8.0)
			for r in 4:
				for k in 7: _l([104 + k * 14 - r * 3, 72 + r * 15, 100 + k * 14 - r * 3, 81 + r * 15], 1.4)
			_man(146, 172, 1.0, false, Vector2(8, 14), true)
			_c(234, 60, 14)
			for k in 8: _l([234 + cos(k * PI / 4) * 19, 60 + sin(k * PI / 4) * 19, 234 + cos(k * PI / 4) * 27, 60 + sin(k * PI / 4) * 27], 1.6)
			_man(236, 172, 0.8, true, Vector2(14, 6))
		"rope":
			_man(64, 172, 1.1, false, Vector2(26, 0), true)
			_man(236, 172, 1.1, true, Vector2(26, 0), true)
			_l([88, 130, 120, 128, 150, 131, 182, 128, 212, 130], 3.0)
			_l([146, 131, 146, 146, 156, 143, 146, 138], 1.8)
			_l([52, 172, 44, 180], 1.4)
			_l([248, 172, 256, 180], 1.4)
			_l([118, 46, 182, 46, 182, 84, 118, 84, 118, 46])
			draw_string(Ui.bold, _o + Vector2(137, 73), "1?", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, INK)
		"chair":
			_l([120, 140, 112, 70, 126, 58, 172, 58, 186, 70, 178, 140, 120, 140])
			_l([112, 132, 186, 132, 190, 146, 108, 146, 112, 132])
			_l([149, 146, 149, 160])
			_l([122, 170, 149, 160, 176, 170])
			for x in [122, 149, 176]: _c(x, 172, 3)
			_hatch(124, 62, 50, 70, 10.0)
			_l([214, 172, 214, 112, 276, 112, 276, 172])
			_l([228, 112, 226, 98, 240, 98, 239, 112], 1.7)
			_a(243, 104, 4, -1.2, 1.4, 1.5)
			for k in 2: _a(231 + k * 5, 90, 5, 0.4, 2.6, 1.3)
			_l([40, 60, 84, 60, 84, 92, 40, 92, 40, 60])
			_l([46, 86, 58, 72, 66, 80, 74, 68, 80, 86], 1.5)
		"moon":
			_a(150, 330, 176, PI * 1.12, PI * 1.88)
			for q in [[84, 176, 9], [214, 178, 12], [150, 164, 6]]: _a(q[0], q[1], q[2], 0.1, PI - 0.1, 1.5)
			_l([170, 158, 166, 104, 180, 72, 194, 104, 190, 158, 170, 158])
			_c(180, 108, 7)
			_l([167, 140, 154, 160, 170, 156])
			_l([192, 140, 206, 160, 190, 156])
			_man(108, 160, 0.95, false, Vector2(20, -10))
			_c(108, 101, 19)
			_a(262, 44, 20, 0, TAU)
			_a(256, 40, 10, 0.2, 2.6, 1.4)
			for q in [[40, 40], [76, 24], [130, 34], [212, 26], [34, 92]]: _c(q[0], q[1], 1.5, true)
