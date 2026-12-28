class_name PelagusIslandBuilder
extends Node3D

## CANOPY — Pelagus 2.0 Seamless 3.0 km x 3.0 km Volcanic Tropical Archipelago Builder (Godot 4.7.2 Forward+ / Jolt).
## - Asymmetric tectonic volcanic landmass + wadeable Southeast Sandbar Causeway -> Offshore Reef Islet.
## - Towering 226m Mt. Pelagus Active Stratovolcano (island-wide smoke plume + open molten lava channels + basalt bridges + `lava_hazard_mask`).
## - Connected Source-to-Sea Watersheds: East Karst River & 36m Two-Tiered Waterfall + West Gorge River -> Hydro-Dam Reservoir -> Mangrove Delta.
## - 7-Species Blender 4.5 `.glb` Multi-Strata Tropical Rainforest + 11,500-instance Full-Island Distant Canopy Carpet (zero bald dirt from F4!).
## - Sculpted Geological Cliff Escarpments, Sea-Arches, Angular Planar Outcrops & Cliff-Embedded Caves (zero BoxMesh bricks or orange-striped spheres!).
## - 7 Forward Camp Clearing Nodes (`[C1]-[C7]`), 5 Steel Survey Ziplines, 6 Overgrown Crysis Micro-Sites, and Ambient Tropical Micro-Life.

const ISLAND_HALF_SIZE: float = 1500.0
const GEOLOGY_HEIGHT_MIN: float = -40.0
const GEOLOGY_HEIGHT_SPAN: float = 300.0
const MARSH_WATER_Y: float = 2.75
const MARSH_CENTER := Vector2(-225.0, 75.0)
const MARSH_HALF_EXTENT: float = 125.0
const WATERFALL_PLUNGE_WATER_Y: float = 11.15
const AI_ACTIVE_RADIUS_M: float = 195.0

const CLEARING_SPECS: Array[Dictionary] = [
	{"index": 1, "sector": 1, "name": "Crescent Lagoon Beachhead", "pos": Vector3(0.0, 3.6, 395.0)},
	{"index": 2, "sector": 2, "name": "Bravo Hydro-Dam Overlook", "pos": Vector3(-150.0, 5.0, 135.0)},
	{"index": 3, "sector": 3, "name": "Banyan Waterfall Terrace", "pos": Vector3(145.0, 14.5, -5.0)},
	{"index": 4, "sector": 4, "name": "Cloud-Bamboo Chasm Overlook", "pos": Vector3(-65.0, 38.0, -210.0)},
	{"index": 5, "sector": 5, "name": "Caldera Magma Pass", "pos": Vector3(0.0, 56.0, -345.0)},
	{"index": 6, "sector": 1, "name": "Offshore Reef Islet Bluff", "pos": Vector3(875.0, 11.5, 605.0)},
	{"index": 7, "sector": 3, "name": "Eastern Karst Sea-Cliff Outpost", "pos": Vector3(615.0, 36.0, 235.0)},
]

const LANDMARK_PADS: Array[Dictionary] = [
	{"pos": Vector3(210.0, 16.0, -55.0), "r_flat": 19.0, "r_blend": 18.0},   # Limestone Cave
	{"pos": Vector3(0.0, 58.0, -475.0), "r_flat": 21.0, "r_blend": 16.0},    # Heartland Sanctuary Cave
	{"pos": Vector3(105.0, 62.0, -405.0), "r_flat": 17.0, "r_blend": 16.0},  # East Caldera LZ
	{"pos": Vector3(-105.0, 70.0, -405.0), "r_flat": 13.0, "r_blend": 14.0}, # West Satellite Relay Ridge
	{"pos": Vector3(42.0, 4.8, 330.0), "r_flat": 10.0, "r_blend": 12.0},     # Survey Bunker
	{"pos": Vector3(-240.0, 4.2, 55.0), "r_flat": 10.0, "r_blend": 11.0},    # Marsh Containment Watchtower
	{"pos": Vector3(785.0, 2.2, 565.0), "r_flat": 12.0, "r_blend": 14.0},    # Offshore Islet Marine Dock
	{"pos": Vector3(955.0, 26.0, 650.0), "r_flat": 10.0, "r_blend": 14.0},   # Offshore Islet Cliff Beacon
]

static var _geol_loaded: bool = false
static var _geol_w: int = 0
static var _geol_h: int = 0
static var _geol_bytes: PackedByteArray = PackedByteArray()
static var _geol_tex: ImageTexture = null
static var _splat_tex: ImageTexture = null
static var _canopy_density_img: Image = null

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
var sky_material: ShaderMaterial = null
var _fog_volumes: Array[FogVolume] = []
var _current_adj_brightness: float = 1.0
var _current_adj_contrast: float = 1.08
var _current_adj_saturation: float = 1.06
var _current_sub_biome: int = 1
var _discovered_sub_biomes: Dictionary = {1: true}
var weather_controller: WeatherController = null
var foliage_streamer: JungleFoliageStreamer = null
var spectator_inspector: SpectatorInspector = null
var rope_bridge: RopeBridgeController = null
var wildlife_director: DynamicWildlifeDirector = null
var ambient_life: AmbientTropicalLife = null
var survey_ziplines: Array[SurveyZipline] = []

var clearing_nodes: Array[CampClearingNode] = []
var active_clearing_index: int = 1
var active_clearing_sector: int = 1
var _discovered_regions: Dictionary = {1: true}
var _hibernation_timer: float = 0.0
var _obs_stream_timer: float = 0.0
var _obstacle_chunks: Dictionary = {}
var _loaded_obstacle_bodies: Dictionary = {}
var _last_obs_chunk := Vector2i(99999, 99999)
var _current_fog_density: float = 0.0022
var _current_bg_color: Color = Color(0.14, 0.25, 0.23)
var _shared_mats: Dictionary = {}

# Tactile Stylized-PBR & Pelagus 2.0 Geological/Botanical Material Library
var _cam_attrs: CameraAttributesPractical = null
var _refl_probe: ReflectionProbe = null
var _terrain_pbr_mat: ShaderMaterial = null
var _ocean_gerstner_mat: ShaderMaterial = null
var _marsh_water_mat: ShaderMaterial = null
var _river_flow_mat: ShaderMaterial = null
var _waterfall_mat: ShaderMaterial = null
var _lava_flow_mat: ShaderMaterial = null
var _geol_cliff_mat: ShaderMaterial = null
var _cave_rock_floor_mat: ShaderMaterial = null
var _volc_cliff_mat: ShaderMaterial = null
var _sanc_rock_floor_mat: ShaderMaterial = null
var _ruin_concrete_mat: ShaderMaterial = null
var _ruin_rebar_mat: ShaderMaterial = null
var _basalt_rock_mat: ShaderMaterial = null
var _bark_pbr_mat: ShaderMaterial = null
var _palm_bark_mat: Material = null
var _bamboo_culm_mat: Material = null
var _tent_cloth_mat: ShaderMaterial = null
var _canopy_leaf_mat: ShaderMaterial = null
var _palm_frond_mat: ShaderMaterial = null
var _banana_leaf_mat: ShaderMaterial = null
var _bamboo_leaf_mat: ShaderMaterial = null
var _fern_frond_mat: ShaderMaterial = null
var _liana_vine_mat: ShaderMaterial = null
var _distant_canopy_mat: ShaderMaterial = null
var _vm_pole_mat: ShaderMaterial = null

var _pollen_particles: CPUParticles3D = null
var _steam_particles: CPUParticles3D = null
var _ash_particles: CPUParticles3D = null
var _leaf_shower_particles: CPUParticles3D = null
var _sanctuary_sunbeam: MeshInstance3D = null
var _current_fog_begin: float = 42.0
var _current_fog_end: float = 340.0
var _trail_ecology_sites: Array[Dictionary] = []
var _trail_ecology_timer: float = 0.0
var _act3_gated_props: Array[Node3D] = []

var _golden_capture_dir: String = ""
var _golden_capture_mode: String = "both"
var _golden_capture_active: bool = false
var _golden_capture_step: int = 0
var _golden_capture_wait: int = 0
var _golden_cam: Camera3D = null
var _golden_pass_idx: int = 0
var _build_time_ms: int = 0
var _perf_probe_active: bool = false
var _perf_frame_samples_ms: Array[float] = []
var _last_frame_usec: int = 0


static func _ensure_geology_loaded() -> void:
	if _geol_loaded:
		return
	_geol_loaded = true
	var g_abs := ProjectSettings.globalize_path("res://assets/terrain/pelagus_geology_data.png")
	var img := Image.load_from_file(g_abs)
	if img != null and not img.is_empty():
		if img.get_format() != Image.FORMAT_RGBA8:
			img.convert(Image.FORMAT_RGBA8)
		_geol_w = img.get_width()
		_geol_h = img.get_height()
		_geol_bytes = img.get_data()
		if not DisplayServer.get_name().to_lower().contains("headless"):
			_geol_tex = ImageTexture.create_from_image(img)

	if not DisplayServer.get_name().to_lower().contains("headless"):
		var s_abs := ProjectSettings.globalize_path("res://assets/terrain/pelagus_biome_splat.png")
		var simg := Image.load_from_file(s_abs)
		if simg != null and not simg.is_empty():
			_splat_tex = ImageTexture.create_from_image(simg)

	var c_abs := ProjectSettings.globalize_path("res://assets/terrain/pelagus_canopy_density.png")
	var cimg := Image.load_from_file(c_abs)
	if cimg != null and not cimg.is_empty():
		if cimg.get_format() != Image.FORMAT_RGBA8:
			cimg.convert(Image.FORMAT_RGBA8)
		_canopy_density_img = cimg


static func _sample_geol_pixel_height(ix: int, iz: int) -> float:
	var idx: int = (iz * _geol_w + ix) * 4
	var hi: int = _geol_bytes[idx]
	var lo: int = _geol_bytes[idx + 1]
	return (float(hi * 256 + lo) / 65535.0) * GEOLOGY_HEIGHT_SPAN + GEOLOGY_HEIGHT_MIN


static func _sample_geol_channel(x: float, z: float, channel_offset: int) -> float:
	_ensure_geology_loaded()
	if _geol_w <= 1:
		return 0.0
	var u: float = clampf((x + ISLAND_HALF_SIZE) / (2.0 * ISLAND_HALF_SIZE), 0.0, 1.0) * float(_geol_w - 1)
	var v: float = clampf((z + ISLAND_HALF_SIZE) / (2.0 * ISLAND_HALF_SIZE), 0.0, 1.0) * float(_geol_h - 1)
	var x0: int = clampi(int(floor(u)), 0, _geol_w - 1)
	var z0: int = clampi(int(floor(v)), 0, _geol_h - 1)
	var x1: int = mini(x0 + 1, _geol_w - 1)
	var z1: int = mini(z0 + 1, _geol_h - 1)
	var fx: float = u - float(x0)
	var fz: float = v - float(z0)
	var c00: float = float(_geol_bytes[(z0 * _geol_w + x0) * 4 + channel_offset]) / 255.0
	var c10: float = float(_geol_bytes[(z0 * _geol_w + x1) * 4 + channel_offset]) / 255.0
	var c01: float = float(_geol_bytes[(z1 * _geol_w + x0) * 4 + channel_offset]) / 255.0
	var c11: float = float(_geol_bytes[(z1 * _geol_w + x1) * 4 + channel_offset]) / 255.0
	return lerpf(lerpf(c00, c10, fx), lerpf(c01, c11, fx), fz)


## O(1) bit-exact bilinear height lookup across the 3.0 km x 3.0 km Pelagus 2.0 Volcanic Archipelago!
static func sample_height(x: float, z: float) -> float:
	_ensure_geology_loaded()
	var h: float = -28.0
	if _geol_w > 1:
		var u: float = clampf((x + ISLAND_HALF_SIZE) / (2.0 * ISLAND_HALF_SIZE), 0.0, 1.0) * float(_geol_w - 1)
		var v: float = clampf((z + ISLAND_HALF_SIZE) / (2.0 * ISLAND_HALF_SIZE), 0.0, 1.0) * float(_geol_h - 1)
		var x0: int = clampi(int(floor(u)), 0, _geol_w - 1)
		var z0: int = clampi(int(floor(v)), 0, _geol_h - 1)
		var x1: int = mini(x0 + 1, _geol_w - 1)
		var z1: int = mini(z0 + 1, _geol_h - 1)
		var fx: float = u - float(x0)
		var fz: float = v - float(z0)
		var h00 := _sample_geol_pixel_height(x0, z0)
		var h10 := _sample_geol_pixel_height(x1, z0)
		var h01 := _sample_geol_pixel_height(x0, z1)
		var h11 := _sample_geol_pixel_height(x1, z1)
		h = lerpf(lerpf(h00, h10, fx), lerpf(h01, h11, fx), fz)

	# Sub-millimeter flat guarantee inside the 18m interior of all 7 Clearings & Landmark Pads!
	for spec: Dictionary in CLEARING_SPECS:
		var cp: Vector3 = spec["pos"]
		var d: float = Vector2(x - cp.x, z - cp.z).length()
		if d < 18.0:
			return cp.y
	return h


## Returns 0.0..1.0 volcanic magma intensity (`>=0.56` inside open molten lava channels/pool, `0.18..0.50` smoldering halo).
static func get_lava_intensity_at(x: float, z: float) -> float:
	if z > -280.0:
		return 0.0
	return _sample_geol_channel(x, z, 2)


## Returns 0.0..1.0 inland river / waterfall plunge pool / marsh reservoir mask.
static func get_inland_water_mask_at(x: float, z: float) -> float:
	return _sample_geol_channel(x, z, 3)


## Returns which biome region (1..5 core Story Sectors) owns `(x, z)` for Act I-III progression.
static func get_biome_at_position(pos: Vector3) -> int:
	if pos.z <= -310.0:
		return 5 # Mt. Pelagus Active Stratovolcano, Magma Caldera & Heartland Caves
	if pos.z <= -135.0 and pos.x <= 250.0:
		return 4 # Serrated Cloud-Bamboo Highlands & Chasm Rope Bridge
	if pos.x <= -55.0 and pos.z <= 265.0:
		return 2 # Flooded Hydro-Dam Reservoir & Western Tidal Mangrove Delta
	if pos.z <= 275.0 and not (pos.x > 660.0 and pos.z > 430.0):
		return 3 # Banyan Cathedral Rainforest, 36m Waterfall & Eastern Karst Sea-Cliffs
	return 1 # Crescent Coconut-Palm Bay, Coral Lagoon & Southeast Offshore Reef Islet


## Pelagus 2.0 8-Zone Ecological Sub-Biome ID (User Decision #1: promotes Mangrove Delta, Karst Coast & Offshore Islet!):
##   1=Crescent Palm Bay, 2=Hydro-Dam Reservoir, 3=Banyan Waterfall Valley, 4=Cloud-Bamboo Highlands,
##   5=Mt. Pelagus Volcano/Caldera, 6=Western Mangrove Delta, 7=Eastern Karst Coast, 8=SE Offshore Reef Islet.
static func get_sub_biome_id(pos: Vector3) -> int:
	if pos.x >= 680.0 and pos.z >= 410.0:
		return 8 # SE Offshore Reef Islet
	if pos.z <= -310.0:
		return 5 # Mt. Pelagus Stratovolcano & Caldera
	if pos.z <= -135.0 and pos.x <= 250.0:
		return 4 # Cloud-Bamboo Highlands & Gorge
	if pos.x <= -385.0 and pos.z > -135.0 and pos.z <= 340.0:
		return 6 # Western Tidal Mangrove Delta
	if pos.x >= 380.0 and pos.z > -310.0 and pos.z < 420.0:
		return 7 # Eastern Karst Sea-Cliff Coast
	return get_biome_at_position(pos)


static func get_sub_biome_name(sub_id: int) -> String:
	match sub_id:
		1: return "Crescent Palm Bay"
		2: return "Flooded Hydro-Dam Reservoir"
		3: return "Banyan Cathedral Valley"
		4: return "Cloud-Bamboo Highlands"
		5: return "Mt. Pelagus Caldera"
		6: return "Western Mangrove Delta"
		7: return "Eastern Karst Sea-Cliffs"
		8: return "Offshore Reef Islet"
	return "Pelagus Archipelago"


static func get_neighbor_border_biome(pos: Vector3) -> int:
	var primary := get_biome_at_position(pos)
	for offset: Vector3 in [Vector3(36, 0, 0), Vector3(-36, 0, 0), Vector3(0, 0, 36), Vector3(0, 0, -36)]:
		var nb := get_biome_at_position(pos + offset)
		if nb != primary:
			return nb
	return primary


## Single source of truth for the Sector 2 Flooded Hydro-Dam Reservoir (`MarshFloodWater` visual mesh + physics water depth + player wading).
static func is_in_marsh_reservoir(x: float, z: float) -> bool:
	if absf(x - MARSH_CENTER.x) > MARSH_HALF_EXTENT or absf(z - MARSH_CENTER.y) > MARSH_HALF_EXTENT:
		return false
	var gh := sample_height(x, z)
	return gh < MARSH_WATER_Y and gh > -0.25


## Returns exact water surface elevation at `(x, z)`, or `-999.0` if dry land.
static func get_water_surface_y_at(x: float, z: float) -> float:
	var gh := sample_height(x, z)
	# 1) Sector 2 Flooded Hydro-Dam Reservoir (single shared bounds with MarshFloodWater visual mesh!)
	if is_in_marsh_reservoir(x, z):
		return MARSH_WATER_Y
	# 2) Sector 3 East Karst 36m Waterfall Emerald Plunge Pool (`(302, -62)`)
	if Vector2(x - 302.0, z + 62.0).length() <= 24.0:
		if gh < WATERFALL_PLUNGE_WATER_Y:
			return WATERFALL_PLUNGE_WATER_Y
	# 3) Pacific Ocean, Crescent Coral Lagoon, Western Estuary Mouth & Wadeable SE Sandbar Causeway (`y = 0.0`)
	if gh < 0.05:
		return 0.0
	# 4) Flowing Highland-to-Sea Rivers
	var inland_w := get_inland_water_mask_at(x, z)
	if inland_w > 0.45 and z > -275.0:
		return gh + 0.36 * inland_w
	return -999.0


## Returns real water submersion depth (`water_surface_y - ground_y`, `>= 0.0`) at `(x, z)`.
static func get_water_depth_at(x: float, z: float) -> float:
	var wy := get_water_surface_y_at(x, z)
	if wy <= -900.0:
		return 0.0
	var gy := sample_height(x, z)
	return maxf(0.0, wy - gy)


func _get_shared_mat(col: Color, rough: float = 0.88) -> StandardMaterial3D:
	var key := "%s_%.2f" % [col.to_html(), rough]
	if _shared_mats.has(key):
		return _shared_mats[key] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	_shared_mats[key] = m
	return m


func _ready() -> void:
	var _t_build0 := Time.get_ticks_msec()
	_ensure_geology_loaded()
	_parse_golden_capture_cli()
	active_clearing_index = clampi(GameState.active_camp_clearing, 1, CLEARING_SPECS.size())
	active_clearing_sector = int(CLEARING_SPECS[active_clearing_index - 1]["sector"])
	GameState.current_sector = active_clearing_sector

	_init_island_pbr_materials()
	_build_environment_and_lighting()
	_build_seamless_terrain()
	_build_perimeter_waters()
	_build_rivers_waterfall_volcano_and_lava()
	_build_sculpted_geological_cliffs_and_arches()
	_build_dense_jungle_multimeshes_and_canopy()
	_build_biome_landmarks()
	_build_survey_ziplines_and_crysis_micro_sites()
	_build_ecological_trail_storytelling()
	_build_clearing_nodes_and_forward_camp()
	_build_ambient_tropical_life()
	_spawn_player()
	_step_obstacle_collider_streaming(0.35)
	_spawn_all_island_primates()
	_setup_directors_and_hud()
	_sync_act3_spoiler_gate()
	_build_time_ms = Time.get_ticks_msec() - _t_build0
	if _perf_probe_active:
		print("[PERF-PROBE] build_ms=%d nodes=%d mm_instances=%d obstacle_entries=%d" % [_build_time_ms, get_tree().get_node_count(), _count_multimesh_instances(), _count_obstacle_entries()])

	if GameState.tier4_arsenal_unlocked:
		_spawn_sanitation_squad()
		_trigger_broken_hope_sanctuary_state()
	else:
		EventBus.tier4_arsenal_dropped.connect(_on_tier4_arsenal_dropped)

	if _golden_capture_active:
		_begin_golden_capture_mode()
		return

	if GameState.get_total_secured_sample_count() == 0 and GameState.active_camp_clearing == 1 and GameState.read_field_logs.is_empty():
		EventBus.radio_voice_line.emit(
			"VOICE",
			"Welcome to Pelagus Sanctuary Archipelago. Crescent Lagoon Beachhead established—Mt. Pelagus smokes to the north across 3 kilometers of untamed rainforest. Track Alpha signatures and relocate your Forward Camp as you push inland.",
			8.0
		)


func _physics_process(delta: float) -> void:
	_update_biome_atmosphere_and_region(delta)
	_step_obstacle_collider_streaming(delta)
	_trail_ecology_timer += delta
	if _trail_ecology_timer >= 1.25:
		_trail_ecology_timer = 0.0
		_update_ecological_trail_props()
		_sync_act3_spoiler_gate()
	_hibernation_timer += delta
	if _hibernation_timer >= 0.45:
		_hibernation_timer = 0.0
		_update_primate_distance_streaming()


func _process(_delta: float) -> void:
	if _golden_capture_active:
		_step_golden_capture_frames()


