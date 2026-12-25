class_name Founder
extends RefCounted
## The player's own character: where they come from, what they have learned,
## how tired and how famous they are, and what they do besides running the
## company. Without any choice nothing changes.

const PASTS := {
	"open": {"name": "A little of everything", "skills": {}, "text": "No talent stands out, and none is missing."},
	"code": {"name": "Programmer", "skills": {"engineering": 12.0, "ml": 6.0, "sales": -8.0, "marketing": -6.0, "people": -4.0}, "text": "You wrote games at twelve. Talking to clients came later."},
	"lab": {"name": "Scientist", "skills": {"research": 13.0, "ml": 7.0, "sales": -8.0, "product": -6.0, "marketing": -6.0}, "text": "Three papers, no money, and one idea that never let you sleep."},
	"shop": {"name": "Seller", "skills": {"sales": 14.0, "marketing": 9.0, "research": -9.0, "ml": -8.0, "engineering": -6.0}, "text": "You sold umbrellas in the desert. Now you need something to sell."},
	"draw": {"name": "Designer", "skills": {"product": 14.0, "marketing": 7.0, "data": -8.0, "ml": -6.0, "research": -6.0}, "text": "If somebody needs a manual, it isn't finished."},
	"boss": {"name": "Manager", "skills": {"leadership": 12.0, "people": 10.0, "engineering": -8.0, "research": -8.0, "ml": -5.0}, "text": "You led eighty people in a company that made door handles."},
}
## Each branch is learned from the top down. fx: read wherever such an effect counts.
const TREE := {
	"mind": {"name": "Mind", "color": "8d79d6", "perks": [
		{"id": "curious", "name": "Curious", "fx": {"rp": 0.03}, "text": "The laboratory works 3% faster because you ask good questions."},
		{"id": "reader", "name": "Reads everything", "fx": {"data": 0.05}, "text": "Your data teaches models 5% more."},
		{"id": "precise", "name": "Precise", "fx": {"train": 0.04}, "text": "Training runs need 4% less computing."},
		{"id": "seer", "name": "Sees further", "fx": {"rp": 0.05, "cap": 1.0}, "text": "Every new model is one point more capable, and research 5% faster."}]},
	"heart": {"name": "Heart", "color": "d987a8", "perks": [
		{"id": "listener", "name": "Listens", "fx": {"morale": 2.0}, "text": "Everybody's morale is 2 points higher."},
		{"id": "loyal", "name": "Stands by people", "fx": {"stay": 0.3}, "text": "A third fewer people leave."},
		{"id": "magnet", "name": "People want to work with you", "fx": {"hire": 0.07}, "text": "Applicants ask for 7% less."},
		{"id": "family", "name": "Like a family", "fx": {"morale": 3.0, "stay": 0.2}, "text": "3 more points of morale, and hardly anybody leaves."}]},
	"voice": {"name": "Voice", "color": "f28d35", "perks": [
		{"id": "speaker", "name": "Good on stage", "fx": {"speech": 14.0}, "text": "14 points more whenever you stand on a stage."},
		{"id": "slogan", "name": "One sentence is enough", "fx": {"ads": 0.12}, "text": "Campaigns work 12% better."},
		{"id": "calm", "name": "Stays calm", "fx": {"shield": 0.25}, "text": "Bad news costs a quarter less reputation."},
		{"id": "icon", "name": "A face everybody knows", "fx": {"speech": 10.0, "ads": 0.12, "fame": 0.3}, "text": "Whatever you say is news."}]},
	"hand": {"name": "Hand for business", "color": "3fae8e", "perks": [
		{"id": "thrifty", "name": "Thrifty", "fx": {"service": 0.06}, "text": "Looking after customers costs 6% less."},
		{"id": "banker", "name": "Friends at the bank", "fx": {"loan": 0.012}, "text": "Loans cost 1.2 points less a year."},
		{"id": "deal", "name": "Good at bargaining", "fx": {"deal": 0.08}, "text": "Clients and investors say yes more often, and start-ups ask for less."},
		{"id": "nose", "name": "A nose for money", "fx": {"service": 0.08, "deal": 0.06}, "text": "Even cheaper service, and even better deals."}]},
}
const MODES := {
	"calm": {"name": "With evenings off", "work": 0.85, "goal": 88.0, "text": "You sleep, eat and see your friends. The company gets a little less of you."},
	"even": {"name": "As usual", "work": 1.0, "goal": 70.0, "text": "Long days, short weekends."},
	"hard": {"name": "Day and night", "work": 1.22, "goal": 26.0, "text": "More work every day, until there is nothing left to give."},
}
const DEEDS := {
	"rest": {"name": "Holiday", "days": 12, "cost": 3000.0, "wait": 90, "text": "Twelve days at the sea without a telephone. The company has to manage."},
	"talk": {"name": "Interview", "days": 3, "cost": 0.0, "wait": 45, "text": "A long conversation with a newspaper. People get to know you, and the company."},
	"book": {"name": "Write a book", "days": 150, "cost": 0.0, "wait": 1000, "text": "Five months of evenings. If it is good, everybody will quote it."},
	"teach": {"name": "Take somebody under your wing", "days": 25, "cost": 0.0, "wait": 60, "text": "The most promising person of the company learns from you."},
}
const EVEN := 70.0 # the energy at which nothing is better or worse

