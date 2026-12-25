class_name Surroundings
extends Node3D
## Everything around the building: the land and its borders, road, parked
## cars, trees, neighbours, sun and sky.

var spared: Array = [] # [[kind, x, wide]]: see Town.sites()
var sun: DirectionalLight3D
var env: Environment
var lights := [] # one lamp for each room, for the evening
var level := 0 # lamps above the floor in view stay off
var night := 0.0 # how dark it is: 0 to 1
var eye := 60.0 # how far away the camera is
var _made := ""
var _stuff: Node3D # what changes with the season
var _fixed: Node3D # road, town, fence and parked cars: they stay
var _base := "" # what _fixed was made for
var _plan := {} # where the parking begins, and the doors with a path
var _todo := [] # parts of the land that are made one in a picture, so that nothing stops
var _sky: ShaderMaterial
var _drift := 0.0
const CLOSED := ["sea", "mine", "space", "moon"] # no road, no trees, no weather

var terrain := "" # "", snow, sand, sea or mine
var season := "summer"
var weather := "clear"
var white := false # snow lies on the ground
var drops := Sky3.new()
var _dim := 0.0 # how much clouds take of the light, moving softly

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
	add_child(drops)
	env = Environment.new()
	_sky = Mats.heaven()
	env.sky = Sky.new()
	env.sky.sky_material = _sky
	env.sky.radiance_size = Sky.RADIANCE_SIZE_128
	env.sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.background_mode = Environment.BG_SKY
	env.background_color = Color("a9bfae")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_agx_contrast = 1.34
	env.tonemap_agx_white = 9.0
	env.tonemap_exposure = 1.12
	env.ssao_enabled = true
	env.ssao_radius = 1.3
	env.ssao_intensity = 2.4
	env.ssao_power = 1.6
	env.ssao_detail = 0.6
	env.ssao_light_affect = 0.12
	env.ssil_radius = 4.0 # light that comes back from walls and floors
	env.ssil_intensity = 0.8
	env.ssr_max_steps = 48 # reflections in polished floors
	env.ssr_fade_in = 0.12
	env.ssr_fade_out = 1.6
	env.ssr_depth_tolerance = 0.4
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.03
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.glow_hdr_threshold = 1.1
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.03
	env.adjustment_saturation = 1.14
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 130.0
	env.fog_depth_end = 420.0
	env.fog_density = 0.55
	env.fog_sky_affect = 0.0
	env.fog_sun_scatter = 0.12
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	hour(13.0)

## The light of the day. 24-hour clock.
func hour(h: float) -> void:
	if _todo:
		(_todo.pop_front() as Callable).call()
	var day: float = clampf(sin((h - 6.0) / 13.5 * PI), 0.0, 1.0) if h > 6.0 and h < 19.5 else 0.0
	var low := pow(1.0 - day, 2.5)
	var t := (h - 13.0) / 7.0
	sun.rotation = Vector3(-deg_to_rad(lerpf(24.0, 58.0, day)), deg_to_rad(-38.0 - t * 62.0), 0)
	sun.light_energy = lerpf(0.34, 2.1, smoothstep(0.0, 0.5, day)) # at night it is the moon
	sun.light_color = Color("fff1dc").lerp(Color("ff9350"), low * 0.9) if day > 0.0 else Color("8fa9dc")
	night = 1.0 - smoothstep(0.0, 0.42, day)
	env.ambient_light_color = Color("d2dbe9").lerp(Color("64749c"), night)
	env.ambient_light_energy = lerpf(0.62, 0.58, night)
	var gold := low * (1.0 - night) * float(day > 0.0) # the hour before the sun goes down
	env.background_color = Color("a9bfae").lerp(Color("1b2638"), night)
	env.fog_light_color = Color("bccfd2").lerp(Color("1b2638"), night)
	# the sky of the day, and places without one
	var grey: float = {"cloud": 0.35, "rain": 0.6, "storm": 0.85, "snow": 0.55, "sand": 0.55}.get(weather, 0.0)
	_dim = move_toward(_dim, grey, 0.012)
	sun.light_energy *= 1.0 - 0.72 * _dim
	env.background_color = env.background_color.lerp(Color("c9a877") if weather == "sand" else Color("8b98a5"), _dim * 0.75 * (1.0 - night * 0.7))
	env.fog_light_color = env.fog_light_color.lerp(Color("cfa86c") if weather == "sand" else Color("9aa7b2"), _dim * 0.8)
	env.fog_density = 0.55 + 0.35 * _dim
	env.fog_depth_begin = lerpf(130.0, 28.0 if weather == "sand" else 95.0, _dim)
	env.fog_depth_end = lerpf(420.0, 170.0 if weather == "sand" else 380.0, _dim)
	env.fog_depth_begin += maxf(0.0, eye - 60.0) # what one looks at from high above stays clear
	env.fog_depth_end += maxf(0.0, eye - 60.0) * 2.0
	env.background_mode = Environment.BG_COLOR if terrain in CLOSED else Environment.BG_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED if terrain in CLOSED else Environment.REFLECTION_SOURCE_SKY
	if not terrain in CLOSED:
		var dusk := smoothstep(0.35, 0.9, night) if h > 12.0 or h < 6.0 else night
		var top := Color("3d7cc0").lerp(Color("4d6796"), gold).lerp(Color("0a1430"), dusk)
		var rim := Color("cfe0ea").lerp(Color("ffc089"), maxf(gold, night * (1.0 - dusk))).lerp(Color("1e2c4a"), dusk)
		var dull := Color("c9a877") if weather == "sand" else Color("97a3af").lerp(Color("141a26"), dusk)
		_set_sky("top", top.lerp(dull.darkened(0.1), _dim * 0.85))
		_set_sky("rim", rim.lerp(dull.lightened(0.12), _dim * 0.85))
		_set_sky("cloud", Color("ffffff").lerp(Color("ffd2a6"), gold).lerp(Color("2a3650"), dusk).lerp(dull.lightened(0.25), _dim * 0.7))
		_set_sky("shade", Color("a9b8c9").lerp(Color("b98a86"), gold).lerp(Color("131b2e"), dusk).lerp(dull.darkened(0.25), _dim * 0.7))
		_set_sky("land", env.fog_light_color)
		_set_sky("cover", lerpf(0.42, 1.0, _dim))
		_set_sky("dark", dusk * (1.0 - _dim))
		env.fog_light_color = env.fog_light_color.lerp(rim, 0.55 * (1.0 - _dim))
	if terrain in ["sea", "mine"]:
		night = 0.75
		sun.light_energy = 0.6 if terrain == "sea" else 0.3
		sun.light_color = Color("7fd3e8") if terrain == "sea" else Color("ffd9a8")
		sun.rotation = Vector3(-deg_to_rad(76.0), deg_to_rad(-25.0), 0)
		env.background_color = Color("0b3a4a") if terrain == "sea" else Color("0e0c0b")
		env.fog_light_color = env.background_color.lightened(0.08)
		env.fog_density = 1.0
		env.fog_depth_begin = 45.0
		env.fog_depth_end = 150.0 if terrain == "sea" else 120.0
		env.ambient_light_color = Color("6fb9cf") if terrain == "sea" else Color("c9b49a")
		env.ambient_light_energy = 0.68 if terrain == "sea" else 0.66
	env.fog_enabled = not terrain in ["space", "moon"]
	if terrain in ["space", "moon"]: # no air: hard light, and a black sky
		night = 0.55
		sun.light_energy = 1.7
		sun.light_color = Color("fffaf2")
		sun.rotation = Vector3(-deg_to_rad(42.0), deg_to_rad(-52.0), 0)
		env.background_color = Color("020308")
		env.ambient_light_color = Color("8fa6d8") if terrain == "space" else Color("aab2c4")
		env.ambient_light_energy = 0.42
	if drops.flash > 0.0:
		env.ambient_light_energy += drops.flash * 2.2
	Mats.facade().set_shader_parameter("night", night)
	for l in lights:
		l.light_energy = night * 1.5
		l.visible = night > 0.02 and int(l.get_meta("floor")) <= level

