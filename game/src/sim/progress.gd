class_name Progress
extends RefCounted
## Company stages, what they ask for and open up, and achievements.

static func metric(w: Dictionary, key: String) -> float:
	match key:
		"models": return w.models.size()
		"products": return Products.live(w).size()
		"customers": return Products.customers(w)
		"reputation": return w.co.reputation
		"mrr": return Products.mrr(w)
		"staff": return w.staff.size()
		"topics": return w.rnd.done.size()
		"contracts": return int(w.stats.contracts)
		"capability": return Rnd.best_capability(w)
		"share": return Market.player_share(w)
		"regions": return w.infra.regions.size()
		"capability_rank": return Rivals.rank(w, "capability")
		"value_rank": return Rivals.rank(w, "valuation")
		"projects": return int(w.stats.projects)
		"success":
			var n: int = int(w.stats.projects) + int(w.stats.failed)
			return float(w.stats.projects) / n if n else 0.0
		"failed_rate": return 1.0 - metric(w, "success") if int(w.stats.projects) + int(w.stats.failed) > 0 else 0.0
		"performance": return Staff.average(w, "performance")
		"stable_months": return int(w.stats.stable)
		"approvals": return int(w.auto.approved)
		"decision_quality": return Auto.quality(w)
		"reliability": return reliability(w)
		"stage": return int(w.co.stage)
		"delegated": return int(w.auto.delegated)
	return 0.0

## Departments that do their job: average performance of staffed departments and objectives met.
static func reliability(w: Dictionary) -> float:
	var s := 0.0
	var n := 0
	for d in w.depts.values():
		if d.open and not Staff.members(w, d.id).is_empty():
			var goals: int = int(d.goals_met) + int(d.goals_missed)
			s += d.performance * (1.0 if goals == 0 else 0.7 + 0.45 * float(d.goals_met) / goals)
			n += 1
	return s / n if n else 0.0

## What a goal asks for today: in small, early markets fewer customers mean as much.
static func asks(key: String, target: float) -> float:
	return target if key != "customers" or Era.price == 1.0 else roundf(target / Era.price / 10.0) * 10.0

static func met(w: Dictionary, key: String, target: float) -> bool:
	target = asks(key, target)
	if key in ["capability_rank", "value_rank", "failed_rate"]:
		return metric(w, key) <= target
	return metric(w, key) >= target

static func check_stage(w: Dictionary) -> void:
	var next: int = int(w.co.stage) + 1
	if next >= C.STAGES.size():
		return
	var need: Dictionary = C.STAGES[next].need
	for k in need:
		if not met(w, k, float(need[k])):
			return
	w.co.stage = next
	for id in w.depts:
		if int(C.DEPTS[id].stage) <= next:
			w.depts[id].open = true
	World.news(w, "company", "The company reached a new stage: {stage}.", {"stage": "=" + C.STAGES[next].name})
	World.timeline(w, "The company reached a new stage: {stage}.", {"stage": "=" + C.STAGES[next].name})
	w.stats["stage_day_%d" % next] = w.day
	if next == 2 and w.invest.raised <= 0.0:
		award(w, "independent")
	if next == 5:
		award(w, "leader")

static func monthly(w: Dictionary) -> void:
	w.stats.stable = int(w.stats.stable) + 1 if Fin.runway(w) >= 6.0 and w.fin.cash > 0.0 else 0
	if w.fin.history and w.fin.history[-1].profit > 0.0:
		award(w, "profit")
	var c := Products.customers(w)
	if c >= 1000.0:
		award(w, "customers_1k")
	if c >= 100000.0:
		award(w, "customers_100k")
	if w.co.valuation >= 1e9:
		award(w, "unicorn")
	if Rivals.rank(w, "valuation") < Rivals.board(w, "valuation").size():
		award(w, "beat_rival")

static func award(w: Dictionary, id: String) -> void:
	if w.awards.has(id):
		return
	w.awards[id] = w.day
	World.news(w, "award", "Achievement: {name}.", {"name": "=" + C.ACHIEVEMENTS[id].name})
