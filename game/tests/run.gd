extends Node
## The simulation's tests. Run one part with -- --part=<name>, or all of them.

var failed := 0
var passed := 0

func ok(cond: bool, what: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		print("  FAIL  ", what)

func near(a: float, b: float, what: String, tol := 0.01) -> void:
	ok(absf(a - b) <= tol * maxf(1.0, absf(b)), "%s (%s, expected %s)" % [what, a, b])

func _ready() -> void:
	var part := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--part="):
			part = a.substr(7)
	Saves.root = Game.data_dir + "/test-saves-" + (part if part != "" else "all")
	for dir in [Saves.root, Saves.root + "/backups"]: # nothing left from an earlier run
		if DirAccess.dir_exists_absolute(dir):
			for f in DirAccess.get_files_at(dir):
				DirAccess.remove_absolute(dir + "/" + f)
	for p in ["start", "books", "market", "people", "business", "autonomy", "saves", "damage", "words", "stages", "levels", "eras", "years"] + AiTests.PARTS + CampusTests.PARTS + EnergyTests.PARTS + LateTests.PARTS + EstateTests.PARTS + NextTests.PARTS + FreshTests.PARTS:
		if part == "" or part == p:
			var before := failed
			if p in AiTests.PARTS:
				Callable(AiTests, p).call(self)
			elif p in CampusTests.PARTS:
				Callable(CampusTests, p).call(self)
			elif p in EnergyTests.PARTS:
				Callable(EnergyTests, p).call(self)
			elif p in LateTests.PARTS:
				Callable(LateTests, p).call(self)
			elif p in EstateTests.PARTS:
				Callable(EstateTests, p).call(self)
			elif p in NextTests.PARTS:
				Callable(NextTests, p).call(self)
			elif p in FreshTests.PARTS:
				Callable(FreshTests, p).call(self)
			else:
				call("test_" + p)
			print("%s  %s" % ["ok   " if failed == before else "FAILED", p])
	print("%d passed, %d failed" % [passed, failed])
	get_tree().quit(1 if failed else 0)

func fresh(seed_ := 7) -> Dictionary:
	return World.create({"name": "Test Co", "founder": "Deniz", "seed": seed_})

func days(w: Dictionary, n: int, bot := false) -> void:
	for i in n:
		World.tick(w)
		if bot and int(w.day) % 7 == 1:
			Bot.week(w)

func test_start() -> void:
	var w := fresh()
	ok(World.validate(w) == "", "a new company is valid: " + World.validate(w))
	ok(w.staff.size() == 5 and int(w.co.stage) == 0, "starts small")
	ok(int(w.auto.level) == 0 and int(w.auto.unlocked) == 0, "autonomy starts off")
	ok(not w.guide.on, "the tutorial only comes when it is asked for")
	for x in [["1500", 1500.0], ["1.500", 1500.0], ["1,250,000", 1250000.0], ["12 000", 12000.0], ["", 7.0], ["abc", 7.0], ["340", 340.0]]:
		ok(Ui.read(x[0], 7.0, true) == x[1], "'%s' typed as a whole number means %s" % x)
	for x in [["2,5", 2.5], ["2.5", 2.5], ["1.125", 1.125], ["x", 7.0]]:
		ok(Ui.read(x[0], 7.0, false) == x[1], "'%s' typed as a price means %s" % x)
	var taught := World.create({"name": "Test Co", "founder": "Deniz", "seed": 7, "guide": true})
	Guide.begin(taught)
	for i in 30:
		World.tick(w)
		World.tick(taught)
	taught.guide = w.guide
	ok(diff(w, taught) == "", "and changes nothing in the company: " + diff(w, taught))
	w = fresh()
	ok(w.auto.perms.values().all(func(x): return x == false), "every permission starts off")
	ok(w.models.is_empty() and w.products.is_empty() and Products.mrr(w) == 0.0, "no model, product or revenue")
	# the same seed replays the same game; another seed doesn't
	var a := fresh(3)
	var b := fresh(3)
	var c := fresh(4)
	days(a, 200, true)
	days(b, 200, true)
	days(c, 200, true)
	ok(var_to_str(a) == var_to_str(b), "the same seed gives the same game")
	ok(var_to_str(a) != var_to_str(c), "another seed gives another game")
	# naming a model or product earns nothing by itself
	var d := fresh()
	Rnd.start_program(d, "Only a name", "small", "open", "data")
	days(d, 3)
	ok(d.fin.total.get("product_sales", 0.0) == 0.0, "no revenue without customers")

func test_books() -> void:
	var w := fresh(11)
	var worst := 0.0
	for i in 900:
		World.tick(w)
		if int(w.day) % 7 == 1:
			Bot.week(w)
		var b := Fin.balance(w)
		worst = maxf(worst, absf(b.assets - b.claims))
	ok(worst < 1.0, "the balance sheet balances every day (worst %.4f)" % worst)
	var moved := 0.0
	for k in w.fin.total:
		moved += w.fin.total[k]
	near(C.DIFFICULTY.standard.cash + moved, w.fin.cash, "cash is the sum of every posting", 1e-6)
	for r in w.fin.history:
		near(r.cash_open + r.operating + r.investing + r.financing, r.cash, "cash flow explains the cash of " + r.label, 1e-6)
		near(r.income - r.costs + r.lines.get("tax", 0.0) * 0.0, r.profit, "profit is income less costs in " + r.label, 1e-6)
	# payroll
	var p := fresh()
	var pay := Staff.payroll(p)
	while p.fin.history.is_empty():
		World.tick(p)
	near(-p.fin.history[0].lines.payroll, pay, "the first payroll pays everyone", 0.02)
	# a loan, repaid
	var l := fresh()
	ok(Fin.borrow(l, 1e9, 24) != "", "the bank refuses too large a loan")
	ok(Fin.borrow(l, 100000.0, 24) == "", "the bank lends within the limit")
	near(Fin.debt(l), 100000.0, "the debt is on the books")
	ok(Fin.repay(l, int(l.fin.loans[0].id)) == "" and Fin.debt(l) == 0.0, "the loan is repaid")
	# selling equipment
	ok(Infra.buy_gpus(l, "k1", 2) == "" and Infra.sell_gpus(l, "k1", 1) == "", "cards are bought and sold")
	ok(int(l.infra.gpus.k1) == 1 and World.validate(l) == "", "and the books still balance")
	# an idle company closes
	var idle := fresh()
	until_over(idle)
	print("        idle company: day %d" % int(idle.day))
	ok(idle.co.over != "", "doing nothing ends the company")

func test_market() -> void:
	var w := fresh(21)
	var caps := {}
	for r in w.rivals:
		caps[r.id] = r.cap
	var share := []
	for i in 800:
		World.tick(w)
		if int(w.day) % 7 == 1:
			Bot.week(w)
		if i % 50 == 0:
			for seg in w.market:
				var sum: float = w.market[seg].unserved
				for r in w.rivals:
					if r.products.has(seg):
						sum += r.products[seg].customers
				for p in w.products:
					if p.stage == "live" and p.segment == seg:
						sum += p.customers
				near(sum, w.market[seg].accounts, "customers of %s add up on day %d" % [seg, i], 1e-6)
			share.append(Market.player_share(w))
	ok(share[-1] > share[0], "the player's market share moves")
	ok(w.rivals.all(func(r): return r.cap > caps[r.id]), "every rival improved its models by itself")
	var staff := {}
	for r in w.rivals:
		staff[snappedf(r.staff / Rivals.info(r.id).staff, 0.01)] = true
	ok(staff.size() >= 5, "rivals grow differently")
	for kind in Rivals.BOARDS:
		var rows := Rivals.board(w, kind)
		var sorted := true
		for i in range(1, rows.size()):
			sorted = sorted and rows[i - 1].value >= rows[i].value
		ok(sorted and rows.any(func(x): return x.player), "ranking: " + kind)
	# a lower price wins more customers, a stronger model too
	ok(Market.appeal(40.0, "general", 30.0, 15.0) > Market.appeal(40.0, "general", 30.0, 30.0), "price matters")
	ok(Market.appeal(50.0, "general", 30.0, 20.0) > Market.appeal(35.0, "general", 30.0, 20.0), "quality matters")
	# events change the economy and end again
	var e := fresh()
	var before := Infra.gpu_price(e, "k1")
	Events.start(e, "gpu_shortage")
	ok(Infra.gpu_price(e, "k1") > before * 1.5, "a shortage raises prices")
	e.day = int(e.events[0].ends)
	Events.weekly(e)
	near(Infra.gpu_price(e, "k1"), before, "and prices return")

func test_people() -> void:
	var w := fresh()
	var n: int = w.staff.size()
	ok(Staff.post_vacancy(w, "marketer", 1) == "", "a vacancy opens")
	ok(not w.candidates.is_empty(), "people apply")
	var c: Dictionary = w.candidates[0]
	ok(Staff.interview(w, int(c.id)) == "" and c.interviewed, "an interview")
	ok(Staff.hire(w, int(c.id), c.ask * 1.02) == "", "a fair offer is accepted")
	ok(w.staff.size() == n + 1 and Staff.members(w, "marketing").size() == 2, "the team grew")
	var id := int(w.staff[-1].id)
	ok(Staff.train(w, id, "marketing") == "", "a course starts")
	var skill: float = w.staff[-1].skills.marketing
	days(w, 16)
	ok(Staff.find(w, id).is_empty() or Staff.find(w, id).skills.marketing > skill + 1.0, "the course taught something")
	var morale: float = w.staff[1].morale
	Staff.set_salary(w, int(w.staff[1].id), w.staff[1].salary * 0.7)
	ok(w.staff[1].morale < morale - 5.0, "a pay cut hurts morale")
	ok(Staff.transfer(w, int(w.staff[1].id), "software") == "" and w.staff[1].dept == "software", "a transfer")
	ok(Staff.set_budget(w, "marketing", 5000.0) == "" and Staff.set_limit(w, "marketing", 3000.0) == "", "budget and limit")
	near(Staff.funded(w, "marketing"), 3000.0, "a department can't spend past its limit")
	ok(Staff.set_goal(w, "software", "performance", 10.0, 30) == "", "an objective")
	days(w, 70)
	ok(int(w.depts.software.goals_met) == 1, "the objective is checked")
	ok(Staff.fire(w, int(w.staff[0].id)) != "", "the founder can't be dismissed")
	var size: int = w.staff.size()
	ok(Staff.fire(w, int(w.staff[-1].id)) == "" and w.staff.size() == size - 1, "a dismissal")
	ok(Staff.post_vacancy(w, "lawyer", 1) != "", "closed departments can't hire")

func test_business() -> void:
	var w := fresh(31)
	ok(Rnd.research(w, "adapters") != "", "a topic waits for what it needs")
	ok(Rnd.research(w, "tokenizers") == "", "a topic starts")
	ok(Rnd.start_program(w, "Kivi", "large", "open", "data") != "", "large models are locked")
	ok(Rnd.start_program(w, "Kivi", "nano", "open", "data") == "", "a programme starts")
	ok(Products.create(w, "Kivi Desk", "api", "data", 999, "subscription", 50.0) != "", "a product needs an evaluated model")
	for i in 400:
		World.tick(w)
		if w.models:
			break
	ok(w.models.size() == 1 and w.models[0].version == "0.1", "the first model is version 0.1")
	var m: Dictionary = w.models[0]
	ok(Products.create(w, "Kivi Desk", "api", "healthcare", int(m.id), "subscription", 50.0) != "", "the wrong market is refused")
	ok(Products.create(w, "Kivi Desk", "api", "data", int(m.id), "subscription", 50.0) == "", "a product starts")
	w.fin.cash += 2e6
	w.fin.paid_in += 2e6
	for i in 200:
		World.tick(w)
	ok(Products.live(w).size() == 1 and Products.customers(w) > 0.0, "the product is live and has customers")
	ok(w.fin.total.get("product_sales", 0.0) > 0.0, "customers pay")
	ok(Rnd.start_program(w, "", "nano", "open", "data", int(m.id)) == "", "an improved version starts")
	for i in 200:
		World.tick(w)
		if w.models.size() > 1:
			break
	ok(w.models.size() == 2 and w.models[1].version == "0.2" and int(w.models[1].parent) == int(m.id), "version 0.2 knows its parent")
	var p: Dictionary = Products.live(w)[0]
	ok(Products.change_model(w, int(p.id), int(w.models[1].id)) == "" and Products.change_model(w, int(p.id), int(m.id)) == "", "an update can be rolled back")
	ok(Rnd.retire(w, int(m.id)) != "", "a model in use can't be retired")
	# a contract from bid to delivery
	w.contracts.append(Contracts.make(w))
	var c: Dictionary = w.contracts[-1]
	c.need_cap = 5.0
	c.need_rep = 0.0
	var tries := 0
	while c.stage == "offer" and tries < 2:
		Contracts.bid(w, int(c.id))
		tries += 1
	if c.stage != "active":
		c.stage = "active"
		c.due = int(w.day) + 60
	var rep: float = w.co.reputation
	Contracts.work(w, c.work)
	ok(c.stage == "service" and int(w.stats.contracts) == 1 and w.co.reputation > rep, "a delivered contract pays in money and reputation")
	var late := Contracts.make(w)
	late.stage = "active"
	late.due = int(w.day) - 1
	w.contracts.append(late)
	rep = w.co.reputation
	Contracts.daily(w)
	ok(w.co.reputation < rep and late.late, "a late contract costs reputation")
	# investment dilutes the founder
	w.co.valuation = 3e6
	ok(Invest.open_round(w) == "", "a round opens")
	w.invest.offers = [{"id": World.id(w), "investor": "marmara", "round": "angel", "amount": 300000.0, "pre": 2700000.0, "share": 0.1, "goal": {"kind": "mrr", "target": 1e6, "days": 540}, "expires": int(w.day) + 30, "tries": 0}]
	w.invest.round = {}
	var cash: float = w.fin.cash
	ok(Invest.accept(w, int(w.invest.offers[0].id)) == "", "an offer is accepted")
	near(w.fin.cash - cash, 300000.0, "the money arrives")
	var sum := 0.0
	for k in w.invest.owners:
		sum += w.invest.owners[k]
	near(sum, 1.0, "ownership adds up to one")
	near(Invest.founder(w), 0.81, "the founder owns less")
	ok(World.validate(w) == "", "the books still balance: " + World.validate(w))

func test_autonomy() -> void:
	var w := fresh()
	ok(Auto.set_level(w, 1) != "", "a locked level can't be switched on")
	ok(Auto.set_perm(w, "research", true) != "", "nor its permissions")
	days(w, 500)
	ok(int(w.auto.unlocked) == 0, "time alone unlocks nothing")
	ok(w.auto.log.is_empty() and w.auto.ideas.is_empty(), "with autonomy off nobody acts or suggests")
	ok(not Auto.problems(w).is_empty(), "but people still report problems")
	w = fresh(5)
	w.stats.projects = 3
	w.rnd.done = ["tokenizers", "clean_data"]
	w.models.append({"id": World.id(w), "name": "M", "version": "0.1", "size": "nano", "plan": "open", "focus": "data", "parent": 0, "capability": 20.0, "day": 0, "topics": [], "retired": false, "setbacks": 0, "took": 1})
	Auto.check_unlock(w)
	ok(int(w.auto.unlocked) == 1 and int(w.auto.level) == 0, "the milestones unlock level 1, and it stays off")
	ok(Auto.set_level(w, 1) == "", "the player switches it on")
	days(w, 14)
	ok(not w.auto.ideas.is_empty() and w.rnd.active == "", "managers suggest, and nothing happens by itself")
	var idea: Dictionary = w.auto.ideas.filter(func(i): return i.kind == "research")[0]
	ok(Auto.approve(w, int(idea.id)) == "" and w.rnd.active != "", "an approved suggestion is carried out")
	ok(int(w.auto.approved) == 1 and w.auto.log.size() >= 1, "and logged")
	# delegation: only allowed areas, within the limits
	w.auto.unlocked = 3
	Auto.set_level(w, 3)
	w.rnd.active = ""
	w.rnd.queue = []
	days(w, 14)
	ok(w.rnd.active == "", "without the permission nobody acts")
	ok(Auto.set_perm(w, "research", true) == "", "the permission is given")
	days(w, 14)
	ok(w.rnd.active != "" and int(w.auto.delegated) >= 1, "then the managers act")
	var entry: Dictionary = w.auto.log.filter(func(l): return l.by == "auto")[0]
	ok(Auto.undo(w, int(entry.id)) == "" and w.rnd.active == "", "and it can be undone")
	Auto.set_perm(w, "hiring", true)
	Auto.set_limits(w, 0.0, 0.0)
	var n: int = w.staff.size()
	days(w, 28)
	ok(w.staff.size() <= n, "nothing is bought past the spending limit")
	ok(Auto.set_perm(w, "contracts", true) != "", "higher areas stay locked")

func test_saves() -> void:
	var w := fresh(13)
	days(w, 420, true)
	ok(Saves.write("one", w) == "", "a game is saved")
	var got := Saves.read("one")
	ok(got.error == "" and got.restored == "", "and read: " + got.error)
	ok(diff(w, got.w) == "", "exactly as it was: " + diff(w, got.w))
	var a: Dictionary = got.w
	days(w, 120, true)
	days(a, 120, true)
	ok(diff(w, a) == "" and diff(a, w) == "", "a loaded game goes on exactly like the original: " + diff(w, a))
	ok(Saves.write("one", w) == "" and Saves.backups("one").size() == 1, "the earlier save became a backup")
	ok(Saves.restore("one", Saves.backups("one")[0]) == "", "a backup is restored")
	ok(int(Saves.read("one").w.day) == 420, "to the day it was made")
	for i in 9:
		Saves.write("one", w)
	ok(Saves.backups("one").size() == Saves.KEEP, "old backups are cleared away")
	var list := Saves.list()
	ok(list.size() == 1 and list[0].company == "Test Co", "the list shows the company")
	var db := SQLite.new()
	db.path = Saves.path_of("one")
	db.read_only = true
	db.open_db()
	db.query("SELECT count(*) AS n, sum(salary) AS pay FROM employees")
	ok(int(db.query_result[0].n) == w.staff.size(), "the staff is a real table")
	near(db.query_result[0].pay, Staff.payroll(w), "with real salaries", 1e-6)
	# so is everything of AI development
	for k in Saves.LISTS:
		db.query("SELECT count(*) AS n FROM " + Saves.LISTS[k][0])
		ok(int(db.query_result[0].n) == w[k].size(), "table %s holds all %d rows" % [Saves.LISTS[k][0], w[k].size()])
	for k in ["datasets", "runs", "benchmarks", "deployments", "api_stats", "transactions", "models"]:
		ok(w[k].size() > 0, "there is something in " + k)
	db.query("SELECT sum(tokens) AS n FROM datasets")
	near(db.query_result[0].n, w.datasets.reduce(func(s, d): return s + d.tokens, 0.0), "with real figures", 1e-6)
	db.query("SELECT count(*) AS n FROM competitor_models")
	ok(int(db.query_result[0].n) >= 8, "rivals' models too")
	db.query("SELECT count FROM hardware_inventory WHERE kind = 'server'")
	ok(int(db.query_result[0].count) >= 1, "and the hardware")
	db.close_db()

## Where two states differ, for a readable failure.
func diff(a: Variant, b: Variant, at := "") -> String:
	if typeof(a) != typeof(b):
		return "%s: %s %s / %s %s" % [at, type_string(typeof(a)), a, type_string(typeof(b)), b]
	if a is Dictionary:
		for k in a:
			if not b.has(k):
				return at + "." + str(k) + " is missing"
			var d := diff(a[k], b[k], at + "." + str(k))
			if d != "":
				return d
		return "" if a.size() == b.size() else at + " has other keys"
	if a is Array:
		if a.size() != b.size():
			return at + " has another length"
		for i in a.size():
			var d := diff(a[i], b[i], "%s[%d]" % [at, i])
			if d != "":
				return d
		return ""
	return "" if a == b else "%s: %s / %s" % [at, var_to_str(a), var_to_str(b)]

func test_damage() -> void:
	var w := fresh(14)
	days(w, 60)
	Saves.write("hurt", w)
	days(w, 30)
	Saves.write("hurt", w)
	# a good file that something else holds for a moment is read again, not given up
	var whole := FileAccess.get_file_as_bytes(Saves.path_of("hurt"))
	var half := FileAccess.open(Saves.path_of("hurt"), FileAccess.WRITE)
	half.store_buffer(whole.slice(0, 9000))
	half.close()
	var mend := Thread.new()
	mend.start(func() -> void:
		OS.delay_msec(60)
		var again := FileAccess.open(Saves.path_of("hurt"), FileAccess.WRITE)
		again.store_buffer(whole)
		again.close())
	var second := Saves.read("hurt")
	mend.wait_to_finish()
	ok(second.error == "" and second.restored == "" and int(second.w.get("day", -1)) == 90, "a good save is read again before it counts as damaged")
	var f := FileAccess.open(Saves.path_of("hurt"), FileAccess.READ_WRITE)
	f.seek(200)
	f.store_buffer(PackedByteArray([1, 2, 3, 4, 5, 6, 7, 8]))
	f.seek(4096)
	var junk := PackedByteArray()
	junk.resize(8192)
	junk.fill(77)
	f.store_buffer(junk)
	f.close()
	var got := Saves.read("hurt")
	ok(got.error == "" and got.restored != "", "a damaged save falls back to its backup")
	ok(int(got.w.get("day", -1)) == 60, "which is the last good one")
	var g := FileAccess.open(Saves.root + "/fake.db", FileAccess.WRITE)
	g.store_string("this is not a save")
	g.close()
	ok(Saves.read("fake").error != "", "another file is refused")
	var bad := w.duplicate(true)
	bad.fin.cash += 5000.0
	ok(World.validate(bad) != "", "books that don't balance are noticed")
	bad = w.duplicate(true)
	bad.erase("market")
	ok(World.validate(bad) != "", "missing parts are noticed")

## A company nobody looks after: how long its money lasts depends on who leaves and what happens to it.
func until_over(w: Dictionary) -> void:
	for i in 1500:
		if w.co.over != "":
			return
		World.tick(w)

## Every difficulty keeps its word: a beginner with one product and no other help lives on the first two.
func test_levels() -> void:
	var worst := {}
	for level in C.DIFFICULTY:
		worst[level] = 1e12
		for focus in ["general", "coding", "education", "data"]:
			var w := World.create({"name": "Test Co", "seed": 3, "difficulty": level, "focus": focus, "alone": true})
			for i in 912:
				World.tick(w)
				if i % 7 == 0:
					Bot.casual(w)
				worst[level] = minf(worst[level], w.fin.cash)
			ok(World.validate(w) == "", "%s, %s is whole: %s" % [level, focus, World.validate(w)])
			if level in ["relaxed", "standard"]:
				ok(w.co.over == "" and w.fin.cash > 0.0, "%s, %s: a beginner lives, %s after two and a half years, %s a month" % [level, focus, T.money(w.fin.cash), T.money(Fin.run_rate(w).net)])
	ok(worst.relaxed > worst.standard and worst.standard > worst.tough, "the levels are in order: %s" % worst)
	ok(worst.tough < 0.0 and worst.expert < 0.0, "the upper two ask for more than one product")
	# somebody saves a company that ran out of money
	var w := fresh()
	ok(Fin.rescue(w) != "", "a healthy company isn't saved")
	until_over(w)
	print("        idle company: day %d" % int(w.day))
	ok(w.co.over == Fin.BROKE and Fin.rescue_offer(w) > 0.0, "an idle company closes, and a fund offers help")
	var part := Invest.founder(w)
	var sum: float = Fin.rescue_offer(w) + w.fin.cash
	ok(Fin.rescue(w) == "" and w.co.over == "" and absf(w.fin.cash - sum) < 1.0 and w.fin.cash >= 400000.0, "it goes on with %s" % T.money(w.fin.cash))
	ok(absf(Invest.founder(w) - part * (1.0 - Fin.RESCUE_SHARE)) < 0.0001 and World.validate(w) == "", "for a part of the company, and the books agree: " + World.validate(w))
	until_over(w)
	print("        idle company: day %d" % int(w.day))
	ok(w.co.over == Fin.BROKE and Fin.rescue_offer(w) == 0.0, "but only once")
	ok(World.set_difficulty(w, "relaxed") == "" and w.cfg.costs == C.DIFFICULTY.relaxed.costs and Fin.rescue_offer(w) > 0.0, "an easier level can be chosen later, and helps again")
	ok(World.set_difficulty(w, "nonsense") != "", "only levels that exist")

## A company may be founded in any year. What isn't there yet can't be used, and comes when its time comes.
func test_eras() -> void:
	var now := World.create({"name": "Test Co", "seed": 7})
	ok(Era.size == 1.0 and Era.chips == 1.0 and Era.crowd == 1.0 and Era.price == 1.0 and Era.data == 1.0 and now.rivals.size() == C.RIVALS.size(), "2027 has the plain measures and all rivals")
	ok(C.TOPICS.keys().all(func(id): return Era.known(C.TOPICS[id]) or C.TOPICS[id].get("year", 0.0) < 2027.0 or not Rnd.available(now, id)), "and nothing from later years")
	for y in [2000, 2006, 2012, 2017, 2020, 2023]:
		var w := World.create({"name": "Test Co", "seed": 7, "start": y, "alone": true, "focus": "data"})
		ok(int(World.date(0).year) == y and int(World.date(0).day) == 1 and T.day(0).ends_with(str(y)), "a company opens on 1 January %d" % y)
		ok(w.staff.size() == 1 and w.staff[0].role == "ceo" and World.validate(w) == "", "with nobody but its founder")
		ok(w.rivals.all(func(r): return int(Rivals.info(r.id).founded) < y) and not w.rivals.is_empty(), "only rivals that exist: %d" % w.rivals.size())
		ok(C.SEGMENTS.keys().all(func(s): return (w.market[s].accounts > 0.0) == Era.open(C.SEGMENTS[s])), "only markets that exist")
		ok(C.GPUS.keys().any(func(k): return Infra.gpu_open(w, k) == ""), "a card can be bought")
		for k in C.GPUS:
			if C.GPUS[k].get("year", 0.0) > y + 0.01:
				ok(Infra.gpu_open(w, k) != "" and Infra.buy_gpus(w, k, 1) != "", "%s isn't sold in %d" % [k, y])
		var d := Models.design(w)
		ok(Models.option_open(w, Ai.ARCHS, d.arch) and Models.size_of(d.params) == "small", "the suggested design fits the time: %s, %s" % [d.arch, Models.label_params(d.params)])
		d.name = "First"
		ok(Models.problem(w, d) == "" and Models.evaluate(w, d).days < 400.0, "the founder can build it alone in %d days" % Models.evaluate(w, d).days)
		ok(C.PRODUCT_KINDS.keys().any(func(k): return Products.kind_open(w, k) and C.PRODUCT_KINDS[k].segments.has("data")), "and sell it")
	var w := World.create({"name": "Test Co", "seed": 7, "start": 2000, "alone": true, "focus": "data"})
	ok(not Rnd.available(w, "transformer") and Rnd.research(w, "transformer") != "", "nobody thinks of the transformer in 2000")
	ok(not Products.segment_open(w, "general") and Products.create(w, "X", "desk", "general", 0, "subscription", 100.0) != "", "nobody asks for a chat assistant")
	# the founder's work
	ok(Staff.covered(w, "research") and Staff.out(w, "research") < 0.01, "without a topic the founder does no research")
	Rnd.research(w, "nets")
	World.tick(w)
	var alone: float = Staff.out(w, "research")
	ok(alone > 0.5, "with one, the founder does")
	Models.begin(w, _named(Models.design(w)))
	World.tick(w)
	ok(Staff.out(w, "research") < alone and Staff.out(w, "ml") > 0.3, "two jobs share the founder's day")
	Staff.set_founder(w, "research")
	World.tick(w)
	ok(Staff.out(w, "research") > Staff.out(w, "ml") * 1.5, "the player can say what comes first")
	Staff.set_founder(w, "")
	Bot.hire(w, "scientist", 1)
	World.tick(w)
	ok(w.staff.size() == 2 and not Staff.duties(w).has("research"), "whoever is hired takes the work over")
	# things grow old at the pace of the world, and the books stay right
	Infra.buy_gpus(w, "p1", 1)
	var cu := Infra.card_cu("p1")
	var disks: String = T.tb(w.infra.storage)
	var sum: float = w.datasets[0].tokens
	var said: String = Data.amount(sum)
	for i in 1100:
		World.tick(w)
		if w.fin.cash < 200000.0: Fin.post(w, "equity_in", 200000.0)
	ok(Infra.card_cu("p1") < cu * 0.75 and w.datasets[0].tokens < sum, "a card and a dataset count for less after three years")
	ok(w.infra.storage < 20.0 and absf(Data.amount(w.datasets[0].tokens).to_float() - said.to_float()) <= said.to_float() * 0.02, "but they are as large as they were: %s, %s and %s" % [disks, T.tb(w.infra.storage), Data.amount(w.datasets[0].tokens)])
	ok(not w.models.is_empty() and w.models[0].capability < 25.0 and World.validate(w) == "", "an old model falls behind: %.1f" % w.models[0].capability)
	var back: Dictionary = bytes_to_var(var_to_bytes(w))
	World.tick(now) # another company, another year
	World.tick(back)
	World.tick(w)
	ok(diff(w, back) == "", "two companies of different years don't disturb each other: " + diff(w, back))
	Saves.write("era", w)
	ok(int(Saves.meta(Saves.path_of("era")).start) == 2000 and T.day(int(w.day), 2000).ends_with("2003"), "the list of saved games knows the year")

func _named(d: Dictionary) -> Dictionary:
	d.name = "First"
	return d

## A whole life: from 2000 past 2027, everything arrives once, and nothing breaks.
func test_years() -> void:
	var w := World.create({"name": "Test Co", "seed": 11, "start": 2000, "alone": true, "focus": "education", "difficulty": "relaxed"})
	var news := {}
	var bad := ""
	for i in 11700:
		World.tick(w)
		if i % 7 == 0:
			Bot.casual(w)
		if w.co.over != "":
			Fin.rescue(w)
		if i % 365 == 0 and bad == "":
			bad = World.validate(w)
		for n in w.news:
			if int(n.day) != int(w.day): break
			if n.text in ["A new market opens: {thing}.", "A new rival was founded: {rival}.", "A new age begins: {age}."]:
				var key: String = n.text + str(n.vars.values()[0])
				news[key] = news.get(key, 0) + 1
	ok(bad == "" and World.validate(w) == "", "32 years later the company is whole: " + bad + World.validate(w))
	ok(int(World.date(int(w.day)).year) == 2032, "it is %s" % T.day(int(w.day)))
	var early := C.SEGMENTS.values().filter(func(x): return x.has("year") and int(x.stage) <= int(w.co.stage)).size()
	ok(news.values().all(func(n): return n == 1) and news.size() >= early + Era.AGES.filter(func(a): return a.year <= 2032).size() - 1 + 5, "markets, ages and five rivals came, each once: %d" % news.size())
	ok(w.rivals.size() == C.RIVALS.size() and C.SEGMENTS.keys().all(func(s): return w.market[s].accounts > 0.0 or C.SEGMENTS[s].get("year", 0.0) > Era.year), "everybody and every market is there")
	ok(Era.size == 1.0 and absf(w.market.general.accounts / C.SEGMENTS.general.accounts / pow(1.0 + C.SEGMENTS.general.growth, 5.0) - 1.0) < 0.6, "the measures have arrived in the present")
	ok(w.models.size() > 10 and Models.rel(w.models[-1].params) >= 0.3, "it built %d models, the last with %s parameters" % [w.models.size(), Models.label_params(w.models[-1].params)])
	ok(is_finite(w.fin.cash) and w.fin.history.size() > 100, "%s in the account" % T.money(w.fin.cash))

func test_words() -> void:
	T.use("en")
	ok(T.money(1250000.0) == "1.25M cr", "money in English: " + T.money(1250000.0))
	ok(T.num(1234567.0) == "1,234,567", "numbers in English")
	T.use("tr")
	ok(T.num(1234567.0) == "1.234.567" and T.money(1250000.0) == "1,25Mn cr", "money in Turkish: " + T.money(1250000.0))
	# every text the simulation can show is translated
	var texts := {}
	for table in [C.DEPTS, C.ROLES, C.TOPICS, C.SIZES, C.DATA_PLANS, C.SEGMENTS, C.REGIONS, C.PRICING, C.PRODUCT_KINDS, C.STRATEGY, C.ACHIEVEMENTS, C.DIFFICULTY, Contracts.KINDS, Events.LIST, Auto.AREAS,
		Cloud.TRADES, Ops.PLANS, Net.LINKS, Chips.PARTS.focus, Chips.PARTS.area, Chips.PARTS.node, Chips.PARTS.clock, Chips.PARTS.memory, Tasks.KINDS, Stock.ASKS, Stock.OUTLOOK, Startups.KINDS, Promo.ADS, Promo.VENUES, Promo.CLAIMS, C.GPUS, Ai.SERVERS, Ai.NETS, Ai.SITES, Ai.DOMAINS, Ai.LICENCES, Ai.JOBS, Ai.ARCHS, Ai.CATEGORIES, Ai.METHODS, Ai.QUANTS, Ai.TIERS, Ai.SPEEDS, Ai.LIMITS, Ai.CAUSES, Ai.FIXES, Rnd.FUNDING, Build.ROOMS, Build.HOLES, Build.ITEMS, Build.BLUEPRINTS, Visits.LOOKS, Persona.TEMPERS, Facade.GLYPHS, Facade.PAGES, Facade.STYLES, Gazette.ANSWERS, Abode.GUESTS, Daughters.KINDS, Daughters.GOALS, Daughters.TRAITS, Nature.CHOICES]:
		for k in table:
			for f in ["name", "text", "does", "who", "field", "opens"]:
				if table[k].has(f):
					texts[table[k][f]] = true
	for list in [C.OFFICES, C.STAGES, C.ROUNDS, C.INVESTORS, C.RIVALS, C.GIANTS, Auto.LEVELS]:
		for x in list:
			for f in ["text", "about", "kind"]:
				if x.has(f):
					texts[x[f]] = true
	for x in Net.POPS + Net.SHIELDS:
		for f in ["name", "text"]:
			if x.has(f):
				texts[x[f]] = true
	for x in Cloud.LEVELS + Models.FAULTS:
		texts[x] = true
	for x in Abode.HOMES:
		texts[x.name] = true
		texts[x.text] = true
	for k in Persona.TEMPERS:
		for s in Persona.TEMPERS[k].hello: texts[s] = true
		for m in Persona.MOMENTS[k]: texts[m[0]] = true
		texts[Faces.SAMPLE[k]] = true
	for list in Abode.EVENINGS.values() + Daughters.ASKS.values() + [Visits.TALKS, Gazette.LETTERS, Gazette.CARTOONS.values(), Mask.SHAPES.values(), Mask.EYES.values(), Mask.MOUTHS.values(), Mask.EXTRAS.values(), Crowd.DOING.values()]:
		for s in list: texts[s] = true
	for g in Abode.GUESTS.values():
		texts[g.good] = true
		texts[g.bad] = true
	for s in Gazette.STORIES.values():
		for h in s.heads: texts[h] = true
		if s.text != "": texts[s.text] = true
	for d in Crisis.LIST.values():
		texts[d.name] = true
		texts[d.text] = true
		for o in d.options:
			texts[o.name] = true
			texts[o.text] = true
			if o.has("later"):
				texts[o.later[2]] = true
				texts[o.later[4]] = true
	for list in [C.OFFICES, C.STAGES, C.ROUNDS, Auto.LEVELS]:
		for x in list:
			texts[x.name] = true
			for u in x.get("unlocks", []):
				texts[u] = true
	for table in [C.SKILLS, C.METRICS, Fin.INCOME, Fin.COSTS, Fin.CAPITAL, Staff.GOALS, Rivals.BOARDS, Ai.LANGS, Ai.DIMS, Ai.MADE, Data.SCORES, Models.CLUSTER_LABELS, Models.ADVICE, Studio.STATES, Build.GROUPS, Crowd.DOING, Ops.WHAT, Site.SKY]:
		for k in table:
			texts[table[k]] = true
	for x in Site.TOOLS:
		texts[x[1]] = true
	for s in C.LEVELS + T.MONTHS + Auto.RISK + Rivals.PHASES.map(func(x): return x[1]):
		texts[s] = true
	for k in Events.CHOICES:
		for c in Events.CHOICES[k]:
			texts[c.name] = true
			texts[c.text] = true
	for e in Events.LIST.values():
		texts[e.name + ": " + e.text] = true
	# the parts that are newer than version 0.11 are read whole: every word in their tables that begins with a capital
	for f in ["race", "talk", "robots", "founder", "life", "abroad", "pacts", "nation", "arena", "alumni", "social", "guard", "style", "crew", "commons", "museum", "fund", "ways", "chronicle"]:
		var table: Dictionary = load("res://src/sim/%s.gd" % f).get_script_constant_map()
		for k in table:
			if not k in ["LANDS", "CITIES"]: # names of people and places
				_gather(table[k], texts)
	_gather(Look.NAMES, texts)
	_gather(Crisis.RACE, texts)
	_gather(Promo.ACTS, texts)
	for a in Promo.ACTS.values():
		for x in a.ways.values():
			texts[x.name] = true # some begin with a quotation mark
	_gather(Crisis.HACK, texts)
	_gather(C.SPINOFFS.map(func(d): return d.about), texts)
	# and every literal in the code that is shown
	var res := [RegEx.create_from_string("T\\.t\\(\"((?:[^\"\\\\]|\\\\.)*)\""), RegEx.create_from_string("return \"([A-Z][^\"]*[.!?])\""), RegEx.create_from_string("(?:news|timeline|note|_say|log_entry|add\\.call)\\([^\"\\n]*(?:\"\\w+\", )?\"([^\"]{4,})\""), RegEx.create_from_string("Ui\\.\\w+\\([^\"\\n]*\"([A-Z][^\"]{1,})\"")]
	res.append(RegEx.create_from_string("\"=([A-Z][^\"{%]+)\"")) # names that are kept in English and translated when shown
	res.append(RegEx.create_from_string("Ui\\.(?:button|chip|strong|title|text|soft|para|section|field|meter|check)\\(\"([^\"]+)\""))
	res.append(RegEx.create_from_string("(?:_press\\([^\"\\n]*\"\\w+\", |_line\\(|_supply\\()\"([^\"]+)\""))
	res.append(RegEx.create_from_string("(?:Ui\\.\\w+|T\\.t)\\([^\"\\n]*\"[^\"\\n]+\" if [^\"\\n]+ else \"([^\"\\n]+)\""))
	for dir in ["res://src/sim", "res://src/core", "res://src/world", "res://src/ui", "res://src/ui/screens"]:
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".gd"):
				var code := FileAccess.get_file_as_string(dir + "/" + f)
				for r in res:
					for m in r.search_all(code):
						texts[m.get_string(1).c_unescape()] = true
	var literal := RegEx.create_from_string("\"((?:[^\"\\\\]|\\\\.)*)\"")
	var sentence := RegEx.create_from_string("^[A-Z{][^_]* [^_]*$")
	for f in DirAccess.get_files_at("res://src/sim"):
		if f.ends_with(".gd") and f != "content.gd":
			for line in FileAccess.get_file_as_string("res://src/sim/" + f).split("\n"):
				if not line.strip_edges().begins_with("#") and not line.contains("const CLIENTS") and not line.contains("const PUBLIC") and not line.contains("const SELLERS"):
					for m in literal.search_all(line):
						if sentence.search(m.get_string(1)):
							texts[m.get_string(1).c_unescape()] = true
	for f in ["crowd.gd", "builder.gd", "world_view.gd"]:
		for line in FileAccess.get_file_as_string("res://src/world/" + f).split("\n"):
			if not line.strip_edges().begins_with("#") and not line.contains("var key := "):
				for m in literal.search_all(line):
					if sentence.search(m.get_string(1)):
						texts[m.get_string(1).c_unescape()] = true
	# in the interface, every literal that reads like words is something people see
	var letters := RegEx.create_from_string("[a-z]{3}")
	var short := RegEx.create_from_string("^[A-Z][a-z]+( [a-z]+)*[.?!]?$") # You, Cup, Let it be
	for dir in ["res://src/ui", "res://src/ui/screens"]:
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".gd"):
				for line in FileAccess.get_file_as_string(dir + "/" + f).split("\n"):
					if line.strip_edges().begins_with("#") or line.contains("t.set_") or line.contains("_font(["):
						continue
					for m in literal.search_all(line):
						var x: String = m.get_string(1).c_unescape()
						if (letters.search(x) or short.search(x)) and (x.contains(" ") or x.contains("{")) and not x.contains("%s") and not x in ["Northlight AI", "Kestane Desk", "%d ms"]:
							texts[x] = true
	# and so is a single word that begins with a capital
	var word := RegEx.create_from_string("\"([A-Z][a-z]{1,}[.]?)\"")
	var where := Array(DirAccess.get_files_at("res://src/ui/screens")).map(func(f): return "res://src/ui/screens/" + f) + Array(DirAccess.get_files_at("res://src/ui")).map(func(f): return "res://src/ui/" + f) + ["res://src/sim/story.gd", "res://src/sim/progress.gd"]
	for f in where:
		if f.ends_with(".gd"):
			for m in word.search_all(FileAccess.get_file_as_string(f)):
				if not m.get_string(1) in ["Kestane", "Center", "Label", "Button", "Panel", "Inter", "Ubuntu", "Arial"]:
					texts[m.get_string(1)] = true
	# labels at the start of a list: figures, table heads, chart names
	var label := RegEx.create_from_string("\\[\"([A-Z][a-z][^\"]*)\",|\"name\": \"([A-Z][a-z][^\"]*)\"")
	for dir in ["res://src/ui", "res://src/ui/screens"]:
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".gd") and f != "ui.gd":
				for m in label.search_all(FileAccess.get_file_as_string(dir + "/" + f)):
					texts[m.get_string(1) + m.get_string(2)] = true
	for k in ["auto", "world", "alert", "rivals", "models", "hosting", "/SyberAI Tycoon"]:
		texts.erase(k)
	for k in Gazette.STORIES.keys() + ["machines", "force", "Georgia", "Cambria", "Noto Serif", "Liberation Serif", "Times New Roman", "Sybi", "Momo", "Nubo", "Pixl", "Luma", "Bibo", "Tavi", "Zuzu"]: # keys, fonts and names
		texts.erase(k)
	for list in Daughters.NAMES.values():
		for k in list: texts.erase(k)
	for k in texts.keys():
		if k.ends_with("\\"): texts.erase(k) # half of a sentence with quotation marks in it; the whole one is checked too
	for k in ["Company performance", "Product quality", "Model capability", "Revenue", "Market potential", "Team quality", "Research progress", "Competitive position", "Founder", "Employees", "Engineering", "Training", "Evaluation"]:
		texts[k] = true
	for m in Staff.MOODS:
		texts[m.capitalize()] = true
	var lost := []
	for s in texts:
		if (letters.search(s) or short.search(s)) and not s.contains("%s") and not s in ["Northlight AI", "Kestane", "Kestane Desk"] and not T.table.has(s):
			lost.append(s)
	if lost and OS.get_cmdline_user_args().has("--lost"):
		FileAccess.open(Game.data_dir + "/lost.json", FileAccess.WRITE).store_string(JSON.stringify(lost, "\n"))
	ok(lost.is_empty(), "%d texts have no Turkish" % lost.size())
	if lost:
		var out := FileAccess.open(Game.data_dir + "/missing-tr.json", FileAccess.WRITE)
		out.store_string(JSON.stringify(lost, "\n"))
	var hole := RegEx.create_from_string("\\{\\w+\\}")
	for k in T.table:
		var a := hole.search_all(k).map(func(m): return m.get_string())
		var b := hole.search_all(T.table[k]).map(func(m): return m.get_string())
		a.sort()
		b.sort()
		ok(a == b, "the same {values} in both languages: " + k)
	T.use("en")

func _gather(v: Variant, texts: Dictionary) -> void:
	if v is Dictionary:
		for x in v.values():
			_gather(x, texts)
	elif v is Array:
		for x in v:
			_gather(x, texts)
	elif v is String and v.length() > 2 and (v[0] != v[0].to_lower() or v.contains(" ")):
		texts[v] = true

func test_stages() -> void:
	var w := fresh(1)
	var when := {}
	for i in 1100:
		World.tick(w)
		if int(w.day) % 7 == 1:
			Bot.week(w)
		if not when.has(int(w.co.stage)):
			when[int(w.co.stage)] = int(w.day)
	ok(when.size() >= 4, "good play climbs the stages: %s" % when)
	ok(w.depts.support.open and w.depts.legal.open, "a stage opens departments")
	ok(World.validate(w) == "", "three years later the game is still whole: " + World.validate(w))
