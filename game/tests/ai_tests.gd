class_name AiTests
extends RefCounted
## Tests of simulated AI development: hardware, datasets, research, designs,
## training, benchmarks, versions, hosting, the API business, rivals and
## games saved by the first version. Called by run.gd.

const PARTS := ["hardware", "datasets", "laboratory", "design", "training", "costs", "bench", "versions", "hosting", "api", "competitors", "managers", "oldsaves", "newersaves", "nothing_real"]

## A company that can do everything: money, people, topics.
static func rich(t: Node, stage := 3, seed_ := 7) -> Dictionary:
	var w: Dictionary = t.fresh(seed_)
	w.fin.cash += 5e8
	w.fin.paid_in += 5e8
	w.co.stage = stage
	w.co.reputation = 45.0
	for id in w.depts:
		w.depts[id].open = int(C.DEPTS[id].stage) <= stage
	w.infra.office = 3
	w.campus = Campus.shell(3, 160, 56, 0)
	Campus.settle(w)
	for r in ["scientist", "ml_engineer", "data_engineer", "developer", "infra_engineer", "training_operator", "supporter", "lawyer"]:
		if w.depts[C.ROLES[r].dept].open:
			for i in 4:
				w.staff.append(Staff.make_person(w, r, 2))
	Staff.recount(w)
	for id in w.depts:
		if w.depts[id].open:
			w.depts[id].budget = Staff.recommended(w, id)
	for i in 30:
		Staff.daily(w)
	return w

static func learn(w: Dictionary, ids: Array) -> void:
	for id in ids:
		if not w.rnd.done.has(id):
			w.rnd.done.append(id)

## Makes a finished model at once, through the real commands.
static func make(t: Node, w: Dictionary, change := {}, parent := {}) -> Dictionary:
	var d := Models.design(w, parent)
	d.name = "Kivi" if parent.is_empty() else parent.name
	d.merge(change, true)
	if not change.has("lr") and not change.has("batch"):
		Models.advise(w, d)
		d.merge(change, true)
	var err := Models.begin(w, d)
	t.ok(err == "", "a run starts: " + err)
	if err != "":
		return {}
	var id := int(w.programs[-1].id)
	for i in 1500:
		World.tick(w)
		if Models.find(w, id).is_empty():
			return w.models[-1]
	t.ok(false, "the run ends")
	return {}

static func hardware(t: Node) -> void:
	var w := rich(t)
	var cash: float = w.fin.cash
	var before := Infra.capacity(w)
	t.ok(Infra.buy_gpus(w, "k4", 64) == "", "64 cards are bought")
	t.ok(int(w.infra.gpus.k4) == 64 and Infra.bays(w) >= 64, "with servers that have a bay for each")
	t.ok(int(w.infra.racks) >= 1 and w.infra.ram >= Infra.ram_need(w) * 0.99, "and with racks and memory")
	t.ok(cash - w.fin.cash > Infra.gpu_price(w, "k4") * 64, "the servers cost extra")
	t.ok(Infra.capacity(w) > before + 180.0, "the computing grows")
	t.ok(World.validate(w) == "", "and the books balance: " + World.validate(w))
	t.ok(Infra.buy_gpus(w, "condor_xl", 1) != "", "later hardware is locked")
	t.ok(Infra.buy_gpus(w, "house", 1) != "", "the company's own chip needs its research topic")
	t.ok(Infra.buy_gpus(w, "k4", 100000) != "", "there is only so much room")
	# every figure of a card matters
	for k in C.GPUS:
		for f in ["vram", "cu", "bw", "watts", "price", "upkeep", "power", "fail"]:
			t.ok(C.GPUS[k].get(f, 0.0) > 0.0, "%s has %s" % [k, f])
	# network and memory change the speed of training
	var slow: float = _use(w, "k4")
	t.ok(Infra.set_net(w, "lattice") == "" and _use(w, "k4") > slow + 0.01, "a faster network speeds the cluster up")
	t.ok(Infra.set_net(w, "eth") != "", "a slower one is refused")
	var fast := _use(w, "k4")
	var ram: float = w.infra.ram
	w.infra.ram = ram * 0.4
	t.ok(_use(w, "k4") < fast - 0.05, "too little memory slows it down")
	w.infra.ram = ram
	# trade in, break, repair, sell
	t.ok(Infra.upgrade_gpus(w, "k4", "condor", 16) == "" and int(w.infra.gpus.k4) == 48 and int(w.infra.gpus.condor) == 16, "cards are traded in")
	var works := Infra.capacity(w)
	w.infra.broken["condor"] = 8
	t.ok(Infra.capacity(w) < works - 60.0, "broken cards do no work")
	cash = w.fin.cash
	t.ok(Infra.repair(w, "condor") == "" and Infra.broken(w, "condor") == 0 and w.fin.cash < cash, "a repair costs money")
	var broke := 0
	for i in 200:
		Infra.weekly(w)
		for k in w.infra.broken:
			broke = maxi(broke, int(w.infra.broken[k]))
	t.ok(broke > 0, "cards break down now and then")
	t.ok(Infra.sell_gpus(w, "k4", 48) == "" and World.validate(w) == "", "cards are sold, and the books balance")
	# rented computing of three kinds
	var month := Infra.cloud_month(w)
	t.ok(Infra.reserve_cloud(w, 100.0) == "", "a year's agreement")
	var reserved := Infra.cloud_month(w) - month
	Infra.set_cloud(w, w.infra.cloud + 100.0)
	var normal := Infra.cloud_month(w) - month - reserved
	t.ok(reserved < normal * 0.7, "is a third cheaper than renting by the day")
	Infra.set_spot(w, 200.0)
	t.ok(Infra.clusters(w).any(func(c): return c.id == "spot"), "leftover computing joins")
	w.infra.spot_out = int(w.day) + 7
	t.ok(not Infra.clusters(w).any(func(c): return c.id == "spot"), "and can be taken back")
	w.infra.reserved[0].until = w.day
	Infra.daily(w)
	t.ok(w.infra.reserved.is_empty(), "an agreement ends")
	# a building of its own
	var slots := Infra.slots(w)
	t.ok(Infra.build_site(w, "centre", "pacific") != "", "a data centre needs an office in the region")
	t.ok(Infra.build_site(w, "centre", w.co.region) != "" and Energy.sign_grid(w, "middle", w.co.region) == "" and Infra.build_site(w, "centre", w.co.region) == "", "a data centre is begun once the grid operator has agreed")
	t.ok(Infra.slots(w) == slots, "it holds nothing while it's being built")
	t.days(w, 95)
	t.ok(Infra.slots(w) == slots + 1536, "and 1,536 cards afterwards")
	t.ok(World.validate(w) == "", "the books still balance: " + World.validate(w))
	var poor: Dictionary = t.fresh()
	t.ok(Infra.buy_gpus(poor, "k4", 1) != "" and Infra.build_site(poor, "hall", poor.co.region) != "", "a new company can't have all this")

