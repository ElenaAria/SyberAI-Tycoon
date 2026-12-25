class_name Menu
extends PanelContainer
## The bar at the lower edge: the building, seven groups of pages, and the
## pages the player keeps. A group opens a sheet of cards, each with its page
## and one figure from it. Above an open page, tabs lead to the others of its
## group. A number on a group says how many things there wait for the player.

## Other words somebody may look for a page with.
const WORDS := {
	"campus": "office build room furniture garage walls", "home": "overview start figures", "progress": "stage achievements goals ending", "news": "messages what happened", "stats": "charts figures history compare records",
	"founder": "me skills character rest holiday", "depts": "teams managers budget", "people": "staff salary training", "crew": "models machines colleagues automatic", "ways": "bus metro station drones parking commute", "life": "cat party friends perks", "hiring": "applicants jobs interview", "museum": "visitors exhibits history", "former": "alumni left quit",
	"hardware": "cards servers racks computing rent", "energy": "electricity heat cooling solar battery contract", "ops": "repairs technicians maintenance", "cloud": "tenants racks rent certificate", "net": "cables distance latency shield", "chips": "design wafer own",
	"research": "topics laboratory science", "data": "datasets texts pictures licences", "models": "train new version design", "training": "loss runs", "registry": "history versions talk", "bench": "tests scores compare", "arena": "cup match", "commons": "free licence stars community",
	"products": "price customers sell launch", "shop": "income tokens subscriptions", "promo": "advertising campaign stage show brand", "social": "posts followers replies comments", "fund": "donate school clinic forest charity", "robots": "factory workshop", "hosting": "services outage servers", "contracts": "clients offers deadline", "market": "share demand", "rivals": "competitors startups pacts patents", "state": "laws elections government", "world": "events crisis", "guard": "security hackers spies mole attack",
	"paper": "newspaper weekly headlines letters cartoon",
	"abode": "house flat villa private furniture bed dinner guests purse bonus",
	"daughters": "subsidiary studio games school film satellites director",
	"nature": "earthquake flood water insurance drill safety",
	"globe": "earth map satellites places offices",
	"persona": "face mascot voice temper toys figure",
	"finance": "money loan tax cash bank ledger", "investors": "shares round stock exchange dividend", "infra": "move building region branch land", "autonomy": "automatic helpers permissions",
}
const COLORS := {"Building": "f28d35", "Company": "4f9bf0", "Team": "e27fa6", "Models": "9d8bf2", "Business": "f2a03d", "Infrastructure": "2fb8a0", "Money": "d9ae3c", "World": "55b6dc"}
const ICONS := {"Building": "campus", "Company": "home", "Team": "people", "Models": "research", "Business": "products", "Infrastructure": "hardware", "Money": "finance", "World": "globe"}
const PINS := 5

var app: App
var sheet: Control # the open cards, or null
var tabs: HFlowContainer # above the page
var open_group := ""
var _row: HBoxContainer
var _buttons := {} # group -> button
var _pages := {} # page -> its card or tab, while it can be seen
var _key := ""
var _calls := {}

func _init(app_: App) -> void:
	app = app_
	var s := Ui.box(Color(Ui.NAV, 0.97), 18, Ui.EDGE, Vector2(8, 6))
	s.shadow_color = Color(0, 0, 0, 0.4)
	s.shadow_size = 14
	s.shadow_offset = Vector2(0, 4)
	add_theme_stylebox_override("panel", s)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_row = Ui.row([], 2)
	_row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(_row)
	tabs = HFlowContainer.new()
	tabs.add_theme_constant_override("h_separation", 4)
	tabs.add_theme_constant_override("v_separation", 0)
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL

func _ready() -> void:
	refresh()

# ---------- which pages ----------

static func title(id: String) -> String:
	for g in App.NAV:
		for it in g[1]:
			if it[0] == id:
				return it[1]
	return id

static func group_of(id: String) -> String:
	for g in App.NAV:
		for it in g[1]:
			if it[0] == id:
				return g[0]
	return ""

