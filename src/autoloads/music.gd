## VOLTBEAT — procedurally synthesized BGM autoload.
##
## Each track is a square-wave melody rendered to an AudioStreamWAV with
## LOOP_FORWARD set. play.gd reads `get_playback_position()` to align note
## judgments with the actual audio playhead.
extends Node

const _SAMPLE_RATE: int = 22050
const _VOLUME_DB: float = -16.0

var volume_scale: float = 1.0

# Note frequencies (Hz). A natural minor + the few accidentals we need.
const REST: float = 0.0
const A3: float = 220.0
const C4: float = 261.63
const D4: float = 293.66
const E4: float = 329.63
const F4: float = 349.23
const G4: float = 392.0
const A4: float = 440.0
const B4: float = 493.88
const C5: float = 523.25
const D5: float = 587.33
const E5: float = 659.25
const A2: float = 110.0
const E3: float = 164.81
const G3: float = 196.0

# DEMO song: BPM 120 → 1 eighth-note = 0.25s. 4/4. Total melody pattern
# is 80 8th-notes per loop = 20 seconds of melody. The chart spans 80s,
# so the loop repeats four times. Square-wave Mega Man-ish vibe.
const DEMO_NOTES: Array[float] = [
	A3, A3, C4, E4, A3, G4, E4, C4,
	A3, A3, D4, F4, A3, G4, F4, D4,
	A3, A3, E4, G4, A3, B4, G4, E4,
	A3, A3, D4, F4, A3, E4, D4, C4,
	A3, REST, C4, REST, E4, REST, A4, REST,
	A4, G4, E4, G4, A4, E4, D4, C4,
	A3, A3, E4, A4, A3, G4, E4, C4,
	C4, D4, E4, F4, G4, F4, E4, D4,
	A3, A3, C4, E4, A3, G4, E4, C4,
	A3, A3, D4, F4, A3, G4, F4, D4,
]
const DEMO_NOTE_DURATION: float = 0.25
const DEMO_AMPLITUDE: float = 0.18

# Title screen ambient. Slower arpeggio.
const TITLE_NOTES: Array[float] = [
	A3, C4, E4, G4, A4, G4, E4, C4,
	A3, C4, F4, A4, C5, A4, F4, C4,
]
const TITLE_NOTE_DURATION: float = 0.40
const TITLE_AMPLITUDE: float = 0.12

# Results screen — short triumphant phrase.
const RESULTS_NOTES: Array[float] = [
	C4, E4, G4, C5, G4, C5, E5, REST,
]
const RESULTS_NOTE_DURATION: float = 0.30
const RESULTS_AMPLITUDE: float = 0.18

var _tracks: Dictionary[String, AudioStreamWAV] = {}
var _track_durations: Dictionary[String, float] = {}
var _player: AudioStreamPlayer


func _ready() -> void:
	_player = AudioStreamPlayer.new()
	_player.volume_db = _VOLUME_DB
	add_child(_player)
	_register("title", TITLE_NOTES, TITLE_NOTE_DURATION, TITLE_AMPLITUDE, true)
	_register("demo", DEMO_NOTES, DEMO_NOTE_DURATION, DEMO_AMPLITUDE, true)
	_register("results", RESULTS_NOTES, RESULTS_NOTE_DURATION, RESULTS_AMPLITUDE, true)


## Plays the named track. Re-entering the same track is a no-op so scene
## reloads don't restart the song mid-beat.
func play(track_name: String) -> void:
	if Game.test_mode:
		return
	var stream: AudioStreamWAV = _tracks.get(track_name)
	if stream == null:
		push_warning("Music.play: unknown track '%s'" % track_name)
		return
	_apply_volume()
	if _player.stream == stream and _player.playing:
		return
	_player.stop()
	_player.stream = stream
	_player.play()


func stop() -> void:
	if _player != null:
		_player.stop()


## Returns the current playback head in seconds, used by play.gd to align
## note timings with the music.
func get_playback_position() -> float:
	if _player == null or not _player.playing:
		return 0.0
	return _player.get_playback_position()


## Length of one loop of the named track in seconds.
func get_track_loop_duration(track_name: String) -> float:
	return float(_track_durations.get(track_name, 0.0))


func apply_volume() -> void:
	_apply_volume()


func _apply_volume() -> void:
	if _player == null:
		return
	if volume_scale <= 0.001:
		_player.volume_db = -80.0
	else:
		_player.volume_db = _VOLUME_DB + linear_to_db(volume_scale)


func _register(
	track_name: String, notes: Array, note_duration: float,
	amplitude: float, looped: bool
) -> void:
	var stream: AudioStreamWAV = _synth_loop(notes, note_duration, amplitude, looped)
	_tracks[track_name] = stream
	_track_durations[track_name] = note_duration * float(notes.size())


func _synth_loop(
	notes: Array, note_duration: float, amplitude: float, looped: bool
) -> AudioStreamWAV:
	var note_samples: int = int(note_duration * float(_SAMPLE_RATE))
	var total_samples: int = note_samples * notes.size()
	var data: PackedByteArray = PackedByteArray()
	data.resize(total_samples * 2)
	var fade_samples: int = maxi(1, _SAMPLE_RATE / 80)
	var phase: float = 0.0
	for n in notes.size():
		var freq: float = float(notes[n])
		var note_offset: int = n * note_samples
		for i in note_samples:
			if freq <= 0.0:
				_write_sample(data, note_offset + i, 0.0)
				continue
			phase += TAU * freq / float(_SAMPLE_RATE)
			var sample: float = (1.0 if sin(phase) > 0.0 else -1.0) * amplitude
			var env: float = 1.0
			if i < fade_samples:
				env = float(i) / float(fade_samples)
			elif note_samples - i < fade_samples:
				env = float(note_samples - i) / float(fade_samples)
			sample *= env
			_write_sample(data, note_offset + i, sample)
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = _SAMPLE_RATE
	wav.data = data
	if looped:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = total_samples
	return wav


func _write_sample(data: PackedByteArray, i: int, sample: float) -> void:
	var amp: int = int(clampf(sample * 32767.0, -32768.0, 32767.0))
	data[i * 2]     = amp & 0xFF
	data[i * 2 + 1] = (amp >> 8) & 0xFF
