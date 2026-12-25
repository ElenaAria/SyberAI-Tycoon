class_name Service
extends RefCounted
## Deployment centre and AI marketplace.

# ---------- deployment ----------

static func hosting(app: App, w: Dictionary) -> Control:
	var s := Infra.split(w)
	var requests := 0.0
	var wait := 0.0
	for d in w.deployments:
		requests += d.requests
		wait += d.latency * d.requests
	var open: Array = w.outages.filter(func(o): return o.state == "open")
	var free: Array = Chooser.usable(w).filter(func(m): return Hosting.of_model(w, int(m.id)).is_empty())
	var head := []
	if free:
		head.append(Ui.button("Deploy a model", func(): deploy(app, w, free), "main"))
	var page := Ui.col([Screens.head("Deployment centre", "Every product answers through a service that runs its model. Servers, requests and outages are all simulated.", head),
		Ui.figures([["Requests a day", T.short(requests), T.t("{n} tokens", {"n": T.short(requests * Ai.TOKENS_PER_REQUEST)})], ["Uptime this month", T.pct(Hosting.uptime(w) / 100.0, 2), T.t("{n} open outages", {"n": open.size()}) if open else T.t("no outage"), Ui.INK if Hosting.uptime(w) > 99.0 else Ui.BAD], ["Answer time", "%d ms" % roundi(wait / requests) if requests > 0.0 else "–", T.t("on average")],
			["Computing needed", T.t("{n} units", {"n": T.dec(s.need, 1)}), T.t("short by {n}", {"n": T.pct(s.shortage)}) if s.shortage > 0.005 else T.t("fully served")], ["Hosting cost a month", T.money(Hosting.month_cost(w) + Infra.edge_month(w)), T.t("without computing")]])], 16)
	for o in open:
		page.add_child(_outage(app, w, o))
	if w.deployments.is_empty():
		page.add_child(Ui.section("Nothing is deployed", [Ui.para("Launch a product, or deploy a model yourself: its service then appears here.")]))
	for d in w.deployments:
		page.add_child(_service(w, d))
	var i: Dictionary = w.infra
	page.add_child(Screens.two(Ui.section("Hosting capacity", [
			Ui.field("Units of hosting capacity", Ui.number(i.edge, 0, 1e6, maxf(1.0, snappedf(i.edge * 0.1, 1.0)), func(v): Game.act(Infra.set_edge(w, v))), T.t("{n} a unit each month. It stands close to customers, serves 12% more of them and is never used for training.", {"n": T.money(Ai.EDGE_CU_MONTH * World.mod(w, "compute") * w.cfg.costs)})),
			Ui.field("When computing is short, serve first", Ui.pick({"serving": "Customers", "training": "Model training (customers get half)"}, i["first"], func(k): i["first"] = k; Game.act(""))),
			Ui.button("More computing", func(): app.go("hardware"), "link")]),
		Ui.section("How the computing is divided", _shares(w, s))))
	var h: Array = w.api_stats.slice(-36)
	page.add_child(Screens.two(Ui.section("Requests a month", [Chart.lines(Screens.one("Requests a month", h.map(func(x): return x.requests)), Screens.month_labels(h), T.short, 140.0)]), Ui.section("Uptime", [Chart.lines(Screens.one("Uptime", h.map(func(x): return x.uptime), Ui.SERIES[2]), Screens.month_labels(h), func(v): return T.pct(v / 100.0), 140.0)])))
	var past: Array = w.outages.filter(func(o): return o.state != "open")
	past.reverse()
	page.add_child(Ui.section("Earlier outages", [Ui.table([["Service", 1.3], ["Cause", 1.8], ["Began", 1.1], ["Lasted", 0.8, true], ["Requests lost", 0.9, true], ["Ended by", 1.4]], past.slice(0, 12).map(func(o): return [o.name, Ai.CAUSES[o.cause].name, T.day(int(o.day)), T.t("{n} days", {"n": maxi(1, int(o.ended) - int(o.day))}), T.short(o.lost), {"": "The infrastructure team", "hand": "You, with your own hands"}.get(o.fix, Ai.FIXES.get(o.fix, {}).get("name", ""))]), "No outage so far.")]))
	return page

