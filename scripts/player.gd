extends CharacterBody3D
class_name PlayerController3D

signal stats_changed(stats: Dictionary)
signal weapon_changed(weapon_id: String)
signal weapon_ammo_changed(weapon_id: String)
signal damage_taken(amount: float, source: String)

const REVOLVER_ID := "aether_spark_revolver"
const WEAPON_DEFS := {
	"glowy_sword": {
		"name": "Glowy Sword", "model": "res://assets/weapons/glowy_sword.glb",
		"damage": 34.0, "range": 2.8, "cooldown": 0.72, "stamina": 10.0,
		"windup": 0.27, "duration": 0.82, "animation": "Sword Attack",
		"mount_scale": 115.0, "mount_offset": Vector3.ZERO,
		"mount_rotation": Vector3(deg_to_rad(90.0), 0.0, 0.0)
	},
	"hand_and_a_half": {
		"name": "Hand-and-a-Half Sword", "model": "res://assets/weapons/hand_and_a_half_sword.glb",
		"damage": 46.0, "range": 3.0, "cooldown": 1.05, "stamina": 18.0,
		"windup": 0.39, "duration": 1.0, "animation": "Sword Regular C",
		"mount_scale": 200.0, "mount_offset": Vector3.ZERO,
		"mount_rotation": Vector3(deg_to_rad(90.0), 0.0, 0.0)
	},
	"speed_ultra_blade": {
		"name": "Speed Ultra Blade", "model": "res://assets/weapons/speed_ultra_blade.glb",
		"damage": 22.0, "range": 2.55, "cooldown": 0.43, "stamina": 7.0,
		"windup": 0.14, "duration": 0.48, "animation": "Sword Regular A",
		"mount_scale": 200.0, "mount_offset": Vector3.ZERO,
		"mount_rotation": Vector3(deg_to_rad(90.0), 0.0, 0.0)
	},
	"aether_spark_revolver": {
		"name": "Aether Spark Revolver", "model": "res://assets/weapons/aether_spark_revolver/aether_spark_revolver.glb",
		"kind": "ranged", "damage": 30.0, "range": 22.0, "cooldown": 0.42, "stamina": 0.0,
		"windup": 0.0, "duration": 0.42, "animation": "Pistol Shoot",
		"mount_scale": 200.0, "mount_offset": Vector3.ZERO,
		"mount_rotation": Vector3(deg_to_rad(90.0), 0.0, 0.0),
		"ammo_capacity": 6, "reload_duration": 1.4, "knockback": 5.0,
		"muzzle_offset": Vector3(0, 0.145, 0)
	}
}

# ---------- Movement ----------
@export_group("Movement")
@export var walk_speed: float = 5.0
@export var sprint_speed: float = 8.2
@export var crouch_speed: float = 2.6
@export var ground_acceleration: float = 24.0
@export var ground_deceleration: float = 30.0
@export var air_acceleration: float = 8.0
@export var air_control: float = 0.75
@export var rotation_speed: float = 12.0

# ---------- Jumping ----------
@export_group("Jump")
@export var jump_velocity: float = 6.0
@export var gravity: float = 18.0
@export var fall_gravity_multiplier: float = 1.5
@export var jump_release_multiplier: float = 2.0
@export var coyote_time: float = 0.12
@export var jump_buffer_time: float = 0.14

# ---------- Crouching ----------
@export_group("Crouch")
@export var standing_capsule_height: float = 1.8
@export var crouching_capsule_height: float = 1.15
@export var crouch_transition_speed: float = 10.0

# ---------- Dash / Dodge ----------
@export_group("Dash")
@export var dash_enabled: bool = true
@export var dash_speed: float = 13.0
@export var dash_duration: float = 0.18
@export var dash_cooldown: float = 0.6

# ---------- Third-Person Camera ----------
@export_group("Camera")
@export var mouse_sensitivity: float = 0.0025
@export var touch_look_sensitivity: float = 0.005
@export var minimum_pitch_degrees: float = -55.0
@export var maximum_pitch_degrees: float = 35.0
@export var camera_follow_speed: float = 14.0
@export var base_fov: float = 72.0
@export var sprint_fov: float = 82.0

# ---------- Survival & Combat ----------
@export_group("Survival")
@export var max_health: float = 100.0
@export var max_stamina: float = 100.0
@export var max_hunger: float = 100.0
@export var max_thirst: float = 100.0
@export var health_regen_rate: float = 1.5
@export_range(0.0, 1.0, 0.01) var health_regen_needs_threshold: float = 0.30
@export var starvation_damage_interval: float = 1.0
@export var starvation_damage_amount: float = 1.0
@export var weapon_damage_multiplier: float = 1.0
@export var weapon_range_multiplier: float = 1.0
@export var dodge_cooldown: float = 1.0

var health: float = 100.0
var stamina: float = 100.0
var hunger: float = 100.0
var thirst: float = 100.0
var _attack_timer: float = 0.0
var _dodge_timer: float = 0.0
var _action_animation_timer: float = 0.0
var _starvation_damage_timer: float = 0.0
var _respawn_immunity_timer: float = 0.0

