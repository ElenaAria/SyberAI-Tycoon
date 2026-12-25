extends Control
## Presses anything that can be pressed, in any order, and moves the mouse over
## the building with every tool. A script error that the editor only reports can
## close the built game, so one is enough to fail.
##   --open=<save> --seed=<n> --seconds=<n> --lang=<code>

class Ear extends Logger:
	var heard: Array = []
	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor: bool, type: int, traces: Array[ScriptBacktrace]) -> void:
		if type != Logger.ERROR_TYPE_SCRIPT and not file.ends_with(".gd"):
			return
		var where := "%s:%d in %s" % [file, line, function]
		for t in traces:
			for i in mini(t.get_frame_count(), 5):
				where += "\n      %s:%d %s" % [t.get_frame_file(i), t.get_frame_line(i), t.get_frame_function(i)]
		heard.append([rationale if rationale != "" else code, where])

var app: App
var ear := Ear.new()
var rng := RandomNumberGenerator.new()
var past: Array = [] # the last things done
var file := ""
var found := {} # place: times

func _ready() -> void:
	var seconds := 45.0
	rng.seed = 1
	T.use("en")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--open="): file = a.substr(7)
		if a.begins_with("--seed="): rng.seed = int(a.substr(7))
		if a.begins_with("--seconds="): seconds = float(a.substr(10))
		if a.begins_with("--lang="): T.use(a.substr(7)); Game.settings.lang = a.substr(7)
	Game.settings.sounds = false
	Game.settings.edge = false
	Game.settings.guided = true
	get_window().size = Vector2i(1440, 860)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	app = load("res://src/ui/main.tscn").instantiate()
	add_child(app)
	app.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	OS.add_logger(ear)
	await _load()
	await _traps()
	var steps := 0
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until:
		if Game.w.is_empty():
			await _load()
		_step()
		steps += 1
		await get_tree().process_frame
		if steps % 3 == 0:
			await get_tree().process_frame
		_listen()
	print("monkey: %d steps, %d kinds of errors" % [steps, found.size()])
	for k in found:
		print("  %d × %s" % [found[k], k])
	OS.remove_logger(ear)
	get_tree().quit(1 if found else 0)

func _load() -> void:
	DirAccess.make_dir_recursive_absolute(Saves.root)
	if file != "":
		DirAccess.copy_absolute(file, Saves.root + "/monkey.db")
		Game.open("monkey")
	else:
		var w := World.create({"name": "Kestane AI", "founder": "Deniz Aksoy", "seed": 5, "mark": 0, "color": "257de0", "start": 2027, "alone": false, "focus": "data"})
		Game.w = w
		Game.slot = "monkey"
		Game._begin()
	for i in 4:
		await get_tree().process_frame

## Ways in which the game once broke, walked again on purpose.
func _traps() -> void:
	# 0.13.2: the energy page opened the shelf of furniture with nothing in the hand
	app.visit(0)
	app.start_building()
	var b: Builder = app.world.builder
	for x in [["item", ""], ["room", ""], ["hole", ""], ["print", ""], ["print", "99"], ["item", "gone"], ["looks", ""]]:
		b.choose(x[0], x[1])
		_did("%s with '%s' in the hand" % x)
		for i in 6:
			_mouse()
			_key()
			await get_tree().process_frame
			if not b.on:
				app.start_building()
		_listen()
	b.close()
	app.redraw()
	await get_tree().process_frame
	# an evening on the stage, with everything that can be pressed there
	for k in 3:
		var p: Array = Products.live(Game.w)
		if p.is_empty():
			break
		Game.w.promo.show = {}
		Promo._curtain(Game.w, {"product": int(p[0].id), "venue": "hall", "claim": "honest", "speaker": int(Game.w.staff[0].id), "work": 20.0, "work_done": 9.0, "day": 0, "date": 0})
		app.take_stage()
		for i in 14:
			if app.podium == null: break
			var all := []
			_controls(app.podium, all)
			var able: Array = all.filter(func(c): return c is Button)
			if able:
				var one: Button = able[rng.randi() % able.size()]
				_did("on the stage: " + one.text.left(40))
				one.pressed.emit()
			for q in 3: await get_tree().process_frame
			_listen()
		app.leave_stage()
	Game.w.promo.stage = {}
	# somebody else's building, the own home, the cupboard of cables, water and an earthquake
	for r in Game.w.rivals.filter(func(x): return x.alive).slice(0, 2):
		Game.w.visits.last = {}
		app.take_tour(r.id)
		for i in 26:
			if app.tour == null: break
			await _press_any(app.tour, "at %s: " % r.name)
			_mouse()
		app.leave_tour()
		app.close_dialog()
	app.visit(Abode.HERE)
	app.start_building()
	for k in Build.ITEMS:
		if Build.ITEMS[k].get("at", "") == "home":
			app.world.builder.choose("item", k)
			for i in 3: _mouse()
			await get_tree().process_frame
	_listen()
	app.world.builder.close()
	app.visit(0)
	if Game.w.deployments:
		if Hosting.outage(Game.w, int(Game.w.deployments[0].id)).is_empty():
			Hosting._fail(Game.w, Game.w.deployments[0])
		Patch.open(app, Game.w, "service", int(Game.w.outages[-1].id), "Test")
		for i in 30:
			_mouse()
			if i % 3 == 0: await get_tree().process_frame
		app.close_dialog()
	for kind in ["flood", "quake"]:
		Nature.strike(Game.w, kind, 0.9)
		_did("the earth: " + kind)
		app.go("campus")
		app.world.sync(Game.w)
		for i in 12: await get_tree().process_frame
		app.close_dialog()
		_listen()

