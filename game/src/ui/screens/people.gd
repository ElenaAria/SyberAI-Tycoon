class_name People
extends RefCounted

static func departments(app: App, w: Dictionary) -> Control:
	var rows := []
	var closed := []
	for id in C.DEPTS:
		var d: Dictionary = w.depts[id]
		if not d.open:
			closed.append(T.t("{dept}: opens at the stage {stage}", {"dept": "=" + C.DEPTS[id].name, "stage": "=" + C.STAGES[int(C.DEPTS[id].stage)].name}))
			continue
		var boss := Staff.find(w, int(d.manager))
		var does := Staff.effect(w, id)
		rows.append([Ui.col([Ui.button(C.DEPTS[id].name, func(): app.go("dept", id), "link"), Ui.para(does[0], does[1], 13, Ui.AMBER if str(does[0]).begins_with("Waiting") or str(does[0]).begins_with("Nobody") else Ui.SOFT)], 0), boss.get("name", T.t("no manager")), str(int(d.count)),
			Ui.bar(d.eff, Ui.score_color(d.eff * 160.0)), T.pct(d.workload), T.money(d.budget), T.money(d.spent)])
	var total: float = 0.0
	for d in w.depts.values():
		if d.open:
			total += Staff.funded(w, d.id)
	var page := Ui.col([Screens.head("Departments", "Strength shows how well a department covers what a company of your size needs."),
		Ui.panel([Ui.table([["Department, and what it does for you today", 3.4], ["Manager", 1.3], ["People", 0.7, true], ["Strength", 1.1], ["Workload", 0.8, true], ["Monthly budget", 1.2, true], ["Spent this month", 1.2, true]], rows),
			Ui.rule(), Ui.row([Ui.grow(Ui.soft("All budgets together: {n} a month", {"n": T.money(total)})), Ui.button("Fund every team fully", func():
				for d in w.depts.values():
					if d.open:
						Staff.set_budget(w, d.id, Staff.recommended(w, d.id))
				Game.act("", "The budgets follow the size of each team."))])])], 16)
	if closed:
		page.add_child(Ui.section("Later departments", closed.map(func(s): return Ui.soft(s))))
	return page

static func department(app: App, w: Dictionary, id: String) -> Control:
	var d: Dictionary = w.depts[id]
	var info: Dictionary = C.DEPTS[id]
	var team := Staff.members(w, id)
	var bosses := {0: "Nobody"}
	for e in team:
		bosses[int(e.id)] = e.name
	var manage := [
		Ui.field("Manager", Ui.pick(bosses, int(d.manager), func(k): Game.act(Staff.set_manager(w, id, k) if k != 0 else "")), "A manager with strong leadership makes the whole team faster."),
		Ui.field("Monthly budget", Ui.number(d.budget, 0, 1e9, maxf(500.0, snappedf(Staff.recommended(w, id) / 10.0, 500.0)), func(v): Game.act(Staff.set_budget(w, id, v))), T.t("A well-funded team of this size uses {n}.", {"n": T.money(Staff.recommended(w, id))})),
		Ui.field("Spending limit", Ui.number(d.limit, 0, 1e9, 1000.0, func(v): Game.act(Staff.set_limit(w, id, v))), "The department can't spend more than this in a month. 0 means no limit."),
	]
	var goal := []
	if d.goal.is_empty():
		var f: Dictionary = app.ui_state.get_or_add("goal_" + id, {"kind": "performance", "target": 60.0})
		goal = [Ui.field("Measure", Ui.pick(Staff.GOALS, f.kind, func(k): f.kind = k)), Ui.field("Target", Ui.number(f.target, 1, 200, 5, func(v): f.target = v)),
			Ui.button("Set a three-month objective", func(): Game.act(Staff.set_goal(w, id, f.kind, f.target), "The objective is set."))]
	else:
		var now := Staff.goal_value(w, id, d.goal.kind)
		goal = [Ui.meter(Staff.GOALS[d.goal.kind], "%s / %s" % [T.dec(now, 0), T.dec(d.goal.target, 0)], now / maxf(1.0, d.goal.target), Ui.GOOD if now >= d.goal.target else Ui.AMBER), Ui.soft("Due on {date}", {"date": T.day(int(d.goal.due))})]
	goal.append(Ui.soft("Reached {a}, missed {b}", {"a": int(d.goals_met), "b": int(d.goals_missed)}))
	return Ui.col([Screens.head(info.name, info.does, [Ui.button("All departments", func(): app.go("depts")), Ui.button("Hire", func(): app.ui_state.hire = {"dept": id}; app.go("hiring"), "main")]),
		Ui.figures([["Strength", T.pct(d.eff), ""], ["Productivity", T.pct(d.productivity), ""], ["Performance", T.dec(d.performance, 0), T.t("of 100")], ["Workload", T.pct(d.workload), ""], ["Spent this month", T.money(d.spent), T.t("last month {n}", {"n": T.money(d.last_spent)})]]),
		Ui.section("What this team does for you today", [Ui.para(Staff.effect(w, id)[0], Staff.effect(w, id)[1], 16), Ui.soft("Strength compares the team's work with what a company of your size needs. At 50% it does just that; every further person adds a little less. Skills, morale and a full budget count as well.", {}, 13)]),
		Screens.two(Ui.section("Management", manage), Ui.col([Ui.section("Objective", goal), Ui.section("Training room", _courses(app, w, id))], 16)),
		Ui.section("Team", [staff_table(app, w, team)])], 16)

