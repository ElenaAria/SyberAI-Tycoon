class_name Chips
extends RefCounted
## Chips of the company's own. A design goes through engineering, a set of
## masks at the factory and first samples; then it is made in batches, goes
## into the company's racks or is sold to others. Everything is measured
## against the strongest card on the market on the day the design begins.
## A finished design is a card like any other: use() puts it into C.GPUS.

const FROM := 2005.0 # before that nobody builds such chips for computing
const STAGE := 3
const PARTS := {
	"focus": {
		"both": {"name": "For everything", "train": 1.0, "serve": 1.0, "text": "Trains models and answers customers."},
		"serve": {"name": "For answers", "train": 0.35, "serve": 1.75, "text": "Answers customers at almost twice the speed, and is hardly any good for training."},
		"train": {"name": "For training", "train": 1.4, "serve": 0.5, "text": "Trains models faster, and answers customers slowly."},
	},
	"area": {
		"small": {"name": "Small", "power": 0.32, "yield": 0.93, "work": 0.6, "mask": 0.6, "text": "Many fit on a wafer, and few are faulty."},
		"medium": {"name": "Medium", "power": 0.75, "yield": 0.8, "work": 1.0, "mask": 1.0, "text": "A sensible size."},
		"large": {"name": "As large as possible", "power": 1.4, "yield": 0.58, "work": 1.7, "mask": 1.5, "text": "As strong as anything on the market. Nearly half of them are faulty."},
	},
	"node": {
		"old": {"name": "Proven process", "power": 0.72, "watts": 1.3, "yield": 1.12, "mask": 0.35, "risk": 0.5, "text": "Cheap masks and few surprises, but more electricity."},
		"now": {"name": "Present process", "power": 1.0, "watts": 1.0, "yield": 1.0, "mask": 1.0, "risk": 1.0, "text": "What the big makers use today."},
		"next": {"name": "Newest process", "power": 1.32, "watts": 0.74, "yield": 0.72, "mask": 2.3, "risk": 1.8, "text": "Faster and cooler than anything else. Expensive masks, and nobody has much experience."},
	},
	"clock": {
		"cool": {"name": "Calm", "power": 0.84, "watts": 0.64, "fail": 0.7, "text": "Little electricity and heat, and it lasts long."},
		"normal": {"name": "Normal", "power": 1.0, "watts": 1.0, "fail": 1.0, "text": "The usual balance."},
		"fast": {"name": "As fast as it goes", "power": 1.17, "watts": 1.5, "fail": 1.5, "text": "Speed first. It gets hot and breaks sooner."},
	},
	"memory": {
		"little": {"name": "Little memory", "vram": 0.5, "cost": 0.85, "text": "Enough for small models."},
		"usual": {"name": "Usual memory", "vram": 1.0, "cost": 1.0, "text": "As much as other cards have."},
		"much": {"name": "Much memory", "vram": 2.2, "cost": 1.3, "text": "Large models fit onto fewer cards."},
	},
}
const MASK_DAYS := 70
const RESPIN_DAYS := 45
const BATCH_DAYS := 45

static func fresh() -> Dictionary:
	return {"project": {}, "made": [], "orders": [], "sold": 0.0, "history": []}

static func of(w: Dictionary) -> Dictionary:
	return w.get_or_add("chips", fresh())

static func blank() -> Dictionary:
	return {"name": "", "focus": "both", "area": "medium", "node": "now", "clock": "normal", "memory": "usual"}

static func find(w: Dictionary, key: String) -> Dictionary:
	for c in of(w).made:
		if c.key == key:
			return c
	return {}

static func is_own(key: String) -> bool:
	return key.begins_with("own_")

# ---------- the cards of this company, among all others ----------

static var _shown := 0

## Puts this company's chips into the table of cards, and takes those of another company out.
static func use(w: Dictionary) -> void:
	var made: Array = w.get("chips", {}).get("made", [])
	var key := made.map(func(c): return [c.key, c.name, c.cu]).hash() if made else 0
	if key == _shown:
		return
	_shown = key
	for k in C.GPUS.keys():
		if is_own(k):
			C.GPUS.erase(k)
	for c in made:
		C.GPUS[c.key] = {"year": 0.0, "name": c.name, "type": "accel" if c.focus != "both" else "gpu", "cu": c.cu, "vram": c.vram, "bw": c.bw, "watts": c.watts, "price": c.price, "power": c.watts * 0.19, "upkeep": c.price * 0.0007, "fail": c.fail, "train": c.train, "serve": c.serve, "stage": 0, "own": true}

