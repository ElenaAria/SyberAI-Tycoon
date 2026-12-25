class_name Colleagues
extends RefCounted
## Two pages about people: the models that work next to them, and how they get here.

static func crew(app: App, w: Dictionary) -> Control:
	var c := Crew.of(w)
	var used := Crew.copies(w)
	var room := Crew.seats(w)
	var fear := Crew.fear(w)
	var page := Ui.col([Screens.head("AI employees", "Your own models can do part of the work. They are quick and never tired, and they make mistakes that no person would think of.", [Ui.button("The best model everywhere", func(): Game.act("" if Crew.best_everywhere(w) > 0 else "Every team already has the best one.", "Every team has its best model now."), "main")] if c.teams else []),
		Ui.figures([["Copies at work", "%d / %d" % [used, room]], ["Their part of all work", T.pct(Crew.share(w))], ["Computing they need", T.dec(Crew.cu(w)), T.t("units")], ["Effect on morale", ("−" if fear > 0.0 else "+") + T.dec(absf(fear)), "", Ui.BAD if fear > 1.0 else (Ui.GOOD if fear < 0.0 else Ui.INK)], ["Mistakes so far", T.num(c.slips)]])])
	var able := Crew.models(w)
	if able.is_empty():
		page.add_child(Ui.section("Not yet", [Ui.para("No model of yours is good enough to be a help. It needs a capability of {n}; your best one has {m}.", {"n": T.dec(Crew.FIRST, 0), "m": T.dec(Rnd.best_capability(w), 0)})]))
		return page
	var rows := []
	for id in Crew.JOBS:
		if w.depts[id].open:
			rows.append(_team(app, w, id, able))
			rows.append(Ui.rule())
	rows.pop_back()
	var side := [Ui.section("Our word", [Ui.check("\"Nobody loses a job to a machine\"", c.word, func(on):
			if on: Game.act(Crew.promise(w, true), "Everybody has heard it.")
			else: app.confirm("Take the promise back?", "People will not forget it, and for a year nobody believes a new one.", "Take it back", func(): Game.act(Crew.promise(w, false)))),
			Ui.soft("As long as it is true, people are much less afraid. If you then dismiss somebody, it hurts twice.", {}, 13)]),
		Ui.section("Room for them", [Ui.soft("{a} copies fit on the machines you have anyway. An AI workplace in the building makes room for twelve more.", {"a": Crew.SEATS * (1 + int(w.co.stage))}, 13), Ui.button("Place AI workplaces", func():
			app.ui_state["shelf"] = "tech"
			app.visit(0)
			app.start_building()
			app.world.builder.choose("item", "mind"), "link")])]
	if c.log:
		side.append(Ui.section("What went wrong", c.log.slice(0, 7).map(func(x): return Ui.col([Ui.para(x.text, {"ai": x.ai}, 14), Ui.soft("{date}, {dept}", {"date": T.day(int(x.day)), "dept": "=" + C.DEPTS[x.dept].name}, 12)], 1))))
	page.add_child(Screens.two(Ui.section("Departments", rows), Ui.col(side, 16), 1.7))
	return page

static func _team(app: App, w: Dictionary, id: String, able: Array) -> Control:
	var t := Crew.find(w, id)
	var best := Crew.best(w, id)
	var now: int = int(t.get("model", best.id))
	var n := int(t.get("n", 0))
	var strength: float = w.depts[id].eff
	var head := Ui.row([Ui.grow(Ui.col([Ui.strong(C.DEPTS[id].name, {}, 15), Ui.soft("{n} people, strength {s}", {"n": int(w.depts[id].count), "s": T.pct(strength)}, 13)], 0), 1.1),
		Ui.grow(Chooser.field(app, w, "", now, {"list": able, "rate": func(m): return Crew.skill(m, id), "says": "The points say how well a model does the work of this department.", "title": "Which model works here?"}, func(k): Game.act(Crew.assign(w, id, k, maxi(1, n)))), 1.5)], 12)
	var most := maxi(0, Crew.seats(w) - Crew.copies(w) + n)
	var many := Ui.number(n, 0, most, 1, func(v): if int(v) != n: Game.act(Crew.assign(w, id, now, int(v))), "All places are taken. AI workplaces in the building make room for more.")
	many.custom_minimum_size.x = 158
	many.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	many.tooltip_text = T.t("Copies")
	var line := Ui.row([many], 12)
	if n > 0:
		var does := Crew.each(w, t) * n
		var care := Ui.pick(Screens.names(Crew.CARE), t.care, func(k): Game.act(Crew.set_care(w, id, k)))
		care.custom_minimum_size.x = 200
		care.tooltip_text = T.t(Crew.CARE[t.care].text)
		line.add_child(care)
		line.add_child(Ui.grow(Ui.soft("Like {n} people. A mistake about every {k} weeks.", {"n": T.dec(does), "k": T.num(maxf(1.0, 1.0 / maxf(0.002, Crew.risk(w, t))))}, 13)))
		if t.got < 0.95:
			line.add_child(Ui.chip("Too little computing", Ui.BAD))
	else:
		line.add_child(Ui.grow(Ui.soft("One copy of {name} would do the work of {n} people here.", {"name": best.name, "n": T.dec(Crew.each(w, {"dept": id, "model": int(best.id), "care": "checked", "since": int(w.day), "n": 1}), 2)}, 13)))
	return Ui.col([head, line], 6)

