class_name Globe
extends Control
## The whole earth, turning: where the company has its places, what runs
## through its cables, where its customers are, and where the others live.
## Drag to turn it, the wheel to come closer.

signal picked(id: String)

const SEA := """
shader_type spatial;
render_mode unshaded;
uniform vec3 sun = vec3(0.6, 0.35, 0.7);
varying vec3 n;
void vertex() { n = normalize((MODEL_MATRIX * vec4(VERTEX, 0.0)).xyz); }
void fragment() {
	float day = smoothstep(-0.18, 0.32, dot(n, normalize(sun)));
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6);
	vec3 q = n * 7.0;
	float deep = 0.5 + 0.25 * sin(q.x * 1.7 + sin(q.y * 2.3) * 1.4) + 0.25 * sin(q.z * 2.1 + sin(q.x * 1.9) * 1.6);
	vec3 c = mix(vec3(0.004, 0.010, 0.026), mix(vec3(0.012, 0.055, 0.13), vec3(0.022, 0.105, 0.20), deep), day);
	c += vec3(0.30, 0.44, 0.52) * pow(max(dot(reflect(-normalize(sun), n), normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz)), 0.0), 18.0) * 0.22 * day; // the sun on the water
	ALBEDO = c + vec3(0.10, 0.34, 0.75) * rim * (0.25 + 0.75 * day);
}
"""
const AIR := """
shader_type spatial;
render_mode unshaded, blend_add, cull_front, depth_draw_never;
uniform vec3 sun = vec3(0.6, 0.35, 0.7);
varying vec3 n;
void vertex() { n = normalize((MODEL_MATRIX * vec4(VERTEX, 0.0)).xyz); }
void fragment() {
	float day = smoothstep(-0.5, 0.6, dot(n, normalize(sun)));
	float rim = pow(clamp(dot(NORMAL, VIEW) * -1.0, 0.0, 1.0), 3.4);
	ALBEDO = vec3(0.12, 0.38, 0.9) * rim * 1.5 * (0.25 + 0.75 * day);
}
"""
const LAND := """
shader_type spatial;
render_mode unshaded;
uniform vec3 sun = vec3(0.6, 0.35, 0.7);
varying vec3 n;
varying vec4 d;
void vertex() {
	n = normalize((MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz);
	d = INSTANCE_CUSTOM;
}
void fragment() {
	float day = smoothstep(-0.12, 0.3, dot(n, normalize(sun)));
	vec3 green = mix(vec3(0.05, 0.16, 0.13), vec3(0.16, 0.30, 0.20), d.y);
	vec3 c = mix(green * 0.14, green, day);
	c += vec3(1.0, 0.74, 0.34) * step(0.72, d.y) * (1.0 - day) * 0.55; // towns at night
	float pulse = 0.75 + 0.25 * sin(TIME * 1.7 + d.y * 30.0);
	c = mix(c, vec3(1.0, 0.36, 0.07) * 1.25 * pulse, d.x);
	ALBEDO = c;
}
"""
const WAY := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform vec4 tint : source_color = vec4(1.0);
uniform float strong = 1.0;
void fragment() {
	float run = fract(UV.x * 3.0 - TIME * 0.35);
	ALBEDO = tint.rgb * (0.35 + smoothstep(0.86, 1.0, run) * 2.2) * strong;
}
"""

static var _points := PackedVector2Array() # land, as longitude and latitude

var w := {}
var yaw := 0.0
var pitch := 0.4
var far_ := 3.1
var chosen := ""
var list := [] # [{id, name, at: Vector2 (lon, lat), kind, color, text, vars}]
var _to := Vector2.INF # where the globe turns by itself
var _ball: Node3D
var _camera: Camera3D
var _view: SubViewport
var _mats := []
var _moving := [] # things that fly: [node, radius, speed, tilt]
var _t := 0.0
var _hold := false
var _last := Vector2.ZERO # where the pointer was
var _spin := 0.0
var _top: Control

static func of(world: Dictionary, now: String, turn := Vector2.INF) -> Globe:
	var g := Globe.new()
	g.w = world
	g.chosen = now
	g.custom_minimum_size = Vector2(480, 560)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.list = places(world)
	var at := Vector2(20, 24)
	for p in g.list:
		if p.id == "hq":
			at = p.at
	if turn != Vector2.INF:
		at = turn
	g.yaw = -deg_to_rad(at.x)
	g.pitch = deg_to_rad(at.y * 0.7)
	return g

static func spot(at: Vector2, r := 1.0) -> Vector3:
	var a := deg_to_rad(at.x)
	var b := deg_to_rad(at.y)
	return Vector3(cos(b) * sin(a), sin(b), cos(b) * cos(a)) * r

## Everything that has a place on the earth.
static func places(world: Dictionary) -> Array:
	var out := []
	var used := {}
	var near := func(region: String, wide := 6.0) -> Vector2: # several in one region stand side by side
		var n: int = used.get(region, 0)
		used[region] = n + 1
		return WorldMap.AT[region] + (Vector2.from_angle(n * 2.4) * wide * sqrt(float(n)) if n > 0 else Vector2.ZERO)
	var home: String = world.co.region
	out.append({"id": "hq", "name": world.co.name, "at": near.call(home), "kind": "hq", "color": world.co.color, "text": "Headquarters: {n} people", "vars": {"n": Centre.in_office(world)}, "place": 0})
	for b in Abroad.ready(world):
		out.append({"id": "b%d" % int(b.id), "name": Centre.title(world, int(b.id)), "at": near.call(b.region), "kind": "office", "color": "f28d35", "text": "Office with {n} people", "vars": {"n": Centre.crew(world, int(b.id)).size()}, "place": int(b.id)})
	for s in Centre.open(world):
		if s.kind in ["orbit", "moon"]:
			continue
		out.append({"id": "s%d" % int(s.id), "name": Centre.title(world, int(s.id)), "at": near.call(s.region, 7.0), "kind": "site", "color": "3fb6d6", "text": "Data centre with room for {n} cards", "vars": {"n": T.num(Centre.slots(s))}, "place": int(s.id)})
	for d in world.get("daughters", {}).get("list", []):
		out.append({"id": "d%d" % int(d.id), "name": d.name, "at": near.call(C.REGIONS.keys()[int(d.id) % C.REGIONS.size()], 9.0), "kind": "daughter", "color": Daughters.KINDS[d.kind].color, "text": "Daughter company: {kind}", "vars": {"kind": "=" + Daughters.KINDS[d.kind].name}, "place": -1})
	for r in world.rivals:
		if r.alive:
			out.append({"id": "r" + r.id, "name": r.name, "at": near.call(Visits.region_of(r.id), 8.0), "kind": "rival", "color": Rivals.info(r.id).color, "text": "Rival with {n} people", "vars": {"n": T.num(r.staff)}, "place": -1, "rival": r.id})
	return out

## Customers in each part of the world, as far as the company sells there.
static func customers(world: Dictionary) -> Dictionary:
	var all := Products.customers(world)
	var parts := 0.0
	for r in world.infra.regions:
		parts += C.REGIONS[r].share
	var out := {}
	for r in C.REGIONS:
		out[r] = all * C.REGIONS[r].share / maxf(0.01, parts) if r in world.infra.regions else 0.0
	return out

static func _land() -> PackedVector2Array:
	if _points.is_empty():
		var many := 12500 # evenly over the ball, like the seeds of a sunflower
		for i in many:
			var y := 1.0 - 2.0 * (i + 0.5) / many
			var lat := rad_to_deg(asin(y))
			if lat < -56.0 or lat > 82.0:
				continue
			var p := Vector2(wrapf(rad_to_deg(i * PI * (3.0 - sqrt(5.0))), -180.0, 180.0), lat)
			if WorldMap.LAND.any(func(s): return WorldMap._inside(p, s)):
				_points.append(p)
	return _points

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var box := SubViewportContainer.new()
	box.stretch = true
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_4X
	box.add_child(_view)
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("070d15")
	e.glow_enabled = true
	e.glow_intensity = 0.5
	e.glow_bloom = 0.02
	_camera = Camera3D.new()
	_camera.environment = e
	_camera.fov = 40.0
	_camera.near = 0.01
	_view.add_child(_camera)
	_ball = Node3D.new()
	_view.add_child(_ball)
	_sphere(1.0, SEA)
	_sphere(1.16, AIR)
	_dots()
	_links()
	_marks()
	_stars()
	_flying()
	_top = Control.new() # names lie above the picture
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_top)
	_top.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_top.draw.connect(_names)
	_process(0.0)

func _mat(code: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = code
	return m

func _sphere(r: float, code: String) -> void:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 96
	s.rings = 48
	var m := _mat(code)
	_mats.append(m)
	s.material = m
	var n := MeshInstance3D.new()
	n.mesh = s
	_ball.add_child(n)

func _dots() -> void:
	var land := _land()
	var mine := customers(w)
	var most := 1.0
	for r in mine:
		most = maxf(most, mine[r])
	var disc := CylinderMesh.new()
	disc.top_radius = 0.0085
	disc.bottom_radius = 0.0085
	disc.height = 0.002
	disc.radial_segments = 7
	disc.rings = 1
	var mat := _mat(LAND)
	_mats.append(mat)
	disc.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = disc
	mm.instance_count = land.size()
	var full := clampf(log(1.0 + Products.customers(w)) / log(1e8), 0.0, 1.0)
	for i in land.size():
		var up := spot(land[i])
		var side := up.cross(Vector3(0.2, 1.0, 0.1)).normalized()
		mm.set_instance_transform(i, Transform3D(Basis(side, up, side.cross(up)), up * 1.002))
		var seed_ := fposmod(sin(i * 12.9898) * 43758.5453, 1.0)
		var region := ""
		var near := 999.0
		for r in WorldMap.AT:
			var d := rad_to_deg(up.angle_to(spot(WorldMap.AT[r])))
			if d < near:
				near = d
				region = r
		var glow: float = mine[region] / most * full * clampf(1.25 - near / 46.0, 0.0, 1.0)
		mm.set_instance_custom_data(i, Color(1.0 if fposmod(seed_ * 7.7, 1.0) < glow else 0.0, seed_, 0, 0))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	_ball.add_child(n)

## A ribbon above the earth from one place to another.
func _arc(a: Vector2, b: Vector2, color: Color, wide: float, strong: float, high := 0.0) -> void:
	var p := spot(a)
	var q := spot(b)
	var angle := p.angle_to(q)
	if angle < 0.02:
		return
	var up := high if high > 0.0 else 0.03 + angle * 0.13
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var axis := p.cross(q).normalized()
	for i in 41:
		var t := i / 40.0
		var at := p.rotated(axis, angle * t) * (1.004 + sin(PI * t) * up)
		for s in [-1.0, 1.0]:
			st.set_uv(Vector2(t, 0.5 + s * 0.5))
			st.add_vertex(at + axis * wide * s)
	var m := _mat(WAY)
	m.set_shader_parameter("tint", color)
	m.set_shader_parameter("strong", strong)
	var n := MeshInstance3D.new()
	n.mesh = st.commit()
	n.material_override = m
	_ball.add_child(n)

func _links() -> void:
	for l in Net.of(w).links:
		var ok := Net.works(w, l)
		_arc(WorldMap.AT[l.a], WorldMap.AT[l.b], Color("f28d35") if l.kind == "own" else Color("4f9bf0"), 0.006 if l.kind == "own" else 0.004, 1.0 if ok else 0.25)
	var home: Vector2 = list[0].at
	for p in list: # thinner lines from the headquarters to everything that belongs to it
		if p.kind in ["office", "site", "daughter"]:
			_arc(home, p.at, Color(p.color), 0.0022, 0.8)

func _marks() -> void:
	for p in list:
		var c := Color(p.color)
		var tall: float = {"hq": 0.13, "office": 0.08, "site": 0.07, "daughter": 0.06, "rival": 0.045}[p.kind]
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = c.lightened(0.12) if p.kind != "rival" else c.darkened(0.25)
		var rod := CylinderMesh.new()
		rod.top_radius = 0.0022
		rod.bottom_radius = 0.0022
		rod.height = tall
		rod.material = m
		var tip: Mesh
		if p.kind == "site":
			tip = BoxMesh.new()
			tip.size = Vector3.ONE * 0.026
		else:
			tip = SphereMesh.new()
			tip.radius = 0.02 if p.kind == "hq" else (0.0145 if p.kind != "rival" else 0.011)
			tip.height = tip.radius * 2.0
		tip.material = m
		var up := spot(p.at)
		var side := up.cross(Vector3(0.2, 1.0, 0.1)).normalized()
		var holder := Node3D.new()
		holder.transform = Transform3D(Basis(side, up, side.cross(up)), up)
		var a := MeshInstance3D.new()
		a.mesh = rod
		a.position.y = tall / 2.0
		var b := MeshInstance3D.new()
		b.mesh = tip
		b.position.y = tall
		holder.add_child(a)
		holder.add_child(b)
		_ball.add_child(holder)
		p["tall"] = tall

func _stars() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 12
	var q := QuadMesh.new()
	q.size = Vector2(0.05, 0.05)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_color = Color("9fb6d6")
	q.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = q
	mm.instance_count = 420
	for i in mm.instance_count:
		var d := Vector3(r.randfn(), r.randfn(), r.randfn()).normalized() * 22.0
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * r.randf_range(0.3, 1.2)), d))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	_view.add_child(n)

## Satellites, the station and the moon base, if there are any.
func _flying() -> void:
	var many := 2 + mini(7, w.get("daughters", {}).get("list", []).filter(func(d): return d.kind == "space").size() * 4)
	for i in many:
		_fly(Vector3(0.012, 0.012, 0.02), Color("cfd8e2"), 1.24 + (i % 3) * 0.05, 0.22 + i * 0.03, i * 0.9)
	for s in Centre.open(w):
		if s.kind == "orbit":
			_fly(Vector3(0.03, 0.03, 0.05), Color("f28d35"), 1.36, 0.16, 0.5)
		elif s.kind == "moon":
			_fly(Vector3(0.09, 0.09, 0.09), Color("b9bcc2"), 1.75, 0.04, 0.2)

func _fly(size_: Vector3, c: Color, r: float, speed: float, tilt: float) -> void:
	var m := Mold.new()
	if size_.x > 0.08:
		m.look(0.9, 0.0, 0.5).ball(Vector3.ZERO, size_, c, 24)
	else:
		m.look(0.4, 0.3, 0.6).box(Vector3.ZERO, size_, c, 0.002)
		for x in [-1.0, 1.0]:
			m.box(Vector3(x * size_.z * 1.4, 0, 0), Vector3(size_.z * 1.7, 0.002, size_.x * 1.2), Color("3b6fb0"), 0.0)
	var n := MeshInstance3D.new()
	n.mesh = m.mesh(Mats.all())
	_ball.add_child(n)
	_moving.append([n, r, speed, tilt])

func turn_to(at: Vector2) -> void:
	_to = at

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT:
			_hold = e.pressed
			_last = e.position
			if e.pressed:
				_to = Vector2.INF
				_spin = 0.0
				var hit := at_pointer(e.position)
				if hit != "":
					picked.emit(hit)
			accept_event()
		elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			far_ = clampf(far_ * (0.92 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.087), 1.7, 4.4)
			accept_event()
	elif e is InputEventMouseMotion and _hold:
		var by: Vector2 = e.position - _last
		_last = e.position
		yaw += by.x * 0.0032 * (far_ - 0.8)
		pitch = clampf(pitch + by.y * 0.0032 * (far_ - 0.8), -1.25, 1.25)
		_spin = by.x * 0.05
		accept_event()

func _screen(p: Dictionary) -> Vector2:
	var at: Vector3 = _ball.basis * spot(p.at, 1.0 + p.tall)
	var gone := at.dot((_camera.position - at).normalized()) < 0.02 # behind the horizon
	return Vector2.INF if gone else _camera.unproject_position(at)

func at_pointer(at: Vector2) -> String:
	var best := ""
	var near := 17.0
	for p in list:
		var s := _screen(p)
		if s != Vector2.INF and s.distance_to(at) < near:
			near = s.distance_to(at)
			best = p.id
	return best

func _process(delta: float) -> void:
	if _camera == null or not is_visible_in_tree():
		return
	_t += delta
	if _to != Vector2.INF:
		var y := -deg_to_rad(_to.x)
		yaw = lerp_angle(yaw, y, 1.0 - exp(-delta * 4.0))
		pitch = lerpf(pitch, deg_to_rad(_to.y * 0.8), 1.0 - exp(-delta * 4.0))
	elif not _hold:
		_spin = lerpf(_spin, 0.0, minf(1.0, delta * 2.0))
		yaw += (_spin * 0.1 + (0.035 if chosen == "" else 0.0)) * delta
	_ball.basis = Basis(Vector3.RIGHT, pitch) * Basis(Vector3.UP, yaw)
	_camera.position = Vector3(0, 0, far_)
	var sun := Vector3(sin(_t * 0.05 + 0.9), 0.28, cos(_t * 0.05 + 0.9))
	for m in _mats:
		m.set_shader_parameter("sun", sun)
	for x in _moving:
		var a: float = _t * x[2] + x[3] * 5.0
		x[0].position = Vector3(cos(a), 0, sin(a)).rotated(Vector3(1, 0, 0.3).normalized(), x[3]) * x[1]
		x[0].rotation = Vector3(0, -a, x[3])
	_top.queue_redraw()

func _names() -> void:
	var taken := []
	for p in list:
		var s := _screen(p)
		if s == Vector2.INF:
			continue
		var on: bool = p.id == chosen
		if on:
			_top.draw_arc(s, 13.0 + sin(_t * 3.0) * 1.5, 0, TAU, 28, Color.WHITE, 1.6, true)
		if p.kind == "rival" and not on and far_ > 2.6:
			continue
		var f := Ui.bold if p.kind == "hq" or on else Ui.body
		var size_ := 14 if p.kind == "hq" or on else 12
		var wide := f.get_string_size(p.name, HORIZONTAL_ALIGNMENT_LEFT, -1, size_).x
		var r := Rect2(s + Vector2(11, -9), Vector2(wide + 10, 19))
		if not on and taken.any(func(q): return q.intersects(r)):
			continue
		taken.append(r)
		_top.draw_style_box(Ui.box(Color(0.03, 0.05, 0.08, 0.72), 5, Color.TRANSPARENT, Vector2.ZERO), r)
		_top.draw_string(f, r.position + Vector2(5, 14), p.name, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, Color(p.color).lightened(0.45) if p.kind != "hq" else Color.WHITE)