var camera_pivot: Node3D
var spring_arm: SpringArm3D
var camera: Camera3D
var model: Node3D
var capsule: CollisionShape3D
var anim_player: AnimationPlayer
var weapon_mount: Node3D
var weapon_instance: Node3D
var _weapon_skeleton: Skeleton3D
var _weapon_bone_idx: int = -1
var _weapon_mount_base_position: Vector3 = Vector3.ZERO
var _weapon_mount_base_rotation: Vector3 = Vector3.ZERO
var equipped_weapon_id: String = "glowy_sword"
var _attack_hit_timer: float = 0.0
var _pending_attack_target: Node
var _pending_attack_weapon_id: String = ""
var _reload_timer: float = 0.0
var _camera_recoil: float = 0.0
var _weapon_recoil: float = 0.0
var _weapon_kick: float = 0.0
var _tracer_timer: float = 0.0
var _impact_timer: float = 0.0
var _muzzle_flash_timer: float = 0.0
var _bullet_tracer: MeshInstance3D
var _bullet_tracer_mesh: ImmediateMesh
var _bullet_tracer_material: StandardMaterial3D
var _impact_marker: MeshInstance3D
var _muzzle_flash: OmniLight3D
var mobile_controls: Node
var inventory: GameInventory = GameInventory.new()
var inventory_ui: Node
var survival_hud: Node
var nearby_crate: Node

var _look_yaw: float = 0.0
var _look_pitch: float = -0.25
var _is_dead: bool = false
var _spawn_position: Vector3
var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _dash_timer: float = 0.0
var _dash_cooldown_timer: float = 0.0
var _dash_direction: Vector3 = Vector3.ZERO
var _crouching: bool = false
var _model_base_position: Vector3 = Vector3.ZERO
var _model_base_rotation: Vector3 = Vector3.ZERO
var _model_motion_phase: float = 0.0


func _ready() -> void:
	process_priority = 100
	camera_pivot = find_child("CameraPivot", true, false)
	spring_arm = find_child("SpringArm3D", true, false)
	camera = find_child("Camera3D", true, false)
	model = find_child("Model", false, false)
	capsule = find_child("CollisionShape3D", false, false)
	anim_player = find_child("AnimationPlayer", true, false)

	if camera_pivot:
		_look_yaw = camera_pivot.rotation.y
		_look_pitch = clamp(camera_pivot.rotation.x, deg_to_rad(minimum_pitch_degrees), deg_to_rad(maximum_pitch_degrees))
	if camera:
		camera.fov = base_fov
	if model:
		model.rotation.y = PI # start with its back to the camera
		_model_base_position = model.position
		_model_base_rotation = model.rotation
	if anim_player:
		_configure_character_animations()
	_setup_weapon_mount()
	_setup_shot_visuals()
	if spring_arm:
		spring_arm.add_excluded_object(get_rid())
		# A sphere cast stops the camera from clipping into walls
		var probe := SphereShape3D.new()
		probe.radius = 0.2
		spring_arm.shape = probe

	inventory.load_game()
	if WEAPON_DEFS.has(inventory.selected_weapon_id):
		equipped_weapon_id = inventory.selected_weapon_id
		_update_equipped_weapon()
	_play_anim("Idle")
	_apply_survival_state(inventory.survival_state)

	if health <= 0.0:
		health = max_health

	var root := get_tree().current_scene
	if root:
		var enemy := root.find_child("Enemy", true, false)
		if spring_arm and enemy is CollisionObject3D:
			spring_arm.add_excluded_object(enemy.get_rid())
		inventory_ui = root.find_child("InventoryUI", true, false)
		if inventory_ui and inventory_ui.has_method("bind_inventory"):
			inventory_ui.bind_inventory(inventory)
		if inventory_ui and inventory_ui.has_method("bind_player"):
			inventory_ui.bind_player(self)
		survival_hud = root.find_child("SurvivalHUD", true, false)
		if survival_hud and survival_hud.has_method("bind_player"):
			survival_hud.bind_player(self)
		mobile_controls = root.find_child("MobileControls", true, false)
		if mobile_controls:
			mobile_controls.connect("camera_look", _on_camera_look)
			mobile_controls.connect("action_triggered", _on_mobile_action)

	call_deferred("_snap_to_ground")
	_emit_stats()


func _process(_delta: float) -> void:
	_sync_weapon_mount_to_hand()


func _snap_to_ground() -> void:
	await get_tree().physics_frame
	var space := get_world_3d().direct_space_state
	# Start just above the player so roofs and overhead wires are not picked up
	var origin := global_position + Vector3.UP * 1.0
	var target := Vector3(global_position.x, -20.0, global_position.z)
	var query := PhysicsRayQueryParameters3D.create(origin, target)
	query.exclude = [get_rid()]
	var hit := space.intersect_ray(query)
	if not hit.is_empty():
		global_position.y = hit.position.y + 0.15
		velocity = Vector3.ZERO
	else:
		global_position.y = max(global_position.y, 1.5)
		velocity = Vector3.ZERO
	_spawn_position = global_position


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		_sync_survival_to_save()
		inventory.save_game()


func _die() -> void:
	_is_dead = true
	velocity = Vector3.ZERO
	_attack_hit_timer = 0.0
	_pending_attack_target = null
	_pending_attack_weapon_id = ""
	_play_anim("Death")
	await get_tree().create_timer(3.0).timeout
	if not is_inside_tree():
		return
	health = max_health
	stamina = max_stamina
	global_position = _spawn_position
	velocity = Vector3.ZERO
	_action_animation_timer = 0.0
	_is_dead = false
	_respawn_immunity_timer = 2.5
	_sync_survival_to_save()
	_emit_stats()


