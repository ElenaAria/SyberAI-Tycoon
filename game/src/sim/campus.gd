class_name Campus
extends RefCounted
## The company's land and buildings: rooms, walls, openings and furniture on
## a grid. This is plain data like the rest of the world; the 3D view only
## draws it and sends commands back.
##
## A cell is Vector3i(x, floor, z). A wall stands wherever two neighbouring
## cells belong to different rooms, or one of them is outside; `walls` holds
## extra walls inside a room. An edge is Vector4i(axis, x, floor, z): axis 0
## is the side between (x, z - 1) and (x, z), axis 1 between (x - 1, z) and (x, z).
##
## The player builds on a copy (a draft). bill() compares the copy with the
## real thing, and build() pays the difference and puts it in place.

const DIRS := [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]

# ---------- looking things up ----------

static func room(c: Dictionary, id: int) -> Dictionary:
	for r in c.rooms:
		if int(r.id) == id:
			return r
	return {}

static func item(c: Dictionary, id: int) -> Dictionary:
	for i in c.items:
		if int(i.id) == id:
			return i
	return {}

static func _id(c: Dictionary) -> int:
	c.next = int(c.next) + 1
	return int(c.next) - 1

## Who has which cell: {room, item, solid, keep, shaft}. keep: cells in front of doors, stairs and lifts,
## which must stay free. shaft: openings in the floor above stairs and lifts. skip: an item to leave out.
static func map(c: Dictionary, skip := 0) -> Dictionary:
	var m := {"room": {}, "item": {}, "solid": {}, "keep": {}, "shaft": {}}
	for r in c.rooms:
		for cell in r.cells:
			m.room[cell] = int(r.id)
	for e in c.holes:
		if Build.HOLES[c.holes[e]].through:
			for cell in sides(e):
				m.keep[cell] = true
	for i in c.items:
		if int(i.id) != skip:
			_mark(m, i)
	return m

static func _mark(m: Dictionary, i: Dictionary) -> void:
	var k: Dictionary = Build.ITEMS[i.kind]
	if not k.get("flat", false):
		for cell in cells_of(i.kind, i.x, i.z, i.floor, i.rot):
			m.item[cell] = int(i.id)
	for cell in solid_of(i.kind, i.x, i.z, i.floor, i.rot):
		m.solid[cell] = int(i.id)
	if k.has("climb"):
		for cell in above(m.room, i):
			m.item[cell] = int(i.id)
			m.solid[cell] = int(i.id)
			m.shaft[cell] = int(i.id)
		for s in steps(m.room, i):
			m.keep[s.cell] = true

# ---------- from floor to floor ----------

## Cells that stairs or a lift take on the floors above: stairs one floor, a lift all floors that have a room there.
static func above(rooms: Dictionary, i: Dictionary) -> Array:
	var out := []
	var climb: String = Build.ITEMS[i.kind].get("climb", "")
	if climb == "":
		return out
	var feet := cells_of(i.kind, i.x, i.z, 0, i.rot)
	var level := int(i.floor) + 1
	while true:
		var home := 0
		var part := []
		for cell in feet:
			var at := Vector3i(cell.x, level, cell.z)
			var r: int = rooms.get(at, 0)
			if r == 0 or (home != 0 and r != home):
				return out
			home = r
			part.append(at)
		out.append_array(part)
		if climb == "stairs":
			return out
		level += 1
	return out

## Where people get on and off: [{cell, foot, column}]. foot is the cell of the stairs or lift next to it.
static func steps(rooms: Dictionary, i: Dictionary) -> Array:
	var out := []
	var climb: String = Build.ITEMS[i.kind].get("climb", "")
	if climb == "":
		return out
	var deep: float = Build.ITEMS[i.kind].size[1]
	var at := func(px: float, pz: float, level: int) -> Vector3i:
		var p := turned(i.kind, px, pz, i.rot)
		return Vector3i(int(i.x) + floori(p.x), level, int(i.z) + floori(p.y))
	var top := int(i.floor)
	for cell in above(rooms, i):
		top = maxi(top, cell.y)
	for level in range(int(i.floor), top + 1):
		var back: bool = climb == "stairs" and level > int(i.floor) # stairs end at their back
		for k in 2:
			out.append({"cell": at.call(k + 0.5, -0.5 if back else deep + 0.5, level), "foot": at.call(k + 0.5, 0.5 if back else deep - 0.5, level), "column": k})
	return out

## Can somebody stand there and get on?
static func _open_step(c: Dictionary, m: Dictionary, s: Dictionary, own := 0) -> bool:
	return m.room.has(s.cell) and m.room.get(s.cell, 0) == m.room.get(s.foot, -1) and m.solid.get(s.cell, own) == own and not c.walls.has(edge_between(s.cell, s.foot))

## Ways between floors: [{a, b, item, kind}], a below b.
static func links(c: Dictionary, m: Dictionary) -> Array:
	var out := []
	for i in c.items:
		if not Build.ITEMS[i.kind].has("climb"):
			continue
		var open := steps(m.room, i).filter(func(s): return _open_step(c, m, s))
		for a in open:
			for b in open:
				if a.column == b.column and a.cell.y < b.cell.y:
					out.append({"a": a.cell, "b": b.cell, "into": a.foot - a.cell, "item": int(i.id), "kind": i.kind})
	return out

## Edges between stairs or lifts and the cells in front of them: no wall may stand there.
static func _step_edges(c: Dictionary, m: Dictionary) -> Dictionary:
	var out := {}
	for i in c.items:
		if Build.ITEMS[i.kind].has("climb"):
			for s in steps(m.room, i):
				out[edge_between(s.cell, s.foot)] = true
	return out

static func floors(c: Dictionary) -> int:
	return c.rooms.reduce(func(n, r): return maxi(n, int(r.floor) + 1), 1)

static func sides(e: Vector4i) -> Array:
	var b := Vector3i(e.y, e.z, e.w)
	return [b - (Vector3i(0, 0, 1) if e.x == 0 else Vector3i(1, 0, 0)), b]

static func edge_between(a: Vector3i, b: Vector3i) -> Vector4i:
	if a.x == b.x:
		return Vector4i(0, a.x, a.y, maxi(a.z, b.z))
	return Vector4i(1, maxi(a.x, b.x), a.y, a.z)

static func has_wall(c: Dictionary, m: Dictionary, e: Vector4i) -> bool:
	var s := sides(e)
	return m.room.get(s[0], 0) != m.room.get(s[1], 0) or c.walls.has(e)

## Can somebody step from one cell to the next?
static func passes(c: Dictionary, m: Dictionary, a: Vector3i, b: Vector3i) -> bool:
	var e := edge_between(a, b)
	return not has_wall(c, m, e) or (c.holes.has(e) and Build.HOLES[c.holes[e]].through)

static func size_of(kind: String, rot: int) -> Vector2i:
	var s: Array = Build.ITEMS[kind].size
	return Vector2i(s[0], s[1]) if rot % 2 == 0 else Vector2i(s[1], s[0])

## A point given from the back left corner of an unturned item, on the grid.
static func turned(kind: String, px: float, pz: float, rot: int) -> Vector2:
	var s: Array = Build.ITEMS[kind].size
	match rot % 4:
		1: return Vector2(s[1] - pz, px)
		2: return Vector2(s[0] - px, s[1] - pz)
		3: return Vector2(pz, s[0] - px)
	return Vector2(px, pz)

static func cells_of(kind: String, x: int, z: int, level: int, rot: int) -> Array:
	var s := size_of(kind, rot)
	var out := []
	for dx in s.x:
		for dz in s.y:
			out.append(Vector3i(x + dx, level, z + dz))
	return out

static func solid_of(kind: String, x: int, z: int, level: int, rot: int) -> Array:
	var k: Dictionary = Build.ITEMS[kind]
	if k.get("walk", false):
		return []
	var out := []
	for i in int(k.size[0]):
		for j in int(k.size[1]):
			if k.get("ring", false):
				if i == 0 or j == 0 or i == int(k.size[0]) - 1 or j == int(k.size[1]) - 1:
					continue
			elif int(k.solid) > 0:
				if k.get("back", false): # an executive sits behind the desk, against the wall
					if j < int(k.size[1]) - int(k.solid) or j == int(k.size[1]) - 1:
						continue
				elif j >= int(k.solid):
					continue
			var p := turned(kind, i + 0.5, j + 0.5, rot)
			out.append(Vector3i(x + floori(p.x), level, z + floori(p.y)))
	return out

## Places at an item where somebody can be: [{pos, cell, turn, pose}]
static func seats(i: Dictionary) -> Array:
	var out := []
	for s in Build.ITEMS[i.kind].get("seats", []):
		var p := turned(i.kind, s[0], s[1], i.rot)
		out.append({"pos": Vector2(i.x + p.x, i.z + p.y), "cell": Vector3i(floori(i.x + p.x), i.floor, floori(i.z + p.y)), "turn": (int(s[2]) + int(i.rot)) % 4, "pose": s[3]})
	return out

static func on_land(c: Dictionary, x: int, z: int) -> bool:
	for r in c.land:
		if x >= r[0] and z >= r[1] and x < r[0] + r[2] and z < r[1] + r[3]:
			return true
	return false

## The smallest rectangle around all land the company owns: [x, z, width, depth]
static func bounds(c: Dictionary) -> Rect2i:
	var b := Rect2i(c.land[0][0], c.land[0][1], c.land[0][2], c.land[0][3])
	for r in c.land:
		b = b.merge(Rect2i(r[0], r[1], r[2], r[3]))
	return b

static func box_of(r: Dictionary) -> Rect2i:
	var b := Rect2i(r.cells[0].x, r.cells[0].z, 1, 1)
	for cell in r.cells:
		b = b.merge(Rect2i(cell.x, cell.z, 1, 1))
	return b

static func label(c: Dictionary, r: Dictionary) -> String:
	if r.name != "":
		return r.name
	if r.team != "" and C.DEPTS.has(r.team):
		return T.t(C.DEPTS[r.team].name)
	return T.t(Build.ROOMS[r.kind].name)

