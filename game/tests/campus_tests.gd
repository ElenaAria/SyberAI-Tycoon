class_name CampusTests
extends RefCounted
## Tests of the building: rooms, walls, doors, furniture, what they cost and what they do.

const PARTS := ["construction", "placing", "paying", "seating", "land", "shells", "buildsaves", "floors", "lifts", "centres", "centre_work", "technicians", "centre_saves"]

static func plan(w: Dictionary) -> Dictionary:
	return w.campus.duplicate(true)

static func room_at(c: Dictionary, x: int, z: int) -> Dictionary:
	return Campus.room(c, Campus.map(c).room.get(Vector3i(x, 0, z), 0))

## Every cell belongs to one room, nothing overlaps, and doors stand in walls.
static func whole(t: Node, c: Dictionary, what: String) -> void:
	var seen := {}
	var twice := 0
	for r in c.rooms:
		for cell in r.cells:
			twice += 1 if seen.has(cell) else 0
			seen[cell] = true
			if not Campus.on_land(c, cell.x, cell.z): twice += 1000
	t.ok(twice == 0, what + ": rooms don't overlap and stand on own land (%d)" % twice)
	var ids := {}
	for x in c.rooms + c.items:
		ids[int(x.id)] = true
	t.ok(ids.size() == c.rooms.size() + c.items.size(), what + ": every number is used once")
	var m := Campus.map(c)
	var bad := []
	for i in c.items:
		var why := Campus.fits(c, m, i.kind, i.x, i.z, i.rot, int(i.id), i.floor)
		if why != "": bad.append("%s at %d,%d: %s" % [i.kind, i.x, i.z, why])
	t.ok(bad.is_empty(), what + ": all furniture stands where it may: %s" % [bad.slice(0, 3)])
	t.ok(c.holes.keys().all(func(e): return Campus.has_wall(c, m, e)), what + ": every door and window is in a wall")

static func construction(t: Node) -> void:
	var w: Dictionary = t.fresh()
	var c := plan(w)
	t.ok(c.rooms.size() == 2 and Campus.trouble(w, c).is_empty(), "the garage has two rooms people can use")
	# rooms
	t.ok(Campus.add_room(c, "office", 7, 2, 10, 6, 0) == "", "a room next to it")
	t.ok(c.rooms.size() == 3 and room_at(c, 8, 3).kind == "office", "it stands there")
	t.ok(c.holes.values().count("door") >= 3 and Campus.trouble(w, c).is_empty(), "with a door of its own")
	t.ok(Campus.add_room(c, "office", 25, 2, 10, 6, 0) == "You don't own that land.", "not on somebody else's land")
	t.ok(Campus.add_room(c, "office", 2, 2, 1, 6, 0) != "" and Campus.add_room(c, "lab", 1, 18, 5, 5, 0) != "" and Campus.add_room(c, "nothing", 1, 18, 5, 5) != "", "not too narrow, too early or of no kind")
	var old: int = room_at(c, 8, 3).cells.size()
	t.ok(Campus.add_room(c, "meeting", 7, 2, 4, 6, 0) == "" and room_at(c, 12, 3).cells.size() == old - 24, "a room drawn over another takes that part of it")
	whole(t, c, "after three rooms")
	# walls
	var n: int = c.rooms.size()
	t.ok(Campus.add_wall(c, Vector2i(14, 2), Vector2i(14, 8)) == "" and c.rooms.size() == n + 1, "a wall makes two rooms of one")
	t.ok(not Campus.trouble(w, c).is_empty(), "one of them has no door")
	var err := Campus.add_hole(c, Vector4i(1, 14, 0, 4), "door")
	t.ok(err == "" and Campus.trouble(w, c).is_empty(), "until it gets one: %s %s" % [err, Campus.trouble(w, c)])
	t.ok(Campus.add_hole(c, Vector4i(0, 8, 0, 8), "door") == "Something hangs on that wall. Remove it first.", "no door behind the whiteboard")
	t.ok(Campus.add_hole(c, Vector4i(1, 13, 0, 4), "door") != "", "a door needs a wall")
	t.ok(Campus.add_wall(c, Vector2i(14, 2), Vector2i(16, 5)) != "" and Campus.add_wall(c, Vector2i(1, 20), Vector2i(5, 20)) != "", "walls are straight and stand in rooms")
	t.ok(Campus.add_wall(c, Vector2i(11, 5), Vector2i(12, 5)) == "" and c.walls.size() == 1 and c.rooms.size() == n + 1, "a short wall divides nothing")
	t.ok(Campus.remove_wall(c, c.walls.keys()[0]) == "" and c.walls.is_empty(), "and can be taken away")
	Campus.remove_wall(c, Vector4i(1, 14, 0, 4)) # the door first
	t.ok(Campus.remove_wall(c, Vector4i(1, 14, 0, 4)) == "" and c.rooms.size() == n, "without the wall they are one room again")
	t.ok(Campus.remove_wall(c, Vector4i(0, 8, 0, 2)) != "" or c.holes.size() > 0, "an outer wall stays")
	whole(t, c, "after the walls")
	# use, name, demolition
	var id := int(room_at(c, 8, 3).id)
	t.ok(Campus.set_kind(c, id, "break", 0) == "" and Campus.room(c, id).kind == "break", "a room gets another use")
	t.ok(Campus.set_kind(c, id, "server", 0) != "", "but not one from a later stage")
	t.ok(Campus.demolish(c, id) == "" and Campus.room(c, id).is_empty(), "a room is torn down")
	t.ok(Campus.demolish(c, int(room_at(c, 18, 10).id)) != "", "not the one with the server cabinet")
	whole(t, c, "after the demolition")
	# a room in front of the entrance gets the new entrance
	var front := plan(w)
	t.ok(Campus.add_room(front, "hall", 5, 15, 20, 6, 0) == "" and Campus.trouble(w, front).is_empty(), "a hall before the garage has a door to the street: %s" % [Campus.trouble(w, front)])
	whole(t, front, "with a hall in front")
	# a house without a door
	for e in c.holes.keys():
		if c.holes[e] in ["door", "gate", "glass"]: c.holes.erase(e)
	t.ok(Campus.trouble(w, c)[0] == "The building needs a door to the outside.", "no building without a door")
	t.ok(Campus.build(w, c) != "" and w.campus.rooms.size() == 2, "and nobody builds one")

