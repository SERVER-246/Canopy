class_name TestLearningAI
extends TestSuiteBase


func run_all() -> void:
	print("[Suite] TestLearningAI")
	_test_policy_clamping_and_anti_cheese()
	_test_short_term_vs_long_term_decay()
	_test_observation_queue_anti_poisoning()
	_test_spatial_hazard_grid_1000_trap_spam()
	_test_habituation_diminishing_returns()
	_test_policy_serialization_and_replacement_continuity()


func _test_policy_clamping_and_anti_cheese() -> void:
	var pm := PolicyMatrix.new("common_chimpanzee", [
		"APPROACH_FRONT_DOOR",
		"STAB_THROUGH_CANVAS",
		"PIN_AND_FLANK",
		"SMASH_FLOODLIGHTS",
	])

	var initial_door := pm.get_long_term_weight("ENCOUNTER_TENT_DOORWAY", "APPROACH_FRONT_DOOR")
	assert_approx(initial_door, 0.50, 0.001, "Initial tactic weight starts at 0.50")

	# Simulate player doorway-camping cheese killing chimps 5 times with surviving witnesses
	for i: int in range(5):
		pm.apply_outcome(
			"ENCOUNTER_TENT_DOORWAY",
			"APPROACH_FRONT_DOOR",
			0.0,
			float(i) * 50.0,
			["APPROACH_FRONT_DOOR", "STAB_THROUGH_CANVAS", "PIN_AND_FLANK", "SMASH_FLOODLIGHTS"]
		)

	var decayed_door := pm.get_long_term_weight("ENCOUNTER_TENT_DOORWAY", "APPROACH_FRONT_DOOR")
	var boosted_flank := pm.get_long_term_weight("ENCOUNTER_TENT_DOORWAY", "PIN_AND_FLANK")
	var boosted_canvas := pm.get_long_term_weight("ENCOUNTER_TENT_DOORWAY", "STAB_THROUGH_CANVAS")

	assert_true(decayed_door >= PolicyMatrix.WEIGHT_MIN, "Decayed tactic weight never drops below WEIGHT_MIN (0.10)")
	assert_true(decayed_door < 0.25, "Anti-cheese decay strongly suppresses repeated doorway failures")
	assert_true(boosted_flank > 0.70, "Counter-tactic PIN_AND_FLANK reinforced after doorway cheese")
	assert_true(boosted_canvas > 0.70, "Counter-tactic STAB_THROUGH_CANVAS reinforced after doorway cheese")

	# Push extreme positive rewards 30 times to confirm upper clamp
	for j: int in range(30):
		pm.apply_outcome("ENCOUNTER_TENT_DOORWAY", "PIN_AND_FLANK", 1.0, 300.0 + float(j))
	var max_w := pm.get_effective_weight("ENCOUNTER_TENT_DOORWAY", "PIN_AND_FLANK", 330.0)
	assert_true(max_w <= PolicyMatrix.WEIGHT_MAX, "Effective weight never exceeds WEIGHT_MAX (1.00)")


func _test_short_term_vs_long_term_decay() -> void:
	var pm := PolicyMatrix.new("common_chimpanzee", ["APPROACH_FRONT_DOOR", "PIN_AND_FLANK"])
	pm.apply_outcome("ENCOUNTER_OPEN_FIELD", "APPROACH_FRONT_DOOR", 0.0, 10.0)

	var st_now := pm.get_short_term_delta("ENCOUNTER_OPEN_FIELD", "APPROACH_FRONT_DOOR", 10.0)
	var lt_now := pm.get_long_term_weight("ENCOUNTER_OPEN_FIELD", "APPROACH_FRONT_DOOR")
	assert_true(st_now < -0.15, "Short-term tactical delta responds sharply right after loss")

	# Advance 130 seconds (> 120s decay window)
	var st_later := pm.get_short_term_delta("ENCOUNTER_OPEN_FIELD", "APPROACH_FRONT_DOOR", 140.0)
	var lt_later := pm.get_long_term_weight("ENCOUNTER_OPEN_FIELD", "APPROACH_FRONT_DOOR")
	assert_approx(st_later, 0.0, 0.0001, "Short-term tactical memory decays to 0 after 120s")
	assert_approx(lt_later, lt_now, 0.0001, "Long-term species policy persists after short-term decay")