static func state(w: Dictionary) -> Dictionary:
	return w.get_or_add("menu", {"seen": [], "open": []})

## Is this page good for something in this company? What was open once stays open.
static func useful(w: Dictionary, id: String) -> bool:
	if id in state(w).open:
		return true
	var stage := int(w.co.stage)
	match id:
		"life": return w.staff.size() >= 3 or not w.get("life", {}).get("cat", {}).is_empty()
		"depts", "autonomy": return w.staff.size() >= 4 or stage >= 1
		"former": return not w.get("alumni", []).is_empty()
		"energy": return Infra.cards(w) > 0 or not w.infra.sites.is_empty() or stage >= 1
		"ops": return Infra.cards(w) >= 8 or not w.infra.sites.is_empty() or stage >= 2
		"cloud", "net": return stage >= 2 or not w.infra.sites.is_empty()
		"chips": return stage >= Chips.STAGE
		"training": return not w.runs.is_empty() or not w.models.is_empty() or not w.programs.is_empty()
		"registry", "bench", "arena", "shop", "hosting": return not w.models.is_empty()
		"promo", "social": return not w.products.is_empty()
		"robots": return stage >= Robots.STAGE and not Robots.open_kinds(w).is_empty() or not w.robots.made.is_empty()
		"state": return stage >= 1
		"stats": return w.get("chronicle", {}).get("rows", []).size() > 1
		"museum": return stage >= 1 and int(w.day) > 200 or Museum.open(w)
		"crew": return not Crew.models(w).is_empty() or not w.get("crew", {}).get("teams", []).is_empty()
		"ways": return w.staff.size() >= 12 or stage >= 1
		"paper": return not w.get("gazette", {}).get("issues", []).is_empty()
		"daughters": return stage >= Daughters.STAGE
		"nature": return stage >= 1 or not w.get("nature", {}).get("log", []).is_empty()
		"globe": return stage >= 1 or w.infra.regions.size() > 1
		"persona": return not w.models.is_empty()
		"commons": return not w.models.is_empty() and Era.year >= Commons.YEAR
		"fund": return stage >= 1 or w.get("fund", {}).get("open", false)
		"guard": return stage >= 1 or not w.models.is_empty()
	return true

func _visible(id: String) -> bool:
	return Game.settings.get("all_pages", false) or useful(Game.w, id) or app._on(id)

## What waits for the player, by page. Only things that get worse or are lost without them.
static func calls(w: Dictionary) -> Dictionary:
	var out := {}
	var n: int = w.outages.filter(func(o): return o.state == "open").size()
	if n: out["hosting"] = n
	n = Ops.of(w).jobs.filter(func(j): return int(j.who) == 0).size()
	if n: out["ops"] = n
	n = w.events.filter(func(e): return e.get("choice", "") != "" and not e.get("decided", false)).size() + (0 if Crisis.of(w).open.is_empty() else 1)
	if n: out["world"] = n
	n = w.get("daughters", {}).get("list", []).filter(func(d): return not d.ask.is_empty() or int(d.red) > 0).size()
	if n: out["daughters"] = n
	var o: Dictionary = w.get("nature", {})
	if o and o.warn and o.warn.get("how", "") == "": out["nature"] = 1
	if w.rnd.active == "" and w.rnd.queue.is_empty() and Rnd.choice(w): out["research"] = 1
	if w.has("founder") and Founder.points(w) > 0: out["founder"] = 1 # one thing to do, however many points there are
	return out

