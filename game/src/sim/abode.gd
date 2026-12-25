class_name Abode
extends RefCounted
## The founder's own home. It belongs to them and not to the company: it is
## paid from their own purse, which fills from their salary. Whoever comes
## home to a nice place in the evening goes back with more energy.

const HERE := -1 # the number of this place, beside 0 for the office and the ids of all others
const HOMES := [
	{"name": "A rented room", "price": 0.0, "month": 0.0, "floors": 1, "text": "A bed, a hotplate and a view of another wall. Everybody begins somewhere."},
	{"name": "A flat in town", "price": 120000.0, "month": 420.0, "floors": 1, "text": "Four rooms with doors that close. The neighbour above practises the trumpet."},
	{"name": "A house with a garden", "price": 520000.0, "month": 1500.0, "floors": 2, "text": "Two floors, apple trees, and a lawn that wants to be mown."},
	{"name": "A villa by the water", "price": 3400000.0, "month": 9000.0, "floors": 3, "text": "More rooms than you can remember, and a pool that is lit at night."},
]
const GUESTS := {
	"friends": {"name": "Old friends", "cost": 160.0, "text": "People who knew you before all this. Good for the soul.", "good": "They stayed until three. You laughed about things that nobody else would understand.", "bad": "Everybody looked at their telephone. You are no longer sure what you have in common."},
	"team": {"name": "Colleagues", "cost": 420.0, "text": "Six people from the office, and somebody brings a salad.", "good": "On Monday, everybody hums the song from your kitchen.", "bad": "They talked about work all evening. Then they went home early."},
	"rival": {"name": "The boss of a rival", "cost": 700.0, "text": "Whoever has eaten together sues less often.", "good": "{rival}'s boss asked for the recipe. That is worth more than a contract.", "bad": "{rival}'s boss is allergic to nuts. The cake was a nut cake."},
	"press": {"name": "Somebody from the paper", "cost": 600.0, "text": "They will write about your kitchen, whatever you say.", "good": "\"A normal person,\" the paper writes, and means it kindly.", "bad": "The paper writes about the dust on the shelf."},
}
const WAIT := 40
## What an evening may bring, and what has to stand in the house for it.
const EVENINGS := {
	"piano": ["You can play a whole song now. The neighbours clap, or they want you to stop.", "Three notes, again and again, until it is right."],
	"telescope": ["You saw the rings of Saturn, and forgot the time.", "Clouds. You talked to the telescope for a while."],
	"fireplace": ["You looked into the fire for an hour and thought about nothing.", "The fire went out. It was warm all the same."],
	"tub": ["The best idea of the week came in the bath, and left with the water."], "tv": ["You fell asleep in front of a film about a man who can't sleep."],
	"shelf": ["You read a book to the end. A real one, made of paper."], "pool": ["Twenty lengths before breakfast. The first one is always the coldest."],
	"y_grill": ["Smoke over the whole street, and nobody complains. They came over."], "hammock": ["You lay under the trees and counted leaves."], "kitchen": ["You cooked something new. The dog next door liked it."],
	"aquarium": ["The fish know you now. At least the orange one does."], "arcade": ["A new record, at half past two in the morning."],
}

static func fresh() -> Dictionary:
	return {"size": 0, "plan": shell(0), "purse": 4000.0, "paid": -999, "guests": -999, "visit": {}, "log": [], "nights": 0, "comet": false}

static func of(w: Dictionary) -> Dictionary:
	return w.get_or_add("abode", fresh())

static func value(w: Dictionary, size: int) -> float:
	return roundf(HOMES[size].price * clampf(C.REGIONS[w.co.region].rent / 16000.0, 0.65, 1.4) * w.cfg.costs / 1000.0) * 1000.0

static func month(w: Dictionary, size: int) -> float:
	return roundf(HOMES[size].month * w.cfg.costs)

static func _log(w: Dictionary, text: String, vars := {}, tone := 1) -> void:
	var l: Array = of(w).log
	l.push_front({"day": int(w.day), "text": text, "vars": vars, "tone": tone})
	if l.size() > 14:
		l.pop_back()

# ---------- how nice it is ----------

