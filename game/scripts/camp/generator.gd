class_name CampGenerator
extends StaticBody3D

## Noisy Portable Fuel Generator.
## Powers Cryo-Cooler & Camp Floodlights, but raises acoustic Base Heat while running.
## Can be flipped/smashed by raiding Gorillas and repaired with a Repair Kit.

const MAX_FUEL_SEC: float = 1080.0 ## Locked 18m (0.75 of 24m / 1,440s unified island clock!)
const HEAT_PER_SEC_WHEN_RUNNING: float = 0.035 # ~2.1 heat/min
const MAX_HP: float = 120.0

var is_running: bool = true
var fuel_sec: float = 1080.0
var hp: float = MAX_HP
var is_broken: bool = false
var _hum_timer: float = 0.0
var _vib_phase: float = 0.0
var _base_local_y: float = 0.0
var _base_y_recorded: bool = false
var _last_emitted_fuel_pct: int = -1
var _low_fuel_warned: bool = false
var _exhaust_particles: CPUParticles3D = null


func _ready() -> void:
	add_to_group("camp_structures")
	add_to_group("camp_generator")
	if not DisplayServer.get_name().to_lower().contains("headless"):
		_build_exhaust_plume()
	_emit_state()


func _build_exhaust_plume() -> void:
	_exhaust_particles = CPUParticles3D.new()
	_exhaust_particles.name = "DieselExhaustPlume"
	_exhaust_particles.amount = 14
	_exhaust_particles.lifetime = 1.4
	_exhaust_particles.position = Vector3(-0.34, 0.98, -0.20)
	_exhaust_particles.direction = Vector3(-0.15, 1.0, 0.08).normalized()
	_exhaust_particles.spread = 18.0
	_exhaust_particles.gravity = Vector3(0.18, 0.55, 0.0)
	_exhaust_particles.initial_velocity_min = 0.35
	_exhaust_particles.initial_velocity_max = 0.75
	var qm := QuadMesh.new()
	qm.size = Vector2(0.16, 0.16)
	if ResourceLoader.exists("res://shaders/lookdev_soft_wisp.gdshader"):
		var sm := ShaderMaterial.new()
		sm.shader = load("res://shaders/lookdev_soft_wisp.gdshader") as Shader
		sm.set_shader_parameter("wisp_color", Color(0.24, 0.26, 0.28, 0.22))
		qm.material = sm
	else:
		var std := StandardMaterial3D.new()
		std.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		std.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		std.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		std.albedo_color = Color(0.24, 0.26, 0.28, 0.22)
		qm.material = std
	_exhaust_particles.mesh = qm
	add_child(_exhaust_particles)


func _physics_process(delta: float) -> void:
	if not _base_y_recorded:
		_base_local_y = position.y
		_base_y_recorded = true
	step_generator(delta)
	# Fixes Flaw B4: Real 3D audible generator hum + tactile engine vibration while running!
	if is_running and not is_broken and fuel_sec > 0.0:
		_vib_phase += delta * 46.0
		position.y = _base_local_y + sin(_vib_phase) * 0.008
		if _exhaust_particles != null:
			_exhaust_particles.emitting = true
		_hum_timer -= delta
		if _hum_timer <= 0.0:
			_hum_timer = 0.38
			if is_inside_tree() and has_node("/root/AudioDirector"):
				get_node("/root/AudioDirector").play_cue("generator_hum", global_position, 0.22)
	else:
		position.y = _base_local_y
		_hum_timer = 0.0
		if _exhaust_particles != null:
			_exhaust_particles.emitting = false


func step_generator(delta: float) -> void:
	if not is_running or is_broken:
		return
	fuel_sec = maxf(0.0, fuel_sec - delta)
	if is_inside_tree() and has_node("/root/IslandBlackboard"):
		get_node("/root/IslandBlackboard").add_base_heat(HEAT_PER_SEC_WHEN_RUNNING * delta)
	var fuel_ratio := fuel_sec / MAX_FUEL_SEC
	var fuel_pct := int(fuel_ratio * 100.0)
	if fuel_ratio < 0.15 and not _low_fuel_warned:
		_low_fuel_warned = true
		if is_inside_tree() and has_node("/root/EventBus"):
			get_node("/root/EventBus").radio_voice_line.emit("SYSTEM", "URGENT: Forward Camp Generator fuel below 15% — refuel soon or Cryo-Cooler will lose power!", 5.0)
	if fuel_sec <= 0.0:
		is_running = false
		_emit_state()
	elif fuel_pct != _last_emitted_fuel_pct:
		_emit_state()


func toggle_power() -> bool:
	if is_broken or fuel_sec <= 0.0:
		is_running = false
		_emit_state()
		return false
	is_running = not is_running
	_emit_state()
	return is_running


func refuel(amount_sec: float = 240.0) -> void:
	fuel_sec = minf(MAX_FUEL_SEC, fuel_sec + amount_sec)
	if fuel_sec / MAX_FUEL_SEC >= 0.15:
		_low_fuel_warned = false
	_emit_state()


func receive_siege_damage(amount: float) -> void:
	if is_broken:
		return
	hp = maxf(0.0, hp - amount)
	if hp <= 0.0:
		is_broken = true
		is_running = false
		_emit_state()


func repair() -> void:
	is_broken = false
	hp = MAX_HP
	_emit_state()


func interact(player: Node) -> void:
	if is_broken and player.loadout.consume_backpack_item("repair_kit"):
		repair()
		return
	if fuel_sec < MAX_FUEL_SEC * 0.85 and player.loadout.consume_backpack_item("fuel_jerrycan"):
		refuel()
		return
	toggle_power()


func get_interact_prompt() -> String:
	if is_broken:
		return "[E] Repair Smashed Generator (Requires Repair Kit)"
	var status := "ON" if is_running else "OFF"
	return "[E] Generator [%s | Fuel %.0f%%] — Toggle / Refuel" % [status, (fuel_sec / MAX_FUEL_SEC) * 100.0]


func _emit_state() -> void:
	_last_emitted_fuel_pct = int((fuel_sec / MAX_FUEL_SEC) * 100.0)
	if is_inside_tree() and has_node("/root/EventBus"):
		get_node("/root/EventBus").generator_state_changed.emit(is_running and not is_broken, fuel_sec / MAX_FUEL_SEC)
