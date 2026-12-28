class_name AmbientTropicalLife
extends Node3D

## Pelagus 2.0 Passive Non-Combat Tropical Micro-Life System (Locked Decision #4):
## 1) Flocking Canopy Tropical Birds / Macaws that circle rainforest clearings & FLUSH skyward when gunshots echo!
## 2) Shimmering Coral Lagoon Reef-Fish schools darting through shallow turquoise Crescent Bay & Sandbar waters.
## 3) Nighttime Rainforest Fireflies (dusk/night) + Faint Bioluminescent Cave Fungus clusters inside deep caves.

const BIRD_FLOCK_ANCHORS: Array[Vector3] = [
	Vector3(-28.0, 24.0, 355.0),  # S1 Crescent Lagoon Palm Canopy
	Vector3(82.0, 26.0, 375.0),   # S1 East Headland
	Vector3(-195.0, 25.0, 88.0),  # S2 Hydro-Dam Reservoir Figs
	Vector3(165.0, 34.0, -18.0),  # S3 Banyan Cathedral Valley
	Vector3(296.0, 38.0, -58.0),  # S3 36m Waterfall Mist Gorge
	Vector3(865.0, 25.0, 595.0),  # SE Offshore Reef Islet Palms
	Vector3(-55.0, 56.0, -195.0), # S4 Cloud-Bamboo Ridge
]
const BIRDS_PER_FLOCK: int = 6
const FISH_COUNT: int = 64

var _bird_mm: MultiMesh = null
var _fish_mm: MultiMesh = null
var _fireflies: CPUParticles3D = null
var _flock_flush_timers: Array[float] = []
var _flock_flush_dirs: Array[Vector3] = []
var _fish_homes: Array[Vector3] = []
var _anim_time: float = 0.0
var _is_headless: bool = false


func _ready() -> void:
	name = "AmbientTropicalLife"
	_is_headless = DisplayServer.get_name().to_lower().contains("headless")
	_flock_flush_timers.resize(BIRD_FLOCK_ANCHORS.size())
	_flock_flush_dirs.resize(BIRD_FLOCK_ANCHORS.size())
	for i: int in range(BIRD_FLOCK_ANCHORS.size()):
		_flock_flush_timers[i] = 0.0
		_flock_flush_dirs[i] = Vector3(0.3, 1.0, -0.3).normalized()

	if has_node("/root/EventBus") and get_node("/root/EventBus").has_signal("audio_cue_requested"):
		get_node("/root/EventBus").audio_cue_requested.connect(_on_audio_cue_requested)

	_build_cave_bioluminescent_fungus()
	if _is_headless:
		return
	_build_canopy_bird_flocks()
	_build_lagoon_reef_fish()
	_build_nighttime_fireflies()


func _on_audio_cue_requested(cue_id: String, world_pos: Vector3, loudness: float) -> void:
	var is_gunshot_or_blast := cue_id in ["rifle_shot", "shotgun_blast", "grenade_explosion", "wp_ignite", "flare_pop", "supply_pod_boom"]
	if not is_gunshot_or_blast and loudness < 0.72:
		return
	for i: int in range(BIRD_FLOCK_ANCHORS.size()):
		var anchor := BIRD_FLOCK_ANCHORS[i]
		if anchor.distance_to(world_pos) <= 180.0:
			_flock_flush_timers[i] = 7.5
			var away := (anchor - world_pos)
			away.y = 0.0
			away = away.normalized() if away.length_squared() > 0.01 else Vector3(0.6, 0.0, -0.8)
			_flock_flush_dirs[i] = (away + Vector3(0.0, 0.85, 0.0)).normalized()


func get_flushed_flock_count() -> int:
	var c: int = 0
	for t: float in _flock_flush_timers:
		if t > 0.0:
			c += 1
	return c


