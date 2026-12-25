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
var _made := ""
var _stuff: Node3D
var _sky: ProceduralSkyMaterial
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
	sun.light_color = Color("fff3e0").lerp(Color("ff9d5c"), low * 0.85) if day > 0.0 else Color("9db0d2")
	night = 1.0 - smoothstep(0.0, 0.42, day)
	env.ambient_light_color = Color("cfdcec").lerp(Color("6e7d9c"), night)
	env.ambient_light_energy = lerpf(0.58, 0.34, night)
	env.background_color = Color("a9bfae").lerp(Color("1b2638"), night)
	env.fog_light_color = Color("bccfd2").lerp(Color("1b2638"), night)
	# the sky of the day, and places without one
	var grey: float = {"cloud": 0.35, "rain": 0.6, "storm": 0.85, "snow": 0.55, "sand": 0.55}.get(weather, 0.0)
	_dim = move_toward(_dim, grey, 0.012)
	sun.light_energy *= 1.0 - 0.72 * _dim
	env.background_color = env.background_color.lerp(Color("c9a877") if weather == "sand" else Color("8b98a5"), _dim * 0.75 * (1.0 - night * 0.7))
	env.fog_light_color = env.fog_light_color.lerp(Color("cfa86c") if weather == "sand" else Color("9aa7b2"), _dim * 0.8)
	env.fog_density = 0.55 + 0.35 * _dim
	env.fog_depth_begin = lerpf(130.0, 28.0 if weather == "sand" else 70.0, _dim)
	env.fog_depth_end = lerpf(420.0, 170.0 if weather == "sand" else 300.0, _dim)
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
	if _lit != null and is_instance_valid(_lit):
		_lit.visible = night > 0.55 and not terrain in CLOSED
	for l in lights:
		l.light_energy = night * 1.5
		l.visible = night > 0.02 and int(l.get_meta("floor")) <= level

## Season and weather of the day, for the building in view.
func show_sky(kind: String, now: String, frost: bool, few := false) -> void:
	weather = kind
	drops.show_kind("deep" if terrain == "sea" else kind, few)
	season = now
	white = frost

func show_land(c: Dictionary) -> void:
	terrain = c.get("terrain", "")
	var site := int(c.get("site", 0))
	var out := {} # cells with panels, turbines and other things outside
	for i in c.items:
		if int(i.floor) == 0 and Build.ITEMS[i.kind].get("out", false):
			for cell in Campus.cells_of(i.kind, i.x, i.z, 0, i.rot):
				out[cell] = true
	var key := str(spared) + str(site) + str(c.land) + str(c.offers.map(func(o): return o.rect)) + str(c.rooms.size()) + str(c.holes.size()) + str(Campus.floors(c)) + str(hash(out.keys())) + terrain + (season + str(white) if terrain == "" else "")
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
	ground.material_override = Mats.grass(terrain if terrain != "" else ("white" if white else {"spring": "spring", "autumn": "autumn"}.get(season, "")))
	ground.position = Vector3(b.get_center().x, -0.03, b.get_center().y)
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stuff.add_child(ground)
	if terrain in ["space", "moon"]:
		ground.visible = terrain == "moon"
		_outside(b, Campus.map(c))
		_lamps(c)
		return
	if terrain in ["sea", "mine"]:
		_buried(b, Campus.map(c))
		_lamps(c)
		return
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
	if site == 0 and terrain == "":
		_neighbours(m, r, b, road_z)
	else: # in the country, beside a power line
		_pylons(m, b)
	var n := MeshInstance3D.new()
	n.mesh = m.mesh(Mats.all())
	_stuff.add_child(n)
	_trees(r, b, road_z, map.room.merged(out), px, gates)
	_cars(r, px, road_z, cars, b)
	_lamps(c)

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
				m.look(0.9).ball(at + Vector3(cos(a) * d, 0.7, sin(a) * d), Vector3(0.5, r.randf_range(0.4, 0.9), 0.5), [Color("5f9a4a"), Color("7fb158"), Color("c9583e")][q % 3 if q % 9 == 0 else q % 2], 8)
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
			for f in int(h / 3.2): # who is still at work over there
				for k in int((w - 2.0) / 2.2):
					if r.randf() < 0.24:
						for q in [-1.0, 1.0]:
							_late.append(Transform3D(Basis.IDENTITY, Vector3(x + 1.6 + k * 2.2, 1.9 + f * 3.2, z + q * (d / 2.0 + 0.07))))
			x += w + r.randf_range(8.0, 22.0)
	_light_up()

