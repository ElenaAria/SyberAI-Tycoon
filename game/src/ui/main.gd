class_name App
extends Control
## The window: title screen, navigation, top bar, the open screen, dialogs
## and short messages. The screens themselves are in src/ui/screens.

## The bar at the lower edge: each group with its pages, the most used first.
const NAV := [
	["Building", [["campus", "Building"]]],
	["Company", [["home", "Dashboard"], ["progress", "Progress"], ["stats", "Statistics"], ["founder", "You"], ["abode", "Your home"], ["infra", "Offices and regions"], ["museum", "Museum"], ["autonomy", "Autonomy"]]],
	["Team", [["depts", "Departments"], ["people", "Employees"], ["hiring", "Hiring"], ["crew", "AI employees"], ["life", "Life in the office"], ["ways", "The way to work"], ["former", "Former colleagues"]]],
	["Models", [["research", "Research lab"], ["data", "Dataset studio"], ["models", "Model development"], ["training", "Training centre"], ["registry", "Model registry"], ["bench", "Benchmark centre"], ["persona", "The character"], ["arena", "The arena"], ["commons", "Open source"]]],
	["Business", [["products", "Products"], ["shop", "AI marketplace"], ["contracts", "Contracts"], ["hosting", "Deployment centre"], ["promo", "Marketing"], ["social", "What people say"], ["robots", "Robots"], ["daughters", "Daughter companies"]]],
	["Infrastructure", [["hardware", "Hardware"], ["energy", "Energy"], ["ops", "Operations"], ["cloud", "Cloud business"], ["net", "World network"], ["chips", "Chip laboratory"], ["nature", "Quakes and floods"]]],
	["Money", [["finance", "Finance"], ["investors", "Investors"], ["fund", "Foundation"]]],
	["World", [["globe", "The world"], ["market", "Market"], ["rivals", "Competitors"], ["paper", "The paper"], ["news", "News"], ["world", "World events"], ["state", "State and laws"], ["guard", "Hackers and spies"]]],
]
## Pages that belong to another one.
const INSIDE := {"race": "progress", "story": "progress", "stock": "investors", "startups": "rivals", "pacts": "rivals", "person": "people", "dept": "depts", "rival": "rivals", "design": "models", "model": "registry", "talk": "registry", "look": "products"}
const FROM_NEWS := {"alert": "home", "award": "progress", "company": "progress", "models": "models", "products": "products", "finance": "finance", "rivals": "rivals", "people": "people", "research": "research", "contracts": "contracts", "world": "world", "data": "data", "infra": "hardware", "hosting": "hosting"}

var world: WorldView
var thumbs: Thumbs
var guide: Guide
var screen := "campus"
var arg: Variant = null
var ui_state := {} # what forms and filters remember between redraws
var _drafts := {} # forms somebody began and hasn't sent yet: what is in them now, and what they began with
var menu: Menu
var finder: Finder
var _bar: PanelContainer # holds the menu
var _tabs: PanelContainer # above a page: the others of its group
var _page: Control # menu, figures and pages: everything but the world
var _top: Control
var _top_parts := {}
var _scroll: ScrollContainer
var _stage: Control # what lies over the 3D world
var _holder: MarginContainer
var _overlay: Control
var photo: Photo
var podium: Podium
var tour: Tour
var _dialog_build := Callable()
var _dialog_body: VBoxContainer
var _resume := 0
var _held: Control # a part of a page that is dear to draw, and stays when the page is drawn again
var _held_key := ""
var _toasts: VBoxContainer
var _sounds := Sounds.new()
var _since := 0.0
var _top_since := 0.0 # since the figures at the top were worked out
var _cost := 0.0 # what drawing the open page takes, in seconds
var _dirty := false
var _over_shown := false
var _before_building := 0

func _ready() -> void:
	theme = Ui.theme()
	mouse_filter = Control.MOUSE_FILTER_IGNORE # clicks that no panel takes go to the 3D world
	add_child(_sounds)
	thumbs = Thumbs.new()
	thumbs.ready_all.connect(func(): if world.builder.on: redraw())
	add_child(thumbs)
	world = WorldView.new()
	add_child(world)
	_sounds.around.app = self
	world.around.drops.flashed.connect(_sounds.around.flash)
	world.shook.connect(func(_f): _sounds.rumble())
	world.picked.connect(_picked)
	world.levelled.connect(func(): if screen == "campus": _dirty = true)
	world.builder.changed.connect(func(): if screen == "campus": _dirty = true)
	graphics()
	Game.changed.connect(func(): _dirty = true)
	Game.opened.connect(_show_game)
	Game.said.connect(func(s: String, bad: bool): toast(s, "bad" if bad else "good"))
	Game.alert.connect(func(n: Dictionary): toast(T.t(n.text, n.vars), "news", FROM_NEWS.get(n.kind, "news")))
	get_window().min_size = Vector2i(1100, 680)
	get_window().size_changed.connect(fit)
	fit()
	show_title()

