class_name Building
extends Node3D
## Draws a layout from Campus: floors, walls, doors, windows and furniture.
## It only reads the layout; nothing here changes the company.

const HIGH := 2.7
const LOW := 0.95
const THICK := 0.16
const CAP := Color("2c2d30")
const FACADE := Color("77808f", 0.0)
const FLOORS := {"carpet": 0.0, "stone": 1.0, "wood": 2.0, "tile": 3.0, "concrete": 4.0}
const FLOOR_COLOR := {"living": Color("a8784f"), "cook": Color("b9b2a4"), "sleep": Color("7d8aa3"), "wash": Color("d3dfe2"), "museum": Color("9a6b45"), "office": Color("6b7680"), "hall": Color("c3b09a"), "meeting": Color("8f6243"), "break": Color("a9744c"), "exec": Color("6d4630"), "lab": Color("dfe6e8"), "server": Color("b9c0c4"), "store": Color("8c9095"), "workshop": Color("9a958a"), "guard": Color("5c6b80"), "noc": Color("36465c"), "plant": Color("a3adb1"), "power": Color("a39e92"), "class": Color("7d8f6e"), "gym": Color("4f5a66")}

const STOREY := 3.0 # from one floor to the next
const ROOF := Color("95928c")

var co := {} # the company that lives here: its colour and its name
var campus := {}
var low := false # walls cut low, to look inside
var level := 0 # the floor that is open; those below it are closed, those above it hidden
var roofed := false # the whole building from outside
var _floors := [] # [{node, shell, items: {"kind look": MultiMeshInstance3D}, doors: [...]}]
var _where := {} # item id -> [MultiMesh, index]
var _state := {} # item id -> Color given to the shader
var _map := {}
var _kinds := {}
var _paints := {} # rooms whose walls have a colour of their own
var _face := FACADE
var _sign: Node3D
var _doors := [] # of the floor being built: [{node, leaf, kind, pos, open}]
var _node: Node3D
var _rotors := [] # blades of wind turbines, which turn
var _made := {} # finished meshes, so that floors which stay as they are need no new one

func show_campus(c: Dictionary) -> void:
	campus = c
	refresh()

## Draws everything again: the layout, the open floor or the height of the walls changed.
func refresh() -> void:
	_map = Campus.map(campus)
	_kinds = {}
	_paints = {}
	_face = Style.wall_color(campus, co.get("color", Game.w.co.color if Game.w.has("co") else "257de0"))
	if _sign != null:
		_sign.queue_free()
		_sign = null
	if (co or Game.w.has("co")) and not campus.get("under", false):
		_sign = Yard.sign_of(campus, {"co": co} if co else Game.w, roofed)
		add_child(_sign)
	for r in campus.rooms:
		_kinds[int(r.id)] = r.kind
		if r.get("paint", "") != "":
			_paints[int(r.id)] = Color(r.paint)
	for f in _floors:
		f.node.queue_free()
	_floors = []
	var top := Campus.floors(campus)
	for f in (top + 1 if roofed or level >= top else level + 1): # what lies on the highest roof has a level of its own
		_node = Node3D.new()
		_node.position.y = f * STOREY
		add_child(_node)
		_doors = []
		var shell := MeshInstance3D.new()
		var closed := roofed or f < level
		var key := _key(f, closed)
		if not _made.has(key):
			if _made.size() > 30:
				_made.clear()
			_made[key] = _shell(f, closed)
		shell.mesh = _made[key]
		_add_doors(f, closed)
		_node.add_child(shell)
		_floors.append({"node": _node, "shell": shell, "items": {}, "doors": _doors})
	show_items()

# ---------- walls and floors ----------

func _paint(room: int) -> Color:
	if room == 0:
		return _face
	return _paints.get(room, Color(Build.ROOMS[_kinds[room]].wall))

## Everything the mesh of a floor depends on.
func _key(f: int, closed: bool) -> int:
	var on := func(d: Dictionary) -> Array:
		var out := []
		for e in d:
			if e.z == f:
				out.append([e, d[e]])
		return out
	return hash([f, closed, low, campus.rooms.filter(func(r): return int(r.floor) == f or (closed and int(r.floor) == f + 1)).map(func(r): return [r.id, r.kind, r.cells, r.get("paint", ""), r.get("tiles", "")]), _face, Style.of(campus), on.call(campus.walls), on.call(campus.holes),
		campus.items.filter(func(i): return Build.ITEMS[i.kind].has("climb")).map(func(i): return [i.id, i.kind, i.x, i.z, i.rot, i.floor]), _map.shaft.keys().filter(func(cell): return cell.y == f), campus.items.filter(func(i): return int(i.floor) == f + 1 and Build.ITEMS[i.kind].get("roof", false)).map(func(i): return [i.x, i.z, i.rot]) if closed else []])

