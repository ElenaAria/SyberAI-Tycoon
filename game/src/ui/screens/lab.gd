class_name Lab
extends RefCounted
## Research lab, hardware and dataset studio.

# ---------- research ----------

## What a topic changes, in words.
static func effects(id: String) -> Array:
	var t: Dictionary = C.TOPICS[id]
	var out := []
	var say := func(text: String, vars := {}): out.append(T.t(text, vars))
	if t.has("opens") and Era.year >= t.get("opens_from", 0.0): say.call("Opens: {what}", {"what": "=" + t.opens})
	if t.has("size"): say.call("Opens a larger class of models: {what}", {"what": "=" + C.SIZES[t.size].name})
	if t.has("cap"): say.call("Every later model: capability +{n}", {"n": T.dec(t.cap)})
	if t.has("train"): say.call("Training takes {n} less computing", {"n": T.pct(t.train)})
	if t.has("serve"): say.call("Each card serves {n} more customers", {"n": T.pct(t.serve)})
	if t.has("data"): say.call("Good data is worth {n} more", {"n": T.pct(t.data)})
	if t.has("label"): say.call("Data work gets {n} faster", {"n": T.pct(t.label)})
	if t.has("eval"): say.call("Evaluation takes {n} less time and is more exact", {"n": T.pct(t.eval)})
	if t.has("scale"): say.call("Servers lose {n} less time waiting for each other", {"n": T.pct(t.scale)})
	if t.has("small"): say.call("Models up to 7 billion parameters: capability +{n}", {"n": T.dec(t.small)})
	if t.has("ux"): say.call("Products: usability +{n}", {"n": T.dec(t.ux, 0)})
	if t.has("abroad"): say.call("Regions without an office: {n} more customers", {"n": T.pct(t.abroad)})
	if t.has("media"): say.call("Image and audio products: quality +{n}", {"n": T.dec(t.media, 0)})
	if t.has("robot"): say.call("Robotics products: quality +{n}", {"n": T.dec(t.robot, 0)})
	if t.has("health"): say.call("Healthcare products: quality +{n}", {"n": T.dec(t.health, 0)})
	if t.has("risk"): say.call("{n} fewer incidents", {"n": T.pct(t.risk)})
	if t.has("cooling"): say.call("Cooling needs {n} less electricity", {"n": T.pct(t.cooling / (1.0 + t.cooling))})
	if t.has("outside_air"): say.call("On cold days, cooling is almost free")
	if t.has("saving"): say.call("All machines need {n} less electricity", {"n": T.pct(t.saving)})
	if t.has("solar"): say.call("Panels give {n} more", {"n": T.pct(t.solar)})
	if t.has("battery"): say.call("Batteries lose less")
	if t.has("trade"): say.call("Batteries earn money, and electricity sells for more")
	if t.has("reuse"): say.call("Warmth from the server rooms is sold")
	if t.has("rp"): say.call("All research: {n} faster", {"n": T.pct(t.rp)})
	return out

static func research(app: App, w: Dictionary) -> Control:
	var pace := Rnd.points_per_day(w, true)
	var now := []
	if w.rnd.active != "":
		var t: Dictionary = C.TOPICS[w.rnd.active]
		var done: float = w.rnd.progress.get(w.rnd.active, 0.0)
		now = [Ui.strong(t.name, {}, 17), Ui.soft(t.text), Ui.meter("Progress", T.t("{n} days left", {"n": ceili((Rnd.cost(w.rnd.active) - done) / maxf(0.01, pace))}), done / Rnd.cost(w.rnd.active), Ui.SERIES[6])]
	else:
		now = [Ui.soft("The team is free. Choose a topic below.")]
	if w.rnd.queue:
		now.append(Ui.strong("Then"))
		for id in w.rnd.queue:
			now.append(Ui.row([Ui.grow(Ui.text(C.TOPICS[id].name)), Ui.button("Remove", func(): Game.act(Rnd.unqueue(w, id)))]))
	var leads := {0: "Nobody"}
	for e in Staff.members(w, "research"):
		leads[int(e.id)] = "%s (%d)" % [e.name, roundi(e.skills.get("research", 0.0))]
	var need := Rnd.compute_need(w)
	var got: float = Infra.split(w).research
	var team := [
		Ui.row([Ui.field("Lead", Ui.pick(leads, int(w.rnd.lead) if leads.has(int(w.rnd.lead)) else 0, func(k): Game.act(Rnd.set_lead(w, k)))), Ui.field("Money for experiments", Ui.pick(Screens.names(Rnd.FUNDING), w.rnd.funding, func(k): Game.act(Rnd.set_funding(w, k))))], 14),
		Ui.soft(Rnd.FUNDING[w.rnd.funding].text, {}, 13),
		Ui.meter("Computing for experiments", T.t("{a} of {b} units", {"a": T.dec(got), "b": T.dec(need)}) if need > 0.0 else T.t("none needed"), got / need if need > 0.0 else 0.0, Ui.SERIES[0]),
		Ui.soft("{n} researchers, average skill {skill}. Laboratories add {lab}.", {"n": int(w.depts.research.count), "skill": roundi(Staff.avg_skill(w, "research")), "lab": T.pct(C.LAB.rp * int(w.infra.labs))}),
		Ui.button("The research team", func(): app.go("dept", "research"), "link")]
	var chosen: String = app.ui_state.get("topic", "")
	if chosen == "" or not C.TOPICS.has(chosen):
		chosen = w.rnd.active
		for id in TopicTree.PLACES:
			if chosen == "" and Rnd.available(w, id):
				chosen = id
		if chosen == "":
			chosen = "nets"
	var trees := Ui.col([TopicTree.show_topics(w, chosen, func(id): app.ui_state.topic = id; app.redraw())], 10)
	if C.TOPICS.keys().any(func(id): return C.TOPICS[id].get("past", false) and not Era.known(C.TOPICS[id])):
		trees.add_child(Ui.strong("Methods of the early years"))
		trees.add_child(TopicTree.show_topics(w, chosen, func(id): app.ui_state.topic = id; app.redraw(), "past"))
	trees.add_child(Ui.strong("Machines, energy and training"))
	trees.add_child(TopicTree.show_topics(w, chosen, func(id): app.ui_state.topic = id; app.redraw(), "ops"))
	return Ui.col([Screens.head("Research lab", "Finished topics improve every later model and open new ways to build them. {done} of {all} are done.", [], {"done": w.rnd.done.size(), "all": Rnd.count(w)}),
		Ui.figures([["Research points a day", T.dec(pace, 1), T.t("{n} researchers", {"n": int(w.depts.research.count)}) if int(w.depts.research.count) > 0 or Staff.founder(w).is_empty() else T.t("only the founder")], ["Experiments a month", T.money(Rnd.lab_month(w)), T.t("besides salaries")], ["Spent so far", T.money(w.rnd.spent), ""], ["Technology level", T.dec(Rivals.player_technology(w)), T.t("best rival {n}", {"n": T.dec(Rivals.technology(Market.best_rival_capability(w)))})]]),
		Screens.two(Ui.section("Current topic", now), Ui.section("Team", team), 1.1),
		Ui.section("Research tree", [trees, Ui.rule(), _topic(app, w, chosen, pace)])], 16)

