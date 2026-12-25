class_name Studio
extends RefCounted
## Model development, training centre, model registry and benchmark centre.

const STAGE := {"building": "engineering", "training": "training", "evaluating": "evaluation"}
const STATES := {"finished": "Finished", "cut": "Ended early", "stopped": "Stopped"}

static func part(w: Dictionary, p: Dictionary) -> float:
	match p.stage:
		"building": return p.work_done / p.work
		"training": return p.compute_done / p.compute
	return p.eval / Models.eval_days(w, p.design)

static func rate_text(x: float) -> String:
	return T._point(String.num(x, 5))

static func cluster_names(w: Dictionary) -> Dictionary:
	var out := {"all": "All computing"}
	for c in Infra.clusters(w):
		if c.id != "edge":
			out[c.id] = c.name
	return out

static func cluster_text(id: String) -> String:
	return T.t(Models.CLUSTER_LABELS[id]) if Models.CLUSTER_LABELS.has(id) else T.t(C.GPUS.get(id, {"name": id}).name)

## Every contribution to a model's capability as a bar to the left or right.
static func parts_view(parts: Array, total: float) -> Control:
	var most := 1.0
	for x in parts:
		most = maxf(most, absf(x[1]))
	var out := Ui.col([], 3)
	for x in parts:
		if absf(x[1]) < 0.05:
			continue
		var c := Control.new()
		c.custom_minimum_size = Vector2(90, 14)
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		c.draw.connect(func():
			var mid: float = c.size.x * 0.28
			var long: float = absf(x[1]) / most * (c.size.x - mid if x[1] > 0.0 else mid)
			c.draw_line(Vector2(mid, 0), Vector2(mid, c.size.y), Ui.EDGE, 1.0)
			c.draw_rect(Rect2(mid if x[1] > 0.0 else mid - long, 2, maxf(1.5, long), c.size.y - 4), Ui.SERIES[0] if x[1] > 0.0 else Ui.SERIES[1]))
		var name := Ui.text(x[0], {}, 14)
		name.clip_text = true
		name.tooltip_text = name.text
		name.mouse_filter = Control.MOUSE_FILTER_PASS
		var value := Ui.text(("+" if x[1] > 0.0 else "–") + T.dec(absf(x[1])), {}, 14, Ui.INK, Ui.bold)
		value.custom_minimum_size.x = 46
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		out.add_child(Ui.row([Ui.grow(name, 1.3), Ui.grow(c), value], 8))
	out.add_child(Ui.rule())
	out.add_child(Ui.row([Ui.grow(Ui.strong("Capability")), Ui.strong(T.dec(total))]))
	return out

# ---------- model development ----------

static func models(app: App, w: Dictionary) -> Control:
	var best := Market.best_rival_capability(w)
	var page := Ui.col([Screens.head("Model development", "Design a model, train it, and improve it version by version. All models are simulated: nothing real is trained.", [Ui.button("New model programme", func(): design_for(app, w, 0), "main")]),
		Ui.figures([["Best model", T.dec(Rnd.best_capability(w), 0) if w.models else "–", T.t("best rival {n}", {"n": T.dec(best, 0)})], ["Model families", str(Models.families(w).size()), T.t("{n} versions", {"n": w.models.size()})], ["Programmes", "%d / %d" % [w.programs.size(), 1 + int(w.co.stage)], T.t("at the same time")], ["Free computing", T.t("{n} units", {"n": T.dec(Infra.split(w).training, 1)}), T.t("for training")], ["Engineers", str(int(w.depts.ml.count)), T.t("average skill {n}", {"n": roundi(Staff.avg_skill(w, "ml"))})]])], 16)
	if w.programs:
		var run := []
		for p in w.programs:
			run.append(steps(w, p))
		run.append(Ui.button("Go to the training centre", func(): app.go("training"), "link"))
		page.add_child(Ui.section("Programmes", run))
	var waiting := _waiting(app, w)
	if waiting:
		page.add_child(Ui.section("Designs you haven't started yet", waiting))
	var names := Models.families(w)
	names.reverse()
	if names.is_empty():
		page.add_child(Ui.section("No model yet", [Ui.para("Start with a small model: it needs engineers, a dataset and some computing. A few months later the company has something to sell.")]))
	for name in names:
		var list := Models.family(w, name)
		var last: Dictionary = list[-1]
		var top: Dictionary = last
		for m in list:
			if not m.retired and m.capability > top.capability:
				top = m
		var line := Ui.flow([], 6)
		for m in list.slice(-6): # the latest; the registry has them all
			line.add_child(Ui.button("%s  (%s)" % [m.version, T.dec(m.capability, 0)], func(): app.go("model", int(m.id))))
		if list.size() > 6:
			line.add_child(Ui.button("All {n} versions", func(): app.ui_state.family = name; app.ui_state["registry_all"] = true; app.go("registry"), "link", {"n": list.size()}))
		var test: Dictionary = Models.latest_test(w, int(top.id))
		var note := Ui.soft("{category}, {params} parameters, {arch}", {"category": "=" + Ai.CATEGORIES[top.category].name, "params": Models.label_params(top.params), "arch": "=" + Ai.ARCHS[top.arch].name})
		var body := [Ui.row([Ui.col([Ui.title(name), note], 0), Ui.button("New version", func(): design_for(app, w, int(top.id)), "main")]), line]
		if list.size() > 1:
			body.append(Chart.lines(Screens.one("Capability", list.map(func(m): return m.capability)), list.map(func(m): return Models.full_name(m)), func(v): return T.dec(v, 0), 120.0))
		if test:
			var x := Models.extremes(test.scores)
			body.append(Ui.soft("Best at: {best}. Weakest at: {weak}.", {"best": ", ".join(x[0].map(func(k): return T.t(Ai.DIMS[k]))), "weak": ", ".join(x[1].map(func(k): return T.t(Ai.DIMS[k])))}))
		page.add_child(Ui.panel(body, 18, 10))
	return page

