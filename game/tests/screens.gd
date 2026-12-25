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
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--season="): # the next fine days of that time of the year
			while Energy.season(w.co.region, int(w.day)) != a.substr(9) or range(4).any(func(k): return Energy.weather(w.co.region, int(w.day) + k) != "clear"):
				w.day += 1
	if w.has("race"): w.race.told = "" # its window would lie on every picture
	Game.w = w
	Game.slot = "screens"
	Game._begin()
	if OS.get_cmdline_user_args().has("--weather"):
		await _weather(app, w)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--next"): # everything that came with 0.12
		await _next(app, w)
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

func _next(app: App, w: Dictionary) -> void:
	w.co.stage = 4
	w.fin.cash += 9e8
	w.fin.paid_in += 9e8
	for d in w.depts:
		w.depts[d].open = true
	for r in ["scientist", "scientist", "scientist", "scientist", "infra_engineer", "marketer", "lawyer", "seller"]:
		w.staff.append(Staff.make_person(w, r, 2))
	Staff.recount(w)
	World.tick(w)
	w.cfg.events = 0.0 # no windows in front of the pictures
	w.crisis.open = {}
	w.race.told = ""
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="): only = a.substr(7)
	for part in ["race", "talk", "robots", "founder", "life", "abroad", "pacts", "state", "arena", "photo", "beyond", "former", "social", "guard", "looks", "crew", "stage", "commons", "museum", "fund", "ways", "stats", "tour", "persona", "paper", "abode", "daughters", "nature", "globe", "cables", "menu"]:
		if only == "" or part in only.split(","):
			await call("_n_" + part, app, w)

func _n_race(app: App, w: Dictionary) -> void:
	app.go("race")
	await _shot("race-0")
	Race._begin(w)
	w.race.told = ""
	app.go("race")
	await _shot("race-1")
	Race.join(w)
	for i in 14:
		w.race.history.append({"day": int(w.day) + i * 30, "go": i * 4.0, "safe": i * 3.1, "rival": 4.0 + i * 3.6})
	w.race.go = 56.0
	w.race.safe = 43.0
	app.go("race")
	await _shot("race-2")
	for e in Race.ENDS:
		w.race.end = e
		w.race.end_rival = "Lumo Studio"
		if e in ["golden", "council", "throne", "off", "storm", "escape"]:
			Finale.ending(app, w)
			await _shot("end-" + e)
			app.close_dialog()
	w.race.end = "council"
	app.go("story")
	await _shot("story")
	w.race = Race.fresh()

func _n_talk(app: App, w: Dictionary) -> void:
	var m: Dictionary = w.models[-1]
	for d in m.skills: m.skills[d] += 14.0
	var log := []
	for k in ["sum", "poem", "river", "cook"]:
		var a := Talk.ask(w, int(m.id), k)
		log.append({"ask": k, "text": a.text, "vars": a.vars, "level": a.level, "slip": a.slip, "born": Time.get_ticks_msec() - 90000, "rival": {}})
	app.ui_state["chat"] = {int(m.id): log}
	app.go("talk", int(m.id))
	await _shot("talk")

func _n_robots(app: App, w: Dictionary) -> void:
	var m: Dictionary = w.models[-1]
	app.go("robots")
	await _shot("robots-0")
	var k := 0
	for x in [["Findik", "helper", "wheels"], ["Usta", "mender", "tracks"], ["Ayse", "carer", "legs"]]:
		Robots.of(w).made.append({"id": 900 + k, "name": x[0], "kind": x[1], "body": x[2], "grade": ["solid", "solid", "fine"][k], "model": m.id, "skill": 55.0, "day": 0, "stock": 240, "make": 60, "ask": 1.0, "sold": 1200, "flaw": k == 0, "known": k == 0, "back": 0})
		k += 1
	w.robots.line = 2
	w.robots.own = [{"made": 900, "place": 0, "n": 3}]
	app.go("robots")
	await _shot("robots")
	app.go("campus")
	app.world.sync(w)
	Game.speed = 2
	for i in 200: await get_tree().process_frame
	Game.speed = 0
	app.world.rig.far = 11.0
	for x in app.world.walkers.list:
		app.world.rig.focus(x.node.position)
		break
	for i in 60: await get_tree().process_frame
	await _shot("robots-3d")

