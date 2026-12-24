class_name ParachuteSupplyPod
extends StaticBody3D

## Physical Descending Aethelgard Parachute Supply Drop Crate (Fixes Flaw B6 + Locked Q6.2).
## - Descends from `y + 85m` under a billowing canopy parachute with blinking amber strobe
##   and tall rising orange signal smoke (`[DROP]` marker on Top Compass!).
## - Supports both **Camp Drop (Base Cost)** and **Near-Player Field Air-Drop (`+5%` surcharge)**.
## - **Locked Q6.2 (`45s` Ape Crate Theft):** Leaving a landed crate uncollected for `> 45.0s`
##   while provoked Chimps/Orangutans are nearby lets an ape pry open the pod and steal your
##   newly purchased weapon/grenade right out of the crate!

const DROP_START_ALTITUDE_M: float = 85.0
const DESCENT_SPEED_MPS: float = 15.5
const APE_THEFT_GRACE_SEC: float = 45.0

@export var item_id: String = "pump_shotgun"
@export var bundled_item_ids: Array[String] = []
@export var ammo_in_mag: int = 6
@export var is_near_player_drop: bool = false

var target_ground_pos: Vector3 = Vector3.ZERO
var is_landed: bool = false
var uncollected_sec: float = 0.0
var is_looted: bool = false

var _chute_root: Node3D = null
var _smoke_pillar: MeshInstance3D = null
var _strobe_light: OmniLight3D = null
var _sway_time: float = 0.0
var _profile: WeaponProfile = null


func _ready() -> void:
	add_to_group("parachute_supply_pods")
	add_to_group("camp_structures")
	collision_layer = 2 # Non-blocking if landing near feet, clickable via Layer 1+2 InteractRay!
	collision_mask = 0
	var all := WeaponRegistry.build_all()
	if item_id.is_empty() and not bundled_item_ids.is_empty():
		item_id = bundled_item_ids[0]
	_profile = all.get(item_id, null)
	if ammo_in_mag < 0 and _profile != null:
		ammo_in_mag = _profile.magazine_size
	_build_pod_and_parachute_visuals()


func start_airdrop_at(ground_target: Vector3) -> void:
	target_ground_pos = ground_target
	global_position = ground_target + Vector3(0.0, DROP_START_ALTITUDE_M, 0.0)
	is_landed = false
	uncollected_sec = 0.0
	if is_inside_tree() and has_node("/root/AudioDirector"):
		get_node("/root/AudioDirector").play_cue("parachute_rustle", global_position, 0.45)


func _build_pod_and_parachute_visuals() -> void:
	# 1) Armored olive-grey Aethelgard Drop Crate + orange hazard stripes
	var crate_mi := MeshInstance3D.new()
	var cbox := BoxMesh.new()
	cbox.size = Vector3(0.96, 0.78, 0.96)
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(0.24, 0.27, 0.23)
	cmat.roughness = 0.65
	cbox.material = cmat
	crate_mi.mesh = cbox
	crate_mi.position = Vector3(0.0, 0.39, 0.0)
	add_child(crate_mi)

	var stripe_mi := MeshInstance3D.new()
	var sbox := BoxMesh.new()
	sbox.size = Vector3(1.0, 0.14, 1.0)
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.96, 0.48, 0.12)
	smat.emission_enabled = true
	smat.emission = Color(0.85, 0.38, 0.08)
	sbox.material = smat
	stripe_mi.mesh = sbox
	stripe_mi.position = Vector3(0.0, 0.52, 0.0)
	add_child(stripe_mi)

	var coll := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.2, 1.1, 1.2)
	coll.shape = shape
	coll.position = Vector3(0.0, 0.55, 0.0)
	add_child(coll)

	# 2) Billowing Parachute Canopy + 4 Suspension Lines (folds away on landing!)
	_chute_root = Node3D.new()
	_chute_root.name = "ParachuteCanopy"
	var dome_mi := MeshInstance3D.new()
	var dome := SphereMesh.new()
	dome.radius = 2.6
	dome.height = 2.4
	dome.is_hemisphere = true
	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = Color(0.82, 0.46, 0.16) if is_near_player_drop else Color(0.36, 0.44, 0.30)
	dmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	dome.material = dmat
	dome_mi.mesh = dome
	dome_mi.position = Vector3(0.0, 5.2, 0.0)
	_chute_root.add_child(dome_mi)

	var cord_mat := StandardMaterial3D.new()
	cord_mat.albedo_color = Color(0.75, 0.72, 0.62)
	for corner: Vector3 in [Vector3(-1.4, 2.9, -1.4), Vector3(1.4, 2.9, -1.4), Vector3(-1.4, 2.9, 1.4), Vector3(1.4, 2.9, 1.4)]:
		var cord := MeshInstance3D.new()
		var ccyl := CylinderMesh.new()
		ccyl.top_radius = 0.02
		ccyl.bottom_radius = 0.02
		ccyl.height = 4.6
		ccyl.material = cord_mat
		cord.mesh = ccyl
		cord.position = corner * 0.5 + Vector3(0, 1.4, 0)
		cord.rotation_degrees = Vector3(corner.z * -11.0, 0.0, corner.x * 11.0)
		_chute_root.add_child(cord)
	add_child(_chute_root)

	# 3) Tall Billowing Orange Signal Smoke Column + Blinking Strobe Light (visible over dense ferns!)
	_smoke_pillar = MeshInstance3D.new()
	var sm_cyl := CylinderMesh.new()
	sm_cyl.top_radius = 1.35
	sm_cyl.bottom_radius = 0.28
	sm_cyl.height = 14.5
	var sm_mat := StandardMaterial3D.new()
	sm_mat.albedo_color = Color(1.0, 0.46, 0.12, 0.46)
	sm_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm_mat.emission_enabled = true
	sm_mat.emission = Color(0.95, 0.38, 0.08)
	sm_mat.emission_energy_multiplier = 0.7
	sm_cyl.material = sm_mat
	_smoke_pillar.mesh = sm_cyl
	_smoke_pillar.position = Vector3(0.0, 7.6, 0.0)
	_smoke_pillar.visible = false
	add_child(_smoke_pillar)

	_strobe_light = OmniLight3D.new()
	_strobe_light.light_color = Color(1.0, 0.52, 0.14)
	_strobe_light.light_energy = 4.5
	_strobe_light.omni_range = 22.0
	_strobe_light.position = Vector3(0.0, 1.25, 0.0)
	add_child(_strobe_light)


