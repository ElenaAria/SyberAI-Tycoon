class_name Staff
extends RefCounted
## Employees, departments, hiring and everything people do for the company.

const TRAIN_DAYS := 14
const MOODS := ["steady", "ambitious", "curious", "loyal", "restless"]

## A founder without a team does a little of everything.
const FOUNDER := {"leadership": 52.0, "product": 46.0, "sales": 38.0, "research": 48.0, "ml": 48.0, "engineering": 50.0, "data": 44.0, "marketing": 40.0, "support": 40.0}
const COVERS := ["research", "ml", "software", "data", "marketing", "product", "sales", "support"]
const LONG_DAYS := 1.75 # founders work for almost two

static func fresh_depts() -> Dictionary:
	var out := {}
	for id in C.DEPTS:
		out[id] = {"id": id, "open": int(C.DEPTS[id].stage) == 0, "manager": 0, "budget": 0.0, "limit": 0.0, "spent": 0.0, "last_spent": 0.0,
			"out": 0.0, "eff": 0.0, "workload": 0.0, "productivity": 0.0, "performance": 50.0, "count": 0, "goal": {}, "goals_met": 0, "goals_missed": 0}
	return out

static func make_person(w: Dictionary, role: String, level: int, quality := 0.0) -> Dictionary:
	var r: Dictionary = C.ROLES[role]
	level = clampi(level, 0, 4)
	var main: float = clampf(C.LEVEL_SKILL[level] + quality + R.normal(w) * 6.0, 15.0, 98.0)
	var skills := {}
	skills[r.skill] = main
	skills[r.alt] = clampf(main * R.between(w, 0.45, 0.8), 8.0, 95.0)
	var extra: String = R.pick(w, C.SKILLS.keys())
	if not skills.has(extra):
		skills[extra] = R.between(w, 12.0, 45.0)
	if not skills.has("leadership"):
		skills["leadership"] = clampf(R.between(w, 10.0, 30.0) + level * 10.0, 5.0, 90.0)
	var fair := fair_salary(role, level, main)
	return {
		"id": World.id(w), "name": "%s %s" % [R.pick(w, C.FIRST_NAMES), R.pick(w, C.LAST_NAMES)], "role": role, "dept": r.dept, "level": level,
		"years": maxf(0.5, C.LEVEL_YEARS[level] + R.normal(w) * 1.5), "skills": skills, "salary": roundf(fair * R.between(w, 0.94, 1.1) / 50.0) * 50.0,
		"morale": 72.0, "satisfaction": 70.0, "performance": 50.0 + (main - C.LEVEL_SKILL[level]) * 1.2, "productivity": 1.0, "reputation": clampf(level * 14.0 + R.between(w, 0.0, 12.0), 0.0, 100.0),
		"workload": 0.0, "trust": 40.0, "mood": R.pick(w, MOODS), "spec": R.pick(w, C.SEGMENTS.keys()), "look": R.integer(w, 0, 9999),
		"hired": w.day, "reviewed": w.day, "raised": w.day, "learning": {}, "log": [],
	}

static func fair_salary(role: String, level: int, main: float) -> float:
	return C.ROLES[role].pay * C.LEVEL_PAY[level] * (1.0 + (main - C.LEVEL_SKILL[level]) / 120.0)

static func fair_of(e: Dictionary) -> float:
	return fair_salary(e.role, int(e.level), main_skill(e)) * e.get("wage", 1.0)

static func main_skill(e: Dictionary) -> float:
	return e.skills.get(C.DEPTS[e.dept].skill, 15.0)

static func title(e: Dictionary) -> String:
	if C.ROLES[e.role].get("chief", false) or e.role == "ceo":
		return T.t(C.ROLES[e.role].name)
	return "%s (%s)" % [T.t(C.ROLES[e.role].name), T.t(C.LEVELS[int(e.level)])]

static func find(w: Dictionary, id: int) -> Dictionary:
	for e in w.staff:
		if int(e.id) == id:
			return e
	return {}

## Counts everyone's department; called after every change in the staff.
static func recount(w: Dictionary) -> void:
	for id in w.depts:
		w.depts[id].count = 0
	for e in w.staff:
		w.depts[e.dept].count += 1
	if w.campus.get("seated", -1) != w.staff.size():
		w.campus["seated"] = w.staff.size()
		Campus.seat(w)
		w.campus.team_part = Campus.together(w)

static func members(w: Dictionary, dept: String) -> Array:
	return w.staff.filter(func(e): return e.dept == dept)