func _n_founder(app: App, w: Dictionary) -> void:
	Founder.person(w).look = Look.pack({"skin": 1, "hair": 1, "cut": 3, "shirt": 4, "glasses": 1, "beard": 1})
	w.founder.past = "lab"
	w.founder.fame = 34.0
	for id in ["curious", "reader", "listener", "speaker"]: Founder.learn(w, id)
	Founder.begin(w, "book")
	Founder._log(w, "An interview.")
	app.go("founder")
	await _shot("founder")
	You.mirror(app, w)
	await _shot("mirror")
	app.close_dialog()
	app.go("campus")
	app.world.sync(w)
	app.world.crowd.forget(int(Founder.person(w).id))
	app.world.sync(w)
	Game.speed = 2
	for i in 60: await get_tree().process_frame
	Game.speed = 0
	app.world.choose("person", int(Founder.person(w).id))
	app.world.rig.far = 9.0
	app.world.rig.focus(app.world.crowd.people[int(Founder.person(w).id)].node.position)
	for i in 80: await get_tree().process_frame
	await _shot("founder-3d")

func _n_life(app: App, w: Dictionary) -> void:
	app.go("life")
	await _shot("life-0")
	for k in ["food", "kids", "sport"]: Life.set_perk(w, k, true)
	Life.set_home(w, 1)
	Life.party(w, "trip")
	Life.adopt(w, "Pamuk", 0)
	app.go("life")
	await _shot("life")
	app.go("campus")
	app.world.sync(w)
	Game.speed = 2
	for i in 260: await get_tree().process_frame
	Game.speed = 0
	app.world.building.low = true
	app.world.building.refresh()
	app.world.choose("cat", 1)
	app.world.rig.yaw += PI # it likes to sit behind a wall
	app.world.rig.pitch = deg_to_rad(60.0)
	app.world.rig.focus(app.world.walkers.list[0].node.position, 7.0)
	for i in 80: await get_tree().process_frame
	print("cat at ", app.world.walkers.list[0].node.global_position, " on the screen ", app.world.rig.camera.unproject_position(app.world.walkers.list[0].node.global_position), " visible ", app.world.walkers.list[0].node.is_visible_in_tree())
	await _shot("cat-3d")

func _n_abroad(app: App, w: Dictionary) -> void:
	for r in ["pacific", "atlantic"]:
		if not w.infra.regions.has(r): w.infra.regions.append(r)
	w.branches.append(Abroad.make(w, "pacific", 1, 0))
	var b: Dictionary = w.branches[0]
	b.ready = true
	for k in 14: Abroad.hire(w, int(b.id), Abroad.ROLES[k % 5], 1)
	app.go("infra")
	await _shot("abroad-0")
	var roll: ScrollContainer = app.find_children("*", "ScrollContainer", true, false).filter(func(x): return x.is_visible_in_tree() and x.size.x > 700.0)[0]
	roll.scroll_vertical = 5000
	await _shot("abroad")
	app.visit(int(b.id))
	app.world.sync(w)
	Game.speed = 2
	for i in 160: await get_tree().process_frame
	await _shot("abroad-day")
	Game.speed = 0
	app.world.hour = 14.0
	for i in 60: await get_tree().process_frame
	await _shot("abroad-night")
	app.start_building()
	await _shot("abroad-build")
	app.leave_building()
	app.world.hour = 10.0
	app.visit(0)

func _n_pacts(app: App, w: Dictionary) -> void:
	var o := Pacts.of(w)
	var ids: Array = w.rnd.done
	for k in mini(4, ids.size()):
		o.mine.append({"topic": ids[k], "day": 0, "ready": int(w.day) + 40, "granted": k != 3, "until": int(w.day) + 2000, "use": ["sell", "keep", "open", "sell"][k]})
	o.theirs.append({"topic": ids[-1], "rival": w.rivals[1].id, "until": int(w.day) + 900, "paid": true})
	Pacts._begin_suit(w, "ours", w.rivals[0].id, ids[1])
	Pacts._begin_suit(w, "theirs", w.rivals[2].id, ids[-1])
	o.deals.append({"rival": w.rivals[1].id, "kind": "study", "day": 0, "until": int(w.day) + 200})
	app.go("pacts")
	await _shot("pacts")
	var roll: ScrollContainer = app.find_children("*", "ScrollContainer", true, false).filter(func(x): return x.is_visible_in_tree() and x.size.x > 700.0)[0]
	roll.scroll_vertical = 800
	await _shot("pacts-2")

func _n_state(app: App, w: Dictionary) -> void:
	var n := Nation.of(w)
	n.laws = ["privacy", "energy", "fund"]
	n.bill = {"law": "permit", "end": false, "day": int(w.day) - 30, "until": int(w.day) + 45, "push": 0.0, "tries": 1}
	n.vote = int(w.day) + 300
	Nation._offer(w)
	Nation.note(w, "This is law now: {law}.", {"law": "=" + Nation.LAWS.fund.name})
	app.go("state")
	await _shot("state")
	var roll: ScrollContainer = app.find_children("*", "ScrollContainer", true, false).filter(func(x): return x.is_visible_in_tree() and x.size.x > 700.0)[0]
	roll.scroll_vertical = 800
	await _shot("state-2")

