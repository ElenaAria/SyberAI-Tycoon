class_name Bot
extends RefCounted
## A simple player that uses only the player's commands. The tests use it to
## show that the game can be won by playing, and lost by doing nothing.

static func hire(w: Dictionary, role: String, level: int) -> bool:
	if w.staff.size() >= int(Infra.office(w).desks) or not w.depts[C.ROLES[role].dept].open:
		return false
	if w.staff.size() >= int(w.infra.desks):
		Infra.buy_desks(w, mini(4, int(Infra.office(w).desks) - int(w.infra.desks)))
	if Staff.post_vacancy(w, role, level) != "":
		return false
	var best := {}
	for c in w.candidates:
		if c.role == role and (best.is_empty() or Staff.main_skill(c) > Staff.main_skill(best)):
			best = c
	return not best.is_empty() and Staff.hire(w, int(best.id), best.ask) == ""

static func week(w: Dictionary) -> void:
	var stage := int(w.co.stage)
	var run := Fin.runway(w)
	var rate := Fin.run_rate(w)
	if w.rnd.active == "":
		var best := ""
		var v := 0.0
		for id in C.TOPICS:
			if Rnd.available(w, id):
				var t: Dictionary = C.TOPICS[id]
				var s: float = (t.get("cap", 0.0) + 1.0 + (5.0 if t.has("size") else 0.0) + t.get("serve", 0.0) * 4.0) / t.cost
				if s > v:
					v = s
					best = id
		if best != "":
			Rnd.research(w, best)
	# models: the largest affordable size, improved as research moves on
	if w.programs.is_empty():
		var top := {}
		for m in w.models:
			if top.is_empty() or m.capability > top.capability:
				top = m
		var size := "small"
		for s in C.SIZES:
			if Rnd.size_open(w, s) and C.SIZES[s].base >= C.SIZES[size].base and Rnd.quote(w, s, "licensed").data < w.fin.cash * 0.2:
				size = s
		if top.is_empty() or w.rnd.done.size() > top.topics.size() + 1 or C.SIZES[size].base > C.SIZES[top.size].base:
			if Infra.storage_used(w) + Infra.STORAGE[size] > w.infra.storage:
				Infra.buy_storage(w, Infra.STORAGE[size] * 2.0)
			var q := Rnd.quote(w, size, "licensed", 0 if top.is_empty() else int(top.id))
			Rnd.start_program(w, "Bot", size, "licensed" if w.fin.cash > q.data * 6.0 else "open", "data", 0 if top.is_empty() else int(top.id))
	for p in w.programs:
		if p.stage != "evaluating":
			var target: float = (p.compute - p.compute_done) / 45.0 + Infra.serving_need(w) * 1.3
			Infra.set_cloud(w, clampf(target - Infra.owned_cu(w) * Infra.uptime(w), 4.0, [20.0, 150.0, 800.0, 5000.0, 30000.0, 90000.0][stage] as float))
	if w.programs.is_empty() or Infra.split(w).shortage > 0.0:
		Infra.set_cloud(w, maxf(w.infra.cloud if not w.programs.is_empty() else 0.0, clampf(Infra.serving_need(w) * 1.4 - Infra.owned_cu(w) * Infra.uptime(w), 4.0, [20.0, 150.0, 800.0, 5000.0, 30000.0, 90000.0][stage] as float)))
	# products
	if not w.models.is_empty():
		var top2 := {}
		for m in w.models:
			if top2.is_empty() or m.capability > top2.capability:
				top2 = m
		for p in Products.live(w):
			if int(p.model) != int(top2.id):
				Products.change_model(w, int(p.id), int(top2.id))
		for x in [["api", "data"], ["code", "coding"], ["chat", "general"], ["chat", "enterprise"], ["media", "image"], ["special", "industry"], ["special", "research"], ["special", "healthcare"], ["special", "robotics"], ["media", "audio"], ["chat", "education"]]:
			if w.products.any(func(p): return p.segment == x[1]) or w.products.any(func(p): return p.stage == "building"):
				continue
			if Products.segment_open(w, x[1]) and top2.capability > C.SEGMENTS[x[1]].tech - 2.0 and w.co.reputation > C.SEGMENTS[x[1]].rep - 5.0:
				if Products.create(w, "P-" + x[1], x[0] if Products.kind_open(w, x[0]) else kind_for(w, x[1]), x[1], int(top2.id), "subscription", Market.worth(x[1]) * 0.9) == "":
					break
	# people: keep a year of runway, put them where the work is
	var plan := ["developer", "marketer", "ml_engineer", "scientist", "product_manager", "seller", "data_engineer", "recruiter", "supporter", "infra_engineer", "training_operator", "accountant", "lawyer", "security_specialist"]
	for k in 3:
		if run < (7.0 if stage < 2 else 9.0) and rate.net < 0.0:
			break
		var pick := ""
		var low := 9.0
		for r in plan:
			var d: String = C.ROLES[r].dept
			if not w.depts[d].open:
				continue
			var weight: float = {"research": 0.5, "ml": 0.55, "software": 0.6, "marketing": 0.55}.get(d, 0.9)
			var have: float = Staff.members(w, d).size() * weight / (1.0 + stage)
			if have < low:
				low = have
				pick = r
		if pick == "" or not hire(w, pick, mini(3, 1 + stage / 2)):
			break
	for d in w.depts.values():
		if d.open:
			Staff.set_budget(w, d.id, Staff.recommended(w, d.id) * (1.0 if run > 5.0 or rate.net > 0.0 else 0.4))
	if w.staff.size() >= int(Infra.office(w).desks) - 1:
		var lv := int(w.infra.office) + 1
		if lv < C.OFFICES.size() and w.fin.cash > C.OFFICES[lv].move * 2.5 + 120000.0:
			Infra.move_office(w, lv)
	for c in w.contracts:
		if c.stage == "offer" and Contracts.active(w).size() < 1 + stage:
			Contracts.bid(w, int(c.id))
	if w.invest.round.is_empty() and w.invest.offers.is_empty() and (run < 14.0 or stage >= 2) and Invest.founder(w) > 0.52:
		Invest.open_round(w)
	if w.invest.offers:
		Invest.accept(w, int(w.invest.offers[0].id))
	if stage >= 2:
		for id in C.REGIONS:
			if not w.infra.regions.has(id) and w.fin.cash > C.REGIONS[id].open * 8.0:
				Infra.open_region(w, id)
				break
	for e in w.events:
		if e.choice != "" and not e.decided:
			Events.decide(w, int(e.id), Events.CHOICES[e.choice][0].id)

