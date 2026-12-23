class_name Surroundings
extends Node3D
## Everything around the building: the land and its borders, road, parked
## cars, trees, neighbours, sun and sky.

var sun: DirectionalLight3D
var env: Environment
var lights := [] # one lamp for each room, for the evening
var level := 0 # lamps above the floor in view stay off
var _made := ""
var _stuff: Node3D
var _sky: ProceduralSkyMaterial

func _init() -> void:
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 190.0
	sun.directional_shadow_blend_splits = true
	sun.shadow_blur = 1.4
	sun.shadow_bias = 0.03
	sun.shadow_normal_bias = 1.2
	sun.light_angular_distance = 0.6
	sun.light_specular = 0.12 # no blinding reflections from table tops
	add_child(sun)
	env = Environment.new()
	_sky = ProceduralSkyMaterial.new()
	_sky.sky_horizon_color = Color("c9dbe6")
	_sky.ground_horizon_color = Color("b9c4b4")
	_sky.ground_bottom_color = Color("7d8a70")
	env.sky = Sky.new()
	env.sky.sky_material = _sky
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("a9bfae")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 5.5
	env.ssao_enabled = true
	env.ssao_radius = 1.1
	env.ssao_intensity = 2.6
	env.ssao_power = 1.7
	env.ssao_detail = 0.6
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_bloom = 0.02
	env.glow_hdr_threshold = 1.15
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.0
	env.adjustment_contrast = 1.04
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 130.0
	env.fog_depth_end = 420.0
	env.fog_density = 0.55
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	hour(13.0)

## The light of the day. 24-hour clock.
func hour(h: float) -> void:
	var day: float = clampf(sin((h - 6.0) / 13.5 * PI), 0.0, 1.0) if h > 6.0 and h < 19.5 else 0.0
	var low := pow(1.0 - day, 2.5)
	var t := (h - 13.0) / 7.0
	sun.rotation = Vector3(-deg_to_rad(lerpf(24.0, 58.0, day)), deg_to_rad(-38.0 - t * 62.0), 0)
	sun.light_energy = lerpf(0.05, 1.55, smoothstep(0.0, 0.5, day))
	sun.light_color = Color("fff3e0").lerp(Color("ff9d5c"), low * 0.85) if day > 0.0 else Color("7f9bd0")
	var night := 1.0 - smoothstep(0.0, 0.42, day)
	env.ambient_light_color = Color("cfdcec").lerp(Color("5a6f9c"), night)
	env.ambient_light_energy = lerpf(0.58, 0.34, night)
	env.background_color = Color("a9bfae").lerp(Color("1b2638"), night)
	env.fog_light_color = Color("bccfd2").lerp(Color("1b2638"), night)
	for l in lights:
		l.light_energy = night * 1.5
		l.visible = night > 0.02 and int(l.get_meta("floor")) <= level

