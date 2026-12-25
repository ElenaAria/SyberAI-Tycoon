class_name FreshTests
extends RefCounted
## Tests of version 0.15: visits to rivals, the character, the design of
## products, the paper, the founder's home, daughter companies, earthquakes
## and floods, the cupboard full of cables, and the globe.

const PARTS := ["tours", "faces", "designs", "press", "dwelling", "kin", "tremor", "tangles", "earth", "smooth", "shared", "bar", "shapes", "road", "rich_life"]

static func tours(t: Node) -> void:
	var w: Dictionary = AiTests.rich(t, 3)
	var r: Dictionary = w.rivals[0]
	var before: String = JSON.stringify(w.duplicate(true)).md5_text()
	var year := Era.year
	for x in w.rivals:
		var g := Visits.house(w, x)
		t.ok(Campus.trouble_ways(g.campus).is_empty() and g.staff.size() > 1, "%s: %d people, size %d, every room can be reached" % [x.name, g.staff.size(), Visits.size_of(x)])
	t.ok(JSON.stringify(w.duplicate(true)).md5_text() == before and Era.year == year, "looking at their buildings changes nothing here")
	var cash: float = w.fin.cash
	t.ok(Visits.look(w, "lab") != "", "nobody looks around without an invitation")
	t.ok(Visits.begin(w, r.id) == "" and w.fin.cash < cash and Visits.begin(w, w.rivals[1].id) != "", "one visit at a time")
	t.ok(Visits.look(w, "lab") == "" and Visits.look(w, "lab") != "" and Guard.of(w).known[r.id].progress >= 0.0, "a look tells something, once")
	t.ok(Guard.of(w).known[r.id].cash < 0.0, "what nobody saw stays unknown")
	var nerve: float = w.visits.now.nerve
	t.ok(Visits.praise(w) == "" and w.visits.now.nerve < nerve and Visits.praise(w) != "", "praise helps once")
	for k in Visits.LOOKS: Visits.look(w, k)
	t.ok(w.visits.now.out and Visits.look(w, "hall") != "", "who asks too much is shown the door")
	var trust := Pacts.trust(w, r.id)
	Visits.leave(w)
	t.ok(w.visits.now.is_empty() and Pacts.trust(w, r.id) < trust and Visits.why_not(w, r.id) != "", "they remember it, and want some rest")
	var polite: Dictionary = w.rivals[2]
	var had := Pacts.trust(w, polite.id)
	Visits.begin(w, polite.id)
	Visits.look(w, "hall")
	Visits.leave(w)
	t.ok(Pacts.trust(w, polite.id) > had and not w.visits.back.is_empty(), "a polite guest is asked for an invitation")
	var won := 0
	for i in 60:
		w.visits.last = {}
		w.visits.now = {}
		Visits.begin(w, w.rivals[1].id)
		var n: int = w.candidates.size()
		for k in 5: Visits.talk(w, Visits.house(w, w.rivals[1]).staff[k + 2])
		won += w.candidates.size() - n
		if w.candidates.size() > 30: w.candidates.clear()
	t.ok(won > 8 and won < 60, "now and then somebody wants to change sides: %d of 60 visits" % won)
	w.visits.now = {"rival": r.id, "nerve": 3.0, "limit": 90.0, "seen": [], "praised": false, "met": [], "out": false, "found": []}
	World.tick(w)
	t.ok(w.visits.now.is_empty(), "a visit that was never finished ends by itself")
	t.ok(World.validate(w) == "", "all of it is valid: " + World.validate(w))

