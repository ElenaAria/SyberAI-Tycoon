class_name Ops
extends RefCounted
## Machines wear out and fail one by one. Every rack, cooling unit,
## transformer and generator that stands in a building has a condition of its
## own (hp, 0 to 100). When something fails, a job opens at that very piece:
## a rack takes its cards offline, a cooling unit no longer cools its room, a
## transformer leaves racks dark, until somebody has repaired it.

const RACKS := ["rack", "locker", "pod", "bath"]
## Failures a week of a piece in good condition; days of work for one ordinary technician
const PIECES := {
	"rack": [0.0022, 1.2], "pod": [0.0040, 1.6], "bath": [0.0050, 2.2], "locker": [0.0012, 0.8],
	"ac": [0.0025, 0.8], "cooling": [0.0040, 1.6], "inrow": [0.0035, 1.4], "cdu": [0.0040, 2.0], "chiller": [0.0042, 3.4], "tower": [0.0020, 2.4],
	"power": [0.0020, 1.0], "battery": [0.0012, 1.0], "generator": [0.0025, 2.6], "trafo": [0.0016, 3.6], "substation": [0.0008, 6.0], "switch": [0.0016, 1.2],
}
const WHAT := {
	"psu": "A power supply burnt out", "board": "A board failed", "leak": "Coolant leaks", "fan": "The fans stand still", "pump": "A pump seized up",
	"breaker": "A breaker tripped and won't go back", "cells": "Battery cells are dead", "engine": "The engine doesn't start", "cable": "A cable melted", "restart": "The machines have to be started again", "fire": "Burnt out",
}
const KINDS := {"rack": ["psu", "board", "cable"], "pod": ["psu", "board", "cable"], "bath": ["leak", "board"], "locker": ["board"], "ac": ["fan"], "cooling": ["fan", "pump"], "inrow": ["fan"], "cdu": ["leak", "pump"], "chiller": ["pump", "leak"], "tower": ["pump"],
	"power": ["cells"], "battery": ["cells"], "generator": ["engine"], "trafo": ["breaker", "cable"], "substation": ["breaker"], "switch": ["board", "cable"]}
const PLANS := {"none": {"name": "Only when something fails", "days": 0}, "year": {"name": "Every year", "days": 365}, "half": {"name": "Every half year", "days": 182}}

static func fresh() -> Dictionary:
	return {"jobs": [], "auto": true, "done": 0, "log": [], "cuts": 0}

static func of(w: Dictionary) -> Dictionary:
	return w.get_or_add("ops", fresh())

static func places(w: Dictionary) -> Array:
	return [0] + Centre.open(w).map(func(s): return int(s.id))

static func region_of(w: Dictionary, place: int) -> String:
	return w.co.region if place == 0 else Centre.find(w, place).region

static func fx_of(w: Dictionary, place: int) -> Dictionary:
	return w.campus.fx if place == 0 else Centre.find(w, place).fx

static func find(w: Dictionary, id: int) -> Dictionary:
	for j in of(w).jobs:
		if int(j.id) == id:
			return j
	return {}

static func open_at(w: Dictionary, place: int) -> Array:
	return of(w).jobs.filter(func(j): return int(j.place) == place)

static func job_of(w: Dictionary, place: int, item: int) -> Dictionary:
	for j in of(w).jobs:
		if int(j.place) == place and int(j.item) == item:
			return j
	return {}

## Cards of a kind that stand still because of open jobs.
static func offline(w: Dictionary, gpu: String) -> int:
	var n := 0
	for j in of(w).jobs if w.has("ops") else []:
		n += int(j.cards) if j.get("gpu", "") == gpu else 0
	return n

## Hours today in which a tenant's racks stood still.
static func stands(w: Dictionary, place: int, t: Dictionary) -> float:
	var h := 0.0
	for j in open_at(w, place):
		if int(j.get("tenant", 0)) == int(t.id):
			h += 24.0 * minf(1.0, j.loads / maxf(1.0, t.racks))
		elif int(j.get("tenant", 0)) == -1: # the whole building
			h += j.get("hours", 0.0)
	return minf(24.0, h)

