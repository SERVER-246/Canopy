class_name MainMenu
extends Node3D

## Atmospheric Single-Player Title Menu for CANOPY (`DS3-Q25-A`).
## Features a live 3D dusk jungle backdrop camera and clean single-player deployment flow
## that routes first-time contractors into the Pre-Deployment Training Facility (`P6`).

const PELAGUS_ISLAND_SCENE := "res://scenes/world/pelagus_island.tscn"
const TRAINING_FACILITY_SCENE := "res://scenes/world/training_facility.tscn"

var _backdrop_cam: Camera3D = null
var _ui_layer: CanvasLayer = null
var _settings_panel: PanelContainer = null
var _deploy_btn: Button = null
var _continue_btn: Button = null
var _status_label: Label = null
var _hardcore_chk: CheckBox = null
var _flare_glow: OmniLight3D = null
var _flare_sparks: Array[MeshInstance3D] = []
var _sway_time: float = 0.0


func _ready() -> void:
	ProfileManager.ensure_loaded()
	if not DisplayServer.get_name().to_lower().contains("headless"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_build_3d_backdrop()
	_build_menu_ui()


func _process(delta: float) -> void:
	_sway_time += delta
	if _backdrop_cam != null:
		_backdrop_cam.position.x = sin(_sway_time * 0.18) * 1.4
		_backdrop_cam.position.y = 2.6 + sin(_sway_time * 0.31) * 0.18
		_backdrop_cam.rotation.y = sin(_sway_time * 0.12) * 0.08
	if _flare_glow != null:
		_flare_glow.light_energy = 3.6 + sin(_sway_time * 19.0) * 0.35 + cos(_sway_time * 31.0) * 0.2
	for i: int in range(_flare_sparks.size()):
		var sp := _flare_sparks[i]
		if is_instance_valid(sp):
			var phase := fmod(_sway_time * 1.6 + float(i) * 0.23, 1.0)
			sp.position = Vector3(
				0.14 + sin(_sway_time * 4.5 + float(i)) * 0.06 * (1.0 + phase),
				0.06 + phase * 0.72,
				cos(_sway_time * 3.8 + float(i) * 1.7) * 0.05 * (1.0 + phase)
			)
			var s := lerpf(1.0, 0.25, phase)
			sp.scale = Vector3.ONE * s


func _build_3d_backdrop() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.02, 0.04, 0.07)
	sky_mat.sky_horizon_color = Color(0.18, 0.14, 0.10)
	sky_mat.ground_bottom_color = Color(0.02, 0.03, 0.02)
	sky_mat.ground_horizon_color = Color(0.06, 0.08, 0.05)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.32
	env.fog_enabled = true
	env.fog_density = 0.022
	env.fog_light_color = Color(0.12, 0.16, 0.14)
	we.environment = env
	add_child(we)

	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-28.0, 32.0, 0.0)
	moon.light_color = Color(0.55, 0.68, 0.92)
	moon.light_energy = 0.45
	add_child(moon)

	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(90, 90)
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.06, 0.11, 0.07)
	fm.roughness = 0.95
	plane.material = fm
	floor_mesh.mesh = plane
	add_child(floor_mesh)

	var bark_mat := StandardMaterial3D.new()
	bark_mat.albedo_color = Color(0.14, 0.10, 0.07)
	var leaf_mat := StandardMaterial3D.new()
	leaf_mat.albedo_color = Color(0.07, 0.18, 0.08)

	var rng := RandomNumberGenerator.new()
	rng.seed = 20261218
	for i: int in range(32):
		var tx := rng.randf_range(-24.0, 24.0)
		var tz := rng.randf_range(-28.0, -3.5)
		if absf(tx) < 2.4 and tz > -10.0:
			continue
		var th := rng.randf_range(8.5, 14.0)
		var trunk := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.25
		cyl.bottom_radius = 0.45
		cyl.height = th
		cyl.material = bark_mat
		trunk.mesh = cyl
		trunk.position = Vector3(tx, th * 0.5, tz)
		add_child(trunk)

		var crown := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 2.6
		sp.height = 3.2
		sp.material = leaf_mat
		crown.mesh = sp
		crown.position = Vector3(tx, th, tz)
		add_child(crown)

	# Warm amber road flare light illuminating the mist ahead (`RV-20`)
	_flare_glow = OmniLight3D.new()
	_flare_glow.position = Vector3(3.2, 0.8, -7.5)
	_flare_glow.light_color = Color(1.0, 0.38, 0.14)
	_flare_glow.light_energy = 3.8
	_flare_glow.omni_range = 16.0
	add_child(_flare_glow)

	_build_flare_and_camp_backdrop(leaf_mat)

	_backdrop_cam = Camera3D.new()
	_backdrop_cam.position = Vector3(0.0, 2.6, 2.0)
	_backdrop_cam.rotation_degrees = Vector3(-4.0, 0.0, 0.0)
	_backdrop_cam.fov = 68.0
	_backdrop_cam.current = true
	add_child(_backdrop_cam)