var _told := {} # what the sky already knows: every change makes its reflections anew

func _set_sky(k: String, v: Variant) -> void:
	if _told.has(k) and (absf(_told[k] - v) < 0.004 if v is float else Vector3(_told[k].r - v.r, _told[k].g - v.g, _told[k].b - v.b).length() < 0.004):
		return
	_told[k] = v
	_sky.set_shader_parameter(k, v)

## Clouds move on.
func blow(wind: float, delta: float) -> void:
	_drift += wind * delta * 0.004
	_set_sky("drift", _drift)

## Season and weather of the day, for the building in view.
func show_sky(kind: String, now: String, frost: bool, few := false) -> void:
	weather = kind
	drops.show_kind("deep" if terrain == "sea" else kind, few)
	season = now
	white = frost

## What the ground looks like: see Mats.LAND.
func _land() -> String:
	return terrain if terrain != "" else ("white" if white else {"spring": "spring", "autumn": "autumn"}.get(season, ""))

## Tufts of grass, flowers and small bushes on the company's land.
func _meadow(k: int, b: Rect2i, road_z: float, taken: Dictionary, parking: float, gates: Array) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 63 + k
	var soil: Array = Mats.LAND[_land()]
	var c := Color(soil[0][0], soil[0][1], soil[0][2]).lerp(Color(soil[1][0], soil[1][1], soil[1][2]), 0.55)
	var kinds := [[1900, 52.0], [90, 60.0], [70, 160.0]] # how many of 1500 square metres, and from how far they are seen
	var big := clampf(b.get_area() / 1500.0, 1.0, 3.0)
	var m := Mold.new()
	if k < 2:
		for q in 14:
			var a := r.randf() * TAU
			var way := Vector3(cos(a) * 0.6, 1.0, sin(a) * 0.6)
			m.leaf(Vector3(cos(a) * 0.09, 0.0, sin(a) * 0.09) * r.randf(), way, r.randf_range(0.14, 0.32), 0.030, 0.8, Color(c.darkened(0.30), 0.86), Color(c.lightened(0.16), 0.86), 2)
		if k == 1:
			for q in 5:
				var at := Vector3(r.randf_range(-0.16, 0.16), r.randf_range(0.13, 0.22), r.randf_range(-0.16, 0.16))
				m.look(0.8).rod(Vector3(at.x, 0, at.z), at, 0.004, c.darkened(0.2), 4)
				m.ball(at, Vector3(0.024, 0.014, 0.024), Color("e9e3d2") if _land() != "spring" else Color("e5a5c4"), 6)
				m.ball(at + Vector3(0, 0.01, 0), Vector3(0.010, 0.008, 0.010), Color("e2b13c"), 5)
	else:
		for q in 3:
			m.crown(Vector3(q * 0.34 - 0.34, 0.24, (q % 2) * 0.22), Vector3(0.36, 0.32, 0.34), c.darkened(0.12 + q * 0.05), 22, 0.42, 5 + q, 0.12)
	var spots := []
	for q in int(kinds[k][0] * big):
		var x := r.randf_range(b.position.x - 9.0, b.end.x + 9.0)
		var z := r.randf_range(b.position.y - 9.0, road_z - 2.9)
		var free := true
		for o in [Vector2(0, 0), Vector2(0.5, 0), Vector2(-0.5, 0), Vector2(0, 0.5), Vector2(0, -0.5)]: # nothing grows through a wall
			free = free and not taken.has(Vector3i(floori(x + o.x), 0, floori(z + o.y)))
		if not free or x > parking - 0.9 and z > road_z - 8.7 or gates.any(func(g): return x > g - 0.5 and x < g + 1.5):
			continue
		if k == 2: # bushes stand near a fence or a tree, not in front of the house
			if x > b.position.x + 2.0 and x < b.end.x - 2.0 and z > b.position.y + 2.0:
				continue
		spots.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(0.7, 1.35)), Vector3(x, -0.02, z)))
	if spots.is_empty():
		return
	# in fields, so that only what is near is drawn
	var fields := {}
	for t in spots:
		fields.get_or_add(Vector2i(floori(t.origin.x / 16.0), floori(t.origin.z / 16.0)) if k < 2 else Vector2i.ZERO, []).append(t)
	if k < 2: # lit like the lawn they stand in
		(m.parts.leaf.n as PackedVector3Array).fill(Vector3.UP)
	var mesh := m.mesh(Mats.all())
	for f in fields:
		var n := MultiMeshInstance3D.new()
		n.multimesh = MultiMesh.new()
		n.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		n.multimesh.mesh = mesh
		n.multimesh.instance_count = fields[f].size()
		for i in fields[f].size():
			n.multimesh.set_instance_transform(i, fields[f][i])
		n.visibility_range_end = kinds[k][1]
		n.visibility_range_end_margin = 10.0
		n.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		if k < 2:
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_stuff.add_child(n)

func show_land(c: Dictionary) -> void:
	terrain = c.get("terrain", "")
	var site := int(c.get("site", 0))
	var out := {} # cells with panels, turbines and other things outside
	for i in c.items:
		if int(i.floor) == 0 and Build.ITEMS[i.kind].get("out", false):
			for cell in Campus.cells_of(i.kind, i.x, i.z, 0, i.rot):
				out[cell] = true
	var base := str(spared) + str(site) + str(c.land) + str(c.offers.map(func(o): return o.rect)) + str(c.rooms.size()) + str(c.holes.size()) + str(Campus.floors(c)) + str(hash(out.keys())) + terrain
	var key := base + (season + str(white) if terrain == "" else "")
	if key == _made:
		return
	_made = key
	_todo = []
	if _stuff:
		_stuff.queue_free()
	if terrain in CLOSED and _fixed != null:
		_fixed.queue_free()
		_fixed = null
	_stuff = Node3D.new()
	add_child(_stuff)
	var b := Campus.bounds(c)
	var road_z: float = b.end.y + 4.0
	var map := Campus.map(c)
	var r := RandomNumberGenerator.new()
	r.seed = 78 + site * 31
	# grass: everything, and the company's own land a little brighter
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(3000, 3000)
	ground.mesh = plane
	ground.material_override = Mats.grass(_land())
	ground.position = Vector3(b.get_center().x, -0.03, b.get_center().y)
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stuff.add_child(ground)
	if terrain in ["space", "moon"]:
		ground.visible = terrain == "moon"
		_outside(b, map)
		_lamps(c)
		return
	if terrain in ["sea", "mine"]:
		_buried(b, map)
		_lamps(c)
		return
	if _base != base or _fixed == null:
		_base = base
		if _fixed != null:
			_fixed.queue_free()
		_fixed = Node3D.new()
		add_child(_fixed)
		_build_fixed(c, b, road_z, map, out, site)
		_lamps(c)
	var taken: Dictionary = map.room.merged(out)
	_trees(r, b, road_z, taken, _plan.px, _plan.gates)
	_todo.append(func():
		var soil: Array = Mats.LAND[_land()]
		var far := Mold.new()
		_hills(far, Vector2(b.get_center()), Color(soil[0][0], soil[0][1], soil[0][2]).lerp(Color(soil[1][0], soil[1][1], soil[1][2]), 0.4))
		var hills := MeshInstance3D.new()
		hills.mesh = far.mesh(Mats.all())
		hills.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_stuff.add_child(hills))
	if not _land() in ["white", "snow", "sand"]:
		for k in 3:
			_todo.append(_meadow.bind(k, b, road_z, taken, _plan.px, _plan.gates))

