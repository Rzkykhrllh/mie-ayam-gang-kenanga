class_name RebusShift
extends RefCounted

const SLOT_COUNT := 4
const TRAY_CAPACITY := 4
const COOK_SECONDS := 11.0
const READY_AT := 0.83
const OVER_AT := 1.23
const KINDS := ["Keriting", "Kecil"]
const SAVE_VERSION := 1

var elapsed := 0.0
var pots: Array[Dictionary] = [{}, {}, {}, {}]
var stock: Array[Dictionary] = []
var assigned: Dictionary = {}
var next_id := 1

func advance(seconds: float) -> void:
	elapsed += maxf(0.0, seconds)

func start(index: int, kind: String) -> bool:
	if index < 0 or index >= SLOT_COUNT or not pots[index].is_empty() or not KINDS.has(kind):
		return false
	pots[index] = {"kind": kind, "at": elapsed}
	return true

func ratio(index: int) -> float:
	if pots[index].is_empty():
		return 0.0
	return (elapsed - float(pots[index]["at"])) / COOK_SECONDS

func lift(index: int, target_slot := -1, lift_ratio := -1.0) -> Dictionary:
	if index < 0 or index >= SLOT_COUNT or pots[index].is_empty():
		return {}
	var slot := free_tray_slot() if target_slot < 0 else target_slot
	if slot < 0 or slot >= TRAY_CAPACITY or not bowl_at(slot).is_empty():
		return {}
	var cooked := ratio(index)
	if lift_ratio >= 0.0:
		cooked = minf(lift_ratio, cooked)
	var bowl := {"id": next_id, "kind": pots[index]["kind"], "ratio": cooked, "slot": slot}
	next_id += 1
	pots[index] = {}
	stock.append(bowl)
	return bowl

func bowl_at(slot: int) -> Dictionary:
	if slot < 0 or slot >= TRAY_CAPACITY:
		return {}
	for bowl in stock:
		if int(bowl.get("slot", -1)) == slot:
			return bowl
	return {}

func free_tray_slot() -> int:
	for slot in TRAY_CAPACITY:
		if bowl_at(slot).is_empty():
			return slot
	return -1

func assign(bowl_id: int) -> bool:
	if not assigned.is_empty():
		return false
	for index in stock.size():
		if int(stock[index]["id"]) == bowl_id:
			assigned = stock.pop_at(index)
			for bowl in stock:
				if int(bowl.get("slot", -1)) < 0:
					bowl["slot"] = free_tray_slot()
					break
			return true
	return false

func status(value: float) -> String:
	if value < READY_AT:
		return "Masih keras"
	if value <= OVER_AT:
		return "Matang pas"
	return "Agak lembek"

func snapshot() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"elapsed": elapsed,
		"pots": pots,
		"stock": stock,
		"assigned": assigned,
		"next_id": next_id,
	}

func restore(data: Dictionary) -> bool:
	var restored_pots: Variant = data.get("pots")
	var restored_stock: Variant = data.get("stock")
	var restored_bowl: Variant = data.get("assigned")
	if int(data.get("version", -1)) != SAVE_VERSION:
		return false
	if not restored_pots is Array or restored_pots.size() != SLOT_COUNT:
		return false
	if not restored_stock is Array or not restored_bowl is Dictionary:
		return false
	if not data.get("elapsed") is float and not data.get("elapsed") is int:
		return false
	for pot in restored_pots:
		if not pot is Dictionary:
			return false
		if not pot.is_empty() and (not KINDS.has(pot.get("kind")) or not pot.has("at")):
			return false
	for bowl in restored_stock:
		if not _valid_bowl(bowl):
			return false
	if not restored_bowl.is_empty() and not _valid_bowl(restored_bowl):
		return false
	elapsed = maxf(0, float(data["elapsed"]))
	pots.assign(restored_pots)
	stock.assign(restored_stock)
	# Older saves lack physical slot numbers. Keep their bowls and fill vacancies.
	var used_slots: Array[int] = []
	for bowl in stock:
		var slot := int(bowl.get("slot", -1))
		if slot < 0 or slot >= TRAY_CAPACITY or slot in used_slots:
			bowl["slot"] = -1
		else:
			used_slots.append(slot)
	for bowl in stock:
		if int(bowl["slot"]) < 0:
			bowl["slot"] = free_tray_slot()
	assigned = restored_bowl
	next_id = maxi(1, int(data.get("next_id", 1)))
	return true

func _valid_bowl(bowl: Variant) -> bool:
	return bowl is Dictionary and bowl.has("id") and bowl.has("ratio") and KINDS.has(bowl.get("kind"))
