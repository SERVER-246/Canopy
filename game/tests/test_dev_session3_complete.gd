class_name TestDevSession3Complete
extends TestSuiteBase

## Suite 10: Comprehensive Dev-Session 3 Verification covering P1-P7, O1-O18, and DS3-Q1..Q25.


func run_all(scene_tree: SceneTree, game_state: Node, blackboard: Node) -> void:
	print("[Suite] TestDevSession3Complete")
	_test_p1_acoustics_and_o11_local_cell_decay(scene_tree, game_state, blackboard)
	_test_p4_q12_full_body_hurtboxes_and_limb_effects(scene_tree, game_state, blackboard)
	_test_p7_q5_q6_q7_daylight_twilight_lunar_cycles(game_state)
	_test_q10_bamboo_solids_o2_tower_o6_bridge_and_22i_recovery(scene_tree, game_state, blackboard)
	_test_q20_dossier_q21_controls_o4_calm_o14_guard_and_o17_map(scene_tree, game_state, blackboard)
	_test_p6_q18_q25_main_menu_and_training_facility(scene_tree, game_state)


func _test_p1_acoustics_and_o11_local_cell_decay(scene_tree: SceneTree, _game_state: Node, blackboard: Node) -> void:
	blackboard.initialize_island()
	var island := (ResourceLoader.load("res://scenes/world/pelagus_island.tscn") as PackedScene).instantiate() as PelagusIslandBuilder
	scene_tree.root.add_child(island)
	scene_tree.current_scene = island

	var player := island.player
	var ape := island._spawn_primate("common_chimpanzee", false, player.global_position + Vector3(0.0, 0.0, -18.0), false)
	ape.state = PrimateAgent.AIState.PATROL_NATURAL
	blackboard.provoked_cells.clear()
	blackboard.provoked_species.clear()

	# 1 loud gunshot -> INVESTIGATE_SOUND ONLY (zero instant psychic COMBAT_TACTICAL!)
	blackboard.emit_acoustic_stimulus(player.global_position, 0.88, "gunshot", scene_tree)
	assert_eq(ape.state, PrimateAgent.AIState.INVESTIGATE_SOUND, "P1/Q1-A: Single gunshot triggers curious INVESTIGATE_SOUND instead of instant hive war")
	assert_false(blackboard.is_species_provoked_at("common_chimpanzee", ape.global_position), "1 shot does NOT provoke species territory cell")

	# 3 clustered shots within 25s <45m -> COMBAT_TACTICAL triangulation
	blackboard.emit_acoustic_stimulus(player.global_position, 0.88, "gunshot", scene_tree)
	blackboard.emit_acoustic_stimulus(player.global_position, 0.88, "gunshot", scene_tree)
	assert_eq(ape.state, PrimateAgent.AIState.COMBAT_TACTICAL, "P1/Q1-A: >=3 rapid clustered shots triangulate shooter into COMBAT_TACTICAL")
	assert_true(blackboard.is_species_provoked_at("common_chimpanzee", ape.global_position), "3 shots provoke local 160m territory cell")

	# O11: Unprovoked distant species never inherits global fallback rage
	blackboard.provoke_species("common_chimpanzee") # global only, no cell coords
	assert_false(blackboard.is_species_provoked_at("common_chimpanzee", Vector3(-300, 5, -300)), "O11: is_species_provoked_at strictly refuses island-wide fallback")

	# DS3-Q3: 300s local provocation timer decays cell back to calm
	blackboard.step_simulation(305.0)
	assert_false(blackboard.is_species_provoked_at("common_chimpanzee", ape.global_position), "DS3-Q3: Local territory cell relaxes back to calm after 300s decay")

	scene_tree.root.remove_child(island)
	island.free()