static func _topic(app: App, w: Dictionary, id: String, pace: float) -> Control:
	var t: Dictionary = C.TOPICS[id]
	var left: float = Rnd.cost(id) - w.rnd.progress.get(id, 0.0)
	var acts := []
	if w.rnd.done.has(id):
		acts = [Ui.chip("Done", Ui.GOOD), Ui.soft("Finished on {date}", {"date": T.day(int(w.rnd.done_days.get(id, 0)))}, 13)]
	elif w.rnd.active == id:
		acts = [Ui.chip("In progress", Ui.SERIES[6])]
	else:
		var miss: Array = Rnd.missing(w, id).map(func(n): return T.t(C.TOPICS[n].name))
		if Rnd.available(w, id):
			acts.append(Ui.button("Research now", func(): Game.act(Rnd.research(w, id)), "main"))
		if w.rnd.queue.has(id):
			acts.append(Ui.chip("Planned", Ui.SOFT))
		else:
			acts.append(Ui.button("Plan", func(): Game.act(Rnd.enqueue(w, id), "The topic is planned.")))
		if not Rnd.in_time(id):
			acts.append(Ui.soft("Nobody works on this before {year}.", {"year": floori(t.year - Era.AHEAD)}, 13))
		elif miss:
			acts.append(Ui.soft("Needs: {list}", {"list": ", ".join(miss)}, 13))
		elif int(t.stage) > int(w.co.stage):
			acts.append(Ui.soft("Opens at the stage {stage}", {"stage": "=" + C.STAGES[int(t.stage)].name}, 13))
	if Rnd.ahead(id) > 0.0 and Rnd.in_time(id) and not w.rnd.done.has(id):
		acts.append(Ui.chip("Ahead of its time: more work, more fame", Ui.AMBER))
	var what := Ui.col(effects(id).map(func(s): return Ui.para("• " + s, {}, 14)), 2)
	return Ui.row([Ui.grow(Ui.col([Ui.title(t.name), Ui.soft(t.text), Ui.row(acts, 10)], 8), 1.2), Ui.grow(Ui.col([Ui.strong("What it changes"), what], 4)),
		Ui.grow(Ui.col([Ui.strong("What it takes"), Ui.text("{n} research points", {"n": T.num(Rnd.cost(id))}, 14), Ui.text("{n} days at today's pace", {"n": ceili(left / maxf(0.01, pace))} if not w.rnd.done.has(id) else {"n": 0}, 14), Ui.text("{n} for experiments", {"n": T.money(Rnd.cost(id) * Rnd.POINT_COST * Rnd.FUNDING[w.rnd.funding].cost)}, 14)], 4), 0.8)], 22)

# ---------- hardware ----------

