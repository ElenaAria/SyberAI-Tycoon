class_name Mold
extends RefCounted
## Builds the game's 3D parts from boxes with rounded edges, cylinders and
## turned shapes. Every vertex carries its colour, how rough, metallic and
## bright it is, so one material draws all furniture.

var parts := {} # surface name -> arrays
var at := Transform3D.IDENTITY
var rough := 0.7
var metal := 0.0
var glow := 0.0
var bone := 0.0 # which limb of a person; for furniture what it is made of, which box() finds out itself
var body := false # a person or something else whose parts move: nothing here is wood or cloth
var _now := "solid"

func on(surface: String) -> Mold:
	_now = surface
	return self

func look(rough_: float, metal_ := 0.0, glow_ := 0.0) -> Mold:
	rough = rough_
	metal = metal_
	glow = glow_
	return self

func _arrays() -> Dictionary:
	if not parts.has(_now):
		parts[_now] = {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "u": PackedVector2Array(), "w": PackedVector2Array(), "i": PackedInt32Array()}
	return parts[_now]

func vertex(p: Vector3, n: Vector3, c: Color, uv := Vector2(-1, 0)) -> int:
	var a := _arrays()
	a.v.append(at * p)
	a.n.append((at.basis * n).normalized())
	a.c.append(c)
	a.u.append(uv if uv.x >= 0.0 else Vector2(rough, metal))
	a.w.append(Vector2(glow, bone))
	return a.v.size() - 1

## Points in any order around the triangle: it always faces the way its normals do.
func tri(a: int, b: int, c: int) -> void:
	var s := _arrays()
	var face: Vector3 = (s.v[b] - s.v[a]).cross(s.v[c] - s.v[a])
	if face.dot(s.n[a] + s.n[b] + s.n[c]) > 0.0:
		s.i.append_array([a, c, b])
	else:
		s.i.append_array([a, b, c])

func quad(p: Array, n: Array, c: Color, uv: Array = []) -> void:
	var k := []
	for i in 4:
		k.append(vertex(p[i], n[i] if n.size() == 4 else n[0], c, uv[i] if uv else Vector2(-1, 0)))
	tri(k[0], k[1], k[2])
	tri(k[0], k[2], k[3])

## What something of this colour and roughness is made of: see Mats.solid(). way: the direction it is long in.
func _stuff(c: Color, way: Vector3) -> float:
	if body or glow > 0.0 or _now != "solid":
		return 0.0
	if metal >= 0.4:
		return 5.0 if rough > 0.24 else 0.0
	if metal > 0.1:
		return 0.0
	if c.h > 0.03 and c.h < 0.115 and c.s > 0.26 and c.s < 0.68 and rough < 0.9 and c.v > 0.2 and c.v < 0.9:
		var w := (at.basis * way).abs()
		return 1.0 if w.x >= w.y and w.x >= w.z else (2.0 if w.y >= w.z else 3.0)
	return 4.0 if rough >= 0.92 else 0.0

## A box around its centre. round: how far the edges are rounded off.
func box(center: Vector3, size: Vector3, c: Color, round_ := 0.012) -> Mold:
	var was := bone
	if not body and maxf(size.x, maxf(size.y, size.z)) < 4.5: # no house is one piece of wood
		bone = _stuff(c, Vector3.RIGHT if size.x >= size.y and size.x >= size.z else (Vector3.UP if size.y >= size.z else Vector3.BACK))
	_box(center, size, c, round_)
	bone = was
	return self

func _box(center: Vector3, size: Vector3, c: Color, round_: float) -> void:
	var h := size / 2.0
	var b: float = minf(round_, minf(h.x, minf(h.y, h.z)) * 0.95)
	for a in 3:
		var u := (a + 1) % 3
		var v := (a + 2) % 3
		for s in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[a] = s
			var p := []
			for q in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
				var x := Vector3.ZERO
				x[a] = s * h[a]
				x[u] = q[0] * (h[u] - b)
				x[v] = q[1] * (h[v] - b)
				p.append(center + x)
			quad(p, [n], c)
			if b <= 0.0:
				continue
			for t in [-1.0, 1.0]: # the rounded edge between this side and the next
				var m := Vector3.ZERO
				m[u] = t
				var e := []
				for q in [[0, -1], [0, 1], [1, 1], [1, -1]]:
					var x := Vector3.ZERO
					x[a] = s * (h[a] if q[0] == 0 else h[a] - b)
					x[u] = t * (h[u] - b if q[0] == 0 else h[u])
					x[v] = q[1] * (h[v] - b)
					e.append(center + x)
				quad(e, [n, n, m, m], c)
	if b > 0.0:
		for sx in [-1.0, 1.0]:
			for sy in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					var s := Vector3(sx, sy, sz)
					var i := vertex(center + Vector3(sx * h.x, sy * (h.y - b), sz * (h.z - b)), Vector3(sx, 0, 0), c)
					var j := vertex(center + Vector3(sx * (h.x - b), sy * h.y, sz * (h.z - b)), Vector3(0, sy, 0), c)
					var k := vertex(center + Vector3(sx * (h.x - b), sy * (h.y - b), sz * h.z), Vector3(0, 0, sz), c)
					tri(i, j, k)

