extends Button
## One piece of ruled paper, drawn at the size of its current location.

const STYLE := preload("res://ui_style.gd")
const WIDTH := 198.0
const HEADER := 36.0
const LINE := 28.0
const FOOT := 16.0
const SMALL := 0.55
const SETTLE_TIME := 0.17
const TEAR := [0.0, 3.0, 1.0, 6.0, 2.0, 0.0, 4.0, 1.0, 5.0, 2.0, 0.0, 4.0, 2.0, 6.0, 1.0, 3.0, 0.0]

var order := -1
var title := ""
var rows: Array[Dictionary] = []
var display_scale := SMALL
var lift := 0.0
var motion_offset := Vector2.ZERO
var motion_scale := 1.0
var motion: Tween

func _ready() -> void:
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	mouse_default_cursor_shape = Control.CURSOR_DRAG
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)

func present(large: bool) -> void:
	display_scale = 1.0 if large else SMALL
	size = paper_size(large)
	queue_redraw()

func paper_size(large: bool) -> Vector2:
	return Vector2(WIDTH, HEADER + rows.size() * LINE + FOOT) * (1.0 if large else SMALL)

func visual_rect() -> Rect2:
	return Rect2(position + motion_offset, size * motion_scale)

func set_lifted(value: bool) -> void:
	lift = 1.0 if value else 0.0
	queue_redraw()

func finish_motion() -> void:
	if motion and motion.is_valid():
		motion.kill()
	_paint_motion(Vector2.ZERO, 1.0, 0.0)

## The final rectangle is already set for hit testing and saving. Only the paint moves.
func glide_from(origin: Rect2, raised := false) -> void:
	finish_motion()
	var offset := origin.position - position
	var zoom := origin.size.x / size.x
	var height := 1.0 if raised else 0.0
	_paint_motion(offset, zoom, height)
	motion = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	motion.tween_method(func(progress: float) -> void:
		_paint_motion(offset.lerp(Vector2.ZERO, progress), lerpf(zoom, 1.0, progress), lerpf(height, 0.0, progress)), 0.0, 1.0, SETTLE_TIME)

func _paint_motion(offset: Vector2, zoom: float, height: float) -> void:
	motion_offset = offset
	motion_scale = zoom
	lift = height
	queue_redraw()

func _draw() -> void:
	var height := HEADER + rows.size() * LINE + FOOT
	var paper := PackedVector2Array([Vector2.ZERO, Vector2(WIDTH, 1)])
	for index in range(TEAR.size() - 1, -1, -1):
		paper.append(Vector2(WIDTH * index / (TEAR.size() - 1), height - TEAR[index]))
	var zoom := display_scale * motion_scale
	var angle := lift * -0.055
	var center := Vector2(WIDTH, height) * 0.5 * zoom
	draw_set_transform(motion_offset + center - center.rotated(angle), angle, Vector2.ONE * zoom)
	var shadow := PackedVector2Array()
	for point in paper:
		shadow.append(point + Vector2(2 + 5 * lift, 4 + 9 * lift))
	draw_colored_polygon(shadow, Color("#32180865"))
	draw_colored_polygon(paper, STYLE.PAD)
	draw_line(Vector2(13, 2), Vector2(13, height - 7), STYLE.PAD_MARGIN, 1.5, true)
	for index in rows.size() + 1:
		var rule := HEADER + index * LINE
		draw_line(Vector2(0, rule), Vector2(WIDTH, rule), STYLE.PAD_RULE, 1.0, true)
	if display_scale == 1.0 or has_focus():
		draw_line(Vector2(0, 1), Vector2(WIDTH, 1), STYLE.COBALT, 3.0, true)
	var font := STYLE.hand()
	_text(font, title, Vector2(20, 27), 21, WIDTH - 31, STYLE.COBALT_DARK)
	for index in rows.size():
		var row := rows[index]
		var y := HEADER + index * LINE
		var art: Texture2D = row["art"]
		if art:
			var art_size := art.get_size()
			var fitted := art_size * (24.0 / maxf(art_size.x, art_size.y))
			draw_texture_rect(art, Rect2(Vector2(28, y + LINE * 0.5) - fitted * 0.5, fitted), false)
		var count: int = row["count"]
		_text(font, row["text"], Vector2(46, y + 21), 18, 117 if count > 0 else 143, STYLE.INK)
		if count > 0:
			_text(font, "×%d" % count, Vector2(163, y + 21), 16, 32, STYLE.PEN_RED)
	var tape := PackedVector2Array([Vector2(71, -6), Vector2(128, -11), Vector2(126, -4), Vector2(130, 1), Vector2(128, 10), Vector2(70, 13), Vector2(73, 5), Vector2(69, 1)])
	draw_colored_polygon(tape, Color("#efca80c7"))
	draw_polyline(PackedVector2Array([Vector2(74, -4), Vector2(125, -9)]), Color("#fff0b9a8"), 1.5, true)

func _text(font: Font, value: String, at: Vector2, font_size: int, available: float, ink: Color) -> void:
	while font_size > 13 and font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > available:
		font_size -= 1
	draw_string(font, at, value, HORIZONTAL_ALIGNMENT_LEFT, available, font_size, ink)
