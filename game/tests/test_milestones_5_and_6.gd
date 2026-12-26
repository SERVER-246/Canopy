class_name TestMilestones5And6
extends TestSuiteBase


func run_all(scene_tree: SceneTree, game_state: Node, blackboard: Node, session_auth: Node) -> void:
	print("[Suite] TestMilestones5And6")
	_test_all_5_sectors_and_sample10_coalition(scene_tree, game_state, blackboard, session_auth)
	_test_thermal_optics_and_tapanuli_mud_mask(scene_tree, game_state, blackboard)
	_test_apex_witness_interactables_and_slide_endings(scene_tree, game_state, blackboard)
	_test_save_and_load_roundtrip(game_state, blackboard)
	_test_coop_scaling_downed_struggle_and_voice(scene_tree, game_state, blackboard, session_auth)


func _test_all_5_sectors_and_sample10_coalition(scene_tree: SceneTree, game_state: Node, blackboard: Node, session_auth: Node) -> void:
	session_auth.reset_to_solo()
	game_state.reset_campaign()
	blackboard.initialize_island()

	for s: int in range(1, 6):
		var path: String = str(GreyboxSectorBuilder.SECTOR_SCENES[s])
		var packed := ResourceLoader.load(path) as PackedScene
		assert_true(packed != null, "Sector %d scene loads (%s)" % [s, path])
		if packed == null:
			continue
		var inst := packed.instantiate() as GreyboxSectorBuilder
		scene_tree.root.add_child(inst)
		scene_tree.current_scene = inst

		assert_eq(inst.sector_number, s, "Sector %d initialized cleanly" % s)
		assert_true(inst.thermal_optics != null and inst.ending_controller != null, "Sector %d has ThermalOptics & EndingController" % s)

		if s == 5:
			# Verify Locked A2: 1 Eastern Mountain Gorilla Apex Titan + 3 Silverback Escorts = 4 total
			var gorillas: Array[PrimateAgent] = []
			var alpha_count: int = 0
			for n: Node in scene_tree.get_nodes_in_group("primates"):
				if n is PrimateAgent and n.species_id == "eastern_mountain_gorilla":
					gorillas.append(n)
					if n.is_alpha:
						alpha_count += 1
			assert_eq(gorillas.size(), 4, "Sector 5 Caldera spawns 1 Apex Titan + 3 Silverback Escorts (4 Mountain Gorillas)")
			assert_eq(alpha_count, 1, "Sector 5 Caldera has exactly 1 Apex Mountain Gorilla Titan")
			assert_eq(scene_tree.get_nodes_in_group("sanitation_squad").size(), 0, "Sanitation Squad waits until Sample #10 triggers Act III")
			for sample_i: int in range(1, 11):
				game_state.store_sample(sample_i, SpeciesRegistry.CANON_IDS[sample_i - 1])
			game_state.complete_sample_9_siege()
			assert_eq(scene_tree.get_nodes_in_group("sanitation_squad").size(), 3, "Sector 5 deploys Act III Aethelgard Sanitation Squad on Sample #10 after Siege")

		inst.queue_free()
		scene_tree.root.remove_child(inst)
		inst.free()


func _test_thermal_optics_and_tapanuli_mud_mask(scene_tree: SceneTree, game_state: Node, blackboard: Node) -> void:
	game_state.reset_campaign()
	blackboard.initialize_island()
	# Promote Tapanuli Orangutan to +1 Awareness -> equips wet mud/moss thermal masking!
	blackboard.promote_replacement_alpha("tapanuli_orangutan")

	var packed := ResourceLoader.load(GreyboxSectorBuilder.SECTOR_SCENES[4]) as PackedScene
	var s4 := packed.instantiate() as GreyboxSectorBuilder
	scene_tree.root.add_child(s4)
	scene_tree.current_scene = s4

	var tapanuli: PrimateAgent = null
	var chimp: PrimateAgent = null
	for n: Node in scene_tree.get_nodes_in_group("primates"):
		if n is PrimateAgent:
			if n.species_id == "tapanuli_orangutan":
				tapanuli = n
			elif n.species_id == "common_chimpanzee":
				chimp = n

	assert_true(tapanuli != null and tapanuli.is_mud_masked, "Tier +1 Tapanuli Orangutan wears wet mud thermal mask")
	var updated := s4.thermal_optics.set_thermal_enabled(true, scene_tree)
	assert_true(updated >= 2, "Thermal optics overrides active actor meshes cleanly")

	# Verify exact shader uniforms: Tapanuli == 0.0 (cold masked), Chimp == 1.0 (hot glow)
	var tap_meshes := s4.thermal_optics._find_meshes(tapanuli.visual_anchor)
	var chimp_meshes := s4.thermal_optics._find_meshes(chimp.visual_anchor)
	var tap_mesh := tap_meshes[0]
	var chimp_mesh := chimp_meshes[0]
	var tap_mat := tap_mesh.material_override as ShaderMaterial
	var chimp_mat := chimp_mesh.material_override as ShaderMaterial
	assert_approx(float(tap_mat.get_shader_parameter("thermal_mask")), 0.0, 0.001, "Tapanuli thermal_mask uniform is 0.0 (hidden in thermal)")
	assert_approx(float(chimp_mat.get_shader_parameter("thermal_mask")), 1.0, 0.001, "Normal primate thermal_mask uniform is 1.0 (glows bright hot)")

	# Disable thermal -> restores clean greybox visuals (no persistent filter)
	s4.thermal_optics.set_thermal_enabled(false, scene_tree)
	assert_true(tap_mesh.material_override == null, "Disabling thermal restores clean unfiltered greybox mesh")

	s4.queue_free()
	scene_tree.root.remove_child(s4)
	s4.free()


