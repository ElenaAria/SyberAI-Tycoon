class_name Alumni
extends RefCounted
## People who used to work here. They don't disappear: they travel, work for
## others, found companies of their own, and remember how they were treated.
## Some come back years later, and know more than before.

const MOST := 40
const CALL_WAIT := 45
const EVENING_WAIT := 120
const EVENING_COST := 95.0
const PART := 0.15 # what one can buy of a young firm
const NAMES := ["Two Chairs", "Morning Shift", "Small Print", "Open Sunday", "Lemon and Salt", "Third Floor", "Warm Boot", "Paper Boat", "Good Enough", "Blue Door"]
const LETTERS := {
	"travel": ["{name} sends a postcard with a mountain on it. On the back it only says: no meetings.", "{name} has learned to sail, and to cook one dish."],
	"job": ["{name} writes that the coffee is worse over there.", "{name} was promoted at the new place, and tells everybody where they learned it."],
	"study": ["{name} studies again, and is the oldest in the room by eleven years."],
	"firm": ["{name} asks how you survived the first year. You answer honestly.", "{name} has hired the first employee, and is more nervous than on the own first day."],
}

static func all(w: Dictionary) -> Array:
	return w.get_or_add("alumni", [])

static func find(w: Dictionary, id: int) -> Dictionary:
	for a in all(w):
		if int(a.id) == id:
			return a
	return {}

static func main_skill(a: Dictionary) -> float:
	return a.skills.get(C.DEPTS[C.ROLES[a.role].dept].skill, 15.0)

## Somebody left. why: "left", "fired" or "offer" (then where: a rival).
static func add(w: Dictionary, e: Dictionary, why: String, where := "") -> void:
	var years: float = (int(w.day) - int(e.hired)) / 365.0
	if years < 0.2 and int(e.level) < 3:
		return
	var bond: float = 30.0 + e.morale * 0.3 + minf(18.0, years * 5.0) + {"left": 0.0, "fired": -34.0, "offer": -6.0}.get(why, 0.0)
	var plan: String = "job" if where != "" else R.pick(w, ["travel", "job", "job", "study"])
	all(w).append({"id": int(e.id), "name": e.name, "look": int(e.look), "role": e.role, "level": int(e.level), "skills": e.skills.duplicate(), "salary": e.salary, "day": int(w.day), "years": years, "why": why, "where": where, "bond": clampf(bond, 2.0, 95.0), "plan": plan, "called": -999, "wants": false, "firm": {}})
	if all(w).size() > MOST: # those nobody has heard of for the longest time
		for a in all(w):
			if a.firm.is_empty():
				all(w).erase(a)
				break

# ---------- keeping in touch ----------

static func call_up(w: Dictionary, id: int) -> String:
	var a := find(w, id)
	if a.is_empty():
		return "Nobody knows where they are."
	if int(w.day) - int(a.called) < CALL_WAIT:
		return "You talked not long ago."
	a.called = int(w.day)
	a.bond = minf(100.0, a.bond + 7.0)
	match R.integer(w, 0, 4):
		0:
			if w.rnd.active != "":
				w.rnd.progress[w.rnd.active] = w.rnd.progress.get(w.rnd.active, 0.0) + Rnd.cost(w.rnd.active) * 0.03
				World.news(w, "research", "{name} had an idea on the telephone that helps your laboratory.", {"name": a.name})
		1:
			World.fame(w, 0.6)
			World.news(w, "people", "{name} speaks well of you, and people listen.", {"name": a.name})
		2:
			Staff.add_candidate(w, a.role, clampi(int(a.level), 0, 3))
			World.news(w, "people", "{name} knows somebody who fits: a new application.", {"name": a.name})
	return ""

static func evening_cost(w: Dictionary) -> float:
	return roundf(all(w).size() * EVENING_COST * w.cfg.costs)

static func evening(w: Dictionary) -> String:
	if all(w).size() < 3:
		return "There are too few of them for that."
	if int(w.day) - int(w.get("reunion", -999)) < EVENING_WAIT:
		return "The last one isn't long ago."
	if not Fin.can_pay(w, evening_cost(w)):
		return "There isn't enough cash for that."
	Fin.post(w, "operations", -evening_cost(w))
	Fin.record(w, "operations", -evening_cost(w), "An evening with former colleagues")
	w["reunion"] = int(w.day)
	for a in all(w):
		a.bond = minf(100.0, a.bond + 6.0)
	for e in w.staff:
		e.morale = minf(100.0, e.morale + 1.5)
	return ""

# ---------- coming back ----------