static func steps(w: Dictionary, p: Dictionary) -> Control:
	var r := Ui.row([], 16)
	var name := Ui.col([Ui.strong(Models.full_name(p), {}, 16), Ui.soft(Ai.METHODS[p.design.method].name, {}, 13)], 0)
	r.add_child(Ui.grow(name, 0.9))
	for s in STAGE:
		var order: int = STAGE.keys().find(s) - STAGE.keys().find(p.stage)
		var done: float = 1.0 if order < 0 else (part(w, p) if order == 0 else 0.0)
		r.add_child(Ui.grow(Ui.meter(STAGE[s].capitalize(), T.pct(done), done, Ui.GOOD if order < 0 else Ui.SERIES[0])))
	return r

static func design_for(app: App, w: Dictionary, parent_id: int) -> void:
	_take_up(app, w, parent_id)
	app.go("design")

## A design somebody began earlier, or else the team's suggestion.
static func _take_up(app: App, w: Dictionary, parent_id: int) -> void:
	app.ui_state.design = app.draft("design_%d" % parent_id, Models.design(w, Rnd.model(w, parent_id)))

## Designs that were begun and not started yet.
static func _waiting(app: App, w: Dictionary) -> Array:
	var out := []
	for id in [0] + w.models.map(func(m): return int(m.id)):
		var key := "design_%d" % id
		if app.touched(key):
			var d: Dictionary = app.draft(key, {})
			out.append(Ui.row([Ui.grow(Ui.text("{name} {version}, {params} parameters", {"name": d.name if d.name.strip_edges() != "" else T.t("No name yet"), "version": d.version, "params": Models.label_params(d.params)})),
				Ui.button("Go on with it", func(): design_for(app, w, id), "main"), Ui.button("Delete this design", func(): app.forget(key); app.redraw())], 10))
	return out

static func _open(w: Dictionary, table: Dictionary, now: Variant) -> Dictionary:
	var out := {}
	for k in table:
		if Models.option_open(w, table, k) or k == now:
			out[k] = table[k].name
	return out

static func _closed(w: Dictionary, table: Dictionary) -> int:
	return table.keys().filter(func(k): return not Models.option_open(w, table, k) and Era.year < table[k].get("until", 9999.0)).size()

## Which of the company's models teaches the new one.
static func _teacher(app: App, w: Dictionary, d: Dictionary, again: Callable) -> Control:
	return Chooser.field(app, w, "Teacher", int(d.parent), {}, func(k):
		d.parent = k
		d.version = ""
		again.call(), "The new model becomes a version of its teacher's family. Choose a smaller size: that is the point of it.")

## How a run is done: number format, saved states, time of day and what the team does around it.
static func _craft(w: Dictionary, d: Dictionary, again: Callable) -> Control:
	var out := [Ui.strong("How the run is done", {}, 14),
		Ui.row([Ui.field("Number format", Ui.pick(_open(w, Ai.PRECISION, d.get("bits", "half")), d.get("bits", "half"), func(k): d.bits = k; again.call()), Ai.PRECISION[d.get("bits", "half")].text),
			Ui.field("Save a state", Ui.pick(_open(w, Ai.SAVING, d.get("keep", "daily")), d.get("keep", "daily"), func(k): d.keep = k; again.call()), Ai.SAVING[d.get("keep", "daily")].text)], 14),
		Ui.field("Cards work", Ui.pick(Screens.names(Ai.WHEN), d.get("when", "always"), func(k): d.when = k; again.call()), Ai.WHEN[d.get("when", "always")].text),
		Ui.check("A small trial run first", d.get("trial", false), func(on): d.trial = on; again.call()), Ui.soft("6% more computing. Wrong settings do half the harm, and the result is less of a gamble.", {}, 13)]
	for x in [["order", "curriculum", "Easy material first", "The model learns simple texts before hard ones: about one point stronger for 4% more computing."], ["auto", "schedules", "Lower the learning rate by itself", "Nobody has to watch for the last third of the run."]]:
		if w.rnd.done.has(x[1]):
			out.append(Ui.check(x[2], d.get(x[0], false), func(on): d[x[0]] = on; again.call()))
			out.append(Ui.soft(x[3], {}, 13))
	return Ui.col(out, 6)

