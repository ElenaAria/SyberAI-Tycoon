class_name NextTests
extends RefCounted
## Tests of the last race and its endings, talking to a model, robots, the founder, life in the
## office, offices abroad, patents, laws, the arena, and everything around the building.

const PARTS := ["race", "talking", "robots", "yourself", "everyday", "faraway", "treaties", "politics", "arena", "plans", "hints", "beyond", "goodbyes", "chatter", "intruders", "facades", "machines", "spotlight", "openness", "exhibits", "donations", "commute", "almanac"]

static func race(t: Node) -> void:
	var small: Dictionary = t.fresh()
	t.ok(Race.join(small) != "" and not Race.opened(small), "a garage doesn't build a super mind")
	var w := AiTests.rich(t, 4)
	w.cfg.events = 0.0
	w.fin.cash += 5e9
	w.fin.paid_in += 5e9
	for i in 14:
		w.staff.append(Staff.make_person(w, "scientist", 4))
	Staff.recount(w)
	AiTests.make(t, w)
	w.models[-1].capability = 95.0
	w.cfg.start = 2027
	w.day += 1000
	for i in 40:
		World.tick(w)
	var r := Race.of(w)
	t.ok(Race.opened(w) and r.rivals.size() == 4 and r.told == "open", "from %s on the race is open, with four rivals" % T.day(int(r.open)))
	t.ok(Race.set_pace(w, "nonsense") != "", "only real paces")
	var before: float = w.fin.cash
	t.ok(Race.join(w) == "" and Race.join(w) != "" and w.fin.cash < before - 5e5, "we take part, for %s" % T.money(before - w.fin.cash))
	for id in r.rivals:
		r.rivals[id].push = 0.0
	var even := Race.step(w)
	Race.set_pace(w, "all")
	t.ok(Race.step(w).go > even.go * 1.3 and Race.step(w).safe < even.safe * 0.7, "haste is fast, and understands little")
	Race.set_pace(w, "careful")
	t.ok(Race.step(w).go < even.go and Race.step(w).safe > even.safe, "care is slow, and understands a lot")
	Race.set_care(w, 0.6)
	t.ok(Race.step(w).safe > even.safe * 2.0, "people who try to understand it do")
	Race.set_care(w, 0.35)
	Race.set_pace(w, "even")
	var money: float = r.money
	Race.set_money(w, 0.0)
	t.ok(Race.step(w).go == 0.0, "without money nothing happens")
	Race.set_money(w, money)
	var start := int(w.day)
	var asked := []
	for i in 3000:
		World.tick(w)
		if Crisis.of(w).open:
			asked.append(w.crisis.open.id)
			t.ok(Crisis.info(w.crisis.open.id).options.size() == 3, "%s asks something" % w.crisis.open.id)
			Crisis.decide(w, 1)
		if int(r.ready) > 0: break
	var years := (int(w.day) - start) / 365.0
	t.ok(int(r.ready) > 0 and years > 1.5 and years < 8.0, "it is finished after %.1f years" % years)
	t.ok(asked.size() == 4, "with four hard questions on the way: %s" % [asked])
	t.ok(Race.understood(w) > 0.4 and r.history.size() > 12 and World.validate(w) == "", "%.0f%% of it is understood: %s" % [Race.understood(w) * 100.0, World.validate(w)])
	t.ok(Saves.write("race", w) == "" and t.diff(w, Saves.read("race").w) == "", "it is saved: " + t.diff(w, Saves.read("race").w))
	# every ending
	var keep: Dictionary = w.duplicate(true)
	var seen := {}
	for c in Race.CHOICES:
		for safe in [98.0, 5.0]:
			for sd in 3:
				var x: Dictionary = keep.duplicate(true)
				x.rng = 1000 + sd * 77
				x.race.safe = safe
				t.ok(Race.let_out(x, c) == "" and x.race.end != "" and Race.let_out(x, c) != "", "%s with %.0f: %s" % [c, safe, x.race.end])
				seen[x.race.end] = true
				t.ok(World.validate(x) == "", "the world goes on: " + World.validate(x))
				var e := Story.ending(x)
				t.ok(not "{" in T.t(e.text, e.vars) and Story.points(x) > 0, "and can be told")
	for k in ["golden", "council", "throne", "off", "storm", "escape"]:
		t.ok(seen.has(k), "ending: " + k)
	# others are faster
	var x: Dictionary = keep.duplicate(true)
	x.race.ready = 0
	x.race.go = 50.0
	x.race.rivals[x.race.rivals.keys()[0]].go = 99.99
	x.race.rivals[x.race.rivals.keys()[0]].push = 5.0
	x.race.steps = ["race_code", "race_ask", "race_state", "race_night"]
	for i in 30: World.tick(x)
	t.ok(x.race.end in ["second", "mistake"] and x.race.end_rival != "", "%s wins: %s" % [x.race.end_rival, x.race.end])
	# a pause
	x = keep.duplicate(true)
	x.race.ready = 0
	x.race.go = 60.0
	x.race.trust = 20.0
	t.ok(Race.ask_pact(x) != "", "nobody signs for somebody they don't trust")
	x.race.trust = 95.0
	x.race.asked = -9999
	t.ok(Race.pact_chance(x) > 0.5, "but many do for somebody they trust: %.0f%%" % (Race.pact_chance(x) * 100.0))
	for i in 20:
		if int(x.race.pact) > 0: break
		x.race.asked = -9999
		x.race.trust = 95.0
		Race.ask_pact(x)
	var go: float = Race.step(x).go
	t.ok(int(x.race.pact) > int(x.day) and go < even.go * 0.5, "then everybody goes slower")
	t.ok(Race.forever(x) == "" and x.race.end == "pause", "and may stop for good")
	# the story of an ordinary company
	var s := Story.facts(small)
	t.ok(s.size() == 10 and Story.chapters(w).size() <= 14 and Story.people(w).size() >= 1, "every company has a story")
	t.ok(Story.ending(small).id == "" and Story.points(small) > 0, "also one that isn't over")

static func talking(t: Node) -> void:
	for k in Talk.ASKS:
		var a: Dictionary = Talk.ASKS[k]
		t.ok(a.a.size() == 5 and a.dims.values().reduce(func(x, y): return x + y, 0.0) == 1.0 and a.dims.keys().all(func(d): return Ai.DIMS.has(d)), "%s has five answers" % k)
	t.ok(Talk.SLIPS.size() == Models.FAULTS.size(), "every fault has its slip of the tongue")
	var w := AiTests.rich(t, 3)
	var m := AiTests.make(t, w)
	m["fault"] = 0.0
	var levels := []
	for cap in [5.0, 25.0, 40.0, 60.0, 90.0]:
		for d in m.skills: m.skills[d] = cap
		levels.append(Talk.answer(w, m, "sum").level)
	t.ok(levels == [0, 1, 2, 3, 4], "better models give better answers: %s" % [levels])
	Era.turn(2003, 0)
	t.ok(Talk.answer(w, m, "sum").level <= 1, "in 2003 even the best is a simple program")
	Era.use(w)
	var a := Talk.ask(w, int(m.id), "hello")
	t.ok(a.text == Talk.ask(w, int(m.id), "hello").text and Models.full_name(m) in T.t(a.text, a.vars), "the same question brings the same answer: " + T.t(a.text, a.vars))
	t.ok(Talk.rate(w, int(m.id), "code", true) != "" and Talk.rate(w, int(m.id), "hello", true) == "" and Talk.rate(w, int(m.id), "hello", false) != "", "every answer is judged once")
	var sets: int = w.datasets.size()
	for k in Talk.ASKS.keys().slice(1, 9):
		Talk.ask(w, int(m.id), k)
		Talk.rate(w, int(m.id), k, true)
	t.ok(w.datasets.size() == sets + 1 and Data.quality(w.datasets[-1]) > 70.0, "eight judged answers make a dataset")
	# faults show themselves
	var found := 0
	for i in 30:
		var x: Dictionary = m.duplicate(true)
		x.id = World.id(w)
		x["fault"] = 0.8
		x["known"] = false
		x.erase("asked")
		w.models.append(x)
		for k in Talk.ASKS:
			if Talk.ask(w, int(x.id), k).slip:
				t.ok(x.known, "a slip is noticed")
				found += 1
				break
		w.models.erase(x)
	t.ok(found >= 20, "talking finds %d of 30 faults" % found)
	t.ok(Saves.write("talk", w) == "" and t.diff(w, Saves.read("talk").w) == "", "it is saved: " + t.diff(w, Saves.read("talk").w))

