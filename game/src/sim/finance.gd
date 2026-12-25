class_name Fin
extends RefCounted
## The company's books. Every credit that moves goes through post(), so the
## profit and loss, cash flow and balance sheet always agree:
##   cash + equipment = loans + paid-in capital + retained earnings

const INCOME := {"product_sales": "Product subscriptions", "contract_sales": "Customer contracts", "compute_sales": "Computing rented out", "cloud_sales": "Racks and computing let to tenants", "chip_sales": "Chips sold", "robot_sales": "Robots sold", "licence_sales": "Licences for our inventions", "venture_income": "Money from daughter companies", "energy_sales": "Electricity and heat sold", "other_income": "Other income"}
const COSTS := {
	"payroll": "Payroll", "hiring": "Recruitment", "training": "Staff training", "rent": "Rent",
	"cloud": "Cloud computing", "power": "Power and hardware upkeep", "hosting": "Hosting and API operations", "research": "Research", "models": "Model development", "data": "Data acquisition",
	"marketing": "Marketing", "service": "Customer service and administration", "operations": "Software and operations", "giving": "Donations", "ventures": "Money for daughter companies", "penalties": "Penalties and incidents",
	"interest": "Interest", "fees": "Fees", "tax": "Taxes",
}
const CAPITAL := {"equipment": "Equipment and building work", "equipment_sale": "Equipment sold", "loan_in": "Loans received", "loan_out": "Loans repaid", "equity_in": "Investments received", "dividends": "Dividends paid", "buyback": "Own shares bought back"}
const BUDGET_CAT := {"research": "research", "data": "data", "marketing": "marketing"}
const TAX_RATE := 0.2
const BROKE := "The company ran out of money and closed."
const RESCUE_SHARE := 0.15

static func fresh(cash: float) -> Dictionary:
	return {"cash": cash, "paid_in": cash, "retained": 0.0, "assets": [], "loans": [], "month": {}, "deprec": 0.0,
		"history": [], "tax_loss": 0.0, "month_open": cash, "days_negative": 0, "total": {}}

static func post(w: Dictionary, cat: String, amount: float) -> void:
	if amount == 0.0:
		return
	var fin: Dictionary = w.fin
	fin.cash += amount
	fin.month[cat] = fin.month.get(cat, 0.0) + amount
	fin.total[cat] = fin.total.get(cat, 0.0) + amount
	if INCOME.has(cat) or COSTS.has(cat) or cat == "dividends":
		fin.retained += amount
	elif cat in ["equity_in", "buyback"]:
		fin.paid_in += amount

## Keeps a list of the single amounts worth remembering. The money itself moves through post().
static func record(w: Dictionary, cat: String, amount: float, text: String, vars := {}) -> void:
	if absf(amount) < 1.0:
		return
	w.transactions.append({"day": w.day, "cat": cat, "amount": amount, "text": text, "vars": vars})
	if w.transactions.size() > 600:
		w.transactions.pop_front()

static func can_pay(w: Dictionary, amount: float) -> bool:
	return w.fin.cash >= amount

## Equipment keeps its cost on the balance sheet and loses it month by month.
static func buy_asset(w: Dictionary, kind: String, cost: float, months: int, count := 1) -> void:
	if cost <= 0.0:
		return
	post(w, "equipment", -cost)
	w.fin.assets.append({"kind": kind, "cost": cost, "net": cost, "monthly": cost / months, "count": count, "day": w.day})

static func equipment(w: Dictionary) -> float:
	var sum := 0.0
	for a in w.fin.assets:
		sum += a.net
	return sum

static func debt(w: Dictionary) -> float:
	var sum := 0.0
	for l in w.fin.loans:
		sum += l.left
	return sum

## Takes `count` pieces of a kind off the books, oldest first; returns their book value.
static func retire_asset(w: Dictionary, kind: String, count: int) -> float:
	var out := 0.0
	for a in w.fin.assets.duplicate():
		if a.kind != kind or count <= 0:
			continue
		var n: int = mini(count, int(a.count))
		var part: float = a.net * n / float(a.count)
		out += part
		a.net -= part
		a.cost -= a.cost * n / float(a.count)
		a.monthly -= a.monthly * n / float(a.count)
		a.count = int(a.count) - n
		count -= n
		if int(a.count) <= 0:
			w.fin.assets.erase(a)
	return out

## What sell_asset() would bring, without selling anything.
static func sale_value(w: Dictionary, kind: String, count: int, share := 0.6) -> float:
	var out := 0.0
	for a in w.fin.assets:
		if a.kind == kind and count > 0:
			var n: int = mini(count, int(a.count))
			out += a.net * n / float(a.count)
			count -= n
	return out * share

static func sell_asset(w: Dictionary, kind: String, count: int, share := 0.6) -> float:
	var book := retire_asset(w, kind, count)
	var got := book * share
	w.fin.retained -= book - got # the loss on the sale
	w.fin.deprec += book - got
	post(w, "equipment_sale", got)
	return got

static func sum_of(month: Dictionary, cats: Dictionary) -> float:
	var s := 0.0
	for c in cats:
		s += month.get(c, 0.0)
	return s

