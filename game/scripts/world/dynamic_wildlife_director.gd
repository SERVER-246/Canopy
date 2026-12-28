class_name DynamicWildlifeDirector
extends Node3D

## Minecraft-Style Player-Bubble Primate Spawner, Clump Chaos Role Manager & Earned Alpha Tracker
## (Locked Questionnaire Section 1 `Q1.1–Q1.5` & Section 2 `Q2.1–Q2.3`).
##
## Core Rules:
## 1) Tight Jungle Spawn Ring (`45m–110m` hidden out of camera sightlines) & Recycle Despawn (`>160m`):
##    - Despawning unkilled apes returns them to `biome_living_pool`; ONLY actual kills deplete island pools!
##    - Exceptions to despawn: Alphas (permanent!), Silent Raiders, Sample 9 Siege waves, Mourning-Drag carriers,
##      and passive Sanctuary Cave wounded apes.
## 2) High-Density Troop Clumps (`20–25` ambient in `5–7` clumps; `30–35` under gunfire/heat) split into:
##    - `combatant` (~50%), `deserter_courier` (~20% flees to alert camp/neighbors), `chaos_runner` (~30% panicked chaos).
## 3) Hybrid Camp Buffer (`Q1.3`): `50m` primary exclusion + rare (`15%`, 6-min cooldown) `25m` curious scavenger
##    spawn ONLY when Generator is OFF and player is `>120m` away or resting.
## 4) Earned Permanent Alphas (`Q2.1–Q2.3`): Zero Day-1 Alphas outside camp; hunted via BOTH 3-Clue Ground Trails
##    AND periodic `65s` Acoustic Calls + Binocular Triangulation in True Open-World order.
## 5) Alpha Fury (`Q1.1`): Farming regular apes while a biome's Alpha is active stacks `+8% HP / +6% Ferocity`
##    on the Alpha until it actively hunts the player!
## 6) Dead Alpha Mourning-Drag (`>180s`) & 1-Cycle (`1,440s` / `24m`) `+1/+2` Replacement Alpha (`Q1.5`).

const SPAWN_MIN_RADIUS_M: float = 45.0
const SPAWN_MAX_RADIUS_M: float = 110.0
const DESPAWN_RADIUS_M: float = 160.0
const CAMP_EXCLUSION_PRIMARY_M: float = 50.0
const CAMP_SCAVENGER_EDGE_M: float = 25.0
const AMBIENT_TARGET_POP: int = 22    # 20-25 ambient window
const HEAT_SURGE_TARGET_POP: int = 32 # 30-35 gunfire/heat window
const CORPSE_DESPAWN_SEC: float = 300.0
const ALPHA_MOURNING_DRAG_SEC: float = 180.0
const ALPHA_REPLACEMENT_EXPIRY_SEC: float = 1440.0 # 1 full 24-min Day/Night cycle (DS3-Q5-B)!

## Natural biome habitat anchors for Alphas once tracked or approached via acoustic triangulation (never right on camp!)
const ALPHA_LAIR_ANCHORS: Dictionary = {
	"siamang": Vector3(-58.0, 0.0, 305.0),
	"white_cheeked_gibbon": Vector3(68.0, 0.0, 295.0),
	"bornean_orangutan": Vector3(-240.0, 14.3, 55.0), # Top of 16m Marsh Radio Tower!
	"sumatran_orangutan": Vector3(-135.0, 12.0, 118.0), # High Strangler-Fig Crown on dry east dam bank!
	"bonobo": Vector3(-156.0, 0.0, 178.0),              # Flooded Marsh South Overlook Dry Bank!
	"common_chimpanzee": Vector3(118.0, 0.0, -48.0),
	"western_chimpanzee": Vector3(210.0, 0.0, -60.0),  # Deep inside Dark Limestone Cave!
	"tapanuli_orangutan": Vector3(-26.0, 0.0, -298.0), # Overlooking Highland Rope Bridge!
	"western_lowland_gorilla": Vector3(-112.0, 0.0, -246.0),
	"eastern_mountain_gorilla": Vector3(0.0, 0.0, -426.0), # Volcanic Caldera Sulfur Mist!
}

const BIOME_AMBIENT_SPECIES: Dictionary = {
	1: ["siamang", "white_cheeked_gibbon", "common_chimpanzee"],
	2: ["bonobo", "bornean_orangutan", "sumatran_orangutan"],
	3: ["common_chimpanzee", "western_chimpanzee"],
	4: ["tapanuli_orangutan", "western_lowland_gorilla", "common_chimpanzee"],
	5: ["eastern_mountain_gorilla", "western_lowland_gorilla"],
}

var island_ref: Node = null
var player_ref: PlayerController = null
var camp_ref: ForwardCamp = null
var canopy_graph_ref: CanopyGraph = null

