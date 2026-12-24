class_name Assembly
extends RefCounted
## The state: who governs, what is law, what is debated, and what is built.

static func state(app: App, w: Dictionary) -> Control:
	var n := Nation.of(w)
	var gov: Dictionary = Nation.PARTIES[n.party]
	var order := Nation.order(w)
	var page := Ui.col([Screens.head("State and laws", "Laws come whether you like them or not. You can prepare for them, argue about them, and build what the country needs."),
		Ui.figures([["The government", T.t(gov.name), T.t(gov.text), Color(gov.color)], ["Next election", T.t("in {n} months", {"n": ceili((int(n.vote) - int(w.day)) / 30.4)}), T.day(int(n.vote))], ["What they think of us", T.dec(n.favor, 0), T.t("of 100"), Ui.score_color(n.favor)], ["We keep the law", T.pct(order), T.t("as far as we can show it"), Ui.score_color(order * 100.0)], ["Fines so far", T.money(n.fined), ""]])], 16)
	if n.bill:
		page.add_child(_bill(w, n))
	if n.project:
		page.add_child(_project(app, w, n))
	var laws := []
	for l in n.laws:
		var x: Dictionary = Nation.LAWS[l]
		laws.append(Ui.row([Ui.grow(Ui.col([Ui.strong(x.name, {}, 15), Ui.soft(x.text, {}, 13)], 0)), Ui.chip(T.t("legal department: {n}", {"n": T.pct(x.need)}), Ui.GOOD if Staff.eff(w, "legal") >= x.need else Ui.AMBER) if x.need > 0.0 else Ui.gap(0)], 12))
	if Nation.need(w) > 0.0:
		laws.append(Ui.rule())
		laws.append(Ui.row([Ui.grow(Ui.soft("Inspectors look at the strictest law: the legal department should reach {a}, and it has {b}. Paperwork by a firm helps for about a year.", {"a": T.pct(Nation.need(w)), "b": T.pct(Staff.eff(w, "legal"))}, 13)), Ui.disabled(Ui.button("Write everything down ({cost})", func(): Game.act(Nation.paperwork(w), "Forty folders stand on the shelf."), "", {"cost": T.money(Nation.paper_cost(w))}), "" if n.paper <= 0.5 else "Everything is written down already.")], 12))
	page.add_child(Screens.two(Ui.section("What is law", laws if laws else [Ui.soft("No special laws at the moment. That can change.")]), _parties(w, n), 1.15))
	if n.log:
		page.add_child(Ui.section("What happened", n.log.map(Screens.news_line)))
	return page

static func _bill(w: Dictionary, n: Dictionary) -> Control:
	var x: Dictionary = Nation.LAWS[n.bill.law]
	var p := Nation.passes(w)
	var why := "" if int(n.bill.tries) < 4 else "They have heard enough from you."
	var cost := T.money(Nation.lobby_cost(w))
	return Ui.section("In parliament: {law}" if not n.bill.end else "In parliament: the end of {law}", [Ui.para(x.text, {}, 15),
		Ui.row([Ui.grow(Ui.meter("Debate", T.t("{n} days left", {"n": maxi(0, int(n.bill.until) - int(w.day))}), 1.0 - (int(n.bill.until) - int(w.day)) / float(Nation.DEBATE), Ui.SERIES[1])), Ui.grow(Ui.meter("It would pass today", T.pct(p), p, Ui.AMBER))], 20),
		Ui.row([Ui.disabled(Ui.button("Argue for it ({cost})", func(): Game.act(Nation.lobby(w, true), "Somebody listened."), "", {"cost": cost}), why), Ui.disabled(Ui.button("Argue against it ({cost})", func(): Game.act(Nation.lobby(w, false), "Somebody listened."), "", {"cost": cost}), why), Ui.soft("Each talk moves less than the one before, and newspapers count them.", {}, 13)], 10)], {"law": "=" + x.name})

static func _project(app: App, w: Dictionary, n: Dictionary) -> Control:
	var p: Dictionary = n.project
	var f: Dictionary = app.ui_state.get_or_add("state_bid", {"ask": 100.0})
	var checks := Nation.project_fits(w).map(func(x): return Ui.row([Ui.chip("Yes" if x[1] else "Not yet", Ui.GOOD if x[1] else Ui.AMBER), Ui.text(x[0], x[2], 14)], 8))
	var c := Nation.project_chance(w, f.ask / 100.0)
	var right := []
	if p.ask > 0.0:
		right = [Ui.para("Our offer is with them. They decide on {date}.", {"date": T.day(int(p.until))})]
	else:
		right = [Ui.field("Our price, against what is planned (%)", Ui.number(f.ask, 50, 130, 2, func(v): f.ask = v; app.redraw())), Ui.meter("Our chance", T.pct(c), c, Ui.score_color(c * 130.0)), Ui.disabled(Ui.button("Make an offer of {sum}", func(): Game.act(Nation.bid(w, f.ask / 100.0), "The offer is made."), "main", {"sum": T.money(p.value * f.ask / 100.0)}), "" if c > 0.0 else "We don't have what they ask for.")]
	return Ui.section("The government builds: {name}", [Ui.row([Ui.grow(Ui.col([Ui.para("{sum} are planned. {k} other companies want it too. Offers are possible until {date}.", {"sum": T.money(p.value), "k": int(p.others), "date": T.day(int(p.until))}, 15)] + checks, 8)), Ui.grow(Ui.col(right, 10))], 22)], {"name": "=" + Nation.PROJECTS[p.kind].name})

static func _parties(w: Dictionary, n: Dictionary) -> Control:
	var parts := []
	var rows := []
	for k in Nation.PARTIES:
		var p: Dictionary = Nation.PARTIES[k]
		parts.append([Color(p.color), n.polls[k]])
		rows.append(Ui.row([Ui.grow(Ui.col([Ui.meter(p.name, T.pct(n.polls[k]), n.polls[k] / 0.5, Color(p.color)), Ui.soft(p.text, {}, 12)], 2)), Ui.disabled(Ui.button("Give {cost}", func(): app_confirm(w, k), "", {"cost": T.money(Nation.gift_cost(w))}), "" if int(n.vote) - int(w.day) <= 365 else "The election is too far away.")], 12))
	return Ui.section("What people would vote today", [SeatsView.of(parts)] + rows + [Ui.soft("In the year before an election parties take money. The one you helped remembers it, and so do newspapers.", {}, 13)])

static func app_confirm(w: Dictionary, party: String) -> void:
	Game.act(Nation.give(w, party), "They thank you.")
