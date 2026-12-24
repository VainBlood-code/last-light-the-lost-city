extends CanvasLayer

@onready var health_bar: ProgressBar = $Panel/Margin/Rows/HealthRow/HealthBar
@onready var stamina_bar: ProgressBar = $Panel/Margin/Rows/StaminaRow/StaminaBar
@onready var hunger_bar: ProgressBar = $Panel/Margin/Rows/HungerRow/HungerBar
@onready var thirst_bar: ProgressBar = $Panel/Margin/Rows/ThirstRow/ThirstBar
@onready var health_value: Label = $Panel/Margin/Rows/HealthRow/Value
@onready var stamina_value: Label = $Panel/Margin/Rows/StaminaRow/Value
@onready var hunger_value: Label = $Panel/Margin/Rows/HungerRow/Value
@onready var thirst_value: Label = $Panel/Margin/Rows/ThirstRow/Value
@onready var crosshair: Label = $Crosshair
@onready var weapon_info: Label = $WeaponInfo
@onready var damage_notice: Label = $DamageNotice
var _bound_player: Node
var _damage_notice_timer: float = 0.0


func bind_player(player: Node) -> void:
	_bound_player = player
	if player and player.has_signal("damage_taken"):
		var damage_callback := Callable(self, "_on_damage_taken")
		if not player.is_connected("damage_taken", damage_callback):
			player.connect("damage_taken", damage_callback)
	if player and player.has_signal("stats_changed"):
		player.connect("stats_changed", update_stats)
		if player.has_method("get_stats"):
			update_stats(player.get_stats())
	if player and player.has_method("get_weapon_status"):
		var weapon_callback := Callable(self, "_on_weapon_changed")
		if player.has_signal("weapon_changed") and not player.is_connected("weapon_changed", weapon_callback):
			player.connect("weapon_changed", weapon_callback)
		if player.has_signal("weapon_ammo_changed") and not player.is_connected("weapon_ammo_changed", weapon_callback):
			player.connect("weapon_ammo_changed", weapon_callback)
		_update_weapon_status(player.get_weapon_status())


func _process(delta: float) -> void:
	if _damage_notice_timer > 0.0:
		_damage_notice_timer = maxf(0.0, _damage_notice_timer - delta)
		if _damage_notice_timer <= 0.0 and damage_notice:
			damage_notice.visible = false


func _on_damage_taken(amount: float, source: String) -> void:
	if damage_notice == null:
		return
	var cause := "ENEMY" if source == "enemy" else ("STARVATION" if source == "starvation" else source.to_upper())
	damage_notice.text = "DAMAGE: %s  -%d HP" % [cause, roundi(amount)]
	damage_notice.visible = true
	_damage_notice_timer = 1.6


func _on_weapon_changed(_weapon_id: String) -> void:
	if _bound_player and _bound_player.has_method("get_weapon_status"):
		_update_weapon_status(_bound_player.get_weapon_status())


func _update_weapon_status(status: Dictionary) -> void:
	var is_revolver := str(status.get("id", "")) == "aether_spark_revolver"
	if crosshair:
		crosshair.visible = is_revolver
	if weapon_info:
		weapon_info.visible = is_revolver
		if is_revolver:
			var suffix := "  RELOADING" if bool(status.get("reloading", false)) else ""
			weapon_info.text = "AETHER SPARK REVOLVER   %d / %d%s" % [int(status.get("ammo", 0)), int(status.get("capacity", 6)), suffix]


func update_stats(stats: Dictionary) -> void:
	_set_stat(health_bar, health_value, stats, "health", "max_health")
	_set_stat(stamina_bar, stamina_value, stats, "stamina", "max_stamina")
	_set_stat(hunger_bar, hunger_value, stats, "hunger", "max_hunger")
	_set_stat(thirst_bar, thirst_value, stats, "thirst", "max_thirst")


func _set_stat(bar: ProgressBar, value_label: Label, stats: Dictionary, value_key: String, max_key: String) -> void:
	if bar == null or value_label == null:
		return
	var maximum := maxf(float(stats.get(max_key, 100.0)), 1.0)
	var value := clampf(float(stats.get(value_key, maximum)), 0.0, maximum)
	bar.max_value = maximum
	bar.value = value
	value_label.text = "%d / %d" % [roundi(value), roundi(maximum)]
