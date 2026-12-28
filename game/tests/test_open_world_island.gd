class_name TestOpenWorldIsland
extends TestSuiteBase

## Suite 8: Verifies Seamless 1.2 km Open-World Pelagus Island (Locked Option B),
## Pack-Up Forward Camp Relocation, Biome Landmarks, Passive Wounded Cave Apes,
## Real White Phosphorus & Signal Flare Projectiles, FPS Viewmodels, Top Compass,
## and Procedural Placeholder Audio routed through PrimateBus!


func run_all(scene_tree: SceneTree, game_state: Node, blackboard: Node, audio_dir: Node, session_auth: Node) -> void:
	print("[Suite] TestOpenWorldIsland")
	_test_procedural_audio_synthesis(audio_dir)
	_test_terrain_heightmap_and_flat_clearings()
	_test_seamless_island_biomes_camp_relocation_and_weapons(scene_tree, game_state, blackboard, session_auth)


func _test_procedural_audio_synthesis(audio_dir: Node) -> void:
	var synthesized_count: int = 0
	for cid: Variant in audio_dir.cue_paths.keys():
		var wav: AudioStream = audio_dir.get_or_synthesize_stream(str(cid))
		if wav is AudioStreamWAV and (wav as AudioStreamWAV).data.size() > 256:
			synthesized_count += 1
	assert_eq(synthesized_count, audio_dir.cue_paths.size(), "All %d audio cues synthesize valid procedural placeholder WAV buffers" % audio_dir.cue_paths.size())
	assert_true(audio_dir.play_cue("chimp_alarm", Vector3.ZERO, 0.7, "PrimateBus"), "Primate vocal cue plays cleanly on PrimateBus")


func _test_terrain_heightmap_and_flat_clearings() -> void:
	var coast_y: float = PelagusIslandBuilder.sample_height(0.0, 395.0)
	var marsh_y: float = PelagusIslandBuilder.sample_height(-225.0, 75.0)
	var highland_y: float = PelagusIslandBuilder.sample_height(-65.0, -210.0)
	var caldera_y: float = PelagusIslandBuilder.sample_height(0.0, -430.0)
	var caldera_rim_y: float = PelagusIslandBuilder.sample_height(96.0, -430.0)
	var ocean_y: float = PelagusIslandBuilder.sample_height(550.0, 0.0)
	var volcano_summit_y: float = PelagusIslandBuilder.sample_height(-25.0, -650.0)
	var islet_bluff_y: float = PelagusIslandBuilder.sample_height(875.0, 605.0)
	var sandbar_y: float = PelagusIslandBuilder.sample_height(620.0, 517.0)
	var plunge_depth: float = PelagusIslandBuilder.get_water_depth_at(302.0, -62.0)

	assert_true(coast_y > 2.0 and coast_y < 6.0, "Southern coast beachhead sits cleanly above sea level (y=%.1fm)" % coast_y)
	assert_true(marsh_y < PelagusIslandBuilder.MARSH_WATER_Y, "Sector 2 marsh basin dips below waist-deep water surface (y=%.2fm < %.2fm)" % [marsh_y, PelagusIslandBuilder.MARSH_WATER_Y])
	assert_true(highland_y > 28.0, "Sector 4 Highland Crags rise well above lowlands (y=%.1fm)" % highland_y)
	assert_true(caldera_y > 45.0, "Sector 5 Volcanic Caldera basin rises high above island (y=%.1fm)" % caldera_y)
	assert_true(caldera_rim_y > caldera_y + 10.0, "Volcanic Caldera Rim towers above inner basin (rim=%.1fm vs basin=%.1fm)" % [caldera_rim_y, caldera_y])
	assert_true(ocean_y < 0.0, "Eastern Waterfall Cove slopes into deep ocean seabed (y=%.1fm)" % ocean_y)
	assert_true(volcano_summit_y > 190.0, "Mt. Pelagus Active Stratovolcano towers >190m above sea level (y=%.1fm)" % volcano_summit_y)
	assert_true(islet_bluff_y > 9.0, "Southeast Offshore Reef Islet rises above ocean (y=%.1fm)" % islet_bluff_y)
	assert_true(sandbar_y > -1.2 and sandbar_y < 0.2, "Southeast Sandbar Causeway is wadeable shallow reef water (y=%.2fm)" % sandbar_y)
	assert_true(plunge_depth > 1.2, "East Karst 36m Waterfall carves a deep emerald plunge pool (depth=%.2fm)" % plunge_depth)
	assert_true(PelagusIslandBuilder.get_lava_intensity_at(-34.0, -444.0) > 0.75, "Caldera molten crater pool exports high lava_hazard_mask (>0.75)")
	assert_true(PelagusIslandBuilder.get_lava_intensity_at(-37.0, -398.0) < 0.35, "Columnar basalt land-bridge crossing stays safe from molten lava")

	# Verify every Clearing Node has a 100% flat pad so Tent/Fences sit flush!
	for spec: Dictionary in PelagusIslandBuilder.CLEARING_SPECS:
		var cp: Vector3 = spec["pos"]
		var h_center: float = PelagusIslandBuilder.sample_height(cp.x, cp.z)
		var h_edge: float = PelagusIslandBuilder.sample_height(cp.x + 12.0, cp.z - 10.0)
		assert_approx(h_center, cp.y, 0.05, "Clearing %d center exact elevation" % int(spec["sector"]))
		assert_approx(h_edge, cp.y, 0.05, "Clearing %d 15m perimeter completely flat for Tent/Fences" % int(spec["sector"]))