static func balance(w: Dictionary) -> Dictionary:
	var b := {"cash": w.fin.cash, "equipment": equipment(w), "loans": debt(w), "paid_in": w.fin.paid_in, "retained": w.fin.retained}
	b["assets"] = b.cash + b.equipment
	b["claims"] = b.loans + b.paid_in + b.retained
	return b

# ---------- loans ----------

static func loan_limit(w: Dictionary) -> float:
	if int(w.co.stage) < 1:
		return maxf(0.0, 150000.0 - debt(w))
	return maxf(0.0, w.co.valuation * 0.12 + Products.mrr(w) * 5.0 - debt(w))

static func loan_rate(w: Dictionary) -> float:
	return clampf(0.13 - 0.04 * Staff.eff(w, "finance") - w.co.reputation * 0.0003 - (Founder.fx(w, "loan") if w.has("staff") else 0.0), 0.04, 0.14) * World.mod(w, "interest")

static func borrow(w: Dictionary, amount: float, months: int) -> String:
	if amount < 10000.0:
		return "The smallest loan is 10,000 credits."
	if amount > loan_limit(w) + 0.5:
		return "The bank won't lend that much to this company."
	var rate := loan_rate(w) / 12.0
	var pay := amount * rate / (1.0 - pow(1.0 + rate, -months))
	w.fin.loans.append({"id": World.id(w), "amount": amount, "left": amount, "rate": rate, "months": months, "pay": pay, "day": w.day})
	post(w, "loan_in", amount)
	record(w, "loan_in", amount, "The bank lent the company {amount} at {rate}% a year.", {"amount": T.money(amount), "rate": T.dec(rate * 1200.0)})
	World.news(w, "finance", "The bank lent the company {amount} at {rate}% a year.", {"amount": T.money(amount), "rate": T.dec(rate * 1200.0)})
	return ""

static func repay(w: Dictionary, loan_id: int) -> String:
	for l in w.fin.loans:
		if int(l.id) == loan_id:
			if not can_pay(w, l.left):
				return "There isn't enough cash for that."
			post(w, "loan_out", -l.left)
			w.fin.loans.erase(l)
			return ""
	return "That loan is already repaid."

# ---------- run rate, runway, forecast ----------

## What one month costs and earns as things stand now, by category.
static func run_rate(w: Dictionary) -> Dictionary:
	var out := {}
	out["payroll"] = Staff.payroll(w)
	out["rent"] = Infra.rent(w)
	out["cloud"] = Infra.cloud_month(w)
	out["power"] = Infra.power_month(w)
	for d in w.depts.values():
		if d.open:
			var cat: String = BUDGET_CAT.get(d.id, "operations")
			out[cat] = out.get(cat, 0.0) + Staff.funded(w, d.id)
	out["hosting"] = Hosting.month_cost(w)
	out["service"] = Products.mrr(w) * Products.service_share(w)
	out["models"] = Models.budget_month(w)
	out["research"] = out.get("research", 0.0) + Rnd.lab_month(w)
	var interest := 0.0
	for l in w.fin.loans:
		interest += l.left * l.rate
	out["interest"] = interest
	var cost := 0.0
	for k in out:
		cost += out[k]
	var income := Products.mrr(w) + Contracts.monthly(w) + Energy.month_income(w) + Infra.rented_month(w) + Cloud.month(w) + Net.income(w)
	return {"by": out, "cost": cost, "income": income, "net": income - cost}

## Months the cash lasts at today's pace; 999 when the company earns more than it spends.
static func runway(w: Dictionary, net := INF) -> float:
	if net == INF:
		net = run_rate(w).net
	if net >= 0.0:
		return 999.0
	return maxf(0.0, w.fin.cash / -net)

static func forecast(w: Dictionary, months := 6) -> Array:
	var rate := run_rate(w)
	var h: Array = w.fin.history
	var g := 0.02
	if h.size() >= 2:
		var a: float = h[maxi(0, h.size() - 4)].mrr
		var b: float = h[-1].mrr
		if a > 1000.0:
			g = clampf(pow(b / a, 1.0 / mini(3, h.size() - 1)) - 1.0, -0.2, 0.3)
	var out := []
	var cash: float = w.fin.cash
	var income: float = rate.income
	for i in months:
		income *= 1.0 + g * pow(0.92, i)
		var profit: float = income - rate.cost
		cash += profit - maxf(0.0, profit) * Nation.tax_rate(w)
		out.append({"income": income, "cost": rate.cost, "cash": cash})
	return out

# ---------- day and month ----------

