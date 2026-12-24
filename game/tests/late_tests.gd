class_name LateTests
extends RefCounted
## Tests of what makes a long game: rivals who fight back, job offers, the cost of size,
## many model versions, whole wings of rooms, and what each team is told to do.

const PARTS := ["late_game", "offers", "size_costs", "many_models", "wings", "duties"]

static func late_game(t: Node) -> void:
	var small: Dictionary = t.fresh()
	t.ok(Rivals.alarm(small) == 0.0 and Rivals.alarm_goal(small) == 0.0, "nobody fears a new company")
	var w := AiTests.rich(t, 4)
	var m := AiTests.make(t, w)
	m.capability = Market.best_rival_capability(w) + 20.0
	for k in m.skills:
		m.skills[k] = m.capability
	Products.create(w, "Big", Bot.kind_for(w, "general"), "general", int(m.id), "subscription", Market.worth("general"))
	w.products[0].stage = "live"
	w.products[0].customers = w.market.general.accounts * 0.4
	w.market.general.unserved -= w.products[0].customers
	t.ok(Rivals.alarm_goal(w) > 0.5, "everybody fears the largest: %.2f" % Rivals.alarm_goal(w))
	var order := {}
	for level in C.DIFFICULTY:
		w.cfg.difficulty = level
		order[level] = Rivals.alarm_goal(w)
	t.ok(order.relaxed < order.standard and order.standard < order.tough and order.tough < order.expert, "the more so on harder levels: %s" % order)
	w.cfg.difficulty = "standard"
	# the same rivals with and without fear
	var calm: Dictionary = w.duplicate(true)
	var afraid: Dictionary = w.duplicate(true)
	afraid.co["alarm"] = 1.0
	calm.co["alarm"] = 0.0
	t.ok(Rivals.rival_weight_of(afraid) > Rivals.rival_weight_of(calm) * 1.3, "they win more customers")
	for i in 60:
		Rivals.weekly(calm)
		Rivals.weekly(afraid)
	t.ok(Market.best_rival_capability(afraid) > Market.best_rival_capability(calm) + 1.5, "and build better models: %.1f against %.1f" % [Market.best_rival_capability(afraid), Market.best_rival_capability(calm)])
	# corporations
	var n: int = w.rivals.size()
	w.co["alarm"] = 1.0
	Rivals.monthly(w)
	t.ok(w.rivals.size() == n + 1 and w.rivals[-1].id == "vastora", "a corporation from another trade enters")
	var giant: Dictionary = w.rivals[-1]
	t.ok(giant.products.has("general") and giant.cash >= w.fin.cash * 1.4 and not giant.models.is_empty(), "in the player's market, with more money")
	Rivals.monthly(w)
	t.ok(w.rivals.size() == n + 1, "the next one waits")
	for i in 18:
		w.co["alarm"] = 1.0
		w.day = int(w.day) + 30
		Rivals.monthly(w)
	t.ok(w.rivals.size() == n + 2 and Rivals.info("nordhelm").name == "Nordhelm Cloud", "for a year and a half")
	t.ok(w.rivals.all(func(r): return is_finite(r.cash) and is_finite(r.cap) and r.cap < 200.0), "all figures stay sane")
	w.day = int(w.day) / 7 * 7
	t.days(w, 60)
	t.ok(World.validate(w) == "", "and the world is whole: " + World.validate(w))
	t.ok(Saves.write("giants", w) == "" and t.diff(w, Saves.read("giants").w) == "", "it can be saved: " + t.diff(w, Saves.read("giants").w))

## A rival wants one of our people.
static func offers(t: Node) -> void:
	var w := AiTests.rich(t, 3)
	w.co["alarm"] = 1.0
	for i in 40:
		Rivals._tempt(w, 1.0)
	var wanted: Array = w.staff.filter(func(e): return e.has("offer"))
	t.ok(wanted.size() >= 3 and wanted.all(func(e): return e.offer.pay > e.salary * 1.1 and e.role != "ceo"), "%d people have better offers" % wanted.size())
	var e: Dictionary = wanted[0]
	t.ok(Staff.set_salary(w, int(e.id), e.offer.pay) == "" and not e.has("offer"), "whoever gets as much stays")
	var gone := 0
	var stayed := 0
	for x in wanted.slice(1):
		x.offer.until = w.day
		x.morale = 40.0
		Staff.offer_ends(w, x)
		if w.staff.has(x): stayed += 1
		else: gone += 1
	t.ok(gone >= 1, "of the others %d leave and %d stay" % [gone, stayed])
	t.ok(w.staff.all(func(x): return not x.has("offer") or int(x.offer.until) > int(w.day)), "nobody keeps an old offer")
	var calm := AiTests.rich(t, 3)
	for i in 40:
		Rivals._tempt(calm, 0.1)
	t.ok(calm.staff.all(func(x): return not x.has("offer")), "nobody bothers a company that isn't feared")
	t.ok(World.validate(w) == "", "the company is whole: " + World.validate(w))

