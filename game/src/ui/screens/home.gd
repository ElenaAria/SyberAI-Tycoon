class_name Home
extends RefCounted

## How a figure changed since last month: "+3.2%", green when that is good.
static func _change(now: float, before: float, good_up := true) -> Control:
	if absf(before) < 0.0001:
		return Ui.text("no month to compare yet", {}, 12, Ui.FAINT)
	var d := now / before - 1.0
	var up := d >= 0.0
	return Ui.row([Ui.text(("↗ " if up else "↘ ") + T.pct(absf(d), 1), {}, 13, Ui.GOOD if up == good_up else Ui.BAD, Ui.bold), Ui.text("since last month", {}, 12, Ui.SOFT)], 6)

static func _card(icon: String, color: Color, name: String, value: String, points: Array, now: float, good_up := true) -> Control:
	var v := Ui.text(value, {}, 25, Ui.INK, Ui.head)
	var before: float = points[-1] if points else 0.0
	return Ui.panel([Ui.row([Icons.badge(icon, color), Ui.grow(Ui.text(name, {}, 14))], 10), Ui.row([Ui.grow(v), Shapes.spark(points.slice(-14) + [now], color)], 6), _change(now, before, good_up)], 15, 7)

static func dashboard(app: App, w: Dictionary) -> Control:
	var page := Ui.col([], 14)
	var h: Array = w.fin.history
	var live := Products.live(w)
	var mrr := Products.mrr(w)
	var share := Market.player_share(w)
	var lost := 0.0
	var all := 0.0
	for p in live:
		lost += p.churn * p.customers
		all += p.customers
	var churn: float = lost / all if all > 0.0 else 0.0
	var left := h.map(func(r): return r.get("churn", 0.0))
	var narrow: bool = app.size.x < 1300.0 # the smallest windows: more rows instead of wider ones
	var cards := GridContainer.new()
	cards.columns = 3 if narrow else 5
	cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for k in ["h_separation", "v_separation"]:
		cards.add_theme_constant_override(k, 12)
	for x in [
		_card("money", Ui.SERIES[0], "Monthly revenue", T.money(mrr), h.map(func(r): return r.mrr), mrr),
		_card("people", Ui.SERIES[1], "Customers", T.num(all), h.map(func(r): return r.customers), all),
		_card("share", Ui.SERIES[6], "Market share", T.pct(share, 2 if share < 0.1 else 1), h.map(func(r): return r.share), share),
		_card("value", Ui.SERIES[3], "Company value", T.money(w.co.valuation), h.map(func(r): return r.valuation), w.co.valuation),
		_card("leave", Ui.SERIES[7], "Customers who leave", T.pct(churn, 1), left, churn, false)]:
		cards.add_child(Ui.grow(x))
	page.add_child(cards)
	# revenue against what its own past would let you expect
	var last: Array = h.slice(-24)
	var expected := []
	for i in last.size():
		var k: int = h.size() - last.size() + i
		if k < 2:
			expected.append(last[i].mrr)
		else:
			var a: float = h[maxi(0, k - 4)].mrr
			var b: float = h[k - 1].mrr
			var g: float = clampf(pow(b / a, 1.0 / float(k - 1 - maxi(0, k - 4))) - 1.0, -0.25, 0.4) if a > 500.0 and k - 1 > maxi(0, k - 4) else 0.0
			expected.append(b * (1.0 + g))
	var revenue := Ui.section("Revenue over time", [Chart.lines([{"name": "Revenue", "color": Ui.SERIES[0], "points": last.map(func(r): return r.mrr), "fill": true}, {"name": "Expected from the months before", "color": Ui.SOFT, "points": expected, "dash": true}], Screens.month_labels(last), T.money, 238.0)])
	page.add_child(Ui.row([Ui.grow(revenue, 2.35), Ui.grow(_insight(app, w))], 14))
	# where the money and the customers come from
	var sums := live.map(func(p): return [p, p.customers * Products.pay_per_customer(w, p)])
	sums.sort_custom(func(a, b): return a[1] > b[1])
	var rows := sums.slice(0, 6).map(func(x): return [x[0].name, Ui.meter("", T.pct(x[1] / maxf(1.0, mrr)), x[1] / maxf(1.0, mrr), Ui.SERIES[0]), T.money(x[1])])
	var by := {}
	for p in live:
		by[p.segment] = by.get(p.segment, 0.0) + p.customers
	var keys := by.keys()
	keys.sort_custom(func(a, b): return by[a] > by[b])
	var parts := []
	for i in mini(5, keys.size()):
		parts.append([C.SEGMENTS[keys[i]].name, by[keys[i]], Ui.SERIES[[1, 0, 6, 2, 3][i]]])
	if keys.size() > 5:
		var rest := 0.0
		for i in range(5, keys.size()):
			rest += by[keys[i]]
		parts.append(["Other markets", rest, Ui.EDGE])
	var events: Array = w.news.filter(func(n): return n.kind in ["alert", "rivals", "models", "world", "contracts", "products", "finance", "award", "infra", "research"]).slice(0, 6)
	var kinds := {"alert": ["Warning", Ui.BAD], "rivals": ["Rival", Ui.SERIES[4]], "models": ["Model", Ui.SERIES[1]], "world": ["World", Ui.SERIES[3]], "contracts": ["Contract", Ui.SERIES[2]], "products": ["Product", Ui.SERIES[0]], "finance": ["Money", Ui.SERIES[2]], "award": ["Award", Ui.AMBER], "infra": ["Hardware", Ui.SOFT], "research": ["Research", Ui.SERIES[6]]}
	var three := [
		Ui.grow(Ui.section("Revenue by product", [Ui.table([["Product", 1.2], ["Part of the revenue", 1.7], ["Revenue", 0.8, true]], rows, "Nothing is on sale yet.")])),
		Ui.grow(Ui.section("Customers by market", [Shapes.ring(parts, T.short(all), T.t("customers"), func(x): return T.pct(x, 1))])),
		Ui.grow(Ui.section("Latest events", events.map(func(n): return Ui.row([Ui.para(n.text, n.vars, 13), Ui.chip(kinds[n.kind][0], kinds[n.kind][1])], 8)) + [Ui.button("All news", func(): app.go("news"), "link")]))]
	page.add_child(Ui.row(three.slice(0, 2) if narrow else three, 14))
	if narrow:
		page.add_child(three[2])
	var c: Array = w.weeks.slice(-104)
	page.add_child(Screens.two(Ui.section("Work in progress", running(w)), Ui.section("Cash", [Chart.lines(Screens.one("Cash", c.map(func(x): return x.cash), Ui.SERIES[1]), c.map(func(x): return T.day(int(x.day))), T.money, 170.0)])))
	return page

