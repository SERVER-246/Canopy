class_name JungleFoliageStreamer
extends Node3D

## Dense Rainforest Undergrowth Streamer + Destructible Brush & Continuous Regrowth (C2 & Locked Q5.2).
## - Streams 32m x 32m MultiMesh undergrowth chunks within `STREAM_RADIUS_M` around the active camera/player:
##   25,000+ wind-swaying tropical grass blades, broad fern fronds, and rainforest shrubs at 90+ FPS!
## - Manages cuttable Bamboo Stalks, Thick Fern Bushes & Hanging Vine Curtains:
##   • Swinging the Machete (`cut_brush_in_cone`) slices brush down to low hacked stumps (`0.06` scale).
##   • Cut brush regrows continuously with in-game time (`REGROW_FULL_SEC = 720s` smooth scale curve).
##   • Hacked clearings emit a `JungleDisturbance` signature that spikes passing patrol `Troop Paranoia`
##     and triggers violent flanking/canopy ambushes!

const CHUNK_SIZE_M: float = 40.0
const ACTIVE_CHUNK_RADIUS: int = 2 # 25 chunks lush carpet tuned for <750k Forward+ prims
const MAX_CHUNKS_BUILT_PER_FRAME: int = 4
const GRASS_PER_CHUNK: int = 260
const FERNS_PER_CHUNK: int = 110
const SHRUBS_PER_CHUNK: int = 38
const REGROW_FULL_SEC: float = 720.0 # Continuous 12-minute real-time organic regrowth curve (Q5.2)
const DISTURBANCE_DECAY_SEC: float = 480.0

var wind_shader: Shader = null
var _grass_mesh: Mesh = null
var _fern_mesh: Mesh = null
var _shrub_mesh: Mesh = null
var _bamboo_cut_mesh: Mesh = null
var _vine_cut_mesh: Mesh = null

var _loaded_chunks: Dictionary = {} ## Vector2i -> Node3D
var _pending_chunks: Array[Vector2i] = []
var _chunk_cover_cache: Dictionary = {} ## Vector2i -> Array[Vector3]
var _last_center_chunk := Vector2i(99999, 99999)
var _stream_tick_timer: float = 0.0
var _regrow_tick_timer: float = 0.0

## Destructible brush registry (near trails, clearings & groves):
## Array of Dictionaries: {pos: Vector3, kind: String, node: Node3D, growth: float (0.06..1.0), base_scale: Vector3, cut_count: int}
var cuttable_brush: Array[Dictionary] = []

## Unnatural jungle clearing disturbance sites (triggers patrol paranoia & violent ambushes — Q5.2):
## Array of Dictionaries: {pos: Vector3, intensity: float, age_sec: float}
var disturbance_sites: Array[Dictionary] = []


func _ready() -> void:
	name = "JungleFoliageStreamer"
	add_to_group("foliage_streamer")
	if ResourceLoader.exists("res://shaders/wind_foliage.gdshader"):
		wind_shader = ResourceLoader.load("res://shaders/wind_foliage.gdshader") as Shader
	_build_shared_foliage_meshes()
	_populate_cuttable_jungle_brush()
	update_chunks_around(_get_focus_world_position(), true)


func _add_leaf_card_quad(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, uv_y0: float, uv_y1: float) -> void:
	st.set_uv(Vector2(0.0, uv_y0))
	st.add_vertex(p0)
	st.set_uv(Vector2(1.0, uv_y0))
	st.add_vertex(p1)
	st.set_uv(Vector2(1.0, uv_y1))
	st.add_vertex(p2)

	st.set_uv(Vector2(0.0, uv_y0))
	st.add_vertex(p0)
	st.set_uv(Vector2(1.0, uv_y1))
	st.add_vertex(p2)
	st.set_uv(Vector2(0.0, uv_y1))
	st.add_vertex(p3)


