class_name Fab
extends RefCounted
## The chip laboratory: a design with a live forecast, its way through the
## factory, and what becomes of the finished chips.

const TITLES := {"focus": "Purpose", "area": "Size", "node": "Process", "clock": "Speed", "memory": "Memory"}

static func chips(app: App, w: Dictionary) -> Control:
	var o := Chips.of(w)
	var page := Ui.col([Screens.head("Chip laboratory", "Design a chip of your own, have it made in a factory, put it into your racks or sell it to others. A mistake in the masks costs a fortune."),
		Ui.figures([["Chips of your own", str(o.made.size()), T.t("{n} in production", {"n": o.orders.size()})], ["Engineers on it", T.dec(Chips.hands(w)), T.t("days of work a day")], ["What the team can do", T.pct(Chips.skill(w)), T.t("against the big makers")], ["Strongest card on the market", T.t(Chips.rival_card(w).get("name", "–")), T.t("{n} units", {"n": T.dec(Chips.rival_card(w).get("cu", 0.0) * Era.chips, 1)})], ["Chips sold so far", T.money(o.sold), ""]])], 16)
	if o.project:
		page.add_child(_project(app, w, o.project))
	for c in o.made:
		page.add_child(_made(app, w, c))
	if o.project.is_empty():
		page.add_child(_design(app, w))
	return page

static func _compare(w: Dictionary, e: Dictionary, r: Dictionary) -> Control:
	var out := Ui.col([], 5)
	for x in [["Computing for training", e.cu * e.train, r.cu * r.train, func(v): return T.t("{n} units", {"n": T.dec(v * Era.chips, 1)})], ["Computing for answers", e.cu * e.serve, r.cu * r.serve, func(v): return T.t("{n} units", {"n": T.dec(v * Era.chips, 1)})], ["Memory", e.vram, r.vram, func(v): return T.gb(v * Era.size)], ["Electricity", e.watts, r.watts, func(v): return "%s W" % T.num(v)], ["Computing for each watt", e.cu / e.watts, r.cu / r.watts, func(v): return T.pct(v / (r.cu / r.watts))]]:
		var top: float = maxf(x[1], x[2])
		out.add_child(Ui.row([Ui.grow(Ui.text(x[0], {}, 14), 1.1), Ui.grow(Ui.col([Ui.meter("", x[3].call(x[1]), x[1] / top, Color("e6c34a")), Ui.meter("", x[3].call(x[2]), x[2] / top, Color("4a5f74"))], 0), 1.6)], 10))
	out.add_child(Ui.flow([RackView._key(Color("e6c34a"), T.t("Your chip")), RackView._key(Color("4a5f74"), T.t(r.name))], 14))
	return out

static func _design(app: App, w: Dictionary) -> Control:
	var d: Dictionary = app.draft("chip", Chips.blank())
	var why := Chips.problem(w, d)
	if Chips.rival_card(w).is_empty():
		return Ui.section("A new chip", [Ui.para(why)])
	var e := Chips.evaluate(w, d)
	var left := [Ui.field("Name", Ui.entry(d.name, func(s): d.name = s, "%s C%d" % [w.co.name.split(" ")[0], Chips.of(w).made.size() + 1]))]
	for k in TITLES:
		left.append(Ui.field(TITLES[k], Ui.pick(Screens.names(Chips.PARTS[k]), d[k], func(v): d[k] = v; app.redraw()), Chips.PARTS[k][d[k]].text))
	var right := [DieView.of_design(d), _compare(w, e, Chips.rival_card(w)), Ui.rule(),
		Ui.table([["", 1.6], ["", 1.0, true]], [[T.t("Engineering"), T.t("{n} days", {"n": ceili(e.days)})], [T.t("Masks and first samples"), T.money(e.mask)], [T.t("One finished chip"), T.money(e.unit)], [T.t("The same computing from the market"), T.money(Chips.rival_card(w).price * Era.chips * w.cfg.costs * e.cu / Chips.rival_card(w).cu)], [T.t("Good chips on a wafer"), T.pct(e.yield)], [T.t("Risk of trouble with the first samples"), T.pct(e.risk)]]),
		Ui.disabled(Ui.button("Start the design", func():
			if Game.act(Chips.begin(w, d), "The engineers begin."): app.forget("chip"), "main"), why)]
	if why != "":
		right.append(Ui.para(why, {}, 13, Ui.AMBER))
	return Screens.two(Ui.section("A new chip", left), Ui.section("What it should become", right), 0.9)

