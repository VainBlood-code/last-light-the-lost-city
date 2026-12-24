extends Node

@export var cycle_duration_seconds: float = 300.0
@export var start_time: float = 0.28 # 0.0=midnight, 0.25=dawn, 0.5=noon, 0.75=dusk

var time_of_day: float = 0.28
var sun: DirectionalLight3D
var world_env: WorldEnvironment
var street_lamp: OmniLight3D


func _ready() -> void:
	time_of_day = start_time
	var root := get_parent()
	if root:
		sun = root.find_child("Sun", true, false)
		world_env = root.find_child("WorldEnvironment", true, false)
		street_lamp = root.find_child("StreetLampLight", true, false)
	_apply_cycle()


func _process(delta: float) -> void:
	if cycle_duration_seconds > 0.0:
		time_of_day = fmod(time_of_day + delta / cycle_duration_seconds, 1.0)
	_apply_cycle()


func _apply_cycle() -> void:
	var angle := (time_of_day - 0.25) * TAU
	var sun_height := sin(angle) # -1 night .. +1 noon
	var day_factor: float = clamp((sun_height + 0.15) / 0.55, 0.0, 1.0)

	if sun:
		sun.rotation.x = -angle
		sun.rotation.y = deg_to_rad(30.0)
		sun.light_energy = lerp(0.18, 1.4, day_factor)
		sun.light_color = Color(0.55, 0.65, 0.95).lerp(Color(1.0, 0.94, 0.82), day_factor)

	if street_lamp:
		street_lamp.light_energy = lerp(3.4, 0.0, day_factor)

	if world_env and world_env.environment:
		var env := world_env.environment
		env.ambient_light_energy = lerp(0.35, 0.85, day_factor)
		env.fog_light_color = Color(0.05, 0.07, 0.12).lerp(Color(0.62, 0.72, 0.86), day_factor)
		if env.sky and env.sky.sky_material is ProceduralSkyMaterial:
			var sky_mat: ProceduralSkyMaterial = env.sky.sky_material
			sky_mat.sky_top_color = Color(0.03, 0.05, 0.12).lerp(Color(0.22, 0.48, 0.86), day_factor)
			sky_mat.sky_horizon_color = Color(0.08, 0.1, 0.18).lerp(Color(0.72, 0.82, 0.94), day_factor)
			sky_mat.ground_horizon_color = sky_mat.sky_horizon_color
			sky_mat.sun_angle_max = 18.0
