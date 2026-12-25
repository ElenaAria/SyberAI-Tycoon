class_name Estate
extends RefCounted
## The data centres as a business: tenants and certificates, and the condition
## and repair of every single machine.

# ---------- cloud ----------

static func cloud(app: App, w: Dictionary) -> Control:
	var c := Cloud.of(w)
	var sites := Centre.open(w)
	var free := 0
	var let_ := 0
	for s in sites:
		free += Cloud.free_racks(w, s)
		let_ += int(s.get("let", 0))
	var page := Ui.col([Screens.head(c.name if c.open else "Cloud business", "Other companies rent racks in your data centres, or computing on your cards. They pay every month, and get money back when you don't keep your word.")], 16)
	if not c.open:
		var f: Dictionary = app.draft("cloud", {"name": ""})
		page.add_child(Ui.section("Open the business", [Ui.para("Your data centres have room to spare, and other companies look for a safe place for their machines. Whoever rents takes up real racks, power and cooling. The better the certificate of a building, the better the customers: banks and authorities only come to the safest."),
			Ui.field("Name of the business", Ui.entry(f.name, func(s): f.name = s, w.co.name + " Cloud")),
			Ui.row([Ui.disabled(Ui.button("Open it ({cost})", func():
				if Game.act(Cloud.start(w, f.name), "The business is open. The first companies are asking already."): app.forget("cloud"), "main", {"cost": T.money(Cloud.SETUP * w.cfg.costs)}), Cloud.problem(w)), Ui.button("Data centres in Hardware", func(): app.go("hardware"), "link"), Ui.space()], 12)]))
		if sites:
			page.add_child(Ui.section("Certificates", _certs(app, w, sites)))
		return page
	var h: Array = c.history.slice(-36)
	page.add_child(Ui.figures([["Tenants", str(c.tenants.size()), T.t("{n} moved out in anger", {"n": int(c.lost)})], ["Racks let", T.num(let_), T.t("{n} free", {"n": T.num(free)})], ["Rent a month", T.money(Cloud.month(w)), T.t("electricity included")], ["Paid back last month", T.money(h[-1].refund if h else 0.0), T.t("for broken promises")], ["Name in the business", T.dec(c.fame, 0), T.t("of 100")]]))
	var offers := []
	for o in c.offers:
		offers.append(_offer(app, w, o, sites))
	page.add_child(Ui.section("Who wants to rent", [Ui.row([Ui.field("Your prices, against what others ask", Ui.number(c.price * 100.0, 60, 160, 5, func(v): Game.act(Cloud.set_price(w, v / 100.0))), "In per cent. Lower prices bring more companies, higher ones better rents."), Ui.space()], 14)] + (offers if offers else [Ui.soft("Nobody is asking today. Free racks, a good name and certificates bring companies.")])))
	var rows := []
	for t in c.tenants:
		var ok: bool = t.last >= t.up
		rows.append([Ui.col([Ui.strong(t.name, {}, 14), Ui.soft(Cloud.TRADES[t.trade].name, {}, 12)], 0), Centre.title(w, int(t.place)) if not t.has("cu") else T.t("on your cards"), T.t("{n} racks, {k} kW", {"n": int(t.racks), "k": T.kw(t.racks * t.kw)}) if not t.has("cu") else T.t("{n} units", {"n": T.dec(t.cu, 0)}), T.money(Cloud.pay_of(w, t)),
			Ui.chip("%s / %s" % [T.pct(t.last / 100.0, 2), T.pct(t.up / 100.0, 2)], Ui.GOOD if ok else Ui.BAD), Ui.bar(t.mood / 100.0, Ui.score_color(t.mood)), T.day(int(t.ends)), Ui.button("End", func(): app.confirm("End the contract with {name}?", "You pay three months of rent, {cost}, and your name in the business suffers.", "End it", func(): Game.act(Cloud.evict(w, int(t.id)), "The racks are free again."), {"name": t.name, "cost": T.money(Cloud.quit_cost(w, t))}), "link")])
	page.add_child(Ui.section("Your tenants", [Ui.table([["Company", 1.3], ["Where", 1.3], ["What they use", 1.2], ["Rent a month", 0.8, true], ["Ran / promised", 1.2], ["Mood", 0.7], ["Until", 0.9, true], ["", 0.5]], rows, "Nobody rents from you yet.")]))
	page.add_child(Ui.section("Certificates", _certs(app, w, sites)))
	page.add_child(Screens.two(Ui.section("Rent and refunds", [Chart.lines([{"name": "Rent", "color": Ui.SERIES[0], "points": h.map(func(x): return x.income)}, {"name": "Paid back", "color": Ui.BAD, "points": h.map(func(x): return x.refund)}], Screens.month_labels(h), T.money, 140.0)]), Ui.section("Racks let", [Chart.lines(Screens.one("Racks let", h.map(func(x): return x.racks), Ui.SERIES[2]), Screens.month_labels(h), T.short, 140.0)])))
	return page

