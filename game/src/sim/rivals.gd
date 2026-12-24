class_name Rivals
extends RefCounted
## Eight fictional competitors. Each one earns, spends, hires, buys computing,
## trains and releases models, sets prices, expands and answers the player's
## successes by its own strategy. They follow rules; none of them is a real AI.

const PHASES := [[0.0, "Research"], [0.35, "Collecting data"], [0.5, "Training"], [0.9, "Evaluation"]]

static func fresh(w: Dictionary) -> Array:
	var out := []
	for d in C.RIVALS:
		if Era.start < Era.LAST and int(d.founded) >= Era.start:
			continue # comes later: see arrive()
		var part := _part(d)
		var r := {"id": d.id, "name": d.name, "alive": true, "cash": d.cash * part * R.between(w, 0.9, 1.1), "staff": maxf(12.0, d.staff * part), "gpu": maxf(6.0, d.gpu * part), "cap": minf(d.cap, roof({"models": []}, d)) * w.cfg.rival, "rep": d.rep,
			"progress": R.f(w) * 0.6, "version": 1 + R.integer(w, 0, 3), "products": {}, "valuation": 0.0, "history": [], "log": [], "mood": 1.0}
		for s in d.focus:
			if Era.open(C.SEGMENTS[s]):
				r.products[s] = {"price": d.price * R.between(w, 0.95, 1.05), "customers": 0.0, "since": 0}
		equip(w, r)
		out.append(r)
	return out

## How large a rival's markets are today, against 2027.
static func _part(d: Dictionary) -> float:
	if Era.start >= Era.LAST:
		return 1.0
	var now := 0.0
	var full := 0.0
	for s in d.focus:
		var x: Dictionary = C.SEGMENTS[s]
		full += x.accounts * x.price
		now += x.accounts * x.price * Era.reach(s, Era.year) * Era.price
	return now / full

## The best model a rival can have in its time. Whoever is far ahead shows the others the way.
static func roof(w: Dictionary, d: Dictionary) -> float:
	var near: float = 0.93 + 0.12 * alarm(w) * (1.0 if d.cap >= 41.0 else 0.45)
	return maxf(Era.ceiling, Rnd.best_capability(w) * near) * (0.78 + 0.22 * d.cap / 46.0)

## How much the player's company frightens the others: 0 for a small one, 1 and more for the one to beat.
## It follows from the share of the world's revenue and the lead in capability, and moves slowly.
static func alarm(w: Dictionary) -> float:
	return w.co.get("alarm", 0.0) if w.has("co") else 0.0 # while a world is being made

static func alarm_goal(w: Dictionary) -> float:
	var known := smoothstep(C.EARLY * 3.0, C.EARLY * 20.0, Products.mrr(w))
	var lead: float = maxf(0.0, Rnd.best_capability(w) - Market.best_rival_capability(w)) / 24.0
	return clampf(Market.player_share(w) * 4.5 + lead, 0.0, 1.0) * known * World.level(w, "chase")

## A corporation from another trade enters the player's markets.
static func enter(w: Dictionary, d: Dictionary) -> void:
	var part: float = maxf(0.02, minf(1.0, _part(d) if Era.start < Era.LAST and Era.year < Era.start + 1.0 else Market.world_income(w) / 4e8))
	var r := {"id": d.id, "name": d.name, "alive": true, "cash": maxf(d.cash * part, w.fin.cash * 1.5), "staff": maxf(120.0, d.staff * part), "gpu": maxf(60.0, d.gpu * part), "cap": roof(w, d) * 0.97, "rep": d.rep,
		"progress": 0.4, "version": 1, "products": {}, "valuation": 0.0, "history": [], "log": [], "mood": 1.0}
	for p in Products.live(w):
		r.products[p.segment] = {"price": d.price, "customers": 0.0, "since": w.day}
	for s in d.focus:
		if r.products.size() < 4 and Era.open(C.SEGMENTS[s]):
			r.products[s] = {"price": d.price, "customers": 0.0, "since": w.day}
	equip(w, r)
	r.valuation = Invest.value_of(0.0, 0.0, r.cash, r.cap, r.staff)
	w.rivals.append(r)
	_say(w, r, "{rival} wants its part of this business too, and enters your markets with {cash}.", {"cash": T.money(r.cash)})
	World.timeline(w, "A giant enters the business: {rival}.", {"rival": d.name})

