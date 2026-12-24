class_name PelagusIslandBuilder
extends Node3D

## Seamless ~1.2 km x 1.2 km Open-World Pelagus Sanctuary Island Builder (Locked Option B).
## - Single continuous rising landmass (Coast South -> Marshes West -> Deep Jungle Caves East
##   -> Highland Crags & Rope Bridge Mid-North -> Volcanic Caldera Peak & Heartland Caves North).
## - Zero loading screens, zero corridor doors — fully open from Day 1 with natural hazard escalation.
## - Pack-up & relocate ONE active Forward Camp across 5 guaranteed-flat biome Clearing Nodes.
## - 4-draw-call MultiMeshInstance3D dense jungle (~1,050 trunks/crowns/boulders) + 40 hero climbable canopy trees.
## - Distance-based AI hibernation (>195m) keeps 100+ FPS across the entire 1.2 km open world!

const ISLAND_HALF_SIZE: float = 600.0
const TERRAIN_CELLS: int = 120 # 10m resolution -> 28,800 triangles
const MARSH_WATER_Y: float = 2.75
const AI_ACTIVE_RADIUS_M: float = 195.0

const CLEARING_SPECS: Array[Dictionary] = [
	{"sector": 1, "name": "Coastal Bamboo Beachhead", "pos": Vector3(0.0, 3.5, 395.0)},
	{"sector": 2, "name": "Strangler-Fig Marsh Outpost", "pos": Vector3(-150.0, 5.0, 135.0)},
	{"sector": 3, "name": "Deep Jungle Banyan Clearing", "pos": Vector3(145.0, 14.5, -5.0)},
	{"sector": 4, "name": "Highland Ridge Overlook", "pos": Vector3(-65.0, 34.0, -210.0)},
	{"sector": 5, "name": "Volcanic Caldera Rim", "pos": Vector3(0.0, 50.0, -345.0)},
]

const LANDMARK_PADS: Array[Dictionary] = [
	{"pos": Vector3(210.0, 16.0, -55.0), "r_flat": 18.0, "r_blend": 16.0}, # Limestone Cave
	{"pos": Vector3(0.0, 50.0, -475.0), "r_flat": 20.0, "r_blend": 16.0},  # Heartland Sanctuary Cave
	{"pos": Vector3(105.0, 52.0, -405.0), "r_flat": 16.0, "r_blend": 14.0}, # East Caldera LZ
	{"pos": Vector3(-105.0, 58.0, -405.0), "r_flat": 11.0, "r_blend": 12.0}, # Satellite Relay Ridge
	{"pos": Vector3(42.0, 4.8, 330.0), "r_flat": 9.0, "r_blend": 10.0}, # Survey Shack
	{"pos": Vector3(-240.0, 4.2, 55.0), "r_flat": 9.0, "r_blend": 10.0}, # Marsh Radio Tower island
]

var player: PlayerController = null
var camp: ForwardCamp = null
var canopy_graph: CanopyGraph = null
var perimeter_guard: PerimeterWaterGuard = null
var raid_director: RaidDirector = null
var hud: HUDController = null
var thermal_optics: ThermalOpticsController = null
var ending_controller: EndingController = null
var sun_light: DirectionalLight3D = null
var moon_mesh: MeshInstance3D = null
var _moon_mat: StandardMaterial3D = null
var _moon_halo_mat: StandardMaterial3D = null
var world_env: WorldEnvironment = null
var sky_material: ProceduralSkyMaterial = null
var weather_controller: WeatherController = null
var foliage_streamer: JungleFoliageStreamer = null
var spectator_inspector: SpectatorInspector = null
var rope_bridge: RopeBridgeController = null
var wildlife_director: DynamicWildlifeDirector = null

var clearing_nodes: Array[CampClearingNode] = []
var active_clearing_sector: int = 1
var _discovered_regions: Dictionary = {1: true}
var _hibernation_timer: float = 0.0
var _obs_stream_timer: float = 0.0
var _obstacle_chunks: Dictionary = {} ## Vector2i -> Array[Dictionary] {pos:Vector3, radius:float, height:float, is_box:bool}
var _loaded_obstacle_bodies: Dictionary = {} ## Vector2i -> Node3D
var _last_obs_chunk := Vector2i(99999, 99999)
var _current_fog_density: float = 0.0028
var _current_bg_color: Color = Color(0.14, 0.24, 0.22)
var _marsh_area: Area3D = null
var _shared_mats: Dictionary = {}


func _get_shared_mat(col: Color, rough: float = 0.88) -> StandardMaterial3D:
	var key := "%s_%.2f" % [col.to_html(), rough]
	if _shared_mats.has(key):
		return _shared_mats[key] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	_shared_mats[key] = m
	return m


## Deterministic smooth heightmap for the entire 1.2 km x 1.2 km Pelagus Sanctuary Island.
static func sample_height(x: float, z: float) -> float:
	# 1) Coast-to-peak rising spine (South +480 -> North -440)
	var north_t: float = clampf((465.0 - z) / 880.0, 0.0, 1.0)
	var h: float = 2.6 + pow(north_t, 1.42) * 45.0

	# 2) Organic rolling jungle hills
	h += sin(x * 0.014 + 0.4) * cos(z * 0.013 - 0.2) * 3.8
	h += sin(x * 0.031 - z * 0.027) * 1.5
	h += cos(x * 0.007 + z * 0.009) * 2.4

	# 3) Sector 2 Sunken Flooded Marshland Basin around (-225, +75) + Deep Swim Channel (-202, +68)
	var marsh_dist: float = Vector2(x + 225.0, z - 75.0).length()
	if marsh_dist < 145.0:
		var mt: float = smoothstep(145.0, 52.0, marsh_dist)
		var marsh_floor: float = 1.95 + sin(x * 0.06) * cos(z * 0.06) * 0.35
		# Carve a natural >1.55m deep marsh channel at (-202, +68) so players can swim while Chimps stop on bank (Q5.3/Q5.4)!
		var chan_d: float = Vector2(x + 202.0, z - 68.0).length()
		if chan_d < 20.0:
			marsh_floor = lerpf(marsh_floor, 1.05, 1.0 - smoothstep(8.0, 20.0, chan_d))
		h = lerpf(h, marsh_floor, mt)

	# 4) Sector 4 Carved Highland Ravine along z = -264 (extended x in [-210, +135], steep gorge walls, Rope Bridge at x = -30!)
	if x > -210.0 and x < 135.0 and absf(z + 264.0) < 28.0:
		var rx: float = smoothstep(-210.0, -170.0, x) * smoothstep(135.0, 95.0, x)
		var rz: float = 1.0 - smoothstep(6.0, 27.0, absf(z + 264.0))
		h -= rx * rz * 21.0

	# 5) Sector 5 Volcanic Caldera Ring centered at (0, -430) — towers up to y ~ 72m!
	var cal_v := Vector2(x, z + 430.0)
	var cal_r: float = cal_v.length()
	if cal_r < 175.0:
		# Volcano rim peaks around r = 95m, dips into obsidian inner basin (r < 68m)
		var rim_bell: float = exp(-pow((cal_r - 96.0) / 36.0, 2.0))
		# Leave a natural walkable Southern Caldera Pass around (x ~ 0, z ~ -345)
		var south_pass: float = exp(-pow(x / 34.0, 2.0)) * smoothstep(-415.0, -355.0, z)
		h += rim_bell * 23.0 * (1.0 - south_pass * 0.78)
		if cal_r < 72.0:
			var basin_t: float = smoothstep(72.0, 40.0, cal_r)
			h = lerpf(h, 49.5 + sin(x * 0.05) * cos(z * 0.05) * 1.1, basin_t)

	# 6) Radial Island Shoreline Dropoff into Deep Containment Ocean
	var r: float = Vector2(x, z).length()
	if r > 455.0:
		var coast_t: float = smoothstep(455.0, 545.0, r)
		h = lerpf(h, -3.6, coast_t)

	# 7) Guaranteed-Flat Camp Clearing Disks (exact 0-degree slope so Tent/Fences sit 100% flush!)
	for spec: Dictionary in CLEARING_SPECS:
		var cp: Vector3 = spec["pos"]
		var d: float = Vector2(x - cp.x, z - cp.z).length()
		if d < 36.0:
			var flat_t: float = 1.0 - smoothstep(17.0, 36.0, d)
			h = lerpf(h, cp.y, flat_t)

	# 8) Guaranteed-Flat Landmark Pads (Caves, LZ, Relay, Shack, Tower)
	for pad: Dictionary in LANDMARK_PADS:
		var pp: Vector3 = pad["pos"]
		var rf: float = float(pad["r_flat"])
		var rb: float = float(pad["r_blend"])
		var d: float = Vector2(x - pp.x, z - pp.z).length()
		if d < rf + rb:
			var pt: float = 1.0 - smoothstep(rf, rf + rb, d)
			h = lerpf(h, pp.y, pt)

	return h


## Returns which biome region (1..5) owns world coordinate (x, z).
static func get_biome_at_position(pos: Vector3) -> int:
	if pos.z <= -310.0:
		return 5 # Volcanic Caldera & Heartland Caves
	if pos.z <= -135.0:
		return 4 # Highland Crags & Rope Bridge
	if pos.x <= -55.0 and pos.z <= 220.0:
		return 2 # Strangler-Fig Marshland Ruins
	if pos.z <= 170.0:
		return 3 # Deep Jungle & Limestone Caves
	return 1 # Coastal Bamboo Lowlands


## Returns true if `(x, z)` sits inside a `~35m` cross-biome border overlap band (Locked Q1.4).
static func get_neighbor_border_biome(pos: Vector3) -> int:
	var primary := get_biome_at_position(pos)
	for offset: Vector3 in [Vector3(32, 0, 0), Vector3(-32, 0, 0), Vector3(0, 0, 32), Vector3(0, 0, -32)]:
		var nb := get_biome_at_position(pos + offset)
		if nb != primary:
			return nb
	return primary


## Returns exact water surface elevation at `(x, z)`, or `-999.0` if dry land (Fixes B1, Q5.3 & Q5.4).
static func get_water_surface_y_at(x: float, z: float) -> float:
	# Sector 2 Flooded Marshland Basin (`210m x 210m` around `(-225, +75)`)
	if absf(x + 225.0) <= 105.0 and absf(z - 75.0) <= 105.0:
		var gh := sample_height(x, z)
		if gh < MARSH_WATER_Y:
			return MARSH_WATER_Y
	# Outer Island Shoreline & Containment Ocean (`water_surface_y = 0.0`)
	if Vector2(x, z).length() > 455.0:
		var gh2 := sample_height(x, z)
		if gh2 < 0.05:
			return 0.0
	return -999.0


## Returns real water submersion depth (`water_surface_y - ground_y`, `>= 0.0`) at `(x, z)`.
static func get_water_depth_at(x: float, z: float) -> float:
	var wy := get_water_surface_y_at(x, z)
	if wy <= -900.0:
		return 0.0
	var gy := maxf(-1.15, sample_height(x, z))
	return maxf(0.0, wy - gy)


func _ready() -> void:
	active_clearing_sector = clampi(GameState.active_camp_clearing, 1, 5)
	GameState.current_sector = active_clearing_sector
	_build_environment_and_lighting()
	_build_seamless_terrain()
	_build_perimeter_waters()
	_build_dense_jungle_multimeshes_and_canopy()
	_build_biome_landmarks()
	_build_clearing_nodes_and_forward_camp()
	_spawn_player()
	_step_obstacle_collider_streaming(0.35)
	_spawn_all_island_primates()
	_setup_directors_and_hud()

	# Act III Sanitation Squad deploys ONLY after Sample #10 triggers Protocol Clean Sweep
	if GameState.tier4_arsenal_unlocked:
		_spawn_sanitation_squad()
	else:
		EventBus.tier4_arsenal_dropped.connect(_on_tier4_arsenal_dropped)

	if GameState.get_total_secured_sample_count() == 0 and GameState.active_camp_clearing == 1 and GameState.read_field_logs.is_empty():
		EventBus.radio_voice_line.emit(
			"VOICE",
			"Welcome to Pelagus Sanctuary Island. Coastal Beachhead established—the entire island stretches north to the Caldera Peak. Track Alpha signatures and relocate your Forward Camp as you push inland.",
			8.0
		)


func _physics_process(delta: float) -> void:
	_update_biome_atmosphere_and_region(delta)
	_step_obstacle_collider_streaming(delta)
	_hibernation_timer += delta
	if _hibernation_timer >= 0.45:
		_hibernation_timer = 0.0
		_update_primate_distance_streaming()


