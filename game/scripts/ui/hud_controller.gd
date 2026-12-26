class_name HUDController
extends CanvasLayer

## Minimalist Diegetic HUD + Crosshair/Hitmarker + Binocular Mask + Wrapped Radio/F3 Panels
## + Complete Anywhere-via-Radio Supply Terminal (A7) + Solo Struggle / Siege / Water Warnings!

class _ReticleCanvas extends Control:
	var owner_hud: HUDController = null

	func _draw() -> void:
		if owner_hud != null:
			owner_hud._draw_reticle_and_overlays(self)


var player_ref: PlayerController = null
var camp_ref: ForwardCamp = null
var is_training_mode: bool = false

var _status_label: Label = null
var _backpack_label: Label = null
var _telemetry_label: Label = null
var _camp_status_label: Label = null
var _throwable_label: Label = null
var _hp_bar: ProgressBar = null
var _stamina_bar: ProgressBar = null
var _battery_bar: ProgressBar = null
var _compass_bar: Control = null
var _compass_bearing_label: Label = null
var _compass_cardinals: Array[Label] = []
var _compass_landmark_labels: Array[Label] = []
var _alert_banner_label: Label = null
var _prompt_label: Label = null
var _radio_label: Label = null
var _crosshair_h: ColorRect = null
var _crosshair_v: ColorRect = null
var _hit_feedback_label: Label = null
var _bounty_label: Label = null
var _objective_label: Label = null
var _field_log_panel: PanelContainer = null
var _field_log_title: Label = null
var _field_log_body: Label = null
var _briefing_panel: PanelContainer = null
var _binocular_mask_top: ColorRect = null
var _binocular_mask_bottom: ColorRect = null
var _debug_panel: PanelContainer = null
var _debug_label: Label = null
var _shop_panel: PanelContainer = null
var _shop_delivery_btn: Button = null
var _near_player_drop_mode: bool = false
var _bundle_cart: Array[String] = []
var _bundle_status_label: Label = null
var _bundle_drop_btn: Button = null
var _tent_upgrade_btn: Button = null
var _audio_upgrade_btn: Button = null
var _optics_upgrade_btn: Button = null
var _suppressor_upgrade_btn: Button = null
var _nv_upgrade_btn: Button = null
var _map_panel: TacticalMapPanel = null
var _dossier_panel: PanelContainer = null
var _dossier_body: RichTextLabel = null
var _dossier_header_note: Label = null
var _reticle_canvas: _ReticleCanvas = null
var _kia_fade_rect: ColorRect = null
var _kia_fade_label: Label = null
var _kia_fade_timer: float = 0.0
var _screen_fx_overlay: ColorRect = null
var _pause_panel: PanelContainer = null
var _pause_status_label: Label = null
var _sens_value_label: Label = null
var _hardcore_stealth_chk: CheckBox = null
var _trail_log_label: Label = null
var _debug_visible: bool = false
var _radio_clear_timer: float = 0.0
var _hit_flash_timer: float = 0.0
var _last_hit_kind: String = "normal"
var _pain_vignette_alpha: float = 0.0
var _active_damage_arcs: Array[Dictionary] = []
var _spotted_sting_cooldown: float = 0.0
var _bounty_timer: float = 0.0
var _field_log_timer: float = 0.0
var _siege_status_text: String = ""
var _water_warning_text: String = ""
var _weapons_meta: Dictionary = {}
var _gen_running: bool = true
var _gen_fuel_ratio: float = 1.0
var _gen_state_known: bool = false
var _cryo_stored_count: int = 0
var _cryo_spoil_sec: float = 540.0
var _cryo_powered: bool = true
var _cryo_state_known: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	ProfileManager.ensure_loaded()
	_weapons_meta = WeaponRegistry.build_all()
	_build_ui()
	EventBus.radio_voice_line.connect(_on_radio_voice_line)
	EventBus.radio_alarm_chirp.connect(_on_radio_alarm_chirp)
	EventBus.hud_eradication_glitch_triggered.connect(_on_hud_glitch)
	EventBus.hit_feedback.connect(_on_hit_feedback)
	EventBus.player_damaged.connect(_on_player_damaged)
	EventBus.player_respawned.connect(_on_player_respawned)
	EventBus.dossier_requested.connect(toggle_dossier)
	EventBus.research_progress_updated.connect(_on_research_updated)
	EventBus.bounty_awarded.connect(_on_bounty_awarded)
	EventBus.field_log_opened.connect(_on_field_log_opened)
	EventBus.digital_tracking_map_requested.connect(_on_digital_map_requested)
	EventBus.sample_9_siege_status_changed.connect(_on_siege_status)
	EventBus.perimeter_warning_changed.connect(_on_perimeter_warning)
	EventBus.generator_state_changed.connect(_on_generator_state_changed)
	EventBus.cryo_vial_state_changed.connect(_on_cryo_vial_state_changed)
	call_deferred("_maybe_open_deployment_briefing")


func _build_ui() -> void:
	# Binocular ocular bars (shown when B is active — BUG-07 / BUG-12)
	_screen_fx_overlay = ColorRect.new()
	_screen_fx_overlay.color = Color(0.0, 0.0, 0.0, 0.0)
	_screen_fx_overlay.position = Vector2.ZERO
	_screen_fx_overlay.size = Vector2(1280, 720)
	_screen_fx_overlay.visible = false
	add_child(_screen_fx_overlay)

	# Full-viewport non-blocking vector canvas for Stealth Arcs, Cover Vignette, Damage Arcs, X Hitmarkers & Scout Chevrons!
	_reticle_canvas = _ReticleCanvas.new()
	_reticle_canvas.name = "ReticleOverlayCanvas"
	_reticle_canvas.owner_hud = self
	_reticle_canvas.position = Vector2.ZERO
	_reticle_canvas.size = Vector2(1280, 720)
	_reticle_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_reticle_canvas)

	_binocular_mask_top = ColorRect.new()
	_binocular_mask_top.color = Color(0.0, 0.0, 0.0, 0.72)
	_binocular_mask_top.position = Vector2(0, 0)
	_binocular_mask_top.size = Vector2(1280, 95)
	_binocular_mask_top.visible = false
	add_child(_binocular_mask_top)

	_binocular_mask_bottom = ColorRect.new()
	_binocular_mask_bottom.color = Color(0.0, 0.0, 0.0, 0.72)
	_binocular_mask_bottom.position = Vector2(0, 625)
	_binocular_mask_bottom.size = Vector2(1280, 95)
	_binocular_mask_bottom.visible = false
	add_child(_binocular_mask_bottom)

	# Crisp Center Crosshair (BUG-07)
	_crosshair_h = ColorRect.new()
	_crosshair_h.color = Color(0.95, 0.98, 0.95, 0.85)
	_crosshair_h.position = Vector2(634, 359)
	_crosshair_h.size = Vector2(12, 2)
	add_child(_crosshair_h)

	_crosshair_v = ColorRect.new()
	_crosshair_v.color = Color(0.95, 0.98, 0.95, 0.85)
	_crosshair_v.position = Vector2(639, 354)
	_crosshair_v.size = Vector2(2, 12)
	add_child(_crosshair_v)

	_hit_feedback_label = Label.new()
	_hit_feedback_label.position = Vector2(540, 326)
	_hit_feedback_label.size = Vector2(200, 24)
	_hit_feedback_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_hit_feedback_label)

	# Crisp green bounty popup right under the crosshair ("+$75 CARRIER NEUTRALIZED")
	_bounty_label = Label.new()
	_bounty_label.position = Vector2(460, 376)
	_bounty_label.size = Vector2(360, 26)
	_bounty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bounty_label.modulate = Color(0.35, 0.98, 0.52)
	add_child(_bounty_label)

	# Top-right Live Contract & Premise Tracker
	_objective_label = Label.new()
	_objective_label.position = Vector2(895, 10)
	_objective_label.size = Vector2(370, 68)
	_objective_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_objective_label.modulate = Color(0.88, 0.94, 0.86)
	add_child(_objective_label)

	# Minimalist Top Military Compass (Locked Decision #3)
	_build_top_compass()

	# Top-left telemetry (compact 2-line layout strictly left of centered Top Compass!)
	_telemetry_label = Label.new()
	_telemetry_label.position = Vector2(14, 10)
	_telemetry_label.size = Vector2(375, 44)
	add_child(_telemetry_label)

	_camp_status_label = Label.new()
	_camp_status_label.position = Vector2(14, 54)
	_camp_status_label.size = Vector2(375, 22)
	_camp_status_label.modulate = Color(0.76, 0.90, 0.80)
	add_child(_camp_status_label)

	# Top-center urgent alert banner (Sample 9 Siege / Deep Water Warning / Solo 15s Struggle — BUG-14)
	_alert_banner_label = Label.new()
	_alert_banner_label.position = Vector2(240, 78)
	_alert_banner_label.size = Vector2(800, 48)
	_alert_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_alert_banner_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_alert_banner_label)

	# Bottom-left modernized graphical Vitals Bars + Selected Throwable + Backpack
	_hp_bar = _make_hud_bar(Vector2(18, 594), Vector2(150, 12), Color(0.84, 0.22, 0.20))
	_stamina_bar = _make_hud_bar(Vector2(174, 594), Vector2(118, 12), Color(0.24, 0.78, 0.86))
	_battery_bar = _make_hud_bar(Vector2(298, 594), Vector2(92, 12), Color(0.92, 0.76, 0.22))

	_status_label = Label.new()
	_status_label.position = Vector2(18, 610)
	add_child(_status_label)

	_throwable_label = Label.new()
	_throwable_label.position = Vector2(900, 628)
	_throwable_label.size = Vector2(360, 44)
	_throwable_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_throwable_label.modulate = Color(0.96, 0.82, 0.42)
	add_child(_throwable_label)

	_backpack_label = Label.new()
	_backpack_label.position = Vector2(18, 672)
	add_child(_backpack_label)

	# Center interact / binocular readout (wrapped cleanly!)
	_prompt_label = Label.new()
	_prompt_label.position = Vector2(290, 412)
	_prompt_label.size = Vector2(700, 56)
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_prompt_label)

	# Bottom-center Radio "Voice" subtitle (Fixes BUG-08 clipping with fixed width + word wrap!)
	_radio_label = Label.new()
	_radio_label.position = Vector2(200, 540)
	_radio_label.size = Vector2(880, 68)
	_radio_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_radio_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_radio_label)

	# Top-right F3 Live Learning AI Debug Panel (Fixes BUG-09 JSON clipping!)
	_debug_panel = PanelContainer.new()
	_debug_panel.position = Vector2(820, 14)
	_debug_panel.size = Vector2(444, 310)
	_debug_panel.visible = false
	_debug_label = Label.new()
	_debug_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_debug_label.custom_minimum_size = Vector2(424, 290)
	_debug_panel.add_child(_debug_label)
	add_child(_debug_panel)

	# Expanded Anywhere-via-Radio TAB Supply Terminal (Fixes BUG-11 & Locked A7!)
	_build_radio_shop_panel()
	# Real Pause + Save/Load + Sensitivity Menu on Esc
	_build_pause_menu_panel()
	# In-World Field Log Reader & Deployment Dossier
	_build_field_log_and_briefing_panels()
	# Dual Navigation Map Panel ([M] Paper Map in Field / Digital Satellite Map at Base Camp — Locked Q6.4!)
	_map_panel = TacticalMapPanel.new()
	_map_panel.player_ref = player_ref
	_map_panel.camp_ref = camp_ref
	add_child(_map_panel)

	# Two-Stage [J] Containment Research Dossier (DS3-Q20)
	_build_dossier_panel()

	# 22-I 2.5s KIA Blackout Fade Banner
	_kia_fade_rect = ColorRect.new()
	_kia_fade_rect.position = Vector2.ZERO
	_kia_fade_rect.size = Vector2(1280, 720)
	_kia_fade_rect.color = Color(0.0, 0.0, 0.0, 0.88)
	_kia_fade_rect.visible = false
	_kia_fade_label = Label.new()
	_kia_fade_label.position = Vector2(240, 310)
	_kia_fade_label.size = Vector2(800, 96)
	_kia_fade_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_kia_fade_label.modulate = Color(0.96, 0.42, 0.25)
	_kia_fade_label.text = "KIA BLACKOUT (+2 HOURS)\nWAKING AT FORWARD CAMP WITH BACKUP RIFLE — [PACK] DROPPED ON DRY BANK"
	_kia_fade_rect.add_child(_kia_fade_label)
	add_child(_kia_fade_rect)

	# CRITICAL FIX: ColorRect & Control default to MOUSE_FILTER_STOP in Godot 4, which swallowed
	# captured mouse motion at viewport center (640, 360) right on top of the crosshair!
	for child: Node in get_children():
		if child != _shop_panel and child != _pause_panel and child != _briefing_panel and child != _dossier_panel:
			_set_mouse_ignore_recursive(child)


