class_name Town
extends Node3D
## What the company changed around itself: the works of the foundation beside
## its land, the bus and the station people come with, and drones with parcels.

const SKIRT := Color("b4b7b8")

var on := true
var _fixed: Node3D
var _key := ""
var _b := Rect2i()
var _road := 0.0
var _door := 0.0
var _color := Color("e67a2e")
var _bus := {}
var _pause := 6.0
var _line := 0
var _stop := 0.0
var _metro := ""
var _next_train := 9.0
var _folk: Array = [] # people between the stop and the door
var _drones: Array = []
var _rng := RandomNumberGenerator.new()

func _init() -> void:
	_rng.seed = 31

## Where the works stand: [[kind, x, wide]]. The trees keep out of these places.
static func sites(w: Dictionary, c: Dictionary) -> Array:
	var b := Campus.bounds(c)
	var left: float = b.position.x
	var right: float = b.end.x
	for o in c.get("offers", []): # land that may be ours one day stays free
		left = minf(left, o.rect[0])
		right = maxf(right, o.rect[0] + o.rect[2])
	var out := []
	left -= 9.0
	right += 9.0
	for x in [["school", 20.0, -1], ["clinic", 19.0, 1], ["library", 15.0, -1], ["lines", 8.0, 1], ["forest", 44.0, -1]]:
		if Fund.count(w, x[0]) > 0:
			if x[2] < 0:
				out.append([x[0], left - x[1] / 2.0, x[1]])
				left -= x[1] + 5.0
			else:
				out.append([x[0], right + x[1] / 2.0, x[1]])
				right += x[1] + 5.0
	return out

func show_all(w: Dictionary, c: Dictionary, place: int) -> void:
	var o: Dictionary = w.get("ways", Ways.fresh())
	on = place == 0 and not c.get("terrain", "") in Surroundings.CLOSED
	var works := sites(w, c) if on else []
	_b = Campus.bounds(c)
	var key := str([on, works, _b, o.metro, int(o.bus) > 0, o.drones, w.co.color, Fund.count(w, "forest")])
	_line = int(o.bus) if on else 0
	_metro = o.metro if on else ""
	if key == _key:
		return
	_key = key
	if _fixed:
		_fixed.queue_free()
	for x in _folk: x.node.queue_free()
	for d in _drones: d.node.queue_free()
	_folk = []
	_drones = []
	if _bus: _bus.node.queue_free()
	_bus = {}
	_fixed = Node3D.new()
	add_child(_fixed)
	if not on:
		return
	_color = Color(w.co.color)
	_road = _b.end.y + 4.0
	_door = _b.position.x + _b.size.x / 2.0
	for e in c.holes:
		if e.z == 0 and c.holes[e] in ["gate", "glass", "door2"]:
			_door = e.x
	_stop = _door - 19.0
	var m := Mold.new()
	for x in works:
		m.move(Vector3(x[1], 0, _road - 14.0))
		match x[0]:
			"school": _school(m)
			"clinic": _clinic(m)
			"library": _library(m)
			"lines": _mast(m)
	m.move(Vector3.ZERO)
	if _line > 0:
		_shelter(m.move(Vector3(_stop, 0.05, _road - 1.7)))
	if _metro == "open":
		_station(m.move(Vector3(_door + 17.0, 0.05, _road - 3.4)))
	elif _metro == "work":
		_pit(m.move(Vector3(_door + 17.0, 0.05, _road - 3.4)))
	if o.drones:
		m.move(Vector3(_door - 8.0, 0.05, _road - 3.6)).look(0.8)
		m.cylinder(Vector3.ZERO, 1.25, 0.06, Color("39424d"), 28)
		m.look(0.4, 0.0, 0.7).cylinder(Vector3(0, 0.061, 0), 0.8, 0.008, _color, 28)
		m.look(0.8).cylinder(Vector3(0, 0.07, 0), 0.66, 0.006, Color("39424d"), 28)
	if m.parts:
		var n := MeshInstance3D.new()
		n.mesh = m.mesh(Mats.all())
		_fixed.add_child(n)
	for x in works:
		if x[0] == "forest":
			_forest(x[1], x[2], Fund.count(w, "forest"))
	if o.drones:
		for k in 3:
			var d := MeshInstance3D.new()
			d.mesh = Traffic._mesh("drone", _drone)
			var parcel := MeshInstance3D.new()
			parcel.mesh = Traffic._mesh("parcel", func(q): q.look(0.9).box(Vector3(0, -0.2, 0), Vector3(0.36, 0.28, 0.36), Color("b98556"), 0.02).box(Vector3(0, -0.2, 0), Vector3(0.37, 0.285, 0.07), Color("d9b48a"), 0.0))
			d.add_child(parcel)
			d.visible = false
			add_child(d)
			_drones.append({"node": d, "parcel": parcel, "t": -4.0 - k * 9.0, "way": _rng.randf() * TAU})