## Living unkilled population pool per biome (`1..5`). Despawning recycles back in; ONLY kills subtract!
var biome_living_pool: Dictionary = {1: 48, 2: 52, 3: 50, 4: 44, 5: 28}
var active_alphas: Dictionary = {} ## species_id -> PrimateAgent (permanent once spawned!)
var spawned_clue_props: Dictionary = {} ## species_id -> Array[SectorInteractable]
var spawned_behavior_clues: Dictionary = {} ## species_id -> SectorInteractable (Q20 Field Research clues)
var tracked_compass_arcs: Dictionary = {} ## species_id -> {pos: Vector3, stage: int}

var _tick_timer: float = 0.0
var _acoustic_call_timer: float = 22.0
var _scavenger_cooldown_sec: float = 120.0
var _loiter_fury_timer: float = 0.0
var _recent_gunfire_boost_sec: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	name = "DynamicWildlifeDirector"
	add_to_group("wildlife_director")
	_rng.randomize()
	EventBus.alpha_clue_inspected.connect(_on_alpha_clue_inspected)
	EventBus.audio_cue_requested.connect(_on_audio_cue_requested)


func initialize_open_world_ecosystem() -> void:
	var total_pool: int = 0
	for b: int in biome_living_pool.keys():
		total_pool += int(biome_living_pool[b])
	GameState.estimated_island_population = total_pool + 10

	# Spawn 3-Clue Tracking Trails across biomes (ZERO fixed Day-1 Alphas sitting outside camp!)
	for sp_id: String in SpeciesRegistry.CANON_IDS:
		if not GameState.has_secured_species_sample(sp_id):
			_spawn_clues_for_species(sp_id)

	# Seed initial Minecraft-style ambient clumps around Beachhead (`45m–110m`, strictly outside `50m` Camp Buffer & camera LOS!)
	if player_ref != null:
		populate_bubble_immediately(player_ref.global_position)


func _physics_process(delta: float) -> void:
	if player_ref == null or not is_inside_tree():
		return
	_scavenger_cooldown_sec = maxf(0.0, _scavenger_cooldown_sec - delta)
	_recent_gunfire_boost_sec = maxf(0.0, _recent_gunfire_boost_sec - delta)

	_acoustic_call_timer -= delta
	if _acoustic_call_timer <= 0.0:
		_acoustic_call_timer = _rng.randf_range(58.0, 82.0)
		emit_biome_alpha_acoustic_call()

	# Alpha Fury loiter timer (`Q1.1`): if an Alpha is active in current biome & player loiters 3m without engaging it!
	_loiter_fury_timer += delta
	if _loiter_fury_timer >= 180.0:
		_loiter_fury_timer = 0.0
		_apply_biome_alpha_fury_tick(player_ref.global_position)

	_tick_timer += delta
	if _tick_timer >= 1.15:
		var dt := _tick_timer
		_tick_timer = 0.0
		step_ecosystem_bubble(dt)


func _on_audio_cue_requested(cue_id: String, world_pos: Vector3, loudness: float) -> void:
	# P1 / Q1-A: Surge target population ONLY on sustained clustered gunfire (>=3 shots in 25s) or explosions!
	if (cue_id in ["grenade_explosion"] or (loudness >= 0.72 and IslandBlackboard.recent_gunshots.size() >= 3)) and player_ref != null and player_ref.global_position.distance_to(world_pos) <= 95.0:
		_recent_gunfire_boost_sec = 32.0


## Immediately populates the `45m–110m` bubble up to ambient target (used at startup & teleport tests).
func populate_bubble_immediately(center_pos: Vector3) -> int:
	var spawned_total: int = 0
	var safety: int = 0
	while _count_active_ambient_bubble_apes(center_pos) < AMBIENT_TARGET_POP and safety < 8:
		safety += 1
		spawned_total += _spawn_one_jungle_clump(center_pos, false)
	return spawned_total


