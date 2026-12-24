class_name GameInventory
extends RefCounted

signal changed

const ITEM_DEFS := {
	"scrap_metal": {"name": "Scrap Metal", "max_stack": 50, "color": Color(0.55, 0.58, 0.62), "icon": "res://assets/ui/icons/scrap_metal.svg"},
	"cloth": {"name": "Cloth", "max_stack": 50, "color": Color(0.75, 0.72, 0.64), "icon": "res://assets/ui/icons/cloth.svg"},
	"food": {"name": "Canned Food", "max_stack": 20, "color": Color(0.82, 0.42, 0.28), "icon": "res://assets/ui/icons/canned_food.svg"},
	"water": {"name": "Water Bottle", "max_stack": 20, "color": Color(0.28, 0.62, 0.85), "icon": "res://assets/ui/icons/water_bottle.svg"},
}

var items: Dictionary = {}
var looted_crates: Array[String] = []
var survival_state: Dictionary = {}
var selected_weapon_id: String = "glowy_sword"
var weapon_ammo: Dictionary = {"aether_spark_revolver": 6}


func add_item(item_id: String, amount: int) -> int:
	if amount <= 0 or not ITEM_DEFS.has(item_id):
		return 0
	var max_stack: int = ITEM_DEFS[item_id]["max_stack"]
	var current: int = int(items.get(item_id, 0))
	var new_total: int = min(current + amount, max_stack)
	var added: int = new_total - current
	if added > 0:
		items[item_id] = new_total
		changed.emit()
	return added


func get_count(item_id: String) -> int:
	return int(items.get(item_id, 0))


func remove_item(item_id: String, amount: int = 1) -> bool:
	if amount <= 0 or get_count(item_id) < amount:
		return false
	var remaining := get_count(item_id) - amount
	if remaining == 0:
		items.erase(item_id)
	else:
		items[item_id] = remaining
	changed.emit()
	return true


func is_crate_looted(crate_id: String) -> bool:
	return crate_id in looted_crates


func mark_crate_looted(crate_id: String) -> void:
	if not (crate_id in looted_crates):
		looted_crates.append(crate_id)
		changed.emit()


func to_dict() -> Dictionary:
	return {
		"items": items.duplicate(),
		"looted_crates": looted_crates.duplicate(),
		"survival": survival_state.duplicate(),
		"equipped_weapon": selected_weapon_id,
		"weapon_ammo": weapon_ammo.duplicate(),
	}


func from_dict(data: Dictionary) -> void:
	items = {}
	var raw_items = data.get("items", {})
	if raw_items is Dictionary:
		for k in raw_items.keys():
			items[str(k)] = int(raw_items[k])
	looted_crates = []
	var raw_crates = data.get("looted_crates", [])
	if raw_crates is Array:
		for c in raw_crates:
			looted_crates.append(str(c))
	var raw_surv = data.get("survival", {})
	survival_state = raw_surv.duplicate() if raw_surv is Dictionary else {}
	selected_weapon_id = str(data.get("equipped_weapon", "glowy_sword"))
	weapon_ammo = {"aether_spark_revolver": 6}
	var raw_ammo = data.get("weapon_ammo", {})
	if raw_ammo is Dictionary:
		for weapon_id in raw_ammo:
			weapon_ammo[str(weapon_id)] = max(0, int(raw_ammo[weapon_id]))
	changed.emit()


func save_game(path: String = "user://savegame.json") -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(to_dict(), "\t"))
	f.close()
	return true


func load_game(path: String = "user://savegame.json") -> bool:
	if not FileAccess.file_exists(path):
		return false
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return false
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if parsed is Dictionary:
		from_dict(parsed)
		return true
	return false
