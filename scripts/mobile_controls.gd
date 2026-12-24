extends CanvasLayer

signal camera_look(delta: Vector2)
signal action_triggered(action_name: String)

@export var dead_zone: float = 0.15
@export var max_radius: float = 64.0
@export var enabled_on_desktop: bool = true

var move_vector: Vector2 = Vector2.ZERO
var _joy_touch_id: int = -1
var _joy_origin: Vector2 = Vector2.ZERO
var _cam_touch_id: int = -1
var _cam_last_pos: Vector2 = Vector2.ZERO

@onready var root_control: Control = $Root
@onready var joy_base: Control = $Root/JoystickArea/Base
@onready var joy_knob: Control = $Root/JoystickArea/Base/Knob
@onready var btn_gather: Button = $Root/ActionGrid/GatherBtn
@onready var btn_attack: Button = $Root/ActionGrid/AttackBtn
@onready var btn_dodge: Button = $Root/ActionGrid/DodgeBtn
@onready var btn_backpack: Button = $Root/ActionGrid/BackpackBtn
@onready var btn_jump: Button = $Root/ActionGrid/JumpBtn


func _ready() -> void:
	if not OS.has_feature("mobile") and not enabled_on_desktop:
		visible = false
	btn_gather.pressed.connect(func(): _fire_action("action_gather"))
	btn_attack.pressed.connect(func(): _fire_action("action_attack"))
	btn_dodge.pressed.connect(func(): _fire_action("action_dodge"))
	btn_backpack.pressed.connect(func(): _fire_action("action_backpack"))
	btn_jump.pressed.connect(func(): _fire_action("action_jump"))


func _fire_action(action_name: String) -> void:
	action_triggered.emit(action_name)


func get_move_vector() -> Vector2:
	return move_vector


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_F1:
		visible = not visible
		return

	if not visible:
		_release_joystick()
		return

	# With the mouse captured, mouse look is active: ignore the touches emulated from it
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		return

	var screen_size := get_viewport().get_visible_rect().size

	if event is InputEventScreenTouch:
		if event.pressed:
			if _is_on_button(event.position):
				return
			# Left half -> virtual joystick
			if event.position.x < screen_size.x * 0.45 and _joy_touch_id == -1:
				_joy_touch_id = event.index
				_joy_origin = joy_base.global_position + joy_base.size * 0.5
				_update_joystick(event.position)
			# Right half -> camera drag (buttons already consume touches above this layer)
			elif event.position.x >= screen_size.x * 0.45 and _cam_touch_id == -1:
				_cam_touch_id = event.index
				_cam_last_pos = event.position
		else:
			if event.index == _joy_touch_id:
				_release_joystick()
			elif event.index == _cam_touch_id:
				_cam_touch_id = -1

	elif event is InputEventScreenDrag:
		if event.index == _joy_touch_id:
			_update_joystick(event.position)
		elif event.index == _cam_touch_id:
			var delta: Vector2 = event.position - _cam_last_pos
			_cam_last_pos = event.position
			camera_look.emit(delta)


func _release_joystick() -> void:
	_joy_touch_id = -1
	move_vector = Vector2.ZERO
	joy_knob.position = (joy_base.size - joy_knob.size) * 0.5


# Buttons only react to the first finger, so handle extra fingers here
# (for example, attacking while the other thumb holds the joystick)
func _input(event: InputEvent) -> void:
	if not visible or not (event is InputEventScreenTouch) or not event.pressed or event.index == 0:
		return
	for button in [btn_gather, btn_attack, btn_dodge, btn_backpack, btn_jump]:
		if button.get_global_rect().has_point(event.position):
			button.pressed.emit()


func _is_on_button(pos: Vector2) -> bool:
	for button in [btn_gather, btn_attack, btn_dodge, btn_backpack, btn_jump]:
		if button.get_global_rect().has_point(pos):
			return true
	return false


func _update_joystick(touch_pos: Vector2) -> void:
	var offset := touch_pos - _joy_origin
	var clamped := offset.limit_length(max_radius)
	joy_knob.position = (joy_base.size - joy_knob.size) * 0.5 + clamped
	var norm := clamped / max_radius
	var mag := norm.length()
	if mag < dead_zone:
		move_vector = Vector2.ZERO
	else:
		var scaled := (mag - dead_zone) / (1.0 - dead_zone)
		move_vector = norm.normalized() * clamp(scaled, 0.0, 1.0)
