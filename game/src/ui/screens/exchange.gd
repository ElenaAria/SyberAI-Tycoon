class_name Exchange
extends RefCounted
## The stock exchange, and small companies for sale.

## Two pages behind one entry of the menu.
static func tabs(app: App, now: String, list: Array) -> Control:
	var out := []
	for x in list:
		out.append(Ui.button(x[1], func(): app.go(x[0]), "main" if x[0] == now else ""))
	return Ui.flow(out, 8)

const MONEY := [["investors", "Investors"], ["stock", "Stock exchange"]]
const OTHERS := [["rivals", "Competitors"], ["startups", "Start-ups for sale"], ["pacts", "Patents and alliances"]]

static func stock(app: App, w: Dictionary) -> Control:
	var s := Stock.of(w)
	var page := Ui.col([Screens.head("Stock exchange", "Everybody can own a piece of the company. That brings a lot of money, and three-monthly reports that strangers judge."), tabs(app, "stock", MONEY)], 16)
	if not Stock.listed(w):
		_before(app, w, s, page)
		return page
	var first: float = s.issue_price
	page.add_child(Ui.figures([["Price of a share", T.price(s.price), T.t("{n} since the first day", {"n": ("+" if s.price >= first else "−") + T.pct(absf(s.price / first - 1.0))}), Ui.GOOD if s.price >= first else Ui.BAD],
		["The company on the exchange", T.money(w.co.valuation), T.t("{n} shares", {"n": T.short(s.shares)})], ["Your shares are worth", T.money(w.co.valuation * Invest.founder(w)), T.t("you own {n}", {"n": T.pct(Invest.founder(w), 1)})],
		["What the figures say", T.price(s.fair), T.t("expensive") if s.mood > 1.15 else (T.t("cheap") if s.mood < 0.87 else T.t("about right"))], ["Confidence of the owners", T.dec(w.invest.confidence, 0), T.t("of 100"), Ui.score_color(w.invest.confidence)]]))
	var days: Array = s.days.slice(-104)
	page.add_child(Ui.section("The share price", [Chart.lines([{"name": "Price of a share", "color": Ui.SERIES[0], "points": days.map(func(d): return d[1])}, {"name": "What the figures say", "color": Ui.SERIES[1], "points": days.map(func(d): return d[2])}], days.map(func(d): return T.day(int(d[0]))), T.price, 220.0) if days.size() > 1 else Ui.soft("The first weeks have to pass before there is a curve.")]))
	# the next report
	var got := Stock._last(w, int(s.quarter)) if int(s.quarter) > 0 else {"income": 0.0, "profit": 0.0}
	var next := [Ui.meter(T.t("Income, {n} of 3 months", {"n": int(s.quarter)}), "%s / %s" % [T.money(got.income), T.money(s.target.income)], got.income / maxf(1.0, s.target.income), Ui.SERIES[0]),
		Ui.row([Ui.grow(Ui.soft("Profit so far {a}, expected {b}", {"a": T.money(got.profit), "b": T.money(s.target.profit)}, 14))]), Ui.rule()]
	if s.outlook == "mid":
		next.append(Ui.soft("Once before each report you can say what you expect.", {}, 13))
		for k in ["low", "high"]:
			next.append(Ui.row([Ui.button(Stock.OUTLOOK[k].name, func(): Game.act(Stock.say(w, k), "The market heard you.")), Ui.soft(Stock.OUTLOOK[k].text, {}, 13)], 10))
	else:
		next.append(Ui.chip(Stock.OUTLOOK[s.outlook].name, Ui.AMBER))
	var rows: Array = s.reports.slice(-6).map(func(r): return [T.month(int(r.day)), T.money(r.income), T.money(r.want), T.money(r.profit), Ui.strong(("+" if r.move >= 0.0 else "−") + T.pct(absf(r.move)), {}, 14, Ui.GOOD if r.move >= 0.0 else Ui.BAD)])
	rows.reverse()
	page.add_child(Screens.two(Ui.section("The next report", next), Ui.section("Earlier reports", [Ui.table([["", 1.0], ["Income", 1.0, true], ["Expected", 1.0, true], ["Profit", 1.0, true], ["Shares", 0.7, true]], rows, "The first report comes after three months.")])))
	# shares
	var f: Dictionary = app.ui_state.get_or_add("shares", {"back": 1.0, "new": 5.0})
	var back: float = f.back / 100.0 * w.co.valuation / 1.02
	var fresh: float = w.co.valuation * 0.96 * (f["new"] / 100.0) / (1.0 - f["new"] / 100.0)
	page.add_child(Screens.two(Ui.section("For the owners", [
		Ui.field("Part of the profit paid out", Ui.number(s.pay * 100.0, 0, 80, 5, func(v): Game.act(Stock.set_pay(w, v / 100.0))), "Dividends every three months make owners patient and the price steadier. A smaller dividend than before frightens them."),
		Ui.soft("{n} paid out so far", {"n": T.money(s.paid)}, 13)]),
		Ui.section("Buying and selling shares", [
			Ui.row([Ui.grow(Ui.field("Buy back, % of all shares", Ui.number(f.back, 0.5, 5, 0.5, func(v): f.back = v; app.redraw()))), Ui.button("Buy back for {price}", func(): app.confirm("Buy shares back?", "It costs {price}. Everybody who keeps their shares owns more of the company, you too.", "Buy them", func(): Game.act(Stock.buy_back(w, back)), {"price": T.money(back)}), "", {"price": T.money(back)})], 12),
			Ui.row([Ui.grow(Ui.field("Sell new shares, % of the company", Ui.number(f["new"], 1, 10, 1, func(v): f["new"] = v; app.redraw()))), Ui.button("Sell for {price}", func(): app.confirm("Sell new shares?", "It brings {price}. Your own part gets smaller.", "Sell them", func(): Game.act(Stock.issue(w, f["new"] / 100.0)), {"price": T.money(fresh)}), "", {"price": T.money(fresh)})], 12)])))
	var part := Stock.raider_part(w)
	if part > 0.0:
		var r := Stock.raider(w)
		page.add_child(Ui.section("{rival} collects our shares", [Ui.meter(T.t("Part of the company"), T.pct(part, 1), part / 0.334, Ui.BAD if part > 0.2 else Ui.AMBER), Ui.para("Rivals buy while the shares are cheap. With a third of them, and more than you own, they take the company over: the game would be lost."),
			Ui.row([Ui.button("Buy them out for {price}", func(): Game.act(Stock.end_raid(w), "Those shares are gone."), "main", {"price": T.money(Stock.raider_price(w))}), Ui.soft("Or let the price rise: then they sell by themselves.", {}, 13)], 10)], {"rival": r.name}))
	return page