static func robots(t: Node) -> void:
	var small: Dictionary = t.fresh()
	t.ok(Robots.begin(small, Robots.blank()) != "", "no robots in a garage")
	var w := AiTests.rich(t, 4)
	w.cfg.events = 0.0
	var m := AiTests.make(t, w)
	for d in m.skills: m.skills[d] = 60.0
	var d := Robots.blank()
	d.name = "Findik"
	t.ok(Robots.begin(w, d) != "", "without a brain it is only metal")
	d.model = m.id
	t.ok(Robots.open_kinds(w).size() == 4, "in 2027 all four kinds are possible")
	t.ok(Robots.begin(w, d) == "" and Robots.begin(w, d) != "", "one at a time")
	var p: Dictionary = Robots.of(w).project
	for i in 1200:
		World.tick(w)
		if p.state == "ready": break
	t.ok(p.state == "ready", "the prototype stands after %d days" % int(w.day))
	t.ok(Robots.test_more(w) == "" and Robots.release(w) != "", "it is tested")
	t.days(w, Robots.TEST_DAYS + 1)
	t.ok(p.state == "ready" and int(p.tries) == 1 and Robots.release(w) == "", "and can be made")
	var r: Dictionary = Robots.of(w).made[0]
	r.flaw = false
	t.ok(Robots.station(w, int(r.id), 0, 1) != "", "none on the shelf yet")
	t.ok(Robots.grow(w) == "" and int(Robots.of(w).line) == 1, "a workshop to make them")
	Robots.set_make(w, int(r.id), 120)
	t.days(w, 95)
	t.ok(int(r.sold) > 20 and w.fin.total.get("robot_sales", 0.0) > 0.0 and World.validate(w) == "", "%d were sold for %s: %s" % [int(r.sold), T.money(w.fin.total.get("robot_sales", 0.0)), World.validate(w)])
	var many := Robots.demand(w, r)
	var worth := many * Robots.price_of(w, r)
	r.ask = 2.0
	t.ok(Robots.demand(w, r) < many * 0.35, "nobody pays double")
	r.ask = 1.0
	for x in m.skills: m.skills[x] = 85.0
	t.ok(Robots.demand(w, r) * Robots.price_of(w, r) > worth * 1.15, "a better brain sells better: %s instead of %s" % [T.money(Robots.demand(w, r) * Robots.price_of(w, r)), T.money(worth)])
	for x in ["body", "grade"]:
		var table: Dictionary = Robots.BODIES if x == "body" else Robots.GRADES
		for k in table:
			var y: Dictionary = r.duplicate()
			y[x] = k
			t.ok(Robots.price_of(w, y) > Robots.cost_of(w, y) * 1.05 and is_finite(Robots.demand(w, y)), "%s: %s to make, %s to sell" % [k, T.money(Robots.cost_of(w, y)), T.money(Robots.price_of(w, y))])
	# in the office
	r.stock = maxi(int(r.stock), 3)
	t.ok(Robots.station(w, int(r.id), 0, 2) == "" and Robots.comfort(w) > 1.0 and World.validate(w) == "", "two bring coffee in the office: " + World.validate(w))
	t.ok(Robots.station(w, int(r.id), 5, 1) != "", "but not in a data centre")
	# a fault
	r.flaw = true
	r.day = int(w.day) - 100
	var fame: float = w.co.reputation
	for i in 24:
		Robots.monthly(w)
		if r.known: break
	t.ok(r.known and w.co.reputation < fame and Robots.demand(w, r) < many, "a fault is in the papers: " + T.t(w.news[0].text, w.news[0].vars))
	t.ok(Robots.call_back(w, int(r.id)) == "" and not r.flaw, "all of them come back")
	# repairs
	var o := EstateTests.owner(t)
	o.cfg.events = 0.0
	var brain := AiTests.make(t, o)
	for x in brain.skills: brain.skills[x] = 60.0
	Robots.of(o).made.append({"id": 900, "name": "Tamir", "kind": "mender", "body": "tracks", "grade": "solid", "model": brain.id, "skill": 60.0, "day": 0, "stock": 4, "make": 0, "ask": 1.0, "sold": 0, "flaw": false, "known": false, "back": 0})
	var id := int(o.infra.sites[0].id)
	for e in o.staff.duplicate():
		if e.dept in ["infra", "software"]: o.staff.erase(e)
	Staff.recount(o)
	var rack: Dictionary = o.infra.sites[0].plan.items.filter(func(i): return i.kind in Ops.RACKS)[0]
	var slow := []
	for n in [0, 4]:
		if n: t.ok(Robots.station(o, 900, id, n) == "", "four repair robots move in")
		var j := Ops.fail(o, id, rack)
		var since := int(o.day)
		for i in 60:
			Ops.daily(o)
			if Ops.find(o, int(j.id)).is_empty():
				slow.append(i)
				break
	t.ok(slow.size() == 2 and slow[1] < slow[0], "they repair faster than the firm from outside: %s days" % [slow])
	t.ok(Saves.write("robots", w) == "" and t.diff(w, Saves.read("robots").w) == "", "it is saved: " + t.diff(w, Saves.read("robots").w))

static func yourself(t: Node) -> void:
	for i in 40:
		var d := Look.any(i * 13)
		t.ok(Look.own(Look.pack(d)) and Look.unpack(Look.pack(d)) == d, "a face is remembered: %s" % d)
	var plain: Dictionary = t.fresh()
	t.ok(Founder.drive(plain) == 1.0 and Founder.fx(plain, "rp") == 0.0, "whoever chooses nothing is ordinary")
	t.days(plain, 40)
	t.ok(Founder.drive(plain) == 1.0, "and stays it")
	var w := World.create({"name": "Test Co", "founder": "Deniz", "seed": 7, "look": Look.pack({"skin": 2, "hair": 3, "cut": 5, "shirt": 1, "glasses": 1, "beard": 1}), "past": "lab"})
	var me := Founder.person(w)
	t.ok(Look.unpack(int(me.look)).cut == 5 and me.skills.research > Founder.person(plain).skills.get("research", 25.0) and me.skills.sales < 35.0, "a scientist knows more about research and less about selling")
	for k in Founder.PASTS:
		var sum: float = Founder.PASTS[k].skills.values().reduce(func(a, b): return a + b, 0.0)
		t.ok(absf(sum) <= 3.0, "%s: strengths and weaknesses balance (%.0f)" % [k, sum])
	# experience
	t.ok(Founder.points(w) == 0 and Founder.learn(w, "curious") != "", "nothing learned yet")
	w.co.stage = 4
	for i in 20: w.awards["x%d" % i] = 1
	t.ok(Founder.points(w) == 8 and Founder.learn(w, "seer") != "", "one after the other")
	var rp := Rnd.effect(w, "rp")
	for id in ["curious", "reader", "precise", "seer"]:
		t.ok(Founder.learn(w, id) == "" and Founder.learn(w, id) != "", "learned: " + id)
	t.ok(absf(Rnd.effect(w, "rp") - rp - 0.08) < 1e-6 and Rnd.effect(w, "cap") >= 1.0, "the laboratory feels it")
	var ids := []
	for b in Founder.TREE:
		for p in Founder.TREE[b].perks:
			ids.append(p.id)
			t.ok(p.fx.size() > 0, "%s does something" % p.id)
	t.ok(ids.size() == 16, "sixteen things to learn")
	# how one lives
	Founder.set_mode(w, "calm")
	t.days(w, 200)
	t.ok(w.founder.energy > 84.0 and Founder.drive(w) < 1.0, "evenings off: energy %.0f, work %.2f" % [w.founder.energy, Founder.drive(w)])
	Founder.set_mode(w, "hard")
	t.ok(Founder.drive(w) > 1.2, "day and night: work %.2f" % Founder.drive(w))
	for i in 1500:
		World.tick(w)
		if int(w.founder.down) > 0: break
	t.ok(int(w.founder.down) > int(w.day) and Founder.drive(w) < 0.1 and w.founder.mode == "even", "after %d days the body says no" % int(w.day))
	t.ok(Founder.begin(w, "talk") != "", "the doctor says no")
	t.days(w, 26)
	# deeds
	var energy: float = w.founder.energy
	t.ok(Founder.begin(w, "rest") == "" and Founder.begin(w, "talk") != "" and Founder.drive(w) < 0.1, "a holiday")
	t.days(w, 13)
	t.ok(w.founder.deed.is_empty() and w.founder.energy > energy + 20.0 and Founder.begin(w, "rest") != "", "helps, but not every week")
	var fame: float = w.founder.fame
	Founder.begin(w, "talk")
	t.days(w, 4)
	t.ok(w.founder.fame > fame, "people know you")
	Founder.begin(w, "teach")
	t.days(w, 26)
	t.ok(w.staff.any(func(e): return e.log.any(func(l): return l.text == "Learned from the founder")), "somebody learned from you")
	w.founder.done = {}
	t.ok(Founder.begin(w, "book") == "", "a book")
	t.days(w, 151)
	t.ok(int(w.founder.books) == 1 and World.validate(w) == "", "is out: " + World.validate(w))
	t.ok(Saves.write("you", w) == "" and t.diff(w, Saves.read("you").w) == "", "it is saved: " + t.diff(w, Saves.read("you").w))

