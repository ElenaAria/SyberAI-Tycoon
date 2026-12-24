class_name Music
extends Node
## Quiet music that is made up while the game runs. A piece has a key, a pace
## and a mood; instruments come and go every eight bars, and after two minutes
## there is a pause in which only the building is heard.

const MOODS := {
	"calm": {"pace": [62.0, 70.0], "chords": [[[0, [0, 4, 7, 11]], [5, [0, 4, 7, 11]]], [[0, [0, 4, 7, 14]], [9, [0, 3, 7, 10]], [5, [0, 4, 7, 11]], [7, [0, 5, 7, 12]]]], "minor": false, "drums": 0.15, "tune": "bell"},
	"work": {"pace": [74.0, 84.0], "chords": [[[2, [0, 3, 7, 10]], [7, [0, 4, 7, 10]], [0, [0, 4, 7, 11]], [9, [0, 3, 7, 10]]], [[0, [0, 4, 7, 11]], [4, [0, 3, 7, 10]], [5, [0, 4, 7, 11]], [7, [0, 4, 7, 10]]], [[5, [0, 4, 7, 11]], [4, [0, 3, 7, 10]], [2, [0, 3, 7, 10]], [0, [0, 4, 7, 14]]]], "minor": false, "drums": 0.75, "tune": "keys"},
	"night": {"pace": [58.0, 66.0], "chords": [[[9, [0, 3, 7, 14]], [5, [0, 4, 7, 11]], [0, [0, 4, 7, 11]], [7, [0, 5, 7, 12]]], [[2, [0, 3, 7, 10]], [9, [0, 3, 7, 10]]]], "minor": false, "drums": 0.1, "tune": "bell"},
	"worry": {"pace": [64.0, 72.0], "chords": [[[0, [0, 3, 7, 10]], [8, [0, 4, 7, 11]], [5, [0, 3, 7, 10]], [7, [0, 4, 7, 10]]], [[0, [0, 3, 7, 14]], [5, [0, 3, 7, 10]]]], "minor": true, "drums": 0.35, "tune": "keys"},
}
const HAPPY := [0, 2, 4, 7, 9] # the notes of the tune, which never quarrel with a chord
const SAD := [0, 3, 5, 7, 10]
const BARS := 40
const REST := [18.0, 45.0]

var mood := "calm"
var piece := {}
var _rng := RandomNumberGenerator.new()
var _tones := {}
var _player := AudioStreamPlayer.new()
var _play: AudioStreamPlaybackPolyphonic
var _queue := [] # [time, instrument, half tones from C4, loudness]
var _time := 0.0
var _bar := 0
var _next_bar := 0.0
var _rest := 2.0
var _task := -1

func _ready() -> void:
	_rng.randomize()
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	var bus := AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(bus, "Music")
	var low := AudioEffectLowPassFilter.new()
	low.cutoff_hz = 4200.0
	AudioServer.add_bus_effect(bus, low)
	var hall := AudioEffectReverb.new()
	hall.room_size = 0.72
	hall.wet = 0.24
	hall.dry = 0.85
	hall.damping = 0.7
	AudioServer.add_bus_effect(bus, hall)
	var many := AudioStreamPolyphonic.new()
	many.polyphony = 40
	_player.stream = many
	_player.bus = "Music"
	add_child(_player)
	_task = WorkerThreadPool.add_task(_make)

func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1

## Calculating the instruments takes a moment, so it happens beside the game.
func _make() -> void:
	var t := instruments()
	set_deferred("_tones", t)

static func instruments() -> Dictionary:
	return {"keys": Synth.wav(Synth.keys()), "pad": Synth.wav(Synth.pad()), "bass": Synth.wav(Synth.bass()), "bell": Synth.wav(Synth.bell()), "brush": Synth.wav(Synth.brush()), "kick": Synth.wav(Synth.kick())}

func _process(delta: float) -> void:
	if _tones.is_empty():
		return
	var loud: float = Game.settings.get("music", 0.5) if Game.settings.sounds else 0.0
	if loud <= 0.01:
		if _player.playing:
			_player.stop()
			_queue.clear()
			piece = {}
		return
	if not _player.playing:
		_player.play()
		_play = _player.get_stream_playback()
	_player.volume_db = linear_to_db(loud * loud) - 5.0
	_time += delta
	if piece.is_empty():
		_rest -= delta
		if _rest > 0.0:
			return
		piece = begin(mood, _rng)
		_bar = 0
		_next_bar = _time + 0.3
	while _time > _next_bar - 0.5 and not piece.is_empty():
		for n in bar(piece, _bar, _rng):
			_queue.append([_next_bar + n[0], n[1], n[2], n[3]])
		_next_bar += piece.beat * 4.0
		_bar += 1
		if _bar >= int(piece.bars):
			piece = {}
			_rest = _rng.randf_range(REST[0], REST[1]) + 6.0
	for n in _queue.duplicate():
		if n[0] <= _time:
			_queue.erase(n)
			_play.play_stream(_tones[n[1]], 0.0, linear_to_db(n[3]), pow(2.0, n[2] / 12.0))