func _n_arena(app: App, w: Dictionary) -> void:
	var m: Dictionary = w.models[-1]
	for d in m.skills: m.skills[d] += 22.0
	app.go("arena")
	await _shot("arena-0")
	Arena.enter(w, int(m.id))
	Arena.play(w)
	w.arena.told = 0
	app.go("arena")
	await _shot("arena")
	Ring.watch(app, w)
	for i in 260: await get_tree().process_frame
	await _shot("arena-live")
	for x in app.find_children("*", "Bout", true, false): x._t = 200.0
	await _shot("arena-end")
	app.close_dialog()

func _n_former(app: App, w: Dictionary) -> void:
	w.alumni.clear()
	for i in 7:
		var e: Dictionary = w.staff[-1 - i]
		e.hired = int(w.day) - 700
		e.morale = 20.0 + i * 13.0
		Staff._leave(w, e, ["left", "fired", "offer"][i % 3], "Helion Labs" if i % 3 == 2 else "")
	Alumni._found(w, w.alumni[0])
	Alumni._found(w, w.alumni[4])
	Alumni.invest(w, int(w.alumni[4].id))
	w.alumni[6].wants = true
	app.go("former")
	await _shot("former")

func _n_social(app: App, w: Dictionary) -> void:
	w.social.followers = 48200.0
	for i in 5: w.social.history.append([int(w.day) - 150 + i * 30, 9000.0 + i * i * 2300.0, 60.0])
	var v := {"company": w.co.name, "product": Products.live(w)[0].name if Products.live(w) else "Kivi", "cat": "Pamuk", "founder": w.co.founder, "rival": "Helion Labs"}
	for k in ["bad", "cat", "happy", "outage", "fear", "rival"]: Social.write(w, k, v)
	Social.answer(w, int(w.social.posts[2].id), "sorry")
	Social.answer(w, int(w.social.posts[4].id), "joke")
	Social.send(w, "photo")
	app.go("social")
	await _shot("social")

func _n_guard(app: App, w: Dictionary) -> void:
	for i in w.staff.size(): w.staff[i].hired = maxi(0, int(w.day) - 40 - i * 53 % maxi(60, int(w.day)))
	for k in ["keys", "lessons"]: Guard.set_on(w, k, true)
	Guard.infect(w)
	w.guard.mole.known = true
	for i in 2: Guard._clue(w)
	Guard.cross(w, int(w.guard.mole.list[0].id))
	Guard.note(w, "A false invoice came by mail. Somebody asked twice.")
	w.guard.known["helion"] = {"day": int(w.day), "cap": 61.0, "progress": 0.4, "cash": 4e8, "staff": 700.0}
	app.go("guard")
	await _shot("guard")

func _n_looks(app: App, w: Dictionary) -> void:
	app.go("campus")
	var c: Dictionary = w.campus
	Style.set_part(c, "wall", "brick")
	Style.set_part(c, "roof", "lawn")
	Style.set_part(c, "sign", "light")
	for i in mini(8, c.rooms.size()):
		Style.paint(c, int(c.rooms[i].id), Style.PAINTS[1 + i])
		Style.lay(c, int(c.rooms[i].id), Style.TILES.keys()[1 + i % 5])
	var b := Campus.bounds(c)
	var stand := func(k: String, from: Vector2i) -> void:
		for x in range(from.x, b.end.x - 5):
			for z in range(from.y, b.end.y - 1):
				if Campus.place(c, k, x, z, 0) == "": return
	var z0 := b.end.y - 12
	for k in ["y_fountain", "y_statue", "y_art", "y_flag", "y_tree", "y_tree", "y_bed", "y_bed", "y_hedge", "y_lamp", "y_bikes", "y_car", "y_car", "y_grill", "garden", "y_tree"]:
		stand.call(k, Vector2i(b.position.x + 2, z0))
	Campus.settle(w)
	app.world._key = ""
	app.world.sync(w)
	app.world.set_level(9)
	app.world.rig.pitch = deg_to_rad(33.0)
	app.world.hour = 12.0
	for i in 70: await get_tree().process_frame
	await _shot("looks-day")
	app.world.hour = 22.0
	for i in 40: await get_tree().process_frame
	await _shot("looks-night")
	app.world.hour = 12.0
	app.world.set_level(0)
	app.start_building()
	app.world.builder.choose("looks", "wall")
	app.redraw()
	for i in 40: await get_tree().process_frame
	await _shot("looks-builder")
	app.world.builder.choose("select", "")
	app.world.choose("room", int(c.rooms[1].id))
	app.redraw()
	await _shot("looks-room")
	app.leave_building()

