class_name LookDevCornerBuilder
extends Node3D

## Stage 1A-v2 — 50m x 50m Tactile Stylized-PBR Look-Dev Benchmark Corner (`Crysis 2/3 x K-Pop Demon Hunters`).
## Upgrades Stage 1A primitives to the locked AA "Smart Midway" pipeline:
##  1) 8 Shared CC0 Poly Haven 1K Scanned PBR Sets (mud, leaf-litter, bark, spalled concrete, rust, basalt, linen canvas, gunmetal)
##  2) 4 1024x1024 ALPHA_SCISSOR Botanical Cutouts (canopy leaf sprays, tropical ferns, serrated sawgrass tufts, hanging lianas)
##     casting real razor-sharp leaf-shaped shadows onto mud & gunmetal
##  3) 7 Continuous Welded Blender 4.5 `.glb` Assets (flared 5-fin buttress trees, beveled/fractured viaduct piers & girders,
##     boolean-carved 0.48m-thick bunker shell, catenary-draped cloth Tent with open walkable flaps, planar basalt boulders,
##     and 3,500-tri hero tactical rifle + gloved hand)
##  4) Depth-delayed atmospheric fog (`0-34m` razor-sharp contrast + SSIL + SSAO + ReflectionProbe — zero milky foreground wash!)
##  5) Full Jolt Physics Contract: `CharacterBody3D` player + trimesh/solid colliders on all walls/rocks/trunks/closed tent sides
##     + real `CharacterBody3D` obstacle-steering primates snapped via downward trimesh raycasts (zero wall or terrain clipping!)

const WATER_LEVEL_Y: float = -0.35
const POOL_CENTER := Vector2(-5.5, -9.0)
const POOL_RADII := Vector2(11.5, 7.5)
const GRAVITY: float = 22.0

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
var refl_probe: ReflectionProbe = null

var player_body: CharacterBody3D = null
var player_col_shape: CapsuleShape3D = null
var player_col_node: CollisionShape3D = null
var player_cam: Camera3D = null
var flashlight_spot: SpotLight3D = null
var viewmodel_root: Node3D = null

var terrain_mat: ShaderMaterial = null
var grass_mat: ShaderMaterial = null
var ruin_mat: ShaderMaterial = null
var rebar_mat: ShaderMaterial = null
var basalt_mat: ShaderMaterial = null
var bark_mat: ShaderMaterial = null
var tent_cloth_mat: ShaderMaterial = null
var canopy_leaf_mat: ShaderMaterial = null
var fern_mat: ShaderMaterial = null
var vine_mat: ShaderMaterial = null
var water_mat: ShaderMaterial = null
var viewmodel_metal_mat: ShaderMaterial = null
var viewmodel_stock_mat: ShaderMaterial = null
var viewmodel_glove_mat: ShaderMaterial = null

var _primate_coat_mats: Array[ShaderMaterial] = []
var _primate_eye_mats: Array[ShaderMaterial] = []
var _sunbeam_meshes: Array[MeshInstance3D] = []

# Real collision-respecting CharacterBody3D primates!
var _stalker_ape: CharacterBody3D = null
var _stalker_rig: ProceduralPrimateRig = null
var _stalker_eye_mats: Array[ShaderMaterial] = []
var _stalker_waypoints: Array[Vector3] = []
var _stalker_wp_idx: int = 0

var _wader_ape: CharacterBody3D = null
var _wader_rig: ProceduralPrimateRig = null
var _wader_waypoints: Array[Vector3] = []
var _wader_wp_idx: int = 0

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

var _visor_brackets: Array[ColorRect] = []
var _preset_label: Label = null
var _telemetry_label: Label = null
var _rangefinder_label: Label = null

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

var _capture_dir: String = ""
var _capture_active: bool = false
var _capture_step: int = 0
var _capture_wait_frames: int = 0


static func trail_center_x(z: float) -> float:
	return sin(z * 0.095) * 4.2 + 2.2


static func sample_ground_height(x: float, z: float) -> float:
	var dx_p: float = (x - POOL_CENTER.x) / POOL_RADII.x
	var dz_p: float = (z - POOL_CENTER.y) / POOL_RADII.y
	var pool_r2: float = dx_p * dx_p + dz_p * dz_p
	var marsh_dip: float = 0.0
	if pool_r2 < 1.35:
		var t: float = clampf(1.0 - pool_r2 / 1.35, 0.0, 1.0)
		marsh_dip = -1.58 * t * t

	var d_trail: float = absf(x - trail_center_x(z))
	var trail_berm: float = (1.0 - smoothstep(1.4, 4.2, d_trail)) * 0.52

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

	_init_pbr_and_botanical_materials()
	_build_environment_and_sky()
	_build_terrain_and_water()
	_build_glb_viaduct_bunker_and_walkable_tent()
	_build_glb_jungle_canopy_and_alpha_undergrowth()
	_build_living_air_particles_and_sunbeams()
	_build_collision_primates()
	_build_character_player_and_glb_rifle()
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


func _tex(path: String) -> Texture2D:
	return load(path) as Texture2D


