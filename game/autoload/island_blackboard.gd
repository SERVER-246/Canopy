extends Node

## Central Host-Authoritative Learning AI Blackboard for Pelagus Island.
## Coordinates all 10 species' PolicyMatrix instances, anti-spam SpatialHazardGrid,
## non-lethal HabituationTracker, outcome-gated ObservationQueue, and +1/+2 replacement memory.

var species_profiles: Dictionary = {} ## species_id -> SpeciesProfile
var policies: Dictionary = {}         ## species_id -> PolicyMatrix
var species_awareness_tier: Dictionary = {} ## species_id -> int (0, 1, or 2)
var provoked_species: Dictionary = {} ## species_id -> bool (summary flag)
var provoked_cells: Dictionary = {}   ## "species_id:cx:cz" -> bool (160m local territory cells — Fixes Flaw A3!)
var provoked_cell_timers: Dictionary = {} ## "species_id:cx:cz" -> float (300s local paranoia decay - DS3-Q3)
var cell_paranoia: Dictionary = {}    ## Vector2i(cx, cz) -> float [0.0..1.0] (Two-Axis Paranoia Matrix — Q4.1/Q5.2!)
var recent_gunshots: Array[Dictionary] = [] ## [{pos:Vector3, time:float, kind:String}] for 25s P1 triangulation
var radio_jammed_remaining_sec: float = 0.0 ## Bonobo walkie-talkie comms jamming timer (Q3.6b)
var hazard_grid: SpatialHazardGrid = SpatialHazardGrid.new()
var habituation: HabituationTracker = HabituationTracker.new()
var observation_queue: ObservationQueue = ObservationQueue.new()

var simulation_time_sec: float = 0.0
var base_heat: float = 0.0 ## [0.0, 100.0] global island_hunting_heat / camp attraction level
var camp_defense_heat: float = 0.0 ## [0.0, 45.0] fast-decaying local defense heat (<=40m of camp while hostiles <=55m)
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	initialize_island()


func initialize_island() -> void:
	species_profiles = SpeciesRegistry.load_all_profiles()
	policies.clear()
	species_awareness_tier.clear()
	provoked_species.clear()
	provoked_cells.clear()
	provoked_cell_timers.clear()
	cell_paranoia.clear()
	recent_gunshots.clear()
	radio_jammed_remaining_sec = 0.0
	hazard_grid.clear()
	habituation = HabituationTracker.new()
	observation_queue.clear()
	simulation_time_sec = 0.0
	base_heat = 0.0
	camp_defense_heat = 0.0

	for species_id: String in species_profiles.keys():
		var profile: SpeciesProfile = species_profiles[species_id]
		species_awareness_tier[species_id] = 0
		var initial_tactics := profile.get_tactics_for_awareness_tier(0)
		policies[species_id] = PolicyMatrix.new(species_id, initial_tactics)


func _physics_process(delta: float) -> void:
	step_simulation(delta)


## Deterministic tick entrypoint (also driven directly by headless unit tests).
func step_simulation(delta: float) -> void:
	simulation_time_sec += delta
	if radio_jammed_remaining_sec > 0.0:
		radio_jammed_remaining_sec = maxf(0.0, radio_jammed_remaining_sec - delta)
	for p_cell: Vector2i in cell_paranoia.keys():
		var cur_p: float = float(cell_paranoia[p_cell])
		if cur_p > 0.0:
			cell_paranoia[p_cell] = maxf(0.0, cur_p - 0.0012 * delta)
	# DS3-Q3: Decay active provoked territory cells over 300s back toward calm
	if not provoked_cell_timers.is_empty():
		for ckey: String in provoked_cell_timers.keys():
			var rem: float = float(provoked_cell_timers[ckey]) - delta
			if rem <= 0.0:
				provoked_cell_timers.erase(ckey)
				provoked_cells.erase(ckey)
			else:
				provoked_cell_timers[ckey] = rem
		# Re-sync summary provoked_species flags from remaining active cells
		for sp_key: String in provoked_species.keys():
			var any_cell := false
			for ck: String in provoked_cells.keys():
				if ck.begins_with(sp_key + ":"):
					any_cell = true
					break
			if not any_cell:
				provoked_species[sp_key] = false
	if base_heat > 0.0:
		var prev_h := base_heat
		base_heat = maxf(0.0, base_heat - 0.12 * delta)
		if int(prev_h) != int(base_heat):
			EventBus.base_heat_changed.emit(base_heat)
	if camp_defense_heat > 0.0:
		camp_defense_heat = maxf(0.0, camp_defense_heat - 0.65 * delta)
	hazard_grid.decay_all(delta)
	observation_queue.step_and_flush(delta, simulation_time_sec, _commit_observation)


