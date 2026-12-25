extends Control
## Pictures of the 3D world from the same places every time, to compare how it
## looks before and after a change. --shots=<folder> --open=<save>
## --only=near,far,... --quality=high|medium|low

var shots := ""
var win := Vector2i(1440, 860)
var only: PackedStringArray = []
var app: App
var view: WorldView

func _ready() -> void:
	var from := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="): shots = a.substr(8)
		if a.begins_with("--open="): from = a.substr(7)
		if a.begins_with("--only="): only = a.substr(7).split(",")
		if a.begins_with("--quality="): Game.settings.graphics = a.substr(10)
		if a.begins_with("--size="): win = Vector2i(int(a.substr(7).split("x")[0]), int(a.substr(7).split("x")[1]))
	OS.low_processor_usage_mode = false
	Game.settings.sounds = false
	Game.settings.edge = false
	Game.settings.autosave = false
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = win
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	app = load("res://src/ui/main.tscn").instantiate()
	add_child(app)
	app.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	DirAccess.make_dir_recursive_absolute(Saves.root)
	DirAccess.copy_absolute(from, Saves.root + "/opened.db")
	var w: Dictionary = Saves.read("opened").w
	if w.has("race"): w.race.told = ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--season="): # the next clear day of that time of the year
			while Energy.season(w.co.region, int(w.day)) != a.substr(9) or Energy.weather(w.co.region, int(w.day)) != "clear":
				w.day += 1
	Game.w = w
	Game.slot = "gallery"
	Game._begin()
	app.go("campus")
	view = app.world
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	for i in 5: await get_tree().process_frame
	view.photo = true # the hour stays as it is set
	for n in app.get_children(): # only the world, no panels
		if n is Control: n.visible = false
	view.show_names(false)
	view.rig.inset = Vector2.ZERO
	view.rig.low = 0.0
	view.rig.high = 0.0
	Game.speed = 1
	var c: Dictionary = view.shown()
	var box := Rect2()
	for r in c.rooms:
		if int(r.floor) == 0:
			var x := Rect2(Campus.box_of(r))
			box = x if box.size == Vector2.ZERO else box.merge(x)
	var mid := Vector3(box.get_center().x, 0, box.get_center().y)
	view.rig.look_at_land(c)
	if "time" in only: # how long a new season or a new building takes
		for q in ["autumn", "winter", "spring", "summer", "autumn"]:
			view.around.show_sky("clear", q, false)
			var t := Time.get_ticks_usec()
			view.around.show_land(c)
			var a := Time.get_ticks_usec()
			await get_tree().process_frame
			await get_tree().process_frame
			print("%s: land %.1f ms, two pictures %.1f ms" % [q, (a - t) / 1000.0, (Time.get_ticks_usec() - a) / 1000.0])
		var t := Time.get_ticks_usec()
		view.building._made.clear()
		view.building.refresh()
		print("building %.1f ms" % ((Time.get_ticks_usec() - t) / 1000.0))
	await _at("far", 11.0, mid, view.rig.far, 28.0, 46.0)
	await _at("street", 10.0, Vector3(mid.x, 0, box.end.y + 6.0), 34.0, 18.0, 20.0)
	await _at("horizon", 14.0, Vector3(mid.x + 14.0, 0, box.end.y + 14.0), 26.0, 75.0, 9.0)
	await _at("corner", 14.0, Vector3(box.end.x - 6.0, 0, box.end.y + 5.0), 26.0, 50.0, 16.0)
	await _at("evening", 18.6, mid, view.rig.far * 0.8, 40.0, 34.0)
	await _at("night", 22.0, mid, view.rig.far * 0.75, 28.0, 40.0)
	await _at("street-night", 21.5, Vector3(mid.x, 0, box.end.y + 9.0), 40.0, 200.0, 16.0)
	view.set_level(9)
	await _at("roof", 15.0, mid, view.rig.far * 0.95, 30.0, 34.0)
	await _at("skyline", 16.5, mid, 60.0, 200.0, 18.0)
	view.set_level(0)
	for k in ["office", "server", "meeting", "break", "lab", "exec", "hall"]:
		for r in c.rooms:
			if r.kind == k:
				view.set_level(int(r.floor))
				var at := Rect2(Campus.box_of(r)).get_center()
				await _at("room-" + k, 11.5, Vector3(at.x, 0, at.y), 12.0, 32.0, 38.0)
				break
	view.set_level(0)
	for id in view.crowd.people:
		var p: Dictionary = view.crowd.people[id]
		if p.node.visible and Paths.floor_of(p.at) == 0 and p.pose == "type":
			await _at("person", 11.0, p.node.position, 6.0, rad_to_deg(p.yaw) + 30.0, 24.0)
			break
	for id in view.crowd.people:
		var p: Dictionary = view.crowd.people[id]
		if p.node.visible and Paths.floor_of(p.at) == 0 and p.pose != "type":
			await _at("standing", 11.0, p.node.position, 6.0, rad_to_deg(p.yaw) - 20.0, 16.0)
			break
	if "people" in only or "faces" in only or "faces2" in only or only.is_empty():
		await _people()
	await _things(c)
	for k in ["snow", "rain"]:
		if only.is_empty() or k in only:
			view.around.white = k == "snow"
			view.around.show_sky(k, "winter" if k == "snow" else "autumn", k == "snow")
			view.around.show_land(c)
			for i in 60: await get_tree().process_frame
			await _at(k, 12.0, mid, view.rig.far * 0.8, 28.0, 38.0)
	get_tree().quit()

