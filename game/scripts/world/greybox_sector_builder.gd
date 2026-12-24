class_name GreyboxSectorBuilder
extends Node3D

## Modular Greybox Builder for all 5 Linear Pelagus Island Sectors.
## Includes fixes for:
## - BUG-10: Hollow, enterable 3-wall + roof Forward Camp Tent with real doorway & walls!
## - BUG-13 / A2: Near pitch-black night horror (ambient 0.08 + boosted floodlights/flashlight)!
## - BUG-15: Offset center tree (-5, 0, -22) for clear Sector 1 Siamang sightline + flush y=0 spawns!
## - BUG-18 / A8: Deep island waters + corporate containment warning + Termination Helicopter!

const SECTOR_SCENES: Dictionary = {
	1: "res://scenes/greybox/sector_1_bamboo_lowlands.tscn",
	2: "res://scenes/greybox/sector_2_marsh_ruins.tscn",
	3: "res://scenes/greybox/sector_3_jungle_caves.tscn",
	4: "res://scenes/greybox/sector_4_highland_crags.tscn",
	5: "res://scenes/greybox/sector_5_volcanic_caldera.tscn",
}

@export_range(1, 5) var sector_number: int = 1

var player: PlayerController = null
var camp: ForwardCamp = null
var canopy_graph: CanopyGraph = null
var perimeter_guard: PerimeterWaterGuard = null
var raid_director: RaidDirector = null
var hud: HUDController = null
var thermal_optics: ThermalOpticsController = null
var ending_controller: EndingController = null
var sun_light: DirectionalLight3D = null
var world_env: WorldEnvironment = null
var _day_bg_color: Color = Color(0.08, 0.12, 0.09)


func _ready() -> void:
	GameState.current_sector = sector_number
	_build_environment_and_lighting()
	_build_ground_and_biome_features()
	_build_perimeter_waters()
	_build_forward_camp()
	_build_sector_gates_and_objectives()
	_spawn_player()
	_spawn_sector_primates()
	_setup_directors_and_hud()

	var briefings: Dictionary = {
		1: "Sector 1 (Coastal Bamboo Lowlands): Watch emergent treetops. Any aggression is Stage-2 Strain-09—pull Alpha samples #01 and #02.",
		2: "Sector 2 (Strangler-Fig & Marsh Ruins): High canopy saboteurs and marsh Bonobos ahead. Keep traps watched and radio clear.",
		3: "Sector 3 (Deep Jungle & Hollow Caves): Dense brush and limestone tunnels. Chimpanzee packs stalk camp perimeters—reinforce tent canvas.",
		4: "Sector 4 (Highland Crags & Bamboo Ridge): Heavy mist and steep ledges. Securing Sample #09 will provoke total sector retaliation.",
		5: "Sector 5 (Volcanic Caldera): Sub-10m volcanic fog. Eastern Mountain Gorilla Titan + 3 Silverback escorts ahead. Use heavy AP, traps, and explosives.",
	}
	EventBus.radio_voice_line.emit("VOICE", str(briefings.get(sector_number, "Deployed to Pelagus Island.")), 7.5)


func _physics_process(_delta: float) -> void:
	# Locked A2: Near Pitch-Black Horror Night (ambient 0.08, dark night sky)!
	var is_night := GameState.is_night()
	if sun_light != null:
		sun_light.light_energy = 0.06 if is_night else 1.25
		sun_light.light_color = Color(0.28, 0.36, 0.58) if is_night else Color(1.0, 0.96, 0.88)
	if world_env != null and world_env.environment != null:
		world_env.environment.ambient_light_energy = 0.08 if is_night else 0.65
		world_env.environment.background_color = Color(0.012, 0.018, 0.022) if is_night else _day_bg_color
		world_env.environment.fog_light_color = Color(0.02, 0.03, 0.04) if is_night else _day_bg_color.lightened(0.15)


func _build_environment_and_lighting() -> void:
	world_env = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	var bg_colors: Dictionary = {
		1: Color(0.08, 0.12, 0.09),
		2: Color(0.06, 0.11, 0.10),
		3: Color(0.04, 0.06, 0.05),
		4: Color(0.11, 0.13, 0.15),
		5: Color(0.09, 0.09, 0.11),
	}
	var fog_densities: Dictionary = {
		1: 0.012,
		2: 0.018,
		3: 0.022,
		4: 0.036,
		5: 0.068,
	}
	_day_bg_color = bg_colors.get(sector_number, Color(0.08, 0.11, 0.09))
	env.background_color = _day_bg_color
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.18, 0.22, 0.19)
	env.ambient_light_energy = 0.65
	env.fog_enabled = true
	env.fog_light_color = _day_bg_color.lightened(0.15)
	env.fog_density = float(fog_densities.get(sector_number, 0.015))
	world_env.environment = env
	add_child(world_env)

	sun_light = DirectionalLight3D.new()
	sun_light.rotation_degrees = Vector3(-52.0, 32.0, 0.0)
	sun_light.shadow_enabled = true
	add_child(sun_light)