## The founder of a company that began with nobody else.
static func founder(w: Dictionary) -> Dictionary:
	if w.cfg.get("solo", false):
		for e in w.staff:
			if e.role == "ceo":
				return e
	return {}

## Does anybody do this department's work? Where nobody was hired, the founder does.
static func covered(w: Dictionary, dept: String) -> bool:
	return not members(w, dept).is_empty() or (dept in COVERS and w.depts[dept].open and not founder(w).is_empty())

## What the founder does today besides leading: the work that nobody was hired for, or what the player chose.
static func duties(w: Dictionary) -> Dictionary:
	if founder(w).is_empty():
		return {}
	var out := {}
	var live := not Products.live(w).is_empty()
	for d in COVERS:
		if not w.depts[d].open or int(w.depts[d].count) > 0:
			continue
		var busy: bool = live
		match d:
			"research": busy = w.rnd.active != ""
			"ml": busy = w.programs.any(func(p): return p.stage == "building" and not p.get("paused", false))
			"software": busy = w.products.any(func(p): return p.stage == "building") or not Contracts.active(w).is_empty()
			"data": busy = not w.data_jobs.is_empty()
		if busy:
			out[d] = 1.0
	var wish: String = w.co.get("founder_on", "")
	if wish != "" and w.depts[wish].open:
		out[wish] = 1.0 + 1.5 * out.size()
	var sum := 0.0
	for d in out:
		sum += out[d]
	for d in out:
		out[d] = minf(1.1, LONG_DAYS * out[d] / sum)
	return out

static func set_founder(w: Dictionary, dept: String) -> String:
	if founder(w).is_empty() or (dept != "" and (not dept in COVERS or not w.depts[dept].open)):
		return "That department isn't open yet."
	w.co["founder_on"] = dept
	return ""

static func avg_skill(w: Dictionary, dept: String) -> float:
	var list := members(w, dept)
	if list.is_empty():
		return founder(w).get("skills", {}).get(C.DEPTS[dept].skill, 0.0) if dept in COVERS else 0.0
	var s := 0.0
	for e in list:
		s += main_skill(e)
	return s / list.size()

static func payroll(w: Dictionary) -> float:
	var s := 0.0
	for e in w.staff:
		s += e.salary
	return s

## This month's pay: people who joined during the month get their share of it.
static func payroll_due(w: Dictionary) -> float:
	var s := 0.0
	for e in w.staff:
		s += e.salary * clampf((int(w.day) - int(e.hired) + 1) / 30.0, 0.0, 1.0)
	return s

static func recommended(w: Dictionary, dept: String) -> float:
	return C.DEPTS[dept].per_head * int(w.depts[dept].count)

## What a department may really spend a month: its budget, within its limit, and only if people work there.
static func funded(w: Dictionary, dept: String) -> float:
	var d: Dictionary = w.depts[dept]
	if int(d.count) == 0:
		return 0.0
	return d.budget if d.limit <= 0.0 else minf(d.budget, d.limit)

## A department's strength against what a company of this size needs, 0..1.
static func eff(w: Dictionary, dept: String) -> float:
	return w.depts[dept].eff

static func out(w: Dictionary, dept: String) -> float:
	return w.depts[dept].out

## For forecasts: what a department could do from tomorrow on, if the founder took its work up.
static func could(w: Dictionary, dept: String) -> float:
	var o := out(w, dept)
	var e := founder(w)
	if o > 0.01 or e.is_empty() or not dept in COVERS or not w.depts[dept].open or int(w.depts[dept].count) > 0:
		return o
	var jobs := duties(w)
	jobs[dept] = 1.0
	return e.skills.get(C.DEPTS[dept].skill, 20.0) / 50.0 * e.productivity * minf(1.1, LONG_DAYS / jobs.size())

static func need(w: Dictionary, dept: String) -> float:
	var n: float = w.staff.size()
	var customers: float = Products.customers(w)
	match dept:
		"executive": return 0.8 + n * 0.03
		"finance": return 0.8 + n * 0.02
		"hr": return 0.6 + n * 0.03
		"legal": return 0.8 + int(w.co.stage) * 0.8
		"support": return 0.5 + customers / 9000.0
		"security": return 0.8 + int(w.co.stage) * 1.2 + customers / 200000.0
		"infra": return 0.6 + minf(Infra.owned_cu(w), 4000.0) / 120.0 + 0.15 * w.deployments.size()
		"training": return 0.8 + Infra.capacity(w) / 200.0
		"data": return 1.2 + int(w.co.stage) * 1.0
		"sales": return 1.5 + int(w.co.stage) * 1.6
		_: return 2.0 + int(w.co.stage) * 1.5

