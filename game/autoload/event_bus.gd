extends Node

## Global decoupled signal hub so gameplay, Learning AI, HUD, and audio overlay
## remain cleanly separated and easy to synchronize over co-op in Phase 4.

# --- Learning AI & World Signals ---
signal combat_outcome_reported(observation: Dictionary)
signal policy_updated(species_id: String, state: String, tactic: String, new_weight: float)
signal habituation_triggered(species_id: String, tool_id: String, response: Dictionary)
signal hazard_registered(cell: Vector2i, hazard_type: String, danger: float)
signal replacement_alpha_promoted(species_id: String, new_tier: int, spawn_modes: Array)

# --- Camp, Cryo-Cooler & Raid Signals ---
signal generator_state_changed(is_running: bool, fuel_ratio: float)
signal base_heat_changed(new_heat: float)
signal cryo_vial_state_changed(stored_count: int, spoilage_remaining_sec: float, powered: bool)
signal silent_raid_started(sector: int, raiders: Array)
signal radio_alarm_chirp(sensor_type: String, source_pos: Vector3)
signal supply_pod_ordered(item_id: String, cost: int)
signal supply_pod_landed(landing_pos: Vector3, item_id: String)
signal sample_9_siege_triggered(sector: int)
signal sample_9_siege_status_changed(elapsed_sec: float, captains_spawned: bool, captains_remaining: int, active_raiders: int)
signal tier4_arsenal_dropped()
signal hit_feedback(hit_type: String) ## normal | weakspot_pierce | armor_glance
signal perimeter_warning_changed(in_water_warning: bool, countdown_sec: float, chopper_dispatched: bool)
signal tent_integrity_changed(intact: bool, hp: float, reinforced_level: int)

# --- Player, Progression & Story Signals ---
signal player_damaged(amount: float, source_type: String, attacker_pos: Vector3)
signal player_trauma_changed(trauma_state: Dictionary)
signal player_died(death_pos: Vector3, dropped_items: Array)
signal player_respawned(spawn_pos: Vector3)
signal sample_extracted(sample_number: int, species_id: String)
signal sector_changed(new_sector: int)
signal day_night_phase_changed(is_night: bool, day_count: int)
signal moon_phase_changed(phase_id: String, night_count: int)
signal research_progress_updated(species_id: String, pct: int, compiled: bool)
signal dossier_requested()
signal credits_changed(new_credits: int)
signal bounty_awarded(amount: int, reason: String)
signal field_log_opened(title: String, body: String)
signal digital_tracking_map_requested()
signal alpha_clue_inspected(species_id: String, clue_stage: int, alpha_pos: Vector3)
signal weapon_retention_struggle_started(duration_sec: float)
signal extractor_truth_discovered()
signal hud_eradication_glitch_triggered(eradication_percent: float)
signal radio_voice_line(speaker: String, text: String, duration_sec: float)
signal ending_triggered(ending_id: String)

# --- Presentation / Swappable Audio Hooks ---
signal audio_cue_requested(cue_id: String, world_pos: Vector3, loudness: float)
