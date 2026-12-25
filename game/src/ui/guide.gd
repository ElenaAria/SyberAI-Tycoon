class_name Guide
extends Node
## Teaches the game by playing it. A strip under the top bar says what to do
## next, and the thing to click glows. A step ends when the player has really
## done it, in whatever way. After the last step the strip comes back only
## for short tips, when something new opens or goes wrong.
##
## What was learned is part of the company (w.guide), so it is saved with it.
## The simulation never reads it.

const STEPS := [
	{"id": "look", "name": "Look around", "text": "This garage is your company. Turn the view with the right mouse button held down, come closer with the wheel, and move with W A S D or by pulling the ground along with the left button."},
	{"id": "person", "name": "Who works here", "text": "Click on somebody. At first that is only you: a founder does every job that nobody was hired for, and gets better at it."},
	{"id": "build", "name": "Make the office yours", "text": "Press Build. Time stands still while you plan, and nothing costs money until you order it."},
	{"id": "plant", "name": "Place something", "text": "Open Furniture and Decoration, take a large plant and click on a free place on the floor. Plants, windows and space make desks comfortable."},
	{"id": "order", "name": "Order the work", "text": "The panel on the right shows the bill and what gets better. Order the work: only now it is paid and built."},
	{"id": "research", "name": "Give research a topic", "text": "Every finished topic makes all later models better. The research lab already suggests a first one: start it."},
	{"id": "data", "name": "Clean your data", "text": "Models learn from data. Your first collection is full of junk, and cleaning it improves every model you train on it."},
	{"id": "design", "name": "Design your first model", "text": "The forecast on the right explains what every choice does. The suggestion is good enough for a start: begin the programme."},
	{"id": "cloud", "name": "Rent more computing", "text": "Training needs computing. Raise the rented units to {n}: they cost money every month, but the model is ready much earlier."},
	{"id": "time", "name": "Let time run", "text": "The space bar starts and stops time, and the keys 1 to 4 set the speed. The eye shows a single working day."},
	{"id": "vacancy", "name": "Look for help", "text": "Alone, everything takes long. Open a vacancy and interview somebody: only an interview shows what a person can really do."},
	{"id": "hire", "name": "Hire somebody", "text": "Make an offer. Too low an offer ends the talk, and every salary has to be paid each month. Watch the runway at the top."},
	{"id": "wait", "name": "Wait for the model", "text": "Engineering, training, evaluation: now it is \"{stage}\". The last speed button is the fastest. The training centre shows every detail."},
	{"id": "sell", "name": "Turn the model into a product", "text": "Your first model is ready, and time has stopped for you. Customers pay for products, not for models: create one that runs on it."},
	{"id": "live", "name": "Wait for your first customers", "text": "The team builds the product, then advertising brings customers. Let time run. Money at the top gets less until enough of them pay."},
	{"id": "home", "name": "Read the dashboard", "text": "The first customers pay! The dashboard shows whether the company grows, and the advisor names what needs you most."},
	{"id": "end", "name": "That was the whole circle", "text": "Research, data, model, product, customers, and then a better version of the model. Progress shows what the next stage asks for. When something new opens, a short tip appears here."},
]
## Shown once each, when it matters, after the last step.
const TIPS := [
	{"id": "outage", "go": "hosting", "name": "A service is down", "text": "Customers can't use it. Restarting is free but often doesn't help; moving to rented computing nearly always works."},
	{"id": "heat", "go": "energy", "name": "A server room gets hot", "text": "Its cards slow down, and above 42 degrees they switch off. Build more cooling, or let the cards work in economy mode."},
	{"id": "money", "go": "finance", "name": "Money gets short", "text": "Loans are in Finance, shares are sold to investors. Renting less computing saves money at once."},
	{"id": "mole", "go": "guard", "name": "Somebody here talks", "text": "A rival knows what only six people can know. Follow the clues, cross out who doesn't fit, and be sure before you accuse anybody."},
	{"id": "contract", "go": "contracts", "name": "A client asks for you", "text": "Contracts pay a part when you sign and the rest on delivery. They help a young company through its first year."},
	{"id": "again", "go": "models", "name": "Rivals don't wait", "text": "Customers leave when others have better models. Start a new version: it builds on the last one and needs less time."},
	{"id": "stage", "go": "infra", "name": "A new stage", "text": "New departments, markets, hardware and investors are open now. A larger office has room for GPU rooms and more people."},
	{"id": "full", "go": "campus", "name": "The office is nearly full", "text": "Build more offices, or a second floor: press Build and then the arrow up. The first room upstairs gets its stairs by itself."},
	{"id": "centre", "go": "hardware", "name": "Your own data centre", "text": "Order a data centre in Hardware, or buy an empty site and design it yourself. The grid operator has to agree first: you can sign right there."},
	{"id": "energy", "go": "energy", "name": "Electricity costs money", "text": "Your own cards need electricity twice: to work and to be cooled. The energy screen shows where it goes. Panels on the roof lower the bill."},
	{"id": "repair", "go": "ops", "name": "A machine stands still", "text": "Something broke in one building. Whoever is free repairs it; in Operations you can send somebody at once, or order regular maintenance."},
	{"id": "promo", "go": "promo", "name": "Make some noise", "text": "Advertise your product in its market, or show it on a stage. Promise only what it can do: people compare."},
	{"id": "startups", "go": "startups", "name": "A small company is for sale", "text": "It brings people, customers, research or data at once. Rivals may bid as well."},
	{"id": "tenants", "go": "cloud", "name": "Empty racks earn nothing", "text": "Let them to other companies: they pay every month. The better the building is secured, the more they pay."},
	{"id": "net", "go": "net", "name": "Far away customers wait", "text": "Lines between your buildings and small stations near the customers make answers arrive sooner, and protect you from attacks."},
	{"id": "chips", "go": "chips", "name": "A chip of your own", "text": "Your team is good enough to design one. It costs a lot before the first one works, and little for every one after that."},
	{"id": "stock", "go": "stock", "name": "The stock exchange is waiting", "text": "The company has everything the exchange asks for. A listing brings more money than any investor, and strangers who judge you every three months."},
	{"id": "race", "go": "race", "name": "The last race", "text": "Laboratories want to build a mind that is better than people at everything. Look at it before you decide whether to take part."},
	{"id": "founder", "go": "founder", "name": "You have learned something", "text": "Spend your points of experience on your own page. There you also decide how hard you work, and what you do besides."},
	{"id": "talk", "go": "models", "name": "Talk to your model", "text": "Open a model and ask it something. You hear how good it is, and may find a fault before your customers do."},
	{"id": "social", "go": "social", "name": "People write about you", "text": "Answer them, or let the team do it. The right tone brings customers, the wrong one brings a storm."},
	{"id": "guard", "go": "guard", "name": "Lock the door", "text": "The better your models, the more strangers would like to have them. A few measures stop most of them."},
	{"id": "former", "go": "former", "name": "They haven't forgotten you", "text": "Former colleagues travel, work for others or found companies. Call them now and then: some come back."},
	{"id": "looks", "go": "campus", "name": "Give your building a face", "text": "Press Build, then Looks: walls, roof and a sign with your name. In Furniture there is a garden as well."},
	{"id": "arena", "go": "arena", "name": "A tournament of models", "text": "Four times a year, eight models compete in front of everybody. Winning makes you known."},
	{"id": "life", "go": "life", "name": "More than desks", "text": "Free lunch, days at home, parties, and perhaps a cat: what people find here decides whether they stay."},
	{"id": "pacts", "go": "pacts", "name": "Protect your ideas", "text": "What your laboratory finds can become a patent. Then others pay for it, or have to do without."},
	{"id": "state", "go": "state", "name": "The state has plans", "text": "Parliament debates a law, or the government wants something built. You can have a say in both."},
	{"id": "abroad", "go": "infra", "name": "An office of your own abroad", "text": "You already sell in another region. With a building there you find people who know its customers."},
	{"id": "robots", "go": "robots", "name": "Your model could get hands", "text": "The world is ready for robots. One of your models can be the brain of the first one."},
	{"id": "crew", "go": "crew", "name": "Your model could help here", "text": "A department has too much to do, and one of your models is good enough to take part of it over. Decide how closely people look at what it does."},
	{"id": "commons", "go": "commons", "name": "Give one away", "text": "An older model that still impresses people can belong to everybody. Strangers improve it, and talents hear of you. The rivals read along."},
	{"id": "ways", "go": "ways", "name": "It is a long way to work", "text": "Your people live further and further away. A bus, parking spaces or a station at the door bring them here rested."},
	{"id": "museum", "go": "museum", "name": "There is something to show", "text": "Your company has a history by now. A museum room brings visitors, and makes the team a little proud."},
	{"id": "fund", "go": "fund", "name": "Money for something else", "text": "A foundation builds schools, forests and clinics. It earns nothing, and people remember it."},
	{"id": "persona", "go": "persona", "name": "A face for your models", "text": "People talk to your model every day and don't know what it looks like. Give it a face, a voice and a temper, and they may grow fond of it."},
	{"id": "abode", "go": "abode", "name": "Where do you live, actually?", "text": "Your own purse has filled up. A nicer home brings you back to work with more energy, and you can furnish it as you like."},
	{"id": "tours", "go": "rivals", "name": "See how the others live", "text": "You can visit your rivals. Every look around tells you something, and costs a little of the guide's patience."},
	{"id": "nature", "go": "nature", "name": "What if the earth shakes?", "text": "A lot stands in this building by now. Steel beams, a wall against water and an insurance cost little on a quiet day."},
	{"id": "daughters", "go": "daughters", "name": "A company of the company", "text": "You have more money than you need. A daughter company with a director of its own may become something great, or a good story."},
	{"id": "auto", "go": "autonomy", "name": "Helpers for daily work", "text": "Your results unlocked autonomy: managers may do some things by themselves. You choose which, and how much they may spend."},
]
const UNITS := 8.0
## Steps that make no sense without an earlier one: whoever skips that skips them too.
const NEEDS := {"build": ["plant", "order"], "plant": ["order"], "design": ["wait", "sell", "live"], "wait": ["sell", "live"], "sell": ["live"]}