## The parts of the land that look the same all year.
func _build_fixed(c: Dictionary, b: Rect2i, road_z: float, map: Dictionary, out: Dictionary, site: int) -> void:
	var m := Mold.new()
	m.look(0.95)
	# pavement, road and its lines
	var x0 := b.position.x - 260.0
	var long := b.size.x + 520.0
	var mid := x0 + long / 2.0
	m.on("floor")
	m.glow = 6.0
	_flat(m, Rect2(x0, road_z - 2.6, long, 2.2), 0.05, Color("b9b6ae"))
	_flat(m, Rect2(x0, road_z + 8.4, long, 2.2), 0.05, Color("b9b6ae"))
	m.glow = 5.0
	_flat(m, Rect2(x0, road_z - 0.4, long, 8.8), 0.0, Color("54575b"))
	m.glow = 0.0
	m.on("solid")
	for z in [road_z - 0.38, road_z + 8.38]:
		m.look(0.85).box(Vector3(mid, 0.04, z), Vector3(long, 0.11, 0.17), Color("a5a6a4"), 0.02)
	var paint := Color("dcdad0")
	for k in int(long / 6.0):
		_flat(m, Rect2(x0 + k * 6.0, road_z + 3.93, 3.0, 0.14), 0.012, paint)
	for z in [road_z + 0.05, road_z + 7.8]:
		_flat(m, Rect2(x0, z, long, 0.12), 0.012, paint.darkened(0.08))
	for k in int(b.size.x / 24.0) + 2: # lids and gratings
		var x := b.position.x - 8.0 + k * 24.0
		m.look(0.6, 0.5).cylinder(Vector3(x, 0.0, road_z + 5.6), 0.34, 0.012, Color("3a3d41"), 18)
		m.box(Vector3(x + 7.0, 0.006, road_z - 0.1), Vector3(0.9, 0.012, 0.34), Color("2c2f33"), 0.0)
	# paths from each outer door to the pavement
	m.on("floor")
	m.glow = 6.0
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
					if c.holes[e] != "gate" and gates.is_empty(): # stripes to cross the road
						m.on("solid").look(0.9)
						for q in 8:
							_flat(m, Rect2(s[i].x - 1.0, road_z + 0.35 + q * 1.0, 2.6, 0.5), 0.014, Color("e4e2d8"))
						m.on("floor")
					gates.append(s[i].x)
	# parking beside the entrance
	var cars := clampi(b.size.x / 12, 2, 10)
	var px: float = b.end.x - cars * 2.9 - 1.5
	m.glow = 5.0
	_flat(m, Rect2(px - 0.6, road_z - 8.4, cars * 2.9 + 1.2, 5.9), 0.02, Color("5d6165"))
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
	var r := RandomNumberGenerator.new()
	r.seed = 77 + site * 31
	if site == 0 and terrain == "":
		_neighbours(m, r, b, road_z)
	else: # in the country, beside a power line
		_pylons(m, b)
	var n := MeshInstance3D.new()
	n.mesh = m.mesh(Mats.all())
	_fixed.add_child(n)
	_cars(r, px, road_z, cars)
	_plan = {"px": px, "gates": gates}

## Under the sea or the ground: no road, no trees. Rocks around, and what lives or lies there.
func _buried(b: Rect2i, map: Dictionary) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 41
	var m := Mold.new()
	var box := Rect2()
	for cell in map.room:
		box = Rect2(cell.x, cell.z, 1, 1) if box.size == Vector2.ZERO else box.merge(Rect2(cell.x, cell.z, 1, 1))
	var far := box.grow(7.0)
	if terrain == "mine": # a hall cut out of salt
		for k in 150:
			var a := TAU * k / 150.0
			var at := box.get_center() + Vector2(cos(a) * (box.size.x / 2.0 + 13.0 + r.randf() * 5.0), sin(a) * (box.size.y / 2.0 + 12.0 + r.randf() * 5.0))
			var h := r.randf_range(4.0, 11.0) if sin(a) < 0.35 else r.randf_range(0.6, 1.8)
			var c := Color("8d7f74").lerp(Color("c9b9a8"), r.randf())
			m.look(0.9).box(Vector3(at.x, h / 2.0 - 0.4, at.y), Vector3(r.randf_range(3.0, 6.0), h, r.randf_range(3.0, 6.0)), c.darkened(r.randf() * 0.3), 0.5)
		for k in 26: # crystals that catch the light
			var a := r.randf() * TAU
			var at := box.get_center() + Vector2(cos(a) * (box.size.x / 2.0 + 9.5), sin(a) * (box.size.y / 2.0 + 8.5))
			for q in 3:
				m.look(0.2, 0.1, 0.25).rod(Vector3(at.x, 0, at.y), Vector3(at.x + r.randf_range(-0.6, 0.6), r.randf_range(0.6, 1.7), at.y + r.randf_range(-0.6, 0.6)), 0.16, Color("f1dfe0"), 6, 0.02)
		m.look(0.5, 0.6) # rails for the little train
		for s in [-0.45, 0.45]:
			m.box(Vector3(far.get_center().x, 0.06, far.end.y + s), Vector3(far.size.x + 20.0, 0.09, 0.08), Color("8a8f94"), 0.0)
		for k in int(far.size.x / 1.1) + 18:
			m.look(0.9).box(Vector3(far.position.x - 10.0 + k * 1.1, 0.02, far.end.y), Vector3(0.22, 0.06, 1.5), Color("5c4a3a"), 0.0)
		for k in 6: # carts
			var x := far.position.x + 6.0 + k * 2.4
			m.look(0.6, 0.4).box(Vector3(x, 0.75, far.end.y), Vector3(1.9, 0.85, 1.15), Color("7c5a3c"), 0.06)
			m.look(0.85).ball(Vector3(x, 1.15, far.end.y), Vector3(0.8, 0.4, 0.48), Color("e6dcd2"), 10)
	else: # the ground of the sea
		for k in 70:
			var a := r.randf() * TAU
			var d := r.randf_range(8.0, 46.0)
			var at := box.get_center() + Vector2(cos(a) * (box.size.x / 2.0 + d), sin(a) * (box.size.y / 2.0 + d))
			m.look(0.95).ball(Vector3(at.x, 0.1, at.y), Vector3(r.randf_range(0.6, 2.8), r.randf_range(0.4, 1.7), r.randf_range(0.6, 2.4)), Color("3c5a5c").lerp(Color("5d7470"), r.randf()), 9)
		for k in 90: # corals and weed
			var a := r.randf() * TAU
			var d := r.randf_range(5.0, 34.0)
			var at := box.get_center() + Vector2(cos(a) * (box.size.x / 2.0 + d), sin(a) * (box.size.y / 2.0 + d))
			var c: Color = [Color("e06a5a"), Color("e8a35c"), Color("8f6bd0"), Color("4fae8a"), Color("3f8f6a")][r.randi() % 5]
			for q in 4:
				var to := Vector3(at.x + r.randf_range(-0.6, 0.6), r.randf_range(0.6, 2.2), at.y + r.randf_range(-0.6, 0.6))
				m.look(0.7, 0.0, 0.06).rod(Vector3(at.x, 0, at.y), to, 0.09, c, 6, 0.03)
		for k in 60: # fish in two shoals
			var mid := Vector3(far.position.x + (6.0 if k % 2 else far.size.x - 8.0), 5.5 + (k % 2) * 2.0, far.position.y - 2.0 if k % 2 else far.end.y + 5.0)
			var at := mid + Vector3(r.randfn() * 3.2, r.randfn() * 0.9, r.randfn() * 1.8)
			var c := Color("ffb45a") if k % 2 else Color("c9e2ea")
			m.look(0.35, 0.2, 0.1).ball(at, Vector3(0.28, 0.12, 0.06), c, 8)
			m.quad([at + Vector3(-0.25, 0, 0), at + Vector3(-0.45, 0.14, 0), at + Vector3(-0.4, 0, 0), at + Vector3(-0.45, -0.14, 0)], [Vector3(0, 0, 1)], c)
		m.look(0.35, 0.7) # the ribs that hold the water back
		var ribs := maxi(3, int(far.size.x / 7.0))
		for k in ribs + 1:
			var x := far.position.x + far.size.x * k / ribs
			var last := Vector3(x, 0, far.position.y)
			for q in range(1, 13):
				var t := PI * q / 12.0
				var to := Vector3(x, sin(t) * 9.5, far.get_center().y - cos(t) * far.size.y / 2.0)
				if to.z < far.get_center().y - far.size.y * 0.16: # open in front, so that one can look inside
					m.rod(last, to, 0.16, Color("a9b8bd"), 6)
				last = to
	var n := MeshInstance3D.new()
	n.mesh = m.mesh(Mats.all())
	_stuff.add_child(n)