static func placing(t: Node) -> void:
	var w: Dictionary = t.fresh()
	var c := plan(w)
	Campus.add_room(c, "office", 7, 0, 10, 8, 0)
	var n: int = c.items.size()
	t.ok(Campus.place(c, "desk", 8, 1, 0, 0) == "" and c.items.size() == n + 1, "a workstation")
	t.ok(Campus.place(c, "desk", 9, 1, 0, 0) == "Something else stands there.", "not two in one place")
	t.ok(Campus.place(c, "desk", 1, 1, 0, 0) == "Furniture belongs inside a room.", "not in the garden")
	t.ok(Campus.place(c, "desk", 16, 1, 0, 0) == "A wall is in the way." or Campus.place(c, "desk", 16, 1, 0, 0) == "Furniture belongs inside a room.", "not through a wall")
	t.ok(Campus.place(c, "rack", 12, 1, 0, 5) == "That doesn't belong in this kind of room.", "racks belong in server rooms")
	t.ok(Campus.place(c, "boss", 12, 1, 0, 0) == "That opens at a later company stage.", "some things open later")
	t.ok(Campus.place(c, "locker", 12, 1, 0, 0) != "", "the server cabinet can't be bought")
	var id := int(c.items[-1].id)
	var a := Campus.cells_of("kitchen", 0, 0, 0, 0)
	var b := Campus.cells_of("kitchen", 0, 0, 0, 1)
	t.ok(a.size() == 3 and b.size() == 3 and a != b, "turned furniture takes other cells")
	t.ok(Campus.move(c, id, 11, 4, 1) == "" and Campus.item(c, id).x == 11 and Campus.item(c, id).rot == 1, "it moves and turns")
	t.ok(Campus.move(c, id, 40, 4, 1) != "" and Campus.item(c, id).x == 11, "but stays if the new place is bad")
	# doors stay free, pictures need a wall, rugs lie under things
	var door: Vector4i = c.holes.keys().filter(func(e): return c.holes[e] == "door" and Campus.sides(e).any(func(s): return room_at(c, s.x, s.z).get("id", 0) == room_at(c, 8, 1).id))[0]
	var front: Vector3i = Campus.sides(door).filter(func(s): return room_at(c, s.x, s.z).get("id", 0) == room_at(c, 8, 1).id)[0]
	t.ok(Campus.place(c, "plant", front.x, front.z, 0) == "That would block a door.", "nothing blocks a door")
	t.ok(Campus.place(c, "art", 8, 5, 0) == "It has to hang on a free wall.", "paintings hang on walls")
	t.ok(Campus.place(c, "rug", 13, 2, 0) == "" and Campus.place(c, "plant", 13, 2, 0) == "", "furniture stands on a rug")
	t.ok(Campus.place(c, "rug", 14, 2, 0) != "", "but no rug on a rug")
	whole(t, c, "the furnished room")
	# somebody who can't get to a desk
	var d := plan(w)
	Campus.add_room(d, "office", 0, 0, 6, 6, 0)
	Campus.place(d, "desk", 0, 0, 2)
	for x in 3: # a corner closed by shelves
		Campus.place(d, "cabinet", x, 2, 0)
	for z in 2: Campus.place(d, "cabinet", 2, z, 0)
	t.ok(Campus.trouble(w, d).size() == 3 and Campus.trouble(w, d)[0].begins_with("Nobody can reach"), "a desk behind cabinets is reported: %s" % [Campus.trouble(w, d)])
	# blueprints, in all four directions
	for k in Build.BLUEPRINTS:
		for turn in 4:
			var e := Campus.shell(1, 0, 0, 0)
			e.land = [[-40, -40, 120, 120]]
			if not Campus.belongs(e, Build.BLUEPRINTS[k]) or not Campus.belongs(e, Build.ROOMS[Build.BLUEPRINTS[k].kind]):
				t.ok(Campus.stamp(e, Build.BLUEPRINTS[k], -30, -30, turn) != "" and not e.items.any(func(i): return i.x < 0), "blueprint %s stays out of the office" % k)
				e["site"] = 1 # but it fits into a data centre
			var had: int = e.items.size()
			t.ok(Campus.stamp(e, Build.BLUEPRINTS[k], -30, -30, turn) == "", "blueprint %s, turn %d" % [k, turn])
			var got: int = e.items.size() - had
			t.ok(got >= Build.BLUEPRINTS[k].items.size() - 1, "%s, turn %d: %d of %d pieces" % [k, turn, got, Build.BLUEPRINTS[k].items.size()])
			whole(t, e, "%s, turn %d" % [k, turn])
	var mine := Campus.copy_room(c, int(room_at(c, 8, 1).id), "Mine")
	c.land = [[0, 0, 60, 24]]
	var many: int = c.items.size()
	t.ok(Campus.stamp(c, mine, 40, 2, 1) == "" and c.items.size() >= many + mine.items.size() - 1, "an own blueprint is built again, turned")
	t.ok(Campus.stamp(c, mine, 40, 2, 1) == "There is already a room.", "not on top of a room")

