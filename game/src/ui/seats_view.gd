class_name SeatsView
extends Control
## Parliament from above: every seat in the colour of its party.

var parts := [] # [[color, share]]

static func of(parts_: Array, high := 170.0) -> SeatsView:
	var v := SeatsView.new()
	v.parts = parts_
	v.custom_minimum_size = Vector2(300, high)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return v

func _draw() -> void:
	var mid := Vector2(size.x / 2.0, size.y - 14.0)
	var far := minf(size.x / 2.0 - 12.0, size.y - 26.0)
	var seats := []
	var rows := 7
	for r in rows:
		var d := far * (0.42 + 0.58 * r / (rows - 1.0))
		var n := int(PI * d / (far * 0.088))
		for k in n:
			seats.append([PI * k / (n - 1.0), d])
	seats.sort_custom(func(a, b): return a[0] < b[0])
	var at := 0
	var sum := 0.0
	for p in parts:
		sum += p[1]
		var until := roundi(seats.size() * sum)
		while at < until and at < seats.size():
			var s: Array = seats[at]
			draw_circle(mid + Vector2(-cos(s[0]), -sin(s[0])) * s[1], far * 0.033, p[0], true, -1.0, true)
			at += 1
	draw_rect(Rect2(mid - Vector2(24, 9), Vector2(48, 9)), Color("3a4a5c"))
	draw_rect(Rect2(mid - Vector2(9, 18), Vector2(18, 10)), Color("52667c"))
