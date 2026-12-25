class_name Hosting
extends RefCounted
## The deployment centre: each model in use runs on a simulated service with
## its own computing, speed, limits and safety net. Services can fail, and
## somebody has to decide what to do. No real server or address is involved.

const LOAD := 2.2 # computing for 1,000 customers, against the figure of the model itself
const MONTH_REQUEST_FEE := 0.00012 # credits for each request: gateway, monitoring, support tools

static func find(w: Dictionary, id: int) -> Dictionary:
	for d in w.deployments:
		if int(d.id) == id:
			return d
	return {}

static func of_model(w: Dictionary, model_id: int) -> Dictionary:
	for d in w.deployments:
		if int(d.model) == model_id:
			return d
	return {}

static func products(w: Dictionary, d: Dictionary) -> Array:
	return w.products.filter(func(p): return p.stage == "live" and Products.uses(p, int(d.model)))

static func deploy(w: Dictionary, model_id: int) -> String:
	var m := Rnd.model(w, model_id)
	if m.is_empty() or m.retired:
		return "A product needs a model that passed evaluation."
	if not of_model(w, model_id).is_empty():
		return "That model already runs."
	w.deployments.append({"id": World.id(w), "model": model_id, "name": "%s %s" % [m.name, m.version], "since": w.day, "mode": "auto", "cu": 0.0, "tier": "standard" if int(w.co.stage) >= 1 else "basic", "speed": "balanced", "limit": "normal",
		"latency": 0.0, "load": 0.0, "need": 0.0, "got": 0.0, "requests": 0.0, "tokens": 0.0, "month_down": 0.0, "month_days": 0, "month_requests": 0.0, "month_tokens": 0.0, "month_latency": 0.0, "uptime": 100.0, "good_days": 0, "history": [], "auto": false})
	return ""

## A product can't run without its model: the first one that needs it starts the service.
static func ensure(w: Dictionary, model_id: int) -> void:
	if of_model(w, model_id).is_empty():
		if deploy(w, model_id) == "":
			w.deployments[-1].auto = true
			World.news(w, "hosting", "{name} is now running on our servers.", {"name": w.deployments[-1].name})

## A service that started by itself ends by itself when no product needs it any more.
static func tidy(w: Dictionary, model_id: int) -> void:
	var d := of_model(w, model_id)
	if not d.is_empty() and d.auto and d.mode == "auto" and not w.products.any(func(p): return p.stage != "retired" and Products.uses(p, model_id)):
		drop(w, model_id)

static func drop(w: Dictionary, model_id: int) -> void:
	var d := of_model(w, model_id)
	if not d.is_empty():
		w.deployments.erase(d)
		w.outages = w.outages.filter(func(o): return int(o.dep) != int(d.id) or o.state != "open")

static func stop(w: Dictionary, id: int) -> String:
	var d := find(w, id)
	if d.is_empty():
		return "That service no longer runs."
	if w.products.any(func(p): return p.stage != "retired" and Products.uses(p, int(d.model))):
		return "A product still uses this model."
	drop(w, int(d.model))
	return ""

static func set_option(w: Dictionary, id: int, key: String, value: String) -> String:
	var d := find(w, id)
	if d.is_empty():
		return "That service no longer runs."
	var table: Dictionary = {"tier": Ai.TIERS, "speed": Ai.SPEEDS, "limit": Ai.LIMITS}.get(key, {})
	if not table.has(value):
		return "Choose a different setting."
	if int(table[value].get("stage", 0)) > int(w.co.stage):
		return "That safety level opens at a later company stage."
	if w.infra.regions.size() < int(table[value].get("regions", 0)):
		return "Open an office in a second region first."
	d[key] = value
	return ""

## cu 0: takes what customers need. Anything else is kept free for this service, used or not.
static func set_cards(w: Dictionary, id: int, cu: float) -> String:
	var d := find(w, id)
	if d.is_empty():
		return "That service no longer runs."
	if cu < 0.0 or cu > Infra.capacity(w):
		return "The company doesn't have that much computing."
	d.cu = cu
	d.mode = "auto" if cu <= 0.0 else "fixed"
	return ""

# ---------- load ----------

static func use_of(p: Dictionary) -> float:
	return C.SEGMENTS[p.segment].usage * Products.plan(p).use

