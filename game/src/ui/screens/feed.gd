class_name Feed
extends RefCounted
## What people write about the company, and what it writes back.

const ENDS := {"great": ["Everybody shares it", "good"], "good": ["Well received", "good"], "flat": ["Nobody noticed", "soft"], "storm": ["A storm of anger", "bad"]}

static func social(app: App, w: Dictionary) -> Control:
	var s := Social.of(w)
	var pull := Social.pull(w) - 1.0
	var v := Social.voice(w)
	var page := Ui.col([Screens.head("What people say", "They write about you whether you answer or not. An answer that fits makes friends. One that doesn't is read by many more."),
		Ui.figures([["Followers", T.num(s.followers)], ["Mood", T.dec(s.mood, 0), T.t("of 100"), Ui.score_color(s.mood)], ["Effect on new customers", ("+" if pull >= 0.0 else "−") + T.pct(absf(pull), 1), "", Ui.GOOD if pull >= 0.0 else Ui.BAD], ["Writes for us", v.who.get("name", w.co.founder) if v.who else "", T.t("skill {n}", {"n": T.dec(v.skill, 0)})]])], 16)
	if Social.crowd() <= 0.0:
		page.add_child(Ui.para("In this year people still write letters to the editor. That will change in {year}.", {"year": 2004}))
		return page
	var posts := []
	for p in s.posts.slice(0, 14):
		posts.append(_post(app, w, p))
	var own := []
	for k in Social.OWN:
		var why := Social.why_not(w, k)
		var b := Ui.disabled(Ui.button(Social.OWN[k].name, func(): Game.act(Social.send(w, k), "It is out there now.")), why)
		b.custom_minimum_size.x = 210
		own.append(Ui.row([b, Ui.grow(Ui.soft(Social.OWN[k].text, {}, 13))], 10))
	var side := [Ui.section("Write something ourselves", own), Ui.section("Answers", [Ui.check("Marketing and support answer by themselves", s.auto, func(on): Game.act(Social.set_auto(w, on))), Ui.soft("They do their best, and are rarely very wrong or very good. You can still answer what you like first.", {}, 13)])]
	if s.history.size() > 1:
		side.append(Ui.section("Followers over time", [Chart.lines([{"name": "Followers", "color": Ui.SERIES[0], "points": s.history.map(func(x): return x[1])}], s.history.map(func(x): return T.day(int(x[0]))), T.short, 150.0)]))
	page.add_child(Screens.two(Screens.listed("Posts", posts, "Nobody writes about you yet. Sell something first."), Ui.col(side, 16), 1.35))
	return page

static func _post(app: App, w: Dictionary, p: Dictionary) -> Control:
	var mine: bool = p.own != ""
	var tone: int = 0 if mine else int(Social.KINDS[p.kind].tone)
	var head := Ui.row([Ui.mark(int(w.co.mark), Color(w.co.color), 34) if mine else Ui.face(int(p.look), 34.0), Ui.grow(Ui.col([Ui.strong(p.who, {}, 14), Ui.soft("{date}, liked by {n}", {"date": T.day(int(p.day)), "n": T.num(p.likes)}, 12)], 0))], 10)
	if not mine:
		head.add_child(Ui.chip(["Critical", "Curious", "Friendly"][tone + 1], [Ui.BAD, Ui.SOFT, Ui.GOOD][tone + 1]))
	var out := [head, Ui.para(p.text, p.vars, 15)]
	if p.answer != "":
		out.append(Ui.panel([Ui.row([Ui.grow(Ui.col([Ui.soft("{name} answers", {"name": p.by}, 12), Ui.para(p.line, {}, 14)], 2)), _end(p)], 10)], 9, 4, Ui.RAISED))
	elif mine:
		out.append(Ui.row([_end(p)], 0))
	elif Social.open(w, p):
		out.append(Ui.flow(Social.ANSWERS.keys().map(func(k): return Ui.button(Social.ANSWERS[k].name, func(): Game.act(Social.answer(w, int(p.id), k)))), 6))
	else:
		out.append(Ui.soft("Nobody answered.", {}, 12))
	out.append(Ui.rule())
	return Ui.col(out, 8)

static func _end(p: Dictionary) -> Control:
	var e: Array = ENDS.get(p.end, ENDS.flat)
	return Ui.chip(e[0], {"good": Ui.GOOD, "soft": Ui.SOFT, "bad": Ui.BAD}[e[1]])
