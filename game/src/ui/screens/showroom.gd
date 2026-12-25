class_name Showroom
extends RefCounted
## Marketing: the brand, campaigns, evenings on the stage, and the window in
## which difficult decisions are taken.

static func marketing(app: App, w: Dictionary) -> Control:
	var o := Promo.of(w)
	var live := Products.live(w)
	var page := Ui.col([Screens.head("Marketing", "Your marketing team does the everyday work. Campaigns and evenings on the stage are your decision."),
		Ui.figures([["The brand", T.dec(o.brand, 0), T.t("of 100: {n} more people choose you", {"n": T.pct(o.brand / 260.0)})], ["Reputation", T.dec(w.co.reputation, 0), T.t("of 100")], ["Campaigns cost", T.money(Promo.spend(w)), T.t("a month")], ["Strength of the marketing department", T.pct(Staff.eff(w, "marketing")), T.t("makes every campaign better")]])], 16)
	page.add_child(_show(app, w, o))
	# campaigns
	var f: Dictionary = app.draft("ad", {"ad": "search", "segment": live[0].segment if live else "", "money": 0.0, "months": 3})
	var body := []
	if live.is_empty():
		body.append(Ui.soft("Campaigns need a product on sale."))
	else:
		var segs := {}
		for p in live:
			segs[p.segment] = C.SEGMENTS[p.segment].name
		if not segs.has(f.segment):
			f.segment = segs.keys()[0]
		var ads := {}
		for k in Promo.open_ads(w):
			ads[k] = Promo.ADS[k].name
		if not ads.has(f.ad):
			f.ad = ads.keys()[0]
		var noise := Promo.noise(w, f.segment)
		if f.money <= 0.0:
			f.money = snappedf(noise, 500.0)
		var now := Promo.push(w, f.segment)
		var try_ := {"id": 0, "ad": f.ad, "segment": f.segment, "money": f.money, "day": int(w.day), "until": 0}
		o.ads.append(try_)
		var then := Promo.push(w, f.segment)
		o.ads.pop_back()
		var get_: float = 0.0
		for p in live:
			if p.segment == f.segment:
				get_ += p.get("added", 0.0) * 30.0 * ((1.0 + then) / (1.0 + now) - 1.0)
		body = [Ui.row([Ui.field("How", Ui.pick(ads, f.ad, func(k): f.ad = k; app.redraw())), Ui.field("Market", Ui.pick(segs, f.segment, func(k): f.segment = k; f.money = 0.0; app.redraw()))], 12), Ui.soft(Promo.ADS[f.ad].text, {}, 13),
			Ui.row([Ui.field("Money a month", Ui.number(f.money, 500, 1e10, maxf(500.0, snappedf(noise * 0.25, 500.0)), func(v): f.money = v; app.redraw())), Ui.field("For", Ui.pick({1: "1 month", 3: "3 months", 6: "6 months", 12: "12 months"}, f.months, func(k): f.months = k))], 12),
			Ui.soft("To be noticed in this market takes about {n} a month. After a month people have seen it, and it works less every week.", {"n": T.money(noise)}, 13),
			Ui.meter("Interest in this market", "+%s → +%s" % [T.pct(now), T.pct(then)], then / 0.7, Ui.GOOD), Ui.soft("About {n} more customers a month at today's pace.", {"n": T.num(get_)}, 14),
			Ui.button("Start the campaign", func():
				if Game.act(Promo.start_ad(w, f.ad, f.segment, f.money, int(f.months)), "The campaign runs."): app.forget("ad"), "main")]
	var rows := []
	for a in o.ads:
		rows.append([Ui.strong(Promo.ADS[a.ad].name, {}, 14), T.t(C.SEGMENTS[a.segment].name), T.money(a.money), Ui.bar(clampf(Promo.strength(w, a) / 1.5, 0.0, 1.0), Ui.GOOD if Promo.strength(w, a) > 0.5 else Ui.AMBER), T.day(int(a.until)), Ui.button("Stop", func(): Game.act(Promo.stop_ad(w, int(a.id))))])
	page.add_child(Screens.two(Ui.section("A new campaign", body), Ui.section("Running campaigns", [Ui.table([["Campaign", 1.5], ["Market", 1.3], ["A month", 0.9, true], ["Effect now", 1.0], ["Until", 1.0], ["", 0.6]], rows, "None at the moment.")]), 0.9))
	if o.shows:
		page.add_child(Ui.section("Earlier evenings", [Ui.table([["Date", 0.9], ["Product", 1.2], ["Where", 1.5], ["What was said", 1.2], ["Points", 0.7, true], ["", 0.8]], o.shows.map(func(s): return [T.day(int(s.day)), Ui.strong(s.product, {}, 14), T.t(Promo.VENUES[s.venue].name), T.t(Promo.CLAIMS[s.claim].name), Ui.strong(str(roundi(s.points)), {}, 14, Ui.score_color(s.points)), Ui.button("Look back", func(): evening(app, w, s), "link")]))]))
	return page

