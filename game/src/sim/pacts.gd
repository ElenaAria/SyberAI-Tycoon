class_name Pacts
extends RefCounted
## Inventions that are protected, lawsuits about them, and agreements with
## rivals that both sides may or may not keep.

const FRESH := 540 # days after which an idea can't be protected any more
const TEST_DAYS := 140
const YEARS := 8
const USES := {
	"sell": {"name": "Sell licences", "text": "Everybody may use it, and pays you every month."},
	"keep": {"name": "Keep it for ourselves", "text": "Rivals have to find another way, and are slower. Some use it all the same."},
	"open": {"name": "Give it to everybody", "text": "No money. People will remember it."},
}
const DEALS := {
	"study": {"name": "Research together", "days": 365, "need": 45.0, "text": "Your laboratories share what they know. You research 12% faster, and their models get better too."},
	"peace": {"name": "Leave each other alone", "days": 365, "need": 35.0, "text": "They don't call your people, don't answer your products and don't sue you. You don't either."},
	"sell": {"name": "Recommend each other", "days": 270, "need": 55.0, "text": "Each sends the other customers it can't serve. 5% more people choose you."},
}
const LAWYERS := [
	{"name": "One lawyer and a folder", "cost": 0.004, "help": 0.0},
	{"name": "A good law firm", "cost": 0.012, "help": 0.14},
	{"name": "The best money can buy", "cost": 0.034, "help": 0.26},
]

static func fresh() -> Dictionary:
	return {"mine": [], "theirs": [], "suits": [], "deals": [], "trust": {}, "asked": {}, "income": 0.0, "paid": 0.0, "log": []}

static func of(w: Dictionary) -> Dictionary:
	return w.get_or_add("pacts", fresh())

static func note(w: Dictionary, text: String, vars := {}) -> void:
	var l: Array = of(w).log
	l.push_front({"day": int(w.day), "text": text, "vars": vars})
	if l.size() > 24:
		l.pop_back()

# ---------- patents ----------

static func weight(topic: String) -> float:
	return pow(C.TOPICS[topic].cost / 400.0, 0.45)

## Topics that can still be protected.
static func able(w: Dictionary) -> Array:
	var o := of(w)
	return w.rnd.done.filter(func(t): return int(w.day) - int(w.rnd.done_days.get(t, -9999)) <= FRESH and not o.mine.any(func(p): return p.topic == t) and not o.theirs.any(func(p): return p.topic == t))

static func file_cost(w: Dictionary, topic: String) -> float:
	return roundf((6000.0 + 9000.0 * weight(topic)) * w.cfg.costs / 500.0) * 500.0

static func chance(w: Dictionary, topic: String) -> float:
	var early: float = clampf((C.TOPICS[topic].get("year", 0.0) - (Era.year - (int(w.day) - int(w.rnd.done_days.get(topic, w.day))) / 365.0)) * 0.25, -0.15, 0.25)
	return clampf(0.52 + 0.35 * Staff.eff(w, "legal") + early, 0.2, 0.96)

static func file(w: Dictionary, topic: String) -> String:
	if not topic in able(w):
		return "That can't be protected any more."
	if int(w.co.stage) < 1:
		return "That opens at a later company stage."
	var cost := file_cost(w, topic)
	if not Fin.can_pay(w, cost):
		return "There isn't enough cash for that."
	Fin.post(w, "fees", -cost)
	of(w).mine.append({"topic": topic, "day": int(w.day), "ready": int(w.day) + TEST_DAYS, "granted": false, "until": 0, "use": "sell"})
	return ""

static func set_use(w: Dictionary, topic: String, use: String) -> String:
	for p in of(w).mine:
		if p.topic == topic and p.granted and USES.has(use):
			if p.use == "open":
				return "What was given away stays given away."
			p.use = use
			if use == "open":
				World.fame(w, 2.0 + weight(topic))
				Promo.of(w).brand = minf(100.0, Promo.of(w).brand + 3.0)
				World.news(w, "company", "We gave an invention away: {topic}. Everybody may use it.", {"topic": "=" + C.TOPICS[topic].name})
			return ""
	return "That patent isn't granted yet."

## Licence money a month for one patent.
static func licence(w: Dictionary, p: Dictionary) -> float:
	if not p.granted or p.use != "sell":
		return 0.0
	var users: int = w.rivals.filter(func(r): return r.alive).size()
	return Market.world_income(w) * 0.00016 * weight(p.topic) * minf(1.0, users / 6.0)