static func paying(t: Node) -> void:
	var w: Dictionary = t.fresh()
	var c := plan(w)
	t.ok(Campus.bill(w, w.campus, c).total == 0.0, "an unchanged plan costs nothing")
	Campus.add_room(c, "office", 7, 2, 10, 6, 0)
	Campus.place(c, "desk", 8, 3, 0)
	Campus.place(c, "desk", 11, 3, 0)
	Campus.place(c, "plant", 14, 3, 0)
	var b := Campus.bill(w, w.campus, c)
	t.ok(b.building >= 60 * 380.0 * w.cfg.costs and b.furniture == 1800.0 * 2 + 140.0 and int(b.desks) == 2, "the bill lists rooms and furniture")
	t.near(b.lines.reduce(func(s, l): return s + l[2], 0.0), b.total, "its lines add up")
	var cash: float = w.fin.cash
	var err := Campus.build(w, c)
	t.ok(err == "", "the work is ordered: " + err)
	t.near(cash - w.fin.cash, b.total, "exactly the bill is paid")
	t.ok(World.validate(w) == "", "the books balance: " + World.validate(w))
	t.ok(int(w.infra.desks) == 8 and w.campus.rooms.size() == 3, "two more workstations count")
	t.ok(Campus.added_m2(w) == 60.0, "60 square metres are the company's own")
	# selling furniture gives some money back, but never more than it cost
	c = plan(w)
	Campus.remove(c, int(c.items.filter(func(i): return i.kind == "desk")[-1].id))
	b = Campus.bill(w, w.campus, c)
	t.ok(b.total < 0.0 and b.total >= -1800.0, "a used desk brings a part of its price: %s" % b.total)
	cash = w.fin.cash
	t.ok(Campus.build(w, c) == "" and w.fin.cash > cash and World.validate(w) == "", "it is sold")
	# building and tearing down is no way to earn money
	cash = w.fin.cash
	for i in 5:
		c = plan(w)
		Campus.place(c, "sofa", 14, 5, 0)
		Campus.build(w, c)
		c = plan(w)
		Campus.remove(c, int(c.items[-1].id))
		Campus.build(w, c)
	t.ok(w.fin.cash < cash and World.validate(w) == "", "buying and selling a sofa loses money")
	# no money, no building
	c = plan(w)
	Campus.add_room(c, "exec", 7, 15, 20, 9, 0)
	w.fin.cash = 1000.0
	var rooms: int = w.campus.rooms.size()
	err = Campus.build(w, c)
	t.ok(err == "There isn't enough cash for that." and w.campus.rooms.size() == rooms and w.fin.cash == 1000.0, "without money nothing changes: " + err)
	# larger buildings cost more every month
	var small: Dictionary = t.fresh()
	var large: Dictionary = t.fresh()
	c = plan(large)
	Campus.add_room(c, "office", 7, 2, 10, 6, 0)
	Campus.build(large, c)
	t.ok(Infra.rent(large) > Infra.rent(small), "own rooms cost upkeep")

static func seating(t: Node) -> void:
	var w: Dictionary = t.fresh()
	var used := {}
	for i in w.campus.items:
		if int(i.user) != 0: used[int(i.user)] = int(i.id)
	t.ok(used.size() == w.staff.size(), "everybody has a desk")
	var a := int(w.staff[0].id)
	var b := int(w.staff[1].id)
	var da := Campus.desk_of(w.campus, a)
	var db := Campus.desk_of(w.campus, b)
	t.ok(Campus.give_desk(w, int(db.id), a) == "" and int(db.user) == a and int(da.user) == b, "two people change places")
	t.ok(Campus.give_desk(w, int(da.id), 0) == "" and int(da.user) == 0, "a desk is freed")
	Campus.seat(w)
	t.ok(not Campus.desk_of(w.campus, b).is_empty(), "and whoever has none gets one")
	t.ok(Campus.give_desk(w, 9999, a) != "" and Campus.give_desk(w, int(da.id), 9999) != "", "only real desks and real people")
	Staff._leave(w, w.staff[1])
	Campus.settle(w)
	t.ok(w.campus.items.all(func(i): return int(i.user) != b), "somebody who left has no desk")
	# comfort, rest and meetings do something
	var before := Campus.effects(w)
	var c := plan(w)
	Campus.add_room(c, "break", 7, 2, 6, 6, 0)
	Campus.add_room(c, "meeting", 13, 2, 7, 6, 0)
	t.ok(Campus.place(c, "kitchen", 7, 2, 0) == "" and Campus.place(c, "sofa", 11, 2, 0) == "" and Campus.place(c, "table", 14, 3, 0) == "", "a break room and a meeting table")
	t.ok(Campus.build(w, c) == "", "are built")
	var after := Campus.effects(w)
	t.ok(after.morale > before.morale + 0.5 and after.work > before.work, "morale %.1f → %.1f, work %.3f → %.3f" % [before.morale, after.morale, before.work, after.work])
	# crowded desks are worse than desks with space, plants and windows
	var tight := Campus._empty(0, 40, 30)
	Campus.add_room(tight, "office", 2, 2, 4, 4)
	for p in [[2, 2, 2], [4, 2, 2], [2, 4, 0], [4, 4, 0]]: Campus.place(tight, "desk", p[0], p[1], p[2])
	var airy := Campus._empty(0, 40, 30)
	Campus.add_room(airy, "office", 2, 2, 10, 8)
	for p in [[3, 3, 2], [7, 3, 2]]: Campus.place(airy, "desk", p[0], p[1], p[2])
	for x in 3: Campus.place(airy, "plant", 9 + x, 9, 0)
	t.ok(Campus.measure(airy).comfort > Campus.measure(tight).comfort + 15.0, "space and plants are comfortable: %d and %d" % [Campus.measure(airy).comfort, Campus.measure(tight).comfort])
	# a room for a team
	var big: Dictionary = AiTests.rich(t, 3)
	for i in 30:
		var e: Dictionary = big.staff[i % 5].duplicate(true)
		e.id = 5000 + i
		big.staff.append(e)
	Campus.settle(big)
	var r: Dictionary = big.campus.rooms.filter(func(x): return x.kind == "office")[1]
	var dept: String = big.staff[1].dept
	t.ok(Campus.set_team(big, int(r.id), dept) == "" and r.team == dept, "an office belongs to a team")
	var others := 0
	for i in big.campus.items:
		if int(i.user) != 0 and r.cells.has(Vector3i(i.x, i.floor, i.z)) and Staff.find(big, int(i.user)).dept != dept: others += 1
	t.ok(others == 0, "only that team sits there")
	t.ok(big.staff.all(func(e): return not Campus.desk_of(big.campus, int(e.id)).is_empty()), "and everybody still has a desk")
	# more office space: more people
	var room := Campus.desk_room(w)
	c = plan(w)
	Campus.add_room(c, "office", 0, 16, 10, 8, 0)
	Campus.build(w, c)
	t.ok(Campus.desk_room(w) >= room + 10, "80 square metres of offices give space for more desks: %d → %d" % [room, Campus.desk_room(w)])