func _update_biome_atmosphere_and_region(delta: float) -> void:
	var day_f: float = GameState.get_daylight_factor()
	var twi_f: float = GameState.get_twilight_factor()
	var dark_f: float = GameState.get_darkness_factor()
	var moon_id: String = GameState.get_moon_phase_id()
	var moon_mult: float = GameState.get_moon_light_energy_multiplier()
	var sanc_pos := Vector3(0.0, sample_height(0.0, -475.0), -475.0)

	if player != null:
		var region: int = get_biome_at_position(player.global_position)
		if region != GameState.current_sector:
			GameState.current_sector = region
			if region == 5 and GameState.current_act < 3 and GameState.tier4_arsenal_unlocked:
				GameState.current_act = 3
			if GameState.tier4_arsenal_unlocked and not GameState.eradication_hud_revealed and player.global_position.distance_to(sanc_pos) <= 26.0:
				GameState.reveal_eradication_hud()
			EventBus.sector_changed.emit(region)
			if not _discovered_regions.has(region):
				_discovered_regions[region] = true
				var notes: Dictionary = {
					2: "Entering Flooded Hydro-Dam & Mangrove Estuary — murky waist-deep water slows movement; watch the 16m watchtower and stilt roots.",
					3: "Entering Banyan Cathedral Valley & 36m Karst Waterfall — dense multi-tier canopy blocks direct sun. Check flashlight battery for cliff caves.",
					4: "Entering Serrated Cloud-Bamboo Gorge — sheer cliff escarpments, survey ziplines, and suspended chasm bridge ahead.",
					5: "Entering Mt. Pelagus Active Volcano Caldera — open molten lava channels & basalt land-bridges ahead. Eastern Mountain Gorilla territory.",
				}
				if notes.has(region):
					EventBus.radio_voice_line.emit("VOICE", str(notes[region]), 6.5)

		if GameState.tier4_arsenal_unlocked and not GameState.eradication_hud_revealed and player.global_position.distance_to(sanc_pos) <= 26.0:
			GameState.reveal_eradication_hud()

		var p := player.global_position
		if is_in_marsh_reservoir(p.x, p.z) and p.y < MARSH_WATER_Y + 0.12:
			player.in_marsh_water = true

		var sub_id: int = get_sub_biome_id(player.global_position)
		if sub_id != _current_sub_biome:
			_current_sub_biome = sub_id
			if not _discovered_sub_biomes.has(sub_id):
				_discovered_sub_biomes[sub_id] = true
				var sub_notes: Dictionary = {
					6: "Entering Western Mangrove Delta — braided tidal channels and dense stilt-roots ahead. Watch shallow silhouettes.",
					7: "Entering Eastern Karst Sea-Cliffs — exposed coastal bluffs and Outpost C7 ahead; quiet rest cache, higher raid risk.",
					8: "Reached Offshore Reef Islet [C6] — quiet supply dock and beacon bluff; expect occasional scouting pressure and tough raids if you dig in.",
				}
				if sub_notes.has(sub_id):
					EventBus.radio_voice_line.emit("VOICE", str(sub_notes[sub_id]), 6.0)

		# Long-distance Crysis tropical atmospheric perspective + 8-biome per-sector Color Grading (G7!)
		var fog_targets: Dictionary = {1: 0.0014, 2: 0.0044, 3: 0.0058, 4: 0.0092, 5: 0.0155, 6: 0.0052, 7: 0.0024, 8: 0.0013}
		var fog_begin_targets: Dictionary = {1: 52.0, 2: 38.0, 3: 36.0, 4: 34.0, 5: 28.0, 6: 36.0, 7: 46.0, 8: 54.0}
		var fog_end_targets: Dictionary = {1: 720.0, 2: 380.0, 3: 340.0, 4: 290.0, 5: 225.0, 6: 360.0, 7: 560.0, 8: 740.0}
		var sky_targets: Dictionary = {
			1: Color(0.24, 0.42, 0.46),
			2: Color(0.14, 0.25, 0.22),
			3: Color(0.12, 0.22, 0.17),
			4: Color(0.20, 0.26, 0.31),
			5: Color(0.20, 0.16, 0.16),
			6: Color(0.18, 0.26, 0.19),
			7: Color(0.20, 0.34, 0.38),
			8: Color(0.26, 0.48, 0.50),
		}
		var grade_b: Dictionary = {1: 1.02, 2: 0.96, 3: 0.98, 4: 1.00, 5: 0.98, 6: 0.97, 7: 1.01, 8: 1.04}
		var grade_c: Dictionary = {1: 1.08, 2: 1.12, 3: 1.11, 4: 1.09, 5: 1.16, 6: 1.10, 7: 1.08, 8: 1.07}
		var grade_s: Dictionary = {1: 1.10, 2: 0.94, 3: 1.08, 4: 0.90, 5: 1.12, 6: 0.96, 7: 1.02, 8: 1.14}
		var t_lrp := clampf(delta * 1.4, 0.0, 1.0)
		_current_fog_density = lerpf(_current_fog_density, float(fog_targets.get(sub_id, 0.003)), t_lrp)
		_current_fog_begin = lerpf(_current_fog_begin, float(fog_begin_targets.get(sub_id, 38.0)), t_lrp)
		_current_fog_end = lerpf(_current_fog_end, float(fog_end_targets.get(sub_id, 360.0)), t_lrp)
		_current_bg_color = _current_bg_color.lerp(sky_targets.get(sub_id, Color(0.14, 0.26, 0.24)), t_lrp)
		_current_adj_brightness = lerpf(_current_adj_brightness, float(grade_b.get(sub_id, 1.0)), t_lrp)
		_current_adj_contrast = lerpf(_current_adj_contrast, float(grade_c.get(sub_id, 1.10)), t_lrp)
		_current_adj_saturation = lerpf(_current_adj_saturation, float(grade_s.get(sub_id, 1.06)), t_lrp)

	var is_blood_moon := (moon_id == GameState.MOON_PHASE_BLOOD)
	var night_light_col := Color(0.68, 0.24, 0.20) if is_blood_moon else Color(0.32, 0.44, 0.72)
	var sun_warm := Color(1.0, 0.96, 0.87).lerp(Color(1.0, 0.60, 0.30), twi_f)

	if sun_light != null:
		var flash_boost: float = weather_controller.lightning_flash_energy if weather_controller != null else 0.0
		var rain_dim: float = (1.0 - weather_controller.rain_intensity * 0.42) if weather_controller != null else 1.0
		var day_energy: float = 1.62 * rain_dim * lerpf(1.0, 0.78, twi_f)
		var night_energy: float = clampf(0.18 * moon_mult, 0.05, 0.36)
		sun_light.light_energy = lerpf(night_energy, day_energy, day_f) + flash_boost
		sun_light.light_color = night_light_col.lerp(sun_warm, day_f)
		var norm_t: float = GameState.get_normalized_time_of_day()
		var sun_pitch: float = lerpf(-14.0, -72.0, sin(clampf(norm_t / 0.75, 0.0, 1.0) * PI)) if day_f > 0.05 else -42.0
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
		var day_top := Color(0.09, 0.34, 0.68).lerp(Color(0.16, 0.20, 0.24), storm_t)
		var day_hor := Color(0.46, 0.68, 0.78).lerp(Color(0.24, 0.27, 0.30), storm_t)
		var night_top := Color(0.06, 0.015, 0.02) if is_blood_moon else Color(0.016, 0.026, 0.052)
		var night_hor := Color(0.12, 0.03, 0.03) if is_blood_moon else Color(0.032, 0.052, 0.088)
		var dusk_hor := Color(0.78, 0.44, 0.25)
		var cur_top := night_top.lerp(day_top, day_f).lerp(Color(0.32, 0.22, 0.34), twi_f * 0.45)
		var cur_hor := night_hor.lerp(day_hor, day_f).lerp(dusk_hor, twi_f * 0.68)
		var cur_gbot := Color(0.008, 0.028, 0.058).lerp(Color(0.024, 0.095, 0.175), day_f)
		sky_material.set_shader_parameter("sky_top_color", cur_top)
		sky_material.set_shader_parameter("sky_horizon_color", cur_hor)
		sky_material.set_shader_parameter("ground_horizon_color", cur_hor * 0.94)
		sky_material.set_shader_parameter("ground_bottom_color", cur_gbot)
		sky_material.set_shader_parameter("day_factor", day_f)
		sky_material.set_shader_parameter("twilight_factor", twi_f)
		sky_material.set_shader_parameter("storm_factor", storm_t)
		sky_material.set_shader_parameter("cloud_coverage", lerpf(0.44, 0.78, storm_t))
		sky_material.set_shader_parameter("energy_multiplier", lerpf(0.28 * clampf(moon_mult, 0.4, 1.6), lerpf(1.06, 0.68, storm_t), day_f))
		if sun_light != null:
			sky_material.set_shader_parameter("sun_dir", sun_light.global_transform.basis.z.normalized())
		# Sync outer Pacific ocean skirt directly to live sky horizon color (eliminates dark teal horizon band!)
		if _ocean_gerstner_mat != null:
			_ocean_gerstner_mat.set_shader_parameter("horizon_haze_color", cur_hor * lerpf(0.32, 0.95, day_f))

	if world_env != null and world_env.environment != null:
		var fog_off: bool = spectator_inspector != null and spectator_inspector.fog_suppressed
		var rain_fog: float = weather_controller.get_visibility_fog_bonus() if weather_controller != null else 0.0
		var rain_amt: float = weather_controller.rain_intensity if weather_controller != null else 0.0
		var night_amb: float = clampf(0.11 * moon_mult, 0.06, 0.19)
		world_env.environment.ambient_light_energy = lerpf(night_amb, 0.34, day_f)
		world_env.environment.fog_enabled = not fog_off
		world_env.environment.volumetric_fog_enabled = (not fog_off) and not DisplayServer.get_name().to_lower().contains("headless")
		for fv: FogVolume in _fog_volumes:
			if is_instance_valid(fv):
				fv.visible = (not fog_off)
		var night_fog_col := Color(0.09, 0.03, 0.03) if is_blood_moon else Color(0.025, 0.035, 0.05)
		var day_fog_col := _current_bg_color.lightened(0.22).lerp(Color(0.62, 0.42, 0.26), twi_f * 0.40)
		world_env.environment.fog_light_color = night_fog_col.lerp(day_fog_col, day_f)
		var active_cam := get_viewport().get_camera_3d()
		var aerial_lift: float = 0.0
		if active_cam != null and active_cam.global_position.y > 120.0:
			aerial_lift = clampf((active_cam.global_position.y - 120.0) / 380.0, 0.0, 1.0)
		world_env.environment.fog_depth_begin = maxf(24.0, lerpf(_current_fog_begin, 680.0, aerial_lift) * lerpf(1.0, 0.72, rain_amt) * lerpf(1.0, 0.80, dark_f))
		world_env.environment.fog_depth_end = maxf(115.0, lerpf(_current_fog_end, 3600.0, aerial_lift) * lerpf(1.0, 0.76, rain_amt))
		world_env.environment.volumetric_fog_density = 0.0 if fog_off else clampf(lerpf((_current_fog_density + rain_fog) * 0.58, 0.0005, aerial_lift), 0.0004, 0.018)
		world_env.environment.adjustment_brightness = _current_adj_brightness
		world_env.environment.adjustment_contrast = _current_adj_contrast
		world_env.environment.adjustment_saturation = _current_adj_saturation

	_sync_island_pbr_uniforms_and_air(day_f, rain_intensity_now())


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
	var is_headless := DisplayServer.get_name().to_lower().contains("headless")

	sky_material = ShaderMaterial.new()
	if ResourceLoader.exists("res://shaders/pelagus_sky_atmosphere.gdshader"):
		sky_material.shader = load("res://shaders/pelagus_sky_atmosphere.gdshader") as Shader
	# Also match inner/outer Gerstner vertex damping to radial edge so no square seam appears on ocean!
	var sky := Sky.new()
	sky.sky_material = sky_material
	sky.radiance_size = Sky.RADIANCE_SIZE_512

	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.48
	env.ambient_light_color = Color(0.18, 0.28, 0.21)
	env.ambient_light_energy = 0.34
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 6.2

	# G4: Restore Forward+ SSR (dropped from Look-Dev Corner) + SDFGI + SSAO + SSIL!
	env.ssr_enabled = not is_headless
	env.ssr_max_steps = 48
	env.ssr_fade_in = 0.15
	env.ssr_fade_out = 2.0
	env.ssr_depth_tolerance = 0.25
	env.sdfgi_enabled = not is_headless
	env.sdfgi_use_occlusion = true
	env.sdfgi_cascades = 6
	env.sdfgi_min_cell_size = 0.65
	env.sdfgi_energy = 0.88
	env.sdfgi_bounce_feedback = 0.48
	env.ssao_enabled = not is_headless
	env.ssao_radius = 1.25
	env.ssao_intensity = 1.65
	env.ssil_enabled = not is_headless
	env.ssil_radius = 3.5
	env.ssil_intensity = 1.05
	env.glow_enabled = not is_headless
	env.glow_intensity = 0.30
	env.glow_bloom = 0.035

	# G7: Per-Biome Color Grading + Subtle Film-Contrast Curve (Motion Blur strictly BANNED [CUT]!)
	env.adjustment_enabled = not is_headless
	env.adjustment_brightness = 1.02
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 1.08

	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = _current_bg_color.lightened(0.20)
	env.fog_depth_begin = 48.0
	env.fog_depth_end = 460.0
	env.fog_depth_curve = 1.35
	env.fog_aerial_perspective = 0.40
	env.volumetric_fog_enabled = not is_headless
	env.volumetric_fog_density = 0.0024
	env.volumetric_fog_anisotropy = 0.62
	env.volumetric_fog_length = 210.0
	world_env.environment = env

	# Calibrated Crysis Auto-Exposure (prevents dark rainforest soil from bleaching into chalky grey!)
	if not is_headless:
		_cam_attrs = CameraAttributesPractical.new()
		_cam_attrs.auto_exposure_enabled = true
		_cam_attrs.auto_exposure_speed = 2.2
		_cam_attrs.auto_exposure_min_sensitivity = 60.0
		_cam_attrs.auto_exposure_max_sensitivity = 165.0
		_cam_attrs.auto_exposure_scale = 0.17
		world_env.camera_attributes = _cam_attrs

	add_child(world_env)

	if not is_headless:
		_refl_probe = ReflectionProbe.new()
		_refl_probe.name = "IslandReflectionProbe"
		# Cover full 19 km Pacific ocean horizon so the ±1550m ReflectionProbe box edge NEVER draws a dark square around the island!
		_refl_probe.size = Vector3(19500.0, 900.0, 19500.0)
		_refl_probe.position = Vector3(0.0, 120.0, 0.0)
		_refl_probe.update_mode = ReflectionProbe.UPDATE_ONCE
		_refl_probe.ambient_mode = ReflectionProbe.AMBIENT_ENVIRONMENT
		_refl_probe.intensity = 0.42
		add_child(_refl_probe)
		_build_living_air_particles()
		_build_localized_fog_volumes()

	sun_light = DirectionalLight3D.new()
	sun_light.rotation_degrees = Vector3(-48.0, 28.0, 0.0)
	sun_light.shadow_enabled = true
	sun_light.light_volumetric_fog_energy = 1.65
	sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun_light.directional_shadow_max_distance = 260.0
	add_child(sun_light)

	moon_mesh = MeshInstance3D.new()
	moon_mesh.name = "IslandMoonMesh"
	var msp := SphereMesh.new()
	msp.radius = 52.0
	msp.height = 104.0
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
	moon_mesh.position = Vector3(-420.0, 1180.0, -1080.0)
	moon_mesh.visible = false
	add_child(moon_mesh)

	var halo_mi := MeshInstance3D.new()
	halo_mi.name = "IslandMoonHalo"
	var halo_quad := QuadMesh.new()
	halo_quad.size = Vector2(260.0, 260.0)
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
	var is_headless := DisplayServer.get_name().to_lower().contains("headless")
	var terrain_body := StaticBody3D.new()
	terrain_body.name = "PelagusTerrain"

	# 1) Native Built-In Jolt `HeightMapShape3D` Collider across all 3.0 km x 3.0 km (~3.2m matching core visual mesh!)
	var hm_res: int = 939
	var hm_step: float = (ISLAND_HALF_SIZE * 2.0) / float(hm_res - 1)
	var hm_data := PackedFloat32Array()
	hm_data.resize(hm_res * hm_res)
	for iz: int in range(hm_res):
		var wz := -ISLAND_HALF_SIZE + float(iz) * hm_step
		var row_off := iz * hm_res
		for ix: int in range(hm_res):
			var wx := -ISLAND_HALF_SIZE + float(ix) * hm_step
			hm_data[row_off + ix] = sample_height(wx, wz)

	var hm_shape := HeightMapShape3D.new()
	hm_shape.map_width = hm_res
	hm_shape.map_depth = hm_res
	hm_shape.map_data = hm_data
	var coll := CollisionShape3D.new()
	coll.name = "PelagusHeightMapCollider"
	coll.shape = hm_shape
	coll.scale = Vector3(hm_step, 1.0, hm_step)
	terrain_body.add_child(coll)

	# 2) Frustum-Culled Multi-Resolution CDLOD Terrain Chunks (3.2m high-res inner play core + 6.4m outer volcano/islet ring!)
	if is_headless:
		var fallback_mi := MeshInstance3D.new()
		fallback_mi.name = "PelagusTerrainMesh"
		var box := PlaneMesh.new()
		box.size = Vector2(3000.0, 3000.0)
		fallback_mi.mesh = box
		terrain_body.add_child(fallback_mi)
		add_child(terrain_body)
		return

	var t_mat: Material = _terrain_pbr_mat
	if t_mat == null:
		var sm := StandardMaterial3D.new()
		sm.vertex_color_use_as_albedo = true
		sm.roughness = 0.92
		t_mat = sm

	var core_half: float = 640.0
	var core_chunk: float = 320.0
	# Inner 4x4 high-res chunks (-640..+640m at 3.2m vertex spacing -> crisp eroded gullies, riverbanks & cliffs!)
	for cz_i: int in range(4):
		var z0 := -core_half + float(cz_i) * core_chunk
		for cx_i: int in range(4):
			var x0 := -core_half + float(cx_i) * core_chunk
			var c_mesh := _build_terrain_patch_mesh(x0, z0, x0 + core_chunk, z0 + core_chunk, 100, t_mat, false, core_half)
			var c_mi := MeshInstance3D.new()
			c_mi.name = "PelagusTerrainCore_%d_%d" % [cx_i, cz_i]
			c_mi.mesh = c_mesh
			terrain_body.add_child(c_mi)

	# Outer 3.0 km Archipelago Chunks (-1500..+1500m outside the +-640m core, covering 226m volcano, sea-cliffs & SE Offshore Islet!)
	var bands_x: Array[Vector2] = [Vector2(-1500.0, -640.0), Vector2(-640.0, 640.0), Vector2(640.0, 1500.0)]
	var bands_z: Array[Vector2] = [Vector2(-1500.0, -640.0), Vector2(-640.0, 640.0), Vector2(640.0, 1500.0)]
	for bz_i: int in range(3):
		for bx_i: int in range(3):
			if bx_i == 1 and bz_i == 1:
				continue # Already covered by 3.2m high-res core!
			var rx := bands_x[bx_i]
			var rz := bands_z[bz_i]
			var sub_nx := 2
			var sub_nz := 2
			var dx := (rx.y - rx.x) / float(sub_nx)
			var dz := (rz.y - rz.x) / float(sub_nz)
			for sz_i: int in range(sub_nz):
				for sx_i: int in range(sub_nx):
					var px0 := rx.x + float(sx_i) * dx
					var pz0 := rz.x + float(sz_i) * dz
					var cells := int(round(maxf(dx, dz) / 6.4))
					var o_mesh := _build_terrain_patch_mesh(px0, pz0, px0 + dx, pz0 + dz, cells, t_mat, true, core_half)
					var o_mi := MeshInstance3D.new()
					o_mi.name = "PelagusTerrainOuter_%d_%d_%d_%d" % [bx_i, bz_i, sx_i, sz_i]
					o_mi.mesh = o_mesh
					terrain_body.add_child(o_mi)

	add_child(terrain_body)


