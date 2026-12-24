class_name Energy
extends RefCounted
## Electricity and heat. Every watt a card draws becomes heat in the room it
## stands in, and has to be carried out again. This file works that out room by
## room, in kilowatts, and from it what the company draws, makes, stores, sells
## and pays for.
##
##   heat of a room   = its cards and servers + lights + walls
##   temperature      = the room at rest + (heat - cooling) / (loss per degree)
##   electricity      = cards + cooling (heat / COP) + losses + the building
##
## All figures are for the game. Nothing measures the player's own computer.

const HOURS := 730.5 # in a month
const PRICE := 0.2 # credits for a kilowatt hour in an ordinary region
const DUTY := 0.9 # how much of its label a busy card draws
const IDLE := 0.3 # and how much an idle one, of that
const LOSS := 0.045 # kW through walls and ceiling, for each degree and square metre
const LIGHT := 0.012 # kW of heat for each square metre of a machine room
const PERSON := 0.09 # kW for a person with a computer, around the clock
const HOUSE := 0.008 # kW for a square metre of offices
const REST := 20.0 # a room without machines, in degrees
const WARM := 27.0 # above this, cards slow down
const STOP := 33.0 # nobody adds machines to a room that would get warmer than this
const HOT := 42.0 # at this, machines switch themselves off
const PER_RACK := 30.0 # kW that air can carry away from one ordinary rack
const SUN_HOURS := 9.0 # of a day in which panels give most of their energy
const NIGHT := 10.0 # hours of the night tariff
const FEED := 0.42 # what the grid pays for energy, against its price
const YARD := 25.0 # kW that any building outside gets for its lights and tools, without a transformer
const OVER := 2.5 # price of energy above what was agreed

## kw: how strong the power line of each office is
const LINES := [15.0, 60.0, 260.0, 2600.0, 9000.0]
const LINE_KW := 210.0 # credits for each kW more

## mean: degrees over the year; swing: summer against winter; sun: hours a day; wind: share of its rated power
const CLIMATE := {
	"anatolia": {"mean": 17.0, "swing": 10.0, "sun": 5.0, "wind": 0.24},
	"continental": {"mean": 10.0, "swing": 9.5, "sun": 3.4, "wind": 0.3},
	"atlantic": {"mean": 12.0, "swing": 9.0, "sun": 4.0, "wind": 0.34},
	"pacific": {"mean": 16.0, "swing": 8.0, "sun": 4.5, "wind": 0.26},
	"southern": {"mean": 21.0, "swing": -5.0, "sun": 5.6, "wind": 0.22},
	# special places. open: air or water from outside cools without a research topic; wear: how fast machines age
	"mine": {"mean": 12.0, "swing": 0.0, "sun": 0.0, "wind": 0.0, "calm": true, "wear": 0.8},
	"polar": {"mean": -9.0, "swing": 11.0, "sun": 2.1, "wind": 0.36, "open": true, "wear": 0.9},
	"desert": {"mean": 29.0, "swing": 8.0, "sun": 8.0, "wind": 0.2, "dry": true, "wear": 1.6},
	"orbit": {"mean": -30.0, "swing": 0.0, "sun": 24.0, "wind": 0.0, "calm": true, "open": true, "wear": 1.3},
	"moon": {"mean": -20.0, "swing": 0.0, "sun": 12.0, "wind": 0.0, "calm": true, "open": true, "wear": 1.5},
	"deep": {"mean": 7.0, "swing": 1.0, "sun": 0.0, "wind": 0.0, "calm": true, "open": true, "wear": 0.45},
}
const TARIFFS := {
	"flex": {"name": "Variable price", "stage": 0, "factor": 1.0, "days": 0, "text": "Follows the market up and down. No term."},
	"fixed": {"name": "Fixed price, one year", "stage": 0, "factor": 1.05, "days": 365, "locked": true, "text": "Today's price and a little more, whatever happens."},
	"long": {"name": "Fixed price, three years", "stage": 1, "factor": 0.96, "days": 1095, "locked": true, "text": "A little cheaper than today, for a long time."},
	"night": {"name": "Day and night price", "stage": 1, "year": 2004.0, "factor": 1.0, "day": 1.14, "night": 0.58, "days": 0, "text": "Expensive by day, cheap for ten hours at night. Good with batteries and with training at night."},
	"green": {"name": "Green electricity", "stage": 1, "year": 2003.0, "factor": 1.07, "days": 365, "green": true, "text": "From sun, wind and water. Costs a little more and earns respect."},
}
## Agreements with the grid operator. No data centre is connected without one.
## kw: what may be drawn; setup: once; month: for each kW kept ready; factor: price of energy; wait: days until the line is up
const GRID := {
	"small": {"name": "Medium-voltage line", "kw": 1000.0, "stage": 2, "setup": 45000.0, "month": 4.0, "factor": 0.84, "wait": 15, "text": "Enough for a machine hall."},
	"middle": {"name": "Line of your own", "kw": 5000.0, "stage": 2, "setup": 190000.0, "month": 3.4, "factor": 0.76, "wait": 35, "text": "Enough for a data centre with ordinary cards."},
	"large": {"name": "High-voltage connection", "kw": 30000.0, "stage": 3, "setup": 980000.0, "month": 2.8, "factor": 0.67, "wait": 70, "text": "What a small town uses. For a campus, or for very powerful cards."},
	"giant": {"name": "Power agreement for a whole region", "kw": 200000.0, "stage": 4, "setup": 5400000.0, "month": 2.2, "factor": 0.58, "wait": 120, "rep": 45.0, "text": "Two hundred megawatts. The region asks who you are before it signs."},
}
const GRID_YEARS := 5
## Long agreements with a wind or solar park: paid whether the energy is used or not.
const PARTNER := {
	"p5": {"name": "Partner park, five years", "stage": 2, "year": 2008.0, "years": 5, "factor": 0.74, "text": "A fixed low price for five years."},
	"p10": {"name": "Partner park, ten years", "stage": 3, "year": 2012.0, "years": 10, "factor": 0.62, "text": "Cheaper still, for ten years. You pay for all of it, used or not."},
}
## Parks of the company's own, away from its buildings. Their energy is set against the bill.
const PARKS := {
	"sun": {"name": "Solar park", "kw": 5000.0, "stage": 2, "year": 2010.0, "price": 3600000.0, "month": 5200.0, "wait": 120, "text": "5 megawatts of panels on open land."},
	"wind": {"name": "Wind park", "kw": 20000.0, "stage": 3, "year": 2005.0, "price": 24000000.0, "month": 46000.0, "wait": 240, "text": "Eight large turbines, 20 megawatts. They turn at night as well."},
}
## How hard the company's own cards work.
const MODES := {
	"eco": {"name": "Economy", "speed": 0.9, "power": 0.7, "fail": 0.8, "text": "A tenth slower, but a third less electricity and heat."},
	"normal": {"name": "Normal", "speed": 1.0, "power": 1.0, "fail": 1.0, "text": "What the maker recommends."},
	"boost": {"name": "Overclocked", "speed": 1.1, "power": 1.34, "fail": 1.6, "text": "A tenth faster, a third more electricity and heat, and cards break sooner."},
}

