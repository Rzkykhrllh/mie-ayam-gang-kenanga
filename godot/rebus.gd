extends Node2D

const WARUNG := preload("res://assets/warung-background.png")
const COOKER := preload("res://assets/bak-rebus.png")
const FOOD := preload("res://assets/mie-dan-topping.png")
const ICONS := preload("res://assets/ikon-ui.png")
const INK := Color("#3a2115")
const PAPER := Color("#fff1d2")
const GREEN := Color("#38642e")
const LIME := Color("#edf18b")
const RED := Color("#ad4527")
const SPOTS := [Vector2(263, 277), Vector2(535, 277), Vector2(263, 410), Vector2(535, 410)]
const BOWL_DEST := Vector2(843, 387)

var shift := RebusShift.new()
var picked_kind := "Keriting"
var picked_pot := -1
var selected_bowl := -1
var checkpoint_elapsed := 0.0
var notice_left := 0.0
var lift_running := false
var pending_bowl_id := -1
var backgrounded := false
var save_path := RebusSaveSlot.PATH
var slot_buttons: Array[Button] = []
var slot_labels: Array[Label] = []
var noodle_buttons: Array[Button] = []
var recovered: Dictionary = {}
var theme := Theme.new()
var hint: Label
var count_label: Label
var bowl_state: Label
var ticket_state: Label
var lift_button: Button
var previous_bowl: Button
var next_bowl: Button
var use_bowl: Button
var resume_panel: Control
var reset_dialog: ConfirmationDialog
var cream_style := StyleBoxFlat.new()
var dark_style := StyleBoxFlat.new()
var stripe_style := StyleBoxFlat.new()

@onready var lift_rig: Node2D = $LiftRig
@onready var lift_sprite: Sprite2D = $LiftRig/Basket
@onready var bowl_flight: Sprite2D = $BowlFlight
@onready var animator: AnimationPlayer = $AnimationPlayer

