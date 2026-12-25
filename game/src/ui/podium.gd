class_name Podium
extends Control
## An evening on the stage in 3D, while it happens: the player decides, and
## the hall answers. Lies over the whole window, and the company waits.

const ROWS := 9
const SHOTS := { # where the camera stands in each moment: from, to
	"open": [Vector3(0, 4.6, 17.0), Vector3(0, 2.7, -3.0)], "demo": [Vector3(-7.5, 2.9, 8.5), Vector3(0.6, 2.9, -4.0)], "rivals": [Vector3(6.4, 3.4, 9.0), Vector3(-0.6, 3.0, -4.0)],
	"claim": [Vector3(0.6, 2.3, 4.6), Vector3(0, 2.25, -2.0)], "end": [Vector3(0, 6.4, 20.0), Vector3(0, 2.4, -3.0)],
}
const HALL := """
shader_type spatial;
uniform float mood = 0.5;
varying vec3 tint;
void vertex() {
	float seed = INSTANCE_CUSTOM.x;
	float wild = smoothstep(0.62, 1.0, mood);
	float jump = max(0.0, sin(TIME * (5.0 + seed * 2.0) + seed * 40.0)) * wild * step(seed, 0.35 + wild * 0.65) * 0.22;
	float sway = sin(TIME * 0.8 + seed * 30.0) * 0.03;
	if (UV.x > 0.5) { // arms: down until there is a reason
		float up = wild * step(fract(seed * 7.3), wild) * (0.8 + 0.2 * sin(TIME * 7.0 + seed * 50.0));
		VERTEX.y = mix(0.55, VERTEX.y, up);
	}
	VERTEX.x += sway * VERTEX.y;
	VERTEX.y += jump;
	tint = COLOR.rgb;
}
void fragment() {
	ALBEDO = pow(tint, vec3(2.2)) * 0.9;
	ROUGHNESS = 0.9;
}
"""

