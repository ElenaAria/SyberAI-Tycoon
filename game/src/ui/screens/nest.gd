class_name Nest
extends RefCounted
## The founder's private life: their home, their purse, and who comes to dinner.

static func abode(app: App, w: Dictionary) -> Control:
	var a := Abode.of(w)
	var j := Abode.judge(a.plan)
	var e := Founder.person(w)
	var gain := Abode.rest(w)
	var in_ := w.founder.mode != "hard" as bool
	var page := Ui.col([Screens.head("Your home", "It belongs to you and not to the company. Whoever comes home to a nice place in the evening goes back with more energy.", [Ui.button("Go home", func(): app.visit(Abode.HERE), "main"), Ui.button("Furnish it", func():
			app.ui_state["shelf"] = "home"
			app.visit(Abode.HERE)
			app.start_building()
			app.world.builder.choose("item", "bed"))]),
		Ui.figures([["Cosiness", T.dec(j.cosy, 0), T.t("of 100"), Ui.score_color(j.cosy)], ["Your own purse", T.money(a.purse), T.t("not the company's money")], ["More energy", "+" + T.dec(gain, 1), T.t("in the long run") if in_ else T.t("but not while you work day and night"), Ui.GOOD if gain > 0.0 and in_ else Ui.INK],
			["Each month", ("+" if e.get("salary", 0.0) * 0.5 >= Abode.month(w, int(a.size)) else "–") + T.money(absf(e.get("salary", 0.0) * 0.5 - Abode.month(w, int(a.size)))), T.t("what is left of your salary")], ["Floor space", "%d m²" % j.m2, T.t(Abode.HOMES[int(a.size)].name)]])], 16)
	var needs := []
	for k in j.missing:
		needs.append(Ui.chip(Build.ITEMS[k].name, Ui.AMBER))
	var state := [Ui.para(Abode.HOMES[int(a.size)].text, {}, 15)]
	if needs:
		state.append(Ui.soft("What a home still needs", {}, 13))
		state.append(Ui.flow(needs, 6))
	else:
		state.append(Ui.soft("Nothing important is missing. Beautiful things, a garden and light make it cosier still.", {}, 13))
	state.append(Ui.soft("In building mode there are beds, bathtubs, a fireplace and a piano. You pay them from your own purse.", {}, 13))
	# where one could live
	var homes := []
	for k in Abode.HOMES.size():
		var h: Dictionary = Abode.HOMES[k]
		var mine: bool = k == int(a.size)
		var pay := Abode.value(w, k) - Abode.worth(w)
		var go := func():
			if k > int(a.size):
				Game.act(Abode.move(w, k), "The keys are yours.")
			else:
				app.confirm("Move out?", "Your home and everything in it is sold. You get {sum}.", "Move", func(): Game.act(Abode.move(w, k), "The keys are yours."), {"sum": T.money(-pay)})
		var act: Control = Ui.chip("You live here", Ui.GOOD) if mine else Ui.disabled(Ui.button("Move in ({cost})" if pay >= 0.0 else "Move in and keep {cost}", go, "main" if k > int(a.size) else "", {"cost": T.money(absf(pay))}), "Your own purse isn't full enough for that." if pay > a.purse else "")
		homes.append(Ui.row([Ui.grow(Ui.col([Ui.strong(h.name, {}, 15), Ui.soft(h.text, {}, 13), Ui.soft("{cost} a month", {"cost": T.money(Abode.month(w, k))}, 13)], 1)), act], 12))
		if k < Abode.HOMES.size() - 1:
			homes.append(Ui.rule())
	page.add_child(Screens.two(Ui.section(Abode.HOMES[int(a.size)].name, state), Ui.section("Where you could live", homes), 0.8))
	# guests and the bonus
	var tables := []
	for k in Abode.GUESTS:
		var g: Dictionary = Abode.GUESTS[k]
		var b := Ui.disabled(Ui.button("{who} ({cost})", func(): Game.act(Abode.invite(w, k), "The bell rings."), "", {"who": "=" + g.name, "cost": T.money(g.cost * w.cfg.costs)}), Abode.why_not(w, k))
		b.custom_minimum_size.x = 250
		tables.append(Ui.row([b, Ui.grow(Ui.soft(g.text, {}, 13))], 12))
	var most := Abode.most_bonus(w)
	var f: Dictionary = app.draft("bonus", {"part": 0.25})
	var wait := 90 - (int(w.day) - int(a.paid))
	var pays := 0.0
	for x in w.staff:
		pays += x.salary
	var sum := roundf(most * f.part / 500.0) * 500.0
	var purse := [Ui.para("The company can pay you a bonus every three months. About two thirds of it arrive in your purse.", {}, 14)]
	if wait > 0:
		purse.append(Ui.soft("The next one is possible in {n} days.", {"n": wait}, 13))
	elif most < 500.0:
		purse.append(Ui.soft("At the moment the company can't spare anything.", {}, 13))
	else:
		purse.append(Ui.slider(f.part, func(v): f.part = v; app.redraw(), func(v): return T.money(roundf(most * v / 500.0) * 500.0)))
		purse.append(Ui.soft("Nobody will say anything about that." if sum <= pays * 0.25 else "That is a lot compared with what others earn here. They will be angry.", {}, 13))
		purse.append(Ui.button("Pay yourself {sum}", func():
			if Game.act(Abode.bonus(w, sum), "The money is in your purse."): app.forget("bonus"), "", {"sum": T.money(sum)}))
	page.add_child(Screens.two(Ui.section("Guests for dinner", tables), Ui.section("Money from the company", purse), 1.4))
	page.add_child(Screens.listed("Evenings", a.log.map(func(l): return Ui.row([Ui.soft(T.day(int(l.day)), {}, 13), Ui.grow(Ui.para(l.text, l.vars, 14, Ui.INK if int(l.tone) >= 0 else Ui.AMBER))], 12)), "Nothing worth telling yet. Give yourself some free evenings, and something to do in them."))
	return page

