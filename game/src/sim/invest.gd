class_name Invest
extends RefCounted
## Company value, funding rounds, ownership and what investors expect.

static func fresh() -> Dictionary:
	return {"owners": {"Founder": 0.9, "Employees": 0.1}, "round": {}, "offers": [], "done": [], "goals": [], "confidence": 70.0, "raised": 0.0}

## The same rule values the player and the rivals.
static func value_of(income: float, before: float, cash: float, cap: float, staff: float) -> float:
	var year: float = income * 12.0
	var growth: float = clampf(income / maxf(1.0, before) - 1.0, -0.5, 3.0) if before > 1000.0 else 1.0
	var multiple: float = clampf(4.5 + growth * 4.0, 2.0, 12.5) * (0.6 + 0.4 * year / (year + 6e6)) # small revenue counts for less
	return maxf(0.0, year * multiple + maxf(-1e9, cash) * 0.9 + pow(maxf(0.0, cap - 10.0), 1.7) * 13000.0 + staff * 45000.0)

static func value(w: Dictionary) -> float:
	var h: Array = w.fin.history
	var income: float = Products.mrr(w) + Contracts.monthly(w) + Cloud.month(w) * 0.7
	var before: float = h[-6].mrr if h.size() >= 6 else (h[0].mrr if h.size() > 0 else 0.0)
	var v: float = value_of(income, before, w.fin.cash, Rnd.best_capability(w), w.staff.size())
	return maxf(50000.0, (v + Fin.equipment(w) * 0.4 + Daughters.worth(w) * 0.8) * World.mod(w, "invest") * (0.85 + w.co.reputation / 330.0) - Fin.debt(w))

static func founder(w: Dictionary) -> float:
	return w.invest.owners["Founder"]

## New shares: everybody's part gets smaller by the same measure.
static func give_share(w: Dictionary, name: String, share: float) -> void:
	var owners: Dictionary = w.invest.owners
	for k in owners:
		owners[k] *= 1.0 - share
	owners[name] = owners.get(name, 0.0) + share

static func next_round(w: Dictionary) -> Dictionary:
	for r in C.ROUNDS:
		if not w.invest.done.has(r.id):
			return r
	return C.ROUNDS[-1]

## How investors see the company, in views from 0 to 100.
static func assessment(w: Dictionary) -> Dictionary:
	var h: Array = w.fin.history
	var g := 0.0
	if h.size() >= 4 and h[-4].mrr > 1000.0:
		g = h[-1].mrr / h[-4].mrr - 1.0
	var q := 0.0
	for p in Products.live(w):
		q = maxf(q, p.satisfaction)
	var market := 0.0
	for p in Products.live(w):
		market = maxf(market, C.SEGMENTS[p.segment].growth * 200.0)
	return {
		"Company performance": clampf(35.0 + g * 90.0 + (15.0 if Fin.run_rate(w).net > 0.0 else 0.0), 0.0, 100.0),
		"Product quality": q,
		"Model capability": clampf(Rnd.best_capability(w) / maxf(20.0, Market.best_rival_capability(w)) * 100.0, 0.0, 100.0),
		"Revenue": clampf(log(1.0 + Products.mrr(w) / 5000.0) * 14.0, 0.0, 100.0),
		"Market potential": clampf(market, 20.0, 100.0),
		"Team quality": clampf(Staff.average(w, "performance") * 0.8 + w.staff.size() * 0.6 + 10.0, 0.0, 100.0),
		"Research progress": clampf(w.rnd.done.size() * 4.5, 0.0, 100.0),
		"Data and infrastructure": clampf(Data.usable(w).size() * 3.0 + minf(30.0, log(1.0 + Infra.capacity(w)) * 4.0) + maxf(0.0, Hosting.uptime(w) - 90.0) * 4.0, 0.0, 100.0),
		"Competitive position": clampf(100.0 - Rivals.rank(w, "valuation") * 9.0 + Market.player_share(w) * 200.0, 0.0, 100.0),
	}

static func score(w: Dictionary) -> float:
	var a := assessment(w)
	var s := 0.0
	for k in a:
		s += a[k]
	return s / a.size()

static func open_round(w: Dictionary) -> String:
	if Stock.listed(w) or Stock.of(w).state != "":
		return "The company sells its shares on the stock exchange now."
	var r := next_round(w)
	if not w.invest.round.is_empty() or not w.invest.offers.is_empty():
		return "A funding round is already under way."
	if int(r.stage) > int(w.co.stage):
		return "That round opens at a later company stage."
	if w.co.valuation < r.min_val:
		return "Investors want a more valuable company for this round."
	var cost: float = clampf(w.co.valuation * 0.002, 2000.0, 400000.0)
	if not Fin.can_pay(w, cost):
		return "There isn't enough cash for that."
	Fin.post(w, "fees", -cost)
	w.invest.round = {"id": r.id, "opened": w.day, "ends": int(w.day) + int(r.days)}
	World.news(w, "finance", "The company opened its {round}. Investors are looking at the books.", {"round": "=" + r.name})
	return ""

