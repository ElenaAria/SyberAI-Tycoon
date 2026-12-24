class_name Net
extends RefCounted
## The company's own network between the regions of the world: cables,
## access points close to customers, and a shield against attacks. Distances
## are counted in milliseconds there and back.

## milliseconds over a cable of one's own
const FAR := {
	"anatolia-continental": 40.0, "anatolia-atlantic": 90.0, "anatolia-pacific": 120.0, "anatolia-southern": 70.0, "atlantic-continental": 75.0,
	"continental-pacific": 160.0, "continental-southern": 110.0, "atlantic-pacific": 110.0, "atlantic-southern": 130.0, "pacific-southern": 130.0,
}
const PUBLIC := 1.6 # the way through other people's networks is longer
const LINKS := {
	"lease": {"name": "Leased line", "ways": 1.15, "setup": 40000.0, "month": 9000.0, "wait": 20, "stage": 2, "text": "Capacity in somebody else's cable. Ready soon, paid every month."},
	"own": {"name": "Cable of your own", "ways": 1.0, "setup": 3200000.0, "month": 7000.0, "wait": 240, "stage": 4, "earns": 42000.0, "text": "A ship lays it on the ground of the sea. Others pay for the room you don't need."},
}
const POPS := [
	{"name": "No access point", "cost": 0.0, "month": 0.0, "cache": 0.0, "stage": 0},
	{"name": "Access point", "cost": 26000.0, "month": 2400.0, "cache": 0.45, "stage": 1},
	{"name": "Large access point", "cost": 140000.0, "month": 11000.0, "cache": 0.68, "stage": 3},
]
const SHIELDS := [
	{"name": "No shield", "block": 0.05, "month": 0.0, "stage": 0, "text": "Whoever wants to can bring your services down."},
	{"name": "Filter", "block": 0.6, "month": 3000.0, "stage": 1, "text": "Stops ordinary attacks at the door."},
	{"name": "Protection centre", "block": 0.9, "month": 21000.0, "stage": 2, "text": "All requests pass through a network that is larger than most attacks."},
	{"name": "Worldwide protection", "block": 0.985, "month": 88000.0, "stage": 4, "text": "Attacks are stopped in the region they come from."},
]
const HOUR := {"anatolia": 3.0, "continental": 1.0, "atlantic": -5.0, "pacific": 9.0, "southern": -3.0} # local time against world time

static func fresh() -> Dictionary:
	return {"links": [], "pops": {}, "shield": 0, "attacks": [], "blocked": 0, "hit": 0}

static func of(w: Dictionary) -> Dictionary:
	return w.get_or_add("net", fresh())

static func key(a: String, b: String) -> String:
	return "%s-%s" % [a, b] if a < b else "%s-%s" % [b, a]

static func link(w: Dictionary, a: String, b: String) -> Dictionary:
	for l in of(w).links:
		if key(l.a, l.b) == key(a, b):
			return l
	return {}

static func works(w: Dictionary, l: Dictionary) -> bool:
	return not l.is_empty() and int(w.day) >= int(l.ready) and int(w.day) >= int(l.get("cut", 0))

## Regions with machines that answer: the main office and every finished data centre.
static func hubs(w: Dictionary) -> Array:
	var out := [w.co.region]
	for s in w.infra.sites:
		if s.ready and not out.has(s.region):
			out.append(s.region)
	return out

## Milliseconds from each region to the closest machines that answer, over the best way there is.
static func ways(w: Dictionary) -> Dictionary:
	var dist := {}
	for r in C.REGIONS:
		dist[r] = 1e9
	for h in hubs(w):
		dist[h] = 8.0
	for round_ in C.REGIONS.size(): # shortest ways, one step at a time
		for a in C.REGIONS:
			for b in C.REGIONS:
				if a != b:
					var l := link(w, a, b)
					var step: float = FAR[key(a, b)] * (LINKS[l.kind].ways if works(w, l) else PUBLIC)
					dist[b] = minf(dist[b], dist[a] + step)
	return dist