static func land(t: Node) -> void:
	var w: Dictionary = t.fresh()
	t.ok(w.campus.offers.size() == 3 and int(w.campus.offers[0].stage) == 0, "land is offered on three sides")
	var o: Dictionary = w.campus.offers[0]
	var price := Campus.land_price(w, o)
	var cash: float = w.fin.cash
	var x: int = o.rect[0] + 2
	var c := plan(w)
	t.ok(Campus.add_room(c, "office", x, 2, 6, 6) == "You don't own that land.", "it isn't ours yet")
	t.ok(Campus.buy_land(w, 1) == "That land is offered at a later company stage.", "some of it comes later")
	t.ok(Campus.buy_land(w, 0) == "" and w.campus.offers.size() == 2, "the first piece is bought")
	t.near(cash - w.fin.cash, price, "for its price")
	t.ok(World.validate(w) == "", "the books balance: " + World.validate(w))
	c = plan(w)
	t.ok(Campus.add_room(c, "office", x, 2, 6, 6) == "" and Campus.build(w, c) == "", "and we build on it")
	w.fin.cash = 10.0
	w.co.stage = 4
	t.ok(Campus.buy_land(w, 0) == "There isn't enough cash for that." and Campus.buy_land(w, 7) != "", "no land without money")

static func shells(t: Node) -> void:
	for x in [[0, 6, 0, 0], [1, 14, 4, 0], [1, 24, 12, 1], [2, 40, 8, 1], [2, 60, 28, 2], [3, 110, 40, 3], [3, 180, 120, 4]]:
		var c := Campus.shell(x[0], x[1], x[2], x[3])
		var w: Dictionary = AiTests.rich(t, 4)
		w.infra.office = x[0]
		w.campus = c
		Campus.settle(w)
		whole(t, c, "office %s" % [x])
		t.ok(Campus.trouble(w, c).is_empty(), "office %s: everybody gets everywhere: %s" % [x, Campus.trouble(w, c)])
		t.ok(int(w.infra.desks) >= x[1] and int(w.infra.places) >= x[2] and int(w.infra.labs) >= x[3], "office %s has %d desks, %d racks, %d labs" % [x, w.infra.desks, w.infra.places, w.infra.labs])
		var e := Campus.effects(w)
		t.ok(absf(e.morale) < 7.0 and e.work > 0.96 and e.work < 1.05, "office %s changes little by itself" % [x])
	# moving house takes everything along
	var w: Dictionary = AiTests.rich(t, 3)
	w.infra.office = 1
	w.campus = Campus.shell(1, 20, 8, 1)
	Campus.settle(w)
	var had := [int(w.infra.desks), int(w.infra.places), int(w.infra.labs)]
	t.ok(Infra.move_office(w, 2) == "" and int(w.infra.office) == 2, "the company moves")
	t.ok(int(w.infra.desks) >= had[0] and int(w.infra.places) >= had[1] and int(w.infra.labs) >= had[2] and World.validate(w) == "", "with all desks, racks and laboratories: " + World.validate(w))

static func buildsaves(t: Node) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(Saves.root))
	var w: Dictionary = t.fresh()
	var c := plan(w)
	Campus.add_room(c, "office", 7, 2, 10, 6, 0)
	Campus.add_wall(c, Vector2i(12, 2), Vector2i(12, 8))
	Campus.add_hole(c, Vector4i(1, 12, 0, 4), "glass")
	Campus.place(c, "desk", 8, 3, 1)
	c.rooms[-1].name = "Çalışma odası"
	c.blueprints.append(Campus.copy_room(c, int(c.rooms[-1].id), "Mine"))
	t.ok(Campus.build(w, c) == "", "something of our own")
	Campus.buy_land(w, 0)
	t.ok(Saves.write("own", w) == "", "saved")
	var back: Dictionary = Saves.read("own").w
	t.ok(t.diff(w, back) == "", "and loaded without a difference: " + t.diff(w, back))
	t.ok(back.campus.rooms[-1].cells[0] is Vector3i and back.campus.walls.keys().all(func(e): return e is Vector4i) and back.campus.holes.values().has("glass"), "with walls, doors and corners in place")
	t.ok(Campus.bill(back, w.campus, back.campus).total == 0.0 and Campus.trouble(back, back.campus).is_empty(), "nothing has to be paid again")
	# the same days follow, with and without a break
	t.days(w, 40, true)
	t.days(back, 40, true)
	t.ok(t.diff(w, back) == "", "the loaded company goes on in the same way")
	# a campus of a large company
	var big := Campus.shell(4, 320, 300, 6)
	var rich: Dictionary = AiTests.rich(t, 5)
	rich.infra.office = 4
	rich.campus = big
	Campus.settle(rich)
	t.ok(Campus.trouble(rich, big).is_empty(), "everybody gets everywhere on the headquarters: %s" % [Campus.trouble(rich, big)])
	t.ok(Saves.write("large", rich) == "" and t.diff(rich, Saves.read("large").w) == "", "a large campus is saved too")

static func stairs(c: Dictionary) -> Array:
	return c.items.filter(func(i): return i.kind == "stairs")

