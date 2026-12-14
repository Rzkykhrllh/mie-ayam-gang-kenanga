extends SceneTree

# Checks the landscape layout at 16:9 and at a wide 20:9 phone size, with the ticket
# hanging open and folded into its tab: every visible control stays on screen, scene
# controls stay inside the framed scene, the ticket column and dock stay off the scene,
# nothing overlaps, and every button is big enough to tap.
const SIZES := [Vector2i(1280, 720), Vector2i(1600, 720)]
const MIN_TAP := 44.0

var game
var failures: Array[String] = []
var test_path := "user://kenanga-layout-%s.json" % str(Time.get_ticks_usec())

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	for size: Vector2i in SIZES:
		root.content_scale_size = size
		root.size = size
		await process_frame
		await _check(size)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))
	if failures.is_empty():
		print("PASS: landscape layout fits 16:9 and 20:9 with the ticket open and folded, no overlaps and thumb-sized buttons.")
	else:
		for failure in failures:
			push_error(failure)
	quit(failures.size())

func _check(size: Vector2i) -> void:
	game = load("res://kitchen.tscn").instantiate()
	game.allow_resume = false
	game.save_path = test_path
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.rebus.set_process(false)
	var screen := Rect2(Vector2.ZERO, game.view_size)
	if game.view_size.x < size.x - 1 or not game.ticket_open:
		failures.append("%s: ticket starts open at the full screen size" % size)
	game.shift.elapsed = 65.0
	for order in 3:
		game.shift.take_order(order)
	for basket in 4:
		game.shift.start(basket, "Kecil" if basket % 2 else "Keriting")
	game.shift.advance(11)
	var portion: Dictionary = game.shift.lift(1, 2)
	game.shift.lift(0, 0)
	game.shift.activate(1)
	game.shift.assign(int(portion["id"]))
	game.shift.add_topping("ayam", Vector2(0.41, 0.39))
	game.shift.add_topping("daun", Vector2(0.61, 0.51))
	game.shift.add_spice("kecap")
	game.shift.add_spice("cuka")
	game.shift.set_broth("Jadi satu")
	for stage in KitchenShift.STATIONS.size():
		game.go_to(stage)
		if stage == KitchenShift.REBUS:
			game.switch_ticket(0)
			game.rebus.picked_pot = 3
			game.rebus.sync()
		await process_frame
		var label := "%dx%d %s" % [size.x, size.y, KitchenShift.STATIONS[stage]]
		for folded in [false, true]:
			if folded != not game.ticket_open:
				if game.ticket_open:
					game.ticket_toggle.pressed.emit()
				else:
					game.ticket_tab.pressed.emit()
				await process_frame
			var view := label + (" (tiket kecil)" if folded else "")
			var focus: Vector2 = game.FOCUS[stage]
			var available_width: float = minf(game.scene_area.size.x, game.scene_area.size.y * 1280.0 / (focus.y - focus.x))
			if game.scene_rect.size.x < available_width - 1.0:
				failures.append(view + ": scene should fill the space allowed by the framed rows")
			if game.ticket_board.get_rect().intersects(game.scene_rect.grow(-1)):
				failures.append(view + ": the note board must not cover the cooking scene")
			for note: Button in game.ticket_notes.values():
				if note != game.ticket_notes.get(game.shift.active_order) and not game.ticket_board.get_rect().encloses(note.get_rect()):
					failures.append(view + ": a small note left the board")
			if not folded and game.ticket_column.get_global_rect().intersects(game.scene_rect.grow(-1)):
				failures.append(view + ": the open ticket must not cover the scene")
			_check_controls(view, stage, screen)
		game.ticket_tab.pressed.emit()
		await process_frame
		if stage == KitchenShift.REBUS:
			game.switch_ticket(1)
	_check_full_board(size)
	game.queue_free()
	await process_frame