static func back_chance(w: Dictionary, a: Dictionary) -> float:
	if a.wants:
		return 1.0
	return clampf(a.bond / 95.0 - (0.35 if a.why == "fired" else 0.0) + (0.2 if a.firm.get("state", "") == "closed" else 0.0) - 0.12, 0.02, 0.95)

static func pay(a: Dictionary) -> float:
	return roundf(Staff.fair_salary(a.role, int(a.level), main_skill(a)) * 1.08 / 50.0) * 50.0

static func ask_back(w: Dictionary, id: int) -> String:
	var a := find(w, id)
	if a.is_empty():
		return "Nobody knows where they are."
	if a.firm.get("state", "") in ["young", "rival"]:
		return "They have a company of their own now."
	if not w.depts[C.ROLES[a.role].dept].open or Life.desks(w) >= Campus.desk_room(w):
		return "There is no free desk."
	if int(w.day) - int(a.get("asked", -999)) < 60:
		return "You asked them not long ago."
	a["asked"] = int(w.day)
	if not R.chance(w, back_chance(w, a)):
		a.bond = maxf(0.0, a.bond - 3.0)
		return "They thank you, and say no."
	_return(w, a)
	return ""

static func _return(w: Dictionary, a: Dictionary) -> void:
	var e := Staff.make_person(w, a.role, int(a.level))
	e.merge({"id": int(a.id), "name": a.name, "look": int(a.look), "skills": a.skills.duplicate(), "salary": pay(a), "morale": 82.0, "trust": 65.0, "mood": "loyal"}, true)
	w.staff.append(e)
	Staff.recount(w)
	Staff.note(w, e, "Came back after {n} years", {"n": T.dec((int(w.day) - int(a.day)) / 365.0, 1)})
	all(w).erase(a)
	World.news(w, "people", "{name} is back. Somebody had kept the mug.", {"name": a.name})
	Progress.award(w, "boomerang")

# ---------- companies of their own ----------

static func _found(w: Dictionary, a: Dictionary) -> void:
	var slot := ""
	if main_skill(a) >= 58.0 and int(w.co.stage) >= 2:
		for d in C.SPINOFFS:
			if Rivals.find(w, d.id).is_empty() and not all(w).any(func(x): return x.firm.get("slot", "") == d.id):
				slot = d.id
				break
	var name: String = Rivals.info(slot).name if slot != "" else NAMES[(int(a.id) + all(w).size()) % NAMES.size()]
	var worth: float = roundf(maxf(180000.0, w.co.valuation * 0.0012) * R.between(w, 0.8, 1.3) / 10000.0) * 10000.0
	a.plan = "firm"
	a.wants = false
	a.firm = {"name": name, "slot": slot, "since": int(w.day), "first": worth, "worth": worth, "share": 0.0, "state": "young"}
	World.news(w, "rivals", "{name}, who used to work for us, founded a company: {firm}.", {"name": a.name, "firm": name})

static func stake_cost(a: Dictionary) -> float:
	return roundf(a.firm.worth * PART * 1.1 / 1000.0) * 1000.0

static func invest(w: Dictionary, id: int) -> String:
	var a := find(w, id)
	if a.is_empty() or a.firm.get("state", "") != "young":
		return "That company no longer exists."
	if a.firm.share > 0.0:
		return "A part of it is already yours."
	if a.bond < 25.0:
		return "They don't want your money."
	var c := stake_cost(a)
	if not Fin.can_pay(w, c):
		return "There isn't enough cash for that."
	Fin.post(w, "fees", -c)
	Fin.record(w, "fees", -c, "A part of {firm}", {"firm": a.firm.name})
	a.firm.share = PART
	a.firm["paid"] = c
	a.firm.worth += c * 0.6
	a.bond = minf(100.0, a.bond + 14.0)
	return ""

static func firm_price(a: Dictionary) -> float:
	return roundf(a.firm.worth * (1.0 - a.firm.share) * lerpf(1.7, 1.2, a.bond / 100.0) / 1000.0) * 1000.0

## Buys the young firm, with everybody in it. Its founder comes home.
static func buy(w: Dictionary, id: int) -> String:
	var a := find(w, id)
	if a.is_empty() or a.firm.get("state", "") != "young":
		return "That company no longer exists."
	if a.bond < 35.0:
		return "They would sell to anybody but you."
	var c := firm_price(a)
	if not Fin.can_pay(w, c):
		return "There isn't enough cash for that."
	Fin.post(w, "fees", -c)
	Fin.record(w, "fees", -c, "The company {firm}", {"firm": a.firm.name})
	var n := clampi(int((int(w.day) - int(a.firm.since)) / 200.0) + 1, 1, 5)
	for i in n:
		if Life.desks(w) + 1 >= Campus.desk_room(w):
			break
		var e := Staff.make_person(w, a.role, 1, 5.0)
		Staff.note(w, e, "Came with {name}", {"name": a.firm.name})
		w.staff.append(e)
	Staff.recount(w)
	World.news(w, "award", "We bought {firm}, and {name} comes home.", {"firm": a.firm.name, "name": a.name})
	_return(w, a)
	return ""

