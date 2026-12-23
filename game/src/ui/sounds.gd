class_name Sounds
extends Node
## Three short tones, made in code: done, not possible, and news.

var _tones := {}
var _player := AudioStreamPlayer.new()

func _ready() -> void:
	_player.volume_db = -16.0
	add_child(_player)
	_tones = {"good": _tone([523.0, 784.0]), "bad": _tone([233.0, 196.0]), "news": _tone([659.0])}

func _tone(notes: Array) -> AudioStreamWAV:
	var rate := 22050
	var data := PackedByteArray()
	for n in notes:
		var length := int(rate * 0.11)
		for i in length:
			var fade: float = pow(1.0 - float(i) / length, 2.0) * minf(1.0, i / 60.0)
			data.resize(data.size() + 2)
			data.encode_s16(data.size() - 2, int(sin(TAU * n * i / rate) * fade * 22000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = rate
	s.data = data
	return s

func play(kind: String) -> void:
	if Game.settings.sounds and DisplayServer.get_name() != "headless":
		_player.stream = _tones[kind]
		_player.play()
