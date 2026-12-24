class_name RackMap
extends Control
## All machines of a building as small squares, room by room, coloured by
## their condition. A click goes to the machine itself.

const TENANT := Color("9887ef")

var cells := [] # [[item id, Color, tip, kind], ...]
var action := Callable()
var _at := -1

static func shade(hp: float) -> Color:
	return Color("d8443c").lerp(Color("e8a33a"), clampf((hp - 20.0) / 40.0, 0.0, 1.0)) if hp < 60.0 else Color("e8a33a").lerp(Color("2fae7a"), clampf((hp - 60.0) / 35.0, 0.0, 1.0))

static func of_place(app: App, w: Dictionary, p: int) -> RackMap:
	var m := RackMap.new()
	var c := Centre.plan(w, p)
	var owners := Cloud.map(w, p)
	var list: Array = c.items.filter(func(i): return Ops.PIECES.has(i.kind))
	list.sort_custom(func(a, b): return [Ops.RACKS.has(a.kind), a.floor, a.z, a.x] < [Ops.RACKS.has(b.kind), b.floor, b.z, b.x] if Ops.RACKS.has(a.kind) == Ops.RACKS.has(b.kind) else not Ops.RACKS.has(a.kind))
	for i in list:
		var hp := Ops.condition(i)
		var tip := "%s, %s" % [T.t(Build.ITEMS[i.kind].name), T.pct(hp / 100.0)]
		if i.get("off", false):
			tip += ", " + T.t("out of order")
		if owners.has(int(i.id)):
			tip += ", " + owners[int(i.id)].name
		m.cells.append([int(i.id), Color("ff3b30") if i.get("off", false) else shade(hp), tip, i.kind, owners.has(int(i.id)), i.get("off", false)])
	m.action = func(id): app.visit(p); app.world.choose("item", id)
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.custom_minimum_size = Vector2(240, 130)
	m.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return m

static func legend(w: Dictionary, p: int) -> Control:
	var out := Ui.flow([RackView._key(shade(100.0), T.t("Good")), RackView._key(shade(60.0), T.t("Worn")), RackView._key(shade(20.0), T.t("About to fail")), RackView._key(Color("ff3b30"), T.t("out of order"))], 14)
	if not Cloud.at(w, p).is_empty():
		out.add_child(RackView._key(TENANT, T.t("Tenants")))
	return out

func _side() -> float:
	var n := maxi(1, cells.size())
	var s := 22.0
	while s > 5.0 and ceilf(n / floorf(size.x / s)) * s > size.y:
		s -= 1.0
	return s

func _place(k: int, s: float) -> Rect2:
	var wide := maxi(1, int(size.x / s))
	return Rect2(Vector2((k % wide) * s, (k / wide) * s) + Vector2.ONE, Vector2(s - 2.0, s - 2.0))

func _draw() -> void:
	var s := _side()
	for k in cells.size():
		var r := _place(k, s)
		draw_rect(r, cells[k][1])
		if not cells[k][3] in Ops.RACKS and s > 9.0: # power and cooling are round
			draw_circle(r.get_center(), s * 0.22, Color(0, 0, 0, 0.45))
		if cells[k][4]:
			draw_rect(r, TENANT, false, 2.0)
		if cells[k][5] and s > 9.0:
			draw_line(r.position + Vector2(3, 3), r.end - Vector2(3, 3), Color.WHITE, 1.5)
			draw_line(Vector2(r.end.x - 3, r.position.y + 3), Vector2(r.position.x + 3, r.end.y - 3), Color.WHITE, 1.5)
	if _at >= 0 and _at < cells.size():
		draw_rect(_place(_at, s).grow(1.0), Color.WHITE, false, 1.5)

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouse:
		var s := _side()
		var k := int(e.position.y / s) * maxi(1, int(size.x / s)) + int(e.position.x / s)
		k = k if k >= 0 and k < cells.size() else -1
		if k != _at:
			_at = k
			tooltip_text = cells[k][2] if k >= 0 else ""
			queue_redraw()
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and k >= 0:
			accept_event()
			action.call_deferred(cells[k][0])