func _build_ground_and_biome_features() -> void:
	var floor_colors: Dictionary = {
		1: Color(0.16, 0.24, 0.14),
		2: Color(0.13, 0.19, 0.16),
		3: Color(0.11, 0.14, 0.10),
		4: Color(0.22, 0.23, 0.21),
		5: Color(0.14, 0.13, 0.15),
	}
	# Dry island landmass (144m x 144m -> ±72m shoreline transitioning into deep waters!)
	var ground := StaticBody3D.new()
	ground.name = "GreyboxTerrain"
	ground.add_child(_make_colored_box(Vector3(144.0, 1.0, 144.0), floor_colors.get(sector_number, Color(0.16, 0.24, 0.14)), Vector3(0, -0.5, 0)))
	ground.add_child(_make_box_collider(Vector3(144.0, 1.0, 144.0), Vector3(0, -0.5, 0)))
	add_child(ground)

	canopy_graph = CanopyGraph.new()
	canopy_graph.name = "CanopyGraph"
	add_child(canopy_graph)

	# Offset center tree (-6, 0, -22) so Sector 1 spawn -> Siamang Alpha sightline is completely clear (BUG-15)
	var pillar_positions: Array[Vector3] = [
		Vector3(-18, 0, -18), Vector3(-6, 0, -22), Vector3(18, 0, -18),
		Vector3(-24, 0, 0),   Vector3(24, 0, 0),
		Vector3(-18, 0, 18),  Vector3(0, 0, 24),   Vector3(18, 0, 18),
		Vector3(-34, 0, -32), Vector3(32, 0, -34), Vector3(8, 0, -46),
		Vector3(-36, 0, 30),  Vector3(36, 0, 30),
	]
	var trunk_col := Color(0.18, 0.17, 0.2) if sector_number == 5 else Color(0.24, 0.18, 0.12)
	var crown_col := Color(0.24, 0.23, 0.26) if sector_number == 5 else Color(0.11, 0.28, 0.13)
	var height := 6.0 if sector_number == 5 else 11.0

	for i: int in range(pillar_positions.size()):
		var pos := pillar_positions[i]
		var obj := StaticBody3D.new()
		obj.position = pos
		obj.add_child(_make_colored_box(Vector3(1.6, height, 1.6), trunk_col, Vector3(0, height * 0.5, 0)))
		obj.add_child(_make_colored_box(Vector3(4.5, 2.0, 4.5), crown_col, Vector3(0, height + 0.8, 0)))
		obj.add_child(_make_box_collider(Vector3(1.6, height, 1.6), Vector3(0, height * 0.5, 0)))
		add_child(obj)

		var marker := Marker3D.new()
		marker.name = "CanopyNode_%d" % i
		marker.position = pos + Vector3(0.0, height - 1.0, 0.0)
		canopy_graph.add_child(marker)

	canopy_graph.rebuild_from_children(30.0)


func _build_perimeter_waters() -> void:
	perimeter_guard = PerimeterWaterGuard.new()
	perimeter_guard.name = "PerimeterWaterGuard"
	add_child(perimeter_guard)