func _update_biome_atmosphere_and_region(delta: float) -> void:
	var day_f: float = GameState.get_daylight_factor()
	var twi_f: float = GameState.get_twilight_factor()
	var dark_f: float = GameState.get_darkness_factor()
	var moon_id: String = GameState.get_moon_phase_id()
	var moon_mult: float = GameState.get_moon_light_energy_multiplier()
	if player != null:
		var region: int = get_biome_at_position(player.global_position)
		if region != GameState.current_sector:
			GameState.current_sector = region
			# O12: Do NOT auto-advance Act II just from walking over a biome boundary with 0 samples!
			if region == 5 and GameState.current_act < 3 and GameState.tier4_arsenal_unlocked:
				GameState.current_act = 3
			# Q7b-II: Flip HUD to ERADICATION % when player physically enters Heartland Sanctuary Cave post Tier-4 unlock.
			if GameState.tier4_arsenal_unlocked and not GameState.eradication_hud_revealed and player.global_position.distance_to(Vector3(0.0, 50.0, -475.0)) <= 24.0:
				GameState.reveal_eradication_hud()
			EventBus.sector_changed.emit(region)
			if not _discovered_regions.has(region):
				_discovered_regions[region] = true
				var notes: Dictionary = {
					2: "Entering Strangler-Fig Marshland Ruins — murky waist-deep water slows movement; watch the ruined radio tower and high canopy.",
					3: "Entering Deep Jungle & Hollow Limestone Caves — dense canopy blocks sunlight. Check flashlight battery before entering the caves.",
					4: "Entering Highland Crags & Bamboo Ridge — steep ravines and suspended rope bridge ahead. Heavy mist limits sightlines.",
					5: "Entering Volcanic Caldera Basin — sub-10m freezing sulfur fog. Eastern Mountain Gorilla territory and Heartland Sanctuary Caves ahead.",
				}
				if notes.has(region):
					EventBus.radio_voice_line.emit("VOICE", str(notes[region]), 6.5)

		if GameState.tier4_arsenal_unlocked and not GameState.eradication_hud_revealed and player.global_position.distance_to(Vector3(0.0, 50.0, -475.0)) <= 24.0:
			GameState.reveal_eradication_hud()

		# Waist-deep marsh water slow detection
		var p := player.global_position
		var in_marsh_basin: bool = Vector2(p.x + 225.0, p.z - 75.0).length() < 120.0 and p.y < MARSH_WATER_Y + 0.12
		player.in_marsh_water = in_marsh_basin

		# Smooth fog & sky color blending by biome (Q14-C clear close/mid-range contrast!)
		var fog_targets: Dictionary = {1: 0.0020, 2: 0.0072, 3: 0.0110, 4: 0.0175, 5: 0.048}
		var sky_targets: Dictionary = {
			1: Color(0.18, 0.30, 0.27),
			2: Color(0.11, 0.19, 0.17),
			3: Color(0.08, 0.12, 0.09),
			4: Color(0.16, 0.19, 0.22),
			5: Color(0.13, 0.13, 0.15),
		}
		var target_fog: float = float(fog_targets.get(region, 0.005))
		var target_sky: Color = sky_targets.get(region, Color(0.12, 0.2, 0.18))
		_current_fog_density = lerpf(_current_fog_density, target_fog, clampf(delta * 1.4, 0.0, 1.0))
		_current_bg_color = _current_bg_color.lerp(target_sky, clampf(delta * 1.4, 0.0, 1.0))

	var is_blood_moon := (moon_id == GameState.MOON_PHASE_BLOOD)
	var night_light_col := Color(0.68, 0.24, 0.20) if is_blood_moon else Color(0.32, 0.44, 0.72)
	var sun_warm := Color(1.0, 0.96, 0.88).lerp(Color(1.0, 0.60, 0.30), twi_f)

	if sun_light != null:
		var flash_boost: float = weather_controller.lightning_flash_energy if weather_controller != null else 0.0
		var rain_dim: float = (1.0 - weather_controller.rain_intensity * 0.42) if weather_controller != null else 1.0
		var day_energy: float = 1.48 * rain_dim * lerpf(1.0, 0.76, twi_f)
		var night_energy: float = clampf(0.18 * moon_mult, 0.04, 0.36)
		sun_light.light_energy = lerpf(night_energy, day_energy, day_f) + flash_boost
		sun_light.light_color = night_light_col.lerp(sun_warm, day_f)
		var norm_t: float = GameState.get_normalized_time_of_day()
		var sun_pitch: float = lerpf(-12.0, -74.0, sin(clampf(norm_t / 0.75, 0.0, 1.0) * PI)) if day_f > 0.05 else -42.0
		sun_light.rotation_degrees = Vector3(sun_pitch, 28.0, 0.0)

	if moon_mesh != null and _moon_mat != null:
		moon_mesh.visible = (day_f < 0.72)
		if moon_mesh.visible:
			var m_scale := 1.45 if moon_id == GameState.MOON_PHASE_FULL else (0.55 if moon_id == GameState.MOON_PHASE_NEW else 1.0)
			moon_mesh.scale = Vector3.ONE * m_scale
			var m_col := Color(0.88, 0.24, 0.18) if is_blood_moon else (Color(0.22, 0.24, 0.30) if moon_id == GameState.MOON_PHASE_NEW else Color(0.92, 0.96, 1.0))
			_moon_mat.albedo_color = m_col
			_moon_mat.emission = m_col
			_moon_mat.emission_energy_multiplier = (2.2 if moon_id == GameState.MOON_PHASE_FULL else 1.15) * (1.0 - day_f * 0.7)
			if _moon_halo_mat != null:
				var halo_alpha: float = (0.55 if moon_id == GameState.MOON_PHASE_FULL else (0.14 if moon_id == GameState.MOON_PHASE_NEW else 0.36)) * (1.0 - day_f * 0.8)
				_moon_halo_mat.albedo_color = Color(m_col.r, m_col.g, m_col.b, clampf(halo_alpha, 0.0, 0.65))

	if sky_material != null:
		var storm_t: float = weather_controller.rain_intensity if weather_controller != null else 0.0
		var day_top := Color(0.14, 0.36, 0.62).lerp(Color(0.16, 0.19, 0.22), storm_t)
		var day_hor := _current_bg_color.lightened(0.32).lerp(Color(0.22, 0.25, 0.27), storm_t)
		var night_top := Color(0.06, 0.015, 0.02) if is_blood_moon else Color(0.016, 0.026, 0.052)
		var night_hor := Color(0.12, 0.03, 0.03) if is_blood_moon else Color(0.032, 0.050, 0.080)
		var dusk_hor := Color(0.76, 0.42, 0.24)
		sky_material.sky_top_color = night_top.lerp(day_top, day_f).lerp(Color(0.32, 0.22, 0.34), twi_f * 0.45)
		sky_material.sky_horizon_color = night_hor.lerp(day_hor, day_f).lerp(dusk_hor, twi_f * 0.68)
		sky_material.ground_horizon_color = Color(0.012, 0.018, 0.024).lerp(_current_bg_color, day_f)
		sky_material.energy_multiplier = lerpf(0.22 * clampf(moon_mult, 0.4, 1.6), lerpf(1.0, 0.55, storm_t), day_f)

	if world_env != null and world_env.environment != null:
		var fog_off: bool = spectator_inspector != null and spectator_inspector.fog_suppressed
		var rain_fog: float = weather_controller.get_visibility_fog_bonus() if weather_controller != null else 0.0
		var night_amb: float = clampf(0.11 * moon_mult, 0.04, 0.22)
		world_env.environment.ambient_light_energy = lerpf(night_amb, 0.66, day_f)
		world_env.environment.fog_enabled = not fog_off
		world_env.environment.volumetric_fog_enabled = (not fog_off) and not DisplayServer.get_name().to_lower().contains("headless")
		var night_fog_col := Color(0.09, 0.03, 0.03) if is_blood_moon else Color(0.025, 0.035, 0.05)
		var day_fog_col := _current_bg_color.lightened(0.24).lerp(Color(0.62, 0.42, 0.26), twi_f * 0.40)
		world_env.environment.fog_light_color = night_fog_col.lerp(day_fog_col, day_f)
		world_env.environment.fog_density = 0.0 if fog_off else lerpf(_current_fog_density, _current_fog_density * 1.15, dark_f) + rain_fog
		world_env.environment.volumetric_fog_density = 0.0 if fog_off else clampf((_current_fog_density + rain_fog) * 1.20, 0.003, 0.048)


func _update_primate_distance_streaming() -> void:
	if player == null:
		return
	var p_pos: Vector3 = player.global_position
	var c_pos: Vector3 = camp.global_position if camp != null else p_pos
	for n: Node in get_tree().get_nodes_in_group("primates"):
		if n is PrimateAgent:
			var ape: PrimateAgent = n
			if ape.state == PrimateAgent.AIState.DEAD:
				continue
			var keep_active: bool = (
				GameState.sample_9_siege_active
				or ape.is_raid_captain
				or ape.state == PrimateAgent.AIState.SILENT_RAID_CAMP
				or ape.state == PrimateAgent.AIState.FLEE_AND_REPORT_WITNESS
				or ape.ambush_merc_target != null
				or ape.global_position.distance_to(p_pos) <= AI_ACTIVE_RADIUS_M
				or ape.global_position.distance_to(c_pos) <= 95.0
			)
			ape.set_physics_process(keep_active)


func _build_environment_and_lighting() -> void:
	world_env = WorldEnvironment.new()
	var env := Environment.new()

	# Godot 4.7 Forward+ Sky, ACES Filmic Tonemapping, SSAO Contact Shadows & Volumetric Sun Shafts (Fixes C1!)
	sky_material = ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.14, 0.36, 0.62)
	sky_material.sky_horizon_color = Color(0.46, 0.58, 0.54)
	sky_material.ground_bottom_color = Color(0.06, 0.09, 0.06)
	sky_material.ground_horizon_color = Color(0.22, 0.30, 0.24)
	sky_material.sun_angle_max = 22.0
	sky_material.sun_curve = 0.09
	var sky := Sky.new()
	sky.sky_material = sky_material

	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.55
	env.ambient_light_color = Color(0.20, 0.27, 0.22)
	env.ambient_light_energy = 0.62
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 6.0

	var is_headless := DisplayServer.get_name().to_lower().contains("headless")
	env.ssao_enabled = not is_headless
	env.ssao_radius = 1.35
	env.ssao_intensity = 1.85
	env.glow_enabled = not is_headless
	env.glow_intensity = 0.42
	env.glow_bloom = 0.06

	env.fog_enabled = true
	env.fog_light_color = _current_bg_color.lightened(0.22)
	env.fog_density = _current_fog_density
	env.fog_aerial_perspective = 0.45
	env.volumetric_fog_enabled = not is_headless
	env.volumetric_fog_density = 0.0085
	env.volumetric_fog_anisotropy = 0.58
	env.volumetric_fog_length = 130.0
	world_env.environment = env
	add_child(world_env)

	sun_light = DirectionalLight3D.new()
	sun_light.rotation_degrees = Vector3(-48.0, 28.0, 0.0)
	sun_light.shadow_enabled = true
	sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun_light.directional_shadow_max_distance = 78.0
	add_child(sun_light)

	# 6-I Visible Lunar Sphere in Night Sky reflecting Waxing / Full / Waning / New / Blood Moon Phases (RV-19: fog-free + craters + halo)
	moon_mesh = MeshInstance3D.new()
	moon_mesh.name = "IslandMoonMesh"
	var msp := SphereMesh.new()
	msp.radius = 28.0
	msp.height = 56.0
	var lunar_tex := _make_lunar_crater_texture()
	_moon_mat = StandardMaterial3D.new()
	_moon_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_moon_mat.disable_fog = true
	_moon_mat.albedo_color = Color(0.88, 0.93, 1.0)
	_moon_mat.albedo_texture = lunar_tex
	_moon_mat.emission_enabled = true
	_moon_mat.emission = Color(0.88, 0.93, 1.0)
	_moon_mat.emission_texture = lunar_tex
	_moon_mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	msp.material = _moon_mat
	moon_mesh.mesh = msp
	moon_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	moon_mesh.position = Vector3(-220.0, 620.0, -520.0)
	moon_mesh.visible = false
	add_child(moon_mesh)

	var halo_mi := MeshInstance3D.new()
	halo_mi.name = "IslandMoonHalo"
	var halo_quad := QuadMesh.new()
	halo_quad.size = Vector2(142.0, 142.0)
	_moon_halo_mat = StandardMaterial3D.new()
	_moon_halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_moon_halo_mat.disable_fog = true
	_moon_halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_moon_halo_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_moon_halo_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_moon_halo_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_moon_halo_mat.albedo_color = Color(0.88, 0.93, 1.0, 0.42)
	_moon_halo_mat.albedo_texture = _make_moon_halo_texture()
	halo_quad.material = _moon_halo_mat
	halo_mi.mesh = halo_quad
	halo_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	moon_mesh.add_child(halo_mi)

	weather_controller = WeatherController.new()
	add_child(weather_controller)


func _build_seamless_terrain() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var step: float = (ISLAND_HALF_SIZE * 2.0) / float(TERRAIN_CELLS)
	var verts_per_row: int = TERRAIN_CELLS + 1

	var grid_pos: Array[Vector3] = []
	var grid_col: Array[Color] = []
	grid_pos.resize(verts_per_row * verts_per_row)
	grid_col.resize(verts_per_row * verts_per_row)

	for iz: int in range(verts_per_row):
		var z: float = -ISLAND_HALF_SIZE + float(iz) * step
		for ix: int in range(verts_per_row):
			var x: float = -ISLAND_HALF_SIZE + float(ix) * step
			var y: float = sample_height(x, z)
			var idx: int = iz * verts_per_row + ix
			grid_pos[idx] = Vector3(x, y, z)
			grid_col[idx] = _sample_terrain_color(x, y, z)

	for iz: int in range(TERRAIN_CELLS):
		for ix: int in range(TERRAIN_CELLS):
			var i00: int = iz * verts_per_row + ix
			var i10: int = i00 + 1
			var i01: int = i00 + verts_per_row
			var i11: int = i01 + 1

			# Triangle 1 (CW upward normal in Godot)
			st.set_color(grid_col[i00])
			st.add_vertex(grid_pos[i00])
			st.set_color(grid_col[i10])
			st.add_vertex(grid_pos[i10])
			st.set_color(grid_col[i11])
			st.add_vertex(grid_pos[i11])

			# Triangle 2
			st.set_color(grid_col[i00])
			st.add_vertex(grid_pos[i00])
			st.set_color(grid_col[i11])
			st.add_vertex(grid_pos[i11])
			st.set_color(grid_col[i01])
			st.add_vertex(grid_pos[i01])

	st.generate_normals()
	var terrain_mesh: ArrayMesh = st.commit()

	if DisplayServer.get_name().to_lower().contains("headless"):
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.roughness = 0.92
		terrain_mesh.surface_set_material(0, mat)
	else:
		terrain_mesh.surface_set_material(0, _make_terrain_microlayer_material())

	var terrain_body := StaticBody3D.new()
	terrain_body.name = "PelagusTerrain"
	var mesh_inst := MeshInstance3D.new()
	mesh_inst.name = "PelagusTerrainMesh"
	mesh_inst.mesh = terrain_mesh
	terrain_body.add_child(mesh_inst)

	var coll := CollisionShape3D.new()
	var trimesh := terrain_mesh.create_trimesh_shape()
	trimesh.backface_collision = true
	coll.shape = trimesh
	terrain_body.add_child(coll)
	add_child(terrain_body)


