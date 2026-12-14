extends Panel
## The dark painted panel under the cart that the station stickers are stuck on:
## slate paint with faint diagonal brush strokes, a cream trim along the top, and a
## row of rivets along the top and bottom edges.

const STYLE := preload("res://ui_style.gd")
const STROKE := Color(1, 1, 1, 0.045)
const RIVET := Color("#3a4046")
const RIVET_SHINE := Color("#5d656d")

func _ready() -> void:
	add_theme_stylebox_override("panel", STYLE.flat(STYLE.DOCK))
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true

func _draw() -> void:
	var x := -size.y
	while x < size.x:
		draw_line(Vector2(x, size.y), Vector2(x + size.y, 0), STROKE, 6.0)
		x += 22.0
	draw_rect(Rect2(0, 0, size.x, 3), STYLE.ENAMEL)
	draw_rect(Rect2(0, 3, size.x, 2), Color(0, 0, 0, 0.35))
	var spacing := 64.0
	var rx := spacing * 0.5
	while rx < size.x:
		for y in [10.0, size.y - 6.0]:
			draw_circle(Vector2(rx, y), 2.6, RIVET)
			draw_circle(Vector2(rx - 0.8, y - 0.8), 1.0, RIVET_SHINE)
		rx += spacing