## Above the air: stars all around, the Earth, and what a station or a base needs.
func _outside(b: Rect2i, map: Dictionary) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 57
	var box := Rect2()
	for cell in map.room:
		box = Rect2(cell.x, cell.z, 1, 1) if box.size == Vector2.ZERO else box.merge(Rect2(cell.x, cell.z, 1, 1))
	var mid := Vector3(box.get_center().x, 0, box.get_center().y)
	var stars := MultiMesh.new()
	stars.transform_format = MultiMesh.TRANSFORM_3D
	stars.use_colors = true
	var dot := BoxMesh.new()
	dot.size = Vector3.ONE
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.vertex_color_use_as_albedo = true
	dot.material = glow
	stars.mesh = dot
	stars.instance_count = 1500
	for i in stars.instance_count:
		var way := Vector3(r.randfn(), r.randfn(), r.randfn()).normalized()
		if terrain == "moon":
			way.y = absf(way.y)
		stars.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * r.randf_range(0.5, 1.9)), mid + way * 620.0))
		stars.set_instance_color(i, Color("ffffff").lerp([Color("a9c4ff"), Color("ffd9a8")][i % 2], r.randf() * 0.6).darkened(r.randf() * 0.6))
	var many := MultiMeshInstance3D.new()
	many.multimesh = stars
	many.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stuff.add_child(many)
	var earth := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radial_segments = 96
	ball.rings = 48
	ball.radius = 260.0 if terrain == "space" else 34.0
	ball.height = ball.radius * 2.0
	earth.mesh = ball
	earth.material_override = Mats.earth()
	earth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	earth.position = mid + (Vector3(-70, -390, 40) if terrain == "space" else Vector3(-190, 130, -330))
	earth.rotation = Vector3(0.5, 0.4, 0.3)
	_stuff.add_child(earth)
	var m := Mold.new()
	var far := box.grow(4.0)
	if terrain == "space":
		var c := Vector3(far.get_center().x, 0, far.get_center().y)
		m.look(0.55, 0.35).box(c + Vector3(0, -0.32, 0), Vector3(far.size.x, 0.5, far.size.y), Color("8f99a6"), 0.1)
		m.look(0.6, 0.3)
		for k in int(far.size.x / 4.0): # plates of the deck
			m.box(Vector3(far.position.x + 2.0 + k * 4.0, -0.06, c.z), Vector3(0.07, 0.03, far.size.y), Color("5f6975"), 0.0)
		for k in int(far.size.y / 4.0):
			m.box(Vector3(c.x, -0.06, far.position.y + 2.0 + k * 4.0), Vector3(far.size.x, 0.03, 0.07), Color("5f6975"), 0.0)
		for z in [far.position.y + 0.15, far.end.y - 0.15]:
			m.look(0.4, 0.0, 0.9).box(Vector3(c.x, 0.0, z), Vector3(far.size.x, 0.05, 0.12), Color("f0a24a"), 0.0)
		m.look(0.5, 0.5)
		for k in int(far.size.x / 6.0) + 1: # the frame that carries it
			var x := far.position.x + k * 6.0
			m.rod(Vector3(x, -0.6, far.position.y + 1.0), Vector3(x + 3.0, -4.0, c.z), 0.12, Color("a7b0ba"), 6)
			m.rod(Vector3(x, -0.6, far.end.y - 1.0), Vector3(x + 3.0, -4.0, c.z), 0.12, Color("a7b0ba"), 6)
		m.rod(Vector3(far.position.x - 8.0, -4.0, c.z), Vector3(far.end.x + 8.0, -4.0, c.z), 0.35, Color("a7b0ba"), 10)
		for side in [-1.0, 1.0]: # wings that drink the sun
			var from := far.position.x if side < 0.0 else far.end.x
			m.look(0.5, 0.5).rod(Vector3(from, -0.4, c.z), Vector3(from + side * 62.0, -0.4, c.z), 0.3, Color("c3cad1"), 10)
			for k in 5:
				var x: float = from + side * (8.0 + k * 11.5)
				for q in [-1.0, 1.0]:
					m.look(0.25, 0.4).box(Vector3(x, -0.3, c.z + q * 14.0), Vector3(9.6, 0.12, 25.0), Color("b9924a"), 0.02)
					m.look(0.12, 0.35, 0.05).box(Vector3(x, -0.22, c.z + q * 14.0), Vector3(9.2, 0.05, 24.6), Color("1b2f63"), 0.0)
					m.look(0.3, 0.4)
					for g in 9:
						m.box(Vector3(x, -0.18, c.z + q * (2.8 + g * 2.8)), Vector3(9.2, 0.02, 0.06), Color("8fa3cf"), 0.0)
					for g in 3:
						m.box(Vector3(x - 2.3 + g * 2.3, -0.18, c.z + q * 14.0), Vector3(0.06, 0.02, 24.6), Color("8fa3cf"), 0.0)
		for k in 4: # white sheets that give the heat away
			m.look(0.7).box(Vector3(far.position.x + 8.0 + k * 9.0, 3.2, far.position.y - 4.5), Vector3(7.6, 0.12, 8.0), Color("e9edf0"), 0.02)
			m.look(0.5, 0.5).rod(Vector3(far.position.x + 8.0 + k * 9.0, -0.3, far.position.y + 0.5), Vector3(far.position.x + 8.0 + k * 9.0, 3.1, far.position.y - 3.0), 0.12, Color("a7b0ba"), 8)
		_ship(m, Vector3(far.end.x - 9.0, 0.0, far.end.y + 5.0), true)
	else:
		for k in 46: # craters
			var a := r.randf() * TAU
			var d := r.randf_range(14.0, 150.0)
			var at := Vector3(mid.x + cos(a) * (box.size.x / 2.0 + d), -0.02, mid.z + sin(a) * (box.size.y / 2.0 + d))
			var wide := r.randf_range(1.2, 7.5) * (1.0 + d / 120.0)
			m.look(0.98).turn(at, [Vector2(wide * 1.5, 0.0), Vector2(wide * 1.12, wide * 0.13), Vector2(wide, wide * 0.15), Vector2(wide * 0.86, wide * 0.05), Vector2(wide * 0.5, 0.03), Vector2(0.01, 0.03)], Color("8b8a8a").lerp(Color("6f6e70"), r.randf()), 26)
		for k in 60:
			var a := r.randf() * TAU
			var d := r.randf_range(5.0, 90.0)
			m.look(0.98).ball(Vector3(mid.x + cos(a) * (box.size.x / 2.0 + d), 0.0, mid.z + sin(a) * (box.size.y / 2.0 + d)), Vector3(r.randf_range(0.2, 1.4), r.randf_range(0.15, 0.9), r.randf_range(0.2, 1.3)), Color("7d7c7e").darkened(r.randf() * 0.25), 7)
		for k in 16: # hills at the edge of the plain
			var a := TAU * k / 16.0 + r.randf() * 0.3
			m.look(0.98).ball(Vector3(mid.x + cos(a) * 250.0, -9.0, mid.z + sin(a) * 250.0), Vector3(r.randf_range(38.0, 70.0), r.randf_range(18.0, 40.0), r.randf_range(30.0, 60.0)), Color("77767a"), 16)
		for k in 12: # panels in two rows
			var x := far.position.x + 3.0 + (k % 6) * 8.4
			var z := far.position.y - 6.0 - (k / 6) * 8.0
			m.look(0.4, 0.5).rod(Vector3(x, 0, z), Vector3(x, 2.2, z), 0.12, Color("b4bbc2"), 8)
			var keep := m.at
			m.at = keep * Transform3D(Basis(Vector3.RIGHT, 0.75), Vector3(x, 2.5, z))
			m.look(0.12, 0.35, 0.04).box(Vector3.ZERO, Vector3(7.4, 0.1, 5.2), Color("1b2f63"), 0.01)
			m.at = keep
		for k in 3: # greenhouses
			var at := Vector3(far.end.x + 9.0, 0, far.position.y + 7.0 + k * 13.0)
			m.on("solid").look(0.9).cylinder(at, 5.2, 0.35, Color("cfd4d8"), 32)
			for q in 26:
				var a := r.randf() * TAU
				var d := r.randf_range(0.4, 4.2)
				m.crown(at + Vector3(cos(a) * d, 0.7, sin(a) * d), Vector3(0.5, r.randf_range(0.4, 0.9), 0.5), [Color("5f9a4a"), Color("7fb158"), Color("c9583e")][q % 3 if q % 9 == 0 else q % 2], 14, 0.5, q * 7 + k, 0.0)
			var dome := []
			for q in 11:
				dome.append(Vector2(cos(PI / 2.0 * q / 10.0) * 5.0, sin(PI / 2.0 * q / 10.0) * 4.0))
			m.on("glass").look(0.05, 0.1).turn(at + Vector3(0, 0.35, 0), dome, Color("bfe3ef", 0.24), 32)
			m.on("solid")
		var car := Vector3(far.position.x + 14.0, 0, far.end.y + 7.0) # a rover
		m.look(0.5, 0.2).box(car + Vector3(0, 1.0, 0), Vector3(3.6, 0.5, 2.0), Color("e9ebee"), 0.12)
		m.look(0.15, 0.3).box(car + Vector3(0.7, 1.7, 0), Vector3(1.7, 1.0, 1.7), Color("24323f"), 0.3)
		for x in [-1.3, 0.0, 1.3]:
			for z in [-1.15, 1.15]:
				m.at = Transform3D(Basis(Vector3.RIGHT, PI / 2.0), car + Vector3(x, 0.5, z))
				m.look(0.8, 0.3).cylinder(Vector3(0, -0.18, 0), 0.5, 0.36, Color("4b5057"), 18)
		m.at = Transform3D.IDENTITY
		m.look(0.9).box(car + Vector3(-24.0, -0.01, 1.2), Vector3(46.0, 0.03, 0.4), Color("5f5e61"), 0.0) # its tracks
		m.box(car + Vector3(-24.0, -0.01, -1.2), Vector3(46.0, 0.03, 0.4), Color("5f5e61"), 0.0)
		_ship(m, Vector3(far.end.x + 3.0, 0.0, far.end.y + 13.0), false)
	var n := MeshInstance3D.new()
	n.mesh = m.mesh(Mats.all())
	_stuff.add_child(n)