static func faces(t: Node) -> void:
	var w: Dictionary = AiTests.rich(t, 2)
	NextTests._sells(t, w)
	var seg: String = Products.live(w)[0].segment
	t.ok(Persona.pull(w, seg) == 1.0, "without a character nothing changes")
	var d := {"name": "Sybi", "shape": "cat", "eyes": "big", "mouth": "smile", "extra": "antenna", "color": "8d79d6", "light": "eaf4ff", "temper": "calm", "pitch": 0.4}
	t.ok(Persona.adopt(w, d.merged({"name": ""}, true)) != "" and Persona.adopt(w, d.merged({"shape": "horse"}, true)) != "", "it needs a name and a shape that exists")
	t.ok(Persona.adopt(w, d) == "" and Persona.adopt(w, d) != "", "the first face, and no second one tomorrow")
	for i in 80:
		w.day += 7
		Persona.weekly(w)
	t.ok(w.persona.love > 35.0, "people grow fond of it: %.0f" % w.persona.love)
	var most := 0.0
	var least := 9.0
	for k in Persona.TEMPERS:
		w.persona.temper = k
		for s in C.SEGMENTS:
			most = maxf(most, Persona.pull(w, s))
			least = minf(least, Persona.pull(w, s))
	t.ok(most > 1.02 and most < 1.11 and least < 1.0 and least > 0.92, "its temper matters a little: %.3f to %.3f" % [least, most])
	w.persona.temper = "calm"
	w.persona.love = 80.0
	Persona.adopt(w, d.merged({"color": "e8743b"}, true))
	var coat: float = w.persona.love
	w.day += 61
	Persona.adopt(w, d.merged({"temper": "cheeky"}, true))
	t.ok(coat > 65.0 and coat < 80.0 and w.persona.love < coat * 0.7, "a new coat costs a little, a new temper a lot: %.0f, %.0f" % [coat, w.persona.love])
	t.ok(Persona.sell_toys(w) != "", "nobody buys toys of a stranger")
	w.persona.love = 75.0
	var before: float = w.fin.cash
	t.ok(Persona.sell_toys(w) == "" and w.fin.cash < before and Persona.toy_income(w) > 0.0, "toys of a friend sell: %s a month" % T.money(Persona.toy_income(w)))
	for shape in Mask.SHAPES:
		for extra in Mask.EXTRAS:
			var m := Mold.new()
			Mask.figure(m, d.merged({"shape": shape, "extra": extra}, true), Vector3.ZERO)
			if m.mesh(Mats.all()).get_surface_count() == 0: t.ok(false, "no figure for %s with %s" % [shape, extra])
	t.ok(Synth.voice(0.5, "warm", 12).size() > 1000, "and it has a voice")
	t.ok(World.validate(w) == "", World.validate(w))

static func designs(t: Node) -> void:
	var w: Dictionary = AiTests.rich(t, 2)
	NextTests._sells(t, w)
	var p: Dictionary = Products.live(w)[0]
	t.ok(Facade.pull(w, p) == 1.0, "a product nobody designed looks like the others")
	var good := Facade.proposal(w, p)
	good.merge({"a": "2a2f3a", "b": "ffffff"}, true)
	var bad := {"glyph": "arm" if p.segment != "robotics" else "heart", "page": "steps" if not p.segment in Facade.PAGES.steps.fits else "gallery", "style": "pixel", "a": "f2b632", "b": "f4f6f8"}
	var g: float = Facade.judge(w, p, good).total
	var b: float = Facade.judge(w, p, bad).total
	t.ok(g > 0.72 and b < 0.45, "taste can be judged: %.2f and %.2f" % [g, b])
	t.ok(Facade.use(w, int(p.id), good) == "" and Facade.pull(w, p) > 1.02 and Facade.pull(w, p) <= 1.071, "a good design brings customers: %.3f" % Facade.pull(w, p))
	t.ok(Facade.use(w, int(p.id), bad) != "", "not again next week")
	t.ok(Facade.use(w, int(p.id), good.merged({"glyph": "face"}, true)) != "", "a face needs somebody whose face it is")
	w.day += Facade.WAIT + 1
	t.ok(Facade.use(w, int(p.id), bad) == "" and Facade.pull(w, p) < 1.0, "a bad one sends them away: %.3f" % Facade.pull(w, p))
	p.look = good.merged({"day": 0, "score": g}, true)
	var now := Era.year
	Era.year = now + 12.0
	Facade.monthly(w)
	Era.year = now
	t.ok(p.look.score < g - 0.05, "and tastes change: %.2f" % p.look.score)

