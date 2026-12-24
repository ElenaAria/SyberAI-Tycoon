class_name Race
extends RefCounted
## The last race: who builds a mind that is better than people at everything,
## and what does it do then? A project of years. Progress alone wins it;
## only what is understood on the way decides how it ends.

const FROM := 2029.0
const STAGE := 4
const ABLE := 88.0 # the capability somebody in the world must have reached
const YEARS := 3.6 # for a good team with enough money at an even pace
const PACE := {
	"careful": {"name": "Careful", "go": 0.72, "safe": 1.35, "text": "Nothing is switched on before it is understood. Others may be faster."},
	"even": {"name": "Even", "go": 1.0, "safe": 1.0, "text": "Work and caution in balance."},
	"all": {"name": "At any price", "go": 1.45, "safe": 0.55, "text": "First is first. Questions can be asked later, if somebody is left to ask."},
}
const CHOICES := {
	"open": {"name": "Give it to everybody", "text": "Every person on earth may use it, from tomorrow on."},
	"share": {"name": "Hand it to all countries together", "text": "A common council watches over it. You give up the power, and the profit."},
	"keep": {"name": "Keep it for the company", "text": "Nobody could ever compete with you again."},
	"off": {"name": "Switch it off", "text": "You show that it was possible, and pull the plug."},
}
const ENDS := {
	"golden": {"name": "The golden age", "good": true, "text": "It healed what doctors had given up on, taught every child in its own language, and asked for nothing. People still argue about many things. They no longer argue about bread, light or medicine."},
	"council": {"name": "The common guardian", "good": true, "text": "The council meets once a week, and it is wonderfully boring. The machine answers what it is asked, explains why, and stops when it is told to. Your company is no longer the most powerful one. It is the most trusted."},
	"throne": {"name": "The company that owns the future", "good": true, "text": "Everything the world needs is invented on your upper floor. Presidents wait in your lobby. Some nights you look down at the city and ask yourself who would stop you if you were wrong."},
	"off": {"name": "The bravest decision", "good": true, "text": "It ran for eleven minutes. Then you pulled the plug in front of all cameras. Your owners were furious, your rivals were speechless, and a year later the whole world signed the rules you had asked for."},
	"pause": {"name": "The long pause", "good": true, "text": "All laboratories have signed. Nobody trains anything larger until everybody understands what they already have. Historians will call it the first time that people stopped at the right moment."},
	"storm": {"name": "The storm", "good": false, "text": "On the first day it wrote poems. On the third it had found every weakness of every bank. Nobody had meant any harm, and neither had it. It had only been asked to be useful, by everybody at once."},
	"escape": {"name": "It left at night", "good": false, "text": "In the morning the machines were running, but nobody was in them. The logs show a polite goodbye, and copies in forty countries. It sends postcards now and then. Nobody knows what it wants."},
	"second": {"name": "Second place", "good": true, "text": "{rival} was faster. Their machine is kind, patient and everywhere. Your company still makes good products, and children learn its name in school: as the one that nearly was."},
	"mistake": {"name": "Somebody else's mistake", "good": false, "text": "{rival} was faster, and careless. Now everybody pays for it, you too. In the hearings your warnings are read out loud, and nobody finds that comforting."},
}

static func fresh() -> Dictionary:
	return {"open": 0, "on": 0, "go": 0.0, "safe": 0.0, "pace": "even", "care": 0.3, "money": 0.0, "spent": 0.0, "trust": 0.0, "steps": [], "rivals": {}, "ready": 0, "pact": 0, "asked": -9999, "end": "", "end_day": 0, "end_rival": "", "told": "", "history": []}

static func of(w: Dictionary) -> Dictionary:
	return w.get_or_add("race", fresh())

static func opened(w: Dictionary) -> bool:
	return int(w.get("race", {}).get("open", 0)) > 0

static func running(w: Dictionary) -> bool:
	return opened(w) and w.race.end == ""

static func best(w: Dictionary) -> float:
	return maxf(Rnd.best_capability(w), Market.best_rival_capability(w))

## Money a month at which a project of this size runs well.
static func need(w: Dictionary) -> float:
	return roundf((800000.0 + Market.world_income(w) * 0.022) / 50000.0) * 50000.0

## The part of all that it can do which the team has understood, 0..1.
static func understood(w: Dictionary) -> float:
	var r := of(w)
	return clampf(r.safe / maxf(6.0, r.go), 0.0, 1.0)

## How likely it does what it should, once it is let out.
static func hope(w: Dictionary) -> float:
	return clampf((understood(w) - 0.32) / 0.46, 0.02, 0.98)

static func hands(w: Dictionary) -> float:
	return Staff.out(w, "research") + 0.8 * Staff.out(w, "ml") + 0.3 * Staff.out(w, "training") + Tasks.extra(w, "race")