func _sample_terrain_color(x: float, y: float, z: float) -> Color:
	if y < 0.8:
		return Color(0.58, 0.52, 0.36) # Wet beach sand / seabed
	if y < 2.2 and Vector2(x, z).length() > 420.0:
		return Color(0.68, 0.62, 0.44) # Coastal beach sand
	var biome := get_biome_at_position(Vector3(x, y, z))
	match biome:
		1:
			return Color(0.18, 0.30, 0.14) # Bamboo coastal green
		2:
			return Color(0.12, 0.19, 0.14) if y > MARSH_WATER_Y else Color(0.10, 0.13, 0.09) # Murky marsh mud
		3:
			return Color(0.10, 0.18, 0.09) # Shadowed deep jungle moss
		4:
			return Color(0.26, 0.25, 0.21) if y > 36.0 else Color(0.18, 0.23, 0.16) # Highland crag rock/brush
		5:
			return Color(0.13, 0.12, 0.14) if y > 54.0 else Color(0.16, 0.15, 0.17) # Volcanic basalt & obsidian
	return Color(0.18, 0.28, 0.15)


func _build_perimeter_waters() -> void:
	perimeter_guard = PerimeterWaterGuard.new()
	perimeter_guard.name = "PerimeterWaterGuard"
	perimeter_guard.use_radial_boundary = true
	perimeter_guard.land_extent = 515.0
	perimeter_guard.hard_desertion_extent = 565.0
	perimeter_guard.water_outer_extent = 1100.0
	perimeter_guard.water_surface_y = 0.0
	add_child(perimeter_guard)


func _build_dense_jungle_multimeshes_and_canopy() -> void:
	canopy_graph = CanopyGraph.new()
	canopy_graph.name = "CanopyGraph"
	add_child(canopy_graph)

	# 1) 40 Hero Climbable Canopy Trees (8 per biome) with solid colliders & CanopyGraph nodes!
	var hero_coords: Array[Vector2] = [
		# Sector 1 Coastal Bamboo (offset away from Beachhead sightline!)
		Vector2(-24, 365), Vector2(26, 362), Vector2(-42, 330), Vector2(18, 325),
		Vector2(-18, 290), Vector2(46, 285), Vector2(-62, 360), Vector2(68, 355),
		# Sector 2 Strangler-Fig Marsh
		Vector2(-175, 105), Vector2(-215, 130), Vector2(-265, 95), Vector2(-190, 55),
		Vector2(-235, 15), Vector2(-145, 75), Vector2(-285, 45), Vector2(-125, 155),
		Vector2(-181.5, 88.8),
		# Sector 3 Deep Jungle Banyans
		Vector2(115, 25), Vector2(175, 25), Vector2(125, -35), Vector2(185, -35),
		Vector2(85, -5), Vector2(160, -75), Vector2(95, -80), Vector2(220, 15),
		# Sector 4 Highland Crags
		Vector2(-95, -180), Vector2(-35, -185), Vector2(-120, -225), Vector2(-10, -225),
		Vector2(-85, -300), Vector2(15, -295), Vector2(55, -210), Vector2(-145, -195),
		# Sector 5 Caldera Basalt Spires
		Vector2(-28, -375), Vector2(28, -375), Vector2(-48, -415), Vector2(48, -415),
		Vector2(-24, -445), Vector2(24, -445), Vector2(-65, -385), Vector2(65, -385),
	]

	var canopy_idx_counter: int = 0
	var grove_rng := RandomNumberGenerator.new()
	grove_rng.seed = 20261201
	for i: int in range(hero_coords.size()):
		var base_pt := hero_coords[i]
		var is_caldera: bool = base_pt.y <= -320.0
		var sub_count: int = 1 if is_caldera else 4
		for sub: int in range(sub_count):
			var offset := Vector2.ZERO if sub == 0 else Vector2(cos(float(sub) * 2.1 + float(i)) * grove_rng.randf_range(10.5, 15.2), sin(float(sub) * 2.1 + float(i)) * grove_rng.randf_range(10.5, 15.2))
			var pt := base_pt + offset
			if sub > 0 and _is_near_clearing_or_landmark(pt.x, pt.y):
				continue
			var y: float = sample_height(pt.x, pt.y)
			var height: float = 6.8 if is_caldera else grove_rng.randf_range(12.2, 16.4)
			var trunk_col := Color(0.16, 0.15, 0.18) if is_caldera else Color(0.24, 0.16, 0.10)
			var crown_col := Color(0.22, 0.21, 0.24) if is_caldera else Color(0.10, 0.29, 0.12)

			var tree := StaticBody3D.new()
			tree.position = Vector3(pt.x, y, pt.y)
			# Organic tapered cylindrical trunk + splayed root buttress + diverging limbs & multi-lobed canopy!
			tree.add_child(_make_colored_cylinder(0.46, 0.88, height, trunk_col, Vector3(0.0, height * 0.5, 0.0)))
			tree.add_child(_make_colored_cylinder(0.88, 1.40, 1.5, trunk_col.darkened(0.12), Vector3(0.0, 0.65, 0.0)))
			if is_caldera:
				tree.add_child(_make_colored_cylinder(0.18, 0.34, 3.2, trunk_col, Vector3(0.8, height - 0.6, 0.6)))
				tree.get_child(tree.get_child_count() - 1).rotation_degrees = Vector3(18.0, 0.0, -24.0)
				tree.add_child(_make_colored_sphere(Vector3(1.8, 2.5, 1.8), crown_col, Vector3(0.0, height + 0.5, 0.0), 6, 4))
				tree.add_child(_make_colored_sphere(Vector3(1.3, 1.6, 1.3), crown_col.darkened(0.1), Vector3(1.1, height + 0.2, 0.8), 6, 4))
			else:
				var limb_specs: Array = [
					[Vector3(1.35, height - 0.9, 0.85), Vector3(24.0, 0.0, -34.0), Vector3(2.8, 1.7, 2.8), crown_col.lightened(0.08), Vector3(2.3, height + 0.3, 1.5)],
					[Vector3(-1.25, height - 1.1, -0.95), Vector3(-22.0, 0.0, 32.0), Vector3(2.7, 1.6, 2.7), crown_col.darkened(0.08), Vector3(-2.1, height - 0.1, -1.6)],
					[Vector3(0.85, height - 1.0, -1.25), Vector3(-30.0, 0.0, -20.0), Vector3(2.5, 1.5, 2.5), crown_col, Vector3(1.4, height + 0.1, -2.0)],
					[Vector3(-0.95, height - 0.8, 1.25), Vector3(28.0, 0.0, 22.0), Vector3(2.4, 1.5, 2.4), crown_col.lightened(0.04), Vector3(-1.6, height + 0.2, 2.0)],
				]
				for ls: Array in limb_specs:
					var limb := _make_colored_cylinder(0.14, 0.28, 3.4, trunk_col, ls[0])
					limb.rotation_degrees = ls[1]
					tree.add_child(limb)
					var lobe := _make_colored_sphere(ls[2], ls[3], ls[4], 7, 4)
					lobe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					tree.add_child(lobe)
				var top_lobe := _make_colored_sphere(Vector3(3.4, 2.1, 3.4), crown_col, Vector3(0.0, height + 1.0, 0.0), 7, 4)
				top_lobe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				tree.add_child(top_lobe)
			if sub == 0 or height >= 6.0:
				tree.add_child(_make_cylinder_collider(0.68 if sub == 0 else 0.45, height, Vector3(0.0, height * 0.5, 0.0)))
			add_child(tree)

			var marker := Marker3D.new()
			marker.name = "CanopyNode_%d" % canopy_idx_counter
			canopy_idx_counter += 1
			marker.position = Vector3(pt.x, y + height - 0.8, pt.y)
			canopy_graph.add_child(marker)

	# Fixes Flaw A7: Realistic <= 18.0m branch-to-branch canopy leap links (zero 58m empty-sky floating!)
	canopy_graph.rebuild_from_children(18.0)

	# 2) Dense Clustered Rainforest MultiMesh Flora (~4,400 trunks, interlocking crowns, bamboo thickets, liana vines & boulders!)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261124

	var trunk_transforms: Array[Transform3D] = []
	var crown_transforms: Array[Transform3D] = []
	var bamboo_transforms: Array[Transform3D] = []
	var fern_transforms: Array[Transform3D] = []
	var vine_transforms: Array[Transform3D] = []
	var rock_transforms: Array[Transform3D] = []

	for idx_g: int in range(3850):
		var angle := rng.randf() * TAU
		var radius := sqrt(rng.randf()) * 474.0
		var x := cos(angle) * radius
		var z := sin(angle) * radius
		# Organic grove clumping: pull 65% of trees into tight 4m-8m jungle clusters around natural trails!
		if idx_g % 3 != 0:
			var snap_gx: float = round(x / 22.0) * 22.0 + sin(z * 0.04) * 5.0
			var snap_gz: float = round(z / 22.0) * 22.0 + cos(x * 0.04) * 5.0
			x = lerpf(x, snap_gx + rng.randf_range(-6.5, 6.5), 0.68)
			z = lerpf(z, snap_gz + rng.randf_range(-6.5, 6.5), 0.68)
		if _is_near_clearing_or_landmark(x, z):
			continue
		var y := sample_height(x, z)
		if y < 1.8:
			continue
		var biome := get_biome_at_position(Vector3(x, y, z))
		var rot_y := rng.randf() * TAU
		var tilt_x := rng.randf_range(-0.08, 0.08)
		var tilt_z := rng.randf_range(-0.08, 0.08)

		if biome == 5:
			var s := rng.randf_range(1.6, 4.8)
			var xf := Transform3D(Basis.from_euler(Vector3(tilt_x * 3.0, rot_y, tilt_z * 3.0)).scaled(Vector3(s, s * rng.randf_range(0.65, 1.35), s * 1.15)), Vector3(x, y + s * 0.28, z))
			rock_transforms.append(xf)
			_register_obstacle_collider(Vector3(x, y + s * 0.28, z), s * 0.45, s * 0.8, true)
		elif biome == 1 and rng.randf() < 0.56:
			# Clumped cylindrical bamboo culms (4 stalks per cluster!) + leafy top crown
			for b_sub: int in range(4):
				var ox := rng.randf_range(-0.75, 0.75)
				var oz := rng.randf_range(-0.75, 0.75)
				var bh := rng.randf_range(7.5, 14.2)
				var by := sample_height(x + ox, z + oz)
				var b_basis := Basis.from_euler(Vector3(rng.randf_range(-0.09, 0.09), rot_y, rng.randf_range(-0.09, 0.09)))
				bamboo_transforms.append(Transform3D(b_basis.scaled(Vector3(0.22, bh, 0.22)), Vector3(x + ox, by + bh * 0.48, z + oz)))
				if b_sub == 0:
					crown_transforms.append(Transform3D(Basis(Vector3.UP, rot_y).scaled(Vector3(3.2, 1.6, 3.2)), Vector3(x, by + bh, z)))
					_register_obstacle_collider(Vector3(x, by + 1.8, z), 0.36, 3.6, false)
		else:
			if biome == 2 and y < MARSH_WATER_Y - 0.15 and rng.randf() < 0.48:
				continue
			var th := rng.randf_range(9.5, 18.0) if biome != 4 else rng.randf_range(6.8, 12.0)
			var tw := rng.randf_range(0.75, 1.55)
			var t_basis := Basis.from_euler(Vector3(tilt_x, rot_y, tilt_z))
			trunk_transforms.append(Transform3D(t_basis.scaled(Vector3(tw, th, tw)), Vector3(x, y + th * 0.48, z)))
			if tw * 0.44 >= 0.35:
				_register_obstacle_collider(Vector3(x, y + th * 0.35, z), tw * 0.44, th * 0.7, false)
			var cw := rng.randf_range(5.4, 9.6)
			var ch := rng.randf_range(2.8, 4.8)
			crown_transforms.append(Transform3D(Basis(Vector3.UP, rot_y).scaled(Vector3(cw, ch, cw)), Vector3(x, y + th + 0.4, z)))
			if rng.randf() < 0.72:
				crown_transforms.append(Transform3D(Basis(Vector3.UP, rot_y + 1.1).scaled(Vector3(cw * 0.72, ch * 0.80, cw * 0.72)), Vector3(x + rng.randf_range(-2.2, 2.2), y + th - 0.6, z + rng.randf_range(-2.2, 2.2))))
			if biome in [2, 3] and rng.randf() < 0.45:
				vine_transforms.append(Transform3D(Basis(Vector3.UP, rot_y).scaled(Vector3(0.08, th * 0.65, 0.08)), Vector3(x + rng.randf_range(-1.6, 1.6), y + th * 0.58, z + rng.randf_range(-1.6, 1.6))))

		# Scatter baseline island-wide fern clusters + Highland boulders
		if biome <= 4 and y > MARSH_WATER_Y + 0.12 and rng.randf() < 0.68:
			var fs := rng.randf_range(1.4, 2.9)
			fern_transforms.append(Transform3D(Basis(Vector3.UP, rot_y).scaled(Vector3(fs, fs * 0.85, fs)), Vector3(x + rng.randf_range(-2.5, 2.5), y - 0.02, z + rng.randf_range(-2.5, 2.5))))
		elif biome == 4 and rng.randf() < 0.38:
			var rs := rng.randf_range(1.2, 3.2)
			rock_transforms.append(Transform3D(Basis(Vector3.UP, rot_y).scaled(Vector3(rs, rs * 0.75, rs)), Vector3(x, y + rs * 0.25, z)))
			_register_obstacle_collider(Vector3(x, y + rs * 0.25, z), rs * 0.45, rs * 0.7, true)

	_spawn_multimesh("JungleTrunksMM", _make_unit_tapered_cylinder_mesh(Color(0.24, 0.16, 0.10)), trunk_transforms)
	_spawn_multimesh("JungleCrownsMM", _make_branched_canopy_crown_mesh(Color(0.11, 0.28, 0.12), Color(0.22, 0.15, 0.09)), crown_transforms)
	_spawn_multimesh("CoastalBambooMM", _make_unit_tapered_cylinder_mesh(Color(0.29, 0.47, 0.16), 0.92), bamboo_transforms)
	_spawn_multimesh("JungleFernsMM", _make_crossed_fern_frond_mesh(Color(0.14, 0.34, 0.13)), fern_transforms)
	_spawn_multimesh("HangingVinesMM", _make_unit_tapered_cylinder_mesh(Color(0.17, 0.30, 0.13), 0.85), vine_transforms)
	_spawn_multimesh("VolcanicBouldersMM", _make_unit_organic_sphere_mesh(Color(0.20, 0.19, 0.21), 6, 3), rock_transforms)

	# 3) Vaultable Fallen Mossy Logs across jungle trails (enables Space Ledge Mantle / Vault — Locked Q5.1B!)
	for log_i: int in range(55):
		var la := rng.randf() * TAU
		var lr := sqrt(rng.randf()) * 410.0
		var lx := cos(la) * lr
		var lz := sin(la) * lr
		if _is_near_clearing_or_landmark(lx, lz):
			continue
		var ly := sample_height(lx, lz)
		if ly < 2.2 or get_biome_at_position(Vector3(lx, ly, lz)) == 5:
			continue
		var fallen_log := StaticBody3D.new()
		fallen_log.name = "FallenJungleLog_%d" % log_i
		fallen_log.add_to_group("vaultable_obstacles")
		fallen_log.position = Vector3(lx, ly + 0.42, lz)
		fallen_log.rotation.y = rng.randf() * TAU
		var log_mi := _make_colored_cylinder(0.36, 0.42, 4.8, Color(0.22, 0.20, 0.12), Vector3.ZERO)
		log_mi.rotation_degrees.z = 90.0
		fallen_log.add_child(log_mi)
		fallen_log.add_child(_make_box_collider(Vector3(4.8, 0.85, 0.82), Vector3.ZERO))
		add_child(fallen_log)

	# 4) Player-Centered 25,000+ Wind-Swaying Foliage Streamer + Machete-Destructible Brush (C2 & Q5.2)
	foliage_streamer = JungleFoliageStreamer.new()
	add_child(foliage_streamer)