static func press(t: Node) -> void:
	var w: Dictionary = AiTests.rich(t, 2)
	NextTests._sells(t, w)
	w.gazette = Gazette.fresh()
	Gazette.weekly(w)
	t.ok(w.gazette.issues.is_empty(), "the first week, the paper only looks")
	w.co.stage = int(w.co.stage) + 1
	w.fin.cash = -5.0
	Gazette.weekly(w)
	var ids: Array = w.gazette.issues[0].pages.map(func(p): return p.id)
	t.ok("broke" in ids.slice(0, 2) and "stage" in ids.slice(0, 2), "what happened is on the front page: " + str(ids))
	t.ok(Gazette.answer(w, "nonsense") != "" and Gazette.answer(w, "explain") == "" and Gazette.answer(w, "explain") != "", "one letter to the editor a week")
	w.fin.cash = 4e6
	T.use("tr")
	var seen := {}
	for i in 120:
		for d in 7: World.tick(w)
		if int(w.day) % 5 == 0: Bot.week(w)
		for p in w.gazette.issues[0].pages:
			seen[p.id] = int(seen.get(p.id, 0)) + 1
			for x in [Gazette.headline(p), Gazette.body(p)]:
				var s := T.t(x[0], x[1])
				if s == "" or s.contains("{"): t.ok(false, "an open sentence in the paper: %s" % s)
	T.use("en")
	t.ok(w.gazette.issues.size() == Gazette.KEEP and seen.size() >= 12, "%d kinds of stories in two years" % seen.size())
	t.ok(w.gazette.issues.all(func(i): return i.pages.size() >= 3 and Gazette.CARTOONS.has(i.cartoon) and i.letters.size() == 2), "every issue is full")
	var twice := 0
	for i in w.gazette.issues.size() - 1:
		if w.gazette.issues[i].pages[0].id == w.gazette.issues[i + 1].pages[0].id: twice += 1
	t.ok(twice < 9, "the front page rarely repeats itself: %d times" % twice)
	for k in Gazette.STORIES:
		for h in Gazette.STORIES[k].heads: if h == "": t.ok(false, "a story without a headline: " + k)

static func dwelling(t: Node) -> void:
	var w: Dictionary = AiTests.rich(t, 2)
	t.ok(Abode.rest(w) == 0.0, "the rented room gives nothing and takes nothing")
	for k in Abode.HOMES.size():
		var c := Abode.shell(k)
		var j := Abode.judge(c)
		t.ok(Campus.trouble_ways(c).is_empty() and (k == 0 or j.missing.is_empty()), "%s: cosy %.0f, every room can be reached" % [Abode.HOMES[k].name, j.cosy])
	t.ok(Abode.move(w, 3) != "", "a villa needs money")
	var cash: float = w.fin.cash
	w.abode.purse = 5e6
	t.ok(Abode.move(w, 2) == "" and w.fin.cash == cash and w.abode.purse < 5e6 and Abode.rest(w) > 5.0, "a house is paid from the own purse, and helps: +%.1f" % Abode.rest(w))
	var c: Dictionary = w.abode.plan.duplicate(true)
	t.ok(Campus.place(c, "rack", 10, 10, 0, 99, {}, 0) != "" and Campus.add_room(c, "server", 2, 2, 4, 4, 99) != "", "no racks in the living room")
	t.ok(Campus.add_room(w.campus.duplicate(true), "sleep", 1, 1, 4, 4, 99) != "", "and no bedroom in the office")
	t.ok(Campus.add_room(c, "living", 8, 8, 5, 5, 99, 2) != "", "this house has two floors")
	var spot := false
	for q in c.rooms:
		if q.kind == "living" and not spot:
			for cell in q.cells:
				if Campus.place(c, "piano", cell.x, cell.z, 0, 99, {}, cell.y) == "":
					spot = true
					break
	var purse: float = w.abode.purse
	t.ok(spot and Abode.build(w, c) == "" and is_equal_approx(w.abode.purse, purse - Build.ITEMS.piano.price) and w.fin.cash == cash, "a piano for the evening")
	t.ok(Abode.cosy(w) > 60.0 and Centre.plan(w, Abode.HERE).items.any(func(i): return i.kind == "piano"), "it stands there: cosy %.0f" % Abode.cosy(w))
	w.abode.paid = -999
	var sum := Abode.most_bonus(w)
	t.ok(Abode.bonus(w, sum * 2.0) != "" and Abode.bonus(w, sum) == "" and Abode.bonus(w, sum) != "", "a bonus of %s, once" % T.money(sum))
	var glad := 0
	for i in 40:
		w.abode.guests = -999
		w.abode.purse = 1e5
		var e: float = w.founder.energy
		if Abode.invite(w, "friends") == "" and w.founder.energy > e: glad += 1
		w.founder.energy = 50.0
	t.ok(glad > 28, "friends come gladly to a nice home: %d of 40" % glad)
	for who in Abode.GUESTS:
		w.abode.guests = -999
		t.ok(Abode.invite(w, who) == "", "dinner with " + who)
	for i in 300:
		w.day += 7
		Abode.weekly(w)
	t.ok(w.abode.log.size() == 14 and int(w.abode.nights) > 20, "%d evenings worth telling" % int(w.abode.nights))
	var a: Dictionary = AiTests.rich(t, 2)
	var b: Dictionary = a.duplicate(true)
	b.abode.purse = 9e6
	Abode.move(b, 3)
	for i in 500:
		a.day += 1
		b.day += 1
		Founder.daily(a)
		Founder.daily(b)
	t.ok(b.founder.energy > a.founder.energy + 6.0, "whoever sleeps well works well: %.0f against %.0f" % [b.founder.energy, a.founder.energy])
	t.ok(World.validate(w) == "", World.validate(w))

