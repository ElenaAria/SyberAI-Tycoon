class_name Promo
extends RefCounted
## Making the company known: advertising in one market at a time, evenings on
## a stage where a product is shown, and the brand that both leave behind.

const ADS := {
	"search": {"name": "Search results", "year": 2001.0, "stage": 0, "push": 1.15, "brand": 0.25, "text": "Reaches people who already look for something like it. Works at once, leaves little behind."},
	"video": {"name": "Short films", "year": 2007.0, "stage": 0, "push": 0.95, "brand": 1.1, "text": "People laugh, share them and remember the name."},
	"press": {"name": "Trade magazines", "stage": 0, "push": 0.75, "brand": 0.5, "serious": 1.7, "text": "Hardly anybody reads them, except those who decide in companies, hospitals and laboratories."},
	"posters": {"name": "Posters and stations", "stage": 1, "push": 0.55, "brand": 1.7, "text": "Everybody sees them on the way to work. Slow, and good for the name."},
	"sport": {"name": "The shirt of a football team", "stage": 2, "push": 0.6, "brand": 2.4, "text": "Expensive, and the whole country knows you."},
}
const SERIOUS := ["enterprise", "research", "industry", "healthcare", "robotics", "data", "space"]
const VENUES := {
	"office": {"name": "In our own office", "stage": 0, "cost": 2500.0, "work": 5.0, "power": 0.35, "need": 0.0, "seats": 40, "text": "Coffee, a projector and forty chairs."},
	"stream": {"name": "Live on the internet", "stage": 0, "year": 2008.0, "cost": 9000.0, "work": 9.0, "power": 0.6, "need": 8.0, "seats": 4000, "text": "Anybody can watch, and anybody can leave after a minute."},
	"hall": {"name": "A theatre in the city", "stage": 1, "cost": 60000.0, "work": 20.0, "power": 1.0, "need": 22.0, "seats": 900, "text": "Press in the first row, lights, music, and a stage."},
	"arena": {"name": "An arena", "stage": 3, "cost": 900000.0, "work": 55.0, "power": 1.7, "need": 50.0, "seats": 12000, "text": "Only for names that fill it. Empty rows look terrible on film."},
	"tour": {"name": "Ten cities in ten days", "stage": 4, "cost": 4200000.0, "work": 120.0, "power": 2.4, "need": 68.0, "seats": 60000, "text": "The whole world hears of it."},
}
const CLAIMS := {
	"modest": {"name": "Modest", "hype": 0.7, "above": -6.0, "text": "Nobody will be disappointed, and few will be excited."},
	"honest": {"name": "Honest", "hype": 1.0, "above": 0.0, "text": "What it can do, no more."},
	"bold": {"name": "Bold", "hype": 1.45, "above": 7.0, "text": "It has to be clearly better than the others, or people will say so in a month."},
	"wild": {"name": "It changes everything", "hype": 2.0, "above": 18.0, "text": "The front pages are yours. If it isn't true, they will be yours again."},
}
## The evening itself, when the founder decides what happens: five moments with
## a few ways to go on. sure: points it always brings; else a chance to win or lose.
const ACTS := {
	"open": {"ask": "The lights go out. {n} people stop talking. You are standing behind the curtain.", "ways": {
		"quiet": {"name": "Walk out slowly, and say nothing at first", "win": 8.0, "lose": -4.0, "good": "Nine seconds of silence. Then somebody in row four begins to clap, and all follow.", "bad": "Nine seconds of silence. Somebody coughs. Somebody asks whether it is broken."},
		"joke": {"name": "Begin with a joke", "win": 10.0, "lose": -7.0, "good": "They laugh. Even the man from the bank laughs.", "bad": "Nobody laughs. You explain it. Now it is worse."},
		"film": {"name": "Let a film run", "sure": 4.0, "good": "Two minutes of music and slow pictures. It is solid, and nobody remembers it."}}},
	"demo": {"ask": "Now {product} has to show what it can do.", "ways": {
		"live": {"name": "Live, with whatever happens", "win": 13.0, "lose": -12.0, "good": "It answers at once, and better than in every rehearsal. You try not to look surprised.", "bad": "It thinks. It thinks. It says good night. The screen goes dark."},
		"guest": {"name": "Let somebody in the hall ask it something", "win": 15.0, "lose": -11.0, "good": "A girl of nine asks why the sea is salty. The answer is so beautiful that it is in the papers tomorrow.", "bad": "Somebody asks what it thinks of you. It is honest."},
		"tape": {"name": "Recorded yesterday", "sure": 4.0, "good": "Everything works. A few people notice that the clock on the screen says Tuesday."}}},
	"rivals": {"ask": "The big screen is empty. Do we talk about the others?", "ways": {
		"numbers": {"name": "Show the measured numbers", "win": 9.0, "lose": -8.0, "good": "Our bar is the longest. You leave it there a little longer than necessary.", "bad": "Our bar isn't the longest. You go on to the next picture very quickly."},
		"name": {"name": "Name {rival}, and smile", "win": 13.0, "lose": -13.0, "good": "The hall goes \"oooh\". Somewhere in the city a telephone rings.", "bad": "Everybody in the hall knows that {rival} is better. Now everybody knows that we know."},
		"none": {"name": "Not a word about the others", "sure": 2.0, "good": "You talk about people, and what they do with it. That is never wrong."}}},
	"claim": {"ask": "This is the sentence that will be in the papers tomorrow. In {days} days people will check it.", "ways": {}},
	"end": {"ask": "The music becomes louder. There is time for one more sentence.", "ways": {
		"today": {"name": "\"You can have it from today.\"", "sure": 6.0, "good": "Four hundred telephones light up in the dark. The servers groan."},
		"team": {"name": "Bring the whole team onto the stage", "sure": 4.0, "good": "They are pale, tired and very proud. Somebody has brought the cat."},
		"more": {"name": "\"And there is one more thing.\"", "win": 14.0, "lose": -6.0, "good": "You show for eleven seconds what is still being built. The hall is on its feet.", "bad": "You show for eleven seconds what is still being built. It isn't clear what it is."}}},
}
const ORDER := ["open", "demo", "rivals", "claim", "end"]
const TRUTH := 35 # days until people compare the product with what was said
const PAUSE := 180