func _build_menu_ui() -> void:
	_ui_layer = CanvasLayer.new()
	_ui_layer.layer = 10
	add_child(_ui_layer)

	var left_card := PanelContainer.new()
	left_card.position = Vector2(64, 110)
	left_card.size = Vector2(450, 500)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.05, 0.04, 0.84)
	sb.border_color = Color(0.28, 0.68, 0.42, 0.9)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 24
	sb.content_margin_right = 24
	sb.content_margin_top = 24
	sb.content_margin_bottom = 24
	left_card.add_theme_stylebox_override("panel", sb)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)

	var title := Label.new()
	title.text = "C A N O P Y"
	title.add_theme_font_size_override("font_size", 40)
	title.modulate = Color(0.86, 0.96, 0.88)
	vb.add_child(title)

	var sub := Label.new()
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.modulate = Color(0.68, 0.82, 0.72)
	sub.text = "PELAGUS SANCTUARY ISLAND  |  SINGLE-PLAYER SURVIVAL HUNT\nHarvest 10 Alpha Neural Samples. Don't teach the canopy twice."
	vb.add_child(sub)

	_deploy_btn = Button.new()
	_deploy_btn.custom_minimum_size = Vector2(0, 44)
	_deploy_btn.pressed.connect(trigger_deploy)
	vb.add_child(_deploy_btn)

	_continue_btn = Button.new()
	_continue_btn.custom_minimum_size = Vector2(0, 40)
	_continue_btn.text = "CONTINUE CONTRACT"
	_continue_btn.disabled = not has_continue_save()
	_continue_btn.pressed.connect(trigger_continue)
	vb.add_child(_continue_btn)

	var train_btn := Button.new()
	train_btn.custom_minimum_size = Vector2(0, 40)
	train_btn.text = "TACTICAL TRAINING FACILITY"
	train_btn.pressed.connect(trigger_training)
	vb.add_child(train_btn)

	var settings_btn := Button.new()
	settings_btn.custom_minimum_size = Vector2(0, 40)
	settings_btn.text = "SETTINGS & CONTROLS"
	settings_btn.pressed.connect(func() -> void:
		if _settings_panel != null:
			_settings_panel.visible = not _settings_panel.visible
	)
	vb.add_child(settings_btn)

	var quit_btn := Button.new()
	quit_btn.custom_minimum_size = Vector2(0, 40)
	quit_btn.text = "QUIT"
	quit_btn.pressed.connect(func() -> void: get_tree().quit(0))
	vb.add_child(quit_btn)

	_status_label = Label.new()
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.modulate = Color(0.84, 0.88, 0.62)
	vb.add_child(_status_label)

	left_card.add_child(vb)
	_ui_layer.add_child(left_card)
	_build_settings_modal()
	_refresh_profile_ui()