func _physics_process(delta: float) -> void:
	if is_looted:
		return
	_sway_time += delta
	if _strobe_light != null:
		_strobe_light.light_energy = 5.5 if fmod(_sway_time, 0.75) < 0.35 else 0.6

	if not is_landed:
		global_position.y = move_toward(global_position.y, target_ground_pos.y, DESCENT_SPEED_MPS * delta)
		if _chute_root != null:
			_chute_root.rotation_degrees.z = sin(_sway_time * 2.4) * 6.5
		if global_position.y <= target_ground_pos.y + 0.04:
			_on_touchdown()
		return

	# Landed on jungle floor: count up uncollected seconds for Locked Q6.2 (45s Ape Crate Theft)!
	uncollected_sec += delta
	if uncollected_sec >= APE_THEFT_GRACE_SEC:
		_check_ape_supply_crate_theft()


func _on_touchdown() -> void:
	is_landed = true
	global_position = target_ground_pos
	if _chute_root != null:
		_chute_root.visible = false
	if _smoke_pillar != null:
		_smoke_pillar.visible = true
	if is_inside_tree():
		if has_node("/root/AudioDirector"):
			get_node("/root/AudioDirector").play_cue("supply_pod_boom", global_position, 0.95)
		if has_node("/root/EventBus"):
			get_node("/root/EventBus").supply_pod_landed.emit(global_position, item_id)
		# Sonic boom & orange smoke draw curious/provoked local apes within 75m toward drop zone!
		for n: Node in get_tree().get_nodes_in_group("primates"):
			if n is PrimateAgent:
				var ape: PrimateAgent = n
				if ape.state == PrimateAgent.AIState.PATROL_NATURAL and ape.global_position.distance_to(global_position) <= 75.0:
					ape._patrol_target = global_position + Vector3(3.0, 0.0, 3.0)


func _check_ape_supply_crate_theft() -> void:
	if not is_inside_tree():
		return
	for n: Node in get_tree().get_nodes_in_group("primates"):
		if n is PrimateAgent:
			var ape: PrimateAgent = n
			if ape.state == PrimateAgent.AIState.DEAD or ape.is_passive_wounded:
				continue
			if ape.profile.taxonomic_group not in ["Pan", "Orangutan"]:
				continue
			if not ape._is_locally_provoked():
				continue
			if ape.global_position.distance_to(global_position) <= 38.0:
				execute_ape_crate_theft(ape)
				return