func _test_apex_witness_interactables_and_slide_endings(scene_tree: SceneTree, game_state: Node, blackboard: Node) -> void:
	game_state.reset_campaign()
	blackboard.initialize_island()

	# Verify all 4 Narrated Still-Image Slide Profiles
	var all_endings := EndingProfile.build_all_endings()
	assert_eq(all_endings.size(), 4, "All 4 Narrated Slide EndingProfiles defined")
	assert_eq((all_endings[game_state.ENDING_MERCENARY_PAYOUT] as EndingProfile).slides.size(), 3, "Ending 1 has 3 narrated slides")
	assert_eq((all_endings[game_state.ENDING_LAST_STAND] as EndingProfile).slides.size(), 3, "Ending 2 has 3 narrated slides")
	assert_eq((all_endings[game_state.ENDING_ENDLESS_CYCLE] as EndingProfile).slides.size(), 3, "Ending 3 has 3 narrated slides")
	assert_eq((all_endings[game_state.ENDING_APEX_WITNESS] as EndingProfile).slides.size(), 5, "Ending 4 (Apex Witness) has 5 narrated slides")

	# Walk through Sector 5 Apex Witness interactable chain (Act III unlocked)
	game_state.tier4_arsenal_unlocked = true
	var packed := ResourceLoader.load(GreyboxSectorBuilder.SECTOR_SCENES[5]) as PackedScene
	var s5 := packed.instantiate() as GreyboxSectorBuilder
	scene_tree.root.add_child(s5)
	scene_tree.current_scene = s5

	var by_type: Dictionary = {}
	for obj: Node in scene_tree.get_nodes_in_group("sector_interactables"):
		if obj is SectorInteractable:
			by_type[obj.interactable_type] = obj

	# Cannot upload before inspecting dead Alpha neurotoxin extractor
	assert_false((by_type["satellite_relay"] as SectorInteractable).interact(s5.player), "Satellite relay blocked until Extractor truth discovered")
	assert_true((by_type["dead_alpha_inspection"] as SectorInteractable).interact(s5.player), "Inspecting dead Alpha discovers Neurotoxin Extractor truth")
	assert_true((by_type["satellite_relay"] as SectorInteractable).interact(s5.player), "Satellite relay uploads raw evidence to UN/Press")
	assert_true((by_type["lz_ambush_crates"] as SectorInteractable).interact(s5.player), "LZ Ambush crates rigged cleanly")

	# Verify Sanitation Squad flagged as ambushed by learning apes
	var mercs := scene_tree.get_nodes_in_group("sanitation_squad")
	assert_true((mercs[0] as SanitationOperative).is_ambushed_by_apes, "Sanitation Squad enters ambushed state when LZ crates rigged")

	# Plant dog tags on burning ATV -> triggers Ending 4 + EndingController plays Slide 1..5!
	assert_true((by_type["burning_atv"] as SectorInteractable).interact(s5.player), "Burning ATV fakes death and completes Apex Witness")
	assert_eq(game_state.active_ending_id, game_state.ENDING_APEX_WITNESS, "Ending 4 (Apex Witness) triggered via gameplay interactables")
	assert_true(s5.ending_controller.is_playing and s5.ending_controller.current_slide_index == 0, "EndingController automatically displays Slide 1")
	assert_true(s5.ending_controller.advance_slide() and s5.ending_controller.current_slide_index == 1, "EndingController advances cleanly to Slide 2")
	scene_tree.paused = false

	s5.queue_free()
	scene_tree.root.remove_child(s5)
	s5.free()