func _set_mouse_ignore_recursive(node: Node) -> void:
	if node is Control:
		(node as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c: Node in node.get_children():
		_set_mouse_ignore_recursive(c)


func _build_top_compass() -> void:
	_compass_bar = Control.new()
	_compass_bar.name = "MinimalistTopCompass"
	_compass_bar.position = Vector2(400, 8)
	_compass_bar.size = Vector2(480, 46)
	_compass_bar.clip_contents = true
	add_child(_compass_bar)

	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.05, 0.04, 0.62)
	bg.size = Vector2(480, 46)
	_compass_bar.add_child(bg)

	var center_tick := ColorRect.new()
	center_tick.color = Color(0.92, 0.96, 0.92, 0.9)
	center_tick.position = Vector2(239, 0)
	center_tick.size = Vector2(2, 7)
	_compass_bar.add_child(center_tick)

	_compass_cardinals.clear()
	for txt: String in ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]:
		var lbl := Label.new()
		lbl.text = txt
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.size = Vector2(36, 20)
		lbl.modulate = Color(0.95, 0.45, 0.35) if txt == "N" else Color(0.84, 0.90, 0.86, 0.88)
		_compass_bar.add_child(lbl)
		_compass_cardinals.append(lbl)

	_compass_landmark_labels.clear()
	for _i: int in range(10):
		var lmk := Label.new()
		lmk.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lmk.size = Vector2(56, 18)
		lmk.visible = false
		_compass_bar.add_child(lmk)
		_compass_landmark_labels.append(lmk)

	_compass_bearing_label = Label.new()
	_compass_bearing_label.position = Vector2(590, 56)
	_compass_bearing_label.size = Vector2(100, 18)
	_compass_bearing_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_compass_bearing_label.modulate = Color(0.82, 0.90, 0.85, 0.85)
	add_child(_compass_bearing_label)


func _update_top_compass() -> void:
	if _compass_bar == null or player_ref == null:
		return
	var show_comp: bool = not _is_hud_modal_covering()
	_compass_bar.visible = show_comp
	_compass_bearing_label.visible = show_comp
	if not show_comp:
		return

	# Azimuth 0 deg = North (-Z), 90 deg = East (+X), 180 deg = South (+Z), 270 deg = West (-X)
	var fwd := -player_ref.global_transform.basis.z
	var yaw_deg: float = fposmod(rad_to_deg(atan2(fwd.x, -fwd.z)), 360.0)
	var card_names: Array[String] = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
	var nearest_card: String = card_names[int(round(yaw_deg / 45.0)) % 8]
	_compass_bearing_label.text = "%03d° %s" % [int(round(yaw_deg)) % 360, nearest_card]

	const HALF_WIDTH: float = 240.0
	const HALF_FOV_DEG: float = 65.0

	for i: int in range(_compass_cardinals.size()):
		var c_deg: float = float(i) * 45.0
		var diff: float = wrapf(c_deg - yaw_deg, -180.0, 180.0)
		var lbl: Label = _compass_cardinals[i]
		if absf(diff) <= HALF_FOV_DEG:
			lbl.visible = true
			lbl.position = Vector2(HALF_WIDTH + (diff / HALF_FOV_DEG) * (HALF_WIDTH - 24.0) - 18.0, 4.0)
		else:
			lbl.visible = false

	# Project active Forward Camp, Clearing Nodes & Act III objectives onto bottom row of compass (zero overlap!)
	var markers: Array[Dictionary] = []
	var scene_root := get_tree().current_scene
	if scene_root != null and scene_root.has_method("get_compass_markers"):
		markers = scene_root.get_compass_markers()
	elif camp_ref != null:
		markers.append({"label": "CAMP", "pos": camp_ref.global_position, "color": Color(0.28, 0.95, 0.45)})

	for idx: int in range(_compass_landmark_labels.size()):
		var mlbl: Label = _compass_landmark_labels[idx]
		if idx >= markers.size():
			mlbl.visible = false
			continue
		var m: Dictionary = markers[idx]
		var m_pos: Vector3 = m["pos"]
		var to_m := m_pos - player_ref.global_position
		var horiz_dist := Vector2(to_m.x, to_m.z).length()
		if horiz_dist < 4.0:
			mlbl.visible = false
			continue
		var m_deg: float = fposmod(rad_to_deg(atan2(to_m.x, -to_m.z)), 360.0)
		var diff: float = wrapf(m_deg - yaw_deg, -180.0, 180.0)
		if absf(diff) <= HALF_FOV_DEG:
			mlbl.visible = true
			mlbl.text = "[%s]" % str(m["label"])
			mlbl.modulate = m.get("color", Color(0.95, 0.85, 0.35))
			mlbl.position = Vector2(HALF_WIDTH + (diff / HALF_FOV_DEG) * (HALF_WIDTH - 28.0) - 28.0, 23.0)
		else:
			mlbl.visible = false


func _build_radio_shop_panel() -> void:
	_shop_panel = PanelContainer.new()
	_shop_panel.position = Vector2(110, 56)
	_shop_panel.size = Vector2(1060, 580)
	_shop_panel.visible = false
	var s_sb := StyleBoxFlat.new()
	s_sb.bg_color = Color(0.04, 0.06, 0.05, 0.95)
	s_sb.border_color = Color(0.32, 0.78, 0.52, 0.95)
	s_sb.set_border_width_all(2)
	s_sb.set_corner_radius_all(6)
	s_sb.content_margin_left = 16
	s_sb.content_margin_right = 16
	s_sb.content_margin_top = 12
	s_sb.content_margin_bottom = 12
	_shop_panel.add_theme_stylebox_override("panel", s_sb)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 6)
	var header := Label.new()
	header.text = "AETHELGARD RADIO SUPPLY TERMINAL [TAB / ESC to close — Parachute Crate + Orange Smoke; Claim <45s!]"
	outer.add_child(header)

	var ledger_sub := Label.new()
	ledger_sub.text = "CHARGED TO CONTRACT #409 LEDGER  |  Corporate Dynamic Risk Surge applies ONLY to Near-Player Field Drops"
	ledger_sub.modulate = Color(0.90, 0.62, 0.22)
	outer.add_child(ledger_sub)

	# Dual-Mode Parachute Delivery Selector (Camp Drop +0% vs. Dynamic Corporate Surge +5% -> +12% -> +20% Near-Player Field Air-Drop!)
	_shop_delivery_btn = Button.new()
	_shop_delivery_btn.text = "DELIVERY MODE: [CAMP DROP — +0% Base Cost]  (Click to switch to NEAR-PLAYER FIELD DROP)"
	_shop_delivery_btn.pressed.connect(func() -> void:
		_near_player_drop_mode = not _near_player_drop_mode
		_refresh_shop_ui()
	)
	outer.add_child(_shop_delivery_btn)

	# Consolidated Supply Bundle Cart Row (`RV-17`: 1 Pod, 1 Heat Spike, 4s Cooldown)
	var bundle_row := HBoxContainer.new()
	bundle_row.add_theme_constant_override("separation", 8)
	_bundle_status_label = Label.new()
	_bundle_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bundle_status_label.modulate = Color(0.95, 0.86, 0.45)
	_bundle_status_label.text = "Bundle Cart (0 items | $0): Click [+] beside items to combine into 1 pod"
	bundle_row.add_child(_bundle_status_label)
	_bundle_drop_btn = Button.new()
	_bundle_drop_btn.text = "DROP BUNDLE"
	_bundle_drop_btn.disabled = true
	_bundle_drop_btn.pressed.connect(func() -> void: _drop_bundle())
	bundle_row.add_child(_bundle_drop_btn)
	var clear_cart_btn := Button.new()
	clear_cart_btn.text = "Clear Cart"
	clear_cart_btn.pressed.connect(func() -> void:
		_bundle_cart.clear()
		_refresh_shop_ui()
	)
	bundle_row.add_child(clear_cart_btn)
	outer.add_child(bundle_row)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(1020, 415)
	outer.add_child(scroll)

	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 14)
	scroll.add_child(cols)

	# Column 1: Weapons & Ammo (Synced dynamically from WeaponRegistry!)
	var c1 := VBoxContainer.new()
	var h1 := Label.new()
	h1.text = "-- WEAPONS & AMMO --"
	c1.add_child(h1)
	for wid: String in ["ammo_crate", "pump_shotgun", "suppressed_pistol", "flare_gun", "tranq_pistol", "carbine_smg", "marksman_rifle"]:
		_add_registry_shop_row(c1, wid)
	cols.add_child(c1)

	# Column 2: Traps & Throwables
	var c2 := VBoxContainer.new()
	var h2 := Label.new()
	h2.text = "-- TRAPS & THROWABLES --"
	c2.add_child(h2)
	for wid2: String in ["frag_grenade", "flashbang", "road_flare", "bear_trap", "claymore", "acoustic_decoy", "propane_tank"]:
		_add_registry_shop_row(c2, wid2)
	cols.add_child(c2)

	# Column 3: Meds, Upgrades & Camp
	var c3 := VBoxContainer.new()
	var h3 := Label.new()
	h3.text = "-- MEDS, UPGRADES & CAMP --"
	c3.add_child(h3)
	for wid3: String in ["gauze", "splint", "stim_pack", "ice_pack", "fuel_jerrycan", "repair_kit"]:
		_add_registry_shop_row(c3, wid3)

	_tent_upgrade_btn = Button.new()
	_tent_upgrade_btn.text = "Reinforce Tent Tier 1 ($220)"
	_tent_upgrade_btn.pressed.connect(func() -> void:
		if camp_ref != null:
			camp_ref.reinforce_tent()
			_refresh_shop_ui()
	)
	c3.add_child(_tent_upgrade_btn)

	_audio_upgrade_btn = Button.new()
	_audio_upgrade_btn.text = "Upgrade Helmet Audio ($180/$320)"
	_audio_upgrade_btn.pressed.connect(func() -> void:
		if camp_ref != null:
			camp_ref.upgrade_audio_filter()
			_refresh_shop_ui()
	)
	c3.add_child(_audio_upgrade_btn)

	_optics_upgrade_btn = Button.new()
	_optics_upgrade_btn.text = "Optics & Scanner Kit ($380)"
	_optics_upgrade_btn.pressed.connect(func() -> void:
		if camp_ref != null:
			camp_ref.upgrade_optics()
			_refresh_shop_ui()
	)
	c3.add_child(_optics_upgrade_btn)

	_suppressor_upgrade_btn = Button.new()
	_suppressor_upgrade_btn.text = "Suppressor Kit ($420)"
	_suppressor_upgrade_btn.pressed.connect(func() -> void:
		if camp_ref != null:
			camp_ref.upgrade_suppressor_kit()
			_refresh_shop_ui()
	)
	c3.add_child(_suppressor_upgrade_btn)

	_nv_upgrade_btn = Button.new()
	_nv_upgrade_btn.text = "Night-Vision Cell ($360)"
	_nv_upgrade_btn.pressed.connect(func() -> void:
		if camp_ref != null:
			camp_ref.upgrade_night_vision_cell()
			_refresh_shop_ui()
	)
	c3.add_child(_nv_upgrade_btn)
	cols.add_child(c3)

	# Column 4: Trail Cam Log & Save/Load
	var c4 := VBoxContainer.new()
	var h4 := Label.new()
	h4.text = "-- RECON & SYSTEM --"
	c4.add_child(h4)
	_add_shop_btn(c4, "Refresh Trail Cam Log", func() -> void: _refresh_trail_log())
	_add_shop_btn(c4, "Save Campaign (JSON)", func() -> void: _save_campaign())
	_add_shop_btn(c4, "Load Saved Campaign", func() -> void: _load_campaign())
	_trail_log_label = Label.new()
	_trail_log_label.custom_minimum_size = Vector2(230, 220)
	_trail_log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_trail_log_label.text = "Trail Cam: No sightings logged."
	c4.add_child(_trail_log_label)
	cols.add_child(c4)

	_shop_panel.add_child(outer)
	add_child(_shop_panel)


