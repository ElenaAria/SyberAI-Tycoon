class_name Style
extends RefCounted
## How a building looks from outside and in: walls, roof, the sign with the
## company's name, colours of rooms, and what stands around it. A place people
## like to look at brings a little fame, applicants and good mood.

const WALLS := { # price for a metre of wall on one floor
	"blocks": {"name": "Grey blocks", "color": "77808f", "price": 0.0, "nice": 0.0},
	"white": {"name": "White plaster", "color": "e3e4e0", "price": 45.0, "nice": 0.4},
	"brick": {"name": "Red brick", "color": "a3523c", "price": 85.0, "nice": 0.7},
	"sand": {"name": "Sandstone", "color": "cdb288", "price": 110.0, "nice": 0.8},
	"wood": {"name": "Larch boards", "color": "a87647", "price": 95.0, "nice": 0.9},
	"dark": {"name": "Black steel", "color": "2f343c", "price": 130.0, "nice": 0.8, "stage": 1},
	"leaf": {"name": "Wall of plants", "color": "5b8a4a", "price": 210.0, "nice": 1.0, "stage": 2},
	"own": {"name": "The company's colour", "color": "", "price": 70.0, "nice": 0.6},
}
const ROOFS := { # price for a square metre
	"plain": {"name": "Flat roof", "price": 0.0, "nice": 0.0},
	"white": {"name": "White roof", "price": 22.0, "nice": 0.2},
	"lawn": {"name": "Roof garden", "price": 95.0, "nice": 1.0, "rest": 0.5},
	"deck": {"name": "Wooden terrace", "price": 125.0, "nice": 0.9, "rest": 0.8, "stage": 1},
}
const SIGNS := {
	"none": {"name": "No sign", "price": 0.0, "nice": 0.0},
	"board": {"name": "A board beside the path", "price": 1800.0, "nice": 0.3},
	"roof": {"name": "Letters on the roof", "price": 16000.0, "nice": 0.7, "stage": 1},
	"light": {"name": "Bright letters that glow at night", "price": 42000.0, "nice": 1.0, "stage": 2},
}
const PAINTS := ["", "f2efe9", "c9ced6", "8fa8c4", "35506e", "8fb7a1", "2f7d73", "d9b46b", "c56a4a", "8b5a78", "5a5f68"]
const TILES := {"": "As usual", "carpet": "Carpet", "wood": "Wood", "stone": "Stone", "tile": "Tiles", "concrete": "Concrete"}
const TONES := {"carpet": "6f7f8c", "wood": "9a6a45", "stone": "b7a48f", "tile": "d5d9da", "concrete": "8d9196"}
const PAINT_M2 := 16.0
const TILE_M2 := 48.0

static func of(c: Dictionary) -> Dictionary:
	return {"wall": "blocks", "roof": "plain", "sign": "none"}.merged(c.get("style", {}), true)

static func wall_color(c: Dictionary, own: String) -> Color:
	var k: String = of(c).wall
	var hex: String = WALLS.get(k, WALLS.blocks).color
	return Color(Color(hex if hex != "" else own), maxi(0, WALLS.keys().find(k)) / 20.0) # its place in the list chooses the pattern: see Mats.wall()

static func set_part(c: Dictionary, part: String, k: String) -> String:
	if not {"wall": WALLS, "roof": ROOFS, "sign": SIGNS}.get(part, {}).has(k):
		return "Choose something to do."
	var s := of(c)
	s[part] = k
	c["style"] = s
	return ""

static func paint(c: Dictionary, id: int, color: String) -> String:
	var r := Campus.room(c, id)
	if r.is_empty() or not color in PAINTS:
		return "Choose a kind of room."
	r["paint"] = color
	return ""

static func lay(c: Dictionary, id: int, tiles: String) -> String:
	var r := Campus.room(c, id)
	if r.is_empty() or not TILES.has(tiles):
		return "Choose a kind of room."
	r["tiles"] = tiles
	return ""

## Metres of outer wall on all floors, and square metres under the open sky.
static func outline(c: Dictionary) -> Array:
	var room: Dictionary = {}
	for r in c.rooms:
		for cell in r.cells:
			room[cell] = true
	var wall := 0
	var roof := 0
	for cell in room:
		for d in Campus.DIRS:
			wall += 0 if room.has(cell + d) else 1
		roof += 0 if room.has(cell + Vector3i(0, 1, 0)) else 1
	return [wall, roof]

## What a new look costs: [[text, vars, amount]]
static func bill(old: Dictionary, new: Dictionary, rate: float) -> Array:
	var out := []
	var a := of(old)
	var b := of(new)
	if a.hash() != b.hash():
		var size := outline(new)
		if a.wall != b.wall:
			out.append(["Outer walls: {thing}", {"thing": "=" + WALLS[b.wall].name}, WALLS[b.wall].price * size[0] * rate])
		if a.roof != b.roof:
			out.append(["Roof: {thing}", {"thing": "=" + ROOFS[b.roof].name}, ROOFS[b.roof].price * size[1] * rate])
		if a.sign != b.sign:
			out.append(["Sign: {thing}", {"thing": "=" + SIGNS[b.sign].name}, SIGNS[b.sign].price * rate])
	var paint_ := 0
	var tiles := 0
	for r in new.rooms:
		var was := Campus.room(old, int(r.id))
		if r.get("paint", "") != was.get("paint", "") and r.get("paint", "") != "":
			paint_ += r.cells.size()
		if r.get("tiles", "") != was.get("tiles", "") and r.get("tiles", "") != "":
			tiles += r.cells.size()
	if paint_:
		out.append(["Painting: {n} m²", {"n": paint_}, paint_ * PAINT_M2 * rate])
	if tiles:
		out.append(["New floors: {n} m²", {"n": tiles}, tiles * TILE_M2 * rate])
	return out

static func trouble(c: Dictionary, stage: int) -> String:
	var s := of(c)
	for x in [WALLS.get(s.wall, {}), ROOFS.get(s.roof, {}), SIGNS.get(s.sign, {})]:
		if x.is_empty():
			return "Choose something to do."
		if int(x.get("stage", 0)) > stage:
			return "That opens at a later company stage."
	return ""

## How good the main building looks, 0 to 1.
static func beauty(w: Dictionary) -> float:
	var c: Dictionary = w.get("campus", {})
	if c.is_empty():
		return 0.0
	var s := of(c)
	var around: float = c.get("fx", {}).get("looks", 0.0)
	return clampf(0.22 * WALLS[s.wall].nice + 0.22 * ROOFS[s.roof].nice + 0.16 * SIGNS[s.sign].nice + 0.4 * around / (around + 12.0), 0.0, 1.0)

static func monthly(w: Dictionary) -> void:
	var b := beauty(w)
	if b > 0.05:
		World.fame(w, b * 0.45)
	if b > 0.6:
		Progress.award(w, "landmark")
