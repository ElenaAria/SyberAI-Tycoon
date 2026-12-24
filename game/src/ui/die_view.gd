class_name DieView
extends Control
## A chip seen from above: blocks for computing, memory along its edges and
## lines between them, all following from the design.

var design := {}

static func of_design(d: Dictionary) -> DieView:
	var v := DieView.new()
	v.design = d.duplicate()
	v.custom_minimum_size = Vector2(180, 190)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return v

func _draw() -> void:
	var side: float = minf(size.x, size.y) * {"small": 0.55, "medium": 0.75, "large": 0.95}[design.area]
	var r := Rect2((size - Vector2(side, side)) / 2.0, Vector2(side, side))
	for k in 14: # contacts
		var t := (k + 0.5) / 14.0
		for p in [Vector2(r.position.x + t * side, r.position.y - 5), Vector2(r.position.x + t * side, r.end.y + 1), Vector2(r.position.x - 5, r.position.y + t * side), Vector2(r.end.x + 1, r.position.y + t * side)]:
			draw_rect(Rect2(p - Vector2(1.5, 0), Vector2(4, 4)), Color("c79a3f"))
	draw_rect(r, Color("0f2a2c"))
	draw_rect(r, Color("c79a3f"), false, 1.5)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([design.focus, design.area, design.node, design.clock, design.memory])
	var edge: float = side * {"little": 0.09, "usual": 0.15, "much": 0.24}[design.memory]
	for s in 2: # memory left and right
		var n := 6
		for k in n:
			draw_rect(Rect2(r.position.x + 4 if s == 0 else r.end.x - edge - 4, r.position.y + 5 + k * (side - 10) / n, edge, (side - 10) / n - 3), Color("8d79d6").darkened(0.15 * (k % 2)))
	var core := Rect2(r.position + Vector2(edge + 9, 6), Vector2(side - edge * 2 - 18, side - 12))
	var cells: int = {"old": 5, "now": 8, "next": 12}[design.node]
	var step := core.size.x / cells
	var tall := core.size.y / cells
	var hot: Color = {"cool": Color("4aa3d8"), "normal": Color("e6b84a"), "fast": Color("f0683a")}[design.clock]
	for x in cells:
		for y in cells:
			var train: bool = {"both": (x + y) % 2 == 0, "train": (x * 3 + y) % 5 != 0, "serve": (x * 3 + y) % 5 == 0}[design.focus]
			var c: Color = hot if train else Color("3fae8e")
			draw_rect(Rect2(core.position + Vector2(x * step, y * tall), Vector2(step - 1.5, tall - 1.5)), c.darkened(0.12 + rng.randf() * 0.35))
	for k in 3: # wide lines across
		var y := core.position.y + core.size.y * (k + 1) / 4.0
		draw_line(Vector2(core.position.x, y), Vector2(core.end.x, y), Color("0f2a2c"), 3.0)
