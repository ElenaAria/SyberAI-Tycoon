class_name Commons
extends RefCounted
## Models that were given to everybody. They make friends: strangers improve
## them, talents apply, the state is pleased. They also teach the rivals, and
## whoever can run a model at home doesn't have to buy it.

const LICENCES := {
	"free": {"name": "For everybody, for everything", "stars": 1.0, "teach": 1.0, "leak": 1.0, "misuse": 1.0, "text": "Also for companies, also for rivals. Nothing spreads faster."},
	"people": {"name": "Not for business", "stars": 0.62, "teach": 0.45, "leak": 0.35, "misuse": 0.8, "text": "People may do what they like with it. Whoever earns money with it has to ask."},
	"science": {"name": "Only for research", "stars": 0.3, "teach": 0.3, "leak": 0.08, "misuse": 0.15, "text": "Universities get it after a letter. Quiet, and safe."},
}
const GIFTS := {
	"smaller": "Somebody in {city} made {model} smaller, and it is just as clever. It needs less computing now.",
	"fault": "A student in {city} found and repaired a fault in {model} that we had overlooked.",
	"tongue": "Volunteers in {city} taught {model} their language.",
	"paper": "Researchers in {city} explained why {model} works. We hadn't known either.",
}
const CITIES := ["Izmir", "Lagos", "Kyoto", "Porto", "Tartu", "Bogotá", "Pune", "Tromsø", "Kraków", "Tashkent", "Accra", "Hanoi", "Leeds", "Quito", "Bursa", "Naples"]
const YEAR := 2004.0

static func fresh() -> Dictionary:
	return {"given": [], "gifts": []}

static func of(w: Dictionary) -> Dictionary:
	return w.get_or_add("commons", fresh())

static func find(w: Dictionary, model_id: int) -> Dictionary:
	for g in of(w).given:
		if int(g.model) == model_id:
			return g
	return {}

## How interesting a model is to the world: 1 is as good as the best there is.
static func worth(w: Dictionary, m: Dictionary) -> float:
	var top := maxf(m.capability, maxf(Rnd.best_capability(w), Market.best_rival_capability(w)))
	return clampf(1.0 - (top - m.capability) / 22.0, 0.0, 1.0)

static func why_not(w: Dictionary, model_id: int) -> String:
	var m := Rnd.model(w, model_id)
	if m.is_empty() or m.retired:
		return "This model isn't in use any more."
	if Era.year < YEAR:
		return "There is no place yet where people share such things."
	if not find(w, model_id).is_empty():
		return "Everybody has it already."
	if m.get("murky", 0.0) > 0.0:
		return "It learned from data with unclear rights. Giving it away would show everybody."
	return ""

static func give(w: Dictionary, model_id: int, licence: String) -> String:
	var err := why_not(w, model_id)
	if err != "":
		return err
	if not LICENCES.has(licence):
		return "Choose a different setting."
	var m := Rnd.model(w, model_id)
	var l: Dictionary = LICENCES[licence]
	var x := worth(w, m)
	of(w).given.push_front({"model": model_id, "name": m.name, "version": m.version, "cap": m.capability, "day": int(w.day), "licence": licence, "stars": 0.0, "goal": pow(x, 2.0) * l.stars * (400.0 + w.co.reputation * 900.0) * clampf((Era.year - YEAR) / 16.0, 0.05, 1.6), "users": 0.0, "misused": 0})
	World.fame(w, 7.0 * pow(x, 1.6) * l.stars)
	Social._mood(w, 9.0 * x * l.stars)
	if w.has("nation"):
		w.nation.favor = clampf(w.nation.favor + 5.0 * x * l.stars, 0.0, 100.0)
	World.news(w, "models", "{model} {version} belongs to everybody now.", {"model": m.name, "version": m.version})
	World.timeline(w, "{model} {version} belongs to everybody now.", {"model": m.name, "version": m.version})
	Progress.award(w, "for_all")
	return ""

static func stars(w: Dictionary) -> float:
	return w.get("commons", {}).get("given", []).reduce(func(a, g): return a + g.stars, 0.0)

## Strangers who work with us, for nothing: more research, up to a tenth.
static func help(w: Dictionary) -> float:
	var s := stars(w)
	return 0.10 * s / (s + 20000.0)

## More applicants, for the same reason.
static func pull(w: Dictionary) -> float:
	var s := stars(w)
	return 0.6 * s / (s + 15000.0)

## Fewer customers for a product whose own model anybody can run at home.
static func leak(w: Dictionary, p: Dictionary) -> float:
	var g: Dictionary = {}
	for x in w.get("commons", {}).get("given", []):
		if int(x.model) == int(p.model):
			g = x
	return 1.0 - 0.22 * LICENCES[g.licence].leak * g.stars / (g.stars + 6000.0) if g else 1.0

static func daily(w: Dictionary) -> void:
	for g in w.get("commons", {}).get("given", []):
		var age: int = int(w.day) - int(g.day)
		g.stars += (g.goal - g.stars) * 0.011 if g.stars < g.goal else -g.stars * 0.00025
		g.users = g.stars * 7.0
		if age > 400:
			g.goal *= 0.9993 # there is always something newer

static func monthly(w: Dictionary) -> void:
	var list: Array = w.get("commons", {}).get("given", [])
	if list.is_empty():
		return
	for g in list:
		var l: Dictionary = LICENCES[g.licence]
		if int(w.day) - int(g.day) < 900: # rivals read along
			for r in w.rivals:
				if r.alive and r.cap < g.cap:
					r.progress += clampf((g.cap - r.cap) / 20.0, 0.0, 1.0) * 0.16 * l.teach
		if g.stars > 300.0 and R.chance(w, 0.022 * l.misuse):
			_misuse(w, g)
	var g: Dictionary = list[0] if R.chance(w, 0.6) else R.pick(w, list)
	if R.chance(w, clampf(0.05 + g.stars / 60000.0, 0.0, 0.4)):
		_gift(w, g)

static func _gift(w: Dictionary, g: Dictionary) -> void:
	var m := Rnd.model(w, int(g.model))
	var kind: String = R.pick(w, GIFTS.keys())
	if m.is_empty() or m.retired:
		kind = "paper"
	match kind:
		"smaller":
			if m.get("slim", 0.0) >= 0.2:
				kind = "paper"
			else:
				m["slim"] = m.get("slim", 0.0) + 0.05
				m.serve *= 0.95
		"fault": m.fine = minf(99.0, m.fine + 4.0)
		"tongue": m.skills["languages"] = m.skills.get("languages", m.capability) + 2.0
	if kind == "paper" and w.rnd.active != "":
		w.rnd.progress[w.rnd.active] = w.rnd.progress.get(w.rnd.active, 0.0) + Rnd.points_per_day(w) * 6.0
	var vars := {"city": R.pick(w, CITIES), "model": g.name}
	of(w).gifts.push_front({"day": int(w.day), "text": GIFTS[kind], "vars": vars})
	if of(w).gifts.size() > 20:
		of(w).gifts.pop_back()
	World.news(w, "models", GIFTS[kind], vars)

static func _misuse(w: Dictionary, g: Dictionary) -> void:
	g.misused = int(g.misused) + 1
	World.fame(w, -1.8)
	Social._mood(w, -6.0)
	if w.has("nation"):
		w.nation.favor = clampf(w.nation.favor - 3.0, 0.0, 100.0)
	World.news(w, "alert", "Somebody uses {model} to write a million false letters. Everybody asks us about it, and it can't be taken back.", {"model": g.name})