func get_stats() -> Dictionary:
	return {
		"health": health, "max_health": max_health,
		"stamina": stamina, "max_stamina": max_stamina,
		"hunger": hunger, "max_hunger": max_hunger,
		"thirst": thirst, "max_thirst": max_thirst,
	}


func _apply_survival_state(state: Dictionary) -> void:
	if state.is_empty():
		return
	health = clamp(float(state.get("health", max_health)), 0.0, max_health)
	stamina = clamp(float(state.get("stamina", max_stamina)), 0.0, max_stamina)
	hunger = clamp(float(state.get("hunger", max_hunger)), 0.0, max_hunger)
	thirst = clamp(float(state.get("thirst", max_thirst)), 0.0, max_thirst)


func _sync_survival_to_save() -> void:
	inventory.survival_state = get_stats()


func _emit_stats() -> void:
	stats_changed.emit(get_stats())


func take_damage(amount: float, source: String = "unknown") -> void:
	if amount <= 0.0 or _is_dead or _respawn_immunity_timer > 0.0:
		return
	health = max(0.0, health - amount)
	damage_taken.emit(amount, source)
	if health <= 0.0 and is_inside_tree():
		_die()
	else:
		_action_animation_timer = 0.35
		_play_anim("Hit")
	_sync_survival_to_save()
	_emit_stats()


func heal(amount: float) -> void:
	if amount <= 0.0:
		return
	health = min(max_health, health + amount)
	_sync_survival_to_save()
	_emit_stats()


func use_item(item_id: String) -> bool:
	if _is_dead or inventory == null or inventory.get_count(item_id) <= 0:
		return false
	match item_id:
		"food":
			if hunger >= max_hunger or not inventory.remove_item(item_id):
				return false
			hunger = max_hunger
		"water":
			if thirst >= max_thirst or not inventory.remove_item(item_id):
				return false
			thirst = max_thirst
		_:
			return false
	_sync_survival_to_save()
	inventory.save_game()
	_emit_stats()
	return true


func try_attack(target_override: Node = null) -> bool:
	var weapon: Dictionary = WEAPON_DEFS.get(equipped_weapon_id, {})
	if weapon.is_empty():
		return false
	var stamina_cost := float(weapon["stamina"])
	if _is_dead or _attack_timer > 0.0 or stamina < stamina_cost:
		return false
	var ranged := str(weapon.get("kind", "melee")) == "ranged"
	if ranged:
		if _reload_timer > 0.0:
			return false
		var ammo := int(inventory.weapon_ammo.get(REVOLVER_ID, int(weapon["ammo_capacity"])))
		if ammo <= 0:
			try_reload_weapon()
			return false
		inventory.weapon_ammo[REVOLVER_ID] = ammo - 1
	_attack_timer = float(weapon["cooldown"])
	_action_animation_timer = float(weapon["duration"])
	_attack_hit_timer = 0.0 if ranged else float(weapon["windup"])
	_pending_attack_target = target_override
	_pending_attack_weapon_id = equipped_weapon_id
	stamina = maxf(0.0, stamina - stamina_cost)
	var attack_animation := str(weapon["animation"])
	_play_anim(attack_animation)
	if anim_player and anim_player.has_animation(attack_animation):
		var clip_length := anim_player.get_animation(attack_animation).length
		anim_player.speed_scale = clip_length / maxf(float(weapon["duration"]), 0.1)
	if ranged:
		_apply_revolver_recoil()
		weapon_ammo_changed.emit(equipped_weapon_id)
		_resolve_attack_hit()
	_emit_stats()
	return true


func _resolve_attack_hit() -> void:
	var weapon: Dictionary = WEAPON_DEFS.get(_pending_attack_weapon_id, {})
	var enemy := _pending_attack_target
	if enemy == null and get_tree() and get_tree().current_scene:
		enemy = get_tree().current_scene.find_child("Enemy", true, false)
	_pending_attack_target = null
	_pending_attack_weapon_id = ""
	if weapon.is_empty() or _is_dead or not is_instance_valid(enemy):
		if str(weapon.get("kind", "melee")) == "ranged" and not _is_dead:
			_fire_ranged_weapon(weapon)
		return
	if str(weapon.get("kind", "melee")) == "ranged":
		_fire_ranged_weapon(weapon)
		return
	if enemy.has_method("take_damage") and enemy is Node3D and is_inside_tree() and enemy.is_inside_tree():
		if global_position.distance_to((enemy as Node3D).global_position) <= float(weapon["range"]) * weapon_range_multiplier:
			enemy.take_damage(float(weapon["damage"]) * weapon_damage_multiplier)


func get_weapon_options() -> Array[Dictionary]:
	var options: Array[Dictionary] = []
	for weapon_id in WEAPON_DEFS:
		var data: Dictionary = WEAPON_DEFS[weapon_id].duplicate()
		data["id"] = str(weapon_id)
		if data.has("ammo_capacity"):
			data["ammo"] = int(inventory.weapon_ammo.get(str(weapon_id), int(data["ammo_capacity"])))
			data["reloading"] = _reload_timer > 0.0 and str(weapon_id) == REVOLVER_ID
		options.append(data)
	return options