func _init_pbr_and_botanical_materials() -> void:
	# 1) Scanned Mud + Forest Leaf Litter + Basalt Slope Terrain
	terrain_mat = ShaderMaterial.new()
	terrain_mat.shader = load("res://shaders/lookdev_terrain_mud.gdshader") as Shader
	terrain_mat.set_shader_parameter("water_level_y", WATER_LEVEL_Y)
	terrain_mat.set_shader_parameter("mud_albedo_tex", _tex("res://assets/textures/pbr/mud/albedo.jpg"))
	terrain_mat.set_shader_parameter("mud_normal_tex", _tex("res://assets/textures/pbr/mud/normal.png"))
	terrain_mat.set_shader_parameter("mud_orm_tex", _tex("res://assets/textures/pbr/mud/orm.jpg"))
	terrain_mat.set_shader_parameter("litter_albedo_tex", _tex("res://assets/textures/pbr/litter/albedo.jpg"))
	terrain_mat.set_shader_parameter("litter_normal_tex", _tex("res://assets/textures/pbr/litter/normal.png"))
	terrain_mat.set_shader_parameter("litter_orm_tex", _tex("res://assets/textures/pbr/litter/orm.jpg"))
	terrain_mat.set_shader_parameter("rock_albedo_tex", _tex("res://assets/textures/pbr/basalt/albedo.jpg"))
	terrain_mat.set_shader_parameter("rock_normal_tex", _tex("res://assets/textures/pbr/basalt/normal.png"))
	terrain_mat.set_shader_parameter("rock_orm_tex", _tex("res://assets/textures/pbr/basalt/orm.jpg"))

	# 2) ALPHA_SCISSOR Serrated Sawgrass / Reed Hunting Tufts
	grass_mat = ShaderMaterial.new()
	grass_mat.shader = load("res://shaders/lookdev_tall_grass.gdshader") as Shader
	grass_mat.set_shader_parameter("grass_albedo_tex", _tex("res://assets/textures/botanical/tall_grass_reed_tuft_albedo.png"))
	grass_mat.set_shader_parameter("grass_normal_tex", _tex("res://assets/textures/botanical/tall_grass_reed_tuft_normal.png"))

	# 3) Scanned Spalled Concrete + Rusted Rebar + Basalt Rock Triplanar Shaders
	var ruin_sh := load("res://shaders/brutalist_ruin.gdshader") as Shader
	ruin_mat = ShaderMaterial.new()
	ruin_mat.shader = ruin_sh
	ruin_mat.set_shader_parameter("water_level_y", WATER_LEVEL_Y)
	ruin_mat.set_shader_parameter("concrete_albedo_tex", _tex("res://assets/textures/pbr/concrete/albedo.jpg"))
	ruin_mat.set_shader_parameter("concrete_normal_tex", _tex("res://assets/textures/pbr/concrete/normal.png"))
	ruin_mat.set_shader_parameter("concrete_orm_tex", _tex("res://assets/textures/pbr/concrete/orm.jpg"))
	ruin_mat.set_shader_parameter("rust_albedo_tex", _tex("res://assets/textures/pbr/rust/albedo.jpg"))
	ruin_mat.set_shader_parameter("rust_normal_tex", _tex("res://assets/textures/pbr/rust/normal.png"))
	ruin_mat.set_shader_parameter("rust_orm_tex", _tex("res://assets/textures/pbr/rust/orm.jpg"))

	rebar_mat = ruin_mat.duplicate() as ShaderMaterial
	rebar_mat.set_shader_parameter("is_metal_rebar", 1.0)

	basalt_mat = ShaderMaterial.new()
	basalt_mat.shader = ruin_sh
	basalt_mat.set_shader_parameter("water_level_y", WATER_LEVEL_Y)
	basalt_mat.set_shader_parameter("tint_color", Color(0.54, 0.58, 0.60))
	basalt_mat.set_shader_parameter("concrete_albedo_tex", _tex("res://assets/textures/pbr/basalt/albedo.jpg"))
	basalt_mat.set_shader_parameter("concrete_normal_tex", _tex("res://assets/textures/pbr/basalt/normal.png"))
	basalt_mat.set_shader_parameter("concrete_orm_tex", _tex("res://assets/textures/pbr/basalt/orm.jpg"))
	basalt_mat.set_shader_parameter("rust_albedo_tex", _tex("res://assets/textures/pbr/rust/albedo.jpg"))
	basalt_mat.set_shader_parameter("rust_normal_tex", _tex("res://assets/textures/pbr/rust/normal.png"))
	basalt_mat.set_shader_parameter("rust_orm_tex", _tex("res://assets/textures/pbr/rust/orm.jpg"))

	# 4) Scanned Rainforest Bark (`bark_willow_02`)
	bark_mat = ShaderMaterial.new()
	bark_mat.shader = load("res://shaders/lookdev_bark_pbr.gdshader") as Shader
	bark_mat.set_shader_parameter("bark_albedo_tex", _tex("res://assets/textures/pbr/bark/albedo.jpg"))
	bark_mat.set_shader_parameter("bark_normal_tex", _tex("res://assets/textures/pbr/bark/normal.png"))
	bark_mat.set_shader_parameter("bark_orm_tex", _tex("res://assets/textures/pbr/bark/orm.jpg"))

	# 5) Draped Woven Ripstop Olive Canvas Tent (`rough_linen`)
	tent_cloth_mat = ShaderMaterial.new()
	tent_cloth_mat.shader = load("res://shaders/lookdev_tent_cloth.gdshader") as Shader
	tent_cloth_mat.set_shader_parameter("canvas_albedo_tex", _tex("res://assets/textures/pbr/canvas/albedo.jpg"))
	tent_cloth_mat.set_shader_parameter("canvas_normal_tex", _tex("res://assets/textures/pbr/canvas/normal.png"))
	tent_cloth_mat.set_shader_parameter("canvas_orm_tex", _tex("res://assets/textures/pbr/canvas/orm.jpg"))

	# 6) ALPHA_SCISSOR Botanical Canopy Leaf Sprays, Tropical Ferns & Hanging Liana Vines
	var bot_sh := load("res://shaders/lookdev_botanical_alpha.gdshader") as Shader
	canopy_leaf_mat = ShaderMaterial.new()
	canopy_leaf_mat.shader = bot_sh
	canopy_leaf_mat.set_shader_parameter("foliage_albedo_tex", _tex("res://assets/textures/botanical/canopy_branch_cluster_albedo.png"))
	canopy_leaf_mat.set_shader_parameter("foliage_normal_tex", _tex("res://assets/textures/botanical/canopy_branch_cluster_normal.png"))
	canopy_leaf_mat.set_shader_parameter("wind_sway_amp", 0.20)

	fern_mat = ShaderMaterial.new()
	fern_mat.shader = bot_sh
	fern_mat.set_shader_parameter("foliage_albedo_tex", _tex("res://assets/textures/botanical/tropical_fern_frond_albedo.png"))
	fern_mat.set_shader_parameter("foliage_normal_tex", _tex("res://assets/textures/botanical/tropical_fern_frond_normal.png"))
	fern_mat.set_shader_parameter("wind_sway_amp", 0.12)

	vine_mat = ShaderMaterial.new()
	vine_mat.shader = bot_sh
	vine_mat.set_shader_parameter("foliage_albedo_tex", _tex("res://assets/textures/botanical/hanging_liana_vine_albedo.png"))
	vine_mat.set_shader_parameter("foliage_normal_tex", _tex("res://assets/textures/botanical/hanging_liana_vine_normal.png"))
	vine_mat.set_shader_parameter("wind_sway_amp", 0.24)

	# 7) Murky Swamp Water + Scanned Gunmetal/Linen Hero Viewmodel Materials
	water_mat = ShaderMaterial.new()
	water_mat.shader = load("res://shaders/lookdev_murky_water.gdshader") as Shader
	water_mat.set_shader_parameter("pool_center", POOL_CENTER)
	water_mat.set_shader_parameter("pool_radii", POOL_RADII)
	water_mat.set_shader_parameter("max_pool_depth", 1.25)

	var vm_shader := load("res://shaders/lookdev_viewmodel_metal.gdshader") as Shader
	viewmodel_metal_mat = ShaderMaterial.new()
	viewmodel_metal_mat.shader = vm_shader
	viewmodel_metal_mat.set_shader_parameter("detail_albedo_tex", _tex("res://assets/textures/pbr/gunmetal/albedo.jpg"))
	viewmodel_metal_mat.set_shader_parameter("detail_normal_tex", _tex("res://assets/textures/pbr/gunmetal/normal.png"))
	viewmodel_metal_mat.set_shader_parameter("detail_orm_tex", _tex("res://assets/textures/pbr/gunmetal/orm.jpg"))
	viewmodel_metal_mat.set_shader_parameter("base_albedo", Color(0.18, 0.20, 0.22))
	viewmodel_metal_mat.set_shader_parameter("base_metallic", 0.88)
	viewmodel_metal_mat.set_shader_parameter("base_roughness", 0.28)
	viewmodel_metal_mat.set_shader_parameter("uv_scale", 4.0)

	viewmodel_stock_mat = ShaderMaterial.new()
	viewmodel_stock_mat.shader = vm_shader
	viewmodel_stock_mat.set_shader_parameter("detail_albedo_tex", _tex("res://assets/textures/pbr/bark/albedo.jpg"))
	viewmodel_stock_mat.set_shader_parameter("detail_normal_tex", _tex("res://assets/textures/pbr/gunmetal/normal.png"))
	viewmodel_stock_mat.set_shader_parameter("detail_orm_tex", _tex("res://assets/textures/pbr/gunmetal/orm.jpg"))
	viewmodel_stock_mat.set_shader_parameter("base_albedo", Color(0.24, 0.17, 0.12))
	viewmodel_stock_mat.set_shader_parameter("base_metallic", 0.08)
	viewmodel_stock_mat.set_shader_parameter("base_roughness", 0.54)
	viewmodel_stock_mat.set_shader_parameter("uv_scale", 2.5)

	viewmodel_glove_mat = ShaderMaterial.new()
	viewmodel_glove_mat.shader = vm_shader
	viewmodel_glove_mat.set_shader_parameter("detail_albedo_tex", _tex("res://assets/textures/pbr/canvas/albedo.jpg"))
	viewmodel_glove_mat.set_shader_parameter("detail_normal_tex", _tex("res://assets/textures/pbr/canvas/normal.png"))
	viewmodel_glove_mat.set_shader_parameter("detail_orm_tex", _tex("res://assets/textures/pbr/canvas/orm.jpg"))
	viewmodel_glove_mat.set_shader_parameter("base_albedo", Color(0.11, 0.13, 0.12))
	viewmodel_glove_mat.set_shader_parameter("base_metallic", 0.22)
	viewmodel_glove_mat.set_shader_parameter("base_roughness", 0.42)
	viewmodel_glove_mat.set_shader_parameter("uv_scale", 8.0)


func _build_environment_and_sky() -> void:
	world_env = WorldEnvironment.new()
	var env := Environment.new()

	sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sun_angle_max = 18.0
	sky_mat.sun_curve = 0.07
	var sky := Sky.new()
	sky.sky_material = sky_mat

	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.28
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 6.2

	var is_headless := DisplayServer.get_name().to_lower().contains("headless")
	env.ssao_enabled = not is_headless
	env.ssao_radius = 1.20
	env.ssao_intensity = 2.65
	env.ssil_enabled = not is_headless
	env.ssil_radius = 3.5
	env.ssil_intensity = 1.15
	env.ssr_enabled = not is_headless
	env.glow_enabled = not is_headless
	env.glow_intensity = 0.24
	env.glow_bloom = 0.02

	# CRITICAL FIX: Depth-delayed fog keeps 0m - 34m razor-sharp (zero milky foreground haze!)
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 34.0
	env.fog_depth_end = 148.0
	env.fog_aerial_perspective = 0.12
	env.volumetric_fog_enabled = not is_headless
	env.volumetric_fog_anisotropy = 0.80
	env.volumetric_fog_length = 88.0

	cam_attrs = CameraAttributesPractical.new()
	cam_attrs.auto_exposure_enabled = not is_headless
	cam_attrs.auto_exposure_speed = 2.2
	cam_attrs.auto_exposure_min_sensitivity = 85.0
	cam_attrs.auto_exposure_max_sensitivity = 235.0
	world_env.camera_attributes = cam_attrs
	world_env.environment = env
	add_child(world_env)

	sun_light = DirectionalLight3D.new()
	sun_light.shadow_enabled = true
	sun_light.light_volumetric_fog_energy = 1.65
	sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun_light.directional_shadow_max_distance = 72.0
	sun_light.directional_shadow_split_1 = 0.08
	sun_light.directional_shadow_split_2 = 0.22
	sun_light.directional_shadow_split_3 = 0.48
	add_child(sun_light)

	if not is_headless:
		refl_probe = ReflectionProbe.new()
		refl_probe.size = Vector3(70.0, 32.0, 70.0)
		refl_probe.position = Vector3(0.0, 6.0, -2.0)
		refl_probe.update_mode = ReflectionProbe.UPDATE_ONCE
		refl_probe.ambient_mode = ReflectionProbe.AMBIENT_ENVIRONMENT
		add_child(refl_probe)