## A rival that is founded while the player's company already exists.
static func arrive(w: Dictionary, d: Dictionary) -> void:
	var r := {"id": d.id, "name": d.name, "alive": true, "cash": 14e6 * R.between(w, 0.8, 1.2), "staff": 16.0, "gpu": 12.0, "cap": roof(w, d) * 0.8 * w.cfg.rival, "rep": 14.0,
		"progress": 0.0, "version": 1, "products": {}, "valuation": 0.0, "history": [], "log": [], "mood": 1.0}
	for s in d.focus:
		if Era.open(C.SEGMENTS[s]):
			r.products[s] = {"price": d.price, "customers": 0.0, "since": w.day}
	equip(w, r)
	r.valuation = Invest.value_of(0.0, 0.0, r.cash, r.cap, r.staff)
	w.rivals.append(r)
	_say(w, r, "A new rival was founded: {rival}.", {})
	World.timeline(w, "A new rival was founded: {rival}.", {"rival": d.name})

static func daily(w: Dictionary) -> void:
	if Era.start >= Era.LAST or w.rivals.size() >= C.RIVALS.size() and C.RIVALS.all(func(d): return not find(w, d.id).is_empty()):
		return
	for d in C.RIVALS:
		if Era.year >= d.founded + (d.id.length() * 5 % 12) / 12.0 and find(w, d.id).is_empty():
			arrive(w, d)

## What a rival needs besides the basics; also completes rivals of earlier game versions.
static func equip(w: Dictionary, r: Dictionary) -> void:
	r.merge({"talent": 1.0, "push": 1.0, "push_until": 0, "answered": -999, "spent": 0.0, "models": [], "gpu_seen": r.gpu})
	if r.models.is_empty():
		_model(w, r, costs(w, r) * 5.0)

## A rival's new model, with strengths that follow from the markets it cares about.
static func _model(w: Dictionary, r: Dictionary, cost: float) -> void:
	var skills := {}
	var focus: Array = info(r.id).focus
	for k in Ai.DIMS:
		var pull := 0.0
		for seg in focus:
			var top := 0.0
			for x in Ai.SEGMENT_DIMS[seg].values():
				top = maxf(top, x)
			pull = maxf(pull, Ai.SEGMENT_DIMS[seg].get(k, 0.0) / top)
		skills[k] = maxf(1.0, r.cap - 0.8 + 4.4 * pull + R.normal(w) * 1.1 + {"turkish": -5.0, "languages": -1.0, "english": 1.0}.get(k, 0.0))
	r.models.append({"name": Ai.FAMILIES[r.id], "version": "%d.0" % int(r.version), "params": _params(r.cap), "capability": r.cap, "skills": skills, "day": w.day, "cost": cost, "tested": false, "gloss": R.between(w, 0.8, 4.0)})
	if r.models.size() > 12:
		r.models.pop_front()

## About how large a model of that capability is.
static func _params(cap: float) -> float:
	var base: float = 20.0 + (cap - 25.0) * 0.85
	var a: Array = Ai.ANCHORS
	for i in range(1, a.size()):
		if base <= a[i].base or i == a.size() - 1:
			return _tidy(clampf(a[i - 1].p * pow(a[i].p / a[i - 1].p, (base - a[i - 1].base) / (a[i].base - a[i - 1].base)), 0.1, 4000.0) / Era.size)
	return 1.0

static func _tidy(x: float) -> float:
	var step := pow(10.0, floorf(log(x) / log(10.0)) - 1.0)
	return roundf(x / step) * step

static func fit(r: Dictionary, seg: String) -> float:
	return Models.fit(r.models[-1], seg)

## What a rival says its model scores. Its own tests are kind to it until someone else checks.
static func claimed(r: Dictionary, dim: String) -> float:
	var m: Dictionary = r.models[-1]
	return Models.score(m.skills[dim] + (0.0 if m.tested else m.gloss))

## How strongly all rivals together pull at customers, over all their markets.
static func rival_weight_of(w: Dictionary) -> float:
	var s := 0.0
	for r in w.rivals:
		for seg in r.products:
			s += Market.rival_weight(w, r, seg) if r.alive else 0.0
	return s

static func best_score(w: Dictionary, dim: String) -> float:
	var b := 0.0
	for r in w.rivals:
		if r.alive:
			b = maxf(b, Models.score(r.models[-1].skills[dim]))
	return b

