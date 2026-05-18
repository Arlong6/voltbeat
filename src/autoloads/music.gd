## VOLTBEAT — procedurally synthesized BGM autoload.
##
## Each track is a square-wave melody rendered to an AudioStreamWAV with
## LOOP_FORWARD set. play.gd reads `get_playback_position()` to align note
## judgments with the actual audio playhead.
extends Node

const _SAMPLE_RATE: int = 22050
const _VOLUME_DB: float = -16.0

var volume_scale: float = 1.0

# Note frequencies (Hz). Natural minor + the accidentals each song needs.
const REST: float = 0.0
const A2: float = 110.0
const C3: float = 130.81
const D3: float = 146.83
const E3: float = 164.81
const F3: float = 174.61
const G3: float = 196.0
const A3: float = 220.0
const B3: float = 246.94
const C4: float = 261.63
const CS4: float = 277.18
const D4: float = 293.66
const E4: float = 329.63
const F4: float = 349.23
const FS4: float = 369.99   # F#4 — Ode to Joy (D major)
const G4: float = 392.0
const A4: float = 440.0
const B4: float = 493.88
const C5: float = 523.25
const CS5: float = 554.37
const D5: float = 587.33
const E5: float = 659.25
const F5: float = 698.46
const FS5: float = 739.99
const G5: float = 783.99
const A5: float = 880.0

# ---------------------------------------------------------------------------
# Original VOLTBEAT setlist — v0.2
# ---------------------------------------------------------------------------
#
# Each song id maps to:
#   notes: Array[float]    square-wave frequencies, one per 8th-note slot
#   duration: float        seconds per 8th-note slot (= 30 / BPM)
#   amplitude: float       peak square amplitude (0.0-1.0)
#   bpm: int               display value (also derives duration)
#   title: String          UI display name
#
# BOOT SEQUENCE — 130 BPM, A minor, upbeat ascending arpeggios.
# STANDBY MODE — 95 BPM, A minor, chill sparse melody with rests.
# VOLTAGE SPIKE — 165 BPM, E phrygian, aggressive boss-vibe runs.

# Each song is composed as 6 × 32-note sections (A B A' C D A'') so the loop
# only fires once per chart play. At ~0.18-0.32s per 8th-note that gives
# 35-60s of unique melody — longer than any chart.

# TWINKLE TWINKLE LITTLE STAR — traditional, public domain.
# C major. Universally recognized nursery melody:
# "Twin-kle Twin-kle Lit-tle Star, How I won-der what you are..."
# Each lyric note = 1 quarter = 2 8th-slots. 6 lyric-lines × 16 8ths = 96
# notes per full song; play it twice for 192 notes (2nd pass octave up).
const BOOT_NOTES: Array[float] = [
	# Statement 1 — middle octave (the song as everyone knows it)
	# "Twin-kle Twin-kle Lit-tle Star"
	C4, C4, G4, G4, A4, A4, G4, REST,
	# "How I won-der what you are"
	F4, F4, E4, E4, D4, D4, C4, REST,
	# "Up a-bove the world so high"
	G4, G4, F4, F4, E4, E4, D4, REST,
	# "Like a dia-mond in the sky"
	G4, G4, F4, F4, E4, E4, D4, REST,
	# "Twin-kle Twin-kle Lit-tle Star"
	C4, C4, G4, G4, A4, A4, G4, REST,
	# "How I won-der what you are"
	F4, F4, E4, E4, D4, D4, C4, REST,
	# Statement 2 — octave up (sparkly)
	C5, C5, G5, G5, A5, A5, G5, REST,
	F5, F5, E5, E5, D5, D5, C5, REST,
	G5, G5, F5, F5, E5, E5, D5, REST,
	G5, G5, F5, F5, E5, E5, D5, REST,
	C5, C5, G5, G5, A5, A5, G5, REST,
	F5, F5, E5, E5, D5, D5, C5, REST,
]
const BOOT_DURATION: float = 0.2308   # 130 BPM 8th-note (60 / 130 / 2)
const BOOT_AMPLITUDE: float = 0.18

# 兩隻老虎 / FRÈRE JACQUES — traditional, public domain.
# Same melody both Asian ("兩隻老虎") and European ("Frère Jacques"). C major.
# 8 bars × 8 8ths = 64 notes per round. Three rounds = 192 notes for variation:
# middle / octave-up / middle-with-bass.
const STANDBY_NOTES: Array[float] = [
	# ROUND 1 — middle octave (the song as everyone knows it)
	# "兩隻老虎 兩隻老虎"  (C D E C × 2)
	C4, C4, D4, D4, E4, E4, C4, C4,
	C4, C4, D4, D4, E4, E4, C4, C4,
	# "跑得快 跑得快"  (E F G_)
	E4, E4, F4, F4, G4, G4, G4, G4,
	E4, E4, F4, F4, G4, G4, G4, G4,
	# "一隻沒有眼睛 一隻沒有尾巴"  (G A G F E C — fast)
	G4, A4, G4, F4, E4, E4, C4, C4,
	G4, A4, G4, F4, E4, E4, C4, C4,
	# "真奇怪 真奇怪"  (C G C_)
	C4, C4, G3, G3, C4, C4, C4, C4,
	C4, C4, G3, G3, C4, C4, C4, C4,
	# ROUND 2 — octave up (chiming)
	C5, C5, D5, D5, E5, E5, C5, C5,
	C5, C5, D5, D5, E5, E5, C5, C5,
	E5, E5, F5, F5, G5, G5, G5, G5,
	E5, E5, F5, F5, G5, G5, G5, G5,
	G5, A5, G5, F5, E5, E5, C5, C5,
	G5, A5, G5, F5, E5, E5, C5, C5,
	C5, C5, G4, G4, C5, C5, C5, C5,
	C5, C5, G4, G4, C5, C5, C5, C5,
	# ROUND 3 — middle with low-C bass alternation
	C4, C3, D4, C3, E4, C3, C4, C3,
	C4, C3, D4, C3, E4, C3, C4, C3,
	E4, C3, F4, C3, G4, G4, G4, C3,
	E4, C3, F4, C3, G4, G4, G4, C3,
	G4, A4, G4, F4, E4, C3, C4, C3,
	G4, A4, G4, F4, E4, C3, C4, C3,
	C4, C3, G3, C3, C4, C3, C4, C3,
	C4, C3, G3, C3, C4, C3, C4, C3,
]
const STANDBY_DURATION: float = 0.3158  # 95 BPM 8th-note
const STANDBY_AMPLITUDE: float = 0.14