## The most important thing to know now, and what else waits.
static func _insight(app: App, w: Dictionary) -> Control:
	var list := Auto.problems(w)
	var body := []
	if list.is_empty():
		body = [Ui.row([Icons.icon("spark", 20.0, Ui.GOOD), Ui.grow(Ui.text("Advisor", {}, 15)), Ui.chip("All well", Ui.GOOD)], 9), Ui.para("Nothing urgent. Let time run, or plan the next step.", {}, 17)]
	else:
		var p: Dictionary = list[0]
		var hard: bool = p.screen in ["finance", "hosting"]
		body = [Ui.row([Icons.icon("spark", 20.0, Ui.ACCENT), Ui.grow(Ui.text("Advisor", {}, 15)), Ui.chip("Urgent" if hard else "Needs you", Ui.BAD if hard else Ui.ACCENT)], 9), Ui.para(p.text, p.vars, 18), Ui.button("Go there", func(): app.go(p.screen), "main")]
		if list.size() > 1:
			body.append(Ui.rule())
			for q in list.slice(1, 5):
				body.append(Ui.row([Ui.para(q.text, q.vars, 13, Ui.SOFT), Ui.button("Go there", func(): app.go(q.screen), "link")], 8))
	var e := Invest.assessment(w)
	var worst := ""
	for k in e:
		if worst == "" or e[k] < e[worst]:
			worst = k
	body.append(Ui.rule())
	body.append(Ui.soft("Investors see the company's weakest side here:", {}, 13))
	body.append(Ui.meter(worst, T.dec(e[worst], 0), e[worst] / 100.0, Ui.score_color(e[worst])))
	return Ui.panel(body, 18, 10)

