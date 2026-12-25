class_name Builder
extends Node3D
## Building mode. The player changes a draft of the building; nothing is paid
## and nothing real changes until the work is ordered. Every step can be undone.

signal changed ## the draft, the tool or the bill is different

const GOOD := Color(0.25, 0.85, 0.5, 0.42)
const BAD := Color(0.95, 0.28, 0.22, 0.45)

var view: WorldView
var on := false
var draft := {}
var tool := "select" # select, room, wall, hole, item, print, erase
var option := "" # which room, door, item or blueprint
var rot := 0
var bill := {}
var trouble := []
var hint := "" # what the pointer would do
var _undo := []
var _redo := []
var _ghost: MultiMeshInstance3D # one piece; the shaders of screens and lights need its custom data
var _plan: MeshInstance3D
var _grid: MeshInstance3D
var _price: Label3D
var _from := Vector2i.ZERO
var _drag := false
var _hold := 0 # item being moved
var _last := Vector2.ZERO
var _below := {} # cells with a room on the floor below

func _init() -> void:
	_ghost = MultiMeshInstance3D.new()
	_ghost.multimesh = MultiMesh.new()
	_ghost.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_ghost.multimesh.use_custom_data = true
	_ghost.multimesh.instance_count = 1
	_ghost.visible = false
	_plan = MeshInstance3D.new()
	_grid = MeshInstance3D.new()
	_price = Label3D.new()
	for n in [_ghost, _plan, _grid]:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
	_price.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_price.no_depth_test = true
	_price.fixed_size = true
	_price.pixel_size = 0.00052
	_price.font_size = 28
	_price.outline_size = 12
	_price.outline_modulate = Color(0.04, 0.07, 0.11, 0.95)
	add_child(_price)
	visible = false

## The building as it stands, without the plan.
func _real() -> Dictionary:
	return Centre.plan(Game.w, view.place)

func open() -> void:
	draft = _real().duplicate(true)
	_undo = []
	_redo = []
	on = true
	visible = true
	tool = "select"
	option = ""
	view.building.low = true
	view.crowd.visible = false
	view.choose("", 0)
	view.show_heat()
	view.show_alarms()
	view.level = mini(view.level, Campus.floors(draft) - 1) # from the roof to the highest floor
	view._apply_level()
	_lay_grid()
	_refresh(true)

func close() -> void:
	on = false
	visible = false
	draft = {}
	view.building.low = false
	view.crowd.visible = true
	view._key = ""
	if Game.w.is_empty(): # the game itself is being left
		return
	view.level = mini(view.level, Campus.floors(_real()) - 1)
	view.choose("", 0)
	view.sync(Game.w)
	changed.emit()

## Pays for the draft. Stays open when something is wrong with it.
func order() -> bool:
	var err := Campus.build(Game.w, draft, view.place) if view.place != Abode.HERE else Abode.build(Game.w, draft)
	if err == "":
		close()
	Game.act(err, "The building work is done.")
	return err == ""

## A blueprint of the player's own costs nothing and is kept at once, whatever becomes of the plan.
func keep(p: Dictionary) -> void:
	for c in [_real(), draft] + _undo + _redo:
		c.get_or_add("blueprints", []).append(p.duplicate(true))
	changed.emit()

func dirty() -> bool:
	return not _undo.is_empty()

func choose(tool_: String, option_ := "") -> void:
	tool = tool_
	option = "wall" if tool_ == "looks" and option_ == "" else option_
	rot = 0
	_drag = false
	_hold = 0
	view.choose("", 0)
	_clear()
	changed.emit()

func cancel() -> void:
	if _drag or _hold:
		_drag = false
		_hold = 0
		_clear()
	elif tool != "select":
		choose("select")
	else:
		view.choose("", 0)

func undo() -> void:
	if _undo:
		_redo.append(draft)
		draft = _undo.pop_back()
		_refresh(true)

