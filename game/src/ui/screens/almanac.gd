class_name Almanac
extends RefCounted
## The statistics of all years: any figure of the company, side by side, and
## next to those of the rivals.

const SPANS := {"1": "One year", "5": "Five years", "15": "Fifteen years", "0": "Since the beginning"}

static func form(kind: String) -> Callable:
	return {"money": T.money, "count": T.num, "part": func(v): return T.pct(v, 1), "points": func(v): return T.dec(v, 0)}[kind]

static func stats(app: App, w: Dictionary) -> Control:
	var f: Dictionary = app.ui_state.get_or_add("stats", {"facts": ["value", "income", "customers", "cap"], "span": "0", "fact": "cap", "who": []})
	var since: int = 0 if f.span == "0" else maxi(0, int(w.day) - int(f.span) * 365)
	var page := Ui.col([Screens.head("Statistics", "Everything that was ever written down about this company, one point a month.")])
	if Chronicle.of(w).rows.size() < 2:
		page.add_child(Ui.section("Too early", [Ui.soft("The first figures appear after two months.")]))
		return page
	var picks := Ui.flow([], 6)
	for k in Chronicle.FACTS:
		var on: bool = k in f.facts
		var b := Ui.button(Chronicle.FACTS[k].name, func():
			if k in f.facts:
				if f.facts.size() > 1: f.facts.erase(k)
			else:
				f.facts.append(k)
				if f.facts.size() > 6: f.facts.pop_front()
			app.redraw(), "main" if on else "")
		b.add_theme_font_size_override("font_size", 13)
		picks.add_child(b)
	var span := Ui.pick(SPANS, f.span, func(k): f.span = k; app.redraw())
	span.custom_minimum_size.x = 210
	page.add_child(Ui.panel([Ui.row([Ui.grow(Ui.soft("Choose up to six figures. Each has a scale of its own.", {}, 14)), span], 12), picks], 16, 10))
	var grid := GridContainer.new()
	grid.columns = 2 if f.facts.size() > 1 else 1
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i in f.facts.size():
		grid.add_child(_one(w, f.facts[i], since, Ui.SERIES[Chronicle.FACTS.keys().find(f.facts[i]) % 8]))
	page.add_child(grid)
	page.add_child(Screens.two(_against(app, w, f, since), _records(w), 1.6))
	return page

static func _one(w: Dictionary, fact: String, since: int, color: Color) -> Control:
	var x: Dictionary = Chronicle.FACTS[fact]
	var s := Chronicle.series(w, fact, since)
	var say := form(x.form)
	if s.size() < 2:
		var empty := Ui.section(x.name, [Ui.soft("Nobody wrote this down at that time.")])
		empty.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		return empty
	var a: float = s[0][1]
	var b: float = s[-1][1]
	var note := T.t("from {a} to {b}", {"a": say.call(a), "b": say.call(b)})
	var c := Chart.lines([{"name": x.name, "color": color, "points": s.map(func(p): return p[1]), "fill": x.form != "money" or s.all(func(p): return p[1] >= 0.0)}], s.map(func(p): return T.month(int(p[0]))), say, 150.0)
	var box := Ui.panel([Ui.row([Ui.grow(Ui.strong(x.name, {}, 16)), Ui.soft(note, {}, 13)], 10), c], 16, 8)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return box

## One figure of several companies on one scale.
static func _against(app: App, w: Dictionary, f: Dictionary, since: int) -> Control:
	var able := {}
	for k in Chronicle.FACTS:
		if Chronicle.FACTS[k].get("rivals", false):
			able[k] = Chronicle.FACTS[k].name
	var alive: Array = w.rivals.filter(func(r): return r.alive)
	alive.sort_custom(func(a, b): return a.cap > b.cap)
	if f.who.is_empty() or f.who.all(func(id): return Rivals.find(w, id).is_empty()):
		f.who = alive.slice(0, 3).map(func(r): return r.id)
	var days := {}
	var lines := [["", Chronicle.series(w, f.fact, since)]]
	for id in f.who:
		lines.append([id, Chronicle.rival_series(w, id, f.fact, since)])
	for l in lines:
		for p in l[1]:
			days[int(p[0])] = true
	var axis: Array = days.keys()
	axis.sort()
	var out := []
	for i in lines.size():
		var at := {}
		for p in lines[i][1]:
			at[int(p[0])] = p[1]
		var points := []
		var last := NAN
		for d in axis: # what was true last month is still true until something new is known
			last = at.get(d, last)
			points.append(last)
		if at:
			var order: int = w.rivals.find(Rivals.find(w, lines[i][0])) if i > 0 else -1 # a company keeps its colour, whoever else is shown
			out.append({"name": w.co.name if i == 0 else Rivals.find(w, lines[i][0]).name, "color": Ui.SERIES[0] if i == 0 else Ui.SERIES[1 + order % 7], "points": points})
	var chips := Ui.flow([], 6)
	for r in alive:
		var on: bool = r.id in f.who
		var b := Ui.button(r.name, func():
			if on: f.who.erase(r.id)
			else:
				f.who.append(r.id)
				if f.who.size() > 4: f.who.pop_front()
			app.redraw(), "main" if on else "")
		b.add_theme_font_size_override("font_size", 12)
		chips.add_child(b)
	return Ui.section("Next to the others", [Ui.field("Figure", Ui.pick(able, f.fact, func(k): f.fact = k; app.redraw())), chips,
		Chart.lines(out, axis.map(func(d): return T.month(d)), form(Chronicle.FACTS[f.fact].form), 230.0) if axis.size() > 1 else Ui.soft("The first figures appear after two months.")])

static func _records(w: Dictionary) -> Control:
	var rows := []
	for r in Chronicle.records(w):
		rows.append(Ui.row([Ui.grow(Ui.col([Ui.strong(r[0], {}, 14), Ui.soft(T.month(r[1]), {}, 13)], 0)), Ui.text(form(r[3]).call(r[2]), {}, 17, Ui.INK, Ui.head)], 10))
	var stats_: Dictionary = w.stats
	rows.append(Ui.rule())
	for x in [["Models trained", w.models.size()], ["Contracts signed", int(stats_.get("contracts", 0))], ["Research topics", w.rnd.done.size()], ["Days since the beginning", int(w.day)]]:
		rows.append(Ui.row([Ui.grow(Ui.soft(x[0], {}, 14)), Ui.text(T.num(x[1]), {}, 14)], 10))
	return Ui.section("Days to remember", rows)
