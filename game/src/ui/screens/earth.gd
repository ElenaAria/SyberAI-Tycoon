class_name Earth
extends RefCounted
## The page with the globe: every place of the company, its customers, and
## where the others live.

static func globe(app: App, w: Dictionary) -> Control:
	var now: String = app.ui_state.get("globe", "")
	var list := Globe.places(w)
	var g := app.keep("globe %d %d %s" % [int(w.day) / 30, list.size(), w.infra.regions.size()], func():
		var x := Globe.of(w, now)
		if app._held is Globe: # a new month: it stands as it stood
			for k in ["yaw", "pitch", "far_", "_t"]:
				x.set(k, app._held.get(k))
		x.picked.connect(func(id): app.ui_state["globe"] = id; app.redraw())
		return x) as Globe
	g.chosen = now
	g.custom_minimum_size.y = maxf(430.0, app.size.y - 210.0 - (app.guide.height() if app.guide else 0.0))
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", Ui.box(Color("070d15"), 12, Ui.LINE, Vector2(2, 2)))
	frame.add_child(g)
	var side := []
	var one: Array = list.filter(func(p): return p.id == now)
	if one:
		side.append(_place(app, w, one[0]))
	var rows := []
	for kind in [["hq", "office", "site", "daughter"], ["rival"]]:
		var here: Array = list.filter(func(p): return p.kind in kind)
		if here.is_empty():
			continue
		rows.append(Ui.soft("Ours" if kind.size() > 1 else "The others", {}, 13))
		var out := []
		for p in here.slice(0, 14):
			var b := Ui.button(p.name, func():
				app.ui_state["globe"] = p.id
				g.turn_to(p.at)
				app.redraw(), "main" if p.id == now else "")
			b.add_theme_font_size_override("font_size", 13)
			out.append(b)
		rows.append(Ui.flow(out, 6))
	side.append(Ui.section("Places", rows))
	var mine := Globe.customers(w)
	var most := 1.0
	for r in mine:
		most = maxf(most, mine[r])
	var parts := []
	for r in C.REGIONS:
		parts.append(Ui.meter(C.REGIONS[r].name, T.num(mine[r]) if r in w.infra.regions else T.t("not on sale there"), mine[r] / most, Ui.ACCENT if mine[r] > 0.0 else Ui.SOFT))
	side.append(Ui.section("Customers", parts + [Ui.soft("Every orange point on the globe is a town where people use your products.", {}, 13)]))
	var right := Ui.col(side, 16)
	right.custom_minimum_size.x = 340
	right.size_flags_horizontal = Control.SIZE_SHRINK_END
	var about := Ui.soft("Drag to turn it, use the wheel to come closer, and click on a place.", {}, 13)
	return Ui.col([Screens.head("The world", "The whole earth, with everything that belongs to you.", [Ui.button("World network", func(): app.go("net"))]), Ui.row([Ui.grow(Ui.col([frame, about], 6)), right], 16)], 14)

static func _place(app: App, w: Dictionary, p: Dictionary) -> Control:
	var rows := [Ui.para(p.text, p.vars, 15)]
	match p.kind:
		"rival":
			rows.append(Ui.row([Ui.button("About them", func(): app.go("rival", p.rival)), Ui.disabled(Ui.button("Visit them ({cost})", func(): app.take_tour(p.rival), "main", {"cost": T.money(Visits.cost(w))}), Visits.why_not(w, p.rival))], 8))
		"daughter":
			rows.append(Ui.button("Daughter companies", func(): app.go("daughters"), "main"))
		_:
			rows.append(Ui.button("Go there", func(): app.visit(int(p.place)), "main"))
	return Ui.section(p.name, rows)