static func _project(app: App, w: Dictionary, p: Dictionary) -> Control:
	var steps := Ui.row([], 14)
	var at: int = {"design": 0, "ready": 1, "factory": 1, "samples": 2}[p.state]
	for k in 3:
		var part: float = 1.0 if k < at else 0.0
		if k == at and p.state == "design":
			part = p.done / p.work
		elif k == at and p.state == "factory":
			part = 1.0 - (int(p.until) - int(w.day)) / float(Chips.MASK_DAYS)
		elif k == at and p.state == "samples":
			part = 1.0
		steps.add_child(Ui.grow(Ui.meter(["Engineering", "Factory", "Samples"][k], T.pct(clampf(part, 0.0, 1.0)), clampf(part, 0.0, 1.0), Ui.GOOD if part >= 1.0 else Ui.SERIES[0])))
	var body := [steps]
	match p.state:
		"design":
			body.append(Ui.soft("Researchers, machine learning engineers and the infrastructure team work on it: about {n} more days.", {"n": ceili((p.work - p.done) / maxf(0.3, Chips.hands(w)))}))
		"ready":
			body.append(Ui.para("The design is finished. Masks are made only once: from here on every mistake is expensive."))
			body.append(Ui.row([Ui.button("Order masks and samples ({cost})", func(): Game.act(Chips.tape_out(w), "The factory begins."), "main", {"cost": T.money(p.plan.mask)})]))
		"factory":
			body.append(Ui.soft("The samples come on {date}.", {"date": T.day(int(p.until))}))
		"samples":
			var r: Dictionary = p.result
			body.append(Ui.figures([["Speed", T.pct(r.speed), T.t("of the plan")], ["Electricity", T.pct(r.watts), T.t("of the plan")], ["Good chips", T.pct(r.yield), T.t("planned {n}", {"n": T.pct(p.plan.yield)})], ["Reliable", T.t("yes") if not r.flaw else T.t("no"), T.t("a flaw makes it break sooner") if r.flaw else ""]]))
			body.append(Ui.row([Ui.button("It is good enough: make it", func(): Game.act(Chips.release(w), "The chip can be ordered now."), "main"), Ui.button("New masks ({cost})", func(): Game.act(Chips.respin(w), "The factory tries again."), "", {"cost": T.money(Chips.respin_cost(w))}), Ui.soft("New masks take 45 days and never make it worse.", {}, 13)], 10))
	body.append(Ui.button("Give the chip up", func(): app.confirm("Give {name} up?", "Everything that was spent on it is lost.", "Give it up", func(): Game.act(Chips.give_up(w), "The chip is given up."), {"name": p.design.name}), "link"))
	return Ui.panel([Ui.row([Ui.grow(Ui.col([Ui.title(p.design.name), Ui.soft("{a}, {b}, {c}", {"a": "=" + Chips.PARTS.focus[p.design.focus].name, "b": "=" + Chips.PARTS.area[p.design.area].name, "c": "=" + Chips.PARTS.node[p.design.node].name})] + body, 10), 2.2), Ui.grow(DieView.of_design(p.design))], 20)])

static func _made(app: App, w: Dictionary, c: Dictionary) -> Control:
	var f: Dictionary = app.ui_state.get_or_add("order_" + c.key, {"n": 100.0})
	var coming: int = Chips.of(w).orders.filter(func(x): return x.key == c.key).reduce(func(s, x): return s + int(x.n), 0)
	var use := int(w.infra.gpus.get(c.key, 0))
	var facts := Ui.figures([["On the shelf", T.num(int(c.stock)), T.t("{n} are coming", {"n": T.num(coming)})], ["In your racks", T.num(use), T.t("{n} units each", {"n": T.dec(c.cu * Era.chips, 1)})], ["Sold", T.num(int(c.sold)), T.t("to other companies")], ["Making one costs", T.money(Chips.unit_cost(w, c)), "%s W, %s" % [T.num(c.watts), T.gb(c.vram * Era.size)]], ["Others would pay", T.money(Chips.market_price(w, c)), T.t("today")]])
	var order := Ui.row([Ui.field("How many", Ui.number(f.n, 10, 1e6, maxf(10.0, snappedf(f.n * 0.1, 10.0)), func(v): f.n = v; app.redraw())), Ui.disabled(Ui.button("Order from the factory ({cost})", func(): Game.act(Chips.order(w, c.key, int(f.n)), "The factory makes them."), "main", {"cost": T.money(Chips.unit_cost(w, c) * f.n)}), "" if Fin.can_pay(w, Chips.unit_cost(w, c) * f.n) else "There isn't enough cash for that."), Ui.button("Put them into racks", func(): app.go("hardware"), "link")], 12)
	var sell := Ui.row([Ui.grow(Ui.check("Sell them to other companies", c.sale, func(on): Game.act(Chips.set_sale(w, c.key, on)))), Ui.grow(Ui.field("Price, against what it is worth", Ui.number(c.ask * 100.0, 30, 300, 5, func(v): Game.act(Chips.set_ask(w, c.key, v / 100.0))), T.t("At {price} about {n} would be bought in a month.", {"price": T.money(Chips.market_price(w, c) * c.ask), "n": T.num(floorf(Chips.demand(w, c)))})))], 16)
	return Ui.panel([Ui.row([Ui.grow(Ui.col([Ui.row([Ui.title(c.name), Ui.chip("Breaks sooner", Ui.AMBER) if c.flaw else Ui.gap(0)], 10), facts, order, sell], 12), 3.0), Ui.grow(DieView.of_design(c.design))], 20)])