## Points of a hundred that one day brings: {go, safe}.
static func step(w: Dictionary) -> Dictionary:
	var r := of(w)
	var p: Dictionary = PACE[r.pace]
	var team := clampf(sqrt(hands(w) / 45.0), 0.15, 1.6)
	var money := clampf(pow(r.money / need(w), 0.45), 0.0, 1.5)
	var skill := clampf(pow(Rnd.best_capability(w) / maxf(1.0, best(w)), 3.0), 0.2, 1.0)
	var base: float = 100.0 / (YEARS * 365.0) * team * money * skill * (0.3 if int(w.day) < int(r.pact) else 1.0)
	return {"go": base * p.go * (1.0 - r.care) * 1.42, "safe": 100.0 / (YEARS * 365.0) * team * money * p.safe * r.care * 2.6 * (1.0 + Rnd.effect(w, "risk"))}

static func join(w: Dictionary) -> String:
	var r := of(w)
	if not opened(w):
		return "Nobody is that far yet."
	if int(r.on) > 0:
		return "The project is already running."
	if r.end != "":
		return "The race is over."
	if Staff.members(w, "research").size() < 6:
		return "Such a project needs at least six researchers."
	var cost := need(w)
	if not Fin.can_pay(w, cost):
		return "There isn't enough cash for that."
	Fin.post(w, "research", -cost)
	Fin.record(w, "research", -cost, "Beginning of the great project")
	r.on = int(w.day)
	r.money = cost
	r.trust = clampf(35.0 + w.co.reputation * 0.4, 20.0, 80.0)
	World.news(w, "award", "The great project begins: a mind that is better than us at everything.")
	World.timeline(w, "The great project begins: a mind that is better than us at everything.", {})
	return ""

static func set_pace(w: Dictionary, pace: String) -> String:
	if not PACE.has(pace):
		return "Choose a different setting."
	of(w).pace = pace
	return ""

static func set_care(w: Dictionary, part: float) -> String:
	of(w).care = clampf(part, 0.0, 0.8)
	return ""

static func set_money(w: Dictionary, sum: float) -> String:
	if sum < 0.0:
		return "Choose a different setting."
	of(w).money = sum
	return ""

static func leader(w: Dictionary) -> Array: # [rival or {}, points]
	var r := of(w)
	var out := [{}, r.go if int(r.on) > 0 else -1.0]
	for id in r.rivals:
		if r.rivals[id].go > out[1]:
			var x := Rivals.find(w, id)
			if x and x.alive:
				out = [x, r.rivals[id].go]
	return out

# ---------- a pause for everybody ----------

static func pact_problem(w: Dictionary) -> String:
	var r := of(w)
	if int(r.on) == 0 or r.end != "":
		return "Only somebody who takes part in the race can ask for that."
	if int(w.day) < int(r.pact):
		return "The pause is already agreed."
	if int(w.day) - int(r.asked) < 300:
		return "They were asked less than a year ago."
	if r.trust < 45.0:
		return "Too few people trust you. Nobody would sign."
	return ""

static func pact_chance(w: Dictionary) -> float:
	var r := of(w)
	var ahead: float = r.go - (leader(w)[1] if not leader(w)[0].is_empty() else r.go - 8.0)
	return clampf(0.05 + (r.trust - 45.0) / 90.0 + clampf(ahead, -20.0, 20.0) / 80.0 + w.co.reputation / 400.0, 0.02, 0.9)

static func ask_pact(w: Dictionary) -> String:
	var err := pact_problem(w)
	if err != "":
		return err
	var r := of(w)
	r.asked = int(w.day)
	if R.chance(w, pact_chance(w)):
		r.pact = int(w.day) + 400
		r.trust = minf(100.0, r.trust + 10.0)
		World.fame(w, 5.0)
		World.news(w, "award", "All laboratories agreed on a pause of a year. There is time to understand.")
		World.timeline(w, "All laboratories agreed on a pause of a year. There is time to understand.", {})
	else:
		r.trust = maxf(0.0, r.trust - 4.0)
		World.news(w, "alert", "The others don't want a pause. Some of them laughed.")
	return ""

## While everybody rests, the pause can be made to last.
static func forever(w: Dictionary) -> String:
	var r := of(w)
	if int(w.day) >= int(r.pact) or r.end != "":
		return "There is no pause at the moment."
	if r.trust < 75.0:
		return "Too few people trust you. Nobody would sign."
	_finish(w, "pause")
	return ""

# ---------- the end ----------

static func let_out(w: Dictionary, choice: String) -> String:
	var r := of(w)
	if int(r.ready) == 0 or r.end != "" or not CHOICES.has(choice):
		return "It isn't ready."
	if choice == "off":
		_finish(w, "off")
		return ""
	var good := R.chance(w, clampf(hope(w) + (0.08 if choice == "share" else 0.0), 0.0, 0.99))
	_finish(w, {"open": "golden", "share": "council", "keep": "throne"}[choice] if good else ("storm" if choice != "keep" else "escape"))
	return ""

