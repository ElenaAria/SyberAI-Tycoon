class_name Finale
extends RefCounted
## The last race, the moment it is won, and the story of the company.

const TABS := [["progress", "Progress"], ["race", "The last race"], ["story", "Our story"]]

static func race(app: App, w: Dictionary) -> Control:
	var r := Race.of(w)
	var page := Ui.col([Screens.head("The last race", "Somebody will build a mind that is better than people at everything. It matters who does it, and how."), Exchange.tabs(app, "race", TABS)], 16)
	if not Race.opened(w):
		page.add_child(Ui.section("Not yet", [Ui.para("One day a laboratory will say it aloud, and then everybody will run. That day comes when models reach {n} points of capability, from {year} on. Your company takes part from the stage {stage}.", {"n": roundi(Race.ABLE), "year": roundi(Race.FROM), "stage": "=" + C.STAGES[Race.STAGE].name}),
			Ui.meter("The strongest model in the world", T.dec(Race.best(w), 0), Race.best(w) / Race.ABLE, Ui.SERIES[0])]))
		return page
	if r.end != "":
		var e: Dictionary = Race.ENDS[r.end]
		page.add_child(Ui.panel([EndView.of(r.end, Color(w.co.color), 260.0), Ui.title(e.name), Ui.para(e.text, {"rival": r.end_rival}, 16), Ui.soft("It was decided on {date}.", {"date": T.day(int(r.end_day))}), Ui.row([Ui.button("Our story", func(): app.go("story"), "main")])]))
		return page
	if int(r.ready) > 0:
		page.add_child(Ui.panel([Ui.row([Ui.grow(Ui.col([Ui.title("It is finished"), Ui.para("It sits behind a locked door and waits for your decision. The others are still running.")], 4)), Ui.button("Decide", func(): decide(app, w), "main")], 14)]))
	var board := [[T.t("You") if int(r.on) > 0 else T.t("You (not in the race)"), r.go, true, understood_word(w)]]
	for id in r.rivals:
		var v := Rivals.find(w, id)
		if v and v.alive:
			board.append([v.name, r.rivals[id].go, false, T.t("careful") if r.rivals[id].care > 0.55 else (T.t("in a hurry") if r.rivals[id].care > 0.35 else T.t("careless"))])
	board.sort_custom(func(a, b): return a[1] > b[1])
	var rows := []
	for b in board:
		rows.append(Ui.meter("%s, %s" % [b[0], b[3]] if b[3] != "" else b[0], T.pct(b[1] / 100.0, 1), b[1] / 100.0, Ui.ACCENT if b[2] else Color("4a5f74")))
	if int(w.day) < int(r.pact):
		rows.append(Ui.chip(T.t("Everybody rests until {date}", {"date": T.day(int(r.pact))}), Ui.GOOD))
	var left := Ui.section("Who is how far", rows)
	if int(r.on) == 0:
		var cost := Race.need(w)
		page.add_child(Screens.two(left, Ui.section("Take part", [Ui.para("The great project takes years, a lot of money and your best people. If you don't take part, somebody else will decide what becomes of everybody."),
			Ui.table([["", 1.6], ["", 1.0, true]], [[T.t("To begin"), T.money(cost)], [T.t("A month, at a good pace"), T.money(cost)], [T.t("Researchers and engineers"), T.dec(Race.hands(w))]]),
			Ui.disabled(Ui.button("Begin the great project ({cost})", func(): Game.act(Race.join(w), "It has begun."), "main", {"cost": T.money(cost)}), "" if Fin.can_pay(w, cost) else "There isn't enough cash for that.")])))
		return page
	var s := Race.step(w)
	var u := Race.understood(w)
	var days: float = (100.0 - r.go) / maxf(0.001, s.go)
	page.add_child(Ui.figures([["Ability", T.pct(r.go / 100.0, 1), T.t("about {n} more months", {"n": T.num(ceilf(days / 30.4))}) if days < 9000.0 else T.t("it stands still")], ["Understood", T.pct(u), T.t("of what it can do"), Ui.score_color(u * 110.0)], ["If you let it out today", understood_word(w), T.t("that is only a guess")], ["Trust in the project", T.dec(r.trust, 0), T.t("of 100"), Ui.score_color(r.trust)], ["Spent so far", T.money(r.spent), ""]]))
	var set_ := [Ui.field("Pace", Ui.pick(Screens.names(Race.PACE), r.pace, func(k): Game.act(Race.set_pace(w, k))), Race.PACE[r.pace].text),
		Ui.field("People who try to understand it, %", Ui.number(r.care * 100.0, 0, 80, 5, func(v): Game.act(Race.set_care(w, v / 100.0))), "The others make it more able. Whoever only does that builds something nobody understands."),
		Ui.field("Money a month", Ui.number(r.money, 0, 1e12, maxf(50000.0, snappedf(Race.need(w) * 0.1, 50000.0)), func(v): Game.act(Race.set_money(w, v))), T.t("A project of this size runs well with {n}. Twice as much helps less than you think.", {"n": T.money(Race.need(w))})),
		Ui.row([Ui.button("Give people the task", func(): app.go("tasks"), "link")])]
	page.add_child(Screens.two(left, Ui.section("How you run it", set_)))
	var h: Array = r.history
	if h.size() > 1:
		page.add_child(Ui.section("Ability and understanding", [Chart.lines([{"name": "Ability", "color": Ui.SERIES[0], "points": h.map(func(x): return x.go / 100.0)}, {"name": "Understood so far", "color": Ui.SERIES[3], "points": h.map(func(x): return x.safe / 100.0)}, {"name": "The strongest rival", "color": Ui.SERIES[1], "points": h.map(func(x): return x.rival / 100.0)}], Screens.month_labels(h), func(v): return T.pct(v), 200.0)]))
	var why := Race.pact_problem(w)
	var pact := [Ui.para("You can ask all laboratories to rest for a year. Those who trust you may sign. Then everything goes slower, and you have time to understand."), Ui.row([Ui.disabled(Ui.button("Ask for a pause ({n} would sign)", func(): Game.act(Race.ask_pact(w), "You asked them."), "", {"n": T.pct(Race.pact_chance(w))}), why), Ui.soft(why, {}, 13) if why != "" else Ui.gap(0)], 10)]
	if int(w.day) < int(r.pact):
		pact.append(Ui.row([Ui.disabled(Ui.button("Make the pause last", func(): app.confirm("End the race for everybody?", "Nobody finishes it, you neither. That is an ending of its own.", "Sign it", func(): Game.act(Race.forever(w))), "main"), "" if r.trust >= 75.0 else "Too few people trust you. Nobody would sign."), Ui.soft("That takes a trust of 75.", {}, 13)], 10))
	page.add_child(Ui.section("A pause for everybody", pact))
	return page

