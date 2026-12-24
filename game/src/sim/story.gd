class_name Story
extends RefCounted
## The company's life told from its own records: figures, chapters, people
## and what is said about it. Used at the end of a game, and whenever the
## player wants to look back.

## How it stands today: an ending, or what ended the company.
static func ending(w: Dictionary) -> Dictionary:
	if w.co.over != "":
		return {"id": "over", "name": "The company is gone", "text": w.co.over, "vars": {}, "good": false}
	var e: String = w.get("race", {}).get("end", "")
	if e != "":
		return {"id": e, "name": Race.ENDS[e].name, "text": Race.ENDS[e].text, "vars": {"rival": w.race.end_rival}, "good": Race.ENDS[e].good}
	return {"id": "", "name": "The story so far", "text": "It isn't finished yet.", "vars": {}, "good": true}

static func facts(w: Dictionary) -> Array:
	var h: Array = w.fin.history
	var top := {"mrr": 0.0, "staff": 0, "valuation": 0.0, "customers": 0.0}
	for r in h:
		for k in top:
			top[k] = maxf(top[k], r.get(k, 0.0))
	var income := 0.0
	for k in Fin.INCOME:
		income += w.fin.total.get(k, 0.0)
	return [["Years", T.dec(int(w.day) / 365.25, 1)], ["Highest value", T.money(maxf(top.valuation, w.co.valuation))], ["Best month", T.money(top.mrr)], ["Most people", T.num(maxf(top.staff, w.staff.size()))], ["Most customers", T.num(maxf(top.customers, Products.customers(w)))],
		["Earned altogether", T.money(income)], ["Models trained", T.num(w.models.size())], ["Products launched", T.num(w.products.filter(func(p): return int(p.get("launched", 0)) > 0).size())], ["Research topics", T.num(w.rnd.done.size())], ["Achievements", "%d / %d" % [w.awards.size(), C.ACHIEVEMENTS.size()]]]

## The moments worth telling, spread over the years.
static func chapters(w: Dictionary, most := 14) -> Array:
	var list: Array = w.timeline
	if list.size() <= most:
		return list
	var weigh := func(x: Dictionary) -> float:
		for k in [["founded", 9.0], ["new stage", 8.0], ["race", 8.0], ["great project", 8.0], ["finished. It sits", 8.0], ["stock exchange", 7.0], ["our own chip", 6.0], ["bought", 4.0], ["invested", 4.0], ["is on sale", 3.0], ["age", 3.0]]:
			if k[0] in x.text:
				return k[1]
		return 1.0
	var out := []
	var span := maxf(1.0, int(w.day) / float(most))
	for i in most: # the weightiest of each stretch of time
		var part := list.filter(func(x): return int(x.day) >= i * span and int(x.day) < (i + 1) * span)
		if part:
			part.sort_custom(func(a, b): return weigh.call(a) > weigh.call(b))
			out.append(part[0])
	return out

## People to remember: [[who, why, vars]].
static func people(w: Dictionary) -> Array:
	var out := []
	var others: Array = w.staff.filter(func(e): return e.role != "ceo")
	if others.is_empty():
		return out
	others.sort_custom(func(a, b): return int(a.hired) < int(b.hired))
	out.append([others[0], "{n} years with the company", {"n": T.dec((int(w.day) - int(others[0].hired)) / 365.25, 1)}])
	var best: Dictionary = others[0]
	var liked: Dictionary = others[0]
	for e in others:
		if e.performance > best.performance: best = e
		if e.get("friends", []).size() > liked.get("friends", []).size(): liked = e
	if best != others[0]:
		out.append([best, "The best performance of all: {n} of 100", {"n": roundi(best.performance)}])
	if liked.get("friends", []).size() > 1 and liked != best and liked != others[0]:
		out.append([liked, "Friends with {n} colleagues", {"n": liked.friends.size()}])
	return out

## Points for comparing one life with another.
static func points(w: Dictionary) -> int:
	var n := 0.0
	n += int(w.co.stage) * 400.0 + w.awards.size() * 60.0 + w.rnd.done.size() * 12.0 + w.co.reputation * 6.0
	n += 220.0 * log(1.0 + maxf(0.0, w.co.valuation) / 1e6) + 900.0 * Market.player_share(w)
	var e: String = w.get("race", {}).get("end", "")
	n += {"golden": 3000.0, "council": 3200.0, "off": 2400.0, "pause": 2600.0, "throne": 2000.0, "second": 600.0, "mistake": 300.0, "storm": 100.0, "escape": 100.0}.get(e, 0.0)
	return roundi(n * {"relaxed": 0.8, "standard": 1.0, "tough": 1.25, "expert": 1.5}.get(w.cfg.difficulty, 1.0) * (0.5 if w.co.over != "" else 1.0))

## What the papers write about it, from the way it was led.
static func verdict(w: Dictionary) -> Array:
	var out := []
	if w.co.reputation >= 75.0: out.append("People trusted this company.")
	elif w.co.reputation < 25.0: out.append("People didn't trust this company.")
	if Staff.average(w, "morale") >= 70.0: out.append("Whoever worked there talks about it with a smile.")
	elif Staff.average(w, "morale") < 45.0: out.append("Whoever worked there is glad that it is over.")
	if Energy.clean_part(w) > 0.7: out.append("Its machines ran on sun and wind.")
	if w.invest.raised <= 0.0: out.append("Nobody ever owned it but the people who built it.")
	elif Invest.founder(w) < 0.25: out.append("In the end hardly any of it belonged to its founder.")
	if int(w.stats.failed) == 0 and int(w.stats.projects) > 5: out.append("It never broke a promise to a client.")
	if w.fin.loans.is_empty() and w.fin.cash > 0.0: out.append("It owed nobody anything.")
	return out