## Some rooms and machines belong only in a data centre, others only in the office.
static func belongs(c: Dictionary, thing: Dictionary) -> bool:
	if c.get("home", false): # the founder's own four walls
		return thing.get("at", "") == "home" or thing.get("homely", false) or thing.get("group", "") in ["rest", "decor", "garden"] and not thing.has("at") and not thing.has("face")
	return thing.get("at", "") in ["", "site" if int(c.get("site", 0)) != 0 and not c.get("office", false) else "office"]

# ---------- building commands (on a draft) ----------

## A room of any kind. Drawn over other rooms, it takes that part from them.
static func add_room(c: Dictionary, kind: String, x: int, z: int, w: int, d: int, stage := 99, level := 0, finish := true) -> String:
	if not Build.ROOMS.has(kind):
		return "Choose a kind of room."
	if not belongs(c, Build.ROOMS[kind]):
		return "That kind of room doesn't belong in this building."
	if int(Build.ROOMS[kind].stage) > stage:
		return "That kind of room opens at a later company stage."
	if w < 2 or d < 2:
		return "A room needs at least two metres on each side."
	if w * d > 1200:
		return "That's too large for one room."
	var cells := []
	for i in w:
		for j in d:
			if not on_land(c, x + i, z + j):
				return "You don't own that land."
			cells.append(Vector3i(x + i, level, z + j))
	if level > 0:
		if level >= most_floors(c, stage):
			if c.get("home", false):
				return "This home can't be any higher."
			return "Higher floors open at a later company stage." if stage < Build.FLOORS.size() - 1 else "The building can't be any higher."
		var below := {}
		for r in c.rooms:
			if int(r.floor) == level - 1:
				for cell in r.cells:
					below[cell] = true
		for cell in cells:
			if not below.has(cell - Vector3i(0, 1, 0)):
				return "An upper floor needs a room below it."
	var inside := {}
	for cell in cells:
		inside[cell] = true
	for i in c.items: # a wall must not cut stairs or a lift in two
		var climb: String = Build.ITEMS[i.kind].get("climb", "")
		if climb == "" or level < int(i.floor) or (climb == "stairs" and level > int(i.floor) + 1):
			continue
		var all := cells_of(i.kind, i.x, i.z, level, i.rot)
		var rooms := {} # as if there were rooms around it on every floor up to this one
		for up in range(int(i.floor), level + 1):
			for cell in cells_of(i.kind, i.x, i.z, up, i.rot):
				rooms[cell] = 1
		for s in steps(rooms, i):
			if s.cell.y == level:
				all.append(s.cell)
		var n := all.filter(func(cell): return inside.has(cell)).size()
		if n > 0 and n < all.size():
			return "The wall would cut off stairs or a lift."
	var allowed := func(k: String) -> bool: return not Build.ITEMS[k].has("rooms") or suits(Build.ITEMS[k], kind)
	for i in c.items:
		var n := 0
		if int(i.floor) != level:
			continue
		var all := cells_of(i.kind, i.x, i.z, i.floor, i.rot)
		for cell in all:
			n += 1 if inside.has(cell) else 0
		if n > 0 and Build.ITEMS[i.kind].get("out", false):
			return "Something stands outside there. Remove it first."
		if n > 0 and n < all.size():
			return "Furniture stands where the wall would be."
		if n > 0 and not allowed.call(i.kind):
			return "Some furniture there doesn't belong in that kind of room. Remove it first."
	var was: Dictionary = map(c).room
	for e in c.holes.keys(): # a window that would look into the new room goes
		if c.holes[e] == "window" and e.z == level:
			var s := sides(e)
			for k in 2:
				if inside.has(s[k]) and not was.has(s[k]) and was.has(s[1 - k]) and not inside.has(s[1 - k]):
					c.holes.erase(e)
	var touched := []
	for r in c.rooms.duplicate():
		if int(r.floor) != level:
			continue
		var left: Array = r.cells.filter(func(cell): return not inside.has(cell))
		if left.size() == r.cells.size():
			continue
		if left.is_empty():
			c.rooms.erase(r)
		else:
			r.cells = left
			touched.append(r)
	var fresh := {"id": _id(c), "kind": kind, "floor": level, "cells": cells, "team": "", "name": ""}
	c.rooms.append(fresh)
	for r in touched:
		_split(c, r)
	tidy(c)
	if finish:
		_finish(c, fresh)
		for r in touched: # a room that lost its door to the new one gets another
			if room(c, int(r.id)) == r:
				_finish(c, r, {}, false)
	return ""

## A new room gets a door and, on outer walls, windows. The player can change both.
static func _finish(c: Dictionary, r: Dictionary, m := {}, windows := true) -> void:
	var own := m.is_empty() # drawn by the player; ready-made offices have their entrance already
	if own:
		m = map(c)
	var by := {} # neighbour -> shared edges
	for cell in r.cells:
		for d in DIRS:
			var o: int = m.room.get(cell + d, 0)
			if o != int(r.id):
				by.get_or_add(o, []).append(edge_between(cell, cell + d))
	var door := false
	for o in by:
		for e in by[o]:
			door = door or (c.holes.has(e) and Build.HOLES[c.holes[e]].through)
	var hung := _hung(c)
	if not door:
		_door(c, m, by, by.keys().filter(func(o): return o != 0 or int(r.floor) == 0), hung)
	# a room in front of the only entrance becomes the new entrance
	if own and int(r.floor) == 0 and by.has(0) and not c.holes.keys().any(func(e): return Build.HOLES[c.holes[e]].through and sides(e).any(func(cell): return not m.room.has(cell))):
		_door(c, m, by, [0], hung)
	if own and int(r.floor) > 0:
		_climb(c, r)
	if r.kind in ["server", "store", "plant", "power"] or not by.has(0) or not windows:
		return
	for e in by[0]:
		var at: int = e.y if e.x == 0 else e.w
		if posmod(at, 3) == 1 and not c.holes.has(e) and not hung.has(e):
			var alone := true
			for step in [-1, 1]:
				alone = alone and not (c.holes.get(e + (Vector4i(0, step, 0, 0) if e.x == 0 else Vector4i(0, 0, 0, step)), "window") in ["door", "glass", "gate"])
			var corner := false
			for step in [-1, 1]:
				corner = corner or not by[0].has(e + (Vector4i(0, step, 0, 0) if e.x == 0 else Vector4i(0, 0, 0, step)))
			if alone and not corner:
				c.holes[e] = "window"

## A door in the best place of a room's walls towards one of these neighbours (0: outside).
static func _door(c: Dictionary, m: Dictionary, by: Dictionary, towards: Array, hung: Dictionary) -> void:
	var best := []
	var score := -1.0
	for o in towards:
		var kind: String = room(c, o).kind if o != 0 else "outside"
		for e in by[o]:
			if c.holes.has(e) or hung.has(e):
				continue
			var free := true
			for cell in sides(e):
				free = free and not m.solid.has(cell)
			# the middle of a long wall towards the hall is best
			var run := 0
			for step in [-2, -1, 1, 2]:
				var n: Vector4i = e + (Vector4i(0, step, 0, 0) if e.x == 0 else Vector4i(0, 0, 0, step))
				run += 1 if by[o].has(n) else 0
			var s: float = {"hall": 30.0, "outside": 6.0}.get(kind, 14.0) + run + (0.0 if free else -100.0)
			if s > score:
				score = s
				best = [e]
	if best:
		c.holes[best[0]] = "door"

## The first room upstairs gets stairs from the floor below, if there is a good place for them.
static func _climb(c: Dictionary, r: Dictionary) -> void:
	var m := map(c)
	var way := reach(c, m)
	if r.cells.any(func(cell): return way.has(cell)):
		return
	var list := []
	var mid := Vector2(box_of(r).get_center())
	for cell in r.cells:
		var home := room(c, m.room.get(cell - Vector3i(0, 1, 0), 0))
		if home.is_empty() or home.kind in ["server", "lab", "meeting", "plant", "power"]:
			continue
		for rot in 4:
			if fits(c, m, "stairs", cell.x, cell.z, rot, 0, int(r.floor) - 1) != "":
				continue
			var feet := cells_of("stairs", cell.x, cell.z, int(r.floor) - 1, rot)
			if feet.any(func(f): return m.room.get(f + Vector3i(0, 1, 0), 0) != int(r.id)):
				continue
			var s := 8.0 if home.kind == "hall" else 0.0
			for f in feet: # along a wall, not in the middle of the room
				for d in DIRS:
					if not feet.has(f + d) and has_wall(c, m, edge_between(f, f + d)):
						s += 1.0 - (1.5 if c.holes.has(edge_between(f, f + d)) else 0.0)
			s += mid.distance_to(Vector2(cell.x, cell.z)) * 0.05
			list.append([s, cell.x, cell.z, rot])
	list.sort_custom(func(a, b): return a[0] > b[0])
	# the best place that closes no corridor: everything stays within reach, above and below
	var goal: int = r.cells.filter(func(cell): return not m.solid.has(cell)).size() - 12
	for x in list.slice(0, 40):
		place(c, "stairs", x[1], x[2], x[3], 99, map(c), int(r.floor) - 1)
		var now := reach(c, map(c))
		if r.cells.filter(func(cell): return now.has(cell)).size() >= goal and way.keys().filter(func(cell): return now.has(cell)).size() >= way.size() - 14:
			return
		c.items.pop_back()

## Rooms are single pieces: parts that a wall or another room cut off become rooms of their own.
static func _split(c: Dictionary, r: Dictionary) -> void:
	var todo := {}
	for cell in r.cells:
		todo[cell] = true
	var parts := []
	while not todo.is_empty():
		var start: Vector3i = todo.keys()[0]
		var stack := [start]
		var part := []
		todo.erase(start)
		while stack:
			var cell: Vector3i = stack.pop_back()
			part.append(cell)
			for d in DIRS:
				if todo.has(cell + d) and not c.walls.has(edge_between(cell, cell + d)):
					todo.erase(cell + d)
					stack.append(cell + d)
		parts.append(part)
	parts.sort_custom(func(a, b): return a.size() > b.size())
	r.cells = parts[0]
	for i in range(1, parts.size()):
		c.rooms.append({"id": _id(c), "kind": r.kind, "floor": r.floor, "cells": parts[i], "team": r.team, "name": ""})

