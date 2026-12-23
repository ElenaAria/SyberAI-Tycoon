class_name R
extends RefCounted
## The world's own random numbers. The state lives in the world (w.rng), so a
## saved game continues exactly as it would have, and a seed replays a game.

static func u32(w: Dictionary) -> int:
	# mulberry32
	var a: int = (int(w.rng) + 0x6D2B79F5) & 0xFFFFFFFF
	w.rng = a
	var t: int = ((a ^ (a >> 15)) * (1 | a)) & 0xFFFFFFFF
	t = (t ^ ((t + (((t ^ (t >> 7)) * (61 | t)) & 0xFFFFFFFF)) & 0xFFFFFFFF)) & 0xFFFFFFFF
	return (t ^ (t >> 14)) & 0xFFFFFFFF

static func f(w: Dictionary) -> float:
	return float(u32(w)) / 4294967296.0

static func between(w: Dictionary, a: float, b: float) -> float:
	return a + (b - a) * f(w)

static func integer(w: Dictionary, a: int, b: int) -> int:
	return a + int(f(w) * float(b - a + 1))

static func chance(w: Dictionary, p: float) -> bool:
	return f(w) < p

static func pick(w: Dictionary, list: Array) -> Variant:
	return list[int(f(w) * list.size())]

## Roughly normal, mean 0, spread 1.
static func normal(w: Dictionary) -> float:
	return (f(w) + f(w) + f(w) + f(w) - 2.0) * 1.732
