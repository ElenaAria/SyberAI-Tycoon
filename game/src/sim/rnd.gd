class_name Rnd
extends RefCounted
## The research laboratory: topics, the money and computing they use, and
## who leads them. Also the quick way to start a model programme; the full
## one is Models.begin(). Everything is simulated.

const POINT_COST := 80.0 # credits for experiments, for each research point
const FUNDING := {
	"lean": {"name": "Lean", "pace": 0.8, "cost": 0.4, "text": "Small experiments only. Slower and much cheaper."},
	"normal": {"name": "Normal", "pace": 1.0, "cost": 1.0, "text": "What a healthy laboratory spends."},
	"rich": {"name": "Generous", "pace": 1.25, "cost": 2.3, "text": "Many experiments side by side. A quarter faster, more than twice the cost."},
}

static func fresh() -> Dictionary:
	return {"done": [], "active": "", "progress": {}, "queue": [], "done_days": {}, "funding": "normal", "lead": 0, "spent": 0.0}

## Sum of one kind of effect over the completed topics.
static func effect(w: Dictionary, key: String) -> float:
	var s := Founder.fx(w, key)
	for id in w.rnd.done:
		s += C.TOPICS[id].get(key, 0.0)
	if key in ["rp", "train"]:
		s += (0.06 if key == "rp" else 0.04) * qubits(w)
	return s

## Quantum computers in all buildings; more than four don't help.
static func qubits(w: Dictionary) -> int:
	if Era.year < 2037.0 or not w.has("campus"):
		return 0
	var n: int = w.campus.fx.get("qubits", 0)
	for s in w.infra.sites:
		n += int(s.get("fx", {}).get("qubits", 0))
	return mini(n, 4)

static func available(w: Dictionary, id: String) -> bool:
	var t: Dictionary = C.TOPICS[id]
	return not w.rnd.done.has(id) and not Era.known(t) and int(t.stage) <= int(w.co.stage) and in_time(id) and missing(w, id).is_empty()

## Is there anything the laboratory could begin today?
static func choice(w: Dictionary) -> bool:
	return C.TOPICS.keys().any(func(id): return not w.rnd.done.has(id) and available(w, id))

## How many topics there are for this company.
static func count(w: Dictionary) -> int:
	return C.TOPICS.keys().filter(func(id): return w.rnd.done.has(id) or not Era.known(C.TOPICS[id]) and (in_time(id) or C.TOPICS[id].get("year", 0.0) <= Era.LAST)).size()

## Its time has come, or will soon: a laboratory may be a little ahead of the world.
static func in_time(id: String) -> bool:
	return C.TOPICS[id].get("year", 0.0) <= Era.year + Era.AHEAD

static func ahead(id: String) -> float:
	return maxf(0.0, C.TOPICS[id].get("year", 0.0) - Era.year)

## Topics that have to come first. What everybody knows, or nobody yet, doesn't count.
static func missing(w: Dictionary, id: String) -> Array:
	return C.TOPICS[id].needs.filter(func(n): return not w.rnd.done.has(n) and not Era.known(C.TOPICS[n]) and in_time(n))

## Research points a topic takes: more for whoever is ahead of the time.
static func cost(id: String) -> float:
	return C.TOPICS[id].cost * (1.0 + ahead(id))

## Computing the experiments would like to have.
static func compute_need(w: Dictionary) -> float:
	return 0.0 if w.rnd.active == "" else (Staff.out(w, "research") + Tasks.extra(w, "research")) * 0.25 * (1.0 + 0.6 * int(w.co.stage))

static func lead_bonus(w: Dictionary) -> float:
	var e := Staff.find(w, int(w.rnd.lead))
	return 0.0 if e.is_empty() or e.dept != "research" else e.skills.get("research", 0.0) / 100.0 * 0.14

static func points_per_day(w: Dictionary, soon := false) -> float:
	var need := compute_need(w)
	var gear: float = 1.0 if need <= 0.0 else 0.7 + 0.3 * minf(1.0, Infra.split(w).research / need)
	return ((Staff.could(w, "research") if soon else Staff.out(w, "research")) + Tasks.extra(w, "research")) * (1.0 + C.LAB.rp * int(w.infra.labs)) * (1.0 + effect(w, "rp")) * FUNDING[w.rnd.funding].pace * (1.0 + lead_bonus(w)) * gear * Pacts.study(w) * (1.0 + Commons.help(w) + Fund.minds(w))

