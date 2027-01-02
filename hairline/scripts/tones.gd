class_name Tones
extends Node
## Every sound in the game, synthesised and cached. Shared by all scenes.

const MIX_RATE := 22050

var _voices: Array[AudioStreamPlayer] = []  ## Several, so notes ring over each other.
var _voice := 0
var _sounds := {}


func _ready() -> void:
	for i in 6:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		_voices.append(voice)


func play(frequency: float, decay: float, noise: float, volume := 0.0) -> void:
	# Quantised so near-identical hits share one cached sample.
	var key := Vector3(roundf(frequency / 10.0), roundf(decay), roundf(noise * 10.0))
	if not _sounds.has(key):
		_sounds[key] = _synthesise(frequency, decay, noise)
	var voice := _voices[_voice]
	_voice = (_voice + 1) % _voices.size()
	voice.stream = _sounds[key]
	voice.volume_db = volume
	voice.play()


func _synthesise(frequency: float, decay: float, noise: float) -> AudioStreamWAV:
	var count := int(MIX_RATE * clampf(5.0 / decay, 0.05, 1.2))
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var t := float(i) / MIX_RATE
		var tone := sin(TAU * frequency * t) + 0.35 * sin(TAU * frequency * 2.76 * t) * exp(-t * 12.0)
		var value := lerpf(tone, randf_range(-1.0, 1.0), noise) * exp(-t * decay) * 0.4
		data.encode_s16(i * 2, int(clampf(value, -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.data = data
	return stream