## Follows the scaling set in Windows (or the player's own choice), as far as the window has room for it.
func fit() -> void:
	var win := get_window()
	var want: float = Game.settings.scale if Game.settings.scale > 0.0 else DisplayServer.screen_get_dpi(win.current_screen) / 96.0
	win.content_scale_factor = clampf(minf(want, minf(win.size.x / 1100.0, win.size.y / 680.0)), 1.0, 3.0)
	_dirty = true

## How much the picture may cost.
func graphics() -> void:
	var q: String = Game.settings.graphics
	var v := get_viewport()
	v.msaa_3d = {"high": Viewport.MSAA_4X, "medium": Viewport.MSAA_2X}.get(q, Viewport.MSAA_DISABLED)
	v.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if q == "low" else Viewport.SCREEN_SPACE_AA_DISABLED
	v.scaling_3d_scale = 0.75 if q == "low" else 1.0
	RenderingServer.directional_shadow_atlas_set_size({"high": 8192, "medium": 4096}.get(q, 2048), true)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH if q == "high" else RenderingServer.SHADOW_QUALITY_SOFT_LOW)
	world.around.env.ssao_enabled = q != "low"
	world.around.env.glow_enabled = q != "low"
	world.around.env.ssil_enabled = q == "high"
	world.around.env.ssr_enabled = q == "high"
	world.rig.camera.attributes.dof_blur_far_enabled = q == "high"
	world.rig.camera.attributes.dof_blur_near_enabled = q == "high"

# ---------- the building ----------

func _picked(what: Dictionary) -> void:
	var person := int(ui_state.get("give_desk", 0))
	if person != 0 and world.place == 0 and what.kind == "item" and Campus.item(Game.w.campus, what.id).get("kind", "") in ["desk", "boss"]:
		ui_state["give_desk"] = 0
		Game.act(Campus.give_desk(Game.w, what.id, person), "The desk is given.")
	if screen == "campus":
		_dirty = true

## Shows another building of the company: 0 is the office.
func visit(place: int) -> void:
	go("campus")
	world.visit(place)
	redraw()
	world.rig.look_at_land(world.shown()) # now that the panels have their size

func start_building() -> void:
	_before_building = Game.speed
	Game.set_speed(0)
	world.builder.open()
	redraw()

func finish_building() -> void:
	if world.builder.order():
		Game.set_speed(_before_building)
		redraw()

func leave_building(then := Callable()) -> void:
	var go_on := func():
		world.builder.close()
		Game.set_speed(_before_building)
		if then.is_valid():
			then.call()
		redraw()
	if world.builder.dirty():
		confirm("Leave without building?", "The plan is thrown away. Nothing was paid.", "Throw it away", go_on)
	else:
		go_on.call()

## Land is bought at once; the plan goes on with more room.
func buy_land(index: int) -> void:
	if Game.act(Campus.buy_land(Game.w, index, world.place), "The land is yours."):
		var c := Centre.plan(Game.w, world.place)
		world.builder.draft.land = c.land.duplicate(true)
		world.builder.draft.offers = c.offers.duplicate(true)
		world.around.show_land(c)
		world.rig.limits = Rect2(Campus.bounds(c)).grow(12.0)
		world.builder._lay_grid()
		world.builder._refresh(false)

# ---------- frame ----------

func _clear() -> void:
	close_dialog()
	if world.builder.on:
		world.builder.close()
	for c in get_children():
		if not c in [_sounds, world, thumbs]:
			remove_child(c)
			c.queue_free()
	if _held != null:
		_held.queue_free()
		_held = null
	guide = null
	menu = null
	_top = null
	_scroll = null
	finder = null

func _full(c: Control) -> Control:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return c

func _toast_layer() -> void:
	_toasts = VBoxContainer.new()
	_toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE # only the messages themselves take clicks
	_toasts.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_toasts.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_toasts.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_toasts.offset_right = -22
	_toasts.offset_bottom = -92 # above the tools of the building
	_toasts.add_theme_constant_override("separation", 8)
	_toasts.z_index = 20
	add_child(_toasts)

