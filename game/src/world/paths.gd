class_name Paths
extends RefCounted
## Where people can walk: every free cell inside, the company's land outside,
## the pavement in front of it, and stairs and lifts between floors.
##
## A place is a Vector2: x and z in metres, with SHIFT added to x for every
## floor. So one plane holds all floors, far apart from each other.

const SHIFT := 1000.0

var graph := AStar2D.new()
var campus := {}
var map := {}
var bounds := Rect2i()
var links := {} # Vector2i(key, key) -> {a, b, into, kind}
var _wide := 0
var _area := 0

static func floor_of(p: Vector2) -> int:
	return floori((p.x + 400.0) / SHIFT)

static func cell_of(p: Vector2) -> Vector3i:
	var f := floor_of(p)
	return Vector3i(floori(p.x - f * SHIFT), f, floori(p.y))

static func place(cell: Vector3i) -> Vector2:
	return Vector2(cell.x + 0.5 + cell.y * SHIFT, cell.z + 0.5)

func _init(c: Dictionary) -> void:
	campus = c
	map = Campus.map(c)
	bounds = Campus.bounds(c).grow_individual(1, 1, 1, 3)
	_wide = bounds.size.x
	_area = bounds.get_area()
	var floors := Campus.floors(c)
	graph.reserve_space(_area * floors)
	for f in floors:
		for z in range(bounds.position.y, bounds.end.y):
			for x in range(bounds.position.x, bounds.end.x):
				var cell := Vector3i(x, f, z)
				if map.solid.has(cell) or (f > 0 and not map.room.has(cell)):
					continue
				var weight := 1.0
				if map.item.has(cell):
					weight = 3.5 # between a chair and its table
				elif not map.room.has(cell):
					weight = 1.6
				graph.add_point(_key(cell), place(cell), weight)
	for f in floors:
		for z in range(bounds.position.y, bounds.end.y):
			for x in range(bounds.position.x, bounds.end.x):
				var cell := Vector3i(x, f, z)
				var k := _key(cell)
				if not graph.has_point(k):
					continue
				var e := _step(cell, Vector3i(1, 0, 0))
				var s := _step(cell, Vector3i(0, 0, 1))
				if e: graph.connect_points(k, k + 1)
				if s: graph.connect_points(k, k + _wide)
				# diagonal steps only where no corner is in the way
				if e and s and _step(cell + Vector3i(1, 0, 0), Vector3i(0, 0, 1)) and _step(cell + Vector3i(0, 0, 1), Vector3i(1, 0, 0)):
					graph.connect_points(k, k + _wide + 1)
				if s and x > bounds.position.x and _step(cell, Vector3i(-1, 0, 0)) and _step(cell + Vector3i(-1, 0, 0), Vector3i(0, 0, 1)) and _step(cell + Vector3i(0, 0, 1), Vector3i(-1, 0, 0)):
					graph.connect_points(k, k + _wide - 1)
	for l in Campus.links(c, map):
		var a := _key(l.a)
		var b := _key(l.b)
		if graph.has_point(a) and graph.has_point(b):
			graph.connect_points(a, b)
			links[Vector2i(a, b)] = l
			links[Vector2i(b, a)] = l

func _key(cell: Vector3i) -> int:
	return cell.y * _area + (cell.z - bounds.position.y) * _wide + cell.x - bounds.position.x

func _step(a: Vector3i, d: Vector3i) -> bool:
	var b := a + d
	return b.x >= bounds.position.x and b.x < bounds.end.x and b.z < bounds.end.y and not map.solid.has(a) and not map.solid.has(b) and (a.y == 0 or map.room.has(a) and map.room.has(b)) and Campus.passes(campus, map, a, b)

## The stairs or lift between two places on different floors.
func link(from: Vector2, to: Vector2) -> Dictionary:
	return links.get(Vector2i(_key(cell_of(from)), _key(cell_of(to))), {})

## The way from one place to another, straightened where nothing is in between.
func find(from: Vector2, to: Vector2) -> PackedVector2Array:
	var a := graph.get_closest_point(from)
	var b := graph.get_closest_point(to)
	if a < 0 or b < 0:
		return PackedVector2Array()
	var raw := graph.get_point_path(a, b)
	if raw.is_empty():
		return raw
	var out := PackedVector2Array([from])
	if raw.size() > 1 and floor_of(raw[0]) != floor_of(raw[1]):
		out.append(raw[0]) # stairs begin exactly in front of them
	var at := 0
	while at < raw.size() - 1:
		var next := at + 1
		for far in range(mini(raw.size() - 1, at + 9), at + 1, -1):
			if _clear(raw[at], raw[far]):
				next = far
				break
		at = next
		out.append(raw[at])
	if raw.size() == 1:
		out.append(raw[0])
	out.append(to)
	return out

func _clear(a: Vector2, b: Vector2) -> bool:
	if floor_of(a) != floor_of(b):
		return false
	var n := ceili(a.distance_to(b) / 0.22)
	var side := (b - a).normalized().orthogonal() * 0.27
	for s in [side, -side]:
		var last := cell_of(a + s)
		for i in range(1, n + 1):
			var cell := cell_of(a.lerp(b, float(i) / n) + s)
			if cell == last:
				continue
			if map.solid.has(cell) or map.item.has(cell):
				return false
			if cell.x != last.x and cell.z != last.z:
				var mid := Vector3i(cell.x, cell.y, last.z)
				if map.solid.has(mid) or not Campus.passes(campus, map, last, mid) or not Campus.passes(campus, map, mid, cell):
					return false
			elif not Campus.passes(campus, map, last, cell):
				return false
			last = cell
	return true

## A free cell next to a place, where somebody can stand and talk.
func beside(p: Vector2, rng: RandomNumberGenerator) -> Vector2:
	var c := cell_of(p)
	var list := []
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			var cell := c + Vector3i(dx, 0, dz)
			if (dx != 0 or dz != 0) and map.room.get(cell, 0) == map.room.get(c, -1) and not map.item.has(cell) and not map.keep.has(cell):
				list.append([place(cell).distance_to(p) + rng.randf() * 0.4, place(cell)])
	list.sort_custom(func(a, b): return a[0] < b[0])
	return list[0][1] if list else Vector2.INF
