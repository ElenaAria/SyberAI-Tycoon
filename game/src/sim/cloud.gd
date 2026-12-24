class_name Cloud
extends RefCounted
## The company as a landlord for machines. Other companies rent racks in its
## data centres and bring machines of their own, or rent computing on its
## cards. Tenants take up real racks, power and cooling; each asks for a
## certificate, a temperature and an uptime, and is paid back when the
## company doesn't keep its word.
##
## A certificate belongs to a building. An auditor looks at spare power, spare
## cooling, fire protection, guards and technicians: see checks().

const SETUP := 60000.0 # to open the business: sales pages, contracts, doors with locks
const RACK_MONTH := 1150.0 # for one rack load, without its electricity
const OFFER_DAYS := 45
const AUDIT_DAYS := 21
const VALID_DAYS := 730
const AUDIT_COST := [0.0, 8000.0, 20000.0, 60000.0, 160000.0]
const LEVELS := ["No certificate", "Level 1: ordinary", "Level 2: with reserves", "Level 3: repaired while it runs", "Level 4: survives any single failure"]

## racks: rack loads from, to; kw: for each load; level: certificate; temp: warmest room; up: promised uptime in per cent;
## pay: against the ordinary price; months; cu: computing instead of racks, as a part of what is free
const TRADES := {
	"startup": {"name": "Young company", "racks": [1, 3], "kw": 5.0, "level": 0, "temp": 30.0, "up": 98.0, "pay": 0.9, "months": 6, "weight": 5},
	"shop": {"name": "Online shop", "racks": [1, 8], "kw": 5.0, "level": 1, "temp": 28.0, "up": 99.0, "pay": 1.0, "months": 12, "weight": 6},
	"game": {"name": "Game studio", "racks": [2, 12], "kw": 8.0, "level": 1, "temp": 28.0, "up": 99.3, "pay": 1.05, "months": 12, "weight": 4},
	"school": {"name": "University", "racks": [4, 24], "kw": 9.0, "level": 1, "temp": 28.0, "up": 98.5, "pay": 0.86, "months": 24, "weight": 3},
	"telecom": {"name": "Telephone company", "racks": [10, 70], "kw": 7.0, "level": 2, "temp": 27.0, "up": 99.7, "pay": 1.1, "months": 24, "weight": 3},
	"hospital": {"name": "Hospital group", "racks": [3, 16], "kw": 6.0, "level": 2, "temp": 26.0, "up": 99.8, "pay": 1.35, "months": 36, "weight": 3},
	"bank": {"name": "Bank", "racks": [6, 40], "kw": 7.0, "level": 3, "temp": 25.0, "up": 99.9, "pay": 1.6, "months": 36, "weight": 3},
	"state": {"name": "Public authority", "racks": [16, 140], "kw": 7.0, "level": 3, "temp": 26.0, "up": 99.8, "pay": 1.45, "months": 48, "weight": 2},
	"giant": {"name": "Cloud giant", "racks": [80, 480], "kw": 11.0, "level": 4, "temp": 27.0, "up": 99.9, "pay": 1.25, "months": 60, "weight": 2, "year": 2008.0},
	"film": {"name": "Film studio", "cu": 0.35, "level": 0, "temp": 30.0, "up": 97.0, "pay": 1.0, "months": 6, "weight": 3},
	"lab": {"name": "AI laboratory", "cu": 0.6, "level": 1, "temp": 28.0, "up": 98.5, "pay": 1.15, "months": 12, "weight": 3, "year": 2012.0},
}
const FIRST := ["Aster", "Boreal", "Cinder", "Delphi", "Ember", "Fable", "Garnet", "Harbor", "Indigo", "Juniper", "Kelvin", "Lumen", "Marble", "Nimbus", "Opal", "Pioneer", "Quartz", "Rowan", "Sable", "Tundra", "Umbra", "Vesper", "Willow", "Zephyr"]
const LAST := {"startup": ["Labs", "Works"], "shop": ["Market", "Goods"], "game": ["Games", "Interactive"], "school": ["University", "Institute"], "telecom": ["Telecom", "Mobile"], "hospital": ["Clinics", "Health"], "bank": ["Bank", "Savings"], "state": ["Registry", "Land Office"], "giant": ["Cloud", "Web Services"], "film": ["Pictures", "Animation"], "lab": ["Research", "AI"]}

static func fresh() -> Dictionary:
	return {"open": false, "name": "", "price": 1.0, "fame": 25.0, "tenants": [], "offers": [], "history": [], "month": {"income": 0.0, "refund": 0.0}, "total": 0.0, "lost": 0}