static func fresh() -> Dictionary:
	return {"past": "open", "perks": [], "energy": EVEN, "mode": "even", "fame": 0.0, "deed": {}, "done": {}, "down": 0, "books": 0, "log": []}

static func of(w: Dictionary) -> Dictionary:
	return w.get_or_add("founder", fresh())

static func person(w: Dictionary) -> Dictionary:
	for e in w.staff:
		if e.role == "ceo":
			return e
	return {}

## A new company: who founded it.
static func settle(w: Dictionary, look: int, past: String) -> void:
	var e := person(w)
	if e.is_empty():
		return
	e.look = look
	if PASTS.has(past):
		of(w).past = past
		for k in PASTS[past].skills:
			e.skills[k] = clampf(e.skills.get(k, 25.0) + PASTS[past].skills[k], 5.0, 95.0)

# ---------- what was learned ----------

static var _perks := {}

static func perk(id: String) -> Dictionary:
	if _perks.is_empty():
		for b in TREE:
			for p in TREE[b].perks:
				_perks[p.id] = p
	return _perks.get(id, {})

static func fx(w: Dictionary, key: String) -> float:
	var f: Dictionary = w.get("founder", {})
	if f.is_empty() or f.perks.is_empty():
		return 0.0
	var s := 0.0
	for id in f.perks:
		s += perk(id).fx.get(key, 0.0)
	return s

## Experience comes from what the company went through.
static func earned(w: Dictionary) -> int:
	return int(w.co.stage) + w.awards.size() / 5 + mini(8, int(w.day) / 365)

static func points(w: Dictionary) -> int:
	return maxi(0, earned(w) - of(w).perks.size())

static func can_learn(w: Dictionary, id: String) -> String:
	if of(w).perks.has(id):
		return "You already know that."
	for b in TREE:
		var list: Array = TREE[b].perks
		for i in list.size():
			if list[i].id == id:
				if i > 0 and not of(w).perks.has(list[i - 1].id):
					return "Learn what stands above it first."
				return "" if points(w) > 0 else "You need more experience: a new stage, achievements and years bring it."
	return "That doesn't exist."

static func learn(w: Dictionary, id: String) -> String:
	var err := can_learn(w, id)
	if err != "":
		return err
	of(w).perks.append(id)
	_log(w, "You learned something: {what}", {"what": "=" + perk(id).name})
	return ""

static func _log(w: Dictionary, text: String, vars := {}) -> void:
	var l: Array = of(w).log
	l.push_front({"day": int(w.day), "text": text, "vars": vars})
	if l.size() > 12:
		l.pop_back()

# ---------- days and nights ----------

## How much of a normal day's work the founder does.
static func drive(w: Dictionary) -> float:
	var f: Dictionary = w.get("founder", {})
	if f.is_empty():
		return 1.0
	if int(w.day) < int(f.down) or f.deed.get("id", "") == "rest":
		return 0.05
	return MODES[f.mode].work * clampf(0.55 + 0.45 * f.energy / EVEN, 0.5, 1.12) * (0.9 if f.deed.get("id", "") == "book" else 1.0)

static func set_mode(w: Dictionary, mode: String) -> String:
	if not MODES.has(mode):
		return "Choose a different setting."
	of(w).mode = mode
	return ""

static func why_not(w: Dictionary, id: String) -> String:
	var f := of(w)
	if f.deed:
		return "You are busy with something else."
	if int(w.day) < int(f.down):
		return "The doctor says no."
	if int(w.day) - int(f.done.get(id, -9999)) < DEEDS[id].wait:
		return "It is too early to do that again."
	if id == "book" and int(w.co.stage) < 1:
		return "Nobody would read it yet."
	if id == "teach" and w.staff.size() < 3:
		return "There is nobody to teach."
	if not Fin.can_pay(w, DEEDS[id].cost):
		return "There isn't enough cash for that."
	return ""

