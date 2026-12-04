extends SceneTree

var failures: Array[String] = []
var test_path := "user://kenanga-test-%s.json" % str(Time.get_ticks_usec())

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var model := RebusShift.new()
	_expect(model.pots.size() == 4, "Four baskets")
	_expect(model.start(0, "Keriting"), "Start curly noodles")
	_expect(not model.start(0, "Kecil"), "Prevent double-fill")
	model.advance(1.5)
	_expect(model.start(1, "Kecil"), "Start thin noodles independently")
	model.advance(9.5)
	_expect(is_equal_approx(model.ratio(0), 1.0), "First pot reaches ideal point")
	_expect(model.ratio(1) < model.ratio(0), "Second pot keeps its own timer")
	var noodle := model.lift(0)
	_expect(noodle.get("kind") == "Keriting" and model.pots[0].is_empty(), "Transfer noodles into stock")
	_expect(model.assign(1), "Assign stock to the order")
	_expect(not model.assign(1), "Prevent double assignment")
	_expect(RebusSaveSlot.store_shift(model.snapshot(), test_path), "Write save to device storage")
	_expect(RebusSaveSlot.store_shift(model.snapshot(), test_path), "Replace existing checkpoint")
	var restored := RebusShift.new()
	_expect(restored.restore(RebusSaveSlot.load_shift(test_path)), "Restore saved shift")
	_expect(is_equal_approx(restored.ratio(1), model.ratio(1)), "Restore the timer without advancing it")
	_expect(restored.assigned.get("kind") == "Keriting", "Restore active bowl")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))

	var scene = load("res://rebus.tscn").instantiate()
	scene.save_path = test_path
	root.add_child(scene)
	await process_frame
	scene.backgrounded = false
	scene._pick_pot(0)
	_expect(scene.shift.pots[0].get("kind") == "Keriting", "Scene starts cooking")
	scene.shift.advance(10.5)
	scene._lift()
	await create_timer(1.6).timeout
	_expect(not scene.lift_running and scene.ready_stock().size() == 1, "Lift timeline and bowl transfer complete")
	scene._assign_selected()
	_expect(scene.shift.assigned.get("kind") == "Keriting", "Scene selects the completed bowl")
	scene.queue_free()
	await process_frame
	var reloaded = load("res://rebus.tscn").instantiate()
	reloaded.save_path = test_path
	root.add_child(reloaded)
	await process_frame
	_expect(is_instance_valid(reloaded.resume_panel), "Returning player sees Continue")
	reloaded._resume()
	_expect(reloaded.shift.assigned.get("kind") == "Keriting", "Continue returns player to saved bowl")
	reloaded.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))

	if failures.is_empty():
		print("PASS: four independent baskets, stock, lift timeline, checkpoint and Continue.")
	else:
		for failure in failures:
			push_error(failure)
	quit(failures.size())

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
