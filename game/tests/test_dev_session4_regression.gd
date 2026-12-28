class_name TestDevSession4Regression
extends TestSuiteBase

## Suite 11: Dev-Session 4 Regression Tests (RV-07, RV-17, RV-20, RV-23, RV-25, RV-27, RV-28, RV-29, RV-30, RV-33).


func run_all(scene_tree: SceneTree, game_state: Node, blackboard: Node) -> void:
	print("[Suite] TestDevSession4Regression")
	_test_rv27_stolen_item_drop(scene_tree, game_state, blackboard)
	_test_rv28_kia_wary_respawn_and_blackboard_decay(scene_tree, game_state, blackboard)
	_test_rv29_grounded_canopy_physics_and_treeline_mate(scene_tree, game_state, blackboard)
	_test_rv07_rainstorm_gunshot_muffle(scene_tree, game_state, blackboard)
	_test_rv30_rv23_esc_modal_stack_and_map_input_block(scene_tree, game_state, blackboard)
	_test_rv33_rv20_rv17_rv25_tower_profile_camp_ending(scene_tree, game_state, blackboard)
	_test_stage1b_full_island_rollout_contracts(scene_tree, game_state, blackboard)


func _test_rv27_stolen_item_drop(scene_tree: SceneTree, game_state: Node, blackboard: Node) -> void:
	game_state.reset_campaign()
	blackboard.initialize_island()
	var island := (ResourceLoader.load("res://scenes/world/pelagus_island.tscn") as PackedScene).instantiate() as PelagusIslandBuilder
	scene_tree.root.add_child(island)
	scene_tree.current_scene = island

	var drop_origin := Vector3(12.0, PelagusIslandBuilder.sample_height(12.0, 355.0), 355.0)
	var ape := island._spawn_primate("common_chimpanzee", false, drop_origin, false)
	ape.carried_stolen_item_id = "pump_shotgun"

	var before_items: Array[Node] = scene_tree.get_nodes_in_group("stealable_items")
	ape._drop_carried_stolen_item()

	assert_true(ape.carried_stolen_item_id.is_empty(), "RV-27: _drop_carried_stolen_item() clears ape carried_stolen_item_id")
	var dropped_item: WorldItem = null
	for n: Node in scene_tree.get_nodes_in_group("stealable_items"):
		if n is WorldItem and not before_items.has(n) and (n as WorldItem).item_id == "pump_shotgun":
			dropped_item = n as WorldItem
			break
	assert_true(dropped_item != null, "RV-27: _drop_carried_stolen_item() spawns WorldItem in 'stealable_items'")
	if dropped_item != null:
		assert_false(dropped_item.is_stolen_by_ape, "RV-27: Dropped stolen item resets is_stolen_by_ape == false")
		var floor_y := PelagusIslandBuilder.sample_height(dropped_item.global_position.x, dropped_item.global_position.z)
		assert_true(dropped_item.global_position.y >= floor_y + 0.30, "RV-27: Dropped WorldItem spawns cleanly above sample_height + 0.30m")

	scene_tree.root.remove_child(island)
	island.free()


