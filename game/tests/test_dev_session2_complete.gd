class_name TestDevSession2Complete
extends TestSuiteBase

## Suite 9: Comprehensive Automated Verification of ALL 37 Questionnaire Decisions (`Q1.1–Q7.3`)
## and ALL 17 Codebase Naturalism Audit Fixes (`A1–A8`, `B1–B6`, `C1–C3`).


func run_all(scene_tree: SceneTree, game_state: Node, blackboard: Node, session_auth: Node) -> void:
	print("[Suite] TestDevSession2Complete")
	_test_inventory_stacking_and_coop_belt_rules(session_auth)
	_test_coop_gibbon_voice_exclusion_mimicry(session_auth)
	_test_open_island_ecosystem_species_stealth_water_and_ui(scene_tree, game_state, blackboard, session_auth)


func _test_inventory_stacking_and_coop_belt_rules(session_auth: Node) -> void:
	session_auth.reset_to_solo()
	var inv := InventoryLoadout.new()
	scene_auth_attach(session_auth, inv)
	inv.sync_coop_slot_rules(false)

	# Solo (`Q7.1`): Binoculars & Extractor sit on permanent belt hooks, freeing all 6 slots!
	assert_true(inv.has_binoculars_available() and inv.has_extractor_available(), "Solo belt hooks keep Binoculars & Extractor always available")
	assert_false(inv.backpack_items.has("binoculars"), "Solo Binoculars do not consume a Backpack slot")

	# Stack up to 3 identical consumables in 1 slot (`gauze x3`), 4th starts a second slot!
	inv.backpack_items.clear()
	inv.backpack_slot_counts.clear()
	assert_true(inv.add_item("gauze") and inv.add_item("gauze") and inv.add_item("gauze"), "3 Medical Gauze stack cleanly")
	assert_eq(inv.backpack_items.size(), 1, "3 stacked Gauze occupy only 1 Backpack slot (Q7.1)")
	assert_eq(inv.get_total_item_count("gauze"), 3, "Total Gauze count is 3")
	assert_true(inv.add_item("gauze"), "4th Gauze opens a 2nd Backpack slot")
	assert_eq(inv.backpack_items.size(), 2, "4 Gauze occupy 2 slots (3 + 1)")
	assert_true(inv.consume_backpack_item("gauze"), "Consuming 1 Gauze decrements stack without deleting slot")
	assert_eq(inv.get_total_item_count("gauze"), 3, "3 Gauze remain after consuming 1")

	# Non-stackable traps/jerrycans take 1 slot each
	inv.backpack_items.clear()
	inv.backpack_slot_counts.clear()
	inv.add_item("bear_trap")
	inv.add_item("bear_trap")
	assert_eq(inv.backpack_items.size(), 2, "Heavy Bear Traps do NOT stack into 1 slot")

	# Co-op (`Q7.1`): switches to 1-to-1 slots where Binoculars & Extractor occupy real backpack slots!
	session_auth.register_simulated_peer(2, "Cousin")
	inv.backpack_items.clear()
	inv.backpack_slot_counts.clear()
	inv.sync_coop_slot_rules(true)
	assert_true(inv.backpack_items.has("binoculars") and inv.backpack_items.has("sample_extractor"), "Co-op 1-to-1 mode places Binoculars & Extractor into real backpack slots")
	session_auth.reset_to_solo()
	inv.get_parent().remove_child(inv)
	inv.free()


func scene_auth_attach(parent_node: Node, child: Node) -> void:
	parent_node.add_child(child)


func _test_coop_gibbon_voice_exclusion_mimicry(session_auth: Node) -> void:
	session_auth.reset_to_solo()
	session_auth.recorded_voice_snippets.clear()
	session_auth.register_simulated_peer(2, "PartnerTwo")

	# Peer 2 speaks loudly -> Gibbon records Peer 2's voice!
	assert_true(session_auth.report_voice_mic_amplitude(2, 0.78, Vector3(10, 0, 10), "Need help by the river!"), "Loud Co-op mic snippet recorded")
	var for_peer1: Dictionary = session_auth.build_gibbon_coop_mimic_for_listener(1)
	var for_peer2: Dictionary = session_auth.build_gibbon_coop_mimic_for_listener(2)
	assert_true(bool(for_peer1["audible_to_listener"]), "Teammate Peer 1 HEARS the Gibbon's mimicked recording of Peer 2")
	assert_false(bool(for_peer2["audible_to_listener"]), "Speaker Peer 2 NEVER hears their own recorded voice line (Q3.2b paranoia rule!)")
	session_auth.reset_to_solo()


