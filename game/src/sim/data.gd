class_name Data
extends RefCounted
## The dataset studio: simulated datasets, their versions, and the work done
## on them. A dataset is only a few figures; no real data exists or is loaded.
##
## A dataset: tokens in billions, `mix` (share of each domain), `langs` (share
## of each language) and four scores from 0 to 100. Every finished piece of
## work makes a new version; earlier versions stay and can be used again.

const SCORES := {"accuracy": "Accuracy", "diversity": "Diversity", "clean": "Cleanliness", "labels": "Labels"}
const WEIGHTS := {"accuracy": 0.35, "diversity": 0.25, "clean": 0.25, "labels": 0.15}
const KEPT := ["tokens", "mix", "langs", "accuracy", "diversity", "clean", "labels", "licence", "day"]

static func start(w: Dictionary) -> void:
	var home: String = Ai.REGION_LANGS[w.co.region][0]
	var langs := {"en": 0.8}
	langs[home] = langs.get(home, 0.0) + 0.2
	add(w, "=Founders' collection", "start", 24.0, {"web": 0.75, "dialog": 0.25}, langs, {"accuracy": 52.0, "diversity": 58.0, "clean": 34.0, "labels": 22.0}, "open", 0.0)
	refresh_offers(w)

static func find(w: Dictionary, id: int) -> Dictionary:
	for d in w.datasets:
		if int(d.id) == id:
			return d
	return {}

static func usable(w: Dictionary) -> Array:
	return w.datasets.filter(func(d): return not d.archived)

static func label(d: Dictionary) -> String:
	return "%s %s" % [T.t(d.name.substr(1)) if d.name.begins_with("=") else d.name, d.version]

static func quality(d: Dictionary) -> float:
	var q := 0.0
	for k in WEIGHTS:
		q += d[k] * WEIGHTS[k]
	return q

## The world moves on: old material counts for a little less every year.
static func freshness(w: Dictionary, d: Dictionary) -> float:
	return clampf(1.0 - 0.06 * (int(w.day) - int(d.day)) / 365.0, 0.7, 1.0)

## An amount of data in words, as people counted it on that day.
static func amount(tokens: float) -> String:
	var n := tokens / Era.data
	if n >= 1000.0:
		return T.t("{n} trillion", {"n": T.dec(n / 1000.0, 1)})
	if n >= 0.95:
		return T.t("{n} billion", {"n": T.dec(n, 1 if n < 10.0 and absf(n - roundf(n)) > 0.05 else 0)})
	return T.t("{n} million", {"n": T.num(n * 1000.0)})

static func records(d: Dictionary) -> float:
	var length := 0.0
	for k in d.mix:
		length += d.mix[k] * Ai.DOMAINS[k].record
	return d.tokens * 1e9 / maxf(100.0, length)

static func domain(d: Dictionary) -> String:
	var best := "web"
	for k in d.mix:
		if d.mix[k] > d.mix.get(best, 0.0):
			best = k
	return best

static func storage(w: Dictionary) -> float:
	var tb := 0.0
	for d in w.datasets:
		if not d.archived:
			tb += d.tokens * Ai.TB_PER_BILLION
	return tb

static func add(w: Dictionary, name: String, made: String, tokens: float, mix: Dictionary, langs: Dictionary, scores: Dictionary, licence: String, cost: float) -> Dictionary:
	var d := {"id": World.id(w), "name": name, "version": "1.0", "made": made, "tokens": tokens, "mix": mix.duplicate(), "langs": langs.duplicate(), "licence": licence, "cost": cost,
		"day": w.day, "since": w.day, "versions": [], "archived": false, "log": [], "used": 0}
	for k in SCORES:
		d[k] = clampf(scores[k], 1.0, 99.0)
	_keep(w, d, "=" + Ai.MADE[made])
	w.datasets.append(d)
	return d

static func _keep(w: Dictionary, d: Dictionary, why: String) -> void:
	var v := {"version": d.version, "why": why, "made": w.day}
	for k in KEPT:
		v[k] = d[k].duplicate() if d[k] is Dictionary else d[k]
	d.versions.append(v)
	if d.versions.size() > 12:
		d.versions.pop_front()

static func _next(d: Dictionary) -> String:
	var major := 1
	var minor := 0
	for v in d.versions:
		var x: PackedStringArray = v.version.split(".")
		if int(x[0]) > major or (int(x[0]) == major and int(x[1]) > minor):
			major = int(x[0])
			minor = int(x[1])
	return "%d.%d" % [major, minor + 1]

