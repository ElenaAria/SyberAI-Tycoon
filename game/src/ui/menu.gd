class_name Menu
extends VBoxContainer
## The list of pages at the left. It begins short and grows with the company:
## a page appears when it is good for something. The search finds every page,
## also those that come later, and people, models, products and rivals.
## A click with the right button keeps a page at the top.

## Other words somebody may look for a page with.
const WORDS := {
	"campus": "office build room furniture garage walls", "home": "overview start figures", "progress": "stage achievements goals ending", "news": "messages what happened",
	"founder": "me skills character rest holiday", "depts": "teams managers budget", "people": "staff salary training", "tasks": "work jobs", "life": "cat party lunch home office morale", "hiring": "applicants vacancies jobs", "former": "left colleagues friends return",
	"hardware": "cards servers racks computing rent", "energy": "electricity heat cooling solar battery contract", "ops": "repairs technicians maintenance", "cloud": "tenants racks rent certificate", "net": "cables distance attacks shield", "chips": "design processor factory",
	"research": "topics laboratory science", "data": "datasets texts pictures licences", "models": "train new version design", "training": "loss runs", "registry": "history versions talk", "bench": "tests scores compare", "arena": "cup tournament",
	"products": "price customers sell launch", "shop": "income tokens subscriptions", "promo": "advertising campaign stage show brand", "social": "posts followers replies comments", "robots": "factory body workshop", "hosting": "services outage speed", "contracts": "clients orders deadline", "market": "demand prices share", "rivals": "competitors start-ups patents agreements", "state": "laws election tax government", "world": "events decisions", "guard": "hackers attack spies leak mole passwords",
	"finance": "money loan tax cash bank ledger", "investors": "shares round stock exchange dividend", "infra": "move building region branch land", "autonomy": "automatic helpers permissions",
}

var app: App
var search: LineEdit
var _list: VBoxContainer
var _found: VBoxContainer
var _key := ""
var _marked := ""
var _first := Callable()

func _init(app_: App) -> void:
	app = app_
	add_theme_constant_override("separation", 6)

func _ready() -> void:
	search = LineEdit.new()
	search.name = "Search"
	search.placeholder_text = T.t("Search (Ctrl+K)")
	search.clear_button_enabled = true
	search.add_theme_font_size_override("font_size", 13)
	search.text_changed.connect(func(_s): _look())
	search.text_submitted.connect(func(_s): if _first.is_valid(): _first.call())
	search.gui_input.connect(func(e):
		if e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
			clear()
			search.accept_event())
	add_child(search)
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var both := Ui.col([], 0)
	both.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_found = Ui.col([], 0)
	_found.visible = false
	_list = Ui.col([], 0)
	both.add_child(_found)
	both.add_child(_list)
	s.add_child(both)
	add_child(s)
	add_child(Ui.row([_link("Save", func(): Game.act(Game.save(), "The game is saved.")), _link("Settings", app.open_settings), _link("Leave", app._leave)], 2))
	refresh()

func clear() -> void:
	search.text = ""
	search.release_focus()
	_look()

# ---------- which pages ----------

static func title(id: String) -> String:
	for g in App.NAV:
		for it in g[1]:
			if it[0] == id:
				return it[1]
	return id

static func state(w: Dictionary) -> Dictionary:
	return w.get_or_add("menu", {"seen": [], "open": []})

## Is this page good for something in this company? What was open once stays open.
static func useful(w: Dictionary, id: String) -> bool:
	if id in state(w).open:
		return true
	var stage := int(w.co.stage)
	match id:
		"tasks", "life": return w.staff.size() >= 3 or not w.get("life", {}).get("cat", {}).is_empty()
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
		"guard": return stage >= 1 or not w.models.is_empty()
	return true

func _visible(id: String) -> bool:
	return Game.settings.get("all_pages", false) or useful(Game.w, id) or app._on(id)

## New pages were opened, or the player went somewhere: the list follows.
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
	var key := str([shown, Game.settings.get("stars", []), Game.settings.folded, T.lang])
	if key != _key:
		_key = key
		_marked = ""
		_fill(shown)
	if _marked != app.screen:
		_marked = app.screen
		mark()

func _fill(shown: Array) -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	app._nav = {}
	var stars: Array = Game.settings.get("stars", []).filter(func(k): return title(k) != k)
	if stars:
		_list.add_child(_head("Favourites"))
		for k in stars:
			_list.add_child(_page(k, false))
	var later := 0
	for g in App.NAV:
		var inside := Ui.col([], 0)
		for it in g[1]:
			if it[0] in shown:
				inside.add_child(_page(it[0], true))
			else:
				later += 1
		if inside.get_child_count() > 0:
			_list.add_child(Ui.gap(5))
			_list.add_child(_fold(g[0], inside))
			_list.add_child(inside)
	_list.add_child(Ui.gap(8))
	if later > 0 or Game.settings.get("all_pages", false):
		var b := _link("Show {n} more pages" if later else "Show only useful pages", func():
			Game.settings["all_pages"] = later > 0
			Game.save_settings()
			refresh())
		b.text = T.t("Show {n} more pages", {"n": later}) if later else T.t("Show only useful pages")
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.tooltip_text = T.t("They become useful when the company is larger.")
		_list.add_child(b)

# ---------- its lines ----------