static func _use(w: Dictionary, id: String) -> float:
	for c in Infra.clusters(w):
		if c.id == id:
			return c.use
	return 0.0

static func datasets(t: Node) -> void:
	var w := rich(t)
	t.ok(w.datasets.size() == 1 and w.datasets[0].version == "1.0", "a company starts with one small collection")
	var d: Dictionary = w.datasets[0]
	var q := Data.quality(d)
	var tokens: float = d.tokens
	var cash: float = w.fin.cash
	t.ok(Data.begin(w, "clean", int(d.id)) == "", "cleaning starts")
	t.ok(w.fin.cash < cash, "and costs money")
	t.ok(Data.begin(w, "label", int(d.id)) != "", "one piece of work at a time on a dataset")
	_until(w, func(): return w.data_jobs.is_empty())
	t.ok(Data.quality(d) > q + 5.0 and d.version == "1.1", "a cleaner dataset is a new version: %.0f to %.0f" % [q, Data.quality(d)])
	t.ok(d.tokens < tokens, "and a little smaller")
	var labels: float = d.labels
	Data.begin(w, "label", int(d.id))
	_until(w, func(): return w.data_jobs.is_empty())
	t.ok(d.labels > labels + 15.0 and d.version == "1.2" and d.versions.size() == 3, "labels")
	tokens = d.tokens
	Data.begin(w, "expand", int(d.id))
	_until(w, func(): return w.data_jobs.is_empty())
	t.ok(d.tokens > tokens * 1.4, "more tokens")
	t.ok(Data.begin(w, "language", int(d.id), {"lang": "en"}) != "", "a language it already has")
	t.ok(Data.begin(w, "language", int(d.id), {"lang": "ja"}) == "", "a new language")
	_until(w, func(): return w.data_jobs.is_empty())
	t.ok(d.langs.ja > 0.1, "is covered afterwards")
	var sum := 0.0
	for l in d.langs:
		sum += d.langs[l]
	t.near(sum, 1.0, "language shares add up")
	t.ok(Data.use_version(w, int(d.id), "1.1") == "" and d.version == "1.1" and not d.langs.has("ja"), "an earlier version is used again")
	Data.begin(w, "check", int(d.id))
	_until(w, func(): return w.data_jobs.is_empty())
	t.ok(d.version == "1.5", "new work continues the numbering: " + d.version)
	# making, finding, buying, combining
	t.ok(Data.begin(w, "create", 0, {"name": "Kod", "domain": "code", "tokens": 20.0, "langs": ["en", "tr"]}) == "", "writing a dataset")
	_until(w, func(): return w.data_jobs.is_empty())
	var own: Dictionary = w.datasets[-1]
	t.ok(own.licence == "owned" and own.mix.code > 0.8 and own.langs.tr > 0.4 and Data.records(own) > 1e6, "it belongs to the company")
	t.ok(Data.begin(w, "search", 0, {}) == "", "a search")
	_until(w, func(): return w.data_jobs.is_empty())
	t.ok(w.datasets[-1].made == "search" and w.datasets[-1].cost == 0.0, "finds something free")
	var offer: Dictionary = w.data_offers[0]
	cash = w.fin.cash
	t.ok(Data.buy(w, int(offer.id)) == "" and w.datasets[-1].licence == "licensed", "an offer is bought")
	t.near(cash - w.fin.cash, offer.price, "for its price")
	t.ok(Data.merge(w, int(own.id), int(d.id), "Beraber") == "" and absf(w.datasets[-1].tokens - own.tokens - d.tokens) < 0.01, "two datasets become one")
	t.ok(Data.begin(w, "synthetic", 0, {"tokens": 10.0}) != "", "model-written data needs a topic")
	# unclear rights are a risk, and can be cleared
	own.licence = "unclear"
	t.ok(Data.blend(w, [own.id]).murky == 1.0, "unclear rights follow into the model")
	Data.begin(w, "rights", int(own.id))
	_until(w, func(): return w.data_jobs.is_empty())
	t.ok(own.licence == "licensed", "the rights are cleared")
	# storage and archive
	var used := Infra.storage_used(w)
	t.ok(Data.archive(w, int(d.id)) == "" and Infra.storage_used(w) < used, "an archived dataset frees storage")
	w.infra.storage = 0.01
	t.ok(Data.begin(w, "create", 0, {"name": "X", "domain": "web", "tokens": 50.0, "langs": ["en"]}) != "", "a full storage stops new data")
	# projects leave data behind
	w.infra.storage = 500.0
	var n: int = w.datasets.size()
	for i in 12:
		var c := Contracts.make(w)
		c.kind = "analysis"
		Data.from_contract(w, c)
	t.ok(w.datasets.size() > n and w.datasets[-1].licence == "consent", "customer projects bring data")

static func _until(w: Dictionary, done: Callable, most := 900) -> void:
	for i in most:
		if done.call():
			return
		World.tick(w)

