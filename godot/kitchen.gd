extends Node2D

const REBUS := preload("res://rebus.tscn")
const CART := preload("res://cart_view.gd")
const STYLE := preload("res://ui_style.gd")
const STATION_SIGN := preload("res://station_sign.gd")
const DOCK_BACKDROP := preload("res://dock_backdrop.gd")
const TICKET_NOTE := preload("res://ticket_note.gd")
const LADLE := preload("res://assets/gerobak/sendok-kuah.png")
const BOARD := preload("res://assets/gerobak/talenan.webp")
const CHICKEN := preload("res://assets/gerobak/ayam-dadu.webp")
const FOOD := preload("res://assets/mie-dan-topping.png")
const PEOPLE := preload("res://assets/pelanggan.png")
const TOPPING_CELLS := {"pentol": Vector2i(3, 1), "pangsit": Vector2i(0, 2), "daun": Vector2i(1, 2)}
const PANS := {
	"ayam": preload("res://assets/gerobak/wadah-ayam-dadu-tumpuk.webp"),
	"pentol": preload("res://assets/gerobak/wadah-pentol-tumpuk.webp"),
	"pangsit": preload("res://assets/gerobak/wadah-pangsit-tumpuk.webp"),
	"daun": preload("res://assets/gerobak/wadah-daun-bawang-tumpuk.webp"),
}
const BOTTLES := {
	"cuka": preload("res://assets/gerobak/cuka.png"),
	"tomat": preload("res://assets/gerobak/saus-tomat.png"),
	"sambal": preload("res://assets/gerobak/saus-sambal.png"),
	"kecap": preload("res://assets/gerobak/kecap-manis.png"),
	"merica": preload("res://assets/gerobak/merica.png"),
}
const SPICE_COLORS := {
	"cuka": Color("#d0f5ffad"), "tomat": Color("#d72a14"), "sambal": Color("#f55713"),
	"kecap": Color("#4b160c"), "merica": Color("#422614"),
}
const BOTTLE_CONTENT := {
	"cuka": Rect2(140, 105, 230, 832), "tomat": Rect2(140, 90, 234, 847),
	"sambal": Rect2(140, 74, 238, 863), "merica": Rect2(126, 345, 260, 592),
	"kecap": Rect2(125, 53, 265, 884),
}
# Bottles stand in one row on the counter between the last tray and the window post,
# in the order of BOTTLES. Merica, the short shaker, stands on its own beside the board.
const BOTTLE_BOXES := [
	Rect2(880, 386, 44, 159), Rect2(930, 382, 45, 163), Rect2(981, 371, 48, 174),
	Rect2(1035, 375, 51, 170), Rect2(762, 508, 58, 132),
]
# Ingredient trays rest on the lower shelf's top surface. PAN_FOOT is the share of the
# tray art's height down to its lowest painted pixel (wadah-*-tumpuk.webp).
const PAN_SIZE := Vector2(176, 85.25)
const PAN_RIM := 51.0
const PAN_FOOT := 0.952
const PAN_START := 170.0
const PAN_STEP := 205.0
# Lowest painted pixel of each bowl cell in mie-dan-topping.png, as a share of the cell.
const SIDE_BOWL_FOOT := 0.84
const ICONS := preload("res://assets/ikon-ui.png")
const STATION_ICONS := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(1, 1)]
# Landscape phone layout. The cart scene keeps its own 1280-wide coordinates. Each station
# frames the rows it needs, like a camera, and fills the screen above the station dock.
# The order ticket hangs in a column on the right and can be folded into a small tab.
const DOCK_H := 72.0
const EDGE := 14.0
const TICKET_COLUMN := 222.0
const TICKET_TAB := Vector2(206, 52)
const SCENE_BUTTON_H := 60.0
# Scene-space rows (top, bottom) each station keeps in view: Pesan, Rebus, Isian, Sajikan.
const FOCUS := [Vector2(146, 656), Vector2(300, 772), Vector2(322, 786), Vector2(146, 656)]
const INK := Color("#3a2115")
const PAPER := Color("#fff1d2")
const GREEN := Color("#38642e")
const LIME := Color("#edf18b")
const RED := Color("#ad4527")
const BOWL := Rect2(277, 460, 264, 264)
const BOWL_DROP := Rect2(303, 538, 212, 88)
const SERVING_BOWL := Rect2(495, 386, 264, 264)

var shift := KitchenShift.new()
var rebus
var save_path := RebusSaveSlot.PATH
var allow_resume := true
var backgrounded := false
var focused_customer := 0
var arrivals := 1
var checkpoint := 0.0
var active_drag := ""
enum Motion { TOPPING, SPICE, BROTH }
var motion := Motion.SPICE
var flying_piece := Sprite2D.new()
var action_tween: Tween
var motion_progress := 1.0
var stage_ui: Control
var hud: Control
var modal: Control
var clock: Label
var cash: Label
var order_tabs: Array[Button] = []
var nav: Array[Button] = []
var nav_rest_y: Array[float] = []
var notice_box: Panel
var notice_label: Label
var ticket_empty: Label
var ticket_toggle: Button
var ticket_tab: Button
var ticket_column: Panel
var ticket_board: Panel
var ticket_header: Panel
var ticket_drop_outline: Panel
var ticket_notes: Dictionary = {}
var dragged_note: TICKET_NOTE
var note_press := Vector2.ZERO
var note_grab := Vector2.ZERO
var moving_note := false
var ticket_open := true
var overlay_ui: Control
var view_size := Vector2(1280, 720)
var scene_scale := 1.0
var scene_area := Rect2()
var scene_rect := Rect2()
var dock_rect := Rect2()
var notice_timer := 0.0
var paper_panel: StyleBoxFlat
var reset_dialog: ConfirmationDialog

func _ready() -> void:
	view_size = get_viewport().get_visible_rect().size
	dock_rect = Rect2(0, view_size.y - DOCK_H, view_size.x, DOCK_H)
	rebus = REBUS.instantiate()
	rebus.embedded = true
	rebus.shift = shift
	rebus.save_path = save_path
	add_child(rebus)
	rebus.bowl_assigned.connect(func() -> void: go_to(2))
	paper_panel = STYLE.pad(6)
	stage_ui = Control.new()
	stage_ui.theme = rebus.theme
	add_child(stage_ui)
	flying_piece.hide()
	add_child(flying_piece)

	var backdrop_layer := CanvasLayer.new()
	backdrop_layer.layer = -1
	add_child(backdrop_layer)
	var backdrop := ColorRect.new()
	backdrop.color = CART.BROWN
	backdrop.size = view_size
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop_layer.add_child(backdrop)

	var ui_layer := CanvasLayer.new()
	ui_layer.layer = 3
	add_child(ui_layer)
	hud = Control.new()
	hud.theme = rebus.theme
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(hud)
	# The dock blocks input so scene controls framed out of view cannot be tapped.
	var dock_panel: Panel = DOCK_BACKDROP.new()
	dock_panel.position = dock_rect.position
	dock_panel.size = dock_rect.size
	hud.add_child(dock_panel)
	_build_dock()
	_make_ticket()
	_build_overlay()
	reset_dialog = ConfirmationDialog.new()
	reset_dialog.title = "Mulai shift baru?"
	reset_dialog.dialog_text = "Pesanan, tip, dan isi dapur shift ini akan direset."
	reset_dialog.confirmed.connect(_start_new)
	add_child(reset_dialog)
	refresh()
	var saved := RebusSaveSlot.load_shift(save_path) if allow_resume else {}
	if not saved.is_empty():
		_show_resume(saved)

