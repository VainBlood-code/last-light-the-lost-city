extends SceneTree

const ENV_ASSETS = [
	"res://assets/environments/tunnel_section.glb",
	"res://assets/environments/lab_room.glb",
	"res://assets/environments/store_section.glb",
	"res://assets/environments/industrial_structure.glb",
]

const DEMO_SCENES = [
	"res://scenes/demos/demo_tunnel.tscn",
	"res://scenes/demos/demo_lab.tscn",
	"res://scenes/demos/demo_store.tscn",
	"res://scenes/demos/demo_industrial.tscn",
]

func _init() -> void:
	var fail := 0
	for path in ENV_ASSETS:
		var res = load(path)
		if res is PackedScene:
			var inst = res.instantiate()
			var col_count := _count_type(inst, "StaticBody3D")
			var mesh_count := _count_type(inst, "MeshInstance3D")
			print("[OK] ", path, " | meshes=", mesh_count, " collisions=", col_count)
			inst.free()
		else:
			print("[FAIL] ", path)
			fail += 1
	for sp in DEMO_SCENES:
		var sc = load(sp)
		if sc is PackedScene:
			print("[OK] demo scene: ", sp)
		else:
			print("[FAIL] demo scene: ", sp)
			fail += 1
	print("=== Env kit validation finished. Failed: ", fail, " ===")
	quit(0 if fail == 0 else 1)

func _count_type(node: Node, tname: String) -> int:
	var c := 1 if node.is_class(tname) else 0
	for ch in node.get_children():
		c += _count_type(ch, tname)
	return c