static func condition(i: Dictionary) -> float:
	return i.get("hp", 100.0)

## Average condition of what stands in a building.
static func health(w: Dictionary, place: int) -> float:
	var s := 0.0
	var n := 0
	for i in Centre.plan(w, place).get("items", []):
		if PIECES.has(i.kind):
			s += condition(i)
			n += 1
	return s / n if n else 100.0

# ---------- failures ----------

static func weekly(w: Dictionary) -> void:
	var calm: float = 1.0 - 0.5 * Infra.steady(w)
	for p in places(w):
		var c := Centre.plan(w, p)
		var e := Energy.place(w, p)
		if c.is_empty() or e.is_empty():
			continue
		var hot: float = clampf((e.temp - 25.0) / 12.0, 0.0, 1.5)
		var busy: bool = Centre.placed(w).get(p, 0) > 0 or p != 0 and int(Centre.find(w, p).get("let", 0)) > 0
		if not busy:
			continue
		var wear: float = (0.32 + 0.5 * hot) * Infra.care(w).fail * (Energy.CLIMATE[Energy.clime(Centre.find(w, p))].get("wear", 1.0) if p != 0 else 1.0)
		if p != 0:
			wear *= 1.0 - minf(0.3, 0.05 * Robots.at(w, p))
		var sum := 0.0
		var list := []
		for i in c.items:
			if not PIECES.has(i.kind) or i.get("off", false):
				continue
			var hp: float = maxf(5.0, condition(i) - wear)
			i["hp"] = hp
			var risk: float = PIECES[i.kind][0] * (1.0 + pow((100.0 - hp) / 38.0, 2.0)) * (1.0 + hot)
			sum += risk
			list.append([i, risk])
		var expect: float = minf(1.6, sum * calm * w.cfg.events)
		while expect > 0.0:
			if R.chance(w, minf(1.0, expect)):
				var x: float = R.f(w) * sum
				for q in list:
					x -= q[1]
					if x <= 0.0:
						fail(w, p, q[0])
						break
			expect -= 1.0
		_care_plan(w, p)

## One piece fails: a job opens.
static func fail(w: Dictionary, place: int, i: Dictionary, what := "") -> Dictionary:
	if i.get("off", false) or not job_of(w, place, int(i.id)).is_empty():
		return {}
	var hard := R.integer(w, 1, 3)
	var j := {"id": World.id(w), "place": place, "item": int(i.id), "kind": i.kind, "what": what if what != "" else R.pick(w, KINDS[i.kind]), "hard": hard, "day": w.day, "left": PIECES[i.kind][1] * (0.6 + 0.4 * hard), "cards": 0, "who": 0, "loads": 0, "tenant": 0}
	j["work"] = j.left
	if i.kind in RACKS:
		j.loads = int(Build.ITEMS[i.kind].get("load", 1))
		var owner: Dictionary = Cloud.map(w, place).get(int(i.id), {})
		if owner:
			j.tenant = int(owner.id)
		else:
			_unplug(w, j)
		i["off"] = true
	else:
		i["off"] = true
		_measure(w, place)
	of(w).jobs.append(j)
	var big: bool = i.kind in ["trafo", "substation", "chiller", "generator"] or hard == 3
	World.news(w, "alert" if big else "infra", "{place}: {what} ({thing}).", {"place": Centre.title(w, place), "what": "=" + WHAT[j.what], "thing": "=" + Build.ITEMS[i.kind].name})
	return j

## Takes the cards of one rack out of use.
static func _unplug(w: Dictionary, j: Dictionary) -> void:
	var here: int = Centre.placed(w).get(int(j.place), 0)
	if here <= 0:
		return
	var best := ""
	for k in w.infra.gpus:
		if int(w.infra.gpus[k]) - Infra.broken(w, k) > 0 and (best == "" or int(w.infra.gpus[k]) > int(w.infra.gpus[best])):
			best = k
	if best != "":
		j["gpu"] = best
		j.cards = mini(int(w.infra.gpus[best]) - Infra.broken(w, best), mini(here, int(j.loads) * Build.RACK_CARDS))

