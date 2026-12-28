class_name PrimateAgent
extends CharacterBody3D

## Unified Primate AI Controller for all 10 canon Hominoidea species (Dev-Session 2 Master Overhaul).
## Implements:
## - Real 130° Forward Vision Cone + 3D LOS Raycast + Crouch/Brush Stealth + Rain-Muffled Hearing (`A4`)
## - Local 160m Territory Provocation (zero cross-island "Monkey Radio") + Two-Axis `Troop Paranoia` (`A3`, `Q4.1`, `Q5.2`)
## - 3-Role Combat Clump Chaos (`combatant` / `deserter_courier` / `chaos_runner` — `Q1.2`)
## - Natural Silent Raider Trail Encounters: lone scouts bolt to canopy; packs/Gorillas ambush player (`A2`)
## - Parabolic `<=18m` Canopy Leaps (`A7`), Day/Night Biological Roosting (`A8`), & Non-Swimming Bank-Stop (`Q5.4`)
## - Physical Trap Carrying & Projectile Throw (`A5`, `Q3.3b`), Multi-Second Visible Stolen-Gear Backfires (`A6`),
##   Physical Hit-Stagger (`C3`), Corpse Drag/Hide & +$25 Vector Sterilization Incineration (`Q4.2`),
##   Alpha Fury (`Q1.1`), Wounded Alpha Escape/Den Retreat (`Q2.2`), and ALL 10 Species Questionnaire Rules (`Q3.1–Q3.10`)!

enum AIState {
	PATROL_NATURAL,
	TERRITORIAL_WARNING,
	INVESTIGATE_SOUND,
	COMBAT_TACTICAL,
	APPROACHING_STEAL_ITEM,
	STEAL_AND_BACKFIRE,
	SILENT_RAID_CAMP,
	FLEE_AND_REPORT_WITNESS,
	DRAGGING_PLAYER,
	STUNNED,
	DEAD,
}

const SUPPORTED_TACTICS: Array[String] = [
	"APPROACH_FRONT_DOOR", "PIN_AND_FLANK", "STEAL_DROPPED_GEAR", "SMASH_FLOODLIGHTS",
	"CANOPY_BYPASS", "SILENT_CRYO_RAID", "STAB_THROUGH_CANVAS", "MUD_THERMAL_MASK",
	"CHARGE_AND_RAM", "CANOPY_ALARM_CALL", "SILENT_SHADOW_TRACK", "CANOPY_DECOY_PAIR",
	"MIMIC_AUDIO_LURE", "DISARM_AND_RELOCATE_TRAP", "DROP_TRAP_ON_CAMP", "AERIAL_OBJECT_DROP",
	"DROP_PROPANE_ON_ROOF", "HIGH_GROUND_BOULDER", "SWARM_COHESION", "COMMS_JAM_FLASHLIGHT",
	"SCAVENGE_ARMOR_RECOVERY", "SPLIT_PIN_AND_RAID", "CAVE_LEDGE_AMBUSH", "CRAFT_BLADE_SPEAR",
	"DETONATE_AMMO_CRATE", "SHIELD_WITH_SCRAP", "UPROOT_PERIMETER", "SILENT_THUNDER_APPROACH",
	"FOG_COALITION_FLANK", "BAIT_WITH_LOOT", "LEDGE_DROP_CRUSH",
]

const GRAVITY: float = 14.5
const STEAL_PICKUP_RANGE_M: float = 2.4
const VISION_HALF_ANGLE_COS: float = 0.4226 # cos(65 deg) -> 130-degree forward vision cone!

@export var species_id: String = "common_chimpanzee"
@export var is_alpha: bool = false
@export var is_raid_captain: bool = false
@export var is_passive_wounded: bool = false
@export var nest_position: Vector3 = Vector3.ZERO

var profile: SpeciesProfile = null
var hp: float = 100.0
var max_hp: float = 100.0
var state: AIState = AIState.PATROL_NATURAL
var active_tactic: String = "APPROACH_FRONT_DOOR"
var active_encounter_context: String = "ENCOUNTER_OPEN_FIELD"

# Dev-Session 2 Ecological, Chaos, Stealth & Species Fields
var chaos_role: String = "combatant" ## combatant | deserter_courier | chaos_runner (Q1.2)
var alerted_by_courier: bool = false
var is_mourning_carrier: bool = false
var mourning_drag_completed: bool = false
var dead_elapsed_sec: float = 0.0
var alpha_fury_stacks: int = 0 ## +8% Max HP & +6% Ferocity per stack up to 7 (Q1.1)
var mate_partner: PrimateAgent = null
var mate_grief_active: bool = false
var is_golden_buff_mate: bool = false
var is_strictly_arboreal: bool = false

var is_on_canopy: bool = false
var _canopy_climbing_trunk: bool = false
var _canopy_trunk_target: Vector3 = Vector3.ZERO
var _canopy_leap_start: Vector3 = Vector3.ZERO
var _canopy_leap_u: float = 1.0

var is_mud_masked: bool = false
var is_shielded_with_scrap: bool = false
var has_scavenged_armor: bool = false
var has_crafted_blade_spear: bool = false
var arm_crippled: bool = false
var leg_crippled: bool = false
var detection_meter: float = 0.0
var suspicion_belief: float = 0.0
var investigate_target: Vector3 = Vector3.ZERO
var search_memory_sec: float = 0.0
var scouted_tag_remaining_sec: float = 0.0
var scouted_occluded_sec: float = 0.0
var _alarm_windup_sec: float = 0.0
var _alarm_pending_player: Node3D = null
var _fence_leap_active: bool = false
var _fence_leap_start: Vector3 = Vector3.ZERO
var _fence_leap_end: Vector3 = Vector3.ZERO
var _fence_leap_u: float = 1.0
var _blood_track_cooldown: float = 0.0
var _stuck_timer: float = 0.0
var _last_progress_pos: Vector3 = Vector3.ZERO
var _sidestep_dir: float = 1.0
var berserk_remaining_sec: float = 0.0
var stun_remaining_sec: float = 0.0
var hit_stagger_remaining_sec: float = 0.0
var sample_extracted: bool = false
var corpse_inspected_by_troop: bool = false
var corpse_concealment: float = 0.0 ## 0.0 = exposed, 0.85 = fern hidden, 1.0 = deep water sunk (Q4.2)
var corpse_incinerated: bool = false
var last_killed_by_tactic: String = ""
var last_killed_in_context: String = "ENCOUNTER_OPEN_FIELD"

# Species-specific active trackers
var carried_stolen_item_id: String = ""
var carried_disarmed_trap_id: String = ""
var bluff_charge_testing: bool = false
var bluff_charge_hold_sec: float = 0.0
var _backfire_sequence_sec: float = 0.0
var _backfire_shot_timer: float = 0.0
var _backfire_outcome: Dictionary = {}
var _mist_retreat_timer: float = 0.0
var _den_retreat_active: bool = false
var _canvas_rip_warned: bool = false
var _sense_ray_cooldown: float = 0.0
var _cached_los_visible: bool = false
var _use_pincer_flank: bool = false

var _target_steal_item: WorldItem = null
var _dragged_player: Node3D = null
var ambush_merc_target: Node3D = null
var _pending_witness_outcome: Dictionary = {}
var _attack_cooldown: float = 0.0
var _special_cooldown: float = 0.0
var _interspecies_cooldown: float = 2.0
var _corpse_scan_cooldown: float = 0.0
var _player_cache_timer: float = 0.0
var _cached_player: Node3D = null
var _fence_vault_timer: float = 0.0
var _spoor_trail_timer: float = 0.0
var _coat_sync_timer: float = 0.0
var broken_hope_sanctuary: bool = false ## Act III Titan-Fall broken-hope passive survivor state!
var _patrol_target: Vector3 = Vector3.ZERO
var _canopy_path: PackedVector3Array = PackedVector3Array()
var _canopy_idx: int = 0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

var visual_anchor: Node3D = null
var proc_rig: ProceduralPrimateRig = null
var anim_adapter: AnimationAdapter = null
var debug_label: Label3D = null
var canopy_graph_ref: CanopyGraph = null
var camp_ref: ForwardCamp = null


func _ready() -> void:
	add_to_group("primates")
	collision_layer = 1
	collision_mask = 1
	_rng.randomize()
	if nest_position == Vector3.ZERO:
		nest_position = global_position
	_patrol_target = nest_position

	profile = IslandBlackboard.get_profile(species_id)
	if profile == null:
		profile = SpeciesRegistry.load_all_profiles().get("common_chimpanzee")

	var coop_hp_mult := SessionAuthority.get_enemy_hp_multiplier() if is_inside_tree() and has_node("/root/SessionAuthority") else 1.0
	var boss_mult := 1.65 if is_raid_captain else (1.55 if (is_alpha and species_id == "eastern_mountain_gorilla") else (1.45 if is_alpha else 1.0))
	max_hp = (profile.base_hp * 0.45) if is_passive_wounded else (profile.base_hp * boss_mult * coop_hp_mult)
	hp = max_hp
	if is_passive_wounded:
		add_to_group("passive_sanctuary_apes")
	if species_id == "sumatran_orangutan" and not is_passive_wounded:
		is_strictly_arboreal = true
		is_on_canopy = (canopy_graph_ref != null and canopy_graph_ref.has_support_near(global_position, 2.8))

	# Locked Q3.5b: Tapanuli coats in wet mud ONLY at +1/+2 Learned Awareness (or after seeing Thermal/Flares)!
	if profile.thermal_mud_mask_capable and IslandBlackboard.get_awareness_tier(species_id) >= 1 and not is_passive_wounded:
		is_mud_masked = true

	# Locked Q3.7a: Common Chimps mostly rush (~70%) with random (~30%) Wolf-Pack Pincer Flanks!
	_use_pincer_flank = (_rng.randf() < 0.32)

	_setup_greybox_visual_and_adapter()


func _setup_greybox_visual_and_adapter() -> void:
	visual_anchor = get_node_or_null("VisualAnchor")
	if visual_anchor == null:
		visual_anchor = Node3D.new()
		visual_anchor.name = "VisualAnchor"
		add_child(visual_anchor)

		proc_rig = ProceduralPrimateRig.new()
		proc_rig.name = "ProceduralPrimateRig"
		visual_anchor.add_child(proc_rig)
		proc_rig.build_for_species(profile, species_id, is_alpha, is_raid_captain, is_passive_wounded)
		if is_golden_buff_mate:
			proc_rig.apply_golden_buff_coat()
		proc_rig.attach_anatomical_hurtboxes(self, profile)
	else:
		proc_rig = visual_anchor.get_node_or_null("ProceduralPrimateRig") as ProceduralPrimateRig
		if proc_rig != null and proc_rig.hurtboxes.is_empty():
			proc_rig.attach_anatomical_hurtboxes(self, profile)

	if get_node_or_null("CollisionShape3D") == null:
		var coll := CollisionShape3D.new()
		var shape := CapsuleShape3D.new()
		var rig_scale_y: float = proc_rig.scale.y if proc_rig != null else 1.0
		shape.radius = profile.greybox_scale.x * 0.45 * rig_scale_y
		shape.height = profile.greybox_scale.y * 1.18 * rig_scale_y
		coll.shape = shape
		coll.position = Vector3(0.0, shape.height * 0.48, -0.14 * shape.height)
		add_child(coll)

	anim_adapter = AnimationAdapter.new()
	add_child(anim_adapter)
	anim_adapter.bind_visual_anchor(visual_anchor)

	debug_label = Label3D.new()
	debug_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	debug_label.position = Vector3(0.0, profile.greybox_scale.y + 0.55, 0.0)
	debug_label.font_size = 24
	debug_label.visible = false
	add_child(debug_label)


func set_debug_label_visible(show_debug: bool) -> void:
	if debug_label != null:
		debug_label.visible = show_debug


## Locked Q1.1: Alpha Fury stacks (+8% Max HP & +6% Ferocity/Speed, up to 7 stacks) when player farms regulars!
func add_alpha_fury_stack() -> void:
	if not is_alpha or state == AIState.DEAD or alpha_fury_stacks >= 7:
		return
	alpha_fury_stacks += 1
	var hp_gain := profile.base_hp * 0.08
	max_hp += hp_gain
	hp += hp_gain
	if alpha_fury_stacks == 3 and is_inside_tree() and has_node("/root/EventBus"):
		get_node("/root/EventBus").radio_voice_line.emit(
			"VOICE",
			"Careful, 409—slaughtering the troop while ignoring the %s Alpha is driving the Alpha into a territorial fury!" % profile.display_name,
			5.5
		)
	elif alpha_fury_stacks >= 5 and state == AIState.PATROL_NATURAL:
		var p := _find_player()
		if p != null:
			IslandBlackboard.provoke_species(species_id, global_position)
			enter_combat(p)


func get_ferocity_multiplier() -> float:
	return 1.0 + float(alpha_fury_stacks) * 0.06


func apply_hit_stagger(impulse_vec: Vector3, duration_sec: float = 0.22) -> void:
	if state == AIState.DEAD:
		return
	hit_stagger_remaining_sec = maxf(hit_stagger_remaining_sec, duration_sec)
	velocity.x = impulse_vec.x
	velocity.z = impulse_vec.z
	if visual_anchor != null:
		visual_anchor.rotation.x = deg_to_rad(-14.0)


func _physics_process(delta: float) -> void:
	if state == AIState.DEAD:
		# Locked Q3.4a + RV-01/RV-02: Killed apes plummet onto supporting platforms/decks OR terrain for [X] extraction!
		if is_inside_tree() and get_tree().current_scene is PelagusIslandBuilder:
			var floor_y := PelagusIslandBuilder.sample_height(global_position.x, global_position.z)
			if get_world_3d() != null and get_world_3d().direct_space_state != null:
				var rq := PhysicsRayQueryParameters3D.create(global_position + Vector3(0.0, 0.6, 0.0), global_position + Vector3(0.0, -24.0, 0.0), 1)
				rq.exclude = [get_rid()]
				var hit := get_world_3d().direct_space_state.intersect_ray(rq)
				if not hit.is_empty() and hit.get("collider") != null:
					var cname := str((hit["collider"] as Node).name)
					if cname in ["PelagusTerrain", "MarshRuinedRadioTower", "HighlandRopeBridge", "LimestoneCaveTunnel", "HeartlandSanctuaryCave", "CoastalSurveyShack"]:
						floor_y = (hit["position"] as Vector3).y
			if global_position.y > floor_y + 0.32:
				global_position.y = maxf(floor_y + 0.12, global_position.y - 16.0 * delta)
		_update_debug_text()
		return

	_attack_cooldown = maxf(0.0, _attack_cooldown - delta)
	_special_cooldown = maxf(0.0, _special_cooldown - delta)
	_sense_ray_cooldown = maxf(0.0, _sense_ray_cooldown - delta)
	_interspecies_cooldown = maxf(0.0, _interspecies_cooldown - delta)
	_corpse_scan_cooldown = maxf(0.0, _corpse_scan_cooldown - delta)
	_player_cache_timer = maxf(0.0, _player_cache_timer - delta)
	_blood_track_cooldown = maxf(0.0, _blood_track_cooldown - delta)
	if berserk_remaining_sec > 0.0:
		berserk_remaining_sec = maxf(0.0, berserk_remaining_sec - delta)
	if _mist_retreat_timer > 0.0:
		_mist_retreat_timer = maxf(0.0, _mist_retreat_timer - delta)

	# DS3-Q15-A: Grounded [B] Binocular chevron fades out after 6s occluded or 28s max
	if scouted_tag_remaining_sec > 0.0:
		scouted_tag_remaining_sec = maxf(0.0, scouted_tag_remaining_sec - delta)
		if not _cached_los_visible and not is_on_canopy:
			scouted_occluded_sec += delta
			if scouted_occluded_sec >= 6.0:
				scouted_tag_remaining_sec = 0.0
		else:
			scouted_occluded_sec = 0.0

	# DS3-Q4-A: 1.8s Siamang/Alarm Wind-up before rallying reinforcements (sniping/interrupting cancels call!)
	if _alarm_windup_sec > 0.0:
		_alarm_windup_sec -= delta
		if _alarm_windup_sec <= 0.0:
			var rally_p := _alarm_pending_player if is_instance_valid(_alarm_pending_player) else _find_player()
			if rally_p != null:
				_rally_nearby_primates(rally_p, 75.0)
			_alarm_pending_player = null

	# O7: Smooth parabolic fence vault instead of 1-frame teleportation
	if _fence_leap_active:
		_fence_leap_u = minf(1.0, _fence_leap_u + delta * 2.2)
		var base_leap := _fence_leap_start.lerp(_fence_leap_end, _fence_leap_u)
		base_leap.y += sin(_fence_leap_u * PI) * 2.1
		global_position = base_leap
		if _fence_leap_u >= 1.0:
			_fence_leap_active = false
		_update_debug_text()
		return

	# Sync held 3D props on ProceduralPrimateRig
	if proc_rig != null:
		if proc_rig.held_scrap_shield != null:
			proc_rig.held_scrap_shield.visible = is_shielded_with_scrap
		if proc_rig.held_stolen_weapon != null:
			proc_rig.held_stolen_weapon.visible = (state == AIState.STEAL_AND_BACKFIRE and not carried_stolen_item_id.is_empty())
		if proc_rig.held_disarmed_trap != null:
			proc_rig.held_disarmed_trap.visible = not carried_disarmed_trap_id.is_empty()

	# Physical Far Cry 3/4 bullet hit-stagger (`C3`)
	if hit_stagger_remaining_sec > 0.0:
		hit_stagger_remaining_sec -= delta
		velocity.x = move_toward(velocity.x, 0.0, 22.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 22.0 * delta)
		if visual_anchor != null:
			visual_anchor.rotation.x = lerpf(visual_anchor.rotation.x, 0.0, clampf(delta * 14.0, 0.0, 1.0))
		move_and_slide()
		_enforce_terrain_floor()
		_update_debug_text()
		return
	elif visual_anchor != null and absf(visual_anchor.rotation.x) > 0.01:
		visual_anchor.rotation.x = lerpf(visual_anchor.rotation.x, 0.0, clampf(delta * 10.0, 0.0, 1.0))

	if state == AIState.STUNNED:
		stun_remaining_sec -= delta
		if stun_remaining_sec <= 0.0:
			state = AIState.COMBAT_TACTICAL
		_update_debug_text()
		return

	if not is_on_canopy and not is_on_floor():
		velocity.y -= GRAVITY * delta

	if ambush_merc_target != null:
		_tick_ambush_merc(delta)
		move_and_slide()
		_handle_slide_collisions(delta)
		_update_debug_text()
		return

	if is_passive_wounded:
		_tick_passive_wounded(delta, _find_player())
		move_and_slide()
		_update_debug_text()
		return

	var player := _find_player()

	# Siamang bereaved mate grief shadowing (`Q3.1b`)
	if mate_grief_active and species_id == "siamang" and player != null:
		_tick_siamang_bereaved_shadow(delta, player)
		move_and_slide()
		_enforce_terrain_floor()
		if velocity.x * velocity.x + velocity.z * velocity.z > 0.25 and visual_anchor != null:
			var grief_yaw := atan2(-velocity.x, -velocity.z)
			visual_anchor.rotation.y = lerp_angle(visual_anchor.rotation.y, grief_yaw, clampf(delta * 10.0, 0.0, 1.0))
		_update_debug_text()
		return

	match state:
		AIState.PATROL_NATURAL:
			_tick_patrol(delta, player)
		AIState.TERRITORIAL_WARNING:
			_tick_territorial_warning(delta, player)
		AIState.INVESTIGATE_SOUND:
			_tick_investigate_sound(delta, player)
		AIState.COMBAT_TACTICAL:
			_tick_combat(delta, player)
		AIState.APPROACHING_STEAL_ITEM:
			_tick_approach_steal_item(delta)
		AIState.STEAL_AND_BACKFIRE:
			_tick_steal_and_backfire(delta, player)
		AIState.SILENT_RAID_CAMP:
			_tick_silent_raid(delta, player)
		AIState.FLEE_AND_REPORT_WITNESS:
			_tick_flee_and_report(delta)
		AIState.DRAGGING_PLAYER:
			_tick_dragging_player(delta)

	move_and_slide()
	_handle_slide_collisions(delta)
	_enforce_terrain_floor()
	_step_coat_shader_and_spoor(delta, player)
	if velocity.x * velocity.x + velocity.z * velocity.z > 0.25 and visual_anchor != null:
		var target_yaw := atan2(-velocity.x, -velocity.z)
		visual_anchor.rotation.y = lerp_angle(visual_anchor.rotation.y, target_yaw, clampf(delta * 10.0, 0.0, 1.0))
	_update_debug_text()