func _build_settings_modal() -> void:
	_settings_panel = PanelContainer.new()
	_settings_panel.position = Vector2(560, 88)
	_settings_panel.size = Vector2(620, 544)
	_settings_panel.visible = false
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.06, 0.05, 0.94)
	sb.border_color = Color(0.45, 0.78, 0.55, 0.9)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 18
	sb.content_margin_bottom = 18
	_settings_panel.add_theme_stylebox_override("panel", sb)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	var hdr := Label.new()
	hdr.text = "PRE-DEPLOYMENT SETTINGS"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(hdr)

	_add_slider(vb, "Master Volume", 0.0, 1.0, 0.05, ProfileManager.master_volume, func(v: float) -> void:
		ProfileManager.master_volume = v
		ProfileManager.save_profile()
	)
	_add_slider(vb, "SFX Volume", 0.0, 1.0, 0.05, ProfileManager.sfx_volume, func(v: float) -> void:
		ProfileManager.sfx_volume = v
		ProfileManager.save_profile()
	)
	_add_slider(vb, "Radio Voice Volume", 0.0, 1.0, 0.05, ProfileManager.voice_volume, func(v: float) -> void:
		ProfileManager.voice_volume = v
		ProfileManager.save_profile()
	)
	_add_slider(vb, "Field of View (FOV)", 65.0, 105.0, 1.0, ProfileManager.fov, func(v: float) -> void:
		ProfileManager.fov = v
		ProfileManager.save_profile()
	)

	_add_check(vb, "Invert Y-Axis", ProfileManager.invert_y, func(on: bool) -> void:
		ProfileManager.invert_y = on
		ProfileManager.save_profile()
	)
	_add_check(vb, "VSync Enabled", ProfileManager.vsync_enabled, func(on: bool) -> void:
		ProfileManager.vsync_enabled = on
		ProfileManager.save_profile()
	)
	_add_check(vb, "Show X Hitmarkers", ProfileManager.show_hitmarkers, func(on: bool) -> void:
		ProfileManager.show_hitmarkers = on
		ProfileManager.save_profile()
	)
	_add_check(vb, "Show Directional Damage Arcs", ProfileManager.show_damage_arcs, func(on: bool) -> void:
		ProfileManager.show_damage_arcs = on
		ProfileManager.save_profile()
	)
	_hardcore_chk = _add_check(vb, "Hardcore: Hide Stealth HUD" if ProfileManager.campaign_completed_once else "Hardcore Stealth HUD (Unlock on 1st Completion)", ProfileManager.hardcore_hide_stealth_hud and ProfileManager.campaign_completed_once, func(on: bool) -> void:
		ProfileManager.hardcore_hide_stealth_hud = on
		ProfileManager.save_profile()
	)
	_hardcore_chk.disabled = not ProfileManager.campaign_completed_once

	var reset_qual_btn := Button.new()
	reset_qual_btn.text = "Reset Qualification (Replay Training)"
	reset_qual_btn.pressed.connect(func() -> void:
		ProfileManager.training_completed = false
		ProfileManager.veteran_fps_selected = false
		ProfileManager.save_profile()
		_refresh_profile_ui()
	)
	vb.add_child(reset_qual_btn)

	var ctrl := Label.new()
	ctrl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ctrl.modulate = Color(0.78, 0.88, 0.80)
	ctrl.text = "KEYBINDS: [WASD] Move | [Shift+C] Slide | [Space] Vault | [F] Takedown | [L] Flashlight | [Z/Wheel+G] Select/Throw | [V] Pebble | [Q] Set Down Case | [J] Dossier | [M] Map | [TAB] Supply"
	vb.add_child(ctrl)

	var close_b := Button.new()
	close_b.text = "Close Settings"
	close_b.pressed.connect(func() -> void: _settings_panel.visible = false)
	vb.add_child(close_b)

	_settings_panel.add_child(vb)
	_ui_layer.add_child(_settings_panel)


func _refresh_profile_ui() -> void:
	if _deploy_btn != null:
		_deploy_btn.text = "DEPLOY TO PELAGUS" + (" (Starts Training Bay)" if not ProfileManager.training_completed else "")
	if _status_label != null:
		var qual_txt := "Qualification: GRADUATED" if ProfileManager.training_completed else "Qualification: PENDING"
		var camp_txt := "Hardcore Stealth HUD: UNLOCKED" if ProfileManager.campaign_completed_once else "Complete Campaign once to unlock Hardcore Stealth HUD"
		_status_label.text = "%s\n%s" % [qual_txt, camp_txt]
	if _hardcore_chk != null:
		_hardcore_chk.text = "Hardcore: Hide Stealth HUD" if ProfileManager.campaign_completed_once else "Hardcore Stealth HUD (Unlock on 1st Completion)"
		_hardcore_chk.disabled = not ProfileManager.campaign_completed_once
		_hardcore_chk.button_pressed = ProfileManager.hardcore_hide_stealth_hud and ProfileManager.campaign_completed_once


