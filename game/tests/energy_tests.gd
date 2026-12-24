class_name EnergyTests
extends RefCounted
## Tests of heat, electricity, contracts about it, and of what is new in training.

const PARTS := ["heat", "cooling", "electricity", "sunlight", "agreements", "plants", "ways", "academy", "handover"]

## A company with money, and these cards in its rooms.
static func rich(t: Node, stage := 2, cards := {}) -> Dictionary:
	var w := AiTests.rich(t, stage)
	w.infra.gpus = cards
	w.energy.util = 1.0
	return w

## fx of a building with one machine room of so many square metres.
static func hall(m2: float, load: float, more := {}) -> Dictionary:
	var h := {"id": 1, "m2": m2, "load": load, "racks": int(load), "bath": 0.0, "air": 0.0, "cover": 0.0, "cop": 3.0, "row": 0.0, "contain": 0.0, "liquid": 0.0, "suppress": 0}
	h.merge(more, true)
	return {"m2": m2, "halls": [h], "chilled": 0.0, "tower": 0, "kw": 1e6}

static func heat(t: Node) -> void:
	var w := rich(t)
	var one := func(fx: Dictionary, it: float) -> Dictionary: return Energy.building(w, fx, "atlantic", it).halls[0]
	# by hand: 40 square metres, 10 kW of machines, no cooling. Heat = 10 + 40 x 0.012; the walls lose 40 x 0.045 for each degree
	var bare: Dictionary = one.call(hall(40.0, 4.0), 3.0)
	var calm := 20.0 + (12.0 - 20.0) * 0.3
	calm = maxf(calm, 18.0)
	t.near(bare.heat, 3.0 + 40.0 * 0.012, "heat is what the machines draw, and the lights")
	t.near(bare.temp, calm + 2.0 + bare.heat / (40.0 * 0.045), "without cooling the walls have to lose all of it")
	t.ok(bare.temp > 21.0 and bare.temp < 24.0, "three kilowatts are no problem: %.1f degrees" % bare.temp)
	var much: Dictionary = one.call(hall(40.0, 4.0), 60.0)
	t.ok(much.temp >= 41.9 and much.run < 0.8 and much.work < much.run, "sixty are too much: %.0f degrees, %.0f%% of the machines run" % [much.temp, much.run * 100.0])
	t.ok(one.call(hall(160.0, 4.0), 60.0).temp < much.temp or one.call(hall(160.0, 4.0), 60.0).run > much.run, "a larger room loses more heat")
	var unit := {"air": 70.0, "cover": 48.0, "cop": 3.1}
	var cool: Dictionary = one.call(hall(40.0, 4.0, unit), 60.0)
	t.ok(cool.temp < 23.0 and cool.work == 1.0, "one cooling unit is enough for them: %.1f degrees" % cool.temp)
	var wide: Dictionary = one.call(hall(400.0, 4.0, unit), 60.0)
	t.ok(wide.can < cool.can * 0.7, "in a hall ten times as large it reaches less: %.0f kW instead of %.0f" % [wide.can, cool.can])
	var last := 0.0
	var rises := true
	for kw in [5.0, 20.0, 40.0, 80.0, 90.0, 100.0]:
		var h: Dictionary = one.call(hall(40.0, 4.0, unit), kw)
		rises = rises and h.temp >= last
		last = h.temp
	t.ok(rises, "more power is never cooler")
	# very dense racks: air can't carry it any more, liquid can
	var dense: Dictionary = one.call(hall(60.0, 4.0, {"air": 600.0, "cover": 400.0}), 300.0)
	t.ok(dense.work < 0.8, "air takes no more than 30 kW from a rack: %.0f%% speed" % (dense.work * 100.0))
	var row: Dictionary = one.call(hall(60.0, 4.0, {"air": 600.0, "cover": 400.0, "row": 1.0, "contain": 1.0}), 200.0)
	t.ok(row.temp < 24.0, "coolers in the row and a closed aisle carry twice as much: %.1f degrees" % row.temp)
	var wet: Dictionary = one.call(hall(60.0, 4.0, {"air": 70.0, "cover": 60.0, "liquid": 700.0}), 300.0)
	t.ok(wet.work == 1.0 and wet.liquid > 200.0, "water on the chips takes nearly all of it: %.0f kW" % wet.liquid)
	# weather
	var summer: Dictionary = Energy.building(w, hall(40.0, 4.0, {"air": 40.0, "cover": 60.0}), "southern", 40.0, 0.0, 10)
	var winter: Dictionary = Energy.building(w, hall(40.0, 4.0, {"air": 40.0, "cover": 60.0}), "southern", 40.0, 0.0, 190)
	t.ok(summer.temp > winter.temp, "summer days are warmer: %.1f and %.1f degrees" % [summer.temp, winter.temp])
	var before: float = Energy.building(w, hall(40.0, 4.0, unit), "continental", 60.0, 0.0).cooling
	AiTests.learn(w, ["outside_air"])
	t.ok(Energy.building(w, hall(40.0, 4.0, unit), "continental", 60.0, 0.0).cooling < before * 0.75, "outside air cools for nothing where it is cold")
	AiTests.learn(w, ["airflow"])
	t.ok(Energy.building(w, hall(40.0, 4.0, unit), "southern", 60.0, 0.0).cooling < before, "and better air ways help everywhere")

