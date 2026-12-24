class_name Bout
extends Control
## A cup of the arena, played before one's eyes: the tree of matches on the
## left, the present match with its answers on the right.

const STEP := 1.15 # seconds a question takes
var c := {}
var _t := 0.0
var fast := false

static func of(cup: Dictionary) -> Bout:
	var b := Bout.new()
	b.c = cup
	b.custom_minimum_size = Vector2(840, 400)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return b

func _process(delta: float) -> void:
	if is_visible_in_tree():
		_t += delta * (6.0 if fast else 1.0)
		queue_redraw()

func finished() -> bool:
	return _t > _start(2, 0) + _long()

func _long() -> float:
	return STEP * (Arena.ROUNDS + 1.4)

func _start(stage: int, game: int) -> float: # only matches of ours are played slowly
	var t := 0.6
	for s in c.stages.size():
		for g in c.stages[s].size():
			if s == stage and g == game:
				return t
			t += _long() if _shown(s, g) else 0.35
	return t

func _shown(s: int, g: int) -> bool:
	return s == 2 or "me" in [c.stages[s][g].a, c.stages[s][g].b]

func _text(s: String, at: Vector2, size_: int, color: Color, wide := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT, bold := false) -> void:
	var f: Font = Ui.bold if bold else get_theme_default_font()
	draw_string(f, at, s, align, wide, size_, color)

func _draw() -> void:
	var left := 330.0
	var tall := size.y - 20.0
	var active := []
	for s in c.stages.size():
		var games: Array = c.stages[s]
		for g in games.size():
			var x: Dictionary = games[g]
			var h := tall / games.size()
			var y := 10.0 + h * (g + 0.5)
			var at := Vector2(6.0 + s * 110.0, y)
			var begun := _t >= _start(s, g)
			var over := _t >= _start(s, g) + (_long() if _shown(s, g) else 0.3)
			if begun and not over and _shown(s, g):
				active = [s, g]
			for k in 2:
				var id: String = x.a if k == 0 else x.b
				var known: bool = s == 0 or _t >= _start(s - 1, g * 2 + k) + (_long() if _shown(s - 1, g * 2 + k) else 0.3)
				var n: Dictionary = c.names[id]
				var lost: bool = over and x.win != id
				var box_ := Rect2(at + Vector2(0, -21 + k * 21), Vector2(102, 20))
				draw_rect(box_, Color("33241a") if n.mine else Color("16202c"))
				draw_rect(Rect2(box_.position, Vector2(3, 20)), Color(n.color) if known else Color("243242"))
				if known:
					_text(n.name, box_.position + Vector2(8, 14.5), 11, Ui.FAINT if lost else (Ui.ACCENT if n.mine else Ui.INK), 74, HORIZONTAL_ALIGNMENT_LEFT, n.mine)
					if over:
						_text(str(int(x.pa if k == 0 else x.pb)), box_.position + Vector2(84, 14.5), 11, Ui.FAINT if lost else Ui.INK, 14, HORIZONTAL_ALIGNMENT_RIGHT, true)
			if s < 2: # the way to the next match
				var to: float = 10.0 + (tall / c.stages[s + 1].size()) * (int(g / 2.0) + 0.5)
				var line := Color("3d5064") if over else Color("1d2937")
				draw_polyline([at + Vector2(102, 0), at + Vector2(106, 0), Vector2(at.x + 106, to), Vector2(at.x + 110, to)], line, 1.5)
	if active.is_empty() and finished():
		active = [2, 0]
	if active.is_empty():
		return
	var x: Dictionary = c.stages[active[0]][active[1]]
	var t := (_t - _start(active[0], active[1])) / STEP
	var ox := left + 24.0
	var wide := size.x - ox - 6.0
	draw_rect(Rect2(ox - 12, 4, wide + 16, size.y - 8), Color("0c1420"))
	_text(T.t(["Quarter final", "Semi final", "Final"][active[0]]), Vector2(ox, 28), 14, Ui.SOFT)
	var a: Dictionary = c.names[x.a]
	var b: Dictionary = c.names[x.b]
	_text(a.name, Vector2(ox, 60), 19, Ui.ACCENT if a.mine else Ui.INK, wide * 0.42, HORIZONTAL_ALIGNMENT_LEFT, true)
	_text(a.who, Vector2(ox, 78), 12, Ui.SOFT, wide * 0.42)
	_text(b.name, Vector2(ox + wide * 0.58, 60), 19, Ui.ACCENT if b.mine else Ui.INK, wide * 0.42, HORIZONTAL_ALIGNMENT_RIGHT, true)
	_text(b.who, Vector2(ox + wide * 0.58, 78), 12, Ui.SOFT, wide * 0.42, HORIZONTAL_ALIGNMENT_RIGHT)
	var pa := 0
	var pb := 0
	for k in x.rounds.size():
		var q: Dictionary = x.rounds[k]
		var u := clampf(t - k, 0.0, 1.0)
		if u <= 0.0:
			break
		var y: float = 128.0 + k * 46.0
		_text(T.t(Ai.DIMS[q.dim]), Vector2(ox, y - 8), 12, Ui.SOFT, wide, HORIZONTAL_ALIGNMENT_CENTER)
		var grow := 1.0 - pow(1.0 - minf(1.0, u / 0.7), 3.0)
		var won_a: bool = q.a > q.b
		var show := u > 0.72
		var half := wide / 2.0 - 8.0
		var top := maxf(60.0, maxf(q.a, q.b) * 1.1)
		var wa: float = half * q.a / top * grow
		var wb: float = half * q.b / top * grow
		draw_rect(Rect2(ox + half - wa, y, wa, 13), (Color(a.color) if a.color != "7a8088" else Color("5b6b7c")) if won_a or not show else Color("2b3846"))
		draw_rect(Rect2(ox + half + 16, y, wb, 13), (Color(b.color) if b.color != "7a8088" else Color("5b6b7c")) if not won_a or not show else Color("2b3846"))
		if show:
			if won_a: pa += 1
			else: pb += 1
			draw_circle(Vector2(ox + (half - wa - 10 if won_a else half + 26 + wb), y + 6.5), 4.0, Ui.GOOD)
	_text("%d : %d" % [pa, pb], Vector2(ox, 66), 30, Ui.INK, wide, HORIZONTAL_ALIGNMENT_CENTER, true)
	if t > Arena.ROUNDS + 0.2:
		var who: Dictionary = c.names[x.win]
		_text(T.t("{name} wins the cup!" if active[0] == 2 else "{name} goes on", {"name": who.name}), Vector2(ox, size.y - 26), 17, Ui.GOOD if who.mine else Ui.INK, wide, HORIZONTAL_ALIGNMENT_CENTER, true)
		if active[0] == 2 and who.mine:
			var rng := RandomNumberGenerator.new()
			rng.seed = 3
			for k in 60:
				var p := Vector2(ox + rng.randf() * wide, fposmod(rng.randf() * size.y + _t * (40.0 + rng.randf() * 40.0), size.y))
				draw_rect(Rect2(p, Vector2(4, 6)), [Ui.ACCENT, Ui.GOOD, Color("e6c34a"), Color("8d79d6")][k % 4])