func _enforce_terrain_floor() -> void:
	if not is_inside_tree():
		return
	var scene := get_tree().current_scene
	if scene is PelagusIslandBuilder:
		var ground_y := PelagusIslandBuilder.sample_height(global_position.x, global_position.z)
		if is_on_canopy and state != AIState.DEAD:
			var active_leap := (not _canopy_path.is_empty() and _canopy_idx < _canopy_path.size() and not _canopy_climbing_trunk)
			var supported_node := (canopy_graph_ref != null and canopy_graph_ref.has_support_near(global_position, 2.8))
			if not supported_node and not active_leap:
				is_on_canopy = false
		# Locked Q3.4a: Living Sumatran Orangutan stays 10m-16m up ONLY while supported by CanopyGraph!
		if is_strictly_arboreal and is_on_canopy and state != AIState.DEAD:
			var min_canopy_y := ground_y + 10.5
			if global_position.y < min_canopy_y:
				global_position.y = lerpf(global_position.y, min_canopy_y + 1.5, 0.25)
			velocity.y = 0.0
			return
		if is_on_canopy:
			if global_position.y < ground_y:
				global_position.y = ground_y
				if velocity.y < 0.0:
					velocity.y = 0.0
			return
		# Solid-vs-Soft Jolt Physics Contract: Raycast from above max(ape.y, sample_y) onto actual trimesh/landmark triangle plane
		# so 10m concave slope chords never sink apes AND underground edge cases snap cleanly back onto surface!
		var sample_y := ground_y
		if get_world_3d() != null and get_world_3d().direct_space_state != null:
			var ray_top_y := maxf(global_position.y, sample_y) + 2.2
			var ray_bot_y := minf(global_position.y, sample_y) - 2.5
			var rq := PhysicsRayQueryParameters3D.create(
				Vector3(global_position.x, ray_top_y, global_position.z),
				Vector3(global_position.x, ray_bot_y, global_position.z),
				1
			)
			rq.exclude = [get_rid()]
			var hit := get_world_3d().direct_space_state.intersect_ray(rq)
			if not hit.is_empty() and hit["collider"] is StaticBody3D and (hit["normal"] as Vector3).y > 0.38:
				ground_y = maxf(sample_y, (hit["position"] as Vector3).y)
		if global_position.y < ground_y:
			global_position.y = ground_y
			if velocity.y < 0.0:
				velocity.y = 0.0
		elif velocity.y <= 0.1 and (global_position.y - ground_y) < 0.44:
			global_position.y = move_toward(global_position.y, ground_y, 0.26)


func _step_coat_shader_and_spoor(delta: float, player: Node3D) -> void:
	if DisplayServer.get_name().to_lower().contains("headless") or not is_inside_tree():
		return
	var scene := get_tree().current_scene
	var dist_p := global_position.distance_to(player.global_position) if player != null else 999.0

	# 1) Update Stylized Primate Coat Shader (zone-tinted Fresnel rim + light-gated tapetum eye-glint + Thermal mud stealth!)
	_coat_sync_timer -= delta
	if _coat_sync_timer <= 0.0 and proc_rig != null and dist_p <= 90.0:
		_coat_sync_timer = 0.16
		var wetness := 0.20
		var thermal_on := false
		var day_f := GameState.get_daylight_factor()
		if scene is PelagusIslandBuilder:
			var pib := scene as PelagusIslandBuilder
			if pib.weather_controller != null:
				wetness = maxf(0.16, pib.weather_controller.rain_intensity)
			if pib.thermal_optics != null:
				thermal_on = pib.thermal_optics.is_thermal_enabled
		var cone_illum := 0.0
		if player is PlayerController and (player as PlayerController).flashlight_on and dist_p <= 28.0:
			var pc := player as PlayerController
			var cam := get_viewport().get_camera_3d() if get_viewport() != null else null
			var beam_fwd := (-cam.global_transform.basis.z) if cam != null else (-pc.global_transform.basis.z)
			var to_ape := (global_position + Vector3(0.0, 0.9, 0.0) - pc.global_position)
			if to_ape.length_squared() > 0.05:
				var align := beam_fwd.normalized().dot(to_ape.normalized())
				if align > 0.86:
					cone_illum = maxf(cone_illum, smoothstep(0.86, 0.96, align) * (1.0 - clampf(dist_p / 28.0, 0.0, 1.0)))
		if camp_ref != null and camp_ref.floodlights_intact and camp_ref.generator != null and camp_ref.generator.is_running:
			var d_camp := global_position.distance_to(camp_ref.global_position)
			if d_camp <= 21.0:
				cone_illum = maxf(cone_illum, (1.0 - d_camp / 21.0) * 0.78)
		for wi: Node in get_tree().get_nodes_in_group("world_items"):
			if wi is WorldItem and (wi as WorldItem).item_id in ["road_flare", "flare_gun"] and (wi as WorldItem).is_live_thrown:
				var df := global_position.distance_to((wi as Node3D).global_position)
				if df <= 13.0:
					cone_illum = maxf(cone_illum, 1.0 - df / 13.0)
		var biome := PelagusIslandBuilder.get_biome_at_position(global_position) if scene is PelagusIslandBuilder else 1
		var rim_col := Color(0.91, 0.66, 0.34) if (biome in [1, 5] and day_f > 0.25) else Color(0.46, 0.64, 0.68)
		var rim_str := lerpf(0.06, 0.24, day_f) + cone_illum * 0.22
		proc_rig.update_coat_environment(wetness, thermal_on, is_mud_masked, cone_illum, rim_col, rim_str)

	# 2) Immersion #5: Heavy-ape pressed mud knuckle-prints & wounded glistening blood flecks on trails!
	_spoor_trail_timer -= delta
	var horiz_spd := Vector2(velocity.x, velocity.z).length()
	if _spoor_trail_timer <= 0.0 and not is_on_canopy and horiz_spd > 1.25 and dist_p <= 54.0 and scene != null:
		var is_wounded := (hp < max_hp * 0.72)
		var is_heavy := (profile != null and profile.taxonomic_group in ["Gorilla", "Orangutan"])
		var wet_ground := (scene is PelagusIslandBuilder and ((scene as PelagusIslandBuilder).weather_controller != null and (scene as PelagusIslandBuilder).weather_controller.rain_intensity > 0.32 or PelagusIslandBuilder.get_water_depth_at(global_position.x, global_position.z) > 0.02))
		if is_wounded or is_heavy or wet_ground:
			_spoor_trail_timer = 1.45 if is_wounded else 1.95
			var spoor := MeshInstance3D.new()
			var scyl := CylinderMesh.new()
			var r_spoor := 0.13 if is_wounded else (0.19 if is_heavy else 0.14)
			scyl.top_radius = r_spoor
			scyl.bottom_radius = r_spoor * 1.06
			scyl.height = 0.022
			scyl.radial_segments = 8
			var smat := StandardMaterial3D.new()
			smat.albedo_color = Color(0.46, 0.05, 0.04, 0.88) if is_wounded else Color(0.08, 0.07, 0.06, 0.74)
			smat.roughness = 0.16
			smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			scyl.material = smat
			spoor.mesh = scyl
			spoor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			scene.add_child(spoor)
			spoor.global_position = Vector3(global_position.x + _rng.randf_range(-0.18, 0.18), global_position.y + 0.02, global_position.z + _rng.randf_range(-0.18, 0.18))
			var tw := spoor.create_tween()
			tw.tween_interval(32.0)
			tw.tween_property(smat, "albedo_color:a", 0.0, 4.0)
			tw.tween_callback(spoor.queue_free)


## Real 130° Vision Cone + 3D LOS Raycast + Crouch/Brush Stealth + Acoustic Hearing (`Fixes Flaw A4`!)
func _can_detect_player(player: Node3D, base_sight_range: float = 22.0) -> bool:
	if player == null:
		return false
	var to_p := player.global_position - global_position
	var dist := to_p.length()
	if dist < 1.35:
		return true

	# 1) Acoustic Hearing Radius (respects crouch stealth & rain muffle!)
	if player.has_method("get_footstep_noise_radius"):
		var hear_r: float = float(player.get_footstep_noise_radius())
		if dist <= hear_r:
			return true

	# 2) Forward 130° Vision Cone scaled by player stealth, continuous twilight & Moon Phase (P7/Q7-A)
	var vis_mult: float = float(player.get_stealth_visibility_multiplier()) if player.has_method("get_stealth_visibility_multiplier") else 1.0
	var flashlight_on := (player is PlayerController and (player as PlayerController).flashlight_on)
	var twilight := GameState.get_twilight_factor()
	var darkness := GameState.get_darkness_factor()
	if species_id != "western_chimpanzee" and not flashlight_on:
		vis_mult *= (1.0 - 0.30 * twilight) * lerpf(1.0, 0.48, darkness)
		if darkness > 0.55 and GameState.get_moon_phase_id() == GameState.MOON_PHASE_NEW:
			vis_mult *= 0.68
	elif species_id == "western_chimpanzee" and darkness > 0.45 and GameState.get_moon_phase_id() == GameState.MOON_PHASE_FULL:
		vis_mult *= 1.25
	var paranoia_boost := 1.0 + IslandBlackboard.get_paranoia_at(global_position) * 0.35
	var effective_range := base_sight_range * vis_mult * paranoia_boost
	if dist > effective_range:
		return false

	var yaw: float = visual_anchor.global_rotation.y if visual_anchor != null else global_rotation.y
	var fwd := Vector3(-sin(yaw), 0.0, -cos(yaw)).normalized()
	var flat_to_p := Vector3(to_p.x, 0.0, to_p.z)
	if flat_to_p.length_squared() > 0.01 and fwd.dot(flat_to_p.normalized()) < VISION_HALF_ANGLE_COS:
		return false

	# 3) Staggered 3D LOS Raycast (blocks X-ray vision through boulders, cave walls & tents!)
	if _sense_ray_cooldown <= 0.0 and is_inside_tree() and get_world_3d() != null:
		_sense_ray_cooldown = 0.18
		var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0.0, 1.0, 0.0), player.global_position + Vector3(0.0, 1.1, 0.0))
		q.exclude = [get_rid()]
		q.collision_mask = 1
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		_cached_los_visible = hit.is_empty() or hit["collider"] == player
	elif not is_inside_tree() or get_world_3d() == null:
		_cached_los_visible = true
	return _cached_los_visible


## Distraction Pebble Response (`Q5.1D`) & Acoustic Investigation (`P1`/`DS3-Q1-A`).
func on_distraction_pebble_heard(pebble_pos: Vector3) -> void:
	hear_suspicious_sound(pebble_pos, 18.0, false)


func hear_suspicious_sound(sound_pos: Vector3, _loudness: float, urgent: bool = false) -> void:
	if state == AIState.DEAD or is_passive_wounded:
		return
	investigate_target = sound_pos
	_patrol_target = sound_pos
	search_memory_sec = 120.0
	detection_meter = maxf(detection_meter, 0.68 if urgent else 0.36)
	suspicion_belief = clampf(maxf(suspicion_belief, detection_meter), 0.0, 1.0)
	if visual_anchor != null:
		var to_s := sound_pos - global_position
		if to_s.length_squared() > 0.05:
			visual_anchor.rotation.y = atan2(-to_s.x, -to_s.z)
	if state in [AIState.PATROL_NATURAL, AIState.TERRITORIAL_WARNING]:
		state = AIState.INVESTIGATE_SOUND


func get_detection_level() -> float:
	if state == AIState.DEAD or is_passive_wounded:
		return 0.0
	if state == AIState.COMBAT_TACTICAL or state == AIState.SILENT_RAID_CAMP:
		return 1.0
	return clampf(detection_meter, 0.0, 1.0)


func get_observable_behavior_note() -> String:
	if is_mud_masked:
		return "Thermal-dampening wet mud coat applied over torso; breaks glowing signatures."
	if is_shielded_with_scrap:
		return "Carries corrugated scrap-metal buckler on forelimb; flank shots or buckshot strip guard."
	if bluff_charge_testing or species_id == "western_lowland_gorilla":
		return "Runs mock territorial bluff charges halting ~3m away; standing firm calms escalation."
	if is_strictly_arboreal:
		return "Strictly canopy-bound 10-16m overhead; rains hornet nests & branches, plummets if shot."
	if species_id == "western_chimpanzee":
		return "Roosts deep inside Limestone Caves by day and hunts nocturnally with tipped spears."
	if species_id == "siamang":
		return "Swells throat sac for a ~1.8s alarm hoot that rallies nearby troops if not interrupted."
	if species_id == "bonobo":
		return "Non-aggressive matriarchal troop until provoked; jams supply radios in defense."
	return "Forages calmly when unprovoked; investigates distant cracks before committing to chase."