## Work waiting for a department each day, for its workload.
static func demand(w: Dictionary, dept: String) -> float:
	var o: float = maxf(0.2, out(w, dept))
	match dept:
		"research": return o if w.rnd.active != "" else o * 0.3
		"ml": return o * (0.35 + 0.55 * w.programs.size())
		"data": return o * (0.3 + 0.3 * w.programs.size() + 0.4 * w.data_jobs.size())
		"software", "product":
			var jobs := 0.0
			for p in w.products:
				jobs += 0.7 if p.stage == "building" else 0.12
			if dept == "software":
				jobs += 0.6 * Contracts.active(w).size()
			return o * (0.25 + jobs)
		"support", "security", "infra", "training", "legal", "hr", "finance": return need(w, dept) * 0.9
		_: return o * 0.85

static func daily(w: Dictionary) -> void:
	var exec: float = 1.0 + 0.16 * eff(w, "executive")
	var inside := Life.desks(w)
	var habit := Life.work(w)
	var crowd: float = 1.0 if inside <= int(w.infra.desks) else 0.7 + 0.3 * float(w.infra.desks) / inside
	var place := Campus.effects(w)
	place.morale += Ways.morale(w) + Museum.pride(w) - Crew.fear(w) + 2.0 * Style.beauty(w) + Robots.comfort(w) + Founder.fx(w, "morale") + Life.morale(w)
	var drive := Founder.drive(w)
	crowd *= place.work * habit
	recount(w)
	var teams := {}
	for id in w.depts:
		teams[id] = []
	for e in w.staff:
		teams[e.dept].append(e)
	var boss_too := founder(w)
	var jobs := duties(w)
	var tasks := Tasks.morning(w)
	for id in w.depts:
		var d: Dictionary = w.depts[id]
		var team: Array = teams[id]
		if not d.open:
			continue
		var o := 0.0
		var lent := 0.0 # what people with a task of their own would add here
		var prod := 0.0
		var perf := 0.0
		var rec := recommended(w, id)
		var money: float = 0.72 + 0.4 * minf(1.25, funded(w, id) / rec) if rec > 0.0 else 1.0
		var boss := find(w, int(d.manager))
		var lead: float = 1.0 if boss.is_empty() else 1.0 + boss.skills.get("leadership", 20.0) / 500.0
		for e in team:
			var p: float = (0.5 + 0.55 * e.morale / 100.0) * exec * crowd * lead * money
			var here: int = int(w.day) - int(e.hired)
			if here < 90 and int(e.hired) > 0:
				p *= 0.45 + 0.55 * here / 90.0 # settling in
			if not e.learning.is_empty():
				p *= 0.35
			p *= clampf(1.1 - maxf(0.0, d.workload - 1.1) * 0.4, 0.7, 1.1)
			if e.role == "ceo":
				p *= drive
			e.productivity = p
			if e.has("task"):
				var mates: Array = tasks[Tasks.key(e.task.kind, int(e.task.id))]
				Tasks.day(w, e, p, mates)
				if id == Tasks.KINDS[e.task.kind].depts[0]:
					lent += main_skill(e) / 50.0 * p
			else:
				o += main_skill(e) / 50.0 * p * (0.5 if jobs and e == boss_too else 1.0)
			prod += p
			perf += e.performance
			_person_day(w, e, d, place.morale - (8.0 if inside > int(w.infra.desks) else 0.0))
		if jobs.has(id):
			o += boss_too.skills.get(C.DEPTS[id].skill, 20.0) / 50.0 * boss_too.productivity * jobs[id]
			_practise(boss_too, id, jobs[id])
		o += Crew.work(w, id)
		d.out = o
		d.eff = (o + lent) / (o + lent + need(w, id)) if o + lent > 0.0 else 0.0
		d.productivity = prod / team.size() if team else 0.0
		d.performance = perf / team.size() if team else 0.0
		var wl: float = demand(w, id) / maxf(0.3, o + lent) if team else 0.0
		d.workload = lerpf(d.workload, clampf(wl, 0.0, 2.0), 0.1)
	if int(w.day) % 7 == 0:
		_applications(w)
		Tasks.weekly(w)

