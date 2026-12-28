class_name SurveyZipline
extends StaticBody3D

## Pelagus 2.0 Overgrown Aethelgard Steel Survey Cable Zipline (`[E] Ride Survey Zipline`).
## Connects high cliff/ridge overlooks down into rainforest valleys & coastal docks across the 3.0 km archipelago.

const RIDE_SPEED_MPS: float = 19.5
const CABLE_ATTACH_HEIGHT_M: float = 4.05

var zipline_title: String = "Highland Survey Cable"
var start_ground_pos: Vector3 = Vector3.ZERO
var end_ground_pos: Vector3 = Vector3.ZERO
var start_attach_h: float = CABLE_ATTACH_HEIGHT_M
var end_attach_h: float = CABLE_ATTACH_HEIGHT_M
var cable_sag_m: float = 1.85
var cable_ridge_lift_m: float = 0.0

var _active_rider: PlayerController = null
var _ride_t: float = 0.0
var _cable_len: float = 1.0


func setup_zipline(title: String, from_ground: Vector3, to_ground: Vector3, concrete_mat: Material = null, steel_mat: Material = null) -> void:
	zipline_title = title
	start_ground_pos = from_ground
	end_ground_pos = to_ground
	position = from_ground
	_cable_len = maxf(1.0, start_ground_pos.distance_to(end_ground_pos))
	cable_sag_m = clampf(_cable_len * 0.016, 0.9, 3.2)
	start_attach_h = CABLE_ATTACH_HEIGHT_M
	end_attach_h = CABLE_ATTACH_HEIGHT_M
	cable_ridge_lift_m = 0.0
	# Terrain-profile the chord across 64 samples so cable & rider ALWAYS stay >= 3.2m above ground!
	var max_deficit: float = 0.0
	for s_i: int in range(1, 64):
		var u := float(s_i) / 64.0
		var p_chord := (start_ground_pos + Vector3(0.0, start_attach_h, 0.0)).lerp(end_ground_pos + Vector3(0.0, end_attach_h, 0.0), u)
		var y_sag := p_chord.y - sin(u * PI) * cable_sag_m
		var gh := PelagusIslandBuilder.sample_height(p_chord.x, p_chord.z)
		var w_sin := maxf(0.16, sin(u * PI))
		var deficit := (gh + 4.2) - y_sag
		if deficit > 0.0:
			max_deficit = maxf(max_deficit, deficit / w_sin)
	if max_deficit > 0.0:
		cable_ridge_lift_m = minf(max_deficit, 95.0)
	add_to_group("survey_ziplines")
	collision_layer = 1

	var is_headless := DisplayServer.get_name().to_lower().contains("headless")
	var dir_flat := Vector3(end_ground_pos.x - start_ground_pos.x, 0.0, end_ground_pos.z - start_ground_pos.z)
	var yaw := atan2(dir_flat.x, dir_flat.z) if dir_flat.length_squared() > 0.01 else 0.0

	# Interaction & solid base collider at launch pylon
	var interact_col := CollisionShape3D.new()
	var ibox := BoxShape3D.new()
	ibox.size = Vector3(1.8, 3.6, 1.8)
	interact_col.shape = ibox
	interact_col.position = Vector3(0.0, 1.8, 0.0)
	add_child(interact_col)

	var pylon_packed: PackedScene = null
	if not is_headless and ResourceLoader.exists("res://assets/models/geology/zipline_steel_pylon.glb"):
		pylon_packed = load("res://assets/models/geology/zipline_steel_pylon.glb") as PackedScene

	for idx: int in range(2):
		var local_p := Vector3.ZERO if idx == 0 else (end_ground_pos - start_ground_pos)
		if pylon_packed != null:
			var p_inst := pylon_packed.instantiate() as Node3D
			p_inst.position = local_p
			p_inst.rotation.y = yaw + (PI if idx == 1 else 0.0)
			add_child(p_inst)
			_apply_pylon_mats(p_inst, concrete_mat, steel_mat)
		else:
			var post := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.12
			cyl.bottom_radius = 0.16
			cyl.height = 4.2
			post.mesh = cyl
			post.position = local_p + Vector3(0.0, 2.1, 0.0)
			add_child(post)

	if not is_headless:
		_build_catenary_cable_mesh(steel_mat)