## A ship that waits: beside the deck, or on its legs.
static func _ship(m: Mold, at: Vector3, floats: bool) -> void:
	var keep := m.at
	m.at = keep * (Transform3D(Basis(Vector3(0, 0, 1), -PI / 2.0), at + Vector3(-7.0, 1.2, 0)) if floats else Transform3D(Basis.IDENTITY, at + Vector3(0, 1.6, 0)))
	m.look(0.35, 0.25).cylinder(Vector3.ZERO, 1.5, 8.0, Color("eef0f2"), 28)
	var nose := []
	for k in 9:
		nose.append(Vector2(cos(PI / 2.0 * k / 8.0) * 1.5, sin(PI / 2.0 * k / 8.0) * 3.2))
	m.turn(Vector3(0, 8.0, 0), nose, Color("e67a2e"), 28)
	m.look(0.3, 0.3).cylinder(Vector3(0, 5.6, 0), 1.53, 0.5, Color("24303c"), 28)
	m.look(0.5, 0.6).cylinder(Vector3(0, -0.9, 0), 0.75, 0.9, Color("5c646d"), 22, 0.45)
	for k in 4:
		var a := TAU * k / 4.0 + 0.4
		var way := Vector3(cos(a), 0, sin(a))
		if floats:
			m.look(0.4, 0.3).rod(way * 1.4 + Vector3(0, 0.4, 0), way * 2.6 + Vector3(0, -0.8, 0), 0.16, Color("c9ced4"), 6, 0.05)
		else:
			m.look(0.4, 0.5).rod(way * 1.4 + Vector3(0, 1.0, 0), way * 3.0 + Vector3(0, -1.55, 0), 0.14, Color("aab2ba"), 8)
			m.cylinder(way * 3.0 + Vector3(0, -1.6, 0), 0.45, 0.12, Color("aab2ba"), 14)
	m.at = keep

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

## The four sides of a house, with windows drawn by Mats.facade(), and a flat roof with a rim.
static func _house(m: Mold, at: Vector3, size: Vector3, c: Color, kind: int, seed_: float, roof := true) -> void:
	m.on("facade")
	m.glow = kind
	var was := m.bone
	m.bone = seed_
	var h := size / 2.0
	for d in [[Vector3(0, 0, 1), size.x, h.z], [Vector3(1, 0, 0), size.z, h.x], [Vector3(0, 0, -1), size.x, h.z], [Vector3(-1, 0, 0), size.z, h.x]]:
		var n: Vector3 = d[0]
		var side: Vector3 = Vector3(n.z, 0, -n.x) * d[1] / 2.0
		var o: Vector3 = at + n * d[2]
		var fit: float = maxf(1.0, roundf(d[1] / [2.2, 2.4, 1.5, 2.2][kind])) * [2.2, 2.4, 1.5, 2.2][kind] # no half windows
		m.quad([o - side, o + side, o + side + Vector3(0, size.y, 0), o - side + Vector3(0, size.y, 0)], [n], c, [Vector2(0, 0), Vector2(fit, 0), Vector2(fit, size.y), Vector2(0, size.y)])
	m.bone = was
	m.glow = 0.0
	m.on("solid")
	if not roof:
		return
	var y := at.y + size.y
	m.look(0.9).box(Vector3(at.x, y + 0.02, at.z), Vector3(size.x, 0.1, size.z), Color("787b7d"), 0.0)
	for s in [-1.0, 1.0]:
		m.box(Vector3(at.x, y + 0.28, at.z + s * h.z), Vector3(size.x + 0.36, 0.7, 0.3), c.darkened(0.22), 0.03)
		m.box(Vector3(at.x + s * h.x, y + 0.28, at.z), Vector3(0.3, 0.7, size.z + 0.36), c.darkened(0.22), 0.03)