# ---------- buildings ----------

static func _walls(m: Mold, w: float, h: float, d: float, wall: Color, roof: Color) -> void:
	m.look(0.95).box(Vector3(0, 0.04, 3.0), Vector3(w + 3.0, 0.08, d + 9.0), SKIRT, 0.01)
	m.look(0.85).box(Vector3(0, h / 2.0, 0), Vector3(w, h, d), wall, 0.04)
	m.box(Vector3(0, h + 0.14, 0), Vector3(w + 0.5, 0.28, d + 0.5), roof, 0.03)

static func _windows(m: Mold, w: float, y: float, d: float, n: int, c := Color("41586e"), h := 1.5) -> void:
	m.look(0.12, 0.3)
	for k in n:
		var x := (k - (n - 1) / 2.0) * w / n
		for s in [-1.0, 1.0]:
			m.box(Vector3(x, y, s * (d / 2.0 + 0.02)), Vector3(w / n * 0.62, h, 0.05), c, 0.01)

static func _school(m: Mold) -> void:
	_walls(m, 17.0, 6.6, 8.0, Color("c9785a"), Color("5d4a44"))
	_windows(m, 16.0, 2.0, 8.0, 7)
	_windows(m, 16.0, 5.0, 8.0, 7)
	m.look(0.85).box(Vector3(0, 4.1, 4.3), Vector3(4.6, 8.2, 1.6), Color("e9ddc8"), 0.05)
	m.look(0.15, 0.3).box(Vector3(0, 1.3, 5.13), Vector3(2.0, 2.6, 0.05), Color("2f4152"), 0.02)
	m.look(0.6).box(Vector3(0, 6.6, 5.12), Vector3(1.3, 1.3, 0.08), Color("f4f1ea"), 0.4) # the clock
	m.look(0.5).rod(Vector3(0, 6.6, 5.18), Vector3(0.0, 7.05, 5.18), 0.03, Color("22272e"), 6)
	m.rod(Vector3(0, 6.6, 5.18), Vector3(0.32, 6.6, 5.18), 0.03, Color("22272e"), 6)
	m.look(0.3, 0.9).rod(Vector3(-0.9, 8.2, 4.3), Vector3(-0.9, 9.3, 4.3), 0.05, Color("7d868f"), 6) # the bell
	m.rod(Vector3(0.9, 8.2, 4.3), Vector3(0.9, 9.3, 4.3), 0.05, Color("7d868f"), 6)
	m.rod(Vector3(-0.9, 9.3, 4.3), Vector3(0.9, 9.3, 4.3), 0.05, Color("7d868f"), 6)
	m.look(0.25, 0.95).turn(Vector3(0, 8.45, 4.3), [Vector2(0.46, 0), Vector2(0.36, 0.2), Vector2(0.3, 0.6), Vector2(0.0, 0.75)], Color("d8a63a"), 16)
	# swings, and a slide
	m.look(0.5, 0.4)
	for x in [5.2, 8.4]:
		m.rod(Vector3(x, 0, 6.0), Vector3(x, 2.3, 6.5), 0.05, Color("3a78b0"), 8)
		m.rod(Vector3(x, 0, 7.0), Vector3(x, 2.3, 6.5), 0.05, Color("3a78b0"), 8)
	m.rod(Vector3(5.2, 2.3, 6.5), Vector3(8.4, 2.3, 6.5), 0.05, Color("3a78b0"), 8)
	for x in [6.1, 7.4]:
		for s in [-0.2, 0.2]:
			m.look(0.6).rod(Vector3(x + s, 2.3, 6.5), Vector3(x + s, 0.6, 6.5), 0.012, Color("2b3038"), 5)
		m.box(Vector3(x, 0.58, 6.5), Vector3(0.48, 0.05, 0.22), Color("c0392b"), 0.01)
	var keep := m.at
	m.at = keep * Transform3D(Basis(Vector3.BACK, -0.54), Vector3(-6.3, 0.98, 6.2))
	m.look(0.3, 0.2).box(Vector3.ZERO, Vector3(3.1, 0.06, 0.6), Color("e6b13a"), 0.02)
	for s in [-0.31, 0.31]:
		m.box(Vector3(0, 0.08, s), Vector3(3.1, 0.18, 0.05), Color("d99a22"), 0.02)
	m.at = keep
	m.look(0.5, 0.4).box(Vector3(-7.9, 0.85, 6.2), Vector3(0.1, 1.7, 0.55), Color("3a78b0"), 0.01)