static func fresh() -> Dictionary:
	return {"tariff": "flex", "rate": 0.0, "until": 0, "index": 1.0, "util": 0.8, "deals": [], "parks": [], "extra": 0.0, "history": [],
		"month": {"kwh": 0.0, "own": 0.0, "sold": 0.0, "cost": 0.0, "income": 0.0, "green": 0.0}, "total_own": 0.0}

# ---------- sun, wind and weather ----------

static func _season(day: int) -> float:
	return sin(TAU * (fposmod(day, 365.25) - 105.0) / 365.25)

static func outside(region: String, day: int) -> float:
	var c: Dictionary = CLIMATE[region]
	if c.get("calm", false):
		return c.mean + 0.5 * _chance(day, 3)
	return c.mean + c.swing * _season(day) + 3.0 * _chance(day, 3) + (7.5 if hot_spell(region, day) else 0.0)

## Ten days of unusual heat, in some summers.
static func hot_spell(region: String, day: int) -> bool:
	var c: Dictionary = CLIMATE[region]
	return c.swing != 0.0 and _season(day) * signf(c.swing) > 0.55 and _chance(day / 10, 9) > 0.72

## What the sky does: "clear", "cloud", "rain", "storm", "snow", "sand", "heat" or "calm" where there is no sky.
static func weather(region: String, day: int) -> String:
	var c: Dictionary = CLIMATE[region]
	if c.get("calm", false):
		return "calm"
	var bright := _chance(day, 1) # the same dice as sun()
	var windy := _chance(day, 2) # and as wind()
	if c.get("dry", false):
		return "sand" if windy > 0.86 else ("heat" if hot_spell(region, day) else "clear")
	if bright < -0.42:
		if outside(region, day) < 1.5:
			return "snow"
		return "storm" if windy > 0.55 else "rain"
	if hot_spell(region, day):
		return "heat"
	return "cloud" if bright < 0.0 else "clear"

## "spring", "summer", "autumn", "winter": half of the world has them the other way round.
static func season(region: String, day: int) -> String:
	var t := fposmod(day / 365.25 + (0.5 if CLIMATE[region].swing < 0.0 else 0.0), 1.0)
	return ["winter", "spring", "summer", "autumn"][int(fposmod(t + 1.0 / 12.0, 1.0) * 4.0)]
## The same day always has the same weather: -1 to 1.
static func _chance(day: int, salt: int) -> float:
	var x := sin(day * 12.9898 + salt * 78.233) * 43758.5453
	return (x - floorf(x)) * 2.0 - 1.0

## Hours of full sun on a day. day < 0: an ordinary day.
static func sun(region: String, day: int) -> float:
	var c: Dictionary = CLIMATE[region]
	if day < 0:
		return c.sun
	return c.sun * (1.0 + 0.42 * _season(day) * signf(c.swing)) * (1.0 + 0.45 * _chance(day, 1))

static func wind(region: String, day: int) -> float:
	var c: Dictionary = CLIMATE[region]
	if day < 0:
		return c.wind
	return maxf(0.03, c.wind * (1.0 - 0.25 * _season(day) * signf(c.swing)) * (1.0 + 0.7 * _chance(day, 2)))

# ---------- what machines draw ----------

static func mode(w: Dictionary) -> Dictionary:
	return MODES[w.infra.get("mode", "normal")]

## kW of one busy card.
static func card_kw(w: Dictionary, kind: String) -> float:
	return C.GPUS[kind].watts / 1000.0 * DUTY * mode(w).power

## kW of all cards and servers. full: as if everything were busy.
static func machines(w: Dictionary, full := false) -> float:
	var kw := 0.0
	for k in w.infra.gpus:
		kw += card_kw(w, k) * (int(w.infra.gpus[k]) - Infra.broken(w, k))
	kw *= 1.0 if full else IDLE + (1.0 - IDLE) * clampf(w.energy.util, 0.0, 1.0)
	for k in w.infra.servers:
		kw += Ai.SERVERS[k].watts / 1000.0 * DUTY * int(w.infra.servers[k])
	return kw * (1.0 - Rnd.effect(w, "saving"))

static func line(w: Dictionary) -> float:
	return LINES[int(w.infra.office)] + w.energy.extra

## The climate a site stands in: its region's, unless it is a special place.
static func clime(s: Dictionary) -> String:
	return Ai.SITES[s.kind].get("climate", s.region) if Ai.SITES.has(s.kind) else s.region

## kW that the lines and transformers of a building carry.
static func feed(w: Dictionary, p: int) -> float:
	return line(w) if p == 0 else Centre.find(w, p).fx.get("kw", 0.0) + YARD

# ---------- one building ----------

static func _slow(t: float) -> float:
	return 1.0 if t <= WARM else lerpf(1.0, 0.55, clampf((t - WARM) / (HOT - WARM), 0.0, 1.0))