func _build_forward_camp() -> void:
	camp = ForwardCamp.new()
	camp.name = "ForwardCamp"
	camp.sector_number = sector_number
	add_child(camp)

	# Fixes BUG-10: Hollow, enterable 3-wall + roof Forward Camp Tent with South-facing doorway!
	var tent := StaticBody3D.new()
	tent.name = "TentStructure"
	var tent_col := Color(0.42, 0.44, 0.32)
	# Back wall (North, z=-1.8), Left wall (x=-2.1), Right wall (x=2.1), Roof (y=2.45)
	for wall_spec: Array in [
		[Vector3(4.4, 2.4, 0.18), Vector3(0.0, 1.2, -1.8)],
		[Vector3(0.18, 2.4, 3.6), Vector3(-2.1, 1.2, 0.0)],
		[Vector3(0.18, 2.4, 3.6), Vector3(2.1, 1.2, 0.0)],
		[Vector3(4.5, 0.16, 3.8), Vector3(0.0, 2.45, 0.0)],
	]:
		tent.add_child(_make_colored_box(wall_spec[0], tent_col, wall_spec[1]))
		tent.add_child(_make_box_collider(wall_spec[0], wall_spec[1]))
	camp.add_child(tent)

	var gen := CampGenerator.new()
	gen.name = "CampGenerator"
	gen.position = Vector3(-4.2, 0.0, 2.0)
	gen.add_child(_make_colored_box(Vector3(1.1, 0.85, 0.8), Color(0.75, 0.22, 0.16), Vector3(0, 0.425, 0)))
	gen.add_child(_make_box_collider(Vector3(1.1, 0.85, 0.8), Vector3(0, 0.425, 0)))
	camp.add_child(gen)

	var cooler := CryoCooler.new()
	cooler.name = "CryoCooler"
	cooler.position = Vector3(3.2, 0.0, 1.6)
	cooler.add_child(_make_colored_box(Vector3(1.2, 0.9, 0.75), Color(0.22, 0.65, 0.82), Vector3(0, 0.45, 0)))
	cooler.add_child(_make_box_collider(Vector3(1.2, 0.9, 0.75), Vector3(0, 0.45, 0)))
	camp.add_child(cooler)

	var flood := OmniLight3D.new()
	flood.name = "CampFloodlight"
	flood.position = Vector3(0.0, 3.8, 2.6)
	flood.omni_range = 30.0
	flood.light_energy = 5.0
	flood.light_color = Color(1.0, 0.94, 0.78)
	camp.add_child(flood)

	var defenses: Array[PerimeterDefense] = []
	for offset: Vector3 in [Vector3(0, 0, -7.5), Vector3(-8.0, 0, 0), Vector3(8.0, 0, 0)]:
		var fence := PerimeterDefense.new()
		fence.defense_type = "chain_link" if sector_number >= 3 else "bamboo_stakes"
		fence.position = offset
		var size := Vector3(12.0, 1.6, 0.35) if absf(offset.z) > 1.0 else Vector3(0.35, 1.6, 12.0)
		fence.add_child(_make_colored_box(size, Color(0.45, 0.38, 0.2), Vector3(0, 0.8, 0)))
		fence.add_child(_make_box_collider(size, Vector3(0, 0.8, 0)))
		camp.add_child(fence)
		defenses.append(fence)

	var sensors: Array[CounterIntelSensor] = []
	var tripwire := CounterIntelSensor.new()
	tripwire.name = "RadioTripwireNorth"
	tripwire.sensor_type = "radio_tripwire"
	tripwire.position = Vector3(0.0, 0.5, -9.5)
	tripwire.add_child(_make_box_collider(Vector3(14.0, 2.0, 1.5), Vector3.ZERO))
	camp.add_child(tripwire)
	sensors.append(tripwire)

	var trail_cam := CounterIntelSensor.new()
	trail_cam.name = "TrailCamEast"
	trail_cam.sensor_type = "trail_camera"
	trail_cam.position = Vector3(10.0, 1.2, 0.0)
	trail_cam.add_child(_make_box_collider(Vector3(2.0, 2.5, 12.0), Vector3.ZERO))
	camp.add_child(trail_cam)
	sensors.append(trail_cam)

	camp.register_components(gen, cooler, defenses, sensors, [flood])

	var spare_flare := WorldItem.new()
	spare_flare.item_id = "flare_gun"
	spare_flare.ammo_in_mag = 1
	spare_flare.position = Vector3(-1.8, 0.4, 3.2)
	add_child(spare_flare)