static func _clinic(m: Mold) -> void:
	_walls(m, 16.0, 9.6, 9.0, Color("eef1f2"), Color("aeb8bf"))
	for f in 3:
		_windows(m, 15.0, 1.9 + f * 3.0, 9.0, 8, Color("4d7183"), 1.3)
	m.look(0.7).box(Vector3(0, 3.3, 6.0), Vector3(6.0, 0.25, 3.4), Color("5fa7a0"), 0.05)
	for x in [-2.7, 2.7]:
		m.look(0.4, 0.5).rod(Vector3(x, 0, 7.4), Vector3(x, 3.2, 7.4), 0.08, Color("c5ccd1"), 10)
	m.look(0.15, 0.3).box(Vector3(0, 1.4, 4.55), Vector3(3.0, 2.7, 0.06), Color("2f4b5c"), 0.02)
	m.look(0.3, 0.0, 0.9).box(Vector3(-5.6, 8.2, 4.56), Vector3(1.9, 0.6, 0.08), Color("3fae8e"), 0.04) # a green sign
	m.box(Vector3(-5.6, 8.2, 4.56), Vector3(0.6, 1.9, 0.08), Color("3fae8e"), 0.04)
	m.look(0.8).cylinder(Vector3(3.6, 9.74, 0), 2.7, 0.12, Color("59636c"), 28) # where a helicopter lands
	m.look(0.6, 0.0, 0.3)
	for x in [-0.7, 0.7]:
		m.box(Vector3(3.6 + x, 9.87, 0), Vector3(0.25, 0.02, 2.0), Color("f2f4f5"), 0.0)
	m.box(Vector3(3.6, 9.87, 0), Vector3(1.4, 0.02, 0.25), Color("f2f4f5"), 0.0)

static func _library(m: Mold) -> void:
	_walls(m, 13.0, 6.4, 8.0, Color("e2d9c6"), Color("7a6a58"))
	m.look(0.12, 0.3).box(Vector3(0, 2.9, 4.03), Vector3(10.6, 4.6, 0.05), Color("3c556a"), 0.01)
	m.look(0.3, 0.0, 0.5) # shelves behind the glass
	for r in 4:
		for k in 26:
			m.box(Vector3(-5.0 + k * 0.4, 1.15 + r * 1.1, 4.07), Vector3(0.12 + 0.1 * absf(sin(k * 3.1 + r)), 0.62 + 0.2 * absf(cos(k * 1.7 + r)), 0.02), [Color("b8443c"), Color("d8a63a"), Color("2e8c86"), Color("d9d4cb"), Color("56606e")][(k * 7 + r * 3) % 5], 0.0)
	for k in 6:
		m.look(0.8).cylinder(Vector3(-5.5 + k * 2.2, 0, 5.2), 0.24, 6.1, Color("f0eadc"), 18)
	m.look(0.85).box(Vector3(0, 6.55, 4.6), Vector3(13.6, 0.7, 2.4), Color("efe7d6"), 0.05)
	for k in 3:
		m.look(0.9).box(Vector3(0, 0.1 + k * 0.12, 6.6 - k * 0.35), Vector3(12.0, 0.14, 1.0), Color("cfc8ba"), 0.02)

