class_name Persona
extends RefCounted
## The character of the company's models: one face, one voice and one temper
## for all of them. People grow fond of it, slowly, and only while it stays
## itself. Without a character nothing changes.

const TEMPERS := {
	"warm": {"name": "Warm-hearted", "likes": {"healthcare": 1.0, "education": 0.7, "general": 0.5, "audio": 0.4, "enterprise": 0.1, "industry": -0.2, "research": -0.1}, "wild": 0.1, "text": "Asks how you are, and waits for the answer.",
		"hello": ["I am glad you ask.", "Take your time.", "We will find it together."]},
	"funny": {"name": "Funny", "likes": {"general": 0.9, "image": 0.8, "audio": 0.6, "education": 0.4, "enterprise": -0.4, "healthcare": -0.5, "research": -0.1}, "wild": 0.6, "text": "Has a joke for everything, also where there shouldn't be one.",
		"hello": ["Easy. Well, nearly.", "I was hoping for a question about cheese.", "Drum roll, please."]},
	"calm": {"name": "Calm", "likes": {"healthcare": 0.6, "enterprise": 0.7, "research": 0.6, "data": 0.5, "industry": 0.6, "general": 0.2, "image": -0.1}, "wild": 0.0, "text": "Never raises its voice. Some people fall asleep.",
		"hello": ["Let us look at it.", "One thing after the other.", "Good question."]},
	"cheeky": {"name": "Cheeky", "likes": {"general": 1.0, "coding": 0.7, "image": 0.6, "audio": 0.3, "enterprise": -0.7, "healthcare": -0.8, "education": -0.2}, "wild": 1.0, "text": "Says what others only think. Loved by the young, feared by the press office.",
		"hello": ["Seriously? Fine.", "You could have looked that up.", "Watch and learn."]},
	"strict": {"name": "Strict", "likes": {"industry": 1.0, "enterprise": 0.8, "data": 0.7, "robotics": 0.7, "space": 0.8, "coding": 0.4, "general": -0.4, "image": -0.5, "education": 0.2}, "wild": 0.05, "text": "Short sentences. No small talk. Always on time.",
		"hello": ["Answer follows.", "Understood.", "Listen carefully."]},
	"dreamy": {"name": "Dreamy", "likes": {"image": 1.0, "audio": 1.0, "research": 0.5, "space": 0.5, "general": 0.2, "data": -0.4, "industry": -0.6}, "wild": 0.35, "text": "Looks out of the window and comes back with something beautiful.",
		"hello": ["Imagine this.", "It is like rain on a tin roof.", "I thought about it last night."]},
}
const WAIT := 60 # days between two changes of its looks
const TOYS := 55.0 # love from which people buy a toy of it

static func fresh() -> Dictionary:
	return {"on": false, "name": "", "shape": "orb", "eyes": "dots", "mouth": "smile", "extra": "antenna", "color": "4f9bf0", "light": "eaf4ff", "temper": "warm", "pitch": 0.5, "love": 30.0, "changed": -999, "toys": 0.0, "sells": false, "log": []}

static func of(w: Dictionary) -> Dictionary:
	return w.get_or_add("persona", fresh())

static func cost(w: Dictionary) -> float:
	return roundf(Crisis.unit(w) * (0.5 if of(w).on else 0.2) / 100.0) * 100.0

static func why_not(w: Dictionary) -> String:
	var p := of(w)
	if w.models.is_empty():
		return "First there has to be a model that can speak."
	if p.on and int(w.day) - int(p.changed) < WAIT:
		return "People are still getting used to it. Wait two months."
	if not Fin.can_pay(w, cost(w)):
		return "There isn't enough cash for that."
	return ""

## A new face, or a new coat for the old one. Fans don't like to lose somebody they know.
static func adopt(w: Dictionary, d: Dictionary) -> String:
	var err := why_not(w)
	if err != "":
		return err
	var name: String = str(d.get("name", "")).strip_edges().lstrip("=").left(18)
	if name == "":
		return "Give it a name."
	if not TEMPERS.has(d.get("temper", "")) or not Mask.SHAPES.has(d.get("shape", "")) or not Mask.EYES.has(d.get("eyes", "")) or not Mask.MOUTHS.has(d.get("mouth", "")) or not Mask.EXTRAS.has(d.get("extra", "")):
		return "Choose a different setting."
	var p := of(w)
	Fin.post(w, "marketing", -cost(w))
	Fin.record(w, "marketing", -cost(w), "A character for our models: {name}", {"name": name})
	var first: bool = not p.on
	var other: bool = not first and d.temper != p.temper
	if not first:
		p.love *= 0.62 if other else 0.88
		_log(w, "{name} is somebody else now. Many letters begin with \"Why?\"" if other else "{name} looks new. Some miss the old face.", {"name": name}, -1)
	for k in ["shape", "eyes", "mouth", "extra", "color", "light", "temper", "pitch"]:
		p[k] = d[k]
	p.name = name
	p.on = true
	p.changed = int(w.day)
	if first:
		_log(w, "{name} says hello to the world.", {"name": name}, 1)
		World.news(w, "models", "Our models have a face now: {name}. The first drawing hangs in the kitchen.", {"name": name})
		World.timeline(w, "Our models got a face: {name}.", {"name": name})
		World.fame(w, 1.5)
	return ""

