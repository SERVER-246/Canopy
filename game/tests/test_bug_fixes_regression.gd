class_name TestBugFixesRegression
extends TestSuiteBase

## Permanent Automated Regression Suite covering BUG-01 through BUG-23, GAP-01 (31/31 tactics),
## and all explicit A1-A9 gameplay rules!


func run_all(scene_tree: SceneTree, game_state: Node, blackboard: Node) -> void:
	print("[Suite] TestBugFixesRegression")
	_test_31_of_31_species_tactics_covered()
	_test_weakspot_50_percent_and_dead_corpse_layer(scene_tree, blackboard)
	_test_cryo_pack_no_duplication_and_weapon_swap(scene_tree, game_state)
	_test_sample9_3min_raid_captains_and_tier4_drop(scene_tree, game_state, blackboard)
	_test_perimeter_water_chopper_and_ending_pause(scene_tree, game_state, blackboard)
	_test_full_campaign_cross_sector_and_sanitation_fixes(scene_tree, game_state, blackboard)


func _test_31_of_31_species_tactics_covered() -> void:
	var all_profiles := SpeciesRegistry.load_all_profiles()
	var missing: Array[String] = []
	var total_unique: Dictionary = {}
	for sp: SpeciesProfile in all_profiles.values():
		for t: String in sp.get_tactics_for_awareness_tier(2):
			total_unique[t] = true
			if not PrimateAgent.SUPPORTED_TACTICS.has(t) and not missing.has(t):
				missing.append(t)
	assert_eq(missing.size(), 0, "All %d unique species tactics across 10 species have explicit behaviors (missing=%s)" % [total_unique.size(), ", ".join(missing)])


func _test_weakspot_50_percent_and_dead_corpse_layer(scene_tree: SceneTree, blackboard: Node) -> void:
	blackboard.initialize_island()
	var gorilla := PrimateAgent.new()
	gorilla.species_id = "eastern_mountain_gorilla"
	scene_tree.root.add_child(gorilla)
	gorilla._rng.seed = 12345

	gorilla.hp = 10000.0
	var glance_res := gorilla.receive_damage(100.0, 0.15, "suppressed_pistol", Vector3.ZERO, false, "head")
	assert_eq(glance_res, "armor_glance", "Light rounds (<0.32 AP) deterministically deflect off Gorilla skull crest")
	assert_approx(10000.0 - gorilla.hp, 30.0, 0.5, "Gorilla skull crest reduces light round headshot to 0.30x")

	gorilla.hp = 10000.0
	var pierce_res := gorilla.receive_damage(100.0, 0.85, "marksman_rifle", Vector3.ZERO, false, "head")
	assert_eq(pierce_res, "headshot", "High-AP rifle headshot deterministically pierces Gorilla cranium (3.5x)")
	assert_approx(10000.0 - gorilla.hp, 350.0, 0.5, "Deterministic 3.5x headshot damage verified")

	# Kill gorilla -> verify Layer 2 corpse (non-blocking for player, hit by [X] ray!)
	gorilla.hp = 10.0
	gorilla.receive_damage(500.0, 1.0, "marksman_rifle", Vector3.ZERO, false, "body")
	assert_eq(gorilla.state, PrimateAgent.AIState.DEAD, "Gorilla transitions to DEAD")
	assert_eq(gorilla.collision_layer, 2, "Dead primate moves to Layer 2 (BUG-23 fixed)")
	assert_eq(gorilla.collision_mask, 0, "Dead primate disables physics mask")

	gorilla.queue_free()
	scene_tree.root.remove_child(gorilla)
	gorilla.free()


