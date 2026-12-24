extends Control

const LOADING_SCENE := "res://scenes/ui/loading_screen.tscn"

@onready var content: VBoxContainer = $MenuContent
@onready var start_button: Button = $MenuContent/MenuButtons/StartButton
@onready var controls_button: Button = $MenuContent/MenuButtons/ControlsButton
@onready var quit_button: Button = $MenuContent/MenuButtons/QuitButton
@onready var controls_overlay: Control = $ControlsOverlay
@onready var close_controls_button: Button = $ControlsOverlay/Center/Card/Content/CloseButton

var _transitioning := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	modulate.a = 0.0
	start_button.pressed.connect(_start_game)
	controls_button.pressed.connect(_show_controls)
	quit_button.pressed.connect(_quit_game)
	close_controls_button.pressed.connect(_hide_controls)
	start_button.grab_focus.call_deferred()
	create_tween().tween_property(self, "modulate:a", 1.0, 0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _show_controls() -> void:
	controls_overlay.visible = true
	controls_overlay.modulate.a = 0.0
	create_tween().tween_property(controls_overlay, "modulate:a", 1.0, 0.18)
	close_controls_button.grab_focus()


func _hide_controls() -> void:
	controls_overlay.visible = false
	controls_button.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if controls_overlay.visible:
			_hide_controls()
			get_viewport().set_input_as_handled()


func _start_game() -> void:
	if _transitioning:
		return
	_transitioning = true
	var fade := create_tween()
	fade.tween_property(self, "modulate:a", 0.0, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	fade.tween_callback(_open_loading_screen)


func _open_loading_screen() -> void:
	var error := get_tree().change_scene_to_file(LOADING_SCENE)
	if error != OK:
		_transitioning = false
		modulate.a = 1.0
		push_error("Main menu could not open the loading scene: %s (error %d)" % [LOADING_SCENE, error])


func _quit_game() -> void:
	get_tree().quit()