func _test_rv28_kia_wary_respawn_and_blackboard_decay(scene_tree: SceneTree, game_state: Node, blackboard: Node) -> void:
	game_state.reset_campaign()
	blackboard.initialize_island()
	var island := (ResourceLoader.load("res://scenes/world/pelagus_island.tscn") as PackedScene).instantiate() as PelagusIslandBuilder
	scene_tree.root.add_child(island)
	scene_tree.current_scene = island

	var player := island.player
	# Train common_chimpanzee PolicyMatrix, species_awareness_tier, observation_queue, and habituation
	blackboard.species_awareness_tier["common_chimpanzee"] = 2
	var pol: PolicyMatrix = blackboard.get_policy("common_chimpanzee")
	pol.apply_outcome("ENCOUNTER_OPEN_FIELD", "PIN_AND_FLANK", 0.95, 10.0)
	blackboard.register_non_lethal_disruptor("common_chimpanzee", "flashbang")
	blackboard.report_combat_outcome("common_chimpanzee", "ENCOUNTER_OPEN_FIELD", "PIN_AND_FLANK", "RAID_SUCCESS", 0.95, true)
	blackboard.step_simulation(2.0) # flush 1 committed observation
	blackboard.report_combat_outcome("common_chimpanzee", "ENCOUNTER_NIGHT_CAMP", "SWARM_COHESION", "INJURY", 0.25, true)

	var saved_policy: Dictionary = pol.to_dict()
	var saved_tier: int = blackboard.get_awareness_tier("common_chimpanzee")
	var saved_committed: int = blackboard.observation_queue.total_committed
	var saved_pending: int = blackboard.observation_queue.get_pending_count()
	var saved_habituation: Dictionary = blackboard.habituation.to_dict()

	# Provoke local cell and stage a hostile non-Siege chimp < 20m from camp_spawn_pos
	var death_pos := Vector3(185.0, PelagusIslandBuilder.sample_height(185.0, 220.0), 220.0)
	blackboard.provoke_species("common_chimpanzee", death_pos)
	var camp_camper := island._spawn_primate(
		"common_chimpanzee",
		false,
		player.camp_spawn_pos + Vector3(8.0, 0.0, -7.0),
		false
	)
	camp_camper.state = PrimateAgent.AIState.COMBAT_TACTICAL
	camp_camper.detection_meter = 1.0

	player.global_position = death_pos
	game_state.tent_intact = true
	game_state.sample_9_siege_active = false
	player._on_player_died(false)

	assert_eq(blackboard.get_policy("common_chimpanzee").to_dict(), saved_policy, "RV-28: PolicyMatrix 100% preserved across KIA respawn")
	assert_eq(blackboard.get_awareness_tier("common_chimpanzee"), saved_tier, "RV-28: species_awareness_tier 100% preserved across KIA respawn")
	assert_eq(blackboard.observation_queue.total_committed, saved_committed, "RV-28: observation_queue committed count preserved")
	assert_eq(blackboard.observation_queue.get_pending_count(), saved_pending, "RV-28: observation_queue pending entries preserved")
	assert_eq(blackboard.habituation.to_dict(), saved_habituation, "RV-28: habituation tracker 100% preserved across KIA respawn")

	assert_true(blackboard.provoked_cells.is_empty(), "RV-28: provoked_cells cleared for new replacement mercenary")
	assert_true(blackboard.provoked_species.is_empty(), "RV-28: provoked_species cleared for new replacement mercenary")
	assert_true(blackboard.get_paranoia_at(player.camp_spawn_pos) >= 0.55, "RV-28: Camp cell retains wary paranoia >= 0.55 after KIA")
	assert_true(blackboard.get_paranoia_at(death_pos) >= 0.55, "RV-28: Death cell retains wary paranoia >= 0.55 after KIA")

	assert_eq(camp_camper.state, PrimateAgent.AIState.PATROL_NATURAL, "RV-28: Hostile non-Siege chimp resets to PATROL_NATURAL on KIA")
	var camper_camp_xz := Vector2(camp_camper.global_position.x - player.camp_spawn_pos.x, camp_camper.global_position.z - player.camp_spawn_pos.z).length()
	assert_true(camper_camp_xz >= 55.0, "RV-28: Hostile ape <20m from camp is relocated >= 55m away (dist=%.1fm)" % camper_camp_xz)

	assert_true(player.respawn_grace_sec > 0.0, "RV-28: Respawn sets positive respawn_grace_sec")
	var hp_pre := player.trauma.hp
	camp_camper.global_position = player.global_position + Vector3(1.2, 0.0, 0.0)
	camp_camper._perform_melee_attack(player)
	assert_approx(player.trauma.hp, hp_pre, 0.001, "RV-28: respawn_grace_sec blocks melee Tent spawn-kills")
	var doorway_ok: bool = blackboard.report_combat_outcome(
		"common_chimpanzee", "ENCOUNTER_TENT_DOORWAY", "APPROACH_FRONT_DOOR", "RAID_SUCCESS", 1.0, true
	)
	assert_false(doorway_ok, "RV-28: respawn_grace_sec blocks ENCOUNTER_TENT_DOORWAY PolicyMatrix saturation")

	# Blackboard decay fix: provoked_species resets to false even when provoked_cells becomes completely empty
	blackboard.provoke_species("bonobo", Vector3(20.0, 0.0, 350.0))
	assert_true(blackboard.is_species_provoked("bonobo"), "RV-28 setup: Bonobo summary provoked flag starts true")
	blackboard.step_simulation(305.0)
	assert_true(blackboard.provoked_cells.is_empty(), "RV-28: 305s step expires all provoked_cells")
	assert_false(blackboard.is_species_provoked("bonobo"), "RV-28: step_simulation(305.0) resets provoked_species[sp] = false even when provoked_cells empties")

	scene_tree.root.remove_child(island)
	island.free()