static func month(w: Dictionary) -> float:
	var s := 0.0
	for p in of(w).mine:
		s += licence(w, p)
	return s

## What rivals lose because some ideas are closed to them.
static func block(w: Dictionary) -> float:
	var o: Dictionary = w.get("pacts", {})
	if o.is_empty():
		return 1.0
	var s := 0.0
	for p in o.mine:
		if p.granted and p.use == "keep":
			s += 0.012 * weight(p.topic)
	return 1.0 - minf(0.2, s)

## Somebody else had the idea first: the company pays for using it.
static func dues(w: Dictionary) -> float:
	var o: Dictionary = w.get("pacts", {})
	if o.is_empty():
		return 0.0
	var s := 0.0
	for p in o.theirs:
		if p.paid and w.rnd.done.has(p.topic):
			s += Products.mrr(w) * 0.0035 * weight(p.topic)
	return s

static func pay_for(w: Dictionary, topic: String, on: bool) -> String:
	for p in of(w).theirs:
		if p.topic == topic:
			p.paid = on
			return ""
	return "Nobody owns that."

# ---------- in court ----------

static func suit(w: Dictionary, id: int) -> Dictionary:
	for s in of(w).suits:
		if int(s.id) == id:
			return s
	return {}

static func win(w: Dictionary, s: Dictionary) -> float:
	return clampf((0.5 if s.kind == "ours" else 0.34) + 0.26 * Staff.eff(w, "legal") + LAWYERS[int(s.lawyers)].help - 0.05, 0.05, 0.95)

static func _begin_suit(w: Dictionary, kind: String, rival: String, topic: String) -> void:
	var sum: float = roundf(maxf(30000.0, Market.world_income(w) * 0.004 * weight(topic)) / 1000.0) * 1000.0
	if kind == "theirs":
		sum = roundf(maxf(20000.0, Products.mrr(w) * 0.35 * weight(topic)) / 1000.0) * 1000.0
	of(w).suits.append({"id": World.id(w), "kind": kind, "rival": rival, "topic": topic, "sum": sum, "day": int(w.day), "until": int(w.day) + R.integer(w, 120, 240), "lawyers": 1, "state": "seen" if kind == "ours" else "open"})

## A rival uses our idea: we go to court, or let it be.
static func sue(w: Dictionary, id: int, on: bool) -> String:
	var s := suit(w, id)
	if s.is_empty() or s.state != "seen":
		return "That is already decided."
	if not on:
		of(w).suits.erase(s)
		return ""
	s.state = "open"
	s.until = int(w.day) + R.integer(w, 120, 240)
	trust(w, s.rival, -18.0)
	return ""

static func set_lawyers(w: Dictionary, id: int, n: int) -> String:
	var s := suit(w, id)
	if s.is_empty() or n < 0 or n >= LAWYERS.size():
		return "That is already decided."
	s.lawyers = n
	return ""

static func settle_cost(s: Dictionary) -> float:
	return roundf(s.sum * (0.45 if s.kind == "theirs" else -0.35) / 1000.0) * 1000.0

## Both sides agree before the judge does.
static func agree(w: Dictionary, id: int) -> String:
	var s := suit(w, id)
	if s.is_empty() or s.state != "open":
		return "That is already decided."
	var cost := settle_cost(s)
	if cost > 0.0 and not Fin.can_pay(w, cost):
		return "There isn't enough cash for that."
	_money(w, s, -cost)
	of(w).suits.erase(s)
	trust(w, s.rival, 5.0)
	note(w, "Agreed with {rival} about {topic}", {"rival": Rivals.info(s.rival).get("name", ""), "topic": "=" + C.TOPICS[s.topic].name})
	return ""

static func _money(w: Dictionary, s: Dictionary, sum: float) -> void:
	Fin.post(w, "other_income" if sum > 0.0 else "penalties", sum)
	Fin.record(w, "other_income" if sum > 0.0 else "penalties", sum, "Lawsuit about {topic}", {"topic": "=" + C.TOPICS[s.topic].name})
	var r := Rivals.find(w, s.rival)
	if r:
		r.cash -= sum

# ---------- agreements ----------

static func trust(w: Dictionary, rival: String, change := 0.0) -> float:
	var t: Dictionary = of(w).trust
	t[rival] = clampf(t.get(rival, 42.0) + change, 0.0, 100.0)
	return t[rival]