## Frames, doors and lift doors of a floor.
func _add_doors(f: int, closed: bool) -> void:
	var high := STOREY if closed else (LOW if low else HIGH)
	var all := {}
	for e in campus.holes:
		if e.z == f:
			all.get_or_add(campus.holes[e], []).append(_place_of_wall(e))
			if Build.HOLES[campus.holes[e]].through:
				_door(campus.holes[e], all[campus.holes[e]][-1], minf(GAPS[campus.holes[e]][1], high))
	for k in all:
		var n := MultiMeshInstance3D.new()
		n.multimesh = MultiMesh.new()
		n.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		n.multimesh.mesh = _frame(k, high)
		n.multimesh.instance_count = all[k].size()
		for i in all[k].size():
			n.multimesh.set_instance_transform(i, all[k][i])
		_node.add_child(n)
	for i in campus.items:
		if i.kind == "lift" and f >= int(i.floor):
			_lift_door(i, f)

## x along the wall from 0 to 1, z across it.
static func _place_of_wall(e: Vector4i) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(e.y, 0, e.w)) if e.x == 0 else Transform3D(Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(1, 0, 0)), Vector3(e.y, 0, e.w))

static func _along(e: Vector4i, n: int) -> Vector4i:
	return e + (Vector4i(0, n, 0, 0) if e.x == 0 else Vector4i(0, 0, 0, n))

## Joins edges in a straight line that are alike: edges maps each one to what it is; null never joins.
## breaks: corners where a line has to end. Returns [[first edge, length], ...]
static func _runs(edges: Dictionary, breaks: Dictionary) -> Array:
	var out := []
	for e in edges:
		var kind: Variant = edges[e]
		if kind != null and not breaks.has(Vector2i(e.y, e.w)) and edges.has(_along(e, -1)) and edges[_along(e, -1)] == kind:
			continue # not the first of its line
		var n := 1
		if kind != null:
			while true:
				var next := _along(e, n)
				if breaks.has(Vector2i(next.y, next.w)) or not edges.has(next) or edges[next] != kind:
					break
				n += 1
		out.append([e, n])
	return out

## Cells of one height as few rectangles.
static func _tiles(m: Mold, cells: Dictionary, y: float, c: Color) -> void:
	var left := cells.duplicate()
	for cell in cells:
		if not left.has(cell):
			continue
		var from: Vector3i = cell
		while left.has(from - Vector3i(1, 0, 0)): from.x -= 1
		var w := 1
		while left.has(from + Vector3i(w, 0, 0)): w += 1
		var d := 1
		while range(w).all(func(k): return left.has(from + Vector3i(k, 0, d))): d += 1
		for k in w:
			for j in d:
				left.erase(from + Vector3i(k, 0, j))
		m.quad([Vector3(from.x, y, from.z), Vector3(from.x + w, y, from.z), Vector3(from.x + w, y, from.z + d), Vector3(from.x, y, from.z + d)], [Vector3.UP], c)