static func hardware(app: App, w: Dictionary) -> Control:
	var i: Dictionary = w.infra
	var s := Infra.split(w)
	var broken := 0
	for k in i.gpus:
		broken += Infra.broken(w, k)
	var page := Ui.col([Screens.head("Hardware", "Cards need servers, servers need racks, and a cluster needs a fast network. Everything here is fictional: the game never uses your own computer's hardware.", [Ui.button("Trade cards in", func(): trade(app, w))]),
		Ui.figures([["Computing", T.t("{n} units", {"n": T.dec(s.capacity, 0 if s.capacity > 100.0 else 1)}), T.t("own cards {n} usable", {"n": T.pct(Infra.uptime(w))})], ["Hosting", T.dec(s.serving, 1), T.t("short by {n}", {"n": T.pct(s.shortage)}) if s.shortage > 0.005 else T.t("fully served")], ["Free for training", T.dec(s.training, 1), T.t("experiments use {n}", {"n": T.dec(s.research, 1)})],
			["Cards", "%s / %s" % [T.num(Infra.cards(w)), T.num(Infra.slots(w))], T.t("{n} broken", {"n": broken}) if broken else T.t("all working")], ["Graphics memory", T.gb(Infra.vram(w)), T.t("in own cards")], ["Monthly cost", T.money(Infra.cloud_month(w) + Infra.power_month(w)), T.t("cloud, energy, upkeep")]]),
		Ui.panel([RackView.show_world(w), RackView.legend(w)], 14, 8)], 16)
	var rows := []
	for c in Infra.clusters(w):
		rows.append([Ui.strong(c.name), T.num(c.cards) if c.cards else "–", T.t("{n} units", {"n": T.dec(c.cu, 1)}), T.gb(c.vram), Ui.meter("", T.pct(c.use), c.use, Ui.score_color(c.use * 80.0)) if c.train > 0.0 else Ui.soft("hosting only", {}, 13), T.dec(s.left.get(c.id, 0.0), 1)])
	page.add_child(Ui.section("Clusters", [Ui.table([["Cluster", 1.5], ["Cards", 0.6, true], ["Computing", 0.9, true], ["Memory", 0.9, true], ["Speed in training", 1.2], ["Free now", 0.7, true]], rows, "No computing at all: rent some, or buy cards."), Ui.soft("Speed shows how much of a card's time a training run can use. A faster network, enough server memory and fast storage raise it.", {}, 13)]))
	page.add_child(Ui.section("Card market", [_cards(app, w), Ui.soft("The price of a purchase includes the servers, racks and memory the new cards need. Energy and upkeep are for a month. Slots come with the office, GPU rooms and data centres.", {}, 13)]))
	page.add_child(Screens.two(Ui.section("Running the machines", _running(app, w)), Ui.section("Rented computing", _rented(w))))
	page.add_child(Ui.section("Servers and network", _servers(w)))
	page.add_child(Ui.section("GPU rooms and data centres", _sites(app, w)))
	return page

static func _cards(app: App, w: Dictionary) -> Control:
	var rows := []
	var kinds := C.GPUS.keys()
	kinds.sort_custom(func(a, b): return C.GPUS[a].cu < C.GPUS[b].cu)
	for k in kinds:
		var g: Dictionary = C.GPUS[k]
		var have := int(w.infra.gpus.get(k, 0))
		if have == 0 and (not Era.open(g) or Era.start < Era.LAST and int(g.stage) > int(w.co.stage) + 1):
			continue # not made yet, or no more
		var bad := Infra.broken(w, k)
		var locked := Infra.gpu_open(w, k)
		var use := ""
		if g.train != 1.0 or g.serve != 1.0:
			use = T.t("training × {a}, hosting × {b}", {"a": T._point(String.num(g.train, 2)), "b": T._point(String.num(g.serve, 2))}) + ", "
		var buy := Ui.row([], 6)
		for n in [1, 8, 48]:
			var b := Ui.button("Buy {n}", func(): Game.act(Infra.buy_gpus(w, k, n), "The cards are in their racks."), "", {"n": n})
			if locked == "":
				var then: Dictionary = w.infra.gpus.duplicate()
				then[k] = int(then.get(k, 0)) + n
				if Infra.cards(w) + n <= Infra.slots(w) and Energy.trouble_with(w, then): # the rooms come first
					var fix := Ui.button("Buy {n}", func(): Volt.prepare(app, w, then, func(): Game.act(Infra.buy_gpus(w, k, n), "The cards are in their racks.")), "", {"n": n})
					fix.tooltip_text = T.t("Needs more cooling or a stronger power line first.")
					fix.add_theme_color_override("font_color", Ui.AMBER)
					buy.add_child(fix)
					continue
			b.tooltip_text = T.t("{cards} for the cards, {rest} for servers, racks and memory", {"cards": T.money(Infra.gpu_price(w, k) * n), "rest": T.money(Infra.kit(w, k, n).cost)})
			buy.add_child(Ui.disabled(b, locked))
		if bad > 0:
			buy.add_child(Ui.button("Repair {n} ({cost})", func(): Game.act(Infra.repair(w, k), "The cards work again."), "", {"n": bad, "cost": T.money(Infra.repair_cost(w, k))}))
		elif have > 0:
			buy.add_child(Ui.button("Sell {n}", func(): Game.act(Infra.sell_gpus(w, k, mini(8, have)), "Sold."), "", {"n": mini(8, have)}))
		rows.append([Ui.col([Ui.strong(g.name), Ui.soft("{use}{gb}, {bw} GB/s, {watts} W, {ok} reliable", {"use": use, "gb": T.gb(Infra.card_gb(k)), "bw": T.num(g.bw) if g.bw >= 1.0 else T.dec(g.bw), "watts": T.num(g.watts), "ok": T.pct(1.0 - g.fail, 1)}, 13)], 0),
			T.t("{n} units", {"n": T.dec(Infra.card_cu(k), 0 if Era.chips == 1.0 else 1)}), T.money(Infra.gpu_price(w, k)), T.money(Energy.card_kw(w, k) * Energy.HOURS * Energy.price(w, 0) * 1.35), T.money(g.upkeep), str(have) if locked == "" or have else T.t("locked"), buy])
	return Ui.table([["Card", 2.3], ["Computing", 0.7, true], ["Price", 0.7, true], ["Energy", 0.6, true], ["Upkeep", 0.6, true], ["Owned", 0.55, true], ["", 2.3]], rows)