func show_land(c: Dictionary) -> void:
	var site := int(c.get("site", 0))
	var out := {} # cells with panels, turbines and other things outside
	for i in c.items:
		if int(i.floor) == 0 and Build.ITEMS[i.kind].get("out", false):
			for cell in Campus.cells_of(i.kind, i.x, i.z, 0, i.rot):
				out[cell] = true
	var key := str(site) + str(c.land) + str(c.offers.map(func(o): return o.rect)) + str(c.rooms.size()) + str(c.holes.size()) + str(Campus.floors(c)) + str(hash(out.keys()))
	if key == _made:
		return
	_made = key
	if _stuff:
		_stuff.queue_free()
	_stuff = Node3D.new()
	add_child(_stuff)
	var b := Campus.bounds(c)
	var road_z: float = b.end.y + 4.0
	var r := RandomNumberGenerator.new()
	r.seed = 77 + site * 31
	# grass: everything, and the company's own land a little brighter
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(900, 900)
	ground.mesh = plane
	ground.material_override = Mats.grass()
	ground.position = Vector3(b.get_center().x, -0.03, b.get_center().y)
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stuff.add_child(ground)
	var m := Mold.new()
	m.look(0.95)
	# pavement, road and its lines
	var x0 := b.position.x - 260.0
	var long := b.size.x + 520.0
	var mid := x0 + long / 2.0
	m.on("floor")
	m.glow = 4.0
	_flat(m, Rect2(x0, road_z - 2.6, long, 2.2), 0.05, Color("b4b7b8"))
	_flat(m, Rect2(x0, road_z + 8.4, long, 2.2), 0.05, Color("b4b7b8"))
	_flat(m, Rect2(x0, road_z - 0.4, long, 8.8), 0.0, Color("5b5f65"))
	m.glow = 0.0
	m.on("solid")
	m.box(Vector3(mid, 0.04, road_z - 0.38), Vector3(long, 0.1, 0.16), Color("9a9d9f"), 0.02)
	m.box(Vector3(mid, 0.04, road_z + 8.38), Vector3(long, 0.1, 0.16), Color("9a9d9f"), 0.02)
	for k in int(long / 6.0):
		_flat(m, Rect2(x0 + k * 6.0, road_z + 3.93, 3.0, 0.14), 0.02, Color("e8e6dc"))
	# paths from each outer door to the pavement
	var map := Campus.map(c)
	m.on("floor")
	m.glow = 4.0
	var gates := []
	for e in c.holes:
		if not Build.HOLES[c.holes[e]].through:
			continue
		var s := Campus.sides(e)
		for i in 2:
			if not map.room.has(s[i]) and map.room.has(s[1 - i]) and s[i].z > s[1 - i].z:
				var clear := true
				for z in range(s[i].z, b.end.y):
					clear = clear and not map.room.has(Vector3i(s[i].x, 0, z)) and not out.has(Vector3i(s[i].x, 0, z))
				if clear:
					_flat(m, Rect2(s[i].x - (0.0 if c.holes[e] == "gate" else 0.15), s[i].z, 1.0 if c.holes[e] == "gate" else 1.3, road_z - 2.6 - s[i].z), 0.03, Color("c3bfb4") if c.holes[e] != "gate" else Color("85888c"))
					gates.append(s[i].x)
	# parking beside the entrance
	var cars := clampi(b.size.x / 12, 2, 10)
	var px: float = b.end.x - cars * 2.9 - 1.5
	_flat(m, Rect2(px - 0.6, road_z - 8.4, cars * 2.9 + 1.2, 5.9), 0.02, Color("6a6e74"))
	m.glow = 0.0
	m.on("solid")
	for k in cars + 1:
		_flat(m, Rect2(px + k * 2.9 - 0.06, road_z - 8.0, 0.12, 5.0), 0.035, Color("e8e6dc"))
	# a low fence and posts around the land
	for o in [[b.position.x, b.position.y, b.end.x, b.position.y], [b.position.x, b.position.y, b.position.x, b.end.y], [b.end.x, b.position.y, b.end.x, b.end.y]]:
		var from := Vector3(o[0], 0, o[1])
		var to := Vector3(o[2], 0, o[3])
		var n := int(from.distance_to(to) / 2.0)
		m.look(0.8)
		for k in n + 1:
			var p := from.lerp(to, float(k) / n)
			m.box(p + Vector3(0, 0.45, 0), Vector3(0.09, 0.9, 0.09), Color("7a6350"), 0.01)
		var size := to - from
		for y in [0.35, 0.75]:
			m.box((from + to) / 2.0 + Vector3(0, y, 0), Vector3(maxf(0.05, absf(size.x)), 0.09, maxf(0.05, absf(size.z))), Color("8d735d"), 0.01)
	if site == 0:
		_neighbours(m, r, b, road_z)
	else: # in the country, beside a power line
		_pylons(m, b)
	var n := MeshInstance3D.new()
	n.mesh = m.mesh(Mats.all())
	_stuff.add_child(n)
	_trees(r, b, road_z, map.room.merged(out), px, gates)
	_cars(r, px, road_z, cars, b)
	_lamps(c)

