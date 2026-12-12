extends Node2D

signal bowl_assigned

const CART := preload("res://cart_view.gd")
const STRAINERS := preload("res://assets/gerobak/saringan.png")
const BOWLS := preload("res://assets/gerobak/mangkuk-mi.png")
const VAT := preload("res://assets/gerobak/bak-rebus.webp")
const TRAY := preload("res://assets/gerobak/loyang-mangkuk.webp")
const COOK_STATION := preload("res://assets/meja-rebus.png")
const FOOD := preload("res://assets/mie-dan-topping.png")
const NOODLE_ICONS := preload("res://assets/ikon-jenis-mi.png")
const ICONS := preload("res://assets/ikon-ui.png")
const STYLE := preload("res://ui_style.gd")
const INK := Color("#3a2115")
const PAPER := Color("#fff1d2")
const GREEN := Color("#38642e")
const LIME := Color("#edf18b")
const RED := Color("#ad4527")
# Status capsule on an 8 px grid: padding, label, gap, bar, padding.
const CAPSULE_PAD := 8.0
const CAPSULE_LABEL_H := 22.0
const CAPSULE_GAP := 6.0
const CAPSULE_BAR_H := 12.0
const CAPSULE_WIDTH := 80.0
const CAPSULE_TAIL := 10.0
# The bottom rim is thicker so the plate reads as raised; the bar keeps 8 px above it.
const CAPSULE_RIM := 3.0
# Status tint for a ready plate. Rim, ink and the plate itself come from ui_style.gd.
# An overcooked plate is solid pen red with cream letters, so it stands out from its neighbour.
const ENAMEL_READY := Color("#fbe3a0")
# The two front rims share a baseline. Project all positions from that plane.
const VAT_RECT := Rect2(158, 490, 622, 228)
const TRAY_RECT := Rect2(801, 490, 353, 228)
const SPOTS := [Vector2(223, 378), Vector2(529, 378), Vector2(231, 461), Vector2(520, 461)]
const TRAY_SLOTS := [Vector2(790, 406), Vector2(896, 406), Vector2(786, 495), Vector2(912, 495)]
const NOODLE_PILES := [Rect2(72, 608, 112, 77), Rect2(197, 607, 114, 77)]
# Cart mode: the noodle piles rest on the lower shelf's top surface. The bundle of thin
# noodles is drawn rotated so it lies along the shelf instead of standing on one end.
const PILE_SIZE := 166.0
const PILE_X := [0.30, 0.58]
const PILE_TILT := [0.0, 20.0]
# Distance from the art's centre to its lowest painted pixel, as a share of its size,
# measured from ikon-jenis-mi.png (after the tilt for the thin noodles).
const PILE_FOOT := [0.361, 0.225]

var shift := RebusShift.new()
var embedded := false
var picked_kind := "Keriting"
var picked_pot := -1
var selected_bowl := -1
var tray_buttons: Array[Button] = []
var checkpoint_elapsed := 0.0
var notice_left := 0.0
var lift_running := false
var pending_bowl_id := -1
var drag_kind := ""
var dragged_pot := -1
var drag_ratio := 0.0
var drag_seconds := 0.0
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
var use_bowl: Button
var resume_panel: Control
var reset_dialog: ConfirmationDialog
var cream_style := StyleBoxFlat.new()
var dark_style := StyleBoxFlat.new()
var stripe_style := StyleBoxFlat.new()
var over_style := StyleBoxFlat.new()
var bar_track_style := StyleBoxFlat.new()
var bar_frame_style := StyleBoxFlat.new()
var bar_pin_style := StyleBoxFlat.new()
var plate_style := StyleBoxFlat.new()
var plate_ready_style := StyleBoxFlat.new()
var plate_over_style := StyleBoxFlat.new()
var plate_shadow_style := StyleBoxFlat.new()

@onready var lift_rig: Node2D = $LiftRig
@onready var lift_sprite: Sprite2D = $LiftRig/Basket
@onready var bowl_flight: Sprite2D = $BowlFlight
@onready var animator: AnimationPlayer = $AnimationPlayer