func _n_crew(app: App, w: Dictionary) -> void:
	for x in [["support", 4], ["software", 3], ["marketing", 1]]:
		Crew.assign(w, x[0], int(Crew.best(w, x[0]).get("id", 0)), 1)
	w.campus.fx["minds"] = 16
	Crew.assign(w, "support", int(Crew.best(w, "support").get("id", 0)), 8)
	Crew.set_care(w, "support", "free")
	for t in w.crew.teams: Crew.slip(w, t)
	app.go("crew")
	await _shot("crew")

func _n_stage(app: App, w: Dictionary) -> void:
	var live := Products.live(w)
	if live.is_empty(): return
	app.go("promo")
	await _shot("stage-plan")
	w.promo.show = {}
	live[0]["shown"] = -999
	print("plan: ", Promo.plan(w, int(live[0].id), "hall", "honest", int(w.staff[0].id), 7, true))
	w.promo.show.work_done = w.promo.show.work * 0.9
	Promo._curtain(w, w.promo.show)
	app.take_stage()
	for k in Promo.ORDER.size():
		for i in 90: await get_tree().process_frame
		await _shot("stage-%d-%s" % [k, Promo.ORDER[k]])
		var way: String = {"open": "quiet", "demo": "live", "rivals": "none", "claim": "bold", "end": "team"}[Promo.ORDER[k]]
		w.promo.stage.mood = 88.0 if k > 1 else 60.0
		app.podium._go(way)
		if k == 4: app.podium._mood = 95.0; app.podium._paper.emitting = true
		for i in 70 if k != 4 else 260: await get_tree().process_frame
		if k in [1, 4]: await _shot("stage-%d-answer" % k)
		if k < 4: app.podium._ask()
	app.leave_stage()
	w.promo.told = 0

func _n_commons(app: App, w: Dictionary) -> void:
	Commons.give(w, int(w.models[-1].id), "people")
	if w.models.size() > 1: Commons.give(w, int(w.models[-2].id), "free")
	for i in 400:
		w.day = int(w.day) + 1
		Commons.daily(w)
		if i % 30 == 0: Commons.monthly(w)
	app.go("commons")
	await _shot("commons")

func _n_museum(app: App, w: Dictionary) -> void:
	app.go("museum")
	await _shot("museum-empty")
	var c: Dictionary = w.campus
	var b := Campus.bounds(c)
	var done := false
	for z in range(b.end.y - 12, b.position.y, -1):
		for x in range(b.position.x + 2, b.end.x - 16):
			if not done and Campus.add_room(c, "museum", x, z, 14, 10) == "": done = true
	var r: Dictionary = c.rooms[-1]
	var q := Campus.box_of(r)
	print("museum room ", done, " ", r.kind, " ", q)
	if w.robots.made.is_empty(): w.robots.made.append({"id": 9001, "name": "Bolt", "kind": "helper", "body": "wheels", "grade": "solid", "sold": 0, "flaw": "", "price": 0.0})
	for x in [["m_photos", 1, 0], ["m_photos", 2, 0], ["m_cups", 5, 0], ["m_photos", 7, 0], ["m_photos", 9, 0], ["m_first", 2, 4], ["m_globe", 6, 4], ["m_robot", 10, 4], ["m_model", 5, 7], ["m_chip", 8, 7]]:
		var why := Campus.place(c, x[0], q.position.x + x[1], q.position.y + x[2], 0)
		if why != "": print(x, " ", why)
	Campus.settle(w)
	w.co.reputation = 60.0
	for i in 14: Museum.monthly(w)
	app.go("museum")
	await _shot("museum")
	app.go("campus")
	app.world._key = ""
	app.world.sync(w)
	app.world.set_level(0)
	app.world.hour = 12.0
	app.world.choose("room", int(r.id))
	app.world.rig.goal = Vector3(q.get_center().x, 0, q.get_center().y)
	app.world.rig.far = 15.0
	app.world.rig.pitch = deg_to_rad(38.0)
	Game.speed = 1
	for i in 400: await get_tree().process_frame
	Game.speed = 0
	await _shot("museum-room")
	app.world.rig.far = 8.0
	app.world.rig.pitch = deg_to_rad(24.0)
	for i in 60: await get_tree().process_frame
	await _shot("museum-close")

func _n_fund(app: App, w: Dictionary) -> void:
	app.go("fund")
	await _shot("fund-new")
	Fund.found(w, "Kestane Vakfı")
	Fund.set_gift(w, 40000.0)
	for k in Fund.WORKS:
		w.fund.done.append({"kind": k, "day": int(w.day) - 200})
	w.fund.pot = {"forest": 20000.0, "school": 90000.0}
	app.go("fund")
	await _shot("fund")
	await _outside(app, w, "fund")

