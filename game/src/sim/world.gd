class_name World
extends RefCounted
## One saved game: a plain dictionary. World.tick() moves it on by one day;
## the systems in this folder change it; nothing here touches the screen.

const VERSION := 12

static func create(opts: Dictionary) -> Dictionary:
	var diff: Dictionary = C.DIFFICULTY[opts.get("difficulty", "standard")]
	var first := clampi(int(opts.get("start", Era.LAST)), Era.FIRST, Era.LAST)
	if int(opts.get("start", 0)) == Era.FUTURE:
		first = Era.FUTURE
	Era.turn(first, 0)
	var region: String = opts.get("region", "anatolia")
	var w := {
		"version": VERSION, "seed": int(opts.get("seed", 1)), "rng": int(opts.get("seed", 1)) & 0xFFFFFFFF, "day": 0, "next": 1,
		"cfg": {"difficulty": opts.get("difficulty", "standard"), "rival": diff.rival, "costs": diff.costs, "events": C.EVENT_LEVEL[opts.get("events", "normal")], "start": first, "solo": bool(opts.get("alone", false))},
		"era": {"size": Era.size, "price": Era.price, "data": Era.data},
		"co": {"name": _clean(opts.get("name", "Untitled AI"), 28), "founder": _clean(opts.get("founder", "Founder"), 28), "about": _clean(opts.get("about", ""), 140), "color": opts.get("color", "257de0"), "mark": int(opts.get("mark", 0)),
			"region": region, "focus": opts.get("focus", "general"), "founded": 0, "stage": 0, "reputation": 5.0, "valuation": 0.0, "over": ""},
		"staff": [], "candidates": [], "vacancies": [], "depts": Staff.fresh_depts(), "fin": Fin.fresh(diff.cash), "infra": Infra.fresh(), "energy": Energy.fresh(), "cloud": Cloud.fresh(), "ops": Ops.fresh(), "net": Net.fresh(), "chips": Chips.fresh(), "tasks": Tasks.fresh(), "stock": Stock.fresh(), "startups": Startups.fresh(), "promo": Promo.fresh(), "crisis": Crisis.fresh(), "race": Race.fresh(), "talk": Talk.fresh(), "robots": Robots.fresh(), "founder": Founder.fresh(), "life": Life.fresh(), "branches": [], "pacts": Pacts.fresh(), "nation": Nation.fresh(), "arena": Arena.fresh(), "album": [], "alumni": [], "social": Social.fresh(), "guard": Guard.fresh(), "rnd": Rnd.fresh(),
		"programs": [], "models": [], "products": [], "rivals": [], "market": {}, "contracts": [], "events": [], "event_days": {}, "invest": Invest.fresh(), "auto": Auto.fresh(),
		"datasets": [], "data_jobs": [], "data_offers": [], "runs": [], "benchmarks": [], "deployments": [], "outages": [], "api_stats": [], "transactions": [],
		"campus": {}, "news": [], "guide": {"on": bool(opts.get("guide", false)), "step": 0, "seen": [], "base": {}}, "timeline": [], "weeks": [], "awards": {}, "stats": {"projects": 0, "failed": 0, "contracts": 0, "stable": 0},
	}
	w.merge(_new_in_11())
	w.merge(_new_in_12())
	w.infra.regions = [region]
	w.campus = Campus.shell(0, int(w.infra.desks))
	w.rivals = Rivals.fresh(w)
	w.market = Market.fresh(w)
	Data.start(w)
	for r in w.rivals:
		r.valuation = Invest.value_of(Market.rival_income(r), Market.rival_income(r) * 0.93, r.cash, r.cap, r.staff)
	# the founder is the whole company at first, unless a small team was asked for
	for p in [["ceo", 2]] if w.cfg.solo else [["ceo", 2], ["scientist", 1], ["ml_engineer", 1], ["developer", 1], ["marketer", 1]]:
		var e := Staff.make_person(w, p[0], p[1])
		if p[0] == "ceo":
			e.name = w.co.founder
			e.salary = 5000.0
			e.skills = Staff.FOUNDER.duplicate() if w.cfg.solo else {"leadership": 58.0, "product": 45.0, "sales": 35.0}
			e.look = 0
		w.staff.append(e)
	if int(opts.get("look", 0)) > 0:
		Founder.settle(w, int(opts.look), opts.get("past", "open"))
	for id in w.depts:
		w.depts[id].budget = Staff.recommended(w, id)
	w.depts.executive.manager = w.staff[0].id
	Campus.settle(w)
	for i in 20: # the first day starts with a team that already works together
		Staff.daily(w)
	w.co.valuation = Invest.value(w)
	news(w, "company", "{company} was founded.", {"company": w.co.name})
	timeline(w, "{company} was founded.", {"company": w.co.name})
	return w

