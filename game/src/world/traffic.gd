class_name Traffic
extends Node3D
## What moves around the building: cars on the road, lorries that bring what
## was bought, lamps along the street, and a crane while something is built.

var on := true
var _cars := []
var _lamps := []
var _spots := []
var _lorry := {}
var _wait := 0 # deliveries that are still on their way
var _boxes := []
var _crane := {}
var _road := 0.0
var _from := 0.0
var _to := 60.0
var _door := 20.0
var _night := 0.0
var _rng := RandomNumberGenerator.new()
static var _made := {}

static func _mesh(key: String, make: Callable) -> ArrayMesh:
	if not _made.has(key):
		var m := Mold.new()
		make.call(m)
		_made[key] = m.mesh(Mats.all())
	return _made[key]

static func _van(m: Mold) -> void:
	m.look(0.35, 0.2)
	m.box(Vector3(0, 1.75, -0.9), Vector3(2.3, 2.5, 5.0), Color("e9ebee"), 0.06)
	m.box(Vector3(0, 1.15, 2.35), Vector3(2.2, 1.7, 1.5), Color("e67a2e"), 0.16)
	m.look(0.1, 0.4).box(Vector3(0, 1.62, 2.72), Vector3(1.95, 0.72, 0.85), Color("1d252e"), 0.1)
	m.look(0.5).box(Vector3(0, 0.42, 0.2), Vector3(2.1, 0.25, 6.6), Color("22272e"), 0.04)
	m.look(0.4, 0.1).box(Vector3(1.16, 1.9, -0.9), Vector3(0.02, 0.5, 3.4), Color("e67a2e"), 0.0)
	m.box(Vector3(-1.16, 1.9, -0.9), Vector3(0.02, 0.5, 3.4), Color("e67a2e"), 0.0)
	for x in [-0.98, 0.98]:
		for z in [-2.4, -1.2, 2.3]:
			var keep := m.at
			m.at = keep * Transform3D(Basis(Vector3.FORWARD, PI / 2.0), Vector3(x + 0.13, 0.45, z))
			m.look(0.9).cylinder(Vector3.ZERO, 0.45, 0.27, Color("17191c"), 16)
			m.look(0.3, 0.8).cylinder(Vector3(0, -0.01, 0), 0.24, 0.29, Color("a5abb1"), 12)
			m.at = keep
		m.look(0.2, 0.0, 1.2).box(Vector3(x * 0.85, 0.72, 3.1), Vector3(0.36, 0.2, 0.05), Color("fff6dd"), 0.02)
		m.look(0.2, 0.0, 0.7).box(Vector3(x * 0.95, 0.72, -3.4), Vector3(0.3, 0.2, 0.05), Color("d0342a"), 0.02)

static func _lamp(m: Mold) -> void:
	m.look(0.5, 0.5)
	m.cylinder(Vector3(0, 0, 0), 0.11, 0.35, Color("39424d"), 10)
	m.rod(Vector3(0, 0.3, 0), Vector3(0, 5.2, 0), 0.055, Color("39424d"), 8)
	m.rod(Vector3(0, 5.2, 0), Vector3(0, 5.45, 1.1), 0.045, Color("39424d"), 8)
	m.box(Vector3(0, 5.44, 1.3), Vector3(0.22, 0.09, 0.55), Color("39424d"), 0.03)

static func _tower(m: Mold) -> void:
	m.look(0.6, 0.2)
	var y := Color("e3a72f")
	for x in [-0.45, 0.45]:
		for z in [-0.45, 0.45]:
			m.rod(Vector3(x, 0, z), Vector3(x, 17.0, z), 0.05, y, 6)
	for k in 17:
		m.rod(Vector3(-0.45, k, -0.45), Vector3(0.45, k + 1.0, -0.45), 0.03, y, 5)
		m.rod(Vector3(0.45, k, 0.45), Vector3(-0.45, k + 1.0, 0.45), 0.03, y, 5)
		m.rod(Vector3(-0.45, k, 0.45), Vector3(-0.45, k + 1.0, -0.45), 0.03, y, 5)
		m.rod(Vector3(0.45, k, -0.45), Vector3(0.45, k + 1.0, 0.45), 0.03, y, 5)
	m.box(Vector3(0, 0.15, 0), Vector3(3.0, 0.3, 3.0), Color("8d9297"), 0.03)