## A round shape turned around the vertical axis: points are (radius, height) from bottom to top.
func turn(base: Vector3, points: Array, c: Color, steps := 14, soft := true) -> Mold:
	var was := bone
	if not body:
		bone = _stuff(c, Vector3.UP)
	for i in range(1, points.size()):
		var a: Vector2 = points[i - 1]
		var b: Vector2 = points[i]
		var slope := Vector2(b.y - a.y, a.x - b.x).normalized()
		var before := slope
		var after := slope
		if soft and i > 1:
			var q: Vector2 = points[i - 2]
			var s := Vector2(a.y - q.y, q.x - a.x).normalized()
			if s.dot(slope) > 0.5:
				before = (s + slope).normalized()
		if soft and i < points.size() - 1:
			var q: Vector2 = points[i + 1]
			var s := Vector2(q.y - b.y, b.x - q.x).normalized()
			if s.dot(slope) > 0.5:
				after = (s + slope).normalized()
		for k in steps:
			var p := []
			var n := []
			for z in [[k, a, before], [k + 1, a, before], [k + 1, b, after], [k, b, after]]:
				var t: float = TAU * z[0] / steps
				p.append(base + Vector3(cos(t) * z[1].x, z[1].y, sin(t) * z[1].x))
				n.append(Vector3(cos(t) * z[2].x, z[2].y, sin(t) * z[2].x))
			quad(p, n, c)
	bone = was
	return self

## A smooth body through rings from bottom to top: [middle, half width, half depth, and if wanted how much
## it follows the next joint (see Mats.person()), how square it is (2 round, 4 nearly a box)].
func loft(rings: Array, c: Color, steps := 16) -> Mold:
	var was := [bone, glow]
	if not body:
		bone = _stuff(c, Vector3.UP)
	var p := []
	for q in rings:
		var line := PackedVector3Array()
		var flat: float = 2.0 / (q[4] if q.size() > 4 else 2.0)
		for k in steps:
			var a := TAU * k / steps
			line.append(q[0] + Vector3(signf(cos(a)) * pow(absf(cos(a)), flat) * q[1], 0, signf(sin(a)) * pow(absf(sin(a)), flat) * q[2]))
		p.append(line)
	var first := []
	for i in rings.size():
		var line := []
		for k in steps:
			var round_: Vector3 = p[i][(k + 1) % steps] - p[i][(k + steps - 1) % steps]
			var up: Vector3 = p[mini(i + 1, rings.size() - 1)][k] - p[maxi(i - 1, 0)][k]
			var n := up.cross(round_)
			if n.length_squared() < 1e-12: # the tip
				n = Vector3.DOWN if i == 0 else Vector3.UP
			if body:
				glow = rings[i][3] if rings[i].size() > 3 else 0.0
			line.append(vertex(p[i][k], n.normalized(), c))
		first.append(line)
	for i in range(1, rings.size()):
		for k in steps:
			var o := (k + 1) % steps
			tri(first[i - 1][k], first[i - 1][o], first[i][o])
			tri(first[i - 1][k], first[i][o], first[i][k])
	bone = was[0]
	glow = was[1]
	return self

## One leaf from its stalk to its tip, bent by its own weight. Its colour runs from c to tip.
func leaf(from: Vector3, way: Vector3, long: float, wide: float, droop: float, c: Color, tip: Color, parts_ := 5) -> Mold:
	var keep := [_now, glow]
	on("leaf")
	glow = 0.0
	way = way.normalized()
	var side := way.cross(Vector3.UP)
	side = (side if side.length() > 0.05 else Vector3.RIGHT).normalized()
	var last := []
	var at_ := from
	for i in parts_ + 1:
		var t := float(i) / parts_
		var w := wide * (sin(PI * pow(t, 0.75)) * 0.5 + 0.015)
		var n := side.cross(way).normalized()
		if n.y < 0.0:
			n = -n
		var tone := c.lerp(tip, t)
		var row := [vertex(at_ - side * w + n * w * 0.3, (n - side * 0.45).normalized(), tone), vertex(at_, n, tone.darkened(0.14)), vertex(at_ + side * w + n * w * 0.3, (n + side * 0.45).normalized(), tone)]
		if last:
			for k in 2:
				tri(last[k], last[k + 1], row[k + 1])
				tri(last[k], row[k + 1], row[k])
		last = row
		way = (way + Vector3.DOWN * droop / parts_).normalized()
		at_ += way * long / parts_
	on(keep[0])
	glow = keep[1]
	return self

