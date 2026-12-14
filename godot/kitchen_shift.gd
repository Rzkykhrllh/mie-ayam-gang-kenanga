class_name KitchenShift
extends RebusShift

const DAY_SECONDS := 180.0
const STATIONS := ["Pesan", "Rebus", "Isian & Bumbu", "Sajikan"]
const PESAN := 0
const REBUS := 1
const ISIAN := 2
const SAJIKAN := 3
const TOPPINGS := {"ayam": "Ayam", "pentol": "Pentol", "pangsit": "Pangsit", "daun": "Daun bawang"}
const SPICES := {"kecap": "Kecap manis", "cuka": "Cuka", "tomat": "Saus tomat", "sambal": "Saus sambal", "merica": "Merica"}
const RECIPES: Array[Dictionary] = [
	{"name": "Pak RT", "at": 0.0, "kind": "Keriting", "toppings": {"ayam": 1, "pangsit": 2}, "spice": {"merica": 1}, "broth": "Pisah", "line": "Mi keriting, ayam sama dua pangsit. Mericanya dikit, kuah pisah, ya."},
	{"name": "Mbak Sari", "at": 28.0, "kind": "Kecil", "toppings": {"ayam": 1, "daun": 1}, "spice": {"kecap": 1, "cuka": 1}, "broth": "Jadi satu", "line": "Mi kecil, ayam dan daun bawang. Kecap sama cuka dikit, kuahnya langsung siram."},
	{"name": "Dimas", "at": 60.0, "kind": "Keriting", "toppings": {"ayam": 1, "pentol": 1}, "spice": {"sambal": 2}, "broth": "Pisah", "line": "Mi keriting, ayam sama pentol. Sambalnya dua takar, kuah pisah."}
]

var recipes: Array[Dictionary]
var tickets: Array[Dictionary] = []
var active_order := -1
var ticket_undocked := false
var total_tips := 0
var station := 0
var playing := false

func _init(menu: Array[Dictionary] = RECIPES) -> void:
	recipes = menu
	for _recipe in recipes:
		tickets.append({"taken": -1.0, "bowl": {}, "result": {}})

func can_take(index: int) -> bool:
	return index >= 0 and index < recipes.size() and elapsed >= float(recipes[index]["at"]) and tickets[index]["result"].is_empty()

func take_order(index: int) -> bool:
	if not can_take(index):
		return false
	playing = true
	if float(tickets[index]["taken"]) < 0.0:
		tickets[index]["taken"] = elapsed
	return dock_ticket(index)

func dock_ticket(index: int, vacated_spot := Vector2(-1, -1)) -> bool:
	var previous := active_order
	if not activate(index):
		return false
	if previous >= 0 and previous != index:
		place_ticket(previous, ticket_position(index) if vacated_spot.x < 0.0 else vacated_spot)
	return true

func undock_ticket() -> void:
	active_order = -1
	assigned = {}
	ticket_undocked = true

func ticket_position(index: int) -> Vector2:
	var spot: Variant = tickets[index].get("board_position")
	if spot is Array and spot.size() == 2 and (spot[0] is float or spot[0] is int) and (spot[1] is float or spot[1] is int):
		return Vector2(float(spot[0]), float(spot[1])).clamp(Vector2.ZERO, Vector2.ONE)
	return Vector2(float(index % 5) / 4.0, [0.15, 0.60, 0.35][index % 3])

func ticket_layer(index: int) -> int:
	return int(tickets[index].get("board_layer", index + 1))

func place_ticket(index: int, spot: Vector2) -> void:
	var layers: Array[int] = []
	for i in tickets.size():
		if i != index:
			layers.append(i)
	layers.sort_custom(func(a: int, b: int) -> bool: return ticket_layer(a) < ticket_layer(b))
	for layer in layers.size():
		tickets[layers[layer]]["board_layer"] = layer + 1
	tickets[index]["board_position"] = [spot.x, spot.y]
	tickets[index]["board_layer"] = tickets.size()

func activate(index: int) -> bool:
	if not can_take(index):
		return false
	if float(tickets[index]["taken"]) < 0.0:
		return false
	active_order = index
	ticket_undocked = false
	assigned = tickets[index]["bowl"]
	return true

func active_recipe() -> Dictionary:
	return recipes[active_order] if active_order >= 0 and active_order < recipes.size() else {}

func assign(bowl_id: int) -> bool:
	if active_order < 0 or not super.assign(bowl_id):
		return false
	_prepare_bowl(assigned)
	tickets[active_order]["bowl"] = assigned
	return true

