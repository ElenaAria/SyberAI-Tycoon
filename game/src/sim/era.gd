class_name Era
extends RefCounted
## The calendar of the world. A company may be founded in any year from 2000
## on; research, hardware, markets and methods appear when their time comes.
##
## The rules of the game are written for 2027. For every earlier day they are
## read in the measures of that day: a "unit" of computing is a good card of
## the day, and capability is measured against the tests of the day. What a
## company owns therefore grows old: age() lets models, data and disks lose a
## little every month, by exactly as much as the world moved on. From 2027 on
## every measure is 1 and nothing ages, so companies founded in 2027 (and all
## saves from before this calendar existed) follow the plain rules.
##
## The company is fictional, and so are all products, cards and rivals.

const FIRST := 2000
const LAST := 2027
## size: how many times smaller models, memory and disks were (power of ten); ceiling: the best rivals
## can be; crowd: customers against 2027; price: what one of them paid against 2027
const YEARS := [
	{"year": 2000.0, "size": 3.0, "ceiling": 36.0, "crowd": 0.035, "price": 5.0},
	{"year": 2007.0, "size": 2.5, "ceiling": 40.0, "crowd": 0.075, "price": 3.4},
	{"year": 2012.0, "size": 2.0, "ceiling": 44.0, "crowd": 0.16, "price": 2.4},
	{"year": 2017.0, "size": 1.45, "ceiling": 50.0, "crowd": 0.33, "price": 1.8},
	{"year": 2020.0, "size": 0.9, "ceiling": 57.0, "crowd": 0.53, "price": 1.45},
	{"year": 2023.0, "size": 0.4, "ceiling": 66.0, "crowd": 0.78, "price": 1.2},
	{"year": 2027.0, "size": 0.0, "ceiling": 78.0, "crowd": 1.0, "price": 1.0},
]
const AGES := [
	{"year": 2000, "name": "Rules and statistics", "text": "Computers count words and follow rules that people wrote. Few believe in thinking machines, and few customers pay for them."},
	{"year": 2006, "name": "Networks wake up", "text": "Networks with many layers learn again, and graphics cards turn out to be good at the arithmetic."},
	{"year": 2012, "name": "Deep learning", "text": "Machines recognise pictures and speech. Large companies start laboratories, and everybody needs graphics cards."},
	{"year": 2017, "name": "The transformer", "text": "A new design reads whole sentences at once. Models start to grow quickly."},
	{"year": 2020, "name": "Large language models", "text": "Models write text that people like to read. Computing decides who can take part."},
	{"year": 2023, "name": "Everybody talks to AI", "text": "Assistants are in every office and every phone. Money pours in, and so do rivals."},
	{"year": 2027, "name": "Machines that reason", "text": "All methods are known, and the race is open. The world after this has not been written yet."},
	{"year": 2034, "name": "Machines with hands", "text": "Robots carry, cook and repair. What was software yesterday stands in the kitchen today."},
	{"year": 2040, "name": "Above the clouds", "text": "Stations in orbit, energy from fusion and computers nobody quite understands. The largest companies look up."},
]
## Things that happened to the whole industry: [when, kind of event]
const HISTORY := [[2001.2, "downturn"], [2008.7, "downturn"], [2012.8, "breakthrough"], [2016.2, "viral"], [2017.5, "breakthrough"], [2020.9, "gpu_shortage"], [2022.2, "energy_crisis"], [2022.9, "viral"], [2023.1, "boom"], [2023.4, "talent_war"]]
const FUTURE := 2040 # the only later year in which a company can open: everything until then is known
const AHEAD := 2.0 # years before its time that a laboratory can work on a topic

# the day in view; use() sets it before anything else runs
static var start := LAST
static var year := 2027.0
static var size := 1.0
static var chips := 1.0
static var crowd := 1.0
static var price := 1.0
static var data := 1.0
static var ceiling := 78.0

## Turns the calendar to a company's day.
static func use(w: Dictionary) -> void:
	turn(int(w.cfg.get("start", LAST)), int(w.day))
	Chips.use(w)

static func turn(first: int, day: int) -> void:
	start = first
	year = first + day / 365.2425
	if year >= LAST:
		size = 1.0
		chips = 1.0
		crowd = 1.0
		price = 1.0
		data = 1.0
		ceiling = 78.0 + (year - maxf(LAST, first)) * 6.0 # rivals begin where the company begins
		return
	size = pow(10.0, _read("size", year))
	chips = pow(2.0, (LAST - year) / 5.0)
	crowd = _read("crowd", year)
	price = _read("price", year)
	data = sqrt(size)
	ceiling = _read("ceiling", year)

static func _read(key: String, at: float) -> float:
	for i in range(1, YEARS.size()):
		if at <= YEARS[i].year:
			var a: Dictionary = YEARS[i - 1]
			return lerpf(a[key], YEARS[i][key], clampf((at - a.year) / (YEARS[i].year - a.year), 0.0, 1.0))
	return YEARS[-1][key]

