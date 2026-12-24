class_name WorldItem
extends RigidBody3D

## Physical Jolt RigidBody3D item dropped or thrown in the jungle.
## Fixes BUG-03 completely:
## - Live thrown `frag_grenade` (2.5s fuse -> 7.5m AOE blast 180 dmg / 0.9 AP)
## - Live thrown `flashbang` (1.6s fuse -> 10m stun pulse via HabituationTracker)
## - Live lit `road_flare` (bright red OmniLight3D burning 45s + night illumination)
## - Live `acoustic_decoy` (25s periodic lure pulses pulling non-habituated apes)
## - Armed `bear_trap` / `claymore` (Area3D trigger snapping/detonating on first primate!)
## - `ammo_crate` (instant reserve ammo refill on [E] pickup!)

@export var item_id: String = "bolt_rifle"
@export var ammo_in_mag: int = 5
@export var is_armed_trap: bool = false
@export var is_live_thrown: bool = false
@export var is_stolen_by_ape: bool = false
@export var trap_targets_player: bool = false # Set true if Bornean Orangutan relocates trap outside tent!

var profile: WeaponProfile = null
var visual_anchor: Node3D = null
var _fuse_timer: float = -1.0
var _active_duration: float = 0.0
var _pulse_timer: float = 0.0
var _has_detonated: bool = false
var _trap_area: Area3D = null
var _flare_light: OmniLight3D = null


func _ready() -> void:
	add_to_group("world_items")
	add_to_group("stealable_items")
	continuous_cd = true # Prevent fast thrown grenades/flares/traps from tunneling through floors (O9)
	var all := WeaponRegistry.build_all()
	profile = all.get(item_id, null)
	_build_greybox_visual()
	if is_live_thrown:
		activate_live_throwable()
	elif is_armed_trap:
		arm_trap()


func activate_live_throwable() -> void:
	is_live_thrown = true
	match item_id:
		"frag_grenade":
			_fuse_timer = 2.5
		"flashbang":
			_fuse_timer = 1.6
		"road_flare":
			_active_duration = 45.0
			_pulse_timer = 0.5
			_spawn_flare_light()
		"acoustic_decoy":
			_active_duration = 25.0
			_pulse_timer = 1.0
		"bear_trap", "claymore":
			arm_trap()


func arm_trap() -> void:
	is_armed_trap = true
	if _trap_area != null:
		return
	_trap_area = Area3D.new()
	_trap_area.name = "TrapTriggerArea"
	var coll := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 2.2 if item_id == "claymore" else 1.25
	coll.shape = sphere
	_trap_area.add_child(coll)
	add_child(_trap_area)
	_trap_area.body_entered.connect(_on_trap_body_entered)


func disarm_trap() -> void:
	is_armed_trap = false
	if _trap_area != null and is_instance_valid(_trap_area):
		_trap_area.queue_free()
		_trap_area = null


func _physics_process(delta: float) -> void:
	if _has_detonated:
		return

	if _fuse_timer > 0.0:
		_fuse_timer -= delta
		if _fuse_timer <= 0.0:
			_detonate_fuse_item()
			return

	if _active_duration > 0.0:
		_active_duration -= delta
		_pulse_timer -= delta
		if _pulse_timer <= 0.0:
			if item_id == "road_flare":
				_pulse_timer = 2.5
				_emit_disruptor_pulse("flare_gun", 12.0)
				# Locked Q4.2: Dropping a burning Road Flare onto a dead primate corpse incinerates it (+$25 Vector Sterilized)!
				if is_inside_tree():
					for n: Node in get_tree().get_nodes_in_group("primates"):
						if n is PrimateAgent and (n as PrimateAgent).state == PrimateAgent.AIState.DEAD and (n as PrimateAgent).global_position.distance_to(global_position) <= 3.2:
							(n as PrimateAgent).incinerate_corpse()
			elif item_id == "acoustic_decoy":
				_pulse_timer = 3.0
				_emit_decoy_lure(36.0)
		if _active_duration <= 0.0:
			queue_free()


