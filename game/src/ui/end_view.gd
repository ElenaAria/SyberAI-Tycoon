class_name EndView
extends Control
## A picture for each way the story can end: the city, its sky, and what
## stands above it.

const LOOKS := {
	"": ["101c33", "31517a", "f0b27a"], "over": ["12141a", "2b2d33", "4a4d55"], "golden": ["2b5c9e", "f7c873", "fff2c2"], "council": ["173f5f", "7fc1c9", "f4f1de"], "throne": ["1a1033", "7b3f8c", "f6c453"],
	"off": ["05080f", "14202f", "f2a65a"], "pause": ["24415c", "9bb7c4", "ffffff"], "storm": ["12070d", "5e1b26", "ff5d3a"], "escape": ["020711", "0c2c3d", "4be0c3"], "second": ["2a3950", "b0a090", "ffe0b0"], "mistake": ["1b1214", "4d3a35", "d9643a"],
}

var id := ""
var tint := Color("f28d35")
var _t := 0.0

static func of(id_: String, tint_: Color, height := 250.0) -> EndView:
	var v := EndView.new()
	v.id = id_ if LOOKS.has(id_) else ""
	v.tint = tint_
	v.custom_minimum_size = Vector2(300, height)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.clip_contents = true
	return v

func _process(delta: float) -> void:
	if is_visible_in_tree():
		_t += delta
		queue_redraw()