func _build_flare_and_camp_backdrop(leaf_mat: StandardMaterial3D) -> void:
	# 1) Physical burning road-flare prop + embers at (3.2, 0.0, -7.5)
	var flare_root := Node3D.new()
	flare_root.name = "RoadFlareProp"
	flare_root.position = Vector3(3.2, 0.0, -7.5)
	add_child(flare_root)

	var tube := MeshInstance3D.new()
	var tube_cyl := CylinderMesh.new()
	tube_cyl.top_radius = 0.035
	tube_cyl.bottom_radius = 0.038
	tube_cyl.height = 0.34
	var tube_mat := StandardMaterial3D.new()
	tube_mat.albedo_color = Color(0.76, 0.14, 0.12)
	tube_mat.roughness = 0.65
	tube_cyl.material = tube_mat
	tube.mesh = tube_cyl
	tube.position = Vector3(0.0, 0.04, 0.0)
	tube.rotation_degrees = Vector3(0.0, 18.0, 86.0)
	flare_root.add_child(tube)

	var tip := MeshInstance3D.new()
	var tip_sph := SphereMesh.new()
	tip_sph.radius = 0.055
	tip_sph.height = 0.10
	var tip_mat := StandardMaterial3D.new()
	tip_mat.albedo_color = Color(1.0, 0.72, 0.34)
	tip_mat.emission_enabled = true
	tip_mat.emission = Color(1.0, 0.40, 0.12)
	tip_mat.emission_energy_multiplier = 4.6
	tip_sph.material = tip_mat
	tip.mesh = tip_sph
	tip.position = Vector3(0.16, 0.05, 0.0)
	flare_root.add_child(tip)

	var spark_mat := StandardMaterial3D.new()
	spark_mat.albedo_color = Color(1.0, 0.62, 0.20)
	spark_mat.emission_enabled = true
	spark_mat.emission = Color(1.0, 0.48, 0.12)
	spark_mat.emission_energy_multiplier = 3.8
	_flare_sparks.clear()
	for si: int in range(6):
		var sp_mi := MeshInstance3D.new()
		var sp_b := BoxMesh.new()
		sp_b.size = Vector3(0.022, 0.022, 0.022)
		sp_b.material = spark_mat
		sp_mi.mesh = sp_b
		sp_mi.position = Vector3(0.15, 0.10 + float(si) * 0.10, 0.0)
		flare_root.add_child(sp_mi)
		_flare_sparks.append(sp_mi)

	if not DisplayServer.get_name().to_lower().contains("headless"):
		var embers := CPUParticles3D.new()
		embers.position = Vector3(0.16, 0.06, 0.0)
		embers.amount = 18
		embers.lifetime = 0.9
		embers.direction = Vector3(0.0, 1.0, 0.0)
		embers.spread = 28.0
		embers.initial_velocity_min = 0.6
		embers.initial_velocity_max = 1.6
		embers.gravity = Vector3(0.0, -0.4, 0.0)
		var em_mesh := BoxMesh.new()
		em_mesh.size = Vector3(0.024, 0.024, 0.024)
		em_mesh.material = spark_mat
		embers.mesh = em_mesh
		flare_root.add_child(embers)

	# 2) Weathered Aethelgard Supply Crate prop beside flare
	var crate_root := Node3D.new()
	crate_root.name = "WeatheredSupplyCrate"
	crate_root.position = Vector3(2.35, 0.0, -8.25)
	crate_root.rotation_degrees.y = -24.0
	add_child(crate_root)
	var crate_mat := StandardMaterial3D.new()
	crate_mat.albedo_color = Color(0.22, 0.25, 0.18)
	crate_mat.roughness = 0.88
	var crate_box := MeshInstance3D.new()
	var cb := BoxMesh.new()
	cb.size = Vector3(0.88, 0.56, 0.62)
	cb.material = crate_mat
	crate_box.mesh = cb
	crate_box.position = Vector3(0.0, 0.28, 0.0)
	crate_root.add_child(crate_box)
	var band := MeshInstance3D.new()
	var bb := BoxMesh.new()
	bb.size = Vector3(0.90, 0.07, 0.64)
	var band_mat := StandardMaterial3D.new()
	band_mat.albedo_color = Color(0.76, 0.42, 0.10)
	bb.material = band_mat
	band.mesh = bb
	band.position = Vector3(0.0, 0.40, 0.0)
	crate_root.add_child(band)

	# 3) Ground fern clusters around the flare & clearing edge
	var fern_coords: Array[Vector3] = [
		Vector3(1.6, 0.0, -6.5),
		Vector3(4.1, 0.0, -6.8),
		Vector3(3.8, 0.0, -8.6),
		Vector3(1.2, 0.0, -9.2),
		Vector3(-2.4, 0.0, -7.8),
	]
	for fc: Vector3 in fern_coords:
		var cluster := Node3D.new()
		cluster.position = fc
		add_child(cluster)
		for fi: int in range(5):
			var frond := MeshInstance3D.new()
			var fb := BoxMesh.new()
			fb.size = Vector3(0.24, 0.04, 0.85)
			fb.material = leaf_mat
			frond.mesh = fb
			var ang := (float(fi) / 5.0) * TAU
			frond.position = Vector3(cos(ang) * 0.25, 0.22, sin(ang) * 0.25)
			frond.rotation_degrees = Vector3(-28.0, rad_to_deg(ang), 0.0)
			cluster.add_child(frond)

	# 4) Distant Forward Camp A-frame tent silhouette in the mist (open right viewport)
	var camp_sil := Node3D.new()
	camp_sil.name = "DistantForwardCampTent"
	camp_sil.position = Vector3(6.2, 0.0, -15.5)
	camp_sil.rotation_degrees.y = -24.0
	add_child(camp_sil)

	var canvas_mat := StandardMaterial3D.new()
	canvas_mat.albedo_color = Color(0.14, 0.18, 0.14)
	canvas_mat.roughness = 0.92
	for side_sgn: float in [-1.0, 1.0]:
		var wall := MeshInstance3D.new()
		var wb := BoxMesh.new()
		wb.size = Vector3(2.4, 0.08, 3.8)
		wb.material = canvas_mat
		wall.mesh = wb
		wall.position = Vector3(side_sgn * 0.82, 1.05, 0.0)
		wall.rotation_degrees.z = -side_sgn * 44.0
		camp_sil.add_child(wall)
	var ridge := MeshInstance3D.new()
	var rb := CylinderMesh.new()
	rb.top_radius = 0.05
	rb.bottom_radius = 0.05
	rb.height = 4.1
	var pole_mat := StandardMaterial3D.new()
	pole_mat.albedo_color = Color(0.24, 0.26, 0.26)
	rb.material = pole_mat
	ridge.mesh = rb
	ridge.position = Vector3(0.0, 1.88, 0.0)
	ridge.rotation_degrees.x = 90.0
	camp_sil.add_child(ridge)
	var lantern := OmniLight3D.new()
	lantern.position = Vector3(0.0, 0.85, 0.8)
	lantern.light_color = Color(0.98, 0.72, 0.34)
	lantern.light_energy = 1.6
	lantern.omni_range = 7.5
	camp_sil.add_child(lantern)