static func _used(w: Dictionary) -> float:
	var s := Infra.split(w)
	if s.capacity <= 0.0:
		return 0.0
	return 1.0 if Rnd.training_wanted(w) else s.serving / s.capacity

static func running(w: Dictionary) -> Array:
	var out := []
	if w.rnd.active != "":
		var t: Dictionary = C.TOPICS[w.rnd.active]
		var done: float = w.rnd.progress.get(w.rnd.active, 0.0)
		var pace := Rnd.points_per_day(w)
		out.append(Ui.meter(T.t("Research: {name}", {"name": "=" + t.name}), T.t("{n} days left", {"n": ceili((t.cost - done) / pace)}) if pace > 0.0 else T.t("nobody works on it"), done / t.cost, Ui.SERIES[6]))
	for p in w.programs:
		out.append(Ui.meter("%s %s: %s" % [p.name, p.version, T.t(Studio.STAGE[p.stage])], T.pct(Studio.part(w, p)), Studio.part(w, p), Ui.SERIES[0]))
	for j in w.data_jobs:
		out.append(Ui.meter(T.t("{job}: {name}", {"job": "=" + Ai.JOBS[j.kind].name, "name": Data.label(Data.find(w, int(j.set))) if int(j.set) else T.t("a new dataset")}), T.pct(j.done / j.work), j.done / j.work, Ui.SERIES[3]))
	for p in w.products:
		if p.stage == "building":
			out.append(Ui.meter(T.t("Building {name}", {"name": p.name}), T.pct(p.work_done / p.work), p.work_done / p.work, Ui.SERIES[2]))
	for c in Contracts.active(w):
		out.append(Ui.meter(T.t("Contract: {name}", {"name": c.client}), T.t("due in {n} days", {"n": int(c.due) - int(w.day)}) if int(c.due) >= int(w.day) else T.t("{n} days late", {"n": int(w.day) - int(c.due)}), c.work_done / c.work, Ui.SERIES[1]))
	if out.is_empty():
		out.append(Ui.soft("Nothing is under way. Choose a research topic or start a model programme."))
	return out

static func _metric(key: String, v: float) -> String:
	if key in ["mrr"]:
		return T.money(v)
	if key in ["share", "success", "failed_rate", "decision_quality"]:
		return T.pct(v)
	return T.num(v)

## What a stage or an autonomy level asks for, with how far the company is.
static func needs(w: Dictionary, need: Dictionary) -> Array:
	var out := []
	for k in need:
		var now := Progress.metric(w, k)
		var ok := Progress.met(w, k, float(need[k]))
		var aim := Progress.asks(k, float(need[k]))
		var falling: bool = k in ["capability_rank", "value_rank", "failed_rate"]
		var part: float = 1.0 if ok else (0.25 if falling else now / aim)
		out.append(Ui.meter(C.METRICS[k], "%s / %s%s" % [_metric(k, now), "≤ " if falling else "", _metric(k, aim)], part, Ui.GOOD if ok else Ui.AMBER))
	return out