static func floors(t: Node) -> void:
	var w: Dictionary = t.fresh()
	w.fin.cash += 2e6
	w.fin.paid_in += 2e6
	var c := plan(w)
	t.ok(Campus.floors(c) == 1, "a garage has one floor")
	t.ok(Campus.add_room(c, "office", 1, 1, 6, 6, 0, 1) == "An upper floor needs a room below it.", "nothing floats in the air")
	t.ok(Campus.add_room(c, "office", 14, 8, 10, 7, 0, 1) == "An upper floor needs a room below it.", "not even with a part of it")
	t.ok(Campus.add_room(c, "office", 7, 8, 15, 7, 0, 2) == "Higher floors open at a later company stage.", "a startup builds two floors, not three")
	t.ok(Campus.add_room(c, "office", 7, 8, 10, 7, 0, 1) == "" and Campus.floors(c) == 2, "a floor on top of the garage")
	t.ok(stairs(c).size() == 1 and Campus.trouble(w, c).is_empty(), "stairs lead up to it: %s" % [Campus.trouble(w, c)])
	whole(t, c, "with a floor above")
	# the second room upstairs is reached through a door
	t.ok(Campus.add_room(c, "break", 17, 8, 5, 7, 0, 1) == "" and stairs(c).size() == 1 and Campus.trouble(w, c).is_empty(), "the next room there needs a door, not more stairs")
	t.ok(c.holes.keys().all(func(e): return e.z == 0 or not Build.HOLES[c.holes[e]].through or Campus.sides(e).all(func(s): return Campus.map(c).room.has(s))), "no door leads into the air")
	t.ok(Campus.add_hole(c, Vector4i(0, 9, 1, 8), "door") == "There is no ground behind that door.", "nor may one be added")
	t.ok(Campus.add_hole(c, Vector4i(0, 9, 1, 8), "pane") == "", "a glass wall may")
	# what stands on what
	var under := int(room_at(c, 18, 9).id)
	t.ok(Campus.demolish(c, int(room_at(c, 8, 9).id)) == "Another floor stands on this room. Remove that one first.", "the ground floor carries the upper one")
	var s: Dictionary = stairs(c)[0]
	var m := Campus.map(c)
	var up := Campus.above(m.room, s)
	t.ok(up.size() == 8 and up.all(func(x): return x.y == 1 and m.solid.has(x)), "nobody walks over the opening above the stairs")
	t.ok(Campus.place(c, "plant", up[0].x, up[0].z, 0, 0, {}, 1) != "" and Campus.place(c, "rug", up[0].x, up[0].z, 0, 0, {}, 1) != "", "nothing stands on it either")
	var links := Campus.links(c, m)
	t.ok(links.size() == 2 and links.all(func(l): return l.a.y == 0 and l.b.y == 1), "two people can pass each other on the stairs")
	var end: Vector3i = links[0].b
	t.ok(Campus.place(c, "plant", end.x, end.z, 0, 0, {}, 1) == "That would block a door.", "their end stays free")
	var foot: Vector3i = links[0].a
	var beside := Campus.edge_between(foot, foot + links[0].into)
	var from := Vector2i(beside.y, beside.w)
	t.ok(Campus.add_wall(c, from, from + (Vector2i(1, 0) if beside.x == 0 else Vector2i(0, 1)), 0) == "The wall would cut off stairs or a lift.", "no wall in front of them")
	# furniture and blueprints upstairs
	var had := stairs(c).size()
	var n: int = c.items.size()
	var spot := []
	for x in range(7, 16):
		for z in range(8, 14):
			if spot.is_empty() and Campus.fits(c, Campus.map(c), "desk", x, z, 0, 0, 1) == "": spot = [x, z]
	t.ok(spot and Campus.place(c, "desk", spot[0], spot[1], 0, 0, {}, 1) == "" and int(c.items[-1].floor) == 1, "a workstation upstairs")
	t.ok(Campus.place(c, "desk", spot[0], spot[1], 0, 0, {}, 1) == "Something else stands there.", "one in that place")
	# paying
	var b := Campus.bill(w, w.campus, c)
	t.ok(b.lines.any(func(l): return l[0] == "Columns and ceilings: {n} m²" and l[1].n == 105), "columns and ceilings are on the bill")
	var cash: float = w.fin.cash
	t.ok(Campus.build(w, c) == "" and World.validate(w) == "", "it is built")
	t.near(cash - w.fin.cash, b.total, "and paid")
	t.ok(int(w.infra.desks) == 7 and w.campus.fx.m2 == 210.0, "both floors count: %d desks, %d m²" % [w.infra.desks, w.campus.fx.m2])
	# without stairs nobody gets up
	c = plan(w)
	Campus.remove(c, int(stairs(c)[0].id))
	t.ok(Campus.trouble(w, c)[0] == "Nobody gets to floor {n}. Put stairs or a lift on the floor below.", "without stairs the plan is refused")
	# the upper floor goes, and its stairs with it
	c = plan(w)
	for r in w.campus.rooms:
		if int(r.floor) == 1: t.ok(Campus.demolish(c, int(r.id)) == "", "a room upstairs is torn down")
	t.ok(stairs(c).is_empty() and Campus.floors(c) == 1 and Campus.demolish(c, int(room_at(c, 8, 9).id)) == "", "the stairs went with it, and the ground floor is free again")
	# saved, loaded and walked through
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(Saves.root))
	t.ok(Saves.write("two", w) == "" and t.diff(w, Saves.read("two").w) == "", "two floors are saved and loaded")
	var paths := Paths.new(w.campus)
	var way := paths.find(Vector2(10, 22), Paths.place(Vector3i(20, 1, 10)))
	t.ok(way.size() > 3 and Paths.floor_of(way[0]) == 0 and Paths.floor_of(way[-1]) == 1, "from the garden to the room upstairs")
	var climbs := 0
	for i in way.size() - 1:
		if Paths.floor_of(way[i]) != Paths.floor_of(way[i + 1]):
			climbs += 1
			t.ok(paths.link(way[i], way[i + 1]).get("kind", "") == "stairs", "over the stairs, and nowhere else")
	t.ok(climbs == 1, "once")
	# blueprints upstairs, in every direction
	for k in ["office4", "meeting6", "break"]:
		for turn in 4:
			var e := Campus._empty(0, 60, 40)
			Campus.add_room(e, "hall", 10, 10, 20, 16)
			t.ok(Campus.stamp(e, Build.BLUEPRINTS[k], 12, 12, turn, 0, 1) == "" and stairs(e).size() == 1, "blueprint %s upstairs, turn %d" % [k, turn])
			t.ok(Campus.trouble(w, e).is_empty(), "and people get there: %s" % [Campus.trouble(w, e)])
			whole(t, e, "%s upstairs, turn %d" % [k, turn])
	# stairs never close a corridor
	var e := Campus.shell(1, 12, 4, 0)
	w.infra.office = 1
	Campus.add_room(e, "hall", 7, 13, 30, 2, 2, 1)
	Campus.add_room(e, "office", 7, 7, 12, 6, 2, 1)
	Campus.add_room(e, "office", 19, 7, 12, 6, 2, 1)
	Campus.add_room(e, "meeting", 7, 15, 7, 6, 2, 1)
	t.ok(Campus.trouble(w, e).is_empty(), "four rooms on a narrow hall: %s" % [Campus.trouble(w, e)])
	whole(t, e, "the narrow hall")
	t.ok(under > 0 and had == 1 and n > 0, "")