func _is_near_clearing_or_landmark(x: float, z: float) -> bool:
	# Keep clearings, landmarks, central sightline corridor from Beachhead, and Rope Bridge path open!
	if absf(x) < 16.0 and z > 320.0 and z < 415.0:
		return true
	if absf(x + 30.0) < 14.0 and z > -305.0 and z < -225.0:
		return true
	for spec: Dictionary in CLEARING_SPECS:
		var cp: Vector3 = spec["pos"]
		if Vector2(x - cp.x, z - cp.z).length() < 24.0:
			return true
	for pad: Dictionary in LANDMARK_PADS:
		var pp: Vector3 = pad["pos"]
		if Vector2(x - pp.x, z - pp.z).length() < float(pad["r_flat"]) + 6.0:
			return true
	return false


func _make_unit_tapered_cylinder_mesh(col: Color, top_scale: float = 0.62) -> CylinderMesh:
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.5 * top_scale
	cyl.bottom_radius = 0.5
	cyl.height = 1.0
	cyl.radial_segments = 6
	cyl.material = _get_shared_mat(col, 0.92)
	return cyl


func _make_unit_organic_sphere_mesh(col: Color, segs: int = 8, rings: int = 5) -> SphereMesh:
	var sp := SphereMesh.new()
	sp.radius = 0.5
	sp.height = 1.0
	sp.radial_segments = segs
	sp.rings = rings
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.88
	sp.material = m
	return sp


func _make_terrain_microlayer_material() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

varying vec3 v_world_pos;
varying vec3 v_vert_col;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_vert_col = COLOR.rgb;
}