## {need, want, by: {deployment: {need, want}}}: need is what customers ask for, want is what the service takes.
static func needs(w: Dictionary) -> Dictionary:
	var out := {"need": 0.0, "want": 0.0, "by": {}}
	var eff := Infra.serve_eff(w)
	for d in w.deployments:
		var m := Rnd.model(w, int(d.model))
		if m.is_empty():
			continue
		var load := 0.0
		for p in w.products:
			if p.stage == "live" and Products.uses(p, int(d.model)):
				load += Products.part_on(p, int(d.model)) * p.customers / 1000.0 * use_of(p) * C.PRODUCT_KINDS[p.kind].use * LOAD
		load *= Models.serve_cost(m) / eff * Ai.TIERS[d.tier].extra * Ai.SPEEDS[d.speed].extra * Ai.LIMITS[d.limit].use * (1.0 - Net.cached(w)) * (0.84 if d.get("cache", false) else 1.0)
		var want: float = load if d.mode == "auto" else d.cu
		out.by[d.id] = {"need": load, "want": want}
		out.need += load
		out.want += want
	var rented := Cloud.rented_cu(w)
	if rented > 0.0:
		out.by["tenants"] = {"need": rented, "want": rented}
		out.need += rented
		out.want += rented
	var own := Crew.cu(w) # models that work for the company itself
	if own > 0.0:
		out.by["crew"] = {"need": own, "want": own}
		out.need += own
		out.want += own
	return out

static func outage(w: Dictionary, dep_id: int) -> Dictionary:
	for o in w.outages:
		if o.state == "open" and int(o.dep) == dep_id:
			return o
	return {}

## Part of a product's requests that go wrong today, 0..1.
static func short(w: Dictionary, p: Dictionary, split: Dictionary) -> float:
	var d := of_model(w, int(p.model))
	if d.is_empty():
		return 1.0
	var o := outage(w, int(d.id))
	var need: float = d.need
	var lacking: float = clampf(1.0 - split.by.get(d.id, 0.0) / need, 0.0, 1.0) if need > 0.0 else 0.0
	if d.get("burst", false): # rented computing for the busiest hours
		lacking *= 0.25
	return maxf(lacking, o.get("share", 0.0))

## What a service pays today for computing that it rents by the hour.
static func burst_cost(w: Dictionary, d: Dictionary) -> float:
	return maxf(0.0, d.need - d.got) * 0.75 * Infra.cu_price(w) * 1.9 / 30.0 if d.get("burst", false) else 0.0

static func set_flag(w: Dictionary, id: int, key: String, on: bool) -> String:
	var d := find(w, id)
	if d.is_empty():
		return "That service no longer runs."
	if not key in ["burst", "cache"]:
		return "Choose a different setting."
	d[key] = on
	return ""

## Answer time in simulated milliseconds.
## way: how far customers are from the machines, for whoever knows it already.
static func latency(w: Dictionary, d: Dictionary, way := -1.0) -> float:
	var m := Rnd.model(w, int(d.model))
	if m.is_empty():
		return 0.0
	var crowded: float = 1.0 + 1.6 * pow(clampf(d.load, 0.0, 1.6), 3.0)
	var far := (Net.far(w) if way < 0.0 else way) - (0.1 if w.infra.edge > 0.0 else 0.0) - (0.06 if d.get("cache", false) else 0.0)
	return 170.0 * pow(Models.serve_cost(m), 0.38) * Ai.SPEEDS[d.speed].wait * crowded * far

static func month_cost(w: Dictionary) -> float:
	var s := 0.0
	for d in w.deployments:
		s += Ai.TIERS[d.tier].fee + d.requests * 30.0 * MONTH_REQUEST_FEE
	return s * w.cfg.costs + Net.month(w)

## What one deployment costs in a month: its computing and its fees.
static func cost_of(w: Dictionary, d: Dictionary) -> float:
	return maxf(d.got, d.cu if d.mode == "fixed" else 0.0) * Infra.cu_cost(w) + (Ai.TIERS[d.tier].fee + d.requests * 30.0 * MONTH_REQUEST_FEE) * w.cfg.costs

static func daily(w: Dictionary) -> void:
	if w.deployments.is_empty():
		return
	var asks := needs(w)
	var got: Dictionary = Infra.split(w).by
	var care := Staff.eff(w, "infra")
	var way := Net.far(w) # the same for all of them
	var smooth := Net.smooth(w)
	var steady := Infra.steady(w)
	for d in w.deployments:
		d.need = asks.by.get(d.id, {"need": 0.0}).need
		d.got = got.get(d.id, 0.0)
		# without a reserve the queue grows; an automatic service keeps a little free
		d.load = 0.62 if d.need <= 0.0 else clampf(d.need / maxf(0.001, d.got) * (0.72 if d.mode == "auto" else 0.9) * smooth, 0.05, 2.0)
		if d.get("burst", false):
			Fin.post(w, "hosting", -burst_cost(w, d))
			d.load = minf(d.load, 0.95)
		d.latency = latency(w, d, way)
		var requests := 0.0
		for p in w.products:
			if p.stage == "live" and Products.uses(p, int(d.model)):
				requests += p.usage * Products.part_on(p, int(d.model))
		d.requests = requests
		d.tokens = requests * Ai.TOKENS_PER_REQUEST
		var o := outage(w, int(d.id))
		if o.is_empty():
			d.good_days = int(d.good_days) + 1
			if int(d.good_days) >= 180 and requests > 0.0:
				Progress.award(w, "uptime")
			if requests > 0.0:
				var strain: float = 1.0 + 2.5 * maxf(0.0, d.load - 0.95)
				var risk: float = 0.0032 * (1.2 - 0.9 * care) * Ai.TIERS[d.tier].risk * strain * (1.0 - 0.6 * steady) * w.cfg.events
				if R.chance(w, risk):
					_fail(w, d)
		else:
			o.left -= 1.0
			o.lost += requests * o.share
			d.month_down += o.share * 0.45
			if o.left <= 0.0:
				_solve(w, o, "The infrastructure team got {name} running again.")
		d.month_days = int(d.month_days) + 1
		d.month_requests += requests
		d.month_tokens += d.tokens
		d.month_latency += d.latency
		w.stats["tokens"] = w.stats.get("tokens", 0.0) + d.tokens
		if w.stats.tokens >= 1e12:
			Progress.award(w, "tokens")

