class_name Models
extends RefCounted
## Designing, training, testing and versioning the company's simulated
## models. A "training run" is arithmetic on the figures below: loss, memory
## and utilisation are game statistics. No real model is trained, no file is
## loaded, and the player's own graphics card is never used.
##
## evaluate() is the one place that decides what a design is worth. The form,
## the forecast, the finished model and its report all use it, so what the
## player reads is what happens.

const SCORE_MID := 46.0
const SCORE_WIDTH := 17.0
const CLUSTER_LABELS := {"all": "All computing", "cloud": "Rented cloud", "spot": "Leftover cloud computing"}

# ---------- sizes ----------

## A number of parameters in the measures of 2027: what was large in its time counts as large.
static func rel(params: float) -> float:
	return params * Era.size

## The same number of parameters, apart from rounding.
static func same(a: float, b: float) -> bool:
	return absf(log(maxf(a, 1e-9) / maxf(b, 1e-9))) < 0.01

## What a model of a size class usually has today.
static func usual_params(size: String) -> float:
	return Ai.CLASS_PARAMS[size] if Era.size == 1.0 else nearest(Ai.PARAMS, Ai.CLASS_PARAMS[size] / Era.size)

## Reads a value for any number of parameters between the anchors.
static func at_size(params: float, key: String) -> float:
	var a: Array = Ai.ANCHORS
	params = rel(params)
	params = clampf(params, a[0].p, a[-1].p)
	for i in range(1, a.size()):
		if params <= a[i].p:
			var t: float = log(params / a[i - 1].p) / log(a[i].p / a[i - 1].p)
			if key == "base":
				return lerpf(a[i - 1].base, a[i].base, t)
			return a[i - 1][key] * pow(a[i][key] / a[i - 1][key], t)
	return a[-1][key]

static func size_of(params: float) -> String:
	for k in Ai.CLASS_MAX:
		if rel(params) <= Ai.CLASS_MAX[k]:
			return k
	return "frontier"

static func params_open(w: Dictionary, params: float) -> bool:
	return Rnd.size_open(w, size_of(params)) and (rel(params) <= 700.0 or int(w.co.stage) >= 5) and not tiny(params)

## A size from years ago that nobody would train today.
static func tiny(params: float) -> bool:
	return rel(params) < 0.08

static func label_params(params: float) -> String:
	if params >= 1000.0:
		return T.t("{n} trillion", {"n": T.dec(params / 1000.0, 1)})
	if params < 0.00095:
		return T.t("{n} thousand", {"n": T.dec(params * 1e6, 0)})
	if params < 0.095:
		return T.t("{n} million", {"n": T.dec(params * 1000.0, 0)})
	return T.t("{n} billion", {"n": T.dec(params, 1 if params < 1.0 else 0)})

# ---------- model records ----------

static func skill(m: Dictionary, dim: String) -> float:
	return m.skills.get(dim, m.capability) if m.has("skills") else m.capability

## How well a model suits a market, on the scale of capability.
static func fit(m: Dictionary, seg: String) -> float:
	if not m.has("skills"):
		return m.capability + (4.0 if m.get("focus", "") == seg else 0.0)
	var s := 0.0
	for k in Ai.SEGMENT_DIMS[seg]:
		s += Ai.SEGMENT_DIMS[seg][k] * m.skills[k]
	return s

## Computing for 1,000 ordinary customers.
static func serve_cost(m: Dictionary) -> float:
	return m.get("serve", C.SIZES[m.size].serve)

static func score(ability: float) -> float:
	return 100.0 / (1.0 + exp(-(ability - SCORE_MID) / SCORE_WIDTH))

static func family(w: Dictionary, name: String) -> Array:
	return w.models.filter(func(m): return m.name == name)

static func families(w: Dictionary) -> Array:
	var out := []
	for m in w.models:
		if not out.has(m.name):
			out.append(m.name)
	return out

static func full_name(m: Dictionary) -> String:
	return "%s %s" % [m.name, m.version]

# ---------- versions ----------

static func _latest(w: Dictionary, name: String) -> Array:
	var major := 0
	var minor := 0
	for m in family(w, name) + w.programs.filter(func(p): return p.name == name):
		var v: PackedStringArray = m.version.split(".")
		if int(v[0]) > major or (int(v[0]) == major and int(v[1]) > minor):
			major = int(v[0])
			minor = int(v[1])
	return [major, minor]

## What a version number promises: need = points more than the family's best so
## far, low = the least capability, fame = trust won when kept, loss when broken.
const STEPS := {
	"first": {"text": "First attempt: nobody expects much"},
	"early": {"text": "Early version for testers: faults are forgiven"},
	"preview": {"text": "Preview: it should be useful", "need": 0.0, "low": 14.0, "fame": 1.0, "loss": 1.2},
	"nearly": {"text": "Nearly finished: only small faults are forgiven", "need": 0.0, "low": 17.0, "fame": 1.6, "loss": 2.0},
	"small": {"text": "Small update"},
	"larger": {"text": "Larger update: it should be clearly better", "need": 1.5, "low": 14.0, "fame": 1.0, "loss": 1.2},
	"big": {"text": "Big update: customers should notice it on the first day", "need": 2.5, "low": 16.0, "fame": 1.6, "loss": 2.0},
	"release": {"text": "Full release: customers expect a finished model", "need": 4.0, "low": 20.0, "fame": 2.5, "loss": 3.0},
	"generation": {"text": "New generation: customers expect a big step", "need": 4.0, "low": 20.0, "fame": 2.5, "loss": 3.0},
	"beyond": {"text": "New generation and a half: customers expect even more", "need": 5.5, "low": 22.0, "fame": 3.2, "loss": 3.8},
	"leap": {"text": "Skips a generation: customers expect something they have never seen", "need": 7.5, "low": 25.0, "fame": 4.0, "loss": 4.8},
}

## The version numbers a new model may carry: {number: which of the steps it is}
static func steps(w: Dictionary, parent: Dictionary) -> Dictionary:
	if parent.is_empty():
		return {"0.1": "first", "0.3": "early", "0.5": "preview", "0.9": "nearly", "1.0": "release"}
	var v := _latest(w, parent.name)
	var major := int(v[0])
	var minor := int(v[1])
	var larger := (int(minor / 5.0) + 1) * 5
	if larger == minor + 1:
		larger += 5
	return {"%d.%d" % [major, minor + 1]: "small", "%d.%d" % [major, larger]: "larger", "%d.%d" % [major, 9 if minor < 4 else larger + 5]: "big",
		"%d.0" % (major + 1): "release" if major == 0 else "generation", "%d.5" % (major + 1): "beyond", "%d.0" % (major + 2): "leap"}

## {number: what it promises}
static func versions(w: Dictionary, parent: Dictionary) -> Dictionary:
	var out := steps(w, parent)
	for k in out:
		out[k] = STEPS[out[k]].text
	return out

