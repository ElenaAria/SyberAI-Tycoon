class_name Site
extends RefCounted
## What lies over the 3D world: the figures of the building, whoever or
## whatever is chosen, and all tools of building mode.

const TOOLS := [["select", "Select"], ["room", "Rooms"], ["hole", "Doors and windows"], ["wall", "Walls"], ["item", "Furniture"], ["print", "Blueprints"], ["looks", "Looks"], ["erase", "Remove"]]

static func hud(app: App, w: Dictionary) -> Control:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var b: Builder = app.world.builder
	var right: Control = _bill(app, w) if b.on else _inspect(app, w)
	if right != null:
		right.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		right.offset_top = 14
		right.offset_right = -14
		root.add_child(right)
	app.world.rig.inset = Vector2(0.0 if b.on else (188.0 if _office(app) else 238.0), 330.0 if right != null else 0.0)
	app.world.rig.low = 226.0 if b.on else 150.0
	app.world.rig.high = (132.0 if b.on else 62.0) + (app.guide.height() if app.guide else 0.0) # below the floor switch
	app.lift_messages(app.world.rig.low + 18.0)
	var low: Control = _tools(app, w) if b.on else _bar(app, w)
	low.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE if b.on else Control.PRESET_CENTER_BOTTOM)
	low.grow_vertical = Control.GROW_DIRECTION_BEGIN
	low.grow_horizontal = Control.GROW_DIRECTION_BOTH
	low.offset_bottom = -14
	low.offset_left = 14 if b.on else low.offset_left
	low.offset_right = -14 if b.on else low.offset_right
	root.add_child(low)
	var left := Ui.col([], 10)
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not b.on:
		left.add_child(_facts(app, w))
	left.add_child(_floors(app))
	left.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	left.offset_left = 14
	left.offset_top = 14
	root.add_child(left)
	return root

static func _glass(items: Array, wide := 0.0, gap := 10) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Ui.box(Color(Ui.NAV, 0.94), 10, Ui.LINE, Vector2(16, 13)))
	p.custom_minimum_size.x = wide
	p.add_child(Ui.col(items, gap))
	return p

## short: only the picture, with the name as its tooltip, where the window is narrow
static func _press(app: App, icon: String, text: String, action: Callable, on := false, main := false, short := false) -> Button:
	var b := Ui.button("" if short else text, action, "main" if main else "")
	if short:
		b.tooltip_text = T.t(text)
		b.custom_minimum_size = Vector2(42, 34)
	var fill: Color = Ui.ACCENT if main else (Color("33241a") if on else Ui.RAISED)
	for k in ["normal", "hover", "pressed"]:
		var s := Ui.box(fill if k == "normal" else fill.lightened(0.07), 7, Ui.ACCENT if on or main else Ui.EDGE, Vector2(12, 7))
		s.content_margin_left = 36 if not short else 4
		s.content_margin_right = 12 if not short else 4
		b.add_theme_stylebox_override(k, s)
	var off := Ui.box(Color("111a25"), 7, Ui.LINE, Vector2(12, 7))
	off.content_margin_left = 36 if not short else 4
	off.content_margin_right = 12 if not short else 4
	b.add_theme_stylebox_override("disabled", off)
	b.draw.connect(func(): Icons.draw(b, icon, Vector2(11, (b.size.y - 18.0) / 2.0), 18.0, Ui.EDGE if b.disabled else (Ui.ON_ACCENT if main else (Ui.ACCENT if on else Ui.SOFT))))
	return b

# ---------- looking around ----------

static func _facts(app: App, w: Dictionary) -> Control:
	var hour := app.world.hour_here()
	var clock := "%02d:%02d" % [int(hour), int(fmod(hour, 1.0) * 6.0) * 10]
	var rows := [Ui.row([Ui.grow(_places(app, w)), Ui.text(clock, {}, 14, Ui.SOFT)])]
	rows.append(_sky(w, app.world.place))
	rows.append_array(Nest.facts(app, w) if app.world.place == Abode.HERE else _office_facts(app, w) if app.world.place == 0 else _branch_facts(app, w, Centre.find(w, app.world.place)) if _office(app) else _centre_facts(app, w, Centre.find(w, app.world.place)))
	return _glass(rows, 250.0, 5)

const SKY := {"clear": "Sunny", "cloud": "Cloudy", "rain": "Rain", "storm": "Storm", "snow": "Snow", "sand": "Sandstorm", "heat": "Heat wave", "calm": "Under the ground", "space": "In orbit", "moon": "On the Moon", "sea": "Under the sea"}

static func _sky(w: Dictionary, p: int) -> Control:
	var r: String = w.co.region if p <= 0 else Energy.clime(Centre.find(w, p))
	var kind := Energy.weather(r, int(w.day))
	return _line("Weather" if kind != "calm" else "Surroundings", "%s, %s" % [T.t(SKY[{"deep": "sea", "orbit": "space", "moon": "moon"}.get(r, kind)]), T.degrees(Energy.outside(r, int(w.day)))], Ui.AMBER if kind in ["storm", "heat", "sand"] else Ui.INK)

## The name of the building, or a list of all of them once the company has several.
static func _places(app: App, w: Dictionary) -> Control:
	var others: Array = Centre.open(w) + Abroad.ready(w)
	var names := {}
	for p in [0] + others.map(func(s): return int(s.id)) + [Abode.HERE]:
		names[p] = Centre.title(w, p)
	var pick := Ui.pick(names, app.world.place, func(p): app.visit(p))
	pick.custom_minimum_size.x = 168
	pick.clip_text = true
	pick.fit_to_longest_item = false
	pick.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	pick.tooltip_text = T.t("Go to another building of the company")
	return pick

static func _office_facts(app: App, w: Dictionary) -> Array:
	var f: Dictionary = w.campus.fx
	var e := Campus.effects(w)
	var n := Centre.in_office(w)
	var rows := [_line("People here", T.t("{a} of {b}", {"a": app.world.crowd.present(), "b": n})), _line("Workstations", T.t("{a} for {b} people", {"a": int(w.infra.desks), "b": n}), Ui.BAD if n > int(w.infra.desks) else Ui.INK),
		_line("Floor space", "%s m²" % T.num(f.m2)), _line("Comfort at the desks", T.dec(f.comfort, 0), Ui.score_color(f.comfort)),
		_line("Effect on morale", ("+" if e.morale >= 0.0 else "–") + T.dec(absf(e.morale)), Ui.GOOD if e.morale >= 0.0 else Ui.BAD), _line("Effect on work", ("+" if e.work >= 1.0 else "–") + T.pct(absf(e.work - 1.0), 1), Ui.GOOD if e.work >= 1.0 else Ui.BAD)]
	var o := Energy.place(w, 0)
	rows.append(_line("Electricity", "%s / %s kW" % [T.kw(o.draw), T.num(o.supply)], Ui.INK if o.draw < o.supply * 0.95 else Ui.BAD))
	if o.halls:
		rows.append(_line("Server room", T.degrees(o.temp), Volt.warmth(o.temp)))
	var away: Dictionary = w.campus.away
	if int(away.racks) + int(away.labs) + int(away.desks) > 0:
		rows.append(Ui.soft("Some equipment stands in rented rooms elsewhere, because this land has no space for it.", {}, 13))
	return rows