static func laboratory(t: Node) -> void:
	var w: Dictionary = t.fresh()
	var cash: float = w.fin.total.get("research", 0.0)
	t.ok(Rnd.research(w, "nets") == "", "a topic starts")
	t.ok(Infra.split(w).research > 0.0, "experiments take computing")
	t.ok(Rnd.lab_month(w) > 1000.0, "and money")
	var normal := Rnd.points_per_day(w)
	Rnd.set_funding(w, "rich")
	t.ok(Rnd.points_per_day(w) > normal * 1.2 and Rnd.lab_month(w) > 0.0, "more money, faster research")
	Rnd.set_funding(w, "normal")
	var lead: Dictionary = Staff.members(w, "research")[0]
	t.ok(Rnd.set_lead(w, int(lead.id)) == "" and Rnd.points_per_day(w) > normal, "a lead helps")
	t.ok(Rnd.set_lead(w, int(w.staff[0].id)) != "", "somebody else can't lead it")
	t.ok(not Models.option_open(w, Ai.ARCHS, "recurrent"), "the architecture is closed before")
	t.days(w, 60)
	t.ok(w.rnd.done.has("nets") and Models.option_open(w, Ai.ARCHS, "recurrent"), "and open after the topic")
	t.ok(w.fin.total.research < cash - 2000.0, "the experiments were paid")
	w.staff = w.staff.filter(func(e): return e.dept != "research")
	Rnd.research(w, "tokenizers")
	t.days(w, 40)
	t.ok(w.rnd.progress.get("tokenizers", 0.0) < 1.0, "without researchers nothing happens")
	# everything the brief asks for can be researched, and each topic does something
	for id in ["transformer", "tokenizers", "nets", "context_windows", "quant", "finetune", "adapters", "vision_audio", "reasoning", "distill", "batching", "safety", "qlora"]:
		t.ok(C.TOPICS.has(id), "topic: " + id)
	for id in C.TOPICS:
		var x: Dictionary = C.TOPICS[id]
		t.ok(["cap", "data", "eval", "train", "serve", "ux", "abroad", "media", "robot", "health", "risk", "rp", "label", "small", "scale", "size", "opens", "cooling", "outside_air", "saving", "reuse", "trade"].any(func(k): return x.has(k)), "%s has an effect" % id)
		for n in x.needs:
			t.ok(C.TOPICS.has(n) and int(C.TOPICS[n].stage) <= int(x.stage), "%s can be reached" % id)
	for table in [Ai.ARCHS, Ai.METHODS, Ai.CONTEXTS, Ai.QUANTS]:
		for k in table:
			t.ok(not table[k].has("topic") or C.TOPICS.has(table[k].topic), "%s opens with a topic" % k)

static func design(t: Node) -> void:
	var w := rich(t, 3)
	var d := Models.design(w)
	d.name = "Kivi"
	var base := Models.evaluate(w, d)
	t.ok(Models.problem(w, d) == "", "the team's own design can start: " + Models.problem(w, d))
	# each choice changes the result
	var other := func(change: Dictionary) -> Dictionary:
		var x: Dictionary = d.duplicate(true)
		x.merge(change, true)
		return Models.evaluate(w, x)
	t.ok(other.call({"params": 20.0}).compute > base.compute * 5.0, "more parameters need more computing")
	var fed: Dictionary = base.blend.duplicate(true)
	fed.tokens = 4000.0
	var big: Dictionary = d.duplicate(true)
	big.params = 20.0
	t.ok(Models.evaluate(w, big, fed).capability > Models.evaluate(w, d, fed).capability + 8.0, "and are more capable when there is enough data")
	t.ok(other.call({"params": 20.0}).capability < Models.evaluate(w, big, fed).capability - 5.0, "but not without it")
	learn(w, ["nets", "transformer", "context_windows", "quant", "finetune", "instruct", "adapters", "qlora"])
	base = Models.evaluate(w, d)
	t.ok(other.call({"arch": "recurrent"}).serve < base.serve * 0.7, "the architecture changes the cost of serving")
	t.ok(other.call({"context": 128}).skills.context > base.skills.context + 5.0, "a longer context helps with long texts")
	t.ok(other.call({"quant": "int4"}).serve < base.serve * 0.6 and other.call({"quant": "int4"}).capability < base.capability, "quantisation: cheaper and weaker")
	t.ok(other.call({"category": "coding"}).skills.coding > base.skills.coding + 5.0, "a coding model codes better")
	t.ok(other.call({"category": "reasoning"}).skills.reasoning > base.skills.reasoning + 4.0, "a reasoning model reasons better")
	t.ok(other.call({"langs": ["en"]}).skills.turkish < base.skills.turkish - 5.0, "without Turkish, no Turkish")
	t.ok(other.call({"budget": 200000.0}).capability > base.capability + 1.0, "a development budget helps")
	var worse: Dictionary = fed.duplicate(true)
	worse.quality = 30.0
	fed.quality = 85.0
	t.ok(Models.evaluate(w, d, fed).capability > Models.evaluate(w, d, worse).capability + 6.0, "good data beats bad data")
	# impossible designs are refused with a reason
	for x in [{"params": 700.0}, {"arch": "reasoner"}, {"context": 1000}, {"category": "small", "params": 20.0}, {"method": "lora"}, {"sets": []}, {"langs": []}, {"name": "  "}, {"version": "7.3"}]:
		var y: Dictionary = d.duplicate(true)
		y.merge(x, true)
		t.ok(Models.problem(w, y) != "", "refused: %s" % x)
	# a model from the past can still be improved, but nobody starts with its architecture any more
	learn(w, ["deep"])
	var old := make(t, w, {"arch": "basic"})
	old.arch = "rnn"
	var year := Era.year
	Era.year = 2023.25
	var next := Models.design(w, old)
	next.focus = d.focus
	t.ok(next.method == "continued" and Models.problem(w, next) == "", "an old architecture doesn't lock its models: " + Models.problem(w, next))
	var start: Dictionary = next.duplicate(true)
	start.method = "pretrain"
	t.ok(Models.problem(w, start) == "That architecture is out of date. Choose a newer one.", "but nothing new starts with it, and the reason is named")
	var anew := Models.renewed(w, next)
	anew.version = Models.default_version(w, old, true)
	t.ok(Models.problem(w, anew) == "" and anew.arch == "tuned" and int(anew.parent) == int(old.id), "the team can build it again with today's: " + Models.problem(w, anew))
	t.ok(Models.evaluate(w, anew).capability > Models.evaluate(w, next).capability + 5.0, "which makes it clearly better")
	var speck: Dictionary = next.duplicate(true)
	speck.params = Ai.PARAMS[0]
	t.ok(Models.problem(w, speck).begins_with("That size belongs to the past"), "a tiny size is called too small, not too large: " + Models.problem(w, speck))
	var grown := Models.renewed(w, speck)
	grown.version = Models.default_version(w, old, true)
	t.ok(Models.problem(w, grown) == "" and grown.params > speck.params, "and can be built again in a size of today: " + Models.problem(w, grown))
	Era.year = year
	t.ok(Models.size_of(3.0) == "small" and Models.size_of(120.0) == "large", "sizes have names")
	for i in range(Ai.PARAMS.find(0.1) + 1, Ai.PARAMS.size()):
		t.ok(Models.at_size(Ai.PARAMS[i], "compute") > Models.at_size(Ai.PARAMS[i - 1], "compute") and Models.at_size(Ai.PARAMS[i], "base") > Models.at_size(Ai.PARAMS[i - 1], "base"), "a larger size is larger in every way")
	for s in C.SIZES:
		t.near(Models.at_size(Ai.CLASS_PARAMS[s], "base"), C.SIZES[s].base, "the sizes of the first version are unchanged: " + s)