func get_weapon_status() -> Dictionary:
	var weapon: Dictionary = WEAPON_DEFS.get(equipped_weapon_id, {})
	var status := {"id": equipped_weapon_id, "name": str(weapon.get("name", ""))}
	if weapon.has("ammo_capacity"):
		status["ammo"] = int(inventory.weapon_ammo.get(equipped_weapon_id, int(weapon["ammo_capacity"])))
		status["capacity"] = int(weapon["ammo_capacity"])
		status["reloading"] = _reload_timer > 0.0
	return status


func equip_weapon(weapon_id: String) -> bool:
	if not WEAPON_DEFS.has(weapon_id):
		return false
	if equipped_weapon_id == weapon_id:
		return true
	equipped_weapon_id = weapon_id
	inventory.selected_weapon_id = weapon_id
	inventory.save_game()
	_update_equipped_weapon()
	weapon_changed.emit(weapon_id)
	return true


func try_reload_weapon() -> bool:
	var weapon: Dictionary = WEAPON_DEFS.get(equipped_weapon_id, {})
	if weapon.is_empty() or str(weapon.get("kind", "melee")) != "ranged" or _is_dead or _reload_timer > 0.0:
		return false
	var ammo_capacity := int(weapon["ammo_capacity"])
	if int(inventory.weapon_ammo.get(equipped_weapon_id, ammo_capacity)) >= ammo_capacity:
		return false
	_reload_timer = float(weapon["reload_duration"])
	_action_animation_timer = _reload_timer
	_play_anim("Pistol Reload")
	if anim_player and anim_player.has_animation("Pistol Reload"):
		anim_player.speed_scale = anim_player.get_animation("Pistol Reload").length / maxf(_reload_timer, 0.1)
	weapon_ammo_changed.emit(equipped_weapon_id)
	return true


func _setup_weapon_mount() -> void:
	_weapon_skeleton = _find_skeleton(model)
	if _weapon_skeleton == null:
		push_warning("Weapon mount could not find the player's Skeleton3D")
		return
	_weapon_bone_idx = _weapon_skeleton.find_bone("mixamorigRightHand")
	if _weapon_bone_idx < 0:
		push_warning("Weapon mount could not find mixamorigRightHand")
		return
	weapon_mount = Node3D.new()
	weapon_mount.name = "EquippedWeaponMount"
	add_child(weapon_mount)
	_update_equipped_weapon()
	_sync_weapon_mount_to_hand()


func _find_skeleton(node: Node) -> Skeleton3D:
	if node == null:
		return null
	if node is Skeleton3D:
		return node as Skeleton3D
	for child in node.get_children():
		var found := _find_skeleton(child)
		if found:
			return found
	return null


func _update_equipped_weapon() -> void:
	if weapon_mount == null:
		return
	if is_instance_valid(weapon_instance):
		weapon_instance.queue_free()
	weapon_instance = null
	var weapon: Dictionary = WEAPON_DEFS.get(equipped_weapon_id, {})
	if weapon.is_empty():
		return
	var packed := load(str(weapon["model"])) as PackedScene
	if packed == null:
		push_warning("Weapon model could not be loaded: " + str(weapon["model"]))
		return
	weapon_instance = packed.instantiate() as Node3D
	if weapon_instance == null:
		return
	_weapon_mount_base_position = weapon["mount_offset"]
	_weapon_mount_base_rotation = weapon.get("mount_rotation", Vector3.ZERO)
	_weapon_recoil = 0.0
	_weapon_kick = 0.0
	weapon_mount.visible = true
	weapon_mount.add_child(weapon_instance)
	weapon_instance.visible = true
	_sync_weapon_mount_to_hand()
	if str(weapon.get("kind", "melee")) == "ranged" and _action_animation_timer <= 0.0:
		_play_anim("Pistol Idle")
	elif _action_animation_timer <= 0.0:
		_play_anim("Idle")


func _setup_shot_visuals() -> void:
	_bullet_tracer_mesh = ImmediateMesh.new()
	_bullet_tracer_material = StandardMaterial3D.new()
	_bullet_tracer_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_bullet_tracer_material.albedo_color = Color(0.35, 0.9, 1.0, 0.95)
	_bullet_tracer_material.emission_enabled = true
	_bullet_tracer_material.emission = Color(0.12, 0.75, 1.0)
	_bullet_tracer_material.emission_energy_multiplier = 3.0
	_bullet_tracer = MeshInstance3D.new()
	_bullet_tracer.name = "ReusableBulletTracer"
	_bullet_tracer.mesh = _bullet_tracer_mesh
	_bullet_tracer.top_level = true
	_bullet_tracer.visible = false
	add_child(_bullet_tracer)

	var impact_mesh := SphereMesh.new()
	impact_mesh.radius = 0.055
	impact_mesh.height = 0.11
	var impact_material := StandardMaterial3D.new()
	impact_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	impact_material.albedo_color = Color(0.2, 0.85, 1.0)
	impact_material.emission_enabled = true
	impact_material.emission = Color(0.1, 0.65, 1.0)
	impact_material.emission_energy_multiplier = 2.5
	impact_mesh.material = impact_material
	_impact_marker = MeshInstance3D.new()
	_impact_marker.name = "ReusableShotImpact"
	_impact_marker.mesh = impact_mesh
	_impact_marker.top_level = true
	_impact_marker.visible = false
	add_child(_impact_marker)

	_muzzle_flash = OmniLight3D.new()
	_muzzle_flash.name = "ReusableMuzzleFlash"
	_muzzle_flash.light_color = Color(0.25, 0.8, 1.0)
	_muzzle_flash.omni_range = 0.65
	_muzzle_flash.light_energy = 0.0
	_muzzle_flash.shadow_enabled = false
	_muzzle_flash.top_level = true
	add_child(_muzzle_flash)


