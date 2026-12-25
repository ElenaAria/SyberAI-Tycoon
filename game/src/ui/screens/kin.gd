class_name Kin
extends RefCounted
## Two pages: the daughter companies, and what can be done against the
## moods of the earth and the rivers.

static func daughters(app: App, w: Dictionary) -> Control:
	var o := Daughters.of(w)
	var most := Daughters.most(w)
	var page := Ui.col([Screens.head("Daughter companies", "Companies of your own with a director, a purse and ideas of their own. You give money and a direction. The rest is trust."),
		Ui.figures([["Companies", "%d / %d" % [o.list.size(), most]], ["Worth together", T.money(Daughters.worth(w)), T.t("counts for the value of your company")], ["You gave them", T.money(o.given)], ["You got from them", T.money(o.paid), T.t("licences, profit and sales")]])], 16)
	if most == 0:
		page.add_child(Ui.section("Not yet", [Ui.para("First your own company has to stand firmly. Daughters come at the stage \"{stage}\".", {"stage": "=" + C.STAGES[Daughters.STAGE].name})]))
		return page
	for d in o.list:
		page.add_child(_card(app, w, d))
	if o.list.size() < most:
		page.add_child(_found(app, w))
	if o.past:
		page.add_child(Ui.section("Those that are gone", o.past.map(func(p): return Ui.row([Ui.grow(Ui.text(p.name, {}, 14)), Ui.soft(Daughters.KINDS[p.kind].name, {}, 13), Ui.soft("{a} to {b}", {"a": T.month(int(p.from)), "b": T.month(int(p.to))}, 13), Ui.chip({"sold": "Was sold", "closed": "Closed", "broke": "Broke"}[p.how], Ui.GOOD if p.how == "sold" else Ui.BAD)], 12))))
	return page

static func _card(app: App, w: Dictionary, d: Dictionary) -> Control:
	var k: Dictionary = Daughters.KINDS[d.kind]
	var id := int(d.id)
	var tint := Color(k.color)
	var gain: float = d.sales - d.cost
	var h: Array = d.history
	var head := Ui.row([Icons.badge(k.icon, tint, 46.0), Ui.grow(Ui.col([Ui.title(d.name), Ui.soft("{kind}, founded in {date}", {"kind": "=" + k.name, "date": T.month(int(d.founded))}, 13)], 0)),
		Ui.button("Sell for {sum}", func(): app.confirm("Sell {name}?", "You get {sum}. The name, the people and the plants go with it.", "Sell", func(): Game.act(Daughters.sell(w, id), "Sold."), {"name": d.name, "sum": T.money(Daughters.value(d) * 0.94)}), "", {"sum": T.money(Daughters.value(d) * 0.94)}),
		Ui.button("Close it", func(): app.confirm("Close {name}?", "The people go home, and a part of the money comes back to you.", "Close it", func(): Game.act(Daughters.close(w, id), "Closed."), {"name": d.name}), "danger")], 12)
	var rows := [head]
	if d.ask:
		var ask := Ui.panel([Ui.row([Ui.face(int(d.boss.look), 40.0), Ui.grow(Ui.col([Ui.para("\"{idea}\"", {"idea": "=" + d.ask.text}, 15), Ui.soft("{name} asks for {sum}. Whether it works, nobody knows.", {"name": d.boss.name, "sum": T.money(d.ask.cost)}, 13)], 2)),
			Ui.button("Yes, try it", func(): Game.act(Daughters.answer(w, id, true), "The door closes, and you hear cheering."), "main"), Ui.button("No", func(): Game.act(Daughters.answer(w, id, false), "Understood."))], 12)], 12, 6, Color("2b2118"))
		rows.append(ask)
	if int(d.red) > 0:
		rows.append(Ui.para("It has no money left. In {n} months it closes.", {"n": 5 - int(d.red)}, 14, Ui.BAD))
	rows.append(Ui.figures([["Sales a month", T.money(d.sales)], ["Left over", ("+" if gain >= 0.0 else "–") + T.money(absf(gain)), T.t("a month"), Ui.GOOD if gain >= 0.0 else Ui.BAD], ["In its purse", T.money(d.cash), "", Ui.INK if d.cash >= 0.0 else Ui.BAD], ["Licences for us", T.money(d.fee), T.t("a month")], ["Our models help", T.pct(Daughters.fit(w, d)), T.t("against the best in the world")]]))
	var help := roundf(maxf(d.peak * 0.8, d.cost * 3.0) / 1000.0) * 1000.0
	var boss := Ui.col([Ui.row([Ui.face(int(d.boss.look), 44.0), Ui.col([Ui.strong(d.boss.name, {}, 15), Ui.soft("{trait}, skill {n}", {"trait": "=" + Daughters.TRAITS[d.boss.trait].name, "n": T.dec(d.boss.skill, 0)}, 13)], 0)], 10), Ui.meter("Mood", T.dec(d.mood, 0), d.mood / 100.0, Ui.score_color(d.mood)),
		Ui.field("Direction", Ui.pick(Screens.names(Daughters.GOALS), d.goal, func(g): Game.act(Daughters.set_goal(w, id, g))), Daughters.GOALS[d.goal].text),
		Ui.flow([Ui.button("Give it {sum}", func(): Game.act(Daughters.help(w, id, help), "The money is on its way."), "", {"sum": T.money(help)}), Ui.disabled(Ui.button("Take half of its purse", func(): Game.act(Daughters.share(w, id), "It is in your account.")), "" if d.cash >= d.cost * 2.0 else "It needs what it has for itself."),
			Ui.button("Look for a new director", func(): _change(app, w, id), "link")], 8)], 9)
	var right: Control
	if h.size() >= 3:
		right = Ui.col([Ui.strong("Sales a month", {}, 14), Chart.lines(Screens.one("Sales a month", h.map(func(x): return x[0]), tint), range(h.size()).map(func(i): return T.month(int(w.day) - (h.size() - 1 - i) * 30)), func(v): return T.money(v), 130.0)], 4)
	else:
		right = Ui.col([Ui.soft("The first figures come after three months.", {}, 13)])
	if d.work:
		right.add_child(Ui.soft("They are trying it out: {idea}", {"idea": "=" + d.work.text}, 13))
	for l in d.log.slice(0, 3):
		right.add_child(Ui.row([Ui.soft(T.day(int(l.day)), {}, 12), Ui.grow(Ui.para(l.text, l.vars, 13, Ui.SOFT))], 10))
	rows.append(Ui.row([Ui.grow(boss), Ui.grow(right, 1.2)], 22))
	return Ui.panel(rows, 18, 12)