## What is chosen at home, for the page of the building.
static func inspect(app: App, w: Dictionary) -> Control:
	var v: WorldView = app.world
	var id := int(v.chosen.id)
	match v.chosen.kind:
		"person":
			var e := Staff.find(w, id)
			if e.is_empty():
				return null
			return Site._glass([Ui.row([Ui.face(int(e.look), 44.0), Ui.col([Ui.strong(e.name, {}, 16), Ui.soft("At home", {}, 13)], 0)], 12), Ui.row([Ui.chip(v.crowd.doing(id), Ui.SERIES[1])]),
				Ui.meter("Energy", T.dec(w.founder.energy, 0), w.founder.energy / 100.0, Ui.score_color(w.founder.energy)), Ui.button("Your page", func(): app.go("founder"), "link")], 300.0)
		"item":
			var i := Campus.item(v.shown(), id)
			if i:
				var k: Dictionary = Build.ITEMS[i.kind]
				var rows := [Ui.strong(k.name, {}, 16), Ui.soft(k.text, {}, 14)]
				if Abode.EVENINGS.has(i.kind):
					rows.append(Ui.soft("Something to do on a free evening.", {}, 13))
				return Site._glass(rows, 300.0)
		"room":
			var r := Campus.room(v.shown(), id)
			if r:
				return Site._glass([Ui.strong(Campus.label(v.shown(), r), {}, 16), Ui.soft(Build.ROOMS[r.kind].text, {}, 14), Site._line("Floor space", "%d m²" % r.cells.size())], 300.0)
	return null

static func facts(app: App, w: Dictionary) -> Array:
	var a := Abode.of(w)
	var j := Abode.judge(a.plan)
	var here: int = app.world.crowd.present()
	return [Site._line("Cosiness", T.dec(j.cosy, 0), Ui.score_color(j.cosy)), Site._line("Floor space", "%d m²" % j.m2), Site._line("Your own purse", T.money(a.purse)), Site._line("You", T.t("at home" if here > 0 else "still at work")), Ui.button("Your home", func(): app.go("abode"), "link")]
