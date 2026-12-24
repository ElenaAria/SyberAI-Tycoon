class_name Auto
extends RefCounted
## Earned autonomy. A new company runs by hand. As it proves itself, managers
## first suggest, then act within the areas, spending limit and cash reserve
## the player allows. Every action is logged, and most can be undone.
##
## This only ever covers the simulated company. Nothing here can reach the
## player's files, the internet or real money.

const LEVELS := [
	{"name": "Manual management", "text": "You decide everything. People only report problems.", "need": {}},
	{"name": "Advisory intelligence", "text": "Managers suggest what to do. Nothing happens until you approve.", "need": {"projects": 3, "topics": 2, "models": 1}},
	{"name": "Limited delegation", "text": "Managers may do low-risk internal work in the areas you allow.", "need": {"projects": 8, "success": 0.75, "approvals": 8, "decision_quality": 0.5, "performance": 48}},
	{"name": "Department autonomy", "text": "Departments hire, rent computing and adjust their budgets within limits.", "need": {"projects": 16, "success": 0.8, "reliability": 48, "stable_months": 4, "approvals": 18, "stage": 2}},
	{"name": "Executive autonomy", "text": "Executives adjust prices and product plans. Critical decisions stay yours.", "need": {"projects": 30, "success": 0.85, "reliability": 52, "stable_months": 8, "delegated": 40, "decision_quality": 0.6, "stage": 3}},
	{"name": "Advanced company autonomy", "text": "Departments plan model programmes and contracts together. You supervise.", "need": {"projects": 55, "failed_rate": 0.12, "reliability": 55, "stable_months": 12, "delegated": 150, "stage": 4}},
]
## level: the autonomy level that may do it without asking
const AREAS := {
	"research": {"name": "Choose research topics", "level": 2},
	"courses": {"name": "Send people on courses", "level": 2},
	"reviews": {"name": "Hold performance reviews", "level": 2},
	"supplies": {"name": "Buy desks and storage", "level": 2},
	"data": {"name": "Clean and label datasets", "level": 2},
	"repairs": {"name": "Repair hardware and end outages", "level": 2},
	"hiring": {"name": "Hire people", "level": 3},
	"cloud": {"name": "Rent cloud computing", "level": 3},
	"budgets": {"name": "Adjust department budgets", "level": 3},
	"prices": {"name": "Adjust prices by up to 8%", "level": 4},
	"updates": {"name": "Move products to better models", "level": 4},
	"programs": {"name": "Start model programmes", "level": 5},
	"contracts": {"name": "Bid for contracts", "level": 5},
}
const RISK := ["Low risk", "Some risk", "High risk"]

static func fresh() -> Dictionary:
	var perms := {}
	for a in AREAS:
		perms[a] = false
	return {"unlocked": 0, "level": 0, "perms": perms, "cap": 20000.0, "reserve": 4.0, "spent": 0.0, "ideas": [], "log": [], "approved": 0, "declined": 0, "delegated": 0, "checks": [], "good": 0, "bad": 0}

static func quality(w: Dictionary) -> float:
	var n: int = int(w.auto.good) + int(w.auto.bad)
	return float(w.auto.good) / n if n else 0.0

static func check_unlock(w: Dictionary) -> void:
	var next: int = int(w.auto.unlocked) + 1
	if next >= LEVELS.size():
		return
	for k in LEVELS[next].need:
		if not Progress.met(w, k, float(LEVELS[next].need[k])):
			return
	w.auto.unlocked = next
	World.news(w, "company", "You can now switch on a new autonomy level: {level}.", {"level": "=" + LEVELS[next].name})
	World.timeline(w, "You can now switch on a new autonomy level: {level}.", {"level": "=" + LEVELS[next].name})
	Progress.award(w, "autonomy")

static func set_level(w: Dictionary, level: int) -> String:
	if level < 0 or level > int(w.auto.unlocked):
		return "The company hasn't earned that level yet."
	w.auto.level = level
	log_entry(w, "You set the autonomy level to {level}.", {"level": "=" + LEVELS[level].name}, 0.0, {}, "you")
	return ""