func _detonate_fuse_item() -> void:
	if _has_detonated:
		return
	_has_detonated = true
	var pos := global_position if is_inside_tree() else position

	if item_id == "frag_grenade":
		AudioDirector.play_cue("grenade_explosion", pos, 1.0)
		IslandBlackboard.register_world_hazard(pos, "explosion", 0.9)
		_apply_aoe_explosion(pos, 7.5, 180.0, 0.9, "frag_grenade")
	elif item_id == "flashbang":
		AudioDirector.play_cue("flare_pop", pos, 0.95)
		IslandBlackboard.register_world_hazard(pos, "noise", 0.7)
		_emit_disruptor_pulse("flashbang", 10.0)
		if is_inside_tree():
			for p: Node in get_tree().get_nodes_in_group("player"):
				if p is Node3D and p.global_position.distance_to(pos) <= 7.0 and p.has_method("receive_primate_attack"):
					if _compute_blast_occlusion_factor(pos, (p as Node3D).global_position + Vector3(0.0, 1.1, 0.0), p) > 0.0:
						p.receive_primate_attack(0.0, "flashbang", Vector3.ZERO, pos)

	queue_free()


func _on_trap_body_entered(body: Node3D) -> void:
	if not is_armed_trap or _has_detonated:
		return
	# Orangutans actively disarming traps with long sticks do not blindly step on them!
	if body is PrimateAgent and body.active_tactic in ["DISARM_AND_RELOCATE_TRAP", "DROP_TRAP_ON_CAMP"]:
		return
	var hit_primate := body.is_in_group("primates") and not trap_targets_player
	var hit_player := body.is_in_group("player") and trap_targets_player
	if not hit_primate and not hit_player:
		return

	_has_detonated = true
	var pos := global_position if is_inside_tree() else position
	if item_id == "claymore":
		AudioDirector.play_cue("grenade_explosion", pos, 1.0)
		IslandBlackboard.register_world_hazard(pos, "trap", 0.9)
		_apply_aoe_explosion(pos, 6.0, 210.0, 0.85, "claymore")
	elif item_id == "bear_trap":
		AudioDirector.play_cue("flare_pop", pos, 0.45)
		IslandBlackboard.register_world_hazard(pos, "trap", 0.7)
		if body.has_method("receive_damage"):
			body.receive_damage(75.0, 0.65, "bear_trap", pos, false)
			if body is PrimateAgent:
				body.stun_remaining_sec = 3.5
				body.state = PrimateAgent.AIState.STUNNED
				IslandBlackboard.report_combat_outcome(body.species_id, "ENCOUNTER_TRAP_CORRIDOR", body.active_tactic, "TRAP_TRIGGERED", 0.0, true)
		elif body.has_method("receive_primate_attack"):
			body.receive_primate_attack(35.0, "fall", Vector3.ZERO, pos)
	queue_free()


func _apply_aoe_explosion(origin: Vector3, radius: float, max_dmg: float, ap: float, weapon_id: String) -> void:
	if not is_inside_tree():
		return
	for grp: String in ["primates", "sanitation_squad"]:
		for n: Node in get_tree().get_nodes_in_group(grp):
			if n is Node3D and n.has_method("receive_damage"):
				var n3d: Node3D = n
				var d: float = n3d.global_position.distance_to(origin)
				if d <= radius:
					# Fixes Flaw B3: Solid rock/cave/tent walls occlude shrapnel & blast waves!
					var occ := _compute_blast_occlusion_factor(origin, n3d.global_position + Vector3(0.0, 0.85, 0.0), n3d)
					if occ <= 0.0:
						continue
					var falloff := clampf(1.0 - (d / radius) * 0.55, 0.45, 1.0) * occ
					n.receive_damage(max_dmg * falloff, ap, weapon_id, origin, false)
					if n is PrimateAgent and weapon_id == "claymore":
						IslandBlackboard.report_combat_outcome(n.species_id, "ENCOUNTER_TRAP_CORRIDOR", n.active_tactic, "TRAP_TRIGGERED", 0.0, true)

	for p: Node in get_tree().get_nodes_in_group("player"):
		if p is Node3D and p.has_method("receive_primate_attack"):
			var p3d: Node3D = p
			var d: float = p3d.global_position.distance_to(origin)
			if d <= radius:
				var occ_p := _compute_blast_occlusion_factor(origin, p3d.global_position + Vector3(0.0, 1.05, 0.0), p3d)
				if occ_p <= 0.0:
					continue
				var falloff := clampf(1.0 - (d / radius) * 0.65, 0.35, 1.0) * occ_p
				p.receive_primate_attack(max_dmg * 0.45 * falloff, "fall", Vector3.ZERO, origin)


