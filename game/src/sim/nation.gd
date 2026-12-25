class_name Nation
extends RefCounted
## The state: parties, elections, laws that are proposed, debated and passed,
## inspectors who look whether they are kept, and large public projects.

const PARTIES := {
	"free": {"name": "Freedom and Progress", "color": "f2b632", "text": "Companies know best. Low taxes, few rules.", "likes": {"tax": 1.0, "open": 0.5}, "hates": {"privacy": 0.8, "permit": 1.0, "energy": 0.8, "robots": 1.0, "limit": 1.0, "jobs": 0.8}},
	"middle": {"name": "The Centre", "color": "5aa9e6", "text": "A bit of everything, after a long discussion.", "likes": {"privacy": 0.5, "fund": 0.5}, "hates": {}},
	"care": {"name": "Alliance for People", "color": "3fae8e", "text": "Protects people, nature and jobs, and asks companies to pay for it.", "likes": {"privacy": 1.0, "permit": 0.8, "energy": 0.8, "green": 1.0, "jobs": 1.0, "robots": 0.6, "label": 0.8}, "hates": {"tax": 1.0}},
	"home": {"name": "Our Country First", "color": "e0605e", "text": "Computing at home, orders for companies from here.", "likes": {"fund": 1.0, "limit": 0.5, "permit": 0.5, "robots": 0.5}, "hates": {"open": 0.8}},
}
## mods: multipliers for World.mod; need: strength of the legal department that keeps inspectors happy.
const LAWS := {
	"privacy": {"name": "Protection of personal data", "year": 2004.0, "mods": {"data": 1.2}, "need": 0.30, "good": 2.0, "text": "Data gets a fifth more expensive, and everything about customers has to be documented. People trust companies more."},
	"permit": {"name": "Permits for large models", "year": 2022.0, "mods": {"science": 0.95}, "need": 0.42, "good": 3.0, "text": "Whoever trains models has to show that they are safe. Research slows down for everybody."},
	"energy": {"name": "Tax on electricity", "year": 2003.0, "mods": {"energy": 1.14}, "need": 0.0, "good": 0.0, "text": "14% more for every kilowatt hour from the grid. Your own panels are free of it."},
	"green": {"name": "Support for clean electricity", "year": 2006.0, "mods": {"energy": 0.93}, "need": 0.0, "good": 1.0, "text": "The state builds wind parks and lines. Electricity gets 7% cheaper."},
	"label": {"name": "Machines have to say what they are", "year": 2023.0, "mods": {"demand": 0.97}, "need": 0.22, "good": 2.0, "text": "Every answer of a machine is marked. A few customers are disappointed, and all know where they stand."},
	"jobs": {"name": "Protection against dismissal", "year": 2000.0, "mods": {"wages": 1.03}, "need": 0.0, "good": 1.0, "text": "Dismissing somebody costs twice as much. People sleep better."},
	"robots": {"name": "Tax on robots", "year": 2018.0, "mods": {}, "need": 0.0, "good": 0.0, "text": "12% of every robot sold goes to the state."},
	"tax": {"name": "Lower taxes for companies", "year": 2000.0, "mods": {}, "need": 0.0, "good": 0.0, "text": "15% of the profit instead of 20%."},
	"fund": {"name": "A fund for research", "year": 2000.0, "mods": {"science": 1.06}, "need": 0.0, "good": 1.0, "text": "Laboratories of the country work 6% faster, and good ones get money every month."},
	"open": {"name": "Open markets", "year": 2000.0, "mods": {"demand": 1.05}, "need": 0.0, "good": 0.0, "text": "Less paper at every border. 5% more customers for everybody."},
	"limit": {"name": "Law against giants", "year": 2010.0, "mods": {}, "need": 0.0, "good": 1.0, "text": "Whoever has more than a quarter of the world's revenue pays 4% of its own every month."},
}
const PROJECTS := {
	"health": {"name": "A digital doctor for every village", "cap": 1.08, "value": 26.0, "work": 420.0, "level": 2},
	"school": {"name": "A patient teacher for every child", "cap": 0.95, "value": 18.0, "work": 320.0, "level": 0},
	"office": {"name": "Public offices without queues", "cap": 0.9, "value": 15.0, "work": 280.0, "level": 1},
	"cloud": {"name": "The country's own cloud", "cap": 0.8, "value": 34.0, "work": 380.0, "level": 3},
	"voice": {"name": "Every law in simple words", "cap": 1.0, "value": 12.0, "work": 220.0, "level": 0},
}
const TERM := 1461 # days between two elections
const DEBATE := 75

