class_name TrainingFacilityBuilder
extends Node3D

## Controlled Pre-Deployment Tactical Bunker & Walled Jungle Courtyard Range (`P6`, `Q18`, `Q19-B`).
## Teaches all mechanics cleanly WITHOUT revealing real primate species spoilers:
## - Core Bays 1-6 (Strict): Mobility/Water, Brush/Stealth, Acoustics/Hitboxes, Distraction/Takedown,
##   Extraction/Cryo-Case, Trauma/Throwables/Dossier.
## - Adaptive FPS Qualification Prompt (`DS3-Q18`):
##   * Experienced Tactical FPS = YES -> Bays 7-9 optional, Helipad unlocked immediately!
##   * New to Tactical Survival = NO -> Advanced Bays 7-9 strict before Helipad unlocks!

const PELAGUS_ISLAND_SCENE := "res://scenes/world/pelagus_island.tscn"

var player: PlayerController = null
var hud: HUDController = null
var foliage_streamer: _TrainingFoliageHelper = null
var training_camp: ForwardCamp = null

var bays_completed: Dictionary = {} ## int (1..9) -> bool
var veteran_prompt_shown: bool = false
var veteran_prompt_answered: bool = false
var is_veteran_fps: bool = false
var helipad_unlocked: bool = false

var _checklist_label: Label = null
var _veteran_panel: PanelContainer = null
var _helipad_beacon: MeshInstance3D = null
var _station_plaques: Array[Dictionary] = []
var _acoustic_shots_in_bay3: int = 0
var _bay3_head_or_limb_hit: bool = false
var _bay5_extracted: bool = false
var _bay5_set_down: bool = false
var _bay5_stored: bool = false
var _bay6_gauzed: bool = false
var _bay6_thrown: bool = false
var _bay6_dossier: bool = false
var _bay1_slid: bool = false
var _bay1_swam: bool = false


class _TrainingFoliageHelper extends Node:
	var owner_fac: TrainingFacilityBuilder = null
	var bamboo_nodes: Array[Dictionary] = []
	var fern_centers: Array[Vector3] = []

	func cut_brush_in_cone(origin: Vector3, _fwd: Vector3, reach_m: float = 3.4) -> int:
		var cut := 0
		for entry: Dictionary in bamboo_nodes:
			if not bool(entry["cut"]) and (entry["pos"] as Vector3).distance_to(origin) <= reach_m + 0.8:
				entry["cut"] = true
				cut += 1
				var n: Node3D = entry["node"]
				if is_instance_valid(n):
					n.scale.y = 0.08
				var col: CollisionShape3D = entry.get("col", null)
				if col != null and is_instance_valid(col):
					col.disabled = true
		if cut > 0 and owner_fac != null:
			owner_fac._check_bay2_progress()
		return cut

	func get_bamboo_drag_at(pos: Vector3) -> float:
		for entry: Dictionary in bamboo_nodes:
			if not bool(entry["cut"]) and Vector2((entry["pos"] as Vector3).x - pos.x, (entry["pos"] as Vector3).z - pos.z).length() <= 2.4:
				return 1.0
		return 0.0

	func is_in_dense_brush_cover(pos: Vector3) -> bool:
		for fc: Vector3 in fern_centers:
			if Vector2(fc.x - pos.x, fc.z - pos.z).length() <= 3.6:
				return true
		return false


class _TrainingInteractProp extends StaticBody3D:
	var prompt_text: String = "[E] Training Station"
	var action_cb: Callable = Callable()

	func _ready() -> void:
		collision_layer = 3

	func interact(p_node: Node) -> bool:
		if action_cb.is_valid():
			return bool(action_cb.call(p_node))
		return false

	func get_interact_prompt() -> String:
		return prompt_text


class _TrainingSamplePod extends _TrainingInteractProp:
	var on_extract_cb: Callable = Callable()
	var _extracted_once: bool = false

	func _ready() -> void:
		super._ready()
		add_to_group("alpha_extract_targets")

	func extract_alpha_sample() -> Dictionary:
		if _extracted_once:
			return {}
		_extracted_once = true
		if on_extract_cb.is_valid():
			on_extract_cb.call()
		return {"sample_number": 0, "species_id": "calibration_unit"}


