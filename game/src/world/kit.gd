class_name Kit
extends RefCounted
## Every piece of furniture, and the people, as 3D parts. Pieces are modelled
## around the middle of their cells, with their back towards -z.

const WOOD := Color("b98556")
const OAK := Color("d3a877")
const DARK := Color("2b3038")
const STEEL := Color("9aa3ad")
const WHITE := Color("e9ebee")
const FABRIC := Color("56606e")
const LEAF := Color("4d8a47")
const LEAF_2 := Color("69a656")
const POT := Color("d9d4cb")
const RED := Color("b8443c")
const TEAL := Color("2e8c86")
const ORANGE := Color("e67a2e")

static var _meshes := {}

static func item(kind: String, look: int) -> ArrayMesh:
	var key := "%s %d" % [kind, look]
	if not _meshes.has(key):
		var m := Mold.new()
		if not Yard.model(m, kind) and not Relics.model(m, kind) and not Homely.model(m, kind):
			_model(m, kind, look)
		if Build.ITEMS[kind].get("wall", false) or kind in ["shelf", "kitchen"]: # in front of the wall, not inside it
			for k in m.parts:
				var v: PackedVector3Array = m.parts[k].v
				for i in v.size():
					v[i].z += 0.075
				m.parts[k].v = v
		_meshes[key] = m.mesh(Mats.all())
	return _meshes[key]

## How many different versions of a piece there are.
static func looks(kind: String) -> int:
	return {"desk": 4, "plant": 3, "art": 3, "shelf": 2}.get(kind, 1)

# ---------- small things ----------

static func _chair(m: Mold, at: Vector3, yaw: float, color: Color, office := true) -> void:
	var keep := m.at
	m.at = keep * Transform3D(Basis(Vector3.UP, yaw), at) # faces +z
	m.look(0.75)
	if office:
		for i in 5:
			var a := TAU * i / 5.0 + 0.3
			m.rod(Vector3(0, 0.09, 0), Vector3(cos(a) * 0.27, 0.06, sin(a) * 0.27), 0.022, DARK, 6)
			m.ball(Vector3(cos(a) * 0.27, 0.035, sin(a) * 0.27), Vector3.ONE * 0.034, Color("15181c"), 6)
		m.look(0.35, 0.8).cylinder(Vector3(0, 0.08, 0), 0.03, 0.32, STEEL, 8)
	else:
		for s in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
			m.rod(Vector3(s[0] * 0.19, 0, s[1] * 0.18), Vector3(s[0] * 0.17, 0.43, s[1] * 0.16), 0.016, DARK, 6)
	m.look(0.92)
	m.box(Vector3(0, 0.455, 0.01), Vector3(0.46, 0.075, 0.45), color, 0.035)
	m.at = m.at * Transform3D(Basis(Vector3.RIGHT, -0.16), Vector3(0, 0.5, -0.205))
	m.box(Vector3(0, 0.27, 0), Vector3(0.43, 0.46 if office else 0.36, 0.055), color, 0.027)
	m.at = keep * Transform3D(Basis(Vector3.UP, yaw), at)
	if office:
		m.look(0.6)
		for s in [-1.0, 1.0]:
			m.box(Vector3(s * 0.265, 0.655, -0.01), Vector3(0.045, 0.028, 0.25), DARK, 0.012)
			m.box(Vector3(s * 0.265, 0.55, -0.05), Vector3(0.026, 0.2, 0.035), DARK, 0.008)
	m.at = keep

static func _monitor(m: Mold, at: Vector3, yaw := 0.0, w := 0.62, h := 0.36) -> void:
	var keep := m.at
	m.at = keep * Transform3D(Basis(Vector3.UP, yaw), at)
	m.look(0.4, 0.3)
	m.box(Vector3(0, 0.008, 0), Vector3(0.22, 0.014, 0.17), DARK, 0.005)
	m.box(Vector3(0, 0.12, -0.03), Vector3(0.045, 0.24, 0.02), DARK, 0.006)
	m.box(Vector3(0, 0.22 + h / 2.0, -0.012), Vector3(w, h, 0.028), Color("14171b"), 0.009)
	_screen(m, Vector3(0, 0.22 + h / 2.0, 0.0035), w - 0.026, h - 0.026)
	m.at = keep

static func _screen(m: Mold, at: Vector3, w: float, h: float, always := false) -> void:
	m.on("screen")
	var c := Color(1, 1, 1, 1.0 if not always else 2.0)
	m.quad([at + Vector3(-w / 2, -h / 2, 0), at + Vector3(w / 2, -h / 2, 0), at + Vector3(w / 2, h / 2, 0), at + Vector3(-w / 2, h / 2, 0)], [Vector3(0, 0, 1)], c, [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)])
	m.on("solid")

static func _mug(m: Mold, at: Vector3, c: Color) -> void:
	m.look(0.35).cylinder(at, 0.038, 0.09, c, 10)

static func _leaves(m: Mold, seed_: int, at: Vector3, spread: float, height: float, n: int, long: float) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	m.look(0.65)
	for i in n:
		var a := TAU * i / n * 2.4 + r.randf() * 0.5
		var up: float = 0.35 + 0.65 * float(i) / n
		var dir := Vector3(cos(a) * spread, height * up, sin(a) * spread)
		var tip := at + dir * (0.8 + 0.35 * r.randf())
		var side := dir.cross(Vector3.UP).normalized() * (0.055 + 0.05 * r.randf()) * long
		var mid := at.lerp(tip, 0.55) + Vector3(0, 0.05, 0)
		var c := LEAF.lerp(LEAF_2, r.randf()).darkened(r.randf() * 0.18)
		var fold := Vector3(0, -0.035, 0) * long
		for s in [-1.0, 1.0]:
			for flip in [1.0, -1.0]:
				var nn: Vector3 = (Vector3.UP * flip + side.normalized() * s * 0.5).normalized()
				var i0 := m.vertex(at.lerp(tip, 0.12), nn, c)
				var i1 := m.vertex(mid + side * s + fold, nn, c)
				var i2 := m.vertex(mid, nn, c.lightened(0.06))
				var i3 := m.vertex(tip + Vector3(0, -0.12 * long, 0), nn, c.lightened(0.1))
				m.tri(i0, i1, i2)
				m.tri(i2, i1, i3)
		m.rod(at, mid, 0.007, LEAF.darkened(0.3), 4)

# ---------- furniture ----------