static func set_perm(w: Dictionary, area: String, on: bool) -> String:
	if not AREAS.has(area) or (on and int(AREAS[area].level) > int(w.auto.unlocked)):
		return "The company hasn't earned that level yet."
	w.auto.perms[area] = on
	return ""

static func set_limits(w: Dictionary, cap: float, reserve: float) -> String:
	w.auto.cap = maxf(0.0, cap)
	w.auto.reserve = clampf(reserve, 0.0, 36.0)
	return ""

static func may(w: Dictionary, idea: Dictionary) -> bool:
	var a: Dictionary = AREAS[idea.area]
	if int(w.auto.level) < int(a.level) or not w.auto.perms[idea.area]:
		return false
	if w.auto.spent + idea.cost > w.auto.cap:
		return false
	var month: float = Fin.run_rate(w).cost
	return w.fin.cash - idea.cost >= month * w.auto.reserve

static func log_entry(w: Dictionary, text: String, vars: Dictionary, cost: float, undo: Dictionary, by := "auto") -> void:
	w.auto.log.push_front({"id": World.id(w), "day": w.day, "text": text, "vars": vars, "cost": cost, "undo": undo, "by": by, "undone": false})
	if w.auto.log.size() > 200:
		w.auto.log.pop_back()

static func weekly(w: Dictionary) -> void:
	var auto: Dictionary = w.auto
	for c in auto.checks.duplicate():
		if int(w.day) >= int(c.due):
			var now := _measure(w, c.metric, c.arg)
			var good: bool = now >= float(c.before) * 0.985 - 0.001
			auto["good" if good else "bad"] += 1
			auto.checks.erase(c)
	auto.ideas = auto.ideas.filter(func(i): return int(w.day) < int(i.expires))
	if int(auto.level) < 1:
		return
	for idea in think(w):
		if may(w, idea):
			var before := _measure(w, idea.metric, idea.arg)
			var undo := _undo_of(w, idea)
			if apply(w, idea) == "":
				auto.spent += idea.cost
				auto.delegated = int(auto.delegated) + 1
				auto.checks.append({"metric": idea.metric, "arg": idea.arg, "before": before, "due": int(w.day) + 45})
				log_entry(w, idea.text, idea.vars, idea.cost, undo)
		elif auto.ideas.size() < 8 and not auto.ideas.any(func(i): return i.key == idea.key):
			idea["id"] = World.id(w)
			idea["day"] = w.day
			idea["expires"] = int(w.day) + 28
			auto.ideas.append(idea)

static func _measure(w: Dictionary, metric: String, arg: Variant) -> float:
	match metric:
		"mrr": return Products.mrr(w)
		"eff": return Staff.eff(w, str(arg))
		"out": return Staff.out(w, str(arg))
		"serve": return 1.0 - Infra.split(w).shortage
		"topics": return w.rnd.done.size() + (0.5 if w.rnd.active != "" else 0.0)
		"morale": return Staff.average(w, "morale")
		"capability": return Rnd.best_capability(w)
	return Progress.metric(w, metric)

static func _idea(key: String, area: String, kind: String, args: Array, text: String, vars: Dictionary, why: String, why_vars: Dictionary, cost: float, risk: int, metric: String, arg: Variant = "") -> Dictionary:
	return {"key": key, "area": area, "kind": kind, "args": args, "text": text, "vars": vars, "why": why, "why_vars": why_vars, "cost": cost, "risk": risk, "metric": metric, "arg": arg}

