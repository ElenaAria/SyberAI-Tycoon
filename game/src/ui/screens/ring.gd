class_name Ring
extends RefCounted
## The arena: the next cup, our model in it, and cups of the past.

static func arena(app: App, w: Dictionary) -> Control:
	var o := Arena.of(w)
	var cup: Dictionary = Arena.CUPS[int(o.cup) % Arena.CUPS.size()]
	var page := Ui.col([Screens.head("The arena", "Eight models, five questions a match, and everybody watches. Winning makes you known; losing in the first round does too."),
		Ui.figures([["The next cup", T.t(cup.name), T.t("in {n} days", {"n": maxi(0, int(o.next) - int(w.day))})], ["Taking part costs", T.money(Arena.fee(w)), ""], ["The winner gets", T.money(Arena.prize(w)), ""], ["Cups won", str(int(o.won)), ""]])], 16)
	var able: Array = w.models.filter(func(m): return not m.retired)
	var body := []
	if able.is_empty():
		body.append(Ui.soft("You need a model of your own first."))
	else:
		able.sort_custom(func(a, b): return Arena._strength({"skills": a.skills}, cup.dims) > Arena._strength({"skills": b.skills}, cup.dims))
		var f: Dictionary = app.ui_state.get_or_add("arena", {"model": int(able[0].id)})
		var names := {}
		for m in able.slice(0, 10):
			names[int(m.id)] = "%s (%d)" % [Models.full_name(m), roundi(Arena._strength({"skills": m.skills}, cup.dims) / cup.dims.size())]
		if not names.has(int(f.model)):
			f.model = names.keys()[0]
		var inside := int(o.model) != 0
		body = [Ui.field("Our model", Ui.pick(names, int(o.model) if inside else int(f.model), func(k):
				f.model = k
				if inside: Game.act(Arena.enter(w, k))
				app.redraw()), "How good it is at the questions of this cup stands behind its name."),
			Ui.field("How it plays", Ui.pick(Screens.names(Arena.STYLES), o.style, func(k): Game.act(Arena.set_style(w, k))), Arena.STYLES[o.style].text)]
		if inside:
			body.append(Ui.row([Ui.chip("We take part", Ui.GOOD), Ui.button("Stay away after all", func(): Game.act(Arena.leave(w)), "link")], 10))
		else:
			body.append(Ui.button("Take part ({cost})", func(): Game.act(Arena.enter(w, int(f.model)), "The invitation is accepted."), "main", {"cost": T.money(Arena.fee(w))}))
	var asks := [Ui.soft("Five questions, in this order:", {}, 13)]
	for d in cup.dims:
		var top := 0.0
		var who := ""
		for r in w.rivals:
			if r.alive and r.models and r.models[-1].skills.get(d, 0.0) > top:
				top = r.models[-1].skills[d]
				who = r.name
		var mine: Dictionary = Rnd.model(w, int(o.model)) if int(o.model) else (able[0] if able else {})
		asks.append(Ui.meter(Ai.DIMS[d], T.t("{a}, best rival {b} ({who})", {"a": roundi(mine.skills[d]) if mine else 0, "b": roundi(top), "who": who}), (mine.skills[d] if mine else 0.0) / maxf(1.0, maxf(top, mine.skills[d] if mine else 0.0)), Ui.ACCENT))
	page.add_child(Screens.two(Ui.section("Taking part", body), Ui.section(cup.name, asks)))
	if o.now:
		page.add_child(Ui.section("The last cup: {name}", [Ui.row([Ui.grow(Ui.soft("{who} won it.", {"who": o.past[0].winner})), Ui.button("Watch it", func(): watch(app, w), "main")], 10)], {"name": "=" + Arena.CUPS[int(o.now.cup)].name}))
	page.add_child(Ui.section("Cups of the past", [Ui.table([["Date", 0.9], ["Cup", 1.4], ["Winner", 2.2], ["We", 0.9, true]], o.past.map(func(p): return [T.day(int(p.day)), T.t(Arena.CUPS[int(p.cup)].name), Ui.strong(p.winner, {}, 14, Ui.ACCENT if p.mine else Ui.INK), T.t("place {n}", {"n": int(p.place)}) if int(p.place) else T.t("not there")]), "None yet.")]))
	return page

static func watch(app: App, w: Dictionary) -> void:
	var o := Arena.of(w)
	o.told = 0
	if o.now.is_empty():
		return
	var bout := {"view": null}
	app.dialog(Arena.CUPS[int(o.now.cup)].name, func(a: App, b: VBoxContainer):
		var v := Bout.of(o.now)
		bout.view = v
		b.add_child(v)
		b.add_child(Ui.row([Ui.button("Faster", func(): bout.view.fast = true), Ui.grow(_prize(bout, o.now.prize)), Ui.button("Close", a.close_dialog, "main")], 10)), 900.0)

## What we won is said when the final is over, and not before.
static func _prize(bout: Dictionary, prize: float) -> Label:
	var l := Ui.soft("")
	if prize > 0.0:
		var t := Timer.new()
		t.wait_time = 0.2
		t.autostart = true
		t.timeout.connect(func():
			if bout.view != null and is_instance_valid(bout.view) and bout.view.finished():
				l.text = T.t("{n} for us", {"n": T.money(prize)})
				t.queue_free())
		l.add_child(t)
	return l
