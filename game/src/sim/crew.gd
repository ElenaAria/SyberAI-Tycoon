class_name Crew
extends RefCounted
## Models of the company that work in the company. A copy does part of a
## person's work, needs computing instead of a desk, never goes home and
## sometimes makes a mistake nobody asked for. People watch it, in both senses.

const FIRST := 34.0 # what a model must be able to do before it is a help
const SEATS := 4 # copies that fit on the machines a company has anyway
## skill: which ability of a model counts. slips: what goes wrong, and [how, how much]
const JOBS := {
	"support": {"dim": "instruction", "hurts": "customers", "slips": ["{ai} promised a customer a free holiday. The customer has it in writing.", "{ai} answered eleven thousand letters. All of them with the same answer.", "{ai} advised a customer to try a rival."]},
	"software": {"dim": "coding", "hurts": "customers", "slips": ["{ai} deleted code that nobody understood. Now we know what it was for.", "{ai} fixed a fault, and the fault that had hidden behind it.", "{ai} renamed everything. It is more logical now, and nothing starts."]},
	"data": {"dim": "knowledge", "hurts": "data", "slips": ["{ai} sorted out every text with the word \"error\" in it.", "{ai} translated the Turkish texts. Into Turkish.", "{ai} found the data boring and invented some."]},
	"marketing": {"dim": "english", "hurts": "mood", "slips": ["{ai} congratulated the whole city on its birthday. It was a day of mourning.", "{ai} wrote a poem about our prices. It is honest, and it rhymes.", "{ai} published the plan for the next year, with a smiley."]},
	"legal": {"dim": "enterprise", "hurts": "money", "slips": ["{ai} quoted three judgements that nobody has ever given.", "{ai} signed. Nobody had told it not to."]},
	"finance": {"dim": "math", "hurts": "money", "slips": ["{ai} paid an invoice four times, to be on the safe side.", "{ai} rounded up."]},
	"research": {"dim": "reasoning", "hurts": "time", "slips": ["{ai} proved something. Backwards, it turns out.", "{ai} repeated an experiment from last year. It took us a week to notice."]},
	"product": {"dim": "reasoning", "hurts": "customers", "slips": ["{ai} removed the button nobody pressed. It was the one for help.", "{ai} asked the customers what they want, and built exactly that."]},
	"security": {"dim": "coding", "hurts": "customers", "slips": ["{ai} locked out an intruder. It was the founder.", "{ai} reported the coffee machine to the police."]},
	"hr": {"dim": "instruction", "hurts": "people", "slips": ["{ai} invited an applicant to an interview at three in the morning.", "{ai} wrote everybody a personal letter. The names were one row off."]},
}
## how closely people look at what it does
const CARE := {
	"free": {"name": "It decides alone", "work": 1.0, "slips": 1.0, "text": "Fast, and nobody knows exactly what it does."},
	"checked": {"name": "Somebody reads along", "work": 0.8, "slips": 0.38, "text": "The strange things are noticed before the customer sees them. Usually."},
	"strict": {"name": "People sign everything", "work": 0.55, "slips": 0.08, "text": "Hardly a mistake, and hardly a gain."},
}

static func fresh() -> Dictionary:
	return {"teams": [], "word": false, "broke": -999, "log": [], "slips": 0}

static func of(w: Dictionary) -> Dictionary:
	return w.get_or_add("crew", fresh())

static func find(w: Dictionary, dept: String) -> Dictionary:
	for t in of(w).teams:
		if t.dept == dept:
			return t
	return {}

static func copies(w: Dictionary) -> int:
	return of(w).teams.reduce(func(a, t): return a + int(t.n), 0)

## Room for them: the machines that are there anyway, and workplaces made for them.
static func seats(w: Dictionary) -> int:
	return SEATS * (1 + int(w.co.stage)) + int(w.campus.get("fx", {}).get("minds", 0))

static func able(m: Dictionary) -> bool:
	return not m.is_empty() and not m.retired and m.capability >= FIRST

static func models(w: Dictionary) -> Array:
	return w.models.filter(func(m): return able(m))

## How good a model is at the work of a department, 0 to 100.
static func skill(m: Dictionary, dept: String) -> float:
	return Models.score(m.get("skills", {}).get(JOBS[dept].dim, m.capability))