func _ready() -> void:
	theme.default_font_size = 20
	theme.default_font = STYLE.heavy()
	cream_style = make_panel(STYLE.ENAMEL, STYLE.COBALT, 3, 999) if embedded else make_panel(PAPER, INK, 3, 16)
	dark_style = make_panel(GREEN, INK, 3, 14)
	stripe_style = make_panel(Color("#ffdc76"), STYLE.COBALT, 3, 14)
	over_style = make_panel(Color("#f5c4b8"), STYLE.PEN_RED, 3, 14)
	plate_style = make_plate(STYLE.ENAMEL, STYLE.COBALT)
	plate_ready_style = make_plate(ENAMEL_READY, STYLE.COBALT)
	plate_over_style = make_plate(STYLE.PEN_RED, STYLE.PEN_RED.darkened(0.35))
	plate_shadow_style = make_panel(Color(0.03, 0.14, 0.2, 0.3), Color.TRANSPARENT, 0, 14)
	plate_shadow_style.shadow_color = Color(0.03, 0.14, 0.2, 0.22)
	plate_shadow_style.shadow_size = 5
	bar_track_style = make_panel(Color("#d6c9ab"), Color.TRANSPARENT, 0, 4)
	bar_frame_style = make_panel(Color.TRANSPARENT, Color(STYLE.COBALT_DARK, 0.35), 1, 4)
	bar_frame_style.draw_center = false
	bar_pin_style = make_panel(STYLE.COBALT, STYLE.COBALT_DARK, 1, 2)
	var ui := Control.new()
	ui.theme = theme
	add_child(ui)
	if not embedded:
		add_label(ui, "Mie Ayam Gang Kenanga", Rect2(30, 13, 390, 39), 25, INK)
		add_label(ui, "Rebus Mi", Rect2(45, 108, 200, 45), 28, PAPER)
	if not embedded:
		add_label(ui, "PAK RT", Rect2(978, 118, 252, 59), 35, INK, HORIZONTAL_ALIGNMENT_CENTER)
		add_label(ui, "MI", Rect2(1017, 195, 178, 28), 17, INK)
		add_label(ui, "Keriting", Rect2(1017, 219, 190, 36), 26, INK)
		add_label(ui, "TOPPING", Rect2(1017, 286, 176, 24), 16, INK)
		add_label(ui, "Ayam · 2 pangsit", Rect2(1017, 308, 186, 32), 19, INK)
		add_label(ui, "RACIKAN", Rect2(1017, 363, 175, 24), 16, INK)
		add_label(ui, "Merica ringan", Rect2(1017, 385, 186, 31), 20, INK)
		add_label(ui, "KUAH", Rect2(1017, 440, 177, 24), 16, INK)
		add_label(ui, "Pisah", Rect2(1017, 462, 186, 31), 20, INK)
		ticket_state = add_label(ui, "Belum ada mangkuk", Rect2(996, 538, 218, 80), 18, GREEN, HORIZONTAL_ALIGNMENT_CENTER, true)
	if embedded:
		count_label = add_label(ui, "", Rect2(24, 905, 435, 28), 18, INK)
		bowl_state = add_label(ui, "", Rect2(470, 905, 370, 28), 18, INK)
	else:
		add_label(ui, "Loyang Mangkuk", Rect2(728, 254, 239, 39), 20, PAPER, HORIZONTAL_ALIGNMENT_CENTER)
		count_label = add_label(ui, "Mangkuk kosong", Rect2(734, 298, 227, 28), 16, INK, HORIZONTAL_ALIGNMENT_CENTER)
		bowl_state = add_label(ui, "", Rect2(735, 588, 230, 34), 15, INK, HORIZONTAL_ALIGNMENT_CENTER, true)
	for index in RebusShift.SLOT_COUNT:
		var art := basket_rect(index)
		var target := art.grow_individual(0, -39, 0, -7) if embedded else Rect2(art.position + Vector2(10, art.size.y * 0.32), Vector2(art.size.x - 20, art.size.y * 0.62))
		var slot := add_button(ui, "", target, Color.TRANSPARENT, Callable(self, "_pick_pot").bind(index))
		slot.tooltip_text = "Saringan %d" % (index + 1)
		slot.set_drag_forwarding(Callable(self, "_begin_basket_drag").bind(index), Callable(self, "_can_drop_noodle").bind(index), Callable(self, "_drop_noodle").bind(index))
		slot_buttons.append(slot)
		slot_labels.append(add_label(ui, "", status_rect(index), 18 if embedded else 14, STYLE.COBALT_DARK if embedded else INK, HORIZONTAL_ALIGNMENT_CENTER))
		slot_labels[-1].vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	for index in RebusShift.KINDS.size():
		var kind: String = RebusShift.KINDS[index]
		var button := add_button(ui, "", noodle_pile_rect(index), Color.TRANSPARENT, Callable(self, "_pick_kind").bind(kind))
		button.tooltip_text = "Mi " + kind
		if embedded:
			add_label(ui, kind, pile_tag_rect(index), 19, STYLE.COBALT_DARK, HORIZONTAL_ALIGNMENT_CENTER)
		button.mouse_default_cursor_shape = Control.CURSOR_DRAG
		button.toggle_mode = true
		# The visible source is the noodle pile on the board. The button only handles input.
		for style in ["normal", "hover", "pressed", "hover_pressed"]:
			button.add_theme_stylebox_override(style, StyleBoxEmpty.new())
		button.set_drag_forwarding(Callable(self, "_begin_noodle_drag").bind(index), Callable(), Callable())
		noodle_buttons.append(button)
		add_noodle_icon(button, index == 0)
	lift_button = add_button(ui, "Angkat", Rect2(842, 398, 136, 60) if embedded else Rect2(573, 640, 123, 42), PAPER, _lift)
	lift_button.add_theme_font_size_override("font_size", 23 if embedded else 16)
	for slot_index in RebusShift.TRAY_CAPACITY:
		var bowl_button := add_button(ui, "", bowl_rect(slot_index).grow_individual(-4, -12, -4, -12) if embedded else bowl_rect(slot_index).grow(-4), Color.TRANSPARENT, Callable(self, "_select_bowl").bind(slot_index))
		bowl_button.set_drag_forwarding(Callable(), Callable(self, "_can_drop_basket").bind(slot_index), Callable(self, "_drop_basket").bind(slot_index))
		tray_buttons.append(bowl_button)
		if embedded:
			var tag := bowl_number_rect(slot_index)
			add_label(ui, str(slot_index + 1), tag, 19, STYLE.COBALT_DARK, HORIZONTAL_ALIGNMENT_CENTER)
	use_bowl = add_button(ui, "Pakai untuk Pak RT", Rect2(988, 398, 214, 60) if embedded else Rect2(746, 626, 208, 45), GREEN, _assign_selected, PAPER)
	use_bowl.add_theme_font_size_override("font_size", 23 if embedded else 16)
	if not embedded:
		add_button(ui, "Ulangi", Rect2(1127, 15, 111, 37), PAPER, _ask_reset)
	hint = add_label(ui, "", Rect2(24, 882, 800, 26) if embedded else Rect2(352, 635, 195, 44), 18 if embedded else 15, INK, HORIZONTAL_ALIGNMENT_LEFT if embedded else HORIZONTAL_ALIGNMENT_CENTER, true)
	if embedded:
		# The kitchen shows guidance through its notices; the scene keeps only the buttons.
		for label in [hint, count_label, bowl_state]:
			label.visible = false
	reset_dialog = ConfirmationDialog.new()
	reset_dialog.title = "Mulai ulang"
	reset_dialog.dialog_text = "Mulai rebusan baru? Mangkuk dan timer shift ini akan direset."
	reset_dialog.confirmed.connect(_restart)
	add_child(reset_dialog)
	if not embedded:
		recovered = RebusSaveSlot.load_shift(save_path)
		if not recovered.is_empty():
			_make_resume_panel()
	sync()