func _test_rv29_grounded_canopy_physics_and_treeline_mate(scene_tree: SceneTree, game_state: Node, blackboard: Node) -> void:
	game_state.reset_campaign()
	blackboard.initialize_island()
	var island := (ResourceLoader.load("res://scenes/world/pelagus_island.tscn") as PackedScene).instantiate() as PelagusIslandBuilder
	scene_tree.root.add_child(island)
	scene_tree.current_scene = island

	# Locate a dry open Beachhead coordinate > 30m away from any CanopyGraph node
	var open_pt := Vector3(0.0, PelagusIslandBuilder.sample_height(0.0, 405.0) + 0.05, 405.0)
	for try_z: float in [405.0, 398.0, 392.0, 412.0]:
		for try_x: float in [0.0, -6.0, 6.0, -12.0, 12.0]:
			var cand := Vector3(try_x, PelagusIslandBuilder.sample_height(try_x, try_z) + 0.05, try_z)
			if island.canopy_graph != null and not island.canopy_graph.has_support_near(cand, 28.0):
				open_pt = cand
				break
	assert_false(island.canopy_graph.has_support_near(open_pt, 2.8), "RV-29: Selected open ground probe has no CanopyGraph support")

	for sp_id: String in ["siamang", "white_cheeked_gibbon", "sumatran_orangutan"]:
		var ape := island.wildlife_director._instantiate_ape(sp_id, false, open_pt, "combatant")
		ape._physics_process(0.16)
		var g_y := PelagusIslandBuilder.sample_height(ape.global_position.x, ape.global_position.z)
		assert_false(ape.is_on_canopy, "RV-29: %s away from CanopyGraph stays grounded (is_on_canopy == false)" % sp_id)
		assert_true(ape.global_position.y <= g_y + 1.0, "RV-29: %s without canopy support stays near ground (y=%.2f <= %.2f)" % [sp_id, ape.global_position.y, g_y + 1.0])

	# Bereaved Siamang mate stays grounded or on real CanopyGraph nodes, never hovering in open sky
	var player := island.player
	player.global_position = open_pt
	var mate := island._spawn_primate("siamang", false, open_pt + Vector3(14.0, 0.0, -14.0), false)
	mate.mate_grief_active = true
	for _i: int in range(5):
		mate._tick_siamang_bereaved_shadow(0.2, player)
	if mate.is_on_canopy:
		assert_true(island.canopy_graph.has_support_near(mate.global_position, 18.0), "RV-29: Airborne bereaved Siamang mate is anchored to real CanopyGraph node")
	else:
		var m_gy := PelagusIslandBuilder.sample_height(mate.global_position.x, mate.global_position.z)
		assert_true(mate.global_position.y <= m_gy + 1.5, "RV-29: Grounded bereaved Siamang mate tracks treeline near ground")

	# Also verify with zero canopy graph (no trees anywhere within 55m) that bereaved mate never floats in sky
	var no_tree_mate := island._spawn_primate("siamang", false, open_pt + Vector3(10.0, 0.0, -10.0), false)
	no_tree_mate.canopy_graph_ref = null
	no_tree_mate.mate_grief_active = true
	for _j: int in range(5):
		no_tree_mate._tick_siamang_bereaved_shadow(0.2, player)
	assert_false(no_tree_mate.is_on_canopy, "RV-29: Bereaved Siamang mate with no CanopyGraph drops is_on_canopy == false (no sky hovering)")

	scene_tree.root.remove_child(island)
	island.free()