const NEEDS := {"bed": 13.0, "kitchen": 8.0, "fridge": 3.0, "dining": 5.0, "sofa": 5.0, "wardrobe": 3.0, "wc": 5.0, "basin": 2.0}

## 0..100: what a home needs, what makes it nice, space and the garden. And what is missing.
static func judge(c: Dictionary) -> Dictionary:
	var have := {}
	var nice := 0.0
	var green := 0.0
	for i in c.items:
		var k: Dictionary = Build.ITEMS[i.kind]
		var n: int = have.get(i.kind, 0)
		have[i.kind] = n + 1
		if k.get("out", false):
			green += (k.get("green", 0.0) + k.get("looks", 0.0) + k.get("joy", 0.0)) / (1.0 + n * 0.5)
		else:
			nice += (k.get("comfort", 0.0) + k.get("rest", 0.0) * 0.4 + k.get("joy", 0.0)) / (1.0 + n * 0.6)
	var s := 0.0
	var missing := []
	for k in NEEDS:
		if have.has(k):
			s += NEEDS[k]
		else:
			missing.append(k)
	if have.has("tub") or have.has("shower"):
		s += 5.0
	else:
		missing.append("shower")
	var m2 := 0
	for r in c.rooms:
		m2 += r.cells.size()
	var light := 0
	for e in c.holes:
		light += 1 if c.holes[e] in ["window", "pane", "glass"] else 0
	s += 25.0 * (1.0 - exp(-nice / 22.0)) + 11.0 * (1.0 - exp(-m2 / 130.0)) + 4.0 * (1.0 - exp(-light / 6.0)) + 11.0 * (1.0 - exp(-green / 9.0))
	return {"cosy": clampf(s, 0.0, 100.0), "missing": missing, "m2": m2, "nice": nice, "green": green}

static func cosy(w: Dictionary) -> float:
	var a := of(w)
	if not a.has("cosy"):
		a["cosy"] = judge(a.plan).cosy
	return a.cosy

static var _shells := {}
static var _base := -1.0

## How cosy the first rented room is: only what is better than that helps.
static func base() -> float:
	if _base < 0.0:
		_base = judge(shell(0)).cosy
	return _base

## How much more energy is left for the company.
static func rest(w: Dictionary) -> float:
	return clampf((cosy(w) - base()) * 0.24, 0.0, 13.0) if w.has("abode") else 0.0

# ---------- money of their own ----------

## The founder pays themself a bonus. A large one is noticed.
static func most_bonus(w: Dictionary) -> float:
	return maxf(0.0, floorf(w.fin.cash * 0.02 / 1000.0) * 1000.0)

static func bonus(w: Dictionary, sum: float) -> String:
	var a := of(w)
	if int(w.day) - int(a.paid) < 90:
		return "Once every three months has to be enough."
	if sum < 500.0 or sum > most_bonus(w):
		return "That is more than the company can explain to anybody."
	if not Fin.can_pay(w, sum):
		return "There isn't enough cash for that."
	a.paid = int(w.day)
	Fin.post(w, "payroll", -sum)
	Fin.record(w, "payroll", -sum, "A bonus for the founder")
	a.purse += roundf(sum * 0.62)
	var month_ := 0.0
	for e in w.staff:
		month_ += e.salary
	var greed: float = sum / maxf(1.0, month_)
	if greed > 0.25 and w.staff.size() > 1:
		var hurt := minf(9.0, greed * 4.0)
		for e in w.staff:
			if e.role != "ceo":
				e.morale = maxf(0.0, e.morale - hurt)
		_log(w, "Somebody has seen how large your bonus was. Now everybody knows.", {}, -1)
	return ""

static func move(w: Dictionary, size: int) -> String:
	var a := of(w)
	if size < 0 or size >= HOMES.size() or size == int(a.size):
		return "Choose something else."
	var pay := value(w, size) - worth(w)
	if pay > a.purse:
		return "Your own purse isn't full enough for that."
	a.purse -= pay
	a.size = size
	a.plan = shell(size)
	a.erase("cosy")
	_log(w, "You moved: {home}. The boxes stand in the hall.", {"home": "=" + HOMES[size].name})
	World.timeline(w, "{founder} moved: {home}.", {"founder": w.co.founder, "home": "=" + HOMES[size].name})
	if size == HOMES.size() - 1:
		Progress.award(w, "villa")
	return ""