# Frames the station's focus rows inside the space left by the ticket. Wide phones zoom
# in until the focus rows fill the height; short frames centre the scene vertically.
func _frame_station() -> void:
	var scene_top := 0.0 if _open_tickets().is_empty() else ticket_board.get_rect().end.y
	scene_area = Rect2(0, scene_top, view_size.x - (TICKET_COLUMN if ticket_open else 0.0), dock_rect.position.y - scene_top)
	var focus: Vector2 = FOCUS[shift.station]
	var service := shift.station in [KitchenShift.PESAN, KitchenShift.SAJIKAN]
	var scene_height := CART.SERVICE_HEIGHT if service else CART.COOK_HEIGHT
	scene_scale = minf(scene_area.size.x / CART.WIDTH, scene_area.size.y / (focus.y - focus.x))
	var window := scene_area.size.y / scene_scale
	var top := clampf((focus.x + focus.y - window) * 0.5, CART.TOP, maxf(CART.TOP, CART.TOP + scene_height - window))
	if window > scene_height:
		top = CART.TOP - (window - scene_height) * 0.5
	scale = Vector2.ONE * scene_scale
	position = Vector2((scene_area.size.x - CART.WIDTH * scene_scale) * 0.5, scene_area.position.y - top * scene_scale)
	scene_rect = Rect2(position.x, scene_area.position.y, CART.WIDTH * scene_scale, scene_area.size.y).intersection(scene_area)

func _build_overlay() -> void:
	overlay_ui = Control.new()
	overlay_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(overlay_ui)
	# The cash chip tucks under the round clock plate, so it is added first.
	var cash_box := _panel(overlay_ui, Rect2(EDGE + 56, EDGE + 12, 170, 50), STYLE.enamel(false, 14))
	_cash_tin(cash_box, Vector2(26, 11))
	cash = rebus.add_label(cash_box, "", Rect2(62, 2, 104, 42), 20, STYLE.INK)
	var clock_box := _panel(overlay_ui, Rect2(EDGE, EDGE - 2, 74, 74), STYLE.enamel(false, 999))
	clock = rebus.add_label(clock_box, "", Rect2(0, 0, 74, 70), 19, STYLE.COBALT_DARK, HORIZONTAL_ALIGNMENT_CENTER)
	var reset := _flat_button(overlay_ui, "Ulangi", Rect2(EDGE + 238, EDGE + 12, 100, 50), PAPER, _confirm_reset)
	reset.add_theme_font_size_override("font_size", 18)
	var note := STYLE.pad(10)
	note.border_color = STYLE.COBALT
	note.set_border_width_all(2)
	notice_box = _panel(overlay_ui, Rect2(EDGE, 94, 338, 44), note)
	notice_label = rebus.add_label(notice_box, "", Rect2(10, 1, 318, 42), 20, STYLE.INK, HORIZONTAL_ALIGNMENT_CENTER, true)
	notice_label.add_theme_font_override("font", STYLE.hand())
	notice_box.hide()

# A small tin cash box, the kind a gerobak keeps under the counter.
func _cash_tin(parent: Control, at: Vector2) -> void:
	var body: StyleBoxFlat = rebus.make_panel(Color("#c3cad1"), Color("#5b6570"), 2, 5)
	_panel(parent, Rect2(at, Vector2(30, 24)), body)
	_panel(parent, Rect2(at + Vector2(9, 5), Vector2(12, 3)), STYLE.flat(Color("#3c444c"), 2))

# The stations are die-cut stickers on the dark dock panel, in cooking order, each in
# its own bright colour (station_sign.gd, dock_backdrop.gd). Paper is kept for orders,
# so the dock never reads as a list of tickets. The open station is bigger, lifted and
# outlined in yellow, so it stands out without its colour too.
const NAV_LIFT := 4.0

func _build_dock() -> void:
	# Stickers keep a sticker size and gather in the middle on wide screens.
	var gap := 22.0
	var width := minf((view_size.x - EDGE * 2.0 - gap * 3.0) / 4.0, 250.0)
	var height := 48.0
	var left := (view_size.x - width * 4.0 - gap * 3.0) * 0.5
	for index in KitchenShift.STATIONS.size():
		var box := Rect2(left + index * (width + gap), dock_rect.position.y + (DOCK_H - height) * 0.5 - 2.0, width, height)
		var plate: Button = STATION_SIGN.new(STYLE.STATION_COLORS[index], index)
		plate.position = box.position
		plate.size = box.size
		plate.custom_minimum_size = box.size
		plate.pressed.connect(Callable(self, "go_to").bind(index))
		hud.add_child(plate)
		var icon := TextureRect.new()
		icon.texture = _art(ICONS, STATION_ICONS[index], 512)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.position = Vector2(10, 3)
		icon.size = Vector2(42, 42)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		plate.add_child(icon)
		var title := Label.new()
		title.text = KitchenShift.STATIONS[index]
		title.add_theme_font_override("font", STYLE.heavy())
		title.add_theme_font_size_override("font_size", 22)
		title.add_theme_color_override("font_color", STYLE.INK)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		title.position = Vector2(50, 0)
		title.size = Vector2(width - 62, height)
		title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		plate.add_child(title)
		nav.append(plate)
		nav_rest_y.append(box.position.y)

# What waits at a station, in a few handwritten words. `urgent` asks the player to come.
func station_status(index: int) -> Dictionary:
	if index == shift.station:
		return {"text": "kamu di sini", "urgent": false}
	match index:
		KitchenShift.PESAN:
			var waiting := 0
			for order in shift.recipes.size():
				if shift.can_take(order) and float(shift.tickets[order]["taken"]) < 0.0:
					waiting += 1
			return {"text": "%d antre" % waiting, "urgent": true} if waiting > 0 else {"text": "belum ada tamu", "urgent": false}
		KitchenShift.REBUS:
			var ready := 0
			var late := 0
			var boiling := 0
			for pot in shift.pots.size():
				if shift.pots[pot].is_empty():
					continue
				var amount := shift.ratio(pot)
				if amount > RebusShift.OVER_AT:
					late += 1
				elif amount >= RebusShift.READY_AT:
					ready += 1
				else:
					boiling += 1
			if late > 0:
				return {"text": "%d kelewat" % late, "urgent": true}
			if ready > 0:
				return {"text": "%d siap angkat" % ready, "urgent": true}
			return {"text": "%d direbus" % boiling, "urgent": false} if boiling > 0 else {"text": "saringan kosong", "urgent": false}
		KitchenShift.ISIAN:
			if shift.active_order < 0:
				return {"text": "belum ada tiket", "urgent": false}
			return {"text": "belum ada mangkuk", "urgent": false} if shift.assigned.is_empty() else {"text": "mangkuk siap diisi", "urgent": false}
		_:
			if shift.assigned.is_empty():
				return {"text": "belum ada mangkuk", "urgent": false}
			return {"text": "untuk " + _short_name(shift.active_order), "urgent": false}

# Until the dock has badges, what waits at a station is shown when hovering its plate.
func _update_nav_status() -> void:
	for index in nav.size():
		nav[index].tooltip_text = "%s: %s" % [KitchenShift.STATIONS[index], station_status(index)["text"]]