# A bowl keeps its ingredients. If its old slot is full, use the slot just vacated.
func choose_bowl(slot: int) -> bool:
	var next := bowl_at(slot)
	if active_order < 0 or next.is_empty():
		return false
	if assigned.is_empty():
		return assign(int(next["id"]))
	var previous := assigned
	var old_slot := int(previous.get("slot", -1))
	previous["slot"] = old_slot if old_slot >= 0 and old_slot < TRAY_CAPACITY and bowl_at(old_slot).is_empty() else slot
	stock[stock.find(next)] = previous
	assigned = next
	_prepare_bowl(assigned)
	tickets[active_order]["bowl"] = assigned
	return true

func add_topping(id: String, position: Vector2) -> bool:
	if assigned.is_empty() or not TOPPINGS.has(id) or assigned["toppings"].size() >= 12:
		return false
	assigned["toppings"].append({"id": id, "x": position.x, "y": position.y})
	assigned["item_history"].append("isian")
	return true

func add_spice(id: String) -> bool:
	if assigned.is_empty() or not SPICES.has(id) or assigned["spice_steps"].size() >= 12:
		return false
	assigned["spice_steps"].append(id)
	assigned["item_history"].append("bumbu")
	return true

func undo_topping() -> bool:
	if assigned.is_empty() or assigned["toppings"].is_empty():
		return false
	assigned["toppings"].pop_back()
	_forget_item("isian")
	return true

func undo_spice() -> bool:
	if assigned.is_empty() or assigned["spice_steps"].is_empty():
		return false
	assigned["spice_steps"].pop_back()
	_forget_item("bumbu")
	return true

func can_undo_item() -> bool:
	return not assigned.is_empty() and not assigned["item_history"].is_empty()

func undo_last_item() -> bool:
	if not can_undo_item():
		return false
	return undo_topping() if assigned["item_history"].back() == "isian" else undo_spice()

func _forget_item(kind: String) -> void:
	var history: Array = assigned["item_history"]
	var index := history.rfind(kind)
	if index >= 0:
		history.remove_at(index)

func set_broth(mode: String) -> bool:
	if assigned.is_empty() or not ["Pisah", "Jadi satu"].has(mode):
		return false
	assigned["broth"] = mode
	return true

func serve() -> Dictionary:
	if active_order < 0 or assigned.is_empty() or tickets[active_order]["result"].is_empty() == false:
		return {}
	var recipe := active_recipe()
	var actual_toppings: Dictionary = {}
	for topping in assigned["toppings"]:
		var id: String = topping["id"]
		actual_toppings[id] = int(actual_toppings.get(id, 0)) + 1
	var actual_spice: Dictionary = {}
	for id in assigned["spice_steps"]:
		actual_spice[id] = int(actual_spice.get(id, 0)) + 1
	var wanted_toppings: Dictionary = recipe["toppings"]
	var wanted_spice: Dictionary = recipe["spice"]
	var boil_time := float(assigned["ratio"])
	var deviation := absf(boil_time - clampf(boil_time, READY_AT, OVER_AT))
	var cook_score := clampf(1.0 - deviation / (RUINED_AT - OVER_AT), 0.0, 1.0)
	if assigned["kind"] != recipe["kind"]:
		cook_score *= 0.6
	var order := tickets[active_order]
	var wait_score := 1.0 - clampf(maxf(0.0, float(order["taken"]) - float(recipe["at"]) - 8.0) / 95.0 + maxf(0.0, elapsed - float(order["taken"]) - 45.0) / 145.0, 0.0, 1.0)
	var scores := [
		roundi(100.0 * wait_score),
		roundi(100.0 * cook_score),
		_ingredient_score(actual_toppings, wanted_toppings, TOPPINGS),
		_ingredient_score(actual_spice, wanted_spice, SPICES),
		100 if assigned["broth"] == recipe["broth"] else 0,
	]
	var score := roundi((scores[0] + scores[1] + scores[2] + scores[3] + scores[4]) / 5.0)
	var result := {"name": recipe["name"], "score": score, "tip": score * 40, "scores": scores}
	order["result"] = result
	total_tips += int(result["tip"])
	_select_open_ticket()
	return result

func _select_open_ticket() -> void:
	active_order = -1
	assigned = {}
	for index in tickets.size():
		if activate(index):
			return