func show_title() -> void:
	_clear()
	world.forget()
	world.demo = true
	world.rig.inset = Vector2(460.0, 0.0)
	world.rig.low = 62.0
	world.sync(Title.demo())
	world.set_level(1)
	world.set_active(true)
	add_child(_full(Title.build(self)))
	_toast_layer()

func _show_game() -> void:
	_clear()
	_over_shown = false
	ui_state = {}
	_drafts = {}
	world.forget()
	world.demo = false
	photo = null
	podium = null
	tour = null
	world.guest = {}
	world.photo = false
	world.building.co = {}
	var side := VBoxContainer.new()
	_page = side
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 0)
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top = PanelContainer.new()
	_top.add_theme_stylebox_override("panel", Ui.box(Ui.NAV, 0, Color.TRANSPARENT, Vector2(22, 9)))
	side.add_child(_top)
	side.add_child(Ui.rule())
	menu = Menu.new(self)
	_tabs = PanelContainer.new()
	_tabs.add_theme_stylebox_override("panel", Ui.box(Color("0b141e"), 0, Color.TRANSPARENT, Vector2(16, 3)))
	_tabs.add_child(menu.tabs)
	side.add_child(_tabs)
	guide = Guide.new(self)
	side.add_child(guide.strip)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.add_theme_stylebox_override("panel", Ui.box(Ui.PAGE, 0, Color.TRANSPARENT, Vector2.ZERO))
	_holder = MarginContainer.new()
	_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for m in ["left", "right"]:
		_holder.add_theme_constant_override("margin_" + m, 22)
	_holder.add_theme_constant_override("margin_top", 18)
	_holder.add_theme_constant_override("margin_bottom", 26)
	_scroll.add_child(_holder)
	side.add_child(_scroll)
	_stage = Control.new()
	_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side.add_child(_stage)
	_bar = PanelContainer.new()
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mid := CenterContainer.new()
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid.add_child(menu)
	_bar.add_child(mid)
	side.add_child(_bar)
	add_child(_full(side))
	_build_top()
	add_child(_full(guide.mark))
	add_child(guide)
	_toast_layer()
	go("campus")

func _on(k: String) -> bool:
	return k == screen or k == section()

## The page of the menu that the open one belongs to.
func section() -> String:
	return INSIDE.get(screen, screen)

func _build_top() -> void:
	var w := Game.w
	var date := Ui.text("", {}, 17, Ui.INK, Ui.head)
	date.custom_minimum_size.x = 150
	var speeds := Ui.row([], 4)
	speeds.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var buttons := []
	for i in 5:
		var b := Button.new()
		b.custom_minimum_size = Vector2(32, 32)
		b.tooltip_text = T.t(["Pause (Space)", "Watch the day (1)", "Normal speed (2)", "Fast (3)", "Very fast (4)"][i])
		b.pressed.connect(func(): Game.set_speed(i))
		b.draw.connect(func():
			var c := Ui.EDGE if b.disabled else (Ui.ON_ACCENT if Game.speed == i else Ui.INK)
			var m := b.size / 2.0
			if i == 0:
				b.draw_rect(Rect2(m + Vector2(-5, -6), Vector2(4, 12)), c)
				b.draw_rect(Rect2(m + Vector2(2, -6), Vector2(4, 12)), c)
			elif i == 1:
				Icons.draw(b, "view", m - Vector2(9, 9), 18.0, c)
			else:
				for k in i - 1:
					var x: float = m.x + (k - (i - 1) / 2.0) * 7.0
					b.draw_colored_polygon(PackedVector2Array([Vector2(x, m.y - 6), Vector2(x + 7, m.y), Vector2(x, m.y + 6)]), c))
		speeds.add_child(b)
		buttons.append(b)
	var parts := {}
	var stats := []
	for s in [["cash", "Cash"], ["net", "Monthly result"], ["runway", "Runway"], ["mrr", "Recurring revenue"]]:
		var v := Ui.text("", {}, 17, Ui.INK, Ui.head)
		parts[s[0]] = v
		var c := Ui.col([Ui.text(s[1], {}, 12, Ui.SOFT), v], -2)
		c.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		c.custom_minimum_size.x = 92
		stats.append(c)
	var name := Ui.text(w.co.name, {}, 18, Ui.INK, Ui.head)
	name.clip_text = true
	name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var stage := Ui.text("", {}, 13, Ui.SOFT)
	stage.clip_text = true
	var who := Ui.col([name, stage], -2)
	_top.add_child(Ui.row([Ui.mark(int(w.co.mark), Color(w.co.color), 34), who] + stats + [Ui.gap(0), date, speeds, Ui.gap(2), _tools()], 14))
	parts["stage"] = stage
	parts["date"] = date
	parts["speeds"] = buttons
	_top_parts = parts