static func lifts(t: Node) -> void:
	var w: Dictionary = AiTests.rich(t, 3)
	var c := Campus._empty(2, 60, 40)
	Campus.add_room(c, "hall", 10, 10, 16, 12)
	c.holes[Vector4i(0, 15, 0, 22)] = "door"
	t.ok(Campus.place(c, "lift", 12, 11, 0, 3) == "It needs a room above it. Build that first.", "a lift needs somewhere to go")
	for f in [1, 2, 3]:
		t.ok(Campus.add_room(c, "office", 10, 10, 16, 12, 3, f) == "", "floor %d" % f)
	t.ok(Campus.add_room(c, "office", 10, 10, 16, 12, 3, 4) == "Higher floors open at a later company stage.", "a fifth floor comes later")
	t.ok(stairs(c).size() == 3 and Campus.trouble(w, c).is_empty(), "stairs on every floor: %s" % [Campus.trouble(w, c)])
	whole(t, c, "four floors")
	var at := []
	for x in range(10, 24):
		for z in range(10, 19):
			if at.is_empty() and Campus.fits(c, Campus.map(c), "lift", x, z, 0) == "": at = [x, z]
	t.ok(at and Campus.place(c, "lift", at[0], at[1], 0, 3) == "", "a lift")
	var m := Campus.map(c)
	var lift: Dictionary = c.items[-1]
	t.ok(Campus.above(m.room, lift).size() == 12, "its shaft goes through all floors")
	var links := Campus.links(c, m).filter(func(l): return l.kind == "lift")
	t.ok(links.any(func(l): return l.a.y == 0 and l.b.y == 3) and links.any(func(l): return l.a.y == 1 and l.b.y == 2), "it stops everywhere")
	for s in stairs(c): Campus.remove(c, int(s.id))
	t.ok(Campus.trouble(w, c).is_empty(), "and is enough by itself")
	var way := Paths.new(c).find(Paths.place(Vector3i(20, 0, 20)), Paths.place(Vector3i(20, 3, 20)))
	t.ok(range(way.size() - 1).filter(func(i): return Paths.floor_of(way[i]) != Paths.floor_of(way[i + 1])).size() == 1, "one ride from the ground to the top")
	# comfort: nobody likes many stairs
	var high := func(with: bool) -> float:
		var d: Dictionary = c.duplicate(true)
		if not with:
			d.items = d.items.filter(func(i): return i.kind != "lift")
		for x in [20, 22]: Campus.place(d, "desk", x, 18, 0, 3, {}, 3)
		return Campus.measure(d).comfort
	t.ok(high.call(true) > high.call(false) + 9.0, "a desk on the third floor is better with a lift: %d and %d" % [high.call(true), high.call(false)])
	# a wall through the shaft, a floor through it
	t.ok(Campus.add_wall(c, Vector2i(at[0] + 1, 10), Vector2i(at[0] + 1, 22), 2) != "", "no wall through the shaft")
	t.ok(Campus.add_room(c, "meeting", at[0] + 1, 10, 8, 12, 3, 2) == "The wall would cut off stairs or a lift.", "no room that cuts it")
	t.ok(Campus.move(c, int(lift.id), at[0] + 1, at[1], 0) == "" and Campus.trouble(w, c).is_empty(), "it can be moved by one metre")
	Campus.demolish(c, int(c.rooms.filter(func(r): return int(r.floor) == 3)[0].id))
	t.ok(c.items.has(lift) and Campus.above(Campus.map(c).room, lift).size() == 8, "with a floor less it goes on to the others")
	whole(t, c, "with a lift")
	# desks bought from the list go upstairs too
	w.campus = c
	Campus.settle(w)
	var before := int(w.infra.desks)
	t.ok(Campus.add_desks(w, 12) == 12 and int(w.infra.desks) == before + 12 and c.items.any(func(i): return i.kind == "desk" and int(i.floor) > 0), "bought desks fill the offices upstairs")
	whole(t, c, "furnished floors")
	t.ok(c.items.filter(func(i): return i.kind == "desk").all(func(i): return int(i.user) != 0), "people work there")

## A company with one data centre of that kind, ready to use.
static func with_site(t: Node, kind: String, stage := 4) -> Array:
	var w: Dictionary = AiTests.rich(t, stage)
	w.infra.sites = [Centre.found(w, kind, w.co.region, 0, 0, true)]
	return [w, w.infra.sites[0]]