## Works out one building. it: kW of the machines in it.
## {it, house, cooling, loss, need, supply, work, temp, cooled, heat, able, pue, halls: [...]}
static func building(w: Dictionary, fx: Dictionary, region: String, it: float, away := 0.0, day := -1) -> Dictionary:
	var out_t: float = outside(region, day) if day >= 0 else CLIMATE[region].mean as float
	var calm := REST + clampf((out_t - REST) * 0.3, -2.0, 5.0)
	var better: float = 1.0 + Rnd.effect(w, "cooling")
	# cool air from outside does part of the work for nothing
	var free: float = clampf((19.0 - out_t) / 16.0, 0.0, 0.75) if Rnd.effect(w, "outside_air") > 0.0 or CLIMATE[region].get("open", false) else 0.0
	var loads := away
	for h in fx.get("halls", []):
		loads += h.load
	var halls := []
	var asked := 0.0 # kW of heat that the chillers should take
	for h in fx.get("halls", []):
		var share: float = it * h.load / maxf(1.0, loads)
		var x := {"id": h.id, "m2": h.m2, "load": h.load, "it": share, "heat": share + h.m2 * LIGHT, "suppress": h.suppress}
		# liquid takes the heat straight from the chips, most of it at least
		var chips: float = share * h.bath / maxf(1.0, h.load) + minf(share * (1.0 - h.bath / maxf(1.0, h.load)) * 0.85, h.liquid)
		x["liquid"] = chips
		# air: what the units can do in a room of this size, and what fits through the racks
		var cover: float = clampf(h.cover / maxf(1.0, h.m2), 0.0, 1.0)
		var unit: float = h.air * (0.55 + 0.45 * cover)
		var fits: float = maxf(1.0, h.load - h.bath) * PER_RACK * (1.5 if h.row > 0.0 else 1.0) * (1.3 if h.contain > 0.0 else 1.0)
		if h.contain > 0.0:
			unit *= 1.2
		x["limit"] = fits
		x["air"] = minf(unit, fits)
		x["cop"] = h.cop * (1.12 if h.contain > 0.0 else 1.0)
		x["lack"] = clampf(x.heat - chips - x.air, 0.0, fits - x.air)
		x["loss"] = LOSS * h.m2
		asked += x.lack
		halls.append(x)
	var plant: float = minf(1.0, fx.get("chilled", 0.0) / asked) if asked > 0.0 else 0.0
	var tower: float = clampf(fx.get("tower", 0.0) * 2400.0 / maxf(1.0, fx.get("chilled", 0.0)), 0.0, 1.0)
	var drawn := 0.0
	var done := away
	var warm := 0.0
	var heat := 0.0
	var able := 0.0
	var run_it := it * away / maxf(1.0, loads)
	for x in halls:
		x["chilled"] = x.lack * plant
		var can: float = x.liquid + x.air + x.chilled
		# machines switch themselves off before the room gets hotter than HOT
		var rest: float = x.heat - x.it
		var run: float = clampf((can + (HOT - calm - 2.0) * x.loss - rest) / maxf(0.001, x.it), 0.0, 1.0) if x.it > 0.0 else 1.0
		var now: float = rest + x.it * run
		x["temp"] = calm + 2.0 * clampf(now / maxf(0.001, can), 0.0, 1.0) + maxf(0.0, now - can) / maxf(0.001, x.loss)
		x["run"] = run
		x["work"] = run * _slow(x.temp)
		x["can"] = can
		var by_air: float = clampf(now - x.liquid - x.chilled, 0.0, x.air)
		drawn += (by_air / x.cop + x.chilled / (5.0 * (1.0 + 0.35 * tower)) * minf(1.0, now / maxf(0.001, x.heat)) + minf(x.liquid, now) / 14.0) / better * (1.0 - free)
		done += x.load * x.work
		run_it += x.it * run
		heat += x.heat
		able += minf(x.heat, can + x.loss * 5.0) # a few cards warm a room no more than people do
		warm = maxf(warm, x.temp)
	var o := {"it": run_it, "house": 0.0, "cooling": drawn, "loss": run_it * 0.05, "halls": halls, "temp": warm if halls else calm, "heat": heat, "outside": out_t,
		"cooled": able / heat if heat > 0.0 else 1.0, "work": done / loads if loads > 0.0 else 1.0, "supply": 0.0, "plant": fx.get("chilled", 0.0), "lit": 1.0}
	o["house"] = fx.get("m2", 0.0) * HOUSE
	o["need"] = o.it + o.cooling + o.loss + o.house
	o["draw"] = o.need
	o["pue"] = (o.it + o.cooling + o.loss) / o.it if o.it > 0.01 else 0.0
	return o

# ---------- all buildings together ----------

static var _key := 0
static var _memo := {}

## Everything about today, worked out once and kept until something changes.
## {places: {place: building()}, work, temp, draw, it, cooled}
static func state(w: Dictionary) -> Dictionary:
	var sites := []
	for s in w.infra.sites:
		sites.append([s.id, s.ready, s.region, s.get("fx", {}).get("sig", 0), s.get("let_kw", 0.0)])
	var key := hash([w.day, w.infra.gpus, w.infra.broken, w.infra.servers, w.infra.get("mode", ""), w.campus.fx.get("sig", 0), w.infra.office, w.co.region, sites, w.rnd.done.size(), w.energy.util, w.energy.extra, w.staff.size(), Era.start])
	if key == _key and not _memo.is_empty():
		return _memo
	var it := machines(w)
	var placed := Centre.placed(w)
	var n := maxf(1.0, Infra.cards(w))
	var out := {"places": {}, "work": 0.0, "temp": 0.0, "draw": 0.0, "it": 0.0, "cooled": 1.0}
	var here := Centre.in_office(w)
	for p in [0] + Centre.open(w).map(func(s): return int(s.id)):
		var part: float = placed.get(p, 0) / n if Infra.cards(w) > 0 else (1.0 if p == 0 else 0.0)
		var o: Dictionary
		if p == 0:
			o = building(w, w.campus.fx, w.co.region, it * part, float(w.campus.away.racks), int(w.day))
			o.house += here * PERSON
			o = _limit(o, line(w))
		else:
			var s := Centre.find(w, p)
			o = building(w, s.fx, clime(s), it * part + s.get("let_kw", 0.0) * DUTY, 0.0, int(w.day))
			o = _limit(o, feed(w, p))
		out.places[p] = o
		out.work += part * o.work
		out.temp = maxf(out.temp, o.temp)
		out.draw += o.draw
		out.it += o.it
		out.cooled = minf(out.cooled, o.cooled)
	_key = key
	_memo = out
	return out

## More than the line carries: some racks go dark.
static func _limit(o: Dictionary, supply: float) -> Dictionary:
	o.supply = supply
	o.need = o.it + o.cooling + o.loss + o.house
	if o.need > supply and o.it > 0.0:
		o.lit = clampf((supply - o.house) / maxf(0.001, o.need - o.house), 0.0, 1.0)
		for k in ["it", "cooling", "loss"]:
			o[k] *= o.lit
		o.work *= o.lit
	o["draw"] = o.it + o.cooling + o.loss + o.house
	return o

static func place(w: Dictionary, id: int) -> Dictionary:
	return state(w).places.get(id, {})

## How much of its speed the company's own hardware reaches with its cooling and power.
static func work(w: Dictionary) -> float:
	return state(w).work if Infra.cards(w) > 0 else 1.0

## Wear by heat, 0..1.
static func strain(w: Dictionary) -> float:
	return clampf((state(w).temp - 25.0) / (HOT - 25.0), 0.0, 1.0) if Infra.cards(w) > 0 else 0.0

# ---------- would it still work? ----------

## The company with other cards, everything busy, on a warm day: "" or what goes wrong.
## most: how warm a room may get. Cards are sold up to STOP; what the company builds aims at WARM.
static func trouble_with(w: Dictionary, gpus: Dictionary, most := STOP) -> Array:
	var key := hash([most, gpus, w.infra.broken, w.infra.servers, w.infra.get("mode", ""), w.campus.fx.get("sig", 0), w.campus.away, w.infra.office, w.co.region, w.infra.sites.map(func(s): return [s.id, s.ready, s.region, s.get("fx", {}).get("sig", 0), s.get("let_kw", 0.0)]), w.rnd.done.size(), w.energy.extra, w.staff.size(), T.lang])
	if not _asked.has(key):
		if _asked.size() > 400:
			_asked.clear()
		_asked[key] = _trouble(w, gpus, most)
	return _asked[key]

static var _asked := {} # the hardware screen asks for every card on the market, again and again

