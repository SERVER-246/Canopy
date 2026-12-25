class_name LookDevCornerBuilder
extends Node3D

## Stage 1A — 50m x 50m Tier 1 Look-Dev Benchmark Corner (`Crysis 2/3 Remastered x K-Pop Demon Hunters`).
## Validates every locked rule in `studio/style_sheet/VISUAL_STYLE_SHEET.md` before rolling out
## across the full 1.2 km x 1.2 km Pelagus Island:
##  1) 60/30/10 palette + #101417 anti-black-crush floor + CameraAttributesPractical portal eye adaptation
##  2) Carved wet-mud S-curve footpath + triplanar humus/moss/litter + moving canopy dapple shadows
##  3) Eye-level (1.45m - 1.95m) tall grass crouch submersion + traveling gust waves + ape stalking wakes
##  4) Overgrown Brutalist Concrete Viaduct Arch & Quarantine Side-Bunker (3-band capillary soak/moss/concrete)
##  5) Murky marsh pool (Beer's-Law depth fade + duckweed shoreline scum + rain & wading concentric ripples)
##  6) Overhead +14m-22m canopy bough highways + Gibbon branch-landing crown shudder & falling leaf shower
##  7) Zone-tinted Fresnel primate rim, light-gated tapetum eye-glint, Camp Lightboat, Thermal mud camo, 4-bracket visor

const WATER_LEVEL_Y: float = -0.35
const POOL_CENTER := Vector2(-5.5, -9.0)
const POOL_RADII := Vector2(11.5, 7.5)

enum PresetMode {
	SUNLIT_DAY = 1,
	HEAVY_RAIN = 2,
	GOLDEN_DUSK = 3,
	BLACKOUT_NIGHT = 4,
	ACT3_THERMAL = 5,
}

var world_env: WorldEnvironment = null
var sky_mat: ProceduralSkyMaterial = null
var cam_attrs: CameraAttributesPractical = null
var sun_light: DirectionalLight3D = null

var player_rig: Node3D = null
var player_cam: Camera3D = null
var flashlight_spot: SpotLight3D = null
var viewmodel_root: Node3D = null

var terrain_mat: ShaderMaterial = null
var grass_mat: ShaderMaterial = null
var ruin_mat: ShaderMaterial = null
var water_mat: ShaderMaterial = null
var canopy_mat: ShaderMaterial = null
var viewmodel_metal_mat: ShaderMaterial = null
var viewmodel_stock_mat: ShaderMaterial = null
var viewmodel_glove_mat: ShaderMaterial = null

var _primate_coat_mats: Array[ShaderMaterial] = []
var _primate_eye_mats: Array[ShaderMaterial] = []
var _sunbeam_meshes: Array[MeshInstance3D] = []

var _stalker_ape: Node3D = null
var _stalker_rig: ProceduralPrimateRig = null
var _stalker_eye_mats: Array[ShaderMaterial] = []

var _wader_ape: Node3D = null
var _wader_rig: ProceduralPrimateRig = null

var _canopy_gibbon: Node3D = null
var _canopy_gibbon_rig: ProceduralPrimateRig = null

var _ridge_ape: Node3D = null
var _tapanuli_mud_ape: Node3D = null
var _sanctuary_mother_ape: Node3D = null
var _sanctuary_infant_ape: Node3D = null

var _pollen_particles: CPUParticles3D = null
var _steam_particles: CPUParticles3D = null
var _rain_particles: CPUParticles3D = null
var _falling_leaves_particles: CPUParticles3D = null
var _leaf_shred_particles: CPUParticles3D = null
var _camp_work_lamp: OmniLight3D = null
var _bunker_bounce_lamp: OmniLight3D = null

# Visor HUD nodes
var _visor_brackets: Array[ColorRect] = []
var _preset_label: Label = null
var _telemetry_label: Label = null
var _rangefinder_label: Label = null

# Interactive & simulation state
var _current_preset: int = PresetMode.SUNLIT_DAY
var _sim_time: float = 0.0
var _weather_wetness: float = 0.28
var _thermal_active: bool = false
var _binoculars_active: bool = false
var _crouched: bool = false
var _yaw: float = 0.10
var _pitch: float = -0.04
var _blast_wake := Vector4(0.0, 0.0, 0.0, 0.0)
var _blast_timer: float = 0.0
var _gibbon_hop_timer: float = 0.0
var _gibbon_at_east_perch: bool = false
var _shudder_amp: float = 0.0
var _shudder_pos := Vector3(-1.5, 14.5, -8.5)

# Optional deterministic screenshot capture (`--lookdev-capture=<dir>`)
var _capture_dir: String = ""
var _capture_active: bool = false
var _capture_step: int = 0
var _capture_wait_frames: int = 0


static func trail_center_x(z: float) -> float:
	return sin(z * 0.095) * 4.2 + 2.2


static func sample_ground_height(x: float, z: float) -> float:
	# Sunken marsh basin around (-5.5, -9.0)
	var dx_p: float = (x - POOL_CENTER.x) / POOL_RADII.x
	var dz_p: float = (z - POOL_CENTER.y) / POOL_RADII.y
	var pool_r2: float = dx_p * dx_p + dz_p * dz_p
	var marsh_dip: float = 0.0
	if pool_r2 < 1.35:
		var t: float = clampf(1.0 - pool_r2 / 1.35, 0.0, 1.0)
		marsh_dip = -1.62 * t * t

	# Curved dry tactical mud footpath embankment so trail skirts cleanly alongside the pool
	var d_trail: float = absf(x - trail_center_x(z))
	var trail_berm: float = (1.0 - smoothstep(1.4, 4.2, d_trail)) * 0.52

	# Gentle rolling jungle floor + rising eastern bunker slope + distant northern ridge (60m vista)
	var undulation: float = sin(x * 0.11) * cos(z * 0.09) * 0.34 + sin((x + z) * 0.06) * 0.24
	var east_bank: float = smoothstep(5.5, 22.0, x) * 2.15
	var west_berm: float = smoothstep(-15.0, -28.0, x) * 2.65
	var north_ridge: float = smoothstep(-22.0, -62.0, z) * 11.2
	var h: float = 0.18 + undulation + marsh_dip + east_bank + west_berm + north_ridge
	if d_trail < 3.6:
		h = maxf(h, 0.16 + undulation * 0.25) + trail_berm * 0.15
	return h


func _ready() -> void:
	_parse_cli_capture_arg()
	if not DisplayServer.get_name().to_lower().contains("headless") and not _capture_active:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	_init_shared_materials()
	_build_environment_and_sky()
	_build_terrain_and_water()
	_build_brutalist_viaduct_bunker_and_camp_lightboat()
	_build_four_layer_jungle_and_canopy_highways()
	_build_living_air_particles_and_sunbeams()
	_build_simulation_primates()
	_build_player_camera_and_world_coupled_viewmodel()
	_build_minimal_visor_hud()

	apply_preset(PresetMode.SUNLIT_DAY)

	if _capture_active:
		_stage_capture_shot(0)


func _parse_cli_capture_arg() -> void:
	var all_args: PackedStringArray = OS.get_cmdline_args()
	all_args.append_array(OS.get_cmdline_user_args())
	for arg: String in all_args:
		if arg.begins_with("--lookdev-capture="):
			_capture_dir = arg.trim_prefix("--lookdev-capture=").strip_edges()
			if not _capture_dir.is_empty():
				DirAccess.make_dir_recursive_absolute(_capture_dir)
				_capture_active = true


func _init_shared_materials() -> void:
	terrain_mat = ShaderMaterial.new()
	terrain_mat.shader = load("res://shaders/lookdev_terrain_mud.gdshader") as Shader
	terrain_mat.set_shader_parameter("water_level_y", WATER_LEVEL_Y)

	grass_mat = ShaderMaterial.new()
	grass_mat.shader = load("res://shaders/lookdev_tall_grass.gdshader") as Shader

	ruin_mat = ShaderMaterial.new()
	ruin_mat.shader = load("res://shaders/brutalist_ruin.gdshader") as Shader
	ruin_mat.set_shader_parameter("water_level_y", WATER_LEVEL_Y)

	water_mat = ShaderMaterial.new()
	water_mat.shader = load("res://shaders/lookdev_murky_water.gdshader") as Shader
	water_mat.set_shader_parameter("pool_center", POOL_CENTER)
	water_mat.set_shader_parameter("pool_radii", POOL_RADII)
	water_mat.set_shader_parameter("max_pool_depth", 1.25)

	canopy_mat = ShaderMaterial.new()
	canopy_mat.shader = load("res://shaders/lookdev_canopy_bough.gdshader") as Shader

	var vm_shader := load("res://shaders/lookdev_viewmodel_metal.gdshader") as Shader
	viewmodel_metal_mat = ShaderMaterial.new()
	viewmodel_metal_mat.shader = vm_shader
	viewmodel_metal_mat.set_shader_parameter("base_albedo", Color(0.16, 0.17, 0.19))
	viewmodel_metal_mat.set_shader_parameter("base_metallic", 0.84)
	viewmodel_metal_mat.set_shader_parameter("base_roughness", 0.28)
	viewmodel_metal_mat.set_shader_parameter("micro_pattern_scale", 62.0)

	viewmodel_stock_mat = ShaderMaterial.new()
	viewmodel_stock_mat.shader = vm_shader
	viewmodel_stock_mat.set_shader_parameter("base_albedo", Color(0.28, 0.18, 0.11))
	viewmodel_stock_mat.set_shader_parameter("base_metallic", 0.08)
	viewmodel_stock_mat.set_shader_parameter("base_roughness", 0.56)
	viewmodel_stock_mat.set_shader_parameter("micro_pattern_scale", 28.0)

	viewmodel_glove_mat = ShaderMaterial.new()
	viewmodel_glove_mat.shader = vm_shader
	viewmodel_glove_mat.set_shader_parameter("base_albedo", Color(0.11, 0.13, 0.12))
	viewmodel_glove_mat.set_shader_parameter("base_metallic", 0.22)
	viewmodel_glove_mat.set_shader_parameter("base_roughness", 0.42)
	viewmodel_glove_mat.set_shader_parameter("micro_pattern_scale", 88.0)


