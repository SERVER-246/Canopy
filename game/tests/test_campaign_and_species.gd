class_name TestCampaignAndSpecies
extends TestSuiteBase


func run_all(game_state: Node, blackboard: Node, audio_director: Node) -> void:
	print("[Suite] TestCampaignAndSpecies")
	_test_all_10_species_profiles(blackboard)
	_test_day_night_cycle_and_rest_interruption(game_state)
	_test_death_tent_respawn_vs_endless_cycle(game_state)
	_test_sample9_siege_hybrid_replacement_and_continuity(game_state, blackboard)
	_test_all_four_endings_and_audio_twist(game_state, audio_director)


func _test_all_10_species_profiles(blackboard: Node) -> void:
	blackboard.initialize_island()
	assert_eq(blackboard.species_profiles.size(), 10, "Exactly 10 canon primate species loaded")
	var rig_set: Dictionary = {}
	for n: int in range(1, 11):
		var sp := SpeciesRegistry.get_by_sample_number(n, blackboard.species_profiles)
		assert_true(sp != null, "Sample #%02d resolves to a valid SpeciesProfile" % n)
		if sp != null:
			rig_set[sp.rig_archetype] = true
			assert_true(blackboard.get_policy(sp.species_id) != null, "Species %s has PolicyMatrix" % sp.species_id)
	assert_eq(rig_set.size(), 4, "All 10 species map cleanly onto exactly 4 shared Blender rigs")

	var tapanuli: SpeciesProfile = blackboard.get_profile("tapanuli_orangutan")
	assert_true(tapanuli.thermal_mud_mask_capable, "Tapanuli Orangutan supports wet mud thermal masking")

	var mtn_gorilla: SpeciesProfile = blackboard.get_profile("eastern_mountain_gorilla")
	assert_true(mtn_gorilla.can_ram_player and mtn_gorilla.small_arms_damage_multiplier <= 0.4, "Mountain Gorilla tanks small arms and rams player")


func _test_day_night_cycle_and_rest_interruption(game_state: Node) -> void:
	game_state.reset_campaign()
	assert_approx(game_state.DAY_DURATION_SEC, 1080.0, 0.01, "Day duration is 18 minutes (1080s)")
	assert_approx(game_state.NIGHT_DURATION_SEC, 360.0, 0.01, "Night duration is 6 minutes (360s)")
	assert_false(game_state.is_night(), "Starts in daytime")

	# Resting succeeds when tent intact and perimeter calm
	assert_true(game_state.try_start_rest(), "Player can rest when tent intact and camp calm")
	game_state.advance_clock(170.0) # 170 * 6 = 1020s -> 120 + 1020 = 1140s (>= 1080s Night!)
	assert_true(game_state.is_night(), "Clock transitions cleanly to night after 1080s")

	# Raid interrupts rest immediately
	game_state.set_camp_perimeter_calm(false)
	assert_false(game_state.is_resting, "Active raid immediately cancels tent resting")
	assert_false(game_state.try_start_rest(), "Cannot start resting while perimeter is under threat")


func _test_death_tent_respawn_vs_endless_cycle(game_state: Node) -> void:
	game_state.reset_campaign()
	game_state.tent_intact = true
	var r1: String = game_state.handle_player_death(Vector3(40, 0, -25), ["bolt_rifle", "frag_grenade"], Vector3.ZERO)
	assert_eq(r1, "respawned_at_tent", "Dying with intact tent respawns player at tent")
	assert_eq(game_state.dropped_corpse_loot.size(), 1, "Dropped gear left at death position for apes to loot")
	assert_eq(game_state.active_ending_id, "", "No ending triggered while tent stands")

	game_state.tent_intact = false
	var r2: String = game_state.handle_player_death(Vector3(12, 0, 8), ["flare_gun"], Vector3.ZERO)
	assert_eq(r2, game_state.ENDING_ENDLESS_CYCLE, "Dying with destroyed tent triggers Ending 3 (The Endless Cycle)")


