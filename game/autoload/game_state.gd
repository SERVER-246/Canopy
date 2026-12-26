extends Node

## Authoritative campaign state machine for CANOPY.
## Enforces all explicitly locked gameplay rules:
## - 24-Minute Continuous Real-Time Day/Night + Lunar Cycle (18m day/twilight / 6m night)
## - Tent Respawn + Indestructible [RECOVERY PACK] + Destroyed Tent = Ending 3 permadeath
## - 5 Linear Island Sectors + Hybrid Sector-4 Migration & Reopened Backtracking on Cryo-Cooler break
## - Two-Stage [J] Field Research Dossier -> Base Camp Terminal Compilation
## - Sample 9 High-Stakes Siege -> Sample 10 Caldera Climax -> Protocol Clean Sweep -> 4 Endings

const DAY_DURATION_SEC: float = 1080.0   # 18 real-time minutes (Dawn + Day + Golden Dusk)
const NIGHT_DURATION_SEC: float = 360.0  # 6 real-time minutes
const FULL_CYCLE_SEC: float = DAY_DURATION_SEC + NIGHT_DURATION_SEC # 1440s (24 min)
const REST_TIME_MULTIPLIER: float = 6.0
const CLEAN_SURVIVAL_BONUS_CREDITS: int = 200
const VECTOR_STERILIZATION_BONUS_CREDITS: int = 25
const RESEARCH_COMPILATION_BOUNTY: int = 75
const SEQUENTIAL_TIER_GATING: bool = false # Locked Q2.3: True Open World (all 10 Alphas huntable in any order)

const MOON_PHASE_WAXING := "WAXING_QUARTER"
const MOON_PHASE_FULL := "FULL_SILVER_MOON"
const MOON_PHASE_WANING := "WANING_CRESCENT"
const MOON_PHASE_NEW := "NEW_BLACKOUT_MOON"
const MOON_PHASE_BLOOD := "BLOOD_ECLIPSE_MOON"

const ENDING_MERCENARY_PAYOUT := "mercenary_payout"
const ENDING_LAST_STAND := "last_stand"
const ENDING_ENDLESS_CYCLE := "endless_cycle"
const ENDING_APEX_WITNESS := "apex_witness"

# --- Campaign Progression ---
var current_sector: int = 1
var active_camp_clearing: int = 1
var current_act: int = 1
var credits: int = 200
var audio_upgrade_tier: int = 0 # 0 = heavy monster distortion, 1 = clearer, 2 = raw truth
var optics_upgraded: bool = false
var suppressor_upgraded: bool = false
var nv_battery_upgraded: bool = false
var tier4_arsenal_unlocked: bool = false
var eradication_hud_revealed: bool = false
var first_blood_drawn: bool = false
var total_primates_killed: int = 0
var estimated_island_population: int = 60
var completed_sectors: Array[int] = []
var rewarded_sample_deposits: Array[int] = []
var read_field_logs: Array[String] = []
var deployment_briefing_seen: bool = false
var vials_shattered_in_current_sector: bool = false
var mouse_sensitivity_scale: float = 1.0
var saved_player_state: Dictionary = {}

# --- Sample Tracking ---
var stored_samples: Dictionary = {} ## sample_number (int) -> species_id (String) in Cryo-Cooler
var carried_samples: Dictionary = {} ## sample_number (int) -> species_id (String) in Portable Cryo-Case
var lost_species_needing_replacement: Array[String] = []
var sample_9_siege_active: bool = false
var sample_9_siege_completed: bool = false
var backtracking_trails_open: bool = false
var displaced_sector4_species: Array[String] = []

