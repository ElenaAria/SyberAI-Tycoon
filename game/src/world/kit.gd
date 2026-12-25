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
		if kind == "plant": # its leaves bend before they reach a wall
			var v: PackedVector3Array = m.parts.leaf.v
			for i in v.size():
				for a in [0, 2]:
					if absf(v[i][a]) > 0.34:
						v[i][a] = signf(v[i][a]) * (0.34 + (absf(v[i][a]) - 0.34) * 0.35)
			m.parts.leaf.v = v
		_meshes[key] = m.light_mesh(Mats.all())
	return _meshes[key]

## How many different versions of a piece there are.
static func looks(kind: String) -> int:
	return {"desk": 4, "plant": 3, "art": 3, "shelf": 2}.get(kind, 1)

# ---------- small things ----------

static func _chair(m: Mold, at: Vector3, yaw: float, color: Color, office := true) -> void:
	var keep := m.at
	m.at = keep * Transform3D(Basis(Vector3.UP, yaw), at) # faces +z
	var here := m.at
	if office:
		for i in 5:
			var a := TAU * i / 5.0 + 0.3
			var o := Vector3(cos(a), 0, sin(a))
			m.look(0.4, 0.2).rod(Vector3(0, 0.115, 0), o * 0.28 + Vector3(0, 0.075, 0), 0.028, DARK, 7, 0.015)
			m.look(0.6)
			m.ball(o * 0.28 + Vector3(0, 0.034, 0), Vector3(0.034, 0.034, 0.034), Color("15181c"), 8)
		m.look(0.4, 0.2).cylinder(Vector3(0, 0.08, 0), 0.042, 0.10, DARK, 12)
		m.look(0.25, 0.9).cylinder(Vector3(0, 0.16, 0), 0.024, 0.20, Color("c3c9cf"), 12)
		m.look(0.5).box(Vector3(0, 0.395, -0.01), Vector3(0.20, 0.05, 0.24), DARK, 0.02)
		m.look(0.94)
		m.loft([[Vector3(0, 0.412, 0.01), 0.0, 0.0], [Vector3(0, 0.414, 0.01), 0.205, 0.20, 0.0, 4.5], [Vector3(0, 0.432, 0.012), 0.238, 0.232, 0.0, 4.5], [Vector3(0, 0.468, 0.014), 0.243, 0.237, 0.0, 4.5], [Vector3(0, 0.494, 0.012), 0.225, 0.219, 0.0, 4.0], [Vector3(0, 0.502, 0.010), 0.150, 0.150, 0.0, 3.0], [Vector3(0, 0.500, 0.010), 0.0, 0.0]], color, 24)
		m.loft([[Vector3(0, 0.560, -0.196), 0.0, 0.0], [Vector3(0, 0.566, -0.197), 0.165, 0.016, 0.0, 3.0], [Vector3(0, 0.600, -0.202), 0.205, 0.028, 0.0, 3.4], [Vector3(0, 0.700, -0.206), 0.222, 0.033, 0.0, 3.6], [Vector3(0, 0.840, -0.222), 0.222, 0.030, 0.0, 3.6], [Vector3(0, 0.980, -0.252), 0.206, 0.026, 0.0, 3.4], [Vector3(0, 1.050, -0.274), 0.178, 0.020, 0.0, 3.0], [Vector3(0, 1.064, -0.279), 0.0, 0.0]], color, 24)
		m.look(0.45, 0.2)
		m.rod(Vector3(0, 0.395, -0.10), Vector3(0, 0.52, -0.265), 0.026, DARK, 8)
		m.rod(Vector3(0, 0.52, -0.265), Vector3(0, 0.82, -0.262), 0.024, DARK, 8, 0.016)
		for s in [-1.0, 1.0]:
			m.look(0.45, 0.2).rod(Vector3(s * 0.12, 0.40, -0.02), Vector3(s * 0.285, 0.44, -0.03), 0.016, DARK, 6)
			m.rod(Vector3(s * 0.285, 0.43, -0.03), Vector3(s * 0.292, 0.635, -0.02), 0.016, DARK, 6)
			m.look(0.7).box(Vector3(s * 0.292, 0.650, 0.01), Vector3(0.072, 0.030, 0.25), Color("23272d"), 0.014)
	else: # a shell on wooden legs
		m.look(0.6)
		for s in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
			m.rod(Vector3(s[0] * 0.225, 0, s[1] * 0.215), Vector3(s[0] * 0.13, 0.425, s[1] * 0.13), 0.013, OAK.darkened(0.12), 8, 0.021)
		m.look(0.4, 0.3).box(Vector3(0, 0.418, 0.0), Vector3(0.28, 0.014, 0.28), DARK, 0.004)
		m.look(0.62)
		m.loft([[Vector3(0, 0.424, 0.01), 0.0, 0.0], [Vector3(0, 0.426, 0.01), 0.175, 0.17, 0.0, 3.2], [Vector3(0, 0.442, 0.014), 0.222, 0.212, 0.0, 3.2], [Vector3(0, 0.462, 0.016), 0.232, 0.222, 0.0, 3.2], [Vector3(0, 0.468, 0.016), 0.215, 0.205, 0.0, 3.0], [Vector3(0, 0.456, 0.014), 0.0, 0.0]], color, 22)
		m.loft([[Vector3(0, 0.452, -0.180), 0.0, 0.0], [Vector3(0, 0.454, -0.182), 0.185, 0.020, 0.0, 2.8], [Vector3(0, 0.560, -0.214), 0.216, 0.020, 0.0, 2.8], [Vector3(0, 0.690, -0.238), 0.218, 0.018, 0.0, 2.8], [Vector3(0, 0.790, -0.258), 0.185, 0.015, 0.0, 2.6], [Vector3(0, 0.832, -0.268), 0.110, 0.012, 0.0, 2.2], [Vector3(0, 0.838, -0.270), 0.0, 0.0]], color, 22)
	m.at = here
	m.at = keep