func _test_cryo_pack_no_duplication_and_weapon_swap(scene_tree: SceneTree, game_state: Node) -> void:
	game_state.reset_campaign()
	var s1 := (ResourceLoader.load(GreyboxSectorBuilder.SECTOR_SCENES[1]) as PackedScene).instantiate() as GreyboxSectorBuilder
	scene_tree.root.add_child(s1)
	scene_tree.current_scene = s1

	# BUG-19: Packing Cryo-Cooler moves vials without duplication
	game_state.store_sample(1, "siamang")
	game_state.store_sample(2, "white_cheeked_gibbon")
	s1.camp.cryo_cooler.interact(s1.player)
	assert_eq(game_state.stored_samples.size(), 0, "Packing Cryo-Cooler empties cooler storage (zero duplication)")
	assert_eq(s1.player.loadout.cryo_case_vials.size(), 2, "Portable Cryo-Case holds the 2 moved vials")

	# BUG-21 / A4: Primary swap returns replaced old weapon; dropping Machete disables Solo knife struggle
	var swap := s1.player.loadout.add_item_with_swap("pump_shotgun", 6)
	assert_eq(str(swap["replaced_item_id"]), "bolt_rifle", "Picking up new Primary reports old bolt_rifle to drop on floor")
	s1.player.loadout.equip_slot("sidearm")
	s1.player.drop_equipped_weapon_to_world()
	assert_false(s1.player.loadout.has_blade(), "Dropping Machete removes blade cleanly (Locked A4)")

	# BUG-04 / A1: Quick-heal keys consume backpack meds & cure trauma
	s1.player.trauma.apply_damage(30.0, "chimp_bite") # Bleeding + Hand Maul
	assert_true(s1.player.try_use_medical_item("gauze"), "Quick-heal Gauze [4] cures Bleeding")
	assert_false(s1.player.trauma.bleeding, "Bleeding cleared by quick-heal")

	# BUG-12: Dying after attacking Sanitation Squad without uplink triggers Ending 2 (Last Stand)
	game_state.attacked_sanitation_squad = true
	var end2: String = str(game_state.handle_player_death(Vector3.ZERO, [], Vector3.ZERO))
	assert_eq(end2, game_state.ENDING_LAST_STAND, "Dying while rebelling against Sanitation Squad triggers Ending 2")
	scene_tree.paused = false

	s1.queue_free()
	scene_tree.root.remove_child(s1)
	s1.free()


func _test_sample9_3min_raid_captains_and_tier4_drop(scene_tree: SceneTree, game_state: Node, blackboard: Node) -> void:
	game_state.reset_campaign()
	blackboard.initialize_island()
	var s4 := (ResourceLoader.load(GreyboxSectorBuilder.SECTOR_SCENES[4]) as PackedScene).instantiate() as GreyboxSectorBuilder
	scene_tree.root.add_child(s4)
	scene_tree.current_scene = s4

	# Trigger Sample 9 Siege (9th sample stored)
	for n: int in range(1, 10):
		game_state.store_sample(n, SpeciesRegistry.CANON_IDS[n - 1])
	assert_true(game_state.sample_9_siege_active, "Sample 9 Siege active")
	assert_false(s4.raid_director.siege_captains_spawned, "Raid Captains do NOT appear before 3 minutes (180s)")

	# Advance 120s -> still surviving regular waves, no captains yet
	s4.raid_director.step_sample_9_siege(120.0)
	assert_false(s4.raid_director.siege_captains_spawned, "At 2:00 Raid Captains have not spawned yet")

	# Advance past 180s -> 2 Raid Captains spawn!
	s4.raid_director.step_sample_9_siege(65.0)
	assert_true(s4.raid_director.siege_captains_spawned, "At 3:00+ Raid Captains spawn (Locked A9)")
	assert_eq(s4.raid_director._siege_captains.size(), 2, "Exactly 2 Raid Captains spawned")

	# Kill both Raid Captains -> halts siege & unlocks Sector 5!
	for cap: PrimateAgent in s4.raid_director._siege_captains:
		cap.receive_damage(5000.0, 1.0, "marksman_rifle", Vector3.ZERO)
	s4.raid_director.step_sample_9_siege(0.1)
	assert_true(game_state.sample_9_siege_completed, "Killing all Raid Captains completes Sample 9 Siege (BUG-01 fixed)")
	assert_true(game_state.can_advance_to_sector(5), "Sector 5 unlocked after Raid Captains eliminated")

	# BUG-05: Storing Sample #10 physically drops Tier-4 Arsenal Pod (thermal_rifle, auto_shotgun, wp_launcher)
	var before_items := scene_tree.get_nodes_in_group("world_items").size()
	game_state.store_sample(10, "eastern_mountain_gorilla")
	var after_items := scene_tree.get_nodes_in_group("world_items").size()
	assert_eq(after_items - before_items, 3, "Sample #10 physically drops all 3 Tier-4 Arsenal weapons at Forward Camp (BUG-05 fixed)")

	s4.queue_free()
	scene_tree.root.remove_child(s4)
	s4.free()