## What the managers would do now, the most useful first.
static func think(w: Dictionary) -> Array:
	var out := []
	if w.rnd.active == "" and w.rnd.queue.is_empty() and Staff.out(w, "research") > 0.0:
		var best := ""
		var score := 0.0
		for id in C.TOPICS:
			if Rnd.available(w, id):
				var t: Dictionary = C.TOPICS[id]
				var v: float = (t.get("cap", 0.0) + t.get("serve", 0.0) * 5.0 + t.get("train", 0.0) * 6.0 + (4.0 if t.has("size") else 0.0) + t.get("eval", 0.0) * 2.0 + t.get("data", 0.0) * 5.0 + 0.5) / t.cost
				if v > score:
					score = v
					best = id
		if best != "":
			out.append(_idea("research", "research", "research", [best], "Research {topic} next", {"topic": "=" + C.TOPICS[best].name}, "The research team has no topic to work on.", {}, 0.0, 0, "topics"))
	var split := Infra.split(w)
	if split.shortage > 0.02 or split.need > split.capacity * 0.88:
		var more: float = ceilf(maxf(2.0, split.need * 1.25 - split.capacity))
		out.append(_idea("cloud", "cloud", "cloud", [w.infra.cloud + more], "Rent {n} more units of cloud computing", {"n": int(more)}, "Customers need {need} units and only {have} are available.", {"need": T.dec(split.need), "have": T.dec(split.capacity)}, more * C.CLOUD_CU_MONTH, 0, "serve"))
	elif w.infra.cloud > 6.0 and not Rnd.training_wanted(w) and w.programs.is_empty() and split.need < split.capacity * 0.35:
		var target: float = maxf(4.0, ceilf(split.need * 1.6 - Infra.owned_cu(w) * Infra.uptime(w)))
		if target < w.infra.cloud * 0.8:
			out.append(_idea("cloud", "cloud", "cloud", [target], "Reduce rented computing to {n} units", {"n": int(target)}, "Most of the rented computing stands idle.", {}, 0.0, 0, "serve"))
	for d in w.depts.values():
		if not d.open or d.id == "executive":
			continue
		var team := Staff.members(w, d.id)
		if team.is_empty() or d.workload > 1.15:
			var role := ""
			for r in C.ROLES:
				if C.ROLES[r].dept == d.id and not C.ROLES[r].get("chief", false):
					role = r
					break
			var pay: float = C.ROLES[role].pay
			if Centre.in_office(w) < Campus.desk_room(w) and Fin.runway(w) > 7.0 and not w.vacancies.any(func(v): return v.role == role):
				out.append(_idea("hire_" + d.id, "hiring", "hire", [role, 1], "Hire: {role}", {"role": "=" + C.ROLES[role].name}, "Nobody works in this department yet: {dept}." if team.is_empty() else "This department has more work than it can do: {dept}.", {"dept": "=" + C.DEPTS[d.id].name}, pay * 1.3, 1, "out", d.id))
			break
	for d in w.depts.values():
		if d.open and not Staff.members(w, d.id).is_empty() and d.budget < Staff.recommended(w, d.id) * 0.8 and Fin.runway(w) > 8.0:
			var to := Staff.recommended(w, d.id)
			out.append(_idea("budget_" + d.id, "budgets", "budget", [d.id, minf(to, d.budget * 1.15 + 1000.0)], "Raise the budget of {dept}", {"dept": "=" + C.DEPTS[d.id].name}, "The team spends less than it needs to work well.", {}, minf(to, d.budget * 1.15 + 1000.0) - d.budget, 0, "out", d.id))
			break
	var tired: Array = w.staff.filter(func(e): return e.role != "ceo" and e.learning.is_empty() and Staff.main_skill(e) < C.LEVEL_SKILL[int(e.level)] - 1.0)
	if tired and w.staff.filter(func(e): return not e.learning.is_empty()).size() < maxi(1, w.staff.size() / 8):
		var e: Dictionary = tired[0]
		out.append(_idea("course_%d" % int(e.id), "courses", "course", [int(e.id), C.DEPTS[e.dept].skill], "Send {name} on a course", {"name": e.name}, "Their skill is below what their level asks for.", {}, Staff.course_cost(w, e), 0, "morale"))
	for e in w.staff:
		if e.role != "ceo" and int(w.day) - int(e.reviewed) > 200:
			out.append(_idea("review_%d" % int(e.id), "reviews", "review", [int(e.id)], "Hold a performance review with {name}", {"name": e.name}, "The last review was more than six months ago.", {}, 0.0, 0, "morale"))
			break
	if Infra.storage_used(w) > Infra.storage(w) * 0.8:
		out.append(_idea("storage", "supplies", "storage", [ceilf(w.infra.storage * 0.5)], "Buy {n} of storage", {"n": T.tb(ceilf(w.infra.storage * 0.5))}, "Storage is almost full.", {}, ceilf(w.infra.storage * 0.5) * C.STORAGE_TB_PRICE, 0, "serve"))
	if Centre.in_office(w) >= int(w.infra.desks) and int(w.infra.desks) < Campus.desk_room(w):
		var n: int = mini(4, Campus.desk_room(w) - int(w.infra.desks))
		out.append(_idea("desks", "supplies", "desks", [n], "Buy {n} desks", {"n": n}, "There is no free desk for the next person.", {}, n * C.DESK_PRICE, 0, "morale"))
	for o in w.outages:
		if o.state == "open" and not o.tried.has("cloud") and int(w.day) > int(o.day):
			out.push_front(_idea("outage_%d" % int(o.id), "repairs", "outage", [int(o.id), "cloud"], "Move {name} to rented computing", {"name": o.name}, "The service is down, and customers notice.", {}, Hosting.fix_cost(w, o, "cloud"), 1, "serve"))
			break
	for k in w.infra.gpus:
		if Infra.broken(w, k) > maxi(2, int(w.infra.gpus[k]) / 25):
			out.append(_idea("repair_" + k, "repairs", "repair", [k], "Have {n} × {thing} repaired", {"n": Infra.broken(w, k), "thing": "=" + C.GPUS[k].name}, "Broken cards cost money and do no work.", {}, Infra.repair_cost(w, k), 0, "serve"))
			break
	if w.data_jobs.is_empty() and Staff.out(w, "data") > 0.5:
		for d in Data.usable(w):
			var kind := "clean" if d.clean < 60.0 else ("label" if d.labels < 45.0 else "")
			if kind != "" and d.made != "package":
				out.append(_idea("data_%d" % int(d.id), "data", "data", [kind, int(d.id)], "{job}: {name}", {"job": "=" + Ai.JOBS[kind].name, "name": d.name}, "Better data makes every later model better, and the data team is free.", {}, Data.quote(w, kind, int(d.id)).money, 0, "topics"))
				break
	for p in Products.live(w):
		for m in w.models:
			if not m.retired and m.capability > Rnd.model(w, int(p.model)).capability + 2.0:
				var now: Dictionary = Rnd.model(w, int(p.model))
				if m.focus == now.focus or m.capability > now.capability + 5.0:
					out.append(_idea("update_%d" % int(p.id), "updates", "update", [int(p.id), int(m.id)], "Move {product} to {model} {version}", {"product": p.name, "model": m.name, "version": m.version}, "The newer model is clearly more capable.", {}, 0.0, 1, "mrr"))
					break
		var ref: float = Market.worth(p.segment)
		if p.satisfaction > 74.0 and p.price < ref * 1.3 and split.shortage < 0.01:
			out.append(_idea("price_%d" % int(p.id), "prices", "price", [int(p.id), snappedf(p.price * 1.06, 0.01)], "Raise the price of {product} by 6%", {"product": p.name}, "Customers are very satisfied and pay less than the usual price.", {}, 0.0, 1, "mrr"))
		elif p.satisfaction < 45.0 and p.price > ref * 0.7:
			out.append(_idea("price_%d" % int(p.id), "prices", "price", [int(p.id), snappedf(p.price * 0.93, 0.01)], "Lower the price of {product} by 7%", {"product": p.name}, "Customers feel it isn't worth its price.", {}, 0.0, 1, "mrr"))
	if w.programs.is_empty() and not w.models.is_empty() and Fin.runway(w) > 8.0:
		var top: Dictionary = {}
		for m in w.models:
			if not m.retired and (top.is_empty() or m.capability > top.capability):
				top = m
		if not top.is_empty() and w.rnd.done.size() > top.topics.size() + 1:
			var size: String = top.size
			for s in C.SIZES:
				if Rnd.size_open(w, s) and C.SIZES[s].base > C.SIZES[size].base and Rnd.quote(w, s, "licensed", int(top.id)).days < 150.0:
					size = s
			var q := Rnd.quote(w, size, "licensed", int(top.id))
			out.append(_idea("program", "programs", "program", [top.name, size, "licensed", top.focus, int(top.id)], "Train a new version of {model} ({size})", {"model": top.name, "size": "=" + C.SIZES[size].name}, "Research has moved on since the last version.", {}, q.data, 1, "capability"))
	for c in w.contracts:
		if c.stage == "offer" and Contracts.active(w).size() < 1 + int(w.co.stage):
			var f := Contracts.fit(w, c)
			if f.capability and f.reputation and f.team:
				out.append(_idea("bid_%d" % int(c.id), "contracts", "bid", [int(c.id)], "Bid for the contract with {client}", {"client": c.client}, "It is worth {value} and fits our abilities.", {"value": T.money(c.value)}, 0.0, 1, "contracts"))
				break
	return out

