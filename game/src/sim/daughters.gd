class_name Daughters
extends RefCounted
## Companies of the company. Each has a director, a purse and a mind of its
## own; the parent gives money and a direction, and gets licences, now and
## then a share of the profit, and sometimes a request.

const STAGE := 2
## size: monthly sales it can reach in the long run, against the parent's costs. swing: how much luck decides.
const KINDS := {
	"games": {"name": "Game studio", "icon": "arena", "color": "e24d8b", "size": 1.0, "swing": 0.5, "dims": {"reasoning": 0.5, "media": 0.5}, "gift": "brand", "text": "Makes worlds for other people's evenings. A hit pays for ten that nobody remembers."},
	"health": {"name": "Health software", "icon": "pacts", "color": "eb6263", "size": 0.9, "swing": 0.12, "dims": {"knowledge": 0.5, "instruction": 0.5}, "gift": "fame", "text": "Doctors are slow customers, and faithful ones."},
	"school": {"name": "Online school", "icon": "research", "color": "338ced", "size": 0.7, "swing": 0.16, "dims": {"instruction": 0.6, "knowledge": 0.4}, "gift": "hire", "text": "Small income, but its best pupils ask for a job here."},
	"film": {"name": "Film and music", "icon": "promo", "color": "9887ef", "size": 0.9, "swing": 0.45, "dims": {"media": 0.8, "english": 0.2}, "gift": "brand", "text": "Red carpets, late nights and one song that everybody hums."},
	"farm": {"name": "Farm technology", "icon": "energy", "color": "0aac23", "size": 0.8, "swing": 0.1, "dims": {"industry": 0.7, "reasoning": 0.3}, "gift": "fame", "text": "Machines that know when a tomato is thirsty. Steady as the seasons."},
	"home": {"name": "Smart homes", "icon": "abode", "color": "d28e05", "size": 1.1, "swing": 0.25, "dims": {"instruction": 0.6, "media": 0.4}, "gift": "brand", "text": "Lamps that listen and doors that think. Some customers sleep in the garden now."},
	"space": {"name": "Small satellites", "icon": "net", "color": "7f8b99", "size": 1.8, "swing": 0.6, "year": 2014.0, "stage": 3, "dims": {"reasoning": 0.6, "industry": 0.4}, "gift": "fame", "text": "Expensive, slow and magnificent. One in seven falls into the sea."},
}
const GOALS := {
	"grow": {"name": "Grow", "grow": 0.055, "keep": -0.12, "text": "Every coin goes into the next customer. It costs money for years."},
	"even": {"name": "Stand on its own feet", "grow": 0.028, "keep": 0.12, "text": "Grows as far as its own money reaches."},
	"earn": {"name": "Earn money", "grow": 0.004, "keep": 0.3, "text": "Hardly grows any more, and fills its purse, and later yours."},
}
const TRAITS := {
	"bold": {"name": "Bold", "text": "Grows faster, and falls deeper."}, "thrifty": {"name": "Thrifty", "text": "Turns the light off behind everybody."},
	"kind": {"name": "Good-natured", "text": "People stay, and speak well of the company."}, "clever": {"name": "Full of ideas", "text": "Asks often, and is often right."},
}
const SIZES := [["small", 4.0], ["medium", 10.0], ["large", 24.0]] # the first money, in units of what a crisis costs
const ASKS := {
	"games": ["We want to make a game about a cat that runs a data centre.", "A game that takes 4,000 hours. Our testers have stopped going home."],
	"health": ["A program that reads doctors' handwriting. Nobody has ever managed that.", "We could remind a million people to drink water."],
	"school": ["A course in patience, taught by a machine that never has any trouble with it.", "We would like to teach grandparents. They ask better questions."],
	"film": ["A film without a script. The main actor has already said yes.", "A musical about spreadsheets. Please hear us out."],
	"farm": ["A robot that talks to cows. The cows like it.", "We want to rent a field and grow nothing but data."],
	"home": ["A fridge that says no after ten in the evening.", "A doorbell that knows who doesn't want to be let in."],
	"space": ["A satellite that only looks for lost ships.", "Somebody offers us an old rocket. It is cheap for a reason."],
}
const NAMES := {"games": ["Nightowl Games", "Pixelbakery", "Second Moon"], "health": ["Carelane", "Pulsewell", "Medora"], "school": ["Brightdesk", "Openlesson", "Schoolbell"], "film": ["Velvet Frame", "Lowlight Pictures", "Echo House"], "farm": ["Greenrow", "Fieldmind", "Harvestlab"], "home": ["Nestwise", "Lumidoor", "Hearthly"], "space": ["Farglass", "Small Orbit", "Skyneedle"]}

