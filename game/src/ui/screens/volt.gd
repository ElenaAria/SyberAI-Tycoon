class_name Volt
extends RefCounted
## The energy screen: what the company draws, makes, stores and pays for, how
## warm its server rooms are, and every contract about electricity.

const SUN := Color("f2b632")
const STORE := Color("9887ef")
const LINE := Color("4f9df0")

static func warmth(t: float) -> Color:
	return Ui.GOOD if t <= Energy.WARM else (Ui.AMBER if t <= 33.0 else Ui.BAD)

static func energy(app: App, w: Dictionary) -> Control:
	var s := Energy.state(w)
	var b := Energy.bill(w)
	var part: float = b.own / b.load if b.load > 0.0 else 0.0
	var it: float = s.it
	var page := Ui.col([Screens.head("Energy", "Every watt a machine draws turns into heat, and the heat has to be carried out again. Both cost electricity."),
		Ui.figures([["Drawn right now", "%s kW" % T.kw(s.draw), T.t("machines {n} kW", {"n": T.kw(it)})], ["Hottest room", T.degrees(s.temp), T.t("slower above {n}", {"n": T.degrees(Energy.WARM)})],
			["Electricity a month", T.money(b.cost * Energy.HOURS / 24.0), "%s kWh" % T.short(b.load * Energy.HOURS / 24.0)], ["Earned with energy", T.money(b.income * Energy.HOURS / 24.0), T.t("a month")],
			["Own electricity", T.pct(part), T.t("clean: {n}", {"n": T.pct(b.green)})], ["Price of a kWh", "%s cr" % T.dec(Energy.market(w, w.co.region), 3), T.t("on the market today")]])], 16)
	page.add_child(Screens.two(Ui.section("A day like this", [_day(w), Ui.soft("What the panels give and nobody needs goes into batteries first, and then to the grid.", {}, 13)]), Ui.section("Price and bill", [_past(w)]), 1.35))
	page.add_child(Ui.section("Buildings and server rooms", _buildings(app, w)))
	page.add_child(Screens.two(Ui.section("Electricity contract of the office", _tariffs(app, w)), Ui.section("Make your own", _own(app, w, b)), 1.1))
	page.add_child(Ui.section("Agreements with the grid operator", _grid(app, w)))
	if int(w.co.stage) >= 2:
		page.add_child(Screens.two(Ui.section("Partner parks", _partners(app, w)), Ui.section("Parks of your own", _parks(app, w))))
	return page

## Four lines over 24 hours: what is needed, and where it comes from.
static func _day(w: Dictionary) -> Control:
	var need := []
	var own := []
	var store := []
	var grid := []
	var b := Energy.bill(w)
	var load: float = b.load / 24.0
	var panels := 0.0
	var flat := 0.0
	var back := 0.0
	for p in b.by:
		panels += b.by[p].panels
		flat += (b.by[p].turbines + b.by[p].steady) / 24.0
		back += b.by[p].back + b.by[p].shift
	for h in 25:
		var bright := maxf(0.0, sin(PI * (h - 6.0) / 13.0)) if h >= 6 and h <= 19 else 0.0
		var made: float = panels * bright / 8.28 + flat
		var out: float = back / 15.0 if bright <= 0.25 else 0.0
		need.append(load)
		own.append(made)
		store.append(out)
		grid.append(maxf(0.0, load - made - out))
	var all := [{"name": "Needed", "color": Ui.SOFT, "points": need, "dash": true}, {"name": "Own electricity", "color": SUN, "points": own, "fill": true}, {"name": "From batteries", "color": STORE, "points": store}, {"name": "From the grid", "color": LINE, "points": grid}]
	return Chart.lines(all.filter(func(s): return s.points.max() > 0.0),
		range(25).map(func(h): return "%02d:00" % (h % 24)), func(v): return "%s kW" % T.kw(v), 190.0)

