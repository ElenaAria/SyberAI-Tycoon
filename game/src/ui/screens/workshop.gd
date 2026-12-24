class_name Workshop
extends RefCounted
## Robots: designing one, making it, selling it, and sending some to work.

static func robots(app: App, w: Dictionary) -> Control:
	var o := Robots.of(w)
	var page := Ui.col([Screens.head("Robots", "A body, a factory, and one of your models as the brain. A better model makes every robot better, also those already sold."),
		Ui.figures([["Robots of your own", str(o.made.size()), ""], ["Factory", T.t(Robots.LINES[int(o.line)].name), T.t("{n} of parts a month", {"n": T.money(Robots.LINES[int(o.line)].can * w.cfg.costs)})], ["Sold so far", T.num(o.made.reduce(func(s, r): return s + int(r.sold), 0)), T.money(o.income)], ["At work for you", T.num(o.own.reduce(func(s, x): return s + int(x.n), 0)), T.t("in your buildings")], ["Hours for a new one", T.dec(Robots.hands(w)), T.t("days of work a day")]])], 16)
	if int(w.co.stage) < Robots.STAGE:
		page.add_child(Ui.panel([Ui.soft("That opens at a later company stage.")]))
		return page
	if o.project:
		page.add_child(_project(app, w, o.project))
	for r in o.made:
		page.add_child(_made(app, w, r))
	if o.made:
		page.add_child(_line(app, w, o))
	if o.project.is_empty():
		page.add_child(_design(app, w))
	return page

static func _design(app: App, w: Dictionary) -> Control:
	var d: Dictionary = app.draft("robot", Robots.blank())
	var kinds := {}
	for k in Robots.open_kinds(w):
		kinds[k] = Robots.KINDS[k].name
	if kinds.is_empty():
		var soon: Array = Robots.KINDS.values()
		return Ui.section("A new robot", [Ui.soft("The world isn't ready for robots yet. The first ones are expected around {year}.", {"year": roundi(soon[0].year)})])
	if not kinds.has(d.kind):
		d.kind = kinds.keys()[0]
	var able: Array = w.models.filter(func(m): return not m.retired)
	if able.is_empty():
		return Ui.section("A new robot", [Ui.soft("A robot needs one of your models as its brain.")])
	able.sort_custom(func(a, b): return Robots.brain(w, d.kind, int(a.id)) > Robots.brain(w, d.kind, int(b.id)))
	var brains := {}
	for m in able.slice(0, 8):
		brains[int(m.id)] = "%s (%d)" % [Models.full_name(m), roundi(Robots.brain(w, d.kind, int(m.id)))]
	if not brains.has(int(d.model)):
		d.model = brains.keys()[0]
	var why := Robots.problem(w, d)
	var r := {"kind": d.kind, "body": d.body, "grade": d.grade, "model": d.model, "skill": clampf((Staff.avg_skill(w, "infra") + Staff.avg_skill(w, "software") + Staff.avg_skill(w, "product")) / 3.0, 20.0, 95.0), "ask": 1.0, "flaw": false, "known": false}
	var left := [Ui.field("Name", Ui.entry(d.name, func(s): d.name = s, "%s R%d" % [w.co.name.split(" ")[0], Robots.of(w).made.size() + 1])),
		Ui.field("What it does", Ui.pick(kinds, d.kind, func(k): d.kind = k; app.redraw()), Robots.KINDS[d.kind].text),
		Ui.field("Body", Ui.pick(Screens.names(Robots.BODIES), d.body, func(k): d.body = k; app.redraw()), Robots.BODIES[d.body].text),
		Ui.field("Parts", Ui.pick(Screens.names(Robots.GRADES), d.grade, func(k): d.grade = k; app.redraw()), Robots.GRADES[d.grade].text),
		Ui.field("Brain", Ui.pick(brains, int(d.model), func(k): d.model = k; app.redraw()), "How well a model suits this work stands behind its name.")]
	if Robots.KINDS[d.kind].own != "":
		left.append(Ui.soft(Robots.KINDS[d.kind].own, {}, 13))
	var right := [RobotView.of(d, Color(w.co.color)), Ui.meter("Quality, against what customers are used to", "%d / %d" % [roundi(Robots.quality(w, r)), roundi(Robots.usual(w))], Robots.quality(w, r) / 100.0, Ui.score_color(Robots.quality(w, r) / Robots.usual(w) * 62.0)),
		Ui.table([["", 1.6], ["", 1.0, true]], [[T.t("Engineering"), T.t("{n} days", {"n": T.num(ceilf(Robots.work_of(d) / maxf(0.05, Robots.hands(w))))})], [T.t("Making one costs"), T.money(Robots.cost_of(w, r))], [T.t("Customers would pay"), T.money(Robots.price_of(w, r))], [T.t("Wanted in a month"), T.num(floorf(Robots.demand(w, r)))]]),
		Ui.disabled(Ui.button("Begin ({cost})", func():
			if Game.act(Robots.begin(w, d), "The workshop begins."): app.forget("robot"), "main", {"cost": T.money(Robots.start_cost(w, d))}), why)]
	if why != "":
		right.append(Ui.para(why, {}, 13, Ui.AMBER))
	return Screens.two(Ui.section("A new robot", left), Ui.section("What it should become", right), 0.95)

