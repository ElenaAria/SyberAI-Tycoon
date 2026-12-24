class_name Life
extends RefCounted
## Everyday life in the company: what it gives its people besides a salary,
## where and when they work, parties, and the office cat.

const PERKS := {
	"food": {"name": "Free lunch", "cost": 130.0, "morale": 2.5, "text": "A cook, and tables where departments mix."},
	"doctor": {"name": "Private doctor", "cost": 95.0, "morale": 1.5, "stay": 0.08, "text": "Nobody waits three weeks for an appointment."},
	"sport": {"name": "Gym and bicycles", "cost": 60.0, "morale": 1.2, "text": "Some even use them."},
	"kids": {"name": "Kindergarten", "cost": 210.0, "morale": 2.0, "stay": 0.22, "text": "Parents stay with companies that think of them."},
	"travel": {"name": "Paid way to work", "cost": 70.0, "morale": 0.8, "text": "Train tickets and fuel."},
	"learn": {"name": "A day a month to learn", "cost": 40.0, "morale": 1.0, "grow": 0.004, "work": -0.02, "text": "Everybody gets better at their trade, a little every day."},
	"friday": {"name": "Friday afternoons off", "cost": 0.0, "morale": 5.0, "work": -0.07, "text": "Less work gets done, and people come back on Monday."},
}
const HOME := [ # days a week at home: [morale, work]
	[0.0, 0.0], [1.5, 0.01], [3.0, 0.015], [3.4, -0.01], [2.6, -0.055]]
const PARTIES := {
	"cake": {"name": "Cake in the kitchen", "cost": 18.0, "morale": 2.0, "friends": 0.25, "wait": 25, "text": "Somebody has a birthday. Somebody always has."},
	"evening": {"name": "An evening out", "cost": 85.0, "morale": 5.0, "friends": 0.6, "wait": 60, "text": "Dinner, music, and photographs nobody wants to see again."},
	"trip": {"name": "A weekend in the mountains", "cost": 520.0, "morale": 11.0, "friends": 1.4, "wait": 240, "text": "Tents, fire, and the quiet colleague who sings."},
}
const NIGHT := 0.18 # more pay for those who work at night
const CAT_JOKES := [
	"{cat} walked across a keyboard. The change passed all tests.",
	"{cat} slept on the warmest server. Nobody dared to restart it.",
	"{cat} joined a meeting with investors. It was the best part, they said.",
	"{cat} pushed a cup from a desk, slowly, and looked at everybody while doing it.",
	"{cat} brought a mouse. It belonged to a computer.",
	"Somebody gave {cat} an e-mail address. It has eleven unread messages.",
	"{cat} sat in the box of a graphics card for six hours. The card is somewhere on the floor.",
	"A client asked for {cat} by name.",
]
const COATS := 5

static func fresh() -> Dictionary:
	return {"perks": [], "home": 0, "night": false, "last": {}, "cat": {}, "spent": 0.0, "parties": 0}

static func of(w: Dictionary) -> Dictionary:
	return w.get_or_add("life", fresh())

static func sum(w: Dictionary, key: String) -> float:
	var l: Dictionary = w.get("life", {})
	if l.is_empty():
		return 0.0
	var s := 0.0
	for p in l.perks:
		s += PERKS[p].get(key, 0.0)
	return s

## What all of it adds to everybody's morale.
static func morale(w: Dictionary) -> float:
	var l: Dictionary = w.get("life", {})
	if l.is_empty():
		return 0.0
	return sum(w, "morale") + HOME[int(l.home)][0] + (1.2 if l.cat else 0.0) - (1.5 if l.night else 0.0)

static func work(w: Dictionary) -> float:
	var l: Dictionary = w.get("life", {})
	return 1.0 + sum(w, "work") + HOME[int(l.home)][1] if l else 1.0

## How many desks the office needs when some people are at home every day.
static func desks(w: Dictionary) -> int:
	var n := Centre.in_office(w)
	var h := int(w.get("life", {}).get("home", 0))
	return ceili(n * (1.0 - 0.16 * h)) if h else n

static func at_home(w: Dictionary, e: Dictionary) -> bool:
	var h := int(w.get("life", {}).get("home", 0))
	return h > 0 and e.role != "ceo" and (absi(hash(int(e.id))) + int(w.day)) % 5 < h

## A month's money for all of this.
static func month(w: Dictionary) -> float:
	var l := of(w)
	var n: int = w.staff.size()
	var pay := 0.0
	if l.night:
		for e in w.staff:
			if e.dept in ["infra", "support", "security"]:
				pay += e.salary * NIGHT
	return (sum(w, "cost") * n + (60.0 if l.cat else 0.0)) * w.cfg.costs + pay