static func _jib(m: Mold) -> void:
	m.look(0.6, 0.2)
	var y := Color("e3a72f")
	for z in [-0.3, 0.3]:
		m.rod(Vector3(-5.5, 0, z), Vector3(17.0, 0, z), 0.05, y, 6)
	m.rod(Vector3(-5.0, 1.0, 0), Vector3(16.0, 0.9, 0), 0.045, y, 6)
	for k in 21:
		m.rod(Vector3(-5.0 + k, 0, -0.3), Vector3(-4.5 + k, 0.95, 0), 0.025, y, 5)
		m.rod(Vector3(-4.5 + k, 0.95, 0), Vector3(-4.0 + k, 0, 0.3), 0.025, y, 5)
	m.box(Vector3(-4.8, -0.5, 0), Vector3(1.2, 1.1, 1.0), Color("7d8288"), 0.04)
	m.box(Vector3(0.9, -0.6, 0.6), Vector3(1.0, 1.2, 0.9), Color("e9ebee"), 0.06)
	m.look(0.1, 0.3).box(Vector3(1.25, -0.5, 0.6), Vector3(0.4, 0.7, 0.8), Color("1d252e"), 0.04)

func show_land(c: Dictionary) -> void:
	for x in _cars: x.node.queue_free()
	for l in _lamps: l.queue_free()
	for s in _spots: s.queue_free()
	for x in _boxes: x.queue_free()
	_cars = []
	_lamps = []
	_spots = []
	_boxes = []
	if _lorry: _lorry.node.queue_free()
	_lorry = {}
	_drop_crane()
	on = not c.get("terrain", "") in Surroundings.CLOSED
	if not on:
		return
	var b := Campus.bounds(c)
	_road = b.end.y + 4.0
	_from = b.position.x - 95.0
	_to = b.end.x + 95.0
	_door = b.position.x + b.size.x / 2.0
	for e in c.holes:
		if e.z == 0 and c.holes[e] in ["gate", "glass", "door2"]:
			_door = e.x
	var paint := [Color("d7a33b"), Color("7d868f"), Color("3a5f86"), Color("e0e2e4"), Color("9c2f2a")]
	for k in 5:
		var n := MeshInstance3D.new()
		var col: Color = paint[k]
		n.mesh = _mesh("car %d" % k, func(m): Surroundings._car(m, col))
		add_child(n)
		var right := k % 2 == 0
		_cars.append({"node": n, "x": _rng.randf_range(_from, _to), "way": 1.0 if right else -1.0, "pace": _rng.randf_range(8.5, 12.5), "z": _road + (6.1 if right else 1.9)})
		_glow(n)
		n.position = Vector3(_cars[-1].x, 0.03, _cars[-1].z)
		n.rotation.y = PI / 2.0 * _cars[-1].way
	var many := clampi(int((b.size.x + 60.0) / 17.0), 3, 12)
	for k in many:
		var n := MeshInstance3D.new()
		n.mesh = _mesh("lamp", _lamp)
		n.position = Vector3(b.position.x - 30.0 + k * 17.0, 0.05, _road - 1.0)
		add_child(n)
		_lamps.append(n)
		var l := SpotLight3D.new()
		l.position = n.position + Vector3(0, 5.35, 1.3)
		l.rotation.x = -PI / 2.0
		l.spot_range = 9.0
		l.spot_angle = 58.0
		l.light_color = Color("ffd9a0")
		l.light_energy = 0.0
		l.visible = false
		add_child(l)
		_spots.append(l)

## Headlights, for the night.
func _glow(n: Node3D) -> void:
	var l := SpotLight3D.new()
	l.position = Vector3(0, 0.75, 2.2)
	l.rotation = Vector3(-0.12, PI, 0)
	l.spot_range = 13.0
	l.spot_angle = 27.0
	l.light_color = Color("fff0cf")
	l.light_energy = 0.0
	l.visible = false
	n.add_child(l)
	n.set_meta("light", l)

## Something was bought: a lorry brings it.
func deliver() -> void:
	_wait = mini(_wait + 1, 3)

## Rooms were built: a crane stands there for a while.
func build(at: Vector3) -> void:
	if not on:
		return
	_drop_crane()
	var tower := MeshInstance3D.new()
	tower.mesh = _mesh("tower", _tower)
	var jib := MeshInstance3D.new()
	jib.mesh = _mesh("jib", _jib)
	jib.position.y = 17.1
	tower.add_child(jib)
	tower.position = at
	add_child(tower)
	var load_ := MeshInstance3D.new()
	load_.mesh = _mesh("load", func(m):
		m.look(0.8)
		m.rod(Vector3(0, 0, 0), Vector3(0, 7.5, 0), 0.02, Color("22272e"), 5)
		m.box(Vector3(0, -0.4, 0), Vector3(2.2, 0.5, 1.1), Color("b98556"), 0.02))
	load_.position = Vector3(11.0, -7.6, 0)
	jib.add_child(load_)
	var dust := GPUParticles3D.new()
	var p := ParticleProcessMaterial.new()
	p.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(7, 0.3, 6)
	p.direction = Vector3.UP
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 1.1
	p.gravity = Vector3(0, -0.12, 0)
	p.scale_min = 0.6
	p.scale_max = 1.8
	p.color = Color(0.78, 0.72, 0.62, 0.28)
	dust.process_material = p
	dust.amount = 60
	dust.lifetime = 3.2
	var q := QuadMesh.new()
	q.size = Vector2(1.1, 1.1)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	sm.vertex_color_use_as_albedo = true
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	var ramp := Gradient.new()
	ramp.set_color(0, Color.WHITE)
	ramp.set_color(1, Color(1, 1, 1, 0))
	g.gradient = ramp
	sm.albedo_texture = g
	q.material = sm
	dust.draw_pass_1 = q
	dust.position = Vector3(9, 0.5, 4)
	tower.add_child(dust)
	_crane = {"node": tower, "jib": jib, "load": load_, "left": 26.0, "t": 0.0, "dust": dust}
	tower.scale = Vector3(1, 0.02, 1)

