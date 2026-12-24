class_name Works
extends RefCounted
## 3D models of everything about cooling and electricity, and of training and
## fitness rooms. Drawn like all furniture: see Kit.

const PALE := Color("d5dce0")
const CASE := Color("2b323b")
const COLD := Color("4f8fbf")
const HOT := Color("b5533f")
const YELLOW := Color("f2b632")
const CELL := Color("14284a")

static var _rotors := {}

## Things with blades, and where their hub is: [height, forward, radius]
const HUBS := {"mill": [6.1, 0.42, 1.35], "mill_2": [17.0, 1.05, 7.6]}

## The blades of a wind turbine, turning around z.
static func rotor(kind: String) -> ArrayMesh:
	if not _rotors.has(kind):
		var m := Mold.new()
		var r: float = HUBS[kind][2]
		m.look(0.4, 0.1).ball(Vector3.ZERO, Vector3.ONE * r * 0.085, Color("e4e8ea"))
		for k in 3:
			m.at = Transform3D(Basis(Vector3(0, 0, 1), TAU * k / 3.0), Vector3.ZERO)
			m.look(0.45).rod(Vector3(0, r * 0.05, 0), Vector3(0, r * 0.3, 0), r * 0.035, Color("eef1f2"), 8, r * 0.05)
			var a := [Vector3(-r * 0.03, r * 0.24, r * 0.012), Vector3(r * 0.075, r * 0.3, -r * 0.012), Vector3(r * 0.022, r, -r * 0.004), Vector3(-r * 0.012, r, r * 0.004)]
			m.quad(a, [Vector3(0, 0, 1)], Color("eef1f2"))
			m.quad([a[3], a[2], a[1], a[0]], [Vector3(0, 0, -1)], Color("dfe4e6"))
		_rotors[kind] = m.mesh(Mats.all())
	return _rotors[kind]

## A solar panel on two feet, tilted to the south (+z). wide, deep in metres.
static func _panel(m: Mold, at: Vector3, wide: float, deep: float, tilt: float, cells: Color, frame: Color, rows: int, columns: int) -> void:
	var keep := m.at
	m.at = keep * Transform3D(Basis(Vector3.RIGHT, tilt), at)
	m.look(0.35, 0.6).box(Vector3.ZERO, Vector3(wide, 0.045, deep), frame, 0.008)
	m.look(0.12, 0.25).box(Vector3(0, 0.024, 0), Vector3(wide - 0.05, 0.008, deep - 0.05), cells, 0.0)
	m.look(0.3, 0.3)
	for k in range(1, columns):
		m.box(Vector3(-wide / 2.0 + wide * k / columns, 0.029, 0), Vector3(0.012, 0.003, deep - 0.05), cells.lightened(0.28), 0.0)
	for k in range(1, rows):
		m.box(Vector3(0, 0.029, -deep / 2.0 + deep * k / rows), Vector3(wide - 0.05, 0.003, 0.012), cells.lightened(0.28), 0.0)
	m.at = keep

static func _panels(m: Mold, cells: Color, frame: Color) -> void:
	for x in [-0.98, 0.0, 0.98]:
		_panel(m, Vector3(x, 0.52, 0.02), 0.95, 1.62, 0.42, cells, frame, 6, 4)
	m.look(0.4, 0.6)
	for x in [-1.3, -0.49, 0.49, 1.3]:
		m.rod(Vector3(x, 0.02, 0.62), Vector3(x, 0.24, 0.62), 0.022, Kit.STEEL, 6)
		m.rod(Vector3(x, 0.02, -0.6), Vector3(x, 0.78, -0.6), 0.022, Kit.STEEL, 6)
	for z in [[-0.6, 0.77], [0.62, 0.22]]:
		m.box(Vector3(0, z[1], z[0]), Vector3(2.8, 0.035, 0.035), Kit.STEEL, 0.004)

## Slots for air in the front of a cabinet.
static func _slots(m: Mold, at: Vector3, wide: float, high: float, n: int, c := Color("12161b")) -> void:
	m.look(0.6, 0.3)
	for k in n:
		m.box(at + Vector3(0, (k + 0.5) * high / n - high / 2.0, 0), Vector3(wide, high / n * 0.45, 0.012), c, 0.0)

## A fan behind a round grille. up: it blows upwards, otherwise to the front.
static func _fan(m: Mold, at: Vector3, r: float, up := false) -> void:
	var keep := m.at
	m.at = keep * Transform3D(Basis() if up else Basis(Vector3.RIGHT, PI / 2.0), at)
	m.look(0.5, 0.3).cylinder(Vector3.ZERO, r, 0.03, Color("20262d"), 24)
	var base := m.at
	for k in 6:
		m.at = base * Transform3D(Basis(Vector3.UP, TAU * k / 6.0), Vector3(0, 0.035, 0))
		m.box(Vector3(r * 0.5, 0, 0), Vector3(r * 0.72, 0.012, r * 0.28), Color("596572"), 0.004)
	m.at = base
	m.look(0.4, 0.5).cylinder(Vector3(0, 0.03, 0), r * 0.18, 0.03, Color("8b959f"), 12)
	m.at = keep