## Pays a laboratory to test a rival's model: the real figures instead of the advertised ones.
static func test(w: Dictionary, id: String) -> String:
	var r := find(w, id)
	if r.is_empty() or not r.alive:
		return "That company no longer exists."
	if r.models[-1].tested:
		return "An independent laboratory already tested this model."
	var cost := Models.test_cost(w)
	if not Fin.can_pay(w, cost):
		return "There isn't enough cash for that."
	Fin.post(w, "models", -cost)
	Fin.record(w, "models", -cost, "Independent test of {model} {version}", {"model": r.models[-1].name, "version": r.models[-1].version})
	r.models[-1].tested = true
	return ""

static func phase(r: Dictionary) -> String:
	var out := "Research"
	for p in PHASES:
		if r.progress >= p[0]:
			out = p[1]
	return out

static func researchers(r: Dictionary) -> float:
	return r.staff * clampf(0.3 * C.STRATEGY[info(r.id).strategy].research * r.talent, 0.12, 0.6)

static func technology(cap: float) -> float:
	return clampf(1.0 + (cap - 12.0) / 9.5, 1.0, 10.0)

static func info(id: String) -> Dictionary:
	for d in C.RIVALS + C.GIANTS + C.SPINOFFS:
		if d.id == id:
			return d
	return {}

static func find(w: Dictionary, id: String) -> Dictionary:
	for r in w.rivals:
		if r.id == id:
			return r
	return {}

static func costs(w: Dictionary, r: Dictionary) -> float:
	return r.staff * 13500.0 + r.gpu * 330.0 * World.mod(w, "compute")

static func _say(w: Dictionary, r: Dictionary, text: String, vars: Dictionary, loud := true) -> void:
	vars["rival"] = r.name
	r.log.push_front({"day": w.day, "text": text, "vars": vars})
	if r.log.size() > 14:
		r.log.pop_back()
	if loud:
		World.news(w, "rivals", text, vars)

## Research runs every week; a finished cycle becomes a new model.
static func weekly(w: Dictionary) -> void:
	var fear := alarm(w)
	for r in w.rivals:
		if not r.alive:
			continue
		var st: Dictionary = C.STRATEGY[info(r.id).strategy]
		if int(w.day) >= int(r.push_until):
			r.push = 1.0
		r.spent += costs(w, r) / 4.3 * 0.45
		var pace: float = 0.027 * st.research * r.talent * w.cfg.rival * (0.65 + minf(0.6, r.gpu / 9000.0) + minf(0.35, r.staff / 2600.0)) * R.between(w, 0.6, 1.4) * World.mod(w, "science") * (1.0 + 0.9 * fear) * Pacts.block(w)
		r.progress += pace
		if r.progress >= 1.0:
			r.progress -= 1.0
			var lead := maxf(Market.best_rival_capability(w), Rnd.best_capability(w) * (0.9 + 0.14 * fear) if fear > 0.0 else 0.0)
			# leaders push the limit slowly; followers catch up faster
			var step: float = (2.6 + (lead - r.cap) * 0.16) * st.research * R.between(w, 0.7, 1.35) * clampf((132.0 - r.cap) / 80.0, 0.12, 1.0)
			if Era.start < Era.LAST: # nobody is far ahead of the time
				step = clampf(roof(w, info(r.id)) - r.cap, 0.4, step)
			r.cap += step
			r.version = int(r.version) + 1
			r.rep = clampf(r.rep + step * 0.35, 0.0, 100.0)
			_model(w, r, r.spent)
			r.spent = 0.0
			_say(w, r, "{rival} released {model} {version} with a capability of {cap}.", {"model": r.models[-1].name, "version": r.models[-1].version, "cap": roundi(r.cap)}, step > 1.4)