## Nobody gets machines without cooling, and the player is helped to build it.
static func cooling(t: Node) -> void:
	var w := rich(t)
	Campus.add_racks(w, 6)
	Campus.settle(w)
	var room: Dictionary = w.campus.rooms.filter(func(r): return w.campus.fx.halls.any(func(h): return int(h.id) == int(r.id)))[0]
	t.ok(w.campus.fx.halls.all(func(h): return h.air > 0.0), "new racks come with a cooling unit")
	var c: Dictionary = w.campus.duplicate(true)
	for i in c.items.duplicate():
		if Build.ITEMS[i.kind].group == "cool":
			Campus.remove(c, int(i.id))
	t.ok(str(Campus.trouble(w, c)).contains("no cooling"), "and nobody may take it out: %s" % [Campus.trouble(w, c)])
	t.ok(Campus.build(w, c) != "" and w.campus.fx.halls[0].air > 0.0, "the work isn't done")
	t.ok(room.kind in ["server", "store"], "racks stand in a machine room")
	# strong cards don't go into a weak room
	var many := Infra.slots(w)
	var strong := {"condor_xl": many}
	var why := Energy.trouble_with(w, strong)
	t.ok(not why.is_empty() and why[2] == 0, "%d of the strongest cards would be too much: %s" % [many, T.t(why[0], why[1]) if why else "no"])
	t.ok(Infra.buy_gpus(w, "condor_xl", many) != "" and Infra.cards(w) == 0, "so nobody sells them to us")
	w.infra.gpus = strong
	var o := Energy.place(w, 0)
	t.ok(o.work < 0.6, "if they stood there they would hardly work: %.0f%%, %.0f degrees" % [o.work * 100.0, o.temp])
	w.infra.gpus = {}
	AiTests.learn(w, ["liquid"])
	var middle := {"k4": many}
	var cost := Energy.fit_price(w, middle)
	var cash: float = w.fin.cash
	t.ok(Energy.fit_out(w, middle) == "" and Energy.trouble_with(w, middle).is_empty(), "one press builds what is missing for ordinary cards")
	t.near(cash - w.fin.cash, cost, "at the price that was shown", 0.02)
	w.infra.gpus = {"k1": many}
	t.ok(Infra.upgrade_gpus(w, "k1", "condor_xl", many) != "" and int(w.infra.gpus.k1) == many, "a trade that would be too hot doesn't take the old cards away")
	w.infra.servers = {}
	w.infra.gpus = middle
	t.ok(Energy.place(w, 0).work == 1.0 and Energy.place(w, 0).temp < 28.0, "and then they run at full speed: %.0f degrees" % Energy.place(w, 0).temp)
	t.ok(World.validate(w) == "", "the books are right: " + World.validate(w))
	# how hard they work
	var normal: float = Energy.place(w, 0).it
	var fast := Infra.capacity(w)
	t.ok(Energy.set_mode(w, "eco") == "" and Energy.place(w, 0).it < normal * 0.75 and Infra.capacity(w) > fast * 0.85, "economy mode: a third less electricity, a tenth less speed")
	Energy.set_mode(w, "boost")
	t.ok(Energy.place(w, 0).it > normal * 1.25 and Energy.set_mode(w, "turbo") != "", "overclocked: a third more")
	# a move takes the cooling along
	Energy.set_mode(w, "normal")
	w.co.stage = 4
	t.ok(Infra.move_office(w, 4) == "", "the company moves")
	t.ok(Energy.trouble_with(w, w.infra.gpus).is_empty(), "and its cards are cool in the new home: %s" % [Energy.trouble_with(w, w.infra.gpus)])
	t.ok(World.validate(w) == "", "still right: " + World.validate(w))
	# heat burns, gas puts fires out
	var burnt := {}
	for gas in [0, 1]:
		var v := rich(t, 2, {"condor": 600})
		for h in v.campus.fx.halls:
			h.air = 1.0
			h.suppress = gas
		v.campus.fx.sig = 77 + gas
		v.cfg.events = 6.0
		var hurt := 0
		for i in 60:
			v.infra.broken = {}
			Energy.weekly(v)
			hurt += Infra.broken(v, "condor")
		burnt[gas] = hurt
	t.ok(burnt[0] > 0 and burnt[1] < burnt[0], "hot rooms burn, with gas much less: %d and %d cards" % [burnt[0], burnt[1]])

