class_name EstateTests
extends RefCounted
## Tests of the data centres as a business: tenants, certificates, single machines that fail, power cuts.

const PARTS := ["tenants", "audits", "failures", "blackouts", "landlords", "network", "releases", "extremes", "skies", "chips", "people_tasks", "exchange", "startups", "evenings", "decisions", "sounds"]

## A company with a finished data centre, its agreement and an open cloud business.
static func owner(t: Node, kind := "centre", stage := 4) -> Dictionary:
	var w := AiTests.rich(t, stage)
	w.energy.deals.append({"id": World.id(w), "kind": "grid", "type": "large", "region": w.co.region, "kw": 30000.0, "month": 2.8, "rate": 0.13, "ready": 0, "until": 9999})
	w.infra.sites = [Centre.found(w, kind, w.co.region, 0, 0, true)]
	Cloud.start(w, "Zeytin Cloud")
	return w

static func offer(w: Dictionary, change := {}) -> Dictionary:
	var o := {"id": World.id(w), "trade": "shop", "name": "Aster Market", "region": w.co.region, "level": 0, "temp": 28.0, "up": 99.0, "months": 12, "until": int(w.day) + 45, "racks": 10, "kw": 6.0, "pay": 15000.0}
	o.merge(change, true)
	Cloud.of(w).offers.append(o)
	return o

static func tenants(t: Node) -> void:
	var small: Dictionary = t.fresh()
	t.ok(Cloud.start(small, "X") != "" and Cloud.month(small) == 0.0, "a garage lets no racks")
	var w := owner(t)
	var s: Dictionary = w.infra.sites[0]
	var id := int(s.id)
	t.ok(Cloud.of(w).open and Cloud.start(w, "Y") != "", "the business opens once")
	var slots := Infra.slots(w)
	var free := Cloud.free_racks(w, s)
	t.ok(free == 128, "a data centre has %d free racks" % free)
	var o := offer(w)
	t.ok(Cloud.accept(w, int(o.id), 0) != "" and Cloud.accept(w, 999, id) != "", "they need a building, and an offer")
	var before: float = Energy.place(w, id).draw
	t.ok(Cloud.accept(w, int(o.id), id) == "", "a shop moves in")
	t.ok(int(s.let) == 10 and Infra.slots(w) == slots - 120 and Cloud.free_racks(w, s) == free - 10, "its racks aren't ours any more")
	t.ok(Energy.place(w, id).draw > before + 10 * 6.0 * 0.9, "and its machines draw power: %.0f kW more" % (Energy.place(w, id).draw - before))
	var tenant: Dictionary = Cloud.of(w).tenants[0]
	t.ok(Cloud.pay_of(w, tenant) > tenant.pay * 1.1, "it pays for its electricity as well")
	t.ok(Cloud.map(w, id).size() == 5, "ten rack loads are five dense racks: %d" % Cloud.map(w, id).size())
	# what doesn't fit
	t.ok(Cloud.fits(w, offer(w, {"racks": 400}), id) != "", "too many racks")
	t.ok(Cloud.fits(w, offer(w, {"level": 3}), id) != "", "a bank wants a certificate")
	t.ok(Cloud.fits(w, offer(w, {"racks": 60, "kw": 90.0}), id) != "", "too much heat")
	t.ok(Cloud.fits(w, offer(w, {"region": "southern" if w.co.region != "southern" else "pacific"}), id) != "", "the wrong region")
	# a good month
	var paid: float = w.fin.total.get("cloud_sales", 0.0)
	w.cfg.events = 0.0
	t.days(w, 62)
	t.ok(w.fin.total.get("cloud_sales", 0.0) > paid + tenant.pay * 0.9, "rent comes in every month")
	t.ok(tenant.last > 99.9 and tenant.mood > 60.0, "a building without failures keeps its word: %.2f%%, mood %.0f" % [tenant.last, tenant.mood])
	t.ok(World.validate(w) == "", "the books are right: " + World.validate(w))
	# a bad month: the rooms are too warm for them
	tenant.temp = 10.0
	var refunds: float = w.fin.total.get("penalties", 0.0)
	t.days(w, 40)
	t.ok(w.fin.total.get("penalties", 0.0) < refunds and tenant.mood < 60.0, "whoever breaks the promise pays")
	t.days(w, 120)
	t.ok(Cloud.of(w).tenants.is_empty() and int(s.let) == 0, "and loses the tenant")
	# computing
	w.infra.gpus = {"k4": 400}
	w.energy.util = 1.0
	Energy.fit_out(w, w.infra.gpus)
	var cu := Cloud.free_cu(w)
	var film := offer(w, {"trade": "film", "cu": 300.0, "pay": 60000.0})
	film.erase("racks")
	t.ok(Cloud.accept(w, int(film.id), 0) == "", "a film studio rents computing: " + Cloud.why(w, film, 0))
	t.ok(Cloud.free_cu(w) < cu - 200.0 and Cloud.rented_cu(w) == 300.0, "which training can't use any more")
	t.ok(Cloud.bad_hours(w, Cloud.of(w).tenants[-1]) == 0.0, "it gets all of it")
	w.infra.gpus = {"k4": 40}
	t.ok(Cloud.bad_hours(w, Cloud.of(w).tenants[-1]) > 5.0, "without the cards it waits")
	t.ok(Cloud.set_price(w, 3.0) != "" and Cloud.set_price(w, 0.8) == "", "prices stay sane")
	t.ok(Cloud.evict(w, int(Cloud.of(w).tenants[-1].id)) == "" and Cloud.of(w).tenants.is_empty(), "a contract can be ended for money")
	t.ok(Saves.write("cloud", w) == "" and t.diff(w, Saves.read("cloud").w) == "", "all of it is saved: " + t.diff(w, Saves.read("cloud").w))

static func audits(t: Node) -> void:
	var w := owner(t)
	w.cfg.events = 0.0
	var s: Dictionary = w.infra.sites[0]
	var id := int(s.id)
	t.ok(Cloud.checks(w, s, 1).all(func(x): return x[2]), "the ready-made data centre passes level 1: %s" % [Cloud.checks(w, s, 1).filter(func(x): return not x[2])])
	for level in range(1, 5):
		for x in Cloud.checks(w, s, level):
			t.ok(not T.t(x[0], x[1]).contains("{"), "level %d: %s" % [level, T.t(x[0], x[1])])
	t.ok(Cloud.checks(w, s, 4).size() > Cloud.checks(w, s, 3).size() and Cloud.checks(w, s, 3).size() > Cloud.checks(w, s, 1).size(), "each level asks for more")
	t.ok(Cloud.checks(w, s, 4).any(func(x): return not x[2]), "nobody gets level 4 for nothing")
	var cash: float = w.fin.cash
	t.ok(Cloud.ask_audit(w, id, 1) == "" and w.fin.cash < cash and Cloud.ask_audit(w, id, 2) != "", "one auditor at a time")
	t.days(w, 22)
	t.ok(Cloud.cert(w, s) == 1, "three weeks later the certificate is there")
	t.ok(Cloud.ask_audit(w, id, 1) != "", "nobody needs it twice")
	t.ok(Cloud.ask_audit(w, id, 4) == "", "level 4 is tried")
	t.days(w, 22)
	t.ok(Cloud.cert(w, s) == 1, "and refused")
	s.cert_until = int(w.day) + 5
	t.days(w, 40)
	t.ok(Cloud.cert(w, s) == 0, "a certificate runs out")
	# everything an auditor could want
	s.fx.ups = s.fx.load * 3
	s.fx.feeds = s.fx.load * 3
	s.fx.chilled = 9000.0
	s.fx.guard = 1
	s.fx.watch = 9
	for h in s.fx.halls:
		h.suppress = 1
	s.fx.sig = 12
	for i in 6:
		var e := Staff.make_person(w, "infra_engineer", 2)
		e["site"] = id
		w.staff.append(e)
	Staff.recount(w)
	t.ok(Cloud.checks(w, s, 4).all(func(x): return x[2]), "a perfect building passes: %s" % [Cloud.checks(w, s, 4).filter(func(x): return not x[2])])