## Customers have to be looked after: own teams do it for much less than agencies.
static func size_costs(t: Node) -> void:
	var w := AiTests.rich(t, 4)
	var m := AiTests.make(t, w)
	Products.create(w, "Big", Bot.kind_for(w, "general"), "general", int(m.id), "subscription", 100.0)
	w.products[0].stage = "live"
	var share := {}
	for n in [100.0, 3000.0, 30000.0, 300000.0]:
		w.products[0].customers = n
		share[n] = Products.service_share(w)
	t.ok(share[100.0] < 0.01 and share[3000.0] > share[100.0] and share[30000.0] > share[3000.0] and share[300000.0] <= 0.4, "it costs a small company nothing, and a large one a real part: %s" % share)
	w.products[0].customers = 30000.0
	var before := Products.service_share(w)
	for d in Products.SERVICE:
		w.depts[d].eff = 0.0
	var none := Products.service_share(w)
	for d in Products.SERVICE:
		w.depts[d].eff = 0.9
	t.ok(Products.service_share(w) < none * 0.45 and before <= none, "good teams save more than half of it")
	t.near(Fin.run_rate(w).by.service, Products.mrr(w) * Products.service_share(w), "the forecast knows it")
	var paid: float = w.fin.total.get("service", 0.0)
	while not World.is_month_end(int(w.day)):
		World.tick(w)
	World.tick(w)
	t.ok(w.fin.total.get("service", 0.0) < paid or w.fin.history[-1].lines.get("service", 0.0) < 0.0, "and it is on the books: %s" % w.fin.total.get("service", 0.0))
	t.ok(World.validate(w) == "", "which balance: " + World.validate(w))

## Forty versions, and still a short list.
static func many_models(t: Node) -> void:
	var w := AiTests.rich(t, 3)
	var first := AiTests.make(t, w)
	first.name = "Kivi"
	for k in 40:
		var m: Dictionary = first.duplicate(true)
		m.id = World.id(w)
		m.name = ["Kivi", "Elma", "Nar"][k % 3]
		m.version = "0.%d" % (k + 2)
		m.capability = first.capability + k * 0.5
		for d in m.skills:
			m.skills[d] = first.skills[d] + k * 0.5
		w.models.append(m)
	var all := Chooser.families(Chooser.usable(w), "general")
	t.ok(all.size() == 3 and all.reduce(func(s, f): return s + 1 + f.others.size(), 0) == 41, "three lines instead of 41, and nothing is missing")
	t.ok(int(all[0].best.id) == int(w.models[-1].id) and Chooser.worth(all[0].best, "general") >= Chooser.worth(all[1].best, "general"), "the best comes first")
	var err := Products.create(w, "Desk", Bot.kind_for(w, "general"), "general", int(first.id), "subscription", 100.0)
	t.ok(err == "", "a product on the first: " + err)
	var old := Models.leftovers(w)
	t.ok(old.size() == 41 - 3 - 1 and not old.any(func(m): return int(m.id) == int(first.id)), "%d versions aren't needed any more" % old.size())
	t.ok(Models.retire_leftovers(w) == "" and Chooser.usable(w).size() == 4 and Models.retire_leftovers(w) != "", "they are put away in one go, and not twice")
	t.ok(w.models.size() == 41 and World.validate(w) == "", "their records stay: " + World.validate(w))
	# a product that follows its family
	var p: Dictionary = w.products[0]
	var better: Dictionary = first.duplicate(true)
	better.id = World.id(w)
	better.version = "2.0"
	for d in better.skills:
		better.skills[d] += 9.0
	w.models.append(better)
	Products.follow(w, better)
	t.ok(int(p.model) == int(first.id), "a product stays on its model")
	t.ok(Products.set_follow(w, int(p.id), true) == "", "unless the player says otherwise")
	Products.follow(w, better)
	t.ok(int(p.model) == int(better.id), "then it moves to a better version by itself")
	var worse: Dictionary = first.duplicate(true)
	worse.id = World.id(w)
	w.models.append(worse)
	Products.follow(w, worse)
	t.ok(int(p.model) == int(better.id), "but never to a weaker one")