func _add_registry_shop_row(parent: Control, item_id: String) -> void:
	var prof: WeaponProfile = _weapons_meta.get(item_id, null)
	var disp := prof.display_name if prof != null else item_id.replace("_", " ").capitalize()
	var cost := prof.shop_cost if prof != null else 50
	var hotkey := " [4]" if item_id == "gauze" else (" [5]" if item_id == "splint" else (" [6]" if item_id == "stim_pack" else ""))
	_add_shop_item_row(parent, "%s%s ($%d)" % [disp, hotkey, cost], item_id)


func _add_shop_item_row(parent: Control, label: String, item_id: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	var buy_btn := Button.new()
	buy_btn.text = label
	buy_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buy_btn.pressed.connect(func() -> void: _order_item(item_id))
	row.add_child(buy_btn)
	var add_btn := Button.new()
	add_btn.text = "+"
	add_btn.tooltip_text = "Add to Bundle Cart"
	add_btn.custom_minimum_size = Vector2(30, 0)
	add_btn.pressed.connect(func() -> void: _add_to_bundle(item_id))
	row.add_child(add_btn)
	parent.add_child(row)


func _add_to_bundle(item_id: String) -> void:
	if _bundle_cart.size() >= 10:
		EventBus.radio_voice_line.emit("SYSTEM", "Bundle Cart full (max 10 items per pod).", 2.5)
		return
	_bundle_cart.append(item_id)
	_refresh_shop_ui()


func _drop_bundle() -> void:
	if camp_ref == null or _bundle_cart.is_empty():
		return
	var drop_pt := camp_ref.global_position + Vector3(5.0, 0.0, 5.0)
	if _near_player_drop_mode and player_ref != null:
		var fwd := -player_ref.global_transform.basis.z
		fwd.y = 0.0
		drop_pt = player_ref.global_position + (fwd.normalized() if fwd.length_squared() > 0.01 else Vector3.FORWARD) * 9.0
	var pod := camp_ref.order_supply_bundle(_bundle_cart, drop_pt, _near_player_drop_mode)
	if pod != null:
		_bundle_cart.clear()
		_refresh_shop_ui()


func _refresh_shop_ui() -> void:
	var surge_mult: float = 1.05
	var surge_pct: int = 5
	if camp_ref != null and camp_ref.has_method("get_near_player_surge_multiplier"):
		surge_mult = float(camp_ref.get_near_player_surge_multiplier())
		surge_pct = int(round((surge_mult - 1.0) * 100.0))
	if _shop_delivery_btn != null:
		if _near_player_drop_mode:
			_shop_delivery_btn.text = "DELIVERY MODE: [NEAR-PLAYER FIELD AIR-DROP (+%d%% Corporate Risk Surge)]  (Click for CAMP DROP +0%%)" % surge_pct
		else:
			_shop_delivery_btn.text = "DELIVERY MODE: [CAMP DROP — +0%% Base Cost]  (Click for NEAR-PLAYER FIELD DROP +%d%%)" % surge_pct

	if _bundle_status_label != null:
		if _bundle_cart.is_empty():
			_bundle_status_label.text = "Bundle Cart (0 items | $0): Click [+] beside items to combine into 1 pod"
		else:
			var base_cost := 0
			var names: Array[String] = []
			for bid: String in _bundle_cart:
				var prof: WeaponProfile = _weapons_meta.get(bid, null)
				if prof != null:
					base_cost += prof.shop_cost
					names.append(prof.display_name.left(14))
			var final_cost := int(ceil(float(base_cost) * surge_mult)) if _near_player_drop_mode else base_cost
			_bundle_status_label.text = "Bundle Cart (%d | $%d): %s" % [_bundle_cart.size(), final_cost, ", ".join(names)]
	if _bundle_drop_btn != null:
		_bundle_drop_btn.disabled = _bundle_cart.is_empty()

	if _tent_upgrade_btn != null:
		var t_lvl := camp_ref.tent_reinforced_level if camp_ref != null else 0
		if t_lvl == 0:
			_tent_upgrade_btn.text = "Reinforce Tent Tier 1 ($220)"
			_tent_upgrade_btn.disabled = false
		elif t_lvl == 1:
			_tent_upgrade_btn.text = "Reinforce Tent Tier 2 ($480)"
			_tent_upgrade_btn.disabled = false
		else:
			_tent_upgrade_btn.text = "[OWNED] Tent Armor Tier 2"
			_tent_upgrade_btn.disabled = true
	if _audio_upgrade_btn != null:
		if GameState.audio_upgrade_tier == 0:
			_audio_upgrade_btn.text = "Upgrade Helmet Audio T1 ($180)"
			_audio_upgrade_btn.disabled = false
		elif GameState.audio_upgrade_tier == 1:
			_audio_upgrade_btn.text = "Upgrade Helmet Audio T2 ($320)"
			_audio_upgrade_btn.disabled = false
		else:
			_audio_upgrade_btn.text = "[OWNED] Helmet Audio T2"
			_audio_upgrade_btn.disabled = true
	if _optics_upgrade_btn != null:
		_optics_upgrade_btn.text = "[OWNED] Optics & Scanner" if GameState.optics_upgraded else "Optics ($380)"
		_optics_upgrade_btn.disabled = GameState.optics_upgraded
	if _suppressor_upgrade_btn != null:
		_suppressor_upgrade_btn.text = "[OWNED] Suppressor Kit" if GameState.suppressor_upgraded else "Suppressor Kit ($420)"
		_suppressor_upgrade_btn.disabled = GameState.suppressor_upgraded
	if _nv_upgrade_btn != null:
		_nv_upgrade_btn.text = "[OWNED] Night-Vision Cell" if GameState.nv_battery_upgraded else "Night-Vision Cell ($360)"
		_nv_upgrade_btn.disabled = GameState.nv_battery_upgraded


func _build_pause_menu_panel() -> void:
	_pause_panel = PanelContainer.new()
	_pause_panel.name = "PauseMenuPanel"
	_pause_panel.position = Vector2(340, 56)
	_pause_panel.size = Vector2(600, 608)
	_pause_panel.visible = false

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(570, 580)
	var vbox := VBoxContainer.new()
	vbox.custom_minimum_size = Vector2(550, 0)
	vbox.add_theme_constant_override("separation", 7)

	var title := Label.new()
	title.text = "CANOPY — PAUSE & TACTICAL SETTINGS [ESC]"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)

	var btn_row := HBoxContainer.new()
	_add_shop_btn(btn_row, "Resume [ESC]", func() -> void: set_paused(false))
	_add_shop_btn(btn_row, "Save Campaign", func() -> void: _save_campaign())
	_add_shop_btn(btn_row, "Load Save", func() -> void: _load_campaign())
	_add_shop_btn(btn_row, "Main Menu", func() -> void:
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
	)
	vbox.add_child(btn_row)

	# Sliders: Master, SFX, Radio Voice, Mouse Sensitivity, FOV
	vbox.add_child(_make_slider_row("Master Volume", 0.0, 1.0, 0.05, ProfileManager.master_volume, func(v: float) -> void:
		ProfileManager.master_volume = v
		ProfileManager.save_profile()
	))
	vbox.add_child(_make_slider_row("SFX & Wildlife Volume", 0.0, 1.0, 0.05, ProfileManager.sfx_volume, func(v: float) -> void:
		ProfileManager.sfx_volume = v
		ProfileManager.save_profile()
	))
	vbox.add_child(_make_slider_row("Radio Voice Volume", 0.0, 1.0, 0.05, ProfileManager.voice_volume, func(v: float) -> void:
		ProfileManager.voice_volume = v
		ProfileManager.save_profile()
	))

	var sens_row := HBoxContainer.new()
	_sens_value_label = Label.new()
	_sens_value_label.text = "Mouse Sensitivity: %.2fx" % GameState.mouse_sensitivity_scale
	sens_row.add_child(_sens_value_label)
	vbox.add_child(sens_row)

	var sens_slider := HSlider.new()
	sens_slider.min_value = 0.4
	sens_slider.max_value = 2.5
	sens_slider.step = 0.05
	sens_slider.value = GameState.mouse_sensitivity_scale
	sens_slider.value_changed.connect(func(val: float) -> void:
		GameState.mouse_sensitivity_scale = val
		if player_ref != null:
			player_ref.mouse_sensitivity_scale = val
		if _sens_value_label != null:
			_sens_value_label.text = "Mouse Sensitivity: %.2fx" % val
	)
	vbox.add_child(sens_slider)

	vbox.add_child(_make_slider_row("Camera FOV", 65.0, 105.0, 1.0, ProfileManager.fov, func(v: float) -> void:
		ProfileManager.fov = v
		ProfileManager.save_profile()
	))

	# Checkboxes: Invert Y, VSync, Hitmarkers, Damage Arcs, Hardcore Stealth HUD (Q9)
	var tgl_grid := GridContainer.new()
	tgl_grid.columns = 2
	_add_checkbox(tgl_grid, "Invert Y-Axis", ProfileManager.invert_y, func(on: bool) -> void:
		ProfileManager.invert_y = on
		ProfileManager.save_profile()
	)
	_add_checkbox(tgl_grid, "VSync Enabled", ProfileManager.vsync_enabled, func(on: bool) -> void:
		ProfileManager.vsync_enabled = on
		ProfileManager.save_profile()
	)
	_add_checkbox(tgl_grid, "X Hitmarkers", ProfileManager.show_hitmarkers, func(on: bool) -> void:
		ProfileManager.show_hitmarkers = on
		ProfileManager.save_profile()
	)
	_add_checkbox(tgl_grid, "Directional Damage Arcs", ProfileManager.show_damage_arcs, func(on: bool) -> void:
		ProfileManager.show_damage_arcs = on
		ProfileManager.save_profile()
	)
	_hardcore_stealth_chk = CheckBox.new()
	_hardcore_stealth_chk.text = "Hardcore: Hide Stealth HUD" if ProfileManager.campaign_completed_once else "Hardcore Stealth HUD (Complete Campaign to Unlock)"
	_hardcore_stealth_chk.disabled = not ProfileManager.campaign_completed_once
	_hardcore_stealth_chk.button_pressed = ProfileManager.hardcore_hide_stealth_hud and ProfileManager.campaign_completed_once
	_hardcore_stealth_chk.toggled.connect(func(on: bool) -> void:
		ProfileManager.hardcore_hide_stealth_hud = on
		ProfileManager.save_profile()
	)
	tgl_grid.add_child(_hardcore_stealth_chk)
	vbox.add_child(tgl_grid)

	var ctrl_ref := Label.new()
	ctrl_ref.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ctrl_ref.modulate = Color(0.82, 0.90, 0.84)
	ctrl_ref.text = "CONTROLS: [L] Flashlight | [F] Takedown / Wrestle | [V] Pebble | [Z/Wheel] Select [G] Throwable | [Q] Set Down Case | [J] Dossier | [Tap E] Loot / [Hold E] Drag Corpse"
	vbox.add_child(ctrl_ref)

	var act_row := HBoxContainer.new()
	_add_shop_btn(act_row, "Restart Campaign (Sector 1)", func() -> void: _restart_campaign())
	_add_shop_btn(act_row, "Quit to Desktop", func() -> void: get_tree().quit(0))
	vbox.add_child(act_row)

	_pause_status_label = Label.new()
	_pause_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_pause_status_label)

	scroll.add_child(vbox)
	_pause_panel.add_child(scroll)
	add_child(_pause_panel)


