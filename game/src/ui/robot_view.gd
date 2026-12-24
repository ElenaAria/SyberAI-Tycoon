class_name RobotView
extends Control
## A robot as it was designed: its body, its parts and what it does.

var d := {}
var tint := Color("f28d35")
var _t := 0.0

static func of(d_: Dictionary, tint_: Color, high := 220.0) -> RobotView:
	var v := RobotView.new()
	v.d = d_.duplicate()
	v.tint = tint_
	v.custom_minimum_size = Vector2(180, high)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return v

func _process(delta: float) -> void:
	if is_visible_in_tree():
		_t += delta
		queue_redraw()

func _r(x: float, y: float, w: float, h: float, c: Color, round_ := 6) -> void:
	var b := StyleBoxFlat.new()
	b.bg_color = c
	b.set_corner_radius_all(round_)
	draw_style_box(b, Rect2(x, y, w, h))

func _draw() -> void:
	var u := size.y / 220.0
	draw_set_transform(Vector2(size.x / 2.0, size.y * 0.93), 0.0, Vector2(u, u))
	draw_circle(Vector2(0, 2), 62.0, Color(0, 0, 0, 0.0))
	draw_set_transform(Vector2(size.x / 2.0, size.y * 0.93), 0.0, Vector2(u, u * 0.22))
	draw_circle(Vector2.ZERO, 66.0, Color(0, 0, 0, 0.35))
	var bob := sin(_t * 2.0) * 1.6
	draw_set_transform(Vector2(size.x / 2.0, size.y * 0.93 + bob * u), 0.0, Vector2(u, u))
	var shell: Color = {"plain": Color("8b929b"), "solid": Color("d8dde3"), "fine": Color("f4f6f8")}[d.grade]
	var dark := Color("2b333d")
	var small: bool = d.kind == "helper"
	var top := -118.0 if not small else -84.0
	match d.body:
		"wheels":
			for x in [-26.0, 26.0]:
				draw_circle(Vector2(x, -13), 13.0, dark)
				draw_circle(Vector2(x, -13), 6.0, shell.darkened(0.25))
				draw_line(Vector2(x, -13), Vector2(x, -13) + Vector2(cos(_t * 3.0), sin(_t * 3.0)) * 10.0, shell, 2.0)
			_r(-34, -34, 68, 18, shell.darkened(0.2))
		"tracks":
			_r(-44, -26, 88, 26, dark, 13)
			for k in 5:
				draw_circle(Vector2(-30 + k * 15, -13), 5.5, shell.darkened(0.35))
			_r(-30, -36, 60, 14, shell.darkened(0.2))
		"legs":
			for s in [-1.0, 1.0]:
				var knee := Vector2(s * 17.0, -26.0 + s * sin(_t * 2.0) * 2.0)
				draw_line(Vector2(s * 13.0, -50), knee, dark, 10.0, true)
				draw_line(knee, Vector2(s * 16.0, -5), shell.darkened(0.15), 9.0, true)
				_r(s * 16.0 - 11.0, -7, 22, 8, dark, 4)
	var foot := -46.0 if d.body == "legs" else -34.0
	_r(-30, top, 60, foot - top, shell, 14)
	_r(-20, top + 14, 40, 20, Color("101820"), 6)
	_r(-30, foot - 12, 60, 5, tint, 0)
	for k in 6: # what it thinks
		var on := 0.35 + 0.65 * absf(sin(_t * 1.7 + k * 1.3))
		_r(-15 + k * 5.2, top + 21, 3.6, 7, Color(tint.lightened(0.3), on), 1)
	# arms
	var swing := sin(_t * 1.4) * 9.0
	match d.kind:
		"mover":
			_r(-46, -52, 92, 7, dark, 2)
			_r(-40, -88 + swing * 0.4, 80, 36, Color("b98556"), 3)
			_r(-6, -88 + swing * 0.4, 12, 36, Color("d9b48a"), 0)
		"mender":
			for s in [-1.0, 1.0]:
				draw_line(Vector2(s * 30, top + 20), Vector2(s * 50, top + 38 - s * swing), dark, 8.0, true)
				draw_line(Vector2(s * 50, top + 38 - s * swing), Vector2(s * 42, top + 66 - s * swing), shell.darkened(0.2), 7.0, true)
			var p := Vector2(42, top + 66 - swing)
			draw_line(p, p + Vector2(10, 14), Color("ffb347"), 4.0, true)
		"helper":
			for s in [-1.0, 1.0]:
				draw_line(Vector2(s * 30, top + 24), Vector2(s * 44, top + 40), dark, 6.0, true)
			_r(28, top + 38, 32, 4, dark, 2)
			_r(38, top + 26, 11, 12, Color("e9ebee"), 2)
			for k in 2:
				draw_arc(Vector2(42 + k * 5, top + 18 - fposmod(_t * 6.0 + k * 5.0, 10.0)), 3.0, 0, PI, 6, Color(1, 1, 1, 0.35), 1.2)
		"carer":
			for s in [-1.0, 1.0]:
				draw_line(Vector2(s * 28, top + 22), Vector2(s * 44, top + 44 + s * swing * 0.4), shell.darkened(0.12), 10.0, true)
				draw_circle(Vector2(s * 44, top + 46 + s * swing * 0.4), 7.0, Color("f2c6b4"))
	# head
	var h := top - 40.0
	_r(-4, top - 8, 8, 10, dark, 2)
	_r(-24, h, 48, 34, shell, 13)
	_r(-18, h + 8, 36, 17, Color("0d141c"), 8)
	var blink: bool = fmod(_t, 3.7) < 0.12
	for x in [-8.0, 8.0]:
		if blink:
			draw_line(Vector2(x - 4, h + 17), Vector2(x + 4, h + 17), tint.lightened(0.35), 2.0)
		else:
			draw_circle(Vector2(x + sin(_t * 0.7) * 2.0, h + 16), 4.0, tint.lightened(0.35))
	if d.kind == "carer":
		draw_arc(Vector2(0, h + 17), 6.0, 0.5, PI - 0.5, 8, tint.lightened(0.35), 1.6, true)
	draw_line(Vector2(0, h), Vector2(0, h - 12), dark, 2.5)
	draw_circle(Vector2(0, h - 14), 3.4, tint if fmod(_t, 1.4) < 0.7 else tint.darkened(0.5))
	draw_set_transform(Vector2.ZERO)