func _build_terrain_patch_mesh(x0: float, z0: float, x1: float, z1: float, cells: int, mat: Material, add_seam_flange: bool, core_half: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step_x := (x1 - x0) / float(cells)
	var step_z := (z1 - z0) / float(cells)
	var row := cells + 1
	var pts: Array[Vector3] = []
	var nrms: Array[Vector3] = []
	pts.resize(row * row)
	nrms.resize(row * row)
	var eps := 2.2
	for iz: int in range(row):
		var wz := z0 + float(iz) * step_z
		for ix: int in range(row):
			var wx := x0 + float(ix) * step_x
			var wy := sample_height(wx, wz)
			# Analytic central-difference heightmap normal so chunk seams have 100% continuous smooth lighting!
			var hL := sample_height(wx - eps, wz)
			var hR := sample_height(wx + eps, wz)
			var hD := sample_height(wx, wz - eps)
			var hU := sample_height(wx, wz + eps)
			var idx := iz * row + ix
			# Tiny 0.15m overlap nudge at +-640m seam eliminates any T-junction hairline crack
			if add_seam_flange and (is_equal_approx(absf(wx), core_half) or is_equal_approx(absf(wz), core_half)):
				wy -= 0.12
			pts[idx] = Vector3(wx, wy, wz)
			nrms[idx] = Vector3(hL - hR, 2.0 * eps, hD - hU).normalized()

	for iz: int in range(cells):
		for ix: int in range(cells):
			var i00 := iz * row + ix
			var i10 := i00 + 1
			var i01 := i00 + row
			var i11 := i01 + 1
			st.set_normal(nrms[i00]); st.add_vertex(pts[i00])
			st.set_normal(nrms[i10]); st.add_vertex(pts[i10])
			st.set_normal(nrms[i11]); st.add_vertex(pts[i11])
			st.set_normal(nrms[i00]); st.add_vertex(pts[i00])
			st.set_normal(nrms[i11]); st.add_vertex(pts[i11])
			st.set_normal(nrms[i01]); st.add_vertex(pts[i01])

	var m := st.commit()
	if mat != null:
		m.surface_set_material(0, mat)
	return m


func _build_perimeter_waters() -> void:
	perimeter_guard = PerimeterWaterGuard.new()
	perimeter_guard.name = "PerimeterWaterGuard"
	perimeter_guard.use_archipelago_bathymetry = true
	perimeter_guard.use_radial_boundary = false
	perimeter_guard.land_extent = 1420.0
	perimeter_guard.hard_desertion_extent = 1475.0
	perimeter_guard.water_outer_extent = 5200.0
	perimeter_guard.water_surface_y = 0.0
	perimeter_guard.ocean_shader_material = _ocean_gerstner_mat
	add_child(perimeter_guard)


func _build_rivers_waterfall_volcano_and_lava() -> void:
	if DisplayServer.get_name().to_lower().contains("headless"):
		return
	var hydro_root := Node3D.new()
	hydro_root.name = "ArchipelagoWatershedsAndVolcano"
	add_child(hydro_root)

	# 1) East Karst Upper & Lower Flowing River Ribbons + 36m Two-Tiered Cliff Waterfall & Emerald Plunge Pool!
	var upper_east_pts: Array[Vector2] = [Vector2(45.0, -252.0), Vector2(105.0, -226.0), Vector2(165.0, -192.0), Vector2(235.0, -145.0), Vector2(285.0, -96.0)]
	var lower_east_pts: Array[Vector2] = [Vector2(304.0, -58.0), Vector2(355.0, -32.0), Vector2(435.0, -10.0), Vector2(508.0, 1.5)]
	var west_gorge_pts: Array[Vector2] = [Vector2(-145.0, -262.0), Vector2(-182.0, -195.0), Vector2(-210.0, -110.0), Vector2(-220.0, -40.0), Vector2(-222.0, 16.0)]

	var river_mat: Material = _river_flow_mat if _river_flow_mat != null else _waterfall_mat
	hydro_root.add_child(_build_river_ribbon_mesh("EastUpperRiver", upper_east_pts, 8.5, river_mat))
	hydro_root.add_child(_build_river_ribbon_mesh("EastLowerRiver", lower_east_pts, 11.5, river_mat))
	hydro_root.add_child(_build_river_ribbon_mesh("WestGorgeRiver", west_gorge_pts, 7.5, river_mat))

	# 36m Two-Tiered Cascading Waterfall Sheet from Lip (285, 45.8, -96) -> Mid Ledge (293, 27.5, -80) -> Plunge Pool (301, 11.15, -63)!
	var lip_y := maxf(44.5, sample_height(285.0, -96.0) + 0.35)
	var mid_y := (lip_y + WATERFALL_PLUNGE_WATER_Y) * 0.5 + 1.2
	var wf_tier1 := _build_waterfall_curtain_mesh(Vector3(285.0, lip_y, -96.0), Vector3(293.0, mid_y, -80.5), 11.5, 13.5, _waterfall_mat)
	wf_tier1.name = "EastKarstWaterfallUpperTier"
	hydro_root.add_child(wf_tier1)
	var wf_tier2 := _build_waterfall_curtain_mesh(Vector3(293.0, mid_y + 0.4, -80.5), Vector3(301.0, WATERFALL_PLUNGE_WATER_Y - 0.3, -64.0), 13.5, 16.0, _waterfall_mat)
	wf_tier2.name = "EastKarstWaterfallLowerTier"
	hydro_root.add_child(wf_tier2)

	# Emerald Plunge Pool Surface Disk at (302, 11.15, -62) + Roaring Waterfall Mist & Spray Plume!
	var plunge_mi := MeshInstance3D.new()
	plunge_mi.name = "WaterfallEmeraldPlungePool"
	var p_cyl := CylinderMesh.new()
	p_cyl.top_radius = 23.5
	p_cyl.bottom_radius = 23.5
	p_cyl.height = 0.08
	p_cyl.radial_segments = 28
	plunge_mi.mesh = p_cyl
	plunge_mi.material_override = _marsh_water_mat
	plunge_mi.position = Vector3(302.0, WATERFALL_PLUNGE_WATER_Y, -62.0)
	hydro_root.add_child(plunge_mi)

	var wf_mist := CPUParticles3D.new()
	wf_mist.name = "WaterfallRoaringMistPlume"
	wf_mist.position = Vector3(299.5, WATERFALL_PLUNGE_WATER_Y + 1.8, -68.0)
	wf_mist.amount = 28
	wf_mist.lifetime = 3.6
	wf_mist.preprocess = 1.8
	wf_mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	wf_mist.emission_box_extents = Vector3(7.0, 1.8, 4.5)
	wf_mist.gravity = Vector3(0.15, 1.15, 0.25)
	wf_mist.initial_velocity_min = 0.6
	wf_mist.initial_velocity_max = 1.8
	var mq := QuadMesh.new()
	mq.size = Vector2(3.2, 2.4)
	if ResourceLoader.exists("res://shaders/lookdev_soft_wisp.gdshader"):
		var m_sm := ShaderMaterial.new()
		m_sm.shader = load("res://shaders/lookdev_soft_wisp.gdshader") as Shader
		m_sm.set_shader_parameter("wisp_color", Color(0.88, 0.96, 0.96, 0.14))
		mq.material = m_sm
	wf_mist.mesh = mq
	hydro_root.add_child(wf_mist)

	# 2) Sector 5 Open Molten Lava Channels, Breached Crater Magma Pool & Columnar Basalt Land-Bridges!
	if _lava_flow_mat != null:
		var pool_mi := MeshInstance3D.new()
		pool_mi.name = "CalderaMagmaCraterPool"
		var l_cyl := CylinderMesh.new()
		l_cyl.top_radius = 15.8
		l_cyl.bottom_radius = 15.8
		l_cyl.height = 0.16
		l_cyl.radial_segments = 24
		pool_mi.mesh = l_cyl
		pool_mi.material_override = _lava_flow_mat
		pool_mi.position = Vector3(-34.0, sample_height(-34.0, -444.0) + 0.34, -444.0)
		hydro_root.add_child(pool_mi)

		var lava_west_pts: Array[Vector2] = [Vector2(-34.0, -444.0), Vector2(-42.0, -416.0), Vector2(-32.0, -388.0), Vector2(-26.0, -366.0)]
		var lava_east_pts: Array[Vector2] = [Vector2(30.0, -450.0), Vector2(38.0, -424.0), Vector2(34.0, -396.0), Vector2(26.0, -370.0)]
		hydro_root.add_child(_build_river_ribbon_mesh("MoltenLavaChannelWest", lava_west_pts, 6.0, _lava_flow_mat, 0.26))
		hydro_root.add_child(_build_river_ribbon_mesh("MoltenLavaChannelEast", lava_east_pts, 6.0, _lava_flow_mat, 0.26))

		for glow_pt: Vector2 in [Vector2(-34.0, -444.0), Vector2(-38.0, -404.0), Vector2(34.0, -424.0)]:
			var ll := OmniLight3D.new()
			ll.position = Vector3(glow_pt.x, sample_height(glow_pt.x, glow_pt.y) + 2.8, glow_pt.y)
			ll.light_color = Color(1.0, 0.34, 0.06)
			ll.light_energy = 2.8
			ll.omni_range = 32.0
			hydro_root.add_child(ll)

	if ResourceLoader.exists("res://assets/models/geology/columnar_basalt_lava_bridge.glb"):
		_instantiate_glb_landmark(hydro_root, "res://assets/models/geology/columnar_basalt_lava_bridge.glb", Vector3(-37.0, sample_height(-37.0, -398.0) + 0.15, -398.0), Vector3(0.0, 0.28, 0.0), Vector3(1.05, 1.15, 1.1), {"*": _volc_cliff_mat}, true)
		_instantiate_glb_landmark(hydro_root, "res://assets/models/geology/columnar_basalt_lava_bridge.glb", Vector3(36.0, sample_height(36.0, -410.0) + 0.15, -410.0), Vector3(0.0, -0.18, 0.0), Vector3(1.05, 1.15, 1.1), {"*": _volc_cliff_mat}, true)

	# 3) Towering 226m Mt. Pelagus Summit Crater Smoke/Ash Column & Incandescent Vent Glow (visible island-wide!)
	var vent_y := sample_height(-25.0, -715.0)
	if _lava_flow_mat != null:
		var vent_magma := MeshInstance3D.new()
		var v_cyl := CylinderMesh.new()
		v_cyl.top_radius = 24.0
		v_cyl.bottom_radius = 24.0
		v_cyl.height = 0.4
		vent_magma.mesh = v_cyl
		vent_magma.material_override = _lava_flow_mat
		vent_magma.position = Vector3(-25.0, vent_y + 1.2, -715.0)
		hydro_root.add_child(vent_magma)

	var vent_light := OmniLight3D.new()
	vent_light.position = Vector3(-25.0, vent_y + 18.0, -715.0)
	vent_light.light_color = Color(1.0, 0.36, 0.08)
	vent_light.light_energy = 14.0
	vent_light.omni_range = 140.0
	hydro_root.add_child(vent_light)

	var plume := CPUParticles3D.new()
	plume.name = "MtPelagusVolcanoSmokePlume"
	plume.position = Vector3(-25.0, vent_y + 14.0, -715.0)
	plume.amount = 64
	plume.lifetime = 14.0
	plume.preprocess = 10.0
	plume.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	plume.emission_sphere_radius = 18.0
	plume.gravity = Vector3(1.45, 3.2, 0.55)
	plume.initial_velocity_min = 4.0
	plume.initial_velocity_max = 9.5
	plume.scale_amount_min = 1.0
	plume.scale_amount_max = 2.6
	var pq := QuadMesh.new()
	pq.size = Vector2(54.0, 44.0)
	var pm := StandardMaterial3D.new()
	pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	pm.billboard_keep_scale = true
	pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pm.albedo_color = Color(0.14, 0.13, 0.14, 0.44)
	pm.albedo_texture = _make_moon_halo_texture()
	pq.material = pm
	plume.mesh = pq
	hydro_root.add_child(plume)


func _build_river_ribbon_mesh(node_name: String, pts_2d: Array[Vector2], width: float, mat: Material, y_lift: float = 0.28) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var subdiv: int = 5
	var samples: Array[Vector2] = []
	for i: int in range(pts_2d.size() - 1):
		for s: int in range(subdiv):
			samples.append(pts_2d[i].lerp(pts_2d[i + 1], float(s) / float(subdiv)))
	samples.append(pts_2d[pts_2d.size() - 1])

	var left_v: Array[Vector3] = []
	var right_v: Array[Vector3] = []
	var uvs_y: Array[float] = []
	var dist_acc: float = 0.0
	for i: int in range(samples.size()):
		var p := samples[i]
		if i > 0:
			dist_acc += samples[i - 1].distance_to(p)
		var dir2: Vector2
		if i == 0:
			dir2 = (samples[1] - samples[0]).normalized()
		elif i == samples.size() - 1:
			dir2 = (samples[i] - samples[i - 1]).normalized()
		else:
			dir2 = (samples[i + 1] - samples[i - 1]).normalized()
		var perp := Vector2(-dir2.y, dir2.x) * (width * 0.5)
		var cy := sample_height(p.x, p.y) + y_lift
		left_v.append(Vector3(p.x - perp.x, cy, p.y - perp.y))
		right_v.append(Vector3(p.x + perp.x, cy, p.y + perp.y))
		uvs_y.append(dist_acc * 0.06)

	var nrm := Vector3.UP
	for i: int in range(samples.size() - 1):
		st.set_normal(nrm); st.set_uv(Vector2(0.0, uvs_y[i])); st.add_vertex(left_v[i])
		st.set_normal(nrm); st.set_uv(Vector2(1.0, uvs_y[i])); st.add_vertex(right_v[i])
		st.set_normal(nrm); st.set_uv(Vector2(1.0, uvs_y[i + 1])); st.add_vertex(right_v[i + 1])
		st.set_normal(nrm); st.set_uv(Vector2(0.0, uvs_y[i])); st.add_vertex(left_v[i])
		st.set_normal(nrm); st.set_uv(Vector2(1.0, uvs_y[i + 1])); st.add_vertex(right_v[i + 1])
		st.set_normal(nrm); st.set_uv(Vector2(0.0, uvs_y[i + 1])); st.add_vertex(left_v[i + 1])

	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = st.commit()
	if mat != null:
		mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _build_waterfall_curtain_mesh(top_center: Vector3, bot_center: Vector3, top_w: float, bot_w: float, mat: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var fwd := Vector3(bot_center.x - top_center.x, 0.0, bot_center.z - top_center.z)
	fwd = fwd.normalized() if fwd.length_squared() > 0.001 else Vector3.BACK
	var side := Vector3(-fwd.z, 0.0, fwd.x)
	var rows: int = 8
	var cols: int = 6
	var grid: Array[Vector3] = []
	grid.resize((rows + 1) * (cols + 1))
	for r: int in range(rows + 1):
		var tr := float(r) / float(rows)
		# Parabolic ballistic water sheet curve!
		var c := top_center.lerp(bot_center, tr)
		c.y = lerpf(top_center.y, bot_center.y, tr * tr * 0.75 + tr * 0.25)
		var hw := lerpf(top_w, bot_w, tr) * 0.5
		for k: int in range(cols + 1):
			var tk := float(k) / float(cols)
			var bow := sin(tk * PI) * 1.35
			grid[r * (cols + 1) + k] = c + side * ((tk - 0.5) * 2.0 * hw) + fwd * bow

	var nrm := (fwd + Vector3(0.0, 0.35, 0.0)).normalized()
	for r: int in range(rows):
		for k: int in range(cols):
			var i00 := r * (cols + 1) + k
			var i10 := i00 + 1
			var i01 := i00 + (cols + 1)
			var i11 := i01 + 1
			var u0 := float(k) / float(cols)
			var u1 := float(k + 1) / float(cols)
			var v0 := float(r) / float(rows)
			var v1 := float(r + 1) / float(rows)
			st.set_normal(nrm); st.set_uv(Vector2(u0, v0)); st.add_vertex(grid[i00])
			st.set_normal(nrm); st.set_uv(Vector2(u1, v0)); st.add_vertex(grid[i10])
			st.set_normal(nrm); st.set_uv(Vector2(u1, v1)); st.add_vertex(grid[i11])
			st.set_normal(nrm); st.set_uv(Vector2(u0, v0)); st.add_vertex(grid[i00])
			st.set_normal(nrm); st.set_uv(Vector2(u1, v1)); st.add_vertex(grid[i11])
			st.set_normal(nrm); st.set_uv(Vector2(u0, v1)); st.add_vertex(grid[i01])

	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	if mat != null:
		mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _build_sculpted_geological_cliffs_and_arches() -> void:
	if DisplayServer.get_name().to_lower().contains("headless"):
		return
	var geol_root := Node3D.new()
	geol_root.name = "SculptedGeologicalCliffs"
	add_child(geol_root)

	var cliff_rules := {"*": _geol_cliff_mat}
	var volc_rules := {"*": _volc_cliff_mat}

	# 1) 45m Sheer Eastern Karst Sea-Cliffs & Northern Pyroclastic Sea-Bluffs!
	if ResourceLoader.exists("res://assets/models/geology/coastal_sea_cliff_45m.glb"):
		var sea_cliffs := [
			[Vector3(645.0, 0.0, 145.0), 0.35, 1.15, cliff_rules],
			[Vector3(680.0, 0.0, 195.0), 0.95, 1.22, cliff_rules],
			[Vector3(688.0, 0.0, 265.0), 1.45, 1.18, cliff_rules],
			[Vector3(615.0, 0.0, -145.0), -0.45, 1.20, cliff_rules],
			[Vector3(695.0, 0.0, -210.0), 0.25, 1.25, cliff_rules],
			[Vector3(745.0, 0.0, -285.0), 1.15, 1.22, cliff_rules],
			[Vector3(-395.0, 0.0, 645.0), -2.65, 0.85, cliff_rules],
			[Vector3(968.0, 0.0, 672.0), 2.35, 0.72, cliff_rules],
			[Vector3(-120.0, 0.0, -1080.0), 3.10, 1.30, volc_rules],
			[Vector3(85.0, 0.0, -1060.0), -2.85, 1.28, volc_rules],
		]
		for sc: Array in sea_cliffs:
			var p: Vector3 = sc[0]
			var s_f: float = float(sc[2])
			# Seat cliff crest flush with local bluff terrain rim so cliffs plunge down into surf without sticking up like towers!
			p.y = minf(0.0, sample_height(p.x, p.z) - 41.5 * s_f)
			_instantiate_glb_landmark(geol_root, "res://assets/models/geology/coastal_sea_cliff_45m.glb", p, Vector3(0.0, float(sc[1]), 0.0), Vector3.ONE * s_f, sc[3], true)

	# 2) Wave-Carved Natural Coastal Rock Sea-Arches & Sea-Stacks!
	if ResourceLoader.exists("res://assets/models/geology/coastal_sea_arch_stack.glb"):
		for arch_spec: Array in [
			[Vector3(385.0, -0.8, 635.0), 0.55, 1.25],  # Crescent Lagoon Outer Reef Sea-Arch
			[Vector3(535.0, -1.2, 92.0), 1.42, 1.35],   # Eastern Waterfall Cove Sea-Arch
			[Vector3(720.0, -0.9, 735.0), -0.75, 1.15], # Offshore Reef Islet Sea-Arch
			[Vector3(-365.0, -1.0, 785.0), 2.40, 1.20], # Southwest Headland Sea-Stack
		]:
			_instantiate_glb_landmark(geol_root, "res://assets/models/geology/coastal_sea_arch_stack.glb", arch_spec[0], Vector3(0.0, float(arch_spec[1]), 0.0), Vector3.ONE * float(arch_spec[2]), cliff_rules, true)

	# 3) Sculpted Waterfall Cliff Wall & Northern Crater Rim Escarpments behind Heartland Sanctuary Cave!
	if ResourceLoader.exists("res://assets/models/geology/canyon_cliff_escarpment_28m.glb"):
		# Twin craggy karst cliff buttresses framing (not covering!) the 16m-wide 36m Two-Tiered Waterfall!
		_instantiate_glb_landmark(geol_root, "res://assets/models/geology/canyon_cliff_escarpment_28m.glb", Vector3(260.0, 10.5, -86.0), Vector3(0.0, 2.75, 0.0), Vector3(1.10, 1.32, 1.10), cliff_rules, true)
		_instantiate_glb_landmark(geol_root, "res://assets/models/geology/canyon_cliff_escarpment_28m.glb", Vector3(322.0, 10.5, -74.0), Vector3(0.0, -2.55, 0.0), Vector3(1.10, 1.32, 1.10), cliff_rules, true)
		# Towering caldera crater cliff walls flanking HeartlandSanctuaryCave (0, 58, -475)!
		_instantiate_glb_landmark(geol_root, "res://assets/models/geology/canyon_cliff_escarpment_28m.glb", Vector3(-34.0, 56.0, -482.0), Vector3(0.0, 2.85, 0.0), Vector3(1.35, 1.75, 1.3), volc_rules, true)
		_instantiate_glb_landmark(geol_root, "res://assets/models/geology/canyon_cliff_escarpment_28m.glb", Vector3(34.0, 56.0, -482.0), Vector3(0.0, -2.85, 0.0), Vector3(1.35, 1.75, 1.3), volc_rules, true)


func _build_dense_jungle_multimeshes_and_canopy() -> void:
	canopy_graph = CanopyGraph.new()
	canopy_graph.name = "CanopyGraph"
	add_child(canopy_graph)

	var is_headless := DisplayServer.get_name().to_lower().contains("headless")

	# 1) Hero Climbable Canopy Highway Trees across all 5 Sectors + Offshore Islet & Eastern Karst Outpost!
	var hero_coords: Array[Vector2] = [
		# Sector 1 Crescent Palm Bay (kept >32m clear of Beachhead [C1] (0, 395..412) per RV-29!)
		Vector2(-32, 362), Vector2(32, 360), Vector2(-46, 330), Vector2(20, 325),
		Vector2(-18, 290), Vector2(46, 285), Vector2(-66, 358), Vector2(70, 354),
		# SE Offshore Reef Islet Coconut-Palm & Banyan Grove
		Vector2(842, 586), Vector2(856, 598), Vector2(905, 622), Vector2(918, 610),
		# Sector 2 Hydro-Dam & Strangler-Fig Marsh
		Vector2(-175, 105), Vector2(-215, 130), Vector2(-265, 95), Vector2(-190, 55),
		Vector2(-235, 15), Vector2(-145, 75), Vector2(-285, 45), Vector2(-125, 155),
		Vector2(-181.5, 88.8),
		# Sector 3 Banyan Cathedral Valley, Waterfall & Eastern Karst Outpost
		Vector2(115, 25), Vector2(175, 25), Vector2(125, -35), Vector2(185, -35),
		Vector2(85, -5), Vector2(160, -75), Vector2(265, -45), Vector2(582, 215),
		# Sector 4 Cloud-Bamboo Highlands
		Vector2(-95, -180), Vector2(-35, -185), Vector2(-120, -225), Vector2(-10, -225),
		Vector2(-85, -300), Vector2(15, -295), Vector2(55, -210), Vector2(-145, -195),
		# Sector 5 Caldera Charred Spires
		Vector2(-28, -375), Vector2(28, -375), Vector2(-54, -415), Vector2(54, -415),
		Vector2(-24, -452), Vector2(24, -452), Vector2(-68, -385), Vector2(68, -385),
	]

	var canopy_idx_counter: int = 0
	var grove_rng := RandomNumberGenerator.new()
	grove_rng.seed = 20261201
	var banyan_packed: PackedScene = load("res://assets/models/flora/cathedral_banyan_tree.glb") as PackedScene if (not is_headless and ResourceLoader.exists("res://assets/models/flora/cathedral_banyan_tree.glb")) else null
	var palm_packed: PackedScene = load("res://assets/models/flora/curved_coconut_palm.glb") as PackedScene if (not is_headless and ResourceLoader.exists("res://assets/models/flora/curved_coconut_palm.glb")) else null
	var charred_spire_packed: PackedScene = load("res://assets/models/island/volcanic_charred_spire.glb") as PackedScene if (not is_headless and ResourceLoader.exists("res://assets/models/island/volcanic_charred_spire.glb")) else null
	var canopy_node_positions: Array[Vector3] = []

	for i: int in range(hero_coords.size()):
		var base_pt := hero_coords[i]
		var is_caldera: bool = base_pt.y <= -320.0
		var sub_count: int = 1 if is_caldera else 3
		for sub: int in range(sub_count):
			var offset := Vector2.ZERO if sub == 0 else Vector2(cos(float(sub) * 2.1 + float(i)) * grove_rng.randf_range(11.0, 15.6), sin(float(sub) * 2.1 + float(i)) * grove_rng.randf_range(11.0, 15.6))
			var pt := base_pt + offset
			if sub > 0 and (_is_near_clearing_or_landmark(pt.x, pt.y) or Vector2(pt.x, pt.y - 398.0).length() < 34.0):
				continue
			if get_lava_intensity_at(pt.x, pt.y) > 0.30 or get_water_depth_at(pt.x, pt.y) > 0.65:
				continue
			var y: float = sample_height(pt.x, pt.y)
			if y < 0.8:
				continue
			var is_coastal_palm := (not is_caldera) and (pt.y > 315.0 or pt.x > 740.0) and (sub > 0)
			var height: float = 6.8 if is_caldera else (11.5 if is_coastal_palm else grove_rng.randf_range(13.2, 17.2))

			var tree := StaticBody3D.new()
			tree.position = Vector3(pt.x, y, pt.y)
			if is_caldera and charred_spire_packed != null:
				var sp_inst := charred_spire_packed.instantiate() as Node3D
				sp_inst.rotation.y = grove_rng.randf() * TAU
				var sp_s := grove_rng.randf_range(0.92, 1.24)
				sp_inst.scale = Vector3(sp_s, sp_s, sp_s)
				tree.add_child(sp_inst)
				_apply_glb_mats_and_col(sp_inst, {"*": _volc_cliff_mat if _volc_cliff_mat != null else _bark_pbr_mat}, false)
			elif is_coastal_palm and palm_packed != null:
				var p_inst := palm_packed.instantiate() as Node3D
				p_inst.rotation.y = grove_rng.randf() * TAU
				var ps := grove_rng.randf_range(0.92, 1.22)
				p_inst.scale = Vector3(ps, ps, ps)
				tree.add_child(p_inst)
				_apply_glb_mats_and_col(p_inst, {"frond": _palm_frond_mat, "*": _palm_bark_mat}, false)
			elif not is_caldera and banyan_packed != null:
				var tr_inst := banyan_packed.instantiate() as Node3D
				tr_inst.rotation.y = grove_rng.randf() * TAU
				var h_ratio := height / 15.2
				var w_ratio := grove_rng.randf_range(0.92, 1.22)
				tr_inst.scale = Vector3(w_ratio, h_ratio, w_ratio)
				tree.add_child(tr_inst)
				_apply_glb_mats_and_col(tr_inst, {"leaf": _canopy_leaf_mat, "*": _bark_pbr_mat}, false)
			else:
				var trunk_col := Color(0.16, 0.15, 0.18) if is_caldera else Color(0.24, 0.16, 0.10)
				tree.add_child(_make_colored_cylinder(0.46, 0.88, height, trunk_col, Vector3(0.0, height * 0.5, 0.0)))

			if sub == 0 or height >= 6.0:
				tree.add_child(_make_cylinder_collider(0.74 if (sub == 0 and not is_coastal_palm) else 0.38, height * 0.82, Vector3(0.0, height * 0.41, 0.0)))
			add_child(tree)

			var marker_pos := Vector3(pt.x, y + height - 1.2, pt.y)
			var marker := Marker3D.new()
			marker.name = "CanopyNode_%d" % canopy_idx_counter
			canopy_idx_counter += 1
			marker.position = marker_pos
			canopy_graph.add_child(marker)
			if not is_caldera:
				canopy_node_positions.append(marker_pos)

	canopy_graph.rebuild_from_children(18.0)

	# Overhead Horizontal Bough Highways & Hanging Lianas along linked CanopyGraph nodes
	if not is_headless and _bark_pbr_mat != null:
		var bough_root := Node3D.new()
		bough_root.name = "CanopyBoughHighways"
		add_child(bough_root)
		var linked_boughs: int = 0
		for bi_a: int in range(canopy_node_positions.size()):
			if linked_boughs >= 52:
				break
			var pa: Vector3 = canopy_node_positions[bi_a]
			for bi_b: int in range(bi_a + 1, canopy_node_positions.size()):
				var pb: Vector3 = canopy_node_positions[bi_b]
				var d_ab := pa.distance_to(pb)
				if d_ab >= 9.5 and d_ab <= 17.8:
					linked_boughs += 1
					var mid_ab := (pa + pb) * 0.5
					var b_mi := MeshInstance3D.new()
					var b_cyl := CylinderMesh.new()
					b_cyl.top_radius = 0.20
					b_cyl.bottom_radius = 0.28
					b_cyl.height = d_ab
					b_cyl.radial_segments = 8
					b_mi.mesh = b_cyl
					b_mi.material_override = _bark_pbr_mat
					b_mi.visibility_range_end = 165.0
					bough_root.add_child(b_mi)
					b_mi.global_position = mid_ab
					var dir_ab := (pb - pa).normalized()
					var r_axis := Vector3.UP.cross(dir_ab)
					if r_axis.length() > 0.001:
						b_mi.rotate(r_axis.normalized(), acos(clampf(Vector3.UP.dot(dir_ab), -1.0, 1.0)))
					if _liana_vine_mat != null and (linked_boughs % 2 == 0):
						var vcard := MeshInstance3D.new()
						var vq := QuadMesh.new()
						vq.size = Vector2(1.5, 5.8)
						vcard.mesh = vq
						vcard.material_override = _liana_vine_mat
						vcard.position = mid_ab - Vector3(0.0, 2.9, 0.0)
						vcard.rotation.y = float(linked_boughs) * 0.7
						vcard.visibility_range_end = 125.0
						bough_root.add_child(vcard)
					break

	# 2) Full-Island 7-Species Multi-Strata Rainforest (Spatial 4x4 Sector MultiMesh Chunks, 10.8m dense interlocking crowns, ZERO low-poly marshmallow impostors!)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261124

	var banyan_xfs: Array[Transform3D] = []
	var palm_xfs: Array[Transform3D] = []
	var mangrove_xfs: Array[Transform3D] = []
	var banana_xfs: Array[Transform3D] = []
	var treefern_xfs: Array[Transform3D] = []
	var bamboo_xfs: Array[Transform3D] = []
	var charred_xfs: Array[Transform3D] = []
	var vine_xfs: Array[Transform3D] = []
	var outcrop_xfs: Array[Transform3D] = []

	# Dense 10.8m stratified jittered rainforest grid across all 3.0 km x 3.0 km -> ~85% interlocking canopy closure!
	var cell_step: float = 10.8
	var grid_n: int = int(floor((2.0 * ISLAND_HALF_SIZE - 80.0) / cell_step))
	for gz_i: int in range(grid_n):
		var base_z := -ISLAND_HALF_SIZE + 40.0 + float(gz_i) * cell_step
		for gx_i: int in range(grid_n):
			var base_x := -ISLAND_HALF_SIZE + 40.0 + float(gx_i) * cell_step
			var x := base_x + rng.randf_range(-4.4, 4.4)
			var z := base_z + rng.randf_range(-4.4, 4.4)
			var y := sample_height(x, z)
			if y < 0.35 or _is_near_clearing_or_landmark(x, z):
				continue
			if get_lava_intensity_at(x, z) > 0.18:
				continue
			var w_depth := get_water_depth_at(x, z)
			if w_depth > 0.85:
				continue

			var dens := _sample_canopy_density(x, z)
			var d_banyan := dens.r
			var d_palm := dens.g
			var d_mid := dens.b
			var d_char := dens.a
			var biome := get_biome_at_position(Vector3(x, y, z))
			var rot_y := rng.randf() * TAU
			var tilt := Vector3(rng.randf_range(-0.05, 0.05), rot_y, rng.randf_range(-0.05, 0.05))

			# Skip placing trees/spires/boulders on steep >42-deg cliff faces so rocks never stick onto vertical crater walls!
			var local_slope := absf(sample_height(x + 3.0, z) - sample_height(x - 3.0, z)) + absf(sample_height(x, z + 3.0) - sample_height(x, z - 3.0))
			if local_slope > 5.2:
				continue

			# High volcanic cone & inner magma caldera: Charred Deadwood Spires & Sharp Planar Basalt Outcrops
			var in_barren_caldera := Vector2(x, z + 430.0).length() < 165.0 or y > 108.0
			if d_char > 0.20 or in_barren_caldera:
				if y < 158.0 and d_char > 0.22 and rng.randf() < 0.34:
					var cs := rng.randf_range(0.85, 1.48)
					charred_xfs.append(Transform3D(Basis.from_euler(tilt).scaled(Vector3(cs, cs, cs)), Vector3(x, y - 0.15, z)))
					_register_obstacle_collider(Vector3(x, y + 2.4, z), 0.46 * cs, 5.2, false)
				elif y < 195.0 and rng.randf() < 0.24:
					var rs := rng.randf_range(0.75, 1.85)
					outcrop_xfs.append(Transform3D(Basis.from_euler(Vector3(tilt.x * 2.0, rot_y, tilt.z * 2.0)).scaled(Vector3(rs, rs * rng.randf_range(0.75, 1.25), rs)), Vector3(x, y - 0.12, z)))
					_register_obstacle_collider(Vector3(x, y + rs * 0.6, z), rs * 1.15, rs * 1.6, true)
				continue

			# Coastal Coconut Palms & Stilt-Root Pandanus/Mangroves along beaches, estuaries & SE Offshore Islet!
			if d_palm > 0.26 and rng.randf() < clampf(d_palm * 0.94, 0.28, 0.90):
				var is_mangrove := (biome == 2 or x < -140.0 or w_depth > 0.08) and rng.randf() < 0.68
				if is_mangrove:
					var ms := rng.randf_range(1.05, 1.62)
					mangrove_xfs.append(Transform3D(Basis.from_euler(tilt).scaled(Vector3(ms, ms, ms)), Vector3(x, y - 0.1, z)))
					_register_obstacle_collider(Vector3(x, y + 2.5, z), 0.56 * ms, 5.0, false)
				else:
					var ps := rng.randf_range(0.92, 1.45)
					palm_xfs.append(Transform3D(Basis.from_euler(Vector3(tilt.x * 1.5, rot_y, tilt.z * 1.5)).scaled(Vector3(ps, ps, ps)), Vector3(x, y - 0.1, z)))
					_register_obstacle_collider(Vector3(x, y + 3.2, z), 0.36 * ps, 6.4, false)
			elif d_banyan > 0.14 and w_depth < 0.25 and rng.randf() < clampf(d_banyan * 0.96 + 0.14, 0.32, 0.92):
				if (biome == 4 or (biome == 1 and y < 14.0)) and rng.randf() < 0.38:
					var bs := rng.randf_range(0.92, 1.38)
					bamboo_xfs.append(Transform3D(Basis(Vector3.UP, rot_y).scaled(Vector3(bs, bs, bs)), Vector3(x, y - 0.05, z)))
					_register_obstacle_collider(Vector3(x, y + 2.0, z), 0.46, 4.0, false)
				else:
					# Wide 17m-23m Cathedral Banyan umbrella crowns for authentic interlocking Crysis rainforest canopy!
					var tw := rng.randf_range(1.14, 1.64)
					var th := rng.randf_range(0.86, 1.34) * (0.80 if biome == 4 else 1.0)
					banyan_xfs.append(Transform3D(Basis.from_euler(tilt).scaled(Vector3(tw, th, tw)), Vector3(x, y - 0.15, z)))
					_register_obstacle_collider(Vector3(x, y + 3.8, z), 0.68 * tw, 7.6, false)
					if biome in [2, 3] and rng.randf() < 0.26 and absf(x) < 680.0 and absf(z) < 680.0:
						vine_xfs.append(Transform3D(Basis(Vector3.UP, rot_y + 0.8).scaled(Vector3(0.10, 7.5 * th, 0.10)), Vector3(x + rng.randf_range(-2.2, 2.2), y + 7.2 * th, z + rng.randf_range(-2.2, 2.2))))

			# Lush Tropical Mid-Story Stratum: Broadleaf Wild Banana Clumps & Giant Tree-Ferns across the whole archipelago!
			if d_mid > 0.18 and w_depth < 0.15 and (gx_i + gz_i * 3) % 2 == 0:
				var mx := x + rng.randf_range(-3.8, 3.8)
				var mz := z + rng.randf_range(-3.8, 3.8)
				var my := sample_height(mx, mz)
				if my > 0.9 and get_water_depth_at(mx, mz) < 0.12 and not _is_near_clearing_or_landmark(mx, mz):
					if biome in [1, 2, 3] and rng.randf() < 0.58:
						var bans := rng.randf_range(0.92, 1.48)
						banana_xfs.append(Transform3D(Basis(Vector3.UP, rot_y + 1.3).scaled(Vector3(bans, bans, bans)), Vector3(mx, my - 0.05, mz)))
					elif rng.randf() < 0.60:
						var tfs := rng.randf_range(0.92, 1.48)
						treefern_xfs.append(Transform3D(Basis(Vector3.UP, rot_y + 2.1).scaled(Vector3(tfs, tfs, tfs)), Vector3(mx, my - 0.05, mz)))

			# Scatter angular mossy rock outcrops along rivers, headlands & highland ridges
			if (biome == 4 or (y > 18.0 and rng.randf() < 0.06)) and rng.randf() < 0.18 and absf(x) < 1050.0 and absf(z) < 950.0:
				var ors := rng.randf_range(0.65, 1.45)
				var ox := x + rng.randf_range(-3.5, 3.5)
				var oz := z + rng.randf_range(-3.5, 3.5)
				var oy := sample_height(ox, oz)
				outcrop_xfs.append(Transform3D(Basis(Vector3.UP, rot_y + 0.5).scaled(Vector3(ors, ors * 0.85, ors)), Vector3(ox, oy - 0.1, oz)))

	if not is_headless:
		var banyan_mm := _extract_glb_combined_mesh("res://assets/models/flora/cathedral_banyan_tree.glb", {"leaf": _canopy_leaf_mat, "*": _bark_pbr_mat})
		var palm_mm := _extract_glb_combined_mesh("res://assets/models/flora/curved_coconut_palm.glb", {"frond": _palm_frond_mat, "*": _palm_bark_mat})
		var mangrove_mm := _extract_glb_combined_mesh("res://assets/models/flora/coastal_pandanus_mangrove.glb", {"frond": _palm_frond_mat, "*": _bark_pbr_mat})
		var banana_mm := _extract_glb_combined_mesh("res://assets/models/flora/broadleaf_banana_clump.glb", {"leaf": _banana_leaf_mat, "*": _bamboo_culm_mat})
		var treefern_mm := _extract_glb_combined_mesh("res://assets/models/flora/giant_tree_fern.glb", {"frond": _fern_frond_mat, "*": _bark_pbr_mat})
		var bamboo_mm := _extract_glb_combined_mesh("res://assets/models/flora/feathered_bamboo_clump.glb", {"leaf": _bamboo_leaf_mat, "*": _bamboo_culm_mat})
		var charred_mm := _extract_glb_combined_mesh("res://assets/models/island/volcanic_charred_spire.glb", {"*": _volc_cliff_mat})
		var outcrop_mm := _extract_glb_combined_mesh("res://assets/models/geology/angular_jungle_outcrop.glb", {"*": _geol_cliff_mat})
		var vine_mm: Mesh = _make_alpha_liana_mm_mesh() if _liana_vine_mat != null else _make_unit_tapered_cylinder_mesh(Color(0.17, 0.30, 0.13), 0.85)

		# Overstory trees & outcrops use 4x4 spatial sector MultiMeshes with infinite range (0.0) so real 3D trees
		# render from 0m to 4,000m across all peninsulas & offshore islets while frustum-culling off-screen sectors!
		_spawn_chunked_multimesh("CathedralBanyansMM", banyan_mm, banyan_xfs, 0.0, true)
		_spawn_chunked_multimesh("CoconutPalmsMM", palm_mm, palm_xfs, 0.0, true)
		_spawn_chunked_multimesh("CoastalMangrovesMM", mangrove_mm, mangrove_xfs, 0.0, false)
		_spawn_chunked_multimesh("FeatheredBamboosMM", bamboo_mm, bamboo_xfs, 0.0, true)
		_spawn_chunked_multimesh("VolcanicCharredSpiresMM", charred_mm, charred_xfs, 0.0, false)
		_spawn_chunked_multimesh("AngularOutcropsMM", outcrop_mm, outcrop_xfs, 0.0, false)
		# Mid-story banana, tree-ferns & hanging vines use chunk-centered 550m range so local chunks always appear anywhere on the 3km archipelago!
		_spawn_chunked_multimesh("BroadleafBananasMM", banana_mm, banana_xfs, 620.0, false)
		_spawn_chunked_multimesh("GiantTreeFernsMM", treefern_mm, treefern_xfs, 580.0, false)
		_spawn_chunked_multimesh("HangingVinesMM", vine_mm, vine_xfs, 480.0, false)

	# 3) Vaultable Fallen Mossy Logs across jungle trails (`Q5.1B`)
	for log_i: int in range(60):
		var la := rng.randf() * TAU
		var lr := sqrt(rng.randf()) * 520.0
		var lx := cos(la) * lr
		var lz := sin(la) * lr
		if _is_near_clearing_or_landmark(lx, lz) or get_lava_intensity_at(lx, lz) > 0.2:
			continue
		var ly := sample_height(lx, lz)
		if ly < 2.2 or get_water_depth_at(lx, lz) > 0.15 or get_biome_at_position(Vector3(lx, ly, lz)) == 5:
			continue
		var fallen_log := StaticBody3D.new()
		fallen_log.name = "FallenJungleLog_%d" % log_i
		fallen_log.add_to_group("vaultable_obstacles")
		fallen_log.position = Vector3(lx, ly + 0.42, lz)
		fallen_log.rotation.y = rng.randf() * TAU
		var log_mi := _make_colored_cylinder(0.36, 0.42, 4.8, Color(0.22, 0.20, 0.12), Vector3.ZERO)
		if _bark_pbr_mat != null:
			log_mi.material_override = _bark_pbr_mat
		log_mi.rotation_degrees.z = 90.0
		fallen_log.add_child(log_mi)
		fallen_log.add_child(_make_box_collider(Vector3(4.8, 0.85, 0.82), Vector3.ZERO))
		add_child(fallen_log)

	# 4) Player-Centered 25,000+ Wind-Swaying Foliage Streamer + Machete-Destructible Brush
	foliage_streamer = JungleFoliageStreamer.new()
	add_child(foliage_streamer)


func _sample_canopy_density(x: float, z: float) -> Color:
	if _canopy_density_img == null:
		return Color(0.75, 0.0, 0.70, 0.0)
	var u := clampf((x + ISLAND_HALF_SIZE) / (2.0 * ISLAND_HALF_SIZE), 0.0, 1.0)
	var v := clampf((z + ISLAND_HALF_SIZE) / (2.0 * ISLAND_HALF_SIZE), 0.0, 1.0)
	var px := clampi(int(round(u * float(_canopy_density_img.get_width() - 1))), 0, _canopy_density_img.get_width() - 1)
	var py := clampi(int(round(v * float(_canopy_density_img.get_height() - 1))), 0, _canopy_density_img.get_height() - 1)
	return _canopy_density_img.get_pixel(px, py)


func _is_near_clearing_or_landmark(x: float, z: float) -> bool:
	if absf(x) < 16.0 and z > 325.0 and z < 415.0:
		return true
	if absf(x + 30.0) < 16.0 and z > -305.0 and z < -222.0:
		return true
	if absf(x - 208.0) < 16.0 and z > -55.0 and z < -8.0: # Keep LimestoneCaveTunnel entrance trail corridor clear!
		return true
	if Vector2(x - 298.0, z + 68.0).length() < 34.0: # Keep 36m Waterfall face & plunge pool amphitheater open!
		return true
	for spec: Dictionary in CLEARING_SPECS:
		var cp: Vector3 = spec["pos"]
		if Vector2(x - cp.x, z - cp.z).length() < 24.0:
			return true
	for pad: Dictionary in LANDMARK_PADS:
		var pp: Vector3 = pad["pos"]
		if Vector2(x - pp.x, z - pp.z).length() < float(pad["r_flat"]) + 7.0:
			return true
	return false


func _spawn_chunked_multimesh(base_name: String, mesh: Mesh, transforms: Array[Transform3D], vis_end: float = 0.0, cast_shadows: bool = false) -> void:
	if transforms.is_empty() or mesh == null:
		return
	var root := Node3D.new()
	root.name = base_name
	add_child(root)
	# Partition into 4x4 spatial sector chunks (750m x 750m each) with local origins for accurate hardware frustum & distance culling!
	var grid_div: int = 4
	var sector_w: float = (2.0 * ISLAND_HALF_SIZE) / float(grid_div)
	var buckets: Dictionary = {}
	for xf: Transform3D in transforms:
		var bx := clampi(int(floor((xf.origin.x + ISLAND_HALF_SIZE) / sector_w)), 0, grid_div - 1)
		var bz := clampi(int(floor((xf.origin.z + ISLAND_HALF_SIZE) / sector_w)), 0, grid_div - 1)
		var key := Vector2i(bx, bz)
		if not buckets.has(key):
			buckets[key] = []
		(buckets[key] as Array).append(xf)

	for key: Vector2i in buckets.keys():
		var arr: Array = buckets[key]
		if arr.is_empty():
			continue
		var center := Vector3(
			-ISLAND_HALF_SIZE + (float(key.x) + 0.5) * sector_w,
			0.0,
			-ISLAND_HALF_SIZE + (float(key.y) + 0.5) * sector_w
		)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = arr.size()
		for i: int in range(arr.size()):
			var w_xf: Transform3D = arr[i]
			mm.set_instance_transform(i, Transform3D(w_xf.basis, w_xf.origin - center))
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "%s_%d_%d" % [base_name, key.x, key.y]
		mmi.position = center
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if vis_end > 0.0:
			mmi.visibility_range_end = vis_end
			mmi.visibility_range_end_margin = 40.0
			mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		root.add_child(mmi)


func _build_biome_landmarks() -> void:
	var is_headless := DisplayServer.get_name().to_lower().contains("headless")
	var pier_mats := {"rebar": _ruin_rebar_mat, "*": _ruin_concrete_mat}

	# --- SECTOR 1: Overgrown Brutalist Aethelgard Survey Bunker (42, y, 330) ---
	var shack_y := sample_height(42.0, 330.0)
	var shack := StaticBody3D.new()
	shack.name = "CoastalSurveyShack"
	shack.position = Vector3(42.0, shack_y - 0.08, 330.0)
	if not is_headless and ResourceLoader.exists("res://assets/models/island/coastal_survey_bunker.glb"):
		_instantiate_glb_landmark(shack, "res://assets/models/island/coastal_survey_bunker.glb", Vector3.ZERO, Vector3.ZERO, Vector3.ONE, pier_mats, true)
		var b_lamp := OmniLight3D.new()
		b_lamp.position = Vector3(0.4, 2.2, -0.4)
		b_lamp.light_color = Color(0.98, 0.66, 0.28)
		b_lamp.light_energy = 1.85
		b_lamp.omni_range = 8.5
		shack.add_child(b_lamp)
		_attach_quarantine_placard(shack, Vector3(2.8, 0.0, 3.6), -18.0, "AETHELGARD BIO-RESOURCES\nSURVEY BUNKER // POST BRAVO")
	else:
		for w: Array in [
			[Vector3(6.5, 0.25, 5.5), Vector3(0.0, 0.12, 0.0), Color(0.35, 0.26, 0.18)],
			[Vector3(6.5, 3.0, 0.42), Vector3(0.0, 1.6, -2.65), Color(0.42, 0.36, 0.28)],
			[Vector3(0.42, 3.0, 5.5), Vector3(-3.15, 1.6, 0.0), Color(0.42, 0.36, 0.28)],
			[Vector3(0.42, 3.0, 5.5), Vector3(3.15, 1.6, 0.0), Color(0.42, 0.36, 0.28)],
			[Vector3(7.0, 0.36, 6.0), Vector3(0.0, 3.15, 0.0), Color(0.28, 0.22, 0.18)],
		]:
			shack.add_child(_make_colored_box(w[0], w[2], w[1]))
			shack.add_child(_make_box_collider(w[0], w[1]))
	add_child(shack)

	# --- SECTOR 2: Murky Beer's-Law Hydro-Dam Reservoir + Collapsed Viaduct + 16m Steel Watchtower ---
	var marsh_water := MeshInstance3D.new()
	marsh_water.name = "MarshFloodWater"
	if not is_headless and _marsh_water_mat != null:
		marsh_water.mesh = _build_subdivided_marsh_water_mesh()
		marsh_water.material_override = _marsh_water_mat
		marsh_water.position = Vector3(-225.0, MARSH_WATER_Y, 75.0)
	else:
		var mplane := BoxMesh.new()
		mplane.size = Vector3(MARSH_HALF_EXTENT * 2.0, 0.18, MARSH_HALF_EXTENT * 2.0)
		var mmat := StandardMaterial3D.new()
		mmat.albedo_color = Color(0.08, 0.18, 0.13, 0.78)
		mmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mmat.roughness = 0.25
		mplane.material = mmat
		marsh_water.mesh = mplane
		marsh_water.position = Vector3(MARSH_CENTER.x, MARSH_WATER_Y, MARSH_CENTER.y)
	add_child(marsh_water)

	var viaduct_root := Node3D.new()
	viaduct_root.name = "CollapsedMarshViaduct"
	add_child(viaduct_root)
	if not is_headless and ResourceLoader.exists("res://assets/models/lookdev/viaduct_fractured_pier.glb"):
		for vp_spec: Array in [
			[Vector3(-186.0, sample_height(-186.0, 82.0) - 0.35, 82.0), Vector3(0.0, 0.12, 0.02)],
			[Vector3(-200.0, sample_height(-200.0, 80.5) - 0.35, 80.5), Vector3(0.0, -0.05, -0.02)],
			[Vector3(-216.0, sample_height(-216.0, 79.0) - 0.35, 79.0), Vector3(0.0, 0.08, 0.03)],
			[Vector3(-231.0, sample_height(-231.0, 78.0) - 0.35, 78.0), Vector3(0.0, -0.10, -0.02)],
		]:
			_instantiate_glb_landmark(viaduct_root, "res://assets/models/lookdev/viaduct_fractured_pier.glb", vp_spec[0], vp_spec[1], Vector3(1.15, 1.15, 1.15), pier_mats, true)
		for vg_spec: Array in [
			[Vector3(-190.5, MARSH_WATER_Y + 6.9, 81.2), Vector3(0.0, 0.08, -0.05)],
			[Vector3(-204.2, MARSH_WATER_Y + 6.8, 79.8), Vector3(0.0, PI + 0.06, 0.06)],
			[Vector3(-221.5, MARSH_WATER_Y + 6.6, 78.6), Vector3(0.0, 0.05, -0.08)],
		]:
			_instantiate_glb_landmark(viaduct_root, "res://assets/models/lookdev/viaduct_broken_girder.glb", vg_spec[0], vg_spec[1], Vector3(1.15, 1.15, 1.15), pier_mats, true)
	else:
		for rp: Vector2 in [Vector2(-195, 90), Vector2(-215, 70), Vector2(-255, 85), Vector2(-210, 42)]:
			var ry := sample_height(rp.x, rp.y)
			var ruin := StaticBody3D.new()
			ruin.position = Vector3(rp.x, ry, rp.y)
			ruin.add_child(_make_colored_box(Vector3(3.6, 2.8, 0.7), Color(0.38, 0.40, 0.36), Vector3(0, 1.4, 0)))
			ruin.add_child(_make_box_collider(Vector3(3.6, 2.8, 0.7), Vector3(0, 1.4, 0)))
			viaduct_root.add_child(ruin)

	var tw_y := sample_height(-240.0, 55.0)
	var tower := StaticBody3D.new()
	tower.name = "MarshRuinedRadioTower"
	tower.position = Vector3(-240.0, tw_y, 55.0)
	if not is_headless and ResourceLoader.exists("res://assets/models/island/marsh_containment_watchtower.glb"):
		_instantiate_glb_landmark(tower, "res://assets/models/island/marsh_containment_watchtower.glb", Vector3.ZERO, Vector3.ZERO, Vector3.ONE, pier_mats, false)
	var steel := Color(0.36, 0.22, 0.16)
	for leg: Vector3 in [Vector3(-2.0, 8.0, -2.0), Vector3(2.0, 8.0, -2.0), Vector3(-2.0, 8.0, 2.0), Vector3(2.0, 8.0, 2.0)]:
		if is_headless:
			tower.add_child(_make_colored_box(Vector3(0.45, 16.0, 0.45), steel, leg))
		tower.add_child(_make_box_collider(Vector3(0.45, 16.0, 0.45), leg))
	if is_headless:
		tower.add_child(_make_colored_box(Vector3(6.0, 0.38, 6.0), Color(0.32, 0.30, 0.28), Vector3(0, 14.0, 0)))
	tower.add_child(_make_box_collider(Vector3(6.2, 0.38, 6.2), Vector3(0, 14.0, 0)))
	for rung_i: int in range(28):
		var ry := 0.5 + float(rung_i) * 0.49
		var r_box := _make_colored_box(Vector3(0.95, 0.08, 0.08), Color(0.45, 0.30, 0.22), Vector3(0.0, ry, 2.15))
		if _ruin_rebar_mat != null:
			r_box.material_override = _ruin_rebar_mat
		tower.add_child(r_box)
	for rail_x: float in [-0.48, 0.48]:
		var rl_box := _make_colored_box(Vector3(0.08, 14.2, 0.08), Color(0.42, 0.28, 0.20), Vector3(rail_x, 7.1, 2.15))
		if _ruin_rebar_mat != null:
			rl_box.material_override = _ruin_rebar_mat
		tower.add_child(rl_box)
	var landing_col := Color(0.28, 0.25, 0.22)
	var rail_col := Color(0.48, 0.26, 0.18)
	for ld: Array in [
		[Vector3(-3.3, 0.18, 3.3), Vector3(2.4, 0.36, 2.4)],
		[Vector3(3.3, 3.50, 3.3), Vector3(2.4, 0.36, 2.4)],
		[Vector3(3.3, 6.98, -3.3), Vector3(2.4, 0.36, 2.4)],
		[Vector3(-3.3, 10.46, -3.3), Vector3(2.4, 0.36, 2.4)],
		[Vector3(-3.3, 14.0, 3.3), Vector3(2.4, 0.38, 2.8)],
	]:
		var ld_mi := _make_colored_box(ld[1], landing_col, ld[0])
		if _ruin_concrete_mat != null:
			ld_mi.material_override = _ruin_concrete_mat
		tower.add_child(ld_mi)
		tower.add_child(_make_box_collider(ld[1], ld[0]))
	for fl: Array in [
		[Vector3(0.0, 1.85, 3.3), Vector3(6.2, 0.35, 1.8), Vector3(0.0, 0.0, 34.5), Vector3(0.0, 0.65, 0.92), Vector3(6.2, 1.1, 0.08)],
		[Vector3(3.3, 5.32, 0.0), Vector3(1.8, 0.35, 6.2), Vector3(34.5, 0.0, 0.0), Vector3(0.92, 0.65, 0.0), Vector3(0.08, 1.1, 6.2)],
		[Vector3(0.0, 8.80, -3.3), Vector3(6.2, 0.35, 1.8), Vector3(0.0, 0.0, -34.5), Vector3(0.0, 0.65, -0.92), Vector3(6.2, 1.1, 0.08)],
		[Vector3(-3.3, 12.30, 0.0), Vector3(1.8, 0.35, 6.2), Vector3(-34.5, 0.0, 0.0), Vector3(-0.92, 0.65, 0.0), Vector3(0.08, 1.1, 6.2)],
	]:
		var r_mesh := _make_colored_box(fl[1], Color(0.30, 0.24, 0.20), fl[0])
		if _ruin_rebar_mat != null:
			r_mesh.material_override = _ruin_rebar_mat
		r_mesh.rotation_degrees = fl[2]
		tower.add_child(r_mesh)
		var r_col := _make_box_collider(fl[1], fl[0])
		r_col.rotation_degrees = fl[2]
		tower.add_child(r_col)
		var g_mesh := _make_colored_box(fl[4], rail_col, (fl[0] as Vector3) + (fl[3] as Vector3))
		if _ruin_rebar_mat != null:
			g_mesh.material_override = _ruin_rebar_mat
		g_mesh.rotation_degrees = fl[2]
		tower.add_child(g_mesh)
	var tower_light := OmniLight3D.new()
	tower_light.position = Vector3(1.8, 22.8, -1.8)
	tower_light.light_color = Color(1.0, 0.22, 0.16)
	tower_light.light_energy = 5.0
	tower_light.omni_range = 42.0
	tower.add_child(tower_light)
	add_child(tower)

	# --- SECTOR 3: Cliff-Embedded Bio-Containment Cave Portal + Natural Sculpted Damp Limestone Rock Floor (+210, 16.0, -55) ---
	var cave_y := sample_height(210.0, -55.0)
	var cave := StaticBody3D.new()
	cave.name = "LimestoneCaveTunnel"
	cave.position = Vector3(210.0, cave_y, -55.0)
	var stone := Color(0.18, 0.19, 0.18)
	var cave_wall_mat: Material = _cave_rock_floor_mat if _cave_rock_floor_mat != null else _geol_cliff_mat
	for cw: Array in [
		[Vector3(2.4, 7.2, 29.0), Vector3(-8.4, 3.6, -2.2)],
		[Vector3(2.4, 7.2, 29.0), Vector3(8.4, 3.6, -2.2)],
		[Vector3(19.2, 7.2, 2.6), Vector3(0.0, 3.6, -16.0)],
		[Vector3(19.2, 2.2, 29.0), Vector3(0.0, 7.4, -2.2)],
		[Vector3(2.2, 6.2, 2.2), Vector3(-2.5, 3.1, -4.0)],
		[Vector3(2.0, 5.8, 2.0), Vector3(3.2, 2.9, -9.0)],
	]:
		var cw_mi := _make_colored_box(cw[0], stone, cw[1])
		if cave_wall_mat != null:
			cw_mi.material_override = cave_wall_mat
		cave.add_child(cw_mi)
		cave.add_child(_make_box_collider(cw[0], cw[1]))
	# Natural sculpted uneven damp limestone rock cave floor (ZERO manmade concrete slab & ZERO grass inside cave!)
	_build_natural_cave_rock_floor(cave, "CaveNaturalRockFloor", 8.6, -15.6, 20.2, 0.24, cave_wall_mat, 30301)
	if not is_headless:
		# Scatter natural limestone floor rock ledges & damp karst boulders along the tunnel walls
		var cave_rock_rng := RandomNumberGenerator.new()
		cave_rock_rng.seed = 30309
		if ResourceLoader.exists("res://assets/models/geology/angular_jungle_outcrop.glb"):
			for rk_pos: Vector3 in [
				Vector3(-6.2, 0.15, 11.5), Vector3(6.4, 0.12, 8.2), Vector3(-6.4, 0.15, 2.5),
				Vector3(6.0, 0.15, -3.5), Vector3(-5.8, 0.12, -10.8), Vector3(5.6, 0.12, -12.5),
			]:
				var r_scl := Vector3(cave_rock_rng.randf_range(0.65, 1.05), cave_rock_rng.randf_range(0.45, 0.78), cave_rock_rng.randf_range(0.70, 1.15))
				_instantiate_glb_landmark(cave, "res://assets/models/geology/angular_jungle_outcrop.glb", rk_pos, Vector3(0.0, cave_rock_rng.randf() * TAU, 0.0), r_scl, {"*": cave_wall_mat}, true)
		# Bury the interior chamber completely inside the 62m natural karst cliff massif (flush with the +16.8m concrete portal!)
		if ResourceLoader.exists("res://assets/models/geology/cliff_embedded_cave_hood.glb"):
			_instantiate_glb_landmark(cave, "res://assets/models/geology/cliff_embedded_cave_hood.glb", Vector3(0.0, -0.4, 5.4), Vector3.ZERO, Vector3(1.28, 1.32, 1.26), {"*": _geol_cliff_mat}, true)
		if ResourceLoader.exists("res://assets/models/island/cave_ribbed_tunnel_portal.glb"):
			_instantiate_glb_landmark(cave, "res://assets/models/island/cave_ribbed_tunnel_portal.glb", Vector3(0.0, -0.05, 16.8), Vector3.ZERO, Vector3.ONE, {"bark": _bark_pbr_mat, "*": _ruin_concrete_mat}, true)
			_attach_quarantine_placard(cave, Vector3(-6.8, 0.0, 19.8), 14.0, "SECTOR 03 // SUBTERRANEAN CONTAINMENT\nAUTHORIZED BIO-HAZARD ACCESS ONLY")
			var cave_bounce := OmniLight3D.new()
			cave_bounce.position = Vector3(0.0, 2.8, 11.5)
			cave_bounce.light_color = Color(0.95, 0.66, 0.32)
			cave_bounce.light_energy = 2.2
			cave_bounce.omni_range = 20.0
			cave.add_child(cave_bounce)
			var cave_deep := OmniLight3D.new()
			cave_deep.position = Vector3(0.0, 3.6, -4.5)
			cave_deep.light_color = Color(0.55, 0.72, 0.85)
			cave_deep.light_energy = 1.65
			cave_deep.omni_range = 22.0
			cave.add_child(cave_deep)
	add_child(cave)

	# --- SECTOR 4: Walkable Suspended Rope Bridge + Sculpted Geological Canyon Cliff Escarpments (ZERO BoxMesh bricks!) ---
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

	var strata_root := StaticBody3D.new()
	strata_root.name = "HighlandRavineStrata"
	strata_root.collision_layer = 1
	var strata_rng := RandomNumberGenerator.new()
	strata_rng.seed = 20261216
	for sx_i: int in range(-215, 145, 18):
		var sx := float(sx_i) + strata_rng.randf_range(-2.0, 2.0)
		if absf(sx + 30.0) < 16.0:
			continue
		for wall_sign: float in [-1.0, 1.0]:
			var sz := -264.0 + wall_sign * 21.0
			var sy := sample_height(sx, -264.0) - 1.5
			var yaw := (0.0 if wall_sign < 0.0 else PI) + strata_rng.randf_range(-0.12, 0.12)
			var scl := Vector3(strata_rng.randf_range(0.95, 1.15), strata_rng.randf_range(0.92, 1.18), 1.0)
			if ResourceLoader.exists("res://assets/models/geology/canyon_cliff_escarpment_28m.glb"):
				_instantiate_glb_landmark(strata_root, "res://assets/models/geology/canyon_cliff_escarpment_28m.glb", Vector3(sx, sy, sz), Vector3(0.0, yaw, 0.0), scl, {"*": _geol_cliff_mat}, true)
	add_child(strata_root)

	# --- SECTOR 5: Shattered Geodesic Survey Dome (scaled <=12m tall, weathered dark steel — Crysis 3 callback!) + Cliff-Embedded Sanctuary Cavern ---
	if not is_headless and ResourceLoader.exists("res://assets/models/island/caldera_shattered_geodome.glb"):
		var dome_root := Node3D.new()
		dome_root.name = "ShatteredCalderaGeodome"
		add_child(dome_root)
		for dr: Array in [
			[Vector3(-24.0, sample_height(-24.0, -396.0) - 0.35, -396.0), Vector3(0.0, 0.28, 0.0)],
			[Vector3(24.0, sample_height(24.0, -404.0) - 0.35, -404.0), Vector3(0.0, PI - 0.32, 0.0)],
			[Vector3(-12.0, sample_height(-12.0, -424.0) - 0.35, -424.0), Vector3(0.0, 1.15, 0.0)],
		]:
			_instantiate_glb_landmark(dome_root, "res://assets/models/island/caldera_shattered_geodome.glb", dr[0], dr[1], Vector3(0.46, 0.44, 0.46), {"rebar": _volc_cliff_mat, "*": _volc_cliff_mat}, true)

	var sanc_y := sample_height(0.0, -475.0)
	var sanctuary := StaticBody3D.new()
	sanctuary.name = "HeartlandSanctuaryCave"
	sanctuary.position = Vector3(0.0, sanc_y, -475.0)
	var obsidian := Color(0.11, 0.10, 0.13)
	for sw: Array in [
		[Vector3(2.6, 8.2, 26.5), Vector3(-11.8, 4.1, -1.8)],
		[Vector3(2.6, 8.2, 26.5), Vector3(11.8, 4.1, -1.8)],
		[Vector3(26.2, 8.2, 3.0), Vector3(0.0, 4.1, -14.5)],
		[Vector3(9.8, 2.4, 26.5), Vector3(-8.2, 8.6, -1.8)],
		[Vector3(9.8, 2.4, 26.5), Vector3(8.2, 8.6, -1.8)],
		[Vector3(6.6, 2.4, 9.5), Vector3(0.0, 8.6, -10.2)],
		[Vector3(6.6, 2.4, 7.5), Vector3(0.0, 8.6, 7.8)],
	]:
		var sw_mi := _make_colored_box(sw[0], obsidian, sw[1])
		if _volc_cliff_mat != null:
			sw_mi.material_override = _volc_cliff_mat
		sanctuary.add_child(sw_mi)
		sanctuary.add_child(_make_box_collider(sw[0], sw[1]))
	# Natural sculpted dark volcanic basalt rock floor inside Heartland Sanctuary Cave!
	var sanc_floor_mat: Material = _sanc_rock_floor_mat if _sanc_rock_floor_mat != null else _volc_cliff_mat
	_build_natural_cave_rock_floor(sanctuary, "SanctuaryNaturalRockFloor", 11.4, -14.2, 17.5, 0.22, sanc_floor_mat, 50501)
	if not is_headless:
		# Bury HeartlandSanctuaryCave completely inside the towering northern volcanic crater cliff wall!
		if ResourceLoader.exists("res://assets/models/geology/cliff_embedded_cave_hood.glb"):
			_instantiate_glb_landmark(sanctuary, "res://assets/models/geology/cliff_embedded_cave_hood.glb", Vector3(0.0, -0.4, 2.6), Vector3.ZERO, Vector3(1.30, 1.32, 1.24), {"*": _volc_cliff_mat}, true)
		if ResourceLoader.exists("res://assets/models/island/sanctuary_sunshaft_portal.glb"):
			_instantiate_glb_landmark(sanctuary, "res://assets/models/island/sanctuary_sunshaft_portal.glb", Vector3(0.0, -0.1, 15.2), Vector3.ZERO, Vector3.ONE, {"*": _volc_cliff_mat}, true)
		var sanc_fill := OmniLight3D.new()
		sanc_fill.position = Vector3(0.0, 4.4, 2.5)
		sanc_fill.light_color = Color(1.0, 0.64, 0.28)
		sanc_fill.light_energy = 2.8
		sanc_fill.omni_range = 28.0
		sanctuary.add_child(sanc_fill)
		var sanc_entry := OmniLight3D.new()
		sanc_entry.position = Vector3(0.0, 3.5, 14.0)
		sanc_entry.light_color = Color(1.0, 0.48, 0.18)
		sanc_entry.light_energy = 2.1
		sanc_entry.omni_range = 24.0
		sanctuary.add_child(sanc_entry)
	if not is_headless and ResourceLoader.exists("res://shaders/lookdev_godray_shaft.gdshader"):
		_sanctuary_sunbeam = MeshInstance3D.new()
		var scyl := CylinderMesh.new()
		scyl.top_radius = 1.9
		scyl.bottom_radius = 4.6
		scyl.height = 11.5
		scyl.radial_segments = 20
		scyl.cap_top = false
		scyl.cap_bottom = false
		var b_sm := ShaderMaterial.new()
		b_sm.shader = load("res://shaders/lookdev_godray_shaft.gdshader") as Shader
		b_sm.set_shader_parameter("shaft_color", Color(0.95, 0.72, 0.36, 0.18))
		_sanctuary_sunbeam.mesh = scyl
		_sanctuary_sunbeam.material_override = b_sm
		_sanctuary_sunbeam.position = Vector3(0.0, 4.9, -0.5)
		_sanctuary_sunbeam.rotation_degrees = Vector3(12.0, 0.0, -8.0)
		_sanctuary_sunbeam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sanctuary.add_child(_sanctuary_sunbeam)
	var sanc_light := OmniLight3D.new()
	sanc_light.position = Vector3(0.0, 3.8, -1.5)
	sanc_light.light_color = Color(0.91, 0.66, 0.34)
	sanc_light.light_energy = 2.65
	sanc_light.omni_range = 24.0
	sanctuary.add_child(sanc_light)
	add_child(sanctuary)

	# Act III Interactables & Strict Two-Layer Mystery Spoiler Gate!
	var dead_alpha_prop := _create_interactable("dead_alpha_inspection", Vector3(-4.5, sanc_y, -478.0), Vector3(1.8, 1.0, 1.8), Color(0.6, 0.15, 0.15))
	add_child(dead_alpha_prop)
	_act3_gated_props.append(dead_alpha_prop)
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
			"title": "POST BRAVO DISPATCH — VET WORKSTATION SEIZURE",
			"body": "INTERNAL NOTICE: Corporate Security confiscated Chief Vet Dr. M. Sato's blood-panel drives and locked outbound Marsh Tower relays.\nOur standard tranquilizer cases were replaced overnight with sealed 'Neural Sample Extractor' injectors bearing hazmat-disposal serials.\nDr. Sato fled north toward the Caldera caves carrying her hardcopy lab binder.",
		},
		{
			"id": "log_04_limestone_cave",
			"pos": Vector3(204.0, sample_height(204.0, -37.0), -37.0),
			"title": "SECURITY LOG — SPEAR-MAKER OBSERVATIONS",
			"body": "The Chimpanzees in the caves weren't hostile when we arrived—they were hiding their young.\nAfter Contractor #408 shot their older male, survivors watched how he reloaded, stole two flashbangs from his tent, and started sharpening sticks.\nThey aren't acting rabid. They're studying how we hunt.",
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
			"title": "DR. M. SATO — SIGNED PCR DOSSIER & LAB ID #04-SATO",
			"body": "[CLIPPED PHOTO ID: DR. M. SATO — CHIEF WILDLIFE PATHOLOGIST, POST BRAVO]\nCERTIFIED PCR ASSAY (ALL 10 HOMINOIDEA SPECIES): 0.00% VIRAL LOAD. THERE IS NO STRAIN-09 ON PELAGUS ISLAND.\nAethelgard fabricated the outbreak to void the UN Sanctuary Charter for rare-earth strip mining. Your 'Sample Extractors' are lethal neurotoxin syringes—and Clean Sweep is erasing the last healthy witnesses.",
		},
	]
	for fl: Dictionary in field_logs:
		var fid := str(fl["id"])
		var log_prop := _create_field_log_prop(fid, fl["pos"], str(fl["title"]), str(fl["body"]))
		if fid == "log_06_sanctuary_cave":
			_attach_dr_sato_id_badge_visual(log_prop)
			_act3_gated_props.append(log_prop)
		add_child(log_prop)


