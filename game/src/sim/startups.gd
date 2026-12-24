class_name Startups
extends RefCounted
## Small companies that can be bought. Each has something: people, half a
## research topic, customers or data. Rivals bid as well.

const STAGE := 1
const NAMES := ["Nar Labs", "Pine Vision", "Tilki AI", "Ember Works", "Lodos", "Quiet Loop", "Fig and Fox", "Marble Mind", "Kuzey Data", "Otterly", "Paper Moon AI", "Saffron", "Little Atlas", "Yosun", "Tin Robot", "Bluebird Logic", "Hazel", "Incir", "Northlight", "Pebble", "Rakun", "Sandbox Nine", "Twofold", "Vapur", "Willow Grid", "Copper Owl", "Meltem", "Dotted Line", "Honeycomb Lab", "Koza", "Long Lunch", "Mercan", "Open Window", "Pusula", "Red Kite", "Sumak", "Tall Tales AI", "Umbra", "Velvet Hammer", "Zeytin Yard"]
const KINDS := {
	"team": {"name": "A strong team", "text": "Good people who worked together for years. As many join as you have free desks for."},
	"topic": {"name": "Research", "text": "They are far along with something you don't know yet."},
	"customers": {"name": "Customers", "text": "They move to your product in the same market. Without one, most of them go elsewhere."},
	"data": {"name": "Data", "text": "A collection nobody else has."},
}
const DAYS := 12 # a sale takes at least this long
const STEP := 1.06 # a new bid is at least this much higher

static func fresh() -> Dictionary:
	return {"list": [], "bought": [], "used": 0}

static func of(w: Dictionary) -> Dictionary:
	return w.get_or_add("startups", fresh())

static func find(w: Dictionary, id: int) -> Dictionary:
	for s in of(w).list:
		if int(s.id) == id:
			return s
	return {}

## A new one appears: what it has, and what it asks for.
static func appear(w: Dictionary, kinds: Array = []) -> Dictionary:
	var o := of(w)
	var stage := int(w.co.stage)
	var open := C.SEGMENTS.keys().filter(func(k): return w.market[k].accounts > 0.0 and int(C.SEGMENTS[k].stage) <= stage + 1)
	var seg: String = R.pick(w, open)
	var s := {"id": World.id(w), "name": NAMES[int(o.used) % NAMES.size()], "segment": seg, "day": w.day, "until": int(w.day) + R.integer(w, 60, 150), "has": {}, "bid": {}, "ends": 0, "wants": [], "ask": 0.0, "least": 0.0}
	o.used = int(o.used) + 1
	var pick: Array = kinds.duplicate()
	if pick.is_empty():
		pick = [R.pick(w, KINDS.keys())]
		if R.chance(w, 0.45):
			pick.append(R.pick(w, KINDS.keys()))
	var worth := 0.0
	for k in pick:
		match k:
			"team":
				var role: String = R.pick(w, ["scientist", "ml_engineer", "developer", "data_engineer", "designer", "infra_engineer"])
				var n := R.integer(w, 2, 3 + 2 * stage)
				var level := clampi(R.integer(w, 1, 1 + mini(3, stage)), 1, 4)
				s.has["team"] = {"role": role, "n": n, "level": level}
				worth += n * Staff.fair_salary(role, level, C.LEVEL_SKILL[level]) * 9.0
			"topic":
				var free := C.TOPICS.keys().filter(func(id): return not w.rnd.done.has(id) and w.rnd.active != id and not Era.known(C.TOPICS[id]) and Rnd.in_time(id) and int(C.TOPICS[id].stage) <= stage + 1 and w.rnd.progress.get(id, 0.0) < Rnd.cost(id) * 0.4)
				if free:
					var id: String = R.pick(w, free)
					s.has["topic"] = {"id": id, "part": R.between(w, 0.55, 0.95)}
					worth += Rnd.cost(id) * s.has.topic.part * 900.0
			"customers":
				var n: float = roundf(w.market[seg].accounts * R.between(w, 0.002, 0.007) * (1.0 + 0.5 * stage))
				s.has["customers"] = n
				worth += n * Market.worth(seg) * 8.0
			"data":
				var tokens: float = roundf(R.between(w, 20.0, 90.0) * (1.0 + stage) * Era.data)
				s.has["data"] = {"tokens": tokens, "quality": R.between(w, 62.0, 90.0)}
				worth += Data.price(tokens, {Ai.SEGMENT_DOMAIN[seg]: 1.0}, s.has.data.quality) * 1.1
	if s.has.is_empty():
		return appear(w, ["team"])
	s.ask = maxf(20000.0, roundf(worth * R.between(w, 0.95, 1.35) * World.mod(w, "invest") * w.cfg.costs * (1.0 - Founder.fx(w, "deal")) / 1000.0) * 1000.0)
	s.least = s.ask * R.between(w, 0.82, 1.0)
	var able: Array = w.rivals.filter(func(r): return r.alive and r.cash > s.ask * 3.0)
	for i in mini(able.size(), R.integer(w, 0, 3)):
		var r: Dictionary = R.pick(w, able)
		able.erase(r)
		s.wants.append({"rival": r.id, "most": s.ask * R.between(w, 0.85, 1.45) * (1.0 + 0.35 * minf(1.0, Rivals.alarm(w)))})
	o.list.append(s)
	return s