func _build_terrain_and_water() -> void:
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

			st.set_uv(Vector2(x0 * 0.25, z0 * 0.25))
			st.add_vertex(v00)
			st.set_uv(Vector2(x1 * 0.25, z0 * 0.25))
			st.add_vertex(v10)
			st.set_uv(Vector2(x0 * 0.25, z1 * 0.25))
			st.add_vertex(v01)

			st.set_uv(Vector2(x1 * 0.25, z0 * 0.25))
			st.add_vertex(v10)
			st.set_uv(Vector2(x1 * 0.25, z1 * 0.25))
			st.add_vertex(v11)
			st.set_uv(Vector2(x0 * 0.25, z1 * 0.25))
			st.add_vertex(v01)

	st.generate_normals()
	var terrain_mesh := st.commit()
	var terrain_mi := MeshInstance3D.new()
	terrain_mi.name = "LookDevTerrain50m"
	terrain_mi.mesh = terrain_mesh
	terrain_mi.material_override = terrain_mat
	add_child(terrain_mi)

	var tbody := StaticBody3D.new()
	tbody.name = "LookDevTerrainBody"
	tbody.collision_layer = 1
	tbody.collision_mask = 1
	var tcol := CollisionShape3D.new()
	var tri := terrain_mesh.create_trimesh_shape()
	tri.backface_collision = true
	tcol.shape = tri
	tbody.add_child(tcol)
	add_child(tbody)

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


func _instantiate_glb_with_materials_and_trimesh(
	parent: Node3D,
	res_path: String,
	pos: Vector3,
	rot_rad: Vector3,
	scale_vec: Vector3,
	mat_rules: Dictionary,
	add_trimesh_collision: bool = true
) -> Node3D:
	var packed := load(res_path) as PackedScene
	var inst := packed.instantiate() as Node3D
	inst.position = pos
	inst.rotation = rot_rad
	inst.scale = scale_vec
	parent.add_child(inst)
	_apply_glb_materials_and_colliders_recursive(inst, mat_rules, add_trimesh_collision)
	return inst


func _apply_glb_materials_and_colliders_recursive(node: Node, mat_rules: Dictionary, add_col: bool) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		var lname: String = mi.name.to_lower()
		for key: String in mat_rules.keys():
			if key == "*" or lname.contains(key):
				mi.material_override = mat_rules[key] as Material
				break
		if add_col and mi.mesh != null and not lname.contains("leaf") and not lname.contains("rebar"):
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
		_apply_glb_materials_and_colliders_recursive(ch, mat_rules, add_col)


func _build_glb_viaduct_bunker_and_walkable_tent() -> void:
	var ruins := Node3D.new()
	ruins.name = "ModularGLBBrutalistKit"
	add_child(ruins)

	var pier_mats := {"rebar": rebar_mat, "*": ruin_mat}
	# 1) Twin Welded Fractured Viaduct Piers & Coffered Broken Deck Girders (`viaduct_fractured_pier.glb` & `viaduct_broken_girder.glb`)
	_instantiate_glb_with_materials_and_trimesh(ruins, "res://assets/models/lookdev/viaduct_fractured_pier.glb", Vector3(-7.6, 0.0, -10.8), Vector3(0.0, 0.08, 0.02), Vector3.ONE, pier_mats, true)
	_instantiate_glb_with_materials_and_trimesh(ruins, "res://assets/models/lookdev/viaduct_fractured_pier.glb", Vector3(4.6, 0.25, -10.5), Vector3(0.0, -0.06, -0.02), Vector3.ONE, pier_mats, true)

	_instantiate_glb_with_materials_and_trimesh(ruins, "res://assets/models/lookdev/viaduct_broken_girder.glb", Vector3(-5.5, 7.2, -10.7), Vector3(0.0, 0.0, -0.06), Vector3.ONE, pier_mats, true)
	_instantiate_glb_with_materials_and_trimesh(ruins, "res://assets/models/lookdev/viaduct_broken_girder.glb", Vector3(2.9, 7.1, -10.5), Vector3(0.0, PI, 0.05), Vector3.ONE, pier_mats, true)

	# Distant Sky-Grid Containment Spire (`42m` North)
	_instantiate_glb_with_materials_and_trimesh(ruins, "res://assets/models/lookdev/viaduct_fractured_pier.glb", Vector3(-16.0, 1.0, -42.0), Vector3(0.03, 0.2, -0.04), Vector3(0.95, 2.85, 0.95), pier_mats, false)

	# 2) Continuous Boolean-Carved Quarantine Side-Bunker (`0.48m` solid Jolt walls + chamfered West doorway portal!)
	var by: float = sample_ground_height(10.5, 5.5)
	_instantiate_glb_with_materials_and_trimesh(ruins, "res://assets/models/lookdev/quarantine_bunker_shell.glb", Vector3(10.5, by - 0.12, 5.5), Vector3.ZERO, Vector3.ONE, {"*": ruin_mat}, true)

	_bunker_bounce_lamp = OmniLight3D.new()
	_bunker_bounce_lamp.position = Vector3(11.3, by + 1.35, 5.5)
	_bunker_bounce_lamp.light_color = Color(0.98, 0.64, 0.25)
	_bunker_bounce_lamp.light_energy = 2.05
	_bunker_bounce_lamp.omni_range = 7.8
	ruins.add_child(_bunker_bounce_lamp)

	# 3) Diegetic Aethelgard Bio-Hazard Quarantine Sign & Solid Red Fuel Jerrycan
	var sign_y: float = sample_ground_height(4.8, -2.5)
	var post := MeshInstance3D.new()
	var pcyl := CylinderMesh.new()
	pcyl.top_radius = 0.045
	pcyl.bottom_radius = 0.05
	pcyl.height = 1.65
	post.mesh = pcyl
	post.material_override = rebar_mat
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

	var can_body := StaticBody3D.new()
	can_body.position = Vector3(6.8, sample_ground_height(6.8, 3.8) + 0.19, 3.8)
	can_body.rotation_degrees = Vector3(0.0, 18.0, 0.0)
	var can_mi := MeshInstance3D.new()
	var cbox := BoxMesh.new()
	cbox.size = Vector3(0.26, 0.40, 0.34)
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(0.78, 0.18, 0.15)
	cmat.roughness = 0.34
	cbox.material = cmat
	can_mi.mesh = cbox
	can_body.add_child(can_mi)
	var can_cs := CollisionShape3D.new()
	var can_bs := BoxShape3D.new()
	can_bs.size = Vector3(0.36, 0.44, 0.40)
	can_cs.shape = can_bs
	can_body.add_child(can_cs)
	ruins.add_child(can_body)

	# 4) Catenary Draped Cloth Tent (`draped_canvas_tent.glb`) — Thin Ripstop Linen + Solid Side/Rear Frame + Open Walk-In Entrance!
	var cx: float = 6.6
	var cz: float = 15.2
	var cy: float = sample_ground_height(cx, cz)
	var pole_pbr := viewmodel_metal_mat.duplicate() as ShaderMaterial
	var tent_inst := _instantiate_glb_with_materials_and_trimesh(
		ruins,
		"res://assets/models/lookdev/draped_canvas_tent.glb",
		Vector3(cx, cy - 0.04, cz),
		Vector3(0.0, -PI * 0.5, 0.0), # Face open tie-back entrance (-X) straight toward the wet-mud trail!
		Vector3.ONE,
		{"pole": pole_pbr, "*": tent_cloth_mat},
		false
	)
	# Dedicated >= 0.35m thick Jolt colliders on the two sloped sidewalls & closed rear gable ONLY — leaving front entrance 100% walkable!
	var tent_sb := StaticBody3D.new()
	tent_sb.collision_layer = 1
	tent_sb.collision_mask = 1
	tent_inst.add_child(tent_sb)
	for side_s: float in [-1.0, 1.0]:
		var sw := CollisionShape3D.new()
		var sbs := BoxShape3D.new()
		sbs.size = Vector3(0.36, 2.55, 3.65)
		sw.shape = sbs
		sw.position = Vector3(side_s * 1.15, 1.15, 0.0)
		sw.rotation.z = -side_s * 0.68
		tent_sb.add_child(sw)
	var rear_c := CollisionShape3D.new()
	var rbs := BoxShape3D.new()
	rbs.size = Vector3(3.8, 2.3, 0.38)
	rear_c.shape = rbs
	rear_c.position = Vector3(0.0, 1.1, -1.82)
	tent_sb.add_child(rear_c)

	# Solid Cryo-Cooler inside Tent + Glowing Cyan Sample Tubes + Warm Flickering Generator Lamp
	var cryo_sb := StaticBody3D.new()
	cryo_sb.position = Vector3(cx + 0.85, cy + 0.38, cz + 0.45)
	var cryo_mi := MeshInstance3D.new()
	var cr_box := BoxMesh.new()
	cr_box.size = Vector3(0.64, 0.76, 0.52)
	cryo_mi.mesh = cr_box
	cryo_mi.material_override = viewmodel_metal_mat
	cryo_sb.add_child(cryo_mi)
	var cr_cs := CollisionShape3D.new()
	var cr_bs := BoxShape3D.new()
	cr_bs.size = Vector3(0.68, 0.80, 0.56)
	cr_cs.shape = cr_bs
	cryo_sb.add_child(cr_cs)

	var vial_glow := MeshInstance3D.new()
	var vbox := BoxMesh.new()
	vbox.size = Vector3(0.42, 0.20, 0.08)
	var vmat := StandardMaterial3D.new()
	vmat.albedo_color = Color(0.29, 0.86, 0.78)
	vmat.emission_enabled = true
	vmat.emission = Color(0.29, 0.86, 0.78)
	vmat.emission_energy_multiplier = 2.6
	vbox.material = vmat
	vial_glow.mesh = vbox
	vial_glow.position = Vector3(-0.26, 0.14, 0.0)
	vial_glow.rotation_degrees.y = 90.0
	cryo_mi.add_child(vial_glow)
	ruins.add_child(cryo_sb)

	_camp_work_lamp = OmniLight3D.new()
	_camp_work_lamp.position = Vector3(cx - 0.25, cy + 1.65, cz - 0.20)
	_camp_work_lamp.light_color = Color(1.0, 0.74, 0.36)
	_camp_work_lamp.light_energy = 2.55
	_camp_work_lamp.omni_range = 11.0
	_camp_work_lamp.shadow_enabled = true
	ruins.add_child(_camp_work_lamp)


