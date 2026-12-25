class_name Screens
extends RefCounted
## Finds the screen to show, and the small parts several screens share.

static func build(app: App, w: Dictionary, screen: String, arg: Variant) -> Control:
	match screen:
		"home": return Home.dashboard(app, w)
		"progress": return Home.progress(app, w)
		"news": return Home.news(app, w)
		"depts": return People.departments(app, w)
		"dept": return People.department(app, w, arg)
		"people": return People.employees(app, w)
		"person": return People.person(app, w, arg)
		"hiring": return People.hiring(app, w)
		"research": return Lab.research(app, w)
		"hardware": return Lab.hardware(app, w)
		"energy": return Volt.energy(app, w)
		"cloud": return Estate.cloud(app, w)
		"net": return Wires.net(app, w)
		"chips": return Fab.chips(app, w)
		"race": return Finale.race(app, w)
		"robots": return Workshop.robots(app, w)
		"founder": return You.founder(app, w)
		"life": return Everyday.life(app, w)
		"pacts": return Treaty.pacts(app, w)
		"state": return Assembly.state(app, w)
		"arena": return Ring.arena(app, w)
		"former": return Reunion.former(app, w)
		"social": return Feed.social(app, w)
		"guard": return Bastion.guard(app, w)
		"crew": return Colleagues.crew(app, w)
		"ways": return Colleagues.ways(app, w)
		"commons": return Giving.commons(app, w)
		"museum": return Giving.museum(app, w)
		"fund": return Giving.fund(app, w)
		"paper": return Press.paper(app, w)
		"abode": return Nest.abode(app, w)
		"daughters": return Kin.daughters(app, w)
		"nature": return Kin.nature(app, w)
		"globe": return Earth.globe(app, w)
		"persona": return Faces.persona(app, w)
		"look": return Faces.design(app, w, int(arg))
		"stats": return Almanac.stats(app, w)
		"talk": return Chat.talk(app, w, int(arg))
		"story": return Finale.story(app, w)
		"promo": return Showroom.marketing(app, w)
		"stock": return Exchange.stock(app, w)
		"startups": return Exchange.startups(app, w)
		"ops": return Estate.ops(app, w)
		"data": return Lab.data(app, w)
		"models": return Studio.models(app, w)
		"design": return Studio.design(app, w)
		"training": return Studio.training(app, w)
		"registry": return Studio.registry(app, w)
		"model": return Studio.model(app, w, int(arg))
		"bench": return Studio.bench(app, w)
		"hosting": return Service.hosting(app, w)
		"shop": return Service.shop(app, w)
		"products": return Work.products(app, w)
		"contracts": return Work.contracts(app, w)
		"infra": return Work.infra(app, w)
		"market": return Outside.market(app, w)
		"rivals": return Outside.rivals(app, w)
		"rival": return Outside.rival(app, w, arg)
		"world": return Outside.events(app, w)
		"finance": return Money.finance(app, w)
		"investors": return Money.investors(app, w)
		"autonomy": return Money.autonomy(app, w)
	return Home.dashboard(app, w)

static func head(name: String, about := "", actions := [], vars := {}) -> Control:
	var left := Ui.col([Ui.title(name, vars, 27)], 2)
	if about != "":
		left.add_child(Ui.soft(about, vars))
	for a in actions:
		a.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return Ui.row([left] + actions, 10)

static func names(table: Dictionary, field := "name") -> Dictionary:
	var out := {}
	for k in table:
		out[k] = table[k][field]
	return out

static func month_labels(list: Array) -> Array:
	return list.map(func(r): return T.month(int(r.day)))

static func one(name: String, points: Array, color := Ui.SERIES[0]) -> Array:
	return [{"name": name, "points": points, "color": color}]

static func news_line(n: Dictionary) -> Control:
	var l := Ui.para(n.text, n.vars, 14)
	var d := Ui.text(T.day(int(n.day)), {}, 13, Ui.SOFT)
	d.custom_minimum_size.x = 118
	d.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	return Ui.row([d, l], 10)

static func two(a: Control, b: Control, ratio := 1.0) -> Control:
	return Ui.row([Ui.grow(a, ratio), Ui.grow(b)], 16)

## A part of a page that says something else while there is nothing in it.
static func listed(name: String, rows: Array, none: String) -> Control:
	return Ui.section(name, rows if rows else [Ui.soft(none)])