## The design form: choices on the left, what they lead to on the right.
static func design(app: App, w: Dictionary) -> Control:
	if not app.ui_state.has("design"):
		_take_up(app, w, 0)
	var d: Dictionary = app.ui_state.design
	var parent := Rnd.model(w, int(d.parent))
	var m: Dictionary = Ai.METHODS[d.method]
	var again := func(): app.redraw()
	d.sets = d.sets.filter(func(id): return not Data.find(w, int(id)).get("archived", true))
	var e := Models.evaluate(w, d)
	var fixed: bool = not m.new # an improved model keeps its body
	# --- what it is
	var what := []
	if parent.is_empty():
		what.append(Ui.field("Model name", Ui.entry(d.name, func(s): d.name = s, "Kestane")))
	else:
		what.append(Ui.soft("Building on {name} {version}.", {"name": parent.name, "version": parent.version}))
	var versions := Models.versions(w, parent)
	if not versions.has(d.version):
		d.version = Models.default_version(w, parent, not m.new or parent.is_empty() or Models.same(parent.get("params", 0.0), d.params))
	what.append(Ui.row([Ui.field("Version", Ui.pick(_named(versions), d.version, func(k): d.version = k; again.call()), versions[d.version]), Ui.field("Made for", Ui.pick(_markets(w), d.focus, func(k): d.focus = k; again.call()), "The market it should suit best.")], 14))
	if fixed:
		what.append(Ui.soft("{category}. An improved version keeps the kind, the size and the architecture.", {"category": "=" + Ai.CATEGORIES[d.category].name}, 13))
		if Models.outdated(d.arch) or Models.tiny(d.params):
			var anew := Models.renewed(w, d)
			var facts := {"old": "=" + Ai.ARCHS[d.arch].name, "new": "=" + Ai.ARCHS[anew.arch].name, "size": Models.label_params(d.params), "more": Models.label_params(anew.params), "n": T.dec(Models.evaluate(w, anew).capability, 1)}
			what.append(Ui.para("{size} parameters: a size of the past, too small for today. Built again with {more} parameters as {new}, this model would reach about {n}." if Models.tiny(d.params) else "{old}: a design of the past that falls further behind every year. Built again as {new}, this model would reach about {n}.", facts, 14, Ui.AMBER))
			what.append(Ui.row([Ui.button("Build it again in a size of today" if Models.tiny(d.params) else "Build it again with the new architecture", func():
				d.merge(anew, true)
				again.call())]))
	else:
		what.append(Ui.field("Kind of model", Ui.pick(_open(w, Ai.CATEGORIES, d.category), d.category, func(k):
			d.category = k
			if Products.segment_open(w, Ai.CATEGORIES[k].focus): d.focus = Ai.CATEGORIES[k].focus
			if Models.rel(d.params) > Ai.CATEGORIES[k].get("max", 1e9): d.params = Models.nearest(Ai.PARAMS, 6.0 / Era.size)
			again.call()), Ai.CATEGORIES[d.category].text))
	# --- its body
	var body := []
	if not fixed:
		var sizes := {}
		for p in Ai.PARAMS:
			if Models.params_open(w, p) and Models.rel(p) <= Ai.CATEGORIES[d.category].get("max", 1e9):
				sizes[p] = Models.label_params(p)
		body.append(Ui.row([Ui.field("Parameters", Ui.pick(sizes, d.params, func(k): d.params = k; Models.advise(w, d); again.call()), T.t("Class: {name}", {"name": "=" + C.SIZES[Models.size_of(d.params)].name})), Ui.field("Architecture", Ui.pick(_open(w, Ai.ARCHS, d.arch), d.arch, func(k): d.arch = k; again.call()), Ai.ARCHS[d.arch].text)], 14))
	var contexts := {}
	for k in Ai.CONTEXTS:
		if Models.option_open(w, Ai.CONTEXTS, k) or k == d.context:
			contexts[k] = Ai.CONTEXTS[k].name
	var last := [] if Era.year < 2021.0 else [Ui.field("Quantisation", Ui.pick(_open(w, Ai.QUANTS, d.quant), d.quant, func(k): d.quant = k; again.call()), Ai.QUANTS[d.quant].text)]
	if (m.new or d.method == "continued") and Era.year >= 2018.0:
		last.push_front(Ui.field("Context length", Ui.pick(contexts, d.context, func(k): d.context = k; again.call()), "How much text it can take in at once."))
	if last:
		body.append(Ui.row(last, 14))
	if m.new or d.method == "continued":
		body.append(Ui.field("Languages", Lab.languages(d.langs, again), "Each language needs some data of its own. Customers prefer models that speak theirs."))
	var shut := _closed(w, Ai.ARCHS) + _closed(w, Ai.CONTEXTS) + _closed(w, Ai.QUANTS) + _closed(w, Ai.CATEGORIES) + _closed(w, Ai.PRECISION) + _closed(w, Ai.SAVING)
	if shut > 0:
		body.append(Ui.soft("Research, time and later company stages open more choices: {n}.", {"n": shut}, 13))
	# --- its training
	var methods := {}
	for k in Ai.METHODS:
		if Models.method_open(w, k) and (Ai.METHODS[k].new or not parent.is_empty()) and (not Ai.METHODS[k].get("teacher", false) or k == d.method or w.models.any(func(x): return not x.retired)):
			methods[k] = Ai.METHODS[k].name
	var sets := []
	for x in Data.usable(w):
		var id := int(x.id)
		var c := Ui.check(Data.label(x), d.sets.has(id), func(on: bool):
			if on and not d.sets.has(id): d.sets.append(id)
			elif not on: d.sets.erase(id)
			again.call())
		sets.append(Ui.row([Ui.grow(c, 1.4), Ui.grow(Ui.soft("{what}, {tokens}, quality {q}", {"what": "=" + Ai.DOMAINS[Data.domain(x)].name, "tokens": Lab.tokens_text(x.tokens), "q": T.dec(Data.quality(x), 0)}, 13), 1.4), Ui.chip("Unclear rights", Ui.BAD) if x.licence == "unclear" else Ui.gap(0)], 8))
	var need := Models.tokens_needed(d)
	var enough: float = e.volume
	sets.append(Ui.meter("Amount of data", T.t("{a} of {b} tokens", {"a": Lab.tokens_text(e.blend.tokens), "b": Lab.tokens_text(need)}), enough, Ui.GOOD if enough >= 0.95 else Ui.AMBER))
	sets.append(Ui.row([Ui.button("Let the team choose", func(): d.sets = Models.best_sets(w, d); Models.advise(w, d); again.call()), Ui.button("Dataset studio", func(): app.go("data"), "link")], 10))
	var rates := {}
	for r in Ai.RATES:
		rates[r] = rate_text(r)
	var train := [Ui.field("Training method", Ui.pick(methods, d.method, func(k):
			d.method = k
			if not parent.is_empty() and not Ai.METHODS[k].new:
				for x in ["category", "params", "arch", "context"]: d[x] = parent.get(x, d[x])
				d.langs = parent.get("langs", d.langs).duplicate()
			elif Ai.METHODS[k].new:
				if Models.outdated(d.arch): d.arch = Models.usual_arch(w)
				if Models.tiny(d.params): d.params = Models.usual_params("small")
			d.version = ""
			d.sets = Models.best_sets(w, d)
			Models.advise(w, d)
			again.call()), m.text),
		_teacher(app, w, d, again) if m.get("teacher", false) else Ui.gap(0),
		Ui.strong("Datasets", {}, 14)] + sets + [
		Ui.row([Ui.field("Cluster", Ui.pick(cluster_names(w), d.cluster if cluster_names(w).has(d.cluster) else "all", func(k): d.cluster = k; again.call())), Ui.field("Epochs", Ui.pick(_numbers(Ai.EPOCHS), int(d.epochs), func(k): d.epochs = k; again.call()))], 14),
		Ui.row([Ui.field("Learning rate", Ui.pick(rates, d.lr, func(k): d.lr = k; again.call())), Ui.field("Batch size", Ui.pick(_numbers(Ai.BATCHES), int(d.batch), func(k): d.batch = k; again.call()))], 14),
		Ui.row([Ui.button("Use the team's advice", func(): Models.advise(w, d); again.call()), Ui.soft("Too high a learning rate makes a run unstable; too many epochs only repeat the data.", {}, 13)], 12),
		_craft(w, d, again),
		Ui.row([Ui.field("Longest training, in days", Ui.number(int(d.max_days), 0, 2000, 10, func(v): d.max_days = int(v); again.call()), "0 means no limit."), Ui.field("Most computing cost", Ui.number(d.max_cost, 0, 1e10, maxf(1000.0, Data._round(e.money * 0.1)), func(v): d.max_cost = v; again.call()), "At the limit the run stops where it is.")], 14),
		Ui.field("Extra development budget", Ui.number(d.budget, 0, 1e10, maxf(1000.0, Data._round(Models.budget_unit(d) * 0.5)), func(v): d.budget = v; again.call()), T.t("Pays for testers and tools. {n} gives about one point.", {"n": T.money(Models.budget_unit(d) * 0.9)}))]
	# --- the forecast
	var best := Market.best_rival_capability(w)
	var tight: bool = e.vram_have < e.vram_need
	var why := Models.problem(w, d)
	if why == "Give the model a name.":
		why = ""
	var scores := {}
	for k in e.skills:
		scores[k] = Models.score(e.skills[k])
	var x := Models.extremes(scores)
	var seg: float = Models.fit({"skills": e.skills, "capability": e.capability}, d.focus)
	var look := [Ui.row([Ui.col([Ui.soft("Expected capability", {}, 14), Ui.text(T.dec(e.capability, 1), {}, 32, Ui.INK, Ui.head)], 0), Ui.col([Ui.soft("Best rival", {}, 14), Ui.text(T.dec(best, 1), {}, 32, Ui.SOFT, Ui.head)], 0)]),
		parts_view(e.parts, e.capability),
		Ui.soft("For {market}: {n}. Customers there ask for at least {tech}.", {"market": "=" + C.SEGMENTS[d.focus].name, "n": T.dec(seg, 0), "tech": T.dec(C.SEGMENTS[d.focus].tech, 0)}),
		Ui.soft("Best at: {best}. Weakest at: {weak}.", {"best": ", ".join(x[0].map(func(k): return T.t(Ai.DIMS[k]))), "weak": ", ".join(x[1].map(func(k): return T.t(Ai.DIMS[k])))}),
		Ui.rule(),
		_line("Time", T.t("{n} days", {"n": T.num(ceilf(e.days))}) if e.days < 3000.0 else T.t("years"), T.t("{a} of them training", {"a": T.num(ceilf(e.train_days))}) if e.days < 3000.0 else T.t("more computing would help")),
		_line("Computing cost", T.money(e.money), T.t("at today's prices")),
		_line("Graphics memory", "%s / %s" % [T.gb(e.vram_have), T.gb(e.vram_need)], T.t("too little: training slows down") if tight else T.t("enough")),
		_line("Expected GPU use", T.pct(e.use), T.t("{n} units of computing", {"n": T.dec(e.cu, 1)})),
		_line("Serving 1,000 customers", T.t("{n} units", {"n": T.dec(e.serve, 2)}), T.t("later, for a product")),
		_line("Storage", T.tb(e.tb, 1), "")]
	if e.risk > 0.012:
		look.append(Ui.chip("This run may become unstable", Ui.BAD))
	if e.blend.murky > 0.0:
		look.append(Ui.chip("Some data has unclear rights", Ui.BAD))
	if why != "":
		look.append(Ui.soft(why))
	look.append(Ui.disabled(Ui.button("Start the programme", func():
		var y: Dictionary = d.duplicate(true)
		if y.name.strip_edges() == "":
			y.name = "Kestane"
		if Game.act(Models.begin(w, y), "The programme has started."):
			app.ui_state.erase("design")
			app.forget("design_%d" % int(d.parent))
			app.go("training"), "main"), why))
	return Ui.col([Screens.head("New model programme" if parent.is_empty() else T.t("New version of {name}", {"name": parent.name}), "", [Ui.button("Start over", func(): app.forget("design_%d" % int(d.parent)); design_for(app, w, int(d.parent))), Ui.button("Back to the models", func(): app.go("models"))]),
		Screens.two(Ui.col([Ui.section("What it is", what), Ui.section("How it is built", body), Ui.section("How it is trained", train)], 16), _follow(app, Ui.section("Forecast", look)), 1.35)], 16)