func _build_canopy_bird_flocks() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Swept V-wing tropical macaw silhouette (scarlet body + sunlit gold/emerald wingtips)
	var body_c := Color(0.86, 0.22, 0.16)
	var wing_c := Color(0.18, 0.68, 0.52)
	var nrm := Vector3.UP
	# Left & right swept wings + tail streamer
	for tri: Array in [
		[Vector3(0.0, 0.04, -0.24), Vector3(-0.56, 0.12, 0.10), Vector3(0.0, 0.0, 0.18), wing_c],
		[Vector3(0.0, 0.04, -0.24), Vector3(0.0, 0.0, 0.18), Vector3(0.56, 0.12, 0.10), wing_c],
		[Vector3(0.0, 0.06, -0.32), Vector3(-0.09, 0.0, 0.14), Vector3(0.09, 0.0, 0.14), body_c],
		[Vector3(0.0, 0.02, 0.14), Vector3(-0.06, 0.0, 0.46), Vector3(0.06, 0.0, 0.46), body_c],
	]:
		st.set_normal(nrm); st.set_color(tri[3]); st.add_vertex(tri[0])
		st.set_normal(nrm); st.set_color(tri[3]); st.add_vertex(tri[1])
		st.set_normal(nrm); st.set_color(tri[3]); st.add_vertex(tri[2])
	var bird_mesh := st.commit()
	var b_mat := StandardMaterial3D.new()
	b_mat.vertex_color_use_as_albedo = true
	b_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	b_mat.roughness = 0.65
	bird_mesh.surface_set_material(0, b_mat)

	_bird_mm = MultiMesh.new()
	_bird_mm.transform_format = MultiMesh.TRANSFORM_3D
	_bird_mm.mesh = bird_mesh
	_bird_mm.instance_count = BIRD_FLOCK_ANCHORS.size() * BIRDS_PER_FLOCK
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "CanopyBirdFlocksMM"
	mmi.multimesh = _bird_mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = 420.0
	add_child(mmi)


func _build_lagoon_reef_fish() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var fc := Color(0.22, 0.82, 0.86)
	var tc := Color(0.92, 0.78, 0.24)
	for tri: Array in [
		[Vector3(0.0, 0.0, -0.22), Vector3(-0.07, 0.0, 0.08), Vector3(0.07, 0.0, 0.08), fc],
		[Vector3(0.0, 0.0, 0.08), Vector3(-0.06, 0.0, 0.22), Vector3(0.06, 0.0, 0.22), tc],
	]:
		st.set_normal(Vector3.UP); st.set_color(tri[3]); st.add_vertex(tri[0])
		st.set_normal(Vector3.UP); st.set_color(tri[3]); st.add_vertex(tri[1])
		st.set_normal(Vector3.UP); st.set_color(tri[3]); st.add_vertex(tri[2])
	var fish_mesh := st.commit()
	var f_mat := StandardMaterial3D.new()
	f_mat.vertex_color_use_as_albedo = true
	f_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	f_mat.roughness = 0.25
	fish_mesh.surface_set_material(0, f_mat)

	var rng := RandomNumberGenerator.new()
	rng.seed = 20270105
	_fish_homes.clear()
	# Populate shallow Crescent Coral Lagoon & SE Sandbar Causeway waters!
	var attempts: int = 0
	while _fish_homes.size() < FISH_COUNT and attempts < 450:
		attempts += 1
		var fx: float = rng.randf_range(-210.0, 760.0)
		var fz: float = rng.randf_range(430.0, 610.0)
		var gh: float = PelagusIslandBuilder.sample_height(fx, fz)
		if gh < -0.35 and gh > -2.35:
			_fish_homes.append(Vector3(fx, maxf(gh + 0.28, -0.48), fz))

	if _fish_homes.is_empty():
		return
	_fish_mm = MultiMesh.new()
	_fish_mm.transform_format = MultiMesh.TRANSFORM_3D
	_fish_mm.mesh = fish_mesh
	_fish_mm.instance_count = _fish_homes.size()
	var fmmi := MultiMeshInstance3D.new()
	fmmi.name = "LagoonReefFishMM"
	fmmi.multimesh = _fish_mm
	fmmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fmmi.visibility_range_end = 95.0
	add_child(fmmi)


func _build_nighttime_fireflies() -> void:
	_fireflies = CPUParticles3D.new()
	_fireflies.name = "NightJungleFireflies"
	_fireflies.amount = 46
	_fireflies.lifetime = 4.6
	_fireflies.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_fireflies.emission_box_extents = Vector3(18.0, 2.6, 18.0)
	_fireflies.gravity = Vector3(0.0, 0.04, 0.0)
	_fireflies.initial_velocity_min = 0.15
	_fireflies.initial_velocity_max = 0.45
	_fireflies.emitting = false
	var fq := QuadMesh.new()
	fq.size = Vector2(0.055, 0.055)
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	fm.albedo_color = Color(0.72, 0.96, 0.28, 0.82)
	fq.material = fm
	_fireflies.mesh = fq
	add_child(_fireflies)