## A crown or a bush: cards full of leaves around a dark middle. needles: a conifer's. loose: how far it sways.
func crown(center: Vector3, r: Vector3, c: Color, cards: int, size: float, seed_: int, loose := 0.35, needles := false) -> Mold:
	var keep := [_now, glow]
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	on("leaf")
	glow = 0.0
	ball(center, r * 0.80, Color(c.darkened(0.42), 1.0 - loose * 0.6), 8)
	glow = 2.0 if needles else 1.0
	for i in cards:
		var y := 1.0 - 2.0 * (i + 0.5) / cards # even over the ball
		var a := i * 2.399963 + rng.randf() * 0.4
		var o := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
		var p := center + o * r * rng.randf_range(0.80, 1.02)
		var n := (o / r).normalized()
		var lean := (n + Vector3(rng.randf_range(-0.7, 0.7), rng.randf_range(-0.5, 0.7), rng.randf_range(-0.7, 0.7))).normalized()
		var u := lean.cross(Vector3.UP if absf(lean.y) < 0.95 else Vector3.RIGHT).normalized().rotated(lean, rng.randf() * TAU)
		var v := lean.cross(u)
		var s := size * rng.randf_range(0.8, 1.2) / 2.0
		var tone := Color(c.lightened(maxf(0.0, y) * 0.10 + rng.randf() * 0.06).darkened(maxf(0.0, -y) * 0.28), 1.0 - loose)
		quad([p - u * s - v * s, p + u * s - v * s, p + u * s + v * s, p - u * s + v * s], [n], tone, [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)])
	on(keep[0])
	glow = keep[1]
	return self

func cylinder(base: Vector3, r: float, h: float, c: Color, steps := 14, top := -1.0) -> Mold:
	var t: float = r if top < 0.0 else top
	var b: float = minf(0.012, minf(r, h) * 0.3)
	return turn(base, [Vector2(0.0, 0.0), Vector2(r - b, 0.0), Vector2(r, b), Vector2(t, h - b), Vector2(maxf(0.0, t - b), h), Vector2(0.0, h)], c, steps)

func ball(center: Vector3, r: Vector3, c: Color, steps := 12) -> Mold:
	var keep := at
	at = at * Transform3D(Basis.from_scale(r), center)
	var p := []
	for i in steps / 2 + 1:
		var a := -PI / 2.0 + PI * i / (steps / 2)
		p.append(Vector2(cos(a), sin(a)))
	turn(Vector3.ZERO, p, c, steps)
	at = keep
	return self

## A rod between two points.
func rod(a: Vector3, b: Vector3, r: float, c: Color, steps := 8, r2 := -1.0) -> Mold:
	var keep := at
	var y := (b - a).normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	at = at * Transform3D(Basis(x, y, x.cross(y)), a)
	turn(Vector3.ZERO, [Vector2(0, 0), Vector2(r, 0), Vector2(r if r2 < 0.0 else r2, a.distance_to(b)), Vector2(0, a.distance_to(b))], c, steps)
	at = keep
	return self

func move(p: Vector3, yaw := 0.0) -> Mold:
	at = Transform3D(Basis(Vector3.UP, yaw), p)
	return self

## The same with simpler versions for a greater distance, which the engine chooses itself.
func light_mesh(materials: Dictionary) -> ArrayMesh:
	var whole := mesh(materials)
	if DisplayServer.get_name() == "headless":
		return whole
	var im := ImporterMesh.from_mesh(whole)
	im.generate_lods(25.0, 60.0, [])
	return im.get_mesh()

func mesh(materials: Dictionary) -> ArrayMesh:
	var m := ArrayMesh.new()
	for k in parts:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = parts[k].v
		a[Mesh.ARRAY_NORMAL] = parts[k].n
		a[Mesh.ARRAY_COLOR] = parts[k].c
		a[Mesh.ARRAY_TEX_UV] = parts[k].u
		a[Mesh.ARRAY_TEX_UV2] = parts[k].w
		a[Mesh.ARRAY_INDEX] = parts[k].i
		if parts[k].v.is_empty():
			continue
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		m.surface_set_material(m.get_surface_count() - 1, materials[k])
	return m