func _test_rv07_rainstorm_gunshot_muffle(scene_tree: SceneTree, game_state: Node, blackboard: Node) -> void:
	game_state.reset_campaign()
	blackboard.initialize_island()
	var island := (ResourceLoader.load("res://scenes/world/pelagus_island.tscn") as PackedScene).instantiate() as PelagusIslandBuilder
	scene_tree.root.add_child(island)
	scene_tree.current_scene = island

	var wc := island.weather_controller
	assert_true(wc != null and wc.is_in_group("weather"), "RV-07: WeatherController is registered in 'weather' group")

	wc.force_weather_state(WeatherController.WeatherState.TROPICAL_RAINSTORM, 120.0)
	assert_true(wc.is_rain_or_storm(), "RV-07: TROPICAL_RAINSTORM reports is_rain_or_storm() == true")

	var player := island.player
	var ape_pos := player.global_position + Vector3(65.0, 0.0, 0.0)
	ape_pos.y = PelagusIslandBuilder.sample_height(ape_pos.x, ape_pos.z) + 0.15
	var ape := island._spawn_primate("common_chimpanzee", false, ape_pos, false)
	ape.state = PrimateAgent.AIState.PATROL_NATURAL
	blackboard.recent_gunshots.clear()

	# 0.88 * 88 * 0.65 = 50.336m < 65m -> ape must NOT investigate during rainstorm
	blackboard.emit_acoustic_stimulus(player.global_position, 0.88, "gunshot", scene_tree)
	assert_eq(ape.state, PrimateAgent.AIState.PATROL_NATURAL, "RV-07: Single gunshot at ~65m is muffled under TROPICAL_RAINSTORM (50.3m < 65m)")

	# CLEAR weather: 0.88 * 88 = 77.44m > 65m -> ape DOES investigate
	wc.force_weather_state(WeatherController.WeatherState.CLEAR, 120.0)
	assert_false(wc.is_rain_or_storm(), "RV-07: CLEAR weather reports is_rain_or_storm() == false")
	blackboard.recent_gunshots.clear()
	blackboard.emit_acoustic_stimulus(player.global_position, 0.88, "gunshot", scene_tree)
	assert_eq(ape.state, PrimateAgent.AIState.INVESTIGATE_SOUND, "RV-07: Single gunshot at ~65m triggers INVESTIGATE_SOUND in CLEAR weather (77.4m > 65m)")

	scene_tree.root.remove_child(island)
	island.free()


func _make_esc_event() -> InputEventKey:
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_ESCAPE
	ev.keycode = KEY_ESCAPE
	ev.pressed = true
	return ev