static func fresh() -> Dictionary:
	return {"brand": 0.0, "ads": [], "show": {}, "shows": [], "later": [], "told": 0, "stage": {}}

static func of(w: Dictionary) -> Dictionary:
	return w.get_or_add("promo", fresh())

static func brand(w: Dictionary) -> float:
	return w.get("promo", {}).get("brand", 0.0)

# ---------- advertising ----------

## The money that is needed a month to be noticed in a market.
static func noise(w: Dictionary, seg: String) -> float:
	return 2500.0 + w.market[seg].accounts * Market.worth(seg) * 0.0022

static func open_ads(w: Dictionary) -> Array:
	return ADS.keys().filter(func(k): return int(ADS[k].stage) <= int(w.co.stage) and Era.year >= ADS[k].get("year", 0.0))

## How well one campaign works now: money, the kind, how often people have seen it, and the marketing team.
static func strength(w: Dictionary, a: Dictionary) -> float:
	var d: Dictionary = ADS[a.ad]
	var seen: float = maxf(0.0, int(w.day) - int(a.day) - 30) / 150.0
	return d.push * (d.get("serious", 1.0) if a.segment in SERIOUS else 1.0) * a.money / noise(w, a.segment) / (1.0 + seen) * (0.6 + 0.8 * Staff.eff(w, "marketing")) * World.mod(w, "marketing") * (1.0 + Founder.fx(w, "ads"))

## How many more people of a market choose the company because of its advertising.
static func push(w: Dictionary, seg: String) -> float:
	if not w.has("promo") or w.promo.ads.is_empty():
		return 0.0
	var s := 0.0
	for a in w.promo.ads:
		if a.segment == seg:
			s += strength(w, a)
	return 0.7 * s / (1.0 + s)

