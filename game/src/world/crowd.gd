class_name Crowd
extends Node3D
## The people of the company, as they are seen: they come in, work at the desk
## that is theirs, meet, talk, take breaks and go home. What they do follows
## from their real job; nothing they do here changes the company.

const SKINS := ["f1cbad", "e0ac85", "c68a5f", "95603c", "68412a"] # in the order of Ui.face()
const HAIRS := ["1f1916", "4d311e", "8a5628", "c9a564", "73797d", "6e3524"]
const PANTS := ["20252d", "2f3b4c", "4a4a4d", "5b4b3c", "1d2a3a"]
const SHIRTS := {"executive": "2c3a55", "research": "7a62c9", "ml": "3f7fcf", "data": "2a9c98", "training": "4d6fc4", "infra": "68747f", "product": "d987a8", "software": "3aa07f", "marketing": "e2773f", "sales": "d8a033", "finance": "8a7a3c", "hr": "c9688f", "legal": "5a5f9c", "support": "55a566", "security": "9a3f49"}
const DAY := {"start": 8.0, "end": 19.0}

var paths: Paths
var world := {}
var people := {} # staff id -> what we know about them
var hour := 10.0
var rng := RandomNumberGenerator.new()
var _seats := {} # item id -> [{..., taken: person}]
var _kinds := {} # item kind -> [item]
var _meeting := {} # {people, until, table}
var _next_meeting := 12.0
var _entry := Vector2.ZERO
var _tick := 0
var place := 0 # the building they are in: see Centre
var level := 0 # people on higher floors than this one are not drawn
var lit := {} # desks somebody works at

func _init() -> void:
	rng.seed = 4

func show_campus(w: Dictionary, c: Dictionary, built: Paths) -> void:
	world = w
	paths = built
	_seats = {}
	_kinds = {}
	_meeting = {}
	for i in c.items:
		_seats[int(i.id)] = Campus.seats(i).map(func(s):
			s["taken"] = 0
			s.pos.x += int(i.floor) * Paths.SHIFT # as a place in Paths
			return s)
		_kinds.get_or_add(i.kind, []).append(i)
	_entry = Vector2(paths.bounds.get_center().x, paths.bounds.end.y - 0.6)
	var best := 1e9
	for e in c.holes:
		if Build.HOLES[c.holes[e]].through:
			for cell in Campus.sides(e):
				if not paths.map.room.has(cell):
					var p := Vector2(cell.x + 0.5, paths.bounds.end.y - 0.6)
					var d: float = paths.bounds.end.y - cell.z + (8.0 if c.holes[e] == "gate" else 0.0)
					if d < best:
						best = d
						_entry = p
	for id in people: # everyone finds their place again in the changed building
		_leave_seat(people[id])
		people[id].goal = ""
		people[id].climb = {}
	refresh()
	for id in people:
		_settle(people[id])
		_draw(people[id], 10.0, 1.0) # also when time stands still

## New colleagues appear, former ones go.
func refresh() -> void:
	var here := {}
	for e in world.staff:
		if e.role != "ceo" if place == Abode.HERE else Centre.posted(world, e) != place:
			continue
		here[int(e.id)] = e
		var fresh := not people.has(int(e.id))
		if fresh:
			_add(e)
		people[int(e.id)].staff = e
		if fresh and Game.speed == 0:
			_settle(people[int(e.id)])
			_draw(people[int(e.id)], 10.0, 1.0)
	for id in people.keys():
		if not here.has(id):
			_leave_seat(people[id])
			people[id].node.queue_free()
			people.erase(id)

## Somebody changed their looks.
func forget(id: int) -> void:
	if people.has(id):
		_leave_seat(people[id])
		people[id].node.queue_free()
		people.erase(id)

## Another building comes into view: everybody here is somebody else.
func clear() -> void:
	for id in people:
		people[id].node.queue_free()
	people = {}
	lit = {}

