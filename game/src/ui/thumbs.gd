class_name Thumbs
extends Node
## Small pictures of the furniture for the building menu, taken from the 3D parts themselves.

signal ready_all

static var pictures := {} # kind -> Texture2D
var _wait := []
var _view: SubViewport
var _thing: MeshInstance3D
var _camera: Camera3D
var _busy := false

func ask(kinds: Array) -> void:
	if DisplayServer.get_name() == "headless":
		return
	for k in kinds:
		if not pictures.has(k) and not _wait.has(k):
			_wait.append(k)
	if _wait and not _busy:
		_work()

func _make() -> void:
	_view = SubViewport.new()
	_view.size = Vector2i(208, 144)
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	_thing = MeshInstance3D.new()
	_view.add_child(_thing)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 32, 0)
	sun.light_energy = 1.25
	_view.add_child(sun)
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("d5deea")
	e.ambient_light_energy = 0.75
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	_camera = Camera3D.new()
	_camera.fov = 24.0
	_camera.environment = e
	_view.add_child(_camera)

func _work() -> void:
	_busy = true
	if _view == null:
		_make()
	while _wait:
		var k: String = _wait.pop_front()
		_thing.mesh = Kit.item(k, 0)
		var b := _thing.mesh.get_aabb()
		var mid := b.get_center()
		var far := b.size.length() / 2.0 / sin(deg_to_rad(12.0)) * 0.86
		_camera.position = mid + Vector3(0.55, 0.52, 0.85).normalized() * far
		_camera.look_at(mid)
		_view.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		if not is_inside_tree():
			return
		pictures[k] = ImageTexture.create_from_image(_view.get_texture().get_image())
	_busy = false
	ready_all.emit()