static func start_ad(w: Dictionary, ad: String, seg: String, money: float, months: int) -> String:
	if not ad in open_ads(w):
		return "That opens at a later company stage."
	if not Products.live(w).any(func(p): return p.segment == seg):
		return "You have no product on sale in this market."
	if of(w).ads.size() >= 6:
		return "Six campaigns at once are enough."
	if money < 500.0:
		return "Nobody notices a campaign that small."
	if not Fin.can_pay(w, money):
		return "There isn't enough cash for that."
	of(w).ads.append({"id": World.id(w), "ad": ad, "segment": seg, "money": money, "day": int(w.day), "until": int(w.day) + months * 30})
	return ""

static func stop_ad(w: Dictionary, id: int) -> String:
	of(w).ads = of(w).ads.filter(func(a): return int(a.id) != id)
	return ""

static func spend(w: Dictionary) -> float:
	var s := 0.0
	for a in of(w).ads:
		s += a.money
	return s

# ---------- an evening on the stage ----------

static func venue_cost(w: Dictionary, venue: String) -> float:
	return roundf(VENUES[venue].cost * w.cfg.costs / 100.0) * 100.0

static func why_not(w: Dictionary, product: int, venue: String) -> String:
	var p := Products.find(w, product)
	if p.is_empty() or not p.stage in ["live", "building"]:
		return "Choose a product to show."
	if not of(w).show.is_empty():
		return "One evening at a time."
	if int(VENUES[venue].stage) > int(w.co.stage) or Era.year < VENUES[venue].get("year", 0.0):
		return "That opens at a later company stage."
	if int(w.day) - int(p.get("shown", -999)) < PAUSE:
		return "This product was on stage less than half a year ago."
	if not Fin.can_pay(w, venue_cost(w, venue)):
		return "There isn't enough cash for that."
	return ""

## live: the player decides on the evening what happens.
static func plan(w: Dictionary, product: int, venue: String, claim: String, speaker: int, days: int, live := false) -> String:
	if not VENUES.has(venue) or not CLAIMS.has(claim) or days < 7 or days > 180:
		return "Choose a different setting."
	var err := why_not(w, product, venue)
	if err != "":
		return err
	if Staff.find(w, speaker).is_empty():
		return "Somebody has to stand on the stage."
	var cost := venue_cost(w, venue)
	Fin.post(w, "marketing", -cost)
	Fin.record(w, "marketing", -cost, "Rent and technology for an evening on stage")
	of(w).show = {"id": World.id(w), "product": product, "venue": venue, "claim": claim, "speaker": speaker, "day": int(w.day), "date": int(w.day) + days, "work": VENUES[venue].work, "work_done": 0.0, "live": live}
	return ""

static func hands(w: Dictionary) -> float:
	return 0.5 * Staff.out(w, "marketing") + 0.3 * Staff.out(w, "product") + Tasks.extra(w, "show")

static func call_off(w: Dictionary) -> String:
	if of(w).show.is_empty():
		return "No evening is planned."
	of(w).show = {}
	World.fame(w, -1.0)
	return ""

static func speech(e: Dictionary) -> float:
	return clampf(e.get("gift", 0.0) + maxf(e.skills.get("leadership", 10.0), maxf(e.skills.get("marketing", 10.0), e.skills.get("product", 10.0))) * 0.8 + e.reputation * 0.2, 5.0, 99.0)

## What is known about the evening before it begins: [[text, points, most]].
static func outlook(w: Dictionary, s: Dictionary) -> Array:
	var p := Products.find(w, int(s.product))
	var e := Staff.find(w, int(s.speaker))
	var v: Dictionary = VENUES[s.venue]
	var fill := clampf((w.co.reputation * 0.7 + brand(w) * 0.6 + 8.0) / maxf(8.0, v.need), 0.1, 1.0)
	var out := [["Preparation", 32.0 * clampf(s.work_done / s.work, 0.0, 1.0), 32.0], ["The person on the stage", 20.0 * speech(e) / 100.0 if e else 0.0, 20.0], ["Full rows", 18.0 * fill, 18.0]]
	var good := 0.0
	if p and p.stage == "live":
		good = 20.0 * clampf(0.5 + (Products.quality(w, p) - usual(w, p.segment)) / 40.0, 0.0, 1.0)
	out.append(["The product itself", good, 20.0])
	return out