static func kin(t: Node) -> void:
	var w: Dictionary = AiTests.rich(t, 3)
	w.fin.cash += 5e8
	w.fin.paid_in += 5e8
	var small: Dictionary = t.fresh()
	t.ok(Daughters.found(small, "games", "Tiny", 0, 0) != "", "a garage has no daughters")
	t.ok(Daughters.found(w, "games", "", 0, 0) != "" and Daughters.found(w, "nonsense", "A", 0, 0) != "", "it needs a name and a trade")
	var value := Invest.value(w)
	for k in ["games", "farm", "school"]:
		t.ok(Daughters.found(w, k, k.capitalize(), 1, 0) == "", "%s is founded" % k)
	t.ok(Daughters.found(w, "film", "Four", 1, 0) != "" and w.awards.has("clan"), "three at this stage")
	t.ok(Invest.value(w) > value * 0.9, "they count for the value of the company")
	var given: float = w.daughters.given
	for i in 60:
		w.day += 30
		Daughters.monthly(w)
		for d in w.daughters.list:
			if d.ask: Daughters.answer(w, int(d.id), i % 2 == 0)
	t.ok(w.daughters.list.all(func(d): return d.history.size() == 60 and d.sales > 0.0), "five years later: " + ", ".join(w.daughters.list.map(func(d): return "%s %s" % [d.name, T.money(d.sales)])))
	var d: Dictionary = w.daughters.list[0]
	var cash: float = w.fin.cash
	d.cash = d.cost * 5.0
	t.ok(Daughters.share(w, int(d.id)) == "" and w.fin.cash > cash, "a share of the profit arrives")
	t.ok(Daughters.set_goal(w, int(d.id), "earn") == "" and Daughters.new_boss(w, int(d.id), 1) == "", "a new direction, and a new director")
	d.cash = -1e9
	for i in 6: Daughters.monthly(w)
	t.ok(Daughters.find(w, int(d.id)).is_empty() and w.daughters.past[0].how == "broke", "without money it ends")
	cash = w.fin.cash
	var x: Dictionary = w.daughters.list[0]
	t.ok(Daughters.sell(w, int(x.id)) == "" and w.fin.cash > cash and w.daughters.list.size() == 1, "one is sold")
	t.ok(Daughters.close(w, int(w.daughters.list[0].id)) == "" and w.daughters.list.is_empty(), "one is closed")
	t.ok(World.validate(w) == "", World.validate(w))
	# is it a gold mine?
	var won := []
	for s in 12:
		var q: Dictionary = AiTests.rich(t, 3)
		q.rng = 1000 + s * 77
		q.fin.cash += 5e8
		q.fin.paid_in += 5e8
		Daughters.found(q, ["games", "farm", "health", "home", "film", "school"][s % 6], "Test", 1, s % 3)
		for i in 60:
			q.day += 30
			Daughters.monthly(q)
		var back: float = q.daughters.paid + Daughters.worth(q)
		won.append(back / q.daughters.given)
	won.sort()
	t.ok(won[6] > 0.9 and won[6] < 3.2 and won[0] < 1.8, "after five years, %.1f to %.1f times the money, in the middle %.1f" % [won[0], won[-1], won[6]])

