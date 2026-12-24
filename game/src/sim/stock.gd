class_name Stock
extends RefCounted
## The company on the stock exchange: getting there, a price that moves every
## day, reports every three months, dividends, buying shares back, and rivals
## who collect them while they are cheap.

const STAGE := 3
const WORTH := 4e8
const MONTHS := 12 # of books that the exchange wants to see
const FEE := 0.035
const CROWD := "Stock exchange" # the name of all small owners together
const TRY_DAYS := 90
const OPEN_DAYS := 75
const ASKS := {
	"low": {"name": "Cautious", "part": 0.85, "text": "The shares will be bought, and the price jumps on the first day. That jump is money you don't get."},
	"fair": {"name": "What it is worth", "part": 1.0, "text": "The price the banks recommend."},
	"high": {"name": "Bold", "part": 1.22, "text": "More money, if enough people believe in you. Otherwise nobody buys, and everybody hears about it."},
}
const OUTLOOK := {
	"low": {"name": "Promise little", "target": 0.95, "price": -0.04, "text": "The price falls a little now, and the next report is easy to beat."},
	"mid": {"name": "Say what you expect", "target": 1.0, "price": 0.0, "text": "Nobody is surprised."},
	"high": {"name": "Promise a lot", "target": 1.07, "price": 0.06, "text": "The price rises now, and the next report has to keep up."},
}

static func fresh() -> Dictionary:
	return {"listed": 0, "state": "", "until": 0, "wait": 0, "shares": 0.0, "price": 0.0, "mood": 1.0, "fair": 0.0, "days": [], "quarter": 0, "target": {}, "reports": [], "outlook": "mid", "pay": 0.0, "paid": 0.0, "bought": 0.0, "issued": -9999, "raider": "", "issue_price": 0.0}

static func of(w: Dictionary) -> Dictionary:
	return w.get_or_add("stock", fresh())

static func listed(w: Dictionary) -> bool:
	return int(w.get("stock", {}).get("listed", 0)) > 0

static func free_part(w: Dictionary) -> float:
	return w.invest.owners.get(CROWD, 0.0)

# ---------- on the way there ----------

## What the exchange asks for: [[text, value now, wanted, done]].
static func needs(w: Dictionary) -> Array:
	var out := []
	out.append(["Company stage", str(int(w.co.stage) + 1), str(STAGE + 1), int(w.co.stage) >= STAGE])
	out.append(["Company value", T.money(Invest.value(w)), T.money(WORTH), Invest.value(w) >= WORTH])
	out.append(["Months of clean books", str(w.fin.history.size()), str(MONTHS), w.fin.history.size() >= MONTHS])
	out.append(["Strength of the finance department", T.pct(Staff.eff(w, "finance")), T.pct(0.35), Staff.eff(w, "finance") >= 0.35])
	out.append(["Strength of the legal department", T.pct(Staff.eff(w, "legal")), T.pct(0.25), Staff.eff(w, "legal") >= 0.25])
	return out

static func problem(w: Dictionary) -> String:
	var s := of(w)
	if listed(w):
		return "The company is already listed."
	if s.state != "":
		return "The listing is already being prepared."
	if int(w.day) < int(s.wait):
		return "After a failed listing nobody wants to hear of a new one for half a year."
	if not w.invest.round.is_empty() or not w.invest.offers.is_empty():
		return "A funding round is already under way."
	for n in needs(w):
		if not n[3]:
			return "The exchange asks for more than the company has."
	return ""

static func prepare_cost(w: Dictionary) -> float:
	return roundf((400000.0 + Invest.value(w) * 0.0015) / 10000.0) * 10000.0

static func prepare(w: Dictionary) -> String:
	var err := problem(w)
	if err != "":
		return err
	var cost := prepare_cost(w)
	if not Fin.can_pay(w, cost):
		return "There isn't enough cash for that."
	Fin.post(w, "fees", -cost)
	Fin.record(w, "fees", -cost, "Banks and lawyers for the stock exchange")
	var s := of(w)
	s.state = "road"
	s.until = int(w.day) + TRY_DAYS
	World.news(w, "finance", "The company wants to go to the stock exchange. Banks and lawyers read every page of the books.")
	return ""

## How many times the offered shares would be bought: above 1 the listing works.
static func interest(w: Dictionary, share: float, ask: String) -> float:
	var s: float = (Invest.score(w) * 0.8 + w.co.reputation * 0.5) / 55.0
	return s * World.mod(w, "invest") * World.mod(w, "demand") * pow(ASKS[ask].part, -3.2) * pow(0.15 / share, 0.35)