func _add(e: Dictionary) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = int(e.look) * 7919 + 13
	var n := MeshInstance3D.new()
	# the same skin, hair and cut as the portrait: see Ui.face()
	var skin := Color(SKINS[r.randi() % 5])
	var hair := Color(HAIRS[r.randi() % 6])
	r.randi() # the portrait's shirt; here it shows the department
	var cut: int = [[0, 5], [1, 1], [2, 0], [1, 3], [4, 4]][r.randi() % 5][r.randi() % 2]
	var wide := r.randf() < 0.55
	var extra := 0
	if Look.own(int(e.look)): # put together by the player
		var d := Look.unpack(int(e.look))
		skin = Color(SKINS[d.skin])
		hair = Color(HAIRS[d.hair])
		cut = d.cut
		extra = d.beard + (2 if d.glasses else 0)
	n.mesh = Kit.person(cut, wide, extra)
	n.set_instance_shader_parameter("skin", skin)
	n.set_instance_shader_parameter("hair", hair)
	n.set_instance_shader_parameter("shirt", Color(SHIRTS.get(e.dept, "7a8088")).lightened(r.randf() * 0.22).darkened(r.randf() * 0.18))
	n.set_instance_shader_parameter("legs_color", Color(PANTS[r.randi() % PANTS.size()]))
	n.scale = Vector3.ONE * r.randf_range(0.95, 1.05)
	var ring := MeshInstance3D.new()
	ring.mesh = _badge()
	ring.position.y = 2.02
	ring.visible = false
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(ring)
	add_child(n)
	people[int(e.id)] = {"id": int(e.id), "staff": e, "node": n, "at": _entry + Vector2(rng.randf_range(-3, 3), 0), "yaw": PI, "way": PackedVector2Array(), "step": 0, "goal": "", "pose": "stand", "left": 0.0, "seat": {}, "item": 0, "phase": rng.randf() * TAU, "pace": r.randf_range(1.2, 1.5), "drop": 0.0, "talk": 0, "side": r.randf_range(-0.16, 0.16),
		"legs": Vector4.ZERO, "arms": Vector4.ZERO, "body": Vector4.ZERO, "from": r.randf_range(7.7, 9.0), "until": r.randf_range(17.2, 18.8), "drink": false, "here": false, "climb": {}, "ring": ring, "marked": -1}
	n.visible = false

## Somebody who isn't on the payroll of this building: a visitor, or a person on a stage.
static func figure(look: int, shirt: Color) -> MeshInstance3D:
	var r := RandomNumberGenerator.new()
	r.seed = look * 7919 + 13
	var skin := Color(SKINS[r.randi() % 5])
	var hair := Color(HAIRS[r.randi() % 6])
	r.randi()
	var cut: int = [[0, 5], [1, 1], [2, 0], [1, 3], [4, 4]][r.randi() % 5][r.randi() % 2]
	var wide := r.randf() < 0.55
	var extra := 0
	if Look.own(look):
		var d := Look.unpack(look)
		skin = Color(SKINS[d.skin])
		hair = Color(HAIRS[d.hair])
		cut = d.cut
		extra = d.beard + (2 if d.glasses else 0)
	var n := MeshInstance3D.new()
	n.mesh = Kit.person(cut, wide, extra)
	n.set_instance_shader_parameter("skin", skin)
	n.set_instance_shader_parameter("hair", hair)
	n.set_instance_shader_parameter("shirt", shirt)
	n.set_instance_shader_parameter("legs_color", Color(PANTS[r.randi() % PANTS.size()]))
	return n

# ---------- what somebody does next ----------

## Puts people where they would be now, without watching them walk there.
func _settle(p: Dictionary) -> void:
	if not _present(p):
		p.goal = "away"
		p.here = false
		p.node.visible = false
		return
	p.here = true
	if not _to_desk(p):
		_wander(p)
	if p.way.size() > 0:
		p.at = p.way[-1]
		p.way = PackedVector2Array()
		_arrive(p)
	p.left = rng.randf_range(6.0, 40.0)

func _present(p: Dictionary) -> bool:
	if place == Abode.HERE: # their own four walls: in the evening, at night, and on days when nobody works
		var o := Founder.of(world)
		if o.deed.get("id", "") == "rest":
			return false # at the sea
		return int(o.down) > int(world.day) or hour >= p.until + 0.5 or hour < p.from - 0.5 or int(world.day) % 7 >= 5
	if not p.staff.learning.is_empty() or Life.at_home(world, p.staff) or (p.staff.role == "ceo" and Founder.drive(world) < 0.1):
		return false
	if world.get("life", {}).get("night", false) and p.staff.dept in ["infra", "support", "security"] and p.id % 3 == 0: # the night shift
		return hour >= 19.0 or hour < 6.5
	return hour >= p.from and hour < p.until

func _leave_seat(p: Dictionary) -> void:
	if p.seat:
		p.seat.taken = 0
		p.seat = {}
	p.item = 0
	lit.erase(p.id)