# --- Camp & Death / Respawn Rules ---
var tent_intact: bool = true
var bedroll_installed: bool = true ## Locked Q6.1: Contractor must physically pack & install Bedroll when moving camp!
var cooler_installed: bool = true  ## Locked Q6.1: Contractor must physically pack & install Cryo-Cooler when moving camp!
var camp_perimeter_calm: bool = true
var is_resting: bool = false
var dropped_corpse_loot: Array[Dictionary] = [] ## {pos: Vector3, items: Array}
var discovered_alpha_clues: Dictionary = {} ## species_id -> int (0..3 clues examined)
var discovered_map_circles: Array[Dictionary] = [] ## {x: float, z: float, label: String, kind: String}
var species_research: Dictionary = {} ## species_id -> {progress:int, compiled:bool, sources:Array, notes:Array}
var recovery_pack_data: Dictionary = {} ## {active:bool, pos:[x,y,z], items:Array}

# --- Day / Night Clock ---
var cycle_time_sec: float = 120.0 # Start at bright morning light
var day_count: int = 1
var _was_night: bool = false
var _last_moon_phase_id: String = MOON_PHASE_WAXING

# --- Act III & Ending Flags ---
var extractor_truth_discovered: bool = false
var clean_sweep_completed: bool = false
var extracted_for_payout: bool = false
var attacked_sanitation_squad: bool = false
var satellite_uplink_sent: bool = false
var lz_ambush_rigged: bool = false
var death_faked: bool = false
var active_ending_id: String = ""


func reset_campaign() -> void:
	current_sector = 1
	active_camp_clearing = 1
	current_act = 1
	credits = 200
	audio_upgrade_tier = 0
	optics_upgraded = false
	suppressor_upgraded = false
	nv_battery_upgraded = false
	tier4_arsenal_unlocked = false
	eradication_hud_revealed = false
	first_blood_drawn = false
	total_primates_killed = 0
	completed_sectors.clear()
	rewarded_sample_deposits.clear()
	read_field_logs.clear()
	deployment_briefing_seen = false
	vials_shattered_in_current_sector = false
	saved_player_state.clear()
	stored_samples.clear()
	carried_samples.clear()
	lost_species_needing_replacement.clear()
	sample_9_siege_active = false
	sample_9_siege_completed = false
	backtracking_trails_open = false
	displaced_sector4_species.clear()
	tent_intact = true
	bedroll_installed = true
	cooler_installed = true
	camp_perimeter_calm = true
	is_resting = false
	dropped_corpse_loot.clear()
	discovered_alpha_clues.clear()
	discovered_map_circles.clear()
	species_research.clear()
	recovery_pack_data.clear()
	cycle_time_sec = 120.0
	day_count = 1
	_was_night = false
	_last_moon_phase_id = get_moon_phase_id()
	extractor_truth_discovered = false
	clean_sweep_completed = false
	extracted_for_payout = false
	attacked_sanitation_squad = false
	satellite_uplink_sent = false
	lz_ambush_rigged = false
	death_faked = false
	active_ending_id = ""


func _physics_process(delta: float) -> void:
	advance_clock(delta)


func advance_clock(delta: float) -> void:
	if not active_ending_id.is_empty():
		return
	var multiplier: float = 1.0
	if is_resting:
		if not camp_perimeter_calm:
			is_resting = false
		else:
			multiplier = REST_TIME_MULTIPLIER

	cycle_time_sec += delta * multiplier
	if cycle_time_sec >= FULL_CYCLE_SEC:
		cycle_time_sec = fmod(cycle_time_sec, FULL_CYCLE_SEC)
		day_count += 1

	var now_night := is_night()
	if now_night != _was_night:
		_was_night = now_night
		EventBus.day_night_phase_changed.emit(now_night, day_count)
	var cur_moon := get_moon_phase_id()
	if cur_moon != _last_moon_phase_id:
		_last_moon_phase_id = cur_moon
		EventBus.moon_phase_changed.emit(cur_moon, day_count)


func is_night() -> bool:
	return cycle_time_sec >= DAY_DURATION_SEC


func get_normalized_time_of_day() -> float:
	return clampf(cycle_time_sec / FULL_CYCLE_SEC, 0.0, 1.0)


func get_hour_24() -> float:
	if cycle_time_sec <= DAY_DURATION_SEC:
		return 6.0 + (cycle_time_sec / DAY_DURATION_SEC) * 13.0
	var night_t: float = (cycle_time_sec - DAY_DURATION_SEC) / maxf(1.0, NIGHT_DURATION_SEC)
	return fmod(19.0 + night_t * 11.0, 24.0)