## Search, save, settings and the way out: small pictures at the right.
func _tools() -> Control:
	var out := []
	for x in [["search", "Search (Ctrl+K)", open_finder], ["save", "Save", func(): Game.act(Game.save(), "The game is saved.")], ["gear", "Settings", open_settings], ["door", "Leave", _leave]]:
		var b := Button.new()
		b.custom_minimum_size = Vector2(34, 34)
		b.tooltip_text = T.t(x[1])
		b.focus_mode = Control.FOCUS_NONE
		for k in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(k, Ui.box(Color.TRANSPARENT if k == "normal" else Ui.RAISED, 9, Color.TRANSPARENT, Vector2.ZERO))
		b.pressed.connect(x[2])
		b.draw.connect(func(): Icons.draw(b, x[0], Vector2(7, 7), 20.0, Ui.INK if b.is_hovered() else Ui.SOFT, 1.6))
		out.append(b)
	var r := Ui.row(out, 2)
	r.size_flags_horizontal = Control.SIZE_SHRINK_END
	return r

func open_finder() -> void:
	if finder != null or not Game.running() or _overlay != null or world.builder.on:
		return
	menu.close()
	finder = Finder.new(self)
	add_child(finder)

func close_finder() -> void:
	if finder != null:
		finder.queue_free()
		finder = null

func _update_top() -> void:
	_top_since = 0.0
	var w := Game.w
	if _top == null or w.is_empty():
		return
	if menu != null:
		menu.refresh()
	var net: float = Fin.run_rate(w).net
	var run := Fin.runway(w, net)
	_top_parts.cash.text = T.money(w.fin.cash)
	_top_parts.cash.add_theme_color_override("font_color", Ui.INK if w.fin.cash >= 0.0 else Ui.BAD)
	_top_parts.net.text = ("+" if net > 0.0 else "") + T.money(net)
	_top_parts.net.add_theme_color_override("font_color", Ui.GOOD if net >= 0.0 else Ui.BAD)
	_top_parts.runway.text = T.t("Profitable") if net >= 0.0 else T.t("Over 20 years") if run > 240.0 else T.t("{n} months", {"n": T.dec(run)})
	_top_parts.mrr.text = T.money(Products.mrr(w))
	_top_parts.mrr.get_parent().visible = size.x >= 1240.0 # the smallest windows keep the company name instead
	_top_parts.stage.text = T.t(C.STAGES[int(w.co.stage)].name)
	_top_parts.date.text = T.day(int(w.day))
	for i in 5:
		_top_parts.speeds[i].add_theme_stylebox_override("normal", Ui.box(Ui.ACCENT if i == Game.speed else Ui.RAISED, 7, Ui.EDGE if i != Game.speed else Ui.ACCENT, Vector2(8, 6)))
		_top_parts.speeds[i].disabled = world.builder.on

# ---------- the open screen ----------

func go(to: String, with: Variant = null) -> void:
	if world.builder.on and to != "campus":
		leave_building(go.bind(to, with))
		return
	_take_typed()
	menu.close()
	screen = to
	arg = with
	menu.refresh()
	_scroll.visible = to != "campus"
	_stage.visible = to == "campus"
	world.set_active(to == "campus")
	_draw_screen()
	if _scroll:
		_scroll.set_deferred("scroll_vertical", 0)

## Draws the open screen again. Not between pressing a button and letting go: a new button would miss the click.
func redraw() -> void:
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_dirty = true
	else:
		_draw_screen()

func _draw_screen() -> void:
	if _holder == null or not Game.running():
		return
	_dirty = false
	_since = 0.0
	var began := Time.get_ticks_usec()
	var home: Control = _stage if screen == "campus" else _holder
	var typing := _pause_typing(home)
	if _held != null and _held.get_parent() != null:
		_held.get_parent().remove_child(_held)
	for c in home.get_children():
		home.remove_child(c)
		c.queue_free()
	if screen == "campus":
		world.sync(Game.w)
		_stage.add_child(Site.hud(self, Game.w))
	else:
		_holder.add_child(Screens.build(self, Game.w, screen, arg))
		lift_messages(96.0)
	if _held != null and _held.get_parent() == null: # this page has no use for it
		_held.queue_free()
		_held = null
	_go_on_typing(home, typing)
	_settle_drafts()
	_update_top()
	_dress()
	_cost = (Time.get_ticks_usec() - began) / 1e6