static func _paid_out(w: Dictionary, a: Dictionary, part: float) -> void:
	if a.firm.share <= 0.0:
		return
	var sum: float = a.firm.worth * a.firm.share * part
	Fin.post(w, "other_income", sum)
	Fin.record(w, "other_income", sum, "Our part of {firm} was sold", {"firm": a.firm.name})
	World.news(w, "finance", "Our part of {firm} was sold for {sum}. It had cost {paid}.", {"firm": a.firm.name, "sum": T.money(sum), "paid": T.money(a.firm.get("paid", 0.0))})
	a.firm.share = 0.0

static func _to_rival(w: Dictionary, a: Dictionary) -> void:
	_paid_out(w, a, 1.4)
	var d := Rivals.info(a.firm.slot)
	Rivals.arrive(w, d)
	var r := Rivals.find(w, d.id)
	r.cash = maxf(r.cash, a.firm.worth * 0.8)
	r.cap = maxf(r.cap, Rnd.best_capability(w) * 0.9) # they know how we work
	r.staff = 40.0
	r.models.clear()
	Rivals.equip(w, r)
	for p in Products.live(w).slice(0, 3):
		if not r.products.has(p.segment):
			r.products[p.segment] = {"price": d.price, "customers": 0.0, "since": w.day}
	Pacts.trust(w, d.id, (a.bond - 45.0) * 0.7)
	a.firm.state = "rival"
	World.news(w, "alert", "{firm}, founded by {name}, is a rival now. They know everything you taught them.", {"firm": a.firm.name, "name": a.name})
	World.timeline(w, "{name}, once with us, leads a rival now: {firm}.", {"firm": a.firm.name, "name": a.name})

static func monthly(w: Dictionary) -> void:
	var list := all(w)
	var firms: int = list.filter(func(a): return a.firm.get("state", "") == "young").size()
	for a in list.duplicate():
		var gone: int = int(w.day) - int(a.day)
		var key: String = C.DEPTS[C.ROLES[a.role].dept].skill
		a.skills[key] = minf(97.0, a.skills.get(key, 15.0) + 0.16)
		if gone > 700 and int(a.level) < 4 and R.chance(w, 0.02):
			a.level = int(a.level) + 1
		a.bond = move_toward(a.bond, 30.0, 0.5)
		if a.firm.is_empty():
			if gone > 60 and gone < 1800 and firms < 4 and main_skill(a) > 50.0 and R.chance(w, 0.011 * main_skill(a) / 55.0):
				_found(w, a)
				firms += 1
			elif gone > 200 and a.bond > 66.0 and not a.wants and R.chance(w, 0.03):
				a.wants = true
				World.news(w, "people", "{name} would like to come back.", {"name": a.name})
			elif a.plan in ["travel", "study"] and gone > 300 and R.chance(w, 0.1):
				a.plan = "job"
		elif a.firm.state == "young":
			var f: Dictionary = a.firm
			var age: int = int(w.day) - int(f.since)
			f.worth *= clampf(1.018 + (main_skill(a) - 58.0) * 0.0012 + R.normal(w) * 0.11, 0.7, 1.4)
			if f.worth < f.first * 0.38 or age > 2600 and f.worth < f.first * 1.5:
				f.state = "closed"
				f.share = 0.0
				a.plan = "job"
				a.day = int(w.day)
				a.bond = minf(100.0, a.bond + 6.0)
				World.news(w, "rivals", "{firm} has closed. {name} is looking for something new.", {"firm": f.name, "name": a.name})
			elif f.slot != "" and age > 420 and f.worth > f.first * 1.9:
				_to_rival(w, a)
			elif f.slot == "" and f.worth > f.first * 4.0:
				_paid_out(w, a, 1.0)
				World.news(w, "rivals", "{firm} was sold to a large company. {name} buys a boat.", {"firm": f.name, "name": a.name})
				a.firm = {}
				a.plan = "travel"
				a.day = int(w.day)
	var friends := list.filter(func(a): return a.bond > 40.0 and int(w.day) - int(a.day) > 50)
	if friends and R.chance(w, 0.2):
		var a: Dictionary = R.pick(w, friends)
		World.news(w, "people", R.pick(w, LETTERS["firm" if a.firm.get("state", "") == "young" else ("job" if a.plan == "firm" else a.plan)]), {"name": a.name})