static func _flat(m: Mold, r: Rect2, y: float, c: Color) -> void:
	m.quad([Vector3(r.position.x, y, r.position.y), Vector3(r.end.x, y, r.position.y), Vector3(r.end.x, y, r.end.y), Vector3(r.position.x, y, r.end.y)], [Vector3.UP], c)

## A high-voltage line behind a data centre, with a branch to the building.
func _pylons(m: Mold, b: Rect2i) -> void:
	var z := b.position.y - 16.0
	var steel := Color("98a2aa")
	var last := []
	for k in range(-3, 5):
		var x := b.get_center().x + k * 46.0
		m.look(0.5, 0.5)
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				m.rod(Vector3(x + sx * 2.0, 0, z + sz * 2.0), Vector3(x + sx * 0.4, 17.0, z + sz * 0.4), 0.11, steel, 5, 0.07)
		for q in 5: # braces
			var y := 1.5 + q * 3.2
			var wide := lerpf(2.0, 0.4, y / 17.0)
			var next := lerpf(2.0, 0.4, (y + 3.0) / 17.0)
			for s in [-1.0, 1.0]:
				m.rod(Vector3(x - wide, y, z + s * wide), Vector3(x + next, y + 3.0, z + s * next), 0.05, steel, 4)
				m.rod(Vector3(x + s * wide, y, z - wide), Vector3(x + s * next, y + 3.0, z + next), 0.05, steel, 4)
		var hooks := []
		for q in [[13.0, 4.2], [16.0, 3.2]]:
			m.rod(Vector3(x, q[0], z - q[1]), Vector3(x, q[0], z + q[1]), 0.1, steel, 5)
			for s in [-1.0, 1.0]:
				m.look(0.3).cylinder(Vector3(x, q[0] - 0.9, z + s * q[1]), 0.1, 0.9, Color("8a4a34"), 8)
				hooks.append(Vector3(x, q[0] - 0.9, z + s * q[1]))
		for i in last.size(): # sagging wires
			m.look(0.6, 0.2)
			var from: Vector3 = last[i]
			for t in 6:
				var a := t / 6.0
				var e := (t + 1) / 6.0
				m.rod(from.lerp(hooks[i], a) - Vector3(0, 5.0 * a * (1.0 - a), 0), from.lerp(hooks[i], e) - Vector3(0, 5.0 * e * (1.0 - e), 0), 0.035, Color("30363c"), 4)
		last = hooks

## Plain office blocks far enough away not to distract.
func _neighbours(m: Mold, r: RandomNumberGenerator, b: Rect2i, road_z: float) -> void:
	for side in 2:
		var x: float = b.position.x - 150.0
		while x < b.end.x + 150.0:
			var w := r.randf_range(14.0, 30.0)
			var d := r.randf_range(12.0, 22.0)
			var h := r.randf_range(5.0, 17.0)
			var z: float = b.position.y - b.size.y / 2.0 - 26.0 - r.randf() * 14.0 if side == 0 else road_z + 24.0 + r.randf() * 10.0
			var c: Color = [Color("a7adb3"), Color("b7a99a"), Color("8f9aa8"), Color("c2bdb1"), Color("9c8779")][r.randi() % 5]
			m.look(0.85).box(Vector3(x + w / 2.0, h / 2.0, z), Vector3(w, h, d), c, 0.05)
			m.box(Vector3(x + w / 2.0, h + 0.15, z), Vector3(w + 0.4, 0.3, d + 0.4), c.darkened(0.35), 0.03)
			m.box(Vector3(x + w * 0.3, h + 0.8, z), Vector3(2.4, 1.2, 1.8), Color("888e94"), 0.05)
			m.look(0.15, 0.3)
			for f in int(h / 3.2):
				m.box(Vector3(x + w / 2.0, 1.9 + f * 3.2, z), Vector3(w - 1.6, 1.4, d + 0.08), Color("3d5266"), 0.0)
				m.box(Vector3(x + w / 2.0, 1.9 + f * 3.2, z), Vector3(w + 0.08, 1.4, d - 1.6), Color("3d5266"), 0.0)
			x += w + r.randf_range(8.0, 22.0)