func _n_ways(app: App, w: Dictionary) -> void:
	Ways.set_bus(w, 1)
	w.day = maxi(int(w.day), int((2020.0 - first) * 365.25))
	Era.use(w)
	Ways.set_drones(w, true)
	w.ways.metro = "work"
	w.ways.ready = int(w.day) + 100
	app.go("ways")
	await _shot("ways")
	await _outside(app, w, "ways-pit")
	w.ways.metro = "open"
	await _outside(app, w, "ways-open")

## The street in front of the building, and what stands beside it.
func _outside(app: App, w: Dictionary, name: String) -> void:
	app.go("campus")
	app.world.sync(w)
	app.world.set_level(9)
	app.world.hour = 11.0
	var b := Campus.bounds(w.campus)
	var rig: Rig = app.world.rig
	Game.speed = 1
	var at := []
	if name == "fund":
		for q in Town.sites(w, w.campus): at.append(q)
	else:
		at = [["door", app.world.town._door]]
	for x in at:
		w.race.told = ""
		rig.limits = Rect2(b).grow(160.0)
		rig.goal = Vector3(x[1], 0, b.end.y - (10.0 if name == "fund" else 0.0))
		rig.far = 38.0 if name == "fund" else 52.0
		rig.yaw = 0.0
		rig.pitch = deg_to_rad(24.0)
		if app.world.town._bus: app.world.town._bus.x = app.world.town._stop + 14.0
		else: app.world.town._pause = 0.0
		for d in app.world.town._drones: d.t = 7.0
		for i in 60: await get_tree().process_frame
		if app.world.town._bus: app.world.town._bus.x = app.world.town._stop + 6.0
		for c in app.world.traffic._cars: # nobody stands where the bus was put
			if c.way < 0.0: c.x = app.world.traffic._free(c.x, c.way, c.node)
		for i in 330: await get_tree().process_frame
		await _shot("%s-%s" % [name, x[0]])
	Game.speed = 0

func _n_stats(app: App, w: Dictionary) -> void:
	app.go("stats")
	await _shot("stats")

func _n_beyond(app: App, w: Dictionary) -> void:
	w.day = int(20.5 * 365.2425)
	w.co.stage = 5
	Era.use(w)
	AiTests.learn(w, ["reactors", "orbit", "quantum", "fusion", "moon", "light_chips"])
	for k in ["orbit", "moon"]:
		w.infra.sites.append(Centre.found(w, k, "atlantic", int(w.day) - 9, int(w.day), true))
	var plot := Centre.found(w, "plot", "atlantic", int(w.day) - 9, int(w.day), true)
	w.infra.sites.append(plot)
	var b := Campus.bounds(plot.plan)
	print("fusion: ", Campus.place(plot.plan, "fusion", b.position.x + 4, b.position.y + 6, 0))
	Centre.settle(plot)
	app.go("research")
	await _shot("later-tree")
	app.go("hardware")
	await _shot("later-hardware")
	app.go("campus")
	app.world.sync(w)
	for i in 3:
		app.visit(int(w.infra.sites[-3 + i].id)) if app.has_method("visit") else app.world.show_place(int(w.infra.sites[-3 + i].id))
		for k in 50: await get_tree().process_frame
		await _shot("later-%s" % ["orbit", "moon", "fusion"][i])
		if i < 2:
			app.world.rig.pitch = deg_to_rad(16.0)
			app.world.rig.yaw += 0.5
			for k in 50: await get_tree().process_frame
			await _shot("later-%s-low" % ["orbit", "moon"][i])

func _n_photo(app: App, w: Dictionary) -> void:
	w.album = []
	Album.monthly(w)
	app.go("campus")
	app.world.sync(w)
	app.world.traffic.deliver()
	var c: Dictionary = w.campus.duplicate(true)
	var b := Campus.bounds(c)
	for x in range(b.position.x + 2, b.end.x - 12):
		if Campus.stamp(c, Build.BLUEPRINTS.office4, x, b.position.y + 1, 0) == "": break
	Campus.build(w, c)
	w.day += 40
	Album.monthly(w)
	app.world.sync(w)
	Game.speed = 1
	for i in 330: await get_tree().process_frame
	await _shot("works")
	Game.speed = 0
	app.take_photos()
	app.world.hour = 22.0
	for i in 40: await get_tree().process_frame
	await _shot("photo-night")
	app.world.set_level(9)
	app.world.rig.pitch = deg_to_rad(24.0)
	for i in 60: await get_tree().process_frame
	await _shot("photo-roof")
	print("picture: ", (await app.photo.shoot(shots + "/taken") != ""))
	app.world.hour = 12.0
	app.photo.play()
	for i in 50: await get_tree().process_frame
	await _shot("film")
	for i in 600:
		await get_tree().process_frame
		if not app.photo.playing(): break
	app.leave_photo()
	await _shot("photo-after")
	app.start_building()
	app.world.builder.choose("print", "office4")
	app.ui_state["prints"] = "own"
	var whole := Share.floor_print(w.campus, 0, "Our house")
	if whole: w.campus.blueprints.append(whole) # some houses are too large for one print
	app.world.builder.draft.blueprints = w.campus.blueprints
	app.redraw()
	await _shot("plans")
	Site._bring(app, app.world.builder)
	await _shot("plans-2")
	app.close_dialog()
	app.leave_building()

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
	for x in ["stock", "startups", "chips", "cloud", "ops", "net"]:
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

