class_name Title
extends RefCounted
## The title screen, new companies and saved games.

static func build(app: App) -> Control:
	var bg := Control.new()
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var side := PanelContainer.new()
	side.add_theme_stylebox_override("panel", Ui.box(Color(Ui.NAV, 0.95), 0, Color.TRANSPARENT, Vector2(44, 48)))
	side.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	side.custom_minimum_size.x = 440
	var name := Ui.text("SyberAI Tycoon", {}, 46, Ui.INK, Ui.head)
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name.add_theme_constant_override("line_spacing", -6)
	var intro := Ui.para("One founder, one garage and a bank account that gets smaller every day. Turn it into the company everyone else has to follow.", {}, 16, Ui.SOFT)
	var c := Ui.col([name, intro, Ui.gap(14)], 12)
	var saves := Saves.list()
	if saves:
		var s: Dictionary = saves[0]
		c.add_child(_big("Continue: {name}", func(): Game.open(s.slot), true, {"name": s.get("company", s.slot)}))
	c.add_child(_big("Found a company", func(): app.dialog("Found a company", new_game, 640.0), saves.is_empty()))
	if saves:
		c.add_child(_big("Saved companies", func(): app.dialog("Saved companies", load_game, 640.0)))
	c.add_child(_big("Settings", app.open_settings))
	c.add_child(_big("Quit", func(): app.get_tree().quit()))
	side.add_child(c)
	bg.add_child(side)
	return bg

static func _big(s: String, action: Callable, main := false, vars := {}) -> Button:
	var b := Ui.button(s, action, "", vars)
	b.size_flags_horizontal = Control.SIZE_FILL
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", 18)
	b.add_theme_stylebox_override("normal", Ui.box(Ui.ACCENT if main else Ui.RAISED, 8, Color.TRANSPARENT, Vector2(18, 11)))
	b.add_theme_stylebox_override("hover", Ui.box((Ui.ACCENT if main else Ui.RAISED).lightened(0.12), 8, Color.TRANSPARENT, Vector2(18, 11)))
	b.add_theme_stylebox_override("pressed", Ui.box((Ui.ACCENT if main else Ui.RAISED).darkened(0.1), 8, Color.TRANSPARENT, Vector2(18, 11)))
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(k, Ui.ON_ACCENT if main else Ui.INK)
	return b

## A company for the building behind the title: only looked at, never saved.
static func demo() -> Dictionary:
	var w := World.create({"name": "Demo", "seed": 77, "color": "e76624", "mark": 0})
	w.infra.office = 2
	w.campus = Campus.shell(2, 34, 8, 1)
	while Energy.season(w.co.region, int(w.day)) != "summer" or Energy.weather(w.co.region, int(w.day)) != "clear": # a fine day in summer
		w.day += 1
	Campus.add_room(w.campus, "hall", 8, 20, 48, 2, 2, 1) # an upper floor over the offices
	for k in 4:
		Campus.stamp(w.campus, Build.BLUEPRINTS.office10, 8 + k * 12, 14, 0, 2, 1)
	Campus.settle(w)
	w.infra.gpus = {"k1": 40}
	w.programs = [{"stage": "training"}]
	var roles := C.ROLES.keys().filter(func(r): return r != "ceo")
	for i in 58:
		w.staff.append(Staff.make_person(w, roles[i % roles.size()], 1))
	Campus.settle(w)
	return w