# A big tappable button that lives in the scene, next to the thing it acts on.
func _scene_button(text: String, box: Rect2, fill: Color, action: Callable, ink := INK) -> Button:
	var button := _flat_button(stage_ui, text, box, fill, action, ink)
	button.add_theme_font_size_override("font_size", 23)
	return button

func _process(delta: float) -> void:
	if backgrounded or is_instance_valid(modal):
		return
	if notice_timer > 0.0:
		notice_timer -= delta
		if notice_timer <= 0.0:
			notice_box.hide()
	if not shift.playing:
		return
	if shift.finished():
		_show_summary()
		return
	shift.advance(delta)
	checkpoint += delta
	if checkpoint >= 2.0:
		checkpoint = 0.0
		save()
	var waiting := _arrived()
	if waiting != arrivals and not get_viewport().gui_is_dragging():
		arrivals = waiting
		if shift.station == 0:
			refresh()
	update_clock()
	_update_nav_status()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		backgrounded = true
		if is_node_ready():
			_cancel_note_drag()
		if is_node_ready() and shift.playing and not is_instance_valid(modal):
			save()
	elif what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		backgrounded = false
	elif what == NOTIFICATION_DRAG_END:
		active_drag = ""
		queue_redraw()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready():
		if shift.playing and not is_instance_valid(modal):
			save()

func go_to(index: int) -> void:
	if not is_node_ready() or is_instance_valid(modal) or index < 0 or index >= KitchenShift.STATIONS.size():
		return
	if rebus.lift_running or get_viewport().gui_is_dragging():
		return
	if shift.station != index:
		_stop_motion()
		notice_box.hide()
	shift.station = index
	if index == 1:
		shift.playing = true
	refresh()
	if shift.playing:
		save()

func take_order(index: int) -> void:
	if shift.take_order(index):
		go_to(1)
		show_notice("Tiket %s masuk." % shift.recipes[index]["name"])

func switch_ticket(index: int, release_rect := Rect2()) -> void:
	if rebus.lift_running or get_viewport().gui_is_dragging():
		return
	var vacated_spot := Vector2(-1, -1)
	var source: TICKET_NOTE = ticket_notes.get(index)
	var previous: TICKET_NOTE = ticket_notes.get(shift.active_order)
	var previous_rect := Rect2()
	if source and previous and source != previous:
		vacated_spot = _note_board_spot(source.position, previous.paper_size(false))
		if previous.visible:
			previous_rect = previous.visual_rect()
	if shift.dock_ticket(index, vacated_spot):
		if source:
			source.finish_motion()
		if previous and previous != source:
			previous.finish_motion()
		ticket_open = true
		notice_box.hide()
		_stop_motion()
		rebus.selected_bowl = -1
		refresh()
		if source and release_rect.has_area():
			source.glide_from(release_rect, true)
			if previous and previous_rect.has_area():
				previous.glide_from(previous_rect)
		save()

func _stop_motion() -> void:
	flying_piece.hide()
	if action_tween and action_tween.is_valid():
		action_tween.kill()
		motion_progress = 1.0

func refresh() -> void:
	_frame_station()
	rebus.visible = shift.station == 1
	if rebus.visible:
		rebus.sync()
	for index in nav.size():
		nav[index].set_pressed_no_signal(index == shift.station)
		nav[index].position.y = nav_rest_y[index] - (NAV_LIFT if index == shift.station else 0.0)
	_update_nav_status()
	for child in stage_ui.get_children():
		stage_ui.remove_child(child)
		child.queue_free()
	if shift.station == KitchenShift.PESAN:
		_build_counter()
	elif shift.station != KitchenShift.REBUS:
		_build_prep()
	_update_ticket()
	update_clock()
	queue_redraw()

func update_clock() -> void:
	var minutes := int(shift.elapsed) * 2
	clock.text = "%02d.%02d" % [11 + int(float(minutes) / 60.0), minutes % 60]
	cash.text = KitchenShift.rupiah(shift.total_tips)

func _arrived() -> int:
	return shift.recipes.filter(func(recipe: Dictionary) -> bool: return shift.elapsed >= float(recipe["at"])).size()

func _panel(parent: Node, box: Rect2, style: StyleBoxFlat) -> Panel:
	var panel := Panel.new()
	panel.position = box.position
	panel.size = box.size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", style)
	parent.add_child(panel)
	return panel

func _flat_button(parent: Node, text: String, box: Rect2, fill: Color, action: Callable, ink := INK) -> Button:
	# Every visible button is an enamel plate; GREEN asks for the cobalt (primary) plate.
	var button: Button = rebus.add_button(parent, text, box, fill, action, ink)
	button.add_theme_font_size_override("font_size", 20)
	STYLE.enamel_button(button, fill == GREEN, 16 if box.size.y < 56 else 999)
	return button

func _make_ticket() -> void:
	var column_x := view_size.x - TICKET_COLUMN
	ticket_header = _panel(hud, Rect2(0, 0, view_size.x, 150), STYLE.flat(STYLE.WOOD))
	var wood := AtlasTexture.new()
	wood.atlas = CART.FRAME
	wood.region = Rect2(CART.FRAME.get_width() * 0.1, CART.FRAME.get_height() * 0.72, CART.FRAME.get_width() * 0.25, CART.FRAME.get_height() * 0.075)
	wood.filter_clip = true
	var wood_face := _add_sprite(ticket_header, wood, Rect2(Vector2.ZERO, ticket_header.size))
	wood_face.stretch_mode = TextureRect.STRETCH_SCALE
	_panel(ticket_header, Rect2(Vector2.ZERO, ticket_header.size), STYLE.flat(Color("#4f2b1766")))
	_panel(ticket_header, Rect2(0, ticket_header.size.y - 3, ticket_header.size.x, 3), STYLE.flat(STYLE.WOOD_DARK))
	ticket_board = _panel(hud, Rect2(476, 8, column_x - 490, 142), STYLE.flat(Color.TRANSPARENT))
	ticket_column = _panel(hud, Rect2(column_x, 0, TICKET_COLUMN, dock_rect.position.y), STYLE.flat(STYLE.WOOD))
	ticket_column.mouse_filter = Control.MOUSE_FILTER_STOP
	ticket_empty = rebus.add_label(ticket_column, "Taruh nota di sini", Rect2(16, 72, TICKET_COLUMN - 32, 65), 21, STYLE.PAD, HORIZONTAL_ALIGNMENT_CENTER, true)
	ticket_empty.add_theme_font_override("font", STYLE.hand())
	ticket_toggle = _flat_button(ticket_column, "–", Rect2(TICKET_COLUMN - 52, 10, 40, 44), PAPER, _toggle_ticket)
	ticket_toggle.name = "TicketToggle"
	ticket_toggle.tooltip_text = "Kecilkan tiket"
	ticket_tab = _flat_button(hud, "", Rect2(view_size.x - EDGE - TICKET_TAB.x, 0, TICKET_TAB.x, TICKET_TAB.y), PAPER, _toggle_ticket)
	ticket_tab.name = "TicketTab"
	ticket_tab.add_theme_font_size_override("font_size", 18)
	ticket_tab.clip_text = true
	var outline := STYLE.flat(Color("#ffe8aa20"), 4)
	outline.border_color = Color("#ffe4a4")
	outline.set_border_width_all(2)
	ticket_drop_outline = _panel(hud, Rect2(), outline)
	ticket_drop_outline.z_index = 3200
	ticket_drop_outline.hide()

