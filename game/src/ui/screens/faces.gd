class_name Faces
extends RefCounted
## Two pages about looks: the character that all models share, and the design
## of a single product.

const SAMPLE := {"warm": "How was your day? You can tell me everything.", "funny": "I know 4,000 jokes. Three of them are good.", "calm": "There is time. Tell me what you need.", "cheeky": "Go on, ask. I already know the answer.", "strict": "State your question. Be precise.", "dreamy": "The clouds look like numbers today."}

## A row of small pictures to choose from.
static func _choice(list: Dictionary, now: String, act: Callable, paint: Callable, size := 54.0) -> Control:
	var out := []
	for k in list:
		var b := Button.new()
		b.custom_minimum_size = Vector2(size, size)
		b.tooltip_text = T.t(list[k] if list[k] is String else list[k].name)
		for s in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(s, Ui.box(Ui.RAISED if s == "normal" else Ui.RAISED.lightened(0.08), 9, Ui.ACCENT if k == now else Ui.LINE, Vector2(4, 4), 2 if k == now else 1))
		b.draw.connect(func(): paint.call(b, k))
		b.pressed.connect(act.bind(k))
		out.append(b)
	return Ui.flow(out, 6)

static func _colors(now: String, list: Array, act: Callable) -> Control:
	var out := []
	for hex in list:
		var b := Button.new()
		b.custom_minimum_size = Vector2(32, 32)
		for s in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(s, Ui.box(Color(hex), 16, Color.WHITE if hex == now else Ui.EDGE, Vector2(2, 2), 3 if hex == now else 1))
		b.pressed.connect(act.bind(hex))
		out.append(b)
	return Ui.flow(out, 7)

static func persona(app: App, w: Dictionary) -> Control:
	var p := Persona.of(w)
	var page := Ui.col([Screens.head("The character", "One face, one voice and one temper for all of your models. People get fond of it, as long as it stays the same.")], 16)
	var d: Dictionary = app.draft("persona", {"name": p.name, "shape": p.shape, "eyes": p.eyes, "mouth": p.mouth, "extra": p.extra, "color": p.color, "light": p.light, "temper": p.temper, "pitch": p.pitch})
	if p.on:
		var live := Products.live(w)
		var best := 0.0
		for x in live:
			best = maxf(best, Persona.pull(w, x.segment))
		page.add_child(Ui.figures([["Fondness", T.dec(p.love, 0), T.t("of 100, moving towards {n}", {"n": T.dec(Persona.goal(w), 0)}), Ui.score_color(p.love)], ["Temper", T.t(Persona.TEMPERS[p.temper].name)], ["More customers", ("+" if best >= 1.0 else "–") + T.pct(absf(best - 1.0), 1), T.t("in the market that suits it best")], ["Toys sold for", T.money(p.toys), T.t("since the beginning")]]))
	# the face, large, and what it says
	var face := Mask.of(d, 230.0)
	face.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var ground := PanelContainer.new()
	ground.add_theme_stylebox_override("panel", Ui.box(Color(d.color).darkened(0.72), 14, Color.TRANSPARENT, Vector2(18, 16)))
	var says := Ui.para(SAMPLE[d.temper], {}, 16)
	says.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ground.add_child(Ui.col([face, says], 8))
	var why := Persona.why_not(w)
	var changed: bool = not p.on or ["name", "shape", "eyes", "mouth", "extra", "color", "light", "temper", "pitch"].any(func(k): return d[k] != p[k])
	var left := Ui.section(d.name if d.name != "" else "No name yet", [ground, Ui.row([Ui.button("Say something", func():
			face.talking = 2.2
			app._sounds.speak(d.pitch, d.temper), ""), Ui.button("Surprise me", func(): _dice(d); app.redraw(), "link")], 10),
		Ui.disabled(Ui.button("This is our character ({cost})" if not p.on else "Change it ({cost})", func():
			if Game.act(Persona.adopt(w, d), "Everybody will know this face."): app.forget("persona"); app.redraw(), "main", {"cost": T.money(Persona.cost(w))}), why if why != "" else ("" if changed else "Nothing has changed.")),
		Ui.soft("People don't like it when a friend becomes somebody else: a new face costs a little fondness, and a new temper a lot." if p.on else "It shows itself in talks, on the stage, on icons and, if you like, as a figure in front of the building.", {}, 13)])
	var try_ := func(key: String) -> Callable:
		return func(b: Button, k: String):
			var x := d.duplicate()
			x[key] = k
			Mask.paint(b, x, b.size / 2.0 + Vector2(0, 3), 17.0, 1.0)
	var set_ := func(key: String) -> Callable:
		return func(k): d[key] = k; app.redraw()
	var tempers := []
	for k in Persona.TEMPERS:
		var x: Dictionary = Persona.TEMPERS[k]
		var b := Ui.button(x.name, func(): d.temper = k; app.redraw(), "main" if k == d.temper else "")
		b.tooltip_text = T.t(x.text)
		tempers.append(b)
	var suits := []
	var segs := Products.live(w).map(func(x): return x.segment)
	for s in (segs if segs else [w.co.focus]):
		if not suits.any(func(c): return c.get_meta("seg") == s):
			var v: float = Persona.TEMPERS[d.temper].likes.get(s, 0.0)
			var c := Ui.chip("{market}: {how}", Ui.GOOD if v > 0.35 else (Ui.SOFT if v > -0.15 else Ui.BAD), {"market": "=" + C.SEGMENTS[s].name, "how": "=" + ("suits it well" if v > 0.35 else ("doesn't matter" if v > -0.15 else "suits it badly"))})
			c.set_meta("seg", s)
			suits.append(c)
	var pitch := Ui.slider(d.pitch, func(v): d.pitch = v, func(v): return (T.t("a deep voice") if v < 0.33 else (T.t("in between") if v < 0.67 else T.t("a high voice"))))
	var right := Ui.section("How it is", [Ui.field("Name", Ui.entry(d.name, func(s): d.name = s, "Sybi")), Ui.field("Temper", Ui.flow(tempers, 6), Persona.TEMPERS[d.temper].text), Ui.flow(suits, 6), Ui.field("Voice", pitch),
		Ui.field("Shape", _choice(Mask.SHAPES, d.shape, set_.call("shape"), try_.call("shape"))), Ui.field("Eyes", _choice(Mask.EYES, d.eyes, set_.call("eyes"), try_.call("eyes"))),
		Ui.field("Mouth", _choice(Mask.MOUTHS, d.mouth, set_.call("mouth"), try_.call("mouth"))), Ui.field("Something more", _choice(Mask.EXTRAS, d.extra, set_.call("extra"), try_.call("extra"))),
		Ui.row([Ui.field("Colour", _colors(d.color, Mask.COLORS, set_.call("color"))), Ui.field("Second colour", _colors(d.light, ["eaf4ff", "fff3d6", "ffe1e6", "dff5e6", "2a2f3a"], set_.call("light")))], 18)])
	page.add_child(Screens.two(left, right, 0.62))
	if p.on:
		page.add_child(Screens.two(_out_there(app, w, p), Screens.listed("What people remember", p.log.map(func(l): return Ui.row([Ui.soft(T.day(int(l.day)), {}, 13), Ui.grow(Ui.para(l.text, l.vars, 14, Ui.INK if int(l.tone) >= 0 else Ui.BAD))], 12)), "Nothing yet. It has only just begun to speak.")))
	return page

