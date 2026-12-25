class_name WorldView
extends Node3D
## The 3D world of the open company: building, people, land and camera. In
## building mode it shows a draft instead, and sends every change through
## the commands in Campus.

signal picked(what: Dictionary) ## {kind: person | item | room | land | "", id}
signal hovered(text: String)
signal shook(force: float)
signal levelled ## another floor is in view

const PACE := [0.0, 1.0, 1.4, 2.4, 3.8] # how much faster people, cars and drones move at each speed
const SHOWN_HOUR := 13.5 # at normal speed and faster, days are too short to watch: it stays a working day

var building: Building
var crowd: Crowd
var walkers := Walkers.new() # robots and the cat
var traffic := Traffic.new()
var town := Town.new() # what the company changed around itself
var photo := false # the camera is out: people move, but no day passes
var _seen_rooms := -1 # rooms and purchases that were there when we last looked
var _seen_buys := {}
var around: Surroundings
var rig: Rig
var builder: Builder
var active := false
var demo := false # behind the title: turns slowly, and nobody can click
var chosen := {"kind": "", "id": 0}
var hour := 10.0
var racks := 0 # that stand in this building
var guest := {} # another company whose building is visited; the own one waits meanwhile
var place := 0 # which building: 0 is the office, any other number a data centre
var level := 0 # the floor in view; one above the highest shows the roof
var _key := ""
var _company := ""
var _campus := {} # the finished building, not the draft
var _mark: MeshInstance3D
var _label: Label3D
var _slow := 0.0
var covered := false # a dialog lies over the view
const EDGE := 4.0
var _shake := 0.0 # seconds the earth still shakes
var _shook := -1 # the day it last did
var _force := 0.0
var _water: MeshInstance3D
var _mode := "" # what a held button does with the view: turn, pull or nothing
var _button := 0
var _device := 0
var _down := Vector2.ZERO
var _moved := false
var _last := Vector2.ZERO # where the pointer was, while a button moves the view
var _mouse := Vector2(100, 100)
var _inside := false
var _waited := 0.0
var _lamp := 0.0
var _wind := 0.5
var heat := false # colours each server room by how warm it is
var _heat: Node3D
var _heat_key := ""
var _alarms: Node3D # signs above machines that failed
var _alarm_key := ""

func _init() -> void:
	around = Surroundings.new()
	building = Building.new()
	crowd = Crowd.new()
	rig = Rig.new()
	builder = Builder.new()
	for n in [around, traffic, town, building, crowd, walkers, rig, builder]:
		add_child(n)
	builder.view = self
	_mark = MeshInstance3D.new()
	_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mark)
	_label = _sign()
	add_child(_label)
	_heat = Node3D.new()
	add_child(_heat)
	_alarms = Node3D.new()
	add_child(_alarms)

static func _sign() -> Label3D:
	var l := Label3D.new()
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.fixed_size = true
	l.pixel_size = 0.00055
	l.font_size = 30
	l.outline_size = 12
	l.outline_modulate = Color(0.04, 0.07, 0.11, 0.9)
	l.render_priority = 5
	return l