static func _measure(w: Dictionary, place: int) -> void:
	if place == 0:
		w.campus.fx = Campus.measure(w.campus)
	else:
		Centre.settle(Centre.find(w, place))

static func item(w: Dictionary, j: Dictionary) -> Dictionary:
	return Campus.item(Centre.plan(w, int(j.place)), int(j.item))

# ---------- a power cut ----------

## The grid fails in a region for some hours. Batteries bridge two, generators three days.
static func blackout(w: Dictionary, region: String, hours: float) -> int:
	var hit := 0
	of(w).cuts = int(of(w).get("cuts", 0)) + 1
	for p in places(w):
		if region_of(w, p) != region:
			continue
		if p != 0 and Ai.SITES[Centre.find(w, p).kind].has("under"):
			continue # with a line of its own, deep in the ground
		var fx := fx_of(w, p)
		var load: float = maxf(1.0, Centre.powered(fx) if p != 0 else float(fx.racks))
		var lasts: float = (2.0 if fx.ups >= load else 2.0 * fx.ups / load) + (72.0 if Centre.plan(w, p).items.any(func(i): return i.kind == "generator" and not i.get("off", false)) or fx.get("steady", 0.0) > 100.0 else 0.0) + minf(20.0, fx.get("kwh", 0.0) / maxf(1.0, Energy.place(w, p).get("draw", 1.0)))
		if lasts >= hours:
			continue
		var machines: bool = Centre.placed(w).get(p, 0) > 0 or p != 0 and int(Centre.find(w, p).get("let", 0)) > 0
		if not machines:
			continue
		hit += 1
		var racks: Array = Centre.plan(w, p).items.filter(func(i): return i.kind in RACKS and not i.get("off", false))
		if racks.is_empty():
			continue
		var j := {"id": World.id(w), "place": p, "item": int(racks[0].id), "kind": racks[0].kind, "what": "restart", "hard": 2, "day": w.day, "left": 1.0 + sqrt(load) * 0.25, "cards": 0, "who": 0, "loads": int(load), "tenant": -1, "hours": minf(24.0, hours - lasts + 2.0)}
		j["work"] = j.left
		_unplug(w, j)
		of(w).jobs.append(j)
	return hit

# ---------- repairs ----------

## People who can repair: the infrastructure team, and in a small company whoever knows machines best.
static func crew(w: Dictionary) -> Array:
	var team: Array = w.staff.filter(func(e): return e.task.kind == "repair" if e.has("task") else e.dept == "infra")
	return team if team else Staff.members(w, "software").slice(0, 1)

static func speed(w: Dictionary, e: Dictionary, place: int) -> float:
	var there: bool = Centre.posted(w, e) == place
	return e.skills.get("infrastructure", 20.0) / 50.0 * clampf(e.productivity, 0.4, 1.6) * (1.0 if there else 0.6) * (Ai.SITES[Centre.find(w, place).kind].get("reach", 1.0) if place != 0 else 1.0) * (1.0 + 0.08 * minf(5.0, fx_of(w, place).get("mend", 0))) * Ways.parts_speed(w)

static func send(w: Dictionary, job: int, person: int) -> String:
	var j := find(w, job)
	if j.is_empty():
		return "That is already repaired."
	var e := Staff.find(w, person)
	if e.is_empty() or not crew(w).any(func(x): return int(x.id) == person):
		return "Only people of the infrastructure team repair machines."
	for x in of(w).jobs:
		if int(x.who) == person:
			x.who = 0
	j.who = person
	return ""

static func set_auto(w: Dictionary, on: bool) -> String:
	of(w).auto = on
	return ""

## Specialists from outside repair it today.
static func expert_cost(w: Dictionary, j: Dictionary) -> float:
	return roundf((1800.0 + j.left * 2600.0) * w.cfg.costs / 100.0) * 100.0

static func experts(w: Dictionary, job: int) -> String:
	var j := find(w, job)
	if j.is_empty():
		return "That is already repaired."
	var cost := expert_cost(w, j)
	if not Fin.can_pay(w, cost):
		return "There isn't enough cash for that."
	Fin.post(w, "power", -cost)
	_mended(w, j)
	return ""

