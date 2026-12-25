class_name Tasks
extends RefCounted
## People with a task of their own. Nobody hands them out: every week the teams
## share the work among themselves, and whoever suits a job best takes it.
## Whoever has none works for the department, which shares its time among
## everything that waits. Somebody with a task works
## on that alone: they get into it, bring what suits their nature, and find
## friends among those who do it with them.

const KINDS := {
	"model": {"name": "Model programme", "skills": ["ml"], "depts": ["ml", "training", "research", "data"], "likes": "ambitious", "color": "3f7fcf"},
	"product": {"name": "Product", "skills": ["engineering", "product"], "depts": ["software", "product", "ml"], "likes": "ambitious", "color": "f28d35"},
	"contract": {"name": "Contract", "skills": ["engineering"], "depts": ["software", "product", "ml", "data"], "likes": "ambitious", "color": "c8a24a"},
	"research": {"name": "Research", "skills": ["research"], "depts": ["research", "ml"], "likes": "curious", "color": "8d79d6"},
	"data": {"name": "Data jobs", "skills": ["data"], "depts": ["data", "research", "ml"], "likes": "steady", "color": "2a9c98"},
	"chip": {"name": "Chip design", "skills": ["research", "infrastructure", "ml"], "depts": ["research", "infra", "ml"], "likes": "curious", "color": "e6c34a"},
	"show": {"name": "Evening on the stage", "skills": ["marketing", "product"], "depts": ["marketing", "product", "sales", "software"], "likes": "ambitious", "color": "d987a8"},
	"robot": {"name": "Robot workshop", "skills": ["engineering", "product", "infrastructure"], "depts": ["software", "product", "infra", "research"], "likes": "curious", "color": "57b8d9"},
	"race": {"name": "The great project", "skills": ["research", "ml"], "depts": ["research", "ml", "training"], "likes": "curious", "color": "e85d75"},
	"repair": {"name": "Repairs", "skills": ["infrastructure"], "depts": ["infra", "training", "software"], "likes": "steady", "color": "7f8d9c"},
}
const FOCUS := 0.10 # at once, because nothing else interrupts
const FLOW := 0.20 # more once they know the matter, after a month
const LIKES := 0.10
const KNOWS := 0.12 # the market a product or contract is for
const FRIEND := 0.06
const MOST := 6 # more than this on one thing get in each other's way

static func fresh() -> Dictionary:
	return {"out": {}}

static func of(w: Dictionary) -> Dictionary:
	return w.get_or_add("tasks", fresh())

static func key(kind: String, id := 0) -> String:
	return "%s:%d" % [kind, id]

## Work that people with this task did today, in the same days of work as a department's.
static func extra(w: Dictionary, kind: String, id := 0) -> float:
	return of(w).out.get(key(kind, id), 0.0)

