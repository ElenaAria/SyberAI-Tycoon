class_name Sounds
extends Node
## Short tones for what the player does, the music, and what is heard around.

var music := Music.new()
var around := Ambience.new()
var _tones := {}
var _player := AudioStreamPlayer.new()

func _ready() -> void:
	_player.volume_db = -16.0
	add_child(_player)
	_tones = {"good": Synth.wav(Synth.tones([523.0, 784.0])), "bad": Synth.wav(Synth.tones([233.0, 196.0])), "news": Synth.wav(Synth.tones([659.0]))}
	add_child(music)
	add_child(around)

func play(kind: String) -> void:
	if Game.settings.sounds and DisplayServer.get_name() != "headless":
		_player.stream = _tones[kind]
		_player.play()

## The character of the models says something: a melody of syllables, not words.
func speak(pitch: float, temper: String, long := 16) -> void:
	if Game.settings.sounds and DisplayServer.get_name() != "headless":
		_player.stream = Synth.wav(Synth.voice(pitch, temper, long))
		_player.play()

## The earth itself.
func rumble() -> void:
	if Game.settings.sounds and DisplayServer.get_name() != "headless":
		_player.stream = Synth.wav(Synth.quake())
		_player.play()

## The music follows what happens in the company.
func follow() -> void:
	if not Game.running():
		music.turn("calm")
	elif Game.w.fin.cash < 0.0 or not Game.w.get("crisis", {}).get("open", {}).is_empty():
		music.turn("worry")
	elif Game.speed == 0:
		music.turn("calm")
	else:
		music.turn("night" if Energy.season(Game.w.co.region, int(Game.w.day)) == "winter" else "work")