func _build_survey_ziplines_and_crysis_micro_sites() -> void:
	var is_headless := DisplayServer.get_name().to_lower().contains("headless")

	# 1) 5 Overgrown Aethelgard Steel Survey Cable Ziplines (`[E] Ride Survey Zipline` — Locked Decision #2-B!)
	survey_ziplines.clear()
	var zip_specs: Array[Dictionary] = [
		{"title": "Cloud-Bamboo Chasm -> Banyan Waterfall Valley", "a": Vector2(-50.0, -196.0), "b": Vector2(126.0, -18.0)},
		{"title": "Hydro-Dam Ridge -> Crescent Palm Bay", "a": Vector2(-136.0, 152.0), "b": Vector2(-34.0, 358.0)},
		{"title": "Eastern Karst Sea-Cliff -> Sandbar Causeway", "a": Vector2(598.0, 250.0), "b": Vector2(442.0, 442.0)},
		{"title": "North Chasm Terrace -> Caldera Magma Pass", "a": Vector2(-22.0, -296.0), "b": Vector2(18.0, -332.0)},
		{"title": "Offshore Islet Beacon -> Marine Supply Dock", "a": Vector2(946.0, 642.0), "b": Vector2(798.0, 574.0)},
	]
	for zs: Dictionary in zip_specs:
		var pa2: Vector2 = zs["a"]
		var pb2: Vector2 = zs["b"]
		var a3 := Vector3(pa2.x, sample_height(pa2.x, pa2.y), pa2.y)
		var b3 := Vector3(pb2.x, sample_height(pb2.x, pb2.y), pb2.y)
		var zl := SurveyZipline.new()
		zl.name = "SurveyZipline_%d" % (survey_ziplines.size() + 1)
		zl.setup_zipline(str(zs["title"]), a3, b3, _ruin_concrete_mat, _ruin_rebar_mat)
		add_child(zl)
		survey_ziplines.append(zl)

	# 2) 6 Overgrown Crysis-Style Environmental Storytelling Micro-Sites (Locked Decision #1-A & #3-B!)
	var micro_root := Node3D.new()
	micro_root.name = "CrysisStorytellingMicroSites"
	add_child(micro_root)
	var barge_mats := {"concrete": _ruin_concrete_mat, "*": _ruin_rebar_mat}

	# Micro-Site #1: SE Offshore Reef Islet — Weathered Abandoned Marine Supply Pier (extending over REAL turquoise lagoon water!),
	# Seabed-Anchored Pilings, Shoreline-Seated Beached Rusted Barge & Weathered Sandbar Causeway Pilings!
	var shore_pt := Vector3(773.5, 0.0, 559.5)
	var sea_pt := Vector3(749.5, 0.0, 545.5)
	var dir_sea := (sea_pt - shore_pt).normalized()
	var pier_len := shore_pt.distance_to(sea_pt) # ~27.8m extending cleanly out over lagoon water (seabed -0.60m..-1.15m)!
	var pier_deck_y := 1.12
	var pier_basis := Basis.looking_at(dir_sea, Vector3.UP)
	var islet_dock := StaticBody3D.new()
	islet_dock.name = "OffshoreIsletMarineDock"
	islet_dock.position = shore_pt
	islet_dock.basis = pier_basis

	var pier_wood_mat := StandardMaterial3D.new()
	pier_wood_mat.albedo_color = Color(0.34, 0.30, 0.24)
	pier_wood_mat.roughness = 0.92
	if not is_headless and ResourceLoader.exists("res://assets/textures/pbr/bark/albedo.jpg"):
		pier_wood_mat.albedo_texture = _load_tex("res://assets/textures/pbr/bark/albedo.jpg")
		pier_wood_mat.normal_enabled = true
		pier_wood_mat.normal_texture = _load_tex("res://assets/textures/pbr/bark/normal.png")
	var pier_dark_mat := pier_wood_mat.duplicate() as StandardMaterial3D
	pier_dark_mat.albedo_color = Color(0.22, 0.20, 0.17)

	# Shore approach ramp from dry beach sand (d=0, y=shore_h) smoothly DOWN onto pier deck (d=4.8, y=pier_deck_y)!
	var shore_h := sample_height(shore_pt.x, shore_pt.z)
	var ramp_mid_y := (shore_h + pier_deck_y) * 0.5 - 0.10
	var ramp_pitch := -atan2(pier_deck_y - shore_h, 4.8)
	var ramp_mi := _make_colored_box(Vector3(3.9, 0.24, 5.4), Color(0.32, 0.28, 0.22), Vector3(0.0, ramp_mid_y, -2.4))
	ramp_mi.material_override = pier_wood_mat
	ramp_mi.rotation.x = ramp_pitch
	islet_dock.add_child(ramp_mi)
	var ramp_col := _make_box_collider(Vector3(3.9, 0.30, 5.4), Vector3(0.0, ramp_mid_y, -2.4))
	ramp_col.rotation.x = ramp_pitch
	islet_dock.add_child(ramp_col)

	# Longitudinal timber stringers & continuous walkable collision slab over water (d=4.4..pier_len)
	var water_span := pier_len - 4.4
	var span_mid_z := -(4.4 + water_span * 0.5)
	for sx_b: float in [-1.55, 0.0, 1.55]:
		var beam_mi := _make_colored_box(Vector3(0.28, 0.34, water_span), Color(0.22, 0.20, 0.17), Vector3(sx_b, pier_deck_y - 0.22, span_mid_z))
		beam_mi.material_override = pier_dark_mat
		islet_dock.add_child(beam_mi)
	islet_dock.add_child(_make_box_collider(Vector3(4.0, 0.34, water_span), Vector3(0.0, pier_deck_y - 0.05, span_mid_z)))

	# Individual weathered timber pier planks with subtle aged unevenness
	var pier_rng := RandomNumberGenerator.new()
	pier_rng.seed = 1042026
	var n_dock_planks := 34
	for dpi: int in range(n_dock_planks):
		var pz_loc := -lerpf(4.6, pier_len - 0.35, float(dpi) / float(n_dock_planks - 1))
		var pw := pier_rng.randf_range(3.85, 4.10)
		var dp_mi := _make_colored_box(Vector3(pw, 0.12, 0.56), Color(0.34, 0.30, 0.24), Vector3(pier_rng.randf_range(-0.05, 0.05), pier_deck_y + pier_rng.randf_range(-0.02, 0.02), pz_loc))
		dp_mi.material_override = pier_wood_mat if (dpi % 3 != 0) else pier_dark_mat
		dp_mi.rotation = Vector3(pier_rng.randf_range(-0.02, 0.02), pier_rng.randf_range(-0.03, 0.03), pier_rng.randf_range(-0.015, 0.015))
		islet_dock.add_child(dp_mi)

	# 12 real seabed-anchored weathered timber/concrete pilings (6 pairs every ~4.2m, plunging 1.5m into seabed!)
	var pier_piling_depths: Array[float] = [5.4, 9.6, 13.8, 18.0, 22.2, 26.8]
	for p_dist: float in pier_piling_depths:
		for x_side: float in [-1.82, 1.82]:
			var loc_p := Vector3(x_side, 0.0, -p_dist)
			var w_p := shore_pt + pier_basis * loc_p
			var sb_y := sample_height(w_p.x, w_p.z)
			var top_y := pier_deck_y + (0.68 if p_dist > 12.0 else 0.35)
			var bot_y := minf(sb_y - 1.45, -1.8)
			var p_h := maxf(1.8, top_y - bot_y)
			var p_mid_y := (top_y + bot_y) * 0.5
			var pil_mi := _make_colored_cylinder(0.22, 0.26, p_h, Color(0.24, 0.22, 0.19), Vector3(x_side, p_mid_y, -p_dist))
			pil_mi.name = "PierPiling_%.0f_%s" % [p_dist, "L" if x_side < 0.0 else "R"]
			pil_mi.material_override = _ruin_concrete_mat if _ruin_concrete_mat != null else pier_dark_mat
			islet_dock.add_child(pil_mi)
			islet_dock.add_child(_make_cylinder_collider(0.27, p_h, Vector3(x_side, p_mid_y, -p_dist)))

	if not is_headless:
		_attach_quarantine_placard(islet_dock, Vector3(2.2, shore_h + 0.1, -1.2), -35.0, "POST BRAVO MARINE PIER\nSUPPLY VESSEL QUARANTINED")
	micro_root.add_child(islet_dock)

	# Re-seated Beached Rusted Research Barge cleanly grounded on the wet lagoon shoreline beside the pier (keel 0.25m in sand!)
	var barge_pos := Vector3(774.5, sample_height(774.5, 546.5) - 0.24, 546.5)
	var barge_root := Node3D.new()
	barge_root.name = "BeachedRustedBarge"
	barge_root.position = barge_pos
	if not is_headless and ResourceLoader.exists("res://assets/models/geology/beached_rusted_barge.glb"):
		_instantiate_glb_landmark(barge_root, "res://assets/models/geology/beached_rusted_barge.glb", Vector3.ZERO, Vector3(0.05, -0.78, -0.16), Vector3(0.95, 0.95, 0.95), barge_mats, true)
	micro_root.add_child(barge_root)

	# Weathered Abandoned Timber & Eroded Concrete Causeway Pilings anchored deep into the Turquoise Sandbar!
	for cp_i: int in range(4):
		var cp_pts: Array[Vector2] = [Vector2(475.0, 462.0), Vector2(548.0, 492.0), Vector2(635.0, 522.0), Vector2(718.0, 548.0)]
		var cp_pt := cp_pts[cp_i]
		var cpy := sample_height(cp_pt.x, cp_pt.y)
		var stub := StaticBody3D.new()
		stub.name = "SandbarCausewayPiling_%d" % cp_i
		stub.position = Vector3(cp_pt.x, 0.0, cp_pt.y)
		var pil_top := 1.15 + float(cp_i % 2) * 0.35
		var pil_bot := cpy - 1.35
		var pil_h := maxf(1.8, pil_top - pil_bot)
		for side_off: Vector2 in [Vector2(-1.1, 0.5), Vector2(1.1, -0.5)]:
			var post_mi := _make_colored_cylinder(0.20, 0.24, pil_h, Color(0.28, 0.25, 0.20), Vector3(side_off.x, (pil_top + pil_bot) * 0.5, side_off.y))
			post_mi.material_override = _ruin_concrete_mat if _ruin_concrete_mat != null else pier_dark_mat
			post_mi.rotation_degrees = Vector3(4.5 * (1.0 if side_off.x > 0.0 else -1.0), float(cp_i) * 28.0, -6.0)
			stub.add_child(post_mi)
			stub.add_child(_make_cylinder_collider(0.26, pil_h, Vector3(side_off.x, (pil_top + pil_bot) * 0.5, side_off.y)))
		if cp_i % 2 == 0:
			var xbar := _make_colored_box(Vector3(2.8, 0.22, 0.26), Color(0.26, 0.22, 0.17), Vector3(0.0, 0.72, 0.0))
			xbar.material_override = pier_dark_mat
			xbar.rotation_degrees = Vector3(2.0, -24.0, -5.0)
			stub.add_child(xbar)
		micro_root.add_child(stub)

	# Offshore Islet Cliff Beacon Tower at (955, 26.0, 650)
	var bcn_y := sample_height(955.0, 650.0)
	var islet_bcn := StaticBody3D.new()
	islet_bcn.name = "OffshoreIsletBeaconTower"
	islet_bcn.position = Vector3(955.0, bcn_y, 650.0)
	var bm_post := _make_colored_cylinder(0.22, 0.42, 9.5, Color(0.38, 0.24, 0.16), Vector3(0.0, 4.75, 0.0))
	if _ruin_rebar_mat != null:
		bm_post.material_override = _ruin_rebar_mat
	islet_bcn.add_child(bm_post)
	islet_bcn.add_child(_make_cylinder_collider(0.45, 9.5, Vector3(0.0, 4.75, 0.0)))
	var bcn_l := OmniLight3D.new()
	bcn_l.position = Vector3(0.0, 9.8, 0.0)
	bcn_l.light_color = Color(1.0, 0.52, 0.14)
	bcn_l.light_energy = 4.5
	bcn_l.omni_range = 38.0
	islet_bcn.add_child(bcn_l)
	micro_root.add_child(islet_bcn)

	if is_headless:
		return

	# Micro-Site #2: SW Coral Lagoon Shelf — Beached Rusted Cargo Barge (-195, y, 495)
	if ResourceLoader.exists("res://assets/models/geology/beached_rusted_barge.glb"):
		var bg_y := sample_height(-195.0, 495.0)
		_instantiate_glb_landmark(micro_root, "res://assets/models/geology/beached_rusted_barge.glb", Vector3(-195.0, bg_y - 0.15, 495.0), Vector3(-0.05, 0.88, 0.13), Vector3(1.15, 1.15, 1.15), barge_mats, true)

	# Micro-Site #3: Western Tidal Mangrove Delta — Rotting Timber Stilt-Dock (-485, y, 118)
	var stilt := StaticBody3D.new()
	stilt.name = "MangroveRottingStiltDock"
	stilt.position = Vector3(-485.0, sample_height(-485.0, 118.0), 118.0)
	var plank := _make_colored_box(Vector3(7.5, 0.25, 3.2), Color(0.28, 0.21, 0.14), Vector3(0.0, 1.35, 0.0))
	if _bark_pbr_mat != null:
		plank.material_override = _bark_pbr_mat
	stilt.add_child(plank)
	stilt.add_child(_make_box_collider(Vector3(7.5, 0.35, 3.2), Vector3(0.0, 1.35, 0.0)))
	micro_root.add_child(stilt)

	# Micro-Site #4: S3 36m Waterfall Plunge Pool — Collapsed Wooden Footbridge (316, 11.3, -50)
	var wf_br := StaticBody3D.new()
	wf_br.name = "WaterfallCollapsedFootbridge"
	wf_br.position = Vector3(316.0, WATERFALL_PLUNGE_WATER_Y + 0.25, -50.0)
	for side_b: float in [-1.0, 1.0]:
		var span := _make_colored_box(Vector3(5.2, 0.24, 1.8), Color(0.30, 0.22, 0.14), Vector3(side_b * 4.2, 0.4, 0.0))
		if _bark_pbr_mat != null:
			span.material_override = _bark_pbr_mat
		span.rotation_degrees.z = -side_b * 16.0
		wf_br.add_child(span)
		wf_br.add_child(_make_box_collider(Vector3(5.2, 0.36, 1.8), Vector3(side_b * 4.2, 0.4, 0.0)))
	micro_root.add_child(wf_br)

	# Micro-Site #5: East Karst Sea-Cliff Outpost [C7] — Overgrown Weather-Radar Dish Post (626, y, 224)
	if ResourceLoader.exists("res://assets/models/lookdev/quarantine_bunker_shell.glb"):
		_instantiate_glb_landmark(micro_root, "res://assets/models/lookdev/quarantine_bunker_shell.glb", Vector3(626.0, sample_height(626.0, 224.0) - 0.1, 224.0), Vector3(0.0, -0.75, 0.0), Vector3(0.85, 0.85, 0.85), {"*": _ruin_concrete_mat}, true)

	# Micro-Site #6: Volcano Flank — Abandoned Geothermal Core-Drill Rig (-78, y, -366)
	var drill := StaticBody3D.new()
	drill.name = "AbandonedGeothermalDrillRig"
	drill.position = Vector3(-78.0, sample_height(-78.0, -366.0), -366.0)
	var d_base := _make_colored_box(Vector3(4.2, 0.55, 4.2), Color(0.32, 0.32, 0.34), Vector3(0.0, 0.25, 0.0))
	if _ruin_concrete_mat != null:
		d_base.material_override = _ruin_concrete_mat
	drill.add_child(d_base)
	var d_mast := _make_colored_cylinder(0.18, 0.38, 8.2, Color(0.38, 0.22, 0.16), Vector3(0.0, 4.3, 0.0))
	if _ruin_rebar_mat != null:
		d_mast.material_override = _ruin_rebar_mat
	d_mast.rotation_degrees.z = 9.0
	drill.add_child(d_mast)
	drill.add_child(_make_box_collider(Vector3(4.2, 2.2, 4.2), Vector3(0.0, 1.1, 0.0)))
	micro_root.add_child(drill)


