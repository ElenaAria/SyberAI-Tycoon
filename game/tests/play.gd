extends Control
## Plays the first months through the real interface: every step is a mouse
## click or typed text, sent the way the system sends them.

var app: App
var failed := 0
const OWN := 7 # the device number of this test's own mouse
var strangers := 0 # mouse events from the real mouse, while somebody uses the computer
var _between := false # between pressing and letting go
var broken := 0 # strangers in the middle of a click
var shots := ""
var win := Vector2i(1440, 860)
var zoom := 1.0
var first := 2027 # the year the company is founded in

func ok(cond: bool, what: String) -> void:
	print("  ok    " if cond else "  FAIL  ", what)
	if not cond:
		failed += 1
		if app != null and shots != "": # what was on the screen, and whether somebody moved the mouse
			print("        screen %s, dialog %s, real mouse %d/%d, window in front %s" % [app.screen, app._overlay != null, strangers, broken, get_window().has_focus()])
			get_viewport().get_texture().get_image().save_png("%s/fail-%d.png" % [shots, failed])

func _ready() -> void:
	_options()
	await _founded()
	if "--fresh" in OS.get_cmdline_user_args():
		await _fresh()
	elif "--newest" in OS.get_cmdline_user_args():
		await _newest()
	else:
		await _play()

func _options() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="): shots = a.substr(8)
		if a.begins_with("--start="): first = int(a.substr(8))
		if a.begins_with("--scale="): zoom = float(a.substr(8))
		if a.begins_with("--size="): win = Vector2i(int(a.substr(7).split("x")[0]), int(a.substr(7).split("x")[1]))

## A new company, founded with the mouse.
func _founded() -> void:
	OS.low_processor_usage_mode = false
	T.use("en")
	Game.settings.lang = "en"
	Game.settings.sounds = false
	Game.settings.edge = false # the real mouse may lie anywhere
	Game.settings["guided"] = true # without the tutorial: tests/guide.gd plays that
	Game.settings.scale = zoom
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = win
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	app = load("res://src/ui/main.tscn").instantiate()
	add_child(app)
	app.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await _frames(4)
	await _click("Found a company")
	app.ui_state.new.start = first
	app.redraw_dialog()
	await _frames(2)
	await _type(0, "Kestane AI")
	await _type(1, "Deniz")
	await _shot("play-1-new")
	await _click("Open the doors")

func _play() -> void:
	ok(Game.running() and Game.w.co.name == "Kestane AI" and Game.w.co.founder == "Deniz", "a company is founded with the typed names")
	ok(FileAccess.file_exists(Saves.path_of(Game.slot)), "and saved at once")
	ok(app.screen == "campus" and app.world.active, "the game begins in the building")
	await _walk()
	await _building()
	await _click("Research lab")
	await _click("Tokenization")
	await _click("Research now")
	ok(Game.w.rnd.active == "tokenizers", "a topic is chosen in the research tree")
	await _click("Dataset studio")
	await _click("Clean")
	ok(Game.w.data_jobs.size() == 1 and Game.w.data_jobs[0].kind == "clean", "the first dataset is being cleaned")
	await _click("Model development")
	await _click("New model programme")
	await _type(0, "Kivi")
	await _shot("play-1-design")
	Game.said.connect(func(x, bad): if bad: print("  said  ", x))
	await _click("Start the programme")
	await _shot("play-1-started")
	ok(Game.w.programs.size() == 1 and Game.w.programs[0].name == "Kivi", "a model programme starts")
	ok(app.screen == "training", "and the training centre opens")
	await _click("Pause")
	ok(Game.w.programs[0].paused, "a run is paused")
	await _click("Go on")
	ok(not Game.w.programs[0].paused, "and goes on")
	await _click("Hiring")
	var before: int = Game.w.staff.size()
	await _click("Open the vacancy")
	ok(Game.w.vacancies.size() == 1 and Game.w.candidates.size() >= 2, "a vacancy brings candidates")
	await _click("Interview")
	ok(Game.w.candidates.any(func(c): return c.interviewed), "an interview")
	await _click("Make an offer")
	await _shot("play-2-offer")
	await _click("Send the offer")
	if app._overlay != null:
		await _click("Close")
	ok(Game.w.staff.size() == before + 1, "a new colleague")
	await _click("Hardware")
	await _click("Buy 1")
	ok(Infra.cards(Game.w) == 1, "a graphics card is bought")
	var cloud: float = Game.w.infra.cloud
	await _click("+")
	ok(Game.w.infra.cloud > cloud, "the plus button rents more computing")
	# time: the space bar, then the fastest speed
	_key(KEY_SPACE)
	await _frames(3)
	ok(Game.speed == 2, "the space bar starts time")
	_key(KEY_4)
	await _click("Dashboard")
	var day := int(Game.w.day)
	var worst := 0.0
	var t := Time.get_ticks_msec()
	var last := t
	while Time.get_ticks_msec() - t < 9000:
		await get_tree().process_frame
		var now := Time.get_ticks_msec()
		worst = maxf(worst, now - last)
		last = now
	ok(int(Game.w.day) - day > 20, "days pass: %d in nine seconds" % (int(Game.w.day) - day))
	ok(worst < 120.0, "the picture stays smooth: the slowest frame took %d ms" % worst)
	await _shot("play-3-running")
	_key(KEY_SPACE)
	await _frames(3)
	ok(Game.speed == 0, "the space bar stops time")
	# a dialog stops the clock and gives it back
	Game.set_speed(2)
	await _click("Products")
	await _click("New product")
	ok(Game.speed == 0, "time waits while a form is open")
	_key(KEY_ESCAPE)
	await _frames(3)
	ok(Game.speed == 2 and app._overlay == null, "Escape closes it and time goes on")
	Game.set_speed(0)
	# months later: the finished model is tested, sold, served and improved
	await _pass(func(): return not Game.w.models.is_empty())
	ok(Game.w.models.size() == 1, "the model passes evaluation")
	await _click("Model registry")
	await _click("Kivi 0.1")
	ok(app.screen == "model", "its page opens")
	await _shot("play-4-model")
	await _click("Compare in the benchmark centre")
	await _click("Independent test of Kivi 0.1 (%s)" % T.money(Models.test_cost(Game.w)))
	ok(Models.latest_test(Game.w, int(Game.w.models[0].id)).kind == "independent", "a laboratory tests it")
	await _click("AI marketplace")
	# another version for a moment: the choice opens inside the form, and the form comes back as it was
	var other: Dictionary = Game.w.models[0].duplicate(true)
	other.id = 999999
	other.version = "0.9"
	other.capability += 6.0
	for k in other.skills: other.skills[k] += 6.0
	Game.w.models.append(other)
	await _click("New offer")
	await _type(0, "Kivi API")
	await _click(_begins("Kivi 0.9"))
	await _click("Other versions: 1")
	await _shot("play-5-choice")
	await _click("Use")
	ok(_begins("Kivi 0.1") != "" and _all(_root(), []).any(func(n): return n is LineEdit and n.text == "Kivi API"), "an older version is chosen, and the name is still in the form")
	Game.w.models.erase(other)
	await _click("Start building")
	ok(Game.w.products.size() == 1 and Game.w.products[0].name == "Kivi API" and int(Game.w.products[0].model) == int(Game.w.models[0].id), "an offer is made")
	await _pass(func(): return Game.w.products[0].stage == "live" and Game.w.products[0].customers > 20.0)
	await _click("AI marketplace")
	ok(Products.mrr(Game.w) > 0.0 and Game.w.deployments.size() == 1, "customers pay, and the model has its service")
	await _shot("play-5-market")
	await _business()
	await _click("Deployment centre")
	var tier: String = Game.w.deployments[0].speed
	ok(tier == "balanced", "the service runs with ordinary settings")
	await _shot("play-6-hosting")
	await _click("Model development")
	await _click("New version")
	await _click("Use the team's advice")
	await _click("Start the programme")
	ok(Game.w.programs.size() == 1 and Game.w.programs[0].version == "0.2" and int(Game.w.programs[0].parent) == int(Game.w.models[0].id), "version 0.2 is on its way")
	day = int(Game.w.day)
	var cash: float = Game.w.fin.cash
	await _click("Leave")
	ok(not Game.running(), "back at the title screen")
	await _click("Continue: Kestane AI")
	ok(Game.running() and int(Game.w.day) == day and Game.w.fin.cash == cash, "the game continues exactly where it was")
	print("  real mouse: %d events kept out, %d of them in the middle of a click" % [strangers, broken])
	print("every step worked" if failed == 0 else "%d steps failed" % failed)
	get_tree().quit(1 if failed else 0)