func _toggle_ticket() -> void:
	ticket_open = not ticket_open
	refresh()

func _note_rows(recipe: Dictionary) -> Array[Dictionary]:
	var rows: Array[Dictionary] = [_note_row(rebus.bowl_art(recipe["kind"]), "Mi " + str(recipe["kind"]).to_lower())]
	for id: String in recipe["toppings"]:
		var art: Texture2D = CHICKEN if id == "ayam" else _art(FOOD, TOPPING_CELLS[id], 362)
		rows.append(_note_row(art, KitchenShift.TOPPINGS[id], int(recipe["toppings"][id])))
	for id: String in recipe["spice"]:
		var bottle := AtlasTexture.new()
		bottle.atlas = BOTTLES[id]
		bottle.region = BOTTLE_CONTENT[id]
		rows.append(_note_row(bottle, KitchenShift.SPICES[id], int(recipe["spice"][id])))
	var broth_art: Texture2D = _art(FOOD, Vector2i(2, 2), 362) if recipe["broth"] == "Pisah" else rebus.bowl_art(recipe["kind"], true)
	rows.append(_note_row(broth_art, "Kuah " + str(recipe["broth"]).to_lower()))
	return rows

func _note_row(art: Texture2D, text: String, count := 0) -> Dictionary:
	return {"art": art, "text": text, "count": count}

func _update_ticket() -> void:
	var recorded := _open_tickets()
	for index: int in ticket_notes.keys():
		if not recorded.has(index):
			var old_note: TICKET_NOTE = ticket_notes[index]
			if old_note == dragged_note:
				_cancel_note_drag()
			hud.remove_child(old_note)
			old_note.queue_free()
			ticket_notes.erase(index)
	for index in recorded:
		if not ticket_notes.has(index):
			var recipe: Dictionary = shift.recipes[index]
			var new_note := TICKET_NOTE.new()
			new_note.order = index
			new_note.title = "#%d %s" % [index + 1, recipe["name"]]
			new_note.rows = _note_rows(recipe)
			new_note.tooltip_text = "Nota " + str(recipe["name"])
			new_note.pressed.connect(switch_ticket.bind(index))
			hud.add_child(new_note)
			ticket_notes[index] = new_note
		var note: TICKET_NOTE = ticket_notes[index]
		if note != dragged_note:
			_place_note(note)
	ticket_board.visible = not recorded.is_empty()
	ticket_header.visible = ticket_board.visible
	ticket_column.visible = ticket_open
	ticket_tab.visible = not ticket_open
	ticket_empty.visible = shift.active_order < 0
	ticket_empty.text = "Belum ada tiket. Catat pesanan di Pesan." if recorded.is_empty() else "Taruh nota di sini"
	var active: TICKET_NOTE = ticket_notes.get(shift.active_order)
	ticket_tab.text = "▾  " + (active.title if active else "Tiket")

func _place_note(note: TICKET_NOTE) -> void:
	var large: bool = note.order == shift.active_order
	note.present(large)
	note.visible = not large or ticket_open
	if large:
		note.position = _note_right_position()
		note.z_index = 3100
	else:
		var room := _note_board_room(note.size)
		note.position = room.position + room.size * shift.ticket_position(note.order)
		note.z_index = shift.ticket_layer(note.order)

func _note_right_position() -> Vector2:
	return ticket_column.position + Vector2(12, 65)

func _show_note_target(pointer: Vector2) -> void:
	var target: Control = ticket_column if ticket_open else ticket_tab
	var valid := dragged_note.order != shift.active_order and target.get_rect().has_point(pointer)
	ticket_drop_outline.visible = valid
	if valid:
		var box := Rect2(_note_right_position(), dragged_note.paper_size(true)) if ticket_open else ticket_tab.get_rect()
		ticket_drop_outline.position = box.position - Vector2(3, 3)
		ticket_drop_outline.size = box.size + Vector2(6, 6)

func _note_board_room(note_size: Vector2) -> Rect2:
	var board := ticket_board.get_rect().grow(-8)
	return Rect2(board.position, (board.size - note_size).max(Vector2.ZERO))

func _note_board_spot(point: Vector2, note_size: Vector2) -> Vector2:
	var room := _note_board_room(note_size)
	return ((point - room.position) / room.size.max(Vector2.ONE)).clamp(Vector2.ZERO, Vector2.ONE)

func _input(event: InputEvent) -> void:
	if not is_instance_valid(ticket_board):
		return
	if event is InputEventMouseMotion and is_instance_valid(dragged_note):
		if not moving_note and event.position.distance_to(note_press) >= 6.0:
			moving_note = true
			dragged_note.z_index = 3500
			dragged_note.set_lifted(true)
		if moving_note:
			dragged_note.position = event.position - note_grab * dragged_note.size
			_show_note_target(event.position)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_begin_note_drag(event.position)
		elif is_instance_valid(dragged_note):
			get_viewport().set_input_as_handled()
			_end_note_drag(event.position)

func _begin_note_drag(pointer: Vector2) -> void:
	if is_instance_valid(modal) or reset_dialog.visible or rebus.lift_running or get_viewport().gui_is_dragging():
		return
	for note: TICKET_NOTE in ticket_notes.values():
		if note.visible and note.visual_rect().has_point(pointer) and (dragged_note == null or note.z_index >= dragged_note.z_index):
			dragged_note = note
	if dragged_note == null:
		return
	note_press = pointer
	var visible_rect := dragged_note.visual_rect()
	note_grab = (pointer - visible_rect.position) / visible_rect.size
	dragged_note.finish_motion()
	moving_note = false
	get_viewport().set_input_as_handled()

func _end_note_drag(pointer: Vector2) -> void:
	var note := dragged_note
	var moved := moving_note
	var release_rect := Rect2(pointer - note_grab * note.size, note.size)
	_cancel_note_drag()
	if not moved or is_instance_valid(modal):
		return
	var right: Control = ticket_column if ticket_open else ticket_tab
	if note.order != shift.active_order and right.get_rect().has_point(pointer):
		switch_ticket(note.order, release_rect)
	elif ticket_board.get_rect().has_point(pointer):
		if note.order == shift.active_order:
			shift.undock_ticket()
			_stop_motion()
			rebus.selected_bowl = -1
			notice_box.hide()
		note.present(false)
		var origin: Vector2 = pointer - note_grab * note.size
		shift.place_ticket(note.order, _note_board_spot(origin, note.size))
		refresh()
		note.glide_from(release_rect, true)
		save()
	else:
		note.glide_from(release_rect, true)

func _cancel_note_drag() -> void:
	if not is_instance_valid(dragged_note):
		return
	var note := dragged_note
	dragged_note = null
	moving_note = false
	ticket_drop_outline.hide()
	note.set_lifted(false)
	_place_note(note)

# Last word of a customer's name, short enough for the pad footer: "Mbak Sari" -> "Sari".
func _short_name(order: int) -> String:
	var words := str(shift.recipes[order]["name"]).split(" ")
	return words[words.size() - 1]