static func _dice(d: Dictionary) -> void:
	for k in {"shape": Mask.SHAPES, "eyes": Mask.EYES, "mouth": Mask.MOUTHS, "extra": Mask.EXTRAS, "temper": Persona.TEMPERS}:
		var list: Array = {"shape": Mask.SHAPES, "eyes": Mask.EYES, "mouth": Mask.MOUTHS, "extra": Mask.EXTRAS, "temper": Persona.TEMPERS}[k].keys()
		d[k] = list[randi() % list.size()]
	d.color = Mask.COLORS[randi() % 8]
	d.pitch = randf()
	if d.name == "":
		d.name = ["Sybi", "Momo", "Nubo", "Pixl", "Luma", "Bibo", "Tavi", "Zuzu"][randi() % 8]

static func _out_there(app: App, w: Dictionary, p: Dictionary) -> Control:
	var rows := [Ui.row([Ui.button("Talk to it", func(): app.go("registry")), Ui.button("Put a figure in front of the building", func():
			app.ui_state["shelf"] = "garden"
			app.visit(0)
			app.start_building()
			app.world.builder.choose("item", "y_figure"))], 8), Ui.rule()]
	if p.sells:
		rows.append(Ui.para("Toys of {name} are in the shops. They bring about {sum} a month.", {"name": p.name, "sum": T.money(Persona.toy_income(w))}, 14))
		if p.love < 35.0:
			rows.append(Ui.para("Nobody buys them at the moment. It has to be loved again first.", {}, 14, Ui.BAD))
	else:
		rows.append(Ui.row([Ui.disabled(Ui.button("Have toys made ({cost})", func(): Game.act(Persona.sell_toys(w), "The first box has arrived."), "", {"cost": T.money(Persona.toy_cost(w))}), "" if p.love >= Persona.TOYS else "People don't love it enough for that yet."), Ui.grow(Ui.soft("From a fondness of {n}, people want one to take home.", {"n": T.dec(Persona.TOYS, 0)}, 13))], 12))
	for x in Products.live(w).slice(0, 6):
		var part := Persona.pull(w, x.segment) - 1.0
		rows.append(Ui.row([Ui.grow(Ui.text(x.name, {}, 14)), Ui.soft(C.SEGMENTS[x.segment].name, {}, 13), Ui.text(("+" if part >= 0.0 else "–") + T.pct(absf(part), 1), {}, 14, Ui.GOOD if part >= 0.0 else Ui.BAD, Ui.bold)], 12))
	return Ui.section("Out in the world", rows)