static func _past(w: Dictionary) -> Control:
	var h: Array = w.energy.history.slice(-36)
	return Ui.col([Chart.lines([{"name": "Bill", "color": Ui.SERIES[0], "points": h.map(func(x): return x.cost)}, {"name": "Earned", "color": Ui.GOOD, "points": h.map(func(x): return x.income)}], Screens.month_labels(h), T.money, 110.0),
		Chart.lines(Screens.one("Price of a kWh", h.map(func(x): return x.price), LINE), Screens.month_labels(h), func(v): return "%s cr" % T.dec(v, 3), 80.0)], 6)

static func _buildings(app: App, w: Dictionary) -> Array:
	var rows := []
	var out := []
	for p in Energy.state(w).places:
		var o := Energy.place(w, p)
		var full: float = o.need / maxf(0.001, o.supply)
		rows.append([Ui.strong(Centre.title(w, p), {}, 14), Ui.meter("", "%s / %s kW" % [T.kw(o.draw), T.num(o.supply)], full, Ui.GOOD if full < 0.85 else (Ui.AMBER if full <= 1.0 else Ui.BAD)), T.dec(o.pue, 2) if o.it > 1.0 else "–", T.kw(o.cooling), Ui.chip(T.degrees(o.temp), warmth(o.temp)),
			Ui.button("Go there", func(): app.visit(p), "link")])
	out.append(Ui.table([["Building", 1.5], ["Drawn, of what the line carries", 1.8], ["PUE", 0.5, true], ["Cooling, kW", 0.8, true], ["", 0.7], ["", 0.7]], rows))
	var halls := []
	for p in Energy.state(w).places:
		var c := Centre.plan(w, p)
		for h in Energy.place(w, p).halls:
			var r := Campus.room(c, int(h.id))
			if r.is_empty():
				continue
			halls.append([Ui.strong(Campus.label(c, r), {}, 13), Centre.title(w, p), "%d m²" % h.m2, "%s kW" % T.kw(h.heat), "%s kW" % T.kw(h.can), T.kw(h.it / maxf(1.0, h.load)), T.pct(h.work), Ui.chip(T.degrees(h.temp), warmth(h.temp))])
	if halls:
		out.append(Ui.table([["Server room", 1.3], ["Building", 1.4], ["Size", 0.6, true], ["Heat", 0.7, true], ["Cooling", 0.7, true], ["kW in each rack", 0.9, true], ["Speed", 0.6, true], ["Temperature", 0.8]], halls.slice(0, 14)))
	out.append(Ui.soft("PUE is all electricity divided by what the machines use: 1.0 would be perfect. A room without enough cooling gets hot, its cards slow down, switch off and may burn.", {}, 13))
	var hot := Energy.trouble_with(w, w.infra.gpus, Energy.WARM)
	if hot:
		out.append(Ui.row([Ui.grow(Ui.para(hot[0], hot[1], 14, Ui.BAD)), Ui.button("Build what is missing", func(): prepare(app, w, w.infra.gpus), "main")], 12))
	return out

## Works out what a number of cards needs, shows the price and builds it.
static func prepare(app: App, w: Dictionary, gpus: Dictionary, then := Callable()) -> void:
	var cost := Energy.fit_price(w, gpus)
	var why := Energy.trouble_with(w, gpus, Energy.WARM)
	if why.is_empty() or then.is_valid() and Energy.trouble_with(w, gpus).is_empty():
		if then.is_valid(): then.call()
		return
	if cost < 0.0:
		Game.said.emit(T.t("There is no space for more cooling in those rooms. Change the building yourself."), true)
		return
	app.dialog("More cooling or a stronger line", func(a: App, b: VBoxContainer):
		b.add_child(Ui.para(why[0], why[1]))
		b.add_child(Ui.para("The company can build what is missing in {place} for about {cost}.", {"place": why[1].place, "cost": T.money(cost)}))
		b.add_child(Ui.row([Ui.button("Build it", func():
			a.close_dialog()
			if Game.act(Energy.fit_out(w, gpus), "The rooms are ready.") and then.is_valid():
				then.call(), "main"), Ui.button("Plan it myself", func(): a.close_dialog(); a.visit(int(why[2])))])), 520.0)