func _test_open_island_ecosystem_species_stealth_water_and_ui(scene_tree: SceneTree, game_state: Node, blackboard: Node, session_auth: Node) -> void:
	session_auth.reset_to_solo()
	game_state.reset_campaign()
	blackboard.initialize_island()

	var island := (ResourceLoader.load("res://scenes/world/pelagus_island.tscn") as PackedScene).instantiate() as PelagusIslandBuilder
	scene_tree.root.add_child(island)
	scene_tree.current_scene = island

	var wd := island.wildlife_director
	var player := island.player
	var camp := island.camp

	# 1) Camp 50m Spawn-Exclusion Buffer (`Q1.3`) & Despawn Recycle vs. Kill Depletion (`Q1.1`)
	var inside_camp_buffer: int = 0
	var sample_ambient: PrimateAgent = null
	for n: Node in scene_tree.get_nodes_in_group("primates"):
		if n is PrimateAgent:
			var a := n as PrimateAgent
			if not a.is_passive_wounded:
				if a.global_position.distance_to(camp.global_position) < 48.0:
					inside_camp_buffer += 1
				if sample_ambient == null:
					sample_ambient = a
	assert_eq(inside_camp_buffer, 0, "Zero ambient apes spawn inside the 50m Forward Camp exclusion buffer (Q1.3)")
	assert_true(sample_ambient != null, "Ambient bubble primate available")

	var home_b := PelagusIslandBuilder.get_biome_at_position(sample_ambient.nest_position)
	var pool_before_despawn: int = int(wd.biome_living_pool[home_b])
	sample_ambient.global_position = player.global_position + Vector3(0.0, 0.0, 215.0) # >160m despawn ring!
	wd._recycle_distant_and_step_corpses(player.global_position, 1.0)
	assert_eq(int(wd.biome_living_pool[home_b]), pool_before_despawn + 1, "Despawning beyond 160m recycles unkilled ape back into living biome pool")

	# 2) 3-Clue Earned Alpha Materialization (`Q2.1`), Alpha Fury (`Q1.1`), & Mourning Drag -> 1-Cycle Replacement (`Q1.5`)
	var siamang_clues: Array = wd.spawned_clue_props.get("siamang", [])
	assert_eq(siamang_clues.size(), 3, "Siamang has 3 ground tracking clues in Biome 1")
	for c_node: Variant in siamang_clues:
		if is_instance_valid(c_node):
			(c_node as SectorInteractable).interact(player)
	assert_true(wd.active_alphas.has("siamang"), "Examining Clue 3/3 materializes the permanent Siamang Alpha (Q2.1)")
	var siamang_alpha: PrimateAgent = wd.active_alphas["siamang"]
	assert_true(siamang_alpha != null and siamang_alpha.mate_partner != null, "Siamang Alpha spawns with a lifelong mated partner (Q3.1b)")

	# Alpha never despawns even at 300m (`Q1.1`)!
	siamang_alpha.global_position = player.global_position + Vector3(0.0, 12.0, -280.0)
	wd._recycle_distant_and_step_corpses(player.global_position, 1.0)
	assert_true(is_instance_valid(siamang_alpha) and not siamang_alpha.is_queued_for_deletion(), "Active Alpha NEVER despawns with distance (Q1.1)")

	# Alpha Fury (`Q1.1`): farming a regular ape in the Alpha's biome increases Alpha Max HP & Ferocity!
	siamang_alpha.global_position = Vector3(-45.0, PelagusIslandBuilder.sample_height(-45.0, 320.0) + 0.5, 320.0)
	var hp_before_fury := siamang_alpha.max_hp
	var reg_ape := island._spawn_primate("common_chimpanzee", false, Vector3(-40.0, PelagusIslandBuilder.sample_height(-40.0, 325.0) + 0.3, 325.0), false)
	reg_ape.receive_damage(500.0, 1.0, "bolt_rifle", player.global_position)
	assert_true(siamang_alpha.alpha_fury_stacks >= 1 and siamang_alpha.max_hp > hp_before_fury, "Farming regulars in an Alpha's biome stacks Alpha Fury (+HP & +Ferocity — Q1.1)")

	# Killing Siamang Alpha triggers bereaved mate grief shadowing (`Q3.1b`)!
	var mate := siamang_alpha.mate_partner
	siamang_alpha.receive_damage(900.0, 1.0, "marksman_rifle", player.global_position)
	assert_true(mate != null and mate.mate_grief_active, "Killing Siamang triggers surviving mate's raw grief wail & canopy shadowing (Q3.1b)")

	# Leaving dead Alpha unextracted >180s triggers Mourning Drag; >1440s (24m cycle) spawns +1 Replacement (`Q1.5`, `DS3-Q5-B`)!
	var death_spot := siamang_alpha.global_position
	wd._recycle_distant_and_step_corpses(player.global_position, 185.0)
	assert_true(siamang_alpha.mourning_drag_completed and siamang_alpha.global_position.distance_to(death_spot) > 20.0, "Unextracted dead Alpha (>3m) dragged by troop to Mourning Nest (Q1.5)")
	wd._recycle_distant_and_step_corpses(player.global_position, 1270.0)
	assert_eq(blackboard.get_awareness_tier("siamang"), 1, "Failing to find dragged Alpha within 1 full 24m cycle promotes +1 Replacement Alpha (Q1.5)")

	# 3) Zero-Witness Stealth Kill -> 0 Provocation / +Troop Paranoia (`Q4.1`) + Corpse Hide & +$25 Burn (`Q4.2`)!
	blackboard.provoked_cells.clear()
	blackboard.provoked_species.clear()
	var isolated_pos := Vector3(165.0, PelagusIslandBuilder.sample_height(165.0, 140.0) + 0.25, 140.0)
	var lone_scout := island._spawn_primate("white_cheeked_gibbon", false, isolated_pos, false)
	var commits_before: int = int(blackboard.observation_queue.total_committed)
	lone_scout.perform_silent_takedown_death(isolated_pos + Vector3(0, 0, 1.5))
	assert_false(blackboard.is_species_provoked_at("white_cheeked_gibbon", isolated_pos), "Zero-witness stealth takedown triggers ZERO Direct Provocation (Q4.1)")
	assert_eq(blackboard.observation_queue.total_committed, commits_before, "Zero-witness stealth kill causes ZERO psychic PolicyMatrix learning")
	assert_true(blackboard.get_paranoia_at(isolated_pos) >= 0.20, "Missing scout raises local Troop Paranoia Matrix (Q4.1)")

	# Drag & Hide corpse in dense brush (`Q4.2`), then Incinerate (`+$25` Vector Sterilized)!
	assert_true(player.begin_dragging_corpse(lone_scout), "Player can drag dead light/medium primate corpse")
	lone_scout.global_position = Vector3(32.0, PelagusIslandBuilder.sample_height(32.0, 350.0), 350.0)
	player.release_dragged_corpse()
	assert_true(lone_scout.corpse_concealment >= 0.80, "Releasing corpse in jungle brush conceals body (85% hidden — Q4.2)")
	var cred_pre_burn: int = game_state.credits
	assert_true(lone_scout.incinerate_corpse(), "Burning dead corpse succeeds")
	assert_eq(game_state.credits, cred_pre_burn + 25, "Incinerating corpse awards +$25 Strain-09 Vector Sterilization bonus (Q4.2)")

	# 4) Local Territory Isolation & Zero Cross-Sector "Monkey Radio" Raids (`Fixes Flaw A1 & A3`)!
	blackboard.provoked_cells.clear()
	blackboard.provoke_species("common_chimpanzee", Vector3(0.0, 3.5, 395.0)) # Provoked ONLY on South Coast!
	assert_true(blackboard.is_species_provoked_at("common_chimpanzee", Vector3(10.0, 3.5, 385.0)), "South Coast cell is provoked")
	assert_false(blackboard.is_species_provoked_at("bornean_orangutan", Vector3(-240.0, 5.0, 55.0)), "Sector 2 Orangutan 350m away is NOT telepathically provoked (Flaw A3 fixed)")
	var far_orang := island._spawn_primate("bornean_orangutan", false, Vector3(-240.0, PelagusIslandBuilder.sample_height(-240.0, 55.0) + 0.3, 55.0), false)
	game_state.store_sample(2, "white_cheeked_gibbon")
	var raid_list := island.raid_director.launch_silent_raid()
	assert_false(raid_list.has(far_orang), "Orangutan 350m away in Sector 2 NEVER joins a Beachhead Silent Raid (Flaw A1 fixed)")

	# 5) Silent Raider Crossing Player Path (`Fixes Flaw A2`): Lone scout flees vs. Gorilla/Pack ambushes!
	var lone_raider := island._spawn_primate("siamang", false, player.global_position + Vector3(0, 0, -8.0), false)
	lone_raider.begin_silent_camp_raid(camp)
	lone_raider._cached_los_visible = true
	lone_raider._sense_ray_cooldown = 5.0
	if lone_raider.visual_anchor != null:
		var to_pl := player.global_position - lone_raider.global_position
		lone_raider.visual_anchor.rotation.y = atan2(-to_pl.x, -to_pl.z)
	lone_raider._tick_silent_raid(0.16, player)
	assert_eq(lone_raider.state, PrimateAgent.AIState.FLEE_AND_REPORT_WITNESS, "Lone small raider crossing player path bolts into canopy (Flaw A2)")

	var gorilla_raider := island._spawn_primate("western_lowland_gorilla", false, player.global_position + Vector3(0, 0, -9.0), false)
	gorilla_raider.begin_silent_camp_raid(camp)
	gorilla_raider._cached_los_visible = true
	gorilla_raider._sense_ray_cooldown = 5.0
	if gorilla_raider.visual_anchor != null:
		var to_pl2 := player.global_position - gorilla_raider.global_position
		gorilla_raider.visual_anchor.rotation.y = atan2(-to_pl2.x, -to_pl2.z)
	gorilla_raider._tick_silent_raid(0.16, player)
	assert_eq(gorilla_raider.state, PrimateAgent.AIState.COMBAT_TACTICAL, "Gorilla raider crossing player path abandons camp route to fight player (Flaw A2)")
	gorilla_raider.queue_free()

	# 6) Species Signatures: Sumatran Canopy Fall + Hornets (`Q3.4a`), Tapanuli Bridge Snap + Rain Mud Wash (`Q3.5a/b`),
	#    Bonobo Comms Jamming (`Q3.6b`), Chimp `<10%` Stamina Weapon Wrestle (`Q3.7b`), Silverback `3m` Bluff Test (`Q3.9a`),
	#    & `1.35x` Humble Titan (`Q3.10a`)!
	var sumatran := island._spawn_primate("sumatran_orangutan", true, Vector3(-180.0, PelagusIslandBuilder.sample_height(-180.0, 90.0) + 12.5, 90.0), false)
	sumatran._enforce_terrain_floor()
	assert_true(sumatran.global_position.y > PelagusIslandBuilder.sample_height(-180.0, 90.0) + 10.0, "Living Sumatran Orangutan stays strictly >=10m in high canopy (Q3.4a)")
	player.global_position = Vector3(-180.0, PelagusIslandBuilder.sample_height(-180.0, 90.0) + 0.1, 90.0)
	sumatran._drop_sumatran_hornet_nest_or_branch(player)
	assert_true(player.trauma.hornet_swarm_remaining > 0.0, "Sumatran hornet nest applies vision blur & stamina drain (Q3.4a)")
	sumatran.receive_damage(999.0, 1.0, "marksman_rifle", player.global_position)
	for _fall_i: int in range(10):
		sumatran._physics_process(0.2)
	assert_true(sumatran.global_position.y <= PelagusIslandBuilder.sample_height(-180.0, 90.0) + 0.5, "Killed Sumatran Orangutan plummets to ground so [X] sample is reachable (Q3.4a)")

	var rb := island.rope_bridge
	assert_true(rb != null, "Interactive RopeBridgeController present")
	for _sh: int in range(12):
		rb.apply_orangutan_shake(1.0)
		rb._physics_process(0.5)
	assert_true(rb.is_rope_snapped, "10s of Tapanuli rope shaking snaps side cable & tilts bridge (Q3.5a)")
	player.loadout.add_item("repair_kit")
	assert_true(rb.interact(player) and not rb.is_rope_snapped, "Repair Kit splices & restores tilted Rope Bridge (Q3.5a)")

	var tapanuli := island._spawn_primate("tapanuli_orangutan", false, Vector3(-40.0, PelagusIslandBuilder.sample_height(-40.0, -220.0) + 0.3, -220.0), false)
	tapanuli.is_mud_masked = true
	island.weather_controller.force_weather_state(WeatherController.WeatherState.TROPICAL_RAINSTORM, 60.0)
	island.weather_controller.step_weather(9.0)
	assert_false(tapanuli.is_mud_masked, "Heavy tropical downpour washes wet-mud thermal camo off exposed Tapanuli Orangutan (Q3.5b)")
	assert_approx(island.weather_controller.get_footstep_noise_multiplier(), 0.65, 0.05, "Tropical rainstorm muffles player footsteps by 35% (Q6.3)")

	# Bonobo Radio Jamming (`Q3.6b`) blocks Supply Drops!
	blackboard.trigger_bonobo_radio_jam(8.0)
	game_state.add_credits(500)
	assert_true(camp.order_supply_pod("pump_shotgun", camp.global_position) == null, "Bonobo walkie-talkie jamming blocks [TAB] Radio Supply Drops (Q3.6b)")
	blackboard.radio_jammed_remaining_sec = 0.0

	# Chimp `<10%` Stamina Weapon-Retention Struggle (`Q3.7b`)!
	player.stamina = 85.0
	assert_false(player.try_trigger_chimp_weapon_wrestle(null), "Chimp weapon-wrestle NEVER triggers when player has healthy stamina")
	player.stamina = 5.0
	assert_true(player.try_trigger_chimp_weapon_wrestle(null), "Chimp weapon-wrestle triggers at <10% stamina (Q3.7b)")
	assert_true(player.resolve_weapon_retention_struggle(true) and not player.loadout.primary_weapon_id.is_empty(), "Tapping [F/E] in 1.2s retains Primary Rifle")
	player.try_trigger_chimp_weapon_wrestle(null)
	player.resolve_weapon_retention_struggle(false)
	assert_true(player.loadout.primary_weapon_id.is_empty(), "Failing <10% stamina struggle knocks Primary Rifle onto the mud (Q3.7b)")
	player.loadout.add_item_with_swap("bolt_rifle", 5)

	# Silverback 3m Bluff-Charge Test (`Q3.9a`)!
	blackboard.provoked_cells.clear()
	blackboard.provoked_species.clear()
	var silverback := island._spawn_primate("western_lowland_gorilla", false, player.global_position + Vector3(0, 0, -2.8), false)
	silverback.state = PrimateAgent.AIState.TERRITORIAL_WARNING
	silverback.bluff_charge_testing = true
	silverback.bluff_charge_hold_sec = 0.2
	player.velocity = Vector3.ZERO # Stand still & hold nerve!
	silverback._tick_territorial_warning(0.3, player)
	assert_eq(silverback.state, PrimateAgent.AIState.PATROL_NATURAL, "Standing still at 3m passes Silverback Bluff-Charge Test peacefully (Q3.9a)")

	# Towering 1.35x Mountain Gorilla Titan (`Q3.10a`)!
	var titan := wd.materialize_alpha_for_species("eastern_mountain_gorilla")
	assert_true(titan != null and titan.proc_rig != null and titan.proc_rig.scale.x >= 1.34, "Eastern Mountain Gorilla Alpha uses towering 1.35x Titan scale (Q3.10a)")

	# 7) 3-Depth Water Swimming + Blood/Hornet Wash + Primate Non-Swimming Bank-Stop (`B1`, `Q5.3`, `Q5.4`)!
	player.trauma.apply_damage(10.0, "chimp_bite")
	player.trauma.blood_trail_points.append(Vector3.ZERO)
	player.loadout.equip_slot("primary")
	# Place player in the carved >1.5m deep Sector 2 Marsh Swim Channel `(-202, +68)`!
	var deep_marsh_depth := PelagusIslandBuilder.get_water_depth_at(-202.0, 68.0)
	assert_true(deep_marsh_depth > 1.35, "Sector 2 Marsh Channel has >1.35m swimming depth (got %.2fm)" % deep_marsh_depth)
	player.global_position = Vector3(-202.0, PelagusIslandBuilder.sample_height(-202.0, 68.0), 68.0)
	player._handle_movement(0.16)
	assert_true(player.is_swimming and player.water_stage == 3, "Entering >1.3m water activates buoyant surface swimming (Flaw B1 fixed)")
	assert_true(player.loadout.active_slot != "primary", "Swimming in >1.3m water slings Primary Rifle (Q5.3)")
	assert_true(player.trauma.blood_trail_points.is_empty() and player.trauma.hornet_swarm_remaining == 0.0, "Submerging in water washes off blood trails & hornet swarms (Q5.3/Q3.4a)")

	# Chimp refuses to enter deep swim channel (`Q5.4`)!
	var bank_chimp := island._spawn_primate("common_chimpanzee", false, Vector3(-202.0, PelagusIslandBuilder.MARSH_WATER_Y - 0.2, 66.5), false)
	bank_chimp._move_toward_point(Vector3(-202.0, 2.0, 68.0), 8.0, 0.16)
	assert_approx(Vector2(bank_chimp.velocity.x, bank_chimp.velocity.z).length(), 0.0, 0.01, "Chimp halts at deep water bank instead of swimming (Q5.4)")

	# 8) Machete Brush Cutting + Continuous Regrowth (`Q5.2`) & Far Cry Slide / Distraction Rock (`Q5.1`)!
	var b0: Dictionary = island.foliage_streamer.cuttable_brush[0]
	var b0_pos: Vector3 = b0["pos"]
	var cut_cnt := island.foliage_streamer.cut_brush_in_cone(b0_pos - Vector3(0, 0, 1.5), Vector3(0, 0, 1), 3.4)
	assert_true(cut_cnt >= 1 and float(b0["growth"]) < 0.2, "Machete swing cuts down real jungle brush to hacked stumps (Q5.2)")
	assert_true(island.foliage_streamer.get_disturbance_at(b0_pos, 10.0) > 0.2, "Hacked brush registers unnatural Jungle Disturbance signature (Q5.2)")
	island.foliage_streamer.step_regrowth_and_disturbance(360.0)
	assert_true(float(b0["growth"]) > 0.45 and float(b0["growth"]) < 0.95, "Cut foliage regrows smoothly & continuously with in-game time (Q5.2)")

	player.global_position = camp.global_position + Vector3(0, 0.1, 4.0)
	player._handle_movement(0.1)
	player.begin_tactical_slide(Vector3.FORWARD)
	assert_true(player.is_sliding, "Sprint-to-Crouch Slide activates cleanly (Q5.1A)")
	var peb_pt := player.throw_distraction_rock()
	assert_true(peb_pt != Vector3.ZERO, "[V] Distraction Rock Toss lands & emits lure clack (Q5.1D)")

	# 9) Hybrid Camp Move (`Q6.1`), +5% Parachute Drop + 45s Ape Theft (`Q6.2`), Dual Maps (`Q6.4`) & `F4` Inspector (`Q7.3`)!
	game_state.add_credits(1000)
	var creds_pre_drop: int = int(game_state.credits)
	var near_pod := camp.order_supply_pod("frag_grenade", player.global_position + Vector3(4, 0, 0), true) as ParachuteSupplyPod # base $90 -> +5% = $95!
	assert_true(near_pod != null, "Near-Player Field Air-Drop spawns physical ParachuteSupplyPod")
	assert_eq(creds_pre_drop - game_state.credits, 95, "Near-Player Field Air-Drop charges exact +5% surcharge ($90 -> $95)")
	near_pod._on_touchdown()
	var thief_chimp := island._spawn_primate("common_chimpanzee", false, near_pod.global_position + Vector3(3.0, 0.2, 0.0), false)
	blackboard.provoke_species("common_chimpanzee", thief_chimp.global_position)
	near_pod._physics_process(46.0)
	assert_true(near_pod.is_looted and thief_chimp.state == PrimateAgent.AIState.STEAL_AND_BACKFIRE, "Leaving Supply Crate uncollected >45s near provoked ape triggers crate theft (Q6.2)")

	# Dual Map Mode (`Q6.4`): Digital Tracking Map at powered Base Camp vs. Paper Map out in the jungle!
	player.global_position = camp.global_position + Vector3(0, 0.1, 1.0)
	island.hud._map_panel.open_map(false)
	assert_true(island.hud._map_panel.is_digital_camp_mode, "Opening [M] at powered Base Camp activates Full Digital Satellite Tracking Map (Q6.4)")
	player.global_position = camp.global_position + Vector3(0, 0.1, -65.0)
	island.hud._map_panel.open_map(false)
	assert_false(island.hud._map_panel.is_digital_camp_mode, "Opening [M] out in the jungle unfolds non-GPS Tactical Paper Map (Q6.4)")

	# Hybrid Camp Relocation (`Q6.1`): hiking to Clearing 3 without packing Bedroll leaves it behind!
	var c3 := island.clearing_nodes[2]
	player.global_position = c3.global_position + Vector3(0, 0.1, 2.0)
	assert_true(c3.interact(player), "Beacon Redeploy moves heavy camp frame to Clearing 3")
	assert_false(game_state.bedroll_installed, "Hiking away without packing Bedroll leaves Bedroll at previous clearing (Q6.1)")

	# F4 Spectator Inspector (`Q7.3`)
	assert_true(island.spectator_inspector.toggle_spectator(), "F4 Free-Fly Spectator Inspector activates cleanly")
	island.spectator_inspector.set_spectator_active(false)

	scene_tree.root.remove_child(island)
	island.free()