func step_ecosystem_bubble(delta_sec: float) -> void:
	var p_pos := player_ref.global_position

	# 1) Recycle distant unkilled ambient apes (`>160m`) back into their biome pool + manage corpses & Mourning Drag!
	_recycle_distant_and_step_corpses(p_pos, delta_sec)

	# 2) Check Acoustic / Proximity Alpha Discovery (`Q2.1` Option C: approaching within 98m of an Alpha's hidden territory spawns it permanently!)
	_check_proximity_alpha_materialization(p_pos)

	# 3) Maintain dynamic `20–25` ambient (`30–35` gunfire/Blood Eclipse surge) clump population in `45m–110m` ring!
	var high_heat := IslandBlackboard.base_heat >= 25.0 or _recent_gunfire_boost_sec > 0.0
	var base_target := HEAT_SURGE_TARGET_POP if high_heat else AMBIENT_TARGET_POP
	if GameState.is_night() and GameState.get_moon_phase_id() == GameState.MOON_PHASE_BLOOD:
		base_target += 6
	var coop_target := SessionAuthority.get_scaled_troop_count(base_target) if has_node("/root/SessionAuthority") else base_target
	var current_bubble := _count_active_ambient_bubble_apes(p_pos)
	if current_bubble < coop_target - 3:
		_spawn_one_jungle_clump(p_pos, high_heat)

	# 4) Hybrid Camp Curious Scavenger Check (`Q1.3` Option B — rare 15% roll ONLY when Generator OFF & player >120m away or resting!)
	if camp_ref != null and _scavenger_cooldown_sec <= 0.0:
		var gen_off := camp_ref.generator == null or not camp_ref.generator.is_running or camp_ref.generator.is_broken
		var player_away_or_asleep := p_pos.distance_to(camp_ref.global_position) > 120.0 or GameState.is_resting
		if gen_off and player_away_or_asleep:
			_scavenger_cooldown_sec = 360.0 # 6-minute minimum cooldown so player is NEVER spammed!
			if _rng.randf() < 0.15:
				_spawn_curious_camp_edge_scavengers()


func _recycle_distant_and_step_corpses(player_pos: Vector3, delta_sec: float) -> void:
	for n: Node in get_tree().get_nodes_in_group("primates"):
		if not (n is PrimateAgent):
			continue
		var ape: PrimateAgent = n
		if ape.is_passive_wounded:
			continue

		if ape.state == PrimateAgent.AIState.DEAD:
			ape.dead_elapsed_sec += delta_sec
			if ape.is_alpha and not ape.is_raid_captain:
				if ape.sample_extracted:
					if ape.dead_elapsed_sec >= CORPSE_DESPAWN_SEC:
						active_alphas.erase(ape.species_id)
						ape.queue_free()
				else:
					# Locked Q1.5: >3 min unextracted -> troop drags Alpha corpse to Mourning Nest!
					if not ape.mourning_drag_completed and ape.dead_elapsed_sec >= ALPHA_MOURNING_DRAG_SEC:
						_execute_alpha_mourning_drag(ape)
					# Locked Q1.5: >1 full Day/Night cycle (840s) unfound -> promote +1/+2 & spawn new healthy Alpha!
					elif ape.dead_elapsed_sec >= ALPHA_REPLACEMENT_EXPIRY_SEC:
						var sp := ape.species_id
						active_alphas.erase(sp)
						ape.queue_free()
						IslandBlackboard.promote_replacement_alpha(sp)
						_spawn_clues_for_species(sp)
						EventBus.radio_voice_line.emit(
							"VOICE",
							"You lost the %s Alpha carcass to the jungle, 409. A new hardened Alpha (+%d Awareness) has claimed its territory—track it again!" % [sp.replace("_", " ").capitalize(), IslandBlackboard.get_awareness_tier(sp)],
							6.5
						)
			else:
				if ape.dead_elapsed_sec >= CORPSE_DESPAWN_SEC and player_ref.dragged_corpse != ape:
					ape.queue_free()
			continue

		# Despawn Exceptions (`Q1.1`): Permanent Alphas, Silent Raiders, Sample 9 Siege waves, Ambushers, Mourning Carriers!
		if (
			ape.is_alpha
			or ape.is_raid_captain
			or GameState.sample_9_siege_active
			or ape.state == PrimateAgent.AIState.SILENT_RAID_CAMP
			or ape.state == PrimateAgent.AIState.FLEE_AND_REPORT_WITNESS
			or ape.ambush_merc_target != null
			or ape.is_mourning_carrier
		):
			continue

		if ape.global_position.distance_to(player_pos) > DESPAWN_RADIUS_M:
			# Recycle unkilled ape cleanly back into its home biome pool!
			var home_b := PelagusIslandBuilder.get_biome_at_position(ape.nest_position)
			biome_living_pool[home_b] = int(biome_living_pool.get(home_b, 0)) + 1
			ape.queue_free()


func record_permanent_kill(ape: PrimateAgent) -> void:
	if ape == null or ape.is_passive_wounded or ape.is_raid_captain:
		return
	var b := PelagusIslandBuilder.get_biome_at_position(ape.global_position)
	if not ape.is_alpha:
		# Farming regular apes while an Alpha is active in this biome stacks ALPHA FURY (`Q1.1`)!
		for sp_id: Variant in active_alphas.keys():
			var alpha_ape: PrimateAgent = active_alphas[sp_id]
			if is_instance_valid(alpha_ape) and alpha_ape.state != PrimateAgent.AIState.DEAD:
				if PelagusIslandBuilder.get_biome_at_position(alpha_ape.global_position) == b:
					alpha_ape.add_alpha_fury_stack()