static func tremor(t: Node) -> void:
	var w: Dictionary = AiTests.rich(t, 3)
	for i in 6: Campus.add_racks(w, 4)
	Campus.settle(w)
	var weak: Dictionary = w.duplicate(true)
	var strong: Dictionary = w.duplicate(true)
	strong.fin.cash += 1e8
	while Nature.improve(strong, "steel") == "": pass
	while Nature.improve(strong, "wall") == "": pass
	t.ok(int(strong.nature.steel) == 3 and int(strong.nature.wall) == 2 and Nature.premium(strong) < Nature.premium(weak), "a strong building costs less to insure")
	Nature.drill(strong)
	Nature.insure(weak, true)
	var a := Nature.strike(weak, "quake", 0.8)
	var b := Nature.strike(strong, "quake", 0.8)
	t.ok(a.machines > b.machines * 2 and a.cost > b.cost * 3.0, "steel helps: %d machines and %s against %d and %s" % [a.machines, T.money(a.cost), b.machines, T.money(b.cost)])
	var cash: float = weak.fin.cash
	for i in 25:
		weak.day += 1
		Nature.daily(weak)
	t.ok(is_equal_approx(weak.fin.cash - cash, roundf(a.cost * 0.85)), "the insurance pays")
	var c := Nature.strike(w.duplicate(true), "flood", 0.8)
	var d := Nature.strike(strong, "flood", 0.8)
	t.ok(c.machines > d.machines and Nature.depth(strong) > 0.0, "a wall keeps the water out: %d against %d" % [c.machines, d.machines])
	for i in 40:
		strong.day += 1
		Nature.daily(strong)
	t.ok(Nature.depth(strong) == 0.0 and strong.nature.flood.is_empty(), "and one day it is gone")
	var up: Dictionary = w.duplicate(true)
	for i in up.campus.items:
		if Ops.PIECES.has(i.kind): i.floor = 1
	t.ok(Nature.strike(up, "flood", 0.9).machines == 0, "machines upstairs stay dry")
	# how often, and only where it may happen
	var n := {"quake": 0, "flood": 0}
	var q: Dictionary = t.fresh()
	q.co.region = "pacific"
	for i in 365 * 200:
		q.day += 1
		var had: int = q.nature.log.size()
		Nature.daily(q)
		if q.nature.log.size() != had or q.nature.log and int(q.nature.log[0].day) == int(q.day):
			n[q.nature.log[0].kind] += 1
	t.ok(n.quake >= 8 and n.quake <= 34 and n.flood >= 3 and n.flood <= 24, "in 200 years: %d earthquakes, %d floods" % [n.quake, n.flood])
	q.cfg.events = 0.0
	q.nature.log = []
	for i in 365 * 60:
		q.day += 1
		Nature.daily(q)
	t.ok(q.nature.log.is_empty(), "whoever wants a quiet world has one")
	var r: Dictionary = AiTests.rich(t, 2)
	r.nature.warn = {"day": int(r.day) + 3, "force": 0.9, "how": "", "told": 0}
	t.ok(Nature.decide(r, "carry") == "" and Nature.decide(r, "bags") != "", "one decision")
	for i in 3:
		r.day += 1
		Nature.daily(r)
	t.ok(r.nature.log.size() == 1 and r.nature.log[0].force < 0.5, "carrying helps: force %.2f instead of 0.90" % r.nature.log[0].force)
	t.ok(World.validate(r) == "", World.validate(r))

static func tangles(t: Node) -> void:
	var bad := 0
	var easy := 0
	for s in 600:
		var p := Cables.tangle(s)
		if p.to.size() != 3: bad += 1
		if Cables.solved(p): easy += 1
		if not _solve(p): bad += 1
	t.ok(bad == 0 and easy == 0, "600 tangles, all of them can be solved, none is solved already")
	t.ok(str(Cables.tangle(7)) == str(Cables.tangle(7)), "the same fault is always the same tangle")
	var w: Dictionary = AiTests.rich(t, 2)
	NextTests._sells(t, w)
	if w.deployments.is_empty(): Hosting.deploy(w, int(w.models[-1].id))
	Hosting._fail(w, w.deployments[0])
	var o: Dictionary = w.outages[-1]
	var e: float = w.founder.energy
	t.ok(Cables.mend_service(w, int(o.id)) == "" and o.state == "solved" and w.founder.energy < e and Cables.mend_service(w, int(o.id)) != "", "an outage ends by hand")
	Campus.add_racks(w, 4)
	Campus.settle(w)
	var rack: Array = w.campus.items.filter(func(i): return i.kind in ["rack", "locker"])
	var j := Ops.fail(w, 0, rack[0])
	t.ok(not j.is_empty() and Cables.mend_machine(w, int(j.id)) == "" and Ops.of(w).jobs.is_empty() and not rack[0].get("off", false), "so does a broken machine")
	w.founder.energy = 5.0
	t.ok(Cables.why_not(w) != "", "but not with one eye closed")

static var answer := [] # how the pieces stand when it is solved

## Turns pieces until every machine has power: a search that only looks at pieces the power reaches.
static func _solve(p: Dictionary) -> bool:
	var fixed := {}
	return _go(p, p.from, fixed, 0)

