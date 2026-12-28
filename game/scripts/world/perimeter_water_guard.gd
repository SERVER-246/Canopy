class_name PerimeterWaterGuard
extends Node3D

## Implements Locked A8 & Pelagus 2.0 Living Tropical Pacific Ocean + Bathymetric Containment Perimeter:
## - In Pelagus 2.0 (`use_archipelago_bathymetry = true`), renders a 10 km x 10 km nested multi-ring
##   Gerstner Coral-Reef & Breaking Surf Ocean (`tropical_ocean_gerstner.gdshader`) and triggers
##   deep-water desertion warnings ONLY in deep open ocean (`seabed_y < -3.6m`), allowing free wading
##   across shallow coral lagoons & the Southeast Sandbar Causeway out to the Offshore Reef Islet!
## - In standalone arena unit tests (`use_archipelago_bathymetry = false`), preserves exact radial/box bounds.

const LAND_HALF_EXTENT: float = 72.0
const HARD_DESERTION_EXTENT: float = 88.0
const WATER_OUTER_EXTENT: float = 150.0
const WARNING_DURATION_SEC: float = 10.0

@export var use_radial_boundary: bool = false
@export var use_archipelago_bathymetry: bool = false
@export var land_extent: float = LAND_HALF_EXTENT
@export var hard_desertion_extent: float = HARD_DESERTION_EXTENT
@export var water_outer_extent: float = WATER_OUTER_EXTENT
@export var water_surface_y: float = -0.35

var ocean_shader_material: ShaderMaterial = null
var in_warning_zone: bool = false
var warning_countdown_sec: float = WARNING_DURATION_SEC
var chopper_dispatched: bool = false
var _chopper_node: Node3D = null
var _termination_delay: float = 2.0


func _ready() -> void:
	_build_deep_water_ring()


func _build_deep_water_ring() -> void:
	var is_headless := DisplayServer.get_name().to_lower().contains("headless")
	var water_mesh := MeshInstance3D.new()
	water_mesh.name = "DeepOceanSurface"
	water_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	if use_archipelago_bathymetry and not is_headless and ocean_shader_material != null:
		water_mesh.mesh = _build_nested_archipelago_ocean_mesh()
		water_mesh.material_override = ocean_shader_material
		water_mesh.extra_cull_margin = 16.0
		water_mesh.position = Vector3(0.0, water_surface_y, 0.0)
	else:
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

	# Safety deep-ocean floor backup below swimming depth (only outside island terrain or below -3.5m)
	var seabed := StaticBody3D.new()
	seabed.name = "DeepOceanSeabed"
	var coll := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(water_outer_extent * 2.0, 1.0, water_outer_extent * 2.0)
	coll.shape = shape
	var floor_y := (water_surface_y - 4.5) if use_archipelago_bathymetry else (water_surface_y - 1.15)
	coll.position = Vector3(0.0, floor_y, 0.0)
	seabed.add_child(coll)
	add_child(seabed)