static func _led(m: Mold, at: Vector3, c: Color, w := 0.05, h := 0.04) -> void:
	m.look(0.3, 0.0, 1.7).box(at, Vector3(w, h, 0.004), c, 0.0)

static func model(m: Mold, kind: String) -> void:
	match kind:
		"ac":
			m.look(0.35).box(Vector3(0, 2.12, -0.35), Vector3(1.25, 0.36, 0.28), Color("f0f3f4"), 0.05)
			m.look(0.6).box(Vector3(0, 1.965, -0.27), Vector3(1.08, 0.035, 0.13), Color("9aa6ae"), 0.01)
			_led(m, Vector3(0.48, 2.12, -0.208), Color("4cc7ff"), 0.07, 0.025)
			m.look(0.5).rod(Vector3(0.56, 1.98, -0.45), Vector3(0.56, 0.12, -0.45), 0.02, Color("e3e7ea"), 6)
		"inrow":
			m.look(0.42, 0.45).box(Vector3(0, 1.01, -0.02), Vector3(0.62, 2.02, 0.94), Color("c4ccd2"), 0.014)
			for k in 4:
				_fan(m, Vector3(0, 0.36 + k * 0.45, 0.452), 0.19)
			_led(m, Vector3(0.0, 1.94, 0.454), Color("4cc7ff"), 0.4, 0.03)
			m.look(0.4, 0.3)
			for x in [-0.14, 0.14]:
				m.rod(Vector3(x, 2.02, -0.2), Vector3(x, 2.55, -0.2), 0.045, COLD if x < 0 else HOT, 10)
		"aisle": # a roof of glass over the way between two rows, with a door at each end
			m.look(0.4, 0.5)
			for x in [-1.97, 1.97]:
				for z in [-0.47, 0.47]:
					m.box(Vector3(x, 1.12, z), Vector3(0.05, 2.24, 0.05), Color("38424d"), 0.006)
				m.box(Vector3(x, 2.24, 0), Vector3(0.05, 0.06, 0.98), Color("38424d"), 0.006)
			for z in [-0.47, 0.47]:
				m.box(Vector3(0, 2.24, z), Vector3(3.98, 0.06, 0.05), Color("38424d"), 0.006)
			m.look(0.4, 0.0, 0.9).box(Vector3(0, 2.2, 0), Vector3(3.7, 0.015, 0.03), Color("7fd0ff"), 0.0)
			m.on("glass")
			m.quad([Vector3(-1.95, 2.26, -0.45), Vector3(1.95, 2.26, -0.45), Vector3(1.95, 2.26, 0.45), Vector3(-1.95, 2.26, 0.45)], [Vector3.UP], Color.WHITE)
			for x in [-1.97, 1.97]: # the doors stand open
				m.quad([Vector3(x, 0.05, 0.46), Vector3(x * 0.78, 0.05, 0.46), Vector3(x * 0.78, 2.15, 0.46), Vector3(x, 2.15, 0.46)], [Vector3(0, 0, 1)], Color.WHITE)
			m.on("solid")
		"cdu":
			m.look(0.4, 0.4).box(Vector3(0, 1.0, -0.03), Vector3(0.88, 2.0, 0.9), Color("1f3247"), 0.02)
			m.look(0.3, 0.0, 1.2).box(Vector3(0, 1.62, 0.424), Vector3(0.46, 0.26, 0.006), Color("62c8ff"), 0.0)
			for k in 2: # pumps behind a window
				m.look(0.35, 0.6).cylinder(Vector3(-0.2 + k * 0.4, 0.4, 0.4), 0.13, 0.42, [COLD, HOT][k], 16)
			m.look(0.4, 0.3)
			for x in [-0.28, -0.1, 0.1, 0.28]:
				m.rod(Vector3(x, 2.0, -0.2), Vector3(x, 2.6, -0.2), 0.055, COLD if x < 0 else HOT, 10)
			_led(m, Vector3(0.33, 1.9, 0.424), Color("62d684"))
		"bath": # cards hang upright in shining oil
			m.look(0.4, 0.55).box(Vector3(0, 0.5, -0.02), Vector3(1.92, 1.0, 0.92), Color("28313b"), 0.03)
			m.look(0.35, 0.7).box(Vector3(0, 1.0, -0.02), Vector3(1.96, 0.06, 0.96), Color("aab4bd"), 0.015)
			m.look(0.08, 0.1, 0.35).box(Vector3(0, 1.02, -0.02), Vector3(1.76, 0.03, 0.76), Color("1fa79a"), 0.0)
			for k in 14:
				m.look(0.4, 0.4).box(Vector3(-0.78 + k * 0.12, 1.05, -0.02), Vector3(0.04, 0.09, 0.62), Color("10261f") if k % 3 else Color("3a7d63"), 0.004)
			m.on("led")
			m.quad([Vector3(-0.85, 0.3, 0.442), Vector3(0.85, 0.3, 0.442), Vector3(0.85, 0.62, 0.442), Vector3(-0.85, 0.62, 0.442)], [Vector3(0, 0, 1)], Color.WHITE, [Vector2(0, 0), Vector2(1, 0), Vector2(1, 0.3), Vector2(0, 0.3)])
			m.on("solid")
			m.look(0.4, 0.3)
			for x in [-0.82, 0.82]:
				m.rod(Vector3(x, 0.8, -0.42), Vector3(x, 2.55, -0.42), 0.05, COLD if x < 0 else HOT, 10)
		"tower":
			m.look(0.75, 0.1).box(Vector3(0, 0.1, 0), Vector3(2.9, 0.2, 2.9), Color("8d9296"), 0.02)
			m.look(0.6, 0.1).box(Vector3(0, 1.55, 0), Vector3(2.5, 2.7, 2.5), PALE, 0.05)
			for s in [-1.0, 1.0]:
				_slots(m, Vector3(0, 0.95, s * 1.256), 2.2, 1.2, 9, Color("44505a"))
				for k in 9:
					m.box(Vector3(s * 1.256, 0.42 + k * 0.133, 0), Vector3(0.012, 0.06, 2.2), Color("44505a"), 0.0)
			m.look(0.6, 0.2).turn(Vector3(0, 2.9, 0), [Vector2(1.12, 0.0), Vector2(1.02, 0.4), Vector2(1.08, 0.75)], Color("aeb8be"), 28)
			m.turn(Vector3(0, 2.9, 0), [Vector2(1.04, 0.75), Vector2(0.98, 0.4), Vector2(1.06, 0.0)], Color("7b868d"), 28)
			_fan(m, Vector3(0, 3.2, 0), 0.98, true)
			m.look(0.4, 0.4).rod(Vector3(-1.05, 0.4, 1.3), Vector3(-1.05, 2.6, 1.3), 0.09, COLD, 12)
			m.rod(Vector3(-0.75, 0.4, 1.3), Vector3(-0.75, 2.6, 1.3), 0.09, HOT, 12)
		"battery":
			m.look(0.4, 0.3).box(Vector3(0, 0.95, -0.05), Vector3(0.86, 1.88, 0.82), Color("e8ecee"), 0.05)
			for k in 5:
				m.look(0.5, 0.1).box(Vector3(0, 0.32 + k * 0.28, 0.362), Vector3(0.72, 0.24, 0.01), Color("cfd6da"), 0.006)
			m.look(0.35, 0.0, 1.3).box(Vector3(0, 1.72, 0.364), Vector3(0.5, 0.035, 0.006), Color("62d684"), 0.0)
			m.look(0.6).rod(Vector3(0.25, 1.88, -0.25), Vector3(0.25, 2.5, -0.25), 0.03, YELLOW, 8)
		"megabatt":
			m.look(0.85).box(Vector3(0, 0.08, 0), Vector3(3.9, 0.16, 1.9), Color("9a9fa3"), 0.02)
			m.look(0.45, 0.2).box(Vector3(0, 1.4, 0), Vector3(3.7, 2.44, 1.66), Color("eceff0"), 0.03)
			for k in 4:
				var x := -1.38 + k * 0.92
				m.look(0.5, 0.15).box(Vector3(x, 1.35, 0.835), Vector3(0.86, 2.2, 0.02), Color("dfe4e6"), 0.01)
				_slots(m, Vector3(x, 2.0, 0.848), 0.6, 0.5, 6, Color("5b6770"))
				m.look(0.3, 0.8).box(Vector3(x + 0.32, 1.2, 0.86), Vector3(0.03, 0.2, 0.03), Kit.STEEL, 0.004)
				_led(m, Vector3(x, 0.55, 0.848), Color("62d684"), 0.3, 0.05)
			m.look(0.5).box(Vector3(-1.38, 1.35, 0.848), Vector3(0.22, 0.22, 0.004), YELLOW, 0.0)
			for x in [-0.9, 0.9]:
				_fan(m, Vector3(x, 2.62, 0), 0.5, true)
		"substation":
			m.look(0.95).box(Vector3(0, 0.05, 0), Vector3(5.9, 0.1, 3.9), Color("a7a49b"), 0.01)
			var green := Color("768a7e")
			for x in [-1.5, 1.2]:
				m.look(0.55, 0.25).box(Vector3(x, 1.15, -0.1), Vector3(1.5, 1.7, 1.3), green, 0.04)
				for k in 8:
					for z in [-0.93, 0.73]:
						m.box(Vector3(x - 0.63 + k * 0.18, 1.05, z), Vector3(0.05, 1.4, 0.34), green.darkened(0.12), 0.006)
				m.look(0.4, 0.5).cylinder(Vector3(x, 2.0, -0.45), 0.24, 0.9, green.lightened(0.08), 14)
				for k in 3:
					var at := Vector3(x - 0.45 + k * 0.45, 2.0, 0.25)
					for q in 5:
						m.look(0.3).cylinder(at + Vector3(0, q * 0.11, 0), 0.1 - q * 0.007, 0.07, Color("8a4a34"), 12)
					m.look(0.35, 0.8).rod(at + Vector3(0, 0.5, 0), Vector3(at.x, 3.9, 1.45), 0.018, Color("c0c6ca"), 5)
			m.look(0.4, 0.6) # the gantry
			for x in [-2.7, 0.0, 2.7]:
				m.rod(Vector3(x, 0.1, 1.5), Vector3(x, 4.2, 1.5), 0.07, Color("9ba5ac"), 8)
			m.box(Vector3(0, 4.05, 1.5), Vector3(5.6, 0.12, 0.12), Color("9ba5ac"), 0.01)
			for s in [[Vector3(0, 0, 1.92), Vector3(5.9, 1.7, 0.02)], [Vector3(0, 0, -1.92), Vector3(5.9, 1.7, 0.02)], [Vector3(-2.93, 0, 0), Vector3(0.02, 1.7, 3.86)], [Vector3(2.93, 0, 0), Vector3(0.02, 1.7, 3.86)]]: # a fence
				var wide: float = maxf(s[1].x, s[1].z)
				for k in int(wide / 0.32) + 1:
					var step := Vector3(1, 0, 0) if s[1].x > 1.0 else Vector3(0, 0, 1)
					m.look(0.5, 0.5).rod(s[0] + step * (-wide / 2.0 + k * wide / int(wide / 0.32)) + Vector3(0, 0.1, 0), s[0] + step * (-wide / 2.0 + k * wide / int(wide / 0.32)) + Vector3(0, 1.75, 0), 0.014, Color("7a858d"), 4)
				m.box(s[0] + Vector3(0, 1.72, 0), Vector3(maxf(0.04, s[1].x), 0.04, maxf(0.04, s[1].z)), Color("7a858d"), 0.0)
			m.look(0.6).box(Vector3(0, 1.1, 1.94), Vector3(0.4, 0.4, 0.02), YELLOW, 0.0)
		"solar":
			_panels(m, Color("22407a"), Color("aab2b9"))
		"solar_2":
			_panels(m, Color("18305c"), Color("c2c8cd"))
		"solar_3":
			_panels(m, Color("10151d"), Color("22272d"))
		"solar_4":
			_panels(m, Color("2a1640"), Color("22272d"))
		"field": # three long tables of panels
			for z in [-2.0, 0.0, 2.0]:
				for k in 8:
					_panel(m, Vector3(-4.2 + k * 1.2, 1.0, z), 1.16, 1.7, 0.5, CELL, Color("b4bcc2"), 6, 4)
				m.look(0.4, 0.6)
				for k in 5:
					m.rod(Vector3(-4.4 + k * 2.2, 0, z), Vector3(-4.4 + k * 2.2, 0.95, z), 0.05, Kit.STEEL, 8)
				m.box(Vector3(0, 0.93, z), Vector3(9.6, 0.07, 0.07), Kit.STEEL, 0.008)
		"mill":
			m.look(0.9).cylinder(Vector3.ZERO, 0.62, 0.12, Color("a3a7aa"), 20)
			m.look(0.45, 0.2).rod(Vector3(0, 0.1, 0), Vector3(0, 6.0, 0), 0.13, Color("e4e8ea"), 14, 0.075)
			m.look(0.4, 0.1).box(Vector3(0, 6.1, 0.05), Vector3(0.24, 0.26, 0.62), Color("e4e8ea"), 0.06)
			m.look(0.5).box(Vector3(0, 6.2, -0.55), Vector3(0.03, 0.44, 0.5), Kit.ORANGE, 0.01)
		"mill_2":
			m.look(0.9).cylinder(Vector3.ZERO, 2.1, 0.22, Color("a3a7aa"), 28)
			m.look(0.45, 0.1).rod(Vector3(0, 0.2, 0), Vector3(0, 16.8, 0), 0.62, Color("eef1f2"), 24, 0.36)
			m.look(0.45, 0.1).box(Vector3(0, 17.0, -0.3), Vector3(0.95, 1.0, 2.6), Color("eef1f2"), 0.16)
			m.look(0.6).box(Vector3(0, 0.98, 0.6), Vector3(0.5, 1.5, 0.08), Color("8f979e"), 0.02)
			m.look(0.3, 0.0, 1.6).box(Vector3(0, 17.55, -1.1), Vector3(0.16, 0.12, 0.16), Color("ff4a3a"), 0.02)
		"reactor":
			m.look(0.95).box(Vector3(0, 0.06, 0), Vector3(11.8, 0.12, 7.8), Color("a9a79f"), 0.01)
			m.look(0.8).cylinder(Vector3(-2.7, 0.1, -0.4), 2.7, 3.6, Color("d9dcdc"), 36)
			var dome := []
			for k in 9:
				dome.append(Vector2(cos(PI / 2.0 * k / 8.0) * 2.7, sin(PI / 2.0 * k / 8.0) * 1.9))
			m.turn(Vector3(-2.7, 3.7, -0.4), dome, Color("e6e9e9"), 36)
			m.look(0.6).cylinder(Vector3(-2.7, 2.7, -0.4), 2.74, 0.22, Kit.ORANGE, 36)
			m.look(0.7).box(Vector3(2.6, 1.6, -1.2), Vector3(5.6, 3.0, 3.6), Color("bcc6cc"), 0.05)
			for k in 7:
				m.look(0.2, 0.3, 0.12).box(Vector3(0.3 + k * 0.76, 2.2, 0.605), Vector3(0.52, 0.7, 0.02), Color("6fa3bd"), 0.0)
			m.look(0.7).box(Vector3(2.6, 3.15, -1.2), Vector3(5.8, 0.16, 3.8), Color("6b757d"), 0.02)
			m.look(0.4, 0.4)
			for z in [-1.0, -0.2]:
				m.rod(Vector3(-0.6, 1.4, z), Vector3(0.0, 1.4, z), 0.22, COLD if z < -0.5 else HOT, 14)
			for k in 3: # air coolers
				m.look(0.6, 0.2).box(Vector3(0.9 + k * 1.9, 0.85, 2.5), Vector3(1.6, 1.5, 1.5), PALE, 0.04)
				_fan(m, Vector3(0.9 + k * 1.9, 1.6, 2.5), 0.62, true)
			m.look(0.5).box(Vector3(-2.7, 1.5, 2.32), Vector3(0.9, 0.9, 0.06), YELLOW, 0.02)
			for k in 3: # the sign for radiation
				m.at = Transform3D(Basis(Vector3(0, 0, 1), TAU * k / 3.0), Vector3(-2.7, 1.5, 2.352))
				m.look(0.6).quad([Vector3(-0.045, 0.09, 0), Vector3(0.045, 0.09, 0), Vector3(0.18, 0.34, 0), Vector3(-0.18, 0.34, 0)], [Vector3(0, 0, 1)], Color("1c2025"))
			m.at = Transform3D.IDENTITY
			m.look(0.6).ball(Vector3(-2.7, 1.5, 2.35), Vector3(0.06, 0.06, 0.012), Color("1c2025"), 12)
		"fusion":
			m.look(0.95).box(Vector3(0, 0.06, 0), Vector3(15.8, 0.12, 11.8), Color("a9a79f"), 0.01)
			var ring := []
			for k in 17:
				ring.append(Vector2(3.6 + cos(TAU * k / 16.0) * 1.25, sin(TAU * k / 16.0) * 1.25))
			m.look(0.35, 0.4).turn(Vector3(-2.6, 2.3, 0), ring, Color("c8d0d8"), 48)
			m.look(0.2, 0.0, 2.6).cylinder(Vector3(-2.6, 3.4, 0), 3.75, 0.2, Color("e58cff"), 48)
			m.look(0.5, 0.4).cylinder(Vector3(-2.6, 3.42, 0), 3.45, 0.2, Color("59626c"), 48)
			for k in 14: # magnets around the ring
				var a := TAU * k / 14.0
				m.at = Transform3D(Basis(Vector3.UP, -a), Vector3(-2.6 + cos(a) * 3.6, 2.3, sin(a) * 3.6))
				m.look(0.4, 0.3).box(Vector3.ZERO, Vector3(3.1, 3.1, 0.42), Color("e67a2e") if k % 2 else Color("b9572a"), 0.1)
			m.at = Transform3D.IDENTITY
			m.look(0.5, 0.4).cylinder(Vector3(-2.6, 0.1, 0), 1.0, 5.4, Color("8f99a4"), 24)
			m.look(0.6).cylinder(Vector3(-2.6, 0.1, 0), 4.9, 0.7, Color("7a828b"), 40)
			m.look(0.7).box(Vector3(5.1, 1.9, -1.6), Vector3(4.8, 3.6, 7.6), Color("dfe4e8"), 0.06)
			m.look(0.7).box(Vector3(5.1, 3.76, -1.6), Vector3(5.0, 0.16, 7.8), Color("6b757d"), 0.02)
			for k in 6:
				m.look(0.2, 0.3, 0.2).box(Vector3(3.2 + k * 0.76, 2.5, 2.21), Vector3(0.52, 0.8, 0.02), Color("8fd0ea"), 0.0)
			m.look(0.4, 0.4)
			for z in [-1.4, 0.0, 1.4]:
				m.rod(Vector3(1.2, 2.3, z), Vector3(2.8, 2.3, z), 0.2, COLD if z < 0.0 else HOT, 14)
			for k in 3:
				m.look(0.6, 0.2).box(Vector3(3.6 + k * 1.55, 0.85, 4.2), Vector3(1.35, 1.5, 1.5), PALE, 0.04)
				_fan(m, Vector3(3.6 + k * 1.55, 1.6, 4.2), 0.55, true)
		"quantum":
			var gold := Color("d9a441")
			m.look(0.5, 0.3).box(Vector3(0, 0.12, 0), Vector3(1.7, 0.24, 1.7), CASE, 0.04)
			for x in [-0.74, 0.74]:
				for z in [-0.74, 0.74]:
					m.look(0.35, 0.6).rod(Vector3(x, 0.2, z), Vector3(x, 2.75, z), 0.045, Color("c9d0d6"), 8)
			m.look(0.4, 0.4).box(Vector3(0, 2.76, 0), Vector3(1.7, 0.14, 1.7), Color("e4e8ec"), 0.03)
			var y := 2.68
			for tier in [[0.62, 0.26], [0.54, 0.36], [0.45, 0.36], [0.35, 0.34], [0.24, 0.3]]: # plates that hang one under the other
				y -= tier[1]
				m.look(0.22, 0.9).cylinder(Vector3(0, y, 0), tier[0], 0.055, gold, 32)
				for k in 8:
					var a := TAU * k / 8.0
					m.look(0.25, 0.9).rod(Vector3(cos(a) * tier[0] * 0.8, y, sin(a) * tier[0] * 0.8), Vector3(cos(a) * tier[0] * 0.8, y + tier[1], sin(a) * tier[0] * 0.8), 0.014, gold.lightened(0.15), 6)
				for k in 5:
					var a: float = TAU * k / 5.0 + tier[0]
					m.look(0.3, 0.7).rod(Vector3(cos(a) * tier[0] * 0.4, y, sin(a) * tier[0] * 0.4), Vector3(cos(a + 0.5) * tier[0] * 0.55, y + tier[1], sin(a + 0.5) * tier[0] * 0.55), 0.01, Color("c4603a"), 5)
			m.look(0.2, 0.5, 0.0).cylinder(Vector3(0, y - 0.32, 0), 0.12, 0.3, Color("c9d0d6"), 20)
			m.look(0.2, 0.0, 2.4).cylinder(Vector3(0, y - 0.36, 0), 0.125, 0.05, Color("7fe0ff"), 20)
			m.look(0.4, 0.1).box(Vector3(0.62, 0.75, 0.86), Vector3(0.4, 1.0, 0.1), CASE, 0.02)
			m.look(0.2, 0.0, 1.0).box(Vector3(0.62, 1.0, 0.915), Vector3(0.3, 0.3, 0.01), Color("5fd0e8"), 0.0)
		"gas":
			m.look(0.5, 0.3).box(Vector3(0, 0.06, -0.1), Vector3(0.86, 0.12, 0.6), CASE, 0.01)
			for x in [-0.27, 0.0, 0.27]:
				m.look(0.35, 0.2).cylinder(Vector3(x, 0.12, -0.1), 0.125, 1.3, Kit.RED, 18)
				m.ball(Vector3(x, 1.42, -0.1), Vector3(0.12, 0.1, 0.12), Kit.RED)
				m.look(0.3, 0.8).cylinder(Vector3(x, 1.48, -0.1), 0.035, 0.12, Color("c78b4a"), 10)
			m.look(0.4, 0.6).rod(Vector3(-0.3, 1.62, -0.1), Vector3(0.3, 1.62, -0.1), 0.028, Color("b9c0c6"), 8)
			m.rod(Vector3(0.3, 1.62, -0.1), Vector3(0.3, 2.55, -0.1), 0.028, Color("b9c0c6"), 8)
			m.look(0.6).box(Vector3(0, 0.85, 0.03), Vector3(0.18, 0.24, 0.01), Color("f3efe4"), 0.0)
		"schooldesk":
			m.look(0.5).box(Vector3(0, 0.735, -0.42), Vector3(2.85, 0.04, 0.72), Kit.OAK, 0.012)
			m.look(0.4, 0.6)
			for x in [-1.36, 0.0, 1.36]:
				for z in [-0.7, -0.14]:
					m.rod(Vector3(x, 0, z), Vector3(x, 0.72, z), 0.02, Kit.DARK, 6)
			for k in 3:
				var x := -0.8 + k * 0.8
				m.look(0.4, 0.4).box(Vector3(x, 0.765, -0.4), Vector3(0.34, 0.015, 0.24), Color("3a424c"), 0.006) # a laptop
				var keep := m.at
				m.at = keep * Transform3D(Basis(Vector3.RIGHT, -0.3), Vector3(x, 0.87, -0.545))
				m.box(Vector3.ZERO, Vector3(0.34, 0.22, 0.012), Color("3a424c"), 0.006)
				Kit._screen(m, Vector3(0, 0, 0.008), 0.31, 0.19, true)
				m.at = keep
				Kit._chair(m, Vector3(x, 0, 0.32), PI, [Kit.TEAL, Kit.ORANGE, Color("4a6fa5")][k], false)
		"lectern":
			m.look(0.5).box(Vector3(0.1, 1.6, -0.46), Vector3(2.3, 1.36, 0.05), Color("1a1f25"), 0.014)
			Kit._screen(m, Vector3(0.1, 1.6, -0.43), 2.18, 1.24, true)
			m.look(0.5).box(Vector3(-1.22, 0.55, 0.02), Vector3(0.44, 1.1, 0.34), Kit.WOOD, 0.02)
			m.look(0.45).box(Vector3(-1.22, 1.12, 0.02), Vector3(0.52, 0.04, 0.42), Kit.OAK, 0.01)
			m.look(0.4, 0.7).rod(Vector3(-1.22, 1.13, -0.1), Vector3(-1.22, 1.34, 0.02), 0.008, Kit.DARK, 6)
		"treadmill":
			m.look(0.5, 0.2).box(Vector3(0, 0.12, 0.12), Vector3(0.78, 0.18, 1.6), Color("2b3038"), 0.03)
			m.look(0.9).box(Vector3(0, 0.215, 0.15), Vector3(0.5, 0.012, 1.45), Color("15181c"), 0.0)
			m.look(0.4, 0.6)
			for x in [-0.36, 0.36]:
				m.rod(Vector3(x, 0.2, -0.5), Vector3(x, 1.2, -0.72), 0.03, Kit.STEEL, 8)
				m.rod(Vector3(x, 1.02, -0.68), Vector3(x, 0.98, -0.1), 0.024, Kit.DARK, 8)
			m.look(0.45).box(Vector3(0, 1.24, -0.74), Vector3(0.78, 0.3, 0.08), CASE, 0.02)
			m.look(0.3, 0.0, 1.1).box(Vector3(0, 1.26, -0.698), Vector3(0.42, 0.18, 0.004), Color("62c8ff"), 0.0)
		"pingpong":
			m.look(0.45).box(Vector3(0, 0.75, 0), Vector3(2.74, 0.035, 1.52), Color("1f6a58"), 0.006)
			for z in [-0.75, 0.0, 0.75]:
				m.look(0.6).box(Vector3(0, 0.7685, z), Vector3(2.74, 0.002, 0.02), Color("f3f5f5"), 0.0)
			for x in [-1.36, 1.36]:
				m.box(Vector3(x, 0.7685, 0), Vector3(0.02, 0.002, 1.52), Color("f3f5f5"), 0.0)
			m.look(0.8).box(Vector3(0, 0.845, 0), Vector3(0.012, 0.15, 1.7), Color("e8ecee"), 0.0)
			m.look(0.4, 0.6)
			for x in [-1.0, 1.0]:
				for z in [-0.6, 0.6]:
					m.rod(Vector3(x, 0, z), Vector3(x, 0.74, z), 0.028, Kit.DARK, 8)
			for s in [[-0.9, 0.3], [0.8, -0.25]]:
				m.look(0.6).cylinder(Vector3(s[0], 0.768, s[1]), 0.08, 0.015, Kit.RED, 14)
				m.box(Vector3(s[0] + 0.11, 0.776, s[1]), Vector3(0.1, 0.014, 0.028), Kit.WOOD, 0.004)
			m.look(0.5).ball(Vector3(0.35, 0.79, 0.2), Vector3.ONE * 0.02, Color("ffb066"), 8)
		"arcade":
			m.look(0.45).box(Vector3(0, 0.5, -0.1), Vector3(0.72, 1.0, 0.7), Color("5a2d82"), 0.02)
			m.box(Vector3(0, 1.4, -0.22), Vector3(0.72, 0.86, 0.46), Color("5a2d82"), 0.02)
			Kit._screen(m, Vector3(0, 1.38, 0.014), 0.56, 0.44, true)
			m.look(0.35, 0.0, 1.1).box(Vector3(0, 1.74, 0.016), Vector3(0.6, 0.13, 0.01), Kit.ORANGE, 0.0)
			m.look(0.4).box(Vector3(0, 1.02, 0.14), Vector3(0.68, 0.06, 0.32), Color("1c2025"), 0.01)
			m.rod(Vector3(-0.18, 1.05, 0.16), Vector3(-0.18, 1.14, 0.16), 0.01, Kit.STEEL, 6)
			m.ball(Vector3(-0.18, 1.16, 0.16), Vector3.ONE * 0.026, Kit.RED, 8)
			for k in 4:
				m.look(0.35, 0.0, 0.6).cylinder(Vector3(0.05 + (k % 2) * 0.1, 1.05, 0.11 + (k / 2) * 0.09), 0.025, 0.014, [YELLOW, Color("62d684"), Color("4db7ff"), Kit.RED][k], 10)
			m.look(0.5).box(Vector3(0, 0.45, 0.255), Vector3(0.3, 0.34, 0.01), Color("31184a"), 0.004)
		"aquarium":
			m.look(0.5).box(Vector3(0, 0.36, -0.12), Vector3(1.7, 0.72, 0.56), Kit.WOOD.darkened(0.25), 0.02)
			m.look(0.15, 0.0, 0.35).box(Vector3(0, 1.02, -0.12), Vector3(1.56, 0.56, 0.44), Color("2f8fb0"), 0.01)
			m.look(0.9).box(Vector3(0, 0.765, -0.12), Vector3(1.6, 0.07, 0.48), Color("d9c79a"), 0.01)
			for k in 6: # weeds and fish close to the glass
				m.look(0.7).rod(Vector3(-0.68 + k * 0.27, 0.8, 0.105), Vector3(-0.66 + k * 0.27, 0.95 + (k % 3) * 0.09, 0.105), 0.016, Kit.LEAF_2, 5, 0.004)
			for k in 7:
				var at := Vector3(-0.6 + k * 0.2, 0.92 + ((k * 5) % 4) * 0.09, 0.106)
				var c: Color = [Kit.ORANGE, YELLOW, Color("f3f5f5")][k % 3]
				m.look(0.4, 0.0, 0.35).ball(at, Vector3(0.055, 0.028, 0.012), c, 8)
				m.box(at + Vector3(0.06 if k % 2 else -0.06, 0, 0), Vector3(0.03, 0.045, 0.006), c, 0.0)
			m.on("glass").quad([Vector3(-0.8, 0.74, 0.125), Vector3(0.8, 0.74, 0.125), Vector3(0.8, 1.34, 0.125), Vector3(-0.8, 1.34, 0.125)], [Vector3(0, 0, 1)], Color.WHITE)
			m.on("solid").look(0.5).box(Vector3(0, 1.36, -0.12), Vector3(1.66, 0.09, 0.54), Color("22272d"), 0.015)
		"garden":
			m.look(0.95).box(Vector3(0, 0.02, 0), Vector3(1.9, 0.04, 1.9), Color("b9ad94"), 0.01)
			m.look(0.7)
			for k in 4:
				m.box(Vector3(0, 0.45, 0.34 + k * 0.1), Vector3(1.5, 0.03, 0.085), Kit.WOOD, 0.006)
			for k in 3:
				m.box(Vector3(0, 0.6 + k * 0.12, 0.27), Vector3(1.5, 0.09, 0.03), Kit.WOOD, 0.006)
			m.look(0.5, 0.5)
			for x in [-0.6, 0.6]:
				m.box(Vector3(x, 0.22, 0.48), Vector3(0.05, 0.44, 0.4), Kit.DARK, 0.008)
				m.box(Vector3(x, 0.62, 0.25), Vector3(0.05, 0.44, 0.03), Kit.DARK, 0.006)
			m.look(0.85).turn(Vector3(-0.5, 0, -0.5), [Vector2(0, 0), Vector2(0.34, 0), Vector2(0.4, 0.42), Vector2(0.34, 0.42), Vector2(0.33, 0.36), Vector2(0, 0.36)], Kit.POT, 18)
			m.look(0.8).rod(Vector3(-0.5, 0.3, -0.5), Vector3(-0.46, 1.7, -0.5), 0.05, Color("7a5a3e"), 8, 0.035)
			for k in 6:
				m.look(0.75).ball(Vector3(-0.46 + cos(k * 1.1) * 0.3, 1.8 + (k % 3) * 0.2, -0.5 + sin(k * 1.1) * 0.3), Vector3.ONE * (0.36 + (k % 2) * 0.06), Kit.LEAF.lerp(Kit.LEAF_2, k / 6.0), 10)
			for k in 5:
				m.look(0.6).ball(Vector3(0.3 + (k % 3) * 0.2, 0.12, -0.7 + (k / 3) * 0.2), Vector3.ONE * 0.09, [Kit.RED, YELLOW, Color("e6e0f0")][k % 3], 8)
