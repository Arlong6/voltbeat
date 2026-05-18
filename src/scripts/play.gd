## VOLTBEAT — main play scene. 4-key falling-note rhythm.
extends Node2D

const VIEWPORT_W: int = 384
const VIEWPORT_H: int = 216

# ---------------------------------------------------------------------------
# Layout
# ---------------------------------------------------------------------------

const LANE_COUNT: int = 4
const LANE_WIDTH: float = 48.0
const LANE_GAP: float = 2.0
const LANES_TOTAL_WIDTH: float = LANE_COUNT * LANE_WIDTH + (LANE_COUNT - 1) * LANE_GAP
const LANE_START_X: float = (float(VIEWPORT_W) - LANES_TOTAL_WIDTH) * 0.5
const LANE_TOP_Y: float = 16.0
const JUDGMENT_LINE_Y: float = 188.0
const NOTE_TRAVEL_TIME: float = 1.5
const NOTE_HEIGHT: float = 10.0

# ---------------------------------------------------------------------------
# Visual
# ---------------------------------------------------------------------------

const COLOR_BG: Color = Color("#0a0418")
const COLOR_LANE: Color = Color("#1a0c2e")
const COLOR_LANE_HIT: Color = Color("#2e1a52")
const COLOR_LANE_BORDER: Color = Color("#2a1640")
const COLOR_JUDGMENT_LINE: Color = Color("#c060ff")
const COLOR_KEY_LABEL: Color = Color("#a08cc8")
const COLOR_HUD_TEXT: Color = Color("#E0E0F0")
const COLOR_HUD_DIM: Color = Color("#807a98")
const COLOR_HUD_COMBO: Color = Color("#ffd24a")

const NOTE_COLORS: Array[Color] = [
	Color("#FF66AA"),  # lane 0 — D
	Color("#66AAFF"),  # lane 1 — F
	Color("#FFD24A"),  # lane 2 — J
	Color("#88FF88"),  # lane 3 — K
]

const COLOR_JUDGMENT_PERFECT: Color = Color("#FFD24A")
const COLOR_JUDGMENT_GREAT: Color = Color("#66FF99")
const COLOR_JUDGMENT_GOOD: Color = Color("#66AAFF")
const COLOR_JUDGMENT_MISS: Color = Color("#FF4488")

const LANE_KEYS: Array[String] = ["key_d", "key_f", "key_j", "key_k"]
const LANE_LABELS: Array[String] = ["D", "F", "J", "K"]

const HUD_FONT_SIZE: int = 11
const HUD_LABEL_FONT_SIZE: int = 8
const COMBO_FONT_SIZE: int = 16
const KEY_LABEL_FONT_SIZE: int = 10
const JUDGMENT_FONT_SIZE: int = 13

# ---------------------------------------------------------------------------
# Timing
# ---------------------------------------------------------------------------

const SONG_ID: String = "demo"
const LANE_FLASH_DURATION: float = 0.10
const JUDGMENT_FLASH_DURATION: float = 0.45
const END_FADE_PAD: float = 1.5

# ---------------------------------------------------------------------------
# Internal state
# ---------------------------------------------------------------------------

var _song_time: float = 0.0
var _notes: Array[Dictionary] = []  # {time, lane, consumed}
var _next_note_index: int = 0
var _lane_flash_timers: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _judgment_text: String = ""
var _judgment_color: Color = COLOR_JUDGMENT_PERFECT
var _judgment_timer: float = 0.0
var _total_notes: int = 0
var _transitioning: bool = false


func _ready() -> void:
	Game.reset_run()
	Game.current_song_id = SONG_ID
	_load_chart()
	Music.play(SONG_ID)
	set_process(true)


func _process(delta: float) -> void:
	if _transitioning:
		return
	_song_time = Music.get_playback_position()
	for i in LANE_COUNT:
		_lane_flash_timers[i] = maxf(_lane_flash_timers[i] - delta, 0.0)
	if _judgment_timer > 0.0:
		_judgment_timer = maxf(_judgment_timer - delta, 0.0)
	_auto_miss_passed_notes()
	if _is_song_over():
		_finish()
		return
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if _transitioning:
		return
	if event.is_action_pressed("cancel"):
		get_viewport().set_input_as_handled()
		_transitioning = true
		Music.stop()
		Game.goto_level("title")
		return
	for lane in LANE_COUNT:
		if event.is_action_pressed(LANE_KEYS[lane]):
			get_viewport().set_input_as_handled()
			_handle_lane_press(lane)
			return


# ---------------------------------------------------------------------------
# Chart loading
# ---------------------------------------------------------------------------