static func _tariffs(app: App, w: Dictionary) -> Array:
	var e: Dictionary = w.energy
	var now: Dictionary = Energy.TARIFFS[e.tariff]
	var out := [Ui.row([Ui.grow(Ui.strong(now.name, {}, 16)), Ui.text("%s cr / kWh" % T.dec(Energy.price(w, 0), 3), {}, 15, Ui.INK, Ui.bold)]), Ui.soft("Until {date}", {"date": T.day(int(e.until))}, 13) if int(e.until) > 0 else Ui.soft("No term: you can change every day.", {}, 13), Ui.rule()]
	for id in Energy.TARIFFS:
		var t: Dictionary = Energy.TARIFFS[id]
		if id == e.tariff and (int(e.until) == 0 or int(e.until) - int(w.day) > 60) or not Era.open(t):
			continue
		var each: float = Energy.market(w, w.co.region) * t.factor
		var say: String = "%s cr" % T.dec(each, 3) if id != "night" else T.t("{a} by day, {b} at night", {"a": T.dec(each * t.day, 3), "b": T.dec(each * t.night, 3)})
		out.append(Ui.row([Ui.grow(Ui.col([Ui.row([Ui.grow(Ui.strong(t.name, {}, 14)), Ui.text(say, {}, 13)]), Ui.soft(t.text, {}, 13)], 0)), Ui.disabled(Ui.button("Extend" if id == e.tariff else "Choose", func(): _sign(app, w, id)), "" if Energy.tariff_open(w, id) else "That contract isn't offered to your company yet.")], 12))
	return out

static func _sign(app: App, w: Dictionary, id: String) -> void:
	var fee := Energy.leave_fee(w) if id != w.energy.tariff else 0.0
	if fee <= 0.0:
		Game.act(Energy.set_tariff(w, id), "The contract is signed.")
	else:
		app.confirm("Leave the contract early?", "The present contract still runs until {date}. Leaving it costs {fee}.", "Leave it", func(): Game.act(Energy.set_tariff(w, id), "The contract is signed."), {"date": T.day(int(w.energy.until)), "fee": T.money(fee)})

static func _own(app: App, w: Dictionary, b: Dictionary) -> Array:
	var kwp := 0.0
	var wind := 0.0
	var kwh := 0.0
	var made := 0.0
	for p in Energy.state(w).places:
		var fx: Dictionary = w.campus.fx if p == 0 else Centre.find(w, p).fx
		kwp += fx.get("kwp", 0.0)
		wind += fx.get("wind", 0.0) + fx.get("steady", 0.0)
		kwh += fx.get("kwh", 0.0)
		made += b.by[p].panels + b.by[p].turbines + b.by[p].steady
	var c: Dictionary = Energy.CLIMATE[w.co.region]
	var out := [Ui.meter("Used in your own buildings", "%s kWh %s" % [T.num(b.own), T.t("a day")], b.own / maxf(1.0, b.load), SUN),
		Ui.table([["", 1.6], ["", 1.0, true]], [[T.t("Solar panels"), "%s kW" % T.kw(kwp)], [T.t("Wind and other power stations"), "%s kW" % T.kw(wind)], [T.t("Batteries"), "%s kWh" % T.num(kwh)], [T.t("Made on an ordinary day"), "%s kWh" % T.num(made)], [T.t("Saved a month"), T.money(b.saved * Energy.HOURS / 24.0)], [T.t("Sold a month"), "%s kWh" % T.num(b.sold * Energy.HOURS / 24.0)]]),
		Ui.soft("The sun shines {a} hours a day here, and wind turbines reach {b} of their power.", {"a": T.dec(c.sun), "b": T.pct(c.wind)}, 13)]
	var roof := Energy.roof_offer(w, 0)
	if roof.n > 0:
		out.append(Ui.row([Ui.button("Cover the office roof: {n} panels, {cost}", func(): Game.act(Energy.cover_roof(w, 0), "The panels are on the roof."), "main", {"n": roof.n, "cost": T.money(roof.cost)})]))
		out.append(Ui.soft("Pays for itself in about {n} years.", {"n": T.dec(roof.years)}, 13))
	out.append(Ui.button("Place panels, batteries and turbines yourself", func():
		app.ui_state["shelf"] = "energy"
		app.visit(0)
		app.start_building()
		app.world.builder.choose("item", ""), "link"))
	return out