func redo() -> void:
	if _redo:
		_undo.append(draft)
		draft = _redo.pop_back()
		_refresh(true)

## Tries a change on a copy; keeps it when it worked. work gets the draft and returns "" or an error.
func change(work: Callable, whole := true) -> bool:
	var before: Dictionary = draft.duplicate(true)
	var err: String = work.call(draft)
	if err != "":
		draft = before
		Game.said.emit(T.t(err), true)
		return false
	_undo.append(before)
	if _undo.size() > 80:
		_undo.pop_front()
	_redo = []
	_refresh(whole)
	return true

func _refresh(whole: bool) -> void:
	bill = Campus.bill(Game.w, _real(), draft)
	trouble = Campus.trouble(Game.w, draft)
	if view.level > view.highest():
		view.level = view.highest()
		view._apply_level()
	if whole or view.level > 0: # what lies on a roof changes the roof too
		_lay_grid()
		view.building.show_campus(draft)
	else:
		view.building.campus = draft
		view.building.show_items()
	view.mark()
	changed.emit()

## Another floor is in view.
func floor_changed() -> void:
	_drag = false
	_hold = 0
	_clear()
	_lay_grid()
	view.building.show_campus(draft)
	changed.emit()

func _lay_grid() -> void:
	for n in [_plan, _grid, _ghost]:
		n.position.y = view.level * Building.STOREY
	var m := Mold.new()
	m.on("grid")
	var c := _real()
	_below = {}
	if view.level > 0: # only where there is a room below
		for r in draft.rooms:
			if int(r.floor) == view.level - 1:
				for cell in r.cells:
					_below[Vector2i(cell.x, cell.z)] = true
					m.quad([Vector3(cell.x, 0.05, cell.z), Vector3(cell.x + 1, 0.05, cell.z), Vector3(cell.x + 1, 0.05, cell.z + 1), Vector3(cell.x, 0.05, cell.z + 1)], [Vector3.UP], Color(1, 1, 1, 0.7))
		_grid.mesh = m.mesh({"grid": Mats.grid()}) if m.parts else null
		return
	for r in c.land:
		m.quad([Vector3(r[0], 0.035, r[1]), Vector3(r[0] + r[2], 0.035, r[1]), Vector3(r[0] + r[2], 0.035, r[1] + r[3]), Vector3(r[0], 0.035, r[1] + r[3])], [Vector3.UP], Color(1, 1, 1, 0.55))
	_grid.mesh = m.mesh({"grid": Mats.grid()})

func _clear() -> void:
	_ghost.visible = false
	_plan.mesh = null
	_price.text = ""
	hint = ""

# ---------- pointer ----------

func _ground(p: Vector2, y := 0.0) -> Vector2:
	var o := view.rig.camera.project_ray_origin(p)
	var d := view.rig.camera.project_ray_normal(p)
	if d.y > -0.01:
		return Vector2.INF
	var q := o + d * ((y + view.level * Building.STOREY - o.y) / d.y)
	return Vector2(q.x, q.z)

func _stage() -> int:
	return 99 if view.place == Abode.HERE else int(Game.w.co.stage)

## A room may stand on the company's land; higher floors on the rooms below them.
func _may_stand(x: int, z: int) -> bool:
	if view.level == 0:
		return Campus.on_land(draft, x, z)
	return _below.has(Vector2i(x, z))

func _corner(p: Vector2) -> Vector2i:
	var g := _ground(p)
	return Vector2i(roundi(g.x), roundi(g.y))