var app: App
var strip: PanelContainer
var mark: Control
var target: Variant = null # the Control, or a Rect2 on the 3D world, that glows
var _shown := ""
var _reached := "" # the target that was scrolled into view
var _tip := {}
var _next := 0.0
var _cheer := 0.0
var _eye := []

# ---------- what is remembered ----------

static func state(w: Dictionary) -> Dictionary:
	var g: Dictionary = w.get_or_add("guide", {"on": false, "step": 0, "seen": [], "base": {}})
	if g.on and g.base.is_empty(): # switched on in a company that never had the tutorial: it gets the tips
		g.base = base(w)
		g.step = STEPS.size()
	return g

static func base(w: Dictionary) -> Dictionary:
	return {"staff": w.staff.size(), "items": w.campus.items.size(), "topics": w.rnd.done.size(), "sets": w.datasets.size()}

static func begin(w: Dictionary) -> void:
	w["guide"] = {"on": true, "step": 0, "seen": [], "base": base(w)}

static func index(id: String) -> int:
	for i in STEPS.size():
		if STEPS[i].id == id:
			return i
	return STEPS.size()

func step() -> String:
	var g := state(Game.w)
	return STEPS[int(g.step)].id if g.on and int(g.step) < STEPS.size() else ""

# ---------- parts ----------