static func new_game(app: App, b: VBoxContainer) -> void:
	var f: Dictionary = app.ui_state.get_or_add("new", {"name": "", "founder": "", "about": "", "mark": 0, "color": "e76624", "region": "anatolia", "focus": "data", "difficulty": "standard", "events": "normal", "seed": randi() % 100000, "guide": not Game.settings.get("guided", false), "start": Era.FIRST, "alone": true})
	var names := func(table: Dictionary) -> Dictionary:
		var out := {}
		for k in table:
			out[k] = table[k].name
		return out
	b.add_child(Ui.row([Ui.field("Company name", Ui.entry(f.name, func(s): f.name = s, "Northlight AI")), Ui.field("Your name", Ui.entry(f.founder, func(s): f.founder = s, "Founder"))], 16))
	if not f.has("look"):
		f["look"] = Look.any(int(f.seed))
		f["past"] = "open"
	var face := Ui.face(Look.pack(f.look), 58.0)
	b.add_child(Ui.row([face, Ui.field("What you did before", Ui.pick(names.call(Founder.PASTS), f.past, func(k): f.past = k; app.redraw_dialog()), Founder.PASTS[f.past].text), Ui.field("Your face", Ui.button("Change your looks" if not f.get("mirror", false) else "That's me", func(): f["mirror"] = not f.get("mirror", false); app.redraw_dialog()))], 16))
	if f.get("mirror", false):
		b.add_child(You.portrait(f.look, app.redraw_dialog))
	b.add_child(Ui.field("What the company is about", Ui.entry(f.about, func(s): f.about = s, "One sentence, for the company profile")))
	var marks := Ui.row([], 6)
	for i in 6:
		var k := Button.new()
		k.custom_minimum_size = Vector2(46, 46)
		k.add_theme_stylebox_override("normal", Ui.box(Ui.RAISED, 8, Ui.ACCENT if i == f.mark else Ui.LINE, Vector2(6, 6), 2))
		k.draw.connect(func(): Ui.draw_mark(k, i, Color(f.color), k.size / 2.0, 13.0))
		k.pressed.connect(func(): f.mark = i; app.redraw_dialog())
		marks.add_child(k)
	var colors := Ui.row([], 6)
	for c in Ui.SERIES:
		var hex: String = c.to_html(false)
		var k := Button.new()
		k.custom_minimum_size = Vector2(30, 46)
		k.add_theme_stylebox_override("normal", Ui.box(c, 8, Ui.INK if hex == f.color else Color.TRANSPARENT, Vector2(4, 4), 3))
		k.add_theme_stylebox_override("hover", Ui.box(c.lightened(0.1), 8, Ui.INK, Vector2(4, 4), 2))
		k.pressed.connect(func(): f.color = hex; app.redraw_dialog())
		colors.add_child(k)
	b.add_child(Ui.row([Ui.field("Logo", marks), Ui.field("Colour", colors)], 16))
	var focus := {}
	for s in C.SEGMENTS:
		if int(C.SEGMENTS[s].stage) == 0 and C.SEGMENTS[s].get("year", 0.0) < f.start + 0.6:
			focus[s] = C.SEGMENTS[s].name
	if not focus.has(f.focus):
		f.focus = focus.keys()[0]
	var years := {}
	for y in range(Era.FIRST, Era.LAST + 1):
		var a := Era.age_at(y)
		years[y] = "%d: %s" % [y, T.t(a.name)] if int(a.year) == y else str(y)
	years[Era.FUTURE] = "%d: %s" % [Era.FUTURE, T.t(Era.age_at(Era.FUTURE).name)]
	b.add_child(Ui.row([Ui.field("The company opens in January of", Ui.pick(years, int(f.start), func(k): f.start = k; app.redraw_dialog()), Era.age_at(f.start).text),
		Ui.field("Difficulty", Ui.pick(names.call(C.DIFFICULTY), f.difficulty, func(k): f.difficulty = k; app.redraw_dialog()), C.DIFFICULTY[f.difficulty].text)], 16))
	b.add_child(Ui.row([Ui.field("Home region", Ui.pick(names.call(C.REGIONS), f.region, func(k): f.region = k)), Ui.field("First market", Ui.pick(focus, f.focus, func(k): f.focus = k))], 16))
	var number := Ui.entry(str(f.seed), func(s): f.seed = absi(s.to_int()))
	number.tooltip_text = T.t("The same number gives the same world.")
	b.add_child(Ui.row([Ui.field("World events", Ui.pick({"calm": "Rare", "normal": "Now and then", "volatile": "Often"}, f.events, func(k): f.events = k)), Ui.field("World number", number)], 16))
	var open := Ui.button("Open the doors", func():
		var o: Dictionary = f.duplicate()
		o.look = Look.pack(f.look)
		if o.name.strip_edges() == "":
			o.name = "Northlight AI"
		if o.founder.strip_edges() == "":
			o.founder = T.t("Founder")
		app.close_dialog()
		app.ui_state.erase("new")
		Game.start(o), "main")
	b.add_child(Ui.row([Ui.grow(Ui.check("Show me how the game works", f.guide, func(on): f.guide = on)), open], 16))

static func load_game(app: App, b: VBoxContainer) -> void:
	var list := Saves.list()
	if list.is_empty():
		b.add_child(Ui.soft("There is no saved company yet."))
	var rows := Ui.col([], 8)
	for s in list:
		var info := Ui.col([Ui.strong(s.get("company", s.slot)), Ui.soft("{date}, {stage}, cash {cash}", {"date": T.day(int(s.get("day", "0")), int(s.get("start", str(Era.LAST)))), "stage": "=" + C.STAGES[clampi(int(s.get("stage", "0")), 0, 5)].name, "cash": T.money(float(s.get("cash", "0")))})], 0)
		rows.add_child(Ui.row([Ui.grow(info), Ui.button("Open", func(): app.close_dialog(); Game.open(s.slot), "main"), Ui.button("Remove", func():
			app.confirm("Remove this company?", "{name} leaves the list. Its last state stays in the backups folder.", "Remove", func():
				Saves.remove(s.slot)
				app.show_title(), {"name": s.get("company", s.slot)}), "danger")]))
		rows.add_child(Ui.rule())
	var sc := Ui.scroll(rows)
	sc.custom_minimum_size.y = minf(420.0, 72.0 * list.size())
	b.add_child(sc)
