extends SceneTree

func _init() -> void:
	var fail := 0
	var main_res = load("res://scenes/main.tscn")
	if not (main_res is PackedScene):
		print("[FAIL] Could not load main.tscn")
		quit(1)
		return

	var main = main_res.instantiate()
	var mc = main.find_child("MobileControls", true, false)
	if mc == null:
		print("[FAIL] MobileControls missing in main.tscn")
		fail += 1
	else:
		print("[OK] MobileControls present")
		for bname in ["GatherBtn", "AttackBtn", "DodgeBtn", "BackpackBtn", "JumpBtn"]:
			if mc.find_child(bname, true, false) != null:
				print("[OK] Button present: ", bname)
			else:
				print("[FAIL] Missing button: ", bname)
				fail += 1

	var player = main.find_child("Player", true, false)
	if player == null:
		print("[FAIL] Player missing")
		fail += 1
	else:
		var camera: Node = player.find_child("Camera3D", true, false)
		if camera is Camera3D:
			print("[OK] Player script ready; nested camera present")
		else:
			print("[FAIL] Camera3D missing under Player")
			fail += 1

	main.free()
	print("=== Mobile UI validation finished. Failed: ", fail, " ===")
	quit(0 if fail == 0 else 1)
