class_name Treaty
extends RefCounted
## Patents, courts and agreements with rivals.

static func pacts(app: App, w: Dictionary) -> Control:
	var o := Pacts.of(w)
	var page := Ui.col([Screens.head("Patents and alliances", "An idea can be protected, sold or given away. And not every rival has to be an enemy."), Exchange.tabs(app, "pacts", Exchange.OTHERS),
		Ui.figures([["Patents", str(o.mine.filter(func(p): return p.granted).size()), T.t("{n} being examined", {"n": o.mine.filter(func(p): return not p.granted).size()})], ["Licences bring", T.money(Pacts.month(w)), T.t("a month")], ["We pay for ideas of others", T.money(Pacts.dues(w)), T.t("a month")], ["In court", str(o.suits.size()), ""], ["Agreements", str(o.deals.size()), T.t("with rivals")]])], 16)
	if int(w.co.stage) < 1:
		page.add_child(Ui.panel([Ui.soft("That opens at a later company stage.")]))
		return page
	for s in o.suits:
		page.add_child(_suit(w, s))
	var mine := []
	for p in o.mine:
		var name: String = C.TOPICS[p.topic].name
		if not p.granted:
			mine.append(Ui.row([Ui.grow(Ui.strong(name, {}, 14)), Ui.grow(Ui.meter("Being examined", T.t("{n} days left", {"n": maxi(0, int(p.ready) - int(w.day))}), 1.0 - (int(p.ready) - int(w.day)) / float(Pacts.TEST_DAYS), Ui.AMBER))], 12))
		else:
			mine.append(Ui.row([Ui.grow(Ui.col([Ui.strong(name, {}, 14), Ui.soft("Until {date}", {"date": T.day(int(p.until))}, 12)], 0)), Ui.grow(Ui.pick(Screens.names(Pacts.USES), p.use, func(k): Game.act(Pacts.set_use(w, p.topic, k)))), Ui.text(T.money(Pacts.licence(w, p)), {}, 14, Ui.GOOD if p.use == "sell" else Ui.SOFT)], 12))
	var able := Pacts.able(w)
	if able:
		mine.append(Ui.rule())
		mine.append(Ui.soft("New ideas that can still be protected", {}, 13))
		for t in able:
			mine.append(Ui.row([Ui.grow(Ui.text(C.TOPICS[t].name, {}, 14)), Ui.soft("{n} chance", {"n": T.pct(Pacts.chance(w, t))}, 13), Ui.button("Apply ({cost})", func(): Game.act(Pacts.file(w, t), "The office examines it."), "", {"cost": T.money(Pacts.file_cost(w, t))})], 10))
	if mine.is_empty():
		mine.append(Ui.soft("When your laboratory finishes a topic, you can protect it here for {n} years.", {"n": Pacts.YEARS}))
	var theirs := []
	for p in o.theirs:
		theirs.append(Ui.row([Ui.grow(Ui.col([Ui.strong(C.TOPICS[p.topic].name, {}, 14), Ui.soft("{rival}, until {date}", {"rival": Rivals.info(p.rival).get("name", ""), "date": T.day(int(p.until))}, 12)], 0)), Ui.check("We pay for it", p.paid, func(on): Game.act(Pacts.pay_for(w, p.topic, on))) if w.rnd.done.has(p.topic) else Ui.soft("We don't use it", {}, 13)], 12))
	page.add_child(Screens.two(Ui.section("Our inventions", mine), Ui.section("Ideas of others", (theirs if theirs else [Ui.soft("Nobody has protected anything you need.")]) + [Ui.soft("Whoever uses a protected idea without paying may be sued.", {}, 13)]), 1.25))
	# rivals
	var rows := []
	for r in w.rivals:
		if not r.alive:
			continue
		var now: Array = o.deals.filter(func(d): return d.rival == r.id)
		var f: Dictionary = app.ui_state.get_or_add("deal_" + r.id, {"kind": "peace"})
		var chips := now.map(func(d): return Ui.row([Ui.chip(T.t("{deal}, until {date}", {"deal": "=" + Pacts.DEALS[d.kind].name, "date": T.day(int(d.until))}), Ui.GOOD), Ui.button("Leave it", func(): app.confirm("Leave this agreement?", "They will remember it, and so will others.", "Leave it", func(): Game.act(Pacts.leave(w, r.id, d.kind))), "link")], 4))
		rows.append(Ui.col([Ui.row([Ui.mark((C.RIVALS + C.GIANTS + C.SPINOFFS).find(Rivals.info(r.id)) % 6, Color(Rivals.info(r.id).color), 28), Ui.grow(Ui.strong(r.name)), Ui.grow(Ui.meter("Trust", T.dec(Pacts.trust(w, r.id), 0), Pacts.trust(w, r.id) / 100.0, Ui.score_color(Pacts.trust(w, r.id)))),
			Ui.grow(Ui.pick(Screens.names(Pacts.DEALS), f.kind, func(k): f.kind = k; app.redraw())), Ui.button("Ask them ({n})", func(): Game.act(Pacts.ask(w, r.id, f.kind), "They agreed."), "", {"n": T.pct(Pacts.agree_chance(w, r.id, f.kind))})], 12)] + ([Ui.flow(chips, 8)] if chips else []), 6))
	page.add_child(Ui.section("Agreements with rivals", Pacts.DEALS.values().map(func(d): return Ui.soft("{name}: {text}", {"name": "=" + d.name, "text": "=" + d.text}, 13)) + [Ui.rule()] + rows))
	if o.log:
		page.add_child(Ui.section("What happened", o.log.map(Screens.news_line)))
	return page

static func _suit(w: Dictionary, s: Dictionary) -> Control:
	var id := int(s.id)
	var vars := {"rival": Rivals.info(s.rival).get("name", ""), "topic": "=" + C.TOPICS[s.topic].name}
	if s.state == "seen":
		return Ui.panel([Ui.row([Ui.grow(Ui.col([Ui.strong("{rival} uses our invention without asking: {topic}", vars, 16), Ui.soft("In court you could get {sum}. It takes months, and they won't forget it.", {"sum": T.money(s.sum)})], 2)), Ui.button("Go to court", func(): Game.act(Pacts.sue(w, id, true), "The lawyers begin."), "main"), Ui.button("Let it be", func(): Game.act(Pacts.sue(w, id, false)))], 12)])
	var lawyers := {}
	for k in Pacts.LAWYERS.size():
		lawyers[k] = Pacts.LAWYERS[k].name
	var cost := Pacts.settle_cost(s)
	return Ui.panel([Ui.row([Ui.grow(Ui.col([Ui.strong("In court with {rival}: {topic}" if s.kind == "ours" else "{rival} sues us: {topic}", vars, 16), Ui.soft("{sum} are at stake. The judge decides on {date}.", {"sum": T.money(s.sum), "date": T.day(int(s.until))}), Ui.meter("Our chance", T.pct(Pacts.win(w, s)), Pacts.win(w, s), Ui.score_color(Pacts.win(w, s) * 100.0))], 6), 1.6),
		Ui.grow(Ui.col([Ui.field("Who speaks for us", Ui.pick(lawyers, int(s.lawyers), func(k): Game.act(Pacts.set_lawyers(w, id, k))), T.t("{n} a month", {"n": T.money(s.sum * Pacts.LAWYERS[int(s.lawyers)].cost * 7.5)})), Ui.button("Agree before the judge does: pay {n}" if cost > 0.0 else "Agree before the judge does: get {n}", func(): Game.act(Pacts.agree(w, id), "Both sides signed."), "", {"n": T.money(absf(cost))})], 8))], 20)])