static var _tree_meshes := []

static func _tree_mesh(k: int) -> ArrayMesh:
	while _tree_meshes.size() < 4:
		var i := _tree_meshes.size()
		var m := Mold.new()
		var r := RandomNumberGenerator.new()
		r.seed = 5 + i
		m.look(0.9).rod(Vector3.ZERO, Vector3(0.05, 1.9, 0), 0.16, Color("6b513c"), 10, 0.1)
		if i < 3:
			var c: Color = [Color("4f7a3f"), Color("63893f"), Color("b06a48")][i]
			for q in 13:
				var a := TAU * q / 13.0 * 2.1
				var up := 1.9 + 2.0 * q / 13.0 + r.randf() * 0.3
				var far := (1.05 - absf(up - 2.7) * 0.42) * r.randf_range(0.6, 1.0)
				var s := r.randf_range(0.62, 0.95)
				m.ball(Vector3(cos(a) * far, up, sin(a) * far), Vector3(s, s * 0.82, s), c.lightened(r.randf() * 0.1).darkened(r.randf() * 0.16), 12)
			for q in 3:
				m.rod(Vector3(0.03, 1.3 + q * 0.2, 0), Vector3(cos(q * 2.1) * 0.8, 2.3, sin(q * 2.1) * 0.8), 0.05, Color("6b513c"), 6, 0.02)
		else: # a conifer
			for q in 5:
				m.turn(Vector3(0, 0.9 + q * 0.75, 0), [Vector2(1.35 - q * 0.24, 0.0), Vector2(0.05, 1.35)], Color("3f6b4a").lightened(q * 0.03), 11)
				m.turn(Vector3(0, 0.9 + q * 0.75, 0), [Vector2(0.0, 0.12), Vector2(1.35 - q * 0.24, 0.0)], Color("31553a"), 11)
		_tree_meshes.append(m.mesh(Mats.all()))
	return _tree_meshes[k]

func _trees(r: RandomNumberGenerator, b: Rect2i, road_z: float, taken: Dictionary, parking: float, gates: Array) -> void:
	var spots := [[], [], [], []]
	var add := func(x: float, z: float):
		spots[r.randi() % 4].append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(0.85, 1.35)), Vector3(x, 0, z)))
	for k in b.size.x / 7: # behind the building
		add.call(b.position.x + 3.0 + k * 7.0 + r.randf() * 2.0, b.position.y - 2.5 - r.randf() * 3.0)
	for k in b.size.y / 8:
		add.call(b.position.x - 2.5 - r.randf() * 2.0, b.position.y + 3.0 + k * 8.0)
		add.call(b.end.x + 2.5 + r.randf() * 2.0, b.position.y + 3.0 + k * 8.0)
	for k in 90: # all around, away from the company's land
		var x := r.randf_range(b.position.x - 150.0, b.end.x + 150.0)
		var z: float = r.randf_range(b.position.y - 80.0, b.position.y - b.size.y / 2.0 - 4.0) if r.randf() < 0.55 else r.randf_range(road_z + 13.0, road_z + 60.0)
		add.call(x, z)
	for k in 60: # on the land beside and behind the building: nothing hides its front
		var x := r.randf_range(b.position.x + 2.0, b.end.x - 2.0)
		var z := r.randf_range(b.position.y + 2.0, b.end.y - 4.0)
		var front := 0.0
		for cell in taken: # a room, not a thing outside
			front = maxf(front, cell.z) if taken[cell] is int else front
		if z > front - 4.0 and x > b.position.x + 3.0 and x < b.end.x - 3.0 or gates.any(func(g): return absf(g + 0.5 - x) < 3.2):
			continue
		var free := true
		for dx in range(-3, 4):
			for dz in range(-3, 4):
				free = free and not taken.has(Vector3i(floori(x) + dx, 0, floori(z) + dz))
		for list in spots:
			for t in list:
				free = free and Vector2(t.origin.x - x, t.origin.z - z).length() > 4.5
		if free and spots.reduce(func(s, l): return s + l.size(), 0) < 260:
			add.call(x, z)
	for k in 4:
		var n := MultiMeshInstance3D.new()
		n.multimesh = MultiMesh.new()
		n.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		n.multimesh.mesh = _tree_mesh(k)
		n.multimesh.instance_count = spots[k].size()
		for i in spots[k].size():
			n.multimesh.set_instance_transform(i, spots[k][i])
		_stuff.add_child(n)