static func training(t: Node) -> void:
	var w := rich(t)
	learn(w, ["tokenizers", "finetune", "instruct", "adapters", "quant", "qlora"])
	Infra.set_cloud(w, 60.0)
	# the same run twice gives the same model
	var a: Dictionary = w.duplicate(true)
	var m := make(t, w, {"params": 3.0})
	var n := make(t, a, {"params": 3.0})
	t.ok(t.diff(m, n) == "", "training is deterministic: " + t.diff(m, n))
	var run: Dictionary = w.runs[-1]
	t.ok(run.log.size() > 3 and run.log[0].loss > run.log[-1].loss + 2.0, "the loss falls: %.2f to %.2f" % [run.log[0].loss, run.log[-1].loss])
	t.ok(run.log.all(func(x): return x.val >= x.loss and x.use > 0.05 and x.use < 1.0), "validation loss and utilisation are plausible")
	t.ok(run.vram > 10.0 and run.compute > 0.0 and run.state == "finished", "the history keeps memory, computing and the result")
	var sum := 0.0
	for p in m.parts:
		sum += p[1]
	t.near(sum, m.capability, "the report explains every point of the capability", 0.001)
	# settings matter
	var good := Models.design(w)
	var bad: Dictionary = good.duplicate(true)
	bad.lr = 0.01
	t.ok(Models.evaluate(w, bad).capability < Models.evaluate(w, good).capability - 2.0 and Models.evaluate(w, bad).risk > Models.evaluate(w, good).risk * 2.0, "a wild learning rate hurts and destabilises")
	bad = good.duplicate(true)
	bad.batch = 4096
	t.ok(Models.evaluate(w, bad).capability < Models.evaluate(w, good).capability and Models.evaluate(w, bad).vram_need > Models.evaluate(w, good).vram_need * 1.3, "a huge batch needs memory and teaches less")
	# more computing, faster; too little memory, slower
	var slow: float = Models.evaluate(w, good).train_days
	Infra.set_cloud(w, 240.0)
	t.ok(Models.evaluate(w, good).train_days < slow * 0.5, "more computing shortens the run")
	var large: Dictionary = good.duplicate(true)
	large.params = 20.0
	Infra.set_cloud(w, 6.0)
	t.ok(Models.evaluate(w, large).vram_have < Models.evaluate(w, large).vram_need and Models.evaluate(w, large).speed < Models.evaluate(w, good).speed, "a model that doesn't fit in memory trains slowly")
	Infra.set_cloud(w, 60.0)
	# methods for finished models
	for method in ["instruct", "sft", "special", "lora", "qlora"]:
		var parent := Rnd.model(w, int(m.id))
		var e := Models.design(w, parent)
		e.method = method
		e.focus = "coding"
		Models.advise(w, e)
		var x := Models.evaluate(w, e)
		t.ok(x.compute < Models.evaluate(w, good).compute * 0.4 and x.capability > parent.capability - 1.0, "%s is cheap and doesn't ruin the model" % method)
	var lora := make(t, w, {"method": "lora", "focus": "coding"}, m)
	t.ok(lora.skills.coding > m.skills.coding + 0.8 and int(lora.parent) == int(m.id), "LoRA teaches the chosen skill")
	var again := Models.design(w, lora)
	again.merge({"method": "lora", "focus": "coding"}, true)
	var first := Models.design(w, m)
	first.merge({"method": "lora", "focus": "coding"}, true)
	Models.advise(w, again)
	Models.advise(w, first)
	t.ok(Models.evaluate(w, again).parts[1][1] < Models.evaluate(w, first).parts[1][1] * 0.7, "doing it again helps less")
	# pause, change, limits, stop, checkpoint
	var d := Models.design(w)
	d.name = "Dur"
	d.max_days = 6
	t.ok(Models.begin(w, d) == "", "a run with a time limit")
	var id := int(w.programs[-1].id)
	Models.pause(w, id, true)
	var done: float = w.programs[-1].work_done
	t.days(w, 5)
	t.ok(Models.find(w, id).work_done == done, "a paused programme stands still")
	Models.pause(w, id, false)
	Infra.set_cloud(w, 8.0)
	_until(w, func(): return Models.find(w, id).is_empty())
	t.ok(w.models[-1].name == "Dur" and w.runs[-1].state == "cut", "the limit ends it early")
	t.ok(w.models[-1].parts.any(func(p): return p[0] == "Training ended early" and p[1] < -1.0), "and the model is weaker for it")
	d = Models.design(w)
	d.name = "Yok"
	Models.begin(w, d)
	var failed := int(w.stats.failed)
	t.ok(Models.cancel(w, int(w.programs[-1].id)) == "" and int(w.stats.failed) == failed + 1 and w.runs[-1].state == "stopped", "a stopped run counts as a failure and stays in the history")

