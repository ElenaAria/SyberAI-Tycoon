class_name Arena
extends RefCounted
## Four times a year eight models meet on a stage: quarter finals, semi finals
## and a final, five questions in each match, in front of everybody.

const SIZE := 8
const ROUNDS := 5
const CUPS := [
	{"name": "Cup of the Mind", "dims": ["reasoning", "math", "knowledge", "coding", "reasoning"]},
	{"name": "Cup of Words", "dims": ["english", "languages", "context", "instruction", "knowledge"]},
	{"name": "Cup of Work", "dims": ["enterprise", "industry", "coding", "instruction", "math"]},
	{"name": "Cup of Everything", "dims": ["media", "reasoning", "languages", "coding", "knowledge"]},
]
const STYLES := {
	"calm": {"name": "Careful", "risk": 0.55, "gain": -0.6, "text": "Few mistakes, few surprises. Good when you are the better one."},
	"even": {"name": "As it is", "risk": 1.0, "gain": 0.0, "text": "It answers the way it always does."},
	"wild": {"name": "Daring", "risk": 1.9, "gain": -0.3, "text": "Brilliant or terrible. Good against somebody stronger."},
}

static func fresh() -> Dictionary:
	return {"next": 200, "cup": 0, "model": 0, "style": "even", "now": {}, "past": [], "won": 0, "told": 0}

static func of(w: Dictionary) -> Dictionary:
	return w.get_or_add("arena", fresh())

static func fee(w: Dictionary) -> float:
	return roundf(maxf(2000.0, Market.world_income(w) * 0.00025) * w.cfg.costs / 500.0) * 500.0

static func prize(w: Dictionary) -> float:
	return fee(w) * 14.0

static func enter(w: Dictionary, model: int) -> String:
	if int(w.day) < 120 or Rnd.model(w, model).is_empty() or Rnd.model(w, model).retired:
		return "Choose one of your models."
	if int(of(w).model) != 0:
		of(w).model = model
		return ""
	if not Fin.can_pay(w, fee(w)):
		return "There isn't enough cash for that."
	Fin.post(w, "marketing", -fee(w))
	of(w).model = model
	return ""

static func leave(w: Dictionary) -> String:
	if int(of(w).model) == 0:
		return "We don't take part."
	of(w).model = 0
	return ""

static func set_style(w: Dictionary, style: String) -> String:
	if not STYLES.has(style):
		return "Choose a different setting."
	of(w).style = style
	return ""

## Everybody who takes part: {id, name, who, skills, mine, style, color}.
static func field_(w: Dictionary) -> Array:
	var out := []
	var o := of(w)
	var m := Rnd.model(w, int(o.model))
	if m:
		out.append({"id": "me", "name": Models.full_name(m), "who": w.co.name, "skills": m.skills.duplicate(), "mine": true, "style": o.style, "color": w.co.color})
	var others: Array = w.rivals.filter(func(r): return r.alive and not r.models.is_empty())
	others.sort_custom(func(a, b): return a.cap > b.cap)
	for r in others.slice(0, SIZE - out.size()):
		out.append({"id": r.id, "name": "%s %s" % [r.models[-1].name, r.models[-1].version], "who": r.name, "skills": r.models[-1].skills.duplicate(), "mine": false, "style": ["calm", "even", "wild"][absi(hash([r.id, int(o.cup)])) % 3], "color": Rivals.info(r.id).color})
	var k := 0
	while out.size() < SIZE: # universities and hobbyists
		var cap: float = maxf(8.0, Market.best_rival_capability(w) * (0.62 - 0.05 * k))
		var s := {}
		for d in Ai.DIMS:
			s[d] = cap + absi(hash([k, d, int(o.cup)])) % 9 - 4.0
		out.append({"id": "guest%d" % k, "name": ["Papatya", "Little Owl", "Basement 7", "Sofia's Model", "Homework", "Old Friend", "Third Try"][k % 7], "who": T.t("Students and friends"), "skills": s, "mine": false, "style": "wild", "color": "7a8088"})
		k += 1
	return out