## The town around: houses of many kinds beside the road, and towers further away.
func _neighbours(m: Mold, r: RandomNumberGenerator, b: Rect2i, road_z: float) -> void:
	var walls := [Color("b9b4aa"), Color("a86a52"), Color("9aa4ae"), Color("d2c7b2"), Color("8e6f5c"), Color("c9ccce"), Color("7f8a93")]
	for side in 2:
		var x: float = b.position.x - 170.0
		while x < b.end.x + 170.0:
			var w := r.randf_range(14.0, 30.0)
			var d := r.randf_range(12.0, 22.0)
			var h := 3.3 * (r.randi_range(2, 6) if side == 0 else r.randi_range(1, 3)) + 0.4 # in front they are low: nobody wants to look at a roof
			var z: float = b.position.y - b.size.y / 2.0 - 26.0 - r.randf() * 14.0 if side == 0 else road_z + 29.0 + r.randf() * 12.0
			var c: Color = walls[r.randi() % walls.size()]
			var kind := r.randi() % 4
			var seed_ := r.randf() * 90.0
			_house(m, Vector3(x + w / 2.0, 0, z), Vector3(w, h, d), c, kind, seed_)
			if h > 12.0 and side == 0 and r.randf() < 0.6: # a smaller part on top
				_house(m, Vector3(x + w / 2.0, h, z), Vector3(w * 0.6, 3.3 * r.randi_range(1, 3), d * 0.62), c.lightened(0.08), 1 if kind == 0 else kind, seed_ + 3.0)
			else: # what stands on a roof
				for k in r.randi_range(1, 3):
					var at := Vector3(x + w * r.randf_range(0.18, 0.8), h, z + d * r.randf_range(-0.28, 0.28))
					match r.randi() % 3:
						0: # a water tank
							m.look(0.8).cylinder(at + Vector3(0, 1.0, 0), 0.9, 1.7, Color("8a6a4c"), 14)
							m.turn(at + Vector3(0, 2.7, 0), [Vector2(1.0, 0.0), Vector2(0.0, 0.6)], Color("5d4a3a"), 14)
							for q in 4:
								m.rod(at + Vector3([-0.6, 0.6][q % 2], 0, [-0.6, 0.6][q / 2]), at + Vector3([-0.6, 0.6][q % 2], 1.05, [-0.6, 0.6][q / 2]), 0.07, Color("4a4f55"), 5)
						1:
							m.look(0.6, 0.25).box(at + Vector3(0, 0.65, 0), Vector3(2.4, 1.2, 1.7), Color("a9afb4"), 0.05)
							m.look(0.8).cylinder(at + Vector3(0, 1.25, 0), 0.6, 0.06, Color("2c3238"), 16)
						2: # the way up
							m.look(0.85).box(at + Vector3(0, 1.3, 0), Vector3(2.6, 2.6, 2.2), c.darkened(0.12), 0.04)
							m.look(0.6).box(at + Vector3(0.4, 1.0, 1.11), Vector3(0.9, 2.0, 0.04), Color("4a5058"), 0.01)
			if kind != 3: # a roof over the entrance
				m.look(0.6).box(Vector3(x + w / 2.0, 3.0, z + (d / 2.0 + 0.7) * (1.0 if side == 0 else -1.0)), Vector3(w * 0.3, 0.16, 1.4), [Color("8f3f34"), Color("2f5d57"), Color("35445a")][r.randi() % 3], 0.02)
			x += w + r.randf_range(8.0, 22.0)
	for k in 34: # towers in the haze
		var a := lerpf(-0.35, PI + 0.35, k / 33.0) if k % 2 else -lerpf(0.25, PI - 0.25, k / 33.0)
		var far := r.randf_range(190.0, 330.0)
		var at := Vector3(b.get_center().x + cos(a) * (far + b.size.x * 0.5), 0, b.get_center().y - sin(a) * (far + b.size.y * 0.3))
		var h := r.randf_range(22.0, 74.0)
		var w := r.randf_range(15.0, 27.0)
		var c: Color = [Color("8fa0ae"), Color("a9a59c"), Color("7d8c99"), Color("b6aa98")][r.randi() % 4]
		var kind := [2, 1, 2, 0][r.randi() % 4] as int
		_house(m, at, Vector3(w, h, w * r.randf_range(0.7, 1.1)), c, kind, k * 3.7)
		if r.randf() < 0.6:
			_house(m, at + Vector3(0, h, 0), Vector3(w * 0.62, h * 0.24, w * 0.55), c.lightened(0.06), kind, k * 5.1)
		if r.randf() < 0.4:
			m.look(0.5, 0.4).rod(at + Vector3(0, h, 0), at + Vector3(0, h * 1.24 + 13.0, 0), 0.35, Color("8f979e"), 6, 0.08)

## Hills where the land ends.
static func _hills(m: Mold, mid: Vector2, c: Color) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 21
	for k in 26:
		var a := TAU * k / 26.0 + r.randf() * 0.15
		var far := r.randf_range(620.0, 860.0)
		var wide := r.randf_range(130.0, 230.0)
		var high := r.randf_range(26.0, 84.0)
		var at := Vector3(mid.x + cos(a) * far, -4.0, mid.y + sin(a) * far)
		m.look(0.98).loft([[at, wide, wide * 0.7], [at + Vector3(0, high * 0.35, 0), wide * 0.78, wide * 0.56], [at + Vector3(8, high * 0.7, 0), wide * 0.48, wide * 0.34], [at + Vector3(12, high * 0.93, 4), wide * 0.2, wide * 0.15], [at + Vector3(12, high, 4), 0.0, 0.0]], c.darkened(r.randf() * 0.14), 18)

static var _tree_sets := {}