static func _shares(w: Dictionary, s: Dictionary) -> Array:
	var all: float = maxf(0.01, s.capacity)
	var out := []
	for d in w.deployments:
		var x: float = s.by.get(d.id, 0.0)
		if x > 0.0:
			out.append(Ui.meter(d.name, T.t("{n} units", {"n": T.dec(x, 1)}), x / all, Ui.SERIES[0]))
	out.append(Ui.meter("Experiments", T.t("{n} units", {"n": T.dec(s.research, 1)}), s.research / all, Ui.SERIES[6]))
	out.append(Ui.meter("Training" if Rnd.training_wanted(w) else "Free", T.t("{n} units", {"n": T.dec(s.training, 1)}), s.training / all, Ui.SERIES[2]))
	return out

static func _outage(app: App, w: Dictionary, o: Dictionary) -> Control:
	var acts := [Ui.row([Ui.disabled(Ui.button("Repair it yourself", func(): Patch.open(app, w, "service", int(o.id), o.name)), Cables.why_not(w)), Ui.soft("A cupboard full of cables, and you. It works at once when you find the way."), Ui.text(T.t("free"), {}, 14, Ui.SOFT)])]
	for k in Ai.FIXES:
		var cost := Hosting.fix_cost(w, o, k)
		acts.append(Ui.row([Ui.disabled(Ui.button(Ai.FIXES[k].name, func(): Game.act(Hosting.fix(w, int(o.id), k), "The service is running again."), "main" if k == "cloud" else ""), "You already tried that." if o.tried.has(k) else ""), Ui.soft(Ai.FIXES[k].text), Ui.text(T.money(cost) if cost > 0.0 else T.t("free"), {}, 14, Ui.SOFT)]))
	var p := Ui.section("{name} is down", [Ui.para("{cause}, since {date}. {n} of its requests fail. Left alone, the team needs about {days} more days.", {"cause": "=" + Ai.CAUSES[o.cause].name, "date": T.day(int(o.day)), "n": T.pct(o.share), "days": maxi(1, ceili(o.left))})] + acts, {"name": o.name})
	p.add_theme_stylebox_override("panel", Ui.box(Color("2a1517"), 10, Color("7c332f"), Vector2(18, 16)))
	return p