## Desks and offices, at home or abroad; not a data centre.
static func _office(app: App) -> bool:
	return app.world.place <= 0 or Abroad.is_branch(Game.w, app.world.place)

static func _branch_facts(app: App, w: Dictionary, b: Dictionary) -> Array:
	var team := Centre.crew(w, int(b.id))
	return [_line("People here", T.t("{a} of {b}", {"a": app.world.crowd.present(), "b": team.size()})), _line("Workstations", T.t("{a} for {b} people", {"a": int(b.fx.desks), "b": team.size()})), _line("Floor space", "%s m²" % T.num(b.fx.m2)), _line("Comfort at the desks", T.dec(b.fx.comfort, 0), Ui.score_color(b.fx.comfort)),
		_line("Known in the region", T.pct(Abroad.strength(w, b))), _line("Rent a month", T.money(Abroad.SIZES[int(b.size)].month * clampf(C.REGIONS[b.region].rent / 16000.0, 0.6, 1.6) * w.cfg.costs)), Ui.row([Ui.button("People and hiring there", func(): app.go("infra"))])]

## Supply and need of a building.
static func _supply(name: String, have: float, need: float, unit := "") -> Control:
	var part := Centre.part(have, need)
	return _line(name, "%s / %s%s" % [T.num(have), T.num(need), unit], Ui.GOOD if part >= 1.0 else (Ui.AMBER if part >= 0.7 else Ui.BAD))

## What a building needs with the cards in it now, or with every place taken by the best cards of today.
static func _supplies(w: Dictionary, fx: Dictionary, p: int, full := false) -> Array:
	var load := float(Centre.powered(fx))
	var o := Energy.preview(w, fx, p, full)
	var can := Energy.spare(o)
	var heat := 0.0
	for h in o.halls:
		can += h.can
		heat += h.heat
	var rows := [_supply("Power circuits, in racks", fx.feeds, fx.load)] if p != 0 else []
	rows.append_array([_supply("Power, kW", fx.kw + Energy.YARD if p != 0 else Energy.line(w), o.need), _supply("Cooling, kW", can, heat), _line("Hottest server room", T.degrees(o.temp), Volt.warmth(o.temp))])
	if o.it > 1.0:
		rows.append(_line("PUE", T.dec(o.pue, 2)))
	if p != 0:
		rows.append_array([_supply("Backup power, in racks", fx.ups, load), _supply("Core switches, in racks", fx.net, load)])
	return rows

static func _centre_facts(app: App, w: Dictionary, s: Dictionary) -> Array:
	var id := int(s.id)
	var here := Centre.crew(w, id).size()
	var rows := [_line("Graphics cards", "%s / %s" % [T.num(Centre.placed(w).get(id, 0)), T.num(Centre.slots(s))]), Ui.rule(), Ui.soft("What there is, and what is needed", {}, 12)]
	rows.append_array(_supplies(w, s.fx, id))
	rows.append_array([Ui.rule(), _line("Under watch", T.pct(Centre.watch(w))), _line("Fewer failures", T.pct(Centre.steady(w, s)), Ui.GOOD)])
	if s.fx.tb > 0:
		rows.append(_line("Storage", T.tb(s.fx.tb)))
	rows.append(Ui.row([Ui.grow(Ui.text("Technicians: {a} of {b}", {"a": here, "b": Centre.wanted(s)}, 13, Ui.INK)),
		Ui.disabled(_press(app, "down", "Call a technician back to the office", func(): Game.act(Centre.crew_change(w, id, false)), false, false, true), "" if here > 0 else "Nobody works there."),
		Ui.disabled(_press(app, "up", "Send a technician here", func(): Game.act(Centre.crew_change(w, id, true)), false, false, true), "" if Centre.crew(w, 0).any(func(e): return e.dept == "infra") else "Nobody of the infrastructure team is free. Hire somebody first.")], 6))
	return rows

static func floor_name(n: int, floors: int) -> String:
	if n >= floors:
		return T.t("Roof")
	return T.t("Ground floor") if n == 0 else T.t("Floor {n}", {"n": n})

## Which floor is in view. While building, one step above the highest floor begins the next one.
static func _floors(app: App) -> Control:
	var v: WorldView = app.world
	var c := v.shown()
	var floors := Campus.floors(c)
	var allowed: int = Campus.most_floors(c, int(Game.w.co.stage)) if v.builder.on else 0
	var name := Ui.text(floor_name(v.level, floors + (1 if v.builder.on and floors < allowed else 0)), {}, 15, Ui.INK, Ui.bold)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var more := "Higher floors open at a later company stage." if v.builder.on and v.place != Abode.HERE and floors < Build.FLOORS[-1] else "There is nothing higher."
	var rows := [Ui.row([
		Ui.disabled(_press(app, "down", "One floor down (Page Down)", func(): v.set_level(v.level - 1), false, false, true), "" if v.level > 0 else "This is the lowest floor."),
		Ui.grow(name),
		Ui.disabled(_press(app, "up", "One floor up (Page Up)", func(): v.set_level(v.level + 1), false, false, true), "" if v.level < v.highest() else more)], 8)]
	return _glass(rows, 250.0 if not v.builder.on else 214.0, 8)

static func _line(name: String, value: String, color := Ui.INK) -> Control:
	return Ui.row([Ui.grow(Ui.text(name, {}, 13, Ui.SOFT)), Ui.text(value, {}, 13, color, Ui.bold)], 8)

static func _hint(b: Button, text: String) -> Button:
	b.tooltip_text = T.t(text)
	return b

