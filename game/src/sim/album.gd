class_name Album
extends RefCounted
## Pictures of how the building looked, kept small: one whenever something was
## built, at most one a month. The photo mode plays them like a film.

const MOST := 60

static func pack(c: Dictionary) -> String:
	var small := {"level": c.level, "next": c.next, "rooms": c.rooms.map(func(r): return {"id": r.id, "kind": r.kind, "floor": r.floor, "cells": r.cells, "team": "", "name": "", "paint": r.get("paint", ""), "tiles": r.get("tiles", "")}), "walls": c.walls, "holes": c.holes, "land": c.land, "style": c.get("style", {}),
		"items": c.items.map(func(i): return {"id": i.id, "kind": i.kind, "x": i.x, "z": i.z, "floor": i.floor, "rot": i.rot, "user": 0})}
	var bytes := var_to_bytes(small)
	return "%d:%s" % [bytes.size(), Marshalls.raw_to_base64(bytes.compress(FileAccess.COMPRESSION_ZSTD))]

static func plan(x: Dictionary) -> Dictionary:
	var cut: PackedStringArray = str(x.plan).split(":")
	if cut.size() != 2 or cut[0].to_int() > 8000000:
		return {}
	var raw := Marshalls.base64_to_raw(cut[1]).decompress(cut[0].to_int(), FileAccess.COMPRESSION_ZSTD)
	var c = bytes_to_var(raw) # plain values only: objects are not allowed here
	if not c is Dictionary or not c.has("rooms"):
		return {}
	c.merge({"blueprints": [], "offers": [], "away": {"desks": 0, "racks": 0, "labs": 0}, "fx": {}})
	return c

static func look(c: Dictionary) -> int:
	return hash([c.rooms.map(func(r): return [r.kind, r.floor, r.cells.size(), r.get("paint", "")]), c.items.map(func(i): return [i.kind, i.x, i.z, i.floor]), Style.of(c)])

static func monthly(w: Dictionary) -> void:
	var a: Array = w.get_or_add("album", [])
	var now := look(w.campus)
	if a and int(a[-1].look) == now:
		return
	a.append({"day": int(w.day), "look": now, "plan": pack(w.campus), "people": w.staff.size()})
	if a.size() > MOST: # every second one of the older half goes
		var out := []
		for i in a.size():
			if i == 0 or i >= MOST / 2 or i % 2 == 0:
				out.append(a[i])
		w.album = out