## One figure from a page, short enough for its card.
static func line(w: Dictionary, id: String) -> String:
	var live := Products.live(w)
	match id:
		"home": return T.money(w.co.valuation)
		"progress": return T.t(C.STAGES[int(w.co.stage)].name)
		"stats": return T.t("{n} months", {"n": w.get("chronicle", {}).get("rows", []).size()})
		"founder": return T.t("Energy {n}", {"n": T.dec(w.founder.energy, 0)})
		"abode": return T.t(Abode.HOMES[int(w.abode.size)].name)
		"infra": return T.t(Infra.office(w).name)
		"museum": return T.t("{n} visitors a month", {"n": T.num(Museum.visitors(w))}) if Museum.open(w) else T.t("not built yet")
		"autonomy": return T.t(Auto.LEVELS[int(w.auto.level)].name)
		"depts": return T.t("{n} departments", {"n": w.depts.values().filter(func(d): return d.open).size()})
		"people": return T.t("{n} people", {"n": w.staff.size()})
		"hiring": return T.t("{n} applications", {"n": w.candidates.size()})
		"crew": return T.t("{n} copies at work", {"n": Crew.copies(w)})
		"life": return w.life.cat.name if w.get("life", {}).get("cat", {}) else T.t("Parties, perks and friends")
		"ways": return T.t("{n} minutes to work", {"n": roundi(Ways.minutes(w))})
		"former": return T.t("{n} people", {"n": w.alumni.size()})
		"research": return T.t(C.TOPICS[w.rnd.active].name) if w.rnd.active != "" else T.t("Nothing chosen")
		"data": return T.t("{n} datasets", {"n": w.datasets.filter(func(d): return not d.get("archived", false)).size()})
		"models": return T.t("{n} in work", {"n": w.programs.size()}) if w.programs else T.t("Nothing in work")
		"training": return T.t("{n} runs so far", {"n": w.runs.size()})
		"registry": return T.t("{n} versions", {"n": w.models.size()})
		"bench": return T.t("Best model: {n}", {"n": T.dec(Rnd.best_capability(w), 0)})
		"persona": return w.persona.name if Persona.active(w) else T.t("No face yet")
		"commons": return T.t("{n} stars", {"n": T.short(Commons.stars(w))})
		"arena": return T.t("{n} cups", {"n": Arena.of(w).get("won", 0)})
		"products": return T.t("{n} on sale", {"n": live.size()})
		"shop": return T.t("{n} a month", {"n": T.money(Products.mrr(w))})
		"contracts": return T.t("{n} offers", {"n": w.contracts.filter(func(c): return c.stage == "offer").size()})
		"hosting": return T.t("{n} services", {"n": w.deployments.size()})
		"promo": return T.t("Brand {n}", {"n": T.dec(Promo.brand(w), 0)})
		"social": return T.t("Mood {n}", {"n": T.dec(Social.of(w).mood, 0)})
		"robots": return T.t("{n} kinds", {"n": w.robots.made.size()})
		"daughters": return T.t("{n} companies", {"n": w.daughters.list.size()})
		"hardware": return T.t("{n} cards", {"n": T.num(Infra.cards(w))})
		"energy": return T.degrees(Energy.state(w).temp)
		"ops": return T.t("{n} repairs", {"n": Ops.of(w).jobs.size()})
		"cloud": return T.t("{n} tenants", {"n": Cloud.of(w).tenants.size()})
		"net": return "%d ms" % roundi(Net.average(w))
		"chips": return T.t("{n} designs", {"n": Chips.of(w).made.size()})
		"nature": return T.t("insured") if w.nature.insured else T.t("not insured")
		"finance": return T.money(w.fin.cash)
		"investors": return T.t("You own {n}", {"n": T.pct(Invest.founder(w))})
		"fund": return w.fund.name if w.fund.open else T.t("not founded")
		"globe": return T.t("{n} regions", {"n": w.infra.regions.size()})
		"market": return T.t("{n} of the market", {"n": T.pct(Market.player_share(w), 1)})
		"rivals": return T.t("{n} rivals", {"n": w.rivals.filter(func(r): return r.alive).size()})
		"paper": return T.t("No. {n}", {"n": int(w.gazette.n)})
		"news": return T.day(int(w.news[0].day)) if w.news else ""
		"world": return T.t("{n} going on", {"n": w.events.size()})
		"state": return T.t("Laws and elections")
		"guard": return T.t("{n} stopped", {"n": T.pct(Guard.wall(w))})
	return ""

