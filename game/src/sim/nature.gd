class_name Nature
extends RefCounted
## Earthquakes and floods. Nobody can stop them, but a building can be made
## ready, people can practise, and an insurance pays for most of the rest.

const RISK := { # how often in a hundred years
	"anatolia": {"quake": 11.0, "flood": 4.0}, "continental": {"quake": 1.5, "flood": 10.0}, "atlantic": {"quake": 3.0, "flood": 9.0}, "pacific": {"quake": 13.0, "flood": 7.0}, "southern": {"quake": 3.0, "flood": 11.0},
}
const REST := 700 # days of peace after each of them, and at the beginning
const STEEL := [0.0, 0.34, 0.6, 0.8] # how much of the shaking a stronger building takes away
const WALL := [0.0, 0.5, 0.82] # and of the water a wall and pumps
const WARNING := 3
const CHOICES := {
	"bags": {"name": "Fill sandbags", "cost": 0.35, "help": 0.35, "text": "Everybody helps, also the director. It keeps about a third of the water out."},
	"carry": {"name": "Carry the machines upstairs", "cost": 0.6, "help": 0.6, "text": "Two days without sleep. Whatever stands upstairs stays dry."},
	"wait": {"name": "Do nothing", "cost": 0.0, "help": 0.0, "text": "Perhaps it rains somewhere else."},
}

static func fresh() -> Dictionary:
	return {"steel": 0, "wall": 0, "drill": -9999, "insured": false, "paid": 0.0, "last": 0, "warn": {}, "shake": {}, "flood": {}, "told": 0, "due": {}, "log": []}

static func of(w: Dictionary) -> Dictionary:
	return w.get_or_add("nature", fresh())

static func risk(w: Dictionary, kind: String) -> float:
	return RISK[w.co.region][kind] / 100.0 * minf(1.5, w.cfg.events)

static func m2(w: Dictionary) -> float:
	return w.campus.get("fx", {}).get("m2", 100.0)

static func steel_cost(w: Dictionary) -> float:
	var n := int(of(w).steel)
	return roundf(m2(w) * [95.0, 180.0, 330.0][mini(n, 2)] * w.cfg.costs / 500.0) * 500.0 if n < 3 else 0.0

static func wall_cost(w: Dictionary) -> float:
	var n := int(of(w).wall)
	return roundf(sqrt(m2(w)) * [900.0, 2400.0][mini(n, 1)] * w.cfg.costs / 500.0) * 500.0 if n < 2 else 0.0

static func drill_cost(w: Dictionary) -> float:
	return roundf(Staff.payroll(w) * 0.03 / 50.0) * 50.0 + 100.0

static func premium(w: Dictionary) -> float:
	var x := (risk(w, "quake") * (1.0 - STEEL[int(of(w).steel)]) + risk(w, "flood") * (1.0 - WALL[int(of(w).wall)])) * 0.1 as float
	return roundf((400.0 + (Fin.equipment(w) + m2(w) * 900.0) * x / 12.0) / 50.0) * 50.0

static func improve(w: Dictionary, what: String) -> String:
	var o := of(w)
	var cost := steel_cost(w) if what == "steel" else wall_cost(w)
	if not what in ["steel", "wall"] or cost <= 0.0:
		return "There is nothing left to improve."
	if not Fin.can_pay(w, cost):
		return "There isn't enough cash for that."
	Fin.buy_asset(w, "building", cost, 120)
	Fin.record(w, "equipment", -cost, "Steel beams and dampers" if what == "steel" else "A wall and pumps against water")
	o[what] = int(o[what]) + 1
	if int(o.steel) == 3 and int(o.wall) == 2:
		Progress.award(w, "ready")
	return ""

static func drill(w: Dictionary) -> String:
	if int(w.day) - int(of(w).drill) < 300:
		return "Everybody still remembers the last one."
	if not Fin.can_pay(w, drill_cost(w)):
		return "There isn't enough cash for that."
	Fin.post(w, "operations", -drill_cost(w))
	Fin.record(w, "operations", -drill_cost(w), "A morning under the tables")
	of(w).drill = int(w.day)
	World.news(w, "people", "At eleven the bell rang, and everybody sat under a table. Two people met there who had never spoken before.", {})
	return ""

static func insure(w: Dictionary, on: bool) -> String:
	of(w).insured = on
	return ""

static func drilled(w: Dictionary) -> bool:
	return int(w.day) - int(of(w).drill) < 720

## The part of the damage that is left, 0..1.
static func open_part(w: Dictionary, kind: String) -> float:
	return 1.0 - (STEEL[int(of(w).steel)] if kind == "quake" else WALL[int(of(w).wall)])

static func decide(w: Dictionary, how: String) -> String:
	var o := of(w)
	if o.warn.is_empty() or o.warn.get("how", "") != "":
		return "There is nothing to decide."
	if not CHOICES.has(how):
		return "Choose something to do."
	var cost := roundf(Crisis.unit(w) * CHOICES[how].cost / 100.0) * 100.0
	if not Fin.can_pay(w, cost):
		return "There isn't enough cash for that."
	if cost > 0.0:
		Fin.post(w, "operations", -cost)
		Fin.record(w, "operations", -cost, CHOICES[how].name)
	o.warn.how = how
	return ""