static func _trouble(w: Dictionary, gpus: Dictionary, most: float) -> Array:
	var v: Dictionary = w.duplicate()
	v.infra = w.infra.duplicate()
	v.infra.gpus = gpus
	v.energy = w.energy.duplicate()
	v.energy.util = 1.0
	var all := 0
	for k in gpus:
		all += int(gpus[k])
	if all <= 0:
		return []
	var it := machines(v, true)
	var placed := Centre.placed(v)
	for p in placed:
		if int(placed[p]) <= 0:
			continue
		var fx: Dictionary = w.campus.fx if p == 0 else Centre.find(w, p).fx
		var region: String = w.co.region if p == 0 else clime(Centre.find(w, p))
		var o := building(v, fx, region, it * placed[p] / float(all) + (Centre.find(w, p).get("let_kw", 0.0) * DUTY if p != 0 else 0.0), float(w.campus.away.racks) if p == 0 else 0.0)
		var where := {"place": Centre.title(w, p)}
		if o.temp > most:
			return ["{place}: the cards would give off {heat} kW of heat, and the cooling there takes {can}. Build more cooling first.", where.merged({"heat": T.kw(o.heat), "can": T.kw(o.heat * o.cooled)}), p, "cooling"]
		var has := feed(w, p)
		if o.need + (Centre.in_office(w) * PERSON if p == 0 else 0.0) > has:
			return ["{place}: that would need {need} kW, and the power line there carries {has}. Make it stronger first.", where.merged({"need": T.kw(o.need), "has": T.kw(has)}), p, "power"]
	return []

# ---------- sun, batteries and the bill ----------

static func effect_solar(w: Dictionary) -> float:
	return 1.0 + Rnd.effect(w, "solar")

## One day of a building's energy, in kWh. day < 0: an ordinary day.
static func flows(w: Dictionary, p: int, day := -1) -> Dictionary:
	var o := place(w, p)
	var fx: Dictionary = w.campus.fx if p == 0 else Centre.find(w, p).fx
	var region: String = w.co.region if p == 0 else clime(Centre.find(w, p))
	var load: float = o.draw
	var panels: float = fx.get("kwp", 0.0) * sun(region, day) * 0.85 * effect_solar(w) * (0.25 if day >= 0 and weather(region, day) == "snow" else 1.0) # snow lies on them
	var turbines: float = fx.get("wind", 0.0) * 24.0 * wind(region, day)
	var sunlit: float = Ai.SITES[Centre.find(w, p).kind].get("sunlit", 0.0) if p != 0 and Ai.SITES.has(Centre.find(w, p).get("kind", "")) else 0.0
	var steady: float = (fx.get("steady", 0.0) + sunlit) * 24.0
	var by_day := load * SUN_HOURS
	var by_night := load * (24.0 - SUN_HOURS)
	# what blows and burns all day is used first
	var flat := turbines + steady
	var d := minf(by_day, flat * SUN_HOURS / 24.0)
	var n := minf(by_night, flat * (24.0 - SUN_HOURS) / 24.0)
	var straight := minf(by_day - d, panels)
	var spare := flat + panels - d - n - straight
	var keep: float = fx.get("kwh", 0.0)
	var charge := minf(spare, keep)
	var back := minf(charge * (0.88 + Rnd.effect(w, "battery")), by_night - n)
	# with a night tariff the rest of the battery buys cheap and uses it when energy is expensive
	var shift := 0.0
	if p == 0 and w.energy.tariff == "night" or Rnd.effect(w, "trade") > 0.0:
		shift = minf(keep - charge, maxf(0.0, by_day - d - straight))
	return {"load": load * 24.0, "panels": panels, "turbines": turbines, "steady": steady, "used": d + n + straight + back, "stored": charge, "back": back, "sold": 0.0 if sunlit > 0.0 else spare - charge, "shift": shift, "grid": load * 24.0 - d - n - straight - back}

## The market price of a kilowatt hour in a region today.
static func market(w: Dictionary, region: String) -> float:
	return PRICE * C.REGIONS[region].energy * w.energy.index * World.mod(w, "energy") * w.cfg.costs

## What a kilowatt hour from the grid costs in one building.
static func price(w: Dictionary, p: int) -> float:
	if p == 0:
		var t: Dictionary = TARIFFS[w.energy.tariff]
		if w.energy.tariff == "night":
			var night := 0.45 if not night_only(w) else 0.85
			return market(w, w.co.region) * (t.day * (1.0 - night) + t.night * night)
		return w.energy.rate if t.has("locked") else market(w, w.co.region) * t.factor
	var region: String = Centre.find(w, p).region
	var sum := 0.0
	var kw := 0.0
	for d in lines(w, region):
		sum += d.rate * d.kw
		kw += d.kw
	return sum / kw if kw > 0.0 else market(w, region) * 1.2

static func night_only(w: Dictionary) -> bool:
	return w.programs.any(func(x): return x.stage == "training" and x.design.get("when", "always") == "night")

## Agreements with the grid operator that are in force in a region.
static func lines(w: Dictionary, region: String, planned := false) -> Array:
	return w.energy.deals.filter(func(d): return d.kind == "grid" and d.region == region and (planned or int(w.day) >= int(d.ready)))

static func booked(w: Dictionary, region: String, planned := false) -> float:
	return lines(w, region, planned).reduce(func(s, d): return s + d.kw, 0.0)

## kW the company's buildings in a region were promised.
static func promised(w: Dictionary, region: String) -> float:
	return w.infra.sites.filter(func(s): return s.region == region).reduce(func(s, x): return s + Ai.SITES[x.kind].kw, 0.0)

## The whole company's energy and money for one day. day < 0: an ordinary day.
## {load, own, stored, sold, grid, cost, income, green, by: {place: flows}}
static func bill(w: Dictionary, day := -1) -> Dictionary:
	var out := {"load": 0.0, "own": 0.0, "stored": 0.0, "sold": 0.0, "grid": 0.0, "cost": 0.0, "income": 0.0, "green": 0.0, "saved": 0.0, "by": {}}
	var regions := {}
	var feed: float = FEED + Rnd.effect(w, "trade")
	for p in state(w).places:
		var f := flows(w, p, day)
		var each := price(w, p)
		var cost: float = f.grid * each
		var region: String = w.co.region if p == 0 else Centre.find(w, p).region
		if p == 0 and w.energy.tariff == "night":
			cost -= f.shift * market(w, region) * (TARIFFS.night.day - TARIFFS.night.night / 0.88)
		elif f.shift > 0.0:
			cost -= f.shift * each * Rnd.effect(w, "trade")
		if p != 0: # above what was agreed it gets expensive
			var over: float = maxf(0.0, f.grid / 24.0 - maxf(0.0, booked(w, region) - regions.get(region, 0.0)))
			regions[region] = regions.get(region, 0.0) + f.grid / 24.0
			cost += over * 24.0 * each * (OVER - 1.0)
		out.by[p] = f
		out.load += f.load
		out.own += f.used
		out.stored += f.stored
		out.sold += f.sold
		out.grid += f.grid
		out.cost += cost
		out.saved += f.used * each
		out.income += f.sold * market(w, region) * feed
	# parks and partners feed the grid; what they give is taken off the bill
	var far := 0.0
	var fixed := 0.0
	for x in w.energy.parks:
		if int(w.day) >= int(x.ready):
			far += x.kw * (sun(x.region, day) * 0.85 * effect_solar(w) if x.kind == "sun" else 24.0 * wind(x.region, day) * 1.3)
			fixed += PARKS[x.kind].month / 30.0 * w.cfg.costs
	out["parks"] = far
	var bought := 0.0
	for d in w.energy.deals:
		if d.kind == "grid" and int(w.day) >= int(d.ready):
			fixed += d.kw * d.month / 30.0
		elif d.kind == "partner":
			bought += d.kw * 24.0
			fixed += d.kw * 24.0 * d.rate
	out["partner"] = bought
	var mean: float = out.cost / out.grid if out.grid > 0.0 else market(w, w.co.region)
	var taken := minf(out.grid, far + bought)
	out.cost += fixed - taken * mean
	out.saved += minf(out.grid, far) * mean
	out.income += (far + bought - taken) * market(w, w.co.region) * feed * 0.8
	var green: float = out.own + taken + (out.by[0].grid if TARIFFS[w.energy.tariff].get("green", false) and out.by.has(0) else 0.0)
	out.green = clampf(green / out.load, 0.0, 1.0) if out.load > 0.0 else 0.0
	out["fixed"] = fixed
	# somebody nearby pays for the warmth
	if Rnd.effect(w, "reuse") > 0.0:
		out["warmth"] = state(w).it * 24.0 * 0.018 * w.cfg.costs
		out.income += out.warmth
	return out