func _build_sector_gates_and_objectives() -> void:
	if sector_number < 5:
		var next_s := sector_number + 1
		var gate := _create_interactable(
			"sector_gate",
			Vector3(0.0, 0.0, -64.0),
			Vector3(5.0, 3.2, 1.2),
			Color(0.22, 0.55, 0.34),
			next_s,
			str(SECTOR_SCENES[next_s])
		)
		gate.name = "GateToSector%d" % next_s
		add_child(gate)

	if sector_number >= 2 and sector_number <= 4:
		var prev_s := sector_number - 1
		var back_gate := _create_interactable(
			"sector_gate",
			Vector3(0.0, 0.0, 56.0),
			Vector3(4.5, 2.8, 1.0),
			Color(0.65, 0.45, 0.18),
			prev_s,
			str(SECTOR_SCENES[prev_s]),
			"[E] Reopened Backtrack Trail to Sector %d" % prev_s
		)
		back_gate.name = "BacktrackToSector%d" % prev_s
		add_child(back_gate)

	if sector_number == 5:
		add_child(_create_interactable("dead_alpha_inspection", Vector3(-16.0, 0.0, -52.0), Vector3(1.8, 1.0, 1.8), Color(0.6, 0.15, 0.15)))
		add_child(_create_interactable("clean_sweep_nest", Vector3(0.0, 0.0, -62.0), Vector3(4.0, 2.2, 3.0), Color(0.75, 0.35, 0.1)))
		add_child(_create_interactable("extraction_chopper", Vector3(32.0, 0.0, -56.0), Vector3(5.5, 2.8, 5.5), Color(0.25, 0.35, 0.55)))
		add_child(_create_interactable("satellite_relay", Vector3(-34.0, 0.0, -40.0), Vector3(2.2, 5.5, 2.2), Color(0.18, 0.72, 0.65)))
		add_child(_create_interactable("lz_ambush_crates", Vector3(24.0, 0.0, -44.0), Vector3(3.0, 1.4, 2.0), Color(0.78, 0.68, 0.15)))
		add_child(_create_interactable("burning_atv", Vector3(42.0, 0.0, -32.0), Vector3(2.8, 1.6, 4.0), Color(0.85, 0.25, 0.12)))

		# Sanitation Squad only deploys AFTER Sample #10 triggers Act III Protocol Clean Sweep!
		if GameState.tier4_arsenal_unlocked:
			_spawn_sanitation_squad()
		else:
			EventBus.tier4_arsenal_dropped.connect(_on_tier4_arsenal_dropped)


func _on_tier4_arsenal_dropped() -> void:
	if sector_number == 5 and is_inside_tree():
		_spawn_sanitation_squad()


func _spawn_sanitation_squad() -> void:
	if not get_tree().get_nodes_in_group("sanitation_squad").is_empty():
		return
	for i: int in range(3):
		var merc := SanitationOperative.new()
		merc.name = "SanitationOperative_%d" % i
		merc.position = Vector3(28.0 + float(i) * 4.5, 0.0, -50.0)
		add_child(merc)
	EventBus.radio_voice_line.emit("VOICE", "Aethelgard Sanitation Squad has touched down at the East LZ to oversee Protocol Clean Sweep.", 5.5)


func _spawn_player() -> void:
	var player_scene := ResourceLoader.load("res://scenes/actors/player.tscn") as PackedScene
	if player_scene != null:
		player = player_scene.instantiate() as PlayerController
	else:
		player = PlayerController.new()
	# Spawn inside the open Tent doorway facing camp & jungle
	player.position = Vector3(0.0, 0.05, 0.2)
	add_child(player)
	player.camp_spawn_pos = Vector3(0.0, 0.05, 0.2)
	GameState.apply_player_state(player)