func get_profile(species_id: String) -> SpeciesProfile:
	return species_profiles.get(species_id, null)


func get_policy(species_id: String) -> PolicyMatrix:
	return policies.get(species_id, null)


func get_awareness_tier(species_id: String) -> int:
	return int(species_awareness_tier.get(species_id, 0))


const TERRITORY_CELL_SIZE_M: float = 160.0


func _to_territory_cell(world_pos: Vector3) -> Vector2i:
	return Vector2i(int(floor(world_pos.x / TERRITORY_CELL_SIZE_M)), int(floor(world_pos.z / TERRITORY_CELL_SIZE_M)))


func is_species_provoked(species_id: String) -> bool:
	return bool(provoked_species.get(species_id, false))


## Fixes O11 & Flaw A3: Distant troops in other biomes stay unprovoked natural wildlife unless their
## 160m local territory cell (or immediate neighbor) was provoked. Never falls back to global rage!
func is_species_provoked_at(species_id: String, world_pos: Vector3) -> bool:
	if world_pos == Vector3.INF:
		return is_species_provoked(species_id)
	var c := _to_territory_cell(world_pos)
	for dz: int in range(-1, 2):
		for dx: int in range(-1, 2):
			var key := "%s:%d:%d" % [species_id, c.x + dx, c.y + dz]
			if bool(provoked_cells.get(key, false)):
				return true
	return false


func provoke_species(species_id: String, world_pos: Vector3 = Vector3.INF) -> void:
	provoked_species[species_id] = true
	if world_pos != Vector3.INF:
		var c := _to_territory_cell(world_pos)
		var key := "%s:%d:%d" % [species_id, c.x, c.y]
		provoked_cells[key] = true
		provoked_cell_timers[key] = 300.0
	if has_node("/root/GameState"):
		get_node("/root/GameState").mark_first_blood()


## Locked Q4.1 & Q5.2: Two-Axis `Troop Paranoia` Matrix!
## Zero-witness stealth kills & unnatural Machete brush clearing raise local animal unease/paranoia
## WITHOUT triggering Direct Provocation or psychic weapon learning!
func add_troop_paranoia_at(world_pos: Vector3, amount: float, _reason: String = "missing_scout") -> float:
	var c := _to_territory_cell(world_pos)
	var next_val := clampf(float(cell_paranoia.get(c, 0.0)) + amount, 0.0, 1.0)
	cell_paranoia[c] = next_val
	# Bleed subtle unease (35%) into adjacent jungle cells
	for off: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var nb := c + off
		cell_paranoia[nb] = clampf(float(cell_paranoia.get(nb, 0.0)) + amount * 0.35, 0.0, 1.0)
	return next_val


func get_paranoia_at(world_pos: Vector3) -> float:
	var c := _to_territory_cell(world_pos)
	return clampf(float(cell_paranoia.get(c, 0.0)), 0.0, 1.0)


func trigger_bonobo_radio_jam(duration_sec: float = 10.0) -> void:
	radio_jammed_remaining_sec = maxf(radio_jammed_remaining_sec, duration_sec)


