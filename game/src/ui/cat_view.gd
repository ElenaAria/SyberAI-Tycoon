class_name CatView
extends Control
## The office cat, asleep or curious.

var coat := 0
var awake := true
var _t := 0.0

static func of(coat_: int, awake_: bool, high := 130.0) -> CatView:
	var v := CatView.new()
	v.coat = coat_
	v.awake = awake_
	v.custom_minimum_size = Vector2(150, high)
	return v

func _process(delta: float) -> void:
	if is_visible_in_tree():
		_t += delta
		queue_redraw()

func _draw() -> void:
	var u := size.y / 130.0
	draw_set_transform(Vector2(size.x / 2.0, size.y), 0.0, Vector2(u, u))
	var fur := Color(Kit.FURS[coat % 5][0])
	var light := Color(Kit.FURS[coat % 5][1])
	var ink := Color("15181c") if fur.get_luminance() > 0.12 else Color("4a4d55")
	var breath := sin(_t * 1.6) * 1.2
	# tail
	var tail := PackedVector2Array()
	for i in 12:
		var a := i / 11.0
		tail.append(Vector2(34 + a * 26 + sin(_t * 1.8 + a * 3.0) * 6.0 * a, -14 - a * 46 + a * a * 16))
	draw_polyline(tail, fur.darkened(0.08), 9.0, true)
	draw_circle(tail[-1], 4.6, light)
	# body, chest and paws
	draw_set_transform(Vector2(size.x / 2.0, size.y), 0.0, Vector2(u * 1.05, u * (1.0 + breath * 0.004)))
	draw_circle(Vector2(4, -30), 30.0, fur)
	draw_circle(Vector2(14, -20), 24.0, fur)
	draw_circle(Vector2(-6, -24), 15.0, light)
	for x in [-14.0, 3.0]:
		draw_circle(Vector2(x, -6), 7.5, light)
	draw_set_transform(Vector2(size.x / 2.0 + sin(_t * 0.5) * 2.0 * u, size.y + breath * u * 0.5), 0.0, Vector2(u, u))
	# head
	var h := Vector2(-6, -72)
	for s in [-1.0, 1.0]:
		draw_colored_polygon(PackedVector2Array([h + Vector2(s * 24, -6), h + Vector2(s * 22, -34 + (2.0 if fmod(_t + s, 5.0) < 0.15 else 0.0)), h + Vector2(s * 5, -21)]), fur)
		draw_colored_polygon(PackedVector2Array([h + Vector2(s * 20, -12), h + Vector2(s * 20, -27), h + Vector2(s * 10, -19)]), Color("d98a86", 0.8))
	draw_circle(h, 25.0, fur)
	draw_circle(h + Vector2(-6, 9), 10.0, light)
	draw_circle(h + Vector2(6, 9), 10.0, light)
	for s in [-1.0, 1.0]:
		var e := h + Vector2(s * 10.5, -3)
		if awake and fmod(_t, 4.3) > 0.14:
			draw_circle(e, 5.2, Color("b8dd6a"))
			draw_circle(e + Vector2(sin(_t * 0.6) * 1.4, 0), 2.5, Color("101418"))
			draw_circle(e + Vector2(-1.4, -1.6), 1.1, Color.WHITE)
		else:
			draw_arc(e, 4.6, 0.3, PI - 0.3, 8, ink, 1.8, true)
		for k in 3:
			draw_line(h + Vector2(s * 12, 7 + k * 2.5), h + Vector2(s * 31, 3 + k * 5), Color(1, 1, 1, 0.45), 1.0, true)
	draw_colored_polygon(PackedVector2Array([h + Vector2(-3.4, 4), h + Vector2(3.4, 4), h + Vector2(0, 8)]), Color("d98a86"))
	draw_arc(h + Vector2(-3.2, 9), 3.2, 0.2, PI - 0.2, 6, ink, 1.3, true)
	draw_arc(h + Vector2(3.2, 9), 3.2, 0.2, PI - 0.2, 6, ink, 1.3, true)
	if not awake:
		for k in 3:
			var a := fposmod(_t * 0.4 + k * 0.33, 1.0)
			draw_string(Ui.head if Ui.head else ThemeDB.fallback_font, h + Vector2(24 + a * 18, -22 - a * 26), "z", HORIZONTAL_ALIGNMENT_LEFT, -1, int(9 + a * 9), Color(1, 1, 1, 0.6 * (1.0 - a)))
	draw_set_transform(Vector2.ZERO)
