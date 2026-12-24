class_name Sky3
extends Node3D
## What falls from the sky, or floats in the water: rain, snow, sand and
## bubbles, always around the place the camera looks at. And lightning.

signal flashed

const KINDS := {
	"rain": {"n": 2600, "life": 1.1, "speed": 24.0, "size": Vector2(0.025, 0.75), "color": Color(0.72, 0.82, 0.95, 0.42), "tilt": 0.08, "high": 24.0},
	"storm": {"n": 4200, "life": 1.0, "speed": 29.0, "size": Vector2(0.03, 1.0), "color": Color(0.7, 0.8, 0.95, 0.5), "tilt": 0.32, "high": 26.0},
	"snow": {"n": 2600, "life": 9.0, "speed": 2.6, "size": Vector2(0.11, 0.11), "color": Color(1, 1, 1, 0.9), "tilt": 0.18, "high": 20.0},
	"sand": {"n": 900, "life": 3.0, "speed": 15.0, "size": Vector2(3.4, 1.9), "color": Color(0.86, 0.7, 0.45, 0.085), "tilt": 1.45, "high": 5.0},
	"deep": {"n": 260, "life": 9.0, "speed": -1.5, "size": Vector2(0.14, 0.14), "color": Color(0.75, 0.93, 1.0, 0.4), "tilt": 0.05, "high": 1.0},
}

var kind := ""
var flash := 0.0
var _drops := GPUParticles3D.new()
var _next := 4.0
var _rng := RandomNumberGenerator.new()

func _init() -> void:
	_drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_drops.emitting = false
	_drops.local_coords = false
	add_child(_drops)
	_rng.seed = 12

func show_kind(k: String, few := false) -> void:
	k = k if KINDS.has(k) else ""
	if k == kind:
		return
	kind = k
	_drops.emitting = k != ""
	_drops.visible = k != ""
	if k == "":
		return
	var x: Dictionary = KINDS[k]
	var p := ParticleProcessMaterial.new()
	p.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(48, 3.0 if k != "sand" else 5.0, 48)
	p.direction = Vector3(sin(x.tilt), -cos(x.tilt), 0) * signf(x.speed)
	p.spread = 3.0 if k in ["rain", "storm"] else 14.0
	p.initial_velocity_min = absf(x.speed) * 0.85
	p.initial_velocity_max = absf(x.speed) * 1.15
	p.gravity = Vector3.ZERO
	if k in ["snow", "deep"]:
		p.turbulence_enabled = true
		p.turbulence_noise_strength = 0.7
		p.turbulence_noise_scale = 4.0
	if k == "sand":
		p.scale_min = 0.6
		p.scale_max = 1.8
	var quad := QuadMesh.new()
	quad.size = x.size
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = x.color
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y if k in ["rain", "storm"] else BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.disable_receive_shadows = true
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA # nothing right in front of the lens
	m.distance_fade_min_distance = 5.0
	m.distance_fade_max_distance = 14.0
	if k in ["snow", "deep", "sand"]:
		m.albedo_texture = _soft()
	quad.material = m
	_drops.amount = maxi(60, int(x.n * (0.4 if few else 1.0)))
	_drops.lifetime = x.life
	_drops.preprocess = x.life
	_drops.process_material = p
	_drops.draw_pass_1 = quad
	_drops.visibility_aabb = AABB(Vector3(-70, -40, -70), Vector3(140, 80, 140))
	_drops.position.y = x.high

static var _spot: GradientTexture2D
static func _soft() -> GradientTexture2D:
	if _spot == null:
		_spot = GradientTexture2D.new()
		_spot.fill = GradientTexture2D.FILL_RADIAL
		_spot.fill_from = Vector2(0.5, 0.5)
		_spot.fill_to = Vector2(1.0, 0.5)
		_spot.width = 48
		_spot.height = 48
		var g := Gradient.new()
		g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.8), Color(1, 1, 1, 0)])
		g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
		_spot.gradient = g
	return _spot

func step(delta: float, at: Vector3) -> void:
	position = Vector3(at.x, 0, at.z)
	flash = maxf(0.0, flash - delta * 3.2)
	if kind != "storm":
		return
	_next -= delta
	if _next <= 0.0:
		_next = _rng.randf_range(5.0, 17.0)
		flash = 1.0
		flashed.emit()