static func everyday(t: Node) -> void:
	var w: Dictionary = t.fresh()
	t.ok(Life.morale(w) == 0.0 and Life.work(w) == 1.0 and Life.month(w) == 0.0 and Life.desks(w) == Centre.in_office(w), "without anything everything is as before")
	for i in 10:
		w.staff.append(Staff.make_person(w, ["developer", "supporter"][i % 2], 1))
	Staff.recount(w)
	for k in Life.PERKS:
		t.ok(Life.set_perk(w, k, true) == "" and Life.PERKS[k].morale > 0.0, "%s for everybody" % k)
	t.ok(Life.morale(w) > 10.0 and Life.work(w) < 0.95 and Life.month(w) > 5000.0, "+%.1f morale, %.0f%% of the work, for %s a month" % [Life.morale(w), Life.work(w) * 100.0, T.money(Life.month(w))])
	var had: float = w.staff[3].morale
	Life.set_perk(w, "kids", false)
	t.ok(w.staff[3].morale < had, "nobody likes to lose something")
	var desks := Life.desks(w)
	Life.set_home(w, 2)
	t.ok(Life.desks(w) < desks and Life.set_home(w, 9) != "", "two days at home: %d desks instead of %d" % [Life.desks(w), desks])
	var home: Array = w.staff.filter(func(e): return Life.at_home(w, e))
	t.ok(home.size() > 1 and home.size() < w.staff.size() - 2, "%d of %d are at home today" % [home.size(), w.staff.size()])
	t.ok(Life.set_night(w, true) != "", "a garage needs no night shift")
	w.co.stage = 2
	var cost := Life.month(w)
	t.ok(Life.set_night(w, true) == "" and Life.month(w) > cost, "a night shift costs more")
	w.fin.cash += 1e6
	w.fin.paid_in += 1e6
	for k in Life.PARTIES:
		var before := Staff.average(w, "morale")
		t.ok(Life.party(w, k) == "" and Life.party(w, k) != "" and Staff.average(w, "morale") > before, "%s, and not again tomorrow" % k)
	t.ok(w.staff.any(func(e): return e.get("friends", []).size() > 0), "somebody found a friend")
	t.ok(Life.stroke(w) != "" and Life.adopt(w, "Pamuk", 3) == "" and Life.adopt(w, "Tekir", 1) != "", "one cat")
	t.ok(Life.stroke(w) == "" and Life.stroke(w) != "", "it can be stroked, once a day")
	t.days(w, 120)
	t.ok(w.life.spent > 0.0 and World.validate(w) == "", "it cost %s so far: %s" % [T.money(w.life.spent), World.validate(w)])
	for x in Life.CAT_JOKES:
		t.ok(not "{" in T.t(x, {"cat": "Pamuk"}), "a joke")
	t.ok(Saves.write("life", w) == "" and t.diff(w, Saves.read("life").w) == "", "it is saved: " + t.diff(w, Saves.read("life").w))
	# happier people stay
	var a := AiTests.rich(t, 2)
	var b := AiTests.rich(t, 2)
	for x in [a, b]:
		x.cfg.events = 0.0
		x.fin.cash += 5e7
		x.fin.paid_in += 5e7
	for k in ["food", "doctor", "kids"]: Life.set_perk(b, k, true)
	t.days(a, 240)
	t.days(b, 240)
	t.ok(Staff.average(b, "morale") > Staff.average(a, "morale") + 3.0, "after eight months: morale %.0f instead of %.0f" % [Staff.average(b, "morale"), Staff.average(a, "morale")])

static func faraway(t: Node) -> void:
	var w := AiTests.rich(t, 3)
	w.cfg.events = 0.0
	t.ok(Abroad.pull(w) == 1.0 and Abroad.clock(w) == 1.0, "without offices abroad nothing changes")
	t.ok(Abroad.found(w, w.co.region, 0) != "" and Abroad.found(w, "pacific", 0) != "", "not at home, and not before the region is open")
	Infra.open_region(w, "pacific")
	Infra.open_region(w, "atlantic")
	t.ok(Abroad.found(w, "pacific", 1) == "" and Abroad.found(w, "pacific", 0) != "", "one office for each region")
	var b: Dictionary = w.branches[0]
	var id := int(b.id)
	t.ok(Abroad.hire(w, id, "seller", 1) != "" and Centre.plan(w, id).is_empty(), "it has to be built first")
	t.days(w, 61)
	t.ok(b.ready and int(b.fx.desks) == 34 and not Centre.plan(w, id).is_empty(), "it stands, with %d desks" % int(b.fx.desks))
	t.ok(Campus.trouble_ways(b.plan).is_empty() and World.validate(w) == "", "everybody gets to a desk: " + World.validate(w))
	var home := Centre.in_office(w)
	var before := Abroad.strength(w, b)
	for r in ["seller", "seller", "marketer", "supporter", "supporter", "developer"]:
		t.ok(Abroad.hire(w, id, r, 1) == "", "a %s from there: %s" % [r, w.staff[-1].name])
	t.ok(Centre.crew(w, id).size() == 6 and Centre.in_office(w) == home, "they don't need a desk here")
	t.ok(b.plan.items.filter(func(i): return int(i.get("user", 0)) != 0).size() == 6, "but have one there")
	t.ok(Abroad.strength(w, b) > before + 0.3 and Abroad.pull(w) > 1.03, "customers there choose us more often: ×%.3f" % Abroad.pull(w))
	t.ok(Abroad.clock(w) > 1.05, "support answers at night: ×%.2f" % Abroad.clock(w))
	t.days(w, 90)
	t.ok(absf(Staff.average(w, "morale") - 70.0) < 20.0 and World.validate(w) == "", "they are paid fairly for where they live")
	t.ok(Abroad.hour(w, id, 10.0) == 16.0, "at ten here it is four in the afternoon there")
	t.ok(Infra.rent(w) > Abroad.rent(w) and Abroad.rent(w) > 10000.0, "rent: %s" % T.money(Abroad.rent(w)))
	var e: Dictionary = Centre.crew(w, id)[0]
	t.ok(Centre.post(w, int(e.id), 0) == "" and Centre.posted(w, e) == 0, "somebody moves here")
	t.ok(Centre.post(w, int(e.id), id) == "" and Centre.posted(w, e) == id, "and back")
	t.ok(Centre.post(w, int(Founder.person(w).id), id) != "", "the founder stays")
	# building there
	var c: Dictionary = b.plan.duplicate(true)
	var desks := int(b.fx.desks)
	var put := 0
	for r in c.rooms:
		if r.kind == "office":
			for cell in r.cells:
				if Campus.place(c, "plant", cell.x, cell.z, 0, 99, {}, int(r.floor)) == "":
					put += 1
					break
	t.ok(put > 0 and Campus.build(w, c, id) == "" and int(b.fx.desks) == desks and World.validate(w) == "", "%d plants for the office far away: %s" % [put, World.validate(w)])
	t.ok(Abroad.close(w, id) != "", "nobody closes it over people's heads")
	t.ok(Saves.write("far", w) == "" and t.diff(w, Saves.read("far").w) == "", "it is saved: " + t.diff(w, Saves.read("far").w))
	for size in Abroad.SIZES.size():
		for r in C.REGIONS:
			var x := Abroad.make(w, r, size, 0)
			t.ok(int(x.fx.desks) == Abroad.SIZES[size].desks and Campus.trouble_ways(x.plan).is_empty(), "%s in %s has its desks" % [Abroad.SIZES[size].name, r])

static func treaties(t: Node) -> void:
	var small: Dictionary = t.fresh()
	t.ok(Pacts.block(small) == 1.0 and Pacts.study(small) == 1.0 and Pacts.pull(small) == 1.0, "without agreements nothing changes")
	var w := AiTests.rich(t, 3)
	w.cfg.events = 0.0
	AiTests._product(t, w)
	var ids := C.TOPICS.keys().filter(func(k): return not Era.known(C.TOPICS[k]) and not w.rnd.done.has(k) and int(C.TOPICS[k].stage) <= 2).slice(0, 5)
	for id in ids:
		w.rnd.done.append(id)
		w.rnd.done_days[id] = int(w.day)
	t.ok(ids.all(func(k): return k in Pacts.able(w)), "new ideas can be protected")
	t.ok(Pacts.file(w, "nonsense") != "", "only real ones")
	for id in ids:
		t.ok(Pacts.file(w, id) == "" and Pacts.file(w, id) != "", "applied for %s: %.0f%%" % [id, Pacts.chance(w, id) * 100.0])
	t.days(w, Pacts.TEST_DAYS + 1)
	var o := Pacts.of(w)
	t.ok(o.mine.size() >= 1 and o.mine.all(func(p): return p.granted), "%d of %d were granted" % [o.mine.size(), ids.size()])
	while o.mine.size() < 3:
		o.mine.append({"topic": ids.filter(func(k): return not o.mine.any(func(p): return p.topic == k))[0], "day": 0, "ready": 0, "granted": true, "until": int(w.day) + 2000, "use": "sell"})
	t.ok(Pacts.month(w) > 0.0, "licences bring %s a month" % T.money(Pacts.month(w)))
	Pacts.set_use(w, o.mine[0].topic, "keep")
	t.ok(Pacts.block(w) < 1.0 and Pacts.block(w) > 0.85, "what we keep slows the others: ×%.3f" % Pacts.block(w))
	var fame: float = w.co.reputation
	Pacts.set_use(w, o.mine[1].topic, "open")
	t.ok(w.co.reputation > fame and Pacts.set_use(w, o.mine[1].topic, "sell") != "", "what is given away stays given away")
	# courts
	var r: Dictionary = w.rivals.filter(func(x): return x.alive)[0]
	Pacts._begin_suit(w, "ours", r.id, o.mine[0].topic)
	var s: Dictionary = o.suits[0]
	t.ok(Pacts.sue(w, int(s.id), true) == "" and Pacts.sue(w, int(s.id), true) != "", "we go to court")
	var p := Pacts.win(w, s)
	Pacts.set_lawyers(w, int(s.id), 2)
	t.ok(Pacts.win(w, s) > p + 0.05, "better lawyers win more often")
	s.until = int(w.day) + 1
	t.days(w, 2)
	t.ok(o.suits.is_empty() and World.validate(w) == "", "it is decided: " + T.t(o.log[0].text, o.log[0].vars) + World.validate(w))
	Pacts._begin_suit(w, "theirs", r.id, ids[0])
	s = o.suits[0]
	var cash: float = w.fin.cash
	t.ok(Pacts.agree(w, int(s.id)) == "" and w.fin.cash < cash and o.suits.is_empty(), "an agreement costs %s" % T.money(cash - w.fin.cash))
	# ideas of others
	o.theirs.append({"topic": ids[2], "rival": r.id, "until": 99999, "paid": true})
	t.ok(Pacts.dues(w) > 0.0, "we pay for theirs")
	Pacts.pay_for(w, ids[2], false)
	t.ok(Pacts.dues(w) == 0.0, "or don't")
	for i in 60:
		Pacts.monthly(w)
		if o.suits.any(func(x): return x.kind == "theirs"): break
	t.ok(o.suits.any(func(x): return x.kind == "theirs"), "and are sued one day")
	o.suits.clear()
	# agreements
	o.trust[r.id] = 0.0
	t.ok(Pacts.agree_chance(w, r.id, "sell") < 0.05, "an enemy says no")
	o.trust[r.id] = 100.0
	w.co.alarm = 0.0
	var got := 0
	for k in Pacts.DEALS:
		for i in 30:
			o.asked = {}
			if Pacts.ask(w, r.id, k) == "": got += 1
			if Pacts.deal(w, r.id, k): break
	t.ok(got == 3, "a friend agrees to all three")
	t.ok(Pacts.study(w) > 1.1 and Pacts.pull(w) > 1.04, "research and customers feel it")
	t.ok(Pacts.leave(w, r.id, "sell") == "" and Pacts.trust(w, r.id) < 90.0 and Pacts.pull(w) == 1.0, "breaking one costs trust")
	t.days(w, 366)
	t.ok(World.validate(w) == "", "a year later: " + World.validate(w))
	t.ok(Saves.write("pacts", w) == "" and t.diff(w, Saves.read("pacts").w) == "", "it is saved: " + t.diff(w, Saves.read("pacts").w))