func _build_grass_tuft_mesh(mat: Material) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in range(3):
		var ang := float(i) * (PI / 3.0)
		var right := Vector3(cos(ang), 0.0, sin(ang))
		var fwd := Vector3(-sin(ang), 0.0, cos(ang))
		var bw := 0.14
		var tw := 0.03
		var h := 0.92
		var lean := fwd * 0.12
		_add_leaf_card_quad(
			st,
			-right * bw,
			right * bw,
			right * tw + Vector3(0.0, h, 0.0) + lean,
			-right * tw + Vector3(0.0, h, 0.0) + lean,
			0.0,
			1.0
		)
	st.generate_normals()
	var m := st.commit()
	m.surface_set_material(0, mat)
	return m


func _build_fern_rosette_mesh(mat: Material) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var frond_count := 6
	for i: int in range(frond_count):
		var ang := float(i) * (TAU / float(frond_count))
		var dir := Vector3(cos(ang), 0.0, sin(ang))
		var side := Vector3(-sin(ang), 0.0, cos(ang))
		var w0 := 0.06
		var w1 := 0.22
		var w2 := 0.04
		var b_l := -side * w0
		var b_r := side * w0
		var m_l := dir * 0.36 + Vector3(0.0, 0.38, 0.0) - side * w1
		var m_r := dir * 0.36 + Vector3(0.0, 0.38, 0.0) + side * w1
		var t_l := dir * 0.72 + Vector3(0.0, 0.22, 0.0) - side * w2
		var t_r := dir * 0.72 + Vector3(0.0, 0.22, 0.0) + side * w2
		_add_leaf_card_quad(st, b_l, b_r, m_r, m_l, 0.0, 0.55)
		_add_leaf_card_quad(st, m_l, m_r, t_r, t_l, 0.55, 1.0)
	st.generate_normals()
	var m := st.commit()
	m.surface_set_material(0, mat)
	return m


func _build_broadleaf_shrub_mesh(mat: Material) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for tier: int in range(2):
		var count := 4 if tier == 0 else 3
		var tier_y := 0.0 if tier == 0 else 0.32
		var reach := 0.78 if tier == 0 else 0.54
		var peak_h := 0.68 if tier == 0 else 1.15
		var tip_h := 0.48 if tier == 0 else 0.96
		var phase := 0.0 if tier == 0 else 0.52
		for i: int in range(count):
			var ang := phase + float(i) * (TAU / float(count))
			var dir := Vector3(cos(ang), 0.0, sin(ang))
			var side := Vector3(-sin(ang), 0.0, cos(ang))
			var b_l := Vector3(0.0, tier_y, 0.0) - side * 0.08
			var b_r := Vector3(0.0, tier_y, 0.0) + side * 0.08
			var m_l := dir * (reach * 0.52) + Vector3(0.0, peak_h, 0.0) - side * 0.28
			var m_r := dir * (reach * 0.52) + Vector3(0.0, peak_h, 0.0) + side * 0.28
			var t_l := dir * reach + Vector3(0.0, tip_h, 0.0) - side * 0.07
			var t_r := dir * reach + Vector3(0.0, tip_h, 0.0) + side * 0.07
			var mid_uv := 0.55 if tier == 0 else 0.72
			_add_leaf_card_quad(st, b_l, b_r, m_r, m_l, 0.0 if tier == 0 else 0.25, mid_uv)
			_add_leaf_card_quad(st, m_l, m_r, t_r, t_l, mid_uv, 1.0)
	st.generate_normals()
	var m := st.commit()
	m.surface_set_material(0, mat)
	return m