static func default_version(w: Dictionary, parent: Dictionary, same_size: bool) -> String:
	var all := steps(w, parent)
	return all.keys()[0] if parent.is_empty() or same_size else "%d.0" % (int(_latest(w, parent.name)[0]) + 1)

# ---------- designs ----------

## What an architecture is worth today: old ones fall behind.
static func arch_cap(id: String) -> float:
	var a: Dictionary = Ai.ARCHS[id]
	return a.cap - a.get("fades", 0.0) * maxf(0.0, Era.year - a.get("fades_from", 9999.0))

## The design most teams would take today.
static func usual_arch(w: Dictionary, own := true) -> String:
	if own and w.rnd.done.has("transformer"):
		return "tuned"
	if Era.open(Ai.ARCHS.basic) and arch_cap("rnn") < 1.0:
		return "basic"
	if own and option_open(w, Ai.ARCHS, "rnn"):
		return "rnn"
	return "basic" if Era.open(Ai.ARCHS.basic) else "stat"

static func blank(w: Dictionary) -> Dictionary:
	var home: String = Ai.REGION_LANGS[w.co.region][0]
	return {"name": "", "category": "general", "params": usual_params("small"), "arch": usual_arch(w, false), "context": 8, "quant": "full", "langs": ["en"] if home == "en" else ["en", home], "method": "pretrain", "focus": w.co.focus,
		"sets": [], "cluster": "all", "epochs": 1, "lr": 0.0003, "batch": 128, "budget": 0.0, "max_days": 0, "max_cost": 0.0, "bits": "half", "keep": "daily", "when": "always", "trial": false, "order": false, "auto": false, "version": "", "parent": 0}

## A sensible starting point; the form lets the player change every part of it.
static func design(w: Dictionary, parent := {}) -> Dictionary:
	var d := blank(w)
	d.arch = usual_arch(w)
	if not parent.is_empty():
		for k in ["name", "category", "params", "arch", "context", "quant", "focus"]:
			d[k] = parent.get(k, d[k])
		d.langs = parent.get("langs", d.langs).duplicate()
		d.parent = int(parent.id)
		d.method = "continued"
	d.sets = best_sets(w, d)
	advise(w, d)
	return d

## The datasets the team would take: the best ones first, until there is enough.
static func best_sets(w: Dictionary, d: Dictionary) -> Array:
	var need := tokens_needed(d)
	var kind: String = Ai.SEGMENT_DOMAIN[d.focus]
	var list := Data.usable(w).filter(func(x): return x.licence != "unclear")
	list.sort_custom(func(a, b): return Data.quality(a) + 25.0 * a.mix.get(kind, 0.0) > Data.quality(b) + 25.0 * b.mix.get(kind, 0.0))
	var out := []
	var sum := 0.0
	for x in list:
		if sum >= need and not out.is_empty():
			break
		out.append(int(x.id))
		sum += x.tokens
	return out

static func tokens_needed(d: Dictionary) -> float:
	return maxf(0.3, 20.0 * rel(d.params) * Ai.METHODS[d.method].tokens)

static func best_batch(params: float) -> float:
	return clampf(128.0 * pow(rel(params) / 3.0, 0.3), 32.0, 2048.0)

static func best_rate(d: Dictionary) -> float:
	return 0.0003 * Ai.METHODS[d.method].lr * sqrt(d.batch / best_batch(d.params)) * pow(rel(d.params) / 3.0, -0.08)

static func nearest(list: Array, x: float) -> Variant:
	var best: Variant = list[0]
	for v in list:
		if absf(log(v / x)) < absf(log(best / x)):
			best = v
	return best

## The team's own advice for the settings of a run.
static func advise(w: Dictionary, d: Dictionary) -> void:
	d.batch = nearest(Ai.BATCHES, best_batch(d.params))
	d.lr = nearest(Ai.RATES, best_rate(d))
	var m: Dictionary = Ai.METHODS[d.method]
	if m.tokens >= 0.4:
		var have := Data.blend(w, d.sets).tokens as float
		d.epochs = nearest(Ai.EPOCHS, clampf(tokens_needed(d) / maxf(0.1, have), 1.0, 4.0))
	else:
		d.epochs = int(m.epochs)

static func method_open(w: Dictionary, id: String) -> bool:
	var m: Dictionary = Ai.METHODS[id]
	return int(m.stage) <= int(w.co.stage) and Era.open(m) and (not m.has("topic") or w.rnd.done.has(m.topic))

static func option_open(w: Dictionary, table: Dictionary, id: Variant) -> bool:
	var x: Dictionary = table[id]
	return int(x.get("stage", 0)) <= int(w.co.stage) and Era.open(x) and (not x.has("topic") or w.rnd.done.has(x.topic))

## An architecture whose time is over: no new model starts with it.
static func outdated(arch: String) -> bool:
	return Era.year >= Ai.ARCHS[arch].get("until", 9999.0)

## The part of a design the company can't build; "". What a model already is
## stays open to it: old models can be improved, they only fall behind.
static func closed_part(w: Dictionary, d: Dictionary) -> String:
	var own: Dictionary = {} if Ai.METHODS[d.method].new else Rnd.model(w, int(d.parent))
	for x in [["arch", Ai.ARCHS, "That architecture needs a research topic or a later company stage first."], ["category", Ai.CATEGORIES, "That kind of model needs a later time or company stage."], ["context", Ai.CONTEXTS, "A context that long needs a research topic first."], ["quant", Ai.QUANTS, "That quantisation needs a research topic first."]]:
		if option_open(w, x[1], d[x[0]]) or own.get(x[0]) == d[x[0]]:
			continue
		if x[0] == "arch" and outdated(d.arch):
			return "That architecture is out of date. Choose a newer one."
		return x[2]
	return ""

## The same model built again from the beginning with today's usual architecture, in a size of today.
static func renewed(w: Dictionary, d: Dictionary) -> Dictionary:
	var out := d.duplicate(true)
	out.method = "pretrain"
	out.arch = usual_arch(w)
	if tiny(out.params):
		out.params = usual_params("small")
	out.version = ""
	out.sets = best_sets(w, out)
	advise(w, out)
	return out

