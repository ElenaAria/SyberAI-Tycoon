class_name StageView
extends Control
## An evening on the stage: the screen, somebody in the light, and as many
## people in the rows as came. After the evening their arms tell how it went.

var fill := 0.6
var points := -1.0 # before the evening nobody knows
var power := 1.0
var tint := Color("f28d35")
var _t := 0.0

static func of(fill_: float, points_: float, power_: float, tint_: Color) -> StageView:
	var v := StageView.new()
	v.fill = fill_
	v.points = points_
	v.power = power_
	v.tint = tint_
	v.custom_minimum_size = Vector2(300, 210)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.clip_contents = true
	return v

func _process(delta: float) -> void:
	if is_visible_in_tree():
		_t += delta
		queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("070b14"))
	var mid := size.x / 2.0
	var floor_y := size.y * 0.55
	var wide := minf(size.x * 0.86, 560.0)
	for s in [-1.0, 1.0]: # light from above
		var from := Vector2(mid + s * wide * 0.42, -10)
		var sway := sin(_t * 0.7 + s) * 12.0
		draw_colored_polygon([from, Vector2(mid - 34 + sway, floor_y), Vector2(mid + 34 + sway, floor_y)], Color(1, 0.95, 0.8, 0.10))
	var screen := Rect2(mid - wide * 0.3, size.y * 0.08, wide * 0.6, size.y * 0.32)
	draw_rect(screen, tint.darkened(0.55))
	draw_rect(screen.grow(-4), tint.darkened(0.15))
	for k in 5:
		var h := screen.size.y * (0.22 + 0.13 * k)
		draw_rect(Rect2(screen.position.x + screen.size.x * (0.16 + 0.14 * k), screen.end.y - h - 8, screen.size.x * 0.09, h), Color(1, 1, 1, 0.75))
	draw_rect(Rect2(mid - wide / 2.0, floor_y, wide, 7), Color("25354a"))
	draw_rect(Rect2(mid - wide / 2.0, floor_y + 7, wide, size.y * 0.05), Color("131d2b"))
	# the speaker
	var at := Vector2(mid + sin(_t * 0.4) * 26.0, floor_y)
	draw_line(at + Vector2(-3, 0), at + Vector2(-2, -15), Color("1d2735"), 4.0)
	draw_line(at + Vector2(4, 0), at + Vector2(2, -15), Color("1d2735"), 4.0)
	draw_rect(Rect2(at.x - 6, at.y - 32, 12, 18), Color("dfe6ee"))
	draw_line(at + Vector2(5, -29), at + Vector2(14, -34 + sin(_t * 2.0) * 5.0), Color("dfe6ee"), 3.5)
	draw_circle(at + Vector2(0, -38), 5.5, Color("e0ac85"))
	# the rows
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var rows := 4
	for r in rows:
		var y := size.y * 0.70 + r * size.y * 0.088
		var n := int((wide + r * 34.0) / (17.0 + r * 1.5))
		for k in n:
			var taken := rng.randf() < fill
			var x := mid - (wide + r * 34.0) / 2.0 + (k + 0.5) * (wide + r * 34.0) / n
			var hue := rng.randf()
			var skin := rng.randf()
			var beat := rng.randf() * TAU
			if not taken:
				draw_rect(Rect2(x - 5, y, 10, 9), Color("161f2d"))
				continue
			var c := Color.from_hsv(hue, 0.35, 0.30 + 0.05 * r)
			var jump := 0.0
			if points >= 72.0:
				jump = maxf(0.0, sin(_t * 6.0 + beat)) * 4.0
				draw_line(Vector2(x - 6, y + 2 - jump), Vector2(x - 8, y - 11 - jump), c.lightened(0.2), 2.5)
				draw_line(Vector2(x + 6, y + 2 - jump), Vector2(x + 8, y - 11 - jump), c.lightened(0.2), 2.5)
			draw_circle(Vector2(x, y - 3 - jump), 4.6, Color("e8c19d").lerp(Color("6b4630"), skin).darkened(0.35 - 0.06 * r))
			draw_rect(Rect2(x - 6.5, y + 1 - jump, 13, 13), c)
	if points >= 72.0: # confetti
		for k in 46:
			var x := rng.randf() * size.x
			var y := fposmod(rng.randf() * size.y + _t * (26.0 + rng.randf() * 30.0), size.y)
			draw_rect(Rect2(x + sin(_t * 2.0 + k) * 6.0, y, 3, 5), [tint, Color("3fae8e"), Color("e6c34a"), Color("8d79d6")][k % 4])