## A course for the whole team, in the company's own training room.
static func _courses(app: App, w: Dictionary, id: String) -> Array:
	var seats := int(w.campus.fx.get("school", 0))
	var n := Staff.members(w, id).filter(func(e): return e.learning.is_empty()).size()
	var f: Dictionary = app.ui_state.get_or_add("team_course", {})
	if not C.SKILLS.has(f.get(id, "")):
		f[id] = C.DEPTS[id].skill
	var why := ""
	if seats == 0:
		why = "Build a training room with course tables first."
	elif n == 0:
		why = "Nobody there can take a course now."
	elif seats < n:
		why = "The training room has too few seats for the whole department."
	return [Ui.row([Ui.field("Course", Ui.pick(C.SKILLS, f[id], func(k): f[id] = k; app.redraw())), Ui.disabled(Ui.button("Teach the whole team ({cost})", func(): Game.act(Staff.train_team(w, id, f[id]), "The course begins."), "", {"cost": T.money(Staff.team_cost(w, id))}), why)], 12),
		Ui.soft("{seats} seats in your training rooms. Courses there cost much less and take 10 days instead of {n}.", {"seats": seats, "n": Staff.TRAIN_DAYS}, 13)]

const PAGE := 40 # rows: a list of hundreds would make the screen stutter

static func staff_table(app: App, w: Dictionary, list: Array) -> Control:
	if list.size() > PAGE:
		var last := (list.size() - 1) / PAGE
		var at := clampi(app.ui_state.get("staff_page", 0), 0, last)
		var part := list.slice(at * PAGE, (at + 1) * PAGE)
		return Ui.col([_staff_rows(app, w, part), Ui.row([
			Ui.disabled(Ui.button("Previous page", func(): app.ui_state["staff_page"] = at - 1; app.redraw()), "" if at > 0 else "This is the first page."),
			Ui.disabled(Ui.button("Next page", func(): app.ui_state["staff_page"] = at + 1; app.redraw()), "" if at < last else "This is the last page."),
			Ui.soft("{a} to {b} of {n} people", {"a": at * PAGE + 1, "b": at * PAGE + part.size(), "n": list.size()})], 10)], 12)
	return _staff_rows(app, w, list)

static func _staff_rows(app: App, w: Dictionary, list: Array) -> Control:
	return Ui.table([["", 0.35], ["Name", 1.6], ["Position", 2.2], ["Skill", 0.6, true], ["Performance", 0.9, true], ["Morale", 0.9], ["Salary", 0.9, true], ["Now", 1.3]], list.map(func(e): return [
		Ui.face(int(e.look), 30.0, Color(Crowd.SHIRTS.get(e.dept, "7a8088"))), Ui.button(e.name, func(): app.go("person", int(e.id)), "link"), Staff.title(e), str(roundi(Staff.main_skill(e))), str(roundi(e.performance)), Ui.bar(e.morale / 100.0, Ui.score_color(e.morale)), T.money(e.salary),
		T.t("on a course, {n} days", {"n": int(e.learning.days)}) if not e.learning.is_empty() else T.t(Tasks.KINDS[e.task.kind].name) if e.has("task") else (T.t("settling in") if int(w.day) - int(e.hired) < 90 and int(e.hired) > 0 else T.t("at work"))]), "Nobody works here yet.")