func _build_counter() -> void:
	focused_customer = -1
	for index in shift.recipes.size():
		if shift.can_take(index) and float(shift.tickets[index]["taken"]) < 0.0:
			focused_customer = index
			break
	if focused_customer < 0:
		return
	var recipe: Dictionary = shift.recipes[focused_customer]
	# Speech bubble beside the customer, in scene space, with the action inside it.
	var bubble := _panel(stage_ui, Rect2(828, 160, 400, 278), rebus.make_panel(STYLE.ENAMEL, STYLE.INK, 3, 24))
	_bubble_tail(bubble)
	var name_label: Label = rebus.add_label(bubble, recipe["name"], Rect2(20, 10, 360, 32), 22, STYLE.COBALT)
	name_label.add_theme_font_override("font", STYLE.hand())
	rebus.add_label(bubble, recipe["line"], Rect2(20, 42, 360, 150), 25, STYLE.INK, HORIZONTAL_ALIGNMENT_LEFT, true)
	_scene_button("Catat pesanan", Rect2(848, 358, 360, SCENE_BUTTON_H), GREEN, Callable(self, "take_order").bind(focused_customer), PAPER)

# The tail is drawn on top of the bubble's left border, so the fill hides that piece of
# border and the outline runs on without a gap: one shape, one outline.
func _bubble_tail(bubble: Panel) -> void:
	var tail := Control.new()
	tail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble.add_child(tail)
	tail.draw.connect(func() -> void:
		var top := Vector2(1.5, 80)
		var tip := Vector2(-42, 128)
		var bottom := Vector2(1.5, 118)
		tail.draw_colored_polygon(PackedVector2Array([Vector2(4, 78), tip, Vector2(4, 120)]), STYLE.ENAMEL)
		tail.draw_polyline(PackedVector2Array([top, tip, bottom]), STYLE.INK, 3.0, true))

func _open_tickets() -> Array[int]:
	var recorded: Array[int] = []
	for index in shift.tickets.size():
		if float(shift.tickets[index]["taken"]) >= 0.0 and shift.tickets[index]["result"].is_empty():
			recorded.append(index)
	return recorded

# Where things rest on the lower shelf's top surface, in scene space.
func _shelf_foot() -> float:
	return CART.TOP + CART.COOK_HEIGHT * 0.485 - CART.SHELF_TOP * 0.45

# Uses the ticket's wording and counts so the bowl can be checked against the ticket.
static func bowl_summary(bowl: Dictionary) -> String:
	var ids: Array = []
	for topping in bowl.get("toppings", []):
		ids.append(topping["id"])
	var parts: Array[String] = ["Mi " + str(bowl.get("kind", "")).to_lower()]
	var toppings := KitchenShift.recipe_text(KitchenShift.count_items(ids), KitchenShift.TOPPINGS)
	var spices := KitchenShift.spice_text(KitchenShift.count_items(bowl.get("spice_steps", [])))
	if toppings.is_empty() and spices.is_empty():
		parts.append("Tambahkan isian dan bumbu sesuai tiket.")
	for text in [toppings, spices]:
		if not text.is_empty():
			parts.append(text)
	return " · ".join(parts)

func _pan_box(center: float) -> Rect2:
	return Rect2(Vector2(center - PAN_SIZE.x * 0.5, _shelf_foot() - PAN_FOOT * PAN_SIZE.y), PAN_SIZE)

func _build_prep() -> void:
	var has_bowl := not shift.assigned.is_empty()
	var serving := shift.station == KitchenShift.SAJIKAN
	var can_choose := not serving and shift.active_order >= 0 and not shift.stock.is_empty()
	if can_choose:
		_scene_button("Ganti mangkuk" if has_bowl else "Pilih mangkuk", Rect2(850, 608, 354, SCENE_BUTTON_H), PAPER, _show_bowls)
	elif not has_bowl:
		if shift.active_order >= 0:
			show_notice("Ambil mangkuk berisi mi dari Rebus dulu.")
		elif _open_tickets().is_empty():
			show_notice("Catat pesanan di Pesan dulu.")
		else:
			show_notice("Seret nota ke kanan dulu.")
	if serving:
		for index in 2:
			var mode: String = ["Jadi satu", "Pisah"][index]
			var fill := GREEN if shift.assigned.get("broth") == mode else PAPER
			var option := _scene_button("Kuah " + mode.to_lower(), Rect2(128, 430 + index * 74, 250, SCENE_BUTTON_H), fill, Callable(self, "select_broth").bind(mode))
			option.disabled = not has_bowl
		var serve_button := _scene_button("Sajikan", Rect2(1000, 560, 190, SCENE_BUTTON_H), GREEN, serve_order, PAPER)
		serve_button.disabled = str(shift.assigned.get("broth", "")).is_empty()
		return
	if has_bowl and shift.can_undo_item():
		_scene_button("Urungkan", Rect2(800, 690, 180, SCENE_BUTTON_H), PAPER, undo_item)
	var next := _scene_button("Ke Sajikan", Rect2(994, 690, 210, SCENE_BUTTON_H), GREEN, Callable(self, "go_to").bind(KitchenShift.SAJIKAN), PAPER)
	next.disabled = not has_bowl
	var target: Button = rebus.add_button(stage_ui, "", BOWL_DROP, Color.TRANSPARENT, func() -> void: pass)
	target.set_drag_forwarding(Callable(), _can_drop, _drop)
	target.disabled = not has_bowl
	var index := 0
	for id: String in PANS:
		var center := PAN_START + index * PAN_STEP
		var box := _pan_box(center)
		# Include the back corners that lean toward the center of the cart.
		var back_x := lerpf(CART.VANISHING_POINT.x, center, CART.depth_scale(box.position.y, box.position.y + PAN_RIM))
		box = box.merge(Rect2(box.position + Vector2(back_x - center, 0), box.size))
		var drag_art: Texture2D = CHICKEN if id == "ayam" else _art(FOOD, TOPPING_CELLS[id], 362)
		_ingredient_source(id, KitchenShift.TOPPINGS[id], box, drag_art, has_bowl)
		var tag := Rect2(center - 68, CART.TOP + CART.COOK_HEIGHT * 0.485 + 7, 136, 32)
		_panel(stage_ui, tag, rebus.make_panel(STYLE.ENAMEL, STYLE.COBALT, 3, 999))
		rebus.add_label(stage_ui, KitchenShift.TOPPINGS[id], tag, 18, STYLE.COBALT_DARK, HORIZONTAL_ALIGNMENT_CENTER)
		index += 1
	index = 0
	for id: String in BOTTLES:
		var art := AtlasTexture.new()
		art.atlas = BOTTLES[id]
		art.region = BOTTLE_CONTENT[id]
		art.filter_clip = true
		var box: Rect2 = BOTTLE_BOXES[index]
		_ingredient_source(id, KitchenShift.SPICES[id], box, art, has_bowl)
		var doses: int = shift.assigned.get("spice_steps", []).count(id)
		if doses > 0:
			var badge := _panel(stage_ui, Rect2(box.get_center().x - 22, box.end.y, 44, 30), rebus.make_panel(STYLE.COBALT, STYLE.ENAMEL, 2, 12))
			var count: Label = rebus.add_label(badge, "×%d" % doses, Rect2(Vector2.ZERO, badge.size), 18, PAPER, HORIZONTAL_ALIGNMENT_CENTER)
			count.mouse_filter = Control.MOUSE_FILTER_IGNORE
		index += 1

