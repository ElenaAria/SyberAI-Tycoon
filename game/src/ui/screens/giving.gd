class_name Giving
extends RefCounted
## What the company does for others: models for everybody, the museum and the foundation.

static func commons(app: App, w: Dictionary) -> Control:
	var c := Commons.of(w)
	var page := Ui.col([Screens.head("Open source", "A model that belongs to everybody can't be sold twice, and can't be taken back. Strangers improve it, talents ask for work, and the rivals read along."),
		Ui.figures([["Models given away", str(c.given.size())], ["Stars", T.num(Commons.stars(w)), T.t("from people all over the world")], ["Our research", "+" + T.pct(Commons.help(w), 1), "", Ui.GOOD], ["More applicants", "+" + T.pct(Commons.pull(w)), "", Ui.GOOD]])])
	var able := {}
	for m in w.models:
		if not m.retired and Commons.find(w, int(m.id)).is_empty():
			able[int(m.id)] = "%s %s (%d)" % [m.name, m.version, roundi(m.capability)]
	var form := []
	if able.is_empty():
		form.append(Ui.soft("There is no model you could give away."))
	else:
		var top: int = able.keys()[0]
		for k in able:
			if Rnd.model(w, k).capability > Rnd.model(w, top).capability:
				top = k
		var f: Dictionary = app.draft("give", {"model": top, "licence": "people"})
		if not able.has(f.model):
			f.model = top
		var m := Rnd.model(w, f.model)
		var l: Dictionary = Commons.LICENCES[f.licence]
		var x := Commons.worth(w, m)
		var why := Commons.why_not(w, f.model)
		var sold: Array = Products.live(w).filter(func(p): return int(p.model) == int(f.model))
		form = [Chooser.field(app, w, "Model", int(f.model), {"list": able.keys().map(func(k): return Rnd.model(w, k)), "rate": func(x_): return Commons.worth(w, x_) * 100.0, "says": "The points say how interesting a model is to the world. Old ones impress nobody.", "title": "Which model do you give away?"}, func(k): f.model = k; app.redraw()),
			Ui.field("Who may use it", Ui.pick(Screens.names(Commons.LICENCES), f.licence, func(k): f.licence = k; app.redraw()), l.text),
			Ui.meter("How interesting it is to the world", T.pct(x), x, Ui.score_color(x * 100.0)),
			Ui.meter("What the rivals learn from it", T.pct(l.teach * x), l.teach * x, Ui.score_color(100.0 - l.teach * x * 100.0)),
			Ui.meter("Danger that somebody misuses it", T.pct(l.misuse), l.misuse, Ui.score_color(100.0 - l.misuse * 100.0))]
		if sold:
			form.append(Ui.para("{list} runs on this very model. Some customers would rather run it at home.", {"list": ", ".join(sold.map(func(p): return p.name))}, 14, Ui.AMBER))
		form.append(Ui.row([Ui.disabled(Ui.button("Give it to everybody", func(): app.confirm("Give {name} away?", "Once it is out there, nobody can take it back.", "Give it away", func():
				if Game.act(Commons.give(w, f.model, f.licence), "It belongs to everybody now."): app.forget("give"), {"name": m.name}), "main"), why), Ui.grow(Ui.soft(why, {}, 13)) if why != "" else Ui.gap(0)], 12))
	var rows: Array = c.given.map(func(g): return [Ui.col([Ui.strong("%s %s" % [g.name, g.version], {}, 14), Ui.soft(Commons.LICENCES[g.licence].name, {}, 12)], 0), T.day(int(g.day)), T.num(g.stars), T.num(g.users), Ui.chip("Misused", Ui.BAD) if int(g.misused) > 0 else ""])
	page.add_child(Screens.two(Ui.section("Give a model away", form), Ui.col([Ui.section("Out in the world", [Ui.table([["Model", 2.0], ["Since", 1.2], ["Stars", 0.9, true], ["People who use it", 1.1, true], ["", 0.8]], rows, "Nothing yet. The best moment is while a model still impresses people.")]),
		Ui.section("What came back", c.gifts.slice(0, 6).map(func(g): return Ui.col([Ui.para(g.text, g.vars, 14), Ui.soft(T.day(int(g.day)), {}, 12)], 1)) if c.gifts else [Ui.soft("Strangers will repair things, translate and explain. It takes a few months.")])], 16), 1.0))
	return page