# ---------- the bar ----------

## New pages were opened, or the player went somewhere: the bar follows.
func refresh() -> void:
	if not Game.running():
		return
	var w := Game.w
	var m := state(w)
	var fresh: bool = m.open.is_empty()
	var shown := []
	for g in App.NAV:
		for it in g[1]:
			if useful(w, it[0]):
				if not it[0] in m.open:
					m.open.append(it[0])
					if fresh: # nothing is new on the first look
						m.seen.append(it[0])
			if _visible(it[0]):
				shown.append(it[0])
			if app._on(it[0]) and not it[0] in m.seen:
				m.seen.append(it[0])
	_calls = calls(w)
	var key := str([shown, Game.settings.get("stars", []), T.lang, app.screen, app.size.x < 1240.0])
	if key != _key:
		_key = key
		_fill(shown)
		_fill_tabs(shown)
		if sheet != null:
			_open(open_group)
	for b in _buttons.values():
		b.queue_redraw()

func _fill(shown: Array) -> void:
	for c in _row.get_children():
		_row.remove_child(c)
		c.queue_free()
	_buttons = {}
	for g in App.NAV:
		if g[1].any(func(it): return it[0] in shown):
			_buttons[g[0]] = _button(g[0])
			_row.add_child(_buttons[g[0]])
	var stars: Array = Game.settings.get("stars", []).filter(func(k): return title(k) != k).slice(0, PINS)
	if stars:
		var line_ := ColorRect.new()
		line_.color = Ui.EDGE
		line_.custom_minimum_size = Vector2(1, 34)
		line_.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_row.add_child(line_)
		for k in stars:
			_row.add_child(_pin(k))

func _flat(b: Button, radius := 12) -> void:
	for x in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(x, Ui.box(Color.TRANSPARENT, radius, Color.TRANSPARENT, Vector2.ZERO))
	b.add_theme_stylebox_override("focus", Ui.box(Color.TRANSPARENT, radius, Ui.ACCENT, Vector2.ZERO, 1))

## One of the groups: its picture, its name, and whether something waits there.
func _button(group: String) -> Button:
	var b := Button.new()
	var tight: bool = app.size.x < 1240.0
	b.custom_minimum_size = Vector2(84 if tight else 98, 56)
	b.set_meta("group", group)
	b.focus_mode = Control.FOCUS_NONE
	_flat(b)
	var tint := Color(COLORS[group])
	b.pressed.connect(func():
		if group == "Building":
			close()
			app.go("campus")
		elif open_group == group:
			close()
		else:
			_open(group))
	b.mouse_entered.connect(func(): # once a sheet is open, the pointer is enough to look at the next one
		b.queue_redraw()
		if sheet != null and group != "Building" and group != open_group:
			_open(group))
	b.mouse_exited.connect(b.queue_redraw)
	b.draw.connect(func():
		var here: bool = group_of(app.section()) == group
		var on: bool = here or open_group == group
		var r := Rect2(Vector2.ZERO, b.size)
		if on or b.is_hovered():
			b.draw_style_box(Ui.box(Color(tint, 0.17 if on else 0.08), 12, Color.TRANSPARENT, Vector2.ZERO), r)
		if here:
			b.draw_style_box(Ui.box(tint, 2, Color.TRANSPARENT, Vector2.ZERO), Rect2(b.size.x / 2.0 - 13, b.size.y - 4, 26, 3))
		Icons.draw(b, ICONS[group], Vector2(b.size.x / 2.0 - 12, 6), 24.0, tint.lightened(0.15) if on or b.is_hovered() else Color("9fb0c3"), 1.7)
		var name := T.t(group)
		var f := Ui.bold
		var s := 13 if f.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x < b.size.x - 6 else 11
		var wide := f.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x
		b.draw_string(f, Vector2((b.size.x - wide) / 2.0, 45), name, HORIZONTAL_ALIGNMENT_LEFT, -1, s, Ui.INK if on or b.is_hovered() else Color("b4c1d0"))
		var n := _waiting(group)
		if n > 0:
			_badge(b, Vector2(b.size.x / 2.0 + 17, 11), n)
		elif _fresh(group):
			b.draw_circle(Vector2(b.size.x / 2.0 + 16, 10), 3.5, tint, true, -1.0, true))
	return b