static func month_cost(w: Dictionary) -> float:
	if not w.has("campus") or not w.has("energy"): # a save of an early version, on its way to today's
		return 0.0
	return bill(w).cost * HOURS / 24.0

static func month_income(w: Dictionary) -> float:
	return bill(w).income * HOURS / 24.0

# ---------- what the player signs and builds ----------

static func tariff_open(w: Dictionary, id: String) -> bool:
	return TARIFFS.has(id) and int(TARIFFS[id].stage) <= int(w.co.stage) and Era.open(TARIFFS[id])

## Leaving a contract early costs a fifth of what is left of it.
static func leave_fee(w: Dictionary) -> float:
	var left := maxi(0, int(w.energy.until) - int(w.day))
	return roundf(left / 30.0 * bill(w).by[0].grid * 30.0 * price(w, 0) * 0.2) if left > 0 else 0.0

static func set_tariff(w: Dictionary, id: String) -> String:
	if not tariff_open(w, id):
		return "That contract isn't offered to your company yet."
	if id == w.energy.tariff and int(w.energy.until) - int(w.day) > 60:
		return "You already have that contract."
	var fee := leave_fee(w) if id != w.energy.tariff else 0.0
	if not Fin.can_pay(w, fee):
		return "There isn't enough cash for that."
	if fee > 0.0:
		Fin.post(w, "fees", -fee)
		Fin.record(w, "fees", -fee, "An electricity contract was ended early")
	var t: Dictionary = TARIFFS[id]
	w.energy.tariff = id
	w.energy.rate = market(w, w.co.region) * t.factor
	w.energy.until = int(w.day) + int(t.days) if int(t.days) > 0 else 0
	World.news(w, "finance", "New electricity contract: {name}.", {"name": "=" + t.name})
	return ""

static func grid_problem(w: Dictionary, id: String, region: String) -> String:
	if not GRID.has(id) or not C.REGIONS.has(region):
		return "Choose a different place."
	var g: Dictionary = GRID[id]
	if int(g.stage) > int(w.co.stage):
		return "That contract isn't offered to your company yet."
	if not w.infra.regions.has(region):
		return "Open an office in that region first."
	if w.co.reputation < g.get("rep", 0.0):
		return "The region wants to know your company better first: it needs more reputation."
	if not Fin.can_pay(w, g.setup * w.cfg.costs):
		return "There isn't enough cash for that."
	return ""

## The agreement every data centre needs before its building starts.
static func sign_grid(w: Dictionary, id: String, region: String) -> String:
	var err := grid_problem(w, id, region)
	if err != "":
		return err
	var g: Dictionary = GRID[id]
	var cost: float = g.setup * w.cfg.costs
	Fin.post(w, "fees", -cost)
	Fin.record(w, "fees", -cost, "Power line: {name}, {region}", {"name": "=" + g.name, "region": "=" + C.REGIONS[region].name})
	w.energy.deals.append({"id": World.id(w), "kind": "grid", "type": id, "region": region, "kw": g.kw, "month": g.month * w.cfg.costs, "rate": market(w, region) * g.factor, "ready": int(w.day) + int(g.wait), "until": int(w.day) + int(g.wait) + GRID_YEARS * 365})
	World.news(w, "finance", "The grid operator promises {kw} kW in the region {region}. The line is up in {days} days.", {"kw": T.num(g.kw), "region": "=" + C.REGIONS[region].name, "days": int(g.wait)})
	World.timeline(w, "Agreement with the grid operator: {kw} kW, {region}", {"kw": T.num(g.kw), "region": "=" + C.REGIONS[region].name})
	return ""

static func partner_problem(w: Dictionary, id: String, kw: float) -> String:
	if not PARTNER.has(id):
		return "Choose a different place."
	var x: Dictionary = PARTNER[id]
	if int(x.stage) > int(w.co.stage) or not Era.open(x):
		return "That contract isn't offered to your company yet."
	if kw < 10.0:
		return "A park sells at least 10 kW."
	if kw > state(w).draw * 1.5 + 100.0:
		return "That is far more than your company uses."
	return ""

static func sign_partner(w: Dictionary, id: String, kw: float) -> String:
	var err := partner_problem(w, id, kw)
	if err != "":
		return err
	var x: Dictionary = PARTNER[id]
	w.energy.deals.append({"id": World.id(w), "kind": "partner", "type": id, "region": w.co.region, "kw": kw, "rate": market(w, w.co.region) * x.factor, "ready": int(w.day), "until": int(w.day) + int(x.years) * 365})
	World.fame(w, 1.0)
	World.news(w, "finance", "A park sells {kw} kW to the company for {years} years.", {"kw": T.num(kw), "years": int(x.years)})
	return ""

static func park_problem(w: Dictionary, id: String, region: String) -> String:
	if not PARKS.has(id) or not w.infra.regions.has(region):
		return "Open an office in that region first."
	var x: Dictionary = PARKS[id]
	if int(x.stage) > int(w.co.stage) or not Era.open(x):
		return "That opens at a later company stage."
	if not Fin.can_pay(w, x.price * w.cfg.costs):
		return "There isn't enough cash for that."
	return ""

static func build_park(w: Dictionary, id: String, region: String) -> String:
	var err := park_problem(w, id, region)
	if err != "":
		return err
	var x: Dictionary = PARKS[id]
	var cost: float = x.price * w.cfg.costs
	Fin.buy_asset(w, "building", cost, 240)
	Fin.record(w, "equipment", -cost, "{name}, {region}", {"name": "=" + x.name, "region": "=" + C.REGIONS[region].name})
	w.energy.parks.append({"id": World.id(w), "kind": id, "kw": x.kw, "region": region, "ready": int(w.day) + int(x.wait)})
	World.news(w, "company", "Building started: {thing}, {region}", {"thing": "=" + x.name, "region": "=" + C.REGIONS[region].name})
	return ""

