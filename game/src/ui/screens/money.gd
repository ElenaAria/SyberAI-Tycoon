class_name Money
extends RefCounted

static func finance(app: App, w: Dictionary) -> Control:
	var rate := Fin.run_rate(w)
	var h: Array = w.fin.history
	var page := Ui.col([Screens.head("Finance", "All amounts are fictional credits (cr). The game never touches real money."),
		Ui.figures([["Cash", T.money(w.fin.cash), ""], ["Income a month", T.money(rate.income), T.t("at today's pace")], ["Costs a month", T.money(rate.cost), T.t("at today's pace")], ["Monthly result", T.money(rate.net), "", Ui.GOOD if rate.net >= 0.0 else Ui.BAD], ["Debt", T.money(Fin.debt(w)), ""], ["Company value", T.money(w.co.valuation), ""]])], 16)
	var last: Array = h.slice(-18)
	page.add_child(Screens.two(Ui.section("Income and costs", [Chart.lines([{"name": "Income", "color": Ui.SERIES[0], "points": last.map(func(r): return r.income)}, {"name": "Costs", "color": Ui.SERIES[1], "points": last.map(func(r): return r.costs)}], Screens.month_labels(last), T.money, 180.0, true)]),
		Ui.section("Next six months, if nothing changes", [Chart.lines(Screens.one("Cash", [w.fin.cash] + Fin.forecast(w).map(func(x): return x.cash)), range(7).map(func(i): return T.month(int(w.day) + i * 30)), T.money, 200.0)])))
	var at: int = clampi(int(app.ui_state.get("report", h.size() - 1)), 0, maxi(0, h.size() - 1))
	if h:
		var r: Dictionary = h[at]
		var prev: Dictionary = h[at - 1] if at > 0 else {}
		var months := {}
		for i in range(h.size() - 1, -1, -1):
			months[i] = T.month(int(h[i].day))
		var pick := Ui.pick(months, at, func(k): app.ui_state.report = k; app.redraw())
		pick.custom_minimum_size.x = 190
		pick.size_flags_horizontal = Control.SIZE_SHRINK_END
		var lines := []
		for group in [Fin.INCOME, Fin.COSTS]:
			for k in group:
				if r.lines.has(k) or prev.get("lines", {}).has(k):
					lines.append([T.t(group[k]), T.money(r.lines.get(k, 0.0)), T.money(prev.lines.get(k, 0.0)) if prev else ""])
		lines.append([T.t("Loss of equipment value"), T.money(-r.depreciation), T.money(-prev.depreciation) if prev else ""])
		lines.append([Ui.strong("Profit"), Ui.strong(T.money(r.profit), {}, 15, Ui.GOOD if r.profit >= 0.0 else Ui.BAD), T.money(prev.profit) if prev else ""])
		var flows := [[T.t("At the start of the month"), T.money(r.cash_open)], [T.t("Running the company"), T.money(r.operating)], [T.t("Equipment and buildings"), T.money(r.investing)], [T.t("Loans and investors"), T.money(r.financing)], [Ui.strong("At the end of the month"), T.money(r.cash)]]
		var b := Fin.balance(w)
		var sheet := [[T.t("Cash"), T.money(b.cash)], [T.t("Equipment"), T.money(b.equipment)], [Ui.strong("What the company has"), T.money(b.assets)], [T.t("Loans"), T.money(b.loans)], [T.t("Paid in by owners"), T.money(b.paid_in)], [T.t("Profits and losses so far"), T.money(b.retained)], [Ui.strong("Where it comes from"), T.money(b.claims)]]
		page.add_child(Screens.two(Ui.panel([Ui.row([Ui.grow(Ui.title("Profit and loss")), pick]), Ui.table([["", 2.0], ["This month", 1.0, true], ["Month before", 1.0, true]], lines)]),
			Ui.col([Ui.section("Cash flow", [Ui.table([["", 2.0], ["", 1.0, true]], flows)]), Ui.section("Balance sheet today", [Ui.table([["", 2.0], ["", 1.0, true]], sheet)])], 16)))
	else:
		page.add_child(Ui.section("Monthly reports", [Ui.soft("The first report arrives at the end of the month.")]))
	var big: Array = w.transactions.slice(-40)
	big.reverse()
	page.add_child(Ui.section("Latest single payments", [Ui.table([["Date", 0.9], ["What", 3.0], ["Account", 1.4], ["Amount", 0.9, true]], big.slice(0, 14).map(func(x): return [T.day(int(x.day)), Ui.text(x.text, x.vars, 14), Fin.COSTS.get(x.cat, Fin.INCOME.get(x.cat, Fin.CAPITAL.get(x.cat, x.cat))), Ui.text(T.money(x.amount), {}, 14, Ui.GOOD if x.amount > 0.0 else Ui.INK)])), Ui.soft("Salaries, rent, cloud and other steady costs are in the monthly report.", {}, 13)]))
	var f: Dictionary = app.ui_state.get_or_add("loan", {"amount": 100000.0, "months": 24})
	var loans := []
	for l in w.fin.loans:
		loans.append(Ui.row([Ui.grow(Ui.text("{left} left, {pay} a month, {n} months", {"left": T.money(l.left), "pay": T.money(l.pay), "n": int(l.months)})), Ui.button("Repay now", func(): Game.act(Fin.repay(w, int(l.id)), "The loan is repaid."))]))
	page.add_child(Screens.two(Ui.section("Borrow", [Ui.soft("The bank lends up to {n} at {rate} a year.", {"n": T.money(Fin.loan_limit(w)), "rate": T.pct(Fin.loan_rate(w), 1)}),
		Ui.row([Ui.field("Amount", Ui.number(f.amount, 10000, 1e10, 50000, func(v): f.amount = v)), Ui.field("Repay in", Ui.pick({12: "1 year", 24: "2 years", 48: "4 years"}, f.months, func(k): f.months = k))], 14),
		Ui.button("Take the loan", func(): Game.act(Fin.borrow(w, f.amount, f.months), "The money is in the account."))]), Ui.section("Loans", loans if loans else [Ui.soft("The company has no debt.")])))
	return page