## Shows a company; the building is only made again when it has changed.
func sync(w: Dictionary) -> void:
	if builder.on:
		return
	if guest:
		w = guest
	if place != 0 and Centre.plan(w, place).is_empty():
		place = 0
	var c := Centre.plan(w, place)
	_campus = c
	var key := "%s %s %s" % [w.co.name, w.co.founded, hash(c.rooms) ^ hash(c.items.map(func(i): return [i.id, i.x, i.z, i.rot, i.floor])) ^ hash(c.holes) ^ hash(c.walls) ^ hash(c.land)]
	key += " %d" % place
	if key != _key:
		var company := "%s %s %d" % [w.co.name, w.co.founded, place]
		var fresh := _company != company # another company; after building work the view stays where it is
		_company = company
		_key = key
		if fresh:
			level = 0
		level = mini(level, highest())
		_apply_level()
		if fresh:
			crowd.clear()
			building._state = {} # numbers of furniture count from one in every building
		crowd.place = place
		_sky(w)
		around.show_land(c)
		if fresh or traffic.land != Campus.bounds(c): # with more land the road moves too
			traffic.show_land(c)
		if fresh:
			_seen_rooms = -1
		elif _seen_rooms >= 0 and c.rooms.size() > _seen_rooms:
			var bounds := Campus.box_of(c.rooms[-1])
			traffic.build(Vector3(bounds.position.x - 3.0, 0.0, bounds.position.y - 3.0))
		_seen_rooms = c.rooms.size()
		building.show_campus(c)
		crowd.show_campus(w, c, Paths.new(c))
		if fresh:
			rig.look_at_land(c)
		rig.limits = Rect2(Campus.bounds(c)).grow(12.0)
		mark()
	crowd.world = w
	crowd.refresh()
	walkers.show_all(_others(w), crowd.paths, c, _key)
	_goods(w)
	_racks(w)
	_sky(w)
	around.spared = Town.sites(w, c) if place == 0 else []
	around.show_land(c) # only does something when the season has changed
	town.show_all(w, c, place)
	_elements(w, c)
	_wind = clampf(Energy.wind(w.co.region if place <= 0 else Centre.find(w, place).region, int(w.day)) * 2.2, 0.05, 1.0)
	show_heat()
	show_alarms()

## The earth and the water: only here, where the company lives.
func _elements(w: Dictionary, c: Dictionary) -> void:
	var o: Dictionary = w.get("nature", {})
	var s: Dictionary = o.get("shake", {})
	if s and place <= 0 and int(s.day) == int(w.day) and _shook != int(s.day) and not demo:
		_shook = int(s.day)
		_shake = 5.5
		_force = s.force
		shook.emit(s.force)
	var deep: float = Nature.depth(w) if o and place == 0 and guest.is_empty() else 0.0
	if deep <= 0.0:
		if _water != null: _water.visible = false
		return
	if _water == null:
		_water = MeshInstance3D.new()
		_water.mesh = PlaneMesh.new()
		_water.material_override = Mats.flood()
		_water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_water.position.y = -0.3
		add_child(_water)
	var b := Rect2(Campus.bounds(c)).grow(70.0)
	(_water.mesh as PlaneMesh).size = b.size
	var inside: bool = not o.flood.get("held", false)
	_water.position.x = b.get_center().x
	_water.position.z = b.get_center().y
	_water.set_meta("deep", deep if inside else minf(deep, 0.09)) # behind the wall it is only a puddle
	_water.visible = true

func shaking() -> bool:
	return _shake > 0.0

## What was bought arrives in a lorry.
func _goods(w: Dictionary) -> void:
	var now := {"company": _company.get_slice(" ", 0) + str(w.co.founded), "n": w.transactions.filter(func(x): return x.cat == "equipment").size(), "last": int(w.transactions[-1].day) if w.transactions else 0}
	if _seen_buys.get("company", "") == now.company and now.n > int(_seen_buys.n):
		traffic.deliver()
	_seen_buys = now

## The film of the photo mode shows the building as it was.
func show_past(c: Dictionary) -> void:
	_key = ""
	around.show_land(c)
	building.show_campus(c)
	level = mini(level, maxi(0, Campus.floors(c) - 1)) if not on_roof() else Campus.floors(c)
	_apply_level()

## Everything as it is today.
func again() -> void:
	_key = ""
	sync(Game.w)

func refresh_sky() -> void:
	_sky(seen())

## The company whose building is in view.
func seen() -> Dictionary:
	return guest if guest else Game.w

func show_names(on: bool) -> void:
	_label.visible = on
	_alarms.visible = on
	_heat.visible = on

## Who else walks around here: robots that work in this building, and the cat.
func _others(w: Dictionary) -> Array:
	var out := []
	if place == 0 and w.get("life", {}).get("cat", {}):
		out.append({"kind": "cat", "look": int(w.life.cat.coat)})
	for x in w.get("robots", {}).get("own", []):
		if int(x.place) == place:
			var r := Robots.find(w, int(x.made))
			if r:
				for i in mini(int(x.n), 4):
					out.append({"kind": r.kind, "look": Robots.BODIES.keys().find(r.body)})
	if place == 0 and w.has("museum") and Museum.open(w) and w.campus.items.any(func(i): return int(i.floor) == 0 and Museum.THINGS.has(i.kind)):
		for k in clampi(ceili(Museum.visitors(w) / 260.0), 1, 7):
			out.append({"kind": "guest", "look": 400 + k * 37})
	return out

