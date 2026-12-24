class_name Photo
extends Control
## The camera: everything else steps aside. Time of day, weather and blur can
## be chosen, the picture is saved in the player's own folder of pictures, and
## the building can be watched while it grows, from the first day to today.

var app: App
var _was_speed := 0
var _bar: PanelContainer
var _note: Label
var _film := {}
var _date: Label
var _kept := {}

func _init(app_: App) -> void:
	app = app_
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _ready() -> void:
	_was_speed = Game.speed
	Game.speed = 0
	var v := app.world
	v.photo = true
	_kept = {"hour": v.hour, "inset": v.rig.inset, "low": v.rig.low, "high": v.rig.high, "level": v.level, "weather": v.around.weather}
	v.hour = v.hour_here()
	v.choose("", 0)
	v.rig.inset = Vector2.ZERO
	v.rig.low = 0.0
	v.rig.high = 0.0
	_date = Ui.text("", {}, 30, Color.WHITE, Ui.head)
	_date.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_date.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_date.offset_top = 26
	_date.add_theme_constant_override("outline_size", 10)
	_date.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.55))
	add_child(_date)
	_build()

func _build() -> void:
	if _bar:
		_bar.queue_free()
	_bar = PanelContainer.new()
	_bar.add_theme_stylebox_override("panel", Ui.box(Color(Ui.NAV, 0.9), 12, Ui.LINE, Vector2(18, 12)))
	_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_bar.offset_bottom = -18
	var v := app.world
	var blur: CameraAttributesPractical = v.rig.camera.attributes
	var kinds := {"clear": "Sunny", "cloud": "Cloudy", "rain": "Rain", "storm": "Storm", "snow": "Snow"}
	var day := Ui.field("Time of day", Ui.slider(v.hour / 24.0, func(x): v.hour = x * 23.99, func(x): return "%02d:%02d" % [int(x * 23.99), int(fmod(x * 23.99, 1.0) * 60.0)], 1.0))
	day.custom_minimum_size.x = 210
	var haze := Ui.field("Blur in the distance", Ui.slider(blur.dof_blur_amount / 0.2, func(x): blur.dof_blur_amount = x * 0.2))
	haze.custom_minimum_size.x = 190
	var sky := Ui.field("Weather", Ui.pick(kinds, _kept.weather if kinds.has(_kept.weather) else "clear", func(k): v.around.show_sky(k, v.around.season, k == "snow", Game.settings.graphics == "low")))
	sky.custom_minimum_size.x = 150
	_note = Ui.text("F or Esc: back to work", {}, 13, Ui.SOFT)
	var film := Ui.disabled(Ui.button("Watch it grow", func(): play(), ""), "" if Game.w.get("album", []).size() > 1 else "There is only one picture of the building so far. Come back in a few months.")
	_bar.add_child(Ui.col([Ui.row([day, sky, haze, Ui.button("Roof", func(): v.set_level(v.highest() + 1 if not v.on_roof() else 0)), film, Ui.button("Take the picture", func(): shoot(), "main"), Ui.button("Back", app.leave_photo)], 14), _note], 6))
	add_child(_bar)

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and app != null and is_instance_valid(app) and is_instance_valid(app.world):
		app.world.photo = false

func leave() -> void:
	var v := app.world
	_stop_film()
	v.photo = false
	v.hour = _kept.hour
	v.rig.inset = _kept.inset
	v.rig.low = _kept.low
	v.rig.high = _kept.high
	v.rig.camera.attributes.dof_blur_amount = 0.06
	v.set_level(mini(int(_kept.level), v.highest()))
	v.refresh_sky()
	Game.set_speed(_was_speed)

static func folder() -> String:
	var dir := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	return (dir if dir != "" else OS.get_user_data_dir()) + "/SyberAI Tycoon"

func shoot(to := "") -> String:
	visible = false
	app.world.show_names(false)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	visible = true
	app.world.show_names(true)
	var dir := folder() if to == "" else to
	DirAccess.make_dir_recursive_absolute(dir)
	var name := "%s %s.png" % [Game.w.co.name.validate_filename(), Time.get_datetime_string_from_system().replace(":", "-").replace("T", " ")]
	var err := img.save_png(dir + "/" + name)
	_note.text = T.t("Saved: {file}", {"file": dir + "/" + name}) if err == OK else T.t("The picture couldn't be saved.")
	return dir + "/" + name if err == OK else ""

# ---------- the film ----------

func play() -> void:
	_stop_film()
	var list: Array = Game.w.album.duplicate()
	if list.is_empty() or int(list[-1].look) != Album.look(Game.w.campus):
		list.append({"day": int(Game.w.day), "look": 0, "plan": Album.pack(Game.w.campus), "people": Game.w.staff.size()})
	_film = {"list": list, "at": -1, "left": 0.0}
	app.world.crowd.visible = false
	app.world.walkers.visible = false
	app.world.traffic.visible = false
	app.world.rig.pitch = clampf(app.world.rig.pitch, deg_to_rad(40.0), deg_to_rad(60.0)) # above the neighbours
	_bar.visible = false

func playing() -> bool:
	return not _film.is_empty()

func _stop_film() -> void:
	if _film.is_empty():
		return
	_film = {}
	_date.text = ""
	app.world.crowd.visible = true
	app.world.walkers.visible = true
	app.world.traffic.visible = true
	_bar.visible = true
	app.world.again()

func _process(delta: float) -> void:
	if _film.is_empty():
		return
	app.world.rig.yaw += delta * 0.10
	_film.left -= delta
	if _film.left > 0.0:
		return
	_film.at += 1
	if _film.at >= _film.list.size():
		_stop_film()
		return
	var x: Dictionary = _film.list[_film.at]
	_film.left = clampf(26.0 / _film.list.size(), 0.45, 1.6) if _film.at < _film.list.size() - 1 else 3.5
	var c := Album.plan(x)
	if c.is_empty():
		_film.left = 0.0
		return
	app.world.show_past(c)
	_date.text = T.t("{date}: {n} people", {"date": T.day(int(x.day)), "n": int(x.people)})