static func _offer(app: App, w: Dictionary, o: Dictionary, sites: Array) -> Control:
	var x: Dictionary = Cloud.TRADES[o.trade]
	var asks := Ui.flow([], 6)
	for q in [["Certificate {n}", {"n": int(o.level)}] if int(o.level) > 0 else ["", {}], ["At most {n}", {"n": T.degrees(o.temp)}], ["Runs {n} of the time", {"n": T.pct(o.up / 100.0, 1)}], ["{n} months", {"n": int(o.months)}]]:
		if q[0] != "":
			asks.add_child(Ui.chip(q[0], Ui.SOFT, q[1]))
	var what: String = T.t("{n} units of computing on your cards", {"n": T.dec(o.cu, 0)}) if o.has("cu") else T.t("{n} racks with {k} kW, in {region}", {"n": int(o.racks), "k": T.kw(o.racks * o.kw), "region": "=" + C.REGIONS[o.region].name})
	var left := Ui.col([Ui.row([Ui.strong(o.name, {}, 16), Ui.soft(x.name, {}, 13)], 10), Ui.text(what, {}, 14), asks], 4)
	var place := 0
	var acts := []
	if not o.has("cu"):
		var there := {}
		for s in sites:
			if s.region == o.region:
				there[int(s.id)] = Centre.title(w, int(s.id))
		place = int(app.ui_state.get("cloud_%d" % int(o.id), 0))
		if not there.has(place): # the first building that suits them
			place = there.keys()[0] if there else 0
			for id in there:
				if Cloud.fits(w, o, id) == "":
					place = id
					break
		if there.size() > 1:
			acts.append(Ui.pick(there, place, func(k): app.ui_state["cloud_%d" % int(o.id)] = k; app.redraw()))
	var why := Cloud.why(w, o, place)
	acts.append(Ui.row([Ui.disabled(Ui.button("Take them in", func(): Game.act(Cloud.accept(w, int(o.id), place), "They move in."), "main"), why), Ui.button("Decline", func(): Game.act(Cloud.decline(w, int(o.id))), "link")], 8))
	var right := Ui.col([Ui.text("{n} a month", {"n": T.money(Cloud.pay_of(w, o))}, 16, Ui.INK, Ui.bold)] + acts + ([Ui.para(why, {}, 13, Ui.AMBER)] if why != "" else []), 6)
	return Ui.panel([Ui.row([Ui.grow(left, 1.7), Ui.grow(right)], 18)], 14, 6, Ui.RAISED)

static func _certs(app: App, w: Dictionary, sites: Array) -> Array:
	var out := [Ui.soft("An auditor comes three weeks after you ask. A certificate is valid for two years.", {}, 13)]
	for s in sites:
		var id := int(s.id)
		var now := Cloud.cert(w, s)
		var level := int(app.ui_state.get("audit_%d" % id, mini(4, now + 1)))
		var checks := Cloud.checks(w, s, level)
		var bad := checks.filter(func(x): return not x[2]).size()
		var list := Ui.col([], 2)
		for x in checks:
			var line := Ui.row([Ui.text("✔" if x[2] else "✖", {}, 14, Ui.GOOD if x[2] else Ui.BAD), Ui.para(x[0], x[1], 13, Ui.INK if x[2] else Ui.AMBER)], 8)
			line.get_child(0).custom_minimum_size.x = 18
			list.add_child(line)
		var names := {}
		for k in range(1, 5):
			names[k] = Cloud.LEVELS[k]
		var button: Control = Ui.chip("The auditor comes on {date}", Ui.AMBER, {"date": T.day(int(s.audit.day))}) if s.has("audit") else Ui.button("Ask for an audit ({cost})", func(): Game.act(Cloud.ask_audit(w, id, level), "The auditor comes in three weeks."), "main" if bad == 0 else "", {"cost": T.money(Cloud.AUDIT_COST[level] * w.cfg.costs)})
		out.append(Ui.panel([Ui.row([
			Ui.grow(Ui.col([Ui.strong(Centre.title(w, id), {}, 15), Ui.chip(Cloud.LEVELS[now], Ui.GOOD if now >= 2 else (Ui.SERIES[1] if now == 1 else Ui.SOFT)), Ui.soft("Valid until {date}", {"date": T.day(int(s.cert_until))}, 13) if now > 0 else Ui.gap(0), Ui.button("Change the building", func(): app.visit(id); app.start_building(), "link")], 6)),
			Ui.grow(Ui.col([Ui.field("What an auditor looks at", Ui.pick(names, level, func(k): app.ui_state["audit_%d" % id] = k; app.redraw())), list, button], 8), 1.7)], 18)], 14, 6, Ui.RAISED))
	return out

# ---------- operations ----------