func _at(name: String, hour: float, at: Vector3, far: float, yaw: float, pitch: float) -> void:
	if only.size() > 0 and not name in only:
		return
	var rig := view.rig
	view.hour = hour
	rig.goal = at
	rig._at = at
	rig.far = far
	rig._far = far
	rig.yaw = deg_to_rad(yaw)
	rig._yaw = rig.yaw
	rig.pitch = deg_to_rad(pitch)
	rig._pitch = rig.pitch
	for i in 50: await get_tree().process_frame
	view.hour = hour
	rig.goal = at
	var card := 0.0
	var main := 0.0
	for i in 20:
		await get_tree().process_frame
		card += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()) / 20.0
		main += RenderingServer.viewport_get_measured_render_time_cpu(get_viewport().get_viewport_rid()) / 20.0
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [shots, name])
	print("%-14s card %5.1f ms, processor %4.1f ms, %d draws, %d k triangles" % [name, card, main, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000])

## A row of people, seen from close by.
func _people() -> void:
	view.crowd.visible = false
	var at := Vector3(view.rig.limits.position.x + 14.0, 0.05, view.rig.limits.end.y - 9.0)
	var row := []
	for k in 9:
		var n := Crowd.figure(5 + k * 3, Color(Crowd.SHIRTS.values()[k]))
		n.position = at + Vector3((k - 4) * 0.62, 0, 0)
		if k == 4:
			n.set_instance_shader_parameter("legs", Vector4(0.45, 0.1, -0.4, 0.7))
		n.set_instance_shader_parameter("arms", Vector4(0.12, 0.35, 0.12, 0.35) if k != 6 else Vector4(0.5, 0.9, 1.1, 1.35))
		n.set_instance_shader_parameter("body", Vector4(0.02, 0.0, 0.0, 0.1))
		view.add_child(n)
		row.append(n)
	await _at("people", 11.0, at + Vector3(0, 0, 0), 9.0, 12.0, 14.0)
	await _at("faces", 11.0, at + Vector3(-1.2, 0.45, 0), 3.4, 8.0, 12.0)
	await _at("faces2", 11.0, at + Vector3(1.3, 0.75, 0), 2.6, 8.0, 10.0)
	for n in row: n.queue_free()
	view.crowd.visible = true

## Every piece that can be bought, in rows on the lawn: things0, things1 ...
func _things(c: Dictionary) -> void:
	var kinds := Build.ITEMS.keys().filter(func(k): return not k in ["stairs", "lift"])
	var b := Rect2(Campus.bounds(c))
	var from := Vector3(b.end.x + 30.0, 0.0, b.position.y + 20.0)
	view.rig.limits = view.rig.limits.grow(200.0)
	for page in ceili(kinds.size() / 20.0):
		if only.size() > 0 and not "things%d" % page in only and not "things" in only:
			continue
		var row := []
		for i in mini(20, kinds.size() - page * 20):
			var n := MeshInstance3D.new()
			n.mesh = Kit.item(kinds[page * 20 + i], 0)
			n.position = from + Vector3((i % 5) * 4.4, 0.02, (i / 5) * 4.4)
			view.add_child(n)
			row.append(n)
		var keep := only
		only = []
		await _at("things%d" % page, 11.0, from + Vector3(8.8, 0, 6.6), 31.0, 20.0, 36.0)
		only = keep
		for n in row: n.queue_free()
