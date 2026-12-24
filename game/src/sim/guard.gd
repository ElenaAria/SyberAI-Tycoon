class_name Guard
extends RefCounted
## Hackers who want in, somebody inside who tells too much, and what the
## company may find out about others. All of it is made up by the game's own
## rules: nothing here knows how a real attack works.

const MEASURES := {
	"keys": {"name": "Two keys for every door", "month": 14.0, "block": 0.24, "text": "A password alone opens nothing any more. People complain for a week."},
	"lessons": {"name": "Lessons for everybody", "month": 11.0, "block": 0.16, "text": "Four times a year: who writes such letters, and why nobody should click on them."},
	"copies": {"name": "Copies in another building", "month": 22.0, "block": 0.0, "text": "Doesn't stop anybody. But whatever they break is back by the evening."},
	"trap": {"name": "A false treasure", "month": 17.0, "block": 0.14, "text": "A wonderful folder full of nonsense. Whoever opens it is seen."},
	"friends": {"name": "Friendly burglars", "month": 38.0, "block": 0.26, "text": "They are paid for breaking in, and tell you how they did it."},
}
const KINDS := {
	"locked": {"p": 1.0, "stage": 1}, "copied": {"p": 1.0, "stage": 1}, "stolen": {"p": 0.8, "stage": 2}, "letter": {"p": 0.9, "stage": 0},
}
const SPIES := {
	"read": {"name": "Read what everybody can read", "cost": 0.4, "risk": 0.0, "days": 20, "text": "Job adverts, talks, the menu of their canteen. It is surprising how much is in there."},
	"detective": {"name": "A discreet detective", "cost": 3.0, "risk": 0.13, "days": 30, "text": "Sits in a café opposite for a month, and has opinions about everybody's shoes."},
	"inside": {"name": "A friend inside", "cost": 8.0, "risk": 0.3, "days": 45, "text": "Somebody over there is unhappy and likes to talk. If it comes out, everybody will talk."},
}
const CLUES := ["dept", "since", "level", "name", "pay"]
const SEARCHES := {
	"doors": {"name": "Read the lists of the doors", "days": 6, "cost": 0.2, "morale": 0.0, "text": "Slow, dull, and nobody notices."},
	"ask": {"name": "Ask everybody", "days": 3, "cost": 0.0, "morale": -2.5, "text": "Quick. Afterwards everybody looks at everybody."},
	"bait": {"name": "Tell each of them something else", "days": 9, "cost": 0.6, "morale": 0.0, "clues": 2, "text": "Six false secrets for six people. Then you wait which one comes back."},
}

static func fresh() -> Dictionary:
	return {"on": [], "hit": -999, "log": [], "stopped": 0, "mole": {}, "next": 0, "spy": {}, "known": {}, "caught": 0}

static func of(w: Dictionary) -> Dictionary:
	return w.get_or_add("guard", fresh())

static func note(w: Dictionary, text: String, vars := {}) -> void:
	of(w).log.push_front({"day": int(w.day), "text": text, "vars": vars})
	if of(w).log.size() > 25:
		of(w).log.pop_back()

# ---------- walls ----------

static func month(w: Dictionary) -> float:
	var s := 0.0
	for k in w.get("guard", {}).get("on", []):
		s += MEASURES[k].month * (w.staff.size() + 6)
	return s * w.cfg.costs

static func cost_of(w: Dictionary, k: String) -> float:
	return MEASURES[k].month * (w.staff.size() + 6) * w.cfg.costs

static func set_on(w: Dictionary, k: String, on: bool) -> String:
	if not MEASURES.has(k):
		return "Choose something to do."
	var l: Array = of(w).on
	if on and not k in l: l.append(k)
	if not on: l.erase(k)
	return ""

## The part of all attacks that is stopped at the door.
static func wall(w: Dictionary) -> float:
	var open := 1.0
	for k in of(w).on:
		open *= 1.0 - MEASURES[k].block
	var team: float = Staff.eff(w, "security") if w.depts.security.open else 0.12
	return clampf(1.0 - open * (1.0 - 0.55 * clampf(team, 0.0, 1.0)), 0.0, 0.97)

