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

## The same player with everything that came later: marketing, tasks, start-ups, tenants,
## a network, chips and the stock exchange.
static func modern(w: Dictionary) -> void:
	var stage := int(w.co.stage)
	var rate := Fin.run_rate(w)
	var spare: float = w.fin.cash - rate.cost * (5.0 if stage < 2 else 3.0)
	var c: Dictionary = Crisis.of(w).open
	if c:
		for k in [0, 1, 2]:
			if Crisis.decide(w, k) == "":
				break
	var live := Products.live(w)
	live.sort_custom(func(a, b): return a.customers * a.price > b.customers * b.price)
	for p in live.slice(0, 1 + stage):
		var noise := Promo.noise(w, p.segment)
		if spare > noise * 6.0 and noise < Products.mrr(w) * 0.12 + 4000.0 and not Promo.of(w).ads.any(func(a): return a.segment == p.segment):
			Promo.start_ad(w, "press" if p.segment in Promo.SERIOUS else "search", p.segment, noise, 4)
	if live and Promo.of(w).show.is_empty():
		for p in live:
			if int(w.day) - int(p.get("shown", -999)) >= Promo.PAUSE:
				var best := "office"
				for v in Promo.VENUES:
					if Promo.why_not(w, int(p.id), v) == "" and Promo.venue_cost(w, v) < spare * 0.05 and w.co.reputation > Promo.VENUES[v].need * 0.8:
						best = v
				var people: Array = w.staff.duplicate()
				people.sort_custom(func(a, b): return Promo.speech(a) > Promo.speech(b))
				if Promo.plan(w, int(p.id), best, "honest", int(people[0].id), 45) == "":
					break
	for j in Tasks.jobs(w):
		if j.kind in ["model", "product", "show"] and Tasks.team(w, j.kind, j.id).size() < 3 and w.staff.size() > 8:
			Tasks.send_best(w, j.kind, j.id, 1)
	for s in Startups.of(w).list:
		if s.bid.is_empty() and s.ask < spare * 0.12:
			Startups.bid(w, int(s.id), s.ask)
			break
	if stage >= 3 and spare > 5e6:
		var ready: Array = w.infra.sites.filter(func(x): return x.ready)
		if ready and not Cloud.of(w).open:
			Cloud.start(w, "Bot Cloud")
		for o in Cloud.of(w).offers.duplicate():
			for x in ready:
				if Cloud.accept(w, int(o.id), int(x.id)) == "":
					break
		for r in w.infra.regions:
			if Net.of(w).pops.get(r, 0) < 1:
				Net.set_pop(w, r, 1)
		Net.set_shield(w, 1)
	if stage >= Chips.STAGE and spare > 6e7:
		var o := Chips.of(w)
		if o.project.is_empty() and (o.made.is_empty() or int(w.day) - int(o.made[-1].day) > 700):
			var d := Chips.blank()
			d.name = "Bot"
			d.area = "large"
			Chips.begin(w, d)
		elif o.project:
			match o.project.state:
				"ready": Chips.tape_out(w)
				"samples":
					if int(o.project.tries) < 2: Chips.respin(w)
					else: Chips.release(w)
		for x in o.made:
			Chips.set_sale(w, x.key, true)
			if int(x.stock) < Chips.demand(w, x) * 2.0 and o.orders.is_empty():
				Chips.order(w, x.key, clampi(int(Chips.demand(w, x) * 3.0), 10, maxi(10, int(spare * 0.1 / Chips.unit_cost(w, x)))))
	if Stock.problem(w) == "":
		Stock.prepare(w)
	elif Stock.of(w).state == "open":
		for ask in ["high", "fair", "low"]:
			if Stock.interest(w, 0.12, ask) > 1.25:
				Stock.list(w, 0.12, ask)
				break
	if not "--old" in OS.get_cmdline_user_args():
		newest(w)

