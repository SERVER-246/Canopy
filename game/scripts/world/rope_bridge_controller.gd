class_name RopeBridgeController
extends StaticBody3D

## Interactive Highland Abandoned Suspended Rope Bridge (Sector 4 — Locked Q3.5a).
## Visually crafted as a decade-old weathered, sagging wooden-plank & frayed-hemp crossing:
## - Individual sun-bleached / moss-stained wooden planks with organic wear, skew & gaps over the chasm.
## - True drooping catenary main cables, frayed handrails, vertical rope droppers, hanging frayed tassels & moss.
## - Leaning weathered timber A-frame anchor towers with rusted iron turnbuckle brackets & tie-back cables.
## - When Tapanuli Orangutan ("The Hermit") ambushes the bridge:
##   1) Shakes anchor ropes violently for `10.0s` (creaking warning + sway + boulder chutes).
##   2) After `10.0s` of unstopped shaking, SNAPS one side guide-rope (`is_rope_snapped = true`),
##      tilting the plank deck `24°` sideways until repaired `[E]` with a **Camp Repair Kit**!

const SNAP_WARNING_DURATION_SEC: float = 10.0

var is_being_shaken: bool = false
var shake_Warning_elapsed_sec: float = 0.0
var is_rope_snapped: bool = false
var sway_phase: float = 0.0

var deck_pivot: Node3D = null
var deck_coll: CollisionShape3D = null
var _extra_deck_colls: Array[CollisionShape3D] = []
var intact_right_rope: Node3D = null
var snapped_right_rope: Node3D = null
var plank_count: int = 0
var _catenary_sag_m: float = 1.15


func _catenary_y(z_local: float, bridge_len: float) -> float:
	var u := clampf((z_local / maxf(1.0, bridge_len)) + 0.5, 0.0, 1.0)
	return -sin(u * PI) * _catenary_sag_m