func _init(app_: App) -> void:
	app = app_
	strip = PanelContainer.new()
	var s := Ui.box(Color("1b140e"), 0, Color.TRANSPARENT, Vector2(20, 9))
	s.border_color = Ui.ACCENT
	s.border_width_left = 4
	strip.add_theme_stylebox_override("panel", s)
	strip.z_index = 12 # stays readable while a form is open
	strip.visible = false
	strip.custom_minimum_size.y = 60
	mark = Control.new()
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.z_index = 15
	mark.draw.connect(_draw_mark)

func height() -> float:
	return strip.size.y if strip.visible else 0.0

func _process(delta: float) -> void:
	if not Game.running() or not strip.is_inside_tree():
		return
	mark.queue_redraw()
	_next -= delta
	_cheer = maxf(0.0, _cheer - delta)
	if _next > 0.0:
		return
	_next = 0.12
	if _cheer <= 0.0:
		_think()

func _think() -> void:
	var w := Game.w
	var g := state(w)
	if not g.on:
		_show("", {}, [])
		target = null
		return
	if int(g.step) < STEPS.size():
		var id: String = STEPS[int(g.step)].id
		var back := _back(id)
		if back != "":
			g.step = index(back)
			return
		if _done(id):
			_advance(true)
			return
		target = _at(id)
		var s: Dictionary = STEPS[int(g.step)]
		var vars := {}
		if id == "cloud":
			vars = {"n": int(UNITS)}
		elif id == "wait":
			vars = {"stage": "=" + {"building": "Engineering", "training": "Training", "evaluating": "Evaluation"}[w.programs[0].stage]}
		_show("%s %s" % [id, vars], {"count": "%d / %d" % [int(g.step) + 1, STEPS.size()], "name": s.name, "text": s.text, "vars": vars},
			[["Finish", func(): _advance(false), "main"]] if id == "end" else [["Skip", func(): _advance(false), ""], ["End the tutorial", stop, ""]])
	else:
		target = null
		_tips(w, g)
	_reach()

