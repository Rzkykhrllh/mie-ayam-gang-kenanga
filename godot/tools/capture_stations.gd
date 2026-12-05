extends SceneTree
# Renders each station in a populated state and saves PNGs for layout review.
# Run with a display: xvfb-run godot --path . --script tools/capture_stations.gd -- <out_dir> [width]x[height]

var game
var out_dir := "user://captures"
var screen := Vector2i(1280, 720)
var save_path := "user://kenanga-capture-%s.json" % str(Time.get_ticks_usec())

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		out_dir = args[0]
	if args.size() > 1 and "x" in args[1]:
		screen = Vector2i(int(args[1].get_slice("x", 0)), int(args[1].get_slice("x", 1)))
	DirAccess.make_dir_recursive_absolute(out_dir)
	call_deferred("_run")

func _run() -> void:
	root.size = screen
	await process_frame
	game = load("res://kitchen.tscn").instantiate()
	game.allow_resume = false
	game.save_path = save_path
	root.add_child(game)
	await _settle()
	game.set_process(false)
	game.rebus.set_process(false)
	# Park the pointer on the dock so hover tooltips do not cover the scene.
	root.warp_mouse(Vector2(4, screen.y - 4))
	await _shot("01-pesan-awal")
	game.take_order(0)
	game.go_to(KitchenShift.PESAN)
	await _shot("02-pesan-setelah-catat")
	game.ticket_toggle.pressed.emit()
	await _shot("02b-pesan-tiket-kecil")
	game.ticket_tab.pressed.emit()
	game.shift.elapsed = 65.0
	game.refresh()
	game.go_to(KitchenShift.PESAN)
	await _shot("03-pesan-pelanggan-berikut")
	game.take_order(1)
	game.take_order(2)
	game.shift.activate(0)
	# Rebus: one basket in each phase, two bowls on the tray.
	game.shift.start(0, "Keriting")
	game.shift.start(1, "Kecil")
	game.shift.advance(11.0)
	game.shift.lift(0, 0)
	game.shift.lift(1, 3)
	game.shift.start(0, "Keriting")
	game.shift.pots[0]["at"] = game.shift.elapsed - 4.0
	game.shift.start(1, "Kecil")
	game.shift.pots[1]["at"] = game.shift.elapsed - 10.5
	game.shift.start(2, "Keriting")
	game.shift.pots[2]["at"] = game.shift.elapsed - 16.0
	game.go_to(KitchenShift.REBUS)
	game.rebus.sync()
	await _shot("04-rebus")
	game.rebus.picked_pot = 1
	game.rebus.sync()
	await _shot("05-rebus-saringan-dipilih")
	game.rebus.picked_pot = -1
	game.shift.assign(int(game.shift.bowl_at(0)["id"]))
	game.go_to(KitchenShift.ISIAN)
	await _shot("06-isian-kosong")
	game.apply_item("ayam")
	game.apply_item("pangsit")
	game.apply_item("pangsit")
	game.apply_item("merica")
	await _shot("07-isian-terisi")
	game.go_to(KitchenShift.SAJIKAN)
	game.select_broth("Pisah")
	await _shot("08-sajikan-pisah")
	game.select_broth("Jadi satu")
	await _shot("09-sajikan-campur")
	game.ticket_toggle.pressed.emit()
	await _shot("10-sajikan-tiket-kecil")
	game.ticket_tab.pressed.emit()
	game.select_broth("Pisah")
	game.serve_order()
	await _shot("11-hasil")
	game.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	quit()

func _settle() -> void:
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw

func _shot(name: String) -> void:
	game.queue_redraw()
	if game.rebus:
		game.rebus.queue_redraw()
	await _settle()
	var image := root.get_texture().get_image()
	image.save_png(out_dir.path_join(name + ".png"))
	print("saved ", name)