## Has its time come, and is it still in use? Things without a year always were.
static func open(x: Dictionary) -> bool:
	return year >= x.get("year", 0.0) and year < x.get("until", 9999.0)

## Knowledge from before the company was founded: everybody has it.
static func known(x: Dictionary) -> bool:
	return x.get("past", false) and start >= x.get("year", 0.0) + 6.0

static func age_now() -> Dictionary:
	return age_at(year)

static func age_at(y: float) -> Dictionary:
	var out: Dictionary = AGES[0]
	for a in AGES:
		if y >= a.year:
			out = a
	return out

## How much of its later size a market has: new markets start small.
static func reach(seg: String, at: float) -> float:
	var born: float = C.SEGMENTS[seg].get("year", 0.0)
	if at < born:
		return 0.0
	var full: float = _read("crowd", at) if at < LAST else 1.0
	return full * (clampf(0.25 + 0.75 * (at - born) / 6.0, 0.0, 1.0) if born > FIRST else 1.0)

# ---------- time passes ----------

static func daily(w: Dictionary) -> void:
	var before: float = year - 1.0 / 365.2425
	if start >= LAST and year < 2028.0:
		return # everything is out already
	for x in items():
		if x.year > before and x.year <= year:
			_arrived(w, x)
	Rivals.daily(w)
	if start < LAST:
		for h in HISTORY:
			if h[0] > before and h[0] <= year and not w.events.any(func(e): return e.kind == h[1]):
				Events.start(w, h[1])
	for a in AGES:
		if a.year > before and a.year <= year and int(w.day) > 1:
			World.news(w, "world", "A new age begins: {age}.", {"age": "=" + a.name})
			World.timeline(w, "A new age begins: {age}.", {"age": "=" + a.name})

static var _items := []

## Everything with a date: [{year, kind, id, name, stage}], in order.
static func items() -> Array:
	if _items.is_empty():
		for t in [["topic", C.TOPICS], ["card", C.GPUS], ["market", C.SEGMENTS], ["product", C.PRODUCT_KINDS], ["pricing", C.PRICING], ["design", Ai.ARCHS], ["design", Ai.CATEGORIES], ["server", Ai.SERVERS], ["network", Ai.NETS]]:
			for id in t[1]:
				var x: Dictionary = t[1][id]
				if x.has("year") and float(x.year) > FIRST:
					_items.append({"year": float(x.year), "kind": t[0], "id": id, "name": x.name, "stage": int(x.get("stage", 0)), "topic": x.get("topic", "")})
		_items.sort_custom(func(a, b): return a.year < b.year)
	return _items

static func _arrived(w: Dictionary, x: Dictionary) -> void:
	if x.kind == "market":
		Market.open_segment(w, x.id)
	if x.stage > int(w.co.stage) or w.rnd.done.has(x.id):
		return
	var it := {"thing": "=" + x.name}
	match x.kind:
		"topic": World.news(w, "research", "Laboratories everywhere work on this now, and yours can too: {thing}.", it)
		"card", "server", "network": World.news(w, "infra", "New on the market: {thing}.", it)
		"market":
			World.news(w, "world", "A new market opens: {thing}.", it)
			World.timeline(w, "A new market opens: {thing}.", it)
		_:
			if x.topic == "":
				World.news(w, "models", "Now possible: {what}.", {"what": "=" + x.name})

## What is expected in the coming years, as far as this company could use it.
static func coming(w: Dictionary, years := 8.0) -> Array:
	return items().filter(func(x): return x.year > year and x.year <= year + years and x.stage <= int(w.co.stage) + 1 and not w.rnd.done.has(x.id) and x.topic == "")

## Once a month: what the company and its rivals have, measured by the new day.
static func age(w: Dictionary) -> void:
	var then := {"size": size, "price": price, "data": data}
	if w.has("era"):
		then = w.era
	w["era"] = {"size": size, "price": price, "data": data}
	if then.size == size:
		return
	var g: float = size / then.size
	var cap := pow(g, 0.2)
	var less: float = data / then.data
	for m in w.models:
		_weaken(m, cap)
		m.serve *= pow(g, 0.4)
		m["tb"] = m.get("tb", 1.0) * g
	for p in w.programs:
		p.goal *= cap
		p["tb"] = p.get("tb", 1.0) * g
		p.blend.tokens *= less
	for r in w.rivals:
		r.cap *= cap
		for m in r.models:
			_weaken(m, cap)
	for d in w.datasets:
		d.tokens *= less
		for v in d.versions:
			v.tokens *= less
	for o in w.data_offers:
		o.tokens *= less
	for k in ["storage", "flash", "ram"]:
		w.infra[k] *= g
	var cheaper: float = price / then.price
	for p in w.products:
		p.price *= cheaper

static func _weaken(m: Dictionary, by: float) -> void:
	m.capability *= by
	for k in ["skills", "nature", "tuned"]:
		if m.has(k):
			for d in m[k]:
				m[k][d] *= by
	for k in ["gain", "cut"]:
		if m.has(k):
			m[k] *= by