static func bid(w: Dictionary, id: int, price: float) -> String:
	var s := find(w, id)
	if s.is_empty():
		return "That company was already sold."
	if int(w.co.stage) < STAGE:
		return "That opens at a later company stage."
	if s.bid and s.bid.who == "you":
		return "You already have the highest bid."
	if s.bid and price < s.bid.price * STEP * 0.999:
		return "A new bid has to be at least 6% higher."
	if price < s.ask * 0.4:
		return "Nobody would take that price seriously."
	if not Fin.can_pay(w, price):
		return "There isn't enough cash for that."
	s.bid = {"who": "you", "price": price}
	s.ends = maxi(int(s.ends), int(w.day) + (DAYS if int(s.ends) == 0 else 5))
	s.until = maxi(int(s.until), int(s.ends) + 1)
	return ""

static func daily(w: Dictionary) -> void:
	if not w.has("startups"):
		return
	for s in w.startups.list.duplicate():
		if s.bid.is_empty():
			continue
		if s.bid.who == "you" and int(w.day) < int(s.ends):
			for x in s.wants:
				if x.most >= s.bid.price * STEP and R.chance(w, 0.16):
					var r := Rivals.find(w, x.rival)
					if r.is_empty() or not r.alive:
						continue
					s.bid = {"who": x.rival, "price": roundf(minf(x.most, s.bid.price * R.between(w, STEP, 1.16)) / 1000.0) * 1000.0}
					s.ends = maxi(int(s.ends), int(w.day) + 6)
					World.news(w, "alert", "{rival} bids {price} for {name}. You have {n} days to answer.", {"rival": r.name, "price": T.money(s.bid.price), "name": s.name, "n": int(s.ends) - int(w.day)})
					break
		if int(w.day) >= int(s.ends):
			_sold(w, s)

static func _sold(w: Dictionary, s: Dictionary) -> void:
	var o := of(w)
	if s.bid.who != "you":
		_to_rival(w, s, Rivals.find(w, s.bid.who), s.bid.price)
		return
	if s.bid.price < s.least:
		World.news(w, "alert", "{name} says no: {price} is too little for its founders.", {"name": s.name, "price": T.money(s.bid.price)})
		s.bid = {}
		s.ends = 0
		return
	if not Fin.can_pay(w, s.bid.price):
		World.fame(w, -3.0)
		World.news(w, "alert", "We couldn't pay for {name}. That was embarrassing.", {"name": s.name})
		o.list.erase(s)
		return
	o.list.erase(s)
	Fin.buy_asset(w, "acquisition", s.bid.price, 60)
	Fin.record(w, "equipment", -s.bid.price, "{name} bought", {"name": s.name})
	var got := join(w, s)
	o.bought.append({"day": w.day, "name": s.name, "price": s.bid.price, "got": got})
	World.fame(w, 1.5)
	Progress.award(w, "startup")
	World.news(w, "company", "{name} belongs to us now.", {"name": s.name})
	World.timeline(w, "{name} belongs to us now.", {"name": s.name})

## Everything it has comes over. Returns what really arrived.
static func join(w: Dictionary, s: Dictionary) -> Dictionary:
	var got := {}
	if s.has.has("team"):
		var t: Dictionary = s.has.team
		var n := 0
		for i in int(t.n):
			if Life.desks(w) >= Campus.desk_room(w) or not w.depts[C.ROLES[t.role].dept].open:
				break
			var e := Staff.make_person(w, t.role, int(t.level), 4.0)
			e.morale = 60.0
			e.hired = int(w.day)
			w.staff.append(e)
			Staff.recount(w)
			Staff.note(w, e, "Came with {name}", {"name": s.name})
			n += 1
		got["team"] = n
	if s.has.has("topic"):
		var id: String = s.has.topic.id
		w.rnd.progress[id] = maxf(w.rnd.progress.get(id, 0.0), Rnd.cost(id) * s.has.topic.part)
		got["topic"] = id
	if s.has.has("customers"):
		var m: Dictionary = w.market[s.segment]
		var n: float = minf(s.has.customers, m.unserved * 0.6)
		var mine := Products.live(w).filter(func(p): return p.segment == s.segment)
		if mine and n > 0.0:
			m.unserved -= n
			mine[0].customers += n
		else:
			n = 0.0
		got["customers"] = n
	if s.has.has("data"):
		var d: Dictionary = s.has.data
		var home: String = Ai.REGION_LANGS[w.co.region][0]
		Data.add(w, s.name, "buy", d.tokens, {Ai.SEGMENT_DOMAIN[s.segment]: 1.0}, {"en": 0.7, home: 0.3} if home != "en" else {"en": 1.0}, {"accuracy": d.quality, "diversity": d.quality - 6.0, "clean": d.quality - 4.0, "labels": d.quality - 10.0}, "licensed", 0.0)
		got["data"] = d.tokens
	return got

static func _to_rival(w: Dictionary, s: Dictionary, r: Dictionary, price: float) -> void:
	of(w).list.erase(s)
	if r.is_empty():
		return
	r.cash -= price
	if s.has.has("team"):
		r.staff += int(s.has.team.n)
	if s.has.has("topic") or s.has.has("data"):
		r.cap += 0.4
	World.news(w, "rivals", "{rival} bought {name} for {price}.", {"rival": r.name, "name": s.name, "price": T.money(price)})

static func weekly(w: Dictionary) -> void:
	var o := of(w)
	for s in o.list.duplicate():
		if s.bid.is_empty():
			if s.wants and R.chance(w, 0.02):
				_to_rival(w, s, Rivals.find(w, s.wants[0].rival), s.ask)
			elif int(w.day) >= int(s.until):
				o.list.erase(s)
	if int(w.co.stage) >= STAGE and o.list.size() < 5 and R.chance(w, 0.16 if o.list.size() > 1 else 0.4):
		appear(w)