static func costs(t: Node) -> void:
	var w := rich(t)
	Infra.set_cloud(w, 80.0)
	var d := Models.design(w)
	d.name = "Hesap"
	d.budget = 60000.0
	var guess := Models.evaluate(w, d)
	var before: float = w.fin.total.get("models", 0.0)
	Models.begin(w, d)
	_until(w, func(): return w.programs.is_empty())
	var m: Dictionary = w.models[-1]
	t.near(before - w.fin.total.models, 60000.0, "the development budget is spent, once", 0.001)
	t.near(m.cost.budget, 60000.0, "and shown in the model's costs", 0.001)
	t.ok(m.cost.computing > 0.0 and m.cost.people > 0.0, "computing and people are counted")
	t.near(m.cost.computing, guess.money, "the forecast of the computing cost holds", 0.35)
	t.near(m.total, m.cost.data + m.cost.computing + m.cost.people + m.cost.budget, "the total is the sum")
	t.ok(w.fin.total.cloud < 0.0 and World.validate(w) == "", "the cloud was paid from the company's account: " + World.validate(w))
	t.ok(Fin.COSTS.has("models") and Fin.COSTS.has("hosting"), "in the same books as everything else")
	# quick programmes pay for their data package
	var cash: float = w.fin.cash
	t.ok(Rnd.start_program(w, "Paket", "small", "curated", "data") == "", "the quick way")
	t.near(cash - w.fin.cash, 110000.0, "pays for its data")
	t.ok(w.datasets[-1].made == "package" and w.datasets[-1].cost == 110000.0, "which then belongs to the studio")
	var poor: Dictionary = t.fresh()
	var gone: float = poor.fin.cash - 10000.0
	poor.fin.cash -= gone
	poor.fin.paid_in -= gone
	t.ok(Rnd.start_program(poor, "Paket", "small", "curated", "data") != "", "without money it doesn't start")

static func bench(t: Node) -> void:
	var w := rich(t)
	learn(w, ["finetune", "transformer", "nets"])
	Infra.set_cloud(w, 100.0)
	Data.add(w, "Code", "buy", 90.0, {"code": 0.95, "web": 0.05}, {"en": 1.0}, {"accuracy": 85.0, "diversity": 70.0, "clean": 85.0, "labels": 70.0}, "licensed", 0.0)
	Data.add(w, "Math", "buy", 90.0, {"math": 0.95, "web": 0.05}, {"en": 1.0}, {"accuracy": 85.0, "diversity": 70.0, "clean": 85.0, "labels": 70.0}, "licensed", 0.0)
	var code := int(w.datasets[-2].id)
	var math := int(w.datasets[-1].id)
	var a := make(t, w, {"name": "Koder", "category": "coding", "sets": [code], "focus": "coding"})
	var b := make(t, w, {"name": "Hesapci", "category": "reasoning", "sets": [math], "focus": "data"})
	t.ok(a.skills.size() == Ai.DIMS.size(), "a model has every skill")
	t.ok(a.skills.coding > b.skills.coding + 8.0 and b.skills.math > a.skills.math + 8.0, "scores follow the data and the design")
	var x := Models.latest_test(w, int(a.id))
	t.ok(x.kind == "internal" and x.scores.values().all(func(v): return v >= 0.0 and v <= 100.0), "the team tests every new model")
	t.ok(Models.extremes(x.scores)[0].has("coding"), "its strengths are known")
	var cash: float = w.fin.cash
	t.ok(Models.test(w, int(a.id)) == "" and w.fin.cash < cash, "an independent test costs money")
	x = Models.latest_test(w, int(a.id))
	t.near(x.scores.coding, Models.score(a.skills.coding), "and is exact")
	t.ok(Models.test(w, int(a.id)) != "", "once is enough")
	# rivals can be compared, and advertise more than they have
	var r: Dictionary = w.rivals[0]
	t.ok(r.models[-1].skills.size() == Ai.DIMS.size() and Rivals.claimed(r, "math") > Models.score(r.models[-1].skills.math), "rivals flatter themselves")
	t.ok(Rivals.test(w, r.id) == "" and absf(Rivals.claimed(r, "math") - Models.score(r.models[-1].skills.math)) < 0.001, "until somebody checks")
	# customers buy what the benchmarks measure
	t.ok(Models.fit(a, "coding") > Models.fit(b, "coding") + 5.0, "a coding model suits developers better")