const AIR := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
uniform vec4 tint : source_color;
uniform float strong = 0.1;
void fragment() {
	float edge = pow(abs(dot(NORMAL, VIEW)), 1.6);
	ALBEDO = tint.rgb;
	ALPHA = strong * edge * pow(1.0 - UV.y * 2.0, 1.4) * step(UV.y, 0.5);
}
"""

var app: App
var w := {}
var _view: SubViewport
var _camera: Camera3D
var _screen: Slide
var _pal: MeshInstance3D
var _man: MeshInstance3D
var _crowd: MultiMeshInstance3D
var _phones: MultiMeshInstance3D
var _spots: Array = []
var _paper: GPUParticles3D
var _mood := 50.0
var _t := 0.0
var _shot := "open"
var _was_speed := 0
var _foot: PanelContainer
var _meter: Control
var _wait := false # a line is being read
var _choices: Array = []
var _arms := Vector4.ZERO
var _body := Vector4.ZERO
var _done := false

## What stands on the big screen behind the stage.
class Slide extends Control:
	var act := "open"
	var name_ := ""
	var firm := ""
	var tint := Color("f28d35")
	var mark := 0
	var bars: Array = []
	var good := true
	var t := 0.0

	func _process(d: float) -> void:
		t += d
		queue_redraw()

	func _word(s: String, y: float, big: int, c: Color) -> void:
		var f := Ui.head
		var wide := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
		if wide > size.x * 0.9:
			big = int(big * size.x * 0.9 / wide)
			wide = size.x * 0.9
		draw_string(f, Vector2((size.x - wide) / 2.0, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, big, c)

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), tint.darkened(0.82))
		for k in 16:
			var r := fposmod(t * 60.0 + k * 90.0, 1440.0)
			draw_arc(size / 2.0, r, 0, TAU, 64, Color(tint, 0.10 * (1.0 - r / 1440.0)), 10.0)
		match act:
			"open":
				Ui.draw_mark(self, mark, tint, Vector2(size.x / 2.0, 165), 112.0)
				_word(firm, 370, 84, Color.WHITE)
			"demo":
				_word(name_, 130, 88, Color.WHITE)
				for k in 5:
					var on := clampf(t * 0.7 - k * 0.35, 0.0, 1.0)
					draw_rect(Rect2(220, 200 + k * 46, 584 * on * [1.0, 0.72, 0.9, 0.55, 0.8][k], 22), Color(1, 1, 1, 0.85) if k % 2 == 0 else tint)
			"rivals":
				for k in bars.size():
					var h: float = 300.0 * bars[k][1] / 100.0 * smoothstep(0.0, 1.0, clampf(t * 1.2 - k * 0.2, 0.0, 1.0))
					var x := 512.0 + (k - (bars.size() - 1) / 2.0) * 190.0
					draw_rect(Rect2(x - 60, 400 - h, 120, h), tint if k == 0 else Color("7f8b99"))
					var f := Ui.head
					var s: String = str(bars[k][0]).left(14)
					draw_string(f, Vector2(x - f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x / 2.0, 440), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE)
			"claim":
				_word("“ … ”", 290, 190, Color.WHITE)
			_:
				_word(name_, 250, 120, Color.WHITE)
				_word(firm, 340, 48, tint.lightened(0.4))

func _init(app_: App) -> void:
	app = app_
	w = Game.w
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 14
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _ready() -> void:
	_was_speed = Game.speed
	Game.set_speed(0)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hall()
	_top()
	_ask()

# ---------- the hall ----------

func _hall() -> void:
	var g: Dictionary = Promo.of(w).stage
	var tint := Color(w.co.color)
	var box := SubViewportContainer.new()
	box.stretch = true
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_2X
	box.add_child(_view)
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("04060b")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("5b6f92")
	e.ambient_light_energy = 0.75
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.glow_enabled = true
	e.glow_intensity = 0.4
	e.glow_bloom = 0.03
	_camera = Camera3D.new()
	_camera.environment = e
	_camera.fov = 42.0
	_camera.position = SHOTS.open[0] + Vector3(0, 2, 6)
	_view.add_child(_camera)
	# the big screen shows a picture of its own
	var board := SubViewport.new()
	board.size = Vector2i(1024, 480)
	board.disable_3d = true
	board.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_view.add_child(board)
	_screen = Slide.new()
	_screen.size = Vector2(1024, 480)
	_screen.firm = w.co.name
	_screen.name_ = Products.find(w, int(g.show.product)).get("name", "")
	_screen.tint = tint
	_screen.mark = int(w.co.mark)
	_screen.bars = _bars(g)
	board.add_child(_screen)
	var glass := StandardMaterial3D.new()
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.albedo_texture = board.get_texture()
	var quad := QuadMesh.new()
	quad.size = Vector2(13.6, 6.375)
	quad.material = glass
	var wall := MeshInstance3D.new()
	wall.mesh = quad
	wall.position = Vector3(0, 5.0, -7.4)
	_view.add_child(wall)
	# stage, frame and walls
	var m := Mold.new()
	m.look(0.25, 0.1).box(Vector3(0, 0.5, -4.2), Vector3(24, 1.0, 7.6), Color("3a4352"), 0.03)
	m.look(0.3, 0.0, 1.4).box(Vector3(0, 0.98, -0.37), Vector3(24, 0.05, 0.05), tint, 0.0)
	m.look(0.6, 0.3).box(Vector3(0, 5.0, -7.65), Vector3(14.2, 6.9, 0.3), Color("0d1117"), 0.05)
	m.look(0.9).box(Vector3(0, 6.0, -9.5), Vector3(46, 14, 0.4), Color("28303f"), 0.0)
	for s in [-1.0, 1.0]:
		m.look(0.9).box(Vector3(s * 19, 6.0, 5), Vector3(0.4, 14, 34), Color("1c2330"), 0.0)
		m.look(0.4, 0.8)
		for z in [-1.2, -6.6]:
			m.rod(Vector3(s * 10.5, 0, z), Vector3(s * 10.5, 9.6, z), 0.12, Color("7a8796"), 8)
		m.look(0.8).box(Vector3(s * 10.5, 2.4, -1.4), Vector3(1.5, 2.8, 1.0), Color("2a313c"), 0.06) # loudspeakers
	for z in [-1.2, -6.6]:
		m.look(0.4, 0.8).rod(Vector3(-10.5, 9.6, z), Vector3(10.5, 9.6, z), 0.12, Color("7a8796"), 8)
	m.look(0.95).box(Vector3(0, -0.05, 8), Vector3(40, 0.1, 30), Color("0c1018"), 0.0)
	m.look(0.5, 0.1).box(Vector3(-3.4, 1.5, -3.2), Vector3(0.75, 1.0, 0.5), Color("262d38"), 0.05) # a small desk with the machine on it
	m.look(0.2, 0.0, 1.0).box(Vector3(-3.4, 2.18, -3.25), Vector3(0.62, 0.36, 0.03), tint.lightened(0.3), 0.01)
	var hall := MeshInstance3D.new()
	hall.mesh = m.mesh(Mats.all())
	_view.add_child(hall)
	for k in 5:
		var l := SpotLight3D.new()
		l.position = Vector3(-8.0 + k * 4.0, 9.3, 0.4)
		l.light_color = Color("fff1d8") if k == 2 else tint.lightened(0.25)
		l.light_energy = 46.0 if k == 2 else 30.0
		l.spot_range = 16.0
		l.spot_angle = 15.0 if k == 2 else 20.0
		l.shadow_enabled = k == 2
		_view.add_child(l)
		_spots.append(l)
		l.add_child(_beam(l.light_color, l.spot_angle, 0.10 if k == 2 else 0.07))
	var front := OmniLight3D.new() # what the screen throws back into the rows
	front.position = Vector3(0, 5.2, -4.5)
	front.light_color = tint.lightened(0.5)
	front.light_energy = 9.0
	front.omni_range = 30.0
	front.omni_attenuation = 0.8
	_view.add_child(front)
	var who := Staff.find(w, int(g.show.speaker))
	_man = Crowd.figure(int(who.get("look", 0)), Color("20262f"))
	_man.position = Vector3(1.2, 1.0, -2.4)
	_man.scale = Vector3.ONE * 1.12
	_view.add_child(_man)
	if Persona.active(w): # the character stands beside whoever speaks
		var pm := Mold.new()
		Mask.figure(pm, w.persona, Vector3.ZERO, 1.05)
		_pal = MeshInstance3D.new()
		_pal.mesh = pm.mesh(Mats.all())
		_pal.position = Vector3(-1.5, 1.0, -2.2)
		_view.add_child(_pal)
	_people(clampf(Promo.outlook(w, g.show)[2][1] / 18.0, 0.08, 1.0))
	_paper = GPUParticles3D.new()
	var p := ParticleProcessMaterial.new()
	p.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(11, 0.4, 7)
	p.gravity = Vector3(0, -1.1, 0)
	p.initial_velocity_max = 0.8
	p.angular_velocity_min = -220.0
	p.angular_velocity_max = 220.0
	p.angle_max = 360.0
	p.turbulence_enabled = true
	p.turbulence_noise_strength = 0.6
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([tint, Color("e6c34a"), Color("3fae8e"), Color("8d79d6"), Color.WHITE])
	ramp.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75, 1.0])
	var tex := GradientTexture1D.new()
	tex.gradient = ramp
	p.color_initial_ramp = tex
	_paper.process_material = p
	var bit := QuadMesh.new()
	bit.size = Vector2(0.11, 0.17)
	var bm := StandardMaterial3D.new()
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	bm.vertex_color_use_as_albedo = true
	bm.vertex_color_is_srgb = true
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bit.material = bm
	_paper.draw_pass_1 = bit
	_paper.amount = 700
	_paper.lifetime = 9.0
	_paper.position = Vector3(0, 9.0, 2.0)
	_paper.emitting = false
	_view.add_child(_paper)

## The light that hangs in the air under a lamp.
static func _beam(c: Color, angle: float, strong: float) -> MeshInstance3D:
	var long := 11.0
	var cone := CylinderMesh.new()
	cone.top_radius = 0.12
	cone.bottom_radius = tan(deg_to_rad(angle)) * long * 0.85
	cone.height = long
	cone.cap_top = false
	cone.cap_bottom = false
	cone.radial_segments = 28
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = AIR
	m.set_shader_parameter("tint", c)
	m.set_shader_parameter("strong", strong)
	cone.material = m
	var n := MeshInstance3D.new()
	n.mesh = cone
	n.rotation.x = PI / 2.0 # a lamp shines along -z
	n.position.z = -long / 2.0
	return n

func _bars(g: Dictionary) -> Array:
	var p := Products.find(w, int(g.show.product))
	if p.is_empty():
		return []
	var out := [[p.name, clampf(Products.quality(w, p) if p.stage == "live" else 20.0, 5.0, 100.0)]]
	var others: Array = w.rivals.filter(func(r): return r.alive and r.products.has(p.segment))
	others.sort_custom(func(a, b): return Rivals.fit(a, p.segment) > Rivals.fit(b, p.segment))
	for r in others.slice(0, 3):
		out.append([r.name, clampf(Rivals.fit(r, p.segment), 5.0, 100.0)])
	return out

func _people(fill: float) -> void:
	var m := Mold.new() # somebody seen from behind
	m.look(0.9)
	m.loft([[Vector3(0, 0.44, 0), 0.20, 0.13, 0.0, 2.6], [Vector3(0, 0.70, 0), 0.205, 0.135, 0.0, 2.6], [Vector3(0, 0.90, 0), 0.245, 0.135, 0.0, 2.6], [Vector3(0, 1.00, -0.005), 0.225, 0.115, 0.0, 2.4], [Vector3(0, 1.06, -0.01), 0.12, 0.085], [Vector3(0, 1.085, -0.01), 0.07, 0.07]], Color.WHITE, 14)
	m.loft([[Vector3(0, 1.05, -0.005), 0.058, 0.062], [Vector3(0, 1.13, 0), 0.056, 0.06], [Vector3(0, 1.17, -0.01), 0.088, 0.10], [Vector3(0, 1.26, -0.015), 0.112, 0.125], [Vector3(0, 1.33, -0.01), 0.108, 0.12]], Color(0.42, 0.31, 0.25), 14)
	m.loft([[Vector3(0, 1.20, 0.022), 0.095, 0.092], [Vector3(0, 1.27, 0.016), 0.121, 0.132], [Vector3(0, 1.35, 0.006), 0.116, 0.128], [Vector3(0, 1.41, 0.0), 0.072, 0.08], [Vector3(0, 1.43, 0.0), 0.0, 0.0]], Color(0.10, 0.075, 0.06), 14)
	var a: ArrayMesh = m.mesh(Mats.all())
	var body := ArrayMesh.new()
	var arrays := a.surface_get_arrays(0)
	var uv := PackedVector2Array()
	uv.resize(arrays[Mesh.ARRAY_VERTEX].size())
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = null
	body.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var arm := Mold.new()
	arm.look(0.9)
	for s in [-1.0, 1.0]:
		arm.rod(Vector3(s * 0.27, 0.95, 0), Vector3(s * 0.36, 1.72, -0.05), 0.055, Color(0.9, 0.9, 0.9), 6)
	var b := (arm.mesh(Mats.all()) as ArrayMesh).surface_get_arrays(0)
	var up := PackedVector2Array()
	up.resize(b[Mesh.ARRAY_VERTEX].size())
	up.fill(Vector2(1, 0))
	b[Mesh.ARRAY_TEX_UV] = up
	b[Mesh.ARRAY_TEX_UV2] = null
	body.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b)
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = HALL
	for k in body.get_surface_count():
		body.surface_set_material(k, mat)
	var r := RandomNumberGenerator.new()
	r.seed = 9
	var spots := []
	for row in ROWS:
		var n := 22 + row * 2
		for k in n:
			if r.randf() < fill:
				spots.append(Vector3((k - (n - 1) / 2.0) * 0.86 + r.randf_range(-0.08, 0.08) + (row % 2) * 0.4, row * 0.16, 2.6 + row * 1.25))
	_crowd = MultiMeshInstance3D.new()
	_crowd.multimesh = MultiMesh.new()
	_crowd.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_crowd.multimesh.use_colors = true
	_crowd.multimesh.use_custom_data = true
	_crowd.multimesh.mesh = body
	_crowd.multimesh.instance_count = spots.size()
	_phones = MultiMeshInstance3D.new()
	_phones.multimesh = MultiMesh.new()
	_phones.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	var q := QuadMesh.new()
	q.size = Vector2(0.075, 0.13)
	var pm := StandardMaterial3D.new()
	pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pm.albedo_color = Color(0.95, 1.05, 1.2)
	pm.cull_mode = BaseMaterial3D.CULL_DISABLED
	q.material = pm
	_phones.multimesh.mesh = q
	_phones.multimesh.instance_count = spots.size()
	for i in spots.size():
		_crowd.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, r.randf_range(-0.15, 0.15)).scaled(Vector3.ONE * r.randf_range(0.92, 1.08)), spots[i]))
		_crowd.multimesh.set_instance_color(i, Color.from_hsv(r.randf(), 0.3, r.randf_range(0.25, 0.6)))
		_crowd.multimesh.set_instance_custom_data(i, Color(r.randf(), 0, 0, 0))
		_phones.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, spots[i] + Vector3(0.36, 1.8, -0.1)))
	_phones.multimesh.visible_instance_count = 0
	_view.add_child(_crowd)
	_view.add_child(_phones)

func _process(delta: float) -> void:
	_t += delta
	var g: Dictionary = Promo.of(w).get("stage", {})
	var want: float = g.get("mood", _mood)
	_mood = lerpf(_mood, want, 1.0 - exp(-delta * 2.2))
	for k in _crowd.multimesh.mesh.get_surface_count():
		(_crowd.multimesh.mesh.surface_get_material(k) as ShaderMaterial).set_shader_parameter("mood", _mood / 100.0)
	_phones.multimesh.visible_instance_count = int(_crowd.multimesh.instance_count * clampf((_mood - 58.0) / 60.0, 0.0, 0.7))
	var to: Array = SHOTS[_shot]
	var drift := Vector3(sin(_t * 0.17) * 0.7, sin(_t * 0.23) * 0.2, cos(_t * 0.13) * 0.5)
	_camera.position = _camera.position.lerp(to[0] + drift, 1.0 - exp(-delta * 1.4))
	_camera.look_at(to[1] + Vector3(sin(_t * 0.2) * 0.2, 0, 0))
	for k in _spots.size():
		var l: SpotLight3D = _spots[k]
		var at := Vector3(_man.position.x, 1.6, _man.position.z) if k == 2 else Vector3(sin(_t * (0.4 + k * 0.07) + k * 1.9) * 7.0, 0.5, cos(_t * 0.31 + k) * 4.0 + (2.0 if _mood > 70.0 else -3.0))
		l.look_at(at, Vector3.FORWARD if absf((at - l.position).normalized().y) > 0.98 else Vector3.UP)
	var says := maxf(0.0, sin(_t * 0.9)) * absf(sin(_t * 3.1))
	var x := 1.2 + sin(_t * 0.21) * 2.0
	var walks := clampf(absf(cos(_t * 0.21)) * 1.4 - 0.5, 0.0, 1.0)
	var s := sin(_t * 5.0) * walks
	_man.position.x = x
	if _pal != null: # it hops when the hall is loud
		_pal.position.y = 1.0 + absf(sin(_t * (2.0 + _mood / 30.0))) * (0.02 + _mood / 900.0)
		_pal.rotation.y = sin(_t * 0.7) * 0.35
	_man.rotation.y = lerp_angle(_man.rotation.y, (0.7 if cos(_t * 0.21) > 0.0 else -0.7) * walks, 1.0 - exp(-delta * 4.0))
	_arms = _arms.lerp(Vector4(0.25 + says * 0.5, 0.7 + says * 0.5, 0.45 + (1.6 if _done and _mood > 60.0 else says * 0.8), 0.9 + says * 0.4), 1.0 - exp(-delta * 7.0))
	_body = _body.lerp(Vector4(0.02, sin(_t * 0.5) * 0.3, sin(_t * 1.3) * 0.05, 0.14), 1.0 - exp(-delta * 5.0))
	_man.set_instance_shader_parameter("legs", Vector4(s * 0.4, maxf(0.0, -s) * 0.4 + 0.04, -s * 0.4, maxf(0.0, s) * 0.4 + 0.04))
	_man.set_instance_shader_parameter("arms", _arms)
	_man.set_instance_shader_parameter("body", _body)

# ---------- what is asked ----------

func _top() -> void:
	var g: Dictionary = Promo.of(w).stage
	var head := PanelContainer.new()
	head.add_theme_stylebox_override("panel", Ui.box(Color(Ui.NAV, 0.82), 10, Ui.LINE, Vector2(18, 10)))
	head.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	head.grow_horizontal = Control.GROW_DIRECTION_BOTH
	head.offset_top = 18
	_meter = Ui.col([], 4)
	_meter.custom_minimum_size.x = 420
	head.add_child(_meter)
	add_child(head)
	_foot = PanelContainer.new()
	_foot.add_theme_stylebox_override("panel", Ui.box(Color(Ui.NAV, 0.92), 12, Ui.LINE, Vector2(24, 18)))
	_foot.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_foot.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_foot.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_foot.offset_bottom = -22
	_foot.custom_minimum_size.x = minf(860.0, app.size.x - 40.0)
	add_child(_foot)

func _show_mood(mood: float, act: int) -> void:
	for c in _meter.get_children():
		c.queue_free()
	_meter.add_child(Ui.meter("The hall", T.t("{a} of {b}", {"a": mini(act + 1, Promo.ORDER.size()), "b": Promo.ORDER.size()}), mood / 100.0, Ui.score_color(mood)))

func _fill(items: Array) -> void:
	for c in _foot.get_children():
		c.queue_free()
	_foot.add_child(Ui.col(items, 10))

func _ask() -> void:
	var id := Promo.act_id(w)
	if id == "":
		_leave()
		return
	_wait = false
	_shot = id
	_screen.act = id
	_screen.t = 0.0
	var g: Dictionary = Promo.of(w).stage
	_show_mood(g.mood, int(g.act))
	var v := Promo.vars(w)
	var items := [Ui.para(Promo.ACTS[id].ask, v, 18)]
	var all := Promo.ways(w)
	_choices = []
	for k in all:
		var x: Dictionary = all[k]
		if x.why == "":
			_choices.append(k)
		var b := Ui.disabled(Ui.button(T.t(x.name, v), func(): _go(k), "main" if x.why == "" and _choices.size() == 1 else ""), x.why)
		b.custom_minimum_size.x = 390
		var side: Control
		if x.why != "":
			side = Ui.soft(x.why, {}, 13)
		elif x.text != "":
			side = Ui.soft(x.text, {}, 13)
		elif x.chance < 0.0:
			side = Ui.soft("Nothing can go wrong with this, and little can go very well.", {}, 13)
		else:
			side = Ui.meter("It could work", T.pct(x.chance), x.chance, Ui.score_color(x.chance * 100.0))
		items.append(Ui.row([b, Ui.grow(side)], 14))
	items.append(Ui.button("Let the team do the rest", _team, "link"))
	_fill(items)

func _go(way: String) -> void:
	if _wait:
		return
	var id := Promo.act_id(w)
	var g: Dictionary = Promo.of(w).stage
	var v := Promo.vars(w)
	var err := Promo.play(w, way)
	if err != "":
		Game.said.emit(T.t(err), true)
		return
	_wait = true
	var last: Dictionary = g.log[-1]
	if id == "demo" and not last.good:
		_screen.act = "none"
	_show_mood(last.mood, int(g.act) - 1)
	_mood_now(last.mood)
	if id == "end":
		_done = true
		_paper.emitting = last.mood >= 60.0
		_shot = "end"
	_fill([Ui.para(last.line, v, 19, Ui.INK if last.good else Ui.AMBER), Ui.button("Go on" if id != "end" else "Leave the stage", _ask, "main")])

func _mood_now(x: float) -> void:
	if Promo.of(w).get("stage", {}).is_empty(): # the last moment: nobody else keeps it now
		_mood = lerpf(_mood, x, 0.6)

func _team() -> void:
	while Promo.act_id(w) != "":
		if Promo.play(w, Promo.safe(w)) != "":
			break
	_leave()

func _leave() -> void:
	app.leave_stage()

func _unhandled_key_input(e: InputEvent) -> void:
	if not e is InputEventKey or not e.pressed or e.echo:
		return
	var n: int = e.keycode - KEY_1
	if _wait and e.keycode in [KEY_ENTER, KEY_SPACE, KEY_KP_ENTER]:
		_ask()
	elif not _wait and n >= 0 and n < _choices.size():
		_go(_choices[n])
	get_viewport().set_input_as_handled()

func end() -> void:
	Game.set_speed(_was_speed)