func _tick_investigate_sound(delta: float, player: Node3D) -> void:
	search_memory_sec -= delta
	if _corpse_scan_cooldown <= 0.0:
		_corpse_scan_cooldown = 0.75
		_check_dead_troop_corpses(IslandBlackboard.get_paranoia_at(global_position))

	if player != null and _can_detect_player(player, 22.0):
		var d_p := global_position.distance_to(player.global_position)
		var fill_rate := 3.8 if d_p < 4.0 else lerpf(1.4, 0.6, clampf(d_p / 22.0, 0.0, 1.0))
		detection_meter = minf(1.0, detection_meter + fill_rate * delta)
		if detection_meter >= 0.92 or d_p < 4.0:
			if _is_locally_provoked():
				enter_combat(player)
			else:
				state = AIState.TERRITORIAL_WARNING
			return
	else:
		detection_meter = maxf(0.18, detection_meter - 0.14 * delta)

	if search_memory_sec <= 0.0:
		detection_meter = 0.0
		state = AIState.PATROL_NATURAL
		_patrol_target = nest_position
		return

	if global_position.distance_to(investigate_target) > 3.2:
		anim_adapter.play_action("move_ground")
		_move_toward_point(investigate_target, profile.move_speed * 0.68, delta, is_strictly_arboreal and is_on_canopy)
	else:
		anim_adapter.play_action("idle_forage")
		velocity.x = move_toward(velocity.x, 0.0, 8.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 8.0 * delta)
		if visual_anchor != null:
			visual_anchor.rotation.y += delta * 1.15


func _tick_passive_wounded(delta: float, player: Node3D) -> void:
	if broken_hope_sanctuary and proc_rig != null:
		proc_rig.broken_hope_mode = true
	anim_adapter.play_action("idle_forage")
	if _special_cooldown <= 0.0:
		_special_cooldown = _rng.randf_range(6.5, 11.5)
		if player != null and global_position.distance_to(player.global_position) <= 45.0:
			AudioDirector.play_cue("wounded_ape_whimper", global_position, 0.35, "PrimateBus")
	var flee_trigger_r := 13.5 if broken_hope_sanctuary else 9.0
	if player != null and global_position.distance_to(player.global_position) < flee_trigger_r:
		var away := global_position - player.global_position
		away.y = 0.0
		if away.length_squared() > 0.01:
			var flee_pt := global_position + away.normalized() * (4.2 if broken_hope_sanctuary else 3.0)
			if flee_pt.distance_to(nest_position) <= 11.0:
				_move_toward_point(flee_pt, profile.move_speed * (0.38 if broken_hope_sanctuary else 0.32), delta)
				return
	velocity.x = move_toward(velocity.x, 0.0, 8.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 8.0 * delta)


func _tick_siamang_bereaved_shadow(delta: float, player: Node3D) -> void:
	# Locked Q3.1b + RV-29: Surviving Siamang mate shadows player from real CanopyGraph trees (25-55m)
	# or follows along ground treeline (22-38m) when no trees exist (never hovering in empty sky!).
	var target_node_pos := Vector3.ZERO
	var has_tree_target := false
	if canopy_graph_ref != null:
		var probe_dir := Vector3(global_position.x - player.global_position.x, 0.0, global_position.z - player.global_position.z)
		if probe_dir.length_squared() < 0.01:
			probe_dir = Vector3(0.7, 0.0, -0.7)
		probe_dir = probe_dir.normalized()
		var desired_pt := player.global_position + probe_dir * 38.0
		var near_hit := canopy_graph_ref.find_nearest_point_within(desired_pt, 17.0)
		if near_hit.is_empty():
			var fallback_hit := canopy_graph_ref.find_nearest_point_within(player.global_position, 55.0)
			if not fallback_hit.is_empty():
				var fb_pos: Vector3 = fallback_hit["pos"]
				var fb_d := Vector2(fb_pos.x - player.global_position.x, fb_pos.z - player.global_position.z).length()
				if fb_d >= 20.0:
					near_hit = fallback_hit
		if not near_hit.is_empty():
			target_node_pos = near_hit["pos"]
			has_tree_target = true

	if has_tree_target:
		var d_node := Vector2(global_position.x - target_node_pos.x, global_position.z - target_node_pos.z).length()
		if d_node <= 2.6 and canopy_graph_ref.has_support_near(global_position, 2.8) and global_position.y >= target_node_pos.y - 2.0:
			is_on_canopy = true
			velocity.x = move_toward(velocity.x, 0.0, 8.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 8.0 * delta)
			velocity.y = 0.0
			anim_adapter.play_action("idle_forage")
		else:
			if _canopy_path.is_empty() or _canopy_idx >= _canopy_path.size() or _canopy_path[_canopy_path.size() - 1].distance_to(target_node_pos) > 4.0:
				_begin_canopy_route(target_node_pos)
			if (is_on_canopy or _canopy_climbing_trunk) and not _canopy_path.is_empty() and _canopy_idx < _canopy_path.size():
				_tick_canopy_movement(delta, player)
			else:
				is_on_canopy = false
				_move_toward_point(target_node_pos, profile.sprint_speed * 0.85, delta, false)
				anim_adapter.play_action("move_ground")
	else:
		is_on_canopy = false
		_canopy_path = PackedVector3Array()
		_canopy_climbing_trunk = false
		var away := Vector3(global_position.x - player.global_position.x, 0.0, global_position.z - player.global_position.z)
		if away.length_squared() < 0.01:
			away = Vector3(0.7, 0.0, -0.7)
		var d_xz := away.length()
		if d_xz < 22.0 or d_xz > 38.0:
			var treeline_pt := player.global_position + away.normalized() * 28.0
			_move_toward_point(treeline_pt, profile.sprint_speed * 0.85, delta, false)
			anim_adapter.play_action("move_ground")
		else:
			velocity.x = move_toward(velocity.x, 0.0, 8.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 8.0 * delta)
			anim_adapter.play_action("idle_forage")

	if _special_cooldown <= 0.0:
		_special_cooldown = 11.0
		AudioDirector.play_cue("siamang_grief_wail", global_position, 0.92, "Master") # Pierces slightly past helmet filter!
		AudioDirector.play_cue("siamang_boom", global_position, 0.95, "PrimateBus")
		_rally_nearby_primates(player, 95.0)


func _tick_ambush_merc(delta: float) -> void:
	if not is_instance_valid(ambush_merc_target) or bool(ambush_merc_target.get("is_dead")):
		ambush_merc_target = null
		for m: Node in get_tree().get_nodes_in_group("sanitation_squad"):
			if m is Node3D and not bool(m.get("is_dead")):
				ambush_merc_target = m as Node3D
				break
	if ambush_merc_target == null:
		state = AIState.PATROL_NATURAL
		velocity.x = 0.0
		velocity.z = 0.0
		return

	var dist := global_position.distance_to(ambush_merc_target.global_position)
	if dist > 2.6:
		_move_toward_point(ambush_merc_target.global_position, profile.sprint_speed, delta)
	else:
		velocity.x = 0.0
		velocity.z = 0.0
		if _attack_cooldown <= 0.0:
			_attack_cooldown = 0.95
			anim_adapter.play_action("ram_charge" if profile.taxonomic_group == "Gorilla" else "sprint_chase")
			if ambush_merc_target.has_method("receive_damage"):
				ambush_merc_target.receive_damage(profile.melee_damage * 1.1, 0.65, "ape_ambush", global_position)


func _handle_slide_collisions(delta: float) -> void:
	for i: int in range(get_slide_collision_count()):
		var col := get_slide_collision(i)
		var collider := col.get_collider()
		if collider is PerimeterDefense:
			_handle_fence_obstacle(collider as PerimeterDefense, delta)
			return
		elif collider is StaticBody3D and not is_on_canopy and collider.name != "PelagusTerrain" and collider.name != "GreyboxTerrain":
			var normal := col.get_normal()
			if absf(normal.y) < 0.45:
				var tangent := Vector3(-normal.z, 0.0, normal.x).normalized()
				velocity.x += tangent.x * profile.move_speed * 0.55
				velocity.z += tangent.z * profile.move_speed * 0.55


func _handle_fence_obstacle(fence: PerimeterDefense, delta: float) -> void:
	if fence.is_breached:
		return
	if profile.taxonomic_group == "Gorilla":
		if _attack_cooldown <= 0.0:
			_attack_cooldown = 0.85
			anim_adapter.play_action("ram_charge")
			fence.receive_breach_damage(65.0, true)
			AudioDirector.play_cue("gorilla_charge", global_position, 0.85, "PrimateBus")
		return

	if profile.taxonomic_group == "Lesser Ape":
		var leap_dir := (camp_ref.global_position - global_position) if camp_ref != null else Vector3.FORWARD
		leap_dir.y = 0.0
		if leap_dir.length_squared() > 0.01 and not _fence_leap_active:
			var candidate_end := global_position + leap_dir.normalized() * 2.2
			if _is_vault_landing_clear(candidate_end, fence):
				_fence_leap_active = true
				_fence_leap_start = global_position
				_fence_leap_end = candidate_end
				_fence_leap_u = 0.0
		return

	_fence_vault_timer += delta
	if _fence_vault_timer >= 0.6 and not _fence_leap_active:
		_fence_vault_timer = 0.0
		fence.receive_breach_damage(28.0, false)
		var across_dir := (fence.global_position - global_position)
		across_dir.y = 0.0
		if across_dir.length_squared() < 0.01:
			across_dir = Vector3.BACK
		var candidate_end2 := global_position + across_dir.normalized() * 2.2
		if _is_vault_landing_clear(candidate_end2, fence):
			_fence_leap_active = true
			_fence_leap_start = global_position
			_fence_leap_end = candidate_end2
			_fence_leap_u = 0.0
			anim_adapter.play_action("climb_canopy")


func _is_vault_landing_clear(target_end: Vector3, fence: PerimeterDefense) -> bool:
	if not is_inside_tree() or get_world_3d() == null or get_world_3d().direct_space_state == null:
		return true
	var rq := PhysicsRayQueryParameters3D.create(
		global_position + Vector3(0.0, 1.0, 0.0),
		target_end + Vector3(0.0, 1.0, 0.0),
		1
	)
	var excl: Array[RID] = [get_rid()]
	if fence != null:
		excl.append(fence.get_rid())
	rq.exclude = excl
	var hit := get_world_3d().direct_space_state.intersect_ray(rq)
	return hit.is_empty() or not (hit["collider"] is StaticBody3D)


func _tick_patrol(delta: float, player: Node3D) -> void:
	var local_paranoia := IslandBlackboard.get_paranoia_at(global_position)
	if _corpse_scan_cooldown <= 0.0:
		_corpse_scan_cooldown = 0.75
		_check_dead_troop_corpses(local_paranoia)

	# Cross-Biome Inter-Species Ecology (`Q1.4`)!
	if _interspecies_cooldown <= 0.0:
		_interspecies_cooldown = _rng.randf_range(3.5, 6.0)
		_tick_interspecies_interactions()

	# Check Machete Jungle Clearing Disturbance (`Q5.2` -> spikes Paranoia & triggers violent ambush!)
	if player != null and is_inside_tree() and get_tree().current_scene is PelagusIslandBuilder:
		var fs := (get_tree().current_scene as PelagusIslandBuilder).foliage_streamer
		if fs != null and fs.get_disturbance_at(global_position, 20.0) >= 0.45 and global_position.distance_to(player.global_position) <= 32.0:
			if profile.taxonomic_group in ["Pan", "Gorilla"] and _rng.randf() < 0.04:
				IslandBlackboard.provoke_species(species_id, global_position)
				enter_combat(player)
				EventBus.radio_voice_line.emit("VOICE", "They spotted the firing lanes you hacked through their brush, 409—patrol ambushing!", 4.5)
				return

	# Day/Night Biological Schedules (`A8` & `Q3.8a`)!
	var is_night_now := GameState.is_night()
	if species_id == "western_chimpanzee" and not is_night_now:
		# Daytime: stay strictly inside dark Limestone Caves (`(210, 16, -55)`) or hollow banyans!
		var cave_pt := Vector3(210.0, global_position.y, -56.0)
		if global_position.distance_to(cave_pt) > 15.0:
			_move_toward_point(cave_pt, profile.sprint_speed, delta)
			return
	elif is_night_now and profile.taxonomic_group in ["Lesser Ape", "Orangutan", "Gorilla"]:
		# Diurnal species roost quietly at night unless disturbed by lights/gunfire within 26m!
		var disturbed := player != null and global_position.distance_to(player.global_position) < 26.0 and ((player is PlayerController and (player as PlayerController).flashlight_on) or IslandBlackboard.base_heat > 35.0)
		if not disturbed:
			velocity.x = move_toward(velocity.x, 0.0, 8.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 8.0 * delta)
			anim_adapter.play_action("idle_forage")
			return

	# Bornean Orangutan 3-Stage Radio Tower Deterrence (`Q3.3a`)!
	if species_id == "bornean_orangutan" and player != null and not _is_locally_provoked():
		var tower_pos := Vector3(-240.0, global_position.y, 55.0)
		if Vector2(global_position.x - tower_pos.x, global_position.z - tower_pos.z).length() < 16.0:
			var d_p := global_position.distance_to(player.global_position)
			if d_p <= 16.0:
				_handle_bornean_tower_deterrence(delta, player, d_p)
				return

	# Sumatran Orangutan Progressive Camp Sabotage Bar (`Q3.4b`)!
	if species_id == "sumatran_orangutan" and camp_ref != null and global_position.distance_to(camp_ref.global_position) <= 42.0:
		_step_sumatran_camp_sabotage(delta, player)

	# Eastern Mountain Gorilla Titan Humble / Pacifist Demeanor (`Q3.10a`)!
	if species_id == "eastern_mountain_gorilla" and not _is_locally_provoked() and player != null:
		var d_titan := global_position.distance_to(player.global_position)
		var p_cold := (player is PlayerController) and ((player as PlayerController).time_since_last_shot_sec > 20.0 or not GameState.first_blood_drawn)
		if d_titan < 24.0 and p_cold:
			velocity.x = 0.0
			velocity.z = 0.0
			anim_adapter.play_action("idle_forage")
			if visual_anchor != null:
				var to_pt := player.global_position - global_position
				visual_anchor.rotation.y = atan2(-to_pt.x, -to_pt.z)
			return

	if player != null and _can_detect_player(player, 21.0):
		var d_sight := global_position.distance_to(player.global_position)
		var fill_spd := 4.2 if d_sight < 3.6 else lerpf(1.6, 0.72, clampf(d_sight / 21.0, 0.0, 1.0))
		detection_meter = minf(1.0, detection_meter + fill_spd * delta)
		suspicion_belief = detection_meter
		if detection_meter < 0.85 and d_sight > 3.6 and not _is_locally_provoked():
			velocity.x = move_toward(velocity.x, 0.0, 6.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 6.0 * delta)
			if visual_anchor != null:
				var look_p := player.global_position - global_position
				if look_p.length_squared() > 0.05:
					visual_anchor.rotation.y = lerp_angle(visual_anchor.rotation.y, atan2(-look_p.x, -look_p.z), clampf(delta * 6.0, 0.0, 1.0))
			return
		# Red-handed corpse dragging check (`Q4.2`)!
		if player is PlayerController and (player as PlayerController).dragged_corpse != null:
			IslandBlackboard.provoke_species(species_id, global_position)
			enter_combat(player)
			EventBus.radio_voice_line.emit("SYSTEM", "SPOTTED DRAGGING A DEAD PRIMATE! Troop turning immediately hostile!", 4.0)
			return

		# Bonobo Matriarchal Troop Peace Rule (`Q3.6a`): Curious & completely non-aggressive until harmed!
		if species_id == "bonobo" and not _is_locally_provoked():
			velocity.x = 0.0
			velocity.z = 0.0
			anim_adapter.play_action("idle_forage")
			return

		var provoked := is_raid_captain or _is_locally_provoked()
		var tier := IslandBlackboard.get_awareness_tier(species_id)
		if provoked and ((profile.taxonomic_group == "Gorilla" and tier >= 1) or active_tactic == "SILENT_THUNDER_APPROACH"):
			enter_combat(player)
		else:
			state = AIState.TERRITORIAL_WARNING
			bluff_charge_testing = (species_id == "western_lowland_gorilla" and not provoked)
			bluff_charge_hold_sec = 3.5 if bluff_charge_testing else 0.0
			AudioDirector.play_cue("gorilla_chest_beat" if profile.taxonomic_group == "Gorilla" else "chimp_alarm", global_position, 0.55, "PrimateBus")
			if not GameState.first_blood_drawn and _special_cooldown <= 0.0:
				_special_cooldown = 18.0
				EventBus.radio_voice_line.emit(
					"VOICE",
					"Target spotted — notice the chest-pounding and jaw baring! Classic Stage-2 Strain-09. Put it down and pull the sample!",
					6.0
				)
		return

	# Paranoia-driven wary movement (`Q4.1`): tighter radius, head-swiveling, & poking fern patches!
	detection_meter = maxf(0.0, detection_meter - 0.24 * delta)
	var roam_r := lerpf(11.0, 4.5, local_paranoia)
	var roam_center := nest_position
	if is_strictly_arboreal and is_on_canopy and canopy_graph_ref != null:
		var c_hit := canopy_graph_ref.find_nearest_point_within(global_position, 2.8)
		if not c_hit.is_empty():
			roam_center = c_hit["pos"]
			roam_r = 2.0
	if global_position.distance_to(_patrol_target) < 1.6:
		_patrol_target = roam_center + Vector3(_rng.randf_range(-roam_r, roam_r), 0.0, _rng.randf_range(-roam_r, roam_r))
		anim_adapter.play_action("idle_forage")
		if local_paranoia >= 0.35 and visual_anchor != null:
			visual_anchor.rotation.y += _rng.randf_range(-1.2, 1.2)
	else:
		anim_adapter.play_action("move_ground")
	var patrol_spd := profile.move_speed * (0.62 if local_paranoia >= 0.4 else 0.45)
	_move_toward_point(_patrol_target, patrol_spd, delta, is_strictly_arboreal and is_on_canopy)


