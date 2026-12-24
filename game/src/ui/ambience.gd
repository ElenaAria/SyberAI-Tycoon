class_name Ambience
extends Node
## What is heard in and around the building: machines, people who type, rain,
## wind, thunder, birds, and the sea above a vault.

const LOOPS := ["hum", "rain", "wind", "air"]

var _streams := {}
var _loops := {}
var _single := []
var _levels := {}
var _rng := RandomNumberGenerator.new()
var _task := -1
var _bird := 4.0
var _type := 1.0
var _bubble := 1.0
var _thunder := [] # seconds until each one arrives
var app: App

func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	for k in LOOPS:
		var p := AudioStreamPlayer.new()
		p.volume_db = -80.0
		add_child(p)
		_loops[k] = p
		_levels[k] = 0.0
	for i in 5:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_single.append(p)
	_task = WorkerThreadPool.add_task(func(): set_deferred("_streams", streams()))

func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1

static func streams() -> Dictionary:
	return {"hum": Synth.wav(Synth.hum(), true), "rain": Synth.wav(Synth.rain(), true), "wind": Synth.wav(Synth.wind(), true), "air": Synth.wav(Synth.noise(5.0, 60.0, 420.0, 51, 0.8), true), "thunder": Synth.wav(Synth.thunder()), "bubble": Synth.wav(Synth.bubble()),
		"bird0": Synth.wav(Synth.bird(0)), "bird1": Synth.wav(Synth.bird(1)), "bird2": Synth.wav(Synth.bird(2)), "click0": Synth.wav(Synth.click(0)), "click1": Synth.wav(Synth.click(1)), "click2": Synth.wav(Synth.click(2))}

func flash() -> void:
	_thunder.append(_rng.randf_range(0.5, 2.6))

## How loud each loop should be: from the weather, the place and what the camera looks at.
static func levels(kind: String, place: int, racks: int, near: float, inside: bool, terrain: String) -> Dictionary:
	var out := {"hum": 0.0, "rain": 0.0, "wind": 0.0, "air": 0.0}
	var machines: float = clampf(racks / 24.0, 0.0, 1.0)
	out.hum = (0.10 + 0.5 * near) * machines if racks > 0 else 0.0
	out.air = 0.10 + 0.08 * near
	match kind:
		"rain": out.rain = 0.34
		"storm":
			out.rain = 0.55
			out.wind = 0.4
		"snow": out.wind = 0.22
		"sand": out.wind = 0.6
	if terrain == "sea": # everything is far away
		out.rain = 0.0
		out.wind = 0.0
		out.air = 0.35
	elif terrain in ["mine", "space", "moon"]:
		out.rain = 0.0
		out.wind = 0.0
		out.air = 0.2
	elif terrain in ["snow", "sand"]:
		out.wind = maxf(out.wind, 0.18)
	if inside: # another page lies over the building
		for k in out:
			out[k] *= 0.3
	return out

func _process(delta: float) -> void:
	if _streams.is_empty() or app == null:
		return
	var loud: float = Game.settings.get("ambience", 0.6) if Game.settings.sounds else 0.0
	var v: WorldView = app.world
	var goal := {}
	var on := loud > 0.01 and Game.running()
	var near := 0.0
	if on:
		near = clampf(1.25 - v.rig.far / 70.0, 0.0, 1.0)
		var racks: int = v.racks
		goal = levels(v.around.weather, v.place, racks, near, app.screen != "campus", v.around.terrain)
	for k in LOOPS:
		var p: AudioStreamPlayer = _loops[k]
		_levels[k] = move_toward(_levels[k], goal.get(k, 0.0) * loud, delta * 0.35)
		if _levels[k] > 0.004:
			if not p.playing:
				p.stream = _streams[k]
				p.play(_rng.randf() * 2.0)
			p.volume_db = linear_to_db(_levels[k]) - 6.0
		elif p.playing:
			p.stop()
	if not on or app.screen != "campus":
		_thunder.clear()
		return
	for i in range(_thunder.size() - 1, -1, -1):
		_thunder[i] -= delta
		if _thunder[i] <= 0.0:
			_thunder.remove_at(i)
			_once("thunder", 0.6 * loud, _rng.randf_range(0.8, 1.15))
	var hour: float = v.hour
	_bird -= delta
	if _bird <= 0.0:
		_bird = _rng.randf_range(2.5, 13.0)
		if not v.around.weather in ["rain", "storm", "snow", "sand"] and v.place == 0 and hour > 5.0 and hour < 20.0 and v.around.season in ["spring", "summer"]:
			_once("bird%d" % _rng.randi_range(0, 2), _rng.randf_range(0.03, 0.11) * loud, _rng.randf_range(0.85, 1.2))
	_type -= delta
	if _type <= 0.0:
		_type = _rng.randf_range(0.07, 0.24) if _rng.randf() < 0.84 else _rng.randf_range(0.6, 2.6)
		if Game.speed > 0 and v.crowd.lit.size() > 0 and near > 0.45:
			_once("click%d" % _rng.randi_range(0, 2), _rng.randf_range(0.02, 0.07) * loud * near, _rng.randf_range(0.8, 1.2))
	if v.around.terrain == "sea":
		_bubble -= delta
		if _bubble <= 0.0:
			_bubble = _rng.randf_range(0.2, 3.5)
			_once("bubble", _rng.randf_range(0.05, 0.16) * loud, _rng.randf_range(0.5, 1.4))

func _once(what: String, loud: float, pitch: float) -> void:
	for p in _single:
		if not p.playing:
			p.stream = _streams[what]
			p.volume_db = linear_to_db(maxf(0.0001, loud))
			p.pitch_scale = pitch
			p.play()
			return