## The same for customers, some of whom are answered by an access point in their region.
static func delays(w: Dictionary) -> Dictionary:
	var out := ways(w)
	for r in out:
		var cache: float = POPS[int(of(w).pops.get(r, 0))].cache
		if w.infra.regions.has(r) and r != w.co.region:
			cache = maxf(cache, 0.3) # an office abroad has a small one in its cellar
		out[r] = out[r] * (1.0 - cache) + 6.0 * cache
	return out

static func average(w: Dictionary) -> float:
	var d := delays(w)
	var s := 0.0
	var n := 0.0
	for r in C.REGIONS:
		s += d[r] * C.REGIONS[r].share
		n += C.REGIONS[r].share
	return s / n

## What the distance does to answer times: 1.13 for one place and nothing else, 0.8 when everybody is close.
static func far(w: Dictionary) -> float:
	return 0.78 + 0.35 * average(w) / 118.0

## Part of all requests that access points answer without a model.
static func cached(w: Dictionary) -> float:
	var s := 0.0
	for r in of(w).pops:
		s += C.REGIONS[r].share * POPS[int(of(w).pops[r])].cache
	return s * 0.22

## Hubs joined by cables of the company lend each other computing: it is always night somewhere.
static func joined(w: Dictionary) -> int:
	var list := hubs(w)
	var n := 0
	for a in list:
		if list.any(func(b): return a != b and works(w, link(w, a, b))):
			n += 1
	return n

static func smooth(w: Dictionary) -> float:
	return 1.0 - 0.07 * minf(3.0, joined(w))

## Demand of a region at an hour of world time, 1.0 on average.
static func demand(region: String, hour: float) -> float:
	var local := fposmod(hour + HOUR[region], 24.0)
	return 1.0 + 0.62 * sin((local - 9.5) / 24.0 * TAU) + 0.12 * sin((local - 4.0) / 12.0 * TAU)

static func month(w: Dictionary) -> float:
	var s: float = SHIELDS[int(of(w).shield)].month
	for l in of(w).links:
		s += LINKS[l.kind].month * FAR[key(l.a, l.b)] / 90.0
	for r in of(w).pops:
		s += POPS[int(of(w).pops[r])].month
	return s * w.cfg.costs

static func income(w: Dictionary) -> float:
	var s := 0.0
	for l in of(w).links:
		if works(w, l):
			s += LINKS[l.kind].get("earns", 0.0) * FAR[key(l.a, l.b)] / 90.0
	return s * w.cfg.costs * World.mod(w, "demand")

# ---------- what the player builds ----------

static func link_cost(w: Dictionary, kind: String, a: String, b: String) -> float:
	return roundf(LINKS[kind].setup * (0.4 + 0.6 * FAR[key(a, b)] / 90.0) * w.cfg.costs / 1000.0) * 1000.0

static func link_problem(w: Dictionary, kind: String, a: String, b: String) -> String:
	if not LINKS.has(kind) or a == b or not C.REGIONS.has(a) or not C.REGIONS.has(b):
		return "Choose a different place."
	if int(LINKS[kind].stage) > int(w.co.stage):
		return "That opens at a later company stage."
	var l := link(w, a, b)
	if not l.is_empty() and (l.kind == kind or l.kind == "own"):
		return "There is a cable between them already."
	if not Fin.can_pay(w, link_cost(w, kind, a, b)):
		return "There isn't enough cash for that."
	return ""

static func lay(w: Dictionary, kind: String, a: String, b: String) -> String:
	var err := link_problem(w, kind, a, b)
	if err != "":
		return err
	var cost := link_cost(w, kind, a, b)
	var vars := {"a": "=" + C.REGIONS[a].name, "b": "=" + C.REGIONS[b].name}
	if kind == "own":
		Fin.buy_asset(w, "building", cost, 300)
	else:
		Fin.post(w, "hosting", -cost)
	Fin.record(w, "equipment" if kind == "own" else "hosting", -cost, "A line between {a} and {b}", vars)
	of(w).links = of(w).links.filter(func(l): return key(l.a, l.b) != key(a, b))
	of(w).links.append({"id": World.id(w), "a": a, "b": b, "kind": kind, "ready": int(w.day) + int(LINKS[kind].wait), "cut": 0})
	World.news(w, "infra", "A line between {a} and {b} is on its way.", vars)
	return ""