## The model that suits a department best.
static func best(w: Dictionary, dept: String) -> Dictionary:
	var out := {}
	for m in models(w):
		if out.is_empty() or skill(m, dept) > skill(out, dept):
			out = m
	return out

## What one copy does, measured in ordinary employees.
static func each(w: Dictionary, t: Dictionary) -> float:
	var m := Rnd.model(w, int(t.model))
	if not able(m):
		return 0.0
	var used: float = 0.8 + 0.2 * clampf((int(w.day) - int(t.since)) / 300.0, 0.0, 1.0) # it learns how things are done here
	return clampf((skill(m, t.dept) - 20.0) / 80.0, 0.0, 1.0) * 0.62 * CARE[t.care].work * used

## Computing for one copy: a small model is a cheap colleague.
static func cu_each(w: Dictionary, model_id: int) -> float:
	var m := Rnd.model(w, model_id)
	return 0.35 * Models.serve_cost(m) / Infra.serve_eff(w) if m else 0.0

static func cu(w: Dictionary) -> float:
	var s := 0.0
	for t in w.get("crew", {}).get("teams", []):
		s += cu_each(w, int(t.model)) * int(t.n)
	return s

## What the copies add to a department today. Without enough computing they wait.
static func work(w: Dictionary, dept: String) -> float:
	var s := 0.0
	for t in w.get("crew", {}).get("teams", []):
		if t.dept == dept:
			s += each(w, t) * int(t.n) * clampf(t.get("got", 1.0), 0.0, 1.0)
	return s

## How much of the company's work they do, 0 to 1.
static func share(w: Dictionary) -> float:
	var mine := 0.0
	var all := 0.0
	for t in w.get("crew", {}).get("teams", []):
		mine += each(w, t) * int(t.n)
	if mine <= 0.0:
		return 0.0
	for id in w.depts:
		all += w.depts[id].out
	return clampf(mine / maxf(0.1, all), 0.0, 1.0)

## What people feel about it: points of morale. A promise halves the fear.
static func fear(w: Dictionary) -> float:
	var s := share(w)
	if s <= 0.0:
		return 0.0
	var c := of(w)
	return s * 13.0 * (0.4 if c.word else 1.0) + (4.0 if int(w.day) - int(c.broke) < 365 else 0.0) - 1.0 * minf(1.0, s * 6.0) # the dull work is gone, too

# ---------- commands ----------

static func why_not(w: Dictionary, dept: String, model_id: int, n: int) -> String:
	if not JOBS.has(dept) or not w.depts[dept].open:
		return "This department doesn't exist yet."
	if not able(Rnd.model(w, model_id)):
		return "This model can't do the work yet."
	var others := copies(w) - int(find(w, dept).get("n", 0))
	if others + n > seats(w):
		return "There is no room for more copies. AI workplaces in the building make room."
	return ""

## Every team gets the model that does its work best. Says how many changed.
static func best_everywhere(w: Dictionary) -> int:
	var n := 0
	for t in of(w).teams:
		var b := best(w, t.dept)
		if b and int(b.id) != int(t.model) and skill(b, t.dept) > skill(Rnd.model(w, int(t.model)), t.dept) and assign(w, t.dept, int(b.id), int(t.n)) == "":
			n += 1
	return n

## n copies of a model work in a department from now on; 0 sends them away.
static func assign(w: Dictionary, dept: String, model_id: int, n: int) -> String:
	var t := find(w, dept)
	if n <= 0:
		if t.is_empty():
			return "Nobody works there."
		of(w).teams.erase(t)
		return ""
	var err := why_not(w, dept, model_id, n)
	if err != "":
		return err
	var m := Rnd.model(w, model_id)
	if t.is_empty():
		of(w).teams.append({"dept": dept, "model": model_id, "n": n, "since": int(w.day), "care": "checked", "done": 0.0, "slips": 0, "got": 1.0})
		World.news(w, "people", "{model} {version} started to work in the department {dept}.", {"model": m.name, "version": m.version, "dept": "=" + C.DEPTS[dept].name})
		Progress.award(w, "machine_mate")
	else:
		if int(t.model) != model_id:
			t.since = int(w.day) - int((int(w.day) - int(t.since)) * (0.6 if Rnd.model(w, int(t.model)).get("name", "") == m.name else 0.0)) # its family knows part of it already
		t.model = model_id
		t.n = n
	return ""

