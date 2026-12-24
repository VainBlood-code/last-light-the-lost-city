extends SceneTree

func _init() -> void:
	var fail := 0
	var main = load("res://scenes/main.tscn").instantiate()
	var player = main.find_child("Player", true, false)
	var enemy = main.find_child("Enemy", true, false)
	var hud = main.find_child("SurvivalHUD", true, false)

	if player == null or enemy == null or hud == null:
		print("[FAIL] Missing Player, Enemy, or SurvivalHUD in main.tscn")
		quit(1)
		return

	# 1. Player damage & heal
	player.take_damage(30.0)
	if abs(player.health - 70.0) > 0.01:
		print("[FAIL] Expected player health 70, got ", player.health)
		fail += 1
	else:
		print("[OK] Player damage works: health=", player.health)

	player.heal(20.0)
	if abs(player.health - 90.0) > 0.01:
		print("[FAIL] Expected player health 90, got ", player.health)
		fail += 1
	else:
		print("[OK] Player heal works: health=", player.health)

	# 2. Attack & cooldown
	var atk1: bool = player.try_attack(enemy)
	var atk2: bool = player.try_attack(enemy)
	if not atk1 or atk2:
		print("[FAIL] Attack cooldown failed: atk1=", atk1, " atk2=", atk2)
		fail += 1
	else:
		print("[OK] Attack & cooldown work: enemy health=", enemy.health)

	# 3. Enemy death
	enemy.take_damage(100.0)
	if not enemy.is_dead or enemy.health != 0.0:
		print("[FAIL] Enemy did not die properly")
		fail += 1
	else:
		print("[OK] Enemy death works")

	# 4. Dodge & cooldown
	var d1: bool = player.try_dodge()
	var d2: bool = player.try_dodge()
	if not d1 or d2:
		print("[FAIL] Dodge cooldown failed: d1=", d1, " d2=", d2)
		fail += 1
	else:
		print("[OK] Dodge & cooldown work: stamina=", player.stamina)

	main.free()
	print("=== Combat & survival validation finished. Failed: ", fail, " ===")
	quit(0 if fail == 0 else 1)
