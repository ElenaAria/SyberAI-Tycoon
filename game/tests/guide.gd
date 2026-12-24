extends Control
## Goes through the tutorial like somebody who knows nothing about the game:
## it only ever clicks on what glows, with a real mouse. Whatever step can't
## be finished that way is a fault of the tutorial.

const OWN := 7 # the device number of this test's own mouse
var app: App
var failed := 0
var shots := ""
var win := Vector2i(1440, 860)
var zoom := 1.0
var lang := "en"

func ok(cond: bool, what: String) -> void:
	print("  ok    " if cond else "  FAIL  ", what)
	if not cond:
		failed += 1
		if shots != "": get_viewport().get_texture().get_image().save_png("%s/guide-fail-%d.png" % [shots, failed])

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="): shots = a.substr(8)
		if a.begins_with("--scale="): zoom = float(a.substr(8))
		if a.begins_with("--lang="): lang = a.substr(7)
		if a.begins_with("--size="): win = Vector2i(int(a.substr(7).split("x")[0]), int(a.substr(7).split("x")[1]))
	OS.low_processor_usage_mode = false
	T.use(lang)
	Game.settings.lang = lang
	Game.settings.sounds = false
	Game.settings.edge = false # the real mouse may lie anywhere
	Game.settings["guided"] = false
	Game.settings.pace = "quick"
	Game.settings.scale = zoom
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = win
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	app = load("res://src/ui/main.tscn").instantiate()
	add_child(app)
	app.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await _frames(6)
	await _press("Found a company")
	await _shot("guide-0-new")
	await _press("Open the doors")
	await _frames(20)
	var w := Game.w
	var g := Guide.state(w)
	ok(g.on and app.guide.strip.visible, "a first company starts with the tutorial")
	var order := []
	var start := Time.get_ticks_msec()
	while g.on and int(g.step) < Guide.STEPS.size() and failed == 0:
		var id: String = Guide.STEPS[int(g.step)].id
		await _frames(12)
		if shots != "": await _frames(75) # until the praise for the last step is gone
		await _shot("guide-%02d-%s" % [int(g.step) + 1, id])
		var cash: float = w.fin.cash
		var done := await _follow(id)
		ok(done, "%s: %d clicks on what glows, day %d, %s" % [id, _clicks, int(w.day), T.money(w.fin.cash)])
		order.append(id)
		if cash < 0.0: ok(false, "the company runs out of money")
	ok(order == Guide.STEPS.map(func(s): return s.id), "every step in its order: %s" % [order])
	ok(Products.mrr(w) > 0.0 and w.co.over == "" and Fin.runway(w) > 4.0, "customers pay, and the company lives: %s in cash, runway %.1f months" % [T.money(w.fin.cash), Fin.runway(w)])
	ok(Game.settings.guided, "the next company starts without it")
	print("  took %d s, %d game days" % [(Time.get_ticks_msec() - start) / 1000, int(w.day)])
	# tips, each once
	w.outages.append({"id": 1, "dep": 0, "name": "Kivi", "cause": "disk", "day": w.day, "share": 0.5, "left": 9.0, "lost": 0.0, "state": "open", "tried": [], "ended": 0, "fix": ""})
	await _frames(30)
	ok(app.guide._shown == "tip-outage", "a tip comes when a service is down: " + app.guide._shown)
	await _shot("guide-tip")
	await _press("Show me")
	await _frames(20)
	ok(app.screen == "hosting", "it shows the way")
	await _press("Got it")
	await _frames(20)
	ok(g.seen.has("outage") and app.guide._shown != "tip-outage", "and comes only once")
	for t in Guide.TIPS:
		if not g.seen.has(t.id): g.seen.append(t.id)
	await _frames(30)
	ok(not app.guide.strip.visible, "without a tip the strip is gone")
	# saved with the company
	Game.save()
	ok(Saves.read(Game.slot).w.guide == w.guide, "what was learned is saved")
	# once more, and ended by hand
	Guide.begin(w)
	app.go("campus")
	await _frames(30)
	ok(app.guide.step() in ["look", "person"], "it can be started again: " + app.guide.step())
	# somebody who leaves the path is led back to it
	g = Guide.state(w)
	g.step = Guide.index("plant")
	await _frames(20)
	ok(app.guide.step() == "build", "without the plan open, back to the button that opens it: " + app.guide.step())
	app.start_building()
	await _frames(110)
	ok(app.guide.step() == "plant", "then on to the furniture: " + app.guide.step())
	app.world.builder.choose("item", "plant")
	app.leave_building()
	await _frames(20)
	ok(app.guide.step() == "build", "whoever gives the plan up can begin it again: " + app.guide.step())
	await _press("Skip")
	await _frames(20)
	ok(not app.guide.step() in ["build", "plant", "order"], "whoever skips it skips what belongs to it: " + app.guide.step())
	g.step = Guide.index("vacancy")
	await _frames(20)
	await _press("Skip")
	await _frames(20)
	ok(app.guide.step() == "hire", "other steps can be skipped: " + app.guide.step())
	# everything can be skipped, from the first step to the last
	Guide.begin(w)
	var asked := 0
	while Guide.state(w).step < Guide.STEPS.size() and asked < 160:
		var now := app.guide.step()
		if now == "end": await _press("Finish")
		elif app.guide._cheer <= 0.0 and app.guide._shown.begins_with(now): await _press("Skip")
		await _frames(10)
		asked += 1
	ok(int(Guide.state(w).step) == Guide.STEPS.size(), "somebody in a hurry gets through as well, last at: %s" % app.guide.step())
	Guide.begin(w)
	await _frames(100)
	await _press("End the tutorial")
	await _frames(20)
	ok(not g.on or not Guide.state(w).on, "and ended at any time")
	ok(not app.guide.strip.visible, "the strip goes at once")
	print("every step worked" if failed == 0 else "%d steps failed" % failed)
	get_tree().quit(1 if failed else 0)