static func _model(m: Mold, kind: String, look: int) -> void:
	match kind:
		"desk":
			var top: Color = [OAK, WHITE, OAK, Color("c9b9a4")][look]
			m.look(0.5).box(Vector3(0, 0.735, -0.5), Vector3(1.84, 0.04, 0.82), top, 0.012)
			m.look(0.45, 0.5)
			for s in [-1.0, 1.0]:
				m.box(Vector3(s * 0.86, 0.36, -0.5), Vector3(0.045, 0.72, 0.7), DARK, 0.01)
			m.look(0.95).box(Vector3(0, 0.66, -0.94), Vector3(1.96, 1.24, 0.05), FABRIC, 0.015)
			m.look(0.4, 0.6).box(Vector3(0, 1.29, -0.94), Vector3(1.98, 0.03, 0.065), STEEL, 0.008)
			_monitor(m, Vector3(0.02 if look != 2 else -0.32, 0.755, -0.68), 0.0 if look != 2 else 0.14)
			if look == 2:
				_monitor(m, Vector3(0.36, 0.755, -0.68), -0.18)
			m.look(0.6)
			m.box(Vector3(0, 0.763, -0.33), Vector3(0.43, 0.016, 0.14), Color("22262c") if look != 1 else Color("d6d9dd"), 0.006)
			m.box(Vector3(0.32, 0.766, -0.33), Vector3(0.062, 0.022, 0.1), Color("22262c"), 0.01)
			m.look(0.5, 0.2).box(Vector3(0.66, 0.235, -0.52), Vector3(0.2, 0.44, 0.46), Color("20242a"), 0.012)
			m.look(0.3, 0.0, 2.5).box(Vector3(0.66, 0.4, -0.288), Vector3(0.02, 0.02, 0.006), Color("4db7ff"), 0.0)
			m.look(0.8)
			match look:
				0:
					_mug(m, Vector3(-0.58, 0.755, -0.4), ORANGE)
					m.look(0.85).box(Vector3(-0.6, 0.775, -0.68), Vector3(0.22, 0.035, 0.3), Color("e9e4d8"), 0.004)
				1:
					m.look(0.85).box(Vector3(-0.62, 0.8, -0.7), Vector3(0.05, 0.24 - 0.14, 0.2), RED, 0.004)
					m.box(Vector3(-0.56, 0.805, -0.7), Vector3(0.05, 0.11, 0.2), TEAL, 0.004)
					_mug(m, Vector3(0.6, 0.755, -0.36), WHITE)
				2:
					_mug(m, Vector3(-0.68, 0.755, -0.38), Color("3a6fb0"))
				3:
					m.look(0.8).cylinder(Vector3(-0.66, 0.755, -0.7), 0.055, 0.09, POT, 10)
					_leaves(m, 5, Vector3(-0.66, 0.83, -0.7), 0.1, 0.2, 9, 0.6)
					m.look(0.85).box(Vector3(0.56, 0.762, -0.4), Vector3(0.21, 0.01, 0.29), Color("f3f1ea"), 0.002)
			_chair(m, Vector3(0, 0, 0.27), PI, [Color("3d4653"), Color("2f5d77"), Color("3d4653"), Color("7a4030")][look])
		"boss":
			m.look(0.3).box(Vector3(0, 0.75, 0.0), Vector3(2.3, 0.06, 0.95), Color("6b4329"), 0.018)
			for s in [-1.0, 1.0]:
				m.box(Vector3(s * 0.85, 0.36, 0.0), Vector3(0.45, 0.72, 0.82), Color("5a3722"), 0.014)
				for k in 3:
					m.look(0.3, 0.8).box(Vector3(s * 0.85, 0.16 + k * 0.22, -0.415), Vector3(0.14, 0.015, 0.014), Color("c9a55a"), 0.004)
					m.look(0.3)
			m.box(Vector3(0, 0.42, 0.36), Vector3(1.3, 0.6, 0.03), Color("5a3722"), 0.01)
			_monitor(m, Vector3(0.45, 0.78, 0.14), PI + 0.25, 0.7, 0.4)
			m.look(0.6).box(Vector3(0.05, 0.79, -0.22), Vector3(0.4, 0.014, 0.13), Color("22262c"), 0.005)
			m.look(0.85).box(Vector3(-0.6, 0.795, 0.0), Vector3(0.24, 0.03, 0.31), Color("e9e4d8"), 0.004)
			m.look(0.25, 0.9).cylinder(Vector3(-0.85, 0.78, 0.25), 0.07, 0.02, Color("c9a55a"), 12)
			m.rod(Vector3(-0.85, 0.8, 0.25), Vector3(-0.85, 1.08, 0.2), 0.01, Color("c9a55a"))
			m.look(0.5, 0.0, 0.8).turn(Vector3(-0.85, 1.05, 0.2), [Vector2(0.13, 0.0), Vector2(0.08, 0.13)], Color("ffdf9e"), 14)
			_chair(m, Vector3(0, 0, -1.05), 0.0, Color("4a2c20"))
			for s in [-0.6, 0.6]:
				_chair(m, Vector3(s, 0, 1.05), PI, Color("4a5361"), false)
		"bench":
			m.look(0.35).box(Vector3(0, 0.9, -0.5), Vector3(2.86, 0.05, 0.84), Color("eef2f4"), 0.012)
			for x in [-1.1, 0.0, 1.1]:
				m.look(0.55).box(Vector3(x, 0.45, -0.52), Vector3(0.7, 0.84, 0.7), Color("cfd8de"), 0.012)
				m.look(0.4, 0.6).box(Vector3(x, 0.72, -0.165), Vector3(0.22, 0.016, 0.016), STEEL, 0.004)
			m.look(0.4, 0.3).box(Vector3(-0.95, 1.09, -0.6), Vector3(0.5, 0.33, 0.42), Color("39434f"), 0.02)
			_screen(m, Vector3(-0.95, 1.11, -0.386), 0.34, 0.2)
			_monitor(m, Vector3(0.3, 0.925, -0.7), 0.1)
			m.look(0.3, 0.7).cylinder(Vector3(1.0, 0.925, -0.6), 0.13, 0.05, STEEL, 16)
			m.rod(Vector3(1.0, 0.95, -0.68), Vector3(1.0, 1.35, -0.68), 0.018, STEEL)
			m.rod(Vector3(1.0, 1.3, -0.68), Vector3(1.0, 1.24, -0.5), 0.03, DARK)
			for k in 3:
				m.look(0.1, 0.0, 0.25).cylinder(Vector3(-0.42 + k * 0.09, 0.925, -0.4), 0.022, 0.13, [Color("5bc0de"), Color("f0a33a"), Color("7bcf7b")][k], 8)
			m.look(0.9).box(Vector3(0, 1.62, -0.88), Vector3(2.7, 0.04, 0.22), Color("cfd8de"), 0.008)
			for k in 7:
				m.look(0.6).box(Vector3(-1.2 + k * 0.38, 1.73, -0.88), Vector3(0.2, 0.18, 0.15), [TEAL, WHITE, ORANGE, Color("44617c")][k % 4], 0.01)
		"board":
			m.look(0.25).box(Vector3(0, 1.5, -0.47), Vector3(1.8, 1.05, 0.03), Color("f6f8f9"), 0.008)
			m.look(0.35, 0.7)
			for s in [-1.0, 1.0]:
				m.box(Vector3(0, 1.5 + s * 0.535, -0.462), Vector3(1.86, 0.03, 0.045), STEEL, 0.006)
				m.box(Vector3(s * 0.915, 1.5, -0.462), Vector3(0.03, 1.1, 0.045), STEEL, 0.006)
			m.box(Vector3(0, 0.955, -0.42), Vector3(0.9, 0.02, 0.09), STEEL, 0.004)
			m.look(0.8)
			for k in 6: # a plan with boxes and arrows
				var x := -0.65 + (k % 3) * 0.62
				var y := 1.72 - (k / 3) * 0.42
				m.box(Vector3(x, y, -0.452), Vector3(0.3, 0.2, 0.004), [Color("3b7dd8"), Color("e67a2e"), Color("3aa06a")][k % 3], 0.0)
				m.box(Vector3(x, y, -0.4505), Vector3(0.27, 0.17, 0.004), Color("f6f8f9"), 0.0)
				if k % 3 < 2:
					m.box(Vector3(x + 0.31, y, -0.452), Vector3(0.26, 0.012, 0.004), Color("3a4048"), 0.0)
		"shelf":
			var c: Color = [WOOD, Color("e2e4e6")][look]
			m.look(0.6)
			for s in [-1.0, 1.0]:
				m.box(Vector3(s * 0.91, 0.95, -0.27), Vector3(0.04, 1.9, 0.38), c, 0.008)
			m.box(Vector3(0, 0.95, -0.45), Vector3(1.8, 1.88, 0.015), c.darkened(0.12), 0.0)
			var r := RandomNumberGenerator.new()
			r.seed = 11 + look
			for k in 6:
				m.look(0.6).box(Vector3(0, 0.05 + k * 0.36, -0.27), Vector3(1.8, 0.03, 0.37), c, 0.006)
				if k == 5:
					continue
				var x := -0.86
				while x < 0.8:
					if r.randf() < 0.16:
						x += 0.18
						continue
					var w := 0.03 + r.randf() * 0.035
					var h := 0.2 + r.randf() * 0.1
					m.look(0.85).box(Vector3(x + w / 2.0, 0.067 + k * 0.36 + h / 2.0, -0.25), Vector3(w, h, 0.21), [RED, TEAL, Color("3c5a86"), Color("d7a441"), Color("8a8f98"), Color("6d4c86")][r.randi() % 6].darkened(r.randf() * 0.2), 0.004)
					x += w + 0.004
		"cabinet":
			m.look(0.45, 0.4).box(Vector3(0, 0.66, -0.2), Vector3(0.5, 1.3, 0.56), Color("8f99a5"), 0.012)
			for k in 4:
				m.box(Vector3(0, 0.19 + k * 0.315, 0.085), Vector3(0.46, 0.295, 0.014), Color("a4aeb9"), 0.005)
				m.look(0.3, 0.8).box(Vector3(0, 0.26 + k * 0.315, 0.1), Vector3(0.13, 0.018, 0.02), DARK, 0.005)
				m.look(0.45, 0.4)
			m.look(0.8).box(Vector3(0.02, 1.36, -0.2), Vector3(0.34, 0.1, 0.26), Color("c7a57b"), 0.006)
		"printer":
			m.look(0.85).box(Vector3(0, 0.4, -0.14), Vector3(0.62, 0.78, 0.6), Color("d7dbdf"), 0.02)
			m.box(Vector3(0, 0.94, -0.14), Vector3(0.66, 0.3, 0.62), Color("eceef0"), 0.03)
			m.look(0.4).box(Vector3(0, 0.88, 0.16), Vector3(0.44, 0.05, 0.06), DARK, 0.004)
			m.look(0.85).box(Vector3(0, 0.875, 0.23), Vector3(0.3, 0.008, 0.2), Color("fbfaf6"), 0.0)
			m.look(0.3, 0.0, 1.2).box(Vector3(0.2, 1.093, 0.02), Vector3(0.14, 0.012, 0.09), Color("49b6ff"), 0.003)
		"table":
			m.look(0.35).box(Vector3(0, 0.73, 0), Vector3(2.7, 0.05, 1.35), OAK, 0.02)
			m.look(0.45, 0.6)
			for s in [-1.0, 1.0]:
				m.box(Vector3(s * 0.9, 0.36, 0), Vector3(0.08, 0.7, 0.75), DARK, 0.012)
				m.box(Vector3(s * 0.9, 0.025, 0), Vector3(0.12, 0.045, 1.05), DARK, 0.012)
			m.look(0.85)
			for k in 4:
				m.box(Vector3(-0.8 + k * 0.52, 0.76, 0.35 * (1 if k % 2 else -1)), Vector3(0.21, 0.006, 0.29), Color("f6f4ee"), 0.0)
			m.look(0.4).box(Vector3(0.1, 0.775, 0.02), Vector3(0.2, 0.035, 0.2), DARK, 0.03)
			for x in [-0.9, 0.0, 0.9]:
				_chair(m, Vector3(x, 0, -1.42), 0.0, Color("7c3440"), false)
				_chair(m, Vector3(x, 0, 1.42), PI, Color("7c3440"), false)
		"round":
			m.look(0.32)
			m.at = Transform3D(Basis.from_scale(Vector3(1.62, 1.0, 1.0)), Vector3.ZERO)
			m.turn(Vector3(0, 0.7, 0), [Vector2(0, 0), Vector2(1.22, 0), Vector2(1.26, 0.025), Vector2(1.24, 0.055), Vector2(0, 0.055)], OAK, 40)
			m.at = Transform3D.IDENTITY
			m.look(0.45, 0.6)
			for s in [-1.0, 1.0]:
				m.cylinder(Vector3(s * 0.95, 0, 0), 0.36, 0.035, DARK, 20)
				m.cylinder(Vector3(s * 0.95, 0.03, 0), 0.075, 0.68, DARK, 12)
			m.look(0.4).box(Vector3(0, 0.775, 0), Vector3(1.1, 0.02, 0.1), DARK, 0.006)
			m.look(0.85)
			for k in 7:
				var a := TAU * k / 7.0
				m.box(Vector3(cos(a) * 1.45, 0.76, sin(a) * 0.82), Vector3(0.21, 0.006, 0.28), Color("f6f4ee"), 0.0)
			for s in [[-1.6, -1.95, 0.0], [-0.55, -2.0, 0.0], [0.55, -2.0, 0.0], [1.6, -1.95, 0.0], [-1.6, 1.95, PI], [-0.55, 2.0, PI], [0.55, 2.0, PI], [1.6, 1.95, PI], [-2.5, 0.0, PI / 2.0], [2.5, 0.0, -PI / 2.0]]:
				_chair(m, Vector3(s[0], 0, s[1]), s[2], Color("7c3440"), false)
		"screen":
			m.look(0.35, 0.4).box(Vector3(0, 1.55, -0.45), Vector3(1.75, 1.0, 0.055), Color("101317"), 0.012)
			_screen(m, Vector3(0, 1.55, -0.421), 1.69, 0.94, true)
		"kitchen":
			m.look(0.6)
			m.box(Vector3(-0.5, 0.43, -0.16), Vector3(1.96, 0.84, 0.6), Color("dfe3e6"), 0.01)
			for k in 4:
				m.box(Vector3(-1.235 + k * 0.49, 0.45, 0.147), Vector3(0.47, 0.72, 0.016), Color("f1f3f4"), 0.006)
				m.look(0.3, 0.8).box(Vector3(-1.235 + k * 0.49, 0.75, 0.163), Vector3(0.16, 0.014, 0.018), STEEL, 0.004)
				m.look(0.6)
			m.look(0.25).box(Vector3(-0.5, 0.875, -0.15), Vector3(2.0, 0.045, 0.66), Color("3b3f46"), 0.01)
			m.look(0.25, 0.9).box(Vector3(-0.95, 0.893, -0.14), Vector3(0.5, 0.012, 0.36), Color("8b949d"), 0.004)
			m.rod(Vector3(-0.95, 0.89, -0.38), Vector3(-0.95, 1.15, -0.38), 0.016, STEEL)
			m.rod(Vector3(-0.95, 1.14, -0.38), Vector3(-0.95, 1.12, -0.2), 0.014, STEEL)
			m.look(0.4, 0.4).box(Vector3(0.05, 1.09, -0.2), Vector3(0.32, 0.38, 0.38), Color("23272d"), 0.02)
			m.look(0.3, 0.0, 1.5).box(Vector3(0.05, 1.2, -0.006), Vector3(0.12, 0.05, 0.004), ORANGE, 0.0)
			for k in 4:
				_mug(m, Vector3(-0.38 + k * 0.1, 0.898, -0.32), [WHITE, ORANGE, TEAL, WHITE][k])
			m.look(0.35, 0.3).box(Vector3(0.98, 0.94, -0.13), Vector3(0.68, 1.86, 0.66), Color("c9ced3"), 0.03)
			m.look(0.4).box(Vector3(0.98, 1.22, 0.202), Vector3(0.64, 0.008, 0.01), DARK, 0.0)
			for y in [0.95, 1.45]:
				m.look(0.3, 0.9).box(Vector3(0.72, y, 0.225), Vector3(0.024, 0.28, 0.03), STEEL, 0.008)
			m.look(0.6)
			for k in 3:
				m.box(Vector3(-1.05 + k * 0.62, 1.75, -0.29), Vector3(0.6, 0.6, 0.34), Color("e8ebed"), 0.01)
		"coffee":
			m.look(0.6).box(Vector3(0, 0.43, -0.12), Vector3(0.72, 0.86, 0.6), Color("6b4a33"), 0.012)
			m.look(0.3).box(Vector3(0, 0.875, -0.12), Vector3(0.76, 0.035, 0.64), DARK, 0.008)
			m.look(0.35, 0.5).box(Vector3(-0.08, 1.13, -0.18), Vector3(0.42, 0.48, 0.42), Color("c23b2e"), 0.03)
			m.look(0.3, 0.7).box(Vector3(-0.08, 0.93, 0.06), Vector3(0.3, 0.02, 0.12), STEEL, 0.004)
			m.box(Vector3(-0.08, 1.11, 0.06), Vector3(0.1, 0.05, 0.07), DARK, 0.01)
			_mug(m, Vector3(-0.08, 0.94, 0.06), WHITE)
			for k in 3:
				_mug(m, Vector3(0.27, 0.893 + k * 0.05, -0.12), WHITE)
		"cooler":
			m.look(0.5).box(Vector3(0, 0.5, -0.18), Vector3(0.34, 1.0, 0.36), Color("e8ecef"), 0.025)
			m.look(0.4).box(Vector3(0, 0.76, 0.006), Vector3(0.24, 0.2, 0.012), Color("39434f"), 0.004)
			m.look(0.42, 0.0, 0.12).turn(Vector3(0, 1.0, -0.18), [Vector2(0.05, 0), Vector2(0.09, 0.04), Vector2(0.145, 0.1), Vector2(0.15, 0.34), Vector2(0.12, 0.4), Vector2(0, 0.42)], Color("79bfe8"), 16)
			m.look(0.6).cylinder(Vector3(0.22, 0.6, -0.12), 0.04, 0.3, WHITE, 10)
		"vending":
			m.look(0.4, 0.2).box(Vector3(0, 0.95, -0.1), Vector3(0.9, 1.88, 0.74), Color("20262e"), 0.02)
			m.look(0.3, 0.0, 0.5).box(Vector3(-0.12, 1.1, 0.272), Vector3(0.58, 1.3, 0.008), Color("3f5a6e"), 0.0)
			for i in 5:
				for j in 5:
					m.look(0.5, 0.0, 0.55).box(Vector3(-0.35 + j * 0.115, 0.6 + i * 0.25, 0.285), Vector3(0.075, 0.13, 0.03), [Color("e2503f"), Color("f0b13c"), Color("4fb06d"), Color("4a8fe0"), Color("d671b6")][(i * 2 + j) % 5], 0.008)
			m.look(0.4).box(Vector3(0.31, 1.25, 0.275), Vector3(0.17, 0.34, 0.012), Color("0e1114"), 0.003)
			m.look(0.3, 0.0, 1.6).box(Vector3(0.31, 1.36, 0.283), Vector3(0.11, 0.05, 0.004), Color("5bd18b"), 0.0)
			m.look(0.4).box(Vector3(-0.12, 0.27, 0.275), Vector3(0.5, 0.16, 0.012), Color("0e1114"), 0.003)
		"dining":
			m.look(0.4).cylinder(Vector3(0, 0.71, 0), 0.52, 0.04, Color("ecebe6"), 28)
			m.look(0.4, 0.6).cylinder(Vector3(0, 0.03, 0), 0.045, 0.69, STEEL, 10)
			m.cylinder(Vector3(0, 0, 0), 0.3, 0.03, STEEL, 20)
			_mug(m, Vector3(0.2, 0.75, 0.12), ORANGE)
			m.look(0.4).cylinder(Vector3(-0.17, 0.75, -0.05), 0.12, 0.018, WHITE, 16)
			for k in 4:
				var a := PI / 2.0 * k
				_chair(m, Vector3(sin(a) * -0.98, 0, cos(a) * -0.98), a, [ORANGE, TEAL, ORANGE, TEAL][k].darkened(0.15), false)
		"sofa", "armchair":
			var w: float = 1.86 if kind == "sofa" else 0.86
			var c := Color("3f6d74") if kind == "sofa" else Color("b5652f")
			m.look(0.95)
			m.box(Vector3(0, 0.22, -0.02), Vector3(w, 0.26, 0.82), c.darkened(0.12), 0.05)
			m.box(Vector3(0, 0.52, -0.34), Vector3(w, 0.62, 0.22), c, 0.08)
			for s in [-1.0, 1.0]:
				m.box(Vector3(s * (w / 2.0 - 0.09), 0.42, 0.0), Vector3(0.18, 0.42, 0.8), c, 0.07)
			var n := 2 if kind == "sofa" else 1
			for k in n:
				m.box(Vector3((k - (n - 1) / 2.0) * 0.75, 0.4, 0.06), Vector3(0.73 if n == 2 else 0.5, 0.15, 0.6), c.lightened(0.07), 0.05)
			if kind == "sofa":
				m.at = Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3(-0.55, 0.6, -0.16))
				m.box(Vector3.ZERO, Vector3(0.36, 0.34, 0.12), ORANGE, 0.05)
				m.at = Transform3D.IDENTITY
			for s in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
				m.look(0.5).cylinder(Vector3(s[0] * (w / 2.0 - 0.12), 0, s[1] * 0.28), 0.028, 0.1, Color("3a2a1e"), 8)
		"rack", "locker":
			var tall := 2.02 if kind == "rack" else 1.45
			m.look(0.42, 0.5).box(Vector3(0, tall / 2.0, -0.02), Vector3(0.78, tall, 0.92), Color("1a1f26"), 0.014)
			m.look(0.35, 0.7)
			for s in [-1.0, 1.0]:
				m.box(Vector3(s * 0.36, tall / 2.0, 0.445), Vector3(0.04, tall - 0.06, 0.025), Color("3a424d"), 0.006)
			m.on("led")
			var h := tall - 0.2
			m.quad([Vector3(-0.33, 0.1, 0.4495), Vector3(0.33, 0.1, 0.4495), Vector3(0.33, 0.1 + h, 0.4495), Vector3(-0.33, 0.1 + h, 0.4495)], [Vector3(0, 0, 1)], Color.WHITE, [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
			m.on("solid")
			m.look(0.5, 0.4)
			for k in 5: # cooling slots on top
				m.box(Vector3(0, tall + 0.004, -0.3 + k * 0.13), Vector3(0.52, 0.014, 0.05), Color("0c0f13"), 0.003)
			m.look(0.6).rod(Vector3(0.25, tall, -0.3), Vector3(0.25, 2.5, -0.3), 0.035, Color("e0812f") if kind == "rack" else Color("3f6fb5"), 8)
		"pod": # denser: lights on the whole front, cold water from above
			m.look(0.38, 0.55).box(Vector3(0, 1.1, -0.02), Vector3(0.92, 2.2, 0.94), Color("14181e"), 0.016)
			m.look(0.35, 0.7)
			for x in [-0.44, 0.0, 0.44]:
				m.box(Vector3(x, 1.08, 0.455), Vector3(0.03, 2.06, 0.022), Color("3a424d"), 0.005)
			m.on("led")
			for x in [-0.22, 0.22]:
				m.quad([Vector3(x - 0.195, 0.1, 0.4595), Vector3(x + 0.195, 0.1, 0.4595), Vector3(x + 0.195, 2.02, 0.4595), Vector3(x - 0.195, 2.02, 0.4595)], [Vector3(0, 0, 1)], Color.WHITE, [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
			m.on("solid")
			m.look(0.4, 0.0, 0.9).box(Vector3(0, 2.13, 0.456), Vector3(0.84, 0.03, 0.012), ORANGE, 0.0)
			m.look(0.4, 0.4)
			for x in [-0.2, 0.2]:
				m.rod(Vector3(x, 2.2, -0.25), Vector3(x, 2.55, -0.25), 0.045, Color("4f8fbf") if x < 0 else Color("b5533f"), 10)
			for k in 4:
				m.box(Vector3(0, 2.204, -0.05 + k * 0.12), Vector3(0.7, 0.012, 0.05), Color("0c0f13"), 0.003)
		"switch":
			m.look(0.42, 0.5).box(Vector3(0, 1.01, -0.02), Vector3(0.78, 2.02, 0.92), Color("20262e"), 0.014)
			for k in 7:
				var y := 0.24 + k * 0.255
				m.look(0.5, 0.3).box(Vector3(0, y, 0.446), Vector3(0.66, 0.17, 0.02), Color("0e1217"), 0.004)
				for q in 6:
					m.look(0.4, 0.0, 1.5).box(Vector3(-0.27 + q * 0.108, y + 0.045, 0.459), Vector3(0.03, 0.022, 0.004), [Color("62d684"), Color("4db7ff"), Color("ffb44a")][(k + q) % 3], 0.0)
					if (k * 5 + q) % 3 != 0: # cables hang from port to port
						var c: Color = [ORANGE, Color("3f7fcf"), Color("e3c23b"), Color("3aa07f")][(k + q) % 4]
						m.look(0.7).rod(Vector3(-0.27 + q * 0.108, y - 0.02, 0.46), Vector3(-0.25 + q * 0.1, y - 0.13, 0.5), 0.011, c, 5)
						m.rod(Vector3(-0.25 + q * 0.1, y - 0.13, 0.5), Vector3(0.34, y - 0.16, 0.49), 0.011, c, 5)
			m.look(0.6)
			for k in 3:
				m.rod(Vector3(-0.2 + k * 0.2, 2.02, -0.2), Vector3(-0.2 + k * 0.2, 2.5, -0.2), 0.04, [ORANGE, Color("3f7fcf"), Color("e3c23b")][k], 8)
		"array":
			for s in [-0.48, 0.48]:
				m.look(0.42, 0.5).box(Vector3(s, 1.01, -0.04), Vector3(0.9, 2.02, 0.88), Color("2a313a"), 0.014)
				for i in 7:
					for j in 6:
						m.look(0.45, 0.45).box(Vector3(s - 0.33 + j * 0.132, 0.24 + i * 0.255, 0.408), Vector3(0.115, 0.225, 0.02), Color("56616d"), 0.006)
						m.look(0.4, 0.0, 1.5).box(Vector3(s - 0.33 + j * 0.132, 0.325 + i * 0.255, 0.42), Vector3(0.05, 0.012, 0.004), Color("62d684") if (i * 7 + j * 3) % 11 else Color("ffb44a"), 0.0)
			m.look(0.35, 0.0, 0.7).box(Vector3(0, 1.97, 0.41), Vector3(1.7, 0.02, 0.01), Color("4db7ff"), 0.0)
		"trafo":
			var green := Color("6f8577")
			m.look(0.8).box(Vector3(0, 0.06, 0), Vector3(1.84, 0.12, 1.84), Color("8d9296"), 0.01)
			m.look(0.55, 0.25).box(Vector3(0, 0.82, -0.05), Vector3(1.15, 1.35, 1.0), green, 0.03)
			for s in [-1.0, 1.0]:
				for k in 7: # cooling fins
					m.box(Vector3(s * 0.71, 0.78, -0.47 + k * 0.14), Vector3(0.24, 1.1, 0.035), green.darkened(0.12), 0.006)
			for k in 3:
				var x := -0.36 + k * 0.36
				for q in 4:
					m.look(0.3).cylinder(Vector3(x, 1.5 + q * 0.09, -0.05), 0.085 - q * 0.008, 0.06, Color("8a4a34"), 14)
				m.look(0.3, 0.9).cylinder(Vector3(x, 1.86, -0.05), 0.03, 0.12, Color("c78b4a"), 10)
				m.look(0.6).rod(Vector3(x, 1.96, -0.05), Vector3(x, 2.5, -0.5), 0.028, Color("1c2025"), 8)
			m.look(0.7).box(Vector3(0, 1.0, 0.46), Vector3(0.34, 0.3, 0.012), Color("f2b632"), 0.004)
			m.box(Vector3(0.0, 1.0, 0.468), Vector3(0.05, 0.18, 0.004), Color("1c2025"), 0.0)
			m.look(0.5).box(Vector3(0.38, 0.55, 0.47), Vector3(0.22, 0.36, 0.05), Color("4b5a50"), 0.008)
			m.look(0.4, 0.0, 1.6).box(Vector3(0.38, 0.66, 0.5), Vector3(0.05, 0.05, 0.004), Color("62d684"), 0.0)
		"generator":
			var body := Color("d8a02c")
			m.look(0.7, 0.2).box(Vector3(0, 0.1, 0), Vector3(2.8, 0.2, 1.3), Color("2b3038"), 0.02)
			m.look(0.5, 0.15).box(Vector3(-0.2, 0.92, 0), Vector3(2.2, 1.42, 1.16), body, 0.05)
			m.look(0.8).box(Vector3(1.06, 0.88, 0), Vector3(0.34, 1.3, 1.1), Color("363d46"), 0.03)
			for k in 9:
				m.look(0.6, 0.4).box(Vector3(1.236, 0.36 + k * 0.13, 0), Vector3(0.012, 0.05, 0.94), Color("15191e"), 0.0)
			for x in [-0.85, -0.05]: # doors with slots
				m.look(0.5, 0.15).box(Vector3(x, 0.92, 0.584), Vector3(0.72, 1.2, 0.012), body.lightened(0.06), 0.006)
				for k in 5:
					m.look(0.8).box(Vector3(x, 0.55 + k * 0.08, 0.592), Vector3(0.5, 0.028, 0.004), Color("5b4415"), 0.0)
				m.look(0.3, 0.8).box(Vector3(x + 0.28, 1.0, 0.6), Vector3(0.03, 0.14, 0.02), STEEL, 0.004)
			m.look(0.5).box(Vector3(0.6, 1.2, 0.588), Vector3(0.36, 0.4, 0.02), Color("22272d"), 0.006)
			m.look(0.3, 0.0, 1.3).box(Vector3(0.6, 1.28, 0.6), Vector3(0.24, 0.13, 0.004), Color("7fd0ff"), 0.0)
			m.look(0.4, 0.0, 1.6).box(Vector3(0.52, 1.1, 0.6), Vector3(0.04, 0.04, 0.004), Color("62d684"), 0.0)
			m.look(0.45, 0.7).cylinder(Vector3(-0.75, 1.63, 0), 0.17, 0.3, Color("7d858d"), 16)
			m.rod(Vector3(-0.75, 1.9, 0), Vector3(-0.75, 2.6, 0), 0.085, Color("8f979e"), 12)
		"chiller":
			var steel := Color("a9b8c2")
			m.look(0.7, 0.2).box(Vector3(0, 0.12, 0), Vector3(2.75, 0.12, 1.4), Color("353c45"), 0.02)
			for q in [[0.5, 0.36, Color("4f8fbf")], [0.62, -0.34, steel]]: # two long vessels
				var keep := m.at
				m.at = Transform3D(Basis(Vector3.FORWARD, PI / 2.0), Vector3(-1.2, q[0] + 0.1, q[1]))
				m.look(0.4, 0.45).cylinder(Vector3.ZERO, 0.32, 2.3, q[2], 22)
				for k in [0.0, 1.12, 2.24]:
					m.look(0.4, 0.6).cylinder(Vector3(0, k, 0), 0.35, 0.07, q[2].darkened(0.3), 22)
				m.at = keep
			m.look(0.45, 0.35).box(Vector3(0.15, 1.25, -0.1), Vector3(0.95, 0.55, 0.6), Color("d5dce0"), 0.05)
			m.look(0.4, 0.5).cylinder(Vector3(-0.65, 1.0, -0.15), 0.24, 0.6, Color("6d7a86"), 18)
			m.look(0.5).box(Vector3(0.85, 1.12, 0.42), Vector3(0.46, 0.72, 0.16), Color("2b3440"), 0.015)
			m.look(0.3, 0.0, 1.4).box(Vector3(0.85, 1.28, 0.505), Vector3(0.34, 0.2, 0.004), Color("62c8ff"), 0.0)
			m.look(0.4, 0.4)
			for q in [[-1.05, 0.36, Color("4f8fbf")], [-0.8, 0.36, Color("4f8fbf")], [1.1, -0.34, Color("b5533f")]]:
				m.rod(Vector3(q[0], 0.85, q[1]), Vector3(q[0], 2.6, q[1]), 0.085, q[2], 12)
		"console":
			m.look(0.45).box(Vector3(0, 0.735, -0.42), Vector3(2.8, 0.045, 0.86), Color("39424e"), 0.014)
			m.look(0.5, 0.2).box(Vector3(0, 0.36, -0.78), Vector3(2.74, 0.72, 0.05), Color("262d36"), 0.01)
			for x in [-1.36, 1.36]:
				m.box(Vector3(x, 0.36, -0.42), Vector3(0.05, 0.72, 0.8), Color("262d36"), 0.01)
			m.look(0.4, 0.0, 0.8).box(Vector3(0, 0.7, 0.012), Vector3(2.7, 0.012, 0.006), ORANGE, 0.0)
			for k in 4:
				_monitor(m, Vector3(-1.02 + k * 0.68, 0.757, -0.58), 0.16 - k * 0.107, 0.62, 0.36)
			for x in [-0.6, 0.6]:
				m.look(0.6).box(Vector3(x, 0.766, -0.2), Vector3(0.43, 0.016, 0.14), Color("14181d"), 0.006)
				_chair(m, Vector3(x, 0, 0.34), PI, Color("2b3440"))
			_mug(m, Vector3(1.2, 0.757, -0.25), TEAL)
		"videowall":
			m.look(0.5, 0.3).box(Vector3(0, 1.6, -0.47), Vector3(3.8, 1.56, 0.05), Color("0f1318"), 0.01)
			for i in 4:
				for j in 2:
					_screen(m, Vector3(-1.41 + i * 0.94, 1.22 + j * 0.76, -0.442), 0.91, 0.73)
		"workbench":
			m.look(0.6).box(Vector3(0, 0.87, -0.52), Vector3(1.86, 0.06, 0.82), OAK, 0.012)
			m.look(0.45, 0.5)
			for x in [-0.86, 0.86]:
				m.box(Vector3(x, 0.42, -0.52), Vector3(0.06, 0.84, 0.72), Color("3a424c"), 0.01)
			m.look(0.8).box(Vector3(0, 1.4, -0.93), Vector3(1.86, 0.95, 0.03), Color("8c97a3"), 0.006)
			for k in 7: # tools on the wall
				m.look(0.4, 0.6).box(Vector3(-0.75 + k * 0.25, 1.45, -0.905), Vector3(0.035, 0.24 + (k % 3) * 0.08, 0.02), STEEL, 0.004)
				m.look(0.6).box(Vector3(-0.75 + k * 0.25, 1.3 - (k % 3) * 0.04, -0.9), Vector3(0.055, 0.12, 0.03), [ORANGE, RED, Color("3f7fcf")][k % 3], 0.006)
			m.look(0.45, 0.5).box(Vector3(-0.35, 0.96, -0.5), Vector3(0.62, 0.11, 0.62), Color("22272e"), 0.008) # an open server
			for k in 3:
				m.look(0.5, 0.2).box(Vector3(-0.53 + k * 0.18, 1.025, -0.5), Vector3(0.11, 0.05, 0.42), Color("3aa06a") if k != 1 else Color("c9a55a"), 0.004)
			m.look(0.6).box(Vector3(0.45, 0.94, -0.4), Vector3(0.3, 0.08, 0.2), ORANGE, 0.01)
			m.look(0.4, 0.6).rod(Vector3(0.75, 0.9, -0.75), Vector3(0.6, 1.45, -0.7), 0.014, STEEL)
			m.rod(Vector3(0.6, 1.45, -0.7), Vector3(0.2, 1.4, -0.5), 0.014, STEEL)
			m.look(0.4, 0.0, 1.0).cylinder(Vector3(0.2, 1.34, -0.5), 0.09, 0.05, Color("fff0cf"), 14)
		"spares":
			m.look(0.45, 0.5)
			for x in [-0.92, 0.92]:
				for z in [-0.42, 0.0]:
					m.box(Vector3(x, 0.95, z), Vector3(0.045, 1.9, 0.045), Color("e07a2c"), 0.004)
			for k in 4:
				m.look(0.5, 0.4).box(Vector3(0, 0.12 + k * 0.54, -0.21), Vector3(1.86, 0.035, 0.46), Color("9aa3ad"), 0.004)
				if k < 3:
					for q in 4:
						var kind_ := (k * 3 + q) % 4
						var h := 0.2 + 0.08 * ((k + q * 2) % 3)
						m.look(0.85).box(Vector3(-0.68 + q * 0.45, 0.14 + k * 0.54 + h / 2.0, -0.21), Vector3(0.36, h, 0.36), [Color("b98a5c"), Color("3c5a86"), Color("c69a6d"), Color("4a525c")][kind_], 0.01)
						m.look(0.8).box(Vector3(-0.68 + q * 0.45, 0.14 + k * 0.54 + h * 0.55, -0.027), Vector3(0.16, 0.07, 0.004), Color("f3efe4"), 0.0)
		"cooling":
			m.look(0.5, 0.2).box(Vector3(0, 0.98, -0.04), Vector3(0.88, 1.94, 0.86), Color("cdd6dc"), 0.02)
			for y in [0.55, 1.35]:
				m.look(0.45, 0.4).cylinder(Vector3.ZERO, 0.0001, 0.0001, DARK, 3)
				var keep := m.at
				m.at = Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, y, 0.385))
				m.cylinder(Vector3.ZERO, 0.33, 0.03, Color("2a3037"), 24)
				for k in 6:
					m.at = Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, y, 0.42)) * Transform3D(Basis(Vector3.UP, TAU * k / 6.0), Vector3.ZERO)
					m.box(Vector3(0.16, 0, 0), Vector3(0.24, 0.012, 0.09), Color("56616d"), 0.004)
				m.at = keep
			m.look(0.3, 0.0, 1.6).box(Vector3(0.32, 1.82, 0.394), Vector3(0.1, 0.04, 0.004), Color("4cc7ff"), 0.0)
			m.look(0.4, 0.3)
			for x in [-0.22, 0.22]:
				m.rod(Vector3(x, 1.94, -0.2), Vector3(x, 2.5, -0.2), 0.055, Color("4f8fbf") if x < 0 else Color("b5533f"), 10)
		"power":
			m.look(0.45, 0.3).box(Vector3(0, 0.82, -0.04), Vector3(0.86, 1.62, 0.84), Color("3a424c"), 0.018)
			for k in 4:
				m.look(0.5, 0.2).box(Vector3(0, 0.24 + k * 0.3, 0.386), Vector3(0.74, 0.25, 0.016), Color("505b68"), 0.008)
				m.look(0.3, 0.0, 1.8).box(Vector3(0.3, 0.24 + k * 0.3, 0.398), Vector3(0.05, 0.05, 0.004), Color("62d684"), 0.0)
			m.look(0.6).box(Vector3(-0.15, 1.45, 0.386), Vector3(0.3, 0.2, 0.01), Color("f2b632"), 0.002)
			m.rod(Vector3(0, 1.62, -0.2), Vector3(0, 2.5, -0.2), 0.05, Color("f2b632"), 8)
		"stairs":
			for k in 15:
				var z := 2.0 - (k + 0.5) * 4.0 / 15.0
				var y := (k + 1) * 0.2
				m.look(0.85).box(Vector3(0, y / 2.0 - 0.02, z), Vector3(1.78, y - 0.04, 4.0 / 15.0 + 0.002), Color("c3c8ce"), 0.0)
				m.look(0.55).box(Vector3(0, y - 0.02, z + 0.012), Vector3(1.8, 0.04, 4.0 / 15.0 + 0.02), OAK, 0.008)
			for s in [-1.0, 1.0]:
				m.look(0.4, 0.6)
				for k in 5:
					var z := 1.87 - k * 0.93
					var y := (2.0 - z) * 0.75
					m.rod(Vector3(s * 0.9, y, z), Vector3(s * 0.9, y + 0.95, z), 0.02, DARK, 8)
				m.rod(Vector3(s * 0.9, 1.05, 1.87), Vector3(s * 0.9, 3.84, -1.85), 0.028, DARK, 8)
				m.look(0.85).box(Vector3(s * 0.93, 0.1, 1.95), Vector3(0.1, 0.2, 0.1), Color("9da4ac"), 0.01)
		"lift":
			var wall := Color("565f69")
			m.look(0.75).box(Vector3(0, 1.33, -0.93), Vector3(1.96, 2.66, 0.1), wall, 0.01)
			for s in [-1.0, 1.0]:
				m.box(Vector3(s * 0.93, 1.33, 0), Vector3(0.1, 2.66, 1.96), wall, 0.01)
				m.box(Vector3(s * 0.79, 1.33, 0.93), Vector3(0.38, 2.66, 0.1), wall, 0.01)
			m.box(Vector3(0, 2.38, 0.93), Vector3(1.3, 0.56, 0.1), wall, 0.01)
			m.look(0.9).box(Vector3(0, 2.68, 0), Vector3(1.98, 0.05, 1.98), Color("14171c"), 0.0)
			m.look(0.5).box(Vector3(0, 0.03, 0), Vector3(1.8, 0.04, 1.8), Color("8c9198"), 0.0)
			m.look(0.25, 0.7).box(Vector3(0, 1.0, -0.86), Vector3(1.7, 0.05, 0.05), Color("c8ccd0"), 0.01)
			m.look(0.4, 0.5)
			for s in [-1.0, 1.0]:
				m.box(Vector3(s * 0.63, 1.06, 0.965), Vector3(0.07, 2.12, 0.07), Color("c8ccd0"), 0.008)
			m.box(Vector3(0, 2.14, 0.965), Vector3(1.33, 0.07, 0.07), Color("c8ccd0"), 0.008)
			m.look(0.4, 0.0, 1.6).box(Vector3(0, 2.36, 0.985), Vector3(0.3, 0.12, 0.02), Color("ff8a2a"), 0.004)
			m.look(0.4, 0.3).box(Vector3(0.8, 1.15, 0.985), Vector3(0.1, 0.2, 0.02), Color("22272d"), 0.004)
			m.look(0.4, 0.0, 1.4).box(Vector3(0.8, 1.18, 0.998), Vector3(0.035, 0.035, 0.01), Color("7fd0ff"), 0.002)
		"plant":
			m.look(0.85).turn(Vector3.ZERO, [Vector2(0, 0), Vector2(0.17, 0), Vector2(0.22, 0.32), Vector2(0.24, 0.36), Vector2(0.2, 0.36), Vector2(0.19, 0.32), Vector2(0, 0.32)], [POT, Color("4a5058"), Color("b76f45")][look], 18)
			_leaves(m, 31 + look * 7, Vector3(0, 0.32, 0), [0.42, 0.3, 0.46][look], [1.15, 1.55, 0.85][look], [20, 22, 24][look], [2.0, 1.7, 1.8][look])
		"bush":
			m.look(0.8).box(Vector3(0, 0.22, -0.1), Vector3(1.8, 0.44, 0.42), POT, 0.02)
			for k in 5:
				_leaves(m, 60 + k, Vector3(-0.72 + k * 0.36, 0.4, -0.1), 0.24, 0.5, 11, 1.2)
		"lamp":
			m.look(0.4, 0.7).cylinder(Vector3.ZERO, 0.16, 0.025, DARK, 18)
			m.rod(Vector3(0, 0.02, 0), Vector3(0, 1.5, 0), 0.014, DARK)
			m.look(0.7, 0.0, 1.1).turn(Vector3(0, 1.4, 0), [Vector2(0.22, 0.0), Vector2(0.14, 0.3)], Color("ffd9a0"), 20)
			m.turn(Vector3(0, 1.4, 0), [Vector2(0.139, 0.3), Vector2(0.219, 0.0)], Color("fff0d0"), 20)
		"art":
			m.look(0.45).box(Vector3(0, 1.55, -0.465), Vector3(1.4, 0.95, 0.04), Color("2b2522"), 0.01)
			m.look(0.9).box(Vector3(0, 1.55, -0.444), Vector3(1.28, 0.83, 0.006), [Color("e8dcc4"), Color("16324a"), Color("d9573c")][look], 0.0)
			var r := RandomNumberGenerator.new()
			r.seed = 90 + look
			for k in 7:
				var s := Vector3(0.1 + r.randf() * 0.4, 0.08 + r.randf() * 0.34, 0.004)
				m.box(Vector3(r.randf_range(-0.4, 0.4), 1.55 + r.randf_range(-0.22, 0.22), -0.4405 + k * 0.0006), s, [Color("e67a2e"), Color("2e8c86"), Color("f2d27a"), Color("f7f3ea"), Color("3c5a86")][r.randi() % 5], 0.0)
		"rug":
			m.look(0.98).box(Vector3(0, 0.008, 0), Vector3(2.8, 0.014, 1.8), Color("9a4b36"), 0.004)
			m.box(Vector3(0, 0.0125, 0), Vector3(2.55, 0.014, 1.55), Color("d9b98c"), 0.003)
			m.box(Vector3(0, 0.017, 0), Vector3(2.35, 0.014, 1.35), Color("7a3a2c"), 0.003)
			for k in 5:
				m.box(Vector3(-0.92 + k * 0.46, 0.0195, 0), Vector3(0.2, 0.014, 0.75), Color("d9b98c"), 0.003)
		"reception":
			m.look(0.4).box(Vector3(0, 0.52, -0.62), Vector3(2.7, 1.04, 0.3), Color("eceff1"), 0.03)
			for k in 11:
				m.look(0.5).box(Vector3(-1.25 + k * 0.25, 0.5, -0.785), Vector3(0.07, 0.94, 0.03), OAK, 0.01)
			m.look(0.3).box(Vector3(0, 1.055, -0.62), Vector3(2.8, 0.04, 0.42), OAK, 0.014)
			m.look(0.5).box(Vector3(0, 0.735, -0.27), Vector3(2.6, 0.035, 0.6), Color("eceff1"), 0.01)
			for s in [-1.0, 1.0]:
				m.box(Vector3(s * 1.28, 0.37, -0.3), Vector3(0.05, 0.72, 0.62), Color("dfe3e6"), 0.01)
			_monitor(m, Vector3(0.35, 0.755, -0.35), -0.1, 0.52, 0.31)
			m.look(0.3, 0.0, 0.7).box(Vector3(0, 0.62, -0.81), Vector3(0.9, 0.16, 0.012), ORANGE, 0.004)
			_chair(m, Vector3(0, 0, 0.36), PI, Color("3d4653"))
		_:
			Works.model(m, kind)