## What somebody would pay for the home and the furniture in it.
static func worth(w: Dictionary) -> float:
	var a := of(w)
	var s := value(w, int(a.size)) * 0.92
	for i in a.plan.items:
		if not i.get("given", false):
			s += Build.ITEMS[i.kind].price * 0.35
	return roundf(s)

static func bill(w: Dictionary, draft: Dictionary) -> Dictionary:
	return Campus.bill(w, of(w).plan, draft)

## Building and furnishing, paid from the own purse.
static func build(w: Dictionary, draft: Dictionary) -> String:
	var wrong := Campus.trouble_ways(draft)
	if wrong:
		return T.t(wrong[0], wrong[1])
	var a := of(w)
	var b := bill(w, draft)
	if b.total > a.purse:
		return "Your own purse isn't full enough for that."
	a.purse -= b.total
	a.plan = draft.duplicate(true)
	a.plan.fx = Campus.measure(a.plan)
	a.cosy = judge(a.plan).cosy
	if a.cosy >= 85.0:
		Progress.award(w, "cosy_home")
	return ""

# ---------- evenings ----------

static func why_not(w: Dictionary, who: String) -> String:
	var a := of(w)
	if not GUESTS.has(who):
		return "Choose something else."
	if int(w.day) - int(a.guests) < WAIT:
		return "Give the kitchen a few weeks of rest."
	if not a.plan.items.any(func(i): return i.kind == "dining") or not a.plan.items.any(func(i): return i.kind == "kitchen"):
		return "Guests need a table, and something to eat."
	if a.purse < GUESTS[who].cost * w.cfg.costs:
		return "Your own purse isn't full enough for that."
	if who == "team" and w.staff.size() < 2:
		return "There is nobody else in the company yet."
	if who == "rival" and not w.rivals.any(func(r): return r.alive):
		return "There is no rival left to invite."
	if int(w.founder.down) > int(w.day):
		return "You are ill. Somebody should cook for you."
	return ""

static func invite(w: Dictionary, who: String) -> String:
	var err := why_not(w, who)
	if err != "":
		return err
	var a := of(w)
	a.guests = int(w.day)
	a.purse -= GUESTS[who].cost * w.cfg.costs
	a.visit = {"who": who, "day": int(w.day)}
	var q: float = 0.35 + cosy(w) / 160.0 + R.between(w, -0.25, 0.25)
	var good := q > 0.45
	var vars := {}
	match who:
		"friends": w.founder.energy = clampf(w.founder.energy + (10.0 * q if good else -3.0), 0.0, 100.0)
		"team":
			for e in w.staff:
				if e.role != "ceo":
					e.morale = clampf(e.morale + (4.5 * q if good else -1.0), 0.0, 100.0)
		"rival":
			var best := {}
			for r in w.rivals:
				if r.alive and (best.is_empty() or Pacts.trust(w, r.id) < Pacts.trust(w, best.id)):
					best = r
			vars.rival = best.name
			Pacts.trust(w, best.id, 16.0 * q if good else -4.0)
		"press":
			World.fame(w, 1.8 * q if good else -0.6)
			w.founder.fame = clampf(w.founder.fame + (4.0 * q if good else -1.0), 0.0, 100.0)
	_log(w, GUESTS[who].good if good else GUESTS[who].bad, vars, 1 if good else -1)
	return ""

static func weekly(w: Dictionary) -> void:
	if not w.has("abode") or not w.has("founder") or int(w.founder.down) > int(w.day) or w.founder.mode == "hard":
		return
	var a: Dictionary = w.abode
	if rest(w) <= 0.0: # in the first rented room, one evening is like the other
		return
	if not R.chance(w, 0.16 if w.founder.mode == "even" else 0.28):
		return
	var kinds := {}
	for i in a.plan.items:
		if EVENINGS.has(i.kind):
			kinds[i.kind] = true
	if kinds.is_empty():
		return
	var k: String = R.pick(w, kinds.keys())
	a.nights = int(a.nights) + 1
	if k == "telescope" and not a.comet and a.nights > 12:
		a.comet = true
		_log(w, "A small light that is on no map. It has a tail, and now it has your name.")
		World.news(w, "award", "{founder} found a comet from the garden. It will carry that name for 80,000 years.", {"founder": w.co.founder})
		World.fame(w, 2.0)
		w.founder.fame = minf(100.0, w.founder.fame + 8.0)
		return
	_log(w, R.pick(w, EVENINGS[k]))
	w.founder.energy = minf(100.0, w.founder.energy + 1.5)

