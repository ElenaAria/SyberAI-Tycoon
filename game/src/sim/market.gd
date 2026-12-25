class_name Market
extends RefCounted
## The world's customers. Each day some of them look around; every product on
## the market, the player's and the rivals', competes for them by the same
## rule. Customers are never invented: in each market segment
##   the player's + the rivals' + the unserved = all accounts.

const LOOK_AROUND := 0.0012 # part of a rival's customers that reconsiders each day
const NEWCOMERS := 0.0023 # part of the unserved accounts that looks for a product each day
const NONE_WEIGHT := 4.0
const WIN_PER_HEAD := 255.0 # monthly revenue one unit of marketing, sales and support work can bring in and settle each day

static func fresh(w: Dictionary) -> Dictionary:
	var out := {}
	for id in C.SEGMENTS:
		out[id] = {"id": id, "accounts": C.SEGMENTS[id].accounts * Era.reach(id, Era.year), "unserved": 0.0, "demand": 1.0, "history": []}
	for id in out:
		var weights := {}
		var total := 0.0
		for r in w.rivals:
			if r.products.has(id):
				weights[r.id] = rival_weight(w, r, id)
				total += weights[r.id]
		var served: float = out[id].accounts * 0.38
		for r in w.rivals:
			if weights.has(r.id):
				r.products[id].customers = served * weights[r.id] / total
		out[id].unserved = out[id].accounts - (served if total > 0.0 else 0.0)
	return out

## What a customer of a market usually pays a month, today.
static func worth(seg: String) -> float:
	return C.SEGMENTS[seg].price * Era.price

## How fast a market grows in a year.
static func growth(id: String) -> float:
	if Era.year >= Era.LAST:
		return C.SEGMENTS[id].growth
	var before := Era.reach(id, Era.year)
	return Era.reach(id, minf(Era.LAST, Era.year + 1.0)) / before - 1.0 if before > 0.0 else 0.0

## A market's time has come. Rivals who waited for it are there on the first day.
static func open_segment(w: Dictionary, id: String) -> void:
	var m: Dictionary = w.market[id]
	if m.accounts > 0.0:
		return
	m.accounts = C.SEGMENTS[id].accounts * Era.reach(id, Era.year)
	m.unserved = m.accounts
	for r in w.rivals:
		if r.alive and Rivals.info(r.id).focus.has(id) and not r.products.has(id):
			r.products[id] = {"price": Rivals.info(r.id).price, "customers": 0.0, "since": w.day}

static func appeal(q: float, seg: String, rep: float, price: float) -> float:
	var s: Dictionary = C.SEGMENTS[seg]
	var u: float = (q - s.tech) / 13.0 + rep / 70.0 - s.sens * 1.1 * log(maxf(0.05, price / worth(seg)))
	if q < s.tech:
		u -= (s.tech - q) / 6.0
	if rep < s.rep:
		u -= (s.rep - rep) / 12.0
	return exp(clampf(u, -12.0, 9.0))

static func rival_weight(w: Dictionary, r: Dictionary, seg: String) -> float:
	return appeal(Rivals.fit(r, seg), seg, r.rep, worth(seg) * r.products[seg].price) * (0.4 + r.rep / 170.0) * r.get("push", 1.0) * (1.0 + 0.5 * Rivals.alarm(w))

## Part of the reachable world that can use a model in its own language.
static func language_reach(w: Dictionary, m: Dictionary) -> float:
	if not m.has("langs"):
		return 1.0
	var a := 0.0
	var b := 0.0
	for id in C.REGIONS:
		var part: float = C.REGIONS[id].share * (1.0 if w.infra.regions.has(id) else 0.42)
		b += part
		a += part * (1.0 if Ai.REGION_LANGS[id].any(func(l): return m.langs.has(l)) else 0.8)
	return a / b * 1.05

## Part of the world the company can sell to.
static func access(w: Dictionary) -> float:
	var a := 0.0
	for id in C.REGIONS:
		a += C.REGIONS[id].share * (1.0 if w.infra.regions.has(id) else minf(1.0, 0.42 + Rnd.effect(w, "abroad")))
	return a

static func power(w: Dictionary) -> float:
	var a := 0.0
	var b := 0.0
	for id in C.REGIONS:
		var part: float = C.REGIONS[id].share * (1.0 if w.infra.regions.has(id) else minf(1.0, 0.42 + Rnd.effect(w, "abroad")))
		a += part * C.REGIONS[id].power
		b += part
	return a / b

## Customers don't like to depend on one supplier: past half of a market, the rest gets harder to win.
static func choice(w: Dictionary, p: Dictionary) -> float:
	var m: Dictionary = w.market[p.segment]
	return clampf(1.0 - (p.customers / maxf(1.0, m.accounts - m.unserved) - 0.45) * 1.5, 0.2, 1.0)