func _load_chart() -> void:
	_notes.clear()
	for entry in ChartData.DEMO_CHART:
		_notes.append({
			"time": float(entry[0]),
			"lane": int(entry[1]),
			"consumed": false,
		})
	_total_notes = _notes.size()
	_next_note_index = 0


# ---------------------------------------------------------------------------
# Input handling
# ---------------------------------------------------------------------------

func _handle_lane_press(lane: int) -> void:
	_lane_flash_timers[lane] = LANE_FLASH_DURATION
	# Find the nearest un-consumed note in this lane within the GOOD window.
	var best_index: int = -1
	var best_error: float = JudgmentHelper.WINDOW_GOOD + 1.0
	for i in range(_next_note_index, _notes.size()):
		var note: Dictionary = _notes[i]
		if note["consumed"]:
			continue
		if int(note["lane"]) != lane:
			continue
		var err: float = absf(float(note["time"]) - _song_time)
		if err > JudgmentHelper.WINDOW_GOOD + 0.2:
			# Too far in the future to bother checking the rest.
			if float(note["time"]) - _song_time > JudgmentHelper.WINDOW_GOOD:
				break
		if err < best_error:
			best_error = err
			best_index = i
	if best_index < 0 or best_error > JudgmentHelper.WINDOW_GOOD:
		# Stray tap — no nearby note in this lane. Flash the lane and play
		# a soft click but don't punish accuracy (a panic-mash shouldn't
		# nuke the player's grade). Auto-miss on scrolled-past notes still
		# handles real misses.
		Sfx.play("menu_move")
		return
	var note_ref: Dictionary = _notes[best_index]
	note_ref["consumed"] = true
	var judgment: String = JudgmentHelper.classify(best_error)
	_apply_judgment(judgment, lane, true)


# ---------------------------------------------------------------------------
# Auto-miss for notes that scrolled past
# ---------------------------------------------------------------------------

func _auto_miss_passed_notes() -> void:
	while _next_note_index < _notes.size():
		var note: Dictionary = _notes[_next_note_index]
		if note["consumed"]:
			_next_note_index += 1
			continue
		var past_amount: float = _song_time - float(note["time"])
		if past_amount > JudgmentHelper.WINDOW_GOOD:
			note["consumed"] = true
			_apply_judgment(Game.JUDGMENT_MISS, int(note["lane"]), false)
			_next_note_index += 1
			continue
		break


# ---------------------------------------------------------------------------
# Judgment + score
# ---------------------------------------------------------------------------

func _apply_judgment(judgment: String, _lane: int, _did_hit: bool) -> void:
	Game.add_judgment(judgment)
	_judgment_timer = JUDGMENT_FLASH_DURATION
	match judgment:
		Game.JUDGMENT_PERFECT:
			_judgment_text = "PERFECT"
			_judgment_color = COLOR_JUDGMENT_PERFECT
			Sfx.play("hit_perfect")
		Game.JUDGMENT_GREAT:
			_judgment_text = "GREAT"
			_judgment_color = COLOR_JUDGMENT_GREAT
			Sfx.play("hit_great")
		Game.JUDGMENT_GOOD:
			_judgment_text = "GOOD"
			_judgment_color = COLOR_JUDGMENT_GOOD
			Sfx.play("hit_good")
		Game.JUDGMENT_MISS:
			_judgment_text = "MISS"
			_judgment_color = COLOR_JUDGMENT_MISS
			Sfx.play("miss")


# ---------------------------------------------------------------------------
# End-of-song
# ---------------------------------------------------------------------------

func _is_song_over() -> bool:
	if _next_note_index < _notes.size():
		return false
	# All notes done — give a small grace window for the player to see the
	# final judgment before transitioning.
	var last_time: float = 0.0 if _notes.is_empty() else float(_notes[-1]["time"])
	return _song_time > last_time + END_FADE_PAD


func _finish() -> void:
	_transitioning = true
	Music.stop()
	Game.goto_level("results")


# ---------------------------------------------------------------------------
# Drawing
# ---------------------------------------------------------------------------

func _draw() -> void:
	draw_rect(Rect2(0.0, 0.0, float(VIEWPORT_W), float(VIEWPORT_H)), COLOR_BG)
	for lane in LANE_COUNT:
		_draw_lane(lane)
	_draw_judgment_line()
	_draw_notes()
	_draw_hud()
	_draw_judgment_label()


func _lane_x(lane: int) -> float:
	return LANE_START_X + float(lane) * (LANE_WIDTH + LANE_GAP)


