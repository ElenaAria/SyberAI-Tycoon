class_name Patch
extends Control
## The cupboard with the cables: a click turns a piece, and when all three
## machines have light, the work is done.

signal done

const CELL := 78.0
var p := {}
var _spin := {} # cell -> how far it still has to turn
var _on := {}
var _t := 0.0
var _won := -1.0
var _over := -1

static func of(p_: Dictionary) -> Patch:
	var c := Patch.new()
	c.p = p_
	c.custom_minimum_size = Vector2(p_.w * CELL + 150.0, p_.h * CELL + 24.0)
	c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	c._on = Cables.live(p_)
	if Cables.solved(p_):
		c._won = 9.0
	return c

func _origin() -> Vector2:
	return Vector2(75.0, 12.0)

func _cell(at: Vector2) -> int:
	var q := (at - _origin()) / CELL
	return int(q.y) * int(p.w) + int(q.x) if q.x >= 0.0 and q.y >= 0.0 and q.x < p.w and q.y < p.h else -1

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		_over = _cell(e.position)
	elif e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		var i := _cell(e.position)
		if i >= 0 and _won < 0.0 and p.cells[i] != 0:
			Cables.turn(p, i)
			_spin[i] = _spin.get(i, 0.0) - PI / 2.0
			_on = Cables.live(p)
			if Cables.solved(p):
				_won = 0.0
		accept_event()

func _process(delta: float) -> void:
	_t += delta
	for i in _spin.keys():
		_spin[i] = move_toward(_spin[i], 0.0, delta * 11.0)
		if _spin[i] == 0.0:
			_spin.erase(i)
	if _won >= 0.0 and _won < 5.0:
		_won += delta
		if _won > 1.1:
			_won = 9.0
			done.emit()
	queue_redraw()

func _draw() -> void:
	var o := _origin()
	var size_ := Vector2(p.w, p.h) * CELL
	draw_style_box(Ui.box(Color("0b1017"), 10, Color("2c3949"), Vector2.ZERO), Rect2(o - Vector2(8, 8), size_ + Vector2(16, 16)))
	for i in p.cells.size():
		var r := Rect2(o + Vector2(i % int(p.w), i / int(p.w)) * CELL, Vector2(CELL, CELL)).grow(-3.0)
		draw_style_box(Ui.box(Color("16202c") if i != _over or p.cells[i] == 0 or _won >= 0.0 else Color("1f2d3d"), 6, Color("243243"), Vector2.ZERO), r)
		for k in 4: # screws
			draw_circle(r.position + Vector2(7 + (k % 2) * (r.size.x - 14), 7 + k / 2 * (r.size.y - 14)), 1.8, Color("3a4a5d"), true, -1.0, true)
	for i in p.cells.size():
		_piece(i)
	# where it comes from, and where it has to go
	var from := o + Vector2(0, (int(p.from) / int(p.w) + 0.5) * CELL)
	draw_line(from - Vector2(40, 0), from + Vector2(6, 0), Color("f28d35"), 9.0, true)
	draw_style_box(Ui.box(Color("2b2118"), 8, Color("f28d35"), Vector2.ZERO, 2), Rect2(from - Vector2(70, 26), Vector2(40, 52)))
	Icons.draw(self, "energy", from - Vector2(62, 12), 24.0, Color("f8b66a"))

func _piece(i: int) -> void:
	var mask: int = p.cells[i]
	if mask == 0:
		return
	var at := _origin() + (Vector2(i % int(p.w), i / int(p.w)) + Vector2(0.5, 0.5)) * CELL
	var on: bool = _on.has(i)
	var color := Color("f28d35") if on else Color("5b6b7e")
	if _won >= 0.0 and on:
		color = Color("3fc48a")
	var spin: float = _spin.get(i, 0.0)
	var n := 0
	for d in [Cables.N, Cables.E, Cables.S, Cables.W]:
		if mask & d:
			n += 1
			var way: Vector2 = {Cables.N: Vector2.UP, Cables.E: Vector2.RIGHT, Cables.S: Vector2.DOWN, Cables.W: Vector2.LEFT}[d]
			way = way.rotated(spin)
			draw_line(at, at + way * CELL * 0.5, color.darkened(0.45), 15.0, true)
			draw_line(at, at + way * CELL * 0.5, color, 9.0, true)
			draw_line(at + way.orthogonal() * 2.0, at + way * CELL * 0.5 + way.orthogonal() * 2.0, color.lightened(0.35), 2.0, true)
			if on:
				var f := fposmod(_t * 1.3, 1.0)
				draw_circle(at + way * CELL * 0.5 * f, 2.6, Color(1, 1, 1, 0.75 * (1.0 - absf(f - 0.5))), true, -1.0, true)
	draw_circle(at, 9.0, color.darkened(0.45), true, -1.0, true)
	draw_circle(at, 6.0, color, true, -1.0, true)
	if i in p.to: # a machine that waits for power
		var r := Rect2(at - Vector2(19, 19), Vector2(38, 38))
		draw_style_box(Ui.box(Color("0f3a28") if on else Color("3a1c1a"), 7, Color("3fc48a") if on else Color("e0584d"), Vector2.ZERO, 2), r)
		for k in 3:
			draw_rect(Rect2(r.position + Vector2(7, 8 + k * 8), Vector2(17, 4)), Color("3fc48a", 0.7) if on else Color("80443f"))
			draw_circle(r.position + Vector2(30, 10 + k * 8), 2.0, (Color("9dffcf") if fmod(_t * 3.0 + k, 2.0) > 0.6 else Color("3fc48a")) if on else Color("e0584d"), true, -1.0, true)

## The window with the cupboard. what: "service" with an outage, or "machine" with a repair.
static func open(app: App, w: Dictionary, what: String, id: int, name: String) -> void:
	var kept: Dictionary = app.ui_state.get_or_add("cables", {})
	var key := "%s %d" % [what, id]
	if not kept.has(key):
		kept[key] = Cables.tangle(id + (5000 if what == "machine" else 0), 6, 4)
	var p_: Dictionary = kept[key]
	app.dialog("Repair it yourself", func(a: App, b: VBoxContainer):
		b.add_child(Ui.para("{name} stands still because of this cupboard. Click on a piece of cable to turn it. All three machines need power.", {"name": name}, 15))
		var c := Patch.of(p_)
		c.done.connect(func():
			var err := Cables.mend_service(w, id) if what == "service" else Cables.mend_machine(w, id)
			kept.erase(key)
			a.close_dialog()
			Game.act(err, "It runs again. Your sleeves are black."))
		b.add_child(c)
		b.add_child(Ui.row([Ui.grow(Ui.soft("It costs you a little energy, and no money. The clock stands still meanwhile.", {}, 13)), Ui.button("Let the others do it", a.close_dialog, "link")], 10)), 700.0)