## Uses an earlier version of a dataset again. The later ones stay on the list.
static func use_version(w: Dictionary, id: int, version: String) -> String:
	var d := find(w, id)
	if d.is_empty() or d.archived:
		return "That dataset no longer exists."
	if busy(w, id):
		return "Someone is working on that dataset."
	for v in d.versions:
		if v.version == version:
			for k in KEPT:
				d[k] = v[k].duplicate() if v[k] is Dictionary else v[k]
			d.version = version
			return ""
	return "That version no longer exists."

static func archive(w: Dictionary, id: int) -> String:
	var d := find(w, id)
	if d.is_empty() or d.archived:
		return "That dataset no longer exists."
	if busy(w, id):
		return "Someone is working on that dataset."
	if w.programs.any(func(p): return p.get("sets", []).any(func(s): return int(s.id) == id)):
		return "A training run is using that dataset."
	d.archived = true
	return ""

# ---------- work on datasets ----------

static func busy(w: Dictionary, id: int) -> bool:
	return w.data_jobs.any(func(j): return int(j.set) == id)

## Who can work on data: the data team, and others in their spare time.
static func hands(w: Dictionary, soon := false) -> float:
	return ((Staff.could(w, "data") if soon else Staff.out(w, "data")) + 0.3 * Staff.out(w, "ml") + 0.25 * Staff.out(w, "research") + 0.12 * Staff.out(w, "software") + Tasks.extra(w, "data")) * (1.0 + Rnd.effect(w, "label"))

static func most_jobs(w: Dictionary) -> int:
	return 1 + int(w.co.stage) + int(w.depts.data.count) / 3

static func market_price(tokens: float) -> float:
	return 480.0 * pow(60.0 / maxf(1.0, tokens), 0.27) # credits for each billion tokens

static func price(tokens: float, mix: Dictionary, quality_: float) -> float:
	var kind := 0.0
	for k in mix:
		kind += mix[k] * Ai.DOMAINS[k].price
	return tokens * market_price(tokens) * kind * pow(quality_ / 64.0, 2.2)

## {work, money, days, after: the four scores and the size when it's done}
static func quote(w: Dictionary, kind: String, id := 0, opts := {}) -> Dictionary:
	var j: Dictionary = Ai.JOBS[kind]
	var d := find(w, id)
	var tokens: float = d.tokens if d else maxf(1.0, opts.get("tokens", 10.0))
	var scale := pow(tokens, 0.45)
	var cheap: float = market_price(tokens) / market_price(1.0)
	var q := {"work": j.work * scale, "money": j.money * tokens * cheap, "after": {}}
	match kind:
		"create":
			var x: Dictionary = Ai.DOMAINS[opts.get("domain", "web")]
			q.money *= x.price * (1.0 + 0.12 * (opts.get("langs", ["en"]).size() - 1))
			var skill: float = maxf(30.0, Staff.avg_skill(w, "data"))
			q.after = {"tokens": tokens, "accuracy": clampf(58.0 + skill * 0.3, 40.0, 92.0), "diversity": 56.0, "clean": clampf(48.0 + skill * 0.3, 30.0, 90.0), "labels": 30.0}
		"search":
			q.work = j.work * (1.0 + 0.5 * int(w.co.stage))
			q.after = {}
		"synthetic":
			var top := clampf(Rnd.best_capability(w) / 100.0, 0.1, 1.0)
			q.after = {"tokens": tokens, "accuracy": 52.0 + 34.0 * top, "diversity": 34.0 + 12.0 * top, "clean": 90.0, "labels": 84.0}
		_:
			if d:
				q.after = _after(w, kind, d, opts)
	q["days"] = q.work / maxf(0.05, hands(w, true)) * (1 + w.data_jobs.size())
	return q

