class_name Chronicle
extends RefCounted
## The figures of every month since the first, for the page with the
## statistics. One row a month: forty years are fewer than five hundred.

## name, how it is written, and whether a rival has the same figure
const FACTS := {
	"cash": {"name": "Cash", "form": "money"}, "income": {"name": "Income of the month", "form": "money"}, "profit": {"name": "Result of the month", "form": "money"},
	"value": {"name": "Company value", "form": "money", "rivals": true}, "customers": {"name": "Customers", "form": "count"}, "share": {"name": "Market share", "form": "part"},
	"cap": {"name": "Best model", "form": "points", "rivals": true}, "staff": {"name": "Employees", "form": "count", "rivals": true}, "morale": {"name": "Average morale", "form": "points"},
	"fame": {"name": "Reputation", "form": "points"}, "cu": {"name": "Computing", "form": "count"}, "topics": {"name": "Finished research", "form": "count"},
}

static func fresh() -> Dictionary:
	return {"rows": [], "rivals": {}}

static func of(w: Dictionary) -> Dictionary:
	return w.get_or_add("chronicle", fresh())

static func row(w: Dictionary) -> Dictionary:
	var h: Array = w.fin.history
	var last: Dictionary = h[-1] if h else {}
	return {"day": int(w.day), "cash": w.fin.cash, "income": last.get("income", 0.0), "profit": last.get("profit", 0.0), "value": w.co.valuation, "customers": Products.customers(w), "share": Market.player_share(w),
		"cap": Rnd.best_capability(w), "staff": w.staff.size(), "morale": Staff.average(w, "morale"), "fame": w.co.reputation, "cu": Infra.capacity(w), "topics": w.rnd.done.size()}

static func monthly(w: Dictionary) -> void:
	var c := of(w)
	c.rows.append(row(w))
	for r in w.rivals:
		if not c.rivals.has(r.id):
			c.rivals[r.id] = []
		if r.alive:
			c.rivals[r.id].append([int(w.day), snappedf(r.cap, 0.1), roundf(r.valuation), int(r.staff)])

## What an older game still knows about its past.
static func recall(w: Dictionary) -> void:
	var c := of(w)
	if c.rows:
		return
	for h in w.fin.history:
		var day := int(h.day)
		c.rows.append({"day": day, "cash": h.get("cash"), "income": h.get("income"), "profit": h.get("profit"), "value": h.get("valuation"), "customers": h.get("customers"), "share": h.get("share"), "cap": h.get("capability"), "staff": h.get("staff"), "morale": null, "fame": h.get("reputation"), "cu": null,
			"topics": w.rnd.done_days.values().filter(func(d): return int(d) <= day).size()})
	for r in w.rivals:
		c.rivals[r.id] = []
		for m in r.get("models", []):
			c.rivals[r.id].append([int(m.day), m.capability, null, null])

## Points for a chart: [[day, value]], without the months nobody wrote down.
static func series(w: Dictionary, fact: String, since := 0) -> Array:
	var out := []
	for x in of(w).rows:
		if int(x.day) >= since and x.get(fact) != null:
			out.append([int(x.day), float(x[fact])])
	return out

static func rival_series(w: Dictionary, id: String, fact: String, since := 0) -> Array:
	var at: int = {"cap": 1, "value": 2, "staff": 3}.get(fact, 0)
	var out := []
	for x in of(w).rivals.get(id, []):
		if at > 0 and int(x[0]) >= since and x[at] != null:
			out.append([int(x[0]), float(x[at])])
	return out

## Days worth remembering: [[what, day, value, form]]
static func records(w: Dictionary) -> Array:
	var out := []
	for x in [["profit", "The best month"], ["cash", "The most money in the account"], ["customers", "The most customers"], ["staff", "The most colleagues"], ["share", "The largest part of the world market"], ["fame", "The best reputation"]]:
		var s := series(w, x[0])
		if s.is_empty():
			continue
		var top: Array = s[0]
		for p in s:
			if p[1] > top[1]:
				top = p
		if top[1] > 0.0:
			out.append([x[1], top[0], top[1], FACTS[x[0]].form])
	var low: Array = []
	for p in series(w, "cash"):
		if low.is_empty() or p[1] < low[1]:
			low = p
	if low:
		out.append(["The day it was closest", low[0], low[1], "money"])
	return out