static func politics(t: Node) -> void:
	var small: Dictionary = t.fresh()
	t.ok(Nation.mod(small, "energy") == 1.0 and Nation.tax_rate(small) == 0.2 and Nation.order(small) == 1.0, "without special laws nothing changes")
	var w := AiTests.rich(t, 3)
	w.cfg.events = 0.0
	AiTests._product(t, w)
	var n := Nation.of(w)
	for l in Nation.LAWS:
		n.laws = [l]
		for k in Nation.LAWS[l].mods:
			t.ok(absf(World.mod(w, k) - Nation.LAWS[l].mods[k]) < 1e-6, "%s changes %s" % [l, k])
	n.laws = ["tax"]
	t.ok(Nation.tax_rate(w) == 0.15, "lower taxes")
	n.laws = []
	# a debate
	n.next = int(w.day) + 1
	t.days(w, 2)
	t.ok(not n.bill.is_empty(), "parliament debates %s" % n.bill.get("law", ""))
	n.bill = {"law": "privacy", "end": false, "day": int(w.day), "until": int(w.day) + 20, "push": 0.0, "tries": 0}
	var p := Nation.passes(w)
	t.ok(Nation.lobby(w, true) == "" and Nation.passes(w) > p, "talks help: %.0f%% → %.0f%%" % [p * 100.0, Nation.passes(w) * 100.0])
	for i in 3: Nation.lobby(w, true)
	t.ok(Nation.lobby(w, true) != "", "until they have heard enough")
	n.bill.push = 9.0
	t.days(w, 21)
	t.ok("privacy" in n.laws or n.log[0].text == "Parliament said no: {law}.", "it is decided: " + n.log[0].text)
	# inspectors
	n.laws = ["permit"]
	for e in w.staff.duplicate():
		if e.dept == "legal": w.staff.erase(e)
	Staff.recount(w)
	t.days(w, 3)
	t.ok(Nation.order(w) < 0.3, "without lawyers nobody can show anything")
	for i in 60: Nation._inspect(w)
	t.ok(n.fined > 0.0, "that costs: %s" % T.money(n.fined))
	t.ok(Nation.paperwork(w) == "" and Nation.order(w) >= 0.7 and Nation.paperwork(w) != "", "folders help")
	# elections
	n.vote = int(w.day) + 100
	var free: float = n.polls.free
	t.ok(Nation.give(w, "free") == "" and n.polls.free > free, "money helps a party")
	n.polls = {"free": 0.05, "middle": 0.05, "care": 0.85, "home": 0.05}
	t.days(w, 101)
	t.ok(n.party == "care" and int(n.vote) > int(w.day) + 1000, "the people have decided: " + n.party)
	# a large project
	n.laws = []
	Nation._offer(w)
	t.ok(Nation.project_fits(w).size() == 3 and n.project.value > 1e5, "the government builds %s for %s" % [n.project.kind, T.money(n.project.value)])
	n.project.level = 0
	n.project.cap = 1.0
	var c := Nation.project_chance(w, 1.0)
	t.ok(c > 0.1 and Nation.project_chance(w, 1.2) < c, "%.0f%%, and less for more money" % (c * 100.0))
	n.favor = 100.0
	n.project.others = 0
	t.ok(Nation.bid(w, 0.92 * w.nation.project.value) != "", "an offer is a part of the plan, not any sum")
	t.ok(Nation.bid(w, 0.7) == "" and Nation.bid(w, 0.7) != "", "one offer")
	var before: int = Contracts.active(w).size()
	n.project.until = int(w.day) + 1
	t.days(w, 2)
	t.ok(n.project.is_empty() and World.validate(w) == "", "it is decided, %d contracts more: %s" % [Contracts.active(w).size() - before, World.validate(w)])
	t.days(w, 400)
	t.ok(World.validate(w) == "" and absf(n.polls.values().reduce(func(a, b): return a + b, 0.0) - 1.0) < 1e-6, "a year of politics: " + World.validate(w))
	t.ok(Saves.write("nation", w) == "" and t.diff(w, Saves.read("nation").w) == "", "it is saved: " + t.diff(w, Saves.read("nation").w))

static func arena(t: Node) -> void:
	var w := AiTests.rich(t, 3)
	w.cfg.events = 0.0
	w.day = 150
	var o := Arena.of(w)
	o.next = 99999
	t.ok(Arena.enter(w, 999) != "", "nobody without a model")
	Arena.play(w)
	t.ok(o.now.stages.size() == 3 and o.now.stages[0].size() == 4 and o.now.stages[2].size() == 1 and int(o.told) == 0, "eight models, seven matches, and we only read about it")
	for s in o.now.stages:
		for g in s:
			t.ok(int(g.pa) + int(g.pb) == Arena.ROUNDS and g.win in [g.a, g.b], "%s %d : %d %s" % [o.now.names[g.a].name, int(g.pa), int(g.pb), o.now.names[g.b].name])
	var m := AiTests.make(t, w)
	var wins := {}
	for cap in [10.0, 200.0]:
		for d in m.skills: m.skills[d] = cap
		wins[cap] = 0
		for i in 12:
			t.ok(Arena.enter(w, int(m.id)) == "", "we take part")
			Arena.play(w)
			if int(o.now.place) == 1: wins[cap] += 1
	t.ok(wins[10.0] == 0 and wins[200.0] == 12 and int(o.won) == 12, "the weak never win, the strong always: %s" % [wins])
	t.ok(int(o.told) == 1 and w.fin.total.get("other_income", 0.0) > 0.0 and World.validate(w) == "", "with a prize: " + World.validate(w))
	# daring helps the weaker one
	var best := Market.best_rival_capability(w)
	var got := {}
	for style in Arena.STYLES:
		Arena.set_style(w, style)
		got[style] = 0
		for i in 60:
			for d in m.skills: m.skills[d] = best - 9.0
			o.model = m.id
			var a: Dictionary = Arena.field_(w)[0]
			var b: Dictionary = a.duplicate(true)
			b.id = "x"
			b.style = "even"
			for d in b.skills: b.skills[d] = best
			if Arena._match(w, a, b, Arena.CUPS[0].dims).win == "me": got[style] += 1
	t.ok(got.wild > got.calm, "daring helps the weaker one: %s of 60" % [got])
	o.next = int(w.day) + 1
	o.model = 0
	t.days(w, 2)
	t.ok(int(o.next) > int(w.day) + 80 and o.past.size() == 16, "the next cup comes in three months")
	t.ok(Saves.write("arena", w) == "" and t.diff(w, Saves.read("arena").w) == "", "it is saved: " + t.diff(w, Saves.read("arena").w))