func served_count() -> int:
	return tickets.filter(func(ticket: Dictionary) -> bool: return not ticket["result"].is_empty()).size()

func finished() -> bool:
	return elapsed >= DAY_SECONDS or served_count() == recipes.size()

func snapshot() -> Dictionary:
	var data := super.snapshot()
	data["kitchen"] = {
		"tickets": tickets, "active_order": active_order, "total_tips": total_tips,
		"station": station, "playing": playing, "station_version": 2,
		"ticket_undocked": ticket_undocked,
	}
	return data

func restore(data: Dictionary) -> bool:
	if not super.restore(data):
		return false
	var saved: Variant = data.get("kitchen")
	if not saved is Dictionary:
		if not assigned.is_empty() or not stock.is_empty() or pots.any(func(pot: Dictionary) -> bool: return not pot.is_empty()):
			for pot in pots:
				if not pot.is_empty():
					pot["at"] = float(pot["at"]) - elapsed
			elapsed = 0.0
			tickets[0] = {"taken": 0.0, "bowl": assigned, "result": {}}
			if not assigned.is_empty():
				_prepare_bowl(assigned)
			active_order = 0
			station = 1
			playing = true
		return true
	var records: Variant = saved.get("tickets")
	if not records is Array or records.size() != recipes.size():
		return false
	for record in records:
		if not record is Dictionary or not record.has("taken") or not record.get("bowl") is Dictionary or not record.get("result") is Dictionary:
			return false
		if not record["bowl"].is_empty():
			_prepare_bowl(record["bowl"])
	tickets.assign(records)
	total_tips = maxi(0, int(saved.get("total_tips", 0)))
	var saved_station := int(saved.get("station", PESAN))
	if int(saved.get("station_version", 1)) == 1 and saved_station >= ISIAN:
		saved_station = SAJIKAN if saved_station >= 4 else ISIAN
	station = clampi(saved_station, PESAN, SAJIKAN)
	playing = bool(saved.get("playing", false))
	var restored_active := int(saved.get("active_order", -1))
	if restored_active < 0 and bool(saved.get("ticket_undocked", false)):
		undock_ticket()
	elif not activate(restored_active):
		_select_open_ticket()
	return true

static func recipe_text(items: Dictionary, names: Dictionary) -> String:
	var parts: Array[String] = []
	for id in items:
		var name_text: String = names.get(id, id)
		parts.append("%d %s" % [items[id], name_text.to_lower()] if int(items[id]) > 1 else name_text)
	return " · ".join(parts)

static func rupiah(amount: int) -> String:
	var digits := str(absi(amount))
	var grouped := ""
	while digits.length() > 3:
		grouped = "." + digits.right(3) + grouped
		digits = digits.left(digits.length() - 3)
	return ("-Rp" if amount < 0 else "Rp") + digits + grouped

static func count_items(ids: Array) -> Dictionary:
	var counts: Dictionary = {}
	for id in ids:
		counts[id] = int(counts.get(id, 0)) + 1
	return counts

static func spice_text(items: Dictionary) -> String:
	var parts: Array[String] = []
	for id in items:
		var label_text: String = "Kecap" if id == "kecap" else SPICES.get(id, id)
		parts.append("%s %d×" % [label_text, items[id]])
	return " · ".join(parts)

func _prepare_bowl(bowl: Dictionary) -> void:
	if not bowl.get("toppings") is Array:
		bowl["toppings"] = []
	if not bowl.get("spice_steps") is Array:
		bowl["spice_steps"] = []
	if not bowl.get("broth") is String:
		bowl["broth"] = ""

	var history: Variant = bowl.get("item_history")
	if not history is Array or history.size() != bowl["toppings"].size() + bowl["spice_steps"].size() or \
			history.count("isian") != bowl["toppings"].size() or history.count("bumbu") != bowl["spice_steps"].size():
		var restored_history: Array = []
		for _item in bowl["toppings"]:
			restored_history.append("isian")
		for _item in bowl["spice_steps"]:
			restored_history.append("bumbu")
		bowl["item_history"] = restored_history

func _ingredient_score(actual: Dictionary, wanted: Dictionary, names: Dictionary) -> int:
	var mismatch := 0
	var count := 0
	for id in names:
		var target := int(wanted.get(id, 0))
		count += target
		mismatch += absi(int(actual.get(id, 0)) - target)
	return roundi(100.0 * clampf(1.0 - float(mismatch) / maxi(3, count), 0.0, 1.0))
