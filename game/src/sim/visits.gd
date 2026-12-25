class_name Visits
extends RefCounted
## A visit to a rival's headquarters. Their building follows from what they
## really own. Every look costs a little of their patience, some looks tell
## something useful, and whoever stays too long is shown the door.

const WAIT := 90 # days before the same company opens its door again
const LOOKS := {
	"hall": {"name": "Ask how many people work here", "nerve": 7.0, "at": ["hall", "office"], "text": "A polite question for the way."},
	"desks": {"name": "Watch the people at work", "nerve": 11.0, "at": ["office"], "text": "Tired faces say more than any report."},
	"server": {"name": "Count the servers", "nerve": 19.0, "at": ["server", "store"], "text": "Slowly, and with the lips closed."},
	"lab": {"name": "Ask what they are working on", "nerve": 23.0, "at": ["lab", "meeting", "office"], "text": "Researchers love to talk. That is why the guide coughs."},
	"board": {"name": "Read the whiteboard", "nerve": 30.0, "at": ["office", "meeting", "lab"], "text": "Somebody forgot to wipe it."},
	"boss": {"name": "Look at the papers on the director's desk", "nerve": 38.0, "at": ["exec", "office"], "text": "Upside down, but you can read that."},
}
const PRAISE := 16.0
const FLOORS := {"frontier": "dark", "enterprise": "sand", "open": "leaf", "research": "white", "creative": "own", "price": "blocks", "niche": "wood", "fast": "brick"}

static func fresh() -> Dictionary:
	return {"last": {}, "n": 0, "now": {}, "back": {}, "log": []}

static func of(w: Dictionary) -> Dictionary:
	return w.get_or_add("visits", fresh())

static func cost(w: Dictionary) -> float:
	return roundf(Crisis.unit(w) * 0.12 / 100.0) * 100.0 + 200.0

static func why_not(w: Dictionary, id: String) -> String:
	var r := Rivals.find(w, id)
	if r.is_empty() or not r.alive:
		return "That company no longer exists."
	if of(w).now:
		return "You are already somebody's guest."
	if int(w.day) - int(of(w).last.get(id, -9999)) < WAIT:
		return "You were there not long ago. Wait a few months."
	if Pacts.trust(w, id) < 18.0:
		return "They don't want you in their house. Agreements and time bring trust back."
	if not Fin.can_pay(w, cost(w)):
		return "There isn't enough cash for that."
	return ""

static func begin(w: Dictionary, id: String) -> String:
	var err := why_not(w, id)
	if err != "":
		return err
	Fin.post(w, "operations", -cost(w))
	Fin.record(w, "operations", -cost(w), "Travel and a present for {rival}", {"rival": Rivals.info(id).name})
	of(w).now = {"rival": id, "nerve": 0.0, "limit": 70.0 + Pacts.trust(w, id) * 0.5, "seen": [], "praised": false, "met": [], "out": false, "found": []}
	return ""

static func _note(v: Dictionary, text: String, vars := {}, kind := "") -> void:
	v.found.push_front({"text": text, "vars": vars, "kind": kind})

static func _strain(w: Dictionary, v: Dictionary, by: float) -> void:
	v.nerve = maxf(0.0, v.nerve + by * R.between(w, 0.8, 1.25))
	if v.nerve >= v.limit:
		v.nerve = v.limit
		v.out = true
		_note(v, "\"I think that is enough for today.\" The guide holds the door open, and doesn't smile any more.", {}, "bad")