static func _project(app: App, w: Dictionary, p: Dictionary) -> Control:
	var body := [Ui.title(p.name), Ui.soft("{a}, {b}", {"a": "=" + Robots.KINDS[p.kind].name, "b": "=" + Robots.BODIES[p.body].name})]
	match p.state:
		"design":
			body.append(Ui.meter("Engineering", T.pct(p.done / p.work), p.done / p.work, Ui.SERIES[0]))
			body.append(Ui.soft("About {n} more days.", {"n": T.num(ceilf((p.work - p.done) / maxf(0.05, Robots.hands(w))))}))
		"test":
			body.append(Ui.meter("Tests in the workshop", T.t("{n} days left", {"n": int(p.until) - int(w.day)}), 1.0 - (int(p.until) - int(w.day)) / float(Robots.TEST_DAYS), Ui.AMBER))
		"ready":
			body.append(Ui.para("The prototype works. Every month of tests finds mistakes that customers would find otherwise.", {}, 15))
			body.append(Ui.soft("Months of tests so far: {n}", {"n": int(p.tries)}, 13))
			body.append(Ui.row([Ui.button("Make it", func(): Game.act(Robots.release(w), "It can be made now."), "main"), Ui.button("Test it for another month", func(): Game.act(Robots.test_more(w), "The tests go on."))], 10))
	body.append(Ui.button("Give it up", func(): app.confirm("Give {name} up?", "Everything that was spent on it is lost.", "Give it up", func(): Game.act(Robots.give_up(w)), {"name": p.name}), "link"))
	return Ui.panel([Ui.row([Ui.grow(Ui.col(body, 10), 2.0), Ui.grow(RobotView.of(p, Color(w.co.color), 190.0))], 20)])

static func _made(app: App, w: Dictionary, r: Dictionary) -> Control:
	var id := int(r.id)
	var brains := {}
	for m in w.models:
		if not m.retired:
			brains[int(m.id)] = "%s (%d)" % [Models.full_name(m), roundi(Robots.brain(w, r.kind, int(m.id)))]
	if not brains.has(int(r.model)):
		brains[int(r.model)] = T.t("a model that is retired")
	var q := Robots.quality(w, r)
	var rows := [Ui.row([Ui.title(r.name), Ui.chip(Robots.KINDS[r.kind].name, Ui.SERIES[0]), Ui.chip("Has a fault", Ui.BAD) if r.known else Ui.gap(0)], 10),
		Ui.figures([["On the shelf", T.num(int(r.stock)), ""], ["Sold", T.num(int(r.sold)), ""], ["Wanted in a month", T.num(floorf(Robots.demand(w, r))), T.t("at this price")], ["Making one costs", T.money(Robots.cost_of(w, r)), ""], ["Its price", T.money(Robots.price_of(w, r) * r.ask), T.t("quality {a} against {b}", {"a": roundi(q), "b": roundi(Robots.usual(w))})]]),
		Ui.row([Ui.grow(Ui.field("Made in a month", Ui.number(int(r.make), 0, 1e7, maxf(1.0, snappedf(int(r.make) * 0.1, 1.0)), func(v): Game.act(Robots.set_make(w, id, int(v)))))), Ui.grow(Ui.field("Price, against what it is worth", Ui.number(r.ask * 100.0, 30, 300, 5, func(v): Game.act(Robots.set_ask(w, id, v / 100.0))))), Ui.grow(Ui.field("Brain", Ui.pick(brains, int(r.model), func(k): Game.act(Robots.set_model(w, id, k), "All of them think anew."))))], 14)]
	if r.known:
		rows.append(Ui.row([Ui.grow(Ui.para("It does things nobody wants. Every month it may happen again, and be in the papers.", {}, 14, Ui.AMBER)), Ui.button("Call all of them back ({cost})", func(): Game.act(Robots.call_back(w, id), "They come back and are repaired."), "main", {"cost": T.money(Robots.call_cost(w, r))})], 10))
	if r.kind in ["helper", "mender"]:
		var places := []
		if r.kind == "helper":
			places.append(0)
		else:
			for s in Centre.open(w):
				places.append(int(s.id))
		var send := []
		for p in places:
			send.append(Ui.button("Send one: {place} ({n} there)", func(): Game.act(Robots.station(w, id, p, 1), "It rolls out."), "", {"place": Centre.title(w, p), "n": Robots.at(w, p)}))
		if send:
			rows.append(Ui.flow(send, 8))
		else:
			rows.append(Ui.soft("As soon as you have a data centre, repair robots can work there.", {}, 13))
	return Ui.panel([Ui.row([Ui.grow(Ui.col(rows, 12), 3.4), Ui.grow(RobotView.of(r, Color(w.co.color), 200.0))], 20)])

static func _line(_app: App, w: Dictionary, o: Dictionary) -> Control:
	var n := int(o.line)
	var used := 0.0
	for r in o.made:
		used += int(r.make) * Robots.cost_of(w, r)
	var can: float = Robots.LINES[n].can * w.cfg.costs
	var rows := [Ui.meter(Robots.LINES[n].name, "%s / %s" % [T.money(used), T.money(can)], used / maxf(1.0, can), Ui.BAD if used > can * 1.001 else Ui.SERIES[0]), Ui.soft("What the hall can't make in a month waits for the next one.", {}, 13)]
	if n + 1 < Robots.LINES.size():
		rows.append(Ui.row([Ui.button("Build: {thing} ({cost})", func(): Game.act(Robots.grow(w), "The machines are running."), "main" if n == 0 else "", {"thing": "=" + Robots.LINES[n + 1].name, "cost": T.money(Robots.line_cost(w))}), Ui.soft("{n} of parts a month", {"n": T.money(Robots.LINES[n + 1].can * w.cfg.costs)}, 13)], 10))
	return Ui.section("The factory", rows)