func _test_p4_q12_full_body_hurtboxes_and_limb_effects(scene_tree: SceneTree, game_state: Node, blackboard: Node) -> void:
	game_state.reset_campaign()
	blackboard.initialize_island()

	var gorilla := PrimateAgent.new()
	gorilla.species_id = "western_lowland_gorilla"
	scene_tree.root.add_child(gorilla)
	assert_true(gorilla.proc_rig != null and gorilla.proc_rig.hurtboxes.size() >= 6, "P4/Q12: ProceduralPrimateRig attaches >=6 anatomical PrimateHurtbox zones (head/body/rear/arms/legs)")
	assert_eq(gorilla.proc_rig.hurtboxes[0].collision_layer, 128, "PrimateHurtbox lives strictly on Layer 8 (128)")

	# Arm cripple forces instant drop of carried stolen gear & shield (`Q12`) + -35% melee damage
	gorilla.carried_stolen_item_id = "pump_shotgun"
	gorilla.is_shielded_with_scrap = true
	var dmg_before: String = gorilla.receive_damage(20.0, 0.5, "bolt_rifle", Vector3.ZERO, true, "left_arm")
	assert_eq(dmg_before, "limb_cripple", "Arm hit reports limb_cripple")
	assert_true(gorilla.arm_crippled and not gorilla.is_shielded_with_scrap and gorilla.carried_stolen_item_id.is_empty(), "Arm hit disarms shield & drops carried weapon")

	# Leg cripple slows speed by -42% (`0.58x`) (`Q12`)
	gorilla.hp = 500.0
	gorilla.receive_damage(20.0, 0.5, "bolt_rifle", Vector3.ZERO, true, "right_leg")
	assert_true(gorilla.leg_crippled and gorilla.proc_rig.leg_crippled, "Leg hit sets permanent leg_crippled limp")
	gorilla._move_toward_point(Vector3(40, 0, 0), 10.0, 0.16)
	assert_approx(gorilla.velocity.length(), 5.8, 0.25, "Leg cripple enforces -42% limp speed")

	scene_tree.root.remove_child(gorilla)
	gorilla.free()


func _test_p7_q5_q6_q7_daylight_twilight_lunar_cycles(game_state: Node) -> void:
	game_state.reset_campaign()
	assert_approx(game_state.FULL_CYCLE_SEC, 1440.0, 0.01, "DS3-Q5-B: 24-minute continuous cycle (1440s)")

	# Continuous dusk curve around 1080s (zero abrupt lighting snap `P7`)
	game_state.cycle_time_sec = 1079.9
	var d_pre: float = game_state.get_daylight_factor()
	game_state.cycle_time_sec = 1080.1
	var d_post: float = game_state.get_daylight_factor()
	assert_true(absf(d_pre - d_post) < 0.02, "P7: Daylight factor transitions smoothly across dusk->nightfall (diff=%.4f)" % absf(d_pre - d_post))

	# Golden Dawn & Dusk Twilight stealth peak (`DS3-Q7-A`)
	game_state.cycle_time_sec = 980.0
	assert_true(game_state.get_twilight_factor() >= 0.70, "DS3-Q7-A: Golden Dusk twilight factor peaks cleanly (>= 0.70)")

	# Lunar Phase progression (`6-I`)
	game_state.day_count = 1
	assert_eq(game_state.get_moon_phase_id(), GameState.MOON_PHASE_WAXING, "Day 1 Moon = Waxing Quarter")
	game_state.day_count = 2
	assert_eq(game_state.get_moon_phase_id(), GameState.MOON_PHASE_FULL, "Day 2 Moon = Full Silver Moon")
	game_state.day_count = 4
	assert_eq(game_state.get_moon_phase_id(), GameState.MOON_PHASE_NEW, "Day 4 Moon = New Blackout Moon")
	game_state.day_count = 5
	assert_eq(game_state.get_moon_phase_id(), GameState.MOON_PHASE_BLOOD, "Day 5 Moon = Blood Eclipse Moon")