## The weather and the season where this building stands.
func _sky(w: Dictionary) -> void:
	var r: String = w.co.region if place <= 0 else Energy.clime(Centre.find(w, place))
	var day := int(w.day)
	around.terrain = _campus.get("terrain", "")
	var mild: float = Energy.CLIMATE[r].mean + Energy.CLIMATE[r].swing * Energy._season(day)
	around.show_sky(Energy.weather(r, day), Energy.season(r, day), mild < 3.4, Game.settings.graphics == "low")

## A red sign over every machine of this floor that waits for a repair.
func show_alarms() -> void:
	var on: bool = not builder.on and not building.roofed and not _campus.is_empty() and Game.running() and guest.is_empty()
	var list: Array = Ops.open_at(Game.w, place) if on else []
	var key := "%d %d %s" % [place, level, list.map(func(j): return [j.item, int(j.who) != 0, int(j.left * 2.0)])] if list else ""
	if key == _alarm_key and (list or _alarms.get_child_count() == 0):
		return
	_alarm_key = key
	for n in _alarms.get_children():
		n.queue_free()
	for j in list:
		var i := Campus.item(_campus, int(j.item))
		if i.is_empty() or int(i.floor) != level:
			continue
		var s := Campus.size_of(i.kind, int(i.rot))
		var at := Vector3(i.x + s.x / 2.0, 0, i.z + s.y / 2.0)
		var c := Color("ffb02e") if int(j.who) != 0 else Color("ff4133")
		var m := Mold.new()
		m.on("film")
		ring(m, Rect2(Vector2(i.x, i.z), Vector2(s)).grow(0.12), 0.1, 0.05)
		var n := MeshInstance3D.new()
		n.mesh = m.mesh({"film": Mats.film(Color(c, 0.95))})
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var l := _sign()
		l.text = "⚠ %s\n%s" % [T.t(Ops.WHAT[j.what]), T.pct(1.0 - j.left / j.work)] if list.size() < 7 else "⚠"
		l.font_size = 24
		l.modulate = c.lightened(0.25)
		l.position = at + Vector3(0, 3.0, 0)
		_alarms.add_child(n)
		_alarms.add_child(l)
	_alarms.position.y = level * Building.STOREY

## A film over the floor of each server room, from blue to red, with its temperature above.
func show_heat() -> void:
	var on := heat and guest.is_empty() and not builder.on and not building.roofed and not _campus.is_empty() and Game.w != null and not Game.w.is_empty()
	var halls: Array = Energy.place(Game.w, place).get("halls", []) if on else []
	var key := "%d %d %s" % [place, level, halls.map(func(h): return [h.id, roundi(h.temp)])] if on else ""
	if key == _heat_key and (on or _heat.get_child_count() == 0):
		return
	_heat_key = key
	for n in _heat.get_children():
		n.queue_free()
	for h in halls:
		var r := Campus.room(_campus, int(h.id))
		if r.is_empty() or int(r.floor) != level:
			continue
		var part: float = clampf((h.temp - 18.0) / 24.0, 0.0, 1.0)
		var c := Color("3d8bff").lerp(Color("f2b632"), part * 2.0) if part < 0.5 else Color("f2b632").lerp(Color("ff3a2a"), part * 2.0 - 1.0)
		var m := Mold.new()
		m.on("film")
		for cell in r.cells:
			m.quad([Vector3(cell.x, 0.06, cell.z), Vector3(cell.x + 1, 0.06, cell.z), Vector3(cell.x + 1, 0.06, cell.z + 1), Vector3(cell.x, 0.06, cell.z + 1)], [Vector3.UP], Color.WHITE)
		var n := MeshInstance3D.new()
		n.mesh = m.mesh({"film": Mats.film(Color(c, 0.5))})
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var l := _sign()
		l.text = "%s\n%s / %s kW" % [T.degrees(h.temp), T.kw(h.heat), T.kw(h.can)]
		l.modulate = c.lightened(0.35)
		var b := Campus.box_of(r)
		l.position = Vector3(b.get_center().x, 2.9, b.get_center().y)
		_heat.add_child(n)
		_heat.add_child(l)
	_heat.position.y = level * Building.STOREY

