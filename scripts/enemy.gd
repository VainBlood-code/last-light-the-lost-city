extends CharacterBody3D

signal died

@export var patrol_speed: float = 2.0
@export var chase_speed: float = 4.2
@export var detection_range: float = 12.0
@export var max_health: float = 50.0
@export var attack_damage: float = 10.0
@export var attack_range: float = 1.8
@export var attack_cooldown: float = 1.5

var health: float = 50.0
var is_dead: bool = false
var _attack_timer: float = 0.0
var _home: Vector3
var target: Node3D
var anim_player: AnimationPlayer
var _weapon_knockback: Vector3 = Vector3.ZERO
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

func _ready() -> void:
	health = max_health
	_home = global_position
	anim_player = find_child("AnimationPlayer", true, false)
	if get_tree().current_scene:
		target = get_tree().current_scene.find_child("Player", true, false)
	if anim_player and anim_player.has_animation("Idle"):
		anim_player.play("Idle")
	if anim_player:
		for looped in ["Idle", "Walk", "Run", "Attack"]:
			if anim_player.has_animation(looped):
				anim_player.get_animation(looped).loop_mode = Animation.LOOP_LINEAR

func take_damage(amount: float) -> bool:
	if is_dead or amount <= 0.0:
		return false
	health = max(0.0, health - amount)
	if health <= 0.0:
		is_dead = true
		velocity = Vector3.ZERO
		if has_node("CollisionShape3D"):
			$CollisionShape3D.set_deferred("disabled", true)
		_play_anim("Death")
		died.emit()
	return true


func apply_weapon_hit(amount: float, impulse: Vector3) -> void:
	if not take_damage(amount) or is_dead:
		return
	_weapon_knockback += Vector3(impulse.x, 0.0, impulse.z)
	velocity.y = maxf(velocity.y, impulse.y)

func _physics_process(delta: float) -> void:
	if is_dead:
		return
	if _attack_timer > 0.0:
		_attack_timer -= delta
	if not is_on_floor():
		velocity.y -= gravity * delta

	if target:
		var dist := global_position.distance_to(target.global_position)
		if "health" in target and target.health <= 0.0:
			global_position = _home # go back so the player does not respawn under attack
			velocity.x = 0
			velocity.z = 0
			_play_anim("Idle")
		elif dist < detection_range and dist > attack_range:
			var dir := target.global_position - global_position
			dir.y = 0
			dir = dir.normalized()
			velocity.x = dir.x * chase_speed
			velocity.z = dir.z * chase_speed
			look_at(Vector3(target.global_position.x, global_position.y, target.global_position.z), Vector3.UP, true) # model faces +Z
			_play_anim("Run")
		elif dist <= attack_range:
			velocity.x = 0
			velocity.z = 0
			_play_anim("Attack")
			if _attack_timer <= 0.0 and target.has_method("take_damage"):
				target.take_damage(attack_damage, "enemy")
				_attack_timer = attack_cooldown
		else:
			velocity.x = 0
			velocity.z = 0
			_play_anim("Idle")

	velocity.x += _weapon_knockback.x
	velocity.z += _weapon_knockback.z
	_weapon_knockback = _weapon_knockback.move_toward(Vector3.ZERO, 14.0 * delta)
	move_and_slide()

func _play_anim(anim_name: String) -> void:
	if anim_player and anim_player.has_animation(anim_name) and anim_player.current_animation != anim_name:
		anim_player.play(anim_name)