func _process(delta: float) -> void:
	if backgrounded or is_instance_valid(resume_panel) or (embedded and not is_visible_in_tree()):
		return
	if not embedded:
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
		if not embedded and is_node_ready() and not is_instance_valid(resume_panel):
			_save_if_started()
	elif what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		backgrounded = false
	elif what == NOTIFICATION_DRAG_END:
		drag_kind = ""
		dragged_pot = -1
		drag_ratio = 0.0
		drag_seconds = 0.0
		sync()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST and not embedded and is_node_ready():
		if not is_instance_valid(resume_panel):
			_save_if_started()

# A raised enamel plate: rim all round, thicker at the bottom.
# The shared enamel plate from ui_style.gd, with a thinner rim so the small capsule
# keeps its 8 px grid.
func make_plate(color: Color, rim: Color) -> StyleBoxFlat:
	var plate := STYLE.enamel(false, 14)
	plate.bg_color = color
	plate.border_color = rim
	plate.set_border_width_all(3)
	plate.border_width_bottom = 3 + int(CAPSULE_RIM)
	return plate

func make_panel(color: Color, border: Color, width: int, radius: int) -> StyleBoxFlat:
	var panel := StyleBoxFlat.new()
	panel.bg_color = color
	panel.border_color = border
	panel.set_border_width_all(width)
	panel.set_corner_radius_all(radius)
	return panel

func add_label(parent: Node, text: String, box: Rect2, font_size: int, color: Color, align := HORIZONTAL_ALIGNMENT_LEFT, wrap := false) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF
	label.clip_text = true
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	label.position = box.position
	label.size = box.size
	label.text = text
	return label

func add_button(parent: Node, text: String, box: Rect2, color: Color, action: Callable, ink := INK) -> Button:
	var button := Button.new()
	button.text = text
	button.position = box.position
	button.size = box.size
	button.custom_minimum_size = box.size
	var transparent := color.a == 0.0
	button.pressed.connect(action)
	parent.add_child(button)
	if not transparent:
		STYLE.enamel_button(button, color == GREEN)
		return button
	var border := Color.TRANSPARENT
	button.add_theme_stylebox_override("normal", make_panel(color, border, 2, 12))
	button.add_theme_stylebox_override("hover", make_panel(Color(1, 0.9, 0.48, 0.19) if transparent else color.lightened(0.15), border, 2, 12))
	button.add_theme_stylebox_override("pressed", make_panel(Color(1, 0.88, 0.4, 0.31) if transparent else LIME, border, 2, 12))
	button.add_theme_stylebox_override("disabled", make_panel(color.darkened(0.12), border, 2, 12))
	button.add_theme_stylebox_override("focus", make_panel(Color.TRANSPARENT, Color("#3974a6"), 3, 12))
	button.add_theme_color_override("font_color", ink)
	button.add_theme_color_override("font_hover_color", ink)
	button.add_theme_color_override("font_pressed_color", INK if color == PAPER else ink)
	button.add_theme_color_override("font_disabled_color", ink.lerp(color, 0.52))
	return button

func _depth_scale(y: float) -> float:
	return CART.depth_scale(y, VAT_RECT.end.y)

func _counter_point(x: float, y: float) -> Vector2:
	return Vector2(lerpf(CART.VANISHING_POINT.x, x, _depth_scale(y)), y)

func _row_y(index: int) -> float:
	return VAT_RECT.position.y + (75.0 if index < 2 else 172.0)

func basket_rect(index: int) -> Rect2:
	if embedded:
		var y := _row_y(index)
		var size := Vector2(165, 144) * _depth_scale(y)
		var x := VAT_RECT.get_center().x + (-194 if index % 2 == 0 else 194)
		return Rect2(_counter_point(x, y) - size * Vector2(0.5, 0.62), size)
	var dimensions := Vector2(149, 99) if index < 2 else Vector2(161, 108)
	var center: Vector2 = SPOTS[index]
	return Rect2(center - dimensions * 0.5, dimensions)

