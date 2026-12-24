class_name Board
extends RefCounted
## The task board: what the company works on, who does it, and who could.

static func tasks(app: App, w: Dictionary) -> Control:
	var jobs := Tasks.jobs(w)
	var busy: Array = w.staff.filter(func(e): return e.has("task"))
	var page := Ui.col([Screens.head("Task board", "Whoever has no task works for the department, which shares its time among everything. Somebody with a task does only that, and does it better."),
		Ui.figures([["People with a task", str(busy.size()), T.t("of {n}", {"n": w.staff.size()})], ["Work in progress", str(jobs.size()), ""], ["Friendships", str(w.staff.reduce(func(s, e): return s + e.get("friends", []).size(), 0) / 2), T.t("friends work better together")]])], 16)
	if jobs.is_empty():
		page.add_child(Ui.panel([Ui.soft("Nothing waits now. Start research, a model, a product or a contract, and it appears here.")]))
	for j in jobs:
		page.add_child(_job(app, w, j))
	page.add_child(Ui.section("What makes a task go faster", [Ui.para("Being left in peace: +{a}. Knowing the matter, after a month: +{b}. Work that suits their nature: +{c}. Knowing the market of a product: +{d}. Each friend on the same task: +{e}. More than {n} people get in each other's way.", {"a": T.pct(Tasks.FOCUS), "b": T.pct(Tasks.FLOW), "c": T.pct(Tasks.LIKES), "d": T.pct(Tasks.KNOWS), "e": T.pct(Tasks.FRIEND), "n": Tasks.MOST}, 14)]))
	return page

static func _job(app: App, w: Dictionary, j: Dictionary) -> Control:
	var info: Dictionary = Tasks.KINDS[j.kind]
	var team := Tasks.team(w, j.kind, j.id)
	var tint := Color(info.color)
	var top := Ui.row([Ui.chip(info.name, tint), Ui.grow(Ui.strong(j.name, {}, 17))], 10)
	if j.due:
		var late: bool = int(w.day) + j.days > int(j.due)
		top.add_child(Ui.text("Due on {date}", {"date": T.day(int(j.due))}, 14, Ui.AMBER if late else Ui.SOFT))
	var rows := [top]
	if j.part >= 0.0:
		rows.append(Ui.meter(T.t("about {n} days at this pace", {"n": T.num(ceilf(j.days))}) if j.days < 3000.0 else T.t("nobody works on it"), T.pct(j.part), j.part, tint))
	else:
		rows.append(Ui.soft("{n} broken cards and {k} other machines wait. This work never ends.", {"n": w.infra.broken.values().reduce(func(a, b): return a + int(b), 0), "k": Ops.of(w).jobs.size()}, 14))
	rows.append(Ui.soft("Each day {a} days of work by people with this task, and {b} from the departments.", {"a": T.dec(j.own), "b": T.dec(j.pool)}, 13))
	var people := []
	for e in team:
		people.append(_person(app, w, e, j, team))
	if people:
		rows.append(Ui.flow(people, 8))
	var could := {0: "Give it to somebody"}
	for e in Tasks.best(w, j.kind, j.id, 30):
		could[int(e.id)] = T.t("{name}, {dept}: {n} a day", {"name": e.name, "dept": "=" + C.DEPTS[e.dept].name, "n": T.dec(Tasks.worth(w, e, j.kind, j.id))})
	var free := could.size() > 1
	rows.append(Ui.row([Ui.grow(Ui.pick(could, 0, func(id):
		if int(id) != 0:
			Game.act(Tasks.assign(w, int(id), j.kind, j.id)))), Ui.disabled(Ui.button("The best three", func(): Game.act(Tasks.send_best(w, j.kind, j.id, 3), "They begin at once.")), "" if free else "Nobody with the right skills is free."),
		Ui.disabled(Ui.button("Back to their departments", func(): Game.act(Tasks.call_back(w, j.kind, j.id))), "" if team else "Nobody has this task.")], 10))
	return Ui.panel(rows)

static func _person(app: App, w: Dictionary, e: Dictionary, j: Dictionary, team: Array) -> Control:
	var s := Tasks.suits(w, e, j.kind, j.id, team)
	var name := Ui.button(e.name, func(): app.go("person", int(e.id)), "link")
	var tip: String = "\n".join(s.why.map(func(x): return "%s%s  %s" % ["+" if x[1] >= 0.0 else "−", T.pct(absf(x[1])), T.t(x[0])]))
	var out := Ui.row([Ui.face(int(e.look), 34.0, Color(Crowd.SHIRTS.get(e.dept, "7a8088"))), Ui.col([name, Ui.soft("{n} a day, ×{f}", {"n": T.dec(Tasks.worth(w, e, j.kind, j.id)), "f": T.dec(s.sum, 2)}, 13)], 0), Ui.button("×", func(): Game.act(Tasks.release(w, int(e.id))), "link")], 8)
	out.tooltip_text = tip
	name.tooltip_text = tip
	return out

## The choice of a task on somebody's own page, and in the building.
static func choose(w: Dictionary, e: Dictionary) -> Control:
	var list := {"": "Work for the department"}
	for j in Tasks.jobs(w):
		list[Tasks.key(j.kind, j.id)] = T.t("{kind}: {name} ({n} a day)", {"kind": "=" + Tasks.KINDS[j.kind].name, "name": j.name, "n": T.dec(Tasks.worth(w, e, j.kind, j.id))})
	var now: String = Tasks.key(e.task.kind, int(e.task.id)) if e.has("task") else ""
	if not list.has(now):
		list[now] = Tasks.KINDS[e.task.kind].name
	return Ui.pick(list, now, func(k):
		if k == "":
			Game.act(Tasks.release(w, int(e.id)))
		else:
			var x: PackedStringArray = str(k).split(":")
			Game.act(Tasks.assign(w, int(e.id), x[0], int(x[1])), "They begin at once."))