## RV-28: New-mercenary KIA respawn rule — clears personal vendetta against the prior dead merc
## when not in Sample 9 Siege while elevating/retaining local cell_paranoia (>= 0.55) so surviving
## troops stay wary/suspicious of the unfamiliar newcomer, keeping all learned PolicyMatrix/tier/habituation intact!
func on_new_mercenary_respawn(camp_pos: Vector3, death_pos: Vector3, keep_siege_active: bool) -> void:
	if not keep_siege_active:
		provoked_cells.clear()
		provoked_cell_timers.clear()
		provoked_species.clear()
		camp_defense_heat = 0.0
		# Immediately drop active non-Siege aggro & push campers >=55m clear BEFORE EventBus.player_respawned emits!
		if is_inside_tree():
			for n: Node in get_tree().get_nodes_in_group("primates"):
				if n is PrimateAgent:
					var ape := n as PrimateAgent
					if ape.is_passive_wounded or ape.is_raid_captain or ape.state == PrimateAgent.AIState.DEAD:
						continue
					if ape.state in [
						PrimateAgent.AIState.COMBAT_TACTICAL,
						PrimateAgent.AIState.DRAGGING_PLAYER,
						PrimateAgent.AIState.APPROACHING_STEAL_ITEM,
						PrimateAgent.AIState.STEAL_AND_BACKFIRE,
						PrimateAgent.AIState.SILENT_RAID_CAMP,
					]:
						ape.state = PrimateAgent.AIState.PATROL_NATURAL
					ape._dragged_player = null
					ape.bluff_charge_testing = false
					ape.detection_meter = 0.0
					ape.alerted_by_courier = false
					ape.mate_grief_active = false
					var horiz_d := Vector2(ape.global_position.x - camp_pos.x, ape.global_position.z - camp_pos.z).length()
					if horiz_d < 55.0:
						var away_2d := Vector2(ape.global_position.x - camp_pos.x, ape.global_position.z - camp_pos.z)
						if away_2d.length_squared() < 0.01:
							var fallback_ang := float(ape.get_instance_id() % 360) * 0.017453
							away_2d = Vector2(cos(fallback_ang), sin(fallback_ang))
						away_2d = away_2d.normalized()
						var reloc_pos := Vector3(camp_pos.x + away_2d.x * 68.0, camp_pos.y, camp_pos.z + away_2d.y * 68.0)
						var found_dry := false
						var base_ang := atan2(away_2d.y, away_2d.x)
						for ring_r: float in [64.0, 74.0, 82.0, 58.0, 85.0]:
							for step_i: int in range(16):
								var ang := base_ang + (float(step_i) / 16.0) * TAU
								var cx := camp_pos.x + cos(ang) * ring_r
								var cz := camp_pos.z + sin(ang) * ring_r
								if Vector2(cx, cz).length() > 1380.0:
									continue
								if get_tree().current_scene is PelagusIslandBuilder:
									if PelagusIslandBuilder.get_water_depth_at(cx, cz) < 0.45:
										reloc_pos = Vector3(cx, PelagusIslandBuilder.sample_height(cx, cz) + 0.15, cz)
										found_dry = true
										break
								else:
									reloc_pos = Vector3(cx, camp_pos.y, cz)
									found_dry = true
									break
							if found_dry:
								break
						if not found_dry:
							var flat_c := Vector2(reloc_pos.x, reloc_pos.z)
							if flat_c.length() > 1380.0:
								flat_c = flat_c.normalized() * 1380.0
							reloc_pos.x = flat_c.x
							reloc_pos.z = flat_c.y
							if get_tree().current_scene is PelagusIslandBuilder:
								reloc_pos.y = PelagusIslandBuilder.sample_height(reloc_pos.x, reloc_pos.z) + 0.15
						ape.global_position = reloc_pos
						ape.velocity = Vector3.ZERO
						ape.is_on_canopy = false
						ape._canopy_climbing_trunk = false
						ape._canopy_path = PackedVector3Array()
						if Vector2(ape.nest_position.x - camp_pos.x, ape.nest_position.z - camp_pos.z).length() < 55.0:
							ape.nest_position = reloc_pos
					ape._patrol_target = ape.nest_position
	var camp_cell := _to_territory_cell(camp_pos)
	var death_cell := _to_territory_cell(death_pos)
	cell_paranoia[camp_cell] = maxf(float(cell_paranoia.get(camp_cell, 0.0)), 0.55)
	cell_paranoia[death_cell] = maxf(float(cell_paranoia.get(death_cell, 0.0)), 0.55)


