class_name Shapes
extends RefCounted
## Small charts for the dashboard: a line without axes, and a ring.

## The course of a figure at a glance; the exact values are in the chart it stands for.
static func spark(points: Array, color: Color, size := Vector2(86, 34)) -> Control:
	var c := Control.new()
	c.custom_minimum_size = size
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		if points.size() < 2:
			return
		var lo: float = points.min()
		var hi: float = points.max()
		var span := maxf(hi - lo, maxf(absf(hi) * 0.02, 0.0001))
		var p := PackedVector2Array()
		for i in points.size():
			p.append(Vector2(c.size.x * i / (points.size() - 1.0), c.size.y - 4.0 - (points[i] - lo) / span * (c.size.y - 8.0)))
		var under := p.duplicate()
		under.append(Vector2(c.size.x, c.size.y))
		under.append(Vector2(0, c.size.y))
		var shades := PackedColorArray()
		for q in under:
			shades.append(Color(color, 0.26 * (1.0 - q.y / c.size.y)))
		if hi > lo:
			c.draw_polygon(under, shades)
		c.draw_polyline(p, color, 1.7, true))
	return c

## parts: [[name, value, colour], ...]. The names stand beside the ring with their share.
static func ring(parts: Array, middle: String, below: String, form: Callable) -> Control:
	var sum := 0.0
	for x in parts:
		sum += x[1]
	var c := Control.new()
	c.custom_minimum_size = Vector2(150, 150)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.draw.connect(func():
		var mid := c.size / 2.0
		var r := minf(c.size.x, c.size.y) / 2.0 - 12.0
		var from := -PI / 2.0
		if sum <= 0.0:
			c.draw_arc(mid, r, 0.0, TAU, 64, Ui.LINE, 20.0, true)
		for x in parts:
			var long: float = TAU * x[1] / maxf(0.0001, sum)
			if long > 0.03:
				c.draw_arc(mid, r, from + 0.012, from + long - 0.012, maxi(3, int(long * 26.0)), x[2], 20.0, true)
			from += long
		var w := Ui.head.get_string_size(middle, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		c.draw_string(Ui.head, mid + Vector2(-w / 2.0, 4), middle, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Ui.INK)
		var v := Ui.body.get_string_size(below, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		c.draw_string(Ui.body, mid + Vector2(-v / 2.0, 21), below, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Ui.SOFT))
	var names := Ui.col([], 7)
	names.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for x in parts:
		var dot := Control.new()
		dot.custom_minimum_size = Vector2(10, 10)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.draw.connect(func(): dot.draw_circle(dot.size / 2.0, 4.5, x[2], true, -1.0, true))
		var l := Ui.text(x[0], {}, 14, Ui.SOFT)
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		names.add_child(Ui.row([dot, Ui.grow(l), Ui.text(form.call(x[1] / maxf(0.0001, sum)), {}, 14)], 8))
	return Ui.row([c, names], 16)