static func daily(w: Dictionary) -> void:
	var o := of(w)
	if o.jobs.is_empty():
		return
	var free := crew(w).filter(func(e): return e.learning.is_empty() and not o.jobs.any(func(j): return int(j.who) == int(e.id)))
	var bots := {} # what the robots of each building can still do today
	for j in o.jobs.duplicate():
		if item(w, j).is_empty(): # it was sold, or the building is another one
			o.jobs.erase(j)
			continue
		var e := Staff.find(w, int(j.who))
		var pace := 0.0
		if e:
			pace = speed(w, e, int(j.place))
		elif o.auto and free: # whoever is free takes the oldest job, less quickly than somebody who was sent
			free.sort_custom(func(a, b): return speed(w, a, int(j.place)) > speed(w, b, int(j.place)))
			pace = speed(w, free.pop_front(), int(j.place)) * 0.7
		elif Robots.at(w, int(j.place)) > 0:
			pass
		elif crew(w).is_empty() or Infra.care(w).hands > 0.0: # the maker's people, or a firm from the telephone book
			pace = 0.35 + 0.05 * Infra.care(w).hands
			if Infra.care(w).hands <= 0.0:
				Fin.post(w, "power", -350.0 * w.cfg.costs)
		var here := int(j.place)
		if here != 0 and Robots.at(w, here) > 0:
			if not bots.has(here):
				bots[here] = Robots.pace(w, here)
			var help: float = minf(bots[here], maxf(0.0, j.left - pace))
			bots[here] -= help
			pace += help
		if w.get("life", {}).get("night", false):
			pace *= 1.35
		j.left -= pace
		if j.left <= 0.0:
			_mended(w, j)

static func _mended(w: Dictionary, j: Dictionary) -> void:
	var o := of(w)
	o.jobs.erase(j)
	o.done = int(o.done) + 1
	var i := item(w, j)
	if i:
		i.erase("off")
		i["hp"] = maxf(condition(i), 88.0)
		if not i.kind in RACKS:
			_measure(w, int(j.place))
	o.log.push_front({"day": w.day, "place": j.place, "kind": j.kind, "what": j.what, "days": int(w.day) - int(j.day), "who": Staff.find(w, int(j.who)).get("name", "")})
	if o.log.size() > 40:
		o.log.pop_back()
	if int(o.done) >= 100:
		Progress.award(w, "mechanic")

# ---------- maintenance ----------

static func care_price(w: Dictionary, place: int) -> float:
	var s := 0.0
	for i in Centre.plan(w, place).get("items", []):
		if PIECES.has(i.kind):
			s += 45.0 + 160.0 * PIECES[i.kind][1]
	return roundf(s * w.cfg.costs / 100.0) * 100.0

## Everything in a building is cleaned, checked and tightened.
static func maintain(w: Dictionary, place: int) -> String:
	var c := Centre.plan(w, place)
	if c.is_empty() or not c.items.any(func(i): return PIECES.has(i.kind)):
		return "There are no machines in that building."
	if int(c.get("cared", -99)) > int(w.day) - 14:
		return "That building was looked after a few days ago."
	var cost := care_price(w, place)
	if not Fin.can_pay(w, cost):
		return "There isn't enough cash for that."
	Fin.post(w, "power", -cost)
	c["cared"] = w.day
	for i in c.items:
		if PIECES.has(i.kind) and not i.get("off", false):
			i["hp"] = 100.0
	World.news(w, "infra", "{place}: every machine was checked and is in good condition.", {"place": Centre.title(w, place)})
	return ""

static func set_plan(w: Dictionary, place: int, plan: String) -> String:
	var c := Centre.plan(w, place)
	if c.is_empty() or not PLANS.has(plan):
		return "Choose a building."
	c["care"] = plan
	return ""

static func _care_plan(w: Dictionary, place: int) -> void:
	var c := Centre.plan(w, place)
	var days := int(PLANS[c.get("care", "none")].days)
	if days > 0 and int(w.day) - int(c.get("cared", -9999)) >= days and Fin.can_pay(w, care_price(w, place) * 2.0):
		maintain(w, place)