func has_continue_save() -> bool:
	return FileAccess.file_exists(SaveManager.DEFAULT_SAVE_PATH)


func get_deploy_target_scene() -> String:
	return TRAINING_FACILITY_SCENE if not ProfileManager.training_completed else PELAGUS_ISLAND_SCENE


func trigger_deploy() -> void:
	GameState.reset_campaign()
	IslandBlackboard.initialize_island()
	if is_inside_tree():
		get_tree().change_scene_to_file(get_deploy_target_scene())


func trigger_continue() -> bool:
	if not has_continue_save():
		return false
	if not SaveManager.load_campaign(GameState, IslandBlackboard):
		return false
	AudioDirector.set_audio_upgrade_tier(GameState.audio_upgrade_tier)
	if is_inside_tree():
		get_tree().change_scene_to_file(PELAGUS_ISLAND_SCENE)
	return true


func trigger_training() -> void:
	if is_inside_tree():
		get_tree().change_scene_to_file(TRAINING_FACILITY_SCENE)


func _add_slider(parent: Control, lbl: String, min_v: float, max_v: float, step_v: float, init_v: float, cb: Callable) -> void:
	var row := HBoxContainer.new()
	var l := Label.new()
	l.custom_minimum_size = Vector2(210, 0)
	l.text = "%s: %.2f" % [lbl, init_v]
	row.add_child(l)
	var sl := HSlider.new()
	sl.custom_minimum_size = Vector2(320, 0)
	sl.min_value = min_v
	sl.max_value = max_v
	sl.step = step_v
	sl.value = init_v
	sl.value_changed.connect(func(v: float) -> void:
		l.text = "%s: %.2f" % [lbl, v]
		cb.call(v)
	)
	row.add_child(sl)
	parent.add_child(row)


func _add_check(parent: Control, lbl: String, init_v: bool, cb: Callable) -> CheckBox:
	var chk := CheckBox.new()
	chk.text = lbl
	chk.button_pressed = init_v
	chk.toggled.connect(cb)
	parent.add_child(chk)
	return chk