static func daily(w: Dictionary) -> void:
	var inv: Dictionary = w.invest
	inv.offers = inv.offers.filter(func(o): return int(w.day) < int(o.expires))
	if inv.round.is_empty() or int(w.day) < int(inv.round.ends):
		return
	var r := next_round(w)
	inv.round = {}
	var s := score(w)
	for f in C.INVESTORS:
		if int(f.stage) > int(w.co.stage) + 1:
			continue
		var want: float = s + R.normal(w) * 9.0 + (w.invest.confidence - 60.0) * 0.2 + 6.0 * Staff.eff(w, "finance") - 34.0 * f.tough
		if want < 0.0:
			continue
		var pre: float = w.co.valuation * clampf(0.85 + want / 110.0, 0.8, 1.3)
		var amount: float = pre * r.sells / (1.0 - r.sells) * R.between(w, 0.8, 1.15)
		if amount < f.min or f.max < amount * 0.35:
			continue
		amount = roundf(minf(amount, f.max) / 10000.0) * 10000.0
		var mrr := Products.mrr(w)
		var goal := {"kind": "mrr", "target": roundf(maxf(mrr * R.between(w, 1.9, 2.6), amount * 0.012) / 1000.0) * 1000.0, "days": 540}
		inv.offers.append({"id": World.id(w), "investor": f.id, "round": r.id, "amount": amount, "pre": pre, "share": amount / (pre + amount), "goal": goal, "expires": int(w.day) + 30, "tries": 0})
	if inv.offers.is_empty():
		World.news(w, "finance", "No investor made an offer this time. Improve the company and try again.", {})
	else:
		World.news(w, "finance", "{n} investors made an offer.", {"n": inv.offers.size()})

static func offer(w: Dictionary, id: int) -> Dictionary:
	for o in w.invest.offers:
		if int(o.id) == id:
			return o
	return {}

static func negotiate(w: Dictionary, id: int) -> String:
	var o := offer(w, id)
	if o.is_empty():
		return "That offer has expired."
	if int(o.tries) >= 2:
		return "They won't talk about the price again."
	o.tries = int(o.tries) + 1
	var p: float = 0.35 + Founder.fx(w, "deal") + 0.3 * Staff.eff(w, "finance") + (score(w) - 50.0) / 160.0
	if R.chance(w, p):
		o.pre *= 1.1
		o.share = o.amount / (o.pre + o.amount)
		return ""
	if R.chance(w, 0.25):
		w.invest.offers.erase(o)
		return "They lost patience and took the offer back."
	return "They stand by their offer."

static func accept(w: Dictionary, id: int) -> String:
	var o := offer(w, id)
	if o.is_empty():
		return "That offer has expired."
	var f: Dictionary = C.INVESTORS.filter(func(x): return x.id == o.investor)[0]
	give_share(w, f.name, o.share)
	Fin.post(w, "equity_in", o.amount)
	Fin.record(w, "equity_in", o.amount, "{investor} invested {amount} for {share}% of the company.", {"investor": f.name, "amount": T.money(o.amount), "share": T.dec(o.share * 100.0)})
	w.invest.raised += o.amount
	if not w.invest.done.has(o.round):
		w.invest.done.append(o.round)
	w.invest.goals.append({"investor": f.name, "kind": o.goal.kind, "target": o.goal.target, "due": int(w.day) + int(o.goal.days), "state": "open"})
	w.invest.offers = []
	World.fame(w, 3.0)
	World.news(w, "finance", "{investor} invested {amount} for {share}% of the company.", {"investor": f.name, "amount": T.money(o.amount), "share": T.dec(o.share * 100.0)})
	World.timeline(w, "{investor} invested {amount} for {share}% of the company.", {"investor": f.name, "amount": T.money(o.amount), "share": T.dec(o.share * 100.0)})
	Progress.award(w, "funded")
	return ""

static func decline(w: Dictionary, id: int) -> String:
	w.invest.offers = w.invest.offers.filter(func(o): return int(o.id) != id)
	return ""

static func monthly(w: Dictionary) -> void:
	if not Stock.listed(w):
		w.co.valuation = value(w)
	var inv: Dictionary = w.invest
	if inv.raised <= 0.0:
		return
	for g in inv.goals:
		if g.state == "open":
			if Products.mrr(w) >= g.target:
				g.state = "met"
				inv.confidence = minf(100.0, inv.confidence + 14.0)
				World.news(w, "finance", "The company reached the goal it promised {investor}.", {"investor": g.investor})
			elif int(w.day) > int(g.due):
				g.state = "missed"
				inv.confidence = maxf(0.0, inv.confidence - 24.0)
				World.news(w, "alert", "The company missed the goal it promised {investor}.", {"investor": g.investor})
	var profit: float = w.fin.history[-1].profit if w.fin.history else 0.0
	inv.confidence = clampf(inv.confidence + (0.8 if profit > 0.0 else -0.35) + (-3.0 if w.fin.cash < 0.0 else 0.0), 0.0, 100.0)
	if inv.confidence < 15.0 and founder(w) < 0.5 and w.co.over == "":
		w.co.over = "The investors own most of the company, lost confidence in you and appointed a new CEO."
		World.news(w, "alert", w.co.over, {})