static func trade(app: App, w: Dictionary) -> void:
	var f: Dictionary = app.draft("trade", {"from": "", "to": "", "n": 1.0})
	app.dialog("Trade cards in", func(a: App, b: VBoxContainer):
		var from := {}
		var to := {}
		for k in C.GPUS:
			if int(w.infra.gpus.get(k, 0)) > 0:
				from[k] = "%s (%d)" % [T.t(C.GPUS[k].name), int(w.infra.gpus[k])]
			if Infra.gpu_open(w, k) == "":
				to[k] = "%s, %s" % [T.t(C.GPUS[k].name), T.money(Infra.gpu_price(w, k))]
		if from.is_empty():
			b.add_child(Ui.para("The company owns no cards yet."))
			return
		if not from.has(f.from):
			f.from = from.keys()[0]
		if not to.has(f.to):
			f.to = to.keys()[-1]
		var most := int(w.infra.gpus[f.from])
		f.n = clampf(f.n, 1, most)
		b.add_child(Ui.row([Ui.field("Old cards", Ui.pick(from, f.from, func(k): f.from = k; a.redraw_dialog())), Ui.field("New cards", Ui.pick(to, f.to, func(k): f.to = k; a.redraw_dialog()))], 14))
		b.add_child(Ui.field("How many", Ui.number(f.n, 1, most, 1, func(v): f.n = v; a.redraw_dialog())))
		b.add_child(Ui.soft("The old cards bring about 60% of what they are still worth. The computing changes from {a} to {b} units.", {"a": T.dec(Infra.card_cu(f.from) * f.n, 0), "b": T.dec(Infra.card_cu(f.to) * f.n, 0)}))
		b.add_child(Ui.button("Trade them in", func():
			var swap := func():
				if Game.act(Infra.upgrade_gpus(w, f.from, f.to, int(f.n)), "The new cards are in their racks."):
					a.forget("trade")
					a.close_dialog()
			Volt.prepare(a, w, Infra.traded(w, f.from, f.to, int(f.n)), swap), "main")))

## How hard the cards work, who looks after them, and what they do when nobody needs them.
static func _running(app: App, w: Dictionary) -> Array:
	var i: Dictionary = w.infra
	var s := Energy.state(w)
	var mode: String = i.get("mode", "normal")
	var care: String = i.get("care", "none")
	var services := {}
	for k in Infra.CARE:
		if int(Infra.CARE[k].stage) <= int(w.co.stage):
			services[k] = Infra.CARE[k].name
	return [Ui.row([Ui.grow(Ui.meter("Hottest server room", T.degrees(s.temp), clampf((s.temp - 15.0) / 30.0, 0.0, 1.0), Volt.warmth(s.temp))), Ui.button("Energy", func(): app.go("energy"), "link")], 12),
		Ui.field("How hard your cards work", Ui.pick(Screens.names(Energy.MODES), mode, func(k): Game.act(Energy.set_mode(w, k))), Energy.MODES[mode].text),
		Ui.field("Service contract", Ui.pick(services, care, func(k): Game.act(Infra.set_care(w, k))), T.t(Infra.CARE[care].text) + ("" if care == "none" else " " + T.t("{n} a month.", {"n": T.money(Infra.care_month(w))}))),
		Ui.disabled(Ui.check("Rent out computing that nobody needs", i.get("rent_out", false), func(on): Game.act(Infra.rent_out(w, on))), "That opens at a later company stage." if int(w.co.stage) < 1 else ""),
		Ui.soft("{n} units are free now. Strangers would pay {cost} a month for them.", {"n": T.dec(Infra.idle_cu(w), 1), "cost": T.money(Infra.idle_cu(w) * Infra.cu_price(w) * 0.16)}, 13)]

static func _servers(w: Dictionary) -> Array:
	var i: Dictionary = w.infra
	var out := []
	for k in Ai.SERVERS:
		var s: Dictionary = Ai.SERVERS[k]
		if not Era.open(s):
			continue
		var locked := "Your company isn't at the stage for that hardware yet." if int(s.stage) > int(w.co.stage) else ""
		out.append(Ui.row([Ui.col([Ui.strong("{name}: {n}", {"name": "=" + s.name, "n": int(i.servers.get(k, 0))}, 14), Ui.soft("{bays} bays, up to {gb} of memory, {cost} a month", {"bays": int(s.bays), "gb": T.gb(s.ram_max), "cost": T.money(s.upkeep)}, 13)], 0),
			Ui.disabled(Ui.button("Buy ({cost})", func(): Game.act(Infra.buy_servers(w, k, 1), "The server is in its rack."), "", {"cost": T.money(s.price + Ai.NETS[i.net].price)}), locked)]))
	out.append(Ui.rule())
	out.append(Ui.meter("Bays used", "%d / %d" % [Infra.cards(w), Infra.bays(w)], Infra.cards(w) / maxf(1.0, Infra.bays(w)), Ui.SERIES[0]))
	out.append(Ui.meter("Rack space used", "%d / %d" % [Infra.units(w), int(i.racks) * int(Ai.RACK.units)], Infra.units(w) / maxf(1.0, int(i.racks) * Ai.RACK.units), Ui.SERIES[0]))
	var need := maxf(64.0, Infra.ram_need(w))
	out.append(Ui.meter("Server memory", T.t("{a} of {b} needed", {"a": T.gb(i.ram), "b": T.gb(need)}), i.ram / need, Ui.GOOD if i.ram >= need * 0.99 else Ui.AMBER))
	var more := maxf(64.0, ceilf(i.ram * 0.25))
	out.append(Ui.flow([Ui.button("Add a rack ({cost})", func(): Game.act(Infra.buy_racks(w, 1), "The rack is up."), "", {"cost": T.money(Ai.RACK.price)}), Ui.button("Add {n} of memory ({cost})", func(): Game.act(Infra.buy_ram(w, more), "The memory is in."), "", {"n": T.gb(more), "cost": T.money(more * Ai.RAM_GB_PRICE)})], 8))
	out.append(Ui.rule())
	out.append(Ui.strong("Network: {name}", {"name": "=" + Ai.NETS[i.net].name}, 14))
	for k in Ai.NETS:
		if Ai.NETS[k].gbps > Ai.NETS[i.net].gbps and Era.open(Ai.NETS[k]):
			out.append(Ui.row([Ui.grow(Ui.soft("{name}, {n} Gb/s", {"name": "=" + Ai.NETS[k].name, "n": T.num(Ai.NETS[k].gbps)}, 14)), Ui.disabled(Ui.button("Upgrade ({cost})", func(): Game.act(Infra.set_net(w, k), "The network is faster now."), "", {"cost": T.money(Infra.net_cost(w, k))}), "Your company isn't at the stage for that hardware yet." if int(Ai.NETS[k].stage) > int(w.co.stage) else "")]))
	out.append(Ui.rule())
	var disks := maxf(20.0, i.storage * 0.5)
	var quick := maxf(4.0, ceilf(maxf(Data.storage(w) * 0.5, i.flash * 0.5)))
	out.append(Ui.meter("Storage", "%s / %s" % [T.tb(Infra.storage_used(w), 1), T.tb(Infra.storage(w))], Infra.storage_used(w) / maxf(1.0, Infra.storage(w)), Ui.SERIES[0]))
	out.append(Ui.soft("Fast storage: {n}. It should hold the data of the largest training run.", {"n": T.tb(i.flash)}, 13))
	out.append(Ui.flow([Ui.button("Add {n} ({cost})", func(): Game.act(Infra.buy_storage(w, disks), "More storage."), "", {"n": T.tb(disks), "cost": T.money(disks * C.STORAGE_TB_PRICE)}), Ui.button("Add {n} of fast storage ({cost})", func(): Game.act(Infra.buy_flash(w, quick), "More storage."), "", {"n": T.tb(quick), "cost": T.money(quick * Ai.FLASH_TB_PRICE)})], 8))
	return out