func _go(p: Dictionary, to: Vector2, goal: String, time: float) -> bool:
	var way := paths.find(p.at, to)
	if way.is_empty():
		return false
	p.way = way
	p.step = 1
	p.goal = goal
	p.pose = "walk"
	p.left = time
	return true

func _take(p: Dictionary, item: Dictionary, k: int, goal: String, time: float) -> bool:
	var s: Dictionary = _seats[int(item.id)][k]
	_leave_seat(p)
	if not _go(p, s.pos, goal, time):
		return false
	s.taken = p.id
	p.seat = s
	p.item = int(item.id)
	return true

const DUTY := {"console": ["watch", 40.0], "videowall": ["watch", 20.0], "workbench": ["mend", 30.0], "spares": ["mend", 8.0], "pod": ["servers", 14.0], "rack": ["servers", 14.0], "array": ["servers", 12.0], "chiller": ["plant", 14.0], "trafo": ["plant", 10.0], "generator": ["plant", 12.0]}

## Somebody who was sent to repair a machine stands in front of it.
func _to_job(p: Dictionary) -> bool:
	for j in Ops.of(world).jobs:
		if int(j.who) == int(p.id) and int(j.place) == place:
			var i := Campus.item(Centre.plan(world, place), int(j.item))
			if i.is_empty():
				return false
			var s := Campus.size_of(i.kind, int(i.rot))
			var front: Vector2 = [Vector2(s.x / 2.0, s.y + 0.6), Vector2(-0.6, s.y / 2.0), Vector2(s.x / 2.0, -0.6), Vector2(s.x + 0.6, s.y / 2.0)][int(i.rot) % 4]
			var at := Vector2(i.x, i.z) + front + Vector2(int(i.floor) * Paths.SHIFT, 0)
			_leave_seat(p)
			if p.at.distance_to(at) < 0.8:
				p.goal = "mend"
				p.pose = "stand"
				p.left = 20.0
				var d := Vector2(i.x + s.x / 2.0 + int(i.floor) * Paths.SHIFT, i.z + s.y / 2.0) - p.at as Vector2
				p.yaw = atan2(d.x, d.y)
				return true
			return _go(p, at, "mend", 25.0)
	return false

## An evening: where there is something to do, and to bed when it is late.
func _at_home(p: Dictionary) -> bool:
	if hour >= 23.0 or hour < 6.7 or int(Founder.of(world).down) > int(world.day):
		var s := _free_seat(["bed"], p.at)
		if s and _take(p, s[0], 0, "sleep", 60.0):
			return true
	var kinds := ["sofa", "armchair", "dining", "kitchen", "piano", "desk", "boss", "arcade", "treadmill", "telescope"].filter(func(k): return _kinds.has(k) and (k != "telescope" or hour > 20.0 or hour < 5.0))
	if kinds.is_empty():
		return false
	var kind: String = kinds[rng.randi() % kinds.size()]
	var s := _free_seat([kind], p.at)
	if s and _take(p, s[0], s[1], {"piano": "music", "telescope": "stars", "desk": "work", "boss": "work", "kitchen": "cook"}.get(kind, "evening"), rng.randf_range(18.0, 45.0)):
		p.drink = kind in ["sofa", "armchair"]
		return true
	return false

func _to_desk(p: Dictionary) -> bool:
	if place == Abode.HERE:
		return _at_home(p)
	var branch: bool = Abroad.is_branch(world, place)
	if place != 0 and not branch: # a technician's work is everywhere in the building
		var kinds := DUTY.keys().filter(func(k): return _kinds.has(k))
		if _kinds.has("console"):
			kinds.append_array(["console", "console"]) # somebody always watches
		kinds.erase("pod" if rng.randf() < 0.45 else "")
		if kinds.is_empty():
			return false
		var kind: String = kinds[rng.randi() % kinds.size()]
		var list: Array = _kinds[kind]
		for k in 6:
			var it: Dictionary = list[rng.randi() % list.size()]
			var seats: Array = _seats[int(it.id)]
			for q in seats.size():
				if int(seats[q].taken) == 0 and _take(p, it, q, DUTY[kind][0], DUTY[kind][1] * rng.randf_range(0.7, 1.6)):
					return true
		return false
	var i := Campus.desk_of(world.campus if not branch else Centre.find(world, place).plan, p.id)
	if i.is_empty() or not _seats.has(int(i.id)):
		return false
	return _take(p, i, 0, "work", rng.randf_range(35.0, 95.0))