static func _go(p: Dictionary, _at: int, _fixed: Dictionary, _deep: int) -> bool:
	# the pieces were drawn as one connected net first, so the original turn of every piece is among its four:
	# grow the net again and compare what stays with what is there
	var q := p.duplicate(true)
	var masks: Array = p.cells
	var wide: int = p.w
	var high: int = p.h
	var can := func(self_: Callable, i: int, set_: Dictionary) -> bool:
		while i < masks.size() and masks[i] == 0: i += 1
		if i >= masks.size():
			q.cells = range(masks.size()).map(func(k): return set_.get(k, 0))
			answer = q.cells
			return Cables.solved(q)
		var m: int = masks[i]
		var tried := {}
		for k in 4:
			if not tried.has(m):
				tried[m] = true
				var ok := true
				for d in [Cables.N, Cables.W]: # those above and to the left are set already
					var to := Cables.step(i, d, wide, high)
					var there: bool = to >= 0 and set_.get(to, 0) & Cables.back(d) != 0
					if (m & d != 0) != there: ok = false
				for d in [Cables.E, Cables.S]:
					var to := Cables.step(i, d, wide, high)
					if m & d and (to < 0 or masks[to] == 0): ok = false
				if ok:
					set_[i] = m
					if self_.call(self_, i + 1, set_): return true
					set_.erase(i)
			m = Cables.turned(m)
		return false
	return can.call(can, 0, {})

static func earth(t: Node) -> void:
	var w: Dictionary = AiTests.rich(t, 3)
	NextTests._sells(t, w)
	var list := Globe.places(w)
	t.ok(list[0].id == "hq" and list.filter(func(p): return p.kind == "rival").size() == w.rivals.filter(func(r): return r.alive).size(), "%d places on the globe" % list.size())
	var ids := {}
	for p in list:
		ids[p.id] = true
		if absf(p.at.x) > 200.0 or absf(p.at.y) > 80.0: t.ok(false, "%s lies beside the world" % p.name)
	t.ok(ids.size() == list.size(), "every place has a name of its own")
	var sum := 0.0
	for n in Globe.customers(w).values(): sum += n
	t.ok(absf(sum - Products.customers(w)) < 1.0, "every customer lives somewhere")
	var land := Globe._land()
	t.ok(land.size() > 2500 and land.size() < 6000, "%d towns" % land.size())
	t.ok(Globe.spot(Vector2(0, 90)).distance_to(Vector3.UP) < 0.001 and Globe.spot(Vector2(90, 0)).distance_to(Vector3.RIGHT) < 0.001, "north is up and east is right")

## The running game does a day in small pieces and saves beside itself: nobody may notice.
static func smooth(t: Node) -> void:
	var a: Dictionary = AiTests.rich(t, 3)
	NextTests._sells(t, a)
	var b: Dictionary = a.duplicate(true)
	for i in 65: World.tick(a)
	Game.w = b
	Game.slot = "smooth"
	Game._today = []
	Game._next = 0
	var pieces := 0
	var left := 65
	while left > 0 or not Game._today.is_empty():
		if Game._today.is_empty():
			left -= 1
			Game._today = World.steps(b)
			Game._next = 0
		Game._go_on(1) # so short that every step is a piece of its own
		pieces += 1
	t.ok(t.diff(a, b) == "" and pieces > 65 * 30, "65 days in %d pieces are the same days: %s" % [pieces, t.diff(a, b)])
	Game._today = World.steps(b)
	Game._go_on(1)
	World.tick(a)
	t.ok(Game.save() == "" and Game._today.is_empty() and t.diff(a, Saves.read("smooth").w) == "", "a save in the middle of a day finishes the day first")
	var then: Dictionary = b.duplicate(true)
	Game._save_quietly()
	for i in 20: World.tick(b)
	Game._written(true)
	t.ok(t.diff(then, Saves.read("smooth").w) == "" and int(b.day) == int(then.day) + 20, "an automatic save keeps the day it began on, while the game goes on")
	Game.w = {}
	Game.slot = ""
	Game._today = []