## Experiments a month at today's pace.
static func lab_month(w: Dictionary) -> float:
	return 0.0 if w.rnd.active == "" else points_per_day(w) * 30.0 * POINT_COST * FUNDING[w.rnd.funding].cost

static func set_funding(w: Dictionary, level: String) -> String:
	if not FUNDING.has(level):
		return "Choose how much to spend."
	w.rnd.funding = level
	return ""

static func set_lead(w: Dictionary, id: int) -> String:
	var e := Staff.find(w, id)
	if id != 0 and (e.is_empty() or e.dept != "research"):
		return "The lead has to work in the research department."
	w.rnd.lead = id
	return ""

static func research(w: Dictionary, id: String) -> String:
	if not C.TOPICS.has(id) or not available(w, id):
		return "That topic can't be researched yet."
	if w.rnd.active != "" and w.rnd.active != id:
		w.rnd.queue.erase(id)
		w.rnd.queue.push_front(w.rnd.active)
	w.rnd.queue.erase(id)
	w.rnd.active = id
	return ""

static func enqueue(w: Dictionary, id: String) -> String:
	if not C.TOPICS.has(id) or w.rnd.done.has(id) or w.rnd.queue.has(id) or w.rnd.active == id:
		return "That topic is already planned."
	if w.rnd.active == "" and available(w, id):
		return research(w, id)
	w.rnd.queue.append(id)
	return ""

static func unqueue(w: Dictionary, id: String) -> String:
	w.rnd.queue.erase(id)
	return ""

static func daily(w: Dictionary) -> void:
	if w.rnd.active == "":
		for id in w.rnd.queue:
			if available(w, id):
				w.rnd.queue.erase(id)
				w.rnd.active = id
				break
	var id: String = w.rnd.active
	if id != "":
		var points := points_per_day(w)
		w.rnd.progress[id] = w.rnd.progress.get(id, 0.0) + points
		var spend: float = points * POINT_COST * FUNDING[w.rnd.funding].cost
		w.rnd.spent += spend
		Fin.post(w, "research", -spend)
		var lead := Staff.find(w, int(w.rnd.lead))
		if not lead.is_empty():
			lead.skills["research"] = minf(99.0, lead.skills.get("research", 15.0) + 0.01)
		if w.rnd.progress[id] >= cost(id):
			var first := ahead(id) > 0.0
			w.rnd.done.append(id)
			w.rnd.done_days[id] = w.day
			w.rnd.active = ""
			World.fame(w, 0.8 + C.TOPICS[id].get("rep", 0.0) * 0.4)
			w.stats.projects = int(w.stats.projects) + 1
			World.news(w, "research", "Research finished: {topic}.", {"topic": "=" + C.TOPICS[id].name})
			if first:
				World.fame(w, 4.0)
				World.news(w, "research", "Your laboratory is the first in the world: {topic}.", {"topic": "=" + C.TOPICS[id].name})
			if C.TOPICS[id].has("opens") and Era.year >= C.TOPICS[id].get("opens_from", 0.0):
				World.news(w, "research", "Now possible: {what}.", {"what": "=" + C.TOPICS[id].opens})
			World.timeline(w, "Research finished: {topic}.", {"topic": "=" + C.TOPICS[id].name})
			Progress.award(w, "first_topic")

# ---------- simulated model programmes ----------

static func size_open(w: Dictionary, size: String) -> bool:
	var s: Dictionary = C.SIZES[size]
	return int(s.stage) <= int(w.co.stage) and (not s.has("topic") or w.rnd.done.has(s.topic))

static func model(w: Dictionary, id: int) -> Dictionary:
	for m in w.models:
		if int(m.id) == id:
			return m
	return {}

static func best_capability(w: Dictionary) -> float:
	var b := 0.0
	for m in w.models:
		if not m.retired:
			b = maxf(b, m.capability)
	return b

static func data_cost(size: String, plan: String) -> float:
	return C.DATA_PLANS[plan].cost * C.DATA_SCALE[size]

# ---------- the quick way: a size, a data package and a market ----------