## What stops a design; "" when it can start.
static func problem(w: Dictionary, d: Dictionary) -> String:
	if not Ai.CATEGORIES.has(d.category) or not Ai.ARCHS.has(d.arch) or not Ai.METHODS.has(d.method) or not Ai.CONTEXTS.has(d.context) or not Ai.QUANTS.has(d.quant) or not C.SEGMENTS.has(d.focus):
		return "Choose a size, a data plan and a market."
	if tiny(d.params):
		return "That size belongs to the past: it's too small for today. Build the model again in a larger one."
	if not params_open(w, d.params):
		return "Your company can't train models of that size yet."
	if not Staff.covered(w, "ml"):
		return "Hire someone for machine learning engineering first."
	if w.programs.size() >= 1 + int(w.co.stage):
		return "The team can't run more programmes at the same time."
	if not method_open(w, d.method):
		return "That training method needs a research topic first."
	var body := closed_part(w, d)
	if body != "":
		return body
	if rel(d.params) > Ai.CATEGORIES[d.category].get("max", 1e9):
		return "A small efficient model can't have that many parameters."
	var parent := Rnd.model(w, int(d.parent))
	for x in [[Ai.PRECISION, d.get("bits", "half")], [Ai.SAVING, d.get("keep", "daily")], [Ai.WHEN, d.get("when", "always")]]:
		if not x[0].has(x[1]) or not option_open(w, x[0], x[1]):
			return "That way of training needs a research topic first."
	if d.get("order", false) and not w.rnd.done.has("curriculum") or d.get("auto", false) and not w.rnd.done.has("schedules"):
		return "That way of training needs a research topic first."
	if Ai.METHODS[d.method].get("teacher", false) and (parent.is_empty() or parent.retired):
		return "A student needs a teacher: choose one of your models."
	if not Ai.METHODS[d.method].new and (parent.is_empty() or parent.retired):
		return "That method improves an earlier model. Choose one."
	if d.langs.is_empty():
		return "Choose at least one language."
	var name: String = d.name.strip_edges().lstrip("=")
	if name == "":
		return "Give the model a name."
	if parent.is_empty() and (w.models.any(func(m): return m.name == name) or w.programs.any(func(p): return p.name == name)):
		return "Another model already has that name. Improve it, or choose a new name."
	if d.version != "" and not versions(w, parent).has(d.version):
		return "That version number is already taken."
	if d.sets.is_empty():
		return "Choose at least one dataset."
	if d.sets.any(func(id): return Data.find(w, int(id)).get("archived", true)):
		return "That dataset no longer exists."
	if Infra.storage_used(w) + at_size(d.params, "tb") > Infra.storage(w):
		return "There isn't enough storage for this model. Buy storage or retire an old model."
	if d.budget < 0.0 or w.fin.cash < d.budget * 0.5:
		return "There isn't enough cash for that."
	return ""

# ---------- what a design is worth ----------

## Points lost to the settings: {rate, batch, epochs, sum}
static func settings_loss(w: Dictionary, d: Dictionary, tokens: float) -> Dictionary:
	var m: Dictionary = Ai.METHODS[d.method]
	var out := {}
	out["rate"] = minf(10.0, 4.5 * pow(maxf(0.0, absf(log(d.lr / best_rate(d)) / log(10.0)) - 0.28), 1.3))
	out["batch"] = 0.35 * pow(maxf(0.0, absf(log(d.batch / best_batch(d.params)) / log(2.0)) - 1.0), 1.4)
	if m.tokens >= 0.4:
		out["epochs"] = 0.7 * maxf(0.0, d.epochs - clampf(ceilf(tokens_needed(d) / maxf(0.1, tokens)), 1.0, 4.0))
	else:
		out["epochs"] = 0.3 * maxf(0.0, d.epochs - m.epochs - 1.0) + 0.35 * maxf(0.0, m.epochs - d.epochs)
	out["sum"] = out.rate + out.batch + out.epochs
	return out

static func _team(w: Dictionary) -> float:
	return Staff.avg_skill(w, "ml") * 0.65 + Staff.avg_skill(w, "research") * 0.35