func _page(id: String, main: bool, name := "") -> Button:
	var b := Button.new()
	b.text = T.t(title(id)) if name == "" else name
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.clip_text = true
	b.pressed.connect(func(): clear(); app.go(id))
	b.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT:
			star(id)
			b.accept_event())
	b.draw.connect(func():
		var on := app._on(id)
		Icons.draw(b, {"person": "people", "model": "registry", "rival": "rivals"}.get(id, id), Vector2(10, (b.size.y - 17.0) / 2.0), 17.0, Ui.ACCENT if on else Ui.SOFT, 1.5)
		if on:
			b.draw_rect(Rect2(b.size.x - 2.5, 3, 2.5, b.size.y - 6), Ui.ACCENT)
		elif main and Game.running() and not id in state(Game.w).seen:
			b.draw_circle(Vector2(b.size.x - 9.0, b.size.y / 2.0), 3.0, Ui.ACCENT)
		if not main and name == "":
			_draw_star(b, Vector2(b.size.x - 13.0, b.size.y / 2.0)))
	b.add_theme_font_size_override("font_size", 14)
	b.add_theme_stylebox_override("focus", Ui.box(Color.TRANSPARENT, 6, Ui.ACCENT, Vector2(10, 3), 1))
	if main:
		app._nav[id] = b
	b.set_meta("page", id)
	return b

static func _draw_star(b: Control, at: Vector2) -> void:
	var p := PackedVector2Array()
	for i in 10:
		p.append(at + Vector2.UP.rotated(i * PI / 5.0) * (4.6 if i % 2 == 0 else 2.0))
	b.draw_colored_polygon(p, Ui.FAINT)

## Keeps a page at the top, or lets it go.
func star(id: String) -> void:
	if title(id) == id:
		return
	var s: Array = Game.settings.get_or_add("stars", [])
	if id in s:
		s.erase(id)
	else:
		s.append(id)
	Game.save_settings()
	refresh()

func mark() -> void:
	for b in _list.find_children("*", "Button", true, false) + _found.find_children("*", "Button", true, false):
		if not b.has_meta("page"):
			continue
		var on := app._on(b.get_meta("page"))
		for x in ["normal", "hover", "pressed"]:
			var s := Ui.box(Color("2a1c12") if on else (Color.TRANSPARENT if x == "normal" else Ui.RAISED), 6, Color.TRANSPARENT, Vector2(10, 3))
			s.content_margin_left = 36
			b.add_theme_stylebox_override(x, s)
		for c in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
			b.add_theme_color_override(c, Ui.LINK if on else Color("c3cedb"))
		b.queue_redraw()

func _head(name: String) -> Label:
	return Ui.text(name, {}, 12, Ui.FAINT)

## The title of a group in the menu: a click folds it up, and the game remembers that.
func _fold(name: String, inside: Control) -> Button:
	var b := Button.new()
	b.text = T.t(name)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", 12)
	for k in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(k, Ui.box(Color.TRANSPARENT, 5, Color.TRANSPARENT, Vector2(0, 1)))
	b.add_theme_stylebox_override("focus", Ui.box(Color.TRANSPARENT, 5, Ui.ACCENT, Vector2(0, 1), 1))
	for k in [["font_color", Ui.FAINT], ["font_hover_color", Ui.INK], ["font_pressed_color", Ui.INK], ["font_focus_color", Ui.FAINT]]:
		b.add_theme_color_override(k[0], k[1])
	inside.visible = not name in Game.settings.folded
	b.draw.connect(func():
		var at := Vector2(b.size.x - 12.0, b.size.y / 2.0)
		var way := PackedVector2Array([at + Vector2(-4, -2), at + Vector2(0, 2), at + Vector2(4, -2)]) if inside.visible else PackedVector2Array([at + Vector2(-2, -4), at + Vector2(2, 0), at + Vector2(-2, 4)])
		b.draw_polyline(way, Ui.FAINT, 1.5, true))
	b.pressed.connect(func():
		inside.visible = not inside.visible
		if inside.visible:
			Game.settings.folded.erase(name)
		elif not name in Game.settings.folded:
			Game.settings.folded.append(name)
		Game.save_settings()
		b.queue_redraw())
	return b

func _link(name: String, action: Callable) -> Button:
	var b := Ui.button(name, action)
	b.add_theme_font_size_override("font_size", 13)
	for k in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(k, Ui.box(Color.TRANSPARENT if k == "normal" else Ui.RAISED, 5, Color.TRANSPARENT, Vector2(6, 4)))
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(k, Ui.SOFT)
	return b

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
	return (best + good + fair).slice(0, 12)

func _look() -> void:
	for c in _found.get_children():
		_found.remove_child(c)
		c.queue_free()
	_first = Callable()
	var on := search.text.strip_edges() != ""
	_found.visible = on
	_list.visible = not on
	if not on:
		return
	var hits := find(Game.w, search.text)
	for h in hits:
		var act := func():
			clear()
			app.go(h[1], h[2]) if h[2] != null else app.go(h[1])
		var b := _page(h[1], false, h[0])
		for c in b.pressed.get_connections():
			b.pressed.disconnect(c.callable)
		b.pressed.connect(act)
		if not _first.is_valid():
			_first = act
		_found.add_child(b)
	if hits.is_empty():
		_found.add_child(Ui.soft("Nothing has that name."))
	mark()