## One look around. What it says is true: it comes from the rival's real figures.
static func look(w: Dictionary, what: String) -> String:
	var v: Dictionary = of(w).now
	if v.is_empty() or not LOOKS.has(what):
		return "You are nobody's guest."
	if v.out:
		return "The guide has shown you the door."
	if what in v.seen:
		return "You already looked at that."
	var r := Rivals.find(w, v.rival)
	if r.is_empty():
		return "That company no longer exists."
	v.seen.append(what)
	var known: Dictionary = Guard.of(w).known.get_or_add(r.id, {"day": int(w.day), "cap": -1.0, "progress": -1.0, "cash": -1.0, "staff": -1.0}) # -1: nobody knows
	known.day = int(w.day)
	match what:
		"hall":
			known.staff = r.staff
			_note(v, "\"{n} people,\" says the guide, \"and we are looking for more.\"", {"n": T.num(r.staff)})
		"desks":
			var mood: float = r.get("talent", 1.0)
			_note(v, "They laugh, and nobody looks at the clock. Good people stay here." if mood > 1.08 else ("Half of the desks have a packed box beside them." if mood < 0.9 else "It is quiet. They work, they drink coffee, they work."), {})
		"server":
			var part := r.gpu / maxf(1.0, Infra.capacity(w)) as float
			_note(v, "You count about {n} units of computing. That is {x} times what you have.", {"n": T.short(r.gpu), "x": T.dec(part, 1)}, "good")
		"lab":
			known.cap = r.cap
			known.progress = r.progress
			_note(v, "Their next model is {part} finished. The best one they have scores {cap}.", {"part": T.pct(clampf(r.progress, 0.0, 1.0)), "cap": T.dec(r.cap, 1)}, "good")
			if w.rnd.active != "" and r.cap > Rnd.best_capability(w) * 0.8:
				w.rnd.progress[w.rnd.active] = w.rnd.progress.get(w.rnd.active, 0.0) + Rnd.cost(w.rnd.active) * 0.05
				_note(v, "On the way back you write something down. It helps with {topic}.", {"topic": "=" + C.TOPICS[w.rnd.active].name}, "good")
		"board":
			var weak := _weak(r)
			_note(v, "\"{skill}\" is written there, underlined three times, with a sad face beside it. Their models are bad at that.", {"skill": "=" + Ai.DIMS[weak]}, "good")
		"boss":
			known.cash = r.cash
			var left: float = r.cash / maxf(1.0, Rivals.costs(w, r) - Market.rival_income(r))
			_note(v, "They have {cash} in the bank.", {"cash": T.money(r.cash)}, "good")
			if left > 0.0 and left < 18.0:
				_note(v, "And a letter from the bank lies on top. It is not a friendly one.", {}, "good")
	_strain(w, v, LOOKS[what].nerve)
	return ""

static func _weak(r: Dictionary) -> String:
	var s: Dictionary = r.models[-1].skills if r.models else {}
	var out: String = Ai.DIMS.keys()[0]
	for k in Ai.DIMS:
		if s.get(k, 99.0) < s.get(out, 99.0):
			out = k
	return out

static func praise(w: Dictionary) -> String:
	var v: Dictionary = of(w).now
	if v.is_empty() or v.out:
		return "You are nobody's guest."
	if v.praised:
		return "Once is polite. Twice is suspicious."
	v.praised = true
	v.nerve = maxf(0.0, v.nerve - PRAISE)
	Pacts.trust(w, v.rival, 2.0)
	_note(v, "\"What a beautiful building.\" The guide is pleased, and walks a little slower.")
	return ""

const TALKS := ["\"I shouldn't talk to you. But the soup is good here.\"", "\"Is it true that you have a cat?\"", "\"We saw your last model. Then nobody said anything for an hour.\"",
	"\"I have been fixing the same line since Monday.\"", "\"Don't write that down, please.\"", "\"My sister uses your product. I don't tell anybody.\"", "\"Coffee is on the second floor. The good one, I mean.\"",
	"\"Everything is great here,\" says a voice, and looks at the guide.", "\"I like your shoes.\"", "\"We have a table football. Nobody is allowed to win against the boss.\""]

## A word with somebody who works there. Now and then, one of them would rather work for you.
static func talk(w: Dictionary, person: Dictionary) -> String:
	var v: Dictionary = of(w).now
	if v.is_empty() or v.out:
		return "The guide has shown you the door."
	if int(person.id) in v.met:
		return "You already spoke with them."
	v.met.append(int(person.id))
	var r := Rivals.find(w, v.rival)
	var wants: float = clampf(0.16 + (1.0 - r.get("talent", 1.0)) * 0.5 + w.co.reputation / 500.0, 0.05, 0.5)
	if not v.get("won", false) and w.candidates.size() < 40 and R.chance(w, wants):
		v["won"] = true
		var c := Staff.add_candidate(w, person.role, clampi(int(person.level), 1, 4))
		c.name = person.name
		c.look = person.look
		_note(v, "{name} walks with you to the stairs. \"Do you have a free desk?\" The application is on your table.", {"name": person.name}, "good")
	else:
		_note(v, TALKS[(int(person.look) + v.met.size()) % TALKS.size()], {})
	_strain(w, v, 9.0)
	return ""

