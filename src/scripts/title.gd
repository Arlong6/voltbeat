## VOLTBEAT — title screen.
extends Node2D

const VIEWPORT_W: int = 384
const VIEWPORT_H: int = 216

const COLOR_BG: Color = Color("#0a0418")
const COLOR_SCANLINE: Color = Color(1.0, 1.0, 1.0, 0.03)
const COLOR_TITLE: Color = Color("#c060ff")
const COLOR_TITLE_GLOW: Color = Color("#ffd24a")
const COLOR_SUBTITLE: Color = Color("#a8a0c8")
const COLOR_PROMPT: Color = Color("#7AC8FF")
const COLOR_HINT: Color = Color("#605880")
const COLOR_BEST: Color = Color("#ffd24a")

const TITLE_FONT_SIZE: int = 40
const SUBTITLE_FONT_SIZE: int = 11
const PROMPT_FONT_SIZE: int = 11
const HINT_FONT_SIZE: int = 9

const TITLE_TEXT: String = "VOLTBEAT"
const TITLE_SHADOW_OFFSET: Vector2 = Vector2(2.0, 2.0)
const SUBTITLE_TEXT: String = "PIXEL-ART RHYTHM"
const PROMPT_TEXT: String = "PRESS  X  TO PLAY"
const HINT_TEXT: String = "KEYS:  D  F  J  K"

const SCANLINE_STEP: int = 3
const PROMPT_BLINK_HZ: float = 2.5

var _t: float = 0.0


func _ready() -> void:
	Game.reset_run()
	Game.load_from_file()
	Music.play("title")
	set_process(true)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("confirm"):
		get_viewport().set_input_as_handled()
		Sfx.play("menu_confirm")
		Game.goto_level("song_select")


func _draw() -> void:
	draw_rect(Rect2(0.0, 0.0, float(VIEWPORT_W), float(VIEWPORT_H)), COLOR_BG)
	var y: int = 0
	while y < VIEWPORT_H:
		draw_line(Vector2(0.0, float(y)), Vector2(float(VIEWPORT_W), float(y)),
			COLOR_SCANLINE, 1.0)
		y += SCANLINE_STEP

	var font: Font = ThemeDB.fallback_font
	# Title with offset shadow.
	_draw_centered(font, TITLE_TEXT,
		70.0 + TITLE_SHADOW_OFFSET.y, TITLE_FONT_SIZE, COLOR_TITLE_GLOW,
		TITLE_SHADOW_OFFSET.x)
	_draw_centered(font, TITLE_TEXT, 70.0, TITLE_FONT_SIZE, COLOR_TITLE, 0.0)
	_draw_centered(font, SUBTITLE_TEXT, 102.0, SUBTITLE_FONT_SIZE, COLOR_SUBTITLE, 0.0)

	# Prompt blinks.
	if sin(_t * TAU * PROMPT_BLINK_HZ * 0.5) > 0.0:
		_draw_centered(font, PROMPT_TEXT, 150.0, PROMPT_FONT_SIZE, COLOR_PROMPT, 0.0)
	_draw_centered(font, HINT_TEXT, 168.0, HINT_FONT_SIZE, COLOR_HINT, 0.0)

	# Best score banner — sum of bests across all songs in the setlist.
	var total_best: int = 0
	for id in Music.SONG_IDS:
		total_best += int(Game.best_scores.get(id, 0))
	if total_best > 0:
		var banner: String = "TOTAL BEST  %d" % total_best
		_draw_centered(font, banner, 192.0, HINT_FONT_SIZE, COLOR_BEST, 0.0)


func _draw_centered(font: Font, text: String, y: float, size: int,
		color: Color, x_offset: float) -> void:
	var width: float = font.get_string_size(text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var x: float = (float(VIEWPORT_W) - width) * 0.5 + x_offset
	draw_string(font, Vector2(x, y), text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
