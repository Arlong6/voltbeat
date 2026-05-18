## VOLTBEAT — song select screen.
##
## Vertical list of available songs. Up/Down (or D/F) scrolls; X confirms
## and stores the chosen id in Game.current_song_id before going to play.
## ESC returns to title.
extends Node2D

const VIEWPORT_W: int = 384
const VIEWPORT_H: int = 216

const COLOR_BG: Color = Color("#0a0418")
const COLOR_SCANLINE: Color = Color(1.0, 1.0, 1.0, 0.03)
const COLOR_HEADING: Color = Color("#c0b0e0")
const COLOR_HEADING_DIM: Color = Color("#605880")
const COLOR_ROW_BG_ACTIVE: Color = Color("#1a0c2e")
const COLOR_ROW_BORDER_ACTIVE: Color = Color("#c060ff")
const COLOR_TITLE_ACTIVE: Color = Color("#ffd24a")
const COLOR_TITLE_IDLE: Color = Color("#9088b8")
const COLOR_META_ACTIVE: Color = Color("#7AC8FF")
const COLOR_META_IDLE: Color = Color("#605880")
const COLOR_BEST: Color = Color("#ffd24a")
const COLOR_BEST_DIM: Color = Color("#807a98")
const COLOR_DIFF_EASY: Color = Color("#88FF88")
const COLOR_DIFF_MEDIUM: Color = Color("#66AAFF")
const COLOR_DIFF_HARD: Color = Color("#FF66AA")
const COLOR_PROMPT: Color = Color("#7AC8FF")

const HEADING_FONT_SIZE: int = 12
const TITLE_FONT_SIZE: int = 13
const META_FONT_SIZE: int = 9
const DIFF_FONT_SIZE: int = 10
const HINT_FONT_SIZE: int = 9

const SCANLINE_STEP: int = 3
const PROMPT_BLINK_HZ: float = 2.5

const ROW_TOP_Y: float = 50.0
const ROW_HEIGHT: float = 42.0
const ROW_MARGIN_X: float = 28.0
const ROW_INNER_PAD_X: float = 12.0

var _selected: int = 0
var _t: float = 0.0


func _ready() -> void:
	Game.load_from_file()
	Music.play("title")
	# Default selection: index 0 (boot) unless we have a remembered song.
	var prev: String = Game.current_song_id
	if prev != "":
		var idx: int = Music.SONG_IDS.find(prev)
		if idx >= 0:
			_selected = idx
	set_process(true)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("cancel"):
		get_viewport().set_input_as_handled()
		Sfx.play("menu_move")
		Game.goto_level("title")
		return
	if event.is_action_pressed("confirm"):
		get_viewport().set_input_as_handled()
		Sfx.play("menu_confirm")
		Game.current_song_id = Music.SONG_IDS[_selected]
		Game.goto_level("play")
		return
	if _is_up_action(event):
		get_viewport().set_input_as_handled()
		_move(-1)
		return
	if _is_down_action(event):
		get_viewport().set_input_as_handled()
		_move(1)
		return


func _is_up_action(event: InputEvent) -> bool:
	if event.is_action_pressed("ui_up"):
		return true
	if event.is_action_pressed("key_d") or event.is_action_pressed("key_k"):
		return true
	return false


func _is_down_action(event: InputEvent) -> bool:
	if event.is_action_pressed("ui_down"):
		return true
	if event.is_action_pressed("key_f") or event.is_action_pressed("key_j"):
		return true
	return false


func _move(delta: int) -> void:
	var count: int = Music.SONG_IDS.size()
	if count <= 0:
		return
	_selected = (_selected + delta + count) % count
	Sfx.play("menu_move")