static func daily(w: Dictionary) -> void:
	for d in w.depts.values():
		if d.open:
			var spend: float = Staff.funded(w, d.id) / 30.0
			d.spent += spend
			post(w, BUDGET_CAT.get(d.id, "operations"), -spend)
	post(w, "cloud", -Infra.cloud_month(w) / 30.0)
	post(w, "power", -Infra.upkeep_month(w) / 30.0)
	Energy.daily(w)
	post(w, "compute_sales", Infra.rented_month(w) / 30.0)
	post(w, "other_income", Net.income(w) / 30.0)
	post(w, "hosting", -Hosting.month_cost(w) / 30.0)
	var fin: Dictionary = w.fin
	if fin.cash < 0.0:
		fin.days_negative = int(fin.days_negative) + 1
		post(w, "interest", fin.cash * 0.18 / 365.0)
		var grace := int(World.level(w, "grace"))
		if int(fin.days_negative) in [1, grace / 3, grace * 2 / 3]:
			World.news(w, "alert", "The company's account is overdrawn. In {n} days the bank closes the company.", {"n": grace - int(fin.days_negative) + 1})
		if int(fin.days_negative) > grace and w.co.over == "":
			w.co.over = BROKE
			World.news(w, "alert", w.co.over, {})
	else:
		fin.days_negative = 0

## How much a fund would pay to reopen a company that ran out of money; 0 if nobody would.
static func rescue_offer(w: Dictionary) -> float:
	if w.co.over != BROKE or int(w.fin.get("rescued", 0)) >= int(World.level(w, "rescues")):
		return 0.0
	return ceilf((maxf(400000.0, maxf(0.0, -run_rate(w).net) * 9.0) - minf(0.0, w.fin.cash)) / 10000.0) * 10000.0

static func rescue(w: Dictionary) -> String:
	var sum := rescue_offer(w)
	if sum <= 0.0:
		return "Nobody wants to save the company this time."
	w.fin["rescued"] = int(w.fin.get("rescued", 0)) + 1
	w.fin.days_negative = 0
	w.co.over = ""
	post(w, "equity_in", sum)
	Invest.give_share(w, "Rescue fund", RESCUE_SHARE)
	record(w, "equity_in", sum, "A fund saved the company with {amount}.", {"amount": T.money(sum)})
	World.news(w, "finance", "A fund saved the company with {amount}.", {"amount": T.money(sum)})
	World.timeline(w, "A fund saved the company with {amount}.", {"amount": T.money(sum)})
	return ""

## Part of all customers who left this month.
static func _churn(w: Dictionary) -> float:
	var lost := 0.0
	var all := 0.0
	for p in Products.live(w):
		lost += p.month_lost
		all += p.customers + p.month_lost
	return lost / all if all > 0.0 else 0.0

static func close_month(w: Dictionary) -> Dictionary:
	var fin: Dictionary = w.fin
	post(w, "payroll", -Staff.payroll_due(w))
	post(w, "rent", -Infra.rent(w))
	for l in fin.loans.duplicate():
		var interest: float = l.left * l.rate
		var principal: float = minf(l.left, l.pay - interest)
		post(w, "interest", -interest)
		post(w, "loan_out", -principal)
		l.left -= principal
		l.months = int(l.months) - 1
		if l.left < 1.0:
			fin.loans.erase(l)
	var income := sum_of(fin.month, INCOME)
	post(w, "fees", -income * 0.025 * (1.0 - 0.5 * Staff.eff(w, "finance")))
	post(w, "service", -fin.month.get("product_sales", 0.0) * Products.service_share(w))
	var deprec: float = fin.deprec
	for a in fin.assets.duplicate():
		var d: float = minf(a.net, a.monthly)
		a.net -= d
		deprec += d
		fin.retained -= d
		if a.net < 1.0:
			fin.retained -= a.net
			deprec += a.net
			a.net = 0.0
			if a.kind != "desk" and not C.GPUS.has(a.kind):
				fin.assets.erase(a)
	var profit := income + sum_of(fin.month, COSTS) - deprec
	var tax := 0.0
	if profit > 0.0:
		var taxable: float = maxf(0.0, profit - fin.tax_loss)
		fin.tax_loss = maxf(0.0, fin.tax_loss - profit)
		tax = taxable * Nation.tax_rate(w)
		post(w, "tax", -tax)
	else:
		fin.tax_loss -= profit
	var m: Dictionary = fin.month
	var report := {
		"day": w.day, "label": World.month_label(int(w.day)), "lines": m.duplicate(), "depreciation": deprec,
		"income": income, "costs": -(sum_of(m, COSTS)) + deprec, "profit": profit - tax,
		"operating": sum_of(m, INCOME) + sum_of(m, COSTS), "investing": m.get("equipment", 0.0) + m.get("equipment_sale", 0.0),
		"financing": m.get("loan_in", 0.0) + m.get("loan_out", 0.0) + m.get("equity_in", 0.0) + m.get("dividends", 0.0) + m.get("buyback", 0.0),
		"cash_open": fin.month_open, "cash": fin.cash, "equipment": equipment(w), "debt": debt(w),
		"mrr": Products.mrr(w), "customers": Products.customers(w), "staff": w.staff.size(), "reputation": w.co.reputation,
		"valuation": w.co.valuation, "share": Market.player_share(w), "capability": Rnd.best_capability(w), "churn": _churn(w), "budgets": {},
	}
	for d in w.depts.values():
		if d.open:
			report.budgets[d.id] = d.spent
			d.last_spent = d.spent
			d.spent = 0.0
	fin.history.append(report)
	if fin.history.size() > 240:
		fin.history.pop_front()
	fin.month = {}
	fin.deprec = 0.0
	fin.month_open = fin.cash
	return report