## What is learned later. One at a time; going there counts as reading it.
func _tips(w: Dictionary, g: Dictionary) -> void:
	if _tip and app.screen == _tip.go and app._overlay == null and _tip.get("shown", 0.0) > 25.0:
		_got_it()
	if _tip and g.seen.has(_tip.id):
		_tip = {}
	for t in TIPS: # the most urgent stand first, and push others aside
		if _tip and _tip.id == t.id:
			break
		if not g.seen.has(t.id) and _due(w, t.id):
			_tip = t.duplicate()
			break
	if _tip.is_empty():
		_show("", {}, [])
		return
	_tip["shown"] = _tip.get("shown", 0.0) + 0.12
	if app.screen != _tip.go:
		target = app.menu.way(_tip.go)
	_show("tip-" + _tip.id, {"count": "", "name": _tip.name, "text": _tip.text, "vars": {}}, [["Show me", func(): app.go(_tip.go), "main"], ["Got it", _got_it, ""]])

func _got_it() -> void:
	if _tip:
		state(Game.w).seen.append(_tip.id)
	_tip = {}
	_next = 0.0

static func _due(w: Dictionary, id: String) -> bool:
	match id:
		"crew": return w.has("crew") and w.crew.teams.is_empty() and int(w.co.stage) >= 1 and Crew.JOBS.keys().any(func(d): return w.depts[d].open and w.depts[d].workload > 1.15) and not Crew.models(w).is_empty()
		"commons": return w.has("commons") and w.commons.given.is_empty() and int(w.co.stage) >= 2 and Era.year >= Commons.YEAR and w.models.any(func(m): return not m.retired and m.capability < Rnd.best_capability(w) - 3.0 and Commons.worth(w, m) > 0.4)
		"ways": return w.has("ways") and int(w.ways.bus) == 0 and w.ways.metro == "" and w.staff.size() > 90 and Ways.minutes(w) > 37.0
		"museum": return w.has("museum") and int(w.co.stage) >= 3 and not Museum.open(w) and w.awards.size() >= 12
		"fund": return w.has("fund") and not w.fund.open and int(w.co.stage) >= 3 and w.fin.cash > 5e6 and not w.fin.history.is_empty() and w.fin.history[-1].profit > 0.0
		"persona": return w.has("persona") and not w.persona.on and not Products.live(w).is_empty() and Products.customers(w) > 400.0 and w.fin.cash > Persona.cost(w) * 12.0
		"abode": return w.has("abode") and int(w.abode.size) == 0 and w.abode.purse > Abode.value(w, 1) * 1.1
		"tours": return w.has("visits") and int(w.visits.n) == 0 and int(w.co.stage) >= 1 and w.day > 500 and w.fin.cash > Visits.cost(w) * 40.0 and w.rivals.any(func(r): return Visits.why_not(w, r.id) == "")
		"nature": return w.has("nature") and int(w.nature.steel) == 0 and not w.nature.insured and int(w.co.stage) >= 2 and w.cfg.events > 0.0 and Nature.risk(w, "quake") + Nature.risk(w, "flood") > 0.05
		"daughters": return w.has("daughters") and w.daughters.list.is_empty() and w.daughters.past.is_empty() and Daughters.most(w) > 0 and w.fin.cash > Daughters.capital(w, 1) * 12.0
		"outage": return w.outages.any(func(o): return o.state == "open")
		"money": return Fin.runway(w) < 7.0
		"heat": return Energy.state(w).temp > 30.0
		"energy": return Infra.cards(w) >= 8
		"repair": return Ops.of(w).jobs.size() > 0
		"promo": return int(w.day) > 60 and Products.live(w).any(func(p): return int(w.day) - int(p.get("launched", w.day)) > 30)
		"startups": return not Startups.of(w).list.is_empty() and w.fin.cash > Startups.of(w).list[0].ask * 1.5
		"tenants": return not Cloud.of(w).open and w.infra.sites.any(func(s): return s.ready and Cloud.free_racks(w, s) >= 20)
		"net": return Products.customers(w) > 30000.0 and int(w.co.stage) >= 2
		"chips": return int(w.co.stage) >= Chips.STAGE and Chips.hands(w) > 4.0 and w.fin.cash > 1e8
		"stock": return Stock.problem(w) == ""
		"contract": return w.contracts.any(func(c): return c.stage == "offer")
		"again": return w.programs.is_empty() and w.models.size() == 1 and int(w.day) - int(w.models[0].day) > 60
		"stage": return int(w.co.stage) >= 1
		"full": return Life.desks(w) >= Campus.desk_room(w) - 1
		"centre": return int(w.co.stage) >= 2 and w.infra.sites.is_empty()
		"auto": return int(w.auto.unlocked) >= 1
		"mole": return not w.guard.mole.is_empty() and w.guard.mole.known
		"social": return w.social.posts.size() >= 3
		"guard": return int(w.co.stage) >= 1 and w.guard.on.is_empty() and Guard.danger(w) > 0.03
		"former": return w.alumni.size() >= 3
		"looks": return int(w.co.stage) >= 1 and Style.beauty(w) < 0.1 and w.fin.cash > 60000.0
		"race": return Race.opened(w) and int(w.race.on) == 0 and w.race.end == ""
		"founder": return Founder.points(w) > 0
		"talk": return int(w.talk.rated) == 0 and w.models.any(func(m): return int(w.day) - int(m.day) > 20)
		"arena": return int(w.arena.model) == 0 and int(w.arena.next) - int(w.day) in range(10, 60) and w.models.size() > 0 and w.fin.cash > Arena.fee(w) * 8.0
		"life": return w.staff.size() >= 9
		"pacts": return int(w.co.stage) >= 1 and not Pacts.able(w).is_empty() and w.pacts.mine.is_empty()
		"state": return int(w.co.stage) >= 1 and (not w.nation.bill.is_empty() or not w.nation.project.is_empty())
		"abroad": return int(w.co.stage) >= Abroad.STAGE and w.infra.regions.size() > 1 and w.branches.is_empty()
		"robots": return int(w.co.stage) >= Robots.STAGE and not Robots.open_kinds(w).is_empty() and w.robots.made.is_empty() and w.robots.project.is_empty()
	return false