func _draw() -> void:
	var look: Array = LOOKS[id]
	var up := Color(look[0])
	var low := Color(look[1])
	var light := Color(look[2])
	var w := size.x
	var h := size.y
	var ground := h * 0.86
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(w, 0), Vector2(w, ground), Vector2(0, ground)]), PackedColorArray([up, up, low, low]))
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var mid := Vector2(w * 0.5, ground)
	if id in ["", "off", "escape", "throne", "over"]: # stars
		for k in 70:
			var p := Vector2(rng.randf() * w, rng.randf() * h * 0.6)
			draw_circle(p, 0.6 + rng.randf(), Color(1, 1, 1, 0.25 + 0.35 * absf(sin(_t * 0.8 + k))))
	match id:
		"golden", "second", "pause": # the sun comes up
			var y := ground - h * (0.30 if id == "golden" else 0.14) - minf(1.0, _t * 0.12) * h * 0.08
			if id == "golden":
				for k in 14:
					var a := PI + PI * (k + 0.5) / 14.0 + sin(_t * 0.2) * 0.05
					draw_colored_polygon(PackedVector2Array([Vector2(w * 0.5, y), Vector2(w * 0.5, y) + Vector2(cos(a - 0.05), sin(a - 0.05)) * w, Vector2(w * 0.5, y) + Vector2(cos(a + 0.05), sin(a + 0.05)) * w]), Color(light, 0.10))
			for k in 5:
				draw_circle(Vector2(w * 0.5, y), h * (0.13 + 0.05 * k), Color(light, 0.16))
			draw_circle(Vector2(w * 0.5, y), h * 0.12, light)
		"council": # the world, and hands around it
			var c := Vector2(w * 0.5, h * 0.36)
			draw_circle(c, h * 0.30, Color(light, 0.10))
			draw_circle(c, h * 0.21, Color("2f7f93"))
			for k in 5:
				var ring := PackedVector2Array()
				for q in 33: # lines from pole to pole, turning
					ring.append(c + Vector2(cos(TAU * q / 32.0) * cos(_t * 0.25 + k * 0.63), sin(TAU * q / 32.0)) * h * 0.21)
				draw_polyline(ring, Color(light, 0.32), 1.3, true)
				var high := (k - 2) * h * 0.075
				var half := sqrt(maxf(0.0, pow(h * 0.21, 2.0) - high * high))
				draw_line(c + Vector2(-half, high), c + Vector2(half, high), Color(light, 0.22), 1.1, true)
			for k in 12:
				var a := TAU * k / 12.0 + _t * 0.12
				draw_circle(c + Vector2(cos(a), sin(a) * 0.45) * h * 0.40, 4.5, Color.from_hsv(k / 12.0, 0.45, 0.95))
		"storm", "mistake":
			for k in 9:
				var x := fposmod(rng.randf() * w + _t * (12.0 + 9.0 * k), w + 260.0) - 130.0
				var y := h * (0.10 + 0.05 * k * 0.6)
				for q in 4:
					draw_circle(Vector2(x + q * 34.0, y + sin(q * 2.0) * 7.0), 27.0 - q * 3.0, Color(up.lightened(0.10), 0.85))
			if id == "storm" and fmod(_t, 3.1) < 0.22:
				var p := Vector2(w * (0.25 + 0.5 * fposmod(floorf(_t / 3.1) * 0.37, 1.0)), h * 0.2)
				for q in 6:
					var n := p + Vector2(rng.randf_range(-24, 24), h * 0.1)
					draw_line(p, n, Color(1, 0.95, 0.85), 2.6, true)
					p = n
		"throne": # one tower over everything
			for k in 8:
				var a := -PI / 2.0 + (k - 3.5) * 0.22 + sin(_t * 0.5 + k) * 0.03
				draw_line(Vector2(w * 0.5, h * 0.24), Vector2(w * 0.5, h * 0.24) + Vector2(cos(a), sin(a)) * h, Color(light, 0.10), 9.0)
	# the city
	var x := -10.0
	var k := 0
	var dark := low.darkened(0.72) if id != "golden" else Color("2a3d5c")
	while x < w + 20.0:
		var wide := rng.randf_range(24.0, 54.0)
		var tall := rng.randf_range(0.14, 0.42) * h
		if absf(x + wide / 2.0 - w * 0.5) < 60.0:
			tall *= 0.55
		var r := Rect2(x, ground - tall, wide - 3.0, tall)
		draw_rect(r, dark.lightened(rng.randf() * 0.06))
		for a in range(3, int(wide) - 8, 8):
			for b in range(6, int(tall) - 5, 11):
				var on := rng.randf()
				var lit: bool = on < {"off": 0.35, "storm": 0.10, "escape": 0.45, "over": 0.05, "mistake": 0.16, "golden": 0.5}.get(id, 0.4)
				if id == "storm" and on < 0.3 and sin(_t * 9.0 + on * 90.0) > 0.7:
					lit = true
				if lit:
					draw_rect(Rect2(r.position + Vector2(a, b), Vector2(4, 5)), Color(light, 0.75) if id != "escape" else Color("4be0c3", 0.4 + 0.4 * sin(_t * 1.4 + on * 40.0)))
		x += wide
		k += 1
	# our own house in the middle
	var tall := h * (0.62 if id == "throne" else 0.36)
	var own := Rect2(mid.x - 34, ground - tall, 68, tall)
	draw_rect(own, Color("22303f") if id != "over" else Color("1c1e23"))
	draw_rect(Rect2(own.position, Vector2(68, 5)), tint if id != "over" else Color("3a3d45"))
	for a in 5:
		for b in int(tall / 13.0) - 1:
			var glow: bool = id not in ["over", "off", "escape"] or (id == "off" and a == 2 and b == 1)
			draw_rect(Rect2(own.position + Vector2(7 + a * 12, 12 + b * 13), Vector2(7, 7)), Color(tint.lightened(0.45), 0.9) if glow else Color(0, 0, 0, 0.35))
	if id == "escape": # it leaves through every cable
		for q in 9:
			var goal := Vector2(w * (0.04 + 0.115 * q), h * 0.12)
			draw_line(Vector2(mid.x, own.position.y), goal, Color("4be0c3", 0.22), 1.2, true)
			var u := fposmod(_t * 0.35 + q * 0.21, 1.0)
			draw_circle(Vector2(mid.x, own.position.y).lerp(goal, u), 3.0, Color("aef7e8"))
	if id == "over":
		draw_line(own.position + Vector2(12, 30), own.end - Vector2(12, 40), Color("6b5a48"), 5.0)
		draw_line(own.position + Vector2(56, 30), own.position + Vector2(12, tall - 40), Color("6b5a48"), 5.0)
	draw_rect(Rect2(0, ground, w, h - ground), dark.darkened(0.35))
	if id in ["golden", "council", "pause", "second", ""]: # people come out to look
		for q in 26:
			var p := Vector2(w * (0.03 + 0.037 * q) + sin(_t * 0.6 + q) * 3.0, ground + 6.0 + (q % 3) * 5.0)
			draw_rect(Rect2(p, Vector2(4, 9)), Color.from_hsv(fposmod(q * 0.17, 1.0), 0.3, 0.55))
			draw_circle(p + Vector2(2, -2), 2.4, Color("d8a884"))