## The forecast moves along when the page is scrolled, so every choice shows its effect at once.
static func _follow(app: App, panel: Control) -> Control:
	var side := MarginContainer.new()
	panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	side.add_child(panel)
	var move := func(_value := 0.0):
		var row: Control = side.get_parent()
		if row != null and app._scroll != null:
			# a panel taller than the window scrolls to its end first: its button must be reachable
			var over := maxf(0.0, panel.size.y + 28.0 - app._scroll.size.y)
			side.add_theme_constant_override("margin_top", int(clampf(app._scroll.scroll_vertical - 60.0 - over, 0.0, maxf(0.0, row.size.y - panel.size.y))))
	var bar := app._scroll.get_v_scroll_bar()
	bar.value_changed.connect(move)
	side.tree_exiting.connect(func(): bar.value_changed.disconnect(move))
	side.ready.connect(func(): move.call_deferred())
	return side

static func _line(name: String, value: String, note: String) -> Control:
	return Ui.row([Ui.grow(Ui.text(name, {}, 14, Ui.SOFT)), Ui.col([_right(value, 15, Ui.INK, Ui.bold), _right(note, 13, Ui.SOFT)] if note != "" else [_right(value, 15, Ui.INK, Ui.bold)], -2)], 8)

static func _right(s: String, size: int, color: Color, font: Font = null) -> Label:
	var l := Ui.text(s, {}, size, color, font)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return l