static func _car(m: Mold, c: Color) -> void:
	m.look(0.25, 0.35)
	m.box(Vector3(0, 0.52, 0), Vector3(1.78, 0.5, 4.3), c, 0.14)
	m.look(0.1, 0.4).box(Vector3(0, 0.98, -0.25), Vector3(1.52, 0.56, 2.15), Color("1d252e"), 0.2)
	m.look(0.25, 0.35).box(Vector3(0, 1.245, -0.28), Vector3(1.36, 0.06, 1.6), c, 0.03)
	for x in [-0.78, 0.78]:
		for z in [-1.35, 1.35]:
			var keep := m.at
			m.at = keep * Transform3D(Basis(Vector3.FORWARD, PI / 2.0), Vector3(x + 0.11, 0.33, z))
			m.look(0.9).cylinder(Vector3.ZERO, 0.33, 0.22, Color("17191c"), 16)
			m.look(0.3, 0.8).cylinder(Vector3(0, -0.01, 0), 0.19, 0.24, Color("a5abb1"), 12)
			m.at = keep
		m.look(0.2, 0.0, 0.6).box(Vector3(x * 0.82, 0.6, 2.14), Vector3(0.34, 0.13, 0.05), Color("fff6dd"), 0.02)
		m.look(0.2, 0.0, 0.5).box(Vector3(x * 0.82, 0.62, -2.14), Vector3(0.34, 0.11, 0.05), Color("d0342a"), 0.02)

func _cars(r: RandomNumberGenerator, px: float, road_z: float, n: int, b: Rect2i) -> void:
	var m := Mold.new()
	for k in n:
		if r.randf() < 0.78:
			m.at = Transform3D(Basis(Vector3.UP, PI if r.randf() < 0.5 else 0.0), Vector3(px + k * 2.9 + 1.45, 0.03, road_z - 5.5))
			_car(m, [Color("c9ccd0"), Color("35506e"), Color("9c2f2a"), Color("2c3138"), Color("e0e2e4"), Color("4c6b57")][r.randi() % 6])
	for k in 4:
		m.at = Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(b.position.x - 40.0 + k * (b.size.x + 90.0) / 3.0 + r.randf() * 8.0, 0.03, road_z + 6.3))
		_car(m, [Color("d7a33b"), Color("7d868f"), Color("3a5f86"), Color("e0e2e4")][k])
	var node := MeshInstance3D.new()
	node.mesh = m.mesh(Mats.all())
	_stuff.add_child(node)

func _lamps(c: Dictionary) -> void:
	for l in lights:
		l.queue_free()
	lights = []
	var big: Array = c.rooms.duplicate()
	big.sort_custom(func(a, b): return a.cells.size() > b.cells.size())
	for r in big.slice(0, 48):
		var box := Campus.box_of(r)
		var l := OmniLight3D.new()
		l.position = Vector3(box.get_center().x, 2.5 + int(r.floor) * Building.STOREY, box.get_center().y)
		l.set_meta("floor", int(r.floor))
		l.omni_range = clampf(maxf(box.size.x, box.size.y) * 0.85, 5.0, 12.0)
		l.light_color = Color("ffe2b8") if r.kind != "server" else Color("9cc8ff")
		l.light_energy = 0.0
		l.visible = false
		add_child(l)
		lights.append(l)