## Openings without a wall, and extra walls where a real one stands now, disappear.
static func tidy(c: Dictionary) -> void:
	var m := map(c)
	for e in c.walls.keys():
		var s := sides(e)
		var a: int = m.room.get(s[0], 0)
		if a != m.room.get(s[1], 0) or a == 0:
			c.walls.erase(e)
	for e in c.holes.keys():
		if not has_wall(c, m, e):
			c.holes.erase(e)
	# pictures and boards go with the wall they hung on
	c.items = c.items.filter(func(i): return not Build.ITEMS[i.kind].get("wall", false) or _back_edges(i.kind, i.x, i.z, i.floor, i.rot).all(func(e): return has_wall(c, m, e)))
	# stairs and lifts go with the room they led to
	for i in c.items.filter(func(x): return Build.ITEMS[x.kind].has("climb")):
		if fits(c, map(c, int(i.id)), i.kind, i.x, i.z, i.rot, int(i.id), i.floor) != "":
			c.items.erase(i)

## Pieces of wall behind boards, screens and pictures: no doors or windows there.
static func _hung(c: Dictionary) -> Dictionary:
	var out := {}
	for i in c.items:
		if Build.ITEMS[i.kind].get("wall", false):
			for e in _back_edges(i.kind, i.x, i.z, i.floor, i.rot):
				out[e] = true
	return out

static func set_kind(c: Dictionary, id: int, kind: String, stage := 99) -> String:
	var r := room(c, id)
	if r.is_empty() or not Build.ROOMS.has(kind):
		return "Choose a kind of room."
	if not belongs(c, Build.ROOMS[kind]):
		return "That kind of room doesn't belong in this building."
	if int(Build.ROOMS[kind].stage) > stage:
		return "That kind of room opens at a later company stage."
	var mine := {}
	for cell in r.cells:
		mine[cell] = true
	for i in c.items:
		if mine.has(Vector3i(i.x, i.floor, i.z)) and Build.ITEMS[i.kind].has("rooms") and not suits(Build.ITEMS[i.kind], kind):
			return "Some furniture there doesn't belong in that kind of room. Remove it first."
	r.kind = kind
	return ""

## Draws a wall along grid lines, from one corner to another on the same line.
static func add_wall(c: Dictionary, from: Vector2i, to: Vector2i, level := 0) -> String:
	if from == to or (from.x != to.x and from.y != to.y):
		return "Draw the wall in a straight line."
	var m := map(c)
	var edges := []
	if from.y == to.y:
		for x in range(mini(from.x, to.x), maxi(from.x, to.x)):
			edges.append(Vector4i(0, x, level, from.y))
	else:
		for z in range(mini(from.y, to.y), maxi(from.y, to.y)):
			edges.append(Vector4i(1, from.x, level, z))
	var rooms := {}
	var ways := _step_edges(c, m)
	for e in edges:
		if ways.has(e):
			return "The wall would cut off stairs or a lift."
		var s := sides(e)
		var a: int = m.room.get(s[0], 0)
		if a == 0 and m.room.get(s[1], 0) == 0:
			return "Walls inside a building need a room around them. Draw a room instead."
		if m.item.get(s[0], -1) == m.item.get(s[1], -2):
			return "Furniture stands where the wall would be."
		if a == m.room.get(s[1], 0):
			rooms[a] = true
	if rooms.is_empty():
		return "There is already a wall."
	for e in edges:
		var s := sides(e)
		if m.room.get(s[0], 0) == m.room.get(s[1], 0):
			c.walls[e] = true
	for id in rooms:
		_split(c, room(c, id))
	tidy(c)
	return ""

## Takes a wall away: an extra wall disappears, two rooms become one.
static func remove_wall(c: Dictionary, e: Vector4i) -> String:
	var m := map(c)
	if c.holes.has(e):
		c.holes.erase(e)
		return ""
	if _hung(c).has(e):
		return "Something hangs on that wall. Remove it first."
	if c.walls.has(e):
		c.walls.erase(e)
		return ""
	var s := sides(e)
	var a := room(c, m.room.get(s[0], 0))
	var b := room(c, m.room.get(s[1], 0))
	if a.is_empty() and b.is_empty():
		return "There is no wall."
	if a.is_empty() or b.is_empty():
		return "That's an outer wall. Remove the room instead."
	for i in c.items:
		if m.room.get(Vector3i(i.x, i.floor, i.z), 0) == int(b.id) and Build.ITEMS[i.kind].has("rooms") and not suits(Build.ITEMS[i.kind], a.kind):
			return "Some furniture there doesn't belong in that kind of room. Remove it first."
	a.cells = a.cells + b.cells
	c.rooms.erase(b)
	tidy(c)
	return ""

static func add_hole(c: Dictionary, e: Vector4i, kind: String) -> String:
	if not Build.HOLES.has(kind):
		return "Choose a door or a window."
	var m := map(c)
	if not has_wall(c, m, e):
		return "Doors and windows need a wall."
	if _hung(c).has(e):
		return "Something hangs on that wall. Remove it first."
	if Build.HOLES[kind].through:
		for cell in sides(e):
			if m.solid.has(cell):
				return "Furniture stands in front of that door."
			if e.z > 0 and not m.room.has(cell):
				return "There is no ground behind that door."
	c.holes[e] = kind
	return ""

## "" when the item fits there. ignore: the item itself, when it is being moved.
## Is there anything against this piece, room or blueprint for this company? "" or why not.
static func offered(w: Dictionary, x: Dictionary) -> String:
	if int(x.get("stage", 0)) > int(w.co.stage):
		return "That opens at a later company stage."
	if not Era.open(x):
		return "That isn't on the market yet." if Era.year < x.get("year", 0.0) else "Nobody makes that any more."
	if x.has("topic") and not w.rnd.done.has(x.topic):
		return "That needs a research topic first."
	if x.has("face") and not Persona.active(w):
		return "First our models need a character."
	if x.has("show"):
		return Museum.missing(w, x.show)
	return ""

## Outside, on free land or on a flat roof.
static func _fits_outside(c: Dictionary, m: Dictionary, kind: String, x: int, z: int, rot: int, ignore: int, level: int) -> String:
	var roof: bool = Build.ITEMS[kind].get("roof", false)
	if c.get("under", false):
		return "Nothing stands outside this building."
	if level > 0 and not roof:
		return "That stands on the ground, outside."
	for cell in cells_of(kind, x, z, level, rot):
		if m.room.has(cell):
			return "That stands outside, on free land or on a roof." if roof else "That stands on the ground, outside."
		if level > 0:
			if not m.room.has(cell - Vector3i(0, 1, 0)):
				return "There is no roof below it."
		elif not on_land(c, cell.x, cell.z):
			return "You don't own that land."
		if m.keep.has(cell) or m.keep.has(cell - Vector3i(0, 0, 1)):
			return "That would block a door."
		var other: int = m.item.get(cell, 0)
		if other != 0 and other != ignore or m.shaft.has(cell):
			return "Something else stands there."
	return ""

## May this piece stand in that kind of room? A living room takes what a break room takes, and so on.
static func suits(k: Dictionary, kind: String) -> bool:
	return k.rooms.has(kind) or Build.ROOMS[kind].get("as", []).any(func(x): return k.rooms.has(x))

## How many floors this building may have.
static func most_floors(c: Dictionary, stage: int) -> int:
	return int(Abode.HOMES[int(c.size)].floors) if c.get("home", false) else int(Build.FLOORS[mini(stage, Build.FLOORS.size() - 1)])

static func fits(c: Dictionary, m: Dictionary, kind: String, x: int, z: int, rot: int, ignore := 0, level := 0) -> String:
	var k: Dictionary = Build.ITEMS[kind]
	if k.get("out", false):
		return _fits_outside(c, m, kind, x, z, rot, ignore, level)
	var cells := cells_of(kind, x, z, level, rot)
	var home: int = m.room.get(cells[0], 0)
	if home == 0:
		return "Furniture belongs inside a room."
	var mine := {}
	for cell in cells:
		if m.room.get(cell, 0) != home:
			return "A wall is in the way."
		mine[cell] = true
	if k.has("rooms") and not suits(k, room(c, home).kind):
		return "That doesn't belong in this kind of room."
	for cell in cells:
		for d in [DIRS[0], DIRS[2]]:
			if mine.has(cell + d) and c.walls.has(edge_between(cell, cell + d)):
				return "A wall is in the way."
	if k.get("flat", false):
		if cells.any(func(cell): return m.shaft.has(cell)):
			return "Something else stands there."
		for i in c.items:
			if i.id != ignore and Build.ITEMS[i.kind].get("flat", false):
				for cell in cells_of(i.kind, i.x, i.z, i.floor, i.rot):
					if mine.has(cell):
						return "Something else stands there."
		return ""
	for cell in cells:
		var other: int = m.item.get(cell, 0)
		if other != 0 and other != ignore:
			return "Something else stands there."
	for cell in solid_of(kind, x, z, level, rot):
		if m.keep.has(cell):
			return "That would block a door."
	if k.get("wall", false):
		var back := _back_edges(kind, x, z, level, rot)
		for e in back:
			if not has_wall(c, m, e) or c.holes.has(e):
				return "It has to hang on a free wall."
	if k.has("climb"):
		return _fits_climb(c, m, {"kind": kind, "x": x, "z": z, "floor": level, "rot": rot}, ignore)
	return ""