static func plans(t: Node) -> void:
	# every blueprint survives the journey as text
	for k in Build.BLUEPRINTS:
		var b: Dictionary = Build.BLUEPRINTS[k]
		var code := Share.pack(b)
		var got := Share.unpack("  " + code.substr(0, 40) + "\n" + code.substr(40) + " ")
		t.ok(got.error == "" and got.print.size == [int(b.size[0]), int(b.size[1])], "%s as a code of %d letters: %s" % [k, code.length(), got.error])
		var a := Campus.parts_of(b)
		var c := Campus.parts_of(got.print)
		var same := a.size() == c.size()
		for i in mini(a.size(), c.size()):
			same = same and a[i].kind == c[i].kind and int(a[i].x) == int(c[i].x) and int(a[i].z) == int(c[i].z) and a[i].items.map(func(x): return [x[0], int(x[1]), int(x[2]), int(x[3])]) == c[i].items
		t.ok(same, "%s arrives complete" % k)
	# nonsense and malice
	var good := Share.pack(Build.BLUEPRINTS.office4)
	for bad in ["", "hello", Share.HEAD, Share.HEAD + "abc-99", good.left(good.length() - 6), good.replace(Share.HEAD, "SYBR9-"), Share.HEAD + "!!!!-100", good + "0000", Share.HEAD + "A".repeat(300000) + "-50"]:
		t.ok(Share.unpack(bad).error != "", "refused: %s" % str(bad).left(24))
	var make := func(d: Variant) -> String:
		var raw := JSON.stringify(d).to_utf8_buffer()
		return Share.HEAD + Marshalls.raw_to_base64(raw.compress(FileAccess.COMPRESSION_DEFLATE)).replace("+", "_").replace("/", ".") + "-%d" % raw.size()
	for bad in [[1, 2], {"p": [], "s": [4, 4]}, {"n": "x", "s": [4, 4], "p": [["vault", 0, 0, 4, 4, []]]}, {"n": "x", "s": [4, 4], "p": [["office", 0, 0, 40, 40, []]]}, {"n": "x", "s": ["a", null], "p": [["office", 0, 0, 4, 4, []]]}, {"n": "x", "s": [4, 4], "p": [["office", 0, 0, 4, 4, "desk"]]}, {"n": "x", "s": [90, 90], "p": range(200).map(func(_i): return ["office", 0, 0, 2, 2, []])}]:
		t.ok(Share.unpack(make.call(bad)).error != "", "refused: %s" % str(bad).left(50))
	var odd := Share.unpack(make.call({"n": "{evil} " + "x".repeat(200), "s": [6, 6], "p": [["office", 0, 0, 6, 6, [["desk", 1, 1, 0], ["rocket", 2, 2, 0], ["stairs", 1, 1, 0]]]]}))
	t.ok(odd.error == "" and odd.print.items.size() == 1 and odd.print.name.length() <= 28 and not "{" in odd.print.name, "unknown things are left out, long names are cut")
	# a whole floor
	var c := Campus.shell(2, 34)
	var p := Share.floor_print(c, 0, "Our house")
	t.ok(p.parts.size() >= c.rooms.size(), "a floor of %d rooms in %d pieces" % [c.rooms.size(), p.parts.size()])
	var w := AiTests.rich(t, 3)
	var there := Share.unpack(Share.pack(p))
	t.ok(there.error == "", "sent to a friend: %d letters" % Share.pack(p).length())
	var land: Dictionary = Campus.shell(4, 0)
	land.rooms.clear()
	land.items.clear()
	land.holes.clear()
	land.walls.clear()
	t.ok(Campus.stamp(land, there.print, 10, 10, 0) == "" and land.rooms.size() == c.rooms.size(), "and built there: %d rooms" % land.rooms.size())
	t.ok(land.rooms.map(func(r): return r.cells.size()).reduce(func(a, b): return a + b, 0) == c.rooms.map(func(r): return r.cells.size()).reduce(func(a, b): return a + b, 0), "with the same space")
	t.ok(Campus.measure(land).desks >= int(Campus.measure(c).desks) * 0.8, "%d of %d desks fit" % [Campus.measure(land).desks, Campus.measure(c).desks])
	# the album
	w.album = []
	Album.monthly(w)
	Album.monthly(w)
	t.ok(w.album.size() == 1, "the same building is kept once")
	for i in 90:
		w.campus.items.append({"id": 90000 + i, "kind": "plant", "x": i % 50, "z": 200 + i / 50, "floor": 0, "rot": 0, "user": 0})
		w.day += 30
		Album.monthly(w)
	t.ok(w.album.size() <= Album.MOST and w.album.size() > 25 and int(w.album[0].day) < int(w.album[-1].day), "%d pictures of 91 changes" % w.album.size())
	var last := Album.plan(w.album[-1])
	t.ok(last.rooms.size() == w.campus.rooms.size() and last.items.size() == w.campus.items.size() and last.holes == w.campus.holes, "a picture shows everything")
	var bytes := 0
	for x in w.album: bytes += x.plan.length()
	t.ok(bytes < 900000, "all of them are small: %d kB" % (bytes / 1000))
	t.ok(Album.plan({"plan": "x"}).is_empty(), "a broken one is skipped")
	t.ok(Saves.write("album", w) == "" and Saves.read("album").w.album == w.album, "and saved")

## Every tip can be asked for in every phase of a company, and comes when it should.
static func hints(t: Node) -> void:
	var due := func(w: Dictionary) -> Array: return Guide.TIPS.filter(func(x): return Guide._due(w, x.id)).map(func(x): return x.id)
	var w: Dictionary = t.fresh(1)
	t.ok(due.call(w).is_empty(), "nothing on the first day: %s" % [due.call(w)])
	w = AiTests.rich(t, 2)
	t.days(w, 40, true)
	var now: Array = due.call(w)
	t.ok("life" in now and "founder" in now, "a company with people has much to read: %s" % [now])
	w = AiTests.rich(t, 4)
	w.race.open = 1
	now = due.call(w)
	t.ok("race" in now, "the race is announced: %s" % [now])
	w.race.end = "council"
	t.ok(not "race" in due.call(w), "and forgotten afterwards")
	var pages := []
	for g in App.NAV:
		for p in g[1]:
			pages.append(p[0])
	for x in Guide.TIPS:
		t.ok(pages.has(x.go) or x.go in ["race", "pacts", "startups", "stock"], "%s leads somewhere" % x.id)

## The years after 2036: a station in orbit, the Moon, quantum computers, fusion, and companies founded in 2040.
static func beyond(t: Node) -> void:
	var w := World.create({"name": "Later", "seed": 4, "start": 2040})
	t.ok(int(World.date(0).year) == 2040 and w.cfg.start == 2040 and World.validate(w) == "", "a company can open in 2040")
	t.ok(w.market.space.accounts > 0.0 and w.rivals.any(func(r): return r.products.has("space")), "ships and stations are a market with rivals: %d" % int(w.market.space.accounts))
	t.ok(World.create({"name": "x", "start": 2035}).cfg.start == 2027 and World.create({"name": "x", "start": 1990}).cfg.start == 2000, "other years are put right")
	t.days(w, 400)
	t.ok(World.validate(w) == "", "it lives for a year: " + World.validate(w))
	# an established company
	w = AiTests.rich(t, 5)
	w.fin.cash += 2e10
	w.fin.paid_in += 2e10
	t.ok(Infra.build_site(w, "orbit", w.co.region) != "", "nobody flies in 2027")
	w.day = int(13.2 * 365.2425)
	Era.use(w)
	t.ok(Infra.build_site(w, "orbit", w.co.region) == "That needs a research topic first.", "in 2040 the laboratory has to know how")
	AiTests.learn(w, ["reactors", "orbit", "quantum", "fusion"])
	t.ok(Infra.build_site(w, "orbit", w.co.region) == "", "then a station is ordered, without any grid operator")
	var s: Dictionary = w.infra.sites[-1]
	s.ready = true
	w.infra.servers["pod"] = 4
	Campus.settle(w)
	Centre.settle(s)
	var f := Energy.flows(w, int(s.id))
	t.ok(f.grid <= 0.0 and f.sold == 0.0, "it needs no grid and sells nothing: %.0f kWh from there" % f.grid)
	t.ok(Energy.weather("orbit", 5) == "calm" and Energy.outside("orbit", 5) < 0.0, "no weather up there")
	# quantum computers
	var rp := Rnd.effect(w, "rp")
	var train := Rnd.effect(w, "train")
	w.campus.fx["qubits"] = 2
	t.near(Rnd.effect(w, "rp") - rp, 0.12, "two quantum computers speed research up")
	t.near(Rnd.effect(w, "train") - train, 0.08, "and trainings")
	w.campus.fx["qubits"] = 40
	t.near(Rnd.effect(w, "rp") - rp, 0.24, "more than four don't help")
	for k in ["solar_storm", "space_rush", "free_power", "off_day"]:
		w.events.clear()
		Events.start(w, k)
		t.ok(w.events.size() == 1, k + " happens")
	w.events.clear()
	t.days(w, 120)
	t.ok(World.validate(w) == "", "the company goes on: " + World.validate(w))