func _fire_ranged_weapon(weapon: Dictionary) -> void:
	if camera == null or not is_inside_tree():
		return
	var shot_range := float(weapon["range"]) * weapon_range_multiplier
	var aim_from := camera.global_position
	var aim_to := aim_from - camera.global_transform.basis.z * shot_range
	var space := get_world_3d().direct_space_state
	var aim_query := PhysicsRayQueryParameters3D.create(aim_from, aim_to)
	aim_query.exclude = [get_rid()]
	var aim_hit := space.intersect_ray(aim_query)
	var aim_point: Vector3 = aim_hit.get("position", aim_to)
	var muzzle: Vector3 = global_position + Vector3.UP * 1.4
	if is_instance_valid(weapon_instance):
		var muzzle_offset: Vector3 = weapon.get("muzzle_offset", Vector3.ZERO)
		muzzle = weapon_instance.to_global(muzzle_offset)
	var shot_direction := (aim_point - muzzle).normalized()
	if shot_direction.length_squared() < 0.001:
		shot_direction = -camera.global_transform.basis.z
	var shot_to := muzzle + shot_direction * shot_range
	var shot_query := PhysicsRayQueryParameters3D.create(muzzle, shot_to)
	shot_query.exclude = [get_rid()]
	var hit := space.intersect_ray(shot_query)
	var impact_point: Vector3 = hit.get("position", shot_to)
	_show_bullet_tracer(muzzle, impact_point)
	_muzzle_flash.global_position = muzzle
	_muzzle_flash.light_energy = 4.0
	_muzzle_flash_timer = 0.045
	if hit.is_empty():
		return
	var collider: Object = hit.get("collider")
	var hit_node: Node = null
	if collider is Node:
		hit_node = collider as Node
	while hit_node != null and not hit_node.has_method("apply_weapon_hit") and not hit_node.has_method("take_damage"):
		hit_node = hit_node.get_parent()
	if hit_node != null and hit_node.has_method("apply_weapon_hit"):
		var impulse := shot_direction * float(weapon.get("knockback", 0.0)) + Vector3.UP * 0.65
		hit_node.call("apply_weapon_hit", float(weapon["damage"]) * weapon_damage_multiplier, impulse)
	elif hit_node != null and hit_node.has_method("take_damage"):
		hit_node.call("take_damage", float(weapon["damage"]) * weapon_damage_multiplier)
	_impact_marker.global_position = impact_point
	_impact_marker.visible = true
	_impact_timer = 0.09


func _show_bullet_tracer(from: Vector3, to: Vector3) -> void:
	if _bullet_tracer_mesh == null or _bullet_tracer == null:
		return
	_bullet_tracer.global_transform = Transform3D.IDENTITY
	_bullet_tracer_mesh.clear_surfaces()
	_bullet_tracer_mesh.surface_begin(Mesh.PRIMITIVE_LINES, _bullet_tracer_material)
	_bullet_tracer_mesh.surface_add_vertex(from)
	_bullet_tracer_mesh.surface_add_vertex(to)
	_bullet_tracer_mesh.surface_end()
	_bullet_tracer.visible = true
	_tracer_timer = 0.055


func _apply_revolver_recoil() -> void:
	_camera_recoil = minf(_camera_recoil + deg_to_rad(1.35), deg_to_rad(7.0))
	_weapon_recoil = minf(_weapon_recoil + deg_to_rad(5.5), deg_to_rad(18.0))
	_weapon_kick = minf(_weapon_kick + 0.045, 0.12)
	if camera_pivot:
		camera_pivot.rotation.x = clampf(_look_pitch + _camera_recoil, deg_to_rad(minimum_pitch_degrees), deg_to_rad(maximum_pitch_degrees))
	_sync_weapon_mount_to_hand()


func _sync_weapon_mount_to_hand() -> void:
	if weapon_mount == null or _weapon_skeleton == null or _weapon_bone_idx < 0:
		return
	if not is_instance_valid(weapon_instance):
		return
	var weapon: Dictionary = WEAPON_DEFS.get(equipped_weapon_id, {})
	if weapon.is_empty():
		return
	var hand_pose := _weapon_skeleton.get_bone_global_pose(_weapon_bone_idx)
	var hand_transform := _weapon_skeleton.global_transform * hand_pose
	var local_rotation := _weapon_mount_base_rotation + Vector3(-_weapon_recoil, 0.0, 0.0)
	var local_position := _weapon_mount_base_position + Vector3(0.0, 0.0, _weapon_kick)
	var weapon_scale := Vector3.ONE * float(weapon.get("mount_scale", 1.0))
	var mount_local := Transform3D(Basis.from_euler(local_rotation).scaled(weapon_scale), local_position)
	weapon_mount.global_transform = hand_transform * mount_local