func _spawn_sector_primates() -> void:
	var spawns: Array[Dictionary] = []
	match sector_number:
		1:
			spawns = [
				{"species_id": "common_chimpanzee", "alpha": false, "pos": Vector3(-14.0, 0.0, -26.0)},
				{"species_id": "common_chimpanzee", "alpha": false, "pos": Vector3(14.0, 0.0, -28.0)},
				{"species_id": "siamang", "alpha": true, "pos": Vector3(0.0, 0.0, -40.0)},
				{"species_id": "white_cheeked_gibbon", "alpha": true, "pos": Vector3(28.0, 0.0, -22.0)},
			]
		2:
			spawns = [
				{"species_id": "bornean_orangutan", "alpha": true, "pos": Vector3(-22.0, 0.0, -32.0)},
				{"species_id": "sumatran_orangutan", "alpha": true, "pos": Vector3(22.0, 0.0, -34.0)},
				{"species_id": "bonobo", "alpha": true, "pos": Vector3(0.0, 0.0, -46.0)},
				{"species_id": "bonobo", "alpha": false, "pos": Vector3(-8.0, 0.0, -42.0)},
				{"species_id": "bonobo", "alpha": false, "pos": Vector3(8.0, 0.0, -42.0)},
			]
		3:
			spawns = [
				{"species_id": "common_chimpanzee", "alpha": true, "pos": Vector3(-18.0, 0.0, -34.0)},
				{"species_id": "common_chimpanzee", "alpha": false, "pos": Vector3(-10.0, 0.0, -28.0)},
				{"species_id": "western_chimpanzee", "alpha": true, "pos": Vector3(18.0, 0.0, -42.0)},
				{"species_id": "western_chimpanzee", "alpha": false, "pos": Vector3(12.0, 0.0, -36.0)},
			]
		4:
			spawns = [
				{"species_id": "tapanuli_orangutan", "alpha": true, "pos": Vector3(-24.0, 0.0, -30.0)},
				{"species_id": "western_lowland_gorilla", "alpha": true, "pos": Vector3(0.0, 0.0, -44.0)},
				{"species_id": "common_chimpanzee", "alpha": false, "pos": Vector3(20.0, 0.0, -26.0)},
			]
			var m_idx: int = 0
			for displaced_id: String in GameState.displaced_sector4_species:
				spawns.append({
					"species_id": displaced_id,
					"alpha": true,
					"pos": Vector3(-30.0 + float(m_idx) * 14.0, 0.0, -18.0),
				})
				m_idx += 1
		5:
			# Locked A2: 1 Apex Eastern Mountain Gorilla Titan + 3 Silverback Escorts
			spawns = [
				{"species_id": "eastern_mountain_gorilla", "alpha": true, "pos": Vector3(0.0, 0.0, -42.0)},
				{"species_id": "eastern_mountain_gorilla", "alpha": false, "pos": Vector3(-12.0, 0.0, -36.0)},
				{"species_id": "eastern_mountain_gorilla", "alpha": false, "pos": Vector3(12.0, 0.0, -36.0)},
				{"species_id": "eastern_mountain_gorilla", "alpha": false, "pos": Vector3(0.0, 0.0, -30.0)},
			]

	for entry: Dictionary in spawns:
		var sp_id: String = str(entry["species_id"])
		var spawn_alpha: bool = bool(entry["alpha"])
		# Prevent infinite Alpha credit farming when backtracking to previously cleared sectors!
		if spawn_alpha and GameState.has_secured_species_sample(sp_id):
			continue
		_spawn_primate(sp_id, spawn_alpha, entry["pos"])

	var extra_count := SessionAuthority.get_scaled_troop_count(spawns.size()) - spawns.size()
	for e: int in range(maxi(0, extra_count)):
		var template: Dictionary = spawns[e % spawns.size()]
		_spawn_primate(str(template["species_id"]), false, template["pos"] + Vector3(5.0 * float(e + 1), 0.0, -4.0))


func _spawn_primate(sp_id: String, alpha: bool, pos: Vector3) -> PrimateAgent:
	var ape := PrimateAgent.new()
	ape.species_id = sp_id
	ape.is_alpha = alpha
	ape.position = pos
	ape.nest_position = pos
	ape.canopy_graph_ref = canopy_graph
	ape.camp_ref = camp
	add_child(ape)
	return ape


func _setup_directors_and_hud() -> void:
	thermal_optics = ThermalOpticsController.new()
	thermal_optics.name = "ThermalOpticsController"
	add_child(thermal_optics)
	if player != null:
		player.thermal_optics_ref = thermal_optics
		if player.thermal_active and GameState.tier4_arsenal_unlocked:
			thermal_optics.set_thermal_enabled(true, get_tree())

	raid_director = RaidDirector.new()
	raid_director.name = "RaidDirector"
	raid_director.camp_ref = camp
	raid_director.canopy_graph_ref = canopy_graph
	add_child(raid_director)

	hud = HUDController.new()
	hud.name = "HUDController"
	hud.player_ref = player
	hud.camp_ref = camp
	add_child(hud)

	ending_controller = EndingController.new()
	ending_controller.name = "EndingController"
	add_child(ending_controller)


func _create_interactable(
	i_type: String,
	pos: Vector3,
	sz: Vector3,
	col: Color,
	t_sector: int = 2,
	t_scene: String = "",
	lbl: String = ""
) -> SectorInteractable:
	var obj := SectorInteractable.new()
	obj.interactable_type = i_type
	obj.target_sector = t_sector
	obj.target_scene_path = t_scene
	obj.label_override = lbl
	obj.position = pos
	obj.add_child(_make_colored_box(sz, col, Vector3(0, sz.y * 0.5, 0)))
	obj.add_child(_make_box_collider(sz, Vector3(0, sz.y * 0.5, 0)))
	return obj


func _make_colored_box(sz: Vector3, col: Color, offset: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = sz
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	b.material = m
	mi.mesh = b
	mi.position = offset
	return mi


func _make_box_collider(sz: Vector3, offset: Vector3) -> CollisionShape3D:
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = sz
	c.shape = s
	c.position = offset
	return c