static func _mast(m: Mold) -> void:
	m.look(0.95).box(Vector3(0, 0.05, 0), Vector3(7.0, 0.1, 7.0), SKIRT, 0.01)
	m.look(0.8).box(Vector3(2.2, 1.1, 0), Vector3(1.6, 2.2, 2.4), Color("dfe3e6"), 0.05)
	m.look(0.5, 0.6)
	var c := Color("c9ced4")
	for a in 3:
		var p := Vector2.from_angle(TAU * a / 3.0)
		m.rod(Vector3(p.x * 1.1, 0, p.y * 1.1), Vector3(p.x * 0.28, 19.0, p.y * 0.28), 0.07, c, 6)
		var q := Vector2.from_angle(TAU * (a + 1) / 3.0)
		for k in 12:
			var r0 := lerpf(1.1, 0.28, k / 12.0)
			var r1 := lerpf(1.1, 0.28, (k + 1) / 12.0)
			m.rod(Vector3(p.x * r0, k * 19.0 / 12.0, p.y * r0), Vector3(q.x * r1, (k + 1) * 19.0 / 12.0, q.y * r1), 0.035, c, 5)
	for k in 4:
		var a := Vector2.from_angle(k * 1.7)
		m.look(0.4, 0.2).ball(Vector3(a.x * 0.75, 13.0 + k * 1.6, a.y * 0.75), Vector3(0.7, 0.7, 0.7), Color("f1f3f5"), 14)
	m.look(0.3, 0.0, 1.6).ball(Vector3(0, 19.3, 0), Vector3.ONE * 0.16, Color("ff4436"), 10)

func _forest(x: float, wide: float, n: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var many := mini(60 + 45 * n, 230)
	for k in 4:
		var t := MultiMeshInstance3D.new()
		t.multimesh = MultiMesh.new()
		t.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		t.multimesh.mesh = Surroundings._tree_mesh(k)
		t.multimesh.instance_count = many / 4
		for i in many / 4:
			t.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(0.75, 1.5)), Vector3(x + r.randf_range(-0.5, 0.5) * wide, 0, _road - 9.0 - pow(r.randf(), 0.8) * (24.0 + 9.0 * n))))
		_fixed.add_child(t)

func _shelter(m: Mold) -> void:
	m.look(0.4, 0.5)
	for x in [-1.9, 1.9]:
		m.rod(Vector3(x, 0, -0.55), Vector3(x, 2.4, -0.55), 0.05, Color("39424d"), 8)
	m.box(Vector3(0, 2.46, -0.1), Vector3(4.3, 0.1, 1.5), Color("39424d"), 0.03)
	m.on("glass").box(Vector3(0, 1.35, -0.58), Vector3(3.8, 1.9, 0.02), Color(0.8, 0.9, 1.0, 0.25), 0.0)
	m.on("solid").look(0.7).box(Vector3(0, 0.46, -0.32), Vector3(3.2, 0.07, 0.42), Color("b98556"), 0.02)
	for x in [-1.3, 1.3]:
		m.look(0.4, 0.5).box(Vector3(x, 0.22, -0.32), Vector3(0.07, 0.44, 0.34), Color("39424d"), 0.01)
	m.rod(Vector3(2.7, 0, 0.2), Vector3(2.7, 2.7, 0.2), 0.045, Color("39424d"), 8)
	m.look(0.4, 0.0, 0.5).box(Vector3(2.7, 2.55, 0.2), Vector3(0.55, 0.55, 0.06), _color, 0.12)