func _check_full_board(size: Vector2i) -> void:
	var menu: Array[Dictionary] = []
	for index in 10:
		var recipe := KitchenShift.RECIPES[index % KitchenShift.RECIPES.size()].duplicate(true)
		recipe["name"] = "Pelanggan %d" % (index + 1)
		menu.append(recipe)
	game.shift = KitchenShift.new(menu)
	game.rebus.shift = game.shift
	game.shift.elapsed = 65.0
	for order in menu.size():
		game.shift.take_order(order)
	game.go_to(KitchenShift.REBUS)
	if game.ticket_notes.size() != 10:
		failures.append("%s: the board should keep every open ticket" % size)
	var cards: Dictionary = game.ticket_notes
	for index: int in cards:
		if index != game.shift.active_order and not game.ticket_board.get_rect().encloses(cards[index].get_rect()):
			failures.append("%s: ticket %d overflows the board" % [size, index + 1])
	game.shift.place_ticket(6, game.shift.ticket_position(0))
	game.refresh()
	if not cards[0].get_rect().intersects(cards[6].get_rect()):
		failures.append("%s: freely placed tickets should be allowed to overlap" % size)

func _check_controls(label: String, stage: int, screen: Rect2) -> void:
	var scene_controls: Array[Control] = []
	_collect(game.stage_ui if stage != KitchenShift.REBUS else game.rebus, scene_controls)
	var hud_controls: Array[Control] = []
	_collect(game.hud, hud_controls)
	for control in scene_controls:
		if not game.scene_rect.grow(1).encloses(control.get_global_rect()):
			failures.append("%s: '%s' is framed out of the scene" % [label, control.text])
	for control in scene_controls + hud_controls:
		var rect := control.get_global_rect()
		if not screen.grow(1).encloses(rect):
			failures.append("%s: '%s' is off screen" % [label, control.text])
		if control is Button and rect.size.y < MIN_TAP:
			failures.append("%s: '%s' is only %d px tall" % [label, control.text, rect.size.y])
	var dock := Rect2(0, game.dock_rect.position.y, game.view_size.x, game.dock_rect.size.y)
	if dock.intersects(game.scene_rect.grow(-1)):
		failures.append(label + ": the dock covers the scene")
	var controls := scene_controls + hud_controls
	var hits := []
	for first in controls.size():
		for second in range(first + 1, controls.size()):
			var a := controls[first]
			var b := controls[second]
			if a.is_ancestor_of(b) or b.is_ancestor_of(a):
				continue
			var area := _rendered_rect(a).intersection(_rendered_rect(b)).get_area()
			if area >= 40.0:
				hits.append([a.text, b.text, int(area)])
	if not hits.is_empty():
		failures.append("%s: %s" % [label, hits])

func _collect(parent: Node, controls: Array[Control]) -> void:
	for child in parent.get_children():
		if (child is Label or child is Button) and child.is_visible_in_tree() and not child.text.is_empty():
			controls.append(child)
		_collect(child, controls)

func _rendered_rect(control: Control) -> Rect2:
	var rect := control.get_global_rect()
	if control is Button:
		return rect
	var zoom := control.get_global_transform().get_scale().x
	var font := control.get_theme_font("font")
	var font_size := control.get_theme_font_size("font_size")
	var label := control as Label
	var width := rect.size.x / zoom if label.autowrap_mode != TextServer.AUTOWRAP_OFF else -1.0
	var shape := font.get_multiline_string_size(label.text, label.horizontal_alignment, width, font_size) * zoom
	shape.x = minf(shape.x, rect.size.x)
	shape.y = minf(shape.y, rect.size.y)
	if label.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER:
		rect.position.x += (rect.size.x - shape.x) * 0.5
	elif label.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT:
		rect.position.x += rect.size.x - shape.x
	if label.vertical_alignment == VERTICAL_ALIGNMENT_CENTER:
		rect.position.y += (rect.size.y - shape.y) * 0.5
	rect.size = shape
	return rect