static func _fits_climb(c: Dictionary, m: Dictionary, i: Dictionary, own: int) -> String:
	var up := above(m.room, i)
	if up.is_empty():
		return "It needs a room above it. Build that first."
	var taken := {}
	for cell in up:
		taken[cell] = true
		if m.item.get(cell, own) != own:
			return "Something stands in the way on the floor above."
		if m.keep.has(cell):
			return "That would block a door."
	for cell in up:
		for d in [DIRS[0], DIRS[2]]:
			if taken.has(cell + d) and c.walls.has(edge_between(cell, cell + d)):
				return "A wall is in the way on the floor above."
	for x in c.items:
		if Build.ITEMS[x.kind].get("flat", false) and cells_of(x.kind, x.x, x.z, x.floor, x.rot).any(func(cell): return taken.has(cell)):
			return "Something stands in the way on the floor above."
	for s in steps(m.room, i):
		if s.cell.y <= int(i.floor) + 1 and (not _open_step(c, m, s, own) or c.holes.has(edge_between(s.cell, s.foot))):
			return "It needs free space in front of it." if s.cell.y == int(i.floor) else "It needs free space at its end on the floor above."
	return ""

static func _back_edges(kind: String, x: int, z: int, level: int, rot: int) -> Array:
	var out := []
	for i in int(Build.ITEMS[kind].size[0]):
		var p := turned(kind, i + 0.5, 0.5, rot)
		var cell := Vector3i(x + floori(p.x), level, z + floori(p.y))
		out.append(edge_between(cell, cell + [Vector3i(0, 0, -1), Vector3i(1, 0, 0), Vector3i(0, 0, 1), Vector3i(-1, 0, 0)][rot % 4]))
	return out

static func place(c: Dictionary, kind: String, x: int, z: int, rot: int, stage := 99, m := {}, level := 0) -> String:
	if not Build.ITEMS.has(kind) or (Build.ITEMS[kind].get("fixed", false) and stage < 99):
		return "Choose something to place."
	if stage < 99 and not belongs(c, Build.ITEMS[kind]):
		return "That belongs in a data centre."
	if int(Build.ITEMS[kind].get("stage", 0)) > stage:
		return "That opens at a later company stage."
	if stage < 99 and not Era.open(Build.ITEMS[kind]):
		return "That isn't on the market yet." if Era.year < Build.ITEMS[kind].get("year", 0.0) else "Nobody makes that any more."
	if m.is_empty():
		m = map(c)
	var err := fits(c, m, kind, x, z, rot, 0, level)
	if err == "":
		var i := {"id": _id(c), "kind": kind, "x": x, "z": z, "floor": level, "rot": rot % 4, "user": 0}
		c.items.append(i)
		_mark(m, i)
	return err

static func move(c: Dictionary, id: int, x: int, z: int, rot: int) -> String:
	var i := item(c, id)
	if i.is_empty():
		return "Choose something to place."
	var err := fits(c, map(c, id), i.kind, x, z, rot, id, i.floor)
	if err == "":
		i.x = x
		i.z = z
		i.rot = rot % 4
	return err

static func remove(c: Dictionary, id: int) -> String:
	var i := item(c, id)
	if i.is_empty():
		return "Choose something to place."
	if Build.ITEMS[i.kind].get("fixed", false):
		return "That belongs to the building. You can move it, but not remove it."
	c.items.erase(i)
	return ""

static func demolish(c: Dictionary, id: int) -> String:
	var r := room(c, id)
	if r.is_empty():
		return "Choose a room."
	if c.rooms.size() == 1:
		return "The company needs at least one room."
	var mine := {}
	for cell in r.cells:
		mine[cell] = true
	if c.rooms.any(func(x): return int(x.floor) == int(r.floor) + 1 and x.cells.any(func(cell): return mine.has(cell - Vector3i(0, 1, 0)))):
		return "Another floor stands on this room. Remove that one first."
	if c.items.any(func(i): return Build.ITEMS[i.kind].get("fixed", false) and mine.has(Vector3i(i.x, i.floor, i.z))):
		return "The server cabinet in this room belongs to the building. Move it first."
	# what stood on its roof goes too
	c.items = c.items.filter(func(i): return not mine.has(Vector3i(i.x, i.floor, i.z)) and not (Build.ITEMS[i.kind].get("out", false) and int(i.floor) > 0 and cells_of(i.kind, i.x, i.z, int(i.floor) - 1, i.rot).any(func(cell): return mine.has(cell))))
	c.rooms.erase(r)
	tidy(c)
	return ""

## Sets a ready-made room down, turned by quarter turns.
## The rooms of a blueprint: itself, or the parts of a wing. [{kind, size, items, x, z}]
static func parts_of(b: Dictionary) -> Array:
	if not b.has("parts"):
		return [b.merged({"x": 0, "z": 0})]
	return b.parts.map(func(p): return p if p.has("kind") else Build.BLUEPRINTS[p.print].merged({"x": p.x, "z": p.z}))

static func stamp(c: Dictionary, b: Dictionary, x: int, z: int, rot: int, stage := 99, level := 0) -> String:
	if int(b.get("stage", 0)) > stage:
		return "That opens at a later company stage."
	if not belongs(c, b):
		return "That belongs in a data centre."
	var w: int = b.size[0]
	var d: int = b.size[1]
	var m := map(c)
	for i in (w if rot % 2 == 0 else d):
		for j in (d if rot % 2 == 0 else w):
			if m.room.has(Vector3i(x + i, level, z + j)):
				return "There is already a room."
	if b.has("parts"): # the hall first, so that every other room gets its door to it
		var joins := {} # rooms that aren't rectangles come in pieces: number -> [room, ...]
		var later := []
		for p in parts_of(b):
			var at := Vector2i(p.x, p.z)
			match rot % 4:
				1: at = Vector2i(d - p.z - p.size[1], p.x)
				2: at = Vector2i(w - p.x - p.size[0], d - p.z - p.size[1])
				3: at = Vector2i(p.z, w - p.x - p.size[0])
			var piece: bool = int(p.get("join", 0)) > 0
			var bad := stamp(c, p if not piece else p.merged({"items": []}, true), x + at.x, z + at.y, rot, stage, level)
			if bad != "":
				return bad
			if piece:
				joins.get_or_add(int(p.join), []).append(c.rooms[-1])
				later.append([p, x + at.x, z + at.y])
		for j in joins:
			_merge_pieces(c, joins[j])
		for l in later:
			_set_down(c, l[0], l[1], l[2], rot, level)
		return ""
	var err := add_room(c, b.kind, x, z, w if rot % 2 == 0 else d, d if rot % 2 == 0 else w, stage, level)
	if err != "":
		return err
	_set_down(c, b, x, z, rot, level)
	return ""

static func _merge_pieces(c: Dictionary, rooms: Array) -> void:
	var first: Dictionary = rooms[0]
	var all := {}
	for r in rooms:
		for cell in r.cells:
			all[cell] = true
		if r != first:
			first.cells.append_array(r.cells)
			c.rooms.erase(r)
	for e in c.holes.keys(): # doors that now stand in the middle of a room
		var s := sides(e)
		if all.has(s[0]) and all.has(s[1]):
			c.holes.erase(e)

static func _set_down(c: Dictionary, b: Dictionary, x: int, z: int, rot: int, level: int) -> void:
	var w: int = b.size[0]
	var d: int = b.size[1]
	var m := map(c)
	for i in b.items:
		var s: Array = Build.ITEMS[i[0]].size
		var iw: int = s[0] if int(i[3]) % 2 == 0 else s[1]
		var id: int = s[1] if int(i[3]) % 2 == 0 else s[0]
		var at := Vector2i(i[1], i[2])
		match rot % 4:
			1: at = Vector2i(d - i[2] - id, i[1])
			2: at = Vector2i(w - i[1] - iw, d - i[2] - id)
			3: at = Vector2i(i[2], w - i[1] - iw)
		if Build.ITEMS[i[0]].get("wall", false): # hanging things don't share their wall with a window
			for e in _back_edges(i[0], x + at.x, z + at.y, level, (int(i[3]) + rot) % 4):
				if c.holes.get(e, "") in ["window", "pane"]:
					c.holes.erase(e)
		place(c, i[0], x + at.x, z + at.y, (int(i[3]) + rot) % 4, 99, m, level) # what a door blocks is left out

## A room as a blueprint: its box, kind and furniture.
static func copy_room(c: Dictionary, id: int, name: String) -> Dictionary:
	var r := room(c, id)
	var b := box_of(r)
	var mine := {}
	for cell in r.cells:
		mine[cell] = true
	var stage: int = Build.ROOMS[r.kind].stage
	var items := []
	for i in c.items:
		if mine.has(Vector3i(i.x, i.floor, i.z)) and not Build.ITEMS[i.kind].get("fixed", false) and not Build.ITEMS[i.kind].has("climb"):
			items.append([i.kind, i.x - b.position.x, i.z - b.position.y, i.rot])
			stage = maxi(stage, int(Build.ITEMS[i.kind].get("stage", 0)))
	return {"name": name, "kind": r.kind, "size": [b.size.x, b.size.y], "stage": stage, "at": "site" if items.any(func(i): return Build.ITEMS[i[0]].get("at", "") == "site") else "", "items": items}

# ---------- is it usable? ----------

## Every cell somebody can walk to from outside.
static func reach(c: Dictionary, m: Dictionary) -> Dictionary:
	var seen := {}
	var stack := []
	var ways := {}
	for l in links(c, m):
		ways.get_or_add(l.a, []).append(l.b)
		ways.get_or_add(l.b, []).append(l.a)
	for e in c.holes:
		if e.z == 0 and Build.HOLES[c.holes[e]].through:
			var s := sides(e)
			for i in 2:
				if not m.room.has(s[i]) and m.room.has(s[1 - i]) and not m.solid.has(s[1 - i]) and not seen.has(s[1 - i]):
					seen[s[1 - i]] = true
					stack.append(s[1 - i])
	while stack:
		var cell: Vector3i = stack.pop_back()
		for d in DIRS:
			var n: Vector3i = cell + d
			if not seen.has(n) and m.room.has(n) and not m.solid.has(n) and passes(c, m, cell, n):
				seen[n] = true
				stack.append(n)
		for n in ways.get(cell, []):
			if not seen.has(n):
				seen[n] = true
				stack.append(n)
	return seen