# ---------- what a design is worth ----------

## The strongest ordinary card one can buy today.
static func rival_card(w: Dictionary) -> Dictionary:
	var best := {}
	for k in C.GPUS:
		var g: Dictionary = C.GPUS[k]
		if not is_own(k) and k != "house" and Era.open(g) and (best.is_empty() or g.cu > best.cu):
			best = g
	return best

## How good the engineers are at this: people, topics and earlier chips.
static func skill(w: Dictionary) -> float:
	var team: float = clampf((Staff.avg_skill(w, "research") + Staff.avg_skill(w, "ml") + Staff.avg_skill(w, "infra")) / 3.0 / 60.0, 0.4, 1.3) if Staff.covered(w, "research") else 0.4
	var known := 0.0
	for t in ["batching", "compilers", "own_silicon", "light_chips"]:
		known += 0.05 if w.rnd.done.has(t) else 0.0
	return clampf(0.62 + 0.22 * team + known + 0.05 * minf(3.0, of(w).made.size()), 0.6, 1.25)

static func hands(w: Dictionary) -> float:
	return 0.5 * Staff.out(w, "research") + 0.45 * Staff.out(w, "ml") + 0.35 * Staff.out(w, "infra") + Tasks.extra(w, "chip")

## {cu, vram, bw, watts, train, serve, fail, yield, unit, mask, work, days, risk}: what the design should become.
static func evaluate(w: Dictionary, d: Dictionary) -> Dictionary:
	var r := rival_card(w)
	var a: Dictionary = PARTS.area[d.area]
	var n: Dictionary = PARTS.node[d.node]
	var c: Dictionary = PARTS.clock[d.clock]
	var m: Dictionary = PARTS.memory[d.memory]
	var f: Dictionary = PARTS.focus[d.focus]
	var q := skill(w)
	var out := {"train": f.train, "serve": f.serve}
	out["cu"] = r.cu * a.power * n.power * c.power * q
	out["vram"] = r.vram * sqrt(a.power) * m.vram
	out["bw"] = r.bw * sqrt(a.power) * sqrt(m.vram) * n.power
	out["watts"] = r.watts * a.power * n.watts * c.watts * n.power * (1.35 - 0.3 * q)
	out["fail"] = 0.009 * c.fail
	out["yield"] = clampf(a.yield * n.yield * (0.82 + 0.16 * q), 0.15, 0.97)
	var raw: float = r.price * 0.17 * a.power * n.power * m.cost / out.yield # in the measures of the card table
	out["raw"] = raw
	out["unit"] = raw * Era.chips * w.cfg.costs
	out["mask"] = r.price * 26.0 * a.mask * n.mask * Era.chips * w.cfg.costs
	out["work"] = 520.0 * a.work * (0.7 + 0.3 * n.risk)
	out["days"] = out.work / maxf(0.3, hands(w))
	out["risk"] = clampf(0.30 * n.risk * (0.7 + 0.3 * a.work) * (1.5 - 0.7 * q), 0.05, 0.75)
	return out

static func problem(w: Dictionary, d: Dictionary) -> String:
	if int(w.co.stage) < STAGE:
		return "That opens at a later company stage."
	if Era.year < FROM:
		return "Nobody can build there yet."
	if not of(w).project.is_empty():
		return "The team already works on a chip."
	if hands(w) < 1.0:
		return "Chips need researchers and engineers. Hire some first."
	for k in PARTS:
		if not PARTS[k].has(d.get(k, "")):
			return "Choose a different setting."
	return ""

static func begin(w: Dictionary, d: Dictionary) -> String:
	var err := problem(w, d)
	if err != "":
		return err
	var e := evaluate(w, d)
	var p := blank()
	for k in PARTS:
		p[k] = d[k]
	p.name = d.name.strip_edges().left(20) if d.name.strip_edges() != "" else "%s C%d" % [w.co.name.split(" ")[0], of(w).made.size() + 1]
	of(w).project = {"design": p, "plan": e, "state": "design", "work": e.work, "done": 0.0, "started": w.day, "until": 0, "tries": 0, "result": {}, "spent": 0.0}
	World.news(w, "research", "Work on a chip of our own begins: {name}.", {"name": p.name})
	return ""

