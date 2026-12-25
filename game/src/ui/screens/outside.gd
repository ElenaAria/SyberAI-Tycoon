class_name Outside
extends RefCounted

static func market(app: App, w: Dictionary) -> Control:
	var page := Ui.col([Screens.head("Market", "A fictional world: these companies, customers and figures don't exist outside the game.")], 16)
	var rows := []
	for id in C.SEGMENTS:
		var s: Dictionary = C.SEGMENTS[id]
		var m: Dictionary = w.market[id]
		var offers := Market.offers(w, id)
		var share: float = Market.segment_share(w, id).get("player", 0.0)
		rows.append([Ui.button(s.name, func(): app.ui_state.segment = id; app.redraw(), "link"), T.money(m.accounts * Market.worth(id)), T.pct(Market.growth(id) * m.demand), str(offers.filter(func(o): return not o.player).size()), T.dec(s.tech, 0), T.dec(s.rep, 0), T.pct(share, 1),
			Ui.chip("Open to you", Ui.GOOD) if Products.segment_open(w, id) else Ui.chip("Later", Ui.SOFT)] if m.accounts > 0.0 else [Ui.soft(s.name, {}, 14), "–", "–", "–", "–", "–", "–", Ui.soft("about {year}", {"year": roundi(s.year)}, 13)])
	page.add_child(Ui.section("Markets", [Ui.table([["Market", 2.0], ["Size a month", 1.0, true], ["Growth a year", 1.0, true], ["Rivals", 0.7, true], ["Capability asked", 1.1, true], ["Reputation asked", 1.1, true], ["Your share", 0.9, true], ["", 0.8]], rows)]))
	var seg: String = app.ui_state.get("segment", w.co.focus)
	if w.market[seg].accounts <= 0.0:
		seg = w.co.focus
	var s: Dictionary = C.SEGMENTS[seg]
	var offers := Market.offers(w, seg)
	offers.sort_custom(func(a, b): return a.customers > b.customers)
	var total: float = w.market[seg].accounts
	var list := []
	for o in offers:
		list.append([Ui.strong(o.name, {}, 15, Ui.ACCENT if o.player else Ui.INK), T.num(o.customers), T.pct(o.customers / total, 1), T.dec(o.quality, 0), T.money(o.price)])
	page.add_child(Screens.two(Ui.section("{market}: who serves it", [Ui.soft("{who}. {free} of {all} possible customers use no product yet.", {"who": "=" + s.who, "free": T.pct(w.market[seg].unserved / total), "all": T.short(total)}),
		Ui.table([["Offer", 1.8], ["Customers", 1.0, true], ["Share", 0.7, true], ["Quality", 0.7, true], ["Price", 0.8, true]], list)], {"market": "=" + s.name}),
		Ui.section("Your share of this market", [Chart.lines(Screens.one("Your share of this market", w.market[seg].history, Ui.SERIES[0]), w.fin.history.slice(-w.market[seg].history.size()).map(func(r): return T.month(int(r.day))) if w.market[seg].history else [], func(v): return T.pct(v, 1))]), 1.5))
	return page