# ---------- the design of a product ----------

static func design(app: App, w: Dictionary, id: int) -> Control:
	var p := Products.find(w, id)
	if p.is_empty() or p.stage == "retired":
		return Work.products(app, w)
	var had: Dictionary = p.get("look", {})
	var d: Dictionary = app.draft("look%d" % id, had.duplicate() if had else Facade.proposal(w, p))
	var j := Facade.judge(w, p, d)
	var page := Ui.col([Screens.head("The design of {name}", "How it looks on somebody's screen. Good looks bring customers, and tastes change with the years.", [Ui.button("All products", func(): app.go("products"))], {"name": p.name})], 16)
	var per: Dictionary = Persona.of(w)
	var line: String = SAMPLE[per.temper] if per.on else "What can I do for you?"
	var phones := Ui.row([Ui.col([Handset.of(d, p.name, false, "", per), _mid("Among the others")], 8), Ui.col([Handset.of(d, p.name, true, T.t(line), per), _mid("The first page")], 8)], 20)
	phones.alignment = BoxContainer.ALIGNMENT_CENTER
	var left := Ui.section("On the screen", [phones])
	var say := []
	for x in j.parts:
		say.append(Ui.meter(x[0], T.pct(x[1]), x[1], Ui.score_color(x[1] * 100.0)))
	if j.parts[4][1] < 0.6 and j.near != "":
		say.append(Ui.soft("From far away it looks like {rival}.", {"rival": j.near}, 13))
	var part: float = 0.96 + 0.11 * j.total - 1.0
	say.append(Ui.row([Ui.grow(Ui.strong("{n} customers because of its looks", {"n": ("+" if part >= 0.0 else "–") + T.pct(absf(part), 1)}, 15, Ui.GOOD if part > 0.0 else Ui.BAD))]))
	var why := Facade.why_not(w, p)
	var same: bool = had and ["glyph", "page", "style", "a", "b"].all(func(k): return had[k] == d[k])
	say.append(Ui.disabled(Ui.button("Use this design ({cost})", func(): Game.act(Facade.use(w, id, d), "The new look is out."), "main", {"cost": T.money(Facade.cost(w))}), why if why != "" else ("Nothing has changed." if same else "")))
	if had.is_empty():
		say.append(Ui.soft("So far it looks like most others. That does no harm, and no good.", {}, 13))
	var styles := {}
	for k in Facade.STYLES:
		if Era.year >= Facade.STYLES[k].from - 3.0:
			styles[k] = Facade.STYLES[k]
	var try_ := func(key: String) -> Callable:
		return func(b: Button, k: String):
			var x := d.duplicate()
			x[key] = k
			Handset.icon(b, Rect2(Vector2(7, 7), b.size - Vector2(14, 14)), x, per, 1.0)
	var glyphs: Dictionary = Facade.GLYPHS.duplicate()
	if not per.on:
		glyphs.erase("face")
	var palette := ["4f9bf0", "257de0", "1c3f7a", "2fb39a", "2e8b57", "76b84e", "f2b632", "e66b1f", "d8443f", "e25d7c", "8d79d6", "5b3fa8", "2a2f3a", "f4f6f8", "ffffff"]
	if not w.co.color in palette:
		palette.push_front(w.co.color)
	var set_ := func(key: String) -> Callable:
		return func(k): d[key] = k; app.redraw()
	var pages := []
	for k in Facade.PAGES:
		var b := Ui.button(Facade.PAGES[k].name, set_.call("page").bind(k), "main" if d.page == k else "")
		b.tooltip_text = T.t(Facade.PAGES[k].text)
		pages.append(b)
	var right := Ui.col([Ui.section("What people would say", say), Ui.section("Make it yours", [Ui.field("On the icon", _choice(glyphs, d.glyph, set_.call("glyph"), try_.call("glyph"))), Ui.field("Manner", _choice(styles, d.style, set_.call("style"), try_.call("style")), Facade.STYLES[d.style].name),
		Ui.field("Colour", _colors(d.a, palette, set_.call("a"))), Ui.field("Second colour", _colors(d.b, palette, set_.call("b"))), Ui.field("First page", Ui.flow(pages, 6), Facade.PAGES[d.page].text)])], 16)
	page.add_child(Screens.two(left, right, 0.9))
	return page

static func _mid(s: String) -> Label:
	var l := Ui.soft(s, {}, 13)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l