static func line_cost(w: Dictionary, kw: float) -> float:
	return kw * LINE_KW * w.cfg.costs

## A stronger power line for the office.
static func grow_line(w: Dictionary, kw: float) -> String:
	if kw <= 0.0:
		return "Choose how many to buy."
	if not Fin.can_pay(w, line_cost(w, kw)):
		return "There isn't enough cash for that."
	Fin.buy_asset(w, "building", line_cost(w, kw), 180)
	Fin.record(w, "equipment", -line_cost(w, kw), "A stronger power line for the office")
	w.energy.extra += kw
	return ""

static func set_mode(w: Dictionary, id: String) -> String:
	if not MODES.has(id):
		return "Choose how hard the cards work."
	w.infra["mode"] = id
	return ""

# ---------- cooling and power by themselves ----------

## Units that could help in a room, the best first.
static func _helpers(w: Dictionary, rack_kw: float) -> Array:
	var out := []
	for k in ["cdu", "inrow", "cooling", "ac"]:
		var i: Dictionary = Build.ITEMS[k]
		if int(i.get("stage", 0)) <= int(w.co.stage) and Era.open(i) and (not i.has("topic") or w.rnd.done.has(i.topic)):
			out.append(k)
	if rack_kw < PER_RACK * 0.8 and out.has("cdu"):
		out.erase("cdu")
		out.append("cdu")
	return out

## A plan with enough cooling and power for these cards, or {} when there is no space for it.
static func fitted(w: Dictionary, p: int, gpus: Dictionary) -> Dictionary:
	var plan := Centre.plan(w, p)
	var key := [p, gpus, hash(plan), hash(w.infra.gpus), hash(w.energy), int(w.day), int(w.co.stage)].hash()
	if key == _fit_key: # the price was asked for a moment ago
		return _fit.duplicate(true)
	var c := _fitted(w, p, gpus, false)
	if c.is_empty() or Campus.trouble_ways(c): # the quick way found no space: look at the whole building after each step
		c = _fitted(w, p, gpus, true)
	_fit_key = key
	_fit = c.duplicate(true)
	return c

static var _fit_key := 0
static var _fit := {}

static func _fitted(w: Dictionary, p: int, gpus: Dictionary, strict: bool) -> Dictionary:
	var v: Dictionary = w.duplicate()
	v.infra = w.infra.duplicate(true)
	v.infra.gpus = gpus
	v.campus = w.campus.duplicate(true)
	v.energy = w.energy.duplicate(true)
	v.energy.extra = 1e9
	var c: Dictionary = v.campus if p == 0 else Centre.find(v, p).plan
	var memo := {}
	for round_ in 60:
		var t := trouble_with(v, gpus, WARM)
		if t.is_empty() or int(t[2]) != p:
			return c
		var fx: Dictionary = v.campus.fx if p == 0 else Centre.find(v, p).fx
		var done := false
		if t[3] == "power":
			for r in c.rooms:
				if not done and r.kind == "power":
					done = _put(c, r, "trafo", memo, strict)
			if not done and int(w.co.stage) >= 3:
				done = _outside(c, "substation")
				memo.erase("m") # the map doesn't know of it
		else:
			var o := building(v, fx, w.co.region if p == 0 else clime(Centre.find(v, p)), machines(v, true) * Centre.placed(v)[p] / maxf(1.0, Infra.cards(v)) + (Centre.find(v, p).get("let_kw", 0.0) * DUTY if p != 0 else 0.0), float(v.campus.away.racks) if p == 0 else 0.0)
			var list: Array = o.halls.duplicate()
			list.sort_custom(func(a, b): return a.temp > b.temp)
			for h in list:
				if h.temp <= WARM:
					break
				var lack: float = maxf(1.0, h.heat - h.can)
				for k in _helpers(w, h.it / maxf(1.0, h.load)):
					var i: Dictionary = Build.ITEMS[k]
					var room := Campus.room(c, int(h.id))
					var put := 0
					for n in clampi(ceili(lack / maxf(i.get("air", 0.0) * 0.75, i.get("liquid", 0.0))), 1, 12):
						if not _put(c, room, k, memo, strict):
							break
						put += 1
					if put > 0:
						done = true
						break
		if not done: # no space for more: good enough, or not
			t = trouble_with(v, gpus)
			return {} if not t.is_empty() and int(t[2]) == p else c
		if p == 0:
			v.campus.fx = Campus.measure(c)
		else:
			Centre.settle(Centre.find(v, p))
	return {}

## Puts a thing somewhere into a room. `memo` remembers the map and, for each room and thing, where the
## search stopped: places that didn't work before won't work later, when there is even less space.
static func _put(c: Dictionary, r: Dictionary, kind: String, memo := {}, strict := true) -> bool:
	if not memo.has("m"):
		memo["m"] = Campus.map(c)
	var key := [int(r.id), kind]
	var tries := 0 # places that would block somebody's way
	var n: int = r.cells.size()
	for k in range(memo.get(key, 0), n * 4):
		var cell: Vector3i = r.cells[k % n]
		if Campus.place(c, kind, cell.x, cell.z, k / n, 99, memo.m, int(r.floor)) != "":
			continue
		if (not strict and _walk_around(c, memo.m, kind, cell, k / n)) or ((strict or tries < 4) and Campus.trouble_ways(c).is_empty()):
			memo[key] = k + 1
			return true
		c.items.pop_back()
		memo["m"] = Campus.map(c)
		tries += 1
		if tries >= 24:
			break
	memo[key] = n * 4
	return false

## Can people still walk around a thing that was just put down, from any side of it to any other?
## Then nobody's way through the building was cut.
static func _walk_around(c: Dictionary, m: Dictionary, kind: String, at: Vector3i, rot: int) -> bool:
	var ring := {}
	for x in Campus.cells_of(kind, at.x, at.z, at.y, rot):
		for dx in [-1, 0, 1]:
			for dz in [-1, 0, 1]:
				var n := Vector3i(x.x + dx, x.y, x.z + dz)
				if m.room.has(n) and not m.solid.has(n):
					ring[n] = true
	if ring.is_empty():
		return false
	var first: Vector3i = ring.keys()[0]
	var seen := {first: true}
	var stack := [first]
	while stack:
		var cell: Vector3i = stack.pop_back()
		for d in Campus.DIRS:
			var n: Vector3i = cell + d
			if ring.has(n) and not seen.has(n) and Campus.passes(c, m, cell, n):
				seen[n] = true
				stack.append(n)
	if seen.size() < ring.size():
		return false
	# and nothing close by was cut off from the people who use it
	var near := {c.items[-1].id: true}
	for x in Campus.cells_of(kind, at.x, at.z, at.y, rot):
		for dx in range(-2, 3):
			for dz in range(-2, 3):
				var id: int = m.item.get(Vector3i(x.x + dx, x.y, x.z + dz), 0)
				if id != 0:
					near[id] = true
	var walk := func(cell: Vector3i) -> bool: return m.room.has(cell) and not m.solid.has(cell)
	for i in c.items:
		if near.has(int(i.id)):
			var list := Campus.seats(i)
			if list and not list.any(func(q): return walk.call(q.cell) or Campus.DIRS.any(func(d): return walk.call(q.cell + d) and m.room.get(q.cell + d, 0) == m.room.get(q.cell, -1))):
				return false
	return true