## Continuous 0..1 daylight curve with gradual Dawn (0..120s) and Golden Dusk (900..1130s).
func get_daylight_factor() -> float:
	var t := fmod(maxf(0.0, cycle_time_sec), FULL_CYCLE_SEC)
	if t < 120.0:
		return lerpf(0.16, 1.0, smoothstep(0.0, 120.0, t))
	if t <= 900.0:
		return 1.0
	if t <= 1130.0:
		return lerpf(1.0, 0.0, smoothstep(900.0, 1130.0, t))
	if t >= 1390.0:
		return lerpf(0.0, 0.16, smoothstep(1390.0, FULL_CYCLE_SEC, t))
	return 0.0


## Peaks during Dawn & Golden Dusk (Q7-A stealth window: -30% diurnal ape vision).
func get_twilight_factor() -> float:
	var t := fmod(maxf(0.0, cycle_time_sec), FULL_CYCLE_SEC)
	var dusk := smoothstep(885.0, 965.0, t) * (1.0 - smoothstep(1055.0, 1130.0, t))
	var dawn := 0.0
	if t < 150.0:
		dawn = 1.0 - smoothstep(45.0, 140.0, t)
	elif t >= 1380.0:
		dawn = smoothstep(1380.0, FULL_CYCLE_SEC, t)
	return clampf(maxf(dusk, dawn), 0.0, 1.0)


func get_darkness_factor() -> float:
	return 1.0 - get_daylight_factor()


func get_moon_phase_id() -> String:
	if (day_count >= 5 and day_count % 5 == 0) or (current_act >= 2 and day_count >= 4 and day_count % 4 == 0):
		return MOON_PHASE_BLOOD
	match (day_count - 1) % 4:
		0:
			return MOON_PHASE_WAXING
		1:
			return MOON_PHASE_FULL
		2:
			return MOON_PHASE_WANING
		_:
			return MOON_PHASE_NEW


func get_moon_phase_display_name() -> String:
	match get_moon_phase_id():
		MOON_PHASE_FULL:
			return "Full Silver Moon (+Nocturnal Vision)"
		MOON_PHASE_NEW:
			return "New Blackout Moon (Pitch Dark / Thermal)"
		MOON_PHASE_BLOOD:
			return "Blood Eclipse Moon (High Crimson Aggro)"
		MOON_PHASE_WANING:
			return "Waning Crescent"
		_:
			return "Waxing Quarter"


func get_moon_light_energy_multiplier() -> float:
	match get_moon_phase_id():
		MOON_PHASE_FULL:
			return 1.68
		MOON_PHASE_NEW:
			return 0.25
		MOON_PHASE_BLOOD:
			return 0.90
		_:
			return 1.0


func set_camp_perimeter_calm(calm: bool) -> void:
	camp_perimeter_calm = calm
	if not calm and is_resting:
		is_resting = false


func try_start_rest() -> bool:
	if not tent_intact or not bedroll_installed or not camp_perimeter_calm:
		is_resting = false
		return false
	is_resting = true
	return true


func stop_rest() -> void:
	is_resting = false


func add_credits(amount: int) -> void:
	credits = maxi(0, credits + amount)
	EventBus.credits_changed.emit(credits)


func spend_credits(amount: int) -> bool:
	if amount < 0 or credits < amount:
		return false
	credits -= amount
	EventBus.credits_changed.emit(credits)
	return true


func mark_first_blood() -> void:
	first_blood_drawn = true


func record_primate_kill(is_alpha: bool = false, species_id: String = "") -> void:
	first_blood_drawn = true
	total_primates_killed += 1
	var bounty: int = 40 if current_act <= 1 else 30
	if is_alpha:
		# Total Alpha sample value (kill + Cryo deposit): $450 (#01-08 = $300 + $150) / $600 (#09-10 Gorillas = $400 + $200)!
		var is_apex_gorilla := species_id in ["western_lowland_gorilla", "eastern_mountain_gorilla"]
		bounty = 400 if is_apex_gorilla else 300
	add_credits(bounty)
	EventBus.bounty_awarded.emit(bounty, "ALPHA TARGET DOWN" if is_alpha else "CARRIER NEUTRALIZED")


