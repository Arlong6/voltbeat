## VOLTBEAT — results screen. Shown after a song ends.
extends Node2D

const VIEWPORT_W: int = 384
const VIEWPORT_H: int = 216

const COLOR_BG: Color = Color("#0a0418")
const COLOR_SCANLINE: Color = Color(1.0, 1.0, 1.0, 0.03)
const COLOR_GRADE: Color = Color("#ffd24a")
const COLOR_GRADE_GLOW: Color = Color("#c060ff")
const COLOR_HEADING: Color = Color("#c0b0e0")
const COLOR_LABEL: Color = Color("#807a98")
const COLOR_VALUE: Color = Color("#E0E0F0")
const COLOR_NEW_BEST: Color = Color("#ffd24a")
const COLOR_PERFECT: Color = Color("#FFD24A")
const COLOR_GREAT: Color = Color("#66FF99")
const COLOR_GOOD: Color = Color("#66AAFF")
const COLOR_MISS: Color = Color("#FF4488")
const COLOR_PROMPT: Color = Color("#7AC8FF")

const HEADING_FONT_SIZE: int = 12
const GRADE_FONT_SIZE: int = 64
const SCORE_FONT_SIZE: int = 18
const LABEL_FONT_SIZE: int = 9
const VALUE_FONT_SIZE: int = 10
const NEW_BEST_FONT_SIZE: int = 10
const PROMPT_FONT_SIZE: int = 10

const SCANLINE_STEP: int = 3
const PROMPT_BLINK_HZ: float = 2.5

var _is_new_best: bool = false
var _grade: String = "-"
var _t: float = 0.0


func _ready() -> void:
	Music.play("results")
	_grade = Game.compute_grade(_total_notes())
	_is_new_best = Game.register_clear(Game.current_song_id, _total_notes())
	set_process(true)


func _total_notes() -> int:
	return ChartData.note_count(Game.current_song_id)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("confirm"):
		get_viewport().set_input_as_handled()
		Sfx.play("menu_confirm")
		Game.goto_level("play")
		return
	if event.is_action_pressed("cancel"):
		get_viewport().set_input_as_handled()
		Sfx.play("menu_move")
		Game.goto_level("song_select")


func _draw() -> void:
	draw_rect(Rect2(0.0, 0.0, float(VIEWPORT_W), float(VIEWPORT_H)), COLOR_BG)
	var y: int = 0
	while y < VIEWPORT_H:
		draw_line(Vector2(0.0, float(y)), Vector2(float(VIEWPORT_W), float(y)),
			COLOR_SCANLINE, 1.0)
		y += SCANLINE_STEP

	var font: Font = ThemeDB.fallback_font

	_draw_centered(font, "// CLEAR", 18.0, HEADING_FONT_SIZE, COLOR_HEADING, 0.0)
	var song_title: String = String(Music.SONG_TITLES.get(
		Game.current_song_id, Game.current_song_id))
	_draw_centered(font, song_title, 32.0, LABEL_FONT_SIZE, COLOR_HEADING, 0.0)

	# Grade with glow shadow.
	_draw_centered(font, _grade, 78.0, GRADE_FONT_SIZE, COLOR_GRADE_GLOW, 2.0)
	_draw_centered(font, _grade, 76.0, GRADE_FONT_SIZE, COLOR_GRADE, 0.0)

	_draw_centered(font, "%d" % Game.score, 110.0, SCORE_FONT_SIZE, COLOR_VALUE, 0.0)
	_draw_centered(font, "SCORE", 124.0, LABEL_FONT_SIZE, COLOR_LABEL, 0.0)

	# Breakdown — 4 rows centered.
	_draw_row(font, "PERFECT", Game.perfect_count, 140.0, COLOR_PERFECT)
	_draw_row(font, "GREAT",   Game.great_count,   150.0, COLOR_GREAT)
	_draw_row(font, "GOOD",    Game.good_count,    160.0, COLOR_GOOD)
	_draw_row(font, "MISS",    Game.miss_count,    170.0, COLOR_MISS)

	var combo_text: String = "MAX COMBO  %d" % Game.max_combo
	_draw_centered(font, combo_text, 180.0, LABEL_FONT_SIZE, COLOR_HEADING, 0.0)

	if _is_new_best:
		_draw_centered(font, "// NEW BEST //", 194.0,
			NEW_BEST_FONT_SIZE, COLOR_NEW_BEST, 0.0)

	if sin(_t * TAU * PROMPT_BLINK_HZ * 0.5) > 0.0:
		_draw_centered(font, "X  RETRY     ESC  BACK", 206.0,
			PROMPT_FONT_SIZE, COLOR_PROMPT, 0.0)


func _draw_row(font: Font, label: String, value: int, y: float, color: Color) -> void:
	var text: String = "%s  %d" % [label, value]
	var size: Vector2 = font.get_string_size(text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, VALUE_FONT_SIZE)
	var x: float = (float(VIEWPORT_W) - size.x) * 0.5
	draw_string(font, Vector2(x, y), text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, VALUE_FONT_SIZE, color)


func _draw_centered(font: Font, text: String, y: float, size: int,
		color: Color, x_offset: float) -> void:
	var width: float = font.get_string_size(text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var x: float = (float(VIEWPORT_W) - width) * 0.5 + x_offset
	draw_string(font, Vector2(x, y), text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
