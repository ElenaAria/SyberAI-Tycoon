class_name Chart
extends Control
## Lines or bars with one axis, a legend when there is more than one series,
## and the exact figures under the pointer.

var series := [] # [{name, color, points: [float], fill?, dash?}]; NAN leaves a gap
var labels := [] # one for each point
var form := Callable(T, "short")
var bars := false
var low_zero := true
var _hover := -1

static func lines(series_: Array, labels_: Array, form_: Callable, height := 170.0, bars_ := false) -> Control:
	var c := Chart.new()
	c.series = series_
	c.labels = labels_
	c.form = form_
	c.bars = bars_
	c.custom_minimum_size = Vector2(120, height)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if series_.size() < 2:
		return c
	var keys := Ui.flow([], 14)
	for s in series_:
		var dot := ColorRect.new()
		dot.color = s.color
		dot.custom_minimum_size = Vector2(12, 4)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var k := Ui.row([dot, Ui.text(s.name, {}, 13, Ui.SOFT)], 6)
		k.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		keys.add_child(k)
	return Ui.col([keys, c], 4)

func _ready() -> void:
	mouse_exited.connect(func(): _hover = -1; queue_redraw())

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		queue_redraw()

func _nice(v: float) -> float:
	if v <= 0.0:
		return 1.0
	var p := pow(10.0, floorf(log(v) / log(10.0)))
	for m in [1.0, 2.0, 2.5, 5.0, 10.0]:
		if m * p >= v:
			return m * p
	return v

