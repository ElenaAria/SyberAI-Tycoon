class_name Homely
extends RefCounted
## Furniture of a home. Like everything in Kit: modelled around the middle of
## its cells, with the back towards -z.

const LINEN := Color("e9e4da")
const OAK := Color("c79a69")
const DARK := Color("2b3038")
const CHINA := Color("f2f4f5")
const CHROME := Color("aeb7bf")

static func model(m: Mold, kind: String) -> bool:
	match kind:
		"bed":
			m.look(0.75).box(Vector3(0, 0.24, 0.02), Vector3(1.72, 0.24, 2.6), OAK, 0.03)
			m.box(Vector3(0, 0.62, -1.3), Vector3(1.78, 0.9, 0.09), OAK.darkened(0.12), 0.03)
			m.look(0.95).box(Vector3(0, 0.44, 0.06), Vector3(1.6, 0.2, 2.42), LINEN, 0.07)
			m.box(Vector3(0, 0.5, 0.52), Vector3(1.66, 0.2, 1.56), Color("4c7a93"), 0.08)
			m.box(Vector3(0, 0.6, -0.2), Vector3(1.66, 0.05, 0.26), LINEN, 0.02)
			for x in [-0.42, 0.42]:
				m.box(Vector3(x, 0.6, -0.92), Vector3(0.62, 0.15, 0.42), Color("f6f3ec"), 0.07)
		"wardrobe":
			m.look(0.6).box(Vector3(0, 1.05, -0.06), Vector3(1.86, 2.1, 0.62), Color("d9d2c4"), 0.015)
			for x in [-0.46, 0.46]:
				m.box(Vector3(x, 1.08, 0.26), Vector3(0.88, 1.92, 0.03), Color("e8e2d6"), 0.01)
				m.look(0.3, 0.7).box(Vector3(x * 0.16, 1.05, 0.29), Vector3(0.025, 0.3, 0.03), CHROME, 0.008)
				m.look(0.6)
		"tv":
			m.look(0.55).box(Vector3(0, 0.26, -0.12), Vector3(2.6, 0.4, 0.46), OAK.darkened(0.25), 0.02)
			for x in [-0.85, 0.0, 0.85]:
				m.box(Vector3(x, 0.26, 0.115), Vector3(0.8, 0.32, 0.02), OAK.darkened(0.08), 0.008)
			m.look(0.25, 0.3).box(Vector3(0, 1.12, -0.2), Vector3(1.86, 1.08, 0.06), Color("14181e"), 0.02)
			m.box(Vector3(0, 0.52, -0.2), Vector3(0.5, 0.12, 0.16), Color("14181e"), 0.02)
			m.look(0.2, 0.0, 0.7)
			m.box(Vector3(0, 1.13, -0.163), Vector3(1.76, 0.97, 0.01), Color("3d6f9c"), 0.0)
			m.box(Vector3(0, 0.83, -0.156), Vector3(1.76, 0.36, 0.01), Color("5a8a4e"), 0.0)
			m.box(Vector3(0.5, 1.4, -0.156), Vector3(0.2, 0.2, 0.01), Color("ffe9a0"), 0.05)
		"fireplace":
			m.look(0.85).box(Vector3(0, 0.62, -0.1), Vector3(1.8, 1.24, 0.7), Color("a5553f"), 0.02)
			for r in 7:
				m.box(Vector3(0, 0.09 + r * 0.17, 0.252), Vector3(1.8, 0.012, 0.004), Color("d9c9b8"), 0.0)
			m.box(Vector3(0, 1.28, -0.06), Vector3(1.96, 0.1, 0.82), Color("e2d8c9"), 0.02)
			m.box(Vector3(0, 2.1, -0.28), Vector3(1.0, 1.6, 0.36), Color("a5553f").darkened(0.08), 0.02)
			m.look(0.95).box(Vector3(0, 0.45, 0.24), Vector3(0.94, 0.74, 0.05), Color("15110f"), 0.03)
			m.look(0.9)
			for k in 3:
				m.rod(Vector3(-0.3, 0.16 + k * 0.07, 0.29), Vector3(0.3, 0.14 + k * 0.08, 0.27), 0.05, Color("5b3d26"), 8)
			m.look(0.4, 0.0, 2.2)
			for k in 5:
				m.rod(Vector3(-0.24 + k * 0.12, 0.24, 0.285), Vector3(-0.2 + k * 0.1, 0.42 + [0.1, 0.22, 0.3, 0.18, 0.08][k], 0.28), 0.07, Color("ff8a2a") if k % 2 else Color("ffc04a"), 8, 0.01)
		"piano":
			m.look(0.18, 0.05).box(Vector3(0, 0.66, -0.66), Vector3(1.6, 1.3, 0.42), Color("1b1c20"), 0.03)
			m.box(Vector3(0, 0.72, -0.34), Vector3(1.6, 0.16, 0.36), Color("1b1c20"), 0.02)
			for x in [-0.74, 0.74]:
				m.box(Vector3(x, 0.34, -0.2), Vector3(0.09, 0.68, 0.1), Color("1b1c20"), 0.015)
			m.look(0.3).box(Vector3(0, 0.815, -0.26), Vector3(1.42, 0.03, 0.2), Color("f7f5ef"), 0.005)
			m.look(0.3)
			for k in 20:
				if not k % 7 in [2, 6]:
					m.box(Vector3(-0.66 + k * 0.069, 0.838, -0.3), Vector3(0.034, 0.03, 0.12), Color("16171a"), 0.004)
			m.look(0.8).box(Vector3(0, 1.08, -0.42), Vector3(0.52, 0.34, 0.02), Color("f3efe4"), 0.005)
			m.look(0.8).box(Vector3(0, 0.47, 0.42), Vector3(0.72, 0.1, 0.36), Color("7a2f2b"), 0.04)
			for x in [-0.28, 0.28]:
				for z in [0.3, 0.54]:
					m.look(0.3).rod(Vector3(x, 0, z), Vector3(x, 0.44, z), 0.024, Color("1b1c20"), 8)
		"telescope":
			m.look(0.5)
			for k in 3:
				var a := TAU * k / 3.0 + 0.5
				m.rod(Vector3(cos(a) * 0.36, 0, sin(a) * 0.36), Vector3(0, 1.05, 0), 0.025, OAK.darkened(0.2), 8)
			m.look(0.25, 0.4).ball(Vector3(0, 1.1, 0), Vector3(0.07, 0.07, 0.07), Color("b8893f"), 12)
			m.rod(Vector3(0, 0.96, 0.34), Vector3(0, 1.5, -0.5), 0.06, Color("e9ecef"), 16, 0.09)
			m.rod(Vector3(0, 1.48, -0.47), Vector3(0, 1.55, -0.58), 0.105, Color("2f3a48"), 16)
			m.rod(Vector3(0, 0.92, 0.41), Vector3(0, 0.97, 0.33), 0.035, Color("2f3a48"), 12)
		"tub":
			m.look(0.15, 0.02).box(Vector3(0, 0.3, 0), Vector3(1.86, 0.56, 0.84), CHINA, 0.16)
			m.look(0.08).box(Vector3(0, 0.555, 0), Vector3(1.56, 0.04, 0.58), Color("8fc7d9"), 0.02)
			m.look(0.95)
			for k in 7:
				m.ball(Vector3(-0.5 + k * 0.17, 0.6, [-0.12, 0.1, -0.02, 0.14, -0.1, 0.05, -0.06][k]), Vector3(0.12, 0.07, 0.11), Color.WHITE, 10)
			m.look(0.2, 0.9).rod(Vector3(0.78, 0.56, -0.2), Vector3(0.78, 0.82, -0.2), 0.025, CHROME, 8)
			m.rod(Vector3(0.78, 0.82, -0.2), Vector3(0.6, 0.8, -0.2), 0.022, CHROME, 8)
		"shower":
			m.look(0.3).box(Vector3(0, 0.05, 0), Vector3(0.92, 0.1, 0.92), CHINA, 0.02)
			m.on("glass")
			m.box(Vector3(0, 1.05, 0.44), Vector3(0.9, 1.9, 0.015), Color("bfe0ea"), 0.0)
			m.on("solid").look(0.2, 0.9).rod(Vector3(0, 0.9, -0.42), Vector3(0, 2.05, -0.42), 0.018, CHROME, 8)
			m.rod(Vector3(0, 2.05, -0.42), Vector3(0, 2.05, -0.16), 0.018, CHROME, 8)
			m.rod(Vector3(0, 2.02, -0.14), Vector3(0, 2.05, -0.14), 0.12, CHROME, 16)
		"basin":
			m.look(0.6).box(Vector3(0, 0.42, -0.16), Vector3(0.78, 0.62, 0.46), OAK, 0.015)
			m.look(0.12).box(Vector3(0, 0.78, -0.13), Vector3(0.84, 0.12, 0.54), CHINA, 0.05)
			m.box(Vector3(0, 0.835, -0.08), Vector3(0.52, 0.02, 0.32), Color("d4dde2"), 0.01)
			m.look(0.2, 0.9).rod(Vector3(0, 0.84, -0.32), Vector3(0, 1.0, -0.3), 0.02, CHROME, 8)
			m.rod(Vector3(0, 1.0, -0.3), Vector3(0, 0.98, -0.16), 0.018, CHROME, 8)
			m.look(0.06, 0.6).box(Vector3(0, 1.55, -0.36), Vector3(0.66, 0.84, 0.03), Color("c3d3da"), 0.02)
		"wc":
			m.look(0.12).box(Vector3(0, 0.62, -0.32), Vector3(0.42, 0.46, 0.2), CHINA, 0.04)
			m.rod(Vector3(0, 0, 0.02), Vector3(0, 0.3, 0.06), 0.14, CHINA, 16, 0.2)
			m.ball(Vector3(0, 0.36, 0.08), Vector3(0.22, 0.09, 0.28), CHINA, 18)
			m.ball(Vector3(0, 0.42, 0.08), Vector3(0.215, 0.035, 0.27), Color("e2e7ea"), 18)
			m.look(0.2, 0.9).box(Vector3(0, 0.86, -0.32), Vector3(0.1, 0.02, 0.06), CHROME, 0.005)
		"fridge":
			m.look(0.25, 0.25).box(Vector3(0, 0.98, -0.04), Vector3(0.82, 1.94, 0.76), Color("d8dde1"), 0.04)
			m.box(Vector3(0, 1.36, 0.352), Vector3(0.78, 1.1, 0.03), Color("e4e8eb"), 0.012)
			m.box(Vector3(0, 0.43, 0.352), Vector3(0.78, 0.68, 0.03), Color("e4e8eb"), 0.012)
			m.look(0.2, 0.9)
			for y in [1.3, 0.62]:
				m.box(Vector3(-0.32, y, 0.385), Vector3(0.03, 0.36, 0.035), CHROME, 0.01)
			m.look(0.8).box(Vector3(0.12, 1.56, 0.372), Vector3(0.16, 0.2, 0.006), Color("f2d76a"), 0.0) # a shopping list
			m.box(Vector3(0.24, 1.32, 0.372), Vector3(0.14, 0.14, 0.006), Color("ef8e6b"), 0.0)
		"pool":
			m.look(0.85).box(Vector3(0, 0.05, 0), Vector3(5.9, 0.1, 3.9), Color("d9d3c6"), 0.03)
			m.look(0.06, 0.1).box(Vector3(0, 0.09, 0), Vector3(5.1, 0.05, 3.1), Color("2fa3c7"), 0.02)
			for k in 4: # light on the water
				m.look(0.04, 0.0, 0.25).box(Vector3(-1.7 + k * 1.1, 0.118, -0.9 + (k % 2) * 1.1), Vector3(0.7, 0.004, 0.07), Color("bdeeff"), 0.0)
			m.look(0.2, 0.9)
			for z in [-0.28, 0.28]:
				m.rod(Vector3(2.75, 0.08, z), Vector3(2.75, 0.72, z), 0.03, CHROME, 8)
				m.rod(Vector3(2.75, 0.72, z), Vector3(2.4, 0.66, z), 0.03, CHROME, 8)
			m.look(0.9).box(Vector3(-0.8, 0.14, 0.7), Vector3(0.7, 0.09, 0.7), Color("f08a5b"), 0.04) # something to swim on
			m.box(Vector3(-0.8, 0.17, 0.7), Vector3(0.36, 0.06, 0.36), Color("2fa3c7"), 0.02)
		"hammock":
			for x in [-1.32, 1.32]:
				m.look(0.8).rod(Vector3(x, 0, 0), Vector3(x * 0.98, 1.3, 0), 0.055, OAK.darkened(0.25), 10)
				m.rod(Vector3(x * 0.98, 1.16, 0), Vector3(x * 0.68, 0.74, 0), 0.014, Color("efe8da"), 6)
			m.look(0.95)
			for k in 9:
				var x := -0.9 + k * 0.225
				m.box(Vector3(x, 0.42 + pow(absf(x) / 0.9, 2.0) * 0.3, 0), Vector3(0.24, 0.045, 0.78), Color("d86f4c") if k % 2 else Color("f0dfc2"), 0.01)
		_:
			return false
	return true