func execute_ape_crate_theft(thief_ape: PrimateAgent) -> bool:
	if is_looted or thief_ape == null:
		return false
	var all := WeaponRegistry.build_all()
	var stolen_id: String = ""
	if not bundled_item_ids.is_empty():
		for i: int in range(bundled_item_ids.size()):
			var cid := bundled_item_ids[i]
			var prof: WeaponProfile = all.get(cid, null)
			if prof != null and prof.stealable_by_apes:
				stolen_id = cid
				bundled_item_ids.remove_at(i)
				break
		if stolen_id.is_empty():
			for i: int in range(bundled_item_ids.size()):
				var cid := bundled_item_ids[i]
				if all.has(cid):
					stolen_id = cid
					bundled_item_ids.remove_at(i)
					break
	if stolen_id.is_empty():
		stolen_id = item_id if all.has(item_id) else "bolt_rifle"
	var stolen_prof: WeaponProfile = all.get(stolen_id, null)
	is_looted = true
	thief_ape.carried_stolen_item_id = stolen_id
	thief_ape._backfire_sequence_sec = 0.0
	thief_ape.state = PrimateAgent.AIState.STEAL_AND_BACKFIRE
	var label := stolen_prof.display_name if stolen_prof != null else stolen_id
	if is_inside_tree() and has_node("/root/EventBus"):
		get_node("/root/EventBus").radio_voice_line.emit(
			"VOICE",
			"DAMMIT, 409! You left your Supply Crate smoking in the brush too long — a %s pried open the pod and stole your %s!" % [thief_ape.profile.display_name, label],
			5.5
		)
	queue_free()
	return true


func interact(player: Node) -> bool:
	if is_looted or player == null or not ("loadout" in player):
		return false
	if not is_landed:
		EventBus.radio_voice_line.emit("SYSTEM", "Supply Crate still descending on parachute!", 2.0)
		return false

	var loadout: InventoryLoadout = player.loadout
	var all := WeaponRegistry.build_all()
	var items_to_claim: Array[String] = bundled_item_ids.duplicate() if not bundled_item_ids.is_empty() else [item_id]
	var claimed_labels: Array[String] = []
	var remaining: Array[String] = []

	for idx: int in range(items_to_claim.size()):
		var cid: String = items_to_claim[idx]
		var prof: WeaponProfile = all.get(cid, null)
		var label: String = prof.display_name if prof != null else cid
		if cid == "ammo_crate":
			loadout.refill_all_reserve_ammo()
			claimed_labels.append("Reserve Ammo (+3 Mags)")
			continue
		var mag: int = ammo_in_mag if (idx == 0 and cid == item_id and ammo_in_mag >= 0) else (prof.magazine_size if prof != null else -1)
		var swap_res := loadout.add_item_with_swap(cid, mag)
		if bool(swap_res["added"]):
			var replaced_id: String = str(swap_res["replaced_item_id"])
			if not replaced_id.is_empty() and player.has_method("_spawn_world_item_ahead"):
				player._spawn_world_item_ahead(replaced_id, int(swap_res["replaced_ammo"]), 1.8)
			claimed_labels.append(label)
		else:
			remaining.append(cid)

	bundled_item_ids = remaining
	if remaining.is_empty():
		is_looted = true
		if claimed_labels.size() == 1:
			EventBus.radio_voice_line.emit("SYSTEM", "Claimed Supply Crate: %s." % claimed_labels[0], 3.0)
		else:
			EventBus.radio_voice_line.emit("SYSTEM", "Claimed Supply Bundle (%d items): %s." % [claimed_labels.size(), ", ".join(claimed_labels)], 3.5)
		queue_free()
		return true

	item_id = remaining[0]
	_profile = all.get(item_id, null)
	if not claimed_labels.is_empty():
		EventBus.radio_voice_line.emit(
			"SYSTEM",
			"Claimed %s. %d item(s) remain in crate (Backpack 6/6 full — free a slot & press [E])." % [", ".join(claimed_labels), remaining.size()],
			3.5
		)
		return true

	EventBus.radio_voice_line.emit("SYSTEM", "Backpack full (6/6 slots)! Free a slot before claiming crate.", 3.0)
	return false


func get_interact_prompt() -> String:
	var label := _profile.display_name if _profile != null else item_id
	if bundled_item_ids.size() > 1:
		label = "%d-Item Bundle (%s + %d more)" % [bundled_item_ids.size(), label, bundled_item_ids.size() - 1]
	if not is_landed:
		return "Parachute Supply Crate Descending (%s)..." % label
	var rem := maxf(0.0, APE_THEFT_GRACE_SEC - uncollected_sec)
	return "[E] Open Supply Drop Crate: %s (Smoke Exposed — %.0fs safe)" % [label, rem]