## Whoever does a job every day gets better at it.
static func _practise(e: Dictionary, dept: String, part: float) -> void:
	var k: String = C.DEPTS[dept].skill
	e.skills[k] = minf(99.0, e.skills.get(k, 20.0) + 0.014 * part * (1.0 - e.skills.get(k, 20.0) / 110.0))

static func _person_day(w: Dictionary, e: Dictionary, d: Dictionary, place: float) -> void:
	# (called for everyone every day: keep it cheap)
	var luck := R.u32(w)
	var luck_a: float = (luck & 0xFFFF) / 32768.0 - 1.0
	var luck_b: float = (luck >> 16) / 32768.0 - 1.0
	var pay: float = clampf((e.salary / fair_of(e) - 1.0) * 60.0, -25.0, 15.0)
	var goal: float = 66.0 + place + pay + 14.0 * eff(w, "hr") + w.co.reputation * 0.08 - maxf(0.0, d.workload - 1.05) * 30.0
	if w.fin.cash < 0.0:
		goal -= 25.0
	if e.mood == "loyal":
		goal += 6.0
	if e.mood == "ambitious" and int(w.day) - int(e.raised) > 540:
		goal -= 10.0
	e.morale = clampf(lerpf(e.morale, goal, 0.02) + luck_a * 0.6, 0.0, 100.0)
	e.satisfaction = lerpf(e.satisfaction, clampf(goal + 4.0, 0.0, 100.0), 0.012)
	e.workload = d.workload
	var target: float = clampf(50.0 + (main_skill(e) - C.LEVEL_SKILL[int(e.level)]) * 1.1 + (e.productivity - 1.0) * 60.0, 0.0, 100.0)
	e.performance = clampf(lerpf(e.performance, target, 0.02) + luck_b * 0.5, 0.0, 100.0)
	e.trust = clampf(e.trust + (e.performance - 48.0) * 0.0006, 0.0, 100.0)
	e.years += 1.0 / 365.0
	var k: String = C.DEPTS[e.dept].skill
	e.skills[k] = minf(99.0, e.skills.get(k, 15.0) + (0.012 if e.mood != "curious" else 0.017) * (1.0 - e.skills.get(k, 15.0) / 110.0))
	if not e.learning.is_empty():
		e.learning.days = int(e.learning.days) - 1
		if int(e.learning.days) <= 0:
			var s: String = e.learning.skill
			var gain: float = 7.0 * (1.0 - e.skills.get(s, 15.0) / 110.0)
			e.skills[s] = minf(99.0, e.skills.get(s, 15.0) + gain)
			note(w, e, "Finished a course: {skill} +{gain}", {"skill": "=" + C.SKILLS[s], "gain": T.dec(gain)})
			e.learning = {}

static func note(w: Dictionary, e: Dictionary, text: String, vars := {}) -> void:
	e.log.push_front({"day": w.day, "text": text, "vars": vars})
	if e.log.size() > 12:
		e.log.pop_back()

static func weekly(w: Dictionary) -> void:
	if w.campus.fx.get("teach", 0) > 0: # the best of each team show the others
		for dept in w.depts:
			var team := members(w, dept)
			if team.size() < 2:
				continue
			var key: String = C.DEPTS[dept].skill
			var best := 0.0
			for e in team:
				best = maxf(best, e.skills.get(key, 0.0))
			for e in team:
				if e.skills.get(key, 0.0) < best - 8.0:
					e.skills[key] = e.skills.get(key, 15.0) + 0.09
	for e in w.staff.duplicate():
		if e.role == "ceo":
			continue
		var risk: float = maxf(0.0, 42.0 - e.morale) * 0.0035
		if e.mood == "restless":
			risk += 0.0012
		risk *= (1.0 - Founder.fx(w, "stay")) * (1.0 - Life.sum(w, "stay"))
		if risk > 0.0 and R.chance(w, risk):
			_leave(w, e)
			World.news(w, "people", "{name} resigned.", {"name": e.name})
		elif e.has("offer"):
			offer_ends(w, e)
	w.candidates = w.candidates.filter(func(c): return int(w.day) - int(c.day) < 45)