static func _rented(w: Dictionary) -> Array:
	var i: Dictionary = w.infra
	var unit := Infra.cu_price(w)
	var out := [Ui.field("Units rented from the cloud" if Era.year >= 2006.0 else "Units rented from a computing centre", Ui.number(i.cloud, 0, 1e6, maxf(1.0, snappedf(i.cloud * 0.1, 1.0)), func(v): Game.act(Infra.set_cloud(w, v))), T.t("One unit costs {n} a month. You can change this every day.", {"n": T.money(unit)}) + ("" if Era.chips == 1.0 else " " + T.t("A unit is what a good card of today computes, so older cards count for less every year."))),
		Ui.field("Leftover computing", Ui.number(i.spot, 0, 1e6, maxf(1.0, snappedf(i.spot * 0.1, 1.0)), func(v): Game.act(Infra.set_spot(w, v))), T.t("Only for training, {n} a unit. The provider sometimes takes it back for a week.", {"n": T.money(unit * Ai.SPOT_RATE)}))]
	if int(w.day) < int(i.spot_out) and i.spot > 0.0:
		out.append(Ui.chip("Taken back until {date}", Ui.BAD, {"date": T.day(int(i.spot_out))}))
	out.append(Ui.rule())
	out.append(Ui.strong("Agreements for a year", {}, 14))
	for r in i.reserved:
		out.append(Ui.soft("{n} units for {cost} a month, until {date}", {"n": T.num(r.cu), "cost": T.money(r.cu * r.rate), "date": T.day(int(r.until))}))
	var n := maxf(5.0, snappedf(i.cloud * 0.5, 5.0))
	out.append(Ui.button("Reserve {n} units ({cost} a month)", func(): Game.act(Infra.reserve_cloud(w, n), "The agreement is signed."), "", {"n": T.num(n), "cost": T.money(n * unit * Ai.RESERVED.rate)}))
	out.append(Ui.soft("A third cheaper, but you pay for the whole year.", {}, 13))
	out.append(Ui.rule())
	out.append(Ui.field("When computing is short, serve first", Ui.pick({"serving": "Customers", "training": "Model training (customers get half)"}, i["first"], func(k): i["first"] = k; Game.act(""))))
	return out