static func centres(t: Node) -> void:
	for kind in Ai.SITES:
		var x := with_site(t, kind)
		var w: Dictionary = x[0]
		var s: Dictionary = x[1]
		whole(t, s.plan, kind)
		t.ok(Campus.trouble(w, s.plan).is_empty(), "%s: everybody gets everywhere: %s" % [kind, Campus.trouble(w, s.plan)])
		t.ok(Centre.slots(s) == int(Ai.SITES[kind].slots), "%s holds what its description says: %d" % [kind, Centre.slots(s)])
		if Centre.slots(s) > 0:
			t.near(Centre.steady(w, s), Ai.SITES[kind].steady, "%s: fewer failures" % kind, 0.02)
			t.ok(Centre.unlinked(w) == 0.0, "%s has enough switches" % kind)
			# full of good cards, it stays cool and has the power for them
			w.infra.gpus = {"k4": Infra.slots(w)}
			w.energy.extra = 5000.0
			w.energy.util = 1.0
			var o := Energy.place(w, int(s.id))
			t.ok(o.temp < 27.0 and o.work == 1.0 and o.lit == 1.0 and o.pue > 1.05 and o.pue < 1.6, "%s runs %d cards at %.1f degrees with %d kW, PUE %.2f" % [kind, Centre.slots(s), o.temp, o.draw, o.pue])
			t.ok(o.draw < maxf(Ai.SITES[kind].kw, Ai.SITES[kind].get("sunlit", 0.0)), "%s needs no more than its agreement asks for" % kind)
	# what belongs where
	var y := with_site(t, "plot")
	var w: Dictionary = y[0]
	var s: Dictionary = y[1]
	var c: Dictionary = s.plan.duplicate(true)
	t.ok(Campus.add_room(c, "office", 2, 2, 8, 8, 4) == "That kind of room doesn't belong in this building.", "no offices in a data centre")
	t.ok(Campus.add_room(w.campus.duplicate(true), "plant", 1, 1, 6, 6, 4) == "That kind of room doesn't belong in this building.", "no cooling plant in the office")
	t.ok(Campus.place(w.campus.duplicate(true), "pod", 5, 5, 0, 4) == "That belongs in a data centre.", "no dense racks in the office")
	# a data centre of one's own
	t.ok(Campus.stamp(c, Build.BLUEPRINTS.dc16, 25, 26, 0, 4) == "", "a hall with 16 dense racks: " + Campus.stamp(c, Build.BLUEPRINTS.dc16, 25, 26, 0, 4))
	var fx := Campus.measure(c)
	t.ok(int(fx.load) == 32 and Centre.powered(fx) == 0, "racks without power stay dark")
	t.ok(Campus.stamp(c, Build.BLUEPRINTS.power1, 18, 33, 0, 4) == "" and Centre.powered(Campus.measure(c)) == 32, "a transformer lights them up")
	t.ok(Campus.stamp(c, Build.BLUEPRINTS.cool1, 35, 28, 0, 4) == "" and Campus.trouble(w, c).is_empty(), "and a chiller cools them: %s" % [Campus.trouble(w, c)])
	var b := Campus.bill(w, s.plan, c)
	var cash: float = w.fin.cash
	var office: Dictionary = w.campus.duplicate(true)
	var before := Infra.slots(w)
	t.ok(Campus.build(w, c, int(s.id)) == "", "the work is ordered")
	t.near(cash - w.fin.cash, b.total, "and paid")
	t.ok(World.validate(w) == "", "the books balance: " + World.validate(w))
	t.ok(Infra.slots(w) == before + 384 and t.diff(office, w.campus) == "", "room for 384 more cards, and the office stays as it is")
	t.ok(w.awards.has("own_site") if w.awards is Dictionary else w.awards.any(func(a): return str(a).contains("own_site")), "an achievement")
	# machines are sold for a part of their price
	c = Centre.find(w, int(s.id)).plan.duplicate(true)
	Campus.remove(c, int(c.items.filter(func(i): return i.kind == "generator")[0].id))
	b = Campus.bill(w, Centre.plan(w, int(s.id)), c)
	t.ok(b.total < -5000.0 and b.total > -46000.0, "a used generator brings a part of its price: %d" % b.total)
	# racks that hold cards can't go
	Infra.buy_gpus(w, "k1", Infra.slots(w) - Infra.cards(w))
	c = Centre.plan(w, int(s.id)).duplicate(true)
	Campus.remove(c, int(c.items.filter(func(i): return i.kind == "trafo")[0].id))
	t.ok(Campus.trouble(w, c)[0] == "Your {n} graphics cards need more rack places than that." and Campus.build(w, c, int(s.id)) != "", "cards in use need their power")
	# more land
	var n: int = Centre.plan(w, int(s.id)).land.size()
	t.ok(Campus.buy_land(w, 0, int(s.id)) == "" and Centre.plan(w, int(s.id)).land.size() == n + 1 and w.campus.land.size() == 1, "land beside the data centre")
	t.ok(Campus.build(w, c, 99999) != "", "nobody builds in a place that doesn't exist")