static func progress(app: App, w: Dictionary) -> Control:
	var stage := int(w.co.stage)
	var page := Ui.col([Screens.head("Progress", "A stage is reached by what the company has achieved, never by waiting."), Exchange.tabs(app, "progress", Finale.TABS)], 16)
	var list := []
	for i in C.STAGES.size():
		var s: Dictionary = C.STAGES[i]
		var day: int = int(w.stats.get("stage_day_%d" % i, 0 if i == 0 else -1))
		list.append(Ui.row([Ui.mark(0, Ui.GOOD if i <= stage else Ui.EDGE, 20), Ui.grow(Ui.strong(s.name, {}, 15, Ui.INK if i <= stage else Ui.SOFT)), Ui.text(T.day(day) if day >= 0 else "", {}, 13, Ui.SOFT)], 10))
	var next := []
	if stage + 1 < C.STAGES.size():
		var n: Dictionary = C.STAGES[stage + 1]
		next = needs(w, n.need)
		next.append(Ui.strong("What it opens"))
		for u in n.unlocks:
			next.append(Ui.soft(u))
		if Era.year < Era.LAST:
			next.append(Ui.soft("What the world doesn't have yet still has to wait for its year.", {}, 13))
		page.add_child(Screens.two(Ui.section("Next: {stage}", next, {"stage": "=" + n.name}), Ui.section("Company stages", list), 1.3))
	else:
		page.add_child(Ui.section("Company stages", list))
	if Era.start < Era.LAST or Era.year >= 2028.0:
		var age := Era.age_now()
		var soon := []
		var kinds := {"topic": "Research", "card": "Graphics card", "market": "Market", "product": "Product", "pricing": "Pricing model", "design": "Model design", "server": "Server", "network": "Network"}
		for x in Era.coming(w).slice(0, 9):
			soon.append([T.t("about {year}", {"year": roundi(x.year)}), Ui.strong(x.name, {}, 14), kinds[x.kind]])
		page.add_child(Screens.two(Ui.section("The time you live in", [Ui.title(age.name, {}, 18), Ui.para(age.text), Ui.soft("Tests get harder, cards get faster and data gets older every year: what stands still falls behind.", {}, 13)]),
			Ui.section("What people expect next", [Ui.table([["When", 0.8], ["What", 1.8], ["Kind", 1.0]], soon, "Nobody dares to say.")]), 0.8))
	var wall := GridContainer.new()
	wall.columns = 3
	wall.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wall.add_theme_constant_override("h_separation", 18)
	wall.add_theme_constant_override("v_separation", 12)
	for k in C.ACHIEVEMENTS:
		var a: Dictionary = C.ACHIEVEMENTS[k]
		var got: bool = w.awards.has(k)
		wall.add_child(Ui.row([Ui.mark(3, Ui.AMBER if got else Ui.EDGE, 22), Ui.col([Ui.strong(a.name, {}, 15, Ui.INK if got else Ui.SOFT), Ui.soft(a.text, {}, 13)], 0)], 10))
	page.add_child(Ui.section("Achievements: {n} of {of}", [wall], {"n": w.awards.size(), "of": C.ACHIEVEMENTS.size()}))
	return page

static func news(app: App, w: Dictionary) -> Control:
	var kinds := {"": "Everything", "company": "Company", "models": "Models", "products": "Products", "people": "People", "contracts": "Contracts", "finance": "Finance", "rivals": "Competitors", "world": "World", "data": "Datasets", "infra": "Hardware", "hosting": "Hosting", "research": "Research", "alert": "Warnings"}
	var now: String = app.ui_state.get("news", "")
	var list: Array = w.news.filter(func(n): return now == "" or n.kind == now)
	var filter := Ui.pick(kinds, now, func(k): app.ui_state.news = k; app.redraw())
	filter.custom_minimum_size.x = 190
	filter.size_flags_horizontal = Control.SIZE_SHRINK_END
	var line: Array = w.timeline.duplicate()
	line.reverse()
	return Ui.col([Screens.head("News", "", [filter]),
		Screens.two(Ui.section("What happened", list.slice(0, 60).map(Screens.news_line) if list else [Ui.soft("Nothing here yet.")]),
			Ui.section("Company timeline", line.slice(0, 40).map(Screens.news_line)), 1.3)], 16)
