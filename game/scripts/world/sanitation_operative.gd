class_name SanitationOperative
extends CharacterBody3D

## Act III Aethelgard Bio-Resources "Sanitation" Clean-Up Mercenary.
## Equipped with ballistic armor, suppressed rifle bursts, and thermal tracking.
## - Attacking them without uploading the Satellite Uplink triggers Ending 2 (Last Stand in the Mud).
## - If player rigged the LZ Ambush (`GameState.lz_ambush_rigged`), learning apes ambush the squad!

const GRAVITY: float = 14.5

@export var max_hp: float = 160.0
@export var move_speed: float = 5.2
@export var fire_range_m: float = 34.0

var hp: float = 160.0
var is_dead: bool = false
var is_ambushed_by_apes: bool = false
var _fire_cooldown: float = 0.0


func _ready() -> void:
	add_to_group("sanitation_squad")
	hp = max_hp
	_build_greybox_visual()


func _make_part_mat(col: Color, rough: float = 0.65, metallic: float = 0.15, emissive: bool = false, em_col: Color = Color.BLACK) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metallic
	if emissive:
		m.emission_enabled = true
		m.emission = em_col
		m.emission_energy_multiplier = 2.2
	return m


func _add_part_mesh(parent: Node3D, mesh: Mesh, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


func _build_greybox_visual() -> void:
	if get_node_or_null("VisualAnchor") == null:
		var anchor := Node3D.new()
		anchor.name = "VisualAnchor"
		anchor.scale = Vector3.ONE
		add_child(anchor)

		var armor_mat := _make_part_mat(Color(0.20, 0.24, 0.19), 0.72, 0.18)
		var hazmat_mat := _make_part_mat(Color(0.84, 0.74, 0.16), 0.60, 0.10)
		var dark_mat := _make_part_mat(Color(0.11, 0.12, 0.13), 0.52, 0.42)
		var gun_mat := _make_part_mat(Color(0.08, 0.08, 0.10), 0.38, 0.75)
		var visor_mat := _make_part_mat(Color(0.18, 0.92, 0.98), 0.20, 0.20, true, Color(0.15, 0.85, 0.95))
		var canister_mat := _make_part_mat(Color(0.76, 0.58, 0.14), 0.45, 0.45)

		# 1) Tactical Legs & Boots
		for side: float in [-0.14, 0.14]:
			var leg_b := BoxMesh.new()
			leg_b.size = Vector3(0.18, 0.78, 0.20)
			leg_b.material = armor_mat
			_add_part_mesh(anchor, leg_b, Vector3(side, 0.42, 0.0))
			var boot_b := BoxMesh.new()
			boot_b.size = Vector3(0.20, 0.18, 0.28)
			boot_b.material = dark_mat
			_add_part_mesh(anchor, boot_b, Vector3(side, 0.09, -0.03))

		# 2) Armored Tactical Torso & Hazmat Plate Carrier
		var torso_b := BoxMesh.new()
		torso_b.size = Vector3(0.48, 0.62, 0.28)
		torso_b.material = hazmat_mat
		_add_part_mesh(anchor, torso_b, Vector3(0.0, 1.12, 0.0))

		var vest_b := BoxMesh.new()
		vest_b.size = Vector3(0.52, 0.46, 0.33)
		vest_b.material = armor_mat
		_add_part_mesh(anchor, vest_b, Vector3(0.0, 1.14, 0.0))

		# 3) Shoulder Pads & Tactical Arms
		for side: float in [-0.31, 0.31]:
			var pad_b := BoxMesh.new()
			pad_b.size = Vector3(0.16, 0.16, 0.24)
			pad_b.material = armor_mat
			_add_part_mesh(anchor, pad_b, Vector3(side, 1.36, 0.0), Vector3(0.0, 0.0, -14.0 * signf(side)))
			var arm_b := BoxMesh.new()
			arm_b.size = Vector3(0.13, 0.44, 0.14)
			arm_b.material = hazmat_mat
			_add_part_mesh(anchor, arm_b, Vector3(side * 0.92, 1.14, -0.14), Vector3(48.0, 0.0, 0.0))

		# 4) Ballistic Helmet & Glowing Tactical Visor Slit
		var helm_sp := SphereMesh.new()
		helm_sp.radius = 0.18
		helm_sp.height = 0.34
		helm_sp.radial_segments = 10
		helm_sp.rings = 6
		helm_sp.material = armor_mat
		_add_part_mesh(anchor, helm_sp, Vector3(0.0, 1.62, 0.0))

		var rim_b := BoxMesh.new()
		rim_b.size = Vector3(0.32, 0.12, 0.28)
		rim_b.material = dark_mat
		_add_part_mesh(anchor, rim_b, Vector3(0.0, 1.54, -0.02))

		var visor_b := BoxMesh.new()
		visor_b.size = Vector3(0.24, 0.055, 0.06)
		visor_b.material = visor_mat
		_add_part_mesh(anchor, visor_b, Vector3(0.0, 1.60, -0.16))

		# 5) Rear Hazmat Canister Backpack
		var pack_b := BoxMesh.new()
		pack_b.size = Vector3(0.34, 0.42, 0.18)
		pack_b.material = dark_mat
		_add_part_mesh(anchor, pack_b, Vector3(0.0, 1.16, 0.22))
		for c_side: float in [-0.09, 0.09]:
			var tank := CylinderMesh.new()
			tank.top_radius = 0.065
			tank.bottom_radius = 0.065
			tank.height = 0.38
			tank.radial_segments = 8
			tank.material = canister_mat
			_add_part_mesh(anchor, tank, Vector3(c_side, 1.18, 0.30))

		# 6) Held Black Tactical Rifle (forward -Z)
		var rifle_root := Node3D.new()
		rifle_root.name = "HeldTacticalRifle"
		rifle_root.position = Vector3(0.16, 1.12, -0.34)
		anchor.add_child(rifle_root)
		var rec_b := BoxMesh.new()
		rec_b.size = Vector3(0.07, 0.11, 0.48)
		rec_b.material = gun_mat
		_add_part_mesh(rifle_root, rec_b, Vector3(0.0, 0.0, -0.08))
		var barrel := CylinderMesh.new()
		barrel.top_radius = 0.022
		barrel.bottom_radius = 0.025
		barrel.height = 0.42
		barrel.radial_segments = 8
		barrel.material = gun_mat
		_add_part_mesh(rifle_root, barrel, Vector3(0.0, 0.02, -0.45), Vector3(90.0, 0.0, 0.0))
		var mag_b := BoxMesh.new()
		mag_b.size = Vector3(0.05, 0.16, 0.08)
		mag_b.material = dark_mat
		_add_part_mesh(rifle_root, mag_b, Vector3(0.0, -0.10, -0.10), Vector3(14.0, 0.0, 0.0))
		var optic_b := BoxMesh.new()
		optic_b.size = Vector3(0.055, 0.06, 0.16)
		optic_b.material = dark_mat
		_add_part_mesh(rifle_root, optic_b, Vector3(0.0, 0.08, -0.06))

	if get_node_or_null("CollisionShape3D") == null:
		var coll := CollisionShape3D.new()
		var shape := CapsuleShape3D.new()
		shape.radius = 0.42
		shape.height = 1.8
		coll.shape = shape
		coll.position.y = 0.9
		add_child(coll)


func _physics_process(delta: float) -> void:
	if is_dead:
		return
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	_fire_cooldown = maxf(0.0, _fire_cooldown - delta)

	# If ambushed at the LZ by surviving learning apes, engage the ambush apes first!
	if is_ambushed_by_apes:
		var ape_target := _find_nearest_ambush_ape()
		if ape_target != null:
			var a_dist := global_position.distance_to(ape_target.global_position)
			if a_dist > 10.0:
				var a_dir := ape_target.global_position - global_position
				a_dir.y = 0.0
				if a_dir.length_squared() > 0.01:
					a_dir = a_dir.normalized()
					velocity.x = a_dir.x * (move_speed * 0.75)
					velocity.z = a_dir.z * (move_speed * 0.75)
			else:
				velocity.x = 0.0
				velocity.z = 0.0
			if a_dist <= fire_range_m and _fire_cooldown <= 0.0 and _has_line_of_sight(ape_target):
				_fire_cooldown = 0.95
				AudioDirector.play_cue("rifle_shot", global_position, 0.55)
				ape_target.receive_damage(18.0, 0.5, "sanitation_rifle", global_position, false)
			_step_move_and_face()
			return

	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		_step_move_and_face()
		return

	var player: Node3D = players[0]
	var dist := global_position.distance_to(player.global_position)
	if GameState.attacked_sanitation_squad or GameState.satellite_uplink_sent:
		if dist > 14.0:
			var dir := (player.global_position - global_position)
			dir.y = 0.0
			if dir.length_squared() > 0.01:
				dir = dir.normalized()
				velocity.x = dir.x * move_speed
				velocity.z = dir.z * move_speed
		else:
			velocity.x = 0.0
			velocity.z = 0.0

		if dist <= fire_range_m and _fire_cooldown <= 0.0 and _has_line_of_sight(player):
			_fire_cooldown = 1.1 if is_ambushed_by_apes else 0.55
			AudioDirector.play_cue("rifle_shot", global_position, 0.55)
			if player.has_method("receive_primate_attack") and not is_ambushed_by_apes:
				player.receive_primate_attack(14.0, "melee")
	_step_move_and_face()


func _step_move_and_face() -> void:
	var anchor := get_node_or_null("VisualAnchor") as Node3D
	if anchor != null and Vector2(velocity.x, velocity.z).length_squared() > 0.05:
		anchor.rotation.y = atan2(-velocity.x, -velocity.z)
	move_and_slide()


func _find_nearest_ambush_ape() -> PrimateAgent:
	var best: PrimateAgent = null
	var best_d := 9999.0
	for n: Node in get_tree().get_nodes_in_group("lz_ambush_apes"):
		if n is PrimateAgent:
			var ape: PrimateAgent = n
			if ape.state != PrimateAgent.AIState.DEAD:
				var d := global_position.distance_to(ape.global_position)
				if d < best_d:
					best_d = d
					best = ape
	return best


func _has_line_of_sight(target: Node3D) -> bool:
	if not is_inside_tree() or get_world_3d() == null:
		return false
	var space_state := get_world_3d().direct_space_state
	var origin := global_position + Vector3(0.0, 1.5, 0.0)
	var dest := target.global_position + Vector3(0.0, 1.2, 0.0)
	var query := PhysicsRayQueryParameters3D.create(origin, dest)
	query.exclude = [get_rid()]
	query.collision_mask = 1
	var hit := space_state.intersect_ray(query)
	return hit.is_empty() or hit["collider"] == target


func receive_damage(amount: float, armor_pierce: float, _weapon_id: String, _attacker_pos: Vector3) -> void:
	if is_dead:
		return
	if _weapon_id != "ape_ambush" and not GameState.attacked_sanitation_squad:
		GameState.attacked_sanitation_squad = true
		if not GameState.satellite_uplink_sent:
			EventBus.radio_voice_line.emit("VOICE", "Contractor has gone rogue! Sanitation Squad—liquidate with extreme prejudice!", 6.0)

	var mult := lerpf(0.6, 1.0, clampf(armor_pierce, 0.0, 1.0))
	hp -= amount * mult
	if hp <= 0.0:
		is_dead = true
		visible = false
		collision_layer = 0