static func of(w: Dictionary) -> Dictionary:
	return w.get_or_add("cloud", fresh())

# ---------- space ----------

static func find(w: Dictionary, id: int) -> Dictionary:
	for t in of(w).tenants:
		if int(t.id) == id:
			return t
	return {}

static func at(w: Dictionary, place: int) -> Array:
	return of(w).tenants.filter(func(t): return int(t.get("place", 0)) == place and not t.has("cu"))

## Rack loads with power that nobody uses: neither the company's own cards nor tenants.
static func free_racks(w: Dictionary, s: Dictionary) -> int:
	return maxi(0, Centre.powered(s.fx) - int(s.get("let", 0)) - ceili(Centre.placed(w).get(int(s.id), 0) / float(Build.RACK_CARDS)))

## Computing of the company's own cards that could be rented out.
static func free_cu(w: Dictionary) -> float:
	var s := Infra.split(w)
	var own := 0.0
	for k in w.infra.gpus:
		own += s.left.get(k, 0.0)
	return own

static func rented_cu(w: Dictionary) -> float:
	return of(w).tenants.reduce(func(s, t): return s + t.get("cu", 0.0), 0.0)

## Notes in each building how much of it is let, for everything that counts racks and heat.
static func settle(w: Dictionary) -> void:
	for s in w.infra.sites:
		var racks := 0
		var kw := 0.0
		for t in at(w, int(s.id)):
			racks += int(t.racks)
			kw += t.racks * t.kw
		s["let"] = racks
		s["let_kw"] = kw

## Who owns which rack of a building: {item id: tenant}. The company's own cards start at the front, tenants at the back.
static func map(w: Dictionary, place: int) -> Dictionary:
	var out := {}
	var list := at(w, place)
	if list.is_empty():
		return out
	var racks: Array = Centre.plan(w, place).get("items", []).filter(func(i): return i.kind in Ops.RACKS)
	var k := racks.size() - 1
	for t in list:
		var left := int(t.racks)
		while left > 0 and k >= 0:
			out[int(racks[k].id)] = t
			left -= int(Build.ITEMS[racks[k].kind].get("load", 1))
			k -= 1
	return out

# ---------- opening, prices ----------

static func problem(w: Dictionary) -> String:
	if of(w).open:
		return "The business is already open."
	if int(w.co.stage) < 2:
		return "That opens at a later company stage."
	if Centre.open(w).is_empty():
		return "Build a data centre first."
	if not Fin.can_pay(w, SETUP * w.cfg.costs):
		return "There isn't enough cash for that."
	return ""

static func start(w: Dictionary, name: String) -> String:
	var err := problem(w)
	if err != "":
		return err
	var c := of(w)
	c.open = true
	c.name = name.strip_edges().left(24) if name.strip_edges() != "" else w.co.name + " Cloud"
	Fin.post(w, "operations", -SETUP * w.cfg.costs)
	World.news(w, "company", "{name} opens: other companies can rent racks and computing from us.", {"name": c.name})
	World.timeline(w, "{name} opens: other companies can rent racks and computing from us.", {"name": c.name})
	for i in 3:
		_offer(w)
	return ""

static func set_price(w: Dictionary, factor: float) -> String:
	if factor < 0.6 or factor > 1.6:
		return "Nobody would take that price seriously."
	of(w).price = factor
	return ""

## What a tenant pays in a month: space or computing, and its electricity.
static func pay_of(w: Dictionary, t: Dictionary) -> float:
	if t.has("cu"):
		return t.pay
	return t.pay + t.racks * t.kw * Energy.DUTY * Energy.HOURS * Energy.market(w, t.region) * 1.12

static func month(w: Dictionary) -> float:
	return of(w).tenants.reduce(func(s, t): return s + pay_of(w, t), 0.0)

# ---------- offers ----------