func _edge(p: Vector2) -> Vector4i:
	var g := _ground(p, 0.5)
	var fx := g.x - floorf(g.x)
	var fz := g.y - floorf(g.y)
	var f := view.level
	var near := [[fz, Vector4i(0, floori(g.x), f, floori(g.y))], [1.0 - fz, Vector4i(0, floori(g.x), f, floori(g.y) + 1)], [fx, Vector4i(1, floori(g.x), f, floori(g.y))], [1.0 - fx, Vector4i(1, floori(g.x) + 1, f, floori(g.y))]]
	near.sort_custom(func(a, b): return a[0] < b[0])
	# prefer an edge that has a wall
	var m := Campus.map(draft)
	for n in near:
		if n[0] < 0.62 and Campus.has_wall(draft, m, n[1]):
			return n[1]
	return near[0][1]

func _spot(p: Vector2, kind: String, turn: int) -> Vector2i:
	var g := _ground(p)
	var s := Campus.size_of(kind, turn)
	return Vector2i(roundi(g.x - s.x / 2.0), roundi(g.y - s.y / 2.0))

## The tool as it works now. One that needs a thing works only with a thing in
## the hand: a shelf may be open with nothing taken from it yet, and a blueprint
## may be gone after an undo.
func hand() -> String:
	var ready_ := true
	match tool:
		"room": ready_ = Build.ROOMS.has(option)
		"hole": ready_ = Build.HOLES.has(option)
		"item": ready_ = Build.ITEMS.has(option)
		"print": ready_ = Build.BLUEPRINTS.has(option) or (option.is_valid_int() and int(option) >= 0 and int(option) < draft.get("blueprints", []).size())
	return tool if ready_ else "select"

## Choosing, with nothing in the hand: the land itself can be pulled along.
func empty_handed() -> bool:
	return hand() == "select" and _hold == 0

func press(p: Vector2, down: bool) -> void:
	_last = p
	if not _ground(p).is_finite(): # the pointer is in the sky: nothing begins there, and what was pulled along is let go
		if not down:
			_drag = false
			_hold = 0
			_clear()
		return
	match hand():
		"select":
			if down:
				var g := _ground(p)
				var cell := Vector3i(floori(g.x), view.level, floori(g.y))
				var m := Campus.map(draft)
				var hit := _item_at(p, m)
				if hit:
					var here := int(Campus.item(draft, hit).floor) == view.level
					view.choose("item", hit) # stairs seen from above: goes down to them
					_hold = hit if here else 0
					_drag = false
				else:
					view.choose("room" if m.room.has(cell) else "", m.room.get(cell, 0))
				changed.emit()
			elif _hold:
				if _drag:
					var i := Campus.item(draft, _hold)
					var s := _spot(p, i.kind, rot)
					var id := _hold
					change(func(c): return Campus.move(c, id, s.x, s.y, rot), false)
				_hold = 0
				_drag = false
				_clear()
		"room":
			if down:
				_from = _corner(p)
				_drag = true
			elif _drag:
				_drag = false
				var r := _box(p)
				if r.size.x > 0 and r.size.y > 0:
					change(func(c): return Campus.add_room(c, option, r.position.x, r.position.y, r.size.x, r.size.y, _stage(), view.level))
				_clear()
		"wall":
			if down:
				_from = _corner(p)
				_drag = true
			elif _drag:
				_drag = false
				var to := _line(p)
				if to != _from:
					change(func(c): return Campus.add_wall(c, _from, to, view.level))
				_clear()
		"hole":
			if down:
				var e := _edge(p)
				change(func(c): return Campus.add_hole(c, e, option))
		"item":
			if down:
				var s := _spot(p, option, rot)
				var turn := _best_turn(p)
				s = _spot(p, option, turn)
				change(func(c): return Campus.place(c, option, s.x, s.y, turn, _stage(), {}, view.level), false)
		"print":
			if down:
				var b := blueprint(option)
				var s := _print_at(p, b)
				change(func(c): return Campus.stamp(c, b, s.x, s.y, rot, _stage(), view.level))
		"erase":
			if down:
				var m := Campus.map(draft)
				var hit := _item_at(p, m)
				if hit:
					change(func(c): return Campus.remove(c, hit), false)
				else:
					var e := _edge(p)
					change(func(c): return Campus.remove_wall(c, e))
	point(p)