# ---------- people ----------

const HAIR := 6

## extra: 1 a beard, 2 glasses, 3 both.
static func person(hair: int, wide: bool, extra := 0) -> ArrayMesh:
	var key := "person %d %s %d" % [hair, wide, extra]
	if _meshes.has(key):
		return _meshes[key]
	var m := Mold.new()
	var s := 1.0 if wide else 0.9
	var part := func(limb: float, cloth: float):
		m.bone = limb
		m.look(cloth)
	# trunk: hips and shirt
	part.call(0.0, 3.0)
	m.at = Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.68)), Vector3.ZERO)
	m.turn(Vector3(0, 0.88, 0), [Vector2(0.0, 0.0), Vector2(0.13, 0.0), Vector2(0.17, 0.05), Vector2(0.165 * s, 0.14)], Color.WHITE, 14)
	part.call(0.0, 2.0)
	m.turn(Vector3(0, 0.99, 0), [Vector2(0.172, 0.0), Vector2(0.165 * s, 0.08), Vector2(0.185 * s, 0.24), Vector2(0.205 * s, 0.38), Vector2(0.185 * s, 0.455), Vector2(0.075, 0.505), Vector2(0.0, 0.51)], Color.WHITE, 16)
	m.at = Transform3D.IDENTITY
	# neck and head
	part.call(1.0, 0.0)
	m.cylinder(Vector3(0, 1.47, 0.0), 0.05, 0.09, Color.WHITE, 10)
	m.ball(Vector3(0, 1.645, 0.012), Vector3(0.092, 0.118, 0.105), Color.WHITE, 16)
	m.ball(Vector3(0, 1.625, 0.118), Vector3(0.014, 0.02, 0.018), Color.WHITE, 6)
	for x in [-1.0, 1.0]:
		m.ball(Vector3(x * 0.093, 1.64, 0.005), Vector3(0.014, 0.026, 0.02), Color.WHITE, 6)
	part.call(1.0, 4.0)
	for x in [-1.0, 1.0]:
		m.ball(Vector3(x * 0.034, 1.652, 0.108), Vector3(0.01, 0.013, 0.008), Color("1b1e22"), 6)
	part.call(1.0, 1.0)
	match hair:
		0: # short
			m.ball(Vector3(0, 1.69, -0.012), Vector3(0.1, 0.092, 0.108), Color.WHITE, 14)
		1: # long
			m.ball(Vector3(0, 1.69, -0.012), Vector3(0.103, 0.09, 0.11), Color.WHITE, 14)
			m.box(Vector3(0, 1.57, -0.075), Vector3(0.19, 0.27, 0.075), Color.WHITE, 0.036)
		2: # bun
			m.ball(Vector3(0, 1.688, -0.01), Vector3(0.101, 0.088, 0.108), Color.WHITE, 14)
			m.ball(Vector3(0, 1.76, -0.09), Vector3.ONE * 0.052, Color.WHITE, 10)
		3: # curly
			for k in 9:
				var a := TAU * k / 9.0
				m.ball(Vector3(cos(a) * 0.07, 1.71 + 0.02 * (k % 2), sin(a) * 0.072 - 0.02), Vector3.ONE * 0.05, Color.WHITE, 8)
			m.ball(Vector3(0, 1.755, -0.01), Vector3.ONE * 0.062, Color.WHITE, 8)
		4: # cropped, with a beard
			m.ball(Vector3(0, 1.678, -0.012), Vector3(0.096, 0.092, 0.104), Color.WHITE, 14)
			m.ball(Vector3(0, 1.578, 0.05), Vector3(0.07, 0.055, 0.066), Color.WHITE, 10)
		5: # side parting
			m.ball(Vector3(0.012, 1.692, -0.012), Vector3(0.104, 0.09, 0.11), Color.WHITE, 14)
			m.box(Vector3(0.03, 1.748, 0.05), Vector3(0.14, 0.045, 0.1), Color.WHITE, 0.022)
	if extra & 1 and hair != 4:
		m.ball(Vector3(0, 1.578, 0.05), Vector3(0.07, 0.055, 0.066), Color.WHITE, 10)
	if extra & 2:
		part.call(1.0, 4.0)
		for x in [-1.0, 1.0]:
			m.box(Vector3(x * 0.036, 1.652, 0.118), Vector3(0.05, 0.036, 0.008), Color("15181c"), 0.008)
			m.rod(Vector3(x * 0.06, 1.655, 0.112), Vector3(x * 0.094, 1.655, 0.02), 0.004, Color("15181c"), 5)
	# limbs
	for d in [[-1.0, 2.0, 6.0], [1.0, 4.0, 8.0]]:
		var x: float = d[0]
		part.call(d[1], 2.0)
		m.ball(Vector3(x * 0.196 * s, 1.418, 0), Vector3(0.052, 0.046, 0.05), Color.WHITE, 10)
		m.rod(Vector3(x * 0.235, 1.13, 0), Vector3(x * 0.206, 1.42, 0), 0.04, Color.WHITE, 10, 0.047)
		part.call(d[1] + 1.0, 2.0)
		m.ball(Vector3(x * 0.235, 1.14, 0), Vector3.ONE * 0.044, Color.WHITE, 8)
		m.rod(Vector3(x * 0.24, 0.94, 0.005), Vector3(x * 0.235, 1.14, 0), 0.035, Color.WHITE, 10, 0.043)
		part.call(d[1] + 1.0, 0.0)
		m.rod(Vector3(x * 0.24, 0.89, 0.006), Vector3(x * 0.24, 0.95, 0.005), 0.03, Color.WHITE, 8, 0.028)
		m.box(Vector3(x * 0.24, 0.845, 0.012), Vector3(0.035, 0.1, 0.07), Color.WHITE, 0.016)
		part.call(d[2], 3.0)
		m.rod(Vector3(x * 0.095, 0.5, 0.01), Vector3(x * 0.09, 0.95, 0), 0.058, Color.WHITE, 12, 0.082)
		part.call(d[2] + 1.0, 3.0)
		m.ball(Vector3(x * 0.095, 0.5, 0.01), Vector3.ONE * 0.058, Color.WHITE, 10)
		m.rod(Vector3(x * 0.1, 0.075, 0), Vector3(x * 0.095, 0.5, 0.01), 0.046, Color.WHITE, 12, 0.057)
		part.call(d[2] + 1.0, 4.0)
		m.box(Vector3(x * 0.1, 0.042, 0.045), Vector3(0.088, 0.084, 0.25), Color("22252b"), 0.03)
	_meshes[key] = m.mesh({"solid": Mats.person()})
	return _meshes[key]