## The bar lies over the building without a ground of its own, and on one below a page.
func _dress() -> void:
	var out: bool = screen == "campus"
	_bar.visible = not world.builder.on
	_tabs.visible = menu.tabs.visible
	var s := Ui.box(Color.TRANSPARENT if out else Ui.PAGE, 0, Color.TRANSPARENT, Vector2(8, 0))
	s.content_margin_top = 2 if out else 8
	s.content_margin_bottom = 12
	_bar.add_theme_stylebox_override("panel", s)
	var side := maxf(22.0, (size.x - 1560.0) / 2.0) # very wide windows keep lines short enough to read
	for m in ["left", "right"]:
		_holder.add_theme_constant_override("margin_" + m, int(side))

## A part of a page that is made once, and again only when its key changes.
func keep(key: String, make: Callable) -> Control:
	if _held == null or _held_key != key:
		var old := _held
		_held = make.call() # may still look at the old one
		if old != null:
			old.queue_free()
		_held_key = key
	return _held

# ---------- what the player types and chooses ----------

## Gives a half-typed number to its form, before that form goes away.
func _take_typed() -> void:
	var f := get_viewport().gui_get_focus_owner()
	if f is LineEdit:
		f.release_focus()

func _boxes(home: Node) -> Array:
	return home.find_children("*", "LineEdit", true, false)

## Where somebody is typing in a part of the screen that is about to be drawn again.
func _pause_typing(home: Control) -> Dictionary:
	var f := get_viewport().gui_get_focus_owner()
	if not f is LineEdit or not home.is_ancestor_of(f):
		return {}
	var list := _boxes(home)
	var out := {"index": list.find(f), "count": list.size(), "text": f.text, "typed": f.get_meta("typed", false), "caret": f.caret_column, "editing": f.is_editing(),
		"from": f.get_selection_from_column() if f.has_selection() else -1, "to": f.get_selection_to_column() if f.has_selection() else -1}
	f.set_meta("typed", false) # it goes on in the new box
	return out

func _go_on_typing(home: Control, was: Dictionary) -> void:
	var list := _boxes(home)
	if was.is_empty() or list.size() != was.count or was.index < 0:
		return
	var f: LineEdit = list[was.index]
	if was.typed or not f.has_meta("typed") and was.editing:
		f.text = was.text
	if was.editing:
		f.edit()
	else:
		f.grab_focus()
	f.set_meta("typed", was.typed)
	f.caret_column = was.caret
	if was.from >= 0:
		f.select(was.from, was.to)

## A form that waits for its player, also after another page or a closed dialog. Until
## somebody changes something in it, every opening starts from today's suggestions.
func draft(key: String, suggestion: Dictionary) -> Dictionary:
	if not touched(key):
		_drafts[key] = {"now": suggestion, "was": null}
	return _drafts[key].now

func touched(key: String) -> bool:
	return _drafts.has(key) and _drafts[key].was != null and _drafts[key].now != _drafts[key].was

func forget(key: String) -> void:
	_drafts.erase(key)

## A form fills some gaps itself when it is first drawn: that isn't the player's doing.
func _settle_drafts() -> void:
	for d in _drafts.values():
		if d.was == null:
			d.was = d.now.duplicate(true)

## Someone is typing, choosing or pressing: leave the screen alone.
func _busy() -> bool:
	var f := get_viewport().gui_get_focus_owner()
	return (f is LineEdit and f.is_visible_in_tree() and f.has_focus()) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or not get_window().get_embedded_subwindows().is_empty()

func _process(delta: float) -> void:
	world.covered = _overlay != null
	_sounds.follow()
	if not Game.running() or _holder == null:
		return
	_since += delta
	_top_since += delta
	if Game.speed > 0:
		_top_parts.date.text = T.day(int(Game.w.day))
		if _top_since > 0.3: # the sums behind them take longer than a picture may
			_update_top()
	if _dirty and tour != null: # their building stays in view, the figures above it are redrawn later
		_dirty = false
	elif _dirty and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		if _overlay == null:
			redraw()
		else:
			_dirty = false
			redraw_dialog()
			_update_top()
	elif Game.speed > 0 and _overlay == null and _since > maxf(1.0, _cost * 45.0) and not _busy():
		redraw()
	if _overlay == null and photo == null and podium == null and tour == null and menu.sheet == null and finder == null and not world.builder.on and Game.w.co.over == "" and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not _busy():
		_surprise()
	if Game.w.co.over != "" and not _over_shown:
		_over_shown = true
		dialog("The company is gone", func(app: App, b: VBoxContainer):
			b.add_child(Ui.para(Game.w.co.over))
			b.add_child(Ui.soft("It lasted {years} years and reached this stage: {stage}.", {"years": T.dec(int(Game.w.day) / 365.0), "stage": "=" + C.STAGES[int(Game.w.co.stage)].name}))
			var sum := Fin.rescue_offer(Game.w)
			if sum > 0.0:
				b.add_child(Ui.para("A fund believes in your team. It would pay {amount} for {share} of the company, and you would go on where you stopped.", {"amount": T.money(sum), "share": T.pct(Fin.RESCUE_SHARE)}))
				b.add_child(Ui.button("Accept and go on", func():
					if Game.act(Fin.rescue(Game.w), "The company is open again."):
						_over_shown = false
						app.close_dialog()
						Game.save(), "main"))
			b.add_child(Ui.button("The story of this company", func(): app.close_dialog(); app.go("story")))
			b.add_child(Ui.row([Ui.button("Back to the title screen", app._leave, "main" if sum <= 0.0 else ""), Ui.button("Look at the figures", app.close_dialog)])))