## blend: the data as it was when the run began; without it, the chosen datasets as they are now.
## {parts: [[what, points]], capability, skills, work, compute, days, cu, vram_need, vram_have, use, money, serve, tb, risk, volume, blend, settings}
static func evaluate(w: Dictionary, d: Dictionary, blend := {}, penalty := -1.0) -> Dictionary:
	var m: Dictionary = Ai.METHODS[d.method]
	var arch: Dictionary = Ai.ARCHS[d.arch]
	var cat: Dictionary = Ai.CATEGORIES[d.category]
	var ctx: Dictionary = Ai.CONTEXTS[d.context]
	var quant: Dictionary = Ai.QUANTS[d.quant]
	var parent := Rnd.model(w, int(d.parent))
	var fresh: bool = m.new or d.method == "continued"
	if blend.is_empty():
		blend = Data.blend(w, d.sets)
	var lost := settings_loss(w, d, blend.tokens)
	if d.get("trial", false):
		lost.sum *= 0.5 # the trial run showed most of what is wrong with the settings
	if penalty >= 0.0:
		lost.sum = penalty
	var team := _team(w)
	var reach: float = blend.tokens * (1.0 + 0.45 * (minf(d.epochs, 4.0) - 1.0) if m.tokens >= 0.4 else 1.0) / tokens_needed(d)
	var volume: float = maxf(-16.0, 3.2 * log(maxf(0.01, reach)) / log(2.0)) if reach < 1.0 else minf(2.0, 0.7 * log(reach) / log(2.0))
	var parts := []
	var skills := {}
	var tuned := {}
	var gain_so_far := 0.0 # capability that tuning added since the last large run
	if fresh:
		var worth: float = (blend.quality - 45.0) / 50.0 * 9.0
		if worth > 0.0:
			worth *= (1.0 + Rnd.effect(w, "data")) * (0.7 + 0.6 * Staff.eff(w, "data"))
		parts = [["Size of the model", at_size(d.params, "base")], ["Research so far", Rnd.effect(w, "cap")], ["Architecture", arch_cap(d.arch)], ["Quality of the data", worth], ["Amount of data", volume], ["Skill of the team", (team - 50.0) / 50.0 * 7.0], ["Training settings", -lost.sum]]
		if d.method == "continued":
			gain_so_far = 0.5 * parent.get("gain", 0.0)
			parts.append(["Lessons from the earlier version", 1.8 + gain_so_far])
		if rel(d.params) <= 9.0 and Rnd.effect(w, "small") > 0.0:
			parts.append(["Learning from your strongest model", Rnd.effect(w, "small")])
		if m.get("teacher", false): # a good teacher lifts a small student a long way
			parts.append(["What the teacher knows", clampf((parent.get("capability", 0.0) - at_size(d.params, "base")) * 0.24, 0.0, 8.0)])
		if d.get("order", false):
			parts.append(["Easy material first", 0.9])
		if quant.cap != 0.0:
			parts.append(["Quantisation", quant.cap])
		if d.langs.size() > 2:
			parts.append(["Many languages", -0.4 * (d.langs.size() - 2) * clampf(pow(20.0 / rel(d.params), 0.3), 0.3, 1.6)])
	else:
		var before: Array = _since_pretraining(w, parent).filter(func(x): return x.get("method", "") == d.method)
		var good: float = clampf(0.35 + blend.quality / 100.0 * 0.85, 0.3, 1.2) * minf(1.0, sqrt(reach)) * pow(0.55, before.size()) * (0.7 + 0.6 * team / 100.0) * clampf(1.0 - lost.sum / 9.0, 0.0, 1.0)
		if m.get("labels", false):
			good *= 0.45 + 0.8 * blend.labels / 100.0
		var news: float = maxf(0.0, Rnd.effect(w, "cap") - _cap_then(parent)) * 0.12
		parts = [["The earlier version", parent.get("capability", 0.0) - parent.get("cut", 0.0) - Ai.QUANTS[parent.get("quant", "full")].cap], ["Training method", m.cap * good], ["Research since then", news]]
		gain_so_far = parent.get("gain", 0.0) + m.cap * good
		if quant.cap != 0.0:
			parts.append(["Quantisation", quant.cap])
		tuned = parent.get("tuned", {}).duplicate()
		var strong := 0.0
		for k in Ai.SEGMENT_DIMS[d.focus]:
			strong = maxf(strong, Ai.SEGMENT_DIMS[d.focus][k])
		for k in Ai.DIMS:
			var gain: float = m.get("focus", 0.0) * Ai.SEGMENT_DIMS[d.focus].get(k, 0.0) / strong + m.get("dims", {}).get(k, 0.0)
			gain = gain * good if gain > 0.0 else m.get("other", 0.0)
			tuned[k] = clampf(tuned.get(k, 0.0) + gain, -8.0, 16.0)
	if format_of(d).cap != 0.0:
		parts.append(["Number format", format_of(d).cap])
	if d.budget > 0.0:
		parts.append(["Extra development budget", minf(3.5, 1.1 * log(1.0 + d.budget / budget_unit(d)) / log(2.0))])
	var cap := 0.0
	for x in parts:
		cap += x[1]
	cap = maxf(5.0, cap)
	var own: Dictionary = _nature(w, d, blend) if fresh else parent.get("nature", _nature(w, d, blend))
	if d.method == "continued":
		for k in parent.get("tuned", {}):
			tuned[k] = parent.tuned[k] * 0.6
	for k in Ai.DIMS:
		skills[k] = maxf(1.0, cap + own.get(k, 0.0) + tuned.get(k, 0.0))
	# the work, the computing and the memory it takes
	var same: float = 1.0 if m.new else 0.0
	var work: float = at_size(d.params, "work") * m.work * (1.0 + 0.06 * maxf(0.0, d.langs.size() - 2.0) * same)
	var waste: float = 1.28 - 0.32 * Staff.eff(w, "training")
	var compute: float = at_size(d.params, "compute") * m.compute * arch.compute * ctx.compute * (1.0 - Rnd.effect(w, "train")) * waste * (0.55 + 0.45 * d.epochs / m.epochs) * (1.06 if d.get("trial", false) else 1.0) * (1.04 if d.get("order", false) else 1.0)
	var gear := gear_of(w, d, blend.tokens)
	var hands: float = maxf(0.05, Staff.could(w, "ml") + 0.35 * Staff.out(w, "data"))
	var off: float = log(d.lr / best_rate(d)) / log(10.0)
	var train_days: float = compute / maxf(0.02, gear.cu * gear.speed)
	return {"parts": parts, "capability": cap, "skills": skills, "nature": own, "tuned": tuned, "gain": gain_so_far, "work": work, "compute": compute, "days": work / hands + train_days + eval_days(w, d), "train_days": train_days, "cu": gear.cu, "speed": gear.speed, "use": gear.use,
		"vram_need": gear.need, "vram_have": gear.have, "money": compute / maxf(0.05, gear.speed) * Infra.cu_cost(w) / 30.0, "serve": at_size(d.params, "serve") * arch.serve * cat.serve * ctx.serve * quant.serve, "tb": at_size(d.params, "tb") * (1.0 if quant.serve == 1.0 else 0.6),
		"risk": 0.004 * (1.2 - Staff.eff(w, "training")) * (1.0 + 5.0 * maxf(0.0, off - 0.2)) * format_of(d).risk * (0.6 if d.get("trial", false) else 1.0), "volume": reach, "blend": blend, "settings": lost, "gap": 0.03 + 0.09 * lost.epochs + 0.02 * maxf(0.0, -volume)}

static func format_of(d: Dictionary) -> Dictionary:
	return Ai.PRECISION[d.get("bits", "half")]

## What the way of training does to its speed.
static func pace_of(d: Dictionary) -> float:
	return format_of(d).speed * Ai.SAVING[d.get("keep", "daily")].speed * (0.45 if d.get("when", "always") == "night" else 1.0)

static func budget_unit(d: Dictionary) -> float:
	return 3000.0 + at_size(d.params, "compute") * Ai.METHODS[d.method].compute * 8.0

static func budget_month(w: Dictionary) -> float:
	var s := 0.0
	for p in w.programs:
		if p.stage == "building" and not p.get("paused", false) and p.get("budget_left", 0.0) > 0.0:
			var hands: float = maxf(0.05, Staff.out(w, "ml") + 0.35 * Staff.out(w, "data") + Tasks.extra(w, "model", int(p.id)))
			s += minf(p.budget_left, p.budget_left / maxf(1.0, (p.work - p.work_done) / hands) * 30.0)
	return s

## What a model is good and bad at because of its design and its data, apart from its overall ability.
static func _nature(w: Dictionary, d: Dictionary, blend: Dictionary) -> Dictionary:
	var out := {}
	var focus: Dictionary = Ai.SEGMENT_DIMS[d.focus]
	for k in Ai.DIMS:
		var fed := 0.0
		for x in blend.mix:
			fed += blend.mix[x] * Ai.DOMAINS[x].feeds.get(k, 0.0)
		var v: float = 0.0 if k in ["turkish", "english", "languages", "context"] else clampf(10.0 * (sqrt(fed) - 0.33), -3.3, 6.0)
		v += Ai.CATEGORIES[d.category].dims.get(k, 0.0) + Ai.ARCHS[d.arch].dims.get(k, 0.0)
		if focus.has(k):
			v += 4.0
		out[k] = v
	out.context += Ai.CONTEXTS[d.context].dim
	out.instruction += 0.0 if w.rnd.done.has("instruct") or Era.year < 2020.0 else -2.0
	out.english += (-3.0 + 4.0 * minf(1.0, blend.langs.get("en", 0.0) / 0.35)) if d.langs.has("en") else -14.0
	out.turkish += (-6.0 + 8.0 * minf(1.0, blend.langs.get("tr", 0.0) / 0.12)) if d.langs.has("tr") else -14.0
	var others := 0.0
	for l in d.langs:
		if not l in ["en", "tr"]:
			others += minf(1.0, 0.25 + blend.langs.get(l, 0.0) / 0.06)
	out.languages += -9.0 + 2.6 * others + (2.0 if w.rnd.done.has("multilingual") else 0.0)
	return out