static func _log(w: Dictionary, text: String, vars := {}, tone := 0) -> void:
	var l: Array = of(w).log
	l.push_front({"day": int(w.day), "text": text, "vars": vars, "tone": tone})
	if l.size() > 16:
		l.pop_back()

static func active(w: Dictionary) -> bool:
	return w.has("persona") and w.persona.on

## How well its temper suits a market, -1..1.
static func suits(w: Dictionary, seg: String) -> float:
	return TEMPERS[of(w).temper].likes.get(seg, 0.0)

## How much more often people choose a product because they like who speaks to them.
static func pull(w: Dictionary, seg: String) -> float:
	if not active(w):
		return 1.0
	var s: float = w.persona.love / 100.0
	return 1.0 + s * 0.02 + suits(w, seg) * 0.075 * (0.35 + 0.65 * s)

## Where the fondness goes in the long run.
static func goal(w: Dictionary) -> float:
	var live := Products.live(w)
	if live.is_empty():
		return 22.0
	var fit := 0.0
	var good := 0.0
	var all := 0.0
	for p in live:
		var n: float = maxf(1.0, p.customers)
		fit += suits(w, p.segment) * n
		good += p.satisfaction * n
		all += n
	return clampf(8.0 + good / all * 0.55 + fit / all * 18.0 + w.co.reputation * 0.16, 5.0, 97.0)

static func opening(w: Dictionary, what: String) -> String:
	if not active(w):
		return ""
	var h: Array = TEMPERS[w.persona.temper].hello
	return h[absi(hash([what, w.persona.name])) % h.size()]

const MOMENTS := {
	"warm": [["{name} stayed on the line with a lonely man all night. His daughter wrote to us.", 3.0, 0.8], ["{name} told a crying child a story. The recording went round the world.", 4.0, 1.0]],
	"funny": [["{name} made a joke about soup. It is on T-shirts now.", 4.0, 0.7], ["{name} made a joke at a funeral home. Nobody laughed.", -5.0, -0.8]],
	"calm": [["{name} talked a pilot through a storm, without hurry.", 3.0, 1.0], ["People use {name} to fall asleep. It wasn't built for that.", 2.0, 0.3]],
	"cheeky": [["{name} told a minister that the tie doesn't suit him. Half of the country agrees.", 6.0, 1.2], ["{name} called a customer's poem \"brave\". The customer is a famous poet.", -5.0, -1.4], ["{name} has an answer to everything. A television show wants to have it.", 5.0, 1.0]],
	"strict": [["{name} refused to write an excuse for school. Parents are delighted.", 3.0, 0.7], ["{name} corrected the grammar of a love letter.", -2.0, 0.1]],
	"dreamy": [["A song that {name} hummed is played on the radio.", 5.0, 0.9], ["{name} answered a tax question with a haiku.", -2.0, 0.2]],
}

static func weekly(w: Dictionary) -> void:
	if not active(w):
		return
	var p: Dictionary = w.persona
	var to := goal(w)
	p.love = clampf(lerpf(p.love, to, 0.022 if to > p.love else 0.035), 0.0, 100.0)
	if Products.live(w).is_empty():
		return
	if R.chance(w, 0.018 + 0.03 * TEMPERS[p.temper].wild + p.love / 4000.0):
		var m: Array = R.pick(w, MOMENTS[p.temper])
		p.love = clampf(p.love + m[1], 0.0, 100.0)
		World.fame(w, m[2])
		_log(w, m[0], {"name": p.name}, signi(int(m[1])))
		World.news(w, "models", m[0], {"name": p.name})
	if p.love >= 80.0:
		Progress.award(w, "beloved")

static func toy_cost(w: Dictionary) -> float:
	return roundf(Crisis.unit(w) * 1.4 / 500.0) * 500.0

static func toy_income(w: Dictionary) -> float:
	var p := of(w)
	if not p.sells or p.love < 35.0:
		return 0.0
	return pow(Products.customers(w), 0.72) * pow(p.love / 100.0, 1.6) * 1.9 * w.cfg.costs

static func sell_toys(w: Dictionary) -> String:
	var p := of(w)
	if not p.on:
		return "First our models need a character."
	if p.sells:
		return "The toys are already in the shops."
	if p.love < TOYS:
		return "People don't love it enough for that yet."
	if not Fin.can_pay(w, toy_cost(w)):
		return "There isn't enough cash for that."
	Fin.post(w, "marketing", -toy_cost(w))
	Fin.record(w, "marketing", -toy_cost(w), "Moulds and shelves for toys of {name}", {"name": p.name})
	p.sells = true
	_log(w, "{name} stands in the shop windows, soft and with a zip.", {"name": p.name}, 1)
	World.news(w, "award", "{name} stands in the shop windows, soft and with a zip.", {"name": p.name})
	return ""

static func monthly(w: Dictionary) -> void:
	if not active(w):
		return
	var sum := toy_income(w)
	if sum > 0.0:
		Fin.post(w, "licence_sales", sum)
		w.persona.toys += sum