## What is wrong with a layout: [text, vars, cell], or [] when people can work in it.
static func trouble(w: Dictionary, c: Dictionary) -> Array:
	var ways := trouble_ways(c)
	if ways or c.get("home", false):
		return ways
	var f := measure(c, true)
	# no machines without cooling
	if f.chilled <= 0.0 and c.get("gift", {}).get("cool", 0.0) <= 0.0:
		for h in f.halls:
			if h.racks > 0 and h.air + h.liquid <= 0.0 and h.bath < h.load:
				var r := room(c, int(h.id))
				return ["This room has racks and no cooling: {room}. Put a cooling unit in.", {"room": label(c, r)}, r.cells[r.cells.size() / 2]]
	var slots := Infra.slots(w)
	var s := Centre.find(w, int(c.get("site", 0)))
	if s:
		if Centre.powered(f) < int(s.get("let", 0)):
			return ["Tenants use {n} rack loads in this building. The plan leaves too few.", {"n": int(s.let)}, null]
		slots += (Centre.powered(f) - int(s.get("let", 0))) * Build.RACK_CARDS - Centre.slots(s)
	else:
		slots += (f.racks + int(c.away.racks) - int(w.infra.places)) * Build.RACK_CARDS
	if Infra.cards(w) > slots:
		return ["Your {n} graphics cards need more rack places than that.", {"n": Infra.cards(w)}, null]
	var tb: float = Infra.storage(w) + f.tb - (s.fx.tb if s else w.campus.fx.get("tb", 0))
	if Infra.storage_used(w) > tb and tb < Infra.storage(w):
		return ["Your datasets and models need more storage than that.", {}, null]
	return []

## Can people get everywhere?
static func trouble_ways(c: Dictionary) -> Array:
	var m := map(c)
	var way := reach(c, m)
	if way.is_empty():
		return ["The building needs a door to the outside.", {}, null]
	for r in c.rooms:
		if not r.cells.any(func(cell): return way.has(cell)):
			if int(r.floor) > 0 and not way.keys().any(func(cell): return cell.y == int(r.floor)):
				return ["Nobody gets to floor {n}. Put stairs or a lift on the floor below.", {"n": int(r.floor)}, r.cells[r.cells.size() / 2]]
			return ["Nobody can get into this room: {room}. It needs a door.", {"room": label(c, r)}, r.cells[r.cells.size() / 2]]
	for i in c.items:
		var list := seats(i)
		if list and not list.any(func(s): return way.has(s.cell) or DIRS.any(func(d): return way.has(s.cell + d) and m.room.get(s.cell + d, 0) == m.room.get(s.cell, -1))):
			return ["Nobody can reach this: {thing}.", {"thing": "=" + Build.ITEMS[i.kind].name}, Vector3i(i.x, i.floor, i.z)]
	return []

# ---------- what it costs ----------

static func _count(c: Dictionary) -> Dictionary:
	var out := {"cells": {}, "items": {}}
	for r in c.rooms:
		for cell in r.cells:
			out.cells[cell] = r.kind
	for i in c.items:
		out.items[int(i.id)] = i.kind
	return out

## Under what a piece stands in the books.
static func _asset(kind: String) -> String:
	if Build.ITEMS[kind].get("at", "") == "site" or (Build.ITEMS[kind].group in ["energy", "cool"] and not kind in ["cooling", "power"]):
		return "machine"
	return {"desk": "desk", "boss": "desk", "rack": "place"}.get(kind, "furniture")

## The difference between two layouts: {lines: [[text, vars, credits]], total, building, furniture, desks, racks, back}
static func bill(w: Dictionary, old: Dictionary, new: Dictionary) -> Dictionary:
	var a := _count(old)
	var b := _count(new)
	var out := {"lines": [], "total": 0.0, "building": 0.0, "furniture": 0.0, "desks": 0, "racks": 0, "pieces": 0, "back": 0.0}
	var rate: float = w.cfg.costs
	var add := func(text: String, vars: Dictionary, amount: float, to: String):
		if absf(amount) >= 1.0:
			out.lines.append([text, vars, amount])
			out.total += amount
			out[to] += amount
	var built := {}
	var gone := 0
	var refit := 0
	for cell in b.cells:
		if not a.cells.has(cell):
			built[b.cells[cell]] = built.get(b.cells[cell], 0) + 1
		elif a.cells[cell] != b.cells[cell]:
			refit += 1
	for cell in a.cells:
		gone += 0 if b.cells.has(cell) else 1
	for k in built:
		add.call("{room}: {n} m²", {"room": "=" + Build.ROOMS[k].name, "n": built[k]}, built[k] * Build.ROOMS[k].m2 * rate, "building")
	var high := 0
	for cell in b.cells:
		high += 1 if cell.y > 0 and not a.cells.has(cell) else 0
	add.call("Columns and ceilings: {n} m²", {"n": high}, high * Build.STOREY_M2 * rate, "building")
	add.call("Refitting: {n} m²", {"n": refit}, refit * Build.REFIT_M2 * rate, "building")
	add.call("Demolition: {n} m²", {"n": gone}, gone * Build.DEMOLISH_M2 * rate, "building")
	var holes := {}
	for e in new.holes:
		if old.holes.get(e, "") != new.holes[e]:
			holes[new.holes[e]] = holes.get(new.holes[e], 0) + 1
	for k in holes:
		add.call("{n} × {thing}", {"n": holes[k], "thing": "=" + Build.HOLES[k].name}, holes[k] * Build.HOLES[k].price * rate, "building")
	var walls := 0
	for e in new.walls:
		walls += 0 if old.walls.has(e) else 1
	add.call("Walls: {n} m", {"n": walls}, walls * Build.WALL_M * rate, "building")
	for x in Style.bill(old, new, rate):
		add.call(x[0], x[1], x[2], "building")
	var bought := {}
	var sold := {}
	for id in b.items:
		if not a.items.has(id):
			bought[b.items[id]] = bought.get(b.items[id], 0) + 1
	for id in a.items:
		if not b.items.has(id):
			sold[a.items[id]] = sold.get(a.items[id], 0) + 1
	for k in bought:
		out.desks += bought[k] if k in ["desk", "boss"] else 0
		out.racks += bought[k] if k == "rack" else 0
		out.pieces += bought[k] if _asset(k) == "furniture" else 0
		add.call("{n} × {thing}", {"n": bought[k], "thing": "=" + Build.ITEMS[k].name}, bought[k] * Build.ITEMS[k].price, "furniture")
	for k in sold:
		var kind := _asset(k)
		var got: float = Fin.sale_value(w, kind, sold[k]) if not new.get("home", false) else roundf(sold[k] * Build.ITEMS[k].price * 0.35)
		out["sold_" + kind] = out.get("sold_" + kind, 0) + sold[k]
		out.back += got
		if got >= 1.0:
			out.lines.append(["{n} × {thing} sold", {"n": sold[k], "thing": "=" + Build.ITEMS[k].name}, -got])
			out.total -= got
	return out

## Pays for the draft and moves into it. "" when it worked. at: 0 for the office, or a site.
static func build(w: Dictionary, draft: Dictionary, at := 0) -> String:
	var now := Centre.plan(w, at)
	if now.is_empty():
		return "Choose a different place."
	var wrong := trouble(w, draft)
	if wrong:
		return T.t(wrong[0], wrong[1])
	var had: Dictionary = _count(now).items
	for i in draft.items:
		if not had.has(int(i.id)):
			var why := offered(w, Build.ITEMS[i.kind])
			if why != "" and not Build.ITEMS[i.kind].get("fixed", false):
				return why
	var ugly := Style.trouble(draft, int(w.co.stage))
	if ugly != "" and Style.of(draft).hash() != Style.of(now).hash():
		return ugly
	var b := bill(w, now, draft)
	if b.building + b.furniture > 0.0 and not Fin.can_pay(w, b.total):
		return "There isn't enough cash for that."
	var parts := {"desk": 0.0, "place": 0.0, "furniture": 0.0, "machine": 0.0}
	var counts := {"desk": 0, "place": 0, "furniture": 0, "machine": 0}
	for k in parts:
		if b.get("sold_" + k, 0) > 0:
			Fin.sell_asset(w, k, b["sold_" + k])
	if b.building > 0.0:
		Fin.buy_asset(w, "building", b.building, 120)
		Fin.record(w, "equipment", -b.building, "Building work", {})
	var old: Dictionary = _count(now).items
	for i in draft.items:
		if not old.has(int(i.id)):
			var kind := _asset(i.kind)
			parts[kind] += Build.ITEMS[i.kind].price
			counts[kind] += 1
	for k in parts:
		if counts[k] > 0:
			Fin.buy_asset(w, k, parts[k], 60, counts[k])
	if b.furniture > 0.0:
		Fin.record(w, "equipment", -b.furniture, "Furniture and equipment", {})
	draft = draft.duplicate(true)
	draft["built"] = int(now.get("built", 0)) + (1 if b.building > 0.0 else 0)
	if at == 0:
		w.campus = draft
		settle(w)
	else:
		var s := Centre.find(w, at)
		s.plan = draft
		Centre.settle(s)
		if s.kind == "plot" and Centre.slots(s) >= 288:
			Progress.award(w, "own_site")
	if b.building >= 2000.0:
		World.news(w, "company", "Building work is finished: {n} m² in all.", {"n": roundi(measure(draft).m2)})
	if draft.built >= 1:
		Progress.award(w, "builder")
	if floors(draft) > 1:
		Progress.award(w, "floors")
	return ""

## Brings the figures of the company in line with what stands in the building.
static func settle(w: Dictionary) -> void:
	var f := measure(w.campus)
	w.infra.desks = f.desks + int(w.campus.away.desks)
	w.infra.places = f.racks + int(w.campus.away.racks)
	w.infra.rooms = int(w.infra.places) / 4
	w.infra.labs = f.labs + int(w.campus.away.labs)
	w.campus.fx = f
	seat(w)
	w.campus.team_part = together(w)