func _station(m: Mold) -> void:
	m.look(0.9).box(Vector3(0, 0.06, 0), Vector3(7.4, 0.12, 3.8), Color("c9cccd"), 0.02)
	m.look(0.7).box(Vector3(0, 0.55, -1.5), Vector3(6.6, 0.95, 0.2), Color("8b9299"), 0.03)
	m.box(Vector3(0, 0.55, 1.5), Vector3(6.6, 0.95, 0.2), Color("8b9299"), 0.03)
	m.box(Vector3(-3.25, 0.55, 0), Vector3(0.2, 0.95, 3.1), Color("8b9299"), 0.03)
	m.look(0.95).box(Vector3(0, 0.125, 0), Vector3(6.2, 0.01, 2.7), Color("12161b"), 0.0) # down
	for k in 7:
		m.look(0.9).box(Vector3(2.8 - k * 0.42, 0.13 + 0.002 * (7 - k), 0), Vector3(0.36, 0.01, 2.6), Color("9aa0a5").darkened(k * 0.13), 0.0)
	m.look(0.35, 0.4)
	for x in [-2.9, 2.9]:
		for z in [-1.4, 1.4]:
			m.rod(Vector3(x, 0, z), Vector3(x, 2.9, z), 0.06, Color("39424d"), 8)
	m.box(Vector3(0, 2.98, 0), Vector3(7.2, 0.14, 3.6), Color("2b343f"), 0.05)
	m.look(0.3, 0.0, 0.9).box(Vector3(0, 2.98, 1.82), Vector3(7.0, 0.09, 0.03), _color, 0.0)
	m.look(0.5, 0.5).rod(Vector3(4.6, 0, 0.9), Vector3(4.6, 4.2, 0.9), 0.07, Color("39424d"), 8)
	m.look(0.3, 0.0, 0.8).turn(Vector3(4.6, 4.2, 0.9), [Vector2(0.0, -0.1), Vector2(0.62, -0.1), Vector2(0.62, 0.1), Vector2(0.0, 0.1)], _color, 28)
	m.box(Vector3(4.6, 4.7, 0.9), Vector3(0.9, 0.9, 0.12), _color, 0.2)
	m.look(0.3, 0.0, 1.2)
	for x in [-0.24, 0.24]:
		m.box(Vector3(4.6 + x, 4.7, 0.97), Vector3(0.1, 0.52, 0.02), Color.WHITE, 0.0)
	for k in 5:
		var t := k / 4.0 - 0.5
		m.box(Vector3(4.6 + t * 0.42, 4.7 - 0.12 + absf(t) * 0.5, 0.97), Vector3(0.11, 0.12, 0.02), Color.WHITE, 0.0)

func _pit(m: Mold) -> void:
	m.look(0.95).box(Vector3(0, 0.07, 0), Vector3(6.6, 0.02, 3.2), Color("2e241b"), 0.0)
	for k in 4:
		m.look(0.98).ball(Vector3(-4.6 + k * 0.7, 0.0, -1.1 + (k % 2) * 0.8), Vector3(0.95, 0.75, 0.9), Color("7a5f45"), 10)
	for side in [-1.0, 1.0]:
		for k in 5:
			var at := Vector3(-3.0 + k * 1.5, 0, side * 1.9)
			m.look(0.6)
			for x in [-0.6, 0.6]:
				m.rod(at + Vector3(x, 0, 0), at + Vector3(x, 1.0, 0), 0.03, Color("8b9299"), 6)
			for q in 5:
				m.look(0.6, 0.0, 0.15).box(at + Vector3(-0.52 + q * 0.26, 0.86, 0), Vector3(0.26, 0.2, 0.03), Color("e0452f") if q % 2 == 0 else Color("f3f3f0"), 0.0)
	m.look(0.5, 0.2).box(Vector3(2.2, 0.75, 0.1), Vector3(1.5, 0.7, 1.1), Color("e3a72f"), 0.08) # a small digger
	m.look(0.8).box(Vector3(2.2, 0.25, 0.1), Vector3(1.8, 0.4, 1.3), Color("22272e"), 0.15)
	m.look(0.2, 0.3).box(Vector3(2.5, 1.45, 0.1), Vector3(0.8, 0.8, 0.9), Color("2a3642"), 0.06)
	m.look(0.5, 0.2).rod(Vector3(1.7, 1.0, 0.1), Vector3(0.4, 2.2, 0.1), 0.11, Color("e3a72f"), 8)
	m.rod(Vector3(0.4, 2.2, 0.1), Vector3(-0.5, 0.9, 0.1), 0.09, Color("e3a72f"), 8)
	m.look(0.5, 0.5).box(Vector3(-0.55, 0.7, 0.1), Vector3(0.45, 0.5, 0.6), Color("565d64"), 0.05)