## What the others in a market can do, on average.
static func usual(w: Dictionary, seg: String) -> float:
	var s := 0.0
	var n := 0
	for r in w.rivals:
		if r.alive and r.products.has(seg):
			s += Rivals.fit(r, seg)
			n += 1
	return s / n if n else C.SEGMENTS[seg].tech

static func daily(w: Dictionary) -> void:
	if not w.has("promo"):
		return
	var o: Dictionary = w.promo
	o.brand = clampf(o.brand - 0.0012 * o.brand, 0.0, 100.0)
	for a in o.ads.duplicate():
		if int(w.day) >= int(a.until) or not Fin.can_pay(w, a.money / 30.0):
			o.ads.erase(a)
			World.news(w, "company", "The campaign {name} is over.", {"name": "=" + ADS[a.ad].name})
			continue
		Fin.post(w, "marketing", -a.money / 30.0)
		o.brand = minf(100.0, o.brand + ADS[a.ad].brand * 0.055 * sqrt(minf(4.0, a.money / noise(w, a.segment))) * (1.0 - o.brand / 100.0))
	if o.show:
		o.show.work_done = minf(o.show.work, o.show.work_done + hands(w))
		if int(w.day) >= int(o.show.date):
			if o.show.get("live", false) and not Products.find(w, int(o.show.product)).is_empty():
				_curtain(w, o.show)
			else:
				_evening(w, o.show)
	elif o.get("stage", {}) and int(w.day) > int(o.stage.day) + 3: # nobody came out: the team does it without surprises
		while o.stage:
			var way := safe(w)
			if play(w, way) != "":
				break
	for x in o.later.duplicate():
		if int(w.day) >= int(x.day):
			o.later.erase(x)
			_truth(w, x)

# ---------- decided on the stage ----------

static func _curtain(w: Dictionary, s: Dictionary) -> void:
	var o := of(w)
	o.show = {}
	var p := Products.find(w, int(s.product))
	var other := {}
	for r in w.rivals:
		if r.alive and r.products.has(p.segment) and (other.is_empty() or Rivals.fit(r, p.segment) > Rivals.fit(other, p.segment)):
			other = r
	o["stage"] = {"show": s, "day": int(w.day), "act": 0, "sum": 0.0, "mood": 50.0, "log": [], "rival": other.get("name", "")}

static func act_id(w: Dictionary) -> String:
	var g: Dictionary = of(w).get("stage", {})
	return ORDER[int(g.act)] if g and int(g.act) < ORDER.size() else ""

static func vars(w: Dictionary) -> Dictionary:
	var g: Dictionary = of(w).stage
	var v: Dictionary = VENUES[g.show.venue]
	return {"n": T.num(roundf(v.seats * outlook(w, g.show)[2][1] / 18.0)), "product": Products.find(w, int(g.show.product)).get("name", ""), "rival": g.rival, "days": TRUTH}

## What can be done now: {way: {name, text, chance (-1: sure), why}}
static func ways(w: Dictionary) -> Dictionary:
	var id := act_id(w)
	var out := {}
	if id == "":
		return out
	var g: Dictionary = of(w).stage
	if id == "claim":
		for k in CLAIMS:
			out[k] = {"name": CLAIMS[k].name, "text": CLAIMS[k].text, "chance": -1.0, "why": ""}
		return out
	for k in ACTS[id].ways:
		var why := ""
		var p := Products.find(w, int(g.show.product))
		if k == "name" and g.rival == "":
			why = "There is nobody else in this market."
		if k == "today" and p.get("stage", "") != "live":
			why = "It isn't finished."
		if k == "more" and w.programs.is_empty() and Robots.of(w).project.is_empty() and Chips.of(w).project.is_empty():
			why = "There is nothing else in the works."
		out[k] = {"name": ACTS[id].ways[k].name, "text": "", "chance": chance(w, id, k), "why": why}
	return out