static func proceeds(w: Dictionary, share: float, ask: String) -> float:
	return Invest.value(w) * ASKS[ask].part * share / (1.0 - share)

static func list(w: Dictionary, share: float, ask: String) -> String:
	var s := of(w)
	if s.state != "open":
		return "The banks aren't ready yet."
	if share < 0.05 or share > 0.35 or not ASKS.has(ask):
		return "The exchange wants between 5% and 35% of the shares."
	var want := interest(w, share, ask)
	if want < 1.0:
		s.state = ""
		s.wait = int(w.day) + 180
		World.fame(w, -4.0)
		World.news(w, "alert", "Too few people wanted our shares. The company stays off the stock exchange.")
		return ""
	var worth := Invest.value(w)
	var sum := roundf(proceeds(w, share, ask))
	s.shares = maxf(1e6, roundf(worth / 20.0 / 1e5) * 1e5)
	var price: float = worth * ASKS[ask].part / s.shares
	s.shares /= 1.0 - share
	Invest.give_share(w, CROWD, share)
	Fin.post(w, "equity_in", sum)
	Fin.post(w, "fees", -sum * FEE)
	Fin.record(w, "equity_in", sum, "{share}% of the company sold on the stock exchange", {"share": T.dec(share * 100.0)})
	w.invest.raised += sum
	w.invest.confidence = maxf(w.invest.confidence, 60.0)
	s.listed = int(w.day)
	s.state = ""
	s.issue_price = price
	s.mood = ASKS[ask].part * (1.0 + clampf((want - 1.0) * 0.16, 0.0, 0.5))
	s.quarter = 0
	_targets(w)
	_price(w)
	World.fame(w, 6.0)
	Progress.award(w, "listed")
	World.news(w, "award", "{company} is on the stock exchange: {sum} for the company, and the first price is {price}.", {"company": w.co.name, "sum": T.money(sum), "price": T.price(s.price)})
	World.timeline(w, "{company} is on the stock exchange: {sum} for the company, and the first price is {price}.", {"company": w.co.name, "sum": T.money(sum), "price": T.price(s.price)})
	return ""

static func stop(w: Dictionary) -> String:
	if of(w).state == "":
		return "No listing is being prepared."
	of(w).state = ""
	return ""

# ---------- every day ----------

static func _price(w: Dictionary) -> void:
	var s := of(w)
	s.fair = Invest.value(w) / s.shares
	s.price = maxf(0.01, s.fair * s.mood)
	w.co.valuation = s.price * s.shares

static func daily(w: Dictionary) -> void:
	if not w.has("stock"):
		return
	var s: Dictionary = w.stock
	if s.state == "road" and int(w.day) >= int(s.until):
		s.state = "open"
		s.until = int(w.day) + OPEN_DAYS
		World.news(w, "alert", "The banks are ready: now you decide how many shares to sell, and for how much.")
	elif s.state == "open" and int(w.day) >= int(s.until):
		s.state = ""
		World.news(w, "finance", "The permission for the stock exchange has expired.")
	if int(s.listed) == 0:
		return
	var calm: float = 0.88 + w.invest.confidence / 400.0 + 0.10 * s.pay
	s.mood = clampf(lerpf(s.mood, calm, 0.006) * (1.0 + R.normal(w) * 0.011), 0.35, 2.6)
	s.price = maxf(0.01, s.fair * s.mood)
	if int(w.day) % 7 == 0:
		_price(w)
		s.days.append([w.day, s.price, s.fair])
		if s.days.size() > 260:
			s.days.pop_front()
	w.co.valuation = s.price * s.shares

## News move the price at once: part -0.1 is ten percent down.
static func react(w: Dictionary, part: float) -> void:
	if listed(w):
		of(w).mood = clampf(of(w).mood * (1.0 + part), 0.35, 2.6)

# ---------- every three months ----------

static func _last(w: Dictionary, n: int, back := 0) -> Dictionary:
	var h: Array = w.fin.history
	var part := h.slice(maxi(0, h.size() - n - back), h.size() - back)
	var out := {"income": 0.0, "profit": 0.0}
	for r in part:
		out.income += r.income
		out.profit += r.profit
	return out