static func employees(app: App, w: Dictionary) -> Control:
	var depts := {"": "Every department"}
	for id in C.DEPTS:
		if w.depts[id].open:
			depts[id] = C.DEPTS[id].name
	var now: String = app.ui_state.get("people_dept", "")
	var sort: String = app.ui_state.get("people_sort", "dept")
	var list: Array = w.staff.filter(func(e): return now == "" or e.dept == now)
	var order := C.DEPTS.keys()
	list.sort_custom(func(a, b):
		match sort:
			"morale": return a.morale < b.morale
			"performance": return a.performance > b.performance
			"salary": return a.salary > b.salary
		return order.find(a.dept) < order.find(b.dept))
	var pick := Ui.pick(depts, now, func(k): app.ui_state.people_dept = k; app.ui_state["staff_page"] = 0; app.redraw())
	var by := Ui.pick({"dept": "By department", "morale": "Lowest morale first", "performance": "Best performance first", "salary": "Highest salary first"}, sort, func(k): app.ui_state.people_sort = k; app.ui_state["staff_page"] = 0; app.redraw())
	return Ui.col([Screens.head("Employees", "{n} people cost {pay} a month.", [Ui.button("Hire", func(): app.go("hiring"), "main")], {"n": w.staff.size(), "pay": T.money(Staff.payroll(w))}),
		Ui.panel([Ui.row([pick, by], 10), staff_table(app, w, list)])], 16)