static func fresh() -> Dictionary:
	return {"list": [], "past": [], "bosses": [], "bosses_day": -999, "paid": 0.0, "given": 0.0}

static func of(w: Dictionary) -> Dictionary:
	return w.get_or_add("daughters", fresh())

static func find(w: Dictionary, id: int) -> Dictionary:
	for d in of(w).list:
		if int(d.id) == id:
			return d
	return {}

static func open_kinds(w: Dictionary) -> Array:
	return KINDS.keys().filter(func(k): return Era.open(KINDS[k]) and int(KINDS[k].get("stage", STAGE)) <= int(w.co.stage))

static func most(w: Dictionary) -> int:
	return clampi(int(w.co.stage), 0, 5) if int(w.co.stage) >= STAGE else 0

static func capital(w: Dictionary, size: int) -> float:
	return roundf(Crisis.unit(w) * SIZES[size][1] / 1000.0) * 1000.0

## Three people who would lead it. They wait for half a year.
static func bosses(w: Dictionary) -> Array:
	var o := of(w)
	if o.bosses.size() < 3 or int(w.day) - int(o.bosses_day) > 180:
		o.bosses = []
		o.bosses_day = int(w.day)
		var list: Array = TRAITS.keys()
		for k in 3:
			o.bosses.append({"name": "%s %s" % [R.pick(w, C.FIRST_NAMES), R.pick(w, C.LAST_NAMES)], "look": R.integer(w, 0, 9999), "skill": roundf(R.between(w, 42.0, 88.0)), "trait": list[R.integer(w, 0, list.size() - 1)]})
	return o.bosses

static func found(w: Dictionary, kind: String, name: String, size: int, boss: int) -> String:
	name = World._clean(name, 24)
	if not kind in open_kinds(w):
		return "That opens at a later company stage."
	if name == "":
		return "Give it a name."
	if of(w).list.size() >= most(w):
		return "You can't look after more daughter companies yet."
	if size < 0 or size >= SIZES.size() or boss < 0 or boss > 2:
		return "Choose a different setting."
	var sum := capital(w, size)
	if not Fin.can_pay(w, sum):
		return "There isn't enough cash for that."
	var who: Dictionary = bosses(w)[boss]
	of(w).bosses.erase(who)
	_give(w, sum, "The first money for {name}", name)
	var start := sum * 0.022 # more than half of the money goes into desks, machines and a door with a name on it
	of(w).list.append({"id": World.id(w), "name": name, "kind": kind, "boss": who, "goal": "even", "cash": roundf(sum * 0.4), "sales": start, "cost": start * 1.4, "peak": sum * 0.13 * KINDS[kind].size, "mood": 66.0, "founded": int(w.day), "history": [], "ask": {}, "work": {}, "red": 0, "fee": 0.0, "log": []})
	_note(of(w).list[-1], w, "The first day. There are more plants than people.")
	World.news(w, "company", "{company} has a daughter: {name}.", {"company": w.co.name, "name": name})
	World.timeline(w, "{company} has a daughter: {name}.", {"company": w.co.name, "name": name})
	if of(w).list.size() >= 3:
		Progress.award(w, "clan")
	return ""

static func _give(w: Dictionary, sum: float, text: String, name: String) -> void:
	Fin.post(w, "ventures", -sum)
	Fin.record(w, "ventures", -sum, text, {"name": name})
	of(w).given += sum

static func _take(w: Dictionary, sum: float, text: String, name: String) -> void:
	Fin.post(w, "venture_income", sum)
	Fin.record(w, "venture_income", sum, text, {"name": name})
	of(w).paid += sum

static func _note(d: Dictionary, w: Dictionary, text: String, vars := {}) -> void:
	d.log.push_front({"day": int(w.day), "text": text, "vars": vars})
	if d.log.size() > 8:
		d.log.pop_back()

static func set_goal(w: Dictionary, id: int, goal: String) -> String:
	var d := find(w, id)
	if d.is_empty() or not GOALS.has(goal):
		return "Choose something else."
	if d.goal != goal:
		d.goal = goal
		d.mood = maxf(0.0, d.mood - 4.0) # nobody likes to turn round in the middle of the road
	return ""