func is_any_modal_open() -> bool:
	return (_briefing_panel != null and _briefing_panel.visible) \
		or (_field_log_panel != null and _field_log_panel.visible) \
		or (_dossier_panel != null and _dossier_panel.visible) \
		or (_map_panel != null and _map_panel.visible) \
		or (_shop_panel != null and _shop_panel.visible) \
		or (_pause_panel != null and _pause_panel.visible)


func _is_blocking_modal_open() -> bool:
	var vet_open := false
	if is_training_mode and get_parent() != null and "_veteran_panel" in get_parent():
		var vp: Variant = get_parent()._veteran_panel
		if vp is Control and (vp as Control).visible:
			vet_open = true
	return vet_open \
		or (_briefing_panel != null and _briefing_panel.visible) \
		or (_dossier_panel != null and _dossier_panel.visible) \
		or (_map_panel != null and _map_panel.visible) \
		or (_shop_panel != null and _shop_panel.visible) \
		or (_pause_panel != null and _pause_panel.visible)


func _is_hud_modal_covering() -> bool:
	return (_dossier_panel != null and _dossier_panel.visible) \
		or (_shop_panel != null and _shop_panel.visible) \
		or (_map_panel != null and _map_panel.visible) \
		or (_pause_panel != null and _pause_panel.visible)


func _sync_modal_input_state() -> void:
	var blocking := _is_blocking_modal_open()
	if player_ref != null:
		player_ref.ui_blocks_input = blocking
	if not DisplayServer.get_name().to_lower().contains("headless"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if blocking else Input.MOUSE_MODE_CAPTURED
	_update_modal_hud_visibility()


func _update_modal_hud_visibility() -> void:
	var hide_hud := _is_hud_modal_covering()
	if _telemetry_label != null:
		_telemetry_label.visible = not hide_hud
	if _objective_label != null:
		_objective_label.visible = (not hide_hud) and (not _debug_visible)
	if _hp_bar != null:
		_hp_bar.visible = not hide_hud
	if _stamina_bar != null:
		_stamina_bar.visible = not hide_hud
	if _battery_bar != null:
		_battery_bar.visible = not hide_hud
	if _status_label != null:
		_status_label.visible = not hide_hud
	if _throwable_label != null:
		_throwable_label.visible = not hide_hud
	if _backpack_label != null:
		_backpack_label.visible = not hide_hud
	if _radio_label != null:
		_radio_label.visible = not hide_hud
	if _prompt_label != null:
		_prompt_label.visible = not hide_hud
	if _hit_feedback_label != null:
		_hit_feedback_label.visible = not hide_hud
	if _bounty_label != null:
		_bounty_label.visible = not hide_hud
	if _alert_banner_label != null:
		_alert_banner_label.visible = not hide_hud
	if _camp_status_label != null:
		_camp_status_label.visible = (not hide_hud) and (not is_training_mode or camp_ref != null)
	if _crosshair_h != null:
		_crosshair_h.visible = (not hide_hud) and player_ref != null
	if _crosshair_v != null:
		_crosshair_v.visible = (not hide_hud) and player_ref != null
	if _compass_bar != null:
		_compass_bar.visible = (not hide_hud) and player_ref != null
	if _compass_bearing_label != null:
		_compass_bearing_label.visible = (not hide_hud) and player_ref != null
	if _reticle_canvas != null:
		_reticle_canvas.queue_redraw()


func set_paused(paused: bool) -> void:
	if _pause_panel == null:
		return
	_pause_panel.visible = paused
	if paused:
		if _shop_panel != null:
			_shop_panel.visible = false
		if _dossier_panel != null:
			_dossier_panel.visible = false
		if _map_panel != null:
			_map_panel.visible = false
		if _hardcore_stealth_chk != null:
			_hardcore_stealth_chk.disabled = not ProfileManager.campaign_completed_once
			_hardcore_stealth_chk.text = "Hardcore: Hide Stealth HUD" if ProfileManager.campaign_completed_once else "Hardcore Stealth HUD (Complete Campaign to Unlock)"
	if _pause_status_label != null:
		_pause_status_label.text = ""
	get_tree().paused = paused
	_sync_modal_input_state()


func _save_campaign() -> bool:
	if player_ref != null:
		GameState.capture_player_state(player_ref)
	var ok := SaveManager.save_campaign(GameState, IslandBlackboard)
	var msg := "Campaign, Loadout & Learning AI state saved." if ok else "Failed to write save file."
	if _pause_status_label != null:
		_pause_status_label.text = msg
	EventBus.radio_voice_line.emit("SYSTEM", msg, 3.0)
	return ok


func _load_campaign() -> bool:
	if not SaveManager.load_campaign(GameState, IslandBlackboard):
		if _pause_status_label != null:
			_pause_status_label.text = "No save file found yet."
		EventBus.radio_voice_line.emit("SYSTEM", "No saved campaign found.", 3.0)
		return false
	AudioDirector.set_audio_upgrade_tier(GameState.audio_upgrade_tier)
	get_tree().paused = false
	var target_scene: String = "res://scenes/world/pelagus_island.tscn"
	if get_tree().current_scene is GreyboxSectorBuilder:
		target_scene = str(GreyboxSectorBuilder.SECTOR_SCENES.get(GameState.current_sector, GreyboxSectorBuilder.SECTOR_SCENES[1]))
	if is_inside_tree():
		get_tree().change_scene_to_file(target_scene)
	return true


func _restart_campaign() -> void:
	get_tree().paused = false
	GameState.reset_campaign()
	IslandBlackboard.initialize_island()
	AudioDirector.set_audio_upgrade_tier(0)
	var target_scene: String = "res://scenes/world/pelagus_island.tscn"
	if get_tree().current_scene is GreyboxSectorBuilder:
		target_scene = str(GreyboxSectorBuilder.SECTOR_SCENES[1])
	if is_inside_tree():
		get_tree().change_scene_to_file(target_scene)


func _build_field_log_and_briefing_panels() -> void:
	# 1) Non-blocking Tactical Field Log Reader (auto-fades after 9s or closes on [X/SPACE])
	_field_log_panel = PanelContainer.new()
	_field_log_panel.position = Vector2(310, 128)
	_field_log_panel.size = Vector2(660, 185)
	_field_log_panel.visible = false
	var fl_sb := StyleBoxFlat.new()
	fl_sb.bg_color = Color(0.04, 0.06, 0.05, 0.88)
	fl_sb.border_color = Color(0.92, 0.70, 0.22, 0.9)
	fl_sb.set_border_width_all(1)
	fl_sb.set_corner_radius_all(4)
	fl_sb.content_margin_left = 14
	fl_sb.content_margin_right = 14
	fl_sb.content_margin_top = 10
	fl_sb.content_margin_bottom = 10
	_field_log_panel.add_theme_stylebox_override("panel", fl_sb)

	var fl_vb := VBoxContainer.new()
	_field_log_title = Label.new()
	_field_log_title.modulate = Color(0.98, 0.78, 0.25)
	fl_vb.add_child(_field_log_title)
	_field_log_body = Label.new()
	_field_log_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_field_log_body.custom_minimum_size = Vector2(620, 125)
	fl_vb.add_child(_field_log_body)
	_field_log_panel.add_child(fl_vb)
	add_child(_field_log_panel)

	# 2) Initial Aethelgard Contractor Deployment Dossier (explains full premise & controls up front!)
	_briefing_panel = PanelContainer.new()
	_briefing_panel.name = "DeploymentBriefingPanel"
	_briefing_panel.position = Vector2(250, 96)
	_briefing_panel.size = Vector2(780, 495)
	_briefing_panel.visible = false
	var br_sb := StyleBoxFlat.new()
	br_sb.bg_color = Color(0.03, 0.05, 0.04, 0.95)
	br_sb.border_color = Color(0.28, 0.82, 0.48, 0.9)
	br_sb.set_border_width_all(2)
	br_sb.set_corner_radius_all(6)
	br_sb.content_margin_left = 22
	br_sb.content_margin_right = 22
	br_sb.content_margin_top = 18
	br_sb.content_margin_bottom = 18
	_briefing_panel.add_theme_stylebox_override("panel", br_sb)

	var br_vb := VBoxContainer.new()
	br_vb.add_theme_constant_override("separation", 10)
	var br_hdr := Label.new()
	br_hdr.text = "AETHELGARD BIO-RESOURCES — PELAGUS ISLAND DEPLOYMENT DOSSIER"
	br_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	br_hdr.modulate = Color(0.38, 0.95, 0.56)
	br_vb.add_child(br_hdr)

	var br_txt := Label.new()
	br_txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	br_txt.custom_minimum_size = Vector2(725, 360)
	br_txt.text = (
		"CONTRACTOR #409  |  PAYOUT: $5,000,000 (FULL MEDICAL & MILITARY DEBT CLEARANCE)\n\n"
		+ "CORPORATE BRIEFING:\n"
		+ "Research Post Bravo on Pelagus Sanctuary Island went dark after Pathogen 'Strain-09' ('Simian Rage') allegedly leaked into the island's 10 rare primate species. Firebombing would aerosolize the pathogen—so Aethelgard deployed you solo to harvest 10 Alpha Neural Samples.\n\n"
		+ "FIELD REALITY & TACTICAL CONTROLS:\n"
		+ "• Dynamic Jungle Ecosystem: Troops roam dynamically around you; Alphas are tracked via [E] Ground Clues + Distant Calls + [B] Binoculars.\n"
		+ "• Agile Veteran Verbs: [Shift+C] Slide | [Space] Vault Logs/Ledges | [V] Toss Distraction Rock | [F/LMB] Silent Rear Machete Takedown | Machete cuts bamboo/ferns.\n"
		+ "• Stealth & Paranoia: Zero-witness kills cause 0 hostility, only rising Troop Paranoia. [E] Drag corpses to hide in ferns/water, or burn with Flares (+$25).\n"
		+ "• [M] Paper Map (Digital Satellite Map inside Powered Camp) | [TAB] Camp or +5% Near-Player Parachute Drops | [F4] Free-Fly Dev Inspector!"
	)
	br_vb.add_child(br_txt)

	_add_shop_btn(br_vb, "[SPACE / CLICK] DEPLOY TO PELAGUS ISLAND (LOCK MOUSE & BEGIN)", func() -> void: _dismiss_briefing())
	_briefing_panel.add_child(br_vb)
	add_child(_briefing_panel)


func _maybe_open_deployment_briefing() -> void:
	if DisplayServer.get_name().to_lower().contains("headless") or GameState.deployment_briefing_seen:
		_set_mouse_ignore_recursive(_briefing_panel)
		return
	# Skip briefing if automated demo/tour already locked ui_blocks_input
	if player_ref != null and player_ref.ui_blocks_input:
		_set_mouse_ignore_recursive(_briefing_panel)
		return
	_briefing_panel.visible = true
	if player_ref != null:
		player_ref.ui_blocks_input = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _dismiss_briefing() -> void:
	if _briefing_panel == null or not _briefing_panel.visible:
		return
	_briefing_panel.visible = false
	_set_mouse_ignore_recursive(_briefing_panel)
	GameState.deployment_briefing_seen = true
	_sync_modal_input_state()


func _add_shop_btn(parent: Control, label: String, cb: Callable) -> void:
	var btn := Button.new()
	btn.text = label
	btn.pressed.connect(cb)
	parent.add_child(btn)


func _unhandled_input(event: InputEvent) -> void:
	if not GameState.active_ending_id.is_empty():
		return

	if _briefing_panel != null and _briefing_panel.visible:
		if event is InputEventKey and event.pressed and event.physical_keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_E, KEY_ESCAPE]:
			_dismiss_briefing()
			get_viewport().set_input_as_handled()
		return

	if _field_log_panel != null and _field_log_panel.visible and event is InputEventKey and event.pressed and event.physical_keycode == KEY_SPACE:
		_field_log_panel.visible = false
		_field_log_timer = 0.0

	if _dossier_panel != null and _dossier_panel.visible and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_J:
		toggle_dossier()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("pause_menu"):
		if _field_log_panel != null and _field_log_panel.visible:
			_field_log_panel.visible = false
			_field_log_timer = 0.0
		elif _dossier_panel != null and _dossier_panel.visible:
			toggle_dossier()
		elif _map_panel != null and _map_panel.visible:
			_map_panel.visible = false
			_sync_modal_input_state()
		elif _shop_panel != null and _shop_panel.visible:
			_shop_panel.visible = false
			_sync_modal_input_state()
		else:
			set_paused(not _pause_panel.visible)
		get_viewport().set_input_as_handled()
		return

	if get_tree().paused:
		return

	if event.is_action_pressed("ai_debug_overlay"):
		_debug_visible = not _debug_visible
		_debug_panel.visible = _debug_visible
		for node: Node in get_tree().get_nodes_in_group("primates"):
			if node is PrimateAgent:
				node.set_debug_label_visible(_debug_visible)
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_M:
		if is_training_mode:
			EventBus.radio_voice_line.emit("INSTRUCTOR", "Pelagus Tactical Map unlocks after deployment to Forward Camp.", 3.0)
			return
		if _map_panel != null and not _shop_panel.visible:
			_map_panel.player_ref = player_ref
			_map_panel.camp_ref = camp_ref
			if _map_panel.visible:
				_map_panel.visible = false
			else:
				if _dossier_panel != null:
					_dossier_panel.visible = false
				_map_panel.open_map(false)
			_sync_modal_input_state()
	elif event is InputEventKey and event.pressed and event.physical_keycode == KEY_TAB:
		if is_training_mode:
			EventBus.radio_voice_line.emit("INSTRUCTOR", "Supply Terminal unlocks after deployment to Forward Camp.", 3.0)
			return
		if _map_panel != null:
			_map_panel.visible = false
		if _dossier_panel != null:
			_dossier_panel.visible = false
		_shop_panel.visible = not _shop_panel.visible
		if _shop_panel.visible:
			_refresh_trail_log()
			_refresh_shop_ui()
		_sync_modal_input_state()