## Version numbers with what they are in a word or two: "0.13: Small update"
static func _named(d: Dictionary) -> Dictionary:
	var out := {}
	for k in d:
		out[k] = "%s: %s" % [k, T.t(d[k]).get_slice(":", 0)]
	return out

static func _numbers(list: Array) -> Dictionary:
	var out := {}
	for n in list:
		out[n] = T.num(n)
	return out

static func _markets(w: Dictionary) -> Dictionary:
	var out := {}
	for s in C.SEGMENTS:
		if Products.segment_open(w, s):
			out[s] = C.SEGMENTS[s].name
	return out

# ---------- training centre ----------

static func training(app: App, w: Dictionary) -> Control:
	var page := Ui.col([Screens.head("Training centre", "Runs under way and everything that was ever trained. Loss, memory and GPU use are game figures.", [Ui.button("New model programme", func(): design_for(app, w, 0), "main")])], 16)
	if w.programs.is_empty():
		page.add_child(Ui.section("No run under way", [Ui.para("A programme goes through engineering, training and evaluation. Start one, and its progress appears here.")]))
	for p in w.programs:
		page.add_child(_run(app, w, p))
	var rows := []
	for i in range(w.runs.size() - 1, maxi(-1, w.runs.size() - 41), -1):
		var r: Dictionary = w.runs[i]
		rows.append([Ui.strong(Models.full_name(r)), Ai.METHODS[r.method].name, Models.label_params(r.params), T.t("{n} days", {"n": int(r.train_days)}), T.money(r.cost), T.dec(r.loss, 2), T.dec(r.capability, 1) if r.capability > 0.0 else "–", Ui.chip(STATES[r.state], Ui.GOOD if r.state == "finished" else (Ui.AMBER if r.state == "cut" else Ui.BAD)), Ui.button("Report", func(): report(app, w, r))])
	page.add_child(Ui.section("Training history", [Ui.table([["Model", 1.2], ["Method", 1.4], ["Parameters", 0.9, true], ["Training", 0.7, true], ["Cost", 0.8, true], ["Loss", 0.5, true], ["Capability", 0.7, true], ["", 0.9], ["", 0.7]], rows, "No run has ended yet.")]))
	return page

static func _run(app: App, w: Dictionary, p: Dictionary) -> Control:
	var id := int(p.id)
	var d: Dictionary = p.design
	var left := "–"
	if p.stage == "training" and p.cu * p.speed > 0.01:
		left = T.t("{n} days", {"n": T.num(ceilf((p.compute - p.compute_done) / (p.cu * p.speed)))})
	elif p.stage == "building":
		left = T.t("{n} days", {"n": T.num(ceilf((p.work - p.work_done) / maxf(0.05, Staff.could(w, "ml") + 0.35 * Staff.out(w, "data") + Tasks.extra(w, "model", int(p.id)))))})
	elif p.stage == "evaluating":
		left = T.t("{n} days", {"n": ceili(Models.eval_days(w, d) - p.eval)})
	var spent: float = p.cost.data + p.cost.computing + p.cost.people + p.cost.budget
	var acts := [Ui.button("Go on" if p.paused else "Pause", func(): Game.act(Models.pause(w, id, not p.paused)))]
	if p.stage == "training":
		acts.append(Ui.disabled(Ui.button("Evaluate now", func(): app.confirm("End the training now?", "The latest checkpoint is evaluated. The model will be weaker than after a full run.", "Evaluate now", func(): Game.act(Models.finish_early(w, id)))), "There is no useful checkpoint yet: wait until 30%." if p.compute_done < p.compute * 0.3 else ""))
	acts.append(Ui.button("Stop", func(): app.confirm("Stop this programme?", "The work and computing spent so far are lost, and it counts as a failed project.", "Stop the programme", func(): Game.act(Models.cancel(w, id))), "danger"))
	var body := [Ui.row([Ui.grow(Ui.title(Models.full_name(p)))] + acts, 8), steps(w, p),
		Ui.figures([["Time left", left if not p.paused else T.t("paused"), T.t("in this phase")], ["Spent so far", T.money(spent), T.t("{n} for computing", {"n": T.money(p.cost.computing)})], ["GPU use", T.pct(p.use) if p.stage == "training" else "–", T.t("{n} units of computing", {"n": T.dec(p.cu, 1)}) if p.stage == "training" else ""],
			["Graphics memory", T.gb(p.vram), T.t("{n} available", {"n": T.gb(p.get("vram_have", 0.0))}) if p.stage == "training" else ""], ["Loss", T.dec(p.log[-1].loss, 2) if p.log else "–", T.t("checked: {n}", {"n": T.dec(p.log[-1].val, 2)}) if p.log else ""], ["Expected capability", T.dec(p.goal, 0), T.t("{n} setbacks", {"n": int(p.setbacks)}) if int(p.setbacks) else ""]])]
	if p.stage != "evaluating":
		var rates := {}
		for r in Ai.RATES:
			rates[r] = rate_text(r)
		body.append(Ui.row([Ui.field("Learning rate", Ui.pick(rates, d.lr, func(k): Game.act(Models.change_rate(w, id, k), "The learning rate is changed.")), "One step lower in the last third makes a slightly better model."),
			Ui.field("Cluster", Ui.pick(cluster_names(w), d.cluster if cluster_names(w).has(d.cluster) else "all", func(k): Game.act(Models.change_cluster(w, id, k), "The run moves to that cluster.")), T.t("{method}, batch {batch}, {epochs} epochs", {"method": "=" + Ai.METHODS[d.method].name, "batch": int(d.batch), "epochs": int(d.epochs)}))], 16))
	if p.log.size() > 1:
		body.append(Screens.two(Ui.col([Ui.strong("Loss"), loss_chart(p.log)], 4), Ui.col([Ui.strong("GPU use"), Chart.lines(Screens.one("GPU use", p.log.map(func(x): return x.use), Ui.SERIES[2]), p.log.map(func(x): return T.day(int(x.day))), func(v): return T.pct(v), 150.0)], 4)))
	return Ui.panel(body, 18, 12)