## What the exchange expects from the next three months.
static func _targets(w: Dictionary) -> void:
	var s := of(w)
	var now := _last(w, 3)
	var before := _last(w, 3, 3)
	var grew: float = clampf(now.income / maxf(1.0, before.income) - 1.0, -0.1, 0.5)
	var margin: float = clampf(now.profit / maxf(1.0, now.income), -0.6, 0.6)
	var income: float = now.income * (1.0 + 0.01 + grew * 0.55) * OUTLOOK[s.outlook].target
	s.target = {"income": income, "profit": income * (margin - 0.03 if margin > 0.0 else margin * 0.9)}

static func monthly(w: Dictionary) -> void:
	if not listed(w):
		return
	var s := of(w)
	_raid(w)
	s.quarter = int(s.quarter) + 1
	if int(s.quarter) < 3:
		return
	s.quarter = 0
	s.bought = 0.0
	var got := _last(w, 3)
	var beat: float = (got.income / maxf(1.0, s.target.income) - 1.0) + 0.6 * (got.profit - s.target.profit) / maxf(1.0, s.target.income)
	var move: float = clampf(beat * 1.3, -0.28, 0.22)
	s.reports.append({"day": w.day, "income": got.income, "profit": got.profit, "want": s.target.income, "want_profit": s.target.profit, "move": move})
	if s.reports.size() > 40:
		s.reports.pop_front()
	react(w, move)
	w.invest.confidence = clampf(w.invest.confidence + clampf(beat * 70.0, -15.0, 8.0), 0.0, 100.0)
	World.news(w, "finance" if beat > -0.03 else "alert", "The three-month report is better than expected. The shares rise by {n}." if beat > 0.02 else ("The three-month report is what everybody expected." if beat > -0.03 else "The three-month report disappoints. The shares fall by {n}."), {"n": T.pct(absf(move))})
	# dividends
	if s.pay > 0.0 and got.profit > 0.0:
		var sum: float = minf(got.profit * s.pay, maxf(0.0, w.fin.cash) * 0.5)
		if sum > 1.0:
			Fin.post(w, "dividends", -sum)
			Fin.record(w, "dividends", -sum, "Dividend to all owners")
			s.paid += sum
			w.invest.confidence = minf(100.0, w.invest.confidence + 3.0 * s.pay + 1.0)
	s.outlook = "mid"
	_targets(w)

## Once in three months the company says what it expects.
static func say(w: Dictionary, outlook: String) -> String:
	var s := of(w)
	if not listed(w) or not OUTLOOK.has(outlook):
		return "The company isn't listed."
	if s.outlook != "mid":
		return "You already said what you expect. The next report comes first."
	if outlook != "mid":
		s.outlook = outlook
		for k in s.target:
			s.target[k] *= OUTLOOK[outlook].target
		react(w, OUTLOOK[outlook].price)
	return ""

static func set_pay(w: Dictionary, part: float) -> String:
	if not listed(w):
		return "The company isn't listed."
	var s := of(w)
	if part < s.pay - 0.001:
		react(w, -0.25 * (s.pay - part)) # nobody likes a smaller dividend
	s.pay = clampf(part, 0.0, 0.8)
	return ""

## The company buys its own shares: everybody else owns more of it.
static func buy_back(w: Dictionary, sum: float) -> String:
	var s := of(w)
	if not listed(w):
		return "The company isn't listed."
	var part: float = sum * 1.02 / (s.price * s.shares)
	if part <= 0.0 or s.bought + part > 0.05:
		return "At most 5% of all shares may be bought back in three months."
	if part > free_part(w) - 0.02:
		return "There are hardly any shares left on the exchange."
	if not Fin.can_pay(w, sum):
		return "There isn't enough cash for that."
	Fin.post(w, "buyback", -sum)
	Fin.record(w, "buyback", -sum, "Own shares bought back")
	s.bought += part
	_shrink(w, CROWD, part)
	react(w, part * 0.9)
	_price(w)
	return ""

## Shares disappear from one owner; the rest is shared out anew.
static func _shrink(w: Dictionary, owner: String, part: float) -> void:
	var owners: Dictionary = w.invest.owners
	owners[owner] = maxf(0.0, owners[owner] - part)
	for k in owners:
		owners[k] /= 1.0 - part
	of(w).shares *= 1.0 - part
	if owners[owner] < 0.001 and owner != CROWD:
		owners[CROWD] = owners.get(CROWD, 0.0) + owners[owner]
		owners.erase(owner)