func _process(delta: float) -> void:
	_update_modal_hud_visibility()
	if get_tree().paused:
		return
	if _radio_clear_timer > 0.0:
		_radio_clear_timer -= delta
		if _radio_clear_timer <= 0.0:
			_radio_label.text = ""

	if _hit_flash_timer > 0.0:
		_hit_flash_timer -= delta
		if _hit_flash_timer <= 0.0:
			_crosshair_h.color = Color(0.95, 0.98, 0.95, 0.85)
			_crosshair_v.color = Color(0.95, 0.98, 0.95, 0.85)
			_hit_feedback_label.text = ""

	if _pain_vignette_alpha > 0.0:
		_pain_vignette_alpha = maxf(0.0, _pain_vignette_alpha - delta * 1.45)
	_spotted_sting_cooldown = maxf(0.0, _spotted_sting_cooldown - delta)
	if not _active_damage_arcs.is_empty():
		var kept_arcs: Array[Dictionary] = []
		for arc: Dictionary in _active_damage_arcs:
			var ttl := float(arc["ttl"]) - delta
			if ttl > 0.0:
				arc["ttl"] = ttl
				kept_arcs.append(arc)
		_active_damage_arcs = kept_arcs
	if _kia_fade_timer > 0.0 and _kia_fade_rect != null:
		_kia_fade_timer -= delta
		_kia_fade_rect.visible = _kia_fade_timer > 0.0
		_kia_fade_rect.color.a = clampf(_kia_fade_timer / 2.5, 0.0, 0.92)
	if _reticle_canvas != null:
		_reticle_canvas.queue_redraw()

	if _bounty_timer > 0.0:
		_bounty_timer -= delta
		if _bounty_timer <= 0.0 and _bounty_label != null:
			_bounty_label.text = ""

	if _field_log_timer > 0.0:
		_field_log_timer -= delta
		if _field_log_timer <= 0.0 and _field_log_panel != null:
			_field_log_panel.visible = false

	var phase := "NIGHT" if GameState.is_night() else ("TWILIGHT" if GameState.get_twilight_factor() >= 0.35 else "DAY")
	var moon_short := GameState.get_moon_phase_id().replace("_MOON", "").replace("_", " ").capitalize()
	var biome_names: Dictionary = {1: "Coast", 2: "Marsh Ruins", 3: "Deep Jungle", 4: "Highlands", 5: "Caldera"}
	var b_name := str(biome_names.get(GameState.current_sector, "Island"))
	var total_samples := GameState.get_total_secured_sample_count()
	var carried_note := " (Case: %d)" % GameState.carried_samples.size() if not GameState.carried_samples.is_empty() else ""
	if is_training_mode:
		var done_bays := 0
		var train_node: Node = get_parent()
		if train_node == null or not ("bays_completed" in train_node):
			train_node = get_tree().current_scene if is_inside_tree() else null
		if train_node != null and "bays_completed" in train_node:
			for b_done: Variant in (train_node.bays_completed as Dictionary).values():
				if bool(b_done):
					done_bays += 1
		_telemetry_label.text = "QUALIFICATION FACILITY | Bays: %d/9\nTraining Bunker & Courtyard" % done_bays
	elif GameState.eradication_hud_revealed:
		_telemetry_label.text = "ERADICATION: %.1f%% | %s (S%d)\nDay %d %s (%s) | Samples: %d/10%s | $%d" % [
			GameState.get_population_eradication_percent(), b_name, GameState.current_sector, GameState.day_count, phase, moon_short, total_samples, carried_note, GameState.credits
		]
	else:
		var fake_stage := mini(4, 1 + int(IslandBlackboard.base_heat / 25.0))
		_telemetry_label.text = "STRAIN-09 STAGE %d | %s (S%d)\nDay %d %s (%s) | Samples: %d/10%s | $%d" % [
			fake_stage, b_name, GameState.current_sector, GameState.day_count, phase, moon_short, total_samples, carried_note, GameState.credits
		]

	_update_camp_status_badge()
	_update_top_compass()
	_update_contract_objective_tracker()
	if _map_panel != null:
		_map_panel.refresh_if_visible()

	# Urgent top-center alert banner (Downed Struggle > Weapon Wrestle > Radio Jammed > Camp Gen/Cryo > Water Warning > Sample 9 Siege)
	var alerts: Array[String] = []
	if player_ref != null and player_ref.weapon_wrestle_remaining_sec > 0.0:
		alerts.append("CHIMP WRESTLING YOUR RIFLE! TAP [F / E] NOW (%.1fs)!" % player_ref.weapon_wrestle_remaining_sec)
	if IslandBlackboard.is_radio_comms_jammed():
		alerts.append("RADIO COMMS JAMMED BY BONOBOS (%.0fs)" % IslandBlackboard.radio_jammed_remaining_sec)
	if not is_training_mode:
		if _gen_state_known and _gen_fuel_ratio < 0.15:
			alerts.append("GENERATOR FUEL CRITICAL (%.0f%%)!" % (_gen_fuel_ratio * 100.0))
		if _cryo_state_known and not _cryo_powered and _cryo_stored_count > 0 and _cryo_spoil_sec < 180.0:
			alerts.append("CRYO-COOLER UNPOWERED — %d SAMPLE(S) SPOIL IN %.0fs!" % [_cryo_stored_count, _cryo_spoil_sec])
	if player_ref != null and player_ref.downed_drag != null and player_ref.downed_drag.is_downed:
		var dd := player_ref.downed_drag
		if dd.is_solo_struggle:
			var blade_txt := "MASH [E / LMB]: %d/%d" % [dd.struggle_presses, DownedDragSystem.SOLO_REQUIRED_STRUGGLES] if player_ref.loadout.has_blade() else "NO BLADE! CANNOT STRUGGLE!"
			alerts.append("DRAGGED BY CHIMP! %.1fs LEFT | %s" % [dd.remaining_sec, blade_txt])
		else:
			alerts.append("DOWNED & DRAGGED! %.1fs FOR TEAMMATE RESCUE" % dd.remaining_sec)
	if not _water_warning_text.is_empty():
		alerts.append(_water_warning_text)
	if GameState.sample_9_siege_active and not _siege_status_text.is_empty():
		alerts.append(_siege_status_text)
	_alert_banner_label.text = "  ||  ".join(alerts)

	if player_ref != null:
		_binocular_mask_top.visible = player_ref.is_using_binoculars
		_binocular_mask_bottom.visible = player_ref.is_using_binoculars
		var show_crosshair := not _is_hud_modal_covering()
		_crosshair_h.visible = show_crosshair
		_crosshair_v.visible = show_crosshair
		if _hit_flash_timer <= 0.0:
			var cover_dim := (not ProfileManager.is_stealth_hud_hidden()) and player_ref.is_in_effective_stealth_cover()
			var ch_col := Color(0.55, 0.72, 0.58, 0.45) if cover_dim else Color(0.95, 0.98, 0.95, 0.85)
			_crosshair_h.color = ch_col
			_crosshair_v.color = ch_col

		var t := player_ref.trauma.get_state_dict()
		if _hp_bar != null:
			_hp_bar.value = float(t["hp"])
		if _stamina_bar != null:
			_stamina_bar.value = player_ref.stamina
		if _battery_bar != null:
			_battery_bar.value = player_ref.flashlight_battery
		if _screen_fx_overlay != null:
			if bool(t.get("foliage_blind", false)):
				_screen_fx_overlay.visible = true
				_screen_fx_overlay.color = Color(0.12, 0.28, 0.09, 0.62)
			elif bool(t.get("hornet_swarm", false)):
				_screen_fx_overlay.visible = true
				_screen_fx_overlay.color = Color(0.55, 0.42, 0.08, 0.42)
			else:
				_screen_fx_overlay.visible = false

		var flags: Array[String] = []
		if bool(t["bleeding"]): flags.append("BLEED[4]")
		if bool(t["hand_maul"]): flags.append("HAND_MAUL[5]")
		if bool(t["tendon_tear"]): flags.append("TENDON[5]")
		if bool(t["acoustic_stun"]): flags.append("STUNNED")
		if bool(t.get("hornet_swarm", false)): flags.append("HORNETS(WATER!)")
		var wep := player_ref.loadout.get_active_weapon_id()
		var w_prof: WeaponProfile = _weapons_meta.get(wep, null)
		var wep_name := w_prof.display_name if w_prof != null else (wep.replace("_", " ").capitalize() if not wep.is_empty() else "Unarmed")
		var mag := int(player_ref.loadout.ammo_in_mag.get(wep, 0))
		var res := int(player_ref.loadout.reserve_ammo.get(wep, 0))
		var cryo_txt := " [CRYO-CASE: [Q] SET DOWN]" if player_ref.loadout.carrying_cryo_case else ""
		var therm_txt := " [THERMAL]" if player_ref.thermal_active else ""
		var water_txt := " [SWIMMING]" if player_ref.is_swimming else (" [WAIST WADE]" if player_ref.in_marsh_water else "")
		_status_label.text = "HP %.0f | STM %.0f | BAT %.0f%% [L] | %s (%d/%d)%s%s%s\nTrauma: %s | [J]Dossier [M]Map [V]Rock [TAB]Shop" % [
			float(t["hp"]), player_ref.stamina, player_ref.flashlight_battery,
			wep_name, mag, res, cryo_txt, therm_txt, water_txt,
			", ".join(flags) if not flags.is_empty() else "CLEAR"
		]
		if _throwable_label != null:
			var sel_t := player_ref.loadout.get_active_selected_throwable()
			var sel_cnt := 0
			for bi: String in player_ref.loadout.backpack_items:
				if bi == sel_t:
					sel_cnt += 1
			var t_prof: WeaponProfile = _weapons_meta.get(sel_t, null)
			var t_name := t_prof.display_name if t_prof != null else sel_t.replace("_", " ").capitalize()
			_throwable_label.text = "THROWABLE [G] ([Z/Wheel]):\n%s" % (("%s x%d" % [t_name, sel_cnt]) if not sel_t.is_empty() else "None Equipped")
		var formatted_slots := player_ref.loadout.get_formatted_backpack_slots()
		var belt_prefix := "Belt: [B]Bino [X]Ext | " if (not player_ref.loadout.is_coop_mode() and player_ref.loadout.belt_binoculars) else ""
		_backpack_label.text = "%sBackpack (%d/%d): %s" % [
			belt_prefix,
			player_ref.loadout.backpack_items.size(),
			InventoryLoadout.MAX_BACKPACK_SLOTS,
			", ".join(formatted_slots) if not formatted_slots.is_empty() else "Empty",
		]
		var base_prompt := player_ref.current_binocular_tag if not player_ref.current_binocular_tag.is_empty() else player_ref.current_interact_prompt
		if base_prompt.is_empty() and not _shop_panel.visible and not _pause_panel.visible and not DisplayServer.get_name().to_lower().contains("headless") and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			base_prompt = "[CLICK INSIDE GAME WINDOW TO LOCK MOUSE LOOK]"
		_prompt_label.text = base_prompt

	if _debug_visible:
		var snap := IslandBlackboard.get_debug_snapshot("common_chimpanzee", "ENCOUNTER_TENT_DOORWAY")
		var weight_lines: Array[String] = []
		var w_dict: Dictionary = snap["weights"]
		for k: Variant in w_dict.keys():
			weight_lines.append("  %s: %.3f" % [str(k), float(w_dict[k])])
		_debug_label.text = "[F3] LIVE LEARNING AI & PARANOIA TELEMETRY\nHeat: %.1f | Paranoia Peak: %.2f | Hazard Cells: %d | Commits: %d\nSpam Rejected: %d | Rate-Limited: %d\nChimp Doorway Weights:\n%s" % [
			float(snap["base_heat"]),
			float(snap.get("max_paranoia", 0.0)),
			int(snap["active_hazard_cells"]),
			int(snap["committed_observations"]),
			int(snap["rejected_non_causal"]),
			int(snap["collapsed_rate_limit"]),
			"\n".join(weight_lines),
		]