static func leave(w: Dictionary) -> void:
	var o := of(w)
	var v: Dictionary = o.now
	if v.is_empty():
		return
	o.now = {}
	o.last[v.rival] = int(w.day)
	o.n = int(o.n) + 1
	var name: String = Rivals.info(v.rival).get("name", "")
	if v.out:
		Pacts.trust(w, v.rival, -14.0)
		World.news(w, "rivals", "{rival} showed you the door. They say you ask too much.", {"rival": name})
	else:
		Pacts.trust(w, v.rival, 5.0)
		World.news(w, "rivals", "You were a guest of {rival}. They asked whether they may come to you too.", {"rival": name})
		o.back = {"rival": v.rival, "day": int(w.day) + R.integer(w, 12, 40)}
	o.log.push_front({"day": int(w.day), "rival": v.rival, "looks": v.seen.size(), "out": v.out, "found": v.found.filter(func(f): return f.kind == "good").slice(0, 5)})
	if o.log.size() > 14:
		o.log.pop_back()
	if o.n >= 5:
		Progress.award(w, "good_guest")

static func daily(w: Dictionary) -> void:
	var o: Dictionary = w.get("visits", {})
	if o.is_empty():
		return
	if o.now: # the game was closed in the middle of a visit
		leave(w)
	if o.back and int(w.day) >= int(o.back.day):
		var r := Rivals.find(w, o.back.rival)
		o.back = {}
		if r.is_empty() or not r.alive:
			return
		var b := Style.beauty(w)
		Pacts.trust(w, r.id, 4.0 + b * 6.0)
		World.fame(w, b * 1.2)
		World.news(w, "rivals", "{rival} came to see your building. They took pictures of everything." if b > 0.5 else ("{rival} came to see your building. They were polite about it." if b > 0.2 else "{rival} came to see your building, and asked where the real one is."), {"rival": r.name})

# ---------- the building ----------

static func size_of(r: Dictionary) -> int:
	var n: float = r.staff
	return 0 if n < 26.0 else (1 if n < 75.0 else (2 if n < 280.0 else (3 if n < 1000.0 else 4)))

static func region_of(id: String) -> String:
	return C.REGIONS.keys()[absi(hash(id)) % 100000 % C.REGIONS.size()]

static var _built := {}

