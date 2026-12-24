class_name Robots
extends RefCounted
## Robots of the company's own: a body, one of its models as a brain, a
## factory hall that makes them, customers who buy them, and a few that stay
## and work for the company itself.

const STAGE := 2
const KINDS := {
	"helper": {"name": "Household helper", "year": 2008.0, "stage": 2, "base": 1100.0, "part": 0.035, "work": 300.0, "dims": {"instruction": 0.4, "media": 0.3, "reasoning": 0.3}, "text": "Cleans, carries, reminds. Cheap, and wanted in millions of homes.", "own": "In your office it brings coffee and tidies up. People like it."},
	"mover": {"name": "Warehouse robot", "year": 2012.0, "stage": 2, "base": 42000.0, "part": 0.030, "work": 420.0, "dims": {"industry": 0.6, "reasoning": 0.4}, "text": "Lifts shelves and finds its way between people.", "own": ""},
	"mender": {"name": "Repair robot", "year": 2018.0, "stage": 3, "base": 78000.0, "part": 0.018, "work": 620.0, "dims": {"industry": 0.4, "reasoning": 0.35, "media": 0.25}, "text": "Changes parts in machines at any hour.", "own": "In your data centres it repairs what has failed, and machines age more slowly."},
	"carer": {"name": "Care robot", "year": 2024.0, "stage": 4, "base": 96000.0, "part": 0.026, "work": 900.0, "dims": {"instruction": 0.4, "reasoning": 0.3, "knowledge": 0.3}, "text": "Helps old people out of bed and listens to their stories. It has to be very good.", "own": ""},
}
const BODIES := {
	"wheels": {"name": "On wheels", "cost": 0.8, "worth": 0.85, "work": 0.8, "fail": 0.7, "text": "Simple and steady. Stairs are the end of the world."},
	"tracks": {"name": "On tracks", "cost": 1.0, "worth": 1.0, "work": 1.0, "fail": 0.9, "text": "Climbs over thresholds and cables."},
	"legs": {"name": "On two legs", "cost": 1.7, "worth": 1.55, "work": 1.8, "fail": 1.6, "text": "Goes wherever people go, and falls like they do."},
}
const GRADES := {
	"plain": {"name": "Cheap parts", "cost": 0.72, "worth": 0.8, "fail": 1.7, "text": "Affordable, and often back for repair."},
	"solid": {"name": "Solid parts", "cost": 1.0, "worth": 1.0, "fail": 1.0, "text": "What the others use."},
	"fine": {"name": "The best parts", "cost": 1.5, "worth": 1.28, "fail": 0.5, "text": "Quiet, strong and expensive."},
}
## What the factory hall can make in a month, in production costs.
const LINES := [
	{"name": "No factory", "cost": 0.0, "can": 0.0},
	{"name": "Workshop", "cost": 900000.0, "can": 250000.0},
	{"name": "Factory hall", "cost": 5200000.0, "can": 1600000.0},
	{"name": "Large factory", "cost": 30000000.0, "can": 10000000.0},
	{"name": "Robot city", "cost": 170000000.0, "can": 60000000.0},
]
const TEST_DAYS := 30

static func fresh() -> Dictionary:
	return {"project": {}, "made": [], "line": 0, "own": [], "income": 0.0, "history": [], "hurt": 0}

static func of(w: Dictionary) -> Dictionary:
	return w.get_or_add("robots", fresh())

static func find(w: Dictionary, id: int) -> Dictionary:
	for m in of(w).made:
		if int(m.id) == id:
			return m
	return {}

static func blank() -> Dictionary:
	return {"name": "", "kind": "helper", "body": "wheels", "grade": "solid", "model": 0}

static func open_kinds(w: Dictionary) -> Array:
	return KINDS.keys().filter(func(k): return Era.year >= KINDS[k].year and int(KINDS[k].stage) <= int(w.co.stage))

# ---------- what a robot is worth ----------

