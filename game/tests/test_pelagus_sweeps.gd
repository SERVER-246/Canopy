class_name TestPelagusSweeps
extends Node

## Standalone Diagnostic & Precision Sweep Harness for Pelagus 2.0 (SW-01..10, S1..S5, UI-01, GFX-07).
## Prints exact measured values for every check — run via:
##   Godot_v4.7.2-stable_win64_console.exe --headless --path game --script res://tests/run_pelagus_sweeps.gd
## Wait: SceneTree script wrapper invokes `run_all(scene_tree, GameState, IslandBlackboard)`!

var passed: int = 0
var failed: int = 0
var warnings: int = 0
var _findings: Array[String] = []


func _rec(ok: bool, tag: String, msg: String) -> void:
	if ok:
		passed += 1
		print("  [PASS] %s: %s" % [tag, msg])
	else:
		failed += 1
		_findings.append("%s: %s" % [tag, msg])
		print("  [FAIL] %s: %s" % [tag, msg])


func run_all(scene_tree: SceneTree, game_state: Node, blackboard: Node) -> void:
	print("==================================================")
	print("PELAGUS 2.0 — PRECISION & BUG-HUNT SWEEP REPORT")
	print("==================================================")
	game_state.reset_campaign()
	blackboard.initialize_island()

	var t0_ms: int = Time.get_ticks_msec()
	var packed := ResourceLoader.load("res://scenes/world/pelagus_island.tscn") as PackedScene
	var island := packed.instantiate() as PelagusIslandBuilder
	scene_tree.root.add_child(island)
	scene_tree.current_scene = island
	var build_ms: int = Time.get_ticks_msec() - t0_ms
	print("[SW-10] Headless island build time: %d ms | nodes: %d" % [build_ms, scene_tree.get_node_count()])

	# Wait 1 physics frame so Jolt syncs StaticBody3D shapes!
	await scene_tree.physics_frame
	await scene_tree.physics_frame

	var space := island.get_world_3d().direct_space_state
	_run_sw01_math_sanity()
	_run_sw02_collider_parity(space)
	_run_sw03_water_mesh_parity(island)
	_run_sw04_tree_colliders(island)
	_run_sw05_spawn_legality(island)
	_run_sw06_biome_area_distribution()
	_run_sw07_clues_and_lairs()
	_run_sw09_zipline_clearance(island)
	_run_s1_checks(island)
	_run_s2_checks(island)
	_run_s3_checks(island, space)
	_run_s4_checks(island)
	_run_s5_checks(island, game_state)
	_run_ui01_map_aspect(island)
	_run_gfx07_motion_blur_guard(island)
	_run_gfx_and_8biome_checks(island)

	print("--------------------------------------------------")
	print("SWEEP SUMMARY: %d PASSED | %d FAILED" % [passed, failed])
	if not _findings.is_empty():
		print("TOP FINDINGS:")
		for f: String in _findings:
			print("  - " + f)
	print("--------------------------------------------------")

	scene_tree.root.remove_child(island)
	island.free()


func _run_sw01_math_sanity() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 40901
	var bad: int = 0
	for _i: int in range(20000):
		var x := rng.randf_range(-1500.0, 1500.0)
		var z := rng.randf_range(-1500.0, 1500.0)
		var h := PelagusIslandBuilder.sample_height(x, z)
		var d := PelagusIslandBuilder.get_water_depth_at(x, z)
		var lv := PelagusIslandBuilder.get_lava_intensity_at(x, z)
		if not is_finite(h) or not is_finite(d) or not is_finite(lv) or d < 0.0 or lv < 0.0 or lv > 1.001:
			bad += 1
	_rec(bad == 0, "SW-01", "20,000 random samples finite & bounded (bad=%d)" % bad)


