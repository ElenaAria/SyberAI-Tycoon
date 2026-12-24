class_name Reunion
extends RefCounted
## Former colleagues: what became of them, and how to stay in touch.

static func former(app: App, w: Dictionary) -> Control:
	var list := Alumni.all(w).duplicate()
	list.sort_custom(func(a, b): return a.bond > b.bond)
	var firms := list.filter(func(a): return a.firm.get("state", "") in ["young", "rival"])
	var page := Ui.col([Screens.head("Former colleagues", "Whoever leaves isn't gone. Some found companies, some become rivals, and some come back and know more than before.",
		[Ui.disabled(Ui.button("Invite all of them for an evening ({cost})", func(): Game.act(Alumni.evening(w), "Old stories, and three new ones."), "", {"cost": T.money(Alumni.evening_cost(w))}), "There are too few of them for that." if list.size() < 3 else "")]),
		Ui.figures([["People who left", str(int(w.stats.get("left", 0)))], ["Still in touch", str(list.filter(func(a): return a.bond > 40.0).size()), T.t("of {n}", {"n": list.size()})], ["Companies of their own", str(firms.size())], ["Would like to come back", str(list.filter(func(a): return a.wants).size()), "", Ui.GOOD]])], 16)
	if firms:
		page.add_child(Ui.section("Companies of their own", firms.map(func(a): return _firm(app, w, a))))
	var rest := list.filter(func(a): return not a in firms)
	page.add_child(Screens.listed("The others", rest.map(func(a): return _one(app, w, a)), "Nobody has left yet."))
	return page

static func _who(w: Dictionary, a: Dictionary) -> Control:
	return Ui.row([Ui.face(int(a.look), 44.0), Ui.col([Ui.strong(a.name, {}, 15), Ui.soft("{role}, left on {date}", {"role": "=" + C.ROLES[a.role].name, "date": T.day(int(a.day))}, 13)], 0)], 12)

static func _bond(a: Dictionary) -> Control:
	return Ui.meter("How they think of us", T.dec(a.bond, 0), a.bond / 100.0, Ui.score_color(a.bond))

static func _call(w: Dictionary, a: Dictionary) -> Button:
	var wait: int = Alumni.CALL_WAIT - (int(w.day) - int(a.called))
	return Ui.disabled(Ui.button("Call", func(): Game.act(Alumni.call_up(w, int(a.id)), "A good conversation. It took an hour.")), "You talked not long ago." if wait > 0 else "")

static func _one(app: App, w: Dictionary, a: Dictionary) -> Control:
	var now: String = {"job": T.t("Works for {who}", {"who": a.where}) if a.where != "" else T.t("Works somewhere else"), "travel": T.t("Travels"), "study": T.t("Studies again"), "firm": T.t("Had a company of their own")}[a.plan]
	if a.firm.get("state", "") == "closed":
		now = T.t("Had to close {firm}", {"firm": a.firm.name})
	if a.wants:
		now = T.t("Would like to come back")
	return Ui.row([Ui.grow(_who(w, a), 1.5), Ui.grow(Ui.text(now, {}, 14, Ui.GOOD if a.wants else Ui.INK)), Ui.grow(_bond(a)), _call(w, a),
		Ui.button("Ask them back ({pay} a month, {n})", func(): Game.act(Alumni.ask_back(w, int(a.id)), "Welcome back!"), "main" if a.wants else "", {"pay": T.money(Alumni.pay(a)), "n": T.pct(Alumni.back_chance(w, a))})], 14)

static func _firm(app: App, w: Dictionary, a: Dictionary) -> Control:
	var f: Dictionary = a.firm
	var acts := [_call(w, a)]
	if f.state == "rival":
		acts.append(Ui.button("Look at the company", func(): app.go("rival", f.slot)))
	else:
		if f.share > 0.0:
			acts.append(Ui.chip("{n} of it is ours", Ui.GOOD, {"n": T.pct(f.share)}))
		else:
			acts.append(Ui.button("Buy {n} of it ({cost})", func(): Game.act(Alumni.invest(w, int(a.id)), "You believe in them. They noticed."), "", {"n": T.pct(Alumni.PART), "cost": T.money(Alumni.stake_cost(a))}))
		acts.append(Ui.button("Buy all of it ({cost})", func(): app.confirm("Buy this company?", "{name} comes back, with the people of {firm}.", "Buy it", func(): Game.act(Alumni.buy(w, int(a.id)), "Welcome back!"), {"name": a.name, "firm": f.name}), "", {"cost": T.money(Alumni.firm_price(a))}))
	return Ui.col([Ui.row([Ui.grow(_who(w, a), 1.4), Ui.grow(Ui.col([Ui.strong(f.name, {}, 15), Ui.soft("A rival of ours now" if f.state == "rival" else "Worth about {n}", {"n": T.money(f.worth)}, 13)], 0)), Ui.grow(_bond(a))], 14), Ui.flow(acts, 8), Ui.rule()], 8)