## Single machines fail, do harm and are repaired.
static func failures(t: Node) -> void:
	var w := owner(t)
	w.cfg.events = 0.0
	w.infra.gpus = {"k4": 1500}
	w.energy.util = 1.0
	Energy.fit_out(w, w.infra.gpus)
	var s: Dictionary = w.infra.sites[0]
	var id := int(s.id)
	var pods: Array = s.plan.items.filter(func(i): return i.kind == "pod")
	var before := Infra.capacity(w)
	var j := Ops.fail(w, id, pods[0], "psu")
	t.ok(int(j.cards) == 24 and Infra.broken(w, "k4") == 24 and Infra.capacity(w) < before, "a dense rack takes its 24 cards along")
	t.ok(Ops.fail(w, id, pods[0]).is_empty(), "it can't fail twice")
	var chillers: Array = s.plan.items.filter(func(i): return i.kind == "chiller")
	var temp: float = Energy.place(w, id).temp
	for c in chillers:
		Ops.fail(w, id, c, "pump")
	t.ok(s.fx.chilled == 0.0 and Energy.place(w, id).temp > temp + 8.0, "without chillers the halls get hot: %.0f instead of %.0f degrees" % [Energy.place(w, id).temp, temp])
	t.ok(Campus.trouble(w, s.plan).is_empty(), "the building can still be changed meanwhile: %s" % [Campus.trouble(w, s.plan)])
	t.ok(Ops.open_at(w, id).size() == 1 + chillers.size() and Ops.open_at(w, 0).is_empty(), "every failure is a job of its own")
	# repairs
	var e: Dictionary = Ops.crew(w)[0]
	t.ok(Ops.send(w, int(j.id), int(e.id)) == "" and int(j.who) == int(e.id), "somebody is sent")
	t.ok(Ops.send(w, int(j.id), int(w.staff[0].id)) != "", "but not the founder")
	Ops.set_auto(w, false)
	var left: float = Ops.of(w).jobs[1].left
	Ops.daily(w)
	t.ok(j.left < j.work and Ops.of(w).jobs[1].left == left, "only that job moves on")
	for i in 40:
		Ops.daily(w)
	t.ok(Ops.job_of(w, id, int(pods[0].id)).is_empty() and Infra.broken(w, "k4") == 0 and not pods[0].has("off"), "repaired: all cards run")
	Ops.set_auto(w, true)
	for i in 60:
		Ops.daily(w)
	t.ok(Ops.of(w).jobs.is_empty() and s.fx.chilled > 0.0 and Energy.place(w, id).temp < temp + 1.0, "free people repair the rest, and it cools down")
	var k := Ops.fail(w, id, chillers[0])
	var cash: float = w.fin.cash
	t.ok(Ops.experts(w, int(k.id)) == "" and w.fin.cash < cash and Ops.of(w).jobs.is_empty(), "specialists do it at once, for money")
	# wear
	for i in 52:
		Ops.weekly(w)
	var worn := Ops.health(w, id)
	t.ok(worn < 95.0 and worn > 50.0, "a year wears machines down to %.0f%%" % worn)
	t.ok(Ops.maintain(w, id) == "" and Ops.health(w, id) > 99.0 and Ops.maintain(w, id) != "", "maintenance makes them good again, and not twice a week")
	t.ok(Ops.set_plan(w, id, "half") == "" and Ops.set_plan(w, id, "never") != "", "it can be planned")
	# old machines fail more often
	var n := {}
	for hp in [100.0, 25.0]:
		var v: Dictionary = w.duplicate(true)
		v.cfg.events = 1.0
		for i in 60:
			for x in Centre.find(v, id).plan.items:
				x["hp"] = hp
			Ops.weekly(v)
			n[hp] = n.get(hp, 0) + Ops.of(v).jobs.size()
			for x in Ops.of(v).jobs.duplicate():
				Ops._mended(v, x)
	t.ok(n[25.0] > n[100.0] * 1.5 and n[100.0] > 0, "worn machines fail more often: %d against %d in 60 weeks" % [n[25.0], n[100.0]])
	# a tenant's rack
	var o := offer(w)
	Cloud.accept(w, int(o.id), id)
	var theirs: int = Cloud.map(w, id).keys()[0]
	var q := Ops.fail(w, id, Campus.item(s.plan, theirs))
	t.ok(int(q.tenant) == int(Cloud.of(w).tenants[0].id) and int(q.cards) == 0 and Cloud.bad_hours(w, Cloud.of(w).tenants[0]) > 1.0, "when a tenant's rack fails, the tenant waits")
	# what is sold needs no repair
	Campus.remove(s.plan, theirs)
	Ops.daily(w)
	t.ok(Ops.of(w).jobs.is_empty() and World.validate(w) == "", "a job ends with its machine: " + World.validate(w))

static func blackouts(t: Node) -> void:
	var w := owner(t)
	w.infra.gpus = {"k4": 1500}
	var s: Dictionary = w.infra.sites[0]
	t.ok(Ops.blackout(w, "southern" if w.co.region != "southern" else "pacific", 10.0) == 0, "a power cut elsewhere hurts nobody")
	t.ok(s.plan.items.any(func(i): return i.kind == "generator"), "the ready-made building has a generator")
	Ops.blackout(w, w.co.region, 10.0)
	t.ok(Ops.open_at(w, int(s.id)).is_empty(), "so ten hours are no problem there")
	for i in s.plan.items:
		if i.kind == "generator":
			i["off"] = true
	Centre.settle(s)
	t.ok(Ops.blackout(w, w.co.region, 10.0) >= 1 and not Ops.open_at(w, int(s.id)).is_empty(), "without it the machines have to be started again")
	t.ok(Ops.open_at(w, int(s.id))[0].tenant == -1 and Infra.broken(w, "k4") > 500, "all of them: %d cards" % Infra.broken(w, "k4"))
	for i in 60:
		Ops.daily(w)
	t.ok(Infra.broken(w, "k4") == 0, "after some days they run again")

## Two years of the whole business, with somebody who takes whatever fits.
static func landlords(t: Node) -> void:
	var w := owner(t)
	var s: Dictionary = w.infra.sites[0]
	Cloud.ask_audit(w, int(s.id), 1)
	var most := 0
	for i in 730:
		World.tick(w)
		if i % 7 == 0:
			for o in Cloud.of(w).offers.duplicate():
				Cloud.accept(w, int(o.id), int(s.id) if not o.has("cu") else 0)
		most = maxi(most, int(s.get("let", 0)))
	var c := Cloud.of(w)
	t.ok(most >= 25 and c.total > 300000.0, "%d racks were let, and %s came in" % [most, T.money(c.total)])
	t.ok(Cloud.month(w) < Ai.SITES.centre.price * 0.2, "but nobody gets rich overnight: %s a month" % T.money(Cloud.month(w)))
	t.ok(int(Ops.of(w).done) > 0 or not Ops.of(w).jobs.is_empty(), "machines failed and were repaired: %d" % int(Ops.of(w).done))
	t.ok(int(s.let) == Cloud.at(w, int(s.id)).reduce(func(n, x): return n + int(x.racks), 0) and World.validate(w) == "", "every rack is counted once: " + World.validate(w))
	print("    after two years: %d tenants, %d racks, %s a month, fame %.0f, %d repairs, %d moved out" % [c.tenants.size(), int(s.let), T.money(Cloud.month(w)), c.fame, int(Ops.of(w).done), int(c.lost)])