func _test_seamless_island_biomes_camp_relocation_and_weapons(scene_tree: SceneTree, game_state: Node, blackboard: Node, session_auth: Node) -> void:
	session_auth.reset_to_solo()
	game_state.reset_campaign()
	blackboard.initialize_island()

	var packed := ResourceLoader.load("res://scenes/world/pelagus_island.tscn") as PackedScene
	assert_true(packed != null, "Seamless Pelagus Island open-world scene loads cleanly")
	var island := packed.instantiate() as PelagusIslandBuilder
	scene_tree.root.add_child(island)
	scene_tree.current_scene = island

	# 1) Verify all 5 biome landmarks exist in one seamless open world
	assert_true(island.get_node_or_null("CoastalSurveyShack") != null, "Sector 1 Survey Shack exists on open island")
	assert_true(island.get_node_or_null("MarshFloodWater") != null and island.get_node_or_null("MarshRuinedRadioTower") != null, "Sector 2 Flooded Marsh & 16m Radio Tower exist")
	assert_true(island.get_node_or_null("LimestoneCaveTunnel") != null, "Sector 3 Walk-In Limestone Cave exists")
	assert_true(island.get_node_or_null("HighlandRopeBridge") != null, "Sector 4 Suspended Rope Bridge exists")
	assert_true(island.get_node_or_null("HeartlandSanctuaryCave") != null, "Sector 5 Heartland Sanctuary Cave exists")
	assert_eq(island.clearing_nodes.size(), 7, "All 7 Pelagus 2.0 Forward Camp Clearing Nodes [C1-C7] spawned across 3.0 km archipelago")
	assert_eq(island.survey_ziplines.size(), 5, "All 5 Overgrown Steel Survey Cable Ziplines spawned across cliffs and valleys")

	# Verify wading across SE Sandbar Causeway to Offshore Reef Islet never triggers false deep-ocean desertion!
	island.player.global_position = Vector3(620.0, PelagusIslandBuilder.sample_height(620.0, 517.0) + 0.1, 517.0)
	island.perimeter_guard.step_perimeter_check(0.2, island.player)
	assert_false(island.perimeter_guard.in_warning_zone, "Wading across shallow SE Sandbar Causeway to Offshore Reef Islet does not trigger desertion warning")

	# Verify SurveyZipline ride & gunshot-flushed canopy bird flocks!
	var zip0: SurveyZipline = island.survey_ziplines[0]
	assert_true(zip0.interact(island.player) and zip0.is_riding(), "Interacting with SurveyZipline attaches contractor to catenary steel cable")
	zip0._active_rider = null
	island.player.global_position = island.camp.global_position + Vector3(0.0, 0.1, 0.2)
	EventBus.audio_cue_requested.emit("rifle_shot", Vector3(-25.0, 6.0, 360.0), 0.92)
	assert_true(island.ambient_life != null and island.ambient_life.get_flushed_flock_count() >= 1, "Unsuppressed gunfire flushes nearby canopy tropical bird flocks skyward")

	# 2) Verify Dynamic Bubble Ecosystem (zero static Day-1 Alphas; all 10 species clue trails + passive cave apes coexist!)
	assert_true(island.wildlife_director != null, "DynamicWildlifeDirector active on seamless open island")
	assert_eq(island.wildlife_director.spawned_clue_props.size(), 10, "All 10 canon Hominoidea species have active tracking trails across the open island")
	var day1_static_alphas: int = 0
	var ambient_bubble_apes: int = 0
	for n: Node in scene_tree.get_nodes_in_group("primates"):
		if n is PrimateAgent:
			var a_chk := n as PrimateAgent
			if a_chk.is_alpha:
				day1_static_alphas += 1
			elif not a_chk.is_passive_wounded:
				ambient_bubble_apes += 1
	assert_eq(day1_static_alphas, 0, "Zero fixed Day-1 Alphas spawned at start (Earned Alpha Hunting — Locked Q1.1/Q2.1)")
	assert_true(ambient_bubble_apes >= 16, "Minecraft-style player bubble populated with clustered ambient primates (got %d)" % ambient_bubble_apes)

	var wounded_apes := scene_tree.get_nodes_in_group("passive_sanctuary_apes")
	assert_eq(wounded_apes.size(), 6, "Heartland Sanctuary Cave houses 6 passive wounded non-combatant apes")
	var wounded0: PrimateAgent = wounded_apes[0] as PrimateAgent
	assert_true(wounded0.get_binocular_readout().contains("WOUNDED NON-COMBATANT"), "Binoculars reveal wounded non-combatant cave apes")

	# 3) Verify Pack-Up & Relocate ONE Active Forward Camp (Locked A2 + O12 >=1 Sample Gate) + Clean Survival Bonus
	game_state.store_sample(1, "siamang")
	var credits_before: int = game_state.credits
	var clearing2: CampClearingNode = island.clearing_nodes[1]
	assert_true(clearing2.interact(island.player), "Relocating Forward Camp to Clearing 2 succeeds with secured sample")
	assert_eq(game_state.active_camp_clearing, 2, "GameState records active camp at Clearing 2")
	assert_true(island.camp.global_position.distance_to(clearing2.global_position) < 0.2, "ONE active Forward Camp physically relocated flush to Clearing 2")
	assert_eq(game_state.credits, credits_before + game_state.CLEAN_SURVIVAL_BONUS_CREDITS, "Clean Survival Bonus awarded on advancing camp inland")

	# 4) Verify Waist-Deep Marsh Water Detection
	island.player.global_position = Vector3(-225.0, PelagusIslandBuilder.sample_height(-225.0, 75.0) + 0.1, 75.0)
	island._update_biome_atmosphere_and_region(0.1)
	assert_true(island.player.in_marsh_water, "Standing in Sector 2 Marsh Basin activates waist-deep marsh slow-water")
	assert_eq(game_state.current_sector, 2, "Region tracking seamlessly updates current_sector to 2 on foot")

	# 5) Verify FPS Weapon Viewmodel, Minimalist Top Compass & Real Viewport Mouse-Look Pipeline!
	assert_true(island.player.viewmodel != null, "First-person WeaponViewmodel attached to player camera")
	island.player.viewmodel.set_equipped_item("machete")
	assert_eq(island.player.viewmodel.current_item_id, "machete", "WeaponViewmodel switches to Machete silhouette cleanly")
	assert_true(island.hud._compass_bar != null, "Minimalist Top Compass rendered on HUD")
	assert_eq(island.hud._crosshair_h.mouse_filter, Control.MOUSE_FILTER_IGNORE, "Crosshair ignores mouse events so (640,360) never swallows mouse look")
	assert_true(island.get_compass_markers().size() >= 5, "Top Compass receives live CAMP + Clearing Node bearings")

	var yaw_before: float = island.player.rotation.y
	var pitch_before: float = island.player.head.rotation.x
	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(640.0, 360.0)
	motion.relative = Vector2(120.0, -60.0)
	scene_tree.root.push_input(motion)
	assert_true(absf(island.player.rotation.y - yaw_before) > 0.05, "Pushing InputEventMouseMotion at viewport center (640,360) rotates player yaw")
	assert_true(absf(island.player.head.rotation.x - pitch_before) > 0.03, "Pushing InputEventMouseMotion at viewport center (640,360) pitches camera head")

	# 5b) Verify Unprovoked Wildlife Realism, Zero Empty-Cooler Raids, Underground Floor Clamp, Bounty & Field Logs!
	game_state.first_blood_drawn = false
	blackboard.provoked_species.clear()
	game_state.stored_samples.clear()
	blackboard.base_heat = 85.0
	island.player.global_position = Vector3(0.0, 20.0, 0.0) # Far from camp
	island.raid_director._raid_cooldown = 0.0
	island.raid_director.step_director(1.0)
	var raiding_count: int = 0
	var wild_chimp: PrimateAgent = null
	for n: Node in scene_tree.get_nodes_in_group("primates"):
		if n is PrimateAgent:
			var a: PrimateAgent = n
			if a.state == PrimateAgent.AIState.SILENT_RAID_CAMP:
				raiding_count += 1
			if not a.is_alpha and not a.is_passive_wounded and wild_chimp == null:
				wild_chimp = a
	assert_eq(raiding_count, 0, "Zero silent camp raids occur when first_blood_drawn=false and Cryo-Cooler has 0 samples")

	assert_true(wild_chimp != null, "Found wild Common Chimpanzee scout")
	island.player.global_position = wild_chimp.global_position + Vector3(0.0, 0.0, 5.0)
	wild_chimp.state = PrimateAgent.AIState.TERRITORIAL_WARNING
	wild_chimp._tick_territorial_warning(0.2, island.player)
	assert_true(wild_chimp.state != PrimateAgent.AIState.COMBAT_TACTICAL, "Unprovoked wild primate bluffs/backs up at 5m instead of attacking first")

	# Force ape underground -> _enforce_terrain_floor() snaps it cleanly onto terrain surface!
	var surf_y: float = PelagusIslandBuilder.sample_height(wild_chimp.global_position.x, wild_chimp.global_position.z)
	wild_chimp.global_position.y = surf_y - 6.0
	wild_chimp._enforce_terrain_floor()
	assert_true(wild_chimp.global_position.y >= surf_y - 0.01, "Underground ape snapped cleanly back onto terrain surface")

	# Killing 1 standard ape provokes species, sets first_blood_drawn, awards +$40 (Act I) & displays bounty popup!
	var killed_sp: String = wild_chimp.species_id
	var c_before_kill: int = game_state.credits
	wild_chimp.receive_damage(500.0, 1.0, "bolt_rifle", island.player.global_position, true)
	assert_true(game_state.first_blood_drawn and blackboard.is_species_provoked(killed_sp), "Killing an ape draws first blood & provokes its species")
	assert_eq(game_state.credits, c_before_kill + 40, "Killing 1 standard ape in Act I awards +$40 contract bounty")
	assert_true(island.hud._bounty_label.text.contains("+$40"), "HUD flashes +$40 bounty popup under crosshair")

	# Reading a Field Log awards +$40 Intel Bonus & opens Field Log reader
	var log_prop: SectorInteractable = null
	for obj: Node in scene_tree.get_nodes_in_group("sector_interactables"):
		if obj is SectorInteractable and (obj as SectorInteractable).interactable_type == "field_log":
			log_prop = obj as SectorInteractable
			break
	assert_true(log_prop != null and log_prop.interact(island.player), "In-world Field Log interactable reads cleanly")
	assert_true(island.hud._field_log_panel.visible, "Field Log tactical reader displays premise/lore text")

	# 6) Verify Real White Phosphorus Fire Zone & Signal Flare Projectiles + Act III Clean Sweep completion
	game_state.tier4_arsenal_unlocked = true
	island.player.loadout.add_item_with_swap("wp_launcher", 3)
	island.player.loadout.equip_slot("primary")
	island.player._fire_cooldown = 0.0
	assert_true(island.player.fire_active_weapon(), "Firing White Phosphorus Launcher spawns real projectile")
	var projs := scene_tree.get_nodes_in_group("incendiary_projectiles")
	assert_eq(projs.size(), 1, "Physical IncendiaryProjectile spawned for WP Launcher")
	var wp_proj: IncendiaryProjectile = projs[0] as IncendiaryProjectile
	wp_proj._ignite_white_phosphorus_zone()
	assert_true(wp_proj.is_burning_zone and wp_proj._cloud_root != null, "WP canister ignites lingering burning white-hot fire & smoke cloud")

	island.player.loadout.add_item_with_swap("flare_gun", 1)
	island.player.loadout.equip_slot("sidearm")
	island.player._fire_cooldown = 0.0
	assert_true(island.player.fire_active_weapon(), "Firing Signal Flare Gun spawns arcing luminous flare projectile")
	assert_eq(scene_tree.get_nodes_in_group("incendiary_projectiles").size(), 2, "Signal Flare projectile spawned cleanly")

	# Wiping out all 6 passive sanctuary apes after Tier-4 unlock completes Protocol Clean Sweep
	for wa: Node in wounded_apes:
		if wa is PrimateAgent:
			(wa as PrimateAgent).receive_damage(500.0, 1.0, "wp_launcher", island.player.global_position)
	assert_true(game_state.clean_sweep_completed, "Killing all passive wounded Sanctuary Cave apes completes Protocol Clean Sweep")

	# Cleanup all spawned projectiles cleanly before freeing island
	for pr: Node in scene_tree.get_nodes_in_group("incendiary_projectiles"):
		pr.get_parent().remove_child(pr)
		pr.free()
	scene_tree.root.remove_child(island)
	island.free()