# ---------- the museum ----------

static func museum(app: App, w: Dictionary) -> Control:
	var m := Museum.of(w)
	var here := Museum.here(w)
	var build := func():
		app.ui_state["shelf"] = "show"
		app.visit(0)
		app.start_building()
	var page := Ui.col([Screens.head("Museum", "What stands here really happened in this company. People come to see it, and go home with a good opinion.", [Ui.button("Build and furnish", func():
		build.call()
		if w.campus.get("fx", {}).get("show_m2", 0.0) > 0.0: app.world.builder.choose("item", "m_model")
		else: app.world.builder.choose("print", "museum"))])])
	if not Museum.open(w):
		page.add_child(Ui.section("There is no museum yet", [Ui.para("It needs a room of the kind Museum with something to look at. A finished one is in the building menu, under Blueprints."), Ui.soft("That opens at a later company stage.") if int(w.co.stage) < 1 else Ui.button("Place a finished museum", func():
			build.call()
			app.world.builder.choose("print", "museum"), "main")]))
		return page
	page.add_child(Ui.figures([["Visitors last month", T.num(m.month)], ["Visitors so far", T.num(m.total)], ["Worth seeing", T.dec(Museum.score(w), 0), T.t("points")], ["Tickets sold for", T.money(m.earned)], ["Pride of the team", "+" + T.dec(Museum.pride(w)), T.t("morale")]]))
	var rows := []
	for k in Museum.THINGS:
		var n := int(here.get(k, 0))
		var why := Museum.missing(w, k)
		rows.append([Ui.col([Ui.strong(Build.ITEMS[k].name, {}, 14), Ui.soft(_fact(w, k) if n > 0 and why == "" else Build.ITEMS[k].text, {}, 13)], 0), Ui.chip("On show", Ui.GOOD) if n > 0 else (Ui.soft(why, {}, 13) if why != "" else Ui.chip("Not there yet", Ui.SOFT))])
	var fee := {}
	for p in Museum.PRICES:
		fee[p] = T.t("Free entry") if p == 0 else T.money(p)
	var guess := Museum.visitors(w)
	var side := [Ui.section("At the door", [Ui.field("Ticket", Ui.pick(fee, int(m.price), func(k): Game.act(Museum.set_price(w, k)))), Ui.soft("About {n} people a month would come at this price.", {"n": T.num(guess)}, 14),
		Ui.check("School classes in the morning, for nothing", m.school, func(on): Game.act(Museum.set_school(w, on))), Ui.soft("They are loud, and in twelve years they apply here. The city likes it, too.", {}, 13)])]
	if guess >= w.campus.fx.show_m2 * 33.9:
		side[0].get_child(0).add_child(Ui.para("The room is full. A larger one could welcome more people.", {}, 14, Ui.AMBER))
	if m.history.size() > 1:
		side.append(Ui.section("Visitors a month", [Chart.lines(Screens.one("Visitors", m.history.map(func(x): return x[1])), m.history.map(func(x): return T.month(int(x[0]))), T.num, 150.0)]))
	page.add_child(Screens.two(Ui.section("On show", [Ui.table([["", 3.0], ["", 1.2]], rows)]), Ui.col(side, 16), 1.5))
	return page

## The true story behind a piece.
static func _fact(w: Dictionary, kind: String) -> String:
	match kind:
		"m_first": return T.t("It stood in the garage when {company} was founded, on {date}.", {"company": w.co.name, "date": T.day(0)})
		"m_model":
			var first: Dictionary = w.models[0]
			var best := first
			for m in w.models:
				if m.capability > best.capability: best = m
			return T.t("{a} {av} from {date} could do {n} of 100. {b} {bv} can do {k}.", {"a": first.name, "av": first.version, "date": T.day(int(first.day)), "n": roundi(first.capability), "b": best.name, "bv": best.version, "k": roundi(best.capability)})
		"m_cups": return T.t("{n} achievements, and room for more.", {"n": w.awards.size()})
		"m_photos": return T.t("From the first day to today: {n} people work here now.", {"n": w.staff.size()})
		"m_robot": return T.t("{name}, the first one we built.", {"name": w.robots.made[0].name})
		"m_chip": return T.t("{name}, designed in our own laboratory.", {"name": w.chips.made[0].get("name", "")})
		"m_globe": return T.t("{n} points of light, one for each customer.", {"n": T.num(Products.customers(w))})
	return ""