## What the chosen difficulty says about one thing.
static func level(w: Dictionary, key: String) -> Variant:
	return C.DIFFICULTY.get(w.cfg.difficulty, C.DIFFICULTY.standard)[key]

## The player may choose again at any time; money already in the account stays as it is.
static func set_difficulty(w: Dictionary, kind: String) -> String:
	if not C.DIFFICULTY.has(kind):
		return "There is no such difficulty."
	w.cfg.difficulty = kind
	w.cfg.rival = C.DIFFICULTY[kind].rival
	w.cfg.costs = C.DIFFICULTY[kind].costs
	return ""

static func _clean(s: Variant, n: int) -> String:
	return str(s).strip_edges().lstrip("=").left(n)

static func id(w: Dictionary) -> int:
	w.next = int(w.next) + 1
	return int(w.next) - 1

## Reputation is harder to gain the higher it is.
static func fame(w: Dictionary, change: float) -> void:
	if change > 0.0:
		change *= clampf(1.05 - w.co.reputation / 100.0, 0.04, 1.0)
	else:
		change *= 1.0 - Founder.fx(w, "shield")
	w.co.reputation = clampf(w.co.reputation + change, 0.0, 100.0)

## All active events' multipliers for one key.
static func mod(w: Dictionary, key: String) -> float:
	var m := Nation.mod(w, key)
	for e in w.events:
		m *= e.mods.get(key, 1.0)
	return m

static func news(w: Dictionary, kind: String, text: String, vars := {}) -> void:
	w.news.push_front({"id": id(w), "day": w.day, "kind": kind, "text": text, "vars": vars})
	if w.news.size() > 300:
		w.news.pop_back()

static func timeline(w: Dictionary, text: String, vars: Dictionary) -> void:
	w.timeline.append({"day": w.day, "text": text, "vars": vars})

# ---------- the calendar ----------

static var _new_years := {}

static func _new_year(of: int) -> int:
	if not _new_years.has(of):
		_new_years[of] = int(Time.get_unix_time_from_datetime_dict({"year": of, "month": 1, "day": 1, "hour": 0, "minute": 0, "second": 0}))
	return _new_years[of]

## The date of a day of the company in view, or of one founded in another year.
static func date(day: int, first := 0) -> Dictionary:
	return Time.get_datetime_dict_from_unix_time(_new_year(Era.start if first == 0 else first) + day * 86400)

static func is_month_end(day: int) -> bool:
	return date(day).month != date(day + 1).month

static func month_label(day: int) -> String:
	var d := date(day)
	return "%04d-%02d" % [d.year, d.month]

# ---------- one day ----------

## What happens in a day, one thing after the other. The running game does them a few at a
## time, so that no picture has to wait for a whole day; tests and tools do them at once.
static var DAILY := [
	Era.daily, Founder.daily, Life.daily, Abroad.daily, Pacts.daily, Nation.daily, Arena.daily, Social.daily, Guard.daily, Crew.daily, Ways.daily,
	Commons.daily, Fund.daily, Visits.daily, Nature.daily, Staff.daily, Rnd.daily, Data.daily, Models.daily, Infra.daily, Products.daily, Hosting.daily,
	Ops.daily, Cloud.daily, Chips.daily, Robots.daily, Market.daily, Contracts.daily, Invest.daily, Stock.daily, Startups.daily, Promo.daily,
	Crisis.daily, Race.daily, Fin.daily, _fades]
static var WEEKLY := [
	Staff.weekly, Life.weekly, Infra.weekly, Ops.weekly, Cloud.weekly, Net.weekly, Startups.weekly, Rivals.weekly, Contracts.weekly, Events.weekly,
	Crisis.weekly, Guard.weekly, Crew.weekly, Persona.weekly, Abode.weekly, Auto.weekly, Gazette.weekly, _week]
static var MONTHLY := [
	Era.age, Rivals.monthly, Contracts.month, Cloud.monthly, Chips.monthly, Robots.monthly, Fin.close_month, Products.monthly, Hosting.monthly,
	Models.monthly, Data.monthly, Staff.monthly, Invest.monthly, Stock.monthly, Race.monthly, Pacts.monthly, Album.monthly, Alumni.monthly,
	Guard.monthly, Style.monthly, Commons.monthly, Persona.monthly, Abode.monthly, Daughters.monthly, Nature.monthly, Facade.monthly, Museum.monthly,
	Fund.monthly, Nation.monthly, Progress.monthly, Energy.monthly, Chronicle.monthly, _markets]