static func _badge(b: Control, at: Vector2, n: int) -> void:
	var s := str(mini(n, 99))
	var wide := maxf(17.0, Ui.bold.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 9.0)
	b.draw_style_box(Ui.box(Color("e0463c"), 9, Color.TRANSPARENT, Vector2.ZERO), Rect2(at - Vector2(wide / 2.0, 8.5), Vector2(wide, 17)))
	b.draw_string(Ui.bold, at + Vector2(-Ui.bold.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x / 2.0, 4.0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.WHITE)

func _waiting(group: String) -> int:
	var n := 0
	for g in App.NAV:
		if g[0] == group:
			for it in g[1]:
				n += int(_calls.get(it[0], 0))
	return n

## A page nobody has looked at yet.
func _fresh(group: String) -> bool:
	var m := state(Game.w)
	for g in App.NAV:
		if g[0] == group:
			return g[1].any(func(it): return it[0] in m.open and not it[0] in m.seen)
	return false

## A page the player keeps in the bar.
func _pin(id: String) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(46, 46)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.tooltip_text = T.t(title(id))
	b.focus_mode = Control.FOCUS_NONE
	_flat(b, 11)
	var tint := Color(COLORS[group_of(id)])
	b.pressed.connect(func(): close(); app.go(id))
	b.gui_input.connect(_right_click.bind(b, id))
	b.mouse_entered.connect(b.queue_redraw)
	b.mouse_exited.connect(b.queue_redraw)
	b.draw.connect(func():
		var on := app._on(id)
		if on or b.is_hovered():
			b.draw_style_box(Ui.box(Color(tint, 0.2 if on else 0.1), 11, Color.TRANSPARENT, Vector2.ZERO), Rect2(Vector2.ZERO, b.size))
		Icons.draw(b, id, Vector2(13, 13), 20.0, tint.lightened(0.15) if on else Color("9fb0c3"), 1.6)
		if _calls.has(id): _badge(b, Vector2(35, 11), _calls[id]))
	return b

func _right_click(e: InputEvent, b: Control, id: String) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT:
		star(id)
		b.accept_event()

## Keeps a page in the bar, or lets it go.
func star(id: String) -> void:
	if title(id) == id:
		return
	var s: Array = Game.settings.get_or_add("stars", [])
	if id in s:
		s.erase(id)
	else:
		s.append(id)
		if s.size() > PINS:
			s.pop_front()
	Game.save_settings()
	refresh()

# ---------- the sheet of cards ----------

func close() -> void:
	if sheet != null:
		sheet.queue_free()
		sheet = null
	open_group = ""
	_pages = {}
	for b in _buttons.values():
		b.queue_redraw()

func _open(group: String) -> void:
	if sheet != null:
		sheet.queue_free()
	open_group = group
	_pages = {}
	var w := Game.w
	sheet = Control.new() # between the top and the bar, which both stay awake: a click beside the cards closes them
	sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	sheet.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: close())
	sheet.z_index = 8
	var cards := []
	var later := 0
	for g in App.NAV:
		if g[0] == group:
			for it in g[1]:
				if _visible(it[0]):
					_pages[it[0]] = _card(w, it[0], Color(COLORS[group]))
					cards.append(_pages[it[0]])
				else:
					later += 1
	var grid := GridContainer.new()
	grid.columns = 3 if cards.size() > 4 else 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	for c in cards:
		grid.add_child(c)
	var rows := [Ui.row([Ui.grow(Ui.text(group, {}, 17, Ui.INK, Ui.head)), _right(Ui.soft("A right click keeps a page in the bar.", {}, 12))], 12), grid]
	if later > 0 or Game.settings.get("all_pages", false):
		var b := Ui.button("", func():
			Game.settings["all_pages"] = not Game.settings.get("all_pages", false)
			Game.save_settings()
			refresh()
			_open(group), "link")
		b.text = T.t("Show {n} more pages", {"n": later}) if later else T.t("Show only useful pages")
		b.tooltip_text = T.t("They become useful when the company is larger.")
		b.add_theme_font_size_override("font_size", 13)
		rows.append(b)
	var p := PanelContainer.new()
	var s := Ui.box(Color(Ui.NAV, 0.985), 16, Ui.EDGE, Vector2(18, 16))
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_size = 22
	p.add_theme_stylebox_override("panel", s)
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.add_child(Ui.col(rows, 12))
	sheet.add_child(p)
	app.add_child(sheet)
	var place := func():
		if not is_instance_valid(p) or not _buttons.has(group): return
		var from: float = app._top.get_global_rect().end.y
		var to: float = app._bar.get_global_rect().position.y
		sheet.position = Vector2(0, from)
		sheet.size = Vector2(app.size.x, to - from)
		var size_ := p.get_combined_minimum_size()
		p.size = size_
		var mid: float = _buttons[group].get_global_rect().get_center().x
		p.position = Vector2(clampf(mid - size_.x / 2.0, 12.0, maxf(12.0, app.size.x - size_.x - 12.0)), sheet.size.y - size_.y - 6.0)
	place.call()
	p.minimum_size_changed.connect(place)
	p.modulate.a = 0.0
	var show_ := p.create_tween()
	show_.tween_property(p, "modulate:a", 1.0, 0.09)
	for b in _buttons.values():
		b.queue_redraw()