static func _change(app: App, w: Dictionary, id: int) -> void:
	app.dialog("A new director", func(a: App, b: VBoxContainer):
		var list := Daughters.bosses(w)
		for k in list.size():
			b.add_child(Ui.row([_boss(list[k]), Ui.button("Take over", func(): if Game.act(Daughters.new_boss(w, id, k), "The office gets new plants."): a.close_dialog(), "main")], 12))
		b.add_child(Ui.soft("Somebody new needs time, and the others need to get used to it.", {}, 13)), 560.0)

static func _boss(x: Dictionary) -> Control:
	var t: Dictionary = Daughters.TRAITS[x["trait"]]
	return Ui.grow(Ui.row([Ui.face(int(x.look), 46.0), Ui.grow(Ui.col([Ui.strong(x.name, {}, 15), Ui.soft("{trait}: {text}", {"trait": "=" + t.name, "text": "=" + t.text}, 13), Ui.soft("Skill {n}", {"n": T.dec(x.skill, 0)}, 13)], 0))], 10))

static func _found(app: App, w: Dictionary) -> Control:
	var kinds := Daughters.open_kinds(w)
	var f: Dictionary = app.draft("daughter", {"kind": kinds[0], "name": "", "size": 1, "boss": 0})
	if not f.kind in kinds:
		f.kind = kinds[0]
	var cards := []
	for k in kinds:
		var x: Dictionary = Daughters.KINDS[k]
		var on: bool = f.kind == k
		var b := Button.new()
		b.custom_minimum_size = Vector2(128, 92)
		b.tooltip_text = T.t(x.text)
		for s in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(s, Ui.box(Ui.RAISED if s == "normal" else Ui.RAISED.lightened(0.07), 9, Ui.ACCENT if on else Ui.LINE, Vector2(8, 8), 2 if on else 1))
		b.draw.connect(func():
			Icons.draw(b, x.icon, Vector2(b.size.x / 2.0 - 15, 14), 30.0, Color(x.color).lightened(0.15))
			var n := T.t(x.name)
			var wide := Ui.bold.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
			b.draw_string(Ui.bold, Vector2(maxf(4.0, (b.size.x - wide) / 2.0), 72), n, HORIZONTAL_ALIGNMENT_LEFT, b.size.x - 8, 13, Ui.INK))
		b.pressed.connect(func(): f.kind = k; app.redraw())
		cards.append(b)
	var sizes := {}
	for i in Daughters.SIZES.size():
		sizes[i] = T.money(Daughters.capital(w, i))
	var list := Daughters.bosses(w)
	f.boss = clampi(int(f.boss), 0, list.size() - 1)
	var who := []
	for i in list.size():
		who.append(Ui.row([_boss(list[i]), Ui.button("Chosen" if i == int(f.boss) else "Choose", func(): f.boss = i; app.redraw(), "main" if i == int(f.boss) else "")], 12))
	var names: Array = Daughters.NAMES[f.kind]
	return Ui.section("A new company", [Ui.flow(cards, 8), Ui.para(Daughters.KINDS[f.kind].text, {}, 14), Ui.row([Ui.field("Name", Ui.entry(f.name, func(s): f.name = s, names[int(w.day) / 40 % names.size()])), Ui.field("The first money", Ui.pick(sizes, f.size, func(k): f.size = k; app.redraw()), "The more it begins with, the larger it can become.")], 18),
		Ui.strong("Who shall lead it?", {}, 15)] + who + [Ui.button("Found it for {sum}", func():
			if Game.act(Daughters.found(w, f.kind, f.name if f.name != "" else names[int(w.day) / 40 % names.size()], int(f.size), int(f.boss)), "Congratulations, it's a company."): app.forget("daughter"), "main", {"sum": T.money(Daughters.capital(w, int(f.size)))})])