static var ALWAYS := [
	Progress.check_stage, Auto.check_unlock]

static func tick(w: Dictionary) -> void:
	for s in steps(w):
		s.call(w)

## A new day begins: what is to be done in it. Empty when the company is gone.
static func steps(w: Dictionary) -> Array:
	if w.co.over != "":
		return []
	w.day = int(w.day) + 1
	Era.use(w)
	var out: Array = DAILY.duplicate()
	if int(w.day) % 7 == 0:
		out.append_array(WEEKLY)
	if is_month_end(int(w.day)):
		out.append_array(MONTHLY)
	out.append_array(ALWAYS)
	return out

static func _fades(w: Dictionary) -> void:
	w.co.reputation *= 0.99975 # fame fades unless it is earned again

static func _markets(w: Dictionary) -> void:
	w.auto.spent = 0.0
	for id_ in w.market:
		w.market[id_].history.append(Market.segment_share(w, id_).get("player", 0.0))
		if w.market[id_].history.size() > 60:
			w.market[id_].history.pop_front()

static func _week(w: Dictionary) -> void:
	w.weeks.append({"day": w.day, "cash": w.fin.cash, "mrr": Products.mrr(w), "customers": Products.customers(w), "share": Market.player_share(w)})
	if w.weeks.size() > 520:
		w.weeks.pop_front()

# ---------- checking a loaded game ----------

## Brings a game saved by an earlier version up to date, one version at a time.
## Nothing the company owns is lost, and the books don't change.
static func migrate(w: Dictionary) -> Dictionary:
	if int(w.version) < 2:
		_to_2(w)
	if int(w.version) < 3:
		_to_3(w)
	if int(w.version) < 5: # 4 allowed several floors, without a change in the data
		_to_5(w)
	Era.use(w)
	if int(w.version) < 6:
		_to_6(w)
	if int(w.version) < 7: # rivals begin to fight back; nobody is alarmed on the first day
		w.co["alarm"] = 0.0
		news(w, "company", "The game was updated: rivals now fight back when you lead, and looking after many customers costs money.", {})
	if int(w.version) < 8:
		_to_8(w)
	if int(w.version) < 9:
		_to_9(w)
	if int(w.version) < 10:
		_to_10(w)
	if int(w.version) < 11:
		_to_11(w)
	if int(w.version) < 12:
		_to_12(w)
	w.version = VERSION
	return w

static func _new_in_12() -> Dictionary:
	return {"visits": Visits.fresh(), "persona": Persona.fresh(), "gazette": Gazette.fresh(), "abode": Abode.fresh(), "daughters": Daughters.fresh(), "nature": Nature.fresh()}

## Version 12: guests at a rival's door, a face for the models, the weekly paper, the
## founder's home, companies of the company, earthquakes and floods, and the globe.
static func _to_12(w: Dictionary) -> void:
	w.merge(_new_in_12())
	w.nature.last = int(w.day) # nothing shakes on the first morning
	w.abode.purse = maxf(4000.0, roundf(Founder.person(w).get("salary", 5000.0) * int(w.day) / 30.4 * 0.3 / 1000.0) * 1000.0) # what the founder saved so far
	news(w, "company", "The game was updated: you can visit rivals, give your models a face, design your apps, read the weekly paper, live in a home of your own, found daughter companies, repair cables yourself and turn the globe. The earth can shake too.", {})

static func _new_in_11() -> Dictionary:
	return {"crew": Crew.fresh(), "commons": Commons.fresh(), "museum": Museum.fresh(), "fund": Fund.fresh(), "ways": Ways.fresh(), "chronicle": Chronicle.fresh()}

## Version 11: models as colleagues, models for everybody, the museum, the foundation,
## the way to work, a stage where the player decides, and the statistics of all years.
static func _to_11(w: Dictionary) -> void:
	w.merge(_new_in_11())
	Campus.settle(w)
	Chronicle.recall(w)
	news(w, "company", "The game was updated: your models can work in the company, a model can be given to everybody, and there are a museum, a foundation, a better way to work, statistics of all years, and evenings on the stage that you decide yourself.", {})

## Version 10: former colleagues, social media, hackers and moles, the look of buildings, and markets that open after 2036.
static func _to_10(w: Dictionary) -> void:
	w.merge({"alumni": [], "social": Social.fresh(), "guard": Guard.fresh()})
	w.guard.next = int(w.day) + 200
	for id in C.SEGMENTS:
		if not w.market.has(id):
			w.market[id] = {"id": id, "accounts": C.SEGMENTS[id].accounts * Era.reach(id, Era.year), "unserved": 0.0, "demand": 1.0, "history": []}
			w.market[id].unserved = w.market[id].accounts
	news(w, "company", "The game was updated: the menu is shorter and has a search, people who leave don't disappear, others write about you, somebody may listen at the door, and your building can have a face of its own. After 2040, look up.", {})