func _show_bowls() -> void:
	var hint := "Pilih mi dari loyang." if shift.assigned.is_empty() else "Mangkuk lama dan isinya kembali ke loyang."
	var card := _open_card("Pilih mangkuk", hint)
	for slot in RebusShift.TRAY_CAPACITY:
		var bowl := shift.bowl_at(slot)
		var box := Rect2(24 + (slot % 2) * 275, 132 + floori(slot / 2.0) * 70, 266, 62)
		var label := "%d · Kosong" % (slot + 1)
		if not bowl.is_empty():
			label = "%d · Mi %s
%s" % [slot + 1, bowl["kind"], shift.status(bowl["ratio"])]
		var button := _flat_button(card, label, box, PAPER if bowl.is_empty() else GREEN, _choose_bowl.bind(slot), INK if bowl.is_empty() else PAPER)
		button.disabled = bowl.is_empty()
		button.add_theme_font_size_override("font_size", 17)
		if not bowl.is_empty():
			_add_sprite(button, rebus.bowl_art(bowl["kind"]), Rect2(6, 6, 50, 50))
	_flat_button(card, "Batal", Rect2(213, 271, 164, 44), PAPER, _close_card)

func _choose_bowl(slot: int) -> void:
	if shift.choose_bowl(slot):
		_stop_motion()
		_close_card()
		rebus.selected_bowl = -1
		save()
		refresh()

func _ingredient_source(id: String, label: String, box: Rect2, drag_art: Texture2D, enabled: bool) -> void:
	var button: Button = rebus.add_button(stage_ui, "", box, Color.TRANSPARENT, Callable(self, "apply_item").bind(id))
	for style in ["normal", "pressed", "hover"]:
		button.add_theme_stylebox_override(style, StyleBoxEmpty.new())
	button.mouse_default_cursor_shape = Control.CURSOR_DRAG
	button.tooltip_text = label
	button.disabled = not enabled
	if BOTTLES.has(id):
		_add_sprite(button, drag_art, Rect2(Vector2.ZERO, box.size))
	button.set_drag_forwarding(Callable(self, "_drag_item").bind(button, id, drag_art), Callable(), Callable())

func _drag_item(_position: Vector2, source: Button, id: String, art: Texture2D) -> Variant:
	if shift.assigned.is_empty():
		return null
	active_drag = id
	var preview := Control.new()
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add_sprite(preview, art, Rect2(-47, -71, 94, 94))
	source.set_drag_preview(preview)
	queue_redraw()
	return {"phase": shift.station, "id": id}

func _can_drop(_position: Vector2, data: Variant) -> bool:
	if shift.assigned.is_empty() or not data is Dictionary or int(data.get("phase", -1)) != shift.station:
		return false
	return shift.station == KitchenShift.ISIAN and (KitchenShift.TOPPINGS.has(data.get("id")) or KitchenShift.SPICES.has(data.get("id")))

func _drop(position: Vector2, data: Variant) -> void:
	if _can_drop(position, data):
		var normalized := position / BOWL_DROP.size
		apply_item(data["id"], normalized)

func apply_item(id: String, position := Vector2(-1, -1)) -> void:
	if shift.assigned.is_empty():
		return
	var from_drag := position.x >= 0.0
	if not from_drag:
		var count: int = shift.assigned["toppings"].size()
		position = Vector2(0.28 + 0.21 * (count % 3), 0.35 + 0.18 * (int(float(count) / 3.0) % 2))
	if shift.station != KitchenShift.ISIAN:
		return
	var is_topping := KitchenShift.TOPPINGS.has(id)
	position = position.clamp(Vector2(0.14, 0.18), Vector2(0.86, 0.72))
	var success := shift.add_topping(id, position) if is_topping else shift.add_spice(id)
	if success:
		show_notice("Tambah " + (KitchenShift.TOPPINGS[id] if is_topping else KitchenShift.SPICES[id]))
		save()
		refresh()
		if is_topping:
			var duration := 0.3 if from_drag else 0.5
			_start_motion(Motion.TOPPING, duration)
			flying_piece.texture = CHICKEN if id == "ayam" else _art(FOOD, TOPPING_CELLS[id], 362)
			var source := Vector2(PAN_START + PANS.keys().find(id) * PAN_STEP, _shelf_foot() - 32)
			var target := BOWL_DROP.position + position * BOWL_DROP.size
			var size := 68.0 if id == "ayam" else 55.0
			var move := _move_piece.bind(target if from_drag else source, target, size)
			move.call(0.0)
			action_tween.parallel().tween_method(move, 0.0, 1.0, duration)
		else:
			_start_motion(Motion.SPICE, 0.85)

func _move_piece(progress: float, source: Vector2, target: Vector2, size: float) -> void:
	var t := minf(progress / 0.78, 1.0)
	var bounce := sin(PI * maxf(0.0, progress - 0.78) / 0.22)
	flying_piece.visible = progress < 1.0
	flying_piece.position = source.lerp(target, t)
	flying_piece.position.y -= sin(t * PI) * (26.0 if source == target else 56.0) + bounce * 9.0
	flying_piece.scale = Vector2.ONE * size * (1.0 + sin(t * PI) * 0.24 - bounce * 0.09) / flying_piece.texture.get_size()

func _start_motion(kind: Motion, duration: float) -> void:
	_stop_motion()
	motion = kind
	motion_progress = 0.0
	action_tween = create_tween()
	action_tween.tween_method(_set_motion_progress, 0.0, 1.0, duration)

func _set_motion_progress(value: float) -> void:
	motion_progress = value
	queue_redraw()

func undo_item() -> void:
	if shift.undo_last_item():
		_stop_motion()
		notice_box.hide()
		save()
		refresh()

func select_broth(mode: String) -> void:
	if shift.set_broth(mode):
		_start_motion(Motion.BROTH, 1.65)
		save()
		refresh()

func serve_order() -> void:
	if shift.assigned.is_empty() or str(shift.assigned["broth"]).is_empty():
		return
	var result := shift.serve()
	if result.is_empty():
		return
	_stop_motion()
	shift.station = KitchenShift.PESAN
	save()
	refresh()
	var scores: Array = result["scores"]
	var low: int = int(scores.min())
	var comments := ["Tadi aku sempat nunggu, ya.", "Minya belum pas nih.", "Ada topping yang belum sesuai.", "Racikannya belum pas.", "Kuahnya beda dari yang kupesan."]
	var response: String = "Mantap! Besok mampir lagi, ya." if low >= 70 else comments[scores.find(low)]
	var card := _open_card(str(result["name"]), "%d / 100  ·  Tip %s" % [result["score"], KitchenShift.rupiah(int(result["tip"]))])
	rebus.add_label(card, response, Rect2(30, 136, 530, 62), 20, INK, HORIZONTAL_ALIGNMENT_CENTER, true)
	rebus.add_label(card, "Tunggu %d · Rebus %d · Isian %d · Bumbu %d · Kuah %d" % scores, Rect2(22, 200, 546, 40), 16, STYLE.COBALT, HORIZONTAL_ALIGNMENT_CENTER, true)
	rebus.add_button(card, "Lanjut", Rect2(196, 255, 202, 47), GREEN, _finish_result, PAPER)