func bowl_rect(index: int) -> Rect2:
	if embedded:
		var y := _row_y(index)
		var size := Vector2(140, 120) * _depth_scale(y)
		var x := TRAY_RECT.get_center().x + (-84 if index % 2 == 0 else 84)
		return Rect2(_counter_point(x, y) - size * Vector2(0.5, 0.535), size)
	var dimensions := Vector2(99, 78) if index < 2 else Vector2(110, 89)
	var center: Vector2 = TRAY_SLOTS[index]
	return Rect2(center - dimensions * 0.5, dimensions)

func basket_flipped(index: int) -> bool:
	return index % 2 == 0 if embedded else (index == 1 or index == 2)

func bowl_number_rect(index: int) -> Rect2:
	var center := bowl_rect(index).get_center()
	if embedded:
		return Rect2(center.x - 17, center.y + 21, 34, 32)
	return Rect2(center.x - 13, center.y + 38, 26, 24)

func status_rect(index: int) -> Rect2:
	if embedded:
		var y := _row_y(index)
		if shift.pots[index].is_empty():
			var width := 36.0 if drag_kind != "noodle" else 90.0
			var chip_x := _counter_point(VAT_RECT.get_center().x + (-58 if index % 2 == 0 else 58), y).x
			return Rect2(chip_x - width * 0.5, y - 15, width, 30)
		# Cooking capsules keep 12+ px from their basket and 16+ px from each other.
		var height := CAPSULE_PAD * 2 + CAPSULE_LABEL_H + CAPSULE_GAP + CAPSULE_BAR_H + CAPSULE_RIM
		var x_center := _counter_point(VAT_RECT.get_center().x + (-53.5 if index % 2 == 0 else 53.5), y).x
		return Rect2(x_center - CAPSULE_WIDTH * 0.5, y - height * 0.5, CAPSULE_WIDTH, height)
	var x := 62.0 if index % 2 == 0 else 609.0
	return Rect2(x, SPOTS[index].y + 11, 84, 24)

func status_label_rect(index: int) -> Rect2:
	var capsule := status_rect(index)
	if not embedded or shift.pots[index].is_empty():
		return capsule
	return Rect2(capsule.position.x, capsule.position.y + CAPSULE_PAD, capsule.size.x, CAPSULE_LABEL_H)

func status_bar_rect(index: int) -> Rect2:
	var capsule := status_rect(index)
	if not embedded:
		return Rect2(capsule.position + Vector2(10, 29), Vector2(capsule.size.x - 20, 7))
	return Rect2(capsule.position.x + CAPSULE_PAD, capsule.end.y - CAPSULE_PAD - CAPSULE_RIM - CAPSULE_BAR_H, capsule.size.x - CAPSULE_PAD * 2, CAPSULE_BAR_H)

func noodle_icon_texture(curly: bool) -> AtlasTexture:
	var half_width := NOODLE_ICONS.get_width() * 0.5
	var texture := AtlasTexture.new()
	texture.atlas = NOODLE_ICONS
	texture.region = Rect2(0.0 if curly else half_width, 0.0, half_width, NOODLE_ICONS.get_height())
	texture.filter_clip = true
	return texture

func noodle_pile_rect(index: int) -> Rect2:
	if embedded:
		var shelf_y := CART.TOP + CART.COOK_HEIGHT * 0.485 - CART.SHELF_TOP * 0.45
		var center := Vector2(CART.WIDTH * float(PILE_X[index]), shelf_y - float(PILE_FOOT[index]) * PILE_SIZE)
		return Rect2(center - Vector2.ONE * PILE_SIZE * 0.5, Vector2.ONE * PILE_SIZE)
	return NOODLE_PILES[index]

func pile_tag_rect(index: int) -> Rect2:
	var center_x := noodle_pile_rect(index).get_center().x
	return Rect2(center_x - 56, CART.TOP + CART.COOK_HEIGHT * 0.485 + 7, 112, 32)

func add_noodle_icon(button: Button, curly: bool) -> void:
	var icon := TextureRect.new()
	icon.texture = noodle_icon_texture(curly)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_SCALE
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.size = button.size
	if embedded:
		icon.pivot_offset = button.size * 0.5
		icon.rotation_degrees = PILE_TILT[0 if curly else 1]
	button.add_child(icon)

func _drag_image(texture: Texture2D, extent: float) -> Control:
	var preview := Control.new()
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var image := TextureRect.new()
	image.texture = texture
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	image.position = Vector2(-extent * 0.5, -extent * 0.72)
	image.size = Vector2.ONE * extent
	preview.add_child(image)
	return preview

func _begin_noodle_drag(_position: Vector2, index: int) -> Variant:
	if lift_running or is_instance_valid(resume_panel):
		return null
	var kind: String = RebusShift.KINDS[index]
	picked_kind = kind
	drag_kind = "noodle"
	noodle_buttons[index].set_drag_preview(_drag_image(noodle_icon_texture(index == 0), 93))
	sync()
	return {"drag": "noodle", "kind": kind}

func _can_drop_noodle(_position: Vector2, data: Variant, index: int) -> bool:
	return drag_kind == "noodle" and not lift_running and data is Dictionary and data.get("drag") == "noodle" and RebusShift.KINDS.has(data.get("kind")) and shift.pots[index].is_empty()

func _drop_noodle(position: Vector2, data: Variant, index: int) -> void:
	if _can_drop_noodle(position, data, index):
		_pick_kind(data["kind"])
		_pick_pot(index)

