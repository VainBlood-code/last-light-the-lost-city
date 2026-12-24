extends Control

const GAME_SCENE := "res://scenes/main.tscn"
const MINIMUM_DISPLAY_TIME := 0.65

@onready var atmosphere: ColorRect = $Atmosphere
@onready var progress_bar: ProgressBar = $Center/Stack/ProgressBar
@onready var status_label: Label = $Center/Stack/Status
@onready var error_box: VBoxContainer = $ErrorBox
@onready var error_label: Label = $ErrorBox/ErrorMessage
@onready var return_button: Button = $ErrorBox/ReturnButton

var _elapsed := 0.0
var _transition_started := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	atmosphere.material.set_shader_parameter("strength", 0.8)
	progress_bar.indeterminate = true
	error_box.visible = false
	return_button.pressed.connect(_return_to_menu)
	status_label.text = "LOADING LOST CITY..."


func _process(delta: float) -> void:
	if _transition_started:
		return
	_elapsed += delta
	if _elapsed >= MINIMUM_DISPLAY_TIME:
		_enter_game()


func _enter_game() -> void:
	if _transition_started:
		return
	_transition_started = true
	status_label.text = "PREPARING YOUR JOURNEY..."
	await get_tree().process_frame
	var error := get_tree().change_scene_to_file(GAME_SCENE)
	if error != OK:
		_transition_started = false
		_show_load_error("Could not enter the game scene (error %d)." % error)


func _show_load_error(message: String) -> void:
	status_label.text = "LOADING FAILED"
	error_label.text = message
	error_box.visible = true
	return_button.grab_focus()


func _return_to_menu() -> void:
	if _transition_started:
		return
	_transition_started = true
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
