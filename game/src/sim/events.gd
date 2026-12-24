class_name Events
extends RefCounted
## What happens in the world: booms, shortages, incidents, conferences. An
## event changes the economy through named multipliers (World.mod) while it
## lasts; some ask the player to decide.

const LIST := {
	"solar_storm": {"year": 2036.0, "name": "Solar storm", "text": "The sun throws particles at everything that flies. Satellites are switched off, and computing gets scarce for a while.", "days": [4, 14], "mods": {"compute": 1.3}, "p": 0.6},
	"space_rush": {"year": 2040.0, "name": "Rush to the sky", "text": "Three stations were ordered in one week. Everybody who builds something up there needs software.", "days": [90, 200], "mods": {"demand": 1.18, "invest": 1.15}, "p": 0.7},
	"free_power": {"year": 2042.0, "name": "Electricity for nearly nothing", "text": "The first large fusion stations run at the same time, and nobody knows where to put all the energy.", "days": [90, 260], "mods": {"energy": 0.45}, "p": 0.6},
	"off_day": {"year": 2038.0, "name": "A summer without machines", "text": "Millions of people switch their assistants off for a season and write letters. Some even arrive.", "days": [40, 90], "mods": {"demand": 0.84}, "p": 0.5},
	"gpu_shortage": {"name": "Graphics card shortage", "text": "Chip factories can't keep up. Hardware and cloud computing cost more.", "days": [60, 140], "mods": {"gpu": 1.6, "compute": 1.3}, "p": 1.0},
	"energy_crisis": {"name": "Energy crisis", "text": "Gas and electricity are scarce. Whoever has no fixed price or no panels pays dearly.", "days": [90, 220], "mods": {"energy": 1.75}, "p": 0.6},
	"cheap_compute": {"name": "Computing glut", "text": "New data centres opened. Computing is cheap for a while.", "days": [60, 120], "mods": {"gpu": 0.8, "compute": 0.75}, "p": 0.8},
	"boom": {"name": "Investment boom", "text": "Money is looking for AI companies. Valuations rise.", "days": [90, 200], "mods": {"invest": 1.4, "wages": 1.08}, "p": 0.9},
	"downturn": {"name": "Industry downturn", "text": "Customers postpone spending and investors wait.", "days": [90, 200], "mods": {"invest": 0.65, "demand": 0.72, "interest": 1.25, "wages": 0.95}, "p": 0.8},
	"breakthrough": {"name": "Research breakthrough", "text": "A published method makes everyone's research faster.", "days": [60, 120], "mods": {"science": 1.4, "demand": 1.08}, "p": 0.8},
	"rules": {"name": "New regulation", "text": "Companies must document how their AI works.", "days": [120, 240], "mods": {"demand_healthcare": 0.85, "demand_enterprise": 0.9}, "p": 0.7, "choice": "rules"},
	"talent_war": {"name": "Talent war", "text": "Everyone is hiring at once. Good people ask for more.", "days": [60, 150], "mods": {"wages": 1.15, "hiring_pool": 0.65}, "p": 0.9},
	"viral": {"name": "AI in the headlines", "text": "Everyone is talking about AI. Advertising works better.", "days": [30, 70], "mods": {"marketing": 1.35, "demand": 1.18}, "p": 1.0},
	"scandal": {"name": "Industry scandal", "text": "A rival's product gave dangerous advice. Customers are careful.", "days": [40, 90], "mods": {"demand": 0.85, "marketing": 0.85}, "p": 0.6},
	"code_wave": {"name": "Developers switch tools", "text": "Development teams everywhere are looking for a new assistant.", "days": [60, 120], "mods": {"demand_coding": 1.6}, "p": 0.8},
	"school_program": {"name": "Schools go digital", "text": "Public money for AI in classrooms.", "days": [90, 180], "mods": {"demand_education": 1.7}, "p": 0.8},
	"tender_season": {"name": "Procurement season", "text": "Large organisations sign contracts before their budgets end.", "days": [45, 80], "mods": {"contracts": 1.8}, "p": 0.9},
	"conference": {"name": "International AI conference", "text": "The industry meets for a week. Presenting costs money and earns attention.", "days": [10, 14], "mods": {}, "p": 1.2, "choice": "conference"},
	"competition": {"name": "Research competition", "text": "Laboratories compare their best models in public.", "days": [20, 30], "mods": {}, "p": 1.0, "choice": "competition"},
}
const CHOICES := {
	"conference": [{"id": "present", "name": "Present our work", "text": "Costs money, raises reputation."}, {"id": "skip", "name": "Stay home", "text": "Costs nothing."}],
	"competition": [{"id": "enter", "name": "Enter our best model", "text": "Reputation rises or falls with the result."}, {"id": "skip", "name": "Don't enter", "text": "Nothing changes."}],
	"rules": [{"id": "comply", "name": "Document everything now", "text": "Costs money, earns trust."}, {"id": "wait", "name": "Wait and see", "text": "Free, but an inspection may follow."}],
	"incident": [{"id": "open", "name": "Tell customers and fix it", "text": "Costs money, protects reputation."}, {"id": "quiet", "name": "Fix it quietly", "text": "Cheaper, but it may come out."}],
}

