class_name WeatherController
extends Node3D

## Dynamic Tropical Rainstorm, Mist & Thunder Controller (Locked Q6.3, Q3.5b, Q3.9).
## - Cycles naturally across Pelagus Island's 14-minute Day/Night loop:
##   CLEAR -> OVERCAST_MIST -> TROPICAL_RAINSTORM -> CLEARING.
## - Spawns GPU rain streaks around active camera, plays tropical rain/thunder cues,
##   muffles player footsteps by -35% for stealth, washes wet-mud thermal camo off
##   exposed Tapanuli Orangutans, and creates thunderclap windows for Gorilla advances!

enum WeatherState {
	CLEAR,
	OVERCAST_MIST,
	TROPICAL_RAINSTORM,
	CLEARING,
}

const STATE_NAMES: Array[String] = ["CLEAR", "OVERCAST_MIST", "TROPICAL_RAINSTORM", "CLEARING"]

var current_state: WeatherState = WeatherState.CLEAR
var rain_intensity: float = 0.0 ## [0.0 .. 1.0]
var wind_gust_multiplier: float = 1.0
var thunder_mask_remaining_sec: float = 0.0
var lightning_flash_energy: float = 0.0

var _state_timer_sec: float = 115.0
var _thunder_timer_sec: float = 18.0
var _rain_sfx_timer: float = 0.0
var _mud_wash_accum_sec: float = 0.0
var _rain_particles: GPUParticles3D = null
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	name = "WeatherController"
	add_to_group("weather_controller")
	add_to_group("weather")
	_rng.randomize()
	_build_rain_particles()


func _build_rain_particles() -> void:
	if DisplayServer.get_name().to_lower().contains("headless"):
		return
	_rain_particles = GPUParticles3D.new()
	_rain_particles.name = "TropicalRainParticles"
	_rain_particles.amount = 900
	_rain_particles.lifetime = 0.95
	_rain_particles.preprocess = 0.2
	_rain_particles.visibility_aabb = AABB(Vector3(-28.0, -18.0, -28.0), Vector3(56.0, 36.0, 56.0))
	_rain_particles.emitting = false

	var pmat := ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pmat.emission_box_extents = Vector3(22.0, 1.5, 22.0)
	pmat.direction = Vector3(-0.14, -1.0, 0.08).normalized()
	pmat.spread = 2.5
	pmat.initial_velocity_min = 24.0
	pmat.initial_velocity_max = 30.0
	pmat.gravity = Vector3(0.0, -9.8, 0.0)
	_rain_particles.process_material = pmat

	var drop_mesh := BoxMesh.new()
	drop_mesh.size = Vector3(0.016, 0.82, 0.016)
	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = Color(0.72, 0.82, 0.92, 0.42)
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drop_mesh.material = dmat
	_rain_particles.draw_pass_1 = drop_mesh
	add_child(_rain_particles)


func _physics_process(delta: float) -> void:
	step_weather(delta)


func step_weather(delta: float) -> void:
	_state_timer_sec -= delta
	if _state_timer_sec <= 0.0:
		_advance_natural_weather()

	var target_rain: float = 0.0
	match current_state:
		WeatherState.CLEAR:
			target_rain = 0.0
			wind_gust_multiplier = 1.0
		WeatherState.OVERCAST_MIST:
			target_rain = 0.15
			wind_gust_multiplier = 1.35
		WeatherState.TROPICAL_RAINSTORM:
			target_rain = 1.0
			wind_gust_multiplier = 2.35
		WeatherState.CLEARING:
			target_rain = 0.10
			wind_gust_multiplier = 1.15

	rain_intensity = move_toward(rain_intensity, target_rain, delta * 0.35)
	lightning_flash_energy = move_toward(lightning_flash_energy, 0.0, delta * 9.5)

	if thunder_mask_remaining_sec > 0.0:
		thunder_mask_remaining_sec = maxf(0.0, thunder_mask_remaining_sec - delta)

	if current_state == WeatherState.TROPICAL_RAINSTORM:
		_thunder_timer_sec -= delta
		if _thunder_timer_sec <= 0.0:
			trigger_thunderclap()
			_thunder_timer_sec = _rng.randf_range(16.0, 28.0)

		_rain_sfx_timer -= delta
		if _rain_sfx_timer <= 0.0:
			_rain_sfx_timer = 2.2
			var cam := get_viewport().get_camera_3d() if is_inside_tree() and get_viewport() != null else null
			var pos := cam.global_position if cam != null else global_position
			if has_node("/root/AudioDirector"):
				get_node("/root/AudioDirector").play_cue("rain_ambience", pos, 0.18)

		# Locked Q3.5b: Continuous heavy downpour washes wet-mud thermal camo off outdoor Tapanuli Orangutans!
		_mud_wash_accum_sec += delta
		if _mud_wash_accum_sec >= 8.0:
			_mud_wash_accum_sec = 0.0
			_wash_exposed_mud_camo()
	else:
		_mud_wash_accum_sec = 0.0

	if _rain_particles != null and is_inside_tree():
		var active_cam := get_viewport().get_camera_3d() if get_viewport() != null else null
		if active_cam != null:
			_rain_particles.global_position = active_cam.global_position + Vector3(0.0, 14.0, 0.0)
		_rain_particles.emitting = rain_intensity >= 0.25