func _finish_result() -> void:
	_close_card()
	if shift.finished():
		_show_summary()

func _show_summary() -> void:
	if is_instance_valid(modal):
		return
	shift.playing = false
	save()
	var card := _open_card("Warung Tutup", "%d / %d pesanan tersaji" % [shift.served_count(), shift.recipes.size()])
	rebus.add_label(card, "Total tip " + KitchenShift.rupiah(shift.total_tips), Rect2(15, 155, 560, 69), 30, STYLE.COBALT_DARK, HORIZONTAL_ALIGNMENT_CENTER)
	rebus.add_button(card, "Main Lagi", Rect2(188, 251, 216, 49), GREEN, _start_new, PAPER)

func _show_resume(saved: Dictionary) -> void:
	var card := _open_card("Lanjut shift?", "Pesanan, mangkuk, dan bumbu tersimpan.")
	rebus.add_button(card, "Lanjut", Rect2(73, 230, 201, 54), GREEN, Callable(self, "_load_save").bind(saved), PAPER)
	rebus.add_button(card, "Shift Baru", Rect2(319, 230, 201, 54), PAPER, _start_new)

func _load_save(saved: Dictionary) -> void:
	var recovered := KitchenShift.new()
	_close_card()
	if not recovered.restore(saved):
		show_notice("Save belum bisa dibaca.")
		return
	shift = recovered
	rebus.shift = shift
	if shift.active_order >= 0:
		focused_customer = shift.active_order
	refresh()
	if shift.finished():
		_show_summary()

func _open_card(title: String, subtitle: String) -> Panel:
	_cancel_note_drag()
	notice_box.hide()
	modal = Control.new()
	modal.size = view_size
	modal.z_index = 4000
	modal.theme = rebus.theme
	hud.add_child(modal)
	var shade := ColorRect.new()
	shade.color = Color(0.18, 0.11, 0.06, 0.7)
	shade.size = modal.size
	modal.add_child(shade)
	var panel := Panel.new()
	panel.size = Vector2(590, 325)
	panel.position = ((view_size - panel.size) * 0.5).floor()
	panel.add_theme_stylebox_override("panel", paper_panel)
	modal.add_child(panel)
	STYLE.pad_rules(panel, 82, 34)
	var heading: Label = rebus.add_label(panel, title, Rect2(15, 22, 560, 55), 38, STYLE.COBALT_DARK, HORIZONTAL_ALIGNMENT_CENTER)
	heading.add_theme_font_override("font", STYLE.hand())
	rebus.add_label(panel, subtitle, Rect2(15, 87, 560, 40), 22, STYLE.INK, HORIZONTAL_ALIGNMENT_CENTER)
	return panel

func _close_card() -> void:
	if is_instance_valid(modal):
		modal.queue_free()
		modal = null

func _confirm_reset() -> void:
	if not is_instance_valid(modal) and not rebus.lift_running:
		reset_dialog.popup_centered(Vector2i(420, 175))

func _start_new() -> void:
	_stop_motion()
	notice_box.hide()
	_close_card()
	shift = KitchenShift.new()
	rebus.shift = shift
	rebus.picked_pot = -1
	rebus.selected_bowl = -1
	focused_customer = 0
	arrivals = 1
	checkpoint = 0.0
	refresh()
	save()

func save() -> void:
	RebusSaveSlot.store_shift(shift.snapshot(), save_path)

func show_notice(text: String) -> void:
	notice_label.text = text
	notice_box.show()
	notice_timer = 2.5
	queue_redraw()

func _draw() -> void:
	if not is_instance_valid(paper_panel):
		return
	# Brown matches the backdrop, so a short service bay framed on a tall screen blends in.
	draw_rect(Rect2(0, CART.TOP, CART.WIDTH, CART.COOK_HEIGHT), CART.BROWN)
	if shift.station == KitchenShift.REBUS:
		return
	var prep := shift.station == KitchenShift.ISIAN
	CART.draw_scene(self, CART.ISIAN if prep else CART.LAYANAN)
	if prep:
		CART.draw_shelves(self, CART.ISIAN)
		var index := 0
		for pan: Texture2D in PANS.values():
			var center := PAN_START + index * PAN_STEP
			var rim := _pan_box(center).grow_individual(-3, 0, -3, 0)
			rim.size.y = PAN_RIM
			draw_oval(Vector2(center, _shelf_foot() - 1), Vector2(80, 6), Color("#542d1270"))
			CART.draw_surface(self, pan, rim, [
				Vector3(0, 0.075, 0), Vector3(0.22, 0.075, 19),
				Vector3(0.60, 0.017, PAN_RIM), Vector3(1, 0.017, PAN_SIZE.y),
			])
			index += 1
		for bottle in BOTTLE_BOXES:
			draw_oval(Vector2(bottle.get_center().x + 3, bottle.end.y - 4), Vector2(bottle.size.x * 0.48, 6), Color("#542d1266"))
		CART.draw_surface(self, BOARD, Rect2(92, 534, 604, 176), [
			Vector3(0, 0.117, 0), Vector3(0.82, 0.005, 176), Vector3(1, 0.005, 213),
		])
	else:
		_draw_service()
	if shift.station != KitchenShift.PESAN:
		_draw_prep()

func _draw_service() -> void:
	var customer := focused_customer if shift.station == KitchenShift.PESAN else shift.active_order
	if customer >= 0:
		draw_oval(Vector2(640, 481), Vector2(96, 8), Color("#46251255"))
		draw_texture_rect_region(PEOPLE, Rect2(472, 149, 336, 336), Rect2(customer * 724, 0, 724, 724))

func _draw_prep() -> void:
	var serving := shift.station == KitchenShift.SAJIKAN
	var art_box := SERVING_BOWL if serving else BOWL
	var offset := art_box.position - BOWL.position
	var bowl := shift.assigned
	var foot := art_box.position.y + art_box.size.y * (0.94 if bowl.is_empty() else 0.90)
	draw_oval(Vector2(art_box.get_center().x, foot - 11), Vector2(62, 24), Color("#46251266"))
	if bowl.is_empty():
		draw_texture_rect_region(FOOD, art_box, Rect2(1086, 0, 362, 362))
		return
	var pouring := serving and motion == Motion.BROTH and motion_progress < 1.0
	var mixed: bool = serving and bowl["broth"] == "Jadi satu"
	var fill_amount := smoothstep(0.36, 0.74, motion_progress) if pouring else 1.0
	if not mixed or fill_amount < 1.0:
		_draw_noodles(rebus.bowl_art(bowl["kind"]), art_box.position)
	if mixed:
		_draw_noodles(rebus.bowl_art(bowl["kind"], true), art_box.position, fill_amount)
	if not active_drag.is_empty():
		draw_oval(BOWL_DROP.get_center(), BOWL_DROP.size * 0.5, Color(1.0, 0.90, 0.48, 0.24))
	for i in bowl["toppings"].size():
		var entry: Dictionary = bowl["toppings"][i]
		var id: String = entry["id"]
		var point := BOWL_DROP.position + Vector2(float(entry["x"]), float(entry["y"])) * BOWL_DROP.size + offset
		var size := 68.0 if id == "ayam" else 55.0
		if flying_piece.visible and i == bowl["toppings"].size() - 1:
			continue
		var piece := Rect2(point - Vector2.ONE * size / 2.0, Vector2.ONE * size)
		if id == "ayam":
			draw_texture_rect(CHICKEN, piece, false)
		else:
			draw_texture_rect_region(FOOD, piece, Rect2(Vector2(TOPPING_CELLS[id]) * 362.0, Vector2(362, 362)))
	var doses: Array = bowl["spice_steps"]
	for index in doses.size():
		var progress := motion_progress if motion == Motion.SPICE and index == doses.size() - 1 else 1.0
		if SPICE_COLORS.has(doses[index]):
			_draw_seasoning(doses[index], index, BOWL_DROP.get_center() + offset, progress)
	if serving and bowl["broth"] == "Pisah":
		draw_oval(Vector2(898, 470 + SIDE_BOWL_FOOT * 170 - 4), Vector2(50, 8), Color("#46251266"))
		draw_texture_rect_region(FOOD, Rect2(811, 470, 170, 170), Rect2(724, 724, 362, 362))

		if pouring and motion_progress < 0.6:
			var fill := smoothstep(0.36, 0.6, motion_progress)
			draw_oval(Vector2(896, 543), Vector2(49, 25), Color(0.96, 0.88, 0.8, 1.0 - fill))
	if pouring:
		_draw_ladle(Vector2(898, 540) if bowl["broth"] == "Pisah" else BOWL_DROP.get_center() + offset)

