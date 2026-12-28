class_name ForwardCamp
extends Node3D

## Linear Sector Forward Camp Controller.
## Coordinates Tent integrity (Permadeath anchor), Generator, Cryo-Cooler, Floodlights,
## Perimeter Defenses, Counter-Intel sensors, and noisy Aethelgard Supply Drop Pods.

const TENT_MAX_HP: float = 180.0
const TENT_TIER2_MAX_HP: float = 260.0
const SUPPLY_POD_HEAT_SPIKE: float = 18.0
const BUNDLE_ORDER_COOLDOWN_SEC: float = 4.0

@export var sector_number: int = 1

var tent_hp: float = TENT_MAX_HP
var tent_reinforced_level: int = 0 # 0 = canvas (vulnerable to Western Chimp spear stabs), 1 = scrap plated
var floodlights_intact: bool = true

var generator: CampGenerator = null
var cryo_cooler: CryoCooler = null
var bedroll: CampBedroll = null
var defenses: Array[PerimeterDefense] = []
var sensors: Array[CounterIntelSensor] = []
var floodlight_nodes: Array[Light3D] = []
var sabotage_progress: float = 0.0 ## Sumatran Orangutan time-progression sabotage bar [0..100] (Q3.4b)
var sensors_mud_blinded: bool = false
var _bundle_cooldown_sec: float = 0.0


func _ready() -> void:
	add_to_group("forward_camp")
	EventBus.tier4_arsenal_dropped.connect(_on_tier4_arsenal_dropped)


func _on_tier4_arsenal_dropped() -> void:
	# Fixes BUG-05: Physically drop the Act III Tier-4 Corporate Arsenal Supply Pod!
	var drop_center := global_position + Vector3(4.5, 0.8, 3.5)
	var t4_items: Array[String] = ["thermal_rifle", "auto_shotgun", "wp_launcher"]
	for i: int in range(t4_items.size()):
		var item_id := t4_items[i]
		var all := WeaponRegistry.build_all()
		var prof: WeaponProfile = all.get(item_id, null)
		var dropped := WorldItem.new()
		dropped.item_id = item_id
		dropped.ammo_in_mag = prof.magazine_size if prof != null else 10
		var pos := drop_center + Vector3(float(i) * 1.1, 0.5, 0.0)
		if is_inside_tree() and get_tree().current_scene != null:
			get_tree().current_scene.add_child(dropped)
			dropped.global_position = pos
		else:
			add_child(dropped)
			dropped.position = pos
	AudioDirector.play_cue("supply_pod_boom", drop_center, 0.95)
	EventBus.radio_voice_line.emit("VOICE", "Sample #10 verified! Tier-4 Heavy Arsenal Pod dropped at Forward Camp. Execute Protocol Clean Sweep.", 7.5)


func upgrade_optics() -> bool:
	if GameState.optics_upgraded or not GameState.spend_credits(380):
		return false
	GameState.optics_upgraded = true
	EventBus.radio_voice_line.emit("SYSTEM", "Illuminated Optics & Wide-Cone Scanner installed — tighter ADS spread & 8 deg binocular lock-on.", 5.0)
	return true


func upgrade_suppressor_kit() -> bool:
	if GameState.suppressor_upgraded or not GameState.spend_credits(420):
		return false
	GameState.suppressor_upgraded = true
	EventBus.radio_voice_line.emit("SYSTEM", "Modular Firearm Suppressor Kit installed — non-launcher gunshot noise reduced by 45%.", 5.0)
	return true


func upgrade_night_vision_cell() -> bool:
	if GameState.nv_battery_upgraded or not GameState.spend_credits(360):
		return false
	GameState.nv_battery_upgraded = true
	if is_inside_tree():
		for p: Node in get_tree().get_nodes_in_group("player"):
			if "flashlight_battery" in p:
				p.flashlight_battery = 100.0
	EventBus.radio_voice_line.emit("SYSTEM", "High-Capacity Night-Vision Cell installed — 50% battery drain & instant 100% recharge.", 5.0)
	return true