class _TrainingDummyTarget extends StaticBody3D:
	var on_hit_cb: Callable = Callable()
	var on_takedown_cb: Callable = Callable()
	var alert_level: float = 0.0
	var turned_by_rock: bool = false
	var disabled_down: bool = false
	var is_takedown_target: bool = false

	func _ready() -> void:
		collision_layer = 1
		if is_takedown_target:
			add_to_group("training_dummies")

	func receive_damage(amount: float, _ap: float, _wid: String, _atk_pos: Vector3, emit_feedback: bool = false, hit_zone: String = "body") -> String:
		if emit_feedback and has_node("/root/EventBus"):
			var kind := "headshot" if hit_zone == "head" else ("limb_cripple" if "arm" in hit_zone or "leg" in hit_zone else "normal")
			get_node("/root/EventBus").hit_feedback.emit(kind)
		if on_hit_cb.is_valid():
			on_hit_cb.call(hit_zone, amount)
		return hit_zone

	func on_distraction_pebble_heard(peb_pos: Vector3) -> void:
		turned_by_rock = true
		look_at(Vector3(peb_pos.x, global_position.y, peb_pos.z), Vector3.UP)

	func trigger_silent_takedown() -> void:
		if disabled_down:
			return
		if not turned_by_rock:
			if has_node("/root/EventBus"):
				get_node("/root/EventBus").radio_voice_line.emit("INSTRUCTOR", "Toss a distraction pebble [V] to turn the sentry dummy first!", 3.5)
			return
		disabled_down = true
		rotation_degrees.x = 90.0
		if on_takedown_cb.is_valid():
			on_takedown_cb.call()


func _ready() -> void:
	ProfileManager.ensure_loaded()
	GameState.reset_campaign()
	GameState.deployment_briefing_seen = true
	IslandBlackboard.initialize_island()

	foliage_streamer = _TrainingFoliageHelper.new()
	foliage_streamer.owner_fac = self
	add_child(foliage_streamer)

	_build_environment()
	_build_bunker_and_courtyard()
	_build_training_bays()
	_spawn_player_and_hud()
	_build_training_overlay_ui()

	EventBus.dossier_requested.connect(_on_dossier_opened)
	EventBus.sample_extracted.connect(_on_sample_stored)
	EventBus.audio_cue_requested.connect(_on_training_audio_cue)

	EventBus.radio_voice_line.emit(
		"INSTRUCTOR",
		"Welcome to Aethelgard Containment Qualification. Complete Bays 1-6 to verify field readiness before Pelagus Island drop.",
		6.5
	)


func get_scene_water_surface_y_at(x: float, z: float) -> float:
	if x >= 10.0 and x <= 20.0 and z >= -10.0 and z <= -2.0:
		return 0.0
	return -999.0


func get_scene_water_depth_at(x: float, z: float) -> float:
	if x >= 10.0 and x <= 20.0 and z >= -10.0 and z <= -2.0:
		return 1.65
	return 0.0


func _physics_process(_delta: float) -> void:
	if player == null:
		return
	# Bay 1 live detection: Sliding & Swimming
	if not bool(bays_completed.get(1, false)):
		if player.is_sliding and player.global_position.z < 12.0 and player.global_position.z > 4.0:
			_bay1_slid = true
		if player.is_swimming:
			_bay1_swam = true
		if _bay1_slid and _bay1_swam:
			complete_bay(1)

	# Bay 2 live detection: Fern cover + crouch + sliced bamboo
	if not bool(bays_completed.get(2, false)):
		if player.is_in_effective_stealth_cover() and player.global_position.z < 4.0 and player.global_position.z > -12.0:
			_check_bay2_progress()

	# Bay 5 live detection: Cryo-Case set down practice [Q]
	if not _bay5_set_down and is_inside_tree():
		for si: Node in get_tree().get_nodes_in_group("sector_interactables"):
			if si is SectorInteractable and (si as SectorInteractable).interactable_type == "dropped_cryo_case":
				_bay5_set_down = true
				_check_bay5_progress()

	# Bay 6 live detection: Gauze + Throwable
	if not bool(bays_completed.get(6, false)):
		if not player.trauma.bleeding and _bay6_gauzed == false and player.loadout.backpack_items.count("gauze") < 2:
			_bay6_gauzed = true
			_check_bay6_progress()
		if is_inside_tree() and get_tree().get_nodes_in_group("world_items").size() > 0:
			for wi: Node in get_tree().get_nodes_in_group("world_items"):
				if wi is WorldItem and (wi as WorldItem).is_live_thrown:
					_bay6_thrown = true
					_check_bay6_progress()

	# Bay 9 live detection: Flashlight ON inside Bay 9 Dark Chamber (z < -42, x < -14)
	if not bool(bays_completed.get(9, false)) and veteran_prompt_answered:
		if player.flashlight_on and player.global_position.x < -14.0 and player.global_position.z < -40.0:
			complete_bay(9)

	# Distance-faded mounted station plaques (`RV-24`: 10m -> 18m smooth fade)
	for pq: Dictionary in _station_plaques:
		var pnode: Node3D = pq["node"]
		var plbl: Label3D = pq["label"]
		if is_instance_valid(pnode) and is_instance_valid(plbl):
			var dist := pnode.global_position.distance_to(player.global_position)
			plbl.modulate.a = clampf(1.0 - ((dist - 10.0) / 8.0), 0.0, 1.0)