func _build_environment_and_sky() -> void:
	world_env = WorldEnvironment.new()
	var env := Environment.new()

	sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sun_angle_max = 24.0
	sky_mat.sun_curve = 0.08
	var sky := Sky.new()
	sky.sky_material = sky_mat

	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.34
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 6.0

	var is_headless := DisplayServer.get_name().to_lower().contains("headless")
	env.ssao_enabled = not is_headless
	env.ssao_radius = 1.35
	env.ssao_intensity = 2.35
	env.ssr_enabled = not is_headless
	env.glow_enabled = not is_headless
	env.glow_intensity = 0.28
	env.glow_bloom = 0.03

	env.fog_enabled = true
	env.fog_aerial_perspective = 0.18
	env.volumetric_fog_enabled = not is_headless
	env.volumetric_fog_anisotropy = 0.76
	env.volumetric_fog_length = 95.0

	# Portal Eye Adaptation (~0.5s smooth auto-exposure stepping out of dark bunker/cave into sun, clamped to avoid sky washout!)
	cam_attrs = CameraAttributesPractical.new()
	cam_attrs.auto_exposure_enabled = not is_headless
	cam_attrs.auto_exposure_speed = 2.2
	cam_attrs.auto_exposure_min_sensitivity = 75.0
	cam_attrs.auto_exposure_max_sensitivity = 250.0
	world_env.camera_attributes = cam_attrs
	world_env.environment = env
	add_child(world_env)

	sun_light = DirectionalLight3D.new()
	sun_light.shadow_enabled = true
	sun_light.light_volumetric_fog_energy = 2.4
	sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun_light.directional_shadow_max_distance = 85.0
	add_child(sun_light)

	# Localized valley mist pocket drifting beneath the brutalist viaduct arch
	if not is_headless:
		var arch_fog := FogVolume.new()
		arch_fog.size = Vector3(26.0, 7.5, 20.0)
		arch_fog.position = Vector3(-3.0, 2.2, -11.5)
		var fmat := FogMaterial.new()
		fmat.density = 0.032
		fmat.albedo = Color(0.72, 0.84, 0.82)
		arch_fog.material = fmat
		add_child(arch_fog)


func _build_terrain_and_water() -> void:
	# High-resolution 56m x 56m core (0.5m cells) + outer backdrop ridge out to +-72m
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var xs: Array[float] = []
	var zs: Array[float] = []
	var cur: float = -72.0
	while cur <= 72.001:
		xs.append(cur)
		zs.append(cur)
		if cur >= -28.0 and cur < 28.0:
			cur += 0.5
		else:
			cur += 4.0

	for iz: int in range(zs.size() - 1):
		var z0: float = zs[iz]
		var z1: float = zs[iz + 1]
		for ix: int in range(xs.size() - 1):
			var x0: float = xs[ix]
			var x1: float = xs[ix + 1]
			var v00 := Vector3(x0, sample_ground_height(x0, z0), z0)
			var v10 := Vector3(x1, sample_ground_height(x1, z0), z0)
			var v01 := Vector3(x0, sample_ground_height(x0, z1), z1)
			var v11 := Vector3(x1, sample_ground_height(x1, z1), z1)

			st.set_uv(Vector2(x0 * 0.1, z0 * 0.1))
			st.add_vertex(v00)
			st.set_uv(Vector2(x1 * 0.1, z0 * 0.1))
			st.add_vertex(v10)
			st.set_uv(Vector2(x0 * 0.1, z1 * 0.1))
			st.add_vertex(v01)

			st.set_uv(Vector2(x1 * 0.1, z0 * 0.1))
			st.add_vertex(v10)
			st.set_uv(Vector2(x1 * 0.1, z1 * 0.1))
			st.add_vertex(v11)
			st.set_uv(Vector2(x0 * 0.1, z1 * 0.1))
			st.add_vertex(v01)

	st.generate_normals()
	var terrain_mesh := st.commit()
	var terrain_mi := MeshInstance3D.new()
	terrain_mi.name = "LookDevTerrain50m"
	terrain_mi.mesh = terrain_mesh
	terrain_mi.material_override = terrain_mat
	add_child(terrain_mi)

	var tbody := StaticBody3D.new()
	var tcol := CollisionShape3D.new()
	tcol.shape = terrain_mesh.create_trimesh_shape()
	tbody.add_child(tcol)
	add_child(tbody)

	# Sunken Murky Marsh Pool Water Plane (Beer's-Law depth fade + shoreline duckweed + wading ripples)
	var water_mi := MeshInstance3D.new()
	water_mi.name = "MurkyMarshPool"
	var wplane := PlaneMesh.new()
	wplane.size = Vector2(28.0, 20.0)
	wplane.subdivide_width = 48
	wplane.subdivide_depth = 36
	water_mi.mesh = wplane
	water_mi.material_override = water_mat
	water_mi.position = Vector3(POOL_CENTER.x, WATER_LEVEL_Y, POOL_CENTER.y)
	add_child(water_mi)


func _build_brutalist_viaduct_bunker_and_camp_lightboat() -> void:
	var ruins := Node3D.new()
	ruins.name = "OvergrownBrutalistRuins"
	add_child(ruins)

	# 1) Collapsed Concrete Research Viaduct Arch spanning marsh & trail (`Crysis 3` Liberty Dome decay!)
	# West Pier planted deep in marsh water -> showcases 3-band capillary soak + moss + chalky concrete!
	_add_ruin_box(ruins, Vector3(2.4, 8.8, 3.0), Vector3(-7.6, 2.8, -10.8), Vector3(0.0, 0.08, 0.03))
	_add_ruin_box(ruins, Vector3(3.2, 1.4, 3.8), Vector3(-7.6, -0.5, -10.8))
	# East Pier flanking the wet-mud trail
	_add_ruin_box(ruins, Vector3(2.4, 8.6, 3.0), Vector3(4.6, 3.8, -10.5), Vector3(0.0, -0.06, -0.02))
	_add_ruin_box(ruins, Vector3(3.1, 1.5, 3.6), Vector3(4.6, 0.4, -10.5))
	# Fractured Overhead Concrete Deck Girder (broken gap in center letting volumetric sunshaft slice through!)
	_add_ruin_box(ruins, Vector3(5.6, 1.65, 3.4), Vector3(-5.5, 7.1, -10.7), Vector3(0.0, 0.0, -0.08))
	_add_ruin_box(ruins, Vector3(5.2, 1.65, 3.4), Vector3(2.8, 7.0, -10.5), Vector3(0.0, 0.0, 0.06))
	# Fallen concrete slab half-submerged in the murky water
	_add_ruin_box(ruins, Vector3(2.8, 0.75, 2.1), Vector3(-2.4, WATER_LEVEL_Y + 0.08, -9.8), Vector3(0.18, 0.35, -0.22))

	# Exposed rusted rebar rods jutting out of fractured viaduct deck
	var rebar_mat := StandardMaterial3D.new()
	rebar_mat.albedo_color = Color(0.46, 0.25, 0.16)
	rebar_mat.roughness = 0.62
	rebar_mat.metallic = 0.65
	for i: int in range(6):
		var rod := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.032
		cyl.bottom_radius = 0.032
		cyl.height = 1.65
		cyl.material = rebar_mat
		rod.mesh = cyl
		rod.position = Vector3(-2.4 + float(i) * 0.48, 6.85 + sin(float(i)) * 0.22, -10.5 + cos(float(i) * 1.7) * 0.6)
		rod.rotation = Vector3(0.25 * sin(float(i)), 0.0, PI * 0.46 + float(i) * 0.06)
		ruins.add_child(rod)

	# Distant Sky-Grid Containment Truss Spire rising above treeline at z = -44m (zero-HUD orientation landmark!)
	_add_ruin_box(ruins, Vector3(2.2, 22.0, 2.2), Vector3(-16.0, 12.0, -42.0), Vector3(0.04, 0.2, -0.05))
	_add_ruin_box(ruins, Vector3(7.5, 1.1, 1.4), Vector3(-15.5, 21.5, -42.0), Vector3(0.0, 0.2, -0.10))

	# 2) Dark Quarantine Side-Bunker with Bright Jungle Doorway Portal + Warm Amber Interior Floor Bounce
	var by: float = sample_ground_height(10.5, 5.5)
	_add_ruin_box(ruins, Vector3(6.4, 0.35, 6.6), Vector3(10.5, by + 0.05, 5.5)) # Floor
	_add_ruin_box(ruins, Vector3(6.4, 3.3, 0.55), Vector3(10.5, by + 1.75, 2.4))  # North wall
	_add_ruin_box(ruins, Vector3(6.4, 3.3, 0.55), Vector3(10.5, by + 1.75, 8.6))  # South wall
	_add_ruin_box(ruins, Vector3(0.55, 3.3, 6.6), Vector3(13.5, by + 1.75, 5.5))  # East back wall
	# West doorway portal facing the sunlit trail
	_add_ruin_box(ruins, Vector3(0.55, 3.3, 2.1), Vector3(7.5, by + 1.75, 3.2))
	_add_ruin_box(ruins, Vector3(0.55, 3.3, 2.1), Vector3(7.5, by + 1.75, 7.8))
	_add_ruin_box(ruins, Vector3(0.55, 0.95, 2.6), Vector3(7.5, by + 2.92, 5.5))
	_add_ruin_box(ruins, Vector3(6.8, 0.45, 7.0), Vector3(10.5, by + 3.55, 5.5))  # Roof slab

	_bunker_bounce_lamp = OmniLight3D.new()
	_bunker_bounce_lamp.position = Vector3(11.4, by + 1.15, 5.5)
	_bunker_bounce_lamp.light_color = Color(0.96, 0.62, 0.24)
	_bunker_bounce_lamp.light_energy = 1.85
	_bunker_bounce_lamp.omni_range = 7.5
	ruins.add_child(_bunker_bounce_lamp)

	# 3) Bold 2D Diegetic Prop Branding: Aethelgard Bio-Hazard Placard & High-Chroma Red Fuel Jerrycan (`#C8332B`)
	var sign_y: float = sample_ground_height(4.8, -2.5)
	var post := MeshInstance3D.new()
	var pcyl := CylinderMesh.new()
	pcyl.top_radius = 0.045
	pcyl.bottom_radius = 0.05
	pcyl.height = 1.65
	pcyl.material = rebar_mat
	post.mesh = pcyl
	post.position = Vector3(4.8, sign_y + 0.80, -2.5)
	ruins.add_child(post)

	var placard := MeshInstance3D.new()
	var pbox := BoxMesh.new()
	pbox.size = Vector3(0.86, 0.58, 0.05)
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(0.88, 0.68, 0.14)
	pmat.roughness = 0.48
	pbox.material = pmat
	placard.mesh = pbox
	placard.position = Vector3(4.8, sign_y + 1.42, -2.5)
	placard.rotation_degrees = Vector3(0.0, -24.0, -3.0)
	ruins.add_child(placard)

	var stripe := MeshInstance3D.new()
	var sbox := BoxMesh.new()
	sbox.size = Vector3(0.78, 0.16, 0.06)
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.78, 0.16, 0.14)
	smat.roughness = 0.42
	sbox.material = smat
	stripe.mesh = sbox
	stripe.position = Vector3(0.0, 0.14, 0.0)
	placard.add_child(stripe)

	var sign_lbl := Label3D.new()
	sign_lbl.text = "AETHELGARD BIO-RESOURCES\nQUARANTINE ZONE // POST BRAVO"
	sign_lbl.font_size = 20
	sign_lbl.pixel_size = 0.0022
	sign_lbl.modulate = Color(0.08, 0.08, 0.09)
	sign_lbl.outline_size = 0
	sign_lbl.position = Vector3(0.0, -0.08, 0.032)
	placard.add_child(sign_lbl)

	# Red Fuel Jerrycan anchor prop beside bunker steps
	var can_mi := MeshInstance3D.new()
	var cbox := BoxMesh.new()
	cbox.size = Vector3(0.24, 0.38, 0.32)
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(0.78, 0.20, 0.17)
	cmat.roughness = 0.36
	cbox.material = cmat
	can_mi.mesh = cbox
	can_mi.position = Vector3(6.9, sample_ground_height(6.9, 3.8) + 0.19, 3.8)
	can_mi.rotation_degrees = Vector3(0.0, 18.0, 0.0)
	ruins.add_child(can_mi)

	# 4) Forward Camp "Fragile Lightboat" Alcove (South-East corner: olive canvas tent + warm work lamp + cyan Cryo-Cooler)
	var cx: float = 6.2
	var cz: float = 15.5
	var cy: float = sample_ground_height(cx, cz)
	var canvas_mat := StandardMaterial3D.new()
	canvas_mat.albedo_color = Color(0.24, 0.29, 0.20)
	canvas_mat.roughness = 0.88
	for side: float in [-1.0, 1.0]:
		var flap := MeshInstance3D.new()
		var fbox := BoxMesh.new()
		fbox.size = Vector3(0.08, 2.2, 3.2)
		fbox.material = canvas_mat
		flap.mesh = fbox
		flap.position = Vector3(cx + side * 0.82, cy + 0.92, cz)
		flap.rotation.z = side * 0.46
		ruins.add_child(flap)

	var cryo_mi := MeshInstance3D.new()
	var cr_box := BoxMesh.new()
	cr_box.size = Vector3(0.62, 0.72, 0.48)
	var cr_mat := StandardMaterial3D.new()
	cr_mat.albedo_color = Color(0.14, 0.24, 0.28)
	cr_mat.roughness = 0.35
	cr_box.material = cr_mat
	cryo_mi.mesh = cr_box
	cryo_mi.position = Vector3(cx + 0.15, cy + 0.36, cz + 0.45)
	ruins.add_child(cryo_mi)

	var vial_glow := MeshInstance3D.new()
	var vbox := BoxMesh.new()
	vbox.size = Vector3(0.42, 0.18, 0.08)
	var vmat := StandardMaterial3D.new()
	vmat.albedo_color = Color(0.29, 0.86, 0.78)
	vmat.emission_enabled = true
	vmat.emission = Color(0.29, 0.86, 0.78)
	vmat.emission_energy_multiplier = 2.8
	vbox.material = vmat
	vial_glow.mesh = vbox
	vial_glow.position = Vector3(0.0, 0.14, -0.24)
	cryo_mi.add_child(vial_glow)

	_camp_work_lamp = OmniLight3D.new()
	_camp_work_lamp.position = Vector3(cx - 0.35, cy + 1.45, cz - 0.85)
	_camp_work_lamp.light_color = Color(1.0, 0.72, 0.34)
	_camp_work_lamp.light_energy = 2.4
	_camp_work_lamp.omni_range = 10.5
	_camp_work_lamp.shadow_enabled = true
	ruins.add_child(_camp_work_lamp)


