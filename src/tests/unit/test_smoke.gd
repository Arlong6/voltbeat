## VOLTBEAT v0.2 — smoke test. Ensures autoloads + chart data are sane.
extends GutTest


func test_game_autoload_exists() -> void:
	assert_not_null(Game)
	assert_true(Game.has_method("add_judgment"))


func test_music_autoload_has_all_setlist_tracks() -> void:
	for id in Music.SONG_IDS:
		assert_true(Music.get_track_loop_duration(id) > 0.0,
			"track '%s' must have a non-zero loop duration" % id)


func test_each_chart_has_at_least_60_notes() -> void:
	for id in Music.SONG_IDS:
		assert_gte(ChartData.get_chart(id).size(), 60,
			"chart '%s' should have 60+ notes" % id)


func test_each_chart_lanes_are_in_range() -> void:
	for id in Music.SONG_IDS:
		for entry in ChartData.get_chart(id):
			var lane: int = int(entry[1])
			assert_between(lane, 0, 3,
				"every note's lane in '%s' must be 0..3" % id)


func test_each_chart_times_are_monotonic() -> void:
	for id in Music.SONG_IDS:
		var prev: float = -1.0
		for entry in ChartData.get_chart(id):
			var t: float = float(entry[0])
			assert_true(t >= prev,
				"chart '%s' times must be non-decreasing; got %f after %f"
				% [id, t, prev])
			prev = t


func test_each_chart_last_note_within_song_duration() -> void:
	for id in Music.SONG_IDS:
		var chart: Array = ChartData.get_chart(id)
		var last_time: float = float(chart[-1][0])
		var duration: float = ChartData.duration(id)
		assert_true(last_time < duration,
			"chart '%s' last note %.2f must be < duration %.2f"
			% [id, last_time, duration])


func test_song_metadata_complete() -> void:
	for id in Music.SONG_IDS:
		assert_true(Music.SONG_TITLES.has(id),
			"song '%s' missing title" % id)
		assert_true(Music.SONG_BPMS.has(id),
			"song '%s' missing BPM" % id)
		assert_true(Music.SONG_DIFFICULTIES.has(id),
			"song '%s' missing difficulty" % id)