static func _before(app: App, w: Dictionary, s: Dictionary, page: Control) -> void:
	var rows := []
	for n in Stock.needs(w):
		rows.append([Ui.text(n[0], {}, 14), n[1], n[2], Ui.chip("Yes" if n[3] else "Not yet", Ui.GOOD if n[3] else Ui.SOFT)])
	var why := Stock.problem(w)
	var todo := []
	match s.state:
		"road":
			todo = [Ui.meter("Banks and lawyers read the books", T.t("{n} days left", {"n": int(s.until) - int(w.day)}), 1.0 - (int(s.until) - int(w.day)) / float(Stock.TRY_DAYS), Ui.AMBER), Ui.soft("A strong last quarter helps now: whoever wants shares looks at it.")]
		"open":
			var f: Dictionary = app.ui_state.get_or_add("listing", {"share": 15.0, "ask": "fair"})
			var part: float = f.share / 100.0
			var want := Stock.interest(w, part, f.ask)
			todo = [Ui.field("Part of the company to sell, %", Ui.number(f.share, 5, 35, 1, func(v): f.share = v; app.redraw())),
				Ui.field("Price", Ui.pick(Screens.names(Stock.ASKS), f.ask, func(k): f.ask = k; app.redraw()), Stock.ASKS[f.ask].text),
				Ui.meter("Who wants them", T.t("{n} buyers for every share", {"n": T.dec(want, 1)}), want / 3.0, Ui.GOOD if want >= 1.3 else (Ui.AMBER if want >= 1.0 else Ui.BAD)),
				Ui.table([["", 1.6], ["", 1.0, true]], [[T.t("Money for the company"), T.money(Stock.proceeds(w, part, f.ask) * (1.0 - Stock.FEE))], [T.t("You own afterwards"), T.pct(Invest.founder(w) * (1.0 - part), 1)]]),
				Ui.row([Ui.button("Ring the bell", func(): app.confirm("Go to the stock exchange?", "There is no way back. From then on strangers own part of the company, and every three months they want to see results.", "Ring the bell", func(): Game.act(Stock.list(w, part, f.ask))), "main"), Ui.soft("Until {date}", {"date": T.day(int(s.until))}, 13)], 10)]
			if want < 1.0:
				todo.append(Ui.para("With this price the listing would fail.", {}, 14, Ui.BAD))
		_:
			todo = [Ui.para("Banks and lawyers prepare the listing for three months. After that you choose how much to sell, and the price."), Ui.disabled(Ui.button("Prepare the listing ({cost})", func(): Game.act(Stock.prepare(w), "The banks begin."), "main", {"cost": T.money(Stock.prepare_cost(w))}), why)]
			if why != "":
				todo.append(Ui.soft(why, {}, 13))
	page.add_child(Screens.two(Ui.section("What the exchange asks for", [Ui.table([["", 2.0], ["Now", 1.2, true], ["Wanted", 1.2, true], ["", 0.7]], rows)]), Ui.section("The way there", todo)))
	page.add_child(Ui.section("What changes", ["The company gets a lot of money at once, much more than from investors.", "Its value moves every day with the share price, and so does what the bank lends.", "Every three months the results are compared with what was expected: good ones lift the price, bad ones sink it.", "If the shares are cheap for long, a rival can collect them and take the company over."].map(func(t): return Ui.para(t, {}, 14))))

# ---------- small companies ----------