func _build_ambient_tropical_life() -> void:
	ambient_life = AmbientTropicalLife.new()
	add_child(ambient_life)


func _build_clearing_nodes_and_forward_camp() -> void:
	clearing_nodes.clear()
	var active_pos: Vector3 = CLEARING_SPECS[0]["pos"]
	for idx: int in range(CLEARING_SPECS.size()):
		var spec: Dictionary = CLEARING_SPECS[idx]
		var c_idx: int = int(spec.get("index", idx + 1))
		var node := CampClearingNode.new()
		node.clearing_index = c_idx
		node.clearing_sector = int(spec["sector"])
		node.clearing_name = str(spec["name"])
		node.position = spec["pos"]
		node.island_ref = self
		node.name = "ClearingNode_%d" % c_idx
		add_child(node)
		var is_active: bool = (c_idx == active_clearing_index)
		node.set_active_camp(is_active)
		if is_active:
			active_pos = node.position
			active_clearing_sector = node.clearing_sector
		clearing_nodes.append(node)

	camp = ForwardCamp.new()
	camp.name = "ForwardCamp"
	camp.sector_number = active_clearing_sector
	camp.position = active_pos
	add_child(camp)

	var is_headless_camp := DisplayServer.get_name().to_lower().contains("headless")
	var tent := StaticBody3D.new()
	tent.name = "TentStructure"
	var pole_col := Color(0.24, 0.22, 0.20)
	if not is_headless_camp and ResourceLoader.exists("res://assets/models/lookdev/draped_canvas_tent.glb"):
		_instantiate_glb_landmark(tent, "res://assets/models/lookdev/draped_canvas_tent.glb", Vector3(0.0, -0.02, 0.0), Vector3.ZERO, Vector3.ONE, {"pole": _vm_pole_mat, "*": _tent_cloth_mat}, false)
		for side_s: float in [-1.0, 1.0]:
			var sw := CollisionShape3D.new()
			var sbs := BoxShape3D.new()
			sbs.size = Vector3(0.38, 2.55, 3.65)
			sw.shape = sbs
			sw.position = Vector3(side_s * 1.15, 1.15, 0.0)
			sw.rotation.z = -side_s * 0.68
			tent.add_child(sw)
		tent.add_child(_make_box_collider(Vector3(3.85, 2.35, 0.38), Vector3(0.0, 1.12, -1.82)))
		tent.add_child(_make_box_collider(Vector3(2.4, 0.36, 3.75), Vector3(0.0, 2.38, 0.0)))
	else:
		var tent_col := Color(0.36, 0.40, 0.28)
		tent.add_child(_make_colored_box(Vector3(4.2, 0.05, 3.6), Color(0.22, 0.24, 0.19), Vector3(0.0, 0.025, 0.0)))
		for wall_spec: Array in [
			[Vector3(4.4, 2.1, 0.38), Vector3(0.0, 1.05, -1.8)],
			[Vector3(0.38, 2.1, 3.6), Vector3(-2.1, 1.05, 0.0)],
			[Vector3(0.38, 2.1, 3.6), Vector3(2.1, 1.05, 0.0)],
		]:
			tent.add_child(_make_colored_box(wall_spec[0], tent_col, wall_spec[1]))
			tent.add_child(_make_box_collider(wall_spec[0], wall_spec[1]))
		tent.add_child(_make_box_collider(Vector3(4.4, 0.36, 3.8), Vector3(0.0, 2.45, 0.0)))
	var tent_lamp := OmniLight3D.new()
	tent_lamp.position = Vector3(0.0, 2.05, -0.35)
	tent_lamp.light_color = Color(1.0, 0.78, 0.42)
	tent_lamp.light_energy = 1.95
	tent_lamp.omni_range = 8.5
	tent.add_child(tent_lamp)
	camp.add_child(tent)

	var bedroll := CampBedroll.new()
	bedroll.position = Vector3(-0.95, 0.04, -0.25)
	camp.add_child(bedroll)
	camp.bedroll = bedroll

	var camp_term := _create_interactable("camp_tracking_terminal", Vector3(1.15, 0.05, -1.05), Vector3(0.68, 0.92, 0.48), Color(0.16, 0.48, 0.58))
	camp_term.name = "BaseCampTrackingTerminal"
	var screen_glow := _make_colored_box(Vector3(0.52, 0.34, 0.05), Color(0.22, 0.92, 0.78), Vector3(0.0, 0.96, 0.22))
	var sg_mat := (screen_glow.mesh as BoxMesh).material as StandardMaterial3D
	sg_mat.emission_enabled = true
	sg_mat.emission = Color(0.18, 0.85, 0.72)
	camp_term.add_child(screen_glow)
	camp.add_child(camp_term)

	var gen := CampGenerator.new()
	gen.name = "CampGenerator"
	gen.position = Vector3(-4.2, 0.0, 2.0)
	if not is_headless_camp and ResourceLoader.exists("res://assets/models/island/camp_generator_unit.glb"):
		var red_tank_mat := StandardMaterial3D.new()
		red_tank_mat.albedo_color = Color(0.76, 0.16, 0.14)
		red_tank_mat.roughness = 0.36
		red_tank_mat.metallic = 0.30
		_instantiate_glb_landmark(gen, "res://assets/models/island/camp_generator_unit.glb", Vector3.ZERO, Vector3.ZERO, Vector3.ONE, {"tank": red_tank_mat, "*": _vm_pole_mat}, false)
	else:
		gen.add_child(_make_colored_box(Vector3(1.05, 0.52, 0.72), Color(0.22, 0.24, 0.26), Vector3(0, 0.28, 0)))
		gen.add_child(_make_colored_box(Vector3(0.92, 0.26, 0.62), Color(0.78, 0.18, 0.14), Vector3(0, 0.68, 0)))
	gen.add_child(_make_box_collider(Vector3(1.12, 0.95, 0.82), Vector3(0, 0.475, 0)))
	camp.add_child(gen)

	var cooler := CryoCooler.new()
	cooler.name = "CryoCooler"
	cooler.position = Vector3(3.2, 0.0, 1.6)
	if not is_headless_camp and ResourceLoader.exists("res://assets/models/island/camp_cryo_cooler_chassis.glb"):
		var cryo_housing_mat := StandardMaterial3D.new()
		cryo_housing_mat.albedo_color = Color(0.16, 0.30, 0.38)
		cryo_housing_mat.roughness = 0.34
		cryo_housing_mat.metallic = 0.68
		_instantiate_glb_landmark(cooler, "res://assets/models/island/camp_cryo_cooler_chassis.glb", Vector3.ZERO, Vector3.ZERO, Vector3.ONE, {"trim": _vm_pole_mat, "*": cryo_housing_mat}, false)
	else:
		cooler.add_child(_make_colored_box(Vector3(1.22, 0.82, 0.78), Color(0.20, 0.34, 0.44), Vector3(0, 0.41, 0)))
	cooler.build_physical_vial_bay()
	cooler.add_child(_make_box_collider(Vector3(1.22, 0.95, 0.78), Vector3(0, 0.475, 0)))
	camp.add_child(cooler)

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

	var spare_flare := WorldItem.new()
	spare_flare.item_id = "flare_gun"
	spare_flare.ammo_in_mag = 1
	spare_flare.position = active_pos + Vector3(-1.8, 0.45, 3.2)
	add_child(spare_flare)