static func daily(w: Dictionary) -> void:
	var o: Dictionary = w.get("nature", {})
	if o.is_empty():
		return
	if o.due and int(w.day) >= int(o.due.day): # the insurance has looked at everything
		Fin.post(w, "other_income", o.due.sum)
		Fin.record(w, "other_income", o.due.sum, "The insurance paid")
		World.news(w, "finance", "The insurance paid {sum}. Somebody there has a good heart.", {"sum": T.money(o.due.sum)})
		o.due = {}
	if o.flood and int(w.day) > int(o.flood.until):
		o.flood = {}
		World.news(w, "company", "The water is gone. What stays is mud, and a fish in the meeting room.", {})
	if o.warn:
		if int(w.day) >= int(o.warn.day):
			var how: String = o.warn.get("how", "")
			var force: float = o.warn.force
			o.warn = {}
			strike(w, "flood", force * (1.0 - (CHOICES[how].help if how != "" else 0.0)))
		return
	if int(w.day) - int(o.last) < REST:
		return
	if R.chance(w, risk(w, "quake") / 365.0):
		strike(w, "quake", 0.25 + pow(R.f(w), 1.7) * 0.75)
	elif R.chance(w, risk(w, "flood") / 365.0):
		o.warn = {"day": int(w.day) + WARNING, "force": 0.3 + pow(R.f(w), 1.5) * 0.7, "how": "", "told": 0}
		o.last = int(w.day)
		World.news(w, "alert", "The river is rising. In three days it will be here.", {})

## It happens. What comes of it follows from the force and from what was done before.
static func strike(w: Dictionary, kind: String, force: float) -> Dictionary:
	var o := of(w)
	o.last = int(w.day)
	var left := force * open_part(w, kind)
	var out := {"day": int(w.day), "kind": kind, "force": force, "left": left, "machines": 0, "hurt": 0, "down": 0, "cost": 0.0, "back": 0.0}
	# machines: water only reaches the ground floor
	var able := []
	for i in w.campus.items:
		if Ops.PIECES.has(i.kind) and not i.get("off", false) and (kind == "quake" or int(i.floor) == 0):
			able.append(i)
	var many := roundi(able.size() * left * (0.35 if kind == "quake" else 0.6))
	for k in many:
		var i: Dictionary = able[R.integer(w, 0, able.size() - 1)]
		if not Ops.fail(w, 0, i).is_empty():
			out.machines += 1
	for s in Centre.open(w):
		if s.region == w.co.region and s.kind != "branch":
			var there: Array = s.plan.items.filter(func(i): return Ops.PIECES.has(i.kind) and not i.get("off", false))
			for k in mini(there.size(), roundi(there.size() * left * 0.12)):
				if not Ops.fail(w, int(s.id), there[R.integer(w, 0, there.size() - 1)]).is_empty():
					out.machines += 1
	for d in w.deployments:
		if left > 0.12 and R.chance(w, left * 0.7) and Hosting.outage(w, int(d.id)).is_empty():
			Hosting._fail(w, d, "power" if kind == "quake" else "cooling")
			out.down += 1
	# people
	var calm := 0.3 if drilled(w) else 1.0
	for e in w.staff:
		if kind == "quake" and R.chance(w, left * 0.07 * calm):
			out.hurt += 1
			e.morale = maxf(0.0, e.morale - 22.0)
			Staff.note(w, e, "Was hurt in the earthquake, and is well again")
		else:
			e.morale = maxf(0.0, e.morale - left * 9.0 * calm)
	# walls, floors and furniture
	out.cost = roundf(m2(w) * 620.0 * w.cfg.costs * left * (0.5 if kind == "quake" else 0.35) / 100.0) * 100.0
	if out.cost > 0.0:
		Fin.post(w, "penalties", -out.cost)
		Fin.record(w, "penalties", -out.cost, "Repairs after the earthquake" if kind == "quake" else "Repairs after the flood")
	if o.insured:
		out.back = roundf(out.cost * 0.85)
		o.due = {"day": int(w.day) + 24, "sum": out.back} if out.back > 0.0 else {}
	if kind == "quake":
		o.shake = {"day": int(w.day), "force": force}
	else:
		o.flood = {"from": int(w.day), "until": int(w.day) + 6 + int(force * 7.0), "deep": 0.18 + force * 0.55, "held": left < 0.12}
	o.log.push_front(out)
	if o.log.size() > 12:
		o.log.pop_back()
	o.told = 1
	if left < 0.12:
		World.fame(w, 2.0)
		World.news(w, "company", "The earth shook. The building of {company} only smiled." if kind == "quake" else "The water came, and stopped at the wall of {company}.", {"company": w.co.name})
		Progress.award(w, "solid")
	else:
		World.news(w, "alert", "The earth shook for twelve seconds. {n} machines stand still." if kind == "quake" else "The water is in the building. {n} machines stand still.", {"n": out.machines})
	World.timeline(w, "An earthquake." if kind == "quake" else "A flood.", {})
	return out

static func monthly(w: Dictionary) -> void:
	var o: Dictionary = w.get("nature", {})
	if o and o.insured:
		var sum := premium(w)
		Fin.post(w, "operations", -sum)
		o.paid += sum

## How deep the water stands today, in metres.
static func depth(w: Dictionary) -> float:
	var f: Dictionary = w.get("nature", {}).get("flood", {})
	if f.is_empty():
		return 0.0
	var part: float = (int(w.day) - int(f.from) + 1.0) / maxf(1.0, int(f.until) - int(f.from) + 1.0)
	return f.deep * clampf(minf(part * 5.0, (1.0 - part) * 1.6 + 0.12), 0.0, 1.0)