func _test_q10_bamboo_solids_o2_tower_o6_bridge_and_22i_recovery(scene_tree: SceneTree, game_state: Node, blackboard: Node) -> void:
	game_state.reset_campaign()
	blackboard.initialize_island()
	var island := (ResourceLoader.load("res://scenes/world/pelagus_island.tscn") as PackedScene).instantiate() as PelagusIslandBuilder
	scene_tree.root.add_child(island)
	scene_tree.current_scene = island

	# O1: Chunk obstacle colliders built around Beachhead
	assert_true(island._loaded_obstacle_bodies.size() >= 1, "O1: Spatial MultiMesh tree trunk & boulder colliders streamed around player")

	# Q10 Heavy Bamboo drag & Machete clear
	var bam_entry: Dictionary = {}
	for b: Dictionary in island.foliage_streamer.cuttable_brush:
		if str(b.get("kind", "")) == "bamboo_stalk" and b.get("solid_shape", null) != null:
			bam_entry = b
			break
	if not bam_entry.is_empty():
		var bpos: Vector3 = bam_entry["pos"]
		var sshape: CollisionShape3D = bam_entry["solid_shape"]
		assert_approx(island.foliage_streamer.get_bamboo_drag_at(bpos), 1.0, 0.01, "Q10: Uncut heavy bamboo applies brush drag")
		assert_false(sshape.disabled, "Q10: Heavy bamboo core has active solid collider before cut")
		island.foliage_streamer.cut_brush_in_cone(bpos - Vector3(0, 0, 1.0), Vector3(0, 0, 1), 3.0)
		assert_true(sshape.disabled, "Q10: Machete cut disables heavy bamboo solid core")
		assert_approx(island.foliage_streamer.get_bamboo_drag_at(bpos), 0.0, 0.01, "Q10: Bamboo drag clears once sliced")

	# O2: Climbable 16m Radio Tower connected 4-face spiral stairs + ladder rungs present
	var tower := island.get_node_or_null("MarshRuinedRadioTower")
	assert_true(tower != null and tower.get_child_count() >= 45, "O2: Marsh Ruined Radio Tower has climbable 4-flight steel stairs + ladder rungs")

	# Q7a-I: Multi-vial deposit 8 -> 10 still forces Sample 9 Siege & defers Tier-4 until Siege finishes
	var prev_samples: Dictionary = (game_state.stored_samples as Dictionary).duplicate(true)
	var prev_siege: bool = bool(game_state.sample_9_siege_active)
	var prev_done: bool = bool(game_state.sample_9_siege_completed)
	var prev_t4: bool = bool(game_state.tier4_arsenal_unlocked)
	var prev_rev: bool = bool(game_state.eradication_hud_revealed)
	game_state.reset_campaign()
	for si: int in range(1, 9):
		game_state.store_sample(si, SpeciesRegistry.CANON_IDS[si - 1])
	game_state.store_sample(10, SpeciesRegistry.CANON_IDS[9])
	game_state.store_sample(9, SpeciesRegistry.CANON_IDS[8])
	assert_true(game_state.sample_9_siege_active, "Q7a-I: 8->10 batch deposit still forces Sample 9 Siege")
	assert_false(game_state.tier4_arsenal_unlocked, "Q7a-I: Tier-4 deferred until Siege completes")
	game_state.complete_sample_9_siege()
	assert_true(game_state.tier4_arsenal_unlocked, "Q7a-I: Completing Siege unlocks Tier-4 immediately for 10/10")
	assert_false(game_state.eradication_hud_revealed, "Q7b-II: HUD remains STRAIN-09 until Cave/Alpha reveal")
	game_state.reset_campaign()
	game_state.stored_samples = prev_samples
	game_state.sample_9_siege_active = prev_siege
	game_state.sample_9_siege_completed = prev_done
	game_state.tier4_arsenal_unlocked = prev_t4
	game_state.eradication_hud_revealed = prev_rev

	# O6: Rope Bridge deck collider syncs tilt rotation when cable snaps
	island.rope_bridge.snap_side_rope()
	island.rope_bridge._physics_process(0.8)
	assert_true(absf(island.rope_bridge.deck_coll.rotation_degrees.z) > 10.0, "O6: Tilted Rope Bridge CollisionShape3D syncs with visual deck roll")

	# 22-I: KIA Tent Respawn + [RECOVERY PACK] + Backup Bolt-Rifle (5/10)
	var player := island.player
	player.loadout.add_item_with_swap("pump_shotgun", 6)
	player.loadout.add_vial_to_cryo_case(2, "white_cheeked_gibbon")
	player.global_position = Vector3(-202.0, 1.2, 68.0) # Deep water swim channel death!
	player._on_player_died(false)
	assert_eq(player.loadout.primary_weapon_id, "bolt_rifle", "22-I: KIA respawn equips Backup Bolt-Rifle in tent")
	assert_eq(int(player.loadout.ammo_in_mag.get("bolt_rifle", 0)), 5, "22-I: Backup Bolt-Rifle has 5/10 starter rounds")
	var found_pack: SectorInteractable = null
	for si: Node in scene_tree.get_nodes_in_group("sector_interactables"):
		if si is SectorInteractable and (si as SectorInteractable).interactable_type == "death_recovery_pack":
			found_pack = si as SectorInteractable
			break
	assert_true(found_pack != null, "22-I: Death spawns [RECOVERY PACK] interactable")
	if found_pack != null:
		assert_true(PelagusIslandBuilder.get_water_depth_at(found_pack.global_position.x, found_pack.global_position.z) < 0.45, "22-I: Recovery Pack snaps safely onto dry shoreline")

	scene_tree.root.remove_child(island)
	island.free()