func setup_visuals(bridge_len: float, wood_col: Color, rope_col: Color) -> void:
	add_to_group("rope_bridges")
	add_to_group("vaultable_obstacles")
	var is_headless := DisplayServer.get_name().to_lower().contains("headless")
	_catenary_sag_m = clampf(bridge_len * 0.022, 0.85, 1.45)

	deck_pivot = Node3D.new()
	deck_pivot.name = "BridgeDeckPivot"
	add_child(deck_pivot)

	# Load real PBR bark/rust textures for genuinely aged, sun-bleached, mossy wood & rusted brackets
	var bark_alb: Texture2D = null
	var bark_nrm: Texture2D = null
	var rust_alb: Texture2D = null
	if not is_headless:
		if ResourceLoader.exists("res://assets/textures/pbr/bark/albedo.jpg"):
			bark_alb = load("res://assets/textures/pbr/bark/albedo.jpg") as Texture2D
		if ResourceLoader.exists("res://assets/textures/pbr/bark/normal.png"):
			bark_nrm = load("res://assets/textures/pbr/bark/normal.png") as Texture2D
		if ResourceLoader.exists("res://assets/textures/pbr/rust/albedo.jpg"):
			rust_alb = load("res://assets/textures/pbr/rust/albedo.jpg") as Texture2D

	var plank_mats: Array[StandardMaterial3D] = []
	var plank_tints: Array[Color] = [
		Color(0.36, 0.32, 0.26), # Sun-bleached grey driftwood
		Color(0.28, 0.22, 0.16), # Damp dark rotted timber
		Color(0.26, 0.29, 0.19), # Lichen & moss-stained plank
		Color(0.42, 0.35, 0.25), # Splintered weathered cedar
		wood_col.lerp(Color(0.26, 0.24, 0.20), 0.55),
	]
	for ti: int in range(plank_tints.size()):
		var pm := StandardMaterial3D.new()
		pm.albedo_color = plank_tints[ti]
		if bark_alb != null:
			pm.albedo_texture = bark_alb
			pm.uv1_scale = Vector3(1.8, 0.55, 1.0)
		if bark_nrm != null:
			pm.normal_enabled = true
			pm.normal_texture = bark_nrm
			pm.normal_scale = 1.15
		pm.roughness = 0.92
		plank_mats.append(pm)

	var post_mat := StandardMaterial3D.new()
	post_mat.albedo_color = Color(0.24, 0.21, 0.16)
	if bark_alb != null:
		post_mat.albedo_texture = bark_alb
		post_mat.uv1_scale = Vector3(1.0, 2.2, 1.0)
	if bark_nrm != null:
		post_mat.normal_enabled = true
		post_mat.normal_texture = bark_nrm
	post_mat.roughness = 0.94

	var iron_mat := StandardMaterial3D.new()
	iron_mat.albedo_color = Color(0.32, 0.18, 0.12)
	if rust_alb != null:
		iron_mat.albedo_texture = rust_alb
	iron_mat.metallic = 0.72
	iron_mat.roughness = 0.68

	var rope_mat := StandardMaterial3D.new()
	rope_mat.albedo_color = rope_col.lerp(Color(0.38, 0.33, 0.24), 0.52)
	rope_mat.roughness = 0.96

	var dark_rope_mat := StandardMaterial3D.new()
	dark_rope_mat.albedo_color = Color(0.24, 0.21, 0.16)
	dark_rope_mat.roughness = 0.97

	var moss_mat := StandardMaterial3D.new()
	moss_mat.albedo_color = Color(0.16, 0.27, 0.12)
	moss_mat.roughness = 0.94

	# 1) Individual Weathered Wooden Planks following the catenary sag (organic gaps, skew, rot & decay!)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4092026
	var planks_root := Node3D.new()
	planks_root.name = "WeatheredBridgePlanks"
	deck_pivot.add_child(planks_root)

	var half_l := bridge_len * 0.5
	var step_z: float = 0.74
	var n_planks: int = maxi(42, int(floor(bridge_len / step_z)))
	plank_count = 0
	var unit_plank_meshes: Array[BoxMesh] = []
	for pm: StandardMaterial3D in plank_mats:
		var bm := BoxMesh.new()
		bm.size = Vector3(1.0, 1.0, 1.0)
		bm.material = pm
		unit_plank_meshes.append(bm)

	for pi: int in range(n_planks):
		var u := (float(pi) + 0.5) / float(n_planks)
		var z_p := lerpf(-half_l + 0.45, half_l - 0.45, u)
		var y_p := _catenary_y(z_p, bridge_len)
		# Occasional visibly damaged/missing-edge decayed plank (never an unwalkable void—gap stays narrow & smooth collider sits below!)
		var is_damaged := (pi > 4 and pi < n_planks - 5 and rng.randf() < 0.085)
		var w_p := rng.randf_range(2.25, 2.75) if is_damaged else rng.randf_range(3.38, 3.68)
		var x_shift := (rng.randf_range(-0.55, 0.55) if is_damaged else rng.randf_range(-0.08, 0.08))
		var d_p := rng.randf_range(0.46, 0.58)
		var h_p := rng.randf_range(0.08, 0.13)

		var p_mi := MeshInstance3D.new()
		p_mi.name = "Plank_%d" % pi
		p_mi.mesh = unit_plank_meshes[rng.randi() % unit_plank_meshes.size()]
		p_mi.scale = Vector3(w_p, h_p, d_p)
		p_mi.position = Vector3(x_shift, y_p + rng.randf_range(-0.025, 0.025), z_p)
		# Follow local catenary tangent pitch + aged warping yaw/roll
		var y_next := _catenary_y(z_p + 0.5, bridge_len)
		var y_prev := _catenary_y(z_p - 0.5, bridge_len)
		var slope_pitch := atan2(y_next - y_prev, 1.0)
		p_mi.rotation = Vector3(
			-slope_pitch + rng.randf_range(-0.035, 0.035),
			rng.randf_range(-0.06, 0.06) + (rng.randf_range(-0.14, 0.14) if is_damaged else 0.0),
			rng.randf_range(-0.032, 0.032) + (rng.randf_range(-0.07, 0.07) if is_damaged else 0.0)
		)
		planks_root.add_child(p_mi)
		plank_count += 1

		# Subtle creeping moss patches & dangling weathered vine/rope shreds on select planks
		if not is_headless and (pi % 7 == 0) and rng.randf() < 0.72:
			var side_s := -1.0 if (pi % 14 == 0) else 1.0
			var m_mi := _make_box_mat(Vector3(rng.randf_range(0.35, 0.72), 0.07, rng.randf_range(0.28, 0.50)), moss_mat, Vector3(side_s * rng.randf_range(1.15, 1.52), y_p + 0.06, z_p))
			m_mi.rotation.y = rng.randf_range(-0.5, 0.5)
			planks_root.add_child(m_mi)

	# 2) Smooth 7-segment catenary floor collision (middle segment stored in `deck_coll` for O6 sync test!)
	_extra_deck_colls.clear()
	var n_cseg: int = 7
	var cseg_len: float = (bridge_len / float(n_cseg)) + 0.45
	for ci: int in range(n_cseg):
		var z0 := lerpf(-half_l, half_l, float(ci) / float(n_cseg))
		var z1 := lerpf(-half_l, half_l, float(ci + 1) / float(n_cseg))
		var zm := (z0 + z1) * 0.5
		var y0 := _catenary_y(z0, bridge_len)
		var y1 := _catenary_y(z1, bridge_len)
		var ym := (y0 + y1) * 0.5 - 0.14
		var c_node := CollisionShape3D.new()
		var c_box := BoxShape3D.new()
		c_box.size = Vector3(3.6, 0.34, cseg_len)
		c_node.shape = c_box
		c_node.position = Vector3(0.0, ym, zm)
		c_node.rotation.x = atan2(y1 - y0, z1 - z0)
		add_child(c_node)
		if ci == n_cseg / 2:
			deck_coll = c_node
		else:
			_extra_deck_colls.append(c_node)

	# 3) Sagging Under-Deck Load Cables, Left Handrail + Droppers, & Snappable Right Handrail
	var cables_root := Node3D.new()
	cables_root.name = "BridgeSuspensionCables"
	deck_pivot.add_child(cables_root)
	_build_catenary_rope(cables_root, Vector3(-1.55, -0.14, -half_l), Vector3(-1.55, -0.14, half_l), _catenary_sag_m, 0.065, dark_rope_mat, 14)
	_build_catenary_rope(cables_root, Vector3(1.55, -0.14, -half_l), Vector3(1.55, -0.14, half_l), _catenary_sag_m, 0.065, dark_rope_mat, 14)

	# Left intact handrail + mid-guide rope + vertical droppers & hanging frayed tassels
	_build_catenary_rope(cables_root, Vector3(-1.74, 1.38, -half_l), Vector3(-1.74, 1.38, half_l), _catenary_sag_m + 0.24, 0.055, rope_mat, 16)
	_build_catenary_rope(cables_root, Vector3(-1.72, 0.68, -half_l), Vector3(-1.72, 0.68, half_l), _catenary_sag_m + 0.12, 0.032, dark_rope_mat, 14)
	_build_rope_droppers(cables_root, -1.72, bridge_len, rope_mat, rng)

	# Right snappable handrail assembly
	var right_intact := Node3D.new()
	right_intact.name = "IntactRightRopeAssembly"
	deck_pivot.add_child(right_intact)
	_build_catenary_rope(right_intact, Vector3(1.74, 1.38, -half_l), Vector3(1.74, 1.38, half_l), _catenary_sag_m + 0.24, 0.055, rope_mat, 16)
	_build_catenary_rope(right_intact, Vector3(1.72, 0.68, -half_l), Vector3(1.72, 0.68, half_l), _catenary_sag_m + 0.12, 0.032, dark_rope_mat, 14)
	_build_rope_droppers(right_intact, 1.72, bridge_len, rope_mat, rng)
	intact_right_rope = right_intact

	# Snapped frayed right rope hanging down into chasm when severed by Tapanuli
	var right_snapped := Node3D.new()
	right_snapped.name = "SnappedRightRopeAssembly"
	right_snapped.visible = false
	deck_pivot.add_child(right_snapped)
	var snap_seg_a := _make_cyl_segment(Vector3(1.74, 1.38, -half_l), Vector3(1.95, -2.8, -half_l * 0.45), 0.052, dark_rope_mat)
	var snap_seg_b := _make_cyl_segment(Vector3(1.74, 1.38, half_l), Vector3(2.05, -2.4, half_l * 0.52), 0.052, dark_rope_mat)
	right_snapped.add_child(snap_seg_a)
	right_snapped.add_child(snap_seg_b)
	snapped_right_rope = right_snapped

	# 4) Weathered Leaning Timber A-Frame Anchor Towers, Rusted Iron Brackets & Earth Tie-Backs
	var anchors_root := Node3D.new()
	anchors_root.name = "BridgeAnchorTowers"
	add_child(anchors_root)
	var end_z := half_l - 0.6
	for z_sign: float in [-1.0, 1.0]:
		var pz := z_sign * end_z
		for x_sign: float in [-1.0, 1.0]:
			var px := x_sign * 1.82
			# Main vertical weathered log post (sunk 1.2m into cliff rock + leaning slightly with age!)
			var post_mi := _make_cyl_segment(Vector3(px, -1.25, pz), Vector3(px + x_sign * 0.10, 2.35, pz + z_sign * 0.08), 0.21, post_mat)
			anchors_root.add_child(post_mi)
			# Angled side brace strut
			var brace_mi := _make_cyl_segment(Vector3(px + x_sign * 0.78, -0.75, pz + z_sign * 0.65), Vector3(px + x_sign * 0.08, 1.72, pz + z_sign * 0.06), 0.12, post_mat)
			anchors_root.add_child(brace_mi)
			# Rusted iron turnbuckle & lashing collar
			anchors_root.add_child(_make_box_mat(Vector3(0.48, 0.22, 0.48), iron_mat, Vector3(px + x_sign * 0.06, 1.42, pz)))
			# Tie-back anchor cable staked into cliff rock behind abutment
			anchors_root.add_child(_make_cyl_segment(Vector3(px + x_sign * 0.08, 1.45, pz), Vector3(px + x_sign * 0.55, -0.45, pz + z_sign * 3.8), 0.05, dark_rope_mat))
			# Moss cushion hugging post base
			anchors_root.add_child(_make_box_mat(Vector3(0.68, 0.28, 0.68), moss_mat, Vector3(px, 0.06, pz)))
		# Weathered overhead timber cross-lintel bar tying the pair of posts (slightly crooked with age!)
		var cross_mi := _make_cyl_segment(Vector3(-2.05, 2.18, pz + z_sign * 0.06), Vector3(2.05, 2.08, pz + z_sign * 0.08), 0.11, post_mat)
		anchors_root.add_child(cross_mi)


