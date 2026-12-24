class_name Products
extends RefCounted
## What the company sells: building, launching, pricing and updating products,
## and the figures of its API business.

const REQUESTS := 6.0 # simulated requests of an ordinary customer each day
const FREE_QUOTA := 0.2 # million tokens a month in an ordinary free tier

static func find(w: Dictionary, id: int) -> Dictionary:
	for p in w.products:
		if int(p.id) == id:
			return p
	return {}

static func live(w: Dictionary) -> Array:
	return w.products.filter(func(p): return p.stage == "live")

static func customers(w: Dictionary) -> float:
	var n := 0.0
	for p in w.products:
		if p.stage == "live":
			n += p.customers
	return n

## The pricing model as this product uses it: {win, pay, use, churn}. A larger
## free tier brings more users, more requests and fewer who pay.
static func plan(p: Dictionary) -> Dictionary:
	var x: Dictionary = C.PRICING[p.pricing]
	if p.pricing != "freemium":
		return x
	var q: float = p.get("quota", FREE_QUOTA) / FREE_QUOTA
	return {"win": 1.15 + 0.55 * sqrt(q), "pay": x.pay * pow(q, -0.18), "use": 1.0 + (x.use - 1.0) * q, "churn": x.churn}

static func pay_per_customer(w: Dictionary, p: Dictionary) -> float:
	return p.price * plan(p).pay * Market.power(w)

## The usual price in a product's market, for this kind of product.
static func usual_price(p: Dictionary) -> float:
	return Market.worth(p.segment) * C.PRODUCT_KINDS[p.kind].worth

## Millions of tokens one customer uses in a month.
static func tokens_each(p: Dictionary) -> float:
	return C.SEGMENTS[p.segment].usage * plan(p).use * REQUESTS * 30.0 * Ai.TOKENS_PER_REQUEST / 1e6

## Price of a million tokens. The monthly price is the same thing for an average customer.
static func token_price(p: Dictionary) -> float:
	return p.price / tokens_each(p)

static func set_token_price(w: Dictionary, id: int, price: float) -> String:
	var p := find(w, id)
	if p.is_empty() or p.stage == "retired":
		return "That product is no longer sold."
	return change_price(w, id, price * tokens_each(p))

static func set_quota(w: Dictionary, id: int, quota: float) -> String:
	var p := find(w, id)
	if p.is_empty() or p.stage == "retired":
		return "That product is no longer sold."
	if quota < 0.05 or quota > 1.0:
		return "A free tier has between 50,000 and 1 million tokens a month."
	p.quota = quota
	return ""

static func set_collect(w: Dictionary, id: int, on: bool) -> String:
	var p := find(w, id)
	if p.is_empty() or p.stage == "retired":
		return "That product is no longer sold."
	p.collect = on
	return ""

## What a product costs to run each month: its part of the service it runs on.
static func month_cost(w: Dictionary, p: Dictionary) -> float:
	var d := Hosting.of_model(w, int(p.model))
	if d.is_empty():
		return 0.0
	return Hosting.cost_of(w, d) * (p.usage / d.requests if d.requests > 0.0 else 1.0)

static func mrr(w: Dictionary) -> float:
	var s := 0.0
	for p in w.products:
		if p.stage == "live":
			s += p.customers * pay_per_customer(w, p)
	return s

static func segment_open(w: Dictionary, seg: String) -> bool:
	return int(C.SEGMENTS[seg].stage) <= int(w.co.stage) and Era.open(C.SEGMENTS[seg])

static func price_ok(seg: String, price: float) -> bool:
	return price >= Market.worth(seg) * 0.1 and price <= Market.worth(seg) * 5.0

static func kind_open(w: Dictionary, kind: String) -> bool:
	return int(C.PRODUCT_KINDS[kind].get("stage", 0)) <= int(w.co.stage) and Era.open(C.PRODUCT_KINDS[kind])

static func pricing_open(w: Dictionary, pricing: String) -> bool:
	return C.PRICING.has(pricing) and int(C.PRICING[pricing].stage) <= int(w.co.stage) and Era.open(C.PRICING[pricing])