## Moves the view: pulling the ground, sliding on, keys, turning, the edge of the window; and a click still chooses.
func _walk() -> void:
	var rig: Rig = app.world.rig
	await _frames(20)
	var from := Vector2(get_viewport().get_visible_rect().size.x * 0.62, get_viewport().get_visible_rect().size.y * 0.8)
	var start := rig.goal
	var under := rig.ground(from)
	await _mouse(from)
	await _mouse(from, true)
	for k in 12:
		await _mouse(from + Vector2(-14, -7) * (k + 1), null, true)
	var off := rig.ground(from + Vector2(-14, -7) * 12.0).distance_to(under)
	ok(rig.goal.distance_to(start) > 2.0 and off < 1.2, "the ground follows the mouse: moved %.1f m, %.2f m off" % [rig.goal.distance_to(start), off])
	ok(app.world.chosen.kind == "", "pulling chooses nothing")
	await _mouse(from + Vector2(-168, -84), false)
	var let := rig.goal
	await _frames(40)
	ok(rig.goal.distance_to(let) > 0.05 and rig._speed.length() < 6.0, "it slides on softly: %.2f m" % rig.goal.distance_to(let))
	await _frames(90)
	ok(rig._speed == Vector2.ZERO, "and comes to rest")
	# keys: soft start, straight up the picture, soft end
	start = rig.goal
	var steps := []
	_hold_key(KEY_W, true)
	for k in 30:
		var before := rig.goal
		await _frames(1)
		steps.append(rig.goal.distance_to(before) / get_process_delta_time())
	_hold_key(KEY_W, false)
	ok(steps[1] < steps[-1] * 0.7 and rig.goal.distance_to(start) > 1.0, "W starts softly: %.1f, then %.1f m a second" % [steps[1], steps[-1]])
	await _frames(100)
	# turning with the right button
	var yaw := rig.yaw
	var e := InputEventMouseButton.new()
	e.device = OWN
	e.button_index = MOUSE_BUTTON_RIGHT
	for down in [true, false]:
		e = e.duplicate()
		e.pressed = down
		e.position = (from if down else from + Vector2(60, 0)) * get_window().content_scale_factor
		Input.parse_input_event(e)
		await _frames(2)
		if down:
			for k in 6: await _mouse(from + Vector2(10 * (k + 1), 0), null, true)
	ok(absf(rig.yaw - yaw) > 0.1, "the right button turns")
	# the edge of the window
	Game.settings.edge = true
	start = rig.goal
	for k in 40: # again and again: the real mouse may be somewhere else
		await _mouse(Vector2(get_viewport().get_visible_rect().size.x - 1.0, from.y))
	print("  edge: moved %.1f m, window in front %s" % [rig.goal.distance_to(start), get_window().has_focus()])
	if get_window().has_focus():
		ok(rig.goal.distance_to(start) > 1.0, "the edge of the window moves the view")
	Game.settings.edge = false
	rig.look_at_land(app.world.building.campus)
	await _frames(40)
	var person: Node3D = app.world.crowd.people.values()[-1].node
	await _at(rig.camera.unproject_position(person.position + Vector3(0, 1.0, 0)))
	ok(app.world.chosen.kind == "person", "a click still chooses somebody")
	app.world.choose("", 0)
	rig.look_at_land(app.world.building.campus)
	await _frames(30)