## What a department changes in the company today: [text, vars]. The same figures the rules use.
static func effect(w: Dictionary, id: String) -> Array:
	var e := eff(w, id)
	if out(w, id) <= 0.0:
		return ["Nobody does this work now.", {}]
	match id:
		"executive": return ["Everybody works {n} faster.", {"n": T.pct(0.16 * e, 1)}]
		"research": return ["{n} research points a day.", {"n": T.dec(Rnd.points_per_day(w))}] if w.rnd.active != "" else ["Waiting: choose a research topic.", {}]
		"ml": return ["{n} days of engineering work a day, for {k} programmes.", {"n": T.dec(out(w, id)), "k": w.programs.size()}] if w.programs else ["Waiting: no model programme is running.", {}]
		"data": return ["Data jobs in work: {n}. Good data is worth {k} more.", {"n": w.data_jobs.size(), "k": T.pct(0.6 * e / 0.7)}]
		"training": return ["Training runs waste {n} less computing.", {"n": T.pct(0.32 * e / 1.28)}]
		"infra": return ["{n} of your cards are usable, and {k} repairs a week.", {"n": T.pct(Infra.uptime(w)), "k": T.dec(0.7 + 3.0 * out(w, id) + Centre.hands(w), 0)}]
		"product", "software":
			var jobs: int = w.products.filter(func(p): return p.stage == "building").size() + (Contracts.active(w).size() if id == "software" else 0)
			return ["Products and contracts in work: {n}.", {"n": jobs}] if jobs else ["Waiting: nothing is being built.", {}]
		"marketing": return ["{n} of all customers hear of your products.", {"n": T.pct(Market.awareness_goal(w))}]
		"sales": return ["{n} more customers choose you, and clients ask more often.", {"n": T.pct(0.6 * e)}]
		"finance": return ["Loans at {n}, and fees {k} lower.", {"n": T.pct(Fin.loan_rate(w), 1), "k": T.pct(0.5 * e)}]
		"hr": return ["Morale +{n} for everybody.", {"n": T.dec(14.0 * e)}]
		"legal": return ["Penalties and claims {n} lower.", {"n": T.pct(0.45 * e)}]
		"support": return ["Satisfaction +{n}, for {k} customers.", {"n": T.dec(22.0 * e, 0), "k": T.num(Products.customers(w))}]
		"security": return ["{n} fewer security incidents.", {"n": T.pct((0.25 - e) / -0.85 if e > 0.25 else 0.0)}]
	return [C.DEPTS[id].does, {}]

## Somebody with a rival's offer decides: a matched offer keeps them, and good people are lost otherwise.
static func offer_ends(w: Dictionary, e: Dictionary) -> void:
	if e.salary >= e.offer.pay * 0.98:
		e.erase("offer")
		e.morale = clampf(e.morale + 6.0, 0.0, 100.0)
	elif int(w.day) >= int(e.offer.until):
		var r := Rivals.find(w, e.offer.rival)
		e.erase("offer")
		if r.is_empty() or not r.alive or not R.chance(w, clampf(0.95 - e.morale / 160.0 - (0.25 if e.mood == "loyal" else 0.0), 0.1, 0.9)):
			World.news(w, "people", "{name} stays, although others pay more.", {"name": e.name})
			return
		r.talent = minf(1.3, r.talent + 0.02)
		_leave(w, e, "offer", r.name)
		World.news(w, "alert", "{name} works for {rival} now.", {"name": e.name, "rival": r.name})

static func monthly(w: Dictionary) -> void:
	for id in w.depts:
		var d: Dictionary = w.depts[id]
		if not d.goal.is_empty() and int(w.day) >= int(d.goal.due):
			var ok: bool = goal_value(w, id, d.goal.kind) >= float(d.goal.target)
			d["goals_met" if ok else "goals_missed"] += 1
			World.news(w, "people", "{dept} reached its objective." if ok else "{dept} missed its objective.", {"dept": "=" + C.DEPTS[id].name})
			for e in members(w, id):
				e.morale = clampf(e.morale + (6.0 if ok else -4.0), 0.0, 100.0)
			d.goal = {}

static func _leave(w: Dictionary, e: Dictionary, why := "left", where := "") -> void:
	w.staff.erase(e)
	Alumni.add(w, e, why, where)
	recount(w)
	for d in w.depts.values():
		if int(d.manager) == int(e.id):
			d.manager = 0
	w.stats.left = int(w.stats.get("left", 0)) + 1
	Tasks.gone(w, e)

# ---------- hiring ----------

static func _applications(w: Dictionary) -> void:
	for v in w.vacancies:
		var pull: float = 0.9 + 0.5 * Style.beauty(w) + Ways.pull(w) + Commons.pull(w) + Fund.applicants(w) + Daughters.applicants(w) + 0.15 * Abroad.ready(w).size() + w.co.reputation / 45.0 + 1.4 * eff(w, "hr") + (0.7 if v.boost else 0.0)
		var n := int(pull * World.mod(w, "hiring_pool") + R.f(w))
		for i in n:
			var spread: int = int(v.level) + (R.pick(w, [-1, 0, 0, 0, 1]) as int)
			add_candidate(w, v.role, spread, int(v.id))
		v.applied = int(v.applied) + n

