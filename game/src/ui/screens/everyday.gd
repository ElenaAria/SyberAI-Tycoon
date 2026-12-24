class_name Everyday
extends RefCounted
## Life in the office.

static func life(app: App, w: Dictionary) -> Control:
	var l := Life.of(w)
	var n: int = w.staff.size()
	var friends: int = w.staff.reduce(func(s, e): return s + e.get("friends", []).size(), 0) / 2
	var page := Ui.col([Screens.head("Life in the office", "People don't only work for money. What they find here decides whether they stay, and how they feel on Monday."),
		Ui.figures([["Average morale", T.dec(Staff.average(w, "morale"), 0), T.t("of 100"), Ui.score_color(Staff.average(w, "morale"))], ["From all of this", ("+" if Life.morale(w) >= 0.0 else "−") + T.dec(absf(Life.morale(w)), 1), T.t("points of morale")], ["Work done", T.pct(Life.work(w)), T.t("of a normal day")], ["Friendships", str(friends), T.t("friends work better together")], ["Costs a month", T.money(Life.month(w)), T.t("for {n} people", {"n": n})]])], 16)
	var perks := []
	for k in Life.PERKS:
		var p: Dictionary = Life.PERKS[k]
		var facts := ["+%s %s" % [T.dec(p.morale, 1), T.t("morale")], T.money(p.cost * n * w.cfg.costs)]
		if p.has("work"): facts.append("−%s %s" % [T.pct(absf(p.work)), T.t("work")])
		perks.append(Ui.row([Ui.grow(Ui.col([Ui.check(p.name, l.perks.has(k), func(on): Game.act(Life.set_perk(w, k, on))), Ui.soft(p.text, {}, 13)], 0), 2.2), Ui.grow(Ui.soft(", ".join(facts), {}, 13))], 10))
	var when := [Ui.field("Days a week at home", Ui.pick({0: "None", 1: "1 day", 2: "2 days", 3: "3 days", 4: "4 days"}, int(l.home), func(k): Game.act(Life.set_home(w, k))), T.t("The office needs {n} desks now. Two days make people happy and quick; with four, teams fall apart.", {"n": Life.desks(w)})),
		Ui.check("A night shift for infrastructure, support and security", l.night, func(on): Game.act(Life.set_night(w, on))), Ui.soft("They get {n} more pay. Repairs go on at night, and customers find somebody at any hour.", {"n": T.pct(Life.NIGHT)}, 13)]
	page.add_child(Screens.two(Ui.section("What everybody gets", perks), Ui.col([Ui.section("Where and when", when), _cat(app, w, l)], 16), 1.2))
	var parties := []
	for k in Life.PARTIES:
		var p: Dictionary = Life.PARTIES[k]
		var b := Ui.disabled(Ui.button("{name} ({cost})", func(): Game.act(Life.party(w, k), "Everybody is coming."), "", {"name": "=" + p.name, "cost": T.money(Life.party_cost(w, k))}), Life.party_problem(w, k))
		b.custom_minimum_size.x = 330
		parties.append(Ui.row([b, Ui.grow(Ui.soft(p.text, {}, 14))], 12))
	page.add_child(Ui.section("Celebrations", parties))
	return page

static func _cat(app: App, w: Dictionary, l: Dictionary) -> Control:
	if l.cat.is_empty():
		var f: Dictionary = app.draft("cat", {"name": "", "coat": 0})
		return Ui.section("An office cat", [Ui.row([CatView.of(int(f.coat), true), Ui.grow(Ui.col([Ui.para("It belongs to nobody, works for nobody, and everybody will like it here more.", {}, 14),
			Ui.row([Ui.grow(Ui.entry(f.name, func(s): f.name = s, "Biscuit")), Ui.button("Another one", func(): f.coat = (int(f.coat) + 1) % Life.COATS; app.redraw())], 8),
			Ui.button("Take it in ({cost})", func():
				if Game.act(Life.adopt(w, f.name, int(f.coat)), "It looks around, and stays."): app.forget("cat"), "main", {"cost": T.money(200.0)})], 8))], 14)])
	var c: Dictionary = l.cat
	return Ui.section(c.name, [Ui.row([CatView.of(int(c.coat), int(w.day) % 3 != 0), Ui.grow(Ui.col([Ui.soft("With us since {date}", {"date": T.day(int(c.since))}, 13), Ui.meter("How much it likes you", T.dec(c.love, 0), c.love / 100.0, Color("d987a8")), Ui.button("Stroke it", func(): Game.act(Life.stroke(w), "It purrs."))], 8))], 14)])