## Version 9: the race for a mind above ours, talking with models, robots, a founder with
## habits, life in the office, offices abroad, patents and pacts, the state, the arena.
static func _to_9(w: Dictionary) -> void:
	w.merge({"race": Race.fresh(), "talk": Talk.fresh(), "robots": Robots.fresh(), "founder": Founder.fresh(), "life": Life.fresh(), "branches": [], "pacts": Pacts.fresh(), "nation": Nation.fresh(), "arena": Arena.fresh(), "album": []})
	var day := int(w.day)
	w.founder.fame = clampf(w.co.reputation * 0.4, 0.0, 40.0) # people know who built this company
	w.nation.vote += day
	w.nation.next += day
	w.arena.next += day
	news(w, "company", "The game was updated: robots, the arena, offices abroad, patents and pacts, laws and elections, life in the office and talks with your own models are new. And one day, the last race begins.", {})

## Version 8: tenants, single machines that fail, the network, own chips, tasks, the stock
## exchange, start-ups, marketing and decisions. A known company already has a brand.
static func _to_8(w: Dictionary) -> void:
	w.merge({"cloud": Cloud.fresh(), "ops": Ops.fresh(), "net": Net.fresh(), "chips": Chips.fresh(), "tasks": Tasks.fresh(), "stock": Stock.fresh(), "startups": Startups.fresh(), "promo": Promo.fresh(), "crisis": Crisis.fresh()})
	w.promo.brand = w.co.reputation * 0.3
	w.crisis.last = int(w.day)
	news(w, "company", "The game was updated: tenants, repairs, a world network, your own chips, tasks for people, the stock exchange, start-ups, marketing and difficult decisions are new.", {})

## Version 6 counts heat and electricity in kilowatts. What stands goes on running as it did.
static func _to_6(w: Dictionary) -> void:
	w["energy"] = Energy.fresh()
	for s in w.infra.sites:
		if s.has("plan"):
			Centre.settle(s)
	Campus.settle(w)
	Energy.adopt(w)
	news(w, "company", "The game was updated: machines now give off real heat, and electricity has a screen of its own.", {})

## Version 5 turned data centres into buildings. A finished one holds as many cards as before.
static func _to_5(w: Dictionary) -> void:
	for s in w.infra.sites:
		Centre.equip(s)
	Campus.settle(w) # with the new figures

## Version 3 gave every company a building of its own on a grid. Desks, GPU rooms and
## laboratories the company has stand in it from the start.
static func _to_3(w: Dictionary) -> void:
	w.infra["places"] = int(w.infra.rooms) * 4
	for a in w.fin.assets:
		if a.kind == "room":
			a.kind = "place"
			a.count = int(a.count) * 4
	w.campus = Campus.shell(int(w.infra.office), int(w.infra.desks), int(w.infra.places), int(w.infra.labs))
	Campus.settle(w)
	news(w, "company", "The company has a real building now: look around, move walls and furniture, and add rooms.", {})

