class_name WorldMap
extends Control
## The world as small dots, with the company's places, its cables and what
## runs through them. Day and night move over it. Drawn from a few outlines
## in code; the borders of real countries play no part.

const LAND := [
	[-165, 65, -140, 70, -95, 72, -80, 68, -62, 58, -56, 50, -66, 44, -76, 36, -81, 27, -90, 29, -97, 24, -88, 17, -80, 8, -86, 11, -105, 20, -117, 32, -124, 42, -130, 54, -150, 59],
	[-78, 9, -62, 10, -50, 1, -36, -6, -39, -18, -48, -27, -58, -37, -66, -47, -70, -54, -74, -46, -71, -28, -72, -17, -80, -5],
	[-50, 61, -22, 71, -20, 81, -45, 83, -62, 78],
	[-10, 36, -9, 44, -2, 48, -5, 58, 6, 62, 14, 69, 30, 71, 45, 67, 60, 69, 60, 52, 48, 45, 40, 42, 27, 37, 15, 38, 8, 44, 0, 38],
	[-17, 14, -12, 28, -5, 35, 11, 37, 30, 31, 36, 22, 43, 11, 51, 12, 41, -3, 40, -16, 33, -27, 20, -35, 13, -20, 11, -3, 8, 5, -8, 5],
	[27, 37, 40, 42, 48, 45, 60, 52, 60, 69, 80, 73, 105, 77, 140, 72, 178, 67, 162, 58, 142, 52, 135, 43, 127, 38, 122, 30, 110, 20, 107, 10, 101, 3, 97, 16, 88, 22, 80, 12, 74, 18, 66, 25, 57, 26, 48, 29, 55, 18, 44, 13, 35, 28],
	[114, -22, 130, -12, 142, -11, 153, -27, 148, -38, 136, -35, 116, -34],
	[130, 32, 141, 36, 145, 44, 140, 41, 133, 35], [96, 5, 106, -6, 118, -8, 119, 5, 110, 2], [-8, 51, 1, 52, -3, 59, -7, 56], [44, -25, 50, -15, 47, -25], [167, -46, 178, -38, 174, -36, 172, -43],
]
const AT := {"anatolia": Vector2(38, 36), "continental": Vector2(12, 50), "atlantic": Vector2(-76, 40), "pacific": Vector2(125, 34), "southern": Vector2(-47, -16)}

static var _dots := PackedVector2Array()

var world := {}
var chosen := ""
var action := Callable() # gets the region that was clicked
var _time := 0.0

static func show_net(w: Dictionary, now: String, take: Callable) -> WorldMap:
	var m := WorldMap.new()
	m.world = w
	m.chosen = now
	m.action = take
	m.custom_minimum_size = Vector2(500, 380)
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return m

static func _inside(p: Vector2, shape: Array) -> bool:
	var hit := false
	var n := shape.size() / 2
	for i in n:
		var a := Vector2(shape[i * 2], shape[i * 2 + 1])
		var b := Vector2(shape[(i + n - 1) % n * 2], shape[(i + n - 1) % n * 2 + 1])
		if (a.y > p.y) != (b.y > p.y) and p.x < (b.x - a.x) * (p.y - a.y) / (b.y - a.y) + a.x:
			hit = not hit
	return hit

static func dots() -> PackedVector2Array:
	if _dots.is_empty():
		for y in range(-56, 80, 3):
			for x in range(-168, 180, 3):
				var p := Vector2(x + (1.5 if (y + 60) / 3 % 2 else 0.0), y)
				if LAND.any(func(s): return _inside(p, s)):
					_dots.append(p)
	return _dots

func place(p: Vector2) -> Vector2:
	var k: float = minf(size.x / 350.0, size.y / 140.0)
	return Vector2(size.x / 2.0 + (p.x - 6.0) * k, size.y / 2.0 - (p.y - 12.0) * k)

## A curve between two regions, always bending to the north.
func curve(a: String, b: String) -> PackedVector2Array:
	var p := place(AT[a])
	var q := place(AT[b])
	var up := Vector2(0, -p.distance_to(q) * 0.22)
	var out := PackedVector2Array()
	for i in 25:
		var t := i / 24.0
		out.append(p.bezier_interpolate(p.lerp(q, 0.3) + up, p.lerp(q, 0.7) + up, q, t))
	return out

func _process(delta: float) -> void:
	_time += delta
	if is_visible_in_tree():
		queue_redraw()

func _draw() -> void:
	draw_style_box(Ui.box(Color("09111b"), 10, Color.TRANSPARENT, Vector2.ZERO), Rect2(Vector2.ZERO, size))
	var k: float = minf(size.x / 350.0, size.y / 140.0)
	var noon := fposmod(_time * 12.0, 360.0) - 180.0 # the sun goes round in half a minute
	for p in dots():
		var far_ := absf(wrapf(p.x - noon, -180.0, 180.0))
		draw_circle(place(p), k * 1.05, Color("33485e").lerp(Color("17222f"), smoothstep(60.0, 115.0, far_)))
	var delays := Net.delays(world)
	var hubs := Net.hubs(world)
	for l in Net.of(world).links:
		var line := curve(l.a, l.b)
		var ok := Net.works(world, l)
		var c: Color = Ui.ACCENT if l.kind == "own" else Ui.SERIES[1]
		draw_polyline(line, Color(c, 0.9 if ok else 0.28), 2.6 if l.kind == "own" else 1.8, true)
		if ok:
			for i in 3:
				var t := fposmod(_time * 0.22 + i / 3.0, 1.0) * 24.0
				var at: Vector2 = line[int(t)].lerp(line[mini(24, int(t) + 1)], fposmod(t, 1.0))
				draw_circle(at, 3.0, Color.WHITE)
		elif int(world.day) < int(l.get("cut", 0)):
			draw_string(Ui.bold, line[12] - Vector2(8, 4), "✖", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Ui.BAD)
	for r in AT:
		var at := place(AT[r])
		var ms: float = delays[r]
		var c := Ui.GOOD if ms < 40.0 else (Ui.AMBER if ms < 110.0 else Ui.BAD)
		if hubs.has(r):
			draw_circle(at, 11.0 + sin(_time * 2.0) * 1.5, Color(c, 0.22))
			draw_rect(Rect2(at - Vector2(6, 6), Vector2(12, 12)), c)
		else:
			draw_circle(at, 6.0, c)
		for i in int(Net.of(world).pops.get(r, 0)):
			draw_arc(at, 13.0 + i * 4.0, 0, TAU, 28, Color("9887ef"), 1.6, true)
		if r == chosen:
			draw_arc(at, 22.0, 0, TAU, 36, Color.WHITE, 1.5, true)
		var name := T.t(C.REGIONS[r].name)
		var wide := Ui.body.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		draw_string(Ui.bold, at + Vector2(-wide / 2.0, 32), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Ui.INK)
		draw_string(Ui.body, at + Vector2(-16, 47), "%d ms" % roundi(ms), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, c)

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if _at(e.position) != "" else Control.CURSOR_ARROW
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and _at(e.position) != "":
		accept_event()
		action.call_deferred(_at(e.position))

func _at(p: Vector2) -> String:
	for r in AT:
		if place(AT[r]).distance_to(p) < 30.0:
			return r
	return ""