static func _monitor(m: Mold, at: Vector3, yaw := 0.0, w := 0.62, h := 0.36) -> void:
	var keep := m.at
	m.at = keep * Transform3D(Basis(Vector3.UP, yaw), at)
	m.look(0.3, 0.7)
	m.box(Vector3(0, 0.006, -0.02), Vector3(0.24, 0.010, 0.17), Color("9aa2aa"), 0.004)
	m.box(Vector3(0, 0.12, -0.055), Vector3(0.040, 0.24, 0.014), Color("9aa2aa"), 0.005)
	m.look(0.45, 0.1)
	m.box(Vector3(0, 0.22 + h / 2.0, -0.010), Vector3(w, h, 0.020), Color("14171b"), 0.006)
	m.box(Vector3(0, 0.22 + h / 2.0, -0.028), Vector3(w * 0.62, h * 0.62, 0.026), Color("20242a"), 0.012)
	_screen(m, Vector3(0, 0.223 + h / 2.0, 0.0008), w - 0.012, h - 0.018)
	m.at = keep

## Keys in four rows, and a mouse beside them.
static func _keys(m: Mold, at: Vector3, c: Color, mouse := true) -> void:
	m.look(0.5).box(at + Vector3(0, 0.007, 0), Vector3(0.43, 0.012, 0.145), c, 0.005)
	for k in 4:
		m.look(0.7).box(at + Vector3(0, 0.015, -0.048 + k * 0.032), Vector3(0.405, 0.007, 0.025), c.lightened(0.10), 0.003)
	if mouse:
		m.look(0.45).ball(at + Vector3(0.31, 0.008, 0.0), Vector3(0.031, 0.020, 0.052), c, 12)

static func _screen(m: Mold, at: Vector3, w: float, h: float, always := false) -> void:
	m.on("screen")
	var c := Color(1, 1, 1, 1.0 if not always else 2.0)
	m.quad([at + Vector3(-w / 2, -h / 2, 0), at + Vector3(w / 2, -h / 2, 0), at + Vector3(w / 2, h / 2, 0), at + Vector3(-w / 2, h / 2, 0)], [Vector3(0, 0, 1)], c, [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)])
	m.on("solid")

static func _mug(m: Mold, at: Vector3, c: Color) -> void:
	m.look(0.3).turn(at, [Vector2(0.0, 0.0), Vector2(0.032, 0.0), Vector2(0.038, 0.012), Vector2(0.039, 0.092), Vector2(0.034, 0.092), Vector2(0.033, 0.074)], c, 12)
	m.look(0.2).cylinder(at + Vector3(0, 0.070, 0), 0.034, 0.004, Color("3a2314"), 12)
	for q in 4: # the handle
		var a := PI * (q / 4.0 - 0.5)
		var b := PI * ((q + 1) / 4.0 - 0.5)
		m.look(0.3).rod(at + Vector3(0.036 + cos(a) * 0.026, 0.048 + sin(a) * 0.027, 0), at + Vector3(0.036 + cos(b) * 0.026, 0.048 + sin(b) * 0.027, 0), 0.0055, c, 5)

static func _leaves(m: Mold, seed_: int, at: Vector3, spread: float, height: float, n: int, long: float) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	for i in n:
		var a := TAU * i / n * 2.4 + r.randf() * 0.5
		var up: float = 0.35 + 0.65 * float(i) / n
		var dir := Vector3(cos(a) * spread, height * up, sin(a) * spread)
		var far := dir.length() * r.randf_range(0.95, 1.25)
		var c := LEAF.lerp(LEAF_2, r.randf()).darkened(r.randf() * 0.2)
		m.leaf(at, dir, far, (0.11 + 0.08 * r.randf()) * long * 0.8, r.randf_range(0.7, 1.5), c.darkened(0.3), c.lightened(0.08))