var _late := [] # lit windows of the neighbours
var _lit: MultiMeshInstance3D

## One bright pane for every window behind which somebody still works; seen only at night.
func _light_up() -> void:
	if _late.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var box := BoxMesh.new()
	box.size = Vector3(1.7, 1.2, 0.04)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.vertex_color_use_as_albedo = true
	box.material = glow
	mm.mesh = box
	mm.instance_count = _late.size()
	for i in _late.size():
		mm.set_instance_transform(i, _late[i])
		mm.set_instance_color(i, [Color("e8b66a"), Color("d99a55"), Color("b9c7d9"), Color("caa877")][i % 4].darkened((i % 7) * 0.05))
	_lit = MultiMeshInstance3D.new()
	_lit.multimesh = mm
	_lit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lit.visible = night > 0.55
	_stuff.add_child(_lit)
	_late = []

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
		m.look(0.9).rod(Vector3.ZERO, Vector3(0.05, 1.9, 0), 0.16, Color("6b513c"), 10, 0.1)
		if i < 3 and how in ["snow", "winter"]: # bare branches, with snow on them where it lies
			for q in 15:
				var a := TAU * q / 15.0 * 2.3
				var from := Vector3(0.03, 1.1 + q * 0.13, 0)
				var to := from + Vector3(cos(a) * r.randf_range(0.6, 1.3), r.randf_range(0.5, 1.2), sin(a) * r.randf_range(0.6, 1.3))
				m.look(0.9).rod(from, to, 0.06, Color("6b513c"), 6, 0.015)
				if how == "snow":
					m.look(0.8).ball(from.lerp(to, 0.7) + Vector3(0, 0.05, 0), Vector3(0.24, 0.07, 0.2), Color("f3f7fa"), 7)
		elif i < 3:
			var c: Color = {"spring": [Color("6d9a4a"), Color("86ab52"), Color("e6b7c4")], "autumn": [Color("c08a3a"), Color("b85f36"), Color("a8783a")]}.get(how, [Color("4f7a3f"), Color("63893f"), Color("5a8246")])[i]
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
				m.turn(Vector3(0, 0.9 + q * 0.75, 0), [Vector2(1.35 - q * 0.24, 0.0), Vector2(0.05, 1.35)], Color("3f6b4a").lightened(q * 0.03) if how != "snow" else Color("dfe9ee").darkened(0.1 - q * 0.02), 11)
				m.turn(Vector3(0, 0.9 + q * 0.75, 0), [Vector2(0.0, 0.12), Vector2(1.35 - q * 0.24, 0.0)], Color("31553a"), 11)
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
	for k in 4:
		var n := MultiMeshInstance3D.new()
		n.multimesh = MultiMesh.new()
		n.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		n.multimesh.mesh = _tree_mesh(k, terrain if terrain != "" else ("snow" if white else {"spring": "spring", "autumn": "autumn", "winter": "winter"}.get(season, "")))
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

func _cars(r: RandomNumberGenerator, px: float, road_z: float, n: int, _b: Rect2i) -> void:
	var m := Mold.new()
	for k in n:
		if r.randf() < 0.78:
			m.at = Transform3D(Basis(Vector3.UP, PI if r.randf() < 0.5 else 0.0), Vector3(px + k * 2.9 + 1.45, 0.03, road_z - 5.5))
			_car(m, [Color("c9ccd0"), Color("35506e"), Color("9c2f2a"), Color("2c3138"), Color("e0e2e4"), Color("4c6b57")][r.randi() % 6])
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