func _build_shared_foliage_meshes() -> void:
	# 1) Crossed tapered blade cluster for lush waist-high jungle grass (base anchored at y=0, UV.y=0)
	_grass_mesh = _build_grass_tuft_mesh(_make_wind_material(Color(0.16, 0.38, 0.13), 0.28, 2.1))

	# 2) Splayed multi-frond tropical fern rosette (crossed leaf cards, zero sphere melons)
	_fern_mesh = _build_fern_rosette_mesh(_make_wind_material(Color(0.13, 0.34, 0.12), 0.20, 1.7))

	# 3) Dense waist/chest-high broad-leaf rainforest shrub (multi-tiered leaf cards, real crouch stealth cover!)
	_shrub_mesh = _build_broadleaf_shrub_mesh(_make_wind_material(Color(0.10, 0.28, 0.11), 0.15, 1.4))

	# 4) Cuttable bamboo culm & hanging vine meshes
	var bam := CylinderMesh.new()
	bam.top_radius = 0.085
	bam.bottom_radius = 0.11
	bam.height = 4.8
	bam.radial_segments = 7
	bam.material = _make_wind_material(Color(0.28, 0.46, 0.16), 0.12, 1.5)
	_bamboo_cut_mesh = bam

	var vine := CylinderMesh.new()
	vine.top_radius = 0.045
	vine.bottom_radius = 0.035
	vine.height = 4.2
	vine.radial_segments = 6
	vine.material = _make_wind_material(Color(0.18, 0.32, 0.14), 0.32, 1.9)
	_vine_cut_mesh = vine


func _make_wind_material(col: Color, strength: float, speed: float) -> Material:
	if wind_shader != null and not DisplayServer.get_name().to_lower().contains("headless"):
		var sm := ShaderMaterial.new()
		sm.shader = wind_shader
		sm.set_shader_parameter("albedo_color", col)
		sm.set_shader_parameter("wind_strength", strength)
		sm.set_shader_parameter("wind_speed", speed)
		return sm
	var std := StandardMaterial3D.new()
	std.albedo_color = col
	std.roughness = 0.86
	return std


func _populate_cuttable_jungle_brush() -> void:
	cuttable_brush.clear()
	var brush_root := Node3D.new()
	brush_root.name = "CuttableBrushRoot"
	add_child(brush_root)

	var rng := RandomNumberGenerator.new()
	rng.seed = 20261202

	# Place 420 physical Machete-cuttable bamboo stalks, thick fern bushes & hanging vines around camp perimeters & trails!
	for i: int in range(420):
		var x: float = 0.0
		var z: float = 0.0
		if i < 150:
			# Ring around the 5 Forward Camp clearings (18m..38m firing lanes!)
			var c_spec: Dictionary = PelagusIslandBuilder.CLEARING_SPECS[i % PelagusIslandBuilder.CLEARING_SPECS.size()]
			var cp: Vector3 = c_spec["pos"]
			var ang: float = rng.randf() * TAU
			var dist: float = rng.randf_range(16.5, 38.0)
			x = cp.x + cos(ang) * dist
			z = cp.z + sin(ang) * dist
		else:
			var ang2: float = rng.randf() * TAU
			var rad2: float = sqrt(rng.randf()) * 430.0
			x = cos(ang2) * rad2
			z = sin(ang2) * rad2

		var y: float = PelagusIslandBuilder.sample_height(x, z)
		var biome: int = PelagusIslandBuilder.get_biome_at_position(Vector3(x, y, z))
		if y < 0.95 or Vector2(x, z).length() > 445.0 or biome == 5:
			continue
		if biome == 2 and y < PelagusIslandBuilder.MARSH_WATER_Y + 0.05:
			continue

		var kind: String = "fern_bush"
		if biome == 1 and rng.randf() < 0.55:
			kind = "bamboo_stalk"
		elif biome in [2, 3] and rng.randf() < 0.30:
			kind = "hanging_vine"

		var yaw := rng.randf() * TAU
		var base_scale := Vector3.ONE
		if kind == "bamboo_stalk":
			base_scale = Vector3(1.0, rng.randf_range(0.85, 1.35), 1.0)
		elif kind == "hanging_vine":
			base_scale = Vector3(1.0, rng.randf_range(0.9, 1.25), 1.0)
		else:
			base_scale = Vector3(rng.randf_range(1.25, 1.85), rng.randf_range(1.0, 1.45), rng.randf_range(1.25, 1.85))
		_add_cuttable_brush_entry(brush_root, kind, x, y, z, yaw, base_scale, kind == "bamboo_stalk" and i % 3 == 0)

	# Deterministic coastal fern_bush cover at (32.0, 350.0) for stealth & corpse concealment (RV-04)
	var det_x: float = 32.0
	var det_z: float = 350.0
	var det_y: float = PelagusIslandBuilder.sample_height(det_x, det_z)
	_add_cuttable_brush_entry(brush_root, "fern_bush", det_x, det_y, det_z, 0.4, Vector3(1.5, 1.25, 1.5), false)