## The highest floor that can be shown: the roof, or while building the next floor that may be built.
func highest() -> int:
	if builder.on:
		return Campus.floors(builder.draft)
	return Campus.floors(_campus) if _campus else 0

func on_roof() -> bool:
	return building.roofed

func _apply_level() -> void:
	var c: Dictionary = builder.draft if builder.on else _campus
	var top := Campus.floors(c) if c else 1
	building.level = level
	building.roofed = not builder.on and level >= top
	crowd.level = level
	walkers.show_level(level)
	around.level = level
	rig.height = mini(level, top) * Building.STOREY - (Building.STOREY if building.roofed and top > 0 else 0.0)

func set_level(n: int) -> void:
	n = clampi(n, 0, highest())
	if n == level:
		return
	level = n
	_apply_level()
	if builder.on:
		builder.floor_changed()
	else:
		building.refresh()
		for id in crowd.people:
			crowd._draw(crowd.people[id], 0.001, 1.0)
	if chosen.kind != "" and _floor_of(chosen.kind, chosen.id) != level:
		chosen = {"kind": "", "id": 0}
	mark()
	show_heat()
	show_alarms()
	levelled.emit()

## Where something is, or -1.
func _floor_of(kind: String, id: int) -> int:
	var c: Dictionary = builder.draft if builder.on else building.campus
	match kind:
		"person": return crowd.floor_of(id)
		"item": return int(Campus.item(c, id).get("floor", -1))
		"room": return int(Campus.room(c, id).get("floor", -1))
	return -1

func forget() -> void:
	_key = ""
	_company = ""
	place = 0
	level = 0
	crowd.clear()
	choose("", 0)

## The building in view: the plan while building, otherwise what stands there.
func shown() -> Dictionary:
	return builder.draft if builder.on else _campus

## Goes to another building of the company.
func visit(to: int) -> void:
	if to == place or builder.on:
		return
	choose("", 0)
	place = to
	sync(Game.w)
	levelled.emit()

## Racks light up for the cards that stand in them.
func _racks(w: Dictionary) -> void:
	racks = 0
	var cards: int = Centre.placed(w).get(place, 0)
	var owners := Cloud.map(w, place)
	var works := Rnd.training_wanted(w)
	var hosts: bool = not w.deployments.is_empty()
	var k := 0
	for i in _campus.items:
		if i.kind in ["locker", "rack", "pod", "bath"]:
			racks += 1
			var most := Build.RACK_CARDS * int(Build.ITEMS[i.kind].get("load", 1))
			var here := clampi(cards, 0, most)
			if owners.has(int(i.id)):
				building.set_state(int(i.id), 0.0 if i.get("off", false) else 1.0, 0.5)
				continue
			cards -= here
			if i.get("off", false):
				here = 0
			building.set_state(int(i.id), here / float(most), 0.0 if here == 0 else (1.0 if works and (k % 3 != 0 or not hosts) else (0.5 if hosts else 0.0)))
			k += 1
		elif i.kind in ["console", "videowall"]:
			building.set_state(int(i.id), 1.0)

func set_active(on: bool) -> void:
	active = on
	_let_go()
	visible = on
	set_process(on)
	get_viewport().disable_3d = not on