func _add_ruin_box(parent: Node3D, sz: Vector3, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = ruin_mat
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)

	var sb := StaticBody3D.new()
	sb.position = pos
	sb.rotation = rot
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = sz
	cs.shape = bs
	sb.add_child(cs)
	parent.add_child(sb)


func _build_four_layer_jungle_and_canopy_highways() -> void:
	var flora := Node3D.new()
	flora.name = "FourLayerCrysisJungle"
	add_child(flora)

	var bark_mat := StandardMaterial3D.new()
	bark_mat.albedo_color = Color(0.16, 0.13, 0.10)
	bark_mat.roughness = 0.90

	# Layer 2: Seam-hiding Basalt Cliff-Strata Boulders & Arching Strangler-Fig Roots along Marsh Bank
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261225
	for i: int in range(28):
		var ang: float = (float(i) / 28.0) * TAU
		var rx: float = POOL_CENTER.x + cos(ang) * (POOL_RADII.x * rng.randf_range(0.86, 1.18))
		var rz: float = POOL_CENTER.y + sin(ang) * (POOL_RADII.y * rng.randf_range(0.86, 1.20))
		if absf(rx - trail_center_x(rz)) < 1.8:
			continue
		var ry: float = sample_ground_height(rx, rz)
		var rock := MeshInstance3D.new()
		var rmesh := SphereMesh.new()
		rmesh.radial_segments = 7
		rmesh.rings = 4
		rmesh.radius = 0.5
		rmesh.height = 0.85
		rock.mesh = rmesh
		rock.material_override = ruin_mat
		rock.position = Vector3(rx, ry + 0.15, rz)
		rock.scale = Vector3(rng.randf_range(1.2, 2.8), rng.randf_range(0.7, 1.6), rng.randf_range(1.1, 2.5))
		rock.rotation = Vector3(rng.randf_range(-0.2, 0.2), rng.randf() * TAU, rng.randf_range(-0.2, 0.2))
		flora.add_child(rock)

	# Gnarled arching strangler-fig roots wading from dry bank into murky water
	for r_idx: int in range(9):
		var root_mi := MeshInstance3D.new()
		var rcyl := CylinderMesh.new()
		rcyl.top_radius = 0.11
		rcyl.bottom_radius = 0.24
		rcyl.height = 4.4
		rcyl.material = bark_mat
		root_mi.mesh = rcyl
		var rx: float = -12.5 + float(r_idx) * 1.9
		var rz: float = -3.0 - sin(float(r_idx)) * 1.6
		root_mi.position = Vector3(rx, sample_ground_height(rx, rz) + 0.65, rz)
		root_mi.rotation = Vector3(0.68, float(r_idx) * 0.45, 0.22)
		flora.add_child(root_mi)

	# Pale hacked machete bamboo stumps beside trail (visual tracking / patrol-paranoia storytelling cue!)
	var stump_mat := StandardMaterial3D.new()
	stump_mat.albedo_color = Color(0.64, 0.58, 0.36)
	stump_mat.roughness = 0.76
	for s_i: int in range(5):
		var sz_pos: float = 9.5 + float(s_i) * 0.45
		var sx_pos: float = trail_center_x(sz_pos) - 1.65 + sin(float(s_i) * 2.1) * 0.35
		var stump := MeshInstance3D.new()
		var scyl := CylinderMesh.new()
		scyl.top_radius = 0.045
		scyl.bottom_radius = 0.055
		scyl.height = 0.42 + float(s_i % 3) * 0.11
		scyl.material = stump_mat
		stump.mesh = scyl
		stump.position = Vector3(sx_pos, sample_ground_height(sx_pos, sz_pos) + 0.18, sz_pos)
		stump.rotation = Vector3(0.08, 0.0, 0.12)
		flora.add_child(stump)

	# Layer 4: 16 Emergent Buttress-Root Canopy Trees + Horizontal +15m Bough Highways + Foreground Vine Vignette
	var tree_spots: Array[Vector2] = [
		Vector2(-4.2, 18.5), Vector2(8.4, 19.0),
		Vector2(-5.5, 11.0), Vector2(8.8, 11.8),
		Vector2(-6.2, 3.8),  Vector2(6.4, -0.5),
		Vector2(-14.5, -2.5), Vector2(11.5, -6.5),
		Vector2(-13.8, -14.5), Vector2(9.2, -15.0),
		Vector2(-5.2, -21.0), Vector2(5.8, -21.5),
		Vector2(-18.0, 8.5), Vector2(16.5, 12.0),
		Vector2(-11.0, -30.0), Vector2(10.5, -31.5),
	]
	for t_idx: int in range(tree_spots.size()):
		var tp: Vector2 = tree_spots[t_idx]
		var ty: float = sample_ground_height(tp.x, tp.y)
		var th: float = rng.randf_range(15.5, 21.5)
		_spawn_emergent_canopy_tree(flora, Vector3(tp.x, ty, tp.y), th, bark_mat, rng)

	# Thick Horizontal Bough Bridges (+13.8m to +15.5m) visually showing AStar3D arboreal Gibbon/Orangutan highways!
	var bough_pairs: Array[Array] = [
		[Vector3(-6.2, 14.2, 3.8), Vector3(6.4, 14.6, -0.5)],
		[Vector3(-5.5, 14.5, 11.0), Vector3(8.8, 14.8, 11.8)],
		[Vector3(-13.8, 14.4, -14.5), Vector3(-5.2, 14.6, -21.0)],
		[Vector3(6.4, 14.6, -0.5), Vector3(9.2, 15.0, -15.0)],
	]
	for pair: Array in bough_pairs:
		var a: Vector3 = pair[0]
		var b: Vector3 = pair[1]
		var mid: Vector3 = (a + b) * 0.5
		var span: float = a.distance_to(b)
		var limb := MeshInstance3D.new()
		var lcyl := CylinderMesh.new()
		lcyl.top_radius = 0.24
		lcyl.bottom_radius = 0.30
		lcyl.height = span
		lcyl.material = bark_mat
		limb.mesh = lcyl
		flora.add_child(limb)
		limb.global_position = mid
		var dir: Vector3 = (b - a).normalized()
		var up_axis := Vector3.UP
		var rot_axis: Vector3 = up_axis.cross(dir)
		if rot_axis.length() > 0.001:
			limb.rotate(rot_axis.normalized(), acos(clampf(up_axis.dot(dir), -1.0, 1.0)))

		# Hanging dark vine curtains beneath overhead boughs (frames bright misty viaduct arch!)
		for v_i: int in range(5):
			var vt: float = 0.15 + float(v_i) * 0.18
			var vp: Vector3 = a.lerp(b, vt)
			var vlen: float = rng.randf_range(4.2, 8.2)
			var vine := MeshInstance3D.new()
			var vcyl := CylinderMesh.new()
			vcyl.top_radius = 0.035
			vcyl.bottom_radius = 0.018
			vcyl.height = vlen
			vine.mesh = vcyl
			vine.material_override = canopy_mat
			vine.position = vp - Vector3(0.0, vlen * 0.5, 0.0)
			flora.add_child(vine)

	# Dense Bamboo Thicket Stalk Walls flanking outer edges of the slice
	var bamboo_mat := StandardMaterial3D.new()
	bamboo_mat.albedo_color = Color(0.20, 0.34, 0.15)
	bamboo_mat.roughness = 0.42
	for b_i: int in range(95):
		var side_sign: float = -1.0 if (b_i % 2 == 0) else 1.0
		var bz: float = rng.randf_range(-24.0, 22.0)
		var bx: float = trail_center_x(bz) + side_sign * rng.randf_range(6.2, 15.5)
		if Vector2((bx - POOL_CENTER.x) / POOL_RADII.x, (bz - POOL_CENTER.y) / POOL_RADII.y).length() < 0.92:
			continue
		if bx > 6.8 and bx < 14.5 and bz > 1.5 and bz < 9.5:
			continue
		var by_h: float = sample_ground_height(bx, bz)
		var bh: float = rng.randf_range(5.5, 9.5)
		var stalk := MeshInstance3D.new()
		var bcyl := CylinderMesh.new()
		bcyl.top_radius = 0.045
		bcyl.bottom_radius = 0.068
		bcyl.height = bh
		bcyl.radial_segments = 6
		bcyl.material = bamboo_mat
		stalk.mesh = bcyl
		stalk.position = Vector3(bx, by_h + bh * 0.5, bz)
		stalk.rotation = Vector3(rng.randf_range(-0.07, 0.07), 0.0, rng.randf_range(-0.07, 0.07))
		flora.add_child(stalk)

	# Layer 3: Eye-Level Tall Grass & Marsh Reeds MultiMesh (2,600 4-segment curved blades, 1.45m - 1.95m!)
	var blade_mesh := _make_curved_tall_grass_blade_mesh()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = blade_mesh
	var transforms: Array[Transform3D] = []
	for g_i: int in range(3400):
		var gx: float = rng.randf_range(-19.5, 16.5)
		var gz: float = rng.randf_range(-21.0, 21.0)
		# Keep carved wet-mud footpath center clear so readable trail contrasts against dense tall-grass walls!
		if absf(gx - trail_center_x(gz)) < 1.25:
			continue
		# Keep bunker interior & Forward Camp tent pad clear
		if gx > 7.1 and gx < 14.2 and gz > 2.0 and gz < 9.0:
			continue
		if Vector2(gx - 6.2, gz - 15.5).length() < 2.6:
			continue
		# Keep deep marsh center clear (allow reeds along shallow <0.25m marsh rim!)
		var gy: float = sample_ground_height(gx, gz)
		if gy < WATER_LEVEL_Y - 0.22:
			continue
		var blade_h: float = rng.randf_range(1.42, 1.96)
		var blade_w: float = rng.randf_range(0.95, 1.45)
		var basis := Basis.IDENTITY.rotated(Vector3.UP, rng.randf() * TAU).scaled(Vector3(blade_w, blade_h, blade_w))
		transforms.append(Transform3D(basis, Vector3(gx, gy - 0.03, gz)))
		if transforms.size() >= 2600:
			break

	mm.instance_count = transforms.size()
	for idx: int in range(transforms.size()):
		mm.set_instance_transform(idx, transforms[idx])

	var grass_mmi := MultiMeshInstance3D.new()
	grass_mmi.name = "EyeLevelTallGrassMM"
	grass_mmi.multimesh = mm
	grass_mmi.material_override = grass_mat
	flora.add_child(grass_mmi)