static func set_perk(w: Dictionary, id: String, on: bool) -> String:
	if not PERKS.has(id):
		return "That doesn't exist."
	var l := of(w)
	if on and not l.perks.has(id):
		l.perks.append(id)
	elif not on and l.perks.has(id):
		l.perks.erase(id)
		for e in w.staff: # nobody likes to lose something
			e.morale = clampf(e.morale - PERKS[id].morale * 2.0, 0.0, 100.0)
	return ""

static func set_home(w: Dictionary, n: int) -> String:
	if n < 0 or n >= HOME.size():
		return "Choose a different setting."
	of(w).home = n
	return ""

static func set_night(w: Dictionary, on: bool) -> String:
	if on and int(w.co.stage) < 2:
		return "That opens at a later company stage."
	of(w).night = on
	return ""

static func party_cost(w: Dictionary, id: String) -> float:
	return PARTIES[id].cost * w.staff.size() * w.cfg.costs

static func party_problem(w: Dictionary, id: String) -> String:
	if w.staff.size() < 3:
		return "A party for two is a dinner."
	if int(w.day) - int(of(w).last.get(id, -9999)) < PARTIES[id].wait:
		return "The last one isn't long ago."
	if not Fin.can_pay(w, party_cost(w, id)):
		return "There isn't enough cash for that."
	return ""

static func party(w: Dictionary, id: String) -> String:
	if not PARTIES.has(id):
		return "That doesn't exist."
	var err := party_problem(w, id)
	if err != "":
		return err
	var p: Dictionary = PARTIES[id]
	var cost := party_cost(w, id)
	Fin.post(w, "operations", -cost)
	of(w).last[id] = int(w.day)
	of(w).parties = int(of(w).parties) + 1
	for e in w.staff:
		e.morale = clampf(e.morale + p.morale, 0.0, 100.0)
	var pairs: float = p.friends * sqrt(w.staff.size())
	for i in int(pairs) + (1 if R.chance(w, pairs - floorf(pairs)) else 0):
		befriend(w)
	World.news(w, "people", {"cake": "There was cake. There is none left.", "evening": "Everybody was out together last night. The office is quiet this morning.", "trip": "The company is back from the mountains, with sunburn and new friendships."}[id])
	if id == "trip":
		Progress.award(w, "campfire")
	return ""

## Two people who weren't friends before.
static func befriend(w: Dictionary) -> void:
	var list: Array = w.staff.filter(func(e): return e.role != "ceo" and e.get("friends", []).size() < 4)
	if list.size() < 2:
		return
	var a: Dictionary = R.pick(w, list)
	var b: Dictionary = R.pick(w, list)
	if a == b or int(b.id) in a.get("friends", []):
		return
	a.get_or_add("friends", []).append(int(b.id))
	b.get_or_add("friends", []).append(int(a.id))
	Staff.note(w, a, "Became friends with {name}", {"name": b.name})
	Staff.note(w, b, "Became friends with {name}", {"name": a.name})

# ---------- the cat ----------

static func adopt(w: Dictionary, name: String, coat: int) -> String:
	var l := of(w)
	if l.cat:
		return "There is a cat already. Two would hold meetings."
	if not Fin.can_pay(w, 200.0):
		return "There isn't enough cash for that."
	Fin.post(w, "operations", -200.0)
	l.cat = {"name": name.strip_edges().left(16) if name.strip_edges() != "" else T.t("Biscuit"), "coat": posmod(coat, COATS), "since": int(w.day), "stroked": -1, "love": 20.0}
	for e in w.staff:
		e.morale = clampf(e.morale + 4.0, 0.0, 100.0)
	Progress.award(w, "cat")
	World.news(w, "people", "{cat} moved into the office. Work stopped for an hour.", {"cat": l.cat.name})
	World.timeline(w, "{cat} moved into the office. Work stopped for an hour.", {"cat": l.cat.name})
	return ""

static func stroke(w: Dictionary) -> String:
	var c: Dictionary = of(w).cat
	if c.is_empty():
		return "There is no cat."
	if int(c.stroked) == int(w.day):
		return "It has had enough for today."
	c.stroked = int(w.day)
	c.love = minf(100.0, c.love + 5.0)
	var f := Founder.of(w)
	f.energy = minf(100.0, f.energy + 0.6)
	return ""

static func daily(w: Dictionary) -> void:
	if not w.has("life"):
		return
	var cost := month(w) / 30.0
	if cost > 0.0:
		Fin.post(w, "operations", -cost)
		w.life.spent += cost
	var grow := sum(w, "grow")
	if grow > 0.0:
		for e in w.staff:
			var k: String = C.DEPTS[e.dept].skill
			e.skills[k] = minf(99.0, e.skills.get(k, 15.0) + grow * (1.0 - e.skills.get(k, 15.0) / 110.0))

static func weekly(w: Dictionary) -> void:
	var c: Dictionary = w.get("life", {}).get("cat", {})
	if c:
		c.love = maxf(0.0, c.love - 0.6)
		if R.chance(w, 0.035):
			World.news(w, "people", R.pick(w, CAT_JOKES), {"cat": c.name})