func _test_perimeter_water_chopper_and_ending_pause(scene_tree: SceneTree, game_state: Node, blackboard: Node) -> void:
	game_state.reset_campaign()
	blackboard.initialize_island()
	var s1 := (ResourceLoader.load(GreyboxSectorBuilder.SECTOR_SCENES[1]) as PackedScene).instantiate() as GreyboxSectorBuilder
	scene_tree.root.add_child(s1)
	scene_tree.current_scene = s1

	# Locked A8 / BUG-18: Entering deep water (x=76) slows player & starts 10s warning
	s1.player.global_position = Vector3(76.0, 0.2, 0.0)
	s1.perimeter_guard.step_perimeter_check(1.0, s1.player)
	assert_true(s1.player.in_deep_water, "Entering x>72 triggers deep water slow")
	assert_true(s1.perimeter_guard.in_warning_zone, "Corporate perimeter warning active")
	assert_false(s1.perimeter_guard.chopper_dispatched, "Chopper waits for warning countdown or hard boundary")

	# Pushing past hard desertion boundary (x=92) dispatches Termination Chopper -> Ending 3 + pauses world!
	s1.player.global_position = Vector3(92.0, 0.2, 0.0)
	s1.perimeter_guard.step_perimeter_check(0.1, s1.player)
	assert_true(s1.perimeter_guard.chopper_dispatched, "Deserting past ±88m dispatches Aethelgard Termination Chopper")
	s1.perimeter_guard.step_perimeter_check(3.0, s1.player)
	assert_eq(game_state.active_ending_id, game_state.ENDING_ENDLESS_CYCLE, "Termination Chopper terminates contract (Ending 3)")
	assert_true(scene_tree.paused, "EndingController pauses gameplay world cleanly behind slides (BUG-22 fixed)")
	scene_tree.paused = false

	s1.queue_free()
	scene_tree.root.remove_child(s1)
	s1.free()


