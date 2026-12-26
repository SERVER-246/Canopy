class_name TestCampAndRaids
extends TestSuiteBase


func run_all(game_state: Node, blackboard: Node) -> void:
	print("[Suite] TestCampAndRaids")
	_test_generator_cryo_spoilage_and_ice_packs(game_state, blackboard)
	_test_perimeter_defenses_and_counter_intel(game_state)
	_test_tent_reinforcement_and_supply_pod_heat(game_state, blackboard)
	_test_canopy_graph_astar3d()


func _test_generator_cryo_spoilage_and_ice_packs(game_state: Node, blackboard: Node) -> void:
	game_state.reset_campaign()
	blackboard.initialize_island()
	game_state.store_sample(1, "siamang")

	var gen := CampGenerator.new()
	var cooler := CryoCooler.new()
	cooler.generator_ref = gen

	# Generator ON -> raises Base Heat and freezes spoilage
	assert_true(cooler.is_powered(), "Cryo-Cooler powered when generator runs")
	var parent_holder := Node.new()
	game_state.get_tree().root.add_child(parent_holder)
	parent_holder.add_child(gen)
	parent_holder.add_child(cooler)
	gen.step_generator(60.0)
	assert_true(blackboard.base_heat > 1.5, "Running generator raises acoustic Base Heat")
	assert_false(cooler.step_cooler(300.0), "Powered Cryo-Cooler prevents sample spoilage")

	# Generator OFF -> starts 540s spoilage countdown unless Ice Pack active
	gen.toggle_power()
	assert_false(cooler.is_powered(), "Toggling generator off cuts Cryo-Cooler power")
	cooler.apply_ice_pack()
	cooler.step_cooler(100.0)
	assert_approx(cooler.spoilage_remaining_sec, CryoCooler.UNPOWERED_SPOILAGE_SEC, 0.1, "Ice Pack protects unpowered samples silently")

	# Deplete Ice Pack + unpowered timer -> samples spoil!
	cooler.step_cooler(80.0)
	assert_false(cooler.step_cooler(200.0), "200s unpowered still inside 540s margin")
	assert_true(cooler.step_cooler(400.0), "Samples spoil after 540s unpowered without ice")
	assert_eq(game_state.stored_samples.size(), 0, "Spoiled samples removed from cooler")

	parent_holder.queue_free()
	game_state.get_tree().root.remove_child(parent_holder)
	parent_holder.free()


func _test_perimeter_defenses_and_counter_intel(game_state: Node) -> void:
	game_state.reset_campaign()
	var fence := PerimeterDefense.new()
	fence.defense_type = "chain_link"
	fence.max_hp = 160.0
	fence.hp = 160.0

	# Chimp chip damage slows down raid; Silverback rips right through (3.5x)
	assert_false(fence.receive_breach_damage(25.0, false), "Chain-link fence holds briefly against single chimp strike")
	assert_true(fence.receive_breach_damage(50.0, true), "Charging Silverback tears straight through chain-link fence (3.5x breach)")

	# Trail Camera logs sightings until Sumatran Orangutan obstructs lens with leaves
	var cam := CounterIntelSensor.new()
	cam.sensor_type = "trail_camera"
	assert_true(cam.trigger_detection("common_chimpanzee", Vector3(10, 0, 5)), "Trail camera logs primate sighting")
	assert_eq(cam.trail_cam_log.size(), 1, "Trail cam captured 1 log entry")
	cam.obstruct_camera_with_foliage()
	assert_false(cam.trigger_detection("sumatran_orangutan", Vector3(10, 0, 5)), "Leaf-covered trail camera blinded until cleared")

	# Radio Tripwire emits walkie-talkie chirp signal
	var trip := CounterIntelSensor.new()
	trip.sensor_type = "radio_tripwire"
	var chirp_count: Array[int] = [0]
	var cb := func(_s: String, _p: Vector3) -> void: chirp_count[0] += 1
	EventBus.radio_alarm_chirp.connect(cb)
	assert_true(trip.trigger_detection("common_chimpanzee", Vector3(0, 0, -9)), "Radio tripwire triggers on breach")
	assert_eq(chirp_count[0], 1, "Radio tripwire emitted walkie-talkie static burst")
	EventBus.radio_alarm_chirp.disconnect(cb)

	fence.free()
	cam.free()
	trip.free()


func _test_tent_reinforcement_and_supply_pod_heat(game_state: Node, blackboard: Node) -> void:
	game_state.reset_campaign()
	blackboard.initialize_island()
	var camp := ForwardCamp.new()

	# Canvas tent takes full Western Chimp spear damage until reinforced
	camp.receive_tent_damage(50.0, true)
	assert_approx(camp.tent_hp, 130.0, 0.1, "Unreinforced canvas tent takes full spear damage")

	game_state.add_credits(40) # Locked start $200 + 1 standard kill ($40) = $240 >= $220 Tier 1 Tent Reinforcement
	assert_true(camp.reinforce_tent(), "Spending $220 reinforces tent with scrap plating")
	camp.receive_tent_damage(50.0, true)
	assert_approx(camp.tent_hp, 170.0, 0.1, "Reinforced scrap plating reduces canvas spear stab by 80%")

	# Supply Pod purchase deducts credits and spikes Base Heat (+18)
	game_state.add_credits(400)
	var heat_before: float = blackboard.base_heat
	var pod_item := camp.order_supply_pod("pump_shotgun", Vector3.ZERO)
	assert_true(pod_item != null, "Supply Pod delivers ordered weapon")
	assert_true(blackboard.base_heat >= heat_before + 18.0, "Loud Supply Pod drop spikes Base Heat by >= 18")
	if pod_item != null:
		pod_item.free()
	camp.free()


func _test_canopy_graph_astar3d() -> void:
	var g := CanopyGraph.new()
	var a := g.add_canopy_point(Vector3(0, 10, 0))
	var b := g.add_canopy_point(Vector3(12, 11, 0))
	var c := g.add_canopy_point(Vector3(24, 10, 4))
	g.connect_points(a, b)
	g.connect_points(b, c)
	var path := g.get_canopy_path(Vector3(1, 0, 0), Vector3(23, 0, 4))
	assert_eq(path.size(), 3, "AStar3D CanopyGraph computes 3-node arboreal bypass path cleanly")
	g.free()