func _begin_basket_drag(_position: Vector2, index: int) -> Variant:
	if lift_running or is_instance_valid(resume_panel) or shift.pots[index].is_empty():
		return null
	if shift.free_tray_slot() < 0:
		show_notice("Pilih mangkuk di loyang.")
		return null
	drag_kind = "basket"
	dragged_pot = index
	drag_ratio = shift.ratio(index)
	drag_seconds = shift.seconds_in(index)
	slot_buttons[index].set_drag_preview(_drag_image(strainer_art(shift.pots[index]["kind"]), 174))
	sync()
	return {"drag": "basket", "pot": index}

func _can_drop_basket(_position: Vector2, data: Variant, slot: int) -> bool:
	return drag_kind == "basket" and not lift_running and dragged_pot >= 0 and data is Dictionary and data.get("drag") == "basket" and int(data.get("pot", -1)) == dragged_pot and shift.bowl_at(slot).is_empty()

func _drop_basket(position: Vector2, data: Variant, slot: int) -> void:
	if _can_drop_basket(position, data, slot):
		picked_pot = dragged_pot
		_lift(slot, drag_ratio)

func sync() -> void:
	if not is_instance_valid(lift_button):
		return
	for index in slot_labels.size():
		var pot := shift.pots[index]
		if pot.is_empty():
			slot_buttons[index].mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			slot_buttons[index].tooltip_text = "Saringan %d" % (index + 1)
			slot_labels[index].text = "Taruh mi" if drag_kind == "noodle" else (str(index + 1) if embedded else "+ Isi")
			if embedded:
				slot_labels[index].add_theme_color_override("font_color", STYLE.COBALT_DARK)
			if embedded:
				slot_labels[index].position = status_label_rect(index).position
				slot_labels[index].size = status_label_rect(index).size
		else:
			var amount := shift.ratio(index)
			var status := "Rebus" if amount < RebusShift.READY_AT else ("Siap angkat" if amount <= RebusShift.OVER_AT else "Kelewat")
			slot_labels[index].text = "Diangkat" if index == dragged_pot else ("Siap" if embedded and status == "Siap angkat" else status)
			if embedded:
				slot_labels[index].add_theme_color_override("font_color", STYLE.ENAMEL if status == "Kelewat" and index != dragged_pot else STYLE.COBALT_DARK)
			if embedded:
				slot_labels[index].position = status_label_rect(index).position
				slot_labels[index].size = status_label_rect(index).size
			slot_buttons[index].mouse_default_cursor_shape = Control.CURSOR_DRAG
			slot_buttons[index].tooltip_text = "Mi " + str(pot["kind"])
		slot_buttons[index].disabled = lift_running or is_instance_valid(resume_panel)
	for index in noodle_buttons.size():
		noodle_buttons[index].set_pressed_no_signal(picked_kind == RebusShift.KINDS[index])
	lift_button.disabled = lift_running or picked_pot < 0 or is_instance_valid(resume_panel)
	if embedded:
		lift_button.visible = picked_pot >= 0
	if selected_bowl < 0 or visible_bowl_at(selected_bowl).is_empty():
		selected_bowl = -1
		for slot in RebusShift.TRAY_CAPACITY:
			if not visible_bowl_at(slot).is_empty():
				selected_bowl = slot
				break
	var occupied := 0
	for slot in RebusShift.TRAY_CAPACITY:
		var bowl := visible_bowl_at(slot)
		tray_buttons[slot].disabled = (bowl.is_empty() and drag_kind != "basket") or lift_running
		tray_buttons[slot].tooltip_text = "Mangkuk kosong" if bowl.is_empty() else "Mi %s · %s" % [bowl["kind"], shift.status(bowl["ratio"])]
		if not bowl.is_empty():
			occupied += 1
	use_bowl.visible = selected_bowl >= 0 and shift.assigned.is_empty()
	use_bowl.disabled = lift_running
	if embedded:
		use_bowl.visible = use_bowl.visible and (shift as KitchenShift).active_order >= 0
		use_bowl.text = "Pakai Mangkuk"
	var queued: int = ready_stock().size() - occupied
	count_label.text = "%d / %d mangkuk terisi" % [occupied, RebusShift.TRAY_CAPACITY]
	if queued > 0:
		count_label.text += " · %d cadangan" % queued
	if selected_bowl >= 0:
		var bowl := visible_bowl_at(selected_bowl)
		bowl_state.text = "Mi %s · %s" % [bowl["kind"], shift.status(bowl["ratio"])]
	else:
		bowl_state.text = "" if embedded else "Seret saringan ke mangkuk."
	if is_instance_valid(ticket_state):
		ticket_state.text = "Belum ada mangkuk" if shift.assigned.is_empty() else "Siap topping
Mi %s · %s" % [shift.assigned["kind"], shift.status(shift.assigned["ratio"])]
	if notice_left <= 0.0:
		hint.text = "Seret mi ke saringan kosong."
		if shift.free_tray_slot() < 0:
			hint.text = "Loyang sudah penuh."
		elif drag_kind == "basket" or picked_pot >= 0:
			hint.text = "Angkat saat matang."
	queue_redraw()

