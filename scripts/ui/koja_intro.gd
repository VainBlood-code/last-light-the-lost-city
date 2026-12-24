extends Control

const MENU_SCENE := "res://scenes/ui/main_menu.tscn"

@onready var backdrop: ColorRect = $Backdrop
@onready var atmosphere: ColorRect = $Atmosphere
@onready var logo_holder: Control = $Center/Stack/LogoHolder
@onready var logo: TextureRect = $Center/Stack/LogoHolder/Logo
@onready var sweep: TextureRect = $Center/Stack/LogoHolder/Sweep
@onready var studio_name: Label = $Center/Stack/StudioName
@onready var tagline: Label = $Center/Stack/Tagline
@onready var skip_hint: Label = $SkipHint

var _intro_tween: Tween
var _transition_started := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	backdrop.color = Color.BLACK
	atmosphere.material.set_shader_parameter("strength", 0.0)
	logo_holder.scale = Vector2(0.82, 0.82)
	logo.modulate.a = 0.0
	sweep.modulate.a = 0.0
	studio_name.modulate.a = 0.0
	tagline.modulate.a = 0.0
	skip_hint.modulate.a = 0.0
	var sweep_material := sweep.material as ShaderMaterial
	sweep_material.set_shader_parameter("sweep", -0.35)
	_play_intro()


func _play_intro() -> void:
	_intro_tween = create_tween()
	_intro_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_intro_tween.tween_property(backdrop, "color", Color("030815"), 1.15)
	_intro_tween.parallel().tween_method(_set_atmosphere_strength, 0.0, 1.0, 1.7)
	_intro_tween.parallel().tween_property(skip_hint, "modulate:a", 0.62, 1.0)
	_intro_tween.tween_interval(0.25)
	_intro_tween.tween_property(logo, "modulate:a", 1.0, 0.45)
	_intro_tween.parallel().tween_property(logo_holder, "scale", Vector2.ONE, 0.75).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_intro_tween.parallel().tween_property(sweep, "modulate:a", 1.0, 0.2)
	_intro_tween.parallel().tween_property(sweep.material, "shader_parameter/sweep", 1.55, 1.05).from(-0.35)
	_intro_tween.tween_property(studio_name, "modulate:a", 1.0, 0.65)
	_intro_tween.parallel().tween_property(tagline, "modulate:a", 0.72, 0.8)
	_intro_tween.tween_interval(1.7)
	_intro_tween.tween_callback(_begin_transition)


func _set_atmosphere_strength(value: float) -> void:
	atmosphere.material.set_shader_parameter("strength", value)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		_begin_transition()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_begin_transition()
	elif event is InputEventScreenTouch and event.pressed:
		_begin_transition()


func _begin_transition() -> void:
	if _transition_started:
		return
	_transition_started = true
	if _intro_tween and _intro_tween.is_running():
		_intro_tween.kill()
	var fade := create_tween()
	fade.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	fade.tween_property(self, "modulate:a", 0.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	fade.tween_callback(_change_to_game)


func _change_to_game() -> void:
	var error := get_tree().change_scene_to_file(MENU_SCENE)
	if error != OK:
		_transition_started = false
		modulate.a = 1.0
		push_error("KOJA intro could not load the menu scene: %s (error %d)" % [MENU_SCENE, error])