static func _cap_then(m: Dictionary) -> float:
	var s := 0.0
	for id in m.get("topics", []):
		s += C.TOPICS.get(id, {}).get("cap", 0.0)
	return s

## A model and its ancestors, back to the last one trained from the beginning.
static func _since_pretraining(w: Dictionary, m: Dictionary) -> Array:
	var out := []
	while not m.is_empty() and out.size() < 40:
		out.append(m)
		if m.get("method", "pretrain") in ["pretrain", "continued"]:
			break
		m = Rnd.model(w, int(m.parent))
	return out

static func lineage(w: Dictionary, m: Dictionary) -> Array:
	var out := [m]
	while int(out[-1].parent) != 0 and out.size() < 40:
		var up := Rnd.model(w, int(out[-1].parent))
		if up.is_empty():
			break
		out.append(up)
	return out

## The computing a run would get now: {cu, speed, use, need, have}
static func gear_of(w: Dictionary, d: Dictionary, tokens: float, shares := {}) -> Dictionary:
	var left: Dictionary = shares if not shares.is_empty() else Infra.split(w).left
	var cu := 0.0
	var use := 0.0
	var have := 0.0
	for c in Infra.clusters(w):
		if c.id == "edge" or not (d.cluster == "all" or d.cluster == c.id):
			continue
		var part: float = left.get(c.id, 0.0)
		cu += part
		use += part * c.use
		have += c.vram * (part / maxf(0.001, c.cu * c.train))
	use = use / cu if cu > 0.0 else 0.0
	var b: float = d.batch / best_batch(d.params)
	var need: float = rel(d.params) * 16.0 * Ai.ARCHS[d.arch].vram * Ai.CONTEXTS[d.context].vram * Ai.METHODS[d.method].vram * format_of(d).vram * clampf(0.8 + 0.2 * b, 0.8, 2.4)
	var fits: float = clampf(pow(have / need, 0.8), 0.12, 1.0)
	use *= (1.0 - 0.25 * exp(-1.6 * b)) * fits
	var tb: float = tokens * Ai.TB_PER_BILLION
	if tb > 1.0 and w.infra.flash < tb:
		use *= 0.95 # cards wait for the disks
	return {"cu": cu, "use": use, "speed": use / (Infra.NORMAL_USE * 0.95) * pace_of(d), "need": need, "have": have}

static func eval_days(w: Dictionary, d := {}) -> float:
	return 12.0 * (1.0 - Rnd.effect(w, "eval")) * (1.0 if d.is_empty() or Ai.METHODS[d.method].tokens >= 0.4 else 0.6)

# ---------- running a programme ----------

static func begin(w: Dictionary, d: Dictionary) -> String:
	var err := problem(w, d)
	if err != "":
		return err
	d = d.duplicate(true)
	var parent := Rnd.model(w, int(d.parent))
	if not parent.is_empty():
		d.name = parent.name
	d.name = d.name.strip_edges().lstrip("=").left(28)
	if d.version == "":
		d.version = default_version(w, parent, not parent.is_empty() and same(parent.get("params", d.params), d.params))
	var e := evaluate(w, d)
	var sets := []
	for id in e.blend.ids:
		var x := Data.find(w, id)
		x.used = int(x.used) + 1
		sets.append({"id": id, "name": x.name, "version": x.version, "tokens": x.tokens, "quality": Data.quality(x), "licence": x.licence})
	var step: String = steps(w, parent).get(d.version, "")
	w.programs.append({"id": World.id(w), "name": d.name, "version": d.version, "size": size_of(d.params), "plan": d.get("plan", ""), "focus": d.focus, "parent": int(d.parent), "stage": "building", "work": e.work, "work_done": 0.0, "compute": e.compute, "compute_done": 0.0, "eval": 0.0,
		"started": w.day, "setbacks": 0, "team": Staff.members(w, "ml").map(func(x): return x.id), "design": d, "step": step, "sets": sets, "blend": e.blend, "tb": e.tb, "goal": e.capability, "gap": e.gap, "paused": false, "budget_left": d.budget, "penalty": 0.0, "eased": false,
		"cost": {"data": d.get("data_cost", 0.0), "computing": 0.0, "people": 0.0, "budget": 0.0}, "log": [], "use": 0.0, "vram": e.vram_need, "use_sum": 0.0, "train_days": 0, "speed": 0.0, "cu": 0.0, "cut": 0.0})
	World.news(w, "models", "Work started on {model} {version}.", {"model": d.name, "version": d.version})
	return ""

static func find(w: Dictionary, id: int) -> Dictionary:
	for p in w.programs:
		if int(p.id) == id:
			return p
	return {}

static func pause(w: Dictionary, id: int, on: bool) -> String:
	var p := find(w, id)
	if p.is_empty():
		return "That programme has already ended."
	p.paused = on
	return ""

static func change_rate(w: Dictionary, id: int, lr: float) -> String:
	var p := find(w, id)
	if p.is_empty() or p.stage == "evaluating":
		return "That programme has already ended."
	var part: float = p.compute_done / p.compute
	if lr < p.design.lr and part >= 0.55 and part <= 0.92:
		p.eased = true
	p.design.lr = lr
	return ""

static func change_cluster(w: Dictionary, id: int, cluster: String) -> String:
	var p := find(w, id)
	if p.is_empty() or p.stage == "evaluating":
		return "That programme has already ended."
	p.design.cluster = cluster
	return ""

## Ends training now and evaluates the latest checkpoint.
static func finish_early(w: Dictionary, id: int) -> String:
	var p := find(w, id)
	if p.is_empty() or p.stage != "training":
		return "That programme isn't training."
	if p.compute_done < p.compute * 0.3:
		return "There is no useful checkpoint yet: wait until 30%."
	_cut(w, p, "You ended the training of {model} {version} at {n}%.")
	return ""

static func _cut(w: Dictionary, p: Dictionary, text: String) -> void:
	var part: float = p.compute_done / p.compute
	p.cut = 14.0 * pow(1.0 - part, 1.5)
	p.stage = "evaluating"
	World.news(w, "models", text, {"model": p.name, "version": p.version, "n": roundi(part * 100.0)})

## Small ups and downs that look alive, always the same for the same run and day.
static func wobble(seed_: int, day: int) -> float:
	return sin(seed_ * 12.9898 + day * 78.233) * 0.6 + sin(seed_ * 3.17 + day * 7.7) * 0.4

static func loss_now(p: Dictionary, part: float) -> float:
	var end: float = clampf(3.3 - 0.0235 * p.goal, 0.55, 3.2)
	return end + (9.2 - end) * exp(-5.2 * part) + (1.0 - part) * 0.12