static func loss_chart(log: Array) -> Control:
	return Chart.lines([{"name": "Training", "color": Ui.SERIES[0], "points": log.map(func(x): return x.loss)}, {"name": "Unseen data", "color": Ui.SERIES[1], "points": log.map(func(x): return x.val)}], log.map(func(x): return T.day(int(x.day))), func(v): return T.dec(v, 1), 150.0)

static func report(app: App, w: Dictionary, r: Dictionary) -> void:
	app.dialog(T.t("Training report: {name}", {"name": Models.full_name(r)}), func(a: App, b: VBoxContainer):
		b.add_child(Ui.figures([["Capability", T.dec(r.capability, 1) if r.capability > 0.0 else "–", STATES[r.state]], ["Loss", T.dec(r.loss, 2), T.t("checked: {n}", {"n": T.dec(r.val, 2)})], ["GPU use", T.pct(r.use), T.t("on average")], ["Cost", T.money(r.cost), T.t("{n} for computing", {"n": T.money(r.costs.computing)})]]))
		if r.log.size() > 1:
			b.add_child(loss_chart(r.log))
		b.add_child(Ui.soft("{method} on {cluster}, {start} to {end}. {epochs} epochs, learning rate {lr}, batch {batch}, {n} setbacks.", {"method": "=" + Ai.METHODS[r.method].name, "cluster": cluster_text(r.cluster), "start": T.day(int(r.started)), "end": T.day(int(r.ended)), "epochs": int(r.epochs), "lr": rate_text(r.lr), "batch": int(r.batch), "n": int(r.setbacks)}))
		if r.sets:
			b.add_child(Ui.soft("Data: {list}", {"list": ", ".join(r.sets.map(func(s): return Data.label(s)))}))
		var m := Rnd.model(w, int(r.model))
		if m and m.parts:
			b.add_child(Ui.strong("What shaped the result"))
			b.add_child(parts_view(m.parts, m.capability))
		b.add_child(Ui.soft("Simulated: no real model was trained.", {}, 13)), 660.0)

# ---------- model registry ----------

static func registry(app: App, w: Dictionary) -> Control:
	var families := {"": "Every family"}
	for n in Models.families(w):
		families[n] = n
	var now: String = app.ui_state.get("family", "")
	if not families.has(now):
		now = ""
	var pick := Ui.pick(families, now, func(k): app.ui_state.family = k; app.redraw())
	pick.custom_minimum_size.x = 190
	pick.size_flags_horizontal = Control.SIZE_SHRINK_END
	var full: bool = app.ui_state.get("registry_all", false)
	var list: Array = w.models.filter(func(m): return now == "" or m.name == now)
	var every := list.size()
	if not full: # what matters today: in use, the newest and the best of each family
		var old := Models.leftovers(w).map(func(m): return int(m.id))
		list = list.filter(func(m): return not m.retired and not old.has(int(m.id)))
	list.reverse()
	var spare := Models.leftovers(w).size()
	var tools := Ui.row([Ui.check(T.t("Show old and retired versions too ({n})", {"n": every}), full, func(on): app.ui_state["registry_all"] = on; app.redraw()), Ui.space(),
		Ui.disabled(Ui.button("Put {n} old versions away", func(): app.confirm("Put the old versions away?", "{n} versions that no product uses leave storage and every list. Their records stay. The newest and the best of each family are kept.", "Put them away", func(): Game.act(Models.retire_leftovers(w), "The old versions are in the archive."), {"n": spare}), "", {"n": spare}), "" if spare > 0 else "There are no old versions to put away.")], 10)
	var rows := []
	for m in list:
		var used: Array = w.products.filter(func(p): return p.stage != "retired" and int(p.model) == int(m.id)).map(func(p): return p.name)
		rows.append(["#%04d" % int(m.id), Ui.button(Models.full_name(m), func(): app.go("model", int(m.id)), "link"), Ui.pair(Ai.CATEGORIES[m.category].name, T.t("{n}, {arch}", {"n": Models.label_params(m.params), "arch": "=" + Ai.ARCHS[m.arch].name})), Ui.meter("", T.dec(m.capability, 1), m.capability / 120.0, Ui.SERIES[0]), T.dec(m.fine, 0), T.dec(m.rep, 0), T.money(m.total), T.day(int(m.day)), T.t("Retired") if m.retired else (", ".join(used) if used else T.t("not used yet"))])
	return Ui.col([Screens.head("Model registry", "Every model the company has finished, with its history, its cost and its name in the market.", [pick]),
		Ui.panel([tools, Ui.table([["ID", 0.55], ["Model", 1.1], ["Design", 1.8], ["Capability", 1.1], ["Quality", 0.6, true], ["Reputation", 0.75, true], ["Cost", 0.75, true], ["Released", 1.05, true], ["Used by", 1.1]], rows, "No model has passed evaluation yet.")])], 16)