static func versions(t: Node) -> void:
	var w := rich(t)
	Infra.set_cloud(w, 200.0)
	learn(w, ["tokenizers", "finetune", "instruct", "adapters"])
	Infra.buy_storage(w, 100.0)
	t.ok(Models.versions(w, {}).keys() == ["0.1", "0.3", "0.5", "0.9", "1.0"], "a first version is anything from 0.1 to 1.0")
	var numbers := []
	var m := make(t, w, {"name": "Aile", "version": "0.1"})
	numbers.append(m.version)
	for x in [["0.5", "continued"], ["1.0", "instruct"], ["1.1", "lora"], ["2.0", "continued"], ["3.0", "sft"]]:
		t.ok(Models.versions(w, m).has(x[0]), "%s can follow %s" % [x[0], m.version])
		m = make(t, w, {"version": x[0], "method": x[1]}, m)
		numbers.append(m.version)
	t.ok(numbers == ["0.1", "0.5", "1.0", "1.1", "2.0", "3.0"], "a family grows from 0.1 to 3.0: %s" % [numbers])
	t.ok(Models.family(w, "Aile").size() == 6 and Models.lineage(w, m).size() == 6, "and every version knows where it comes from")
	t.ok(w.awards.has("v1") and w.awards.has("family"), "which earns achievements")
	var d := Models.design(w, m)
	d.version = "1.1"
	t.ok(Models.problem(w, d) != "", "a number can't be used twice")
	for k in ["id", "name", "version", "arch", "params", "sets", "capability", "total", "team", "day", "fine", "rep", "settings", "method", "parts"]:
		t.ok(m.has(k), "the registry knows its " + k)
	t.ok(w.runs.filter(func(r): return r.name == "Aile").size() == 6, "with six training runs")
	# an empty promise costs trust
	var rep: float = w.co.reputation
	var weak: Dictionary = m.duplicate(true)
	weak.version = "4.0"
	Models._promise(w, weak, m.capability)
	t.ok(w.co.reputation < rep and weak.rep < 50.0, "a big number without a big step disappoints")
	# there is always a choice, in rising order, and every number says what it promises
	for x in [["0.1", ["0.2", "0.5", "0.9", "1.0", "1.5", "2.0"]], ["0.4", ["0.5", "0.10", "0.15", "1.0", "1.5", "2.0"]], ["0.9", ["0.10", "0.15", "0.20", "1.0", "1.5", "2.0"]], ["0.12", ["0.13", "0.15", "0.20", "1.0", "1.5", "2.0"]], ["0.14", ["0.15", "0.20", "0.25", "1.0", "1.5", "2.0"]], ["2.5", ["2.6", "2.10", "2.15", "3.0", "3.5", "4.0"]]]:
		var kin := {"models": [{"name": "Dal", "version": x[0]}], "programs": []}
		t.ok(Models.steps(kin, {"name": "Dal"}).keys() == x[1], "after %s come %s" % [x[0], Models.steps(kin, {"name": "Dal"}).keys()])
		t.ok(Models.steps(kin, {"name": "Dal"}).values()[0] == "small" and Models.versions(kin, {"name": "Dal"}).values().all(func(v): return v.length() > 5), "the first is a small update")
	# a bolder number asks for more and earns more
	var trust := func(step: String, more: float) -> float:
		var co: Dictionary = w.duplicate(true)
		co.co.reputation = 40.0
		var one: Dictionary = m.duplicate(true)
		one.capability = 40.0 + more
		Models._promise(co, one, 40.0, step)
		return co.co.reputation - 40.0
	t.ok(trust.call("small", 0.0) == 0.0 and trust.call("larger", 2.0) > 0.0 and trust.call("big", 2.0) < 0.0, "a small update promises nothing, a big one does")
	t.ok(trust.call("leap", 8.0) > trust.call("generation", 8.0) and trust.call("leap", 5.0) < trust.call("generation", 1.0), "skipping a generation is the greatest gamble")
	var old: Dictionary = Models.family(w, "Aile")[1]
	t.ok(Rnd.retire(w, int(old.id)) == "" and old.retired, "an old version is retired")

static func _product(t: Node, w: Dictionary, kind := "api", seg := "data", pricing := "subscription") -> Dictionary:
	if w.models.is_empty():
		Infra.set_cloud(w, 100.0)
		make(t, w, {"name": "Servis"})
	var err := Products.create(w, "Servis %d" % w.products.size(), kind, seg, int(w.models[-1].id), pricing, C.SEGMENTS[seg].price * C.PRODUCT_KINDS[kind].worth)
	t.ok(err == "", "a product: " + err)
	var p: Dictionary = w.products[-1]
	_until(w, func(): return p.stage == "live")
	return p

static func hosting(t: Node) -> void:
	var w := rich(t)
	w.cfg.events = 0.0 # no accidents while measuring
	var p := _product(t, w)
	t.ok(w.deployments.size() == 1 and int(w.deployments[0].model) == int(p.model), "a product starts its model's service")
	t.days(w, 120)
	var d: Dictionary = w.deployments[0]
	t.ok(d.requests > 0.0 and d.tokens > 0.0 and d.latency > 20.0 and d.got >= d.need, "customers are served")
	t.ok(w.fin.total.hosting < 0.0, "hosting costs money")
	t.ok(Hosting.deploy(w, int(p.model)) != "" and Hosting.stop(w, int(d.id)) != "", "one service for each model, and it can't stop under a product")
	# options change speed and need
	var need: float = Hosting.needs(w).need
	var wait := Hosting.latency(w, d)
	t.ok(Hosting.set_option(w, int(d.id), "speed", "fast") == "" and Hosting.latency(w, d) < wait * 0.7 and Hosting.needs(w).need > need * 1.2, "fast answers take more computing")
	Hosting.set_option(w, int(d.id), "speed", "balanced")
	t.ok(Hosting.set_option(w, int(d.id), "limit", "tight") == "" and Hosting.needs(w).need < need * 0.8, "tight limits save computing")
	Hosting.set_option(w, int(d.id), "limit", "normal")
	t.ok(Hosting.set_option(w, int(d.id), "tier", "global") != "", "several regions need several offices")
	t.ok(Hosting.set_option(w, int(d.id), "tier", "high") == "", "high availability")
	# computing kept free, and computing that runs out
	var free: float = Infra.split(w).training
	t.ok(Hosting.set_cards(w, int(d.id), d.need + 30.0) == "" and Infra.split(w).training < free - 25.0, "reserved computing is gone for training")
	Hosting.set_cards(w, int(d.id), 0.0)
	p.customers = 90000.0
	Infra.set_cloud(w, 4.0)
	t.days(w, 25)
	t.ok(Infra.split(w).shortage > 0.3 and d.load > 1.0, "too many customers for the computing")
	var mood: float = p.satisfaction
	t.days(w, 40)
	t.ok(p.satisfaction < mood, "and they notice")
	Infra.set_edge(w, 300.0)
	t.ok(Infra.split(w).shortage < 0.01, "hosting capacity solves it")
	# outages
	Hosting.monthly(w)
	Hosting._fail(w, d)
	var o: Dictionary = w.outages[-1]
	o.left = 30.0
	t.ok(o.state == "open" and Hosting.short(w, p, Infra.split(w)) >= o.share, "an outage reaches the customers")
	t.ok(Auto.problems(w).any(func(x): return x.screen == "hosting"), "and is reported")
	t.days(w, 3)
	t.ok(Hosting.uptime(w) < 99.5, "the uptime falls: %.2f" % Hosting.uptime(w))
	var rep: float = w.co.reputation
	Hosting._fail(w, d)
	t.ok(w.co.reputation < rep, "and the company's name suffers")
	w.outages.pop_back()
	var cash: float = w.fin.cash
	var tries := 0
	while o.state == "open" and tries < 3:
		Hosting.fix(w, int(o.id), ["experts", "cloud", "restart"][tries])
		tries += 1
	t.ok(o.state == "solved" and w.fin.cash < cash, "specialists end it")
	t.ok(Hosting.fix(w, int(o.id), "restart") != "", "once is enough")
	# better care, fewer failures
	w.cfg.events = 1.0
	var count := func(tier: String) -> int:
		var x: Dictionary = w.duplicate(true)
		x.deployments[0].tier = tier
		var n := 0
		for i in 4000:
			Hosting.daily(x)
			for y in x.outages:
				if y.state == "open":
					n += 1
					y.state = "solved"
		return n
	var risky: int = count.call("basic")
	var safe: int = count.call("high")
	t.ok(risky > safe * 2, "a better safety net means fewer outages: %d and %d" % [risky, safe])