## Locked Q4.2: Destroying/incinerating a dead primate corpse awards +$25 framed as "clearing Strain-09 vectors"!
func record_corpse_sterilization() -> void:
	add_credits(VECTOR_STERILIZATION_BONUS_CREDITS)
	EventBus.bounty_awarded.emit(VECTOR_STERILIZATION_BONUS_CREDITS, "STRAIN-09 VECTOR STERILIZED")


func register_map_circle(world_pos: Vector3, label: String, kind: String = "clue") -> void:
	for c: Dictionary in discovered_map_circles:
		if Vector2(float(c["x"]) - world_pos.x, float(c["z"]) - world_pos.z).length() < 18.0 and str(c["label"]) == label:
			return
	discovered_map_circles.append({"x": world_pos.x, "z": world_pos.z, "label": label, "kind": kind})


func get_species_research_entry(species_id: String) -> Dictionary:
	if not species_research.has(species_id):
		return {"progress": 0, "compiled": false, "sources": [], "notes": []}
	return (species_research[species_id] as Dictionary).duplicate(true)


## Stage 1 (Field Notes -> [J]): Record observations via [B] Scout (+40%), [E] Clue (+35%), or Combat (+35%).
func record_species_behavior_observation(species_id: String, source: String, note: String, pct_gain: int = 35) -> int:
	if species_id.is_empty():
		return 0
	var entry: Dictionary = species_research.get(species_id, {
		"progress": 0,
		"compiled": false,
		"sources": [],
		"notes": [],
	})
	var sources: Array = entry.get("sources", [])
	var notes: Array = entry.get("notes", [])
	var dedupe_key := source if note.is_empty() else ("%s:%s" % [source, note.left(32)])
	var gained := 0
	if not sources.has(dedupe_key):
		sources.append(dedupe_key)
		gained = clampi(pct_gain, 5, 100)
	if not note.is_empty() and not notes.has(note):
		notes.append(note)
	entry["progress"] = mini(100, int(entry.get("progress", 0)) + gained)
	entry["sources"] = sources
	entry["notes"] = notes
	species_research[species_id] = entry
	EventBus.research_progress_updated.emit(species_id, int(entry["progress"]), bool(entry.get("compiled", false)))
	return int(entry["progress"])


## Stage 2 (Powered Base Camp Terminal): Compile any 100% documented species into full containment profile (+$60).
func compile_all_ready_containment_profiles() -> Array[String]:
	var newly_compiled: Array[String] = []
	var total_compiled: int = 0
	for sp_id: Variant in species_research.keys():
		var k := str(sp_id)
		var entry: Dictionary = species_research[k]
		if int(entry.get("progress", 0)) >= 100 and not bool(entry.get("compiled", false)):
			entry["compiled"] = true
			species_research[k] = entry
			newly_compiled.append(k)
			add_credits(RESEARCH_COMPILATION_BOUNTY)
			EventBus.bounty_awarded.emit(RESEARCH_COMPILATION_BOUNTY, "%s PROFILE COMPILED" % k.to_upper())
			EventBus.research_progress_updated.emit(k, 100, true)
		if bool(entry.get("compiled", false)):
			total_compiled += 1
	if total_compiled >= 6 and not extractor_truth_discovered:
		discover_extractor_truth()
	return newly_compiled


func get_compiled_profile_count() -> int:
	var c := 0
	for entry: Variant in species_research.values():
		if entry is Dictionary and bool(entry.get("compiled", false)):
			c += 1
	return c


func get_population_eradication_percent() -> float:
	return clampf((float(total_primates_killed) / float(maxi(1, estimated_island_population))) * 100.0, 0.0, 100.0)


