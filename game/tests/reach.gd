extends Control
## Opens every page of a company and looks at every button on it: can the
## mouse reach it, and does something happen when it is pressed? What the
## player would call "it doesn't work" shows up here.
##   godot --path game res://tests/reach.tscn -- --open=<save> [--pages=a,b]

var app: App
var kept := {}
var covered := []
var dead := []
var seen := 0
var slow := [] # how long each picture took, in milliseconds
var days := 0
const MORE := ["race", "story", "stock", "startups", "pacts"]

func _ready() -> void:
	Saves.root = Game.data_dir + "/saves"
	DirAccess.make_dir_recursive_absolute(Saves.root)
	var only := []
	var file := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--open="): file = a.substr(7)
		if a.begins_with("--pages="): only = a.substr(8).split(",")
	get_window().size = Vector2i(1440, 900)
	T.use("en")
	Game.settings.sounds = false
	Game.settings.guided = true
	app = App.new()
	add_child(app)
	app.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if file != "":
		DirAccess.copy_absolute(file, Saves.root + "/reach.db")
		Game.open("reach")
	else:
		Game.start({"name": "Kestane AI", "seed": 5, "start": 2027})
	Game.settings.autosave = false
	Game.w.guide.on = false
	_quiet()
	kept = Game.w.duplicate(true)
	await _frames(6)
	var pages := []
	for g in App.NAV:
		for it in g[1]: pages.append([it[0], null])
	for x in MORE: pages.append([x, null])
	pages.append_array([["person", int(Game.w.staff[-1].id)], ["dept", "research"], ["rival", Game.w.rivals[0].id]])
	if Game.w.models: pages.append_array([["model", int(Game.w.models[-1].id)], ["talk", int(Game.w.models[-1].id)]])
	if Products.live(Game.w): pages.append(["look", int(Products.live(Game.w)[0].id)])
	var live := OS.get_cmdline_user_args().has("--live")
	for p in pages:
		if only.is_empty() or p[0] in only:
			if live: await _live(p[0], p[1])
			else: await _page(p[0], p[1])
	if live:
		slow.sort()
		print("live: %d clicks at full speed, %d were lost; pictures: middle %.1f ms, 95%% %.1f, longest %.1f; %d days went by" % [seen, dead.size(), slow[slow.size() / 2], slow[int(slow.size() * 0.95)], slow[-1], days])
	if not live: print("reach: %d buttons, %d out of reach, %d do nothing" % [seen, covered.size(), dead.size()])
	for x in covered: print("  out of reach  ", x)
	for x in dead: print("  does nothing  " if not live else "  lost click  ", x)
	get_tree().quit(1 if covered else 0) # an option that is chosen already may stay silent

func _quiet() -> void:
	var w := Game.w
	w.crisis.open = {}
	w.race.told = ""
	w.promo.told = 0
	w.promo.stage = {}
	w.arena.told = 0
	w.nature.told = 0
	w.nature.warn = {}

func _frames(n: int) -> void:
	for i in n: await get_tree().process_frame

func _all(n: Node, out: Array) -> Array:
	for c in n.get_children():
		if c is Control and not c.visible: continue
		if c is Button: out.append(c)
		_all(c, out)
	return out

func _name(b: Button) -> String:
	return b.text if b.text != "" else (b.tooltip_text if b.tooltip_text != "" else str(b.get_meta("name", "?")))

func _fresh(page: String, arg: Variant) -> void:
	Game.speed = 0
	app.close_dialog()
	app.close_finder()
	if app.tour != null: app.leave_tour(); app.close_dialog()
	if app.photo != null: app.leave_photo()
	if app.world.builder.on: app.world.builder.close()
	Game.w = kept.duplicate(true)
	Game.speed = 0
	app.ui_state = {}
	app._drafts = {}
	for t in app._toasts.get_children(): t.free()
	app.world.visit(0)
	app.go(page, arg)
	await _frames(2)