## What the layout offers: counts, and the effects on people.
## whole: as if nothing were broken, for plans.
static func measure(c: Dictionary, whole := false) -> Dictionary:
	var m := map(c)
	var f := {"desks": 0, "racks": 0, "labs": 0, "m2": 0.0, "work_m2": 0.0, "meet": 0, "rest": 0.0, "comfort": 50.0, "ups": 0,
		"load": 0, "feeds": 0, "net": 0, "tb": 0, "watch": 0, "guard": 0, "mend": 0, "spares": 0, "school": 0, "teach": 0, "qubits": 0, "tower": 0, "green": 0.0, "looks": 0.0, "minds": 0, "shows": {}, "show_m2": 0.0,
		"kw": 0.0, "chilled": 0.0, "kwp": 0.0, "kwh": 0.0, "wind": 0.0, "steady": 0.0, "halls": []}
	var halls := {}
	var per := {}
	for r in c.rooms:
		per[int(r.id)] = {"kind": r.kind, "m2": r.cells.size(), "desks": 0, "nice": 0.0, "benches": 0, "windows": []}
		f.m2 += r.cells.size()
		if r.kind in ["office", "exec"]:
			f.work_m2 += r.cells.size()
		elif r.kind == "museum":
			f.show_m2 += r.cells.size()
	for e in c.holes:
		if c.holes[e] in ["window", "pane", "glass"]:
			var s := sides(e)
			for i in 2:
				if not m.room.has(s[1 - i]) and per.has(m.room.get(s[i], 0)):
					per[m.room[s[i]]].windows.append(s[i])
	var desks := []
	for i in c.items:
		var k: Dictionary = Build.ITEMS[i.kind]
		if i.get("off", false) and not whole and not i.kind in Ops.RACKS:
			continue # waits for a repair
		for x in ["feeds", "kw", "chilled", "tower", "kwp", "kwh", "wind", "steady", "green", "looks"]: # these count wherever they stand
			if k.has(x):
				f[x] += k[x]
		if k.get("out", false):
			f.ups += int(k.get("ups", 0))
			continue
		var home: int = m.room.get(Vector3i(i.x, i.floor, i.z), 0)
		var p: Dictionary = per.get(home, {})
		if p.is_empty():
			continue
		if k.has("load") or i.kind in ["rack", "locker"] or k.has("air") or k.has("liquid") or k.has("contain") or k.has("suppress"):
			if not halls.has(home):
				halls[home] = {"id": home, "m2": p.m2, "load": 0.0, "racks": 0, "bath": 0.0, "air": 0.0, "cover": 0.0, "cop": 0.0, "row": 0.0, "contain": 0.0, "liquid": 0.0, "suppress": 0}
			var h: Dictionary = halls[home]
			var own: float = k.get("load", 1.0 if i.kind in ["rack", "locker"] else 0.0)
			h.load += own
			h.racks += 1 if own > 0.0 and i.kind != "locker" else 0
			h.bath += own if k.has("bath") else 0.0
			h.cop += k.get("air", 0.0) * k.get("cop", 0.0)
			for x in ["air", "cover", "row", "contain", "liquid", "suppress"]:
				h[x] += k.get(x, 0)
		p.nice += k.get("comfort", 0.0)
		f.meet += int(k.get("meet", 0)) if p.kind in ["meeting", "exec"] else int(k.get("meet", 0)) / 2
		f.rest += k.get("rest", 0.0) * (1.0 if p.kind == "break" else 0.6)
		f.ups += int(k.get("ups", 0))
		if k.has("show") and p.kind == "museum":
			f.shows[i.kind] = int(f.shows.get(i.kind, 0)) + 1
		for x in ["load", "net", "tb", "mend", "spares", "school", "teach", "qubits", "minds"]:
			if k.has(x):
				f[x] += int(k[x])
		if k.has("watch"):
			f["guard" if p.kind == "guard" else "watch"] += int(k.watch)
		match i.kind:
			"desk", "boss":
				f.desks += 1
				p.desks += 1
				desks.append([i, p])
			"rack":
				f.racks += 1
				f.load += 1
			"bench": p.benches += 1
	for id in per:
		if per[id].kind == "lab" and per[id].m2 >= 24 and per[id].benches >= 2:
			f.labs += 1
	var gift: Dictionary = c.get("gift", {})
	f.kw += gift.get("kw", 0.0)
	for id in halls:
		var h: Dictionary = halls[id]
		if h.load <= 0.0:
			continue # cooled, but nothing in it
		h.cop = h.cop / h.air if h.air > 0.0 else 3.0
		f.halls.append(h)
	if gift.get("cool", 0.0) > 0.0:
		var all := 0.0
		for h in f.halls:
			all += h.load
		for h in f.halls:
			h.liquid += gift.cool * h.load / all
	f.rest += f.green * 0.8 + sqrt(Style.outline(c)[1]) * Style.ROOFS[Style.of(c).roof].get("rest", 0.0) * 0.5
	if desks:
		var sum := 0.0
		var lifted := {} # floors a lift stops at
		for l in links(c, m):
			if l.kind == "lift":
				lifted[l.a.y] = true
				lifted[l.b.y] = true
		for d in desks:
			var p: Dictionary = d[1]
			var here := Vector3i(d[0].x, d[0].floor, d[0].z)
			var near := 0
			for x in p.windows:
				near += 1 if absi(x.x - here.x) + absi(x.z - here.z) <= 6 else 0
			var v: float = 44.0 + minf(12.0, near * 4.0) - (6.0 if p.windows.is_empty() else 0.0) + minf(16.0, p.nice * 16.0 / maxf(4.0, p.desks * 2.0)) - maxf(0.0, 5.0 - p.m2 / float(p.desks)) * 9.0 - (0.0 if lifted.has(here.y) else maxi(0, here.y - 1) * 5.0)
			d[0]["comfort"] = clampf(v, 0.0, 100.0)
			sum += d[0].comfort
		f.comfort = sum / desks.size()
	f["sig"] = f.hash()
	return f

# ---------- people and their desks ----------

## Gives everybody a desk, as long as there are enough. Teams sit in their own rooms first.
static func seat(w: Dictionary) -> void:
	var where := {0: {}}
	for e in w.staff:
		var p := Centre.posted(w, e) # who works in a data centre needs no desk here
		where.get_or_add(p, {})[int(e.id)] = e
	_seat_in(w, w.campus, where[0])
	for b in Abroad.ready(w):
		_seat_in(w, b.plan, where.get(int(b.id), {}))

static func _seat_in(w: Dictionary, c: Dictionary, here: Dictionary) -> void:
	var free := []
	var m := {}
	for i in c.items:
		if not i.kind in ["desk", "boss"]:
			continue
		var u := int(i.user)
		if u != 0 and here.has(u):
			here.erase(u)
		else:
			i.user = 0
			free.append(i)
	if here.is_empty() or free.is_empty():
		return
	for r in c.rooms:
		for cell in r.cells:
			m[cell] = r
	var crowd := {} # room -> department -> people
	for i in c.items:
		if int(i.user) != 0:
			var r: Dictionary = m.get(Vector3i(i.x, i.floor, i.z), {})
			if not r.is_empty():
				var e := Staff.find(w, int(i.user))
				crowd.get_or_add(int(r.id), {})[e.dept] = crowd.get(int(r.id), {}).get(e.dept, 0) + 1
	for id in here:
		var e: Dictionary = here[id]
		var best := {}
		var top := -1e9
		for i in free:
			var r: Dictionary = m.get(Vector3i(i.x, i.floor, i.z), {})
			if r.is_empty():
				continue
			var others: Dictionary = crowd.get(int(r.id), {})
			var s: float = others.get(e.dept, 0) * 2.0
			for d in others:
				s -= others[d] * (0.5 if d != e.dept else 0.0)
			if r.team != "":
				s += 60.0 if r.team == e.dept else -60.0
			if i.kind == "boss" or r.kind == "exec":
				s += 40.0 if e.dept == "executive" or C.ROLES[e.role].get("chief", false) else -30.0
			if s > top:
				top = s
				best = i
		if best.is_empty():
			break
		best.user = id
		free.erase(best)
		var home := int(m[Vector3i(best.x, best.floor, best.z)].id)
		crowd.get_or_add(home, {})[e.dept] = crowd[home].get(e.dept, 0) + 1

static func desk_of(c: Dictionary, person: int) -> Dictionary:
	for i in c.items:
		if int(i.user) == person and person != 0:
			return i
	return {}

## Gives a desk to somebody; whoever sat there takes the desk that becomes free.
static func give_desk(w: Dictionary, item_id: int, person: int) -> String:
	var i := item(w.campus, item_id)
	if i.is_empty() or not i.kind in ["desk", "boss"]:
		return "Choose a workstation."
	if person != 0 and Staff.find(w, person).is_empty():
		return "That person no longer works here."
	var old := desk_of(w.campus, person)
	var was := int(i.user)
	i.user = person
	if not old.is_empty() and old != i:
		old.user = was
	return ""

static func set_team(w: Dictionary, room_id: int, dept: String) -> String:
	var r := room(w.campus, room_id)
	if r.is_empty() or (dept != "" and not C.DEPTS.has(dept)):
		return "Choose a room."
	r.team = dept
	if dept != "": # the team moves in: others leave the room for free desks elsewhere
		var mine := {}
		for cell in r.cells:
			mine[cell] = true
		for i in w.campus.items:
			var in_room := mine.has(Vector3i(i.x, i.floor, i.z))
			var e := Staff.find(w, int(i.user))
			if not e.is_empty() and in_room != (e.dept == dept):
				if in_room or w.campus.items.any(func(x): return x.kind in ["desk", "boss"] and mine.has(Vector3i(x.x, x.floor, x.z)) and Staff.find(w, int(x.user)).get("dept", "") != dept):
					i.user = 0
		seat(w)
	return ""

## Part of the staff that shares a room mostly with their own department.
static func together(w: Dictionary) -> float:
	var m := {}
	for r in w.campus.rooms:
		for cell in r.cells:
			m[cell] = int(r.id)
	var dept := {}
	for e in w.staff:
		dept[int(e.id)] = e.dept
	var rooms := {}
	for i in w.campus.items:
		if dept.has(int(i.user)):
			rooms.get_or_add(m.get(Vector3i(i.x, i.floor, i.z), 0), []).append(dept[int(i.user)])
	var n := 0
	for id in rooms:
		for d in rooms[id]:
			n += 1 if rooms[id].count(d) * 2 >= rooms[id].size() else 0
	return n / maxf(1.0, Centre.in_office(w))