## Everything somebody could be given: {kind, id, name, part, left, pool, own, days, due}.
static func jobs(w: Dictionary) -> Array:
	var out := []
	var building: Array = w.programs.filter(func(p): return p.stage == "building" and not p.get("paused", false))
	for p in building:
		var pool: float = (Staff.out(w, "ml") + 0.35 * Staff.out(w, "data")) / building.size()
		out.append({"kind": "model", "id": int(p.id), "name": "%s %s" % [p.name, p.version], "part": p.work_done / p.work, "left": p.work - p.work_done, "pool": pool, "due": 0})
	var made: Array = w.products.filter(func(p): return p.stage == "building")
	var hands := Staff.out(w, "software") + 0.6 * Staff.out(w, "product")
	var active := Contracts.active(w)
	var share := Contracts.share(w)
	for p in made:
		out.append({"kind": "product", "id": int(p.id), "name": p.name, "part": p.work_done / p.work, "left": p.work - p.work_done, "pool": hands * (1.0 - share) / made.size(), "due": 0})
	for i in active.size():
		var c: Dictionary = active[i]
		out.append({"kind": "contract", "id": int(c.id), "name": c.client, "part": c.work_done / c.work, "left": c.work - c.work_done, "pool": hands * share / active.size(), "due": int(c.due)})
	if w.rnd.active != "":
		var cost := Rnd.cost(w.rnd.active)
		var got: float = w.rnd.progress.get(w.rnd.active, 0.0)
		var pace := Rnd.points_per_day(w) / maxf(0.01, Staff.out(w, "research") + extra(w, "research"))
		out.append({"kind": "research", "id": 0, "name": T.t(C.TOPICS[w.rnd.active].name), "part": got / cost, "left": (cost - got) / maxf(0.05, pace), "pool": Staff.out(w, "research"), "due": 0})
	if w.data_jobs:
		var done := 0.0
		var work := 0.0
		for j in w.data_jobs:
			done += j.done
			work += j.work
		out.append({"kind": "data", "id": 0, "name": T.t("{n} data jobs", {"n": w.data_jobs.size()}), "part": done / work, "left": work - done, "pool": maxf(0.0, Data.hands(w) - extra(w, "data")), "due": 0})
	var chip: Dictionary = Chips.of(w).project
	if chip and chip.state == "design":
		out.append({"kind": "chip", "id": 0, "name": chip.design.name, "part": chip.done / chip.work, "left": chip.work - chip.done, "pool": Chips.hands(w) - extra(w, "chip"), "due": 0})
	var show: Dictionary = Promo.of(w).show
	if show and show.work_done < show.work:
		out.append({"kind": "show", "id": 0, "name": T.t(Promo.VENUES[show.venue].name), "part": show.work_done / show.work, "left": show.work - show.work_done, "pool": Promo.hands(w) - extra(w, "show"), "due": int(show.date)})
	var bot: Dictionary = Robots.of(w).project
	if bot and bot.state == "design":
		out.append({"kind": "robot", "id": 0, "name": bot.name, "part": bot.done / bot.work, "left": bot.work - bot.done, "pool": Robots.hands(w) - extra(w, "robot"), "due": 0})
	if Race.running(w) and int(w.race.on) > 0 and w.race.go < 100.0:
		out.append({"kind": "race", "id": 0, "name": T.t(KINDS.race.name), "part": w.race.go / 100.0, "left": 100.0 - w.race.go, "pool": Race.hands(w) - extra(w, "race"), "due": 0})
	if w.infra.gpus.values().reduce(func(a, b): return a + int(b), 0) > 0:
		out.append({"kind": "repair", "id": 0, "name": T.t("Machines that broke"), "part": -1.0, "left": 0.0, "pool": Staff.out(w, "infra"), "due": 0})
	for j in out:
		var own := extra(w, j.kind, j.id)
		j["own"] = own
		j["days"] = j.left / maxf(0.02, own + j.pool) if j.kind != "race" else j.left / maxf(0.001, Race.step(w).go)
	return out

static func job(w: Dictionary, kind: String, id := 0) -> Dictionary:
	for j in jobs(w):
		if j.kind == kind and int(j.id) == id:
			return j
	return {}

## Is there still something to do? Asked for everyone with a task, every day.
static func waits(w: Dictionary, kind: String, id: int) -> bool:
	match kind:
		"model": return w.programs.any(func(p): return int(p.id) == id and p.stage == "building")
		"product": return w.products.any(func(p): return int(p.id) == id and p.stage == "building")
		"contract": return Contracts.active(w).any(func(c): return int(c.id) == id)
		"research": return w.rnd.active != "" or not w.rnd.queue.is_empty()
		"data": return not w.data_jobs.is_empty()
		"chip": return Chips.of(w).project.get("state", "") == "design"
		"show":
			var show: Dictionary = Promo.of(w).show
			return not show.is_empty() and show.work_done < show.work
		"robot": return Robots.of(w).project.get("state", "") == "design"
		"race": return Race.running(w) and int(w.race.on) > 0 and w.race.go < 100.0
		"repair": return not w.infra.gpus.is_empty()
	return false