func _free_seat(kinds: Array, near: Vector2) -> Array:
	var best := []
	var score := 1e9
	for k in kinds:
		for i in _kinds.get(k, []):
			var list: Array = _seats[int(i.id)]
			for s in list.size():
				if int(list[s].taken) == 0:
					var d: float = list[s].pos.distance_to(near) + rng.randf() * 14.0
					if d < score:
						score = d
						best = [i, s]
	return best

func _wander(p: Dictionary) -> void:
	var s := _free_seat(["sofa", "armchair", "dining", "cooler"], p.at)
	if s and _take(p, s[0], s[1], "wait", rng.randf_range(10.0, 25.0)):
		return
	_leave_seat(p)
	var ids: PackedInt64Array = paths.graph.get_point_ids()
	for i in 20:
		var q := paths.graph.get_point_position(ids[rng.randi() % ids.size()])
		var cell := Paths.cell_of(q)
		if paths.map.room.has(cell) and not paths.map.item.has(cell) and _go(p, q, "wait", rng.randf_range(8.0, 20.0)):
			return
	p.left = 3.0

func _next(p: Dictionary) -> void:
	p.talk = 0
	p.drink = false
	if not _present(p):
		_leave_seat(p)
		if p.goal != "home" and _go(p, _entry + Vector2(rng.randf_range(-9, 9), 0), "home", 0.0):
			return
		p.goal = "away"
		p.here = false
		p.node.visible = false
		p.left = 1.0
		return
	if not p.here: # good morning
		p.here = true
		p.at = _entry + Vector2(rng.randf_range(-4, 4), 0)
	var e: Dictionary = p.staff
	if e.dept in ["infra", "software"] and _to_job(p):
		return
	var dice := rng.randf()
	if p.goal == "work" or (place != 0 and p.goal in ["servers", "plant", "watch", "mend"]):
		if hour > 12.0 and hour < 13.5 and dice < 0.6:
			var s := _free_seat(["dining", "sofa", "kitchen", "vending"], p.at)
			if s and _take(p, s[0], s[1], "lunch", rng.randf_range(14.0, 28.0)):
				return
		if dice < 0.3 - (e.morale - 50.0) * 0.001:
			var s := _free_seat(["kitchen", "coffee", "cooler", "vending", "sofa", "armchair", "dining"], p.at)
			if s and _take(p, s[0], s[1], "break", rng.randf_range(7.0, 16.0)):
				p.drink = s[0].kind in ["kitchen", "coffee", "cooler", "sofa", "armchair", "dining"]
				return
		elif dice < 0.5 and _visit(p):
			return
		elif dice < 0.62 and place == 0:
			var kinds: Array = {"research": ["bench", "board"], "ml": ["bench", "board", "rack", "locker"], "infra": ["rack", "locker"], "training": ["rack", "locker"], "security": ["rack", "locker"], "data": ["board", "rack"]}.get(e.dept, ["board"])
			var s := _free_seat(kinds, p.at)
			if s and _take(p, s[0], s[1], {"bench": "lab", "board": "plan"}.get(s[0].kind, "servers"), rng.randf_range(12.0, 30.0)):
				return
	if not _to_desk(p):
		_wander(p)

## Goes over to a colleague of the same team, or anybody who is at their desk.
func _visit(p: Dictionary) -> bool:
	var list := []
	for id in people:
		var q: Dictionary = people[id]
		if id != p.id and q.goal == "work" and q.way.is_empty() and q.talk == 0:
			list.append([q, 0.0 if q.staff.dept == p.staff.dept else 1.0 + rng.randf()])
	if list.is_empty():
		return false
	list.sort_custom(func(a, b): return a[1] < b[1])
	var q: Dictionary = list[rng.randi() % mini(4, list.size())][0]
	var spot := paths.beside(q.at, rng)
	_leave_seat(p)
	if not spot.is_finite() or not _go(p, spot, "talk", rng.randf_range(7.0, 15.0)):
		return false
	p.talk = q.id
	return true

