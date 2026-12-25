class_name Tour
extends Control
## A walk through somebody else's headquarters: their building in 3D, the
## guide's patience above it, and what can be asked, counted or read.

var app: App
var g := {} # their company, as far as the 3D view needs it
var _kept := {}
var _top: Control
var _side: Control
var _left: Control
var _said := 0 # notes that were already there
var _nerve := 0.0 # what the bar shows, on its way to the real value

func _init(app_: App) -> void:
	app = app_
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func now() -> Dictionary:
	return Visits.of(Game.w).now

func _ready() -> void:
	var v := app.world
	var r := Rivals.find(Game.w, now().rival)
	_kept = {"speed": Game.speed, "hour": v.hour, "place": v.place, "level": v.level, "inset": v.rig.inset, "low": v.rig.low, "high": v.rig.high}
	Game.speed = 0
	g = Visits.house(Game.w, r)
	v.choose("", 0)
	v.place = 0
	v.guest = g
	v.photo = true # their people move, and no day passes
	v.hour = 11.0
	v.building.co = g.co
	v.building._made.clear()
	v.rig.inset = Vector2(0.0, 372.0)
	v.rig.low = 70.0
	v.rig.high = 84.0
	v.sync(Game.w)
	v.set_level(0)
	v.rig.look_at_land(v.shown())
	v.levelled.connect(_draw_left)
	v.picked.connect(_picked)
	draw_all()

func _exit_tree() -> void:
	if app.world.levelled.is_connected(_draw_left):
		app.world.levelled.disconnect(_draw_left)
		app.world.picked.disconnect(_picked)

## Home again: the own building, as it was left.
func end() -> void:
	var v := app.world
	_exit_tree()
	v.choose("", 0)
	v.guest = {}
	v.photo = false
	v.building.co = {}
	v.building._made.clear()
	v.crowd.clear()
	v.place = int(_kept.place)
	v.hour = _kept.hour
	v.rig.inset = _kept.inset
	v.rig.low = _kept.low
	v.rig.high = _kept.high
	v.sync(Game.w)
	v.set_level(mini(int(_kept.level), v.highest()))
	v.rig.look_at_land(v.shown())
	Game.set_speed(_kept.speed)

func _process(delta: float) -> void:
	if now().is_empty():
		return
	var to: float = now().nerve
	if absf(_nerve - to) > 0.05:
		_nerve = lerpf(_nerve, to, minf(1.0, delta * 5.0))
		_draw_top()

func draw_all() -> void:
	_draw_top()
	_draw_side()
	_draw_left()

func _put(old: Control, c: Control, preset: int, at: Vector2) -> Control:
	if old != null:
		remove_child(old)
		old.queue_free()
	c.set_anchors_and_offsets_preset(preset)
	c.grow_horizontal = Control.GROW_DIRECTION_BEGIN if at.x < 0.0 else (Control.GROW_DIRECTION_BOTH if at.x == 0.0 else Control.GROW_DIRECTION_END)
	c.offset_left = at.x
	c.offset_right = at.x
	c.offset_top = at.y
	add_child(c)
	return c

func _draw_top() -> void:
	var v := now()
	var d := Rivals.info(v.rival)
	var part: float = _nerve / v.limit
	var color := Ui.GOOD if part < 0.45 else (Ui.AMBER if part < 0.75 else Ui.BAD)
	var bar := Ui.bar(1.0 - part, color, 7.0)
	bar.custom_minimum_size.x = 260
	var who := Ui.col([Ui.strong(d.name, {}, 17), Ui.soft("Headquarters, {region}", {"region": "=" + C.REGIONS[g.co.region].name}, 13)], -2)
	who.custom_minimum_size.x = 190
	var p := Site._glass([Ui.row([Ui.mark(int(g.co.mark), Color(d.color), 34), who, Ui.col([Ui.soft("The guide's patience", {}, 13), bar], 5), Ui.button("Say goodbye", func(): app.leave_tour(), "main")], 16)])
	_top = _put(_top, p, Control.PRESET_CENTER_TOP, Vector2(0, 14))