func _draw() -> void:
	if embedded:
		CART.draw_scene(self, CART.REBUS)
		CART.draw_shelves(self, CART.REBUS)
		CART.draw_surface(self, VAT, VAT_RECT, [
			Vector3(0.064, 0.039, 0), Vector3(0.086, 0.038, 11),
			Vector3(0.099, 0.037, 34), Vector3(0.87, 0.002, 228), Vector3(0.95, 0.002, 256),
		])
		CART.draw_surface(self, TRAY, TRAY_RECT, [
			Vector3(0, 0.112, 0), Vector3(0.89, 0.01, 228), Vector3(1, 0.01, 256),
		])
		for index in NOODLE_PILES.size():
			var pile := noodle_pile_rect(index)
			var foot := CART.TOP + CART.COOK_HEIGHT * 0.485 - CART.SHELF_TOP * 0.45
			draw_ground_oval(Vector2(pile.get_center().x, foot), Vector2(60, 7), Color("#4d2a1366"))
			draw_ground_oval(Vector2(pile.get_center().x, foot), Vector2(38, 4), Color("#3a1f0e55"))
			draw_style_box(cream_style, pile_tag_rect(index))
	else:
		draw_texture_rect(COOK_STATION, Rect2(0, 64, 1280, 656), false)
		draw_rect(Rect2(0, 0, 1280, 66), Color("#a95d36"))
		draw_rect(Rect2(0, 63, 1280, 3), INK)
		draw_style_box(cream_style, Rect2(14, 9, 354, 49))
	if not embedded:
		draw_style_box(dark_style, Rect2(29, 106, 175, 50))
		draw_texture_rect_region(ICONS, Rect2(211, 94, 70, 70), Rect2(512, 0, 512, 512))
		for index in NOODLE_PILES.size():
			var pile := noodle_pile_rect(index)
			draw_ground_oval(pile.get_center() + Vector2(0, 32 if embedded else 22), Vector2(37, 8), Color(0.31, 0.18, 0.09, 0.20))
		draw_style_box(cream_style, Rect2(342, 616 if embedded else 628, 215, 51 if embedded else 57))
		draw_style_box(dark_style, Rect2(728, 254, 239, 39))
		draw_style_box(cream_style, Rect2(729, 298, 242, 28))
		draw_style_box(cream_style, Rect2(976, 106, 259, 554))
		draw_style_box(stripe_style, Rect2(1005, 189, 202, 70))
		for line_y in [180, 271, 348, 425, 503]:
			for point_x in range(1004, 1203, 11):
				draw_line(Vector2(point_x, line_y), Vector2(point_x + 6, line_y), Color("#ab8057"), 2)
	for index in RebusShift.SLOT_COUNT:
		var art := basket_rect(index)
		var pot := shift.pots[index]
		var flipped := basket_flipped(index)
		var foot := art.get_center() + Vector2(0, art.size.y * 0.34)
		if drag_kind == "noodle" and pot.is_empty():
			draw_ground_oval(foot, Vector2(52, 22), Color(1, 0.87, 0.41, 0.23))
			draw_ground_oval(foot, Vector2(52, 22), Color("#fff0a1"), false)
		if index != dragged_pot:
			draw_ground_oval(foot, Vector2(art.size.x * 0.33, art.size.y * 0.12), Color(0.12, 0.27, 0.34, 0.42))
			if picked_pot == index and not pot.is_empty():
				draw_ground_oval(foot, Vector2(art.size.x * 0.36, art.size.y * 0.17), Color("#faed85"), false)
			if pot.is_empty():
				_draw_strainer("", art, flipped)
			else:
				_draw_boiling_basket(index, art, flipped)
	# Status capsules go on top of every basket so the front row never hides the back row's timer.
	for index in RebusShift.SLOT_COUNT:
		var pot := shift.pots[index]
		var capsule := status_rect(index)
		var style := _status_style(index)
		if embedded:
			# Soft shadow on the water under the plate, then the tail, then the plate itself.
			draw_style_box(plate_shadow_style, Rect2(capsule.position + Vector2(2, 5), capsule.size))
			if not pot.is_empty():
				_draw_capsule_tail(capsule, index % 2 == 0, style)
		draw_style_box(style, capsule)
		if embedded:
			# Glaze highlight along the top of the enamel.
			var glaze_y := capsule.position.y + 5.0
			draw_line(Vector2(capsule.position.x + 12, glaze_y), Vector2(capsule.end.x - 12, glaze_y), Color(1, 1, 1, 0.6), 2.0, true)
		if not pot.is_empty():
			var seconds := drag_seconds if index == dragged_pot else shift.seconds_in(index)
			_draw_cook_bar(status_bar_rect(index), seconds, RebusShift.COOK_TIMES[pot["kind"]])
	for slot in RebusShift.TRAY_CAPACITY:
		var art := bowl_rect(slot)
		var foot := art.get_center() + Vector2(0, art.size.y * 0.37)
		var bowl := visible_bowl_at(slot)
		draw_ground_oval(foot + Vector2(4, 1), Vector2(art.size.x * 0.33, 9), Color(0.32, 0.15, 0.05, 0.29))
		if slot == selected_bowl or (drag_kind == "basket" and bowl.is_empty()):
			draw_ground_oval(foot, Vector2(art.size.x * 0.44, 16), Color("#fff0a1"), false)
		if bowl.is_empty():
			draw_texture_rect_region(FOOD, art, Rect2(1086, 0, 362, 362))
		else:
			draw_texture_rect(bowl_art(bowl["kind"]), art, false)
		if embedded:
			draw_style_box(cream_style, bowl_number_rect(slot))