static func _sites(app: App, w: Dictionary) -> Array:
	var i: Dictionary = w.infra
	var o := Infra.office(w)
	var out := [Ui.row([Ui.grow(Ui.text("GPU rooms in the office: {a} of {b}, {n} cards each", {"a": int(i.rooms), "b": int(o.rooms), "n": int(C.GPU_ROOM.slots)})), Ui.button("Build a room ({cost})", func(): Game.act(Infra.build_room(w), "The room is ready."), "", {"cost": T.money(C.GPU_ROOM.price)})])]
	var rows := []
	for x in i.sites:
		var s: Dictionary = Ai.SITES[x.kind]
		rows.append([Ui.strong(s.name), C.REGIONS[x.region].name, T.t("{n} cards", {"n": T.num(Centre.slots(x) if x.ready else int(s.slots))}), T.money(Centre.monthly(x) * w.cfg.costs), Ui.button("Go there", func(): app.visit(int(x.id))) if x.ready else Ui.meter("", T.t("{n} days left", {"n": int(x.due) - int(w.day)}), 1.0 - (int(x.due) - int(w.day)) / float(s.days), Ui.AMBER)])
	if rows:
		out.append(Ui.table([["Building", 1.3], ["Region", 1.3], ["Room for", 0.9, true], ["Monthly cost", 0.9, true], ["", 1.2]], rows))
	var places := {}
	for r in i.regions:
		places[r] = C.REGIONS[r].name
	var f: Dictionary = app.ui_state.get_or_add("site", {"region": w.co.region})
	out.append(Ui.rule())
	var pick := Ui.pick(places, f.region, func(k): f.region = k; app.redraw())
	pick.custom_minimum_size.x = 190
	out.append(Ui.row([Ui.strong("Build in", {}, 14), pick, Ui.grow(Ui.soft("Energy there costs {n} of the usual price.", {"n": T.pct(C.REGIONS[f.region].energy)}, 13), 2.0)]))
	for k in Ai.SITES:
		var s: Dictionary = Ai.SITES[k]
		if s.has("climate"):
			if not s.regions.has(f.region) or not Era.open(s):
				continue
			out.append(_special(app, w, k, s, f.region))
			continue
		out.append(Ui.row([Ui.col([Ui.strong(s.name, {}, 14), Ui.soft("{n} cards, ready in {days} days, {month} a month. The grid operator has to agree to {kw} kW. {steady} fewer failures.", {"n": T.num(s.slots), "days": int(s.days), "month": T.money(s.month), "kw": T.num(s.kw), "steady": T.pct(s.steady)}, 13) if int(s.slots) > 0 else Ui.soft("{text} Ready in {days} days, {month} a month. The grid operator has to agree to {kw} kW.", {"text": "=" + s.text, "days": int(s.days), "month": T.money(s.month), "kw": T.num(s.kw)}, 13)], 0),
			Ui.disabled(Ui.button("Build ({cost})", func(): Game.act(Infra.build_site(w, k, f.region), "The building work has started."), "", {"cost": T.money(s.price * w.cfg.costs)}), "Your company isn't at the stage for that building yet." if int(s.stage) > int(w.co.stage) else "") if int(s.stage) > int(w.co.stage) or Energy.booked(w, f.region, true) >= Energy.promised(w, f.region) + s.kw else Ui.button("Agreement first", func(): Volt.agree(app, w, f.region, s.kw))]))
	return out

## A place where nobody else builds.
static func _special(app: App, w: Dictionary, k: String, s: Dictionary, region: String) -> Control:
	var c: Dictionary = Energy.CLIMATE[s.climate]
	var early: bool = int(s.stage) > int(w.co.stage)
	var facts := Ui.flow([Ui.chip("{n} on average", Ui.SERIES[1], {"n": T.degrees(c.mean)}), Ui.chip("{n} hours of sun", Ui.AMBER, {"n": T.dec(c.sun)}), Ui.chip("Repairs {n} as fast", Ui.SOFT, {"n": T.pct(s.reach)}), Ui.chip("Machines age {n} as fast", Ui.SOFT, {"n": T.pct(c.wear)})], 6)
	return Ui.panel([Ui.row([Ui.grow(Ui.col([Ui.strong(s.name, {}, 15), Ui.soft(s.text, {}, 13), Ui.soft("{n} cards, ready in {days} days, {month} a month. The grid operator has to agree to {kw} kW." if s.kw > 0.0 else "{n} cards, ready in {days} days, {month} a month. It makes its own electricity: {kw} kW.", {"n": T.num(s.slots), "days": int(s.days), "month": T.money(s.month), "kw": T.num(s.kw if s.kw > 0.0 else s.sunlit)}, 13), facts], 4), 2.4),
		Ui.disabled(Ui.button("Build ({cost})", func(): Game.act(Infra.build_site(w, k, region), "The building work has started."), "", {"cost": T.money(s.price * w.cfg.costs)}), "Your company isn't at the stage for that building yet." if early else "That needs a research topic first." if s.has("topic") and not w.rnd.done.has(s.topic) else "") if early or s.kw <= 0.0 or Energy.booked(w, region, true) >= Energy.promised(w, region) + s.kw else Ui.button("Agreement first", func(): Volt.agree(app, w, region, s.kw))], 14)], 12, 6, Ui.RAISED)

# ---------- datasets ----------

static func langs_text(langs: Dictionary) -> String:
	var keys := langs.keys()
	keys.sort_custom(func(a, b): return langs[a] > langs[b])
	return ", ".join(keys.slice(0, 4).map(func(k): return "%s %s" % [T.t(Ai.LANGS[k]), T.pct(langs[k])]))

static func tokens_text(n: float) -> String:
	return Data.amount(n)

