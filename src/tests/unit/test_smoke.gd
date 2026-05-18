## VOLTBEAT v0.1 — smoke test. Ensures autoloads + chart data are sane.
extends GutTest


func test_game_autoload_exists() -> void:
	assert_not_null(Game)
	assert_true(Game.has_method("add_judgment"))


func test_music_autoload_has_demo_track() -> void:
	assert_true(Music.get_track_loop_duration("demo") > 0.0,
		"demo loop must have a non-zero duration after Music._ready")


func test_chart_data_has_at_least_60_notes() -> void:
	assert_gte(ChartData.DEMO_CHART.size(), 60,
		"v0.1 demo chart should have 60+ notes to feel like a song")


func test_chart_lanes_are_in_range() -> void:
	for entry in ChartData.DEMO_CHART:
		var lane: int = int(entry[1])
		assert_between(lane, 0, 3,
			"every note's lane must be 0..3 (D / F / J / K)")


func test_chart_times_are_monotonic() -> void:
	var prev: float = -1.0
	for entry in ChartData.DEMO_CHART:
		var t: float = float(entry[0])
		assert_true(t >= prev,
			"chart notes must be in non-decreasing time order; got %f after %f" % [t, prev])
		prev = t