## A robot at work. look: 0 on wheels, 1 on tracks, 2 on two legs.
static func robot(kind: String, look: int) -> ArrayMesh:
	var key := "robot %s %d" % [kind, look]
	if _meshes.has(key):
		return _meshes[key]
	var m := Mold.new()
	var small := kind == "helper"
	var top := 0.62 if small else 1.12
	m.look(0.35, 0.3)
	match look:
		0:
			m.cylinder(Vector3(0, 0.03, 0), 0.2, 0.12, DARK, 16)
			for x in [-0.17, 0.17]:
				m.rod(Vector3(x - 0.03, 0.07, 0), Vector3(x + 0.03, 0.07, 0), 0.07, Color("15181c"), 12)
		1:
			for x in [-0.19, 0.19]:
				m.box(Vector3(x, 0.08, 0), Vector3(0.1, 0.15, 0.46), Color("15181c"), 0.05)
			m.box(Vector3(0, 0.14, 0), Vector3(0.3, 0.08, 0.34), STEEL, 0.02)
		2:
			for x in [-0.09, 0.09]:
				m.box(Vector3(x, 0.03, 0.03), Vector3(0.1, 0.05, 0.2), Color("15181c"), 0.02)
				m.rod(Vector3(x, 0.05, 0), Vector3(x, 0.3, 0.02), 0.035, STEEL, 10)
				m.rod(Vector3(x, 0.28, 0.02), Vector3(x, 0.5 if not small else 0.36, 0), 0.05, WHITE, 10)
	var low := 0.15 if look != 2 else (0.34 if small else 0.48)
	m.look(0.28, 0.05)
	m.turn(Vector3(0, low, 0), [Vector2(0.0, 0.0), Vector2(0.15, 0.0), Vector2(0.19, 0.05), Vector2(0.18, (top - low) * 0.7), Vector2(0.12, top - low - 0.03), Vector2(0.0, top - low)], WHITE, 18)
	m.look(0.4, 0.0, 1.2)
	m.box(Vector3(0, low + (top - low) * 0.55, 0.178), Vector3(0.14, 0.05, 0.02), ORANGE, 0.006)
	# head with a dark face and two lights
	m.look(0.28, 0.05)
	var h := top + 0.12
	m.cylinder(Vector3(0, top - 0.02, 0), 0.04, 0.05, DARK, 10)
	m.box(Vector3(0, h, 0), Vector3(0.25, 0.19, 0.2), WHITE, 0.07)
	m.look(0.12, 0.2)
	m.box(Vector3(0, h, 0.088), Vector3(0.2, 0.11, 0.04), Color("0c1118"), 0.03)
	m.look(0.4, 0.0, 3.0)
	for x in [-0.045, 0.045]:
		m.ball(Vector3(x, h, 0.108), Vector3(0.016, 0.022, 0.008), Color("7fe3ff"), 8)
	m.look(0.4, 0.2)
	m.rod(Vector3(0.07, h + 0.08, -0.03), Vector3(0.07, h + 0.19, -0.03), 0.006, DARK, 6)
	match kind:
		"mender": # two arms, one with a tool
			for x in [-1.0, 1.0]:
				m.look(0.35, 0.4)
				m.ball(Vector3(x * 0.2, top - 0.16, 0), Vector3.ONE * 0.05, DARK, 10)
				m.rod(Vector3(x * 0.2, top - 0.16, 0), Vector3(x * 0.27, top - 0.36, 0.1), 0.03, STEEL, 8)
				m.rod(Vector3(x * 0.27, top - 0.36, 0.1), Vector3(x * 0.2, top - 0.3, 0.33), 0.026, WHITE, 8)
			m.look(0.4, 0.0, 1.5)
			m.rod(Vector3(0.2, top - 0.3, 0.33), Vector3(0.2, top - 0.29, 0.42), 0.012, ORANGE, 8)
		"helper": # a tray with a cup
			m.look(0.35, 0.4)
			for x in [-1.0, 1.0]:
				m.rod(Vector3(x * 0.17, top - 0.12, 0.02), Vector3(x * 0.13, top - 0.14, 0.26), 0.02, STEEL, 8)
			m.look(0.5)
			m.box(Vector3(0, top - 0.12, 0.3), Vector3(0.32, 0.015, 0.18), WOOD, 0.006)
			_mug(m, Vector3(0.05, top - 0.11, 0.3), WHITE)
			_mug(m, Vector3(-0.07, top - 0.11, 0.31), TEAL)
	_meshes[key] = m.mesh(Mats.all())
	return _meshes[key]

