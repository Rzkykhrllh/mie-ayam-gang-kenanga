extends SceneTree
# Runs the kitchen in a window and takes commands from a local agent over TCP.
# Start it through tools/kenanga.py, which also documents every command.
#
# Protocol: one JSON object per line in, one JSON object per line out.
#   {"cmd": "ui"}  ->  {"ok": true, "controls": [...]}
#   {"cmd": "nope"} -> {"ok": false, "error": "..."}
# The bridge listens on 127.0.0.1 only. It handles one request at a time.
#
# Time: the clock starts frozen, so the agent controls the shift with "advance".
# "clock live" lets the game run in real time, also when the window has no focus.

const DEFAULT_PORT := 6510
const DRAG_STEPS := 8

var port := DEFAULT_PORT
var server := TCPServer.new()
var peers: Array[StreamPeerTCP] = []
var buffers: Dictionary = {}
var game
var live := false
var save_path := "user://kenanga-agent-%s.json" % str(Time.get_ticks_usec())

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	for index in args.size():
		if args[index] == "--port" and index + 1 < args.size():
			port = int(args[index + 1])
	var error := server.listen(port, "127.0.0.1")
	if error != OK:
		push_error("agent_bridge: cannot listen on port %d (error %d)" % [port, error])
		quit(1)
		return
	call_deferred("_serve")

func _serve() -> void:
	await _spawn()
	print("agent_bridge: ready on 127.0.0.1:%d" % port)
	while true:
		await process_frame
		_keep_clock()
		if server.is_connection_available():
			var peer := server.take_connection()
			peers.append(peer)
			buffers[peer] = ""
		for peer in peers.duplicate():
			await _poll(peer)

func _poll(peer: StreamPeerTCP) -> void:
	peer.poll()
	if peer.get_status() != StreamPeerTCP.STATUS_CONNECTED:
		peers.erase(peer)
		buffers.erase(peer)
		return
	var available := peer.get_available_bytes()
	if available > 0:
		buffers[peer] += peer.get_utf8_string(available)
	while "\n" in buffers[peer]:
		var line: String = buffers[peer].get_slice("\n", 0)
		buffers[peer] = buffers[peer].substr(line.length() + 1)
		var reply: Dictionary = await _handle(line.strip_edges())
		peer.put_data((JSON.stringify(reply) + "\n").to_utf8_buffer())

func _handle(line: String) -> Dictionary:
	var request: Variant = JSON.parse_string(line)
	if not request is Dictionary or not request.has("cmd"):
		return _fail("expected a JSON object with a \"cmd\" field")
	var cmd := str(request["cmd"])
	match cmd:
		"ping":
			return {"ok": true, "live": live, "size": _size_text()}
		"ui":
			return {"ok": true, "size": _size_text(), "controls": _controls()}
		"state":
			return {"ok": true, "state": _state()}
		"tap":
			var point: Variant = _resolve(request.get("target"))
			if point is String:
				return _fail(point)
			await _tap(point)
			return {"ok": true, "at": _point_text(point)}
		"drag":
			var from: Variant = _resolve(request.get("from"))
			var to: Variant = _resolve(request.get("to"), true)
			if from is String:
				return _fail(from)
			if to is String:
				return _fail(to)
			await _drag(from, to)
			return {"ok": true, "from": _point_text(from), "to": _point_text(to)}
		"shot":
			var path := str(request.get("path", ""))
			if path.is_empty():
				return _fail("shot needs a path")
			return await _shot(path)
		"advance":
			var seconds := float(request.get("seconds", 0.0))
			game.shift.advance(seconds)
			await _sync()
			return {"ok": true, "elapsed": game.shift.elapsed}
		"clock":
			live = str(request.get("mode", "")) == "live"
			_keep_clock()
			return {"ok": true, "live": live}
		"wait":
			var frames := int(request.get("frames", 1))
			for i in maxi(frames, 1):
				await process_frame
			return {"ok": true}
		"eval":
			return _eval(str(request.get("expr", "")))
		"resize":
			var size := Vector2i(int(request.get("width", 1280)), int(request.get("height", 720)))
			root.size = size
			await _spawn()
			return {"ok": true, "size": _size_text()}
		"reset":
			await _spawn()
			return {"ok": true}
		"quit":
			_cleanup()
			quit()
			return {"ok": true}
	return _fail("unknown cmd: " + cmd)

# Builds a fresh game with a throwaway save, so the agent never touches the player's save.
func _spawn() -> void:
	if is_instance_valid(game):
		game.queue_free()
		await process_frame
	game = load("res://kitchen.tscn").instantiate()
	game.allow_resume = false
	game.save_path = save_path
	root.add_child(game)
	await process_frame
	_keep_clock()
	await _sync()

# Frozen: the game skips its own time step. Live: focus loss does not pause the game.
func _keep_clock() -> void:
	if not is_instance_valid(game):
		return
	game.backgrounded = not live
	game.rebus.backgrounded = not live

func _sync() -> void:
	game.refresh()
	game.rebus.sync()
	game.queue_redraw()
	game.rebus.queue_redraw()
	for i in 2:
		await process_frame