static func electricity(t: Node) -> void:
	var w := rich(t, 2, {"k4": 24})
	w.infra.servers = {}
	var o := Energy.place(w, 0)
	t.near(o.it, 24 * C.GPUS.k4.watts / 1000.0 * 0.9, "24 cards of %d watts, nine tenths of it: %.2f kW" % [C.GPUS.k4.watts, o.it])
	t.near(o.draw, o.it + o.cooling + o.loss + o.house, "a building draws machines, cooling, losses and lights")
	t.near(o.pue, (o.it + o.cooling + o.loss) / o.it, "PUE is all of it divided by the machines")
	var b := Energy.bill(w)
	t.near(b.load, o.draw * 24.0, "a day has 24 hours")
	t.near(b.cost, b.load * 0.2 * C.REGIONS[w.co.region].energy, "and costs what the kilowatt hours cost")
	# one day, on the books
	var paid: float = w.fin.total.get("power", 0.0)
	Energy.daily(w)
	t.ok(w.fin.total.get("power", 0.0) < paid - 1.0, "the bill is paid every day")
	# too weak a line
	w.infra.gpus = {"condor": 48}
	w.energy.extra = 60.0 - Energy.LINES[3]
	var lit: float = Energy.place(w, 0).lit
	t.ok(lit < 1.0 and Energy.place(w, 0).draw <= Energy.line(w) + 0.01, "a weak power line leaves cards dark: %.0f%% run" % (lit * 100.0))
	t.ok(Energy.grow_line(w, 500.0) == "" and Energy.place(w, 0).lit == 1.0, "a stronger one doesn't")
	t.ok(Energy.grow_line(w, 0.0) != "" and World.validate(w) == "", "nothing is bought for nothing")
	# contracts
	var flex := Energy.price(w, 0)
	t.ok(Energy.set_tariff(w, "fixed") == "", "a fixed price is signed")
	var agreed := Energy.price(w, 0)
	w.energy.index = 1.6
	t.near(Energy.price(w, 0), agreed, "and stays when the market rises")
	t.ok(Energy.market(w, w.co.region) > agreed * 1.4, "which it did")
	Events.start(w, "energy_crisis")
	t.near(Energy.price(w, 0), agreed, "even in a crisis")
	t.ok(Energy.leave_fee(w) > 0.0, "leaving early costs something")
	var cash: float = w.fin.cash
	t.ok(Energy.set_tariff(w, "flex") == "" and w.fin.cash < cash and Energy.price(w, 0) > flex * 1.4, "whoever leaves pays, and then today's price")
	t.ok(Energy.set_tariff(w, "green") == "" and Energy.bill(w).green == 1.0, "green electricity is clean")
	t.ok(Energy.set_tariff(w, "nothing") != "", "an unknown contract isn't signed")
	var young: Dictionary = t.fresh()
	t.ok(Energy.set_tariff(young, "long") != "" and Energy.set_tariff(young, "fixed") == "", "a new company gets short contracts only")
	w = rich(t, 1, {"k4": 24})
	Energy.set_tariff(w, "night")
	var day_price := Energy.price(w, 0)
	w.programs = [{"stage": "training", "design": {"when": "night"}}]
	t.ok(Energy.price(w, 0) < day_price * 0.95, "training at night is cheaper with a night price")
	w.programs = []
	# an ending contract
	var e: Dictionary = t.fresh()
	Energy.set_tariff(e, "fixed")
	e.energy.until = int(e.day) + 3
	t.days(e, 4)
	t.ok(e.energy.tariff == "flex" and int(e.energy.until) == 0, "a contract ends by itself")