## How likely it goes well: the person, the product and the truth decide.
static func chance(w: Dictionary, id: String, way: String) -> float:
	if ACTS[id].ways[way].has("sure"):
		return -1.0
	var g: Dictionary = of(w).stage
	var e := Staff.find(w, int(g.show.speaker))
	var say: float = speech(e) / 100.0 if e else 0.2
	var p := Products.find(w, int(g.show.product))
	var m := Rnd.model(w, int(p.get("model", 0)))
	var ready_: float = clampf(g.show.work_done / g.show.work, 0.0, 1.0)
	var lead: float = Products.quality(w, p) - usual(w, p.segment) if p.get("stage", "") == "live" else -25.0
	var c := 0.5
	match way:
		"quiet": c = 0.35 + 0.55 * say
		"joke": c = 0.22 + 0.45 * say + Founder.of(w).fame / 500.0
		"live": c = 0.12 + 0.42 * m.get("fine", 40.0) / 100.0 + 0.40 * ready_
		"guest": c = 0.08 + 0.75 * Models.score(m.get("skills", {}).get("instruction", 20.0)) / 100.0
		"numbers": c = 0.5 + lead / 24.0
		"name":
			var r := {}
			for x in w.rivals:
				if x.name == g.rival: r = x
			c = 0.5 + (Products.quality(w, p) - Rivals.fit(r, p.segment)) / 20.0 if r and p.get("stage", "") == "live" else 0.1
		"more": c = 0.55 + 0.3 * say
	return clampf(c + (g.mood - 50.0) / 400.0, 0.05, 0.95)

## What the team would do without the founder: nothing that can go wrong.
static func safe(w: Dictionary) -> String:
	var id := act_id(w)
	if id == "claim":
		return of(w).stage.show.claim
	var all := ways(w)
	for k in all:
		if all[k].chance < 0.0 and all[k].why == "":
			return k
	return all.keys()[0]

static func play(w: Dictionary, way: String) -> String:
	var o := of(w)
	var id := act_id(w)
	if id == "":
		return "No evening is planned."
	var all := ways(w)
	if not all.has(way):
		return "Choose something to do."
	if all[way].why != "":
		return all[way].why
	var g: Dictionary = o.stage
	var line := ""
	var good := true
	if id == "claim":
		g.show.claim = way
		line = {"modest": "Friendly applause. The papers will have to look for a headline.", "honest": "People nod. Some of them write it down.", "bold": "A murmur goes through the rows.", "wild": "For a moment it is completely quiet. Then it is very loud."}[way]
		g.mood = clampf(g.mood + {"modest": -4.0, "honest": 2.0, "bold": 9.0, "wild": 18.0}[way], 0.0, 100.0)
	else:
		var a: Dictionary = ACTS[id].ways[way]
		good = all[way].chance < 0.0 or R.chance(w, all[way].chance)
		var points: float = a.sure if a.has("sure") else (a.win if good else a.lose)
		line = a.good if good else a.bad
		g.sum += points
		g.mood = clampf(g.mood + points * 2.6, 0.0, 100.0)
		if id == "end" and way == "team":
			for e in w.staff:
				e.morale = minf(100.0, e.morale + 3.0)
	g.log.append({"act": id, "way": way, "line": line, "good": good, "mood": g.mood})
	g.act = int(g.act) + 1
	if int(g.act) >= ORDER.size():
		o.stage = {}
		_evening(w, g.show, g)
	return ""

