## VOLTBEAT — pure judgment math, isolated so it's unit-testable without
## spinning up the play scene.
class_name JudgmentHelper

const WINDOW_PERFECT: float = 0.05  # ±50ms
const WINDOW_GREAT: float = 0.10    # ±100ms
const WINDOW_GOOD: float = 0.15     # ±150ms


## Returns the Game.JUDGMENT_* string for a time error in seconds.
## `time_error` = |player_press_time - note_target_time|.
static func classify(time_error: float) -> String:
	var err: float = absf(time_error)
	if err <= WINDOW_PERFECT:
		return Game.JUDGMENT_PERFECT
	if err <= WINDOW_GREAT:
		return Game.JUDGMENT_GREAT
	if err <= WINDOW_GOOD:
		return Game.JUDGMENT_GOOD
	return Game.JUDGMENT_MISS