func _apply_pylon_mats(node: Node, conc_m: Material, steel_m: Material) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.name.to_lower().contains("rebar") or mi.name.to_lower().contains("steel"):
			if steel_m != null:
				mi.material_override = steel_m
		elif conc_m != null:
			mi.material_override = conc_m
	for c: Node in node.get_children():
		_apply_pylon_mats(c, conc_m, steel_m)


func _build_catenary_cable_mesh(steel_mat: Material) -> void:
	var segs: int = 12
	var cable_root := Node3D.new()
	cable_root.name = "ZiplineSteelCable"
	add_child(cable_root)
	var c_mat: Material = steel_mat
	if c_mat == null:
		var sm := StandardMaterial3D.new()
		sm.albedo_color = Color(0.22, 0.23, 0.25)
		sm.metallic = 0.8
		sm.roughness = 0.35
		c_mat = sm

	for i: int in range(segs):
		var t0 := float(i) / float(segs)
		var t1 := float(i + 1) / float(segs)
		var p0 := sample_cable_world_point(t0) - start_ground_pos
		var p1 := sample_cable_world_point(t1) - start_ground_pos
		var seg_mi := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.028
		cyl.bottom_radius = 0.028
		cyl.height = p0.distance_to(p1)
		cyl.radial_segments = 6
		seg_mi.mesh = cyl
		seg_mi.material_override = c_mat
		seg_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cable_root.add_child(seg_mi)
		seg_mi.position = (p0 + p1) * 0.5
		var dir := (p1 - p0).normalized()
		var axis := Vector3.UP.cross(dir)
		if axis.length_squared() > 0.0001:
			seg_mi.rotate(axis.normalized(), acos(clampf(Vector3.UP.dot(dir), -1.0, 1.0)))


func sample_cable_world_point(t: float) -> Vector3:
	var u := clampf(t, 0.0, 1.0)
	var a := start_ground_pos + Vector3(0.0, start_attach_h, 0.0)
	var b := end_ground_pos + Vector3(0.0, end_attach_h, 0.0)
	var pt := a.lerp(b, u)
	pt.y += sin(u * PI) * (cable_ridge_lift_m - cable_sag_m)
	return pt


func get_interact_prompt() -> String:
	return "[E] Ride Survey Zipline: %s (%.0fm)" % [zipline_title, _cable_len]


func interact(player_node: Node) -> bool:
	if not (player_node is PlayerController):
		return false
	var pc := player_node as PlayerController
	if pc.trauma != null and pc.trauma.is_dead:
		return false
	_active_rider = pc
	_ride_t = 0.02
	_active_rider.velocity = Vector3.ZERO
	_active_rider.is_sliding = false
	_active_rider.is_crouching = false
	_active_rider.global_position = sample_cable_world_point(_ride_t) - Vector3(0.0, 1.85, 0.0)
	AudioDirector.play_cue("machete_swing", global_position, 0.35)
	return true


func is_riding() -> bool:
	return _active_rider != null and is_instance_valid(_active_rider)


func _physics_process(delta: float) -> void:
	if _active_rider == null or not is_instance_valid(_active_rider):
		_active_rider = null
		return
	if _active_rider.trauma != null and _active_rider.trauma.is_dead:
		_active_rider = null
		return

	# Allow voluntary mid-cable drop-off via Jump after first 12% of cable
	if _ride_t > 0.12 and Input.is_action_just_pressed("jump"):
		_active_rider = null
		return

	_ride_t += (RIDE_SPEED_MPS * delta) / _cable_len
	if _ride_t >= 0.985:
		var fwd := (end_ground_pos - start_ground_pos)
		fwd.y = 0.0
		fwd = fwd.normalized() if fwd.length_squared() > 0.01 else Vector3.FORWARD
		var land_xz := end_ground_pos + fwd * 1.4
		var land_y := end_ground_pos.y
		if is_inside_tree() and get_tree().current_scene is PelagusIslandBuilder:
			land_y = PelagusIslandBuilder.sample_height(land_xz.x, land_xz.z)
		_active_rider.global_position = Vector3(land_xz.x, land_y + 0.12, land_xz.z)
		_active_rider.velocity = fwd * 3.5
		_active_rider._peak_fall_speed = 0.0
		_active_rider = null
		return

	var target_pos := sample_cable_world_point(_ride_t) - Vector3(0.0, 1.85, 0.0)
	_active_rider.global_position = target_pos
	_active_rider.velocity = Vector3.ZERO
	_active_rider._peak_fall_speed = 0.0