static func monthly(w: Dictionary) -> void:
	w.co["alarm"] = lerpf(alarm(w), alarm_goal(w), 0.2)
	var fear := alarm(w)
	for d in C.GIANTS:
		if fear >= d.alarm and find(w, d.id).is_empty() and w.rivals.all(func(r): return not r.id in ["vastora", "nordhelm"] or r.history.size() >= 18):
			enter(w, d)
			break
	_tempt(w, fear)
	for r in w.rivals:
		if not r.alive:
			continue
		var d := info(r.id)
		var st: Dictionary = C.STRATEGY[d.strategy]
		var income := Market.rival_income(r)
		var cost := costs(w, r)
		var profit := income - cost
		r.cash += profit * (0.8 if profit > 0.0 else 1.0)
		var months: float = 99.0 if profit >= 0.0 else r.cash / -profit
		# grow with the money there is, shrink before it runs out
		if months > 14.0:
			var g: float = (clampf(0.012 + maxf(0.0, profit) / maxf(1.0, cost) * 0.05, 0.0, 0.05) + 0.02 * fear) * R.between(w, 0.5, 1.5)
			r.staff *= 1.0 + g
			var buy: float = maxf(0.0, r.cash) * 0.02 * st.research / (9000.0 * World.mod(w, "gpu"))
			r.gpu += buy
			r.cash -= buy * 9000.0 * World.mod(w, "gpu")
			if r.gpu > r.gpu_seen * 1.6:
				r.gpu_seen = r.gpu
				_say(w, r, "{rival} opened a new data centre. It now has {n} units of computing.", {"n": T.short(r.gpu)}, false)
			# research leaders look for people when they fall behind
			if r.talent < 1.3 and R.chance(w, 0.05 * st.research + (0.05 if r.cap < Market.best_rival_capability(w) - 6.0 else 0.0)):
				var n: int = maxi(3, roundi(r.staff * R.between(w, 0.02, 0.06)))
				r.staff += n
				r.talent = minf(1.3, r.talent + 0.04)
				_say(w, r, "{rival} hired {n} researchers.", {"n": n}, false)
		elif months < 8.0:
			r.staff *= 0.93
			r.gpu *= 0.97
			if r.staff > 60.0 and R.chance(w, 0.25):
				_say(w, r, "{rival} is cutting jobs to save money.", {})
			# investors rescue a company that still has something
			if months < 4.0 and R.chance(w, 0.5 * World.mod(w, "invest")) and r.cap > Market.best_rival_capability(w) * 0.6:
				var amount: float = cost * R.between(w, 8.0, 14.0)
				r.cash += amount
				_say(w, r, "{rival} raised {amount} from investors.", {"amount": T.money(amount)})
		# investors want somebody to stop the player
		if fear > 0.25 and R.chance(w, 0.1 * fear) and r.cap > Market.best_rival_capability(w) * 0.75:
			var amount: float = cost * R.between(w, 10.0, 18.0)
			r.cash += amount
			_say(w, r, "{rival} raised {amount} from investors.", {"amount": T.money(amount)}, false)
		if r.cash < -cost * 3.0:
			_close(w, r)
			continue
		_prices(w, r, d, st)
		if Pacts.deal(w, r.id, "peace").is_empty():
			_answer(w, r, d)
		if R.chance(w, 0.05 * st.expand) and months > 10.0:
			_expand(w, r)
		r.rep = clampf(lerpf(r.rep, 30.0 + r.cap * 0.6, 0.02) + R.normal(w) * 0.6, 5.0, 98.0)
		r.valuation = Invest.value_of(income, r.history[-6].income if r.history.size() >= 6 else income * 0.93, r.cash, r.cap, r.staff) * World.mod(w, "invest")
		r.history.append({"day": w.day, "income": income, "cap": r.cap, "valuation": r.valuation, "staff": r.staff, "gpu": r.gpu, "share": income / maxf(1.0, Market.world_income(w)), "rep": r.rep})
		if r.history.size() > 120:
			r.history.pop_front()

## A rival offers one of the company's best people more pay: see Staff.offer_ends().
static func _tempt(w: Dictionary, fear: float) -> void:
	if fear < 0.25 or not R.chance(w, 0.3 * fear):
		return
	var rich: Array = w.rivals.filter(func(r): return r.alive and Pacts.deal(w, r.id, "peace").is_empty() and r.cash > costs(w, r) * 6.0)
	var team: Array = w.staff.filter(func(e): return e.role != "ceo" and not e.has("offer"))
	if rich.is_empty() or team.size() < 6:
		return
	team.sort_custom(func(a, b): return Staff.main_skill(a) > Staff.main_skill(b))
	var e: Dictionary = team[R.integer(w, 0, mini(5, team.size() - 1))]
	var r: Dictionary = R.pick(w, rich)
	e["offer"] = {"rival": r.id, "pay": roundf(e.salary * R.between(w, 1.15, 1.35) / 10.0) * 10.0, "until": int(w.day) + 30}
	World.news(w, "alert", "{rival} offers {name} {pay} a month. Match it within 30 days, or {name} may go.", {"rival": r.name, "name": e.name, "pay": T.money(e.offer.pay)})