static func model(app: App, w: Dictionary, id: int) -> Control:
	var m := Rnd.model(w, id)
	if m.is_empty():
		return registry(app, w)
	var used: Array = w.products.filter(func(p): return p.stage != "retired" and int(p.model) == id)
	var dep := Hosting.of_model(w, id)
	var acts := [Ui.button("Model registry", func(): app.go("registry"))]
	if not m.retired:
		acts.append(Ui.button("Talk to it", func(): app.go("talk", id)))
		acts.append(Ui.button("New version", func(): design_for(app, w, id), "main"))
		if dep.is_empty():
			acts.append(Ui.button("Deploy", func(): Game.act(Hosting.deploy(w, id), "The model runs on our servers.")))
		acts.append(Ui.disabled(Ui.button("Retire", func(): app.confirm("Retire {name}?", "It leaves storage and can't be used or improved any more. Its record stays.", "Retire", func(): Game.act(Models.retire(w, id)), {"name": Models.full_name(m)}), "danger"), "A product still uses this model." if used else ""))
	var facts := [["Model ID", "#%04d" % id], ["Kind of model", Ai.CATEGORIES[m.category].name], ["Architecture", Ai.ARCHS[m.arch].name], ["Parameters", Models.label_params(m.params)], ["Context length", Ai.CONTEXTS[int(m.context)].name], ["Quantisation", Ai.QUANTS[m.quant].name], ["Languages", ", ".join(m.langs.map(func(l): return T.t(Ai.LANGS[l])))], ["Made for", C.SEGMENTS[m.focus].name], ["Training method", Ai.METHODS[m.method].name],
		["Settings", T.t("{epochs} epochs, learning rate {lr}, batch {batch}", {"epochs": int(m.settings.epochs), "lr": rate_text(m.settings.lr), "batch": int(m.settings.batch)})], ["Research team", ", ".join(m.team.slice(0, 5)) if m.team else "–"], ["Development time", T.t("{n} days", {"n": int(m.took)})], ["Released", T.day(int(m.day))], ["Used by", ", ".join(used.map(func(p): return p.name)) if used else T.t("not used yet")]]
	var info := []
	for f in facts:
		info.append(Ui.row([Ui.grow(Ui.text(f[0], {}, 14, Ui.SOFT), 0.8), Ui.grow(Ui.para(f[1], {}, 14), 1.4)], 8))
	var cost := []
	for x in [["data", "Data"], ["computing", "Computing"], ["people", "Salaries of the engineers"], ["budget", "Extra development budget"]]:
		cost.append([T.t(x[1]), T.money(m.cost.get(x[0], 0.0))])
	cost.append([Ui.strong("Together"), Ui.strong(T.money(m.total))])
	var up := Models.lineage(w, m)
	up.reverse()
	var line := []
	for x in up:
		line.append([Ui.button(Models.full_name(x), func(): app.go("model", int(x.id)), "link") if int(x.id) != id else Ui.strong(Models.full_name(x)), Ai.METHODS[x.method].name, T.dec(x.capability, 1), T.day(int(x.day))])
	var sets: Array = m.sets.map(func(s): return [Data.label(s), Lab.tokens_text(s.tokens), T.dec(s.quality, 0), Ai.LICENCES[s.licence].name])
	var tests := []
	for i in range(w.benchmarks.size() - 1, -1, -1):
		var b: Dictionary = w.benchmarks[i]
		if int(b.model) == id:
			tests.append([T.day(int(b.day)), "Independent laboratory" if b.kind == "independent" else "Own tests", T.dec(b.average, 0)])
	var page := Ui.col([Screens.head(Models.full_name(m), "", acts),
		Ui.figures([["Capability", T.dec(m.capability, 1), T.t("best rival {n}", {"n": T.dec(Market.best_rival_capability(w), 0)})], ["Model quality", T.dec(m.fine, 0), T.t("how cleanly it was made")], ["Market reputation", T.dec(m.rep, 0), T.t("of 100")], ["Popularity", T.pct(m.popularity), T.t("of your customers")], ["Development cost", T.money(m.total), ""], ["Serving 1,000 customers", T.t("{n} units", {"n": T.dec(Models.serve_cost(m), 2)}), T.t("of computing")]])], 16)
	if m.get("known", false):
		page.add_child(Wires.fault(w, m))
	page.add_child(Screens.two(Ui.section("Design", info), Ui.col([Ui.section("What shaped the result", [parts_view(m.parts, m.capability) if m.parts else Ui.soft("This model was made before the company kept training reports.")]), Ui.section("Development cost", [Ui.table([["", 2.0], ["", 1.0, true]], cost)])], 16)))
	page.add_child(Ui.section("Benchmarks", [_scores(w, [m]), Ui.button("Compare in the benchmark centre", func(): app.ui_state.bench_a = id; app.go("bench"), "link")]))
	page.add_child(Screens.two(Ui.section("Earlier versions", [Ui.table([["Model", 1.2], ["Method", 1.4], ["Capability", 0.8, true], ["Date", 1.1, true]], line)]), Ui.section("Training data", [Ui.table([["Dataset", 1.6], ["Tokens", 0.9, true], ["Quality", 0.6, true], ["Licence", 1.3]], sets, "The datasets of this model weren't recorded.")])))
	page.add_child(Ui.section("Tests", [Ui.table([["Date", 1.0], ["By", 1.6], ["Average score", 0.8, true]], tests)]))
	return page

# ---------- benchmarks ----------

## One row for each benchmark, one bar for each model.
static func _scores(w: Dictionary, list: Array, names: Array = []) -> Control:
	var heads := [["Benchmark", 1.3]]
	var all := []
	for i in list.size():
		heads.append([names[i] if names else Models.full_name(list[i]), 1.2])
		all.append(_scores_of(w, list[i]))
	var rows := []
	for k in Ai.DIMS:
		var row := [Ui.text(Ai.DIMS[k], {}, 14)]
		var top := 0.0
		for s in all:
			top = maxf(top, s[k])
		for i in all.size():
			row.append(Ui.meter("", T.dec(all[i][k], 0), all[i][k] / 100.0, Ui.SERIES[i] if all.size() == 1 or all[i][k] >= top - 0.01 else Ui.SERIES[i].lerp(Ui.CARD, 0.5)))
		rows.append(row)
	return Ui.table(heads, rows)