static func data(app: App, w: Dictionary) -> Control:
	var list := Data.usable(w)
	var sum := 0.0
	var q := 0.0
	for d in list:
		sum += d.tokens
		q += Data.quality(d) * d.tokens
	var full: bool = w.data_jobs.size() >= Data.most_jobs(w)
	var page := Ui.col([Screens.head("Dataset studio", "Models learn from datasets, so better data makes every later model better. These datasets are figures in the game, not files.", [Ui.button("New dataset", func(): create(app, w), "main"), Ui.button("Search for open data", func(): Game.act(Data.begin(w, "search"), "The search has started."))]),
		Ui.figures([["Datasets", str(list.size()), T.t("{n} archived", {"n": w.datasets.size() - list.size()})], ["Tokens", tokens_text(sum), ""], ["Average quality", T.dec(q / sum if sum > 0.0 else 0.0, 0), T.t("of 100")], ["Storage", T.tb(Data.storage(w), 1), T.t("{n} in all", {"n": T.tb(Infra.storage(w))})], ["Data work", "%d / %d" % [w.data_jobs.size(), Data.most_jobs(w)], T.t("at the same time")], ["Spent on data", T.money(-w.fin.total.get("data", 0.0)), ""]])], 16)
	var jobs := []
	for j in w.data_jobs:
		var d := Data.find(w, int(j.set))
		var name: String = Data.label(d) if d else (j.opts.get("name", "") if j.opts.get("name", "") != "" else T.t("a new dataset"))
		jobs.append(Ui.row([Ui.grow(Ui.meter("{job}: {name}", T.t("{n} days left", {"n": ceili((j.work - j.done) / maxf(0.02, Data.hands(w, true) / w.data_jobs.size()))}), j.done / j.work, Ui.SERIES[2], {"job": "=" + Ai.JOBS[j.kind].name, "name": name})), Ui.button("Stop", func(): Game.act(Data.cancel(w, int(j.id)), "Stopped. What was paid is gone."), "danger")]))
	if jobs:
		page.add_child(Ui.section("Work under way", jobs))
	var chosen := Data.find(w, int(app.ui_state.get("dataset", 0)))
	if chosen.is_empty() or chosen.archived:
		chosen = list[0] if list else {}
	var rows := []
	for d in list:
		rows.append([Ui.button(Data.label(d), func(): app.ui_state.dataset = int(d.id); app.redraw(), "link"), Ai.DOMAINS[Data.domain(d)].name, tokens_text(d.tokens), T.short(Data.records(d)), Ui.meter("", T.dec(Data.quality(d), 0), Data.quality(d) / 100.0, Ui.score_color(Data.quality(d))), Ui.chip(Ai.LICENCES[d.licence].name, Ui.BAD if d.licence == "unclear" else Ui.GOOD), T.t("being improved") if Data.busy(w, int(d.id)) else ""])
	page.add_child(Ui.section("Your datasets", [Ui.table([["Dataset", 1.7], ["Content", 1.4], ["Tokens", 0.8, true], ["Records", 0.7, true], ["Quality", 1.0], ["Licence", 1.5], ["", 0.8]], rows, "No dataset yet.")]))
	if chosen:
		page.add_child(_dataset(app, w, chosen, full))
	var offers := []
	for o in w.data_offers:
		offers.append([Ui.strong(o.seller), Ui.pair(Ai.DOMAINS[Data.domain(o)].name, langs_text(o.langs)), tokens_text(o.tokens), Ui.meter("", T.dec(Data.quality(o), 0), Data.quality(o) / 100.0, Ui.score_color(Data.quality(o))), T.dec(o.labels, 0), T.money(o.price * World.mod(w, "data")), Ui.button("Buy", func(): Game.act(Data.buy(w, int(o.id)), "The dataset is in the studio."))])
	page.add_child(Ui.section("Data market", [Ui.table([["Seller", 1.2], ["Content", 1.8], ["Tokens", 0.8, true], ["Quality", 1.0], ["Labels", 0.6, true], ["Price", 0.8, true], ["", 0.6]], offers, "No offers this month."), Ui.soft("New offers arrive every month.", {}, 13)]))
	var old: Array = w.datasets.filter(func(d): return d.archived)
	if old:
		page.add_child(Ui.section("Archive", [Ui.soft(", ".join(old.map(Data.label)))]))
	return page

static func _dataset(app: App, w: Dictionary, d: Dictionary, full: bool) -> Control:
	var id := int(d.id)
	var scores := []
	for k in Data.SCORES:
		scores.append(Ui.meter(Data.SCORES[k], T.dec(d[k], 0), d[k] / 100.0, Ui.score_color(d[k])))
	scores.append(Ui.soft("{records} records, {tokens} tokens. {langs}.", {"records": T.short(Data.records(d)), "tokens": tokens_text(d.tokens), "langs": langs_text(d.langs)}))
	scores.append(Ui.soft("{made}, {date}. Cost so far: {cost}. Used in {n} models.", {"made": "=" + Ai.MADE[d.made], "date": T.day(int(d.since)), "cost": T.money(d.cost), "n": int(d.used)}, 13))
	scores.append(Ui.soft(Ai.LICENCES[d.licence].text, {}, 13))
	if Data.freshness(w, d) < 0.94:
		scores.append(Ui.soft("It's getting old and counts for {n}. Expanding it or checking its facts brings it up to date.", {"n": T.pct(Data.freshness(w, d))}, 13))
	var why := "Someone is working on that dataset." if Data.busy(w, id) else ("The data team can't take on more work now." if full else "")
	var acts := []
	for k in ["clean", "label", "check", "expand"]:
		acts.append(_job(w, k, d, why, {}))
	var langs := {}
	for l in Ai.LANGS:
		if d.langs.get(l, 0.0) <= 0.1:
			langs[l] = Ai.LANGS[l]
	if langs:
		var f: Dictionary = app.ui_state.get_or_add("data_lang", {"lang": ""})
		if not langs.has(f.lang):
			f.lang = langs.keys()[0]
		var pick := Ui.pick(langs, f.lang, func(k): f.lang = k; app.redraw())
		acts.append(_job(w, "language", d, why, {"lang": f.lang}, pick))
	if d.licence == "unclear":
		acts.append(_job(w, "rights", d, why, {}))
	var others := {}
	for x in Data.usable(w):
		if int(x.id) != id:
			others[int(x.id)] = Data.label(x)
	var last := Ui.row([], 8)
	if others:
		last.add_child(Ui.button("Combine with another", func(): merge(app, w, id, others)))
	last.add_child(Ui.button("Archive", func(): app.confirm("Archive {name}?", "It leaves the studio and frees its storage. Models trained on it stay as they are.", "Archive", func(): Game.act(Data.archive(w, id)), {"name": Data.label(d)}), "danger"))
	acts.append(last)
	var versions := []
	for i in range(d.versions.size() - 1, -1, -1):
		var v: Dictionary = d.versions[i]
		versions.append([Ui.strong(v.version), Ui.text(v.why.trim_prefix("="), {}, 14), T.day(int(v.made)), tokens_text(v.tokens), T.dec(Data.quality(v), 0), Ui.chip("In use", Ui.GOOD) if v.version == d.version else Ui.disabled(Ui.button("Use this one", func(): Game.act(Data.use_version(w, id, v.version), "That version is in use again.")), why)])
	return Ui.section("{name}", [Screens.two(Ui.col(scores, 10), Ui.col(acts, 10), 0.9), Ui.strong("Versions"), Ui.table([["Version", 0.6], ["Change", 1.6], ["Date", 1.0], ["Tokens", 0.8, true], ["Quality", 0.6, true], ["", 1.0]], versions)], {"name": Data.label(d)})

