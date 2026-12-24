class_name Abroad
extends RefCounted
## Offices in other regions: buildings of their own with people from there,
## who sleep when the others work.

const SIZES := [
	{"name": "Small office abroad", "shell": 1, "desks": 12, "price": 160000.0, "month": 8500.0, "days": 35},
	{"name": "Office floor abroad", "shell": 2, "desks": 34, "price": 640000.0, "month": 31000.0, "days": 60},
	{"name": "Regional headquarters", "shell": 3, "desks": 90, "price": 2700000.0, "month": 105000.0, "days": 110},
]
const STAGE := 2
const LANDS := {
	"anatolia": {"wage": 0.82, "skill": 0.0, "first": ["Ayşe", "Mert", "Zeynep", "Burak", "Elif", "Karim", "Layla", "Yusuf"], "last": ["Demir", "Kaya", "Arslan", "Haddad", "Yılmaz", "Nasser"]},
	"continental": {"wage": 1.08, "skill": 1.0, "first": ["Greta", "Luca", "Ines", "Matthias", "Chloé", "Piotr", "Sanne", "Marco"], "last": ["Vogel", "Rossi", "Lefèvre", "Kowalski", "de Vries", "Novák"]},
	"atlantic": {"wage": 1.3, "skill": 3.0, "first": ["Ethan", "Maya", "Jordan", "Olivia", "Caleb", "Harper", "Diego", "Nia"], "last": ["Walker", "Brooks", "Nguyen", "Garcia", "Murphy", "Reed"]},
	"pacific": {"wage": 0.98, "skill": 2.0, "first": ["Haruto", "Mei", "Ji-woo", "Aiko", "Wei", "Linh", "Kenji", "Anh"], "last": ["Tanaka", "Chen", "Park", "Sato", "Tran", "Lim"]},
	"southern": {"wage": 0.62, "skill": -2.0, "first": ["Thiago", "Amara", "Camila", "Kwame", "Lucía", "Tariro", "Mateo", "Zanele"], "last": ["Silva", "Okafor", "Fernández", "Dlamini", "Souza", "Mensah"]},
}
const ROLES := ["seller", "supporter", "marketer", "developer", "scientist", "ml_engineer", "designer", "data_engineer"]

static func all(w: Dictionary) -> Array:
	return w.get("branches", [])

static func ready(w: Dictionary) -> Array:
	return all(w).filter(func(b): return b.ready)

static func at(w: Dictionary, region: String) -> Dictionary:
	for b in all(w):
		if b.region == region:
			return b
	return {}

static func is_branch(w: Dictionary, id: int) -> bool:
	return id != 0 and all(w).any(func(b): return int(b.id) == id)

static func price(w: Dictionary, region: String, size: int) -> float:
	return SIZES[size].price * clampf(C.REGIONS[region].rent / 16000.0, 0.6, 1.6) * w.cfg.costs

static func problem(w: Dictionary, region: String, size: int) -> String:
	if int(w.co.stage) < STAGE + (1 if size == 2 else 0):
		return "That opens at a later company stage."
	if region == w.co.region:
		return "Your home is there already."
	if not w.infra.regions.has(region):
		return "Open an office in that region first."
	if not at(w, region).is_empty():
		return "There is already an office of your own."
	if not Fin.can_pay(w, price(w, region, size)):
		return "There isn't enough cash for that."
	return ""

static func found(w: Dictionary, region: String, size: int) -> String:
	if not C.REGIONS.has(region) or size < 0 or size >= SIZES.size():
		return "Choose a different place."
	var err := problem(w, region, size)
	if err != "":
		return err
	var x: Dictionary = SIZES[size]
	var cost := price(w, region, size)
	Fin.buy_asset(w, "building", cost, 120)
	Fin.record(w, "equipment", -cost, "Building started: {thing}, {region}", {"thing": "=" + x.name, "region": "=" + C.REGIONS[region].name})
	w.get_or_add("branches", []).append(make(w, region, size, int(w.day) + x.days))
	World.news(w, "company", "Building started: {thing}, {region}", {"thing": "=" + x.name, "region": "=" + C.REGIONS[region].name})
	return ""

static func make(w: Dictionary, region: String, size: int, due: int) -> Dictionary:
	var b := {"id": World.id(w), "kind": "branch", "size": size, "region": region, "started": int(w.day), "due": due, "ready": false, "plan": Campus.shell(SIZES[size].shell, SIZES[size].desks), "fx": {}}
	b.plan["site"] = int(b.id)
	b.plan["office"] = true
	Centre.settle(b)
	return b