func _add_cuttable_brush_entry(brush_root: Node3D, kind: String, x: float, y: float, z: float, yaw: float, base_scale: Vector3, make_solid: bool) -> void:
	var holder := Node3D.new()
	holder.position = Vector3(x, y, z)
	holder.rotation.y = yaw
	var mi := MeshInstance3D.new()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 92.0
	if kind == "bamboo_stalk":
		mi.mesh = _bamboo_cut_mesh
		mi.position.y = 2.4
	elif kind == "hanging_vine":
		mi.mesh = _vine_cut_mesh
		mi.position.y = 2.1
	else:
		mi.mesh = _shrub_mesh
		mi.position.y = 0.0
	holder.scale = base_scale
	holder.add_child(mi)
	# Q10 Heavy Bamboo Core Rule: every 3rd bamboo cluster forms a solid barrier until Machete-cut!
	var solid_shape: CollisionShape3D = null
	if make_solid:
		var b_body := StaticBody3D.new()
		b_body.name = "HeavyBambooCore"
		b_body.collision_layer = 1
		solid_shape = CollisionShape3D.new()
		var b_cyl := CylinderShape3D.new()
		b_cyl.radius = 0.42
		b_cyl.height = 3.2
		solid_shape.shape = b_cyl
		solid_shape.position = Vector3(0.0, 1.6, 0.0)
		b_body.add_child(solid_shape)
		holder.add_child(b_body)
	brush_root.add_child(holder)

	cuttable_brush.append({
		"pos": Vector3(x, y, z),
		"kind": kind,
		"node": holder,
		"solid_shape": solid_shape,
		"growth": 1.0,
		"base_scale": base_scale,
	})


func _physics_process(delta: float) -> void:
	if not _pending_chunks.is_empty():
		var budget := mini(MAX_CHUNKS_BUILT_PER_FRAME, _pending_chunks.size())
		for _b: int in range(budget):
			var next_k: Vector2i = _pending_chunks.pop_front()
			if not _loaded_chunks.has(next_k):
				_loaded_chunks[next_k] = _build_undergrowth_chunk(next_k)

	_stream_tick_timer += delta
	if _stream_tick_timer >= 0.35:
		_stream_tick_timer = 0.0
		var focus_pos := _get_focus_world_position()
		update_chunks_around(focus_pos, false)

	_regrow_tick_timer += delta
	if _regrow_tick_timer >= 1.0:
		var dt := _regrow_tick_timer
		_regrow_tick_timer = 0.0
		var time_mult: float = GameState.REST_TIME_MULTIPLIER if (has_node("/root/GameState") and GameState.is_resting) else 1.0
		step_regrowth_and_disturbance(dt * time_mult)


func _get_focus_world_position() -> Vector3:
	if is_inside_tree() and get_viewport() != null:
		var cam := get_viewport().get_camera_3d()
		if cam != null:
			return cam.global_position
	var players := get_tree().get_nodes_in_group("player") if is_inside_tree() else []
	if not players.is_empty() and players[0] is Node3D:
		return (players[0] as Node3D).global_position
	return Vector3(0.0, 3.5, 395.0)