## Those who leave: remembered, called, asked back, with companies of their own.
static func goodbyes(t: Node) -> void:
	var w := AiTests.rich(t, 3)
	w.day = 900
	for e in w.staff: e.hired = 100
	var a: Dictionary = w.staff[3]
	var b: Dictionary = w.staff[4]
	var c: Dictionary = w.staff[5]
	a.morale = 90.0
	Staff._leave(w, a)
	t.ok(Staff.fire(w, int(b.id)) == "", "one is dismissed")
	Staff._leave(w, c, "offer", "Helion Labs")
	t.ok(w.alumni.size() == 3 and Alumni.find(w, int(a.id)).bond > Alumni.find(w, int(b.id)).bond + 20.0, "whoever is sent away thinks worse of us")
	t.ok(Alumni.find(w, int(c.id)).where == "Helion Labs", "and we know where they work")
	t.ok(Alumni.call_up(w, int(a.id)) == "" and Alumni.call_up(w, int(a.id)) != "", "a call, but not every day")
	t.ok(Alumni.evening(w) == "" and Alumni.evening(w) != "", "an evening for all of them")
	var x := Alumni.find(w, int(a.id))
	x.wants = true
	var n: int = w.staff.size()
	t.ok(Alumni.ask_back(w, int(a.id)) == "" and w.staff.size() == n + 1 and w.awards.has("boomerang"), "somebody comes back")
	var e := Staff.find(w, int(a.id))
	t.ok(e.name == a.name and int(e.look) == int(a.look) and World.validate(w) == "", "the same person: %s" % e.name)
	# companies of their own
	x = Alumni.find(w, int(c.id))
	x.skills[C.DEPTS[C.ROLES[x.role].dept].skill] = 80.0
	x.bond = 60.0
	Alumni._found(w, x)
	t.ok(x.firm.state == "young" and x.firm.slot != "" and Alumni.ask_back(w, int(x.id)) != "", "a company of their own: %s" % x.firm.name)
	var cash: float = w.fin.cash
	t.ok(Alumni.invest(w, int(x.id)) == "" and w.fin.cash < cash and x.firm.share > 0.0 and Alumni.invest(w, int(x.id)) != "", "a part of it is ours")
	Alumni._to_rival(w, x)
	var r := Rivals.find(w, x.firm.slot)
	t.ok(r and r.alive and r.cap >= Rnd.best_capability(w) * 0.8 and x.firm.share == 0.0, "it becomes a rival, and we are paid out")
	t.ok(World.validate(w) == "", "the books are right: " + World.validate(w))
	t.days(w, 300, true)
	t.ok(World.validate(w) == "", "a year with such a rival: " + World.validate(w))
	# bought
	var y := Alumni.find(w, int(b.id))
	if y:
		y.bond = 80.0
		Alumni._found(w, y)
		n = w.staff.size()
		t.ok(Alumni.buy(w, int(y.id)) == "" and w.staff.size() > n and Alumni.find(w, int(b.id)).is_empty(), "a firm is bought, with its founder")
	# many years
	var firms := 0
	for i in 8:
		var q := Staff.make_person(w, "scientist", 3, 10.0)
		q.hired = int(w.day) - 900
		Alumni.add(w, q, "left")
	for i in 60:
		w.day += 30
		Alumni.monthly(w)
		firms = maxi(firms, w.alumni.filter(func(z): return not z.firm.is_empty()).size())
	t.ok(firms >= 1 and w.alumni.size() <= Alumni.MOST, "in five years %d of them found companies" % firms)
	t.ok(World.validate(w) == "", "and the books are still right: " + World.validate(w))

## Social media: posts about real things, answers that fit or don't.
static func chatter(t: Node) -> void:
	var w: Dictionary = t.fresh(3)
	Social.daily(w)
	t.ok(Social.topics(w).is_empty() and Social.send(w, "joke") != "" and w.social.followers == 0.0, "nobody writes about a company without a product")
	w = AiTests.rich(t, 3)
	_sells(t, w)
	for i in 300:
		w.day += 1
		Social.daily(w)
	t.ok(w.social.posts.size() > 10 and w.social.followers > 100.0, "%d posts, %d followers" % [w.social.posts.size(), int(w.social.followers)])
	for k in Social.KINDS:
		for x in Social.KINDS[k].texts:
			var hole := RegEx.create_from_string("\\{(\\w+)\\}")
			for m in hole.search_all(x):
				t.ok(m.get_string(1) in ["product", "company", "rival", "founder", "cat", "robot", "name"], "%s knows {%s}" % [k, m.get_string(1)])
	# the right words help, the wrong ones hurt
	var sum := {"sorry": 0.0, "joke": 0.0}
	for how in sum:
		for i in 60:
			var p := Social.write(w, "outage", {"company": "A", "product": "B"})
			w.social.mood = 50.0
			Social.answer(w, int(p.id), how)
			sum[how] += w.social.mood - 50.0
	t.ok(sum.sorry > 40.0 and sum.joke < -40.0, "after an outage, sorry %.0f and a joke %.0f" % [sum.sorry, sum.joke])
	var p := Social.write(w, "happy", {"product": "B"})
	t.ok(Social.answer(w, int(p.id), "kind") == "" and Social.answer(w, int(p.id), "kind") != "", "each is answered once")
	w.social.sent = -99
	t.ok(Social.send(w, "news") == "" and Social.send(w, "news") != "", "we write too, but not all the time")
	w.social.followers = 200000.0
	w.social.mood = 95.0
	var up := Social.pull(w)
	w.social.mood = 5.0
	t.ok(up > 1.025 and up < 1.07 and Social.pull(w) < 0.97, "it changes sales by a few percent: %.3f to %.3f" % [Social.pull(w), up])
	t.ok(Social.set_auto(w, true) == "" or Staff.members(w, "marketing").is_empty(), "the team may answer")
	t.days(w, 200, true)
	t.ok(World.validate(w) == "", World.validate(w))
	# whoever answers everything perfectly for years still has no more followers than there are people who care
	for i in 1500:
		w.day += 1
		Social.daily(w)
		for x in w.social.posts:
			if Social.open(w, x): Social.answer(w, int(x.id), "kind" if Social.KINDS[x.kind].tone > 0 else "facts")
		Social.send(w, "news")
	t.ok(w.social.followers <= Social.most(w) * 1.01 and w.social.mood < 92.0, "after four busy years: %d followers of %d, mood %d" % [int(w.social.followers), int(Social.most(w)), int(w.social.mood)])

static func _sells(t: Node, w: Dictionary) -> void:
	var d := Models.design(w)
	Models.begin(w, d)
	for i in 600:
		World.tick(w)
		w.crisis.open = {}
		if w.models: break
	Bot.week(w)
	for i in 400:
		if Products.live(w): break
		World.tick(w)
		w.crisis.open = {}
		if int(w.day) % 7 == 1: Bot.week(w)
	t.ok(not Products.live(w).is_empty(), "something is sold")

## Hackers, the hunt for whoever talks, and looking at others.
static func intruders(t: Node) -> void:
	var w := AiTests.rich(t, 3)
	w.day = 500
	for e in w.staff: e.hired = 100 + int(e.id) * 37 % 380
	var bare := Guard.wall(w)
	for k in Guard.MEASURES: t.ok(Guard.set_on(w, k, true) == "", k)
	t.ok(Guard.wall(w) > bare + 0.25 and Guard.wall(w) < 0.98 and Guard.month(w) > 0.0, "walls help: %.2f to %.2f" % [bare, Guard.wall(w)])
	var held := 0
	for i in 80:
		w.crisis.open = {}
		held += 1 if Guard.strike(w, "letter") == "stopped" else 0
	t.ok(held > 40, "%d of 80 attempts are stopped" % held)
	w.guard.on = []
	for k in ["hack_locked", "hack_locked_copy", "hack_copied", "hack_stolen"]:
		for c in Crisis.info(k).options.size():
			w.crisis.open = {}
			Crisis.start(w, k)
			t.ok(Crisis.decide(w, c) == "" and World.validate(w) == "", "%s, answer %d" % [k, c])
	t.days(w, 210, true)
	t.ok(World.validate(w) == "", "what followed: " + World.validate(w))
	# the mole: always found by thinking
	var solved := 0
	for i in 40:
		w.guard.mole = {}
		if not Guard.infect(w): break
		var m: Dictionary = w.guard.mole
		m.known = true
		for k in 12:
			if not Guard._clue(w): break
			for x in m.list:
				if not Guard.fits(w, Staff.find(w, int(x.id)), m.clues[-1]): x.out = true
		var left: Array = m.list.filter(func(x): return not x.out)
		t.ok(left.any(func(x): return int(x.id) == int(m.id)), "no sentence speaks against the right one")
		solved += 1 if left.size() == 1 else 0
	t.ok(solved >= 32, "thinking alone solves %d of 40 cases" % solved)
	var m: Dictionary = w.guard.mole
	var n: int = w.staff.size()
	var other: Dictionary = m.list.filter(func(x): return int(x.id) != int(m.id))[0]
	t.ok(Guard.accuse(w, int(other.id)) == "" and w.staff.size() == n - 1 and w.guard.mole.size() > 0, "the wrong one leaves, and it goes on")
	t.ok(Guard.search(w, "bait") == "" and Guard.search(w, "ask") != "", "one search at a time")
	t.ok(Guard.accuse(w, int(m.id)) == "" and w.guard.mole.is_empty() and w.awards.has("spy_catcher"), "the right one is found")
	# curiosity
	t.ok(Guard.spy(w, "helion", "read") == "" and Guard.spy(w, "helion", "read") != "", "we look at a rival")
	t.days(w, 25, true)
	t.ok(w.guard.known.has("helion"), "and know more")
	var fame: float = w.co.reputation
	var out := 0
	for i in 60:
		w.guard.spy = {"rival": "helion", "how": "inside", "due": 0}
		w.co.reputation = 60.0
		Guard._spied(w)
		out += 1 if w.co.reputation < 58.0 else 0
	t.ok(out > 6 and out < 32, "a friend inside is found out in %d of 60 cases" % out)
	w.co.reputation = fame
	w.guard.mole = {}
	t.days(w, 400, true)
	t.ok(World.validate(w) == "", "a year later: " + World.validate(w))