func _spawn_emergent_canopy_tree(parent: Node3D, base_pos: Vector3, height: float, bark_mat: Material, rng: RandomNumberGenerator) -> void:
	var tree := Node3D.new()
	tree.position = base_pos
	parent.add_child(tree)

	# Tapered trunk
	var trunk := MeshInstance3D.new()
	var tcyl := CylinderMesh.new()
	tcyl.top_radius = 0.28
	tcyl.bottom_radius = 0.56
	tcyl.height = height
	tcyl.radial_segments = 9
	tcyl.material = bark_mat
	trunk.mesh = tcyl
	trunk.position = Vector3(0.0, height * 0.5, 0.0)
	tree.add_child(trunk)

	# 4 Flared Buttress Root Fins gripping the forest floor
	for f_i: int in range(4):
		var fin := MeshInstance3D.new()
		var fbox := BoxMesh.new()
		fbox.size = Vector3(0.18, 2.4, 1.45)
		fbox.material = bark_mat
		fin.mesh = fbox
		var ang: float = float(f_i) * PI * 0.5 + rng.randf_range(-0.25, 0.25)
		fin.position = Vector3(sin(ang) * 0.65, 0.95, cos(ang) * 0.65)
		fin.rotation = Vector3(-0.38, ang, 0.0)
		tree.add_child(fin)

	# Multi-lobe chunky sculpted leaf crown (6 irregular lobes leaving crisp dappled sky gaps — zero single-sphere lollipop!)
	for l_i: int in range(6):
		var lobe := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radial_segments = 8
		sp.rings = 5
		sp.radius = 0.5
		sp.height = 0.72
		lobe.mesh = sp
		lobe.material_override = canopy_mat
		var la: float = (float(l_i) / 6.0) * TAU + rng.randf_range(-0.2, 0.2)
		var lr: float = 0.0 if l_i == 0 else rng.randf_range(1.8, 3.4)
		lobe.position = Vector3(cos(la) * lr, height - 0.8 + rng.randf_range(-0.9, 1.2), sin(la) * lr)
		lobe.scale = Vector3(rng.randf_range(4.2, 6.4), rng.randf_range(2.2, 3.4), rng.randf_range(4.2, 6.4))
		tree.add_child(lobe)


func _make_curved_tall_grass_blade_mesh() -> ArrayMesh:
	# 4-segment tapered double-sided crossed ribbon tuft (3 blades per cluster for lush volume at low draw cost)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var angles: Array[float] = [0.0, 1.04, 2.09]
	var offsets: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(0.11, 0.07), Vector2(-0.09, 0.10)]
	for b: int in range(3):
		var ang: float = angles[b]
		var off: Vector2 = offsets[b]
		var dir_x := Vector3(cos(ang), 0.0, sin(ang))
		var dir_perp := Vector3(-sin(ang), 0.0, cos(ang))
		var segs: int = 4
		for s: int in range(segs):
			var t0: float = float(s) / float(segs)
			var t1: float = float(s + 1) / float(segs)
			var w0: float = lerpf(0.055, 0.006, t0)
			var w1: float = lerpf(0.055, 0.006, t1)
			var arch0: float = t0 * t0 * 0.18
			var arch1: float = t1 * t1 * 0.18
			var c0 := Vector3(off.x, t0, off.y) + dir_perp * arch0
			var c1 := Vector3(off.x, t1, off.y) + dir_perp * arch1
			var nrm: Vector3 = (dir_perp - Vector3(0.0, 0.25, 0.0)).normalized()

			var p00: Vector3 = c0 - dir_x * w0
			var p10: Vector3 = c0 + dir_x * w0
			var p01: Vector3 = c1 - dir_x * w1
			var p11: Vector3 = c1 + dir_x * w1

			# UV.y = 1.0 at root (t=0) -> 0.0 at tip (t=1) so `1.0 - UV.y` = height fraction!
			st.set_normal(nrm)
			st.set_uv(Vector2(0.0, 1.0 - t0))
			st.add_vertex(p00)
			st.set_normal(nrm)
			st.set_uv(Vector2(1.0, 1.0 - t0))
			st.add_vertex(p10)
			st.set_normal(nrm)
			st.set_uv(Vector2(0.0, 1.0 - t1))
			st.add_vertex(p01)

			st.set_normal(nrm)
			st.set_uv(Vector2(1.0, 1.0 - t0))
			st.add_vertex(p10)
			st.set_normal(nrm)
			st.set_uv(Vector2(1.0, 1.0 - t1))
			st.add_vertex(p11)
			st.set_normal(nrm)
			st.set_uv(Vector2(0.0, 1.0 - t1))
			st.add_vertex(p01)

	return st.commit()