func _order_item(item_id: String) -> void:
	if camp_ref == null:
		return
	if _near_player_drop_mode and player_ref != null:
		var fwd := -player_ref.global_transform.basis.z
		fwd.y = 0.0
		var drop_pt := player_ref.global_position + (fwd.normalized() if fwd.length_squared() > 0.01 else Vector3.FORWARD) * 9.0
		camp_ref.order_supply_pod(item_id, drop_pt, true)
	else:
		camp_ref.order_supply_pod(item_id, camp_ref.global_position + Vector3(5.0, 0.0, 5.0), false)


func _on_digital_map_requested() -> void:
	if _map_panel != null:
		if _shop_panel != null:
			_shop_panel.visible = false
		if _dossier_panel != null:
			_dossier_panel.visible = false
		_map_panel.player_ref = player_ref
		_map_panel.camp_ref = camp_ref
		_map_panel.open_map(true)
		_sync_modal_input_state()


func _update_camp_status_badge() -> void:
	if _camp_status_label == null:
		return
	if is_training_mode and camp_ref == null:
		_camp_status_label.visible = false
		return
	if _is_hud_modal_covering():
		_camp_status_label.visible = false
		return
	_camp_status_label.visible = true

	var gen_on := _gen_running
	var gen_pct := int(round(_gen_fuel_ratio * 100.0))
	var gen_broken := false
	var cryo_count := _cryo_stored_count if _cryo_state_known else GameState.stored_samples.size()
	var cryo_pow := _cryo_powered
	var cryo_ice := 0.0
	var cryo_spoil := _cryo_spoil_sec
	var cryo_smashed := false

	if camp_ref != null:
		if camp_ref.generator != null:
			gen_broken = camp_ref.generator.is_broken
			gen_on = camp_ref.generator.is_running and not gen_broken
			gen_pct = int(round((camp_ref.generator.fuel_sec / maxf(1.0, CampGenerator.MAX_FUEL_SEC)) * 100.0))
			_gen_running = gen_on
			_gen_fuel_ratio = camp_ref.generator.fuel_sec / maxf(1.0, CampGenerator.MAX_FUEL_SEC)
			_gen_state_known = true
		if camp_ref.cryo_cooler != null:
			cryo_smashed = camp_ref.cryo_cooler.is_smashed
			cryo_pow = camp_ref.cryo_cooler.is_powered()
			cryo_ice = camp_ref.cryo_cooler.ice_pack_buffer_sec
			cryo_spoil = camp_ref.cryo_cooler.spoilage_remaining_sec
			cryo_count = GameState.stored_samples.size()
			_cryo_powered = cryo_pow
			_cryo_spoil_sec = cryo_spoil
			_cryo_stored_count = cryo_count
			_cryo_state_known = true

	var gen_txt := "BROKEN" if gen_broken else (("ON %d%%" % gen_pct) if gen_on else ("OFF %d%%" % gen_pct))
	var cryo_txt := ""
	if cryo_smashed:
		cryo_txt = "SMASHED"
	elif cryo_pow:
		cryo_txt = "PWR %d/10" % cryo_count
	elif cryo_ice > 0.0:
		cryo_txt = "ICE %.0fs (%d/10)" % [cryo_ice, cryo_count]
	elif cryo_count > 0:
		cryo_txt = "SPOIL %.0fs (%d/10)" % [cryo_spoil, cryo_count]
	else:
		cryo_txt = "UNPOWERED (0/10)"

	_camp_status_label.text = "CAMP: GEN %s | CRYO %s" % [gen_txt, cryo_txt]
	if gen_broken or cryo_smashed or (not cryo_pow and cryo_count > 0 and cryo_spoil < 180.0 and cryo_ice <= 0.0) or (gen_pct < 15):
		_camp_status_label.modulate = Color(0.98, 0.36, 0.24)
	elif not gen_on or not cryo_pow:
		_camp_status_label.modulate = Color(0.96, 0.78, 0.30)
	else:
		_camp_status_label.modulate = Color(0.64, 0.92, 0.74)


func _refresh_trail_log() -> void:
	if camp_ref == null or _trail_log_label == null:
		return
	var logs := camp_ref.collect_all_trail_cam_logs()
	_trail_log_label.text = "\n".join(logs.slice(-6)) if not logs.is_empty() else "Trail Cam: No sightings logged."


func _update_contract_objective_tracker() -> void:
	if _objective_label == null:
		return
	_objective_label.visible = not _debug_visible and not _is_hud_modal_covering()
	if not _objective_label.visible:
		return
	if is_training_mode:
		_objective_label.text = "QUALIFICATION RANGE:\nComplete Bays 1-6 (Core) — [J] Dossier | [L] Light | [V] Pebble"
		return
	if GameState.tier4_arsenal_unlocked:
		if GameState.extractor_truth_discovered:
			_objective_label.text = "OBJECTIVE (APEX WITNESS):\n1) Hack West [RELAY]  2) Rig East [LZ] Crates  3) Escape at [ATV]"
		else:
			_objective_label.text = "ACT III — PROTOCOL CLEAN SWEEP:\nEnter [CAVES] to sterilize nests OR [E] Inspect Dead Alpha"
		return
	if GameState.sample_9_siege_active:
		_objective_label.text = "EMERGENCY SIEGE:\nDefend Forward Camp & Cryo-Cooler — Kill Raid Captains!"
		return
	if player_ref != null and player_ref.loadout.carrying_cryo_case and not player_ref.loadout.cryo_case_vials.is_empty():
		_objective_label.text = "CARRYING %d VIAL(S):\nReturn to [CAMP] & press [E] on blue Cryo-Cooler (+$150)" % player_ref.loadout.cryo_case_vials.size()
		return
	var targets_by_sec: Dictionary = {
		1: "COAST TARGETS: #01 Siamang & #02 Gibbon\n[B] Scout Alphas -> Kill -> [X] Extract -> [E] Cooler",
		2: "MARSH TARGETS: #03 Bornean, #04 Sumatran & #06 Bonobo\nTip: Press [E] on [C2] Beacon to move Camp here",
		3: "JUNGLE/CAVE TARGETS: #07 Common & #08 Western Chimp\nUse [L] Flashlight inside dark Limestone Caves",
		4: "HIGHLAND TARGETS: #05 Tapanuli & #09 Lowland Gorilla\nWarning: Sample #09 triggers Island Coalition Siege!",
		5: "CALDERA CLIMAX: #10 Mountain Gorilla Titan\nUse [TAB] heavy rifles, weakspots & explosives in fog",
	}
	_objective_label.text = str(targets_by_sec.get(GameState.current_sector, "Harvest 10 Alpha Neural Samples"))


func _on_bounty_awarded(amount: int, reason: String) -> void:
	if _bounty_label != null:
		_bounty_label.text = "+$%d  %s" % [amount, reason]
		_bounty_timer = 2.6


func _on_field_log_opened(title: String, body: String) -> void:
	if _field_log_panel == null:
		return
	_field_log_title.text = "%s   [SPACE to close]" % title
	_field_log_body.text = body
	_field_log_panel.visible = true
	_field_log_timer = 11.0