func _item_at(p: Vector2, m: Dictionary) -> int:
	for y in [0.7, 0.0]:
		var g := _ground(p, y)
		var cell := Vector3i(floori(g.x), view.level, floori(g.y))
		if m.item.has(cell):
			return m.item[cell]
	var g := _ground(p)
	for i in draft.items: # flat things such as rugs lie under everything else
		if int(i.floor) == view.level and Build.ITEMS[i.kind].get("flat", false) and Rect2(Vector2(i.x, i.z), Vector2(Campus.size_of(i.kind, i.rot))).has_point(g):
			return int(i.id)
	return 0

func _box(p: Vector2) -> Rect2i:
	var to := _corner(p)
	return Rect2i(mini(_from.x, to.x), mini(_from.y, to.y), absi(to.x - _from.x), absi(to.y - _from.y))

func _line(p: Vector2) -> Vector2i:
	var to := _corner(p)
	return Vector2i(to.x, _from.y) if absi(to.x - _from.x) >= absi(to.y - _from.y) else Vector2i(_from.x, to.y)

## Things that hang on a wall turn towards the nearest one by themselves.
func _best_turn(p: Vector2) -> int:
	if not Build.ITEMS[option].get("wall", false):
		return rot
	var m := Campus.map(draft)
	for k in 4:
		var t := (rot + k) % 4
		var s := _spot(p, option, t)
		if Campus.fits(draft, m, option, s.x, s.y, t, 0, view.level) == "":
			return t
	return rot

func blueprint(id: String) -> Dictionary:
	if Build.BLUEPRINTS.has(id):
		return Build.BLUEPRINTS[id]
	return draft.blueprints[int(id)]

func _print_at(p: Vector2, b: Dictionary) -> Vector2i:
	var g := _ground(p)
	var w: int = b.size[0] if rot % 2 == 0 else b.size[1]
	var d: int = b.size[1] if rot % 2 == 0 else b.size[0]
	return Vector2i(roundi(g.x - w / 2.0), roundi(g.y - d / 2.0))