## Every now and then a team meets, if there is a table for it.
func _maybe_meet(delta: float) -> void:
	_next_meeting -= delta
	if _next_meeting > 0.0 or hour < 9.0 or hour > 17.0:
		return
	_next_meeting = rng.randf_range(16.0, 34.0) / clampf(people.size() / 25.0, 1.0, 5.0)
	var teams := {}
	for id in people:
		var p: Dictionary = people[id]
		if p.goal == "work" and p.way.is_empty():
			teams.get_or_add(Tasks.key(p.staff.task.kind, int(p.staff.task.id)) if p.staff.has("task") else p.staff.dept, []).append(p)
	var able := teams.keys().filter(func(d): return teams[d].size() >= 2)
	var group := []
	if able:
		group = teams[able[rng.randi() % able.size()]]
	elif teams.size() >= 2: # a young company meets all together
		for d in teams:
			group.append_array(teams[d])
	if group.size() < 2:
		return
	var tables: Array = (_kinds.get("table", []) + _kinds.get("round", [])).filter(func(i): return _seats[int(i.id)].all(func(s): return int(s.taken) == 0))
	if tables.is_empty():
		return
	var t: Dictionary = tables[rng.randi() % tables.size()]
	var time := rng.randf_range(24.0, 44.0)
	for k in mini(group.size(), _seats[int(t.id)].size()):
		_take(group[k], t, k, "meeting", time + rng.randf() * 3.0)

func _arrive(p: Dictionary) -> void:
	p.way = PackedVector2Array()
	if p.goal == "home":
		p.goal = "away"
		p.here = false
		p.node.visible = false
		p.left = 1.0
		return
	if p.seat:
		p.pose = p.seat.pose
		p.yaw = -PI / 2.0 * int(p.seat.turn)
		if p.goal == "work":
			lit[p.id] = p.item
	elif p.talk != 0 and people.has(p.talk):
		p.pose = "talk"
		var d: Vector2 = people[p.talk].at - p.at
		p.yaw = atan2(d.x, d.y)
	else:
		p.pose = "stand"

# ---------- every frame ----------

func step(delta: float, pace: float, eye: Vector3) -> void:
	if delta <= 0.0:
		return
	_tick += 1
	_look_at_tasks()
	_maybe_meet(delta * pace)
	var many := people.size() > 90
	var k := 0
	for id in people:
		var p: Dictionary = people[id]
		k += 1
		if p.climb:
			_ride(p, delta * minf(pace, 2.2))
			_draw(p, delta, pace)
			continue
		if p.here and p.goal != "home" and p.goal != "away" and not _present(p): # the day is over
			p.way = PackedVector2Array()
			_next(p)
			continue
		p.left -= delta * pace * (0.0 if not p.way.is_empty() else 1.0)
		if not p.way.is_empty():
			_walk(p, delta * minf(pace, 2.2))
		elif p.left <= 0.0:
			_next(p)
		if not p.here:
			continue
		# people far away move their arms and legs less often
		if many and (k + _tick) % 3 != 0 and p.node.position.distance_squared_to(eye) > 1600.0:
			continue
		_draw(p, delta * (3.0 if many else 1.0), pace)

func _walk(p: Dictionary, delta: float) -> void:
	var left: float = p.pace * delta * (1.7 if p.goal == "home" or p.at.y > paths.bounds.end.y - 4.0 else 1.0)
	while left > 0.0 and p.step < p.way.size():
		var to: Vector2 = p.way[p.step]
		if Paths.floor_of(to) != Paths.floor_of(p.at): # stairs or a lift
			var l := paths.link(p.at, to)
			if l.is_empty(): # not from here: go straight on up there
				p.at = to
				p.step += 1
				continue
			p.climb = {"to": to, "kind": l.kind, "into": Vector2(l.into.x, l.into.z), "time": 0.0, "at": height(p.at) + Vector3(p.at.x - Paths.floor_of(p.at) * Paths.SHIFT, 0, p.at.y), "hidden": false}
			return
		var d: Vector2 = to - p.at
		var long := d.length()
		if long > 0.001:
			var want := atan2(d.x, d.y)
			p.yaw = rotate_toward(p.yaw, want, delta * 9.0)
		if long <= left:
			p.at = to
			left -= long
			p.step += 1
		else:
			p.at += d / long * left
			left = 0.0
	p.phase += p.pace * delta * 4.3
	if p.step >= p.way.size():
		_arrive(p)

## The height of a place's floor.
static func height(at: Vector2) -> Vector3:
	return Vector3(0, Paths.floor_of(at) * Building.STOREY, 0)

const WALK_IN := 0.9 # seconds to step into a lift, and out of it