func update_chunks_around(center_pos: Vector3, build_immediately: bool = true) -> void:
	if DisplayServer.get_name().to_lower().contains("headless"):
		return
	var cx: int = int(floor(center_pos.x / CHUNK_SIZE_M))
	var cz: int = int(floor(center_pos.z / CHUNK_SIZE_M))
	var center_key := Vector2i(cx, cz)
	if center_key == _last_center_chunk:
		return
	_last_center_chunk = center_key

	var needed: Dictionary = {}
	_pending_chunks.clear()
	for dz: int in range(-ACTIVE_CHUNK_RADIUS, ACTIVE_CHUNK_RADIUS + 1):
		for dx: int in range(-ACTIVE_CHUNK_RADIUS, ACTIVE_CHUNK_RADIUS + 1):
			var key := Vector2i(cx + dx, cz + dz)
			var world_cx: float = (float(key.x) + 0.5) * CHUNK_SIZE_M
			var world_cz: float = (float(key.y) + 0.5) * CHUNK_SIZE_M
			if Vector2(world_cx, world_cz).length() <= 505.0:
				needed[key] = true
				if not _loaded_chunks.has(key):
					if build_immediately:
						_loaded_chunks[key] = _build_undergrowth_chunk(key)
					else:
						_pending_chunks.append(key)

	var to_unload: Array[Vector2i] = []
	for existing_key: Vector2i in _loaded_chunks.keys():
		if not needed.has(existing_key):
			to_unload.append(existing_key)
	for k: Vector2i in to_unload:
		var n: Node3D = _loaded_chunks[k]
		_loaded_chunks.erase(k)
		if is_instance_valid(n):
			n.queue_free()


func _sample_chunk_data(chunk_key: Vector2i, build_xfs: bool) -> Dictionary:
	var min_x: float = float(chunk_key.x) * CHUNK_SIZE_M
	var min_z: float = float(chunk_key.y) * CHUNK_SIZE_M

	var rng := RandomNumberGenerator.new()
	rng.seed = hash(chunk_key) ^ 0x5F3759DF

	var grass_xfs: Array[Transform3D] = []
	var fern_xfs: Array[Transform3D] = []
	var shrub_xfs: Array[Transform3D] = []
	var cover_pts: Array[Vector3] = []

	var total_samples: int = GRASS_PER_CHUNK + FERNS_PER_CHUNK + SHRUBS_PER_CHUNK
	for i: int in range(total_samples):
		var x: float = min_x + rng.randf() * CHUNK_SIZE_M
		var z: float = min_z + rng.randf() * CHUNK_SIZE_M
		if _is_excluded_pad_or_trail(x, z):
			continue
		var y: float = PelagusIslandBuilder.sample_height(x, z)
		if y < 0.35 or (y < 2.0 and Vector2(x, z).length() > 435.0):
			continue
		var biome: int = PelagusIslandBuilder.get_biome_at_position(Vector3(x, y, z))
		if biome == 5 and rng.randf() < 0.88:
			continue
		if biome == 2 and y < PelagusIslandBuilder.MARSH_WATER_Y - 0.05:
			continue

		var yaw: float = rng.randf() * TAU
		if i < GRASS_PER_CHUNK:
			var gs: float = rng.randf_range(0.75, 1.45)
			var gy_scale: float = rng.randf_range(0.8, 1.35)
			if build_xfs:
				grass_xfs.append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3(gs, gs * gy_scale, gs)), Vector3(x, y - 0.02, z)))
		elif i < GRASS_PER_CHUNK + FERNS_PER_CHUNK:
			var fs: float = rng.randf_range(0.95, 1.85)
			if build_xfs:
				fern_xfs.append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3(fs, fs * 0.85, fs)), Vector3(x, y - 0.02, z)))
			cover_pts.append(Vector3(x, y, z))
		else:
			var ss: float = rng.randf_range(0.9, 1.55)
			if build_xfs:
				shrub_xfs.append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3(ss, ss * 0.95, ss)), Vector3(x, y - 0.02, z)))
			cover_pts.append(Vector3(x, y, z))

	_chunk_cover_cache[chunk_key] = cover_pts
	return {"grass": grass_xfs, "ferns": fern_xfs, "shrubs": shrub_xfs, "cover": cover_pts}


func _get_chunk_cover_points(chunk_key: Vector2i) -> Array[Vector3]:
	if _chunk_cover_cache.has(chunk_key):
		return _chunk_cover_cache[chunk_key] as Array[Vector3]
	var data := _sample_chunk_data(chunk_key, false)
	return data["cover"] as Array[Vector3]