static func investors(app: App, w: Dictionary) -> Control:
	var inv: Dictionary = w.invest
	var r := Invest.next_round(w)
	var page := Ui.col([Screens.head("Investors", "Money for a part of the company. You can also grow without it, more slowly and entirely yours."), Exchange.tabs(app, "investors", Exchange.MONEY)], 16)
	if Stock.listed(w) or Stock.of(w).state != "":
		page.add_child(Ui.panel([Ui.soft("The company sells its shares on the stock exchange now.")]))
	var why := ""
	if not inv.round.is_empty() or not inv.offers.is_empty():
		why = "A funding round is already under way."
	elif int(r.stage) > int(w.co.stage):
		why = "That round opens at a later company stage."
	elif w.co.valuation < r.min_val:
		why = "Investors want a more valuable company for this round."
	var state := [Ui.soft("Investors would get around {share} of the company. It must be worth at least {val}; today it is worth {now}.", {"share": T.pct(r.sells), "val": T.money(r.min_val), "now": T.money(w.co.valuation)})]
	if not inv.round.is_empty():
		state.append(Ui.meter("Investors are looking at the books", T.t("{n} days left", {"n": int(inv.round.ends) - int(w.day)}), 1.0 - float(int(inv.round.ends) - int(w.day)) / float(int(inv.round.ends) - int(inv.round.opened)), Ui.AMBER))
	else:
		state.append(Ui.disabled(Ui.button("Open the round", func(): Game.act(Invest.open_round(w), "The round is open."), "main"), why))
		if why != "":
			state.append(Ui.soft(why, {}, 13))
	var view := []
	var a := Invest.assessment(w)
	for k in a:
		view.append(Ui.meter(k, T.dec(a[k], 0), a[k] / 100.0, Ui.score_color(a[k])))
	page.add_child(Screens.two(Ui.section("Next: {stage}", state, {"stage": "=" + r.name}), Ui.section("How investors see you", view)))
	for o in inv.offers:
		var f: Dictionary = C.INVESTORS.filter(func(x): return x.id == o.investor)[0]
		var id := int(o.id)
		page.add_child(Ui.section("{name} offers {amount}", [Ui.para("{kind}. They want {share} of the company, which values it at {pre} before the money. You promise {goal} of monthly recurring revenue within {months} months.", {"kind": "=" + f.kind, "share": T.pct(o.share, 1), "pre": T.money(o.pre), "goal": T.money(o.goal.target), "months": int(o.goal.days) / 30}),
			Ui.soft("After this you own {n}.", {"n": T.pct(Invest.founder(w) * (1.0 - o.share), 1)}),
			Ui.row([Ui.button("Accept", func(): app.confirm("Accept this investment?", "You give up {share} of the company for good.", "Accept the money", func(): Game.act(Invest.accept(w, id)), {"share": T.pct(o.share, 1)}), "main"), Ui.disabled(Ui.button("Ask for better terms", func(): Game.act(Invest.negotiate(w, id), "They agreed to a higher valuation.")), "They won't talk about the price again." if int(o.tries) >= 2 else ""), Ui.button("Decline", func(): Game.act(Invest.decline(w, id)))])], {"name": f.name, "amount": T.money(o.amount)}))
	var owners := []
	for k in inv.owners:
		owners.append([T.t(k), Ui.bar(inv.owners[k], Ui.ACCENT if k == "Founder" else Color("3d5064")), T.pct(inv.owners[k], 1), T.money(inv.owners[k] * w.co.valuation)])
	var goals := []
	for g in inv.goals:
		goals.append([g.investor, T.money(g.target), T.day(int(g.due)), Ui.chip({"open": "Open", "met": "Reached", "missed": "Missed"}[g.state], {"open": Ui.SOFT, "met": Ui.GOOD, "missed": Ui.BAD}[g.state])])
	var trust := [Ui.table([["Owner", 1.4], ["", 1.6], ["Share", 0.7, true], ["Worth", 1.0, true]], owners)]
	page.add_child(Screens.two(Ui.section("Who owns the company", trust), Ui.section("Promises to investors", ([Ui.meter("Investor confidence", T.dec(inv.confidence, 0), inv.confidence / 100.0, Ui.score_color(inv.confidence)), Ui.soft("If you own less than half and confidence falls below 15, they replace you.", {}, 13)] if inv.raised > 0.0 else []) + [Ui.table([["Investor", 1.4], ["Monthly revenue", 1.1, true], ["Until", 1.2, true], ["", 0.8]], goals, "You have promised nothing to anyone.")])))
	return page