func _test_save_and_load_roundtrip(game_state: Node, blackboard: Node) -> void:
	var tmp_save := "user://test_canopy_save.json"
	game_state.reset_campaign()
	blackboard.initialize_island()

	game_state.store_sample(1, "siamang")
	game_state.credits = 1337
	blackboard.promote_replacement_alpha("common_chimpanzee")
	blackboard.get_policy("common_chimpanzee").apply_outcome("ENCOUNTER_TENT_DOORWAY", "APPROACH_FRONT_DOOR", 0.0, 10.0)
	var saved_w: float = blackboard.get_policy("common_chimpanzee").get_long_term_weight("ENCOUNTER_TENT_DOORWAY", "APPROACH_FRONT_DOOR")

	assert_true(SaveManager.save_campaign(game_state, blackboard, tmp_save), "SaveManager writes JSON save file cleanly")

	game_state.reset_campaign()
	blackboard.initialize_island()
	assert_eq(game_state.credits, 200, "Wiped GameState confirms clean $200 reset before reload")

	assert_true(SaveManager.load_campaign(game_state, blackboard, tmp_save), "SaveManager loads JSON save file cleanly")
	assert_eq(game_state.credits, 1337, "Credits restored accurately from save")
	assert_eq(game_state.stored_samples.size(), 1, "Stored samples restored accurately from save")
	assert_eq(blackboard.get_awareness_tier("common_chimpanzee"), 1, "Replacement awareness tier restored from save")
	assert_approx(
		blackboard.get_policy("common_chimpanzee").get_long_term_weight("ENCOUNTER_TENT_DOORWAY", "APPROACH_FRONT_DOOR"),
		saved_w,
		0.0001,
		"Learned PolicyMatrix weight restored accurately from save"
	)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_save))


func _test_coop_scaling_downed_struggle_and_voice(scene_tree: SceneTree, game_state: Node, blackboard: Node, session_auth: Node) -> void:
	session_auth.reset_to_solo()
	game_state.reset_campaign()
	blackboard.initialize_island()

	# 1) Dynamic +35% Co-op Scaling (Locked A3)
	assert_approx(session_auth.get_enemy_hp_multiplier(), 1.00, 0.001, "1P solo scaling is 1.00x")
	session_auth.register_simulated_peer(2, "Brother")
	assert_approx(session_auth.get_enemy_hp_multiplier(), 1.35, 0.001, "2P co-op scaling is 1.35x (+35%)")
	session_auth.register_simulated_peer(3, "Friend2")
	assert_approx(session_auth.get_enemy_hp_multiplier(), 1.70, 0.001, "3P co-op scaling is 1.70x (+70%)")
	session_auth.register_simulated_peer(4, "Friend3")
	assert_approx(session_auth.get_enemy_hp_multiplier(), 2.05, 0.001, "4P co-op scaling is 2.05x (+105%)")
	assert_false(session_auth.register_simulated_peer(5, "TooMany"), "Co-op strictly capped at 4 players")

	# Verify 2-player Sector 1 actually scales primate HP & count!
	session_auth.remove_simulated_peer(4)
	session_auth.remove_simulated_peer(3)
	var packed := ResourceLoader.load(GreyboxSectorBuilder.SECTOR_SCENES[1]) as PackedScene
	var s1_coop := packed.instantiate() as GreyboxSectorBuilder
	scene_tree.root.add_child(s1_coop)
	scene_tree.current_scene = s1_coop
	assert_eq(scene_tree.get_nodes_in_group("primates").size(), 5, "2P co-op scales 4 Sector 1 primates up to 5 (+35%)")
	s1_coop.queue_free()
	scene_tree.root.remove_child(s1_coop)
	s1_coop.free()

	# 2) Solo 15s Knife Struggle vs Co-op 45s Rescue (Locked A3)
	var drag := DownedDragSystem.new()
	var dummy_chimp := PrimateAgent.new()
	dummy_chimp.species_id = "common_chimpanzee"
	drag.begin_downed_drag(dummy_chimp, false, Vector3(20, 0, 20))
	assert_true(drag.is_downed and drag.is_solo_struggle, "Solo downed starts 15s knife struggle mode")
	assert_approx(drag.remaining_sec, 15.0, 0.01, "Solo knife struggle window is 15.0s")
	for _i: int in range(11):
		assert_eq(drag.attempt_solo_knife_struggle(true), "struggling", "Struggling before 12 presses")
	assert_eq(drag.attempt_solo_knife_struggle(true), "escaped", "12th knife struggle press breaks free in solo!")
	assert_false(drag.is_downed, "Downed cleared after successful knife escape")

	# Test expiration -> fatal mauling
	drag.begin_downed_drag(dummy_chimp, false, Vector3(20, 0, 20))
	assert_eq(drag.step_drag(16.0, null), "expired_fatal", "Failing 15s solo knife struggle finishes lethal mauling")

	# Test Co-op 45s rescue window
	drag.begin_downed_drag(dummy_chimp, true, Vector3(20, 0, 20))
	assert_approx(drag.remaining_sec, 45.0, 0.01, "Co-op downed rescue window is 45.0s")
	assert_true(drag.complete_coop_rescue(), "Teammate rescues downed partner cleanly")

	# 3) Co-op Proximity Voice Loudness Triangulation
	blackboard.hazard_grid.clear()
	assert_false(session_auth.report_voice_mic_amplitude(2, 0.12, Vector3(10, 0, 10)), "Whispering below threshold stays stealthy")
	assert_true(session_auth.report_voice_mic_amplitude(2, 0.75, Vector3(10, 0, 10)), "Loud proximity voice registers acoustic hazard for primate triangulation")
	assert_true(blackboard.hazard_grid.get_cell_danger(Vector3(10, 0, 10)) > 0.5, "Loud mic call creates spatial noise hazard cell")

	drag.free()
	dummy_chimp.free()
	session_auth.reset_to_solo()