static func ops(app: App, w: Dictionary) -> Control:
	var o := Ops.of(w)
	var off := 0
	for k in w.infra.gpus:
		off += Ops.offline(w, k)
	var team := Ops.crew(w)
	var busy: int = o.jobs.filter(func(j): return int(j.who) != 0).size()
	var worst := 100.0
	for p in Ops.places(w):
		worst = minf(worst, Ops.health(w, p))
	var page := Ui.col([Screens.head("Operations", "Every rack, cooling unit and transformer wears out. When one fails, somebody has to go there and repair it."),
		Ui.figures([["Open failures", str(o.jobs.size()), T.t("{n} being repaired", {"n": busy}), Ui.INK if o.jobs.is_empty() else Ui.AMBER], ["Cards standing still", T.num(off), T.t("until their rack is repaired")], ["Weakest building", T.pct(worst / 100.0), T.t("average condition of its machines")], ["People who can repair", str(team.size()), T.t("infrastructure team")], ["Repaired so far", T.num(int(o.done)), T.t("{n} power cuts", {"n": int(o.get("cuts", 0))})]])], 16)
	var jobs := []
	var names := {0: "Whoever is free"}
	for e in team:
		names[int(e.id)] = "%s (%s)" % [e.name, T.dec(e.skills.get("infrastructure", 0.0), 0)]
	for j in o.jobs:
		jobs.append(_job(app, w, j, names))
	page.add_child(Ui.section("What has failed", (jobs if jobs else [Ui.soft("Everything runs. Machines in good condition fail much less often.")]) + [Ui.check("Free people start repairs by themselves", o.auto, func(on): Game.act(Ops.set_auto(w, on))), Ui.soft("Somebody you send works faster than somebody who happens to be free, and technicians in the building faster than those who have to travel.", {}, 13)]))
	for p in Ops.places(w):
		var c := Centre.plan(w, p)
		if not c.items.any(func(i): return Ops.PIECES.has(i.kind)):
			continue
		var plans := Screens.names(Ops.PLANS)
		var info := Ui.col([Ui.strong(Centre.title(w, p), {}, 16), Ui.meter("Condition", T.pct(Ops.health(w, p) / 100.0), Ops.health(w, p) / 100.0, Ui.score_color(Ops.health(w, p))),
			Ui.field("Maintenance", Ui.pick(plans, c.get("care", "none"), func(k): Game.act(Ops.set_plan(w, p, k))), T.t("Each time {cost}.", {"cost": T.money(Ops.care_price(w, p))})),
			Ui.row([Ui.button("Check everything now ({cost})", func(): Game.act(Ops.maintain(w, p), "Every machine is in good condition."), "", {"cost": T.money(Ops.care_price(w, p))}), Ui.button("Go there", func(): app.visit(p), "link")], 8)], 8)
		page.add_child(Ui.panel([Ui.row([Ui.grow(info), Ui.grow(Ui.col([RackMap.of_place(app, w, p), RackMap.legend(w, p)], 6), 1.7)], 20)]))
	if o.log:
		page.add_child(Ui.section("Last repairs", [Ui.table([["Date", 0.8], ["Building", 1.4], ["What", 1.8], ["Took", 0.6, true], ["Who", 1.1]], o.log.slice(0, 12).map(func(x): return [T.day(int(x.day)), Centre.title(w, int(x.place)), T.t(Ops.WHAT[x.what]), T.t("{n} days", {"n": maxi(1, int(x.days))}), x.who if x.who != "" else "–"]))]))
	return page

static func _job(app: App, w: Dictionary, j: Dictionary, names: Dictionary) -> Control:
	var id := int(j.id)
	var harm := ""
	if int(j.tenant) > 0:
		harm = T.t("{name} waits for its machines.", {"name": Cloud.find(w, int(j.tenant)).get("name", "")})
	elif int(j.cards) > 0:
		harm = T.t("{n} cards stand still.", {"n": int(j.cards)})
	elif not j.kind in Ops.RACKS:
		harm = T.t("It does nothing until it is repaired.")
	var e := Staff.find(w, int(j.who))
	var pace: float = Ops.speed(w, e, int(j.place)) if e else 0.4
	return Ui.panel([Ui.row([Ui.grow(Ui.col([Ui.strong(Ops.WHAT[j.what], {}, 15), Ui.soft("{thing}, {place}", {"thing": "=" + Build.ITEMS[j.kind].name, "place": Centre.title(w, int(j.place))}, 13), Ui.text(harm, {}, 13, Ui.AMBER)], 1), 1.4),
		Ui.grow(Ui.meter("Repair", T.t("about {n} days", {"n": maxi(1, ceili(j.left / maxf(0.05, pace)))}), 1.0 - j.left / j.work, Ui.SERIES[1])),
		Ui.grow(Ui.pick(names, int(j.who) if names.has(int(j.who)) else 0, func(k): Game.act(Ops.send(w, id, k) if k != 0 else "", "On the way." if k != 0 else ""))),
		Ui.col([Ui.button("Specialists ({cost})", func(): Game.act(Ops.experts(w, id), "Repaired."), "", {"cost": T.money(Ops.expert_cost(w, j))}), Ui.disabled(Ui.button("Repair it yourself", func(): Patch.open(app, w, "machine", id, T.t(Build.ITEMS[j.kind].name))), Cables.why_not(w)), Ui.button("Show it", func(): app.visit(int(j.place)); app.world.choose("item", int(j.item)), "link")], 2)], 14)], 12, 6, Ui.RAISED)