static func _after(w: Dictionary, kind: String, d: Dictionary, opts: Dictionary) -> Dictionary:
	var a := {"tokens": d.tokens, "accuracy": d.accuracy, "diversity": d.diversity, "clean": d.clean, "labels": d.labels}
	var good: float = 0.42 + 0.25 * Staff.eff(w, "data") + 0.6 * Rnd.effect(w, "data")
	match kind:
		"clean":
			a.clean += (98.0 - d.clean) * minf(0.85, good + 0.1)
			a.accuracy += (95.0 - d.accuracy) * 0.08
			a.tokens *= 1.0 - 0.14 * (1.0 - d.clean / 100.0)
		"label":
			a.labels += (96.0 - d.labels) * minf(0.8, good)
		"check":
			a.accuracy += (97.0 - d.accuracy) * minf(0.75, good * 0.9)
		"expand":
			a.tokens *= 1.5
			a.diversity += (92.0 - d.diversity) * 0.22
			for k in ["clean", "labels", "accuracy"]:
				a[k] = d[k] * 0.72 + {"clean": 42.0, "labels": 18.0, "accuracy": 60.0}[k] * 0.28
		"language":
			a.tokens *= 1.1
			a.diversity += (92.0 - d.diversity) * 0.15
			a.clean = d.clean * 0.95
	return a

## set 0 with "create", "search" and "synthetic" makes a new dataset; the rest improve an existing one.
static func begin(w: Dictionary, kind: String, id := 0, opts := {}) -> String:
	if not Ai.JOBS.has(kind):
		return "Choose what to do with the data."
	if w.data_jobs.size() >= most_jobs(w):
		return "The data team can't take on more work now."
	var d := find(w, id)
	if kind in ["create", "search", "synthetic"]:
		if kind == "create":
			if not Ai.DOMAINS.has(opts.get("domain", "")) or int(Ai.DOMAINS[opts.domain].stage) > int(w.co.stage):
				return "That kind of data opens at a later company stage."
			if opts.get("langs", []).is_empty():
				return "Choose at least one language."
			if opts.get("name", "").strip_edges().lstrip("=") == "":
				return "Give the dataset a name."
			if opts.get("tokens", 0.0) < 1.0 or opts.tokens > most_tokens(w):
				return "That's more than the company can write at once."
		if kind == "synthetic":
			if not w.rnd.done.has("synthetic"):
				return "Research synthetic data first."
			if w.models.is_empty():
				return "A product needs a model that passed evaluation."
	else:
		if d.is_empty() or d.archived:
			return "That dataset no longer exists."
		if busy(w, id):
			return "Someone is working on that dataset."
		if kind == "language" and (not Ai.LANGS.has(opts.get("lang", "")) or d.langs.get(opts.lang, 0.0) > 0.1):
			return "The dataset already covers that language."
		if kind == "rights" and d.licence != "unclear":
			return "The rights to that dataset are clear."
	var q := quote(w, kind, id, opts)
	if storage(w) + maxf(0.0, q.after.get("tokens", 0.0) - (d.tokens if d else 0.0)) * Ai.TB_PER_BILLION > Infra.storage(w):
		return "There isn't enough storage for that. Buy storage or archive an old dataset."
	if not Fin.can_pay(w, q.money):
		return "There isn't enough cash for that."
	Fin.post(w, "data", -q.money)
	Fin.record(w, "data", -q.money, "Data work: {job}", {"job": "=" + Ai.JOBS[kind].name})
	var o: Dictionary = opts.duplicate(true)
	if o.has("name"):
		o.name = o.name.strip_edges().lstrip("=").left(32)
	w.data_jobs.append({"id": World.id(w), "kind": kind, "set": id, "opts": o, "work": q.work, "done": 0.0, "money": q.money, "started": w.day})
	return ""

static func most_tokens(w: Dictionary) -> float:
	return [60.0, 400.0, 1500.0, 5000.0, 16000.0, 40000.0][int(w.co.stage)]

static func cancel(w: Dictionary, id: int) -> String:
	for j in w.data_jobs:
		if int(j.id) == id:
			w.data_jobs.erase(j)
			return ""
	return "That work has already ended."