static func add_candidate(w: Dictionary, role: String, level: int, vacancy := 0) -> Dictionary:
	var c := make_person(w, role, level, w.co.reputation * 0.06 + 6.0 * eff(w, "hr"))
	c["day"] = w.day
	c["vacancy"] = vacancy
	c["ask"] = roundf(c.salary * World.mod(w, "wages") * R.between(w, 0.98, 1.14) * (1.0 - Founder.fx(w, "hire")) / 50.0) * 50.0
	c["interviewed"] = false
	c["tries"] = 0
	c["blur"] = R.between(w, -14.0, 14.0)
	w.candidates.append(c)
	return c

static func post_vacancy(w: Dictionary, role: String, level: int, boost := false) -> String:
	if not C.ROLES.has(role) or not C.ROLES[role].get("hire", true):
		return "That position can't be advertised."
	if not w.depts[C.ROLES[role].dept].open:
		return "That department isn't open yet."
	if C.ROLES[role].get("chief", false) and (w.staff.any(func(e): return e.role == role)):
		return "Someone already holds that position."
	if w.vacancies.size() >= 8:
		return "Close a vacancy first: eight can be open at once."
	var cost := 600.0 + (2400.0 if boost else 0.0)
	if not Fin.can_pay(w, cost):
		return "There isn't enough cash for that."
	Fin.post(w, "hiring", -cost)
	w.vacancies.append({"id": World.id(w), "role": role, "level": clampi(level, 0, 4), "boost": boost, "day": w.day, "applied": 0})
	# the first applications come at once: someone always knows someone
	for i in (2 if not boost else 3):
		add_candidate(w, role, level, int(w.vacancies[-1].id))
	return ""

static func close_vacancy(w: Dictionary, id: int) -> String:
	w.vacancies = w.vacancies.filter(func(v): return int(v.id) != id)
	w.candidates = w.candidates.filter(func(c): return int(c.vacancy) != id)
	return ""

static func candidate(w: Dictionary, id: int) -> Dictionary:
	for c in w.candidates:
		if int(c.id) == id:
			return c
	return {}

static func interview(w: Dictionary, id: int) -> String:
	var c := candidate(w, id)
	if c.is_empty():
		return "That candidate is no longer available."
	if c.interviewed:
		return "You already interviewed this candidate."
	if not Fin.can_pay(w, 400.0):
		return "There isn't enough cash for that."
	Fin.post(w, "hiring", -400.0)
	c.interviewed = true
	c.blur = 0.0
	return ""

## Offers a salary. "" when hired; otherwise why not.
static func hire(w: Dictionary, id: int, salary: float) -> String:
	var c := candidate(w, id)
	if c.is_empty():
		return "That candidate is no longer available."
	if Life.desks(w) >= Campus.desk_room(w):
		return "The office is full. Add rooms with desks, or move to a larger office."
	var cost: float = c.ask * 0.25
	if not Fin.can_pay(w, cost + salary):
		return "There isn't enough cash for that."
	if salary < c.ask:
		var gap: float = 1.0 - salary / c.ask
		var p: float = clampf(1.0 - gap * 6.0 + w.co.reputation * 0.003 + 0.15 * eff(w, "hr"), 0.0, 0.95)
		if not R.chance(w, p):
			c.tries = int(c.tries) + 1
			if int(c.tries) >= 2 or gap > 0.25:
				w.candidates.erase(c)
				return "The candidate turned the offer down and withdrew."
			c.ask = roundf((c.ask * 0.97) / 50.0) * 50.0
			return "The candidate wants more. They came down a little, and you can offer once more."
	Fin.post(w, "hiring", -cost)
	w.candidates.erase(c)
	c.salary = salary
	c.hired = w.day
	c.raised = w.day
	c.reviewed = w.day
	c.morale = clampf(68.0 + (salary / fair_of(c) - 1.0) * 60.0, 45.0, 90.0)
	for k in ["day", "vacancy", "ask", "interviewed", "tries", "blur"]:
		c.erase(k)
	w.staff.append(c)
	recount(w)
	var v: Array = w.vacancies.filter(func(x): return x.role == c.role)
	if v:
		close_vacancy(w, int(v[0].id))
	var d: Dictionary = w.depts[c.dept]
	if d.budget <= 0.0 or absf(d.budget - C.DEPTS[c.dept].per_head * (int(w.depts[c.dept].count) - 1)) < 1.0:
		d.budget = recommended(w, c.dept) # a budget nobody changed follows the team
	if int(d.manager) == 0 and (C.ROLES[c.role].get("chief", false) or int(c.level) >= 3):
		d.manager = int(c.id)
	note(w, c, "Joined the company")
	World.news(w, "people", "{name} joined as {role}.", {"name": c.name, "role": "=" + C.ROLES[c.role].name})
	Progress.award(w, "first_hire")
	return ""