## Carries an idea out with the same commands the player uses.
static func apply(w: Dictionary, i: Dictionary) -> String:
	var a: Array = i.args
	match i.kind:
		"research": return Rnd.research(w, a[0])
		"cloud": return Infra.set_cloud(w, a[0])
		"budget": return Staff.set_budget(w, a[0], a[1])
		"course": return Staff.train(w, int(a[0]), a[1])
		"review": return Staff.review(w, int(a[0]))
		"storage": return Infra.buy_storage(w, a[0])
		"data": return Data.begin(w, a[0], int(a[1]))
		"repair": return Infra.repair(w, a[0])
		"outage": return Hosting.fix(w, int(a[0]), a[1])
		"desks": return Infra.buy_desks(w, int(a[0]))
		"price": return Products.change_price(w, int(a[0]), a[1])
		"update": return Products.change_model(w, int(a[0]), int(a[1]))
		"program": return Rnd.start_program(w, a[0], a[1], a[2], a[3], int(a[4]))
		"bid": return Contracts.bid(w, int(a[0]))
		"hire": return _hire(w, a[0], int(a[1]))
	return "That is already decided."

static func _hire(w: Dictionary, role: String, level: int) -> String:
	var err := Staff.post_vacancy(w, role, level)
	if err != "":
		return err
	var best: Dictionary = {}
	for c in w.candidates:
		if c.role == role and (best.is_empty() or Staff.main_skill(c) / c.ask > Staff.main_skill(best) / best.ask):
			best = c
	return Staff.hire(w, int(best.id), best.ask) if not best.is_empty() else "That candidate is no longer available."

