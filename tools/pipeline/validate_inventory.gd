extends SceneTree

const TEST_SAVE := "res://docs/test_save.json"

func _init() -> void:
	var fail := 0

	var inv := GameInventory.new()
	var crate_scene = load("res://scenes/props/supply_crate.tscn")
	var crate = crate_scene.instantiate()

	# 1. First interaction awards loot
	var ok1: bool = crate.interact(inv)
	if not ok1:
		print("[FAIL] First crate interact returned false")
		fail += 1
	else:
		print("[OK] Crate looted: scrap=", inv.get_count("scrap_metal"), " cloth=", inv.get_count("cloth"), " food=", inv.get_count("food"), " water=", inv.get_count("water"))

	# 2. Second interaction blocked
	var ok2: bool = crate.interact(inv)
	if ok2:
		print("[FAIL] Duplicate crate loot was allowed!")
		fail += 1
	else:
		print("[OK] Duplicate loot blocked")

	# 3. Save game
	if not inv.save_game(TEST_SAVE):
		print("[FAIL] save_game failed")
		fail += 1
	else:
		print("[OK] Saved game to ", TEST_SAVE)

	# 4. Reload into fresh inventory
	var inv2 := GameInventory.new()
	if not inv2.load_game(TEST_SAVE):
		print("[FAIL] load_game failed")
		fail += 1
	else:
		var match_ok := (inv2.get_count("scrap_metal") == 3 and inv2.get_count("cloth") == 2 and inv2.get_count("food") == 1 and inv2.get_count("water") == 1)
		print("[OK] Reloaded inventory match: ", match_ok)
		if not match_ok:
			fail += 1

	# 5. Confirm crate still cannot be looted after reload
	if crate.interact(inv2):
		print("[FAIL] Crate allowed looting after reload!")
		fail += 1
	else:
		print("[OK] Crate remains empty after reload")

	crate.free()

	# 6. Verify main scene loads with InventoryUI & SupplyCrate
	var main = load("res://scenes/main.tscn").instantiate()
	if main.find_child("InventoryUI", true, false) == null:
		print("[FAIL] InventoryUI missing in main.tscn")
		fail += 1
	else:
		print("[OK] InventoryUI present in main.tscn")
	if main.find_child("SupplyCrate", true, false) == null:
		print("[FAIL] SupplyCrate missing in main.tscn")
		fail += 1
	else:
		print("[OK] SupplyCrate present in main.tscn")
	main.free()

	print("=== Inventory & crate validation finished. Failed: ", fail, " ===")
	quit(0 if fail == 0 else 1)