static func _service(w: Dictionary, d: Dictionary) -> Control:
	var id := int(d.id)
	var users := Hosting.products(w, d)
	var regions := int(w.infra.regions.size())
	var tiers := {}
	for k in Ai.TIERS:
		if int(Ai.TIERS[k].stage) <= int(w.co.stage) and int(Ai.TIERS[k].get("regions", 0)) <= regions or k == d.tier:
			tiers[k] = "%s, %s" % [T.t(Ai.TIERS[k].name), T.money(Ai.TIERS[k].fee)]
	var o := Hosting.outage(w, id)
	var state := Ui.chip("Down", Ui.BAD) if o else (Ui.chip("Overloaded", Ui.AMBER) if d.load > 1.02 else (Ui.chip("Running", Ui.GOOD) if users else Ui.chip("Waiting for a product", Ui.SOFT)))
	var h: Array = d.history.slice(-1)
	return Ui.panel([
		Ui.row([Ui.col([Ui.title(d.name), Ui.soft("Used by: {list}", {"list": ", ".join(users.map(func(p): return p.name)) if users else "–"})], 0), state, Ui.disabled(Ui.button("Stop the service", func(): Game.act(Hosting.stop(w, id), "The service has stopped.")), "A product still uses this model." if w.products.any(func(p): return p.stage != "retired" and int(p.model) == int(d.model)) else "")]),
		Ui.figures([["Requests a day", T.short(d.requests), T.t("{n} tokens", {"n": T.short(d.tokens)})], ["Answer time", "%d ms" % roundi(d.latency) if d.latency > 0.0 else "–", ""], ["Load", T.pct(d.load), T.t("{a} of {b} units", {"a": T.dec(d.need, 1), "b": T.dec(d.got, 1)}), Ui.INK if d.load <= 1.0 else Ui.BAD], ["Uptime last month", T.pct(h[0].uptime / 100.0, 2) if h else "–", T.t("{n} days without an outage", {"n": int(d.good_days)})], ["Cost a month", T.money(Hosting.cost_of(w, d)), T.t("computing and fees")]]),
		Ui.row([Ui.field("Safety net", Ui.pick(tiers, d.tier, func(k): Game.act(Hosting.set_option(w, id, "tier", k))), Ai.TIERS[d.tier].text), Ui.field("Answer speed", Ui.pick(Screens.names(Ai.SPEEDS), d.speed, func(k): Game.act(Hosting.set_option(w, id, "speed", k))), Ai.SPEEDS[d.speed].text), Ui.field("Request limits", Ui.pick(Screens.names(Ai.LIMITS), d.limit, func(k): Game.act(Hosting.set_option(w, id, "limit", k))), Ai.LIMITS[d.limit].text),
			Ui.field("Computing kept free", Ui.number(d.cu, 0, 1e6, maxf(1.0, snappedf(maxf(d.need, d.cu) * 0.1, 1.0)), func(v): Game.act(Hosting.set_cards(w, id, v))), "0: as much as customers need." if d.mode == "auto" else "Always reserved for this service.")], 16),
		Ui.row([Ui.grow(Ui.col([Ui.check("Rent computing for the busiest hours", d.get("burst", false), func(on): Game.act(Hosting.set_flag(w, id, "burst", on))), Ui.soft("Pays by the hour when your own isn't enough: {n} today.", {"n": T.money(Hosting.burst_cost(w, d))}, 13)], 0)), Ui.grow(Ui.col([Ui.check("Remember common answers", d.get("cache", false), func(on): Game.act(Hosting.set_flag(w, id, "cache", on))), Ui.soft("16% less computing and faster, but some answers sound alike.", {}, 13)], 0))], 16)], 18, 12)

static func deploy(app: App, w: Dictionary, free: Array) -> void:
	var f := {"model": int(Chooser.best(free, "").id)}
	app.dialog("Deploy a model", func(a: App, b: VBoxContainer):
		b.add_child(Ui.para("The service runs from now on and costs a small fee. It takes computing only when a product sends it requests, unless you reserve some."))
		b.add_child(Chooser.field(a, w, "Model", int(f.model), {"list": free}, func(k): f.model = k; a.redraw_dialog()))
		b.add_child(Ui.button("Deploy", func():
			if Game.act(Hosting.deploy(w, int(f.model)), "The model runs on our servers."):
				a.close_dialog(), "main")), 480.0)

# ---------- marketplace ----------

const OFFERS := [["api", "API product", "Developers pay for tokens and build on your model."], ["chat", "Subscription", "A fixed price a month for people or teams."], ["special", "Specialised AI service", "Made for one industry or one kind of work."], ["suite", "Enterprise package", "Accounts, support and a service agreement in one price."], ["private", "Private hosting contract", "Each client gets computing of its own."]]