func try_dodge() -> bool:
	if _is_dead or _dodge_timer > 0.0 or stamina < 15.0:
		return false
	_attack_hit_timer = 0.0
	_pending_attack_target = null
	_pending_attack_weapon_id = ""
	_dodge_timer = dodge_cooldown
	_action_animation_timer = 0.7
	stamina = max(0.0, stamina - 15.0)
	var move_input := _get_move_input()
	_start_dash(move_input)
	if absf(move_input.x) > absf(move_input.y):
		_play_anim("DodgeRight" if move_input.x > 0.0 else "DodgeLeft")
	else:
		_play_anim("Dodge")
	_emit_stats()
	return true


func request_jump() -> void:
	if not _is_dead:
		_jump_buffer_timer = jump_buffer_time


func set_nearby_crate(crate: Node) -> void:
	nearby_crate = crate
	if inventory_ui and crate.has_method("can_interact") and crate.can_interact(inventory):
		var prompt := str(crate.get("prompt_text")) if "prompt_text" in crate else "Gather Supplies"
		inventory_ui.set_prompt("%s [E]" % prompt, true)


func clear_nearby_crate(crate: Node) -> void:
	if nearby_crate == crate:
		nearby_crate = null
		if inventory_ui:
			inventory_ui.set_prompt("", false)


func try_gather() -> bool:
	if nearby_crate and nearby_crate.has_method("interact"):
		if nearby_crate.interact(inventory):
			_action_animation_timer = 0.7
			_play_anim("Gather")
			_sync_survival_to_save()
			inventory.save_game()
			if inventory_ui:
				inventory_ui.set_prompt("", false)
			return true
	return false


func _on_camera_look(delta: Vector2, sens: float = -1.0) -> void:
	var s := touch_look_sensitivity if sens < 0.0 else sens
	_look_yaw -= delta.x * s
	_look_pitch = clamp(
		_look_pitch - delta.y * s,
		deg_to_rad(minimum_pitch_degrees),
		deg_to_rad(maximum_pitch_degrees)
	)
	if camera_pivot:
		camera_pivot.rotation.y = _look_yaw
		camera_pivot.rotation.x = clampf(_look_pitch + _camera_recoil, deg_to_rad(minimum_pitch_degrees), deg_to_rad(maximum_pitch_degrees))


func _on_mobile_action(action_name: String) -> void:
	match action_name:
		"action_attack":
			try_attack()
		"action_gather":
			try_gather()
		"action_dodge":
			try_dodge()
		"action_jump":
			request_jump()
		"action_backpack":
			if inventory_ui and inventory_ui.has_method("toggle_panel"):
				inventory_ui.toggle_panel()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_on_camera_look(event.relative, mouse_sensitivity)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			var next_mode := Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED
			Input.mouse_mode = next_mode
		elif event.button_index == MOUSE_BUTTON_LEFT and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			try_attack()
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		elif event.keycode == KEY_E:
			try_gather()
		elif event.keycode == KEY_F:
			try_attack()
		elif event.keycode == KEY_Q:
			try_dodge()
		elif event.keycode == KEY_1:
			equip_weapon("glowy_sword")
		elif event.keycode == KEY_2:
			equip_weapon("hand_and_a_half")
		elif event.keycode == KEY_3:
			equip_weapon("speed_ultra_blade")
		elif event.keycode == KEY_4:
			equip_weapon(REVOLVER_ID)
		elif event.keycode == KEY_R:
			try_reload_weapon()
		elif event.keycode == KEY_I or event.keycode == KEY_TAB:
			if inventory_ui and inventory_ui.has_method("toggle_panel"):
				inventory_ui.toggle_panel()


func _get_move_input() -> Vector2:
	var input_2d := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var wasd := Vector2(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
	).limit_length(1.0)
	if wasd.length() > input_2d.length():
		input_2d = wasd
	if mobile_controls and mobile_controls.has_method("get_move_vector"):
		var touch_vec: Vector2 = mobile_controls.get_move_vector()
		if touch_vec.length() > input_2d.length():
			input_2d = touch_vec
	return input_2d


func _get_camera_relative_direction(input_2d: Vector2) -> Vector3:
	if input_2d.length() < 0.01:
		return Vector3.ZERO
	var yaw_basis := Basis(Vector3.UP, _look_yaw)
	return (yaw_basis * Vector3(input_2d.x, 0.0, input_2d.y)).normalized()


