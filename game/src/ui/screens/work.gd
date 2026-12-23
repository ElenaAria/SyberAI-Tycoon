class_name Work
extends RefCounted

## Products, contracts and offices.

# ---------- products ----------

static func products(app: App, w: Dictionary) -> Control:
	var page := Ui.col([Screens.head("Products", "Customers pay for products, not for models. Each product runs on a model and competes in one market.", [Ui.button("New product", func(): create(app, w), "main")])], 16)
	var list: Array = w.products.filter(func(p): return p.stage != "retired")
	if list.is_empty():
		page.add_child(Ui.section("No products yet", [Ui.para("First evaluate a model, then build a product on it.")]))
	for p in list:
		page.add_child(_product(app, w, p))
	var old: Array = w.products.filter(func(p): return p.stage == "retired")
	if old:
		page.add_child(Ui.section("Discontinued", [Ui.soft(", ".join(old.map(func(p): return p.name)))]))
	return page

static func _product(app: App, w: Dictionary, p: Dictionary) -> Control:
	var id := int(p.id)
	var kind := Ui.soft("{kind}, {market}", {"kind": "=" + C.PRODUCT_KINDS[p.kind].name, "market": "=" + C.SEGMENTS[p.segment].name})
	if p.stage == "building":
		return Ui.panel([Ui.row([Ui.col([Ui.title(p.name), kind], 0), Ui.chip("Being built", Ui.SERIES[2])]), Ui.meter("Progress", T.pct(p.work_done / p.work), p.work_done / p.work, Ui.SERIES[2])])
	var versions := {}
	for m in w.models:
		if not m.retired:
			versions[int(m.id)] = "%s %s (%s)" % [m.name, m.version, T.dec(m.capability, 0)]
	var pricing := {}
	for k in C.PRICING:
		if Products.pricing_open(w, k) or k == p.pricing:
			pricing[k] = C.PRICING[k].name
	var h: Array = p.history.slice(-36)
	var figures := Ui.figures([
		["Customers", T.num(p.customers), "+%s / –%s" % [T.num(p.month_added), T.num(p.month_lost)]],
		["Monthly revenue", T.money(p.customers * Products.pay_per_customer(w, p)), T.t("{n} from each customer", {"n": T.money(Products.pay_per_customer(w, p))})],
		["Satisfaction", T.dec(p.satisfaction, 0), T.t("{n} leave each month", {"n": T.pct(p.churn, 1)}), Ui.score_color(p.satisfaction)],
		["Quality", T.dec(Products.quality(w, p), 0), T.t("usability {n}", {"n": T.dec(p.ux, 0)})],
		["Awareness", T.pct(p.awareness), T.t("{n} choose it", {"n": T.pct(p.conversion, 1)})],
		["Requests a day", T.short(p.usage), T.t("simulated")]])
	var controls := Ui.row([
		Ui.field("Price a month", Ui.number(p.price, 0.5, 100000, maxf(0.5, snappedf(p.price * 0.05, 0.5)), func(v): Game.act(Products.change_price(w, id, v))), T.t("Customers expect about {n}.", {"n": T.money(Products.usual_price(p))})),
		Ui.field("Pricing model", Ui.pick(pricing, p.pricing, func(k): Game.act(Products.change_pricing(w, id, k))), C.PRICING[p.pricing].text),
		Ui.field("Runs on", Ui.pick(versions, int(p.model), func(k): Game.act(Products.change_model(w, id, k), "The product now runs on that model.")), "You can go back to an earlier version at any time.")], 18)
	var charts := Screens.two(Ui.col([Ui.strong("Customers"), Chart.lines(Screens.one("Customers", h.map(func(x): return x.customers)), Screens.month_labels(h), T.short, 130.0)], 4), Ui.col([Ui.strong("Satisfaction"), Chart.lines(Screens.one("Satisfaction", h.map(func(x): return x.satisfaction), Ui.SERIES[2]), Screens.month_labels(h), func(v): return T.dec(v, 0), 130.0)], 4))
	return Ui.panel([Ui.row([Ui.col([Ui.title(p.name), kind], 0), Ui.button("Discontinue", func(): app.confirm("Discontinue {name}?", "All its customers leave, and the company's reputation suffers. This can't be undone.", "Discontinue", func(): Game.act(Products.retire(w, id)), {"name": p.name}), "danger")]), figures, controls, charts], 18, 14)