## Things that can't wait for a page to be opened: a difficult decision, or how the evening on the stage went.
func _surprise() -> void:
	if not Game.w.has("crisis") or not Game.w.has("promo"):
		return
	var c: Dictionary = Game.w.crisis
	var p: Dictionary = Game.w.promo
	if Kin.surprise(self, Game.w):
		return
	if not c.open.is_empty() and int(c.told) != int(c.open.day):
		c.told = int(c.open.day)
		Showroom.crisis(self, Game.w)
	elif Game.w.get("race", {}).get("told", "") != "":
		var what: String = Game.w.race.told
		Game.w.race.told = ""
		match what:
			"ready": Finale.decide(self, Game.w)
			"end": Finale.ending(self, Game.w)
			"open": dialog("The last race", func(a: App, b: VBoxContainer):
				b.add_child(Ui.para("Several laboratories say it aloud now: within years they want to build a mind that is better than people at everything.", {}, 16))
				b.add_child(Ui.para("You can take part, for a lot of money and your best people. Speed wins the race. Understanding decides what winning means."))
				b.add_child(Ui.row([Ui.button("Look at the race", func(): a.close_dialog(); a.go("race"), "main"), Ui.button("Later", a.close_dialog)], 10)), 640.0)
	elif int(Game.w.get("arena", {}).get("told", 0)) == 1:
		Ring.watch(self, Game.w)
	elif p.get("stage", {}):
		take_stage()
	elif int(p.told) == 1 and p.shows:
		p.told = 0
		Showroom.evening(self, Game.w, p.shows[0])

func _unhandled_key_input(e: InputEvent) -> void:
	if not e.pressed or e.echo:
		return
	if photo != null:
		if e.keycode in [KEY_ESCAPE, KEY_F]:
			leave_photo()
		return
	if e.keycode == KEY_ESCAPE and menu != null and menu.sheet != null:
		menu.close()
		return
	if tour != null and _overlay == null:
		if e.keycode == KEY_ESCAPE:
			leave_tour()
		return
	if e.keycode == KEY_ESCAPE and _overlay != null:
		close_dialog()
	elif Game.running() and _overlay == null:
		match e.keycode:
			KEY_SPACE: Game.set_speed(0 if Game.speed > 0 or world.builder.on else Game.last_speed)
			KEY_1, KEY_2, KEY_3, KEY_4:
				if not world.builder.on:
					Game.set_speed(e.keycode - KEY_0)
			KEY_K:
				if e.ctrl_pressed:
					open_finder()
			KEY_F:
				take_photos()
			KEY_B:
				if screen == "campus" and not world.builder.on:
					start_building()
			KEY_S:
				if e.ctrl_pressed:
					Game.act(Game.save(), "The game is saved.")

## The camera comes out, and everything else goes away.
## The evening has come, and the player stands on the stage.
func take_stage() -> void:
	if podium != null or tour != null or Promo.of(Game.w).get("stage", {}).is_empty():
		return
	podium = Podium.new(self)
	add_child(podium)

func leave_stage() -> void:
	if podium == null:
		return
	podium.end()
	podium.queue_free()
	podium = null
	_dirty = true

## A visit to a rival: their building takes the place of ours for a while.
func take_tour(rival: String) -> void:
	if tour != null or photo != null or podium != null or world.builder.on or not Game.act(Visits.begin(Game.w, rival)):
		return
	go("campus")
	_page.visible = false
	tour = Tour.new(self)
	add_child(tour)
	if _toasts: move_child(_toasts, -1)