static func person(app: App, w: Dictionary, id: int) -> Control:
	var e := Staff.find(w, id)
	if e.is_empty():
		return Ui.col([Screens.head("Former employee", "This person no longer works here.", [Ui.button("All employees", func(): app.go("people"))])])
	var skills := []
	var keys: Array = e.skills.keys()
	keys.sort_custom(func(a, b): return e.skills[a] > e.skills[b])
	for k in keys:
		skills.append(Ui.meter(C.SKILLS[k], str(roundi(e.skills[k])), e.skills[k] / 100.0, Ui.SERIES[0]))
	var boss := Staff.find(w, int(w.depts[e.dept].manager))
	var f: Dictionary = app.ui_state.get_or_add("person_%d" % id, {"skill": C.DEPTS[e.dept].skill, "dept": ""})
	var ceo: bool = e.role == "ceo"
	var acts := [
		Ui.field("Monthly salary", Ui.number(e.salary, 1000, 400000, 100, func(v): Game.act(Staff.set_salary(w, id, v))), T.t("People with this skill usually earn {n}.", {"n": T.money(Staff.fair_of(e))})),
		Ui.field("Course", Ui.row([Ui.pick(C.SKILLS, f.skill, func(k): f.skill = k), Ui.button("Send ({cost})", func(): Game.act(Staff.train(w, id, f.skill), "The course starts today."), "", {"cost": T.money(Staff.course_cost(w, e))})])),
	]
	if e.has("offer"):
		acts.push_front(Ui.row([Ui.grow(Ui.para("{rival} offers {pay} a month. {name} decides on {date}.", {"rival": Rivals.info(e.offer.rival).get("name", ""), "pay": T.money(e.offer.pay), "name": e.name, "date": T.day(int(e.offer.until))}, 14, Ui.AMBER)), Ui.button("Match the offer", func(): Game.act(Staff.set_salary(w, id, e.offer.pay), "The offer is matched."), "main")], 10))
	if e.role != "ceo" and (e.dept == "infra" and not Centre.open(w).is_empty() or not Abroad.ready(w).is_empty()):
		var places := {}
		for p in [0] + (Centre.open(w) if e.dept == "infra" else []).map(func(x): return int(x.id)) + Abroad.ready(w).map(func(x): return int(x.id)):
			places[p] = Centre.title(w, p)
		acts.append(Ui.field("Works at", Ui.pick(places, Centre.posted(w, e), func(p): Game.act(Centre.post(w, id, p))), "Technicians on the spot keep a data centre steadier and repair cards sooner."))
	if not ceo:
		if e.has("task"):
			acts.append(Ui.soft("Works only on this at the moment: {what}. The teams share such work among themselves.", {"what": "=" + Tasks.KINDS[e.task.kind].name}, 13))
		var depts := {"": "Choose a department"}
		for d in C.DEPTS:
			if w.depts[d].open and d != e.dept and d != "executive":
				depts[d] = C.DEPTS[d].name
		acts.append(Ui.field("Move to another department", Ui.pick(depts, "", func(k):
			if k != "":
				Game.act(Staff.transfer(w, id, k), "The move is done."))))
		acts.append(Ui.flow([Ui.button("Promote", func(): Game.act(Staff.promote(w, id), "Promoted.")), Ui.button("Review performance", func(): Game.act(Staff.review(w, id), "The review is done.")),
			Ui.button("Dismiss", func(): app.confirm("Dismiss {name}?", "You pay severance, and colleagues will notice. This can't be undone.", "Dismiss", func():
				if Game.act(Staff.fire(w, id)):
					app.go("people"), {"name": e.name}), "danger")]))
	if ceo and not Staff.founder(w).is_empty():
		var wishes := {"": "Whatever nobody else does"}
		for d in Staff.COVERS:
			if w.depts[d].open:
				wishes[d] = C.DEPTS[d].name
		var today := Staff.duties(w)
		var list := today.keys().map(func(d): return "%s %s" % [T.t(C.DEPTS[d].name), T.pct(today[d] / Staff.LONG_DAYS)])
		acts.push_front(Ui.field("What you work on", Ui.pick(wishes, w.co.get("founder_on", ""), func(k): Game.act(Staff.set_founder(w, k))), T.t("Today: {list}", {"list": ", ".join(list)}) if list else "Today you only lead the company."))
	var log: Array = e.log.map(Screens.news_line)
	return Ui.col([Ui.row([Ui.face(int(e.look), 72.0, Color(Crowd.SHIRTS.get(e.dept, "7a8088"))), Screens.head(e.name, Staff.title(e)), Ui.button("All employees", func(): app.go("people"))], 16),
		Ui.figures([["Performance", T.dec(e.performance, 0), T.t("of 100")], ["Productivity", T.pct(e.productivity), ""], ["Morale", T.dec(e.morale, 0), T.t(e.mood.capitalize())], ["Satisfaction", T.dec(e.satisfaction, 0), T.t("of 100")], ["Trust", T.dec(e.trust, 0), T.t("of 100")], ["Reputation", T.dec(e.reputation, 0), T.t("of 100")]]),
		Screens.two(Ui.section("Skills", skills), Ui.section("Decisions", acts)),
		Screens.two(Ui.section("Profile", [
			Ui.table([["", 1.2], ["", 2.0]], [[T.t("Department"), T.t(C.DEPTS[e.dept].name)], [T.t("Manager"), boss.get("name", T.t("nobody"))], [T.t("Experience"), T.t("{n} years", {"n": T.dec(e.years)})], [T.t("Knows this market"), T.t(C.SEGMENTS[e.spec].name)], [T.t("Friends"), ", ".join(e.get("friends", []).map(func(f): return Staff.find(w, int(f)).get("name", ""))) if e.get("friends", []) else T.t("nobody yet")], [T.t("Joined"), T.day(int(e.hired))]])]),
			Ui.section("Career", log if log else [Ui.soft("Nothing here yet.")]))], 16)