func upgrade_audio_filter() -> bool:
	var next_tier := GameState.audio_upgrade_tier + 1
	if next_tier > 2:
		return false
	var cost := 180 if next_tier == 1 else 320
	if not GameState.spend_credits(cost):
		return false
	GameState.audio_upgrade_tier = next_tier
	AudioDirector.set_audio_upgrade_tier(next_tier)
	var msg := "Helmet Audio Filter Tier 1 installed — static reduced." if next_tier == 1 else "Helmet Audio Filter Tier 2 installed — raw primate acoustic channel unmasked."
	EventBus.radio_voice_line.emit("SYSTEM", msg, 5.0)
	return true


func _physics_process(delta: float) -> void:
	_bundle_cooldown_sec = maxf(0.0, _bundle_cooldown_sec - delta)
	_sync_floodlights()


func _sync_floodlights() -> void:
	var lit := floodlights_intact and generator != null and generator.is_running and not generator.is_broken
	for l: Light3D in floodlight_nodes:
		if is_instance_valid(l):
			l.visible = lit


func smash_floodlights() -> void:
	floodlights_intact = false
	_sync_floodlights()


func register_components(
	p_generator: CampGenerator,
	p_cooler: CryoCooler,
	p_defenses: Array[PerimeterDefense] = [],
	p_sensors: Array[CounterIntelSensor] = [],
	p_lights: Array[Light3D] = []
) -> void:
	generator = p_generator
	cryo_cooler = p_cooler
	if cryo_cooler != null:
		cryo_cooler.generator_ref = generator
	defenses = p_defenses
	sensors = p_sensors
	floodlight_nodes = p_lights
	_sync_floodlights()


func receive_tent_damage(amount: float, is_canvas_spear_stab: bool = false) -> void:
	if not GameState.tent_intact:
		return
	var effective := amount
	if is_canvas_spear_stab:
		if tent_reinforced_level >= 2:
			effective *= 0.05 # Tier 2 heavy scrap armor deflects nearly all spear thrusts!
		elif tent_reinforced_level >= 1:
			effective *= 0.2 # Tier 1 scrap plating mitigates spear thrusts through canvas!
	tent_hp = maxf(0.0, tent_hp - effective)
	if tent_hp <= 0.0:
		GameState.tent_intact = false
		GameState.stop_rest()
	EventBus.tent_integrity_changed.emit(GameState.tent_intact, tent_hp, tent_reinforced_level)


func reinforce_tent() -> bool:
	if tent_reinforced_level == 0:
		if not GameState.spend_credits(220):
			return false
		tent_reinforced_level = 1
		tent_hp = TENT_MAX_HP
		EventBus.tent_integrity_changed.emit(GameState.tent_intact, tent_hp, tent_reinforced_level)
		return true
	if tent_reinforced_level == 1:
		if not GameState.spend_credits(480):
			return false
		tent_reinforced_level = 2
		tent_hp = TENT_TIER2_MAX_HP
		_apply_tent_tier2_armor_visuals()
		EventBus.tent_integrity_changed.emit(GameState.tent_intact, tent_hp, tent_reinforced_level)
		EventBus.radio_voice_line.emit("SYSTEM", "Forward Camp Tent upgraded to Tier 2 Heavy Scrap Armor (260 HP, 95% spear deflection).", 5.0)
		return true
	return false


func _apply_tent_tier2_armor_visuals() -> void:
	var tent := get_node_or_null("TentStructure")
	if tent == null or tent.get_node_or_null("Tier2ScrapArmor") != null:
		return
	var armor_root := Node3D.new()
	armor_root.name = "Tier2ScrapArmor"
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.32, 0.34, 0.36)
	mat.metallic = 0.65
	mat.roughness = 0.48
	for plate: Array in [
		[Vector3(0.10, 1.35, 3.3), Vector3(-2.22, 0.95, 0.0)],
		[Vector3(0.10, 1.35, 3.3), Vector3(2.22, 0.95, 0.0)],
		[Vector3(4.1, 1.35, 0.10), Vector3(0.0, 0.95, -1.92)],
		[Vector3(0.45, 2.05, 0.14), Vector3(-1.95, 1.02, 1.82)],
		[Vector3(0.45, 2.05, 0.14), Vector3(1.95, 1.02, 1.82)],
	]:
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = plate[0]
		b.material = mat
		mi.mesh = b
		mi.position = plate[1]
		armor_root.add_child(mi)
	tent.add_child(armor_root)