func _hold_key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = down
	Input.parse_input_event(e)

## Extends the garage, furnishes it, thinks better of one thing and orders the work: all with the mouse.
func _building() -> void:
	var w := Game.w
	var v: WorldView = app.world
	for i in 20: await get_tree().process_frame
	await _shot("play-b0")
	var seat: Vector3 = v.crowd.people[int(w.staff[-1].id)].node.position
	await _at(v.rig.camera.unproject_position(seat + Vector3(0, 1.0, 0)))
	ok(v.chosen.kind == "person", "a click on somebody chooses them")
	await _shot("play-b1")
	await _click("Build")
	ok(v.builder.on and Game.speed == 0, "building mode stops time")
	_key(KEY_HOME) # as a player would: the building to the middle, then a little lower
	v.rig.goal.z -= 3.0
	for i in 30: await get_tree().process_frame
	var cash: float = w.fin.cash
	await _click("Rooms")
	await _drag(Vector2(7, 3), Vector2(17, 8))
	ok(v.builder.draft.rooms.size() == 3 and w.campus.rooms.size() == 2, "a room is drawn on the plan, not yet in the building")
	ok(v.builder.trouble.is_empty(), "it has a door: %s" % [v.builder.trouble])
	await _shot("play-b2")
	await _click("Furniture")
	await _at(_screen(Vector2(9, 5)))
	await _at(_screen(Vector2(12, 5)))
	var n: int = v.builder.draft.items.size()
	ok(n == w.campus.items.size() + 2, "two workstations stand in it")
	await _click("Undo")
	ok(v.builder.draft.items.size() == n - 1, "undo takes the last one away")
	await _click("Redo")
	ok(v.builder.draft.items.size() == n, "redo brings it back")
	await _click("Decoration")
	await _card("Large plant")
	_key(KEY_R)
	await _at(_screen(Vector2(15.5, 4.5)))
	ok(v.builder.draft.items[-1].kind == "plant", "a plant")
	await _click("Walls")
	await _drag(Vector2(14, 3), Vector2(14, 8))
	ok(v.builder.draft.rooms.size() == 4, "a wall makes two rooms of one")
	ok(not v.builder.trouble.is_empty(), "the second one has no door, and the plan says so")
	await _click("Doors and windows")
	await _at(_screen(Vector2(14.05, 5.5), 0.5))
	ok(v.builder.trouble.is_empty(), "a door solves it: %s" % [v.builder.trouble])
	await _shot("play-b3")
	await _click("Select")
	var plant: Dictionary = v.builder.draft.items[-1]
	var id := int(plant.id)
	await _drag(Vector2(plant.x + 0.5, plant.z + 0.5), Vector2(16.5, 6.5))
	ok(Campus.item(v.builder.draft, id).x == 16 and Campus.item(v.builder.draft, id).z == 6, "furniture is moved by dragging it")
	var due: float = v.builder.bill.total
	ok(w.fin.cash == cash and due > 10000.0, "nothing is paid before the work is ordered")
	await _click("Order the work")
	ok(not v.builder.on and w.campus.rooms.size() == 4 and absf(cash - w.fin.cash - due) < 1.0, "the work is ordered, paid and done")
	ok(int(w.infra.desks) == 8 and World.validate(w) == "", "the company has two more workstations: " + World.validate(w))
	for i in 20: await get_tree().process_frame
	await _shot("play-b4")
	var file := Saves.read(Game.slot)
	Game.act(Game.save())
	file = Saves.read(Game.slot)
	ok(file.w.campus == w.campus, "the building is saved and loaded as it stands")
	await _upstairs()
	await _data_centre()

## A second floor on the garage, with the stairs that come with it.
func _upstairs() -> void:
	var w := Game.w
	var v: WorldView = app.world
	await _click("Build")
	await _frames(4)
	await _click("One floor up (Page Up)")
	ok(v.level == 1 and v.building.level == 1, "one floor up, where nothing stands yet")
	_key(KEY_HOME)
	for i in 25: await get_tree().process_frame
	await _click("Rooms")
	var rooms: int = v.builder.draft.rooms.size()
	await _drag(Vector2(17, 15), Vector2(25, 20))
	ok(v.builder.draft.rooms.size() == rooms, "nothing can be built in the air")
	await _drag(Vector2(7, 8), Vector2(17, 15))
	ok(Campus.floors(v.builder.draft) == 2 and v.builder.trouble.is_empty(), "a floor on the garage, with stairs: %s" % [v.builder.trouble])
	await _click("Furniture")
	await _click("Office")
	await _card("Workstation")
	var n: int = v.builder.draft.items.size()
	await _at(_screen(Vector2(9, 10)))
	ok(v.builder.draft.items.size() == n + 1 and int(v.builder.draft.items[-1].floor) == 1, "a workstation upstairs")
	await _shot("play-b5")
	await _click("Order the work")
	ok(not v.builder.on and Campus.floors(w.campus) == 2 and World.validate(w) == "", "the floor is built")
	for i in 25: await get_tree().process_frame
	await _shot("play-b6")
	ok(v.level == 1, "the new floor stays in view")
	_key(KEY_PAGEUP)
	for i in 25: await get_tree().process_frame
	ok(v.building.roofed, "Page Up shows the roof")
	await _shot("play-b7")
	_key(KEY_PAGEDOWN)
	_key(KEY_PAGEDOWN)
	for i in 25: await get_tree().process_frame
	ok(v.level == 0 and not v.building.roofed, "Page Down goes back to the ground floor")