static func create(w: Dictionary, name: String, kind: String, seg: String, model_id: int, pricing: String, price: float) -> String:
	name = name.strip_edges().left(28)
	if name == "":
		return "Give the product a name."
	if not C.PRODUCT_KINDS.has(kind) or not C.PRODUCT_KINDS[kind].segments.has(seg):
		return "That kind of product doesn't fit that market."
	if not Era.open(C.SEGMENTS[seg]):
		return "Nobody asks for that yet: the market opens in a later year."
	if not Era.open(C.PRODUCT_KINDS[kind]):
		return "That kind of product doesn't fit the time."
	if not segment_open(w, seg):
		return "That market opens at a later company stage."
	if not kind_open(w, kind):
		return "That kind of product opens at a later company stage."
	if not pricing_open(w, pricing):
		return "That pricing model opens at a later company stage."
	var m := Rnd.model(w, model_id)
	if m.is_empty() or m.retired:
		return "A product needs a model that passed evaluation."
	if not price_ok(seg, price):
		return "Customers in this market won't take that price seriously."
	if not Staff.covered(w, "software"):
		return "Hire a software engineer first."
	if w.products.filter(func(p): return p.stage != "retired").size() >= 2 + 2 * int(w.co.stage):
		return "The company can't look after more products yet."
	w.products.append({"id": World.id(w), "name": name, "kind": kind, "segment": seg, "model": model_id, "pricing": pricing, "price": price, "stage": "building",
		"work": C.PRODUCT_KINDS[kind].work * (1.0 + 0.15 * int(w.co.stage)), "work_done": 0.0, "ux": 0.0, "started": w.day, "launched": -1, "customers": 0.0,
		"satisfaction": 62.0, "awareness": 0.02, "added": 0.0, "lost": 0.0, "month_added": 0.0, "month_lost": 0.0, "churn": 0.0, "conversion": 0.0, "usage": 0.0, "history": [], "models": [model_id], "quota": FREE_QUOTA, "collect": false, "rep": 50.0, "month_tokens": 0.0, "month_requests": 0.0, "month_income": 0.0, "tokens": 0.0, "requests": 0.0, "income": 0.0})
	return ""

static func change_price(w: Dictionary, id: int, price: float) -> String:
	var p := find(w, id)
	if p.is_empty() or p.stage == "retired":
		return "That product is no longer sold."
	if not price_ok(p.segment, price):
		return "Customers in this market won't take that price seriously."
	if p.stage == "live" and price > p.price:
		p.satisfaction = maxf(0.0, p.satisfaction - clampf((price / p.price - 1.0) * 40.0, 0.0, 30.0))
	p.price = price
	return ""

static func change_pricing(w: Dictionary, id: int, pricing: String) -> String:
	var p := find(w, id)
	if p.is_empty() or p.stage == "retired":
		return "That product is no longer sold."
	if not pricing_open(w, pricing):
		return "That pricing model opens at a later company stage."
	p.pricing = pricing
	return ""

## Products that follow a family move to its new version when it suits their market better.
static func follow(w: Dictionary, m: Dictionary) -> void:
	for p in w.products:
		if p.stage != "retired" and p.get("follow", false) and Rnd.model(w, int(p.model)).get("name", "") == m.name and Models.fit(m, p.segment) > fit_of(w, p):
			if p.stage == "live" and int(w.co.stage) >= 1:
				roll_out(w, int(p.id), int(m.id), "steps")
			else:
				change_model(w, int(p.id), int(m.id))

static func set_follow(w: Dictionary, id: int, on: bool) -> String:
	var p := find(w, id)
	if p.is_empty() or p.stage == "retired":
		return "That product is no longer sold."
	p["follow"] = on
	return ""

## Another model version under the same product; going back is the same action.
static func change_model(w: Dictionary, id: int, model_id: int) -> String:
	var p := find(w, id)
	var m := Rnd.model(w, model_id)
	if p.is_empty() or p.stage == "retired":
		return "That product is no longer sold."
	if m.is_empty() or m.retired:
		return "A product needs a model that passed evaluation."
	if int(p.model) == model_id:
		return "The product already uses that model."
	p.erase("roll")
	var was: float = fit_of(w, p)
	var old := int(p.model)
	p.model = model_id
	p["changed"] = w.day
	p.models.append(model_id)
	if p.stage == "live":
		Hosting.ensure(w, model_id)
	var before := Hosting.of_model(w, old)
	var now := Hosting.of_model(w, model_id)
	if not before.is_empty() and not now.is_empty() and now.auto and now.requests <= 0.0: # the new service takes over the settings
		for k in ["tier", "speed", "limit"]:
			now[k] = before[k]
	Hosting.tidy(w, old)
	if p.stage == "live" and fit_of(w, p) < was - 2.0:
		p.satisfaction = maxf(0.0, p.satisfaction - 6.0) # customers notice a step back at once
	World.news(w, "products", "{product} now runs on {model} {version}.", {"product": p.name, "model": m.name, "version": m.version})
	return ""

static func retire(w: Dictionary, id: int) -> String:
	var p := find(w, id)
	if p.is_empty() or p.stage == "retired":
		return "That product is no longer sold."
	Market.release(w, p.segment, p.customers)
	World.fame(w, -(minf(5.0, p.customers / 20000.0)))
	p.customers = 0.0
	p.stage = "retired"
	Hosting.tidy(w, int(p.model))
	World.news(w, "products", "{product} was discontinued.", {"product": p.name})
	return ""

