class_name Bastion
extends RefCounted
## Security of the whole company: strangers outside, somebody inside, and curiosity about others.

static func guard(app: App, w: Dictionary) -> Control:
	var o := Guard.of(w)
	var wall := Guard.wall(w)
	var page := Ui.col([Screens.head("Hackers and spies", "The more you have, the more people would like to have it. Some come through the network, and some have a desk here."),
		Ui.figures([["Attacks that would be stopped", T.pct(wall), "", Ui.score_color(wall * 100.0)], ["Stopped so far", str(int(o.stopped))], ["Attempts expected", T.dec(Guard.danger(w) * 12.0, 1), T.t("a year")], ["Costs a month", T.money(Guard.month(w))], ["People who talked", str(int(o.caught)), T.t("found so far")]])], 16)
	if not o.mole.is_empty() and o.mole.known:
		page.add_child(_hunt(app, w, o.mole))
	var walls := []
	for k in Guard.MEASURES:
		var x: Dictionary = Guard.MEASURES[k]
		walls.append(Ui.row([Ui.grow(Ui.col([Ui.check(x.name, k in o.on, func(on): Game.act(Guard.set_on(w, k, on))), Ui.soft(x.text, {}, 13)], 0), 2.2), Ui.grow(Ui.soft("{cost} a month", {"cost": T.money(Guard.cost_of(w, k))}, 13))], 10))
	walls.append(Ui.soft("The security department does the rest: it stops more the better it is.", {}, 13))
	page.add_child(Screens.two(Ui.section("Doors and walls", walls), Screens.listed("What happened", o.log.slice(0, 9).map(func(l): return Ui.row([Ui.soft(T.day(int(l.day)), {}, 13), Ui.grow(Ui.para(l.text, l.vars, 14))], 14)), "Nothing yet. That is a good sign."), 1.25))
	page.add_child(_others(app, w, o))
	return page

## The hunt: six people, sentences that are true, and one conclusion.
static func _hunt(app: App, w: Dictionary, m: Dictionary) -> Control:
	var rows := [Ui.para("{rival} knows things that only these six could know. One of them talks. Every sentence below is true: cross out whoever it doesn't fit, until one is left.", {"rival": Rivals.info(m.rival).get("name", "")})]
	var cards := []
	for x in m.list:
		var e := Staff.find(w, int(x.id))
		if e.is_empty():
			continue
		var id := int(e.id)
		var c := Ui.col([Ui.row([Ui.face(int(e.look), 38.0, Color(Crowd.SHIRTS.get(e.dept, "7a8088"))), Ui.grow(Ui.strong(e.name, {}, 14))], 8),
			Ui.soft(C.DEPTS[e.dept].name, {}, 13), Ui.soft("here since {year}", {"year": int(World.date(int(e.hired)).year)}, 13), Ui.soft(C.LEVELS[int(e.level)], {}, 13), Ui.soft("{pay} a month", {"pay": T.money(e.salary)}, 13),
			Ui.row([Ui.button("Cross out" if not x.out else "Bring back", func(): Guard.cross(w, id); app.redraw()), Ui.button("It was you", func(): app.confirm("Are you sure?", "Whoever you accuse has to go. If it is the wrong person, nobody here will forget it.", "It was {name}", func(): Game.act(Guard.accuse(w, id)), {"name": e.name}), "danger")], 6)], 4)
		if x.out:
			c.modulate = Color(1, 1, 1, 0.38)
		var p := Ui.panel([c], 11, 6, Ui.RAISED)
		p.custom_minimum_size.x = 205
		p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		cards.append(p)
	rows.append(Ui.flow(cards, 10))
	var known := []
	for c in m.clues:
		var t := Guard.clue_text(c)
		known.append(Ui.row([Ui.chip("true", Ui.GOOD), Ui.grow(Ui.para(t[0], t[1], 14))], 8))
	rows.append(Screens.listed("What we know", known, "Nothing yet. Begin a search."))
	if m.search:
		rows.append(Ui.meter(Guard.SEARCHES[m.search.how].name, T.t("{n} days left", {"n": int(m.search.due) - int(w.day)}), 1.0 - (int(m.search.due) - int(w.day)) / float(Guard.SEARCHES[m.search.how].days), Ui.AMBER))
	else:
		var acts := []
		for k in Guard.SEARCHES:
			var x: Dictionary = Guard.SEARCHES[k]
			var b := Ui.button("{name} ({n} days, {cost})", func(): Game.act(Guard.search(w, k), "The search begins."), "", {"name": "=" + x.name, "n": x.days, "cost": T.money(Crisis.unit(w) * x.cost)})
			b.tooltip_text = T.t(x.text)
			acts.append(b)
		rows.append(Ui.flow(acts, 8))
	return Ui.section("Somebody here talks", rows)

static func _others(app: App, w: Dictionary, o: Dictionary) -> Control:
	var alive: Array = w.rivals.filter(func(r): return r.alive)
	if alive.is_empty():
		return Ui.gap(1)
	var f: Dictionary = app.ui_state.get_or_add("spy", {"rival": alive[0].id})
	if not alive.any(func(r): return r.id == f.rival):
		f.rival = alive[0].id
	var names := {}
	for r in alive: names[r.id] = r.name
	var rows := [Ui.field("About whom", Ui.pick(names, f.rival, func(k): f.rival = k; app.redraw()))]
	if o.spy:
		rows.append(Ui.meter(T.t(Guard.SPIES[o.spy.how].name), T.t("{n} days left", {"n": int(o.spy.due) - int(w.day)}), 1.0 - (int(o.spy.due) - int(w.day)) / float(Guard.SPIES[o.spy.how].days), Ui.SERIES[2]))
	for k in Guard.SPIES:
		var x: Dictionary = Guard.SPIES[k]
		var b := Ui.disabled(Ui.button("{name} ({cost})", func(): Game.act(Guard.spy(w, f.rival, k), "Be patient. And don't write to them."), "", {"name": "=" + x.name, "cost": T.money(Guard.spy_cost(w, k))}), "One curiosity at a time." if o.spy else "")
		b.custom_minimum_size.x = 330
		rows.append(Ui.row([b, Ui.grow(Ui.soft(x.text, {}, 13)), Ui.chip("{n} risk", Ui.GOOD if x.risk <= 0.0 else (Ui.AMBER if x.risk < 0.2 else Ui.BAD), {"n": T.pct(x.risk)})], 12))
	var k: Dictionary = o.known.get(f.rival, {})
	if k:
		rows.append(Ui.rule())
		rows.append(Ui.soft("What we knew on {date}", {"date": T.day(int(k.day))}, 13))
		rows.append(Ui.figures([["Best model", T.dec(k.cap, 1) if k.cap >= 0.0 else "?"], ["The next one", T.pct(clampf(k.progress, 0.0, 1.0)) if k.progress >= 0.0 else "?", T.t("finished")], ["Cash", T.money(k.cash) if k.cash >= 0.0 else "?"], ["Employees", T.num(k.staff) if k.staff >= 0.0 else "?"]]))
	return Ui.section("What others are doing", rows)
