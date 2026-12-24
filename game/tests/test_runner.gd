extends Node

## Headless Master Test Runner Scene for CANOPY (Godot 4.7.2 CLI).
## Run with:
##   Godot_v4.7.2-stable_win64_console.exe --headless --path game res://tests/test_runner_scene.tscn

func _ready() -> void:
	call_deferred("_execute_all_suites")


func _execute_all_suites() -> void:
	ProfileManager.set_test_isolation(true)
	if FileAccess.file_exists(ProfileManager.TEST_PROFILE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ProfileManager.TEST_PROFILE_PATH))
	ProfileManager.reset_profile_to_defaults()

	print("==================================================")
	print("CANOPY — Automated Headless Verification Suite")
	print("Godot Version: %s" % Engine.get_version_info().get("string", "unknown"))
	print("==================================================")

	var total_passed: int = 0
	var total_failed: int = 0

	# Suite 1: Pure Learning AI & Anti-Spam Math
	var ai_suite := TestLearningAI.new()
	ai_suite.run_all()
	total_passed += ai_suite.passed
	total_failed += ai_suite.failed

	# Suite 2: Campaign Rules, 10 Species Profiles, Endings & Audio Twist
	var campaign_suite := TestCampaignAndSpecies.new()
	campaign_suite.run_all(GameState, IslandBlackboard, AudioDirector)
	total_passed += campaign_suite.passed
	total_failed += campaign_suite.failed

	# Suite 3: Strict Tactical Inventory, Trauma & Haphazard Stolen Gear Backfires
	var player_suite := TestPlayerAndStolenGear.new()
	player_suite.run_all()
	total_passed += player_suite.passed
	total_failed += player_suite.failed

	# Suite 4: Forward Camp, Cryo-Cooler, Generator Heat, Counter-Intel & CanopyGraph
	var camp_suite := TestCampAndRaids.new()
	camp_suite.run_all(GameState, IslandBlackboard)
	total_passed += camp_suite.passed
	total_failed += camp_suite.failed

	# Suite 5: Tier 3 Headless 3D Sector 1 Integration Smoke Test
	var smoke_suite := TestSector1Smoke.new()
	smoke_suite.run_all(get_tree(), GameState, IslandBlackboard)
	total_passed += smoke_suite.passed
	total_failed += smoke_suite.failed

	# Suite 6: Milestones 5 & 6 (All 5 Sectors, Thermal Shader, Sample 10 Coalition, 4 Endings, Save/Load, Co-op & Solo Struggle)
	var m56_suite := TestMilestones5And6.new()
	m56_suite.run_all(get_tree(), GameState, IslandBlackboard, SessionAuthority)
	total_passed += m56_suite.passed
	total_failed += m56_suite.failed

	# Suite 7: Complete Regression Suite for BUG-01..BUG-23, GAP-01 (31/31 tactics) & A1-A9 Rules
	var reg_suite := TestBugFixesRegression.new()
	reg_suite.run_all(get_tree(), GameState, IslandBlackboard)
	total_passed += reg_suite.passed
	total_failed += reg_suite.failed

	# Suite 8: Seamless 1.2 km Open-World Pelagus Island, Camp Relocation, WP/Flares, Viewmodel, Compass & Audio
	var ow_suite := TestOpenWorldIsland.new()
	ow_suite.run_all(get_tree(), GameState, IslandBlackboard, AudioDirector, SessionAuthority)
	total_passed += ow_suite.passed
	total_failed += ow_suite.failed

	# Suite 9: Complete Dev-Session 2 Verification (All 37 Questionnaire Rules + 17 Naturalism Audit Fixes!)
	var ds2_suite := TestDevSession2Complete.new()
	ds2_suite.run_all(get_tree(), GameState, IslandBlackboard, SessionAuthority)
	total_passed += ds2_suite.passed
	total_failed += ds2_suite.failed

	# Suite 10: Complete Dev-Session 3 Verification (P1-P7, O1-O18, & DS3-Q1..Q25!)
	var ds3_suite := TestDevSession3Complete.new()
	ds3_suite.run_all(get_tree(), GameState, IslandBlackboard)
	total_passed += ds3_suite.passed
	total_failed += ds3_suite.failed

	# Suite 11: Dev-Session 4 Regression Suite (RV-07, RV-17, RV-20, RV-23, RV-25, RV-27, RV-28, RV-29, RV-30, RV-33)
	var ds4_script: GDScript = preload("res://tests/test_dev_session4_regression.gd")
	var ds4_suite = ds4_script.new()
	ds4_suite.run_all(get_tree(), GameState, IslandBlackboard)
	total_passed += ds4_suite.passed
	total_failed += ds4_suite.failed

	print("--------------------------------------------------")
	print("RESULTS: %d PASSED | %d FAILED" % [total_passed, total_failed])
	print("--------------------------------------------------")
	if FileAccess.file_exists(ProfileManager.TEST_PROFILE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ProfileManager.TEST_PROFILE_PATH))
	ProfileManager.reset_profile_to_defaults()
	get_tree().quit(0 if total_failed == 0 else 1)