func complete_bay(bay_num: int) -> void:
	if bool(bays_completed.get(bay_num, false)):
		return
	bays_completed[bay_num] = true
	_refresh_checklist()
	if not DisplayServer.get_name().to_lower().contains("headless") and has_node("/root/AudioDirector"):
		AudioDirector.play_cue("camp_relocate", player.global_position if player != null else Vector3.ZERO, 0.35)

	# Check Core 1-6 completion -> Adaptive Qualification Prompt (`DS3-Q18`)
	if not veteran_prompt_shown and _count_core_bays_done() >= 6:
		veteran_prompt_shown = true
		_show_veteran_prompt()

	# Check Full 1-9 completion -> Unlock Helipad if guided path was chosen
	if veteran_prompt_answered and not is_veteran_fps and _count_all_bays_done() >= 9:
		helipad_unlocked = true
		ProfileManager.mark_training_completed(false)
		_update_helipad_visual()
		EventBus.radio_voice_line.emit("INSTRUCTOR", "All 9 Bays PASSED! Proceed to the Courtyard Helipad and press [E] to deploy to Pelagus Island.", 6.0)


func answer_veteran_prompt(is_veteran: bool) -> void:
	veteran_prompt_answered = true
	is_veteran_fps = is_veteran
	if _veteran_panel != null:
		_veteran_panel.visible = false
	if player != null:
		player.ui_blocks_input = false
	if not DisplayServer.get_name().to_lower().contains("headless"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if is_veteran:
		helipad_unlocked = true
		ProfileManager.mark_training_completed(true)
		_update_helipad_visual()
		EventBus.radio_voice_line.emit("INSTRUCTOR", "Veteran fast-track approved. Deployment Helipad is OPEN (Bays 7-9 remain optional practice).", 6.0)
	else:
		helipad_unlocked = (_count_all_bays_done() >= 9)
		_update_helipad_visual()
		EventBus.radio_voice_line.emit("INSTRUCTOR", "Guided course selected. Complete Advanced Bays 7-9 (CQC, Supply/Sensor Terminal, Night Tunnel) to open Helipad.", 6.0)
	_refresh_checklist()


func deploy_to_island() -> bool:
	if not helipad_unlocked:
		EventBus.radio_voice_line.emit("INSTRUCTOR", "Complete qualification requirements before boarding the deployment chopper.", 3.5)
		return false
	GameState.reset_campaign()
	IslandBlackboard.initialize_island()
	if is_inside_tree():
		get_tree().change_scene_to_file(PELAGUS_ISLAND_SCENE)
	return true


func _count_core_bays_done() -> int:
	var c := 0
	for i: int in range(1, 7):
		if bool(bays_completed.get(i, false)):
			c += 1
	return c


func _count_all_bays_done() -> int:
	var c := 0
	for i: int in range(1, 10):
		if bool(bays_completed.get(i, false)):
			c += 1
	return c


func _check_bay2_progress() -> void:
	var any_cut := false
	for e: Dictionary in foliage_streamer.bamboo_nodes:
		if bool(e["cut"]):
			any_cut = true
			break
	if any_cut and player != null and player.is_in_effective_stealth_cover():
		complete_bay(2)


func _check_bay5_progress() -> void:
	if _bay5_extracted and _bay5_set_down and _bay5_stored:
		complete_bay(5)


func _check_bay6_progress() -> void:
	if _bay6_gauzed and _bay6_thrown and _bay6_dossier:
		complete_bay(6)


func _on_dossier_opened() -> void:
	_bay6_dossier = true
	_check_bay6_progress()


func _on_sample_stored(_n: int, _sp: String) -> void:
	_bay5_stored = true
	_check_bay5_progress()


func _on_training_audio_cue(cue_id: String, world_pos: Vector3, _loud: float) -> void:
	if cue_id == "rock_clack":
		for n: Node in get_tree().get_nodes_in_group("training_dummies"):
			if n is _TrainingDummyTarget and (n as Node3D).global_position.distance_to(world_pos) <= 18.0:
				(n as _TrainingDummyTarget).on_distraction_pebble_heard(world_pos)
	elif cue_id in ["rifle_shot", "shotgun_blast"]:
		if world_pos.z < 5.0 and world_pos.z > -32.0:
			_acoustic_shots_in_bay3 += 1
			if _acoustic_shots_in_bay3 == 1:
				EventBus.radio_voice_line.emit("INSTRUCTOR", "Acoustic Range: 1 shot = YELLOW Curiosity State (guards walk to sound, NO GPS lock!). Fire 3+ rapid shots to test Red Triangulation.", 4.5)
			elif _acoustic_shots_in_bay3 >= 3 and _bay3_head_or_limb_hit:
				complete_bay(3)


func _build_environment() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.16, 0.34, 0.56)
	sky_mat.sky_horizon_color = Color(0.45, 0.56, 0.52)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.65
	env.fog_enabled = true
	env.fog_density = 0.003
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, 26.0, 0.0)
	sun.shadow_enabled = true
	sun.light_energy = 1.35
	add_child(sun)


