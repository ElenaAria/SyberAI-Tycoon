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
var bone := 0.0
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

## A box around its centre. round: how far the edges are rounded off.
func box(center: Vector3, size: Vector3, c: Color, round_ := 0.012) -> Mold:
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
	return self

## A round shape turned around the vertical axis: points are (radius, height) from bottom to top.
func turn(base: Vector3, points: Array, c: Color, steps := 14, soft := true) -> Mold:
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