func _build_catenary_rope(parent: Node3D, p_start: Vector3, p_end: Vector3, sag_m: float, radius: float, mat: Material, segs: int) -> void:
	for i: int in range(segs):
		var t0 := float(i) / float(segs)
		var t1 := float(i + 1) / float(segs)
		var a := p_start.lerp(p_end, t0)
		var b := p_start.lerp(p_end, t1)
		a.y -= sin(t0 * PI) * sag_m
		b.y -= sin(t1 * PI) * sag_m
		parent.add_child(_make_cyl_segment(a, b, radius, mat))


func _build_rope_droppers(parent: Node3D, side_x: float, bridge_len: float, mat: Material, rng: RandomNumberGenerator) -> void:
	var half_l := bridge_len * 0.5
	var count := maxi(14, int(floor(bridge_len / 2.6)))
	for i: int in range(1, count):
		var u := float(i) / float(count)
		var z_p := lerpf(-half_l + 1.0, half_l - 1.0, u)
		var y_bot := _catenary_y(z_p, bridge_len) - 0.10
		var y_top := 1.38 - sin(u * PI) * (_catenary_sag_m + 0.24)
		# Occasional snapped/hanging vertical dropper rope for authentic worn-out abandonment!
		if rng.randf() < 0.12:
			var hang_top := Vector3(side_x, y_top, z_p)
			var hang_bot := Vector3(side_x + signf(side_x) * 0.18, y_top - rng.randf_range(0.55, 0.95), z_p + rng.randf_range(-0.18, 0.18))
			parent.add_child(_make_cyl_segment(hang_top, hang_bot, 0.024, mat))
		else:
			parent.add_child(_make_cyl_segment(Vector3(side_x, y_bot, z_p), Vector3(side_x, y_top, z_p), 0.025, mat))
			# Hanging frayed rope end dangling below stringer every few bays
			if i % 3 == 0:
				var fray_len := rng.randf_range(0.45, 1.15)
				parent.add_child(_make_cyl_segment(Vector3(side_x, y_bot, z_p), Vector3(side_x + rng.randf_range(-0.12, 0.12), y_bot - fray_len, z_p + rng.randf_range(-0.1, 0.1)), 0.020, mat))