func _build_cave_bioluminescent_fungus() -> void:
	var fungus_root := Node3D.new()
	fungus_root.name = "BiolumCaveFungus"
	add_child(fungus_root)

	var f_mat := StandardMaterial3D.new()
	f_mat.albedo_color = Color(0.16, 0.78, 0.66)
	f_mat.emission_enabled = true
	f_mat.emission = Color(0.14, 0.82, 0.68)
	f_mat.emission_energy_multiplier = 1.45

	var cave_spots: Array[Vector3] = [
		Vector3(203.5, PelagusIslandBuilder.sample_height(210.0, -55.0) + 0.35, -62.0),
		Vector3(216.2, PelagusIslandBuilder.sample_height(210.0, -55.0) + 0.55, -66.5),
		Vector3(-9.8, PelagusIslandBuilder.sample_height(0.0, -475.0) + 0.40, -483.0),
		Vector3(9.4, PelagusIslandBuilder.sample_height(0.0, -475.0) + 0.45, -485.0),
	]
	for sp: Vector3 in cave_spots:
		var cluster := Node3D.new()
		cluster.position = sp
		for k: int in range(4):
			var cap := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.08 + float(k % 2) * 0.05
			cyl.bottom_radius = 0.14 + float(k % 2) * 0.06
			cyl.height = 0.05
			cyl.material = f_mat
			cap.mesh = cyl
			cap.position = Vector3(cos(float(k) * 1.7) * 0.28, float(k) * 0.11, sin(float(k) * 1.7) * 0.28)
			cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			cluster.add_child(cap)
		fungus_root.add_child(cluster)


func _process(delta: float) -> void:
	for fi: int in range(_flock_flush_timers.size()):
		if _flock_flush_timers[fi] > 0.0:
			_flock_flush_timers[fi] = maxf(0.0, _flock_flush_timers[fi] - delta)

	if _is_headless:
		return
	_anim_time += delta

	if _bird_mm != null:
		var idx: int = 0
		for f_i: int in range(BIRD_FLOCK_ANCHORS.size()):
			var base := BIRD_FLOCK_ANCHORS[f_i]
			var flush_rem := _flock_flush_timers[f_i]
			var flush_prog := clampf(1.0 - flush_rem / 7.5, 0.0, 1.0) if flush_rem > 0.0 else 0.0
			var flush_offset := _flock_flush_dirs[f_i] * (sin(flush_prog * PI) * 44.0) if flush_rem > 0.0 else Vector3.ZERO
			var spd := 1.85 if flush_rem > 0.0 else 0.58
			for b_i: int in range(BIRDS_PER_FLOCK):
				var ph := _anim_time * spd + float(b_i) * (TAU / float(BIRDS_PER_FLOCK)) + float(f_i) * 1.1
				var rad := (11.0 + float(b_i % 3) * 3.5) * (1.35 if flush_rem > 0.0 else 1.0)
				var pos := base + flush_offset + Vector3(cos(ph) * rad, sin(ph * 2.1 + float(b_i)) * 1.6, sin(ph) * rad)
				var tangent := Vector3(-sin(ph), 0.0, cos(ph)).normalized()
				var yaw := atan2(-tangent.x, -tangent.z)
				var flap := sin(_anim_time * (14.0 if flush_rem > 0.0 else 7.5) + float(b_i) * 1.4) * 0.28
				var basis := Basis.from_euler(Vector3(0.0, yaw, flap))
				_bird_mm.set_instance_transform(idx, Transform3D(basis, pos))
				idx += 1

	if _fish_mm != null:
		for i: int in range(_fish_homes.size()):
			var h := _fish_homes[i]
			var ph := _anim_time * 1.25 + float(i) * 0.73
			var pos := h + Vector3(cos(ph) * 2.8, sin(ph * 1.7) * 0.06, sin(ph * 2.0) * 1.6)
			var vel := Vector3(-sin(ph) * 2.8, 0.0, cos(ph * 2.0) * 3.2).normalized()
			var basis := Basis(Vector3.UP, atan2(-vel.x, -vel.z))
			_fish_mm.set_instance_transform(i, Transform3D(basis, pos))

	if _fireflies != null and get_viewport() != null:
		var cam := get_viewport().get_camera_3d()
		var day_f := GameState.get_daylight_factor() if has_node("/root/GameState") else 0.8
		var sec := PelagusIslandBuilder.get_biome_at_position(cam.global_position) if cam != null else 1
		var show_ff := cam != null and day_f < 0.42 and sec <= 3
		_fireflies.emitting = show_ff
		_fireflies.visible = show_ff
		if show_ff:
			_fireflies.global_position = cam.global_position + Vector3(0.0, 0.8, 0.0)