static func daily(w: Dictionary) -> void:
	_mending(w)
	if w.programs.is_empty():
		return
	var building: Array = w.programs.filter(func(p): return p.stage == "building" and not p.paused)
	var training: Array = w.programs.filter(func(p): return p.stage == "training" and not p.paused)
	var hands: float = Staff.out(w, "ml") + 0.35 * Staff.out(w, "data")
	var pay := 0.0
	if building:
		for e in w.staff:
			if e.dept == "ml":
				pay += e.salary
	for p in building:
		var step: float = hands / building.size() + Tasks.extra(w, "model", int(p.id))
		if p.budget_left > 0.0:
			var spend: float = minf(p.budget_left, p.design.budget * step / p.work)
			p.budget_left -= spend
			p.cost.budget += spend
			Fin.post(w, "models", -spend)
		p.cost.people += pay / 30.0 / building.size()
		p.work_done += step
		if p.work_done >= p.work:
			p.stage = "training"
	if training:
		var left: Dictionary = Infra.split(w).left
		var shares := {}
		for p in training:
			shares[p.id] = {}
		for id in left:
			var takers := training.filter(func(p): return p.design.cluster in ["all", id])
			for p in takers:
				shares[p.id][id] = left[id] / takers.size()
		var cost := Infra.cu_cost(w) / 30.0
		for p in training:
			_train_day(w, p, shares[p.id], cost)
	for p in w.programs.duplicate():
		if p.stage == "evaluating":
			p.eval += 1.0
			if p.eval >= eval_days(w, p.design):
				_finish(w, p)

static func _train_day(w: Dictionary, p: Dictionary, shares: Dictionary, cost: float) -> void:
	var g := gear_of(w, p.design, p.blend.tokens, shares if not shares.is_empty() else {"none": 0.0})
	var step: float = minf(g.cu * g.speed, p.compute - p.compute_done)
	p.compute_done += step
	p.penalty += settings_loss(w, p.design, p.blend.tokens).sum * step / p.compute
	p.cost.computing += g.cu * cost
	p.train_days = int(p.train_days) + 1
	p.use = clampf(g.use * (1.0 + 0.035 * wobble(int(p.id), int(w.day))), 0.0, 0.99)
	p.use_sum += p.use
	p.cu = g.cu
	p.speed = g.speed
	p.vram = g.need
	p["vram_have"] = g.have
	var part: float = p.compute_done / p.compute
	var loss: float = loss_now(p, part) * (1.0 + 0.018 * wobble(int(p.id) + 5, int(w.day)))
	p.log.append({"day": w.day, "part": part, "loss": loss, "val": loss + p.gap * (0.4 + part * part) + 0.02, "use": p.use, "cost": p.cost.computing})
	if p.log.size() > 240:
		p.log = range(0, p.log.size(), 2).map(func(i): return p.log[i])
	var off: float = log(p.design.lr / best_rate(p.design)) / log(10.0)
	var risk: float = 0.004 * (1.2 - Staff.eff(w, "training")) * (1.0 + 5.0 * maxf(0.0, off - 0.2)) * format_of(p.design).risk * (0.6 if p.design.get("trial", false) else 1.0)
	if p.design.get("auto", false) and part >= 0.6 and not p.eased:
		p.eased = true
	if p.compute_done < p.compute * 0.95 and R.chance(w, risk):
		var keep: float = Ai.SAVING[p.design.get("keep", "daily")].keep
		p.compute_done *= keep
		p.penalty *= keep
		p.setbacks = int(p.setbacks) + 1
		World.news(w, "alert", "The training run of {model} {version} became unstable and went back to an earlier checkpoint.", {"model": p.name, "version": p.version})
	if p.compute_done >= p.compute - 0.0001:
		p.stage = "evaluating"
	elif int(p.design.max_days) > 0 and int(p.train_days) >= int(p.design.max_days) or p.design.max_cost > 0.0 and p.cost.computing >= p.design.max_cost:
		_cut(w, p, "The training of {model} {version} reached its limit at {n}% and stopped.")

static func _finish(w: Dictionary, p: Dictionary) -> void:
	var d: Dictionary = p.design
	var e := evaluate(w, d, p.blend, p.penalty)
	var calm: float = 1.0 if Ai.METHODS[d.method].tokens >= 0.4 else 0.35
	var luck: float = R.normal(w) * 1.6 * calm * (0.5 if d.get("trial", false) else 1.0)
	var parts: Array = e.parts.duplicate(true)
	if p.cut > 0.0:
		parts.append(["Training ended early", -p.cut])
	if p.eased:
		parts.append(["Lower learning rate near the end", 0.8])
	parts.append(["Luck", luck])
	var change: float = luck - p.cut + (0.8 if p.eased else 0.0)
	var cap: float = maxf(5.0, e.capability + change)
	var skills := {}
	for k in e.skills:
		skills[k] = maxf(1.0, e.skills[k] + change + R.normal(w) * 0.8 * calm)
	var earlier: Array = family(w, p.name)
	var before := 0.0
	for x in earlier:
		before = maxf(before, x.capability)
	var tail: Dictionary = p.log[-1] if p.log else {"loss": loss_now(p, 1.0), "val": loss_now(p, 1.0) + p.gap}
	var total: float = p.cost.data + p.cost.computing + p.cost.people + p.cost.budget
	var team: Array = p.team.map(func(id): return Staff.find(w, int(id)).get("name", "")).filter(func(n): return n != "")
	var m := {"id": World.id(w), "name": p.name, "version": p.version, "size": p.size, "plan": p.plan, "focus": p.focus, "parent": p.parent, "capability": cap, "day": w.day, "topics": w.rnd.done.duplicate(), "retired": false, "setbacks": p.setbacks, "took": int(w.day) - int(p.started),
		"params": d.params, "category": d.category, "arch": d.arch, "context": d.context, "quant": d.quant, "langs": d.langs.duplicate(), "method": d.method, "skills": skills, "nature": e.nature, "tuned": e.tuned, "gain": e.gain, "cut": 0.0, "serve": e.serve, "tb": e.tb, "sets": p.sets, "murky": p.blend.murky,
		"cost": p.cost.duplicate(), "total": total, "team": team.slice(0, 8), "loss": tail.loss, "val": tail.val, "parts": parts, "rep": 50.0, "popularity": 0.0, "settings": {"epochs": d.epochs, "lr": d.lr, "batch": d.batch, "cluster": d.cluster}, "fine": _finish_quality(e, p)}
	w.models.append(m)
	w.programs.erase(p)
	_history(w, p, m, "finished" if p.cut <= 0.0 else "cut")
	w.stats.projects = int(w.stats.projects) + 1
	var best := Market.best_rival_capability(w)
	World.fame(w, clampf(1.0 + (cap - best + 25.0) * 0.12, 0.5, 6.0) * (1.0 if calm == 1.0 else 0.3))
	World.news(w, "models", "{model} {version} passed evaluation with a capability of {n}.", {"model": p.name, "version": p.version, "n": roundi(cap)})
	World.timeline(w, "{model} {version} passed evaluation with a capability of {n}.", {"model": p.name, "version": p.version, "n": roundi(cap)})
	_promise(w, m, before, p.get("step", ""))
	test(w, int(m.id), "internal")
	Progress.award(w, "first_model")
	if cap > best:
		Progress.award(w, "best_model")
	if int(m.version.split(".")[0]) >= 1:
		Progress.award(w, "v1")
	if earlier.size() >= 4:
		Progress.award(w, "family")
	_hide_fault(w, m)
	Products.follow(w, m)