static func api(t: Node) -> void:
	var w := rich(t)
	w.cfg.events = 0.0
	var p := _product(t, w, "api", "data", "tokens")
	var before: float = w.fin.total.get("product_sales", 0.0)
	t.days(w, 150)
	t.ok(p.customers > 0.0 and w.fin.total.product_sales > before, "the API earns money")
	t.near(p.income, w.fin.total.product_sales, "and its own figures agree with the books", 1e-6)
	t.ok(p.tokens > 0.0 and absf(p.tokens - p.requests * Ai.TOKENS_PER_REQUEST) < 1.0, "requests and tokens are counted")
	t.ok(w.api_stats.size() >= 4 and w.api_stats[-1].requests > 0.0, "and kept month by month")
	t.near(p.history[-1].income, w.api_stats[-1].income, "products and totals agree", 1e-6)
	# the price of a million tokens and the monthly price are the same thing
	t.ok(Products.set_token_price(w, int(p.id), 40.0) == "", "a token price")
	t.near(Products.token_price(p), 40.0, "is kept")
	t.near(p.price, 40.0 * Products.tokens_each(p), "and sets the monthly price")
	t.ok(Products.set_token_price(w, int(p.id), 1e6) != "", "within reason")
	# free tiers
	Products.change_pricing(w, int(p.id), "freemium")
	Products.set_quota(w, int(p.id), 0.05)
	var small := Products.plan(p)
	Products.set_quota(w, int(p.id), 0.8)
	var large := Products.plan(p)
	t.ok(large.win > small.win and large.use > small.use and large.pay < small.pay, "a larger free tier brings more users who pay less")
	t.ok(Products.set_quota(w, int(p.id), 5.0) != "", "but there is a limit")
	# packages and private hosting
	var s := _product(t, w, "private", "enterprise", "contract")
	t.ok(C.PRODUCT_KINDS.private.use > 1.5 and Products.usual_price(s) > C.SEGMENTS.enterprise.price * 1.9, "private hosting costs double and uses double")
	_product(t, w, "suite", "industry", "contract")
	var young: Dictionary = t.fresh()
	t.ok(not Products.kind_open(young, "suite"), "enterprise packages come later")
	# better models and better service win customers
	var base := Market.player_weight(w, p)
	var m := Rnd.model(w, int(p.model))
	for k in m.skills:
		m.skills[k] += 10.0
	t.ok(Market.player_weight(w, p) > base * 1.5, "a better model attracts more")
	# customers' data only with their consent, and it helps
	Products.set_collect(w, int(p.id), true)
	p.month_tokens = 1e12
	Data.monthly(w)
	t.ok(w.datasets.any(func(d): return d.made == "feedback" and d.licence == "consent"), "agreed feedback becomes a dataset")
	t.ok(Products.month_cost(w, p) > 0.0, "running costs are known for each product")

static func competitors(t: Node) -> void:
	var w: Dictionary = t.fresh(9)
	for r in w.rivals:
		t.ok(r.models.size() == 1 and r.models[0].capability == r.cap and r.models[0].params > 0.0, r.id + " has a model")
	var gpu := {}
	for r in w.rivals:
		gpu[r.id] = r.gpu
	var phases := {}
	for i in 900:
		World.tick(w)
		if int(w.day) % 7 == 1:
			Bot.week(w)
		for r in w.rivals:
			phases[Rivals.phase(r)] = true
	t.ok(phases.size() == 4, "rivals go through research, data, training and evaluation")
	for r in w.rivals:
		if r.alive:
			t.ok(r.models.size() >= 2 and absf(r.models[-1].capability - r.cap) < 3.0 and r.models[-1].version != r.models[0].version, "%s released new versions: %d, cap %.1f of %.1f, progress %.2f, cash %.0f, staff %.0f" % [r.id, r.models.size(), r.cap, r.models[-1].capability, r.progress, r.cash, r.staff])
			t.ok(r.models[-1].cost > 0.0, r.id + " paid for them")
	t.ok(w.rivals.any(func(r): return r.gpu > gpu[r.id] * 1.3), "some built more computing")
	t.ok(w.rivals.any(func(r): return r.talent > 1.0), "some hired researchers")
	var sheet := Rivals.sheet(w)
	t.ok(sheet[0].player and sheet.size() == w.rivals.filter(func(r): return r.alive).size() + 1, "everyone is on the comparison sheet")
	for k in ["model", "params", "capability", "cost", "price", "income", "share", "research", "technology", "computing"]:
		t.ok(sheet.all(func(x): return x.has(k)), "which shows " + k)
	# they answer a player who takes their customers
	var p := {}
	for x in Products.live(w):
		p = x
	t.ok(not p.is_empty(), "the player sells something")
	for r in w.rivals:
		if r.products.has(p.segment):
			var take: float = r.products[p.segment].customers * 0.8
			r.products[p.segment].customers -= take
			p.customers += take
	var answers := 0
	for i in 12:
		for r in w.rivals:
			if r.alive:
				r.answered = -999
				Rivals._answer(w, r, Rivals.info(r.id))
				answers += 1 if int(r.answered) == int(w.day) else 0
	t.ok(answers >= 2, "several rivals react: %d" % answers)
	var said := {}
	for r in w.rivals:
		for l in r.log:
			said[l.text] = true
	t.ok(said.keys().filter(func(s): return s.contains("{product}")).size() >= 2, "each in its own way")