func relocate_forward_camp_to(target_node: CampClearingNode, _player_node: Node = null) -> bool:
	if camp == null or target_node == null:
		return false
	var prev_sector: int = active_clearing_sector
	var prev_index: int = active_clearing_index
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
			left_bundle.name = "LeftBehindCampGear_%d" % prev_index
			left_bundle.left_behind_has_bedroll = left_bed
			left_bundle.left_behind_has_cooler = left_cooler
			add_child(left_bundle)
			if left_bed and camp.bedroll != null:
				camp.bedroll.set_installed(false)
			if left_cooler and camp.cryo_cooler != null:
				camp.cryo_cooler.set_installed(false)

	active_clearing_index = target_node.clearing_index
	active_clearing_sector = target_node.clearing_sector
	GameState.active_camp_clearing = active_clearing_index
	camp.global_position = target_node.global_position
	camp.sector_number = active_clearing_sector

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

	if active_clearing_sector > prev_sector and not GameState.completed_sectors.has(prev_sector):
		GameState.completed_sectors.append(prev_sector)
		if not GameState.vials_shattered_in_current_sector and GameState.lost_species_needing_replacement.is_empty():
			GameState.add_credits(GameState.CLEAN_SURVIVAL_BONUS_CREDITS)
			EventBus.radio_voice_line.emit(
				"VOICE",
				"Forward Camp frame pitched at %s. Clean Survival Bonus (+$%d) credited!%s" % [
					target_node.clearing_name,
					GameState.CLEAN_SURVIVAL_BONUS_CREDITS,
					" WARNING: Bedroll/Cryo-Cooler left at C%d — hike back to retrieve!" % prev_index if hiked_away_without_packing else ""
				],
				6.0
			)
		else:
			EventBus.radio_voice_line.emit("SYSTEM", "Forward Camp frame redeployed to %s." % target_node.clearing_name, 4.5)
		GameState.vials_shattered_in_current_sector = false
	else:
		var suffix := " (WARNING: Bedroll/Cooler left behind at C%d!)" % prev_index if hiked_away_without_packing else ""
		EventBus.radio_voice_line.emit("SYSTEM", "Forward Camp redeployed to %s%s" % [target_node.clearing_name, suffix], 4.5)

	AudioDirector.play_cue("camp_relocate", camp.global_position, 0.45)
	return true


func _spawn_player() -> void:
	var player_scene := ResourceLoader.load("res://scenes/actors/player.tscn") as PackedScene
	if player_scene != null:
		player = player_scene.instantiate() as PlayerController
	else:
		player = PlayerController.new()
	var camp_pos: Vector3 = camp.global_position if camp != null else Vector3(0.0, 3.6, 395.0)
	player.position = camp_pos + Vector3(0.0, 0.08, 0.2)
	add_child(player)
	player.camp_spawn_pos = camp_pos + Vector3(0.0, 0.08, 0.2)
	GameState.apply_player_state(player)


func _spawn_all_island_primates() -> void:
	var sanc_y := sample_height(0.0, -475.0)
	var wounded_specs: Array[Dictionary] = [
		{"sp": "common_chimpanzee", "pos": Vector3(-5.0, sanc_y, -470.0)},
		{"sp": "bonobo", "pos": Vector3(-3.2, sanc_y, -473.0)},
		{"sp": "bonobo", "pos": Vector3(3.8, sanc_y, -472.0)},
		{"sp": "bornean_orangutan", "pos": Vector3(6.0, sanc_y, -476.0)},
		{"sp": "white_cheeked_gibbon", "pos": Vector3(-1.5, sanc_y, -481.0)},
		{"sp": "western_chimpanzee", "pos": Vector3(1.8, sanc_y, -479.0)},
	]
	for w_idx: int in range(wounded_specs.size()):
		var w: Dictionary = wounded_specs[w_idx]
		var w_ape := _spawn_primate(str(w["sp"]), false, w["pos"], true)
		if w_idx == 1 and w_ape.visual_anchor != null and not DisplayServer.get_name().to_lower().contains("headless"):
			var inf_prof: SpeciesProfile = SpeciesRegistry.load_all_profiles().get("bonobo", w_ape.profile)
			var inf_rig := ProceduralPrimateRig.new()
			inf_rig.name = "CradledInfantProp"
			w_ape.visual_anchor.add_child(inf_rig)
			inf_rig.build_for_species(inf_prof, "bonobo", false, false, false)
			inf_rig.scale = Vector3.ONE * 0.42
			inf_rig.position = Vector3(0.08, 0.24, -0.22)
			inf_rig.rotation_degrees = Vector3(14.0, 168.0, 0.0)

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
		_sync_act3_spoiler_gate()
		_trigger_broken_hope_sanctuary_state()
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


func get_compass_markers() -> Array[Dictionary]:
	var markers: Array[Dictionary] = []
	if camp != null:
		markers.append({"label": "CAMP", "pos": camp.global_position, "color": Color(0.28, 0.95, 0.45)})
	for cn: CampClearingNode in clearing_nodes:
		if not cn.is_active_camp:
			markers.append({"label": "C%d" % cn.clearing_index, "pos": cn.global_position, "color": Color(0.92, 0.72, 0.25)})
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
		markers.append({"label": "CAVES", "pos": Vector3(0.0, sample_height(0.0, -475.0), -475.0), "color": Color(0.95, 0.42, 0.22)})
		if GameState.tier4_arsenal_unlocked:
			markers.append({"label": "RELAY", "pos": Vector3(-105.0, sample_height(-105.0, -405.0), -405.0), "color": Color(0.22, 0.9, 0.85)})
			markers.append({"label": "LZ", "pos": Vector3(105.0, sample_height(105.0, -405.0), -405.0), "color": Color(0.9, 0.8, 0.2)})
			markers.append({"label": "ATV", "pos": Vector3(145.0, sample_height(145.0, -325.0), -325.0), "color": Color(0.95, 0.35, 0.2)})
	return markers


func _create_field_log_prop(log_id: String, pos: Vector3, title: String, body: String) -> SectorInteractable:
	var obj := SectorInteractable.new()
	obj.interactable_type = "field_log"
	obj.log_id = log_id
	obj.log_title = title
	obj.log_body = body
	obj.label_override = "[E] Read %s" % title
	obj.position = pos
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
			obj.add_child(_make_colored_cylinder(0.65, 0.72, 0.04, Color(0.45, 0.05, 0.05), Vector3(-0.15, 0.02, 0.08)))
			var inj := _make_colored_cylinder(0.055, 0.055, 0.56, Color(0.16, 0.92, 0.76), Vector3(-0.22, 0.52, -0.05))
			inj.rotation_degrees = Vector3(16.0, 0.0, -32.0)
			var inj_mat := StandardMaterial3D.new()
			inj_mat.albedo_color = Color(0.16, 0.92, 0.76)
			inj_mat.emission_enabled = true
			inj_mat.emission = Color(0.12, 0.88, 0.72)
			inj_mat.emission_energy_multiplier = 2.0
			(inj.mesh as CylinderMesh).material = inj_mat
			obj.add_child(inj)
			var fcase := _make_colored_box(Vector3(0.54, 0.16, 0.38), Color(0.68, 0.58, 0.16), Vector3(0.62, 0.08, 0.45))
			fcase.rotation_degrees.y = -24.0
			obj.add_child(fcase)
			for vx: float in [0.48, 0.74]:
				var vial := _make_colored_cylinder(0.035, 0.035, 0.18, Color(0.88, 0.22, 0.24), Vector3(vx, 0.04, 0.72))
				vial.rotation_degrees = Vector3(90.0, vx * 40.0, 0.0)
				obj.add_child(vial)

		"clean_sweep_nest":
			var rock := Color(0.19, 0.18, 0.20)
			for rspec: Array in [
				[Vector3(3.8, 1.8, 1.1), Vector3(0.0, 0.9, -1.1), Vector3(8.0, 0.0, 0.0)],
				[Vector3(1.1, 1.5, 2.6), Vector3(-1.6, 0.75, -0.1), Vector3(0.0, 14.0, -10.0)],
				[Vector3(1.1, 1.4, 2.5), Vector3(1.6, 0.7, 0.0), Vector3(0.0, -12.0, 10.0)],
			]:
				var rm := _make_colored_box(rspec[0], rock, rspec[1])
				rm.rotation_degrees = rspec[2]
				obj.add_child(rm)
			obj.add_child(_make_colored_box(Vector3(1.5, 0.08, 1.2), Color(0.76, 0.74, 0.68), Vector3(-0.2, 0.04, 0.25)))
			for gz: Array in [
				[Vector3(-0.65, 0.16, 0.45), Vector3(90.0, 18.0, 0.0)],
				[Vector3(-0.35, 0.16, 0.62), Vector3(90.0, -25.0, 0.0)],
				[Vector3(-0.48, 0.34, 0.52), Vector3(90.0, 42.0, 0.0)],
			]:
				var roll := _make_colored_cylinder(0.11, 0.11, 0.24, Color(0.92, 0.90, 0.86), gz[0])
				roll.rotation_degrees = gz[1]
				obj.add_child(roll)
			obj.add_child(_make_colored_box(Vector3(0.95, 0.72, 0.85), Color(0.44, 0.31, 0.18), Vector3(0.85, 0.36, 0.25)))
			var crate_top := _make_colored_box(Vector3(0.68, 0.52, 0.65), Color(0.50, 0.36, 0.21), Vector3(0.75, 0.98, 0.15))
			crate_top.rotation_degrees.y = 18.0
			obj.add_child(crate_top)

		"extraction_chopper":
			var body_col := Color(0.22, 0.28, 0.34)
			var trim_col := Color(0.78, 0.56, 0.14)
			var glass_col := Color(0.10, 0.22, 0.30)
			var dark_metal := Color(0.14, 0.15, 0.17)
			for sx: float in [-1.15, 1.15]:
				var skid := _make_colored_cylinder(0.08, 0.08, 4.6, dark_metal, Vector3(sx, 0.12, 0.2))
				skid.rotation_degrees.x = 90.0
				obj.add_child(skid)
				for sz_strut: float in [-0.95, 1.05]:
					var strut := _make_colored_cylinder(0.06, 0.06, 0.68, dark_metal, Vector3(sx * 0.82, 0.40, sz_strut))
					strut.rotation_degrees.z = -24.0 * signf(sx)
					obj.add_child(strut)
			obj.add_child(_make_colored_box(Vector3(2.05, 1.48, 4.2), body_col, Vector3(0.0, 1.40, 0.0)))
			obj.add_child(_make_colored_box(Vector3(2.12, 0.22, 3.8), trim_col, Vector3(0.0, 1.25, 0.0)))
			var nose := _make_colored_box(Vector3(1.80, 1.18, 1.45), body_col, Vector3(0.0, 1.22, -2.55))
			nose.rotation_degrees.x = 18.0
			obj.add_child(nose)
			var glass := _make_colored_box(Vector3(1.72, 0.78, 1.32), glass_col, Vector3(0.0, 1.56, -2.18))
			glass.rotation_degrees.x = 24.0
			var g_mat := StandardMaterial3D.new()
			g_mat.albedo_color = glass_col
			g_mat.roughness = 0.15
			g_mat.metallic = 0.65
			(glass.mesh as BoxMesh).material = g_mat
			obj.add_child(glass)
			obj.add_child(_make_colored_box(Vector3(1.25, 0.58, 2.3), dark_metal, Vector3(0.0, 2.35, 0.25)))
			obj.add_child(_make_colored_box(Vector3(0.46, 0.48, 4.4), body_col, Vector3(0.0, 1.65, 4.1)))
			var fin := _make_colored_box(Vector3(0.14, 1.45, 0.85), trim_col, Vector3(0.0, 2.35, 6.0))
			fin.rotation_degrees.x = -18.0
			obj.add_child(fin)
			obj.add_child(_make_colored_box(Vector3(0.08, 1.25, 0.16), dark_metal, Vector3(0.28, 2.25, 6.1)))
			obj.add_child(_make_colored_box(Vector3(0.08, 0.16, 1.25), dark_metal, Vector3(0.28, 2.25, 6.1)))
			obj.add_child(_make_colored_cylinder(0.18, 0.22, 0.65, dark_metal, Vector3(0.0, 2.82, 0.1)))
			for blade_ang: float in [20.0, 110.0]:
				var blade := _make_colored_box(Vector3(7.6, 0.06, 0.34), dark_metal, Vector3(0.0, 3.06, 0.1))
				blade.rotation_degrees.y = blade_ang
				obj.add_child(blade)

		"burning_atv":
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
			obj.add_child(_make_colored_cylinder(0.04, 0.05, 0.55, Color(0.22, 0.22, 0.24), Vector3(0.0, 1.12, -0.82)))
			var hbar := _make_colored_cylinder(0.035, 0.035, 1.05, Color(0.22, 0.22, 0.24), Vector3(0.0, 1.36, -0.82))
			hbar.rotation_degrees.z = 90.0
			obj.add_child(hbar)
			for side_x: float in [-0.58, 0.58]:
				for z_post: float in [-0.55, 0.95]:
					obj.add_child(_make_colored_cylinder(0.04, 0.04, 0.92, frame_col.darkened(0.2), Vector3(side_x, 1.28, z_post)))
				var top_bar := _make_colored_cylinder(0.04, 0.04, 1.56, frame_col.darkened(0.2), Vector3(side_x, 1.72, 0.20))
				top_bar.rotation_degrees.x = 90.0
				obj.add_child(top_bar)
			var cross_bar := _make_colored_cylinder(0.04, 0.04, 1.18, frame_col.darkened(0.2), Vector3(0.0, 1.72, 0.95))
			cross_bar.rotation_degrees.z = 90.0
			obj.add_child(cross_bar)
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
			var haz_yellow := Color(0.84, 0.68, 0.14)
			var olive := Color(0.24, 0.28, 0.20)
			obj.add_child(_make_colored_box(Vector3(1.25, 0.85, 1.05), haz_yellow, Vector3(-0.45, 0.425, 0.0)))
			var c2 := _make_colored_box(Vector3(1.10, 0.78, 0.95), olive, Vector3(0.85, 0.39, -0.15))
			c2.rotation_degrees.y = 14.0
			obj.add_child(c2)
			var c3 := _make_colored_box(Vector3(0.88, 0.62, 0.82), haz_yellow.darkened(0.12), Vector3(-0.22, 1.16, 0.05))
			c3.rotation_degrees.y = -18.0
			obj.add_child(c3)
			for st_x: float in [-1.55, 1.65]:
				obj.add_child(_make_colored_cylinder(0.04, 0.05, 0.75, Color(0.32, 0.24, 0.16), Vector3(st_x, 0.375, 0.95)))
			obj.add_child(_make_colored_box(Vector3(3.2, 0.02, 0.02), Color(0.85, 0.85, 0.85), Vector3(0.05, 0.42, 0.95)))
			obj.add_child(_make_colored_cylinder(0.18, 0.18, 0.64, Color(0.78, 0.16, 0.14), Vector3(0.25, 0.32, 0.68)))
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


func _make_unit_tapered_cylinder_mesh(col: Color, top_scale: float = 0.62) -> CylinderMesh:
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.5 * top_scale
	cyl.bottom_radius = 0.5
	cyl.height = 1.0
	cyl.radial_segments = 6
	cyl.material = _get_shared_mat(col, 0.92)
	return cyl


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


func _make_box_collider(sz: Vector3, offset: Vector3) -> CollisionShape3D:
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = sz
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
	var focus := player.global_position if player != null else Vector3(0.0, 3.6, 395.0)
	var ck := Vector2i(int(floor(focus.x / 32.0)), int(floor(focus.z / 32.0)))
	if ck == _last_obs_chunk:
		return
	_last_obs_chunk = ck
	var needed: Dictionary = {}
	for dz: int in range(-4, 5):
		for dx: int in range(-4, 5):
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


func rain_intensity_now() -> float:
	return weather_controller.rain_intensity if weather_controller != null else 0.0


func _load_tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	var abs_p := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(abs_p):
		var im := Image.load_from_file(abs_p)
		if im != null and not im.is_empty():
			return ImageTexture.create_from_image(im)
	return null