func _process(delta: float) -> void:
	delta = minf(delta, 0.1)
	var typing := get_viewport().gui_get_focus_owner() is LineEdit
	rig.step(delta, not typing and not covered, _edge(delta))
	var speed: int = 2 if demo else (1 if photo else Game.speed)
	if demo:
		rig.yaw += delta * 0.035
	if photo:
		pass # the player chooses the hour
	elif speed == 1 or speed > 1 and Game.settings.get("nights", true): # one day in a little more than a minute; the night passes quickly
		hour += delta * (11.0 / 62.0 if hour >= 7.5 and hour < 19.0 else 13.0 / 13.0)
		hour = fmod(hour, 24.0)
	elif speed > 1:
		hour = move_toward(hour, SHOWN_HOUR, delta * 4.0) if hour < 9.0 or hour > 17.0 else 9.0 + fmod(hour - 9.0 + delta * 0.05, 8.0)
	var here := hour_here()
	around.eye = rig._far
	around.hour(here)
	around.drops.step(delta, rig.goal)
	if speed > 0:
		around.blow(_wind, delta)
	if (speed > 0 or demo) and Game.settings.motion:
		traffic.step(delta, PACE[speed], around.night)
		town.step(delta, PACE[speed], around.night, traffic)
	if speed > 0 and Game.settings.motion:
		building.blow(0.35 + 0.9 * _wind, delta)
	crowd.hour = here
	if speed > 0 and not builder.on and Game.settings.motion:
		crowd.step(delta, PACE[speed], rig.camera.global_position)
		walkers.hour = here
		walkers.step(delta, PACE[speed])
		building.swing(crowd.spots(), crowd.riders(), delta)
		for i in building.campus.get("items", []):
			if i.kind in ["desk", "boss"]:
				building.set_state(int(i.id), 1.0 if crowd.lit.get(int(i.user), 0) == int(i.id) else 0.0)
	if _shake > 0.0:
		_shake -= delta
		var k: float = _force * minf(1.0, _shake / 1.6)
		var t := Time.get_ticks_msec() / 1000.0
		rig.camera.h_offset = (sin(t * 37.0) + sin(t * 61.0) * 0.6) * k * 0.42
		rig.camera.v_offset = (sin(t * 43.0) + sin(t * 71.0) * 0.5) * k * 0.3
		building.rotation.z = sin(t * 29.0) * k * 0.0035
		if _shake <= 0.0:
			rig.camera.h_offset = 0.0
			rig.camera.v_offset = 0.0
			building.rotation.z = 0.0
	if _water != null and _water.visible:
		_water.position.y = lerpf(_water.position.y, _water.get_meta("deep") + sin(Time.get_ticks_msec() / 900.0) * 0.012, minf(1.0, delta * 1.5))
	_follow()

## The hour in the building that is shown. While days fly past, it is always day.
func hour_here() -> float:
	if place == 0 or demo or photo or not Game.running() or Game.speed > 1 and not Game.settings.get("nights", true):
		return hour
	return Abroad.hour(Game.w, place, hour)

# ---------- pointing and choosing ----------

func choose(kind: String, id: int) -> void:
	var f := _floor_of(kind, id)
	if f >= 0 and f != level and (kind != "person" or crowd.people[id].here):
		chosen = {"kind": "", "id": 0}
		set_level(f)
	chosen = {"kind": kind, "id": id}
	mark()
	if kind == "person" and crowd.people.has(id) and is_inside_tree():
		# somebody behind a panel comes into view
		var at := rig.camera.unproject_position(crowd.people[id].node.position + Vector3(0, 1.8, 0))
		var size := get_viewport().get_visible_rect().size
		if not Rect2(20, 76, size.x - 40, size.y - 236).has_point(at) or (at.x < 560 and at.y < 290) or (at.x > size.x - 420 and at.y < 440):
			rig.focus(crowd.people[id].node.position)
	picked.emit(chosen)

## The outline of what is chosen.
func mark() -> void:
	_mark.mesh = null
	_mark.position = Vector3(0, level * Building.STOREY, 0)
	_label.text = ""
	var c: Dictionary = builder.draft if builder.on else building.campus
	if c.is_empty():
		return
	var m := Mold.new()
	m.on("film")
	match chosen.kind:
		"room":
			var r := Campus.room(c, chosen.id)
			if r.is_empty():
				return
			for cell in r.cells:
				m.quad([Vector3(cell.x, 0.05, cell.z), Vector3(cell.x + 1, 0.05, cell.z), Vector3(cell.x + 1, 0.05, cell.z + 1), Vector3(cell.x, 0.05, cell.z + 1)], [Vector3.UP], Color.WHITE)
			_mark.mesh = m.mesh({"film": Mats.film(Color(1.0, 0.48, 0.1, 0.3))})
			var b := Campus.box_of(r)
			_label.text = Campus.label(c, r)
			_label.position = Vector3(b.get_center().x, 3.3 + level * Building.STOREY, b.get_center().y)
		"item":
			var i := Campus.item(c, chosen.id)
			if i.is_empty():
				return
			ring(m, Rect2(Vector2(i.x, i.z), Vector2(Campus.size_of(i.kind, i.rot))), 0.07)
			_mark.mesh = m.mesh({"film": Mats.film(Color(1.0, 0.52, 0.12, 0.95))})