static func fresh() -> Dictionary:
	return {"party": "middle", "vote": 700, "polls": {"free": 0.27, "middle": 0.31, "care": 0.24, "home": 0.18}, "laws": [], "bill": {}, "next": 260, "favor": 50.0, "gave": {}, "project": {}, "paper": 0.0, "log": [], "fined": 0.0, "seen": {}}

static func of(w: Dictionary) -> Dictionary:
	return w.get_or_add("nation", fresh())

static func on(w: Dictionary, law: String) -> bool:
	return law in w.get("nation", {}).get("laws", [])

static func mod(w: Dictionary, key: String) -> float:
	var n: Dictionary = w.get("nation", {})
	if n.is_empty() or n.laws.is_empty():
		return 1.0
	var m := 1.0
	for l in n.laws:
		m *= LAWS[l].mods.get(key, 1.0)
	return m

static func tax_rate(w: Dictionary) -> float:
	return 0.15 if on(w, "tax") else 0.2

static func note(w: Dictionary, text: String, vars := {}) -> void:
	var l: Array = of(w).log
	l.push_front({"day": int(w.day), "text": text, "vars": vars})
	if l.size() > 24:
		l.pop_back()

# ---------- laws ----------

## How likely the bill is passed today.
static func passes(w: Dictionary) -> float:
	var n := of(w)
	if n.bill.is_empty():
		return 0.0
	var p: Dictionary = PARTIES[n.party]
	return clampf(0.5 + 0.28 * p.likes.get(n.bill.law, 0.0) - 0.3 * p.hates.get(n.bill.law, 0.0) + n.bill.push, 0.05, 0.95) if not n.bill.end else clampf(0.4 + 0.35 * p.hates.get(n.bill.law, 0.0) - 0.3 * p.likes.get(n.bill.law, 0.0) + n.bill.push, 0.05, 0.95)

static func lobby_cost(w: Dictionary) -> float:
	return roundf(maxf(6000.0, 4000.0 + Market.world_income(w) * 0.0011) * w.cfg.costs / 1000.0) * 1000.0

## Talks, dinners and expert opinions, for a law or against it. Each time it moves less.
static func lobby(w: Dictionary, wants: bool) -> String:
	var n := of(w)
	if n.bill.is_empty():
		return "Nothing is being debated."
	if int(n.bill.tries) >= 4:
		return "They have heard enough from you."
	var cost := lobby_cost(w)
	if not Fin.can_pay(w, cost):
		return "There isn't enough cash for that."
	Fin.post(w, "operations", -cost)
	n.bill.tries = int(n.bill.tries) + 1
	var power: float = (0.05 + 0.06 * n.favor / 100.0 + 0.05 * Staff.eff(w, "legal")) / int(n.bill.tries)
	n.bill.push += power if wants else -power
	n.favor = maxf(0.0, n.favor - 1.5)
	if R.chance(w, 0.07 * int(n.bill.tries)):
		World.fame(w, -3.0)
		World.news(w, "alert", "A newspaper counts our dinners with members of parliament.")
	return ""

