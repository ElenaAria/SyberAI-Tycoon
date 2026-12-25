class_name Cables
extends RefCounted
## A cupboard full of cables, for whoever wants to repair something with
## their own hands. Every fault has a tangle of its own: always the same one,
## and it can always be solved, because it is drawn first and twisted then.

const N := 1
const E := 2
const S := 4
const W := 8
const TIRED := 5.0 # energy that a repair costs the founder

## {w, h, cells: [mask], from: index, to: [index]}
static func tangle(seed_: int, wide := 6, high := 4) -> Dictionary:
	for k in 20: # now and then a tangle has too few ends: then the next one
		var p := _grow(seed_ + k * 100003, wide, high)
		if p.to.size() == 3 and not solved(p):
			return p
	return _grow(seed_, wide, high)

static func _grow(seed_: int, wide: int, high: int) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = seed_ * 9176 + 41
	var cells := []
	cells.resize(wide * high)
	cells.fill(0)
	var from := r.randi_range(0, high - 1) * wide
	# a tree through the whole cupboard, grown at random
	var seen := {from: true}
	var edge := [from]
	while edge:
		var k: int = edge.size() - 1 if r.randf() < 0.72 else r.randi_range(0, edge.size() - 1)
		var at: int = edge[k]
		var ways := []
		for d in [N, E, S, W]:
			var to := step(at, d, wide, high)
			if to >= 0 and not seen.has(to):
				ways.append([d, to])
		if ways.is_empty():
			edge.remove_at(k)
			continue
		var way: Array = ways[r.randi_range(0, ways.size() - 1)]
		cells[at] |= way[0]
		cells[way[1]] |= back(way[0])
		seen[way[1]] = true
		edge.append(way[1])
	# three machines at the right side, on ends that lead somewhere
	var ends := []
	for i in cells.size():
		if i != from and cells[i] in [N, E, S, W]:
			ends.append(i)
	ends.sort_custom(func(a, b): return a % wide > b % wide or a % wide == b % wide and a < b)
	var to_ := ends.slice(0, 3)
	# only what leads to them stays
	var keep := {}
	for t in to_:
		for i in path(cells, from, t, wide, high):
			keep[i] = true
	for i in cells.size():
		if not keep.has(i):
			cells[i] = 0
	for i in cells.size():
		for d in [N, E, S, W]:
			if cells[i] & d and cells[step(i, d, wide, high)] == 0:
				cells[i] &= ~d
	for i in cells.size(): # and now somebody has pulled at everything
		for k in r.randi_range(1, 3):
			cells[i] = turned(cells[i])
	return {"w": wide, "h": high, "cells": cells, "from": from, "to": to_, "turns": 0}

static func step(i: int, d: int, wide: int, high: int) -> int:
	var x := i % wide
	var y := i / wide
	match d:
		N: y -= 1
		S: y += 1
		E: x += 1
		W: x -= 1
	return y * wide + x if x >= 0 and y >= 0 and x < wide and y < high else -1

static func back(d: int) -> int:
	return {N: S, S: N, E: W, W: E}[d]

static func turned(mask: int) -> int:
	return ((mask << 1) & 15) | (mask >> 3)

static func path(cells: Array, a: int, b: int, wide: int, high: int) -> Array:
	var came := {a: -1}
	var next := [a]
	while next:
		var at: int = next.pop_front()
		if at == b:
			break
		for d in [N, E, S, W]:
			if cells[at] & d:
				var to := step(at, d, wide, high)
				if to >= 0 and cells[to] & back(d) and not came.has(to):
					came[to] = at
					next.append(to)
	var out := []
	var i: int = b if came.has(b) else -1
	while i >= 0:
		out.append(i)
		i = came[i]
	return out

## Every cell that has power now.
static func live(p: Dictionary) -> Dictionary:
	var out := {p.from: true}
	var next := [p.from]
	while next:
		var at: int = next.pop_front()
		for d in [N, E, S, W]:
			if p.cells[at] & d:
				var to := step(at, d, p.w, p.h)
				if to >= 0 and p.cells[to] & back(d) and not out.has(to):
					out[to] = true
					next.append(to)
	return out

static func solved(p: Dictionary) -> bool:
	var on := live(p)
	return p.to.all(func(t): return on.has(t))

static func turn(p: Dictionary, i: int) -> void:
	if i >= 0 and i < p.cells.size() and p.cells[i] != 0 and not solved(p):
		p.cells[i] = turned(p.cells[i])
		p.turns = int(p.turns) + 1

# ---------- what it repairs ----------

static func why_not(w: Dictionary) -> String:
	if Founder.person(w).is_empty() or int(w.founder.down) > int(w.day):
		return "You are ill. Somebody else has to do it."
	if w.founder.energy < 12.0:
		return "You are too tired to hold a screwdriver."
	return ""

static func _worked(w: Dictionary) -> void:
	w.founder.energy = maxf(0.0, w.founder.energy - TIRED)
	var e := Founder.person(w)
	if e:
		e.skills["infrastructure"] = minf(90.0, e.skills.get("infrastructure", 20.0) + 0.5)
	w.founder["cables"] = int(w.founder.get("cables", 0)) + 1
	if int(w.founder.cables) >= 5:
		Progress.award(w, "own_hands")

## An outage ends today, because the player found the right cable.
static func mend_service(w: Dictionary, outage: int) -> String:
	var err := why_not(w)
	if err != "":
		return err
	for o in w.outages:
		if int(o.id) == outage and o.state == "open":
			o.fix = "hand"
			Hosting._solve(w, o, "{name} is running again. You found the cable yourself.")
			_worked(w)
			return ""
	return "That outage is already over."

static func mend_machine(w: Dictionary, job: int) -> String:
	var err := why_not(w)
	if err != "":
		return err
	var j := Ops.find(w, job)
	if j.is_empty():
		return "That is already repaired."
	Ops._mended(w, j)
	_worked(w)
	return ""
