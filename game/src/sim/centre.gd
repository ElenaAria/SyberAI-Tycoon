class_name Centre
extends RefCounted
## Data centres as real buildings. Each site has a plan of its own, built from
## the same grid, rooms and furniture as the office (see Campus). What stands
## in it decides how many graphics cards it can run, how steady it is and what
## its energy costs.
##
## Sizes are counted in rack loads: an ordinary rack is one, a dense rack two.
## One rack load holds 12 cards and needs a circuit of its own. How much power it
## draws and how hot it gets depends on the cards in it: see Energy.

const WATCHED := 128.0 # rack loads that one control desk keeps an eye on
const TENDED := 48.0 # rack loads that one technician on the spot looks after

# ---------- looking things up ----------

static func find(w: Dictionary, id: int) -> Dictionary:
	for s in w.infra.sites:
		if int(s.id) == id:
			return s
	for b in w.get("branches", []):
		if int(b.id) == id:
			return b
	return {}

## The building at a place: 0 is the office, any other number a site. {} when there is none to see.
static func plan(w: Dictionary, place: int) -> Dictionary:
	if place == 0:
		return w.campus
	if place == Abode.HERE:
		return Abode.of(w).plan
	var s := find(w, place)
	return s.plan if s and s.ready else {}

static func open(w: Dictionary) -> Array:
	return w.infra.sites.filter(func(s): return s.ready and s.has("plan"))

static func title(w: Dictionary, place: int) -> String:
	if place == 0:
		return T.t(Infra.office(w).name)
	if place == Abode.HERE:
		return T.t("At home")
	var s := find(w, place)
	if s and s.kind == "branch":
		return "%s, %s" % [T.t(Abroad.SIZES[int(s.size)].name), T.t(C.REGIONS[s.region].name)]
	return "%s, %s" % [T.t(Ai.SITES[s.kind].name), T.t(C.REGIONS[s.region].name)] if s else ""

# ---------- what a building can do ----------

## Rack loads that get power.
static func powered(fx: Dictionary) -> int:
	return mini(int(fx.load), int(fx.feeds))

static func slots(s: Dictionary) -> int:
	if not s.has("plan"): # a save of an earlier version, while it is brought up to date
		return int(Ai.SITES[s.kind].slots) if s.ready else 0
	return maxi(0, powered(s.fx) - int(s.get("let", 0))) * Build.RACK_CARDS if s.ready else 0 # what tenants use isn't ours

static func part(have: float, load: float) -> float:
	return clampf(have / load, 0.0, 1.0) if load > 0.0 else 1.0

## Part of the heat its cooling can take today.
static func cooled(w: Dictionary, s: Dictionary) -> float:
	return Energy.place(w, int(s.id)).get("cooled", 1.0)

## How far failures go down, 0..1.
static func steady(w: Dictionary, s: Dictionary) -> float:
	var load := float(powered(s.fx))
	if load <= 0.0:
		return 0.0
	return 0.15 * cooled(w, s) + 0.25 * part(s.fx.ups, load) + 0.15 * watch(w) + 0.1 * tended(w, s)

## Average over the cards that sites have room for.
static func _over(w: Dictionary, what: Callable) -> float:
	var sum := 0.0
	for s in open(w):
		sum += slots(s) * what.call(s)
	return sum / maxf(1.0, Infra.slots(w))

## Part of all places for cards that lacks core switches: large runs wait longer.
static func unlinked(w: Dictionary) -> float:
	return _over(w, func(s): return 1.0 - part(s.fx.net, powered(s.fx)))

static func _sum(w: Dictionary, key: String) -> float:
	return open(w).reduce(func(n, s): return n + s.fx.get(key, 0.0), float(w.get("campus", {}).get("fx", {}).get(key, 0.0)))

## Part of all machines that somebody in an operations centre watches, wherever that centre is.
static func watch(w: Dictionary) -> float:
	var desks := _sum(w, "watch")
	return part(desks * WATCHED, maxf(1.0, _sum(w, "load"))) if desks > 0.0 else 0.0