# Cooking bar in seconds for this noodle: cream while raw, green while perfect, red while
# overcooking, ending where the cooking score reaches 0. A slim pin marks the basket's time.
func _draw_cook_bar(bar: Rect2, seconds: float, times: Dictionary) -> void:
	var total := float(times["ruined"])
	var ready_x := bar.position.x + bar.size.x * float(times["ready"]) / total
	var over_x := bar.position.x + bar.size.x * float(times["over"]) / total
	var pin_x := bar.position.x + bar.size.x * clampf(seconds / total, 0.0, 1.0)
	# A groove pressed into the enamel: muted paint zones, a shadow along the top
	# edge and a light catch along the bottom.
	draw_style_box(bar_track_style, bar)
	draw_rect(Rect2(ready_x, bar.position.y, over_x - ready_x, bar.size.y), Color("#7d9a4c"))
	draw_rect(Rect2(over_x, bar.position.y, bar.end.x - over_x - 2, bar.size.y), Color("#c4694f"))
	draw_rect(Rect2(bar.position + Vector2(2, 0), Vector2(maxf(0.0, pin_x - bar.position.x - 2), bar.size.y)), Color("#3b2a14", 0.22))
	draw_rect(Rect2(bar.position + Vector2(2, 0), Vector2(bar.size.x - 4, 2)), Color("#3b2a14", 0.28))
	draw_line(Vector2(bar.position.x + 3, bar.end.y + 1), Vector2(bar.end.x - 3, bar.end.y + 1), Color(1, 1, 1, 0.7), 1.0)
	draw_style_box(bar_frame_style, bar)
	# A cobalt tab marks the time; it overhangs the groove by 3 px, inside the plate padding.
	var pin := Rect2(pin_x - 4, bar.position.y - 3, 8, bar.size.y + 6)
	draw_style_box(bar_pin_style, pin)
	draw_line(pin.position + Vector2(2, 2), Vector2(pin.position.x + 2, pin.end.y - 2), Color(1, 1, 1, 0.45), 1.0)

# A short tail on the capsule's outer side points at the basket it belongs to.
func _draw_capsule_tail(capsule: Rect2, points_left: bool, style: StyleBoxFlat) -> void:
	var side := capsule.position.x if points_left else capsule.end.x
	var out := -CAPSULE_TAIL if points_left else CAPSULE_TAIL
	var mid := capsule.get_center().y
	var tip := Vector2(side + out, mid)
	var top := Vector2(side - out * 0.5, mid - 9)
	var bottom := Vector2(side - out * 0.5, mid + 9)
	draw_colored_polygon(PackedVector2Array([top, tip, bottom]), style.bg_color)
	var width := float(style.border_width_left)
	if width > 0.0:
		draw_polyline(PackedVector2Array([top, tip, bottom]), style.border_color, width, true)

# Use the cooking clock so each basket pauses and resumes with its timer.
func _draw_boiling_basket(index: int, art: Rect2, flipped: bool) -> void:
	var ratio := shift.ratio(index)
	var seconds := shift.seconds_in(index)
	var phase := seconds + index * 0.37
	var heat := smoothstep(0.0, RebusShift.READY_AT, ratio)
	var late := smoothstep(RebusShift.OVER_AT, RebusShift.OVER_AT + 0.15, ratio)
	var strength := 0.45 + heat * 0.55 + late * 0.25
	art.position.y += (sin(phase * 8.0) * 2.0 + sin(phase * 13.0)) * strength
	art.position.y += 9.0 * sin(seconds * 15.0) * exp(-seconds * 5.0)
	_draw_strainer(shift.pots[index]["kind"], art, flipped)

	var surface := art.get_center() + art.size * Vector2(0, 0.12)
	var unit := art.size.x / 180.0
	draw_set_transform(surface, 0, Vector2.ONE * unit)
	for bubble in 12:
		var age := fposmod(phase * (1.3 + 0.17 * (bubble % 4)) + bubble * 0.61, 1.0)
		var angle := bubble * 2.4
		var point := Vector2(cos(angle) * 48, sin(angle) * 19 - age * 18)
		var radius := (3.0 + bubble % 4) * sin(age * PI) * strength
		if radius < 0.6:
			continue
		draw_circle(point, radius, Color("#a7eaff69"))
		draw_circle(point, radius, Color("#fffce1da"), false, 1.4, true)
		draw_circle(point - Vector2.ONE * radius * 0.34, radius * 0.26, Color.WHITE)
	for strand in 3:
		var points := PackedVector2Array()
		var colors := PackedColorArray()
		for step in 17:
			var t := step / 16.0
			var wave := sin(t * 7.5 - phase * 4.0 + strand * 2.1)
			var x := (strand - 1) * (22.0 + t * 9.0) + wave * (3.0 + t * 6.0)
			var y := -10.0 - t * (52.0 + heat * 32.0 + 9.0 * sin(phase * 3.0 + strand))
			points.append(Vector2(x, y))
			colors.append(Color(1.0, 0.98 - late * 0.13, 0.9 - late * 0.22, sin(t * PI) * 0.52 * strength))
		draw_polyline_colors(points, colors, 4.0 + heat * 3.0, true)
	draw_set_transform(Vector2.ZERO)