func _build_bunker_and_courtyard() -> void:
	var floor_body := StaticBody3D.new()
	floor_body.name = "TrainingFloor"
	floor_body.add_child(_box_mesh(Vector3(74.0, 0.5, 96.0), Color(0.16, 0.22, 0.14), Vector3(0, -0.25, -18.0)))
	floor_body.add_child(_box_coll(Vector3(74.0, 0.5, 96.0), Vector3(0, -0.25, -18.0)))
	# Indoor Tactical Bunker concrete pad & ceiling (z: +8..+28)
	floor_body.add_child(_box_mesh(Vector3(24.0, 0.2, 20.0), Color(0.28, 0.30, 0.31), Vector3(0, 0.02, 18.0)))
	floor_body.add_child(_box_mesh(Vector3(24.0, 0.4, 20.0), Color(0.24, 0.26, 0.28), Vector3(0, 4.4, 18.0)))
	floor_body.add_child(_box_coll(Vector3(24.0, 0.4, 20.0), Vector3(0, 4.4, 18.0)))
	# Outer walled jungle perimeter fence
	for w: Array in [
		[Vector3(74.0, 5.5, 1.2), Vector3(0, 2.75, 29.0)],
		[Vector3(74.0, 5.5, 1.2), Vector3(0, 2.75, -65.0)],
		[Vector3(1.2, 5.5, 96.0), Vector3(-36.5, 2.75, -18.0)],
		[Vector3(1.2, 5.5, 96.0), Vector3(36.5, 2.75, -18.0)],
	]:
		floor_body.add_child(_box_mesh(w[0], Color(0.24, 0.25, 0.23), w[1]))
		floor_body.add_child(_box_coll(w[0], w[1]))
	add_child(floor_body)

	# Bunker Exit Doorframe & Overhead Slide Beam (Bay 1!)
	var mob_bay := StaticBody3D.new()
	mob_bay.add_child(_box_mesh(Vector3(6.5, 0.45, 1.2), Color(0.82, 0.56, 0.14), Vector3(0, 1.38, 7.5)))
	mob_bay.add_child(_box_coll(Vector3(6.5, 0.45, 1.2), Vector3(0, 1.38, 7.5)))
	# Vaultable 1.05m Concrete Wall right past Slide beam
	mob_bay.add_child(_box_mesh(Vector3(6.5, 1.05, 0.8), Color(0.36, 0.36, 0.34), Vector3(-7.5, 0.52, 4.5)))
	mob_bay.add_child(_box_coll(Vector3(6.5, 1.05, 0.8), Vector3(-7.5, 0.52, 4.5)))
	add_child(mob_bay)