static func _drone(m: Mold) -> void:
	m.look(0.35, 0.2).box(Vector3.ZERO, Vector3(0.46, 0.13, 0.46), Color("e9ebee"), 0.05)
	m.look(0.3, 0.0, 1.0).box(Vector3(0, 0.0, 0.235), Vector3(0.12, 0.04, 0.01), Color("5fe08a"), 0.0)
	for a in 4:
		var p := Vector2.from_angle(PI / 4.0 + a * PI / 2.0)
		m.look(0.4, 0.4).rod(Vector3(p.x * 0.2, 0, p.y * 0.2), Vector3(p.x * 0.62, 0.05, p.y * 0.62), 0.022, Color("2b3038"), 6)
		m.cylinder(Vector3(p.x * 0.62, 0.02, p.y * 0.62), 0.045, 0.1, Color("2b3038"), 10)
		m.look(0.6).cylinder(Vector3(p.x * 0.62, 0.125, p.y * 0.62), 0.27, 0.006, Color("9aa3ad"), 18)

static func _coach(m: Mold, tint: Color) -> void:
	m.look(0.3, 0.2).box(Vector3(0, 1.7, 0), Vector3(2.45, 2.5, 10.4), Color("f1f2f3"), 0.18)
	m.box(Vector3(0, 0.86, 0), Vector3(2.48, 0.5, 10.42), tint, 0.1)
	m.look(0.1, 0.4)
	for k in 6:
		for s in [-1.0, 1.0]:
			m.box(Vector3(s * 1.225, 2.05, -4.0 + k * 1.55), Vector3(0.03, 1.05, 1.35), Color("1d2a36"), 0.02)
	m.box(Vector3(0, 1.95, 5.2), Vector3(2.15, 1.5, 0.04), Color("1d2a36"), 0.03)
	m.look(0.3, 0.0, 1.2).box(Vector3(0, 2.82, 5.21), Vector3(1.5, 0.2, 0.03), Color("ffb347"), 0.0)
	for x in [-1.05, 1.05]:
		for z in [-3.2, 3.3]:
			var keep := m.at
			m.at = keep * Transform3D(Basis(Vector3.FORWARD, PI / 2.0), Vector3(x + 0.14, 0.5, z))
			m.look(0.9).cylinder(Vector3.ZERO, 0.5, 0.28, Color("17191c"), 18)
			m.look(0.3, 0.8).cylinder(Vector3(0, -0.01, 0), 0.27, 0.30, Color("a5abb1"), 12)
			m.at = keep
		m.look(0.2, 0.0, 1.2).box(Vector3(x * 0.8, 0.95, 5.22), Vector3(0.36, 0.2, 0.03), Color("fff6dd"), 0.02)

# ---------- what moves ----------

func step(delta: float, pace: float, night: float, traffic: Traffic) -> void:
	if not on:
		return
	var d := delta * minf(1.8, maxf(0.7, pace))
	if _line > 0:
		_drive(d, night, traffic)
	if _metro == "open":
		_next_train -= d
		if _next_train <= 0.0:
			_next_train = _rng.randf_range(14.0, 26.0)
			if night < 0.4:
				_arrive(Vector2(_door + 15.0, _road - 3.2), _rng.randi_range(1, 4))
	_walk(d)
	for x in _drones:
		_fly(x, d, night)

func _drive(d: float, night: float, traffic: Traffic) -> void:
	if _bus.is_empty():
		_pause -= d
		if _pause > 0.0 or night > 0.75:
			return
		var n := MeshInstance3D.new()
		var tint := _color
		n.mesh = Traffic._mesh("coach " + tint.to_html(), func(m): _coach(m, tint))
		add_child(n)
		_bus = {"node": n, "x": _b.end.x + 95.0, "state": "come", "left": 0.0, "v": 9.0}
	var far: float = _bus.x - _stop
	var block := 1e9 # nobody drives through a lorry that is being unloaded
	if traffic != null and traffic._lorry and traffic._lorry.x < _bus.x:
		block = _bus.x - traffic._lorry.x - 11.0
	match _bus.state:
		"come":
			var v: float = minf(clampf(far * 0.9, 0.9, 11.0), clampf(block * 0.9, 0.0, 11.0))
			_bus.x -= v * d
			if far <= 0.06:
				_bus.state = "stand"
				_bus.left = 6.5
				_arrive(Vector2(_stop + 1.0, _road - 1.4), _rng.randi_range(3, 6) if _line > 1 else _rng.randi_range(2, 4))
		"stand":
			_bus.left -= d
			if _bus.left <= 0.0:
				_bus.state = "go"
				_bus.v = 0.4
		"go":
			_bus.v = minf(11.0, _bus.v + d * 2.6)
			_bus.x -= minf(_bus.v, clampf(block * 0.9, 0.0, 11.0)) * d
			if _bus.x < _b.position.x - 95.0:
				_bus.node.queue_free()
				_bus = {}
				_pause = 9.0 if _line > 1 else 26.0
				return
	_bus.node.position = Vector3(_bus.x, 0.03, _road + 1.75)
	_bus.node.rotation.y = -PI / 2.0