# ---------- the foundation ----------

static func fund(app: App, w: Dictionary) -> Control:
	var f := Fund.of(w)
	var page := Ui.col([Screens.head("Foundation", "Money for things that don't earn anything. What gets finished stays, can be seen from our windows, and is remembered longer than a product.")])
	if not f.open:
		var d: Dictionary = app.draft("fund", {"name": T.t("{name} Foundation", {"name": w.co.name})})
		page.add_child(Ui.section("Found it", [Ui.field("Name", Ui.entry(d.name, func(s): d.name = s)), Ui.soft("It begins with {n}. After that you decide every month how much it gets.", {"n": T.money(10000.0 * w.cfg.costs)}),
			Ui.row([Ui.button("Found the foundation", func():
				if Game.act(Fund.found(w, d.name), "The foundation exists."): app.forget("fund"), "main")])]))
		page.add_child(Ui.section("What it could do", Fund.WORKS.keys().map(func(k): return Ui.row([Ui.grow(Ui.col([Ui.strong(Fund.WORKS[k].name, {}, 15), Ui.soft(Fund.WORKS[k].text, {}, 13)], 0)), Ui.text(T.money(Fund.cost(w, k)), {}, 14, Ui.SOFT)], 12))))
		return page
	var profit: float = w.fin.history[-1].profit if w.fin.history else 0.0
	page.add_child(Ui.figures([["Given so far", T.money(f.given)], ["Finished works", str(f.done.size())], ["A month", T.money(f.gift), T.t("{n} of last month's result", {"n": T.pct(f.gift / profit)}) if profit > 0.0 else ""], ["Our research", "+" + T.pct(Fund.minds(w), 1)], ["More applicants", "+" + T.pct(Fund.applicants(w))]]))
	var works := []
	for k in Fund.WORKS:
		var cost := Fund.cost(w, k)
		var have: float = f.pot.get(k, 0.0)
		var n := Fund.count(w, k)
		var on: bool = f.aim == k
		var head := Ui.row([Ui.grow(Ui.col([Ui.strong(Fund.WORKS[k].name, {}, 15), Ui.soft(Fund.WORKS[k].text, {}, 13)], 0)), Ui.chip("Built: {n}", Ui.GOOD, {"n": n}) if n > 0 else Ui.gap(0), Ui.chip("The money goes here", Ui.ACCENT) if on else Ui.button("Choose", func(): Game.act(Fund.set_aim(w, k)))], 12)
		works.append(Ui.col([head, Ui.meter("Collected", "%s / %s" % [T.money(have), T.money(cost)], have / cost, Ui.ACCENT if on else Ui.SOFT)], 6))
		works.append(Ui.rule())
	works.pop_back()
	var g: Dictionary = app.draft("gift", {"once": Data._round(maxf(10000.0, w.fin.cash * 0.01))})
	var side := [Ui.section("Money", [Ui.field("Every month", Ui.number(f.gift, 0, 1e10, Data._round(maxf(1000.0, maxf(f.gift, Products.mrr(w) * 0.02) * 0.25)), func(v): Game.act(Fund.set_gift(w, v))), "The company comes first: when cash is short, the foundation waits."),
		Ui.field("Once", Ui.number(g.once, 0, 1e11, Data._round(maxf(1000.0, g.once * 0.25)), func(v): g.once = v)), Ui.row([Ui.button("Donate", func():
			if Game.act(Fund.donate(w, g.once), "Thank you."): app.forget("gift"), "main")])])]
	if f.done:
		var log_ := []
		for x in f.done.slice(-6):
			log_.push_front(Ui.row([Ui.grow(Ui.text(Fund.WORKS[x.kind].name, {}, 14)), Ui.text(T.day(int(x.day)), {}, 13, Ui.SOFT)], 8))
		side.append(Ui.section("Finished", log_ + [Ui.button("Look at it from outside", func(): app.visit(0), "link")]))
	page.add_child(Screens.two(Ui.section("What the money becomes", works), Ui.col(side, 16), 1.6))
	return page