func _test_rv30_rv23_esc_modal_stack_and_map_input_block(scene_tree: SceneTree, game_state: Node, blackboard: Node) -> void:
	game_state.reset_campaign()
	blackboard.initialize_island()
	var island := (ResourceLoader.load("res://scenes/world/pelagus_island.tscn") as PackedScene).instantiate() as PelagusIslandBuilder
	scene_tree.root.add_child(island)
	scene_tree.current_scene = island
	scene_tree.paused = false

	var hud := island.hud
	var player := island.player
	if hud._briefing_panel != null:
		hud._briefing_panel.visible = false

	# 1) Field Log -> [ESC] closes Field Log without pausing
	EventBus.field_log_opened.emit("Field Log", "Sample text")
	assert_true(hud._field_log_panel.visible, "RV-30 setup: Field Log opens")
	hud._unhandled_input(_make_esc_event())
	assert_false(hud._field_log_panel.visible, "RV-30: [ESC] closes Field Log")
	assert_false(scene_tree.paused, "RV-30: Closing Field Log with [ESC] does not pause game")

	# 2) [J] Dossier -> [ESC] closes Dossier without pausing
	hud.toggle_dossier()
	assert_true(hud._dossier_panel.visible, "RV-30 setup: Dossier opens")
	hud._unhandled_input(_make_esc_event())
	assert_false(hud._dossier_panel.visible, "RV-30: [ESC] closes Dossier")
	assert_false(scene_tree.paused, "RV-30: Closing Dossier with [ESC] does not pause game")

	# 3) Digital Tracking Map (_on_digital_map_requested / [M]) -> ui_blocks_input == true & [ESC] closes without pausing
	hud._on_digital_map_requested()
	assert_true(hud._map_panel.visible, "RV-23: Digital Tracking Map opens")
	assert_true(player.ui_blocks_input, "RV-23: Digital Tracking Map sets player.ui_blocks_input == true")
	hud._unhandled_input(_make_esc_event())
	assert_false(hud._map_panel.visible, "RV-30: [ESC] closes Digital Tracking Map")
	assert_false(player.ui_blocks_input, "RV-23: Closing Digital Tracking Map restores player.ui_blocks_input == false")
	assert_false(scene_tree.paused, "RV-30: Closing Map with [ESC] does not pause game")

	# 4) [ESC] with no modals opens Pause Menu
	hud._unhandled_input(_make_esc_event())
	assert_true(hud._pause_panel.visible, "RV-30: [ESC] with no open modals opens Pause Menu")
	assert_true(scene_tree.paused, "RV-30: Pause Menu pauses SceneTree")

	hud.set_paused(false)
	scene_tree.paused = false
	scene_tree.root.remove_child(island)
	island.free()


