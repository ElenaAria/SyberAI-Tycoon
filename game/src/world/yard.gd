class_name Yard
extends RefCounted
## What stands around a building and on its roof: trees, a fountain, a statue,
## parked cars, and the sign with the company's name.

const LEAF := Color("5f9a4a")

static func model(m: Mold, kind: String) -> bool:
	match kind:
		"y_tree":
			m.look(0.9).turn(Vector3.ZERO, [Vector2(0.66, 0.0), Vector2(0.62, 0.06), Vector2(0.0, 0.10)], Color("5b4634"), 20)
			m.look(0.85).rod(Vector3(0, 0, 0), Vector3(0.05, 1.5, 0.02), 0.12, Color("7a5a3e"), 10, 0.075)
			m.rod(Vector3(0.05, 1.45, 0.02), Vector3(0.35, 2.3, 0.15), 0.06, Color("7a5a3e"), 7, 0.03)
			m.rod(Vector3(0.05, 1.45, 0.02), Vector3(-0.32, 2.4, -0.15), 0.06, Color("7a5a3e"), 7, 0.03)
			for q in [[0.0, 2.75, 0.0, 0.85, 46], [0.55, 2.35, 0.2, 0.55, 24], [-0.52, 2.45, -0.25, 0.6, 26], [0.1, 2.35, 0.55, 0.5, 20], [-0.05, 3.25, 0.1, 0.55, 22]]:
				m.crown(Vector3(q[0], q[1], q[2]), Vector3.ONE * q[3], LEAF.lightened(q[0] * 0.15 + 0.02), q[4], 0.62, int(q[4]) * 7)
		"y_hedge":
			m.look(0.95).box(Vector3(0, 0.42, 0), Vector3(2.74, 0.82, 0.54), Color("2f5227"), 0.12)
			m.on("leaf")
			m.glow = 1.0
			var r := RandomNumberGenerator.new()
			r.seed = 12
			for k in 210: # leaves on all its sides
				var side := k % 5
				var n: Vector3 = [Vector3.UP, Vector3.UP, Vector3.BACK, Vector3.FORWARD, Vector3.RIGHT if k % 2 else Vector3.LEFT][side]
				var p := Vector3(r.randf_range(-1.38, 1.38), 0.84 if n.y > 0.5 else r.randf_range(0.08, 0.82), r.randf_range(-0.27, 0.27))
				if absf(n.z) > 0.5: p.z = n.z * 0.28
				if absf(n.x) > 0.5: p.x = n.x * 1.38
				var lean := (n + Vector3(r.randf_range(-0.6, 0.6), r.randf_range(-0.2, 0.6), r.randf_range(-0.6, 0.6))).normalized()
				var u := lean.cross(Vector3(0.3, 1.0, 0.2)).normalized().rotated(lean, r.randf() * TAU) * 0.17
				var v := lean.cross(u)
				m.quad([p - u - v, p + u - v, p + u + v, p - u + v], [n], Color(Color("5a8f47").darkened(r.randf() * 0.25 + (0.0 if n.y > 0.5 else 0.12)), 0.96), [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)])
			m.glow = 0.0
			m.on("solid")
		"y_bed":
			m.look(0.9).box(Vector3(0, 0.16, 0), Vector3(1.9, 0.32, 0.9), Color("8d735d"), 0.03)
			m.box(Vector3(0, 0.3, 0), Vector3(1.76, 0.06, 0.76), Color("4a3a2c"), 0.0)
			for k in 16:
				var at := Vector3(-0.78 + (k % 8) * 0.222, 0.46, -0.18 + (k / 8) * 0.36)
				m.look(0.8).rod(at - Vector3(0, 0.14, 0), at, 0.014, Color("4f8a3e"), 5)
				m.ball(at, Vector3(0.075, 0.06, 0.075), [Color("e0526a"), Color("f0b73f"), Color("f4f1ea"), Color("9a6bd0")][k % 4], 8)
		"y_lamp":
			m.look(0.5, 0.5).cylinder(Vector3.ZERO, 0.13, 0.2, Color("39424d"), 12)
			m.rod(Vector3(0, 0.1, 0), Vector3(0, 2.5, 0), 0.04, Color("39424d"), 8)
			m.look(0.3, 0.0, 1.5).ball(Vector3(0, 2.66, 0), Vector3.ONE * 0.19, Color("ffe6b8"), 16)
		"y_flag":
			m.look(0.4, 0.5).cylinder(Vector3.ZERO, 0.22, 0.14, Color("8d9297"), 16)
			m.rod(Vector3(0, 0.1, 0), Vector3(0, 6.0, 0), 0.045, Color("d9dee2"), 10, 0.03)
			m.ball(Vector3(0, 6.05, 0), Vector3.ONE * 0.07, Color("e0b04a"), 10)
			for k in 6: # it waves a little
				var a := Vector3(0.04 + k * 0.26, 0, sin(k * 1.1) * 0.09)
				var b := Vector3(0.3 + k * 0.26, 0, sin((k + 1) * 1.1) * 0.09)
				for s in [1, -1]:
					var p := [a + Vector3(0, 4.9, 0), b + Vector3(0, 4.9, 0), b + Vector3(0, 5.85, 0), a + Vector3(0, 5.85, 0)]
					if s < 0: p.reverse()
					m.look(0.8).quad(p, [Vector3(0, 0, s)], Kit.ORANGE if k % 6 < 4 else Kit.ORANGE.darkened(0.12))
		"y_bikes":
			m.look(0.4, 0.5)
			for k in 5:
				var x := -1.2 + k * 0.6
				m.rod(Vector3(x, 0, 0.3), Vector3(x, 0.75, 0.3), 0.025, Kit.STEEL, 6)
				m.rod(Vector3(x, 0.75, 0.3), Vector3(x, 0.75, -0.3), 0.025, Kit.STEEL, 6)
				m.rod(Vector3(x, 0.75, -0.3), Vector3(x, 0, -0.3), 0.025, Kit.STEEL, 6)
			for k in 3:
				var x := -0.95 + k * 0.62 + (0.6 if k == 2 else 0.0)
				var c: Color = [Color("c0392b"), Color("2f6fa8"), Color("e0e2e4")][k]
				for z in [-0.42, 0.42]:
					m.at = Transform3D(Basis(Vector3(0, 0, 1), PI / 2.0), Vector3(x, 0.34, z))
					var ring := []
					for q in 9: ring.append(Vector2(0.31 + cos(TAU * q / 8.0) * 0.022, sin(TAU * q / 8.0) * 0.022))
					m.look(0.8).turn(Vector3.ZERO, ring, Color("1c1f23"), 22)
				m.at = Transform3D.IDENTITY
				m.look(0.4, 0.2)
				for l in [[Vector3(x, 0.34, 0.42), Vector3(x, 0.72, 0.16)], [Vector3(x, 0.72, 0.16), Vector3(x, 0.72, -0.28)], [Vector3(x, 0.34, -0.42), Vector3(x, 0.86, -0.3)], [Vector3(x, 0.34, 0.02), Vector3(x, 0.84, 0.18)], [Vector3(x, 0.34, 0.02), Vector3(x, 0.72, -0.28)], [Vector3(x, 0.34, 0.42), Vector3(x, 0.34, 0.02)]]:
					m.rod(l[0], l[1], 0.018, c, 6)
				m.look(0.7).box(Vector3(x, 0.88, 0.2), Vector3(0.12, 0.05, 0.24), Kit.DARK, 0.02)
				m.rod(Vector3(x - 0.22, 0.92, -0.3), Vector3(x + 0.22, 0.92, -0.3), 0.016, Kit.DARK, 6)
		"y_fountain":
			m.look(0.8).turn(Vector3.ZERO, [Vector2(1.9, 0), Vector2(1.9, 0.42), Vector2(1.66, 0.42), Vector2(1.6, 0.16), Vector2(0.0, 0.16)], Color("c9c3b4"), 40)
			m.look(0.06, 0.1).cylinder(Vector3(0, 0.3, 0), 1.63, 0.03, Color("5fa6c4"), 40)
			m.look(0.8).cylinder(Vector3(0, 0.1, 0), 0.24, 1.0, Color("c9c3b4"), 20, 0.16)
			m.turn(Vector3(0, 1.05, 0), [Vector2(0.1, 0), Vector2(0.72, 0.2), Vector2(0.76, 0.28), Vector2(0.64, 0.24), Vector2(0, 0.14)], Color("c9c3b4"), 32)
			for k in 12: # the water
				var a := TAU * k / 12.0
				var last := Vector3(cos(a) * 0.7, 1.32, sin(a) * 0.7)
				for q in range(1, 5):
					var to := Vector3(cos(a) * (0.7 + q * 0.11), 1.32 - pow(q / 4.0, 2.0) * 1.0, sin(a) * (0.7 + q * 0.11))
					m.look(0.1, 0.0, 0.12).rod(last, to, 0.022, Color("bfe2ee"), 5)
					last = to
			m.rod(Vector3(0, 1.2, 0), Vector3(0, 1.95, 0), 0.05, Color("d3edf5"), 8, 0.02)
		"y_statue":
			m.look(0.8).box(Vector3(0, 0.12, 0), Vector3(1.7, 0.24, 1.7), Color("b9b4a8"), 0.02)
			m.box(Vector3(0, 0.75, 0), Vector3(1.0, 1.1, 1.0), Color("cbc6ba"), 0.03)
			m.look(0.3, 0.7).box(Vector3(0, 0.8, 0.51), Vector3(0.6, 0.24, 0.02), Color("b8893f"), 0.005)
			var bronze := Color("7a6240")
			m.look(0.35, 0.75) # somebody who looks far ahead, with a laptop under the arm
			for x in [-0.13, 0.13]:
				m.rod(Vector3(x, 1.3, 0.02), Vector3(x * 0.8, 2.1, 0), 0.1, bronze, 10, 0.12)
				m.box(Vector3(x, 1.35, 0.07), Vector3(0.17, 0.1, 0.34), bronze, 0.03)
			m.rod(Vector3(0, 2.05, 0), Vector3(0, 2.75, 0), 0.21, bronze, 14, 0.25)
			m.rod(Vector3(0.25, 2.68, 0), Vector3(0.5, 3.1, 0.34), 0.07, bronze, 8)
			m.rod(Vector3(0.5, 3.1, 0.34), Vector3(0.62, 3.3, 0.78), 0.06, bronze, 8)
			m.rod(Vector3(-0.25, 2.68, 0), Vector3(-0.36, 2.2, 0.06), 0.07, bronze, 8)
			m.box(Vector3(-0.36, 2.15, 0.1), Vector3(0.06, 0.34, 0.5), bronze.darkened(0.2), 0.01)
			m.ball(Vector3(0, 3.08, 0.02), Vector3(0.17, 0.2, 0.18), bronze, 16)
			m.ball(Vector3(0, 3.18, -0.02), Vector3(0.18, 0.15, 0.19), bronze.darkened(0.25), 14)
		"y_art":
			m.look(0.8).cylinder(Vector3.ZERO, 1.25, 0.16, Color("b9b4a8"), 36)
			for k in 3: # three rings that lean on each other
				var ring := []
				for q in 13: ring.append(Vector2(0.95 - k * 0.14 + cos(TAU * q / 12.0) * 0.11, sin(TAU * q / 12.0) * 0.11))
				m.at = Transform3D(Basis(Vector3(0, 1, 0), k * 1.05) * Basis(Vector3(0, 0, 1), PI / 2.0 - 0.16 * k), Vector3(0, 1.16, 0))
				m.look(0.18, 0.85).turn(Vector3.ZERO, ring, [Kit.ORANGE, Color("d8dde2"), Color("2f7d73")][k], 44)
			m.at = Transform3D.IDENTITY
		"y_car":
			m.on("floor")
			m.glow = 4.0
			m.quad([Vector3(-1.45, 0.012, -2.45), Vector3(1.45, 0.012, -2.45), Vector3(1.45, 0.012, 2.45), Vector3(-1.45, 0.012, 2.45)], [Vector3.UP], Color("6a6e74"))
			m.glow = 0.0
			m.on("solid")
			for x in [-1.42, 1.42]:
				m.look(0.9).box(Vector3(x, 0.02, 0), Vector3(0.1, 0.02, 4.7), Color("e8e6dc"), 0.0)
			Surroundings._car(m, Color("2f6fa8"))
		"y_grill":
			m.look(0.7).cylinder(Vector3(-0.5, 0.0, -0.3), 0.04, 0.75, Kit.DARK, 8)
			m.look(0.5, 0.3).turn(Vector3(-0.5, 0.7, -0.3), [Vector2(0.0, 0), Vector2(0.24, 0.04), Vector2(0.36, 0.22), Vector2(0.33, 0.22), Vector2(0, 0.14)], Color("2a2d31"), 24)
			m.look(0.3, 0.0, 1.2).cylinder(Vector3(-0.5, 0.84, -0.3), 0.28, 0.02, Color("e2622a"), 20)
			m.look(0.4, 0.6)
			for k in 7:
				m.rod(Vector3(-0.8 + k * 0.1, 0.93, -0.55), Vector3(-0.8 + k * 0.1, 0.93, -0.05), 0.008, Kit.STEEL, 4)
			m.look(0.8).box(Vector3(0.45, 0.72, 0.2), Vector3(0.9, 0.05, 1.3), Kit.WOOD, 0.01)
			for z in [-0.35, 0.75]:
				m.box(Vector3(0.45, 0.36, z), Vector3(0.7, 0.7, 0.05), Kit.WOOD, 0.01)
			m.look(0.6).ball(Vector3(0.45, 0.8, 0.1), Vector3(0.16, 0.05, 0.16), Color("e9ebee"), 14)
			m.ball(Vector3(0.45, 0.84, 0.1), Vector3(0.11, 0.05, 0.11), Color("a8442f"), 10)
		_:
			return false
	return true