func _test_sample9_siege_hybrid_replacement_and_continuity(game_state: Node, blackboard: Node) -> void:
	game_state.reset_campaign()
	blackboard.initialize_island()

	# Train common_chimpanzee PolicyMatrix before Sample 9 shatter
	for i: int in range(3):
		blackboard.report_combat_outcome(
			"common_chimpanzee",
			"ENCOUNTER_TENT_DOORWAY",
			"APPROACH_FRONT_DOOR",
			"CASUALTY",
			0.0,
			true
		)
		blackboard.step_simulation(2.0) # flushes observation queue
		blackboard.step_simulation(45.0) # advance past 45s encounter window

	var chimp_policy: PolicyMatrix = blackboard.get_policy("common_chimpanzee")
	var learned_door_weight := chimp_policy.get_long_term_weight("ENCOUNTER_TENT_DOORWAY", "APPROACH_FRONT_DOOR")
	assert_true(learned_door_weight < 0.35, "Chimps learned doorway avoidance before Sample 9")

	# Store 9 samples -> triggers Sample 9 Siege
	var ordered: Array[String] = [
		"siamang", "white_cheeked_gibbon", "bornean_orangutan", "sumatran_orangutan",
		"tapanuli_orangutan", "bonobo", "common_chimpanzee", "western_chimpanzee", "western_lowland_gorilla"
	]
	for idx: int in range(ordered.size()):
		game_state.store_sample(idx + 1, ordered[idx])

	assert_true(game_state.sample_9_siege_active, "Storing 9th sample triggers Sample 9 High-Stakes Siege")
	assert_false(game_state.can_advance_to_sector(5), "Cannot enter Sector 5 Caldera before completing Sample 9 Siege")

	# Simulate Cryo-Cooler smashed -> shatters 4 vials, opens hybrid backtracking + Sector 4 migration
	var broken: Array[String] = game_state.shatter_stored_samples(4, blackboard)
	assert_eq(broken.size(), 4, "Cryo-Cooler shatter breaks 4 stored vials")
	assert_eq(game_state.stored_samples.size(), 5, "5 vials remain after 4 shatter")
	assert_true(game_state.backtracking_trails_open, "Backtracking trails reopen to Sectors 1-3")
	assert_true(game_state.displaced_sector4_species.has("siamang"), "Mobile species migrate to Sector 4 perimeter")
	assert_eq(blackboard.get_awareness_tier("siamang"), 1, "Replacement Siamang promoted to +1 Awareness")

	# Verify Bonobo (specialist) uses native backtrack only, while Chimp uses BOTH
	var bonobo_modes: Array[String] = blackboard.promote_replacement_alpha("bonobo")
	var chimp_modes: Array[String] = blackboard.promote_replacement_alpha("common_chimpanzee")
	assert_false(bonobo_modes.has("sector_4_migration"), "Bonobo marsh specialist stays in reopened native sector")
	assert_true(chimp_modes.has("sector_4_migration") and chimp_modes.has("native_sector_backtrack"), "Chimp uses hybrid Sector 4 migration + reopened Sector 3")
	assert_approx(
		blackboard.get_policy("common_chimpanzee").get_long_term_weight("ENCOUNTER_TENT_DOORWAY", "APPROACH_FRONT_DOOR"),
		learned_door_weight,
		0.0001,
		"Replacement Alpha preserves species PolicyMatrix completely intact"
	)


func _test_all_four_endings_and_audio_twist(game_state: Node, audio_director: Node) -> void:
	# Audio twist verification
	var t0: Dictionary = audio_director.set_audio_upgrade_tier(0)
	assert_true(bool(t0["distortion_enabled"]), "Audio Tier 0 enables monstrous PrimateBus distortion")
	var t2: Dictionary = audio_director.set_audio_upgrade_tier(2)
	assert_false(bool(t2["distortion_enabled"]) or bool(t2["pitch_enabled"]), "Audio Tier 2 exposes raw realistic primate audio")

	# Ending 1: Mercenary's Payout (Q7a-I: Sample 9 Siege required; Q7b-II: HUD flip on cave/inspection)
	game_state.reset_campaign()
	for n: int in range(1, 11):
		game_state.store_sample(n, SpeciesRegistry.CANON_IDS[n - 1])
	assert_true(game_state.sample_9_siege_active, "Q7a-I: Sample #09 forces Coalition Siege even on batch deposits")
	assert_false(game_state.tier4_arsenal_unlocked, "Q7a-I: Tier-4 remains locked until Sample 9 Siege completes")
	game_state.complete_sample_9_siege()
	assert_true(game_state.tier4_arsenal_unlocked, "10th sample + completed Siege unlocks Tier-4 Corporate Arsenal")
	assert_false(game_state.eradication_hud_revealed, "Q7b-II: HUD stays STRAIN-09 until Sanctuary Cave entry or Alpha inspection")
	game_state.reveal_eradication_hud()
	assert_true(game_state.eradication_hud_revealed, "Q7b-II: reveal_eradication_hud() flips HUD to POPULATION ERADICATION %")
	game_state.clean_sweep_completed = true
	game_state.extracted_for_payout = true
	assert_eq(game_state.evaluate_ending(), game_state.ENDING_MERCENARY_PAYOUT, "Clean sweep + extract triggers Ending 1")

	# Ending 2: Last Stand in the Mud
	game_state.reset_campaign()
	game_state.attacked_sanitation_squad = true
	assert_eq(game_state.evaluate_ending(), game_state.ENDING_LAST_STAND, "Fighting Sanitation Squad without uplink triggers Ending 2")

	# Ending 4: Apex Witness (True Good Ending)
	game_state.reset_campaign()
	game_state.discover_extractor_truth()
	game_state.satellite_uplink_sent = true
	game_state.lz_ambush_rigged = true
	game_state.death_faked = true
	assert_eq(game_state.evaluate_ending(), game_state.ENDING_APEX_WITNESS, "Full truth/uplink/ambush/fake-death chain triggers Ending 4 (Apex Witness)")