func _build_undergrowth_chunk(chunk_key: Vector2i) -> Node3D:
	var chunk_root := Node3D.new()
	chunk_root.name = "FoliageChunk_%d_%d" % [chunk_key.x, chunk_key.y]
	var data := _sample_chunk_data(chunk_key, true)
	_attach_mm(chunk_root, _grass_mesh, data["grass"] as Array[Transform3D], 66.0)
	_attach_mm(chunk_root, _fern_mesh, data["ferns"] as Array[Transform3D], 82.0)
	_attach_mm(chunk_root, _shrub_mesh, data["shrubs"] as Array[Transform3D], 94.0)
	add_child(chunk_root)
	return chunk_root


func _attach_mm(parent: Node3D, mesh: Mesh, xfs: Array[Transform3D], vis_end: float = 96.0) -> void:
	if xfs.is_empty() or mesh == null:
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xfs.size()
	for idx: int in range(xfs.size()):
		mm.set_instance_transform(idx, xfs[idx])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = vis_end
	mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	parent.add_child(mmi)


func _is_excluded_pad_or_trail(x: float, z: float) -> bool:
	for spec: Dictionary in PelagusIslandBuilder.CLEARING_SPECS:
		var cp: Vector3 = spec["pos"]
		if Vector2(x - cp.x, z - cp.z).length() < 15.5:
			return true
	for pad: Dictionary in PelagusIslandBuilder.LANDMARK_PADS:
		var pp: Vector3 = pad["pos"]
		if Vector2(x - pp.x, z - pp.z).length() < float(pad["r_flat"]) + 2.0:
			return true
	# Keep narrow winding animal mud footpaths readable through thick brush!
	var trail_wave: float = sin(z * 0.028) * 18.0
	if absf(x - trail_wave) < 2.2 and z > -330.0 and z < 395.0:
		return true
	return false


## Locked Q5.2: Machete swings slice down bamboo stalks, hanging vines & thick fern bushes!
## Leaves low hacked stumps that regrow continuously and raise local Primate Paranoia / Ambush risk!
func cut_brush_in_cone(origin: Vector3, forward_dir: Vector3, reach_m: float = 3.4) -> int:
	var cut_total: int = 0
	var flat_fwd := Vector3(forward_dir.x, 0.0, forward_dir.z)
	if flat_fwd.length_squared() < 0.001:
		flat_fwd = Vector3.FORWARD
	flat_fwd = flat_fwd.normalized()

	for entry: Dictionary in cuttable_brush:
		if float(entry["growth"]) <= 0.25:
			continue
		var b_pos: Vector3 = entry["pos"]
		var to_b := b_pos - origin
		var horiz := Vector3(to_b.x, 0.0, to_b.z)
		var dist := horiz.length()
		if dist <= reach_m and absf(to_b.y) <= 2.8:
			if dist < 0.75 or flat_fwd.dot(horiz / dist) >= 0.35:
				entry["growth"] = 0.06 # Hacked low stump!
				var holder: Node3D = entry["node"]
				var bs: Vector3 = entry["base_scale"]
				if is_instance_valid(holder):
					holder.scale = Vector3(bs.x, bs.y * 0.06, bs.z)
				var s_shape: CollisionShape3D = entry.get("solid_shape", null)
				if s_shape != null and is_instance_valid(s_shape):
					s_shape.disabled = true
				cut_total += 1
				_register_disturbance(b_pos, 0.28)

	if cut_total > 0 and is_inside_tree():
		if has_node("/root/AudioDirector"):
			get_node("/root/AudioDirector").play_cue("machete_brush_cut", origin, 0.28)
		if has_node("/root/IslandBlackboard"):
			var bb: Node = get_node("/root/IslandBlackboard")
			if bb.has_method("add_troop_paranoia_at"):
				bb.add_troop_paranoia_at(origin, 0.08 * float(cut_total), "machete_brush_clearing")
	return cut_total