func _apply_biome_alpha_fury_tick(player_pos: Vector3) -> void:
	var p_biome := PelagusIslandBuilder.get_biome_at_position(player_pos)
	for sp_id: Variant in active_alphas.keys():
		var alpha_ape: PrimateAgent = active_alphas[sp_id]
		if is_instance_valid(alpha_ape) and alpha_ape.state != PrimateAgent.AIState.DEAD and alpha_ape.state != PrimateAgent.AIState.COMBAT_TACTICAL:
			if PelagusIslandBuilder.get_biome_at_position(alpha_ape.global_position) == p_biome:
				alpha_ape.add_alpha_fury_stack()


func _execute_alpha_mourning_drag(dead_alpha: PrimateAgent) -> void:
	dead_alpha.mourning_drag_completed = true
	var start_pos := dead_alpha.global_position
	var angle := _rng.randf() * TAU
	var nest_offset := Vector3(cos(angle), 0.0, sin(angle)) * 42.0
	var nest_pt := start_pos + nest_offset
	nest_pt.y = PelagusIslandBuilder.sample_height(nest_pt.x, nest_pt.z) + 0.18

	# Leave 6 visible flattened-fern & crimson drag trail markers from kill spot to the Mourning Nest (`Q1.5`)!
	var world_p: Node = island_ref if island_ref != null else get_tree().current_scene
	for step_i: int in range(1, 7):
		var u := float(step_i) / 6.0
		var pt := start_pos.lerp(nest_pt, u)
		pt.y = PelagusIslandBuilder.sample_height(pt.x, pt.z) + 0.05
		var trail_mark := MeshInstance3D.new()
		var disc := CylinderMesh.new()
		disc.top_radius = 0.45
		disc.bottom_radius = 0.50
		disc.height = 0.04
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.42, 0.10, 0.08)
		disc.material = mat
		trail_mark.mesh = disc
		world_p.add_child(trail_mark)
		trail_mark.global_position = pt

	dead_alpha.global_position = nest_pt
	tracked_compass_arcs.erase(dead_alpha.species_id)
	# Spawn 2 grieving troop guards around the Mourning Nest!
	for g_i: int in range(2):
		var g_pos := nest_pt + Vector3(-2.8 + float(g_i) * 5.6, 0.0, 2.2)
		g_pos.y = PelagusIslandBuilder.sample_height(g_pos.x, g_pos.z) + 0.2
		var guard := _instantiate_ape(dead_alpha.species_id, false, g_pos, "combatant")
		if guard != null:
			guard.is_mourning_carrier = true

	EventBus.radio_voice_line.emit(
		"SYSTEM",
		"Uncollected Alpha corpse was dragged away by grieving troop mates! Follow the blood/flattened-fern drag trail to their Mourning Nest within 1 Day/Night cycle!",
		6.5
	)


