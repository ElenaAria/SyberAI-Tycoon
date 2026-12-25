class_name Relics
extends RefCounted
## What stands in the museum, and the workplace of a machine. As in Kit: modelled
## around the middle of the cells, with the back towards -z.

const STONE := Color("d9d6ce")
const DARK := Color("2b3038")
const GOLD := Color("d8a63a")
const WARM := Color("ffe2b0")

static func model(m: Mold, kind: String) -> bool:
	match kind:
		"m_face":
			m.look(0.6).cylinder(Vector3(0, 0, 0), 0.42, 0.16, Color("e7e3d8"), 24)
			Mask.figure(m, Persona.of(Game.w), Vector3(0, 0.16, 0), 0.92)
		"y_figure":
			m.look(0.8).cylinder(Vector3(0, 0, 0), 0.92, 0.22, Color("b9b4a8"), 28)
			Mask.figure(m, Persona.of(Game.w), Vector3(0, 0.22, 0), 1.75)
		"mind":
			m.look(0.4, 0.4).cylinder(Vector3(0, 0, 0), 0.26, 0.05, DARK, 20)
			m.look(0.35, 0.2).box(Vector3(0, 0.55, -0.02), Vector3(0.16, 1.05, 0.14), Color("e4e8ec"), 0.05)
			m.look(0.25, 0.1).box(Vector3(0, 1.36, 0.02), Vector3(0.62, 0.66, 0.11), Color("15191f"), 0.05)
			var keep := m.at
			m.look(0.15, 0.0, 0.0)
			m.on("solid").look(0.2, 0.0, 1.5) # a calm face: two eyes and a mouth of light
			for x in [-0.12, 0.12]:
				m.box(Vector3(x, 1.44, 0.082), Vector3(0.07, 0.11, 0.012), Color("8fd6ff"), 0.005)
			m.box(Vector3(0, 1.22, 0.082), Vector3(0.24, 0.028, 0.012), Color("8fd6ff"), 0.005)
			m.look(0.3, 0.0, 1.0).box(Vector3(0, 0.98, 0.055), Vector3(0.1, 0.018, 0.01), Color("e67a2e"), 0.0)
			m.at = keep
		"m_first":
			_plinth(m, 1.7, 0.42, 1.3)
			m.look(0.75).box(Vector3(0, 0.50, 0.0), Vector3(0.95, 0.16, 0.72), Color("cfc7b2"), 0.03) # an old desktop computer
			m.box(Vector3(0, 0.80, -0.04), Vector3(0.62, 0.52, 0.52), Color("d8d1bd"), 0.06)
			m.look(0.2).box(Vector3(0, 0.82, 0.225), Vector3(0.46, 0.34, 0.02), Color("10201a"), 0.02)
			m.look(0.2, 0.0, 1.2)
			for k in 5:
				m.box(Vector3(-0.17 + [0.09, 0.14, 0.05, 0.11, 0.02][k] , 0.93 - k * 0.055, 0.238), Vector3([0.18, 0.28, 0.10, 0.22, 0.04][k], 0.018, 0.004), Color("6dffa0"), 0.0)
			m.look(0.8).box(Vector3(0, 0.445, 0.52), Vector3(0.72, 0.045, 0.22), Color("cfc7b2"), 0.012)
			for r in 3:
				for k in 11:
					m.box(Vector3(-0.31 + k * 0.062, 0.475, 0.455 + r * 0.062), Vector3(0.045, 0.016, 0.045), Color("efe9da"), 0.004)
			_rope(m, 0.93, 0.93)
		"m_model":
			_plinth(m, 0.62, 0.95, 0.62)
			m.look(0.15, 0.0, 1.5).ball(Vector3(0, 1.36, 0), Vector3.ONE * 0.11, Color("ffb066"), 18)
			for k in 3: # thoughts around it
				var t := Transform3D(Basis(Vector3(1, 0, 0.4).normalized(), 0.9 + k * 1.05) * Basis(Vector3.UP, k * 1.3), Vector3(0, 1.36, 0))
				for i in 26:
					var a := TAU * i / 26.0
					var b := TAU * (i + 1) / 26.0
					m.look(0.2, 0.2, 0.8).rod(t * Vector3(cos(a) * 0.2, 0, sin(a) * 0.2), t * Vector3(cos(b) * 0.2, 0, sin(b) * 0.2), 0.007, Color("8fd6ff"), 5)
			_case(m, 0.52, 0.98, 0.72)
		"m_cups":
			m.look(0.6).box(Vector3(0, 0.42, -0.12), Vector3(1.8, 0.84, 0.46), Color("6b4a33"), 0.02)
			m.box(Vector3(0, 1.95, -0.12), Vector3(1.8, 0.08, 0.46), Color("6b4a33"), 0.01)
			for x in [-0.87, 0.87]:
				m.box(Vector3(x, 1.38, -0.12), Vector3(0.06, 1.1, 0.46), Color("6b4a33"), 0.01)
			m.box(Vector3(0, 1.38, -0.33), Vector3(1.7, 1.1, 0.03), Color("3c2a1e"), 0.0)
			m.look(0.3).box(Vector3(0, 1.40, -0.12), Vector3(1.68, 0.03, 0.40), Color("cfd8df"), 0.0)
			for row in 2:
				for k in 5:
					_cup(m, Vector3(-0.66 + k * 0.33, 0.86 + row * 0.56, -0.1), 0.72 + 0.28 * absf(sin(k * 2.3 + row)), GOLD if (k + row) % 3 != 1 else Color("b9c0c7"))
			m.look(0.2, 0.0, 1.0).box(Vector3(0, 1.90, 0.03), Vector3(1.6, 0.02, 0.05), WARM, 0.0)
		"m_photos":
			var hue := [Color("7a8f6d"), Color("8a6f5a"), Color("5f7d99"), Color("a58a55"), Color("6f6a86"), Color("8f5f5a"), Color("5d8a86"), Color("9b9484")]
			for k in 8:
				var w: float = [0.5, 0.34, 0.42, 0.3, 0.44, 0.32, 0.5, 0.36][k]
				var h: float = [0.36, 0.44, 0.3, 0.4, 0.34, 0.42, 0.34, 0.46][k]
				var at := Vector3(-1.15 + (k % 4) * 0.76, 1.95 - (k / 4) * 0.62, -0.46)
				m.look(0.5).box(at, Vector3(w + 0.07, h + 0.07, 0.035), DARK, 0.006)
				m.look(0.7).box(at + Vector3(0, 0, 0.02), Vector3(w, h, 0.006), hue[k].lightened(0.25), 0.0)
				m.box(at + Vector3(0, -h * 0.24, 0.024), Vector3(w * 0.96, h * 0.46, 0.004), hue[k].darkened(0.25), 0.0)
				for q in 1 + k % 3: # somebody stands in each of them
					m.ball(at + Vector3((q - 0.5 * (k % 3)) * 0.1, -0.02, 0.026), Vector3(0.028, 0.034, 0.006), Color("e0b894"), 8)
					m.box(at + Vector3((q - 0.5 * (k % 3)) * 0.1, -0.085, 0.027), Vector3(0.07, 0.085, 0.006), [Color("c65b34"), Color("37607f"), Color("d8d4c8")][(k + q) % 3], 0.0)
		"m_robot":
			_plinth(m, 1.5, 0.3, 1.5)
			var c := Color("dfe4e9")
			m.look(0.35, 0.3)
			m.box(Vector3(0, 0.42, 0), Vector3(0.6, 0.22, 0.6), DARK, 0.06)
			m.box(Vector3(0, 0.88, 0), Vector3(0.46, 0.72, 0.36), c, 0.12)
			m.box(Vector3(0, 0.72, 0.185), Vector3(0.36, 0.05, 0.02), Color("e67a2e"), 0.0)
			m.box(Vector3(0, 1.48, 0), Vector3(0.38, 0.28, 0.32), c, 0.1)
			m.look(0.1, 0.1).box(Vector3(0, 1.48, 0.155), Vector3(0.3, 0.15, 0.03), Color("10161d"), 0.04)
			m.look(0.2, 0.0, 1.4)
			for x in [-0.07, 0.07]:
				m.ball(Vector3(x, 1.48, 0.172), Vector3(0.026, 0.03, 0.01), Color("ffb066"), 10)
			m.look(0.4, 0.3)
			for s in [-1.0, 1.0]:
				m.rod(Vector3(s * 0.27, 1.12, 0), Vector3(s * 0.38, 0.86, 0.1), 0.045, DARK, 8)
				m.rod(Vector3(s * 0.38, 0.86, 0.1), Vector3(s * 0.3, 0.66 if s < 0.0 else 1.2, 0.28), 0.04, c, 8) # one hand waves
			_case(m, 1.36, 0.3, 1.75)
		"m_chip":
			_plinth(m, 0.62, 1.0, 0.62)
			m.look(0.4, 0.3).box(Vector3(0, 1.025, 0.02), Vector3(0.3, 0.02, 0.3), Color("1f4a3a"), 0.004)
			m.look(0.15, 0.7).box(Vector3(0, 1.045, 0.02), Vector3(0.17, 0.022, 0.17), Color("8b97a5"), 0.004)
			for k in 8:
				for s in [-1.0, 1.0]:
					m.look(0.3, 0.9).box(Vector3(-0.07 + k * 0.02, 1.037, 0.02 + s * 0.105), Vector3(0.008, 0.006, 0.03), GOLD, 0.0)
			m.look(0.3, 0.8).rod(Vector3(0.22, 1.0, -0.2), Vector3(0.22, 1.42, -0.2), 0.012, DARK, 8)
			m.rod(Vector3(0.22, 1.42, -0.2), Vector3(0.0, 1.38, 0.02), 0.01, DARK, 8)
			for i in 20: # the rim of the glass
				var a := TAU * i / 20.0
				var b := TAU * (i + 1) / 20.0
				m.rod(Vector3(cos(a) * 0.14, 1.36 + sin(a) * 0.05, 0.02 + sin(a) * 0.13), Vector3(cos(b) * 0.14, 1.36 + sin(b) * 0.05, 0.02 + sin(b) * 0.13), 0.012, GOLD, 6)
			m.look(0.2, 0.0, 0.9).box(Vector3(0, 0.985, 0.32), Vector3(0.34, 0.012, 0.012), WARM, 0.0)
		"m_globe":
			m.look(0.4, 0.5).cylinder(Vector3(0, 0, 0), 0.7, 0.14, DARK, 32)
			m.look(0.3, 0.8).rod(Vector3(0, 0.14, 0), Vector3(0, 0.62, 0), 0.05, GOLD, 12)
			m.look(0.12, 0.2).ball(Vector3(0, 1.3, 0), Vector3.ONE * 0.62, Color("0e1d33"), 32)
			var r := RandomNumberGenerator.new()
			r.seed = 12
			for k in 230: # lights gather where people live
				var hub: Vector2 = [Vector2(0.2, 0.75), Vector2(0.55, 0.6), Vector2(1.6, 0.5), Vector2(2.1, 0.45), Vector2(-1.5, 0.65), Vector2(-2.0, 0.6), Vector2(-0.9, -0.3), Vector2(0.45, -0.1), Vector2(2.5, -0.5)][k % 9]
				var lon: float = hub.x + r.randfn(0.0, 0.24)
				var lat: float = clampf(hub.y + r.randfn(0.0, 0.17), -1.3, 1.3)
				var n := Vector3(sin(lon) * cos(lat), sin(lat), cos(lon) * cos(lat))
				m.look(0.2, 0.0, 1.6).ball(Vector3(0, 1.3, 0) + n * 0.622, Vector3.ONE * r.randf_range(0.007, 0.016), Color("ffcf87") if k % 5 else Color("ff9a4a"), 5)
			for i in 40:
				var a := TAU * i / 40.0
				var b := TAU * (i + 1) / 40.0
				m.look(0.3, 0.9).rod(Vector3(cos(a) * 0.74, 1.3 + sin(a) * 0.3, sin(a) * 0.68), Vector3(cos(b) * 0.74, 1.3 + sin(b) * 0.3, sin(b) * 0.68), 0.012, GOLD, 5)
		_:
			return false
	return true