# Project the opening and the wall separately at the front edge of the rim.
func _draw_noodles(sprite: AtlasTexture, origin: Vector2, opacity := 1.0) -> void:
	var tint := Color(1, 1, 1, opacity)
	draw_texture_rect_region(sprite, Rect2(origin + Vector2(0, 34), Vector2(264, 136)), Rect2(0, 0, 627, 420), tint)
	draw_texture_rect_region(sprite, Rect2(origin + Vector2(0, 170), Vector2(264, 102)), Rect2(0, 420, 627, 207), tint)

func _draw_ladle(target: Vector2) -> void:
	var t := motion_progress
	var reach := smoothstep(0.0, 0.23, t) - smoothstep(0.79, 1.0, t)
	var tilt := smoothstep(0.16, 0.46, t) - smoothstep(0.67, 0.89, t)
	var angle := -0.64 * tilt
	var lip := target + Vector2(104 * (1 - reach), -115 - 60 * (1 - reach) + tilt * 17)
	var gold := Color("#f29918")
	var fade := smoothstep(0, 0.12, t) - smoothstep(0.87, 1, t)
	var scale_factor := 0.118
	# Keep the spout fixed while the handle turns.
	draw_set_transform(lip, angle, Vector2.ONE * scale_factor)
	draw_texture(LADLE, Vector2(-88, -469), Color(1, 1, 1, fade))
	var volume := 1.0 - smoothstep(0.32, 0.76, t)
	if volume > 0:
		var center := Vector2(100 + 282 * volume, -11)
		draw_set_transform(lip + center.rotated(angle) * scale_factor, angle, Vector2(1, 0.273))
		draw_circle(Vector2.ZERO, 34 * volume, Color(0.98, 0.58, 0.06, fade), true, -1, true)
		draw_arc(Vector2.ZERO, 30 * volume, 3.4, 4.9, 16, Color(1, 0.9, 0.52, fade), 2, true)
	draw_set_transform(Vector2.ZERO)
	if t > 0.26 and t < 0.84:
		var flow := smoothstep(0.26, 0.39, t) - smoothstep(0.66, 0.84, t)
		var start := lip.lerp(target, smoothstep(0.73, 0.84, t))
		var end := lip.lerp(target, pow(smoothstep(0.26, 0.38, t), 2))
		var neck := lip + Vector2(12 + 26 * volume, -2).rotated(angle)
		if t < 0.74:
			draw_line(neck, lip, gold, 12 * flow, true)
		draw_line(start, end, gold, 11 * flow, true)
		draw_line(start + Vector2(-2, 0), end + Vector2(-2, 0), Color("#ffdf70"), 3 * flow, true)
		draw_circle(end, 5 * flow, gold)
	if t > 0.38 and t < 0.9:
		var wave := fposmod((t - 0.38) * 5.77, 1.0)
		draw_set_transform(target, 0, Vector2(1, 0.34))
		draw_arc(Vector2.ZERO, 6 + wave * 28, 0, TAU, 36, Color(1, 0.93, 0.6, 1 - wave), 3, true)
		draw_set_transform(Vector2.ZERO)

# Rebuild each dose from its saved index so undo and resume show the same marks.
func _draw_seasoning(id: String, index: int, center: Vector2, progress: float) -> void:
	var color: Color = SPICE_COLORS[id]
	var pepper := id == "merica"
	var fraction := smoothstep(0.12, 0.84, progress)
	var tip := center + Vector2(120.0 * fraction - 60.0, -72)
	var path := PackedVector2Array()
	for step in 41:
		var t := minf(step / 40.0, fraction)
		var wave := sin(t * TAU * 2.0 + index * 2.4)
		var point := center + Vector2(t * 120.0 - 60.0, wave * 15.0 + (index % 3) * 7.0 - 10.0)
		if pepper:
			draw_circle(point + Vector2(0, sin(step * 7.8) * 10), 1.9, color, true, -1, true)
		else:
			path.append(point)
		if t >= fraction:
			break
	if path.size() > 1:
		draw_polyline(path, color.darkened(0.4), 8, true)
		draw_polyline(path, color, 6, true)
		draw_polyline(path, Color(1, 1, 0.84, 0.38), 1.5, true)
	if progress >= 1.0:
		return
	var opacity := smoothstep(0.0, 0.12, progress) * (1.0 - smoothstep(0.84, 1.0, progress))
	if pepper:
		tip.y += sin(progress * TAU * 5) * 7
	if fraction > 0.0 and fraction < 1.0:
		if pepper:
			for grain in 14:
				var fall := fposmod(progress * 4 + grain * 0.37, 1.0)
				draw_circle(tip + Vector2(sin(grain * 5.4) * fall * 18, fall * fall * 76), 2, color)
		else:
			draw_line(tip, path[-1], color, 5, true)
	var region: Rect2 = BOTTLE_CONTENT[id]
	var height := 36.0 * region.size.y / region.size.x
	draw_set_transform(tip, -1.88 + (1.0 - opacity) * 0.35)
	draw_texture_rect_region(BOTTLES[id], Rect2(-18, -3, 36, height), region, Color(1, 1, 1, opacity))
	draw_set_transform(Vector2.ZERO)

func _art(texture: Texture2D, cell: Vector2i, cell_size: int) -> AtlasTexture:
	var sprite := AtlasTexture.new()
	sprite.atlas = texture
	sprite.region = Rect2(Vector2(cell * cell_size), Vector2.ONE * cell_size)
	sprite.filter_clip = true
	return sprite

func _add_sprite(parent: Control, art: Texture2D, box: Rect2) -> TextureRect:
	var sprite := TextureRect.new()
	sprite.texture = art
	sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sprite.position = box.position
	sprite.size = box.size
	parent.add_child(sprite)
	return sprite

func draw_oval(center: Vector2, radii: Vector2, color: Color) -> void:
	draw_set_transform(center, 0, Vector2(1, radii.y / radii.x))
	draw_circle(Vector2.ZERO, radii.x, color, true, -1, true)
	draw_set_transform(Vector2.ZERO)