func _build_glb_jungle_canopy_and_alpha_undergrowth() -> void:
	var flora := Node3D.new()
	flora.name = "TactilePBRJungle"
	add_child(flora)

	var rng := RandomNumberGenerator.new()
	rng.seed = 20261226

	# 1) Planar-Faceted Volcanic Basalt Boulders (`basalt_cliff_boulder.glb`) WITH real trimesh Jolt collision!
	for i: int in range(24):
		var ang: float = (float(i) / 24.0) * TAU
		var rx: float = POOL_CENTER.x + cos(ang) * (POOL_RADII.x * rng.randf_range(0.88, 1.18))
		var rz: float = POOL_CENTER.y + sin(ang) * (POOL_RADII.y * rng.randf_range(0.88, 1.20))
		if absf(rx - trail_center_x(rz)) < 2.2:
			continue
		var ry: float = sample_ground_height(rx, rz)
		var sc := Vector3(rng.randf_range(0.75, 1.55), rng.randf_range(0.65, 1.25), rng.randf_range(0.75, 1.45))
		_instantiate_glb_with_materials_and_trimesh(
			flora,
			"res://assets/models/lookdev/basalt_cliff_boulder.glb",
			Vector3(rx, ry + 0.12, rz),
			Vector3(rng.randf_range(-0.15, 0.15), rng.randf() * TAU, rng.randf_range(-0.15, 0.15)),
			sc,
			{"*": basalt_mat},
			true
		)

	# 2) Gnarled Arching Strangler-Fig Roots with scanned bark PBR + solid capsule colliders
	for r_idx: int in range(8):
		var rx: float = -12.0 + float(r_idx) * 1.85
		var rz: float = -2.8 - sin(float(r_idx)) * 1.4
		var root_sb := StaticBody3D.new()
		root_sb.position = Vector3(rx, sample_ground_height(rx, rz) + 0.65, rz)
		root_sb.rotation = Vector3(0.68, float(r_idx) * 0.45, 0.22)
		var root_mi := MeshInstance3D.new()
		var rcyl := CylinderMesh.new()
		rcyl.top_radius = 0.12
		rcyl.bottom_radius = 0.26
		rcyl.height = 4.2
		root_mi.mesh = rcyl
		root_mi.material_override = bark_mat
		root_sb.add_child(root_mi)
		var rcs := CollisionShape3D.new()
		var rcap := CapsuleShape3D.new()
		rcap.radius = 0.22
		rcap.height = 4.0
		rcs.shape = rcap
		root_sb.add_child(rcs)
		flora.add_child(root_sb)

	# 3) 28 Welded 5-Fin Buttress Emergent Canopy Trees (`emergent_buttress_tree.glb`) + Northern Ridge Jungle Skyline!
	var tree_spots: Array[Vector2] = [
		Vector2(-4.4, 18.5), Vector2(9.2, 19.2),
		Vector2(-5.6, 11.0), Vector2(9.4, 11.8),
		Vector2(-6.4, 3.8),  Vector2(6.6, -0.5),
		Vector2(-14.5, -2.5), Vector2(11.8, -6.5),
		Vector2(-13.8, -14.5), Vector2(9.4, -15.0),
		Vector2(-5.2, -21.0), Vector2(6.0, -21.5),
		Vector2(-18.0, 8.5), Vector2(16.8, 12.0),
		Vector2(-11.0, -30.0), Vector2(10.5, -31.5),
		# Distant northern ridge rainforest skyline (covers bare background horizon!)
		Vector2(-24.0, -38.0), Vector2(-15.5, -39.5), Vector2(-7.5, -41.0),
		Vector2(1.5, -42.5), Vector2(9.5, -40.0), Vector2(18.5, -38.5),
		Vector2(-21.0, -50.0), Vector2(-11.5, -52.0), Vector2(-1.0, -54.0),
		Vector2(8.0, -51.5), Vector2(17.5, -49.5), Vector2(25.0, -45.0),
	]
	var tree_mats := {"leaf": canopy_leaf_mat, "*": bark_mat}
	for tp: Vector2 in tree_spots:
		var ty: float = sample_ground_height(tp.x, tp.y)
		var s_uni: float = rng.randf_range(0.90, 1.18)
		var t_inst := _instantiate_glb_with_materials_and_trimesh(
			flora,
			"res://assets/models/lookdev/emergent_buttress_tree.glb",
			Vector3(tp.x, ty, tp.y),
			Vector3(0.0, rng.randf() * TAU, 0.0),
			Vector3(s_uni, rng.randf_range(0.92, 1.16), s_uni),
			tree_mats,
			false
		)
		# Dedicated thick solid Jolt trunk + root-base collider so neither player nor apes ever walk through trees!
		var tsb := StaticBody3D.new()
		tsb.collision_layer = 1
		tsb.collision_mask = 1
		var tcs := CollisionShape3D.new()
		var tcyl_s := CylinderShape3D.new()
		tcyl_s.radius = 0.76
		tcyl_s.height = 7.0
		tcs.shape = tcyl_s
		tcs.position = Vector3(0.0, 3.5, 0.0)
		tsb.add_child(tcs)
		t_inst.add_child(tsb)

	# 4) Overhead +14.5m Horizontal Bough Highways + ALPHA_SCISSOR Hanging Liana Vine Curtains!
	var bough_pairs: Array[Array] = [
		[Vector3(-6.4, 14.2, 3.8), Vector3(6.6, 14.6, -0.5)],
		[Vector3(-5.6, 14.5, 11.0), Vector3(9.4, 14.8, 11.8)],
		[Vector3(-13.8, 14.4, -14.5), Vector3(-5.2, 14.6, -21.0)],
		[Vector3(6.6, 14.6, -0.5), Vector3(9.4, 15.0, -15.0)],
	]
	for pair: Array in bough_pairs:
		var a: Vector3 = pair[0]
		var b: Vector3 = pair[1]
		var mid: Vector3 = (a + b) * 0.5
		var span: float = a.distance_to(b)
		var limb := MeshInstance3D.new()
		var lcyl := CylinderMesh.new()
		lcyl.top_radius = 0.24
		lcyl.bottom_radius = 0.32
		lcyl.height = span
		limb.mesh = lcyl
		limb.material_override = bark_mat
		flora.add_child(limb)
		limb.global_position = mid
		var dir: Vector3 = (b - a).normalized()
		var rot_axis: Vector3 = Vector3.UP.cross(dir)
		if rot_axis.length() > 0.001:
			limb.rotate(rot_axis.normalized(), acos(clampf(Vector3.UP.dot(dir), -1.0, 1.0)))

		# Crossed ALPHA_SCISSOR Liana Vine cards hanging from bough bridges!
		for v_i: int in range(5):
			var vp: Vector3 = a.lerp(b, 0.14 + float(v_i) * 0.18)
			var vlen: float = rng.randf_range(4.6, 7.8)
			for cross_a: float in [0.0, 1.15]:
				var vcard := MeshInstance3D.new()
				var vq := QuadMesh.new()
				vq.size = Vector2(1.45, vlen)
				vcard.mesh = vq
				vcard.material_override = vine_mat
				vcard.position = vp - Vector3(0.0, vlen * 0.5, 0.0)
				vcard.rotation.y = cross_a + float(v_i) * 0.5
				flora.add_child(vcard)

	# 5) Mid-Layer ALPHA_SCISSOR Tropical Fern Rosettes MultiMesh (1,150 multi-frond shrubs covering roots & floor seams!)
	var fern_mesh := _make_fern_rosette_card_mesh()
	var fern_mm := MultiMesh.new()
	fern_mm.transform_format = MultiMesh.TRANSFORM_3D
	fern_mm.mesh = fern_mesh
	var fern_xforms: Array[Transform3D] = []
	for f_i: int in range(1800):
		var fx: float = rng.randf_range(-21.0, 18.0)
		var fz: float = rng.randf_range(-23.0, 22.0)
		if absf(fx - trail_center_x(fz)) < 1.35:
			continue
		if fx > 7.0 and fx < 14.2 and fz > 1.8 and fz < 9.2:
			continue
		if Vector2(fx - 6.6, fz - 15.2).length() < 2.8:
			continue
		var fy: float = sample_ground_height(fx, fz)
		if fy < WATER_LEVEL_Y + 0.05:
			continue
		var f_sc: float = rng.randf_range(0.85, 1.48)
		var fb := Basis.IDENTITY.rotated(Vector3.UP, rng.randf() * TAU).scaled(Vector3(f_sc, f_sc, f_sc))
		fern_xforms.append(Transform3D(fb, Vector3(fx, fy - 0.02, fz)))
		if fern_xforms.size() >= 1150:
			break
	fern_mm.instance_count = fern_xforms.size()
	for idx_f: int in range(fern_xforms.size()):
		fern_mm.set_instance_transform(idx_f, fern_xforms[idx_f])
	var fern_mmi := MultiMeshInstance3D.new()
	fern_mmi.name = "TropicalFernRosettesMM"
	fern_mmi.multimesh = fern_mm
	fern_mmi.material_override = fern_mat
	flora.add_child(fern_mmi)

	# 6) Eye-Level ALPHA_SCISSOR Serrated Sawgrass & Tall-Reed MultiMesh (2,400 curved multi-blade tufts, 1.45m - 1.95m!)
	var grass_card_mesh := _make_curved_alpha_grass_tuft_mesh()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = grass_card_mesh
	var transforms: Array[Transform3D] = []
	for g_i: int in range(3400):
		var gx: float = rng.randf_range(-19.5, 16.5)
		var gz: float = rng.randf_range(-21.0, 21.0)
		if absf(gx - trail_center_x(gz)) < 1.25:
			continue
		if gx > 7.0 and gx < 14.2 and gz > 1.8 and gz < 9.2:
			continue
		if Vector2(gx - 6.6, gz - 15.2).length() < 2.8:
			continue
		var gy: float = sample_ground_height(gx, gz)
		if gy < WATER_LEVEL_Y - 0.20:
			continue
		var blade_h: float = rng.randf_range(1.42, 1.96)
		var blade_w: float = rng.randf_range(0.85, 1.25)
		var basis := Basis.IDENTITY.rotated(Vector3.UP, rng.randf() * TAU).scaled(Vector3(blade_w, blade_h, blade_w))
		transforms.append(Transform3D(basis, Vector3(gx, gy - 0.03, gz)))
		if transforms.size() >= 2400:
			break
	mm.instance_count = transforms.size()
	for idx: int in range(transforms.size()):
		mm.set_instance_transform(idx, transforms[idx])
	var grass_mmi := MultiMeshInstance3D.new()
	grass_mmi.name = "EyeLevelAlphaGrassMM"
	grass_mmi.multimesh = mm
	grass_mmi.material_override = grass_mat
	flora.add_child(grass_mmi)