## Managers care for data and hardware, but only once the player allows it.
static func managers(t: Node) -> void:
	var w := rich(t)
	w.cfg.events = 0.0
	Infra.buy_gpus(w, "k4", 48)
	w.infra.broken["k4"] = 30
	w.auto.unlocked = 2
	Auto.set_level(w, 2)
	for i in 7:
		World.tick(w)
	t.ok(w.data_jobs.is_empty() and w.auto.ideas.any(func(x): return x.kind == "data") and w.auto.ideas.any(func(x): return x.kind == "repair"), "without permission they only suggest")
	Auto.set_limits(w, 5e6, 1.0)
	Auto.set_perm(w, "data", true)
	Auto.set_perm(w, "repairs", true)
	w.infra.broken["k4"] = 30
	for i in 7:
		World.tick(w)
	t.ok(w.data_jobs.size() == 1, "with it, the data team starts cleaning")
	t.ok(Infra.broken(w, "k4") < 5, "and the cards are repaired")
	t.ok(w.auto.log.filter(func(l): return l.by == "auto").size() >= 2 and World.validate(w) == "", "both are in the log, and the books balance")

## Games of the first version, made with that version, open and go on.
static func oldsaves(t: Node) -> void:
	_opened(t, ["v1-day-4", "v1-day-400", "v1-day-1300", "v2-day-40", "v2-day-1500", "v3-day-60", "v3-day-900"])

static func newersaves(t: Node) -> void:
	_opened(t, ["v5-day-500", "v5-day-1200", "v6-day-800", "v7-day-1101", "v8-day-1400", "v9-day-1500", "v10-day-1600", "v11-day-1500"])

static func _opened(t: Node, names: Array) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(Saves.root))
	for name in names:
		var bytes := FileAccess.get_file_as_bytes("res://tests/old-saves/%s.db" % name)
		var f := FileAccess.open(Saves.path_of(name), FileAccess.WRITE)
		f.store_buffer(bytes)
		f.close()
		var raw := Saves._read(Saves.path_of(name))
		t.ok(raw.error == "" and int(raw.get("w", {}).get("version", 0)) == int(name.get_slice("-", 0).substr(1)), name + " is a save of an older version: " + raw.error)
		var cash: float = raw.w.fin.cash
		var mrr := 0.0
		for p in raw.w.products:
			if p.stage == "live":
				mrr += p.customers * p.price
		var caps: Array = raw.w.models.map(func(m): return m.capability)
		var got := Saves.read(name)
		var w: Dictionary = got.w
		t.ok(got.error == "" and got.restored == "" and int(w.version) == World.VERSION, name + " opens")
		t.ok(World.validate(w) == "", name + " is whole: " + World.validate(w))
		t.ok(not Guide.state(w).on, "nobody is taught in the middle of a game")
		t.ok(w.fin.cash == cash and int(w.day) == int(name.get_slice("-", 2)), "with the same money on the same day")
		t.ok(w.models.map(func(m): return m.capability) == caps, "and the same models")
		t.ok(w.models.all(func(m): return m.skills.size() == Ai.DIMS.size() and m.params > 0.0), "which now have benchmarks")
		var after := 0.0
		for p in Products.live(w):
			after += p.customers * p.price
			t.ok(not Hosting.of_model(w, int(p.model)).is_empty(), "every product has its service")
		t.near(after, mrr, "no customer is lost")
		t.ok(w.datasets.size() >= 1 and w.auto.perms.has("data") and not w.auto.perms.data, "datasets are there, and new autonomy areas stay off")
		t.ok(Saves.write(name, w) == "" and t.diff(w, Saves.read(name).w) == "", "it saves in the new form")
		t.days(w, 250 if w.staff.size() < 200 else 120, true)
		t.ok(World.validate(w) == "" and w.co.over == "", "and goes on for months: " + World.validate(w))
		if mrr > 0.0:
			t.ok(Products.mrr(w) > mrr * 0.8, "without collapsing: %d before, %d after" % [mrr, Products.mrr(w)])

## The game must not contain anything that could train, load or download a real model.
static func nothing_real(t: Node) -> void:
	var banned := ["pytorch", "torch.", "cuda", "tensorflow", "huggingface", "safetensors", "onnx", ".gguf", "python", "HTTPRequest", "HTTPClient", "WebSocket", "StreamPeerTCP", "OS.execute", "OS.create_process", "OS.shell_open", "get_video_adapter", "RenderingDevice", "nvidia"]
	var seen := 0
	for dir in ["res://src/sim", "res://src/core", "res://src/world", "res://src/ui", "res://src/ui/screens"]:
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".gd"):
				seen += 1
				var code := FileAccess.get_file_as_string(dir + "/" + f)
				for b in banned:
					t.ok(not code.containsn(b), "%s doesn't use %s" % [f, b])
	t.ok(seen > 25, "every file was read")