func _spawn_one_jungle_clump(player_pos: Vector3, high_heat: bool) -> int:
	# Pick a hidden point inside `45m–110m` out of camera sightlines & outside `50m` Camp Exclusion Buffer!
	var cam_fwd := -player_ref.camera.global_transform.basis.z if (player_ref != null and player_ref.camera != null) else Vector3.FORWARD
	cam_fwd.y = 0.0
	if cam_fwd.length_squared() > 0.01:
		cam_fwd = cam_fwd.normalized()

	var clump_center := Vector3.ZERO
	var found := false
	for _attempt: int in range(14):
		var ang := _rng.randf() * TAU
		var dist := _rng.randf_range(SPAWN_MIN_RADIUS_M, SPAWN_MAX_RADIUS_M)
		var cand := Vector3(player_pos.x + cos(ang) * dist, 0.0, player_pos.z + sin(ang) * dist)
		if Vector2(cand.x, cand.z).length() > 1380.0:
			continue
		if PelagusIslandBuilder.get_lava_intensity_at(cand.x, cand.z) > 0.32:
			continue
		# Enforce Primary 50m Forward Camp Spawn-Exclusion Buffer (`Q1.3`) accounting for clump spread (`+7m`)!
		if camp_ref != null and Vector2(cand.x - camp_ref.global_position.x, cand.z - camp_ref.global_position.z).length() < CAMP_EXCLUSION_PRIMARY_M + 7.5:
			continue
		# Avoid spawning directly in front of camera sightline unless > 78m in thick jungle
		var dir_2d := Vector3(cand.x - player_pos.x, 0.0, cand.z - player_pos.z).normalized()
		if cam_fwd.dot(dir_2d) > 0.42 and dist < 78.0:
			continue
		var gy := PelagusIslandBuilder.sample_height(cand.x, cand.z)
		if gy < 1.9:
			continue
		cand.y = gy
		clump_center = cand
		found = true
		break

	if not found:
		return 0

	# Cross-Biome Border Overlap (`Q1.4`): allow neighbor border biome species!
	var biome := PelagusIslandBuilder.get_biome_at_position(clump_center)
	if _rng.randf() < 0.35:
		biome = PelagusIslandBuilder.get_neighbor_border_biome(clump_center)

	var pool_left: int = int(biome_living_pool.get(biome, 0))
	if pool_left <= 0:
		return 0

	var candidates: Array = BIOME_AMBIENT_SPECIES.get(biome, ["common_chimpanzee"]).duplicate()
	# Displaced Sector 4 species after Cryo-Cooler shatter
	if biome == 4 and not GameState.displaced_sector4_species.is_empty():
		candidates.append_array(GameState.displaced_sector4_species)

	# Locked Q3.8a: Western Chimpanzees stay STRICTLY inside dark Limestone Caves by Day!
	if not GameState.is_night() and clump_center.distance_to(Vector3(210.0, 16.0, -55.0)) > 26.0:
		candidates.erase("western_chimpanzee")
	if candidates.is_empty():
		candidates = ["common_chimpanzee"]

	var sp_id: String = str(candidates[_rng.randi() % candidates.size()])
	# Locked Q3.6a: Bonobos roam in large 7-10 matriarchal troops; others in 5-7 clumps (or 1-2 solitary Orangutans)!
	var desired_clump: int = _rng.randi_range(5, 7)
	if sp_id == "bonobo":
		desired_clump = _rng.randi_range(7, 10)
	elif sp_id in ["bornean_orangutan", "sumatran_orangutan", "tapanuli_orangutan"]:
		desired_clump = _rng.randi_range(1, 2)
	elif sp_id in ["siamang", "white_cheeked_gibbon"]:
		desired_clump = _rng.randi_range(2, 4)

	var count_to_spawn: int = mini(desired_clump, pool_left)
	biome_living_pool[biome] = pool_left - count_to_spawn

	var spawned: int = 0
	var prev_mate: PrimateAgent = null
	for idx: int in range(count_to_spawn):
		var spread := _rng.randf_range(2.2, 6.8)
		var sub_ang := (float(idx) / float(maxi(1, count_to_spawn))) * TAU + _rng.randf_range(-0.3, 0.3)
		var pos := clump_center + Vector3(cos(sub_ang) * spread, 0.0, sin(sub_ang) * spread)
		if camp_ref != null and Vector2(pos.x - camp_ref.global_position.x, pos.z - camp_ref.global_position.z).length() < CAMP_EXCLUSION_PRIMARY_M:
			continue
		var ground_y := PelagusIslandBuilder.sample_height(pos.x, pos.z)
		# Locked Q5.4: Chimps & Gorillas never spawn in deep water (>0.55m)!
		if sp_id in ["common_chimpanzee", "western_chimpanzee", "western_lowland_gorilla", "eastern_mountain_gorilla"]:
			if PelagusIslandBuilder.get_water_depth_at(pos.x, pos.z) > 0.55:
				continue
		# RV-29/RV-10: Anchor canopy species strictly onto real CanopyGraph tree nodes (<= 28m, outside camp buffer),
		# or fall back to grounded spawning (`ground_y + 0.05`, `is_on_canopy = false`).
		if sp_id in ["sumatran_orangutan", "siamang", "white_cheeked_gibbon"]:
			var canopy_hit := canopy_graph_ref.find_nearest_point_within(pos, 28.0) if canopy_graph_ref != null else {}
			if not canopy_hit.is_empty():
				var node_pos: Vector3 = canopy_hit["pos"]
				var node_safe_camp := (camp_ref == null) or (Vector2(node_pos.x - camp_ref.global_position.x, node_pos.z - camp_ref.global_position.z).length() >= CAMP_EXCLUSION_PRIMARY_M + 1.0)
				if node_safe_camp:
					pos = node_pos + Vector3(cos(sub_ang) * 0.9, 0.0, sin(sub_ang) * 0.9)
				else:
					pos.y = ground_y + 0.05
			else:
				pos.y = ground_y + 0.05
		else:
			pos.y = ground_y + 0.22

		# Assign 3-Role Combat Chaos (`Q1.2`): ~50% Combatant, ~20% Deserter Courier, ~30% Chaos Runner!
		var role_roll := _rng.randf()
		var c_role := "combatant"
		if role_roll >= 0.80:
			c_role = "deserter_courier"
		elif role_roll >= 0.50:
			c_role = "chaos_runner"
		if high_heat and idx == 0:
			c_role = "combatant"

		var ape := _instantiate_ape(sp_id, false, pos, c_role)
		if ape != null:
			spawned += 1
			if sp_id in ["siamang", "white_cheeked_gibbon"]:
				if prev_mate == null:
					prev_mate = ape
				else:
					ape.mate_partner = prev_mate
					prev_mate.mate_partner = ape
					prev_mate = null
	return spawned