func _status_style(index: int) -> StyleBoxFlat:
	var pot := shift.pots[index]
	if not embedded:
		return cream_style
	if pot.is_empty() or index == dragged_pot:
		return plate_style
	var amount := shift.ratio(index)
	if amount > RebusShift.OVER_AT:
		return plate_over_style
	return plate_ready_style if amount >= RebusShift.READY_AT else plate_style

func draw_ground_oval(center: Vector2, radii: Vector2, color: Color, filled := true) -> void:
	draw_set_transform(center, 0, Vector2(1, radii.y / radii.x))
	draw_circle(Vector2.ZERO, radii.x, color, filled, -1.0 if filled else 3.0, true)
	draw_set_transform(Vector2.ZERO)

static func bowl_art(kind: String, broth := false) -> AtlasTexture:
	var texture := AtlasTexture.new()
	texture.atlas = BOWLS
	texture.region = Rect2(0 if kind == "Keriting" else 627, 627 if broth else 0, 627, 627)
	texture.filter_clip = true
	return texture

static func strainer_art(kind: String) -> AtlasTexture:
	var texture := AtlasTexture.new()
	texture.atlas = STRAINERS
	var column := 0 if kind.is_empty() else (1 if kind == "Keriting" else 2)
	texture.region = Rect2(column * 724, 0, 724, 724)
	texture.filter_clip = true
	return texture

func _draw_strainer(kind: String, art: Rect2, flipped: bool) -> void:
	draw_set_transform(art.get_center(), 0, Vector2(-1 if flipped else 1, 1))
	draw_texture_rect(strainer_art(kind), Rect2(-art.size * 0.5, art.size), false)
	if embedded:
		# Tint only the mesh below the front lip.
		var lip := PackedVector2Array()
		var mesh := PackedVector2Array()
		for step in 25:
			var angle := lerpf(0.22, PI - 0.22, step / 24.0)
			var point := art.size * Vector2(0.48 * cos(angle), 0.12 + 0.275 * sin(angle))
			lip.append(point)
			mesh.append(point + Vector2(0, art.size.y * 0.085 * sin(angle)))
		mesh.reverse()
		draw_colored_polygon(lip + mesh, Color("#87bbd6ce"))
		draw_polyline(lip, Color("#d6f7ff"), 1.8, true)
	draw_set_transform(Vector2.ZERO)

func ready_stock() -> Array[Dictionary]:
	return shift.stock.filter(func(bowl: Dictionary) -> bool: return int(bowl["id"]) != pending_bowl_id)

func visible_bowl_at(slot: int) -> Dictionary:
	var bowl := shift.bowl_at(slot)
	return {} if int(bowl.get("id", -1)) == pending_bowl_id else bowl

func _pick_kind(kind: String) -> void:
	picked_kind = kind
	sync()

func _pick_pot(index: int) -> void:
	if lift_running:
		return
	picked_pot = index
	if shift.start(index, picked_kind):
		show_notice("Mi %s masuk." % picked_kind.to_lower())
		_save()
	sync()

func _lift(target_slot := -1, lifted_ratio := -1.0) -> void:
	if lift_running or picked_pot < 0:
		return
	if shift.free_tray_slot() < 0:
		show_notice("Pilih mangkuk di loyang.")
		return
	var index := picked_pot
	var portion := shift.lift(index, target_slot, lifted_ratio)
	if portion.is_empty():
		return
	var landed_by_drag := target_slot >= 0
	var landing_slot := int(portion["slot"])
	var landing := bowl_rect(landing_slot).get_center()
	picked_pot = -1
	lift_running = true
	pending_bowl_id = int(portion["id"])
	_save()
	var origin := basket_rect(index).get_center()
	lift_rig.position = landing - Vector2(21, 6) if landed_by_drag else origin
	lift_sprite.texture = strainer_art(portion["kind"])
	lift_sprite.flip_h = basket_flipped(index)
	lift_sprite.scale = basket_rect(index).size / lift_sprite.texture.get_size()
	lift_rig.show()
	animator.play("angkat", -1.0, 1.6 if landed_by_drag else 1.0)
	sync()
	await animator.animation_finished
	lift_rig.hide()
	bowl_flight.texture = bowl_art(portion["kind"])
	bowl_flight.position = landing - Vector2(0, 21) if landed_by_drag else origin + Vector2(22, -65)
	bowl_flight.scale = Vector2.ONE * 0.15
	bowl_flight.show()
	var flight := create_tween().set_parallel(true)
	var duration := 0.21 if landed_by_drag else 0.38
	flight.tween_property(bowl_flight, "position", landing, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	flight.tween_property(bowl_flight, "scale", bowl_rect(landing_slot).size / bowl_flight.texture.get_size(), duration).set_trans(Tween.TRANS_BACK)
	await flight.finished
	bowl_flight.hide()
	pending_bowl_id = -1
	selected_bowl = landing_slot
	lift_running = false
	show_notice("Mi masuk mangkuk · " + shift.status(portion["ratio"]))
	sync()

func _select_bowl(slot: int) -> void:
	if not visible_bowl_at(slot).is_empty():
		selected_bowl = slot
		sync()

func _assign_selected() -> void:
	var bowl := visible_bowl_at(selected_bowl)
	if not bowl.is_empty() and shift.assign(int(bowl["id"])):
		show_notice("Mangkuk siap.")
		_save()
		sync()
		bowl_assigned.emit()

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