# ---------- furniture ----------

static func _model(m: Mold, kind: String, look: int) -> void:
	match kind:
		"desk":
			var top: Color = [OAK, Color("eceae5"), OAK, Color("b9946a")][look]
			m.look(0.5).box(Vector3(0, 0.735, -0.5), Vector3(1.84, 0.034, 0.82), top, 0.010)
			m.look(0.4, 0.5)
			for s in [-1.0, 1.0]: # a frame of steel
				m.box(Vector3(s * 0.86, 0.36, -0.82), Vector3(0.05, 0.70, 0.05), DARK, 0.01)
				m.box(Vector3(s * 0.86, 0.36, -0.18), Vector3(0.05, 0.70, 0.05), DARK, 0.01)
				m.box(Vector3(s * 0.86, 0.695, -0.5), Vector3(0.05, 0.04, 0.68), DARK, 0.008)
				m.box(Vector3(s * 0.86, 0.02, -0.5), Vector3(0.06, 0.03, 0.72), DARK, 0.01)
			m.box(Vector3(0, 0.695, -0.80), Vector3(1.70, 0.04, 0.04), DARK, 0.006)
			m.look(0.95).box(Vector3(0, 0.72, -0.94), Vector3(1.96, 1.12, 0.045), FABRIC, 0.02)
			for x in [-0.33, 0.33]:
				m.box(Vector3(x, 0.72, -0.9165), Vector3(0.008, 1.10, 0.004), FABRIC.darkened(0.35), 0.0)
			m.look(0.35, 0.7).box(Vector3(0, 1.29, -0.94), Vector3(1.97, 0.018, 0.052), STEEL, 0.006)
			for s in [-1.0, 1.0]:
				m.box(Vector3(s * 0.975, 0.66, -0.94), Vector3(0.022, 1.26, 0.052), STEEL, 0.006)
			_monitor(m, Vector3(0.02 if look != 2 else -0.32, 0.752, -0.68), 0.0 if look != 2 else 0.14)
			if look == 2:
				_monitor(m, Vector3(0.36, 0.752, -0.68), -0.18)
			m.look(0.9).box(Vector3(0.05, 0.7535, -0.33), Vector3(0.80, 0.004, 0.30), Color("2b313a") if look != 1 else Color("59636f"), 0.002) # a mat
			_keys(m, Vector3(-0.03, 0.756, -0.33), Color("24282e") if look != 1 else Color("d6d9dd"))
			m.look(0.45, 0.1).box(Vector3(0.66, 0.235, -0.52), Vector3(0.2, 0.44, 0.46), Color("20242a"), 0.014)
			m.look(0.6).box(Vector3(0.66, 0.22, -0.2875), Vector3(0.15, 0.32, 0.004), Color("0f1215"), 0.0)
			m.look(0.3, 0.0, 2.2).box(Vector3(0.66, 0.415, -0.2875), Vector3(0.07, 0.006, 0.004), Color("4db7ff"), 0.0)
			m.look(0.5).box(Vector3(-0.60, 0.30, -0.50), Vector3(0.40, 0.56, 0.56), Color("dcdfe2"), 0.012) # drawers
			for k in 3:
				m.box(Vector3(-0.60, 0.14 + k * 0.18, -0.215), Vector3(0.375, 0.165, 0.016), Color("eceef0"), 0.006)
				m.look(0.3, 0.8).box(Vector3(-0.60, 0.195 + k * 0.18, -0.204), Vector3(0.14, 0.012, 0.014), Color("8b939b"), 0.004)
				m.look(0.5)
			match look:
				0:
					_mug(m, Vector3(-0.50, 0.752, -0.36), ORANGE)
					for k in 3:
						m.look(0.85).box(Vector3(-0.66 + k * 0.006, 0.759 + k * 0.012, -0.66), Vector3(0.22, 0.011, 0.3), [Color("e9e4d8"), Color("cfd6dc"), Color("f3f1ea")][k], 0.002)
					m.look(0.4).rod(Vector3(-0.72, 0.795, -0.60), Vector3(-0.60, 0.795, -0.52), 0.004, Color("22537f"), 6)
				1:
					for k in 4:
						m.look(0.8).box(Vector3(-0.78 + k * 0.045, 0.752 + 0.12 + 0.012 * (k % 3), -0.74), Vector3(0.036, 0.24 + 0.024 * (k % 3), 0.18), [RED, TEAL, Color("d7a441"), Color("3c5a86")][k], 0.004)
					_mug(m, Vector3(0.62, 0.752, -0.36), WHITE)
					m.look(0.35, 0.6).cylinder(Vector3(-0.56, 0.752, -0.42), 0.085, 0.014, DARK, 18) # a lamp
					m.rod(Vector3(-0.56, 0.76, -0.42), Vector3(-0.68, 1.08, -0.56), 0.009, DARK, 6)
					m.rod(Vector3(-0.68, 1.08, -0.56), Vector3(-0.46, 1.20, -0.46), 0.009, DARK, 6)
					m.turn(Vector3(-0.44, 1.12, -0.45), [Vector2(0.075, 0.0), Vector2(0.05, 0.06), Vector2(0.018, 0.09)], DARK, 14)
					m.look(0.5, 0.0, 1.6).cylinder(Vector3(-0.44, 1.125, -0.45), 0.055, 0.006, Color("ffe6b4"), 12)
				2:
					_mug(m, Vector3(-0.74, 0.752, -0.36), Color("3a6fb0"))
					m.look(0.4).box(Vector3(0.62, 0.757, -0.34), Vector3(0.075, 0.009, 0.15), Color("12151a"), 0.004)
				3:
					m.look(0.6).turn(Vector3(-0.68, 0.752, -0.7), [Vector2(0.0, 0.0), Vector2(0.045, 0.0), Vector2(0.062, 0.09), Vector2(0.055, 0.09), Vector2(0.0, 0.08)], POT, 14)
					_leaves(m, 5, Vector3(-0.68, 0.83, -0.7), 0.13, 0.2, 13, 0.55)
					m.look(0.85).box(Vector3(-0.44, 0.758, -0.40), Vector3(0.21, 0.012, 0.29), Color("f3f1ea"), 0.002)
			_chair(m, Vector3(0, 0, 0.27), PI, [Color("3d4653"), Color("2f5d77"), Color("5a6470"), Color("8a4a36")][look])
		"boss":
			m.look(0.3).box(Vector3(0, 0.75, 0.0), Vector3(2.3, 0.06, 0.95), Color("6b4329"), 0.018)
			for s in [-1.0, 1.0]:
				m.box(Vector3(s * 0.85, 0.36, 0.0), Vector3(0.45, 0.72, 0.82), Color("5a3722"), 0.014)
				for k in 3:
					m.look(0.3, 0.8).box(Vector3(s * 0.85, 0.16 + k * 0.22, -0.415), Vector3(0.14, 0.015, 0.014), Color("c9a55a"), 0.004)
					m.look(0.3)
			m.box(Vector3(0, 0.42, 0.36), Vector3(1.3, 0.6, 0.03), Color("5a3722"), 0.01)
			_monitor(m, Vector3(0.45, 0.78, 0.14), PI + 0.25, 0.7, 0.4)
			m.at = Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
			_keys(m, Vector3(-0.05, 0.782, 0.22), Color("22262c"))
			m.at = Transform3D.IDENTITY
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
			var c := Color("4a727b") if kind == "sofa" else Color("b0683a")
			var square := 5.0
			m.look(0.95)
			m.box(Vector3(0, 0.24, -0.02), Vector3(w - 0.06, 0.20, 0.80), c.darkened(0.18), 0.04)
			m.loft([[Vector3(0, 0.30, -0.36), 0.0, 0.0], [Vector3(0, 0.31, -0.36), w / 2.0 - 0.10, 0.09, 0.0, square], [Vector3(0, 0.55, -0.37), w / 2.0 - 0.06, 0.125, 0.0, square], [Vector3(0, 0.74, -0.39), w / 2.0 - 0.06, 0.115, 0.0, square], [Vector3(0, 0.82, -0.40), w / 2.0 - 0.09, 0.08, 0.0, 4.0], [Vector3(0, 0.84, -0.40), 0.0, 0.0]], c, 32)
			for s in [-1.0, 1.0]:
				m.loft([[Vector3(s * (w / 2.0 - 0.09), 0.13, 0.0), 0.0, 0.0], [Vector3(s * (w / 2.0 - 0.09), 0.14, 0.0), 0.075, 0.39, 0.0, square], [Vector3(s * (w / 2.0 - 0.09), 0.50, 0.0), 0.088, 0.41, 0.0, square], [Vector3(s * (w / 2.0 - 0.09), 0.60, 0.0), 0.078, 0.395, 0.0, 4.0], [Vector3(s * (w / 2.0 - 0.09), 0.625, 0.0), 0.040, 0.36, 0.0, 3.0], [Vector3(s * (w / 2.0 - 0.09), 0.628, 0.0), 0.0, 0.0]], c, 24)
			var n := 2 if kind == "sofa" else 1
			for k in n:
				var x := (k - (n - 1) / 2.0) * 0.76
				var half := 0.375 if n == 2 else 0.245
				m.loft([[Vector3(x, 0.33, 0.05), 0.0, 0.0], [Vector3(x, 0.335, 0.05), half - 0.03, 0.30, 0.0, square], [Vector3(x, 0.38, 0.05), half, 0.33, 0.0, square], [Vector3(x, 0.44, 0.05), half, 0.33, 0.0, square], [Vector3(x, 0.480, 0.05), half - 0.04, 0.29, 0.0, 4.0], [Vector3(x, 0.492, 0.05), half * 0.5, 0.16, 0.0, 3.0], [Vector3(x, 0.492, 0.05), 0.0, 0.0]], c.lightened(0.08), 26)
				m.loft([[Vector3(x, 0.47, -0.235), 0.0, 0.0], [Vector3(x, 0.48, -0.235), half - 0.05, 0.05, 0.0, 4.0], [Vector3(x, 0.60, -0.25), half - 0.01, 0.085, 0.0, square], [Vector3(x, 0.74, -0.28), half - 0.02, 0.075, 0.0, square], [Vector3(x, 0.80, -0.295), half - 0.08, 0.04, 0.0, 3.5], [Vector3(x, 0.805, -0.295), 0.0, 0.0]], c.lightened(0.04), 26)
			if kind == "sofa":
				for q in [[-0.60, ORANGE, 0.10], [0.62, Color("e4ddcd"), -0.14]]:
					var keep := m.at
					m.at = keep * Transform3D(Basis(Vector3.UP, q[2]) * Basis(Vector3.RIGHT, -0.42) * Basis(Vector3.BACK, q[2]), Vector3(q[0], 0.67, -0.10))
					m.loft([[Vector3(0, -0.17, 0), 0.0, 0.0], [Vector3(0, -0.168, 0), 0.15, 0.012, 0.0, 3.0], [Vector3(0, -0.10, 0), 0.165, 0.048, 0.0, 2.6], [Vector3(0, 0.0, 0), 0.158, 0.064, 0.0, 2.4], [Vector3(0, 0.10, 0), 0.165, 0.048, 0.0, 2.6], [Vector3(0, 0.168, 0), 0.15, 0.012, 0.0, 3.0], [Vector3(0, 0.17, 0), 0.0, 0.0]], q[1], 20)
					m.at = keep
			for s in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
				m.look(0.5).rod(Vector3(s[0] * (w / 2.0 - 0.09), 0, s[1] * 0.31), Vector3(s[0] * (w / 2.0 - 0.13), 0.15, s[1] * 0.27), 0.014, Color("6b4a33"), 8, 0.024)
		"rack", "locker":
			var tall := 2.02 if kind == "rack" else 1.45
			m.look(0.45, 0.35).box(Vector3(0, tall / 2.0, -0.02), Vector3(0.78, tall, 0.92), Color("1d2229"), 0.012)
			for s in [-1.0, 1.0]: # panels at the sides
				for k in 2:
					m.look(0.4, 0.35).box(Vector3(s * 0.392, tall * (0.27 + 0.46 * k), -0.03), Vector3(0.008, tall * 0.43, 0.82), Color("282f38"), 0.003)
				m.look(0.35, 0.7).box(Vector3(s * 0.365, tall / 2.0, 0.448), Vector3(0.045, tall - 0.05, 0.03), Color("4a535f"), 0.006)
				for k in 4: # feet
					m.look(0.5).cylinder(Vector3(s * 0.32, -0.02, -0.38 + (k % 2) * 0.72), 0.03, 0.03, Color("0f1215"), 8)
			m.look(0.35, 0.7).box(Vector3(0, tall - 0.045, 0.448), Vector3(0.70, 0.05, 0.03), Color("4a535f"), 0.006)
			m.box(Vector3(0, 0.05, 0.448), Vector3(0.70, 0.06, 0.03), Color("4a535f"), 0.006)
			m.look(0.4, 0.0, 1.3).box(Vector3(0, tall - 0.045, 0.4645), Vector3(0.20, 0.010, 0.003), Color("5cc3ff") if kind == "locker" else ORANGE, 0.0)
			m.on("led")
			var h := tall - 0.16
			m.quad([Vector3(-0.343, 0.08, 0.4495), Vector3(0.343, 0.08, 0.4495), Vector3(0.343, 0.08 + h, 0.4495), Vector3(-0.343, 0.08 + h, 0.4495)], [Vector3(0, 0, 1)], Color.WHITE, [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
			m.on("solid")
			for k in 2: # fans on top
				m.look(0.5, 0.3).cylinder(Vector3(-0.17 + k * 0.34, tall - 0.002, 0.05), 0.145, 0.012, Color("0d1013"), 20)
				for q in 5:
					var a := TAU * q / 5.0
					m.look(0.4, 0.4).rod(Vector3(-0.17 + k * 0.34, tall + 0.012, 0.05), Vector3(-0.17 + k * 0.34 + cos(a) * 0.13, tall + 0.012, 0.05 + sin(a) * 0.13), 0.008, Color("4a535f"), 4)
			for k in 3: # cables go up in a bundle
				m.look(0.6).rod(Vector3(0.18 + k * 0.05, tall, -0.33), Vector3(0.20 + k * 0.035, 2.5, -0.33), 0.018, [Color("e0812f"), Color("3f6fb5"), Color("d9b23a")][k] if kind == "rack" else [Color("3f6fb5"), Color("5b8fd0"), Color("9aa3ad")][k], 7)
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

const SKULL := [[1.528, 0.030, 0.026, 0.052], [1.540, 0.046, 0.044, 0.042], [1.560, 0.063, 0.064, 0.030], [1.590, 0.079, 0.086, 0.017], [1.625, 0.089, 0.100, 0.010], [1.662, 0.095, 0.107, 0.005], [1.700, 0.097, 0.110, -0.001], [1.738, 0.090, 0.103, -0.006], [1.768, 0.072, 0.083, -0.010], [1.790, 0.042, 0.049, -0.012], [1.798, 0.0, 0.0, -0.012]] # height, half width, half depth, how far forward

## Hair that follows the head from a height upwards: grow makes it thicker, back moves it off the forehead.
static func _cap(m: Mold, from: float, grow: float, back: float, lift: float) -> void:
	var rings := []
	for q in SKULL:
		if q[0] >= from:
			if rings.is_empty():
				rings.append([Vector3(0, q[0] + lift, q[3] - back), q[1] * grow * 0.9, q[2] * grow * 0.9])
			rings.append([Vector3(0, q[0] + lift + 0.004, q[3] - back), q[1] * grow, q[2] * grow])
	m.loft(rings, Color.WHITE, 18)

## extra: 1 a beard, 2 glasses, 3 both.
static func person(hair: int, wide: bool, extra := 0) -> ArrayMesh:
	var key := "person %d %s %d" % [hair, wide, extra]
	if _meshes.has(key):
		return _meshes[key]
	var m := Mold.new()
	m.body = true
	var part := func(limb: float, cloth: float):
		m.bone = limb
		m.look(cloth)
	var beard: bool = extra & 1 or hair == 4
	# trunk: hips and shirt
	part.call(0.0, 3.0)
	var hips := 0.0 if wide else 0.014 # nothing shows below a narrow shirt
	m.loft([[Vector3(0, 0.842, 0), 0.0, 0.0], [Vector3(0, 0.850, 0), 0.090, 0.070], [Vector3(0, 0.880, -0.004), 0.142, 0.102], [Vector3(0, 0.925, -0.004), 0.160, 0.115 - hips * 0.5], [Vector3(0, 0.965, 0), 0.154 - hips, 0.106 - hips], [Vector3(0, 1.0, 0), 0.140 - hips, 0.095 - hips]], Color.WHITE, 18)
	part.call(0.0, 2.0)
	var trunk := []
	for q in [[0.943, 0.154, 0.106, 0.0], [0.947, 0.166, 0.118, 0.0], [0.99, 0.162, 0.114, 0.0], [1.06, 0.156, 0.110, 0.0], [1.14, 0.164, 0.115, 0.002], [1.22, 0.178, 0.124, 0.005], [1.29, 0.190, 0.127, 0.005], [1.35, 0.196, 0.121, 0.002], [1.40, 0.188, 0.107, -0.003], [1.435, 0.158, 0.090, -0.008], [1.46, 0.108, 0.074, -0.008], [1.478, 0.070, 0.064, -0.004], [1.486, 0.060, 0.058, -0.002], [1.482, 0.050, 0.050, -0.002]]:
		var w := 1.0
		var d := 1.0
		if not wide: # narrower shoulders and waist
			w = lerpf(1.0, 0.84, smoothstep(0.96, 1.08, q[0])) if q[0] < 1.08 else lerpf(0.84, 0.90, smoothstep(1.08, 1.35, q[0]))
			d = 0.90 + 0.20 * exp(-pow((q[0] - 1.27) / 0.055, 2.0))
		trunk.append([Vector3(0, q[0], q[3] + (0.006 if not wide and absf(q[0] - 1.27) < 0.06 else 0.0)), q[1] * w, q[2] * d, 0.0, 2.35])
	m.loft(trunk, Color.WHITE, 22)
	# neck and head
	part.call(1.0, 0.0)
	var neck := 1.0 if wide else 0.86
	m.loft([[Vector3(0, 1.44, -0.006), 0.056 * neck, 0.055], [Vector3(0, 1.49, -0.004), 0.050 * neck, 0.052], [Vector3(0, 1.56, 0.004), 0.050 * neck, 0.054]], Color.WHITE, 14)
	part.call(1.0, 0.2 if beard else 0.0)
	var head := [[Vector3(0, 1.524, 0.054), 0.0, 0.0]]
	for q in SKULL:
		head.append([Vector3(0, q[0], q[3]), q[1] * (1.0 if wide else 0.96) + (0.004 if beard and q[0] < 1.6 else 0.0), q[2] + (0.004 if beard and q[0] < 1.6 else 0.0), 0.0, 2.15])
	m.loft(head, Color.WHITE, 24)
	part.call(1.0, 0.0)
	m.loft([[Vector3(0, 1.616, 0.106), 0.0, 0.0], [Vector3(0, 1.620, 0.109), 0.012, 0.012], [Vector3(0, 1.630, 0.111), 0.0125, 0.013], [Vector3(0, 1.648, 0.106), 0.008, 0.010], [Vector3(0, 1.668, 0.100), 0.006, 0.008]], Color.WHITE, 10)
	for x in [-1.0, 1.0]:
		m.ball(Vector3(x * 0.096, 1.650, -0.002), Vector3(0.012, 0.024, 0.017), Color.WHITE, 8)
	part.call(1.0, 1.0)
	match hair:
		0: # short
			_cap(m, 1.60, 1.075, 0.020, 0.012)
			m.loft([[Vector3(0, 1.752, 0.052), 0.0, 0.0], [Vector3(0, 1.758, 0.050), 0.068, 0.036], [Vector3(0, 1.782, 0.036), 0.074, 0.052], [Vector3(0, 1.808, 0.012), 0.058, 0.055], [Vector3(0, 1.818, 0.0), 0.0, 0.0]], Color.WHITE, 16)
		1: # long
			_cap(m, 1.56, 1.11, 0.022, 0.012)
			m.loft([[Vector3(0, 1.335, -0.098), 0.0, 0.0], [Vector3(0, 1.345, -0.098), 0.060, 0.016], [Vector3(0, 1.42, -0.092), 0.090, 0.028], [Vector3(0, 1.52, -0.072), 0.102, 0.042], [Vector3(0, 1.62, -0.046), 0.106, 0.066], [Vector3(0, 1.72, -0.034), 0.098, 0.078]], Color.WHITE, 16)
			for x in [-1.0, 1.0]: # beside the face
				m.loft([[Vector3(x * 0.098, 1.46, 0.022), 0.0, 0.0], [Vector3(x * 0.098, 1.475, 0.022), 0.012, 0.020], [Vector3(x * 0.103, 1.58, 0.028), 0.016, 0.030], [Vector3(x * 0.096, 1.68, 0.030), 0.018, 0.036], [Vector3(x * 0.062, 1.76, 0.034), 0.030, 0.040], [Vector3(x * 0.03, 1.79, 0.026), 0.0, 0.0]], Color.WHITE, 10)
		2: # bun
			_cap(m, 1.58, 1.065, 0.020, 0.011)
			m.ball(Vector3(0, 1.782, -0.098), Vector3(0.050, 0.046, 0.046), Color.WHITE, 12)
			m.ball(Vector3(0, 1.758, -0.082), Vector3(0.036, 0.02, 0.03), Color.WHITE, 10)
		3: # curly
			_cap(m, 1.60, 1.06, 0.018, 0.010)
			for k in 34:
				var y := 1.0 - 1.15 * (k + 0.5) / 34.0
				var a := k * 2.399963
				var o := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
				if o.z > 0.55 and o.y < 0.45:
					continue
				m.ball(Vector3(0, 1.706, -0.018) + o * Vector3(0.100, 0.106, 0.108), Vector3.ONE * (0.034 + 0.007 * sin(k * 2.7)), Color.WHITE, 10)
		4: # cropped, with a beard
			_cap(m, 1.625, 1.035, 0.012, 0.006)
		5: # side parting
			_cap(m, 1.60, 1.075, 0.020, 0.012)
			var keep := m.at
			m.at = keep * Transform3D(Basis(Vector3.BACK, -0.24), Vector3(0.018, 1.772, 0.030))
			m.loft([[Vector3(0, -0.026, 0.026), 0.0, 0.0], [Vector3(0, -0.018, 0.024), 0.082, 0.050], [Vector3(0, 0.010, 0.010), 0.086, 0.068], [Vector3(0, 0.034, -0.012), 0.062, 0.064], [Vector3(0, 0.044, -0.02), 0.0, 0.0]], Color.WHITE, 16)
			m.at = keep
	if extra & 2:
		part.call(1.0, 4.0)
		var wire := Color("1b1e23")
		for x in [-1.0, 1.0]:
			for q in 12:
				var a := TAU * q / 12.0
				var b := TAU * (q + 1) / 12.0
				m.rod(Vector3(x * 0.037 + cos(a) * 0.023, 1.661 + sin(a) * 0.019, 0.118), Vector3(x * 0.037 + cos(b) * 0.023, 1.661 + sin(b) * 0.019, 0.118), 0.0026, wire, 4)
			m.rod(Vector3(x * 0.060, 1.664, 0.117), Vector3(x * 0.099, 1.664, 0.0), 0.0026, wire, 4)
		m.rod(Vector3(-0.014, 1.664, 0.119), Vector3(0.014, 1.664, 0.119), 0.0024, wire, 4)
	# limbs
	var s := 1.0 if wide else 0.88
	var t := 1.0 if wide else 0.90
	for d in [[-1.0, 2.0, 6.0], [1.0, 4.0, 8.0]]:
		var x: float = d[0]
		part.call(d[1], 2.0)
		var sleeve := []
		for q in [[0.946, 0.238, 0.026, 0.029, 1.0], [0.949, 0.238, 0.032, 0.036, 1.0], [1.03, 0.238, 0.037, 0.040, 1.0], [1.09, 0.236, 0.040, 0.043, 0.86], [1.14, 0.234, 0.042, 0.045, 0.5], [1.19, 0.231, 0.044, 0.047, 0.14], [1.27, 0.225, 0.048, 0.052, 0.0], [1.35, 0.215, 0.054, 0.058, 0.0], [1.40, 0.200, 0.055, 0.060, 0.0], [1.435, 0.178, 0.044, 0.050, 0.0], [1.452, 0.158, 0.0, 0.0, 0.0]]:
			sleeve.append([Vector3(x * q[1] * (1.0 if wide else lerpf(0.97, 0.90, smoothstep(1.1, 1.4, q[0]))), q[0], 0.0), q[2] * s, q[3] * s, q[4]])
		m.loft(sleeve, Color.WHITE, 14)
		part.call(d[1] + 1.0, 0.0)
		var hx: float = x * 0.238 * (1.0 if wide else 0.97)
		m.loft([[Vector3(hx, 0.768, 0.018), 0.0, 0.0], [Vector3(hx, 0.774, 0.018), 0.010, 0.022], [Vector3(hx, 0.800, 0.016), 0.014, 0.032], [Vector3(hx, 0.835, 0.012), 0.017, 0.038], [Vector3(hx, 0.870, 0.007), 0.018, 0.037], [Vector3(hx, 0.905, 0.003), 0.020, 0.027], [Vector3(hx, 0.960, 0.0), 0.023, 0.026]], Color.WHITE, 10)
		m.loft([[Vector3(hx - x * 0.012, 0.812, 0.058), 0.0, 0.0], [Vector3(hx - x * 0.012, 0.818, 0.057), 0.0085, 0.009], [Vector3(hx - x * 0.009, 0.850, 0.045), 0.011, 0.012], [Vector3(hx - x * 0.004, 0.884, 0.024), 0.012, 0.014]], Color.WHITE, 8)
		part.call(d[2], 3.0)
		var leg := []
		for q in [[0.052, 0.101, 0.046, 0.052, 0.004, 1.0], [0.056, 0.101, 0.054, 0.062, 0.004, 1.0], [0.16, 0.100, 0.054, 0.061, 0.0, 1.0], [0.32, 0.099, 0.059, 0.065, -0.004, 1.0], [0.43, 0.097, 0.060, 0.066, 0.002, 0.86], [0.50, 0.096, 0.063, 0.070, 0.008, 0.5], [0.57, 0.095, 0.067, 0.074, 0.006, 0.14], [0.70, 0.092, 0.076, 0.083, 0.002, 0.0], [0.83, 0.088, 0.084, 0.093, 0.0, 0.0], [0.91, 0.085, 0.084, 0.096, -0.002, 0.0], [0.96, 0.078, 0.066, 0.078, -0.002, 0.0], [0.975, 0.075, 0.0, 0.0, 0.0, 0.0]]:
			leg.append([Vector3(x * q[1] * (1.0 if wide else 0.95), q[0], q[4]), q[2] * t, q[3] * t, q[5]])
		m.loft(leg, Color.WHITE, 14)
		part.call(d[2] + 1.0, 5.0)
		var keep := m.at # shoes: rings from the heel to the toe
		m.at = keep * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(x * 0.101, 0.0, 0.0))
		m.loft([[Vector3(0, -0.076, -0.036), 0.0, 0.0, 1.0], [Vector3(0, -0.072, -0.036), 0.032, 0.034, 1.0, 3.2], [Vector3(0, -0.040, -0.042), 0.040, 0.042, 1.0, 3.2], [Vector3(0, 0.020, -0.040), 0.040, 0.040, 1.0, 3.2], [Vector3(0, 0.075, -0.032), 0.043, 0.032, 1.0, 3.2], [Vector3(0, 0.125, -0.027), 0.044, 0.027, 1.0, 3.0], [Vector3(0, 0.165, -0.024), 0.034, 0.022, 1.0, 2.6], [Vector3(0, 0.182, -0.020), 0.0, 0.0, 1.0]], Color.WHITE, 14)
		m.at = keep
	_meshes[key] = m.light_mesh({"solid": Mats.person()})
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