func set_carried_samples(vials: Dictionary) -> void:
	carried_samples.clear()
	for k: Variant in vials.keys():
		carried_samples[int(k)] = str(vials[k])


func get_total_secured_sample_count() -> int:
	var merged: Dictionary = {}
	for k: Variant in stored_samples.keys():
		merged[int(k)] = true
	for k: Variant in carried_samples.keys():
		merged[int(k)] = true
	return merged.size()


func has_secured_species_sample(species_id: String) -> bool:
	if lost_species_needing_replacement.has(species_id):
		return false
	for sp: Variant in stored_samples.values():
		if str(sp) == species_id:
			return true
	for sp: Variant in carried_samples.values():
		if str(sp) == species_id:
			return true
	return false


func capture_player_state(player: Node) -> void:
	if player != null and player.has_method("to_state_dict"):
		saved_player_state = player.to_state_dict()


func apply_player_state(player: Node) -> void:
	if player == null:
		return
	if "mouse_sensitivity_scale" in player:
		player.mouse_sensitivity_scale = mouse_sensitivity_scale
	if not saved_player_state.is_empty() and player.has_method("apply_state_dict"):
		player.apply_state_dict(saved_player_state)


func store_sample(sample_number: int, species_id: String) -> void:
	stored_samples[sample_number] = species_id
	carried_samples.erase(sample_number)
	lost_species_needing_replacement.erase(species_id)
	if not rewarded_sample_deposits.has(sample_number):
		rewarded_sample_deposits.append(sample_number)
		var deposit_bounty: int = 200 if (sample_number >= 9 or species_id in ["western_lowland_gorilla", "eastern_mountain_gorilla"]) else 150
		add_credits(deposit_bounty)
		EventBus.bounty_awarded.emit(deposit_bounty, "SAMPLE #%02d CHILLED" % sample_number)
	EventBus.sample_extracted.emit(sample_number, species_id)

	var count := get_total_secured_sample_count()
	if count >= 4 and current_act < 2:
		current_act = 2

	# Sample 9 High-Stakes Siege trigger (Q7a-I: ALWAYS forces Siege even on multi-vial deposit 8 -> 10!)
	if count >= 9 and not sample_9_siege_completed and not sample_9_siege_active:
		sample_9_siege_active = true
		set_camp_perimeter_calm(false)
		EventBus.sample_9_siege_triggered.emit(current_sector)

	# Sample 10 Climax Complete -> Unlock Tier-4 Arsenal & Protocol Clean Sweep ONLY after Sample 9 Siege!
	if count >= 10 and sample_9_siege_completed:
		_unlock_act3_clean_sweep()


func _unlock_act3_clean_sweep() -> void:
	current_act = 3
	var newly_unlocked := not tier4_arsenal_unlocked
	tier4_arsenal_unlocked = true
	if newly_unlocked:
		EventBus.tier4_arsenal_dropped.emit()


## Q7b-II: Flip HUD from STRAIN-09 to ERADICATION % when entering Heartland Sanctuary Cave or inspecting dead Alpha.
func reveal_eradication_hud() -> void:
	if eradication_hud_revealed:
		return
	eradication_hud_revealed = true
	EventBus.hud_eradication_glitch_triggered.emit(get_population_eradication_percent())


func complete_sample_9_siege() -> void:
	sample_9_siege_active = false
	sample_9_siege_completed = true
	set_camp_perimeter_calm(true)
	if get_total_secured_sample_count() >= 10 and not tier4_arsenal_unlocked:
		_unlock_act3_clean_sweep()