func _build_living_air_particles_and_sunbeams() -> void:
	# Soft Fresnel-faded Volumetric God-Ray Shafts (zero hard cylinder edges!)
	var beam_mat := ShaderMaterial.new()
	beam_mat.shader = load("res://shaders/lookdev_godray_shaft.gdshader") as Shader

	var beam_specs: Array[Dictionary] = [
		{"pos": Vector3(-1.2, 6.2, -9.8), "rot": Vector3(0.32, 0.25, -0.36), "top": 1.8, "bot": 4.8, "h": 15.0},
		{"pos": Vector3(1.6, 5.8, 2.5), "rot": Vector3(0.30, 0.25, -0.34), "top": 1.4, "bot": 3.8, "h": 13.5},
	]
	for bs: Dictionary in beam_specs:
		var bmi := MeshInstance3D.new()
		var bcyl := CylinderMesh.new()
		bcyl.top_radius = float(bs["top"])
		bcyl.bottom_radius = float(bs["bot"])
		bcyl.height = float(bs["h"])
		bcyl.radial_segments = 20
		bcyl.cap_top = false
		bcyl.cap_bottom = false
		bmi.mesh = bcyl
		bmi.material_override = beam_mat
		bmi.position = bs["pos"]
		bmi.rotation = bs["rot"]
		bmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(bmi)
		_sunbeam_meshes.append(bmi)

	# 1) Drifting Pollen / Dust Motes strictly inside the Sun-Shaft Zones
	_pollen_particles = CPUParticles3D.new()
	_pollen_particles.amount = 64
	_pollen_particles.lifetime = 5.5
	_pollen_particles.preprocess = 3.0
	_pollen_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_pollen_particles.emission_box_extents = Vector3(6.5, 4.0, 9.5)
	_pollen_particles.position = Vector3(0.5, 3.2, -1.5)
	_pollen_particles.gravity = Vector3(0.04, -0.03, 0.02)
	_pollen_particles.initial_velocity_min = 0.08
	_pollen_particles.initial_velocity_max = 0.24
	var mote_mesh := QuadMesh.new()
	mote_mesh.size = Vector2(0.035, 0.035)
	var mote_mat := StandardMaterial3D.new()
	mote_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mote_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mote_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mote_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mote_mat.albedo_color = Color(0.98, 0.86, 0.56, 0.65)
	mote_mesh.material = mote_mat
	_pollen_particles.mesh = mote_mesh
	add_child(_pollen_particles)

	# 2) Post-Rain Marsh Steam / Ground Humidity Wisps (soft radial circle shader — zero square corners!)
	_steam_particles = CPUParticles3D.new()
	_steam_particles.amount = 20
	_steam_particles.lifetime = 5.5
	_steam_particles.preprocess = 2.5
	_steam_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_steam_particles.emission_box_extents = Vector3(8.5, 0.2, 5.5)
	_steam_particles.position = Vector3(POOL_CENTER.x, WATER_LEVEL_Y + 0.35, POOL_CENTER.y)
	_steam_particles.gravity = Vector3(0.08, 0.12, 0.04)
	var steam_quad := QuadMesh.new()
	steam_quad.size = Vector2(2.6, 1.4)
	var st_mat := ShaderMaterial.new()
	st_mat.shader = load("res://shaders/lookdev_soft_wisp.gdshader") as Shader
	steam_quad.material = st_mat
	_steam_particles.mesh = steam_quad
	add_child(_steam_particles)

	# 3) Soft Angled Tropical Rain Streaks (velocity-aligned slant — zero rigid vertical white sticks!)
	_rain_particles = CPUParticles3D.new()
	_rain_particles.amount = 460
	_rain_particles.lifetime = 0.80
	_rain_particles.preprocess = 1.0
	_rain_particles.emitting = false
	_rain_particles.particle_flag_align_y = true
	_rain_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_rain_particles.emission_box_extents = Vector3(18.0, 1.5, 18.0)
	_rain_particles.position = Vector3(0.0, 13.0, 0.0)
	_rain_particles.direction = Vector3(0.32, -1.0, 0.14).normalized()
	_rain_particles.spread = 2.0
	_rain_particles.gravity = Vector3(4.2, -22.0, 1.6)
	_rain_particles.initial_velocity_min = 17.0
	_rain_particles.initial_velocity_max = 22.0
	var rain_ribbon := BoxMesh.new()
	rain_ribbon.size = Vector3(0.007, 0.58, 0.007)
	var r_mat := StandardMaterial3D.new()
	r_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	r_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	r_mat.albedo_color = Color(0.70, 0.80, 0.86, 0.15)
	rain_ribbon.material = r_mat
	_rain_particles.mesh = rain_ribbon
	add_child(_rain_particles)

	# 4) Overhead Gibbon Branch-Landing Falling Leaf Shower
	_falling_leaves_particles = CPUParticles3D.new()
	_falling_leaves_particles.amount = 22
	_falling_leaves_particles.lifetime = 3.2
	_falling_leaves_particles.one_shot = true
	_falling_leaves_particles.explosiveness = 0.82
	_falling_leaves_particles.emitting = false
	_falling_leaves_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_falling_leaves_particles.emission_sphere_radius = 1.6
	_falling_leaves_particles.gravity = Vector3(0.45, -1.85, 0.25)
	_falling_leaves_particles.initial_velocity_min = 0.4
	_falling_leaves_particles.initial_velocity_max = 1.4
	var leaf_quad := QuadMesh.new()
	leaf_quad.size = Vector2(0.16, 0.09)
	var lf_mat := StandardMaterial3D.new()
	lf_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	lf_mat.albedo_color = Color(0.36, 0.56, 0.20)
	lf_mat.roughness = 0.55
	leaf_quad.material = lf_mat
	_falling_leaves_particles.mesh = leaf_quad
	add_child(_falling_leaves_particles)

	# 5) Ballistic Brush Leaf-Shred Burst on [LMB] Fire
	_leaf_shred_particles = CPUParticles3D.new()
	_leaf_shred_particles.amount = 24
	_leaf_shred_particles.lifetime = 1.1
	_leaf_shred_particles.one_shot = true
	_leaf_shred_particles.explosiveness = 0.95
	_leaf_shred_particles.emitting = false
	_leaf_shred_particles.direction = Vector3.UP
	_leaf_shred_particles.spread = 115.0
	_leaf_shred_particles.initial_velocity_min = 2.0
	_leaf_shred_particles.initial_velocity_max = 5.2
	_leaf_shred_particles.gravity = Vector3(0.3, -5.5, 0.2)
	_leaf_shred_particles.mesh = leaf_quad
	add_child(_leaf_shred_particles)


func _build_simulation_primates() -> void:
	var profiles: Dictionary = SpeciesRegistry.load_all_profiles()

	# 1) Stalking Common Chimpanzee weaving through 1.75m tall grass (parts physical wake ahead of body!)
	var chimp_res := _spawn_styled_primate(profiles["common_chimpanzee"] as SpeciesProfile, "common_chimpanzee", false, false, 1.0)
	_stalker_ape = chimp_res["root"] as Node3D
	_stalker_rig = chimp_res["rig"] as ProceduralPrimateRig
	_stalker_eye_mats = chimp_res["eyes"] as Array[ShaderMaterial]
	var sx: float = 0.6
	var sz: float = 3.2
	_stalker_ape.position = Vector3(sx, sample_ground_height(sx, sz), sz)

	# 2) Wading Marsh Bonobo generating concentric ripples in murky pool
	var bonobo_res := _spawn_styled_primate(profiles["bonobo"] as SpeciesProfile, "bonobo", false, false, 1.0)
	_wader_ape = bonobo_res["root"] as Node3D
	_wader_rig = bonobo_res["rig"] as ProceduralPrimateRig
	_wader_ape.position = Vector3(-4.2, WATER_LEVEL_Y - 0.36, -7.8)
	_wader_ape.rotation.y = 0.55

	# 3) Overhead +14.5m Bough Highway White-Cheeked Gibbon (triggers branch shudder + leaf shower!)
	var gibbon_res := _spawn_styled_primate(profiles["white_cheeked_gibbon"] as SpeciesProfile, "white_cheeked_gibbon", true, false, 1.0)
	_canopy_gibbon = gibbon_res["root"] as Node3D
	_canopy_gibbon_rig = gibbon_res["rig"] as ProceduralPrimateRig
	_canopy_gibbon.position = Vector3(-1.2, 14.35, 1.8)
	_canopy_gibbon.rotation.y = 0.25

	# 4) Distant 60m Northern Ridge Orangutan Silhouette (proves 60m mist/rim readability)
	var ridge_res := _spawn_styled_primate(profiles["bornean_orangutan"] as SpeciesProfile, "bornean_orangutan", true, false, 1.0)
	_ridge_ape = ridge_res["root"] as Node3D
	_ridge_ape.position = Vector3(-3.5, sample_ground_height(-3.5, -45.0), -45.0)

	# 5) Act III Thermal Comparison Pair on Clear Trail/Arch Clearing (unobstructed side-by-side read!):
	#    Right: Mud-coated Tapanuli Orangutan (`thermal_mask = 0.05` -> blends cold slate in Thermal!)
	#    Left: Huddled Sanctuary Mother & Infant (`thermal_mask = 1.0` -> warm core-to-limb ember!)
	var tap_res := _spawn_styled_primate(profiles["tapanuli_orangutan"] as SpeciesProfile, "tapanuli_orangutan", false, false, 0.05)
	_tapanuli_mud_ape = tap_res["root"] as Node3D
	var tap_x: float = trail_center_x(-7.4) + 1.05
	_tapanuli_mud_ape.position = Vector3(tap_x, sample_ground_height(tap_x, -7.4), -7.4)
	_tapanuli_mud_ape.rotation.y = -0.25

	var mom_x: float = trail_center_x(-7.6) - 0.75
	var mom_res := _spawn_styled_primate(profiles["common_chimpanzee"] as SpeciesProfile, "common_chimpanzee", false, true, 1.0)
	_sanctuary_mother_ape = mom_res["root"] as Node3D
	_sanctuary_mother_ape.position = Vector3(mom_x, sample_ground_height(mom_x, -7.6) - 0.12, -7.6)
	_sanctuary_mother_ape.rotation = Vector3(0.24, 0.20, 0.0)

	var inf_res := _spawn_styled_primate(profiles["bonobo"] as SpeciesProfile, "bonobo", false, false, 1.0)
	_sanctuary_infant_ape = inf_res["root"] as Node3D
	_sanctuary_infant_ape.scale = Vector3.ONE * 0.46
	_sanctuary_infant_ape.position = Vector3(mom_x + 0.12, sample_ground_height(mom_x, -7.6) + 0.10, -7.30)
	_sanctuary_infant_ape.rotation = Vector3(-0.20, -2.7, 0.0)


func _spawn_styled_primate(profile: SpeciesProfile, species_id: String, is_alpha: bool, is_wounded: bool, t_mask: float) -> Dictionary:
	var root := Node3D.new()
	add_child(root)
	var rig := ProceduralPrimateRig.new()
	root.add_child(rig)
	rig.build_for_species(profile, species_id, is_alpha, false, is_wounded)

	var coat_shader := load("res://shaders/lookdev_primate_coat.gdshader") as Shader
	var base_col: Color = profile.greybox_color if t_mask > 0.5 else Color(0.17, 0.16, 0.13)
	var coat_mat := ShaderMaterial.new()
	coat_mat.shader = coat_shader
	coat_mat.set_shader_parameter("base_coat_color", base_col)
	coat_mat.set_shader_parameter("thermal_mask", t_mask)
	_primate_coat_mats.append(coat_mat)

	var eye_list: Array[ShaderMaterial] = []
	_apply_primate_shaders_recursive(rig, coat_mat, coat_shader, t_mask, eye_list)
	return {"root": root, "rig": rig, "eyes": eye_list}


