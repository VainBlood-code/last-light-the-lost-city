extends SceneTree

const REQUIRED_ASSETS = [
	"res://assets/characters/survivor.glb",
	"res://assets/characters/enemy_stalker.glb",
	"res://assets/environments/building_residential.glb",
	"res://assets/environments/building_commercial.glb",
	"res://assets/environments/road_segment.glb",
	"res://assets/environments/sidewalk_segment.glb",
	"res://assets/props/streetlight.glb",
	"res://assets/props/abandoned_car.glb",
	"res://assets/props/dead_tree.glb",
	"res://assets/props/supply_crate.glb",
	"res://assets/audio/footstep.ogg",
	"res://assets/audio/rain_loop.ogg",
	"res://assets/audio/enemy_growl.ogg",
	"res://assets/textures/concrete_albedo.png",
]

func _init() -> void:
	var missing := 0
	for path in REQUIRED_ASSETS:
		if ResourceLoader.exists(path):
			var res = load(path)
			if res != null:
				print("[OK] ", path)
				if path.ends_with(".glb") and res is PackedScene:
					var inst = res.instantiate()
					var anim = inst.find_child("AnimationPlayer", true, false)
					if anim is AnimationPlayer:
						print("     Animations: ", anim.get_animation_list())
					inst.free()
			else:
				print("[FAIL] Could not load ", path)
				missing += 1
		else:
			print("[MISSING] ", path)
			missing += 1

	var main_scene = load("res://scenes/main.tscn")
	if main_scene is PackedScene:
		print("[OK] Main scene loaded: res://scenes/main.tscn")
	else:
		print("[FAIL] Could not load res://scenes/main.tscn")
		missing += 1

	print("=== Validation finished. Missing/Failed: ", missing, " ===")
	quit(0 if missing == 0 else 1)