func leave_tour() -> void:
	if tour == null:
		return
	var v := tour.now().duplicate(true)
	Visits.leave(Game.w)
	tour.end()
	tour.queue_free()
	tour = null
	_page.visible = true
	go("rival", v.rival)
	var found: Array = v.found.filter(func(f): return f.kind == "good")
	dialog(T.t("Back from {rival}", {"rival": Rivals.info(v.rival).name}), func(a: App, b: VBoxContainer):
		b.add_child(Ui.para("They showed you the door. It will take a while until they forget it." if v.out else "They waved until the car was gone.", {}, 16))
		for f in found:
			b.add_child(Ui.row([Ui.chip("new", Ui.GOOD), Ui.grow(Ui.para(f.text, f.vars, 15))], 10))
		if found.is_empty():
			b.add_child(Ui.soft("You bring nothing home but a brochure."))
		b.add_child(Ui.button("Close", a.close_dialog, "main")), 580.0)

func take_photos() -> void:
	if photo != null or podium != null or tour != null or world.builder.on or not Game.running() or _overlay != null:
		return
	go("campus")
	_page.visible = false
	if _toasts: _toasts.visible = false
	photo = Photo.new(self)
	add_child(photo)

func leave_photo() -> void:
	if photo == null:
		return
	photo.leave()
	photo.queue_free()
	photo = null
	_page.visible = true
	if _toasts: _toasts.visible = true
	redraw()

# ---------- dialogs and messages ----------

func dialog(title: String, build: Callable, width := 560.0) -> void:
	if _overlay == null:
		_resume = Game.speed
		Game.speed = 0
	else:
		_overlay.queue_free()
	_dialog_build = build
	_overlay = ColorRect.new()
	_overlay.color = Color(0.01, 0.02, 0.04, 0.62)
	_overlay.z_index = 10
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Ui.box(Ui.CARD, 12, Ui.EDGE, Vector2(24, 20)))
	p.custom_minimum_size.x = width
	_dialog_body = Ui.col([], 12)
	var close := Ui.button("Close", close_dialog)
	var roll := ScrollContainer.new() # long dialogs roll inside a small window
	roll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_dialog_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	roll.add_child(_dialog_body)
	var body := _dialog_body
	var fit_in := func(): roll.custom_minimum_size.y = minf(body.get_combined_minimum_size().y, maxf(160.0, size.y - center.offset_top - 120.0))
	body.minimum_size_changed.connect(fit_in)
	body.resized.connect(fit_in)
	resized.connect(fit_in)
	roll.tree_exiting.connect(func(): if resized.is_connected(fit_in): resized.disconnect(fit_in))
	p.add_child(Ui.col([Ui.row([Ui.grow(Ui.title(title, {}, 21)), close]), roll], 14))
	center.add_child(p)
	_overlay.add_child(_full(center))
	if Game.running() and guide != null and guide.strip.visible: # below what the tutorial says
		center.offset_top = guide.strip.get_global_rect().end.y
	add_child(_full(_overlay))
	_draw_dialog()
	_update_top()

func redraw_dialog() -> void:
	if _overlay == null:
		return
	if Game.running() and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): # as in redraw()
		_dirty = true
	else:
		_draw_dialog()

func _draw_dialog() -> void:
	var typing := _pause_typing(_dialog_body)
	for c in _dialog_body.get_children():
		_dialog_body.remove_child(c)
		c.queue_free()
	_dialog_build.call(self, _dialog_body)
	if _overlay != null:
		_go_on_typing(_dialog_body, typing)
	_settle_drafts()

func close_dialog() -> void:
	if _overlay == null:
		return
	_take_typed()
	_overlay.queue_free()
	_overlay = null
	Game.set_speed(_resume)

func confirm(title: String, text: String, yes: String, action: Callable, vars := {}) -> void:
	dialog(title, func(app: App, b: VBoxContainer):
		b.add_child(Ui.para(text, vars))
		b.add_child(Ui.row([Ui.button(yes, func(): app.close_dialog(); action.call(), "danger"), Ui.button("Keep things as they are", app.close_dialog)])), 460.0)

## Messages appear above whatever tools lie at the lower edge.
func lift_messages(by: float) -> void:
	if _toasts != null and is_instance_valid(_toasts):
		_toasts.offset_bottom = -by