## Called when apes smash the Cryo-Cooler during a Silent Raid or the Sample 9 Siege.
## Shatters up to `max_broken` stored vials, opens BOTH Sector 4 migration AND Sector 1-3
## backtracking trails, and promotes replacement Alphas to +1/+2 Learned Awareness.
func shatter_stored_samples(max_broken: int = 4, blackboard: Node = null) -> Array[String]:
	var shattered_species: Array[String] = []
	var keys: Array = stored_samples.keys()
	keys.sort()
	# Prefer breaking earlier samples first while keeping progression fair
	var to_break: int = mini(max_broken, keys.size())
	if to_break > 0:
		vials_shattered_in_current_sector = true
	for i: int in range(to_break):
		var sample_num: int = int(keys[i])
		var sp_id: String = str(stored_samples[sample_num])
		stored_samples.erase(sample_num)
		shattered_species.append(sp_id)
		if not lost_species_needing_replacement.has(sp_id):
			lost_species_needing_replacement.append(sp_id)

		# Hybrid replacement rule: open backtracking trails AND migrate mobile troops into Sector 4
		backtracking_trails_open = true
		if blackboard != null and blackboard.has_method("promote_replacement_alpha"):
			var spawn_modes: Array = blackboard.promote_replacement_alpha(sp_id)
			if spawn_modes.has("sector_4_migration") and not displaced_sector4_species.has(sp_id):
				displaced_sector4_species.append(sp_id)

	return shattered_species


func can_advance_to_sector(target_sector: int) -> bool:
	if target_sector < 1 or target_sector > 5:
		return false
	if target_sector < current_sector:
		return backtracking_trails_open
	if target_sector == current_sector:
		return true
	var secured_count := get_total_secured_sample_count()
	# Linear gate requirements per sector (counts BOTH Cryo-Cooler + carried Portable Cryo-Case!)
	match target_sector:
		2:
			return secured_count >= 2
		3:
			return secured_count >= 5
		4:
			return secured_count >= 7
		5:
			return secured_count >= 9 and sample_9_siege_completed
	return false


func advance_to_sector(target_sector: int) -> bool:
	if not can_advance_to_sector(target_sector):
		return false
	var prev_sector := current_sector
	if target_sector > prev_sector and not completed_sectors.has(prev_sector):
		completed_sectors.append(prev_sector)
		if not vials_shattered_in_current_sector and lost_species_needing_replacement.is_empty():
			add_credits(CLEAN_SURVIVAL_BONUS_CREDITS)
			EventBus.radio_voice_line.emit(
				"VOICE",
				"Clean Survival Bonus (+$%d) credited — all Sector %d sample vials secured unbroken." % [CLEAN_SURVIVAL_BONUS_CREDITS, prev_sector],
				5.0
			)
		vials_shattered_in_current_sector = false

	current_sector = target_sector
	if current_sector >= 3 and current_act < 2:
		current_act = 2
	if current_sector >= 5:
		current_act = 3
	EventBus.sector_changed.emit(current_sector)
	return true


## Locked Death / Respawn Rule:
## - Attacked Sanitation Squad without uplink -> Ending 2 (Last Stand in the Mud).
## - Contract terminated for leaving island perimeter or Tent destroyed -> Ending 3 (The Endless Cycle).
## - Tent intact -> Respawn at Tent, dropped gear remains at death_pos for apes to steal.
func handle_player_death(death_pos: Vector3, dropped_items: Array, tent_spawn_pos: Vector3, force_final_failure: bool = false) -> String:
	dropped_corpse_loot.append({
		"pos": death_pos,
		"items": dropped_items.duplicate(true),
	})
	EventBus.player_died.emit(death_pos, dropped_items)

	if attacked_sanitation_squad and not satellite_uplink_sent:
		return trigger_ending(ENDING_LAST_STAND)

	if not tent_intact or not bedroll_installed or force_final_failure:
		return trigger_ending(ENDING_ENDLESS_CYCLE)

	# 22-I + Clause #409-B Signal Order Contract:
	# IslandBlackboard.on_new_mercenary_respawn() MUST run BEFORE EventBus.player_respawned emits!
	advance_clock(120.0)
	if has_node("/root/IslandBlackboard"):
		get_node("/root/IslandBlackboard").on_new_mercenary_respawn(tent_spawn_pos, death_pos, sample_9_siege_active)
	EventBus.player_respawned.emit(tent_spawn_pos)
	return "respawned_at_tent"