## Version 2 added servers, datasets, model designs, benchmarks, hosting and rivals' models.
static func _to_2(w: Dictionary) -> void:
	for k in NEW_IN_2:
		if not w.has(k):
			w[k] = []
	var infra: Dictionary = w.infra
	infra.merge({"places": int(infra.rooms) * 4, "servers": {}, "racks": 0, "ram": 0.0, "net": "eth", "flash": 0.0, "broken": {}, "sites": [], "reserved": [], "spot": 0.0, "spot_out": 0, "edge": 0.0})
	w.rnd.merge({"funding": "normal", "lead": 0, "spent": 0.0})
	# the cards a company owns stand in servers from now on: it gets them for nothing
	if infra.servers.is_empty():
		infra.servers = {"bench": 1} if Infra.cards(w) <= 8 else {"r8": ceili(Infra.cards(w) / 8.0)}
	infra.racks = ceili(Infra.units(w) / float(Ai.RACK.units))
	infra.ram = maxf(64.0, minf(Infra.ram_need(w), Infra.ram_max(w)))
	if Infra.servers(w) > 4:
		infra.net = "fast"
	for a in Auto.AREAS:
		if not w.auto.perms.has(a):
			w.auto.perms[a] = false
	for m in w.models:
		Models.modernise(w, m)
	for r in w.rivals:
		Rivals.equip(w, r)
	if w.datasets.is_empty():
		Data.start(w)
	# each model that was already trained leaves its data in the studio
	for m in w.models:
		if not m.retired and C.DATA_PLANS.has(m.plan) and w.datasets.size() < 5:
			Data.package(w, m.plan, minf(Data.most_tokens(w), 20.0 * m.params), m.focus, Rnd.data_cost(m.size, m.plan))
	w.infra.storage = maxf(w.infra.storage, ceilf(Infra.storage_used(w) * 1.1))
	# programmes that were under way go on as they are
	for p in w.programs:
		if p.has("design"):
			continue
		var d := Rnd.quick(w, p.size, p.focus, int(p.parent))
		d.name = p.name
		d.version = p.version
		d["plan"] = p.plan
		var blend := Rnd._package(w, d, p.plan)
		var e := Models.evaluate(w, d, blend)
		p.merge({"design": d, "sets": [], "blend": blend, "tb": Infra.STORAGE[p.size], "goal": e.capability, "gap": e.gap, "paused": false, "budget_left": 0.0, "penalty": 0.0, "eased": false, "cost": {"data": Rnd.data_cost(p.size, p.plan), "computing": 0.0, "people": 0.0, "budget": 0.0}, "log": [],
			"use": 0.0, "vram": e.vram_need, "use_sum": 0.0, "train_days": 0, "speed": 0.0, "cu": 0.0, "cut": 0.0})
	for p in w.products:
		p.erase("real")
		p.merge({"quota": Products.FREE_QUOTA, "collect": false, "rep": clampf(p.satisfaction, 20.0, 80.0), "month_tokens": 0.0, "month_requests": 0.0, "month_income": 0.0, "tokens": 0.0, "requests": 0.0, "income": 0.0})
		if p.stage != "retired" and not Rnd.model(w, int(p.model)).is_empty() and Hosting.of_model(w, int(p.model)).is_empty():
			Hosting.ensure(w, int(p.model))
	# serving customers takes more computing than it did: the company starts with enough of it
	var short: float = Hosting.needs(w).need * 1.25 - Infra.capacity(w)
	if short > 0.0:
		infra.cloud = floorf(minf(Infra.cloud_limit(w), infra.cloud + ceilf(short)))
	news(w, "company", "The game was updated: hardware, datasets, model designs, benchmarks and hosting now have screens of their own.", {})

const NEW_IN_2 := ["datasets", "data_jobs", "data_offers", "runs", "benchmarks", "deployments", "outages", "api_stats", "transactions"]

## "" when the state is whole; otherwise what is wrong with it.
static func validate(w: Dictionary) -> String:
	for k in ["version", "seed", "rng", "day", "next", "cfg", "co", "staff", "depts", "fin", "infra", "rnd", "programs", "models", "products", "rivals", "market", "contracts", "events", "invest", "auto", "news", "timeline", "stats", "awards"]:
		if not w.has(k):
			return "missing: " + k
	if int(w.version) > VERSION:
		return "made by a newer version of the game"
	if int(w.version) >= 3 and w.get("campus", {}).get("rooms", []).is_empty():
		return "missing: campus"
	if int(w.version) >= 6 and not w.has("energy"):
		return "missing: energy"
	if int(w.version) >= 8:
		for k in ["cloud", "ops", "net", "chips", "tasks", "stock", "startups", "promo", "crisis"]:
			if not w.has(k):
				return "missing: " + k
	if int(w.version) >= 9:
		for k in ["race", "talk", "robots", "founder", "life", "branches", "pacts", "nation", "arena", "album"]:
			if not w.has(k):
				return "missing: " + k
	if int(w.version) >= 10:
		for k in ["alumni", "social", "guard"]:
			if not w.has(k):
				return "missing: " + k
	if int(w.version) >= 11:
		for k in ["crew", "commons", "museum", "fund", "ways", "chronicle"]:
			if not w.has(k):
				return "missing: " + k
	if int(w.version) >= 2:
		for k in NEW_IN_2:
			if not w.has(k):
				return "missing: " + k
		if not w.infra.has("servers") or not w.rivals.all(func(r): return r.has("models")):
			return "incomplete"
	if w.staff.is_empty() or w.rivals.is_empty() or C.SEGMENTS.keys().any(func(k): return not w.market.has(k) and (int(w.version) >= 10 or k != "space")) or w.depts.size() != C.DEPTS.size():
		return "incomplete"
	if not is_finite(w.fin.cash):
		return "bad numbers"
	var b := Fin.balance(w)
	if absf(b.assets - b.claims) > maxf(1.0, absf(b.assets) * 1e-6):
		return "the books don't balance"
	return ""
