extends Node
## Plays a few games with the bot and prints how the company does.
func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var seed_ := 1
	var years := 8
	var level := "standard"
	var focus := "general"
	var first := 2027
	for a in args:
		if a.begins_with("--seed="): seed_ = int(a.substr(7))
		if a.begins_with("--years="): years = int(a.substr(8))
		if a.begins_with("--level="): level = a.substr(8)
		if a.begins_with("--focus="): focus = a.substr(8)
		if a.begins_with("--start="): first = int(a.substr(8))
	var w := World.create({"name": "Bot %d" % seed_, "seed": seed_, "difficulty": level, "focus": focus, "start": first, "alone": "--alone" in args})
	var t := Time.get_ticks_msec()
	var stage := 0
	for d in years * 365:
		World.tick(w)
		if int(w.co.stage) != stage:
			stage = int(w.co.stage)
			print("s%d reached stage %d in year %.1f" % [seed_, stage, w.day / 365.0])
		if "--casual" in args:
			if int(w.day) % 7 == 1:
				Bot.casual(w)
			if int(w.day) % 182 == 0:
				print("  %s %s %.1f cash %s mrr %s net %s cust %d stage %d staff %d cap %.0f (%.0f) sat %.0f topics %d rivals %d %s" % [level, focus, Era.year, T.money(w.fin.cash), T.money(Products.mrr(w)), T.money(Fin.run_rate(w).net), Products.customers(w), w.co.stage, w.staff.size(), Rnd.best_capability(w), Market.best_rival_capability(w), w.products[0].satisfaction if w.products else 0.0, w.rnd.done.size(), w.rivals.filter(func(r): return r.alive).size(), World.validate(w)])
		elif int(w.day) % 7 == 1 and not "--idle" in args:
			Bot.week(w)
			if "--expert" in args or "--modern" in args:
				Bot.expert(w)
			if "--modern" in args:
				Bot.modern(w)
		if int(w.day) % 1095 == 0 or w.co.over != "":
			var b := Rivals.board(w, "capability")
			print("   gone %d, firms %s, followers %d mood %d, stopped %d caught %d, beauty %.2f" % [w.alumni.size(), w.alumni.filter(func(a): return not a.firm.is_empty()).map(func(a): return a.firm.name + ":" + a.firm.state), w.social.followers, w.social.mood, w.guard.stopped, w.guard.caught, Style.beauty(w)])
			print("   robots %d sold %d, patents %d, deals %d, cups %d, offices %d, race %.0f/%.0f %s, perks %d" % [w.robots.made.size(), w.robots.made.reduce(func(s, r): return s + int(r.sold), 0), w.pacts.mine.size(), w.pacts.deals.size(), w.arena.won, w.branches.size(), w.race.go, w.race.safe, w.race.end, w.founder.perks.size()])
			print("s%d %.1f stage%d cash %s mrr %s net %s cust %d staff %d rep %d cap %d(best %d) share %.3f val %s aw %.2f topics %d ctr %d found %.2f err:%s" % [seed_, Era.year, w.co.stage, T.money(w.fin.cash), T.money(Products.mrr(w)), T.money(Fin.run_rate(w).net), Products.customers(w), w.staff.size(), w.co.reputation, Rnd.best_capability(w), Market.best_rival_capability(w), Market.player_share(w), T.money(w.co.valuation), Market.awareness_goal(w), w.rnd.done.size(), w.stats.contracts, Invest.founder(w), World.validate(w)])
		if w.co.over != "":
			print(w.co.over)
			break
	print("seed %d: %d ms" % [seed_, Time.get_ticks_msec() - t])
	get_tree().quit()