static func merge(w: Dictionary, a_id: int, b_id: int, name: String) -> String:
	var a := find(w, a_id)
	var b := find(w, b_id)
	if a.is_empty() or b.is_empty() or a_id == b_id or a.archived or b.archived:
		return "Choose two different datasets."
	if busy(w, a_id) or busy(w, b_id):
		return "Someone is working on that dataset."
	name = name.strip_edges().lstrip("=").left(32)
	if name == "":
		return "Give the dataset a name."
	var all: float = a.tokens + b.tokens
	if storage(w) + all * Ai.TB_PER_BILLION > Infra.storage(w):
		return "There isn't enough storage for that. Buy storage or archive an old dataset."
	var scores := {}
	for k in SCORES:
		scores[k] = (a[k] * a.tokens + b[k] * b.tokens) / all
	scores.diversity = minf(95.0, scores.diversity + 6.0)
	var licence: String = "unclear" if "unclear" in [a.licence, b.licence] else (a.licence if a.licence == b.licence else "licensed")
	var d := add(w, name, "merge", all, _blend(a.mix, b.mix, a.tokens / all), _blend(a.langs, b.langs, a.tokens / all), scores, licence, a.cost + b.cost)
	d.log.append({"day": w.day, "text": "Combined from {a} and {b}", "vars": {"a": a.name, "b": b.name}})
	return ""

static func _blend(a: Dictionary, b: Dictionary, part: float) -> Dictionary:
	var out := {}
	for k in a:
		out[k] = a[k] * part
	for k in b:
		out[k] = out.get(k, 0.0) + b[k] * (1.0 - part)
	return out

static func daily(w: Dictionary) -> void:
	if w.data_jobs.is_empty():
		return
	var each: float = hands(w) / w.data_jobs.size()
	for j in w.data_jobs.duplicate():
		j.done += each
		if j.done >= j.work:
			w.data_jobs.erase(j)
			_finish(w, j)

static func _finish(w: Dictionary, j: Dictionary) -> void:
	var o: Dictionary = j.opts
	match j.kind:
		"create", "synthetic":
			var q := quote(w, j.kind, 0, o)
			var scores := {}
			for k in SCORES:
				scores[k] = q.after[k] + R.normal(w) * 3.0
			var langs := {}
			for l in o.get("langs", ["en"]):
				langs[l] = 1.0 / o.get("langs", ["en"]).size()
			var mix := {o.get("domain", "dialog"): 0.9}
			mix["web"] = mix.get("web", 0.0) + 0.1
			var d := add(w, o.get("name", "=Model-written data"), j.kind, o.tokens, mix, langs, scores, "owned", j.money)
			World.news(w, "data", "A new dataset is ready: {name}.", {"name": d.name})
		"search":
			var open := Ai.DOMAINS.keys().filter(func(k): return int(Ai.DOMAINS[k].stage) <= int(w.co.stage))
			var kind: String = o.domain if open.has(o.get("domain", "")) else R.pick(w, open)
			var tokens: float = _round(R.between(w, 0.25, 1.0) * most_tokens(w) * 0.8)
			var murky := R.chance(w, 0.32)
			var lang: String = R.pick(w, Ai.LANGS.keys())
			var langs := {"en": 0.75}
			langs[lang] = langs.get(lang, 0.0) + 0.25
			var d := add(w, "=" + ["Open archive", "Public collection", "Community corpus", "Forgotten library"][R.integer(w, 0, 3)], "search", tokens, {kind: 0.85, "web": 0.15} if kind != "web" else {"web": 1.0}, langs,
				{"accuracy": R.between(w, 42.0, 72.0), "diversity": R.between(w, 50.0, 84.0), "clean": R.between(w, 18.0, 52.0), "labels": R.between(w, 4.0, 34.0)}, "unclear" if murky else "open", 0.0)
			World.news(w, "data", "The team found an open dataset: {n} tokens. Its rights are unclear." if murky else "The team found an open dataset: {n} tokens.", {"n": amount(d.tokens)})
		_:
			var d := find(w, int(j.set))
			if d.is_empty():
				return
			var a := _after(w, j.kind, d, o)
			for k in a:
				d[k] = clampf(a[k], 1.0, 99.0) if SCORES.has(k) else a[k]
			if j.kind == "language":
				for l in d.langs:
					d.langs[l] *= 0.82
				d.langs[o.lang] = d.langs.get(o.lang, 0.0) + 0.18
			if j.kind == "rights":
				d.licence = "licensed"
			if j.kind in ["expand", "language", "check"]:
				d.day = w.day # new material keeps a dataset current
			d.cost += j.money
			d.version = _next(d)
			_keep(w, d, "=" + Ai.JOBS[j.kind].name)
			Progress.award(w, "data_v2")
			World.news(w, "data", "{name} is now at version {version}: {job}.", {"name": d.name, "version": d.version, "job": "=" + Ai.JOBS[j.kind].name})

# ---------- the data market ----------