static func weekly(w: Dictionary) -> void:
	for e in w.events.duplicate():
		if int(w.day) >= int(e.ends):
			if e.choice != "" and not e.decided:
				decide(w, int(e.id), CHOICES[e.choice][-1].id)
			w.events.erase(e)
			if LIST.has(e.kind) and not LIST[e.kind].mods.is_empty():
				World.news(w, "world", "{event} is over.", {"event": "=" + LIST[e.kind].name})
	if int(w.day) < 40:
		return
	if w.events.filter(func(e): return LIST.has(e.kind)).size() < 3 and R.chance(w, 0.075 * w.cfg.events):
		var pool := []
		for k in LIST:
			if Era.open(LIST[k]) and not w.events.any(func(e): return e.kind == k) and int(w.day) - int(w.event_days.get(k, -900)) > 300:
				for i in int(LIST[k].p * 10.0):
					pool.append(k)
		if pool:
			start(w, R.pick(w, pool))
	# the company's own security
	var customers := Products.customers(w)
	if customers > 2000.0:
		var guard: float = Staff.eff(w, "security") if w.depts.security.open else 0.25
		var p: float = 0.006 * w.cfg.events * (1.1 - guard) * (1.0 - Rnd.effect(w, "risk")) * minf(2.0, 0.6 + customers / 150000.0) * (1.0 - 0.3 * Centre.guarded(w))
		if R.chance(w, p):
			_incident(w)

static func start(w: Dictionary, kind: String) -> void:
	var d: Dictionary = LIST[kind]
	var days := R.integer(w, d.days[0], d.days[1])
	w.events.append({"id": World.id(w), "kind": kind, "day": w.day, "ends": int(w.day) + days, "mods": d.mods.duplicate(), "choice": d.get("choice", ""), "decided": false, "cost": _cost(w, kind)})
	w.event_days[kind] = w.day
	World.news(w, "world", d.name + ": " + d.text, {})
	World.timeline(w, d.name, {})

static func _cost(w: Dictionary, kind: String) -> float:
	return roundf([8000.0, 20000.0, 60000.0, 200000.0, 800000.0, 1500000.0][int(w.co.stage)] * (1.6 if kind == "rules" else 1.0) / 1000.0) * 1000.0

static func _incident(w: Dictionary) -> void:
	w.events.append({"id": World.id(w), "kind": "incident", "day": w.day, "ends": int(w.day) + 14, "mods": {}, "choice": "incident", "decided": false, "cost": roundf(5000.0 + Products.mrr(w) * 0.12)})
	Stock.react(w, -0.05)
	World.news(w, "alert", "A security incident exposed some customer data. Decide how to respond.", {})

static func info(e: Dictionary) -> Dictionary:
	if e.kind == "incident":
		return {"name": "Security incident", "text": "Some customer data was exposed. Decide how to respond."}
	return LIST[e.kind]

static func decide(w: Dictionary, id: int, choice: String) -> String:
	for e in w.events:
		if int(e.id) != id:
			continue
		if e.decided or e.choice == "":
			return "That is already decided."
		var pays: bool = choice in ["present", "comply", "open"]
		if pays and not Fin.can_pay(w, e.cost):
			return "There isn't enough cash for that."
		e.decided = true
		match choice:
			"present":
				Fin.post(w, "marketing", -e.cost)
				World.fame(w, 3.0 + Rnd.best_capability(w) * 0.03)
				World.news(w, "company", "The conference went well: more people know the company.", {})
			"enter":
				var place := Rivals.rank(w, "capability")
				var gain: float = [7.0, 4.5, 3.0, 1.0][place - 1] if place <= 4 else -1.0
				World.fame(w, gain)
				World.news(w, "company", "The company finished the research competition in place {n}.", {"n": place})
			"comply":
				Fin.post(w, "operations", -e.cost * (1.0 - 0.4 * Staff.eff(w, "legal")))
				World.fame(w, 3.0)
				World.news(w, "company", "The company documented its models and earned trust.", {})
			"wait":
				if R.chance(w, 0.45 * (1.0 - Rnd.effect(w, "risk"))):
					Fin.post(w, "penalties", -e.cost * 2.0)
					World.fame(w, -(3.0))
					World.news(w, "alert", "Inspectors found missing documents. The fine is {value}.", {"value": T.money(e.cost * 2.0)})
			"open":
				Fin.post(w, "penalties", -e.cost)
				World.fame(w, -(1.0))
				World.news(w, "company", "The incident was fixed, and customers were told the truth.", {})
			"quiet":
				Fin.post(w, "penalties", -e.cost * 0.3)
				if R.chance(w, 0.55):
					World.fame(w, -(9.0))
					for p in Products.live(w):
						p.satisfaction = maxf(0.0, p.satisfaction - 14.0)
					World.news(w, "alert", "The hidden incident became public. Customers are angry.", {})
		return ""
	return "That is already decided."