static func help(w: Dictionary, id: int, sum: float) -> String:
	var d := find(w, id)
	if d.is_empty() or sum <= 0.0:
		return "Choose something else."
	if not Fin.can_pay(w, sum):
		return "There isn't enough cash for that."
	_give(w, sum, "Money for {name}", d.name)
	d.cash += sum
	d.peak += sum * 0.09 * KINDS[d.kind].size
	d.red = 0
	d.mood = minf(100.0, d.mood + 7.0)
	return ""

## Half of what lies in its purse.
static func share(w: Dictionary, id: int) -> String:
	var d := find(w, id)
	if d.is_empty() or d.cash < d.cost * 2.0:
		return "It needs what it has for itself."
	var sum: float = floorf(d.cash * 0.5)
	d.cash -= sum
	d.mood = maxf(0.0, d.mood - 5.0)
	_take(w, sum, "A share of the profit of {name}", d.name)
	return ""

static func value(d: Dictionary) -> float:
	var h: Array = d.history
	var g: float = clampf(d.sales / maxf(1.0, h[-7][0]) - 1.0, -0.4, 1.2) if h.size() >= 7 else 0.2
	return maxf(0.0, d.sales * 12.0 * (0.95 + g * 1.3) + d.cash * 0.9)

static func worth(w: Dictionary) -> float:
	var s := 0.0
	for d in w.get("daughters", {}).get("list", []):
		s += value(d)
	return s

static func sell(w: Dictionary, id: int) -> String:
	var d := find(w, id)
	if d.is_empty():
		return "That company no longer exists."
	var sum := roundf(value(d) * 0.94)
	_take(w, sum, "{name} was sold", d.name)
	_gone(w, d, "sold")
	World.news(w, "finance", "{name} was sold for {sum}. The director sends a postcard.", {"name": d.name, "sum": T.money(sum)})
	return ""

static func close(w: Dictionary, id: int) -> String:
	var d := find(w, id)
	if d.is_empty():
		return "That company no longer exists."
	if d.cash > 0.0:
		_take(w, floorf(d.cash * 0.6), "What was left of {name}", d.name)
	_gone(w, d, "closed")
	World.fame(w, -1.5)
	World.news(w, "company", "{name} was closed. The plants were given away.", {"name": d.name})
	return ""

static func _gone(w: Dictionary, d: Dictionary, how: String) -> void:
	of(w).list.erase(d)
	of(w).past.push_front({"name": d.name, "kind": d.kind, "from": d.founded, "to": int(w.day), "how": how, "best": d.history.map(func(h): return h[0]).max() if d.history else d.sales})
	if of(w).past.size() > 12:
		of(w).past.pop_back()

static func new_boss(w: Dictionary, id: int, k: int) -> String:
	var d := find(w, id)
	var list := bosses(w)
	if d.is_empty() or k < 0 or k >= list.size():
		return "Choose something else."
	_note(d, w, "{old} goes, {name} comes.", {"old": d.boss.name, "name": list[k].name})
	d.boss = list[k]
	list.remove_at(k)
	d.mood = maxf(25.0, d.mood - 12.0)
	return ""

## How much the parent's models help: the best one against the best in the world.
static func fit(w: Dictionary, d: Dictionary) -> float:
	var mine := 0.0
	var top := 1.0
	var dims: Dictionary = KINDS[d.kind].dims
	for m in w.models:
		if not m.retired:
			mine = maxf(mine, _able(m.skills, dims))
	for r in w.rivals:
		if r.alive and r.models:
			top = maxf(top, _able(r.models[-1].skills, dims))
	return clampf(mine / maxf(top, mine), 0.25, 1.0)

static func _able(skills: Dictionary, dims: Dictionary) -> float:
	var s := 0.0
	for k in dims:
		s += skills.get(k, 0.0) * dims[k]
	return s

static func answer(w: Dictionary, id: int, yes: bool) -> String:
	var d := find(w, id)
	if d.is_empty() or d.ask.is_empty():
		return "Nobody asked for anything."
	var a: Dictionary = d.ask
	if yes:
		if not Fin.can_pay(w, a.cost):
			return "There isn't enough cash for that."
		_give(w, a.cost, "An idea of {name}", d.name)
		d.work = {"text": a.text, "due": int(w.day) + R.integer(w, 80, 190), "cost": a.cost}
		d.mood = minf(100.0, d.mood + 8.0)
	else:
		d.mood = maxf(0.0, d.mood - 9.0)
	d.ask = {}
	return ""

static func monthly(w: Dictionary) -> void:
	for d in of(w).list.duplicate():
		_month(w, d)