static func drop(w: Dictionary, id: int) -> String:
	for l in of(w).links:
		if int(l.id) == id:
			if l.kind == "own":
				return "A cable on the ground of the sea stays there."
			of(w).links.erase(l)
			return ""
	return "That line is gone already."

static func pop_problem(w: Dictionary, region: String, level: int) -> String:
	if not C.REGIONS.has(region) or level < 0 or level >= POPS.size():
		return "Choose a different place."
	if int(POPS[level].stage) > int(w.co.stage):
		return "That opens at a later company stage."
	if not Fin.can_pay(w, POPS[level].cost * w.cfg.costs):
		return "There isn't enough cash for that."
	return ""

static func set_pop(w: Dictionary, region: String, level: int) -> String:
	var err := pop_problem(w, region, level)
	if err != "":
		return err
	var now := int(of(w).pops.get(region, 0))
	if level == now:
		return ""
	if level > now:
		Fin.buy_asset(w, "building", POPS[level].cost * w.cfg.costs, 60)
	if level == 0:
		of(w).pops.erase(region)
	else:
		of(w).pops[region] = level
	return ""

static func set_shield(w: Dictionary, level: int) -> String:
	if level < 0 or level >= SHIELDS.size():
		return "Choose a different setting."
	if int(SHIELDS[level].stage) > int(w.co.stage):
		return "That opens at a later company stage."
	of(w).shield = level
	return ""

# ---------- time ----------

static func weekly(w: Dictionary) -> void:
	var n := of(w)
	for l in n.links:
		if int(w.day) >= int(l.ready) and int(w.day) - int(l.ready) < 7:
			World.news(w, "infra", "The line between {a} and {b} works.", {"a": "=" + C.REGIONS[l.a].name, "b": "=" + C.REGIONS[l.b].name})
			if l.kind == "own":
				Progress.award(w, "cable")
		if works(w, l) and R.chance(w, 0.0035 * w.cfg.events * FAR[key(l.a, l.b)] / 90.0):
			l["cut"] = int(w.day) + R.integer(w, 8, 26)
			World.news(w, "alert", "A ship's anchor tore the line between {a} and {b}. The repair takes {n} days.", {"a": "=" + C.REGIONS[l.a].name, "b": "=" + C.REGIONS[l.b].name, "n": int(l.cut) - int(w.day)})
	var customers := Products.customers(w)
	if customers > 4000.0 and not w.deployments.is_empty() and R.chance(w, 0.011 * w.cfg.events * (1.0 + Rivals.alarm(w)) * clampf(log(customers / 4000.0) / 3.0, 0.15, 1.4)):
		attack(w)

## Somebody floods the services with false requests.
static func attack(w: Dictionary) -> bool:
	var n := of(w)
	var strong := R.f(w)
	var held: bool = strong < SHIELDS[int(n.shield)].block + 0.05 * Staff.eff(w, "security")
	n.attacks.push_front({"day": w.day, "size": roundf(pow(10.0, 1.0 + strong * 2.4)), "held": held})
	if n.attacks.size() > 30:
		n.attacks.pop_back()
	if held:
		n.blocked = int(n.blocked) + 1
		if int(n.blocked) >= 10:
			Progress.award(w, "wall")
		World.news(w, "infra", "An attack on our services was stopped at the door.", {})
		return true
	n.hit = int(n.hit) + 1
	var best := {}
	for d in w.deployments:
		if Hosting.outage(w, int(d.id)).is_empty() and (best.is_empty() or d.requests > best.requests):
			best = d
	if best:
		Hosting._fail(w, best, "attack")
	return false