func _tick_interspecies_interactions() -> void:
	if not is_inside_tree():
		return
	for n: Node in get_tree().get_nodes_in_group("primates"):
		if n == self or not (n is PrimateAgent):
			continue
		var other: PrimateAgent = n
		if other.state != AIState.PATROL_NATURAL or other.species_id == species_id:
			continue
		var d := global_position.distance_to(other.global_position)
		if d > 16.0:
			continue
		# Silverback Gorilla walks through -> smaller/medium apes yield & scatter (`Q1.4`)!
		if other.profile.taxonomic_group == "Gorilla" and profile.taxonomic_group != "Gorilla":
			var away := (global_position - other.global_position).normalized()
			_patrol_target = global_position + away * 14.0
			return
		# Chimp patrols aggressively chase Gibbons/Bonobos out of border fruit trees (`Q1.4`)!
		if species_id == "common_chimpanzee" and other.species_id in ["white_cheeked_gibbon", "bonobo", "siamang"]:
			_patrol_target = other.global_position
			other._patrol_target = other.global_position + (other.global_position - global_position).normalized() * 16.0
			return


func _handle_bornean_tower_deterrence(delta: float, player: Node3D, dist_p: float) -> void:
	# Locked Q3.3a: 3-Stage Bornean Orangutan Radio Tower Deterrence!
	anim_adapter.play_action("territorial_threat")
	if dist_p > 11.5:
		# Stage 1 (12m-16m): Annoyed grunts, resonant Long Call & tower frame rattle
		if _special_cooldown <= 0.0:
			_special_cooldown = 5.5
			AudioDirector.play_cue("orangutan_long_call", global_position, 0.78, "PrimateBus")
			EventBus.radio_voice_line.emit("SYSTEM", "The Bornean Orangutan rumbles an annoyed warning from atop the Radio Tower!", 3.5)
	elif dist_p > 5.2:
		# Stage 2 (5.2m-11.5m): Throws loose bolts/branches to deter climbing!
		if _special_cooldown <= 0.0:
			_special_cooldown = 3.2
			_throw_non_explosive_deterrent_debris(player)
	else:
		# Stage 3 (<5.2m): Non-lethal wooden pole shove backward off the platform!
		if _attack_cooldown <= 0.0:
			_attack_cooldown = 2.6
			var shove_dir := (player.global_position - global_position).normalized()
			shove_dir.y = 0.25
			if player.has_method("receive_primate_attack"):
				player.receive_primate_attack(4.0, "melee", shove_dir.normalized() * 11.5, global_position)
			EventBus.radio_voice_line.emit("SYSTEM", "The Red Watchman shoved you back off its perch with a heavy branch!", 3.5)
	velocity.x = move_toward(velocity.x, 0.0, 8.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 8.0 * delta)


func _step_sumatran_camp_sabotage(delta: float, player: Node3D) -> void:
	# Locked Q3.4b: Time-Progressed Sumatran Canopy Camp Sabotage Bar [0..100]!
	if camp_ref == null:
		return
	var tier_mult := 1.0 + float(IslandBlackboard.get_awareness_tier(species_id)) * 0.65
	camp_ref.sabotage_progress = clampf(camp_ref.sabotage_progress + delta * 2.4 * tier_mult, 0.0, 100.0)
	var prog := camp_ref.sabotage_progress
	if prog >= 35.0 and not camp_ref.sensors_mud_blinded:
		camp_ref.sensors_mud_blinded = true
		camp_ref.smash_floodlights()
		EventBus.radio_voice_line.emit("SYSTEM", "Canopy Sabotage: A Sumatran Orangutan stuffed mud & leaves over your Floodlights & Trail Cams from above!", 4.8)
	elif prog >= 68.0 and _special_cooldown <= 0.0 and prog < 92.0:
		_special_cooldown = 14.0
		var loose := _find_nearest_stealable_item(18.0)
		if loose != null:
			carried_stolen_item_id = loose.item_id
			loose.queue_free()
			EventBus.radio_voice_line.emit("SYSTEM", "Canopy Sabotage: Sumatran Orangutan lowered on a vine and snatched %s!" % carried_stolen_item_id, 4.2)
	elif prog >= 95.0 and camp_ref.generator != null and camp_ref.generator.is_running:
		camp_ref.sabotage_progress = 20.0
		_throw_hazard_projectile(camp_ref.generator.global_position, true)
		EventBus.radio_voice_line.emit("SYSTEM", "CANOPY SABOTAGE PEAK: Sumatran Orangutan dropped stolen fuel onto your running Generator!", 5.0)
	if player != null and _special_cooldown <= 0.0 and global_position.distance_to(player.global_position) <= 22.0 and _is_locally_provoked():
		_special_cooldown = 6.5
		_drop_sumatran_hornet_nest_or_branch(player)


func _drop_sumatran_hornet_nest_or_branch(player: Node3D) -> void:
	AudioDirector.play_cue("hornet_buzz", player.global_position, 0.72)
	if player.global_position.distance_to(Vector3(global_position.x, player.global_position.y, global_position.z)) <= 8.5:
		if player.has_method("receive_primate_attack"):
			player.receive_primate_attack(12.0, "hornet_nest", Vector3.ZERO, global_position)
		EventBus.radio_voice_line.emit("TRAUMA", "HORNET NEST DROPPED FROM CANOPY! Vision blurred & stamina draining — submerge in marsh/river water to clear!", 4.8)


func _tick_territorial_warning(delta: float, player: Node3D) -> void:
	anim_adapter.play_action("territorial_threat")
	if player == null:
		state = AIState.PATROL_NATURAL
		return
	if visual_anchor != null:
		var to_p := player.global_position - global_position
		if to_p.length_squared() > 0.05:
			visual_anchor.rotation.y = atan2(-to_p.x, -to_p.z)

	var dist := global_position.distance_to(player.global_position)
	if dist > 28.0:
		velocity.x = 0.0
		velocity.z = 0.0
		bluff_charge_testing = false
		state = AIState.PATROL_NATURAL
		return

	var provoked := is_raid_captain or _is_locally_provoked()
	if provoked:
		if dist < 15.0:
			enter_combat(player)
		return

	# Locked Q3.9a: Realistic Silverback Bluff-Charge Test!
	# Thunder-charges straight at player stopping 3.0m from face: stand still / back away slowly = live; sprint or shoot = Ragdoll-Ram!
	if bluff_charge_testing and species_id == "western_lowland_gorilla":
		if dist > 3.2:
			anim_adapter.play_action("ram_charge")
			_move_toward_point(player.global_position, profile.sprint_speed * 1.15, delta)
			return
		else:
			velocity.x = 0.0
			velocity.z = 0.0
			bluff_charge_hold_sec -= delta
			var player_panicked := false
			if player is CharacterBody3D:
				var pv := (player as CharacterBody3D).velocity
				var h_spd := Vector2(pv.x, pv.z).length()
				if h_spd > PlayerController.WALK_SPEED + 0.9: # Sprinted in panic!
					player_panicked = true
			if player_panicked:
				bluff_charge_testing = false
				IslandBlackboard.provoke_species(species_id, global_position)
				enter_combat(player)
				_perform_melee_attack(player)
				EventBus.radio_voice_line.emit("TRAUMA", "YOU RAN DURING A SILVERBACK BLUFF CHARGE — GORILLA FLATTENED YOU!", 4.2)
				return
			if bluff_charge_hold_sec <= 0.0:
				bluff_charge_testing = false
				_patrol_target = nest_position
				state = AIState.PATROL_NATURAL
				EventBus.radio_voice_line.emit("SYSTEM", "You held your nerve and stood down — the Silverback snorted and broke off its bluff charge.", 4.5)
				return
			return

	# Standard unprovoked wildlife bluff display: bounds backward if crowded, NEVER attacks first!
	if dist < 7.5:
		var away := global_position - player.global_position
		away.y = 0.0
		if away.length_squared() > 0.01:
			_move_toward_point(global_position + away.normalized() * 6.0, profile.move_speed * 0.85, delta, is_strictly_arboreal and is_on_canopy)
	else:
		velocity.x = 0.0
		velocity.z = 0.0


func enter_combat(player: Node3D) -> void:
	state = AIState.COMBAT_TACTICAL
	detection_meter = 1.0
	search_memory_sec = 120.0
	active_encounter_context = _infer_encounter_context(player)
	active_tactic = IslandBlackboard.choose_tactic(species_id, active_encounter_context)
	if active_tactic.is_empty():
		active_tactic = "APPROACH_FRONT_DOOR"

	# Locked Q3.9b: Provoked/adapted Gorillas rip corrugated metal scrap shields (`0.10x` frontal damage)!
	is_shielded_with_scrap = (active_tactic == "SHIELD_WITH_SCRAP" or (species_id == "western_lowland_gorilla" and IslandBlackboard.get_awareness_tier(species_id) >= 1))
	if active_tactic == "MUD_THERMAL_MASK" and profile.thermal_mud_mask_capable:
		is_mud_masked = true
	if active_tactic == "CRAFT_BLADE_SPEAR":
		has_crafted_blade_spear = true

	# Locked Q3.6a/b: Provoking ONE Bonobo unites the entire matriarchal troop & jams radio comms!
	if species_id == "bonobo" and is_inside_tree():
		IslandBlackboard.trigger_bonobo_radio_jam(12.0)
		_rally_same_species_troop(player, 48.0)

	if not is_strictly_arboreal and profile.canopy_capable and (active_tactic in ["CANOPY_BYPASS", "SILENT_SHADOW_TRACK", "CANOPY_DECOY_PAIR", "AERIAL_OBJECT_DROP", "DROP_PROPANE_ON_ROOF", "DROP_TRAP_ON_CAMP"] or IslandBlackboard.hazard_grid.get_area_max_danger(player.global_position, 1) >= 0.5):
		_begin_canopy_route(player.global_position)


func _tick_combat(delta: float, player: Node3D) -> void:
	if player == null:
		state = AIState.PATROL_NATURAL
		return

	# 1) 3-Role Combat Clump Chaos (`Q1.2`): Deserter Couriers & Panicked Chaos Runners!
	if not is_alpha and not is_raid_captain:
		if chaos_role == "deserter_courier":
			_tick_deserter_courier(delta)
			return
		elif chaos_role == "chaos_runner":
			_tick_panicked_chaos_runner(delta, player)
			return

	# 2) Tactical Den Retreat below 25% HP for aggressive Alphas (`Q2.2` Option C random roll!)
	if _den_retreat_active:
		if global_position.distance_to(nest_position) > 4.2:
			_move_toward_point(nest_position, profile.sprint_speed * 1.15, delta, is_strictly_arboreal and is_on_canopy)
			return
		else:
			_den_retreat_active = false

	# 3) Synchronized Northern White-Cheeked Gibbon Mate Interference (`Q3.2a` Option C)!
	if species_id == "white_cheeked_gibbon" and not is_alpha and mate_partner != null and is_instance_valid(mate_partner) and mate_partner.is_alpha:
		if player is PlayerController and (player as PlayerController).is_ads and _special_cooldown <= 0.0:
			_special_cooldown = 5.5
			# Mate performs BOTH leaf-cluster scope-block AND rear acoustic shriek while Alpha leaps trees!
			if player.has_method("receive_primate_attack"):
				player.receive_primate_attack(0.0, "gibbon_foliage_block", Vector3.ZERO, global_position)
				player.receive_primate_attack(0.0, "gibbon_shriek", Vector3.ZERO, global_position)
			AudioDirector.play_cue("chimp_alarm", player.global_position - player.global_transform.basis.z * -2.0, 0.65, "PrimateBus")
			mate_partner._begin_canopy_route(mate_partner.global_position + Vector3(_rng.randf_range(-16, 16), 0, _rng.randf_range(-16, 16)))
			EventBus.radio_voice_line.emit("TRAUMA", "Gibbon mate shook dense leaves across your scope & shrieked behind you while the Alpha leaped!", 3.8)

	# 4) Bornean Orangutan Carrying a Disarmed Trap (`Q3.3b` Both Options: Hide in Brush OR Throw as Projectile!)
	if not carried_disarmed_trap_id.is_empty():
		_tick_carrying_disarmed_trap(delta, player)
		return

	# 5) Spot stealable ground item or uncollected Supply Pod -> walk over to steal!
	if not is_strictly_arboreal and (active_tactic == "STEAL_DROPPED_GEAR" or (active_tactic not in ["DISARM_AND_RELOCATE_TRAP", "DROP_TRAP_ON_CAMP"] and _rng.randf() < 0.012)):
		var item := _find_nearest_stealable_item(14.0)
		if item != null:
			_target_steal_item = item
			state = AIState.APPROACHING_STEAL_ITEM
			return

	if (is_on_canopy or _canopy_climbing_trunk) and not is_strictly_arboreal:
		_tick_canopy_movement(delta, player)
		return

	# O5 + DS3-Q3: When LOS lost, Chimps sniff fresh <90s blood trails; otherwise drop combat after 120s
	if _can_detect_player(player, 26.0):
		search_memory_sec = 120.0
	else:
		search_memory_sec -= delta
		if search_memory_sec <= 0.0:
			detection_meter = 0.25
			state = AIState.PATROL_NATURAL
			_patrol_target = nest_position
			return
		if profile.taxonomic_group == "Pan" and player is PlayerController:
			var ht := (player as PlayerController).trauma
			if ht != null and not ht.blood_trail_points.is_empty():
				var last_i: int = ht.blood_trail_points.size() - 1
				var age_ok := last_i < ht.blood_trail_ages.size() and ht.blood_trail_ages[last_i] < 90.0
				if age_ok:
					_move_toward_point(ht.blood_trail_points[last_i], profile.sprint_speed * 0.95, delta)
					return

	_execute_tactic_behavior(delta, player)


func _tick_deserter_courier(delta: float) -> void:
	# Sprints away from skirmish toward neighboring territory cell / camp perimeter to alert reinforcements (`Q1.2`)!
	anim_adapter.play_action("sprint_chase")
	var alert_dest := camp_ref.global_position + Vector3(0, 0, -55.0) if camp_ref != null else (nest_position + Vector3(75.0, 0.0, -75.0))
	_move_toward_point(alert_dest, profile.sprint_speed * 1.15, delta, is_strictly_arboreal and is_on_canopy)
	if global_position.distance_to(alert_dest) <= 14.0:
		IslandBlackboard.provoke_species(species_id, alert_dest)
		for n: Node in get_tree().get_nodes_in_group("primates"):
			if n is PrimateAgent and (n as PrimateAgent).global_position.distance_to(alert_dest) <= 85.0:
				(n as PrimateAgent).alerted_by_courier = true
		chaos_role = "combatant"
		state = AIState.PATROL_NATURAL


func _tick_panicked_chaos_runner(delta: float, player: Node3D) -> void:
	# Darts unpredictably across trails shaking bushes & screeching without dogpiling player (`Q1.2`)!
	anim_adapter.play_action("sprint_chase")
	if global_position.distance_to(_patrol_target) < 3.0 or _special_cooldown <= 0.0:
		_special_cooldown = _rng.randf_range(2.2, 4.4)
		var perp := (global_position - player.global_position).cross(Vector3.UP).normalized()
		var side_sign := 1.0 if (_rng.randf() < 0.5) else -1.0
		_patrol_target = player.global_position + perp * side_sign * _rng.randf_range(9.0, 22.0) + Vector3(_rng.randf_range(-8, 8), 0, _rng.randf_range(-8, 8))
		if _rng.randf() < 0.35:
			AudioDirector.play_cue("chimp_alarm", global_position, 0.45, "PrimateBus")
	_move_toward_point(_patrol_target, profile.sprint_speed * 1.05, delta, is_strictly_arboreal and is_on_canopy)