## Shows what a click would do at this point.
func point(p: Vector2) -> void:
	_last = p
	_clear()
	if not _ground(p).is_finite():
		return
	var m := Mold.new()
	m.on("film")
	var good := true
	var g := _ground(p)
	match hand():
		"select":
			if _hold and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
				var i := Campus.item(draft, _hold)
				if i.is_empty():
					return
				if not _drag:
					rot = int(i.rot)
				var s := _spot(p, i.kind, rot)
				if not _drag and s == Vector2i(i.x, i.z):
					return
				_drag = true
				good = Campus.fits(draft, Campus.map(draft, _hold), i.kind, s.x, s.y, rot, _hold, view.level) == ""
				_show_ghost(i.kind, s, rot, Building.look_of(i), good)
				return
		"room":
			if not _drag:
				var c := _corner(p)
				m.box(Vector3(c.x, 0.1, c.y), Vector3(0.3, 0.16, 0.3), Color.WHITE, 0.03)
			else:
				var r := _box(p)
				good = r.size.x >= 2 and r.size.y >= 2
				for x in range(r.position.x, r.end.x):
					for z in range(r.position.y, r.end.y):
						good = good and _may_stand(x, z)
				if r.has_area():
					m.quad([Vector3(r.position.x, 0.07, r.position.y), Vector3(r.end.x, 0.07, r.position.y), Vector3(r.end.x, 0.07, r.end.y), Vector3(r.position.x, 0.07, r.end.y)], [Vector3.UP], Color.WHITE)
					m.box(Vector3(r.get_center().x + (r.size.x % 2) * 0.5, 0.45, r.position.y), Vector3(r.size.x, 0.9, 0.12), Color.WHITE, 0.0)
					m.box(Vector3(r.get_center().x + (r.size.x % 2) * 0.5, 0.45, r.end.y), Vector3(r.size.x, 0.9, 0.12), Color.WHITE, 0.0)
					m.box(Vector3(r.position.x, 0.45, r.get_center().y + (r.size.y % 2) * 0.5), Vector3(0.12, 0.9, r.size.y), Color.WHITE, 0.0)
					m.box(Vector3(r.end.x, 0.45, r.get_center().y + (r.size.y % 2) * 0.5), Vector3(0.12, 0.9, r.size.y), Color.WHITE, 0.0)
					_say(Vector3(r.get_center().x, 1.7, r.get_center().y), T.t("{w} × {d} m, {cost}", {"w": r.size.x, "d": r.size.y, "cost": T.money(r.get_area() * Build.ROOMS[option].m2 * Game.w.cfg.costs)}))
		"wall":
			if not _drag:
				var c := _corner(p)
				m.box(Vector3(c.x, 0.5, c.y), Vector3(0.2, 1.0, 0.2), Color.WHITE, 0.02)
			else:
				var to := _line(p)
				var mid := Vector2(_from + to) / 2.0
				var size := Vector2((to - _from).abs())
				m.box(Vector3(mid.x, 0.5, mid.y), Vector3(maxf(0.18, size.x), 1.0, maxf(0.18, size.y)), Color.WHITE, 0.0)
				_say(Vector3(mid.x, 1.7, mid.y), T.t("{n} m, {cost}", {"n": int(size.x + size.y), "cost": T.money((size.x + size.y) * Build.WALL_M * Game.w.cfg.costs)}))
		"hole":
			var e := _edge(p)
			var map := Campus.map(draft)
			good = Campus.has_wall(draft, map, e) and (not Build.HOLES[option].through or Campus.sides(e).all(func(x): return not map.solid.has(x)))
			_edge_box(m, e, 1.15)
			_say(Vector3(e.y + 0.5, 1.9, e.w), T.money(Build.HOLES[option].price * Game.w.cfg.costs))
		"item":
			var t := _best_turn(p)
			var s := _spot(p, option, t)
			var why := Campus.fits(draft, Campus.map(draft), option, s.x, s.y, t, 0, view.level)
			hint = why
			_show_ghost(option, s, t, 0, why == "")
			if why != "":
				_say(Vector3(g.x, 2.0, g.y), T.t(why))
			return
		"print":
			var b := blueprint(option)
			var s := _print_at(p, b)
			var w: int = b.size[0] if rot % 2 == 0 else b.size[1]
			var d: int = b.size[1] if rot % 2 == 0 else b.size[0]
			var map := Campus.map(draft)
			for x in range(s.x, s.x + w):
				for z in range(s.y, s.y + d):
					good = good and _may_stand(x, z) and not map.room.has(Vector3i(x, view.level, z))
			m.quad([Vector3(s.x, 0.07, s.y), Vector3(s.x + w, 0.07, s.y), Vector3(s.x + w, 0.07, s.y + d), Vector3(s.x, 0.07, s.y + d)], [Vector3.UP], Color.WHITE)
			m.box(Vector3(s.x + w / 2.0, 0.45, s.y), Vector3(w, 0.9, 0.12), Color.WHITE, 0.0)
			m.box(Vector3(s.x + w / 2.0, 0.45, s.y + d), Vector3(w, 0.9, 0.12), Color.WHITE, 0.0)
			m.box(Vector3(s.x, 0.45, s.y + d / 2.0), Vector3(0.12, 0.9, d), Color.WHITE, 0.0)
			m.box(Vector3(s.x + w, 0.45, s.y + d / 2.0), Vector3(0.12, 0.9, d), Color.WHITE, 0.0)
			_say(Vector3(s.x + w / 2.0, 1.8, s.y + d / 2.0), T.money(print_price(b)))
		"erase":
			var map := Campus.map(draft)
			var hit := _item_at(p, map)
			good = false
			if hit:
				var i := Campus.item(draft, hit)
				_show_ghost(i.kind, Vector2i(i.x, i.z), i.rot, Building.look_of(i), false)
				return
			var e := _edge(p)
			if Campus.has_wall(draft, map, e):
				_edge_box(m, e, 1.05)
	if m.parts.has("film") and m.parts.film.v.size() > 0:
		_plan.mesh = m.mesh({"film": Mats.film(GOOD if good else BAD)})