func _drop_crane() -> void:
	if _crane:
		_crane.node.queue_free()
	_crane = {}

func step(delta: float, pace: float, night: float) -> void:
	if not on:
		return
	_night = night
	var dark := night > 0.35
	for l in _spots:
		l.visible = dark
		l.light_energy = night * 3.4
	for x in _cars:
		x.x += x.way * x.pace * delta * minf(1.6, pace)
		if x.x > _to and x.way > 0.0 or x.x < _from and x.way < 0.0: # far away, another one comes
			x.x = _from if x.way > 0.0 else _to
			x.pace = _rng.randf_range(8.5, 12.5)
		# nobody drives into the lorry
		var ahead: float = (_lorry.x - x.x) * x.way if _lorry and _lorry.state != "gone" and x.way < 0.0 else 99.0
		if ahead > 0.0 and ahead < 11.0:
			x.x -= x.way * x.pace * delta * minf(1.6, pace)
		x.node.position = Vector3(x.x, 0.03, x.z)
		x.node.rotation.y = PI / 2.0 * x.way
		_beam(x.node, dark)
	_drive(delta * minf(1.8, maxf(0.7, pace)), dark)
	if _crane:
		_crane.t += delta
		_crane.left -= delta
		var up: float = smoothstep(0.0, 1.6, _crane.t) if _crane.left > 1.2 else smoothstep(0.0, 1.2, _crane.left)
		_crane.node.scale.y = maxf(0.02, up)
		_crane.jib.rotation.y = sin(_crane.t * 0.35) * 1.3 - 0.6
		_crane.load.position.y = -7.6 - 3.0 * (0.5 + 0.5 * sin(_crane.t * 0.9))
		_crane.dust.emitting = _crane.left > 5.0
		if _crane.left <= 0.0:
			_drop_crane()

func _beam(n: Node3D, dark: bool) -> void:
	var l: SpotLight3D = n.get_meta("light")
	l.visible = dark
	l.light_energy = _night * 4.0

func _drive(delta: float, dark: bool) -> void:
	if _lorry.is_empty():
		if _wait <= 0:
			return
		_wait -= 1
		var n := MeshInstance3D.new()
		n.mesh = _mesh("van", _van)
		add_child(n)
		_glow(n)
		_lorry = {"node": n, "x": _to, "state": "come", "left": 0.0}
	var stop := _door + 5.0
	match _lorry.state:
		"come":
			var v: float = clampf((_lorry.x - stop) * 1.1, 1.2, 13.0)
			_lorry.x -= v * delta
			if _lorry.x <= stop + 0.05:
				_lorry.state = "stand"
				_lorry.left = 7.0
				for k in 4:
					var b := MeshInstance3D.new()
					b.mesh = _mesh("box", func(m): m.look(0.9).box(Vector3(0, 0.4, 0), Vector3(0.8, 0.8, 0.8), Color("b98556"), 0.02).box(Vector3(0, 0.4, 0), Vector3(0.82, 0.82, 0.14), Color("d9b48a"), 0.0))
					b.position = Vector3(_door + 1.2 - (k % 2) * 1.0, (k / 2) * 0.82 + 0.05, _road - 3.4)
					b.visible = false
					add_child(b)
					_boxes.append(b)
		"stand":
			_lorry.left -= delta
			for k in _boxes.size():
				_boxes[k].visible = _lorry.left < 6.0 - k * 0.8
			if _lorry.left <= 0.0:
				_lorry.state = "go"
				_lorry["v"] = 0.5
		"go":
			_lorry.v = minf(13.0, _lorry.v + delta * 4.5)
			_lorry.x -= _lorry.v * delta
			if _boxes and _lorry.x < stop - 14.0:
				for b in _boxes: b.queue_free() # carried inside
				_boxes = []
			if _lorry.x < _from:
				_lorry.node.queue_free()
				_lorry = {}
				return
	_lorry.node.position = Vector3(_lorry.x, 0.03, _road + (1.9 if _lorry.state != "stand" else 1.2))
	_lorry.node.rotation.y = -PI / 2.0
	_beam(_lorry.node, dark)