func _draw_lane(lane: int) -> void:
	var x: float = _lane_x(lane)
	var height: float = JUDGMENT_LINE_Y - LANE_TOP_Y + NOTE_HEIGHT
	var fill_color: Color = COLOR_LANE_HIT if _lane_flash_timers[lane] > 0.0 else COLOR_LANE
	draw_rect(Rect2(x, LANE_TOP_Y, LANE_WIDTH, height), fill_color)
	draw_rect(Rect2(x, LANE_TOP_Y, LANE_WIDTH, height), COLOR_LANE_BORDER, false, 1.0)
	# Key label under the judgment line.
	var font: Font = ThemeDB.fallback_font
	var label: String = LANE_LABELS[lane]
	var label_size: Vector2 = font.get_string_size(label,
		HORIZONTAL_ALIGNMENT_LEFT, -1, KEY_LABEL_FONT_SIZE)
	var lx: float = x + (LANE_WIDTH - label_size.x) * 0.5
	draw_string(font, Vector2(lx, JUDGMENT_LINE_Y + 14.0), label,
		HORIZONTAL_ALIGNMENT_LEFT, -1, KEY_LABEL_FONT_SIZE, COLOR_KEY_LABEL)


func _draw_judgment_line() -> void:
	draw_line(
		Vector2(LANE_START_X - 4.0, JUDGMENT_LINE_Y),
		Vector2(LANE_START_X + LANES_TOTAL_WIDTH + 4.0, JUDGMENT_LINE_Y),
		COLOR_JUDGMENT_LINE, 2.0
	)


func _draw_notes() -> void:
	for note in _notes:
		if note["consumed"]:
			continue
		var lane: int = int(note["lane"])
		var note_time: float = float(note["time"])
		var time_to_hit: float = note_time - _song_time
		if time_to_hit > NOTE_TRAVEL_TIME:
			continue  # not yet visible
		if time_to_hit < -JudgmentHelper.WINDOW_GOOD:
			continue
		var progress: float = 1.0 - clampf(time_to_hit / NOTE_TRAVEL_TIME, 0.0, 1.0)
		var y: float = LANE_TOP_Y + (JUDGMENT_LINE_Y - LANE_TOP_Y) * progress - NOTE_HEIGHT * 0.5
		var x: float = _lane_x(lane)
		draw_rect(Rect2(x + 2.0, y, LANE_WIDTH - 4.0, NOTE_HEIGHT), NOTE_COLORS[lane])


func _draw_hud() -> void:
	var font: Font = ThemeDB.fallback_font
	draw_string(font, Vector2(8.0, 16.0), "SCORE",
		HORIZONTAL_ALIGNMENT_LEFT, -1, HUD_LABEL_FONT_SIZE, COLOR_HUD_DIM)
	draw_string(font, Vector2(8.0, 28.0), "%d" % Game.score,
		HORIZONTAL_ALIGNMENT_LEFT, -1, HUD_FONT_SIZE, COLOR_HUD_TEXT)
	if Game.combo >= 5:
		draw_string(font, Vector2(8.0, 50.0), "%dx" % Game.combo,
			HORIZONTAL_ALIGNMENT_LEFT, -1, COMBO_FONT_SIZE, COLOR_HUD_COMBO)
	# Top-right: accuracy
	var played: int = Game.perfect_count + Game.great_count + Game.good_count + Game.miss_count
	if played > 0:
		var acc: float = Game.compute_accuracy(played) * 100.0
		var acc_text: String = "%.1f%%" % acc
		var acc_size: Vector2 = font.get_string_size(acc_text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, HUD_FONT_SIZE)
		draw_string(font, Vector2(float(VIEWPORT_W) - acc_size.x - 8.0, 28.0),
			acc_text, HORIZONTAL_ALIGNMENT_LEFT, -1, HUD_FONT_SIZE, COLOR_HUD_TEXT)


func _draw_judgment_label() -> void:
	if _judgment_timer <= 0.0 or _judgment_text == "":
		return
	var font: Font = ThemeDB.fallback_font
	var alpha: float = clampf(_judgment_timer / JUDGMENT_FLASH_DURATION, 0.0, 1.0)
	var col: Color = _judgment_color
	col.a = alpha
	var size: Vector2 = font.get_string_size(_judgment_text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, JUDGMENT_FONT_SIZE)
	var x: float = (float(VIEWPORT_W) - size.x) * 0.5
	draw_string(font, Vector2(x, JUDGMENT_LINE_Y - 24.0), _judgment_text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, JUDGMENT_FONT_SIZE, col)