static func network(t: Node) -> void:
	for a in C.REGIONS:
		for b in C.REGIONS:
			t.ok(a == b or Net.FAR.has(Net.key(a, b)), "%s and %s have a distance" % [a, b])
	var w := AiTests.rich(t, 4)
	var one := Net.far(w)
	t.near(one, 1.13, "one place and nothing else: answers take as long as they always did", 0.05)
	t.ok(Net.delays(w)[w.co.region] < 10.0 and Net.average(w) > 80.0, "far customers wait: %.0f ms" % Net.average(w))
	var need := Net.cached(w)
	for r in C.REGIONS:
		t.ok(Net.set_pop(w, r, 1) == "", "an access point in " + r)
	t.ok(Net.far(w) < one - 0.08 and Net.cached(w) > need + 0.05, "access points bring answers closer: %.2f instead of %.2f" % [Net.far(w), one])
	var away: String = "pacific" if w.co.region != "pacific" else "atlantic"
	var before: float = Net.ways(w)[away]
	t.ok(Net.lay(w, "lease", w.co.region, away) == "" and Net.lay(w, "lease", w.co.region, away) != "", "a leased line, once")
	t.ok(Net.ways(w)[away] == before, "it doesn't work before it is ready")
	Net.of(w).links[0].ready = 0
	t.ok(Net.ways(w)[away] < before * 0.8, "then the way is shorter: %.0f instead of %.0f ms" % [Net.ways(w)[away], before])
	t.ok(Net.lay(w, "own", w.co.region, away) == "" and Net.of(w).links.size() == 1, "a cable of one's own takes its place")
	t.ok(Net.drop(w, int(Net.of(w).links[0].id)) != "", "and can't be given up")
	Net.of(w).links[0].ready = 0
	t.ok(Net.income(w) > 10000.0 and World.validate(w) == "", "others pay for it: " + World.validate(w))
	# two data centres at different ends of the world help each other
	w.infra.sites = [Centre.found(w, "hall", away, 0, 0, true)]
	t.ok(Net.hubs(w).size() == 2 and Net.joined(w) == 2 and Net.smooth(w) < 1.0, "joined data centres share their busiest hours")
	Net.of(w).links[0]["cut"] = int(w.day) + 10
	t.ok(Net.joined(w) == 0 and Net.smooth(w) == 1.0, "not while the cable is torn")
	# attacks
	var m := AiTests.make(t, w)
	Hosting.deploy(w, int(m.id))
	w.deployments[0].requests = 1000.0
	var held := {}
	for level in Net.SHIELDS.size():
		Net.of(w).shield = level
		held[level] = 0
		for i in 60:
			held[level] += 1 if Net.attack(w) else 0
			w.outages = []
	t.ok(held[0] < held[1] and held[1] < held[2] and held[3] >= 57, "a better shield stops more: %s of 60" % held)
	Net.of(w).shield = 0
	while Net.attack(w): pass
	t.ok(w.outages.size() == 1 and w.outages[0].cause == "attack", "an attack that gets through brings a service down")
	t.ok(Net.set_shield(w, 9) != "" and Net.set_pop(w, "moon", 1) != "", "only what exists")
	var sum := 0.0
	for h in 24:
		sum += Net.demand("pacific", h)
	t.near(sum / 24.0, 1.0, "a day has the demand of a day")
	t.ok(WorldMap.dots().size() > 700, "the map has %d dots of land" % WorldMap.dots().size())
	t.ok(Saves.write("net", w) == "" and t.diff(w, Saves.read("net").w) == "", "the network is saved: " + t.diff(w, Saves.read("net").w))

## New versions for a few customers first.
static func releases(t: Node) -> void:
	var w := AiTests.rich(t, 3)
	w.cfg.events = 0.0
	var a := AiTests.make(t, w)
	var b: Dictionary = a.duplicate(true)
	b.id = World.id(w)
	b.version = "0.9"
	for k in b.skills:
		b.skills[k] += 8.0
	w.models.append(b)
	Products.create(w, "Desk", Bot.kind_for(w, "general"), "general", int(a.id), "subscription", 100.0)
	var p: Dictionary = w.products[0]
	p.stage = "live"
	p.customers = 5000.0
	Hosting.ensure(w, int(a.id))
	var old := Products.fit_of(w, p)
	t.ok(Products.roll_out(w, int(p.id), int(b.id), "steps") == "" and p.roll.part == 0.05, "five per cent first")
	t.ok(Products.roll_out(w, int(p.id), int(b.id), "steps") != "", "one change at a time")
	t.ok(w.deployments.size() == 2, "both models run")
	var needs: Dictionary = Hosting.needs(w).by
	var ids: Array = w.deployments.map(func(d): return d.id)
	t.ok(needs[ids[0]].need > needs[ids[1]].need * 5.0 and needs[ids[1]].need > 0.0, "the old one still answers most")
	t.ok(Products.fit_of(w, p) > old and Products.fit_of(w, p) < old + 1.0, "customers notice a little of it")
	t.ok(Models.retire(w, int(b.id)) != "" and Models.retire(w, int(a.id)) != "", "neither can be put away now")
	t.days(w, 8)
	t.ok(p.has("roll") and p.roll.part == 0.25, "a quarter after a week")
	t.ok(Products.roll_on(w, int(p.id)) == "" and p.roll.part == 0.5, "the player can hurry")
	t.days(w, 9)
	t.ok(not p.has("roll") and int(p.model) == int(b.id), "then everybody uses it")
	# a hidden fault
	var c: Dictionary = b.duplicate(true)
	c.id = World.id(w)
	c.version = "0.95"
	c["fault"] = 1.0
	w.models.append(c)
	var mood: float = p.satisfaction
	Products.roll_out(w, int(p.id), int(c.id), "steps")
	t.days(w, 40)
	t.ok(not p.has("roll") and int(p.model) == int(b.id) and c.known, "a fault shows among the first customers, and everybody goes back")
	var little: float = mood - p.satisfaction
	p.satisfaction = mood
	c.erase("known")
	Products.change_model(w, int(p.id), int(c.id))
	var low := mood
	for i in 40:
		World.tick(w)
		low = minf(low, p.satisfaction)
	t.ok(mood - low > 9.0 and mood - low > little + 5.0, "all at once hurts much more: %.1f against %.1f points" % [mood - low, little])
	t.ok(Models.mend(w, int(b.id)) != "" and Models.mend(w, int(c.id)) == "" and Models.mend(w, int(c.id)) != "", "the engineers repair it")
	t.days(w, 60)
	t.ok(not c.has("fault") and not c.has("known"), "and it is gone")
	# two against each other
	t.ok(Products.roll_out(w, int(p.id), int(a.id), "duel") == "" and p.roll.part == 0.5, "half and half")
	t.days(w, 32)
	t.ok(not p.has("roll") and int(p.model) == int(c.id), "the better one stays")
	t.ok(Products.roll_out(w, int(p.id), int(a.id), "steps") == "" and Products.roll_back(w, int(p.id)) == "" and Products.roll_back(w, int(p.id)) != "", "a change can be taken back")
	# options of a service
	var d := Hosting.of_model(w, int(p.model))
	var full: float = Hosting.needs(w).need
	t.ok(Hosting.set_flag(w, int(d.id), "cache", true) == "" and Hosting.needs(w).need < full * 0.9, "remembered answers save computing")
	p.customers = 4000000.0
	Hosting.daily(w)
	var short: float = Hosting.short(w, p, Infra.split(w))
	t.ok(Hosting.set_flag(w, int(d.id), "burst", true) == "" and Hosting.short(w, p, Infra.split(w)) < short * 0.5 and Hosting.burst_cost(w, d) > 0.0, "rented peaks help, and cost money")
	t.ok(World.validate(w) == "", "the books are right: " + World.validate(w))