func _on_hit_feedback(hit_type: String) -> void:
	_last_hit_kind = hit_type
	_hit_flash_timer = 0.42
	match hit_type:
		"headshot", "kill_headshot", "kill", "weakspot_pierce":
			_crosshair_h.color = Color(1.0, 0.35, 0.18)
			_crosshair_v.color = Color(1.0, 0.85, 0.15)
			_hit_feedback_label.text = "HEADSHOT!" if "headshot" in hit_type else ("KILL!" if hit_type == "kill" else "WEAKSPOT PIERCE!")
			if player_ref != null and has_node("/root/AudioDirector"):
				AudioDirector.play_cue("hit_headshot_crunch", player_ref.global_position, 0.25)
		"limb_cripple":
			_crosshair_h.color = Color(0.98, 0.68, 0.15)
			_crosshair_v.color = Color(0.98, 0.68, 0.15)
			_hit_feedback_label.text = "LIMB CRIPPLED!"
		"armor_glance":
			_crosshair_h.color = Color(0.62, 0.68, 0.72)
			_crosshair_v.color = Color(0.62, 0.68, 0.72)
			_hit_feedback_label.text = "ARMOR GLANCE"
			if player_ref != null and has_node("/root/AudioDirector"):
				AudioDirector.play_cue("hit_armor_clank", player_ref.global_position, 0.28)
		_:
			_crosshair_h.color = Color(0.96, 0.96, 0.96)
			_crosshair_v.color = Color(0.96, 0.96, 0.96)
			_hit_feedback_label.text = ""


func _on_player_damaged(amount: float, _source_type: String, attacker_pos: Vector3) -> void:
	if amount > 0.0:
		_pain_vignette_alpha = maxf(_pain_vignette_alpha, clampf(amount * 0.035, 0.25, 0.82))
	if attacker_pos != Vector3.INF:
		_active_damage_arcs.append({"pos": attacker_pos, "ttl": 1.35, "max_ttl": 1.35})


func _on_player_respawned(_spawn_pos: Vector3) -> void:
	_kia_fade_timer = 2.5
	if _kia_fade_rect != null:
		_kia_fade_rect.visible = true
		_kia_fade_rect.color.a = 0.90


func _on_research_updated(_species_id: String, _pct: int, _compiled: bool) -> void:
	if _dossier_panel != null and _dossier_panel.visible:
		_refresh_dossier_contents()


func toggle_dossier() -> void:
	if _dossier_panel == null:
		return
	_dossier_panel.visible = not _dossier_panel.visible
	if _dossier_panel.visible:
		_shop_panel.visible = false
		_pause_panel.visible = false
		if _map_panel != null:
			_map_panel.visible = false
		_refresh_dossier_contents()
	_sync_modal_input_state()


func _build_dossier_panel() -> void:
	_dossier_panel = PanelContainer.new()
	_dossier_panel.name = "ContainmentDossierPanel"
	_dossier_panel.position = Vector2(190, 74)
	_dossier_panel.size = Vector2(900, 572)
	_dossier_panel.visible = false
	var d_sb := StyleBoxFlat.new()
	d_sb.bg_color = Color(0.04, 0.06, 0.05, 0.96)
	d_sb.border_color = Color(0.32, 0.78, 0.54, 0.95)
	d_sb.set_border_width_all(2)
	d_sb.set_corner_radius_all(6)
	d_sb.content_margin_left = 18
	d_sb.content_margin_right = 18
	d_sb.content_margin_top = 14
	d_sb.content_margin_bottom = 14
	_dossier_panel.add_theme_stylebox_override("panel", d_sb)

	var vb := VBoxContainer.new()
	var hdr := Label.new()
	hdr.text = "FIELD RESEARCH & CONTAINMENT DOSSIER [J to Close]"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.modulate = Color(0.42, 0.95, 0.62)
	vb.add_child(hdr)

	_dossier_header_note = Label.new()
	_dossier_header_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dossier_header_note.text = "Stage 1: Scout via [B] Binoculars (+40%%), [E] Terrain Clues (+35%%) & Combat (+35%%). Stage 2: Compile 100%% notes at Powered Camp Terminal (+$%d)." % GameState.RESEARCH_COMPILATION_BOUNTY
	vb.add_child(_dossier_header_note)

	_dossier_body = RichTextLabel.new()
	_dossier_body.custom_minimum_size = Vector2(860, 440)
	_dossier_body.bbcode_enabled = false
	vb.add_child(_dossier_body)

	_add_shop_btn(vb, "Close Field Dossier [J / ESC]", func() -> void: toggle_dossier())
	_dossier_panel.add_child(vb)
	add_child(_dossier_panel)


func _refresh_dossier_contents() -> void:
	if _dossier_body == null:
		return
	if is_training_mode:
		if _dossier_header_note != null:
			_dossier_header_note.text = "Aethelgard Pre-Deployment Field Telemetry Calibration — Spoiler-Free Qualification Reference."
		_dossier_body.text = (
			"QUALIFICATION DOSSIER — FIELD TELEMETRY CALIBRATION\n\n"
			+ "1. BIOMETRIC SCANNER [B]: Hold binoculars on field contacts (0.6s+) to tag silhouettes and log behavioral telemetry.\n"
			+ "2. TRACKING CLUES [E]: Inspect disturbed terrain, footprints, and acoustic anomalies to triangulate target zones.\n"
			+ "3. BALLISTIC ZONES: Headshots maximize lethality; limb shots disrupt movement or disarm held gear; rear strikes bypass frontal guard.\n"
			+ "4. CRYO CONTAINMENT [X / Q / E]: Extract samples with [X], set down the Portable Cryo-Case with [Q], and deposit inside powered camp storage [E].\n"
			+ "5. STEALTH & DISTRACTION [V / F]: Toss pebbles [V] to turn sentries before executing silent rear takedowns [F / LMB].\n\n"
			+ "[DEPLOYMENT MANIFEST LOCKED UNTIL HELIPAD DEPARTURE]"
		)
		return
	if _dossier_header_note != null:
		_dossier_header_note.text = "Stage 1: Scout via [B] Binoculars (+40%%), [E] Terrain Clues (+35%%) & Combat (+35%%). Stage 2: Compile 100%% notes at Powered Camp Terminal (+$%d)." % GameState.RESEARCH_COMPILATION_BOUNTY
	var profiles := SpeciesRegistry.load_all_profiles()
	var lines: Array[String] = []
	for sp_id: String in SpeciesRegistry.CANON_IDS:
		var prof: SpeciesProfile = profiles.get(sp_id, null)
		var entry := GameState.get_species_research_entry(sp_id)
		var pct := int(entry.get("progress", 0))
		var compiled := bool(entry.get("compiled", false))
		var notes: Array = entry.get("notes", [])
		if compiled and prof != null:
			lines.append("[COMPILED PROFILE] %s (%s | Sector %d) — Sample #%02d" % [prof.display_name, prof.taxonomic_group, prof.home_sector, prof.sample_number])
			lines.append("  Tactical Counter: Head = 3.5x%s | Arms disarm | Legs cripple (-42%%)." % (" (Heavy brow deflects <0.32 AP)" if prof.taxonomic_group == "Gorilla" else ""))
			if not notes.is_empty():
				lines.append("  Field Notes: " + " / ".join(notes))
		elif pct > 0:
			var status := "READY TO COMPILE AT BASE TERMINAL!" if pct >= 100 else ("%d%% Field Notes" % pct)
			var disp := prof.display_name if (prof != null and pct >= 40) else "Unclassified Strain Contact (%s)" % sp_id
			lines.append("[FIELD NOTES - %s] %s" % [status, disp])
			for nt: Variant in notes:
				lines.append("  - " + str(nt))
		else:
			lines.append("[UNKNOWN STRAIN CONTACT — Sector %d] Gather [B] telemetry or [E] clues." % (prof.home_sector if prof != null else 1))
	if GameState.get_compiled_profile_count() >= 5 or GameState.extractor_truth_discovered:
		lines.append("\n[ACT III BIOMETRIC ANOMALY]: Zero Strain-09 viral RNA in compiled primates — behaviors show natural intelligence & grief, not bio-weapon rage.")
	_dossier_body.text = "\n".join(lines)