## The next piece begins soon, in another mood: something has happened.
func turn(to: String) -> void:
	if to == mood or not MOODS.has(to):
		return
	mood = to
	if not piece.is_empty() and (to == "worry" or piece.mood == "worry"):
		piece.bars = mini(int(piece.bars), _bar + 1)
		_rest = 1.0

# ---------- writing it ----------

static func begin(mood_: String, r: RandomNumberGenerator) -> Dictionary:
	var m: Dictionary = MOODS[mood_]
	var p := {"mood": mood_, "key": [-5, -3, -1, 0, 2, 3][r.randi() % 6], "beat": 60.0 / r.randf_range(m.pace[0], m.pace[1]), "chords": m.chords[r.randi() % m.chords.size()], "bars": BARS, "at": 6, "parts": [], "comp": []}
	for k in BARS / 8: # who plays in every eight bars; the first and the last ones are thin
		var middle: bool = k > 0 and k < BARS / 8 - 1
		p.parts.append({"bass": middle or r.randf() < 0.3, "drums": middle and r.randf() < m.drums, "tune": k > 0 and r.randf() < (0.85 if middle else 0.4), "keys": k > 0 or r.randf() < 0.5})
	for k in 3: # where in a bar the chords fall
		p.comp.append([[0.0, 2.5], [0.0, 1.5, 3.0], [0.5, 2.0], [0.0, 1.5, 2.5, 3.5], [0.0]][r.randi() % 5])
	return p

## The notes of one bar: [seconds after its beginning, instrument, half tones from C4, loudness].
static func bar(p: Dictionary, n: int, r: RandomNumberGenerator) -> Array:
	var out := []
	var beat: float = p.beat
	var part: Dictionary = p.parts[mini(n / 8, p.parts.size() - 1)]
	var chord: Array = p.chords[n % p.chords.size()]
	var root: int = int(p.key) + int(chord[0])
	if root > 6:
		root -= 12
	var last: bool = n == int(p.bars) - 1
	for i in chord[1]:
		out.append([0.0, "pad", root + int(i) - (12 if int(i) > 9 else 0), 0.105])
	if last:
		out.append([0.0, "keys", root, 0.2])
		return out
	if part.keys:
		for at in p.comp[n % 3]:
			var soft := r.randf_range(0.10, 0.17)
			for i in chord[1].size():
				if r.randf() < 0.86:
					out.append([_swing(at) * beat + i * 0.012 + r.randf() * 0.014, "keys", root + int(chord[1][i]), soft * (1.0 if i > 0 else 0.8)])
	if part.bass:
		out.append([0.0, "bass", root - 24 if root > -4 else root - 12, 0.34])
		if r.randf() < 0.55:
			out.append([_swing(2.5) * beat, "bass", root - 24 + (7 if r.randf() < 0.5 else 0) if root > -4 else root - 12, 0.22])
	if part.drums:
		out.append([0.0, "kick", 0, 0.34])
		if r.randf() < 0.6:
			out.append([_swing(2.5) * beat, "kick", 0, 0.22])
		for k in 8:
			if k % 2 == 0 or r.randf() < 0.6:
				out.append([_swing(k * 0.5) * beat + r.randf() * 0.01, "brush", 0, 0.16 if k in [2, 6] else 0.07])
	if part.tune and r.randf() < 0.8:
		var scale: Array = SAD if MOODS[p.mood].minor else HAPPY
		var at := 0.0
		while at < 3.6:
			if r.randf() < 0.62:
				p.at = clampi(int(p.at) + [-2, -1, -1, 0, 1, 1, 2][r.randi() % 7], 2, 10)
				var k := int(p.at)
				out.append([_swing(at) * beat + r.randf() * 0.012, MOODS[p.mood].tune, int(p.key) + int(scale[k % 5]) + 12 * (k / 5) - (12 if int(p.key) > 0 else 0), r.randf_range(0.13, 0.22)])
			at += [0.5, 1.0, 1.0, 1.5, 2.0][r.randi() % 5]
	return out

## The second half of a beat comes a little late.
static func _swing(at: float) -> float:
	return at + 0.09 if fmod(at, 1.0) > 0.4 else at