## People get off and go to the door.
func _arrive(at: Vector2, n: int) -> void:
	for k in n:
		if _folk.size() >= 14:
			return
		var f := Crowd.figure(_rng.randi_range(1, 9000), Color.from_hsv(_rng.randf(), 0.35, _rng.randf_range(0.3, 0.75)))
		add_child(f)
		var lane := _rng.randf_range(-0.7, 0.4)
		_folk.append({"node": f, "at": at + Vector2(_rng.randf_range(-1.6, 1.6), lane), "way": [Vector2(_door + _rng.randf_range(-0.6, 0.9), _road - 1.6 + lane), Vector2(_door + 0.5, _b.end.y - 0.8)], "wait": k * 0.55, "phase": _rng.randf() * TAU, "pace": _rng.randf_range(1.15, 1.6)})
		f.visible = false

func _walk(d: float) -> void:
	for x in _folk.duplicate():
		x.wait -= d
		if x.wait > 0.0:
			continue
		var to: Vector2 = x.way[0]
		var by: Vector2 = to - x.at
		var long: float = x.pace * d
		if by.length() <= long:
			x.at = to
			x.way.pop_front()
			if x.way.is_empty():
				x.node.queue_free()
				_folk.erase(x)
				continue
		else:
			x.at += by.normalized() * long
		x.phase += long * 4.3
		var n: MeshInstance3D = x.node
		var s := sin(x.phase)
		var c := cos(x.phase)
		n.visible = true
		n.position = Vector3(x.at.x, 0.06 - 0.025 * absf(s), x.at.y)
		if by.length() > 0.01:
			n.rotation.y = lerp_angle(n.rotation.y, atan2(by.x, by.y), 1.0 - exp(-d * 9.0))
		n.set_instance_shader_parameter("legs", Vector4(s * 0.52, maxf(0.0, -c) * 0.85 + 0.06, -s * 0.52, maxf(0.0, c) * 0.85 + 0.06))
		n.set_instance_shader_parameter("arms", Vector4(-s * 0.42, 0.28, s * 0.42, 0.28))
		n.set_instance_shader_parameter("body", Vector4(0.05, 0, 0, 0.08))

## Down to the pad with a parcel, up again without one.
func _fly(x: Dictionary, d: float, night: float) -> void:
	x.t += d
	var n: Node3D = x.node
	if x.t < 0.0:
		n.visible = false
		return
	var pad := Vector3(_door - 8.0, 0.62, _road - 3.6)
	var out := pad + Vector3(cos(x.way) * 90.0, 34.0, -absf(sin(x.way)) * 70.0 - 15.0)
	var high := pad + Vector3(0, 9.0, 0)
	n.visible = true
	var at := pad
	if x.t < 9.0:
		at = out.lerp(high, smoothstep(0.0, 1.0, x.t / 9.0))
	elif x.t < 13.0:
		at = high.lerp(pad, smoothstep(9.0, 13.0, x.t))
	elif x.t > 15.0 and x.t < 18.0:
		at = pad.lerp(high, smoothstep(15.0, 18.0, x.t))
	elif x.t >= 18.0:
		at = high.lerp(out, smoothstep(18.0, 27.0, x.t))
	x.parcel.visible = x.t < 14.0
	var was := n.position
	n.position = at + Vector3(sin(x.t * 1.7) * 0.05, sin(x.t * 2.3) * 0.05, 0)
	var move := (n.position - was) / maxf(0.001, d)
	n.rotation = Vector3(clampf(move.z * 0.02, -0.3, 0.3), n.rotation.y + d * 0.2, clampf(-move.x * 0.02, -0.3, 0.3))
	if x.t > 27.0:
		x.t = -_rng.randf_range(4.0, 22.0) - (40.0 if night > 0.6 else 0.0)
		x.way = _rng.randf() * TAU