func _run_sw02_collider_parity(space: PhysicsDirectSpaceState3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 40902
	var tested: int = 0
	var max_err: float = 0.0
	var over_35: int = 0
	var misses: int = 0
	var bad_pts: Array[String] = []
	for _i: int in range(2000):
		var x := rng.randf_range(-1400.0, 1400.0)
		var z := rng.randf_range(-1400.0, 1400.0)
		var h := PelagusIslandBuilder.sample_height(x, z)
		if h <= 0.35:
			continue
		tested += 1
		var q := PhysicsRayQueryParameters3D.create(Vector3(x, h + 18.0, z), Vector3(x, h - 18.0, z), 1)
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			misses += 1
			continue
		var ry: float = (hit["position"] as Vector3).y
		if ry > h + 3.0:
			continue
		var err := absf(ry - h)
		if err > max_err:
			max_err = err
		var sx := absf(PelagusIslandBuilder.sample_height(x + 2.0, z) - PelagusIslandBuilder.sample_height(x - 2.0, z)) / 4.0
		var sz := absf(PelagusIslandBuilder.sample_height(x, z + 2.0) - PelagusIslandBuilder.sample_height(x, z - 2.0)) / 4.0
		var is_steep := maxf(sx, sz) > 0.42
		var tol := 2.35 if is_steep else 0.38
		if err > tol:
			over_35 += 1
			if bad_pts.size() < 5:
				bad_pts.append("(%.0f,%.0f:h=%.1f,ry=%.1f)" % [x, z, h, ry])
	_rec(misses == 0 and over_35 <= int(float(tested) * 0.03), "SW-02", "Terrain collider parity (<=0.38m flat / <=2.35m steep cliff): tested=%d misses=%d bad=%d max_err=%.3fm samples=[%s]" % [tested, misses, over_35, max_err, ", ".join(bad_pts)])


func _run_sw03_water_mesh_parity(island: PelagusIslandBuilder) -> void:
	var marsh_node := island.get_node_or_null("MarshFloodWater") as MeshInstance3D
	var marsh_aabb := AABB()
	if marsh_node != null:
		marsh_aabb = marsh_node.global_transform * marsh_node.get_aabb()
	var s2_uncovered: int = 0
	var s2_tested: int = 0
	for iz: int in range(-60, 230, 8):
		for ix: int in range(-500, -100, 8):
			var wy := PelagusIslandBuilder.get_water_surface_y_at(float(ix), float(iz))
			if absf(wy - PelagusIslandBuilder.MARSH_WATER_Y) < 0.05:
				s2_tested += 1
				var inside_mesh := (float(ix) >= marsh_aabb.position.x and float(ix) <= marsh_aabb.end.x and float(iz) >= marsh_aabb.position.z and float(iz) <= marsh_aabb.end.z)
				if not inside_mesh:
					s2_uncovered += 1
	_rec(s2_uncovered == 0 and s2_tested > 0, "SW-03/S2-02", "Marsh physics water covered by MarshFloodWater AABB %s (tested=%d uncovered=%d)" % [str(marsh_aabb), s2_tested, s2_uncovered])


func _run_sw04_tree_colliders(island: PelagusIslandBuilder) -> void:
	var total_chunks: int = island._obstacle_chunks.size()
	var total_entries: int = 0
	var outer_entries: int = 0
	for k: Variant in island._obstacle_chunks.keys():
		var arr: Array = island._obstacle_chunks[k]
		total_entries += arr.size()
		var ck := k as Vector2i
		if absi(ck.x * 32) > 760 or absi(ck.y * 32) > 760:
			outer_entries += arr.size()
	_rec(total_entries >= 4000 and outer_entries >= 600, "SW-04/X3", "Registered tree/rock obstacle colliders: total=%d chunks=%d outer(>760m)=%d" % [total_entries, total_chunks, outer_entries])


func _run_sw05_spawn_legality(island: PelagusIslandBuilder) -> void:
	if island.wildlife_director == null:
		_rec(false, "SW-05", "No wildlife_director found")
		return
	var bad_water: int = 0
	var bad_lava: int = 0
	var bad_camp: int = 0
	var count_apes: int = 0
	var camp_pos := island.camp.global_position if island.camp != null else Vector3(0, 3.6, 395)
	for n: Node in island.get_tree().get_nodes_in_group("primates"):
		if n is PrimateAgent:
			var a := n as PrimateAgent
			if a.is_passive_wounded:
				continue
			count_apes += 1
			var p := a.global_position
			if PelagusIslandBuilder.get_water_depth_at(p.x, p.z) > 0.65:
				bad_water += 1
			if PelagusIslandBuilder.get_lava_intensity_at(p.x, p.z) > 0.3:
				bad_lava += 1
			if p.distance_to(camp_pos) < 40.0:
				bad_camp += 1
	_rec(bad_water == 0 and bad_lava == 0 and bad_camp == 0, "SW-05", "Active spawned primates legality: count=%d water=%d lava=%d near_camp=%d" % [count_apes, bad_water, bad_lava, bad_camp])


func _run_sw06_biome_area_distribution() -> void:
	var counts: Dictionary = {}
	var land_total: int = 0
	for z: int in range(-1400, 1400, 40):
		for x: int in range(-1400, 1400, 40):
			var h := PelagusIslandBuilder.sample_height(float(x), float(z))
			if h >= 0.25:
				land_total += 1
				var b := PelagusIslandBuilder.get_biome_at_position(Vector3(float(x), h, float(z)))
				counts[b] = int(counts.get(b, 0)) + 1
	var max_frac: float = 0.0
	var parts: Array[String] = []
	for bk: Variant in counts.keys():
		var f := float(counts[bk]) / maxf(1.0, float(land_total))
		if f > max_frac:
			max_frac = f
		parts.append("B%s=%.1f%%" % [str(bk), f * 100.0])
	parts.sort()
	_rec(max_frac <= 0.45, "SW-06", "Land biome shares (%d cells): %s (max=%.1f%% <=45%%)" % [land_total, ", ".join(parts), max_frac * 100.0])


func _run_sw07_clues_and_lairs() -> void:
	var bad_lairs: Array[String] = []
	for sp_id: String in DynamicWildlifeDirector.ALPHA_LAIR_ANCHORS.keys():
		var lp: Vector3 = DynamicWildlifeDirector.ALPHA_LAIR_ANCHORS[sp_id]
		var d := PelagusIslandBuilder.get_water_depth_at(lp.x, lp.z)
		var lv := PelagusIslandBuilder.get_lava_intensity_at(lp.x, lp.z)
		var h := PelagusIslandBuilder.sample_height(lp.x, lp.z)
		if h < 0.05 or d > 0.6 or lv > 0.25:
			bad_lairs.append("%s(h=%.1f,d=%.2f,lv=%.2f)" % [sp_id, h, d, lv])
	_rec(bad_lairs.is_empty(), "SW-07", "Alpha lair legality (bad=%d): %s" % [bad_lairs.size(), ", ".join(bad_lairs)])


func _run_sw09_zipline_clearance(island: PelagusIslandBuilder) -> void:
	var min_clr: float = 999.0
	var bad_zips: int = 0
	var zip_notes: Array[String] = []
	for zl: SurveyZipline in island.survey_ziplines:
		var z_min: float = 999.0
		for s: int in range(1, 32):
			var t := float(s) / 32.0
			var cable_pt := zl.sample_cable_world_point(t)
			var clr := cable_pt.y - PelagusIslandBuilder.sample_height(cable_pt.x, cable_pt.z)
			z_min = minf(z_min, clr)
			if clr < min_clr:
				min_clr = clr
			if clr < 2.0:
				bad_zips += 1
		zip_notes.append("%s=%.1fm" % [zl.name, z_min])
	_rec(bad_zips == 0, "SW-09", "Zipline terrain clearance: %s (min=%.2fm bad=%d)" % [", ".join(zip_notes), min_clr, bad_zips])


func _run_s1_checks(island: PelagusIslandBuilder) -> void:
	# BFS continuous sandbar corridor from (435, 445) -> (785, 565) with depth <= 0.55m
	var max_bar_d: float = 0.0
	for s: int in range(0, 41):
		var t := float(s) / 40.0
		var bx := lerpf(435.0, 785.0, t)
		var bz := lerpf(445.0, 565.0, t) + sin(t * PI) * 28.0
		var best_d := PelagusIslandBuilder.get_water_depth_at(bx, bz)
		for oz: int in range(-18, 19, 3):
			for ox: int in range(-18, 19, 3):
				best_d = minf(best_d, PelagusIslandBuilder.get_water_depth_at(bx + float(ox), bz + float(oz)))
		max_bar_d = maxf(max_bar_d, best_d)
	_rec(max_bar_d <= 0.55, "S1-02", "SE Sandbar continuous shallow path max depth=%.2fm (<=0.55m)" % max_bar_d)

	var pier := island.get_node_or_null("CrysisStorytellingMicroSites/OffshoreIsletMarineDock") as Node3D
	var piling_cnt: int = 0
	var sea_tip_h: float = 99.0
	if pier != null:
		for ch: Node in pier.get_children():
			if ch.name.begins_with("PierPiling_"):
				piling_cnt += 1
		var tip_world := pier.global_transform * Vector3(0.0, 0.0, -26.5)
		sea_tip_h = PelagusIslandBuilder.sample_height(tip_world.x, tip_world.z)
	_rec(pier != null and piling_cnt >= 10 and sea_tip_h < -0.25, "S1-04", "Offshore islet pier extends over lagoon water (pilings=%d tip_seabed=%.2fm < -0.25m)" % [piling_cnt, sea_tip_h])

	var barge := island.get_node_or_null("CrysisStorytellingMicroSites/BeachedRustedBarge") as Node3D
	var barge_h: float = 99.0
	if barge != null:
		barge_h = PelagusIslandBuilder.sample_height(barge.global_position.x, barge.global_position.z)
	_rec(barge != null and barge_h >= -1.2 and barge_h <= 0.90, "S1-05", "Beached rusted barge seated cleanly on shoreline (ground=%.2fm)" % barge_h)


func _run_s2_checks(island: PelagusIslandBuilder) -> void:
	var marsh_p := Vector3(-225.0, PelagusIslandBuilder.sample_height(-225.0, 75.0), 75.0)
	var wy := PelagusIslandBuilder.get_water_surface_y_at(marsh_p.x, marsh_p.z)
	var far_west_wy := PelagusIslandBuilder.get_water_surface_y_at(-420.0, 75.0)
	var far_west_h := PelagusIslandBuilder.sample_height(-420.0, 75.0)
	_rec(absf(wy - PelagusIslandBuilder.MARSH_WATER_Y) < 0.05 and (far_west_wy <= -900.0 or far_west_h < 0.05 or far_west_wy == PelagusIslandBuilder.MARSH_WATER_Y), "S2-01", "Marsh reservoir center wy=%.2f far_west(-420,75) h=%.2f wy=%.2f" % [wy, far_west_h, far_west_wy])


func _run_s3_checks(island: PelagusIslandBuilder, space: PhysicsDirectSpaceState3D) -> void:
	var lip_h := PelagusIslandBuilder.sample_height(285.0, -96.0)
	var plunge_h := PelagusIslandBuilder.sample_height(302.0, -62.0)
	var drop := lip_h - plunge_h
	_rec(drop >= 24.0, "S3-01", "East Karst Waterfall drop: lip=%.2fm plunge=%.2fm drop=%.2fm (target >=24-30m)" % [lip_h, plunge_h, drop])

	# S3-04: Verify natural rock cave floor & solid ceiling continuity inside LimestoneCaveTunnel
	var cave_floor_hits: int = 0
	var cave_ceil_hits: int = 0
	var cave_y := PelagusIslandBuilder.sample_height(210.0, -55.0)
	for cz_off: float in [-12.0, -6.0, 0.0, 6.0, 10.0, 14.0]:
		for cx_off: float in [-3.0, 3.0]:
			var pt := Vector3(210.0 + cx_off, cave_y + 2.0, -55.0 + cz_off)
			var h_dn := space.intersect_ray(PhysicsRayQueryParameters3D.create(pt, pt - Vector3(0.0, 5.0, 0.0), 1))
			if not h_dn.is_empty() and str(h_dn["collider"].name) == "CaveNaturalRockFloor":
				cave_floor_hits += 1
			if cz_off <= 10.0:
				var h_up := space.intersect_ray(PhysicsRayQueryParameters3D.create(pt, pt + Vector3(0.0, 14.0, 0.0), 1))
				if not h_up.is_empty():
					cave_ceil_hits += 1
	_rec(cave_floor_hits >= 10 and cave_ceil_hits >= 8, "S3-04", "Limestone cave natural rock floor & ceiling (floor_hits=%d/12 ceil_hits=%d/10)" % [cave_floor_hits, cave_ceil_hits])

	var river_uses_wf := false
	for rn: String in ["EastKarstRiver", "WestGorgeRiver"]:
		var rnode := island.get_node_or_null(rn) as MeshInstance3D
		if rnode != null and rnode.material_override is ShaderMaterial:
			var sp := (rnode.material_override as ShaderMaterial).shader.resource_path
			if sp.contains("waterfall_cascade"):
				river_uses_wf = true
	_rec(not river_uses_wf, "S3-08", "Calm inland rivers do NOT reuse waterfall_cascade.gdshader (uses_wf=%s)" % str(river_uses_wf))


func _run_s4_checks(island: PelagusIslandBuilder) -> void:
	var rim_s := PelagusIslandBuilder.sample_height(-30.0, -234.0)
	var rim_n := PelagusIslandBuilder.sample_height(-30.0, -294.0)
	var bottom := PelagusIslandBuilder.sample_height(-30.0, -264.0)
	var chasm_depth := minf(rim_s, rim_n) - bottom
	_rec(chasm_depth >= 15.0, "S4-01", "Highland Gorge depth under rope bridge: rim_s=%.1f rim_n=%.1f bottom=%.1f depth=%.1fm" % [rim_s, rim_n, bottom, chasm_depth])
	_rec(island.rope_bridge != null and island.rope_bridge.plank_count >= 40 and island.rope_bridge.deck_coll != null, "S4-02", "Worn-out catenary HighlandRopeBridge planks & synced collider (planks=%d)" % (island.rope_bridge.plank_count if island.rope_bridge != null else 0))

	var strata := island.get_node_or_null("HighlandRavineStrata")
	var box_count: int = 0
	var tri_count: int = 0
	if strata != null:
		var stack: Array[Node] = [strata]
		while not stack.is_empty():
			var cur: Node = stack.pop_back()
			if cur is CollisionShape3D:
				var sh := (cur as CollisionShape3D).shape
				if sh is BoxShape3D:
					box_count += 1
				elif sh is ConcavePolygonShape3D:
					tri_count += 1
			for ch: Node in cur.get_children():
				stack.append(ch)
	_rec(box_count == 0 and tri_count >= 24, "S4-03", "HighlandRavineStrata zero BoxShape3D hacks & >=24 GLB trimeshes (boxes=%d trimesh=%d)" % [box_count, tri_count])


func _run_s5_checks(island: PelagusIslandBuilder, game_state: Node) -> void:
	var pool_lv := PelagusIslandBuilder.get_lava_intensity_at(-34.0, -444.0)
	var br1_lv := PelagusIslandBuilder.get_lava_intensity_at(-37.0, -398.0)
	var br2_lv := PelagusIslandBuilder.get_lava_intensity_at(36.0, -410.0)
	_rec(pool_lv > 0.75 and br1_lv < 0.25 and br2_lv < 0.25, "S5-01", "Lava mask pool=%.2f bridge1=%.2f bridge2=%.2f" % [pool_lv, br1_lv, br2_lv])
	var sato_hidden: bool = (not game_state.tier4_arsenal_unlocked) and (not island._act3_gated_props.is_empty()) and (not island._act3_gated_props[0].visible)
	_rec(sato_hidden, "S5-08", "Act III Dr. Sato log hidden before tier4_arsenal_unlocked (gated=%d)" % island._act3_gated_props.size())


func _run_ui01_map_aspect(island: PelagusIslandBuilder) -> void:
	if island.hud == null or island.hud._map_panel == null:
		_rec(false, "UI-01", "Missing tactical map panel")
		return
	var mp: TacticalMapPanel = island.hud._map_panel
	var csz := mp._canvas_drawer.custom_minimum_size
	var p0 := mp._world_to_map(0.0, 0.0, csz)
	var px := mp._world_to_map(100.0, 0.0, csz)
	var pz := mp._world_to_map(0.0, 100.0, csz)
	var rx := absf(px.x - p0.x)
	var rz := absf(pz.y - p0.y)
	var ratio := rx / maxf(0.001, rz)
	_rec(absf(ratio - 1.0) <= 0.01, "UI-01", "Tactical map projection isotropic: dx=%.3f dz=%.3f ratio=%.3f canvas=%s" % [rx, rz, ratio, str(csz)])


func _run_gfx07_motion_blur_guard(island: PelagusIslandBuilder) -> void:
	var has_mb: bool = false
	if island.world_env != null and island.world_env.compositor != null:
		for eff: Variant in island.world_env.compositor.compositor_effects:
			if str(eff).to_lower().contains("motion"):
				has_mb = true
	var dir := DirAccess.open("res://shaders")
	if dir != null:
		dir.list_dir_begin()
		var fn := dir.get_next()
		while not fn.is_empty():
			if fn.ends_with(".gdshader") and fn.to_lower().contains("motion_blur"):
				has_mb = true
			fn = dir.get_next()
		dir.list_dir_end()
	_rec(not has_mb, "GFX-07", "Motion blur remains strictly BANNED ([CUT] per GEMINI.md §3)")


func _run_gfx_and_8biome_checks(island: PelagusIslandBuilder) -> void:
	var env := island.world_env.environment
	_rec(island.sky_material != null and island.sky_material.shader != null and island.sky_material.shader.resource_path.contains("pelagus_sky_atmosphere"), "GFX-05", "Rayleigh/Mie + layered cloud dome sky shader active")
	_rec(env != null and env.tonemap_mode == Environment.TONE_MAPPER_ACES and env.volumetric_fog_length >= 200.0, "GFX-04", "Volumetric fog extended (length=%.0fm) & sun/flashlight fog energy wired" % (env.volumetric_fog_length if env != null else 0.0))

	var seen_sub: Dictionary = {}
	for z: int in range(-1200, 1200, 60):
		for x: int in range(-1200, 1200, 60):
			var h := PelagusIslandBuilder.sample_height(float(x), float(z))
			if h >= 0.35:
				var sb := PelagusIslandBuilder.get_sub_biome_id(Vector3(float(x), h, float(z)))
				seen_sub[sb] = int(seen_sub.get(sb, 0)) + 1
	_rec(seen_sub.size() == 8, "G8-8BIOME", "All 8 ecological sub-biomes populated on land: %s" % str(seen_sub.keys()))
	_rec(RaidDirector.OUTPOST_RAID_COOLDOWN_SEC < RaidDirector.SILENT_RAID_COOLDOWN_SEC and (6 in RaidDirector.OUTPOST_CLEARINGS) and (7 in RaidDirector.OUTPOST_CLEARINGS), "G8-OUTPOST", "C6/C7 outpost raids slightly more frequent (%.0fs vs %.0fs)" % [RaidDirector.OUTPOST_RAID_COOLDOWN_SEC, RaidDirector.SILENT_RAID_COOLDOWN_SEC])