## Attempts in a month: whoever has something is worth a visit.
static func danger(w: Dictionary) -> float:
	var rich: float = minf(1.0, Products.mrr(w) / 3e6) + minf(1.0, Products.customers(w) / 150000.0) + (0.8 if Rnd.best_capability(w) > Market.best_rival_capability(w) and Era.year > 2016.0 else 0.0)
	return (0.02 + 0.09 * rich) * w.cfg.events

static func strike(w: Dictionary, kind := "") -> String:
	if kind == "":
		var pool := []
		for k in KINDS:
			if int(w.co.stage) >= KINDS[k].stage and (k != "stolen" or not w.models.is_empty()):
				for i in int(KINDS[k].p * 10.0): pool.append(k)
		kind = R.pick(w, pool)
	if R.chance(w, wall(w)):
		of(w).stopped = int(of(w).stopped) + 1
		note(w, {"locked": "Somebody tried to lock our files, and didn't get past the door.", "copied": "Somebody looked for our customers' data, and found a wall.", "stolen": "Somebody reached for a model, and got a folder full of nonsense." if "trap" in of(w).on else "Somebody reached for a model, and was seen.", "letter": "A false invoice came by mail. Somebody asked twice."}[kind])
		return "stopped"
	of(w).hit = int(w.day)
	if kind == "letter":
		var sum: float = roundf(Crisis.unit(w) * R.between(w, 0.25, 0.7) / 100.0) * 100.0
		Fin.post(w, "penalties", -sum)
		Fin.record(w, "penalties", -sum, "An invoice nobody had ordered")
		note(w, "Somebody paid a false invoice: {sum}.", {"sum": T.money(sum)})
		World.news(w, "alert", "Somebody paid a false invoice: {sum}.", {"sum": T.money(sum)})
	else:
		if not Crisis.of(w).open.is_empty():
			return "later"
		note(w, {"locked": "All our files were locked by strangers.", "copied": "Strangers copied data of our customers.", "stolen": "One of our models was stolen."}[kind])
		Crisis.start(w, "hack_" + kind + ("_copy" if kind == "locked" and "copies" in of(w).on else ""))
	return "hit"

# ---------- somebody inside ----------

static func _suspect(e: Dictionary) -> Dictionary:
	return {"id": int(e.id), "out": false}

## Somebody starts to talk. Five innocent people look just as suspicious.
static func infect(w: Dictionary) -> bool:
	var pool: Array = w.staff.filter(func(e): return e.role != "ceo" and int(w.day) - int(e.hired) > 30)
	var alive: Array = w.rivals.filter(func(r): return r.alive)
	if pool.size() < 8 or alive.is_empty() or not of(w).mole.is_empty():
		return false
	var sad := pool.duplicate()
	sad.sort_custom(func(a, b): return a.morale < b.morale)
	var mole: Dictionary = R.pick(w, sad.slice(0, maxi(4, sad.size() / 3)))
	pool.erase(mole)
	var list := [_suspect(mole)]
	while list.size() < 6:
		var e: Dictionary = R.pick(w, pool)
		pool.erase(e)
		list.append(_suspect(e))
	list.sort_custom(func(a, b): return a.id < b.id)
	of(w).mole = {"id": int(mole.id), "rival": R.pick(w, alive).id, "since": int(w.day), "known": false, "list": list, "clues": [], "search": {}}
	return true

static func fact(w: Dictionary, e: Dictionary, k: String) -> Variant:
	match k:
		"dept": return e.dept
		"since": return int(World.date(int(e.hired)).year)
		"level": return int(e.level)
		"name": return e.name.substr(0, 1).to_upper() <= "M"
		"pay": return e.salary > median(w)
	return null

static func median(w: Dictionary) -> float:
	var s: Array = of(w).mole.list.map(func(x): return Staff.find(w, int(x.id)).get("salary", 0.0))
	s.sort()
	return (s[2] + s[3]) / 2.0

