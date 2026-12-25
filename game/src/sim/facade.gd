class_name Facade
extends RefCounted
## How a product looks on somebody's screen: its icon, two colours, and the
## first page. Good looks bring customers, and tastes change with the years.
## A product nobody designed looks like everybody else's, which harms nothing.

const GLYPHS := { # what is on the icon, and where that makes sense
	"bubble": {"name": "Speech bubble", "fits": ["general", "education", "enterprise"]}, "spark": {"name": "Spark", "fits": ["general", "image", "research"]}, "code": {"name": "Brackets", "fits": ["coding", "data"]},
	"book": {"name": "Book", "fits": ["education", "research"]}, "bars": {"name": "Bars", "fits": ["data", "enterprise", "industry"]}, "brush": {"name": "Brush", "fits": ["image"]}, "wave": {"name": "Sound wave", "fits": ["audio", "general"]},
	"case": {"name": "Briefcase", "fits": ["enterprise", "industry"]}, "flask": {"name": "Flask", "fits": ["research", "healthcare"]}, "gear": {"name": "Gear", "fits": ["industry", "robotics"]}, "heart": {"name": "Heart", "fits": ["healthcare"]},
	"arm": {"name": "Robot arm", "fits": ["robotics", "industry"]}, "star": {"name": "Planet", "fits": ["space", "research"]}, "face": {"name": "The character", "fits": []},
}
const PAGES := {
	"talk": {"name": "One line to type in", "fits": ["general", "coding", "research", "education"], "text": "An empty page and a question. Nothing in the way."},
	"tiles": {"name": "Large tiles", "fits": ["education", "healthcare", "image", "audio"], "text": "Five large pictures. Your grandmother finds the right one."},
	"board": {"name": "Figures and charts", "fits": ["data", "enterprise", "industry", "space", "robotics"], "text": "Everything at a glance, for people who like that."},
	"gallery": {"name": "Pictures first", "fits": ["image", "general", "audio"], "text": "What others made with it, before you begin."},
	"steps": {"name": "Step by step", "fits": ["healthcare", "enterprise", "industry", "robotics"], "text": "One question on each page, and a bar that says how far you are."},
}
const STYLES := { # from, to: the years in which people like it
	"pixel": {"name": "Pixels", "from": 1980.0, "to": 2003.0}, "gloss": {"name": "Shiny buttons", "from": 2001.0, "to": 2013.0}, "flat": {"name": "Flat and bright", "from": 2012.0, "to": 2022.0},
	"soft": {"name": "Soft shadows", "from": 2020.0, "to": 2030.0}, "glass": {"name": "Milky glass", "from": 2025.0, "to": 2036.0}, "paper": {"name": "Paper and ink", "from": 2033.0, "to": 2100.0},
}
const WAIT := 90

static func find(p: Dictionary) -> Dictionary:
	return p.get("look", {})

static func style_now(year: float) -> String:
	var best := "flat"
	for k in STYLES:
		if year >= STYLES[k].from:
			best = k
	return best

## The usual thing for a product: what the designer proposes first.
static func proposal(w: Dictionary, p: Dictionary) -> Dictionary:
	var glyph := "bubble"
	for k in GLYPHS:
		if p.segment in GLYPHS[k].fits:
			glyph = k
			break
	var page := "talk"
	for k in PAGES:
		if p.segment in PAGES[k].fits:
			page = k
			break
	return {"glyph": glyph, "page": page, "style": style_now(Era.year), "a": w.co.color, "b": "ffffff"}

static func _light(c: Color) -> float:
	var l := c.srgb_to_linear()
	return 0.2126 * l.r + 0.7152 * l.g + 0.0722 * l.b

static func contrast(a: Color, b: Color) -> float:
	var x := _light(a) + 0.05
	var y := _light(b) + 0.05
	return maxf(x, y) / minf(x, y)