## Part of the revenue that goes into answering customers, payments, books and rules. It grows with the
## company. What its own departments can do costs much less than what agencies do instead.
static func service_share(w: Dictionary) -> float:
	var x: float = mrr(w) / (C.EARLY * 8.0)
	return 0.4 * x / (x + 4.0) * (1.0 - 0.7 * service_cover(w)) * (1.0 - Founder.fx(w, "service"))

const SERVICE := {"support": 0.45, "finance": 0.15, "legal": 0.15, "security": 0.15, "infra": 0.1}

static func service_cover(w: Dictionary) -> float:
	var s := 0.0
	for d in SERVICE:
		s += SERVICE[d] * clampf(Staff.eff(w, d), 0.0, 1.0) if w.depts[d].open else 0.0
	return s

static func fit_of(w: Dictionary, p: Dictionary) -> float:
	var now := Models.fit(Rnd.model(w, int(p.model)), p.segment)
	if p.has("roll"):
		now = lerpf(now, Models.fit(Rnd.model(w, int(p.roll.to)), p.segment), p.roll.part)
	return now

# ---------- new versions, step by step ----------

const STEPS := [0.05, 0.25, 0.5, 1.0]
const STEP_DAYS := 7
const DUEL_DAYS := 30

static func uses(p: Dictionary, model_id: int) -> bool:
	return int(p.model) == model_id or p.has("roll") and int(p.roll.to) == model_id

## Part of a product's customers that a model answers.
static func part_on(p: Dictionary, model_id: int) -> float:
	var part: float = p.roll.part if p.has("roll") else 0.0
	return part if p.has("roll") and int(p.roll.to) == model_id else (1.0 - part if int(p.model) == model_id else 0.0)

## how: "steps" gives the new model to 5%, 25%, 50% and then all customers, a week each, and goes back when a
## fault shows. "duel" lets both answer half of the customers for a month and keeps the better one.
static func roll_out(w: Dictionary, id: int, model_id: int, how: String) -> String:
	var p := find(w, id)
	var m := Rnd.model(w, model_id)
	if p.is_empty() or p.stage != "live":
		return "That product is no longer sold."
	if m.is_empty() or m.retired:
		return "A product needs a model that passed evaluation."
	if int(p.model) == model_id:
		return "The product already uses that model."
	if p.has("roll"):
		return "Finish the present change first."
	if not how in ["steps", "duel"]:
		return "Choose a different setting."
	p["roll"] = {"to": model_id, "part": STEPS[0] if how == "steps" else 0.5, "how": how, "day": w.day, "since": w.day}
	Hosting.ensure(w, model_id)
	World.news(w, "products", "{product}: {part} of all customers now use {model}.", {"product": p.name, "part": T.pct(p.roll.part), "model": Models.full_name(m)})
	return ""

static func roll_on(w: Dictionary, id: int) -> String:
	var p := find(w, id)
	if not p.has("roll"):
		return "Nothing is being changed."
	var next := 1.0
	for x in STEPS:
		if x > p.roll.part + 0.001:
			next = x
			break
	if next >= 1.0:
		return change_model(w, id, int(p.roll.to))
	p.roll.part = next
	p.roll.since = w.day
	return ""

static func roll_back(w: Dictionary, id: int) -> String:
	var p := find(w, id)
	if not p.has("roll"):
		return "Nothing is being changed."
	var to := int(p.roll.to)
	p.erase("roll")
	Hosting.tidy(w, to)
	return ""

static func _rolls(w: Dictionary) -> void:
	for p in live(w):
		if p.has("roll"):
			var m := Rnd.model(w, int(p.roll.to))
			if m.is_empty() or m.retired:
				roll_back(w, int(p.id))
			elif p.roll.how == "duel" and int(w.day) - int(p.roll.day) >= DUEL_DAYS:
				_judge(w, p, m)
			elif p.roll.how == "steps" and int(w.day) - int(p.roll.since) >= STEP_DAYS:
				roll_on(w, int(p.id))
		_faults(w, p)

static func _judge(w: Dictionary, p: Dictionary, m: Dictionary) -> void:
	var old := Rnd.model(w, int(p.model))
	var a: float = Models.fit(old, p.segment)
	var b: float = Models.fit(m, p.segment) - (12.0 * m.get("fault", 0.0))
	p.ux = minf(98.0, p.ux + 1.2) # half a million small decisions teach the team something
	World.news(w, "products", "{product}: after a month {winner} is ahead with {a} against {b}.", {"product": p.name, "winner": Models.full_name(m if b > a else old), "a": T.dec(maxf(a, b), 0), "b": T.dec(minf(a, b), 0)})
	if b > a:
		change_model(w, int(p.id), int(m.id))
	else:
		roll_back(w, int(p.id))