func _tick_carrying_disarmed_trap(delta: float, player: Node3D) -> void:
	# Locked Q3.3b: If spotted/pressured `<18m`, hurls trap directly at player; otherwise carries to camp/trail brush!
	var d_p := global_position.distance_to(player.global_position)
	if d_p <= 17.5 and _can_detect_player(player, 20.0):
		var thrown_trap := WorldItem.new()
		thrown_trap.item_id = carried_disarmed_trap_id
		thrown_trap.is_armed_trap = true
		thrown_trap.trap_targets_player = true
		carried_disarmed_trap_id = ""
		get_tree().current_scene.add_child(thrown_trap)
		thrown_trap.global_position = global_position + Vector3(0.0, 1.5, 0.0)
		var vel := (player.global_position - global_position).normalized() * 15.5 + Vector3.UP * 4.2
		thrown_trap.apply_central_impulse(vel)
		EventBus.radio_voice_line.emit("TRAUMA", "SPOTTED MID-CARRY: Bornean Orangutan hurled your own armed trap straight at you!", 4.2)
		return

	var hide_spot := (camp_ref.global_position + Vector3(2.8, 0.25, 4.2)) if camp_ref != null else (nest_position + Vector3(4.0, 0.2, 4.0))
	_move_toward_point(hide_spot, profile.move_speed * 1.05, delta)
	if global_position.distance_to(hide_spot) <= 2.8:
		var planted := WorldItem.new()
		planted.item_id = carried_disarmed_trap_id
		planted.trap_targets_player = true
		planted.is_armed_trap = true
		carried_disarmed_trap_id = ""
		get_tree().current_scene.add_child(planted)
		planted.global_position = hide_spot
		planted.arm_trap()
		EventBus.radio_voice_line.emit("SYSTEM", "An Orangutan physically carried your disarmed trap and hid it in tall grass near Camp!", 4.5)
		IslandBlackboard.report_combat_outcome(species_id, "ENCOUNTER_TRAP_CORRIDOR", active_tactic, "RAID_SUCCESS", 1.0, true)
		active_tactic = "PIN_AND_FLANK"


func _execute_tactic_behavior(delta: float, player: Node3D) -> void:
	var ferocity := get_ferocity_multiplier()
	var speed := profile.sprint_speed * ferocity * (1.35 if berserk_remaining_sec > 0.0 else 1.0)
	var dist_to_player := global_position.distance_to(player.global_position)

	# Locked Q3.1a + DS3-Q4-A: Siamang is primarily arboreal & winds up 1.8s alarm hoot before rallying allies!
	if species_id == "siamang":
		if _special_cooldown <= 0.0 and _alarm_windup_sec <= 0.0:
			_special_cooldown = 9.5
			_alarm_windup_sec = 1.8
			_alarm_pending_player = player
			AudioDirector.play_cue("siamang_boom", global_position, 0.95, "PrimateBus")
		if dist_to_player < 3.5 and not is_on_canopy and _attack_cooldown <= 0.0 and _rng.randf() < 0.20:
			_perform_melee_attack(player)
			_begin_canopy_route(nest_position)
			return
		var keep_away := player.global_position + (global_position - player.global_position).normalized() * 14.0
		_move_toward_point(keep_away, speed * 0.85, delta)
		return

	# Locked Q3.4a: Sumatran Orangutan stays in high canopy ONLY while supported by CanopyGraph!
	if is_strictly_arboreal:
		var canopy_hover := Vector3(player.global_position.x + sin(float(get_instance_id() % 7)) * 5.0, global_position.y, player.global_position.z + cos(float(get_instance_id() % 7)) * 5.0)
		if is_on_canopy and canopy_graph_ref != null and canopy_graph_ref.has_support_near(canopy_hover, 18.0):
			var near_node := canopy_graph_ref.find_nearest_point_within(canopy_hover, 18.0)
			if not near_node.is_empty():
				var node_pos: Vector3 = near_node["pos"]
				if Vector2(global_position.x - node_pos.x, global_position.z - node_pos.z).length() > 2.4:
					if _canopy_path.is_empty() or _canopy_idx >= _canopy_path.size():
						_begin_canopy_route(node_pos)
					if (is_on_canopy or _canopy_climbing_trunk) and not _canopy_path.is_empty() and _canopy_idx < _canopy_path.size():
						_tick_canopy_movement(delta, player)
					else:
						is_on_canopy = false
						_move_toward_point(node_pos, profile.move_speed * ferocity, delta, false)
				else:
					velocity.x = move_toward(velocity.x, 0.0, 8.0 * delta)
					velocity.z = move_toward(velocity.z, 0.0, 8.0 * delta)
			else:
				is_on_canopy = false
				_move_toward_point(player.global_position, profile.move_speed * ferocity, delta, false)
		else:
			is_on_canopy = false
			_move_toward_point(player.global_position, profile.move_speed * ferocity, delta, false)
			var arb_reach := 3.6 if has_crafted_blade_spear else 2.45
			if dist_to_player <= arb_reach and _attack_cooldown <= 0.0:
				_perform_melee_attack(player)
		if _special_cooldown <= 0.0 and dist_to_player <= 24.0:
			_special_cooldown = 5.5
			_drop_sumatran_hornet_nest_or_branch(player)
		return

	# Locked Q3.5a: Tapanuli Orangutan shakes Highland Rope Bridge (10s -> snaps side-cable!) & rolls boulders!
	if species_id == "tapanuli_orangutan" and is_inside_tree() and get_tree().current_scene is PelagusIslandBuilder:
		var rb := (get_tree().current_scene as PelagusIslandBuilder).rope_bridge
		if rb != null and not rb.is_rope_snapped and player.global_position.distance_to(rb.global_position) <= 34.0:
			rb.apply_orangutan_shake(delta * 2.0)
			if _special_cooldown <= 0.0:
				_special_cooldown = 4.2
				_throw_non_explosive_deterrent_debris(player)
			return

	# Locked Q3.8b: Western Chimpanzee low-accuracy lateral LOS spear throw (`<18m`, zero wall-bang, never from cave mouth)!
	if species_id == "western_chimpanzee" and dist_to_player > 4.5 and dist_to_player <= 18.0 and _special_cooldown <= 0.0:
		var cave_mouth := Vector3(210.0, 16.0, -38.0)
		if global_position.distance_to(cave_mouth) > 9.5:
			_special_cooldown = 6.2
			_try_throw_western_chimp_spear(player)

	# Locked Q3.10a: Eastern Mountain Gorilla Predator-in-the-Mist Hit-and-Run in Sector 5 `<10m` fog!
	if species_id == "eastern_mountain_gorilla":
		if _mist_retreat_timer > 0.0:
			var mist_hide := player.global_position + (global_position - player.global_position).normalized() * 16.5
			_move_toward_point(mist_hide, speed * 1.1, delta)
			if _special_cooldown <= 0.0 and dist_to_player > 8.0:
				_special_cooldown = 5.0
				_throw_non_explosive_deterrent_debris(player) # Hurl obsidian boulder from fog!
			return

	match active_tactic:
		"CANOPY_ALARM_CALL":
			if _special_cooldown <= 0.0 and _alarm_windup_sec <= 0.0:
				_special_cooldown = 10.0
				_alarm_windup_sec = 1.8
				_alarm_pending_player = player
				AudioDirector.play_cue("siamang_boom", global_position, 0.95, "PrimateBus")
			_move_toward_point(player.global_position, speed * 0.75, delta)

		"CANOPY_DECOY_PAIR":
			var orbit := (player.global_position - global_position).cross(Vector3.UP).normalized()
			_move_toward_point(player.global_position + orbit * 7.0, speed, delta)
			if dist_to_player < 14.0 and _special_cooldown <= 0.0:
				_special_cooldown = 6.5
				if player.has_method("receive_primate_attack"):
					player.receive_primate_attack(0.0, "gibbon_shriek", Vector3.ZERO, global_position)

		"MIMIC_AUDIO_LURE":
			if _special_cooldown <= 0.0:
				_special_cooldown = 9.0
				var flank_pos := player.global_position + Vector3(_rng.randf_range(-14.0, 14.0), 0.0, _rng.randf_range(-14.0, 14.0))
				if has_node("/root/SessionAuthority") and SessionAuthority.is_coop_session():
					# Locked Q3.2b: Co-op Gibbon mimics recorded player voice ONLY to OTHER teammates!
					var mimic := SessionAuthority.build_gibbon_coop_mimic_for_listener(1)
					if bool(mimic["audible_to_listener"]):
						AudioDirector.play_cue("gibbon_mimic_voice", flank_pos, 0.65, "PrimateBus")
						EventBus.radio_voice_line.emit("TEAMMATE COMMS?", "\"%s\" (Eerie canopy echo...)" % str(mimic["mimicked_line"]), 3.5)
				else:
					AudioDirector.play_cue("radio_tripwire_chirp", flank_pos, 0.6, "PrimateBus")
					EventBus.radio_voice_line.emit("AUDIO MIMIC", "*Mimicked Radio Tripwire chirp & human 'Over here!' from the trees!*", 3.0)
			_move_toward_point(player.global_position, speed * 0.9, delta)

		"SILENT_SHADOW_TRACK":
			_move_toward_point(player.global_position, speed * (0.85 if dist_to_player > 8.0 else 1.15), delta)

		"DISARM_AND_RELOCATE_TRAP", "DROP_TRAP_ON_CAMP":
			# Fixes Flaw A5: Physically walk up, disarm with stick, and tuck trap under arm to carry (zero 1-frame teleport!)
			var armed_trap := _find_nearest_armed_trap(24.0)
			if armed_trap != null:
				_move_toward_point(armed_trap.global_position, speed * 0.9, delta)
				if global_position.distance_to(armed_trap.global_position) <= 3.5:
					carried_disarmed_trap_id = armed_trap.item_id
					armed_trap.disarm_trap()
					armed_trap.queue_free()
				return
			_move_toward_point(player.global_position, speed * 0.85, delta)

		"AERIAL_OBJECT_DROP", "HIGH_GROUND_BOULDER", "DROP_PROPANE_ON_ROOF":
			if _special_cooldown <= 0.0 and dist_to_player <= 24.0:
				_special_cooldown = 4.5
				var target_p := camp_ref.global_position if (active_tactic == "DROP_PROPANE_ON_ROOF" and camp_ref != null and global_position.distance_to(camp_ref.global_position) <= 28.0) else player.global_position
				_throw_hazard_projectile(target_p, active_tactic == "DROP_PROPANE_ON_ROOF")
			_move_toward_point(player.global_position, speed * 0.7, delta)

		"SWARM_COHESION":
			# Bonobo matriarchal ring surround + wounded mate rescue (`Q3.6a`)!
			var idx_angle := float(get_instance_id() % 8) * (TAU / 8.0)
			var ring_pt := player.global_position + Vector3(cos(idx_angle), 0.0, sin(idx_angle)) * 3.0
			_move_toward_point(ring_pt, speed, delta)

		"COMMS_JAM_FLASHLIGHT":
			if _special_cooldown <= 0.0:
				_special_cooldown = 7.0
				IslandBlackboard.trigger_bonobo_radio_jam(10.0) # Actively blocks [TAB] Supply Drops (`Q3.6b`)!
				EventBus.radio_voice_line.emit("COMMS JAMMED", "*KSSHHH-BZZZT* Bonobo troop jamming Radio Supply Drops & shining stolen flashlights!", 3.5)
			_move_toward_point(player.global_position, speed * 0.9, delta)

		"SCAVENGE_ARMOR_RECOVERY":
			has_scavenged_armor = true
			_move_toward_point(player.global_position, speed * 0.9, delta)

		"SPLIT_PIN_AND_RAID":
			if camp_ref != null and (get_instance_id() % 2 == 0) and global_position.distance_to(camp_ref.global_position) <= 145.0:
				begin_silent_camp_raid(camp_ref)
				return
			_move_toward_point(player.global_position, speed, delta)

		"STAB_THROUGH_CANVAS":
			if camp_ref != null and global_position.distance_to(camp_ref.global_position) <= 3.6:
				# Locked Q3.8b: Audible canvas-scrape warning first at `<1.8m` before thrusting spear!
				if not _canvas_rip_warned:
					_canvas_rip_warned = true
					_attack_cooldown = 1.1
					AudioDirector.play_cue("machete_brush_cut", global_position, 0.45)
					EventBus.radio_voice_line.emit("SYSTEM", "WARNING: Sharp spear tip scraping against outer Tent canvas!", 2.5)
					return
				if _attack_cooldown <= 0.0:
					_attack_cooldown = 1.5
					camp_ref.receive_tent_damage(32.0, true)
					if player.global_position.distance_to(camp_ref.global_position) <= 2.8 and camp_ref.tent_reinforced_level == 0:
						player.receive_primate_attack(24.0, "spear_stab", Vector3.ZERO, global_position)
						EventBus.radio_voice_line.emit("TRAUMA", "Western Chimp thrust a hardwood spear through unreinforced Tent canvas!", 3.5)
				return
			elif camp_ref != null and global_position.distance_to(camp_ref.global_position) <= 85.0:
				_move_toward_point(camp_ref.global_position + Vector3(0.0, 0.0, -2.1), speed, delta)
				return
			_move_toward_point(player.global_position, speed, delta)

		"CAVE_LEDGE_AMBUSH":
			if dist_to_player > 10.0:
				velocity.x = 0.0
				velocity.z = 0.0
				anim_adapter.play_action("idle_forage")
				return
			_move_toward_point(player.global_position, speed * 1.25, delta)

		"DETONATE_AMMO_CRATE":
			var crate := _find_nearest_stealable_item(16.0)
			if crate != null and crate.item_id in ["ammo_crate", "fuel_jerrycan", "propane_tank"]:
				_move_toward_point(crate.global_position, speed, delta)
				if global_position.distance_to(crate.global_position) <= 2.4:
					AudioDirector.play_cue("grenade_explosion", crate.global_position, 1.0)
					if player.global_position.distance_to(crate.global_position) <= 7.0:
						player.receive_primate_attack(45.0, "fall", Vector3.ZERO, crate.global_position)
					crate.queue_free()
					active_tactic = "PIN_AND_FLANK"
				return
			_move_toward_point(player.global_position, speed, delta)

		"SMASH_FLOODLIGHTS":
			if camp_ref != null and camp_ref.floodlights_intact and global_position.distance_to(camp_ref.global_position) <= 95.0:
				_move_toward_point(camp_ref.global_position, speed, delta)
				if global_position.distance_to(camp_ref.global_position) < 3.8:
					camp_ref.smash_floodlights()
					IslandBlackboard.report_combat_outcome(species_id, active_encounter_context, active_tactic, "RAID_SUCCESS", 1.0, true)
					active_tactic = "PIN_AND_FLANK"
				return
			_move_toward_point(player.global_position, speed, delta)

		"UPROOT_PERIMETER":
			if camp_ref != null and global_position.distance_to(camp_ref.global_position) <= 95.0:
				for fence: PerimeterDefense in camp_ref.defenses:
					if is_instance_valid(fence) and not fence.is_breached:
						_move_toward_point(fence.global_position, speed, delta)
						if global_position.distance_to(fence.global_position) <= 3.0 and _attack_cooldown <= 0.0:
							_attack_cooldown = 1.0
							fence.receive_breach_damage(75.0, true)
						return
			_move_toward_point(player.global_position, speed, delta)

		"FOG_COALITION_FLANK":
			var flank_sign := 1.0 if (get_instance_id() % 2 == 0) else -1.0
			var side := (player.global_position - global_position).cross(Vector3.UP).normalized()
			var target := player.global_position + (Vector3.ZERO if is_alpha or dist_to_player < 6.0 else side * 6.5 * flank_sign)
			_move_toward_point(target, speed, delta)

		"BAIT_WITH_LOOT":
			var bait := _find_nearest_stealable_item(18.0)
			if bait != null and player.global_position.distance_to(bait.global_position) > 8.0:
				_move_toward_point(bait.global_position + Vector3(3.5, 0.0, 0.0), speed * 0.6, delta)
				return
			_move_toward_point(player.global_position, speed * 1.15, delta)

		"LEDGE_DROP_CRUSH":
			if dist_to_player <= 7.0 and _special_cooldown <= 0.0:
				_special_cooldown = 6.0
				velocity.y = 6.0
				_move_toward_point(player.global_position, speed * 1.3, delta)
			else:
				_move_toward_point(player.global_position, speed, delta)

		"PIN_AND_FLANK":
			# Locked Q3.7a: Wolf-Pack Pincer Flanking (front barkers hold aim while silent crouch-flankers circle behind)!
			if species_id == "common_chimpanzee" and not _use_pincer_flank:
				_move_toward_point(player.global_position, speed, delta)
			else:
				var is_front_barker := (get_instance_id() % 3 == 0)
				if is_front_barker and dist_to_player < 13.0 and dist_to_player > 6.5:
					if _special_cooldown <= 0.0:
						_special_cooldown = 3.6
						AudioDirector.play_cue("chimp_alarm", global_position, 0.72, "PrimateBus")
					var strafe := (player.global_position - global_position).cross(Vector3.UP).normalized()
					_move_toward_point(global_position + strafe * 3.0, speed * 0.65, delta)
				else:
					var side := (player.global_position - global_position).cross(Vector3.UP).normalized()
					var behind_pt := player.global_position + player.global_transform.basis.z * 3.5 + side * 4.5
					_move_toward_point(behind_pt if dist_to_player > 4.8 else player.global_position, speed * 1.05, delta)

		_:
			# SILENT_THUNDER_APPROACH (`Q6.3`): Lowland Gorillas surge silently during thunderclaps!
			var thunder_boost := 1.0
			if active_tactic == "SILENT_THUNDER_APPROACH" and is_inside_tree() and get_tree().current_scene is PelagusIslandBuilder:
				var wc := (get_tree().current_scene as PelagusIslandBuilder).weather_controller
				if wc != null and wc.is_thunder_mask_active():
					thunder_boost = 1.28
			_move_toward_point(player.global_position, speed * thunder_boost, delta)

	var reach := 3.6 if has_crafted_blade_spear else 2.45
	if global_position.distance_to(player.global_position) <= reach and _attack_cooldown <= 0.0:
		_perform_melee_attack(player)
		# Predator-in-the-Mist (`Q3.10a`): after landing a ramming strike in Caldera fog, slip back into mist!
		if species_id == "eastern_mountain_gorilla":
			_mist_retreat_timer = 3.4