## Sun, batteries and what the grid pays.
static func sunlight(t: Node) -> void:
	var w := rich(t)
	for r in C.REGIONS:
		var sum := 0.0
		var least := 99.0
		for d in 365:
			sum += Energy.sun(r, d)
			least = minf(least, minf(Energy.sun(r, d), Energy.wind(r, d)))
		t.near(sum / 365.0, Energy.CLIMATE[r].sun, "%s has its hours of sun over the year" % r, 0.05)
		t.ok(least >= 0.0, "and never less than none")
	t.ok(Energy.sun("anatolia", 180) == Energy.sun("anatolia", 180), "the same day has the same weather")
	var before := Energy.bill(w)
	var offer := Energy.roof_offer(w, 0)
	t.ok(offer.n > 0 and offer.years > 0.5 and offer.years < 25.0, "the roof has room for %d panels, paid back in %.1f years" % [offer.n, offer.years])
	var cash: float = w.fin.cash
	t.ok(Energy.cover_roof(w, 0) == "", "they are built")
	t.near(cash - w.fin.cash, offer.cost, "at the price that was shown")
	t.ok(w.campus.items.filter(func(i): return Build.ITEMS[i.kind].has("kwp")).all(func(i): return int(i.floor) >= 1), "they lie on the roof")
	t.ok(Energy.roof_offer(w, 0).n == 0 and Energy.cover_roof(w, 0) != "", "a full roof takes no more")
	CampusTests.whole(t, w.campus, "with panels")
	var after := Energy.bill(w)
	t.near(after.by[0].panels, w.campus.fx.kwp * Energy.CLIMATE[w.co.region].sun * 0.85, "power, hours of sun and losses give the energy")
	t.ok(after.cost < before.cost and after.own > 0.0, "the bill is lower: %.1f instead of %.1f a day" % [after.cost, before.cost])
	t.near(after.own + after.grid, after.load, "what is needed comes from the roof or the grid")
	t.near(after.by[0].panels + after.by[0].turbines, after.by[0].used + after.by[0].sold + (after.by[0].stored - after.by[0].back), "and what the panels give is used, sold or lost in batteries")
	# batteries
	if after.sold > 0.0:
		t.ok(after.income > 0.0, "the rest is sold")
	var fx: Dictionary = w.campus.fx
	fx.kwh = 60.0
	fx.sig = 5
	var kept := Energy.bill(w)
	t.ok(kept.own >= after.own and kept.sold <= after.sold and (after.sold == 0.0 or kept.own > after.own), "a battery keeps it for the night: %.0f instead of %.0f kWh of our own" % [kept.own, after.own])
	# a floor can't be built through panels, and a demolished room takes its panels with it
	var c: Dictionary = w.campus.duplicate(true)
	var r: Dictionary = c.rooms[0]
	var box := Campus.box_of(r)
	t.ok(Campus.add_room(c, "office", box.position.x, box.position.y, box.size.x, box.size.y, 9, 1) != "", "no room is built through panels")
	var n: int = c.items.size()
	t.ok(Campus.demolish(c, int(c.rooms[-1].id)) == "" and c.items.size() < n, "without the room there is no roof for them")
	CampusTests.whole(t, c, "after demolition")
	t.ok(Campus.place(c, "field", box.position.x, box.position.y, 0) != "" and Campus.place(c, "desk", -3, -3, 0) != "", "a solar field doesn't stand in a room")
	# selling them again
	var v: Dictionary = w.campus.duplicate(true)
	v.items = v.items.filter(func(i): return not Build.ITEMS[i.kind].has("kwp"))
	t.ok(Campus.build(w, v) == "" and w.campus.fx.kwp == 0.0 and World.validate(w) == "", "panels can be sold: " + World.validate(w))
	# every kind belongs to its time
	for y in [2000.5, 2005.5, 2015.5, 2025.5, 2032.5]:
		Era.year = y
		t.ok(Build.ITEMS.keys().filter(func(k): return Build.ITEMS[k].has("roof") and Build.ITEMS[k].has("kwp") and Era.open(Build.ITEMS[k])).size() == 1, "one kind of panel is sold in %d" % y)
	Era.year = 2027.0