## How cleanly a model was made, 0 to 100: data, settings and a full training run.
static func _finish_quality(e: Dictionary, p: Dictionary) -> float:
	return clampf(38.0 + e.blend.quality * 0.6 - e.settings.sum * 4.0 - p.cut * 3.0 - int(p.setbacks) * 1.5 + minf(4.0, p.design.budget / budget_unit(p.design) * 3.0), 1.0, 99.0)

## A version number is a promise. Keeping it earns attention; breaking it costs trust.
## step: which of the STEPS the number was; a programme from an older save doesn't know.
static func _promise(w: Dictionary, m: Dictionary, before: float, step := "") -> void:
	if step == "":
		step = {"0": "generation", "5": "larger"}.get(m.version.split(".")[1], "small")
	var x: Dictionary = STEPS[step]
	if not x.has("need"):
		return
	var need: float = x.need if before > 0.0 else 0.0
	var vars := {"model": m.name, "version": m.version}
	if m.capability - before >= need and m.capability >= x.low:
		World.fame(w, x.fame)
		for p in Products.live(w):
			p.awareness = minf(1.0, p.awareness + 0.02)
		World.news(w, "models", "{model} {version} keeps what its number promises, and people talk about it.", vars)
	else:
		World.fame(w, -x.loss)
		m.rep = 40.0
		World.news(w, "alert", "Customers expected more from a version called {model} {version}.", vars)

static func _history(w: Dictionary, p: Dictionary, m: Dictionary, state: String) -> void:
	var log: Array = p.log
	var every: int = maxi(1, ceili(log.size() / 40.0))
	var d: Dictionary = p.design
	w.runs.append({"id": p.id, "model": int(m.get("id", 0)), "name": p.name, "version": p.version, "state": state, "method": d.method, "params": d.params, "arch": d.arch, "started": p.started, "ended": w.day, "train_days": p.train_days, "epochs": d.epochs, "lr": d.lr, "batch": d.batch, "cluster": d.cluster,
		"cost": p.cost.data + p.cost.computing + p.cost.people + p.cost.budget, "costs": p.cost.duplicate(), "compute": p.compute_done, "use": p.use_sum / maxf(1.0, p.train_days), "vram": p.vram, "loss": log[-1].loss if log else 0.0, "val": log[-1].val if log else 0.0, "setbacks": p.setbacks,
		"capability": m.get("capability", 0.0), "sets": p.sets, "log": range(0, log.size(), every).map(func(i): return {"day": log[i].day, "part": log[i].part, "loss": log[i].loss, "val": log[i].val, "use": log[i].use})})
	if w.runs.size() > 160:
		w.runs.pop_front()

static func cancel(w: Dictionary, id: int) -> String:
	var p := find(w, id)
	if p.is_empty():
		return "That programme has already ended."
	w.programs.erase(p)
	_history(w, p, {}, "stopped")
	w.stats.failed = int(w.stats.failed) + 1
	World.news(w, "models", "Work on {model} {version} was stopped.", {"model": p.name, "version": p.version})
	return ""

# ---------- benchmarks ----------

static func test_cost(w: Dictionary) -> float:
	return Ai.BENCH_COST * [0.4, 1.0, 2.0, 4.0, 8.0, 12.0][int(w.co.stage)]

## internal: the team's own tests, a little uncertain. independent: exact, public, and costs money.
static func test(w: Dictionary, id: int, kind := "independent") -> String:
	var m := Rnd.model(w, id)
	if m.is_empty():
		return "That model doesn't exist."
	if kind == "independent":
		if latest_test(w, id).get("kind", "") == "independent":
			return "An independent laboratory already tested this model."
		if not Fin.can_pay(w, test_cost(w)):
			return "There isn't enough cash for that."
		Fin.post(w, "models", -test_cost(w))
		Fin.record(w, "models", -test_cost(w), "Independent test of {model} {version}", {"model": m.name, "version": m.version})
	var blur: float = 0.0 if kind == "independent" else 2.6 * (1.0 - Rnd.effect(w, "eval"))
	var scores := {}
	for k in Ai.DIMS:
		scores[k] = score(skill(m, k) + (R.normal(w) * blur if blur > 0.0 else 0.0))
	w.benchmarks.append({"id": World.id(w), "model": id, "name": m.name, "version": m.version, "day": w.day, "kind": kind, "scores": scores, "average": _mean(scores)})
	if w.benchmarks.size() > 300:
		w.benchmarks.pop_front()
	if kind == "independent" and m.get("fault", 0.0) > 0.0 and not m.get("known", false) and R.chance(w, 0.7):
		m["known"] = true
		World.news(w, "alert", "The laboratory found a fault in {model}: it {what}.", {"model": full_name(m), "what": "=" + FAULTS[int(m.id) % FAULTS.size()]})
	if kind == "independent":
		var first := []
		for k in Ai.DIMS:
			if scores[k] > Rivals.best_score(w, k):
				first.append(k)
		if first:
			World.fame(w, minf(4.0, 0.8 * first.size()))
			m.rep = minf(100.0, m.rep + 2.0 * first.size())
			Progress.award(w, "bench_win")
			World.news(w, "models", "Independent tests put {model} {version} ahead of every rival in: {best}.", {"model": m.name, "version": m.version, "best": "=" + Ai.DIMS[first[0]]})
		else:
			World.news(w, "models", "Independent tests of {model} {version} are public.", {"model": m.name, "version": m.version})
	return ""

static func _mean(scores: Dictionary) -> float:
	var s := 0.0
	for k in scores:
		s += scores[k]
	return s / maxf(1.0, scores.size())

static func latest_test(w: Dictionary, id: int) -> Dictionary:
	for i in range(w.benchmarks.size() - 1, -1, -1):
		if int(w.benchmarks[i].model) == id:
			return w.benchmarks[i]
	return {}

## The two best and the two weakest benchmarks: [[best...], [weakest...]]
static func extremes(scores: Dictionary) -> Array:
	var keys := scores.keys()
	keys.sort_custom(func(a, b): return scores[a] > scores[b])
	return [keys.slice(0, 2), keys.slice(-2)]