## Pays for the masks: the factory makes the first samples.
static func tape_out(w: Dictionary) -> String:
	var p: Dictionary = of(w).project
	if p.is_empty() or p.state != "ready":
		return "The design isn't ready yet."
	var cost: float = p.plan.mask
	if not Fin.can_pay(w, cost):
		return "There isn't enough cash for that."
	_pay(w, p, cost)
	p.state = "factory"
	p.until = int(w.day) + MASK_DAYS
	return ""

static func _pay(w: Dictionary, p: Dictionary, cost: float) -> void:
	Fin.post(w, "research", -cost)
	Fin.record(w, "research", -cost, "Masks and samples of {name}", {"name": p.design.name})
	p.spent += cost

static func respin_cost(w: Dictionary) -> float:
	return of(w).project.plan.mask * 0.45

## Repairs what the samples showed, with new masks.
static func respin(w: Dictionary) -> String:
	var p: Dictionary = of(w).project
	if p.is_empty() or p.state != "samples":
		return "There are no samples to judge."
	var cost := respin_cost(w)
	if not Fin.can_pay(w, cost):
		return "There isn't enough cash for that."
	_pay(w, p, cost)
	p.state = "factory"
	p.until = int(w.day) + RESPIN_DAYS
	return ""

static func give_up(w: Dictionary) -> String:
	if of(w).project.is_empty():
		return "There is no chip in work."
	of(w).project = {}
	return ""

## The chip is good enough: from now on it can be made.
static func release(w: Dictionary) -> String:
	var p: Dictionary = of(w).project
	if p.is_empty() or p.state != "samples":
		return "There are no samples to judge."
	var r: Dictionary = p.result
	var e: Dictionary = p.plan
	var c := {"key": "own_%d" % World.id(w), "name": p.design.name, "focus": p.design.focus, "design": p.design, "day": w.day, "spent": p.spent, "stock": 0, "sale": false, "ask": 1.0, "sold": 0, "flaw": r.flaw}
	c["cu"] = e.cu * r.speed
	for k in ["vram", "bw", "train", "serve"]:
		c[k] = e[k]
	c["watts"] = e.watts * r.watts
	c["fail"] = e.fail * (2.4 if r.flaw else 1.0)
	c["raw"] = e.raw * e.yield / maxf(0.08, r.yield)
	c["price"] = c.raw * 3.2 # what others would ask for it, and what it counts for in service contracts
	of(w).made.append(c)
	of(w).project = {}
	use(w)
	World.fame(w, 4.0)
	Progress.award(w, "silicon")
	World.news(w, "award", "{name} is ready to be made. It is our own chip.", {"name": c.name})
	World.timeline(w, "{name} is ready to be made. It is our own chip.", {"name": c.name})
	return ""

# ---------- making, using and selling ----------

static func unit_cost(w: Dictionary, c: Dictionary) -> float:
	return c.raw * Era.chips * w.cfg.costs * (1.25 if World.mod(w, "gpu") > 1.2 else 1.0)

static func order(w: Dictionary, key: String, n: int) -> String:
	var c := find(w, key)
	if c.is_empty():
		return "That chip doesn't exist."
	if n < 10:
		return "The factory makes at least ten."
	var cost := unit_cost(w, c) * n
	if not Fin.can_pay(w, cost):
		return "There isn't enough cash for that."
	Fin.buy_asset(w, "stock_" + key, cost, 48, n)
	Fin.record(w, "equipment", -cost, "{n} × {thing} ordered from the factory", {"n": n, "thing": c.name})
	of(w).orders.append({"key": key, "n": n, "due": int(w.day) + int(BATCH_DAYS * (1.0 + log(maxf(1.0, n / 100.0)) * 0.12) * (1.7 if World.mod(w, "gpu") > 1.2 else 1.0))})
	return ""

## Chips from the shelf go into our own racks: their value moves along in the books.
static func take(w: Dictionary, key: String, n: int) -> void:
	var c := find(w, key)
	c.stock = int(c.stock) - n
	var book := Fin.retire_asset(w, "stock_" + key, n)
	if book > 0.0:
		w.fin.assets.append({"kind": key, "cost": book, "net": book, "monthly": book / 36.0, "count": n, "day": w.day})