## Whole wings of rooms, in all four directions.
static func wings(t: Node) -> void:
	var w: Dictionary = t.fresh()
	var n := 0
	for k in Build.BLUEPRINTS:
		var b: Dictionary = Build.BLUEPRINTS[k]
		t.ok(Build.PRINT_SETS.has(b.set), k + " has a place on the shelf")
		if not b.has("parts"):
			continue
		n += 1
		var parts := Campus.parts_of(b)
		var taken := {}
		var clean := true
		for p in parts:
			for x in p.size[0]:
				for z in p.size[1]:
					var cell := Vector2i(p.x + x, p.z + z)
					clean = clean and not taken.has(cell) and cell.x < b.size[0] and cell.y < b.size[1] and cell.x >= 0 and cell.y >= 0
					taken[cell] = true
		t.ok(clean, k + ": its rooms fit into it, and none lies on another")
		var pieces: int = parts.reduce(func(s, p): return s + p.items.size(), 0)
		for turn in 4:
			var e := Campus.shell(1, 0, 0, 0)
			e.rooms = []
			e.items = []
			e.holes = {}
			e.walls = {}
			e.land = [[-60, -60, 160, 160]]
			if b.get("at", "") == "site":
				e["site"] = 1
			t.ok(Campus.stamp(e, b, 0, 0, turn) == "", "%s, turn %d" % [k, turn])
			t.ok(e.rooms.size() == parts.size() and e.items.size() >= pieces - parts.size() * 2, "%d rooms and %d of %d pieces" % [e.rooms.size(), e.items.size(), pieces])
			t.ok(Campus.trouble_ways(e).is_empty(), "%s, turn %d: everybody gets everywhere: %s" % [k, turn, Campus.trouble_ways(e)])
			CampusTests.whole(t, e, "%s, turn %d" % [k, turn])
	t.ok(n >= 8, "%d wings" % n)
	t.ok(Build.BLUEPRINTS.size() >= 40, "%d blueprints" % Build.BLUEPRINTS.size())
	# a data centre block has all it needs
	for k in ["wing_dc", "wing_dc2", "wing_bath"]:
		var c := Campus.shell(1, 0, 0, 0)
		c.rooms = []
		c.items = []
		c.holes = {}
		c.land = [[-60, -60, 160, 160]]
		c["site"] = 1
		Campus.stamp(c, Build.BLUEPRINTS[k], 0, 0, 0)
		var fx := Campus.measure(c)
		t.ok(Centre.powered(fx) == fx.load and fx.load > 0, "%s: power for all %d loads" % [k, fx.load])
		w.energy.util = 1.0
		var o := Energy.building(w, fx, "atlantic", fx.load * 12 * Energy.card_kw(w, "k4"))
		t.ok(o.temp < 28.0, "%s stays cool with good cards: %.0f degrees" % [k, o.temp])
	t.ok(Campus.stamp(w.campus, Build.BLUEPRINTS.wing_dc, 0, 0, 0) != "", "a data centre block doesn't stand beside the office")

## Every team can say what it does today.
static func duties(t: Node) -> void:
	for w in [t.fresh(), AiTests.rich(t, 4)]:
		World.tick(w)
		for d in C.DEPTS:
			var x := Staff.effect(w, d)
			var said := T.t(x[0], x[1])
			t.ok(said != "" and not said.contains("{") and not said.contains("nan"), "%s: %s" % [d, said])
	var w := AiTests.rich(t, 4)
	var before: float = Staff.effect(w, "support")[1].n.to_float()
	for i in 6:
		w.staff.append(Staff.make_person(w, "supporter", 3))
	Staff.recount(w)
	t.days(w, 40)
	t.ok(Staff.effect(w, "support")[1].n.to_float() > before, "more people do more")
