class_name Rig
extends Node3D
## The camera: moves over the land, turns around what it looks at, and comes closer.
## W A S D or arrows (faster with Shift), the edge of the window, or the land pulled along with the
## left or middle mouse button; right button to turn, wheel to zoom, Q and E for quarter turns.
## Every movement starts and ends softly: keys and edge push a speed, and a pull glides on when let go.

const FOV := 32.0
var goal := Vector3(15, 0, 12)
var yaw := deg_to_rad(28.0)
var pitch := deg_to_rad(46.0)
var far := 34.0
var limits := Rect2(0, 0, 30, 24)
var inset := Vector2.ZERO # screen space taken by panels: left, right
var low := 0.0 # and at the lower edge
var high := 62.0 # and at the upper edge
var height := 0.0 # of the floor in view
var _height := 0.0
var camera: Camera3D
var _far := 34.0
var _yaw := deg_to_rad(28.0)
var _pitch := deg_to_rad(46.0)
var _at := Vector3(15, 0, 12)
var _inset := Vector4(0, 0, 0, 62)
var _speed := Vector2.ZERO # over the land, in metres a second
var _pulled := Vector2.ZERO # since the last frame
var pulling := false

func _init() -> void:
	camera = Camera3D.new()
	camera.fov = FOV
	camera.near = 0.3
	camera.far = 900.0
	var a := CameraAttributesPractical.new()
	a.dof_blur_far_enabled = true
	a.dof_blur_near_enabled = true
	a.dof_blur_amount = 0.06
	camera.attributes = a
	add_child(camera)

func look_at_land(c: Dictionary, now := true) -> void:
	var b := Rect2(Campus.bounds(c))
	limits = b.grow(12.0)
	var box := Rect2()
	for r in c.rooms:
		var x := Rect2(Campus.box_of(r))
		box = x if box.size == Vector2.ZERO else box.merge(x)
	for i in c.items:
		if int(i.floor) == 0 and Build.ITEMS[i.kind].get("out", false) and not i.kind.begins_with("y_") and not i.kind in ["garden", "solar", "solar_2", "solar_3", "solar_4"]:
			box = box.merge(Rect2(Vector2(i.x, i.z), Vector2(Campus.size_of(i.kind, i.rot))))
	goal = Vector3(box.get_center().x, 0, box.get_center().y)
	yaw = deg_to_rad(28.0)
	pitch = deg_to_rad(46.0)
	# far enough away that the whole building fits between the panels
	var size := Vector2(1600, 950)
	if is_inside_tree():
		size = get_viewport().get_visible_rect().size
	var free := Vector2(maxf(400.0, size.x - inset.x - inset.y), maxf(240.0, size.y - high - low)) / maxf(1.0, size.y)
	var wide := box.size.x * cos(yaw) + box.size.y * sin(yaw)
	var deep := (box.size.x * sin(yaw) + box.size.y * cos(yaw)) * sin(pitch) + 3.0
	far = clampf(maxf(wide / free.x, deep / free.y) / (2.0 * tan(deg_to_rad(FOV) / 2.0)) * (1.12 if box.size.x < 80.0 else 1.22) + 3.0, 22.0, 190.0)
	if now:
		_inset = Vector4(inset.x, inset.y, low, high)
		_height = height
		_at = goal
		_far = far
		_yaw = yaw
		_pitch = pitch

func focus(p: Vector3, distance := 0.0) -> void:
	_speed = Vector2.ZERO
	goal = Vector3(p.x, 0, p.z)
	if distance > 0.0:
		far = distance

func turn(quarter: int) -> void:
	yaw = (roundf((yaw - deg_to_rad(28.0)) / (PI / 2.0)) + quarter) * PI / 2.0 + deg_to_rad(28.0)

func drag_turn(d: Vector2) -> void:
	yaw -= d.x * 0.0055
	pitch = clampf(pitch + d.y * 0.0045, deg_to_rad(18.0), deg_to_rad(84.0))
	_yaw = yaw
	_pitch = pitch

