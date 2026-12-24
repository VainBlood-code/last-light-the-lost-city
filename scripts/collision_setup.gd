extends Node3D

@export var auto_generate_collisions: bool = true
@export var skip_existing: bool = true
@export var min_bounds_size: float = 0.25

# Substrings (lowercase) of mesh/node names that should NEVER get collision
const SKIP_KEYWORDS := [
	"line", "stripe", "marking", "paint", "decal", "crosswalk",
	"label", "wire", "cable", "leaf", "leaves", "foliage",
	"grass", "flower", "petal", "paper", "trash", "glass_pane",
	"curtain", "poster", "sticker", "shadow", "light", "lamp_bulb",
	"emissive", "glow", "effect", "fx", "particle",
]


func _ready() -> void:
	if auto_generate_collisions:
		var counts := {"created": 0, "skipped": 0}
		_apply_collisions(self, counts)
		print("[CollisionSetup] Created ", counts["created"], " solid colliders, skipped ", counts["skipped"], " decorative meshes in ", name)


func _should_skip(node: MeshInstance3D) -> bool:
	var aabb := node.get_aabb()
	var size := aabb.size * node.global_transform.basis.get_scale().abs()
	# Decorative meshes must be filtered before the broad road/pavement check.
	# Crosswalk stripes are often wide and thin, so treating every large flat
	# mesh as pavement creates solid collision on top of painted markings.
	var ancestor: Node = node
	while ancestor != null:
		var node_name := ancestor.name.to_lower()
		for kw in SKIP_KEYWORDS:
			if kw in node_name:
				return true
		ancestor = ancestor.get_parent()

	# Large flat surfaces are roads and pavements and should remain solid.
	if size.y < 0.5 and min(size.x, size.z) >= 2.0:
		return false

	# Check bounding box: skip tiny or paper-thin floating markings/lines
	var max_dim: float = max(size.x, max(size.y, size.z))
	if max_dim < min_bounds_size:
		return true

	# Very thin horizontal strips (like road lines / decals) have tiny Y height and small width
	if size.y < 0.04 and min(size.x, size.z) < 0.6:
		return true

	return false


func _apply_collisions(node: Node, counts: Dictionary) -> void:
	if node is MeshInstance3D and node.mesh != null:
		if _should_skip(node):
			counts["skipped"] += 1
		else:
			var has_col := false
			if skip_existing:
				for ch in node.get_children():
					if ch is StaticBody3D:
						has_col = true
						break
			if not has_col:
				node.create_trimesh_collision()
				counts["created"] += 1
	for ch in node.get_children():
		_apply_collisions(ch, counts)