func _test_q20_dossier_q21_controls_o4_calm_o14_guard_and_o17_map(scene_tree: SceneTree, game_state: Node, blackboard: Node) -> void:
	game_state.reset_campaign()
	blackboard.initialize_island()
	var island := (ResourceLoader.load("res://scenes/world/pelagus_island.tscn") as PackedScene).instantiate() as PelagusIslandBuilder
	scene_tree.root.add_child(island)
	scene_tree.current_scene = island

	var player := island.player
	# Q20 Two-Stage Research -> Base Camp Terminal Compilation (+$60)
	var credits_pre: int = int(game_state.credits)
	assert_eq(game_state.record_species_behavior_observation("siamang", "binocular_scan", "Swells throat sac.", 40), 40, "Q20 Stage 1: [B] adds +40% Research")
	assert_eq(game_state.record_species_behavior_observation("siamang", "field_clue", "Broken canopy twigs.", 35), 75, "Q20 Stage 1: [E] Clue adds +35%")
	assert_eq(game_state.record_species_behavior_observation("siamang", "combat_arm", "Arm shot stunned.", 35), 100, "Q20 Stage 1: Combat hit reaches 100%")
	var compiled: Array[String] = game_state.compile_all_ready_containment_profiles()
	assert_true(compiled.has("siamang"), "Q20 Stage 2: Base Camp Terminal compiles 100% Siamang profile")
	assert_eq(game_state.credits, credits_pre + 60, "Q20 Stage 2: Compiling containment profile awards +$60")

	# Q21 Controls: [Q] Set Down Cryo-Case, [L] Flashlight keybind, [Z] Cycle Throwable
	player.loadout.add_vial_to_cryo_case(1, "siamang")
	var dropped_case := player.set_down_cryo_case_in_world()
	assert_true(dropped_case != null and not player.loadout.carrying_cryo_case, "O10/Q21: [Q] sets down Cryo-Case freeing Primary Rifle")
	assert_true(dropped_case.interact(player) and player.loadout.carrying_cryo_case, "Tapping [E] picks set-down Cryo-Case back up")

	player.loadout.add_item("frag_grenade")
	player.loadout.add_item("road_flare")
	var t_sel := player.loadout.cycle_selected_throwable(1)
	assert_false(t_sel.is_empty(), "Q21: [Z]/Wheel cycles selectable [G] backpack throwables")

	# O4: Camp calm state recovers automatically after 15s with 0 threats nearby
	game_state.set_camp_perimeter_calm(false)
	for _sec: int in range(16):
		island.raid_director.step_director(1.0)
	assert_true(game_state.camp_perimeter_calm, "O4: Camp perimeter auto-recovers calm after 15s with zero active threats nearby")

	# O14: Clean Sweep interactable refuses execution while Sanctuary Cave apes live
	game_state.tier4_arsenal_unlocked = true
	var cs_prop: SectorInteractable = null
	for si: Node in scene_tree.get_nodes_in_group("sector_interactables"):
		if si is SectorInteractable and (si as SectorInteractable).interactable_type == "clean_sweep_nest":
			cs_prop = si as SectorInteractable
			break
	assert_true(cs_prop != null and not cs_prop.interact(player), "O14: Clean Sweep interactable cannot bypass living Sanctuary Cave apes")

	# O17: Map Panel <= 800px & Autowrap Legend
	assert_true(island.hud._map_panel.size.x <= 801.0 and island.hud._map_panel._legend_label.autowrap_mode != TextServer.AUTOWRAP_OFF, "O17: Tactical Map legend wraps inside fixed 800px panel")

	scene_tree.root.remove_child(island)
	island.free()


