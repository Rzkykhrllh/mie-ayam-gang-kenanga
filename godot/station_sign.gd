extends Button
## A station button drawn as a die-cut sticker slapped on the cart: a dark cut line,
## a thick white sticker border, a coat of the station colour with a patch of printed
## halftone dots, and a soft shadow under it. Each sticker sits at its own slight tilt.
## The open station is bigger, lifted, and its cut line turns yellow.
## Icon and name are child controls.

const STYLE := preload("res://ui_style.gd")
const CUT := Color("#2b241f")
const CUT_OPEN := Color("#ffe27a")
const BORDER := 4.0
const TILTS := [-1.5, 1.0, -1.0, 1.5]

var paint := Color.WHITE
var tilt := 0.0

func _init(color: Color, index: int) -> void:
	paint = color
	tilt = TILTS[index % TILTS.size()]
	toggle_mode = true
	focus_mode = Control.FOCUS_NONE
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	toggled.connect(_on_toggled)
	resized.connect(_settle)

func _ready() -> void:
	_settle()

func _on_toggled(_on: bool) -> void:
	_settle()
	queue_redraw()

func _settle() -> void:
	pivot_offset = size * 0.5
	rotation_degrees = tilt
	scale = Vector2.ONE * (1.06 if button_pressed else 1.0)

func _draw() -> void:
	var open := button_pressed
	var face := Rect2(Vector2.ZERO, size)
	draw_style_box(_box(Color(0, 0, 0, 0.38), 16), Rect2(face.position + Vector2(1, 5 if open else 4), face.size))
	draw_style_box(_box(CUT_OPEN if open else CUT, 16), face.grow(3.0 if open else 2.0))
	draw_style_box(_box(Color.WHITE, 15), face)
	var coat := paint.lightened(0.12) if is_hovered() else paint
	var inner := face.grow(-BORDER)
	draw_style_box(_box(coat, 11), inner)
	_draw_halftone(inner, coat)

# Printed halftone dots that fade out from the right end of the coat.
func _draw_halftone(area: Rect2, coat: Color) -> void:
	var dot := Color(coat.darkened(0.18), 0.6)
	var step := 7.0
	var start := area.end.x - area.size.x * 0.32
	var y := area.position.y + 5.0
	var row := 0
	while y < area.end.y - 3.0:
		var x := start + (step * 0.5 if row % 2 == 1 else 0.0)
		while x < area.end.x - 6.0:
			var t := (x - start) / (area.end.x - start)
			draw_circle(Vector2(x, y), 0.4 + t * 1.9, dot)
			x += step
		y += step
		row += 1

func _box(color: Color, radius: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	box.anti_aliasing = true
	return box