static func _grid(app: App, w: Dictionary) -> Array:
	var out := [Ui.para("No data centre is connected without an agreement. It says how many kilowatts you may draw in a region, what they cost, and that you pay for the line every month whether you use it or not. Whoever draws more pays two and a half times the price.", {}, 14)]
	var rows := []
	var used := {}
	for s in Centre.open(w):
		used[s.region] = used.get(s.region, 0.0) + Energy.place(w, int(s.id)).draw
	for d in w.energy.deals:
		if d.kind == "grid":
			rows.append([Ui.strong(Energy.GRID[d.type].name, {}, 14), C.REGIONS[d.region].name, "%s kW" % T.num(d.kw), "%s cr" % T.dec(d.rate, 3), T.money(d.kw * d.month), Ui.chip("In {n} days", Ui.AMBER, {"n": int(d.ready) - int(w.day)}) if int(w.day) < int(d.ready) else Ui.text(T.t("until {date}", {"date": T.day(int(d.until))}), {}, 13, Ui.SOFT)])
	if rows:
		out.append(Ui.table([["Agreement", 1.6], ["Region", 1.2], ["Power", 0.9, true], ["Price of a kWh", 0.9, true], ["Line, a month", 0.9, true], ["", 1.1]], rows))
		for r in used:
			out.append(Ui.meter(T.t("Drawn in {region}", {"region": "=" + C.REGIONS[r].name}), "%s / %s kW" % [T.num(used[r]), T.num(Energy.booked(w, r))], used[r] / maxf(1.0, Energy.booked(w, r)), Ui.GOOD if used[r] <= Energy.booked(w, r) else Ui.BAD))
	if int(w.co.stage) < 2:
		out.append(Ui.soft("Your company isn't at the stage for data centres yet.", {}, 13))
		return out
	var places := {}
	for r in w.infra.regions:
		places[r] = C.REGIONS[r].name
	var f: Dictionary = app.ui_state.get_or_add("grid", {"region": w.co.region})
	var pick := Ui.pick(places, f.region, func(k): f.region = k; app.redraw())
	pick.custom_minimum_size.x = 190
	out.append(Ui.rule())
	out.append(Ui.row([Ui.strong("New agreement in", {}, 14), pick, Ui.space()], 10))
	out.append_array(_offers(w, f.region))
	return out

## What the grid operator offers in a region.
static func _offers(w: Dictionary, region: String, least := 0.0, then := Callable()) -> Array:
	var out := []
	for id in Energy.GRID:
		var g: Dictionary = Energy.GRID[id]
		if g.kw < least:
			continue
		out.append(Ui.row([Ui.grow(Ui.col([Ui.strong("{name}: {kw} kW", {"name": "=" + g.name, "kw": T.num(g.kw)}, 14), Ui.soft("{text} {rate} cr a kWh, {month} a month for the line, connected in {days} days.", {"text": "=" + g.text, "rate": T.dec(Energy.market(w, region) * g.factor, 3), "month": T.money(g.kw * g.month * w.cfg.costs), "days": int(g.wait)}, 13)], 0)),
			Ui.disabled(Ui.button("Sign ({cost})", func():
				if Game.act(Energy.sign_grid(w, id, region), "The agreement is signed.") and then.is_valid():
					then.call(), "", {"cost": T.money(g.setup * w.cfg.costs)}), Energy.grid_problem(w, id, region))], 12))
	return out