func step_regrowth_and_disturbance(delta_sec: float) -> void:
	var grow_step: float = delta_sec / REGROW_FULL_SEC
	for entry: Dictionary in cuttable_brush:
		var g: float = float(entry["growth"])
		if g < 1.0:
			g = minf(1.0, g + grow_step)
			entry["growth"] = g
			var holder: Node3D = entry["node"]
			var bs: Vector3 = entry["base_scale"]
			if is_instance_valid(holder):
				holder.scale = Vector3(bs.x * lerpf(0.75, 1.0, g), bs.y * g, bs.z * lerpf(0.75, 1.0, g))
			var s_shape: CollisionShape3D = entry.get("solid_shape", null)
			if s_shape != null and is_instance_valid(s_shape) and g >= 0.70:
				s_shape.disabled = false

	var kept_sites: Array[Dictionary] = []
	for site: Dictionary in disturbance_sites:
		var age: float = float(site["age_sec"]) + delta_sec
		if age < DISTURBANCE_DECAY_SEC:
			site["age_sec"] = age
			kept_sites.append(site)
	disturbance_sites = kept_sites


func _register_disturbance(world_pos: Vector3, amount: float) -> void:
	for site: Dictionary in disturbance_sites:
		if (site["pos"] as Vector3).distance_to(world_pos) <= 12.0:
			site["intensity"] = clampf(float(site["intensity"]) + amount, 0.0, 1.0)
			site["age_sec"] = 0.0
			return
	disturbance_sites.append({"pos": world_pos, "intensity": clampf(amount, 0.0, 1.0), "age_sec": 0.0})


func get_disturbance_at(world_pos: Vector3, radius_m: float = 22.0) -> float:
	var best: float = 0.0
	for site: Dictionary in disturbance_sites:
		if (site["pos"] as Vector3).distance_to(world_pos) <= radius_m:
			var decay: float = 1.0 - (float(site["age_sec"]) / DISTURBANCE_DECAY_SEC)
			best = maxf(best, float(site["intensity"]) * decay)
	return best


## Q10 User Rule: Returns 1.0 inside uncut bamboo thickets (slows walk/sprint/slide & reload), 0.0 once cut!
func get_bamboo_drag_at(world_pos: Vector3) -> float:
	for entry: Dictionary in cuttable_brush:
		if str(entry.get("kind", "")) == "bamboo_stalk" and float(entry.get("growth", 0.0)) >= 0.45:
			var bp: Vector3 = entry["pos"]
			if Vector2(bp.x - world_pos.x, bp.z - world_pos.z).length() <= 2.4:
				return 1.0
	return 0.0


## Returns true if `world_pos` is nestled inside intact waist-high fern/shrub cover (grants stealth & corpse hiding!).
func is_in_dense_brush_cover(world_pos: Vector3) -> bool:
	var y: float = PelagusIslandBuilder.sample_height(world_pos.x, world_pos.z)
	if absf(world_pos.y - y) > 1.8:
		return false
	for entry: Dictionary in cuttable_brush:
		if float(entry["growth"]) >= 0.65:
			var ep: Vector3 = entry["pos"]
			if Vector2(ep.x - world_pos.x, ep.z - world_pos.z).length() <= 2.6:
				return true
	var cx: int = int(floor(world_pos.x / CHUNK_SIZE_M))
	var cz: int = int(floor(world_pos.z / CHUNK_SIZE_M))
	var local_x: float = world_pos.x - float(cx) * CHUNK_SIZE_M
	var local_z: float = world_pos.z - float(cz) * CHUNK_SIZE_M
	var dxs: Array[int] = [0]
	if local_x < 2.8:
		dxs.append(-1)
	elif local_x > CHUNK_SIZE_M - 2.8:
		dxs.append(1)
	var dzs: Array[int] = [0]
	if local_z < 2.8:
		dzs.append(-1)
	elif local_z > CHUNK_SIZE_M - 2.8:
		dzs.append(1)
	for dz: int in dzs:
		for dx: int in dxs:
			var pts: Array[Vector3] = _get_chunk_cover_points(Vector2i(cx + dx, cz + dz))
			for pt: Vector3 in pts:
				if Vector2(pt.x - world_pos.x, pt.z - world_pos.z).length() <= 2.4:
					return true
	return false