func _make_fern_rosette_card_mesh() -> ArrayMesh:
	# 6 arched pinnate ALPHA_SCISSOR fern frond cards radiating from ground crown
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in range(6):
		var ang: float = float(i) * (TAU / 6.0) + (0.18 if (i % 2 == 0) else -0.12)
		var fwd := Vector3(cos(ang), 0.0, sin(ang))
		var side := Vector3(-sin(ang), 0.0, cos(ang))
		var w: float = 0.38
		var p0 := Vector3(0.0, 0.02, 0.0)
		var p1 := fwd * 0.46 + Vector3(0.0, 0.48, 0.0)
		var p2 := fwd * 0.96 + Vector3(0.0, 0.24, 0.0)
		var nrm := Vector3(0.0, 0.92, 0.0)

		for seg: int in range(2):
			var c_a: Vector3 = p0 if seg == 0 else p1
			var c_b: Vector3 = p1 if seg == 0 else p2
			var uv_y0: float = 1.0 if seg == 0 else 0.5
			var uv_y1: float = 0.5 if seg == 0 else 0.02
			var a_l: Vector3 = c_a - side * w
			var a_r: Vector3 = c_a + side * w
			var b_l: Vector3 = c_b - side * w
			var b_r: Vector3 = c_b + side * w

			st.set_normal(nrm); st.set_uv(Vector2(0.0, uv_y0)); st.add_vertex(a_l)
			st.set_normal(nrm); st.set_uv(Vector2(1.0, uv_y0)); st.add_vertex(a_r)
			st.set_normal(nrm); st.set_uv(Vector2(0.0, uv_y1)); st.add_vertex(b_l)
			st.set_normal(nrm); st.set_uv(Vector2(1.0, uv_y0)); st.add_vertex(a_r)
			st.set_normal(nrm); st.set_uv(Vector2(1.0, uv_y1)); st.add_vertex(b_r)
			st.set_normal(nrm); st.set_uv(Vector2(0.0, uv_y1)); st.add_vertex(b_l)
	return st.commit()


func _make_curved_alpha_grass_tuft_mesh() -> ArrayMesh:
	# 2 crossed 4-segment curved ALPHA_SCISSOR sawgrass fan cards (26 sharp veined blades per cluster!)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c: int in range(2):
		var ang: float = float(c) * (PI * 0.5) + 0.25
		var side := Vector3(cos(ang), 0.0, sin(ang))
		var perp := Vector3(-sin(ang), 0.0, cos(ang))
		var half_w: float = 0.44
		var segs: int = 4
		for s: int in range(segs):
			var t0: float = float(s) / float(segs)
			var t1: float = float(s + 1) / float(segs)
			var c0: Vector3 = Vector3(0.0, t0, 0.0) + perp * (t0 * t0 * 0.14)
			var c1: Vector3 = Vector3(0.0, t1, 0.0) + perp * (t1 * t1 * 0.14)
			var nrm: Vector3 = (perp + Vector3(0.0, 0.55, 0.0)).normalized()

			var p00: Vector3 = c0 - side * half_w
			var p10: Vector3 = c0 + side * half_w
			var p01: Vector3 = c1 - side * half_w
			var p11: Vector3 = c1 + side * half_w

			st.set_normal(nrm); st.set_uv(Vector2(0.02, 1.0 - t0)); st.add_vertex(p00)
			st.set_normal(nrm); st.set_uv(Vector2(0.98, 1.0 - t0)); st.add_vertex(p10)
			st.set_normal(nrm); st.set_uv(Vector2(0.02, 1.0 - t1)); st.add_vertex(p01)
			st.set_normal(nrm); st.set_uv(Vector2(0.98, 1.0 - t0)); st.add_vertex(p10)
			st.set_normal(nrm); st.set_uv(Vector2(0.98, 1.0 - t1)); st.add_vertex(p11)
			st.set_normal(nrm); st.set_uv(Vector2(0.02, 1.0 - t1)); st.add_vertex(p01)
	return st.commit()


func _build_living_air_particles_and_sunbeams() -> void:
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
	mote_mesh.size = Vector2(0.032, 0.032)
	var mote_mat := StandardMaterial3D.new()
	mote_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mote_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mote_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mote_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mote_mat.albedo_color = Color(0.98, 0.86, 0.56, 0.65)
	mote_mesh.material = mote_mat
	_pollen_particles.mesh = mote_mesh
	add_child(_pollen_particles)

	_steam_particles = CPUParticles3D.new()
	_steam_particles.amount = 18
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

	var leaf_quad := QuadMesh.new()
	leaf_quad.size = Vector2(0.28, 0.28)
	leaf_quad.material = canopy_leaf_mat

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
	_falling_leaves_particles.mesh = leaf_quad
	add_child(_falling_leaves_particles)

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


