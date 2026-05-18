## VOLTBEAT — global game state autoload.
##
## Owns per-run score / judgment counts and persists best score per song.
extends Node

const VIEWPORT_W: int = 384
const VIEWPORT_H: int = 216

# ---------------------------------------------------------------------------
# Scoring
# ---------------------------------------------------------------------------

const SCORE_PERFECT: int = 1000
const SCORE_GREAT: int = 600
const SCORE_GOOD: int = 200
const SCORE_MISS: int = 0

const JUDGMENT_PERFECT: String = "perfect"
const JUDGMENT_GREAT: String = "great"
const JUDGMENT_GOOD: String = "good"
const JUDGMENT_MISS: String = "miss"

# Accuracy thresholds for letter grade.
const GRADE_S_THRESHOLD: float = 0.95
const GRADE_A_THRESHOLD: float = 0.85
const GRADE_B_THRESHOLD: float = 0.70
const GRADE_C_THRESHOLD: float = 0.50

# Weights for accuracy: perfect = 1.0, great = 0.6, good = 0.3, miss = 0.
const ACCURACY_PERFECT: float = 1.0
const ACCURACY_GREAT: float = 0.6
const ACCURACY_GOOD: float = 0.3

# ---------------------------------------------------------------------------
# Save
# ---------------------------------------------------------------------------

const SAVE_PATH: String = "user://voltbeat_save.cfg"

# ---------------------------------------------------------------------------
# Public state
# ---------------------------------------------------------------------------

## True only inside GUT runs. Time-dependent systems (audio, transitions)
## must short-circuit when this is set.
var test_mode: bool = false

## Last logical route requested while test_mode is true. Lets tests verify
## navigation intent without actually changing scenes.
var _last_goto_target: String = ""

## Active song key (matches Music._tracks). v0.2 setlist: boot, standby, spike.
var current_song_id: String = "boot"

## Cumulative score for the current run.
var score: int = 0

## Current combo (resets on miss).
var combo: int = 0

## Highest combo reached during the current run.
var max_combo: int = 0

var perfect_count: int = 0
var great_count: int = 0
var good_count: int = 0
var miss_count: int = 0

## Best score per song key.
var best_scores: Dictionary[String, int] = {}

## Best letter grade per song key.
var best_grades: Dictionary[String, String] = {}

# ---------------------------------------------------------------------------
# Scene routing
# ---------------------------------------------------------------------------

const LEVEL_PATHS: Dictionary[String, String] = {
	"title":       "res://scenes/title.tscn",
	"song_select": "res://scenes/song_select.tscn",
	"play":        "res://scenes/play.tscn",
	"results":     "res://scenes/results.tscn",
}


## Wipes per-run counters. Stages call this on entry.
func reset_run() -> void:
	score = 0
	combo = 0
	max_combo = 0
	perfect_count = 0
	great_count = 0
	good_count = 0
	miss_count = 0


## Records a judgment and updates score / combo / counters.
func add_judgment(judgment: String) -> void:
	match judgment:
		JUDGMENT_PERFECT:
			score += SCORE_PERFECT
			perfect_count += 1
			combo += 1
		JUDGMENT_GREAT:
			score += SCORE_GREAT
			great_count += 1
			combo += 1
		JUDGMENT_GOOD:
			score += SCORE_GOOD
			good_count += 1
			combo += 1
		JUDGMENT_MISS:
			miss_count += 1
			combo = 0
		_:
			return
	if combo > max_combo:
		max_combo = combo


## Computes accuracy ratio for the current run against `total_notes`.
func compute_accuracy(total_notes: int) -> float:
	if total_notes <= 0:
		return 0.0
	var weighted: float = (
		float(perfect_count) * ACCURACY_PERFECT
		+ float(great_count) * ACCURACY_GREAT
		+ float(good_count) * ACCURACY_GOOD
	)
	return weighted / float(total_notes)


## Returns the letter grade ("S" / "A" / "B" / "C" / "D") for accuracy.
func compute_grade(total_notes: int) -> String:
	var acc: float = compute_accuracy(total_notes)
	if acc >= GRADE_S_THRESHOLD:
		return "S"
	if acc >= GRADE_A_THRESHOLD:
		return "A"
	if acc >= GRADE_B_THRESHOLD:
		return "B"
	if acc >= GRADE_C_THRESHOLD:
		return "C"
	return "D"


## Records the run as a best-clear if it beats the previous best score.
## Returns true on a new-best so the results screen can flag it.
func register_clear(song_id: String, total_notes: int) -> bool:
	var prev_best: int = int(best_scores.get(song_id, 0))
	var is_new_best: bool = score > prev_best
	if is_new_best:
		best_scores[song_id] = score
		best_grades[song_id] = compute_grade(total_notes)
		save_to_file()
	return is_new_best


## Resolves a logical key to a scene path and triggers a deferred change.
## In test_mode it just stashes the target so unit tests can assert on it.
func goto_level(key: String) -> void:
	if not LEVEL_PATHS.has(key):
		push_warning("goto_level: unknown key '%s'" % key)
		return
	if test_mode:
		_last_goto_target = key
		return
	get_tree().change_scene_to_file(LEVEL_PATHS[key])


## Writes best_scores / best_grades to disk. No-op in test_mode.
func save_to_file() -> void:
	if test_mode:
		return
	var cfg: ConfigFile = ConfigFile.new()
	var scores: Dictionary = {}
	for key in best_scores.keys():
		scores[key] = best_scores[key]
	cfg.set_value("game", "best_scores", scores)
	var grades: Dictionary = {}
	for key in best_grades.keys():
		grades[key] = best_grades[key]
	cfg.set_value("game", "best_grades", grades)
	cfg.save(SAVE_PATH)


## Reads best_scores / best_grades from disk. No-op in test_mode.
## Called by the title screen on entry.
func load_from_file() -> void:
	if test_mode:
		return
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	var loaded_scores: Dictionary = cfg.get_value("game", "best_scores", {})
	best_scores.clear()
	for key in loaded_scores.keys():
		best_scores[String(key)] = int(loaded_scores[key])
	var loaded_grades: Dictionary = cfg.get_value("game", "best_grades", {})
	best_grades.clear()
	for key in loaded_grades.keys():
		best_grades[String(key)] = String(loaded_grades[key])