func _compute_blast_occlusion_factor(origin: Vector3, target_pt: Vector3, target_obj: Object) -> float:
	if not is_inside_tree() or get_world_3d() == null:
		return 1.0
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(origin + Vector3(0.0, 0.32, 0.0), target_pt)
	q.collision_mask = 1
	q.exclude = [get_rid()]
	var hit := space.intersect_ray(q)
	if hit.is_empty() or hit["collider"] == target_obj:
		return 1.0
	# Solid StaticBody3D walls/boulders/terrain block shrapnel completely!
	return 0.0


func _emit_disruptor_pulse(tool_id: String, radius: float) -> void:
	if not is_inside_tree():
		return
	var pos := global_position
	for n: Node in get_tree().get_nodes_in_group("primates"):
		if n is PrimateAgent and n.state != PrimateAgent.AIState.DEAD and n.global_position.distance_to(pos) <= radius:
			if tool_id == "flashbang" and _compute_blast_occlusion_factor(pos, n.global_position + Vector3(0.0, 0.85, 0.0), n) <= 0.0:
				continue
			n.receive_non_lethal_disruptor(tool_id, pos)


func _emit_decoy_lure(radius: float) -> void:
	if not is_inside_tree():
		return
	var pos := global_position
	AudioDirector.play_cue("flare_pop", pos, 0.6)
	for n: Node in get_tree().get_nodes_in_group("primates"):
		if n is PrimateAgent and n.state != PrimateAgent.AIState.DEAD and n.global_position.distance_to(pos) <= radius:
			var resp := IslandBlackboard.register_non_lethal_disruptor(n.species_id, "acoustic_decoy")
			if not bool(resp["ignore_disruptor"]):
				n._patrol_target = pos


func _spawn_flare_light() -> void:
	if _flare_light != null:
		return
	_flare_light = OmniLight3D.new()
	_flare_light.light_color = Color(1.0, 0.24, 0.14)
	_flare_light.light_energy = 5.5
	_flare_light.omni_range = 16.0
	_flare_light.position = Vector3(0.0, 0.25, 0.0)
	add_child(_flare_light)


func _build_greybox_visual() -> void:
	if visual_anchor != null:
		return
	visual_anchor = Node3D.new()
	visual_anchor.name = "VisualAnchor"
	add_child(visual_anchor)

	var sz := profile.greybox_size if profile != null else Vector3(0.2, 0.2, 0.4)
	var col := profile.greybox_color if profile != null else Color(0.7, 0.7, 0.2)

	var mesh_inst := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = sz
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	if profile != null and profile.tier == 4:
		mat.emission_enabled = true
		mat.emission = Color(0.9, 0.55, 0.15)
		mat.emission_energy_multiplier = 0.6
	box.material = mat
	mesh_inst.mesh = box
	visual_anchor.add_child(mesh_inst)

	if get_node_or_null("CollisionShape3D") == null:
		var coll := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = sz
		coll.shape = shape
		add_child(coll)


func get_interact_prompt() -> String:
	var label := profile.display_name if profile != null else item_id
	if item_id == "ammo_crate":
		return "[E] Open Reserve Ammo Crate (+3 Mags)"
	if is_armed_trap:
		return "[E] Disarm & Pick Up %s" % label
	return "[E] Pick up %s" % label