func _build_collision_primates() -> void:
	var profiles: Dictionary = SpeciesRegistry.load_all_profiles()

	# 1) Real CharacterBody3D Stalking Common Chimpanzee (obstacle-steering + trimesh floor raycast!)
	var chimp_res := _spawn_styled_primate(profiles["common_chimpanzee"] as SpeciesProfile, "common_chimpanzee", false, false, 1.0, true)
	_stalker_ape = chimp_res["root"] as CharacterBody3D
	_stalker_rig = chimp_res["rig"] as ProceduralPrimateRig
	_stalker_eye_mats = chimp_res["eyes"] as Array[ShaderMaterial]
	_stalker_waypoints = [
		Vector3(trail_center_x(1.5) - 2.3, 0.0, 1.5),
		Vector3(trail_center_x(5.0) - 2.5, 0.0, 5.0),
		Vector3(trail_center_x(8.6) - 2.2, 0.0, 8.6),
		Vector3(trail_center_x(5.2) - 3.2, 0.0, 5.2),
	]
	var sp0: Vector3 = _stalker_waypoints[1]
	_stalker_ape.position = Vector3(sp0.x, sample_ground_height(sp0.x, sp0.z) + 0.05, sp0.z)

	# 2) Real CharacterBody3D Wading Marsh Bonobo (never clips beneath marsh bed or into viaduct piers!)
	var bonobo_res := _spawn_styled_primate(profiles["bonobo"] as SpeciesProfile, "bonobo", false, false, 1.0, true)
	_wader_ape = bonobo_res["root"] as CharacterBody3D
	_wader_rig = bonobo_res["rig"] as ProceduralPrimateRig
	_wader_waypoints = [
		Vector3(-4.2, 0.0, -7.2),
		Vector3(-5.8, 0.0, -9.4),
		Vector3(-4.0, 0.0, -11.4),
		Vector3(-2.6, 0.0, -8.8),
	]
	var wp0: Vector3 = _wader_waypoints[0]
	_wader_ape.position = Vector3(wp0.x, maxf(sample_ground_height(wp0.x, wp0.z), WATER_LEVEL_Y - 0.42), wp0.z)

	# 3) Overhead +14.5m Bough Highway White-Cheeked Gibbon
	var gibbon_res := _spawn_styled_primate(profiles["white_cheeked_gibbon"] as SpeciesProfile, "white_cheeked_gibbon", true, false, 1.0, false)
	_canopy_gibbon = gibbon_res["root"] as Node3D
	_canopy_gibbon_rig = gibbon_res["rig"] as ProceduralPrimateRig
	_canopy_gibbon.position = Vector3(-1.2, 14.35, 1.8)
	_canopy_gibbon.rotation.y = 0.25

	# 4) Distant 60m Northern Ridge Orangutan Silhouette
	var ridge_res := _spawn_styled_primate(profiles["bornean_orangutan"] as SpeciesProfile, "bornean_orangutan", true, false, 1.0, false)
	_ridge_ape = ridge_res["root"] as Node3D
	_ridge_ape.position = Vector3(-3.5, sample_ground_height(-3.5, -45.0), -45.0)

	# 5) Act III Thermal Comparison Pair on Clear Trail/Arch Clearing
	var tap_res := _spawn_styled_primate(profiles["tapanuli_orangutan"] as SpeciesProfile, "tapanuli_orangutan", false, false, 0.05, true)
	_tapanuli_mud_ape = tap_res["root"] as Node3D
	var tap_x: float = trail_center_x(-7.4) + 1.05
	_tapanuli_mud_ape.position = Vector3(tap_x, sample_ground_height(tap_x, -7.4), -7.4)
	_tapanuli_mud_ape.rotation.y = -0.25

	var mom_x: float = trail_center_x(-7.6) - 0.75
	var mom_res := _spawn_styled_primate(profiles["common_chimpanzee"] as SpeciesProfile, "common_chimpanzee", false, true, 1.0, false)
	_sanctuary_mother_ape = mom_res["root"] as Node3D
	_sanctuary_mother_ape.position = Vector3(mom_x, sample_ground_height(mom_x, -7.6) - 0.10, -7.6)
	_sanctuary_mother_ape.rotation = Vector3(0.24, 0.20, 0.0)

	var inf_res := _spawn_styled_primate(profiles["bonobo"] as SpeciesProfile, "bonobo", false, false, 1.0, false)
	_sanctuary_infant_ape = inf_res["root"] as Node3D
	_sanctuary_infant_ape.scale = Vector3.ONE * 0.46
	_sanctuary_infant_ape.position = Vector3(mom_x + 0.12, sample_ground_height(mom_x, -7.6) + 0.10, -7.30)
	_sanctuary_infant_ape.rotation = Vector3(-0.20, -2.7, 0.0)


func _spawn_styled_primate(profile: SpeciesProfile, species_id: String, is_alpha: bool, is_wounded: bool, t_mask: float, use_physics_body: bool) -> Dictionary:
	var root: Node3D = null
	if use_physics_body:
		var cb := CharacterBody3D.new()
		cb.collision_layer = 1
		cb.collision_mask = 1
		cb.floor_max_angle = deg_to_rad(52.0)
		cb.floor_snap_length = 0.25
		var cs := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = 0.34
		cap.height = maxf(0.95, profile.greybox_scale.y * 0.92)
		cs.shape = cap
		cs.position = Vector3(0.0, cap.height * 0.5, 0.0)
		cb.add_child(cs)
		root = cb
	else:
		root = Node3D.new()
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
				var gauze_coat := coat_mat.duplicate() as ShaderMaterial
				gauze_coat.set_shader_parameter("base_coat_color", Color(0.86, 0.83, 0.76))
				mi.material_override = gauze_coat
				_primate_coat_mats.append(gauze_coat)
			else:
				mi.material_override = coat_mat
	for ch: Node in node.get_children():
		_apply_primate_shaders_recursive(ch, coat_mat, coat_shader, t_mask, eye_list)


