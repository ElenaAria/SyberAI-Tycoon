class_name Share
extends RefCounted
## Blueprints as a line of text that can be sent to somebody. What comes in is
## never trusted: it is read as plain JSON and rebuilt piece by piece, and
## anything the game doesn't know is left out.

const HEAD := "SYBR1-"
const MOST := 200000 # letters
const WIDE := 90 # metres
const ROOMS := 80
const ITEMS := 1500

static func pack(b: Dictionary) -> String:
	var parts := []
	for p in Campus.parts_of(b):
		parts.append([p.kind, int(p.x), int(p.z), int(p.size[0]), int(p.size[1]), p.items.map(func(i): return [i[0], int(i[1]), int(i[2]), int(i[3])])] + ([int(p.join)] if int(p.get("join", 0)) > 0 else []))
	var bytes := JSON.stringify({"n": b.name, "s": [int(b.size[0]), int(b.size[1])], "k": b.kind, "p": parts}).to_utf8_buffer()
	return HEAD + Marshalls.raw_to_base64(bytes.compress(FileAccess.COMPRESSION_DEFLATE)).replace("+", "_").replace("/", ".") + "-%d" % bytes.size()

static func _int(x: Variant, low: int, high: int) -> int:
	return clampi(int(x), low, high) if x is float or x is int else low

## {error, print}: a blueprint like those of the player's own.
static func unpack(code: String) -> Dictionary:
	var bad := {"error": "That isn't a plan of this game.", "print": {}}
	code = code.strip_edges().replace("\n", "").replace("\r", "").replace(" ", "")
	if not code.begins_with(HEAD) or code.length() > MOST:
		return bad
	var body := code.substr(HEAD.length())
	var cut := body.rfind("-")
	if cut < 8 or not body.substr(cut + 1).is_valid_int():
		return bad
	var long := body.substr(cut + 1).to_int()
	if long < 10 or long > 2000000:
		return bad
	var text := body.substr(0, cut).replace("_", "+").replace(".", "/")
	for ch in text: # Marshalls complains loudly about anything else
		if not (ch >= "a" and ch <= "z" or ch >= "A" and ch <= "Z" or ch >= "0" and ch <= "9" or ch in ["+", "/", "="]):
			return bad
	if text.length() % 4 != 0:
		return bad
	var raw := Marshalls.base64_to_raw(text).decompress(long, FileAccess.COMPRESSION_DEFLATE)
	if raw.size() != long:
		return bad
	var json := JSON.new()
	if json.parse(raw.get_string_from_utf8()) != OK or not json.data is Dictionary:
		return bad
	var d: Dictionary = json.data
	if not d.get("p") is Array or not d.get("s") is Array or d.s.size() != 2 or d.p.is_empty() or d.p.size() > ROOMS:
		return bad
	var wide := _int(d.s[0], 2, WIDE)
	var deep := _int(d.s[1], 2, WIDE)
	var parts := []
	var stage := 0
	var site := false
	var n := 0
	for p in d.p:
		if not p is Array or not p.size() in [6, 7] or not Build.ROOMS.has(str(p[0])) or not p[5] is Array:
			return bad
		var w := _int(p[3], 1, WIDE)
		var h := _int(p[4], 1, WIDE)
		var x := _int(p[1], 0, WIDE)
		var z := _int(p[2], 0, WIDE)
		if x + w > wide or z + h > deep:
			return bad
		var items := []
		for i in p[5]:
			n += 1
			if n > ITEMS or not i is Array or i.size() != 4:
				return bad
			var kind := str(i[0])
			if not Build.ITEMS.has(kind) or Build.ITEMS[kind].get("fixed", false) or Build.ITEMS[kind].has("climb") or Build.ITEMS[kind].get("out", false):
				continue # something of another version
			items.append([kind, _int(i[1], 0, WIDE), _int(i[2], 0, WIDE), _int(i[3], 0, 3)])
			stage = maxi(stage, int(Build.ITEMS[kind].get("stage", 0)))
			site = site or Build.ITEMS[kind].get("at", "") == "site"
		stage = maxi(stage, int(Build.ROOMS[str(p[0])].stage))
		site = site or Build.ROOMS[str(p[0])].get("at", "") == "site"
		parts.append({"kind": str(p[0]), "x": x, "z": z, "size": [w, h], "items": items, "stage": 0, "at": ""})
		if p.size() == 7:
			parts[-1]["join"] = _int(p[6], 1, ROOMS)
	var name := str(d.get("n", "")).strip_edges().left(28).replace("{", "").replace("}", "")
	var out := {"name": name if name != "" else T.t("A plan from a friend"), "kind": parts[0].kind, "size": [wide, deep], "stage": stage, "at": "site" if site else "", "items": parts[0].items}
	if parts.size() > 1:
		out["parts"] = parts
		out.items = []
	elif parts[0].x != 0 or parts[0].z != 0 or parts[0].size != out.size:
		out.size = parts[0].size
	return {"error": "", "print": out}

## All rooms of one floor as one plan. A room that isn't a rectangle travels in pieces.
static func floor_print(c: Dictionary, level: int, name: String) -> Dictionary:
	var rooms: Array = c.rooms.filter(func(r): return int(r.floor) == level)
	if rooms.is_empty():
		return {}
	var all := Campus.box_of(rooms[0])
	for r in rooms:
		all = all.merge(Campus.box_of(r))
	if all.size.x > WIDE or all.size.y > WIDE:
		return {}
	rooms.sort_custom(func(a, b): return a.kind == "hall" and b.kind != "hall")
	var parts := []
	var stage := 0
	var site := false
	var join := 0
	for r in rooms:
		var p := Campus.copy_room(c, int(r.id), "")
		var b := Campus.box_of(r)
		stage = maxi(stage, int(p.stage))
		site = site or p.at == "site"
		var at := b.position - all.position
		if b.size.x * b.size.y == r.cells.size():
			parts.append({"kind": p.kind, "x": at.x, "z": at.y, "size": p.size, "items": p.items, "stage": 0, "at": ""})
			continue
		join += 1
		for q in _pieces(r.cells):
			var mine: Array = p.items.filter(func(i): return q.has_point(Vector2i(b.position.x + int(i[1]), b.position.y + int(i[2]))))
			parts.append({"kind": p.kind, "x": q.position.x - all.position.x, "z": q.position.y - all.position.y, "size": [q.size.x, q.size.y], "items": mine.map(func(i): return [i[0], int(i[1]) + b.position.x - q.position.x, int(i[2]) + b.position.y - q.position.y, i[3]]), "stage": 0, "at": "", "join": join})
	return {"name": name, "kind": parts[0].kind, "size": [all.size.x, all.size.y], "stage": stage, "at": "site" if site else "", "items": [], "parts": parts}

## Rectangles that cover exactly these cells.
static func _pieces(cells: Array) -> Array:
	var left := {}
	for cell in cells:
		left[Vector2i(cell.x, cell.z)] = true
	var out := []
	while left:
		var first: Vector2i = left.keys()[0]
		for p in left:
			if p.y < first.y or p.y == first.y and p.x < first.x:
				first = p
		var w := 1
		while left.has(first + Vector2i(w, 0)): w += 1
		var d := 1
		while range(w).all(func(i): return left.has(first + Vector2i(i, d))): d += 1
		for x in w:
			for z in d:
				left.erase(first + Vector2i(x, z))
		out.append(Rect2i(first, Vector2i(w, d)))
	return out