static func _offer(w: Dictionary) -> void:
	var c := of(w)
	var sites := Centre.open(w)
	if sites.is_empty():
		return
	var pool := []
	for k in TRADES:
		if Era.open(TRADES[k]):
			for i in int(TRADES[k].weight):
				pool.append(k)
	var kind: String = R.pick(w, pool)
	var x: Dictionary = TRADES[kind]
	var s: Dictionary = R.pick(w, sites)
	var o := {"id": World.id(w), "trade": kind, "name": "%s %s" % [R.pick(w, FIRST), R.pick(w, LAST[kind])], "region": s.region, "level": int(x.level), "temp": x.temp, "up": x.up, "months": int(x.months), "until": int(w.day) + OFFER_DAYS}
	if x.has("cu"):
		var most := free_cu(w)
		if most < 2.0:
			return
		o["cu"] = maxf(1.0, roundf(most * x.cu * R.between(w, 0.3, 1.0)))
		o["pay"] = roundf(o.cu * Infra.cu_price(w) * 0.55 * x.pay * c.price * R.between(w, 0.92, 1.1))
	else:
		var all := 0
		for y in sites:
			all = maxi(all, Centre.powered(y.fx))
		if all < int(x.racks[0]):
			return
		o["racks"] = R.integer(w, int(x.racks[0]), mini(int(x.racks[1]), maxi(int(x.racks[0]), int(all * 0.7))))
		o["kw"] = snappedf(x.kw * R.between(w, 0.8, 1.35) * (0.6 + 0.4 * clampf((Era.year - 2000.0) / 20.0, 0.0, 1.6)), 0.1)
		o["pay"] = roundf(o.racks * RACK_MONTH * x.pay * C.REGIONS[s.region].power * w.cfg.costs * c.price * R.between(w, 0.92, 1.1))
	c.offers.append(o)

## What keeps the company from taking this tenant into a building; "" when it fits.
static func fits(w: Dictionary, o: Dictionary, place: int) -> String:
	if o.has("cu"):
		return "" if free_cu(w) >= o.cu else "Not enough free computing: buy cards, or wait until less is needed."
	var s := Centre.find(w, place)
	if s.is_empty() or not s.ready:
		return "Choose a building."
	if s.region != o.region:
		return "They want a building in the region {region}."
	if cert(w, s) < int(o.level):
		return "They ask for a certificate of level {n}."
	if free_racks(w, s) < int(o.racks):
		return "Only {n} rack loads are free there."
	var e := _with(w, s, o.racks * o.kw)
	if e.temp > o.temp:
		return "With their machines the rooms would reach {n} degrees. They want {k} at most."
	if e.need > Energy.feed(w, place):
		return "The power line there is too weak for their machines."
	return ""

static func why(w: Dictionary, o: Dictionary, place: int) -> String:
	var s := Centre.find(w, place)
	var text := fits(w, o, place)
	return "" if text == "" else T.t(text, {"region": "=" + C.REGIONS[o.region].name, "n": (T.dec(_with(w, s, o.racks * o.kw).temp, 0) if text.begins_with("With") else (free_racks(w, s) if text.begins_with("Only") else int(o.level))) if s else 0, "k": T.dec(o.temp, 0)})

## The building with so many kilowatts more, everything busy.
static func _with(w: Dictionary, s: Dictionary, kw: float) -> Dictionary:
	var own: float = Energy.machines(w, true) * Centre.placed(w).get(int(s.id), 0) / maxf(1.0, Infra.cards(w))
	return Energy.building(w, s.fx, Energy.clime(s), own + s.get("let_kw", 0.0) * Energy.DUTY + kw * Energy.DUTY)

static func accept(w: Dictionary, id: int, place: int) -> String:
	var c := of(w)
	for o in c.offers:
		if int(o.id) != id:
			continue
		var err := why(w, o, place)
		if err != "":
			return err
		var t: Dictionary = o.duplicate()
		t.erase("until")
		t.merge({"place": place if not o.has("cu") else 0, "since": w.day, "ends": int(w.day) + int(o.months) * 30, "mood": 65.0, "hours": 0.0, "last": 100.0, "paid": 0.0})
		c.tenants.append(t)
		c.offers.erase(o)
		settle(w)
		World.news(w, "company", "{name} rents from us: {pay} a month.", {"name": t.name, "pay": T.money(pay_of(w, t))})
		if c.tenants.size() == 1:
			Progress.award(w, "landlord")
		return ""
	return "That offer is no longer open."

static func decline(w: Dictionary, id: int) -> String:
	of(w).offers = of(w).offers.filter(func(o): return int(o.id) != id)
	return ""

## The company ends a contract: it pays three months.
static func quit_cost(w: Dictionary, t: Dictionary) -> float:
	return pay_of(w, t) * 3.0

static func evict(w: Dictionary, id: int) -> String:
	var t := find(w, id)
	if t.is_empty():
		return "That tenant is gone already."
	if not Fin.can_pay(w, quit_cost(w, t)):
		return "There isn't enough cash for that."
	Fin.post(w, "penalties", -quit_cost(w, t))
	of(w).fame = maxf(0.0, of(w).fame - 6.0)
	_gone(w, t)
	return ""