## Tasks, marketing, a chip, a start-up, the stock exchange and a difficult decision, all with the mouse.
## The company is made larger for it and put back afterwards.
func _business() -> void:
	var keep: Dictionary = Game.w.duplicate(true)
	var w := Game.w
	w.co.stage = 4
	w.co.reputation = 80.0
	w.fin.cash += 5e8
	w.fin.paid_in += 5e8
	for d in w.depts:
		w.depts[d].open = true
	for r in ["scientist", "scientist", "scientist", "marketer", "marketer", "infra_engineer", "infra_engineer"]:
		w.staff.append(Staff.make_person(w, r, 2))
	Staff.recount(w)
	if w.rnd.active == "":
		w.rnd.active = C.TOPICS.keys().filter(func(k): return Rnd.available(w, k))[0]
	World.tick(w)
	w.crisis.open = {}
	Game.changed.emit()
	await _frames(20)
	await _click("Marketing")
	await _click("Start the campaign")
	ok(Promo.of(w).ads.size() == 1, "a campaign runs")
	await _click(_begins("Plan the evening"))
	ok(not Promo.of(w).show.is_empty(), "an evening is planned")
	while not Promo.of(w).show.is_empty():
		World.tick(w)
	w.crisis.open = {}
	await _frames(40)
	ok(app.podium != null and not Promo.of(w).stage.is_empty(), "on the evening the stage is ours")
	for k in Promo.ORDER.size():
		await _click(Promo.ways(w)[Promo.safe(w)].name)
		if k == 1: await _shot("play-stage")
		await _click("Go on" if k < Promo.ORDER.size() - 1 else "Leave the stage")
	await _frames(40)
	ok(app.podium == null and app._overlay != null and Promo.of(w).shows.size() == 1, "the next morning tells how it went")
	await _shot("play-b2")
	await _click("Got it")
	ok(app._overlay == null, "and is closed")
	await _click("Chip laboratory")
	await _click("Start the design")
	ok(Chips.of(w).project.get("state", "") == "design", "a chip is designed")
	Startups.of(w).list.clear()
	Startups.appear(w, ["team"])
	await _click("Competitors")
	await _click("Start-ups for sale")
	await _click("Bid")
	ok(Startups.of(w).list[0].bid.get("who", "") == "you", "a bid for a start-up")
	Stock.of(w).state = "open"
	Stock.of(w).until = int(w.day) + 60
	await _click("Investors")
	await _click("Stock exchange")
	await _click("Ring the bell")
	await _click("Ring the bell") # the question whether it is meant
	ok(Stock.listed(w) or int(Stock.of(w).wait) > 0, "the exchange has answered")
	await _frames(10)
	await _shot("play-b3")
	Crisis.start(w, "flu")
	Game.changed.emit()
	await _frames(40)
	ok(app._overlay != null, "a decision has to be taken")
	await _shot("play-b4")
	await _click("Tea, soup and a doctor")
	ok(Crisis.of(w).open.is_empty() and app._overlay == null, "it is taken")
	await _group("Money")
	ok(app.menu.sheet != null and app.menu.way("finance").is_visible_in_tree(), "a group opens its pages")
	await _shot("play-menu")
	await _group("Money")
	ok(app.menu.sheet == null, "and closes them")
	await _group("Team")
	_key(KEY_ESCAPE)
	await _frames(3)
	ok(app.menu.sheet == null, "so does Escape")
	for k in keep: w[k] = keep[k]
	Era.use(w)
	Game.act(Game.save())
	app.redraw()

## Buys an empty site, builds a hall, power and cooling on it, and sends a technician there.
## The company is made larger for it and put back afterwards.
func _data_centre() -> void:
	var keep: Dictionary = Game.w.duplicate(true)
	var w := Game.w
	var v: WorldView = app.world
	w.co.stage = 3
	w.fin.cash += 5e6
	w.fin.paid_in += 5e6
	w.depts.infra.open = true
	w.staff.append(Staff.make_person(w, C.ROLES.keys().filter(func(r): return C.ROLES[r].dept == "infra" and not C.ROLES[r].get("chief", false))[0], 1))
	Staff.recount(w)
	await _click("Hardware")
	ok(Infra.build_site(w, "plot", w.co.region) != "", "no data centre before the grid operator agrees")
	await _click("Agreement first") # the machine hall needs one as well: the first button belongs to the first building
	await _shot("play-c0")
	await _click("Sign (%s)" % T.money(Energy.GRID.small.setup * w.cfg.costs))
	ok(w.energy.deals.size() == 1 and app._overlay == null, "it is signed, right there")
	await _click("Build (%s)" % T.money(Ai.SITES.plot.price * w.cfg.costs))
	ok(w.infra.sites.size() == 1 and not w.infra.sites[0].ready, "an empty site is bought")
	for i in 17: World.tick(w)
	await _click("Building")
	await _click("Hardware")
	await _click("Go there")
	for i in 30: await get_tree().process_frame
	var id := int(w.infra.sites[0].id)
	ok(v.place == id and app.screen == "campus", "the way there")
	await _click("Build")
	_key(KEY_HOME)
	for i in 30: await get_tree().process_frame
	await _click("Blueprints")
	await _click("Technology")
	for x in [["dc16", Vector2(31, 29.5)], ["power1", Vector2(22.5, 35.5)], ["cool1", Vector2(39, 30.5)]]:
		await _card(Build.BLUEPRINTS[x[0]].name)
		await _at(_screen(x[1]))
	var fx := Campus.measure(v.builder.draft)
	ok(int(fx.load) == 32 and Centre.powered(fx) == 32 and fx.chilled >= 1200.0 and v.builder.trouble.is_empty(), "a hall, power and cooling from blueprints: %s %s" % [fx, v.builder.trouble])
	await _shot("play-c1")
	var before := Infra.slots(w)
	await _click("Order the work")
	ok(Infra.slots(w) == before + 384 and World.validate(w) == "", "room for 384 more cards")
	await _click("Send a technician here")
	ok(Centre.crew(w, id).size() == 1, "a technician works there")
	for i in 30: await get_tree().process_frame
	ok(v.crowd.people.size() == 1, "and can be seen")
	await _shot("play-c2")
	var file := Saves.read(Game.slot)
	Game.act(Game.save())
	file = Saves.read(Game.slot)
	ok(file.w.infra.sites[0].plan == w.infra.sites[0].plan, "the data centre is saved as it stands")
	v.visit(0)
	ok(v.place == 0, "back to the office")
	for k in keep: w[k] = keep[k]
	Game.act(Game.save())
	app.go("campus")
	app.redraw()

