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
	if OS.get_cmdline_user_args().has("--weather"):
		await _weather(app, w)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--estate"): # data centres with tenants, failures and everything around them
		await _estate(app, w)
		get_tree().quit()
		return
	var world_only := OS.get_cmdline_user_args().has("--world")
	var only := OS.get_cmdline_user_args().has("--long")
	for s in [] if world_only else ["energy", "hardware", "design", "research"] if only else ["campus", "home", "progress", "news", "depts", "dept", "people", "person", "hiring", "research", "hardware", "energy", "data", "models", "design", "training", "registry", "model", "bench", "hosting", "shop", "products", "contracts", "infra", "market", "rivals", "rival", "world", "finance", "investors", "autonomy"]:
		app.go(s, {"dept": "ml", "person": int(w.staff[1].id), "rival": "helion", "model": int(w.models[-1].id) if w.models else 0}.get(s))
		await _shot(s)
		if OS.get_cmdline_user_args().has("--long") and s in ["energy", "hardware", "design", "research"]: # the lower parts of long pages
			var roll: ScrollContainer = app.find_children("*", "ScrollContainer", true, false).filter(func(x): return x.is_visible_in_tree() and x.size.x > 700.0)[0]
			for k in 3:
				roll.scroll_vertical = int((k + 1) * (roll.size.y - 60.0))
				await _shot("%s-%d" % [s, k + 2])
	if w.products and not only:
		app.go("products")
		var p: Dictionary = w.products[0]
		Chooser.open(app, w, int(p.model), {"segment": p.segment, "title": T.t("Which model should {name} run on?", {"name": p.name})}, func(_id): pass)
		await _shot("dlg-model")
		app.ui_state["chooser"] = Rnd.model(w, int(p.model)).name
		app.redraw_dialog()
		await _shot("dlg-model-all")
		app.close_dialog()
	if OS.get_cmdline_user_args().has("--pages"):
		get_tree().quit()
		return
	if only:
		get_tree().quit()
		return
	for j in Tasks.jobs(w): # some people have a task of their own
		Tasks.send_best(w, j.kind, j.id, 2)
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
	for t in [["select", ""], ["room", "office"], ["hole", "window"], ["item", "desk"], ["print", "wing_start"], ["erase", ""]]:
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
	w.fin.cash += 5e6
	print("panels: '", Energy.cover_roof(w, 0), "'")
	app.world.sync(w)
	app.redraw()
	await _shot("campus-solar")
	app.world.set_level(0)
	app.world.heat = true
	app.world.sync(w)
	app.redraw()
	await _shot("campus-heat")
	app.world.heat = false
	app.go("energy")
	await _shot("energy-solar")
	app.go("campus")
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
		for t in [["room", "server"], ["item", "pod"], ["print", "wing_dc"]]:
			app.world.builder.choose(t[0], t[1])
			for i in 40: await get_tree().process_frame
			app.redraw()
			await _shot("site-%s-%s" % [k, t[0]])
		app.leave_building()
	# everything that stands outside
	var far: Dictionary = w.infra.sites[-1]
	var plan: Dictionary = far.plan.duplicate(true)
	var land := Campus.bounds(plan)
	for z in range(land.position.y + 10, land.end.y - 16): # a whole block behind the gatehouse
		for x in range(land.position.x + 2, land.end.x - 22):
			if plan.rooms.size() < 6:
				var draft := plan.duplicate(true)
				if Campus.stamp(draft, Build.BLUEPRINTS.wing_dc, x, z, 0) == "":
					plan = draft
	for k in ["reactor", "mill_2", "mill_2", "substation", "field", "field", "megabatt", "megabatt", "tower", "mill", "garden", "solar_3", "solar_3", "solar_3"]:
		var there := false
		for z in range(land.position.y + 1, land.end.y - 9):
			for x in range(land.position.x + 1, land.end.x):
				if not there and Campus.place(plan, k, x, z, 0) == "":
					there = true
		if not there: print("no place for ", k)
	far.plan = plan
	Campus.settle(w)
	app.visit(int(far.id))
	app.world.sync(w)
	app.world.rig.look_at_land(plan, false)
	app.redraw()
	await _shot("site-power")
	if world_only:
		get_tree().quit()
		return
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

## The building in every weather, and the places where nobody else builds.
func _weather(app: App, w: Dictionary) -> void:
	app.go("campus")
	for k in 4: await get_tree().process_frame
	var had := {}
	for d in range(int(w.day), int(w.day) + 800):
		var r: String = w.co.region
		var what := Energy.weather(r, d) + "-" + Energy.season(r, d)
		if had.has(what) or not Energy.weather(r, d) in ["snow", "storm", "heat", "clear"] or had.size() > 5:
			continue
		had[what] = true
		w.day = d
		app.world.sync(w)
		app.redraw()
		for k in 130: await get_tree().process_frame
		await _shot("sky-" + what)
	w.co.stage = 4
	for k in ["polar", "desert", "deep", "mine"]:
		var s := Centre.found(w, k, w.co.region, 0, 0, true)
		w.infra.sites = [s]
		app.visit(int(s.id))
		app.world.sync(w)
		app.redraw()
		for i in 130: await get_tree().process_frame
		await _shot("place-" + k)
		app.visit(0)