static func _bar(app: App, w: Dictionary) -> Control:
	var v: WorldView = app.world
	return _glass([Ui.row([
		_press(app, "build", "Build" if v.place != Abode.HERE else "Furnish it", func(): app.start_building(), false, true),
		_press(app, "wall", "Low walls", func(): v.building.low = not v.building.low; v.building.refresh(); app.redraw(), v.building.low),
		_press(app, "heat", "Temperature", func(): v.heat = not v.heat; v.show_heat(); app.redraw(), v.heat) if Energy.place(w, v.place).get("halls", []) else null,
		_hint(_press(app, "view", "Whole building", func(): v.rig.look_at_land(v.shown(), false)), "W A S D or pull the ground to move, right button to turn, wheel to zoom"),
		_press(app, "photo", "Photo mode (F)", func(): app.take_photos(), false, false, true)].filter(func(x): return x != null), 8)])

static func _inspect(app: App, w: Dictionary) -> Control:
	var v: WorldView = app.world
	if v.place == Abode.HERE:
		return Nest.inspect(app, w)
	var id := int(v.chosen.id)
	match v.chosen.kind:
		"person":
			var e := Staff.find(w, id)
			if e.is_empty():
				return null
			var job := Crowd.job(w, e)
			var desk := Campus.desk_of(v.shown(), id) if _office(app) else {}
			var picking: bool = app.ui_state.get("give_desk", 0) == id
			return _glass([Ui.row([Ui.face(int(e.look), 44.0, Color(Crowd.SHIRTS.get(e.dept, "7a8088"))), Ui.col([Ui.strong(e.name, {}, 16), Ui.soft(Staff.title(e), {}, 13)], 0)], 12),
				Ui.row([Ui.chip(v.crowd.doing(id), Ui.SERIES[1])]), Ui.para(job[0], job[1], 14), Ui.rule(),
				Ui.meter("Performance", T.dec(e.performance, 0), e.performance / 100.0, Ui.score_color(e.performance)), Ui.meter("Morale", T.dec(e.morale, 0), e.morale / 100.0, Ui.score_color(e.morale)), Ui.meter("Workload", T.pct(e.workload), e.workload / 1.5, Ui.SERIES[1]),
				_line("Floor", floor_name(v.crowd.floor_of(id), 99)),
				_line("Comfort at the desk", T.dec(desk.get("comfort", 0.0), 0) if desk else T.t("no desk")) if v.place == 0 else _line("Works at", Centre.title(w, v.place)),
				Ui.row([Ui.button("Employee page", func(): app.go("person", id)), Ui.button("Back to the office", func(): Game.act(Centre.post(w, id, 0))) if v.place != 0 else Ui.button("Choose a desk" if not picking else "Click on a desk", func(): app.ui_state["give_desk"] = 0 if picking else id; app.redraw(), "main" if picking else "")], 8)], 300.0)
		"cat":
			var c: Dictionary = Life.of(w).cat
			if c.is_empty():
				return null
			return _glass([Ui.strong(c.name, {}, 16), Ui.soft("The office cat", {}, 13), CatView.of(int(c.coat), not v.walkers.napping(), 120.0), Ui.meter("How much it likes you", T.dec(c.love, 0), c.love / 100.0, Color("d987a8")), Ui.row([Ui.button("Stroke it", func(): Game.act(Life.stroke(w), "It purrs."), "main"), Ui.button("Life in the office", func(): app.go("life"))], 8)], 300.0)
		"item":
			var i := Campus.item(v.shown(), id)
			if i.is_empty():
				return null
			var k: Dictionary = Build.ITEMS[i.kind]
			var rows := [Ui.strong(k.name, {}, 16), Ui.soft(k.text, {}, 14)]
			if Ops.PIECES.has(i.kind):
				rows.append_array(_machine(app, w, i, v.place))
			if i.kind in ["desk", "boss"]:
				var names := {0: "Nobody"}
				for e in w.staff:
					names[int(e.id)] = "%s, %s" % [e.name, T.t(C.DEPTS[e.dept].name)]
				rows.append(Ui.field("Who works here", Ui.pick(names, int(i.user), func(p): Game.act(Campus.give_desk(w, id, p), "The desk is given."))))
				rows.append(Ui.meter("Comfort", T.dec(i.get("comfort", 50.0), 0), i.get("comfort", 50.0) / 100.0, Ui.score_color(i.get("comfort", 50.0))))
				rows.append(Ui.soft("A window nearby, plants and enough space make a desk comfortable.", {}, 13))
				var e := Staff.find(w, int(i.user))
				if e:
					var job := Crowd.job(w, e)
					rows.append(Ui.para(job[0], job[1], 14))
			elif i.kind in ["rack", "locker"] and v.place == 0:
				rows.append(_line("Graphics cards in all racks", "%s / %s" % [T.num(Infra.cards(w)), T.num(Infra.slots(w))]))
				rows.append(Ui.button("Hardware", func(): app.go("hardware"), "link"))
			elif k.has("rest") or k.has("meet"):
				rows.append(_line("Break rooms", T.pct(minf(1.0, Campus.effects(w).rest))) if k.has("rest") else _line("Meeting seats", str(int(w.campus.fx.meet))))
			elif v.place != 0 and (k.has("load") or k.has("feeds") or k.has("ups") or k.has("net") or k.group == "cool"):
				rows.append(Ui.soft("What there is, and what is needed", {}, 12))
				rows.append_array(_supplies(w, Centre.find(w, v.place).fx, v.place))
				if k.has("load"):
					rows.append(_line("Graphics cards here", "%s / %s" % [T.num(Centre.placed(w).get(v.place, 0)), T.num(Centre.slots(Centre.find(w, v.place)))]))
			elif k.group in ["energy", "cool"]:
				rows.append_array(_today(w, i, k, v.place))
				rows.append(Ui.button("Energy", func(): app.go("energy"), "link"))
			elif k.has("watch"):
				rows.append(_line("Machines watched", T.pct(Centre.watch(w))))
				rows.append(_line("Buildings guarded", T.pct(Centre.guarded(w))))
			elif k.has("mend") or k.has("spares"):
				rows.append(_line("More repairs a week", T.dec(Centre.hands(w))))
				rows.append(_line("Price of a repair", T.pct(Centre.parts_price(w))))
			elif i.kind == "bench":
				rows.append(Ui.button("Research lab", func(): app.go("research"), "link"))
			return _glass(rows, 300.0)
		"room":
			var r := Campus.room(v.shown(), id)
			if r.is_empty():
				return null
			var teams := {"": "Any team"}
			for d in C.DEPTS:
				if w.depts[d].open:
					teams[d] = C.DEPTS[d].name
			var mine := {}
			for cell in r.cells:
				mine[cell] = true
			var desks: Array = v.shown().items.filter(func(i): return i.kind in ["desk", "boss"] and mine.has(Vector3i(i.x, i.floor, i.z)))
			var rows := [Ui.strong(Campus.label(v.shown(), r), {}, 16), Ui.soft(Build.ROOMS[r.kind].text, {}, 14), _line("Kind of room", T.t(Build.ROOMS[r.kind].name)), _line("Floor", floor_name(int(r.floor), 99)), _line("Floor space", "%d m²" % r.cells.size())]
			if desks:
				rows.append(_line("Workstations", "%d, %s" % [desks.size(), T.t("{n} taken", {"n": desks.filter(func(i): return int(i.user) != 0).size()})]))
			for h in Energy.place(w, v.place).halls:
				if int(h.id) == id:
					rows.append_array([_line("Temperature", T.degrees(h.temp), Volt.warmth(h.temp)), _line("Heat", "%s kW" % T.kw(h.heat)), _line("Cooling", "%s kW" % T.kw(h.can)), _line("Speed of the cards", T.pct(h.work))])
			if r.kind == "class":
				rows.append(_line("Seats for courses", str(int(w.campus.fx.get("school", 0)))))
			if r.kind in ["office", "exec", "lab"]:
				rows.append(Ui.field("Team", Ui.pick(teams, r.team, func(d): Game.act(Campus.set_team(w, id, d), "The team moves in.")), "The team sits together here, which makes its work faster."))
			return _glass(rows, 300.0)
	return null