## Loses customers: cut the price. Leads by far: ask for more.
static func _prices(w: Dictionary, r: Dictionary, d: Dictionary, st: Dictionary) -> void:
	for seg in r.products:
		var p: Dictionary = r.products[seg]
		var before: float = p.get("last", p.customers)
		p["last"] = p.customers
		var change: float = p.customers / maxf(1.0, before) - 1.0
		var old: float = p.price
		if change < 0.004 and R.chance(w, 0.35):
			p.price = maxf(d.price * 0.45, p.price * R.between(w, 0.9, 0.97))
		elif change > 0.03 and R.chance(w, 0.25):
			p.price = minf(d.price * 1.25, p.price * R.between(w, 1.02, 1.06))
		if p.price < old * 0.93:
			_say(w, r, "{rival} cut its prices in the market {market}.", {"market": "=" + C.SEGMENTS[seg].name}, Products.live(w).any(func(x): return x.segment == seg))

## The player takes customers, or suddenly has the better model: each rival answers in its own way.
static func _answer(w: Dictionary, r: Dictionary, d: Dictionary) -> void:
	if int(w.day) - int(r.answered) < lerpf(150.0, 70.0, minf(1.0, alarm(w))):
		return
	var product := {}
	var threat := 0.0
	for p in Products.live(w):
		if not r.products.has(p.segment):
			continue
		var taken: float = p.customers / maxf(1.0, w.market[p.segment].accounts - w.market[p.segment].unserved)
		var t: float = taken + maxf(0.0, Products.fit_of(w, p) - fit(r, p.segment)) * 0.006
		if t > threat:
			threat = t
			product = p
	if product.is_empty() or threat < 0.06 or not R.chance(w, minf(0.8, threat * 3.0)):
		return
	r.answered = w.day
	var seg: String = product.segment
	var vars := {"product": product.name}
	match d.strategy:
		"price", "open":
			r.products[seg].price = maxf(d.price * 0.45, r.products[seg].price * 0.86)
			_say(w, r, "{rival} answers {product} with lower prices.", vars)
		"frontier", "research":
			r.progress += 0.2
			_say(w, r, "{rival} is hurrying its next model because of {product}.", vars)
		"enterprise", "creative":
			r.push = 1.22
			r.push_until = int(w.day) + 120
			_say(w, r, "{rival} started a large campaign against {product}.", vars)
		_:
			for k in Ai.SEGMENT_DIMS[seg]:
				r.models[-1].skills[k] += 2.2
			_say(w, r, "{rival} copied the best ideas of {product}.", vars)

static func _expand(w: Dictionary, r: Dictionary) -> void:
	var open := C.SEGMENTS.keys().filter(func(s): return not r.products.has(s) and Era.open(C.SEGMENTS[s]) and r.cap >= C.SEGMENTS[s].tech - 4.0 and r.rep >= C.SEGMENTS[s].rep - 10.0)
	if open.is_empty():
		return
	var seg: String = R.pick(w, open)
	r.products[seg] = {"price": info(r.id).price, "customers": 0.0, "since": w.day}
	_say(w, r, "{rival} entered the market {market}.", {"market": "=" + C.SEGMENTS[seg].name})

static func _close(w: Dictionary, r: Dictionary) -> void:
	for seg in r.products:
		Market.release(w, seg, r.products[seg].customers)
		r.products[seg].customers = 0.0
	r.alive = false
	r.valuation = 0.0
	_say(w, r, "{rival} ran out of money and closed.", {})
	World.timeline(w, "{rival} ran out of money and closed.", {"rival": r.name})

## A major corporation may buy a rival: its customers and people come along.
static func acquire(w: Dictionary, id: String) -> String:
	var r := find(w, id)
	if r.is_empty() or not r.alive:
		return "That company no longer exists."
	if int(w.co.stage) < 4:
		return "Buying rival companies becomes possible at a later company stage."
	var price: float = acquisition_price(r)
	if not Fin.can_pay(w, price):
		return "There isn't enough cash for that."
	if r.valuation > w.co.valuation * 0.5:
		return "That company is too large to buy."
	Fin.buy_asset(w, "acquisition", price, 120)
	for seg in r.products:
		var mine := Products.live(w).filter(func(p): return p.segment == seg)
		if mine:
			mine[0].customers += r.products[seg].customers * 0.7
			Market.release(w, seg, r.products[seg].customers * 0.3)
		else:
			Market.release(w, seg, r.products[seg].customers)
		r.products[seg].customers = 0.0
	r.alive = false
	r.valuation = 0.0
	World.fame(w, 4.0)
	_say(w, r, "Your company bought {rival}.", {})
	World.timeline(w, "Your company bought {rival}.", {"rival": r.name})
	return ""

