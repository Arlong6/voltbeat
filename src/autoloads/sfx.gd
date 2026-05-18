## VOLTBEAT — sound effects autoload.
##
## Procedurally synthesized square-wave SFX. test_mode short-circuits play()
## so GUT runs stay silent.
extends Node

const _SAMPLE_RATE: int = 22050

var _sounds: Dictionary[String, AudioStreamWAV] = {}
var volume_scale: float = 1.0


func _ready() -> void:
	_sounds["hit_perfect"] = _synth_tone(880.0, 1320.0, 0.06, 0.16)
	_sounds["hit_great"]   = _synth_tone(660.0,  880.0, 0.06, 0.14)
	_sounds["hit_good"]    = _synth_tone(440.0,  440.0, 0.06, 0.12)
	_sounds["miss"]        = _synth_tone(120.0,   90.0, 0.10, 0.22)
	_sounds["menu_move"]   = _synth_tone(440.0,  440.0, 0.03, 0.10)
	_sounds["menu_confirm"] = _synth_tone(660.0, 990.0, 0.10, 0.20)


## Plays a named sound. No-op in test_mode or for unknown names.
func play(sound_name: String) -> void:
	if Game.test_mode:
		return
	var stream: AudioStreamWAV = _sounds.get(sound_name)
	if stream == null:
		push_warning("Sfx.play: unknown sound '%s'" % sound_name)
		return
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = -80.0 if volume_scale <= 0.001 else linear_to_db(volume_scale)
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


# Square wave with linear frequency sweep + attack/decay envelope.
func _synth_tone(
	start_freq: float, end_freq: float, duration: float, amplitude: float
) -> AudioStreamWAV:
	var num_samples: int = int(duration * float(_SAMPLE_RATE))
	var data: PackedByteArray = PackedByteArray()
	data.resize(num_samples * 2)
	var fade_samples: int = maxi(1, _SAMPLE_RATE / 80)
	var phase: float = 0.0
	for i in num_samples:
		var t: float = float(i) / float(_SAMPLE_RATE)
		var freq: float = lerpf(start_freq, end_freq, t / duration)
		phase += TAU * freq / float(_SAMPLE_RATE)
		var sample: float = (1.0 if sin(phase) > 0.0 else -1.0) * amplitude
		sample *= _envelope(i, num_samples, fade_samples)
		_write_sample(data, i, sample)
	return _build_wav(data)


func _envelope(i: int, total: int, fade: int) -> float:
	if i < fade:
		return float(i) / float(fade)
	if total - i < fade:
		return float(total - i) / float(fade)
	return 1.0


func _write_sample(data: PackedByteArray, i: int, sample: float) -> void:
	var amp: int = int(clampf(sample * 32767.0, -32768.0, 32767.0))
	data[i * 2]     = amp & 0xFF
	data[i * 2 + 1] = (amp >> 8) & 0xFF


func _build_wav(data: PackedByteArray) -> AudioStreamWAV:
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = _SAMPLE_RATE
	wav.data = data
	return wav