static func deal(w: Dictionary, rival: String, kind: String) -> Dictionary:
	for d in w.get("pacts", {}).get("deals", []):
		if d.rival == rival and d.kind == kind:
			return d
	return {}

static func has(w: Dictionary, kind: String) -> int:
	return w.get("pacts", {}).get("deals", []).filter(func(d): return d.kind == kind).size()

static func agree_chance(w: Dictionary, rival: String, kind: String) -> float:
	var r := Rivals.find(w, rival)
	if r.is_empty():
		return 0.0
	var fear := Rivals.alarm(w)
	var level: float = clampf(1.0 - absf(r.cap - Rnd.best_capability(w)) / 60.0, 0.2, 1.0) if kind == "study" else 1.0
	return clampf(((trust(w, rival) - DEALS[kind].need) / 60.0 + 0.42 - 0.35 * fear + Founder.fx(w, "deal") + w.co.reputation / 500.0) * level, 0.0, 0.95)

static func ask(w: Dictionary, rival: String, kind: String) -> String:
	var r := Rivals.find(w, rival)
	if r.is_empty() or not r.alive or not DEALS.has(kind):
		return "That company no longer exists."
	if int(w.co.stage) < 1:
		return "That opens at a later company stage."
	if not deal(w, rival, kind).is_empty():
		return "You already agreed on that."
	if of(w).deals.size() >= 4:
		return "Four agreements at once are enough. Nobody believes somebody with more friends than that."
	if int(w.day) - int(of(w).asked.get(rival, -999)) < 60:
		return "You asked them not long ago."
	of(w).asked[rival] = int(w.day)
	if not R.chance(w, agree_chance(w, rival, kind)):
		return "They thank you, and say no."
	of(w).deals.append({"rival": rival, "kind": kind, "day": int(w.day), "until": int(w.day) + DEALS[kind].days})
	trust(w, rival, 6.0)
	Progress.award(w, "handshake")
	World.news(w, "rivals", "{rival} and we agreed: {deal}.", {"rival": r.name, "deal": "=" + DEALS[kind].name})
	note(w, "{rival} and we agreed: {deal}.", {"rival": r.name, "deal": "=" + DEALS[kind].name})
	return ""

static func leave(w: Dictionary, rival: String, kind: String) -> String:
	var d := deal(w, rival, kind)
	if d.is_empty():
		return "There is no such agreement."
	of(w).deals.erase(d)
	trust(w, rival, -28.0)
	World.fame(w, -2.0)
	note(w, "We left the agreement with {rival}: {deal}.", {"rival": Rivals.info(rival).get("name", ""), "deal": "=" + DEALS[kind].name})
	return ""

## How much faster our laboratory is because of those who work with us.
static func study(w: Dictionary) -> float:
	return 1.0 + minf(0.24, 0.12 * has(w, "study"))

static func pull(w: Dictionary) -> float:
	return 1.0 + minf(0.15, 0.05 * has(w, "sell"))

# ---------- months ----------

static func daily(w: Dictionary) -> void:
	if not w.has("pacts"):
		return
	var o: Dictionary = w.pacts
	for p in o.mine:
		if not p.granted and int(w.day) >= int(p.ready):
			if R.chance(w, chance(w, p.topic)):
				p.granted = true
				p.until = int(w.day) + YEARS * 365
				Progress.award(w, "patent")
				World.news(w, "award", "The patent is granted: {topic}.", {"topic": "=" + C.TOPICS[p.topic].name})
				note(w, "The patent is granted: {topic}.", {"topic": "=" + C.TOPICS[p.topic].name})
			else:
				p.ready = -1
				World.news(w, "alert", "The patent office says no: {topic}. Somebody had a similar idea.", {"topic": "=" + C.TOPICS[p.topic].name})
	o.mine = o.mine.filter(func(p): return int(p.ready) >= 0 and (not p.granted or int(w.day) < int(p.until)))
	o.theirs = o.theirs.filter(func(p): return int(w.day) < int(p.until))
	for s in o.suits.duplicate():
		if s.state == "open":
			var cost: float = s.sum * LAWYERS[int(s.lawyers)].cost / 4.0
			Fin.post(w, "fees", -cost)
			if int(w.day) >= int(s.until):
				_verdict(w, s)
		elif int(w.day) - int(s.day) > 90:
			o.suits.erase(s)
	for d in o.deals.duplicate():
		if int(w.day) >= int(d.until):
			o.deals.erase(d)
			trust(w, d.rival, 14.0)
			World.news(w, "rivals", "The agreement with {rival} has ended, and both kept their word.", {"rival": Rivals.info(d.rival).get("name", "")})

