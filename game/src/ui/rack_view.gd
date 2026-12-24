class_name RackView
extends Control
## The company's cards, drawn in their racks: one small block for each card
## (or for a group of cards in a very large company), lit by what it does.

const SHADES := {"k1": "7db4ee", "k2": "4f9df0", "k4": "338ced", "swift": "00a888", "condor": "e76624", "loom": "9887ef", "condor_xl": "ffa15c", "house": "d28e05",
	"p1": "8a97a6", "p2": "a3b0bf", "g1": "5fae8c", "g4": "3f9a75", "t8": "2f8a90", "m8": "6cc0a4", "v2": "5aa7c7", "v8": "3b86b8", "condor_2": "f2884a", "condor_2xl": "ffc08f", "nomad": "57c4a5", "swift_5": "00c9a0", "loom_20": "b7a8ff", "albatross": "ffd9b8"}
const HIGH := 132.0

var cards := [] # [[kind, broken?], ...] for each block
var each := 1
var room := 0 # blocks the rooms and buildings have space for

static func shade(kind: String) -> Color:
	return Color(SHADES.get(kind, "e6c34a")) # chips of the company's own are golden

static func show_world(w: Dictionary) -> RackView:
	var v := RackView.new()
	var all := Infra.cards(w)
	v.each = maxi(1, ceili(all / 960.0))
	v.room = Infra.slots(w) / v.each
	for k in C.GPUS:
		var n := int(w.infra.gpus.get(k, 0))
		var bad := Infra.broken(w, k)
		for i in ceili(n / float(v.each)):
			v.cards.append([k, i < ceili(bad / float(v.each))])
	v.custom_minimum_size = Vector2(200, HIGH)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return v

func _draw() -> void:
	draw_style_box(Ui.box(Color("0a111a"), 9, Color.TRANSPARENT, Vector2.ZERO), Rect2(Vector2.ZERO, size))
	# racks of 48 blocks, 4 wide and 12 high; the empty ones show how much room is left
	var used := ceili(cards.size() / 48.0)
	var step: float = minf(52.0, (size.x - 32.0) / maxf(1.0, used))
	var racks: int = maxi(used, mini(ceili(room / 48.0), int((size.x - 32.0) / step)))
	var unit: float = (step - 12.0) / 4.0
	for r in racks:
		var at := Vector2(16.0 + r * step, 14.0)
		var frame := Rect2(at, Vector2(unit * 4.0 + 4.0, size.y - 28.0))
		draw_rect(frame, Color("060b11"))
		draw_rect(frame, Color("2c3b4b"), false, 1.0)
		var tall: float = (frame.size.y - 6.0) / 12.0
		for i in 48:
			var spot := Rect2(at + Vector2(2.0 + (i % 4) * unit + 0.8, 3.0 + (i / 4) * tall + 0.8), Vector2(maxf(1.0, unit - 1.6), tall - 1.8))
			var n := r * 48 + i
			if n >= maxi(room, cards.size()):
				break
			if n < cards.size():
				draw_rect(spot, Ui.BAD if cards[n][1] else shade(cards[n][0]))
			else:
				draw_rect(spot, Color("16212e"))
	if cards.is_empty():
		draw_string(Ui.body, Vector2(32.0 + racks * step, size.y / 2.0 + 5.0), T.t("No cards of your own yet: all computing is rented."), HORIZONTAL_ALIGNMENT_LEFT, size.x - racks * step - 50.0, 15, Ui.SOFT)

static func legend(w: Dictionary) -> Control:
	var out := Ui.flow([], 14)
	var any := false
	for k in C.GPUS:
		if int(w.infra.gpus.get(k, 0)) > 0:
			out.add_child(_key(shade(k), T.t(C.GPUS[k].name)))
		any = any or Infra.broken(w, k) > 0
	if any:
		out.add_child(_key(Ui.BAD, T.t("Broken")))
	return out

static func _key(color: Color, name: String) -> Control:
	var dot := ColorRect.new()
	dot.color = color
	dot.custom_minimum_size = Vector2(11, 11)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var r := Ui.row([dot, Ui.text(name, {}, 13, Ui.SOFT)], 6)
	r.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return r