func _shell(f: int, closed: bool) -> ArrayMesh:
	var m := Mold.new()
	for r in campus.rooms:
		if int(r.floor) != f:
			continue
		m.on("floor")
		var tiles: String = r.get("tiles", "")
		m.glow = FLOORS[tiles if tiles != "" else Build.ROOMS[r.kind].floor]
		var cells := {}
		for cell in r.cells:
			if not _map.shaft.has(cell): # open above stairs and in the lift shaft
				cells[cell] = true
		_tiles(m, cells, 0.02, Color(Style.TONES[tiles]) if tiles != "" else FLOOR_COLOR[r.kind])
	m.glow = 0.0
	var high := STOREY if closed else (LOW if low else HIGH)
	var edges := {}
	for r in campus.rooms:
		if int(r.floor) != f:
			continue
		var id := int(r.id)
		var bare: bool = campus.walls.is_empty()
		for cell in r.cells:
			for d in Campus.DIRS:
				if _map.room.get(cell + d, 0) != id: # where one room ends, a wall stands
					edges[Campus.edge_between(cell, cell + d)] = true
				elif not bare:
					var e := Campus.edge_between(cell, cell + d)
					if campus.walls.has(e):
						edges[e] = true
	# corners: every end of a wall, except in the middle of a straight one
	var ends := {}
	for e in edges:
		var s := Campus.sides(e)
		edges[e] = null if campus.holes.has(e) else [_paint(_map.room.get(s[0], 0)), _paint(_map.room.get(s[1], 0))]
	for e in edges:
		for k in 2:
			var v := Vector2i(e.y, e.w) + (Vector2i(k, 0) if e.x == 0 else Vector2i(0, k))
			var before: Variant = edges.get(Vector4i(e.x, v.x - (1 if e.x == 0 else 0), f, v.y - (0 if e.x == 0 else 1)))
			var after: Variant = edges.get(Vector4i(e.x, v.x, f, v.y))
			if before == null or after == null or before != after or edges.has(Vector4i(1 - e.x, v.x, f, v.y)) or edges.has(Vector4i(1 - e.x, v.x - (0 if e.x == 0 else 1), f, v.y - (1 if e.x == 0 else 0))):
				ends[v] = true
	for run in _runs(edges, ends):
		var s := Campus.sides(run[0])
		_panel(m, run[0], _paint(_map.room.get(s[0], 0)), _paint(_map.room.get(s[1], 0)), campus.holes.get(run[0], ""), high, run[1])
	for v in ends:
		_post(m, v, f, _map, edges, high)
	if closed:
		_roof(m, f, edges)
	for i in campus.items:
		if i.kind == "stairs" and int(i.floor) == f - 1:
			_railing(m, i, f)
	return m.mesh(Mats.all()) if m.parts else null

## A flat roof with a low wall around it, over everything that has no floor above.
func _roof(m: Mold, f: int, edges: Dictionary) -> void:
	var up := Vector3i(0, 1, 0)
	var top: String = Style.of(campus).roof
	for r in campus.rooms:
		if int(r.floor) == f:
			var cells := {}
			for cell in r.cells:
				if not _map.room.has(cell + up):
					cells[cell] = true
			m.on("floor")
			m.glow = 2.0 if top == "deck" else (4.0 if top == "white" else 7.0)
			_tiles(m, cells, STOREY + 0.012, {"white": Color("d9dcdd"), "lawn": Color("5c8443"), "deck": Color("9c7350")}.get(top, ROOF))
			if top in ["lawn", "deck"]:
				m.glow = 0.0
				m.on("solid")
				Yard.on_roof(m, top, cells, STOREY + 0.02, int(r.id))
	m.glow = 0.0
	m.on("solid")
	m.look(0.9)
	var rim := {}
	for e in edges:
		var s := Campus.sides(e)
		var a: bool = _map.room.has(s[0])
		if not (a and _map.room.has(s[1])) and not _map.room.has((s[0] if a else s[1]) + up):
			rim[e] = true
	for run in _runs(rim, {}):
		var e: Vector4i = run[0]
		var long: float = run[1]
		var mid := Vector3(e.y + long / 2.0, STOREY + 0.17, e.w) if e.x == 0 else Vector3(e.y, STOREY + 0.17, e.w + long / 2.0)
		m.box(mid, Vector3(long + THICK, 0.34, THICK + 0.05) if e.x == 0 else Vector3(THICK + 0.05, 0.34, long + THICK), Color("6d747c"), 0.0)
		m.look(0.45, 0.55).box(mid + Vector3(0, 0.185, 0), Vector3(long + THICK + 0.06, 0.035, THICK + 0.13) if e.x == 0 else Vector3(THICK + 0.13, 0.035, long + THICK + 0.06), Color("9aa2aa"), 0.0) # a sheet of metal on top
		m.look(0.9)
	for r in campus.rooms: # air conditioning and a skylight for larger rooms
		if int(r.floor) != f or r.cells.size() < 24:
			continue
		var mid := Campus.box_of(r).get_center()
		var free := true
		for dx in range(-2, 2):
			for dz in range(-1, 1):
				var cell := Vector3i(mid.x + dx, f, mid.y + dz)
				free = free and _map.room.get(cell, 0) == int(r.id) and not _map.room.has(cell + up) and not _map.item.has(cell + up)
		if free and not top in ["lawn", "deck"]:
			var at := Vector3(mid.x, STOREY, mid.y)
			if int(r.id) % 3 == 0:
				m.look(0.8).box(at + Vector3(0, 0.1, 0), Vector3(3.0, 0.2, 1.4), Color("5d646d"), 0.02)
				m.look(0.12, 0.2).box(at + Vector3(0, 0.22, 0), Vector3(2.8, 0.06, 1.2), Color("6d93a8"), 0.02)
			else:
				m.look(0.6, 0.25).box(at + Vector3(0, 0.47, 0), Vector3(1.9, 0.76, 1.1), Color("c3c8cc"), 0.03)
				for x in [-0.75, 0.75]:
					m.look(0.7).box(at + Vector3(x, 0.05, 0), Vector3(0.12, 0.1, 1.2), Color("4a4f55"), 0.01)
				for k in 6: # slots at its side
					for z in [-1.0, 1.0]:
						m.look(0.7).box(at + Vector3(0, 0.24 + k * 0.085, z * 0.552), Vector3(1.6, 0.035, 0.01), Color("6d757c"), 0.0)
				for x in [-0.45, 0.45]:
					Works._fan(m, at + Vector3(x, 0.86, 0), 0.36, true)
				m.look(0.5, 0.5).box(at + Vector3(1.5, 0.14, 0.2), Vector3(1.2, 0.2, 0.24), Color("a4acb3"), 0.02)