static func _round(x: float) -> float:
	var step := pow(10.0, floorf(log(maxf(1.0, x)) / log(10.0)) - 1.0)
	return maxf(1.0, roundf(x / step) * step)

static func refresh_offers(w: Dictionary) -> void:
	w.data_offers = w.data_offers.filter(func(o): return R.chance(w, 0.35))
	var open := Ai.DOMAINS.keys().filter(func(k): return int(Ai.DOMAINS[k].stage) <= int(w.co.stage))
	while w.data_offers.size() < 6:
		var kind: String = R.pick(w, open)
		var fine: float = R.between(w, 0.0, 1.0)
		var tokens: float = _round(most_tokens(w) * pow(R.between(w, 0.25, 1.0), 2.0) * 1.3)
		var lang: String = R.pick(w, Ai.LANGS.keys())
		var langs := {"en": R.between(w, 0.45, 0.85)}
		langs[lang] = langs.get(lang, 0.0) + 1.0 - langs.en
		var o := {"id": World.id(w), "seller": R.pick(w, Ai.SELLERS), "tokens": tokens, "mix": {kind: 0.9, "web": 0.1} if kind != "web" else {"web": 1.0}, "langs": langs, "day": w.day, "licence": "licensed",
			"accuracy": 60.0 + 30.0 * fine + R.normal(w) * 4.0, "diversity": R.between(w, 45.0, 82.0), "clean": 52.0 + 40.0 * fine + R.normal(w) * 5.0, "labels": 18.0 + 66.0 * fine * R.between(w, 0.6, 1.1)}
		for k in SCORES:
			o[k] = clampf(o[k], 5.0, 97.0)
		o["price"] = roundf(price(tokens, o.mix, quality(o)) * R.between(w, 0.8, 1.2) / 100.0) * 100.0
		w.data_offers.append(o)

static func buy(w: Dictionary, offer_id: int) -> String:
	for o in w.data_offers:
		if int(o.id) == offer_id:
			if storage(w) + o.tokens * Ai.TB_PER_BILLION > Infra.storage(w):
				return "There isn't enough storage for that. Buy storage or archive an old dataset."
			var cost: float = o.price * World.mod(w, "data")
			if not Fin.can_pay(w, cost):
				return "There isn't enough cash for that."
			Fin.post(w, "data", -cost)
			Fin.record(w, "data", -cost, "Dataset bought from {seller}", {"seller": o.seller})
			add(w, "%s %s" % [o.seller, T.num(o.tokens) if Era.data == 1.0 else str(int(Era.year))], "buy", o.tokens, o.mix, o.langs, o, "licensed", cost)
			w.data_offers.erase(o)
			return ""
	return "That offer has expired."

## A complete package bought for one model: what the quick way to start a programme uses.
static func package(w: Dictionary, plan: String, tokens: float, focus: String, cost: float) -> Dictionary:
	var kind: String = Ai.SEGMENT_DOMAIN[focus]
	var home: String = Ai.REGION_LANGS[w.co.region][0]
	var langs := {"en": 0.7}
	langs[home] = langs.get(home, 0.0) + 0.3
	var scores: Dictionary = {
		"open": {"accuracy": 54.0, "diversity": 62.0, "clean": 34.0, "labels": 14.0},
		"licensed": {"accuracy": 72.0, "diversity": 62.0, "clean": 70.0, "labels": 38.0},
		"curated": {"accuracy": 91.0, "diversity": 74.0, "clean": 91.0, "labels": 76.0}}[plan]
	return add(w, "=" + C.DATA_PLANS[plan].name, "package", tokens, {"web": 0.5, kind: 0.35, "dialog": 0.15} if kind != "dialog" else {"web": 0.55, "dialog": 0.45}, langs, scores, "open" if plan == "open" else "licensed", cost)

# ---------- data from customers ----------

## A delivered contract may leave data the client agreed to share.
static func from_contract(w: Dictionary, c: Dictionary) -> void:
	if not c.kind in ["analysis", "finetune", "assistant", "public"] or not R.chance(w, 0.55 + 0.3 * Staff.eff(w, "legal")):
		return
	var tokens := _round(most_tokens(w) * R.between(w, 0.05, 0.16))
	if storage(w) + tokens * Ai.TB_PER_BILLION > Infra.storage(w):
		return
	var home: String = Ai.REGION_LANGS[w.co.region][0]
	var langs := {"en": 0.4}
	langs[home] = langs.get(home, 0.0) + 0.6
	_grow(w, "=Project data", "project", tokens, {"business": 0.6, "industry": 0.4}, langs, {"accuracy": 84.0, "diversity": 40.0, "clean": 62.0, "labels": 66.0})
	World.news(w, "data", "{client} lets us keep the project's data: {n} tokens.", {"client": c.client, "n": amount(tokens)})