static func clue_text(c: Dictionary) -> Array: # [text, vars]
	match c.kind:
		"dept": return ["The files came from this department: {x}." if c.yes else "It wasn't anybody from this department: {x}.", {"x": "=" + C.DEPTS[c.value].name}]
		"since": return ["Whoever it is came in {x} or later." if c.yes else "Whoever it is was here before {x}.", {"x": int(c.value)}]
		"level": return ["Only people from this level on could open that folder: {x}." if c.yes else "It is somebody below this level: {x}.", {"x": "=" + C.LEVELS[int(c.value)]}]
		"name": return ["A note is signed with one letter, from the first half of the alphabet: A to M." if c.yes else "A note is signed with one letter, from the second half of the alphabet: N to Z.", {}]
		"pay": return ["It is one of the three with the higher pay." if c.yes else "It is one of the three with the lower pay.", {}]
	return ["", {}]

static func fits(w: Dictionary, e: Dictionary, c: Dictionary) -> bool:
	var f = fact(w, e, c.kind)
	match c.kind:
		"dept": return (f == c.value) == c.yes
		"since", "level": return (int(f) >= int(c.value)) == c.yes
	return f == c.yes

## A true sentence about the mole that at least one of those who are left doesn't fit.
static func _clue(w: Dictionary) -> bool:
	var m: Dictionary = of(w).mole
	var mole := Staff.find(w, int(m.id))
	var left: Array = m.list.filter(func(x): return not x.out).map(func(x): return Staff.find(w, int(x.id))).filter(func(e): return not e.is_empty())
	var pool := []
	for k in CLUES:
		var values := left.map(func(e): return fact(w, e, k))
		for v in values:
			var c := {"kind": k, "value": v, "yes": true}
			if k in ["name", "pay"]:
				c.yes = fact(w, mole, k)
			else:
				c.yes = fits(w, mole, {"kind": k, "value": v, "yes": true})
			var gone: int = left.filter(func(e): return not fits(w, e, c)).size()
			if gone > 0 and gone <= 3 and not m.clues.any(func(x): return x.kind == c.kind and x.value == c.value):
				pool.append(c)
	if pool.is_empty():
		return false
	m.clues.append(R.pick(w, pool))
	return true

static func search(w: Dictionary, how: String) -> String:
	var m: Dictionary = of(w).mole
	if m.is_empty() or not m.known:
		return "There is nothing to look for."
	if m.search:
		return "They are already looking."
	if not SEARCHES.has(how):
		return "Choose something to do."
	var x: Dictionary = SEARCHES[how]
	var c: float = roundf(Crisis.unit(w) * x.cost)
	if not Fin.can_pay(w, c):
		return "There isn't enough cash for that."
	Fin.post(w, "operations", -c)
	if x.morale != 0.0:
		for e in w.staff:
			e.morale = clampf(e.morale + x.morale, 0.0, 100.0)
	m.search = {"how": how, "due": int(w.day) + x.days}
	return ""

## The player's own mark on a card: "not this one". It changes nothing else.
static func cross(w: Dictionary, id: int) -> void:
	for x in of(w).mole.get("list", []):
		if int(x.id) == id:
			x.out = not x.out

static func accuse(w: Dictionary, id: int) -> String:
	var o := of(w)
	var m: Dictionary = o.mole
	var e := Staff.find(w, id)
	if m.is_empty() or e.is_empty():
		return "There is nothing to look for."
	if id == int(m.id):
		var r := Rivals.find(w, m.rival)
		if r:
			r.progress = 0.0
			r.talent = maxf(0.7, r.talent - 0.06)
		World.news(w, "award", "It was {name}. Everybody is relieved, and a little sad.", {"name": e.name})
		note(w, "It was {name}, for {rival}.", {"name": e.name, "rival": Rivals.info(m.rival).get("name", "")})
		o.caught = int(o.caught) + 1
		Progress.award(w, "spy_catcher")
		o.mole = {}
		e.morale = 10.0
		Staff._leave(w, e, "fired")
		for x in w.staff:
			x.morale = clampf(x.morale + 3.0, 0.0, 100.0)
	else:
		note(w, "It wasn't {name}.", {"name": e.name})
		World.news(w, "alert", "It wasn't {name}, who leaves without a word. Nobody eats lunch today.", {"name": e.name})
		for i in m.list.duplicate():
			if int(i.id) == id: m.list.erase(i)
		e.morale = 5.0
		Staff._leave(w, e, "fired")
		for x in w.staff:
			x.morale = clampf(x.morale - 6.0, 0.0, 100.0)
	return ""

# ---------- looking at others ----------

