extends Button
## A station button drawn as a small painted wooden sign, like the hand-painted boards
## on a gerobak: a raw wood frame, a coat of paint with the grain showing through,
## a few chips where the paint has worn off, and a nail at each end.
## The open station has a cream-painted frame. Icon and name are child controls.

const STYLE := preload("res://ui_style.gd")
const WOOD := Color("#9a6534")
const WOOD_EDGE := Color("#4a2a12")
const NAIL := Color("#6d6a66")
const FRAME := 5.0
const THICKNESS := 5.0

var paint := Color.WHITE
var seed_value := 0

func _init(color: Color, sign_seed: int) -> void:
	paint = color
	seed_value = sign_seed
	toggle_mode = true
	focus_mode = Control.FOCUS_NONE
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	toggled.connect(func(_on: bool) -> void: queue_redraw())

func _draw() -> void:
	var open := button_pressed
	var face := Rect2(Vector2.ZERO, size)
	# The board's edge shows below it, thicker when the sign is lifted.
	var lip := THICKNESS + (3.0 if open else 0.0)
	draw_style_box(_box(WOOD_EDGE, 7), Rect2(face.position + Vector2(0, lip), face.size))
	draw_style_box(_box(STYLE.ENAMEL if open else WOOD, 7, WOOD_EDGE, 2), face)
	var coat := paint.lightened(0.12) if is_hovered() else paint
	var inner := face.grow(-FRAME)
	draw_style_box(_box(coat, 4), inner)
	_draw_grain(inner, coat)
	_draw_chips(inner)
	for x in [FRAME + 7.0, size.x - FRAME - 7.0]:
		var at := Vector2(x, size.y * 0.5)
		draw_circle(at, 3.5, NAIL)
		draw_circle(at - Vector2(1, 1), 1.4, NAIL.lightened(0.5))

# Wavy darker lines across the paint, as if the grain shows through the coat.
func _draw_grain(area: Rect2, coat: Color) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 7919 + 13
	var ink := Color(coat.darkened(0.22), 0.55)
	for line in 4:
		var y := area.position.y + area.size.y * (0.18 + 0.22 * line) + rng.randf_range(-2, 2)
		var phase := rng.randf_range(0, TAU)
		var points := PackedVector2Array()
		var x := area.position.x + 3.0
		while x <= area.end.x - 3.0:
			points.append(Vector2(x, y + sin(x * 0.035 + phase) * 1.6))
			x += 8.0
		draw_polyline(points, ink, 1.2, true)

# Small chips along the edges of the paint where the bare wood shows.
func _draw_chips(area: Rect2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 104729 + 7
	for chip in 4:
		var along := rng.randf_range(0.15, 0.85)
		var top := chip % 2 == 0
		var center := Vector2(area.position.x + area.size.x * along, area.position.y + 1.5 if top else area.end.y - 1.5)
		var points := PackedVector2Array()
		var count := 6
		for corner in count:
			var angle := TAU * corner / count
			var radius := rng.randf_range(1.5, 3.8)
			points.append(center + Vector2(cos(angle) * radius * 1.6, sin(angle) * radius))
		draw_colored_polygon(points, WOOD)

func _box(color: Color, radius: int, border := Color.TRANSPARENT, width := 0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	if width > 0:
		box.border_color = border
		box.set_border_width_all(width)
	box.anti_aliasing = true
	return box