func _draw_reticle_and_overlays(ctrl: Control) -> void:
	var center := Vector2(640.0, 360.0)
	var font := ThemeDB.fallback_font
	if _is_hud_modal_covering():
		return

	# 0) Minimal 4-Corner Crysis Peripheral Visor Brackets (Cyan #4ADBC8 -> Amber #E59A2B -> Crimson #C8332B)
	#    + Immersion #2: Subtle Outer-Rim Specular Rain Droplets when looking up outdoors in rain!
	var peak_det: float = 0.0
	if player_ref != null and is_inside_tree():
		for n_v: Node in get_tree().get_nodes_in_group("primates"):
			if n_v is PrimateAgent and (n_v as Node3D).global_position.distance_to(player_ref.global_position) <= 44.0:
				peak_det = maxf(peak_det, (n_v as PrimateAgent).get_detection_level())
	var visor_col := Color(0.29, 0.86, 0.78, 0.76) # Visor Cyan #4ADBC8
	if peak_det >= 0.92 or GameState.sample_9_siege_active or (player_ref != null and player_ref.trauma.hp <= 35.0) or (player_ref != null and player_ref.thermal_active):
		visor_col = Color(0.78, 0.20, 0.17, 0.88) # Hazard Red #C8332B
	elif peak_det >= 0.24 or IslandBlackboard.base_heat >= 42.0:
		visor_col = Color(0.90, 0.60, 0.17, 0.82) # Threat Amber #E59A2B
	var m_pad := 22.0
	var b_arm := 24.0
	var b_th := 2.0
	for br_rect: Rect2 in [
		Rect2(m_pad, m_pad, b_arm, b_th), Rect2(m_pad, m_pad, b_th, b_arm),
		Rect2(1280.0 - m_pad - b_arm, m_pad, b_arm, b_th), Rect2(1280.0 - m_pad - b_th, m_pad, b_th, b_arm),
		Rect2(m_pad, 720.0 - m_pad - b_th, b_arm, b_th), Rect2(m_pad, 720.0 - m_pad - b_arm, b_th, b_arm),
		Rect2(1280.0 - m_pad - b_arm, 720.0 - m_pad - b_th, b_arm, b_th), Rect2(1280.0 - m_pad - b_th, 720.0 - m_pad - b_arm, b_th, b_arm),
	]:
		ctrl.draw_rect(br_rect, visor_col, true)

	if player_ref != null and player_ref.head != null and is_inside_tree() and get_tree().current_scene is PelagusIslandBuilder:
		var wc := (get_tree().current_scene as PelagusIslandBuilder).weather_controller
		var look_up_pitch := player_ref.head.rotation.x
		if wc != null and not wc.is_player_sheltered and wc.rain_intensity > 0.30 and look_up_pitch > 0.20:
			var drop_alpha := clampf((look_up_pitch - 0.20) * 1.4, 0.0, 0.42) * wc.rain_intensity
			var t_sec := float(Time.get_ticks_msec()) * 0.001
			var rim_xs: Array[float] = [68.0, 164.0, 310.0, 965.0, 1110.0, 1212.0, 96.0, 1184.0]
			var rim_ys: Array[float] = [54.0, 92.0, 44.0, 48.0, 88.0, 62.0, 210.0, 198.0]
			for di: int in range(rim_xs.size()):
				var slide_y := fmod(t_sec * (24.0 + float(di % 3) * 9.0) + float(di) * 37.0, 110.0)
				var dp := Vector2(rim_xs[di] + sin(t_sec + float(di)) * 4.0, rim_ys[di] + slide_y)
				ctrl.draw_circle(dp, 3.6 + float(di % 2) * 1.4, Color(0.82, 0.92, 0.98, drop_alpha))
				ctrl.draw_circle(dp + Vector2(-1.0, -1.2), 1.4, Color(1.0, 1.0, 1.0, drop_alpha * 1.15))

	# 1) Cover Vignette & Directional Stealth Awareness Arcs (`P3`, `DS3-Q8-B`, `DS3-Q9`)
	if not ProfileManager.is_stealth_hud_hidden() and player_ref != null:
		if player_ref.is_in_effective_stealth_cover():
			var edge := Color(0.06, 0.14, 0.07, 0.28)
			ctrl.draw_rect(Rect2(0, 0, 1280, 26), edge, true)
			ctrl.draw_rect(Rect2(0, 694, 1280, 26), edge, true)
			if font != null:
				ctrl.draw_string(font, Vector2(582, 392), "[IN COVER]", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.58, 0.88, 0.62, 0.85))

		if is_inside_tree():
			var p_fwd := -player_ref.global_transform.basis.z
			p_fwd.y = 0.0
			var p_right := player_ref.global_transform.basis.x
			p_right.y = 0.0
			if p_fwd.length_squared() > 0.01 and p_right.length_squared() > 0.01:
				p_fwd = p_fwd.normalized()
				p_right = p_right.normalized()
				for n: Node in get_tree().get_nodes_in_group("primates"):
					if n is PrimateAgent:
						var ape := n as PrimateAgent
						var det: float = ape.get_detection_level()
						if det <= 0.08:
							continue
						var d := ape.global_position.distance_to(player_ref.global_position)
						if d > 38.0:
							continue
						var to_a := ape.global_position - player_ref.global_position
						to_a.y = 0.0
						if to_a.length_squared() < 0.01:
							continue
						to_a = to_a.normalized()
						var rel_ang := atan2(to_a.dot(p_right), to_a.dot(p_fwd)) - PI * 0.5
						var arc_span := lerpf(0.14, 0.42, det)
						var a_col := Color(0.95, 0.20, 0.16, 0.92) if det >= 0.94 else (Color(0.98, 0.72, 0.18, 0.82) if det >= 0.5 else Color(0.92, 0.96, 0.88, 0.52))
						ctrl.draw_arc(center, 64.0, rel_ang - arc_span, rel_ang + arc_span, 14, a_col, 2.5 + det * 2.5)
						if det >= 0.95 and _spotted_sting_cooldown <= 0.0 and has_node("/root/AudioDirector"):
							_spotted_sting_cooldown = 4.5
							AudioDirector.play_cue("stealth_spotted_sting", player_ref.global_position, 0.25)

	# 2) Low-HP & Pain Vignette + Directional Crimson Damage Arcs (`P2`, `DS3-Q11-C`)
	var low_hp_alpha := clampf((30.0 - player_ref.trauma.hp) / 30.0, 0.0, 0.45) if player_ref != null else 0.0
	var vign := maxf(_pain_vignette_alpha, low_hp_alpha)
	if vign > 0.02:
		var vcol := Color(0.75, 0.06, 0.05, vign * 0.55)
		ctrl.draw_rect(Rect2(0, 0, 1280, 34), vcol, true)
		ctrl.draw_rect(Rect2(0, 686, 1280, 34), vcol, true)
		ctrl.draw_rect(Rect2(0, 34, 28, 652), vcol, true)
		ctrl.draw_rect(Rect2(1252, 34, 28, 652), vcol, true)

	if ProfileManager.show_damage_arcs and player_ref != null and not _active_damage_arcs.is_empty():
		var pf := -player_ref.global_transform.basis.z
		pf.y = 0.0
		var pr := player_ref.global_transform.basis.x
		pr.y = 0.0
		if pf.length_squared() > 0.01 and pr.length_squared() > 0.01:
			pf = pf.normalized()
			pr = pr.normalized()
			for arc: Dictionary in _active_damage_arcs:
				var to_atk := (arc["pos"] as Vector3) - player_ref.global_position
				to_atk.y = 0.0
				if to_atk.length_squared() > 0.01:
					to_atk = to_atk.normalized()
					var ang := atan2(to_atk.dot(pr), to_atk.dot(pf)) - PI * 0.5
					var a_alpha := clampf(float(arc["ttl"]) / float(arc["max_ttl"]), 0.0, 1.0)
					ctrl.draw_arc(center, 108.0, ang - 0.42, ang + 0.42, 18, Color(0.95, 0.14, 0.12, a_alpha * 0.88), 7.5)

	# 3) Tactile X Hitmarkers (`DS3-Q13-A`)
	if ProfileManager.show_hitmarkers and _hit_flash_timer > 0.0:
		var h_alpha := clampf(_hit_flash_timer / 0.42, 0.0, 1.0)
		var hm_col := Color(0.98, 0.98, 0.98, h_alpha)
		if _last_hit_kind in ["headshot", "kill_headshot", "kill", "weakspot_pierce"]:
			hm_col = Color(1.0, 0.28, 0.16, h_alpha)
		elif _last_hit_kind == "limb_cripple":
			hm_col = Color(0.98, 0.72, 0.16, h_alpha)
		elif _last_hit_kind == "armor_glance":
			hm_col = Color(0.65, 0.72, 0.78, h_alpha)
		for sgn_x: float in [-1.0, 1.0]:
			for sgn_y: float in [-1.0, 1.0]:
				var p1 := center + Vector2(sgn_x * 6.0, sgn_y * 6.0)
				var p2 := center + Vector2(sgn_x * 14.0, sgn_y * 14.0)
				ctrl.draw_line(p1, p2, hm_col, 2.4)
				if _last_hit_kind in ["headshot", "kill_headshot", "kill"]:
					ctrl.draw_line(center + Vector2(sgn_x * 16.0, sgn_y * 16.0), center + Vector2(sgn_x * 21.0, sgn_y * 21.0), Color(1.0, 0.85, 0.22, h_alpha), 2.8)

	# 4) Reload Progress Arc/Bar & `[RELOADING...]` Indicator (`RV-26`)
	if player_ref != null and player_ref._reloading:
		var r_total := maxf(0.05, player_ref._reload_total_sec)
		var r_prog := clampf(1.0 - (player_ref._reload_timer / r_total), 0.0, 1.0)
		ctrl.draw_arc(center, 22.0, 0.0, TAU, 28, Color(0.18, 0.22, 0.20, 0.55), 2.5)
		ctrl.draw_arc(center, 22.0, -PI * 0.5, -PI * 0.5 + TAU * r_prog, 28, Color(0.96, 0.82, 0.26, 0.94), 2.8)
		var bar_rect := Rect2(center.x - 36.0, center.y + 18.0, 72.0, 4.0)
		ctrl.draw_rect(bar_rect, Color(0.08, 0.10, 0.09, 0.78), true)
		ctrl.draw_rect(Rect2(bar_rect.position, Vector2(bar_rect.size.x * r_prog, bar_rect.size.y)), Color(0.96, 0.82, 0.26, 0.94), true)
		if font != null:
			ctrl.draw_string(font, Vector2(center.x - 46.0, center.y + 36.0), "[RELOADING... %.1fs]" % maxf(0.0, player_ref._reload_timer), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.98, 0.86, 0.34, 0.95))

	# 5) Grounded [B] Scouted Tracking Chevrons (`DS3-Q15-A`)
	if player_ref != null and player_ref.camera != null and is_inside_tree():
		var cam := player_ref.camera
		for n: Node in get_tree().get_nodes_in_group("primates"):
			if n is PrimateAgent:
				var ape := n as PrimateAgent
				if ape.state == PrimateAgent.AIState.DEAD or ape.scouted_tag_remaining_sec <= 0.0:
					continue
				var w_pt := ape.global_position + Vector3(0.0, ape.profile.greybox_scale.y + 0.55, 0.0)
				if cam.is_position_behind(w_pt):
					continue
				var sp := cam.unproject_position(w_pt)
				if sp.x < 20.0 or sp.x > 1260.0 or sp.y < 20.0 or sp.y > 700.0:
					continue
				var fade := clampf(1.0 - (ape.scouted_occluded_sec / 6.0), 0.15, 1.0)
				var ch_c := Color(1.0, 0.78, 0.24, fade)
				ctrl.draw_line(sp + Vector2(-7, -8), sp + Vector2(0, 0), ch_c, 2.2)
				ctrl.draw_line(sp + Vector2(7, -8), sp + Vector2(0, 0), ch_c, 2.2)
				if font != null:
					ctrl.draw_string(font, sp + Vector2(-28, -12), ape.profile.display_name.left(12), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, ch_c)


func _make_hud_bar(pos: Vector2, sz: Vector2, fill_col: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.position = pos
	bar.size = sz
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.value = 100.0
	bar.show_percentage = false
	var sb_fill := StyleBoxFlat.new()
	sb_fill.bg_color = fill_col
	sb_fill.set_corner_radius_all(2)
	bar.add_theme_stylebox_override("fill", sb_fill)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bar)
	return bar


func _make_slider_row(lbl: String, min_v: float, max_v: float, step_v: float, init_v: float, cb: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	var l := Label.new()
	l.custom_minimum_size = Vector2(210, 0)
	l.text = "%s: %.2f" % [lbl, init_v]
	row.add_child(l)
	var sl := HSlider.new()
	sl.custom_minimum_size = Vector2(300, 0)
	sl.min_value = min_v
	sl.max_value = max_v
	sl.step = step_v
	sl.value = init_v
	sl.value_changed.connect(func(v: float) -> void:
		l.text = "%s: %.2f" % [lbl, v]
		cb.call(v)
	)
	row.add_child(sl)
	return row


func _add_checkbox(parent: Control, lbl: String, init_val: bool, cb: Callable) -> CheckBox:
	var c := CheckBox.new()
	c.text = lbl
	c.button_pressed = init_val
	c.toggled.connect(cb)
	parent.add_child(c)
	return c


func _on_siege_status(elapsed_sec: float, captains_spawned: bool, captains_remaining: int, active_raiders: int) -> void:
	if captains_spawned:
		_siege_status_text = "SAMPLE 9 SIEGE — ELIMINATE RAID CAPTAINS: %d LEFT (Active Raiders: %d)" % [captains_remaining, active_raiders]
	else:
		var rem := maxf(0.0, RaidDirector.SIEGE_CAPTAIN_UNLOCK_SEC - elapsed_sec)
		_siege_status_text = "SAMPLE 9 SIEGE — SURVIVE %.0fs UNTIL RAID CAPTAINS ARRIVE (Raiders: %d)" % [rem, active_raiders]


func _on_perimeter_warning(in_warning: bool, countdown_sec: float, chopper_dispatched: bool) -> void:
	if not in_warning:
		_water_warning_text = ""
	elif chopper_dispatched:
		_water_warning_text = "CONTRACT TERMINATED — AETHELGARD SECURITY CHOPPER LOCKED ON!"
	else:
		_water_warning_text = "DEEP WATER WARNING: RETURN TO ISLAND IN %.1fs OR CONTRACT TERMINATES!" % countdown_sec


func _on_generator_state_changed(is_running: bool, fuel_ratio: float) -> void:
	_gen_state_known = true
	_gen_running = is_running
	_gen_fuel_ratio = fuel_ratio


func _on_cryo_vial_state_changed(stored_count: int, spoilage_remaining_sec: float, powered: bool) -> void:
	_cryo_state_known = true
	_cryo_stored_count = stored_count
	_cryo_spoil_sec = spoilage_remaining_sec
	_cryo_powered = powered


func _on_radio_voice_line(speaker: String, text: String, duration_sec: float) -> void:
	_radio_label.text = "[%s]: %s" % [speaker, text]
	_radio_clear_timer = duration_sec


func _on_radio_alarm_chirp(sensor_type: String, _source_pos: Vector3) -> void:
	_radio_label.text = "[RADIO STATIC] *KSSSHHT* %s tripped at Forward Camp!" % sensor_type.to_upper()
	_radio_clear_timer = 5.0


func _on_hud_glitch(pct: float) -> void:
	_radio_label.text = "[HUD TELEMETRY OVERRIDE] POPULATION ERADICATION: %.1f%%" % pct
	_radio_clear_timer = 6.0