static func _month(w: Dictionary, d: Dictionary) -> void:
	var k: Dictionary = KINDS[d.kind]
	var g: Dictionary = GOALS[d.goal]
	var t: String = d.boss.trait
	var good := fit(w, d)
	var room: float = clampf(1.0 - d.sales / maxf(1.0, d.peak), -0.5, 1.0)
	var luck: float = R.normal(w) * 0.05 * k.swing * (1.5 if t == "bold" else 1.0)
	var push: float = g.grow * (0.45 + d.boss.skill / 90.0) * (0.35 + 0.75 * good) * (1.3 if t == "bold" else 1.0) * (0.7 + d.mood / 220.0)
	d.sales = maxf(100.0, d.sales * (1.0 + push * room * 1.7 + luck - 0.006))
	d.peak *= 1.004 # the world gets a little larger
	d.fee = d.sales * 0.06 # for the models of the parent
	d.cost = d.sales * (1.0 - g.keep - (0.05 if t == "thrifty" else 0.0) - (d.boss.skill - 60.0) / 500.0) + d.fee + d.peak * 0.012
	d.cash += d.sales - d.cost
	Fin.post(w, "venture_income", d.fee)
	of(w).paid += d.fee
	d.history.append([roundf(d.sales), roundf(d.cash)])
	if d.history.size() > 60:
		d.history.pop_front()
	d.mood = clampf(d.mood + (58.0 - d.mood) * 0.05 + (2.0 if d.sales > d.cost else -1.5) + (1.0 if t == "kind" else 0.0), 0.0, 100.0)
	var part: float = clampf(d.sales / maxf(1.0, Fin.run_rate(w).cost), 0.0, 1.0)
	match k.gift: # what it does for the name of the parent
		"brand": Promo.of(w).brand = minf(100.0, Promo.of(w).brand + part * 0.7)
		"fame": World.fame(w, part * 0.55 + (0.05 if t == "kind" else 0.0))
	if d.work and int(w.day) >= int(d.work.due):
		var won := R.chance(w, 0.34 + d.boss.skill / 250.0 + (0.14 if t == "clever" else 0.0) + 0.1 * good)
		if won:
			d.sales *= R.between(w, 1.12, 1.2 + k.swing)
			d.peak += d.work.cost * 0.2 * k.size
			_note(d, w, "It worked: {idea}", {"idea": "=" + d.work.text})
			World.news(w, "award", "{name} has a success on its hands.", {"name": d.name})
			World.fame(w, 0.8)
		else:
			_note(d, w, "It didn't work: {idea}", {"idea": "=" + d.work.text})
			d.mood = maxf(0.0, d.mood - 6.0)
		d.work = {}
	elif d.ask.is_empty() and d.work.is_empty() and d.history.size() > 3 and R.chance(w, 0.16 if t == "clever" else 0.09):
		d.ask = {"text": R.pick(w, ASKS[d.kind]), "cost": roundf(maxf(d.sales * 2.5, d.peak * 0.08) / 500.0) * 500.0, "until": int(w.day) + 60}
		World.news(w, "company", "{name} has an idea, and asks for money.", {"name": d.name})
	elif d.ask and int(w.day) > int(d.ask.until):
		d.ask = {}
		d.mood = maxf(0.0, d.mood - 5.0)
	if d.mood < 14.0 and R.chance(w, 0.3):
		_note(d, w, "{name} has had enough, and leaves.", {"name": d.boss.name})
		World.news(w, "people", "The director of {name} has had enough, and leaves.", {"name": d.name})
		d.boss = {"name": "%s %s" % [R.pick(w, C.FIRST_NAMES), R.pick(w, C.LAST_NAMES)], "look": R.integer(w, 0, 9999), "skill": roundf(R.between(w, 34.0, 60.0)), "trait": R.pick(w, TRAITS.keys())}
		d.mood = 48.0
	if d.cash < 0.0:
		d.red = int(d.red) + 1
		if int(d.red) == 1:
			World.news(w, "alert", "{name} has no money left. Without help it closes in four months.", {"name": d.name})
		elif int(d.red) >= 5:
			_gone(w, d, "broke")
			World.fame(w, -2.5)
			World.news(w, "alert", "{name} is broke, and closes its doors.", {"name": d.name})
	else:
		d.red = 0
	if d.sales > 1e6 and d.sales > d.cost:
		Progress.award(w, "proud_parent")

## Its best pupils apply here: read by the job market.
static func applicants(w: Dictionary) -> float:
	var s := 0.0
	for d in w.get("daughters", {}).get("list", []):
		if KINDS[d.kind].gift == "hire":
			s += 0.25
	return s