static func spy_cost(w: Dictionary, how: String) -> float:
	return roundf(Crisis.unit(w) * SPIES[how].cost / 100.0) * 100.0

static func spy(w: Dictionary, rival: String, how: String) -> String:
	var r := Rivals.find(w, rival)
	if r.is_empty() or not r.alive or not SPIES.has(how):
		return "That company no longer exists."
	if of(w).spy:
		return "One curiosity at a time."
	if not Fin.can_pay(w, spy_cost(w, how)):
		return "There isn't enough cash for that."
	Fin.post(w, "operations", -spy_cost(w, how))
	of(w).spy = {"rival": rival, "how": how, "due": int(w.day) + SPIES[how].days}
	return ""

static func _spied(w: Dictionary) -> void:
	var o := of(w)
	var s: Dictionary = o.spy
	o.spy = {}
	var r := Rivals.find(w, s.rival)
	if r.is_empty() or not r.alive:
		return
	if R.chance(w, SPIES[s.how].risk):
		var sum: float = roundf(Crisis.unit(w) * 5.0)
		Fin.post(w, "penalties", -sum)
		Fin.record(w, "penalties", -sum, "Compensation for spying")
		World.fame(w, -7.0)
		Social._mood(w, -10.0)
		Pacts.trust(w, s.rival, -30.0)
		note(w, "{rival} caught our curious friend. It costs {sum}, and a lot of trust.", {"rival": r.name, "sum": T.money(sum)})
		World.news(w, "alert", "{rival} caught our curious friend. It costs {sum}, and a lot of trust.", {"rival": r.name, "sum": T.money(sum)})
		return
	o.known[s.rival] = {"day": int(w.day), "cap": r.cap, "progress": r.progress, "cash": r.cash, "staff": r.staff}
	var gain: float = {"read": 0.0, "detective": 0.05, "inside": 0.16}[s.how]
	if w.rnd.active != "" and gain > 0.0 and r.cap > Rnd.best_capability(w) * 0.8:
		w.rnd.progress[w.rnd.active] = w.rnd.progress.get(w.rnd.active, 0.0) + Rnd.cost(w.rnd.active) * gain
	note(w, "We know more about {rival} now.", {"rival": r.name})
	World.news(w, "rivals", "We know more about {rival} now.", {"rival": r.name})

# ---------- time passes ----------

static func daily(w: Dictionary) -> void:
	var o := of(w)
	if o.spy and int(w.day) >= int(o.spy.due):
		_spied(w)
	var m: Dictionary = o.mole
	if m.is_empty():
		return
	if Staff.find(w, int(m.id)).is_empty(): # gone by themself
		if m.known:
			note(w, "Nothing leaves the building any more. Whoever it was is no longer here.")
		o.mole = {}
		return
	if not m.known and int(w.day) - int(m.since) > 40:
		m.known = true
		World.news(w, "alert", "{rival} knows things that only we can know. Somebody here talks.", {"rival": Rivals.info(m.rival).get("name", "")})
	if m.search and int(w.day) >= int(m.search.due):
		var n := 0
		for i in int(SEARCHES[m.search.how].get("clues", 1)):
			n += 1 if _clue(w) else 0
		m.search = {}
		World.news(w, "people", "The search has found something." if n else "The search has found nothing new.", {})

static func weekly(w: Dictionary) -> void:
	var o := of(w)
	var m: Dictionary = o.mole
	if m:
		var r := Rivals.find(w, m.rival)
		if r and r.alive:
			r.progress += 0.03 if r.cap < Rnd.best_capability(w) else 0.01 # what they hear saves them work
			r.cash += Crisis.unit(w) * 0.1

static func monthly(w: Dictionary) -> void:
	if month(w) > 0.0:
		Fin.post(w, "operations", -month(w))
	if int(w.day) < 200 or w.guide.on and int(w.guide.step) < Guide.STEPS.size():
		return
	if R.chance(w, danger(w)):
		strike(w)
	var o := of(w)
	if int(w.co.stage) >= 2 and w.staff.size() >= 14 and int(w.day) > int(o.next) and o.mole.is_empty():
		if R.chance(w, 0.035 * w.cfg.events * (1.3 - Staff.average(w, "morale") / 200.0)) and infect(w):
			o.next = int(w.day) + 900