static func ring(m: Mold, r: Rect2, w: float, y := 0.07) -> void:
	for q in [Rect2(r.position, Vector2(r.size.x, w)), Rect2(r.position.x, r.end.y - w, r.size.x, w), Rect2(r.position, Vector2(w, r.size.y)), Rect2(r.end.x - w, r.position.y, w, r.size.y)]:
		m.quad([Vector3(q.position.x, y, q.position.y), Vector3(q.end.x, y, q.position.y), Vector3(q.end.x, y, q.end.y), Vector3(q.position.x, y, q.end.y)], [Vector3.UP], Color.WHITE)

func _follow() -> void:
	if chosen.kind != "person" or not crowd.people.has(chosen.id):
		return
	var p: Dictionary = crowd.people[chosen.id]
	if not p.node.visible:
		_label.text = ""
		_mark.mesh = null
		return
	if _mark.mesh == null:
		var m := Mold.new()
		m.on("film")
		for k in 28:
			var a := TAU * k / 28.0
			var b := TAU * (k + 1) / 28.0
			m.quad([Vector3(cos(a) * 0.42, 0.05, sin(a) * 0.42), Vector3(cos(b) * 0.42, 0.05, sin(b) * 0.42), Vector3(cos(b) * 0.52, 0.05, sin(b) * 0.52), Vector3(cos(a) * 0.52, 0.05, sin(a) * 0.52)], [Vector3.UP], Color.WHITE)
		_mark.mesh = m.mesh({"film": Mats.film(Color(1.0, 0.52, 0.12, 0.95))})
	_mark.position = Vector3(p.node.position.x, p.node.position.y - p.drop - 0.02, p.node.position.z)
	_label.text = p.staff.name
	_label.position = p.node.position + Vector3(0, 2.15 - p.drop * 0.3, 0)

func at_pointer(p: Vector2) -> Dictionary:
	var best := {"kind": "", "id": 0}
	var near := 26.0 * get_viewport().get_visible_rect().size.y / 900.0
	for id in crowd.people:
		var n: Node3D = crowd.people[id].node
		if not n.visible or rig.camera.is_position_behind(n.position) or on_roof():
			continue
		if crowd.floor_of(id) != level and crowd.paths.map.room.has(Paths.cell_of(crowd.people[id].at)):
			continue # under a floor or a roof
		var a := rig.camera.unproject_position(n.position + Vector3(0, 0.3, 0))
		var b := rig.camera.unproject_position(n.position + Vector3(0, 1.65, 0))
		var d := Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p)
		if d < minf(near, maxf(9.0, a.distance_to(b) * 0.4)):
			near = d
			best = {"kind": "person", "id": id}
	for x in walkers.list:
		if x.kind == "cat" and level == 0 and not on_roof() and not rig.camera.is_position_behind(x.node.position):
			if rig.camera.unproject_position(x.node.position + Vector3(0, 0.2, 0)).distance_to(p) < near:
				return {"kind": "cat", "id": 1}
	if best.kind != "":
		return best
	var c: Dictionary = building.campus
	var o := rig.camera.project_ray_origin(p)
	var dir := rig.camera.project_ray_normal(p)
	if c.is_empty() or dir.y > -0.01 or on_roof():
		return best
	o.y -= level * Building.STOREY
	var map := Campus.map(c)
	for y in [1.2, 0.75, 0.3, 0.0]: # things have some height: try from above
		var q: Vector3 = o + dir * ((y - o.y) / dir.y)
		var cell := Vector3i(floori(q.x), level, floori(q.z))
		if map.item.has(cell) and (y > 0.4 or map.solid.has(cell) or y == 0.0):
			return {"kind": "item", "id": map.item[cell]}
	var q := o + dir * (-o.y / dir.y)
	var cell := Vector3i(floori(q.x), level, floori(q.z))
	if map.room.has(cell):
		return {"kind": "room", "id": map.room[cell]}
	return best