func trigger_thunderclap() -> void:
	lightning_flash_energy = 2.6
	thunder_mask_remaining_sec = 4.2
	var cam := get_viewport().get_camera_3d() if is_inside_tree() and get_viewport() != null else null
	var pos := cam.global_position + Vector3(0.0, 35.0, 0.0) if cam != null else Vector3(0.0, 40.0, 0.0)
	if is_inside_tree() and has_node("/root/AudioDirector"):
		get_node("/root/AudioDirector").play_cue("thunderclap", pos, 0.24)


func force_weather_state(new_state: WeatherState, duration_sec: float = 120.0) -> void:
	current_state = new_state
	_state_timer_sec = duration_sec
	if new_state == WeatherState.TROPICAL_RAINSTORM:
		rain_intensity = 1.0
		_thunder_timer_sec = 6.0
	elif new_state == WeatherState.CLEAR:
		rain_intensity = 0.0


func cycle_debug_weather() -> String:
	var next_idx: int = (int(current_state) + 1) % 4
	force_weather_state(next_idx as WeatherState, 180.0)
	return STATE_NAMES[next_idx]


func is_raining() -> bool:
	return rain_intensity >= 0.45


func is_rain_or_storm() -> bool:
	return is_raining()


func is_thunder_mask_active() -> bool:
	return thunder_mask_remaining_sec > 0.0


## Locked Q6.3: Rain pattering on leaves muffles player footsteps by 35% for stealth!
func get_footstep_noise_multiplier() -> float:
	return lerpf(1.0, 0.65, clampf(rain_intensity, 0.0, 1.0))


func get_visibility_fog_bonus() -> float:
	return rain_intensity * 0.0065


func _advance_natural_weather() -> void:
	match current_state:
		WeatherState.CLEAR:
			current_state = WeatherState.OVERCAST_MIST
			_state_timer_sec = _rng.randf_range(70.0, 105.0)
		WeatherState.OVERCAST_MIST:
			current_state = WeatherState.TROPICAL_RAINSTORM
			_state_timer_sec = _rng.randf_range(85.0, 130.0)
			_thunder_timer_sec = 5.0
		WeatherState.TROPICAL_RAINSTORM:
			current_state = WeatherState.CLEARING
			_state_timer_sec = _rng.randf_range(45.0, 65.0)
		WeatherState.CLEARING:
			current_state = WeatherState.CLEAR
			_state_timer_sec = _rng.randf_range(110.0, 165.0)


func _wash_exposed_mud_camo() -> void:
	if not is_inside_tree():
		return
	for n: Node in get_tree().get_nodes_in_group("primates"):
		if n is PrimateAgent:
			var ape: PrimateAgent = n
			if ape.is_mud_masked and ape.state != PrimateAgent.AIState.DEAD:
				# Caves shield mud coat; open sky rain washes mud off!
				var in_cave := ape.global_position.distance_to(Vector3(210.0, 16.0, -55.0)) < 19.0 or ape.global_position.distance_to(Vector3(0.0, 50.0, -475.0)) < 22.0
				if not in_cave:
					ape.is_mud_masked = false