static func monthly(w: Dictionary) -> void:
	if not w.has("abode"):
		return
	var a: Dictionary = w.abode
	var e := Founder.person(w)
	a.purse = maxf(0.0, a.purse + e.get("salary", 0.0) * 0.5 - month(w, int(a.size))) # the other half is food, taxes and the train

# ---------- the first plan of each home ----------

## Rooms as [kind, x, z, wide, deep, floor], furniture as [kind, x, z, turn, floor].
const PLANS := [
	{"land": [18, 16], "rooms": [["living", 5, 5, 6, 5, 0], ["wash", 11, 5, 3, 5, 0]],
		"items": [["bed", 5, 5, 0, 0], ["kitchen", 8, 5, 0, 0], ["shelf", 5, 8, 3, 0], ["armchair", 9, 9, 2, 0], ["wc", 11, 5, 0, 0], ["shower", 13, 5, 0, 0]]},
	{"land": [26, 24], "rooms": [["hall", 6, 11, 12, 2, 0], ["living", 6, 5, 7, 6, 0], ["cook", 13, 5, 5, 6, 0], ["sleep", 6, 13, 6, 5, 0], ["wash", 12, 13, 3, 5, 0], ["store", 15, 13, 3, 5, 0]],
		"items": [["tv", 8, 5, 0, 0], ["sofa", 8, 8, 2, 0], ["rug", 8, 6, 0, 0], ["shelf", 6, 7, 3, 0], ["plant", 6, 5, 0, 0], ["kitchen", 13, 5, 0, 0], ["fridge", 16, 5, 0, 0], ["dining", 14, 7, 0, 0], ["bed", 8, 15, 2, 0], ["wardrobe", 6, 14, 3, 0], ["lamp", 7, 17, 0, 0], ["wc", 12, 17, 2, 0], ["basin", 13, 17, 2, 0], ["shower", 14, 17, 2, 0]]},
	{"land": [38, 34], "rooms": [["hall", 14, 14, 10, 3, 0], ["living", 8, 8, 9, 6, 0], ["cook", 17, 8, 7, 6, 0], ["wash", 24, 14, 3, 3, 0], ["store", 11, 14, 3, 3, 0], ["hall", 14, 14, 10, 3, 1], ["sleep", 8, 8, 8, 6, 1], ["sleep", 16, 8, 8, 6, 1], ["wash", 24, 14, 3, 3, 1]],
		"items": [["tv", 10, 8, 0, 0], ["sofa", 10, 12, 2, 0], ["armchair", 13, 11, 1, 0], ["rug", 10, 10, 0, 0], ["fireplace", 8, 10, 3, 0], ["shelf", 14, 8, 0, 0], ["plant", 8, 8, 0, 0], ["kitchen", 17, 8, 0, 0], ["fridge", 20, 8, 0, 0], ["dining", 18, 10, 0, 0], ["wc", 24, 14, 0, 0], ["basin", 25, 14, 0, 0],
			["bed", 10, 8, 0, 1], ["wardrobe", 8, 10, 3, 1], ["bed", 18, 8, 0, 1], ["shelf", 21, 8, 0, 1], ["wc", 24, 14, 0, 1], ["basin", 25, 14, 0, 1], ["tub", 25, 16, 2, 1],
			["y_tree", 6, 22, 0, 0], ["y_tree", 28, 21, 0, 0], ["y_bed", 11, 19, 0, 0], ["y_car", 26, 24, 0, 0], ["y_grill", 5, 14, 0, 0]]},
	{"land": [60, 50], "rooms": [["hall", 18, 20, 24, 4, 0], ["living", 18, 12, 12, 8, 0], ["cook", 30, 12, 8, 8, 0], ["wash", 38, 14, 4, 6, 0], ["gym", 42, 18, 8, 7, 0], ["store", 14, 20, 4, 4, 0], ["hall", 18, 20, 24, 4, 1], ["sleep", 18, 12, 9, 8, 1], ["wash", 27, 14, 5, 6, 1], ["sleep", 32, 12, 6, 8, 1]],
		"items": [["tv", 20, 12, 0, 0], ["sofa", 20, 16, 2, 0], ["sofa", 23, 14, 1, 0], ["rug", 20, 14, 0, 0], ["fireplace", 18, 15, 3, 0], ["shelf", 26, 12, 0, 0], ["piano", 27, 17, 2, 0], ["plant", 18, 12, 0, 0], ["plant", 29, 12, 0, 0], ["kitchen", 30, 12, 0, 0], ["kitchen", 33, 12, 0, 0], ["fridge", 36, 12, 0, 0], ["dining", 32, 15, 0, 0], ["wc", 38, 14, 0, 0], ["basin", 39, 14, 0, 0], ["shower", 41, 14, 0, 0], ["treadmill", 44, 18, 0, 0], ["treadmill", 46, 18, 0, 0],
			["bed", 21, 12, 0, 1], ["wardrobe", 18, 15, 3, 1], ["rug", 21, 16, 0, 1], ["telescope", 25, 12, 0, 1], ["tub", 28, 14, 0, 1], ["wc", 30, 14, 0, 1], ["basin", 31, 14, 0, 1], ["bed", 34, 12, 0, 1], ["wardrobe", 32, 15, 3, 1], ["armchair", 37, 17, 1, 1],
			["pool", 30, 28, 0, 0], ["hammock", 24, 30, 0, 0], ["y_tree", 20, 29, 0, 0], ["y_tree", 40, 34, 0, 0], ["y_tree", 14, 30, 0, 0], ["y_bed", 22, 26, 0, 0], ["y_bed", 36, 26, 0, 0], ["y_lamp", 28, 27, 0, 0], ["y_car", 46, 32, 0, 0], ["y_grill", 38, 30, 0, 0]]},
]
const LOOKS := [{"wall": "brick"}, {"wall": "white"}, {"wall": "wood", "roof": "plain"}, {"wall": "white", "roof": "deck"}]