static func begin(w: Dictionary, id: String) -> String:
	if not DEEDS.has(id):
		return "Choose something to do."
	var err := why_not(w, id)
	if err != "":
		return err
	if DEEDS[id].cost > 0.0:
		Fin.post(w, "operations", -DEEDS[id].cost)
	of(w).deed = {"id": id, "until": int(w.day) + DEEDS[id].days}
	return ""

static func stop(w: Dictionary) -> String:
	of(w).deed = {}
	return ""

static func daily(w: Dictionary) -> void:
	if not w.has("founder"):
		return
	var f: Dictionary = w.founder
	var goal: float = MODES[f.mode].goal - (14.0 if f.deed.get("id", "") == "book" else 0.0) + (Abode.rest(w) if f.mode != "hard" else 0.0)
	if int(w.day) < int(f.down):
		goal = 90.0
	if f.energy != goal:
		f.energy = clampf(lerpf(f.energy, goal, 0.012), 0.0, 100.0) if absf(f.energy - goal) > 0.05 else goal
	f.fame = maxf(0.0, f.fame - 0.004)
	if int(w.day) % 7 == 0: # what they say on a stage counts for more
		var gift: float = fx(w, "speech") + f.fame * 0.1
		var me := person(w)
		if me and (gift > 0.0 or me.has("gift")):
			me["gift"] = gift
	if f.mode == "hard" and f.energy < 33.0 and int(w.day) >= int(f.down) and R.chance(w, (33.0 - f.energy) * 0.0016):
		f.down = int(w.day) + 24
		f.deed = {}
		f.mode = "even"
		var e := person(w)
		if e:
			e.morale = maxf(0.0, e.morale - 15.0)
		_log(w, "Collapsed in a meeting. The doctor ordered rest.")
		World.news(w, "alert", "You collapsed in a meeting. The doctor orders three weeks of rest, and somebody takes your telephone away.")
	if f.deed and int(w.day) >= int(f.deed.until):
		var id: String = f.deed.id
		f.deed = {}
		f.done[id] = int(w.day)
		_done(w, f, id)

static func _done(w: Dictionary, f: Dictionary, id: String) -> void:
	var e := person(w)
	var more: float = 1.0 + fx(w, "fame")
	match id:
		"rest":
			f.energy = minf(100.0, f.energy + 45.0)
			if e: e.morale = minf(100.0, e.morale + 12.0)
			_log(w, "Twelve days at the sea.")
			World.news(w, "people", "You are back from the sea, and the company is still there.")
		"talk":
			f.energy = maxf(0.0, f.energy - 5.0)
			f.fame = minf(100.0, f.fame + 6.0 * more)
			World.fame(w, 1.4 * more)
			Promo.of(w).brand = minf(100.0, Promo.of(w).brand + 1.0 * more)
			_log(w, "An interview.")
			World.news(w, "company", "The interview with you is read everywhere.")
		"book":
			f.books = int(f.books) + 1
			var good: float = clampf(R.between(w, 0.2, 0.8) + f.fame / 200.0 + w.co.reputation / 300.0, 0.0, 1.0)
			f.fame = minf(100.0, f.fame + 20.0 * good * more)
			World.fame(w, 5.0 * good)
			Promo.of(w).brand = minf(100.0, Promo.of(w).brand + 8.0 * good)
			Fin.post(w, "other_income", roundf(20000.0 + 260000.0 * good * good))
			_log(w, "A book is finished.")
			World.news(w, "award" if good > 0.6 else "company", "Your book is on every bedside table." if good > 0.6 else "Your book is out. Your mother bought eleven copies.")
			Progress.award(w, "author")
		"teach":
			var list: Array = w.staff.filter(func(x): return x.role != "ceo")
			if list.is_empty():
				return
			list.sort_custom(func(a, b): return a.performance > b.performance)
			var x: Dictionary = R.pick(w, list.slice(0, 5))
			var k: String = C.DEPTS[x.dept].skill
			x.skills[k] = minf(99.0, x.skills.get(k, 20.0) + 5.0)
			x.skills["leadership"] = minf(99.0, x.skills.get("leadership", 15.0) + 6.0)
			x.morale = minf(100.0, x.morale + 15.0)
			x.trust = minf(100.0, x.trust + 10.0)
			Staff.note(w, x, "Learned from the founder")
			_log(w, "Taught {name}.", {"name": x.name})
			World.news(w, "people", "{name} learned a lot from you.", {"name": x.name})