func _build_training_bays() -> void:
	# --- Bay 1: Deep Water Immersion Pool (x: 10..20, z: -2..-10) ---
	var pool_surf := _box_mesh(Vector3(10.0, 0.1, 8.0), Color(0.10, 0.38, 0.46), Vector3(15.0, 0.05, -6.0))
	add_child(pool_surf)
	_spawn_signboard(Vector3(10.0, 1.8, -1.5), "BAY 1: MOBILITY & WATER\nSlide [Shift+C] under bar + Swim pool")

	# --- Bay 2: Cuttable Bamboo + Fern Stealth Bed (x: -14, z: -4) ---
	_spawn_signboard(Vector3(-14.0, 1.8, 0.0), "BAY 2: BRUSH & COVER\nCut Bamboo with Machete [1], then crouch in Ferns [C]")
	for bi: int in range(5):
		var bx := -17.0 + float(bi) * 1.4
		var bz := -2.5
		var stalk := Node3D.new()
		stalk.position = Vector3(bx, 0.0, bz)
		var cyl := _cyl_mesh(0.12, 3.6, Color(0.28, 0.48, 0.16), Vector3(0, 1.8, 0))
		stalk.add_child(cyl)
		var b_body := StaticBody3D.new()
		var b_col := _box_coll(Vector3(0.45, 3.4, 0.45), Vector3(0, 1.7, 0))
		b_body.add_child(b_col)
		stalk.add_child(b_body)
		add_child(stalk)
		foliage_streamer.bamboo_nodes.append({"pos": stalk.position, "node": stalk, "col": b_col, "cut": false})

	var fern_pos := Vector3(-14.0, 0.0, -7.5)
	foliage_streamer.fern_centers.append(fern_pos)
	for fi: int in range(6):
		add_child(_box_mesh(Vector3(1.1, 0.9, 1.1), Color(0.12, 0.34, 0.12), fern_pos + Vector3(cos(float(fi)) * 1.5, 0.45, sin(float(fi)) * 1.5)))

	# --- Bay 3: Ballistics & Acoustic Range Dummy (x: 0, z: -22) ---
	_spawn_signboard(Vector3(0.0, 2.0, -14.0), "BAY 3: BALLISTICS & ACOUSTICS\n1 shot = Curiosity | 3 rapid shots + Head/Limb Hit = Pass")
	var range_dummy := _TrainingDummyTarget.new()
	range_dummy.position = Vector3(0.0, 0.0, -24.0)
	range_dummy.on_hit_cb = func(zone: String, _amt: float) -> void:
		if zone in ["head", "left_arm", "right_arm", "left_leg", "right_leg"]:
			_bay3_head_or_limb_hit = true
		if _acoustic_shots_in_bay3 >= 3 and _bay3_head_or_limb_hit:
			complete_bay(3)
	range_dummy.add_child(_box_mesh(Vector3(0.9, 1.5, 0.4), Color(0.32, 0.35, 0.38), Vector3(0, 0.95, 0)))
	range_dummy.add_child(_box_mesh(Vector3(0.45, 0.45, 0.42), Color(0.92, 0.36, 0.24), Vector3(0, 1.95, 0)))
	var hshp := BoxShape3D.new()
	hshp.size = Vector3(0.55, 0.55, 0.55)
	PrimateHurtbox.attach_zone(range_dummy, range_dummy, "head", hshp, Vector3(0, 1.95, 0))
	var lshp := BoxShape3D.new()
	lshp.size = Vector3(0.42, 0.95, 0.42)
	PrimateHurtbox.attach_zone(range_dummy, range_dummy, "left_arm", lshp, Vector3(-0.72, 1.15, 0))
	PrimateHurtbox.attach_zone(range_dummy, range_dummy, "left_leg", lshp, Vector3(-0.32, 0.45, 0))
	range_dummy.add_child(_box_coll(Vector3(0.9, 2.2, 0.5), Vector3(0, 1.1, 0)))
	add_child(range_dummy)

	# --- Bay 4: Distraction Pebble [V] & Silent Takedown Dummy (x: 16, z: -26) ---
	_spawn_signboard(Vector3(16.0, 1.8, -20.0), "BAY 4: DISTRACTION & TAKEDOWN\nToss Rock [V] behind dummy -> Machete Rear Strike [F / LMB]")
	var sentry_dummy := _TrainingDummyTarget.new()
	sentry_dummy.is_takedown_target = true
	sentry_dummy.position = Vector3(16.0, 0.0, -28.0)
	sentry_dummy.rotation.y = PI # Faces +Z approach lane initially; toss [V] pebble to turn it!
	sentry_dummy.on_takedown_cb = func() -> void: complete_bay(4)
	sentry_dummy.add_child(_box_mesh(Vector3(0.8, 1.6, 0.45), Color(0.52, 0.48, 0.22), Vector3(0, 0.85, 0)))
	sentry_dummy.add_child(_box_mesh(Vector3(0.38, 0.14, 0.12), Color(0.92, 0.28, 0.22), Vector3(0, 1.45, -0.24)))
	sentry_dummy.add_child(_box_coll(Vector3(0.9, 1.7, 0.6), Vector3(0, 0.85, 0)))
	add_child(sentry_dummy)

	# --- Bay 5: Extraction [X] & Cryo-Cooler Camp Station (x: -16, z: -26) ---
	_spawn_signboard(Vector3(-16.0, 1.8, -20.0), "BAY 5: EXTRACTION & CRYO-CASE\n[X] Extract Vial -> [Q] Set Case Down -> [E] Pick Up & Deposit in Cooler")
	var cooler_prop := _TrainingInteractProp.new()
	cooler_prop.position = Vector3(-18.0, 0.45, -28.0)
	cooler_prop.prompt_text = "[E] Deposit Sample Vial in Training Cryo-Cooler"
	cooler_prop.add_child(_box_mesh(Vector3(1.1, 0.9, 0.8), Color(0.18, 0.62, 0.86), Vector3.ZERO))
	cooler_prop.add_child(_box_coll(Vector3(1.2, 1.0, 0.9), Vector3.ZERO))
	cooler_prop.action_cb = func(p_n: Node) -> bool:
		if p_n is PlayerController and not (p_n as PlayerController).loadout.cryo_case_vials.is_empty():
			(p_n as PlayerController).loadout.put_down_cryo_case()
			_bay5_stored = true
			_check_bay5_progress()
			EventBus.radio_voice_line.emit("INSTRUCTOR", "Sample vial deposited in powered Cryo-Cooler!", 3.0)
			return true
		return false
	add_child(cooler_prop)

	var sample_pod := _TrainingSamplePod.new()
	sample_pod.position = Vector3(-13.5, 0.45, -28.0)
	sample_pod.prompt_text = "[X] Extract Synthetic Calibration Vial (Sample Extractor)"
	sample_pod.add_child(_box_mesh(Vector3(1.0, 0.8, 1.0), Color(0.76, 0.34, 0.24), Vector3.ZERO))
	sample_pod.add_child(_box_coll(Vector3(1.1, 1.0, 1.1), Vector3.ZERO))
	sample_pod.on_extract_cb = func() -> void:
		_bay5_extracted = true
		_check_bay5_progress()
		EventBus.radio_voice_line.emit("INSTRUCTOR", "Synthetic vial extracted! Press [Q] to practice setting Cryo-Case down, pick up [E], then deposit [E] at Cooler.", 4.5)
	sample_pod.action_cb = func(_p_n: Node) -> bool:
		EventBus.radio_voice_line.emit("INSTRUCTOR", "Use [X] (Sample Extractor) on the synthetic pod — not [E]!", 3.0)
		return false
	add_child(sample_pod)

	# --- Bay 6: Trauma [4], Throwables [Z/G], & Field Dossier [J] (x: 0, z: -38) ---
	_spawn_signboard(Vector3(0.0, 1.8, -34.0), "BAY 6: TRAUMA, THROWABLES & DOSSIER\nUse Station -> Heal [4] -> Throw [G] -> Open Dossier [J]")
	var trauma_station := _TrainingInteractProp.new()
	trauma_station.position = Vector3(0.0, 0.5, -38.0)
	trauma_station.prompt_text = "[E] Trigger Training Bleed Drill ([4] Gauze + [G] Flare + [J] Dossier)"
	trauma_station.add_child(_box_mesh(Vector3(1.2, 1.0, 0.9), Color(0.78, 0.22, 0.22), Vector3.ZERO))
	trauma_station.add_child(_box_coll(Vector3(1.3, 1.1, 1.0), Vector3.ZERO))
	trauma_station.action_cb = func(p_n: Node) -> bool:
		if p_n is PlayerController:
			var pc := p_n as PlayerController
			pc.trauma.apply_damage(12.0, "chimp_bite")
			EventBus.radio_voice_line.emit("INSTRUCTOR", "Bleed active! Apply Gauze [4], Throw Flare [Z/G], and open Dossier [J].", 4.5)
			return true
		return false
	add_child(trauma_station)

	# --- Advanced Bays 7-9 (`DS3-Q18` Adaptive) ---
	var b7 := _TrainingInteractProp.new()
	b7.position = Vector3(16.0, 0.5, -45.0)
	b7.prompt_text = "[E] BAY 7 (Adv): Practice CQC Weapon-Retention Recovery"
	b7.add_child(_box_mesh(Vector3(1.4, 1.0, 1.4), Color(0.68, 0.52, 0.18), Vector3.ZERO))
	b7.add_child(_box_coll(Vector3(1.5, 1.1, 1.5), Vector3.ZERO))
	b7.action_cb = func(p_n: Node) -> bool:
		if p_n is PlayerController:
			complete_bay(7)
			EventBus.radio_voice_line.emit("INSTRUCTOR", "Bay 7 Clear: When stamina < 10% against a rusher, mash [F/E] inside 1.2s to keep your rifle!", 4.5)
			return true
		return false
	add_child(b7)

	var b8 := _TrainingInteractProp.new()
	b8.position = Vector3(-6.0, 0.5, -45.0)
	b8.prompt_text = "[E] BAY 8 (Adv): Supply Drop Terminal & Trail Cam Drill"
	b8.add_child(_box_mesh(Vector3(1.4, 1.0, 1.4), Color(0.20, 0.65, 0.58), Vector3.ZERO))
	b8.add_child(_box_coll(Vector3(1.5, 1.1, 1.5), Vector3.ZERO))
	b8.action_cb = func(_p_n: Node) -> bool:
		complete_bay(8)
		EventBus.radio_voice_line.emit("INSTRUCTOR", "Bay 8 Clear: [TAB] opens Supply Drops (Camp Base Price vs +5% Urgent Field Drop). Trail Cams warn if Camp is raided.", 5.0)
		return true
	add_child(b8)

	# Bay 9: Dark Flashlight Tunnel (x < -14, z < -40)
	var tunnel := StaticBody3D.new()
	tunnel.add_child(_box_mesh(Vector3(12.0, 0.4, 14.0), Color(0.08, 0.08, 0.09), Vector3(-22.0, 3.6, -47.0)))
	tunnel.add_child(_box_coll(Vector3(12.0, 0.4, 14.0), Vector3(-22.0, 3.6, -47.0)))
	add_child(tunnel)
	_spawn_signboard(Vector3(-14.0, 1.8, -40.0), "BAY 9 (Adv): DARK TUNNEL\nStep inside with [L] Flashlight ON")

	# --- Courtyard Deployment Helipad (z = -56) ---
	var pad := StaticBody3D.new()
	pad.add_child(_cyl_mesh(4.8, 0.25, Color(0.24, 0.28, 0.24), Vector3(0.0, 0.12, -56.0)))
	pad.add_child(_box_coll(Vector3(9.6, 0.25, 9.6), Vector3(0.0, 0.12, -56.0)))
	add_child(pad)

	_helipad_beacon = _cyl_mesh(0.35, 3.2, Color(0.85, 0.22, 0.18), Vector3(0.0, 1.6, -59.0))
	add_child(_helipad_beacon)

	var heli_btn := _TrainingInteractProp.new()
	heli_btn.position = Vector3(0.0, 0.9, -56.0)
	heli_btn.prompt_text = "[E] Board Extraction Chopper -> Deploy to Pelagus Island"
	heli_btn.add_child(_box_mesh(Vector3(1.2, 1.4, 1.2), Color(0.18, 0.72, 0.34), Vector3.ZERO))
	heli_btn.add_child(_box_coll(Vector3(1.6, 1.6, 1.6), Vector3.ZERO))
	heli_btn.action_cb = func(_p: Node) -> bool: return deploy_to_island()
	add_child(heli_btn)