static func _evening(w: Dictionary, s: Dictionary, live := {}) -> void:
	var o := of(w)
	o.show = {}
	var p := Products.find(w, int(s.product))
	if p.is_empty():
		return
	var parts := outlook(w, s)
	if live:
		parts.append(["What happened on the stage", clampf(live.sum * 0.42, -16.0, 20.0), 20.0])
	else:
		parts.append(["Luck", R.between(w, 0.0, 10.0), 10.0])
	var other := ""
	if Rivals.alarm(w) > 0.15 and R.chance(w, 0.3):
		var alive: Array = w.rivals.filter(func(r): return r.alive and r.products.has(p.segment))
		if alive:
			other = R.pick(w, alive).name
			parts.append(["A rival showed something on the same day", -9.0, 0.0])
	if p.stage != "live":
		parts.append(["There was nothing finished to show", -18.0, 0.0])
	var points := 0.0
	for x in parts:
		points += x[1]
	points = clampf(points, 0.0, 100.0)
	var v: Dictionary = VENUES[s.venue]
	var c: Dictionary = CLAIMS[s.claim]
	var hype: float = v.power * c.hype * points / 100.0 * 1.1
	p["shown"] = int(w.day)
	p["hype"] = {"x": hype, "day": int(w.day)}
	p.awareness = minf(0.98, p.awareness + 0.12 * hype * (1.0 - p.awareness))
	o.brand = minf(100.0, o.brand + 9.0 * hype * (1.0 - o.brand / 100.0))
	World.fame(w, 3.2 * v.power * (points - 38.0) / 50.0)
	Stock.react(w, clampf((points - 45.0) / 900.0 * v.power, -0.06, 0.08))
	var e := Staff.find(w, int(s.speaker))
	if e:
		e.reputation = clampf(e.reputation + points / 20.0, 0.0, 100.0)
		e.skills["leadership"] = minf(99.0, e.skills.get("leadership", 15.0) + 0.6)
		Staff.note(w, e, "Stood on the stage for {name}", {"name": p.name})
	o.later.append({"day": int(w.day) + TRUTH, "product": int(p.id), "claim": s.claim, "power": v.power})
	var fill: float = parts[2][1] / parts[2][2]
	var rec := {"day": int(w.day), "product": p.name, "venue": s.venue, "claim": s.claim, "points": points, "parts": parts, "hype": hype, "fill": fill, "rival": other, "speaker": e.get("name", "")}
	o.shows.push_front(rec)
	if o.shows.size() > 20:
		o.shows.pop_back()
	o.told = 1 # the player hasn't seen it yet
	Progress.award(w, "stage")
	if live and points >= 90.0:
		Progress.award(w, "showman")
	World.news(w, "company" if points > 45.0 else "alert", "The evening for {name} was a triumph: {n} of 100 points." if points >= 72.0 else ("The evening for {name} went well: {n} of 100 points." if points > 45.0 else "The evening for {name} was a disappointment: {n} of 100 points."), {"name": p.name, "n": roundi(points)})

## A month later everybody has tried it.
static func _truth(w: Dictionary, x: Dictionary) -> void:
	var p := Products.find(w, int(x.product))
	if p.is_empty() or p.stage != "live":
		return
	var gap: float = Products.quality(w, p) - usual(w, p.segment) - CLAIMS[x.claim].above
	var o := of(w)
	if gap >= 0.0:
		o.brand = minf(100.0, o.brand + 3.0 * x.power)
		p.satisfaction = minf(98.0, p.satisfaction + 4.0)
		World.fame(w, 1.0 * x.power)
		World.news(w, "company", "{name} keeps what was promised on the stage. People notice.", {"name": p.name})
	else:
		var size: float = clampf(-gap / 14.0, 0.25, 1.6)
		o.brand = maxf(0.0, o.brand - 7.0 * size * x.power)
		p.satisfaction = maxf(2.0, p.satisfaction - 11.0 * size)
		p["rep"] = maxf(0.0, p.get("rep", 50.0) - 9.0 * size)
		World.fame(w, -3.0 * size * x.power)
		Stock.react(w, -0.04 * size)
		World.news(w, "alert", "{name} can't do what was promised on the stage. The internet is making jokes about it.", {"name": p.name})

## What the last evening on stage still does for a product: 0.8 means 80% more interest.
static func hype(w: Dictionary, p: Dictionary) -> float:
	if not p.has("hype"):
		return 0.0
	return p.hype.x * exp(-(int(w.day) - int(p.hype.day)) / 28.0)

## Everything together, for one product: how many more people choose it.
static func pull(w: Dictionary, p: Dictionary) -> float:
	# (asked hundreds of times a day: what isn't there costs nothing)
	var gifts: float = Commons.leak(w, p) if w.get("commons", {}).get("given") else 1.0
	if w.get("fund", {}).get("done"):
		gifts *= Fund.reach(w)
	return (1.0 + push(w, p.segment)) * (1.0 + hype(w, p)) * (1.0 + brand(w) / 260.0) * Social.pull(w) * gifts
