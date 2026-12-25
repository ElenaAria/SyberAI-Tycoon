class_name Synth
extends RefCounted
## Every sound of the game is calculated here: no recordings are used.

const RATE := 22050
const C4 := 261.63

static func wav(x: PackedFloat32Array, loop := false) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(x.size() * 2)
	for i in x.size():
		data.encode_s16(i * 2, int(clampf(x[i], -1.0, 1.0) * 32000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.data = data
	if loop:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = x.size()
	return s

static func _room(seconds: float) -> PackedFloat32Array:
	var x := PackedFloat32Array()
	x.resize(int(seconds * RATE))
	return x

# ---------- instruments, all of them play a C ----------

## An electric piano: a tone whose overtones fade first.
static func keys() -> PackedFloat32Array:
	var x := _room(2.4)
	var step := TAU * C4 / RATE
	for i in x.size():
		var t := float(i) / RATE
		var p := step * i
		x[i] = sin(p + 1.25 * exp(-5.0 * t) * sin(p) + 0.12 * sin(p * 2.0)) * exp(-1.9 * t) * minf(1.0, t * 160.0) * minf(1.0, (2.4 - t) * 9.0) * 0.6
	return x

## A soft carpet of sound that swells and goes.
static func pad() -> PackedFloat32Array:
	var x := _room(5.6)
	var step := TAU * C4 / RATE
	for i in x.size():
		var t := float(i) / RATE
		var p := step * i
		var swell := smoothstep(0.0, 1.3, t) * smoothstep(5.6, 3.4, t)
		x[i] = (sin(p * 0.9985) + sin(p * 1.0017) + 0.32 * sin(p * 2.003) + 0.14 * sin(p * 3.0) * (0.6 + 0.4 * sin(t * 1.9))) * swell * 0.3
	return x

static func bass() -> PackedFloat32Array:
	var x := _room(1.7)
	var step := TAU * C4 / RATE # two octaves lower when it is played
	for i in x.size():
		var t := float(i) / RATE
		var p := step * i
		x[i] = (sin(p) + 0.22 * sin(p * 2.0) * exp(-3.0 * t)) * exp(-1.2 * t) * minf(1.0, t * 90.0) * minf(1.0, (1.7 - t) * 8.0) * 0.8
	return x

static func bell() -> PackedFloat32Array:
	var x := _room(2.8)
	var step := TAU * C4 / RATE
	for i in x.size():
		var t := float(i) / RATE
		var p := step * i
		x[i] = (sin(p) * exp(-1.6 * t) + 0.35 * sin(p * 2.76) * exp(-4.2 * t) + 0.18 * sin(p * 5.4) * exp(-9.0 * t)) * minf(1.0, t * 300.0) * minf(1.0, (2.8 - t) * 6.0) * 0.5
	return x

static func brush() -> PackedFloat32Array:
	var x := _room(0.16)
	var r := _dice(3)
	var low := 0.0
	for i in x.size():
		var t := float(i) / RATE
		var n := r.randf_range(-1.0, 1.0)
		low = lerpf(low, n, 0.35)
		x[i] = (n - low) * exp(-26.0 * t) * minf(1.0, t * 500.0) * 0.5
	return x

static func kick() -> PackedFloat32Array:
	var x := _room(0.3)
	var p := 0.0
	for i in x.size():
		var t := float(i) / RATE
		p += TAU * (46.0 + 70.0 * exp(-32.0 * t)) / RATE
		x[i] = sin(p) * exp(-11.0 * t) * minf(1.0, t * 400.0) * 0.9
	return x

static func _dice(seed_: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	return r

# ---------- what one hears around ----------

## Noise between two edges, without a seam where it begins again.
static func noise(seconds: float, low: float, high: float, seed_: int, loud := 1.0) -> PackedFloat32Array:
	var over := RATE / 2 # half a second is blended into the beginning
	var n := int(seconds * RATE)
	var y := PackedFloat32Array()
	y.resize(n + over)
	var r := _dice(seed_)
	var a := 1.0 - exp(-TAU * high / RATE)
	var b := 1.0 - exp(-TAU * low / RATE)
	var l1 := 0.0
	var l2 := 0.0
	var h := 0.0
	var top := 0.0
	for i in y.size():
		l1 += (r.randf_range(-1.0, 1.0) - l1) * a
		l2 += (l1 - l2) * a
		h += (l2 - h) * b
		y[i] = l2 - h
		top = maxf(top, absf(y[i]))
	var x := PackedFloat32Array()
	x.resize(n)
	for i in n:
		var v := y[i]
		if i < over:
			var k := float(i) / over
			v = y[i] * sqrt(k) + y[n + i] * sqrt(1.0 - k)
		x[i] = v / top * 0.75 * loud
	return x

## Fans and transformers: noise with a deep tone in it. The tones fit into the loop exactly.
static func hum() -> PackedFloat32Array:
	var x := noise(4.0, 140.0, 900.0, 11, 0.55)
	for i in x.size():
		var t := float(i) / RATE
		x[i] += 0.16 * sin(TAU * 100.0 * t) + 0.08 * sin(TAU * 200.0 * t) + 0.05 * sin(TAU * 317.0 * t) * (0.7 + 0.3 * sin(TAU * 0.5 * t))
	return x

static func rain() -> PackedFloat32Array:
	var x := noise(4.0, 900.0, 7000.0, 21, 0.5)
	var r := _dice(5)
	for k in 420: # single drops
		var at := r.randi_range(0, x.size() - 400)
		var tone := r.randf_range(900.0, 2600.0)
		var loud := r.randf_range(0.04, 0.2)
		for i in 380:
			x[at + i] += sin(TAU * tone * i / RATE) * exp(-i / 60.0) * loud
	return x

static func wind() -> PackedFloat32Array:
	var x := noise(8.0, 90.0, 620.0, 31, 1.0)
	for i in x.size():
		var t := float(i) / RATE
		x[i] *= 0.55 + 0.3 * sin(TAU * t / 8.0) + 0.15 * sin(TAU * t / 2.0)
	return x

static func thunder() -> PackedFloat32Array:
	var x := noise(4.5, 22.0, 190.0, 41, 1.0)
	for i in x.size():
		var t := float(i) / RATE
		x[i] *= (exp(-1.1 * t) + 0.5 * exp(-pow((t - 0.8) * 3.0, 2.0)) + 0.35 * exp(-pow((t - 1.7) * 2.5, 2.0))) * minf(1.0, t * 30.0) * minf(1.0, (4.5 - t) * 3.0)
	return x

## A bird says something short.
static func bird(kind: int) -> PackedFloat32Array:
	var r := _dice(60 + kind)
	var parts := r.randi_range(2, 5)
	var x := _room(parts * 0.13 + 0.1)
	var base := r.randf_range(2300.0, 3600.0)
	for k in parts:
		var from := base * r.randf_range(0.85, 1.25)
		var to := from * r.randf_range(0.75, 1.3)
		var at := int(k * 0.13 * RATE)
		var p := 0.0
		var n := int(0.09 * RATE)
		for i in n:
			var u := float(i) / n
			p += TAU * lerpf(from, to, u) / RATE
			x[at + i] += sin(p) * sin(PI * u) * 0.4
	return x

static func bubble() -> PackedFloat32Array:
	var x := _room(0.35)
	var p := 0.0
	for i in x.size():
		var t := float(i) / RATE
		p += TAU * (240.0 + 900.0 * t) / RATE
		x[i] = sin(p) * exp(-13.0 * t) * minf(1.0, t * 120.0) * 0.6
	return x

## Somebody types.
static func click(kind: int) -> PackedFloat32Array:
	var r := _dice(80 + kind)
	var x := _room(0.05)
	var tone := r.randf_range(1500.0, 2600.0)
	for i in x.size():
		var t := float(i) / RATE
		x[i] = (r.randf_range(-1.0, 1.0) * exp(-190.0 * t) * 0.6 + sin(TAU * tone * t) * exp(-140.0 * t) * 0.3) * 0.7
	return x

static func tones(notes: Array) -> PackedFloat32Array:
	var length := int(RATE * 0.11)
	var x := PackedFloat32Array()
	x.resize(length * notes.size())
	for k in notes.size():
		for i in length:
			x[k * length + i] = sin(TAU * notes[k] * i / RATE) * pow(1.0 - float(i) / length, 2.0) * minf(1.0, i / 60.0) * 0.67
	return x

## Somebody who speaks without words: short syllables that go up and down.
static func voice(pitch: float, temper: String, long: int) -> PackedFloat32Array:
	var way: Array = {"warm": [0.1, 1.06, 0.92], "funny": [0.075, 1.32, 0.8], "calm": [0.13, 1.0, 0.95], "cheeky": [0.066, 1.22, 0.86], "strict": [0.09, 1.0, 1.0], "dreamy": [0.15, 1.16, 0.9]}.get(temper, [0.1, 1.1, 0.9])
	var base := 130.0 * pow(4.2, pitch)
	var each := int(RATE * way[0])
	var r := _dice(int(pitch * 100.0) + long)
	var x := PackedFloat32Array()
	x.resize(each * long)
	var phase := 0.0
	var gap := 0
	for k in long:
		var rest: bool = k > 0 and k % 5 == 4
		gap = gap + 1 if rest else gap
		var f: float = base * lerpf(way[2], way[1], r.randf()) * (0.9 if k == long - 1 else 1.0)
		var open: float = r.randf_range(2.2, 4.4) # which vowel
		for i in each:
			var t := float(i) / each
			phase = fmod(phase + f * (1.0 + 0.03 * sin(t * 9.0)) / RATE, 1.0)
			var tone := sin(TAU * phase) * 0.6 + sin(TAU * phase * 2.0) * 0.28 + sin(TAU * phase * roundf(open)) * 0.22
			x[k * each + i] = 0.0 if rest else tone * sin(PI * pow(t, 0.7)) * 0.5
	return x

## Five seconds of deep trembling, with glasses in the cupboard.
static func quake() -> PackedFloat32Array:
	var r := _dice(77)
	var x := _room(5.4)
	var low := 0.0
	var slow := 0.0
	for i in x.size():
		var t := float(i) / RATE
		low = lerpf(low, r.randf_range(-1.0, 1.0), 0.02)
		slow = lerpf(slow, low, 0.05)
		var loud := smoothstep(0.0, 0.7, t) * smoothstep(5.4, 2.6, t)
		x[i] = clampf((slow * 9.0 + sin(TAU * (31.0 + sin(t * 7.0) * 5.0) * t) * 0.35 + r.randf_range(-1.0, 1.0) * 0.05 * maxf(0.0, sin(t * 47.0))) * loud, -0.95, 0.95)
	return x