## Around the opening above stairs; open where people arrive.
func _railing(m: Mold, i: Dictionary, f: int) -> void:
	var feet := {}
	for cell in Campus.cells_of(i.kind, i.x, i.z, f, i.rot):
		feet[cell] = true
	var ends := {}
	for s in Campus.steps(_map.room, i):
		if s.cell.y == f:
			ends[Campus.edge_between(s.cell, s.foot)] = true
	for cell in feet:
		for d in Campus.DIRS:
			var e := Campus.edge_between(cell, cell + d)
			if feet.has(cell + d) or Campus.has_wall(campus, _map, e):
				continue
			var a := Vector3(e.y, 0, e.w)
			var b := a + (Vector3(1, 0, 0) if e.x == 0 else Vector3(0, 0, 1))
			m.on("solid")
			m.look(0.85) # the edge of the ceiling
			m.quad([a + Vector3(0, 0.02, 0), b + Vector3(0, 0.02, 0), b - Vector3(0, 0.3, 0), a - Vector3(0, 0.3, 0)], [Vector3(-d.x, 0, -d.z)], Color("d3d7db"))
			if ends.has(e):
				continue
			var shift := Vector3(d.x, 0, d.z) * 0.04
			m.look(0.4, 0.6)
			m.rod(a + shift, a + shift + Vector3(0, 1.0, 0), 0.022, Color("2b3038"), 8)
			m.rod(b + shift, b + shift + Vector3(0, 1.0, 0), 0.022, Color("2b3038"), 8)
			m.rod(a + shift + Vector3(0, 1.0, 0), b + shift + Vector3(0, 1.0, 0), 0.03, Color("2b3038"), 8)
			m.on("glass").quad([a + shift + Vector3(0, 0.1, 0), b + shift + Vector3(0, 0.1, 0), b + shift + Vector3(0, 0.92, 0), a + shift + Vector3(0, 0.92, 0)], [Vector3(d.x, 0, d.z)], Color.WHITE)
	m.on("solid")

## Two halves that slide apart when somebody gets on or off.
func _lift_door(i: Dictionary, f: int) -> void:
	if f > int(i.floor) and not _map.shaft.has(Vector3i(i.x, f, i.z)):
		return
	var hinge := Node3D.new()
	hinge.transform = place_of(i.kind, i.x, i.z, i.rot)
	var leaves := []
	for s in [-1.0, 1.0]:
		var key := "lift %d" % s
		if not _leaves.has(key):
			var m := Mold.new()
			m.look(0.32, 0.75).box(Vector3(s * 0.3, 1.05, 0.9), Vector3(0.595, 2.06, 0.045), Color("aab1b8"), 0.006)
			_leaves[key] = m.mesh(Mats.all())
		var n := MeshInstance3D.new()
		n.mesh = _leaves[key]
		hinge.add_child(n)
		leaves.append(n)
	_node.add_child(hinge)
	_doors.append({"node": hinge, "leaf": leaves[0], "other": leaves[1], "kind": "lift", "pos": hinge.transform * Vector3(0, 0, 1.0), "open": 0.0})