func _test_rv33_rv20_rv17_rv25_tower_profile_camp_ending(scene_tree: SceneTree, game_state: Node, blackboard: Node) -> void:
	game_state.reset_campaign()
	blackboard.initialize_island()
	var island := (ResourceLoader.load("res://scenes/world/pelagus_island.tscn") as PackedScene).instantiate() as PelagusIslandBuilder
	scene_tree.root.add_child(island)
	scene_tree.current_scene = island

	# RV-33: MarshRuinedRadioTower child count >= 45 & +14.0m deck/landing height
	var tower := island.get_node_or_null("MarshRuinedRadioTower")
	assert_true(tower != null and tower.get_child_count() >= 45, "RV-33: MarshRuinedRadioTower has >= 45 structural/stair/rung children")
	var has_top_deck := false
	if tower != null:
		for ch: Node in tower.get_children():
			if ch is CollisionShape3D and absf((ch as CollisionShape3D).position.y - 14.0) < 0.25:
				has_top_deck = true
				break
	assert_true(has_top_deck, "RV-33: MarshRuinedRadioTower includes +14.0m top deck/landing collider")

	# RV-33: Blood-trail discs spawned on wounded Alpha flee have cleanup tweens attached
	var tweens_before := scene_tree.get_processed_tweens().size()
	var alpha_pos := Vector3(14.0, PelagusIslandBuilder.sample_height(14.0, 355.0), 355.0)
	var fleeing_alpha := island._spawn_primate("bornean_orangutan", true, alpha_pos, false)
	fleeing_alpha.receive_damage(fleeing_alpha.max_hp * 0.50, 1.0, "bolt_rifle", island.player.global_position)
	assert_eq(fleeing_alpha.state, PrimateAgent.AIState.FLEE_AND_REPORT_WITNESS, "RV-33: Wounded Bornean Alpha enters FLEE_AND_REPORT_WITNESS")
	assert_true(scene_tree.get_processed_tweens().size() >= tweens_before + 4, "RV-33: Wounded Alpha blood-trail discs attach 90s cleanup tweens")

	# RV-20: ProfileManager isolation path
	assert_eq(ProfileManager.get_active_profile_path(), "user://canopy_profile_test.json", "RV-20: ProfileManager uses isolated user://canopy_profile_test.json during tests")

	# RV-17: ForwardCamp constants & order_supply_bundle()
	assert_approx(ForwardCamp.TENT_MAX_HP, 180.0, 0.01, "RV-17: ForwardCamp.TENT_MAX_HP == 180.0")
	assert_approx(ForwardCamp.TENT_TIER2_MAX_HP, 260.0, 0.01, "RV-17: ForwardCamp.TENT_TIER2_MAX_HP == 260.0")
	game_state.credits = 1500
	var bundle_items: Array[String] = ["gauze", "road_flare"]
	var bundle_pod := island.camp.order_supply_bundle(bundle_items, island.camp.global_position + Vector3(4.0, 0.0, 4.0), false)
	assert_true(bundle_pod != null and bundle_pod is ParachuteSupplyPod, "RV-17: order_supply_bundle() spawns 1 ParachuteSupplyPod")
	if bundle_pod is ParachuteSupplyPod:
		assert_eq((bundle_pod as ParachuteSupplyPod).bundled_item_ids, bundle_items, "RV-17: Bundle pod carries bundled_item_ids")

	# RV-25: EndingController clamps final slide timer and exposes Return to Main Menu / Restart Campaign buttons
	var ec := island.ending_controller
	assert_true(ec != null, "RV-25: PelagusIslandBuilder initializes EndingController")
	if ec != null:
		assert_true(ec.play_ending(GameState.ENDING_MERCENARY_PAYOUT), "RV-25: play_ending() starts ending sequence")
		while ec.current_slide_index < ec.active_profile.slides.size() - 1:
			ec.advance_slide()
		ec._process(99.0)
		assert_approx(ec.slide_timer_sec, 0.0, 0.001, "RV-25: Final slide timer clamps at 0.0")
		assert_true(ec.is_playing, "RV-25: Ending remains active on final slide")
		assert_true(ec._end_actions_row.visible and ec._menu_btn.visible and ec._restart_btn.visible, "RV-25: Final slide exposes Return to Main Menu & Restart Campaign buttons")
		assert_eq(ec._menu_btn.text, "Return to Main Menu", "RV-25: Return to Main Menu button text verified")
		assert_eq(ec._restart_btn.text, "Restart Campaign", "RV-25: Restart Campaign button text verified")

	scene_tree.paused = false
	GameState.active_ending_id = ""
	scene_tree.root.remove_child(island)
	island.free()


