## VOLTBEAT v0.1 — Game autoload state + grading tests.
extends GutTest


func before_each() -> void:
	Game.test_mode = true
	Game.reset_run()
	Game.best_scores.clear()
	Game.best_grades.clear()
	Game._last_goto_target = ""


func after_each() -> void:
	Game.test_mode = false


func test_reset_run_zeroes_all_counters() -> void:
	Game.score = 9999
	Game.combo = 12
	Game.max_combo = 30
	Game.perfect_count = 5
	Game.great_count = 2
	Game.good_count = 1
	Game.miss_count = 3
	Game.reset_run()
	assert_eq(Game.score, 0)
	assert_eq(Game.combo, 0)
	assert_eq(Game.max_combo, 0)
	assert_eq(Game.perfect_count, 0)
	assert_eq(Game.miss_count, 0)


func test_add_judgment_perfect_increments_score_and_combo() -> void:
	Game.add_judgment(Game.JUDGMENT_PERFECT)
	assert_eq(Game.score, Game.SCORE_PERFECT)
	assert_eq(Game.combo, 1)
	assert_eq(Game.perfect_count, 1)


func test_miss_resets_combo_but_keeps_max_combo() -> void:
	Game.add_judgment(Game.JUDGMENT_PERFECT)
	Game.add_judgment(Game.JUDGMENT_GREAT)
	Game.add_judgment(Game.JUDGMENT_PERFECT)
	assert_eq(Game.combo, 3)
	assert_eq(Game.max_combo, 3)
	Game.add_judgment(Game.JUDGMENT_MISS)
	assert_eq(Game.combo, 0, "miss should reset combo to zero")
	assert_eq(Game.max_combo, 3, "max_combo should persist across misses")
	assert_eq(Game.miss_count, 1)


func test_compute_grade_S_when_accuracy_above_95_percent() -> void:
	for i in 19:
		Game.add_judgment(Game.JUDGMENT_PERFECT)
	Game.add_judgment(Game.JUDGMENT_GREAT)
	# 19 perfect + 1 great over 20 notes:
	# (19*1.0 + 1*0.6) / 20 = 19.6/20 = 0.98 >= 0.95
	assert_eq(Game.compute_grade(20), "S")


func test_compute_grade_D_when_accuracy_below_50_percent() -> void:
	Game.add_judgment(Game.JUDGMENT_PERFECT)
	for i in 9:
		Game.add_judgment(Game.JUDGMENT_MISS)
	# 1 perfect over 10 notes: 1.0 / 10 = 0.10 → D
	assert_eq(Game.compute_grade(10), "D")


func test_register_clear_updates_best_when_higher() -> void:
	Game.add_judgment(Game.JUDGMENT_PERFECT)
	Game.add_judgment(Game.JUDGMENT_PERFECT)
	var is_new: bool = Game.register_clear("boot", 2)
	assert_true(is_new, "first clear should be a new best")
	assert_eq(int(Game.best_scores["boot"]), 2 * Game.SCORE_PERFECT)


func test_register_clear_does_not_overwrite_when_lower() -> void:
	Game.best_scores["boot"] = 5000
	Game.add_judgment(Game.JUDGMENT_GOOD)  # score 200
	var is_new: bool = Game.register_clear("boot", 1)
	assert_false(is_new, "lower score should not flag new best")
	assert_eq(int(Game.best_scores["boot"]), 5000,
		"best score must not regress")


func test_register_clear_isolates_per_song() -> void:
	# Set a high best on boot.
	Game.add_judgment(Game.JUDGMENT_PERFECT)
	Game.register_clear("boot", 1)
	assert_eq(int(Game.best_scores["boot"]), Game.SCORE_PERFECT)
	# Now clear spike with a worse run — boot must stay untouched.
	Game.reset_run()
	Game.add_judgment(Game.JUDGMENT_MISS)
	Game.register_clear("spike", 1)
	assert_eq(int(Game.best_scores["boot"]), Game.SCORE_PERFECT,
		"recording 'spike' must not affect 'boot' best score")


func test_goto_level_in_test_mode_records_target() -> void:
	Game.goto_level("play")
	assert_eq(Game._last_goto_target, "play")


func test_goto_level_song_select_is_registered() -> void:
	Game.goto_level("song_select")
	assert_eq(Game._last_goto_target, "song_select",
		"song_select must be a known route in LEVEL_PATHS")