func _draw_side() -> void:
	var v := now()
	var rows := [Ui.strong("Looking around", {}, 16)]
	if v.out:
		rows.append(Ui.para("The guide has shown you the door.", {}, 14, Ui.BAD))
	else:
		for k in Visits.LOOKS:
			var x: Dictionary = Visits.LOOKS[k]
			var room := _room_for(k)
			var done: bool = k in v.seen
			var b := Ui.button(x.name, func(): _look(k))
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			b.add_theme_font_size_override("font_size", 14)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.tooltip_text = T.t(x.text)
			var risk: float = x.nerve / maxf(1.0, v.limit - v.nerve)
			var line := Ui.row([b, Ui.chip("Seen" if done else ("harmless" if risk < 0.2 else ("noticed" if risk < 0.65 else "risky")), Ui.SOFT if done else (Ui.GOOD if risk < 0.2 else (Ui.AMBER if risk < 0.65 else Ui.BAD)))], 8)
			Ui.disabled(b, "You already looked at that." if done else ("There is no such room in this building." if room.is_empty() else ""))
			rows.append(line)
		rows.append(Ui.disabled(Ui.button("Praise the building", func(): Game.act(Visits.praise(Game.w)); draw_all()), "Once is polite. Twice is suspicious." if v.praised else ""))
		rows.append(Ui.soft("Click on people to talk to them. Now and then somebody would rather work for you.", {}, 13))
	rows.append(Ui.rule())
	rows.append(Ui.strong("What you noticed", {}, 15))
	if v.found.is_empty():
		rows.append(Ui.soft("Nothing yet. The building itself already says a lot.", {}, 13))
	for f in v.found.slice(0, 6):
		rows.append(Ui.para(f.text, f.vars, 14, Ui.INK if f.kind == "good" else (Ui.BAD if f.kind == "bad" else Ui.SOFT)))
	var p := Site._glass(rows, 356.0, 8)
	_side = _put(_side, p, Control.PRESET_TOP_RIGHT, Vector2(-14, 14))

func _draw_left() -> void:
	var c := app.world.shown()
	var fx: Dictionary = c.fx
	var facts := Site._glass([Ui.strong("From outside", {}, 15), Site._line("Floor space", "%s m²" % T.num(fx.m2)), Site._line("Floors", str(Campus.floors(c))), Site._line("People in this house", T.num(g.staff.size())), Site._line("Walls", T.t(Style.WALLS[Style.of(c).wall].name))], 250.0, 5)
	var list := [facts, Site._floors(app)]
	var x := app.world.chosen
	if x.kind == "person" and app.world.crowd.people.has(int(x.id)):
		var e: Dictionary = app.world.crowd.people[int(x.id)].staff
		var b := Ui.button("Say hello", func(): _talk(e), "main")
		Ui.disabled(b, "The guide has shown you the door." if now().out else ("You already spoke with them." if int(e.id) in now().met else ""))
		list.append(Site._glass([Ui.row([Ui.face(int(e.look), 42.0, Color(Crowd.SHIRTS.get(e.dept, "7a8088"))), Ui.col([Ui.strong(e.name, {}, 15), Ui.soft(C.ROLES[e.role].name, {}, 13)], 0)], 10), b], 250.0, 8))
	elif x.kind == "room":
		var r := Campus.room(c, int(x.id))
		if r:
			list.append(Site._glass([Ui.strong(Build.ROOMS[r.kind].name, {}, 15), Site._line("Floor space", "%d m²" % r.cells.size())], 250.0, 5))
	elif x.kind == "item":
		var i := Campus.item(c, int(x.id))
		if i:
			list.append(Site._glass([Ui.strong(Build.ITEMS[i.kind].name, {}, 15), Ui.soft(Build.ITEMS[i.kind].text, {}, 13)], 250.0, 5))
	var box := Ui.col(list, 10)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_left = _put(_left, box, Control.PRESET_TOP_LEFT, Vector2(14, 14))

func _picked(_what: Dictionary) -> void:
	_draw_left()

## The room in which something can be seen, the nicest one first.
func _room_for(what: String) -> Dictionary:
	for kind in Visits.LOOKS[what].at:
		for r in app.world.shown().get("rooms", []):
			if r.kind == kind:
				return r
	return {}

func _look(what: String) -> void:
	var r := _room_for(what)
	if r.is_empty():
		return
	var b := Campus.box_of(r)
	app.world.set_level(int(r.floor))
	app.world.rig.focus(Vector3(b.get_center().x, 0, b.get_center().y), 26.0)
	app.world.choose("room", int(r.id))
	Game.act(Visits.look(Game.w, what))
	draw_all()

func _talk(e: Dictionary) -> void:
	Game.act(Visits.talk(Game.w, e))
	draw_all()