void fragment() {
	vec2 xz = v_world_pos.xz;
	float n_macro = vnoise(xz * 0.14);
	float n_mid = vnoise(xz * 0.62 + vec2(11.3, 5.7));
	float n_fine = vnoise(xz * 2.85 + vec2(27.1, 19.4));
	float micro = n_macro * 0.45 + n_mid * 0.35 + n_fine * 0.20;
	float mod_albedo = mix(0.84, 1.18, micro);
	vec3 loam_tint = mix(vec3(0.95, 0.92, 0.88), vec3(1.04, 1.06, 0.96), n_mid);
	ALBEDO = clamp(v_vert_col * mod_albedo * loam_tint, vec3(0.0), vec3(1.0));
	ROUGHNESS = clamp(0.84 + (1.0 - n_fine) * 0.12, 0.80, 0.97);
}
"""
	var sm := ShaderMaterial.new()
	sm.shader = sh
	return sm


func _make_lunar_crater_texture() -> ImageTexture:
	var sz := 128
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var craters: Array = [
		[0.32, 0.38, 0.16, 0.72],
		[0.64, 0.30, 0.12, 0.76],
		[0.54, 0.62, 0.20, 0.68],
		[0.26, 0.68, 0.09, 0.78],
		[0.74, 0.68, 0.11, 0.74],
		[0.44, 0.24, 0.08, 0.80],
	]
	for py: int in range(sz):
		var v: float = float(py) / float(sz)
		for px: int in range(sz):
			var u: float = float(px) / float(sz)
			var maria: float = 0.88 + 0.10 * sin(u * TAU * 2.0 + v * 3.0) * cos(v * TAU * 1.5 - u * 2.0)
			for c: Array in craters:
				var d: float = Vector2(u - float(c[0]), v - float(c[1])).length()
				var r: float = float(c[2])
				if d < r:
					var rim: float = smoothstep(r * 0.7, r, d)
					maria = lerpf(float(c[3]), minf(1.0, maria + 0.08), rim)
			var val: float = clampf(maria, 0.58, 1.0)
			img.set_pixel(px, py, Color(val, val, val, 1.0))
	return ImageTexture.create_from_image(img)


func _make_moon_halo_texture() -> ImageTexture:
	var sz := 128
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for py: int in range(sz):
		var dy: float = (float(py) - 63.5) / 64.0
		for px: int in range(sz):
			var dx: float = (float(px) - 63.5) / 64.0
			var dist: float = sqrt(dx * dx + dy * dy)
			var a: float = pow(clampf(1.0 - dist, 0.0, 1.0), 2.3)
			img.set_pixel(px, py, Color(1.0, 1.0, 1.0, a))
	return ImageTexture.create_from_image(img)


func _add_octa_lobe(st: SurfaceTool, center: Vector3, radii: Vector3, col: Color) -> void:
	var top := center + Vector3(0.0, radii.y, 0.0)
	var bot := center - Vector3(0.0, radii.y * 0.65, 0.0)
	var ring: Array[Vector3] = [
		center + Vector3(radii.x, 0.0, 0.0),
		center + Vector3(0.0, 0.0, radii.z),
		center + Vector3(-radii.x, 0.0, 0.0),
		center + Vector3(0.0, 0.0, -radii.z),
	]
	for i: int in range(4):
		var a: Vector3 = ring[i]
		var b: Vector3 = ring[(i + 1) % 4]
		st.set_color(col.lightened(0.08))
		st.add_vertex(top)
		st.add_vertex(b)
		st.add_vertex(a)
		st.set_color(col.darkened(0.16))
		st.add_vertex(bot)
		st.add_vertex(a)
		st.add_vertex(b)


func _add_branch_prism(st: SurfaceTool, base_p: Vector3, tip_p: Vector3, r_base: float, r_tip: float, col: Color) -> void:
	var axis := (tip_p - base_p).normalized()
	var side_a := axis.cross(Vector3.UP)
	if side_a.length_squared() < 0.01:
		side_a = Vector3.RIGHT
	side_a = side_a.normalized()
	var side_b := axis.cross(side_a).normalized()
	var b_pts: Array[Vector3] = []
	var t_pts: Array[Vector3] = []
	for i: int in range(3):
		var ang := float(i) * (TAU / 3.0)
		var off := side_a * cos(ang) + side_b * sin(ang)
		b_pts.append(base_p + off * r_base)
		t_pts.append(tip_p + off * r_tip)
	st.set_color(col)
	for i: int in range(3):
		var j := (i + 1) % 3
		st.add_vertex(b_pts[i])
		st.add_vertex(t_pts[i])
		st.add_vertex(t_pts[j])
		st.add_vertex(b_pts[i])
		st.add_vertex(t_pts[j])
		st.add_vertex(b_pts[j])


func _make_branched_canopy_crown_mesh(leaf_col: Color, bark_col: Color) -> ArrayMesh:
	var st_bark := SurfaceTool.new()
	st_bark.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in range(3):
		var ang := float(i) * (TAU / 3.0) + 0.35
		_add_branch_prism(st_bark, Vector3(0.0, -0.34, 0.0), Vector3(cos(ang) * 0.28, 0.06, sin(ang) * 0.28), 0.045, 0.022, bark_col)
	st_bark.generate_normals()
	var crown_mesh: ArrayMesh = st_bark.commit()
	var bark_mat := StandardMaterial3D.new()
	bark_mat.vertex_color_use_as_albedo = true
	bark_mat.roughness = 0.94
	crown_mesh.surface_set_material(0, bark_mat)

	var st_leaf := SurfaceTool.new()
	st_leaf.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_octa_lobe(st_leaf, Vector3(0.0, 0.14, 0.0), Vector3(0.42, 0.34, 0.42), leaf_col)
	_add_octa_lobe(st_leaf, Vector3(0.24, 0.02, 0.18), Vector3(0.32, 0.24, 0.30), leaf_col.lightened(0.07))
	_add_octa_lobe(st_leaf, Vector3(-0.24, 0.0, 0.14), Vector3(0.30, 0.24, 0.30), leaf_col.darkened(0.06))
	_add_octa_lobe(st_leaf, Vector3(0.02, 0.04, -0.26), Vector3(0.32, 0.25, 0.28), leaf_col)
	st_leaf.generate_normals()
	st_leaf.commit(crown_mesh)
	var leaf_mat := StandardMaterial3D.new()
	leaf_mat.vertex_color_use_as_albedo = true
	leaf_mat.roughness = 0.86
	crown_mesh.surface_set_material(1, leaf_mat)
	return crown_mesh


func _make_crossed_fern_frond_mesh(col: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var frond_count := 6
	for i: int in range(frond_count):
		var ang := float(i) * (TAU / float(frond_count))
		var dir := Vector3(cos(ang), 0.0, sin(ang))
		var side := Vector3(-sin(ang), 0.0, cos(ang))
		var b_l := -side * 0.05
		var b_r := side * 0.05
		var m_l := dir * 0.34 + Vector3(0.0, 0.36, 0.0) - side * 0.18
		var m_r := dir * 0.34 + Vector3(0.0, 0.36, 0.0) + side * 0.18
		var t_l := dir * 0.68 + Vector3(0.0, 0.18, 0.0) - side * 0.03
		var t_r := dir * 0.68 + Vector3(0.0, 0.18, 0.0) + side * 0.03
		for quad_pts: Array in [[b_l, b_r, m_r, m_l, 0.0, 0.55], [m_l, m_r, t_r, t_l, 0.55, 1.0]]:
			st.set_uv(Vector2(0.0, float(quad_pts[4])))
			st.add_vertex(quad_pts[0])
			st.set_uv(Vector2(1.0, float(quad_pts[4])))
			st.add_vertex(quad_pts[1])
			st.set_uv(Vector2(1.0, float(quad_pts[5])))
			st.add_vertex(quad_pts[2])
			st.set_uv(Vector2(0.0, float(quad_pts[4])))
			st.add_vertex(quad_pts[0])
			st.set_uv(Vector2(1.0, float(quad_pts[5])))
			st.add_vertex(quad_pts[2])
			st.set_uv(Vector2(0.0, float(quad_pts[5])))
			st.add_vertex(quad_pts[3])
	st.generate_normals()
	var m := st.commit()
	if ResourceLoader.exists("res://shaders/wind_foliage.gdshader") and not DisplayServer.get_name().to_lower().contains("headless"):
		var sm := ShaderMaterial.new()
		sm.shader = ResourceLoader.load("res://shaders/wind_foliage.gdshader") as Shader
		sm.set_shader_parameter("albedo_color", col)
		sm.set_shader_parameter("wind_strength", 0.16)
		sm.set_shader_parameter("wind_speed", 1.65)
		m.surface_set_material(0, sm)
	else:
		var std := StandardMaterial3D.new()
		std.albedo_color = col
		std.roughness = 0.86
		std.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.surface_set_material(0, std)
	return m


func _make_colored_cylinder(top_r: float, bot_r: float, h: float, col: Color, offset: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = top_r
	cyl.bottom_radius = bot_r
	cyl.height = h
	cyl.radial_segments = 8
	cyl.material = _get_shared_mat(col, 0.90)
	mi.mesh = cyl
	mi.position = offset
	return mi


func _make_colored_sphere(radii: Vector3, col: Color, offset: Vector3, segs: int = 8, rings: int = 4) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = 0.5
	sp.height = 1.0
	sp.radial_segments = segs
	sp.rings = rings
	sp.material = _get_shared_mat(col, 0.88)
	mi.mesh = sp
	mi.scale = radii * 2.0
	mi.position = offset
	return mi


func _spawn_multimesh(node_name: String, mesh: Mesh, transforms: Array[Transform3D]) -> void:
	if transforms.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i: int in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	if node_name in ["JungleFernsMM", "HangingVinesMM", "CoastalBambooMM", "JungleCrownsMM", "VolcanicBouldersMM"]:
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if node_name in ["JungleFernsMM", "HangingVinesMM", "CoastalBambooMM"]:
		mmi.visibility_range_end = 110.0
	elif node_name in ["JungleCrownsMM", "JungleTrunksMM"]:
		mmi.visibility_range_end = 210.0
	else:
		mmi.visibility_range_end = 260.0
	mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	add_child(mmi)


func _build_biome_landmarks() -> void:
	# --- SECTOR 1: Abandoned Aethelgard Survey Shack (42, y, 330) ---
	var shack_y := sample_height(42.0, 330.0)
	var shack := StaticBody3D.new()
	shack.name = "CoastalSurveyShack"
	shack.position = Vector3(42.0, shack_y, 330.0)
	for w: Array in [
		[Vector3(6.5, 0.25, 5.5), Vector3(0.0, 0.12, 0.0), Color(0.35, 0.26, 0.18)],
		[Vector3(6.5, 3.0, 0.22), Vector3(0.0, 1.6, -2.65), Color(0.42, 0.36, 0.28)],
		[Vector3(0.22, 3.0, 5.5), Vector3(-3.15, 1.6, 0.0), Color(0.42, 0.36, 0.28)],
		[Vector3(0.22, 3.0, 5.5), Vector3(3.15, 1.6, 0.0), Color(0.42, 0.36, 0.28)],
		[Vector3(7.0, 0.2, 6.0), Vector3(0.0, 3.15, 0.0), Color(0.28, 0.22, 0.18)],
	]:
		shack.add_child(_make_colored_box(w[0], w[2], w[1]))
		shack.add_child(_make_box_collider(w[0], w[1]))
	add_child(shack)

	# --- SECTOR 2: Flooded Murky Marsh Water + Ruined Foundations + 16m Radio Tower ---
	var marsh_water := MeshInstance3D.new()
	marsh_water.name = "MarshFloodWater"
	var mplane := BoxMesh.new()
	mplane.size = Vector3(210.0, 0.18, 210.0)
	var mmat := StandardMaterial3D.new()
	mmat.albedo_color = Color(0.08, 0.18, 0.13, 0.78)
	mmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mmat.roughness = 0.25
	mplane.material = mmat
	marsh_water.mesh = mplane
	marsh_water.position = Vector3(-225.0, MARSH_WATER_Y, 75.0)
	add_child(marsh_water)

	# Ruined concrete marsh foundation pillars
	for rp: Vector2 in [Vector2(-195, 90), Vector2(-215, 70), Vector2(-255, 85), Vector2(-210, 42)]:
		var ry := sample_height(rp.x, rp.y)
		var ruin := StaticBody3D.new()
		ruin.position = Vector3(rp.x, ry, rp.y)
		ruin.add_child(_make_colored_box(Vector3(3.6, 2.8, 0.7), Color(0.38, 0.40, 0.36), Vector3(0, 1.4, 0)))
		ruin.add_child(_make_box_collider(Vector3(3.6, 2.8, 0.7), Vector3(0, 1.4, 0)))
		add_child(ruin)

	# Climbable 16m Ruined Radio Tower at (-240, y, 55) — Bornean Orangutan Alpha nest!
	var tw_y := sample_height(-240.0, 55.0)
	var tower := StaticBody3D.new()
	tower.name = "MarshRuinedRadioTower"
	tower.position = Vector3(-240.0, tw_y, 55.0)
	var steel := Color(0.36, 0.22, 0.16)
	for leg: Vector3 in [Vector3(-2.0, 8.0, -2.0), Vector3(2.0, 8.0, -2.0), Vector3(-2.0, 8.0, 2.0), Vector3(2.0, 8.0, 2.0)]:
		tower.add_child(_make_colored_box(Vector3(0.45, 16.0, 0.45), steel, leg))
		tower.add_child(_make_box_collider(Vector3(0.45, 16.0, 0.45), leg))
	# RV-01 / O2 + Q17-A: Connected 4-face counter-clockwise wrap-around steel staircase + 28 decorative ladder rungs onto +14m deck!
	tower.add_child(_make_colored_box(Vector3(6.0, 0.35, 6.0), Color(0.32, 0.30, 0.28), Vector3(0, 14.0, 0)))
	tower.add_child(_make_box_collider(Vector3(6.0, 0.35, 6.0), Vector3(0, 14.0, 0)))
	for rung_i: int in range(28):
		var ry := 0.5 + float(rung_i) * 0.49
		tower.add_child(_make_colored_box(Vector3(0.95, 0.08, 0.08), Color(0.45, 0.30, 0.22), Vector3(0.0, ry, 2.15)))
	for rail_x: float in [-0.48, 0.48]:
		tower.add_child(_make_colored_box(Vector3(0.08, 14.2, 0.08), Color(0.42, 0.28, 0.20), Vector3(rail_x, 7.1, 2.15)))
	var landing_col := Color(0.28, 0.25, 0.22)
	var rail_col := Color(0.48, 0.26, 0.18)
	var stair_landings := [
		[Vector3(-3.3, 0.05, 3.3), Vector3(2.4, 0.28, 2.4)],
		[Vector3(3.3, 3.50, 3.3), Vector3(2.4, 0.28, 2.4)],
		[Vector3(3.3, 6.98, -3.3), Vector3(2.4, 0.28, 2.4)],
		[Vector3(-3.3, 10.46, -3.3), Vector3(2.4, 0.28, 2.4)],
		[Vector3(-3.3, 14.0, 3.3), Vector3(2.4, 0.35, 2.8)],
	]
	for ld: Array in stair_landings:
		tower.add_child(_make_colored_box(ld[1], landing_col, ld[0]))
		tower.add_child(_make_box_collider(ld[1], ld[0]))
	var ramp_flights := [
		[Vector3(0.0, 1.85, 3.3), Vector3(6.2, 0.22, 1.8), Vector3(0.0, 0.0, 34.5), Vector3(0.0, 0.65, 0.92), Vector3(6.2, 1.1, 0.08)],
		[Vector3(3.3, 5.32, 0.0), Vector3(1.8, 0.22, 6.2), Vector3(34.5, 0.0, 0.0), Vector3(0.92, 0.65, 0.0), Vector3(0.08, 1.1, 6.2)],
		[Vector3(0.0, 8.80, -3.3), Vector3(6.2, 0.22, 1.8), Vector3(0.0, 0.0, -34.5), Vector3(0.0, 0.65, -0.92), Vector3(6.2, 1.1, 0.08)],
		[Vector3(-3.3, 12.30, 0.0), Vector3(1.8, 0.22, 6.2), Vector3(-34.5, 0.0, 0.0), Vector3(-0.92, 0.65, 0.0), Vector3(0.08, 1.1, 6.2)],
	]
	for fl: Array in ramp_flights:
		var r_mesh := _make_colored_box(fl[1], Color(0.30, 0.24, 0.20), fl[0])
		r_mesh.rotation_degrees = fl[2]
		tower.add_child(r_mesh)
		var r_col := _make_box_collider(fl[1], fl[0])
		r_col.rotation_degrees = fl[2]
		tower.add_child(r_col)
		var g_mesh := _make_colored_box(fl[4], rail_col, (fl[0] as Vector3) + (fl[3] as Vector3))
		g_mesh.rotation_degrees = fl[2]
		tower.add_child(g_mesh)
	tower.add_child(_make_colored_box(Vector3(0.25, 9.0, 0.25), Color(0.55, 0.25, 0.2), Vector3(0, 18.5, 0)))
	var tower_light := OmniLight3D.new()
	tower_light.position = Vector3(0, 23.2, 0)
	tower_light.light_color = Color(1.0, 0.2, 0.15)
	tower_light.light_energy = 5.0
	tower_light.omni_range = 40.0
	tower.add_child(tower_light)
	add_child(tower)

	# --- SECTOR 3: Walk-In Dark Limestone Cave Tunnel (+210, 16.0, -55) ---
	var cave_y := sample_height(210.0, -55.0)
	var cave := StaticBody3D.new()
	cave.name = "LimestoneCaveTunnel"
	cave.position = Vector3(210.0, cave_y, -55.0)
	var stone := Color(0.20, 0.20, 0.19)
	# Left wall, Right wall, Back wall, Overhead thick rock ceiling (open South mouth facing +Z!)
	for cw: Array in [
		[Vector3(2.4, 7.5, 34.0), Vector3(-9.0, 3.75, 0.0)],
		[Vector3(2.4, 7.5, 34.0), Vector3(9.0, 3.75, 0.0)],
		[Vector3(20.4, 7.5, 2.6), Vector3(0.0, 3.75, -16.0)],
		[Vector3(21.0, 2.6, 35.0), Vector3(0.0, 7.8, 0.0)],
		[Vector3(2.2, 6.2, 2.2), Vector3(-2.5, 3.1, -4.0)], # Interior stalagmite pillar
		[Vector3(2.0, 5.8, 2.0), Vector3(3.2, 2.9, -9.0)],
	]:
		cave.add_child(_make_colored_box(cw[0], stone, cw[1]))
		cave.add_child(_make_box_collider(cw[0], cw[1]))
	add_child(cave)

	# --- SECTOR 4: Walkable Suspended Rope Bridge over Highland Ravine (x = -30, z = -294..-234, Locked Q3.5a!) ---
	var south_anchor := Vector3(-30.0, sample_height(-30.0, -234.0) - 0.15, -234.0)
	var north_anchor := Vector3(-30.0, sample_height(-30.0, -294.0) - 0.15, -294.0)
	var bridge_mid := (south_anchor + north_anchor) * 0.5
	var bridge_len := south_anchor.distance_to(north_anchor) + 2.0
	rope_bridge = RopeBridgeController.new()
	rope_bridge.name = "HighlandRopeBridge"
	rope_bridge.setup_visuals(bridge_len, Color(0.38, 0.25, 0.13), Color(0.66, 0.56, 0.36))
	add_child(rope_bridge)
	rope_bridge.global_position = bridge_mid
	rope_bridge.look_at(north_anchor, Vector3.UP)

	# RV-16: Layered Highland cliff rock strata ledges along both North & South ravine walls
	var strata_root := Node3D.new()
	strata_root.name = "HighlandRavineStrata"
	var strata_rng := RandomNumberGenerator.new()
	strata_rng.seed = 20261216
	for sx_i: int in range(-182, 124, 14):
		var sx := float(sx_i) + strata_rng.randf_range(-2.5, 2.5)
		if absf(sx + 30.0) < 11.0:
			continue
		for wall_sign: float in [-1.0, 1.0]:
			var sz := -264.0 + wall_sign * strata_rng.randf_range(16.0, 22.5)
			var sy := sample_height(sx, sz)
			var w := strata_rng.randf_range(7.5, 13.5)
			var d := strata_rng.randf_range(2.8, 4.6)
			var ledge_col := Color(0.25, 0.24, 0.22) if wall_sign < 0.0 else Color(0.21, 0.20, 0.19)
			var ledge := _make_colored_box(Vector3(w, 1.6, d), ledge_col, Vector3(sx, sy + 0.45, sz))
			ledge.rotation_degrees = Vector3(wall_sign * 9.0, strata_rng.randf_range(-8.0, 8.0), strata_rng.randf_range(-4.0, 4.0))
			ledge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			strata_root.add_child(ledge)
			var sub_ledge := _make_colored_box(Vector3(w * 0.72, 1.1, d * 0.75), ledge_col.lightened(0.08), Vector3(sx + 1.2, sy + 1.65, sz + wall_sign * 1.4))
			sub_ledge.rotation_degrees = Vector3(wall_sign * 6.0, strata_rng.randf_range(-10.0, 10.0), 0.0)
			sub_ledge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			strata_root.add_child(sub_ledge)
	add_child(strata_root)

	# --- SECTOR 5: Enclosed Heartland Sanctuary Caves + Geothermal Vents + Act III Objectives ---
	var sanc_y := sample_height(0.0, -475.0)
	var sanctuary := StaticBody3D.new()
	sanctuary.name = "HeartlandSanctuaryCave"
	sanctuary.position = Vector3(0.0, sanc_y, -475.0)
	var obsidian := Color(0.11, 0.10, 0.13)
	# Vaulted dark volcanic cavern (26m wide x 30m deep, South entrance facing Caldera basin!)
	for sw: Array in [
		[Vector3(2.8, 9.0, 30.0), Vector3(-13.0, 4.5, 0.0)],
		[Vector3(2.8, 9.0, 30.0), Vector3(13.0, 4.5, 0.0)],
		[Vector3(28.8, 9.0, 3.0), Vector3(0.0, 4.5, -14.5)],
		[Vector3(29.0, 3.0, 31.0), Vector3(0.0, 9.5, 0.0)],
	]:
		sanctuary.add_child(_make_colored_box(sw[0], obsidian, sw[1]))
		sanctuary.add_child(_make_box_collider(sw[0], sw[1]))
	# Faint warm geothermal ember glow inside the sanctuary cave
	var sanc_light := OmniLight3D.new()
	sanc_light.position = Vector3(0.0, 3.2, -4.0)
	sanc_light.light_color = Color(0.95, 0.38, 0.16)
	sanc_light.light_energy = 2.4
	sanc_light.omni_range = 24.0
	sanctuary.add_child(sanc_light)
	add_child(sanctuary)

	# Geothermal glowing volcanic vents across Caldera Basin
	for vp: Vector2 in [Vector2(-24, -405), Vector2(28, -420), Vector2(-12, -440), Vector2(36, -385)]:
		var vy := sample_height(vp.x, vp.y)
		var vent_mi := _make_colored_box(Vector3(3.4, 0.35, 3.4), Color(0.95, 0.32, 0.08), Vector3(vp.x, vy + 0.1, vp.y))
		var vmat := (vent_mi.mesh as BoxMesh).material as StandardMaterial3D
		vmat.emission_enabled = true
		vmat.emission = Color(0.95, 0.28, 0.05)
		add_child(vent_mi)
		var vl := OmniLight3D.new()
		vl.position = Vector3(vp.x, vy + 1.4, vp.y)
		vl.light_color = Color(1.0, 0.38, 0.12)
		vl.light_energy = 3.2
		vl.omni_range = 18.0
		add_child(vl)

	# Act III Interactables positioned across Sector 5's real open Caldera landmarks!
	add_child(_create_interactable("dead_alpha_inspection", Vector3(-4.5, sanc_y, -478.0), Vector3(1.8, 1.0, 1.8), Color(0.6, 0.15, 0.15)))
	add_child(_create_interactable("clean_sweep_nest", Vector3(4.5, sanc_y, -482.0), Vector3(4.0, 2.2, 3.0), Color(0.75, 0.35, 0.1)))

	var relay_y := sample_height(-105.0, -405.0)
	var relay_obj := _create_interactable("satellite_relay", Vector3(-105.0, relay_y, -405.0), Vector3(2.8, 9.5, 2.8), Color(0.18, 0.72, 0.65))
	var relay_beacon := OmniLight3D.new()
	relay_beacon.position = Vector3(0.0, 10.5, 0.0)
	relay_beacon.light_color = Color(0.2, 0.9, 0.85)
	relay_beacon.light_energy = 5.5
	relay_beacon.omni_range = 45.0
	relay_obj.add_child(relay_beacon)
	add_child(relay_obj)

	var lz_y := sample_height(105.0, -405.0)
	add_child(_create_interactable("extraction_chopper", Vector3(110.0, lz_y, -412.0), Vector3(6.0, 2.8, 6.0), Color(0.25, 0.35, 0.55)))
	add_child(_create_interactable("lz_ambush_crates", Vector3(96.0, lz_y, -398.0), Vector3(3.2, 1.4, 2.2), Color(0.78, 0.68, 0.15)))

	var atv_y := sample_height(145.0, -325.0)
	var atv_obj := _create_interactable("burning_atv", Vector3(145.0, atv_y, -325.0), Vector3(2.8, 1.6, 4.0), Color(0.85, 0.25, 0.12))
	var atv_fire := OmniLight3D.new()
	atv_fire.position = Vector3(0.0, 2.5, 0.0)
	atv_fire.light_color = Color(1.0, 0.42, 0.12)
	atv_fire.light_energy = 6.0
	atv_fire.omni_range = 32.0
	atv_obj.add_child(atv_fire)
	add_child(atv_obj)

	# 6 Readable In-World Aethelgard Field Logs & Research Terminals (+$40 Intel Bonus each — explains the premise & exposes the lie!)
	var field_logs: Array[Dictionary] = [
		{
			"id": "log_01_beachhead",
			"pos": Vector3(2.8, sample_height(2.8, 398.6), 398.6),
			"title": "FIELD DOSSIER #01 — CONTRACTOR DEPLOYMENT BRIEFING",
			"body": "CONTRACTOR #409: Clear $5,000,000 debt by harvesting 10 Alpha Neural Samples.\nAethelgard claims Pathogen 'Strain-09' leaked from Post Bravo. Note: Apes appear docile until approached—Voice insists territorial bluffing is Stage-2 infection.\n[B] Scout Alphas (scarred chests) -> Kill -> [X] Extract -> [E] Chill in Cryo-Cooler.",
		},
		{
			"id": "log_02_survey_shack",
			"pos": Vector3(42.0, sample_height(42.0, 330.0) + 0.25, 330.0),
			"title": "SURVEY SHACK MEMO — GEOLOGICAL ASSAY #77-B",
			"body": "CONFIDENTIAL: Heavy rare-earth neodymium & dysprosium vein confirmed beneath Pelagus Sanctuary.\nUN Wildlife Charter blocks all mining permits UNLESS island primate population is declared a total bio-hazard loss.\nNote from Guards: Gibbons & Chimps haven't attacked anyone—they only shrieked after Jenkins fired at their nests.",
		},
		{
			"id": "log_03_marsh_tower",
			"pos": Vector3(-236.5, sample_height(-236.5, 57.0), 57.0),
			"title": "POST BRAVO VET LOG — DR. M. SATO",
			"body": "Ran PCR and blood panels on 14 tranquilized Orangutans and Bonobos.\nResult: ZERO viral load. There is NO Strain-09 on Pelagus Island.\nWhen I radioed HQ, Aethelgard locked our comms and evacuated staff—leaving crates of 'Sample Extractors' sealed in bio-hazard cases.",
		},
		{
			"id": "log_04_limestone_cave",
			"pos": Vector3(204.0, sample_height(204.0, -37.0), -37.0),
			"title": "SECURITY LOG — SPEAR-MAKER OBSERVATIONS",
			"body": "The Chimpanzees in the caves weren't hostile when we arrived—they were hiding their young.\nAfter Contractor #408 shot their older male, survivors watched how he reloaded, stole two flashbangs from his tent, and started sharpening sticks.\nThey aren't infected. They're learning how we hunt.",
		},
		{
			"id": "log_05_highland_bridge",
			"pos": Vector3(-27.0, sample_height(-27.0, -231.0), -231.0),
			"title": "CONTRACTOR #408 AUDIO TRANSCRIPT (RECOVERED)",
			"body": "Don't trust 'Voice' on the radio. My helmet audio filter was pitching their cries down to sound like rabid beasts.\nOnce you store 9 samples, every surviving troop on the island unites to smash the Cryo-Cooler.\nIf you make it to the Caldera—check the Satellite Relay on the West Ridge.",
		},
		{
			"id": "log_06_sanctuary_cave",
			"pos": Vector3(-7.0, sample_height(-7.0, -474.0), -474.0),
			"title": "HEARTLAND SANCTUARY — EMERGENCY CARE LOG",
			"body": "Surviving apes dragged their wounded all the way up into these warm volcanic caves.\nThey're using stolen gauze rolls to wrap bullet wounds and shielding infants.\nAethelgard's 'Clean Sweep' isn't quarantine—it's erasing the witnesses.",
		},
	]
	for fl: Dictionary in field_logs:
		add_child(_create_field_log_prop(str(fl["id"]), fl["pos"], str(fl["title"]), str(fl["body"])))


func _build_clearing_nodes_and_forward_camp() -> void:
	clearing_nodes.clear()
	var active_pos: Vector3 = CLEARING_SPECS[0]["pos"]
	for spec: Dictionary in CLEARING_SPECS:
		var node := CampClearingNode.new()
		node.clearing_sector = int(spec["sector"])
		node.clearing_name = str(spec["name"])
		node.position = spec["pos"]
		node.island_ref = self
		node.name = "ClearingNode_%d" % node.clearing_sector
		add_child(node)
		var is_active: bool = (node.clearing_sector == active_clearing_sector)
		node.set_active_camp(is_active)
		if is_active:
			active_pos = node.position
		clearing_nodes.append(node)

	camp = ForwardCamp.new()
	camp.name = "ForwardCamp"
	camp.sector_number = active_clearing_sector
	camp.position = active_pos
	add_child(camp)

	# Detailed A-Frame Forward Camp Tent (sloped canvas roof, olive groundsheet, ridge pole & open South doorway!)
	var tent := StaticBody3D.new()
	tent.name = "TentStructure"
	var tent_col := Color(0.36, 0.40, 0.28)
	var pole_col := Color(0.24, 0.22, 0.20)
	# Floor tarp
	tent.add_child(_make_colored_box(Vector3(4.2, 0.05, 3.6), Color(0.22, 0.24, 0.19), Vector3(0.0, 0.025, 0.0)))
	# Back wall + Side walls
	for wall_spec: Array in [
		[Vector3(4.4, 2.1, 0.16), Vector3(0.0, 1.05, -1.8)],
		[Vector3(0.16, 2.1, 3.6), Vector3(-2.1, 1.05, 0.0)],
		[Vector3(0.16, 2.1, 3.6), Vector3(2.1, 1.05, 0.0)],
	]:
		tent.add_child(_make_colored_box(wall_spec[0], tent_col, wall_spec[1]))
		tent.add_child(_make_box_collider(wall_spec[0], wall_spec[1]))
	# Sloped A-Frame Roof Panels + Ridge Pole + Corner Poles
	var roof_l := _make_colored_box(Vector3(2.55, 0.12, 3.9), tent_col.lightened(0.08), Vector3(-1.12, 2.48, 0.0))
	roof_l.rotation_degrees.z = 22.0
	tent.add_child(roof_l)
	var roof_r := _make_colored_box(Vector3(2.55, 0.12, 3.9), tent_col.lightened(0.08), Vector3(1.12, 2.48, 0.0))
	roof_r.rotation_degrees.z = -22.0
	tent.add_child(roof_r)
	tent.add_child(_make_box_collider(Vector3(4.4, 0.2, 3.8), Vector3(0.0, 2.45, 0.0)))
	tent.add_child(_make_colored_cylinder(0.06, 0.06, 4.0, pole_col, Vector3(0.0, 2.92, 0.0)))
	(tent.get_child(tent.get_child_count() - 1) as Node3D).rotation_degrees.x = 90.0
	for p_x: float in [-2.05, 2.05]:
		tent.add_child(_make_colored_cylinder(0.06, 0.07, 2.2, pole_col, Vector3(p_x, 1.1, 1.78)))
	# Warm interior tent lantern
	var tent_lamp := OmniLight3D.new()
	tent_lamp.position = Vector3(0.0, 2.2, -0.4)
	tent_lamp.light_color = Color(1.0, 0.82, 0.48)
	tent_lamp.light_energy = 1.6
	tent_lamp.omni_range = 7.0
	tent.add_child(tent_lamp)
	camp.add_child(tent)

	# Physical Camp Bedroll inside Tent (contractor's personal responsibility to pack & hike when relocating — Locked Q6.1!)
	var bedroll := CampBedroll.new()
	bedroll.position = Vector3(-0.95, 0.04, -0.25)
	camp.add_child(bedroll)
	camp.bedroll = bedroll

	# Base Camp Digital Satellite Tracking Terminal inside Tent (available ONLY at Base Camp — Locked Q6.4!)
	var camp_term := _create_interactable("camp_tracking_terminal", Vector3(1.15, 0.05, -1.05), Vector3(0.68, 0.92, 0.48), Color(0.16, 0.48, 0.58))
	camp_term.name = "BaseCampTrackingTerminal"
	var screen_glow := _make_colored_box(Vector3(0.52, 0.34, 0.05), Color(0.22, 0.92, 0.78), Vector3(0.0, 0.96, 0.22))
	var sg_mat := (screen_glow.mesh as BoxMesh).material as StandardMaterial3D
	sg_mat.emission_enabled = true
	sg_mat.emission = Color(0.18, 0.85, 0.72)
	camp_term.add_child(screen_glow)
	camp.add_child(camp_term)

	# Detailed Portable Fuel Generator (engine block, red fuel tank, tubular cage & exhaust stack)
	var gen := CampGenerator.new()
	gen.name = "CampGenerator"
	gen.position = Vector3(-4.2, 0.0, 2.0)
	gen.add_child(_make_colored_box(Vector3(1.05, 0.52, 0.72), Color(0.22, 0.24, 0.26), Vector3(0, 0.28, 0)))
	gen.add_child(_make_colored_box(Vector3(0.92, 0.26, 0.62), Color(0.78, 0.18, 0.14), Vector3(0, 0.68, 0)))
	gen.add_child(_make_colored_cylinder(0.05, 0.06, 0.55, Color(0.15, 0.15, 0.16), Vector3(-0.38, 0.95, -0.22)))
	gen.add_child(_make_box_collider(Vector3(1.1, 0.95, 0.8), Vector3(0, 0.475, 0)))
	camp.add_child(gen)

	# Detailed Cryo-Cooler (insulated steel body + glowing cyan vial chamber + LED beacon)
	var cooler := CryoCooler.new()
	cooler.name = "CryoCooler"
	cooler.position = Vector3(3.2, 0.0, 1.6)
	cooler.add_child(_make_colored_box(Vector3(1.22, 0.82, 0.78), Color(0.20, 0.34, 0.44), Vector3(0, 0.41, 0)))
	var cryo_glass := _make_colored_box(Vector3(0.92, 0.24, 0.52), Color(0.25, 0.88, 0.98), Vector3(0, 0.84, 0))
	var cg_mat := (cryo_glass.mesh as BoxMesh).material as StandardMaterial3D
	cg_mat.emission_enabled = true
	cg_mat.emission = Color(0.18, 0.78, 0.95)
	cooler.add_child(cryo_glass)
	cooler.add_child(_make_box_collider(Vector3(1.22, 0.95, 0.78), Vector3(0, 0.475, 0)))
	camp.add_child(cooler)

	# Floodlight Tripod Mast + Lamp Head
	var mast := _make_colored_cylinder(0.05, 0.09, 3.8, pole_col, Vector3(0.0, 1.9, 2.6))
	camp.add_child(mast)
	var lamp_head := _make_colored_box(Vector3(0.65, 0.28, 0.24), Color(0.95, 0.92, 0.75), Vector3(0.0, 3.82, 2.6))
	var lh_mat := (lamp_head.mesh as BoxMesh).material as StandardMaterial3D
	lh_mat.emission_enabled = true
	lh_mat.emission = Color(1.0, 0.92, 0.72)
	camp.add_child(lamp_head)

	var flood := OmniLight3D.new()
	flood.name = "CampFloodlight"
	flood.position = Vector3(0.0, 3.8, 2.6)
	flood.omni_range = 34.0
	flood.light_energy = 5.4
	flood.light_color = Color(1.0, 0.94, 0.78)
	camp.add_child(flood)

	var defenses: Array[PerimeterDefense] = []
	for offset: Vector3 in [Vector3(0, 0, -7.5), Vector3(-8.0, 0, 0), Vector3(8.0, 0, 0)]:
		var fence := PerimeterDefense.new()
		fence.defense_type = "chain_link" if active_clearing_sector >= 3 else "bamboo_stakes"
		fence.position = offset
		var is_horiz := absf(offset.z) > 1.0
		var size := Vector3(12.0, 1.5, 0.35) if is_horiz else Vector3(0.35, 1.5, 12.0)
		# Build Palisade Stake Posts + Crossbars instead of a single solid wall brick!
		for s_idx: int in range(-5, 6):
			var stake_pos := Vector3(float(s_idx) * 1.1, 0.78, 0.0) if is_horiz else Vector3(0.0, 0.78, float(s_idx) * 1.1)
			fence.add_child(_make_colored_cylinder(0.05, 0.08, 1.56, Color(0.46, 0.37, 0.20), stake_pos))
		fence.add_child(_make_colored_box(Vector3(size.x, 0.12, size.z), Color(0.38, 0.30, 0.16), Vector3(0, 1.15, 0)))
		fence.add_child(_make_colored_box(Vector3(size.x, 0.12, size.z), Color(0.38, 0.30, 0.16), Vector3(0, 0.55, 0)))
		fence.add_child(_make_box_collider(size, Vector3(0, 0.75, 0)))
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

	# Starter spare Flare Gun placed right outside the Beachhead Tent
	var spare_flare := WorldItem.new()
	spare_flare.item_id = "flare_gun"
	spare_flare.ammo_in_mag = 1
	spare_flare.position = active_pos + Vector3(-1.8, 0.45, 3.2)
	add_child(spare_flare)


## Locked Decision Q6.1: Hybrid Forward Camp Relocation!
## - Heavy structures (Tent Frame, Generator, Floodlights, Perimeter Stakes/Sensors, Camp Terminal) transfer via Beacon Redeploy.
## - Moving the Bedroll (Respawn/Rest) and Cryo-Cooler is the player's responsibility! If already packed onto harness,
##   they install cleanly at the new camp; if left unpacked while hiking far from the old camp, they remain behind
##   at the old clearing until packed & retrieved!
func relocate_forward_camp_to(target_node: CampClearingNode, _player_node: Node = null) -> bool:
	if camp == null or target_node == null:
		return false
	var prev_sector: int = active_clearing_sector
	# O12: Moving Forward Camp deeper inland requires >= 1 newly secured Alpha sample!
	if target_node.clearing_sector > prev_sector and GameState.get_total_secured_sample_count() < 1:
		EventBus.radio_voice_line.emit("SYSTEM", "Secure at least 1 Alpha sample before relocating Forward Camp deeper inland.", 4.0)
		return false
	var old_camp_pos: Vector3 = camp.global_position
	var p_ctrl: PlayerController = (_player_node as PlayerController) if (_player_node is PlayerController) else player

	var hiked_away_without_packing: bool = false
	if p_ctrl != null and p_ctrl.global_position.distance_to(old_camp_pos) > 26.0:
		var left_bed := (camp.bedroll != null and camp.bedroll.is_installed and not p_ctrl.loadout.carrying_bedroll)
		var left_cooler := (camp.cryo_cooler != null and camp.cryo_cooler.is_installed and not p_ctrl.loadout.carrying_cooler_unit and not p_ctrl.loadout.carrying_cryo_case)
		if left_bed or left_cooler:
			hiked_away_without_packing = true
			var left_bundle := _create_interactable("left_behind_camp_gear", old_camp_pos + Vector3(0.8, 0.05, 1.2), Vector3(1.1, 0.65, 0.9), Color(0.25, 0.58, 0.68))
			left_bundle.name = "LeftBehindCampGear_%d" % prev_sector
			left_bundle.left_behind_has_bedroll = left_bed
			left_bundle.left_behind_has_cooler = left_cooler
			add_child(left_bundle)
			if left_bed and camp.bedroll != null:
				camp.bedroll.set_installed(false)
			if left_cooler and camp.cryo_cooler != null:
				camp.cryo_cooler.set_installed(false)

	active_clearing_sector = target_node.clearing_sector
	GameState.active_camp_clearing = active_clearing_sector
	camp.global_position = target_node.global_position
	camp.sector_number = active_clearing_sector

	# If player dutifully packed Bedroll / Cryo-Cooler onto harness before relocating, auto-install at new clearing!
	if p_ctrl != null:
		if p_ctrl.loadout.carrying_bedroll and camp.bedroll != null:
			p_ctrl.loadout.carrying_bedroll = false
			camp.bedroll.set_installed(true)
		if p_ctrl.loadout.carrying_cooler_unit and camp.cryo_cooler != null:
			p_ctrl.loadout.carrying_cooler_unit = false
			camp.cryo_cooler.set_installed(true)

	for cn: CampClearingNode in clearing_nodes:
		cn.set_active_camp(cn == target_node)

	if player != null and GameState.bedroll_installed:
		player.camp_spawn_pos = target_node.global_position + Vector3(0.0, 0.08, 0.2)

	# Award Clean Survival Bonus the first time the contractor relocates camp deeper inland with unbroken vials!
	if active_clearing_sector > prev_sector and not GameState.completed_sectors.has(prev_sector):
		GameState.completed_sectors.append(prev_sector)
		if not GameState.vials_shattered_in_current_sector and GameState.lost_species_needing_replacement.is_empty():
			GameState.add_credits(GameState.CLEAN_SURVIVAL_BONUS_CREDITS)
			EventBus.radio_voice_line.emit(
				"VOICE",
				"Forward Camp frame pitched at %s. Clean Survival Bonus (+$%d) credited!%s" % [
					target_node.clearing_name,
					GameState.CLEAN_SURVIVAL_BONUS_CREDITS,
					" WARNING: Bedroll/Cryo-Cooler left at C%d — hike back to retrieve!" % prev_sector if hiked_away_without_packing else ""
				],
				6.0
			)
		else:
			EventBus.radio_voice_line.emit("SYSTEM", "Forward Camp frame redeployed to %s." % target_node.clearing_name, 4.5)
		GameState.vials_shattered_in_current_sector = false
	else:
		var suffix := " (WARNING: Bedroll/Cooler left behind at C%d!)" % prev_sector if hiked_away_without_packing else ""
		EventBus.radio_voice_line.emit("SYSTEM", "Forward Camp redeployed to %s%s" % [target_node.clearing_name, suffix], 4.5)

	AudioDirector.play_cue("camp_relocate", camp.global_position, 0.45)
	return true


func _spawn_player() -> void:
	var player_scene := ResourceLoader.load("res://scenes/actors/player.tscn") as PackedScene
	if player_scene != null:
		player = player_scene.instantiate() as PlayerController
	else:
		player = PlayerController.new()
	var camp_pos: Vector3 = camp.global_position if camp != null else Vector3(0.0, 3.5, 395.0)
	player.position = camp_pos + Vector3(0.0, 0.08, 0.2)
	add_child(player)
	player.camp_spawn_pos = camp_pos + Vector3(0.0, 0.08, 0.2)
	GameState.apply_player_state(player)


func _spawn_all_island_primates() -> void:
	# Act III Emotional Twist: 6 Passive, Wounded, Non-Combatant Apes Huddled inside Heartland Sanctuary Caves!
	var sanc_y := sample_height(0.0, -475.0)
	var wounded_specs: Array[Dictionary] = [
		{"sp": "common_chimpanzee", "pos": Vector3(-5.0, sanc_y, -470.0)},
		{"sp": "bonobo", "pos": Vector3(-3.2, sanc_y, -473.0)},
		{"sp": "bonobo", "pos": Vector3(3.8, sanc_y, -472.0)},
		{"sp": "bornean_orangutan", "pos": Vector3(6.0, sanc_y, -476.0)},
		{"sp": "white_cheeked_gibbon", "pos": Vector3(-1.5, sanc_y, -481.0)},
		{"sp": "western_chimpanzee", "pos": Vector3(1.8, sanc_y, -479.0)},
	]
	for w: Dictionary in wounded_specs:
		_spawn_primate(str(w["sp"]), false, w["pos"], true)

	# Minecraft-Style Player-Bubble Spawner + Earned 3-Clue & Acoustic Alpha Tracking (Locked Q1.1-Q2.3 — zero static Day-1 Alphas!)
	wildlife_director = DynamicWildlifeDirector.new()
	wildlife_director.island_ref = self
	wildlife_director.player_ref = player
	wildlife_director.camp_ref = camp
	wildlife_director.canopy_graph_ref = canopy_graph
	add_child(wildlife_director)
	wildlife_director.initialize_open_world_ecosystem()


func _spawn_primate(sp_id: String, alpha: bool, pos: Vector3, passive_wounded: bool) -> PrimateAgent:
	var ape := PrimateAgent.new()
	ape.species_id = sp_id
	ape.is_alpha = alpha
	ape.is_passive_wounded = passive_wounded
	ape.position = pos
	ape.nest_position = pos
	ape.canopy_graph_ref = canopy_graph
	ape.camp_ref = camp
	add_child(ape)
	return ape


func _on_tier4_arsenal_dropped() -> void:
	if is_inside_tree():
		_spawn_sanitation_squad()


func _spawn_sanitation_squad() -> void:
	if not get_tree().get_nodes_in_group("sanitation_squad").is_empty():
		return
	var lz_y := sample_height(105.0, -405.0)
	for i: int in range(3):
		var merc := SanitationOperative.new()
		merc.name = "SanitationOperative_%d" % i
		merc.position = Vector3(102.0 + float(i) * 4.5, lz_y, -404.0)
		add_child(merc)
	EventBus.radio_voice_line.emit("VOICE", "Aethelgard Sanitation Squad has touched down at the East Caldera LZ to oversee Protocol Clean Sweep.", 5.5)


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

	spectator_inspector = SpectatorInspector.new()
	spectator_inspector.player_ref = player
	spectator_inspector.island_ref = self
	spectator_inspector.weather_ref = weather_controller
	add_child(spectator_inspector)

	var voice_handler := VoiceHandlerDirector.new()
	voice_handler.player_ref = player
	add_child(voice_handler)


## Supplies live world landmark bearings to HUDController's Minimalist Top Compass!
func get_compass_markers() -> Array[Dictionary]:
	var markers: Array[Dictionary] = []
	if camp != null:
		markers.append({"label": "CAMP", "pos": camp.global_position, "color": Color(0.28, 0.95, 0.45)})
	for cn: CampClearingNode in clearing_nodes:
		if not cn.is_active_camp:
			markers.append({"label": "C%d" % cn.clearing_sector, "pos": cn.global_position, "color": Color(0.92, 0.72, 0.25)})
	if wildlife_director != null:
		markers.append_array(wildlife_director.get_tracking_compass_markers())
	for pod: Node in get_tree().get_nodes_in_group("parachute_supply_pods"):
		if pod is Node3D:
			markers.append({"label": "DROP", "pos": (pod as Node3D).global_position, "color": Color(1.0, 0.55, 0.16)})
	for si: Node in get_tree().get_nodes_in_group("sector_interactables"):
		if si is SectorInteractable:
			var s_node := si as SectorInteractable
			if s_node.interactable_type == "death_recovery_pack":
				markers.append({"label": "PACK", "pos": s_node.global_position, "color": Color(1.0, 0.65, 0.14)})
			elif s_node.interactable_type == "dropped_cryo_case":
				markers.append({"label": "CASE", "pos": s_node.global_position, "color": Color(0.22, 0.85, 0.98)})
	if GameState.tier4_arsenal_unlocked or GameState.current_sector == 5:
		markers.append({"label": "CAVES", "pos": Vector3(0.0, 50.0, -475.0), "color": Color(0.95, 0.42, 0.22)})
		if GameState.tier4_arsenal_unlocked:
			markers.append({"label": "RELAY", "pos": Vector3(-105.0, 58.0, -405.0), "color": Color(0.22, 0.9, 0.85)})
			markers.append({"label": "LZ", "pos": Vector3(105.0, 52.0, -405.0), "color": Color(0.9, 0.8, 0.2)})
			markers.append({"label": "ATV", "pos": Vector3(145.0, 42.0, -325.0), "color": Color(0.95, 0.35, 0.2)})
	return markers


func _create_field_log_prop(log_id: String, pos: Vector3, title: String, body: String) -> SectorInteractable:
	var obj := SectorInteractable.new()
	obj.interactable_type = "field_log"
	obj.log_id = log_id
	obj.log_title = title
	obj.log_body = body
	obj.label_override = "[E] Read %s" % title
	obj.position = pos
	# Field crate pedestal + glowing amber tactical datapad
	obj.add_child(_make_colored_box(Vector3(0.85, 0.78, 0.65), Color(0.28, 0.30, 0.24), Vector3(0, 0.39, 0)))
	var pad := _make_colored_box(Vector3(0.42, 0.05, 0.32), Color(0.95, 0.72, 0.20), Vector3(0, 0.81, 0))
	var pmat := (pad.mesh as BoxMesh).material as StandardMaterial3D
	pmat.emission_enabled = true
	pmat.emission = Color(0.85, 0.58, 0.12)
	obj.add_child(pad)
	var gl := OmniLight3D.new()
	gl.position = Vector3(0, 1.15, 0)
	gl.light_color = Color(1.0, 0.76, 0.25)
	gl.light_energy = 1.8
	gl.omni_range = 6.5
	obj.add_child(gl)
	obj.add_child(_make_box_collider(Vector3(1.1, 1.2, 1.1), Vector3(0, 0.6, 0)))
	return obj


func _create_interactable(i_type: String, pos: Vector3, sz: Vector3, col: Color) -> SectorInteractable:
	var obj := SectorInteractable.new()
	obj.interactable_type = i_type
	obj.position = pos
	obj.add_child(_make_box_collider(sz, Vector3(0, sz.y * 0.5, 0)))

	match i_type:
		"dead_alpha_inspection":
			# Slumped ape torso/head/limbs silhouette + glowing bio-hazard extractor injector + spilled field case
			var fur := Color(0.18, 0.15, 0.13)
			var torso := _make_colored_box(Vector3(1.15, 0.48, 0.78), fur, Vector3(-0.1, 0.24, 0.0))
			torso.rotation_degrees = Vector3(8.0, 22.0, -12.0)
			obj.add_child(torso)
			obj.add_child(_make_colored_sphere(Vector3(0.28, 0.26, 0.28), fur.lightened(0.05), Vector3(-0.72, 0.26, 0.16), 8, 5))
			for limb_off: Array in [
				[Vector3(0.22, 0.14, 0.48), Vector3(0.0, 28.0, 72.0)],
				[Vector3(-0.35, 0.14, -0.45), Vector3(0.0, -18.0, -68.0)],
				[Vector3(0.55, 0.14, -0.22), Vector3(14.0, 10.0, 82.0)],
			]:
				var lm := _make_colored_cylinder(0.11, 0.13, 0.72, fur, limb_off[0])
				lm.rotation_degrees = limb_off[1]
				obj.add_child(lm)
			var blood_pool := _make_colored_cylinder(0.65, 0.72, 0.04, Color(0.45, 0.05, 0.05), Vector3(-0.15, 0.02, 0.08))
			obj.add_child(blood_pool)
			# Glowing neurotoxin Sample Extractor injector
			var inj := _make_colored_cylinder(0.055, 0.055, 0.56, Color(0.16, 0.92, 0.76), Vector3(-0.22, 0.52, -0.05))
			inj.rotation_degrees = Vector3(16.0, 0.0, -32.0)
			var inj_mat := StandardMaterial3D.new()
			inj_mat.albedo_color = Color(0.16, 0.92, 0.76)
			inj_mat.emission_enabled = true
			inj_mat.emission = Color(0.12, 0.88, 0.72)
			inj_mat.emission_energy_multiplier = 2.0
			(inj.mesh as CylinderMesh).material = inj_mat
			obj.add_child(inj)
			# Spilled field sample case + loose vials
			var fcase := _make_colored_box(Vector3(0.54, 0.16, 0.38), Color(0.68, 0.58, 0.16), Vector3(0.62, 0.08, 0.45))
			fcase.rotation_degrees.y = -24.0
			obj.add_child(fcase)
			for vx: float in [0.48, 0.74]:
				var vial := _make_colored_cylinder(0.035, 0.035, 0.18, Color(0.88, 0.22, 0.24), Vector3(vx, 0.04, 0.72))
				vial.rotation_degrees = Vector3(90.0, vx * 40.0, 0.0)
				obj.add_child(vial)

		"clean_sweep_nest":
			# Rocky cave alcove + rolled gauze bandages + wooden supply crates
			var rock := Color(0.19, 0.18, 0.20)
			for rspec: Array in [
				[Vector3(3.8, 1.8, 1.1), Vector3(0.0, 0.9, -1.1), Vector3(8.0, 0.0, 0.0)],
				[Vector3(1.1, 1.5, 2.6), Vector3(-1.6, 0.75, -0.1), Vector3(0.0, 14.0, -10.0)],
				[Vector3(1.1, 1.4, 2.5), Vector3(1.6, 0.7, 0.0), Vector3(0.0, -12.0, 10.0)],
			]:
				var rm := _make_colored_box(rspec[0], rock, rspec[1])
				rm.rotation_degrees = rspec[2]
				obj.add_child(rm)
			# Rolled gauze bandages & blood-stained med cloth
			var cloth := _make_colored_box(Vector3(1.5, 0.08, 1.2), Color(0.76, 0.74, 0.68), Vector3(-0.2, 0.04, 0.25))
			obj.add_child(cloth)
			for gz: Array in [
				[Vector3(-0.65, 0.16, 0.45), Vector3(90.0, 18.0, 0.0)],
				[Vector3(-0.35, 0.16, 0.62), Vector3(90.0, -25.0, 0.0)],
				[Vector3(-0.48, 0.34, 0.52), Vector3(90.0, 42.0, 0.0)],
			]:
				var roll := _make_colored_cylinder(0.11, 0.11, 0.24, Color(0.92, 0.90, 0.86), gz[0])
				roll.rotation_degrees = gz[1]
				obj.add_child(roll)
			# Wooden supply crates
			obj.add_child(_make_colored_box(Vector3(0.95, 0.72, 0.85), Color(0.44, 0.31, 0.18), Vector3(0.85, 0.36, 0.25)))
			var crate_top := _make_colored_box(Vector3(0.68, 0.52, 0.65), Color(0.50, 0.36, 0.21), Vector3(0.75, 0.98, 0.15))
			crate_top.rotation_degrees.y = 18.0
			obj.add_child(crate_top)

		"extraction_chopper":
			# Multi-part Aethelgard helicopter: fuselage, cockpit glass, landing skids, tail boom + tail rotor, 4-blade main rotor hub
			var body_col := Color(0.22, 0.28, 0.34)
			var trim_col := Color(0.78, 0.56, 0.14)
			var glass_col := Color(0.10, 0.22, 0.30)
			var dark_metal := Color(0.14, 0.15, 0.17)
			# Landing skids + cross struts
			for sx: float in [-1.15, 1.15]:
				var skid := _make_colored_cylinder(0.08, 0.08, 4.6, dark_metal, Vector3(sx, 0.12, 0.2))
				skid.rotation_degrees.x = 90.0
				obj.add_child(skid)
				for sz_strut: float in [-0.95, 1.05]:
					var strut := _make_colored_cylinder(0.06, 0.06, 0.68, dark_metal, Vector3(sx * 0.82, 0.40, sz_strut))
					strut.rotation_degrees.z = -24.0 * signf(sx)
					obj.add_child(strut)
			# Main fuselage + nose + upper turbine cowling
			obj.add_child(_make_colored_box(Vector3(2.05, 1.48, 4.2), body_col, Vector3(0.0, 1.40, 0.0)))
			obj.add_child(_make_colored_box(Vector3(2.12, 0.22, 3.8), trim_col, Vector3(0.0, 1.25, 0.0)))
			var nose := _make_colored_box(Vector3(1.80, 1.18, 1.45), body_col, Vector3(0.0, 1.22, -2.55))
			nose.rotation_degrees.x = 18.0
			obj.add_child(nose)
			# Tinted cockpit canopy glass
			var glass := _make_colored_box(Vector3(1.72, 0.78, 1.32), glass_col, Vector3(0.0, 1.56, -2.18))
			glass.rotation_degrees.x = 24.0
			var g_mat := StandardMaterial3D.new()
			g_mat.albedo_color = glass_col
			g_mat.roughness = 0.15
			g_mat.metallic = 0.65
			(glass.mesh as BoxMesh).material = g_mat
			obj.add_child(glass)
			# Upper turbine housing & exhausts
			obj.add_child(_make_colored_box(Vector3(1.25, 0.58, 2.3), dark_metal, Vector3(0.0, 2.35, 0.25)))
			# Tail boom + vertical stabilizer + tail rotor
			obj.add_child(_make_colored_box(Vector3(0.46, 0.48, 4.4), body_col, Vector3(0.0, 1.65, 4.1)))
			var fin := _make_colored_box(Vector3(0.14, 1.45, 0.85), trim_col, Vector3(0.0, 2.35, 6.0))
			fin.rotation_degrees.x = -18.0
			obj.add_child(fin)
			obj.add_child(_make_colored_box(Vector3(0.08, 1.25, 0.16), dark_metal, Vector3(0.28, 2.25, 6.1)))
			obj.add_child(_make_colored_box(Vector3(0.08, 0.16, 1.25), dark_metal, Vector3(0.28, 2.25, 6.1)))
			# 4-blade main rotor hub + blades
			obj.add_child(_make_colored_cylinder(0.18, 0.22, 0.65, dark_metal, Vector3(0.0, 2.82, 0.1)))
			for blade_ang: float in [20.0, 110.0]:
				var blade := _make_colored_box(Vector3(7.6, 0.06, 0.34), dark_metal, Vector3(0.0, 3.06, 0.1))
				blade.rotation_degrees.y = blade_ang
				obj.add_child(blade)

		"burning_atv":
			# 4 rugged tires + tubular chassis frame + handlebars + roll-cage + glowing engine ember + rising smoke column
			var rubber := Color(0.10, 0.10, 0.11)
			var frame_col := Color(0.28, 0.22, 0.16)
			for w_pos: Vector3 in [
				Vector3(-0.95, 0.42, -1.15), Vector3(0.95, 0.42, -1.15),
				Vector3(-0.95, 0.42, 1.15), Vector3(0.95, 0.42, 1.15),
			]:
				var tire := _make_colored_cylinder(0.42, 0.42, 0.34, rubber, w_pos)
				tire.rotation_degrees.z = 90.0
				obj.add_child(tire)
			obj.add_child(_make_colored_box(Vector3(1.25, 0.42, 2.85), frame_col, Vector3(0.0, 0.66, 0.0)))
			obj.add_child(_make_colored_box(Vector3(0.75, 0.22, 1.05), Color(0.18, 0.18, 0.18), Vector3(0.0, 0.96, 0.35)))
			# Handlebars
			obj.add_child(_make_colored_cylinder(0.04, 0.05, 0.55, Color(0.22, 0.22, 0.24), Vector3(0.0, 1.12, -0.82)))
			var hbar := _make_colored_cylinder(0.035, 0.035, 1.05, Color(0.22, 0.22, 0.24), Vector3(0.0, 1.36, -0.82))
			hbar.rotation_degrees.z = 90.0
			obj.add_child(hbar)
			# Roll-cage tubes
			for side_x: float in [-0.58, 0.58]:
				for z_post: float in [-0.55, 0.95]:
					obj.add_child(_make_colored_cylinder(0.04, 0.04, 0.92, frame_col.darkened(0.2), Vector3(side_x, 1.28, z_post)))
				var top_bar := _make_colored_cylinder(0.04, 0.04, 1.56, frame_col.darkened(0.2), Vector3(side_x, 1.72, 0.20))
				top_bar.rotation_degrees.x = 90.0
				obj.add_child(top_bar)
			var cross_bar := _make_colored_cylinder(0.04, 0.04, 1.18, frame_col.darkened(0.2), Vector3(0.0, 1.72, 0.95))
			cross_bar.rotation_degrees.z = 90.0
			obj.add_child(cross_bar)
			# Glowing engine ember + rising smoke column
			var ember := _make_colored_box(Vector3(0.68, 0.36, 0.72), Color(0.98, 0.36, 0.08), Vector3(0.0, 0.94, -0.58))
			var em_mat := StandardMaterial3D.new()
			em_mat.albedo_color = Color(0.98, 0.36, 0.08)
			em_mat.emission_enabled = true
			em_mat.emission = Color(1.0, 0.42, 0.08)
			em_mat.emission_energy_multiplier = 2.6
			(ember.mesh as BoxMesh).material = em_mat
			obj.add_child(ember)
			var smoke_mi := MeshInstance3D.new()
			var sm_cyl := CylinderMesh.new()
			sm_cyl.top_radius = 1.05
			sm_cyl.bottom_radius = 0.28
			sm_cyl.height = 6.5
			var sm_mat := StandardMaterial3D.new()
			sm_mat.albedo_color = Color(0.18, 0.16, 0.15, 0.48)
			sm_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			sm_cyl.material = sm_mat
			smoke_mi.mesh = sm_cyl
			smoke_mi.position = Vector3(0.0, 4.1, -0.55)
			smoke_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			obj.add_child(smoke_mi)

		"lz_ambush_crates":
			# Stacked Aethelgard bio-hazard crates + tripwire stakes + rigged explosive canister
			var haz_yellow := Color(0.84, 0.68, 0.14)
			var olive := Color(0.24, 0.28, 0.20)
			obj.add_child(_make_colored_box(Vector3(1.25, 0.85, 1.05), haz_yellow, Vector3(-0.45, 0.425, 0.0)))
			var c2 := _make_colored_box(Vector3(1.10, 0.78, 0.95), olive, Vector3(0.85, 0.39, -0.15))
			c2.rotation_degrees.y = 14.0
			obj.add_child(c2)
			var c3 := _make_colored_box(Vector3(0.88, 0.62, 0.82), haz_yellow.darkened(0.12), Vector3(-0.22, 1.16, 0.05))
			c3.rotation_degrees.y = -18.0
			obj.add_child(c3)
			# Tripwire stakes + wire
			for st_x: float in [-1.55, 1.65]:
				obj.add_child(_make_colored_cylinder(0.04, 0.05, 0.75, Color(0.32, 0.24, 0.16), Vector3(st_x, 0.375, 0.95)))
			obj.add_child(_make_colored_box(Vector3(3.2, 0.02, 0.02), Color(0.85, 0.85, 0.85), Vector3(0.05, 0.42, 0.95)))
			# Rigged explosive canister
			var can := _make_colored_cylinder(0.18, 0.18, 0.64, Color(0.78, 0.16, 0.14), Vector3(0.25, 0.32, 0.68))
			obj.add_child(can)
			var led := _make_colored_box(Vector3(0.10, 0.08, 0.10), Color(1.0, 0.32, 0.10), Vector3(0.25, 0.68, 0.68))
			var lmat := StandardMaterial3D.new()
			lmat.albedo_color = Color(1.0, 0.32, 0.10)
			lmat.emission_enabled = true
			lmat.emission = Color(1.0, 0.28, 0.08)
			lmat.emission_energy_multiplier = 2.4
			(led.mesh as BoxMesh).material = lmat
			obj.add_child(led)

		_:
			obj.add_child(_make_colored_box(sz, col, Vector3(0, sz.y * 0.5, 0)))

	return obj


func _make_colored_box(sz: Vector3, col: Color, offset: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = sz
	b.material = _get_shared_mat(col, 0.88)
	mi.mesh = b
	mi.position = offset
	return mi


func _make_cylinder_collider(r: float, h: float, offset: Vector3) -> CollisionShape3D:
	var c := CollisionShape3D.new()
	var s := CylinderShape3D.new()
	s.radius = r
	s.height = h
	c.shape = s
	c.position = offset
	return c


func _register_obstacle_collider(pos: Vector3, radius: float, height: float, is_box: bool) -> void:
	var ck := Vector2i(int(floor(pos.x / 32.0)), int(floor(pos.z / 32.0)))
	if not _obstacle_chunks.has(ck):
		_obstacle_chunks[ck] = []
	(_obstacle_chunks[ck] as Array).append({"pos": pos, "radius": radius, "height": height, "is_box": is_box})


func _step_obstacle_collider_streaming(delta: float) -> void:
	_obs_stream_timer += delta
	if _obs_stream_timer < 0.30:
		return
	_obs_stream_timer = 0.0
	var focus := player.global_position if player != null else Vector3(0.0, 3.5, 395.0)
	var ck := Vector2i(int(floor(focus.x / 32.0)), int(floor(focus.z / 32.0)))
	if ck == _last_obs_chunk:
		return
	_last_obs_chunk = ck
	var needed: Dictionary = {}
	for dz: int in range(-2, 3):
		for dx: int in range(-2, 3):
			var k := Vector2i(ck.x + dx, ck.y + dz)
			needed[k] = true
			if not _loaded_obstacle_bodies.has(k) and _obstacle_chunks.has(k):
				var body := StaticBody3D.new()
				body.name = "ObstacleChunk_%d_%d" % [k.x, k.y]
				body.collision_layer = 1
				for item: Dictionary in _obstacle_chunks[k]:
					var coll := CollisionShape3D.new()
					if bool(item.get("is_box", false)):
						var sp := SphereShape3D.new()
						sp.radius = float(item["radius"])
						coll.shape = sp
					else:
						var cy := CylinderShape3D.new()
						cy.radius = float(item["radius"])
						cy.height = float(item["height"])
						coll.shape = cy
					coll.position = item["pos"]
					body.add_child(coll)
				add_child(body)
				_loaded_obstacle_bodies[k] = body
	for old_k: Variant in _loaded_obstacle_bodies.keys():
		if not needed.has(old_k):
			var b_old: Node = _loaded_obstacle_bodies[old_k]
			_loaded_obstacle_bodies.erase(old_k)
			if is_instance_valid(b_old):
				b_old.queue_free()


func _make_box_collider(sz: Vector3, offset: Vector3) -> CollisionShape3D:
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = sz
	c.shape = s
	c.position = offset
	return c