## Part of the buildings whose doors and cameras somebody watches.
static func guarded(w: Dictionary) -> float:
	return clampf(_sum(w, "guard") / (1.0 + open(w).size()), 0.0, 1.0)

## Storage systems, in TB.
static func storage(w: Dictionary) -> float:
	return _sum(w, "tb")

## More repairs a week from benches and technicians on the spot.
static func hands(w: Dictionary) -> float:
	var there := 0
	if not w.infra.sites.is_empty():
		for s in w.infra.sites:
			there += crew(w, int(s.id)).size()
	return 0.5 * _sum(w, "mend") + 0.4 * there

## What a repair costs with spare parts at hand.
static func parts_price(w: Dictionary) -> float:
	return 1.0 - 0.08 * minf(5.0, _sum(w, "spares"))

## Where the cards stand: the office fills up first. {place: cards}
static func placed(w: Dictionary) -> Dictionary:
	var left := Infra.cards(w)
	var out := {0: mini(left, int(Infra.office(w).slots) + int(w.infra.places) * Build.RACK_CARDS)}
	left -= out[0]
	for s in open(w):
		out[int(s.id)] = mini(left, slots(s))
		left -= out[int(s.id)]
	return out

# ---------- technicians on the spot ----------

## The site somebody works at, or 0 for the office.
static func posted(w: Dictionary, e: Dictionary) -> int:
	var id := int(e.get("site", 0))
	if id == 0:
		return 0
	var s := find(w, id)
	return id if s.get("ready", false) and (e.dept == "infra" or s.kind == "branch") else 0

static func crew(w: Dictionary, id: int) -> Array:
	return w.staff.filter(func(e): return posted(w, e) == id)

## People who need a desk in the office.
static func in_office(w: Dictionary) -> int:
	return crew(w, 0).size() if not w.infra.sites.is_empty() or w.get("branches", []) else w.staff.size()

## How well a site's machines are looked after on the spot. People who can rest there do it better.
static func tended(w: Dictionary, s: Dictionary) -> float:
	var rested: float = 0.8 + 0.2 * clampf(s.fx.rest / 4.0, 0.0, 1.0)
	return clampf(crew(w, int(s.id)).size() * TENDED / maxf(1.0, powered(s.fx)), 0.0, 1.0) * rested

static func wanted(s: Dictionary) -> int:
	return maxi(1, ceili(powered(s.fx) / TENDED))

static func post(w: Dictionary, person: int, id: int) -> String:
	var e := Staff.find(w, person)
	if e.is_empty():
		return "That person no longer works here."
	if id != 0 and not find(w, id).get("ready", false):
		return "Choose a different place."
	var branch := Abroad.is_branch(w, id)
	if branch and crew(w, id).size() >= int(find(w, id).fx.desks):
		return "Every desk there is taken. Build more of them."
	if e.role == "ceo" and id != 0:
		return "You can't send yourself away."
	if id != 0 and e.dept != "infra" and not branch:
		return "Only people of the infrastructure team work in data centres."
	if id == 0 and posted(w, e) != 0 and in_office(w) >= Campus.desk_room(w):
		return "The office is full. Add rooms with desks, or move to a larger office."
	e["site"] = id
	Staff.note(w, e, "Works at {place} now", {"place": "=" + (Abroad.SIZES[int(find(w, id).size)].name if branch else (Ai.SITES[find(w, id).kind].name if id != 0 else Infra.office(w).name))})
	Campus.seat(w)
	w.campus.team_part = Campus.together(w)
	return ""

## Sends one more technician to a site, or calls one back.
static func crew_change(w: Dictionary, id: int, more: bool) -> String:
	var list := crew(w, 0).filter(func(e): return e.dept == "infra") if more else crew(w, id)
	if list.is_empty():
		return "Nobody of the infrastructure team is free. Hire somebody first." if more else "Nobody works there."
	return post(w, int(list[-1].id), id if more else 0)

# ---------- building ----------

static func settle(s: Dictionary) -> void:
	s.fx = Campus.measure(s.plan)

static func monthly(s: Dictionary) -> float:
	return Ai.SITES[s.kind].month + maxf(0.0, s.fx.m2 - s.plan.all_m2) * Build.UPKEEP_M2