func _spawn_curious_camp_edge_scavengers() -> void:
	if camp_ref == null:
		return
	var scav_pool: Array[String] = ["siamang", "bonobo", "bornean_orangutan"]
	var sp := scav_pool[_rng.randi() % scav_pool.size()]
	var ang := _rng.randf() * TAU
	var pos := camp_ref.global_position + Vector3(cos(ang) * CAMP_SCAVENGER_EDGE_M, 0.0, sin(ang) * CAMP_SCAVENGER_EDGE_M)
	pos.y = PelagusIslandBuilder.sample_height(pos.x, pos.z) + 0.22
	_instantiate_ape(sp, false, pos, "chaos_runner")


func _spawn_clues_for_species(species_id: String) -> void:
	if GameState.SEQUENTIAL_TIER_GATING:
		var prof: SpeciesProfile = IslandBlackboard.get_profile(species_id)
		if prof != null and not GameState.can_advance_to_sector(prof.home_sector):
			return

	var lair: Vector3 = ALPHA_LAIR_ANCHORS.get(species_id, Vector3(0.0, 0.0, 310.0))
	var world_p: Node = island_ref if island_ref != null else get_tree().current_scene
	if world_p == null:
		return

	# Clear any stale clues for this species first
	if spawned_clue_props.has(species_id):
		for old_c: Variant in spawned_clue_props[species_id]:
			if is_instance_valid(old_c):
				(old_c as Node).queue_free()
	var clue_list: Array[SectorInteractable] = []
	var titles: Array[String] = [
		"Fresh Mud Knuckle-Prints",
		"Stripped Bamboo & Broken Foliage",
		"Deep Territorial Bark-Scratch",
	]
	for stage_i: int in range(1, 4):
		var dist_from_lair := 78.0 - float(stage_i - 1) * 24.0 # 78m -> 54m -> 30m leading toward lair!
		var angle := float(hash(species_id) % 360) * 0.0174 + float(stage_i) * 0.55
		var cx := clampf(lair.x + cos(angle) * dist_from_lair, -1250.0, 1250.0)
		var cz := clampf(lair.z + sin(angle) * dist_from_lair, -1250.0, 1250.0)
		var cy := PelagusIslandBuilder.sample_height(cx, cz)
		var clue := SectorInteractable.new()
		clue.interactable_type = "alpha_clue_sign"
		clue.clue_species_id = species_id
		clue.clue_stage = stage_i
		clue.clue_target_pos = lair
		clue.label_override = "[E] Examine %s (%s Sign %d/3)" % [titles[stage_i - 1], species_id.replace("_", " ").capitalize(), stage_i]
		clue.position = Vector3(cx, cy, cz)

		# Subtle organic ground track visual (disturbed earth + broken golden bamboo twig — no glowing sci-fi!)
		var mi := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.52
		cyl.bottom_radius = 0.62
		cyl.height = 0.08
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.38, 0.28, 0.16)
		cyl.material = m
		mi.mesh = cyl
		mi.position = Vector3(0, 0.04, 0)
		clue.add_child(mi)

		var twig := MeshInstance3D.new()
		var tbox := BoxMesh.new()
		tbox.size = Vector3(0.12, 0.55, 0.12)
		var tm := StandardMaterial3D.new()
		tm.albedo_color = Color(0.68, 0.58, 0.22)
		tbox.material = tm
		twig.mesh = tbox
		twig.position = Vector3(0, 0.28, 0)
		twig.rotation_degrees.z = 22.0
		clue.add_child(twig)

		var coll := CollisionShape3D.new()
		var cshape := BoxShape3D.new()
		cshape.size = Vector3(1.3, 0.9, 1.3)
		coll.shape = cshape
		coll.position = Vector3(0, 0.45, 0)
		clue.add_child(coll)

		world_p.add_child(clue)
		clue_list.append(clue)

	# DS3-Q20: Spawn an anatomical Behavior Clue field marker (+35% Research Dossier) near the 2nd trail stop
	var b_clue := SectorInteractable.new()
	b_clue.interactable_type = "behavior_clue"
	b_clue.clue_species_id = species_id
	b_clue.clue_target_pos = lair
	var b_ang := float(hash(species_id) % 360) * 0.0174 + 0.85
	var bx := clampf(lair.x + cos(b_ang) * 46.0, -1250.0, 1250.0)
	var bz := clampf(lair.z + sin(b_ang) * 46.0, -1250.0, 1250.0)
	b_clue.position = Vector3(bx, PelagusIslandBuilder.sample_height(bx, bz), bz)
	b_clue.behavior_species_id = species_id
	b_clue.behavior_clue_note = "Observed terrain evidence of %s (%s biome): broken canopy twigs & tool/mud markings." % [
		species_id.replace("_", " ").capitalize(),
		["Coast", "Marsh", "Caves", "Highland", "Caldera"][clampi(PelagusIslandBuilder.get_biome_at_position(b_clue.position) - 1, 0, 4)],
	]
	b_clue.label_override = "[E] Log %s Behavior Clue (+35%% Research)" % species_id.replace("_", " ").capitalize()
	var bmi := MeshInstance3D.new()
	var bdisc := CylinderMesh.new()
	bdisc.top_radius = 0.42
	bdisc.bottom_radius = 0.55
	bdisc.height = 0.07
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color(0.54, 0.44, 0.24)
	bdisc.material = bm
	bmi.mesh = bdisc
	bmi.position = Vector3(0, 0.035, 0)
	b_clue.add_child(bmi)
	var bcol := CollisionShape3D.new()
	var bshp := BoxShape3D.new()
	bshp.size = Vector3(1.2, 0.8, 1.2)
	bcol.shape = bshp
	bcol.position = Vector3(0, 0.4, 0)
	b_clue.add_child(bcol)
	world_p.add_child(b_clue)
	if spawned_behavior_clues.has(species_id) and is_instance_valid(spawned_behavior_clues[species_id]):
		(spawned_behavior_clues[species_id] as Node).queue_free()
	spawned_behavior_clues[species_id] = b_clue

	spawned_clue_props[species_id] = clue_list


