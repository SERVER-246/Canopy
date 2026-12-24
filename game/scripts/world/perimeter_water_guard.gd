class_name PerimeterWaterGuard
extends Node3D

## Implements Locked A8: Deep Island Ocean Perimeter + Aethelgard Contract Termination Chopper.
## Replaces void falls (BUG-18) with a diegetic island boundary:
## - Entering deep waters (`|x| > 72m` or `|z| > 72m`) slows movement and triggers a 10s
##   corporate radio warning to return to dry land.
## - Ignoring the warning for 10s OR swimming past `±88m` dispatches an overhead Aethelgard
##   Security Helicopter that terminates the contract and eliminates the deserter (Ending 3).

const LAND_HALF_EXTENT: float = 72.0
const HARD_DESERTION_EXTENT: float = 88.0
const WATER_OUTER_EXTENT: float = 150.0
const WARNING_DURATION_SEC: float = 10.0

@export var use_radial_boundary: bool = false
@export var land_extent: float = LAND_HALF_EXTENT
@export var hard_desertion_extent: float = HARD_DESERTION_EXTENT
@export var water_outer_extent: float = WATER_OUTER_EXTENT
@export var water_surface_y: float = -0.35

var in_warning_zone: bool = false
var warning_countdown_sec: float = WARNING_DURATION_SEC
var chopper_dispatched: bool = false
var _chopper_node: Node3D = null
var _termination_delay: float = 2.0


func _ready() -> void:
	_build_deep_water_ring()


func _build_deep_water_ring() -> void:
	# Deep ocean surface surrounding the playable dry landmass
	var water_mesh := MeshInstance3D.new()
	water_mesh.name = "DeepOceanSurface"
	var plane := BoxMesh.new()
	plane.size = Vector3(water_outer_extent * 2.0, 0.4, water_outer_extent * 2.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.03, 0.11, 0.18, 0.92)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.2
	plane.material = mat
	water_mesh.mesh = plane
	water_mesh.position = Vector3(0.0, water_surface_y, 0.0)
	add_child(water_mesh)

	# Solid seabed beneath deep waters so player wades/swims instead of falling into an infinite void!
	var seabed := StaticBody3D.new()
	seabed.name = "DeepOceanSeabed"
	var coll := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(water_outer_extent * 2.0, 1.0, water_outer_extent * 2.0)
	coll.shape = shape
	coll.position = Vector3(0.0, water_surface_y - 1.15, 0.0)
	seabed.add_child(coll)
	add_child(seabed)


func _physics_process(delta: float) -> void:
	if not GameState.active_ending_id.is_empty():
		return
	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return
	var player: PlayerController = players[0] as PlayerController
	if player == null:
		return
	step_perimeter_check(delta, player)


func step_perimeter_check(delta: float, player: PlayerController) -> void:
	var p := player.global_position
	var dist_from_center: float = Vector2(p.x, p.z).length() if use_radial_boundary else maxf(absf(p.x), absf(p.z))

	# Backup safety catch if physics ever somehow pushed below seabed
	if p.y < water_surface_y - 12.0:
		var safe_r := land_extent - 6.0
		player.global_position = Vector3(clampf(p.x, -safe_r, safe_r), water_surface_y + 2.5, clampf(p.z, -safe_r, safe_r))
		player.velocity = Vector3.ZERO
		return

	if chopper_dispatched:
		if _chopper_node != null and is_instance_valid(_chopper_node):
			var target_hover := p + Vector3(0.0, 11.0, 0.0)
			_chopper_node.global_position = _chopper_node.global_position.lerp(target_hover, clampf(delta * 3.5, 0.0, 1.0))
		_termination_delay -= delta
		if _termination_delay <= 0.0:
			player.terminate_contract_desertion()
		return

	if dist_from_center > land_extent:
		player.in_deep_water = true
		if not in_warning_zone:
			in_warning_zone = true
			warning_countdown_sec = WARNING_DURATION_SEC
			EventBus.radio_voice_line.emit(
				"VOICE",
				"WARNING: You are entering deep containment waters! Return to Pelagus Island immediately or your contract will be terminated!",
				6.0
			)
		warning_countdown_sec = maxf(0.0, warning_countdown_sec - delta)
		EventBus.perimeter_warning_changed.emit(true, warning_countdown_sec, false)

		if dist_from_center > hard_desertion_extent or warning_countdown_sec <= 0.0:
			_dispatch_termination_chopper(p)
	else:
		player.in_deep_water = false
		if in_warning_zone:
			in_warning_zone = false
			warning_countdown_sec = WARNING_DURATION_SEC
			EventBus.perimeter_warning_changed.emit(false, WARNING_DURATION_SEC, false)


func _dispatch_termination_chopper(target_pos: Vector3) -> void:
	if chopper_dispatched:
		return
	chopper_dispatched = true
	_termination_delay = 2.2
	EventBus.perimeter_warning_changed.emit(true, 0.0, true)
	EventBus.radio_voice_line.emit(
		"VOICE",
		"PERIMETER DESERTION CONFIRMED. Contract terminated under Clause 9-D. Security gunship taking asset out.",
		5.5
	)
	AudioDirector.play_cue("supply_pod_boom", target_pos + Vector3(0, 14, 0), 1.0)

	# Spawn visible greybox Aethelgard Security Helicopter overhead with searchlight
	_chopper_node = Node3D.new()
	_chopper_node.name = "TerminationChopper"
	var body_mesh := MeshInstance3D.new()
	var hull := BoxMesh.new()
	hull.size = Vector3(2.8, 2.0, 6.2)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.14, 0.15, 0.18)
	hull.material = mat
	body_mesh.mesh = hull
	_chopper_node.add_child(body_mesh)

	var rotor_mesh := MeshInstance3D.new()
	var rotor := BoxMesh.new()
	rotor.size = Vector3(8.5, 0.12, 0.45)
	rotor.material = mat
	rotor_mesh.mesh = rotor
	rotor_mesh.position = Vector3(0.0, 1.35, 0.0)
	_chopper_node.add_child(rotor_mesh)

	var spot := SpotLight3D.new()
	spot.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	spot.light_color = Color(1.0, 0.25, 0.2)
	spot.light_energy = 12.0
	spot.spot_range = 35.0
	spot.spot_angle = 32.0
	_chopper_node.add_child(spot)

	add_child(_chopper_node)
	_chopper_node.global_position = target_pos + Vector3(0.0, 26.0, -14.0)