func toast(s: String, kind := "news", to := "") -> void:
	if _toasts == null or not is_instance_valid(_toasts):
		return
	_sounds.play(kind)
	var color: Color = {"good": Color("12402f"), "bad": Color("5a2320"), "news": Color("1c2937")}[kind]
	var b := Button.new()
	b.text = s
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size.x = 340
	for k in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(k, Ui.box(color if k == "normal" else color.lightened(0.08), 8, {"good": Ui.GOOD, "bad": Ui.BAD, "news": Ui.EDGE}[kind], Vector2(14, 10)))
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(k, Ui.INK)
	b.pressed.connect(func():
		b.queue_free()
		if to != "" and Game.running() and _overlay == null:
			go(to))
	_toasts.add_child(b)
	while _toasts.get_child_count() > 4:
		var old := _toasts.get_child(0)
		_toasts.remove_child(old)
		old.queue_free()
	var fade := b.create_tween() # ends with the message itself
	fade.tween_interval(6.5 if kind != "good" else 3.5)
	fade.tween_callback(b.queue_free)

func open_settings() -> void:
	dialog("Settings", func(app: App, b: VBoxContainer):
		b.add_child(Ui.field("Language", Ui.pick(T.LANGUAGES, Game.settings.lang, func(k):
			Game.settings.lang = k
			T.use(k)
			Game.save_settings()
			app.close_dialog()
			if Game.running():
				app._show_game()
			else:
				app.show_title())))
		b.add_child(Ui.field("Text size", Ui.pick({0.0: "Automatic", 1.0: "100%", 1.25: "125%", 1.5: "150%", 1.75: "175%", 2.0: "200%"}, float(Game.settings.scale), func(k):
			Game.settings.scale = k
			Game.save_settings()
			app.fit())))
		b.add_child(Ui.field("How fast years pass", Ui.pick({"calm": "Calm", "normal": "Normal", "quick": "Quick"}, Game.settings.pace, func(k):
			Game.settings.pace = k
			Game.save_settings()
			app.redraw_dialog()), T.t("At full speed a year takes {n} minutes.", {"n": T.dec(365.0 / Game.DAYS_PER_SECOND[4] / Game.PACE[Game.settings.pace] / 60.0)})))
		b.add_child(Ui.field("Graphics", Ui.pick({"high": "High", "medium": "Medium", "low": "Low"}, Game.settings.graphics, func(k):
			Game.settings.graphics = k
			Game.save_settings()
			app.graphics()), "Lower settings run faster and keep a laptop cooler."))
		b.add_child(Ui.row([Ui.field("Music", Ui.slider(Game.settings.music, func(v): Game.settings.music = v; Game.save_settings())), Ui.field("Sounds around the building", Ui.slider(Game.settings.ambience, func(v): Game.settings.ambience = v; Game.save_settings()))], 18))
		for s in [["autosave", "Save by itself at the end of every month"], ["sounds", "Music and sounds"], ["motion", "People walk through the building"], ["nights", "Night falls, also when time runs fast"], ["edge", "The view moves when the mouse touches the edge of the window"]]:
			b.add_child(Ui.check(s[1], Game.settings[s[0]], func(on: bool):
				Game.settings[s[0]] = on
				Game.save_settings()))
		if Game.running():
			b.add_child(Ui.row([Ui.grow(Ui.check("Tutorial and tips", Guide.state(Game.w).on, func(on: bool): Guide.state(Game.w).on = on)), Ui.button("Start the tutorial again", func():
				app.close_dialog()
				Guide.begin(Game.w)
				app.go("campus"))]))
			var levels := {}
			for k in C.DIFFICULTY:
				levels[k] = C.DIFFICULTY[k].name
			b.add_child(Ui.field("Difficulty", Ui.pick(levels, Game.w.cfg.difficulty, func(k):
				Game.act(World.set_difficulty(Game.w, k), "The difficulty is changed.")), C.DIFFICULTY[Game.w.cfg.difficulty].text))
			b.add_child(Ui.rule())
			b.add_child(Ui.strong("Backups of this company"))
			var list := Saves.backups(Game.slot)
			if list.is_empty():
				b.add_child(Ui.soft("Every save keeps the one before it as a backup."))
			for f in list:
				var m := Saves.meta(f)
				b.add_child(Ui.row([Ui.grow(Ui.text("{date}, cash {cash}", {"date": T.day(int(m.get("day", "0")), int(m.get("start", str(Era.LAST)))), "cash": T.money(float(m.get("cash", "0")))})), Ui.button("Restore", func():
					app.close_dialog()
					app.confirm("Restore this backup?", "The company goes back to {date}. The present state is kept as a backup.", "Restore", func():
						Game.save()
						if Game.act(Saves.restore(Game.slot, f)):
							Game.open(Game.slot), {"date": T.day(int(m.get("day", "0")), int(m.get("start", str(Era.LAST))))}))]))
		b.add_child(Ui.soft("Everything in this game is fictional. It never spends real money and never goes online.")))

func _leave() -> void:
	close_dialog()
	Game.leave()
	show_title()