static func extremes(t: Node) -> void:
	var w := AiTests.rich(t, 4)
	w.infra.regions = C.REGIONS.keys()
	w.fin.cash = 5e8
	for k in ["mine", "polar", "desert", "deep"]:
		var x: Dictionary = Ai.SITES[k]
		t.ok(Energy.CLIMATE.has(x.climate) and Mats.LAND.has(x.terrain), k + " has a climate and a ground")
		for r in C.REGIONS:
			if not x.regions.has(r):
				t.ok(Infra.build_site(w, k, r) == "There is no such place in that region.", "no %s in %s" % [k, r])
				break
	var temp := {}
	var cooling := {}
	for k in ["centre", "polar", "desert", "deep", "mine"]:
		w.infra.sites = [Centre.found(w, k, w.co.region, 0, 0, true)]
		w.infra.gpus = {"k4": Infra.slots(w)}
		w.energy.util = 1.0
		w.energy.extra = 5000.0
		var o := Energy.building(w, w.infra.sites[0].fx, Energy.clime(w.infra.sites[0]), Energy.machines(w, true) * 0.8)
		cooling[k] = o.cooling
		temp[k] = o.temp
	t.ok(cooling.polar < cooling.centre * 0.5 and cooling.deep < cooling.centre * 0.6, "ice and sea cool for next to nothing: %s" % cooling)
	t.ok(temp.desert > temp.polar, "the desert is warmer: %s" % temp)
	var s := Centre.found(w, "desert", w.co.region, 0, 0, true)
	t.ok(s.fx.kwp > 50.0, "a desert station comes with solar fields: %.0f kW" % s.fx.kwp)
	w.infra.sites = [s]
	t.ok(Energy.flows(w, int(s.id)).panels > s.fx.kwp * 6.0, "which see much sun")
	var deep := Centre.found(w, "deep", w.co.region, 0, 0, true)
	var b := Campus.bounds(deep.plan)
	t.ok(Campus.place(deep.plan, "solar_3", b.position.x + 1, b.position.y + 1, 0) != "" and deep.plan.offers.is_empty(), "nothing stands outside under the sea")
	# far away
	w.infra.sites = [deep, Centre.found(w, "centre", w.co.region, 0, 0, true)]
	var e: Dictionary = Ops.crew(w)[0]
	t.ok(Ops.speed(w, e, int(deep.id)) < Ops.speed(w, e, int(w.infra.sites[1].id)) * 0.5, "a repair under the sea takes long")
	w.infra.gpus = {"k4": 3000}
	w.cfg.events = 0.0
	for i in 52:
		Ops.weekly(w)
	t.ok(Ops.health(w, int(deep.id)) > Ops.health(w, int(w.infra.sites[1].id)) + 4.0, "but machines last longer there: %.0f%% against %.0f%%" % [Ops.health(w, int(deep.id)), Ops.health(w, int(w.infra.sites[1].id))])
	t.ok(Ops.blackout(w, w.co.region, 90.0) >= 1 and Ops.open_at(w, int(deep.id)).is_empty(), "and storms don't reach it")

static func skies(t: Node) -> void:
	for r in Energy.CLIMATE:
		var n := {}
		for d in 1461:
			var k := Energy.weather(r, d)
			n[k] = n.get(k, 0) + 1
			t.ok(Site.SKY.has(k), "%s has a name" % k) if not Site.SKY.has(k) else null
		if Energy.CLIMATE[r].get("calm", false):
			t.ok(n.keys() == ["calm"], r + " has no sky")
		elif r == "polar":
			t.ok(n.get("snow", 0) > 200 and n.get("rain", 0) + n.get("storm", 0) < 120, "it snows in the Arctic: %s" % n)
		elif r == "desert":
			t.ok(n.get("clear", 0) > 1000 and n.get("sand", 0) > 30 and not n.has("rain"), "it never rains in the desert: %s" % n)
		else:
			t.ok(n.get("clear", 0) + n.get("cloud", 0) > 700 and n.get("rain", 0) > 80 and n.get("storm", 0) in range(20, 260) and n.get("heat", 0) in range(5, 220), "%s has ordinary weather: %s" % [r, n])
	t.ok(Energy.season("anatolia", 196) == "summer" and Energy.season("anatolia", 15) == "winter" and Energy.season("anatolia", 105) == "spring" and Energy.season("anatolia", 288) == "autumn", "seasons come in their order")
	t.ok(Energy.season("southern", 196) == "winter", "and half a year later in the south")
	# snow lies on panels
	var w := AiTests.rich(t, 3)
	w.co.region = "continental"
	w.campus.fx.kwp = 100.0
	w.campus.fx.sig = 9
	for d in range(1, 400):
		if Energy.weather("continental", d) == "snow":
			t.near(Energy.flows(w, 0, d).panels, 100.0 * Energy.sun("continental", d) * 0.85 * 0.25, "panels under snow give a quarter")
			break
	# storms tear power lines down, now and then
	w.infra.gpus = {"k4": 60}
	var dark := 0
	for i in 1100:
		w.day = i
		Energy._storms(w)
		dark = maxi(dark, int(Ops.of(w).get("cuts", 0)))
	t.ok(dark in range(1, 16), "%d power cuts in three years" % dark)