static func _show(app: App, w: Dictionary, o: Dictionary) -> Control:
	var tint := Color(w.co.color)
	if o.show:
		var s: Dictionary = o.show
		var v: Dictionary = Promo.VENUES[s.venue]
		var parts := Promo.outlook(w, s)
		var left := int(s.date) - int(w.day)
		var side := [Ui.meter("Preparation", T.t("{n} days left", {"n": left}), s.work_done / s.work, Ui.GOOD if s.work_done >= s.work else Ui.AMBER)]
		if s.work_done < s.work:
			var pace := Promo.hands(w)
			side.append(Ui.soft("At this pace it takes {n} more days.", {"n": T.num(ceilf((s.work - s.work_done) / maxf(0.02, pace)))}, 13) if pace > 0.02 else Ui.para("Nobody prepares it. Marketing and product people do that.", {}, 13, Ui.AMBER))
		for x in parts.slice(1):
			side.append(Ui.meter(x[0], "%d / %d" % [roundi(x[1]), roundi(x[2])], x[1] / x[2], Ui.SERIES[0]))
		side.append(Ui.button("Call it off", func(): app.confirm("Call the evening off?", "The rent is lost, and people will ask why.", "Call it off", func(): Game.act(Promo.call_off(w))), "link"))
		var p := Products.find(w, int(s.product))
		return Ui.panel([Ui.row([Ui.grow(Ui.col([Ui.title("{name}: {where}", {"name": p.get("name", ""), "where": "=" + v.name}), Ui.soft("On {date}. {who} is on the stage, and the tone is: {tone}.", {"date": T.day(int(s.date)), "who": Staff.find(w, int(s.speaker)).get("name", ""), "tone": "=" + Promo.CLAIMS[s.claim].name}), StageView.of(parts[2][1] / parts[2][2], -1.0, v.power, tint)], 10), 1.3), Ui.grow(Ui.col(side, 10))], 22)])
	var able := {}
	for p in w.products:
		if p.stage in ["live", "building"]:
			able[int(p.id)] = p.name if p.stage == "live" else T.t("{name} (not finished)", {"name": p.name})
	if able.is_empty():
		return Ui.section("An evening on the stage", [Ui.soft("As soon as there is a product, you can show it to the world.")])
	var f: Dictionary = app.draft("show", {"product": able.keys()[0], "venue": "office", "claim": "honest", "speaker": 0, "days": 30, "live": true})
	if not able.has(f.product):
		f.product = able.keys()[0]
	var venues := {}
	for k in Promo.VENUES:
		if int(Promo.VENUES[k].stage) <= int(w.co.stage) and Era.year >= Promo.VENUES[k].get("year", 0.0):
			venues[k] = Promo.VENUES[k].name
	var people: Array = w.staff.duplicate()
	people.sort_custom(func(a, b): return Promo.speech(a) > Promo.speech(b))
	var who := {}
	for e in people.slice(0, 12):
		who[int(e.id)] = "%s (%d)" % [e.name, roundi(Promo.speech(e))]
	if not who.has(f.speaker):
		f.speaker = who.keys()[0]
	var v: Dictionary = Promo.VENUES[f.venue]
	var s := {"product": f.product, "venue": f.venue, "speaker": f.speaker, "work": v.work, "work_done": minf(v.work, Promo.hands(w) * f.days)}
	var parts := Promo.outlook(w, s)
	var sum := 5.0
	for x in parts:
		sum += x[1]
	var why := Promo.why_not(w, f.product, f.venue)
	var p := Products.find(w, f.product)
	var above: float = Products.quality(w, p) - Promo.usual(w, p.segment) - Promo.CLAIMS[f.claim].above if p.stage == "live" else 0.0
	var form := [Ui.row([Ui.field("Product", Ui.pick(able, f.product, func(k): f.product = k; app.redraw())), Ui.field("Who speaks", Ui.pick(who, f.speaker, func(k): f.speaker = k; app.redraw()))], 12),
		Ui.field("Where", Ui.pick(venues, f.venue, func(k): f.venue = k; app.redraw()), v.text),
		Ui.field("What we say about it", Ui.pick(Screens.names(Promo.CLAIMS), f.claim, func(k): f.claim = k; app.redraw()), Promo.CLAIMS[f.claim].text),
		Ui.field("In how many days", Ui.number(f.days, 7, 180, 5, func(x): f.days = int(x); app.redraw()))]
	form.append(Ui.check("I decide on the evening what happens", f.get("live", true), func(on): f["live"] = on; app.redraw()))
	form.append(Ui.soft("You stand on the stage yourself, in five moments. More can go well, and more can go wrong." if f.get("live", true) else "The team does it without you. The rest is luck.", {}, 13))
	if p.stage == "live":
		form.append(Ui.para("People would find that this is true." if above >= 0.0 else "People would find out within weeks that this is not true.", {}, 14, Ui.GOOD if above >= 0.0 else Ui.BAD))
	form.append(Ui.row([Ui.disabled(Ui.button("Plan the evening ({cost})", func():
		if Game.act(Promo.plan(w, f.product, f.venue, f.claim, f.speaker, int(f.days), f.get("live", true)), "The invitations are out."): app.forget("show"), "main", {"cost": T.money(Promo.venue_cost(w, f.venue))}), why), Ui.soft(why, {}, 13) if why != "" else Ui.gap(0)], 10))
	var side := [StageView.of(parts[2][1] / parts[2][2], -1.0, v.power, tint)]
	for x in parts:
		side.append(Ui.meter(x[0], "%d / %d" % [roundi(x[1]), roundi(x[2])], x[1] / x[2], Ui.SERIES[0]))
	side.append(Ui.soft("Together about {n} of 100 points, and some luck.", {"n": roundi(sum)}, 14))
	return Screens.two(Ui.section("An evening on the stage", form), Ui.section("How it could go", side), 1.0)