static func _plinth(m: Mold, w: float, h: float, d: float) -> void:
	m.look(0.65).box(Vector3(0, 0.03, 0), Vector3(w + 0.08, 0.06, d + 0.08), STONE.darkened(0.25), 0.01)
	m.box(Vector3(0, h / 2.0, 0), Vector3(w, h, d), STONE, 0.015)
	m.look(0.3, 0.7).box(Vector3(0, h * 0.62, d / 2.0 + 0.006), Vector3(minf(0.34, w * 0.5), 0.09, 0.008), GOLD.darkened(0.1), 0.002) # what it is

static func _cup(m: Mold, at: Vector3, s: float, c: Color) -> void:
	m.look(0.22, 0.95)
	m.turn(at, [Vector2(0.075, 0.0), Vector2(0.075, 0.03), Vector2(0.022, 0.06), Vector2(0.02, 0.14), Vector2(0.075, 0.2), Vector2(0.095, 0.34), Vector2(0.085, 0.34)].map(func(p): return p * s), c, 14)
	for k in [-1.0, 1.0]:
		m.rod(at + Vector3(k * 0.085, 0.31, 0) * s, at + Vector3(k * 0.14, 0.27, 0) * s, 0.009 * s, c, 5)
		m.rod(at + Vector3(k * 0.14, 0.27, 0) * s, at + Vector3(k * 0.075, 0.2, 0) * s, 0.009 * s, c, 5)

