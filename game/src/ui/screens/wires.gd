class_name Wires
extends RefCounted
## The world network, and how new model versions reach customers.

static func net(app: App, w: Dictionary) -> Control:
	var n := Net.of(w)
	var r: String = app.ui_state.get("net_region", w.co.region)
	var ms := Net.average(w)
	var page := Ui.col([Screens.head("World network", "The closer the machines, the faster the answer. Cables join your data centres, access points answer common questions on the spot, and a shield keeps attackers out."),
		Ui.figures([["Way to an average customer", "%d ms" % roundi(ms), T.t("there and back")], ["Answered on the way", T.pct(Net.cached(w), 1), T.t("less computing needed")], ["Data centres joined", "%d / %d" % [Net.joined(w), Net.hubs(w).size()], T.t("busiest hours {n} lower", {"n": T.pct(1.0 - Net.smooth(w))})], ["Attacks stopped", str(int(n.blocked)), T.t("{n} got through", {"n": int(n.hit)})], ["Network a month", T.money(Net.month(w)), T.t("earns {n}", {"n": T.money(Net.income(w))})]]),
		Ui.panel([WorldMap.show_net(w, r, func(k): app.ui_state["net_region"] = k; app.redraw()), Ui.flow([RackView._key(Ui.GOOD, T.t("close")), RackView._key(Ui.AMBER, T.t("far")), RackView._key(Ui.BAD, T.t("very far")), RackView._key(Ui.ACCENT, T.t("Cable of your own")), RackView._key(Ui.SERIES[1], T.t("Leased line")), RackView._key(Color("9887ef"), T.t("Access point"))], 16)], 12, 8)], 16)
	# the region that was clicked
	var here := Net.hubs(w).has(r)
	var level := int(n.pops.get(r, 0))
	var pops := []
	for k in Net.POPS.size():
		var x: Dictionary = Net.POPS[k]
		pops.append(Ui.row([Ui.grow(Ui.col([Ui.strong(x.name, {}, 14), Ui.soft("Answers {n} of the questions there on the spot. {month} a month.", {"n": T.pct(x.cache), "month": T.money(x.month * w.cfg.costs)}, 13) if k > 0 else Ui.soft("Every question goes to your machines.", {}, 13)], 0)), Ui.chip("Now", Ui.GOOD) if k == level else Ui.disabled(Ui.button("Build ({cost})" if k > level else "Go back to this", func(): Game.act(Net.set_pop(w, r, k), "Done."), "", {"cost": T.money(x.cost * w.cfg.costs)}), Net.pop_problem(w, r, k))], 10))
	var lines := []
	for b in C.REGIONS:
		if b == r:
			continue
		var l := Net.link(w, r, b)
		var row := [Ui.grow(Ui.col([Ui.strong(C.REGIONS[b].name, {}, 14), Ui.soft("{n} ms over a cable of your own", {"n": roundi(Net.FAR[Net.key(r, b)])}, 13)], 0))]
		if l:
			row.append(Ui.chip("Torn for {n} more days", Ui.BAD, {"n": int(l.cut) - int(w.day)}) if int(w.day) < int(l.get("cut", 0)) else (Ui.chip("Ready in {n} days", Ui.AMBER, {"n": int(l.ready) - int(w.day)}) if int(w.day) < int(l.ready) else Ui.chip(Net.LINKS[l.kind].name, Ui.GOOD)))
			if l.kind == "lease":
				row.append(Ui.button("Give it up", func(): Game.act(Net.drop(w, int(l.id)), "The line is given up."), "link"))
		for kind in Net.LINKS:
			if l.is_empty() or l.kind == "lease" and kind == "own":
				row.append(Ui.disabled(Ui.button("Lease ({cost})" if kind == "lease" else "Lay a cable ({cost})", func(): Game.act(Net.lay(w, kind, r, b), "The work has begun."), "", {"cost": T.money(Net.link_cost(w, kind, r, b))}), Net.link_problem(w, kind, r, b)))
		lines.append(Ui.row(row, 8))
	lines.append(Ui.soft("A leased line costs money every month. A cable of your own takes eight months, and others pay to use it. Lines are worth most between regions where you have data centres: their busiest hours lie at different times of the day.", {}, 13))
	page.add_child(Screens.two(Ui.section("{region}: access point", [Ui.soft("Your machines stand here." if here else "None of your data centres stands here.", {}, 13)] + pops, {"region": "=" + C.REGIONS[r].name}), Ui.section("Lines from there", lines), 0.85))
	page.add_child(Screens.two(Ui.section("The world's day", [_day(w), Ui.soft("When customers ask, by the hour of world time.", {}, 13)]), Ui.section("Shield against attacks", _shield(w, n))))
	return page

static func _day(w: Dictionary) -> Control:
	var list := []
	for k in C.REGIONS.size():
		var r: String = C.REGIONS.keys()[k]
		list.append({"name": C.REGIONS[r].name, "color": Ui.SERIES[k], "points": range(25).map(func(h): return Net.demand(r, h) * C.REGIONS[r].share * 100.0)})
	return Chart.lines(list, range(25).map(func(h): return "%02d:00" % (h % 24)), func(v): return T.dec(v, 0), 170.0)