static func create(app: App, w: Dictionary, kind := "") -> void:
	var usable: Array = w.models.filter(func(m): return not m.retired)
	var best: Dictionary = {}
	for m in usable:
		if best.is_empty() or m.capability > best.capability:
			best = m
	var f: Dictionary = {"name": "", "segment": w.co.focus, "kind": kind, "model": int(best.get("id", 0)), "pricing": "subscription", "price": 0.0}
	if kind != "" and not C.PRODUCT_KINDS[kind].segments.has(f.segment):
		for s in C.PRODUCT_KINDS[kind].segments:
			if Products.segment_open(w, s):
				f.segment = s
				break
	if kind == "api":
		f.pricing = "tokens" if Products.pricing_open(w, "tokens") else ("payg" if Products.pricing_open(w, "payg") else "subscription")
	elif kind in ["suite", "private"] and int(C.PRICING.contract.stage) <= int(w.co.stage):
		f.pricing = "contract"
	var key := "product_" + kind
	f = app.draft(key, f)
	if not usable.any(func(m): return int(m.id) == int(f.model)): # taken out of service meanwhile
		f.model = int(best.get("id", 0))
	app.dialog("New product", func(a: App, b: VBoxContainer):
		if usable.is_empty():
			b.add_child(Ui.para("A product needs a model that passed evaluation. Start a model programme first."))
			b.add_child(Ui.button("Go to models", func(): a.close_dialog(); a.go("models"), "main"))
			return
		var markets := {}
		for s in C.SEGMENTS:
			if Products.segment_open(w, s):
				markets[s] = C.SEGMENTS[s].name
		var kinds := {}
		for k in C.PRODUCT_KINDS:
			if C.PRODUCT_KINDS[k].segments.has(f.segment) and Products.kind_open(w, k):
				kinds[k] = C.PRODUCT_KINDS[k].name
		if not kinds.has(f.kind):
			f.kind = kinds.keys()[0]
		var seg: Dictionary = C.SEGMENTS[f.segment]
		if f.price <= 0.0:
			f.price = Market.worth(f.segment) * C.PRODUCT_KINDS[f.kind].worth
		var versions := {}
		for m in usable:
			versions[int(m.id)] = "%s %s (%s)" % [m.name, m.version, T.dec(m.capability, 0)]
		var pricing := {}
		for k in C.PRICING:
			if Products.pricing_open(w, k):
				pricing[k] = C.PRICING[k].name
		b.add_child(Ui.field("Product name", Ui.entry(f.name, func(s): f.name = s, "Kestane Desk")))
		b.add_child(Ui.row([Ui.field("Market", Ui.pick(markets, f.segment, func(k): f.segment = k; f.price = 0.0; a.redraw_dialog())), Ui.field("Kind of product", Ui.pick(kinds, f.kind, func(k): f.kind = k; f.price = 0.0; a.redraw_dialog()), C.PRODUCT_KINDS[f.kind].text)], 16))
		var m := Rnd.model(w, f.model)
		b.add_child(Ui.soft("{who}. They expect a capability of at least {tech} and pay about {price} a month.", {"who": "=" + seg.who, "tech": T.dec(seg.tech, 0), "price": T.money(Market.worth(f.segment) * C.PRODUCT_KINDS[f.kind].worth)}))
		b.add_child(Ui.row([Ui.field("Runs on", Ui.pick(versions, f.model, func(k): f.model = k; a.redraw_dialog()), "This model is too weak for that market." if Models.fit(m, f.segment) < seg.tech - 2.0 else T.t("Suits this market with {n} points.", {"n": T.dec(Models.fit(m, f.segment), 0)})), Ui.field("Pricing model", Ui.pick(pricing, f.pricing, func(k): f.pricing = k; a.redraw_dialog()), C.PRICING[f.pricing].text)], 16))
		b.add_child(Ui.field("Price a month", Ui.number(f.price, 0.5, 100000, maxf(0.5, snappedf(Market.worth(f.segment) * 0.05, 0.5)), func(v): f.price = v)))
		b.add_child(Ui.button("Start building", func():
			if Game.act(Products.create(w, f.name if f.name.strip_edges() != "" else T.t(C.PRODUCT_KINDS[f.kind].name), f.kind, f.segment, f.model, f.pricing, f.price), "The team starts building."):
				a.forget(key)
				a.close_dialog(), "main")), 640.0)