## Work is shared without the player.
static func shared(t: Node) -> void:
	var small: Dictionary = t.fresh()
	Tasks.share_out(small)
	t.ok(not small.staff.any(func(e): return e.has("task")) or small.staff.size() >= 5, "in a garage everybody does everything")
	var w: Dictionary = AiTests.rich(t, 3)
	for r in ["scientist", "scientist", "scientist", "scientist", "scientist", "scientist", "ml_engineer", "ml_engineer", "ml_engineer", "developer", "developer", "developer", "developer"]:
		w.staff.append(Staff.make_person(w, r, 2))
	Staff.recount(w)
	for e in w.staff: e.erase("task")
	w.rnd.active = C.TOPICS.keys().filter(func(k): return Rnd.available(w, k))[0]
	Tasks.share_out(w)
	var busy: Array = w.staff.filter(func(e): return e.has("task"))
	t.ok(busy.size() > 0 and busy.size() < w.staff.size() / 2, "%d of %d people take something for themselves" % [busy.size(), w.staff.size()])
	t.ok(not w.staff[0].has("task"), "the founder leads")
	for d in w.depts:
		var all: Array = w.staff.filter(func(e): return e.dept == d and e.role != "ceo")
		var n: int = all.filter(func(e): return e.has("task")).size()
		if n > maxi(0, int(all.size() * Tasks.PART)): t.ok(false, "%s keeps too few people: %d of %d are away" % [d, n, all.size()])
	var again := busy.size()
	Tasks.share_out(w)
	t.ok(w.staff.filter(func(e): return e.has("task")).size() == again, "asking twice changes nothing")
	w.rnd.active = ""
	w.rnd.queue = []
	Tasks.morning(w)
	t.ok(not w.staff.any(func(e): return e.has("task") and e.task.kind == "research"), "what is done lets them go")

## Every page has its place in the bar, a picture, and a figure to show.
static func bar(t: Node) -> void:
	var w: Dictionary = AiTests.rich(t, 4)
	NextTests._sells(t, w)
	var ids := {}
	for g in App.NAV:
		t.ok(Menu.COLORS.has(g[0]) and Icons.SHAPES.has(Menu.ICONS[g[0]]) and g[1].size() <= 9, "%s: %d pages" % [g[0], g[1].size()])
		for it in g[1]:
			if ids.has(it[0]): t.ok(false, "%s stands there twice" % it[0])
			ids[it[0]] = true
			if not Icons.SHAPES.has(it[0]): t.ok(false, "no picture for %s" % it[0])
			if Menu.line(w, it[0]) == "" and it[0] != "campus": t.ok(false, "nothing to say about %s" % it[0])
			if Menu.group_of(it[0]) != g[0]: t.ok(false, "%s is lost" % it[0])
	t.ok(ids.size() >= 48, "%d pages" % ids.size())
	for k in App.INSIDE: if not ids.has(App.INSIDE[k]): t.ok(false, "%s belongs to nothing" % k)
	for k in ids: if not Menu.WORDS.has(k): t.ok(false, "no other words for %s" % k)
	var plain := Menu.calls(w)
	Hosting._fail(w, w.deployments[0]) if w.deployments else null
	w.nature.warn = {"day": int(w.day) + 3, "force": 0.5, "how": "", "told": 1}
	t.ok(Menu.calls(w).has("nature") and Menu.calls(w).size() > plain.size(), "what is urgent has a number")
	t.ok(Menu.find(w, "loan")[0][1] == "finance" and Menu.find(w, "zzzz").is_empty(), "the search finds pages by other words")