static func _fail(w: Dictionary, d: Dictionary, why := "") -> void:
	var pool := []
	for k in Ai.CAUSES:
		for i in ({"attack": 0, "update": 3, "overload": 4 if d.load > 0.9 else 1, "network": 2, "disk": 1}.get(k, 1 if Infra.cards(w) > 0 else 0)):
			pool.append(k)
	var cause: String = R.pick(w, pool) if why == "" else why
	var o := {"id": World.id(w), "dep": d.id, "name": d.name, "cause": cause, "day": w.day, "share": R.between(w, 0.3, 0.95), "left": ceilf(Ai.CAUSES[cause].days * R.between(w, 0.7, 1.6) * (1.6 - Staff.eff(w, "infra")) * (1.0 - 0.3 * Centre.watch(w))), "lost": 0.0, "state": "open", "tried": [], "ended": 0, "fix": ""}
	w.outages.append(o)
	if w.outages.size() > 80:
		w.outages.pop_front()
	d.good_days = 0
	World.fame(w, -0.6 * o.share * (1.0 + minf(2.0, Products.customers(w) / 100000.0)))
	World.news(w, "alert", "{name} is down: {cause}. Decide what to do in the deployment centre.", {"name": d.name, "cause": "=" + Ai.CAUSES[cause].name})

static func _solve(w: Dictionary, o: Dictionary, text: String) -> void:
	o.state = "solved"
	o.ended = w.day
	World.news(w, "hosting", text, {"name": o.name})

static func fix_cost(w: Dictionary, o: Dictionary, how: String) -> float:
	var d := find(w, int(o.dep))
	match how:
		"cloud": return 400.0 + d.get("need", 0.0) * Infra.cu_price(w) / 30.0 * 6.0
		"experts": return 2500.0 * [1.0, 2.0, 5.0, 14.0, 40.0, 80.0][int(w.co.stage)] * w.cfg.costs
	return 0.0

static func fix(w: Dictionary, outage_id: int, how: String) -> String:
	for o in w.outages:
		if int(o.id) != outage_id or o.state != "open":
			continue
		if not Ai.FIXES.has(how):
			return "Choose a different setting."
		if o.tried.has(how):
			return "You already tried that."
		var cost := fix_cost(w, o, how)
		if not Fin.can_pay(w, cost):
			return "There isn't enough cash for that."
		if cost > 0.0:
			Fin.post(w, "hosting", -cost)
			Fin.record(w, "hosting", -cost, "Outage of {name}: {fix}", {"name": o.name, "fix": "=" + Ai.FIXES[how].name})
		o.tried.append(how)
		var luck: float = {"restart": Ai.CAUSES[o.cause].restart, "cloud": 0.93, "experts": 0.98}[how]
		if R.chance(w, luck):
			o.fix = how
			_solve(w, o, "{name} is running again.")
			return ""
		if how == "restart" and R.chance(w, 0.3):
			o.left += 1.0
		return "That didn't help. {name} is still down.".replace("{name}", o.name)
	return "That outage is already over."

## Uptime this month in per cent, over all services with customers.
static func uptime(w: Dictionary) -> float:
	var s := 0.0
	var n := 0.0
	for d in w.deployments:
		if d.requests > 0.0 and int(d.month_days) > 0:
			s += (100.0 - 100.0 * d.month_down / 30.0) * d.requests
			n += d.requests
	return s / n if n > 0.0 else 100.0

static func monthly(w: Dictionary) -> void:
	for d in w.deployments:
		var n: float = maxf(1.0, d.month_days)
		d.uptime = clampf(100.0 - 100.0 * d.month_down / n, 0.0, 100.0)
		d.history.append({"day": w.day, "uptime": d.uptime, "latency": d.month_latency / n, "requests": d.month_requests, "tokens": d.month_tokens, "need": d.need, "got": d.got, "cost": cost_of(w, d)})
		if d.history.size() > 60:
			d.history.pop_front()
		for k in ["month_down", "month_requests", "month_tokens", "month_latency"]:
			d[k] = 0.0
		d.month_days = 0