static func understood_word(w: Dictionary) -> String:
	if int(Race.of(w).on) == 0:
		return ""
	var h := Race.hope(w)
	for x in [[0.9, "very likely good"], [0.7, "probably good"], [0.45, "a coin toss"], [0.2, "probably bad"]]:
		if h >= x[0]:
			return T.t(x[1])
	return T.t("very likely bad")

static func decide(app: App, w: Dictionary) -> void:
	app.dialog("It waits behind the door", func(a: App, b: VBoxContainer):
		if Race.of(w).end != "" or int(Race.of(w).ready) == 0:
			b.add_child(Ui.soft("That is already decided."))
			return
		b.add_child(Ui.para("It can do everything you can, and it is patient. You understand {n} of it. If you let it out today, it is: {word}.", {"n": T.pct(Race.understood(w)), "word": understood_word(w)}, 16))
		b.add_child(Ui.rule())
		for k in Race.CHOICES:
			var x: Dictionary = Race.CHOICES[k]
			var btn := Ui.button(x.name, func():
				a.close_dialog()
				if Game.act(Race.let_out(w, k)): ending(a, w), "main" if k == "share" else "")
			btn.custom_minimum_size.x = 270
			b.add_child(Ui.row([btn, Ui.grow(Ui.soft(x.text, {}, 14))], 14))
		b.add_child(Ui.soft("You can wait and understand more of it. The others don't wait.", {}, 13)), 740.0)

## The picture, the words, and then the story.
static func ending(app: App, w: Dictionary) -> void:
	w.race.told = ""
	var e := Story.ending(w)
	app.dialog(e.name, func(a: App, b: VBoxContainer):
		b.add_child(EndView.of(e.id, Color(w.co.color), 300.0))
		b.add_child(Ui.para(e.text, e.vars, 17))
		b.add_child(Ui.row([Ui.button("Our story", func(): a.close_dialog(); a.go("story"), "main"), Ui.button("Go on playing", a.close_dialog)], 10)), 820.0)

static func story(app: App, w: Dictionary) -> Control:
	var e := Story.ending(w)
	var page := Ui.col([Screens.head("Our story", "{company}, founded by {founder}", [], {"company": w.co.name, "founder": w.co.founder}), Exchange.tabs(app, "story", TABS)], 16)
	page.add_child(Ui.panel([EndView.of(e.id, Color(w.co.color), 230.0), Ui.row([Ui.grow(Ui.col([Ui.title(e.name), Ui.para(e.text, e.vars, 15)], 4)), _right(Ui.col([Ui.text(T.num(Story.points(w)), {}, 34, Ui.ACCENT, Ui.head), Ui.soft("points", {}, 13)], 0))], 20)]))
	var facts := GridContainer.new()
	facts.columns = 5
	facts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	facts.add_theme_constant_override("h_separation", 24)
	facts.add_theme_constant_override("v_separation", 14)
	for f in Story.facts(w):
		facts.add_child(Ui.grow(Ui.col([Ui.soft(f[0], {}, 13), Ui.text(f[1], {}, 20, Ui.INK, Ui.head)], 0)))
	page.add_child(Ui.panel([facts]))
	var h: Array = w.fin.history
	var said := Story.verdict(w).map(func(x): return Ui.para(x, {}, 15))
	var folk := []
	for x in Story.people(w):
		folk.append(Ui.row([Ui.face(int(x[0].look), 42.0, Color(Crowd.SHIRTS.get(x[0].dept, "7a8088"))), Ui.col([Ui.strong(x[0].name), Ui.soft(x[1], x[2], 13)], 0)], 12))
	page.add_child(Screens.two(Ui.section("The years", Story.chapters(w).map(Screens.news_line)), Ui.col([Ui.section("What people say", said if said else [Ui.soft("Nobody has an opinion yet.")]), Ui.section("People to remember", folk if folk else [Ui.soft("You did it all alone.")])], 16), 1.3))
	if h.size() > 2:
		page.add_child(Ui.section("Company value", [Chart.lines(Screens.one("Company value", h.map(func(r): return r.valuation), Ui.SERIES[3]), Screens.month_labels(h), T.money, 180.0)]))
	return page

static func _right(c: Control) -> Control:
	c.size_flags_horizontal = Control.SIZE_SHRINK_END
	return c