static func _job(w: Dictionary, kind: String, d: Dictionary, why: String, opts: Dictionary, extra: Control = null) -> Control:
	var j: Dictionary = Ai.JOBS[kind]
	var q := Data.quote(w, kind, int(d.id), opts)
	var note := T.t("{days} days, {cost}", {"days": ceili(q.days), "cost": T.money(q.money)})
	if q.after:
		var after: Dictionary = d.duplicate()
		after.merge(q.after, true)
		note += ", " + T.t("quality {a} → {b}", {"a": T.dec(Data.quality(d), 0), "b": T.dec(Data.quality(after), 0)})
	var b := Ui.disabled(Ui.button(j.name, func(): Game.act(Data.begin(w, kind, int(d.id), opts), "The work has started.")), why)
	b.custom_minimum_size.x = 128
	var text := Ui.col([Ui.soft(j.text, {}, 13), Ui.text(note, {}, 13)], 0)
	return Ui.row([b, extra, text] if extra else [b, text], 12)

static func create(app: App, w: Dictionary) -> void:
	var home: String = Ai.REGION_LANGS[w.co.region][0]
	var f: Dictionary = app.draft("dataset", {"kind": "create", "name": "", "domain": "dialog", "tokens": minf(20.0, Data.most_tokens(w)), "langs": ["en"] if home == "en" else ["en", home]})
	app.dialog("New dataset", func(a: App, b: VBoxContainer):
		var kinds := {"create": Ai.JOBS.create.name}
		if w.rnd.done.has("synthetic"):
			kinds["synthetic"] = Ai.JOBS.synthetic.name
		var unit := 1.0 if Era.data == 1.0 else 1000.0 / Era.data # what the player counts in
		var domains := {}
		for k in Ai.DOMAINS:
			if int(Ai.DOMAINS[k].stage) <= int(w.co.stage):
				domains[k] = Ai.DOMAINS[k].name
		b.add_child(Ui.row([Ui.field("Name", Ui.entry(f.name, func(s): f.name = s, "Ada Notes")), Ui.field("How", Ui.pick(kinds, f.kind, func(k): f.kind = k; a.redraw_dialog()))], 14))
		b.add_child(Ui.row([Ui.field("Content", Ui.pick(domains, f.domain, func(k): f.domain = k; a.redraw_dialog()), Ai.DOMAINS[f.domain].text), Ui.field("Size in billion tokens" if Era.data == 1.0 else "Size in million tokens", Ui.number(f.tokens * unit, unit, Data.most_tokens(w) * unit, maxf(1.0, snappedf(Data.most_tokens(w) * unit / 12.0, 1.0)), func(v): f.tokens = v / unit; a.redraw_dialog()), T.t("Up to {n} at this company stage.", {"n": T.num(Data.most_tokens(w) * unit)}))], 14))
		b.add_child(Ui.field("Languages", languages(f.langs, func(): a.redraw_dialog())))
		var q := Data.quote(w, f.kind, 0, f)
		b.add_child(Ui.figures([["Time", T.t("{n} days", {"n": ceili(q.days)}), T.t("with today's team")], ["Cost", T.money(q.money), T.t("paid at the start")], ["Quality", "≈ " + T.dec(Data.quality(q.after), 0), T.t("before cleaning")]]))
		b.add_child(Ui.soft(Ai.JOBS[f.kind].text))
		b.add_child(Ui.button("Start the work", func():
			if Game.act(Data.begin(w, f.kind, 0, f), "The work has started."):
				a.forget("dataset")
				a.close_dialog(), "main")), 640.0)

## Switches for the languages; changes the list it is given.
static func languages(list: Array, changed: Callable) -> Control:
	var out := Ui.flow([], 12)
	for l in Ai.LANGS:
		out.add_child(Ui.check(Ai.LANGS[l], list.has(l), func(on: bool):
			if on and not list.has(l):
				list.append(l)
			elif not on:
				list.erase(l)
			changed.call()))
	return out

static func merge(app: App, w: Dictionary, id: int, others: Dictionary) -> void:
	var f: Dictionary = app.draft("merge_%d" % id, {"with": others.keys()[0], "name": ""})
	if not others.has(f.with):
		f.with = others.keys()[0]
	app.dialog("Combine two datasets", func(a: App, b: VBoxContainer):
		b.add_child(Ui.para("The new dataset holds both. It is more diverse, and only as clean as its parts. The originals stay."))
		b.add_child(Ui.row([Ui.field("Second dataset", Ui.pick(others, f.with, func(k): f.with = k)), Ui.field("Name", Ui.entry(f.name, func(s): f.name = s, "Ada Notes"))], 14))
		b.add_child(Ui.button("Combine", func():
			if Game.act(Data.merge(w, id, int(f.with), f.name), "The combined dataset is ready."):
				a.forget("merge_%d" % id)
				a.ui_state.dataset = int(w.datasets[-1].id)
				a.close_dialog(), "main")))