static func _right(l: Label) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return l

func _card(w: Dictionary, id: String, tint: Color) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(212, 58)
	b.set_meta("page", id)
	b.focus_mode = Control.FOCUS_NONE
	b.text = T.t(title(id)) # drawn below; here for whoever looks for the button by its name
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, Color.TRANSPARENT)
	b.clip_text = true
	for x in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(x, Ui.box(Color(tint, 0.16) if app._on(id) else (Ui.CARD if x == "normal" else Ui.RAISED), 11, Color(tint, 0.6) if app._on(id) or x == "hover" else Ui.LINE, Vector2(10, 8)))
	b.pressed.connect(func(): close(); app.go(id))
	b.gui_input.connect(_right_click.bind(b, id))
	var says := line(w, id)
	var starred: bool = id in Game.settings.get("stars", [])
	b.draw.connect(func():
		b.draw_style_box(Ui.box(Color(tint, 0.16), 10, Color.TRANSPARENT, Vector2.ZERO), Rect2(10, 10, 38, 38))
		Icons.draw(b, id, Vector2(18, 18), 22.0, tint.lightened(0.12), 1.7)
		var room := b.size.x - 68.0
		b.draw_string(Ui.bold, Vector2(58, 25), Menu.short(T.t(title(id)), Ui.bold, 14, room), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Ui.INK)
		b.draw_string(Ui.body, Vector2(58, 43), Menu.short(says, Ui.body, 12, room), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Ui.SOFT)
		if starred:
			_draw_star(b, Vector2(b.size.x - 13.0, b.size.y - 13.0))
		if _calls.has(id): _badge(b, Vector2(44, 13), _calls[id])
		elif not id in state(Game.w).seen: b.draw_circle(Vector2(45, 13), 4.0, Ui.ACCENT, true, -1.0, true))
	return b

## Cut with three dots where there is no room.
static func short(s: String, f: Font, size_: int, room: float) -> String:
	if f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_).x <= room:
		return s
	while s.length() > 1 and f.get_string_size(s + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, size_).x > room:
		s = s.left(-1)
	return s.strip_edges() + "…"

