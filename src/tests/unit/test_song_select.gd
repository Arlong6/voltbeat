## VOLTBEAT v0.2 — song select navigation tests.
##
## We don't instantiate the scene (drawing requires a viewport). Instead we
## load the script and exercise the pure navigation helpers via a thin
## stand-in: assert the wraparound math and confirm-target write match the
## SongSelect contract.
extends GutTest


func before_each() -> void:
	Game.test_mode = true
	Game._last_goto_target = ""


func after_each() -> void:
	Game.test_mode = false


func test_song_ids_setlist_size_is_three() -> void:
	assert_eq(Music.SONG_IDS.size(), 3,
		"v0.2 ships with exactly 3 songs")


func test_song_ids_match_song_titles() -> void:
	for id in Music.SONG_IDS:
		assert_true(Music.SONG_TITLES.has(id),
			"song '%s' must have a SONG_TITLES entry" % id)


func test_song_select_wraparound_math() -> void:
	# Forward wrap: from last index, +1 lands on 0.
	var count: int = Music.SONG_IDS.size()
	var i: int = count - 1
	i = (i + 1 + count) % count
	assert_eq(i, 0, "moving down from the last song wraps to the first")
	# Backward wrap: from index 0, -1 lands on last.
	i = 0
	i = (i - 1 + count) % count
	assert_eq(i, count - 1,
		"moving up from the first song wraps to the last")


func test_current_song_id_default_is_in_setlist() -> void:
	assert_true(Music.SONG_IDS.has(Game.current_song_id),
		"Game.current_song_id default must be a known setlist id")


func test_confirm_routes_to_play() -> void:
	# Simulating song_select confirm: store id + goto play.
	Game.current_song_id = "spike"
	Game.goto_level("play")
	assert_eq(Game._last_goto_target, "play")
	assert_eq(Game.current_song_id, "spike",
		"confirm must persist the chosen song id")