func _advance(cheer: bool) -> void:
	var g := state(Game.w)
	var last: Dictionary = STEPS[int(g.step)]
	var skipped: Array = g.get_or_add("skipped", [])
	if not cheer:
		skipped.append(last.id)
		skipped.append_array(NEEDS.get(last.id, []))
	g.step = int(g.step) + 1
	while int(g.step) < STEPS.size() and skipped.has(STEPS[int(g.step)].id):
		g.step = int(g.step) + 1
	_eye = []
	target = null
	_next = 0.0
	if cheer:
		_cheer = 1.1
		app._sounds.play("good")
		_show("done-" + last.id, {"count": "%d / %d" % [int(g.step), STEPS.size()], "name": "Done: {step}", "text": "", "vars": {"step": "=" + last.name}, "good": true}, [])
	if int(g.step) >= STEPS.size():
		_learned()
	elif STEPS[int(g.step)].id in ["sell", "home"]: # reading costs no money
		Game.set_speed(0)

## The tutorial ends, and no tips follow. It can be started again in the settings.
func stop() -> void:
	state(Game.w).on = false
	_learned()
	_think()

func _learned() -> void:
	if not Game.settings.get("guided", false):
		Game.settings["guided"] = true
		Game.save_settings()

# ---------- the steps ----------

## A step whose ground was taken away: back to the one that prepares it.
func _back(id: String) -> String:
	var w := Game.w
	match id:
		"plant", "order":
			if not app.world.builder.on and w.campus.items.size() <= int(state(w).base.items):
				return "build"
			if id == "order" and app.world.builder.on and not app.world.builder.dirty():
				return "plant"
		"wait":
			if w.programs.is_empty() and w.models.is_empty():
				return "design"
		"live":
			if w.products.is_empty():
				return "sell"
	return ""