# ODE TO JOY — Beethoven Symphony No. 9, 4th movement (1824). Public domain.
# D major. The "Freude schöner Götterfunken" theme — universally recognized.
# 8 bars × 8 8ths = 64 notes per theme statement. Three statements: middle /
# octave up / middle with D-pedal bass. 192 notes total.
const SPIKE_NOTES: Array[float] = [
	# STATEMENT 1 — middle octave (the theme as everyone knows it)
	# "Freu-de schö-ner Göt-ter-fun-ken"   (F# F# G A | A G F# E)
	FS4, FS4, FS4, FS4, G4, G4, A4, A4,
	A4, A4, G4, G4, FS4, FS4, E4, E4,
	# "Toch-ter aus E-ly-si-um"            (D D E F# | F# E E _)
	D4, D4, D4, D4, E4, E4, FS4, FS4,
	FS4, FS4, E4, E4, E4, E4, REST, REST,
	# "Wir be-tre-ten feu-er-trun-ken"     (F# F# G A | A G F# E)
	FS4, FS4, FS4, FS4, G4, G4, A4, A4,
	A4, A4, G4, G4, FS4, FS4, E4, E4,
	# "Himm-li-sche, dein Hei-lig-tum"     (D D E F# | E D D _)
	D4, D4, D4, D4, E4, E4, FS4, FS4,
	E4, E4, D4, D4, D4, D4, REST, REST,
	# STATEMENT 2 — octave up (triumphant)
	FS5, FS5, FS5, FS5, G5, G5, A5, A5,
	A5, A5, G5, G5, FS5, FS5, E5, E5,
	D5, D5, D5, D5, E5, E5, FS5, FS5,
	FS5, FS5, E5, E5, E5, E5, REST, REST,
	FS5, FS5, FS5, FS5, G5, G5, A5, A5,
	A5, A5, G5, G5, FS5, FS5, E5, E5,
	D5, D5, D5, D5, E5, E5, FS5, FS5,
	E5, E5, D5, D5, D5, D5, REST, REST,
	# STATEMENT 3 — middle melody + D-pedal bass (full grandeur)
	D3, FS4, D3, FS4, D3, G4, D3, A4,
	D3, A4, D3, G4, D3, FS4, D3, E4,
	D3, D4, D3, D4, D3, E4, D3, FS4,
	D3, FS4, D3, E4, D3, E4, D3, REST,
	D3, FS4, D3, FS4, D3, G4, D3, A4,
	D3, A4, D3, G4, D3, FS4, D3, E4,
	D3, D4, D3, D4, D3, E4, D3, FS4,
	D3, E4, D3, D4, D3, D4, D3, REST,
]
const SPIKE_DURATION: float = 0.1818   # 165 BPM 8th-note
const SPIKE_AMPLITUDE: float = 0.20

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

# Song metadata for UI / song select.
const SONG_IDS: Array[String] = ["boot", "standby", "spike"]
const SONG_TITLES: Dictionary[String, String] = {
	"boot":    "TWINKLE STAR",
	"standby": "兩隻老虎",
	"spike":   "ODE TO JOY",
}
const SONG_BPMS: Dictionary[String, int] = {
	"boot":    130,
	"standby":  95,
	"spike":   165,
}
const SONG_DIFFICULTIES: Dictionary[String, String] = {
	"boot":    "EASY",
	"standby": "MEDIUM",
	"spike":   "HARD",
}

var _tracks: Dictionary[String, AudioStreamWAV] = {}
var _track_durations: Dictionary[String, float] = {}
var _player: AudioStreamPlayer


func _ready() -> void:
	_player = AudioStreamPlayer.new()
	_player.volume_db = _VOLUME_DB
	add_child(_player)
	_register("title", TITLE_NOTES, TITLE_NOTE_DURATION, TITLE_AMPLITUDE, true)
	_register("results", RESULTS_NOTES, RESULTS_NOTE_DURATION, RESULTS_AMPLITUDE, true)
	_register("boot",    BOOT_NOTES,    BOOT_DURATION,    BOOT_AMPLITUDE,    true)
	_register("standby", STANDBY_NOTES, STANDBY_DURATION, STANDBY_AMPLITUDE, true)
	_register("spike",   SPIKE_NOTES,   SPIKE_DURATION,   SPIKE_AMPLITUDE,   true)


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


## Returns the raw 8th-note pitch array for the song. Used by ChartData to
## align chart hits with melody onsets.
func get_song_notes(song_id: String) -> Array:
	match song_id:
		"boot":    return BOOT_NOTES
		"standby": return STANDBY_NOTES
		"spike":   return SPIKE_NOTES
		_:         return BOOT_NOTES


## Seconds per 8th-note slot for the song.
func get_song_slot_duration(song_id: String) -> float:
	match song_id:
		"boot":    return BOOT_DURATION
		"standby": return STANDBY_DURATION
		"spike":   return SPIKE_DURATION
		_:         return BOOT_DURATION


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
