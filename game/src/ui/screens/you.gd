class_name You
extends RefCounted
## The founder's own page: who they are, how they live, and what they learned.

static func founder(app: App, w: Dictionary) -> Control:
	var f := Founder.of(w)
	var e := Founder.person(w)
	if e.is_empty():
		return Ui.col([Screens.head("You")])
	var free := Founder.points(w)
	var page := Ui.col([Ui.row([Ui.face(int(e.look), 96.0), Ui.grow(Screens.head(w.co.founder, "{past}, founder of {company}", [Ui.button("Change your looks", func(): mirror(app, w)), Ui.button("Your page as an employee", func(): app.go("person", int(e.id)))], {"past": "=" + Founder.PASTS[f.past].name, "company": w.co.name}))], 18),
		Ui.figures([["Energy", T.dec(f.energy, 0), T.t("of 100"), Ui.score_color(f.energy)], ["Your work", T.pct(Founder.drive(w)), T.t("of a normal day")], ["Fame", T.dec(f.fame, 0), T.t("of 100")], ["On stage", T.dec(Promo.speech(e), 0), T.t("of 100")], ["Experience to spend", str(free), T.t("{n} earned so far", {"n": Founder.earned(w)}), Ui.ACCENT if free else Ui.INK]])], 16)
	var life := [Ui.field("How you live", Ui.pick(Screens.names(Founder.MODES), f.mode, func(k): Game.act(Founder.set_mode(w, k))), Founder.MODES[f.mode].text)]
	if int(w.day) < int(f.down):
		life.append(Ui.para("You are ill until {date}.", {"date": T.day(int(f.down))}, 14, Ui.BAD))
	elif f.deed:
		var d: Dictionary = Founder.DEEDS[f.deed.id]
		life.append(Ui.meter(d.name, T.t("{n} days left", {"n": int(f.deed.until) - int(w.day)}), 1.0 - (int(f.deed.until) - int(w.day)) / float(d.days), Ui.SERIES[2]))
		life.append(Ui.button("Stop it", func(): Game.act(Founder.stop(w)), "link"))
	else:
		for k in Founder.DEEDS:
			var d: Dictionary = Founder.DEEDS[k]
			var why := Founder.why_not(w, k)
			var b := Ui.disabled(Ui.button(d.name, func(): Game.act(Founder.begin(w, k), "It begins today.")), why)
			b.custom_minimum_size.x = 210
			life.append(Ui.row([b, Ui.grow(Ui.soft(d.text, {}, 13))], 12))
	var log: Array = f.log.map(Screens.news_line)
	page.add_child(Screens.two(Ui.section("Your life", life), Ui.section("What happened", log if log else [Ui.soft("Nothing here yet.")]), 1.4))
	var cols := []
	for b in Founder.TREE:
		cols.append(Ui.grow(_branch(app, w, Founder.TREE[b])))
	page.add_child(Ui.section("What you have learned", [Ui.soft("Every stage of the company and every year bring one point of experience, and so does every fifth achievement.", {}, 13), Ui.row(cols, 16)]))
	return page

static func _branch(_app: App, w: Dictionary, b: Dictionary) -> Control:
	var tint := Color(b.color)
	var out := [Ui.strong(b.name, {}, 16, tint)]
	for p in b.perks:
		var has: bool = Founder.of(w).perks.has(p.id)
		var why := Founder.can_learn(w, p.id)
		var box := PanelContainer.new()
		box.add_theme_stylebox_override("panel", Ui.box(tint.darkened(0.72) if has else Ui.RAISED, 8, tint if has or why == "" else Ui.LINE, Vector2(12, 10), 2 if has else 1))
		var rows := [Ui.strong(p.name, {}, 14, Ui.INK if has or why == "" else Ui.SOFT), Ui.soft(p.text, {}, 13)]
		if not has:
			rows.append(Ui.disabled(Ui.button("Learn it", func(): Game.act(Founder.learn(w, p.id), "You feel wiser."), "main" if why == "" else ""), why))
		box.add_child(Ui.col(rows, 6))
		out.append(box)
	return Ui.col(out, 8)

## A portrait with an arrow on each side for everything that can be changed.
static func portrait(d: Dictionary, again: Callable) -> Control:
	var rows := []
	for k in Look.PARTS:
		rows.append(Ui.row([Ui.button("‹", func(): d[k] = posmod(int(d[k]) - 1, Look.PARTS[k]); again.call()), Ui.grow(Ui.text(Look.NAMES[k], {}, 14)), Ui.button("›", func(): d[k] = (int(d[k]) + 1) % Look.PARTS[k]; again.call())], 6))
	var face := Ui.face(Look.pack(d), 128.0)
	face.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return Ui.row([Ui.grow(Ui.col([face, Ui.button("Surprise me", func():
		d.merge(Look.any(randi() % 100000), true)
		again.call())], 10), 0.8), Ui.grow(Ui.col(rows, 4))], 16)

static func mirror(app: App, w: Dictionary) -> void:
	var e := Founder.person(w)
	var d: Dictionary = Look.unpack(int(e.look)) if Look.own(int(e.look)) else Look.any(int(e.look) + 3)
	app.dialog("In front of the mirror", func(a: App, b: VBoxContainer):
		b.add_child(portrait(d, a.redraw_dialog))
		b.add_child(Ui.button("That's me", func():
			e.look = Look.pack(d)
			a.close_dialog()
			a.world.crowd.forget(int(e.id))
			Game.changed.emit(), "main")), 520.0)