func _init_island_pbr_materials() -> void:
	if DisplayServer.get_name().to_lower().contains("headless"):
		return
	_ensure_geology_loaded()

	if ResourceLoader.exists("res://shaders/island_terrain_pbr.gdshader"):
		_terrain_pbr_mat = ShaderMaterial.new()
		_terrain_pbr_mat.shader = load("res://shaders/island_terrain_pbr.gdshader") as Shader
		_terrain_pbr_mat.set_shader_parameter("island_half_extent", ISLAND_HALF_SIZE)
		_terrain_pbr_mat.set_shader_parameter("marsh_water_y", MARSH_WATER_Y)
		_terrain_pbr_mat.set_shader_parameter("geology_data_tex", _geol_tex)
		_terrain_pbr_mat.set_shader_parameter("biome_splat_tex", _splat_tex)
		_terrain_pbr_mat.set_shader_parameter("mud_albedo_tex", _load_tex("res://assets/textures/pbr/mud/albedo.jpg"))
		_terrain_pbr_mat.set_shader_parameter("mud_normal_tex", _load_tex("res://assets/textures/pbr/mud/normal.png"))
		_terrain_pbr_mat.set_shader_parameter("mud_orm_tex", _load_tex("res://assets/textures/pbr/mud/orm.jpg"))
		_terrain_pbr_mat.set_shader_parameter("litter_albedo_tex", _load_tex("res://assets/textures/pbr/litter/albedo.jpg"))
		_terrain_pbr_mat.set_shader_parameter("litter_normal_tex", _load_tex("res://assets/textures/pbr/litter/normal.png"))
		_terrain_pbr_mat.set_shader_parameter("litter_orm_tex", _load_tex("res://assets/textures/pbr/litter/orm.jpg"))
		_terrain_pbr_mat.set_shader_parameter("rock_albedo_tex", _load_tex("res://assets/textures/pbr/basalt/albedo.jpg"))
		_terrain_pbr_mat.set_shader_parameter("rock_normal_tex", _load_tex("res://assets/textures/pbr/basalt/normal.png"))
		_terrain_pbr_mat.set_shader_parameter("rock_orm_tex", _load_tex("res://assets/textures/pbr/basalt/orm.jpg"))

	if ResourceLoader.exists("res://shaders/tropical_ocean_gerstner.gdshader"):
		_ocean_gerstner_mat = ShaderMaterial.new()
		_ocean_gerstner_mat.shader = load("res://shaders/tropical_ocean_gerstner.gdshader") as Shader
		_ocean_gerstner_mat.set_shader_parameter("geology_data_tex", _geol_tex)
		_ocean_gerstner_mat.set_shader_parameter("island_half_extent", ISLAND_HALF_SIZE)
		_ocean_gerstner_mat.set_shader_parameter("height_min", GEOLOGY_HEIGHT_MIN)
		_ocean_gerstner_mat.set_shader_parameter("height_span", GEOLOGY_HEIGHT_SPAN)

	if ResourceLoader.exists("res://shaders/lookdev_murky_water.gdshader"):
		_marsh_water_mat = ShaderMaterial.new()
		_marsh_water_mat.shader = load("res://shaders/lookdev_murky_water.gdshader") as Shader
		_marsh_water_mat.set_shader_parameter("pool_center", MARSH_CENTER)
		_marsh_water_mat.set_shader_parameter("pool_radii", Vector2(MARSH_HALF_EXTENT, MARSH_HALF_EXTENT))
		_marsh_water_mat.set_shader_parameter("max_pool_depth", 1.75)
		_marsh_water_mat.set_shader_parameter("use_vertex_depth", true)

	if ResourceLoader.exists("res://shaders/tropical_river_flow.gdshader"):
		_river_flow_mat = ShaderMaterial.new()
		_river_flow_mat.shader = load("res://shaders/tropical_river_flow.gdshader") as Shader

	if ResourceLoader.exists("res://shaders/waterfall_cascade.gdshader"):
		_waterfall_mat = ShaderMaterial.new()
		_waterfall_mat.shader = load("res://shaders/waterfall_cascade.gdshader") as Shader

	if ResourceLoader.exists("res://shaders/molten_lava_flow.gdshader"):
		_lava_flow_mat = ShaderMaterial.new()
		_lava_flow_mat.shader = load("res://shaders/molten_lava_flow.gdshader") as Shader

	# Stripe-Free Triplanar Geological Rock Shader (ZERO orange concrete-rebar stripes on rocks/cliffs!)
	if ResourceLoader.exists("res://shaders/geological_rock_cliff.gdshader"):
		var g_sh := load("res://shaders/geological_rock_cliff.gdshader") as Shader
		_geol_cliff_mat = ShaderMaterial.new()
		_geol_cliff_mat.shader = g_sh
		_geol_cliff_mat.set_shader_parameter("rock_albedo_tex", _load_tex("res://assets/textures/pbr/basalt/albedo.jpg"))
		_geol_cliff_mat.set_shader_parameter("rock_normal_tex", _load_tex("res://assets/textures/pbr/basalt/normal.png"))
		_geol_cliff_mat.set_shader_parameter("rock_orm_tex", _load_tex("res://assets/textures/pbr/basalt/orm.jpg"))
		_geol_cliff_mat.set_shader_parameter("moss_albedo_tex", _load_tex("res://assets/textures/pbr/litter/albedo.jpg"))
		_geol_cliff_mat.set_shader_parameter("moss_normal_tex", _load_tex("res://assets/textures/pbr/litter/normal.png"))
		_geol_cliff_mat.set_shader_parameter("rock_tint", Color(0.46, 0.49, 0.47))
		_geol_cliff_mat.set_shader_parameter("moss_amount", 0.68)

		# Dedicated natural damp karst cave rock material (ZERO moss, ZERO manmade concrete look!)
		_cave_rock_floor_mat = _geol_cliff_mat.duplicate() as ShaderMaterial
		_cave_rock_floor_mat.set_shader_parameter("rock_tint", Color(0.34, 0.36, 0.35))
		_cave_rock_floor_mat.set_shader_parameter("moss_amount", 0.0)
		_cave_rock_floor_mat.set_shader_parameter("weather_wetness", 0.64)
		_cave_rock_floor_mat.set_shader_parameter("dapple_strength", 0.0)

		_volc_cliff_mat = _geol_cliff_mat.duplicate() as ShaderMaterial
		_volc_cliff_mat.set_shader_parameter("rock_tint", Color(0.24, 0.24, 0.27))
		_volc_cliff_mat.set_shader_parameter("moss_amount", 0.05)

		_sanc_rock_floor_mat = _geol_cliff_mat.duplicate() as ShaderMaterial
		_sanc_rock_floor_mat.set_shader_parameter("rock_tint", Color(0.22, 0.21, 0.24))
		_sanc_rock_floor_mat.set_shader_parameter("moss_amount", 0.0)
		_sanc_rock_floor_mat.set_shader_parameter("weather_wetness", 0.48)
		_sanc_rock_floor_mat.set_shader_parameter("dapple_strength", 0.0)
		_basalt_rock_mat = _geol_cliff_mat

	# Human Concrete & Rusted Rebar Shader strictly reserved ONLY for human brutalist ruins & barges!
	if ResourceLoader.exists("res://shaders/brutalist_ruin.gdshader"):
		var r_sh := load("res://shaders/brutalist_ruin.gdshader") as Shader
		_ruin_concrete_mat = ShaderMaterial.new()
		_ruin_concrete_mat.shader = r_sh
		_ruin_concrete_mat.set_shader_parameter("water_level_y", MARSH_WATER_Y)
		_ruin_concrete_mat.set_shader_parameter("concrete_albedo_tex", _load_tex("res://assets/textures/pbr/concrete/albedo.jpg"))
		_ruin_concrete_mat.set_shader_parameter("concrete_normal_tex", _load_tex("res://assets/textures/pbr/concrete/normal.png"))
		_ruin_concrete_mat.set_shader_parameter("concrete_orm_tex", _load_tex("res://assets/textures/pbr/concrete/orm.jpg"))
		_ruin_concrete_mat.set_shader_parameter("rust_albedo_tex", _load_tex("res://assets/textures/pbr/rust/albedo.jpg"))
		_ruin_concrete_mat.set_shader_parameter("rust_normal_tex", _load_tex("res://assets/textures/pbr/rust/normal.png"))
		_ruin_concrete_mat.set_shader_parameter("rust_orm_tex", _load_tex("res://assets/textures/pbr/rust/orm.jpg"))

		_ruin_rebar_mat = _ruin_concrete_mat.duplicate() as ShaderMaterial
		_ruin_rebar_mat.set_shader_parameter("is_metal_rebar", 1.0)

	if ResourceLoader.exists("res://shaders/lookdev_bark_pbr.gdshader"):
		_bark_pbr_mat = ShaderMaterial.new()
		_bark_pbr_mat.shader = load("res://shaders/lookdev_bark_pbr.gdshader") as Shader
		_bark_pbr_mat.set_shader_parameter("bark_albedo_tex", _load_tex("res://assets/textures/pbr/bark/albedo.jpg"))
		_bark_pbr_mat.set_shader_parameter("bark_normal_tex", _load_tex("res://assets/textures/pbr/bark/normal.png"))
		_bark_pbr_mat.set_shader_parameter("bark_orm_tex", _load_tex("res://assets/textures/pbr/bark/orm.jpg"))

		_palm_bark_mat = StandardMaterial3D.new()
		var pb := _palm_bark_mat as StandardMaterial3D
		pb.albedo_texture = _load_tex("res://assets/textures/pbr/bark/albedo.jpg")
		pb.normal_enabled = true
		pb.normal_texture = _load_tex("res://assets/textures/pbr/bark/normal.png")
		pb.albedo_color = Color(0.68, 0.62, 0.50)
		pb.roughness = 0.86

		_bamboo_culm_mat = StandardMaterial3D.new()
		var bc := _bamboo_culm_mat as StandardMaterial3D
		bc.albedo_color = Color(0.30, 0.46, 0.17)
		bc.roughness = 0.38

	if ResourceLoader.exists("res://shaders/lookdev_tent_cloth.gdshader"):
		_tent_cloth_mat = ShaderMaterial.new()
		_tent_cloth_mat.shader = load("res://shaders/lookdev_tent_cloth.gdshader") as Shader
		_tent_cloth_mat.set_shader_parameter("canvas_albedo_tex", _load_tex("res://assets/textures/pbr/canvas/albedo.jpg"))
		_tent_cloth_mat.set_shader_parameter("canvas_normal_tex", _load_tex("res://assets/textures/pbr/canvas/normal.png"))
		_tent_cloth_mat.set_shader_parameter("canvas_orm_tex", _load_tex("res://assets/textures/pbr/canvas/orm.jpg"))

	if ResourceLoader.exists("res://shaders/lookdev_botanical_alpha.gdshader"):
		var b_sh := load("res://shaders/lookdev_botanical_alpha.gdshader") as Shader
		_canopy_leaf_mat = ShaderMaterial.new()
		_canopy_leaf_mat.shader = b_sh
		_canopy_leaf_mat.set_shader_parameter("foliage_albedo_tex", _load_tex("res://assets/textures/botanical/canopy_branch_cluster_albedo.png"))
		_canopy_leaf_mat.set_shader_parameter("foliage_normal_tex", _load_tex("res://assets/textures/botanical/canopy_branch_cluster_normal.png"))
		_canopy_leaf_mat.set_shader_parameter("wind_sway_amp", 0.18)

		_palm_frond_mat = ShaderMaterial.new()
		_palm_frond_mat.shader = b_sh
		_palm_frond_mat.set_shader_parameter("foliage_albedo_tex", _load_tex("res://assets/textures/botanical/coconut_palm_frond_albedo.png"))
		_palm_frond_mat.set_shader_parameter("foliage_normal_tex", _load_tex("res://assets/textures/botanical/coconut_palm_frond_normal.png"))
		_palm_frond_mat.set_shader_parameter("wind_sway_amp", 0.28)

		_banana_leaf_mat = ShaderMaterial.new()
		_banana_leaf_mat.shader = b_sh
		_banana_leaf_mat.set_shader_parameter("foliage_albedo_tex", _load_tex("res://assets/textures/botanical/banana_broadleaf_albedo.png"))
		_banana_leaf_mat.set_shader_parameter("foliage_normal_tex", _load_tex("res://assets/textures/botanical/banana_broadleaf_normal.png"))
		_banana_leaf_mat.set_shader_parameter("wind_sway_amp", 0.20)

		_bamboo_leaf_mat = ShaderMaterial.new()
		_bamboo_leaf_mat.shader = b_sh
		_bamboo_leaf_mat.set_shader_parameter("foliage_albedo_tex", _load_tex("res://assets/textures/botanical/bamboo_leaf_spray_albedo.png"))
		_bamboo_leaf_mat.set_shader_parameter("foliage_normal_tex", _load_tex("res://assets/textures/botanical/bamboo_leaf_spray_normal.png"))
		_bamboo_leaf_mat.set_shader_parameter("wind_sway_amp", 0.24)

		_fern_frond_mat = ShaderMaterial.new()
		_fern_frond_mat.shader = b_sh
		_fern_frond_mat.set_shader_parameter("foliage_albedo_tex", _load_tex("res://assets/textures/botanical/tropical_fern_frond_albedo.png"))
		_fern_frond_mat.set_shader_parameter("foliage_normal_tex", _load_tex("res://assets/textures/botanical/tropical_fern_frond_normal.png"))
		_fern_frond_mat.set_shader_parameter("wind_sway_amp", 0.16)

		_liana_vine_mat = ShaderMaterial.new()
		_liana_vine_mat.shader = b_sh
		_liana_vine_mat.set_shader_parameter("foliage_albedo_tex", _load_tex("res://assets/textures/botanical/hanging_liana_vine_albedo.png"))
		_liana_vine_mat.set_shader_parameter("foliage_normal_tex", _load_tex("res://assets/textures/botanical/hanging_liana_vine_normal.png"))
		_liana_vine_mat.set_shader_parameter("wind_sway_amp", 0.24)

	if ResourceLoader.exists("res://shaders/lookdev_viewmodel_metal.gdshader"):
		_vm_pole_mat = ShaderMaterial.new()
		_vm_pole_mat.shader = load("res://shaders/lookdev_viewmodel_metal.gdshader") as Shader
		_vm_pole_mat.set_shader_parameter("detail_albedo_tex", _load_tex("res://assets/textures/pbr/gunmetal/albedo.jpg"))
		_vm_pole_mat.set_shader_parameter("detail_normal_tex", _load_tex("res://assets/textures/pbr/gunmetal/normal.png"))
		_vm_pole_mat.set_shader_parameter("detail_orm_tex", _load_tex("res://assets/textures/pbr/gunmetal/orm.jpg"))
		_vm_pole_mat.set_shader_parameter("base_albedo", Color(0.20, 0.22, 0.24))
		_vm_pole_mat.set_shader_parameter("base_metallic", 0.85)
		_vm_pole_mat.set_shader_parameter("base_roughness", 0.34)


func _instantiate_glb_landmark(parent: Node3D, res_path: String, pos: Vector3, rot_rad: Vector3, scale_v: Vector3, mat_rules: Dictionary, add_trimesh_col: bool) -> Node3D:
	var packed := load(res_path) as PackedScene
	if packed == null:
		return null
	var inst := packed.instantiate() as Node3D
	inst.position = pos
	inst.rotation = rot_rad
	inst.scale = scale_v
	parent.add_child(inst)
	_apply_glb_mats_and_col(inst, mat_rules, add_trimesh_col)
	return inst


func _apply_glb_mats_and_col(node: Node, mat_rules: Dictionary, add_col: bool) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		var lname := mi.name.to_lower()
		var chosen: Material = null
		for k: String in mat_rules.keys():
			if k != "*" and lname.contains(k) and mat_rules[k] != null:
				chosen = mat_rules[k] as Material
				break
		if chosen == null and mat_rules.has("*") and mat_rules["*"] != null:
			chosen = mat_rules["*"] as Material
		if chosen != null:
			mi.material_override = chosen
		if add_col and mi.mesh != null and not lname.contains("leaf") and not lname.contains("frond") and not lname.contains("rebar"):
			var sb := StaticBody3D.new()
			sb.collision_layer = 1
			sb.collision_mask = 1
			var cs := CollisionShape3D.new()
			var tri := mi.mesh.create_trimesh_shape()
			tri.backface_collision = true
			cs.shape = tri
			sb.add_child(cs)
			mi.add_child(sb)
	for ch: Node in node.get_children():
		_apply_glb_mats_and_col(ch, mat_rules, add_col)


## Extracts ALL child MeshInstance3D surfaces (Bark + Leaves/Fronds) from a `.glb` into a single multi-surface ArrayMesh for MultiMeshInstance3D!
func _extract_glb_combined_mesh(res_path: String, mat_rules: Dictionary) -> ArrayMesh:
	if DisplayServer.get_name().to_lower().contains("headless") or not ResourceLoader.exists(res_path):
		return null
	var packed := load(res_path) as PackedScene
	if packed == null:
		return null
	var inst := packed.instantiate() as Node3D
	var combined := ArrayMesh.new()
	var stack: Array[Dictionary] = [{"node": inst, "xf": Transform3D.IDENTITY}]
	while not stack.is_empty():
		var item: Dictionary = stack.pop_back()
		var cur: Node = item["node"]
		var cur_xf: Transform3D = item["xf"]
		if cur is Node3D and cur != inst:
			cur_xf = cur_xf * (cur as Node3D).transform
		if cur is MeshInstance3D and (cur as MeshInstance3D).mesh != null:
			var mi := cur as MeshInstance3D
			var lname := mi.name.to_lower()
			var chosen: Material = null
			for k: String in mat_rules.keys():
				if k != "*" and lname.contains(k) and mat_rules[k] != null:
					chosen = mat_rules[k] as Material
					break
			if chosen == null and mat_rules.has("*") and mat_rules["*"] != null:
				chosen = mat_rules["*"] as Material
			for s_idx: int in range(mi.mesh.get_surface_count()):
				var st := SurfaceTool.new()
				st.append_from(mi.mesh, s_idx, cur_xf)
				st.commit(combined)
				if chosen != null:
					combined.surface_set_material(combined.get_surface_count() - 1, chosen)
		for c: Node in cur.get_children():
			stack.append({"node": c, "xf": cur_xf})
	inst.free()
	return combined if combined.get_surface_count() > 0 else null


func _make_alpha_liana_mm_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c: int in range(2):
		var ang := float(c) * (PI * 0.5)
		var side := Vector3(cos(ang), 0.0, sin(ang)) * 5.5
		var nrm := Vector3(-sin(ang), 0.0, cos(ang))
		var p0 := -side + Vector3(0.0, -0.5, 0.0)
		var p1 := side + Vector3(0.0, -0.5, 0.0)
		var p2 := side + Vector3(0.0, 0.5, 0.0)
		var p3 := -side + Vector3(0.0, 0.5, 0.0)
		st.set_normal(nrm); st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(p0)
		st.set_normal(nrm); st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(p1)
		st.set_normal(nrm); st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(p2)
		st.set_normal(nrm); st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(p0)
		st.set_normal(nrm); st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(p2)
		st.set_normal(nrm); st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(p3)
	var m := st.commit()
	m.surface_set_material(0, _liana_vine_mat)
	return m


## Builds a natural, organically uneven damp limestone/basalt rock floor inside caves (ZERO concrete slab, ZERO grass poke-through!).
func _build_natural_cave_rock_floor(parent: Node3D, node_name: String, half_x: float, z_min: float, z_max: float, base_lift: float, rock_mat: Material, rng_seed: int) -> StaticBody3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 20
	var nz := 28
	var grid: Array[Vector3] = []
	grid.resize((nz + 1) * (nx + 1))
	for iz: int in range(nz + 1):
		var vz := float(iz) / float(nz)
		var lz := lerpf(z_min, z_max, vz)
		# Feather the cave mouth threshold smoothly down into surrounding natural ground!
		var mouth_fade := 1.0 - smoothstep(z_max - 3.2, z_max, lz)
		for ix: int in range(nx + 1):
			var ux := float(ix) / float(nx)
			var lx := lerpf(-half_x, half_x, ux)
			var wall_t := clampf(absf(lx) / maxf(1.0, half_x), 0.0, 1.0)
			# Rough natural rocky strata undulations: flatter worn central footpath, craggier rock shelves rising near walls!
			var h_wave := sin(lx * 0.85 + lz * 0.42 + float(rng_seed)) * 0.11 + cos(lx * 1.6 - lz * 0.95) * 0.065 + sin(lz * 2.1 + lx * 1.1) * 0.035
			var wall_shelf := pow(wall_t, 2.4) * 0.52
			var ly := lerpf(-0.22, base_lift + h_wave * (0.55 + 0.85 * wall_t) + wall_shelf, mouth_fade)
			grid[iz * (nx + 1) + ix] = Vector3(lx, ly, lz)

	for iz: int in range(nz):
		for ix: int in range(nx):
			var i00 := iz * (nx + 1) + ix
			var i10 := i00 + 1
			var i01 := i00 + (nx + 1)
			var i11 := i01 + 1
			var u0 := float(ix) / float(nx) * 4.0
			var u1 := float(ix + 1) / float(nx) * 4.0
			var v0 := float(iz) / float(nz) * 6.0
			var v1 := float(iz + 1) / float(nz) * 6.0
			st.set_uv(Vector2(u0, v0)); st.add_vertex(grid[i00])
			st.set_uv(Vector2(u1, v0)); st.add_vertex(grid[i10])
			st.set_uv(Vector2(u1, v1)); st.add_vertex(grid[i11])
			st.set_uv(Vector2(u0, v0)); st.add_vertex(grid[i00])
			st.set_uv(Vector2(u1, v1)); st.add_vertex(grid[i11])
			st.set_uv(Vector2(u0, v1)); st.add_vertex(grid[i01])
	st.generate_normals()
	var floor_mesh := st.commit()

	var floor_body := StaticBody3D.new()
	floor_body.name = node_name
	floor_body.collision_layer = 1
	var floor_mi := MeshInstance3D.new()
	floor_mi.name = node_name + "Mesh"
	floor_mi.mesh = floor_mesh
	if rock_mat != null:
		floor_mi.material_override = rock_mat
	else:
		var sm := StandardMaterial3D.new()
		sm.albedo_color = Color(0.24, 0.25, 0.24)
		sm.roughness = 0.86
		floor_mi.material_override = sm
	floor_body.add_child(floor_mi)

	var floor_col := CollisionShape3D.new()
	floor_col.name = node_name + "Collider"
	var tri := floor_mesh.create_trimesh_shape()
	tri.backface_collision = true
	floor_col.shape = tri
	floor_body.add_child(floor_col)
	parent.add_child(floor_body)
	return floor_body


func _build_subdivided_marsh_water_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cells := 72
	var half_ext := 125.0
	var step_m := (half_ext * 2.0) / float(cells)
	var row_v := cells + 1
	var pts: Array[Vector3] = []
	var cols: Array[Color] = []
	pts.resize(row_v * row_v)
	cols.resize(row_v * row_v)
	for iz: int in range(row_v):
		var lz := -half_ext + float(iz) * step_m
		for ix: int in range(row_v):
			var lx := -half_ext + float(ix) * step_m
			var wx := -225.0 + lx
			var wz := 75.0 + lz
			var depth := clampf(MARSH_WATER_Y - sample_height(wx, wz), 0.0, 1.75)
			var idx := iz * row_v + ix
			pts[idx] = Vector3(lx, 0.0, lz)
			cols[idx] = Color(depth / 1.75, 0.0, 0.0, 1.0)
	var nrm := Vector3.UP
	for iz: int in range(cells):
		for ix: int in range(cells):
			var i00 := iz * row_v + ix
			var i10 := i00 + 1
			var i01 := i00 + row_v
			var i11 := i01 + 1
			st.set_normal(nrm); st.set_color(cols[i00]); st.add_vertex(pts[i00])
			st.set_normal(nrm); st.set_color(cols[i10]); st.add_vertex(pts[i10])
			st.set_normal(nrm); st.set_color(cols[i11]); st.add_vertex(pts[i11])
			st.set_normal(nrm); st.set_color(cols[i00]); st.add_vertex(pts[i00])
			st.set_normal(nrm); st.set_color(cols[i11]); st.add_vertex(pts[i11])
			st.set_normal(nrm); st.set_color(cols[i01]); st.add_vertex(pts[i01])
	return st.commit()


func _attach_quarantine_placard(parent: Node3D, local_pos: Vector3, yaw_deg: float, label_txt: String) -> void:
	var post := _make_colored_cylinder(0.045, 0.05, 1.65, Color(0.36, 0.22, 0.16), local_pos + Vector3(0.0, 0.82, 0.0))
	if _ruin_rebar_mat != null:
		post.material_override = _ruin_rebar_mat
	parent.add_child(post)
	var placard := _make_colored_box(Vector3(0.92, 0.58, 0.05), Color(0.88, 0.68, 0.14), local_pos + Vector3(0.0, 1.42, 0.0))
	placard.rotation_degrees.y = yaw_deg
	parent.add_child(placard)
	var stripe := _make_colored_box(Vector3(0.84, 0.15, 0.06), Color(0.78, 0.16, 0.14), Vector3(0.0, 0.15, 0.0))
	placard.add_child(stripe)
	var lbl := Label3D.new()
	lbl.text = label_txt
	lbl.font_size = 18
	lbl.pixel_size = 0.0021
	lbl.modulate = Color(0.08, 0.08, 0.09)
	lbl.outline_size = 0
	lbl.position = Vector3(0.0, -0.08, 0.032)
	placard.add_child(lbl)


func _attach_dr_sato_id_badge_visual(log_prop: Node3D) -> void:
	var sheet := _make_colored_box(Vector3(0.30, 0.015, 0.38), Color(0.92, 0.90, 0.84), Vector3(-0.22, 0.80, 0.06))
	sheet.rotation_degrees.y = -14.0
	log_prop.add_child(sheet)
	var badge := _make_colored_box(Vector3(0.14, 0.02, 0.18), Color(0.96, 0.96, 0.98), Vector3(-0.08, 0.018, -0.10))
	badge.rotation_degrees.y = 18.0
	sheet.add_child(badge)
	var photo := _make_colored_box(Vector3(0.055, 0.024, 0.068), Color(0.24, 0.34, 0.42), Vector3(-0.032, 0.004, -0.035))
	badge.add_child(photo)
	var stamp := _make_colored_box(Vector3(0.20, 0.02, 0.045), Color(0.78, 0.16, 0.14), Vector3(0.02, 0.012, 0.08))
	sheet.add_child(stamp)


func _build_localized_fog_volumes() -> void:
	_fog_volumes.clear()
	# G6 + Decision #4 Hybrid Crysis-3 Localized Mist / Spray / Chasm / Heat-Haze Volumes (kept compact for 60 FPS @ 1080p!)
	var specs: Array[Dictionary] = [
		{"name": "FogVol_S2MarshMist", "pos": Vector3(-225.0, MARSH_WATER_Y + 4.5, 75.0), "size": Vector3(230.0, 9.5, 220.0), "density": 0.011, "albedo": Color(0.62, 0.72, 0.66)},
		{"name": "FogVol_S3WaterfallSpray", "pos": Vector3(300.0, WATERFALL_PLUNGE_WATER_Y + 12.0, -68.0), "size": Vector3(44.0, 26.0, 44.0), "density": 0.022, "albedo": Color(0.84, 0.94, 0.95)},
		{"name": "FogVol_S4ChasmSea", "pos": Vector3(-30.0, 72.0, -264.0), "size": Vector3(220.0, 18.0, 54.0), "density": 0.016, "albedo": Color(0.70, 0.78, 0.84)},
		{"name": "FogVol_S5CalderaHaze", "pos": Vector3(0.0, 64.0, -430.0), "size": Vector3(135.0, 14.0, 125.0), "density": 0.012, "albedo": Color(0.92, 0.56, 0.34)},
	]
	for sp: Dictionary in specs:
		var fv := FogVolume.new()
		fv.name = str(sp["name"])
		fv.position = sp["pos"]
		fv.size = sp["size"]
		var fm := FogMaterial.new()
		fm.density = float(sp["density"])
		fm.albedo = sp["albedo"]
		fm.edge_fade = 0.35
		fv.material = fm
		add_child(fv)
		_fog_volumes.append(fv)


