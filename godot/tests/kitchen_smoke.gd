extends SceneTree

var game
var failures: Array[String] = []
var save_path := "user://kenanga-kitchen-test-%s.json" % str(Time.get_ticks_usec())

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	game = load("res://kitchen.tscn").instantiate()
	game.save_path = save_path
	game.allow_resume = false
	root.add_child(game)
	await process_frame
	game.backgrounded = false
	game.rebus.backgrounded = false
	expect(game.shift.station == 0 and game.shift.active_order < 0, "Starts at the counter")
	game.go_to(KitchenShift.SAJIKAN)
	game.go_to(KitchenShift.PESAN)
	expect(not game.notice_box.visible, "The empty bowl message clears at the counter")
	game.take_order(0)
	expect(game.shift.station == 1 and game.shift.active_order == 0, "Taking Pak RT's order opens Rebus")
	game.rebus._pick_pot(0)
	game.shift.advance(13.4)
	game.rebus._lift(2)
	await create_timer(1.0).timeout
	expect(game.shift.bowl_at(2).get("kind") == "Keriting", "Cooked noodles land in the selected slot")
	game.rebus._assign_selected()
	expect(game.shift.station == 2 and not game.shift.assigned.is_empty(), "Selecting a cooked bowl opens Isian & Bumbu")
	await drag_to_bowl("Ayam")
	await drag_to_bowl("Pangsit")
	game.apply_item("pangsit", Vector2(0.66, 0.42))
	expect(game.shift.assigned["toppings"].size() == 3, "Dragging and applying toppings puts three pieces in the bowl")
	game.go_to(KitchenShift.ISIAN)
	await drag_to_bowl("Merica")
	expect(game.shift.assigned["spice_steps"] == ["merica"], "Dragging pepper adds one dose at Isian & Bumbu")
	expect(game.bowl_summary(game.shift.assigned) == "Mi keriting · Ayam · 2 pangsit · Merica 1×", "Bowl summary uses the ticket's wording and counts")
	expect(KitchenShift.rupiah(0) == "Rp0" and KitchenShift.rupiah(3840) == "Rp3.840" and KitchenShift.rupiah(1234567) == "Rp1.234.567", "Rupiah amounts use thousands separators")
	game.undo_item()
	expect(game.shift.assigned["spice_steps"].is_empty() and game.shift.assigned["toppings"].size() == 3, "Combined station undo removes the last action")
	await drag_to_bowl("Merica")
	game.save()
	var resumed := KitchenShift.new()
	expect(resumed.restore(RebusSaveSlot.load_shift(save_path)), "Continue loads the full kitchen save")
	expect(resumed.active_order == 0 and resumed.station == KitchenShift.ISIAN, "Save restores active ticket and station")
	expect(resumed.assigned["toppings"].size() == 3 and resumed.assigned["spice_steps"] == ["merica"], "Save restores ingredients and seasoning")
	var prepared_id := int(resumed.assigned["id"])
	for slot in RebusShift.TRAY_CAPACITY:
		resumed.start(slot, "Kecil")
		resumed.lift(slot, slot)
	expect(resumed.choose_bowl(1) and resumed.stock.size() == 4, "A full tray can exchange a bowl")
	expect(resumed.assigned["toppings"].is_empty() and resumed.assigned["kind"] == "Kecil", "The new bowl has its own ingredients")
	var swapped := KitchenShift.new()
	expect(swapped.restore(JSON.parse_string(JSON.stringify(resumed.snapshot()))), "A swap survives save and resume")
	expect(swapped.choose_bowl(1) and int(swapped.assigned["id"]) == prepared_id, "The old bowl uses the vacated slot")
	expect(swapped.assigned["spice_steps"] == ["merica"] and swapped.assigned["toppings"].size() == 3, "The old bowl keeps its ingredients")
	expect(swapped.undo_last_item() and swapped.assigned["spice_steps"].is_empty(), "Undo follows the selected bowl")
	var older_save: Dictionary = RebusSaveSlot.load_shift(save_path)
	older_save["kitchen"].erase("station_version")
	older_save["kitchen"]["station"] = 4
	var migrated := KitchenShift.new()
	expect(migrated.restore(older_save) and migrated.station == KitchenShift.SAJIKAN, "Old five-station saves resume at the right station")
	game.go_to(KitchenShift.SAJIKAN)
	game.select_broth("Pisah")
	game.serve_order()
	expect(game.shift.tickets[0]["result"]["scores"][1] == 100, "Noodles in the ready range get full points")
	expect(not game.notice_box.visible, "The result clears ingredient messages")
	expect(game.shift.tickets[0]["result"].get("score") == 100, "A complete correct bowl earns 100")
	expect(game.shift.total_tips == 4000 and game.shift.active_order < 0, "Tipping is credited once and ticket closes")
	game._finish_result()

	game.shift.advance(55.0)
	game.go_to(KitchenShift.PESAN)
	expect(game.focused_customer == 1, "The next waiting customer appears without a customer list")
	game.take_order(1)
	game.rebus._pick_kind("Kecil")
	game.rebus._pick_pot(1)
	game.shift.advance(11.0)
	var small: Dictionary = game.shift.lift(1, 0)
	expect(not small.is_empty() and game.shift.assign(int(small["id"])), "Mbak Sari can get a different noodle bowl")
	game.go_to(2)
	game.apply_item("ayam")
	game.apply_item("daun")
	game.go_to(KitchenShift.PESAN)
	expect(game.focused_customer == 2, "Already recorded orders do not hold up the counter")
	game.take_order(2)
	expect(game.shift.assigned.is_empty(), "Dimas gets his own empty ticket")
	game.go_to(KitchenShift.ISIAN)
	game.switch_ticket(1)
	expect(game.shift.assigned["toppings"].size() == 2, "Switching back restores Mbak Sari's bowl")
	game.apply_item("kecap")
	game.apply_item("cuka")
	game.go_to(KitchenShift.SAJIKAN)
	game.select_broth("Jadi satu")
	game.serve_order()
	game._finish_result()

	expect(game.shift.active_order == 2 and not game.ticket_empty.visible, "The remaining ticket stays active after service")
	game.rebus._pick_kind("Keriting")
	game.rebus._pick_pot(0)
	game.shift.advance(14.0)
	var curly: Dictionary = game.shift.lift(0, 0)
	expect(not curly.is_empty() and game.shift.assign(int(curly["id"])), "Dimas gets the third bowl")
	game.go_to(2)
	game.apply_item("ayam")
	game.apply_item("pentol")
	game.go_to(KitchenShift.ISIAN)
	game.apply_item("sambal")
	game.apply_item("sambal")
	game.go_to(KitchenShift.SAJIKAN)
	game.select_broth("Pisah")
	game.serve_order()
	game._finish_result()
	expect(game.shift.served_count() == 3 and game.shift.finished(), "Three orders finish the shift")
	expect(is_instance_valid(game.modal) and not game.shift.playing, "End-of-day summary appears")
	game.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	if failures.is_empty():
		print("PASS: all four stations, ingredient and spice drags, save and resume, parallel tickets, serving and end-of-day summary.")
	else:
		for issue in failures:
			push_error(issue)
	quit(failures.size())

func drag_to_bowl(tooltip: String) -> void:
	var source: Button
	for child in game.stage_ui.get_children():
		if child is Button and child.tooltip_text == tooltip:
			source = child
			break
	if not is_instance_valid(source):
		expect(false, "Ingredient source exists: " + tooltip)
		return
	var from := source.get_global_rect().get_center()
	# The cart scene is scaled into the middle column, so convert from scene space.
	var to: Vector2 = game.to_global(Rect2(game.BOWL_DROP).get_center())
	move_mouse(from)
	click_mouse(from, true)
	move_mouse(from - Vector2(0, 38), Vector2(0, -38), true)
	await process_frame
	move_mouse(to, to - from, true)
	await process_frame
	click_mouse(to, false)
	await process_frame

func move_mouse(point: Vector2, movement := Vector2.ZERO, pressed := false) -> void:
	var event := InputEventMouseMotion.new()
	event.position = point
	event.global_position = point
	event.relative = movement
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	root.push_input(event, true)

func click_mouse(point: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = point
	event.global_position = point
	event.button_index = MOUSE_BUTTON_LEFT
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	event.pressed = pressed
	root.push_input(event, true)

func expect(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