func _apply_primate_shaders_recursive(node: Node, coat_mat: ShaderMaterial, coat_shader: Shader, t_mask: float, eye_list: Array[ShaderMaterial]) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null and mi.mesh.surface_get_material(0) is StandardMaterial3D:
			var sm := mi.mesh.surface_get_material(0) as StandardMaterial3D
			if sm.emission_enabled:
				var eye_mat := ShaderMaterial.new()
				eye_mat.shader = coat_shader
				eye_mat.set_shader_parameter("is_eye_surface", true)
				eye_mat.set_shader_parameter("thermal_mask", t_mask)
				mi.material_override = eye_mat
				_primate_eye_mats.append(eye_mat)
				eye_list.append(eye_mat)
			elif sm.albedo_color.r > 0.85 and sm.albedo_color.g > 0.82:
				# Gauze bandage also needs coat/thermal response so Thermal mode doesn't leave an unshaded cylinder
				var gauze_coat := coat_mat.duplicate() as ShaderMaterial
				gauze_coat.set_shader_parameter("base_coat_color", Color(0.86, 0.83, 0.76))
				mi.material_override = gauze_coat
				_primate_coat_mats.append(gauze_coat)
			else:
				mi.material_override = coat_mat
	for ch: Node in node.get_children():
		_apply_primate_shaders_recursive(ch, coat_mat, coat_shader, t_mask, eye_list)


func _build_player_camera_and_world_coupled_viewmodel() -> void:
	player_rig = Node3D.new()
	player_rig.name = "LookDevPlayer"
	var start_z: float = 15.8
	var start_x: float = trail_center_x(start_z)
	player_rig.position = Vector3(start_x, sample_ground_height(start_x, start_z), start_z)
	add_child(player_rig)

	player_cam = Camera3D.new()
	player_cam.fov = 72.0
	player_cam.near = 0.06
	player_cam.far = 260.0
	player_cam.position = Vector3(0.0, 1.68, 0.0)
	player_cam.current = true
	player_rig.add_child(player_cam)

	# Authentic Forward+ Volumetric Humid Flashlight Cone (no fake hard cylinder mesh!)
	flashlight_spot = SpotLight3D.new()
	flashlight_spot.light_color = Color(0.96, 0.94, 0.86)
	flashlight_spot.light_energy = 4.6
	flashlight_spot.light_volumetric_fog_energy = 3.8
	flashlight_spot.spot_range = 32.0
	flashlight_spot.spot_angle = 24.0
	flashlight_spot.spot_attenuation = 1.25
	flashlight_spot.shadow_enabled = true
	flashlight_spot.position = Vector3(0.14, -0.10, -0.25)
	flashlight_spot.visible = false
	player_cam.add_child(flashlight_spot)

	# World-Coupled First-Person Rifle & Tactical Carbon Gloves (receives canopy dapple & rain wetness!)
	viewmodel_root = Node3D.new()
	viewmodel_root.position = Vector3(0.23, -0.21, -0.43)
	player_cam.add_child(viewmodel_root)

	_add_vm_box(viewmodel_root, Vector3(0.052, 0.068, 0.36), viewmodel_metal_mat, Vector3(0.0, 0.0, -0.04))
	_add_vm_box(viewmodel_root, Vector3(0.044, 0.072, 0.26), viewmodel_stock_mat, Vector3(0.0, -0.025, 0.22))
	_add_vm_box(viewmodel_root, Vector3(0.044, 0.042, 0.24), viewmodel_stock_mat, Vector3(0.0, 0.005, -0.27))
	_add_vm_cyl(viewmodel_root, 0.014, 0.50, viewmodel_metal_mat, Vector3(0.0, 0.024, -0.43))
	_add_vm_cyl(viewmodel_root, 0.021, 0.20, viewmodel_metal_mat, Vector3(0.0, 0.070, -0.05))
	# Carbon-weave gloved support forearm & hand (`Crysis 3` 50:27 micro-specular fidelity anchor)
	_add_vm_box(viewmodel_root, Vector3(0.072, 0.065, 0.26), viewmodel_glove_mat, Vector3(-0.045, -0.055, -0.18), Vector3(0.18, 0.22, -0.15))
	_add_vm_box(viewmodel_root, Vector3(0.068, 0.062, 0.11), viewmodel_glove_mat, Vector3(-0.005, -0.026, -0.28))


func _add_vm_box(parent: Node3D, sz: Vector3, mat: Material, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)


func _add_vm_cyl(parent: Node3D, rad: float, len_z: float, mat: Material, pos: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = rad
	cyl.bottom_radius = rad
	cyl.height = len_z
	mi.mesh = cyl
	mi.material_override = mat
	mi.rotation_degrees.x = 90.0
	mi.position = pos
	parent.add_child(mi)


func _build_minimal_visor_hud() -> void:
	var hud := CanvasLayer.new()
	hud.name = "MinimalCrysisVisorHUD"
	add_child(hud)

	var vp := Vector2(1280.0, 720.0)
	var m: float = 26.0
	var arm: float = 26.0
	var th: float = 2.0
	var corner_rects: Array[Array] = [
		[Vector2(m, m), Vector2(arm, th)],
		[Vector2(m, m), Vector2(th, arm)],
		[Vector2(vp.x - m - arm, m), Vector2(arm, th)],
		[Vector2(vp.x - m - th, m), Vector2(th, arm)],
		[Vector2(m, vp.y - m - th), Vector2(arm, th)],
		[Vector2(m, vp.y - m - arm), Vector2(th, arm)],
		[Vector2(vp.x - m - arm, vp.y - m - th), Vector2(arm, th)],
		[Vector2(vp.x - m - th, vp.y - m - arm), Vector2(th, arm)],
	]
	for spec: Array in corner_rects:
		var cr := ColorRect.new()
		cr.position = spec[0]
		cr.size = spec[1]
		cr.color = Color(0.29, 0.86, 0.78, 0.78)
		hud.add_child(cr)
		_visor_brackets.append(cr)

	_preset_label = Label.new()
	_preset_label.position = Vector2(44.0, 32.0)
	_preset_label.add_theme_font_size_override("font_size", 15)
	_preset_label.add_theme_color_override("font_color", Color(0.86, 0.94, 0.92, 0.92))
	_preset_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.75))
	hud.add_child(_preset_label)

	_telemetry_label = Label.new()
	_telemetry_label.position = Vector2(44.0, 662.0)
	_telemetry_label.add_theme_font_size_override("font_size", 14)
	_telemetry_label.add_theme_color_override("font_color", Color(0.76, 0.88, 0.86, 0.88))
	_telemetry_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.75))
	_telemetry_label.text = "[1] Day  [2] Rain  [3] Golden Dusk  [4] Night+Flashlight  [5] Act III Thermal  |  [WASD] Move  [C] Tall-Grass Crouch  [L] Lamp  [B] Rangefinder  [LMB] Brush Shot"
	hud.add_child(_telemetry_label)

	_rangefinder_label = Label.new()
	_rangefinder_label.position = Vector2(608.0, 382.0)
	_rangefinder_label.add_theme_font_size_override("font_size", 15)
	_rangefinder_label.add_theme_color_override("font_color", Color(0.29, 0.86, 0.78, 0.92))
	_rangefinder_label.visible = false
	hud.add_child(_rangefinder_label)