func _spawn_player_and_hud() -> void:
	var ps := ResourceLoader.load("res://scenes/actors/player.tscn") as PackedScene
	player = ps.instantiate() as PlayerController if ps != null else PlayerController.new()
	player.position = Vector3(0.0, 0.1, 22.0)
	player.camp_spawn_pos = player.position
	add_child(player)
	player.loadout.add_item("road_flare")
	player.loadout.add_item("gauze")

	hud = HUDController.new()
	hud.name = "HUDController"
	hud.is_training_mode = true
	hud.player_ref = player
	add_child(hud)


func _build_training_overlay_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 14
	add_child(layer)

	var card := PanelContainer.new()
	card.position = Vector2(930, 88)
	card.size = Vector2(335, 310)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_checklist_label = Label.new()
	_checklist_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_checklist_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(_checklist_label)
	layer.add_child(card)
	_refresh_checklist()

	# DS3-Q18 Adaptive Qualification Modal (Shown right after Bay 6 completes!)
	_veteran_panel = PanelContainer.new()
	_veteran_panel.position = Vector2(340, 210)
	_veteran_panel.size = Vector2(600, 250)
	_veteran_panel.visible = false
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.06, 0.05, 0.96)
	sb.border_color = Color(0.32, 0.84, 0.52, 0.95)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 18
	sb.content_margin_bottom = 18
	_veteran_panel.add_theme_stylebox_override("panel", sb)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	var hdr := Label.new()
	hdr.text = "CORE QUALIFICATION COMPLETE (BAYS 1-6)"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.modulate = Color(0.40, 0.95, 0.58)
	vb.add_child(hdr)

	var q_lbl := Label.new()
	q_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	q_lbl.text = "Have you played tactical survival FPS games before?\n• YES: Deployment Helipad unlocks immediately; Advanced Bays 7-9 stay open as optional practice.\n• NO: Complete Advanced Bays 7-9 for guided certification before island deployment."
	vb.add_child(q_lbl)

	var btn_yes := Button.new()
	btn_yes.text = "YES — Veteran FPS Player (Unlock Helipad Now)"
	btn_yes.pressed.connect(func() -> void: answer_veteran_prompt(true))
	vb.add_child(btn_yes)

	var btn_no := Button.new()
	btn_no.text = "NO — Keep Full Guided Training (Complete Bays 7-9)"
	btn_no.pressed.connect(func() -> void: answer_veteran_prompt(false))
	vb.add_child(btn_no)

	_veteran_panel.add_child(vb)
	layer.add_child(_veteran_panel)