## A wall: two painted faces, a dark top, and whatever opening it has.
func _panel(m: Mold, e: Vector4i, a: Color, b: Color, hole: String, high: float, long := 1) -> void:
	var t := THICK / 2.0
	# a faces -z, b faces +z
	m.at = _place_of_wall(e)
	var gaps := []
	if hole != "":
		gaps = GAPS[hole]
	var from := t
	var to := long - t
	var solid := [[0.0, high]]
	if gaps:
		solid = []
		if gaps[0] > 0.0:
			solid.append([0.0, minf(gaps[0], high)])
		if gaps[1] < high:
			solid.append([gaps[1], high])
	m.on("wall")
	m.look(0.8)
	for s in solid:
		m.quad([Vector3(from, s[0], -t), Vector3(to, s[0], -t), Vector3(to, s[1], -t), Vector3(from, s[1], -t)], [Vector3(0, 0, -1)], a)
		m.quad([Vector3(from, s[0], t), Vector3(to, s[0], t), Vector3(to, s[1], t), Vector3(from, s[1], t)], [Vector3(0, 0, 1)], b)
	m.on("solid")
	m.look(0.85)
	if gaps and (gaps[0] > 0.0 or gaps[1] < high):
		for s in solid: # the inside of the opening
			var y: float = s[1] if s[0] == 0.0 else s[0]
			m.quad([Vector3(from, y, -t), Vector3(to, y, -t), Vector3(to, y, t), Vector3(from, y, t)], [Vector3(0, 1 if s[0] == 0.0 else -1, 0)], Color("dfe2e5"))
	if not gaps or gaps[1] < high:
		m.quad([Vector3(from, high, -t), Vector3(to, high, -t), Vector3(to, high, t), Vector3(from, high, t)], [Vector3.UP], CAP)
	m.at = Transform3D.IDENTITY

## From where to where a door or window opens a wall.
const GAPS := {"door": [0.0, 2.1], "glass": [0.0, 2.35], "gate": [0.0, 2.35], "window": [0.9, 2.2], "pane": [0.12, 2.45]}
static var _frames := {}

## The frame and glass of an opening, as one mesh for all of its kind.
static func _frame(hole: String, high: float) -> ArrayMesh:
	var key := "%s %.2f" % [hole, high]
	if _frames.has(key):
		return _frames[key]
	var m := Mold.new()
	var from := THICK / 2.0
	var to := 1.0 - from
	var gaps: Array = GAPS[hole]
	var top: float = minf(gaps[1], high)
	var frame := Color("e6e8ea") if hole in ["window", "door"] else Color("2a2f36")
	m.look(0.55)
	if top > gaps[0] + 0.1:
		for x in [from + 0.025, to - 0.025]:
			m.box(Vector3(x, (gaps[0] + top) / 2.0, 0), Vector3(0.05, top - gaps[0], THICK + 0.03), frame, 0.004)
		if top == gaps[1]:
			m.box(Vector3(0.5, top - 0.02, 0), Vector3(to - from, 0.045, THICK + 0.03), frame, 0.004)
		if gaps[0] > 0.0:
			m.box(Vector3(0.5, gaps[0] + 0.015, 0), Vector3(to - from + 0.04, 0.035, THICK + (0.12 if hole == "window" else 0.03)), frame, 0.006)
	if hole in ["window", "pane"] and top > gaps[0] + 0.1:
		m.on("glass")
		m.quad([Vector3(from, gaps[0], 0), Vector3(to, gaps[0], 0), Vector3(to, top, 0), Vector3(from, top, 0)], [Vector3(0, 0, 1)], Color.WHITE)
		m.on("solid")
		if hole == "window":
			m.box(Vector3(0.5, (gaps[0] + top) / 2.0, 0), Vector3(0.03, top - gaps[0], 0.035), frame, 0.004)
	_frames[key] = m.mesh(Mats.all())
	return _frames[key]

static var _leaves := {}