func _draw() -> void:
	draw_rect(Rect2(0.0, 0.0, float(VIEWPORT_W), float(VIEWPORT_H)), COLOR_BG)
	var y: int = 0
	while y < VIEWPORT_H:
		draw_line(Vector2(0.0, float(y)), Vector2(float(VIEWPORT_W), float(y)),
			COLOR_SCANLINE, 1.0)
		y += SCANLINE_STEP

	var font: Font = ThemeDB.fallback_font
	_draw_centered(font, "// SELECT SONG", 22.0, HEADING_FONT_SIZE, COLOR_HEADING)

	for i in Music.SONG_IDS.size():
		_draw_row(font, i)

	# Footer hints.
	_draw_centered(font, "D/F  UP/DOWN     X  SELECT     ESC  BACK",
		200.0, HINT_FONT_SIZE, COLOR_HEADING_DIM)


func _draw_row(font: Font, index: int) -> void:
	var id: String = Music.SONG_IDS[index]
	var is_active: bool = (index == _selected)
	var row_y: float = ROW_TOP_Y + float(index) * (ROW_HEIGHT + 4.0)
	var row_w: float = float(VIEWPORT_W) - ROW_MARGIN_X * 2.0

	if is_active:
		draw_rect(Rect2(ROW_MARGIN_X, row_y, row_w, ROW_HEIGHT),
			COLOR_ROW_BG_ACTIVE)
		draw_rect(Rect2(ROW_MARGIN_X, row_y, row_w, ROW_HEIGHT),
			COLOR_ROW_BORDER_ACTIVE, false, 1.0)
		# Pulsing arrow indicator.
		var arrow: String = ">"
		if sin(_t * TAU * 2.0) > 0.0:
			arrow = ">>"
		draw_string(font, Vector2(ROW_MARGIN_X - 14.0, row_y + 20.0),
			arrow, HORIZONTAL_ALIGNMENT_LEFT, -1, TITLE_FONT_SIZE,
			COLOR_ROW_BORDER_ACTIVE)

	var title: String = String(Music.SONG_TITLES.get(id, id))
	var title_color: Color = COLOR_TITLE_ACTIVE if is_active else COLOR_TITLE_IDLE
	draw_string(font,
		Vector2(ROW_MARGIN_X + ROW_INNER_PAD_X, row_y + 14.0),
		title, HORIZONTAL_ALIGNMENT_LEFT, -1, TITLE_FONT_SIZE, title_color)

	# Difficulty badge on the right.
	var diff: String = String(Music.SONG_DIFFICULTIES.get(id, ""))
	var diff_color: Color = _difficulty_color(diff)
	if not is_active:
		diff_color = diff_color.darkened(0.4)
	var diff_size: Vector2 = font.get_string_size(diff,
		HORIZONTAL_ALIGNMENT_LEFT, -1, DIFF_FONT_SIZE)
	draw_string(font,
		Vector2(ROW_MARGIN_X + row_w - diff_size.x - ROW_INNER_PAD_X,
			row_y + 14.0),
		diff, HORIZONTAL_ALIGNMENT_LEFT, -1, DIFF_FONT_SIZE, diff_color)

	# Meta line: BPM + best.
	var bpm: int = int(Music.SONG_BPMS.get(id, 0))
	var best_score: int = int(Game.best_scores.get(id, 0))
	var best_grade: String = String(Game.best_grades.get(id, "-"))
	var meta_text: String
	if best_score > 0:
		meta_text = "%d BPM     BEST  %d  %s" % [bpm, best_score, best_grade]
	else:
		meta_text = "%d BPM     BEST  --" % bpm
	var meta_color: Color = COLOR_META_ACTIVE if is_active else COLOR_META_IDLE
	draw_string(font,
		Vector2(ROW_MARGIN_X + ROW_INNER_PAD_X, row_y + 30.0),
		meta_text, HORIZONTAL_ALIGNMENT_LEFT, -1, META_FONT_SIZE, meta_color)


func _difficulty_color(diff: String) -> Color:
	match diff:
		"EASY":   return COLOR_DIFF_EASY
		"MEDIUM": return COLOR_DIFF_MEDIUM
		"HARD":   return COLOR_DIFF_HARD
		_:        return COLOR_META_IDLE


func _draw_centered(font: Font, text: String, y: float, size: int,
		color: Color) -> void:
	var width: float = font.get_string_size(text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var x: float = (float(VIEWPORT_W) - width) * 0.5
	draw_string(font, Vector2(x, y), text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