## What people would say: five opinions, 0..1 each, and all of them together.
static func judge(w: Dictionary, p: Dictionary, d: Dictionary) -> Dictionary:
	var a := Color(d.a)
	var b := Color(d.b)
	var clear := clampf((contrast(a, b) - 1.3) / 3.2, 0.0, 1.0)
	var sign_: float = 1.0 if p.segment in GLYPHS[d.glyph].fits else 0.25
	if d.glyph == "face":
		sign_ = 0.15 if not Persona.active(w) else clampf(w.persona.love / 75.0 + Persona.suits(w, p.segment) * 0.25, 0.1, 1.0)
	var page: float = 1.0 if p.segment in PAGES[d.page].fits else 0.3
	var s: Dictionary = STYLES[d.style]
	var time := 1.0
	if Era.year < s.from:
		time = clampf(1.0 - (s.from - Era.year) / 4.0, 0.15, 1.0) # ahead of its time
	elif Era.year > s.to:
		time = clampf(1.0 - (Era.year - s.to) / 5.0, 0.0, 1.0)
	var near := 9.0
	var who := ""
	for r in w.rivals:
		if r.alive and r.products.has(p.segment):
			var x := Visits._apart(a, Color(Rivals.info(r.id).color))
			if x < near:
				near = x
				who = r.name
	var own := clampf(near / 0.32, 0.0, 1.0)
	return {"total": clear * 0.2 + sign_ * 0.24 + page * 0.22 + time * 0.2 + own * 0.14, "near": who, "parts": [["Can be read at a glance", clear], ["The icon says what it is", sign_], ["The first page suits its users", page], ["Of this time", time], ["Looks like nobody else", own]]}

static func cost(w: Dictionary) -> float:
	return roundf(Crisis.unit(w) * 0.25 / 100.0) * 100.0

static func why_not(w: Dictionary, p: Dictionary) -> String:
	if p.is_empty() or p.stage == "retired":
		return "That product is no longer sold."
	if p.has("look") and int(w.day) - int(p.look.day) < WAIT:
		return "People are still getting used to it. Wait a few months."
	if not Fin.can_pay(w, cost(w)):
		return "There isn't enough cash for that."
	return ""

static func use(w: Dictionary, id: int, d: Dictionary) -> String:
	var p := Products.find(w, id)
	var err := why_not(w, p)
	if err != "":
		return err
	if not GLYPHS.has(d.glyph) or not PAGES.has(d.page) or not STYLES.has(d.style):
		return "Choose a different setting."
	if d.glyph == "face" and not Persona.active(w):
		return "First our models need a character."
	Fin.post(w, "marketing", -cost(w))
	Fin.record(w, "marketing", -cost(w), "A new design for {name}", {"name": p.name})
	if p.stage == "live" and p.customers > 200.0 and p.has("look"):
		p.satisfaction = maxf(0.0, p.satisfaction - 3.0) # everybody misses the button they knew
	var j := judge(w, p, d)
	p["look"] = {"glyph": d.glyph, "page": d.page, "style": d.style, "a": d.a, "b": d.b, "day": int(w.day), "score": j.total}
	World.news(w, "products", "{name} has a new look. People write that it is beautiful." if j.total > 0.8 else ("{name} has a new look. People get used to it." if j.total > 0.5 else "{name} has a new look. People ask whether something is broken."), {"name": p.name})
	if j.total > 0.9:
		Progress.award(w, "good_taste")
	return ""

## How much more often people choose it: from 4% less to 7% more.
static func pull(_w: Dictionary, p: Dictionary) -> float:
	return 0.96 + 0.11 * p.look.score if p.has("look") else 1.0

## Tastes change, rivals come and go.
static func monthly(w: Dictionary) -> void:
	for p in w.products:
		if p.stage == "live" and p.has("look"):
			var was: float = p.look.score
			p.look.score = judge(w, p, p.look).total
			if was >= 0.55 and p.look.score < 0.55:
				World.news(w, "products", "{name} looks old-fashioned by now. A new design would help.", {"name": p.name})