## A small company of its own for the 3D view: never saved, never simulated, and
## made from a random row of its own, so that looking changes nothing.
static func house(w: Dictionary, r: Dictionary) -> Dictionary:
	var d := Rivals.info(r.id)
	var size := size_of(r)
	var key := "%s %d %d %s" % [r.id, size, int(w.day) / 30, w.co.founded]
	if _built.get("key", "") == key:
		return _built.world
	var seed_ := absi(hash(r.id)) % 100000
	var region := region_of(r.id)
	var g := World.create({"name": r.name, "seed": seed_, "color": d.color, "mark": maxi(0, (C.RIVALS + C.GIANTS + C.SPINOFFS).find(d)), "region": region, "start": w.cfg.start})
	g.day = int(w.day)
	g.co.stage = 5
	Era.use(w) # making another world must not change the time of this one
	var desks: int = [5, 20, 46, 84, 120][size]
	var tall: bool = size >= 2 and d.strategy in ["frontier", "niche", "fast", "creative"] # the same people on less land, in more floors
	var form: int = size - 1 if tall and size >= 3 else size
	var c := Campus.shell(form, mini(desks, [5, 20, 46, 84, 120][form]), [0, 6, 12, 26, 44][form], [0, 0, 1, 2, 3][form])
	if size >= 2: # upper floors over the offices, with stairs
		var at: Array = [[8, 14], [16, 50], [21, 90]][form - 2] # the wing with the entrance
		var door := Rect2i() # the entrance hall: part of the long hall, so it is found by its cells
		var ground := Campus.map(c)
		for x in range(at[0], at[0] + 56):
			var id: int = ground.room.get(Vector3i(x, 0, at[1] + 11), 0)
			if id != 0 and Campus.room(c, id).kind == "hall":
				door = Rect2i(x, at[1] + 8, 1, 6) if door.size == Vector2i.ZERO else Rect2i(door.position, Vector2i(x + 1 - door.position.x, 6))
		for f in range(1, 1 + ([0, 0, 2, 3, 3][size] if tall else 1)):
			Campus.add_room(c, "hall", door.position.x, door.position.y, door.size.x, door.size.y, 99, f) # gets the stairs: there are fewer places to look at than in the long hall
			Campus.add_room(c, "hall", at[0], at[1] + 6, 48, 2, 99, f)
			for k in 4:
				Campus.stamp(c, Build.BLUEPRINTS.lab if (k + f + seed_) % 5 == 0 else Build.BLUEPRINTS.office10, at[0] + k * 12, at[1], 0, 99, f)
				if tall:
					Campus.stamp(c, Build.BLUEPRINTS[["break", "office10", "meeting6", "office10"][(k + f + seed_) % 4]], at[0] + k * 12, at[1] + 8, 2, 99, f)
	c["style"] = {"wall": FLOORS.get(d.strategy, "white"), "roof": "lawn" if d.strategy in ["open", "creative"] else ("deck" if d.strategy == "enterprise" else "white"), "sign": "light" if size >= 3 else ("roof" if size >= 2 else "board")}
	_yard(c, size, seed_)
	var paints: Array = Style.PAINTS
	var own := paints[1] as String # the paint that comes closest to their own colour
	for x in paints.slice(1):
		if _apart(Color(x), Color(d.color)) < _apart(Color(own), Color(d.color)):
			own = x
	for q in c.rooms:
		if q.kind == "hall":
			q["paint"] = own
			q["tiles"] = {"enterprise": "wood", "open": "wood", "niche": "wood", "frontier": "concrete", "price": "carpet"}.get(d.strategy, "tile")
		elif d.strategy == "creative" and q.kind in ["office", "break", "meeting"]:
			q["paint"] = paints[(int(q.id) * 3 + 5) % (paints.size() - 1) + 1]
		elif q.kind in ["exec", "meeting"]:
			q["paint"] = paints[seed_ % (paints.size() - 1) + 1]
	g.campus = c
	var racks: int = c.items.filter(func(i): return i.kind in ["rack", "locker"]).size()
	g.infra.gpus = {"k1": racks * Build.RACK_CARDS}
	g.programs = [{"stage": "training"}]
	var roles: Array = {"enterprise": ["sales_rep", "developer", "ml_engineer"], "research": ["scientist", "scientist", "ml_engineer"], "creative": ["designer", "developer", "scientist"]}.get(d.strategy, ["developer", "ml_engineer", "scientist"]).filter(func(k): return C.ROLES.has(k))
	var all: Array = C.ROLES.keys().filter(func(k): return k != "ceo")
	g.staff = [g.staff[0]]
	g.staff[0].name = "%s %s" % [C.FIRST_NAMES[seed_ % C.FIRST_NAMES.size()], C.LAST_NAMES[seed_ / 7 % C.LAST_NAMES.size()]]
	g.staff[0].look = seed_
	for i in mini(int(r.staff), [6, 20, 52, 90, 112][size]) - 1:
		g.staff.append(Staff.make_person(g, roles[i % roles.size()] if i % 3 != 2 and roles else all[i % all.size()], 1 + i % 3))
	if d.strategy == "niche": # robots walk among the people
		g.robots.made = [{"id": 1, "kind": "helper", "body": "legs"}, {"id": 2, "kind": "mover", "body": "wheels"}]
		g.robots.own = [{"made": 1, "place": 0, "n": 3}, {"made": 2, "place": 0, "n": 3}]
	Campus.settle(g)
	_built = {"key": key, "world": g}
	return g

static func _apart(a: Color, b: Color) -> float:
	return absf(wrapf(a.h - b.h, -0.5, 0.5)) * 3.0 + absf(a.s - b.s) * 0.5 + absf(a.v - b.v) * 0.4

## What stands around it: trees on both sides of the path, and something that shows who lives here.
static func _yard(c: Dictionary, size: int, seed_: int) -> void:
	var front := 0
	var left := 9999
	var right := 0
	for r in c.rooms:
		var b := Campus.box_of(r)
		front = maxi(front, b.end.y)
		left = mini(left, b.position.x)
		right = maxi(right, b.end.x)
	var m := Campus.map(c)
	for x in range(left, right - 2, 6):
		Campus.place(c, "y_tree" if (x / 6 + seed_) % 3 else "y_bed", x, front + 2, 0, 99, m)
	if size >= 1:
		Campus.place(c, "y_flag", left - 2, front + 1, 0, 99, m)
	if size >= 2:
		Campus.place(c, ["y_fountain", "y_art", "y_statue"][seed_ % 3], right + 1, front - 4, 0, 99, m)
	for k in size + 1:
		Campus.place(c, "y_car", left + k * 3, front + 5, 0, 99, m)