func _try_throw_western_chimp_spear(player: Node3D) -> void:
	# Locked Q3.8b: STRICT 3D Line-of-Sight check (zero wall-bangs!) + wide low-accuracy (±15 deg) scatter!
	if not is_inside_tree() or get_world_3d() == null:
		return
	var origin := global_position + Vector3(0.0, 1.15, 0.0)
	var aim_pt := player.global_position + Vector3(0.0, 1.05, 0.0)
	var los_q := PhysicsRayQueryParameters3D.create(origin, aim_pt)
	los_q.exclude = [get_rid()]
	los_q.collision_mask = 1
	var hit := get_world_3d().direct_space_state.intersect_ray(los_q)
	if not hit.is_empty() and hit["collider"] != player:
		return # Blocked by wall/rock — NEVER wall-bang!

	var scatter_yaw := deg_to_rad(_rng.randf_range(-16.0, 16.0))
	var scatter_pitch := deg_to_rad(_rng.randf_range(-9.0, 9.0))
	var throw_dir := (aim_pt - origin).normalized().rotated(Vector3.UP, scatter_yaw)
	throw_dir.y += sin(scatter_pitch)
	throw_dir = throw_dir.normalized()

	AudioDirector.play_cue("machete_swing", origin, 0.35)
	var spear_q := PhysicsRayQueryParameters3D.create(origin, origin + throw_dir * 19.0)
	spear_q.exclude = [get_rid()]
	spear_q.collision_mask = 1
	var spear_hit := get_world_3d().direct_space_state.intersect_ray(spear_q)
	var stick_pos := origin + throw_dir * 16.0
	if not spear_hit.is_empty():
		stick_pos = spear_hit["position"]
		if spear_hit["collider"] == player and player.has_method("receive_primate_attack"):
			player.receive_primate_attack(20.0, "spear_stab", Vector3.ZERO, global_position)

	# Spawn visible wooden spear stuck into tree/ground!
	if not DisplayServer.get_name().to_lower().contains("headless") and get_tree().current_scene != null:
		var sp_mesh := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.014
		cyl.bottom_radius = 0.024
		cyl.height = 1.45
		var sm := StandardMaterial3D.new()
		sm.albedo_color = Color(0.48, 0.34, 0.18)
		cyl.material = sm
		sp_mesh.mesh = cyl
		get_tree().current_scene.add_child(sp_mesh)
		sp_mesh.global_position = stick_pos
		sp_mesh.look_at(origin, Vector3.UP)
		sp_mesh.rotate_object_local(Vector3.RIGHT, deg_to_rad(90.0))
		var tw := sp_mesh.create_tween()
		tw.tween_interval(12.0)
		tw.tween_callback(sp_mesh.queue_free)


func _throw_non_explosive_deterrent_debris(player: Node3D) -> void:
	if not is_inside_tree() or get_world_3d() == null:
		return
	var origin := global_position + Vector3(0.0, 1.4, 0.0)
	var target := player.global_position + Vector3(_rng.randf_range(-1.8, 1.8), 0.9, _rng.randf_range(-1.8, 1.8))
	AudioDirector.play_cue("rock_clack", origin, 0.45)
	var q := PhysicsRayQueryParameters3D.create(origin, target)
	q.exclude = [get_rid()]
	q.collision_mask = 1
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty() and hit["collider"] == player and player.has_method("receive_primate_attack"):
		player.receive_primate_attack(14.0, "melee", Vector3.ZERO, global_position)


func _tick_approach_steal_item(delta: float) -> void:
	if _target_steal_item == null or not is_instance_valid(_target_steal_item):
		_target_steal_item = null
		state = AIState.COMBAT_TACTICAL
		return
	anim_adapter.play_action("move_ground")
	_move_toward_point(_target_steal_item.global_position, profile.sprint_speed, delta)
	if global_position.distance_to(_target_steal_item.global_position) <= STEAL_PICKUP_RANGE_M:
		carried_stolen_item_id = _target_steal_item.item_id
		_target_steal_item.queue_free()
		_target_steal_item = null
		_backfire_sequence_sec = 0.0
		state = AIState.STEAL_AND_BACKFIRE


func _tick_steal_and_backfire(delta: float, player: Node3D) -> void:
	# Fixes Flaw A6: Multi-second visible stolen-gear backfire sequence (held rifle mesh + real wild 3D tracers + live grenade)!
	anim_adapter.play_action("swing_rifle")
	var target_pos := player.global_position if player != null else global_position
	if _backfire_sequence_sec <= 0.0:
		_backfire_outcome = StolenGearRunner.execute_backfire(carried_stolen_item_id, species_id, global_position, target_pos, _rng)
		_backfire_sequence_sec = 2.2
		_backfire_shot_timer = 0.0
		AudioDirector.play_cue("rifle_shot", global_position, float(_backfire_outcome["noise_loudness"]))
		velocity += _backfire_outcome["ape_self_knockback"]
		if float(_backfire_outcome["ape_berserk_sec"]) > 0.0:
			berserk_remaining_sec = float(_backfire_outcome["ape_berserk_sec"])

		# Spawn a REAL live rolling WorldItem grenade when ape pulls pin with teeth!
		if str(_backfire_outcome["backfire_mode"]) == "teeth_pin_pull_drop_or_fling" and is_inside_tree() and get_tree().current_scene != null:
			var live_nade := WorldItem.new()
			live_nade.item_id = "frag_grenade"
			live_nade.is_live_thrown = true
			get_tree().current_scene.add_child(live_nade)
			live_nade.global_position = global_position + Vector3(0.0, 1.1, 0.0)
			live_nade.apply_central_impulse((_backfire_outcome["explosion_pos"] - global_position).normalized() * 8.0 + Vector3.UP * 3.0)
		else:
			# Camp fire damage ONLY applies if physically within 14m of camp (fixes 200m telepathic camp burn!)
			if bool(_backfire_outcome["ignites_camp"]) and camp_ref != null and global_position.distance_to(camp_ref.global_position) <= 14.0:
				camp_ref.receive_tent_damage(45.0, false)
			var blast_r: float = float(_backfire_outcome["explosion_radius_m"])
			var blast_pos: Vector3 = _backfire_outcome["explosion_pos"]
			if blast_r > 0.0 and player != null and player.global_position.distance_to(blast_pos) <= blast_r and player.has_method("receive_primate_attack"):
				player.receive_primate_attack(float(_backfire_outcome["explosion_damage"]) * 0.35, "flashbang" if float(_backfire_outcome["explosion_damage"]) == 0.0 else "melee", Vector3.ZERO, global_position)

		if float(_backfire_outcome["ape_self_stun_sec"]) > 0.0:
			stun_remaining_sec = float(_backfire_outcome["ape_self_stun_sec"])
			_drop_carried_stolen_item()
			_backfire_sequence_sec = 0.0
			state = AIState.STUNNED
			return

	_backfire_sequence_sec -= delta
	_backfire_shot_timer -= delta
	if int(_backfire_outcome.get("wild_shots", 0)) > 0 and _backfire_shot_timer <= 0.0:
		_backfire_shot_timer = 0.24
		var wild_dir := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-0.2, 0.5), _rng.randf_range(-1, 1)).normalized()
		AudioDirector.play_cue("rifle_shot", global_position, 0.75)
		_spawn_wild_stolen_tracer(global_position + Vector3(0, 1.1, 0), global_position + wild_dir * 28.0)
		if player != null and player.global_position.distance_to(global_position) < 15.0 and _rng.randf() < 0.14 and player.has_method("receive_primate_attack"):
			player.receive_primate_attack(14.0, "melee", Vector3.ZERO, global_position)

	if _backfire_sequence_sec <= 0.0:
		_drop_carried_stolen_item()
		state = AIState.COMBAT_TACTICAL


## O8 + RV-27: Stolen gear drops physically back onto the island floor after backfiring or arm disarm (never vanished!).
func _drop_carried_stolen_item() -> void:
	if carried_stolen_item_id.is_empty():
		return
	var dropped_id := carried_stolen_item_id
	carried_stolen_item_id = ""
	if not is_inside_tree() or get_tree().current_scene == null:
		return
	var drop := WorldItem.new()
	drop.item_id = dropped_id
	drop.is_stolen_by_ape = false
	get_tree().current_scene.add_child(drop)
	var drop_pos := global_position + Vector3(_rng.randf_range(-0.8, 0.8), 0.65, _rng.randf_range(-0.8, 0.8))
	if get_tree().current_scene is PelagusIslandBuilder:
		drop_pos.y = maxf(drop_pos.y, PelagusIslandBuilder.sample_height(drop_pos.x, drop_pos.z) + 0.35)
	drop.global_position = drop_pos


func _spawn_wild_stolen_tracer(from_pt: Vector3, to_pt: Vector3) -> void:
	if not is_inside_tree() or DisplayServer.get_name().to_lower().contains("headless") or get_tree().current_scene == null:
		return
	var beam := MeshInstance3D.new()
	var box := BoxMesh.new()
	var d := from_pt.distance_to(to_pt)
	box.size = Vector3(0.025, 0.025, d)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.85, 0.42)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.72, 0.25)
	box.material = mat
	beam.mesh = box
	get_tree().current_scene.add_child(beam)
	beam.global_position = (from_pt + to_pt) * 0.5
	beam.look_at(to_pt, Vector3.UP)
	var tw := beam.create_tween()
	tw.tween_interval(0.08)
	tw.tween_callback(beam.queue_free)


func begin_silent_camp_raid(camp: ForwardCamp) -> void:
	camp_ref = camp
	active_encounter_context = "ENCOUNTER_CAMP_UNGUARDED"
	active_tactic = "SILENT_CRYO_RAID"
	state = AIState.SILENT_RAID_CAMP


func _tick_silent_raid(delta: float, player: Node3D = null) -> void:
	if camp_ref == null:
		state = AIState.PATROL_NATURAL
		return

	# Fixes Flaw A2: Silent Raiders crossing paths with player on the trail NEVER ignore you!
	var p := player if player != null else _find_player()
	if p != null and global_position.distance_to(p.global_position) <= 24.0 and _can_detect_player(p, 24.0):
		var nearby_pack := _count_nearby_allies(22.0)
		if profile.taxonomic_group == "Gorilla" or (profile.taxonomic_group == "Pan" and nearby_pack >= 1):
			# Packs (2+ Chimps/Bonobos) or Gorillas break off camp raid to ambush you on the spot!
			enter_combat(p)
			return
		else:
			# Lone scouts / Lesser Apes startle and bolt into the canopy!
			_begin_canopy_route(nest_position)
			state = AIState.FLEE_AND_REPORT_WITNESS
			return

	anim_adapter.play_action("move_ground")
	var knows_cryo := (not GameState.stored_samples.is_empty()) and (
		GameState.stored_samples.size() >= 3
		or IslandBlackboard.get_awareness_tier(species_id) >= 1
		or IslandBlackboard.observation_queue.total_committed >= 2
		or GameState.sample_9_siege_active
	)
	var target: Vector3 = camp_ref.global_position
	if knows_cryo and camp_ref.cryo_cooler != null and not camp_ref.cryo_cooler.is_smashed and camp_ref.cryo_cooler.is_installed:
		target = camp_ref.cryo_cooler.global_position
	elif camp_ref.generator != null and camp_ref.generator.is_running and not camp_ref.generator.is_broken:
		target = camp_ref.generator.global_position

	_move_toward_point(target, profile.move_speed * 1.1, delta)
	if global_position.distance_to(target) <= 2.6 and _attack_cooldown <= 0.0:
		_attack_cooldown = 1.6
		anim_adapter.play_action("attack_melee")
		var dmg := profile.melee_damage * (1.8 if profile.taxonomic_group == "Gorilla" else 1.0)
		if knows_cryo and camp_ref.cryo_cooler != null and not camp_ref.cryo_cooler.is_smashed and camp_ref.cryo_cooler.is_installed:
			camp_ref.cryo_cooler.receive_siege_damage(dmg)
		elif camp_ref.generator != null and not camp_ref.generator.is_broken:
			camp_ref.generator.receive_siege_damage(dmg)
		else:
			camp_ref.receive_tent_damage(dmg, active_tactic == "STAB_THROUGH_CANVAS")
		IslandBlackboard.report_combat_outcome(species_id, "ENCOUNTER_CAMP_UNGUARDED", "SILENT_CRYO_RAID", "RAID_SUCCESS", 1.0, true)


func begin_dragging_player(player_node: Node3D) -> void:
	_dragged_player = player_node
	state = AIState.DRAGGING_PLAYER


func _tick_dragging_player(delta: float) -> void:
	if _dragged_player == null or not is_instance_valid(_dragged_player):
		state = AIState.COMBAT_TACTICAL
		return
	anim_adapter.play_action("move_ground")
	_move_toward_point(nest_position, DownedDragSystem.DRAG_SPEED_MPS, delta)


var _flee_report_elapsed: float = 0.0
var _alpha_fled_once: bool = false

func _tick_flee_and_report(delta: float) -> void:
	_flee_report_elapsed += delta
	anim_adapter.play_action("move_ground")
	_move_toward_point(nest_position, profile.sprint_speed * 1.18, delta, is_strictly_arboreal and is_on_canopy)
	if global_position.distance_to(nest_position) <= 4.0 or _flee_report_elapsed >= 8.5:
		_flee_report_elapsed = 0.0
		if not _pending_witness_outcome.is_empty():
			IslandBlackboard.report_combat_outcome(
				species_id,
				str(_pending_witness_outcome["state"]),
				str(_pending_witness_outcome["tactic"]),
				str(_pending_witness_outcome["outcome_type"]),
				float(_pending_witness_outcome["outcome_score"]),
				true
			)
			_pending_witness_outcome.clear()
		state = AIState.PATROL_NATURAL


## Silent Rear Machete Takedown (`Q4.1` & `Q5.1C`): Zero witness = ZERO Provocation & ZERO Weapon Learning,
## ONLY increments local `Troop Paranoia` when missing scout fails to report!
func perform_silent_takedown_death(attacker_pos: Vector3) -> void:
	if state == AIState.DEAD:
		return
	hp = 0.0
	_transition_to_dead_corpse(attacker_pos, true)