## Where the mouse pushes the view: it has to stay at the edge of the window for a moment.
func _edge(delta: float) -> Vector2:
	var m := Vector2.ZERO
	if Game.settings.edge and _inside and not demo and not covered and _mode == "" and get_window().has_focus():
		var size := get_viewport().get_visible_rect().size
		m = Vector2(float(_mouse.x >= size.x - EDGE) - float(_mouse.x <= EDGE), float(_mouse.y >= size.y - EDGE) - float(_mouse.y <= EDGE))
	_waited = _waited + delta if m != Vector2.ZERO else 0.0
	return m if _waited > 0.2 else Vector2.ZERO

func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_MOUSE_ENTER: _inside = true
		NOTIFICATION_WM_MOUSE_EXIT: _inside = false
		NOTIFICATION_APPLICATION_FOCUS_OUT: _let_go()

func _hold(mode: String, e: InputEventMouseButton) -> void:
	_mode = mode
	_button = e.button_index
	_device = e.device
	_down = e.position
	_last = e.position
	_moved = false

func _let_go() -> void:
	_mode = ""
	if rig != null:
		rig.pulling = false
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)

## While a button moves the view, the mouse belongs to the view, also above the panels.
func _input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		_mouse = e.position
		_inside = true
	if _mode == "" or not e is InputEventMouse or e.device != _device:
		return
	if e is InputEventMouseMotion:
		if not _moved and _down.distance_to(e.position) < 6.0:
			return
		if _mode == "turn":
			rig.drag_turn(e.position - _last)
		else:
			if not _moved:
				rig.pulling = true
				Input.set_default_cursor_shape(Input.CURSOR_DRAG)
			rig.drag_pull(_last, e.position)
		_moved = true
		_last = e.position
		get_viewport().set_input_as_handled()
	elif e.button_index == _button and not e.pressed:
		var was := _mode
		_let_go()
		if not _moved and was == "turn" and builder.on:
			builder.cancel()
		elif not _moved and was == "pull" and _button == MOUSE_BUTTON_LEFT and not builder.on:
			var hit := at_pointer(e.position)
			choose(hit.kind, hit.id)
		if not builder.on or was == "turn" or _button != MOUSE_BUTTON_LEFT:
			get_viewport().set_input_as_handled()

func _unhandled_input(e: InputEvent) -> void:
	if not active or demo:
		return
	if e is InputEventMouseButton:
		match e.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				if e.pressed: rig.zoom(-1.0, e.position)
			MOUSE_BUTTON_WHEEL_DOWN:
				if e.pressed: rig.zoom(1.0, e.position)
			MOUSE_BUTTON_RIGHT:
				if e.pressed: _hold("turn", e)
			MOUSE_BUTTON_MIDDLE:
				if e.pressed: _hold("pull", e)
			MOUSE_BUTTON_LEFT:
				if builder.on:
					builder.press(e.position, e.pressed)
				if e.pressed and (not builder.on or builder.empty_handed()): # nothing under the pointer that could be moved
					_hold("pull", e)
	elif e is InputEventMouseMotion:
		if builder.on:
			builder.point(e.position)
	elif e is InputEventKey and e.pressed:
		if builder.on and builder.key(e):
			get_viewport().set_input_as_handled()
			return
		if e.echo:
			return
		match e.keycode:
			KEY_Q: rig.turn(-1)
			KEY_E: rig.turn(1)
			KEY_HOME: rig.look_at_land(building.campus, false)
			KEY_PAGEUP: set_level(level + 1)
			KEY_PAGEDOWN: set_level(level - 1)
			_: return
		get_viewport().set_input_as_handled()