## Morale points and a factor for productivity, from the rooms people have.
static func effects(w: Dictionary) -> Dictionary:
	var f: Dictionary = w.campus.get("fx", {})
	if f.is_empty():
		return {"morale": 0.0, "work": 1.0}
	var n: float = maxf(1.0, Centre.in_office(w))
	# an ordinary office changes nothing: only what is better or worse than that counts
	var rest: float = minf(1.6, f.rest / (2.0 + n * 0.35))
	# nobody expects teams of one to sit together; the more people, the more it matters
	var teams: float = clampf((n - 12.0) / 40.0, 0.0, 1.0) * 0.9
	var meet: float = minf(1.4, (f.meet + 2.0) / (2.0 + maxf(0.0, n - 5.0) * 0.28))
	return {"morale": clampf((f.comfort - 58.0) * 0.16 + (rest - 1.0) * 3.0, -7.0, 7.0), "work": 1.0 + clampf((meet - 1.0) * 0.03 + (w.campus.get("team_part", teams) - teams) * 0.04, -0.03, 0.045), "rest": rest, "meet": meet}

# ---------- what the older commands ask for ----------

## Desks the company may have: what its office is meant for, and one for every five square metres it added.
static func desk_room(w: Dictionary) -> int:
	return maxi(int(w.infra.desks), int(C.OFFICES[int(w.infra.office)].desks) + floori((w.campus.fx.work_m2 - w.campus.base_m2) / 5.0))

## Square metres the company built itself.
static func added_m2(w: Dictionary) -> float:
	return maxf(0.0, w.campus.fx.m2 - w.campus.all_m2)

static func _spots(c: Dictionary, r: Dictionary, kind: String) -> Array:
	var b := box_of(r)
	var out := []
	if kind == "desk": # rows of people facing each other
		for row in maxi(1, (b.size.y - 2) / 4):
			var z: int = b.position.y + 1 + row * 4
			for col in (b.size.x - 2) / 2:
				out.append([b.position.x + 1 + col * 2, z, 2])
				out.append([b.position.x + 1 + col * 2, z + 2, 0])
	else: # rows of racks with an aisle in front
		for row in (b.size.y - 1) / 3:
			for col in b.size.x - 2:
				out.append([b.position.x + 1 + col, b.position.y + 1 + row * 3, 0])
	return out

## Puts up to n pieces into rooms that have space for them; returns how many found a place.
static func fill(c: Dictionary, kind: String, n: int) -> int:
	var homes: Array = ["office"] if kind == "desk" else ["server"]
	var m := map(c)
	var done := 0
	for r in c.rooms:
		if done >= n:
			break
		if r.kind in homes:
			for s in _spots(c, r, kind):
				if done >= n:
					break
				if place(c, kind, s[0], s[1], s[2], 99, m, int(r.floor)) == "":
					done += 1
	return done

## Adds a room of that size where it touches a hall (or any room), as close to the middle as possible.
static func attach(c: Dictionary, kind: String, w: int, d: int) -> int:
	var m := map(c)
	var b := bounds(c)
	var hall := {}
	for r in c.rooms:
		if r.kind == "hall":
			for cell in r.cells:
				hall[cell] = true
	if hall.is_empty():
		hall = m.room
	var free := {} # in front of outer doors, and the side of the building that faces the road
	for e in c.holes:
		if Build.HOLES[c.holes[e]].through:
			var s := sides(e)
			for i in 2:
				if not m.room.has(s[i]) and m.room.has(s[1 - i]):
					var out: Vector3i = s[i] - s[1 - i]
					var along := Vector3i(out.z, 0, out.x)
					for far in 7:
						for side in range(-2, 3):
							free[s[i] + out * far + along * side] = true
	# how many cells of a rectangle are taken, looked up from running sums
	var sum := PackedInt32Array()
	var sx := b.size.x + 1
	sum.resize(sx * (b.size.y + 1))
	for z in b.size.y:
		var row := 0
		for x in b.size.x:
			var cell := Vector3i(b.position.x + x, 0, b.position.y + z)
			row += 1 if m.room.has(cell) or free.has(cell) or not on_land(c, cell.x, cell.z) else 0
			sum[(z + 1) * sx + x + 1] = sum[z * sx + x + 1] + row
	var mid := Vector2(b.get_center())
	var best := Vector3i.ZERO
	var score := 1e9
	for step in ([2, 1] if b.get_area() > 6000 else [1]): # a large campus is searched roughly first
		for turn in (1 if w == d else 2):
			var rw := w if turn == 0 else d
			var rd := d if turn == 0 else w
			for z in range(1, b.size.y - rd, step):
				for x in range(1, b.size.x - rw, step):
					if sum[(z + rd) * sx + x + rw] - sum[z * sx + x + rw] - sum[(z + rd) * sx + x] + sum[z * sx + x] != 0:
						continue
					var away := (Vector2(b.position) + Vector2(x + rw / 2.0, z + rd / 2.0)).distance_to(mid) + maxf(0.0, z + rd / 2.0 - b.size.y * 0.6) * 1.5
					if away >= score:
						continue
					var touch := 0
					for i in rw:
						touch += 1 if hall.has(Vector3i(b.position.x + x + i, 0, b.position.y + z - 1)) else 0
						touch += 1 if hall.has(Vector3i(b.position.x + x + i, 0, b.position.y + z + rd)) else 0
					for i in rd:
						touch += 1 if hall.has(Vector3i(b.position.x + x - 1, 0, b.position.y + z + i)) else 0
						touch += 1 if hall.has(Vector3i(b.position.x + x + rw, 0, b.position.y + z + i)) else 0
					if touch >= 2:
						score = away
						best = Vector3i(b.position.x + x, turn + 1, b.position.y + z)
		if best != Vector3i.ZERO:
			break
	if best == Vector3i.ZERO:
		return 0
	if add_room(c, kind, best.x, best.z, w if best.y == 1 else d, d if best.y == 1 else w) != "":
		return 0
	return int(c.rooms[-1].id)

## Four more rack places, in a new server room if the others are full. What finds no space on the
## company's land stands in rented rooms elsewhere (`away`), so the company never loses anything.
static func add_racks(w: Dictionary, n: int) -> void:
	var c: Dictionary = w.campus
	var left := n - fill(c, "rack", n)
	while left > 0:
		var id := 0
		for size in ([[16, 12], [12, 12], [12, 6], [8, 6]] if left >= 24 else [[12, 6], [8, 6], [6, 6]]):
			id = attach(c, "server", size[0], size[1])
			if id != 0:
				break
		if id == 0:
			break
		var b := box_of(room(c, id))
		for n_ in maxi(1, ceili(b.get_area() / 60.0)): # one unit for each 60 square metres
			place(c, "cooling", b.position.x + n_ * 2, b.position.y, 0) # behind the first row
		if left >= 24:
			place(c, "cooling", b.position.x, b.end.y - 1, 0)
			place(c, "power", b.end.x - 1, b.position.y, 0)
		left -= fill(c, "rack", left)
	c.away.racks = int(c.away.racks) + left
	settle(w)

static func add_lab(w: Dictionary) -> void:
	var c: Dictionary = w.campus
	var id := attach(c, "lab", 10, 6)
	if id == 0:
		c.away.labs = int(c.away.labs) + 1
	else:
		_furnish(c, room(c, id))
	settle(w)

static func add_desks(w: Dictionary, n: int) -> int:
	var done := fill(w.campus, "desk", n)
	settle(w)
	return done

# ---------- land ----------

static func land_price(w: Dictionary, offer: Dictionary, at := 0) -> float:
	return offer.rect[2] * offer.rect[3] * (Build.LAND_M2[int(w.infra.office)] if at == 0 else Build.SITE_LAND_M2) * w.cfg.costs

static func buy_land(w: Dictionary, index: int, at := 0) -> String:
	var c := Centre.plan(w, at)
	if c.is_empty() or index < 0 or index >= c.offers.size():
		return "That land is no longer for sale."
	var o: Dictionary = c.offers[index]
	if int(o.stage) > int(w.co.stage):
		return "That land is offered at a later company stage."
	var cost := land_price(w, o, at)
	if not Fin.can_pay(w, cost):
		return "There isn't enough cash for that."
	Fin.buy_asset(w, "land" if at == 0 else "site_land", cost, 100000)
	Fin.record(w, "equipment", -cost, "Land bought: {n} m²", {"n": T.num(o.rect[2] * o.rect[3])})
	c.land.append(o.rect)
	c.offers.remove_at(index)
	World.news(w, "company", "The company bought the land next door: {n} m².", {"n": T.num(o.rect[2] * o.rect[3])})
	Progress.award(w, "land")
	return ""

# ---------- the offices a company can move into ----------

static func _empty(level: int, width: int, depth: int) -> Dictionary:
	var c := {"level": level, "next": 1, "rooms": [], "walls": {}, "holes": {}, "items": [], "land": [[0, 0, width, depth]], "blueprints": [], "away": {"desks": 0, "racks": 0, "labs": 0}, "built": 0, "base_m2": 0.0, "all_m2": 0.0, "fx": {}, "team_part": 0.6,
		"offers": [{"rect": [width, 0, width / 2, depth], "stage": mini(level, 4)}, {"rect": [-width / 2, 0, width / 2, depth], "stage": mini(level + 1, 4)}, {"rect": [0, -depth / 2, width, depth / 2], "stage": mini(level + 1, 4)}]}
	return c

static func _lay(c: Dictionary, kind: String, x: int, z: int, w: int, d: int) -> void:
	var cells := []
	for i in w:
		for j in d:
			cells.append(Vector3i(x + i, 0, z + j))
	c.rooms.append({"id": _id(c), "kind": kind, "floor": 0, "cells": cells, "team": "", "name": ""})