func receive_damage(
	amount: float,
	armor_pierce: float,
	weapon_id: String,
	attacker_pos: Vector3,
	emit_feedback: bool = false,
	hit_zone: String = "body"
) -> String:
	if state == AIState.DEAD:
		return "dead"

	# Dropping carried trap on the spot if shot mid-carry (`Q3.3b`)!
	if not carried_disarmed_trap_id.is_empty() and is_inside_tree() and get_tree().current_scene != null:
		var drop_t := WorldItem.new()
		drop_t.item_id = carried_disarmed_trap_id
		drop_t.is_armed_trap = true
		carried_disarmed_trap_id = ""
		get_tree().current_scene.add_child(drop_t)
		drop_t.global_position = global_position + Vector3(0, 0.35, 0)
		drop_t.arm_trap()

	# Locked Q3.9b: Gorilla brow/pectoral light-round resistance (`0.25x`) & corrugated scrap shield (`0.10x` frontal)!
	var effective_mult := lerpf(profile.small_arms_damage_multiplier, 1.0, clampf(armor_pierce, 0.0, 1.0))
	if profile.taxonomic_group == "Gorilla" and armor_pierce < 0.32 and hit_zone == "body":
		effective_mult = minf(effective_mult, 0.25)
	if is_shielded_with_scrap and hit_zone == "body" and armor_pierce < 0.8:
		effective_mult = minf(effective_mult, 0.10)
	if has_scavenged_armor:
		effective_mult *= 0.7

	var feedback_type := "normal"
	var final_damage := amount * effective_mult

	# P4 & DS3-Q12: Deterministic Full-Body Anatomical Hurtboxes (Head/Arms/Legs/Torso/Rear)
	match hit_zone:
		"head":
			_alarm_windup_sec = 0.0
			if profile.taxonomic_group == "Gorilla" and armor_pierce < 0.32:
				final_damage = amount * 0.30
				feedback_type = "armor_glance"
			else:
				final_damage = amount * 3.5
				feedback_type = "headshot"
		"left_arm", "right_arm", "arm":
			arm_crippled = true
			final_damage = amount * effective_mult * 0.85
			_drop_carried_stolen_item()
			is_shielded_with_scrap = false
			has_crafted_blade_spear = false
			feedback_type = "limb_cripple"
			GameState.record_species_behavior_observation(
				species_id,
				"combat_arm",
				"Forelimb hit disarmed held shield/gear and lowered melee strength by 35%.",
				35
			)
		"left_leg", "right_leg", "leg":
			leg_crippled = true
			if proc_rig != null:
				proc_rig.leg_crippled = true
			final_damage = amount * effective_mult * 0.85
			hit_stagger_remaining_sec = maxf(hit_stagger_remaining_sec, 0.45)
			feedback_type = "limb_cripple"
			GameState.record_species_behavior_observation(
				species_id,
				"combat_leg",
				"Leg tendon hit halted momentum and inflicted a -42% permanent limp.",
				35
			)
		"rear":
			final_damage = amount * 1.45
			is_shielded_with_scrap = false
			feedback_type = "weakspot_pierce"
		_:
			if is_shielded_with_scrap and armor_pierce < 0.8:
				feedback_type = "armor_glance"
			elif profile.taxonomic_group == "Gorilla" and armor_pierce < 0.32:
				feedback_type = "armor_glance"
			else:
				feedback_type = "normal"

	# Explosives / heavy buckshot stagger scrap shields (`Q3.9b`)!
	if is_shielded_with_scrap and (weapon_id in ["frag_grenade", "claymore", "wp_launcher"] or (weapon_id in ["pump_shotgun", "auto_shotgun"] and hit_zone != "body")):
		is_shielded_with_scrap = false

	hp -= final_damage
	var emit_kind := feedback_type
	if hp <= 0.0:
		_alarm_windup_sec = 0.0
		_drop_carried_stolen_item()
		emit_kind = "kill_headshot" if hit_zone == "head" and feedback_type == "headshot" else "kill"
	if emit_feedback and is_inside_tree() and has_node("/root/EventBus"):
		get_node("/root/EventBus").hit_feedback.emit(emit_kind)

	var is_quiet_kill_weapon := weapon_id in ["machete", "suppressed_pistol", "marksman_rifle", "tranq_pistol"]

	if hp <= 0.0:
		_transition_to_dead_corpse(attacker_pos, is_quiet_kill_weapon)
		return feedback_type

	# Survived the hit -> provoke local territory cell & apply Far Cry physical hit-stagger (`C3`)!
	if not is_passive_wounded:
		IslandBlackboard.provoke_species(species_id, global_position)
		var away_shot := (global_position - attacker_pos).normalized()
		away_shot.y = 0.0
		var stagger_dur := 0.12 if profile.taxonomic_group == "Gorilla" else 0.22
		apply_hit_stagger(away_shot * (2.2 if profile.taxonomic_group == "Gorilla" else 4.2), stagger_dur)

	if is_passive_wounded:
		AudioDirector.play_cue("wounded_ape_whimper", global_position, 0.55, "PrimateBus")
		return feedback_type

	# Locked Q2.2: Wounded Alpha Escape (`Option A` shy/canopy Alphas flee leaving blood trail & learning ambush!)
	# + Random `30%` Option C Tactical Den Retreat below 25% HP for aggressive Alphas!
	if is_alpha and not is_raid_captain:
		var on_radio_tower_deck := (species_id == "bornean_orangutan" and Vector2(global_position.x + 240.0, global_position.z - 55.0).length() <= 12.0)
		if profile.taxonomic_group in ["Lesser Ape", "Orangutan"] and not is_strictly_arboreal and not _alpha_fled_once and not on_radio_tower_deck and hp <= max_hp * 0.65:
			_alpha_fled_once = true
			_flee_report_elapsed = 0.0
			IslandBlackboard.report_combat_outcome(species_id, active_encounter_context, active_tactic, "INJURY", 0.05, true)
			var flee_dir := (global_position - attacker_pos)
			flee_dir.y = 0.0
			if flee_dir.length_squared() < 0.01:
				flee_dir = Vector3(1, 0, 0)
			flee_dir = flee_dir.normalized()
			var flee_target := global_position + flee_dir * 52.0
			var flat_r := Vector2(flee_target.x, flee_target.z).length()
			if flat_r > 1380.0:
				var clamped := Vector2(flee_target.x, flee_target.z).normalized() * 1380.0
				flee_target.x = clamped.x
				flee_target.z = clamped.y
			if is_inside_tree() and get_tree().current_scene is PelagusIslandBuilder:
				if PelagusIslandBuilder.get_water_depth_at(flee_target.x, flee_target.z) >= 0.45 or PelagusIslandBuilder.get_lava_intensity_at(flee_target.x, flee_target.z) >= 0.38:
					flee_target = global_position - flee_dir * 38.0
					var back_r := Vector2(flee_target.x, flee_target.z).length()
					if back_r > 1380.0:
						var clamped_b := Vector2(flee_target.x, flee_target.z).normalized() * 1380.0
						flee_target.x = clamped_b.x
						flee_target.z = clamped_b.y
				flee_target.y = PelagusIslandBuilder.sample_height(flee_target.x, flee_target.z)
				# Spawn 4 dark-crimson blood-trail discs along the retreat path (RV-05 + RV-33 90s auto-cleanup)
				for ti: int in range(4):
					var t_pos := global_position.lerp(flee_target, float(ti + 1) * 0.2)
					t_pos.y = PelagusIslandBuilder.sample_height(t_pos.x, t_pos.z) + 0.06
					var disc := MeshInstance3D.new()
					var cyl := CylinderMesh.new()
					cyl.top_radius = 0.28
					cyl.bottom_radius = 0.32
					cyl.height = 0.04
					var dmat := StandardMaterial3D.new()
					dmat.albedo_color = Color(0.42, 0.05, 0.04, 1.0)
					dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
					cyl.material = dmat
					disc.mesh = cyl
					get_tree().current_scene.add_child(disc)
					disc.global_position = t_pos
					if disc.is_inside_tree():
						var tw := disc.create_tween()
						tw.tween_interval(85.0)
						tw.tween_property(dmat, "albedo_color:a", 0.0, 5.0)
						tw.tween_callback(disc.queue_free)
			else:
				flee_target.y = global_position.y
			nest_position = flee_target
			state = AIState.FLEE_AND_REPORT_WITNESS
			EventBus.radio_voice_line.emit("SYSTEM", "Wounded %s Alpha is fleeing across the canopy leaving a blood & broken-twig trail!" % profile.display_name, 4.5)
			return feedback_type
		elif hp <= max_hp * 0.25 and not _den_retreat_active and _rng.randf() < 0.30:
			_den_retreat_active = true
			EventBus.radio_voice_line.emit("SYSTEM", "Wounded %s Alpha is retreating to its den with bodyguards!" % profile.display_name, 4.0)

	if not is_alpha and hp <= max_hp * 0.35 and state != AIState.FLEE_AND_REPORT_WITNESS and not is_raid_captain:
		_pending_witness_outcome = {
			"state": active_encounter_context,
			"tactic": active_tactic,
			"outcome_type": "INJURY",
			"outcome_score": 0.1,
		}
		state = AIState.FLEE_AND_REPORT_WITNESS
	elif state in [AIState.PATROL_NATURAL, AIState.TERRITORIAL_WARNING]:
		bluff_charge_testing = false
		var player := _find_player()
		if player != null:
			enter_combat(player)
	return feedback_type


func _transition_to_dead_corpse(attacker_pos: Vector3, was_quiet_kill: bool) -> void:
	state = AIState.DEAD
	is_on_canopy = false
	last_killed_by_tactic = active_tactic
	last_killed_in_context = active_encounter_context
	collision_layer = 2
	collision_mask = 0
	for c: Node in get_children():
		if c is CollisionShape3D:
			var col := c as CollisionShape3D
			var box := BoxShape3D.new()
			var gx: float = profile.greybox_scale.x if profile != null else 0.7
			var gy: float = profile.greybox_scale.y if profile != null else 1.0
			box.size = Vector3(maxf(0.75, gx * 1.15), 0.52, maxf(1.15, gy * 1.15))
			col.shape = box
			col.position = Vector3(0.0, 0.28, 0.0)
	if visual_anchor != null:
		visual_anchor.rotation_degrees.x = 90.0
		visual_anchor.position.y = 0.25
	anim_adapter.play_action("die")
	GameState.record_primate_kill(is_alpha, species_id)

	# Notify DynamicWildlifeDirector (depletes living pool & stacks Alpha Fury if farming regulars — Q1.1!)
	if is_inside_tree() and get_tree().current_scene is PelagusIslandBuilder:
		var wd := (get_tree().current_scene as PelagusIslandBuilder).wildlife_director
		if wd != null:
			wd.record_permanent_kill(self)

	# Siamang Mated-Pair Heartbreak Trigger (`Q3.1b`)!
	if species_id == "siamang" and mate_partner != null and is_instance_valid(mate_partner) and mate_partner.state != AIState.DEAD:
		mate_partner.mate_grief_active = true
		AudioDirector.play_cue("siamang_grief_wail", mate_partner.global_position, 0.95, "Master")
		EventBus.radio_voice_line.emit("SYSTEM", "The Siamang's lifelong mate let out a raw grief wail from the canopy — it's shadowing you!", 4.8)

	var witnesses_alerted := _notify_nearby_troop_witnesses(attacker_pos, was_quiet_kill)
	if not is_passive_wounded:
		if was_quiet_kill and witnesses_alerted == 0:
			# Locked Q4.1: Zero-witness stealth kill -> ZERO Direct Provocation & ZERO Weapon Learning!
			# Only increments local `Troop Paranoia` as missing member fails to check back in!
			IslandBlackboard.add_troop_paranoia_at(global_position, 0.24, "missing_member")
		else:
			IslandBlackboard.provoke_species(species_id, global_position)

	if is_passive_wounded and GameState.tier4_arsenal_unlocked and not GameState.clean_sweep_completed:
		var survivors: int = 0
		for s: Node in get_tree().get_nodes_in_group("passive_sanctuary_apes"):
			if s is PrimateAgent and (s as PrimateAgent).state != AIState.DEAD:
				survivors += 1
		if survivors == 0:
			GameState.clean_sweep_completed = true
			EventBus.radio_voice_line.emit("VOICE", "Protocol Clean Sweep confirmed. Zero heat signatures left inside Sanctuary Caves. Board the East LZ chopper for payout.", 6.5)


func can_player_drag_corpse() -> bool:
	return state == AIState.DEAD and not corpse_incinerated and profile.taxonomic_group != "Gorilla" and (not is_alpha or sample_extracted)


## Locked Q4.2: Burning a dead corpse awards +$25 ("Vector Sterilized"), erases forensic weapon signature,
## and sends up a 140m smoke/scent plume that draws curious/paranoid patrols to investigate!
func incinerate_corpse() -> bool:
	if state != AIState.DEAD or corpse_incinerated:
		return false
	if is_alpha and not sample_extracted:
		return false # Never destroy an unextracted Alpha sample!
	corpse_incinerated = true
	corpse_inspected_by_troop = true
	corpse_concealment = 1.0
	AudioDirector.play_cue("corpse_sizzle", global_position, 0.65)
	GameState.record_corpse_sterilization()
	IslandBlackboard.add_troop_paranoia_at(global_position, 0.18, "burning_corpse_smoke")

	# Attract patrols within 140m to investigate the smoke plume (`Q4.2`)!
	if is_inside_tree():
		for n: Node in get_tree().get_nodes_in_group("primates"):
			if n is PrimateAgent:
				var pat: PrimateAgent = n
				if pat.state == AIState.PATROL_NATURAL and pat.global_position.distance_to(global_position) <= 140.0:
					pat._patrol_target = global_position
		if not DisplayServer.get_name().to_lower().contains("headless") and get_tree().current_scene != null:
			var smoke := MeshInstance3D.new()
			var scyl := CylinderMesh.new()
			scyl.top_radius = 1.4
			scyl.bottom_radius = 0.45
			scyl.height = 9.0
			var sm := StandardMaterial3D.new()
			sm.albedo_color = Color(0.12, 0.12, 0.13, 0.55)
			sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			scyl.material = sm
			smoke.mesh = scyl
			get_tree().current_scene.add_child(smoke)
			smoke.global_position = global_position + Vector3(0, 4.5, 0)
			var tw := smoke.create_tween()
			tw.tween_interval(8.0)
			tw.tween_callback(smoke.queue_free)

	queue_free()
	return true


func receive_non_lethal_disruptor(tool_id: String, source_pos: Vector3) -> Dictionary:
	# Tapanuli learns mud thermal camo after witnessing Thermal/Flare usage (`Q3.5b`)!
	if species_id == "tapanuli_orangutan" and tool_id == "flare_gun":
		is_mud_masked = true
	var resp := IslandBlackboard.register_non_lethal_disruptor(species_id, tool_id, source_pos)
	if bool(resp["lock_on_source"]):
		state = AIState.COMBAT_TACTICAL
		active_tactic = "PIN_AND_FLANK"
		_patrol_target = source_pos
	elif not bool(resp["ignore_disruptor"]):
		stun_remaining_sec = 2.5 * float(resp["effectiveness"])
		state = AIState.STUNNED
	return resp


func extract_alpha_sample() -> Dictionary:
	if state != AIState.DEAD or not is_alpha or sample_extracted or is_raid_captain:
		return {}
	sample_extracted = true
	return {
		"sample_number": profile.sample_number,
		"species_id": species_id,
	}


func get_interact_prompt() -> String:
	if state == AIState.DEAD:
		if is_alpha and not is_raid_captain and not sample_extracted:
			return "[X] Extract Sample #%02d (%s — %s)" % [profile.sample_number, profile.display_name, profile.alpha_codename]
		if can_player_drag_corpse():
			return "[E] Drag Corpse to Hide in Ferns/Water  |  Burn with Flare (+$25 Sterilize)"
	return ""


func get_binocular_readout() -> String:
	if is_passive_wounded:
		return "%s [WOUNDED NON-COMBATANT] — Bandaging injured troop mate with stolen gauze. ZERO signs of Strain-09!" % profile.display_name
	if GameState.eradication_hud_revealed:
		var status := "Wounded / Fleeing" if state == AIState.FLEE_AND_REPORT_WITNESS else ("Foraging Calmly" if state == AIState.PATROL_NATURAL else "Defending Territory")
		return "%s — HEALTHY (NO PATHOGEN DETECTED) | %s" % [profile.display_name, status]
	var local_paranoia := IslandBlackboard.get_paranoia_at(global_position)
	if state == AIState.PATROL_NATURAL and local_paranoia >= 0.32:
		return "%s — [VOICE]: Hyper-vigilant pack paranoia & twitching! Stage-3 Strain-09 cortical decay!" % profile.display_name
	match state:
		AIState.PATROL_NATURAL:
			if species_id == "eastern_mountain_gorilla" and is_alpha:
				return "%s [APEX TITAN] — Calmly tending troop in sulfur mist (Humble, non-aggressive unless provoked)" % profile.display_name
			return "%s — Baseline Grooming/Foraging (Monitor for Strain-09)" % profile.display_name
		AIState.TERRITORIAL_WARNING:
			return "%s — [VOICE]: Mandibular twitch & territorial aggression! Stage-2 Strain-09!" % profile.display_name
		_:
			return "%s — [VOICE]: Hyper-aggressive viral carrier — Neutralize!" % profile.display_name


func _throw_hazard_projectile(target_pos: Vector3, is_explosive: bool) -> void:
	var proj := WorldItem.new()
	proj.item_id = "frag_grenade" if is_explosive else "road_flare"
	proj.is_live_thrown = true
	get_tree().current_scene.add_child(proj)
	proj.global_position = global_position + Vector3(0.0, 1.5, 0.0)
	var arc_vel := (target_pos - global_position).normalized() * 14.0 + Vector3.UP * 5.0
	proj.apply_central_impulse(arc_vel)


func _rally_nearby_primates(player: Node3D, radius: float) -> void:
	for node: Node in get_tree().get_nodes_in_group("primates"):
		if node != self and node is PrimateAgent:
			var other: PrimateAgent = node as PrimateAgent
			if other.state not in [AIState.PATROL_NATURAL, AIState.INVESTIGATE_SOUND]:
				continue
			var d := other.global_position.distance_to(global_position)
			if other.is_alpha:
				# DS3-Q2-A: Alarm calls draw the Alpha only if already materialized <140m AND local sighting/corpse confirmed
				if d <= 140.0 and (IslandBlackboard.is_species_provoked_at(other.species_id, global_position) or other.detection_meter >= 0.5):
					IslandBlackboard.provoke_species(other.species_id, other.global_position)
					other.enter_combat(player)
			elif d <= radius:
				IslandBlackboard.provoke_species(other.species_id, other.global_position)
				other.enter_combat(player)


func _rally_same_species_troop(player: Node3D, radius: float) -> void:
	for node: Node in get_tree().get_nodes_in_group("primates"):
		if node != self and node is PrimateAgent:
			var m: PrimateAgent = node
			if m.species_id == species_id and m.state in [AIState.PATROL_NATURAL, AIState.TERRITORIAL_WARNING] and m.global_position.distance_to(global_position) <= radius:
				m.state = AIState.COMBAT_TACTICAL
				m.active_tactic = "SWARM_COHESION" if (m.get_instance_id() % 3 != 0) else "COMMS_JAM_FLASHLIGHT"