## What an evening brought, shown the morning after.
static func evening(app: App, w: Dictionary, s: Dictionary) -> void:
	app.dialog(T.t("The evening for {name}", {"name": s.product}), func(a: App, b: VBoxContainer):
		b.add_child(StageView.of(s.fill, s.points, Promo.VENUES[s.venue].power, Color(w.co.color)))
		b.add_child(Ui.row([Ui.text(str(roundi(s.points)), {}, 40, Ui.score_color(s.points)), Ui.col([Ui.strong("of 100 points"), Ui.soft("{who} on the stage. {where}.", {"who": s.speaker, "where": "=" + Promo.VENUES[s.venue].name}, 14)], 0)], 14))
		var rows := []
		for x in s.parts:
			rows.append([T.t(x[0]), Ui.strong(("+" if x[1] >= 0.0 else "−") + str(roundi(absf(x[1]))), {}, 14, Ui.GOOD if x[1] >= 0.0 else Ui.BAD), T.t("of {n}", {"n": roundi(x[2])}) if x[2] > 0.0 else ""])
		b.add_child(Ui.table([["", 2.4], ["", 0.6, true], ["", 0.7, true]], rows))
		if s.rival != "":
			b.add_child(Ui.soft("{rival} presented something on the very same evening.", {"rival": s.rival}, 14))
		b.add_child(Ui.para("{n} more people choose {name} now. This fades within weeks, and then they compare it with what was said.", {"n": T.pct(s.hype), "name": s.product}))
		b.add_child(Ui.button("Got it", a.close_dialog, "main")), 620.0)

## The window for a difficult decision.
static func crisis(app: App, w: Dictionary) -> void:
	var o: Dictionary = Crisis.of(w).open
	if o.is_empty():
		return
	var d: Dictionary = Crisis.info(o.id)
	app.dialog(d.name, func(a: App, b: VBoxContainer):
		if Crisis.of(w).open.is_empty():
			b.add_child(Ui.soft("That is already decided."))
			return
		b.add_child(Ui.para(d.text, o.vars, 16))
		b.add_child(Ui.rule())
		for k in d.options.size():
			var x: Dictionary = d.options[k]
			var cost := Crisis.cost_of(o, k)
			var btn := Ui.button(x.name, func():
				if Game.act(Crisis.decide(w, k), "Decided."): a.close_dialog(), "main" if k == 0 else "")
			btn.custom_minimum_size.x = 250
			var tail := []
			if cost > 0.0: tail.append(Ui.text(T.money(-cost), {}, 14, Ui.BAD))
			elif cost < 0.0: tail.append(Ui.text("+" + T.money(-cost), {}, 14, Ui.GOOD))
			b.add_child(Ui.row([Ui.disabled(btn, "" if cost <= 0.0 or Fin.can_pay(w, cost) else "There isn't enough cash for that."), Ui.grow(Ui.soft(x.text, {}, 14))] + tail, 14))
		b.add_child(Ui.soft("Without an answer until {date}, the last one is taken.", {"date": T.day(int(o.until))}, 13)), 720.0)

## Earlier decisions and what came of them.
static func decisions(w: Dictionary) -> Array:
	var out := []
	for h in Crisis.of(w).log:
		var x: Dictionary = Crisis.info(h.id)
		out.append(Ui.col([Ui.row([Ui.grow(Ui.text("{what}: {choice}", {"what": "=" + x.name, "choice": "=" + x.options[int(h.choice)].name}, 14)), Ui.text(T.day(int(h.day)), {}, 13, Ui.FAINT)]), Ui.soft(h.end, h.vars, 13) if h.end != "" else Ui.gap(0)], 0))
	return out