static func kind_for(w: Dictionary, seg: String) -> String:
	for k in ["chat", "code", "api", "desk", "special"]:
		if C.PRODUCT_KINDS[k].segments.has(seg) and Products.kind_open(w, k):
			return k
	return "special"

## Somebody new to the game: a small team, one product at the usual price, now and then a
## better version. No contracts, no investors, no loans, and no look at the budgets.
static func casual(w: Dictionary) -> void:
	if w.rnd.active == "":
		for id in C.TOPICS:
			if Rnd.available(w, id):
				Rnd.research(w, id)
				break
	if w.cfg.get("solo", false): # one after the other, as there is work for them
		var plan := ["ml_engineer", "developer", "marketer", "scientist", "ml_engineer"]
		if w.staff.size() <= plan.size() and int(w.day) >= 45 * w.staff.size() - 20:
			hire(w, plan[w.staff.size() - 1], 1)
	elif w.staff.size() < 6:
		hire(w, "ml_engineer", 1)
	Infra.set_cloud(w, 8.0 if w.programs else maxf(4.0, ceilf(Infra.serving_need(w) * 1.2)))
	var top := {}
	for m in w.models:
		if top.is_empty() or m.capability > top.capability:
			top = m
	if Infra.storage_used(w) + 8.0 > Infra.storage(w):
		Infra.buy_storage(w, 20.0)
	if w.data_jobs.is_empty() and w.cfg.get("solo", false): # keeps the data clean, and now and then adds to it
		var best := {}
		for x in Data.usable(w):
			if best.is_empty() or x.tokens > best.tokens:
				best = x
		if best and best.clean < 60.0:
			Data.begin(w, "clean", int(best.id))
		elif best and best.tokens < 25.0:
			Data.begin(w, "expand", int(best.id))
	if w.programs.is_empty() and (top.is_empty() or int(w.day) - int(top.day) > 90):
		var d := Models.design(w, top)
		if top.is_empty():
			d.name = "First"
		elif Models.rel(top.params) < 1.6 or Models.usual_arch(w) != top.arch: # the world moved on: a new generation
			d = Models.design(w)
			d.name = "Gen %d" % int(Era.year)
		Models.begin(w, d)
	if not top.is_empty():
		if w.products.is_empty():
			Products.create(w, "One", Bot.kind_for(w, w.co.focus), w.co.focus, int(top.id), "subscription", Market.worth(w.co.focus))
		for p in Products.live(w):
			if int(p.model) != int(top.id):
				Products.change_model(w, int(p.id), int(top.id))
	for o in w.outages:
		if o.state == "open":
			Hosting.fix(w, int(o.id), "cloud")