## Heat Matrix Split (`GEMINI.md` & `GAMEPLAY_BALANCE_SHEET.md`):
## Returns true ONLY when `shot_pos` is <= 40m from active Forward Camp AND at least one hostile/raiding primate
## currently threatens the camp perimeter (<= 55m). Unprovoked porch-sniping outward returns false!
func is_camp_defense_engagement(shot_pos: Vector3, tree_override: SceneTree = null) -> bool:
	var tree: SceneTree = tree_override if tree_override != null else (get_tree() if is_inside_tree() else null)
	if tree == null:
		return false
	var camps := tree.get_nodes_in_group("forward_camp")
	if camps.is_empty() or not (camps[0] is Node3D):
		return false
	var camp_pos := (camps[0] as Node3D).global_position
	if shot_pos.distance_to(camp_pos) > 40.0:
		return false
	if has_node("/root/GameState") and GameState.sample_9_siege_active:
		return true
	for n: Node in tree.get_nodes_in_group("primates"):
		if n is PrimateAgent:
			var ape := n as PrimateAgent
			if ape.state == PrimateAgent.AIState.DEAD or ape.is_passive_wounded:
				continue
			if ape.global_position.distance_to(camp_pos) <= 55.0:
				if ape.is_raid_captain or ape.state in [
					PrimateAgent.AIState.COMBAT_TACTICAL,
					PrimateAgent.AIState.SILENT_RAID_CAMP,
					PrimateAgent.AIState.APPROACHING_STEAL_ITEM,
					PrimateAgent.AIState.STEAL_AND_BACKFIRE,
				]:
					return true
	return false


func is_radio_comms_jammed() -> bool:
	return radio_jammed_remaining_sec > 0.0


## P1 / DS3-Q1-A Acoustic Triangulation:
## 1-2 loud shots -> curious INVESTIGATE_SOUND (no instant GPS hive combat!).
## >=3 loud shots within 25s (<45m) OR explosion -> triangulated COMBAT_TACTICAL.
func emit_acoustic_stimulus(sound_pos: Vector3, loudness: float, sound_kind: String, tree: SceneTree) -> void:
	if tree == null:
		return
	var in_camp_defense := is_camp_defense_engagement(sound_pos, tree)
	if in_camp_defense and sound_kind in ["gunshot", "loud_shot", "explosion", "flare"]:
		# Pure defensive camp-ring engagement feeds fast-decaying camp_defense_heat (ZERO island_hunting_heat spike!)
		camp_defense_heat = clampf(camp_defense_heat + 6.5, 0.0, 45.0)

	var pruned: Array[Dictionary] = []
	for rec: Dictionary in recent_gunshots:
		if simulation_time_sec - float(rec.get("time", -999.0)) <= 25.0:
			pruned.append(rec)
	recent_gunshots = pruned

	var cluster_count := 0
	if sound_kind in ["gunshot", "loud_shot", "explosion", "flare"]:
		recent_gunshots.append({"pos": sound_pos, "time": simulation_time_sec, "kind": sound_kind})
		for rec: Dictionary in recent_gunshots:
			var rpos: Vector3 = rec.get("pos", Vector3.ZERO)
			if rpos.distance_to(sound_pos) <= 45.0:
				cluster_count += 1

	var rain_attenuation: float = 1.0
	for wn: Node in tree.get_nodes_in_group("weather"):
		if wn.has_method("is_rain_or_storm") and bool(wn.call("is_rain_or_storm")):
			rain_attenuation = 0.65
			break
	var base_radius_m: float = (loudness * 88.0) if loudness <= 2.5 else loudness
	var effective_radius: float = maxf(8.0, base_radius_m * rain_attenuation)
	var escalated_triangulation: bool = (sound_kind == "explosion") or (cluster_count >= 3)

	var players := tree.get_nodes_in_group("player")
	var player_node: Node3D = players[0] as Node3D if not players.is_empty() else null

	for n: Node in tree.get_nodes_in_group("primates"):
		if n is PrimateAgent:
			var ape: PrimateAgent = n
			if ape.state == PrimateAgent.AIState.DEAD or ape.is_passive_wounded:
				continue
			if ape.global_position.distance_to(sound_pos) > effective_radius:
				continue
			if escalated_triangulation and player_node != null and ape.global_position.distance_to(player_node.global_position) <= 58.0:
				provoke_species(ape.species_id, ape.global_position)
				if ape.state in [PrimateAgent.AIState.PATROL_NATURAL, PrimateAgent.AIState.TERRITORIAL_WARNING, PrimateAgent.AIState.INVESTIGATE_SOUND]:
					ape.enter_combat(player_node)
			else:
				if ape.has_method("hear_suspicious_sound"):
					ape.call("hear_suspicious_sound", sound_pos, loudness, escalated_triangulation)