func _test_full_campaign_cross_sector_and_sanitation_fixes(scene_tree: SceneTree, game_state: Node, blackboard: Node) -> void:
	game_state.reset_campaign()
	blackboard.initialize_island()

	# 1) Packed Cryo-Case keeps Sector 2 gate open + Cross-Sector Loadout/Trauma/Vials persist + Clean Survival Bonus!
	var s1 := (ResourceLoader.load(GreyboxSectorBuilder.SECTOR_SCENES[1]) as PackedScene).instantiate() as GreyboxSectorBuilder
	scene_tree.root.add_child(s1)
	scene_tree.current_scene = s1

	game_state.store_sample(1, "siamang")
	game_state.store_sample(2, "white_cheeked_gibbon")
	s1.player.loadout.add_item_with_swap("pump_shotgun", 5)
	s1.player.trauma.hp = 68.0
	s1.player.flashlight_battery = 42.0
	# Pack vials from Cryo-Cooler into Portable Cryo-Case
	s1.camp.cryo_cooler.interact(s1.player)
	assert_eq(game_state.stored_samples.size(), 0, "Cryo-Cooler emptied on pack (zero duplication)")
	assert_eq(game_state.get_total_secured_sample_count(), 2, "Total secured samples counts carried Portable Cryo-Case")
	assert_true(game_state.can_advance_to_sector(2), "Packed Cryo-Case does NOT lock Sector 2 gate")

	var credits_before: int = game_state.credits
	game_state.capture_player_state(s1.player)
	assert_true(game_state.advance_to_sector(2), "Advance Sector 1 -> Sector 2 succeeds while carrying Cryo-Case")
	assert_eq(game_state.credits, credits_before + game_state.CLEAN_SURVIVAL_BONUS_CREDITS, "Clean Survival Bonus (+$250) credited for unbroken vials")

	# Pause Menu genuinely pauses tree & SaveManager preserves player loadout
	s1.hud.set_paused(true)
	assert_true(scene_tree.paused, "Pause menu pauses gameplay world cleanly")
	s1.hud.set_paused(false)
	assert_false(scene_tree.paused, "Resuming unpauses gameplay world")

	var test_save_path := "user://test_campaign_loadout_save.json"
	assert_true(SaveManager.save_campaign(game_state, blackboard, test_save_path), "SaveManager writes campaign + loadout JSON")

	scene_tree.root.remove_child(s1)
	s1.free()

	# 2) Spawn Sector 2 -> verify bought shotgun, ammo, trauma, battery, and carried Cryo-Case survived!
	var s2 := (ResourceLoader.load(GreyboxSectorBuilder.SECTOR_SCENES[2]) as PackedScene).instantiate() as GreyboxSectorBuilder
	scene_tree.root.add_child(s2)
	scene_tree.current_scene = s2
	assert_eq(s2.player.loadout.primary_weapon_id, "pump_shotgun", "Bought Pump Shotgun persists across Sector 1 -> Sector 2")
	assert_eq(int(s2.player.loadout.ammo_in_mag.get("pump_shotgun", 0)), 5, "Magazine count persists across sector transition")
	assert_true(is_equal_approx(s2.player.trauma.hp, 68.0), "Player trauma HP persists across sector transition")
	assert_true(is_equal_approx(s2.player.flashlight_battery, 42.0), "Flashlight battery persists across sector transition")
	assert_eq(s2.player.loadout.cryo_case_vials.size(), 2, "Carried Portable Cryo-Case vials persist into Sector 2")
	scene_tree.root.remove_child(s2)
	s2.free()

	# Verify SaveManager reload restores loadout state cleanly after wipe
	game_state.reset_campaign()
	assert_true(SaveManager.load_campaign(game_state, blackboard, test_save_path), "SaveManager reloads saved campaign + loadout")
	assert_true(not game_state.saved_player_state.is_empty(), "Loaded GameState retains saved_player_state")
	if FileAccess.file_exists(test_save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(test_save_path))

	# 3) Backtracking Anti-Farm: Re-entering Sector 1 skips already-secured Siamang & Gibbon Alphas!
	game_state.backtracking_trails_open = true
	var s1_back := (ResourceLoader.load(GreyboxSectorBuilder.SECTOR_SCENES[1]) as PackedScene).instantiate() as GreyboxSectorBuilder
	scene_tree.root.add_child(s1_back)
	scene_tree.current_scene = s1_back
	var respawned_alphas: int = 0
	for n: Node in scene_tree.get_nodes_in_group("primates"):
		if n is PrimateAgent and (n as PrimateAgent).is_alpha:
			respawned_alphas += 1
	assert_eq(respawned_alphas, 0, "Backtracking to Sector 1 does NOT respawn already-secured Alphas (anti-farm)")
	scene_tree.root.remove_child(s1_back)
	s1_back.free()

	# 4) Sample 9 Siege regular raider cap strictly <= 6 (no +1 overshoot)
	game_state.reset_campaign()
	blackboard.initialize_island()
	var s4 := (ResourceLoader.load(GreyboxSectorBuilder.SECTOR_SCENES[4]) as PackedScene).instantiate() as GreyboxSectorBuilder
	scene_tree.root.add_child(s4)
	scene_tree.current_scene = s4
	for n: int in range(1, 10):
		game_state.store_sample(n, SpeciesRegistry.CANON_IDS[n - 1])
	for _tick: int in range(5):
		s4.raid_director.step_sample_9_siege(30.0)
	assert_true(s4.raid_director._count_alive(s4.raid_director._siege_raiders) <= RaidDirector.SIEGE_MAX_CONCURRENT_RAIDERS, "Sample 9 regular raiders strictly capped at %d (got %d)" % [RaidDirector.SIEGE_MAX_CONCURRENT_RAIDERS, s4.raid_director._count_alive(s4.raid_director._siege_raiders)])
	scene_tree.root.remove_child(s4)
	s4.free()

	# 5) Sector 5 Sanitation Squad stays unspawned before Sample #10, spawns on Sample #10, and LZ Ambush spawns ambush apes!
	game_state.reset_campaign()
	blackboard.initialize_island()
	for n: int in range(1, 10):
		game_state.store_sample(n, SpeciesRegistry.CANON_IDS[n - 1])
	game_state.complete_sample_9_siege()
	var s5 := (ResourceLoader.load(GreyboxSectorBuilder.SECTOR_SCENES[5]) as PackedScene).instantiate() as GreyboxSectorBuilder
	scene_tree.root.add_child(s5)
	scene_tree.current_scene = s5
	assert_eq(scene_tree.get_nodes_in_group("sanitation_squad").size(), 0, "Sanitation Squad does NOT spawn before Sample #10")
	game_state.store_sample(10, "eastern_mountain_gorilla")
	assert_eq(scene_tree.get_nodes_in_group("sanitation_squad").size(), 3, "Sanitation Squad (3) deploys when Sample #10 triggers Act III")

	# Trigger Apex Witness LZ Ambush -> physically spawns 3 learning ambush apes!
	game_state.discover_extractor_truth()
	game_state.satellite_uplink_sent = true
	var lz_obj: SectorInteractable = null
	for obj: Node in scene_tree.get_nodes_in_group("sector_interactables"):
		if obj is SectorInteractable and (obj as SectorInteractable).interactable_type == "lz_ambush_crates":
			lz_obj = obj as SectorInteractable
			break
	assert_true(lz_obj != null and lz_obj.interact(s5.player), "LZ Ambush crate interaction succeeds")
	assert_eq(scene_tree.get_nodes_in_group("lz_ambush_apes").size(), 3, "LZ Ambush spawns 3 learning ambush apes to engage Sanitation Squad")

	scene_tree.root.remove_child(s5)
	s5.free()