## Condition of a machine, who uses it, and its repair.
static func _machine(app: App, w: Dictionary, i: Dictionary, p: int) -> Array:
	var hp := Ops.condition(i)
	var out := [Ui.meter("Condition", T.pct(hp / 100.0), hp / 100.0, Ui.score_color(hp))]
	var owner: Dictionary = Cloud.map(w, p).get(int(i.id), {})
	if owner:
		out.append(_line("Rented by", owner.name))
	var j := Ops.job_of(w, p, int(i.id))
	if j:
		out.append(Ui.para(Ops.WHAT[j.what], {}, 14, Ui.BAD))
		var names := {0: "Whoever is free"}
		for e in Ops.crew(w):
			names[int(e.id)] = e.name
		out.append(Ui.field("Who repairs it", Ui.pick(names, int(j.who) if names.has(int(j.who)) else 0, func(k): Game.act(Ops.send(w, int(j.id), k) if k != 0 else "", "On the way." if k != 0 else ""))))
		out.append(Ui.button("Specialists ({cost})", func(): Game.act(Ops.experts(w, int(j.id)), "Repaired."), "", {"cost": T.money(Ops.expert_cost(w, j))}))
	return out

## What a piece of the energy system gives today.
static func _today(w: Dictionary, i: Dictionary, k: Dictionary, p: int) -> Array:
	var region: String = w.co.region if p == 0 else Centre.find(w, p).region
	var out := []
	if k.has("kwp"):
		out.append(_line("Gives today", "%s kWh" % T.dec(k.kwp * Energy.sun(region, int(w.day)) * 0.85 * Energy.effect_solar(w))))
		out.append(_line("Sun today", T.t("{n} hours", {"n": T.dec(Energy.sun(region, int(w.day)))})))
	if k.has("wind"):
		out.append(_line("Gives now", "%s kW" % T.kw(k.wind * Energy.wind(region, int(w.day)))))
	if k.has("kwh"):
		out.append(_line("Stores", "%s kWh" % T.num(k.kwh)))
	if k.has("air") or k.has("chilled") or k.has("liquid"):
		out.append(_line("Takes away", "%s kW" % T.num(k.get("air", k.get("chilled", k.get("liquid", 0.0))))))
	if k.has("cop"):
		out.append(_line("Heat for each kW of electricity", "%s kW" % T.dec(k.cop)))
	return out

# ---------- building ----------