func _build_character_player_and_glb_rifle() -> void:
	# Real Jolt CharacterBody3D Player — respects all concrete walls, boulders, trunks, and closed tent walls!
	player_body = CharacterBody3D.new()
	player_body.name = "LookDevPlayerBody"
	player_body.collision_layer = 1
	player_body.collision_mask = 1
	player_body.floor_max_angle = deg_to_rad(50.0)
	player_body.floor_snap_length = 0.25

	var start_z: float = 15.8
	var start_x: float = trail_center_x(start_z)
	player_body.position = Vector3(start_x, sample_ground_height(start_x, start_z) + 0.05, start_z)
	add_child(player_body)

	player_col_shape = CapsuleShape3D.new()
	player_col_shape.radius = 0.36
	player_col_shape.height = 1.72
	player_col_node = CollisionShape3D.new()
	player_col_node.shape = player_col_shape
	player_col_node.position = Vector3(0.0, 0.86, 0.0)
	player_body.add_child(player_col_node)

	player_cam = Camera3D.new()
	player_cam.fov = 72.0
	player_cam.near = 0.05
	player_cam.far = 260.0
	player_cam.position = Vector3(0.0, 1.66, 0.0)
	player_cam.current = true
	player_body.add_child(player_cam)

	flashlight_spot = SpotLight3D.new()
	flashlight_spot.light_color = Color(0.96, 0.94, 0.86)
	flashlight_spot.light_energy = 4.6
	flashlight_spot.light_volumetric_fog_energy = 3.6
	flashlight_spot.spot_range = 32.0
	flashlight_spot.spot_angle = 24.0
	flashlight_spot.spot_attenuation = 1.25
	flashlight_spot.shadow_enabled = true
	flashlight_spot.position = Vector3(0.14, -0.10, -0.25)
	flashlight_spot.visible = false
	player_cam.add_child(flashlight_spot)

	# Hero 3,500-tri Blender `.glb` Tactical Marksman Rifle + Articulated Carbon-Glove Support Hand!
	viewmodel_root = Node3D.new()
	viewmodel_root.position = Vector3(0.22, -0.21, -0.38)
	player_cam.add_child(viewmodel_root)

	var lens_mat := StandardMaterial3D.new()
	lens_mat.albedo_color = Color(0.06, 0.24, 0.30)
	lens_mat.metallic = 0.92
	lens_mat.roughness = 0.06

	_instantiate_glb_with_materials_and_trimesh(
		viewmodel_root,
		"res://assets/models/lookdev/hero_tactical_rifle.glb",
		Vector3.ZERO,
		Vector3.ZERO,
		Vector3.ONE,
		{"stock": viewmodel_stock_mat, "glove": viewmodel_glove_mat, "lens": lens_mat, "*": viewmodel_metal_mat},
		false
	)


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
	_telemetry_label.text = "[1] Day  [2] Rain  [3] Golden Dusk  [4] Night+Flashlight  [5] Act III Thermal  |  [WASD] Jolt Walk  [C] Crouch  [L] Lamp  [B] Range  [LMB] Brush Shot"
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
	var sun_e: float = 1.95
	var amb_col := Color(0.14, 0.22, 0.17)
	var amb_e: float = 0.52
	var fog_col := Color(0.32, 0.44, 0.40)
	var fog_begin: float = 34.0
	var fog_end: float = 148.0
	var vfog_d: float = 0.0055
	var dapple_s: float = 0.46
	var rim_col := Color(0.91, 0.66, 0.34)
	var rim_str: float = 0.25
	var visor_col := Color(0.29, 0.86, 0.78, 0.78)
	var mode_title := "LOOK-DEV 50m v2 [1/5] — SUNLIT DAY (Scanned CC0 PBR + Blender .glb Kit + ALPHA_SCISSOR Leaf Shadows)"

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
			sky_mat.sky_top_color = Color(0.11, 0.32, 0.54)
			sky_mat.sky_horizon_color = Color(0.46, 0.60, 0.55)
			sky_mat.ground_horizon_color = Color(0.16, 0.24, 0.18)
			sky_mat.energy_multiplier = 1.0
			for bm: MeshInstance3D in _sunbeam_meshes:
				bm.visible = true

		PresetMode.HEAVY_RAIN:
			mode_title = "LOOK-DEV 50m v2 [2/5] — TROPICAL DOWNPOUR (Wet Scanned Mud/Concrete PBR & Slanted Rain)"
			_weather_wetness = 0.96
			_rain_particles.emitting = true
			sun_rot = Vector3(-55.0, 24.0, 0.0)
			sun_col = Color(0.64, 0.74, 0.82)
			sun_e = 0.78
			amb_col = Color(0.14, 0.20, 0.22)
			amb_e = 0.50
			fog_col = Color(0.20, 0.26, 0.28)
			fog_begin = 18.0
			fog_end = 92.0
			vfog_d = 0.014
			dapple_s = 0.10
			rim_col = Color(0.42, 0.64, 0.74)
			rim_str = 0.28
			visor_col = Color(0.90, 0.60, 0.17, 0.82)
			sky_mat.sky_top_color = Color(0.10, 0.14, 0.18)
			sky_mat.sky_horizon_color = Color(0.22, 0.27, 0.30)
			sky_mat.ground_horizon_color = Color(0.10, 0.14, 0.14)
			sky_mat.energy_multiplier = 0.62
			for bm: MeshInstance3D in _sunbeam_meshes:
				bm.visible = false

		PresetMode.GOLDEN_DUSK:
			mode_title = "LOOK-DEV 50m v2 [3/5] — GOLDEN DUSK (Alpha-Cutout Canopy Crown Silhouettes & Warm KPDH Rim)"
			_weather_wetness = 0.42
			sun_rot = Vector3(-16.0, 14.0, 0.0)
			sun_col = Color(1.0, 0.58, 0.26)
			sun_e = 1.65
			amb_col = Color(0.20, 0.16, 0.22)
			amb_e = 0.46
			fog_col = Color(0.58, 0.38, 0.24)
			fog_begin = 24.0
			fog_end = 115.0
			vfog_d = 0.011
			dapple_s = 0.38
			rim_col = Color(0.96, 0.62, 0.28)
			rim_str = 0.32
			visor_col = Color(0.90, 0.60, 0.17, 0.82)
			sky_mat.sky_top_color = Color(0.16, 0.12, 0.26)
			sky_mat.sky_horizon_color = Color(0.80, 0.42, 0.20)
			sky_mat.ground_horizon_color = Color(0.20, 0.14, 0.12)
			sky_mat.energy_multiplier = 0.88
			for bm: MeshInstance3D in _sunbeam_meshes:
				bm.visible = true

		PresetMode.BLACKOUT_NIGHT:
			mode_title = "LOOK-DEV 50m v2 [4/5] — BLACKOUT NIGHT (Volumetric Lamp, Tapetum Glint & Walkable Cloth Tent)"
			_weather_wetness = 0.55
			flashlight_spot.visible = true
			sun_rot = Vector3(-38.0, -28.0, 0.0)
			sun_col = Color(0.38, 0.52, 0.76)
			sun_e = 0.18
			amb_col = Color(0.08, 0.11, 0.15)
			amb_e = 0.26
			fog_col = Color(0.04, 0.06, 0.09)
			fog_begin = 22.0
			fog_end = 96.0
			vfog_d = 0.014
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
			mode_title = "LOOK-DEV 50m v2 [5/5] — ACT III THERMAL OPTICS (Tapanuli Cold-Mud Camo vs Sanctuary Mother/Infant)"
			sun_e = 0.35
			sun_col = Color(0.35, 0.50, 0.85)
			amb_col = Color(0.06, 0.10, 0.22)
			amb_e = 0.55
			fog_col = Color(0.035, 0.065, 0.16)
			fog_begin = 28.0
			fog_end = 110.0
			vfog_d = 0.006
			dapple_s = 0.0
			visor_col = Color(0.78, 0.20, 0.17, 0.90)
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
	env.fog_depth_begin = fog_begin
	env.fog_depth_end = fog_end
	if env.volumetric_fog_enabled:
		env.volumetric_fog_density = vfog_d
		env.volumetric_fog_albedo = fog_col.lightened(0.20)

	var sun_forward: Vector3 = -sun_light.global_transform.basis.z
	var t_flag: float = 1.0 if _thermal_active else 0.0
	for mat: ShaderMaterial in [terrain_mat, grass_mat, ruin_mat, rebar_mat, basalt_mat, bark_mat, tent_cloth_mat, canopy_leaf_mat, fern_mat, vine_mat, water_mat]:
		mat.set_shader_parameter("weather_wetness", _weather_wetness)
		mat.set_shader_parameter("thermal_mode", t_flag)

	terrain_mat.set_shader_parameter("sun_dir_world", sun_forward)
	terrain_mat.set_shader_parameter("dapple_strength", dapple_s)
	grass_mat.set_shader_parameter("sun_dir_world", sun_forward)
	grass_mat.set_shader_parameter("dapple_strength", dapple_s * 0.85)
	grass_mat.set_shader_parameter("wind_strength", 0.56 if mode == PresetMode.HEAVY_RAIN else 0.34)
	ruin_mat.set_shader_parameter("dapple_strength", dapple_s * 0.80)
	basalt_mat.set_shader_parameter("dapple_strength", dapple_s * 0.80)
	for bmat: ShaderMaterial in [canopy_leaf_mat, fern_mat, vine_mat]:
		bmat.set_shader_parameter("sun_dir_world", sun_forward)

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
				player_col_shape.height = 1.02 if _crouched else 1.72
				player_col_node.position.y = player_col_shape.height * 0.5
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
	q.exclude = [player_body.get_rid()]
	var hit: Dictionary = space.intersect_ray(q)
	if not hit.is_empty():
		hit_pt = hit["position"]
	_blast_wake = Vector4(hit_pt.x, hit_pt.y, hit_pt.z, 2.85)
	_blast_timer = 0.55
	_leaf_shred_particles.global_position = hit_pt + Vector3(0.0, 0.85, 0.0)
	_leaf_shred_particles.restart()
	_leaf_shred_particles.emitting = true


func _physics_process(delta: float) -> void:
	if not _capture_active:
		_physics_step_player(delta)
		_physics_step_primate(_stalker_ape, _stalker_rig, _stalker_waypoints, true, delta)
		_physics_step_primate(_wader_ape, _wader_rig, _wader_waypoints, false, delta)


func _physics_step_player(delta: float) -> void:
	player_body.rotation.y = _yaw
	player_cam.rotation.x = _pitch

	if not player_body.is_on_floor():
		player_body.velocity.y -= GRAVITY * delta
	elif Input.is_key_pressed(KEY_SPACE):
		player_body.velocity.y = 6.2

	var inp := Vector2.ZERO
	if Input.is_key_pressed(KEY_W):
		inp.y -= 1.0
	if Input.is_key_pressed(KEY_S):
		inp.y += 1.0
	if Input.is_key_pressed(KEY_A):
		inp.x -= 1.0
	if Input.is_key_pressed(KEY_D):
		inp.x += 1.0

	var speed: float = 2.6 if _crouched else (6.4 if Input.is_key_pressed(KEY_SHIFT) else 4.4)
	if inp.length_squared() > 0.01:
		inp = inp.normalized()
		var move_dir: Vector3 = (player_body.global_transform.basis * Vector3(inp.x, 0.0, inp.y)).normalized()
		player_body.velocity.x = move_dir.x * speed
		player_body.velocity.z = move_dir.z * speed
	else:
		player_body.velocity.x = move_toward(player_body.velocity.x, 0.0, 24.0 * delta)
		player_body.velocity.z = move_toward(player_body.velocity.z, 0.0, 24.0 * delta)

	player_body.move_and_slide()
	player_body.global_position.x = clampf(player_body.global_position.x, -25.0, 25.0)
	player_body.global_position.z = clampf(player_body.global_position.z, -26.0, 24.0)

	var target_cam_y: float = 0.92 if _crouched else 1.66
	player_cam.position.y = lerpf(player_cam.position.y, target_cam_y, clampf(delta * 10.0, 0.0, 1.0))
	tent_cloth_mat.set_shader_parameter("player_world_pos", player_body.global_position)