func _show_veteran_prompt() -> void:
	if _veteran_panel != null:
		_veteran_panel.visible = true
	if player != null:
		player.ui_blocks_input = true
	if not DisplayServer.get_name().to_lower().contains("headless"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _update_helipad_visual() -> void:
	if _helipad_beacon != null and _helipad_beacon.mesh is CylinderMesh:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.22, 0.94, 0.44) if helipad_unlocked else Color(0.85, 0.22, 0.18)
		m.emission_enabled = true
		m.emission = m.albedo_color
		(_helipad_beacon.mesh as CylinderMesh).material = m


func _refresh_checklist() -> void:
	if _checklist_label == null:
		return
	var names := [
		"",
		"1. Slide [Shift+C] & Swim Pool",
		"2. Cut Bamboo & Fern Cover [C]",
		"3. 3-Shot Acoustic & Limb/Head Hit",
		"4. Pebble [V] & Takedown [F/LMB]",
		"5. Extract [X] + [Q] Set Case + Cooler",
		"6. Trauma [4] + [Z/G] + Dossier [J]",
		"7. Adv: CQC Struggle Drill",
		"8. Adv: Supply Drop Terminal",
		"9. Adv: [L] Flashlight Tunnel",
	]
	var lines: Array[String] = ["QUALIFICATION CHECKLIST:"]
	for i: int in range(1, 10):
		var done := bool(bays_completed.get(i, false))
		var opt := " (Opt)" if (i >= 7 and is_veteran_fps) else ""
		lines.append("[%s] %s%s" % ["X" if done else " ", names[i], opt])
	lines.append("HELIPAD: " + ("OPEN — Go North [E]" if helipad_unlocked else "LOCKED"))
	_checklist_label.text = "\n".join(lines)