static func _tools(app: App, w: Dictionary) -> Control:
	var b: Builder = app.world.builder
	var tabs := Ui.row([], 6)
	var free := app.size.x - 272.0
	var home: bool = app.world.place == Abode.HERE
	for t in TOOLS:
		if home and t[0] == "print":
			continue
		tabs.add_child(_press(app, t[0], t[1], func():
			var first: String = {"room": "living", "hole": "door", "item": "bed", "looks": "wall"}.get(t[0], "") if home else ({"room": "office", "hole": "door", "item": "desk", "print": "office4", "looks": "wall"} if _office(app) else {"room": "server", "hole": "door", "item": "pod", "print": "dc16", "looks": "wall"}).get(t[0], "")
			b.choose(t[0], first), b.tool == t[0], false, free < 980.0 and b.tool != t[0]))
	tabs.add_child(Ui.space())
	tabs.add_child(Ui.disabled(_press(app, "undo", "Undo", b.undo, false, false, free < 1150.0), "" if b._undo else "There is nothing to undo."))
	tabs.add_child(Ui.disabled(_press(app, "redo", "Redo", b.redo, false, false, free < 1150.0), "" if b._redo else "There is nothing to redo."))
	var shelf := Ui.row([], 8)
	var stage := int(w.co.stage) if not home else 99
	var rate: float = w.cfg.costs
	match b.tool:
		"room":
			for k in Build.ROOMS:
				if not Campus.belongs(b.draft, Build.ROOMS[k]):
					continue
				var r: Dictionary = Build.ROOMS[k]
				shelf.add_child(_card(app, r.name, T.t("{cost} a m²", {"cost": T.money(r.m2 * rate)}), r.text, func(): b.choose("room", k), b.option == k, _later(int(r.stage) > stage), func(c, box): _paint_room(c, box, k)))
		"hole":
			for k in Build.HOLES:
				var h: Dictionary = Build.HOLES[k]
				shelf.add_child(_card(app, h.name, T.money(h.price * rate), h.text, func(): b.choose("hole", k), b.option == k, "", func(c, box): _paint_hole(c, box, k)))
		"item":
			var here := Build.GROUPS.keys().filter(func(g): return g in ["home", "rest", "decor", "garden", "work", "way"] if home else g not in ["dc", "home"] if _office(app) else not g in ["work", "meet", "home"])
			var group: String = app.ui_state.get("shelf", "work")
			if not group in here:
				group = "home" if home else "work" if _office(app) else "dc"
			var names := {}
			for g in here:
				names[g] = Build.GROUPS[g]
			shelf.add_child(_groups(names, group, func(g): app.ui_state["shelf"] = g; app.redraw()))
			for k in Build.ITEMS:
				var i: Dictionary = Build.ITEMS[k]
				if i.group == group and not i.get("fixed", false) and Campus.belongs(b.draft, i) and _on_shelf(i):
					shelf.add_child(_card(app, i.name, T.money(i.price), i.text, func(): b.choose("item", k), b.option == k, Campus.offered(w, i) if not home else "", func(c, box): _paint_item(c, box, k)))
			app.thumbs.ask(Build.ITEMS.keys())
		"print":
			var set_: String = app.ui_state.get("prints", "wing")
			var sets := Build.PRINT_SETS.duplicate()
			sets["own"] = "Your own, and from friends"
			shelf.add_child(_groups(sets, set_, func(g): app.ui_state["prints"] = g; app.redraw()))
			for k in Build.BLUEPRINTS:
				var p: Dictionary = Build.BLUEPRINTS[k]
				if p.set != set_:
					continue
				if not Campus.belongs(b.draft, p) or not Campus.belongs(b.draft, Build.ROOMS[p.kind]) or not _on_shelf(p):
					continue
				shelf.add_child(_card(app, p.name, T.money(b.print_price(p)), "A finished room with everything in it.", func(): b.choose("print", k), b.option == k, Campus.offered(w, p), func(c, box): _paint_print(c, box, p)))
			if set_ == "own":
				shelf.add_child(_trade(app, b))
			for n in (b.draft.blueprints.size() if set_ == "own" else 0):
				var p: Dictionary = b.draft.blueprints[n]
				if not Campus.belongs(b.draft, p):
					continue
				shelf.add_child(_card(app, p.name, T.money(b.print_price(p)), "Your own blueprint.", func(): b.choose("print", str(n)), b.option == str(n), Campus.offered(w, p), func(c, box): _paint_print(c, box, p)))
		"looks":
			shelf.add_child(_groups({"wall": "Outer walls", "roof": "Roof", "sign": "Sign"}, b.option, func(g): b.choose("looks", g)))
			var table: Dictionary = {"wall": Style.WALLS, "roof": Style.ROOFS, "sign": Style.SIGNS}[b.option]
			var size := Style.outline(b.draft)
			for k in table:
				var x: Dictionary = table[k]
				var cost: float = x.price * rate * {"wall": size[0], "roof": size[1], "sign": 1}[b.option]
				shelf.add_child(_card(app, x.name, T.money(cost), "What the whole building looks like from outside. A beautiful one brings applicants, pictures and a little fame.", func(): b.change(func(c): return Style.set_part(c, b.option, k)), Style.of(b.draft)[b.option] == k, _later(int(x.get("stage", 0)) > stage), func(c, box): _paint_look(c, box, b.option, k)))
		_:
			shelf.add_child(Ui.para({"select": "Click on furniture or a room to choose it. Drag furniture to move it, R turns it, Delete removes it.", "wall": "Drag along the grid to draw a wall through a room. A wall from side to side makes two rooms.", "erase": "Click on furniture, a door, a window or an inner wall to remove it. Taking a wall away joins two rooms."}[b.tool], {}, 14, Ui.SOFT))
			shelf.custom_minimum_size.y = 40
	var roll := ScrollContainer.new()
	roll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	roll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	roll.custom_minimum_size.y = 40 if b.tool in ["select", "wall", "erase"] else 142
	roll.add_child(shelf)
	return _glass([tabs, roll], 0.0, 9)

## Old things are gone from the shop, and nobody has heard yet of what comes in many years.
static func _on_shelf(x: Dictionary) -> bool:
	return Era.year < x.get("until", 1e9) and Era.year > x.get("year", 0.0) - 8.0

## A few buttons that choose what lies on the shelf.
static func _groups(list: Dictionary, now: String, take: Callable) -> Control:
	var out := GridContainer.new()
	out.columns = 3 if list.size() > 6 else (2 if list.size() > 3 else 1)
	out.add_theme_constant_override("h_separation", 5)
	out.add_theme_constant_override("v_separation", 8)
	for g in list:
		var x := Ui.button(list[g], func(): take.call(g))
		x.custom_minimum_size = Vector2(98 if list.size() > 6 else 138, 40)
		x.add_theme_font_size_override("font_size", 13)
		for s in ["normal", "hover"]:
			x.add_theme_stylebox_override(s, Ui.box(Color("33241a") if g == now else Ui.RAISED, 6, Ui.ACCENT if g == now else Ui.EDGE, Vector2(8, 1)))
		out.add_child(x)
	out.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return out

static func _later(yes: bool) -> String:
	return "That opens at a later company stage." if yes else ""

## why: what keeps the company from buying it, or nothing
static func _card(app: App, name: String, price: String, text: String, action: Callable, on: bool, why: String, paint: Callable) -> Button:
	var locked := why != ""
	var b := Button.new()
	b.custom_minimum_size = Vector2(126, 132)
	b.set_meta("name", name)
	b.tooltip_text = T.t(text) if not locked else T.t(why)
	b.disabled = locked
	b.pressed.connect(action)
	for k in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(k, Ui.box(Color("33241a") if on else (Ui.RAISED if k != "hover" else Color("1c2937")), 8, Ui.ACCENT if on else Ui.LINE, Vector2(6, 6), 2 if on else 1))
	b.draw.connect(func():
		paint.call(b, Rect2(6, 6, 114, 76))
		var c := Ui.INK if not locked else Ui.FAINT
		var y := 98.0
		for line in _lines(T.t(name), 112.0):
			b.draw_string(Ui.body, Vector2(7, y), line, HORIZONTAL_ALIGNMENT_LEFT, 113, 12, c)
			y += 14.0
		b.draw_string(Ui.bold, Vector2(7, 126), price if not locked else T.t("locked"), HORIZONTAL_ALIGNMENT_LEFT, 113, 12, Ui.LINK if not locked else Ui.FAINT))
	return b

