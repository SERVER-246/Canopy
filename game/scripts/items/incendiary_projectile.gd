class_name IncendiaryProjectile
extends RigidBody3D

## Live physical arcing projectile for:
## - `wp_canister` (Tier-4 White Phosphorus Launcher): bursts into a 12s burning white-hot fire & smoke zone!
## - `signal_flare` (Tier-2 Signal Flare Gun): arcs through canopy/caves, illuminating pitch-black night for 22s
##   and disrupting baseline non-habituated primates!

@export var projectile_kind: String = "wp_canister" ## wp_canister | signal_flare

var is_burning_zone: bool = false
var _flight_time: float = 0.0
var _burn_remaining: float = 0.0
var _tick_timer: float = 0.0
var _light: OmniLight3D = null
var _cloud_root: Node3D = null


func _ready() -> void:
	add_to_group("incendiary_projectiles")
	contact_monitor = true
	max_contacts_reported = 4
	mass = 0.6 if projectile_kind == "wp_canister" else 0.25
	gravity_scale = 0.65 if projectile_kind == "signal_flare" else 0.9
	collision_layer = 4
	collision_mask = 1
	_build_visual()

	if projectile_kind == "signal_flare":
		_burn_remaining = 22.0
		is_burning_zone = true
		AudioDirector.play_cue("flare_pop", global_position, 0.72)


func _build_visual() -> void:
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.08 if projectile_kind == "wp_canister" else 0.045
	cyl.bottom_radius = cyl.top_radius
	cyl.height = 0.28 if projectile_kind == "wp_canister" else 0.18
	var mat := StandardMaterial3D.new()
	if projectile_kind == "signal_flare":
		mat.albedo_color = Color(1.0, 0.2, 0.12)
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.16, 0.1)
		mat.emission_energy_multiplier = 3.0
	else:
		mat.albedo_color = Color(0.92, 0.90, 0.84)
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.85, 0.55)
		mat.emission_energy_multiplier = 1.6
	cyl.material = mat
	mi.mesh = cyl
	add_child(mi)

	var coll := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.12
	coll.shape = sph
	add_child(coll)

	_light = OmniLight3D.new()
	if projectile_kind == "signal_flare":
		_light.light_color = Color(1.0, 0.24, 0.14)
		_light.light_energy = 7.5
		_light.omni_range = 38.0
	else:
		_light.light_color = Color(1.0, 0.9, 0.72)
		_light.light_energy = 2.5
		_light.omni_range = 12.0
	add_child(_light)


func _physics_process(delta: float) -> void:
	_flight_time += delta

	if projectile_kind == "wp_canister" and not is_burning_zone:
		if get_contact_count() > 0 or _flight_time >= 1.6:
			_ignite_white_phosphorus_zone()
		return

	_burn_remaining -= delta
	if _burn_remaining <= 0.0:
		queue_free()
		return

	_tick_timer += delta
	if projectile_kind == "wp_canister":
		if _light != null:
			_light.light_energy = 7.5 + sin(_flight_time * 18.0) * 1.6
		if _tick_timer >= 0.5:
			_tick_timer = 0.0
			_apply_wp_burn_pulse()
	elif projectile_kind == "signal_flare":
		if _light != null:
			_light.light_energy = 6.8 + sin(_flight_time * 14.0) * 0.9
		if _tick_timer >= 1.0:
			_tick_timer = 0.0
			_apply_flare_disrupt_pulse()


func _ignite_white_phosphorus_zone() -> void:
	if is_burning_zone:
		return
	is_burning_zone = true
	_burn_remaining = 12.0
	freeze = true
	linear_velocity = Vector3.ZERO
	AudioDirector.play_cue("wp_ignite", global_position, 1.0)
	if has_node("/root/IslandBlackboard"):
		get_node("/root/IslandBlackboard").register_world_hazard(global_position, "flare", 1.0)

	if _light != null:
		_light.light_color = Color(1.0, 0.88, 0.65)
		_light.light_energy = 8.8
		_light.omni_range = 30.0

	# Expand dense white-hot billowing phosphorus cloud cluster
	_cloud_root = Node3D.new()
	_cloud_root.name = "WPFireCloud"
	var offsets: Array[Vector3] = [
		Vector3(0.0, 1.2, 0.0),
		Vector3(-2.4, 0.9, 1.4),
		Vector3(2.3, 1.0, -1.6),
		Vector3(1.5, 1.8, 2.2),
		Vector3(-1.8, 1.5, -2.0),
	]
	for idx: int in range(offsets.size()):
		var sm := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 2.1 if idx == 0 else 1.55
		sp.height = sp.radius * 2.0
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.98, 0.95, 0.88, 0.68)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.72, 0.35) if idx % 2 == 0 else Color(0.95, 0.92, 0.85)
		mat.emission_energy_multiplier = 2.2
		sp.material = mat
		sm.mesh = sp
		sm.position = offsets[idx]
		_cloud_root.add_child(sm)
	add_child(_cloud_root)
	_apply_wp_burn_pulse()


func _apply_wp_burn_pulse() -> void:
	var burn_radius: float = 7.8
	for n: Node in get_tree().get_nodes_in_group("primates"):
		if n is PrimateAgent:
			var ape: PrimateAgent = n
			if ape.global_position.distance_to(global_position) <= burn_radius:
				if ape.state == PrimateAgent.AIState.DEAD:
					ape.incinerate_corpse()
				else:
					ape.is_mud_masked = false # Fire/WP strips wet-mud thermal camo (Q3.5b)!
					ape.receive_damage(32.0, 1.0, "wp_launcher", global_position, true)
	for m: Node in get_tree().get_nodes_in_group("sanitation_squad"):
		if m is SanitationOperative:
			var merc: SanitationOperative = m
			if not merc.is_dead and merc.global_position.distance_to(global_position) <= burn_radius:
				merc.receive_damage(26.0, 1.0, "wp_launcher", global_position)


func _apply_flare_disrupt_pulse() -> void:
	if has_node("/root/IslandBlackboard"):
		get_node("/root/IslandBlackboard").register_world_hazard(global_position, "flare", 0.55)
	for n: Node in get_tree().get_nodes_in_group("primates"):
		if n is PrimateAgent:
			var ape: PrimateAgent = n
			var d_fl := ape.global_position.distance_to(global_position)
			if ape.state == PrimateAgent.AIState.DEAD and d_fl <= 3.6:
				ape.incinerate_corpse()
			elif ape.state != PrimateAgent.AIState.DEAD and d_fl <= 16.0:
				if d_fl <= 5.0:
					ape.is_mud_masked = false
				ape.receive_non_lethal_disruptor("flare_gun", global_position)