static func chips(t: Node) -> void:
	var small: Dictionary = t.fresh()
	t.ok(Chips.begin(small, Chips.blank()) != "", "a garage builds no chips")
	var w := AiTests.rich(t, 4)
	for i in 6:
		w.staff.append(Staff.make_person(w, "scientist", 2))
	Staff.recount(w)
	t.days(w, 3)
	var d := Chips.blank()
	d.name = "Zeytin 1"
	var plain := Chips.evaluate(w, d)
	var market := Chips.rival_card(w)
	var with := func(k: String, v: String) -> Dictionary:
		var x := d.duplicate()
		x[k] = v
		return Chips.evaluate(w, x)
	t.ok(plain.cu > market.cu * 0.4 and plain.cu < market.cu * 1.1, "a first chip comes close to the market: %.0f%%" % (plain.cu / market.cu * 100.0))
	t.ok(plain.unit < Infra.gpu_price(w, "condor_xl") * plain.cu / market.cu, "and is cheaper to make than to buy")
	t.ok(with.call("area", "large").cu > plain.cu * 1.5 and with.call("area", "large").yield < plain.yield, "large chips are strong and often faulty")
	t.ok(with.call("node", "next").watts / with.call("node", "next").cu < plain.watts / plain.cu * 0.9 and with.call("node", "next").mask > plain.mask * 2.0, "the newest process saves electricity and costs a fortune")
	t.ok(with.call("focus", "serve").serve > 1.5 and with.call("clock", "fast").fail > plain.fail and with.call("memory", "much").vram > plain.vram * 2.0, "every choice does what it says")
	for k in Chips.PARTS:
		for v in Chips.PARTS[k]:
			var e: Dictionary = with.call(k, v)
			t.ok(e.cu > 0.0 and e.unit > 0.0 and e.yield <= 1.0 and is_finite(e.days), "%s %s is possible" % [k, v])
	t.ok(Chips.begin(w, d) == "" and Chips.begin(w, d) != "", "one chip at a time")
	t.ok(Chips.tape_out(w) != "", "no masks before the design is ready")
	var p: Dictionary = Chips.of(w).project
	for i in 900:
		World.tick(w)
		if p.state != "design": break
	t.ok(p.state == "ready", "the engineers finish it in %d days" % (int(w.day) - int(p.started)))
	var cash: float = w.fin.cash
	t.ok(Chips.tape_out(w) == "" and w.fin.cash < cash - p.plan.mask * 0.99, "the masks are paid")
	t.days(w, Chips.MASK_DAYS + 1)
	t.ok(p.state == "samples" and p.result.speed > 0.4, "samples: %s" % p.result)
	var first: Dictionary = p.result.duplicate()
	t.ok(Chips.respin(w) == "", "new masks")
	t.days(w, Chips.RESPIN_DAYS + 1)
	t.ok(p.result.speed >= first.speed and p.result.yield >= first.yield and p.result.watts <= first.watts, "never make it worse")
	t.ok(Chips.release(w) == "" and Chips.of(w).project.is_empty() and Chips.of(w).made.size() == 1, "it is good enough")
	var c: Dictionary = Chips.of(w).made[0]
	t.ok(C.GPUS.has(c.key) and C.GPUS[c.key].name == "Zeytin 1", "it stands among all cards")
	t.ok(Infra.buy_gpus(w, c.key, 5) != "", "but none has been made")
	t.ok(Chips.order(w, c.key, 5) != "" and Chips.order(w, c.key, 200) == "", "the factory takes larger orders")
	var before: float = w.fin.cash
	t.days(w, 80)
	t.ok(int(c.stock) == 200, "they arrive")
	t.ok(World.validate(w) == "", "in the books they are worth what they cost: " + World.validate(w))
	w.infra.gpus = {}
	w.fin.assets = w.fin.assets.filter(func(a): return true)
	var room := mini(60, Infra.slots(w))
	Energy.fit_out(w, {c.key: room})
	before = w.fin.cash
	var kit: float = Infra.kit(w, c.key, room).cost
	t.ok(Infra.buy_gpus(w, c.key, room) == "" and int(c.stock) == 200 - room and absf(before - w.fin.cash - kit) < 1.0, "own chips go into the racks for the price of their servers")
	t.ok(Infra.capacity(w) > room * c.cu * 0.5 and World.validate(w) == "", "and compute: " + World.validate(w))
	t.ok(Infra.sell_gpus(w, c.key, 5) == "" and World.validate(w) == "", "used ones can be sold: " + World.validate(w))
	# to others
	Chips.set_sale(w, c.key, true)
	var many := Chips.demand(w, c)
	Chips.set_ask(w, c.key, 2.0)
	t.ok(Chips.demand(w, c) < many * 0.4 and Chips.set_ask(w, c.key, 9.0) != "", "nobody pays twice what it is worth")
	Chips.set_ask(w, c.key, 0.8)
	var stock := int(c.stock)
	t.days(w, 95)
	t.ok(w.fin.total.get("chip_sales", 0.0) > 0.0 and int(c.stock) < stock, "%d were sold for %s" % [stock - int(c.stock), T.money(w.fin.total.get("chip_sales", 0.0))])
	t.ok(World.validate(w) == "", "the books are right: " + World.validate(w))
	t.ok(Saves.write("chips", w) == "" and t.diff(w, Saves.read("chips").w) == "", "it is saved: " + t.diff(w, Saves.read("chips").w))
	# another company doesn't know it
	World.tick(small)
	t.ok(not C.GPUS.has(c.key), "another company has other chips")
	World.tick(w)
	t.ok(C.GPUS.has(c.key), "and ours are back with our company")
	Chips.use(small)
	# in an old year everything has the measure of its time
	var old := AiTests.rich(t, 4)
	old.cfg.start = 2012
	Era.use(old)
	var e := Chips.evaluate(old, d)
	t.ok(e.mask < plain.mask * 0.5 and e.cu < plain.cu * 0.1, "in 2012 masks cost %s, and a chip is small" % T.money(e.mask))
	Era.turn(2027, 0)

static func people_tasks(t: Node) -> void:
	var w := AiTests.rich(t, 3)
	for role in ["scientist", "scientist", "ml_engineer", "ml_engineer", "ml_engineer", "developer", "developer", "developer"]:
		w.staff.append(Staff.make_person(w, role, 2))
	Staff.recount(w)
	for e in w.staff:
		e.hired = -400
		e.mood = "steady"
	t.days(w, 2)
	var who: Array = Staff.members(w, "research")
	w.rnd.active = ""
	w.rnd.queue = []
	t.ok(Tasks.assign(w, int(who[0].id), "research") != "", "there is no topic to work on")
	var topic: String = C.TOPICS.keys().filter(func(k): return Rnd.available(w, k))[0]
	w.rnd.active = topic
	t.ok(Tasks.jobs(w).any(func(j): return j.kind == "research"), "research stands on the board")
	t.ok(Tasks.assign(w, int(w.staff[0].id), "research") != "", "the founder leads")
	var alone := Rnd.points_per_day(w)
	for e in who:
		t.ok(Tasks.assign(w, int(e.id), "research") == "", "%s takes it" % e.name)
	t.ok(Tasks.assign(w, int(who[0].id), "research") != "", "but not twice")
	w.rnd.progress[topic] = -9e5 # a long one
	t.days(w, 1)
	var first := Rnd.points_per_day(w)
	t.ok(first > alone * 1.04 and first < alone * 1.25, "in peace they do more: %.2f instead of %.2f" % [first, alone])
	t.ok(Staff.out(w, "research") < 0.01 and Staff.eff(w, "research") > 0.1, "the department still counts as strong")
	t.days(w, 40)
	t.ok(Rnd.points_per_day(w) > first * 1.1, "after a month they know the matter: %.2f" % Rnd.points_per_day(w))
	# other trades help too, and learn
	var dev: Dictionary = Staff.members(w, "software")[0]
	dev.skills["research"] = 20.0
	var little := Tasks.worth(w, dev, "research")
	t.ok(Tasks.assign(w, int(dev.id), "research") == "" and little < Tasks.worth(w, who[0], "research") * 0.6, "a developer helps a little")
	t.days(w, 60)
	t.ok(dev.skills.research > 20.4, "and learns: %.1f" % dev.skills.research)
	# friends
	for i in 60:
		Tasks.weekly(w)
	var pair: Array = who.filter(func(e): return e.get("friends", []).size() > 0)
	t.ok(pair.size() >= 1, "people who work together become friends")
	t.ok(Tasks.suits(w, pair[0], "research").why.any(func(x): return x[0] == "Friends work on it too"), "which helps")
	var friend := Staff.find(w, int(pair[0].friends[0]))
	friend.morale = 80.0
	Staff.fire(w, int(pair[0].id))
	t.ok(friend.morale < 78.0 and not int(pair[0].id) in friend.friends, "and hurts when one goes")
	# a finished task sends them home
	w.rnd.progress[topic] = 9e9
	t.days(w, 3)
	t.ok(not w.staff.any(func(e): return e.has("task")), "when the topic is done they are back in their departments")
	t.ok(who[1].log.any(func(l): return l.text == "Finished a task: {what}"), "and it stands in their career")
	# moods
	var e: Dictionary = who[1]
	w.rnd.active = C.TOPICS.keys().filter(func(k): return Rnd.available(w, k))[0]
	var plain: float = Tasks.suits(w, e, "research").sum
	e.mood = "curious"
	t.ok(Tasks.suits(w, e, "research").sum > plain, "the curious like research")
	# a crowd
	var many := AiTests.rich(t, 3)
	for i in 12:
		many.staff.append(Staff.make_person(many, "developer", 1))
	Staff.recount(many)
	for x in many.staff:
		x.hired = -400
	many.contracts.append({"id": 77, "client": "Aster", "stage": "active", "due": int(many.day) + 90, "days": 90, "work": 9e4, "work_done": 0.0, "value": 1e5, "tries": 0, "late": false})
	Tasks.send_best(many, "contract", 77, 3)
	t.days(many, 1)
	var three: float = Tasks.extra(many, "contract", 77)
	Tasks.send_best(many, "contract", 77, 9)
	t.days(many, 1)
	t.ok(Tasks.team(many, "contract", 77).size() == 12 and Tasks.extra(many, "contract", 77) < three * 4.0 and Tasks.extra(many, "contract", 77) > three * 2.0, "twelve people are worth less than four times three")
	var c: Dictionary = many.contracts[-1]
	t.ok(c.work_done > three, "the contract moves on: %.1f" % c.work_done)
	Tasks.call_back(many, "contract", 77)
	t.days(many, 1)
	t.ok(Tasks.extra(many, "contract", 77) == 0.0 and Staff.out(many, "software") > 1.0, "back to the department")
	t.ok(Saves.write("tasks", w) == "" and t.diff(w, Saves.read("tasks").w) == "", "it is saved: " + t.diff(w, Saves.read("tasks").w))