## The edges of a glass case; the glass itself is thin enough to be left to the eye.
static func _case(m: Mold, w: float, low: float, h: float) -> void:
	m.look(0.3, 0.8)
	var q := w / 2.0
	for x in [-q, q]:
		for z in [-q, q]:
			m.rod(Vector3(x, low, z), Vector3(x, low + h, z), 0.008, Color("a9b2bb"), 5)
	m.box(Vector3(0, low + h + 0.01, 0), Vector3(w + 0.03, 0.02, w + 0.03), Color("a9b2bb"), 0.004)
	m.on("glass")
	for s in [-1.0, 1.0]:
		m.box(Vector3(0, low + h / 2.0, s * q), Vector3(w, h, 0.004), Color(0.8, 0.9, 1.0, 0.14), 0.0)
		m.box(Vector3(s * q, low + h / 2.0, 0), Vector3(0.004, h, w), Color(0.8, 0.9, 1.0, 0.14), 0.0)
	m.on("solid")

static func _rope(m: Mold, x: float, z: float) -> void:
	for p in [Vector3(-x, 0, z), Vector3(x, 0, z)]:
		m.look(0.3, 0.9).cylinder(p, 0.08, 0.025, GOLD, 14)
		m.rod(p, p + Vector3(0, 0.78, 0), 0.016, GOLD, 8)
		m.ball(p + Vector3(0, 0.8, 0), Vector3.ONE * 0.032, GOLD, 8)
	var last := Vector3(-x, 0.72, z)
	for k in range(1, 13):
		var t := k / 12.0
		var at := Vector3(lerpf(-x, x, t), 0.72 - sin(t * PI) * 0.16, z)
		m.look(0.9).rod(last, at, 0.014, Color("8c2f2a"), 6)
		last = at