static func startups(app: App, w: Dictionary) -> Control:
	var o := Startups.of(w)
	var page := Ui.col([Screens.head("Start-ups for sale", "Buying one is faster than hiring, researching and advertising. Rivals look at the same ones."), tabs(app, "startups", OTHERS)], 16)
	if int(w.co.stage) < Startups.STAGE:
		page.add_child(Ui.panel([Ui.soft("That opens at a later company stage.")]))
		return page
	if o.list.is_empty():
		page.add_child(Ui.panel([Ui.soft("Nobody wants to sell right now. New ones turn up every few weeks.")]))
	for s in o.list:
		page.add_child(_startup(app, w, s))
	if o.bought:
		page.add_child(Ui.section("Bought so far", [Ui.table([["Company", 1.4], ["Date", 1.0], ["Price", 1.0, true], ["What came with it", 3.0]], o.bought.map(func(b): return [Ui.strong(b.name, {}, 14), T.day(int(b.day)), T.money(b.price), Ui.text(_got(b.got), {}, 13)]))]))
	return page

static func _got(g: Dictionary) -> String:
	var out := []
	if g.has("team"): out.append(T.t("{n} people", {"n": int(g.team)}))
	if g.has("topic"): out.append(T.t("research: {name}", {"name": "=" + C.TOPICS[g.topic].name}))
	if g.has("customers"): out.append(T.t("{n} customers", {"n": T.num(g.customers)}))
	if g.has("data"): out.append(T.t("data: {n}", {"n": Data.amount(g.data)}))
	return ", ".join(out)

static func _startup(app: App, w: Dictionary, s: Dictionary) -> Control:
	var rows := []
	for k in s.has:
		var x = s.has[k]
		var what := ""
		match k:
			"team": what = T.t("{n} × {role}, {level}", {"n": int(x.n), "role": "=" + C.ROLES[x.role].name, "level": "=" + C.LEVELS[int(x.level)]})
			"topic": what = T.t("{name}: {part} done", {"name": "=" + C.TOPICS[x.id].name, "part": T.pct(x.part)})
			"customers": what = T.t("{n} in the market {market}", {"n": T.num(x), "market": "=" + C.SEGMENTS[s.segment].name})
			"data": what = T.t("{n}, quality {q}", {"n": Data.amount(x.tokens), "q": T.dec(x.quality, 0)})
		rows.append([Ui.col([Ui.strong(Startups.KINDS[k].name, {}, 14), Ui.soft(Startups.KINDS[k].text, {}, 13)], 0), what])
	var warn := []
	if s.has.has("team"):
		var free := maxi(0, Campus.desk_room(w) - Life.desks(w))
		if free < int(s.has.team.n):
			warn.append(Ui.para("Only {n} desks are free: the others would leave.", {"n": free}, 13, Ui.AMBER))
	if s.has.has("customers") and not Products.live(w).any(func(p): return p.segment == s.segment):
		warn.append(Ui.para("You have no product in this market, so its customers would be lost.", {}, 13, Ui.AMBER))
	var f: Dictionary = app.ui_state.get_or_add("bid_%d" % int(s.id), {"price": s.ask, "seen": 0.0})
	var low: float = s.bid.price * Startups.STEP if s.bid else 0.0
	if f.price < low:
		f.price = ceilf(low / 1000.0) * 1000.0
	var deal := [Ui.row([Ui.grow(Ui.soft("Asks for")), Ui.strong(T.money(s.ask), {}, 18)])]
	if s.bid.is_empty():
		deal.append(Ui.soft("Nobody has made an offer yet. On sale until {date}.", {"date": T.day(int(s.until))}, 13))
	else:
		var mine: bool = s.bid.who == "you"
		deal.append(Ui.meter(T.t("Your bid: {n}", {"n": T.money(s.bid.price)}) if mine else T.t("{rival} bids {n}", {"rival": Rivals.info(s.bid.who).get("name", ""), "n": T.money(s.bid.price)}), T.t("{n} days left", {"n": maxi(0, int(s.ends) - int(w.day))}), 1.0 - (int(s.ends) - int(w.day)) / float(Startups.DAYS), Ui.GOOD if mine else Ui.BAD))
	if not s.bid or s.bid.who != "you":
		deal.append(Ui.row([Ui.grow(Ui.number(f.price, 1000, 1e12, maxf(1000.0, snappedf(s.ask * 0.05, 1000.0)), func(v): f.price = v; app.redraw())), Ui.disabled(Ui.button("Bid", func(): Game.act(Startups.bid(w, int(s.id), f.price), "The bid is made."), "main"), "" if Fin.can_pay(w, f.price) else "There isn't enough cash for that.")], 8))
	else:
		deal.append(Ui.soft("If nobody bids more, and it is enough for the founders, the company is yours.", {}, 13))
	return Ui.panel([Ui.row([Ui.grow(Ui.col([Ui.row([Ui.title(s.name), Ui.chip(C.SEGMENTS[s.segment].name, Ui.SERIES[0])], 10), Ui.table([["", 2.0], ["", 1.6]], rows)] + warn, 10), 2.0), Ui.grow(Ui.col(deal, 10))], 24)])
