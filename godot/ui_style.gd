extends RefCounted
## "Bon & seng" look for every control drawn over the cart.
##
## Two materials, both found on a real mie ayam gerobak:
## - Enamel (seng): cream plates with a cobalt rim, the same blue as the bowl rims.
##   Used for buttons, the clock, the cash chip and the station plates.
## - Order pad (bon): ruled paper written by hand. Used for the ticket, notices and the
##   result card.
## Callers pick a material; they do not set colours or fonts one by one.

const ENAMEL := Color("#f6f1e3")
const COBALT := Color("#1e4c9a")
const COBALT_DARK := Color("#143672")
const INK := Color("#2b241f")
const PEN_RED := Color("#c0322a")
const PAD := Color("#fbf7ea")
const PAD_RULE := Color("#bcd0ec")
const PAD_MARGIN := Color("#e5a29b")
const WOOD := Color("#5b3519")
const WOOD_DARK := Color("#3e2210")
const STRING := Color("#d9c7a3")
const PEG := Color("#d6a46a")
const PAD_LINE := 46.0
## The dock under the cart: dark slate with a cream enamel trim along the top edge.
const DOCK := Color("#23272b")

## Each station has its own bright enamel colour, taken from what happens there:
## sunny turmeric for the order, tomato for the pot, lime leaf for the toppings,
## and sky blue for serving. Dark ink stays readable on all four.
const STATION_COLORS := [Color("#ffc83d"), Color("#ff7650"), Color("#7fd34e"), Color("#52b8ff")]

const _BALOO := preload("res://assets/fonts/Baloo2-Variable.ttf")
const _KALAM := preload("res://assets/fonts/Kalam-Bold.ttf")

static var _heavy: FontVariation

## Rounded, heavy face for enamel lettering and body text.
static func heavy() -> Font:
	if _heavy == null:
		_heavy = FontVariation.new()
		_heavy.base_font = _BALOO
		var weight := TextServerManager.get_primary_interface().name_to_tag("wght")
		_heavy.variation_opentype = {weight: 800}
	return _heavy

## Handwriting, for anything written on the order pad.
static func hand() -> Font:
	return _KALAM

## An enamel plate. The thicker bottom rim makes it read as a raised plate.
static func enamel(primary := false, radius := 999, pressed := false) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = COBALT if primary else ENAMEL
	box.border_color = COBALT_DARK if primary else COBALT
	box.set_border_width_all(4)
	box.border_width_bottom = 4 if pressed else 7
	box.set_corner_radius_all(radius)
	box.anti_aliasing = true
	return box

## A station plate: bright enamel with a dark rim and a solid lip in a deeper shade
## of its colour below it. The open one gets a cream rim and a taller lip.
static func station_plate(color: Color, open := false) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = ENAMEL if open else INK
	box.set_border_width_all(4 if open else 3)
	box.set_corner_radius_all(14)
	box.shadow_color = color.darkened(0.45)
	box.shadow_size = 0
	box.shadow_offset = Vector2(0, 9 if open else 5)
	box.anti_aliasing = true
	return box

## The thin painted line just inside the rim of an enamel tray.
static func pinstripe(color: Color = ENAMEL) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.draw_center = false
	box.border_color = Color(color, 0.75)
	box.set_border_width_all(2)
	box.set_corner_radius_all(9)
	box.anti_aliasing = true
	return box

## A cream medallion with a dark rim, the badge an icon sits in.
static func medallion() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = ENAMEL
	box.border_color = INK
	box.set_border_width_all(2)
	box.set_corner_radius_all(999)
	box.anti_aliasing = true
	return box

## Plain order-pad paper. Rule lines are added by pad_rules().
static func pad(radius := 3) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = PAD
	box.set_corner_radius_all(radius)
	box.shadow_color = Color("#1a0e0659")
	box.shadow_size = 8
	box.shadow_offset = Vector2(0, 5)
	return box

## A pen circle, as a waiter rings a count on the pad.
static func ring(color := PEN_RED) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color.TRANSPARENT
	box.border_color = color
	box.set_border_width_all(2)
	box.set_corner_radius_all(999)
	box.anti_aliasing = true
	return box

static func flat(color: Color, radius := 0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	return box

## Dresses a button as an enamel plate. Primary plates are cobalt with cream text.
static func enamel_button(button: Button, primary := false, radius := 999) -> void:
	var ink := ENAMEL if primary else COBALT_DARK
	button.add_theme_font_override("font", heavy())
	button.add_theme_stylebox_override("normal", enamel(primary, radius))
	var hover := enamel(primary, radius)
	hover.bg_color = hover.bg_color.lightened(0.08)
	button.add_theme_stylebox_override("hover", hover)
	for state in ["pressed", "hover_pressed"]:
		button.add_theme_stylebox_override(state, enamel(primary, radius, true))
	var disabled := enamel(primary, radius)
	disabled.bg_color = disabled.bg_color.lerp(ENAMEL, 0.45).darkened(0.06)
	disabled.border_color = disabled.border_color.lerp(ENAMEL, 0.45)
	button.add_theme_stylebox_override("disabled", disabled)
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.border_color = Color("#f4b41a")
	focus.set_border_width_all(3)
	focus.set_corner_radius_all(radius)
	focus.expand_margin_left = 3
	focus.expand_margin_right = 3
	focus.expand_margin_top = 3
	focus.expand_margin_bottom = 3
	button.add_theme_stylebox_override("focus", focus)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, ink)
	button.add_theme_color_override("font_disabled_color", ink.lerp(ENAMEL if not primary else COBALT, 0.5))

## Blue rule lines and the red margin of the order pad, inside `parent`.
static func pad_rules(parent: Control, top := 12.0, margin_x := 20.0) -> void:
	var y := top
	while y < parent.size.y - 4.0:
		_line(parent, Rect2(0, y, parent.size.x, 1), PAD_RULE)
		y += PAD_LINE
	_line(parent, Rect2(margin_x, 0, 2, parent.size.y), PAD_MARGIN)

static func _line(parent: Control, box: Rect2, color: Color) -> void:
	var line := ColorRect.new()
	line.color = color
	line.position = box.position
	line.size = box.size
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(line)