const FURS := [["d98b45", "f1d9b8"], ["2b2b2e", "2b2b2e"], ["8d8f94", "e4e4e4"], ["f0ece4", "f0ece4"], ["6b5240", "c9a985"]]

## The office cat, in one of five coats.
static func cat(look: int) -> ArrayMesh:
	var key := "cat %d" % look
	if _meshes.has(key):
		return _meshes[key]
	var m := Mold.new()
	var fur := Color(FURS[look % 5][0])
	var light := Color(FURS[look % 5][1])
	m.look(0.95)
	m.ball(Vector3(0, 0.2, -0.02), Vector3(0.075, 0.08, 0.17), fur, 14)
	m.ball(Vector3(0, 0.18, 0.09), Vector3(0.06, 0.066, 0.07), light, 12)
	m.ball(Vector3(0, 0.29, 0.17), Vector3(0.062, 0.056, 0.058), fur, 14)
	m.ball(Vector3(0, 0.272, 0.215), Vector3(0.03, 0.022, 0.022), light, 10)
	m.ball(Vector3(0, 0.28, 0.238), Vector3(0.007, 0.006, 0.005), Color("d98a86"), 6)
	for x in [-1.0, 1.0]:
		m.rod(Vector3(x * 0.035, 0.325, 0.16), Vector3(x * 0.043, 0.375, 0.155), 0.022, fur, 6, 0.002)
		for z in [-0.12, 0.09]:
			m.rod(Vector3(x * 0.043, 0.015, z + 0.012), Vector3(x * 0.045, 0.17, z), 0.018, fur, 8, 0.028)
			m.ball(Vector3(x * 0.043, 0.016, z + 0.02), Vector3(0.02, 0.016, 0.028), light, 8)
	m.look(0.3, 0.0, 0.8)
	for x in [-1.0, 1.0]:
		m.ball(Vector3(x * 0.026, 0.298, 0.218), Vector3(0.010, 0.012, 0.006), Color("a9d05a"), 8)
	m.look(0.95)
	var a := Vector3(0, 0.23, -0.17)
	for q in [Vector3(0, 0.3, -0.25), Vector3(0.02, 0.4, -0.27), Vector3(0.05, 0.48, -0.24)]:
		m.rod(a, q, 0.02, fur, 8, 0.018)
		a = q
	m.ball(a, Vector3.ONE * 0.02, light, 8)
	_meshes[key] = m.mesh(Mats.all())
	return _meshes[key]