static func rivals(app: App, w: Dictionary) -> Control:
	var kind: String = app.ui_state.get("board", "valuation")
	var rows := []
	var board := Rivals.board(w, kind)
	var top: float = maxf(0.0001, board[0].value)
	for i in board.size():
		var b: Dictionary = board[i]
		var show: String = T.money(b.value) if kind in ["valuation", "revenue"] else (T.pct(b.value, 1) if kind == "share" else T.dec(b.value, 1))
		rows.append([str(i + 1), Ui.strong(b.name, {}, 15, Ui.ACCENT) if b.player else Ui.button(b.name, func(): app.go("rival", b.id), "link"), Ui.bar(maxf(0.0, b.value) / top, Ui.ACCENT if b.player else Color("3d5064")), show])
	var pick := Ui.pick(Rivals.BOARDS, kind, func(k): app.ui_state.board = k; app.redraw())
	pick.size_flags_horizontal = Control.SIZE_SHRINK_END
	pick.custom_minimum_size.x = 220
	var gone: Array = w.rivals.filter(func(r): return not r.alive).map(func(r): return r.name)
	var page := Ui.col([Screens.head("Competitors", "Each of them researches, hires, prices and expands by its own strategy.", [pick]),
		Exchange.tabs(app, "rivals", Exchange.OTHERS),
		_mood(w),
		Ui.panel([Ui.table([["", 0.25], ["Company", 1.6], ["", 3.0], [Rivals.BOARDS[kind], 1.0, true]], rows)])], 16)
	var sheet := []
	for x in Rivals.sheet(w):
		sheet.append([Ui.strong(x.name, {}, 14, Ui.ACCENT) if x.player else Ui.button(x.name, func(): app.go("rival", x.id), "link"), Ui.pair(x.model if x.model != "" else "no model yet", Models.label_params(x.params) if x.params > 0.0 else ""), T.dec(x.capability, 0), T.money(x.cost) if x.cost > 0.0 else "–", T.pct(x.price) if x.price > 0.0 else "–", T.money(x.income), T.pct(x.share, 1), T.dec(x.research, 0), T.dec(x.technology), T.short(x.computing)])
	page.add_child(Ui.section("Everyone side by side", [Ui.table([["Company", 1.3], ["Newest model", 1.1], ["Capability", 0.7, true], ["Development cost", 1.2, true], ["Price level", 0.7, true], ["Revenue", 0.8, true], ["Share", 0.6, true], ["Research", 0.7, true], ["Technology", 0.75, true], ["Computing", 0.75, true]], sheet), Ui.soft("Price level: 100% is what customers of a market usually pay.", {}, 13), Ui.button("Compare models in the benchmark centre", func(): app.go("bench"), "link")]))
	if gone:
		page.add_child(Ui.section("No longer independent", [Ui.soft(", ".join(gone))]))
	return page

## How seriously the others take the company, and what they do about it.
static func _mood(w: Dictionary) -> Control:
	var a := Rivals.alarm(w)
	var say := "They hardly know your name."
	for x in [[0.1, "They have noticed you."], [0.25, "They work faster, and offer your best people more pay."], [0.5, "Investors give them money to stop you, and corporations from other trades enter your markets."], [0.8, "Everybody is after you: they share your lead in capability, cut prices and advertise against you."]]:
		if a >= x[0]:
			say = x[1]
	return Ui.panel([Ui.meter("How much the others fear you", T.pct(minf(a, 1.0)), a, Ui.GOOD if a < 0.25 else (Ui.AMBER if a < 0.7 else Ui.BAD)), Ui.soft(say, {}, 14)])