## Four kinds of trees for each look of the year; in the desert, cacti and rocks.
static func _tree_mesh(k: int, how := "") -> ArrayMesh:
	var set_: Array = _tree_sets.get_or_add(how, [])
	while set_.size() < 4:
		var i := set_.size()
		var m := Mold.new()
		var r := RandomNumberGenerator.new()
		r.seed = 5 + i
		if how == "sand":
			if i < 2:
				m.look(0.8).rod(Vector3.ZERO, Vector3(0, 2.3 + i * 0.6, 0), 0.24, Color("5d8350"), 12, 0.2)
				m.ball(Vector3(0, 2.3 + i * 0.6, 0), Vector3(0.2, 0.2, 0.2), Color("5d8350"), 10)
				for s in [-1.0, 1.0]:
					m.rod(Vector3(0, 1.0 + 0.3 * s, 0), Vector3(0.62 * s, 1.1 + 0.3 * s, 0), 0.13, Color("668c58"), 8)
					m.rod(Vector3(0.62 * s, 1.05 + 0.3 * s, 0), Vector3(0.62 * s, 1.85 + 0.35 * s, 0), 0.14, Color("668c58"), 8, 0.11)
			else:
				for q in 4:
					m.look(0.95).ball(Vector3(r.randf_range(-0.9, 0.9), 0.2, r.randf_range(-0.8, 0.8)), Vector3(r.randf_range(0.4, 1.1), r.randf_range(0.3, 0.8), r.randf_range(0.4, 0.9)), Color("b08a5e").darkened(r.randf() * 0.25), 9)
			set_.append(m.mesh(Mats.all()))
			continue
		var bark := Color("6b5542") if i != 2 else Color("cfcac0")
		var high := [1.7, 2.1, 2.2, 1.2][i] as float
		m.look(0.9).turn(Vector3.ZERO, [Vector2(0.30, -0.05), Vector2(0.20, 0.12), Vector2(0.15, 0.5), Vector2(0.12, high)], bark, 10)
		if i == 2: # a birch
			for q in 9:
				m.box(Vector3(cos(q * 2.4) * 0.12, 0.35 + q * 0.2, sin(q * 2.4) * 0.12), Vector3(0.09, 0.03, 0.09), Color("3b3835"), 0.01)
		if i < 3:
			var bare: bool = how in ["snow", "winter"]
			var tips := []
			var limbs := 6 if bare else 4
			for q in limbs: # branches, and twigs on them
				var a := TAU * q / limbs + r.randf() * 0.5
				var from := Vector3(0, high * r.randf_range(0.72, 1.0), 0)
				var to := from + Vector3(cos(a) * r.randf_range(0.7, 1.1), r.randf_range(0.9, 1.6), sin(a) * r.randf_range(0.7, 1.1))
				m.look(0.9).rod(from, to, 0.075, bark, 6, 0.035)
				if bare:
					for z in 4:
						var o := from.lerp(to, 0.45 + z * 0.18)
						var e := o + Vector3(cos(a + r.randf_range(-1.3, 1.3)) * 0.6, r.randf_range(0.35, 0.8), sin(a + r.randf_range(-1.3, 1.3)) * 0.6)
						m.rod(o, e, 0.030, bark, 5, 0.012)
						for y in 2:
							var u := o.lerp(e, 0.5 + y * 0.4)
							m.rod(u, u + Vector3(r.randf_range(-0.35, 0.35), r.randf_range(0.15, 0.4), r.randf_range(-0.35, 0.35)), 0.013, bark, 4, 0.004)
						tips.append(o.lerp(e, 0.6))
			if bare:
				m.rod(Vector3(0, high, 0), Vector3(0.05, high + 1.7, 0.04), 0.09, bark, 6, 0.02)
				if how == "snow":
					for q in tips:
						m.look(0.8).ball(q + Vector3(0, 0.03, 0), Vector3(0.2, 0.05, 0.16), Color("f3f7fa"), 7)
			else:
				var c: Color = {"spring": [Color("6f9a4c"), Color("86a955"), Color("e2b4c2")], "autumn": [Color("bd8737"), Color("b05d38"), Color("c4a13f")]}.get(how, [Color("4f7a42"), Color("638746"), Color("7d9a55")])[i]
				var parts := [[0.0, 0.95, 0.0, 1.10, 0.95, 60], [0.75, 0.5, 0.25, 0.78, 0.66, 30], [-0.65, 0.6, -0.4, 0.82, 0.68, 32], [0.1, 0.45, 0.80, 0.72, 0.62, 28], [-0.15, 0.55, -0.85, 0.70, 0.60, 26], [0.05, 1.65, 0.05, 0.78, 0.66, 30]]
				if i == 1: # tall and narrow
					parts = [[0.0, 0.5, 0.0, 0.82, 0.85, 40], [0.12, 1.4, 0.05, 0.86, 0.95, 46], [-0.05, 2.35, 0.0, 0.66, 0.90, 36], [0.05, 3.05, 0.0, 0.36, 0.60, 18]]
				elif i == 2: # light and open
					parts = [[0.0, 0.5, 0.0, 0.74, 0.80, 34], [0.35, 1.2, 0.2, 0.62, 0.70, 30], [-0.3, 1.5, -0.2, 0.62, 0.74, 30], [0.0, 2.1, 0.0, 0.52, 0.66, 26]]
				for q in parts:
					m.crown(Vector3(q[0], high + q[1], q[2]), Vector3(q[3], q[4], q[3]), c.darkened(r.randf() * 0.08), q[5], 0.86 if i < 2 else 0.66, i * 50 + q[5])
		else: # a conifer: twigs in rings that hang a little
			var c := Color("3d6647") if how != "snow" else Color("5e7f70")
			m.look(0.9).rod(Vector3(0, high, 0), Vector3(0, 5.0, 0), 0.12, bark, 7, 0.02)
			for q in 9:
				var y := 0.75 + q * 0.50
				var wide := 1.55 * (1.0 - q / 9.6)
				m.on("leaf")
				m.glow = 0.0
				m.turn(Vector3(0, y - 0.05, 0), [Vector2(wide * 0.62, 0.0), Vector2(0.04, 0.95 - q * 0.03)], Color(c.darkened(0.45), 0.97), 9)
				m.glow = 2.0
				var many := maxi(5, 12 - q)
				for z in many:
					var a := TAU * z / many + q * 0.7 + r.randf() * 0.2
					var out := Vector3(cos(a), 0, sin(a))
					var side := Vector3(-out.z, 0, out.x) * wide * 0.44
					var from := Vector3(0, y + 0.36 + r.randf() * 0.08, 0) + out * 0.04
					var to := Vector3(0, y - 0.10 - r.randf() * 0.10, 0) + out * wide * r.randf_range(0.92, 1.12)
					var tone := Color((c.lightened(r.randf() * 0.10) if how != "snow" or z % 3 == 0 else Color("e8f0f4")).darkened(0.06 * (z % 2)), 0.97)
					m.quad([from - side, from + side, to + side, to - side], [(out * 0.6 + Vector3.UP).normalized()], tone, [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)])
				m.glow = 0.0
				m.on("solid")
		set_.append(m.mesh(Mats.all()))
	return set_[k]

func _trees(r: RandomNumberGenerator, b: Rect2i, road_z: float, taken: Dictionary, parking: float, gates: Array) -> void:
	var spots := [[], [], [], []]
	var add := func(x: float, z: float):
		for q in spared: # something of the foundation stands there
			if absf(x - q[1]) < q[2] / 2.0 + 3.0 and z > road_z - 28.0 and z < road_z:
				return
		spots[3 if terrain == "snow" else r.randi() % 4].append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(0.85, 1.35)), Vector3(x, 0, z)))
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
	if terrain == "": # a row along the other side of the road
		for k in int((b.size.x + 220.0) / 13.0):
			spots[k % 2].append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(0.8, 0.95)), Vector3(b.position.x - 110.0 + k * 13.0, 0, road_z + 12.2)))
	for k in 4:
		var n := MultiMeshInstance3D.new()
		n.multimesh = MultiMesh.new()
		n.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		n.multimesh.mesh = _tree_mesh(k, terrain if terrain != "" else ("snow" if white else {"spring": "spring", "autumn": "autumn", "winter": "winter"}.get(season, "")))
		n.multimesh.instance_count = spots[k].size()
		for i in spots[k].size():
			n.multimesh.set_instance_transform(i, spots[k][i])
		_stuff.add_child(n)