static func _outside(c: Dictionary, kind: String) -> bool:
	var m := Campus.map(c)
	for l in c.land:
		for z in range(l[1] + 1, l[1] + l[3] - 6):
			for x in range(l[0] + 1, l[0] + l[2] - 6, 2):
				if Campus.place(c, kind, x, z, 0, 99, m, 0) == "":
					return true
	return false

## Price of what fitted() adds; -1 when it can't be done.
static func fit_price(w: Dictionary, gpus: Dictionary) -> float:
	var t := trouble_with(w, gpus, WARM)
	if t.is_empty():
		return 0.0
	var p := int(t[2])
	if p == 0 and t[3] == "power":
		return line_cost(w, _missing(w, gpus))
	var c := fitted(w, p, gpus)
	return Campus.bill(w, Centre.plan(w, p), c).total if not c.is_empty() and c.items.size() > Centre.plan(w, p).items.size() else -1.0

static func _missing(w: Dictionary, gpus: Dictionary) -> float:
	var v: Dictionary = w.duplicate()
	v.infra = w.infra.duplicate()
	v.infra.gpus = gpus
	var o := building(v, w.campus.fx, w.co.region, machines(v, true) * Centre.placed(v)[0] / maxf(1.0, Infra.cards(v)), float(w.campus.away.racks))
	return ceilf(maxf(10.0, (o.need + Centre.in_office(w) * PERSON - line(w)) * 1.15) / 10.0) * 10.0

## Builds what is missing, building by building.
static func fit_out(w: Dictionary, gpus: Dictionary) -> String:
	for k in 24:
		var t := trouble_with(w, gpus, WARM)
		if t.is_empty():
			return ""
		var p := int(t[2])
		var err := ""
		if p == 0 and t[3] == "power":
			err = grow_line(w, _missing(w, gpus))
		else:
			var c := fitted(w, p, gpus)
			if c.is_empty():
				err = "There is no space for more cooling in those rooms. Change the building yourself."
			elif c.items.size() == Centre.plan(w, p).items.size():
				break # as cool as it gets
			else:
				err = Campus.build(w, c, p)
		if err != "":
			return err
	return "" if trouble_with(w, gpus).is_empty() else "There is no space for more cooling in those rooms. Change the building yourself."

## The machines move into another office. What cools them comes along, as far as it is needed there;
## panels, batteries and the rest are sold with the old building.
static func move_in(w: Dictionary, old: Dictionary) -> void:
	var machines_of := func(c: Dictionary) -> int: return c.items.filter(func(i): return Campus._asset(i.kind) == "machine").size()
	var c := fitted(w, 0, w.infra.gpus)
	if not c.is_empty():
		w.campus = c
		Campus.settle(w)
	var left: int = machines_of.call(old) - machines_of.call(w.campus)
	if left > 0 and Fin.sale_value(w, "machine", left) > 0.0:
		var got := Fin.sell_asset(w, "machine", left)
		World.news(w, "finance", "Panels, batteries and other machines of the old building were sold for {n}.", {"n": T.money(got)})

# ---------- panels on the roof ----------

static func _panel(w: Dictionary) -> String:
	for k in ["solar_4", "solar_3", "solar_2", "solar"]:
		if Era.open(Build.ITEMS[k]):
			return k
	return "solar"

## A building with panels wherever its roofs are free: {plan, n}
static func _roofed(w: Dictionary, p: int) -> Dictionary:
	var c: Dictionary = Centre.plan(w, p).duplicate(true)
	var m := Campus.map(c)
	var kind := _panel(w)
	var n := 0
	for r in c.rooms:
		var b := Campus.box_of(r)
		for z in range(b.position.y, b.end.y - 1, 2):
			var x := b.position.x
			while x + 3 <= b.end.x:
				if Campus.place(c, kind, x, z, 0, 99, m, int(r.floor) + 1) == "":
					n += 1
					x += 3
				else:
					x += 1
	return {"plan": c, "n": n}

static func roof_offer(w: Dictionary, p: int) -> Dictionary:
	var r := _roofed(w, p)
	if r.n == 0:
		return {"n": 0, "cost": 0.0, "years": 0.0}
	var kind := _panel(w)
	var cost: float = r.n * Build.ITEMS[kind].price
	var region: String = w.co.region if p == 0 else Centre.find(w, p).region
	var year: float = r.n * Build.ITEMS[kind].kwp * CLIMATE[region].sun * 0.85 * effect_solar(w) * 365.0
	var used: float = minf(year, flows(w, p).grid * 365.0 * SUN_HOURS / 24.0)
	return {"n": r.n, "cost": cost, "years": cost / maxf(1.0, used * price(w, p) + (year - used) * market(w, region) * FEED)}

static func cover_roof(w: Dictionary, p: int) -> String:
	var r := _roofed(w, p)
	return Campus.build(w, r.plan, p) if r.n > 0 else "There is no free space on that roof."

## What the chillers of a building could still take from its rooms.
static func spare(o: Dictionary) -> float:
	var free: float = o.plant
	var most := 0.0
	for h in o.halls:
		free -= h.chilled
		most += maxf(0.0, h.limit - h.air - h.chilled)
	return clampf(free, 0.0, most)

## How a plan would do with the cards that stand there now, or with every rack full: building() at full work.
static func preview(w: Dictionary, fx: Dictionary, p: int, full: bool) -> Dictionary:
	var n := Infra.cards(w)
	var each := 0.0
	for k in w.infra.gpus:
		each += card_kw(w, k) * int(w.infra.gpus[k])
	if n > 0:
		each /= n
	else:
		for k in C.GPUS:
			if Infra.gpu_open(w, k) == "":
				each = maxf(each, card_kw(w, k))
	var room: int = Centre.powered(fx) * Build.RACK_CARDS
	var many: int = room if full else mini(room, Centre.placed(w).get(p, 0))
	var region: String = w.co.region if p == 0 else clime(Centre.find(w, p))
	return building(w, fx, region, many * each * 1.06 + (Centre.find(w, p).get("let_kw", 0.0) * DUTY if p != 0 else 0.0), 0.0)

# ---------- time ----------