# ---------- earthquakes and floods ----------

static func nature(app: App, w: Dictionary) -> Control:
	var o := Nature.of(w)
	var quake := Nature.risk(w, "quake")
	var flood := Nature.risk(w, "flood")
	var page := Ui.col([Screens.head("Earthquakes and floods", "You can't stop them. You can be ready, and that is a decision you make on a quiet day."),
		Ui.figures([["Earthquake", T.pct(quake, 1), T.t("a year, here in {region}", {"region": T.t(C.REGIONS[w.co.region].name)})], ["Flood", T.pct(flood, 1), T.t("a year")], ["Shaking that is held back", T.pct(1.0 - Nature.open_part(w, "quake")), "", Ui.score_color((1.0 - Nature.open_part(w, "quake")) * 100.0)],
			["Water that is held back", T.pct(1.0 - Nature.open_part(w, "flood")), "", Ui.score_color((1.0 - Nature.open_part(w, "flood")) * 100.0)], ["People know what to do", T.t("Yes") if Nature.drilled(w) else T.t("No"), T.t("after a drill, for two years"), Ui.GOOD if Nature.drilled(w) else Ui.BAD]])], 16)
	if o.warn:
		page.add_child(_warning(app, w, o))
	var steel: Control = Ui.button("Strengthen the building ({cost})", func(): Game.act(Nature.improve(w, "steel"), "The beams are in."), "main", {"cost": T.money(Nature.steel_cost(w))}) if int(o.steel) < 3 else Ui.chip("As strong as it can be", Ui.GOOD)
	var wall: Control = Ui.button("Build a wall and pumps ({cost})", func(): Game.act(Nature.improve(w, "wall"), "The pumps are running."), "main", {"cost": T.money(Nature.wall_cost(w))}) if int(o.wall) < 2 else Ui.chip("As safe as it can be", Ui.GOOD)
	var drill := Ui.disabled(Ui.button("Hold a drill ({cost})", func(): Game.act(Nature.drill(w), "Everybody was under a table."), "", {"cost": T.money(Nature.drill_cost(w))}), "Everybody still remembers the last one." if int(w.day) - int(o.drill) < 300 else "")
	var low := 0
	var high := 0
	for i in w.campus.items:
		if Ops.PIECES.has(i.kind):
			if int(i.floor) == 0: low += 1
			else: high += 1
	var ready := [Ui.meter("Steel in the building", "%d / 3" % int(o.steel), int(o.steel) / 3.0, Ui.SERIES[1]), Ui.soft("Beams and dampers take away most of the shaking.", {}, 13), steel, Ui.rule(),
		Ui.meter("Wall and pumps", "%d / 2" % int(o.wall), int(o.wall) / 2.0, Ui.SERIES[2]), Ui.soft("Water only reaches the ground floor. {a} machines stand there, and {b} higher up.", {"a": low, "b": high}, 13), wall]
	var calm := [drill, Ui.soft("People who have practised get hurt less, and stay calm.", {}, 13), Ui.rule(), Ui.check("Insurance against both", o.insured, func(on): Game.act(Nature.insure(w, on))), Ui.soft("Costs {sum} a month, and pays 85% of the repairs. The better the building, the cheaper it is.", {"sum": T.money(Nature.premium(w))}, 13)]
	page.add_child(Screens.two(Ui.section("The building", ready), Ui.section("The people, and the money", calm)))
	page.add_child(Ui.section("What this place has lived through", [Ui.table([["Date", 1.0], ["What", 1.2], ["Force", 0.7, true], ["Got through", 0.8, true], ["Machines", 0.8, true], ["People hurt", 0.8, true], ["Repairs", 1.0, true]],
		o.log.map(func(x): return [T.day(int(x.day)), "Earthquake" if x.kind == "quake" else "Flood", T.dec(x.force * 9.0, 1), T.pct(x.left / maxf(0.01, x.force)), str(int(x.machines)), str(int(x.hurt)), T.money(x.cost)]), "Nothing so far. May it stay like this.")]))
	return page