func print_price(b: Dictionary) -> float:
	var s := 0.0
	for p in Campus.parts_of(b):
		s += p.size[0] * p.size[1] * Build.ROOMS[p.kind].m2 * Game.w.cfg.costs
		for i in p.items:
			s += Build.ITEMS[i[0]].price
	return s

func _edge_box(m: Mold, e: Vector4i, high: float) -> void:
	if e.x == 0:
		m.box(Vector3(e.y + 0.5, high / 2.0, e.w), Vector3(1.0, high, 0.26), Color.WHITE, 0.0)
	else:
		m.box(Vector3(e.y, high / 2.0, e.w + 0.5), Vector3(0.26, high, 1.0), Color.WHITE, 0.0)

func _show_ghost(kind: String, s: Vector2i, t: int, look: int, good: bool) -> void:
	_ghost.multimesh.mesh = Kit.item(kind, look)
	_ghost.multimesh.set_instance_transform(0, Building.place_of(kind, s.x, s.y, t))
	_ghost.multimesh.set_instance_custom_data(0, Color(0.0, 0.3, 0.5, 0.0))
	_ghost.visible = true
	_ghost.material_overlay = Mats.film(GOOD if good else BAD)
	var m := Mold.new()
	m.on("film")
	var r := Rect2(Vector2(s), Vector2(Campus.size_of(kind, t)))
	m.quad([Vector3(r.position.x, 0.06, r.position.y), Vector3(r.end.x, 0.06, r.position.y), Vector3(r.end.x, 0.06, r.end.y), Vector3(r.position.x, 0.06, r.end.y)], [Vector3.UP], Color.WHITE)
	_plan.mesh = m.mesh({"film": Mats.film(GOOD if good else BAD)})

func _say(at: Vector3, text: String) -> void:
	_price.position = at + Vector3(0, view.level * Building.STOREY, 0)
	_price.text = text

## True when the key belonged to building.
func key(e: InputEventKey) -> bool:
	if e.ctrl_pressed:
		match e.keycode:
			KEY_Z:
				if e.shift_pressed: redo()
				else: undo()
				return true
			KEY_Y:
				redo()
				return true
		return false
	match e.keycode:
		KEY_R:
			rot = (rot + 1) % 4
			if hand() == "select" and view.chosen.kind == "item" and not _drag:
				turn_chosen()
			else:
				point(_last)
			return true
		KEY_DELETE, KEY_BACKSPACE:
			remove_chosen()
			return true
		KEY_ESCAPE:
			cancel()
			return true
	return false

## A name costs nothing: it counts at once.
func rename(id: int, name: String) -> void:
	name = name.strip_edges().lstrip("=").left(24)
	for c in [draft, _real()]:
		var r := Campus.room(c, id)
		if not r.is_empty():
			r.name = name
	view.mark()

func turn_chosen() -> void:
	var i := Campus.item(draft, view.chosen.id)
	if i.is_empty():
		return
	var id := int(i.id)
	change(func(c): return Campus.move(c, id, i.x, i.z, (int(i.rot) + 1) % 4), false)

func remove_chosen() -> void:
	var id := int(view.chosen.id)
	match view.chosen.kind:
		"item":
			if change(func(c): return Campus.remove(c, id), false):
				view.choose("", 0)
		"room":
			if change(func(c): return Campus.demolish(c, id)):
				view.choose("", 0)
