## VOLTBEAT — chart definitions.
##
## v0.3: charts are derived directly from each song's melody. Every non-REST
## 8th-note slot becomes one chart hit, so the player taps exactly when they
## hear a melody note. Lane is chosen by pitch class so that pitch contour
## reads visually on the falling-note display.
##
## Each chart is built once on first request and cached.
class_name ChartData

# Slots of musical intro skipped before the chart starts (chart lead-in).
# ~2-3 seconds at typical BPM. Lets the player hear the iconic opening
# before tapping starts.
const SKIP_SLOTS: int = 16

# Display duration per song (used by tests + grade screen). Slightly longer
# than the chart's last-note time + END_FADE_PAD.
const SONG_DURATIONS: Dictionary[String, float] = {
	"boot":    24.0,
	"standby": 65.0,
	"spike":   38.0,
}

# Pitch class → lane mapping. Indexed by note class 0-11 (C C# D D# E F F#
# G G# A A# B). White-key heavy songs (Twinkle / Tigers / Ode) get lanes
# 0..3 spread across the diatonic positions.
const PITCH_CLASS_LANES: Array[int] = [
	0,  # C
	0,  # C#
	1,  # D
	1,  # D#
	2,  # E
	0,  # F
	0,  # F# (Ode to Joy uses F# as the tonic 3rd — keep close to C/D lane)
	1,  # G
	1,  # G#
	2,  # A
	2,  # A#
	3,  # B
]

static var _cache: Dictionary = {}


## Returns the chart array for the song. Built lazily from the melody.
static func get_chart(chart_id: String) -> Array:
	if _cache.has(chart_id):
		return _cache[chart_id]
	var built: Array = _build_chart_for(chart_id)
	_cache[chart_id] = built
	return built


## Total notes in the chart. Used for grade computation.
static func note_count(chart_id: String) -> int:
	return get_chart(chart_id).size()


## Active song duration in seconds. Used for the smoke test boundary.
static func duration(chart_id: String) -> float:
	return float(SONG_DURATIONS.get(chart_id, 30.0))


## Display BPM (delegates to Music's metadata).
static func bpm(chart_id: String) -> float:
	return float(Music.SONG_BPMS.get(chart_id, 120))


# ---------------------------------------------------------------------------
# Internal: build a chart from the song's melody slot array.
# ---------------------------------------------------------------------------

static func _build_chart_for(id: String) -> Array:
	var notes: Array = Music.get_song_notes(id)
	var slot_dur: float = Music.get_song_slot_duration(id)
	var result: Array = []
	for slot in range(SKIP_SLOTS, notes.size()):
		var pitch: float = float(notes[slot])
		if pitch <= 0.0:
			continue
		var lane: int = _lane_for_pitch(pitch)
		var time: float = float(slot) * slot_dur
		result.append([time, lane])
	return result


## Returns lane 0-3 for a given frequency. Same pitch class always maps to
## the same lane so the player can build muscle memory.
static func _lane_for_pitch(pitch: float) -> int:
	if pitch <= 0.0:
		return 0
	# Compute pitch class (0-11) from frequency. A4 (440) = pc 9.
	var semitones: float = 12.0 * log(pitch / 440.0) / log(2.0)
	var midi: int = int(round(semitones)) + 69
	var pc: int = ((midi % 12) + 12) % 12
	return PITCH_CLASS_LANES[pc]