## A small company makes people curious; how much depends on the difficulty. The more it earns, the less it needs that.
static func early(w: Dictionary) -> float:
	var start: float = World.level(w, "start")
	return 1.0 + (start - 1.0) / pow(1.0 + Products.mrr(w) / C.EARLY, 1.5) if start > 1.0 else 1.0

static func player_weight(w: Dictionary, p: Dictionary, soon := -1.0) -> float:
	var sales: float = 1.0 + 0.6 * Staff.eff(w, "sales")
	var kind: Dictionary = C.PRODUCT_KINDS[p.kind]
	return appeal(Products.quality(w, p), p.segment, w.co.reputation, p.price / kind.worth) * Products.plan(p).win * kind.win * p.awareness * access(w) * language_reach(w, Rnd.model(w, int(p.model))) * sales * (0.8 + p.get("rep", 50.0) / 250.0) * (early(w) if soon < 0.0 else soon) * choice(w, p) * Promo.pull(w, p) * Abroad.pull(w) * Pacts.pull(w) * Persona.pull(w, p.segment) * Facade.pull(w, p)

static func awareness_goal(w: Dictionary) -> float:
	var push: float = Staff.out(w, "marketing") * World.mod(w, "marketing") + w.co.reputation / 22.0 + Products.customers(w) / 60000.0 + Promo.brand(w) / 25.0
	return push / (push + 5.0)

## The segment as customers see it: [{name, share of choices, quality, price, player}]
static func offers(w: Dictionary, seg: String) -> Array:
	var out := []
	for r in w.rivals:
		if r.alive and r.products.has(seg):
			out.append({"id": r.id, "name": r.name, "player": false, "weight": rival_weight(w, r, seg), "quality": Rivals.fit(r, seg), "price": worth(seg) * r.products[seg].price, "customers": r.products[seg].customers})
	for p in Products.live(w):
		if p.segment == seg:
			out.append({"id": p.id, "name": p.name, "player": true, "weight": player_weight(w, p), "quality": Products.quality(w, p), "price": p.price, "customers": p.customers})
	return out

## What people say about the company's products: 1.0 for ordinary ones, more for good ones.
static func word_of_mouth(w: Dictionary) -> float:
	var s := 0.0
	var n := 0.0
	for p in w.products:
		if p.stage == "live":
			s += p.get("rep", 50.0) * (p.customers + 50.0)
			n += p.customers + 50.0
	return clampf(0.3 + 0.012 * s / n, 0.55, 1.45) if n > 0.0 else 1.0

## New monthly revenue the team can win and look after in one day.
static func intake(w: Dictionary) -> float:
	return early(w) * word_of_mouth(w) * WIN_PER_HEAD * (0.8 + Staff.out(w, "marketing") * World.mod(w, "marketing") + 1.3 * Staff.out(w, "sales") + 0.8 * Staff.out(w, "support") + 0.3 * Staff.out(w, "product")) * (1.0 + w.co.reputation / 120.0)