static func rival(app: App, w: Dictionary, id: String) -> Control:
	var r := Rivals.find(w, id)
	var d := Rivals.info(id)
	if r.is_empty() or not r.alive:
		return Ui.col([Screens.head(d.get("name", ""), "That company no longer exists.", [Ui.button("All competitors", func(): app.go("rivals"))])])
	var income := Market.rival_income(r)
	var why := []
	var mine := Rnd.best_capability(w)
	if r.cap > mine:
		why.append(T.t("Its best model is {n} points more capable than yours.", {"n": T.dec(r.cap - mine, 0)}))
	if r.rep > w.co.reputation:
		why.append(T.t("Customers trust its name more: {a} against {b}.", {"a": T.dec(r.rep, 0), "b": T.dec(w.co.reputation, 0)}))
	if r.gpu > Infra.capacity(w):
		why.append(T.t("It has {n} times your computing.", {"n": T.dec(r.gpu / maxf(1.0, Infra.capacity(w)), 1)}))
	var cheap: bool = r.products.keys().any(func(s): return Products.live(w).any(func(p): return p.segment == s and p.price > Market.worth(s) * r.products[s].price))
	if cheap:
		why.append(T.t("It asks for less than you in a market you share."))
	if why.is_empty():
		why.append(T.t("You are ahead of this company in capability, reputation and computing."))
	var h: Array = r.history.slice(-48)
	var rows := []
	for s in r.products:
		rows.append([C.SEGMENTS[s].name, T.num(r.products[s].customers), T.money(Market.worth(s) * r.products[s].price), T.pct(Market.segment_share(w, s).get(id, 0.0), 1)])
	var acts := [Ui.button("All competitors", func(): app.go("rivals")), Ui.disabled(Ui.button("Visit them ({cost})", func(): app.take_tour(id), "main", {"cost": T.money(Visits.cost(w))}), Visits.why_not(w, id))]
	if int(w.co.stage) >= 4:
		acts.append(Ui.disabled(Ui.button("Buy for {price}", func(): app.confirm("Buy {name}?", "It costs {price}. Most of its customers come along in markets where you have a product.", "Buy the company", func():
			if Game.act(Rivals.acquire(w, id)):
				app.go("rivals"), {"name": r.name, "price": T.money(Rivals.acquisition_price(r))}), "main", {"price": T.money(Rivals.acquisition_price(r))}), "That company is too large to buy." if r.valuation > w.co.valuation * 0.5 else ""))
	return Ui.col([Ui.row([Ui.mark((C.RIVALS + C.GIANTS + C.SPINOFFS).find(d), Color(d.color), 44), Screens.head(r.name, d.about, acts)], 14),
		Ui.figures([["Company value", T.money(r.valuation), T.t("founded {n}", {"n": int(d.founded)})], ["Monthly revenue", T.money(income), T.t("costs {n}", {"n": T.money(Rivals.costs(w, r))})], ["Cash", T.money(r.cash), ""], ["Best model", T.dec(r.cap, 0), Models.full_name(r.models[-1])], ["People", T.num(r.staff), T.t("{n} researchers", {"n": T.num(Rivals.researchers(r))})], ["Computing", T.short(r.gpu), T.t("units")]]),
		Screens.two(Ui.section("Why it stands where it stands", why.map(func(s): return Ui.para(s)) + [Ui.soft("Strategy: {name}", {"name": "=" + C.STRATEGY[d.strategy].name})]), Ui.section("Next model", [Ui.meter("Now: {phase}", T.pct(minf(1.0, r.progress)), r.progress, Ui.SERIES[6], {"phase": "=" + Rivals.phase(r)}), Ui.soft("Rivals show only rough progress; surprises happen."), Ui.button("Test its model", func(): app.ui_state.bench_r = id; app.go("bench"), "link")])),
		Screens.two(Ui.section("Capability", [Chart.lines(Screens.one("Capability", h.map(func(x): return x.cap)), Screens.month_labels(h), func(v): return T.dec(v, 0))]), Ui.section("Monthly revenue", [Chart.lines(Screens.one("Monthly revenue", h.map(func(x): return x.income)), Screens.month_labels(h), T.money)])),
		Ui.section("Models it released", [Ui.table([["Model", 1.2], ["Parameters", 1.0, true], ["Capability", 0.8, true], ["Development cost", 1.0, true], ["Released", 1.1, true]], range(r.models.size() - 1, -1, -1).map(func(i): return [Ui.strong(Models.full_name(r.models[i]), {}, 14), Models.label_params(r.models[i].params), T.dec(r.models[i].capability, 0), T.money(r.models[i].cost), T.day(int(r.models[i].day))]))]),
		Screens.two(Ui.section("Products", [Ui.table([["Market", 1.8], ["Customers", 1.0, true], ["Price", 0.8, true], ["Share", 0.7, true]], rows)]), Ui.section("What it did", r.log.map(Screens.news_line) if r.log else [Ui.soft("Nothing here yet.")]))], 16)

static func events(app: App, w: Dictionary) -> Control:
	var page := Ui.col([Screens.head("World events", "They change prices, demand and moods for everyone, not only for you.")], 16)
	var hard: Dictionary = Crisis.of(w).open
	if hard:
		page.add_child(Ui.section(Crisis.info(hard.id).name, [Ui.para(Crisis.info(hard.id).text, hard.vars), Ui.button("Decide", func(): Showroom.crisis(app, w), "main")]))
	if w.events.is_empty():
		page.add_child(Ui.panel([Ui.soft("The world is calm at the moment.")]))
	for e in w.events:
		var d := Events.info(e)
		var body := [Ui.para(d.text), Ui.soft("Until {date}", {"date": T.day(int(e.ends))})]
		if e.choice != "" and not e.decided:
			for c in Events.CHOICES[e.choice]:
				var pays: bool = c.id in ["present", "comply", "open"]
				body.append(Ui.row([Ui.button(c.name, func(): Game.act(Events.decide(w, int(e.id), c.id), "Decided."), "main" if pays else ""), Ui.soft(c.text), Ui.text(T.money(e.cost) if pays else "", {}, 14, Ui.SOFT)]))
		elif e.choice != "":
			body.append(Ui.chip("Decided", Ui.GOOD))
		page.add_child(Ui.section(d.name, body))
	var old := Showroom.decisions(w)
	if old:
		page.add_child(Ui.section("What you decided, and what came of it", old))
	var past: Array = w.news.filter(func(n): return n.kind == "world")
	page.add_child(Ui.section("Earlier", past.slice(0, 20).map(Screens.news_line) if past else [Ui.soft("Nothing here yet.")]))
	return page