static func team(w: Dictionary, kind: String, id := 0) -> Array:
	return w.staff.filter(func(e): return e.has("task") and e.task.kind == kind and int(e.task.id) == id)

static func skill_for(e: Dictionary, kind: String) -> String:
	var best := ""
	for s in KINDS[kind].skills:
		if best == "" or e.skills.get(s, 12.0) > e.skills.get(best, 12.0):
			best = s
	return best

## What multiplies somebody's work on a task, with the reasons: {sum, why: [[text, part]]}.
static func suits(w: Dictionary, e: Dictionary, kind: String, id := 0, mates: Array = team(w, kind, id)) -> Dictionary:
	var why := [["Nothing else interrupts them", FOCUS]]
	var on: bool = e.has("task") and e.task.kind == kind and int(e.task.id) == id
	if on and e.task.flow > 0.05:
		why.append(["They know the matter by now", FLOW * e.task.flow])
	if e.mood == KINDS[kind].likes:
		why.append(["This kind of work suits them", LIKES])
	if e.mood == "restless":
		why.append(["Something new: they like that", 0.10] if not on or int(w.day) - int(e.task.since) < 45 else ["They want something else by now", -0.10])
	if kind == "product":
		for p in w.products:
			if int(p.id) == id and p.segment == e.spec:
				why.append(["They know this market", KNOWS])
	var friends := 0
	for m in mates:
		if m != e and int(m.id) in e.get("friends", []):
			friends += 1
	if friends:
		why.append(["Friends work on it too", FRIEND * mini(friends, 2) * (1.6 if e.mood == "loyal" else 1.0)])
	var sum := 1.0
	for x in why:
		sum += x[1]
	return {"sum": sum, "why": why}

## Days of work somebody would do there each day.
static func worth(w: Dictionary, e: Dictionary, kind: String, id := 0) -> float:
	return e.skills.get(skill_for(e, kind), 12.0) / 50.0 * e.productivity * suits(w, e, kind, id).sum

static func assign(w: Dictionary, who: int, kind: String, id := 0) -> String:
	var e := Staff.find(w, who)
	if e.is_empty():
		return "That person no longer works here."
	if e.role == "ceo":
		return "You lead the company. Choose your own work on your page."
	if not KINDS.has(kind) or not waits(w, kind, id):
		return "There is nothing to do there."
	if e.has("task") and e.task.kind == kind and int(e.task.id) == id:
		return "They already work on that."
	e["task"] = {"kind": kind, "id": id, "since": int(w.day), "flow": 0.0}
	return ""

static func release(w: Dictionary, who: int) -> String:
	var e := Staff.find(w, who)
	if not e.has("task"):
		return "They have no task of their own."
	e.erase("task")
	return ""

## The people who would add most, from the departments that know such work.
static func best(w: Dictionary, kind: String, id: int, n: int) -> Array:
	var list := []
	for e in w.staff:
		if e.role != "ceo" and not e.has("task") and e.learning.is_empty() and e.dept in KINDS[kind].depts:
			list.append([worth(w, e, kind, id) * (1.0 if e.dept == KINDS[kind].depts[0] else 0.8), e])
	list.sort_custom(func(a, b): return a[0] > b[0])
	return list.slice(0, n).map(func(x): return x[1])

static func send_best(w: Dictionary, kind: String, id: int, n: int) -> String:
	var list := best(w, kind, id, n)
	if list.is_empty():
		return "Nobody with the right skills is free."
	for e in list:
		assign(w, int(e.id), kind, id)
	return ""

static func call_back(w: Dictionary, kind: String, id := 0) -> String:
	for e in team(w, kind, id):
		e.erase("task")
	return ""