static func daily(w: Dictionary) -> void:
	var room := intake(w) / maxi(1, Products.live(w).size())
	var aw := awareness_goal(w)
	var split := Infra.split(w)
	var soon := early(w)
	var support: float = Staff.eff(w, "support") if w.depts.support.open else 0.35
	if w.get("life", {}).get("night", false):
		support = minf(1.0, support * 1.15)
	else:
		support = minf(1.0, support * Abroad.clock(w))
	for id in w.market:
		var m: Dictionary = w.market[id]
		if m.accounts <= 0.0:
			continue # nobody asks for this yet
		var s: Dictionary = C.SEGMENTS[id]
		m.demand = World.mod(w, "demand") * World.mod(w, "demand_" + id)
		# the market itself grows
		var grow: float = m.accounts * (pow(1.0 + s.growth * m.demand, 1.0 / 365.0) - 1.0)
		if Era.year < Era.LAST:
			grow = m.accounts * (Era.reach(id, Era.year) / Era.reach(id, Era.year - 1.0 / 365.0) - 1.0) * m.demand if Era.reach(id, Era.year - 1.0 / 365.0) > 0.0 else 0.0
		m.accounts += grow
		m.unserved += grow
		var pool: float = m.unserved * NEWCOMERS * m.demand
		m.unserved -= pool
		var offer := []
		var total := NONE_WEIGHT
		for r in w.rivals:
			if r.alive and r.products.has(id):
				var x: float = r.products[id].customers * LOOK_AROUND
				r.products[id].customers -= x
				pool += x
				var weight := rival_weight(w, r, id)
				offer.append([r.products[id], weight, false])
				total += weight
		for p in w.products:
			if p.stage != "live" or p.segment != id:
				continue
			p.awareness = lerpf(p.awareness, aw, 0.022)
			_satisfaction(w, p, Hosting.short(w, p, split), support)
			var rate: float = 0.0012 * Products.plan(p).churn * C.PRODUCT_KINDS[p.kind].churn * clampf(3.4 - p.satisfaction / 29.0, 0.35, 5.0)
			var gone: float = p.customers * rate
			p.customers -= gone
			p.month_lost += gone
			p.lost = gone
			pool += gone
			var weight := player_weight(w, p, soon)
			offer.append([p, weight, true])
			total += weight
		for o in offer:
			var won: float = pool * o[1] / total
			if o[2]:
				# more interest than the team can handle: the rest gives up for now
				var most: float = room * (0.5 + 0.5 * Promo.pull(w, o[0])) / maxf(0.01, Products.pay_per_customer(w, o[0]))
				var kept: float = most * (1.0 - exp(-won / most))
				m.unserved += won - kept
				won = kept
			o[0].customers += won
			if o[2]:
				o[0].added = won
				o[0].month_added += won
				o[0].conversion = o[1] / total
		m.unserved += pool * NONE_WEIGHT / total
	for p in w.products:
		if p.stage == "live":
			var limit: String = Hosting.of_model(w, int(p.model)).get("limit", "normal")
			p.usage = p.customers * Hosting.use_of(p) * Products.REQUESTS * Ai.LIMITS[limit].use # simulated requests a day
			var income: float = p.customers * Products.pay_per_customer(w, p) / 30.0
			Fin.post(w, "product_sales", income)
			for x in [["requests", p.usage], ["tokens", p.usage * Ai.TOKENS_PER_REQUEST], ["income", income]]:
				p[x[0]] = p.get(x[0], 0.0) + x[1]
				p["month_" + x[0]] = p.get("month_" + x[0], 0.0) + x[1]

static func _satisfaction(w: Dictionary, p: Dictionary, short: float, support: float) -> void:
	var best := 0.0
	var sum := 0.0
	var n := 0
	for r in w.rivals:
		if r.alive and r.products.has(p.segment):
			var c := Rivals.fit(r, p.segment)
			best = maxf(best, c)
			sum += c
			n += 1
	var usual: float = sum / n if n else C.SEGMENTS[p.segment].tech
	usual = lerpf(usual, maxf(usual, best), minf(0.6, 0.6 * Rivals.alarm(w))) # whoever leads is measured against the best
	var worth: float = clampf(-log(p.price / Products.usual_price(p)) * 14.0, -20.0, 12.0)
	var d := Hosting.of_model(w, int(p.model))
	var wait: float = clampf((420.0 - d.latency) / 90.0, -9.0, 3.0) if d and d.latency > 0.0 else 0.0
	var mood: float = Ai.LIMITS[d.limit].mood - (1.6 if d.get("cache", false) else 0.0) if d else 0.0
	var privacy: float = -4.0 * (1.0 - Staff.eff(w, "legal")) if p.get("collect", false) else 0.0
	var goal: float = 58.0 + (Products.quality(w, p) - usual) * 0.9 + support * 22.0 + worth - short * 60.0 + wait + mood + privacy
	p.satisfaction = lerpf(p.satisfaction, clampf(goal, 2.0, 98.0), 0.035)

## Customers who leave a discontinued product or a closed company look around again.
static func release(w: Dictionary, seg: String, n: float) -> void:
	w.market[seg].unserved += n

static func rival_income(r: Dictionary) -> float:
	var s := 0.0
	for seg in r.products:
		s += r.products[seg].customers * worth(seg) * r.products[seg].price * 0.9
	return s

static func world_income(w: Dictionary) -> float:
	var s := Products.mrr(w)
	for r in w.rivals:
		if r.alive:
			s += rival_income(r)
	return s

static func player_share(w: Dictionary) -> float:
	var t := world_income(w)
	return Products.mrr(w) / t if t > 0.0 else 0.0

static func segment_share(w: Dictionary, seg: String) -> Dictionary:
	var out := {}
	var total := 0.0
	for o in offers(w, seg):
		var key: String = "player" if o.player else o.id
		out[key] = out.get(key, 0.0) + o.customers * o.price
		total += o.customers * o.price
	for k in out:
		out[k] = out[k] / total if total > 0.0 else 0.0
	return out

static func best_rival_capability(w: Dictionary) -> float:
	var b := 0.0
	for r in w.rivals:
		if r.alive:
			b = maxf(b, r.cap)
	return b