## On the stairs, or in a lift.
func _ride(p: Dictionary, delta: float) -> void:
	var c: Dictionary = p.climb
	c.time += delta
	var from := Vector3(p.at.x - Paths.floor_of(p.at) * Paths.SHIFT, height(p.at).y, p.at.y)
	var to := Vector3(c.to.x - Paths.floor_of(c.to) * Paths.SHIFT, height(c.to).y, c.to.y)
	var done := false
	if c.kind == "stairs":
		var flat := Vector3(to.x - from.x, 0, to.z - from.z)
		var way := flat.normalized()
		var long := flat.length()
		var gone: float = c.time * p.pace * 0.72
		p.yaw = rotate_toward(p.yaw, atan2(way.x, way.z), delta * 9.0)
		p.phase += p.pace * delta * 4.3
		c.at = from + way * minf(gone, long)
		c.at.y = lerpf(from.y, to.y, clampf((gone - 0.5) / (long - 1.0), 0.0, 1.0))
		done = gone >= long
	else:
		var into := Vector3(c.into.x, 0, c.into.y)
		var ride := 1.2 + 1.3 * absf(to.y - from.y) / Building.STOREY
		if c.time < WALK_IN:
			c.at = from + into * smoothstep(0.0, 1.0, c.time / WALK_IN)
			p.yaw = rotate_toward(p.yaw, atan2(into.x, into.z), delta * 9.0)
			p.phase += p.pace * delta * 4.3
		elif c.time < WALK_IN + ride:
			c.hidden = c.time > WALK_IN + 0.35 # the doors have closed
			c.at = to + into if c.time > WALK_IN + ride / 2.0 else from + into
			p.yaw = rotate_toward(p.yaw, atan2(-into.x, -into.z), delta * 9.0)
		else:
			c.hidden = false
			var t: float = (c.time - WALK_IN - ride) / WALK_IN
			c.at = to + into * (1.0 - smoothstep(0.0, 1.0, t))
			p.phase += p.pace * delta * 4.3
			done = t >= 1.0
	if done:
		p.at = c.to
		p.climb = {}
		p.step += 1
		if p.step >= p.way.size():
			_arrive(p)

func _draw(p: Dictionary, delta: float, pace: float) -> void:
	var n: MeshInstance3D = p.node
	var legs := Vector4.ZERO
	var arms := Vector4.ZERO
	var body := Vector4(0, 0, 0, 0.1)
	var drop := 0.0
	var off := Vector2.ZERO
	var t: float = Time.get_ticks_msec() / 1000.0 + p.id * 1.7
	if not p.way.is_empty():
		var s := sin(p.phase)
		var c := cos(p.phase)
		legs = Vector4(s * 0.52, maxf(0.0, -c) * 0.85 + 0.06, -s * 0.52, maxf(0.0, c) * 0.85 + 0.06)
		arms = Vector4(-s * 0.42, 0.28, s * 0.42, 0.28)
		body = Vector4(0.05, 0, 0, 0.08)
		drop = -0.025 * absf(s)
		off = Vector2(cos(p.yaw), -sin(p.yaw)) * p.side
	else:
		match p.pose:
			"type":
				drop = -0.42
				legs = Vector4(1.45, 1.42, 1.38, 1.5)
				var tap := sin(t * 13.0) * 0.035 * step_noise(t)
				arms = Vector4(0.62 + tap, 1.0, 0.62 - tap, 1.0)
				body = Vector4(0.06, sin(t * 0.31) * 0.12, 0.1 + sin(t * 0.7) * 0.03, 0.04)
				if people.values().size() < 200 and _guest(p.id):
					body.y = 0.6
			"sit":
				drop = -0.44
				legs = Vector4(1.42, 1.38, 1.36, 1.45)
				var says := maxf(0.0, sin(t * 0.55)) * maxf(0.0, sin(t * 2.6))
				arms = Vector4(0.5, 0.9, 0.5 + says * 0.6, 0.95 + says * 0.4)
				body = Vector4(-0.05, sin(t * 0.43) * 0.45, sin(t * 0.9) * 0.05, 0.12)
				if p.drink:
					var up := smoothstep(0.55, 0.9, sin(t * 0.6))
					arms.z = lerpf(0.6, 1.15, up)
					arms.w = lerpf(1.1, 2.0, up)
			"lie":
				drop = 0.6
				arms = Vector4(0.05, 0.2, 0.05, 0.2)
				body = Vector4(sin(t * 0.9) * 0.02, 0, 0, 0.06)
			"talk":
				var says := maxf(0.0, sin(t * 0.7)) * absf(sin(t * 3.1))
				arms = Vector4(0.15, 0.5 + says * 0.5, 0.25 + says * 0.55, 0.9 + says * 0.5)
				body = Vector4(0.03, sin(t * 0.5) * 0.15, sin(t * 1.6) * 0.06, 0.12)
			_:
				arms = Vector4(0.12, 0.35, 0.12, 0.35)
				body = Vector4(0.02, sin(t * 0.4) * 0.3, 0.08, 0.1)
				if p.goal in ["lab", "servers", "plan", "mend", "plant"]:
					var w := sin(t * 2.2)
					arms = Vector4(0.7 + w * 0.12, 1.0, 1.0 - w * 0.2 if p.goal != "plan" else 1.7 + w * 0.15, 0.7)
					body = Vector4(0.12 if p.goal == "lab" else 0.03, sin(t * 0.4) * 0.15, 0.15 if p.goal == "lab" else -0.05, 0.08)
				elif p.goal in ["break", "lunch"]:
					var up := smoothstep(0.5, 0.9, sin(t * 0.7))
					arms.z = lerpf(0.5, 1.1, up)
					arms.w = lerpf(1.4, 2.05, up)
	var k := 1.0 - exp(-delta * 9.0)
	p.legs = p.legs.lerp(legs, k)
	p.arms = p.arms.lerp(arms, k)
	p.body = p.body.lerp(body, k)
	p.drop = lerpf(p.drop, drop, k)
	n.set_instance_shader_parameter("legs", p.legs)
	n.set_instance_shader_parameter("arms", p.arms)
	n.set_instance_shader_parameter("body", p.body)
	var f := Paths.floor_of(p.at)
	if p.climb:
		n.position = p.climb.at + Vector3(off.x, 0.02 + p.drop, off.y)
		n.visible = not p.climb.hidden and mini(f, Paths.floor_of(p.climb.to)) <= level
	else:
		n.position = Vector3(p.at.x - f * Paths.SHIFT + off.x, 0.02 + p.drop + f * Building.STOREY, p.at.y + off.y)
		n.visible = p.here and f <= level
	n.rotation.x = lerp_angle(n.rotation.x, -PI / 2.0 if p.pose == "lie" and p.way.is_empty() else 0.0, k)
	n.rotation.y = lerp_angle(n.rotation.y, p.yaw, 1.0 - exp(-delta * 11.0))
	if p.staff.has("task") != p.ring.visible or p.marked != _mark_day:
		_ring(p)