static func exchange(t: Node) -> void:
	var small: Dictionary = t.fresh()
	t.ok(Stock.prepare(small) != "" and not Stock.listed(small), "a garage isn't listed")
	var w := AiTests.rich(t, 4)
	for role in ["accountant", "accountant", "accountant", "lawyer", "lawyer", "lawyer", "lawyer"]:
		w.staff.append(Staff.make_person(w, role, 3))
	for i in 14:
		w.fin.history.append({"day": int(w.day) - (14 - i) * 30, "income": 9e6 * pow(1.04, i), "profit": 2.4e6 * pow(1.04, i), "costs": 6e6, "mrr": 8e6 * pow(1.04, i), "cash": 1e8, "lines": {}, "valuation": 5e8})
	w.fin.cash += 9e8
	w.fin.paid_in += 9e8
	Staff.recount(w)
	t.days(w, 3)
	for n in Stock.needs(w):
		t.ok(n[3], "%s: %s of %s" % [n[0], n[1], n[2]])
	t.ok(Stock.list(w, 0.15, "fair") != "", "first come the banks")
	t.ok(Stock.prepare(w) == "" and Stock.prepare(w) != "" and Invest.open_round(w) != "", "they read the books, and there are no more funding rounds")
	for i in 100:
		World.tick(w)
		if Stock.of(w).state == "open": break
	t.ok(Stock.of(w).state == "open", "after three months they are ready")
	t.ok(Stock.interest(w, 0.15, "low") > Stock.interest(w, 0.15, "fair") and Stock.interest(w, 0.15, "fair") > Stock.interest(w, 0.15, "high"), "cheap shares find more buyers: %.2f, %.2f, %.2f" % [Stock.interest(w, 0.15, "low"), Stock.interest(w, 0.15, "fair"), Stock.interest(w, 0.15, "high")])
	w.co.reputation = 70.0
	var cash: float = w.fin.cash
	var mine := Invest.founder(w)
	t.ok(Stock.list(w, 0.5, "low") != "" and Stock.list(w, 0.15, "low") == "", "the bell rings")
	var s := Stock.of(w)
	t.ok(Stock.listed(w) and w.fin.cash > cash * 1.01 and absf(Invest.founder(w) - mine * 0.85) < 1e-6, "%s came in" % T.money(w.fin.cash - cash))
	t.ok(World.validate(w) == "" and absf(sum(w.invest.owners) - 1.0) < 1e-6, "books and owners are right: " + World.validate(w))
	t.ok(absf(w.co.valuation - s.price * s.shares) < 1.0 and s.price > 10.0 and s.price < 40.0, "a share costs %s" % T.price(s.price))
	var low := 9e9
	var high := 0.0
	for i in 80:
		World.tick(w)
		low = minf(low, s.price)
		high = maxf(high, s.price)
	t.ok(high / low > 1.02 and high / low < 3.0, "the price moves between %s and %s" % [T.price(low), T.price(high)])
	for i in 30:
		World.tick(w)
		if s.reports: break
	t.ok(s.reports.size() == 1, "after three months there is a report: %s" % [s.reports])
	# what the results do
	for k in [1, 2, 3, 4, 5, 6]:
		w.fin.history[-k].merge({"income": 9e6, "profit": 2e6}, true)
	s.target = {"income": 2e7, "profit": 4e6}
	s.quarter = 2
	Stock.monthly(w)
	t.ok(s.reports[-1].move > 0.1, "a good report lifts the shares")
	s.target = {"income": 1e12, "profit": 1e11}
	s.quarter = 2
	var trust: float = w.invest.confidence
	Stock.monthly(w)
	t.ok(s.reports[-1].move < -0.1 and w.invest.confidence < trust, "a bad one sinks them")
	# outlook
	var mood: float = s.mood
	var target: float = s.target.income
	t.ok(Stock.say(w, "high") == "" and s.mood > mood and s.target.income > target and Stock.say(w, "low") != "", "big words lift the price once, and the target")
	# dividends
	Stock.set_pay(w, 0.4)
	w.fin.history[-1].profit = 3e7
	s.quarter = 2
	cash = w.fin.cash
	Stock.monthly(w)
	t.ok(w.fin.cash < cash and s.paid > 0.0 and World.validate(w) == "", "dividends: %s" % T.money(s.paid) + World.validate(w))
	# buying back and selling anew
	mine = Invest.founder(w)
	cash = w.fin.cash
	t.ok(Stock.buy_back(w, w.co.valuation * 0.5) != "", "not half of it at once")
	t.ok(Stock.buy_back(w, w.co.valuation * 0.03) == "" and Invest.founder(w) > mine and w.fin.cash < cash and World.validate(w) == "", "bought back: " + World.validate(w))
	t.ok(absf(sum(w.invest.owners) - 1.0) < 1e-6, "everything still has an owner")
	t.ok(Stock.issue(w, 0.05) == "" and Stock.issue(w, 0.05) != "" and Invest.founder(w) < mine and World.validate(w) == "", "new shares once a year")
	# a rival collects them
	var r: Dictionary = w.rivals.filter(func(x): return x.alive)[0]
	s.raider = r.id
	w.invest.owners[r.name] = 0.0
	s.mood = 0.5
	Stock._raid(w)
	t.ok(Stock.raider_part(w) > 0.0 and absf(sum(w.invest.owners) - 1.0) < 1e-6, "%s buys %.1f%%" % [r.name, Stock.raider_part(w) * 100.0])
	t.ok(Stock.end_raid(w) == "" and Stock.raider_part(w) == 0.0 and absf(sum(w.invest.owners) - 1.0) < 1e-6 and World.validate(w) == "", "bought out")
	s.raider = r.id
	w.invest.owners[r.name] = 0.34
	w.invest.owners[Stock.CROWD] = 0.4
	w.invest.owners["Founder"] = 0.2
	s.mood = 0.5
	Stock._raid(w)
	t.ok(w.co.over != "", "with a third of the shares it takes over: " + w.co.over)
	w.co.over = ""
	t.ok(Saves.write("stock", w) == "" and t.diff(w, Saves.read("stock").w) == "", "it is saved: " + t.diff(w, Saves.read("stock").w))
	# a listing nobody wants
	var bad := AiTests.rich(t, 4)
	Stock.of(bad).state = "open"
	Stock.of(bad).until = 9999
	bad.co.reputation = 0.0
	t.ok(Stock.list(bad, 0.35, "high") == "" and not Stock.listed(bad) and int(Stock.of(bad).wait) > int(bad.day), "nobody buys, and it takes half a year to try again")