## Scores of one of the player's models (as last tested) or of a rival ({"rival": record}).
static func _scores_of(w: Dictionary, m: Dictionary) -> Dictionary:
	var out := {}
	if m.has("rival"):
		for k in Ai.DIMS:
			out[k] = Rivals.claimed(m.rival, k)
		return out
	var t := Models.latest_test(w, int(m.id))
	for k in Ai.DIMS:
		out[k] = t.scores[k] if t else Models.score(Models.skill(m, k))
	return out

static func bench(app: App, w: Dictionary) -> Control:
	var page := Ui.col([Screens.head("Benchmark centre", "Scores from 0 to 100. They follow from a model's data, design and training, and customers feel them.")], 16)
	var own := {}
	for m in Chooser.usable(w):
		own[int(m.id)] = Models.full_name(m)
	var others := {}
	for r in w.rivals:
		if r.alive:
			others[r.id] = "%s: %s" % [r.name, Models.full_name(r.models[-1])]
	var list := []
	var names := []
	var a := {}
	if own:
		if not own.has(int(app.ui_state.get("bench_a", 0))):
			app.ui_state.bench_a = int(Chooser.best(Chooser.usable(w), "").id)
		a = Rnd.model(w, int(app.ui_state.bench_a))
		list.append(a)
		names.append(Models.full_name(a))
	var more := {0: "Nobody"}
	more.merge(own)
	more.erase(int(a.get("id", -1)))
	var b := int(app.ui_state.get("bench_b", 0))
	if more.has(b) and b != 0:
		list.append(Rnd.model(w, b))
		names.append(own[b])
	var rid: String = app.ui_state.get("bench_r", others.keys()[0] if others else "")
	if not others.has(rid) and others:
		rid = others.keys()[0]
	var r := Rivals.find(w, rid)
	if r:
		list.append({"rival": r})
		names.append("%s, %s" % [Models.full_name(r.models[-1]), r.name])
	var picks := []
	if own:
		picks.append(Chooser.field(app, w, "Your model", int(app.ui_state.bench_a), {}, func(k): app.ui_state.bench_a = k; app.redraw()))
		picks.append(Chooser.field(app, w, "Another of yours", b if more.has(b) else 0, {"none": "Nobody", "list": Chooser.usable(w).filter(func(m): return int(m.id) != int(a.id))}, func(k): app.ui_state.bench_b = k; app.redraw()))
	picks.append(Ui.field("Rival", Ui.pick(others, rid, func(k): app.ui_state.bench_r = k; app.redraw())))
	var side := [Ui.row(picks, 14), _scores(w, list, names)]
	var notes := Ui.flow([], 8)
	if a:
		var t := Models.latest_test(w, int(a.id))
		notes.add_child(Ui.disabled(Ui.button("Independent test of {name} ({cost})", func(): Game.act(Models.test(w, int(a.id)), "The results are public."), "main", {"name": Models.full_name(a), "cost": T.money(Models.test_cost(w))}), "An independent laboratory already tested this model." if t.get("kind", "") == "independent" else ""))
	if r:
		notes.add_child(Ui.disabled(Ui.button("Have {name} tested ({cost})", func(): Game.act(Rivals.test(w, rid), "Now you know its real scores."), "", {"name": Models.full_name(r.models[-1]), "cost": T.money(Models.test_cost(w))}), "An independent laboratory already tested this model." if r.models[-1].tested else ""))
	side.append(notes)
	side.append(Ui.soft("Your own tests are a little uncertain, and rivals publish flattering figures. An independent laboratory measures exactly, and its results are public: being first in a benchmark earns attention.", {}, 13))
	page.add_child(Ui.section("Side by side", side))
	if a:
		var scores := _scores_of(w, a)
		var x := Models.extremes(scores)
		var good := []
		for k in x[0]:
			good.append(Ui.meter(Ai.DIMS[k], T.dec(scores[k], 0), scores[k] / 100.0, Ui.GOOD))
		var weak := []
		for k in x[1]:
			weak.append(Ui.meter(Ai.DIMS[k], T.dec(scores[k], 0), scores[k] / 100.0, Ui.AMBER))
			weak.append(Ui.soft(Models.ADVICE[k], {}, 13))
		page.add_child(Screens.two(Ui.section("Strengths of {name}", good, {"name": Models.full_name(a)}), Ui.section("Weaknesses, and what helps", weak)))
	var dim: String = app.ui_state.get("bench_dim", "coding")
	var pick := Ui.pick(Ai.DIMS, dim, func(k): app.ui_state.bench_dim = k; app.redraw())
	pick.custom_minimum_size.x = 230
	pick.size_flags_horizontal = Control.SIZE_SHRINK_END
	var board := []
	for q in w.rivals:
		if q.alive:
			board.append([Rivals.claimed(q, dim), Models.full_name(q.models[-1]), q.name, false, q.models[-1].params])
	for id in own:
		var m := Rnd.model(w, id)
		board.append([_scores_of(w, m)[dim], Models.full_name(m), w.co.name, true, m.params])
	board.sort_custom(func(p, q): return p[0] > q[0])
	var rows := []
	for i in mini(14, board.size()):
		var o: Array = board[i]
		rows.append([str(i + 1), Ui.strong(o[1], {}, 14, Ui.ACCENT if o[3] else Ui.INK), o[2], Models.label_params(o[4]), Ui.meter("", T.dec(o[0], 0), o[0] / 100.0, Ui.ACCENT if o[3] else Color("3d5064"))])
	page.add_child(Ui.panel([Ui.row([Ui.grow(Ui.title("Ranking")), pick]), Ui.table([["", 0.2], ["Model", 1.2], ["Company", 1.2], ["Parameters", 0.9, true], ["Score", 2.0]], rows)]))
	return page