static func _gone(w: Dictionary, t: Dictionary) -> void:
	of(w).tenants.erase(t)
	settle(w)

# ---------- time ----------

## Hours a tenant's machines stood still today, or stood in a room warmer than agreed.
static func bad_hours(w: Dictionary, t: Dictionary) -> float:
	if t.has("cu"):
		var got: float = Infra.split(w).by.get("tenants", 0.0) / maxf(0.001, rented_cu(w))
		return 24.0 * clampf(1.0 - got, 0.0, 1.0)
	var p := int(t.place)
	var e := Energy.place(w, p)
	var h := 0.0
	if e.is_empty():
		return 24.0
	h += clampf((e.temp - t.temp) * 0.8, 0.0, 12.0) if e.temp > t.temp + 0.5 else 0.0
	h += 24.0 * (1.0 - e.lit)
	h += Ops.stands(w, p, t)
	return minf(24.0, h)

static func daily(w: Dictionary) -> void:
	var c := of(w)
	for t in c.tenants:
		var h := bad_hours(w, t)
		t.hours += h
		t.mood = clampf(lerpf(t.mood, 88.0 if h <= 0.0 else 30.0, 0.012) - h * 0.35, 0.0, 100.0)
	for s in w.infra.sites: # the auditor comes
		if s.has("audit") and int(w.day) >= int(s.audit.day):
			_judge(w, s)

static func weekly(w: Dictionary) -> void:
	var c := of(w)
	if not c.open:
		return
	c.offers = c.offers.filter(func(o): return int(o.until) > int(w.day))
	var free := Centre.open(w).reduce(func(n, s): return n + free_racks(w, s), 0) as int
	var n: float = (0.25 + c.fame / 45.0 + minf(1.0, free / 400.0)) * pow(c.price, -2.2) * World.mod(w, "demand")
	while n > 0.0 and c.offers.size() < 12:
		if R.chance(w, minf(1.0, n)):
			_offer(w)
		n -= 1.0

static func monthly(w: Dictionary) -> void:
	var c := of(w)
	var income := 0.0
	var refund := 0.0
	for t in c.tenants.duplicate():
		var pay := pay_of(w, t)
		var up: float = 100.0 * (1.0 - t.hours / 720.0)
		t.last = up
		t.paid += pay
		income += pay
		if up < t.up: # a tenth of the rent for each step below the promise, up to all of it
			var back: float = pay * clampf((t.up - up) / maxf(0.05, 100.0 - t.up) * 0.1, 0.05, 1.0)
			refund += back
			t.mood = maxf(0.0, t.mood - 5.0)
			World.news(w, "alert", "{name} gets {sum} back: its machines ran {a} of the time, we promised {b}.", {"name": t.name, "sum": T.money(back), "a": T.pct(up / 100.0, 2), "b": T.pct(t.up / 100.0, 2)})
		t.hours = 0.0
		if t.mood < 22.0:
			c.lost = int(c.lost) + 1
			c.fame = maxf(0.0, c.fame - 8.0)
			World.news(w, "alert", "{name} moves its machines to another company.", {"name": t.name})
			_gone(w, t)
		elif int(w.day) >= int(t.ends):
			if t.mood > 55.0 and R.chance(w, 0.35 + t.mood / 160.0):
				t.ends = int(w.day) + int(t.months) * 30
				t.pay = roundf(t.pay * R.between(w, 1.0, 1.07))
				World.news(w, "company", "{name} stays for {n} more months.", {"name": t.name, "n": int(t.months)})
			else:
				World.news(w, "company", "The contract with {name} has ended.", {"name": t.name})
				_gone(w, t)
	if income > 0.0:
		Fin.post(w, "cloud_sales", income)
	if refund > 0.0:
		Fin.post(w, "penalties", -refund)
	if c.open:
		var mood: float = c.tenants.reduce(func(s, t): return s + t.mood, 0.0) / c.tenants.size() if c.tenants else 40.0
		c.fame = clampf(lerpf(c.fame, mood * 0.6 + minf(40.0, sqrt(income) / 25.0), 0.08), 0.0, 100.0)
		c.total += income
		c.history.append({"day": w.day, "income": income, "refund": refund, "tenants": c.tenants.size(), "racks": c.tenants.reduce(func(s, t): return s + int(t.get("racks", 0)), 0), "mood": mood})
		if c.history.size() > 120:
			c.history.pop_front()
	for s in w.infra.sites: # certificates run out, and are lost when the building no longer deserves them
		if int(s.get("cert", 0)) > 0 and int(w.day) >= int(s.cert_until):
			World.news(w, "alert", "The certificate of {place} has run out. Ask for a new audit.", {"place": Centre.title(w, int(s.id))})
			s.cert = 0