static func _bill(w: Dictionary) -> void:
	var n := of(w)
	var p: Dictionary = PARTIES[n.party]
	var pool := []
	for k in LAWS:
		if Era.year < LAWS[k].year or int(w.day) - int(n.seen.get(k, -9999)) < 900:
			continue
		var has: bool = k in n.laws
		var want: float = 1.0 + 2.0 * (p.hates.get(k, 0.0) if has else p.likes.get(k, 0.0)) - 0.8 * (p.likes.get(k, 0.0) if has else p.hates.get(k, 0.0))
		for i in maxi(0, roundi(want * (2.0 if not has else 1.0))):
			pool.append(k)
	if pool.is_empty():
		return
	var law: String = R.pick(w, pool)
	n.seen[law] = int(w.day)
	n.bill = {"law": law, "end": law in n.laws, "day": int(w.day), "until": int(w.day) + DEBATE, "push": 0.0, "tries": 0}
	World.news(w, "world", "Parliament debates: {law}." if not n.bill.end else "Parliament debates whether to end this law: {law}.", {"law": "=" + LAWS[law].name})

static func _decide(w: Dictionary) -> void:
	var n := of(w)
	var b: Dictionary = n.bill
	n.bill = {}
	var yes := R.chance(w, passes_of(w, b))
	var vars := {"law": "=" + LAWS[b.law].name}
	var text := "Parliament said no: {law}."
	if yes and not b.end:
		n.laws.append(b.law)
		text = "This is law now: {law}."
		World.fame(w, LAWS[b.law].good * 0.3)
	elif yes:
		n.laws.erase(b.law)
		text = "This law is gone: {law}."
	World.news(w, "alert" if yes else "world", text, vars)
	note(w, text, vars)

static func passes_of(w: Dictionary, b: Dictionary) -> float:
	var n := of(w)
	n.bill = b
	var p := passes(w)
	n.bill = {}
	return p

# ---------- keeping them ----------

## The strictest law in force, as the strength the legal department needs.
static func need(w: Dictionary) -> float:
	var s := 0.0
	for l in w.get("nation", {}).get("laws", []):
		s = maxf(s, LAWS[l].need)
	return s

## 0..1: how well the company can show that it keeps the law. Paperwork helps for a year.
static func order(w: Dictionary) -> float:
	var s := need(w)
	if s <= 0.0:
		return 1.0
	return clampf(Staff.eff(w, "legal") / s * 0.8 + of(w).paper, 0.0, 1.0)

static func paper_cost(w: Dictionary) -> float:
	return roundf((12000.0 + Fin.run_rate(w).cost * 0.12) / 1000.0) * 1000.0

static func paperwork(w: Dictionary) -> String:
	if need(w) <= 0.0:
		return "No law asks for it."
	if of(w).paper > 0.5:
		return "Everything is written down already."
	var cost := paper_cost(w)
	if not Fin.can_pay(w, cost):
		return "There isn't enough cash for that."
	Fin.post(w, "operations", -cost)
	of(w).paper = 0.7
	return ""

static func _inspect(w: Dictionary) -> void:
	var gap := 1.0 - order(w)
	if gap < 0.05 or not R.chance(w, 0.10 + 0.05 * int(w.co.stage) * 0.5):
		return
	if R.chance(w, gap):
		var fine: float = roundf(maxf(5000.0, Products.mrr(w) * 0.22 * gap * (1.0 - 0.45 * Staff.eff(w, "legal"))) / 1000.0) * 1000.0
		Fin.post(w, "penalties", -fine)
		of(w).fined += fine
		of(w).favor = maxf(0.0, of(w).favor - 6.0)
		World.fame(w, -1.5)
		World.news(w, "alert", "Inspectors found that we don't keep every law. The fine is {sum}.", {"sum": T.money(fine)})
		note(w, "Inspectors found that we don't keep every law. The fine is {sum}.", {"sum": T.money(fine)})
	else:
		of(w).favor = minf(100.0, of(w).favor + 2.0)
		World.news(w, "company", "Inspectors were here, and found nothing.")

# ---------- elections ----------

static func gift_cost(w: Dictionary) -> float:
	return roundf(maxf(10000.0, Market.world_income(w) * 0.0016) * w.cfg.costs / 1000.0) * 1000.0