## Adds to the one dataset that grows from the same source, or starts it. The new part has the
## scores of raw material, so the whole needs cleaning again after a while.
static func _grow(w: Dictionary, name: String, made: String, tokens: float, mix: Dictionary, langs: Dictionary, scores: Dictionary) -> void:
	for d in w.datasets:
		if d.made == made and not d.archived and not busy(w, int(d.id)):
			var old: float = d.tokens / (d.tokens + tokens)
			d.tokens += tokens
			d.mix = _blend(d.mix, mix, old)
			d.langs = _blend(d.langs, langs, old)
			for k in SCORES:
				d[k] = d[k] * old + scores[k] * (1.0 - old)
			d.diversity = minf(88.0, d.diversity + 2.0) # another source, another point of view
			d.day = w.day
			for v in d.versions:
				if v.version == d.version:
					for k in KEPT:
						v[k] = d[k].duplicate() if d[k] is Dictionary else d[k]
			return
	add(w, name, made, tokens, mix, langs, scores, "consent", 0.0)

## Products whose customers agreed to share feedback fill one growing dataset.
static func monthly(w: Dictionary) -> void:
	refresh_offers(w)
	var got := 0.0
	for p in Products.live(w):
		if p.collect:
			got += p.month_tokens / 1e9 * 0.004
	if got > 0.05:
		var home: String = Ai.REGION_LANGS[w.co.region][0]
		var langs := {"en": 0.6}
		langs[home] = langs.get(home, 0.0) + 0.4
		if storage(w) + got * Ai.TB_PER_BILLION < Infra.storage(w):
			_grow(w, "=Customer feedback", "feedback", got, {"dialog": 0.8, "business": 0.2}, langs, {"accuracy": 70.0, "diversity": 72.0, "clean": 55.0, "labels": 64.0})
	# somebody finds their work in a dataset with unclear rights
	for m in w.models:
		if m.get("murky", 0.0) <= 0.0 or m.retired or not w.products.any(func(p): return p.stage == "live" and int(p.model) == int(m.id)):
			continue
		if R.chance(w, 0.035 * minf(1.0, m.murky * 2.0 + 0.3) * (1.0 - 0.6 * Staff.eff(w, "legal"))):
			var claim: float = maxf(8000.0, Products.mrr(w) * 0.5 * (1.0 - 0.4 * Staff.eff(w, "legal")))
			Fin.post(w, "penalties", -claim)
			Fin.record(w, "penalties", -claim, "Claim over the training data of {model} {version}", {"model": m.name, "version": m.version})
			World.fame(w, -2.5)
			World.news(w, "alert", "The owners of some training data of {model} {version} claimed {value}.", {"model": m.name, "version": m.version, "value": T.money(claim)})

# ---------- what a model gets out of its data ----------

## Several datasets as one: {tokens, quality, labels, mix, langs, murky, ids}
static func blend(w: Dictionary, ids: Array) -> Dictionary:
	var out := {"tokens": 0.0, "quality": 0.0, "labels": 0.0, "mix": {}, "langs": {}, "murky": 0.0, "ids": []}
	var sum := 0.0
	for id in ids:
		var d := find(w, int(id))
		if d.is_empty() or d.archived:
			continue
		out.ids.append(int(d.id))
		out.tokens += d.tokens
		var share: float = pow(d.tokens, 0.55) # small, good datasets count for more than their size
		sum += share
		out.quality += share * quality(d) * freshness(w, d)
		out.labels += share * d.labels
		if d.licence == "unclear":
			out.murky += share
		for k in d.mix:
			out.mix[k] = out.mix.get(k, 0.0) + d.mix[k] * share
		for k in d.langs:
			out.langs[k] = out.langs.get(k, 0.0) + d.langs[k] * share
	if sum > 0.0:
		for k in ["quality", "labels", "murky"]:
			out[k] /= sum
		for k in out.mix:
			out.mix[k] /= sum
		for k in out.langs:
			out.langs[k] /= sum
	return out