func drag_pull(from: Vector2, to: Vector2) -> void:
	var a := ground(from)
	var b := ground(to)
	if a.is_finite() and b.is_finite():
		_pulled += (Vector2(a.x - b.x, a.z - b.z)).limit_length(far * 0.5) # near the horizon a little is a long way

func zoom(step: float, at: Vector2) -> void:
	var before := ground(at)
	var old := far
	far = clampf(far * pow(1.14, step), 6.0, 190.0)
	if before.is_finite() and step < 0.0: # closer to what the pointer is on
		goal = goal.lerp(Vector3(before.x, 0, before.z), 1.0 - far / old)
	_keep()

func _keep() -> void:
	goal.x = clampf(goal.x, limits.position.x, limits.end.x)
	goal.z = clampf(goal.z, limits.position.y, limits.end.y)

## The point of the floor in view under a point of the window; its y is not used.
func ground(p: Vector2) -> Vector3:
	var o := camera.project_ray_origin(p)
	var d := camera.project_ray_normal(p)
	if d.y > -0.01:
		return Vector3.INF
	return o + d * ((_height - o.y) / d.y)

## Moves both the view and what it is heading for, so that nothing lags behind.
func _go(by: Vector2) -> void:
	var before := goal
	goal += Vector3(by.x, 0, by.y)
	_keep()
	_at += goal - before

func step(delta: float, keys: bool, edge := Vector2.ZERO) -> void:
	var wish := edge
	if keys:
		var m := edge + Vector2(Input.get_axis("ui_left", "ui_right"), Input.get_axis("ui_up", "ui_down"))
		if Input.is_physical_key_pressed(KEY_A): m.x -= 1.0
		if Input.is_physical_key_pressed(KEY_D): m.x += 1.0
		if Input.is_physical_key_pressed(KEY_W): m.y -= 1.0
		if Input.is_physical_key_pressed(KEY_S) and not Input.is_key_pressed(KEY_CTRL): m.y += 1.0
		wish = m.limit_length() * (2.2 if Input.is_key_pressed(KEY_SHIFT) else 1.0)
	if pulling:
		_go(_pulled)
		_speed = _speed.lerp((_pulled / maxf(delta, 0.001)).limit_length(far * 4.0), 1.0 - exp(-delta * 18.0))
	else:
		_speed = _speed.lerp(wish.rotated(-_yaw) * (6.0 + far * 0.8), 1.0 - exp(-delta * (9.0 if wish != Vector2.ZERO else 5.5)))
		if _speed.length() < 0.02:
			_speed = Vector2.ZERO
		_go(_speed * delta)
	_pulled = Vector2.ZERO
	var k := 1.0 - exp(-delta * 11.0)
	_at = _at.lerp(goal, k)
	_height = lerpf(_height, height, k)
	_far = lerpf(_far, far, k)
	_yaw = lerpf(_yaw, yaw, k)
	_pitch = lerpf(_pitch, pitch, k)
	var back := Vector3(sin(_yaw) * cos(_pitch), sin(_pitch), cos(_yaw) * cos(_pitch))
	var eye := _at + Vector3(0, _height, 0)
	camera.position = eye + back * _far
	camera.look_at(eye + Vector3(0, 0.8, 0))
	# panels cover part of the picture: the middle of the free part is the middle of the view
	var size := get_viewport().get_visible_rect().size
	var tall := 2.0 * _far * tan(deg_to_rad(FOV) / 2.0)
	_inset = _inset.lerp(Vector4(inset.x, inset.y, low, high), k)
	camera.h_offset = -(_inset.x - _inset.y) / 2.0 / maxf(1.0, size.y) * tall
	camera.v_offset = -(_inset.z - _inset.w) / 2.0 / maxf(1.0, size.y) * tall
	var a: CameraAttributesPractical = camera.attributes
	a.dof_blur_far_distance = _far * 1.45 + 6.0
	a.dof_blur_far_transition = _far * 0.9 + 6.0
	a.dof_blur_near_distance = _far * 0.5
	a.dof_blur_near_transition = _far * 0.3
	camera.far = 300.0 + _far * 6.0