func _on_alpha_clue_inspected(species_id: String, clue_stage: int, alpha_pos: Vector3) -> void:
	tracked_compass_arcs[species_id] = {"pos": alpha_pos, "stage": clue_stage}
	var nice_name := species_id.replace("_", " ").capitalize()
	if clue_stage >= 3:
		materialize_alpha_for_species(species_id)
		EventBus.radio_voice_line.emit("SYSTEM", "Track Trail Complete (3/3): %s Alpha located ahead! Compass [ALPHA] bearing locked." % nice_name, 5.0)
	else:
		EventBus.radio_voice_line.emit("SYSTEM", "Examined %s Track (%d/3) — Compass [TRACK] bearing narrowed; region penciled on [M] Paper Map." % [nice_name, clue_stage], 4.2)


## Acoustic + Binocular Hunt (`Q2.1` Option C): Distant Alpha calls echo every 60-85s from the biome's Alpha zone!
func emit_biome_alpha_acoustic_call() -> String:
	if player_ref == null:
		return ""
	var cur_biome := PelagusIslandBuilder.get_biome_at_position(player_ref.global_position)
	for sp_id: String in SpeciesRegistry.CANON_IDS:
		if GameState.has_secured_species_sample(sp_id):
			continue
		var prof: SpeciesProfile = IslandBlackboard.get_profile(sp_id)
		if prof != null and prof.home_sector == cur_biome:
			var call_pos: Vector3 = ALPHA_LAIR_ANCHORS.get(sp_id, player_ref.global_position + Vector3(0, 0, -85))
			if active_alphas.has(sp_id) and is_instance_valid(active_alphas[sp_id]):
				call_pos = (active_alphas[sp_id] as PrimateAgent).global_position
			else:
				call_pos.y = PelagusIslandBuilder.sample_height(call_pos.x, call_pos.z) + 2.0
			var cue := "siamang_boom" if prof.taxonomic_group == "Lesser Ape" else ("orangutan_long_call" if prof.taxonomic_group == "Orangutan" else ("gorilla_chest_beat" if prof.taxonomic_group == "Gorilla" else "chimp_alarm"))
			AudioDirector.play_cue(cue, call_pos, 0.85, "PrimateBus")
			return sp_id
	return ""


func _check_proximity_alpha_materialization(player_pos: Vector3) -> void:
	for sp_id: String in ALPHA_LAIR_ANCHORS.keys():
		if active_alphas.has(sp_id) and is_instance_valid(active_alphas[sp_id]):
			continue
		if GameState.has_secured_species_sample(sp_id):
			continue
		if GameState.SEQUENTIAL_TIER_GATING:
			var prof: SpeciesProfile = IslandBlackboard.get_profile(sp_id)
			if prof != null and not GameState.can_advance_to_sector(prof.home_sector):
				continue
		var lair: Vector3 = ALPHA_LAIR_ANCHORS[sp_id]
		var horiz_d := Vector2(player_pos.x - lair.x, player_pos.z - lair.z).length()
		if horiz_d <= 105.0:
			materialize_alpha_for_species(sp_id)