static func acquisition_price(r: Dictionary) -> float:
	return maxf(5e6, r.valuation * 1.35)

# ---------- rankings ----------

const BOARDS := {
	"valuation": "Company value", "capability": "Best model", "research": "Research", "revenue": "Revenue",
	"share": "Market share", "innovation": "Innovation", "satisfaction": "Customer satisfaction", "technology": "Technology level", "computing": "Computing",
}

## Every company side by side, the player's first.
static func sheet(w: Dictionary) -> Array:
	var world := maxf(1.0, Market.world_income(w))
	var best := {}
	for m in w.models:
		if not m.retired and (best.is_empty() or m.capability > best.capability):
			best = m
	var prices := 0.0
	var mine := Products.live(w)
	for p in mine:
		prices += p.price / Products.usual_price(p)
	var out := [{"id": "player", "name": w.co.name, "player": true, "model": Models.full_name(best) if best else "", "params": best.get("params", 0.0), "capability": best.get("capability", 0.0), "cost": best.get("total", 0.0), "price": prices / mine.size() if mine else 0.0,
		"income": Products.mrr(w), "share": Market.player_share(w), "research": Rnd.points_per_day(w), "technology": player_technology(w), "computing": Infra.capacity(w)}]
	for r in w.rivals:
		if r.alive:
			var m: Dictionary = r.models[-1]
			var income := Market.rival_income(r)
			var p := 0.0
			for seg in r.products:
				p += r.products[seg].price
			out.append({"id": r.id, "name": r.name, "player": false, "model": Models.full_name(m), "params": m.params, "capability": m.capability, "cost": m.cost, "price": p / maxf(1.0, r.products.size()), "income": income, "share": income / world, "research": _research(r), "technology": technology(r.cap), "computing": r.gpu})
	return out

static func player_technology(w: Dictionary) -> float:
	return 1.0 + 9.0 * w.rnd.done.size() / Rnd.count(w)

static func _research(r: Dictionary) -> float:
	return r.staff * 0.04 * C.STRATEGY[info(r.id).strategy].research * r.talent + r.gpu * 0.004

static func board(w: Dictionary, kind: String) -> Array:
	var rows := []
	var world := maxf(1.0, Market.world_income(w))
	for r in w.rivals:
		if not r.alive:
			continue
		var income := Market.rival_income(r)
		var v := 0.0
		match kind:
			"valuation": v = r.valuation
			"capability": v = r.cap
			"research": v = _research(r)
			"technology": v = technology(r.cap)
			"computing": v = r.gpu
			"revenue": v = income
			"share": v = income / world
			"innovation": v = r.cap - (r.history[-12].cap if r.history.size() >= 12 else info(r.id).cap * w.cfg.rival)
			"satisfaction": v = clampf(52.0 + (r.cap - 40.0) * 0.3 + r.rep * 0.25, 0.0, 98.0)
		rows.append({"id": r.id, "name": r.name, "value": v, "player": false})
	var mine := 0.0
	match kind:
		"valuation": mine = w.co.valuation
		"capability": mine = Rnd.best_capability(w)
		"research": mine = Rnd.points_per_day(w)
		"technology": mine = player_technology(w)
		"computing": mine = Infra.capacity(w)
		"revenue": mine = Products.mrr(w)
		"share": mine = Market.player_share(w)
		"innovation":
			var h: Array = w.fin.history
			mine = Rnd.best_capability(w) - (h[-12].capability if h.size() >= 12 else 0.0)
		"satisfaction":
			var n := 0.0
			for p in Products.live(w):
				mine += p.satisfaction * p.customers
				n += p.customers
			mine = mine / n if n > 0.0 else 0.0
	rows.append({"id": "player", "name": w.co.name, "value": mine, "player": true})
	rows.sort_custom(func(a, b): return a.value > b.value)
	return rows

static func rank(w: Dictionary, kind: String) -> int:
	var rows := board(w, kind)
	for i in rows.size():
		if rows[i].player:
			return i + 1
	return rows.size()