## A new site with its ready-made building.
static func found(w: Dictionary, kind: String, region: String, day: int, due: int, ready := false) -> Dictionary:
	var s := {"id": World.id(w), "kind": kind, "region": region, "started": day, "due": due, "ready": ready}
	equip(s)
	return s

static func equip(s: Dictionary) -> void:
	s["plan"] = shell(Ai.SITES[s.kind].get("shape", s.kind))
	s.plan["site"] = int(s.id)
	if Ai.SITES[s.kind].has("terrain"):
		s.plan["terrain"] = Ai.SITES[s.kind].terrain
	if Ai.SITES[s.kind].has("under"):
		s.plan["under"] = true
		s.plan.offers = []
	if s.kind == "desert":
		_panels(s.plan)
	s["fx"] = {}
	settle(s)

## A desert station comes with solar fields behind the building.
static func _panels(c: Dictionary) -> void:
	var b := Campus.bounds(c)
	for k in 5:
		Campus.place(c, "field", b.position.x + 3 + k * 11, b.position.y + 1, 0)

# ---------- the ready-made buildings ----------

static func _room(c: Dictionary, kind: String, x: int, z: int, w: int, d: int, level := 0) -> void:
	var cells := []
	for i in w:
		for j in d:
			cells.append(Vector3i(x + i, level, z + j))
	c.rooms.append({"id": Campus._id(c), "kind": kind, "floor": level, "cells": cells, "team": "", "name": ""})

## Pieces side by side, in rows with an aisle in front of each.
static func _rows(c: Dictionary, m: Dictionary, r: Dictionary, kind: String, n: int, from := Vector2i(1, 1), wide := 99) -> int:
	var b := Campus.box_of(r)
	var s := Campus.size_of(kind, 0)
	var done := 0
	var z := b.position.y + from.y
	while z + s.y < b.end.y and done < n:
		var x := b.position.x + from.x
		while x + s.x <= mini(b.end.x - 1, b.position.x + from.x + wide) and done < n:
			if Campus.place(c, kind, x, z, 0, 99, m, int(r.floor)) == "":
				done += 1
			x += s.x
		z += s.y + (2 if s.y == 1 else 1)
	return done