static func _undo_of(w: Dictionary, i: Dictionary) -> Dictionary:
	match i.kind:
		"research": return {"kind": "unresearch", "args": []}
		"cloud": return {"kind": "cloud", "args": [w.infra.cloud]}
		"budget": return {"kind": "budget", "args": [i.args[0], w.depts[i.args[0]].budget]}
		"price": return {"kind": "price", "args": [i.args[0], Products.find(w, int(i.args[0])).price]}
		"update": return {"kind": "update", "args": [i.args[0], Products.find(w, int(i.args[0])).model]}
	return {}

static func undo(w: Dictionary, log_id: int) -> String:
	for e in w.auto.log:
		if int(e.id) == log_id:
			if e.undone or e.undo.is_empty():
				return "That can't be undone."
			var err := ""
			if e.undo.kind == "unresearch":
				if w.rnd.active != "":
					w.rnd.queue.push_front(w.rnd.active)
					w.rnd.active = ""
			else:
				err = apply(w, e.undo)
			if err == "":
				e.undone = true
			return err
	return "That can't be undone."

static func approve(w: Dictionary, id: int) -> String:
	for i in w.auto.ideas:
		if int(i.id) == id:
			var before := _measure(w, i.metric, i.arg)
			var back := _undo_of(w, i)
			var err := apply(w, i)
			if err != "":
				return err
			w.auto.approved = int(w.auto.approved) + 1
			w.auto.checks.append({"metric": i.metric, "arg": i.arg, "before": before, "due": int(w.day) + 45})
			w.auto.ideas.erase(i)
			log_entry(w, i.text, i.vars, i.cost, back, "you")
			return ""
	return "That suggestion has expired."