func apply_preset(mode: int) -> void:
	_current_preset = mode
	_thermal_active = (mode == PresetMode.ACT3_THERMAL)
	var env := world_env.environment

	var sun_rot := Vector3(-46.0, 26.0, 0.0)
	var sun_col := Color(1.0, 0.95, 0.84)
	var sun_e: float = 1.65
	var amb_col := Color(0.20, 0.28, 0.24)
	var amb_e: float = 0.62
	var fog_col := Color(0.36, 0.48, 0.44)
	var fog_d: float = 0.0085
	var vfog_d: float = 0.014
	var dapple_s: float = 0.44
	var rim_col := Color(0.91, 0.66, 0.34)
	var rim_str: float = 0.25
	var visor_col := Color(0.29, 0.86, 0.78, 0.78) # Cyan (#4ADBC8)
	var mode_title := "LOOK-DEV 50m [1/5] — SUNLIT DAY (Crysis 3 4-Layer Canopy + Tall-Grass Wakes)"

	_weather_wetness = 0.26
	_rain_particles.emitting = false
	_rain_particles.visible = (mode == PresetMode.HEAVY_RAIN)
	_pollen_particles.emitting = (mode == PresetMode.SUNLIT_DAY or mode == PresetMode.GOLDEN_DUSK)
	_pollen_particles.visible = _pollen_particles.emitting
	_steam_particles.emitting = (mode != PresetMode.ACT3_THERMAL)
	_steam_particles.visible = (mode != PresetMode.ACT3_THERMAL)
	flashlight_spot.visible = (mode == PresetMode.BLACKOUT_NIGHT)

	match mode:
		PresetMode.SUNLIT_DAY:
			sky_mat.sky_top_color = Color(0.14, 0.36, 0.58)
			sky_mat.sky_horizon_color = Color(0.52, 0.66, 0.60)
			sky_mat.ground_horizon_color = Color(0.20, 0.28, 0.22)
			sky_mat.energy_multiplier = 1.05
			for bm: MeshInstance3D in _sunbeam_meshes:
				bm.visible = true

		PresetMode.HEAVY_RAIN:
			mode_title = "LOOK-DEV 50m [2/5] — TROPICAL DOWNPOUR (Wet PBR Puddles, Gun Sheen & Water Ripples)"
			_weather_wetness = 0.96
			_rain_particles.emitting = true
			_pollen_particles.emitting = false
			sun_rot = Vector3(-55.0, 24.0, 0.0)
			sun_col = Color(0.66, 0.74, 0.80)
			sun_e = 0.68
			amb_col = Color(0.16, 0.22, 0.24)
			amb_e = 0.52
			fog_col = Color(0.22, 0.28, 0.30)
			fog_d = 0.017
			vfog_d = 0.024
			dapple_s = 0.12
			rim_col = Color(0.42, 0.64, 0.74)
			rim_str = 0.28
			visor_col = Color(0.90, 0.60, 0.17, 0.82) # Amber (#E59A2B)
			sky_mat.sky_top_color = Color(0.12, 0.16, 0.20)
			sky_mat.sky_horizon_color = Color(0.24, 0.29, 0.32)
			sky_mat.ground_horizon_color = Color(0.12, 0.16, 0.16)
			sky_mat.energy_multiplier = 0.62
			for bm: MeshInstance3D in _sunbeam_meshes:
				bm.visible = false

		PresetMode.GOLDEN_DUSK:
			mode_title = "LOOK-DEV 50m [3/5] — GOLDEN DUSK (+15m Canopy Highways, Branch Shudder & KPDH Warm Rim)"
			_weather_wetness = 0.42
			sun_rot = Vector3(-16.0, 14.0, 0.0)
			sun_col = Color(1.0, 0.58, 0.26)
			sun_e = 1.42
			amb_col = Color(0.22, 0.18, 0.24)
			amb_e = 0.48
			fog_col = Color(0.62, 0.40, 0.25)
			fog_d = 0.012
			vfog_d = 0.020
			dapple_s = 0.38
			rim_col = Color(0.96, 0.62, 0.28)
			rim_str = 0.32
			visor_col = Color(0.90, 0.60, 0.17, 0.82)
			sky_mat.sky_top_color = Color(0.18, 0.14, 0.28)
			sky_mat.sky_horizon_color = Color(0.82, 0.44, 0.22)
			sky_mat.ground_horizon_color = Color(0.22, 0.16, 0.14)
			sky_mat.energy_multiplier = 0.88
			for bm: MeshInstance3D in _sunbeam_meshes:
				bm.visible = true

		PresetMode.BLACKOUT_NIGHT:
			mode_title = "LOOK-DEV 50m [4/5] — BLACKOUT NIGHT (#101417 Floor, Volumetric Lamp, Tapetum Glint & Camp Lightboat)"
			_weather_wetness = 0.55
			flashlight_spot.visible = true
			sun_rot = Vector3(-38.0, -28.0, 0.0)
			sun_col = Color(0.38, 0.52, 0.76)
			sun_e = 0.16
			amb_col = Color(0.08, 0.11, 0.15)
			amb_e = 0.26
			fog_col = Color(0.04, 0.06, 0.09)
			fog_d = 0.014
			vfog_d = 0.022
			dapple_s = 0.08
			rim_col = Color(0.36, 0.54, 0.68)
			rim_str = 0.20
			visor_col = Color(0.29, 0.86, 0.78, 0.78)
			sky_mat.sky_top_color = Color(0.015, 0.025, 0.05)
			sky_mat.sky_horizon_color = Color(0.04, 0.065, 0.10)
			sky_mat.ground_horizon_color = Color(0.02, 0.03, 0.04)
			sky_mat.energy_multiplier = 0.28
			for bm: MeshInstance3D in _sunbeam_meshes:
				bm.visible = false

		PresetMode.ACT3_THERMAL:
			mode_title = "LOOK-DEV 50m [5/5] — ACT III THERMAL OPTICS (Tapanuli Cold-Mud Camo vs Sanctuary Mother/Infant Ember)"
			_pollen_particles.emitting = false
			_steam_particles.emitting = false
			sun_e = 0.35
			sun_col = Color(0.35, 0.50, 0.85)
			amb_col = Color(0.06, 0.10, 0.22)
			amb_e = 0.55
			fog_col = Color(0.035, 0.065, 0.16)
			fog_d = 0.012
			vfog_d = 0.010
			dapple_s = 0.0
			visor_col = Color(0.78, 0.20, 0.17, 0.90) # Crimson (#C8332B — POPULATION ERADICATION %)
			sky_mat.sky_top_color = Color(0.02, 0.04, 0.10)
			sky_mat.sky_horizon_color = Color(0.05, 0.09, 0.20)
			sky_mat.ground_horizon_color = Color(0.03, 0.05, 0.12)
			sky_mat.energy_multiplier = 0.45
			for bm: MeshInstance3D in _sunbeam_meshes:
				bm.visible = false

	sun_light.rotation_degrees = sun_rot
	sun_light.light_color = sun_col
	sun_light.light_energy = sun_e
	env.ambient_light_color = amb_col
	env.ambient_light_energy = amb_e
	env.fog_light_color = fog_col
	env.fog_density = fog_d
	if env.volumetric_fog_enabled:
		env.volumetric_fog_density = vfog_d
		env.volumetric_fog_albedo = fog_col.lightened(0.25)

	var sun_forward: Vector3 = -sun_light.global_transform.basis.z
	var t_flag: float = 1.0 if _thermal_active else 0.0
	for mat: ShaderMaterial in [terrain_mat, grass_mat, ruin_mat, water_mat, canopy_mat]:
		mat.set_shader_parameter("weather_wetness", _weather_wetness)
		mat.set_shader_parameter("thermal_mode", t_flag)
	terrain_mat.set_shader_parameter("sun_dir_world", sun_forward)
	terrain_mat.set_shader_parameter("dapple_strength", dapple_s)
	grass_mat.set_shader_parameter("sun_dir_world", sun_forward)
	grass_mat.set_shader_parameter("dapple_strength", dapple_s * 0.85)
	grass_mat.set_shader_parameter("wind_strength", 0.58 if mode == PresetMode.HEAVY_RAIN else 0.34)
	ruin_mat.set_shader_parameter("dapple_strength", dapple_s * 0.8)
	canopy_mat.set_shader_parameter("sun_dir_world", sun_forward)

	for vm: ShaderMaterial in [viewmodel_metal_mat, viewmodel_stock_mat, viewmodel_glove_mat]:
		vm.set_shader_parameter("weather_wetness", _weather_wetness)
		vm.set_shader_parameter("dapple_strength", dapple_s)

	for pm: ShaderMaterial in _primate_coat_mats:
		pm.set_shader_parameter("weather_wetness", _weather_wetness)
		pm.set_shader_parameter("rim_tint_color", rim_col)
		pm.set_shader_parameter("rim_strength", rim_str)
		pm.set_shader_parameter("thermal_mode", t_flag)
	for em: ShaderMaterial in _primate_eye_mats:
		em.set_shader_parameter("thermal_mode", t_flag)

	for cr: ColorRect in _visor_brackets:
		cr.color = visor_col
	_preset_label.text = mode_title


func _unhandled_input(event: InputEvent) -> void:
	if _capture_active:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var mm := event as InputEventMouseMotion
		_yaw -= mm.relative.x * 0.0024
		_pitch = clampf(_pitch - mm.relative.y * 0.0024, -1.35, 1.35)
	elif event is InputEventKey and event.pressed and not event.echo:
		var ek := event as InputEventKey
		match ek.keycode:
			KEY_ESCAPE:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED
			KEY_1:
				apply_preset(PresetMode.SUNLIT_DAY)
			KEY_2:
				apply_preset(PresetMode.HEAVY_RAIN)
			KEY_3:
				apply_preset(PresetMode.GOLDEN_DUSK)
			KEY_4:
				apply_preset(PresetMode.BLACKOUT_NIGHT)
			KEY_5, KEY_T:
				apply_preset(PresetMode.SUNLIT_DAY if _thermal_active else PresetMode.ACT3_THERMAL)
			KEY_C:
				_crouched = not _crouched
			KEY_L:
				flashlight_spot.visible = not flashlight_spot.visible
			KEY_B:
				_binoculars_active = not _binoculars_active
				player_cam.fov = 28.0 if _binoculars_active else 72.0
				viewmodel_root.visible = not _binoculars_active
				_rangefinder_label.visible = _binoculars_active
	elif event is InputEventMouseButton and event.pressed:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			else:
				_fire_ballistic_brush_test()


func _fire_ballistic_brush_test() -> void:
	var origin: Vector3 = player_cam.global_position
	var fwd: Vector3 = -player_cam.global_transform.basis.z
	var hit_pt: Vector3 = origin + fwd * 11.0
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(origin, origin + fwd * 75.0)
	var hit: Dictionary = space.intersect_ray(q)
	if not hit.is_empty():
		hit_pt = hit["position"]
	_blast_wake = Vector4(hit_pt.x, hit_pt.y, hit_pt.z, 2.85)
	_blast_timer = 0.55
	_leaf_shred_particles.global_position = hit_pt + Vector3(0.0, 0.85, 0.0)
	_leaf_shred_particles.restart()
	_leaf_shred_particles.emitting = true


func _process(delta: float) -> void:
	_sim_time += delta

	if not _capture_active:
		_update_interactive_player(delta)

	_update_simulation_actors_and_wakes(delta)

	if _capture_active:
		_tick_capture_pipeline()


func _update_interactive_player(delta: float) -> void:
	player_rig.rotation.y = _yaw
	player_cam.rotation.x = _pitch

	var inp := Vector2.ZERO
	if Input.is_key_pressed(KEY_W):
		inp.y -= 1.0
	if Input.is_key_pressed(KEY_S):
		inp.y += 1.0
	if Input.is_key_pressed(KEY_A):
		inp.x -= 1.0
	if Input.is_key_pressed(KEY_D):
		inp.x += 1.0
	if inp.length_squared() > 0.01:
		inp = inp.normalized()
		var speed: float = 2.6 if _crouched else (6.4 if Input.is_key_pressed(KEY_SHIFT) else 4.4)
		var move_dir: Vector3 = (player_rig.global_transform.basis * Vector3(inp.x, 0.0, inp.y)).normalized()
		var next_p: Vector3 = player_rig.position + move_dir * speed * delta
		next_p.x = clampf(next_p.x, -25.0, 25.0)
		next_p.z = clampf(next_p.z, -26.0, 24.0)
		next_p.y = sample_ground_height(next_p.x, next_p.z)
		player_rig.position = next_p

	var target_cam_y: float = 0.94 if _crouched else 1.68
	player_cam.position.y = lerpf(player_cam.position.y, target_cam_y, clampf(delta * 10.0, 0.0, 1.0))
	_rain_particles.global_position = player_rig.global_position + Vector3(0.0, 13.0, 0.0)

	if _binoculars_active:
		var space := get_world_3d().direct_space_state
		var q := PhysicsRayQueryParameters3D.create(player_cam.global_position, player_cam.global_position - player_cam.global_transform.basis.z * 160.0)
		var hit: Dictionary = space.intersect_ray(q)
		var dist_m: float = player_cam.global_position.distance_to(hit["position"]) if not hit.is_empty() else 160.0
		_rangefinder_label.text = "[ RANGE: %.1f m ]" % dist_m