## Rooms on both sides of a hall: north and south are lists of [kind, width].
static func _wing(c: Dictionary, x: int, z: int, north: Array, south: Array, wide := 2, depth := 6) -> int:
	var long := 0
	for list in [north, south]:
		var sum := 0
		for r in list:
			sum += int(r[1])
		long = maxi(long, sum)
	_lay(c, "hall", x, z + depth, long, wide)
	for side in 2:
		var at := x
		for r in [north, south][side]:
			if r[0] == "hall":
				_join(c, at, z + depth + wide if side == 1 else z, r[1], depth, Vector3i(at, 0, z + depth))
			else:
				_lay(c, r[0], at, z if side == 0 else z + depth + wide, r[1], depth)
			at += int(r[1])
	return long

## Makes a hall larger instead of putting a second one next to it.
static func _join(c: Dictionary, x: int, z: int, w: int, d: int, hall: Vector3i) -> void:
	for r in c.rooms:
		if r.cells.has(hall):
			for i in w:
				for j in d:
					r.cells.append(Vector3i(x + i, 0, z + j))

static func shell(level: int, desks := 0, racks := 0, labs := 0) -> Dictionary:
	var c := {}
	match level:
		0:
			c = _empty(0, 30, 24)
			_lay(c, "office", 7, 8, 10, 7)
			_lay(c, "store", 17, 8, 5, 7)
		1:
			c = _empty(1, 44, 30)
			_wing(c, 7, 7, [["office", 12], ["office", 12], ["server", 6]], [["meeting", 7], ["exec", 6], ["hall", 8], ["break", 9]])
		2:
			c = _empty(2, 74, 44)
			_wing(c, 8, 14, [["office", 12], ["office", 12], ["office", 12], ["office", 12], ["server", 10]], [["office", 12], ["office", 12], ["meeting", 8], ["hall", 9], ["break", 11], ["exec", 6]])
		3:
			c = _empty(3, 100, 86)
			_lay(c, "hall", 13, 10, 3, 54)
			for i in 3:
				var z := 10 + i * 20
				if i == 2:
					_wing(c, 16, z, [["office", 12], ["office", 12], ["office", 12], ["office", 12], ["server", 12]], [["office", 12], ["meeting", 9], ["hall", 12], ["break", 14], ["exec", 7], ["exec", 6]])
				else:
					_wing(c, 16, z, [["office", 12], ["office", 12], ["office", 12], ["office", 12], ["server", 12]], [["office", 12], ["office", 12], ["office", 12], ["break", 12], ["meeting", 12]])
			_merge_halls(c)
		_:
			c = _empty(4, 134, 122)
			_lay(c, "hall", 18, 10, 3, 94)
			for i in 5:
				var z := 10 + i * 20
				if i == 4:
					_wing(c, 21, z, [["office", 12], ["office", 12], ["office", 12], ["office", 12], ["office", 12], ["server", 12]], [["office", 12], ["meeting", 12], ["hall", 14], ["break", 16], ["exec", 9], ["exec", 9]])
				elif i == 2:
					_wing(c, 21, z, [["office", 12], ["office", 12], ["office", 12], ["office", 12], ["office", 12], ["server", 12]], [["office", 12], ["office", 12], ["office", 12], ["break", 14], ["meeting", 12], ["exec", 10]])
				else:
					_wing(c, 21, z, [["office", 12], ["office", 12], ["office", 12], ["office", 12], ["office", 12], ["server", 12]], [["office", 12], ["office", 12], ["office", 12], ["office", 12], ["break", 12], ["office" if i == 0 else "meeting", 12]])
			_merge_halls(c)
	_openings(c)
	var m := map(c)
	for r in c.rooms:
		_furnish(c, r, m)
	desks -= c.items.filter(func(i): return i.kind == "boss").size()
	c.away.desks = maxi(0, desks - fill(c, "desk", desks))
	var f := measure(c)
	c.base_m2 = f.work_m2
	c.all_m2 = f.m2
	var w := {"campus": c, "infra": {"sites": [], "desks": 0, "places": 0, "rooms": 0, "labs": 0}, "staff": []}
	if racks > 0:
		add_racks(w, racks)
	for i in labs:
		add_lab(w)
	c.fx = measure(c)
	return c

## Halls that touch are one hall.
static func _merge_halls(c: Dictionary) -> void:
	var halls: Array = c.rooms.filter(func(r): return r.kind == "hall")
	for i in range(1, halls.size()):
		halls[0].cells.append_array(halls[i].cells)
		c.rooms.erase(halls[i])
	_split(c, halls[0])

static func _openings(c: Dictionary) -> void:
	var m := map(c)
	for r in c.rooms:
		if r.kind != "hall":
			_finish(c, r, m)
	for r in c.rooms:
		if r.kind == "hall":
			_finish(c, r, m)
	# entrances: glass doors at the front of the building, in the widest outer wall towards the road
	var front := []
	for r in c.rooms:
		if r.kind == "hall" or c.level == 0:
			for cell in r.cells:
				if not m.room.has(cell + DIRS[2]):
					front.append(edge_between(cell, cell + DIRS[2]))
	front.sort_custom(func(a, b): return a.w > b.w if a.w != b.w else a.y < b.y)
	if c.level == 0:
		for x in [18, 19, 20]:
			c.holes[Vector4i(0, x, 0, 15)] = "gate"
		c.holes[Vector4i(0, 9, 0, 15)] = "door"
	else:
		var row: Array = front.filter(func(e): return e.w == front[0].w)
		row.sort_custom(func(a, b): return a.y < b.y)
		for k in [-1, 0]:
			c.holes[row[row.size() / 2 + k]] = "glass"
		for k in [2, 3, 4, -4, -3, -5]:
			var at: int = row.size() / 2 + k
			if at > 0 and at < row.size() - 1:
				c.holes[row[at]] = "pane"

## What belongs in a room when somebody moves in.
static func _furnish(c: Dictionary, r: Dictionary, m := {}) -> void:
	var b := box_of(r)
	var x := b.position.x
	var z := b.position.y
	var w := b.size.x
	var d := b.size.y
	if m.is_empty():
		m = map(c)
	var put := func(kind: String, px: int, pz: int, rot := 0) -> void:
		if kind in ["kitchen", "shelf", "vending", "board", "screen", "art"]: # tall and hanging things don't cover windows
			for e in _back_edges(kind, px, pz, 0, rot):
				if c.holes.get(e, "") == "window":
					c.holes.erase(e)
		place(c, kind, px, pz, rot, 99, m)
	match r.kind:
		"office":
			if c.level == 0:
				put.call("kitchen", x + 6, z, 0)
				put.call("board", x + 1, z, 0)
			else:
				put.call("board", x + 2, z, 0)
			put.call("plant", x, z, 0)
			put.call("plant", x + w - 1, z + d - 1, 0)
			put.call("cabinet", x + w - 1, z, 0)
			put.call("printer", x, z + d - 1, 0)
		"store":
			put.call("locker", x + w - 1, z, 0)
			if c.level == 0:
				put.call("shelf", x, z, 0)
				put.call("sofa", x, z + 3, 3)
		"meeting":
			if w >= 8:
				put.call("round", x + (w - 6) / 2, z + 1, 0)
			else:
				put.call("table", x + (w - 4) / 2, z + 1, 0)
			put.call("screen", x + w - 1, z + 2, 1)
			put.call("screen", x, z + 2, 3)
			put.call("plant", x, z, 0)
			put.call("plant", x + w - 1, z + d - 1, 0)
		"break":
			put.call("dining", x + 1, z + d - 3, 0)
			if w >= 9:
				put.call("dining", x + 5, z + d - 3, 0)
			put.call("kitchen", x + w - 1, z + 1, 1)
			put.call("vending", x + w - 1, z + d - 1, 1)
			put.call("sofa", x, z, 3)
			put.call("plant", x + w - 2, z + d - 1, 0)
			put.call("cooler", x + 2, z, 0)
		"exec":
			put.call("rug", x + 1, z + 3, 0)
			put.call("boss", x + 1, z + d - 3, 2)
			put.call("shelf", x + w - 1, z + 2, 1)
			put.call("plant", x + w - 1, z + d - 1, 0)
			put.call("plant", x, z + d - 1, 0)
			put.call("art", x, z + 2, 3)
		"server":
			for i in clampi(ceili(int(C.OFFICES[int(c.level)].slots) / float(Build.RACK_CARDS)), 1, 3):
				if not c.items.any(func(it): return it.kind == "locker") or i > 0:
					put.call("locker", x + 1 + i, z + 1, 0)
			put.call("cooling", x, z, 0)
		"lab":
			put.call("bench", x, z, 0)
			put.call("bench", x + 3, z, 0)
			put.call("bench", x, z + d - 2, 2)
			put.call("bench", x + w - 3, z + d - 2, 2)
			put.call("cabinet", x + w - 1, z, 0)
			put.call("plant", x + w - 1, z + 2, 0)
		"hall":
			var along := 0
			for cell in r.cells:
				if m.room.has(cell + DIRS[3]) and not m.room.get(cell + DIRS[3], 0) == int(r.id) and posmod(cell.x, 9) == 4 and along < 26:
					put.call("plant", cell.x, cell.z, 0)
					along += 1
				elif posmod(cell.x, 23) == 9 and m.room.get(cell + DIRS[3], 0) != int(r.id) and along < 26:
					put.call("cooler", cell.x, cell.z, 0)
			if c.level >= 1: # the reception, in the wide part near the entrance
				var low := -999
				for cell in r.cells:
					low = maxi(low, cell.z)
				var part: Array = r.cells.filter(func(cell): return cell.z == low)
				var from := 9999
				var to := -9999
				for cell in part:
					from = mini(from, cell.x)
					to = maxi(to, cell.x)
				put.call("reception", (from + to) / 2 - 1, low - 4, 2)
				put.call("sofa", from, low - 2, 3)
				put.call("sofa", to, low - 2, 1)
				put.call("bush", from, low, 0)
				put.call("plant", to, low, 0)