static func fire(w: Dictionary, id: int) -> String:
	var e := find(w, id)
	if e.is_empty():
		return "That person no longer works here."
	if e.role == "ceo":
		return "You can't dismiss yourself."
	Fin.post(w, "payroll", -e.salary * (2.0 if Nation.on(w, "jobs") else 1.0) * (1.0 + minf(5.0, (int(w.day) - int(e.hired)) / 365.0) * 0.5))
	for o in members(w, e.dept):
		o.morale = clampf(o.morale - (7.0 if e.performance > 50.0 else 2.5), 0.0, 100.0)
	_leave(w, e, "fired")
	Crew.dismissed(w)
	World.news(w, "people", "{name} was dismissed.", {"name": e.name})
	return ""

static func set_salary(w: Dictionary, id: int, salary: float) -> String:
	var e := find(w, id)
	if e.is_empty():
		return "That person no longer works here."
	if salary < 1000.0 or salary > 400000.0:
		return "That salary isn't realistic."
	var change: float = salary / e.salary - 1.0
	e.morale = clampf(e.morale + clampf(change * 90.0, -35.0, 14.0), 0.0, 100.0)
	if change > 0.0:
		e.raised = w.day
	e.salary = roundf(salary)
	if e.has("offer") and e.salary >= e.offer.pay * 0.98:
		e.erase("offer")
	note(w, e, "Salary set to {pay} a month", {"pay": T.money(e.salary)})
	return ""

static func promote(w: Dictionary, id: int) -> String:
	var e := find(w, id)
	if e.is_empty():
		return "That person no longer works here."
	if int(e.level) >= 4 or e.role == "ceo":
		return "There's no higher level for this position."
	if main_skill(e) < C.LEVEL_SKILL[int(e.level) + 1] - 14.0:
		return "They need more skill before the next level. Send them on a course."
	e.level = int(e.level) + 1
	e.salary = roundf(maxf(e.salary * 1.12, fair_of(e) * 0.95) / 50.0) * 50.0
	e.raised = w.day
	e.morale = clampf(e.morale + 14.0, 0.0, 100.0)
	e.reputation = clampf(e.reputation + 8.0, 0.0, 100.0)
	note(w, e, "Promoted to {level}", {"level": "=" + C.LEVELS[int(e.level)]})
	World.news(w, "people", "{name} was promoted.", {"name": e.name})
	return ""

## Seats in the company's own training rooms, for everybody who learns right now.
static func school(w: Dictionary) -> float:
	var n: int = w.staff.filter(func(e): return not e.learning.is_empty()).size()
	return clampf(w.campus.fx.get("school", 0) / maxf(1.0, n + 1.0), 0.0, 1.0)

static func course_cost(w: Dictionary, e: Dictionary) -> float:
	return (1500.0 + e.salary * 0.2) * (1.0 - 0.45 * school(w))

static func course_days(w: Dictionary) -> int:
	return roundi(TRAIN_DAYS * (1.0 - 0.3 * school(w) - (0.12 if w.campus.fx.get("teach", 0) > 0 else 0.0)))

static func train(w: Dictionary, id: int, skill: String) -> String:
	var e := find(w, id)
	if e.is_empty() or not C.SKILLS.has(skill):
		return "That person no longer works here."
	if not e.learning.is_empty():
		return "They're already on a course."
	var cost := course_cost(w, e)
	if not Fin.can_pay(w, cost):
		return "There isn't enough cash for that."
	Fin.post(w, "training", -cost)
	e.learning = {"skill": skill, "days": course_days(w)}
	e.morale = clampf(e.morale + 3.0, 0.0, 100.0)
	return ""

## A course for a whole department, held in the company's own training room.
static func team_cost(w: Dictionary, dept: String) -> float:
	var sum := 0.0
	for e in members(w, dept):
		if e.learning.is_empty():
			sum += (1500.0 + e.salary * 0.2) * 0.4
	return sum