## One match: five questions; each brings a point to whoever answers better.
static func _match(w: Dictionary, a: Dictionary, b: Dictionary, dims: Array) -> Dictionary:
	var out := {"a": a.id, "b": b.id, "rounds": [], "pa": 0, "pb": 0, "win": ""}
	for d in dims:
		var x := _answer(w, a, d)
		var y := _answer(w, b, d)
		if absf(x - y) < 0.01:
			y -= 0.02
		out.rounds.append({"dim": d, "a": x, "b": y})
		out["pa" if x > y else "pb"] += 1
	out.win = a.id if out.pa > out.pb else b.id
	return out

static func _answer(w: Dictionary, p: Dictionary, dim: String) -> float:
	var s: Dictionary = STYLES[p.style]
	return clampf(p.skills.get(dim, 10.0) + s.gain * 4.0 + R.normal(w) * 6.5 * s.risk, 0.0, 140.0)

## The whole cup, played at once; the screen shows it question by question.
static func play(w: Dictionary) -> void:
	var o := of(w)
	var cup: Dictionary = CUPS[int(o.cup) % CUPS.size()]
	var all := field_(w)
	# the best are kept apart until the end
	all.sort_custom(func(a, b): return _strength(a, cup.dims) > _strength(b, cup.dims))
	var order := [0, 7, 3, 4, 2, 5, 1, 6]
	var seats := order.map(func(i): return all[i])
	var by := {}
	for x in all:
		by[x.id] = x
	var stages := []
	var left := seats
	while left.size() > 1:
		var games := []
		var next := []
		for i in range(0, left.size(), 2):
			var g := _match(w, left[i], left[i + 1], cup.dims)
			games.append(g)
			next.append(by[g.win])
		stages.append(games)
		left = next
	var names := {}
	for x in all:
		names[x.id] = {"name": x.name, "who": x.who, "mine": x.mine, "color": x.color}
	var place := 0
	if by.has("me"):
		place = 1 if left[0].id == "me" else (2 if stages[2].any(func(g): return "me" in [g.a, g.b]) else (4 if stages[1].any(func(g): return "me" in [g.a, g.b]) else 8))
	o.now = {"day": int(w.day), "cup": int(o.cup) % CUPS.size(), "stages": stages, "names": names, "winner": left[0].id, "place": place, "prize": 0.0}
	if place > 0:
		o.told = 1
		var gain: float = {1: 1.0, 2: 0.35, 4: 0.1}.get(place, 0.0) * prize(w)
		if gain > 0.0:
			Fin.post(w, "other_income", gain)
			o.now.prize = gain
		World.fame(w, {1: 5.0, 2: 2.5, 4: 0.8, 8: -0.6}[place])
		Promo.of(w).brand = minf(100.0, Promo.of(w).brand + {1: 5.0, 2: 2.0, 4: 0.7, 8: 0.0}[place])
		if place == 1:
			o.won = int(o.won) + 1
			Progress.award(w, "champion")
			World.timeline(w, "{model} won the {cup}.", {"model": names.me.name, "cup": "=" + cup.name})
		World.news(w, "award" if place == 1 else "models", "{model} won the {cup}." if place == 1 else "{model} finished the {cup} in place {n}.", {"model": names.me.name, "cup": "=" + cup.name, "n": place})
	else:
		World.news(w, "rivals", "{model} by {who} won the {cup}.", {"model": left[0].name, "who": left[0].who, "cup": "=" + cup.name})
	o.past.push_front({"day": int(w.day), "cup": o.now.cup, "winner": "%s, %s" % [left[0].name, left[0].who], "place": place, "mine": left[0].id == "me"})
	if o.past.size() > 16:
		o.past.pop_back()
	o.cup = int(o.cup) + 1
	o.model = 0

static func _strength(x: Dictionary, dims: Array) -> float:
	return dims.reduce(func(s, d): return s + x.skills.get(d, 10.0), 0.0)

static func daily(w: Dictionary) -> void:
	if not w.has("arena"):
		return
	var o: Dictionary = w.arena
	if int(w.day) >= int(o.next):
		o.next = int(w.day) + 91
		if w.rivals.filter(func(r): return r.alive).size() >= 2:
			play(w)