static func sum(d: Dictionary) -> float:
	var out := 0.0
	for k in d:
		out += d[k]
	return out

static func startups(t: Node) -> void:
	var small: Dictionary = t.fresh()
	t.days(small, 60)
	t.ok(Startups.of(small).list.is_empty(), "a new company hears of none")
	var w := AiTests.rich(t, 3)
	for i in 40:
		var s := Startups.appear(w)
		t.ok(s.ask >= 20000.0 and s.has.size() > 0 and s.least <= s.ask, "%s asks for %s: %s" % [s.name, T.money(s.ask), s.has.keys()])
	Startups.of(w).list.clear()
	# one with everything
	var s := Startups.appear(w, ["team", "topic", "customers", "data"])
	s.wants = []
	t.ok(s.has.size() == 4, "it has people, research, customers and data")
	t.ok(Startups.bid(w, int(s.id), s.ask * 0.1) != "" and Startups.bid(w, 999, 1e6) != "", "a joke is no offer")
	w.fin.cash += 1e9
	w.fin.paid_in += 1e9
	t.ok(Startups.bid(w, int(s.id), s.ask) == "" and Startups.bid(w, int(s.id), s.ask * 2.0) != "", "nobody bids against themselves")
	var people: int = w.staff.size()
	var sets: int = w.datasets.size()
	var room: int = Campus.desk_room(w) - Centre.in_office(w)
	t.days(w, Startups.DAYS + 1)
	t.ok(Startups.of(w).bought.size() == 1 and Startups.of(w).list.filter(func(x): return x.id == s.id).is_empty(), "it is ours")
	t.ok(w.staff.size() == people + mini(room, int(s.has.team.n)), "%d people came along, %d desks were free" % [w.staff.size() - people, room])
	t.ok(w.datasets.size() == sets + 1 and w.rnd.progress[s.has.topic.id] > 0.0, "with data and research")
	t.ok(World.validate(w) == "", "the books are right: " + World.validate(w))
	# too little, and too late
	s = Startups.appear(w, ["team"])
	s.wants = []
	s.least = s.ask
	Startups.bid(w, int(s.id), s.ask * 0.6)
	t.days(w, Startups.DAYS + 1)
	t.ok(s.bid.is_empty() and Startups.of(w).bought.size() == 1, "too little is refused")
	var r: Dictionary = w.rivals.filter(func(x): return x.alive)[0]
	r.cash = 1e10
	s.wants = [{"rival": r.id, "most": s.ask * 3.0}]
	Startups.bid(w, int(s.id), s.ask)
	for i in 30:
		World.tick(w)
		if s.bid.is_empty() or s.bid.who != "you": break
	t.ok(not s.bid.is_empty() and s.bid.who == r.id and s.bid.price >= s.ask * 1.05, "%s bids more: %s" % [r.name, s.bid])
	t.ok(Startups.bid(w, int(s.id), s.bid.price * 1.01) != "" and Startups.bid(w, int(s.id), s.bid.price * 1.1) == "", "we answer")
	s.wants = []
	t.days(w, 14)
	t.ok(Startups.of(w).bought.size() == 2, "and win")
	var n := 0
	for i in 60:
		Startups.weekly(w)
		n = maxi(n, Startups.of(w).list.size())
		w.day += 7
	t.ok(n >= 2 and n <= 5, "up to %d are for sale at a time" % n)

## A company with a product that customers use.
static func shop(t: Node) -> Dictionary:
	var w := AiTests.rich(t, 2)
	w.cfg.events = 0.0
	AiTests._product(t, w)
	for i in 3:
		w.staff.append(Staff.make_person(w, "marketer", 1))
	Staff.recount(w)
	t.days(w, 3)
	return w

static func evenings(t: Node) -> void:
	var w: Dictionary = shop(t)
	var p: Dictionary = Products.live(w)[0]
	w.fin.cash += 1e7
	w.fin.paid_in += 1e7
	# campaigns
	w.co.stage = 0
	t.ok(Promo.start_ad(w, "sport", p.segment, 1e5, 3) != "", "a garage has no football team")
	w.co.stage = 2
	t.ok(Promo.start_ad(w, "search", "robotics", 1e5, 3) != "", "nothing to sell there")
	var plain := Market.player_weight(w, p)
	var noise := Promo.noise(w, p.segment)
	t.ok(Promo.start_ad(w, "search", p.segment, noise, 2) == "", "a campaign for %s a month" % T.money(noise))
	var with := Market.player_weight(w, p)
	t.ok(with > plain * 1.1 and with < plain * 1.6, "more people choose us: ×%.2f" % (with / plain))
	Promo.start_ad(w, "search", p.segment, noise * 20.0, 2)
	t.ok(Market.player_weight(w, p) < plain * 1.72, "but money alone has its limits: ×%.2f" % (Market.player_weight(w, p) / plain))
	Promo.stop_ad(w, int(Promo.of(w).ads[-1].id))
	var a: Dictionary = Promo.of(w).ads[0]
	var first := Promo.strength(w, a)
	var spent: float = w.fin.total.get("marketing", 0.0)
	t.days(w, 55)
	t.ok(w.fin.total.marketing < spent - noise * 1.5 and Promo.brand(w) > 0.1, "it costs money and leaves something behind: %.1f" % Promo.brand(w))
	t.ok(Promo.strength(w, a) < first, "people have seen it by now")
	t.days(w, 8)
	t.ok(Promo.of(w).ads.is_empty() and World.validate(w) == "", "it ends by itself: " + World.validate(w))
	# an evening
	var boss: Dictionary = w.staff[0]
	t.ok(Promo.plan(w, int(p.id), "arena", "honest", int(boss.id), 30) != "" and Promo.plan(w, 999, "office", "honest", int(boss.id), 30) != "", "no arena, and no unknown product")
	t.ok(Promo.plan(w, int(p.id), "office", "honest", int(boss.id), 30) == "" and Promo.plan(w, int(p.id), "office", "honest", int(boss.id), 30) != "", "one evening is planned")
	t.ok(Tasks.jobs(w).any(func(j): return j.kind == "show"), "it stands on the task board")
	var before: float = Promo.outlook(w, Promo.of(w).show)[0][1]
	Tasks.send_best(w, "show", 0, 2)
	t.days(w, 29)
	t.ok(Promo.outlook(w, Promo.of(w).show)[0][1] > before, "it is prepared: %.0f of 32" % Promo.outlook(w, Promo.of(w).show)[0][1])
	t.days(w, 2)
	var o := Promo.of(w)
	t.ok(o.show.is_empty() and o.shows.size() == 1 and o.told == 1, "it took place: %.0f points" % o.shows[0].points)
	t.ok(Promo.hype(w, p) > 0.05 and Promo.plan(w, int(p.id), "office", "honest", int(boss.id), 30) != "", "people talk about it (+%.0f%%), and not again so soon" % (Promo.hype(w, p) * 100.0))
	var h := Promo.hype(w, p)
	t.days(w, 20)
	t.ok(Promo.hype(w, p) < h * 0.6, "for a while")
	t.days(w, 20)
	t.ok(o.later.is_empty(), "then they compare")
	# promises
	for c in [["modest", true], ["wild", false]]:
		var sat: float = p.satisfaction
		var fame: float = w.co.reputation
		Promo._truth(w, {"product": p.id, "claim": c[0], "power": 1.0})
		var gap: float = Products.quality(w, p) - Promo.usual(w, p.segment) - Promo.CLAIMS[c[0]].above
		t.ok((p.satisfaction >= sat) == (gap >= 0.0) and (w.co.reputation >= fame) == (gap >= 0.0), "%s: the product is %.1f points %s" % [c[0], absf(gap), "better" if gap >= 0.0 else "worse"])
	var show := {"product": p.id, "venue": "hall", "claim": "wild", "speaker": boss.id, "work": 10.0, "work_done": 10.0}
	var good: float = Promo.outlook(w, show)[0][1]
	show.work_done = 0.0
	t.ok(good == 32.0 and Promo.outlook(w, show)[0][1] == 0.0, "without preparation there are no points for it")
	t.ok(Saves.write("stage", w) == "" and t.diff(w, Saves.read("stage").w) == "", "it is saved: " + t.diff(w, Saves.read("stage").w))