static func train_team(w: Dictionary, dept: String, skill: String) -> String:
	var list := members(w, dept).filter(func(e): return e.learning.is_empty())
	if list.is_empty() or not C.SKILLS.has(skill):
		return "Nobody there can take a course now."
	var seats := int(w.campus.fx.get("school", 0))
	if seats == 0:
		return "Build a training room with course tables first."
	if seats < list.size():
		return "The training room has too few seats for the whole department."
	var cost := team_cost(w, dept)
	if not Fin.can_pay(w, cost):
		return "There isn't enough cash for that."
	Fin.post(w, "training", -cost)
	for e in list:
		e.learning = {"skill": skill, "days": 10}
		e.morale = clampf(e.morale + 4.0, 0.0, 100.0)
	Progress.award(w, "academy")
	return ""

static func transfer(w: Dictionary, id: int, dept: String) -> String:
	var e := find(w, id)
	if e.is_empty():
		return "That person no longer works here."
	if e.role == "ceo" or not w.depts[dept].open or e.dept == dept:
		return "That move isn't possible."
	var role := ""
	for r in C.ROLES:
		if C.ROLES[r].dept == dept and not C.ROLES[r].get("chief", false):
			role = r
			break
	if role == "":
		return "That move isn't possible."
	for d in w.depts.values():
		if int(d.manager) == id:
			d.manager = 0
	e.dept = dept
	e.role = role
	e["site"] = 0
	recount(w)
	Campus.seat(w)
	e.morale = clampf(e.morale - 5.0, 0.0, 100.0)
	if not e.skills.has(C.DEPTS[dept].skill):
		e.skills[C.DEPTS[dept].skill] = 20.0
	note(w, e, "Moved to {dept}", {"dept": "=" + C.DEPTS[dept].name})
	return ""

static func review(w: Dictionary, id: int) -> String:
	var e := find(w, id)
	if e.is_empty():
		return "That person no longer works here."
	if int(w.day) - int(e.reviewed) < 90 and int(e.reviewed) != int(e.hired):
		return "Their last review was less than three months ago."
	e.reviewed = w.day
	var good: bool = e.performance >= 50.0
	e.morale = clampf(e.morale + (5.0 if good else -3.0), 0.0, 100.0)
	e.performance = clampf(e.performance + (2.0 if good else 5.0), 0.0, 100.0)
	e.trust = clampf(e.trust + (4.0 if good else -2.0), 0.0, 100.0)
	note(w, e, "Review: performance {n} of 100", {"n": roundi(e.performance)})
	return ""

static func set_manager(w: Dictionary, dept: String, id: int) -> String:
	var e := find(w, id)
	if e.is_empty() or e.dept != dept:
		return "The manager has to work in that department."
	w.depts[dept].manager = id
	note(w, e, "Became manager of {dept}", {"dept": "=" + C.DEPTS[dept].name})
	return ""

static func set_budget(w: Dictionary, dept: String, amount: float) -> String:
	if amount < 0.0 or not w.depts[dept].open:
		return "That department isn't open yet."
	w.depts[dept].budget = roundf(amount)
	return ""

static func set_limit(w: Dictionary, dept: String, amount: float) -> String:
	if amount < 0.0 or not w.depts[dept].open:
		return "That department isn't open yet."
	w.depts[dept].limit = roundf(amount)
	return ""

# ---------- objectives ----------

const GOALS := {"performance": "Average performance", "productivity": "Productivity (%)", "eff": "Department strength (%)", "morale": "Average morale"}

static func goal_value(w: Dictionary, dept: String, kind: String) -> float:
	match kind:
		"performance": return w.depts[dept].performance
		"productivity": return w.depts[dept].productivity * 100.0
		"eff": return w.depts[dept].eff * 100.0
	var team := members(w, dept)
	if team.is_empty():
		return 0.0
	var s := 0.0
	for e in team:
		s += e.morale
	return s / team.size()

static func set_goal(w: Dictionary, dept: String, kind: String, target: float, days := 90) -> String:
	if not GOALS.has(kind) or not w.depts[dept].open:
		return "That department isn't open yet."
	w.depts[dept].goal = {"kind": kind, "target": target, "due": int(w.day) + days, "from": goal_value(w, dept, kind)}
	return ""

static func average(w: Dictionary, key: String) -> float:
	if w.staff.is_empty():
		return 0.0
	var s := 0.0
	for e in w.staff:
		s += e[key]
	return s / w.staff.size()