func _test_observation_queue_anti_poisoning() -> void:
	var q := ObservationQueue.new()
	var pm := PolicyMatrix.new("common_chimpanzee", ["APPROACH_FRONT_DOOR", "PIN_AND_FLANK"])
	var baseline := pm.get_long_term_weight("ENCOUNTER_TENT_DOORWAY", "APPROACH_FRONT_DOOR")

	# 1) 200 empty flashlight toggles (non-causal spam) -> 0 commits, 0.000 delta
	for i: int in range(200):
		var accepted := q.enqueue({
			"species_id": "common_chimpanzee",
			"state": "ENCOUNTER_TENT_DOORWAY",
			"tactic": "APPROACH_FRONT_DOOR",
			"outcome_type": "FLASHLIGHT_TOGGLE",
			"outcome_score": 0.0,
			"witness_verified": true,
		}, float(i) * 0.1)
		assert_false(accepted, "Raw non-causal input rejected") if i == 0 else null
	assert_eq(q.total_rejected_non_causal, 200, "All 200 non-causal spam events rejected")

	# 2) Unwitnessed kills (no surviving witness & no corpse discovered) -> rejected
	var unwitnessed := q.enqueue({
		"species_id": "common_chimpanzee",
		"state": "ENCOUNTER_TENT_DOORWAY",
		"tactic": "APPROACH_FRONT_DOOR",
		"outcome_type": "CASUALTY",
		"outcome_score": 0.0,
		"witness_verified": false,
	}, 25.0)
	assert_false(unwitnessed, "Unwitnessed casualty produces zero psychic AI update")
	assert_eq(q.get_pending_count(), 0, "Queue remains empty after spam and unwitnessed events")

	var flushed_spam := q.flush_now(26.0, func(obs: Dictionary, t: float) -> void:
		pm.apply_outcome(obs["state"], obs["tactic"], float(obs["outcome_score"]), t)
	)
	assert_eq(flushed_spam, 0, "Zero updates flushed from spam")
	assert_approx(
		pm.get_long_term_weight("ENCOUNTER_TENT_DOORWAY", "APPROACH_FRONT_DOOR"),
		baseline,
		0.0001,
		"Policy weight delta is strictly 0.000 after 200 spam inputs"
	)

	# 3) Burst of 20 verified trap triggers within 10 seconds collapses into ONE update
	var accepted_traps: int = 0
	for k: int in range(20):
		if q.enqueue({
			"species_id": "common_chimpanzee",
			"state": "ENCOUNTER_TRAP_CORRIDOR",
			"tactic": "APPROACH_FRONT_DOOR",
			"outcome_type": "TRAP_TRIGGERED",
			"outcome_score": 0.0,
			"witness_verified": true,
		}, 100.0 + float(k) * 0.5):
			accepted_traps += 1
	assert_eq(accepted_traps, 1, "Encounter-window rate limiter collapses 20 burst trap hits into 1 commit")
	assert_eq(q.total_collapsed_rate_limit, 19, "19 burst duplicates collapsed by 45s encounter window")

	# 4) After 46 seconds (> 45s window), next verified event IS accepted
	var next_window := q.enqueue({
		"species_id": "common_chimpanzee",
		"state": "ENCOUNTER_TRAP_CORRIDOR",
		"tactic": "APPROACH_FRONT_DOOR",
		"outcome_type": "TRAP_TRIGGERED",
		"outcome_score": 0.0,
		"witness_verified": true,
	}, 146.0)
	assert_true(next_window, "Verified observation accepted once 45s rate-limit window elapses")


func _test_spatial_hazard_grid_1000_trap_spam() -> void:
	var grid := SpatialHazardGrid.new()
	var start_usec := Time.get_ticks_usec()
	for i: int in range(1000):
		# All 1,000 traps stacked inside the same 5m x 5m square [10..14.9, 20..24.9]
		var offset_x := fmod(float(i) * 0.013, 4.5)
		var offset_z := fmod(float(i) * 0.029, 4.5)
		grid.register_hazard(Vector3(10.0 + offset_x, 0.0, 20.0 + offset_z), "trap", 0.4, 50.0)
	var elapsed_ms := float(Time.get_ticks_usec() - start_usec) / 1000.0

	assert_eq(grid.get_active_cell_count(), 1, "1,000 stacked traps merge into exactly 1 spatial hazard cell")
	assert_approx(grid.get_cell_danger(Vector3(12.0, 0.0, 22.0)), 1.0, 0.001, "Merged cell danger clamps at 1.0")
	assert_true(elapsed_ms < 20.0, "1,000 trap spam insertions stay well under budget (%.2f ms)" % elapsed_ms)

	# Decay clears old hazards cleanly
	grid.decay_all(300.0)
	assert_eq(grid.get_active_cell_count(), 0, "Spatial hazards decay cleanly over quiet periods")


func _test_habituation_diminishing_returns() -> void:
	var hab := HabituationTracker.new()
	var first := hab.register_disruptor_use("common_chimpanzee", "flare_gun", 10.0)
	assert_approx(float(first["effectiveness"]), 1.0, 0.001, "First flare shot has full startle effectiveness")
	assert_false(bool(first["ignore_disruptor"]), "First flare shot is not ignored")

	var last: Dictionary = first
	for i: int in range(1, 5):
		last = hab.register_disruptor_use("common_chimpanzee", "flare_gun", 10.0 + float(i) * 3.0)

	assert_true(bool(last["ignore_disruptor"]), "Spamming 5 rapid flares triggers full habituation ignore")
	assert_true(bool(last["lock_on_source"]), "Heavy flare spam makes chimps lock onto player source")
	assert_approx(float(last["effectiveness"]), 0.0, 0.001, "Spammed flare effectiveness drops to 0.0")


func _test_policy_serialization_and_replacement_continuity() -> void:
	var pm := PolicyMatrix.new("western_lowland_gorilla", ["APPROACH_FRONT_DOOR", "CHARGE_AND_RAM"])
	pm.apply_outcome("ENCOUNTER_NIGHT_CAMP", "CHARGE_AND_RAM", 0.0, 10.0)
	pm.apply_outcome("ENCOUNTER_NIGHT_CAMP", "CHARGE_AND_RAM", 0.0, 60.0)
	pm.apply_outcome("ENCOUNTER_NIGHT_CAMP", "CHARGE_AND_RAM", 0.0, 110.0)
	var saved := pm.to_dict()

	var restored := PolicyMatrix.new()
	restored.from_dict(saved)
	assert_approx(
		restored.get_long_term_weight("ENCOUNTER_NIGHT_CAMP", "CHARGE_AND_RAM"),
		pm.get_long_term_weight("ENCOUNTER_NIGHT_CAMP", "CHARGE_AND_RAM"),
		0.0001,
		"PolicyMatrix survives save/load serialization intact"
	)
	assert_eq(restored.total_updates, 3, "PolicyMatrix update count preserved across save/load")