## Facades, roofs, signs, colours and gardens.
static func facades(t: Node) -> void:
	var w := AiTests.rich(t, 3)
	var c: Dictionary = w.campus.duplicate(true)
	t.ok(Style.beauty(w) < 0.05, "a grey box is a grey box")
	t.ok(Style.set_part(c, "wall", "brick") == "" and Style.set_part(c, "roof", "lawn") == "" and Style.set_part(c, "sign", "light") == "" and Style.set_part(c, "wall", "gold") != "", "a new look is chosen")
	var id := int(c.rooms[0].id)
	t.ok(Style.paint(c, id, "8fa8c4") == "" and Style.lay(c, id, "wood") == "" and Style.paint(c, id, "123456") != "", "a room gets colours")
	var b := Campus.bill(w, w.campus, c)
	t.ok(b.building > 10000.0 and b.furniture == 0.0, "it costs %s" % T.money(b.total))
	var free := 0
	var box := Campus.bounds(c)
	for k in ["y_tree", "y_hedge", "y_bed", "y_lamp", "y_flag", "y_bikes", "y_car", "y_grill", "y_fountain", "y_statue", "y_art"]:
		var done := false
		for x in range(box.position.x + 1, box.end.x - 5):
			for z in range(box.position.y + 1, box.end.y - 5):
				if not done and Campus.place(c, k, x, z, 0) == "":
					done = true
		free += 1 if done else 0
		t.ok(Kit.item(k, 0) != null, k + " can be drawn")
	t.ok(free >= 9, "%d of 11 things find a place outside" % free)
	var cash: float = w.fin.cash
	t.ok(Campus.build(w, c) == "" and w.fin.cash < cash and w.campus.style.wall == "brick", "the work is ordered")
	t.ok(Style.beauty(w) > 0.55, "now people look: %.2f" % Style.beauty(w))
	var again := Campus.bill(w, w.campus, w.campus.duplicate(true))
	t.ok(again.total == 0.0, "nothing is paid twice")
	w.co.stage = 0
	var d: Dictionary = w.campus.duplicate(true)
	Style.set_part(d, "sign", "roof")
	t.ok(Campus.build(w, d) != "", "a small company has no letters on its roof")
	w.co.stage = 3
	t.ok(Album.plan({"plan": Album.pack(w.campus)}).style.wall == "brick", "the album remembers the colour")
	t.days(w, 40, true)
	t.ok(World.validate(w) == "" and w.awards.has("landmark"), "and the building is known")
	t.ok(Saves.write("look", w) == "" and Saves.read("look").w.campus.style == w.campus.style, "it is saved")

# ---------- 0.14 ----------

## Models that work in the company.
static func machines(t: Node) -> void:
	var w: Dictionary = AiTests.rich(t, 3)
	t.ok(Crew.models(w).is_empty() and Crew.share(w) == 0.0 and Crew.fear(w) == 0.0, "without a model nobody works but people")
	_sells(t, w)
	w.models[0].capability = 82.0
	for k in w.models[0].skills: w.models[0].skills[k] = 82.0
	var id := int(w.models[0].id)
	t.ok(Crew.assign(w, "support", id, 99) != "" and Crew.assign(w, "nothing", id, 1) != "", "there is only so much room")
	var before: float = Hosting.needs(w).need
	Infra.set_cloud(w, 400.0)
	World.tick(w)
	var plain: float = w.depts.support.out
	t.ok(Crew.assign(w, "support", id, 6) == "" and Crew.copies(w) == 6, "six copies start in support")
	World.tick(w)
	t.ok(w.depts.support.out > plain + 1.0, "the department does more: %.2f to %.2f" % [plain, w.depts.support.out])
	t.ok(Hosting.needs(w).need > before and Infra.split(w).by.has("crew"), "and they need computing")
	Infra.set_cloud(w, 0.0)
	var mine: Dictionary = w.infra.duplicate(true)
	w.infra.gpus = {}
	Crew.daily(w)
	t.ok(w.crew.teams[0].got < 1.0 and Crew.work(w, "support") < Crew.each(w, w.crew.teams[0]) * 6.0, "without it they wait")
	w.infra = mine
	Infra.set_cloud(w, 400.0)
	Crew.daily(w)
	# how closely people look
	var team: Dictionary = w.crew.teams[0]
	var seen := {}
	for k in Crew.CARE:
		Crew.set_care(w, "support", k)
		seen[k] = [Crew.each(w, team), Crew.risk(w, team)]
	t.ok(seen.free[0] > seen.checked[0] and seen.checked[0] > seen.strict[0] and seen.free[1] > seen.checked[1] and seen.checked[1] > seen.strict[1], "freedom is fast and risky: %s" % [seen])
	# every department has its own mistakes, and each of them does some harm
	for d in Crew.JOBS:
		w.depts[d].open = true
		w.staff[1].dept = d
		w.crew.teams = []
		t.ok(Crew.assign(w, d, id, 2) == "", d + " takes them")
		var sum := func() -> float: return w.fin.cash / 1e4 + w.staff.reduce(func(a, e): return a + e.morale, 0.0) + Products.live(w).reduce(func(a, p): return a + p.satisfaction, 0.0) * 5.0 + w.social.mood * 5.0 + w.datasets.reduce(func(a, x): return a + x.labels, 0.0) * 5.0 + w.rnd.progress.values().reduce(func(a, x): return a + x, 0.0)
		if w.rnd.active == "":
			w.rnd.active = C.TOPICS.keys().filter(func(k): return Rnd.available(w, k))[0]
		w.rnd.progress[w.rnd.active] = 500.0
		w.social.mood = 60.0
		for x in w.datasets: x.labels = 50.0
		var was: float = sum.call()
		for i in 6: Crew.slip(w, w.crew.teams[0])
		t.ok(sum.call() < was - 0.05, "a mistake in %s costs something" % d)
	# a promise is worth something, as long as it is kept
	w.crew.teams = []
	Crew.assign(w, "software", id, 10)
	World.tick(w)
	var fear := Crew.fear(w)
	t.ok(fear > 0.0 and Crew.promise(w, true) == "" and Crew.fear(w) < fear, "a promise calms people: %.2f to %.2f" % [fear, Crew.fear(w)])
	var rep: float = w.co.reputation
	Staff.fire(w, int(w.staff[-1].id))
	t.ok(not w.crew.word and w.co.reputation < rep and Crew.promise(w, true) != "", "dismissing somebody breaks it for a year")
	w.models[0].retired = true
	Crew.daily(w)
	t.ok(w.crew.teams.is_empty(), "a retired model works nowhere")
	t.ok(World.validate(w) == "", World.validate(w))

## An evening the player decides.
static func spotlight(t: Node) -> void:
	var sums := {"safe": 0.0, "brave": 0.0}
	for how in sums:
		for seed_ in 14:
			var w: Dictionary = AiTests.rich(t, 3, 100 + seed_)
			_sells(t, w)
			w.co.reputation = 60.0
			var p: Dictionary = Products.live(w)[0]
			t.ok(Promo.plan(w, int(p.id), "hall", "honest", int(w.staff[0].id), 7, true) == "", "an evening is planned") if seed_ == 0 else Promo.plan(w, int(p.id), "hall", "honest", int(w.staff[0].id), 7, true)
			w.promo.show.work_done = w.promo.show.work
			for i in 7: World.tick(w)
			if seed_ == 0:
				t.ok(not w.promo.stage.is_empty() and w.promo.show.is_empty() and w.promo.shows.is_empty(), "on the evening the curtain waits for the player")
				t.ok(Promo.play(w, "nonsense") != "", "only what is offered")
			var steps := 0
			while w.promo.stage and steps < 9:
				var all := Promo.ways(w)
				var best := Promo.safe(w)
				if how == "brave" and Promo.act_id(w) != "claim":
					for k in all:
						if all[k].why == "" and all[k].chance > maxf(0.62, all[best].chance): best = k
				var err := Promo.play(w, best)
				if err != "": t.ok(false, err)
				steps += 1
			if seed_ == 0:
				t.ok(steps == Promo.ORDER.size() and w.promo.stage.is_empty() and w.promo.shows.size() == 1 and int(w.promo.told) == 1, "five moments, then the evening is over")
			sums[how] += w.promo.shows[0].points / 14.0
	t.ok(sums.brave > sums.safe - 2.0 and sums.safe > 30.0, "courage with good odds pays: %.0f against %.0f points" % [sums.brave, sums.safe])
	# whoever doesn't come leaves it to the team
	var w: Dictionary = AiTests.rich(t, 3)
	_sells(t, w)
	var p: Dictionary = Products.live(w)[0]
	Promo.plan(w, int(p.id), "office", "modest", int(w.staff[0].id), 7, true)
	t.days(w, 14, true)
	t.ok(w.promo.stage.is_empty() and w.promo.shows.size() == 1, "after some days the team does it alone")
	for a in Promo.ACTS:
		for k in Promo.ACTS[a].ways:
			t.ok(Promo.ACTS[a].ways[k].has("sure") or Promo.ACTS[a].ways[k].has("bad"), "%s %s can end in some way" % [a, k])
	# the product is gone before the evening
	p["shown"] = -999
	Promo.plan(w, int(p.id), "office", "modest", int(w.staff[0].id), 7, true)
	Products.retire(w, int(p.id))
	t.days(w, 12, true)
	t.ok(World.validate(w) == "", World.validate(w))