# ---------- 0.15 ----------

func _n_tour(app: App, w: Dictionary) -> void:
	w.co.stage = maxi(4, int(w.co.stage))
	for r in w.rivals:
		var t0 := Time.get_ticks_usec()
		var g := Visits.house(w, r)
		var bad := Campus.trouble_ways(g.campus)
		print("%s: %d people, size %d, %d m2, %d shown, %d ms, %d bad places" % [r.name, int(r.staff), Visits.size_of(r), int(g.campus.fx.m2), g.staff.size(), (Time.get_ticks_usec() - t0) / 1000, bad.size()], " ", bad.slice(0, 3))
	print("era kept: ", Era.year)
	app.go("rival", w.rivals[0].id)
	await _shot("tour-door")
	for r in [w.rivals[0], w.rivals[3], w.rivals[1]]:
		app.take_tour(r.id)
		for i in 60: await get_tree().process_frame
		if app.tour == null:
			print("no visit to ", r.name)
			continue
		app.world.set_level(app.world.highest())
		await _shot("tour-%s-roof" % r.id)
		app.world.set_level(1)
		for i in 20: await get_tree().process_frame
		await _shot("tour-%s-up" % r.id)
		app.world.set_level(0)
		app.tour._look("server")
		app.tour._look("hall")
		for id in app.world.crowd.people.keys().slice(3, 6):
			app.world.choose("person", id)
			app.tour._talk(app.world.crowd.people[id].staff)
		for i in 40: await get_tree().process_frame
		await _shot("tour-%s-in" % r.id)
		if r == w.rivals[1]:
			for k in ["lab", "board", "boss", "desks"]: app.tour._look(k)
			await _shot("tour-out")
		app.leave_tour()
		await _shot("tour-%s-after" % r.id)
		app.close_dialog()
	app.go("guard")
	await _shot("tour-known")

func _n_persona(app: App, w: Dictionary) -> void:
	app.go("persona")
	await _shot("persona-new")
	var d := {"name": "Sybi", "shape": "cat", "eyes": "big", "mouth": "cat", "extra": "antenna", "color": "8d79d6", "light": "eaf4ff", "temper": "cheeky", "pitch": 0.6}
	print("adopt: ", Persona.adopt(w, d), " toys: ", Persona.sell_toys(w))
	app.forget("persona")
	w.persona.love = 71.0
	print("toys: ", Persona.sell_toys(w))
	for i in 30: Persona.weekly(w)
	app.redraw()
	await _shot("persona-on")
	var m: Dictionary = w.models.filter(func(x): return not x.retired)[-1]
	app.go("talk", int(m.id))
	app.ui_state["chat"] = {int(m.id): [{"ask": "hello", "text": Talk.ask(w, int(m.id), "hello").text, "vars": Talk.ask(w, int(m.id), "hello").vars, "level": 3, "slip": false, "born": 0, "rival": {}}]}
	app.redraw()
	await _shot("persona-talk")
	for p in Products.live(w).slice(0, 2):
		app.go("look", int(p.id))
		await _shot("design-%d" % int(p.id))
		app._drafts["look%d" % int(p.id)].now.merge({"glyph": "face", "page": "gallery", "style": "glass", "a": "f2b632", "b": "2a2f3a"}, true)
		app.redraw()
		await _shot("design-%d-other" % int(p.id))
	# eight figures side by side, outside
	var c: Dictionary = w.campus
	var b := Campus.bounds(c)
	for x in range(b.position.x, b.end.x):
		if Campus.place(c, "y_figure", x, b.end.y - 9, 0) == "":
			break
	app.go("campus")
	app.world.again()
	var it: Dictionary = c.items[-1]
	app.world.rig.focus(Vector3(it.x, 0, it.z), 14.0)
	for i in 60: await get_tree().process_frame
	await _shot("persona-figure")
	if Products.live(w):
		var p: Dictionary = Products.live(w)[0]
		w.promo.show = {}
		p["shown"] = -999
		Promo.plan(w, int(p.id), "hall", "honest", int(w.staff[0].id), 7, true)
		w.promo.show.work_done = w.promo.show.work * 0.9
		Promo._curtain(w, w.promo.show)
		app.take_stage()
		for i in 120: await get_tree().process_frame
		await _shot("persona-stage")
		app.leave_stage()
		w.promo.stage = {}
		w.promo.show = {}