func _resolve_airdrop_landing_pos(drop_origin: Vector3, near_player_airdrop: bool, refund_cost: int) -> Dictionary:
	var scatter := 4.5 if near_player_airdrop else 3.0
	var landing_pos := drop_origin + Vector3(randf_range(-scatter, scatter), 0.0, randf_range(-scatter, scatter))
	if near_player_airdrop and is_inside_tree() and get_world_3d() != null and get_tree().current_scene is PelagusIslandBuilder:
		# Nudge clear of active Forward Camp Tent eave so random scatter near camp doesn't false-positive as a cave roof
		if Vector2(landing_pos.x - global_position.x, landing_pos.z - global_position.z).length() < 3.4:
			var out_dir := Vector2(landing_pos.x - global_position.x, landing_pos.z - global_position.z)
			out_dir = out_dir.normalized() if out_dir.length_squared() > 0.01 else Vector2(1.0, 0.0)
			landing_pos.x = global_position.x + out_dir.x * 3.8
			landing_pos.z = global_position.z + out_dir.y * 3.8
		var sky_from := Vector3(landing_pos.x, PelagusIslandBuilder.sample_height(landing_pos.x, landing_pos.z) + 2.0, landing_pos.z)
		var sky_q := PhysicsRayQueryParameters3D.create(sky_from, sky_from + Vector3.UP * 36.0)
		sky_q.collision_mask = 1
		var sky_hit := get_world_3d().direct_space_state.intersect_ray(sky_q)
		if not sky_hit.is_empty():
			GameState.add_credits(refund_cost)
			EventBus.radio_voice_line.emit("SYSTEM", "AIR-DROP BLOCKED: Overhead cave ceiling/rock roof obstructing canopy — step into open sky! Credits refunded.", 4.5)
			return {"ok": false, "pos": landing_pos}
		if PelagusIslandBuilder.get_water_depth_at(landing_pos.x, landing_pos.z) > 0.65:
			for r_try: float in [10.0, 20.0, 34.0]:
				var snapped := false
				for ai: int in range(8):
					var ang := (float(ai) / 8.0) * TAU
					var cand := Vector3(landing_pos.x + cos(ang) * r_try, 0.0, landing_pos.z + sin(ang) * r_try)
					if PelagusIslandBuilder.get_water_depth_at(cand.x, cand.z) <= 0.45 and Vector2(cand.x, cand.z).length() <= 1380.0:
						landing_pos = cand
						snapped = true
						break
				if snapped:
					break
	return {"ok": true, "pos": landing_pos}


## Locked Dynamic Corporate Risk Surge (`CHARGED TO CONTRACT #409 LEDGER`):
## - Camp Drop: `+0%` (`1.00`)
## - Near-Player Field Air-Drop: `+5%` (Act I) -> `+12%` (Act II high heat >= 40) -> `+20%` (Night / Sample 9 Siege)!
func get_near_player_surge_multiplier() -> float:
	if GameState.is_night() or GameState.sample_9_siege_active:
		return 1.20
	if GameState.current_act >= 2 and IslandBlackboard.base_heat >= 40.0:
		return 1.12
	return 1.05


func get_near_player_surge_percent() -> int:
	return int(round((get_near_player_surge_multiplier() - 1.0) * 100.0))