static func shop(app: App, w: Dictionary) -> Control:
	var live := Products.live(w)
	var sum := {"requests": 0.0, "income": 0.0, "cost": 0.0, "customers": 0.0, "lost": 0.0}
	for p in live:
		sum.requests += p.usage * 30.0
		sum.income += p.customers * Products.pay_per_customer(w, p)
		sum.cost += Products.month_cost(w, p)
		sum.customers += p.customers
		sum.lost += p.customers * p.churn
	var page := Ui.col([Screens.head("AI marketplace", "Everything you sell, as a business: tokens, prices, running costs and customers who stay.", [Ui.button("New offer", func(): Work.create(app, w), "main")]),
		Ui.figures([["Customers", T.num(sum.customers), T.t("{n} offers", {"n": live.size()})], ["Requests a month", T.short(sum.requests), T.t("simulated")], ["Tokens a month", T.short(sum.requests * Ai.TOKENS_PER_REQUEST), ""], ["Revenue a month", T.money(sum.income), ""], ["Running costs", T.money(sum.cost), T.t("margin {n}", {"n": T.pct(1.0 - sum.cost / sum.income)}) if sum.income > 0.0 else ""], ["Customers who stay", T.pct(1.0 - sum.lost / sum.customers, 1) if sum.customers > 0.0 else "–", T.t("each month")]])], 16)
	var chosen := Products.find(w, int(app.ui_state.get("offer", 0)))
	if chosen.is_empty() or chosen.stage != "live":
		chosen = live[0] if live else {}
	var rows := []
	for p in live:
		var share: float = p.customers / maxf(1.0, w.market[p.segment].accounts - w.market[p.segment].unserved)
		rows.append([Ui.button(p.name, func(): app.ui_state.offer = int(p.id); app.redraw(), "link"), Ui.pair(C.PRODUCT_KINDS[p.kind].name, C.PRICING[p.pricing].name), T.num(p.customers), T.short(p.usage * Ai.TOKENS_PER_REQUEST * 30.0), T.money(p.customers * Products.pay_per_customer(w, p)), T.money(Products.month_cost(w, p)), T.dec(p.satisfaction, 0), T.dec(p.rep, 0), T.pct(1.0 - p.churn, 1), T.pct(share, 1)])
	page.add_child(Ui.section("Your offers", [Ui.table([["Offer", 1.4], ["Kind and pricing", 1.7], ["Customers", 0.8, true], ["Tokens", 0.7, true], ["Revenue", 0.8, true], ["Running costs", 0.8, true], ["Satisfaction", 0.8, true], ["Reputation", 0.75, true], ["Stay", 0.6, true], ["Popularity", 0.75, true]], rows, "You sell nothing yet. Train a model, then make an offer.")]))
	if chosen:
		page.add_child(_offer(app, w, chosen))
	var kinds := []
	for x in OFFERS:
		var why := ""
		if not Products.kind_open(w, x[0]):
			why = "That kind of product opens at a later company stage."
		elif not C.PRODUCT_KINDS[x[0]].segments.any(func(s): return Products.segment_open(w, s)):
			why = "That market opens at a later company stage."
		kinds.append(Ui.row([Ui.col([Ui.strong(x[1]), Ui.soft(x[2], {}, 13)], 0), Ui.text("{n} on sale", {"n": live.filter(func(p): return p.kind == x[0]).size()}, 14, Ui.SOFT), Ui.disabled(Ui.button("Offer it", func(): Work.create(app, w, x[0])), why)]))
	page.add_child(Ui.section("What you can offer", kinds))
	page.add_child(_market(app, w))
	var h: Array = w.api_stats.slice(-36)
	page.add_child(Screens.two(Ui.section("Tokens a month", [Chart.lines(Screens.one("Tokens a month", h.map(func(x): return x.tokens)), Screens.month_labels(h), T.short, 150.0)]), Ui.section("Revenue and running costs", [Chart.lines([{"name": "Revenue", "color": Ui.SERIES[0], "points": h.map(func(x): return x.income)}, {"name": "Running costs", "color": Ui.SERIES[1], "points": h.map(func(x): return x.cost)}], Screens.month_labels(h), T.money, 150.0)])))
	return page