func _screen(p: Vector2, y := 0.0) -> Vector2:
	return app.world.rig.camera.unproject_position(Vector3(p.x, y + app.world.level * Building.STOREY, p.y))

## The real mouse may cross the window while the test plays: it must not disturb a click.
func _input(e: InputEvent) -> void:
	if e is InputEventMouse and e.device != OWN:
		strangers += 1
		broken += 1 if _between else 0
		get_viewport().set_input_as_handled()

func _mouse(p: Vector2, down: Variant = null, held := false) -> void:
	p *= get_window().content_scale_factor # the system counts real pixels
	if down == null:
		var e := InputEventMouseMotion.new()
		e.device = OWN
		e.position = p
		e.global_position = p
		e.button_mask = MOUSE_BUTTON_MASK_LEFT if held else 0
		Input.parse_input_event(e)
	else:
		var e := InputEventMouseButton.new()
		e.device = OWN
		_between = down
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = p
		e.global_position = p
		Input.parse_input_event(e)
	await _frames(2)

func _at(p: Vector2) -> void:
	for t in app._toasts.get_children(): t.free()
	await _mouse(p)
	await _mouse(p, true)
	await _mouse(p, false)
	await _frames(2)

func _drag(from: Vector2, to: Vector2) -> void:
	for t in app._toasts.get_children(): t.free()
	await _mouse(_screen(from))
	await _mouse(_screen(from), true)
	for k in 4:
		await _mouse(_screen(from.lerp(to, (k + 1) / 4.0)), null, true)
	await _mouse(_screen(to), false)
	await _frames(2)

## A card of the building menu shows its name as a picture: find it by its tooltip.
func _card(name: String) -> void:
	var things := Build.ITEMS.values().filter(func(i): return i.name == name)
	var tip: String = things[0].text if things else name
	for n in _all(app._stage, []):
		if n is Button and (n.tooltip_text == tip or n.get_meta("name", "") == name):
			var roll: Node = n.get_parent()
			while roll != null and not roll is ScrollContainer: roll = roll.get_parent()
			if roll: roll.ensure_control_visible(n)
			await _frames(2)
			if not is_instance_valid(n):
				await _card(name)
				return
			await _at(n.get_global_rect().get_center())
			return
	ok(false, "no card: " + name)

## Lets days pass without waiting for the clock; keeps the company solvent.
func _pass(done: Callable) -> void:
	for i in 700:
		if done.call(): break
		if Game.w.fin.cash < 200000.0:
			Fin.post(Game.w, "equity_in", 200000.0)
		for o in Game.w.outages:
			if o.state == "open": Hosting.fix(Game.w, int(o.id), "cloud")
		World.tick(Game.w)
		Game.w.crisis.open = {} # decisions have a test of their own
		Game.w.arena.told = 0
	Game.act("")
	await _frames(3)

func _frames(n: int) -> void:
	for i in n: await get_tree().process_frame

func _shot(name: String) -> void:
	if shots != "":
		await _frames(2)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [shots, name])

func _all(n: Node, out: Array) -> Array:
	if n is Control and not n.is_visible_in_tree():
		return out
	out.append(n)
	for c in n.get_children():
		_all(c, out)
	return out

func _root() -> Node:
	return app.podium if app.podium != null else (app._overlay if app._overlay != null else app)

func _click(text: String) -> void:
	for n in _all(_root(), []):
		if n is Button and (n.text == text or (n.text == "" and n.tooltip_text == text)) and not n.disabled and not (n.get_parent() == app._toasts):
			var s: Node = n.get_parent()
			while s != null and not s is ScrollContainer: s = s.get_parent()
			if s: s.ensure_control_visible(n)
			await _frames(2)
			if not is_instance_valid(n) or not n.is_inside_tree(): # the screen was drawn again meanwhile
				await _click(text)
				return
			var at: Vector2 = n.get_global_rect().get_center()
			if s and not s.get_global_rect().grow(1.0).has_point(at): # the list grew in the meantime
				print("  not in view yet: %s at %s, list %s, scrolled %d of %d" % [text, at, s.get_global_rect(), s.scroll_vertical, int(s.get_v_scroll_bar().max_value - s.get_v_scroll_bar().page)])
				s.ensure_control_visible(n)
				await _frames(3)
				if not is_instance_valid(n):
					await _click(text)
					return
				at = n.get_global_rect().get_center()
			for t in app._toasts.get_children(): # messages may cover the button: they are dismissed first
				t.free()
			await _mouse(at) # through the system, like every real click
			await _mouse(at, true)
			await _mouse(at, false)
			await _frames(3)
			return
	for g in App.NAV: # a page that isn't in view: first its group
		for it in g[1]:
			if it[1] == text and app.menu != null and app.menu.sheet == null and app._overlay == null:
				await _group(g[0])
				if g[0] != "Building":
					await _click(text)
				return
	ok(false, "no button to click: " + text)

## Presses one of the groups in the bar.
func _group(name_: String) -> void:
	var at: Vector2 = app.menu._buttons[name_].get_global_rect().get_center()
	for t in app._toasts.get_children(): t.free()
	await _mouse(at)
	await _mouse(at, true)
	await _mouse(at, false)
	await _frames(3)

## The whole text of the button in front that begins like this.
func _begins(text: String) -> String:
	for n in _all(_root(), []):
		if n is Button and n.text.begins_with(text):
			return n.text
	return ""