## A wheel that stands across x: tyre, rim and five spokes.
static func _wheel(m: Mold, at: Vector3, r: float, w: float) -> void:
	var keep := m.at
	var out := signf(at.x)
	m.at = keep * Transform3D(Basis(Vector3.FORWARD, PI / 2.0 * out), at)
	m.look(0.92).turn(Vector3(0, -w / 2.0, 0), [Vector2(r * 0.6, 0.0), Vector2(r * 0.92, 0.0), Vector2(r, w * 0.18), Vector2(r, w * 0.82), Vector2(r * 0.92, w), Vector2(r * 0.62, w), Vector2(r * 0.60, w * 0.8)], Color("191b1e"), 20)
	m.look(0.4, 0.6).cylinder(Vector3(0, -w / 2.0 + 0.02, 0), r * 0.62, w * 0.72, Color("33383e"), 18)
	m.look(0.28, 0.85)
	for k in 5:
		var a := TAU * k / 5.0
		m.rod(Vector3(0, w * 0.36, 0), Vector3(cos(a) * r * 0.58, w * 0.34, sin(a) * r * 0.58), r * 0.10, Color("c0c5ca"), 6, r * 0.07)
	m.turn(Vector3(0, w * 0.30, 0), [Vector2(r * 0.54, 0.0), Vector2(r * 0.62, 0.0), Vector2(r * 0.62, w * 0.16), Vector2(r * 0.54, w * 0.16)], Color("c0c5ca"), 18)
	m.cylinder(Vector3(0, w * 0.34, 0), r * 0.13, w * 0.12, Color("8d949b"), 10)
	m.at = keep

## shape: 0 a saloon, 1 a small car, 2 a tall one.
static func _car(m: Mold, c: Color, shape := 0) -> void:
	var long := [2.18, 1.92, 2.12][shape] as float
	var up := [0.0, 0.03, 0.12][shape] as float
	var sq := 5.5
	m.look(0.20, 0.35)
	m.loft([[Vector3(0, 0.22 + up, 0), 0.0, 0.0], [Vector3(0, 0.23 + up, 0), 0.74, long - 0.16, 0.0, sq], [Vector3(0, 0.34 + up, 0), 0.86, long - 0.03, 0.0, sq], [Vector3(0, 0.52 + up, 0), 0.895, long, 0.0, sq], [Vector3(0, 0.68 + up, 0), 0.885, long - 0.04, 0.0, sq], [Vector3(0, 0.78 + up, 0), 0.83, long - 0.15, 0.0, 5.0], [Vector3(0, 0.83 + up, 0), 0.70, long - 0.36, 0.0, 4.0], [Vector3(0, 0.845 + up, 0), 0.0, 0.0]], c, 40)
	var mid := [-0.22, -0.30, -0.42][shape] as float
	var deep := [1.22, 1.22, 1.55][shape] as float
	var top := [1.36, 1.42, 1.56][shape] as float
	m.look(0.06, 0.45) # windows all around
	m.loft([[Vector3(0, 0.78 + up, mid), 0.77, deep, 0.0, 4.5], [Vector3(0, 0.95 + up, mid), 0.745, deep - 0.16, 0.0, 4.5], [Vector3(0, top - 0.10, mid - 0.04), 0.635, deep - 0.46, 0.0, 4.5], [Vector3(0, top - 0.05, mid - 0.04), 0.60, deep - 0.52, 0.0, 4.5]], Color("121a22"), 36)
	m.look(0.20, 0.35)
	m.loft([[Vector3(0, top - 0.115, mid - 0.04), 0.60, deep - 0.52, 0.0, 4.5], [Vector3(0, top - 0.10, mid - 0.04), 0.648, deep - 0.44, 0.0, 4.5], [Vector3(0, top - 0.05, mid - 0.04), 0.625, deep - 0.48, 0.0, 4.5], [Vector3(0, top - 0.01, mid - 0.04), 0.50, deep - 0.64, 0.0, 4.0], [Vector3(0, top, mid - 0.04), 0.0, 0.0]], c, 36)
	for s in [-1.0, 1.0]:
		for q in [[deep - 0.10, deep - 0.52], [-deep + 0.10, -deep + 0.52], [0.02, 0.0]]: # what carries the roof
			m.rod(Vector3(s * 0.735, 0.82 + up, mid + q[0]), Vector3(s * 0.62, top - 0.08, mid - 0.04 + q[1]), 0.030, c, 6)
		for z in [long * 0.63, -long * 0.63]:
			m.look(0.9)
			var keep := m.at # the arch around the wheel
			m.at = keep * Transform3D(Basis(Vector3.FORWARD, PI / 2.0 * s), Vector3(s * 0.70, 0.36 + up * 0.5, z))
			m.cylinder(Vector3.ZERO, 0.42, 0.199, Color("101214"), 22)
			m.at = keep
			_wheel(m, Vector3(s * 0.81, 0.34 + up * 0.4, z), 0.34 + up * 0.35, 0.22)
			m.look(0.20, 0.35)
		m.look(0.6)
		for z in [mid + deep * 0.66, mid + 0.02, mid - deep * 0.62]: # gaps of the doors
			m.box(Vector3(s * 0.888, 0.55 + up, z), Vector3(0.014, 0.40, 0.010), Color("0d0f11"), 0.0)
		for z in [mid + 0.18, mid - deep * 0.42]:
			m.look(0.25, 0.8).box(Vector3(s * 0.897, 0.67 + up, z), Vector3(0.016, 0.022, 0.13), Color("c0c5ca"), 0.004)
		m.look(0.25, 0.3).box(Vector3(s * 0.90, 0.93 + up, mid + deep * 0.62), Vector3(0.17, 0.11, 0.08), c, 0.03) # mirrors
		m.look(0.15, 0.2, 0.55).box(Vector3(s * 0.62, 0.61 + up, long - 0.075), Vector3(0.36, 0.12, 0.10), Color("fff6dd"), 0.03)
		m.look(0.2, 0.0, 0.45).box(Vector3(s * 0.62, 0.64 + up, -long + 0.07), Vector3(0.38, 0.10, 0.10), Color("d0342a"), 0.03)
	m.look(0.6).box(Vector3(0, 0.42 + up, long - 0.022), Vector3(1.0, 0.20, 0.03), Color("14171a"), 0.01)
	m.box(Vector3(0, 0.29 + up, 0), Vector3(1.60, 0.10, long * 2.0 - 0.10), Color("17191c"), 0.03)
	for s in [-1.0, 1.0]:
		m.look(0.7).box(Vector3(0, 0.46 + up, s * (long + 0.002)), Vector3(0.46, 0.10, 0.012), Color("f0f0ec"), 0.003)

func _cars(r: RandomNumberGenerator, px: float, road_z: float, n: int) -> void:
	var paint := [Color("c9ccd0"), Color("35506e"), Color("9c2f2a"), Color("2c3138"), Color("e0e2e4"), Color("4c6b57")]
	for k in n:
		if r.randf() < 0.78:
			var turned := PI if r.randf() < 0.5 else 0.0
			var c: int = r.randi() % 6
			var node := MeshInstance3D.new()
			node.mesh = Traffic._mesh("parked %d %d" % [c, k % 3], func(m): _car(m, paint[c], k % 3))
			node.transform = Transform3D(Basis(Vector3.UP, turned), Vector3(px + k * 2.9 + 1.45, 0.03, road_z - 5.5))
			_fixed.add_child(node)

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