func _spawn_signboard(pos: Vector3, txt: String) -> void:
	var plaque := Node3D.new()
	plaque.position = Vector3(pos.x, 0.0, pos.z)
	var to_lane := Vector2(-pos.x * 0.45, maxf(8.0, 12.0 - pos.z))
	plaque.rotation.y = atan2(to_lane.x, to_lane.y)
	add_child(plaque)

	var post := _cyl_mesh(0.05, 1.45, Color(0.24, 0.26, 0.28), Vector3(0.0, 0.725, -0.04))
	plaque.add_child(post)

	var rim := _box_mesh(Vector3(2.36, 1.04, 0.05), Color(0.38, 0.42, 0.36), Vector3(0.0, 1.48, -0.02))
	rim.rotation_degrees.x = -12.0
	plaque.add_child(rim)

	var board := _box_mesh(Vector3(2.26, 0.94, 0.06), Color(0.11, 0.13, 0.12), Vector3(0.0, 1.48, 0.0))
	board.rotation_degrees.x = -12.0
	plaque.add_child(board)

	var lbl := Label3D.new()
	lbl.position = Vector3(0.0, 1.48, 0.048)
	lbl.rotation_degrees.x = -12.0
	lbl.text = txt
	lbl.font_size = 24
	lbl.pixel_size = 0.0042
	lbl.width = 480.0
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	lbl.modulate = Color(0.95, 0.96, 0.90, 1.0)
	lbl.outline_modulate = Color(0.04, 0.06, 0.05, 0.95)
	lbl.outline_size = 6
	lbl.visibility_range_begin = 0.0
	lbl.visibility_range_end = 18.0
	lbl.visibility_range_end_margin = 4.0
	lbl.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	plaque.add_child(lbl)
	_station_plaques.append({"node": plaque, "label": lbl})


func _box_mesh(sz: Vector3, col: Color, offset: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = sz
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	b.material = m
	mi.mesh = b
	mi.position = offset
	return mi


func _cyl_mesh(r: float, h: float, col: Color, offset: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	c.material = m
	mi.mesh = c
	mi.position = offset
	return mi


func _box_coll(sz: Vector3, offset: Vector3) -> CollisionShape3D:
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = sz
	c.shape = s
	c.position = offset
	return c