func _type(index: int, text: String) -> void:
	var fields := _all(_root(), []).filter(func(n): return n is LineEdit and n.name != "Search")
	fields[index].grab_focus()
	await _frames(1)
	for ch in text:
		var e := InputEventKey.new()
		e.pressed = true
		e.unicode = ch.unicode_at(0)
		e.keycode = KEY_NONE
		get_viewport().push_input(e)
	await _frames(2)

func _letter(ch: String) -> void:
	var e := InputEventKey.new()
	e.pressed = true
	e.unicode = ch.unicode_at(0)
	e.keycode = KEY_NONE
	get_viewport().push_input(e)
	await _frames(1)

func _key(code: Key, ctrl := false) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.ctrl_pressed = ctrl
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		get_viewport().push_input(e)

## What came with version 0.12, all with the mouse: the founder, life in the office, robots, the arena,
## patents, laws, offices abroad, a talk with a model, the race, photographs and plans from friends.
func _newest() -> void:
	var w := Game.w
	w.co.stage = 4
	w.co.reputation = 75.0
	w.fin.cash += 9e8
	w.fin.paid_in += 9e8
	for d in w.depts:
		w.depts[d].open = true
	for r in ["scientist", "scientist", "scientist", "scientist", "scientist", "scientist", "ml_engineer", "ml_engineer", "infra_engineer", "marketer"]:
		w.staff.append(Staff.make_person(w, r, 3))
	Staff.recount(w)
	for k in ["tokenizers", "finetune"]:
		if not w.rnd.done.has(k): w.rnd.done.append(k)
	ok(Models.begin(w, _plan(w)) == "", "a model is trained")
	for i in 500:
		World.tick(w)
		if w.models: break
	w.day += 1400 # four years later
	w.nation.vote += 1400
	w.nation.next += 1400
	w.arena.next += 1400
	World.tick(w)
	w.crisis.open = {}
	w.crisis["last"] = int(w.day)
	Game.changed.emit()
	await _frames(20)
	# the menu: a search, a page that is kept at the top, and one that comes later
	_key(KEY_K, true)
	await _frames(2)
	ok(app.finder != null and get_viewport().gui_get_focus_owner() == app.finder.search, "Ctrl+K goes to the search")
	for ch in "loan":
		await _letter(ch)
	ok(app.finder.found.get_child_count() == 1 and app.finder.found.get_child(0).text == "Finance", "another word for the page finds it")
	await _shot("play-n0")
	_key(KEY_ENTER)
	await _frames(4)
	ok(app.screen == "finance" and app.finder == null, "Enter opens it")
	app.menu.star("finance")
	await _frames(2)
	ok(app.menu._row.get_child(-1).tooltip_text == "Finance", "a favourite stands in the bar")
	app.menu.star("finance")
	await _click("Hiring")
	# you
	await _click("You")
	var was := Founder.points(w)
	await _click("Learn it")
	ok(was > 0 and Founder.points(w) == was - 1, "the founder learns something")
	await _click("Change your looks")
	await _click("Surprise me")
	await _click("Surprise me")
	await _click("That's me")
	ok(Look.CUSTOM <= int(Founder.person(w).look), "and has a face of their own")
	await _shot("play-n1")
	# life
	await _click("Life in the office")
	for n in _all(app, []):
		if n is CheckButton or n is CheckBox:
			await _at(n.get_global_rect().get_center())
			break
	ok(Life.of(w).perks.size() == 1, "lunch is free from now on")
	await _type(0, "Paws")
	await _click("Hiring")
	await _click("Life in the office")
	ok(_all(_root(), []).filter(func(n): return n is LineEdit and n.name != "Search")[0].text.ends_with("Paws"), "the cat's name is still in its field after a look at another page")
	await _click(_begins("Take it in"))
	ok(Life.of(w).cat.get("name", "").ends_with("Paws"), "the cat moves in: %s" % Life.of(w).cat.get("name", ""))
	await _click("Stroke it")
	await _shot("play-n2")
	# robots
	await _click("Robots")
	await _type(0, " Two")
	await _click("Finance")
	await _click("Robots")
	var name: String = _all(_root(), []).filter(func(n): return n is LineEdit and n.name != "Search")[0].text
	ok(name.contains("Two"), "the robot's name waits as well: '%s'" % name)
	await _click(_begins("Begin ("))
	ok(Robots.of(w).project.get("name", "") == name.strip_edges(), "a robot is being built")
	await _shot("play-n3")
	# the arena
	await _click("The arena")
	await _click(_begins("Take part ("))
	ok(int(Arena.of(w).model) > 0, "the model is entered")
	# patents
	w.rnd.done_days["finetune"] = int(w.day)
	await _click("Competitors")
	await _click("Patents and alliances")
	await _click(_begins("Apply ("))
	ok(Pacts.of(w).mine.size() == 1, "an invention is at the patent office: %d, %d could be" % [Pacts.of(w).mine.size(), Pacts.able(w).size()])
	await _shot("play-n3b")
	# laws
	Nation._bill(w)
	await _click("State and laws")
	await _click(_begins("Argue for it"))
	ok(int(w.nation.bill.get("pushed", 1)) >= 0 and not w.nation.bill.is_empty(), "parliament heard us")
	await _shot("play-n4")
	# a talk
	await _click("Model registry")
	await _click(Models.full_name(w.models[0]))
	await _click("Talk to it")
	await _click("Who are you?")
	await _frames(240) # it is typing
	await _click("A good answer")
	ok(int(w.talk.rated) == 1, "an answer is judged")
	await _shot("play-n5")
	# abroad
	w.infra.regions = [w.co.region, C.REGIONS.keys().filter(func(k): return k != w.co.region)[0]]
	Game.changed.emit()
	await _click("Offices and regions")
	await _click(_begins("Build ("))
	ok(w.branches.size() == 1, "an office abroad is being built")
	# the race
	w.race.open = int(w.day)
	await _click("Progress")
	await _click("The last race")
	await _click(_begins("Begin the great project"))
	ok(Race.running(w), "the great project begins")
	await _click("Our story")
	await _shot("play-n6")
	# plans
	w.crisis.open = {}
	await _click("Building")
	await _click("Build")
	await _click("Blueprints")
	await _click("Your own, and from friends")
	await _click("This whole floor as a plan")
	ok(app.world.builder.draft.blueprints.size() == 1, "the floor is a plan now")
	var clip := DisplayServer.clipboard_get()
	await _click("Copy its code")
	ok(DisplayServer.clipboard_get().begins_with(Share.HEAD), "its code can be sent")
	await _click("Take over a friend's plan")
	await _shot("play-n7")
	await _click("Take it over")
	ok(app.world.builder.draft.blueprints.size() == 2 and app._overlay == null, "and taken over by somebody else")
	DisplayServer.clipboard_set(clip) # whatever was there before
	app.leave_building()
	await _frames(4)
	ok(app._overlay == null and w.campus.blueprints.size() == 2, "both plans are kept, although nothing was built")
	ok(not app.world.builder.on, "the builder is closed")
	# the look of the building
	await _click("Build")
	await _click("Looks")
	await _card("Red brick")
	await _click("Roof")
	await _card("Roof garden")
	await _click("Sign")
	await _card("A board beside the path")
	await _shot("play-n7c")
	ok(app.world.builder.draft.style.wall == "brick" and app.world.builder.draft.style.roof == "lawn", "walls and roof are chosen")
	await _click("Order the work")
	ok(w.campus.get("style", {}).get("sign", "") == "board" and not app.world.builder.on, "and paid")
	# hackers and spies
	await _click("Hackers and spies")
	for n in _all(app, []):
		if n is CheckButton or n is CheckBox:
			await _at(n.get_global_rect().get_center())
			break
	ok(Guard.of(w).on.size() == 1, "two keys for every door")
	for e in w.staff: e.hired = 200
	Guard.infect(w)
	w.guard.mole.known = true
	Game.changed.emit()
	await _frames(20)
	await _click("Cross out")
	ok(w.guard.mole.list.any(func(x): return x.out), "a suspect is crossed out")
	await _click(_begins("Ask everybody"))
	ok(not w.guard.mole.search.is_empty(), "a search begins")
	await _shot("play-n7d")
	w.guard.mole = {}
	# former colleagues
	var gone: Dictionary = w.staff[-1]
	gone.hired = 100
	Staff._leave(w, gone)
	Alumni.all(w)[-1].wants = true
	Game.changed.emit()
	await _click("Hiring")
	await _click("Former colleagues")
	await _click(_begins("Ask them back"))
	ok(w.alumni.is_empty() or w.alumni[-1].has("asked") or app.screen == "former", "somebody is asked back: %d left" % w.alumni.size())
	await _shot("play-n7e")
	# photographs
	Album.monthly(w)
	w.album.append(w.album[-1].duplicate())
	var day := int(w.day)
	_key(KEY_F)
	await _frames(20)
	ok(app.photo != null and not app._page.visible, "F takes the camera out")
	await _click("Roof")
	ok(app.world.on_roof(), "the roof is on")
	await _shot("play-n8")
	await _click("Watch it grow")
	ok(app.photo.playing(), "the film begins")
	for i in 900:
		await _frames(1)
		if not app.photo.playing(): break
	ok(not app.photo.playing(), "and ends")
	_key(KEY_ESCAPE)
	await _frames(10)
	ok(app.photo == null and app._page.visible and int(w.day) == day, "Esc puts it away, and no day has passed")
	ok(World.validate(w) == "", "everything is whole: " + World.validate(w))
	await _shot("play-n9")
	# leaving the game in the middle of building work
	await _click("Build")
	ok(app.world.builder.on, "the builder is open")
	await _click("Leave")
	ok(not Game.running() and not app.world.builder.on, "the game can be left from there")
	await _click("Continue: Kestane AI")
	ok(Game.running() and World.validate(Game.w) == "", "and goes on")
	print("  real mouse: %d events kept out, %d of them in the middle of a click" % [strangers, broken])
	print("every step worked" if failed == 0 else "%d steps failed" % failed)
	get_tree().quit(1 if failed else 0)