func _n_paper(app: App, w: Dictionary) -> void:
	for i in 70:
		World.tick(w)
	w.crisis.open = {}
	w.race.told = ""
	print("issues: ", w.gazette.issues.map(func(i): return i.pages.map(func(p): return p.id)))
	for k in w.gazette.issues.size(): # the one with the most of our own in it
		if Gazette.STORIES[w.gazette.issues[k].pages[0].id].own: app.ui_state["issue"] = k
	app.go("paper")
	await _shot("paper-1")
	print("answer: ", Gazette.answer(w, "joke"))
	app.ui_state["issue"] = 2
	app.redraw()
	await _shot("paper-2")
	var i := 0
	for k in Gazette.CARTOONS:
		w.gazette.issues[i].cartoon = k
		i += 1
	for k in 8:
		app.ui_state["issue"] = k
		app.redraw()
		if k in [1, 3, 4, 5, 6, 7]: await _shot("paper-c%d" % k)

func _n_abode(app: App, w: Dictionary) -> void:
	w.abode.purse = 9e6
	for size in 4:
		if size > 0: print("move: ", Abode.move(w, size))
		var j := Abode.judge(w.abode.plan)
		print(Abode.HOMES[size].name, ": cosy ", roundi(j.cosy), " missing ", j.missing, " given ", w.abode.plan.items.size(), "/", Abode.PLANS[size].items.size(), " ways ", Campus.trouble_ways(w.abode.plan))
		for i in Abode.PLANS[size].items:
			if not w.abode.plan.items.any(func(x): return x.kind == i[0] and int(x.x) == i[1] and int(x.z) == i[2] and int(x.floor) == i[4]): print("   not placed: ", i)
		app.visit(Abode.HERE)
		app.world.hour = 21.0
		app.world.level = 0
		app.world.again()
		app.world.rig.look_at_land(app.world.shown())
		app.world.set_level(app.world.highest())
		for i in 50: await get_tree().process_frame
		await _shot("home-%d-roof" % size)
		app.world.set_level(0)
		app.redraw()
		for i in 30: await get_tree().process_frame
		await _shot("home-%d-in" % size)
		if size >= 2:
			app.world.set_level(1)
			for i in 30: await get_tree().process_frame
			await _shot("home-%d-up" % size)
	app.world.hour = 23.5
	app.world.crowd.hour = 23.5
	app.world.again()
	app.world.set_level(1)
	for i in 30: await get_tree().process_frame
	var me: int = int(Founder.person(w).id)
	print("doing: ", app.world.crowd.doing(me), " here ", app.world.crowd.people[me].here, " goal ", app.world.crowd.people[me].goal)
	app.world.choose("person", me)
	app.world.rig.focus(app.world.crowd.people[me].node.position, 11.0)
	for i in 60: await get_tree().process_frame
	await _shot("home-sleep")
	app.world.hour = 12.0
	app.ui_state["shelf"] = "home"
	app.start_building()
	app.world.builder.choose("item", "bed")
	for i in 40: await get_tree().process_frame
	await _shot("home-build")
	app.world.builder.close()
	app.visit(0)
	print("invite: ", Abode.invite(w, "rival"), " bonus: ", Abode.bonus(w, Abode.most_bonus(w)))
	for i in 30: Abode.weekly(w)
	app.go("abode")
	await _shot("home-page")

func _n_daughters(app: App, w: Dictionary) -> void:
	app.go("daughters")
	await _shot("daughters-empty")
	print("founded: ", Daughters.found(w, "games", "Nightowl Games", 1, 0), Daughters.found(w, "farm", "Greenrow", 2, 1), Daughters.found(w, "space", "Farglass", 0, 0))
	for i in 40:
		Daughters.monthly(w)
		w.day += 30
		if i % 8 == 7: print(w.daughters.list.map(func(d): return "%s %s/%s cash %s mood %d value %s" % [d.name, T.short(d.sales), T.short(d.peak), T.short(d.cash), d.mood, T.short(Daughters.value(d))]))
	if w.daughters.list and w.daughters.list[0].ask.is_empty():
		w.daughters.list[0].ask = {"text": Daughters.ASKS[w.daughters.list[0].kind][0], "cost": 400000.0, "until": int(w.day) + 50}
	app.redraw()
	await _shot("daughters")

