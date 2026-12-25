class_name Ways
extends RefCounted
## How people get here. A small company lives around the corner; the larger it
## grows, the further away its people live. Whoever arrives rested works better.

const BUSES := [
	{"name": "No bus", "save": 0.0, "month": 0.0, "stage": 0, "text": "Everybody comes as they can."},
	{"name": "A shuttle bus", "save": 6.0, "month": 2600.0, "stage": 0, "text": "It waits for those who are late, but not for long."},
	{"name": "A line of our own", "save": 11.0, "month": 14000.0, "stage": 2, "text": "Every ten minutes, with a table for those who want to begin early."},
]
const METRO := {"cost": 3200000.0, "days": 240, "stage": 3, "save": 14.0}
const DRONES := {"cost": 48000.0, "month": 1500.0, "stage": 1, "year": 2019.0}

static func fresh() -> Dictionary:
	return {"bus": 0, "metro": "", "ready": 0, "drones": false}

static func of(w: Dictionary) -> Dictionary:
	return w.get_or_add("ways", fresh())

static func things(w: Dictionary, kind: String) -> int:
	return w.campus.items.filter(func(i): return i.kind == kind).size()

## Minutes from the door at home to the door of the company, on average.
static func parts(w: Dictionary) -> Array:
	var n: int = maxi(1, w.staff.size())
	var o: Dictionary = w.get("ways", fresh())
	var out := [["The way itself", 31.0 + 15.0 * n / (n + 110.0)]]
	var park: float = minf(1.0, things(w, "y_car") * 3.0 / n)
	if park > 0.0:
		out.append(["Parking spaces", -4.0 * park])
	var bikes: float = minf(1.0, things(w, "y_bikes") * 8.0 / n)
	if bikes > 0.0:
		out.append(["Bicycle stands", -2.0 * bikes])
	if int(o.bus) > 0:
		out.append([BUSES[int(o.bus)].name, -BUSES[int(o.bus)].save])
	if o.metro == "open":
		out.append(["The station at the door", -METRO.save])
	return out

static func minutes(w: Dictionary) -> float:
	return maxf(9.0, parts(w).reduce(func(a, x): return a + x[1], 0.0))

## Points of morale: nothing at 38 minutes.
static func morale(w: Dictionary) -> float:
	return clampf((36.0 - minutes(w)) / 7.0, -1.5, 3.0) if w.has("ways") else 0.0

## More people apply when the way is short.
static func pull(w: Dictionary) -> float:
	return clampf((36.0 - minutes(w)) / 60.0, -0.1, 0.4) if w.has("ways") else 0.0

## Spare parts and lunch come through the air: repairs are quicker.
static func parts_speed(w: Dictionary) -> float:
	return 1.25 if w.get("ways", {}).get("drones", false) else 1.0

static func bus_cost(w: Dictionary, kind: int) -> float:
	return roundf(BUSES[kind].month * w.cfg.costs * (1.0 + w.staff.size() / 120.0) / 100.0) * 100.0

static func set_bus(w: Dictionary, kind: int) -> String:
	if kind < 0 or kind >= BUSES.size():
		return "Choose a different setting."
	if int(BUSES[kind].stage) > int(w.co.stage):
		return "That opens at a later company stage."
	of(w).bus = kind
	return ""

static func metro_cost(w: Dictionary) -> float:
	return METRO.cost * w.cfg.costs

static func metro_why(w: Dictionary) -> String:
	if of(w).metro != "":
		return "The station is being built." if of(w).metro == "work" else "The station is open."
	if METRO.stage > int(w.co.stage):
		return "That opens at a later company stage."
	if w.has("nation") and w.nation.favor < 45.0:
		return "The city doesn't trust us enough for that. Its favour has to be at least 45."
	return "" if Fin.can_pay(w, metro_cost(w)) else "There isn't enough cash for that."

## The city digs, the company pays its part.
static func ask_metro(w: Dictionary) -> String:
	var err := metro_why(w)
	if err != "":
		return err
	Fin.post(w, "operations", -metro_cost(w))
	Fin.record(w, "operations", -metro_cost(w), "Our part of the new station")
	of(w).metro = "work"
	of(w).ready = int(w.day) + METRO.days
	World.news(w, "company", "The city begins to dig: a station in front of our door.", {})
	return ""

static func drone_why(w: Dictionary) -> String:
	if DRONES.stage > int(w.co.stage):
		return "That opens at a later company stage."
	if Era.year < DRONES.year:
		return "That isn't on the market yet."
	return "" if of(w).drones or Fin.can_pay(w, DRONES.cost * w.cfg.costs) else "There isn't enough cash for that."

static func set_drones(w: Dictionary, on: bool) -> String:
	var o := of(w)
	if on and not o.drones:
		var err := drone_why(w)
		if err != "":
			return err
		Fin.post(w, "operations", -DRONES.cost * w.cfg.costs)
		Fin.record(w, "operations", -DRONES.cost * w.cfg.costs, "Drones and a place to land")
		Progress.award(w, "by_air")
	o.drones = on
	return ""

static func month_cost(w: Dictionary) -> float:
	var o: Dictionary = w.get("ways", fresh())
	return bus_cost(w, int(o.bus)) + (DRONES.month * w.cfg.costs if o.drones else 0.0)

static func daily(w: Dictionary) -> void:
	if not w.has("ways"):
		return
	var o: Dictionary = w.ways
	if o.metro == "work" and int(w.day) >= int(o.ready):
		o.metro = "open"
		World.fame(w, 2.0)
		World.news(w, "company", "The station in front of our door is open. It carries our name.", {})
		World.timeline(w, "The station in front of our door is open. It carries our name.", {})
	var cost := month_cost(w)
	if cost > 0.0:
		Fin.post(w, "service", -cost / 30.0)