func _build_nested_archipelago_ocean_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nrm := Vector3.UP

	# 1) High-resolution inner archipelago ocean & lagoon grid (-1440..+1440m at 16m spacing -> smooth Gerstner surf!)
	var inner_ext: float = 1440.0
	var cells: int = 180
	var step_m: float = (inner_ext * 2.0) / float(cells)
	for iz: int in range(cells):
		var z0 := -inner_ext + float(iz) * step_m
		var z1 := z0 + step_m
		for ix: int in range(cells):
			var x0 := -inner_ext + float(ix) * step_m
			var x1 := x0 + step_m
			st.set_normal(nrm); st.add_vertex(Vector3(x0, 0.0, z0))
			st.set_normal(nrm); st.add_vertex(Vector3(x1, 0.0, z0))
			st.set_normal(nrm); st.add_vertex(Vector3(x1, 0.0, z1))
			st.set_normal(nrm); st.add_vertex(Vector3(x0, 0.0, z0))
			st.set_normal(nrm); st.add_vertex(Vector3(x1, 0.0, z1))
			st.set_normal(nrm); st.add_vertex(Vector3(x0, 0.0, z1))

	# 2) Outer 19 km x 19 km Pacific horizon skirt (-9600..+9600m subdivided collar around +-1440m — zero horizon drop-off!)
	var rings: Array[float] = [1440.0, 1850.0, 2450.0, 3400.0, 5200.0, 9600.0]
	var segs: int = 48
	for ri: int in range(rings.size() - 1):
		var r_in := rings[ri]
		var r_out := rings[ri + 1]
		for side: int in range(4):
			for s: int in range(segs):
				var t0 := -1.0 + 2.0 * (float(s) / float(segs))
				var t1 := -1.0 + 2.0 * (float(s + 1) / float(segs))
				var p00: Vector3
				var p10: Vector3
				var p01: Vector3
				var p11: Vector3
				match side:
					0: # North (-Z)
						p00 = Vector3(t0 * r_in, 0.0, -r_in)
						p10 = Vector3(t1 * r_in, 0.0, -r_in)
						p01 = Vector3(t0 * r_out, 0.0, -r_out)
						p11 = Vector3(t1 * r_out, 0.0, -r_out)
					1: # South (+Z)
						p00 = Vector3(t1 * r_in, 0.0, r_in)
						p10 = Vector3(t0 * r_in, 0.0, r_in)
						p01 = Vector3(t1 * r_out, 0.0, r_out)
						p11 = Vector3(t0 * r_out, 0.0, r_out)
					2: # East (+X)
						p00 = Vector3(r_in, 0.0, t0 * r_in)
						p10 = Vector3(r_in, 0.0, t1 * r_in)
						p01 = Vector3(r_out, 0.0, t0 * r_out)
						p11 = Vector3(r_out, 0.0, t1 * r_out)
					_: # West (-X)
						p00 = Vector3(-r_in, 0.0, t1 * r_in)
						p10 = Vector3(-r_in, 0.0, t0 * r_in)
						p01 = Vector3(-r_out, 0.0, t1 * r_out)
						p11 = Vector3(-r_out, 0.0, t0 * r_out)
				st.set_normal(nrm); st.add_vertex(p00)
				st.set_normal(nrm); st.add_vertex(p01)
				st.set_normal(nrm); st.add_vertex(p11)
				st.set_normal(nrm); st.add_vertex(p00)
				st.set_normal(nrm); st.add_vertex(p11)
				st.set_normal(nrm); st.add_vertex(p10)

	return st.commit()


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

	# Backup safety catch if physics ever somehow pushed below seabed
	if p.y < water_surface_y - 24.0:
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

	var entered_deep_perimeter: bool = false
	var breached_hard_limit: bool = false
	if use_archipelago_bathymetry:
		var seabed_h := PelagusIslandBuilder.sample_height(p.x, p.z)
		var out_of_grid := maxf(absf(p.x), absf(p.z)) > land_extent
		entered_deep_perimeter = (seabed_h < -3.6) or out_of_grid
		breached_hard_limit = (seabed_h < -14.5) or (maxf(absf(p.x), absf(p.z)) > hard_desertion_extent)
	else:
		var dist_from_center: float = Vector2(p.x, p.z).length() if use_radial_boundary else maxf(absf(p.x), absf(p.z))
		entered_deep_perimeter = dist_from_center > land_extent
		breached_hard_limit = dist_from_center > hard_desertion_extent

	if entered_deep_perimeter:
		player.in_deep_water = true
		if not in_warning_zone:
			in_warning_zone = true
			warning_countdown_sec = WARNING_DURATION_SEC
			EventBus.radio_voice_line.emit(
				"VOICE",
				"WARNING: You are entering deep containment waters! Return to Pelagus Archipelago immediately or your contract will be terminated!",
				6.0
			)
		warning_countdown_sec = maxf(0.0, warning_countdown_sec - delta)
		EventBus.perimeter_warning_changed.emit(true, warning_countdown_sec, false)

		if breached_hard_limit or warning_countdown_sec <= 0.0:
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