static func decline(w: Dictionary, id: int) -> String:
	w.auto.ideas = w.auto.ideas.filter(func(i): return int(i.id) != id)
	w.auto.declined = int(w.auto.declined) + 1
	return ""

## Problems people report at every level, even with autonomy off: [{text, vars, screen}]
static func problems(w: Dictionary) -> Array:
	var out := []
	var add := func(text: String, vars: Dictionary, screen: String): out.append({"text": text, "vars": vars, "screen": screen})
	var run := Fin.runway(w)
	if w.fin.cash < 0.0:
		add.call("The account is overdrawn.", {}, "finance")
	elif run < 6.0:
		add.call("The cash lasts {n} more months at this pace.", {"n": T.dec(run)}, "finance")
	if w.rnd.active == "" and Staff.out(w, "research") > 0.0:
		add.call("The research team has no topic.", {}, "research")
	var s := Infra.split(w)
	if s.shortage > 0.02:
		add.call("Computing is short: {n}% of customer requests are slow.", {"n": roundi(s.shortage * 100.0)}, "hardware")
	for o in w.outages:
		if o.state == "open":
			add.call("{name} is down: {cause}.", {"name": o.name, "cause": "=" + Ai.CAUSES[o.cause].name}, "hosting")
	for p in w.programs:
		if p.stage == "training" and not p.paused and p.cu * p.speed < p.compute / 900.0 and int(p.train_days) > 2:
			add.call("{model} {version} hardly gets any computing.", {"model": p.name, "version": p.version}, "training")
	var broken := 0
	for k in w.infra.broken:
		broken += int(w.infra.broken[k])
	if broken > maxi(1, Infra.cards(w) / 20):
		add.call("{n} graphics cards are broken.", {"n": broken}, "hardware")
	for x in Centre.open(w):
		var place := {"place": "=" + Ai.SITES[x.kind].name}
		if int(x.fx.load) > int(x.fx.feeds):
			add.call("{place}: some racks have no power. Build another transformer.", place, "campus")
		if Centre.part(x.fx.net, Centre.powered(x.fx)) < 0.95:
			add.call("{place}: too few core switches. Large training runs wait.", place, "campus")
	for p in Energy.state(w).places:
		var o := Energy.place(w, p)
		var there := {"place": Centre.title(w, p), "n": T.degrees(o.temp)}
		if o.temp > 30.0:
			add.call("{place}: {n} in the server rooms. Cards run slower and may burn.", there, "energy")
		elif o.lit < 0.99:
			add.call("{place}: the power line is too weak, and some racks are dark.", there, "energy")
	if Centre.in_office(w) > int(w.infra.desks):
		add.call("Some people have no desk.", {}, "campus")
	for e in w.staff:
		if e.morale < 38.0 and e.role != "ceo":
			add.call("{name} is thinking about leaving.", {"name": e.name}, "people")
			break
	if w.models.is_empty() and w.programs.is_empty():
		add.call("The company has no model yet. Start a model programme.", {}, "models")
	elif not w.models.is_empty() and w.products.filter(func(p): return p.stage != "retired").is_empty():
		add.call("There is a model but no product. Create one.", {}, "products")
	if not Crisis.of(w).open.is_empty():
		add.call("A decision is waiting: {event}.", {"event": "=" + Crisis.LIST[w.crisis.open.id].name}, "world")
	for ev in w.events:
		if ev.choice != "" and not ev.decided:
			add.call("A decision is waiting: {event}.", {"event": "=" + Events.info(ev).name}, "world")
	if not w.invest.offers.is_empty():
		add.call("Investors are waiting for an answer.", {}, "investors")
	return out