# ---------- on the roof ----------

## Lawn, bushes and paths, or boards with tables and parasols, over one room's part of the roof.
static func on_roof(m: Mold, kind: String, cells: Dictionary, y: float, seed_: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed_ * 7 + 3
	var list := cells.keys().filter(func(q): return cells.has(q + Vector3i(1, 0, 0)) and cells.has(q + Vector3i(-1, 0, 0)) and cells.has(q + Vector3i(0, 0, 1)) and cells.has(q + Vector3i(0, 0, -1)))
	if list.is_empty():
		return
	for k in list.size() / (9 if kind == "lawn" else 22):
		var q: Vector3i = list[r.randi() % list.size()]
		var at := Vector3(q.x + 0.5, y, q.z + 0.5)
		if kind == "lawn":
			match r.randi() % 5:
				0, 1:
					m.crown(at + Vector3(0, 0.25, 0), Vector3(r.randf_range(0.35, 0.6), r.randf_range(0.3, 0.55), r.randf_range(0.35, 0.6)), LEAF.darkened(r.randf() * 0.25), 16, 0.45, r.randi() % 999, 0.05)
				2:
					for f in 7:
						m.look(0.8).ball(at + Vector3(r.randf_range(-0.45, 0.45), 0.12, r.randf_range(-0.45, 0.45)), Vector3.ONE * 0.06, [Color("e0526a"), Color("f0b73f"), Color("f4f1ea")][f % 3], 6)
				3:
					m.look(0.9).rod(at, at + Vector3(0, 1.0, 0), 0.05, Color("7a5a3e"), 6)
					m.crown(at + Vector3(0, 1.35, 0), Vector3.ONE * 0.5, LEAF.lightened(0.05), 22, 0.5, r.randi() % 999, 0.1)
				4:
					m.look(0.85).box(at + Vector3(0, 0.2, 0), Vector3(1.3, 0.07, 0.4), Kit.WOOD, 0.01)
					for x in [-0.5, 0.5]: m.box(at + Vector3(x, 0.09, 0), Vector3(0.08, 0.2, 0.36), Kit.DARK, 0.0)
		else:
			m.look(0.5, 0.3).rod(at, at + Vector3(0, 2.1, 0), 0.03, Kit.STEEL, 8)
			m.look(0.8).turn(at + Vector3(0, 1.85, 0), [Vector2(1.05, 0), Vector2(0.55, 0.25), Vector2(0.02, 0.38)], [Kit.ORANGE, Color("f0ece2"), Color("2f7d73")][k % 3], 10, false)
			m.look(0.6).cylinder(at + Vector3(0, 0.68, 0), 0.45, 0.04, Color("e9ebee"), 20)
			for s in 3:
				var a := TAU * s / 3.0 + 0.4
				m.look(0.7).cylinder(at + Vector3(cos(a) * 0.8, 0.0, sin(a) * 0.8), 0.2, 0.42, Kit.WOOD, 12)

# ---------- the sign ----------

## The company's name in front of the building, and in large letters on its roof.
static func sign_of(c: Dictionary, w: Dictionary, roofed: bool) -> Node3D:
	var n := Node3D.new()
	var kind: String = Style.of(c).sign
	if kind == "none":
		return n
	var front := -99999
	var box := Rect2()
	var top := 0
	for r in c.rooms:
		var b := Rect2(Campus.box_of(r))
		if int(r.floor) == 0:
			box = b if box.size == Vector2.ZERO else box.merge(b)
			front = maxi(front, int(b.end.y))
		top = maxi(top, int(r.floor) + 1)
	var door := box.get_center().x
	for e in c.holes:
		if e.z == 0 and e.x == 0 and int(e.w) == front and c.holes[e] in ["door", "glass"]:
			door = e.y
	var color := Color(w.co.color)
	var glow := kind == "light"
	n.add_child(_letters(w.co.name, color, Vector3(door + 3.4, 0.72, front + 2.6), 0.42, glow, true))
	if kind in ["roof", "light"] and roofed:
		n.add_child(_letters(w.co.name, color, Vector3(box.get_center().x, top * Building.STOREY + 1.25, front - 0.5), clampf(box.size.x / maxf(8.0, w.co.name.length()) * 0.9, 0.8, 1.9), glow, false))
	return n

static func _letters(name: String, color: Color, at: Vector3, high: float, glow: bool, board: bool) -> Node3D:
	var n := Node3D.new()
	n.position = at
	var text := TextMesh.new() # real letters, a hand's breadth deep
	text.text = name
	text.font = Ui.head
	text.font_size = 64
	text.pixel_size = high / 64.0
	text.depth = high * (0.05 if board else 0.09)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("f4f6f8") if board or glow else color.lightened(0.1)
	paint.roughness = 0.5
	if glow:
		paint.emission_enabled = true
		paint.emission = Color("ffffff").lerp(color, 0.12)
		paint.emission_energy_multiplier = 0.5
	text.material = paint
	var l := MeshInstance3D.new()
	l.mesh = text
	l.position = Vector3(high * 0.55, 0, 0.08)
	n.add_child(l)
	var wide: float = Ui.head.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x * high / 64.0 + high * 1.6
	var m := Mold.new()
	if board:
		m.look(0.6).box(Vector3(0, 0, 0), Vector3(wide + 0.3, high * 2.1, 0.12), Color("242b34"), 0.04)
		for x in [-wide / 2.0 + 0.2, wide / 2.0 - 0.2]:
			m.look(0.5, 0.4).box(Vector3(x, -0.6, -0.02), Vector3(0.1, 0.9, 0.08), Color("8f979e"), 0.01)
	else:
		m.look(0.5, 0.5)
		for k in int(wide / 1.6) + 1:
			var x := -wide / 2.0 + k * 1.6
			m.rod(Vector3(x, -1.2, -0.1), Vector3(x, high * 0.4, -0.1), 0.04, Color("6b757d"), 6)
		m.rod(Vector3(-wide / 2.0, -high * 0.45, -0.1), Vector3(wide / 2.0, -high * 0.45, -0.1), 0.05, Color("6b757d"), 6)
	m.at = Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(-wide / 2.0 + high * 0.8, 0, 0.02))
	m.look(0.3, 0.1, 1.6 if glow else 0.15).cylinder(Vector3.ZERO, high * 0.48, 0.1, color, 6)
	m.look(0.4, 0.0, 1.2 if glow else 0.0).cylinder(Vector3(0, 0.02, 0), high * 0.2, 0.1, Color.WHITE, 18)
	var x := MeshInstance3D.new()
	x.mesh = m.mesh(Mats.all())
	n.add_child(x)
	if glow:
		var light := OmniLight3D.new()
		light.position = Vector3(0, 0.1, 1.2)
		light.omni_range = 5.0 + wide * 0.6
		light.light_color = color.lightened(0.35)
		light.light_energy = 0.7
		n.add_child(light)
	return n