static func decisions(t: Node) -> void:
	var w: Dictionary = shop(t)
	w.fin.cash += 5e7
	w.fin.paid_in += 5e7
	for i in 8:
		w.staff.append(Staff.make_person(w, "developer", 1))
	Staff.recount(w)
	# every one of them, with every answer
	for id in Crisis.LIST:
		var d: Dictionary = Crisis.LIST[id]
		t.ok(d.options.size() == 3, "%s has three answers" % id)
		for k in d.options.size():
			Crisis.start(w, id)
			var o: Dictionary = Crisis.of(w).open
			var text := T.t(d.text, o.vars)
			t.ok(not "{" in text, "%s: no gaps in the text" % id)
			t.ok(Crisis.decide(w, k) == "" and Crisis.of(w).open.is_empty(), "%s, answer %d" % [id, k + 1])
			if d.options[k].has("later"):
				var l: Array = d.options[k].later
				t.ok(l.size() == 6 and l[0] > 0.0 and l[0] < 1.0 and l[1][0] < l[1][1], "%s, answer %d comes back" % [id, k + 1])
				for good in [true, false]: # both ends
					Crisis.of(w).later = [{"day": 0, "id": id, "choice": k, "good": good, "vars": o.vars, "unit": 1000.0}]
					Crisis.daily(w)
					t.ok(not "{" in T.t(w.news[0].text, w.news[0].vars), "%s: %s" % [id, w.news[0].text])
	t.ok(World.validate(w) == "", "the books survive all of it: " + World.validate(w))
	t.ok(w.staff.size() > 2, "and so does the company")
	t.ok(Crisis.decide(w, 0) != "", "nothing is open")
	# nobody answers
	Crisis.start(w, "flu")
	t.days(w, Crisis.DAYS + 1)
	t.ok(Crisis.of(w).open.is_empty() and int(Crisis.of(w).log[0].choice) == 2, "the last answer is taken after %d days" % Crisis.DAYS)
	# how often
	w.cfg.events = 1.0
	Crisis.of(w).seen = {}
	var n := 0
	for i in 100:
		Crisis.weekly(w)
		if Crisis.of(w).open:
			n += 1
			Crisis.of(w).open = {}
		w.day += 7
	t.ok(n >= 3 and n <= 9, "%d in two years" % n)
	var small: Dictionary = t.fresh()
	for i in 17:
		Crisis.weekly(small)
		small.day += 7
	t.ok(Crisis.of(small).open.is_empty(), "a new company is left in peace")
	t.ok(Saves.write("crisis", w) == "" and t.diff(w, Saves.read("crisis").w) == "", "it is saved: " + t.diff(w, Saves.read("crisis").w))

static func sounds(t: Node) -> void:
	# every sample can be heard, and none is too loud
	for x in [["keys", Synth.keys()], ["pad", Synth.pad()], ["bass", Synth.bass()], ["bell", Synth.bell()], ["brush", Synth.brush()], ["kick", Synth.kick()], ["hum", Synth.hum()], ["rain", Synth.rain()], ["wind", Synth.wind()], ["thunder", Synth.thunder()], ["bubble", Synth.bubble()], ["bird", Synth.bird(1)], ["click", Synth.click(1)]]:
		var top := 0.0
		var sum := 0.0
		for v in x[1]:
			top = maxf(top, absf(v))
			sum += v * v
		var loud: float = sqrt(sum / x[1].size())
		t.ok(top > 0.05 and top <= 1.0 and loud > 0.004, "%s: peak %.2f, loudness %.3f" % [x[0], top, loud])
		if x[0] in ["hum", "rain", "wind"]: # no crack where a loop begins again
			var step := 0.0
			for i in range(1, x[1].size()):
				step = maxf(step, absf(x[1][i] - x[1][i - 1]))
			t.ok(absf(x[1][0] - x[1][x[1].size() - 1]) <= step, "%s has no seam" % x[0])
		else:
			t.ok(absf(x[1][x[1].size() - 1]) < 0.02, "%s ends quietly" % x[0])
	var r := RandomNumberGenerator.new()
	r.seed = 4
	for mood in Music.MOODS:
		for piece in 6:
			var p := Music.begin(mood, r)
			var notes := 0
			for n in Music.bar(p, 0, r).size():
				notes += 1
			for k in range(1, int(p.bars)):
				for n in Music.bar(p, k, r):
					notes += 1
					if not (n[0] >= 0.0 and n[0] < p.beat * 4.5 and n[2] >= -36 and n[2] <= 30 and n[3] > 0.0 and n[3] < 0.5):
						t.ok(false, "%s: a note out of range: %s" % [mood, n])
			t.ok(notes > 200 and notes < 2400, "%s: %d notes in %d bars" % [mood, notes, int(p.bars)])
	# a quarter of a minute of each mood, mixed: loud enough, and never too loud
	var raw := {"keys": Synth.keys(), "pad": Synth.pad(), "bass": Synth.bass(), "bell": Synth.bell(), "brush": Synth.brush(), "kick": Synth.kick()}
	for mood in Music.MOODS:
		var p := Music.begin(mood, r)
		var out := PackedFloat32Array()
		out.resize(Synth.RATE * 13)
		var at := 0.0
		var bar := 14
		while at < 11.0:
			for n in Music.bar(p, bar, r):
				var x: PackedFloat32Array = raw[n[1]]
				var step: float = pow(2.0, n[2] / 12.0)
				var i := int((at + n[0]) * Synth.RATE)
				var pos := 0.0
				while pos < x.size() - 1 and i < out.size():
					out[i] += x[int(pos)] * n[3]
					pos += step
					i += 1
			at += p.beat * 4.0
			bar += 1
		var top := 0.0
		var sum := 0.0
		for v in out:
			top = maxf(top, absf(v))
			sum += v * v
		t.ok(top < 0.95 and sqrt(sum / out.size()) > 0.02, "%s: peak %.2f, loudness %.3f" % [mood, top, sqrt(sum / out.size())])
		print("        %s: peak %.2f, loudness %.3f" % [mood, top, sqrt(sum / out.size())])
	# what is heard where
	var calm := Ambience.levels("clear", 0, 0, 0.5, false, "")
	t.ok(calm.hum == 0.0 and calm.rain == 0.0 and calm.wind == 0.0 and calm.air > 0.0, "a clear day in the office is quiet")
	t.ok(Ambience.levels("storm", 0, 0, 0.5, false, "").rain > 0.4 and Ambience.levels("storm", 1, 10, 0.5, false, "sea").rain == 0.0, "a storm is loud, but not under the sea")
	t.ok(Ambience.levels("clear", 1, 40, 1.0, false, "").hum > Ambience.levels("clear", 0, 3, 1.0, false, "").hum * 3.0, "a data centre hums louder than a cupboard")
	t.ok(Ambience.levels("rain", 0, 9, 0.5, true, "").rain < Ambience.levels("rain", 0, 9, 0.5, false, "").rain * 0.5, "on other pages the building is far away")
