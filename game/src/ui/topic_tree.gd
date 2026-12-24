class_name TopicTree
extends Control
## The research tree: topics from left to right by company stage, joined to
## what they need. Each topic is a button; the chosen one is explained below.

const PLACES := {
	"nets": [0, 0.5], "tokenizers": [0, 2.3], "clean_data": [0, 4.6], "eval_suite": [0, 6.3],
	"transformer": [1, 0.5], "finetune": [1, 1.6], "adapters": [1, 2.7], "quant": [1, 3.8], "instruct": [1, 5.2],
	"context_windows": [2, 0.0], "qlora": [2, 1.0], "dist_train": [2, 2.0], "vision_audio": [2, 3.0], "multilingual": [2, 4.0], "retrieval": [2, 5.0], "preference": [2, 6.0],
	"distill": [3, 0.0], "batching": [3, 1.0], "cluster_ops": [3, 2.0], "moe": [3, 3.0], "auto_label": [3, 4.0], "long_context": [3, 5.0], "synthetic": [3, 6.0], "safety": [3, 7.0],
	"large_runs": [4, 2.6], "reasoning": [4, 5.0], "medical": [4, 7.0],
	"robot_control": [5, 3.9], "tools": [5, 5.0],
	"world_models": [5, 6.2], "light_chips": [6, 0.0], "continual": [6, 6.2],
	"quantum": [7, 0.0], "brains": [8, 0.0], "makers": [8, 3.0],
	"own_silicon": [6, 1.3], "frontier_runs": [6, 2.9], "self_improve": [6, 5.0],
}
## The years before 2017, from left to right by time. Whoever starts later knows them already.
const PAST := {
	"expert": [0, 0.0], "examples": [0, 1.0], "speech": [1, 0.0], "recommend": [1, 1.0], "search": [2, 0.0], "deep": [2, 1.0],
	"card_math": [3, 0.0], "web_scale": [3, 1.0], "vision": [4, 0.0], "vectors": [4, 1.0], "gan": [5, 0.0], "translate": [5, 1.0], "attention": [6, 1.0],
}
## Machines, buildings, electricity and the craft of training.
const OPS := {
	"airflow": [0, 0.0], "energy_care": [0, 1.0], "checkpoints": [0, 2.0], "outside_air": [1, 0.0], "liquid": [2, 0.5], "heat_reuse": [3, 0.5], "trading": [4, 1.0], "reactors": [5, 0.5], "orbit": [6, 0.0], "fusion": [6, 1.0], "moon": [7, 0.5],
	"schedules": [1, 2.0], "low_precision": [2, 3.0], "compilers": [2, 2.0], "curriculum": [3, 2.0], "rl": [4, 2.0],
}
const ROW := 52.0
const HIGH := 42.0
const TOP := 24.0

var places := PLACES
var past := false
var columns := 7.0 # more of them when the later years come
var world := {}
var chosen := ""
var _nodes := {}

static func show_topics(w: Dictionary, now: String, choose: Callable, kind := "") -> TopicTree:
	var t := TopicTree.new()
	t.world = w
	t.chosen = now
	var past := kind != ""
	t.places = {"": PLACES, "past": PAST, "ops": OPS}[kind]
	t.past = past
	t.custom_minimum_size = Vector2(780, (ROW * (3.0 if kind == "ops" else 1.0) if past else TOP + ROW * 7.0) + HIGH + 4.0)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for id in t.places:
		var x: Dictionary = C.TOPICS[id]
		if not w.rnd.done.has(id) and (Era.known(x) or x.get("year", 0.0) > maxf(Era.LAST, Era.year + Era.AHEAD)):
			continue # everybody knows it, or nobody has thought of it yet
		t.columns = maxf(t.columns, t.places[id][0] + 1.0)
		var b := Button.new()
		b.text = T.t(x.name) if Rnd.in_time(id) else "%s (%d)" % [T.t(x.name), int(x.year)]
		b.tooltip_text = T.t(C.TOPICS[id].text)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.clip_text = true
		b.add_theme_font_size_override("font_size", 13)
		b.pressed.connect(func(): choose.call(id))
		var look: Array = t.look(id)
		for k in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(k, Ui.box(look[0] if k == "normal" else look[0].lerp(Ui.ACCENT, 0.12), 7, Ui.ACCENT if id == now else look[1], Vector2(6, 2), 2 if id == now else 1))
		for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(k, look[2])
		t.add_child(b)
		t._nodes[id] = b
	t.resized.connect(t._place)
	return t

## Fill, border and text colour by state.
func look(id: String) -> Array:
	if world.rnd.done.has(id):
		return [Color("10291f"), Color("2f7d5a"), Color("8fe3bb")]
	if world.rnd.active == id:
		return [Color("3a2410"), Ui.ACCENT, Color("ffd9ba")]
	if world.rnd.queue.has(id):
		return [Color("14263d"), Color("3f6ea8"), Ui.INK]
	if Rnd.available(world, id):
		return [Ui.RAISED, Color("4c6076"), Ui.INK]
	return [Color("0c141d"), Ui.LINE, Ui.FAINT]

func _place() -> void:
	var step := size.x / columns
	for id in _nodes:
		var b: Button = _nodes[id]
		b.position = Vector2(places[id][0] * step, (0.0 if past else TOP) + places[id][1] * ROW)
		b.size = Vector2(step - 22.0, HIGH)
	queue_redraw()

func _draw() -> void:
	var step := size.x / columns
	for x in [] if past else [[0, 0, 2], [1, 2, 1], [2, 3, 1], [3, 4, 2], [4, 6, 1]]:
		var open: bool = x[0] <= int(world.co.stage)
		draw_string(Ui.body, Vector2(x[1] * step, 13), T.t(C.STAGES[x[0]].name), HORIZONTAL_ALIGNMENT_LEFT, step * x[2] - 16.0, 12, Ui.INK if open else Ui.FAINT)
	for id in _nodes:
		for need in C.TOPICS[id].needs:
			if not _nodes.has(need):
				continue
			var a: Button = _nodes[need]
			var b: Button = _nodes[id]
			var done: bool = world.rnd.done.has(need)
			var color := Color("2f7d5a") if done else Color("2c3b4b")
			if id == chosen or need == chosen:
				color = Ui.ACCENT
			var from := Vector2(a.position.x + a.size.x, a.position.y + HIGH / 2.0)
			var to := Vector2(b.position.x, b.position.y + HIGH / 2.0)
			if places[id][0] == places[need][0]:
				from = Vector2(a.position.x + a.size.x / 2.0, a.position.y + HIGH)
				to = Vector2(b.position.x + b.size.x / 2.0, b.position.y)
				draw_line(from, to, color, 1.5, true)
				continue
			var bend: float = maxf(10.0, (to.x - from.x) * 0.5)
			var points := PackedVector2Array()
			for i in 13:
				var t := i / 12.0
				points.append(from.bezier_interpolate(from + Vector2(bend, 0), to - Vector2(bend, 0), to, t))
			draw_polyline(points, color, 1.5, true)