func _physics_step_primate(ape: CharacterBody3D, rig: ProceduralPrimateRig, waypoints: Array[Vector3], is_stalker: bool, delta: float) -> void:
	if ape == null or rig == null or waypoints.is_empty():
		return
	var idx: int = _stalker_wp_idx if is_stalker else _wader_wp_idx
	var wp: Vector3 = waypoints[idx]
	var to_wp := Vector3(wp.x - ape.global_position.x, 0.0, wp.z - ape.global_position.z)
	if to_wp.length() < 0.75:
		idx = (idx + 1) % waypoints.size()
		if is_stalker:
			_stalker_wp_idx = idx
		else:
			_wader_wp_idx = idx
		wp = waypoints[idx]
		to_wp = Vector3(wp.x - ape.global_position.x, 0.0, wp.z - ape.global_position.z)

	var desired_dir: Vector3 = to_wp.normalized() if to_wp.length_squared() > 0.001 else -ape.global_transform.basis.z

	# Multi-angle Jolt obstacle raycasts so primates steer cleanly around piers, boulders, walls & trunks!
	var space := get_world_3d().direct_space_state
	var eye_o: Vector3 = ape.global_position + Vector3(0.0, 0.65, 0.0)
	var q_fwd := PhysicsRayQueryParameters3D.create(eye_o, eye_o + desired_dir * 2.1, 1)
	q_fwd.exclude = [ape.get_rid()]
	var h_fwd: Dictionary = space.intersect_ray(q_fwd)
	if not h_fwd.is_empty() and not str((h_fwd["collider"] as Node).name).contains("Terrain"):
		var left_d: Vector3 = desired_dir.rotated(Vector3.UP, deg_to_rad(46.0))
		var right_d: Vector3 = desired_dir.rotated(Vector3.UP, deg_to_rad(-46.0))
		var ql := PhysicsRayQueryParameters3D.create(eye_o, eye_o + left_d * 2.2, 1)
		ql.exclude = [ape.get_rid()]
		desired_dir = left_d if space.intersect_ray(ql).is_empty() else right_d

	var move_spd: float = 1.95 if is_stalker else 1.25
	ape.velocity.x = desired_dir.x * move_spd
	ape.velocity.z = desired_dir.z * move_spd
	if not ape.is_on_floor():
		ape.velocity.y -= GRAVITY * delta
	ape.move_and_slide()

	# Downward trimesh physics raycast guarantees feet NEVER sink below terrain triangles or submerged slabs!
	var q_floor := PhysicsRayQueryParameters3D.create(ape.global_position + Vector3(0.0, 1.8, 0.0), ape.global_position + Vector3(0.0, -4.0, 0.0), 1)
	q_floor.exclude = [ape.get_rid()]
	var h_floor: Dictionary = space.intersect_ray(q_floor)
	if not h_floor.is_empty():
		var floor_y: float = (h_floor["position"] as Vector3).y
		if ape.global_position.y < floor_y:
			ape.global_position.y = floor_y
			if ape.velocity.y < 0.0:
				ape.velocity.y = 0.0

	if Vector2(ape.velocity.x, ape.velocity.z).length_squared() > 0.04:
		var tyaw: float = atan2(-ape.velocity.x, -ape.velocity.z)
		ape.rotation.y = lerp_angle(ape.rotation.y, tyaw, clampf(delta * 8.0, 0.0, 1.0))
	rig.animate_procedural("move_ground", delta)


func _process(delta: float) -> void:
	_sim_time += delta
	_rain_particles.global_position = player_body.global_position + Vector3(0.0, 13.0, 0.0)

	if _binoculars_active and not _capture_active:
		var space := get_world_3d().direct_space_state
		var q := PhysicsRayQueryParameters3D.create(player_cam.global_position, player_cam.global_position - player_cam.global_transform.basis.z * 160.0)
		q.exclude = [player_body.get_rid()]
		var hit: Dictionary = space.intersect_ray(q)
		var dist_m: float = player_cam.global_position.distance_to(hit["position"]) if not hit.is_empty() else 160.0
		_rangefinder_label.text = "[ RANGE: %.1f m ]" % dist_m

	_update_canopy_lights_and_wakes(delta)

	if _capture_active:
		_tick_capture_pipeline()


func _update_canopy_lights_and_wakes(delta: float) -> void:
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
	canopy_leaf_mat.set_shader_parameter("shudder_origin", _shudder_pos)
	canopy_leaf_mat.set_shader_parameter("shudder_amp", _shudder_amp)

	if _camp_work_lamp != null:
		_camp_work_lamp.light_energy = 2.45 + sin(_sim_time * 17.0) * 0.14 + cos(_sim_time * 29.0) * 0.08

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

	if _blast_timer > 0.0:
		_blast_timer -= delta
	else:
		_blast_wake.w = 0.0

	var wakes := PackedVector4Array()
	wakes.resize(8)
	for i: int in range(8):
		wakes[i] = Vector4.ZERO
	if player_body != null:
		wakes[0] = Vector4(player_body.global_position.x, player_body.global_position.y, player_body.global_position.z, 1.55)
	if _stalker_ape != null:
		wakes[1] = Vector4(_stalker_ape.global_position.x, _stalker_ape.global_position.y, _stalker_ape.global_position.z, 1.95)
	if _wader_ape != null:
		wakes[2] = Vector4(_wader_ape.global_position.x, _wader_ape.global_position.y, _wader_ape.global_position.z, 1.80)
	wakes[3] = _blast_wake

	grass_mat.set_shader_parameter("entity_wakes", wakes)
	fern_mat.set_shader_parameter("entity_wakes", wakes)
	vine_mat.set_shader_parameter("entity_wakes", wakes)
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
	_capture_wait_frames = 16
	viewmodel_root.visible = true
	player_cam.fov = 72.0

	match idx:
		0:
			# Shot 1: Sunlit Day — Scanned Mud/Litter Trail, Welded Viaduct Piers/Girders, Alpha Leaf Canopy & Hero .glb Rifle
			apply_preset(PresetMode.SUNLIT_DAY)
			_place_camera(Vector3(trail_center_x(5.8), sample_ground_height(trail_center_x(5.8), 5.8) + 1.66, 5.8), Vector3(-2.4, 2.2, -10.4))
		1:
			# Shot 2: Eye-Level Crouched Submersion INSIDE ALPHA_SCISSOR Serrated Sawgrass watching Stalking Chimp
			apply_preset(PresetMode.SUNLIT_DAY)
			_stalker_ape.position = Vector3(-0.2, sample_ground_height(-0.2, 4.6), 4.6)
			_stalker_ape.rotation.y = 0.15
			var gx: float = 0.35
			var gz: float = 10.2
			_place_camera(Vector3(gx, sample_ground_height(gx, gz) + 0.92, gz), Vector3(-0.2, sample_ground_height(-0.2, 4.6) + 0.95, 4.6))
		2:
			# Shot 3: Tropical Downpour — Wet Scanned Concrete/Mud/Gunmetal PBR, Planar Basalt Boulders & Slanted Rain
			apply_preset(PresetMode.HEAVY_RAIN)
			_rain_particles.global_position = Vector3(0.5, 13.0, 2.5)
			_place_camera(Vector3(trail_center_x(4.8), sample_ground_height(trail_center_x(4.8), 4.8) + 1.62, 4.8), Vector3(-3.4, 1.8, -10.2))
		3:
			# Shot 4: Golden Dusk + Looking Up at Welded Buttress Trees, ALPHA_SCISSOR Canopy Leaf Crowns & Liana Vines
			apply_preset(PresetMode.GOLDEN_DUSK)
			_canopy_gibbon.position = Vector3(0.4, 14.4, 1.1)
			_trigger_overhead_branch_landing()
			_place_camera(Vector3(trail_center_x(10.8), sample_ground_height(trail_center_x(10.8), 10.8) + 1.66, 10.8), Vector3(-0.6, 9.5, -5.2))
		4:
			# Shot 5: Blackout Night & Draped Cloth Tent Showcase — Warm Lantern Translucent Canvas + Open Walk-In Entrance + Cryo Glow
			apply_preset(PresetMode.BLACKOUT_NIGHT)
			_stalker_ape.position = Vector3(3.1, sample_ground_height(3.1, 10.8), 10.8)
			var cam_p := Vector3(1.5, sample_ground_height(1.5, 16.4) + 1.64, 16.4)
			_stalker_ape.look_at_from_position(_stalker_ape.position, Vector3(cam_p.x, _stalker_ape.position.y, cam_p.z), Vector3.UP)
			_place_camera(cam_p, Vector3(5.2, sample_ground_height(6.6, 15.2) + 1.05, 13.8))
		5:
			# Shot 6: Act III Thermal Optics — Mud-Coated Tapanuli Camo vs Huddled Sanctuary Mother & Infant
			apply_preset(PresetMode.ACT3_THERMAL)
			var tx: float = trail_center_x(-3.2)
			_place_camera(Vector3(tx, sample_ground_height(tx, -3.2) + 1.48, -3.2), Vector3(trail_center_x(-7.5) + 0.15, sample_ground_height(tx, -7.5) + 0.65, -7.5))


func _place_camera(cam_world_pos: Vector3, look_target: Vector3) -> void:
	player_body.global_position = Vector3(cam_world_pos.x, sample_ground_height(cam_world_pos.x, cam_world_pos.z), cam_world_pos.z)
	player_body.rotation = Vector3.ZERO
	player_cam.global_position = cam_world_pos
	player_cam.look_at(look_target, Vector3.UP)


func _tick_capture_pipeline() -> void:
	_capture_wait_frames -= 1
	if _capture_wait_frames > 0:
		return

	var names: Array[String] = [
		"lookdev_v2_01_sunlit_day_pbr_glb_and_alpha_leaves.png",
		"lookdev_v2_02_eyelevel_crouch_serrated_grass_wake.png",
		"lookdev_v2_03_tropical_rainstorm_wet_scanned_pbr.png",
		"lookdev_v2_04_golden_dusk_alpha_canopy_crowns.png",
		"lookdev_v2_05_night_draped_cloth_tent_and_flashlight.png",
		"lookdev_v2_06_act3_thermal_mud_camo_vs_huddle.png",
	]
	var img: Image = get_viewport().get_texture().get_image()
	if img != null:
		var out_path: String = _capture_dir.path_join(names[_capture_step])
		img.save_png(out_path)
		print("SAVED_LOOKDEV_V2_FRAME: ", out_path)

	if _capture_step + 1 < names.size():
		_stage_capture_shot(_capture_step + 1)
	else:
		print("LOOKDEV_V2_CAPTURE_COMPLETE")
		get_tree().quit(0)