func discover_extractor_truth() -> void:
	if extractor_truth_discovered:
		return
	extractor_truth_discovered = true
	EventBus.extractor_truth_discovered.emit()
	reveal_eradication_hud()


func evaluate_ending() -> String:
	if not active_ending_id.is_empty():
		return active_ending_id
	if extractor_truth_discovered and satellite_uplink_sent and lz_ambush_rigged and death_faked:
		return trigger_ending(ENDING_APEX_WITNESS)
	if clean_sweep_completed and extracted_for_payout:
		return trigger_ending(ENDING_MERCENARY_PAYOUT)
	if attacked_sanitation_squad and not satellite_uplink_sent:
		return trigger_ending(ENDING_LAST_STAND)
	return ""


func trigger_ending(ending_id: String) -> String:
	active_ending_id = ending_id
	is_resting = false
	EventBus.ending_triggered.emit(ending_id)
	return ending_id


func to_dict() -> Dictionary:
	return {
		"current_sector": current_sector,
		"active_camp_clearing": active_camp_clearing,
		"current_act": current_act,
		"credits": credits,
		"audio_upgrade_tier": audio_upgrade_tier,
		"optics_upgraded": optics_upgraded,
		"suppressor_upgraded": suppressor_upgraded,
		"nv_battery_upgraded": nv_battery_upgraded,
		"tier4_arsenal_unlocked": tier4_arsenal_unlocked,
		"eradication_hud_revealed": eradication_hud_revealed,
		"first_blood_drawn": first_blood_drawn,
		"total_primates_killed": total_primates_killed,
		"completed_sectors": completed_sectors.duplicate(),
		"rewarded_sample_deposits": rewarded_sample_deposits.duplicate(),
		"read_field_logs": read_field_logs.duplicate(),
		"deployment_briefing_seen": true,
		"vials_shattered_in_current_sector": vials_shattered_in_current_sector,
		"mouse_sensitivity_scale": mouse_sensitivity_scale,
		"saved_player_state": saved_player_state.duplicate(true),
		"stored_samples": stored_samples.duplicate(true),
		"carried_samples": carried_samples.duplicate(true),
		"lost_species_needing_replacement": lost_species_needing_replacement.duplicate(),
		"sample_9_siege_active": sample_9_siege_active,
		"sample_9_siege_completed": sample_9_siege_completed,
		"backtracking_trails_open": backtracking_trails_open,
		"displaced_sector4_species": displaced_sector4_species.duplicate(),
		"tent_intact": tent_intact,
		"bedroll_installed": bedroll_installed,
		"cooler_installed": cooler_installed,
		"discovered_alpha_clues": discovered_alpha_clues.duplicate(true),
		"discovered_map_circles": discovered_map_circles.duplicate(true),
		"species_research": species_research.duplicate(true),
		"recovery_pack_data": recovery_pack_data.duplicate(true),
		"cycle_time_sec": cycle_time_sec,
		"day_count": day_count,
		"last_moon_phase_id": _last_moon_phase_id,
		"extractor_truth_discovered": extractor_truth_discovered,
		"clean_sweep_completed": clean_sweep_completed,
		"satellite_uplink_sent": satellite_uplink_sent,
		"lz_ambush_rigged": lz_ambush_rigged,
		"death_faked": death_faked,
		"active_ending_id": active_ending_id,
	}


