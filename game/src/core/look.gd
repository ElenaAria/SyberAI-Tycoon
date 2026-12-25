class_name Look
extends RefCounted
## What a person looks like. Everybody has one number; those from CUSTOM on
## were put together by the player, digit by digit.

const CUSTOM := 1000000
const PARTS := {"skin": 5, "hair": 6, "cut": 6, "shirt": 8, "glasses": 3, "beard": 2} # how many of each there are
const NAMES := {"skin": "Skin", "hair": "Hair colour", "cut": "Hair", "shirt": "Clothes", "glasses": "Glasses", "beard": "Beard"}

static func pack(d: Dictionary) -> int:
	var n := 0
	var place := 1
	for k in PARTS:
		n += (int(d.get(k, 0)) % PARTS[k]) * place
		place *= 10
	return CUSTOM + n

static func own(n: int) -> bool:
	return n >= CUSTOM

static func unpack(n: int) -> Dictionary:
	var d := {}
	n -= CUSTOM
	for k in PARTS:
		d[k] = (n % 10) % PARTS[k]
		n /= 10
	return d

## Everything about how somebody looks, for the portrait and the figure in the building alike.
static func of(n: int) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = n * 7919 + 13
	var d := {"skin": r.randi() % 5, "hair": r.randi() % 6, "shirt": r.randi() % 8}
	d["cut"] = [[0, 5], [1, 1], [2, 0], [1, 3], [4, 4]][r.randi() % 5][r.randi() % 2]
	d["wide"] = r.randf() < 0.55 or d.cut == 4
	d["tone"] = r.randf()
	d["glasses"] = 1 + r.randi() % 2 if r.randi() % 4 == 0 else 0
	d["beard"] = 1 if d.cut == 4 or d.wide and d.cut in [0, 5] and r.randi() % 4 == 0 else 0
	if own(n):
		d.merge(unpack(n), true)
		d.tone = d.shirt / 8.0
		if d.cut == 4:
			d.beard = 1
	return d

## Something to begin with.
static func any(r: int) -> Dictionary:
	var d := {}
	for k in PARTS:
		d[k] = absi(hash([r, k])) % PARTS[k]
	d.beard = 0 if absi(hash(r)) % 3 else 1
	d.glasses = d.glasses if absi(hash([r, 5])) % 3 == 0 else 0
	return d