func _listen() -> void:
	if ear.heard.is_empty():
		return
	for h in ear.heard:
		var k: String = "%s\n    %s" % h
		if not found.has(k):
			print("ERROR FOUND %s\n    after: %s" % [k, " > ".join(past.slice(-7))])
		found[k] = int(found.get(k, 0)) + 1
	ear.heard.clear()

func _did(what: String) -> void:
	past.append(what)
	if past.size() > 12:
		past.pop_front()

func _step() -> void:
	if Game.w.is_empty():
		return
	var building: bool = app.world.builder.on
	var x := rng.randf()
	if building and x < 0.55 or not building and x < 0.12:
		_mouse()
	elif building and x < 0.63:
		_key()
	elif x < 0.72:
		_press()
	elif x < 0.82:
		_choose()
	elif x < 0.92 and not building:
		var group: Array = App.NAV[rng.randi() % App.NAV.size()][1]
		var to: String = group[rng.randi() % group.size()][0]
		_did("page " + to)
		app.go(to)
	elif x < 0.95 and not building:
		_did("a few days")
		for i in rng.randi_range(1, 12):
			World.tick(Game.w)
		Game.changed.emit()
	else:
		_write()

func _controls(n: Node, out: Array) -> void:
	if n is Control and not n.is_visible_in_tree():
		return
	if n is BaseButton and not n.disabled or n is LineEdit or n is SpinBox or n is Slider:
		out.append(n)
	for c in n.get_children():
		_controls(c, out)

func _any(kind: Callable) -> Control:
	var all := []
	_controls(app, all)
	all = all.filter(kind)
	return all[rng.randi() % all.size()] if all else null

func _press() -> void:
	var b := _any(func(c): return c is BaseButton and not c is OptionButton) as BaseButton
	if b == null:
		return
	var name: String = b.text if b is Button else b.tooltip_text
	if name in [T.t("Quit"), T.t("Leave"), T.t("Leave the game")]:
		return
	_did("press '%s' on %s" % [name.left(40), app.screen])
	if b.toggle_mode:
		b.button_pressed = not b.button_pressed
	else:
		b.pressed.emit()

func _choose() -> void:
	var o := _any(func(c): return c is OptionButton) as OptionButton
	if o == null or o.item_count == 0:
		return
	var i := rng.randi() % o.item_count
	_did("choose '%s' on %s" % [o.get_item_text(i).left(40), app.screen])
	o.select(i)
	o.item_selected.emit(i)

func _write() -> void:
	var l := _any(func(c): return c is LineEdit) as LineEdit
	if l == null:
		return
	var text: String = ["", "0", "-5", "abc", "99999999999", "Kestane", "=x", "1.5", "ğüşiöç"][rng.randi() % 9]
	_did("write '%s' on %s" % [text, app.screen])
	l.text = text
	l.text_changed.emit(text)
	if rng.randf() < 0.5:
		l.text_submitted.emit(text)

func _at() -> Vector2:
	return Vector2(rng.randf_range(0.0, size.x), rng.randf_range(0.0, size.y))

func _mouse() -> void:
	if app.screen != "campus":
		app.go("campus")
		return
	if not app.world.builder.on and rng.randf() < 0.25:
		_did("start building")
		app.start_building()
		return
	var p := _at()
	var m := InputEventMouseMotion.new()
	m.position = p
	app.world._unhandled_input(m)
	var which: int = [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_LEFT, MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN][rng.randi() % 7]
	_did("mouse %d with %s '%s'" % [which, app.world.builder.tool, app.world.builder.option])
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = which
		e.pressed = down
		e.position = p if down else _at()
		if not down:
			m.position = e.position
			app.world._unhandled_input(m)
		app.world._unhandled_input(e)
		app.world._input(e)

func _key() -> void:
	var e := InputEventKey.new()
	e.keycode = [KEY_R, KEY_DELETE, KEY_ESCAPE, KEY_Z, KEY_Y, KEY_PAGEUP, KEY_PAGEDOWN, KEY_Q, KEY_E, KEY_HOME][rng.randi() % 10]
	e.ctrl_pressed = e.keycode in [KEY_Z, KEY_Y]
	e.pressed = true
	_did("key %s with %s '%s'" % [OS.get_keycode_string(e.keycode), app.world.builder.tool, app.world.builder.option])
	app.world._unhandled_input(e)

## Presses something in a part of the window.
func _press_any(where: Node, what: String) -> void:
	var all := []
	_controls(where, all)
	var able: Array = all.filter(func(c): return c is Button and not c.disabled)
	if able:
		var one: Button = able[rng.randi() % able.size()]
		_did(what + one.text.left(40))
		one.pressed.emit()
	for q in 3: await get_tree().process_frame
	_listen()