## Asked for where a data centre is ordered: the agreements that are large enough for it.
static func agree(app: App, w: Dictionary, region: String, kw: float) -> void:
	var least := Energy.promised(w, region) + kw - Energy.booked(w, region, true)
	app.dialog("Agreement with the grid operator", func(a: App, b: VBoxContainer):
		b.add_child(Ui.para("This building needs a line for {kw} kW more in {region}. The agreement runs for {n} years. It costs money every month, used or not.", {"kw": T.num(least), "region": "=" + C.REGIONS[region].name, "n": Energy.GRID_YEARS}))
		for x in _offers(w, region, least, a.close_dialog):
			b.add_child(x), 720.0)

static func _partners(app: App, w: Dictionary) -> Array:
	var out := []
	for d in w.energy.deals:
		if d.kind == "partner":
			out.append(Ui.soft("{kw} kW for {rate} cr a kWh, until {date}", {"kw": T.num(d.kw), "rate": T.dec(d.rate, 3), "date": T.day(int(d.until))}))
	var f: Dictionary = app.ui_state.get_or_add("partner", {"kw": maxf(10.0, snappedf(Energy.state(w).draw * 0.6, 10.0))})
	out.append(Ui.field("Power in kW, day and night", Ui.number(f.kw, 10, 1e6, maxf(10.0, snappedf(f.kw * 0.1, 10.0)), func(v): f.kw = v; app.redraw()), T.t("Your company draws {n} kW now.", {"n": T.kw(Energy.state(w).draw)})))
	for id in Energy.PARTNER:
		var x: Dictionary = Energy.PARTNER[id]
		if Era.open(x):
			out.append(Ui.row([Ui.grow(Ui.col([Ui.strong(x.name, {}, 14), Ui.soft(x.text, {}, 13), Ui.text("{rate} cr a kWh, {month} a month", {"rate": T.dec(Energy.market(w, w.co.region) * x.factor, 3), "month": T.money(f.kw * Energy.HOURS * Energy.market(w, w.co.region) * x.factor)}, 13)], 0)), Ui.disabled(Ui.button("Sign", func(): Game.act(Energy.sign_partner(w, id, f.kw), "The agreement is signed.")), Energy.partner_problem(w, id, f.kw))], 12))
	return out

static func _parks(app: App, w: Dictionary) -> Array:
	var out := []
	for x in w.energy.parks:
		out.append(Ui.row([Ui.grow(Ui.strong("{name}, {region}", {"name": "=" + Energy.PARKS[x.kind].name, "region": "=" + C.REGIONS[x.region].name}, 14)), Ui.text("%s kW" % T.num(x.kw), {}, 13), Ui.chip("Running", Ui.GOOD) if int(w.day) >= int(x.ready) else Ui.chip("In {n} days", Ui.AMBER, {"n": int(x.ready) - int(w.day)})], 8))
	for id in Energy.PARKS:
		var x: Dictionary = Energy.PARKS[id]
		if Era.open(x):
			out.append(Ui.row([Ui.grow(Ui.col([Ui.strong(x.name, {}, 14), Ui.soft(x.text, {}, 13)], 0)), Ui.disabled(Ui.button("Build ({cost})", func(): Game.act(Energy.build_park(w, id, w.co.region), "The building work has started."), "", {"cost": T.money(x.price * w.cfg.costs)}), Energy.park_problem(w, id, w.co.region))], 12))
	out.append(Ui.soft("What a park gives is taken off the bill of all buildings, wherever they stand.", {}, 13))
	return out