## Money for a party: it helps before an election, and somebody may ask about it.
static func give(w: Dictionary, party: String) -> String:
	var n := of(w)
	if not PARTIES.has(party):
		return "Choose a party."
	if int(n.vote) - int(w.day) > 365:
		return "The election is too far away."
	var cost := gift_cost(w)
	if not Fin.can_pay(w, cost):
		return "There isn't enough cash for that."
	Fin.post(w, "operations", -cost)
	n.gave[party] = int(n.gave.get(party, 0)) + 1
	var push: float = 0.05 / int(n.gave[party])
	n.polls[party] += push
	_level(n)
	if R.chance(w, 0.10 * int(n.gave[party])):
		World.fame(w, -4.0)
		World.news(w, "alert", "The papers ask why we pay the party {party}.", {"party": "=" + PARTIES[party].name})
	return ""

static func _level(n: Dictionary) -> void:
	var sum := 0.0
	for k in n.polls:
		n.polls[k] = clampf(n.polls[k], 0.04, 0.8)
		sum += n.polls[k]
	for k in n.polls:
		n.polls[k] /= sum

static func _elect(w: Dictionary) -> void:
	var n := of(w)
	var best := ""
	var top := -1.0
	for k in n.polls:
		var x: float = n.polls[k] + R.normal(w) * 0.035
		if x > top:
			top = x
			best = k
	var same: bool = best == n.party
	n.party = best
	n.vote = int(n.vote) + TERM
	n.favor = clampf(lerpf(n.favor, 50.0, 0.4) + 9.0 * int(n.gave.get(best, 0)) - 5.0 * n.gave.values().reduce(func(a, b): return a + b, 0) / 2.0, 5.0, 100.0)
	n.gave = {}
	World.news(w, "world", "The election is over: {party} governs again." if same else "The election is over: {party} governs from now on.", {"party": "=" + PARTIES[best].name})
	World.timeline(w, "The election is over: {party} governs again." if same else "The election is over: {party} governs from now on.", {"party": "=" + PARTIES[best].name})
	note(w, "The election is over: {party} governs again." if same else "The election is over: {party} governs from now on.", {"party": "=" + PARTIES[best].name})

# ---------- large public projects ----------

static func _offer(w: Dictionary) -> void:
	var n := of(w)
	var kind: String = R.pick(w, PROJECTS.keys())
	var p: Dictionary = PROJECTS[kind]
	var stage := int(w.co.stage)
	var need_: float = clampf(Market.best_rival_capability(w) * 0.86 * p.cap, 10.0, 130.0)
	n.project = {"kind": kind, "value": roundf(p.value * [1.0, 1.0, 26000.0, 90000.0, 330000.0, 620000.0][stage] * R.between(w, 0.8, 1.25) * w.cfg.costs / 10000.0) * 10000.0, "cap": need_, "level": p.level, "until": int(w.day) + 45, "ask": 0.0, "others": R.integer(w, 1, 4)}
	World.news(w, "contracts", "The government wants to build: {name}. {sum} are planned for it.", {"name": "=" + p.name, "sum": T.money(n.project.value)})

static func project_fits(w: Dictionary) -> Array: # [[text, done]]
	var p: Dictionary = of(w).project
	var best := 0
	for s in w.infra.sites:
		best = maxi(best, Cloud.cert(w, s))
	return [["A model with {n} points of capability", Rnd.best_capability(w) >= p.cap, {"n": roundi(p.cap)}], ["A building with a certificate of level {n}", best >= int(p.level), {"n": int(p.level)}], ["Every law kept", order(w) >= 0.75, {}]]