## New shares for new money, once a year.
static func issue(w: Dictionary, share: float) -> String:
	var s := of(w)
	if not listed(w):
		return "The company isn't listed."
	if int(w.day) - int(s.issued) < 365:
		return "New shares are possible once a year."
	if share < 0.01 or share > 0.1:
		return "The exchange takes between 1% and 10%."
	var sum: float = roundf(w.co.valuation * 0.96 * share / (1.0 - share))
	s.issued = int(w.day)
	Invest.give_share(w, CROWD, share)
	s.shares /= 1.0 - share
	Fin.post(w, "equity_in", sum)
	Fin.post(w, "fees", -sum * FEE * 0.6)
	Fin.record(w, "equity_in", sum, "{share}% of the company sold on the stock exchange", {"share": T.dec(share * 100.0)})
	react(w, -0.05)
	_price(w)
	World.news(w, "finance", "The company sold new shares for {sum}.", {"sum": T.money(sum)})
	return ""

# ---------- a rival collects shares ----------

static func raider(w: Dictionary) -> Dictionary:
	var s := of(w)
	return {} if s.raider == "" else Rivals.find(w, s.raider)

static func raider_part(w: Dictionary) -> float:
	var r := raider(w)
	return w.invest.owners.get(r.name, 0.0) if r else 0.0

static func _raid(w: Dictionary) -> void:
	var s := of(w)
	var r := raider(w)
	if s.raider != "" and (r.is_empty() or not r.alive):
		for k in w.invest.owners.keys():
			if r and k == r.name:
				w.invest.owners[CROWD] = w.invest.owners.get(CROWD, 0.0) + w.invest.owners[k]
				w.invest.owners.erase(k)
		s.raider = ""
		return
	if s.raider == "":
		if s.mood < 0.85 and Rivals.alarm(w) > 0.2 and R.chance(w, 0.25):
			var able: Array = w.rivals.filter(func(x): return x.alive and x.valuation > w.co.valuation * 0.4)
			if able:
				able.sort_custom(func(a, b): return a.cash > b.cash)
				s.raider = able[0].id
				w.invest.owners[able[0].name] = 0.0
		return
	var have: float = w.invest.owners.get(r.name, 0.0)
	if s.mood < 1.0:
		var more: float = minf(R.between(w, 0.008, 0.03) * (1.5 - s.mood), free_part(w) - 0.02)
		if more > 0.0:
			w.invest.owners[r.name] = have + more
			w.invest.owners[CROWD] -= more
			react(w, more * 0.8)
			for step in [0.05, 0.12, 0.2, 0.28]:
				if have < step and have + more >= step:
					World.news(w, "alert", "{rival} owns {n} of our shares by now. Whoever has a third and more than you can take the company over.", {"rival": r.name, "n": T.pct(have + more)})
	elif s.mood > 1.2 and have > 0.0: # sold with a profit
		var less: float = minf(have, 0.03)
		w.invest.owners[r.name] = have - less
		w.invest.owners[CROWD] = w.invest.owners.get(CROWD, 0.0) + less
		if have - less <= 0.0:
			w.invest.owners.erase(r.name)
			s.raider = ""
			World.news(w, "finance", "{rival} sold all our shares again.", {"rival": r.name})
			return
	if w.invest.owners.get(r.name, 0.0) > 0.334 and w.invest.owners.get(r.name, 0.0) > Invest.founder(w) and w.co.over == "":
		w.co.over = T.t("{rival} bought a third of the shares, more than you own, and took the company over.", {"rival": r.name})
		World.news(w, "alert", w.co.over, {})

static func raider_price(w: Dictionary) -> float:
	return raider_part(w) * w.co.valuation * 1.3

## Buys the rival's shares, for more than they are worth today.
static func end_raid(w: Dictionary) -> String:
	var part := raider_part(w)
	if part <= 0.0:
		return "No rival owns shares of the company."
	var sum := raider_price(w)
	if not Fin.can_pay(w, sum):
		return "There isn't enough cash for that."
	var r := raider(w)
	Fin.post(w, "buyback", -sum)
	Fin.record(w, "buyback", -sum, "The shares of {rival} bought back", {"rival": r.name})
	_shrink(w, r.name, part)
	w.invest.owners.erase(r.name)
	of(w).raider = ""
	_price(w)
	World.news(w, "finance", "{rival} sold us its shares. It earned well on them.", {"rival": r.name})
	return ""