func _state() -> Array:
	var d := {}
	for k in app._drafts: d[k] = app._drafts[k].now
	return [app.screen, str(app.arg), app._overlay, hash(app.ui_state), hash(d), app._toasts.get_child_count(), hash(Game.w), app.world.builder.on, app.menu.sheet, hash(Game.settings), app.tour, app.photo, app.finder, Game.speed, app.world.place, app.world.level, app.world.heat, app.world.building.low, app.world.rig.goal if "goal" in app.world.rig else 0, DisplayServer.clipboard_get() if DisplayServer.get_name() != "headless" else ""]

func _page(page: String, arg: Variant) -> void:
	await _fresh(page, arg)
	var home: Node = app._stage if page == "campus" else app._holder
	# can the mouse get there?
	for b in _all(home, []):
		if b.disabled: continue
		var s: Node = b.get_parent()
		while s != null and not s is ScrollContainer: s = s.get_parent()
		var bar: Node = s
		while bar != null: # a list in a list: both of them roll
			if bar is ScrollContainer: bar.ensure_control_visible(b)
			bar = bar.get_parent()
		await _frames(1)
		if not is_instance_valid(b) or not b.is_visible_in_tree(): continue
		var r: Rect2 = b.get_global_rect()
		var at := r.get_center()
		var e := InputEventMouseMotion.new()
		e.position = at * get_window().content_scale_factor
		e.global_position = e.position
		Input.parse_input_event(e)
		await _frames(1)
		var over := get_viewport().gui_get_hovered_control()
		if over != b and not (over != null and b.is_ancestor_of(over)):
			covered.append("%s: '%s' at %s %s, below %s" % [page, _name(b), r.position.round(), r.size.round(), over.get_class() + " " + str(over.name) if over != null else "nothing"])
	# and does it do something?
	var n := _all(home, []).size()
	var tried := {}
	for i in n:
		var list := _all(home, [])
		if i >= list.size(): break
		var b: Button = list[i]
		if b.disabled or b is OptionButton or tried.has(_name(b)): continue
		var name_ := _name(b)
		tried[name_] = true
		seen += 1
		var before := _state()
		if b is CheckButton: b.button_pressed = not b.button_pressed
		else: b.pressed.emit()
		await _frames(1)
		if _state() == before:
			dead.append("%s: '%s'" % [page, name_])
		await _fresh(page, arg)
		home = app._stage if page == "campus" else app._holder

## While time flies: does a click with the mouse still arrive?
func _live(page: String, arg: Variant) -> void:
	await _fresh(page, arg)
	Game.set_speed(4)
	Game.settings.pace = "quick"
	var from := int(Game.w.day)
	for i in 30:
		var t := Time.get_ticks_usec()
		await get_tree().process_frame
		slow.append((Time.get_ticks_usec() - t) / 1000.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(page)
	for k in 5:
		var home: Node = app._stage if page == "campus" else app._holder
		var list := _all(home, []).filter(func(b): return not b.disabled and not b is OptionButton)
		if list.is_empty(): break
		var b: Button = list[rng.randi() % list.size()]
		var name_ := _name(b)
		var s: Node = b.get_parent()
		while s != null:
			if s is ScrollContainer: s.ensure_control_visible(b)
			s = s.get_parent()
		await _frames(2)
		if not is_instance_valid(b) or not b.is_visible_in_tree(): continue
		var got := [false]
		var here := b.get_global_rect().get_center()
		for step in 3:
			var e: InputEventMouse = InputEventMouseMotion.new() if step == 0 else InputEventMouseButton.new()
			if e is InputEventMouseButton:
				e.button_index = MOUSE_BUTTON_LEFT
				e.pressed = step == 1
			e.position = here * get_window().content_scale_factor
			e.global_position = e.position
			if step == 1:
				# whatever button is there now, as the eye sees it
				var over := get_viewport().gui_get_hovered_control()
				if over is Button: over.pressed.connect(func(): got[0] = true)
			Input.parse_input_event(e)
			await _frames(3)
		seen += 1
		if not got[0]: dead.append("%s: '%s'" % [page, name_])
		days += int(Game.w.day) - from
		await _fresh(page, arg)
		Game.set_speed(4)
		from = int(Game.w.day)
		await _frames(4)