func from_dict(data: Dictionary) -> void:
	current_sector = int(data.get("current_sector", 1))
	active_camp_clearing = clampi(int(data.get("active_camp_clearing", current_sector)), 1, 5)
	current_act = int(data.get("current_act", 1))
	credits = int(data.get("credits", 200))
	audio_upgrade_tier = int(data.get("audio_upgrade_tier", 0))
	optics_upgraded = bool(data.get("optics_upgraded", false))
	suppressor_upgraded = bool(data.get("suppressor_upgraded", false))
	nv_battery_upgraded = bool(data.get("nv_battery_upgraded", false))
	tier4_arsenal_unlocked = bool(data.get("tier4_arsenal_unlocked", false))
	eradication_hud_revealed = bool(data.get("eradication_hud_revealed", false))
	first_blood_drawn = bool(data.get("first_blood_drawn", false))
	total_primates_killed = int(data.get("total_primates_killed", 0))
	completed_sectors.clear()
	for sec: Variant in data.get("completed_sectors", []):
		completed_sectors.append(int(sec))
	rewarded_sample_deposits.clear()
	for sn: Variant in data.get("rewarded_sample_deposits", []):
		rewarded_sample_deposits.append(int(sn))
	read_field_logs.clear()
	for lg: Variant in data.get("read_field_logs", []):
		read_field_logs.append(str(lg))
	deployment_briefing_seen = bool(data.get("deployment_briefing_seen", true))
	vials_shattered_in_current_sector = bool(data.get("vials_shattered_in_current_sector", false))
	mouse_sensitivity_scale = clampf(float(data.get("mouse_sensitivity_scale", 1.0)), 0.3, 3.0)
	var raw_player: Variant = data.get("saved_player_state", {})
	saved_player_state = raw_player.duplicate(true) if raw_player is Dictionary else {}
	stored_samples.clear()
	var raw_samples: Variant = data.get("stored_samples", {})
	if raw_samples is Dictionary:
		for k: Variant in raw_samples.keys():
			stored_samples[int(k)] = str(raw_samples[k])
	carried_samples.clear()
	var raw_carried: Variant = data.get("carried_samples", {})
	if raw_carried is Dictionary:
		for k: Variant in raw_carried.keys():
			carried_samples[int(k)] = str(raw_carried[k])
	lost_species_needing_replacement.clear()
	for s: Variant in data.get("lost_species_needing_replacement", []):
		lost_species_needing_replacement.append(str(s))
	sample_9_siege_active = bool(data.get("sample_9_siege_active", false))
	sample_9_siege_completed = bool(data.get("sample_9_siege_completed", false))
	backtracking_trails_open = bool(data.get("backtracking_trails_open", false))
	displaced_sector4_species.clear()
	for s: Variant in data.get("displaced_sector4_species", []):
		displaced_sector4_species.append(str(s))
	tent_intact = bool(data.get("tent_intact", true))
	bedroll_installed = bool(data.get("bedroll_installed", true))
	cooler_installed = bool(data.get("cooler_installed", true))
	discovered_alpha_clues.clear()
	var raw_clues: Variant = data.get("discovered_alpha_clues", {})
	if raw_clues is Dictionary:
		for ck: Variant in raw_clues.keys():
			discovered_alpha_clues[str(ck)] = int(raw_clues[ck])
	discovered_map_circles.clear()
	var raw_circles: Variant = data.get("discovered_map_circles", [])
	if raw_circles is Array:
		for mc: Variant in raw_circles:
			if mc is Dictionary:
				discovered_map_circles.append((mc as Dictionary).duplicate(true))
	species_research.clear()
	var raw_research: Variant = data.get("species_research", {})
	if raw_research is Dictionary:
		for rk: Variant in raw_research.keys():
			if raw_research[rk] is Dictionary:
				species_research[str(rk)] = (raw_research[rk] as Dictionary).duplicate(true)
	recovery_pack_data.clear()
	var raw_pack: Variant = data.get("recovery_pack_data", {})
	if raw_pack is Dictionary:
		recovery_pack_data = raw_pack.duplicate(true)
	cycle_time_sec = float(data.get("cycle_time_sec", 120.0))
	day_count = int(data.get("day_count", 1))
	_was_night = is_night()
	_last_moon_phase_id = str(data.get("last_moon_phase_id", get_moon_phase_id()))
	extractor_truth_discovered = bool(data.get("extractor_truth_discovered", false))
	clean_sweep_completed = bool(data.get("clean_sweep_completed", false))
	satellite_uplink_sent = bool(data.get("satellite_uplink_sent", false))
	lz_ambush_rigged = bool(data.get("lz_ambush_rigged", false))
	death_faked = bool(data.get("death_faked", false))
	active_ending_id = str(data.get("active_ending_id", ""))