## Some models have a fault that no test found. Customers find it within some days.
static func _faults(w: Dictionary, p: Dictionary) -> void:
	for id in [int(p.model)] + ([int(p.roll.to)] if p.has("roll") else []):
		var m := Rnd.model(w, id)
		var bad: float = m.get("fault", 0.0)
		if bad <= 0.0:
			continue
		var part := part_on(p, id)
		if not m.get("known", false):
			if R.chance(w, 0.16 if part > 0.0 else 0.0):
				m["known"] = true
				p.satisfaction = maxf(0.0, p.satisfaction - 16.0 * bad * part)
				World.fame(w, -3.0 * bad * part)
				World.news(w, "alert", "{model} has a fault: it {what}. {part} of the customers of {product} noticed.", {"model": Models.full_name(m), "what": "=" + Models.FAULTS[int(m.id) % Models.FAULTS.size()], "part": T.pct(part), "product": p.name})
				if p.has("roll") and int(p.roll.to) == id and p.roll.how == "steps":
					roll_back(w, int(p.id))
		else:
			p.satisfaction = maxf(0.0, p.satisfaction - 0.35 * bad * part)

## How well the model does what this market needs, with what research adds to such products.
static func model_fit(w: Dictionary, p: Dictionary) -> float:
	var c := fit_of(w, p)
	match p.segment:
		"image", "audio": c += Rnd.effect(w, "media")
		"robotics": c += Rnd.effect(w, "robot")
		"healthcare": c += Rnd.effect(w, "health")
	return c

static func quality(w: Dictionary, p: Dictionary) -> float:
	return 0.74 * model_fit(w, p) + 0.26 * (p.ux + Rnd.effect(w, "ux"))

static func daily(w: Dictionary) -> void:
	_rolls(w)
	var hands: float = Staff.out(w, "software") + 0.6 * Staff.out(w, "product")
	var building: Array = w.products.filter(func(p): return p.stage == "building")
	var contracts := Contracts.share(w)
	Contracts.work(w, hands * contracts)
	hands *= 1.0 - contracts
	for p in building:
		p.work_done += hands / building.size() + Tasks.extra(w, "product", int(p.id))
		if p.work_done >= p.work:
			p.stage = "live"
			p.launched = w.day
			Hosting.ensure(w, int(p.model))
			p.ux = clampf(Staff.avg_skill(w, "software") * 0.5 + Staff.avg_skill(w, "product") * 0.35 + 8.0 + R.normal(w) * 3.0, 15.0, 95.0)
			w.stats.projects = int(w.stats.projects) + 1
			World.fame(w, 2.5)
			World.news(w, "products", "{product} is on sale in the market {market}.", {"product": p.name, "market": "=" + C.SEGMENTS[p.segment].name})
			World.timeline(w, "{product} is on sale in the market {market}.", {"product": p.name, "market": "=" + C.SEGMENTS[p.segment].name})
			Progress.award(w, "first_launch")
	var list := live(w)
	for p in list:
		# expectations rise all the time; spare hands keep the product fresh
		var care: float = hands * (0.35 if building else 1.0) / list.size()
		p.ux = clampf(p.ux - 0.03 + care * 0.045 * (1.0 - p.ux / 100.0), 10.0, 98.0)

static func monthly(w: Dictionary) -> void:
	var sum := {"day": w.day, "requests": 0.0, "tokens": 0.0, "income": 0.0, "cost": 0.0, "customers": 0.0, "lost": 0.0, "uptime": Hosting.uptime(w), "latency": 0.0}
	for p in live(w):
		var cost := month_cost(w, p)
		var d := Hosting.of_model(w, int(p.model))
		sum.requests += p.month_requests
		sum.tokens += p.month_tokens
		sum.income += p.month_income
		sum.cost += cost
		sum.customers += p.customers
		sum.lost += p.month_lost
		sum.latency += d.get("latency", 0.0) * p.month_requests
		p.rep = lerpf(p.rep, clampf(p.satisfaction + (4.0 if p.churn < 0.03 else -4.0), 0.0, 100.0), 0.14)
		p.churn = p.month_lost / maxf(1.0, p.customers + p.month_lost)
		p.history.append({"day": w.day, "customers": p.customers, "mrr": p.customers * pay_per_customer(w, p), "satisfaction": p.satisfaction, "added": p.month_added, "lost": p.month_lost, "quality": quality(w, p), "requests": p.month_requests, "tokens": p.month_tokens, "income": p.month_income, "cost": cost, "rep": p.rep})
		if p.history.size() > 120:
			p.history.pop_front()
		for k in ["month_added", "month_lost", "month_tokens", "month_requests", "month_income"]:
			p[k] = 0.0
	if sum.requests > 0.0:
		sum.latency /= sum.requests
		w.api_stats.append(sum)
		if w.api_stats.size() > 240:
			w.api_stats.pop_front()