# ---------- the way to work ----------

static func ways(app: App, w: Dictionary) -> Control:
	var o := Ways.of(w)
	var min_ := Ways.minutes(w)
	var good := Ways.morale(w)
	var page := Ui.col([Screens.head("The way to work", "The company grows, and its people live further and further away. Whoever arrives rested has a better day, and so do the others."),
		Ui.figures([["From door to door", T.t("{n} minutes", {"n": T.dec(min_, 0)}), "", Ui.GOOD if min_ < 33.0 else (Ui.BAD if min_ > 42.0 else Ui.INK)], ["Effect on morale", ("+" if good >= 0.0 else "−") + T.dec(absf(good)), "", Ui.GOOD if good > 0.0 else Ui.BAD], ["More applicants", ("+" if Ways.pull(w) >= 0.0 else "−") + T.pct(absf(Ways.pull(w)))], ["Costs a month", T.money(Ways.month_cost(w))]])])
	var parts := []
	for x in Ways.parts(w):
		parts.append([x[0], Ui.strong(("+" if x[1] >= 0.0 else "−") + T.dec(absf(x[1])), {}, 14, Ui.INK if x[1] >= 0.0 else Ui.GOOD)])
	parts.append([Ui.strong("Together", {}, 14), Ui.strong(T.dec(min_), {}, 14)])
	var bus := []
	for k in Ways.BUSES.size():
		var b: Dictionary = Ways.BUSES[k]
		var on: bool = int(o.bus) == k
		var why := "That opens at a later company stage." if int(b.stage) > int(w.co.stage) else ""
		bus.append(Ui.row([Ui.grow(Ui.col([Ui.strong(b.name, {}, 15), Ui.soft(b.text, {}, 13)], 0)), Ui.text("{n} a month", {"n": T.money(Ways.bus_cost(w, k))}, 13, Ui.SOFT) if k > 0 else Ui.gap(0), Ui.chip("Now", Ui.GOOD) if on else Ui.disabled(Ui.button("Choose", func(): Game.act(Ways.set_bus(w, k), "That is how it is done from today on.")), why)], 12))
	var why := Ways.metro_why(w)
	var metro := [Ui.para("The city would dig, if we pay our part. The station stands in front of our door and carries our name.", {}, 14)]
	match o.metro:
		"open": metro.append(Ui.chip("The station is open", Ui.GOOD))
		"work": metro.append(Ui.meter("They are digging", T.t("{n} days left", {"n": maxi(0, int(o.ready) - int(w.day))}), 1.0 - float(int(o.ready) - int(w.day)) / Ways.METRO.days, Ui.AMBER))
		_: metro.append(Ui.row([Ui.disabled(Ui.button("Ask the city ({cost})", func(): Game.act(Ways.ask_metro(w), "The city begins to dig."), "main", {"cost": T.money(Ways.metro_cost(w))}), why), Ui.grow(Ui.soft(why, {}, 13)) if why != "" else Ui.gap(0)], 12))
	var dwhy := Ways.drone_why(w)
	var drones := [Ui.para("Parcels, spare parts and lunch come through the air. Repairs in the data centres are a quarter quicker.", {}, 14),
		Ui.row([Ui.disabled(Ui.check("Drones", o.drones, func(on): Game.act(Ways.set_drones(w, on))) as Button, dwhy if not o.drones else ""), Ui.grow(Ui.soft(dwhy if dwhy != "" else T.t("{a} once, then {b} a month.", {"a": T.money(Ways.DRONES.cost * w.cfg.costs), "b": T.money(Ways.DRONES.month * w.cfg.costs)}), {}, 13))], 12)]
	page.add_child(Screens.two(Ui.col([Ui.section("Bus", bus), Ui.section("A station at the door", metro), Ui.section("Through the air", drones)], 16),
		Ui.section("Where the minutes come from", [Ui.table([["", 2.2], [T.t("Minutes"), 0.8, true]], parts), Ui.soft("Parking spaces and bicycle stands in the garden shorten the way, too.", {}, 13), Ui.button("Look at it from outside", func(): app.visit(0), "link")]), 1.5))
	return page