static func _leaf(kind: String, high: float) -> ArrayMesh:
	var key := "%s %.2f" % [kind, high]
	if _leaves.has(key):
		return _leaves[key]
	var m := Mold.new()
	var w := 1.0 - THICK - 0.1
	match kind:
		"door":
			m.look(0.5).box(Vector3(w / 2.0, high / 2.0, 0), Vector3(w, high - 0.05, 0.045), Color("7d6a5a"), 0.006)
			if high > 1.4:
				m.look(0.5).box(Vector3(w / 2.0, high * 0.72, 0), Vector3(w * 0.62, high * 0.36, 0.052), Color("8c7867"), 0.006)
			m.look(0.25, 0.9).rod(Vector3(w - 0.13, minf(1.02, high - 0.08), -0.075), Vector3(w - 0.02, minf(1.02, high - 0.08), -0.075), 0.012, Color("c8ccd0"))
			m.rod(Vector3(w - 0.13, minf(1.02, high - 0.08), 0.075), Vector3(w - 0.02, minf(1.02, high - 0.08), 0.075), 0.012, Color("c8ccd0"))
		"glass":
			m.look(0.35, 0.6)
			for x in [0.03, w - 0.03]:
				m.box(Vector3(x, high / 2.0, 0), Vector3(0.055, high - 0.05, 0.04), Color("2a2f36"), 0.006)
			for y in [0.06, high - 0.06]:
				m.box(Vector3(w / 2.0, y, 0), Vector3(w, 0.08, 0.04), Color("2a2f36"), 0.006)
			m.rod(Vector3(w - 0.12, 0.85 * minf(1.0, high / 1.3), 0.06), Vector3(w - 0.12, 1.25 * minf(1.0, high / 1.4), 0.06), 0.014, Color("c8ccd0"))
			m.on("glass").quad([Vector3(0.05, 0.08, 0), Vector3(w - 0.05, 0.08, 0), Vector3(w - 0.05, high - 0.08, 0), Vector3(0.05, high - 0.08, 0)], [Vector3(0, 0, 1)], Color.WHITE)
		"gate":
			for k in int(high / 0.29):
				m.look(0.5, 0.35).box(Vector3(w / 2.0, 0.15 + k * 0.29, 0), Vector3(w + 0.1, 0.275, 0.05), Color("b9c0c7"), 0.02)
	_leaves[key] = m.mesh(Mats.all())
	return _leaves[key]

func _door(kind: String, place: Transform3D, high: float) -> void:
	var n := MeshInstance3D.new()
	n.mesh = _leaf(kind, high)
	var hinge := Node3D.new()
	hinge.transform = place * Transform3D(Basis.IDENTITY, Vector3(THICK / 2.0 + 0.05, 0, 0))
	hinge.add_child(n)
	_node.add_child(hinge)
	_doors.append({"node": hinge, "leaf": n, "kind": kind, "pos": (place * Vector3(0.5, 0, 0)), "open": 0.0})

## A corner post fills the gap where walls meet; its open sides take the colour of the room they face.
func _post(m: Mold, v: Vector2i, f: int, map: Dictionary, edges: Dictionary, high: float) -> void:
	var t := THICK / 2.0
	var w := [edges.has(Vector4i(1, v.x, f, v.y - 1)), edges.has(Vector4i(0, v.x, f, v.y)), edges.has(Vector4i(1, v.x, f, v.y)), edges.has(Vector4i(0, v.x - 1, f, v.y))] # north, east, south, west
	var dirs := [Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0)]
	var cells := [Vector3i(v.x, f, v.y - 1), Vector3i(v.x, f, v.y), Vector3i(v.x - 1, f, v.y), Vector3i(v.x - 1, f, v.y - 1)]
	var at := Vector3(v.x, 0, v.y)
	m.on("wall")
	for i in 4:
		if w[i]:
			continue
		var n: Vector3 = dirs[i]
		var s := Vector3(-n.z, 0, n.x) * t
		var c := _paint(map.room.get(cells[i], 0))
		m.quad([at + n * t - s, at + n * t + s, at + n * t + s + Vector3(0, high, 0), at + n * t - s + Vector3(0, high, 0)], [n], c)
	m.on("solid")
	m.look(0.85)
	m.quad([at + Vector3(-t, high, -t), at + Vector3(t, high, -t), at + Vector3(t, high, t), at + Vector3(-t, high, t)], [Vector3.UP], CAP)

# ---------- furniture ----------