## The special agreements of data centres.
static func agreements(t: Node) -> void:
	var w := rich(t, 2)
	var home: String = w.co.region
	t.ok(str(Infra.build_site(w, "hall", home)).length() > 0 and w.infra.sites.is_empty(), "no hall without the grid operator")
	t.ok(Energy.sign_grid(w, "large", home) != "" and Energy.sign_grid(w, "small", "nowhere") != "", "not too large, not nowhere")
	for r in C.REGIONS:
		if not w.infra.regions.has(r):
			t.ok(Energy.sign_grid(w, "small", r) != "", "an office comes first in " + r)
			break
	var cash: float = w.fin.cash
	t.ok(Energy.sign_grid(w, "small", home) == "", "the first agreement")
	t.near(cash - w.fin.cash, Energy.GRID.small.setup, "costs its fee")
	t.ok(Infra.build_site(w, "centre", home) != "", "a thousand kilowatts are too few for a data centre")
	t.ok(Infra.build_site(w, "hall", home) == "", "but enough for a hall")
	t.ok(Infra.build_site(w, "plot", home) == "", "and an empty site beside it")
	t.near(Energy.promised(w, home), 1000.0, "both together use the agreement up")
	var fixed: float = Energy.bill(w).fixed
	w.day = int(w.energy.deals[0].ready)
	t.ok(fixed == 0.0 and Energy.bill(w).fixed > 100.0, "the line costs money from the day it is there")
	for s in w.infra.sites:
		s.ready = true
	var site: Dictionary = w.infra.sites[0]
	Centre.settle(site)
	w.infra.gpus = {"k4": Infra.slots(w)}
	t.ok(Energy.price(w, int(site.id)) < Energy.market(w, home), "energy is cheaper for large customers")
	var small := Energy.bill(w).cost as float
	w.energy.deals[0].kw = 30.0
	t.ok(Energy.bill(w).cost > small + 50.0, "whoever draws more than agreed pays much more: %.0f instead of %.0f a day" % [Energy.bill(w).cost, small])
	w.energy.deals[0].kw = 1000.0
	# partner parks
	var need: float = Energy.state(w).draw
	t.ok(Energy.sign_partner(w, "p5", need * 40.0 + 9000.0) != "" and Energy.sign_partner(w, "p5", 1.0) != "" and Energy.sign_partner(w, "p10", need) != "", "partners sell what is needed, to whoever is large enough")
	var plain := Energy.bill(w).cost as float
	t.ok(Energy.sign_partner(w, "p5", need * 0.5) == "" and Energy.bill(w).cost < plain, "half of it from a park is cheaper: %.0f instead of %.0f" % [Energy.bill(w).cost, plain])
	w.infra.gpus = {}
	t.ok(Energy.bill(w).partner > 0.0 and Energy.bill(w).cost > 0.0, "and is paid even when nobody needs it")
	# what ends
	w.energy.deals[-1].until = int(w.day) + 1
	w.energy.deals[0].until = int(w.day) + 1
	t.days(w, 2)
	t.ok(w.energy.deals.size() == 1 and int(w.energy.deals[0].until) > int(w.day) + 300, "partners leave, the grid operator goes on for a year")
	t.ok(World.validate(w) == "", "all of it is in the books: " + World.validate(w))

