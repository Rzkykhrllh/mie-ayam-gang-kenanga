extends RefCounted

enum { REBUS, LAYANAN, ISIAN }

const PANORAMA := preload("res://assets/gerobak/panorama-gang-kenanga.webp")
const FRAME := preload("res://assets/gerobak/rangka-gerobak.webp")
const HEADER := Color("#1c2d20")
const DOCK := Color("#25392b")
const CREAM := Color("#fff3d9")
const PAPER := Color("#fdf4de")
const BROWN := Color("#895324")
const ACCENT := Color("#e7f0ae")
const VANISHING_POINT := Vector2(647, -770)
const WIDTH := 1280.0
const TOP := 72.0
const COOK_HEIGHT := 762.0
const SERVICE_HEIGHT := 692.0
const DOCK_Y := 1032.0
const HEIGHT := 1128.0
# Depth of the shelf's visible top surface, above the front plank.
const SHELF_TOP := 16.0

static func depth_scale(y: float, front_y: float) -> float:
	return (y - VANISHING_POINT.y) / (front_y - VANISHING_POINT.y)

# Undo the taper painted into each sprite before applying the shared perspective.
# Each row gives the texture height, horizontal margin and distance from the back rim.
static func draw_surface(canvas: Node2D, texture: Texture2D, box: Rect2, rows: Array[Vector3]) -> void:
	var previous_left := Vector2.ZERO
	var previous_right := Vector2.ZERO
	for i in rows.size():
		var row := rows[i]
		var y := box.position.y + row.z
		var depth := depth_scale(minf(y, box.end.y), box.end.y)
		var half_width := box.size.x * depth / (2.0 - 4.0 * row.y)
		var x := lerpf(VANISHING_POINT.x, box.get_center().x, depth)
		var left := Vector2(x - half_width, y)
		var right := Vector2(x + half_width, y)
		if i > 0:
			var top := rows[i - 1].x
			var points := PackedVector2Array([previous_left, previous_right, right, left])
			var uv := PackedVector2Array([Vector2(0, top), Vector2(1, top), Vector2(1, row.x), Vector2(0, row.x)])
			canvas.draw_polygon(points, PackedColorArray([Color.WHITE]), uv, texture)
		previous_left = left
		previous_right = right

static func draw_scene(canvas: Node2D, bay: int) -> void:
	var service := bay == LAYANAN
	var height := SERVICE_HEIGHT if service else COOK_HEIGHT
	var opening := height * (0.58 if service else 0.57)
	var counter_end := height * (0.83 if service else 0.91)
	var third := PANORAMA.get_width() / 3.0
	var source_height := PANORAMA.get_height() / 2.45 if service else opening * third / WIDTH
	var position := 0.37 if service else 0.48
	var panorama := Rect2(bay * third, (PANORAMA.get_height() - source_height) * position, third, source_height)
	canvas.draw_rect(Rect2(0, TOP, WIDTH, height), BROWN)
	canvas.draw_texture_rect_region(PANORAMA, Rect2(0, TOP, WIDTH, opening), panorama)
	if not service:
		_draw_glass(canvas, bay, opening, height)
	var width := FRAME.get_width() / (3.02 if service else 2.82)
	var x := (FRAME.get_width() - width) * bay * 0.5
	var frame_height := float(FRAME.get_height())
	canvas.draw_texture_rect_region(FRAME, Rect2(0, TOP, WIDTH, opening), Rect2(x, 0, width, frame_height * 0.615))
	canvas.draw_texture_rect_region(FRAME, Rect2(0, TOP + opening, WIDTH, counter_end - opening), Rect2(x, frame_height * 0.615, width, frame_height * 0.15))
	canvas.draw_texture_rect_region(FRAME, Rect2(0, TOP + counter_end, WIDTH, height - counter_end), Rect2(x, frame_height * 0.765, width, frame_height * 0.235))

static func _draw_glass(canvas: Node2D, bay: int, opening: float, height: float) -> void:
	var left := WIDTH * (0.144 if bay == REBUS else 0.068)
	var right := WIDTH * (0.932 if bay == REBUS else 0.856)
	var top := TOP + height * 0.12
	var bottom := TOP + opening
	canvas.draw_rect(Rect2(left, top, right - left, bottom - top), Color("#82bfa539"))
	for stripe in [Vector3(18, 275, 28), Vector3(71, 326, 12)]:
		var start: float = left + stripe.x
		var end: float = left + stripe.y
		canvas.draw_colored_polygon(PackedVector2Array([
			Vector2(start, bottom), Vector2(start + stripe.z, bottom),
			Vector2(end + stripe.z, top), Vector2(end, top),
		]), Color("#e9fff13d"))

static func draw_shelves(canvas: Node2D, bay: int) -> void:
	var left := WIDTH * (0.144 if bay == REBUS else 0.068)
	var right := WIDTH * (0.932 if bay == REBUS else 0.856)
	var strip := Rect2(FRAME.get_width() * 0.1, FRAME.get_height() * 0.72, FRAME.get_width() * 0.25, FRAME.get_height() * 0.075)
	var depth := COOK_HEIGHT * 0.06
	for level in [0.29, 0.485]:
		var y: float = TOP + COOK_HEIGHT * level
		# Top surface seen in slight perspective, so stock can rest on the shelf
		# instead of floating in front of the plank.
		var back := y - SHELF_TOP
		canvas.draw_colored_polygon(PackedVector2Array([
			Vector2(left + 12, back), Vector2(right - 12, back), Vector2(right, y), Vector2(left, y),
		]), Color("#c9884a"))
		canvas.draw_line(Vector2(left + 12, back), Vector2(right - 12, back), Color("#8a4f24"), 2.0)
		canvas.draw_rect(Rect2(left, y - 4, right - left, 4), Color("#e3a865"))
		canvas.draw_texture_rect_region(FRAME, Rect2(left, y, right - left, depth), strip)
		canvas.draw_rect(Rect2(left, y, right - left, 2), Color("#75401e"))
		canvas.draw_rect(Rect2(left, y + depth * 0.65, right - left, depth * 0.35), Color("#6433174f"))
		canvas.draw_rect(Rect2(left, y + depth - 3, right - left, 3), Color("#794221"))

static func prop_box(x: float, y: float, w: float, h: float) -> Rect2:
	var size := Vector2(w * WIDTH, h * COOK_HEIGHT)
	return Rect2(Vector2(x * WIDTH, TOP + y * COOK_HEIGHT) - size * 0.5, size)

static func contained(texture: Texture2D, box: Rect2) -> Rect2:
	var size := texture.get_size()
	var fitted := size * minf(box.size.x / size.x, box.size.y / size.y)
	return Rect2(box.get_center() - fitted * 0.5, fitted)