## How clever it is at its work, 0..100, from the model that drives it.
static func brain(w: Dictionary, kind: String, model: int) -> float:
	var m := Rnd.model(w, model)
	if m.is_empty():
		return 0.0
	var s := 0.0
	for d in KINDS[kind].dims:
		s += m.skills.get(d, 10.0) * KINDS[kind].dims[d]
	return clampf(s, 1.0, 100.0)

## What customers find ordinary in this year.
static func usual(w: Dictionary) -> float:
	return clampf(Market.best_rival_capability(w) * 0.82, 12.0, 100.0)

static func quality(w: Dictionary, r: Dictionary) -> float:
	return brain(w, r.kind, int(r.model)) * 0.72 + r.skill * 0.28

static func cost_of(w: Dictionary, r: Dictionary) -> float:
	return KINDS[r.kind].base * 0.44 * BODIES[r.body].cost * GRADES[r.grade].cost * w.cfg.costs

static func price_of(w: Dictionary, r: Dictionary) -> float:
	return KINDS[r.kind].base * BODIES[r.body].worth * GRADES[r.grade].worth * clampf(0.55 + 0.5 * quality(w, r) / usual(w), 0.4, 1.9) * w.cfg.costs

static func demand(w: Dictionary, r: Dictionary) -> float:
	var k: Dictionary = KINDS[r.kind]
	var ripe: float = clampf((Era.year - k.year + 1.0) / 8.0, 0.1, 1.6)
	var market: float = Market.world_income(w) * k.part * ripe * World.mod(w, "demand")
	var q: float = pow(quality(w, r) / usual(w), 2.2)
	var part: float = 0.45 * q / (q + 1.4) * (0.5 + w.co.reputation / 130.0) * (1.0 + Promo.brand(w) / 250.0) * (0.5 if r.flaw and r.known else 1.0)
	return market * part * pow(r.ask, -2.3) / maxf(1.0, price_of(w, r) * r.ask)

static func hands(w: Dictionary) -> float:
	return 0.35 * Staff.out(w, "research") + 0.35 * Staff.out(w, "ml") + 0.4 * Staff.out(w, "software") + 0.4 * Staff.out(w, "product") + 0.3 * Staff.out(w, "infra") + Tasks.extra(w, "robot")

static func work_of(d: Dictionary) -> float:
	return KINDS[d.kind].work * BODIES[d.body].work * (1.15 if d.grade == "fine" else 1.0)

static func start_cost(w: Dictionary, d: Dictionary) -> float:
	return roundf((60000.0 + KINDS[d.kind].base * 9.0 * BODIES[d.body].cost * GRADES[d.grade].cost) * w.cfg.costs / 1000.0) * 1000.0

static func problem(w: Dictionary, d: Dictionary) -> String:
	if int(w.co.stage) < STAGE or not d.kind in open_kinds(w):
		return "That opens at a later company stage."
	if not of(w).project.is_empty():
		return "The team already works on a robot."
	if Rnd.model(w, int(d.model)).is_empty():
		return "A robot needs one of your models as its brain."
	if not BODIES.has(d.body) or not GRADES.has(d.grade):
		return "Choose a different setting."
	if hands(w) < 0.8:
		return "Nobody has time for it. Researchers, engineers and designers build robots."
	if not Fin.can_pay(w, start_cost(w, d)):
		return "There isn't enough cash for that."
	return ""

static func begin(w: Dictionary, d: Dictionary) -> String:
	var err := problem(w, d)
	if err != "":
		return err
	var cost := start_cost(w, d)
	Fin.post(w, "research", -cost)
	Fin.record(w, "research", -cost, "Tools and parts for a first robot")
	var p := {"name": d.name.strip_edges().left(20) if d.name.strip_edges() != "" else "%s R%d" % [w.co.name.split(" ")[0], of(w).made.size() + 1], "kind": d.kind, "body": d.body, "grade": d.grade, "model": int(d.model), "work": work_of(d), "done": 0.0, "state": "design", "until": 0, "tries": 0}
	of(w).project = p
	World.news(w, "research", "Work on a robot begins: {name}.", {"name": p.name})
	return ""

static func give_up(w: Dictionary) -> String:
	if of(w).project.is_empty():
		return "There is no robot in work."
	of(w).project = {}
	return ""