func _physics_process(delta: float) -> void:
	if _is_dead:
		# Keep the death pose in place. Accumulating gravity here makes the
		# respawn inherit a large downward velocity and fall through the floor.
		velocity = Vector3.ZERO
		return
	if global_position.y < -8.0:
		global_position = _spawn_position
		velocity = Vector3.ZERO
		_respawn_immunity_timer = maxf(_respawn_immunity_timer, 1.0)
		_action_animation_timer = 0.0
		return

	var was_on_floor := is_on_floor()
	_update_timers(delta)
	_update_crouch(delta)

	if Input.is_action_just_pressed("ui_accept"):
		_jump_buffer_timer = jump_buffer_time

	if _dash_timer > 0.0:
		velocity.x = _dash_direction.x * dash_speed
		velocity.z = _dash_direction.z * dash_speed
	else:
		_process_movement(delta)

	move_and_slide()
	_animate_model_motion(delta)
	if not is_on_floor() and velocity.y < 0.0:
		_play_anim("JumpAir")
	elif not was_on_floor and is_on_floor():
		_action_animation_timer = 0.8
		_play_anim("JumpLand")

	# Smooth FOV punch when sprinting or dashing
	if camera:
		var sprinting := Input.is_key_pressed(KEY_SHIFT) and _get_move_input().length() > 0.1
		var want_fov := sprint_fov if (sprinting or _dash_timer > 0.0) else base_fov
		camera.fov = move_toward(camera.fov, want_fov, 35.0 * delta)

	if is_on_floor():
		_coyote_timer = coyote_time
		_try_consume_buffered_jump()

	stamina = min(max_stamina, stamina + 12.0 * delta)
	hunger = max(0.0, hunger - 0.15 * delta)
	thirst = max(0.0, thirst - 0.22 * delta)
	if hunger <= 0.0 or thirst <= 0.0:
		_starvation_damage_timer += delta
		if _starvation_damage_timer >= maxf(starvation_damage_interval, 0.01):
			_starvation_damage_timer -= maxf(starvation_damage_interval, 0.01)
			take_damage(starvation_damage_amount, "starvation")
	else:
		_starvation_damage_timer = 0.0
	if (
		not _is_dead
		and health < max_health
		and hunger >= max_hunger * health_regen_needs_threshold
		and thirst >= max_thirst * health_regen_needs_threshold
	):
		health = minf(max_health, health + health_regen_rate * delta)
		_sync_survival_to_save()
	_emit_stats()


func _update_timers(delta: float) -> void:
	_respawn_immunity_timer = maxf(0.0, _respawn_immunity_timer - delta)
	_attack_timer = maxf(0.0, _attack_timer - delta)
	if _attack_hit_timer > 0.0:
		_attack_hit_timer -= delta
		if _attack_hit_timer <= 0.0:
			_resolve_attack_hit()
	_dodge_timer = maxf(0.0, _dodge_timer - delta)
	if _reload_timer > 0.0:
		_reload_timer = maxf(0.0, _reload_timer - delta)
		if _reload_timer <= 0.0:
			inventory.weapon_ammo[REVOLVER_ID] = int(WEAPON_DEFS[REVOLVER_ID]["ammo_capacity"])
			inventory.save_game()
			weapon_ammo_changed.emit(REVOLVER_ID)
	_camera_recoil = move_toward(_camera_recoil, 0.0, deg_to_rad(22.0) * delta)
	_weapon_recoil = move_toward(_weapon_recoil, 0.0, deg_to_rad(100.0) * delta)
	_weapon_kick = move_toward(_weapon_kick, 0.0, 0.65 * delta)
	if camera_pivot:
		camera_pivot.rotation.x = clampf(_look_pitch + _camera_recoil, deg_to_rad(minimum_pitch_degrees), deg_to_rad(maximum_pitch_degrees))
	_sync_weapon_mount_to_hand()
	if _tracer_timer > 0.0:
		_tracer_timer = maxf(0.0, _tracer_timer - delta)
		if _tracer_timer <= 0.0 and _bullet_tracer:
			_bullet_tracer.visible = false
	if _impact_timer > 0.0:
		_impact_timer = maxf(0.0, _impact_timer - delta)
		if _impact_timer <= 0.0 and _impact_marker:
			_impact_marker.visible = false
	if _muzzle_flash_timer > 0.0:
		_muzzle_flash_timer = maxf(0.0, _muzzle_flash_timer - delta)
		if _muzzle_flash_timer <= 0.0 and _muzzle_flash:
			_muzzle_flash.light_energy = 0.0
	_jump_buffer_timer = maxf(0.0, _jump_buffer_timer - delta)
	_action_animation_timer = maxf(0.0, _action_animation_timer - delta)
	_dash_timer = maxf(0.0, _dash_timer - delta)
	_dash_cooldown_timer = maxf(0.0, _dash_cooldown_timer - delta)
	if not is_on_floor():
		_coyote_timer = maxf(0.0, _coyote_timer - delta)


func _process_movement(delta: float) -> void:
	var input_2d := _get_move_input()
	var direction := _get_camera_relative_direction(input_2d)

	_crouching = Input.is_key_pressed(KEY_C) or Input.is_key_pressed(KEY_CTRL)
	var sprinting := Input.is_key_pressed(KEY_SHIFT) and input_2d.length() > 0.1
	var target_speed := crouch_speed if _crouching else (sprint_speed if sprinting else walk_speed)
	var target_velocity := direction * target_speed
	var horiz := Vector3(velocity.x, 0.0, velocity.z)

	if is_on_floor():
		var rate := ground_acceleration if direction.length() > 0.01 else ground_deceleration
		horiz = horiz.move_toward(target_velocity, rate * delta)
		if _action_animation_timer <= 0.0:
			var is_moving := direction.length() > 0.1 or horiz.length() > 0.15
			if not is_moving:
				_play_anim("Idle")
			elif _crouching:
				_play_anim("Crouch")
			else:
				_play_anim("Sprint" if sprinting else "Walk")
	else:
		horiz = horiz.move_toward(target_velocity * air_control, air_acceleration * delta)

	velocity.x = horiz.x
	velocity.z = horiz.z

	# Rotate character model smoothly toward movement direction
	if model and direction.length() > 0.1:
		var target_angle := atan2(direction.x, direction.z) # model faces +Z
		model.rotation.y = lerp_angle(model.rotation.y, target_angle, rotation_speed * delta)

	if not is_on_floor():
		var g := gravity
		if velocity.y < 0.0:
			g *= fall_gravity_multiplier
		elif velocity.y > 0.0 and not Input.is_action_pressed("ui_accept"):
			g *= jump_release_multiplier
		velocity.y -= g * delta
	elif velocity.y < 0.0:
		velocity.y = 0.0

	_try_consume_buffered_jump()