static func shell(kind: String) -> Dictionary:
	var c := {}
	var up := [] # stairs, lifts and video walls, before doors and windows
	var doors := []
	match kind:
		"hall":
			c = Campus._empty(2, 46, 34)
			_room(c, "hall", 9, 15, 20, 3)
			_room(c, "server", 9, 8, 8, 7)
			_room(c, "power", 17, 8, 6, 7)
			_room(c, "workshop", 23, 8, 6, 7)
			_room(c, "guard", 9, 18, 7, 5)
			_room(c, "hall", 16, 18, 6, 5)
			_room(c, "store", 22, 18, 7, 5)
			doors = [Vector4i(0, 18, 0, 23), Vector4i(0, 19, 0, 23)]
		"centre":
			c = Campus._empty(3, 76, 48)
			_room(c, "hall", 10, 17, 48, 3)
			_room(c, "server", 10, 10, 18, 7)
			_room(c, "server", 28, 10, 18, 7)
			_room(c, "workshop", 46, 10, 12, 7)
			_room(c, "plant", 10, 20, 11, 8)
			_room(c, "power", 21, 20, 12, 8)
			_room(c, "hall", 33, 20, 8, 8)
			_room(c, "guard", 41, 20, 7, 8)
			_room(c, "break", 48, 20, 10, 8)
			doors = [Vector4i(0, 36, 0, 28), Vector4i(0, 37, 0, 28)]
		"campus":
			c = Campus._empty(4, 140, 72)
			_room(c, "hall", 12, 24, 92, 3)
			for f in 2:
				if f == 1:
					_room(c, "hall", 12, 24, 72, 3, 1)
				for k in 4:
					_room(c, "server", 12 + k * 18, 17, 18, 7, f)
					_room(c, "server", 12 + k * 18, 27, 18, 7, f)
			_room(c, "noc", 84, 15, 20, 9)
			_room(c, "hall", 84, 27, 8, 8)
			_room(c, "guard", 92, 27, 6, 8)
			_room(c, "break", 98, 27, 6, 8)
			_room(c, "hall", 104, 10, 3, 32)
			_room(c, "plant", 107, 10, 18, 14)
			_room(c, "power", 107, 24, 18, 20)
			_room(c, "workshop", 107, 44, 18, 7)
			doors = [Vector4i(0, 87, 0, 35), Vector4i(0, 88, 0, 35)]
			up = [["stairs", 13, 24, 3], ["lift", 81, 25, 1], ["videowall", 87, 15, 0], ["videowall", 96, 15, 0]]
		_: # a plot: the player builds the rest
			c = Campus._empty(2, 66, 48)
			_room(c, "hall", 27, 33, 8, 6)
			_room(c, "workshop", 35, 33, 6, 6)
			doors = [Vector4i(0, 30, 0, 39), Vector4i(0, 31, 0, 39)]
	c.offers = [] if kind == "campus" else c.offers
	# the halls of a floor are one open space
	for f in 2:
		var halls: Array = c.rooms.filter(func(r): return r.kind == "hall" and int(r.floor) == f)
		for r in halls.slice(1):
			halls[0].cells.append_array(r.cells)
			c.rooms.erase(r)
	var m := Campus.map(c)
	for u in up:
		Campus.place(c, u[0], u[1], u[2], u[3], 99, m)
	for e in doors:
		c.holes[e] = "glass"
	m = Campus.map(c)
	for r in c.rooms:
		if r.kind != "hall":
			Campus._finish(c, r, m)
	for r in c.rooms:
		if r.kind == "hall":
			Campus._finish(c, r, m)
	m = Campus.map(c)
	for r in c.rooms:
		_fill(c, m, r, kind)
	var gate: Vector4i = doors[0]
	Campus.place(c, "reception", gate.y - 1, gate.w - 5, 0, 99, m)
	for dx in [-2, 3]:
		Campus.place(c, "plant", gate.y + dx, gate.w - 1, 0, 99, m)
	var f := Campus.measure(c)
	c.base_m2 = 0.0
	c.all_m2 = f.m2
	return c

static func _fill(c: Dictionary, m: Dictionary, r: Dictionary, site: String) -> void:
	var b := Campus.box_of(r)
	var f := int(r.floor)
	var x := b.position.x
	var z := b.position.y
	var put := func(kind: String, dx: int, dz: int, rot := 0): # a little to the right where a door is in the way
		for k in 5:
			if Campus.place(c, kind, x + dx + k, z + dz, rot, 99, m, f) == "":
				return
	match r.kind:
		"server":
			_rows(c, m, r, "pod", 12 if site == "hall" else 32)
			if site == "hall":
				for dz in [1, 2, 4]: put.call("cooling", 0, dz)
			put.call("switch", b.size.x - 1, 1)
		"plant":
			_rows(c, m, r, "chiller", 16 if site == "campus" else 2)
		"power":
			var n: int = {"hall": 1, "centre": 2}.get(site, 16)
			_rows(c, m, r, "trafo", n)
			if site == "campus":
				_rows(c, m, r, "generator", 16, Vector2i(1, 7))
			elif site == "centre":
				put.call("generator", 7, 1)
				for k in 3: put.call("power", 1 + k, 5)
		"noc":
			for k in 6: put.call("console", 2 + (k % 3) * 6, 3 + (k / 3) * 3)
		"guard":
			put.call("console", 1, 0)
			put.call("plant", b.size.x - 1, b.size.y - 1)
		"workshop":
			put.call("workbench", 1, 0)
			put.call("spares", 3, 0)
			if site != "plot" and site != "hall":
				put.call("workbench", 6, 0)
				put.call("spares", 8, 0)
		"break":
			put.call("kitchen", 0, 0)
			put.call("sofa", 3, 0)
			put.call("dining", 1, 4)
		"store":
			put.call("shelf", 0, 0)
			put.call("shelf", 2, 0)
			put.call("cabinet", 5, 0)