static func shell(size: int) -> Dictionary:
	if not _shells.has(size):
		_shells[size] = _draw(size)
	return _shells[size].duplicate(true)

static func _draw(size: int) -> Dictionary:
	var p: Dictionary = PLANS[size]
	var c := Campus._empty(0, p.land[0], p.land[1])
	c["home"] = true
	c["size"] = size
	c.offers = []
	c["style"] = {"wall": "white", "roof": "plain", "sign": "none"}.merged(LOOKS[size], true)
	for r in p.rooms:
		Campus.add_room(c, r[0], r[1], r[2], r[3], r[4], 99, r[5])
	for r in c.rooms:
		if r.kind == "hall":
			r["paint"] = "f2efe9"
	for i in p.items:
		var ok := Campus.place(c, i[0], i[1], i[2], i[3], 99, {}, i[4]) == ""
		if ok and not Campus.trouble_ways(c).is_empty(): # it would lock a door
			Campus.remove(c, int(c.items[-1].id))
			ok = false
		if ok or _somewhere(c, i):
			c.items[-1]["given"] = true
	c["fx"] = Campus.measure(c)
	return c

## A door is in the way: another place in the same room, along the walls first.
static func _somewhere(c: Dictionary, i: Array) -> bool:
	var m := Campus.map(c)
	for r in c.rooms:
		if not r.cells.has(Vector3i(i[1], i[4], i[2])):
			continue
		for rot in [i[3], 0, 3, 1, 2]:
			for cell in r.cells:
				if Campus.fits(c, m, i[0], cell.x, cell.z, rot, 0, cell.y) == "" and Campus.place(c, i[0], cell.x, cell.z, rot, 99, {}, cell.y) == "":
					if Campus.trouble_ways(c).is_empty():
						return true
					Campus.remove(c, int(c.items[-1].id))
	return false