func provoke_nearby_primates(shot_pos: Vector3, radius_m: float, tree: SceneTree) -> void:
	emit_acoustic_stimulus(shot_pos, radius_m, "gunshot", tree)


## Enqueues a candidate combat/raid observation.
## Non-causal raw inputs or unwitnessed events are rejected automatically by ObservationQueue.
func report_combat_outcome(
	species_id: String,
	state: String,
	tactic: String,
	outcome_type: String,
	outcome_score: float,
	witness_verified: bool
) -> bool:
	if state == "ENCOUNTER_TENT_DOORWAY" and is_inside_tree():
		for p: Node in get_tree().get_nodes_in_group("player"):
			if p is PlayerController:
				var pc := p as PlayerController
				if (pc.trauma != null and pc.trauma.is_dead) or pc.respawn_grace_sec > 0.0:
					return false
	var obs := {
		"species_id": species_id,
		"state": state,
		"tactic": tactic,
		"outcome_type": outcome_type,
		"outcome_score": outcome_score,
		"witness_verified": witness_verified,
	}
	var accepted := observation_queue.enqueue(obs, simulation_time_sec)
	if accepted:
		EventBus.combat_outcome_reported.emit(obs)
	return accepted


func _commit_observation(obs: Dictionary, commit_time_sec: float) -> void:
	var species_id: String = str(obs["species_id"])
	var state: String = str(obs["state"])
	var tactic: String = str(obs["tactic"])
	var score: float = float(obs["outcome_score"])
	var policy: PolicyMatrix = policies.get(species_id, null)
	if policy == null:
		return

	var available: Array[String] = []
	var profile: SpeciesProfile = species_profiles.get(species_id, null)
	if profile != null:
		available = profile.get_tactics_for_awareness_tier(get_awareness_tier(species_id))

	policy.apply_outcome(state, tactic, score, commit_time_sec, available)
	var updated_w := policy.get_effective_weight(state, tactic, commit_time_sec)
	EventBus.policy_updated.emit(species_id, state, tactic, updated_w)


func choose_tactic(species_id: String, state: String, custom_candidates: Array[String] = []) -> String:
	var policy: PolicyMatrix = policies.get(species_id, null)
	if policy == null:
		return ""
	var candidates := custom_candidates.duplicate()
	if candidates.is_empty():
		var profile: SpeciesProfile = species_profiles.get(species_id, null)
		if profile != null:
			candidates = profile.get_tactics_for_awareness_tier(get_awareness_tier(species_id))
	# Before any survivor has ever reported back (0 committed observations & Tier 0), wild apes rely on
	# raw instinctive responses rather than pre-accustomed military flanking or Cryo-Cooler raids!
	if custom_candidates.is_empty() and observation_queue.total_committed == 0 and get_awareness_tier(species_id) == 0:
		var instinctive: Array[String] = []
		for t: String in candidates:
			if t not in ["SILENT_CRYO_RAID", "DISARM_AND_RELOCATE_TRAP", "DROP_TRAP_ON_CAMP", "DROP_PROPANE_ON_ROOF", "SPLIT_PIN_AND_RAID", "BAIT_WITH_LOOT"]:
				instinctive.append(t)
		if not instinctive.is_empty():
			candidates = instinctive
	return policy.select_tactic(state, candidates, simulation_time_sec, _rng)