func order_supply_bundle(item_ids: Array[String], drop_origin: Vector3, near_player_airdrop: bool = false) -> Node3D:
	if item_ids.is_empty():
		return null
	if _bundle_cooldown_sec > 0.0:
		EventBus.radio_voice_line.emit("SYSTEM", "Supply Drop relay recharging (%.1fs)..." % _bundle_cooldown_sec, 2.5)
		return null
	if is_inside_tree() and has_node("/root/IslandBlackboard") and IslandBlackboard.is_radio_comms_jammed():
		EventBus.radio_voice_line.emit("COMMS JAMMED", "RADIO SUPPLY DROP BLOCKED! Bonobo troop is jamming local walkie-talkie frequencies — silence jammer first!", 4.5)
		return null

	var all := WeaponRegistry.build_all()
	var valid_ids: Array[String] = []
	var base_total: int = 0
	for raw_id: String in item_ids:
		var prof: WeaponProfile = all.get(raw_id, null)
		if prof != null:
			valid_ids.append(raw_id)
			base_total += prof.shop_cost
	if valid_ids.is_empty():
		return null

	var surge_mult: float = get_near_player_surge_multiplier() if near_player_airdrop else 1.0
	var surge_pct: int = get_near_player_surge_percent()
	var total_cost: int = int(ceil(float(base_total) * surge_mult)) if near_player_airdrop else base_total
	if not GameState.spend_credits(total_cost):
		return null

	var res := _resolve_airdrop_landing_pos(drop_origin, near_player_airdrop, total_cost)
	if not bool(res["ok"]):
		return null
	var landing_pos: Vector3 = res["pos"]

	_bundle_cooldown_sec = BUNDLE_ORDER_COOLDOWN_SEC
	var first_prof: WeaponProfile = all.get(valid_ids[0], null)
	var summary_id: String = valid_ids[0] if valid_ids.size() == 1 else "bundle_%d" % valid_ids.size()
	EventBus.supply_pod_ordered.emit(summary_id, total_cost)

	var pod := ParachuteSupplyPod.new()
	pod.item_id = valid_ids[0]
	pod.bundled_item_ids = valid_ids.duplicate()
	pod.ammo_in_mag = first_prof.magazine_size if first_prof != null else 0
	pod.is_near_player_drop = near_player_airdrop

	if is_inside_tree() and get_tree().current_scene is PelagusIslandBuilder:
		landing_pos.y = PelagusIslandBuilder.sample_height(landing_pos.x, landing_pos.z) + 0.05
		get_tree().current_scene.add_child(pod)
		pod.start_airdrop_at(landing_pos)
	elif is_inside_tree() and get_tree().current_scene != null:
		get_tree().current_scene.add_child(pod)
		pod.start_airdrop_at(landing_pos)
	else:
		add_child(pod)
		pod.target_ground_pos = landing_pos
		pod.position = landing_pos
		pod.is_landed = true

	IslandBlackboard.add_base_heat(SUPPLY_POD_HEAT_SPIKE * (1.25 if near_player_airdrop else 1.0))
	EventBus.radio_voice_line.emit(
		"VOICE",
		"Aethelgard Consolidated Supply Crate (%d items, $%d charged to Contract #409 Ledger) inbound%s! Watch for orange smoke — claim within 45s!" % [
			valid_ids.size(),
			total_cost,
			" near your field coordinates (+%d%% risk surge)" % surge_pct if near_player_airdrop else " over Forward Camp (+0%%)"
		],
		5.5
	)
	return pod