static func _offer(app: App, w: Dictionary, p: Dictionary) -> Control:
	var id := int(p.id)
	var pricing := {}
	for k in C.PRICING:
		if Products.pricing_open(w, k) or k == p.pricing:
			pricing[k] = C.PRICING[k].name
	var usual := Products.usual_price(p)
	var price := [Ui.field("Pricing model", Ui.pick(pricing, p.pricing, func(k): Game.act(Products.change_pricing(w, id, k))), C.PRICING[p.pricing].text)]
	if p.pricing in ["tokens", "payg"]:
		var each := Products.token_price(p)
		price.append(Ui.field("Price of a million tokens", Ui.number(each, 0.01, 1e6, maxf(0.5, snappedf(each * 0.05, 0.5)), func(v): Game.act(Products.set_token_price(w, id, v), "The price is changed.")), T.t("Customers expect about {n}. An average customer then pays {month} a month.", {"n": T.money(usual / Products.tokens_each(p)), "month": T.money(p.price)})))
	else:
		price.append(Ui.field("Price a month", Ui.number(p.price, 0.5, 100000, maxf(0.5, snappedf(p.price * 0.05, 0.5)), func(v): Game.act(Products.change_price(w, id, v), "The price is changed.")), T.t("Customers expect about {n}. That is {each} for a million tokens.", {"n": T.money(usual), "each": T.money(Products.token_price(p))})))
	if p.pricing == "freemium":
		price.append(Ui.field("Free tier", Ui.pick({0.05: "50,000 tokens a month", 0.1: "100,000 tokens a month", 0.2: "200,000 tokens a month", 0.5: "500,000 tokens a month", 1.0: "1 million tokens a month"}, p.quota, func(k): Game.act(Products.set_quota(w, id, k), "The free tier is changed.")), "A larger free tier brings more users, more requests and fewer who pay."))
	price.append(Ui.check("Customers may share feedback as training data", p.collect, func(on): Game.act(Products.set_collect(w, id, on))))
	price.append(Ui.soft("It fills a dataset of its own. Without a legal team, some customers dislike it.", {}, 13))
	var h: Array = p.history.slice(-24)
	var figures := Ui.col([Ui.meter("Satisfaction", T.dec(p.satisfaction, 0), p.satisfaction / 100.0, Ui.score_color(p.satisfaction)), Ui.meter("Reputation of the product", T.dec(p.rep, 0), p.rep / 100.0, Ui.score_color(p.rep)),
		Ui.soft("Since launch: {requests} requests, {tokens} tokens, {income} revenue.", {"requests": T.short(p.requests), "tokens": T.short(p.tokens), "income": T.money(p.income)}),
		Chart.lines([{"name": "Revenue", "color": Ui.SERIES[0], "points": h.map(func(x): return x.get("income", x.mrr))}, {"name": "Running costs", "color": Ui.SERIES[1], "points": h.map(func(x): return x.get("cost", 0.0))}], Screens.month_labels(h), T.money, 130.0)], 10)
	return Ui.section("{name}", [Screens.two(Ui.col(price, 10), figures), Ui.row([Ui.button("Product page", func(): app.go("products"), "link"), Ui.button("Its service", func(): app.go("hosting"), "link")], 16)], {"name": p.name})

static func _market(app: App, w: Dictionary) -> Control:
	var seg: String = app.ui_state.get("shop_market", w.co.focus)
	var pick := Ui.pick(Screens.names(C.SEGMENTS), seg, func(k): app.ui_state.shop_market = k; app.redraw())
	pick.custom_minimum_size.x = 230
	pick.size_flags_horizontal = Control.SIZE_SHRINK_END
	var each: float = C.SEGMENTS[seg].usage * Products.REQUESTS * 30.0 * Ai.TOKENS_PER_REQUEST / 1e6
	var offers := Market.offers(w, seg)
	offers.sort_custom(func(a, b): return a.customers > b.customers)
	var rows := []
	for o in offers:
		var name := ""
		if o.player:
			name = Models.full_name(Rnd.model(w, int(Products.find(w, int(o.id)).model)))
		else:
			name = Models.full_name(Rivals.find(w, o.id).models[-1])
		rows.append([Ui.strong(o.name, {}, 14, Ui.ACCENT if o.player else Ui.INK), name, T.dec(o.quality, 0), T.money(o.price), T.money(o.price / each), T.num(o.customers), Ui.meter("", T.pct(o.customers / maxf(1.0, w.market[seg].accounts - w.market[seg].unserved)), o.customers / maxf(1.0, w.market[seg].accounts - w.market[seg].unserved), Ui.ACCENT if o.player else Color("3d5064"))])
	return Ui.panel([Ui.row([Ui.grow(Ui.title("What others offer")), pick]), Ui.table([["Company", 1.4], ["Model", 1.1], ["Quality", 0.6, true], ["Price a month", 0.8, true], ["Million tokens", 0.8, true], ["Customers", 0.9, true], ["Share", 1.2]], rows, "Nobody serves this market yet.")])