# ---------- the sign over somebody with a task ----------

static var _sign: QuadMesh
var _mark_day := -1
var _parts := {} # task -> how much of it is done

const SIGN := """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
instance uniform vec4 tint : source_color = vec4(1.0);
instance uniform float part = 0.0;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.x, -p.y) / 6.2831853;
	a = a < 0.0 ? a + 1.0 : a;
	float soft = fwidth(r) + 0.001;
	float ring = smoothstep(0.98, 0.98 - soft, r) * smoothstep(0.64 - soft, 0.64, r);
	float dot_ = smoothstep(0.42, 0.42 - soft, r);
	vec3 dark = vec3(0.012, 0.022, 0.036);
	vec3 c = mix(dark, a <= part ? tint.rgb : tint.rgb * 0.16, ring);
	ALBEDO = mix(c, tint.rgb, dot_);
	if (r > 0.99) { discard; }
}
"""

static func _badge() -> QuadMesh:
	if _sign == null:
		var s := Shader.new()
		s.code = SIGN
		var m := ShaderMaterial.new()
		m.shader = s
		_sign = QuadMesh.new()
		_sign.size = Vector2(0.42, 0.42)
		_sign.material = m
	return _sign

func _ring(p: Dictionary) -> void:
	p.marked = _mark_day
	var on: bool = p.staff.has("task")
	p.ring.visible = on
	if on:
		var t: Dictionary = p.staff.task
		p.ring.set_instance_shader_parameter("tint", Color(Tasks.KINDS[t.kind].color))
		p.ring.set_instance_shader_parameter("part", _parts.get(Tasks.key(t.kind, int(t.id)), 1.0))

## How far each task is; asked once a day.
func _look_at_tasks() -> void:
	if _mark_day == int(world.get("day", 0)):
		return
	_mark_day = int(world.get("day", 0))
	_parts = {}
	if world.staff.any(func(e): return e.has("task")):
		for j in Tasks.jobs(world):
			_parts[Tasks.key(j.kind, j.id)] = j.part if j.part >= 0.0 else 1.0

static func step_noise(t: float) -> float:
	return clampf(sin(t * 0.83) + sin(t * 1.37) + 0.7, 0.0, 1.0)