# ---------- contracts ----------

static func contracts(app: App, w: Dictionary) -> Control:
	var page := Ui.col([Screens.head("Contracts", "Clients pay 30% when they sign and the rest on delivery. A service agreement follows for a year.")], 16)
	var offers := []
	for c in w.contracts:
		if c.stage != "offer":
			continue
		var id := int(c.id)
		var fit := Contracts.fit(w, c)
		var why := "" if fit.capability else "Your best model isn't capable enough for this client."
		if why == "" and not fit.reputation:
			why = "The client wants a company with a stronger reputation."
		if why == "" and not fit.team:
			why = "Hire a software engineer first."
		var asks := Ui.row([], 6)
		for x in [[1.0, "Accept their price"], [1.1, "Ask for 10% more"], [1.2, "Ask for 20% more"]]:
			var b := Ui.button(x[1], func(): Game.act(Contracts.bid(w, id, x[0]), "The contract is signed."), "main" if x[0] == 1.0 else "")
			b.tooltip_text = T.t("Chance of signing: {n}", {"n": T.pct(Contracts.win_chance(w, c, x[0]))})
			asks.add_child(Ui.disabled(b, why))
		asks.add_child(Ui.disabled(Ui.button("Show a demonstration ({cost})", func(): Game.act(Contracts.demo(w, id), "The client liked what they saw."), "", {"cost": T.money(c.value * 0.015)}), "The client already saw a demonstration." if c.demo else ""))
		offers.append(Ui.col([Ui.row([Ui.grow(Ui.strong("{client}: {kind}", {"client": c.client, "kind": "=" + Contracts.KINDS[c.kind].name}, 16)), Ui.strong(T.money(c.value), {}, 16)]),
			Ui.soft("{days} days to deliver, uptime of {up}%. Needs capability {cap} (yours {mine}) and reputation {rep}. Open for {left} more days.", {"days": int(c.days), "up": T.dec(c.uptime), "cap": T.dec(c.need_cap, 0), "mine": T.dec(Rnd.best_capability(w), 0), "rep": T.dec(c.need_rep, 0), "left": int(c.expires) - int(w.day)}), asks, Ui.rule()], 8))
	page.add_child(Ui.section("Opportunities", offers if offers else [Ui.soft("No client is asking right now. A sales team and a good reputation bring more." if w.models else "Clients start asking once you have an evaluated model.")]))
	var rows := []
	for c in Contracts.active(w):
		rows.append([c.client, Contracts.KINDS[c.kind].name, T.money(c.value), Ui.bar(c.work_done / c.work, Ui.SERIES[1]), T.day(int(c.due)), T.t("late") if c.late else T.t("on time")])
	page.add_child(Ui.section("Being delivered", [Ui.table([["Client", 1.4], ["Work", 1.4], ["Value", 1.0, true], ["Progress", 1.3], ["Due", 1.2, true], ["", 0.8]], rows, "No contract is being delivered.")]))
	var served := []
	for c in w.contracts:
		if c.stage == "service":
			served.append([c.client, Contracts.KINDS[c.kind].name, T.money(c.fee), T.dec(c.satisfaction, 0), T.t("{n} months", {"n": int(c.service_left)}), str(int(c.renewals))])
	page.add_child(Ui.section("Service agreements", [Ui.table([["Client", 1.4], ["Work", 1.4], ["Monthly fee", 1.0, true], ["Satisfaction", 1.0, true], ["Time left", 1.0, true], ["Renewals", 0.8, true]], served, "Delivered contracts continue here.")]))
	return page