func _draw() -> void:
	var n := labels.size()
	var font := Ui.body
	if n < (1 if bars else 2):
		draw_string(font, Vector2(0, 22), T.t("The first figures appear after a few weeks."), HORIZONTAL_ALIGNMENT_LEFT, size.x, 14, Ui.SOFT)
		return
	var hi := -1e30
	var lo := 0.0 if low_zero else 1e30
	for s in series:
		for v in s.points:
			if is_nan(v):
				continue
			hi = maxf(hi, v)
			lo = minf(lo, v)
	hi = maxf(hi, 0.0)
	var step := _nice((hi - lo) / 3.0)
	hi = maxf(step, ceilf(hi / step - 0.0001) * step)
	lo = floorf(lo / step) * step
	var left := 0.0
	var ticks := []
	var y := lo
	while y <= hi + step * 0.01:
		ticks.append(y)
		left = maxf(left, font.get_string_size(form.call(y), HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x)
		y += step
	var area := Rect2(left + 10.0, 8.0, size.x - left - 18.0, size.y - 30.0)
	var py := func(v: float) -> float: return area.end.y - (v - lo) / (hi - lo) * area.size.y
	for t in ticks:
		draw_line(Vector2(area.position.x, py.call(t)), Vector2(area.end.x, py.call(t)), Ui.LINE if t != 0.0 else Ui.EDGE, 1.0)
		draw_string(font, Vector2(0, py.call(t) + 4.0), form.call(t), HORIZONTAL_ALIGNMENT_RIGHT, left, 12, Ui.SOFT)
	var wide: float = area.size.x / n if bars else area.size.x / (n - 1)
	var px := func(i: int) -> float: return area.position.x + wide * (i + 0.5 if bars else float(i))
	for i in [0, n - 1] if n > 1 else [0]:
		var s: String = labels[i]
		var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		draw_string(font, Vector2(clampf(px.call(i) - w / 2.0, area.position.x, area.end.x - w), size.y - 6.0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Ui.SOFT)
	var mouse := get_local_mouse_position()
	_hover = -1
	if Rect2(Vector2.ZERO, size).has_point(mouse) and is_visible_in_tree():
		_hover = clampi(int((mouse.x - area.position.x) / wide) if bars else roundi((mouse.x - area.position.x) / wide), 0, n - 1)
	if bars:
		var each: float = minf(26.0, (wide - 4.0) / series.size())
		for k in series.size():
			for i in n:
				var v: float = series[k].points[i]
				var x: float = px.call(i) - each * series.size() / 2.0 + each * k + 1.0
				var a: float = py.call(maxf(v, 0.0))
				var b: float = py.call(minf(v, 0.0))
				if b - a > 0.5:
					var sb := Ui.box(series[k].color if _hover < 0 or _hover == i else series[k].color.lerp(Ui.CARD, 0.55), 0, Color.TRANSPARENT, Vector2.ZERO)
					var r := int(minf(4.0, each / 2.0))
					if v >= 0.0:
						sb.corner_radius_top_left = r
						sb.corner_radius_top_right = r
					else:
						sb.corner_radius_bottom_left = r
						sb.corner_radius_bottom_right = r
					draw_style_box(sb, Rect2(x, a, each - 2.0, b - a))
	else:
		for s in series:
			var pts := PackedVector2Array()
			for i in n:
				if is_nan(s.points[i]): # a gap: what came before is a line of its own
					if pts.size() > 1:
						draw_polyline(pts, s.color, 2.0, true)
					pts = PackedVector2Array()
					continue
				pts.append(Vector2(px.call(i), py.call(s.points[i])))
			if pts.size() < 2:
				if pts:
					draw_circle(pts[0], 3.0, s.color, true, -1.0, true)
				continue
			if s.get("fill", false):
				var under := pts.duplicate()
				under.append(Vector2(pts[-1].x, area.end.y))
				under.append(Vector2(pts[0].x, area.end.y))
				var shades := PackedColorArray()
				for q in under:
					shades.append(Color(s.color, 0.30 * (1.0 - (q.y - area.position.y) / area.size.y)))
				if hi > lo and Geometry2D.triangulate_polygon(under).size() > 0:
					draw_polygon(under, shades)
			if s.get("dash", false):
				for i in pts.size() - 1:
					draw_dashed_line(pts[i], pts[i + 1], s.color, 1.5, 6.0, true, true)
				continue
			draw_polyline(pts, s.color, 2.0, true)
			draw_circle(pts[-1], 4.0, Ui.CARD, true, -1.0, true)
			draw_circle(pts[-1], 3.0, s.color, true, -1.0, true)
	if _hover < 0:
		return
	if not bars:
		draw_line(Vector2(px.call(_hover), area.position.y), Vector2(px.call(_hover), area.end.y), Ui.EDGE, 1.0)
		for s in series:
			if is_nan(s.points[_hover]):
				continue
			draw_circle(Vector2(px.call(_hover), py.call(s.points[_hover])), 5.0, Ui.CARD, true, -1.0, true)
			draw_circle(Vector2(px.call(_hover), py.call(s.points[_hover])), 4.0, s.color, true, -1.0, true)
	var rows := [[labels[_hover], Color.TRANSPARENT]]
	for s in series:
		if is_nan(s.points[_hover]):
			continue
		rows.append([(T.t(s.name) + "  " if series.size() > 1 else "") + form.call(s.points[_hover]), s.color])
	var w := 0.0
	for r in rows:
		w = maxf(w, font.get_string_size(r[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x)
	w += 32.0
	var h := rows.size() * 18.0 + 10.0
	var at := Vector2(px.call(_hover) + 12.0, area.position.y)
	if at.x + w > size.x:
		at.x = px.call(_hover) - w - 12.0
	draw_style_box(Ui.box(Color("1c2937"), 6, Ui.EDGE), Rect2(at, Vector2(w, h)))
	for i in rows.size():
		if i > 0:
			draw_rect(Rect2(at + Vector2(9, i * 18.0 + 12.0), Vector2(8, 4)), rows[i][1])
		draw_string(Ui.bold if i == 0 else font, at + Vector2(9.0 if i == 0 else 23.0, i * 18.0 + 18.0), rows[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Ui.INK)