static func centre_work(t: Node) -> void:
	var x := with_site(t, "centre")
	var w: Dictionary = x[0]
	var s: Dictionary = x[1]
	w.infra.gpus = {"k4": Infra.slots(w)}
	w.infra.servers = {"r8": ceili(Infra.slots(w) / 8.0)}
	w.infra.ram = Infra.ram_need(w)
	var cu := Infra.capacity(w)
	var steady := Infra.steady(w)
	w.energy.util = 1.0
	w.energy.extra = 5000.0
	var id := int(s.id)
	var temp: float = Energy.place(w, id).temp
	var speed := Infra.scaling(w, 64)
	var without := func(kind: String) -> Dictionary:
		var v: Dictionary = w.duplicate(true)
		var c: Dictionary = v.infra.sites[0].plan
		c.items = c.items.filter(func(i): return i.kind != kind)
		Centre.settle(v.infra.sites[0])
		return v
	t.ok(Infra.capacity(without.call("chiller")) < cu * 0.9, "without chillers the cards run slower")
	t.ok(Infra.steady(without.call("chiller")) < steady, "and break sooner")
	t.ok(Energy.place(without.call("chiller"), id).temp > temp + 10.0, "because the halls get hot: %.0f instead of %.0f degrees" % [Energy.place(without.call("chiller"), id).temp, temp])
	t.ok(Infra.steady(without.call("generator")) < steady, "without a generator there are more outages")
	t.ok(Infra.scaling(without.call("switch"), 64) < speed, "without core switches large runs wait")
	t.ok(Infra.slots(without.call("trafo")) == Infra.slots(w) - 1536, "without transformers there is no room for cards")
	t.ok(Auto.problems(without.call("trafo")).any(func(p): return str(p).contains("no power")), "the advisor says so")
	# an operations centre, a maintenance area, storage and guards
	var v: Dictionary = w.duplicate(true)
	v.infra.sites[0].fx.watch = 2
	t.ok(Centre.watch(v) > 0.9 and Infra.steady(v) > steady + 0.05, "control desks make everything steadier")
	v.infra.sites[0].fx.mend = 6
	t.ok(Centre.hands(v) > Centre.hands(w) + 1.5, "benches repair more cards")
	v.infra.sites[0].fx.spares = 5
	t.ok(Centre.parts_price(v) < 0.61, "spare parts make repairs cheaper")
	v.infra.sites[0].fx.tb = 1000
	t.near(Infra.storage(v), Infra.storage(w) + 1000.0, "storage systems add storage")
	v.infra.sites[0].fx.guard = 9
	t.ok(Centre.guarded(v) == 1.0 and Centre.guarded(w) < 1.0, "guards watch every building")
	# cards stand somewhere, and only once
	var placed := Centre.placed(w)
	t.ok(placed.values().reduce(func(a, b): return a + b, 0) == Infra.cards(w) and placed[int(s.id)] == 1536, "every card has its place: %s" % placed)
	# a year of it
	t.days(w, 200, true)
	t.ok(World.validate(w) == "" and w.co.over == "", "200 days with a data centre: " + World.validate(w))
	# building one takes its time
	var y: Dictionary = AiTests.rich(t, 3)
	t.ok(Infra.build_site(y, "hall", y.co.region) != "", "no data centre without an agreement with the grid operator")
	t.ok(Energy.sign_grid(y, "small", y.co.region) == "", "the agreement is signed")
	t.ok(Infra.build_site(y, "hall", y.co.region) == "" and Centre.plan(y, int(y.infra.sites[0].id)).is_empty(), "a building site can't be visited yet")
	var room := Infra.slots(y)
	t.days(y, 46)
	t.ok(Infra.slots(y) == room + 288 and not Centre.plan(y, int(y.infra.sites[0].id)).is_empty(), "45 days later it is open")

static func technicians(t: Node) -> void:
	var x := with_site(t, "centre")
	var w: Dictionary = x[0]
	var id := int(x[1].id)
	var role: String = C.ROLES.keys().filter(func(r): return C.ROLES[r].dept == "infra" and not C.ROLES[r].get("chief", false))[0]
	for i in 5: w.staff.append(Staff.make_person(w, role, 1))
	Staff.recount(w)
	Campus.settle(w)
	var office := Centre.in_office(w)
	var steady := Infra.steady(w)
	var tech: Dictionary = w.staff[-1]
	t.ok(Centre.post(w, int(tech.id), id) == "" and Centre.posted(w, tech) == id, "a technician goes to the data centre")
	t.ok(Campus.desk_of(w.campus, int(tech.id)).is_empty() and Centre.in_office(w) == office - 1, "and leaves the desk to others")
	t.ok(Infra.steady(w) > steady, "the machines run steadier")
	t.ok(Centre.post(w, int(w.staff[0].id), id) != "" or w.staff[0].dept == "infra", "only the infrastructure team works there")
	t.ok(Centre.crew_change(w, id, true) == "" and Centre.crew(w, id).size() == 2, "one more")
	t.ok(Centre.crew_change(w, id, false) == "" and Centre.crew(w, id).size() == 1, "one less")
	t.ok(Centre.post(w, int(Centre.crew(w, id)[0].id), 0) == "" and Centre.in_office(w) == office, "and back to the office")
	Centre.post(w, int(tech.id), id)
	Staff.transfer(w, int(tech.id), "software")
	t.ok(Centre.posted(w, tech) == 0 and Centre.crew(w, id).is_empty(), "whoever changes the department leaves the data centre")
	var team := Staff.members(w, "infra").size()
	while Centre.crew_change(w, id, true) == "": pass
	t.ok(Centre.crew(w, id).size() == team and Centre.in_office(w) == office - team, "no more than the team has: %d of %d" % [Centre.crew(w, id).size(), team])
	t.ok(Centre.crew_change(w, id, true) == "Nobody of the infrastructure team is free. Hire somebody first.", "and then somebody has to be hired")

static func centre_saves(t: Node) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(Saves.root))
	var x := with_site(t, "campus")
	var w: Dictionary = x[0]
	t.ok(Saves.write("dc", w) == "" and t.diff(w, Saves.read("dc").w) == "", "a data centre campus is saved and loaded")
	# a save of an earlier version gets the building, with as many places as before
	var old: Dictionary = w.duplicate(true)
	for kind in ["hall", "centre", "campus"]:
		old.version = 4
		old.infra.sites = [{"id": 900, "kind": kind, "region": w.co.region, "started": 0, "due": 10, "ready": true}, {"id": 901, "kind": "hall", "region": w.co.region, "started": 0, "due": 9999, "ready": false}]
		var slots := Infra.slots(old)
		var cash: float = old.fin.cash
		World.migrate(old)
		t.ok(Infra.slots(old) == slots and old.fin.cash == cash and World.validate(old) == "", "%s of version 4: %d places as before" % [kind, slots])
		t.ok(not Centre.plan(old, 900).is_empty() and Centre.plan(old, 901).is_empty(), "the finished one can be visited")