# ---------- offices and regions ----------

static func infra(app: App, w: Dictionary) -> Control:
	var i: Dictionary = w.infra
	var o := Infra.office(w)
	var page := Ui.col([Screens.head("Offices and regions", "Desks for people, rooms for laboratories, and offices that open new parts of the world.", [Ui.button("Hardware", func(): app.go("hardware"))]),
		Ui.figures([["People and desks", "%d / %d" % [w.staff.size(), int(i.desks)], T.t("room for {n}", {"n": int(o.desks)})], ["Laboratories", str(int(i.labs)), T.t("room for {n}", {"n": int(o.labs)})], ["Regions with an office", str(i.regions.size()), T.t("reach {n} of the world", {"n": T.pct(Market.access(w))})], ["Rent", T.money(Infra.rent(w)), T.t("a month")]])], 16)
	page.add_child(Ui.section("Building", [
		_buy("Desks: {a} of {b}", {"a": int(i.desks), "b": int(o.desks)}, "Buy 4 desks ({cost})", {"cost": T.money(C.DESK_PRICE * 4)}, func(): Game.act(Infra.buy_desks(w, 4))),
		_buy("GPU rooms: {a} of {b}", {"a": int(i.rooms), "b": int(o.rooms)}, "Build a room ({cost})", {"cost": T.money(C.GPU_ROOM.price)}, func(): Game.act(Infra.build_room(w))),
		_buy("Laboratories: {a} of {b}", {"a": int(i.labs), "b": int(o.labs)}, "Build a laboratory ({cost})", {"cost": T.money(C.LAB.price)}, func(): Game.act(Infra.build_lab(w)))]))
	var offices := []
	for k in C.OFFICES.size():
		var x: Dictionary = C.OFFICES[k]
		offices.append([Ui.strong(x.name), T.t("{n} desks", {"n": int(x.desks)}), T.t("{a} GPU rooms, {b} laboratories", {"a": int(x.rooms), "b": int(x.labs)}), T.money(x.rent * w.cfg.costs), T.money(x.move),
			Ui.chip("You are here", Ui.GOOD) if k == int(i.office) else Ui.disabled(Ui.button("Move here", func(): app.confirm("Move to another office?", "Moving costs {cost} once, and the rent becomes {rent} a month.", "Move", func(): Game.act(Infra.move_office(w, k), "The company has moved."), {"cost": T.money(x.move), "rent": T.money(x.rent * w.cfg.costs)})), "Your company isn't at the stage for that office yet." if int(x.stage) > int(w.co.stage) else "")])
	page.add_child(Ui.section("Offices", [Ui.table([["Office", 1.4], ["Size", 0.8], ["Space for", 1.8], ["Rent a month", 1.0, true], ["Moving", 0.9, true], ["", 1.1]], offices)]))
	var regions := []
	for k in C.REGIONS:
		var x: Dictionary = C.REGIONS[k]
		regions.append([Ui.strong(x.name), T.t("{n} of the world's customers", {"n": T.pct(x.share)}), T.t("{n} of the usual price", {"n": T.pct(x.power)}), T.money(x.rent), Ui.chip("Home" if k == w.co.region else "Open", Ui.GOOD) if i.regions.has(k) else Ui.disabled(Ui.button("Open an office ({cost})", func(): Game.act(Infra.open_region(w, k), "The new office is open."), "", {"cost": T.money(x.open)}), "" if int(w.co.stage) >= 2 else "Offices in other regions become available at a later company stage.")])
	page.add_child(Ui.section("Regions", [Ui.table([["Region", 1.4], ["Customers", 1.8], ["Buying power", 1.4], ["Rent a month", 1.0, true], ["", 1.8]], regions), Ui.soft("Without an office you reach only {n} of a region's customers.", {"n": T.pct(minf(1.0, 0.42 + Rnd.effect(w, "abroad")))})]))
	return page

static func _buy(name: String, vars: Dictionary, action: String, action_vars: Dictionary, call: Callable) -> Control:
	return Ui.row([Ui.grow(Ui.text(name, vars)), Ui.button(action, call, "", action_vars)])