func _build_living_air_particles() -> void:
	_pollen_particles = CPUParticles3D.new()
	_pollen_particles.name = "SunShaftPollenMotes"
	_pollen_particles.amount = 72
	_pollen_particles.lifetime = 5.5
	_pollen_particles.preprocess = 2.0
	_pollen_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_pollen_particles.emission_box_extents = Vector3(14.0, 5.5, 14.0)
	_pollen_particles.gravity = Vector3(0.05, -0.03, 0.03)
	_pollen_particles.initial_velocity_min = 0.08
	_pollen_particles.initial_velocity_max = 0.24
	var mote_q := QuadMesh.new()
	mote_q.size = Vector2(0.034, 0.034)
	var mote_m := StandardMaterial3D.new()
	mote_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mote_m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mote_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mote_m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mote_m.albedo_color = Color(0.95, 0.82, 0.50, 0.58)
	mote_q.material = mote_m
	_pollen_particles.mesh = mote_q
	add_child(_pollen_particles)

	_steam_particles = CPUParticles3D.new()
	_steam_particles.name = "JungleGroundSteamWisps"
	_steam_particles.amount = 22
	_steam_particles.lifetime = 5.8
	_steam_particles.preprocess = 2.0
	_steam_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_steam_particles.emission_box_extents = Vector3(18.0, 0.8, 18.0)
	_steam_particles.gravity = Vector3(0.10, 0.16, 0.05)
	_steam_particles.initial_velocity_min = 0.06
	_steam_particles.initial_velocity_max = 0.20
	var steam_q := QuadMesh.new()
	steam_q.size = Vector2(2.6, 1.5)
	if ResourceLoader.exists("res://shaders/lookdev_soft_wisp.gdshader"):
		var w_sm := ShaderMaterial.new()
		w_sm.shader = load("res://shaders/lookdev_soft_wisp.gdshader") as Shader
		w_sm.set_shader_parameter("wisp_color", Color(0.76, 0.84, 0.82, 0.12))
		steam_q.material = w_sm
	_steam_particles.mesh = steam_q
	add_child(_steam_particles)

	_ash_particles = CPUParticles3D.new()
	_ash_particles.name = "CalderaVolcanicAsh"
	_ash_particles.amount = 68
	_ash_particles.lifetime = 5.0
	_ash_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_ash_particles.emission_box_extents = Vector3(16.0, 7.0, 16.0)
	_ash_particles.gravity = Vector3(0.32, -0.45, 0.18)
	_ash_particles.initial_velocity_min = 0.20
	_ash_particles.initial_velocity_max = 0.55
	_ash_particles.emitting = false
	var ash_q := QuadMesh.new()
	ash_q.size = Vector2(0.042, 0.042)
	var ash_m := StandardMaterial3D.new()
	ash_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ash_m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	ash_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ash_m.albedo_color = Color(0.62, 0.60, 0.58, 0.62)
	ash_q.material = ash_m
	_ash_particles.mesh = ash_q
	add_child(_ash_particles)

	_leaf_shower_particles = CPUParticles3D.new()
	_leaf_shower_particles.name = "CanopyBranchLandingLeafShower"
	_leaf_shower_particles.amount = 26
	_leaf_shower_particles.lifetime = 3.2
	_leaf_shower_particles.one_shot = true
	_leaf_shower_particles.explosiveness = 0.86
	_leaf_shower_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_leaf_shower_particles.emission_sphere_radius = 1.8
	_leaf_shower_particles.gravity = Vector3(0.45, -1.85, 0.22)
	_leaf_shower_particles.initial_velocity_min = 0.6
	_leaf_shower_particles.initial_velocity_max = 1.9
	_leaf_shower_particles.emitting = false
	var lf_q := QuadMesh.new()
	lf_q.size = Vector2(0.16, 0.10)
	var lf_m := StandardMaterial3D.new()
	lf_m.albedo_color = Color(0.38, 0.56, 0.22)
	lf_m.cull_mode = BaseMaterial3D.CULL_DISABLED
	lf_q.material = lf_m
	_leaf_shower_particles.mesh = lf_q
	add_child(_leaf_shower_particles)


func notify_canopy_branch_landing(world_pos: Vector3) -> void:
	if _leaf_shower_particles == null or DisplayServer.get_name().to_lower().contains("headless"):
		return
	var cam := get_viewport().get_camera_3d() if get_viewport() != null else null
	if cam != null and cam.global_position.distance_to(world_pos) <= 68.0:
		_leaf_shower_particles.global_position = world_pos
		_leaf_shower_particles.restart()
		_leaf_shower_particles.emitting = true


func _sync_island_pbr_uniforms_and_air(day_f: float, rain_amt: float) -> void:
	if DisplayServer.get_name().to_lower().contains("headless"):
		return
	var therm_on: bool = (thermal_optics != null and thermal_optics.is_thermal_enabled)
	var t_val := 1.0 if therm_on else 0.0
	var wet := clampf(0.18 + rain_amt * 0.82, 0.14, 1.0)
	var sun_dir := (-sun_light.global_transform.basis.z) if sun_light != null else Vector3(0.35, -0.74, 0.57)
	var dapple := 0.44 * day_f * (1.0 - rain_amt * 0.72)

	for sm: ShaderMaterial in [
		_terrain_pbr_mat, _ocean_gerstner_mat, _geol_cliff_mat, _volc_cliff_mat,
		_ruin_concrete_mat, _ruin_rebar_mat, _bark_pbr_mat, _tent_cloth_mat,
		_canopy_leaf_mat, _palm_frond_mat, _banana_leaf_mat, _bamboo_leaf_mat,
		_fern_frond_mat, _liana_vine_mat, _distant_canopy_mat, _marsh_water_mat,
		_waterfall_mat, _lava_flow_mat,
	]:
		if sm != null:
			sm.set_shader_parameter("weather_wetness", wet)
			sm.set_shader_parameter("thermal_mode", t_val)

	if _terrain_pbr_mat != null:
		_terrain_pbr_mat.set_shader_parameter("sun_dir_world", sun_dir)
		_terrain_pbr_mat.set_shader_parameter("dapple_strength", dapple)
	for r_sm: ShaderMaterial in [_ruin_concrete_mat, _geol_cliff_mat]:
		if r_sm != null:
			r_sm.set_shader_parameter("dapple_strength", dapple * 0.75)
	for b_sm: ShaderMaterial in [_canopy_leaf_mat, _palm_frond_mat, _banana_leaf_mat, _bamboo_leaf_mat, _fern_frond_mat, _liana_vine_mat, _distant_canopy_mat]:
		if b_sm != null:
			b_sm.set_shader_parameter("sun_dir_world", sun_dir)
	if _tent_cloth_mat != null:
		var wind_m := weather_controller.wind_gust_multiplier if weather_controller != null else 1.0
		_tent_cloth_mat.set_shader_parameter("wind_strength", 0.34 * wind_m)
		if player != null:
			_tent_cloth_mat.set_shader_parameter("player_world_pos", player.global_position)

	if _marsh_water_mat != null:
		var wakes: Array[Vector4] = []
		wakes.resize(8)
		for wi: int in range(8):
			wakes[wi] = Vector4(0.0, 0.0, 0.0, 0.0)
		if player != null and player.in_marsh_water:
			var p_spd := Vector2(player.velocity.x, player.velocity.z).length()
			wakes[0] = Vector4(player.global_position.x, MARSH_WATER_Y, player.global_position.z, clampf(0.85 + p_spd * 0.22, 0.85, 2.2))
		var w_slot := 1
		for n_a: Node in get_tree().get_nodes_in_group("primates"):
			if w_slot >= 8:
				break
			if n_a is PrimateAgent:
				var ape_w := n_a as PrimateAgent
				if ape_w.state != PrimateAgent.AIState.DEAD and not ape_w.is_on_canopy:
					if absf(ape_w.global_position.x + 225.0) <= 115.0 and absf(ape_w.global_position.z - 75.0) <= 115.0 and ape_w.global_position.y <= MARSH_WATER_Y + 0.15:
						wakes[w_slot] = Vector4(ape_w.global_position.x, MARSH_WATER_Y, ape_w.global_position.z, 1.35)
						w_slot += 1
		_marsh_water_mat.set_shader_parameter("entity_wakes", wakes)

	var active_cam := get_viewport().get_camera_3d() if get_viewport() != null else null
	if active_cam != null:
		var c_pos := active_cam.global_position
		var sec := get_biome_at_position(c_pos)
		if _pollen_particles != null:
			_pollen_particles.global_position = c_pos + Vector3(0.0, 1.5, 0.0)
			var show_pollen := (not therm_on) and day_f > 0.22 and rain_amt < 0.35 and sec <= 4
			_pollen_particles.emitting = show_pollen
			_pollen_particles.visible = show_pollen
		if _steam_particles != null:
			var gy := sample_height(c_pos.x, c_pos.z)
			_steam_particles.global_position = Vector3(c_pos.x, maxf(gy, MARSH_WATER_Y if sec == 2 else gy) + 0.55, c_pos.z)
			var show_steam := (not therm_on) and (sec in [2, 3, 4] or rain_amt > 0.15)
			_steam_particles.emitting = show_steam
			_steam_particles.visible = show_steam
		if _ash_particles != null:
			_ash_particles.global_position = c_pos + Vector3(0.0, 2.5, 0.0)
			var show_ash := (not therm_on) and sec == 5
			_ash_particles.emitting = show_ash
			_ash_particles.visible = show_ash
	if _sanctuary_sunbeam != null:
		_sanctuary_sunbeam.visible = (not therm_on) and day_f > 0.12


func _build_ecological_trail_storytelling() -> void:
	_trail_ecology_sites.clear()
	var eco_root := Node3D.new()
	eco_root.name = "EcologicalTrailStorytelling"
	add_child(eco_root)
	var trail_anchors: Array[Vector2] = [
		Vector2(14.0, 356.0), Vector2(28.0, 342.0), Vector2(-4.0, 298.0), Vector2(-6.0, 232.0),
		Vector2(-58.0, 174.0), Vector2(-114.0, 150.0), Vector2(-188.0, 102.0), Vector2(-214.0, 74.0),
		Vector2(54.0, 114.0), Vector2(106.0, 42.0), Vector2(168.0, -24.0), Vector2(190.0, -44.0),
		Vector2(-98.0, -32.0), Vector2(-78.0, -142.0), Vector2(-46.0, -224.0), Vector2(-18.0, -310.0),
		Vector2(825.0, 582.0), Vector2(412.0, 145.0),
	]
	for idx_e: int in range(trail_anchors.size()):
		var pt := trail_anchors[idx_e]
		var py := sample_height(pt.x, pt.y)
		if get_water_depth_at(pt.x, pt.y) > 0.25 or py < 0.8:
			continue
		var site := StaticBody3D.new()
		site.name = "TrailEcoSite_%d" % idx_e
		site.add_to_group("vaultable_obstacles")
		site.position = Vector3(pt.x, py, pt.y)
		site.rotation.y = float(idx_e) * 0.85

		var peaceful := Node3D.new()
		peaceful.name = "PeacefulForageSign"
		peaceful.add_child(_make_colored_cylinder(0.62, 0.72, 0.14, Color(0.28, 0.22, 0.13), Vector3(0.9, 0.07, 0.0)))
		for fi: int in range(3):
			peaceful.add_child(_make_colored_sphere(Vector3(0.11, 0.09, 0.11), Color(0.76, 0.54, 0.16), Vector3(0.75 + float(fi) * 0.16, 0.16, -0.08 + float(fi % 2) * 0.16), 6, 4))
		site.add_child(peaceful)

		var paranoid := Node3D.new()
		paranoid.name = "ParanoidBranchBarricade"
		paranoid.visible = false
		var b_log := _make_colored_cylinder(0.16, 0.22, 3.2, Color(0.22, 0.16, 0.11), Vector3(0.0, 0.34, 0.0))
		if _bark_pbr_mat != null:
			b_log.material_override = _bark_pbr_mat
		b_log.rotation_degrees = Vector3(8.0, 0.0, 86.0)
		paranoid.add_child(b_log)
		for sp_i: int in range(-2, 3):
			var thorn := _make_colored_cylinder(0.03, 0.07, 1.05, Color(0.30, 0.20, 0.13), Vector3(float(sp_i) * 0.52, 0.56, 0.08))
			thorn.rotation_degrees = Vector3(-28.0, float(sp_i) * 18.0, float(sp_i) * 12.0)
			paranoid.add_child(thorn)
		var gouge := _make_colored_box(Vector3(0.42, 0.09, 0.05), Color(0.78, 0.64, 0.42), Vector3(0.0, 0.42, 0.18))
		gouge.rotation_degrees.z = -18.0
		paranoid.add_child(gouge)
		site.add_child(paranoid)

		var bar_col := _make_box_collider(Vector3(3.0, 0.72, 0.55), Vector3(0.0, 0.36, 0.0))
		bar_col.disabled = true
		site.add_child(bar_col)
		eco_root.add_child(site)
		_trail_ecology_sites.append({
			"pos": site.position,
			"peaceful": peaceful,
			"paranoid": paranoid,
			"collider": bar_col,
		})


func _update_ecological_trail_props() -> void:
	for entry: Dictionary in _trail_ecology_sites:
		var pos: Vector3 = entry["pos"]
		var par: float = IslandBlackboard.get_paranoia_at(pos)
		var escalated: bool = GameState.first_blood_drawn and (par >= 0.20 or IslandBlackboard.base_heat >= 28.0)
		var p_node: Node3D = entry["peaceful"]
		var h_node: Node3D = entry["paranoid"]
		var c_shape: CollisionShape3D = entry["collider"]
		if is_instance_valid(p_node):
			p_node.visible = not escalated
		if is_instance_valid(h_node):
			h_node.visible = escalated
		if is_instance_valid(c_shape):
			c_shape.disabled = not escalated


func _sync_act3_spoiler_gate() -> void:
	var unlocked := GameState.tier4_arsenal_unlocked
	for prop: Node3D in _act3_gated_props:
		if not is_instance_valid(prop):
			continue
		prop.visible = unlocked
		for ch: Node in prop.get_children():
			if ch is CollisionShape3D:
				(ch as CollisionShape3D).disabled = not unlocked


func _trigger_broken_hope_sanctuary_state() -> void:
	for n: Node in get_tree().get_nodes_in_group("passive_sanctuary_apes"):
		if n is PrimateAgent:
			var ape := n as PrimateAgent
			ape.broken_hope_sanctuary = true
			if ape.proc_rig != null:
				ape.proc_rig.broken_hope_mode = true


# ==============================================================================
# PELAGUS 2.0 — 10-SHOT F4 AERIAL + GROUND FORWARD+ VERIFICATION RENDERER
# ==============================================================================

func _count_obstacle_entries() -> int:
	var n: int = 0
	for k: Variant in _obstacle_chunks.keys():
		n += (_obstacle_chunks[k] as Array).size()
	return n


func _count_multimesh_instances() -> int:
	var total: int = 0
	var stack: Array[Node] = [self]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is MultiMeshInstance3D and (cur as MultiMeshInstance3D).multimesh != null:
			total += (cur as MultiMeshInstance3D).multimesh.instance_count
		for ch: Node in cur.get_children():
			stack.append(ch)
	return total


func _parse_golden_capture_cli() -> void:
	var all_args: PackedStringArray = OS.get_cmdline_args()
	all_args.append_array(OS.get_cmdline_user_args())
	for arg: String in all_args:
		if arg.begins_with("--island-golden-capture="):
			_golden_capture_dir = arg.trim_prefix("--island-golden-capture=").strip_edges()
			if not _golden_capture_dir.is_empty():
				DirAccess.make_dir_recursive_absolute(_golden_capture_dir)
				_golden_capture_active = true
		elif arg.begins_with("--golden-mode="):
			_golden_capture_mode = arg.trim_prefix("--golden-mode=").strip_edges().to_lower()
		elif arg == "--perf-probe":
			_perf_probe_active = true


func _begin_golden_capture_mode() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	GameState.deployment_briefing_seen = true
	if hud != null:
		hud._dismiss_briefing()
		hud.visible = false
	if player != null:
		player.ui_blocks_input = true
		player.set_physics_process(false)
	if perimeter_guard != null:
		perimeter_guard.set_physics_process(false)
	if wildlife_director != null:
		wildlife_director.set_physics_process(false)
	if raid_director != null:
		raid_director.set_physics_process(false)
	_golden_cam = Camera3D.new()
	_golden_cam.name = "GoldenCaptureCamera"
	_golden_cam.fov = 72.0
	_golden_cam.near = 0.10
	_golden_cam.far = 11000.0
	add_child(_golden_cam)
	_golden_cam.current = true
	_golden_pass_idx = 1 if _golden_capture_mode == "fog_on" else 0
	_perf_frame_samples_ms.clear()
	_last_frame_usec = Time.get_ticks_usec()
	_stage_golden_biome_shot(0)


func _stage_golden_biome_shot(step: int) -> void:
	_golden_capture_step = step
	_golden_capture_wait = 24
	var cam_pos := Vector3.ZERO
	var look_pt := Vector3.ZERO
	var suppress_fog := false

	match step:
		0:
			# Shot 1: Unfiltered F4 Fog-OFF Full-Archipelago Bird's-Eye View (answers 205840.png directly!)
			suppress_fog = true
			GameState.cycle_time_sec = 250.0
			if weather_controller != null:
				weather_controller.force_weather_state(WeatherController.WeatherState.CLEAR, 120.0)
			cam_pos = Vector3(240.0, 620.0, 1080.0)
			look_pt = Vector3(30.0, 45.0, -180.0)
		1:
			# Shot 2: Unfiltered F4 Mid-Altitude Rainforest Canopy Closure -> 226m Smoking Volcano Skyline (answers 205900.png!)
			suppress_fog = true
			GameState.cycle_time_sec = 265.0
			if weather_controller != null:
				weather_controller.force_weather_state(WeatherController.WeatherState.CLEAR, 120.0)
			cam_pos = Vector3(95.0, 86.0, 395.0)
			look_pt = Vector3(-15.0, 72.0, -320.0)
		2:
			# Shot 3: S1 Crescent Coconut-Palm Lagoon, Gerstner Breaking Surf, Turquoise Coral Reef & Beachhead Camp [C1]
			GameState.cycle_time_sec = 235.0
			if weather_controller != null:
				weather_controller.force_weather_state(WeatherController.WeatherState.CLEAR, 120.0)
			cam_pos = Vector3(-42.0, maxf(12.5, sample_height(-42.0, 448.0) + 9.5), 448.0)
			look_pt = Vector3(32.0, 5.2, 392.0)
		3:
			# Shot 4: SE Turquoise Sandbar Causeway & Offshore Reef Islet ([C6] Marine Pier, Wrecked Research Boat & Volcano Vista)
			suppress_fog = true
			GameState.cycle_time_sec = 285.0
			if weather_controller != null:
				weather_controller.force_weather_state(WeatherController.WeatherState.CLEAR, 120.0)
			cam_pos = Vector3(804.0, sample_height(785.0, 565.0) + 8.5, 580.0)
			look_pt = Vector3(520.0, 18.0, 360.0)
		4:
			# Shot 5: S2 Collapsed Hydro-Viaduct Dam Reservoir, Stilt-Root Mangroves, 16m Watchtower & Voronoi Rain Ripples (answers 152603.png!)
			GameState.cycle_time_sec = 360.0
			if weather_controller != null:
				weather_controller.force_weather_state(WeatherController.WeatherState.TROPICAL_RAINSTORM, 120.0)
				weather_controller.step_weather(0.2)
			cam_pos = Vector3(-184.0, MARSH_WATER_Y + 3.2, 99.0)
			look_pt = Vector3(-226.0, MARSH_WATER_Y + 5.0, 66.0)
		5:
			# Shot 6: S3 36m Two-Tiered East Karst Waterfall, Roaring Mist Plume, Emerald Plunge Pool & Cathedral Banyans
			GameState.cycle_time_sec = 290.0
			if weather_controller != null:
				weather_controller.force_weather_state(WeatherController.WeatherState.CLEAR, 120.0)
				weather_controller.step_weather(0.2)
			cam_pos = Vector3(305.0, WATERFALL_PLUNGE_WATER_Y + 3.4, -49.5)
			look_pt = Vector3(288.0, WATERFALL_PLUNGE_WATER_Y + 18.5, -86.0)
		6:
			# Shot 7: S3 Cliff-Embedded Bio-Containment Karst Cave & Stripe-Free Planar Jungle Outcrops (answers 205703.png!)
			GameState.cycle_time_sec = 845.0
			if weather_controller != null:
				weather_controller.force_weather_state(WeatherController.WeatherState.CLEAR, 120.0)
				weather_controller.step_weather(0.2)
			cam_pos = Vector3(206.5, sample_height(210.0, -55.0) + 2.2, -31.5)
			look_pt = Vector3(210.0, sample_height(210.0, -55.0) + 5.5, -52.0)
		7:
			# Shot 8: S4 Sculpted Canyon Cliff Escarpments (zero BoxMesh bricks!), Feathered Bamboo, Rope Bridge & Survey Zipline (answers 205718.png!)
			suppress_fog = true
			GameState.cycle_time_sec = 280.0
			if weather_controller != null:
				weather_controller.force_weather_state(WeatherController.WeatherState.CLEAR, 120.0)
				weather_controller.step_weather(0.2)
			cam_pos = Vector3(-34.0, sample_height(-30.0, -234.0) + 3.6, -229.0)
			look_pt = Vector3(-30.0, sample_height(-30.0, -234.0) + 0.8, -286.0)
		8:
			# Shot 9: S5 Smoking Mt. Pelagus Stratovolcano, Open Molten Lava Channels, Columnar Basalt Bridges & Shattered Geodome
			suppress_fog = true
			GameState.cycle_time_sec = 320.0
			if weather_controller != null:
				weather_controller.force_weather_state(WeatherController.WeatherState.CLEAR, 120.0)
				weather_controller.step_weather(0.2)
			cam_pos = Vector3(-18.0, sample_height(-18.0, -370.0) + 8.5, -370.0)
			look_pt = Vector3(-22.0, sample_height(-22.0, -445.0) + 12.0, -475.0)
		9:
			# Shot 10: F4 Fog-OFF Exterior/Aerial Overview of Cliff-Embedded HeartlandSanctuaryCave & Lava Caldera (answers 205742.png shoebox!)
			suppress_fog = true
			GameState.cycle_time_sec = 310.0
			GameState.tier4_arsenal_unlocked = true
			_sync_act3_spoiler_gate()
			_trigger_broken_hope_sanctuary_state()
			if weather_controller != null:
				weather_controller.force_weather_state(WeatherController.WeatherState.CLEAR, 120.0)
				weather_controller.step_weather(0.2)
			cam_pos = Vector3(12.0, sample_height(0.0, -475.0) + 12.5, -424.0)
			look_pt = Vector3(0.0, sample_height(0.0, -475.0) + 5.5, -478.0)

	if _golden_capture_mode == "both":
		suppress_fog = (_golden_pass_idx == 0)
	elif _golden_capture_mode == "fog_on":
		suppress_fog = false
	elif _golden_capture_mode == "fog_off":
		suppress_fog = true
	if spectator_inspector != null:
		spectator_inspector.fog_suppressed = suppress_fog
	# Guarantee camera is strictly above local ground terrain (never clipped inside a hill!)
	cam_pos.y = maxf(cam_pos.y, sample_height(cam_pos.x, cam_pos.z) + 2.2)
	_golden_cam.global_position = cam_pos
	_golden_cam.look_at(look_pt, Vector3.UP)
	if foliage_streamer != null and cam_pos.y < 140.0:
		_last_obs_chunk = Vector2i(99999, 99999)
		foliage_streamer._last_center_chunk = Vector2i(99999, 99999)
		foliage_streamer.update_chunks_around(cam_pos, true)
	_update_biome_atmosphere_and_region(1.0)


func _step_golden_capture_frames() -> void:
	var now_us := Time.get_ticks_usec()
	if _last_frame_usec > 0:
		var dt_ms := float(now_us - _last_frame_usec) * 0.001
		if dt_ms > 0.1 and dt_ms < 500.0:
			_perf_frame_samples_ms.append(dt_ms)
	_last_frame_usec = now_us
	if _golden_capture_wait > 0:
		_golden_capture_wait -= 1
		return
	var filenames: Array[String] = [
		"01_f4_aerial_full_archipelago_fog_off.png",
		"02_f4_mid_altitude_rainforest_canopy_closure.png",
		"03_s1_crescent_lagoon_palms_gerstner_surf.png",
		"04_se_sandbar_causeway_and_offshore_reef_islet.png",
		"05_s2_hydro_dam_reservoir_and_mangrove_delta.png",
		"06_s3_36m_two_tiered_karst_waterfall_plunge_pool.png",
		"07_s3_cliff_embedded_karst_cave_and_outcrops.png",
		"08_s4_sculpted_canyon_escarpment_bridge_and_zipline.png",
		"09_s5_volcano_open_molten_lava_and_basalt_bridges.png",
		"10_s5_cliff_embedded_sanctuary_cavern_overview.png",
	]
	var img := get_viewport().get_texture().get_image()
	if img != null:
		var sub_name := "fog_off" if _golden_pass_idx == 0 else "fog_on"
		var out_dir := _golden_capture_dir.path_join(sub_name) if _golden_capture_mode == "both" else _golden_capture_dir
		DirAccess.make_dir_recursive_absolute(out_dir)
		var out_file := out_dir.path_join(filenames[_golden_capture_step])
		img.save_png(out_file)
		print("[GOLDEN-CAPTURE] Saved %s (%dx%d)" % [out_file, img.get_width(), img.get_height()])
	if _golden_capture_step + 1 < filenames.size():
		_stage_golden_biome_shot(_golden_capture_step + 1)
	elif _golden_capture_mode == "both" and _golden_pass_idx == 0:
		_golden_pass_idx = 1
		_stage_golden_biome_shot(0)
	else:
		var avg_ms: float = 0.0
		if not _perf_frame_samples_ms.is_empty():
			for v: float in _perf_frame_samples_ms:
				avg_ms += v
			avg_ms /= float(_perf_frame_samples_ms.size())
		var manifest := {
			"mode": _golden_capture_mode,
			"build_ms": _build_time_ms,
			"nodes": get_tree().get_node_count(),
			"mm_instances": _count_multimesh_instances(),
			"obstacle_entries": _count_obstacle_entries(),
			"avg_frame_ms": snappedf(avg_ms, 0.01),
		}
		var mf := FileAccess.open(_golden_capture_dir.path_join("capture_manifest.json"), FileAccess.WRITE)
		if mf != null:
			mf.store_string(JSON.stringify(manifest, "\t"))
			mf.close()
		print("[GOLDEN-CAPTURE] Completed (%s) avg_frame_ms=%.2f mm_instances=%d" % [_golden_capture_mode, avg_ms, int(manifest["mm_instances"])])
		get_tree().quit(0)