const ADVICE := {
	"math": "More mathematics in the training data, or a reasoning model.", "coding": "More source code in the training data, or a coding model.", "reasoning": "Mathematics in the data and research on reasoning.", "knowledge": "More general text, or a larger model.",
	"turkish": "Turkish among its languages, and Turkish in the data.", "english": "English among its languages, and more English in the data.", "languages": "More languages, each with some data of its own.", "instruction": "Instruction tuning, with well-labelled conversations.",
	"context": "A longer context window.", "enterprise": "Business documents in the training data, or an enterprise model.", "industry": "Industry records in the training data, or specialised training.", "media": "A multimodal architecture and images in the data.",
}

# ---------- care of finished models ----------

static func retire(w: Dictionary, id: int) -> String:
	var m := Rnd.model(w, id)
	if m.is_empty():
		return "That model doesn't exist."
	if w.products.any(func(p): return p.stage != "retired" and Products.uses(p, id)):
		return "A product still uses this model."
	if w.programs.any(func(p): return int(p.parent) == id):
		return "A new version is being built on this model."
	m.retired = true
	Hosting.drop(w, id)
	return ""

const FAULTS := ["invents sources that don't exist", "forgets the question in long conversations", "answers politely and wrongly", "mixes up languages", "repeats itself without end", "gives away what others have asked"]

static func fault_of(m: Dictionary) -> String:
	return FAULTS[int(m.id) % FAULTS.size()]

## A model may leave the laboratory with a fault nobody has seen. Clean work and good tests make it rarer.
static func _hide_fault(w: Dictionary, m: Dictionary) -> void:
	if w.models.size() < 2 or int(w.co.stage) < 1:
		return # the first one is forgiven
	if R.chance(w, clampf(0.36 - m.fine * 0.0026 - 0.5 * Rnd.effect(w, "eval") * 0.2, 0.05, 0.34) * minf(1.2, w.cfg.events)):
		m["fault"] = snappedf(R.between(w, 0.4, 1.0), 0.01)

static func mend_days(w: Dictionary, m: Dictionary) -> int:
	return maxi(3, ceili((6.0 + 14.0 * m.get("fault", 0.0)) / maxf(0.4, Staff.out(w, "ml"))))

## The engineers look for the fault and train it out of the model.
static func mend(w: Dictionary, id: int) -> String:
	var m := Rnd.model(w, id)
	if m.is_empty() or not m.get("known", false):
		return "Nobody knows of a fault in that model."
	if m.has("mended"):
		return "The engineers are at it already."
	if not Staff.covered(w, "ml"):
		return "Hire a machine learning engineer first."
	m["mended"] = int(w.day) + mend_days(w, m)
	return ""

static func _mending(w: Dictionary) -> void:
	for m in w.models:
		if m.has("mended") and int(w.day) >= int(m.mended):
			for k in ["mended", "known", "fault"]:
				m.erase(k)
			World.news(w, "models", "The fault in {model} is repaired.", {"model": full_name(m)})

## Versions that nobody needs any more: neither in use, nor being improved, nor the newest or best of their family.
static func leftovers(w: Dictionary) -> Array:
	var out := []
	for name in families(w):
		var list := family(w, name).filter(func(m): return not m.retired)
		if list.size() < 3:
			continue
		var top: Dictionary = list[-1]
		for m in list:
			if m.capability > top.capability:
				top = m
		for m in list:
			if int(m.id) == int(top.id) or int(m.id) == int(list[-1].id) or w.products.any(func(p): return p.stage != "retired" and Products.uses(p, int(m.id))) or w.programs.any(func(p): return int(p.parent) == int(m.id)):
				continue
			out.append(m)
	return out

static func retire_leftovers(w: Dictionary) -> String:
	var list := leftovers(w)
	if list.is_empty():
		return "There are no old versions to put away."
	for m in list:
		retire(w, int(m.id))
	return ""

## A model's name in the market follows what its customers feel and how it compares.
static func monthly(w: Dictionary) -> void:
	var all := 0.0
	var by := {}
	for p in Products.live(w):
		all += p.customers
		if not by.has(int(p.model)):
			by[int(p.model)] = [0.0, 0.0]
		by[int(p.model)][0] += p.customers
		by[int(p.model)][1] += p.customers * p.satisfaction
	var best := Market.best_rival_capability(w)
	for m in w.models:
		if m.retired or not m.has("rep"):
			continue
		var x: Array = by.get(int(m.id), [0.0, 0.0])
		m.popularity = x[0] / all if all > 0.0 else 0.0
		var goal: float = clampf(50.0 + (m.capability - best) * 0.9 + (m.fine - 60.0) * 0.2, 5.0, 90.0)
		if x[0] > 1.0:
			goal = 0.65 * x[1] / x[0] + 0.35 * goal
		m.rep = lerpf(m.rep, goal, 0.12)

## Fills in what models and programmes of earlier game versions don't have.
static func modernise(w: Dictionary, m: Dictionary) -> void:
	var home: String = Ai.REGION_LANGS[w.co.region][0]
	var d := blank(w)
	d.focus = m.focus
	d.params = Ai.CLASS_PARAMS[m.size]
	var parent := Rnd.model(w, int(m.parent))
	d.method = "continued" if not parent.is_empty() and parent.size == m.size else "pretrain"
	var blend := {"tokens": tokens_needed(d), "quality": {"open": 41.0, "licensed": 64.0, "curated": 85.0}.get(m.plan, 50.0), "labels": 40.0, "mix": {"web": 0.6, Ai.SEGMENT_DOMAIN[m.focus]: 0.4}, "langs": {"en": 0.7, home: 0.3}, "murky": 0.0, "ids": []}
	if home == "en":
		blend.langs = {"en": 1.0}
	var own := _nature(w, d, blend)
	var skills := {}
	for k in Ai.DIMS:
		skills[k] = maxf(1.0, m.capability + own[k])
	var more := {"params": d.params, "category": "general", "arch": "basic", "context": 8, "quant": "full", "langs": d.langs, "method": d.method, "skills": skills, "nature": own, "tuned": {}, "gain": 0.0, "cut": 0.0, "serve": C.SIZES[m.size].serve, "tb": Infra.STORAGE[m.size], "sets": [], "murky": 0.0,
		"cost": {"data": Rnd.data_cost(m.size, m.plan) if C.DATA_PLANS.has(m.plan) else 0.0, "computing": 0.0, "people": 0.0, "budget": 0.0}, "total": 0.0, "team": [], "loss": clampf(3.3 - 0.0235 * m.capability, 0.55, 3.2), "val": clampf(3.38 - 0.0235 * m.capability, 0.6, 3.3), "parts": [], "rep": 50.0, "popularity": 0.0,
		"settings": {"epochs": 1, "lr": 0.0003, "batch": 128, "cluster": "all"}, "fine": blend.quality}
	more.total = more.cost.data
	m.merge(more)