static func _verdict(w: Dictionary, s: Dictionary) -> void:
	var o := of(w)
	o.suits.erase(s)
	var won := R.chance(w, win(w, s))
	var vars := {"rival": Rivals.info(s.rival).get("name", ""), "topic": "=" + C.TOPICS[s.topic].name, "sum": T.money(s.sum)}
	if s.kind == "ours":
		if won:
			_money(w, s, s.sum)
			World.fame(w, 1.0)
		trust(w, s.rival, -10.0)
	elif not won:
		_money(w, s, -s.sum)
		World.fame(w, -2.0)
		Stock.react(w, -0.03)
	var text: String = ("The court is on our side: {rival} pays {sum} for using {topic}." if s.kind == "ours" else "The court is on our side: {rival} gets nothing for {topic}.") if won else ("The court is not on our side: {rival} may go on using {topic}." if s.kind == "ours" else "The court is not on our side: we pay {rival} {sum} for {topic}.")
	World.news(w, "award" if won else "alert", text, vars)
	note(w, text, vars)

static func monthly(w: Dictionary) -> void:
	if not w.has("pacts"):
		return
	var o: Dictionary = w.pacts
	var income := month(w)
	if income > 0.0:
		Fin.post(w, "licence_sales", income)
		o.income += income
	var cost := dues(w)
	if cost > 0.0:
		Fin.post(w, "fees", -cost)
		o.paid += cost
	var alive: Array = w.rivals.filter(func(r): return r.alive)
	if alive.is_empty() or int(w.co.stage) < 1:
		return
	# somebody uses what we kept for ourselves
	for p in o.mine:
		if p.granted and p.use == "keep" and R.chance(w, 0.035):
			var r: Dictionary = R.pick(w, alive)
			if deal(w, r.id, "peace").is_empty() and not o.suits.any(func(s): return s.rival == r.id):
				_begin_suit(w, "ours", r.id, p.topic)
				World.news(w, "alert", "{rival} uses our invention without asking: {topic}. Do we go to court?", {"rival": r.name, "topic": "=" + C.TOPICS[p.topic].name})
	# rivals have ideas too
	if R.chance(w, 0.07) and o.theirs.size() < 6:
		var topics := C.TOPICS.keys().filter(func(t): return not w.rnd.done.has(t) and not Era.known(C.TOPICS[t]) and Rnd.in_time(t) and int(C.TOPICS[t].stage) <= int(w.co.stage) + 1 and not o.theirs.any(func(p): return p.topic == t))
		if topics:
			var r: Dictionary = R.pick(w, alive)
			var t: String = R.pick(w, topics)
			o.theirs.append({"topic": t, "rival": r.id, "until": int(w.day) + 5 * 365, "paid": true})
			World.news(w, "rivals", "{rival} protected an invention: {topic}. Whoever uses it has to pay.", {"rival": r.name, "topic": "=" + C.TOPICS[t].name})
	for p in o.theirs:
		if not p.paid and w.rnd.done.has(p.topic) and deal(w, p.rival, "peace").is_empty() and not o.suits.any(func(s): return s.topic == p.topic) and R.chance(w, 0.11):
			_begin_suit(w, "theirs", p.rival, p.topic)
			World.news(w, "alert", "{rival} sues us for using {topic}.", {"rival": Rivals.info(p.rival).get("name", ""), "topic": "=" + C.TOPICS[p.topic].name})
	# those who work with us learn from us, and some stop keeping their word
	for d in o.deals.duplicate():
		var r := Rivals.find(w, d.rival)
		if r.is_empty() or not r.alive:
			o.deals.erase(d)
			continue
		if d.kind == "study":
			r.cap += maxf(0.0, Rnd.best_capability(w) - r.cap) * 0.02
		trust(w, d.rival, 0.8)
		if R.chance(w, 0.022 * (1.0 - trust(w, d.rival) / 100.0) * (1.0 + Rivals.alarm(w))):
			o.deals.erase(d)
			trust(w, d.rival, -30.0)
			World.news(w, "alert", "{rival} broke the agreement: {deal}.", {"rival": r.name, "deal": "=" + DEALS[d.kind].name})
			note(w, "{rival} broke the agreement: {deal}.", {"rival": r.name, "deal": "=" + DEALS[d.kind].name})