static func daily(w: Dictionary) -> void:
	for b in all(w):
		if not b.ready and int(w.day) >= int(b.due):
			b.ready = true
			World.fame(w, 1.0)
			Progress.award(w, "abroad")
			World.news(w, "company", "The new building is open: {thing}, {region}.", {"thing": "=" + SIZES[int(b.size)].name, "region": "=" + C.REGIONS[b.region].name})
			World.timeline(w, "The new building is open: {thing}, {region}.", {"thing": "=" + SIZES[int(b.size)].name, "region": "=" + C.REGIONS[b.region].name})

static func rent(w: Dictionary) -> float:
	var s := 0.0
	for b in ready(w):
		s += SIZES[int(b.size)].month * clampf(C.REGIONS[b.region].rent / 16000.0, 0.6, 1.6)
	return s

# ---------- people from there ----------

static func pay(w: Dictionary, b: Dictionary, role: String, level: int) -> float:
	return roundf(Staff.fair_salary(role, level, C.LEVEL_SKILL[level]) * LANDS[b.region].wage * World.mod(w, "wages") / 50.0) * 50.0

static func hire(w: Dictionary, id: int, role: String, level: int) -> String:
	var b := Centre.find(w, id)
	if b.is_empty() or b.kind != "branch" or not b.ready:
		return "Choose a different place."
	if not role in ROLES or not w.depts[C.ROLES[role].dept].open:
		return "That department isn't open yet."
	if Centre.crew(w, id).size() >= int(b.fx.desks):
		return "Every desk there is taken. Build more of them."
	var salary := pay(w, b, role, level)
	if not Fin.can_pay(w, salary * 1.3):
		return "There isn't enough cash for that."
	Fin.post(w, "hiring", -salary * 0.3)
	var e := Staff.make_person(w, role, level, LANDS[b.region].skill)
	e.name = "%s %s" % [R.pick(w, LANDS[b.region].first), R.pick(w, LANDS[b.region].last)]
	e.salary = salary
	e["wage"] = LANDS[b.region].wage
	e["site"] = id
	e.hired = int(w.day)
	e.raised = int(w.day)
	e.reviewed = int(w.day)
	w.staff.append(e)
	Staff.recount(w)
	Campus.seat(w)
	Staff.note(w, e, "Joined the company")
	return ""

static func close(w: Dictionary, id: int) -> String:
	var b := Centre.find(w, id)
	if b.is_empty() or b.kind != "branch":
		return "Choose a different place."
	if not Centre.crew(w, id).is_empty():
		return "People still work there. Find them another place first."
	w.branches.erase(b)
	return ""

# ---------- what it brings ----------

## How present the company is in a region, 0..1.
static func strength(w: Dictionary, b: Dictionary) -> float:
	if not b.ready:
		return 0.0
	var n := 0.0
	for e in Centre.crew(w, int(b.id)):
		n += {"sales": 1.3, "marketing": 1.2, "support": 1.0, "product": 0.7}.get(e.dept, 0.4) * Staff.main_skill(e) / 50.0
	return n / (n + 6.0)

## More customers choose a company that is at home where they live.
static func pull(w: Dictionary) -> float:
	var s := 0.0
	for b in all(w):
		s += C.REGIONS[b.region].share * strength(w, b) * 0.55
	return 1.0 + s

## Support people in regions far apart answer around the clock.
static func clock(w: Dictionary) -> float:
	if all(w).is_empty():
		return 1.0
	var hours := [float(Net.HOUR[w.co.region])]
	for b in ready(w):
		if Centre.crew(w, int(b.id)).any(func(e): return e.dept == "support"):
			hours.append(float(Net.HOUR[b.region]))
	var far := 0.0
	for a in hours:
		for c in hours:
			var d := absf(a - c)
			far = maxf(far, minf(d, 24.0 - d))
	return 1.0 + 0.16 * clampf(far / 8.0, 0.0, 1.0)

## The hour there while it is this hour at home.
static func hour(w: Dictionary, id: int, home: float) -> float:
	var b := Centre.find(w, id)
	return fposmod(home + Net.HOUR[b.region] - Net.HOUR[w.co.region], 24.0) if b else home