static func _warning(app: App, w: Dictionary, o: Dictionary) -> Control:
	return Ui.section("The river is rising", _choices(app, w, o))

static func _choices(app: App, w: Dictionary, o: Dictionary) -> Array:
	var days: int = int(o.warn.day) - int(w.day)
	if o.warn.get("how", "") != "":
		return [Ui.para("You decided: {what}. {n} days are left.", {"what": "=" + Nature.CHOICES[o.warn.how].name, "n": days}, 15)]
	var rows := [Ui.para("In {n} days the water will be here. What do we do?", {"n": days}, 16)]
	for k in Nature.CHOICES:
		var c: Dictionary = Nature.CHOICES[k]
		var cost := roundf(Crisis.unit(w) * c.cost / 100.0) * 100.0
		var b := Ui.button(T.t(c.name) + (" (%s)" % T.money(cost) if cost > 0.0 else ""), func():
			if Game.act(Nature.decide(w, k), "Everybody knows what to do."): app.close_dialog())
		b.custom_minimum_size.x = 300
		rows.append(Ui.row([b, Ui.grow(Ui.soft(c.text, {}, 13))], 12))
	return rows

## In front of everything else: the water is coming, or it has happened.
static func surprise(app: App, w: Dictionary) -> bool:
	var o: Dictionary = w.get("nature", {})
	if o.is_empty():
		return false
	if o.warn and int(o.warn.get("told", 0)) == 0:
		o.warn.told = 1
		app.dialog("The river is rising", func(_a: App, b: VBoxContainer): b.add_child(Ui.col(_choices(app, w, o) if o.warn else [], 12)), 700.0)
		return true
	if int(o.told) == 1 and o.log:
		if o.shake and int(o.shake.day) == int(w.day) and app.world.shaking() and app.screen == "campus":
			return true # first it has to stop
		o.told = 0
		var x: Dictionary = o.log[0]
		app.dialog("The earth shook" if x.kind == "quake" else "The water is here", func(a: App, b: VBoxContainer):
			b.add_child(Ui.para("For twelve seconds, everything moved. Now it is quiet." if x.kind == "quake" else "It came in the night, brown and without a sound.", {}, 16))
			b.add_child(Ui.figures([["Machines down", str(int(x.machines))], ["Services down", str(int(x.down))], ["People hurt", str(int(x.hurt)), T.t("they get well again")], ["Repairs", T.money(x.cost)]]))
			b.add_child(Ui.para("The building held almost everything back. It was money well spent." if x.left < 0.12 else "The insurance pays {sum} of it in a few weeks." if x.back > 0.0 else "Nobody pays for that but you. A stronger building and an insurance would help next time.", {"sum": T.money(x.back)}, 14, Ui.GOOD if x.left < 0.12 else Ui.INK))
			b.add_child(Ui.row([Ui.button("Look at the machines", func(): a.close_dialog(); a.go("ops"), "main") if int(x.machines) > 0 else Ui.button("Go on", a.close_dialog, "main"), Ui.button("Be ready next time", func(): a.close_dialog(); a.go("nature"))], 10)), 680.0)
		return true
	return false