static func _shield(w: Dictionary, n: Dictionary) -> Array:
	var out := []
	for k in Net.SHIELDS.size():
		var x: Dictionary = Net.SHIELDS[k]
		out.append(Ui.row([Ui.grow(Ui.col([Ui.strong(x.name, {}, 14), Ui.soft("{text} Stops {n}. {month} a month.", {"text": "=" + x.text, "n": T.pct(x.block), "month": T.money(x.month * w.cfg.costs)}, 13)], 0)), Ui.chip("Now", Ui.GOOD) if k == int(n.shield) else Ui.disabled(Ui.button("Choose", func(): Game.act(Net.set_shield(w, k), "The shield is changed.")), "That opens at a later company stage." if int(x.stage) > int(w.co.stage) else "")], 10))
	if n.attacks:
		out.append(Ui.table([["Attack", 1.0], ["Strength", 1.0, true], ["", 1.0]], n.attacks.slice(0, 5).map(func(a): return [T.day(int(a.day)), "%s Gb/s" % T.num(a.size), Ui.chip("Stopped", Ui.GOOD) if a.held else Ui.chip("Got through", Ui.BAD)])))
	return out

# ---------- releases ----------

## Asks how a new model should reach the customers of a product.
static func release(app: App, w: Dictionary, p: Dictionary, to: int) -> void:
	var id := int(p.id)
	if p.stage != "live":
		Game.act(Products.change_model(w, id, to), "The product now runs on that model.")
		return
	var m := Rnd.model(w, to)
	app.dialog("How should {name} reach the customers?".replace("{name}", Models.full_name(m)) if T.lang == "en" else T.t("How should {name} reach the customers?", {"name": Models.full_name(m)}), func(a: App, b: VBoxContainer):
		if m.get("known", false):
			b.add_child(Ui.para("This model has a known fault. Repair it on its page first.", {}, 14, Ui.BAD))
		for x in [["steps", "Step by step", "5% of the customers first, then 25%, 50% and all, a week each. When a fault shows, everybody goes back by itself."], ["duel", "Let both compete", "Each answers half of the customers for a month. The better one stays, and the team learns from the comparison."], ["all", "All at once", "Today, for everybody. If the model has a fault nobody has seen, everybody will."]]:
			b.add_child(Ui.row([Ui.grow(Ui.col([Ui.strong(x[1], {}, 15), Ui.para(x[2], {}, 13, Ui.SOFT)], 0)), Ui.button("Choose", func():
				a.close_dialog()
				Game.act(Products.change_model(w, id, to) if x[0] == "all" else Products.roll_out(w, id, to, x[0]), "The product now runs on that model." if x[0] == "all" else "The first customers use the new model."), "main" if x[0] == "steps" else "")], 14)), 600.0)

## A change that is under way, with its steps.
static func rolling(w: Dictionary, p: Dictionary) -> Control:
	var id := int(p.id)
	var m := Rnd.model(w, int(p.roll.to))
	var old := Rnd.model(w, int(p.model))
	var duel: bool = p.roll.how == "duel"
	var left: int = (Products.DUEL_DAYS - (int(w.day) - int(p.roll.day))) if duel else Products.STEP_DAYS - (int(w.day) - int(p.roll.since))
	var steps := Ui.row([], 4)
	for x in ([0.5] if duel else Products.STEPS):
		steps.add_child(Ui.chip(T.pct(x), Ui.GOOD if p.roll.part >= x - 0.001 else Ui.SOFT))
	return Ui.panel([Ui.row([Ui.grow(Ui.col([Ui.strong("{a} takes over from {b}" if not duel else "{a} against {b}", {"a": Models.full_name(m), "b": Models.full_name(old)}, 14), Ui.soft("The next step comes in {n} days." if not duel else "The result comes in {n} days.", {"n": maxi(0, left)}, 13)], 0)), steps,
		Ui.button("Go on now", func(): Game.act(Products.roll_on(w, id), "More customers use the new model.")) if not duel else Ui.gap(0), Ui.button("Go back", func(): Game.act(Products.roll_back(w, id), "Everybody uses the old model again."), "danger")], 12)], 12, 6, Ui.RAISED)

## What is known about a model's fault, with its repair.
static func fault(w: Dictionary, m: Dictionary) -> Control:
	var id := int(m.id)
	return Ui.panel([Ui.row([Ui.grow(Ui.para("This model has a fault: it {what}. Customers who meet it are annoyed.", {"what": "=" + Models.FAULTS[id % Models.FAULTS.size()]}, 14, Ui.BAD)),
		Ui.chip("Repaired in {n} days", Ui.AMBER, {"n": int(m.mended) - int(w.day)}) if m.has("mended") else Ui.button("Repair it ({n} days)", func(): Game.act(Models.mend(w, id), "The engineers look for the fault."), "main", {"n": Models.mend_days(w, m)})], 12)], 12, 6, Color("2a1517"))