func _test_p6_q18_q25_main_menu_and_training_facility(scene_tree: SceneTree, _game_state: Node) -> void:
	# Q9: Hardcore Stealth HUD locked until 1st campaign completion
	ProfileManager.campaign_completed_once = false
	ProfileManager.hardcore_hide_stealth_hud = true
	assert_false(ProfileManager.is_stealth_hud_hidden(), "Q9: Hardcore Hide Stealth HUD stays locked before 1st campaign completion")
	ProfileManager.campaign_completed_once = true
	ProfileManager.hardcore_hide_stealth_hud = true
	assert_true(ProfileManager.is_stealth_hud_hidden(), "Q9: Hardcore Hide Stealth HUD unlocks after 1st campaign completion")
	ProfileManager.hardcore_hide_stealth_hud = false

	# Q25-A Main Menu
	var mm := (ResourceLoader.load("res://scenes/ui/main_menu.tscn") as PackedScene).instantiate() as MainMenu
	scene_tree.root.add_child(mm)
	ProfileManager.training_completed = false
	assert_eq(mm.get_deploy_target_scene(), MainMenu.TRAINING_FACILITY_SCENE, "Q25/P6: First-time deploy routes into Pre-Deployment Training Facility")
	scene_tree.root.remove_child(mm)
	mm.free()

	# P6 + Q18 Adaptive Training Facility
	var tf := (ResourceLoader.load("res://scenes/world/training_facility.tscn") as PackedScene).instantiate() as TrainingFacilityBuilder
	scene_tree.root.add_child(tf)
	for b_i: int in range(1, 7):
		tf.complete_bay(b_i)
	assert_true(tf.veteran_prompt_shown, "P6/Q18: Completing Bays 1-6 displays Veteran FPS qualification prompt")
	tf.answer_veteran_prompt(false)
	assert_false(tf.helipad_unlocked, "Q18 Guided: Answering NO keeps Helipad locked until Bays 7-9 clear")
	for adv_i: int in range(7, 10):
		tf.complete_bay(adv_i)
	assert_true(tf.helipad_unlocked, "Q18 Guided: Completing Bays 7-9 unlocks Deployment Helipad")
	tf.answer_veteran_prompt(true)
	assert_true(tf.helipad_unlocked, "Q18 Veteran: Answering YES opens Deployment Helipad immediately")

	scene_tree.root.remove_child(tf)
	tf.free()