func _ready() -> void:
	theme.default_font_size = 20
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Arial Rounded MT Bold", "Trebuchet MS", "DejaVu Sans"])
	font.font_weight = 700
	theme.default_font = font
	cream_style = make_panel(PAPER, INK, 3, 16)
	dark_style = make_panel(GREEN, INK, 3, 14)
	stripe_style = make_panel(Color("#ffdc76"), Color("#e2ae50"), 1, 11)
	var ui := Control.new()
	ui.theme = theme
	add_child(ui)
	add_label(ui, "Mie Ayam Gang Kenanga", Rect2(30, 13, 390, 39), 25, INK)
	add_label(ui, "Rebus Mi", Rect2(45, 108, 200, 45), 28, PAPER)
	add_label(ui, "PAK RT", Rect2(978, 118, 252, 59), 35, INK, HORIZONTAL_ALIGNMENT_CENTER)
	add_label(ui, "MI", Rect2(1017, 195, 178, 28), 17, INK)
	add_label(ui, "Keriting", Rect2(1017, 219, 190, 36), 26, INK)
	add_label(ui, "TOPPING", Rect2(1017, 286, 176, 24), 16, INK)
	add_label(ui, "Ayam · 2 pangsit", Rect2(1017, 308, 186, 32), 19, INK)
	add_label(ui, "RACIKAN", Rect2(1017, 363, 175, 24), 16, INK)
	add_label(ui, "Merica ringan", Rect2(1017, 385, 186, 31), 20, INK)
	add_label(ui, "KUAH", Rect2(1017, 440, 177, 24), 16, INK)
	add_label(ui, "Pisah", Rect2(1017, 462, 186, 31), 20, INK)
	ticket_state = add_label(ui, "Belum ada mangkuk", Rect2(996, 538, 218, 80), 18, GREEN, HORIZONTAL_ALIGNMENT_CENTER)
	ticket_state.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_label(ui, "Mangkuk Mi", Rect2(737, 260, 214, 40), 22, INK, HORIZONTAL_ALIGNMENT_CENTER)
	count_label = add_label(ui, "0 siap dipakai", Rect2(738, 307, 212, 28), 17, GREEN, HORIZONTAL_ALIGNMENT_CENTER)
	bowl_state = add_label(ui, "Angkat mi untuk isi mangkuk.", Rect2(751, 435, 194, 75), 16, INK, HORIZONTAL_ALIGNMENT_CENTER)
	bowl_state.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for index in RebusShift.SLOT_COUNT:
		var spot: Vector2 = SPOTS[index]
		var slot := add_button(ui, "", Rect2(spot - Vector2(103, 65), Vector2(206, 136)), Color.TRANSPARENT, Callable(self, "_pick_pot").bind(index))
		slot.tooltip_text = "Saringan %d" % (index + 1)
		slot_buttons.append(slot)
		var caption := add_label(ui, "", Rect2(spot + Vector2(-89, 45), Vector2(178, 25)), 15, INK, HORIZONTAL_ALIGNMENT_CENTER)
		slot_labels.append(caption)
	for index in RebusShift.KINDS.size():
		var kind: String = RebusShift.KINDS[index]
		var button := add_button(ui, "Mi " + kind, Rect2(40 + index * 193, 628, 178, 53), PAPER, Callable(self, "_pick_kind").bind(kind))
		button.toggle_mode = true
		noodle_buttons.append(button)
	lift_button = add_button(ui, "Angkat", Rect2(523, 628, 173, 53), RED, _lift, PAPER)
	previous_bowl = add_button(ui, "‹", Rect2(757, 523, 44, 45), PAPER, Callable(self, "_cycle_bowl").bind(-1))
	next_bowl = add_button(ui, "›", Rect2(885, 523, 44, 45), PAPER, Callable(self, "_cycle_bowl").bind(1))
	use_bowl = add_button(ui, "Pakai untuk Pak RT", Rect2(746, 578, 198, 46), GREEN, _assign_selected, PAPER)
	add_button(ui, "Ulangi", Rect2(1127, 15, 111, 37), PAPER, _ask_reset)
	hint = add_label(ui, "", Rect2(49, 573, 656, 43), 17, INK, HORIZONTAL_ALIGNMENT_CENTER)
	reset_dialog = ConfirmationDialog.new()
	reset_dialog.title = "Mulai ulang"
	reset_dialog.dialog_text = "Mulai rebusan baru? Mangkuk dan timer shift ini akan direset."
	reset_dialog.confirmed.connect(_restart)
	add_child(reset_dialog)
	recovered = RebusSaveSlot.load_shift(save_path)
	if not recovered.is_empty():
		_make_resume_panel()
	sync()

func _process(delta: float) -> void:
	if backgrounded or is_instance_valid(resume_panel):
		return
	shift.advance(delta)
	checkpoint_elapsed += delta
	if checkpoint_elapsed >= 1.0 and shift.pots.any(func(pot: Dictionary) -> bool: return not pot.is_empty()):
		checkpoint_elapsed = 0.0
		_save()
	if notice_left > 0.0:
		notice_left -= delta
	sync()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		backgrounded = true
		if is_node_ready() and not is_instance_valid(resume_panel):
			_save_if_started()
	elif what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		backgrounded = false
	elif what == NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready():
		if not is_instance_valid(resume_panel):
			_save_if_started()

func make_panel(color: Color, border: Color, width: int, radius: int) -> StyleBoxFlat:
	var panel := StyleBoxFlat.new()
	panel.bg_color = color
	panel.border_color = border
	panel.set_border_width_all(width)
	panel.set_corner_radius_all(radius)
	return panel