func _count_nearby_allies(radius: float) -> int:
	var cnt: int = 0
	for node: Node in get_tree().get_nodes_in_group("primates"):
		if node != self and node is PrimateAgent:
			var m: PrimateAgent = node
			if m.state != AIState.DEAD and not m.is_passive_wounded and m.global_position.distance_to(global_position) <= radius:
				cnt += 1
	return cnt


func _perform_melee_attack(player: Node3D) -> void:
	if player == null:
		return
	if player is PlayerController:
		var pc := player as PlayerController
		if (pc.trauma != null and pc.trauma.is_dead) or pc.respawn_grace_sec > 0.0:
			return
	if absf(global_position.y - player.global_position.y) > 2.2:
		return
	if is_inside_tree() and get_world_3d() != null:
		var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0.0, 0.75, 0.0), player.global_position + Vector3(0.0, 0.95, 0.0))
		q.exclude = [get_rid()]
		q.collision_mask = 1
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty() and hit["collider"] != player:
			return
	_attack_cooldown = 1.30
	anim_adapter.play_action("attack_melee")

	# Locked Q3.7b: Common Chimpanzee leap-grapple at `<10%` player stamina triggers 1.2s Weapon-Retention Struggle!
	if species_id == "common_chimpanzee" and player is PlayerController:
		(player as PlayerController).try_trigger_chimp_weapon_wrestle(self)

	var atk_type := "gorilla_ram" if (profile.can_ram_player and not leg_crippled) else ("spear_stab" if (species_id == "western_chimpanzee" or has_crafted_blade_spear) else "chimp_bite")
	var impulse := Vector3.ZERO
	if profile.can_ram_player and not leg_crippled:
		var push_dir := (player.global_position - global_position).normalized()
		impulse = push_dir * profile.ram_impulse + Vector3.UP * 4.5
	var arm_mult := 0.65 if arm_crippled else 1.0
	var dmg := profile.melee_damage * get_ferocity_multiplier() * arm_mult
	if player.has_method("receive_primate_attack"):
		player.receive_primate_attack(dmg, atk_type, impulse, global_position)
	IslandBlackboard.report_combat_outcome(species_id, active_encounter_context, active_tactic, "RAID_SUCCESS", 0.9, true)


func _notify_nearby_troop_witnesses(attacker_pos: Vector3, require_los_for_quiet_kill: bool = false) -> int:
	# Pure defensive camp-ring survival (<=40m of camp while hostiles threaten <=55m) skips global weapon-learning pollution!
	if IslandBlackboard.is_camp_defense_engagement(attacker_pos):
		return 0
	var alerted: int = 0
	for node: Node in get_tree().get_nodes_in_group("primates"):
		if node == self or not (node is PrimateAgent):
			continue
		var mate: PrimateAgent = node
		if mate.state != AIState.DEAD and not mate.is_passive_wounded and mate.species_id == species_id:
			var dist := mate.global_position.distance_to(global_position)
			var detect_r := 16.0 if require_los_for_quiet_kill else 28.0
			if dist <= detect_r:
				if require_los_for_quiet_kill and is_inside_tree() and get_world_3d() != null:
					var q := PhysicsRayQueryParameters3D.create(mate.global_position + Vector3(0, 1.0, 0), global_position + Vector3(0, 0.7, 0))
					q.exclude = [mate.get_rid(), get_rid()]
					q.collision_mask = 1
					if not get_world_3d().direct_space_state.intersect_ray(q).is_empty():
						continue
				alerted += 1
				mate._pending_witness_outcome = {
					"state": last_killed_in_context,
					"tactic": last_killed_by_tactic,
					"outcome_type": "CASUALTY",
					"outcome_score": 0.0,
				}
				mate.state = AIState.FLEE_AND_REPORT_WITNESS
	return alerted


func _check_dead_troop_corpses(local_paranoia: float) -> void:
	for node: Node in get_tree().get_nodes_in_group("primates"):
		if node == self or not (node is PrimateAgent):
			continue
		var dead_mate: PrimateAgent = node
		if dead_mate.state == AIState.DEAD and dead_mate.species_id == species_id and not dead_mate.corpse_inspected_by_troop:
			if dead_mate.corpse_concealment >= 0.98:
				continue # Sunk in deep water or incinerated -> never found!
			# Hidden in ferns (`0.85` concealment): only noticed at very close range when high Paranoia drives brush searches (`Q4.2`)!
			var spot_r := 8.5 * (1.0 - dead_mate.corpse_concealment) + (2.8 * local_paranoia if dead_mate.corpse_concealment > 0.0 else 0.0)
			if dead_mate.global_position.distance_to(global_position) <= spot_r:
				dead_mate.corpse_inspected_by_troop = true
				IslandBlackboard.add_troop_paranoia_at(global_position, 0.28, "discovered_corpse")
				IslandBlackboard.report_combat_outcome(
					species_id,
					dead_mate.last_killed_in_context,
					dead_mate.last_killed_by_tactic,
					"CASUALTY",
					0.0,
					true
				)


func _begin_canopy_route(target_pos: Vector3) -> void:
	if canopy_graph_ref == null:
		return
	if canopy_graph_ref.find_nearest_point_within(global_position, 18.0).is_empty():
		is_on_canopy = false
		return
	var path := canopy_graph_ref.get_canopy_path(global_position, target_pos)
	if not path.is_empty():
		_canopy_path = path
		_canopy_idx = 0
		_canopy_trunk_target = Vector3(path[0].x, global_position.y, path[0].z)
		_canopy_leap_u = 0.0
		_canopy_leap_start = path[0]
		if canopy_graph_ref.has_support_near(global_position, 2.5) and global_position.y >= path[0].y - 1.5:
			_canopy_climbing_trunk = false
			_canopy_leap_start = global_position
			is_on_canopy = true
		else:
			_canopy_climbing_trunk = true
			is_on_canopy = false


func _tick_canopy_movement(delta: float, _player: Node3D) -> void:
	if canopy_graph_ref == null:
		is_on_canopy = false
		_canopy_climbing_trunk = false
		_canopy_path = PackedVector3Array()
		return
	anim_adapter.play_action("climb_canopy")
	if _canopy_climbing_trunk:
		if _canopy_path.is_empty():
			_canopy_climbing_trunk = false
			is_on_canopy = false
			return
		var horiz_dist := Vector2(global_position.x - _canopy_trunk_target.x, global_position.z - _canopy_trunk_target.z).length()
		if horiz_dist > 1.5:
			is_on_canopy = false
			_move_toward_point(_canopy_trunk_target, profile.sprint_speed, delta, false)
		else:
			is_on_canopy = true
			velocity.x = 0.0
			velocity.z = 0.0
			var climb_spd := profile.move_speed * (0.60 if arm_crippled else 1.2)
			velocity.y = climb_spd
			if global_position.y >= _canopy_path[0].y - 0.6:
				_canopy_climbing_trunk = false
				_canopy_leap_start = global_position
				_canopy_leap_u = 0.0
		return

	# Fixes Flaw A7 + RV-29: Realistic Parabolic Branch-to-Branch Leaps strictly along <= 18.0m CanopyGraph edges!
	if _canopy_idx < _canopy_path.size():
		var wp := _canopy_path[_canopy_idx]
		var edge_dist := _canopy_leap_start.distance_to(wp)
		if edge_dist > 18.0:
			is_on_canopy = false
			_canopy_path = PackedVector3Array()
			velocity.y = 0.0
			return
		var span := maxf(1.0, edge_dist)
		_canopy_leap_u = minf(1.0, _canopy_leap_u + (profile.sprint_speed * delta) / span)
		var base_pt := _canopy_leap_start.lerp(wp, _canopy_leap_u)
		base_pt.y += sin(_canopy_leap_u * PI) * minf(2.4, span * 0.16)
		# Wall-clip guard: abort parabolic leap cleanly if a cliff/landmark StaticBody3D blocks the arc!
		if is_inside_tree() and get_world_3d() != null and get_world_3d().direct_space_state != null and global_position.distance_squared_to(base_pt) > 0.002:
			var lq := PhysicsRayQueryParameters3D.create(global_position, base_pt, 1)
			lq.exclude = [get_rid()]
			var lhit := get_world_3d().direct_space_state.intersect_ray(lq)
			if not lhit.is_empty() and lhit["collider"] is StaticBody3D:
				is_on_canopy = false
				_canopy_path = PackedVector3Array()
				velocity = Vector3.ZERO
				return
		velocity = (base_pt - global_position) / maxf(0.008, delta)
		if _canopy_leap_u >= 0.99 or global_position.distance_to(wp) < 1.1:
			if is_inside_tree() and get_tree().current_scene != null and get_tree().current_scene.has_method("notify_canopy_branch_landing"):
				get_tree().current_scene.notify_canopy_branch_landing(wp)
			_canopy_leap_start = wp
			_canopy_leap_u = 0.0
			_canopy_idx += 1
			if _canopy_idx >= _canopy_path.size():
				is_on_canopy = (is_strictly_arboreal and canopy_graph_ref.has_support_near(global_position, 2.8))
				velocity.y = 0.0
	else:
		is_on_canopy = (is_strictly_arboreal and canopy_graph_ref.has_support_near(global_position, 2.8))


func _infer_encounter_context(player: Node3D) -> String:
	if camp_ref != null and player.global_position.distance_to(camp_ref.global_position) < 6.0:
		return "ENCOUNTER_TENT_DOORWAY"
	if GameState.is_night():
		return "ENCOUNTER_NIGHT_CAMP"
	if player.global_position.y - global_position.y > 3.0:
		return "ENCOUNTER_HIGH_GROUND"
	return "ENCOUNTER_OPEN_FIELD"


func _move_toward_point(target: Vector3, speed: float, delta: float, include_y: bool = false) -> void:
	var diff := target - global_position
	if not include_y:
		diff.y = 0.0
	if diff.length_squared() < 0.04:
		velocity.x = 0.0
		velocity.z = 0.0
		return
	var dir := diff.normalized()
	var effective_speed := speed * (0.58 if leg_crippled else 1.0)

	# O1: Trunk/boulder dual-whisker steering & anti-stall sidestep
	if not include_y and not is_on_canopy and is_inside_tree() and get_world_3d() != null:
		var space := get_world_3d().direct_space_state
		var origin := global_position + Vector3(0.0, 0.75, 0.0)
		var left_dir := dir.rotated(Vector3.UP, deg_to_rad(28.0))
		var right_dir := dir.rotated(Vector3.UP, deg_to_rad(-28.0))
		var ql := PhysicsRayQueryParameters3D.create(origin, origin + left_dir * 2.4)
		ql.exclude = [get_rid()]
		ql.collision_mask = 1
		var hl := space.intersect_ray(ql)
		var qr := PhysicsRayQueryParameters3D.create(origin, origin + right_dir * 2.4)
		qr.exclude = [get_rid()]
		qr.collision_mask = 1
		var hr := space.intersect_ray(qr)
		var hl_solid := (not hl.is_empty() and hl["collider"] is StaticBody3D and not str((hl["collider"] as Node).name).contains("Terrain"))
		var hr_solid := (not hr.is_empty() and hr["collider"] is StaticBody3D and not str((hr["collider"] as Node).name).contains("Terrain"))
		if hl_solid and not hr_solid:
			dir = dir.rotated(Vector3.UP, deg_to_rad(-42.0))
		elif hr_solid and not hl_solid:
			dir = dir.rotated(Vector3.UP, deg_to_rad(42.0))
		elif hl_solid and hr_solid:
			dir = dir.rotated(Vector3.UP, _sidestep_dir * deg_to_rad(75.0))
		if global_position.distance_to(_last_progress_pos) < 0.25 * delta:
			_stuck_timer += delta
			if _stuck_timer >= 1.2:
				_sidestep_dir = -_sidestep_dir
				_stuck_timer = 0.0
				dir = dir.rotated(Vector3.UP, _sidestep_dir * deg_to_rad(82.0))
		else:
			_stuck_timer = maxf(0.0, _stuck_timer - delta)
			_last_progress_pos = global_position

	# Locked Q5.4: Biologically accurate Great Ape non-swimming!
	# Chimps & Gorillas STOP on the bank before deep water (`>0.65m`), hurling rocks/spears instead of swimming;
	# Bonobos & Orangutans wade confidently up to `<1.05m` marsh water!
	if not include_y and not is_on_canopy and is_inside_tree() and get_tree().current_scene is PelagusIslandBuilder:
		# Pelagus 2.0 Environmental Lava Hazard Intelligence: skirt molten lava channels or halt at rim!
		var probe := global_position + dir * 2.4
		if PelagusIslandBuilder.get_lava_intensity_at(probe.x, probe.z) >= 0.44:
			var left_l := dir.rotated(Vector3.UP, deg_to_rad(68.0))
			var right_l := dir.rotated(Vector3.UP, deg_to_rad(-68.0))
			var p_left := global_position + left_l * 2.6
			var p_right := global_position + right_l * 2.6
			if PelagusIslandBuilder.get_lava_intensity_at(p_left.x, p_left.z) < 0.36:
				dir = left_l
				probe = p_left
			elif PelagusIslandBuilder.get_lava_intensity_at(p_right.x, p_right.z) < 0.36:
				dir = right_l
				probe = p_right
			else:
				velocity.x = 0.0
				velocity.z = 0.0
				return
		# Apply molten trench burn if physically forced/knocked into open magma (not on basalt bridge >0.65m above trench)
		var here_lava := PelagusIslandBuilder.get_lava_intensity_at(global_position.x, global_position.z)
		if here_lava >= 0.58 and global_position.y <= PelagusIslandBuilder.sample_height(global_position.x, global_position.z) + 0.58:
			receive_damage(26.0 * here_lava * delta, 1.0, "lava_hazard", global_position, false)

		var next_depth := PelagusIslandBuilder.get_water_depth_at(probe.x, probe.z)
		var max_wade := 1.05 if (species_id == "bonobo" or profile.taxonomic_group == "Orangutan") else 0.60
		if next_depth > max_wade:
			velocity.x = 0.0
			velocity.z = 0.0
			anim_adapter.play_action("territorial_threat")
			var p := _find_player()
			if p != null and state == AIState.COMBAT_TACTICAL and _special_cooldown <= 0.0 and global_position.distance_to(p.global_position) <= 22.0:
				_special_cooldown = 3.8
				if species_id == "western_chimpanzee":
					_try_throw_western_chimp_spear(p)
				else:
					_throw_non_explosive_deterrent_debris(p)
			return

	velocity.x = dir.x * effective_speed
	velocity.z = dir.z * effective_speed
	if include_y:
		velocity.y = dir.y * effective_speed


func _is_locally_provoked() -> bool:
	if is_inside_tree() and get_tree().current_scene is PelagusIslandBuilder:
		return IslandBlackboard.is_species_provoked_at(species_id, global_position) or alerted_by_courier
	return IslandBlackboard.is_species_provoked(species_id)


func _find_player() -> Node3D:
	if _cached_player != null and is_instance_valid(_cached_player) and _player_cache_timer > 0.0:
		return _cached_player
	_player_cache_timer = 0.6
	var players := get_tree().get_nodes_in_group("player")
	_cached_player = players[0] if not players.is_empty() else null
	return _cached_player


func _find_nearest_stealable_item(max_dist: float) -> WorldItem:
	var best: WorldItem = null
	var best_d := max_dist
	for n: Node in get_tree().get_nodes_in_group("stealable_items"):
		if n is WorldItem and not n.is_live_thrown and not n.is_armed_trap and (n.profile == null or n.profile.stealable_by_apes):
			var d := global_position.distance_to(n.global_position)
			if d < best_d:
				best_d = d
				best = n
	return best


func _find_nearest_armed_trap(max_dist: float) -> WorldItem:
	var best: WorldItem = null
	var best_d := max_dist
	for n: Node in get_tree().get_nodes_in_group("world_items"):
		if n is WorldItem and n.is_armed_trap and not n.trap_targets_player:
			var d := global_position.distance_to(n.global_position)
			if d < best_d:
				best_d = d
				best = n
	return best


func _update_debug_text() -> void:
	if debug_label == null or not debug_label.visible:
		return
	var state_names := ["PATROL", "WARN", "INVESTIGATE", "COMBAT", "GO_STEAL", "STEAL", "RAID", "WITNESS", "DRAG", "STUN", "DEAD"]
	var tier := IslandBlackboard.get_awareness_tier(species_id)
	var prefix := "[RAID CAPTAIN] " if is_raid_captain else ("[ALPHA F%d] " % alpha_fury_stacks if is_alpha else "")
	debug_label.text = "%s%s [T+%d | %s]\n%s | %s\nHP: %.0f%s%s" % [
		prefix,
		profile.display_name,
		tier,
		chaos_role,
		state_names[int(state)],
		active_tactic,
		maxf(0.0, hp),
		" | MUD_MASK" if is_mud_masked else "",
		" | SCRAP_SHIELD" if is_shielded_with_scrap else "",
	]