func register_world_hazard(world_pos: Vector3, hazard_type: String, severity: float) -> Vector2i:
	var cell := hazard_grid.register_hazard(world_pos, hazard_type, severity, simulation_time_sec)
	var danger := hazard_grid.get_cell_danger(world_pos)
	EventBus.hazard_registered.emit(cell, hazard_type, danger)
	if hazard_type in ["gunshot", "explosion", "noise"]:
		if is_camp_defense_engagement(world_pos):
			camp_defense_heat = clampf(camp_defense_heat + severity * 6.5, 0.0, 45.0)
		elif is_inside_tree():
			var camps := get_tree().get_nodes_in_group("forward_camp")
			if not camps.is_empty() and camps[0] is Node3D:
				var camp_pos := (camps[0] as Node3D).global_position
				var dist := world_pos.distance_to(camp_pos)
				if dist <= 185.0:
					var falloff := clampf(1.0 - (dist / 185.0), 0.15, 1.0)
					add_base_heat(severity * 8.0 * falloff)
			else:
				add_base_heat(severity * 8.0)
		else:
			add_base_heat(severity * 8.0)
	return cell


func register_non_lethal_disruptor(species_id: String, tool_id: String, source_pos: Vector3 = Vector3.INF) -> Dictionary:
	if source_pos != Vector3.INF and is_camp_defense_engagement(source_pos):
		# Zero weapon-habituation learning pollution on pure defensive camp-ring survival!
		return {"effectiveness": 1.0, "ignore_disruptor": false, "lock_on_source": false, "use_count": 0}
	var response := habituation.register_disruptor_use(species_id, tool_id, simulation_time_sec)
	EventBus.habituation_triggered.emit(species_id, tool_id, response)
	return response


func add_base_heat(amount: float) -> void:
	var prev := base_heat
	base_heat = clampf(base_heat + amount, 0.0, 100.0)
	if not is_equal_approx(prev, base_heat):
		EventBus.base_heat_changed.emit(base_heat)


## +1/+2 Replacement Alpha Succession:
## Preserves the species' ENTIRE learned PolicyMatrix intact while unlocking Tier +1/+2 tactics.
## Returns active spawn modes under the hybrid rule (reopened native sector + optional Sector 4 migration).
func promote_replacement_alpha(species_id: String) -> Array[String]:
	var current_tier: int = get_awareness_tier(species_id)
	var new_tier: int = mini(2, current_tier + 1)
	species_awareness_tier[species_id] = new_tier

	var profile: SpeciesProfile = species_profiles.get(species_id, null)
	var policy: PolicyMatrix = policies.get(species_id, null)
	var spawn_modes: Array[String] = ["native_sector_backtrack"]

	if profile != null and policy != null:
		policy.register_tactics(profile.get_tactics_for_awareness_tier(new_tier))
		if profile.can_migrate_to_sector4:
			spawn_modes.append("sector_4_migration")

	EventBus.replacement_alpha_promoted.emit(species_id, new_tier, spawn_modes)
	return spawn_modes