func _test_stage1b_full_island_rollout_contracts(scene_tree: SceneTree, game_state: Node, blackboard: Node) -> void:
	game_state.reset_campaign()
	blackboard.initialize_island()

	# 1) Locked Economy, Clock Normalization & Alpha Sample Total Payouts
	assert_eq(game_state.credits, 200, "Stage1B: Starting credits locked at $200")
	assert_approx(CampGenerator.MAX_FUEL_SEC, 1080.0, 0.01, "Stage1B: CampGenerator.MAX_FUEL_SEC normalized to 1080s (18m = 0.75 cycle)")
	game_state.record_primate_kill(false, "common_chimpanzee")
	assert_eq(game_state.credits, 240, "Stage1B: Act I standard primate kill awards +$40")
	game_state.current_act = 2
	game_state.record_primate_kill(false, "common_chimpanzee")
	assert_eq(game_state.credits, 270, "Stage1B: Act II+ standard primate kill awards +$30")
	game_state.record_primate_kill(true, "siamang")
	game_state.store_sample(1, "siamang")
	assert_eq(game_state.credits, 270 + 450, "Stage1B: Alpha #01-08 kill ($300) + Cryo deposit ($150) totals exact $450")
	var pre_gorilla_c: int = game_state.credits
	game_state.record_primate_kill(true, "eastern_mountain_gorilla")
	game_state.store_sample(10, "eastern_mountain_gorilla")
	assert_eq(game_state.credits, pre_gorilla_c + 600, "Stage1B: Apex Gorilla Alpha #09-10 kill ($400) + Cryo deposit ($200) totals exact $600")

	game_state.reset_campaign()
	blackboard.initialize_island()
	var island := (ResourceLoader.load("res://scenes/world/pelagus_island.tscn") as PackedScene).instantiate() as PelagusIslandBuilder
	scene_tree.root.add_child(island)
	scene_tree.current_scene = island

	# 2) Solid-vs-Soft Jolt Physics Contract + 10-Vial Physical Cryo-Cooler + Ecological Trails
	var strata := island.get_node_or_null("HighlandRavineStrata")
	assert_true(strata is StaticBody3D, "Stage1B: HighlandRavineStrata upgraded to solid Jolt StaticBody3D")
	var strata_boxes := 0
	var strata_trimesh := 0
	if strata != null:
		var s_stack: Array[Node] = [strata]
		while not s_stack.is_empty():
			var s_cur: Node = s_stack.pop_back()
			if s_cur is CollisionShape3D:
				var s_sh := (s_cur as CollisionShape3D).shape
				if s_sh is BoxShape3D:
					strata_boxes += 1
				elif s_sh is ConcavePolygonShape3D:
					strata_trimesh += 1
			for s_ch: Node in s_cur.get_children():
				s_stack.append(s_ch)
	assert_eq(strata_boxes, 0, "Stage1B: HighlandRavineStrata has ZERO invisible BoxShape3D wall hacks")
	assert_true(strata_trimesh >= 24, "Stage1B: HighlandRavineStrata attaches real GLB ConcavePolygonShape3D trimeshes (%d)" % strata_trimesh)
	assert_eq(island.camp.cryo_cooler._vial_meshes.size(), 10, "Stage1B: CryoCooler builds 10 physical glass sample vial tubes")
	assert_true(island._trail_ecology_sites.size() >= 12, "Stage1B: Ecological trail storytelling props deployed along mud footpaths")

	# 3) KIA Signal Order Contract: IslandBlackboard.on_new_mercenary_respawn() MUST run BEFORE EventBus.player_respawned emits!
	blackboard.provoke_species("common_chimpanzee", island.camp.global_position)
	var signal_order_verified := [false]
	var check_cb := func(_spawn_pos: Vector3) -> void:
		signal_order_verified[0] = blackboard.provoked_cells.is_empty() and not blackboard.is_species_provoked("common_chimpanzee")
	EventBus.player_respawned.connect(check_cb)
	game_state.handle_player_death(island.camp.global_position + Vector3(8.0, 0.0, -8.0), [], island.camp.global_position, false)
	EventBus.player_respawned.disconnect(check_cb)
	assert_true(signal_order_verified[0], "Stage1B: IslandBlackboard.on_new_mercenary_respawn() runs strictly BEFORE EventBus.player_respawned emits")

	# 4) Heat Matrix Split: Camp-Defense (<=40m of camp while hostile <=55m) vs Porch-Sniping Outward
	blackboard.base_heat = 10.0
	blackboard.camp_defense_heat = 0.0
	# Porch-sniping outward when ZERO hostiles threaten camp -> feeds global base_heat!
	blackboard.register_world_hazard(island.camp.global_position + Vector3(3.0, 0.0, 3.0), "gunshot", 1.0)
	assert_true(blackboard.base_heat > 15.0, "Stage1B: Unprovoked porch-sniping outward feeds global island_hunting_heat (base_heat)")
	var heat_snapshot: float = blackboard.base_heat
	# Now place a hostile raiding chimp within <=55m of camp -> defensive shot <=40m feeds camp_defense_heat ONLY!
	var raider_pos := island.camp.global_position + Vector3(18.0, 0.0, -18.0)
	raider_pos.y = PelagusIslandBuilder.sample_height(raider_pos.x, raider_pos.z)
	var raider := island._spawn_primate("common_chimpanzee", false, raider_pos, false)
	raider.state = PrimateAgent.AIState.SILENT_RAID_CAMP
	blackboard.register_world_hazard(island.camp.global_position + Vector3(4.0, 0.0, 2.0), "gunshot", 1.0)
	assert_approx(blackboard.base_heat, heat_snapshot, 0.01, "Stage1B: Defensive shot <=40m from camp against raider <=55m adds ZERO global base_heat")
	assert_true(blackboard.camp_defense_heat >= 6.0, "Stage1B: Defensive camp-ring shot routes into fast-decaying camp_defense_heat")

	# 5) Dynamic Corporate Surge (+0% Camp Drop vs +5% Act I -> +12% Act II High-Heat -> +20% Night/Siege Near-Player Drop)
	game_state.current_act = 1
	game_state.cycle_time_sec = 200.0
	game_state.sample_9_siege_active = false
	blackboard.base_heat = 10.0
	assert_approx(island.camp.get_near_player_surge_multiplier(), 1.05, 0.001, "Stage1B: Act I daytime low-heat Near-Player surge == +5% (1.05x)")
	game_state.current_act = 2
	blackboard.base_heat = 48.0
	assert_approx(island.camp.get_near_player_surge_multiplier(), 1.12, 0.001, "Stage1B: Act II high-heat (>=40) Near-Player surge == +12% (1.12x)")
	game_state.cycle_time_sec = 1150.0 # Night phase
	assert_approx(island.camp.get_near_player_surge_multiplier(), 1.20, 0.001, "Stage1B: Night / Siege Near-Player surge == +20% (1.20x)")
	game_state.cycle_time_sec = 200.0

	# 6) Strict Two-Layer Mystery Spoiler Gate & Act III Titan-Fall Broken Hope
	var log03: SectorInteractable = null
	var log06: SectorInteractable = null
	var dead_alpha: SectorInteractable = null
	for si: Node in scene_tree.get_nodes_in_group("sector_interactables"):
		if si is SectorInteractable:
			var s_obj := si as SectorInteractable
			if s_obj.log_id == "log_03_marsh_tower":
				log03 = s_obj
			elif s_obj.log_id == "log_06_sanctuary_cave":
				log06 = s_obj
			elif s_obj.interactable_type == "dead_alpha_inspection":
				dead_alpha = s_obj
	assert_true(log03 != null and not log03.log_body.to_lower().contains("zero viral load") and not log03.log_body.to_lower().contains("no strain-09"), "Stage1B: Sector 2 log_03_marsh_tower contains ZERO premature 'no virus' spoiler")
	assert_true(log06 != null and not log06.visible and not log06.interact(island.player), "Stage1B: Dr. Sato's log_06_sanctuary_cave strictly gated before Act III")
	assert_true(dead_alpha != null and not dead_alpha.visible and not dead_alpha.interact(island.player), "Stage1B: Sanctuary dead_alpha_inspection strictly gated before Act III")

	# Unlock Act III -> reveals Dr. Sato's 0.00% PCR dossier & puts Sanctuary Cave survivors into Broken-Hope state!
	game_state.tier4_arsenal_unlocked = true
	island._on_tier4_arsenal_dropped()
	assert_true(log06.visible and log06.log_body.contains("0.00% VIRAL LOAD"), "Stage1B: Act III reveals Dr. Sato's signed 0.00% VIRAL LOAD PCR dossier")
	assert_true(log06.interact(island.player) and game_state.extractor_truth_discovered, "Stage1B: Reading Dr. Sato's Act III Sanctuary dossier unlocks Apex Witness truth")
	var sanc_apes := scene_tree.get_nodes_in_group("passive_sanctuary_apes")
	assert_true(not sanc_apes.is_empty() and (sanc_apes[0] as PrimateAgent).broken_hope_sanctuary, "Stage1B: Titan's fall puts Sanctuary Cave survivors into broken_hope_sanctuary state")

	scene_tree.root.remove_child(island)
	island.free()
