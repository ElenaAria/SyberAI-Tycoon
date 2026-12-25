class_name Fund
extends RefCounted
## The foundation: money of the company for things it doesn't earn anything
## with. What is finished stays, can be seen from our windows, and is remembered.

## cost: for the first one. The next of the same kind is larger.
const WORKS := {
	"forest": {"name": "A forest", "cost": 45000.0, "text": "Eleven thousand trees where a gravel pit was. The city breathes, and so do the people who decide about our cooling towers."},
	"library": {"name": "A library", "cost": 90000.0, "text": "Books, warm rooms and computers for everybody. A few of the visitors will one day explain something to us."},
	"school": {"name": "A school", "cost": 220000.0, "text": "In twelve years they apply here. Their teachers recommend us much earlier."},
	"lines": {"name": "Internet for villages", "cost": 160000.0, "text": "People who were never asked before can use what we build."},
	"clinic": {"name": "A clinic", "cost": 480000.0, "text": "Nobody asks for the name of the company there. Everybody knows it."},
}
const DONE := {"forest": "The first trees of the {name} are taller than the children who planted them.", "library": "The {name} opened a library. The first reader was seventy-nine.", "school": "The {name} opened a school. The bell is recorded; the children insisted on a real one.", "lines": "The {name} connected {n} villages. The first message was a recipe.", "clinic": "The {name} opened a clinic. The first patient was four hours old."}

static func fresh() -> Dictionary:
	return {"open": false, "name": "", "gift": 0.0, "aim": "forest", "pot": {}, "done": [], "given": 0.0, "history": []}

static func of(w: Dictionary) -> Dictionary:
	return w.get_or_add("fund", fresh())

static func count(w: Dictionary, kind: String) -> int:
	var n := 0
	for x in w.get("fund", {}).get("done", []):
		n += 1 if x.kind == kind else 0
	return n

static func cost(w: Dictionary, kind: String) -> float:
	return roundf(WORKS[kind].cost * w.cfg.costs * pow(1.7, count(w, kind)) * (1.0 + maxf(0.0, w.co.valuation) / 6e7) / 1000.0) * 1000.0

## What finished works of a kind do: the first most, the next ones less. 1, 1.6, 2, ...
static func effect(w: Dictionary, kind: String) -> float:
	var n := count(w, kind)
	return 2.6 * (1.0 - pow(0.615, n)) if n > 0 else 0.0

## Research: readers and pupils who come back as colleagues.
static func minds(w: Dictionary) -> float:
	return 0.012 * effect(w, "library")

static func applicants(w: Dictionary) -> float:
	return 0.22 * effect(w, "school") + 0.06 * effect(w, "library")

## More people can be customers at all.
static func reach(w: Dictionary) -> float:
	return 1.0 + 0.018 * effect(w, "lines")

static func found(w: Dictionary, name: String) -> String:
	var f := of(w)
	if f.open:
		return "There is a foundation already."
	name = World._clean(name, 32)
	if name == "":
		return "Give it a name."
	var start := roundf(10000.0 * w.cfg.costs)
	if not Fin.can_pay(w, start):
		return "There isn't enough cash for that."
	Fin.post(w, "giving", -start)
	Fin.record(w, "giving", -start, "The start of the {name}", {"name": name})
	f.merge({"open": true, "name": name, "given": start}, true)
	f.pot[f.aim] = start * 0.5
	World.fame(w, 1.5)
	World.news(w, "company", "The {name} was founded.", {"name": name})
	World.timeline(w, "The {name} was founded.", {"name": name})
	return ""

static func set_gift(w: Dictionary, money: float) -> String:
	if not of(w).open:
		return "There is no foundation yet."
	of(w).gift = clampf(money, 0.0, 1e10)
	return ""

static func set_aim(w: Dictionary, kind: String) -> String:
	if not WORKS.has(kind):
		return "Choose something to do."
	of(w).aim = kind
	return ""

## A large sum at once.
static func donate(w: Dictionary, money: float) -> String:
	var f := of(w)
	if not f.open:
		return "There is no foundation yet."
	if money <= 0.0 or not Fin.can_pay(w, money):
		return "There isn't enough cash for that."
	Fin.post(w, "giving", -money)
	Fin.record(w, "giving", -money, "A donation to the {name}", {"name": f.name})
	f.given += money
	World.fame(w, minf(3.0, 1.2 * money / maxf(20000.0, w.fin.cash + money) * 6.0))
	_add(w, money)
	return ""

static func _add(w: Dictionary, money: float) -> void:
	var f := of(w)
	f.pot[f.aim] = f.pot.get(f.aim, 0.0) + money
	for i in 6: # a very large sum can finish several
		var c := cost(w, f.aim)
		if f.pot[f.aim] < c:
			return
		f.pot[f.aim] -= c
		_finish(w, f.aim)

static func _finish(w: Dictionary, kind: String) -> void:
	var f := of(w)
	f.done.append({"kind": kind, "day": int(w.day)})
	World.fame(w, {"forest": 2.0, "library": 2.5, "school": 3.5, "lines": 2.5, "clinic": 5.0}[kind])
	Social._mood(w, 7.0)
	if w.has("nation"):
		w.nation.favor = clampf(w.nation.favor + {"forest": 6.0, "library": 3.0, "school": 5.0, "lines": 5.0, "clinic": 6.0}[kind], 0.0, 100.0)
	var vars := {"name": f.name, "n": 40 * count(w, kind)}
	World.news(w, "company", DONE[kind], vars)
	World.timeline(w, DONE[kind], vars)
	Progress.award(w, "giver")
	if WORKS.keys().all(func(k): return count(w, k) > 0):
		Progress.award(w, "good_neighbour")

static func daily(w: Dictionary) -> void:
	var f: Dictionary = w.get("fund", {})
	if f.is_empty() or not f.open or f.gift <= 0.0:
		return
	var today: float = f.gift / 30.0
	if not Fin.can_pay(w, today * 40.0): # the company comes first
		return
	Fin.post(w, "giving", -today)
	f.given += today
	_add(w, today)

static func monthly(w: Dictionary) -> void:
	var f: Dictionary = w.get("fund", {})
	if f.is_empty() or not f.open:
		return
	World.fame(w, 0.10 * f.done.size() + (0.15 if f.gift > 0.0 else 0.0))
	f.history.append([int(w.day), f.given])
	if f.history.size() > 120:
		f.history.pop_front()
