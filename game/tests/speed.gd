extends Node
## How long each system takes per day in a large company.
func _ready() -> void:
	var w := World.create({"name": "Speed", "seed": 5})
	w.co.stage = 5
	w.infra.office = 4
	w.campus = Campus.shell(4, 420, 200, 6)
	Campus.settle(w)
	for d in w.depts.values(): d.open = true
	var roles := C.ROLES.keys().filter(func(r): return r != "ceo" and not C.ROLES[r].get("chief", false))
	for i in 400: w.staff.append(Staff.make_person(w, roles[i % roles.size()], 1 + i % 3))
	Staff.recount(w)
	w.rnd.done = C.TOPICS.keys()
	for s in C.SEGMENTS:
		w.models.append({"id": World.id(w), "name": "M", "version": "1.0", "size": "small", "focus": s, "parent": 0, "capability": 70.0, "retired": false, "topics": [], "day": 0})
		w.products.append({"id": World.id(w), "name": s, "kind": "api", "segment": s, "model": w.models[-1].id, "pricing": "subscription", "price": C.SEGMENTS[s].price, "stage": "live", "ux": 60.0, "customers": 5000.0, "satisfaction": 60.0, "awareness": 0.5, "month_added": 0.0, "month_lost": 0.0, "history": [], "added": 0.0, "lost": 0.0, "churn": 0.0, "conversion": 0.0, "usage": 0.0, "quota": 0.2, "collect": false, "rep": 50.0, "month_tokens": 0.0, "month_requests": 0.0, "month_income": 0.0, "tokens": 0.0, "requests": 0.0, "income": 0.0, "models": []})
	for m in w.models: Hosting.deploy(w, int(m.id))
	w.infra.gpus = {"k4": 400, "condor": 900, "condor_xl": 1200}
	w.infra.servers = {"pod": 60}
	w.infra.cloud = 5000.0
	for i in 12: Data.add(w, "D%d" % i, "buy", 900.0, {"web": 1.0}, {"en": 1.0}, {"accuracy": 60.0, "diversity": 60.0, "clean": 60.0, "labels": 60.0}, "licensed", 0.0)
	for x in [["one whole day", World.tick], ["data", Data.daily], ["models", Models.daily], ["hosting", Hosting.daily], ["division", Infra.split], ["hardware week", Infra.weekly], ["design", func(x): Models.evaluate(x, Models.design(x))], ["staff", Staff.daily], ["rnd", Rnd.daily], ["products", Products.daily], ["market", Market.daily], ["contracts", Contracts.daily], ["finance", Fin.daily], ["stage", Progress.check_stage], ["unlock", Auto.check_unlock], ["rivals week", Rivals.weekly], ["auto think", Auto.think], ["problems", Auto.problems], ["month", Rivals.monthly], ["race", Race.daily], ["robots", Robots.daily], ["founder", Founder.daily], ["life", Life.daily], ["abroad", Abroad.daily], ["pacts", Pacts.daily], ["nation", Nation.daily], ["arena", Arena.daily], ["desks", func(x): Life.desks(x)], ["perk", func(x): Founder.fx(x, "rp")], ["law", func(x): World.mod(x, "wages")]]:
		var t := Time.get_ticks_usec()
		for i in 30: x[1].call(w)
		print("%-12s %.2f ms" % [x[0], (Time.get_ticks_usec() - t) / 30000.0])
	get_tree().quit()