## The prototype goes on sale as it is, or is tested for another month.
static func release(w: Dictionary) -> String:
	var p: Dictionary = of(w).project
	if p.is_empty() or p.state != "ready":
		return "The prototype isn't ready yet."
	var skill: float = clampf((Staff.avg_skill(w, "infra") + Staff.avg_skill(w, "software") + Staff.avg_skill(w, "product")) / 3.0, 20.0, 95.0)
	var r := {"id": World.id(w), "name": p.name, "kind": p.kind, "body": p.body, "grade": p.grade, "model": p.model, "skill": skill, "day": int(w.day), "stock": 0, "make": 0, "ask": 1.0, "sold": 0, "flaw": R.chance(w, clampf(0.42 * BODIES[p.body].fail * GRADES[p.grade].fail * pow(0.42, int(p.tries)), 0.02, 0.85)), "known": false, "back": 0}
	of(w).made.append(r)
	of(w).project = {}
	Progress.award(w, "robot")
	World.fame(w, 2.0)
	World.news(w, "award", "{name} walks, rolls and works. It can be made now.", {"name": r.name})
	World.timeline(w, "{name} walks, rolls and works. It can be made now.", {"name": r.name})
	return ""

static func test_more(w: Dictionary) -> String:
	var p: Dictionary = of(w).project
	if p.is_empty() or p.state != "ready":
		return "The prototype isn't ready yet."
	p.state = "test"
	p.until = int(w.day) + TEST_DAYS
	return ""

# ---------- the factory ----------

static func line_cost(w: Dictionary) -> float:
	var n := int(of(w).line)
	return INF if n + 1 >= LINES.size() else (LINES[n + 1].cost - LINES[n].cost * 0.5) * w.cfg.costs

static func grow(w: Dictionary) -> String:
	var o := of(w)
	if int(o.line) + 1 >= LINES.size():
		return "There is no larger factory."
	if int(w.co.stage) < STAGE + int(o.line) / 2:
		return "That opens at a later company stage."
	var cost := line_cost(w)
	if not Fin.can_pay(w, cost):
		return "There isn't enough cash for that."
	Fin.buy_asset(w, "factory", cost, 120)
	Fin.record(w, "equipment", -cost, "{thing} for robots", {"thing": "=" + LINES[int(o.line) + 1].name})
	o.line = int(o.line) + 1
	return ""

static func set_make(w: Dictionary, id: int, n: int) -> String:
	var r := find(w, id)
	if r.is_empty() or n < 0:
		return "That robot doesn't exist."
	r.make = n
	return ""

static func set_ask(w: Dictionary, id: int, ask: float) -> String:
	var r := find(w, id)
	if r.is_empty() or ask < 0.3 or ask > 3.0:
		return "Nobody would take that price seriously."
	r.ask = ask
	return ""

## A better model moves in, also into the robots already sold.
static func set_model(w: Dictionary, id: int, model: int) -> String:
	var r := find(w, id)
	if r.is_empty() or Rnd.model(w, model).is_empty():
		return "A robot needs one of your models as its brain."
	r.model = model
	return ""

static func call_cost(w: Dictionary, r: Dictionary) -> float:
	return (int(r.sold) * 0.16 + int(r.stock) * 0.05) * cost_of(w, r) + 20000.0

## All of them come back and are repaired.
static func call_back(w: Dictionary, id: int) -> String:
	var r := find(w, id)
	if r.is_empty() or not r.known:
		return "Nobody knows of a fault in it."
	var cost := call_cost(w, r)
	if not Fin.can_pay(w, cost):
		return "There isn't enough cash for that."
	Fin.post(w, "penalties", -cost)
	Fin.record(w, "penalties", -cost, "{name} called back and repaired", {"name": r.name})
	r.flaw = false
	r.known = false
	World.fame(w, 1.5)
	return ""

# ---------- at work for the company ----------

static func at(w: Dictionary, place: int) -> int:
	var n := 0
	for x in w.get("robots", {}).get("own", []):
		if int(x.place) == place:
			n += int(x.n)
	return n

