extends StaticBody3D

signal crate_looted(crate_id: String)

@export var crate_id: String = "supply_crate_01"
@export var prompt_text: String = "Gather Supplies"
@export var loot: Dictionary = {
	"scrap_metal": 3,
	"cloth": 2,
	"food": 1,
	"water": 1,
}

@onready var interact_area: Area3D = $InteractArea


func _ready() -> void:
	if interact_area:
		interact_area.body_entered.connect(_on_body_entered)
		interact_area.body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node) -> void:
	if body.has_method("set_nearby_crate"):
		body.set_nearby_crate(self)


func _on_body_exited(body: Node) -> void:
	if body.has_method("clear_nearby_crate"):
		body.clear_nearby_crate(self)


func can_interact(inventory: GameInventory) -> bool:
	return inventory != null and not inventory.is_crate_looted(crate_id)


func interact(inventory: GameInventory) -> bool:
	if not can_interact(inventory):
		return false
	for item_id in loot.keys():
		inventory.add_item(str(item_id), int(loot[item_id]))
	inventory.mark_crate_looted(crate_id)
	crate_looted.emit(crate_id)
	return true