static func project_chance(w: Dictionary, ask: float) -> float:
	var p: Dictionary = of(w).project
	if p.is_empty() or project_fits(w).any(func(x): return not x[1]):
		return 0.0
	return clampf(0.50 + (of(w).favor - 50.0) / 160.0 + (0.12 if of(w).party == "home" else 0.0) + clampf((Rnd.best_capability(w) - p.cap) / 90.0, 0.0, 0.2) - 0.07 * int(p.others) - (ask - 1.0) * 1.9 + Founder.fx(w, "deal") + 0.1 * Staff.eff(w, "sales"), 0.02, 0.95)

static func bid(w: Dictionary, ask: float) -> String:
	var n := of(w)
	if n.project.is_empty():
		return "Nothing is planned at the moment."
	if n.project.ask > 0.0:
		return "You already made your offer."
	if ask < 0.5 or ask > 1.3: # a part of what is planned, not a sum of money
		return "Choose a different setting."
	if project_chance(w, ask) <= 0.0:
		return "We don't have what they ask for."
	n.project.ask = ask
	return ""

static func _award(w: Dictionary) -> void:
	var n := of(w)
	var p: Dictionary = n.project
	n.project = {}
	if p.ask <= 0.0:
		return
	var name: String = PROJECTS[p.kind].name
	if R.chance(w, _chance_of(w, p)):
		var c := Contracts.make(w, true)
		c.merge({"client": T.t("The government"), "value": roundf(p.value * p.ask), "work": PROJECTS[p.kind].work * [0.5, 0.6, 1.0, 2.0, 4.2, 6.5][int(w.co.stage)], "work_done": 0.0, "days": 420, "need_cap": p.cap, "stage": "active", "due": int(w.day) + 420, "big": p.kind}, true)
		w.contracts.append(c)
		Fin.post(w, "contract_sales", c.value * 0.3)
		Fin.record(w, "contract_sales", c.value * 0.3, "The government chose us: {name}.", {"name": "=" + name})
		n.favor = minf(100.0, n.favor + 6.0)
		World.fame(w, 4.0)
		Progress.award(w, "statesman")
		World.news(w, "award", "The government chose us: {name}.", {"name": "=" + name})
		World.timeline(w, "The government chose us: {name}.", {"name": "=" + name})
		note(w, "The government chose us: {name}.", {"name": "=" + name})
	else:
		World.news(w, "contracts", "The government chose somebody else: {name}.", {"name": "=" + name})
		note(w, "The government chose somebody else: {name}.", {"name": "=" + name})

static func _chance_of(w: Dictionary, p: Dictionary) -> float:
	of(w).project = p
	var c := project_chance(w, p.ask)
	of(w).project = {}
	return c

# ---------- time ----------

static func daily(w: Dictionary) -> void:
	if not w.has("nation"):
		return
	var n: Dictionary = w.nation
	if int(w.day) >= int(n.vote):
		_elect(w)
	if n.bill:
		if int(w.day) >= int(n.bill.until):
			_decide(w)
	elif int(w.day) >= int(n.next):
		n.next = int(w.day) + R.integer(w, 170, 330)
		_bill(w)
	if n.project and int(w.day) >= int(n.project.until):
		_award(w)

static func monthly(w: Dictionary) -> void:
	if not w.has("nation"):
		return
	var n: Dictionary = w.nation
	n.paper = maxf(0.0, n.paper - 0.05)
	n.favor = lerpf(n.favor, 50.0 + w.co.reputation * 0.15, 0.03)
	for k in n.polls:
		n.polls[k] += R.normal(w) * 0.012
	_level(n)
	if n.laws.is_empty() == false:
		_inspect(w)
	if on(w, "limit") and Market.player_share(w) > 0.25:
		var sum := Products.mrr(w) * 0.04
		Fin.post(w, "tax", -sum)
	if on(w, "fund") and w.rnd.active != "" and int(w.co.stage) >= 1:
		Fin.post(w, "other_income", roundf(Market.world_income(w) * 0.0004 * Staff.eff(w, "research")))
	if int(w.co.stage) >= 2 and n.project.is_empty() and R.chance(w, 0.11 + (0.05 if n.party == "home" else 0.0)):
		_offer(w)