func materialize_alpha_for_species(species_id: String) -> PrimateAgent:
	if active_alphas.has(species_id) and is_instance_valid(active_alphas[species_id]):
		return active_alphas[species_id] as PrimateAgent
	if GameState.has_secured_species_sample(species_id):
		return null

	var lair: Vector3 = ALPHA_LAIR_ANCHORS.get(species_id, Vector3(0.0, 0.0, 305.0))
	var ground_y := PelagusIslandBuilder.sample_height(lair.x, lair.z)
	var spawn_pos := Vector3(lair.x, ground_y + 0.25, lair.z)
	if species_id == "bornean_orangutan":
		spawn_pos.y = ground_y + 14.3 # Atop 16m Marsh Radio Tower!
	elif species_id in ["sumatran_orangutan", "siamang", "white_cheeked_gibbon"]:
		var canopy_hit := canopy_graph_ref.find_nearest_point_within(lair, 28.0) if canopy_graph_ref != null else {}
		if not canopy_hit.is_empty():
			spawn_pos = canopy_hit["pos"]
		else:
			spawn_pos.y = ground_y + 0.05

	var alpha := _instantiate_ape(species_id, true, spawn_pos, "combatant")
	if alpha == null:
		return null
	active_alphas[species_id] = alpha

	# Spawn species-authentic mates & retinues (`Q3.1b`, `Q3.2a`, `Q3.6a`, `Q3.10a`)!
	if species_id in ["siamang", "white_cheeked_gibbon"]:
		var mate_pos := spawn_pos + Vector3(1.2, 0.0, -1.0)
		if canopy_graph_ref == null or not canopy_graph_ref.has_support_near(mate_pos, 2.5):
			var mate_cand := spawn_pos + Vector3(3.5, 0.0, -2.5)
			var mate_hit := canopy_graph_ref.find_nearest_point_within(mate_cand, 28.0) if canopy_graph_ref != null else {}
			if not mate_hit.is_empty():
				mate_pos = mate_hit["pos"]
			else:
				mate_pos = Vector3(mate_cand.x, PelagusIslandBuilder.sample_height(mate_cand.x, mate_cand.z) + 0.05, mate_cand.z)
		var mate := _instantiate_ape(species_id, false, mate_pos, "combatant")
		if mate != null:
			alpha.mate_partner = mate
			mate.mate_partner = alpha
			mate.is_golden_buff_mate = (species_id == "white_cheeked_gibbon")
	elif species_id == "bonobo":
		for b_i: int in range(7):
			var ang := (float(b_i) / 7.0) * TAU
			var bp := spawn_pos + Vector3(cos(ang) * 5.5, 0.0, sin(ang) * 5.5)
			bp.y = PelagusIslandBuilder.sample_height(bp.x, bp.z) + 0.22
			_instantiate_ape("bonobo", false, bp, "combatant")
	elif species_id == "eastern_mountain_gorilla":
		# 3 Silverback Coalition Escorts in Caldera Fog!
		for s_off: Vector3 in [Vector3(-16.0, 0.0, 10.0), Vector3(16.0, 0.0, 10.0), Vector3(0.0, 0.0, 22.0)]:
			var sp := spawn_pos + s_off
			sp.y = PelagusIslandBuilder.sample_height(sp.x, sp.z) + 0.25
			_instantiate_ape("eastern_mountain_gorilla", false, sp, "combatant")

	return alpha


func _instantiate_ape(sp_id: String, alpha: bool, pos: Vector3, chaos_role: String) -> PrimateAgent:
	if island_ref != null and island_ref.has_method("_spawn_primate"):
		var ape: PrimateAgent = island_ref._spawn_primate(sp_id, alpha, pos, false)
		if ape != null:
			ape.chaos_role = chaos_role
			var has_canopy := canopy_graph_ref != null and canopy_graph_ref.has_support_near(pos, 2.5)
			if sp_id == "sumatran_orangutan":
				ape.is_strictly_arboreal = true
				ape.is_on_canopy = has_canopy
			elif sp_id in ["siamang", "white_cheeked_gibbon"]:
				ape.is_on_canopy = has_canopy
		return ape
	return null


func _count_active_ambient_bubble_apes(center: Vector3) -> int:
	var count: int = 0
	for n: Node in get_tree().get_nodes_in_group("primates"):
		if n is PrimateAgent:
			var a: PrimateAgent = n
			if a.state != PrimateAgent.AIState.DEAD and not a.is_passive_wounded and not a.is_alpha and not a.is_raid_captain:
				if a.global_position.distance_to(center) <= DESPAWN_RADIUS_M:
					count += 1
	return count


func get_tracking_compass_markers() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for sp_id: Variant in tracked_compass_arcs.keys():
		var sid := str(sp_id)
		if GameState.has_secured_species_sample(sid):
			continue
		var info: Dictionary = tracked_compass_arcs[sid]
		var stage: int = int(info["stage"])
		var target_pos: Vector3 = info["pos"]
		if active_alphas.has(sid) and is_instance_valid(active_alphas[sid]):
			target_pos = (active_alphas[sid] as PrimateAgent).global_position
		out.append({
			"label": "ALPHA" if stage >= 3 else "TRACK",
			"pos": target_pos,
			"color": Color(1.0, 0.42, 0.28) if stage >= 3 else Color(0.95, 0.86, 0.32),
		})
	return out