func _done(id: String) -> bool:
	var w := Game.w
	var b: Dictionary = state(w).base
	var v: WorldView = app.world
	match id:
		"look":
			var now := [v.rig.goal, v.rig.yaw, v.rig.far]
			if _eye.is_empty():
				_eye = now
			return int(now[0].distance_to(_eye[0]) > 1.5) + int(absf(now[1] - _eye[1]) > 0.15) + int(absf(now[2] - _eye[2]) > 1.5) >= 2
		"person": return v.chosen.kind == "person"
		"build": return v.builder.on or w.campus.items.size() > int(b.items)
		"plant": return v.builder.on and v.builder.draft.items.size() > int(b.items) or w.campus.items.size() > int(b.items)
		"order": return not v.builder.on and w.campus.items.size() > int(b.items)
		"research": return w.rnd.active != "" or w.rnd.done.size() > int(b.topics)
		"data": return not w.data_jobs.is_empty() or w.datasets.size() > int(b.sets) or w.datasets.any(func(d): return d.versions.size() > 1)
		"design": return not (w.programs.is_empty() and w.models.is_empty())
		"cloud": return w.infra.cloud + Infra.reserved_cu(w) + Infra.owned_cu(w) >= UNITS
		"time": return Game.speed > 0
		"vacancy": return w.staff.size() > int(b.staff) or w.candidates.any(func(c): return c.interviewed)
		"hire": return w.staff.size() > int(b.staff)
		"wait": return not w.models.is_empty()
		"sell": return not w.products.is_empty()
		"live": return w.products.any(func(p): return p.stage == "live" and p.customers >= 10.0)
		"home": return app.screen == "home"
	return false

## What to click next, from wherever the player is.
func _at(id: String) -> Variant:
	var w := Game.w
	var v: WorldView = app.world
	match id:
		"person":
			if app.screen != "campus": return app.menu.way("campus")
			if v.level != 0: return button("One floor down (Page Down)")
			for e in w.staff:
				var p: Dictionary = v.crowd.people.get(int(e.id), {})
				if p and p.node.visible and (e.role != "ceo" or w.staff.size() == 1):
					var a := v.rig.camera.unproject_position(p.node.position + Vector3(0, 1.9, 0))
					var z := v.rig.camera.unproject_position(p.node.position + Vector3(0, 0.1, 0))
					return Rect2(a.x, a.y, 0, z.y - a.y).grow_individual(20, 6, 20, 4)
		"build": return button("Build") if app.screen == "campus" else app.menu.way("campus")
		"plant":
			var b := v.builder
			if b.tool != "item": return button("Furniture")
			if app.ui_state.get("shelf", "work") != "decor": return button("Decoration")
			if b.option != "plant": return button("Large plant")
			return _free_place(b)
		"order": return button("Order the work")
		"research": return button("Research now") if app.screen == "research" else app.menu.way("research")
		"data": return button("Clean") if app.screen == "data" else app.menu.way("data")
		"design":
			if app.screen == "design": return button("Start the programme")
			return button("New model programme") if app.screen == "models" else app.menu.way("models")
		"cloud": return button("+") if app.screen == "hardware" else app.menu.way("hardware")
		"time": return app._top_parts.speeds[2]
		"vacancy":
			if app.screen != "hiring": return app.menu.way("hiring")
			return button("Interview") if w.candidates else button("Open the vacancy")
		"hire":
			if app._overlay != null: return button("Send the offer")
			if app.screen != "hiring": return app.menu.way("hiring")
			return button("Make an offer") if w.candidates else button("Open the vacancy")
		"wait", "live": return app._top_parts.speeds[4] if Game.speed < 4 else null
		"sell":
			if app._overlay != null: return button("Start building")
			return button("New product") if app.screen == "products" else app.menu.way("products")
		"home": return app.menu.way("home")
	return null