## The same player with the whole workshop: own hardware, cared-for datasets,
## designed models, tuning after each big run, and services that stay up.
static func expert(w: Dictionary) -> void:
	var stage := int(w.co.stage)
	var rate := Fin.run_rate(w)
	var spare: float = w.fin.cash - rate.cost * (5.0 if stage < 2 else 3.0)
	for o in w.outages:
		if o.state == "open":
			Hosting.fix(w, int(o.id), "cloud")
	for d in w.deployments:
		if stage >= 1:
			Hosting.set_option(w, int(d.id), "tier", "high")
	# data: buy the best offer for its price, then clean, label and check what is there
	for o in w.data_offers:
		if Data.quality(o) > 68.0 and o.price < spare * 0.06 and o.tokens > Data.most_tokens(w) * 0.25 and Data.usable(w).size() < 8:
			if Data.storage(w) + o.tokens * Ai.TB_PER_BILLION > w.infra.storage * 0.6:
				Infra.buy_storage(w, ceilf(o.tokens * Ai.TB_PER_BILLION * 2.0))
			Data.buy(w, int(o.id))
			break
	for d in Data.usable(w):
		if Data.busy(w, int(d.id)) or d.made == "package":
			continue
		var kind := "rights" if d.licence == "unclear" else ("clean" if d.clean < 78.0 else ("check" if d.accuracy < 76.0 else ("label" if d.labels < 62.0 else "")))
		if kind != "" and Data.quote(w, kind, int(d.id)).money < spare * 0.05:
			if Data.begin(w, kind, int(d.id)) != "":
				break
	# models
	if w.programs.size() <= stage and not w.programs.any(func(p): return p.parent != 0 and p.design.method != "pretrain") and not w.models.is_empty() and spare > 0.0:
		var top := {}
		for m in w.models:
			if not m.retired and (top.is_empty() or m.capability > top.capability):
				top = m
		for method in ["instruct", "special", "sft"]:
			if Models.method_open(w, method) and not Models._since_pretraining(w, top).any(func(x): return x.get("method", "") == method):
				var d := Models.design(w, top)
				d.method = method
				d.focus = _best_market(w)
				d.sets = Models.best_sets(w, d)
				Models.advise(w, d)
				if Models.evaluate(w, d).capability > top.capability + 0.3 and Models.begin(w, d) == "":
					return
	# hardware: cards of your own pay for themselves within a year
	if stage >= 1 and spare > 0.0:
		var best := ""
		for k in C.GPUS:
			if Infra.gpu_open(w, k) == "" and C.GPUS[k].type == "gpu" and (best == "" or C.GPUS[k].cu / Infra.gpu_price(w, k) > C.GPUS[best].cu / Infra.gpu_price(w, best)):
				best = k
		if Infra.cards(w) >= Infra.slots(w) - 8:
			if Infra.build_room(w) != "" and stage >= 2:
				for r in w.infra.regions:
					if spare > 3.0 * Ai.SITES.hall.price:
						if Energy.booked(w, r, true) < Energy.promised(w, r) + 500.0:
							Energy.sign_grid(w, "middle", r)
						Infra.build_site(w, "hall", r)
		var wish: float = maxf(Infra.serving_need(w) * 1.6, w.infra.cloud * 0.9)
		var n: int = mini(Infra.slots(w) - Infra.cards(w), mini(int(spare * 0.25 / Infra.gpu_price(w, best)), ceili((wish - Infra.owned_cu(w)) / C.GPUS[best].cu)))
		if n > 0 and spare > 100000.0:
			var then: Dictionary = w.infra.gpus.duplicate()
			then[best] = int(then.get(best, 0)) + n
			if Energy.trouble_with(w, then):
				Energy.fit_out(w, then)
			Infra.buy_gpus(w, best, n)
		for k in w.infra.gpus:
			if Infra.broken(w, k) > 3:
				Infra.repair(w, k)
		for t in Ai.NETS:
			if Ai.NETS[t].gbps > Ai.NETS[w.infra.net].gbps and Infra.net_cost(w, t) < spare * 0.05:
				Infra.set_net(w, t)
				break

static func _best_market(w: Dictionary) -> String:
	var best: String = w.co.focus
	var most := -1.0
	for p in Products.live(w):
		if p.customers * p.price > most:
			most = p.customers * p.price
			best = p.segment
	return best