var _clicks := 0

## Clicks on the glowing thing until the step is over.
func _follow(id: String) -> bool:
	var w := Game.w
	var at := Guide.index(id)
	_clicks = 0
	var since := Time.get_ticks_msec()
	while Time.get_ticks_msec() - since < 25000:
		if int(Guide.state(w).step) != at:
			await _frames(4)
			return int(Guide.state(w).step) == at + 1
		if id == "look": # the only step without a thing to click
			var mid := Vector2(win) / zoom_now() * Vector2(0.6, 0.6)
			await _mouse(mid)
			await _button(mid, MOUSE_BUTTON_RIGHT, true)
			for k in 6: await _mouse(mid + Vector2(16 * k, 0), MOUSE_BUTTON_MASK_RIGHT)
			await _button(mid + Vector2(80, 0), MOUSE_BUTTON_RIGHT, false)
			for k in 3:
				await _button(mid, MOUSE_BUTTON_WHEEL_UP, true)
				await _button(mid, MOUSE_BUTTON_WHEEL_UP, false)
			await _frames(20)
			continue
		if id == "end":
			await _frames(60) # the last step's praise fades first
			await _press("Finish")
			await _frames(10)
			continue
		if id in ["wait", "live"] and Game.speed == 4: # time passes faster than the player waits
			for k in 6: Game.step()
			for o in w.outages: if o.state == "open": Hosting.fix(w, int(o.id), "cloud")
			await _frames(1)
			continue
		var r := app.guide.glow()
		if r.has_area() and _clicks < 40:
			var p := r.get_center()
			await _mouse(p)
			await _button(p, MOUSE_BUTTON_LEFT, true)
			await _button(p, MOUSE_BUTTON_LEFT, false)
			_clicks += 1
		await _frames(14)
	return false

func zoom_now() -> float:
	return get_window().content_scale_factor

func _input(e: InputEvent) -> void: # the real mouse must not disturb a click
	if e is InputEventMouse and e.device != OWN:
		get_viewport().set_input_as_handled()

func _mouse(p: Vector2, held := 0) -> void:
	var e := InputEventMouseMotion.new()
	e.device = OWN
	e.position = p * zoom_now()
	e.global_position = e.position
	e.relative = Vector2(16, 0) if held else Vector2.ZERO
	e.button_mask = held
	Input.parse_input_event(e)
	await _frames(2)

func _button(p: Vector2, which: MouseButton, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.device = OWN
	e.button_index = which
	e.pressed = down
	e.position = p * zoom_now()
	e.global_position = e.position
	Input.parse_input_event(e)
	await _frames(2)

func _press(text: String) -> void:
	for n in _all(app._overlay if app._overlay != null else app, []):
		if n is Button and n.text == T.t(text) and not n.disabled:
			var roll: Node = n.get_parent()
			while roll != null and not roll is ScrollContainer: roll = roll.get_parent()
			if roll:
				roll.ensure_control_visible(n)
				await _frames(2)
			var p: Vector2 = n.get_global_rect().get_center()
			for t in app._toasts.get_children(): t.free()
			await _mouse(p)
			await _button(p, MOUSE_BUTTON_LEFT, true)
			await _button(p, MOUSE_BUTTON_LEFT, false)
			await _frames(3)
			return
	ok(false, "no button to click: " + text)

func _all(n: Node, out: Array) -> Array:
	if n is Control and not n.is_visible_in_tree():
		return out
	out.append(n)
	for c in n.get_children():
		_all(c, out)
	return out

func _frames(n: int) -> void:
	for i in n: await get_tree().process_frame

func _shot(name: String) -> void:
	if shots != "":
		await _frames(2)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [shots, name])