static func daily(w: Dictionary) -> void:
	_storms(w)
	# how busy the company's own machines are
	var busy := 0.0
	if Infra.owned_cu(w) > 0.0:
		var s := Infra.split(w)
		var all: float = maxf(0.01, s.capacity)
		busy = clampf(s.serving / all, 0.0, 1.0)
		if Rnd.training_wanted(w):
			busy = maxf(busy, 0.45 if night_only(w) else 1.0)
		elif w.infra.get("rent_out", false):
			busy = maxf(busy, 0.75)
	w.energy.util = snappedf(lerpf(w.energy.util, busy, 0.2), 0.001)
	var b := bill(w, int(w.day))
	var m: Dictionary = w.energy.month
	m.kwh += b.load
	m.own += b.own + b.parks
	m.sold += b.sold
	m.cost += b.cost
	m.income += b.income
	m.green += b.green * b.load
	w.energy.total_own += b.own + b.parks
	Fin.post(w, "power", -b.cost)
	Fin.post(w, "energy_sales", b.income)
	for d in w.energy.deals.duplicate():
		if d.kind == "grid" and int(w.day) == int(d.ready):
			World.news(w, "infra", "The power line in the region {region} is connected: {kw} kW.", {"region": "=" + C.REGIONS[d.region].name, "kw": T.num(d.kw)})
		if int(w.day) >= int(d.until):
			if d.kind == "grid": # nobody turns off the light: it goes on, at today's price
				d.rate = market(w, d.region) * GRID[d.type].factor * 1.08
				d.until = int(w.day) + 365
				World.news(w, "alert", "The agreement for the power line in the region {region} was extended by a year, at today's price.", {"region": "=" + C.REGIONS[d.region].name})
			else:
				w.energy.deals.erase(d)
				World.news(w, "alert", "The agreement with a partner park has ended: {kw} kW.", {"kw": T.num(d.kw)})
	for x in w.energy.parks:
		if int(w.day) == int(x.ready):
			World.news(w, "company", "The new building is open: {thing}, {region}.", {"thing": "=" + PARKS[x.kind].name, "region": "=" + C.REGIONS[x.region].name})
			Progress.award(w, "power")
	if int(w.energy.until) > 0 and int(w.day) >= int(w.energy.until):
		w.energy.tariff = "flex"
		w.energy.until = 0
		World.news(w, "alert", "The electricity contract has ended. The price follows the market now.", {})
	if b.own > 5.0 and b.own >= b.load * 0.999:
		Progress.award(w, "own_power")

## A storm may tear down a power line. Whoever has batteries and a generator hardly notices.
static func _storms(w: Dictionary) -> void:
	for r in w.infra.regions:
		if weather(r, int(w.day)) == "storm" and R.chance(w, 0.022 * w.cfg.events):
			var hours := R.between(w, 2.0, 34.0)
			var hit := Ops.blackout(w, r, hours)
			if hit > 0:
				World.news(w, "alert", "A storm cut the power in {region} for {n} hours. Our machines went dark.", {"region": "=" + C.REGIONS[r].name, "n": roundi(hours)})
			elif Ops.places(w).any(func(p): return Ops.region_of(w, p) == r and (Centre.placed(w).get(p, 0) > 0)):
				World.news(w, "infra", "A storm cut the power in {region} for {n} hours. Our machines ran on.", {"region": "=" + C.REGIONS[r].name, "n": roundi(hours)})

static func monthly(w: Dictionary) -> void:
	var e: Dictionary = w.energy
	e.index = clampf(e.index + (1.0 - e.index) * 0.12 + R.normal(w) * 0.055, 0.65, 1.7)
	var m: Dictionary = e.month
	var s := state(w)
	e.history.append({"day": w.day, "kwh": m.kwh, "own": m.own, "sold": m.sold, "cost": m.cost, "income": m.income, "price": market(w, w.co.region), "temp": s.temp, "green": m.green / m.kwh if m.kwh > 0.0 else 0.0})
	if e.history.size() > 120:
		e.history.pop_front()
	if Infra.cards(w) >= 200 and s.temp < 25.0:
		Progress.award(w, "cool_head")
	if m.kwh > 500.0: # people notice where the energy comes from
		World.fame(w, 0.5 * m.green / m.kwh)
	for k in m:
		m[k] = 0.0

## A hot room can burn. Suppression puts a fire out before it spreads.
static func weekly(w: Dictionary) -> void:
	if Infra.cards(w) == 0:
		return
	for p in state(w).places:
		for h in place(w, p).halls:
			if h.temp <= 34.0 or h.it < 1.0:
				continue
			if not R.chance(w, 0.012 * (h.temp - 34.0) / 8.0 * w.cfg.events):
				continue
			var kinds: Array = w.infra.gpus.keys().filter(func(k): return int(w.infra.gpus[k]) > Infra.broken(w, k))
			if kinds.is_empty():
				return
			var k: String = kinds[0]
			var n: int = mini(int(w.infra.gpus[k]) - Infra.broken(w, k), 1 + int(h.load * Build.RACK_CARDS * (0.02 if h.suppress > 0 else 0.25) * R.f(w)))
			w.infra.broken[k] = Infra.worn(w, k) + n
			World.news(w, "alert", "Fire in a hot server room: {n} × {thing} damaged. {how}", {"n": n, "thing": "=" + C.GPUS[k].name, "how": "=The gas put it out at once." if h.suppress > 0 else "=Nothing there could put it out."})
			World.fame(w, -1.0)

## For companies of earlier versions: agreements for what they already run, and enough
## cooling and power in the buildings that stand, as a present.
static func adopt(w: Dictionary) -> void:
	w["energy"] = fresh()
	w.energy.rate = PRICE
	for s in w.infra.sites:
		if booked(w, s.region, true) < promised(w, s.region):
			var size := "small"
			for k in GRID:
				size = k
				if GRID[k].kw >= promised(w, s.region) * 1.5:
					break
			var g: Dictionary = GRID[size]
			w.energy.deals.append({"id": World.id(w), "kind": "grid", "type": size, "region": s.region, "kw": g.kw, "month": g.month * w.cfg.costs, "rate": PRICE * C.REGIONS[s.region].energy * w.cfg.costs * g.factor, "ready": int(w.day), "until": int(w.day) + GRID_YEARS * 365})
	for k in 40:
		var t := trouble_with(w, w.infra.gpus)
		if t.is_empty():
			return
		var p := int(t[2])
		if p == 0 and t[3] == "power":
			w.energy.extra += _missing(w, w.infra.gpus)
			continue
		var c := Centre.plan(w, p)
		var gift: Dictionary = c.get_or_add("gift", {"cool": 0.0, "kw": 0.0})
		if t[3] == "power":
			gift.kw += 800.0 + gift.kw
		else:
			gift.cool += 100.0 + gift.cool
		if p == 0:
			w.campus.fx = Campus.measure(c)
		else:
			Centre.settle(Centre.find(w, p))

## The part of last month's electricity that was clean: from the company's own plants, or bought as such.
static func clean_part(w: Dictionary) -> float:
	return clampf(w.energy.history[-1].get("green", 0.0), 0.0, 1.0) if w.energy.history else 0.0
