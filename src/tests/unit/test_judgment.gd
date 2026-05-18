## VOLTBEAT v0.1 — JudgmentHelper window classification tests.
extends GutTest


func before_each() -> void:
	Game.test_mode = true


func after_each() -> void:
	Game.test_mode = false


func test_judgment_within_perfect_window_returns_perfect() -> void:
	assert_eq(JudgmentHelper.classify(0.0), Game.JUDGMENT_PERFECT)
	assert_eq(JudgmentHelper.classify(0.04), Game.JUDGMENT_PERFECT)
	assert_eq(JudgmentHelper.classify(-0.04), Game.JUDGMENT_PERFECT)


func test_judgment_just_outside_perfect_window_returns_great() -> void:
	assert_eq(JudgmentHelper.classify(0.08), Game.JUDGMENT_GREAT)


func test_judgment_within_good_window_returns_good() -> void:
	assert_eq(JudgmentHelper.classify(0.12), Game.JUDGMENT_GOOD)
	assert_eq(JudgmentHelper.classify(-0.14), Game.JUDGMENT_GOOD)


func test_judgment_outside_good_window_returns_miss() -> void:
	assert_eq(JudgmentHelper.classify(0.20), Game.JUDGMENT_MISS)
	assert_eq(JudgmentHelper.classify(-0.25), Game.JUDGMENT_MISS)