static func set_sale(w: Dictionary, key: String, on: bool) -> String:
	var c := find(w, key)
	if c.is_empty():
		return "That chip doesn't exist."
	c.sale = on
	return ""

static func set_ask(w: Dictionary, key: String, ask: float) -> String:
	var c := find(w, key)
	if c.is_empty() or ask < 0.3 or ask > 3.0:
		return "Nobody would take that price seriously."
	c.ask = ask
	return ""

## What others would pay for one, from what it can do against the cards on the market.
static func market_price(w: Dictionary, c: Dictionary) -> float:
	var r := rival_card(w)
	var use_: float = maxf(c.train, c.serve) * 0.6 + minf(c.train, c.serve) * 0.4
	return c.cu * use_ / r.cu * r.price * pow(clampf((r.watts / r.cu) / (c.watts / c.cu), 0.4, 2.5), 0.25) * 0.82 * Era.chips * World.mod(w, "gpu") * w.cfg.costs

## Chips others would buy in a month at the present price.
static func demand(w: Dictionary, c: Dictionary) -> float:
	var market: float = 4e7 * maxf(0.03, Market.world_income(w) / 6e8) * World.mod(w, "demand") # what laboratories spend on such chips in a month
	var old: float = pow(0.5, (int(w.day) - int(c.day)) / 700.0)
	return market * (0.12 + w.co.reputation / 160.0) * pow(c.ask, -2.6) * old * (0.55 if c.flaw else 1.0) / maxf(1.0, market_price(w, c) * c.ask)

static func daily(w: Dictionary) -> void:
	var o := of(w)
	for x in o.orders.duplicate():
		if int(w.day) >= int(x.due):
			o.orders.erase(x)
			var c := find(w, x.key)
			c.stock = int(c.stock) + int(x.n)
			World.news(w, "infra", "The factory delivered {n} × {thing}.", {"n": int(x.n), "thing": c.name})
	var p: Dictionary = o.project
	if p.is_empty():
		return
	match p.state:
		"design":
			p.done += hands(w)
			if p.done >= p.work:
				p.state = "ready"
				World.news(w, "alert", "The design of {name} is finished. The factory waits for the order to make its masks.", {"name": p.design.name})
		"factory":
			if int(w.day) >= int(p.until):
				_samples(w, p)

## The first chips come back from the factory. Something is always different from the plan.
static func _samples(w: Dictionary, p: Dictionary) -> void:
	p.tries = int(p.tries) + 1
	p.state = "samples"
	var risk: float = p.plan.risk * pow(0.45, int(p.tries) - 1)
	var before: Dictionary = p.result
	var r := {"speed": clampf(1.02 - risk * R.between(w, 0.15, 0.75), 0.5, 1.06), "watts": 1.0 + risk * R.between(w, 0.0, 0.55), "yield": clampf(p.plan.yield * (1.0 - risk * R.between(w, 0.1, 0.8)), 0.08, 0.97), "flaw": R.chance(w, risk)}
	if before: # new masks never make it worse
		r = {"speed": maxf(r.speed, before.speed), "watts": minf(r.watts, before.watts), "yield": maxf(r.yield, before.yield), "flaw": r.flaw and before.flaw}
	p.result = r
	World.news(w, "alert", "Samples of {name} are here: {speed} of the planned speed, {yield} of the chips are good.", {"name": p.design.name, "speed": T.pct(r.speed), "yield": T.pct(r.yield)})

static func monthly(w: Dictionary) -> void:
	var o := of(w)
	var sum := 0.0
	for c in o.made:
		if not c.sale or int(c.stock) <= 0:
			continue
		var want := demand(w, c)
		var n := mini(int(c.stock), int(want) + (1 if R.chance(w, want - floorf(want)) else 0))
		if n <= 0:
			continue
		var income: float = n * market_price(w, c) * c.ask
		c.stock = int(c.stock) - n
		c.sold = int(c.sold) + n
		var book := Fin.retire_asset(w, "stock_" + c.key, n)
		w.fin.retained -= book
		w.fin.deprec += book
		Fin.post(w, "chip_sales", income)
		sum += income
		World.news(w, "finance", "{n} × {thing} sold to other companies for {sum}.", {"n": n, "thing": c.name, "sum": T.money(income)})
	if sum > 0.0:
		o.sold += sum
	if not o.made.is_empty():
		o.history.append({"day": w.day, "income": sum})
		if o.history.size() > 120:
			o.history.pop_front()