# A target is "x,y", "@bowl", or the label of a visible control: an exact match first, then a
# case-insensitive substring. "label#2" picks the second match when labels repeat.
# Drop targets can be disabled buttons, so drag ends allow them.
func _resolve(target: Variant, allow_disabled := false) -> Variant:
	var text := str(target if target != null else "").strip_edges()
	if text.is_empty():
		return "missing target"
	var parts := text.split(",")
	if parts.size() == 2 and parts[0].strip_edges().is_valid_float() and parts[1].strip_edges().is_valid_float():
		return Vector2(float(parts[0]), float(parts[1]))
	if text == "@bowl":
		return game.to_global(Rect2(game.BOWL_DROP).get_center())
	var nth := 1
	var hash := text.rfind("#")
	if hash > 0 and text.substr(hash + 1).is_valid_int():
		nth = int(text.substr(hash + 1))
		text = text.substr(0, hash)
	var controls := _controls()
	var matches := controls.filter(func(entry: Dictionary) -> bool: return entry["label"] == text)
	if matches.is_empty():
		matches = controls.filter(func(entry: Dictionary) -> bool: return entry["label"].to_lower().contains(text.to_lower()))
	if matches.size() < nth or nth < 1:
		return "%d visible controls match %s; wanted #%d" % [matches.size(), text, nth]
	var entry: Dictionary = matches[nth - 1]
	if entry["disabled"] and not allow_disabled:
		return "control is disabled: " + entry["label"]
	return Vector2(entry["center"][0], entry["center"][1])

func _controls() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var screen := root.get_visible_rect()
	for node in root.find_children("*", "Control", true, false):
		var control: Control = node
		if not control.is_visible_in_tree():
			continue
		var interactive := control is BaseButton
		if not interactive and not control is Label:
			continue
		if not interactive and control.get_parent() is BaseButton:
			continue
		var label := _label_of(control)
		if label.is_empty() and not interactive:
			continue
		var rect: Rect2 = control.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, control.size)
		if not rect.intersects(screen):
			continue
		var entry := {
			"kind": control.get_class(),
			"label": label,
			"rect": [roundi(rect.position.x), roundi(rect.position.y), roundi(rect.size.x), roundi(rect.size.y)],
			"center": [roundi(rect.get_center().x), roundi(rect.get_center().y)],
			"disabled": control is BaseButton and control.disabled,
		}
		if control is BaseButton and control.toggle_mode:
			entry["pressed"] = control.button_pressed
		found.append(entry)
	return found

func _label_of(control: Control) -> String:
	if control is Button and not control.text.is_empty():
		return control.text
	if control is Label:
		return control.text
	if not control.tooltip_text.is_empty():
		return control.tooltip_text
	var texts: Array[String] = []
	for child in control.find_children("*", "Label", true, false):
		if not child.text.is_empty():
			texts.append(child.text)
	return " ".join(texts)

func _state() -> Dictionary:
	return {
		"station": KitchenShift.STATIONS[game.shift.station],
		"elapsed": game.shift.elapsed,
		"live": live,
		"modal_open": is_instance_valid(game.modal),
		"ticket_open": game.ticket_open,
		"focused_customer": game.focused_customer,
		"picked_pot": game.rebus.picked_pot,
		"selected_bowl": game.rebus.selected_bowl,
		"shift": game.shift.snapshot(),
	}

func _eval(source: String) -> Dictionary:
	var expression := Expression.new()
	if expression.parse(source) != OK:
		return _fail(expression.get_error_text())
	var result: Variant = expression.execute([], game, false)
	if expression.has_execute_failed():
		return _fail(expression.get_error_text())
	game.refresh()
	game.rebus.sync()
	return {"ok": true, "result": JSON.parse_string(JSON.stringify(result))}

func _tap(point: Vector2) -> void:
	_move(point, Vector2.ZERO, false)
	_button(point, true)
	await process_frame
	_button(point, false)
	for i in 3:
		await process_frame

# Godot starts a GUI drag only after the pointer moves while pressed, so move in steps.
func _drag(from: Vector2, to: Vector2) -> void:
	_move(from, Vector2.ZERO, false)
	_button(from, true)
	await process_frame
	var last := from
	for step in range(1, DRAG_STEPS + 1):
		var point := from.lerp(to, float(step) / DRAG_STEPS)
		_move(point, point - last, true)
		last = point
		await process_frame
	_button(to, false)
	for i in 3:
		await process_frame

func _move(point: Vector2, relative: Vector2, pressed: bool) -> void:
	var event := InputEventMouseMotion.new()
	event.position = point
	event.global_position = point
	event.relative = relative
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	root.push_input(event, true)

func _button(point: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = point
	event.global_position = point
	event.button_index = MOUSE_BUTTON_LEFT
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	event.pressed = pressed
	root.push_input(event, true)

# Saves the frame at the game's own coordinate size, so pixels match tap coordinates.
func _shot(path: String) -> Dictionary:
	await _sync()
	# macOS skips drawing for a hidden or covered window, so draw this frame on demand.
	RenderingServer.force_draw(false)
	var image := root.get_texture().get_image()
	var size := Vector2i(root.get_visible_rect().size)
	if image.get_size() != size:
		image.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var error := image.save_png(path)
	if error != OK:
		return _fail("cannot save %s (error %d)" % [path, error])
	return {"ok": true, "path": path, "size": _size_text()}

func _size_text() -> String:
	var size := root.get_visible_rect().size
	return "%dx%d" % [size.x, size.y]

func _point_text(point: Vector2) -> String:
	return "%d,%d" % [roundi(point.x), roundi(point.y)]

func _fail(message: String) -> Dictionary:
	return {"ok": false, "error": message}

func _cleanup() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