func _estate(app: App, w: Dictionary) -> void:
	w.co.stage = 4
	w.fin.cash += 9e7
	w.fin.paid_in += 9e7
	for d in w.depts:
		w.depts[d].open = true
	for i in 5:
		w.staff.append(Staff.make_person(w, "infra_engineer", 1 + i % 3))
	Staff.recount(w)
	w.energy.deals.append({"id": World.id(w), "kind": "grid", "type": "large", "region": w.co.region, "kw": 30000.0, "month": 2.8, "rate": 0.13, "ready": 0, "until": 99999})
	w.infra.sites.append(Centre.found(w, "centre", w.co.region, 0, 0, true))
	var s: Dictionary = w.infra.sites[-1]
	var id := int(s.id)
	Cloud.start(w, "Kestane Cloud")
	s["cert"] = 2
	s["cert_until"] = int(w.day) + 500
	for i in 420:
		World.tick(w)
		if i % 7 == 0 and i < 390:
			for o in Cloud.of(w).offers.duplicate():
				Cloud.accept(w, int(o.id), id if not o.has("cu") else 0)
	Ops.set_auto(w, false)
	var racks: Array = s.plan.items.filter(func(i): return i.kind == "pod")
	Ops.fail(w, id, racks[5], "psu")
	Ops.fail(w, id, racks[racks.size() - 4], "cable")
	Ops.fail(w, id, s.plan.items.filter(func(i): return i.kind == "chiller")[0], "pump")
	var e: Dictionary = Ops.crew(w)[0]
	Centre.post(w, int(e.id), id)
	Ops.send(w, int(Ops.of(w).jobs[-1].id), int(e.id))
	for i in 1: World.tick(w)
	Net.lay(w, "own", w.co.region, "pacific")
	Net.lay(w, "lease", w.co.region, "atlantic")
	Net.lay(w, "lease", "atlantic", "southern")
	for l in Net.of(w).links: l.ready = 0
	Net.set_pop(w, "atlantic", 2)
	Net.set_pop(w, "continental", 1)
	Net.set_shield(w, 2)
	for i in 4: Net.attack(w)
	var chip := Chips.blank()
	chip.name = "Kestane C1"
	chip.area = "large"
	Chips.begin(w, chip)
	Chips.of(w).project.merge({"state": "samples", "tries": 1, "result": {"speed": 0.93, "watts": 1.08, "yield": 0.41, "flaw": false}}, true)
	Chips.release(w)
	Chips.of(w).made[0].stock = 260
	app.go("chips")
	await _shot("chips-new")
	chip.name = "Kestane C2"
	chip.focus = "serve"
	chip.node = "next"
	Chips.begin(w, chip)
	Chips.of(w).project.merge({"state": "samples", "tries": 1, "result": {"speed": 0.88, "watts": 1.12, "yield": 0.35, "flaw": true}}, true)
	w.rnd.active = C.TOPICS.keys().filter(func(k): return Rnd.available(w, k))[0]
	Tasks.send_best(w, "research", 0, 3)
	Tasks.send_best(w, "repair", 0, 2)
	World.tick(w)
	app.go("stock")
	await _shot("stock-before")
	Stock.of(w).state = "open"
	Stock.of(w).until = int(w.day) + 60
	app.go("stock")
	await _shot("stock-open")
	w.fin.history.append({"day": int(w.day) - 5, "income": 9e6, "profit": 2e6, "costs": 7e6, "mrr": 8e6, "cash": 1e8, "lines": {}, "valuation": 5e8, "customers": 1.0, "staff": 9, "reputation": 50.0, "share": 0.1, "capability": 40.0, "churn": 0.0, "budgets": {}, "operating": 0.0, "investing": 0.0, "financing": 0.0, "cash_open": 0.0, "equipment": 0.0, "debt": 0.0, "depreciation": 0.0})
	w.co.reputation = 90.0
	Stock.list(w, 0.15, "low")
	for i in 200:
		Stock._price(w)
		w.day += 1
		Stock.daily(w)
	w.stock.raider = w.rivals[0].id
	w.invest.owners[w.rivals[0].name] = 0.08
	Startups.appear(w, ["team", "customers"])
	Startups.appear(w, ["topic", "data"])
	Startups.bid(w, int(w.startups.list[-1].id), w.startups.list[-1].ask)
	app.go("promo")
	await _shot("promo-0")
	if Products.live(w):
		var pr: Dictionary = Products.live(w)[0]
		Promo.start_ad(w, "video", pr.segment, 60000.0, 6)
		Promo.start_ad(w, "search", pr.segment, 30000.0, 3)
		Promo.plan(w, int(pr.id), "hall", "bold", int(w.staff[0].id), 40)
		w.promo.show.work_done = 15.0
		app.go("promo")
		await _shot("promo")
		w.promo.show.work_done = 20.0
		Promo._evening(w, w.promo.show)
		w.promo.told = 0
		w.promo.shows[0].points = 84.0
		Showroom.evening(app, w, w.promo.shows[0])
		await _shot("evening")
		app.close_dialog()
	Crisis.start(w, "answer")
	w.crisis.told = int(w.crisis.open.day)
	Showroom.crisis(app, w)
	await _shot("crisis")
	app.close_dialog()
	Crisis.decide(w, 1)
	app.go("world")
	await _shot("world")
	for x in ["stock", "startups", "tasks", "chips", "cloud", "ops", "net"]:
		app.go(x)
		await _shot(x)
		var roll: ScrollContainer = app._scroll
		roll.scroll_vertical = int(roll.size.y - 60.0)
		await _shot(x + "-2")
	app.visit(id)
	app.world.sync(w)
	Game.speed = 2
	for i in 240: await get_tree().process_frame
	Game.speed = 0
	await _shot("site-alarm")
	app.world.choose("item", int(racks[racks.size() - 4].id))
	await _shot("site-rack")