## Live snapshot used by the F3 AI Debug Overlay.
func get_debug_snapshot(species_id: String, state: String = "ENCOUNTER_TENT_DOORWAY") -> Dictionary:
	var policy: PolicyMatrix = policies.get(species_id, null)
	var weights: Dictionary = {}
	if policy != null:
		var profile: SpeciesProfile = species_profiles.get(species_id, null)
		var tactics: Array[String] = profile.get_tactics_for_awareness_tier(get_awareness_tier(species_id)) if profile else []
		for t: String in tactics:
			weights[t] = snappedf(policy.get_effective_weight(state, t, simulation_time_sec), 0.001)
	var max_paranoia: float = 0.0
	for pv: Variant in cell_paranoia.values():
		max_paranoia = maxf(max_paranoia, float(pv))
	return {
		"species_id": species_id,
		"awareness_tier": get_awareness_tier(species_id),
		"base_heat": snappedf(base_heat, 0.1),
		"camp_defense_heat": snappedf(camp_defense_heat, 0.1),
		"max_paranoia": snappedf(max_paranoia, 0.01),
		"radio_jammed": is_radio_comms_jammed(),
		"active_hazard_cells": hazard_grid.get_active_cell_count(),
		"pending_observations": observation_queue.get_pending_count(),
		"committed_observations": observation_queue.total_committed,
		"rejected_non_causal": observation_queue.total_rejected_non_causal,
		"collapsed_rate_limit": observation_queue.total_collapsed_rate_limit,
		"state": state,
		"weights": weights,
	}


func to_dict() -> Dictionary:
	var serialized_policies: Dictionary = {}
	for sp_id: String in policies.keys():
		serialized_policies[sp_id] = policies[sp_id].to_dict()
	var serialized_paranoia: Dictionary = {}
	for p_cell: Vector2i in cell_paranoia.keys():
		serialized_paranoia["%d:%d" % [p_cell.x, p_cell.y]] = float(cell_paranoia[p_cell])
	return {
		"simulation_time_sec": simulation_time_sec,
		"base_heat": base_heat,
		"camp_defense_heat": camp_defense_heat,
		"species_awareness_tier": species_awareness_tier.duplicate(true),
		"provoked_species": provoked_species.duplicate(true),
		"provoked_cells": provoked_cells.duplicate(true),
		"provoked_cell_timers": provoked_cell_timers.duplicate(true),
		"cell_paranoia": serialized_paranoia,
		"policies": serialized_policies,
		"habituation": habituation.to_dict(),
	}


func from_dict(data: Dictionary) -> void:
	simulation_time_sec = float(data.get("simulation_time_sec", 0.0))
	base_heat = float(data.get("base_heat", 0.0))
	camp_defense_heat = float(data.get("camp_defense_heat", 0.0))
	var tiers: Variant = data.get("species_awareness_tier", {})
	if tiers is Dictionary:
		for sp_id: Variant in tiers.keys():
			species_awareness_tier[str(sp_id)] = int(tiers[sp_id])
	provoked_species.clear()
	var prov: Variant = data.get("provoked_species", {})
	if prov is Dictionary:
		for sp_id: Variant in prov.keys():
			provoked_species[str(sp_id)] = bool(prov[sp_id])
	provoked_cells.clear()
	var pcells: Variant = data.get("provoked_cells", {})
	if pcells is Dictionary:
		for ck: Variant in pcells.keys():
			provoked_cells[str(ck)] = bool(pcells[ck])
	provoked_cell_timers.clear()
	var ptimers: Variant = data.get("provoked_cell_timers", {})
	if ptimers is Dictionary:
		for tk: Variant in ptimers.keys():
			provoked_cell_timers[str(tk)] = float(ptimers[tk])
	cell_paranoia.clear()
	var rpar: Variant = data.get("cell_paranoia", {})
	if rpar is Dictionary:
		for pk: Variant in rpar.keys():
			var parts := str(pk).split(":")
			if parts.size() == 2:
				cell_paranoia[Vector2i(int(parts[0]), int(parts[1]))] = float(rpar[pk])
	var raw_policies: Variant = data.get("policies", {})
	if raw_policies is Dictionary:
		for sp_id: Variant in raw_policies.keys():
			var sid := str(sp_id)
			if not policies.has(sid):
				policies[sid] = PolicyMatrix.new(sid)
			policies[sid].from_dict(raw_policies[sp_id])
	var raw_hab: Variant = data.get("habituation", {})
	if raw_hab is Dictionary:
		habituation.from_dict(raw_hab)