static func _draw_star(b: Control, at: Vector2) -> void:
	var p := PackedVector2Array()
	for i in 10:
		p.append(at + Vector2.UP.rotated(i * PI / 5.0) * (4.6 if i % 2 == 0 else 2.0))
	b.draw_colored_polygon(p, Ui.FAINT)

# ---------- the tabs above a page ----------

func _fill_tabs(shown: Array) -> void:
	for c in tabs.get_children():
		tabs.remove_child(c)
		c.queue_free()
	var group := group_of(app.section())
	tabs.visible = app.screen != "campus" and group != ""
	if not tabs.visible:
		return
	var tint := Color(COLORS[group])
	for g in App.NAV:
		if g[0] != group:
			continue
		for it in g[1]:
			if it[0] in shown:
				tabs.add_child(_tab(it[0], tint))

func _tab(id: String, tint: Color) -> Button:
	var b := Button.new()
	var on := app._on(id)
	b.text = T.t(title(id))
	b.set_meta("page", id)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 14)
	if on: b.add_theme_font_override("font", Ui.bold)
	for x in ["normal", "hover", "pressed"]:
		var s := Ui.box(Color.TRANSPARENT if x == "normal" or on else Ui.RAISED, 8, Color.TRANSPARENT, Vector2(12, 8))
		b.add_theme_stylebox_override(x, s)
	b.add_theme_stylebox_override("focus", Ui.box(Color.TRANSPARENT, 8, Color.TRANSPARENT, Vector2(12, 8)))
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, Ui.INK if on or c == "font_hover_color" else Ui.SOFT)
	b.pressed.connect(func(): app.go(id))
	b.gui_input.connect(_right_click.bind(b, id))
	b.draw.connect(func():
		if on: b.draw_style_box(Ui.box(tint, 2, Color.TRANSPARENT, Vector2.ZERO), Rect2(12, b.size.y - 3, b.size.x - 24, 3))
		elif _calls.has(id): _badge(b, Vector2(b.size.x - 6, 9), _calls[id])
		elif Game.running() and not id in state(Game.w).seen: b.draw_circle(Vector2(b.size.x - 6, 10), 3.0, tint, true, -1.0, true))
	return b

## What to press next to reach a page: its card, its tab, or its group.
func way(id: String) -> Control:
	if sheet != null and _pages.has(id):
		return _pages[id]
	for b in tabs.get_children():
		if tabs.is_visible_in_tree() and b.get_meta("page") == id:
			return b
	return _buttons.get(group_of(id))

# ---------- the search ----------

static func plain(s: String) -> String:
	s = s.to_lower()
	for x in [["ı", "i"], ["i̇", "i"], ["ş", "s"], ["ğ", "g"], ["ü", "u"], ["ö", "o"], ["ç", "c"], ["â", "a"], ["î", "i"], ["é", "e"]]:
		s = s.replace(x[0], x[1])
	return s

## What fits the words: [[text, page, argument]], the best first.
static func find(w: Dictionary, words: String) -> Array:
	var q := plain(words.strip_edges())
	if q == "":
		return []
	var best := []
	var good := []
	var fair := []
	for g in App.NAV:
		for it in g[1]:
			var name := plain(T.t(it[1]))
			var entry := [T.t(it[1]), it[0], null]
			if name.begins_with(q): best.append(entry)
			elif name.contains(q): good.append(entry)
			elif (" " + plain(T.t(WORDS.get(it[0], "")))).contains(" " + q): fair.append(entry)
	if q.length() >= 2:
		for list in [[w.staff, "person"], [w.models, "model"], [w.rivals, "rival"], [w.products, "products"]]:
			var n := 0
			for x in list[0]:
				var name: String = Models.full_name(x) if list[1] == "model" else x.name
				if n < 4 and (" " + plain(name)).contains(" " + q):
					n += 1
					(good if plain(name).begins_with(q) else fair).append([name, list[1], x.id if list[1] != "products" else null])
	return (best + good + fair).slice(0, 9)