static func place_of(kind: String, x: int, z: int, rot: int) -> Transform3D:
	var s := Campus.size_of(kind, rot)
	return Transform3D(Basis(Vector3.UP, -PI / 2.0 * rot), Vector3(x + s.x / 2.0, 0.02, z + s.y / 2.0))

static func look_of(i: Dictionary) -> int:
	if i.kind in ["y_figure", "m_face"]: # it changes with the character
		var p := Persona.of(Game.w)
		return hash([p.shape, p.eyes, p.mouth, p.extra, p.color, p.light]) % 100000
	return int(i.id) * 7 % Kit.looks(i.kind)

func show_items() -> void:
	_where = {}
	for x in _rotors:
		x.node.queue_free()
	_rotors = []
	_map = Campus.map(campus)
	for f in _floors.size():
		var groups := {}
		for i in campus.items:
			if int(i.floor) == f or (i.kind == "lift" and f > int(i.floor) and _map.shaft.get(Vector3i(i.x, f, i.z), 0) == int(i.id)):
				groups.get_or_add("%s %d" % [i.kind, look_of(i)], []).append(i)
		var items: Dictionary = _floors[f].items
		for k in items.keys():
			if not groups.has(k):
				items[k].queue_free()
				items.erase(k)
		for k in groups:
			var list: Array = groups[k]
			if not items.has(k):
				var n := MultiMeshInstance3D.new()
				n.multimesh = MultiMesh.new()
				n.multimesh.transform_format = MultiMesh.TRANSFORM_3D
				n.multimesh.use_custom_data = true
				n.multimesh.mesh = Kit.item(list[0].kind, look_of(list[0]))
				_floors[f].node.add_child(n)
				items[k] = n
			var mm: MultiMesh = items[k].multimesh
			mm.instance_count = list.size()
			for x in list.size():
				var i: Dictionary = list[x]
				mm.set_instance_transform(x, place_of(i.kind, i.x, i.z, i.rot))
				_where[int(i.id)] = [mm, x]
				if Works.HUBS.has(i.kind):
					_add_rotor(i, _floors[f].node)
				mm.set_instance_custom_data(x, _state.get(int(i.id), _rest(i)))

func _add_rotor(i: Dictionary, parent: Node3D) -> void:
	var n := MeshInstance3D.new()
	n.mesh = Works.rotor(i.kind)
	var hub: Array = Works.HUBS[i.kind]
	n.transform = place_of(i.kind, i.x, i.z, i.rot) * Transform3D(Basis(Vector3(0, 0, 1), int(i.id) * 0.9), Vector3(0, hub[0], hub[1]))
	parent.add_child(n)
	_rotors.append({"node": n, "fast": 3.4 / sqrt(hub[2])})

func blow(wind: float, delta: float) -> void:
	for x in _rotors:
		x.node.rotate_object_local(Vector3(0, 0, 1), -wind * x.fast * delta)

func _rest(i: Dictionary) -> Color:
	return Color(0.0, fmod(int(i.id) * 0.137, 1.0), 0.5, 0)

## What the lights and screens of a piece show: see Mats.screen() and Mats.led().
func set_state(id: int, on: float, mode := 0.5) -> void:
	var c := Color(on, fmod(id * 0.137, 1.0), mode, 0)
	if _state.get(id, Color(-1, 0, 0, 0)) != c and _where.has(id):
		_state[id] = c
		_where[id][0].set_instance_custom_data(_where[id][1], c)

## Doors open for whoever is near and close again behind them. Points are places in Paths; riders use a lift.
func swing(people: PackedVector2Array, riders: PackedVector2Array, delta: float) -> void:
	for f in _floors.size():
		for d in _floors[f].doors:
			var near := false
			var at := Vector2(d.pos.x + f * Paths.SHIFT, d.pos.z)
			for p in (riders if d.kind == "lift" else people):
				if p.distance_squared_to(at) < 1.5:
					near = true
					break
			var goal := 1.0 if near else 0.0
			if absf(d.open - goal) < 0.001:
				continue
			d.open = move_toward(d.open, goal, delta * 3.2)
			var t := smoothstep(0.0, 1.0, d.open)
			match d.kind:
				"gate":
					d.leaf.position.y = t * 2.1 if not low else 0.0
					d.leaf.scale.y = 1.0 - t * 0.85
				"lift":
					d.leaf.position.x = -t * 0.5
					d.other.position.x = t * 0.5
				_:
					d.leaf.rotation.y = -t * 1.45