## What came with version 0.12.
static func newest(w: Dictionary) -> void:
	var stage := int(w.co.stage)
	var rate := Fin.run_rate(w)
	var spare: float = w.fin.cash - rate.cost * (5.0 if stage < 2 else 3.0)
	for b in Founder.TREE:
		for p in Founder.TREE[b].perks:
			if Founder.points(w) > 0 and Founder.can_learn(w, p.id) == "":
				Founder.learn(w, p.id)
	if spare > 0.0 and rate.net > 0.0:
		for k in ["learn", "sport", "food", "doctor", "kids"]:
			if not Life.of(w).perks.has(k) and Life.PERKS[k].cost * w.staff.size() < rate.net * 0.03:
				Life.set_perk(w, k, true)
				break
		if Life.party_problem(w, "evening") == "" and Life.party_cost(w, "evening") < spare * 0.01:
			Life.party(w, "evening")
		if Life.of(w).cat.is_empty():
			Life.adopt(w, "Biscuit", 1)
		if int(Life.of(w).home) == 0:
			Life.set_home(w, 2)
	if stage >= 1:
		for topic in Pacts.able(w):
			if Pacts.file_cost(w, topic) < spare * 0.02:
				Pacts.file(w, topic)
		for p in Pacts.of(w).mine:
			if p.use != "sell":
				Pacts.set_use(w, p.topic, "sell")
		for r in w.rivals:
			if r.alive and Pacts.of(w).deals.size() < 3:
				Pacts.ask(w, r.id, "study")
	var best := 0
	for m in w.models:
		if (best == 0 or m.capability > Rnd.model(w, best).capability):
			best = int(m.id)
	if best and int(Arena.of(w).model) == 0 and Arena.fee(w) < spare * 0.02:
		Arena.enter(w, best)
	if stage >= Abroad.STAGE:
		for r in w.infra.regions:
			if Abroad.price(w, r, 0) < spare * 0.05:
				Abroad.found(w, r, 0)
		for b in Abroad.ready(w):
			if rate.net > 0.0:
				Abroad.hire(w, int(b.id), "support", 1)
	if not Nation.of(w).project.is_empty() and Nation.of(w).project.ask <= 0.0:
		Nation.bid(w, 0.92)
	if stage >= Robots.STAGE and best:
		var o := Robots.of(w)
		if o.project.is_empty() and not Robots.open_kinds(w).is_empty() and (o.made.is_empty() or int(w.day) - int(o.made[-1].day) > 700):
			var d := Robots.blank()
			d.name = "Bot %d" % (o.made.size() + 1)
			d.kind = Robots.open_kinds(w)[-1]
			d.model = best
			if Robots.start_cost(w, d) < spare * 0.05:
				Robots.begin(w, d)
		Robots.release(w)
		for r in o.made:
			if o.line == 0 and Robots.line_cost(w) < spare * 0.1:
				Robots.grow(w)
			Robots.set_make(w, int(r.id), int(minf(Robots.demand(w, r), spare * 0.03 / maxf(1.0, Robots.cost_of(w, r)))))
	if Race.opened(w) and int(Race.of(w).on) == 0 and Race.of(w).end == "" and Race.need(w) < spare * 0.05:
		if Race.join(w) == "":
			Race.set_care(w, 0.5)
	if int(Race.of(w).ready) > 0 and Race.of(w).end == "" and Race.understood(w) > 0.9:
		Race.let_out(w, "share")
	if not "--no13" in OS.get_cmdline_user_args():
		_thirteen(w, spare)
	if not "--no14" in OS.get_cmdline_user_args():
		_fourteen(w, spare)
	if not "--no15" in OS.get_cmdline_user_args():
		_fifteen(w, spare)

## What came with version 0.13.
static func _thirteen(w: Dictionary, spare: float) -> void:
	for a in Alumni.all(w).duplicate():
		if a.wants:
			Alumni.ask_back(w, int(a.id))
		elif a.firm.get("state", "") == "young" and Alumni.stake_cost(a) < spare * 0.01:
			Alumni.invest(w, int(a.id))
		else:
			Alumni.call_up(w, int(a.id))
	for p in Social.of(w).posts:
		if Social.open(w, p):
			var best := "kind"
			for k in Social.ANSWERS:
				if Social.KINDS[p.kind].fit[k] > Social.KINDS[p.kind].fit[best]: best = k
			Social.answer(w, int(p.id), best)
	Social.send(w, "cat" if Life.of(w).cat else "photo")
	if int(w.co.stage) >= 1 and spare > 0.0:
		for k in ["keys", "trap", "copies", "lessons"]:
			Guard.set_on(w, k, true)
	var m: Dictionary = Guard.of(w).mole
	if m and m.known:
		for x in m.list:
			var e := Staff.find(w, int(x.id))
			x.out = e.is_empty() or m.clues.any(func(c): return not Guard.fits(w, e, c))
		var left: Array = m.list.filter(func(x): return not x.out)
		if left.size() == 1:
			Guard.accuse(w, int(left[0].id))
		elif m.search.is_empty():
			Guard.search(w, "doors")
	if int(w.co.stage) >= 1 and Style.of(w.campus).wall == "blocks" and spare > 3e5:
		var c: Dictionary = w.campus.duplicate(true)
		Style.set_part(c, "wall", "brick")
		Style.set_part(c, "sign", "board")
		Style.set_part(c, "roof", "white")
		Campus.build(w, c)