static func autonomy(app: App, w: Dictionary) -> Control:
	var auto: Dictionary = w.auto
	var page := Ui.col([Screens.head("Autonomy", "Your managers earn the right to act by results, never by time. You decide what they may do and how much they may spend.")], 16)
	var levels := {}
	for i in Auto.LEVELS.size():
		if i <= int(auto.unlocked):
			levels[i] = Auto.LEVELS[i].name
	var set_ := [Ui.field("Level", Ui.pick(levels, int(auto.level), func(k): Game.act(Auto.set_level(w, k))), Auto.LEVELS[int(auto.level)].text),
		Ui.row([Ui.field("Managers may spend a month", Ui.number(auto.cap, 0, 1e9, maxf(1000.0, snappedf(auto.cap * 0.1, 1000.0)), func(v): Game.act(Auto.set_limits(w, v, auto.reserve))), T.t("{n} used this month", {"n": T.money(auto.spent)})), Ui.field("Months of cash they must leave", Ui.number(auto.reserve, 0, 36, 1, func(v): Game.act(Auto.set_limits(w, auto.cap, v))))], 14)]
	var next := []
	if int(auto.unlocked) + 1 < Auto.LEVELS.size():
		var n: Dictionary = Auto.LEVELS[int(auto.unlocked) + 1]
		next = [Ui.soft(n.text)] + Home.needs(w, n.need)
		page.add_child(Screens.two(Ui.section("Now", set_), Ui.section("To unlock: {stage}", next, {"stage": "=" + n.name})))
	else:
		page.add_child(Ui.section("Now", set_))
	if int(auto.level) >= 1:
		var ideas := []
		for i in auto.ideas:
			var id := int(i.id)
			ideas.append(Ui.row([Ui.col([Ui.strong(i.text, i.vars), Ui.soft(i.why, i.why_vars)], 0), Ui.text(T.money(i.cost) if i.cost > 0.0 else T.t("free"), {}, 14, Ui.SOFT), Ui.chip(Auto.RISK[int(i.risk)], [Ui.GOOD, Ui.AMBER, Ui.BAD][int(i.risk)]), Ui.button("Approve", func(): Game.act(Auto.approve(w, id), "Approved and done."), "main"), Ui.button("Decline", func(): Game.act(Auto.decline(w, id)))]))
			ideas.append(Ui.rule())
		page.add_child(Ui.section("Suggestions", ideas if ideas else [Ui.soft("No suggestions right now. Managers think about the company every week.")]))
	var perms := []
	for k in Auto.AREAS:
		var d: Dictionary = Auto.AREAS[k]
		var c := Ui.check(d.name, auto.perms[k], func(on): Game.act(Auto.set_perm(w, k, on)))
		if int(d.level) > int(auto.unlocked):
			c.disabled = true
			perms.append(Ui.row([Ui.grow(c), Ui.soft("from: {level}", {"level": "=" + Auto.LEVELS[int(d.level)].name}, 13)]))
		else:
			perms.append(c)
	var log := []
	for e in auto.log.slice(0, 30):
		var id := int(e.id)
		var act: Control = Ui.chip("Undone", Ui.SOFT) if e.undone else (Ui.button("Undo", func(): Game.act(Auto.undo(w, id), "Undone.")) if not e.undo.is_empty() else Ui.gap(0))
		log.append(Ui.row([Screens.news_line(e), Ui.text("by you" if e.by == "you" else "by managers", {}, 13, Ui.SOFT), act]))
	page.add_child(Screens.two(Ui.section("What managers may do without asking", perms + [Ui.soft("Loans, investors, dismissals, moving and buying companies always stay with you.", {}, 13)]), Ui.section("Log", log if log else [Ui.soft("Nothing here yet.")]), 1.0))
	return page