func _make_cyl_segment(p0: Vector3, p1: Vector3, radius: float, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var d := p0.distance_to(p1)
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = maxf(0.05, d)
	cyl.radial_segments = 6
	cyl.material = mat
	mi.mesh = cyl
	mi.position = (p0 + p1) * 0.5
	var dir := (p1 - p0).normalized()
	var axis := Vector3.UP.cross(dir)
	if axis.length_squared() > 0.0001:
		mi.rotate(axis.normalized(), acos(clampf(Vector3.UP.dot(dir), -1.0, 1.0)))
	elif dir.y < 0.0:
		mi.rotate(Vector3.RIGHT, PI)
	return mi


func _make_box_mat(sz: Vector3, mat: Material, offset: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = sz
	b.material = mat
	mi.mesh = b
	mi.position = offset
	return mi


func _physics_process(delta: float) -> void:
	if deck_pivot == null:
		return
	sway_phase += delta * (9.5 if is_being_shaken else 2.2)
	var target_roll_deg: float = 0.0
	if is_rope_snapped:
		target_roll_deg = 24.0 + sin(sway_phase) * 2.5
	elif is_being_shaken:
		target_roll_deg = sin(sway_phase) * 9.5
		shake_Warning_elapsed_sec += delta
		if shake_Warning_elapsed_sec >= SNAP_WARNING_DURATION_SEC:
			snap_side_rope()
	else:
		shake_Warning_elapsed_sec = maxf(0.0, shake_Warning_elapsed_sec - delta * 0.5)
		target_roll_deg = sin(sway_phase) * 0.6

	deck_pivot.rotation_degrees.z = lerpf(deck_pivot.rotation_degrees.z, target_roll_deg, clampf(delta * 6.0, 0.0, 1.0))
	if deck_coll != null:
		deck_coll.rotation_degrees.z = deck_pivot.rotation_degrees.z
	for ec: CollisionShape3D in _extra_deck_colls:
		if is_instance_valid(ec):
			ec.rotation_degrees.z = deck_pivot.rotation_degrees.z
	is_being_shaken = false # Refreshed each tick while Tapanuli shakes anchors


func apply_orangutan_shake(delta: float) -> void:
	if is_rope_snapped:
		return
	var prev_sec := int(shake_Warning_elapsed_sec)
	is_being_shaken = true
	shake_Warning_elapsed_sec += delta * 0.5
	if int(shake_Warning_elapsed_sec) != prev_sec and int(shake_Warning_elapsed_sec) in [1, 5, 8]:
		if is_inside_tree() and has_node("/root/AudioDirector"):
			get_node("/root/AudioDirector").play_cue("rope_bridge_snap", global_position, 0.65)
		if int(shake_Warning_elapsed_sec) == 1 and is_inside_tree() and has_node("/root/EventBus"):
			get_node("/root/EventBus").radio_voice_line.emit("SYSTEM", "WARNING: Tapanuli Orangutan is violently fraying the Rope Bridge anchor! Drive it off before the cable snaps!", 4.5)


func snap_side_rope() -> void:
	if is_rope_snapped:
		return
	is_rope_snapped = true
	is_being_shaken = false
	if intact_right_rope != null:
		intact_right_rope.visible = false
	if snapped_right_rope != null:
		snapped_right_rope.visible = true
	if is_inside_tree() and has_node("/root/AudioDirector"):
		get_node("/root/AudioDirector").play_cue("rope_bridge_snap", global_position, 0.95)
	if is_inside_tree() and has_node("/root/EventBus"):
		get_node("/root/EventBus").radio_voice_line.emit("SYSTEM", "ROPE BRIDGE CABLE SNAPPED! Bridge tilted — crouch carefully or repair anchor with [E] Repair Kit!", 5.0)


func repair_bridge() -> void:
	is_rope_snapped = false
	shake_Warning_elapsed_sec = 0.0
	if intact_right_rope != null:
		intact_right_rope.visible = true
	if snapped_right_rope != null:
		snapped_right_rope.visible = false
	if is_inside_tree() and has_node("/root/AudioDirector"):
		get_node("/root/AudioDirector").play_cue("camp_relocate", global_position, 0.45)


func interact(player: Node) -> bool:
	if not is_rope_snapped:
		return false
	if player != null and "loadout" in player and player.loadout.consume_backpack_item("repair_kit"):
		repair_bridge()
		if is_inside_tree() and has_node("/root/EventBus"):
			get_node("/root/EventBus").radio_voice_line.emit("SYSTEM", "Highland Rope Bridge side-cable lashed & repaired.", 3.5)
		return true
	if is_inside_tree() and has_node("/root/EventBus"):
		get_node("/root/EventBus").radio_voice_line.emit("SYSTEM", "Requires a Camp Repair Kit to splice snapped bridge cable!", 3.0)
	return false


func get_interact_prompt() -> String:
	if is_rope_snapped:
		return "[E] Repair Tilted Rope Bridge Cable (Requires Repair Kit)"
	return ""