## At most two lines of a name.
static func _lines(s: String, wide: float) -> Array:
	var out := [""]
	for word in s.split(" "):
		var next: String = (out[-1] + " " + word).strip_edges()
		if Ui.body.get_string_size(next, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x > wide and out[-1] != "" and out.size() < 2:
			out.append(word)
		else:
			out[-1] = next
	return out

static func _paint_item(c: Control, box: Rect2, kind: String) -> void:
	if Thumbs.pictures.has(kind):
		c.draw_texture_rect(Thumbs.pictures[kind], box, false, Color(1, 1, 1, 0.35) if c.disabled else Color.WHITE)
	else:
		Icons.draw(c, "item", box.get_center() - Vector2(14, 14), 28.0, Ui.FAINT)

static func _paint_room(c: Control, box: Rect2, kind: String) -> void:
	var r := Rect2(box.position + Vector2(20, 14), Vector2(74, 50))
	c.draw_rect(r, Building.FLOOR_COLOR[kind].darkened(0.1 if not c.disabled else 0.6))
	c.draw_rect(r, Color(Build.ROOMS[kind].wall).lightened(0.1), false, 5.0)
	c.draw_rect(Rect2(r.position + Vector2(30, r.size.y - 3), Vector2(15, 6)), Building.FLOOR_COLOR[kind].darkened(0.1))

static func _paint_hole(c: Control, box: Rect2, kind: String) -> void:
	var m := box.get_center()
	var frame := Color("c9d2db")
	match kind:
		"door", "glass":
			c.draw_rect(Rect2(m + Vector2(-16, -30), Vector2(32, 62)), Color("8c7867") if kind == "door" else Color("5b8ea6", 0.5))
			c.draw_rect(Rect2(m + Vector2(-16, -30), Vector2(32, 62)), frame if kind == "door" else Color("3a4650"), false, 3.0)
			c.draw_circle(m + Vector2(10, 4), 2.0, Color.WHITE)
		"gate":
			for k in 6:
				c.draw_rect(Rect2(m + Vector2(-30, -28 + k * 10), Vector2(60, 8)), Color("9aa3ab"))
		_:
			var r := Rect2(m + Vector2(-22, -22), Vector2(44, 44)) if kind == "window" else Rect2(m + Vector2(-30, -30), Vector2(60, 62))
			c.draw_rect(r, Color("6fb0cc", 0.45))
			c.draw_rect(r, frame if kind == "window" else Color("3a4650"), false, 3.0)
			if kind == "window":
				c.draw_line(Vector2(m.x, r.position.y), Vector2(m.x, r.end.y), frame, 2.0)

static func _paint_print(c: Control, box: Rect2, p: Dictionary) -> void:
	var k: float = minf((box.size.x - 14.0) / p.size[0], (box.size.y - 14.0) / p.size[1])
	var at := box.get_center() - Vector2(p.size[0], p.size[1]) * k / 2.0
	c.draw_rect(Rect2(at, Vector2(p.size[0], p.size[1]) * k), Color("12304a"))
	for q in Campus.parts_of(p):
		var from: Vector2 = at + Vector2(q.x, q.z) * k
		if p.has("parts"):
			c.draw_rect(Rect2(from, Vector2(q.size[0], q.size[1]) * k), Color("1d4a70"))
			c.draw_rect(Rect2(from, Vector2(q.size[0], q.size[1]) * k), Color("9fd0ff"), false, 1.0)
		for i in q.items:
			var s := Campus.size_of(i[0], int(i[3]))
			c.draw_rect(Rect2(from + Vector2(i[1], i[2]) * k + (Vector2.ZERO if p.has("parts") else Vector2.ONE), Vector2(s) * k - Vector2.ONE * (0.5 if p.has("parts") else 2.0)), Color("7fb6e6"), false, 1.0)
	c.draw_rect(Rect2(at, Vector2(p.size[0], p.size[1]) * k), Color("9fd0ff"), false, 2.0)

static func _bill(app: App, w: Dictionary) -> Control:
	var b: Builder = app.world.builder
	var home: bool = app.world.place == Abode.HERE
	var cash: float = w.abode.purse if home else w.fin.cash
	# what matters most stays on top and in view, however long the bill gets
	var top := [Ui.strong("Building plan", {}, 16)]
	if b.dirty():
		top.append(Ui.row([Ui.grow(Ui.strong("Together")), Ui.strong(T.money(b.bill.total), {}, 17, Ui.INK if cash >= b.bill.total else Ui.BAD)]))
	if home:
		top.append(_line("Your own purse", T.money(cash)))
	if b.trouble:
		top.append(Ui.para(b.trouble[0], b.trouble[1], 13, Ui.BAD))
	elif b.dirty() and cash < b.bill.total:
		top.append(Ui.para("There isn't enough cash for that." if not home else "Your own purse isn't full enough for that.", {}, 13, Ui.BAD))
	top.append(Ui.row([Ui.disabled(Ui.button("Order the work", func(): app.finish_building(), "main"), "" if b.dirty() else "Change something first."), Ui.button("Leave", func(): app.leave_building())], 8))
	top.append(Ui.rule())
	var rows := []
	var pick := _picked(app, w)
	if pick:
		rows.append_array(pick)
		rows.append(Ui.rule())
	if app.world.level == Campus.floors(b.draft):
		rows.append(Ui.soft("Nothing stands here yet. Draw a room over the rooms below; the first one gets stairs.", {}, 13) if app.world.level < Campus.most_floors(b.draft, int(w.co.stage)) else Ui.soft("This is the roof: the place for solar panels.", {}, 13))
	elif b.bill.lines.is_empty():
		rows.append(Ui.soft("Nothing is changed yet. You pay when you order the work, and not before.", {}, 13))
	var after := Campus.measure(b.draft) if b.dirty() and b.draft.items.size() < 400 else {}
	if home:
		var then := Abode.judge(b.draft)
		rows.append(_line("Cosiness", "%s → %s" % [T.dec(Abode.cosy(w), 0), T.dec(then.cosy, 0)] if b.dirty() else T.dec(then.cosy, 0)))
		if then.missing:
			rows.append(Ui.soft("Still missing: {what}", {"what": ", ".join(then.missing.map(func(k): return T.t(Build.ITEMS[k].name)))}, 12))
	elif not _office(app):
		var now: Dictionary = Centre.find(w, app.world.place).fx
		var then := after if after else (Campus.measure(b.draft) if b.dirty() else now)
		rows.append(_line("Room for graphics cards", "%s → %s" % [T.num(Centre.powered(now) * Build.RACK_CARDS), T.num(Centre.powered(then) * Build.RACK_CARDS)] if b.dirty() else T.num(Centre.powered(now) * Build.RACK_CARDS)))
		rows.append(Ui.soft("With every place taken by the strongest cards you can buy", {}, 12))
		rows.append_array(_supplies(w, then, app.world.place, true))
		rows.append_array(_plants(now, then))
	elif after:
		var was: Dictionary = w.campus.fx if app.world.place == 0 else Centre.find(w, app.world.place).fx
		rows.append(_line("Workstations", "%d → %d" % [int(w.infra.desks) if app.world.place == 0 else int(was.desks), after.desks + int(b.draft.get("away", {}).get("desks", 0))]))
		rows.append(_line("Comfort at the desks", "%s → %s" % [T.dec(was.comfort, 0), T.dec(after.comfort, 0)]))
		if after.halls:
			rows.append_array(_supplies(w, after, 0) if app.world.place == 0 else [])
		rows.append_array(_plants(was, after))
	if b.bill.lines:
		rows.append(Ui.rule())
	for l in b.bill.lines:
		rows.append(Ui.row([Ui.grow(Ui.text(l[0], l[1], 13, Ui.SOFT)), Ui.text(("+" if l[2] < 0.0 else "") + T.money(absf(l[2])), {}, 13, Ui.INK if l[2] > 0.0 else Ui.GOOD)], 6))
	if b.tool == "select" and not pick and not home:
		rows.append(Ui.rule())
		rows.append(Ui.strong("Land next door", {}, 14))
		if b.draft.offers.is_empty():
			rows.append(Ui.soft("The company owns all land around it.", {}, 13))
		for k in b.draft.offers.size():
			var o: Dictionary = b.draft.offers[k]
			rows.append(Ui.row([Ui.grow(Ui.text(["East", "West", "North"][0 if o.rect[0] > 0 else (1 if o.rect[0] < 0 else 2)], {}, 13)), Ui.text("%s m²" % T.num(o.rect[2] * o.rect[3]), {}, 13, Ui.SOFT), Ui.disabled(Ui.button("Buy ({cost})", func(): app.buy_land(k), "", {"cost": T.money(Campus.land_price(w, o, app.world.place))}), "That land is offered at a later company stage." if int(o.stage) > int(w.co.stage) else "")], 6))
	var list := Ui.col(rows, 6)
	var roll := Ui.scroll(list)
	# as tall as its content, as long as the window has room above the tools
	var most := maxf(90.0, app.size.y - 62.0 - (app.guide.height() if app.guide else 0.0) - 226.0 - 36.0 - (150.0 if not b.trouble else 190.0))
	var fit := func(): roll.custom_minimum_size.y = minf(most, list.get_combined_minimum_size().y)
	list.minimum_size_changed.connect(fit)
	list.resized.connect(fit)
	return _glass(top + [roll], 322.0, 8)

## Power stations and batteries of a plan, where it has any.
static func _plants(now: Dictionary, then: Dictionary) -> Array:
	var out := []
	for x in [["kwp", "Solar panels", "kW"], ["wind", "Wind turbines", "kW"], ["steady", "Reactor", "kW"], ["kwh", "Batteries", "kWh"]]:
		var a: float = now.get(x[0], 0.0)
		var b: float = then.get(x[0], 0.0)
		if a > 0.0 or b > 0.0:
			out.append(_line(x[1], "%s %s" % [T.kw(b), x[2]] if a == b else "%s → %s %s" % [T.kw(a), T.kw(b), x[2]]))
	return out

## What can be done with the furniture or room chosen in building mode.
static func _picked(app: App, w: Dictionary) -> Array:
	var b: Builder = app.world.builder
	var id := int(app.world.chosen.id)
	match app.world.chosen.kind:
		"item":
			var i := Campus.item(b.draft, id)
			if i:
				return [Ui.strong(Build.ITEMS[i.kind].name, {}, 14), Ui.row([Ui.button("Turn", b.turn_chosen), Ui.button("Remove", b.remove_chosen, "danger")], 8)]
		"room":
			var r := Campus.room(b.draft, id)
			if r:
				var kinds := {}
				for k in Build.ROOMS:
					if Campus.belongs(b.draft, Build.ROOMS[k]) and (int(Build.ROOMS[k].stage) <= int(w.co.stage) or k == r.kind or app.world.place == Abode.HERE):
						kinds[k] = Build.ROOMS[k].name
				return [Ui.strong("{room}, {n} m²", {"room": Campus.label(b.draft, r), "n": r.cells.size()}, 14),
					Ui.field("Kind of room", Ui.pick(kinds, r.kind, func(k): b.change(func(c): return Campus.set_kind(c, id, k, int(w.co.stage) if app.world.place != Abode.HERE else 99)))),
					Ui.field("Name", Ui.entry(r.name, func(s): b.rename(id, s), "From its use")),
					Ui.field("Colour of the walls", _swatches(r.get("paint", ""), func(k): b.change(func(c): return Style.paint(c, id, k)))),
					Ui.field("What is on the floor", Ui.pick(Style.TILES, r.get("tiles", ""), func(k): b.change(func(c): return Style.lay(c, id, k)))),
					Ui.row([Ui.button("Save as blueprint", func():
						var name: String = Campus.label(b.draft, Campus.room(b.draft, id))
						b.keep(Campus.copy_room(b.draft, id, name))
						Game.said.emit(T.t("The blueprint is saved."), false)), Ui.button("Demolish", b.remove_chosen, "danger")], 8)]
	return []

## Plans travel as a line of text: out through the clipboard, and in again.
static func _trade(app: App, b: Builder) -> Control:
	var many: int = b.draft.blueprints.size()
	var out := Ui.col([Ui.button("Take over a friend's plan", func(): _bring(app, b), "main"), Ui.button("This whole floor as a plan", func():
		var p := Share.floor_print(b.draft, app.world.level, T.t("Floor of {company}", {"company": Game.w.co.name}))
		if p.is_empty():
			Game.said.emit(T.t("There is nothing on this floor that could be copied."), true)
			return
		b.keep(p)
		Game.said.emit(T.t("The blueprint is saved."), false)
		app.redraw())], 6)
	if many:
		var names := {}
		for i in many:
			names[i] = b.draft.blueprints[i].name
		var f: Dictionary = app.ui_state.get_or_add("trade", {"n": many - 1})
		f.n = clampi(int(f.n), 0, many - 1)
		out.add_child(Ui.row([Ui.grow(Ui.pick(names, int(f.n), func(k): f.n = k)), Ui.button("Copy its code", func():
			DisplayServer.clipboard_set(Share.pack(b.draft.blueprints[int(f.n)]))
			Game.said.emit(T.t("The code is in the clipboard. Send it to a friend."), false))], 6))
	out.custom_minimum_size.x = 330
	return out

static func _bring(app: App, b: Builder) -> void:
	var f := {"code": DisplayServer.clipboard_get() if DisplayServer.clipboard_get().strip_edges().begins_with(Share.HEAD) else ""}
	app.dialog("A friend's plan", func(a: App, box: VBoxContainer):
		var got := Share.unpack(f.code) if f.code != "" else {"error": "", "print": {}}
		box.add_child(Ui.para("Paste the code you were sent. It begins with {head}.", {"head": Share.HEAD}))
		box.add_child(Ui.entry(f.code, func(s): f.code = s; a.redraw_dialog(), Share.HEAD + "…"))
		if got.error != "":
			box.add_child(Ui.para(got.error, {}, 14, Ui.BAD))
		elif got.print:
			var p: Dictionary = got.print
			box.add_child(Ui.row([Ui.grow(Ui.col([Ui.strong(p.name), Ui.soft("{w} × {d} m, {n} rooms, {k} pieces", {"w": p.size[0], "d": p.size[1], "n": Campus.parts_of(p).size(), "k": Campus.parts_of(p).reduce(func(s, x): return s + x.items.size(), 0)})], 0)), Ui.text(T.money(b.print_price(p)), {}, 15, Ui.SOFT), Ui.button("Take it over", func():
				b.keep(p)
				a.ui_state["prints"] = "own"
				a.close_dialog()
				Game.said.emit(T.t("The blueprint is saved."), false)
				a.redraw(), "main")], 12)), 620.0)

## Colours to choose from; the first one is the usual one.
static func _swatches(now: String, take: Callable) -> Control:
	var out := []
	for k in Style.PAINTS:
		var x := Button.new()
		x.custom_minimum_size = Vector2(22, 22)
		x.tooltip_text = T.t("As usual") if k == "" else ""
		x.pressed.connect(func(): take.call(k))
		x.draw.connect(func():
			var r := Rect2(Vector2(2, 2), x.size - Vector2(4, 4))
			x.draw_rect(r, Color(k) if k != "" else Ui.RAISED)
			if k == "":
				x.draw_line(r.position, r.end, Ui.SOFT, 1.5, true)
			if k == now:
				x.draw_rect(r.grow(1.5), Ui.ACCENT, false, 2.0))
		for q in ["normal", "hover", "pressed", "focus"]:
			x.add_theme_stylebox_override(q, StyleBoxEmpty.new())
		out.append(x)
	return Ui.flow(out, 2)

static func _paint_look(c: Control, box: Rect2, part: String, k: String) -> void:
	var r := box.grow(-8)
	var wall: Color = Color(Style.WALLS[k].color) if part == "wall" and Style.WALLS[k].color != "" else Color(Game.w.co.color)
	match part:
		"wall":
			c.draw_rect(r, wall)
			var line := wall.darkened(0.28) if wall.get_luminance() > 0.06 else wall.lightened(0.16)
			match k:
				"white": # plaster
					for i in 40:
						c.draw_circle(r.position + Vector2(absi(hash([k, i])) % int(r.size.x - 4) + 2, absi(hash([i, k])) % int(r.size.y - 4) + 2), 1.0 + i % 3, Color(line, 0.10), true, -1.0, true)
				"wood", "dark": # boards and sheets that stand
					var wide := 7 if k == "wood" else 15
					for x in range(0, int(r.size.x), wide):
						if k == "wood":
							c.draw_rect(Rect2(r.position + Vector2(x, 0), Vector2(minf(wide, r.size.x - x), r.size.y)), wall.lightened(0.05 * (absi(hash(x)) % 3)).darkened(0.05 * (absi(hash(-x)) % 3)))
						c.draw_line(r.position + Vector2(x, 0), r.position + Vector2(x, r.size.y), line, 1.0 if k == "wood" else 2.0)
				"leaf":
					for i in 120:
						c.draw_circle(r.position + Vector2(absi(hash([k, i])) % int(r.size.x - 6) + 3, absi(hash([i, k])) % int(r.size.y - 6) + 3), 2.0 + i % 3, wall.darkened(0.08 * (i % 5)) if i % 3 else wall.lightened(0.16), true, -1.0, true)
				_:
					var stone: Vector2i = {"brick": Vector2i(13, 5), "sand": Vector2i(30, 14), "own": Vector2i(34, 19)}.get(k, Vector2i(22, 9))
					for y in range(0, int(r.size.y), stone.y):
						c.draw_line(r.position + Vector2(0, y), r.position + Vector2(r.size.x, y), line, 1.0)
						for x in range(0 if k == "own" else (y / stone.y % 2) * stone.x / 2, int(r.size.x), stone.x):
							c.draw_line(r.position + Vector2(x, y), r.position + Vector2(x, minf(y + stone.y, r.size.y)), line, 1.0)
		"roof":
			c.draw_rect(r, {"plain": Color("868b90"), "white": Color("d9dcdd"), "lawn": Color("5c8443"), "deck": Color("9c7350")}[k])
			for i in 9:
				var p := r.position + Vector2(absi(hash([k, i])) % int(r.size.x - 12) + 6, absi(hash([i, k])) % int(r.size.y - 12) + 6)
				if k == "lawn": c.draw_circle(p, 4.0 + i % 3, Color("7db35f") if i % 3 else Color("e0526a"))
				if k == "deck" and i < 4: c.draw_circle(p, 7.0, [Ui.ACCENT, Color("f0ece2")][i % 2])
		"sign":
			if k == "none":
				c.draw_line(r.position + r.size * 0.3, r.position + r.size * 0.7, Ui.SOFT, 2.0, true)
				return
			var bar := Rect2(r.position + Vector2(0, r.size.y * (0.45 if k == "board" else 0.1)), Vector2(r.size.x, r.size.y * 0.38))
			if k == "light": c.draw_rect(bar.grow(5), Color(wall, 0.35))
			c.draw_rect(bar, Color("242b34"))
			c.draw_circle(bar.position + Vector2(bar.size.y * 0.5, bar.size.y * 0.5), bar.size.y * 0.3, wall)
			c.draw_rect(Rect2(bar.position + Vector2(bar.size.y, bar.size.y * 0.38), Vector2(bar.size.x - bar.size.y * 1.3, bar.size.y * 0.24)), Color.WHITE)
			c.draw_rect(Rect2(r.position + Vector2(r.size.x * 0.12, r.size.y * 0.5), Vector2(r.size.x * 0.76, r.size.y * 0.5)) if k != "board" else Rect2(bar.position + Vector2(8, bar.size.y), Vector2(4, r.size.y * 0.17)), Color("77808f"))