## Power stations, large batteries and everything outside.
static func plants(t: Node) -> void:
	var w := rich(t, 4)
	w.infra.sites = [Centre.found(w, "campus", w.co.region, 0, 0, true)]
	var s: Dictionary = w.infra.sites[0]
	var id := int(s.id)
	AiTests.learn(w, ["reactors", "liquid"])
	Era.year = 2032.0
	var c: Dictionary = s.plan.duplicate(true)
	var land := Campus.bounds(c)
	for k in ["field", "mill_2", "megabatt", "tower", "mill", "solar_4"]:
		var done := false
		for z in range(land.position.y + 1, land.end.y - 8):
			for x in range(land.position.x + 1, land.end.x - 8):
				if not done and Campus.place(c, k, x, z, 0, 4) == "":
					done = true
		t.ok(done, "%s stands on the land" % k)
	t.ok(Campus.build(w, c, id) == "", "all of it is built")
	t.ok(s.fx.kwp > 14.0 and s.fx.wind == 915.0 and s.fx.kwh == 2500.0 and s.fx.tower == 1, "and counts")
	var f := Energy.flows(w, id)
	t.near(f.turbines, 915.0 * 24.0 * Energy.CLIMATE[w.co.region].wind, "turbines give what the wind allows")
	t.ok(f.used > 0.0 and f.sold > 0.0, "an empty campus sells the rest: %.0f kWh a day" % f.sold)
	s.fx.steady = 50000.0
	s.fx.sig = 3
	w.infra.gpus = {"condor": Infra.slots(w)}
	var o := Energy.place(w, id)
	t.ok(Energy.flows(w, id).grid < 1.0, "a reactor carries a full campus of %d kW alone" % o.draw)
	# parks elsewhere
	var before: float = Energy.bill(w).cost
	s.fx.steady = 0.0
	s.fx.sig = 4
	t.ok(Energy.build_park(w, "sun", w.co.region) == "" and Energy.build_park(w, "coal", w.co.region) != "", "a solar park is begun")
	t.ok(Energy.bill(w).parks == 0.0, "it gives nothing while it is built")
	w.energy.parks[0].ready = int(w.day)
	t.ok(Energy.bill(w).parks > 5000.0, "and then %.0f kWh a day" % Energy.bill(w).parks)
	t.ok(before >= 0.0 and World.validate(w) == "", "the books are right: " + World.validate(w))
	var young: Dictionary = t.fresh()
	young.fin.cash = 1e9
	t.ok(Energy.build_park(young, "sun", young.co.region) != "", "a new company builds no parks")
	Era.year = 2027.0
	# things that need years, stages and topics
	for x in [["reactor", 4, 2032.0, []], ["cdu", 2, 2020.0, []], ["solar_3", 0, 2015.0, []], ["solar", 0, 2027.0, []]]:
		var v := rich(t, x[1])
		Era.year = x[2]
		t.ok(Campus.offered(v, Build.ITEMS[x[0]]) != "", "%s isn't for sale yet, or any more" % x[0])
	Era.year = 2027.0

## The ways a run can be done.
static func ways(t: Node) -> void:
	var w := rich(t)
	w.fin.cash = 1e9
	AiTests.learn(w, ["low_precision", "checkpoints", "schedules", "curriculum", "distill", "rl"])
	Infra.set_cloud(w, 400.0)
	var d := Models.design(w)
	d.sets = Models.best_sets(w, d)
	Models.advise(w, d)
	var plain := Models.evaluate(w, d)
	var with := func(change: Dictionary) -> Dictionary:
		var x := d.duplicate(true)
		x.merge(change, true)
		return Models.evaluate(w, x)
	t.ok(with.call({"bits": "eight"}).days < plain.days and with.call({"bits": "eight"}).capability < plain.capability, "8 bits are faster and a little weaker")
	t.ok(with.call({"bits": "eight"}).vram_need < plain.vram_need and with.call({"bits": "full"}).vram_need > plain.vram_need, "and need less memory than 16 or 32")
	t.near(with.call({"when": "night"}).train_days, plain.train_days / 0.45, "training only at night takes twice as long", 0.05)
	t.ok(with.call({"trial": true}).compute > plain.compute and with.call({"trial": true}).risk < plain.risk, "a trial run costs computing and lowers the risk")
	var wrong := {"lr": 0.003}
	t.ok(with.call(wrong.merged({"trial": true})).capability > with.call(wrong).capability, "and shows wrong settings early")
	t.ok(with.call({"order": true}).capability > plain.capability, "easy material first makes a stronger model")
	t.ok(with.call({"keep": "hourly"}).days > plain.days, "saving every hour takes time")
	# they need their topics
	var v := rich(t)
	for id in ["low_precision", "checkpoints", "curriculum", "schedules"]:
		v.rnd.done.erase(id)
	for change in [{"bits": "eight"}, {"keep": "hourly"}, {"order": true}, {"auto": true}]:
		var x := Models.design(v)
		x.merge(change, true)
		x.name = "Kestane"
		t.ok(Models.problem(v, x).contains("research"), "%s needs research" % [change])
	# a design from before still works
	var old := d.duplicate(true)
	for k in ["bits", "keep", "when", "trial", "order", "auto"]:
		old.erase(k)
	t.ok(absf(Models.evaluate(w, old).capability - plain.capability) < 0.001 and absf(Models.evaluate(w, old).days - plain.days) < 0.001, "a design of an earlier version means the same as before")
	# learning from a teacher
	var teacher := AiTests.make(t, w)
	teacher.capability = 60.0
	var s := Models.design(w)
	s.method = "student"
	s.name = "Zeytin"
	s.sets = Models.best_sets(w, s)
	Models.advise(w, s)
	t.ok(Models.problem(w, s).contains("teacher"), "a student needs a teacher")
	s.parent = int(teacher.id)
	s.version = ""
	var alone: Dictionary = s.duplicate(true)
	alone.method = "pretrain"
	t.ok(Models.evaluate(w, s).parts.any(func(x): return x[0] == "What the teacher knows" and x[1] > 0.0), "and learns from what it knows")
	t.ok(Models.evaluate(w, s).compute < Models.evaluate(w, alone).compute * 0.7, "with much less computing")