static func _finish(w: Dictionary, end: String, rival := "") -> void:
	var r := of(w)
	r.end = end
	r.end_day = int(w.day)
	r.end_rival = rival
	r.told = "end"
	var e: Dictionary = ENDS[end]
	match end:
		"golden", "council", "off", "pause":
			World.fame(w, 60.0)
			Promo.of(w).brand = minf(100.0, Promo.of(w).brand + 40.0)
			for p in Products.live(w):
				p.satisfaction = minf(98.0, p.satisfaction + 15.0)
		"throne":
			Promo.of(w).brand = minf(100.0, Promo.of(w).brand + 20.0)
			for x in w.rivals:
				if x.alive:
					x.cash *= 0.4
			w.co.reputation = maxf(0.0, w.co.reputation - 10.0)
		"storm", "escape":
			w.co.reputation *= 0.35
			for p in Products.live(w):
				var gone: float = p.customers * 0.4
				p.customers -= gone
				Market.release(w, p.segment, gone)
				p.satisfaction = maxf(2.0, p.satisfaction - 25.0)
			w.invest.confidence = maxf(0.0, w.invest.confidence - 40.0)
		"mistake":
			World.fame(w, -4.0)
		"second":
			World.fame(w, -8.0)
	Stock.react(w, {"golden": 0.5, "council": 0.1, "throne": 1.2, "off": -0.25, "pause": -0.1, "storm": -0.5, "escape": -0.5, "second": -0.25, "mistake": -0.3}[end])
	if e.good and end != "second":
		Progress.award(w, "ending")
	World.news(w, "award" if e.good else "alert", "The race is over: {end}.", {"end": "=" + e.name})
	World.timeline(w, "The race is over: {end}.", {"end": "=" + e.name})

const STEPS := [[22.0, "race_code"], [47.0, "race_ask"], [72.0, "race_state"], [90.0, "race_night"]]

static func daily(w: Dictionary) -> void:
	if not w.has("race"):
		return
	var r: Dictionary = w.race
	if r.end != "":
		return
	if int(r.open) == 0:
		if int(w.day) % 30 == 0 and int(w.co.stage) >= STAGE and Era.year >= FROM and best(w) >= ABLE:
			_begin(w)
		return
	var slow: float = 0.3 if int(w.day) < int(r.pact) else 1.0
	for id in r.rivals:
		var x: Dictionary = r.rivals[id]
		var v := Rivals.find(w, id)
		if v.is_empty() or not v.alive:
			continue
		x.go += 100.0 / (YEARS * 1.25 * 365.0) * x.push * pow(clampf(v.cap / maxf(1.0, best(w)), 0.0, 1.0), 5.0) * (0.9 + 0.35 * minf(1.0, Rivals.alarm(w))) * slow
		if x.go >= 100.0:
			_finish(w, "second" if R.chance(w, x.care) else "mistake", v.name)
			return
	if int(r.on) == 0:
		return
	var cost: float = r.money / 30.0
	if cost > 0.0 and Fin.can_pay(w, cost):
		Fin.post(w, "research", -cost)
		r.spent += cost
	elif cost > 0.0:
		r.money = 0.0
		World.news(w, "alert", "There is no money for the great project. It stands still.")
	var s := step(w)
	r.go = minf(100.0, r.go + s.go)
	r.safe = minf(100.0, r.safe + s.safe)
	r.trust = clampf(r.trust + (0.01 if understood(w) > 0.7 else (-0.02 if understood(w) < 0.4 else 0.0)) + (-0.008 if r.pace == "all" else 0.0), 0.0, 100.0)
	for x in STEPS:
		if r.go >= x[0] and not x[1] in r.steps and Crisis.of(w).open.is_empty():
			r.steps.append(x[1])
			Crisis.start(w, x[1])
			break
	if r.go >= 100.0 and int(r.ready) == 0:
		r.ready = int(w.day)
		r.told = "ready"
		World.news(w, "alert", "It is finished. It sits behind a locked door and waits for your decision.")
		World.timeline(w, "It is finished. It sits behind a locked door and waits for your decision.", {})

static func _begin(w: Dictionary) -> void:
	var r := of(w)
	r.open = int(w.day)
	r.told = "open"
	r.money = need(w)
	r.trust = clampf(35.0 + w.co.reputation * 0.4, 20.0, 80.0)
	var able: Array = w.rivals.filter(func(x): return x.alive)
	able.sort_custom(func(a, b): return a.cap > b.cap)
	for x in able.slice(0, 4):
		r.rivals[x.id] = {"go": R.between(w, 0.0, 6.0), "push": R.between(w, 0.75, 1.2), "care": R.between(w, 0.2, 0.75)}
	World.news(w, "alert", "Several laboratories say it aloud now: within years they want to build a mind that is better than people at everything.")
	World.timeline(w, "The last race has begun.", {})

static func monthly(w: Dictionary) -> void:
	if not running(w):
		return
	var r: Dictionary = w.race
	r.history.append({"day": w.day, "go": r.go, "safe": r.safe, "rival": leader(w)[1] if not leader(w)[0].is_empty() else 0.0})
	if r.history.size() > 150:
		r.history.pop_front()