func _n_nature(app: App, w: Dictionary) -> void:
	Era.use(w)
	app.go("nature")
	await _shot("nature")
	app.go("campus")
	w.nature.warn = {"day": int(w.day) + 3, "force": 0.8, "how": "", "told": 0}
	for i in 20: await get_tree().process_frame
	await _shot("nature-warning")
	app.close_dialog()
	w.nature.warn = {}
	print("flood: ", Nature.strike(w, "flood", 0.9))
	w.nature.told = 0
	w.day += 3
	app.world.again()
	app.world.rig.look_at_land(app.world.shown())
	for i in 160: await get_tree().process_frame
	await _shot("nature-flood")
	w.nature.flood = {}
	print("quake: ", Nature.strike(w, "quake", 0.8))
	w.nature.told = 0
	app.world.sync(w)
	for i in 25: await get_tree().process_frame
	await _shot("nature-shake")
	for i in 400: await get_tree().process_frame
	w.nature.told = 1
	for i in 20: await get_tree().process_frame
	await _shot("nature-after")
	app.close_dialog()
	app.go("nature")
	await _shot("nature-log")

func _n_globe(app: App, w: Dictionary) -> void:
	w.co.stage = 4
	print("founded: ", Daughters.found(w, "games", "Nightowl Games", 1, 0), Daughters.found(w, "space", "Farglass", 0, 0))
	for r in ["atlantic", "pacific"]:
		if not r in w.infra.regions: w.infra.regions.append(r)
	w.net.links.append({"id": 9001, "kind": "own", "a": "anatolia", "b": "atlantic", "ready": 0, "cut": 0})
	w.net.links.append({"id": 9002, "kind": "lease", "a": "continental", "b": "pacific", "ready": 0, "cut": 0})
	app.go("globe")
	for i in 60: await get_tree().process_frame
	await _shot("globe-1")
	app.ui_state["globe"] = "r" + w.rivals[1].id
	app._held.turn_to(app._held.list[-1].at)
	app.redraw()
	for i in 120: await get_tree().process_frame
	await _shot("globe-2")
	app._held.far_ = 2.0
	for i in 60: await get_tree().process_frame
	await _shot("globe-3")

func _n_cables(app: App, w: Dictionary) -> void:
	var bad := 0
	for s in 400:
		var p := Cables.tangle(s)
		if p.to.size() < 3: bad += 1
	print("tangles with fewer than three machines: ", bad)
	if w.deployments and Hosting.outage(w, int(w.deployments[0].id)).is_empty():
		Hosting._fail(w, w.deployments[0])
	app.go("hosting")
	await _shot("cables-page")
	var o: Dictionary = w.outages.filter(func(x): return x.state == "open")[0]
	Patch.open(app, w, "service", int(o.id), o.name)
	for i in 10: await get_tree().process_frame
	await _shot("cables-begin")
	var p: Dictionary = app.ui_state.cables["service %d" % int(o.id)]
	print("turned ", p.turns, " solved ", Cables.solved(p))

func _n_menu(app: App, w: Dictionary) -> void:
	w.promo.told = 0
	app.close_dialog()
	app.go("campus")
	app.world.again()
	app.world.rig.look_at_land(app.world.shown())
	for i in 40: await get_tree().process_frame
	await _shot("menu-campus")
	for g in App.NAV:
		if app.menu._buttons.has(g[0]) and g[0] != "Building":
			app.menu._open(g[0])
			for i in 14: await get_tree().process_frame
			await _shot("menu-" + g[0].to_lower())
	app.menu.close()
	app.go("people")
	await _shot("menu-tabs")
	app.open_finder()
	for ch in "mod":
		app.finder.search.text += ch
	app.finder._look()
	await _shot("menu-finder")
	app.close_finder()
	for page in ["commons", "crew", "finance", "hosting"]:
		app.go(page)
		await _shot("menu-page-" + page)
	app.go("commons")
	await _frames_(4)
	for b in app._holder.find_children("*", "Button", true, false):
		if b.has_meta("chooser"):
			b.pressed.emit()
			break
	await _shot("menu-chooser")
	app.close_dialog()
	app.go("people")
	await _frames_(4)
	var o: OptionButton = app._holder.find_children("*", "OptionButton", true, false)[0]
	o.show_popup()
	await _shot("menu-list")
	o.get_popup().hide()
	app.go("campus")
	app.start_building()
	for i in 40: await get_tree().process_frame
	await _shot("menu-building")
	app.world.builder.close()
	app.redraw()
	Game.settings["stars"] = ["finance", "research", "people"]
	app.menu.refresh()
	Game.w.guide.on = true
	Game.w.guide.step = 3
	for i in 40: await get_tree().process_frame
	await _shot("menu-pins")

func _frames_(n: int) -> void:
	for i in n: await get_tree().process_frame