func _update_simulation_actors_and_wakes(delta: float) -> void:
	# 1) Stalking Chimp weaves through the 1.75m tall-grass pocket alongside the trail (z in [0.5 .. 9.5])
	if _stalker_ape != null and _stalker_rig != null:
		var sz: float = 5.2 + sin(_sim_time * 0.55) * 4.2
		var sx: float = trail_center_x(sz) - 2.65 + cos(_sim_time * 0.82) * 0.85
		var prev_pos: Vector3 = _stalker_ape.position
		var next_pos := Vector3(sx, sample_ground_height(sx, sz), sz)
		_stalker_ape.position = next_pos
		var vel: Vector3 = next_pos - prev_pos
		if Vector2(vel.x, vel.z).length_squared() > 0.00001:
			_stalker_ape.rotation.y = atan2(-vel.x, -vel.z)
		_stalker_rig.animate_procedural("move_ground", delta)

	# 2) Wading Marsh Bonobo circles gently through murky pool
	if _wader_ape != null and _wader_rig != null:
		var wx: float = -4.5 + cos(_sim_time * 0.42) * 2.4
		var wz: float = -8.2 + sin(_sim_time * 0.42) * 1.6
		var prev_w: Vector3 = _wader_ape.position
		_wader_ape.position = Vector3(wx, WATER_LEVEL_Y - 0.36, wz)
		var wv: Vector3 = _wader_ape.position - prev_w
		if Vector2(wv.x, wv.z).length_squared() > 0.00001:
			_wader_ape.rotation.y = atan2(-wv.x, -wv.z)
		_wader_rig.animate_procedural("move_ground", delta)

	# 3) Overhead +14.5m Bough Highway Gibbon hops & triggers crown shudder + falling leaf shower!
	_gibbon_hop_timer += delta
	if _gibbon_hop_timer >= 3.4:
		_gibbon_hop_timer = 0.0
		_gibbon_at_east_perch = not _gibbon_at_east_perch
		_trigger_overhead_branch_landing()
	if _canopy_gibbon != null and _canopy_gibbon_rig != null:
		var target_g: Vector3 = Vector3(2.4, 14.48, 0.8) if _gibbon_at_east_perch else Vector3(-2.6, 14.32, 2.3)
		_canopy_gibbon.position = _canopy_gibbon.position.lerp(target_g, clampf(delta * 3.8, 0.0, 1.0))
		_canopy_gibbon_rig.animate_procedural("climb_canopy", delta)

	_shudder_amp = maxf(0.0, _shudder_amp - delta * 1.45)
	canopy_mat.set_shader_parameter("shudder_origin", _shudder_pos)
	canopy_mat.set_shader_parameter("shudder_amp", _shudder_amp)

	# 4) Flickering Forward Camp generator work-lamp
	if _camp_work_lamp != null:
		_camp_work_lamp.light_energy = 2.35 + sin(_sim_time * 17.0) * 0.14 + cos(_sim_time * 29.0) * 0.08

	# 5) Light-gated Tapetum Eye-Glint (fires ONLY when active flashlight illuminates the stalking Chimp!)
	var cone_illum: float = 0.0
	if flashlight_spot != null and flashlight_spot.visible and _stalker_ape != null:
		var eye_pos: Vector3 = _stalker_ape.global_position + Vector3(0.0, 0.95, 0.0)
		var to_ape: Vector3 = eye_pos - flashlight_spot.global_position
		var dist: float = to_ape.length()
		if dist < flashlight_spot.spot_range and dist > 0.2:
			var beam_fwd: Vector3 = -flashlight_spot.global_transform.basis.z
			var align: float = beam_fwd.dot(to_ape / dist)
			var cos_lim: float = cos(deg_to_rad(flashlight_spot.spot_angle))
			if align > cos_lim:
				cone_illum = clampf((align - cos_lim) / maxf(1.0 - cos_lim, 0.01), 0.0, 1.0) * (1.0 - dist / flashlight_spot.spot_range)
	for em: ShaderMaterial in _stalker_eye_mats:
		em.set_shader_parameter("active_cone_illumination", cone_illum)

	# 6) Broadcast `entity_wakes[8]` to Tall Grass & Murky Water shaders
	if _blast_timer > 0.0:
		_blast_timer -= delta
	else:
		_blast_wake.w = 0.0

	var wakes := PackedVector4Array()
	wakes.resize(8)
	for i: int in range(8):
		wakes[i] = Vector4.ZERO
	if player_rig != null:
		wakes[0] = Vector4(player_rig.global_position.x, player_rig.global_position.y, player_rig.global_position.z, 1.55)
	if _stalker_ape != null:
		wakes[1] = Vector4(_stalker_ape.global_position.x, _stalker_ape.global_position.y, _stalker_ape.global_position.z, 1.95)
	if _wader_ape != null:
		wakes[2] = Vector4(_wader_ape.global_position.x, _wader_ape.global_position.y, _wader_ape.global_position.z, 1.80)
	wakes[3] = _blast_wake

	grass_mat.set_shader_parameter("entity_wakes", wakes)
	water_mat.set_shader_parameter("entity_wakes", wakes)


func _trigger_overhead_branch_landing() -> void:
	if _canopy_gibbon == null:
		return
	_shudder_pos = _canopy_gibbon.global_position + Vector3(0.0, 1.2, 0.0)
	_shudder_amp = 1.0
	_falling_leaves_particles.global_position = _shudder_pos
	_falling_leaves_particles.restart()
	_falling_leaves_particles.emitting = true


# --- Deterministic 6-Shot Verification Pipeline (`--lookdev-capture=<dir>`) ---

func _stage_capture_shot(idx: int) -> void:
	_capture_step = idx
	_capture_wait_frames = 14
	viewmodel_root.visible = true
	player_cam.fov = 72.0

	match idx:
		0:
			# Shot 1: Sunlit Day — Carved Wet-Mud Trail -> Murky Marsh Pool, Duckweed Edge & 3-Band Brutalist Viaduct Arch
			apply_preset(PresetMode.SUNLIT_DAY)
			_place_camera(Vector3(trail_center_x(5.8), sample_ground_height(trail_center_x(5.8), 5.8) + 1.68, 5.8), Vector3(-2.6, 1.9, -10.4))
		1:
			# Shot 2: Eye-Level Crouched Submersion INSIDE 1.75m Tall Grass watching Stalking Chimp's Wake Parting
			apply_preset(PresetMode.SUNLIT_DAY)
			_stalker_ape.position = Vector3(-0.2, sample_ground_height(-0.2, 4.6), 4.6)
			_stalker_ape.rotation.y = 0.15
			var gx: float = 0.35
			var gz: float = 10.2
			_place_camera(Vector3(gx, sample_ground_height(gx, gz) + 0.92, gz), Vector3(-0.2, sample_ground_height(-0.2, 4.6) + 0.95, 4.6))
		2:
			# Shot 3: Heavy Tropical Downpour — Wet PBR Mud Puddles, Gleaming Wet Gunmetal, 3-Band Pier & Angled Rain
			apply_preset(PresetMode.HEAVY_RAIN)
			_rain_particles.global_position = Vector3(0.5, 13.0, 2.5)
			_place_camera(Vector3(trail_center_x(4.8), sample_ground_height(trail_center_x(4.8), 4.8) + 1.62, 4.8), Vector3(-3.6, 1.5, -10.2))
		3:
			# Shot 4: Golden Dusk + Looking Upward at +15m Canopy Bough Highway, Gibbon Crown Shudder & Falling Leaves
			apply_preset(PresetMode.GOLDEN_DUSK)
			_canopy_gibbon.position = Vector3(0.4, 14.4, 1.1)
			_trigger_overhead_branch_landing()
			_place_camera(Vector3(trail_center_x(10.8), sample_ground_height(trail_center_x(10.8), 10.8) + 1.68, 10.8), Vector3(-0.6, 8.8, -5.5))
		4:
			# Shot 5: Blackout Night (#101417 Floor) — Volumetric Flashlight Tapetum Eye-Glint + Camp Lightboat Glow
			apply_preset(PresetMode.BLACKOUT_NIGHT)
			_stalker_ape.position = Vector3(2.9, sample_ground_height(2.9, 8.2), 8.2)
			var cam_p := Vector3(1.4, sample_ground_height(1.4, 17.2) + 1.65, 17.2)
			_stalker_ape.look_at_from_position(_stalker_ape.position, Vector3(cam_p.x, _stalker_ape.position.y, cam_p.z), Vector3.UP)
			_place_camera(cam_p, Vector3(3.4, sample_ground_height(2.9, 8.2) + 0.95, 9.2))
		5:
			# Shot 6: Act III Thermal Optics — Mud-Coated Tapanuli Camo (right) vs Huddled Mother & Infant Ember (left)
			apply_preset(PresetMode.ACT3_THERMAL)
			var tx: float = trail_center_x(-3.2)
			_place_camera(Vector3(tx, sample_ground_height(tx, -3.2) + 1.48, -3.2), Vector3(trail_center_x(-7.5) + 0.15, sample_ground_height(tx, -7.5) + 0.65, -7.5))


func _place_camera(cam_world_pos: Vector3, look_target: Vector3) -> void:
	player_rig.position = Vector3(cam_world_pos.x, sample_ground_height(cam_world_pos.x, cam_world_pos.z), cam_world_pos.z)
	player_rig.rotation = Vector3.ZERO
	player_cam.global_position = cam_world_pos
	player_cam.look_at(look_target, Vector3.UP)


func _tick_capture_pipeline() -> void:
	_capture_wait_frames -= 1
	if _capture_wait_frames > 0:
		return

	var names: Array[String] = [
		"lookdev_01_sunlit_day_arch_and_trails.png",
		"lookdev_02_eyelevel_crouch_tall_grass_wake.png",
		"lookdev_03_tropical_rainstorm_wet_pbr.png",
		"lookdev_04_golden_dusk_canopy_highways.png",
		"lookdev_05_blackout_night_flashlight_tapetum_and_camp.png",
		"lookdev_06_act3_thermal_mud_camo_vs_huddle.png",
	]
	var img: Image = get_viewport().get_texture().get_image()
	if img != null:
		var out_path: String = _capture_dir.path_join(names[_capture_step])
		img.save_png(out_path)
		print("SAVED_LOOKDEV_FRAME: ", out_path)

	if _capture_step + 1 < names.size():
		_stage_capture_shot(_capture_step + 1)
	else:
		print("LOOKDEV_CAPTURE_COMPLETE")
		get_tree().quit(0)