## What came with version 0.14.
static func _fourteen(w: Dictionary, spare: float) -> void:
	for d in ["support", "software", "data", "legal"]:
		if w.depts[d].open and w.depts[d].eff < 0.8:
			var m := Crew.best(w, d)
			var room: int = Crew.seats(w) - Crew.copies(w) + int(Crew.find(w, d).get("n", 0))
			if m and room > 0 and Infra.split(w).shortage <= 0.0:
				Crew.assign(w, d, int(m.id), mini(room, 6))
	if w.crew.teams and not w.crew.word:
		Crew.promise(w, true)
	for m in w.models: # what is too old to sell still makes friends
		if not m.retired and m.capability < Rnd.best_capability(w) - 4.0 and Commons.worth(w, m) > 0.35 and Commons.why_not(w, int(m.id)) == "":
			Commons.give(w, int(m.id), "people")
			break
	if int(w.co.stage) >= 1 and spare > 4e5:
		if not w.fund.open: Fund.found(w, w.co.name + " Foundation")
		var few := "forest"
		for k in Fund.WORKS:
			if Fund.count(w, k) < Fund.count(w, few): few = k
		Fund.set_aim(w, few)
		Fund.set_gift(w, spare * 0.008)
	if w.staff.size() > 20 and spare > 1e5:
		Ways.set_bus(w, 2 if int(w.co.stage) >= 2 and spare > 2e6 else 1)
	if spare > 3e7 * w.cfg.costs:
		Ways.ask_metro(w)
	if spare > 2e6:
		Ways.set_drones(w, true)

## What came with version 0.15.
static func _fifteen(w: Dictionary, spare: float) -> void:
	if not w.persona.on and w.models and spare > 5e4:
		var best := "warm"
		for k in Persona.TEMPERS:
			if Products.live(w).reduce(func(a, p): return a + Persona.TEMPERS[k].likes.get(p.segment, 0.0), 0.0) > Products.live(w).reduce(func(a, p): return a + Persona.TEMPERS[best].likes.get(p.segment, 0.0), 0.0): best = k
		Persona.adopt(w, {"name": "Sybi", "shape": "cat", "eyes": "big", "mouth": "smile", "extra": "antenna", "color": "8d79d6", "light": "eaf4ff", "temper": best, "pitch": 0.5})
	if w.persona.on and not w.persona.sells:
		Persona.sell_toys(w)
	for p in Products.live(w):
		if not p.has("look") and spare > 1e5:
			Facade.use(w, int(p.id), Facade.proposal(w, p).merged({"a": "2a2f3a", "b": "ffffff"}, true))
	if int(w.co.stage) >= 1 and spare > 3e5:
		for r in w.rivals:
			if Visits.why_not(w, r.id) == "":
				Visits.begin(w, r.id)
				for k in ["hall", "lab", "desks"]: Visits.look(w, k)
				Visits.leave(w)
				break
	for k in range(Abode.HOMES.size() - 1, int(w.abode.size), -1):
		if Abode.move(w, k) == "": break
	Abode.invite(w, "team")
	if spare > 1e6:
		Abode.bonus(w, minf(Abode.most_bonus(w), Staff.payroll(w) * 0.2))
	if Daughters.most(w) > w.daughters.list.size() and Daughters.capital(w, 0) < spare * 0.06:
		var open := Daughters.open_kinds(w)
		var kind: String = open[int(w.day) % open.size()]
		Daughters.found(w, kind, Daughters.NAMES[kind][0], 0, 0)
	for d in w.daughters.list:
		if d.ask: Daughters.answer(w, int(d.id), d.ask.cost < spare * 0.04)
		if int(d.red) > 1: Daughters.help(w, int(d.id), d.cost * 4.0)
		if d.history.size() > 40: Daughters.set_goal(w, int(d.id), "earn")
	if int(w.co.stage) >= 2 and spare > 2e6:
		for k in ["steel", "wall"]:
			if (Nature.steel_cost(w) if k == "steel" else Nature.wall_cost(w)) < spare * 0.05: Nature.improve(w, k)
		Nature.insure(w, true)
		Nature.drill(w)
	if w.nature.warn: Nature.decide(w, "bags")
	if w.gazette.issues and w.gazette.issues[0].answer == "": Gazette.answer(w, "explain")
	for o in w.outages:
		if o.state == "open" and w.founder.energy > 60.0: Cables.mend_service(w, int(o.id))