# ---------- certificates ----------

static func cert(w: Dictionary, s: Dictionary) -> int:
	return int(s.get("cert", 0))

## What an auditor asks of a building for a level: [[text, vars, passed]]
static func checks(w: Dictionary, s: Dictionary, level: int) -> Array:
	var fx: Dictionary = s.fx
	var load := float(maxi(1, Centre.powered(fx)))
	var e := _with(w, s, 0.0)
	var can: float = e.plant
	for h in e.halls:
		can += h.air + h.liquid
	var spare: float = can / maxf(0.1, e.heat)
	var add := func(out: Array, text: String, vars: Dictionary, ok: bool): out.append([text, vars, ok])
	var out := []
	add.call(out, "Racks with power: {n}", {"n": Centre.powered(fx)}, Centre.powered(fx) > 0)
	add.call(out, "No server room warmer than {n} degrees", {"n": 27 if level < 3 else 26}, e.temp <= (27.0 if level < 3 else 26.0) and not e.halls.is_empty())
	if level >= 2:
		add.call(out, "Backup power for every rack: {a} of {b}", {"a": int(fx.ups), "b": int(load)}, fx.ups >= load)
		add.call(out, "Gas fire suppression in every server room", {}, fx.halls.all(func(h): return h.suppress > 0))
		add.call(out, "Cooling with a quarter in reserve: {n}", {"n": T.pct(spare)}, spare >= 1.25)
	if level >= 3:
		add.call(out, "Power circuits with a quarter in reserve: {a} of {b}", {"a": int(fx.feeds), "b": ceili(load * 1.25)}, fx.feeds >= load * 1.25)
		add.call(out, "Somebody watches the machines: {n}", {"n": T.pct(Centre.watch(w))}, Centre.watch(w) >= 0.75)
		add.call(out, "Technicians on the spot: {a} of {b}", {"a": Centre.crew(w, int(s.id)).size(), "b": Centre.wanted(s)}, Centre.crew(w, int(s.id)).size() >= Centre.wanted(s))
	if level >= 4:
		add.call(out, "Twice the power circuits: {a} of {b}", {"a": int(fx.feeds), "b": int(load * 2.0)}, fx.feeds >= load * 2.0)
		add.call(out, "Twice the backup power: {a} of {b}", {"a": int(fx.ups), "b": int(load * 2.0)}, fx.ups >= load * 2.0)
		add.call(out, "Cooling with a half in reserve: {n}", {"n": T.pct(spare)}, spare >= 1.5)
		add.call(out, "A security room in the building", {}, fx.guard > 0)
	add.call(out, "No open failure in the building", {}, Ops.open_at(w, int(s.id)).is_empty())
	return out

static func ask_audit(w: Dictionary, id: int, level: int) -> String:
	var s := Centre.find(w, id)
	if s.is_empty() or not s.ready:
		return "Choose a building."
	if level < 1 or level > 4:
		return "Choose a level."
	if s.has("audit"):
		return "An auditor is already on the way."
	if cert(w, s) >= level and int(s.cert_until) - int(w.day) > 120:
		return "The building already has that certificate."
	var cost: float = AUDIT_COST[level] * w.cfg.costs
	if not Fin.can_pay(w, cost):
		return "There isn't enough cash for that."
	Fin.post(w, "fees", -cost)
	s["audit"] = {"level": level, "day": int(w.day) + AUDIT_DAYS}
	return ""

static func _judge(w: Dictionary, s: Dictionary) -> void:
	var level := int(s.audit.level)
	s.erase("audit")
	var bad := checks(w, s, level).filter(func(x): return not x[2])
	var place := Centre.title(w, int(s.id))
	if bad.is_empty():
		s["cert"] = maxi(level, cert(w, s))
		s["cert_until"] = int(w.day) + VALID_DAYS
		World.fame(w, level * 1.2)
		of(w).fame = minf(100.0, of(w).fame + level * 2.0)
		World.news(w, "award", "{place} passed its audit: {level}.", {"place": place, "level": "=" + LEVELS[level]})
		World.timeline(w, "{place} passed its audit: {level}.", {"place": place, "level": "=" + LEVELS[level]})
		if level == 4:
			Progress.award(w, "fortress")
	else:
		World.news(w, "alert", "{place} failed its audit. {n} things were missing, the first: {what}", {"place": place, "n": bad.size(), "what": T.t(bad[0][0], bad[0][1])})