func _guest(id: int) -> bool:
	for k in people:
		if people[k].talk == id and people[k].way.is_empty():
			return true
	return false

func spots() -> PackedVector2Array:
	var out := PackedVector2Array()
	for id in people:
		if people[id].here and not people[id].way.is_empty():
			out.append(people[id].at)
	return out

## Places in front of lifts where somebody gets on or off right now.
func riders() -> PackedVector2Array:
	var out := PackedVector2Array()
	for id in people:
		var c: Dictionary = people[id].climb
		if c and c.kind == "lift" and not c.hidden:
			out.append(people[id].at if c.time < WALK_IN + 1.0 else c.to)
	return out

## Floor of somebody; on the stairs, the one they come from.
func floor_of(id: int) -> int:
	return Paths.floor_of(people[id].at) if people.has(id) else 0

func present() -> int:
	return people.values().filter(func(p): return p.here).size()

# ---------- what they are doing, in words ----------

## The real work somebody does for the company at the moment: [text, vars]
static func job(w: Dictionary, e: Dictionary) -> Array:
	var first := func(list: Array) -> Dictionary: return list[int(e.id) % list.size()] if list else {}
	if not e.learning.is_empty():
		return ["On a course: {skill}", {"skill": "=" + C.SKILLS[e.learning.skill]}]
	if e.has("task"):
		return ["Only for this now: {what}", {"what": "=" + Tasks.KINDS[e.task.kind].name}]
	match e.dept:
		"research":
			return ["Researching: {topic}", {"topic": "=" + C.TOPICS[w.rnd.active].name}] if w.rnd.active != "" else ["Waiting for a research topic", {}]
		"ml", "training":
			var p: Dictionary = first.call(w.programs)
			if p:
				return [{"building": "Building {model}", "training": "Watching the training of {model}", "evaluating": "Testing {model}"}[p.stage], {"model": "%s %s" % [p.name, p.version]}]
			return ["Tidying up experiments: no programme is running", {}]
		"data":
			var j: Dictionary = first.call(w.data_jobs)
			if j:
				return ["{job}: {name}", {"job": "=" + Ai.JOBS[j.kind].name, "name": Data.label(Data.find(w, int(j.set))) if int(j.set) else T.t("a new dataset")}]
			return ["Looking through the datasets", {}]
		"software", "product":
			var c: Dictionary = first.call(Contracts.active(w)) if e.dept == "software" else {}
			var p: Dictionary = first.call(w.products.filter(func(x): return x.stage == "building"))
			if p and (c.is_empty() or int(e.id) % 2 == 0):
				return ["Building {model}", {"model": p.name}]
			if c:
				return ["Working for {client}", {"client": c.client}]
			var l: Dictionary = first.call(Products.live(w))
			return ["Improving {model}", {"model": l.name}] if l else ["No product to work on yet", {}]
		"infra":
			var o: Array = w.outages.filter(func(x): return x.state == "open")
			return ["Fixing the outage of {model}", {"model": o[0].name}] if o else ["Looking after {n} graphics cards", {"n": T.num(Infra.cards(w))}]
		"support": return ["Answering {n} customers", {"n": T.num(Products.customers(w))}]
		"sales":
			var o: Dictionary = first.call(w.contracts.filter(func(x): return x.stage == "offer"))
			return ["Talking to {client}", {"client": o.client}] if o else ["Looking for new clients", {}]
		"marketing":
			var l: Dictionary = first.call(Products.live(w))
			return ["Advertising {model}", {"model": l.name}] if l else ["Making the company known", {}]
	return [C.DEPTS[e.dept].does, {}]

const DOING := {"sleep": "Asleep", "music": "Playing the piano", "stars": "Looking at the stars", "cook": "Cooking", "evening": "A free evening", "work": "At their desk", "meeting": "In a meeting", "break": "On a break", "lunch": "At lunch", "talk": "Talking to a colleague", "lab": "In the laboratory", "servers": "At the servers", "plan": "Planning at the whiteboard", "watch": "Watching the machines", "mend": "Repairing hardware", "plant": "Checking power and cooling", "wait": "Has no desk", "home": "Going home", "away": "Not in the building", "": "On the way"}

func doing(id: int) -> String:
	var p: Dictionary = people.get(id, {})
	if p.is_empty():
		return DOING.away
	if place > 0 and p.goal == "wait":
		return "On a round"
	return DOING[p.goal] if p.way.is_empty() or p.goal in ["home", "away"] else "On the way"
