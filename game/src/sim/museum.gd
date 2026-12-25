class_name Museum
extends RefCounted
## A room that shows what the company has done. What stands there is true: the
## model, the prize and the robot exist in this company. Visitors come for the
## variety, and leave with a good opinion.

const PRICES := [0, 5, 12, 25]
## worth: how much people want to see it. needs: what the company must have done first
const THINGS := {
	"m_first": {"worth": 6.0}, "m_model": {"worth": 8.0, "needs": "model"}, "m_cups": {"worth": 3.0, "needs": "award"}, "m_photos": {"worth": 4.0},
	"m_robot": {"worth": 9.0, "needs": "robot"}, "m_chip": {"worth": 7.0, "needs": "chip"}, "m_globe": {"worth": 9.0, "needs": "customers"}, "m_face": {"worth": 6.0, "needs": "face"},
}

static func fresh() -> Dictionary:
	return {"price": 0, "school": false, "month": 0.0, "total": 0.0, "earned": 0.0, "history": []}

static func of(w: Dictionary) -> Dictionary:
	return w.get_or_add("museum", fresh())

static func here(w: Dictionary) -> Dictionary:
	return w.campus.get("fx", {}).get("shows", {})

## Why a piece can't be shown yet; "".
static func missing(w: Dictionary, kind: String) -> String:
	match THINGS.get(kind, {}).get("needs", ""):
		"model": return "" if not w.models.is_empty() else "First there has to be a model."
		"award": return "" if not w.awards.is_empty() else "First there has to be an achievement."
		"robot": return "" if not w.get("robots", {}).get("made", []).is_empty() else "First there has to be a robot of your own."
		"chip": return "" if not w.get("chips", {}).get("made", []).is_empty() else "First there has to be a chip of your own."
		"face": return "" if Persona.active(w) else "First our models need a character."
		"customers": return "" if Products.customers(w) >= 1000.0 else "That needs a thousand customers all over the world."
	return ""

## What there is to see, in points: the first of a kind counts most.
static func score(w: Dictionary) -> float:
	var s := 0.0
	var h := here(w)
	for k in h:
		if missing(w, k) != "":
			continue
		var each: float = THINGS[k].worth + (minf(9.0, w.awards.size() * 0.3) if k == "m_cups" else 0.0)
		for i in int(h[k]):
			s += each * [1.0, 0.45, 0.2, 0.08][mini(i, 3)]
	return s

static func open(w: Dictionary) -> bool:
	return score(w) > 0.0

## Visitors a month: how much there is, how known the company is, the ticket, and the space.
static func visitors(w: Dictionary) -> float:
	var known: float = 0.15 + w.co.reputation / 45.0 + Founder.of(w).fame / 160.0 + Style.beauty(w) * 0.3
	var fee: float = [1.0, 0.72, 0.42, 0.17][PRICES.find(int(of(w).price))]
	return minf(score(w) * 34.0 * known * fee * (1.15 if of(w).school else 1.0), w.campus.get("fx", {}).get("show_m2", 0.0) * 34.0)

static func set_price(w: Dictionary, price: int) -> String:
	if not price in PRICES:
		return "Choose a different setting."
	of(w).price = price
	return ""

## School classes come in the morning, for nothing.
static func set_school(w: Dictionary, on: bool) -> String:
	of(w).school = on
	return ""

## People are a little proud of it.
static func pride(w: Dictionary) -> float:
	return minf(2.0, score(w) / 20.0) if w.has("museum") else 0.0

static func monthly(w: Dictionary) -> void:
	if not w.has("museum") or not open(w):
		return
	var m := of(w)
	var n := roundf(visitors(w) * R.between(w, 0.85, 1.15))
	var paid: float = n * (0.7 if m.school else 1.0)
	m.month = n
	m.total += n
	if int(m.price) > 0:
		m.earned += paid * int(m.price)
		Fin.post(w, "other_income", paid * int(m.price))
	Fin.post(w, "service", -(150.0 + score(w) * 18.0) * w.cfg.costs)
	World.fame(w, minf(0.9, n / 2600.0) * (1.3 if m.school else 1.0))
	if m.school and w.has("nation"):
		w.nation.favor = clampf(w.nation.favor + 0.4, 0.0, 100.0)
	if m.total >= 10000.0:
		Progress.award(w, "curator")
	m.history.append([int(w.day), n])
	if m.history.size() > 60:
		m.history.pop_front()