## A model for everybody.
static func openness(t: Node) -> void:
	var w: Dictionary = AiTests.rich(t, 3)
	_sells(t, w)
	var m: Dictionary = w.models[0]
	m.capability = Market.best_rival_capability(w) + 4.0
	var apply := Commons.pull(w)
	var lucky: Dictionary = w.duplicate(true)
	var rep: float = w.co.reputation
	t.ok(Commons.give(w, int(m.id), "free") == "" and Commons.give(w, int(m.id), "free") != "", "a model is given away once")
	t.ok(w.co.reputation > rep, "the world is impressed")
	var p: Dictionary = Products.live(w)[0]
	for i in 500:
		w.day = int(w.day) + 1
		Commons.daily(w)
	t.ok(Commons.stars(w) > 500.0 and Commons.help(w) > 0.0 and Commons.help(w) < 0.1 and Commons.pull(w) > apply, "%d stars, research +%.1f%%" % [int(Commons.stars(w)), Commons.help(w) * 100.0])
	t.ok(Commons.leak(w, p) < 1.0 and Commons.leak(w, p) > 0.75 and Commons.leak(lucky, p) == 1.0, "and some customers run it at home: %.2f" % Commons.leak(w, p))
	var gain := {}
	for l in Commons.LICENCES:
		var x: Dictionary = lucky.duplicate(true)
		Commons.give(x, int(m.id), l)
		for r in x.rivals: r.progress = 0.0
		for i in 6: Commons.monthly(x)
		gain[l] = x.rivals.reduce(func(a, r): return a + r.progress, 0.0)
	t.ok(gain.free > gain.people and gain.people > gain.science and gain.science > 0.0, "rivals read along, depending on the licence: %s" % [gain])
	w.commons.given[0].stars = 90000.0
	for i in 60: Commons.monthly(w)
	t.ok(w.commons.gifts.size() > 5 and m.get("slim", 0.0) <= 0.2001, "strangers help, within reason")
	m["murky"] = 0.4
	w.commons.given = []
	t.ok(Commons.why_not(w, int(m.id)) != "", "nothing with unclear rights is given away")
	t.days(w, 60, true)
	t.ok(World.validate(w) == "", World.validate(w))

## The museum shows what is true, and people come.
static func exhibits(t: Node) -> void:
	var w: Dictionary = AiTests.rich(t, 3)
	w.awards = {}
	t.ok(not Museum.open(w) and Museum.visitors(w) == 0.0 and Museum.missing(w, "m_model") != "", "no room, no museum")
	_sells(t, w)
	var c: Dictionary = w.campus
	var b := Campus.bounds(c)
	var why := "no place"
	for z in range(b.position.y + 1, b.end.y - 9):
		for x in range(b.position.x + 1, b.end.x - 12):
			if why != "": why = Campus.stamp(c, Build.BLUEPRINTS.museum, x, z, 0)
	t.ok(why == "", "the finished museum fits: " + why)
	Campus.settle(w)
	t.ok(int(c.fx.shows.get("m_model", 0)) == 1 and int(c.fx.shows.get("m_photos", 0)) == 2 and c.fx.show_m2 >= 80.0, "everything in it counts: %s" % [c.fx.shows])
	var with := Museum.score(w)
	t.ok(with > 10.0 and Museum.missing(w, "m_robot") != "" and Campus.offered(w, Build.ITEMS.m_robot) != "", "but a robot nobody built can't be shown")
	c.fx.shows["m_first"] = 5
	t.ok(Museum.score(w) < with + 12.0, "five of the same are hardly more than one")
	c.fx.shows["m_first"] = 1
	var free := Museum.visitors(w)
	Museum.set_price(w, 12)
	t.ok(free > 20.0 and Museum.visitors(w) < free * 0.6, "a ticket keeps some away: %d to %d" % [int(free), int(Museum.visitors(w))])
	t.ok(Museum.set_price(w, 3) != "", "there are four prices")
	var cash: float = w.fin.cash
	for i in 12: Museum.monthly(w)
	t.ok(w.museum.total > 50.0 and w.museum.earned > 0.0 and w.fin.cash != cash and Museum.pride(w) > 0.0, "%d visitors in a year" % int(w.museum.total))
	t.days(w, 40, true)
	t.ok(World.validate(w) == "", World.validate(w))
	for k in Museum.THINGS:
		t.ok(Build.ITEMS.has(k) and Build.ITEMS[k].show == k and Kit.item(k, 0).get_surface_count() > 0, k + " can be bought and seen")
	t.ok(Kit.item("mind", 0).get_surface_count() > 0, "the workplace of a machine has a shape")

## Money that comes back as something else.
static func donations(t: Node) -> void:
	var w: Dictionary = AiTests.rich(t, 3)
	t.ok(Fund.donate(w, 1000.0) != "" and Fund.found(w, "  ") != "" and Fund.found(w, "Ada Vakfı") == "" and Fund.found(w, "B") != "", "first it has to exist, with a name")
	var c := Fund.cost(w, "forest")
	var rep: float = w.co.reputation
	Fund.set_aim(w, "forest")
	t.ok(Fund.donate(w, c * 1.2) == "" and Fund.count(w, "forest") == 1 and Fund.cost(w, "forest") > c * 1.5, "a forest grows, and the next one is larger")
	t.ok(w.co.reputation > rep, "people like it")
	for k in Fund.WORKS:
		Fund.set_aim(w, k)
		w.fin.cash += 1e8
		w.fin.paid_in += 1e8
		Fund.donate(w, Fund.cost(w, k) * 1.05)
	t.ok(Fund.WORKS.keys().all(func(k): return Fund.count(w, k) >= 1) and w.awards.has("good_neighbour"), "one of everything")
	t.ok(Fund.minds(w) > 0.0 and Fund.applicants(w) > 0.0 and Fund.reach(w) > 1.0 and Fund.reach(w) < 1.06, "each does something, and not too much")
	for i in 30: w.fund.done.append({"kind": "library", "day": 0})
	t.ok(Fund.minds(w) < 0.04, "thirty libraries are not thirty times as good")
	Fund.set_gift(w, 3000.0)
	var given: float = w.fund.given
	t.days(w, 60, true)
	t.ok(w.fund.given > given + 5000.0 and World.validate(w) == "", "it gets its share every day: " + World.validate(w))
	w.fin.cash = 100.0
	given = w.fund.given
	Fund.daily(w)
	t.ok(w.fund.given == given, "but the company comes first")
	var here := Town.sites(w, w.campus)
	var b := Campus.bounds(w.campus)
	t.ok(here.size() == 5 and here.all(func(x): return x[1] + x[2] / 2.0 < b.position.x or x[1] - x[2] / 2.0 > b.end.x), "they stand beside our land, not on it")

## How people get here.
static func commute(t: Node) -> void:
	var w: Dictionary = AiTests.rich(t, 3)
	var few := Ways.minutes(w)
	for i in 200: w.staff.append(w.staff[1])
	t.ok(Ways.minutes(w) > few + 4.0 and Ways.morale(w) < 0.0, "a large company has a long way: %.0f to %.0f minutes" % [few, Ways.minutes(w)])
	w.staff = w.staff.slice(0, w.staff.size() - 200)
	t.ok(absf(Ways.morale(w)) < 1.0, "a small one hardly notices: %.2f" % Ways.morale(w))
	var a := Ways.minutes(w)
	t.ok(Ways.set_bus(w, 1) == "" and Ways.minutes(w) < a - 4.0 and Ways.month_cost(w) > 0.0, "the bus helps, and costs")
	w.nation.favor = 20.0
	t.ok(Ways.ask_metro(w) != "", "a city that doesn't trust us doesn't dig")
	w.nation.favor = 70.0
	t.ok(Ways.ask_metro(w) == "" and Ways.ask_metro(w) != "" and w.ways.metro == "work", "it digs once")
	w.day = int(w.ways.ready)
	Ways.daily(w)
	t.ok(w.ways.metro == "open" and Ways.minutes(w) < a - 15.0 and Ways.pull(w) > 0.0, "%.0f minutes with a station at the door" % Ways.minutes(w))
	var s := Ways.parts_speed(w)
	t.ok(Ways.set_drones(w, true) == "" and Ways.parts_speed(w) > s, "parts come through the air")
	var cash: float = w.fin.cash
	Ways.daily(w)
	t.ok(w.fin.cash < cash, "all of it is paid for")
	t.days(w, 40, true)
	t.ok(World.validate(w) == "", World.validate(w))

## The figures of all years.
static func almanac(t: Node) -> void:
	var w: Dictionary = AiTests.rich(t, 3)
	_sells(t, w)
	var had: int = w.chronicle.rows.size()
	t.days(w, 200, true)
	var n: int = w.chronicle.rows.size()
	t.ok(n - had >= 6 and n - had <= 7, "a row a month: %d in 200 days" % (n - had))
	for k in Chronicle.FACTS:
		var s := Chronicle.series(w, k)
		t.ok(s.size() == n and s.all(func(p): return is_finite(p[1])), k + " is written down")
	t.ok(Chronicle.series(w, "cash", int(w.day) - 70).size() < n, "a shorter time shows fewer")
	t.near(Chronicle.series(w, "cash")[-1][1], w.fin.history[-1].cash, "and it is the same as in the books", 1.0)
	for r in w.rivals:
		if r.alive: t.ok(Chronicle.rival_series(w, r.id, "cap").size() >= n - 1 and Chronicle.rival_series(w, r.id, "cash").is_empty(), r.name + " has its line")
	t.ok(Chronicle.records(w).size() >= 5, "there are days to remember")
	# an older game remembers what it knew
	w.erase("chronicle")
	w.version = 10
	for k in ["crew", "commons", "museum", "fund", "ways"]: w.erase(k)
	w = World.migrate(w)
	t.ok(w.chronicle.rows.size() == w.fin.history.size() and World.validate(w) == "", "an older game keeps its past: %d months" % w.chronicle.rows.size())
	t.ok(Chronicle.series(w, "customers").size() == w.fin.history.size() and Chronicle.series(w, "morale").is_empty(), "and doesn't invent what nobody wrote down")