static func station(w: Dictionary, id: int, place: int, n: int) -> String:
	var r := find(w, id)
	if r.is_empty():
		return "That robot doesn't exist."
	if (r.kind == "mender") != (place != 0) or not r.kind in ["mender", "helper"]:
		return "It has nothing to do there."
	if place != 0 and (Centre.find(w, place).is_empty() or not Centre.find(w, place).ready):
		return "Choose a building."
	if int(r.stock) < n:
		return "None are on the shelf. Make some first."
	if at(w, place) + n > 12:
		return "Twelve in one building are enough: they would only get in each other's way."
	r.stock = int(r.stock) - n
	var book := Fin.retire_asset(w, "robot_%d" % id, n)
	if book > 0.0:
		w.fin.assets.append({"kind": "robot", "cost": book, "net": book, "monthly": book / 48.0, "count": n, "day": w.day})
	for x in of(w).own:
		if int(x.place) == place and int(x.made) == id:
			x.n = int(x.n) + n
			return ""
	of(w).own.append({"made": id, "place": place, "n": n})
	return ""

## Repairs that the robots of a building do in a day.
static func pace(w: Dictionary, place: int) -> float:
	var s := 0.0
	for x in w.get("robots", {}).get("own", []):
		if int(x.place) == place:
			var r := find(w, int(x.made))
			s += int(x.n) * 0.32 * clampf(quality(w, r) / 55.0, 0.4, 1.8)
	return s

## Morale from the helpers in the office.
static func comfort(w: Dictionary) -> float:
	return minf(3.0, at(w, 0) * 0.6)

static func daily(w: Dictionary) -> void:
	if not w.has("robots"):
		return
	var o: Dictionary = w.robots
	var p: Dictionary = o.project
	if p:
		if p.state == "design":
			p.done += hands(w)
			if p.done >= p.work:
				p.state = "ready"
				World.news(w, "alert", "The first {name} stands in the workshop. Test it for another month, or make it?", {"name": p.name})
		elif p.state == "test" and int(w.day) >= int(p.until):
			p.state = "ready"
			p.tries = int(p.tries) + 1
	o.own = o.own.filter(func(x): return int(x.place) == 0 or not Centre.find(w, int(x.place)).is_empty())

static func monthly(w: Dictionary) -> void:
	var o := of(w)
	if o.made.is_empty():
		return
	var room: float = LINES[int(o.line)].can * w.cfg.costs
	var sum := 0.0
	for r in o.made:
		var cost := cost_of(w, r)
		var n := mini(int(r.make), int(room / cost))
		if n > 0 and Fin.can_pay(w, n * cost):
			room -= n * cost
			Fin.buy_asset(w, "robot_%d" % int(r.id), n * cost, 48, n)
			r.stock = int(r.stock) + n
		var want := demand(w, r)
		var sell := mini(int(r.stock), int(want) + (1 if R.chance(w, want - floorf(want)) else 0)) if int(r.make) > 0 or int(r.stock) > 0 else 0
		if sell > 0:
			var income: float = sell * price_of(w, r) * r.ask * (0.88 if Nation.on(w, "robots") else 1.0)
			r.stock = int(r.stock) - sell
			r.sold = int(r.sold) + sell
			var book := Fin.retire_asset(w, "robot_%d" % int(r.id), sell)
			w.fin.retained -= book
			w.fin.deprec += book
			Fin.post(w, "robot_sales", income)
			sum += income
		if r.flaw and int(r.sold) > 0 and int(w.day) - int(r.day) > 60 and R.chance(w, 0.34 if not r.known else 0.22):
			r.known = true
			o.hurt = int(o.hurt) + 1
			World.fame(w, -2.5)
			Stock.react(w, -0.03)
			World.news(w, "alert", ["{name} carried a grandmother's cat to the recycling bin. The cat is fine. The papers aren't.", "{name} watered the television, and explained why.", "{name} locked a family out and said that they looked suspicious.", "{name} went for a walk and was found on the motorway."][R.integer(w, 0, 3)], {"name": r.name})
	o.income += sum
	o.history.append({"day": w.day, "income": sum})
	if o.history.size() > 120:
		o.history.pop_front()
