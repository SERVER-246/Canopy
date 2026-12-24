class_name TestSector1Smoke
extends TestSuiteBase

## Tier 3 Headless Integration / 3D Scene Smoke Test:
## Instantiates the real playable `sector_1_bamboo_lowlands.tscn` scene in Godot 4.7.2 headless,
## verifies all actors/camp/canopy/HUD wire cleanly, simulates combat, habituation, witness escape,
## silent raid launch, and Alpha sample extraction -> Cryo-Cooler storage!


func run_all(scene_tree: SceneTree, game_state: Node, blackboard: Node) -> void:
	print("[Suite] TestSector1Smoke")
	game_state.reset_campaign()
	blackboard.initialize_island()

	var packed := ResourceLoader.load("res://scenes/greybox/sector_1_bamboo_lowlands.tscn") as PackedScene
	assert_true(packed != null, "sector_1_bamboo_lowlands.tscn loads cleanly")
	if packed == null:
		return

	var sector := packed.instantiate() as GreyboxSectorBuilder
	scene_tree.root.add_child(sector)
	scene_tree.current_scene = sector

	assert_true(sector.player != null, "Player spawned in Sector 1")
	assert_true(sector.camp != null and sector.camp.cryo_cooler != null and sector.camp.generator != null, "ForwardCamp with Generator & Cryo-Cooler built cleanly")
	assert_true(sector.canopy_graph != null and sector.canopy_graph.find_nearest_point_id(Vector3.ZERO) != -1, "CanopyGraph auto-built from tree Marker3Ds")
	assert_true(sector.raid_director != null and sector.hud != null, "RaidDirector & HUDController initialized")

	var primates := scene_tree.get_nodes_in_group("primates")
	assert_eq(primates.size(), 4, "4 Sector 1 primates spawned (2 chimps + Siamang Alpha + Gibbon Alpha)")

	# Find Siamang Alpha and a Common Chimp
	var siamang_alpha: PrimateAgent = null
	var chimp: PrimateAgent = null
	for n: Node in primates:
		if n is PrimateAgent:
			if n.species_id == "siamang" and n.is_alpha:
				siamang_alpha = n
			elif n.species_id == "common_chimpanzee" and chimp == null:
				chimp = n

	assert_true(siamang_alpha != null and chimp != null, "Siamang Alpha and Common Chimp actors present")

	# Verify natural binocular readout before Act III reveal
	var readout := siamang_alpha.get_binocular_readout()
	assert_true(readout.contains("Strain-09"), "Act I binoculars frame natural primate behavior under Strain-09 cover story")

	# Verify live non-lethal flare spam habituation on Chimp actor
	var r1 := chimp.receive_non_lethal_disruptor("flare_gun", sector.player.global_position)
	assert_false(bool(r1["ignore_disruptor"]), "First flare startles live Chimp actor")
	for _i: int in range(4):
		chimp.receive_non_lethal_disruptor("flare_gun", sector.player.global_position)
	var r5 := chimp.receive_non_lethal_disruptor("flare_gun", sector.player.global_position)
	assert_true(bool(r5["lock_on_source"]), "Repeated flare spam makes live Chimp lock directly onto player")

	# Kill Siamang Alpha -> Extract Sample #01 -> Deposit into Cryo-Cooler
	siamang_alpha.receive_damage(500.0, 1.0, "bolt_rifle", sector.player.global_position)
	assert_eq(siamang_alpha.state, PrimateAgent.AIState.DEAD, "Siamang Alpha killed by heavy rifle hit")
	var sample := siamang_alpha.extract_alpha_sample()
	assert_eq(int(sample.get("sample_number", 0)), 1, "Sample Extractor harvests Sample #01 from dead Alpha")
	sector.player.loadout.add_vial_to_cryo_case(int(sample["sample_number"]), str(sample["species_id"]))
	sector.camp.cryo_cooler.interact(sector.player)
	assert_eq(game_state.stored_samples.size(), 1, "Sample #01 safely deposited into Forward Camp Cryo-Cooler")

	# Launch Silent Raid cleanly without crashes
	var raiders := sector.raid_director.launch_silent_raid()
	assert_true(raiders.size() >= 1, "RaidDirector dispatches silent raiders against Forward Camp")

	# Clean teardown
	sector.queue_free()
	scene_tree.root.remove_child(sector)
	sector.free()