func add_label(parent: Node, text: String, box: Rect2, font_size: int, color: Color, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := Label.new()
	label.text = text
	label.position = box.position
	label.size = box.size
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

func add_button(parent: Node, text: String, box: Rect2, color: Color, action: Callable, ink := INK) -> Button:
	var button := Button.new()
	button.text = text
	button.position = box.position
	button.size = box.size
	button.custom_minimum_size = box.size
	var transparent := color.a == 0.0
	var border := Color.TRANSPARENT if transparent else INK
	button.add_theme_stylebox_override("normal", make_panel(color, border, 2, 12))
	button.add_theme_stylebox_override("hover", make_panel(Color(1, 0.9, 0.48, 0.19) if transparent else color.lightened(0.15), border, 2, 12))
	button.add_theme_stylebox_override("pressed", make_panel(Color(1, 0.88, 0.4, 0.31) if transparent else LIME, border, 2, 12))
	button.add_theme_stylebox_override("disabled", make_panel(color.darkened(0.12), border, 2, 12))
	button.add_theme_stylebox_override("focus", make_panel(Color.TRANSPARENT, Color("#3974a6"), 3, 12))
	button.add_theme_color_override("font_color", ink)
	button.add_theme_color_override("font_hover_color", ink)
	button.add_theme_color_override("font_pressed_color", INK if color == PAPER else ink)
	button.add_theme_color_override("font_disabled_color", ink.lerp(color, 0.52))
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func sync() -> void:
	if not is_instance_valid(lift_button):
		return
	for index in slot_labels.size():
		var pot := shift.pots[index]
		if pot.is_empty():
			slot_labels[index].text = "+ Isi mi"
		else:
			var amount := shift.ratio(index)
			var status := "Rebus" if amount < RebusShift.READY_AT else ("Siap angkat" if amount <= RebusShift.OVER_AT else "Kelewat")
			slot_labels[index].text = "%s · %s" % [pot["kind"], status]
		slot_buttons[index].disabled = lift_running or is_instance_valid(resume_panel)
	for index in noodle_buttons.size():
		noodle_buttons[index].set_pressed_no_signal(picked_kind == RebusShift.KINDS[index])
	lift_button.disabled = lift_running or picked_pot < 0 or is_instance_valid(resume_panel)
	var choices := ready_stock()
	if choices.is_empty():
		selected_bowl = -1
	else:
		selected_bowl = clampi(selected_bowl, 0, choices.size() - 1)
	previous_bowl.disabled = choices.size() < 2
	next_bowl.disabled = choices.size() < 2
	use_bowl.disabled = choices.is_empty() or not shift.assigned.is_empty() or lift_running
	count_label.text = "%d siap dipakai" % choices.size()
	if selected_bowl >= 0:
		var bowl: Dictionary = choices[selected_bowl]
		bowl_state.text = "Mi %s\n%s" % [bowl["kind"], shift.status(bowl["ratio"])]
	else:
		bowl_state.text = "Angkat mi untuk isi mangkuk."
	if shift.assigned.is_empty():
		ticket_state.text = "Belum ada mangkuk"
	else:
		ticket_state.text = "Siap topping\nMi %s · %s" % [shift.assigned["kind"], shift.status(shift.assigned["ratio"])]
	if notice_left <= 0.0:
		hint.text = "Pilih jenis mi, lalu ketuk saringan kosong."
		if picked_pot >= 0:
			hint.text = "Bidik zona hijau, lalu tekan Angkat."
	queue_redraw()

func _draw() -> void:
	draw_texture_rect(WARUNG, Rect2(0, 64, 1280, 656), false)
	draw_rect(Rect2(0, 0, 1280, 66), Color("#a95d36"))
	draw_rect(Rect2(0, 63, 1280, 3), INK)
	draw_style_box(cream_style, Rect2(14, 9, 354, 49))
	draw_style_box(dark_style, Rect2(29, 106, 175, 50))
	draw_texture_rect_region(ICONS, Rect2(211, 94, 70, 70), Rect2(512, 0, 512, 512))
	draw_texture_rect(COOKER, Rect2(34, 143, 703, 416), false)
	draw_style_box(cream_style, Rect2(25, 571, 691, 47))
	draw_style_box(cream_style, Rect2(729, 250, 232, 388))
	draw_style_box(cream_style, Rect2(976, 106, 259, 554))
	draw_style_box(stripe_style, Rect2(1005, 189, 202, 70))
	for line_y in [180, 271, 348, 425, 503]:
		for point_x in range(1004, 1203, 11):
			draw_line(Vector2(point_x, line_y), Vector2(point_x + 6, line_y), Color("#ab8057"), 2)
	for index in RebusShift.SLOT_COUNT:
		var spot: Vector2 = SPOTS[index]
		var pot := shift.pots[index]
		if picked_pot == index and not pot.is_empty():
			draw_arc(spot + Vector2(0, 9), 71, 0, TAU, 48, Color("#faed85"), 4.0, true)
		var slot := Rect2(spot - Vector2(76, 86), Vector2(152, 152))
		draw_food(cell_for(pot.get("kind", ""), true), slot, index % 2 == 1)
		draw_style_box(cream_style, Rect2(spot + Vector2(-90, 43), Vector2(180, 30)))
		if not pot.is_empty():
			var progress := shift.ratio(index)
			var bar := Rect2(spot + Vector2(-75, 76), Vector2(150, 8))
			draw_rect(bar, Color("#e5cc9d"))
			draw_rect(Rect2(bar.position, Vector2(150 * clampf(progress / 1.5, 0.0, 1.0), 8)), Color("#9a641d"))
			draw_rect(Rect2(bar.position + Vector2(83, 0), Vector2(40, 8)), Color("#6e9945"))
			var cursor := bar.position.x + 150 * clampf(progress / 1.5, 0.0, 1.0)
			draw_line(Vector2(cursor, bar.position.y - 2), Vector2(cursor, bar.end.y + 2), INK, 3)
	var choices := ready_stock()
	var preview_cell := Vector2i(3, 0)
	if selected_bowl >= 0 and selected_bowl < choices.size():
		preview_cell = cell_for(choices[selected_bowl]["kind"], false)
	draw_food(preview_cell, Rect2(751, 322, 178, 132), false)

func cell_for(kind: String, basket: bool) -> Vector2i:
	if basket:
		return Vector2i(1 if kind == "Keriting" else (2 if kind == "Kecil" else 0), 0)
	return Vector2i(0 if kind == "Keriting" else 1, 1)

func draw_food(cell: Vector2i, rect: Rect2, flipped: bool) -> void:
	if flipped:
		draw_set_transform(rect.get_center(), 0, Vector2(-1, 1))
		draw_texture_rect_region(FOOD, Rect2(-rect.size * 0.5, rect.size), Rect2(Vector2(cell * 362), Vector2(362, 362)))
		draw_set_transform(Vector2.ZERO)
	else:
		draw_texture_rect_region(FOOD, rect, Rect2(Vector2(cell * 362), Vector2(362, 362)))

func atlas(cell: Vector2i) -> AtlasTexture:
	var texture := AtlasTexture.new()
	texture.atlas = FOOD
	texture.region = Rect2(Vector2(cell * 362), Vector2(362, 362))
	texture.filter_clip = true
	return texture

func ready_stock() -> Array[Dictionary]:
	return shift.stock.filter(func(bowl: Dictionary) -> bool: return int(bowl["id"]) != pending_bowl_id)

func _pick_kind(kind: String) -> void:
	picked_kind = kind
	sync()

func _pick_pot(index: int) -> void:
	if lift_running:
		return
	picked_pot = index
	if shift.start(index, picked_kind):
		show_notice("Mi %s dan sawi masuk saringan %d." % [picked_kind.to_lower(), index + 1])
		_save()
	sync()

func _lift() -> void:
	if lift_running or picked_pot < 0:
		return
	var index := picked_pot
	var portion := shift.lift(index)
	if portion.is_empty():
		return
	picked_pot = -1
	lift_running = true
	pending_bowl_id = int(portion["id"])
	_save()
	lift_rig.position = SPOTS[index]
	lift_sprite.texture = atlas(cell_for(portion["kind"], true))
	lift_sprite.flip_h = index % 2 == 1
	lift_sprite.scale = Vector2.ONE * (152.0 / 362.0)
	lift_rig.show()
	animator.play("angkat")
	sync()
	await animator.animation_finished
	lift_rig.hide()
	bowl_flight.texture = atlas(cell_for(portion["kind"], false))
	bowl_flight.position = SPOTS[index] + Vector2(22, -65)
	bowl_flight.scale = Vector2.ONE * 0.27
	bowl_flight.show()
	var flight := create_tween().set_parallel(true)
	flight.tween_property(bowl_flight, "position", BOWL_DEST, 0.38).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	flight.tween_property(bowl_flight, "scale", Vector2.ONE * 0.43, 0.38).set_trans(Tween.TRANS_BACK)
	await flight.finished
	bowl_flight.hide()
	pending_bowl_id = -1
	selected_bowl = ready_stock().size() - 1
	lift_running = false
	show_notice("Mi masuk mangkuk · " + shift.status(portion["ratio"]))
	sync()

func _cycle_bowl(step: int) -> void:
	var choices := ready_stock()
	if choices.is_empty():
		return
	selected_bowl = posmod(selected_bowl + step, choices.size())
	sync()

func _assign_selected() -> void:
	var choices := ready_stock()
	if selected_bowl >= 0 and selected_bowl < choices.size() and shift.assign(int(choices[selected_bowl]["id"])):
		show_notice("Mangkuk Pak RT siap dibawa ke Topping.")
		_save()
		sync()

func show_notice(text: String) -> void:
	notice_left = 3.0
	hint.text = text

func _save() -> void:
	if not RebusSaveSlot.store_shift(shift.snapshot(), save_path):
		show_notice("Progres belum tersimpan. Penyimpanan akan dicoba lagi.")

func _save_if_started() -> void:
	if shift.next_id > 1 or shift.pots.any(func(pot: Dictionary) -> bool: return not pot.is_empty()):
		_save()

func _ask_reset() -> void:
	if not lift_running:
		reset_dialog.popup_centered(Vector2i(380, 165))

func _restart() -> void:
	shift = RebusShift.new()
	picked_pot = -1
	selected_bowl = -1
	picked_kind = "Keriting"
	_save()
	show_notice("Shift baru dimulai.")
	sync()

func _make_resume_panel() -> void:
	resume_panel = Control.new()
	resume_panel.theme = theme
	resume_panel.z_index = 10
	resume_panel.size = Vector2(1280, 720)
	add_child(resume_panel)
	var overlay := ColorRect.new()
	overlay.color = Color(0.16, 0.1, 0.06, 0.72)
	overlay.size = resume_panel.size
	resume_panel.add_child(overlay)
	var card := Panel.new()
	card.position = Vector2(365, 228)
	card.size = Vector2(550, 238)
	card.add_theme_stylebox_override("panel", cream_style)
	resume_panel.add_child(card)
	add_label(card, "Lanjutkan shift?", Rect2(14, 25, 522, 52), 34, INK, HORIZONTAL_ALIGNMENT_CENTER)
	add_label(card, "Mangkuk dan waktu rebusan tersimpan.", Rect2(14, 86, 522, 36), 19, INK, HORIZONTAL_ALIGNMENT_CENTER)
	var resume := add_button(card, "Lanjut", Rect2(77, 150, 190, 54), GREEN, _resume, PAPER)
	add_button(card, "Shift baru", Rect2(285, 150, 190, 54), PAPER, _fresh)
	resume.grab_focus()

func _resume() -> void:
	var loaded := shift.restore(recovered)
	_close_resume_panel()
	show_notice("Shift dilanjutkan." if loaded else "Save belum bisa dibaca. Shift baru dimulai.")
	sync()

func _fresh() -> void:
	_close_resume_panel()
	_restart()

func _close_resume_panel() -> void:
	resume_panel.queue_free()
	resume_panel = null
	recovered.clear()
