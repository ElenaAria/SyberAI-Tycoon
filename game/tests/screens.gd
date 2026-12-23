extends Control
## Opens every screen and dialog of companies at different ages, and with
## --shots=<folder> also takes pictures of them.

var shots := ""
var zoom := 1.0
var win := Vector2i(1440, 860)

var first := 2027 # the year the company is founded in

func _ready() -> void:
	var day := 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="): shots = a.substr(8)
		if a.begins_with("--scale="): zoom = float(a.substr(8))
		if a.begins_with("--day="): day = int(a.substr(6))
		if a.begins_with("--start="): first = int(a.substr(8))
		if a.begins_with("--lang="): T.use(a.substr(7)); Game.settings.lang = a.substr(7)
		if a.begins_with("--size="): win = Vector2i(int(a.substr(7).split("x")[0]), int(a.substr(7).split("x")[1]))
	OS.low_processor_usage_mode = false
	T.watch = {}
	Game.settings.sounds = false
	Game.settings.edge = false # the real mouse may lie anywhere
	Game.settings.scale = zoom
	Game.settings.autosave = false
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = win
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var app: App = load("res://src/ui/main.tscn").instantiate()
	add_child(app)
	app.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await _shot("title")
	app.dialog("Found a company", Title.new_game, 640.0)
	await _shot("new-company")
	app.close_dialog()
	var w := World.create({"name": "Kestane AI", "founder": "Deniz Aksoy", "seed": 5, "mark": 0, "color": "257de0", "start": first, "alone": first < Era.LAST, "focus": "data"})
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--open="): # a saved game, copied here first
			DirAccess.make_dir_recursive_absolute(Saves.root)
			DirAccess.copy_absolute(a.substr(7), Saves.root + "/opened.db")
			w = Saves.read("opened").w
			day = int(w.day)
	for i in (day if int(w.day) == 0 else 0):
		World.tick(w)
		if int(w.day) % 7 == 1:
			Bot.expert(w)
			Bot.week(w)
	if day > 0:
		w.auto.unlocked = maxi(int(w.auto.unlocked), 1)
		w.auto.level = maxi(int(w.auto.level), 1)
		if w.contracts.is_empty(): w.contracts.append(Contracts.make(w))
		Staff.post_vacancy(w, "developer", 1)
		if int(w.co.stage) >= 1: Events.start(w, "conference")
		for i in 8: World.tick(w)
		if w.programs.is_empty() and w.models:
			Models.begin(w, Models.design(w, w.models[-1]))
			Infra.set_cloud(w, maxf(w.infra.cloud, 20.0))
			for i in 70:
				World.tick(w)
				if w.programs and w.programs[-1].log.size() > 12: break
		if w.deployments: Hosting._fail(w, w.deployments[0])
		if w.data_jobs.is_empty(): Data.begin(w, "clean", int(Data.usable(w)[0].id))
	Game.w = w
	Game.slot = "screens"
	Game._begin()
	for s in ["campus", "home", "progress", "news", "depts", "dept", "people", "person", "hiring", "research", "hardware", "data", "models", "design", "training", "registry", "model", "bench", "hosting", "shop", "products", "contracts", "infra", "market", "rivals", "rival", "world", "finance", "investors", "autonomy"]:
		app.go(s, {"dept": "ml", "person": int(w.staff[1].id), "rival": "helion", "model": int(w.models[-1].id) if w.models else 0}.get(s))
		await _shot(s)
	app.go("campus")
	Game.speed = 2
	for i in 90: await get_tree().process_frame
	Game.speed = 0
	await _shot("campus-live")
	app.world.choose("person", int(w.staff[1].id))
	await _shot("campus-person")
	app.world.choose("item", int(w.campus.items.filter(func(x): return x.kind == "desk")[0].id))
	await _shot("campus-desk")
	app.world.choose("room", int(w.campus.rooms[0].id))
	await _shot("campus-room")
	app.start_building()
	for t in [["select", ""], ["room", "office"], ["hole", "window"], ["item", "desk"], ["print", "office4"], ["erase", ""]]:
		app.world.builder.choose(t[0], t[1])
		for i in (70 if t[0] == "item" else 3): await get_tree().process_frame
		app.redraw()
		await _shot("build-" + t[0])
	# one more floor, from every side
	app.world.set_level(Campus.floors(app.world.builder.draft))
	await _shot("build-floor")
	app.leave_building()
	app.world.set_level(9)
	await _shot("campus-roof")
	app.world.set_level(0)
	# data centres: a ready-made one, and an empty site while something is built on it
	for k in ["centre", "plot"]:
		w.infra.sites.append(Centre.found(w, k, w.co.region, 0, 0, true))
		var id := int(w.infra.sites[-1].id)
		app.visit(id)
		if k == "centre":
			Centre.crew_change(w, id, true)
			app.redraw()
		await _shot("site-" + k)
		for kind in (["pod", "trafo", "console"] if k == "centre" else []):
			app.world.choose("item", int(Centre.plan(w, id).items.filter(func(x): return x.kind == kind)[0].id))
			await _shot("site-" + kind)
		app.start_building()
		for t in [["room", "server"], ["item", "pod"], ["print", "dc16"]]:
			app.world.builder.choose(t[0], t[1])
			for i in 40: await get_tree().process_frame
			app.redraw()
			await _shot("site-%s-%s" % [k, t[0]])
		app.leave_building()
	app.go("hardware")
	await _shot("hardware-sites")
	app.visit(0)
	for d in [["dlg-dataset", func(): Lab.create(app, w)], ["dlg-trade", func(): Lab.trade(app, w)], ["dlg-report", func(): Studio.report(app, w, w.runs[-1]) if w.runs else app.open_settings()], ["dlg-offer-it", func(): Work.create(app, w, "private")], ["dlg-product", func(): Work.create(app, w)], ["dlg-offer", func(): People.offer(app, w, int(w.candidates[0].id)) if w.candidates else app.open_settings()], ["dlg-settings", app.open_settings]]:
		d[1].call()
		await _shot(d[0])
		app.close_dialog()
	if T.lang != "en":
		var words := []
		var plain := RegEx.create_from_string("^[A-Za-z][a-z]{2,}( [a-z]+)*$") # names of people and companies are fine
		var own := RegEx.create_from_string("\\b(the|is|are|of|and|to|by|with|for|it|at|your|you|this|can|no|not|choose|people|days|months)\\b")
		for x in T.watch:
			if own.search(x): print("NOT TRANSLATED ", x)
			elif plain.search(x): words.append(x)
		if words: print("maybe: ", ", ".join(words))
	print("every screen opened, day ", day)
	get_tree().quit()

func _shot(name: String) -> void:
	for i in 3: await get_tree().process_frame
	var app: App = get_child(0)
	if app._holder != null and is_instance_valid(app._holder):
		var over: float = app._holder.get_combined_minimum_size().x - (app.size.x - 212.0) # the frame grows with its content: measure the window
		if app._overlay != null:
			over = maxf(over, app._dialog_body.get_combined_minimum_size().x + 60.0 - app.size.x)
		if over > 0.5 or app._top.get_combined_minimum_size().x > app.size.x - 212.0:
			print("TOO WIDE %s by %d" % [name, over])
	if shots != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [shots, name])