static func hiring(app: App, w: Dictionary) -> Control:
	var f: Dictionary = app.ui_state.get_or_add("hire", {})
	f.get_or_add("dept", "ml")
	f.get_or_add("level", 1)
	f.get_or_add("boost", false)
	if not w.depts[f.dept].open:
		f.dept = "ml"
	var roles := {}
	for r in C.ROLES:
		if C.ROLES[r].dept == f.dept and C.ROLES[r].get("hire", true):
			roles[r] = C.ROLES[r].name
	if not roles.has(f.get("role", "")):
		for r in roles:
			if not C.ROLES[r].get("chief", false):
				f.role = r
				break
		if not roles.has(f.get("role", "")):
			f.role = roles.keys()[0]
	var depts := {}
	for id in C.DEPTS:
		if w.depts[id].open:
			depts[id] = C.DEPTS[id].name
	var levels := {}
	for i in 5:
		levels[i] = C.LEVELS[i]
	var form := [
		Ui.field("Department", Ui.pick(depts, f.dept, func(k): f.dept = k; app.redraw())),
		Ui.field("Position", Ui.pick(roles, f.role, func(k): f.role = k; app.redraw())),
		Ui.field("Level", Ui.pick(levels, f.level, func(k): f.level = k; app.redraw()), T.t("Usual salary: {n} a month", {"n": T.money(Staff.fair_salary(f.role, f.level, C.LEVEL_SKILL[f.level]))})),
		Ui.check("Advertise widely, for more applications", f.boost, func(on): f.boost = on),
		Ui.button("Open the vacancy", func(): Game.act(Staff.post_vacancy(w, f.role, f.level, f.boost), "The vacancy is open."), "main"),
	]
	var open := []
	for v in w.vacancies:
		open.append(Ui.row([Ui.grow(Ui.text("{role}, {level}", {"role": "=" + C.ROLES[v.role].name, "level": "=" + C.LEVELS[int(v.level)]})), Ui.text("{n} days open", {"n": int(w.day) - int(v.day)}, 13, Ui.SOFT), Ui.button("Close vacancy", func(): Game.act(Staff.close_vacancy(w, int(v.id))))]))
	if open.is_empty():
		open.append(Ui.soft("No open vacancies."))
	open.append(Ui.soft("{people} people work here. The office has room for {room}, and there are {desks} desks.", {"people": w.staff.size(), "room": int(Infra.office(w).desks), "desks": int(w.infra.desks)}))
	var rows: Array = w.candidates.map(func(c):
		var skill: float = Staff.main_skill(c)
		var shown: String = str(roundi(skill)) if c.interviewed else "%d–%d" % [clampi(roundi(skill + c.blur - 12.0), 5, 99), clampi(roundi(skill + c.blur + 12.0), 5, 99)]
		return [Ui.face(int(c.look), 34.0), Ui.col([Ui.strong(c.name), Ui.soft(Staff.title(c), {}, 13)], 0), shown, T.t("{n} years", {"n": T.dec(c.years, 0)}), T.money(c.ask),
			Ui.row([Ui.disabled(Ui.button("Interview", func(): Game.act(Staff.interview(w, int(c.id)))), "You already interviewed this candidate." if c.interviewed else ""), Ui.button("Make an offer", func(): offer(app, w, int(c.id)), "main")], 6)])
	return Ui.col([Screens.head("Hiring", "Applications arrive every week while a vacancy is open. An interview shows what someone can really do."),
		Screens.two(Ui.section("New vacancy", form), Ui.section("Open vacancies", open)),
		Ui.section("Candidates", [Ui.table([["", 0.4], ["Name", 2.2], ["Skill", 0.7, true], ["Experience", 0.9, true], ["Asks for", 0.9, true], ["", 2.4]], rows, "No candidates yet. Open a vacancy to get applications.")])], 16)

static func offer(app: App, w: Dictionary, id: int) -> void:
	var first := Staff.candidate(w, id)
	var f: Dictionary = app.draft("offer_%d" % id, {"pay": first.get("ask", 5000.0)})
	app.dialog("Make an offer", func(a: App, b: VBoxContainer):
		var c := Staff.candidate(w, id)
		if c.is_empty():
			b.add_child(Ui.soft("That candidate is no longer available."))
			return
		b.add_child(Ui.row([Ui.face(int(c.look), 56.0), Ui.col([Ui.strong(c.name, {}, 17), Ui.soft(Staff.title(c))], 0)], 12))
		b.add_child(Ui.para("{name} asks for {ask} a month. You can offer less, but too low an offer ends the talk.", {"name": c.name, "ask": T.money(c.ask)}))
		b.add_child(Ui.field("Your offer", Ui.number(f.pay, 1000, 400000, 100, func(v): f.pay = v), T.t("Joining costs {n} once: contract, equipment and moving.", {"n": T.money(c.ask * 0.25)})))
		b.add_child(Ui.button("Send the offer", func():
			if Game.act(Staff.hire(w, id, f.pay), "Welcome to the team!"):
				a.close_dialog(), "main")))