## Somebody's day on their own task. Staff.daily() gives what they can do; returns their part of the department's strength.
static func day(w: Dictionary, e: Dictionary, p: float, mates: Array) -> void:
	var t: Dictionary = e.task
	var k := key(t.kind, int(t.id))
	var s := skill_for(e, t.kind)
	var n: float = e.skills.get(s, 12.0) / 50.0 * p * suits(w, e, t.kind, int(t.id), mates).sum
	if mates.size() > MOST:
		n *= pow(float(MOST) / mates.size(), 0.3)
	of(w).out[k] = of(w).out.get(k, 0.0) + n
	t.flow = minf(1.0, t.flow + 1.0 / 30.0)
	if s != C.DEPTS[e.dept].skill:
		Staff._practise(e, KINDS[t.kind].depts[0], 1.0) # they learn a new trade

## Before the departments work: whose task is done?
static func morning(w: Dictionary) -> Dictionary:
	of(w).out = {}
	var teams := {}
	for e in w.staff:
		if e.has("task"):
			var t: Dictionary = e.task
			if waits(w, t.kind, int(t.id)):
				teams.get_or_add(key(t.kind, int(t.id)), []).append(e)
			else:
				Staff.note(w, e, "Finished a task: {what}", {"what": "=" + KINDS[t.kind].name})
				e.morale = clampf(e.morale + 3.0, 0.0, 100.0)
				e.erase("task")
	return teams

const PART := 0.18 # of a department, at most, that leaves its everyday work for one thing alone

## The teams share the work: for each job a few people who are good at it, the most urgent first.
static func share_out(w: Dictionary) -> void:
	if w.staff.size() < 5:
		return # in a handful of people, everybody does everything
	var room := {} # department -> how many more may take something
	for d in w.depts:
		if w.depts[d].open:
			var all: int = w.staff.filter(func(e): return e.dept == d and e.role != "ceo").size()
			room[d] = int(all * PART) - w.staff.filter(func(e): return e.dept == d and e.has("task")).size()
	var list := jobs(w).filter(func(j): return j.kind != "repair" and j.part < 0.92) # what is nearly done needs nobody new
	list.sort_custom(func(a, b): return (a.due if a.due > 0 else 100000) < (b.due if b.due > 0 else 100000))
	for j in list:
		var here := team(w, j.kind, j.id).size()
		var want := clampi(roundi(w.staff.size() / 14.0 / sqrt(maxf(1.0, list.size()))) + 1, 1, 2) - here
		for e in best(w, j.kind, j.id, 8):
			if want <= 0:
				break
			if room.get(e.dept, 0) > 0:
				room[e.dept] -= 1
				want -= 1
				assign(w, int(e.id), j.kind, j.id)

## People who work on the same thing for weeks become friends.
static func weekly(w: Dictionary) -> void:
	share_out(w)
	var teams := {}
	for e in w.staff:
		if e.has("friends"):
			e.friends = e.friends.filter(func(f): return not Staff.find(w, int(f)).is_empty())
		if e.has("task"):
			teams.get_or_add(key(e.task.kind, int(e.task.id)), []).append(e)
	for k in teams:
		var list: Array = teams[k]
		if list.size() < 2 or not R.chance(w, 0.12 + 0.04 * minf(6.0, list.size())):
			continue
		var a: Dictionary = R.pick(w, list)
		var b: Dictionary = R.pick(w, list)
		var fa: Array = a.get_or_add("friends", [])
		var fb: Array = b.get_or_add("friends", [])
		if a == b or int(b.id) in fa or fa.size() >= 4 or fb.size() >= 4:
			continue
		fa.append(int(b.id))
		fb.append(int(a.id))
		for x in [[a, b], [b, a]]:
			x[0].morale = clampf(x[0].morale + 4.0, 0.0, 100.0)
			Staff.note(w, x[0], "Became friends with {name}", {"name": x[1].name})

## A friend who goes is missed.
static func gone(w: Dictionary, e: Dictionary) -> void:
	for f in e.get("friends", []):
		var o := Staff.find(w, int(f))
		if o:
			o.morale = clampf(o.morale - 7.0, 0.0, 100.0)
			o.friends.erase(int(e.id))
			Staff.note(w, o, "Misses {name}, who left", {"name": e.name})