func _plan(w: Dictionary) -> Dictionary:
	var d := Models.design(w)
	d.name = "Kivi"
	return d

## What came with version 0.15, with the mouse.
func _fresh() -> void:
	var w := Game.w
	w.co.stage = 3
	w.co.reputation = 60.0
	w.fin.cash += 4e8
	w.fin.paid_in += 4e8
	w.cfg.events = 0.0
	w.abode.purse = 3e6
	for d in w.depts: w.depts[d].open = true
	for r in ["scientist", "scientist", "scientist", "scientist", "ml_engineer", "ml_engineer", "infra_engineer", "marketer", "developer", "developer"]:
		w.staff.append(Staff.make_person(w, r, 3))
	Staff.recount(w)
	for k in ["tokenizers", "finetune"]:
		if not w.rnd.done.has(k): w.rnd.done.append(k)
	ok(Models.begin(w, _plan(w)) == "", "a model is trained")
	for i in 500:
		World.tick(w)
		if w.models: break
	w.crisis.open = {}
	Products.create(w, "Desk", "assistant" if C.PRODUCT_KINDS.has("assistant") else C.PRODUCT_KINDS.keys()[0], C.PRODUCT_KINDS[C.PRODUCT_KINDS.keys()[0]].segments[0], int(w.models[-1].id), "subscription", 20.0)
	for i in 160:
		World.tick(w)
		if w.deployments and Products.live(w): break
	w.crisis.open = {}
	w.crisis["last"] = int(w.day)
	Game.changed.emit()
	await _frames(20)
	# the character
	app.go("persona")
	await _frames(4)
	await _click("Cat")
	await _click("Big and round")
	await _click("Cheeky")
	var box: LineEdit = _all(app, []).filter(func(n): return n is LineEdit and n.placeholder_text == "Sybi")[0]
	await _mouse(box.get_global_rect().get_center())
	await _mouse(box.get_global_rect().get_center(), true)
	await _mouse(box.get_global_rect().get_center(), false)
	for ch in "Momo": await _letter(ch)
	await _click("This is our character (%s)" % T.money(Persona.cost(w)))
	ok(w.persona.on and w.persona.name == "Momo" and w.persona.shape == "cat" and w.persona.temper == "cheeky", "the models have a face: %s, %s" % [w.persona.name, w.persona.shape])
	await _shot("fresh-face")
	# the design of a product
	if Products.live(w):
		app.go("look", int(Products.live(w)[0].id))
		await _frames(4)
		await _click("Heart")
		await _click("Large tiles")
		await _click("Use this design (%s)" % T.money(Facade.cost(w)))
		ok(Products.live(w)[0].get("look", {}).get("page", "") == "tiles", "a product got a new design")
	# a visit
	app.go("rival", w.rivals[0].id)
	await _frames(4)
	await _click("Visit them (%s)" % T.money(Visits.cost(w)))
	await _frames(30)
	ok(app.tour != null and app.world.guest.co.name == w.rivals[0].name, "we stand in front of their building")
	await _click("Ask how many people work here")
	ok("hall" in w.visits.now.seen, "a question was asked")
	await _click("Praise the building")
	var who: int = app.world.crowd.people.keys().filter(func(id): return app.world.crowd.people[id].here and app.world.crowd.floor_of(id) == app.world.level)[0]
	app.world.rig.focus(app.world.crowd.people[who].node.position, 14.0)
	await _frames(40)
	var head: Vector2 = app.world.rig.camera.unproject_position(app.world.crowd.people[who].node.position + Vector3(0, 0.9, 0))
	await _mouse(head)
	await _mouse(head, true)
	await _mouse(head, false)
	await _frames(4)
	ok(app.world.chosen.kind == "person", "a click finds somebody there")
	await _click("Say hello")
	ok(w.visits.now.met.size() == 1, "and we talk to them")
	await _shot("fresh-tour")
	await _click("Say goodbye")
	await _frames(20)
	ok(app.tour == null and app.world.guest.is_empty() and w.visits.now.is_empty() and app._overlay != null, "home again, with a report")
	await _click("Close")
	# the cupboard of cables
	if w.deployments:
		Hosting._fail(w, w.deployments[0])
		app.go("hosting")
		await _frames(4)
		await _click("Repair it yourself")
		await _frames(6)
		var c: Patch = _all(app._overlay, []).filter(func(n): return n is Patch)[0]
		var good := c.p.duplicate(true)
		ok(FreshTests._solve(good), "it can be solved")
		var aim: Array = FreshTests.answer
		await _shot("fresh-cables")
		for i in c.p.cells.size():
			for k in 4:
				if not is_instance_valid(c) or c.p.cells[i] == aim[i] or Cables.solved(c.p): break
				var at: Vector2 = c.get_global_rect().position + c._origin() + (Vector2(i % int(c.p.w), i / int(c.p.w)) + Vector2(0.5, 0.5)) * Patch.CELL
				await _mouse(at)
				await _mouse(at, true)
				await _mouse(at, false)
		await _frames(110)
		ok(w.outages[-1].state == "solved" and w.outages[-1].fix == "hand" and app._overlay == null, "the service runs again")
	# at home
	app.go("abode")
	await _frames(4)
	await _click("Move in (%s)" % T.money(Abode.value(w, 1) - Abode.worth(w)))
	ok(int(w.abode.size) == 1, "we moved into a flat")
	await _click("Furnish it")
	await _frames(20)
	ok(app.world.place == Abode.HERE and app.world.builder.on, "building mode at home")
	var purse: float = w.abode.purse
	app.world.builder.choose("item", "piano")
	await _frames(10)
	var spot := Vector3.ZERO
	var m := Campus.map(app.world.builder.draft)
	for r in app.world.builder.draft.rooms:
		if r.kind != "living": continue
		for cell in r.cells:
			if spot == Vector3.ZERO and Campus.fits(app.world.builder.draft, m, "piano", cell.x, cell.z, 0, 0, 0) == "": spot = Vector3(cell.x + 1.0, 0, cell.z + 1.0)
	var p2: Vector2 = app.world.rig.camera.unproject_position(spot)
	await _mouse(p2)
	await _mouse(p2, true)
	await _mouse(p2, false)
	await _frames(6)
	await _shot("fresh-home")
	await _click("Order the work")
	await _frames(6)
	ok(w.abode.plan.items.any(func(i): return i.kind == "piano") and w.abode.purse < purse, "a piano stands in the living room")
	app.visit(0)
	# the globe turns under the hand, and the paper opens
	app.go("globe")
	await _frames(20)
	var g: Globe = app._held
	var yaw := g.yaw
	var mid := g.get_global_rect().get_center()
	await _mouse(mid + Vector2(120, -60))
	await _mouse(mid + Vector2(120, -60), true)
	for i in 8: await _mouse(mid + Vector2(120 - i * 24, -60), null, true)
	await _mouse(mid + Vector2(-60, -60), false)
	ok(absf(g.yaw - yaw) > 0.15, "the globe turns under the hand: %.2f" % (g.yaw - yaw))
	app.redraw()
	await _frames(3)
	ok(app._held == g, "and stays the same globe when the page is drawn again")
	for i in 16: World.tick(w)
	app.go("paper")
	await _frames(6)
	ok(app._held == null and w.gazette.issues.size() > 0, "the paper lies there")
	if Gazette.STORIES[w.gazette.issues[0].pages[0].id].own and w.gazette.issues[0].pages[0].id != "cat":
		await _click("Say thank you")
		ok(w.gazette.issues[0].answer == "thank", "a letter to the editor")
	await _shot("fresh-paper")