static func set_care(w: Dictionary, dept: String, care: String) -> String:
	var t := find(w, dept)
	if t.is_empty() or not CARE.has(care):
		return "Nobody works there."
	t.care = care
	return ""

## "Nobody loses a job to a machine": worth much, as long as it is true.
static func promise(w: Dictionary, on: bool) -> String:
	var c := of(w)
	if on and int(w.day) - int(c.broke) < 365:
		return "Nobody would believe that this year."
	c.word = on
	if not on:
		_break(w)
	return ""

static func _break(w: Dictionary) -> void:
	var c := of(w)
	c.word = false
	c.broke = int(w.day)
	World.fame(w, -3.0)
	for e in w.staff:
		e.morale = maxf(0.0, e.morale - 6.0)
	World.news(w, "alert", "We had promised that nobody loses a job to a machine. That was not true.", {})

## Somebody was dismissed.
static func dismissed(w: Dictionary) -> void:
	if w.has("crew") and w.crew.word and not w.crew.teams.is_empty():
		_break(w)

# ---------- time passes ----------

static func daily(w: Dictionary) -> void:
	var c: Dictionary = w.get("crew", {})
	if c.is_empty() or c.teams.is_empty():
		return
	for t in c.teams.duplicate():
		if not able(Rnd.model(w, int(t.model))):
			c.teams.erase(t)
			World.news(w, "people", "The copies in the department {dept} have stopped: their model is gone.", {"dept": "=" + C.DEPTS[t.dept].name})
	var need := cu(w)
	var got: float = Infra.split(w).by.get("crew", need) / need if need > 0.0 else 1.0
	for t in c.teams:
		t.got = got
		t.done += each(w, t) * int(t.n) * got

static func risk(w: Dictionary, t: Dictionary) -> float:
	var m := Rnd.model(w, int(t.model))
	return clampf(0.22 * (1.12 - skill(m, t.dept) / 100.0) * (1.3 - m.get("fine", 50.0) / 160.0) * CARE[t.care].slips * sqrt(int(t.n) / 3.0), 0.0, 0.6) if m else 0.0

static func weekly(w: Dictionary) -> void:
	for t in w.get("crew", {}).get("teams", []):
		if R.chance(w, risk(w, t)):
			slip(w, t)

static func slip(w: Dictionary, t: Dictionary) -> void:
	var c := of(w)
	var m := Rnd.model(w, int(t.model))
	var j: Dictionary = JOBS[t.dept]
	var bad: float = R.between(w, 0.5, 1.5) * minf(2.0, 0.7 + int(t.n) * 0.05)
	var text: String = R.pick(w, j.slips)
	t.slips = int(t.slips) + 1
	c.slips = int(c.slips) + 1
	match j.hurts:
		"customers":
			var live := Products.live(w)
			if live:
				var p: Dictionary = R.pick(w, live)
				p.satisfaction = maxf(2.0, p.satisfaction - 2.2 * bad)
		"data":
			var sets := Data.usable(w)
			if sets:
				var d: Dictionary = R.pick(w, sets)
				d.labels = maxf(0.0, d.labels - 2.0 * bad)
		"mood":
			Social._mood(w, -5.0 * bad)
		"money":
			Fin.post(w, "penalties", -roundf(maxf(500.0, Products.mrr(w) * 0.012 * bad)))
		"time":
			if w.rnd.active != "":
				w.rnd.progress[w.rnd.active] = maxf(0.0, w.rnd.progress.get(w.rnd.active, 0.0) - Rnd.points_per_day(w) * 3.0 * bad)
		"people":
			for e in w.staff:
				e.morale = maxf(0.0, e.morale - 1.2 * bad)
	c.log.push_front({"day": int(w.day), "dept": t.dept, "text": text, "ai": m.name})
	if c.log.size() > 24:
		c.log.pop_back()
	if bad > 1.0:
		World.news(w, "people", text, {"ai": m.name})