## Orders gear via Aethelgard Parachute Supply Drop Pod:
## - Blocked while Bonobos are jamming radio walkie-talkies (`Q3.6b`)!
## - Supports **Camp Drop (Base Price)** and **Near-Player Field Air-Drop (`+5%` Urgent Fee — Locked)**!
## - Spawns a descending `ParachuteSupplyPod` from `85m` altitude on Pelagus Island (with `45s` ape crate theft `Q6.2`),
##   falling back to `WorldItem` in standalone headless unit tests.
func order_supply_pod(item_id: String, drop_origin: Vector3, near_player_airdrop: bool = false) -> Node3D:
	if is_inside_tree() and has_node("/root/IslandBlackboard") and IslandBlackboard.is_radio_comms_jammed():
		EventBus.radio_voice_line.emit("COMMS JAMMED", "RADIO SUPPLY DROP BLOCKED! Bonobo troop is jamming local walkie-talkie frequencies — silence jammer first!", 4.5)
		return null

	var all := WeaponRegistry.build_all()
	var profile: WeaponProfile = all.get(item_id, null)
	if profile == null:
		return null

	var surge_mult_pod: float = get_near_player_surge_multiplier() if near_player_airdrop else 1.0
	var surge_pct_pod: int = get_near_player_surge_percent()
	var final_cost: int = int(ceil(float(profile.shop_cost) * surge_mult_pod)) if near_player_airdrop else profile.shop_cost
	if not GameState.spend_credits(final_cost):
		return null

	EventBus.supply_pod_ordered.emit(item_id, final_cost)
	var scatter := 4.5 if near_player_airdrop else 3.0
	var landing_pos := drop_origin + Vector3(randf_range(-scatter, scatter), 0.0, randf_range(-scatter, scatter))

	# O13: Field Air-Drops check open sky above drop point & snap to dry ground if near deep water!
	if near_player_airdrop and is_inside_tree() and get_world_3d() != null and get_tree().current_scene is PelagusIslandBuilder:
		# Nudge clear of active Forward Camp Tent eave so random scatter near camp doesn't false-positive as a cave roof
		if Vector2(landing_pos.x - global_position.x, landing_pos.z - global_position.z).length() < 3.4:
			var out_dir := Vector2(landing_pos.x - global_position.x, landing_pos.z - global_position.z)
			out_dir = out_dir.normalized() if out_dir.length_squared() > 0.01 else Vector2(1.0, 0.0)
			landing_pos.x = global_position.x + out_dir.x * 3.8
			landing_pos.z = global_position.z + out_dir.y * 3.8
		var sky_from := Vector3(landing_pos.x, PelagusIslandBuilder.sample_height(landing_pos.x, landing_pos.z) + 2.0, landing_pos.z)
		var sky_q := PhysicsRayQueryParameters3D.create(sky_from, sky_from + Vector3.UP * 36.0)
		sky_q.collision_mask = 1
		var sky_hit := get_world_3d().direct_space_state.intersect_ray(sky_q)
		if not sky_hit.is_empty():
			GameState.add_credits(final_cost)
			EventBus.radio_voice_line.emit("SYSTEM", "AIR-DROP BLOCKED: Overhead cave ceiling/rock roof obstructing canopy — step into open sky! Credits refunded.", 4.5)
			return null
		if PelagusIslandBuilder.get_water_depth_at(landing_pos.x, landing_pos.z) > 0.65:
			for r_try: float in [10.0, 20.0, 34.0]:
				var snapped := false
				for ai: int in range(8):
					var ang := (float(ai) / 8.0) * TAU
					var cand := Vector3(landing_pos.x + cos(ang) * r_try, 0.0, landing_pos.z + sin(ang) * r_try)
					if PelagusIslandBuilder.get_water_depth_at(cand.x, cand.z) <= 0.45 and Vector2(cand.x, cand.z).length() <= 1380.0:
						landing_pos = cand
						snapped = true
						break
				if snapped:
					break

	if is_inside_tree() and get_tree().current_scene is PelagusIslandBuilder:
		landing_pos.y = PelagusIslandBuilder.sample_height(landing_pos.x, landing_pos.z) + 0.05
		var pod := ParachuteSupplyPod.new()
		pod.item_id = item_id
		pod.ammo_in_mag = profile.magazine_size
		pod.is_near_player_drop = near_player_airdrop
		get_tree().current_scene.add_child(pod)
		pod.start_airdrop_at(landing_pos)
		IslandBlackboard.add_base_heat(SUPPLY_POD_HEAT_SPIKE * (1.25 if near_player_airdrop else 1.0))
		EventBus.radio_voice_line.emit(
			"VOICE",
			"Aethelgard Parachute Crate (%s) inbound%s — charged to Contract #409 Ledger! Claim within 45s before local apes pry it open!" % [
				profile.display_name,
				" near your field coordinates (+%d%% surge: $%d)" % [surge_pct_pod, final_cost] if near_player_airdrop else " over Forward Camp (+0%%: $%d)" % final_cost
			],
			5.5
		)
		return pod

	landing_pos.y += 1.2
	var dropped := WorldItem.new()
	dropped.item_id = item_id
	dropped.ammo_in_mag = profile.magazine_size
	if is_inside_tree() and get_tree().current_scene != null:
		get_tree().current_scene.add_child(dropped)
		dropped.global_position = landing_pos
	else:
		add_child(dropped)
		dropped.position = landing_pos

	IslandBlackboard.add_base_heat(SUPPLY_POD_HEAT_SPIKE)
	AudioDirector.play_cue("supply_pod_boom", landing_pos, 0.95)
	EventBus.supply_pod_landed.emit(landing_pos, item_id)
	return dropped


func collect_all_trail_cam_logs() -> Array[String]:
	var merged: Array[String] = []
	for s: CounterIntelSensor in sensors:
		if is_instance_valid(s) and s.sensor_type == "trail_camera":
			merged.append_array(s.trail_cam_log)
	return merged