## Courses in the company's own rooms.
static func academy(t: Node) -> void:
	var w := rich(t)
	for i in 4:
		w.staff.append(Staff.make_person(w, "developer", 1))
	Staff.recount(w)
	var dept: String = w.staff[-1].dept
	var e: Dictionary = w.staff[-1]
	var price := Staff.course_cost(w, e)
	t.ok(Staff.train_team(w, dept, C.DEPTS[dept].skill) != "", "no team course without a training room")
	w.campus.fx["school"] = 12
	w.campus.fx["teach"] = 1
	t.ok(Staff.course_cost(w, e) < price * 0.7 and Staff.course_days(w) < Staff.TRAIN_DAYS, "courses at home are cheaper and shorter")
	var n := Staff.members(w, dept).size()
	var cash: float = w.fin.cash
	var cost := Staff.team_cost(w, dept)
	t.ok(Staff.train_team(w, dept, C.DEPTS[dept].skill) == "", "the whole team learns")
	t.near(cash - w.fin.cash, cost, "for what it said")
	t.ok(Staff.members(w, dept).all(func(x): return not x.learning.is_empty()) and w.awards.has("academy") if w.has("awards") else true, "all %d of them" % n)
	t.ok(Staff.train_team(w, dept, C.DEPTS[dept].skill) != "", "one course at a time")
	w.campus.fx["school"] = 0
	t.ok(Staff.team_cost(w, dept) == 0.0, "nobody is left to teach")
	# the room itself
	var c: Dictionary = w.campus.duplicate(true)
	var b := Campus.bounds(c)
	var stood := false
	for z in range(b.position.y, b.end.y - 7):
		for x in range(b.position.x, b.end.x - 8):
			if not stood and Campus.stamp(c, Build.BLUEPRINTS["class12"], x, z, 0) == "":
				stood = true
	t.ok(stood and Campus.measure(c).school == 12 and Campus.measure(c).teach == 1, "the finished training room has 12 seats and a screen")

## Companies of version 0.8 go on without losing anything.
static func handover(t: Node) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(Saves.root))
	for name in ["v5-day-500", "v5-day-1200"]:
		var f := FileAccess.open(Saves.path_of(name), FileAccess.WRITE)
		f.store_buffer(FileAccess.get_file_as_bytes("res://tests/old-saves/%s.db" % name))
		f.close()
		var w: Dictionary = Saves.read(name).w
		var s := Energy.state(w)
		t.ok(s.work > 0.999, "%s: every card runs at full speed after the update (%.2f, %.0f degrees)" % [name, s.work, s.temp])
		t.ok(Energy.trouble_with(w, w.infra.gpus).is_empty(), "with enough cooling and power")
		for r in w.infra.regions:
			t.ok(Energy.booked(w, r) >= Energy.promised(w, r), "and an agreement for every building in " + r)
		t.ok(Campus.trouble(w, w.campus).is_empty(), "the office can still be changed: %s" % [Campus.trouble(w, w.campus)])
		var cost := Energy.month_cost(w)
		t.ok(cost > 0.0 and cost < maxf(4000.0, Products.mrr(w) * 0.12), "the bill stays bearable: %d a month, income %d" % [cost, Products.mrr(w)])