## The design the team would choose by itself.
static func quick(w: Dictionary, size: String, focus: String, parent_id: int) -> Dictionary:
	var parent := model(w, parent_id)
	var same: bool = not parent.is_empty() and Models.size_of(parent.get("params", Models.usual_params(size))) == size
	var d := Models.blank(w)
	d.params = parent.get("params", Models.usual_params(size)) if same else Models.usual_params(size)
	d.arch = Models.usual_arch(w)
	d.context = 32 if w.rnd.done.has("context_windows") else 8
	d.focus = focus
	d.method = "continued" if same else "pretrain"
	d.parent = parent_id
	if not parent.is_empty():
		d.name = parent.name
		d.category = parent.get("category", "general")
		if Ai.CATEGORIES[d.category].get("max", 1e9) < Models.rel(d.params):
			d.category = "general"
		d.langs = parent.get("langs", d.langs).duplicate()
	d.batch = Models.nearest(Ai.BATCHES, Models.best_batch(d.params))
	d.lr = Models.nearest(Ai.RATES, Models.best_rate(d))
	return d

static func _package(w: Dictionary, d: Dictionary, plan: String) -> Dictionary:
	var trial := {"datasets": [], "co": w.co, "day": w.day, "next": w.next}
	Data.package(trial, plan, Models.tokens_needed(d), d.focus, 0.0)
	return Data.blend(trial, [trial.datasets[0].id])

## What a programme needs: {work, compute, data, storage, days, capability}
static func quote(w: Dictionary, size: String, plan: String, parent_id := 0) -> Dictionary:
	var d := quick(w, size, model(w, parent_id).get("focus", w.co.focus), parent_id)
	var e := Models.evaluate(w, d, _package(w, d, plan))
	return {"work": e.work, "compute": e.compute, "data": data_cost(size, plan), "storage": e.tb, "days": e.days, "capability": e.capability}

static func eval_days(w: Dictionary) -> float:
	return Models.eval_days(w)

static func expected(w: Dictionary, size: String, plan: String, parent_id := 0) -> float:
	return quote(w, size, plan, parent_id).capability

static func next_version(w: Dictionary, parent: Dictionary, size: String) -> String:
	return Models.default_version(w, parent, not parent.is_empty() and Models.size_of(parent.get("params", Models.usual_params(size))) == size)

static func start_program(w: Dictionary, name: String, size: String, plan: String, focus: String, parent_id := 0) -> String:
	if not C.SIZES.has(size) or not C.DATA_PLANS.has(plan) or not C.SEGMENTS.has(focus):
		return "Choose a size, a data plan and a market."
	if not size_open(w, size):
		return "Your company can't train models of that size yet."
	var d := quick(w, size, focus, parent_id)
	if parent_id == 0:
		d.name = name
	var cost := data_cost(size, plan)
	if not Fin.can_pay(w, cost):
		return "There isn't enough cash for that."
	# packages of earlier programmes make room for the new one
	var tb: float = Models.tokens_needed(d) * Ai.TB_PER_BILLION
	for x in w.datasets:
		if x.made == "package" and not x.archived and Infra.storage_used(w) + tb + Models.at_size(d.params, "tb") > Infra.storage(w):
			Data.archive(w, int(x.id))
	if Infra.storage_used(w) + tb + Models.at_size(d.params, "tb") > Infra.storage(w):
		return "There isn't enough storage for this model. Buy storage or retire an old model."
	var set_ := Data.package(w, plan, Models.tokens_needed(d), focus, cost)
	d.sets = [int(set_.id)]
	d["plan"] = plan
	d["data_cost"] = cost
	d.version = next_version(w, model(w, parent_id), size)
	var err := Models.begin(w, d)
	if err != "":
		w.datasets.erase(set_)
		return err
	Fin.post(w, "data", -cost)
	Fin.record(w, "data", -cost, "Data for {model} {version}", {"model": w.programs[-1].name, "version": d.version})
	return ""

static func cancel_program(w: Dictionary, id: int) -> String:
	return Models.cancel(w, id)

static func training_wanted(w: Dictionary) -> bool:
	return w.programs.any(func(p): return p.stage == "training" and not p.get("paused", false))

static func retire(w: Dictionary, id: int) -> String:
	return Models.retire(w, id)