## Every model, person and tree is whole, and stays where it belongs.
static func shapes(t: Node) -> void:
	var whole := func(m: ArrayMesh, what: String) -> int:
		var n := 0
		for k in m.get_surface_count():
			var a := m.surface_get_arrays(k)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var u: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			for i in v.size():
				if not v[i].is_finite() or absf(u[i].length() - 1.0) > 0.03:
					t.ok(false, "%s: a broken corner" % what)
					return 0
			n += (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		if n == 0: t.ok(false, "%s is empty" % what)
		return n
	var sum := 0
	for k in Build.ITEMS:
		for look in Kit.looks(k):
			var m := Kit.item(k, look)
			sum += whole.call(m, k)
			if k in ["plant", "desk", "sofa", "armchair", "rack", "shelf", "cabinet", "lamp"]:
				var size := Vector2(Campus.size_of(k, 0)) / 2.0
				var b := m.get_aabb()
				if b.position.x < -size.x - 0.03 or b.end.x > size.x + 0.03 or b.position.z < -size.y - 0.03 or b.end.z > size.y + 0.13:
					t.ok(false, "%s is larger than its place: %s" % [k, b])
	t.ok(sum > 50000, "every piece of furniture has a shape: %d faces" % sum)
	var most := 0
	for cut in Kit.HAIR:
		for wide in [true, false]:
			for extra in 4:
				var m := Kit.person(cut, wide, extra)
				most = maxi(most, whole.call(m, "a person"))
				var limbs: PackedVector2Array = m.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
				for q in limbs:
					if q.x < 0.0 or q.x > 1.0 or q.y < 0.0 or q.y > 9.0:
						t.ok(false, "a limb that nobody has: %s" % q)
						break
	t.ok(most > 1500 and most < 12000, "people of %d faces" % most)
	for how in ["", "spring", "autumn", "winter", "snow", "sand"]:
		for k in 4: whole.call(Surroundings._tree_mesh(k, how), "a tree in " + how)
	var walls := {}
	for k in Style.WALLS:
		walls[roundi(Style.wall_color({"style": {"wall": k}}, "257de0").a * 20.0)] = true
	t.ok(walls.size() == Style.WALLS.size() and walls.keys().max() < 10, "every outer wall has a pattern of its own")
	for n in [3, 77, 1234]:
		var d := Look.of(n)
		t.ok(d == Look.of(n) and d.cut < Kit.HAIR and d.skin < Crowd.SKINS.size() and d.hair < Crowd.HAIRS.size(), "somebody always looks the same")
	var mine := {"skin": 2, "hair": 4, "cut": 1, "shirt": 3, "glasses": 2, "beard": 0}
	var seen := Look.of(Look.pack(mine))
	t.ok(mine.keys().all(func(k): return seen[k] == mine[k]), "whoever chose a face gets it")

## Ten minutes beside the road: nobody drives through anybody else.
static func road(t: Node) -> void:
	var w: Dictionary = AiTests.rich(t, 3)
	var cars := Traffic.new()
	var town := Town.new()
	t.add_child(cars)
	t.add_child(town)
	cars.show_land(w.campus)
	w["ways"] = Ways.fresh()
	w.ways.bus = 2
	town.show_all(w, w.campus, 0)
	var least := 99.0
	var far := 0.0
	var stops := 0
	var was := ""
	for i in 18000:
		if i % 2400 == 600: cars.deliver()
		var before: float = cars._cars[0].x
		cars.step(1.0 / 30.0, 1.0, 0.1)
		town.step(1.0 / 30.0, 1.0, 0.1, cars)
		far += absf(cars._cars[0].x - before) if absf(cars._cars[0].x - before) < 5.0 else 0.0
		var lane := cars._cars.filter(func(c): return c.way < 0.0).map(func(c): return [c.x, 2.2])
		if cars._lorry: lane.append([cars._lorry.x, 3.5])
		if town._bus: lane.append([town._bus.x, 5.2])
		lane.sort_custom(func(a, b): return a[0] < b[0])
		for k in range(1, lane.size()):
			least = minf(least, lane[k][0] - lane[k - 1][0] - lane[k][1] - lane[k - 1][1])
		if town._bus and town._bus.state != was:
			was = town._bus.state
			stops += 1 if was == "stand" else 0
	t.ok(least > 0.0, "at least %.1f m between any two" % least)
	t.ok(far > 1500.0 and stops >= 5, "and everybody gets on: %.0f m, %d stops of the bus" % [far, stops])
	cars.queue_free()
	town.queue_free()

## Six years with everything new switched on, and nothing breaks.
static func rich_life(t: Node) -> void:
	var w: Dictionary = AiTests.rich(t, 3)
	w.fin.cash += 2e8
	w.fin.paid_in += 2e8
	w.abode.purse = 5e6
	NextTests._sells(t, w)
	for i in 1500:
		World.tick(w)
		if int(w.day) % 7 == 1:
			Bot.expert(w)
			Bot.modern(w)
			Bot.week(w)
	t.ok(World.validate(w) == "" and w.co.over == "", "six busy years are valid: " + World.validate(w))
	var kinds := {}
	for n in w.news: kinds[n.kind] = true
	t.ok(w.gazette.issues.size() > 40 and w.daughters.list.size() + w.daughters.past.size() > 0 and w.persona.on and int(w.visits.n) > 0, "all of it was used: %d daughters, %d visits, home %d, love %.0f" % [w.daughters.list.size(), int(w.visits.n), int(w.abode.size), w.persona.love])
	Saves.write("fresh", w)
	var again: Dictionary = Saves.read("fresh").w
	var a := JSON.stringify(w)
	for i in 30: World.tick(again)
	for i in 30: World.tick(w)
	t.ok(a != "" and absf(again.fin.cash - w.fin.cash) < 1.0 and str(again.gazette.issues[0].pages) == str(w.gazette.issues[0].pages), "saved and loaded, it goes on the same way")