func _try_consume_buffered_jump() -> void:
	if _jump_buffer_timer <= 0.0:
		return
	if _coyote_timer <= 0.0 and not is_on_floor():
		return
	velocity.y = jump_velocity
	_jump_buffer_timer = 0.0
	_coyote_timer = 0.0
	_play_anim("Jump")


func _start_dash(input_2d: Vector2) -> void:
	if not dash_enabled or _dash_cooldown_timer > 0.0 or _dash_timer > 0.0:
		return
	var dir := _get_camera_relative_direction(input_2d)
	if dir.length() > 0.1:
		_dash_direction = dir
	else:
		_dash_direction = (Basis(Vector3.UP, _look_yaw) * Vector3.FORWARD).normalized()
	_dash_timer = dash_duration
	_dash_cooldown_timer = dash_cooldown


func _update_crouch(delta: float) -> void:
	if capsule == null or not (capsule.shape is CapsuleShape3D):
		return
	var cs := capsule.shape as CapsuleShape3D
	var target_h := crouching_capsule_height if _crouching else standing_capsule_height
	cs.height = move_toward(cs.height, target_h, crouch_transition_speed * delta)
	capsule.position.y = cs.height * 0.5
	if camera_pivot:
		var target_cam_y := 1.15 if _crouching else 1.65
		camera_pivot.position.y = move_toward(camera_pivot.position.y, target_cam_y, crouch_transition_speed * delta)


func _animate_model_motion(delta: float) -> void:
	if model == null:
		return

	var horizontal_speed := Vector2(velocity.x, velocity.z).length()
	var bob := 0.0
	var roll := 0.0
	if is_on_floor() and horizontal_speed > 0.15:
		var speed_ratio := clampf(horizontal_speed / maxf(sprint_speed, 0.1), 0.0, 1.0)
		_model_motion_phase += delta * lerpf(6.0, 11.0, speed_ratio)
		bob = absf(sin(_model_motion_phase)) * lerpf(0.018, 0.05, speed_ratio)
		roll = sin(_model_motion_phase) * lerpf(0.004, 0.014, speed_ratio)
	else:
		_model_motion_phase = move_toward(_model_motion_phase, 0.0, delta * 3.0)
		if is_on_floor():
			bob = sin(Time.get_ticks_msec() * 0.0018) * 0.004
		else:
			bob = 0.012 if velocity.y > 0.0 else -0.008

	model.position.y = _model_base_position.y + bob
	model.rotation.z = _model_base_rotation.z + roll


func _play_anim(anim_name: String) -> void:
	if anim_player == null:
		return
	var aliases := {
		"Idle": "Idle Sword",
		"Walk": "Walk",
		"Sprint": "Sprint",
		"Crouch": "Crouch Walk",
		"Jump": "Jump Start",
		"JumpAir": "Jump air",
		"JumpLand": "Jump Land",
		"Attack": "Punch Jab",
		"Dodge": "Dodge back",
		"DodgeLeft": "Dodge left",
		"DodgeRight": "Dodge right",
		"Hit": "Hit Knockback",
		"Death": "Death D",
		"Gather": "Crawl",
	}
	var resolved_name: String = aliases.get(anim_name, anim_name)
	var current_weapon: Dictionary = WEAPON_DEFS.get(equipped_weapon_id, {})
	if anim_name == "Idle" and str(current_weapon.get("kind", "melee")) == "ranged":
		resolved_name = "Pistol Idle"
	if not anim_player.has_animation(resolved_name):
		return
	if anim_player.current_animation != resolved_name:
		anim_player.play(resolved_name, 0.12)
	anim_player.speed_scale = _animation_speed_for(resolved_name)


func _animation_speed_for(animation_name: String) -> float:
	var horizontal_speed := Vector2(velocity.x, velocity.z).length()
	match animation_name:
		"Walk":
			return clampf(horizontal_speed / maxf(walk_speed, 0.1), 0.35, 1.25)
		"Sprint":
			return clampf(horizontal_speed / maxf(sprint_speed, 0.1), 0.35, 1.25)
		"Crouch Walk":
			return clampf(horizontal_speed / maxf(crouch_speed, 0.1), 0.35, 1.25)
		_:
			return 1.0


func _configure_character_animations() -> void:
	for animation_name in ["Idle Sword", "Pistol Idle", "Walk", "Sprint", "Crouch Walk", "Jump air", "Run Anime", "Walk Backwards", "Strafe left", "Strafe right"]:
		if anim_player.has_animation(animation_name):
			anim_player.get_animation(animation_name).loop_mode = Animation.LOOP_LINEAR