## Where a plant may stand: the free cell closest to a desk, and not behind a panel.
func _free_place(b: Builder) -> Variant:
	var v: WorldView = app.world
	var c := b.draft
	var map := Campus.map(c)
	var desks: Array = c.items.filter(func(i): return i.kind == "desk" and int(i.floor) == v.level)
	var best := Vector3i(0, -1, 0)
	var near := 1e9
	var size := app.get_viewport_rect().size
	var open := Rect2(10, strip.get_global_rect().end.y + 10.0, size.x - 20.0, size.y - strip.get_global_rect().end.y - 20.0)
	var panels := app._stage.find_children("*", "PanelContainer", true, false).filter(func(p): return p.is_visible_in_tree()).map(func(p): return p.get_global_rect().grow(8.0))
	for r in c.rooms:
		if int(r.floor) != v.level or r.kind != "office":
			continue
		for cell in r.cells:
			var d := 0.0
			for i in desks.slice(0, 8):
				d += Vector2(i.x + 1, i.z + 1).distance_to(Vector2(cell.x, cell.z))
			var seen := v.rig.camera.unproject_position(Vector3(cell.x + 0.5, cell.y * Building.STOREY, cell.z + 0.5))
			if not open.has_point(seen) or panels.any(func(p): return p.has_point(seen)):
				d += 10000.0
			if d < near and Campus.fits(c, map, "plant", cell.x, cell.z, 0, 0, v.level) == "":
				near = d
				best = cell
	if best.y < 0:
		return null
	var out := Rect2()
	for k in 4:
		var p := v.rig.camera.unproject_position(Vector3(best.x + k % 2, best.y * Building.STOREY, best.z + k / 2))
		out = Rect2(p, Vector2.ZERO) if k == 0 else out.expand(p)
	return out

## The button with that text, tooltip or name: in the open form if there is one, otherwise on the screen.
func button(text: String) -> Variant:
	return _search(app._overlay if app._overlay != null else app, text, T.t(text))

func _search(n: Node, text: String, shown: String) -> Variant:
	if n == strip or n is Control and not n.visible:
		return null
	if n is Button and not n.disabled and (n.text == shown or (n.text == "" and n.tooltip_text == shown) or n.get_meta("name", "") == text):
		return n
	for c in n.get_children():
		var found: Variant = _search(c, text, shown)
		if found != null:
			return found
	return null

# ---------- on the screen ----------

func _show(key: String, s: Dictionary, acts: Array) -> void:
	if key == _shown:
		return
	_shown = key
	for c in strip.get_children():
		strip.remove_child(c)
		c.queue_free()
	strip.visible = key != ""
	if key != "":
		var words := Ui.col([Ui.strong(s.name, s.vars, 15, Ui.GOOD if s.has("good") else Ui.INK)], 1)
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		if s.text != "":
			words.add_child(Ui.para(s.text, s.vars, 14, Color("d9dee5")))
		var row := Ui.row([], 16)
		if s.count != "":
			var n := Ui.text(s.count, {}, 14, Ui.LINK, Ui.bold)
			n.custom_minimum_size.x = 52
			n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(n)
		row.add_child(words)
		for a in acts:
			row.add_child(Ui.button(a[0], a[1], a[2]))
		strip.add_child(row)
	if app.screen == "campus":
		app._dirty = true # the view fits into what is left

## Scrolls to the target, once: afterwards the player may look elsewhere.
func _reach() -> void:
	if not target is Control or not is_instance_valid(target):
		return
	var key := "%s %s" % [_shown, target.text if target is Button else str(target)]
	if key == _reached:
		return
	_reached = key
	var s := _roll(target)
	if s:
		s.ensure_control_visible.call_deferred(target)

static func _roll(c: Node) -> ScrollContainer:
	while c != null and not c is ScrollContainer:
		c = c.get_parent()
	return c

## Where the glow is, or an empty rectangle.
func glow() -> Rect2:
	if not strip.visible or target == null:
		return Rect2()
	if target is Rect2:
		return target if app._overlay == null and app.screen == "campus" else Rect2()
	if not is_instance_valid(target) or not target.is_visible_in_tree() or (app._overlay != null and not app._overlay.is_ancestor_of(target)):
		return Rect2()
	var r: Rect2 = target.get_global_rect()
	var s := _roll(target)
	return r.intersection(s.get_global_rect()) if s else r

func _draw_mark() -> void:
	var r := glow()
	if not r.has_area():
		return
	var t := fmod(Time.get_ticks_msec() / 1000.0, 1.4) / 1.4
	mark.draw_style_box(Ui.box(Color(Ui.ACCENT, 0.10), 9, Color(Ui.ACCENT, 0.95), Vector2.ZERO, 2), r.grow(4.0))
	mark.draw_style_box(Ui.box(Color.TRANSPARENT, 12, Color(Ui.ACCENT, 0.7 * (1.0 - t)), Vector2.ZERO, 3), r.grow(4.0 + t * 13.0))
