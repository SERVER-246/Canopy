class_name TacticalMapPanel
extends PanelContainer

## Dual Navigation Map System (`[M]` — Locked Q6.4):
## 1) **Hand-Held Fold-Out Tactical Paper Map** (Anywhere out in the jungle):
##    - Warm parchment contour map showing Pelagus Island's 5 Biomes, Rivers/Marsh, Caves, Rope Bridge,
##      the 5 `[C1–C5]` Clearing Nodes, your active `[CAMP]` pin, and **hand-drawn pencil circles**
##      around discovered Field Logs & Alpha Clue trails — **NO live GPS player dot and NO live radar blips!**
## 2) **Base Camp Full Digital Tracking System HUD Map** (ONLY at powered Forward Camp `<13m` or Camp Terminal):
##    - High-tech Aethelgard satellite telemetry grid showing **LIVE Player GPS arrow**, **live Paranoia & Heat
##      sector overlays**, **Radio Tripwire / Trail Cam sensor status**, **active Parachute Supply Drops**, and
##      **triangulated Alpha signal zones**!

var is_digital_camp_mode: bool = false
var player_ref: PlayerController = null
var camp_ref: ForwardCamp = null

var _header_label: Label = null
var _canvas_drawer: _MapCanvasControl = null
var _legend_label: Label = null


class _MapCanvasControl extends Control:
	var owner_panel: TacticalMapPanel = null

	func _draw() -> void:
		if owner_panel != null:
			owner_panel._draw_map_contents(self)


func _ready() -> void:
	name = "TacticalMapPanel"
	position = Vector2(240, 66)
	size = Vector2(800, 540)
	custom_minimum_size = Vector2(800, 540)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.09, 0.08, 0.94)
	sb.border_color = Color(0.68, 0.60, 0.38, 0.95)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	add_theme_stylebox_override("panel", sb)

	var vbox := VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_header_label = Label.new()
	_header_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_header_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_header_label)

	_canvas_drawer = _MapCanvasControl.new()
	_canvas_drawer.owner_panel = self
	_canvas_drawer.custom_minimum_size = Vector2(764, 428)
	_canvas_drawer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_canvas_drawer)

	_legend_label = Label.new()
	_legend_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_legend_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_legend_label.custom_minimum_size = Vector2(760, 36)
	_legend_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_legend_label)
	add_child(vbox)


func open_map(force_digital_if_powered: bool = false) -> void:
	var at_camp := false
	var camp_powered := false
	if player_ref != null and camp_ref != null:
		at_camp = player_ref.global_position.distance_to(camp_ref.global_position) <= 13.5
		camp_powered = camp_ref.generator != null and camp_ref.generator.is_running and not camp_ref.generator.is_broken

	is_digital_camp_mode = (at_camp or force_digital_if_powered) and camp_powered
	if (at_camp or force_digital_if_powered) and not camp_powered:
		EventBus.radio_voice_line.emit("SYSTEM", "Camp Generator OFFLINE — Digital Tracking System unpowered; unfolding backup Paper Map.", 3.5)

	if is_digital_camp_mode:
		_header_label.text = "AETHELGARD BASE CAMP — DIGITAL SATELLITE TRACKING SYSTEM [M / ESC to Close]"
		_header_label.modulate = Color(0.28, 0.96, 0.86)
		_legend_label.text = "LIVE GPS: Cyan Dot  |  GREEN: Active Camp  |  ORANGE: Paranoia/Heat Overlay & Supply Drops  |  RED RING: Triangulated Alpha Zone"
	else:
		_header_label.text = "PELAGUS SANCTUARY ISLAND — FOLD-OUT TACTICAL PAPER MAP [M / ESC to Close — No Live GPS]"
		_header_label.modulate = Color(0.94, 0.84, 0.58)
		_legend_label.text = "NO GPS IN FIELD — Navigate via Top Compass!  |  [C1-C5] Clearings  |  Red Pencil Circles: Discovered Clues & Logs"

	visible = true
	if player_ref != null:
		player_ref.ui_blocks_input = true
	if not DisplayServer.get_name().to_lower().contains("headless"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if _canvas_drawer != null:
		_canvas_drawer.queue_redraw()


func refresh_if_visible() -> void:
	if visible and _canvas_drawer != null:
		_canvas_drawer.queue_redraw()


func _world_to_map(wx: float, wz: float, rect_size: Vector2) -> Vector2:
	var u := clampf((wx + 560.0) / 1120.0, 0.0, 1.0)
	var v := clampf((wz + 560.0) / 1120.0, 0.0, 1.0)
	return Vector2(u * rect_size.x, v * rect_size.y)


func _draw_map_contents(ctrl: Control) -> void:
	var sz := ctrl.size
	if sz.x < 10.0:
		sz = Vector2(784, 496)
	var center := sz * 0.5
	var font := ThemeDB.fallback_font

	if is_digital_camp_mode:
		# High-contrast dark satellite radar canvas + tactical grid
		ctrl.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.02, 0.06, 0.08, 0.98), true)
		for gx: int in range(1, 10):
			var px := (float(gx) / 10.0) * sz.x
			ctrl.draw_line(Vector2(px, 0), Vector2(px, sz.y), Color(0.10, 0.30, 0.34, 0.45), 1.0)
		for gy: int in range(1, 8):
			var py := (float(gy) / 8.0) * sz.y
			ctrl.draw_line(Vector2(0, py), Vector2(sz.x, py), Color(0.10, 0.30, 0.34, 0.45), 1.0)
		ctrl.draw_arc(center, minf(sz.x, sz.y) * 0.44, 0.0, TAU, 64, Color(0.18, 0.72, 0.68, 0.8), 2.0)
	else:
		# Weathered topological parchment paper map + fold creases!
		ctrl.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.82, 0.75, 0.58, 0.97), true)
		ctrl.draw_line(Vector2(sz.x * 0.5, 0), Vector2(sz.x * 0.5, sz.y), Color(0.62, 0.55, 0.40, 0.55), 1.5)
		ctrl.draw_line(Vector2(0, sz.y * 0.5), Vector2(sz.x, sz.y * 0.5), Color(0.62, 0.55, 0.40, 0.55), 1.5)
		ctrl.draw_circle(center, minf(sz.x, sz.y) * 0.44, Color(0.72, 0.68, 0.48, 0.95))
		ctrl.draw_arc(center, minf(sz.x, sz.y) * 0.44, 0.0, TAU, 64, Color(0.28, 0.22, 0.14, 0.9), 2.5)
		ctrl.draw_arc(center, minf(sz.x, sz.y) * 0.31, 0.0, TAU, 48, Color(0.42, 0.35, 0.22, 0.45), 1.0)

	var ink_col := Color(0.35, 0.92, 0.84) if is_digital_camp_mode else Color(0.18, 0.14, 0.10)

	# Draw Marsh Basin, Limestone Cave, Highland Rope Bridge & Volcanic Caldera contours
	var marsh_pt := _world_to_map(-225.0, 75.0, sz)
	ctrl.draw_circle(marsh_pt, 38.0, Color(0.12, 0.42, 0.45, 0.45) if is_digital_camp_mode else Color(0.45, 0.56, 0.48, 0.55))
	var cald_pt := _world_to_map(0.0, -430.0, sz)
	ctrl.draw_arc(cald_pt, 34.0, 0.0, TAU, 36, Color(0.95, 0.38, 0.22, 0.8) if is_digital_camp_mode else Color(0.36, 0.18, 0.14, 0.8), 2.0)
	var bridge_s := _world_to_map(-30.0, -234.0, sz)
	var bridge_n := _world_to_map(-30.0, -294.0, sz)
	ctrl.draw_line(bridge_s, bridge_n, ink_col, 2.5)

	if font != null:
		ctrl.draw_string(font, _world_to_map(-78.0, 472.0, sz), "S1 COASTAL BAMBOO", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, ink_col)
		ctrl.draw_string(font, marsh_pt + Vector2(-134, -56), "S2 MARSH RUINS", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, ink_col)
		ctrl.draw_string(font, _world_to_map(135.0, 128.0, sz), "S3 DEEP JUNGLE & CAVES", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, ink_col)
		ctrl.draw_string(font, _world_to_map(-348.0, -175.0, sz), "S4 HIGHLAND CRAGS", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, ink_col)
		ctrl.draw_string(font, cald_pt + Vector2(46, -28), "S5 VOLCANIC CALDERA", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, ink_col)

	# Draw all 5 Clearing Nodes + Active Camp Pin
	for spec: Dictionary in PelagusIslandBuilder.CLEARING_SPECS:
		var cp: Vector3 = spec["pos"]
		var mpt := _world_to_map(cp.x, cp.z, sz)
		var is_act := int(spec["sector"]) == GameState.active_camp_clearing
		var c_col := Color(0.22, 0.96, 0.45) if is_act else (Color(0.95, 0.78, 0.25) if is_digital_camp_mode else Color(0.28, 0.20, 0.12))
		ctrl.draw_circle(mpt, 6.5 if is_act else 4.5, c_col)
		if font != null:
			ctrl.draw_string(font, mpt + Vector2(9, 4), "[CAMP C%d]" % int(spec["sector"]) if is_act else "[C%d]" % int(spec["sector"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, c_col)

	# Draw Hand-Penciled Discovery Circles (Paper Map & Digital Map)!
	for mc: Dictionary in GameState.discovered_map_circles:
		var cpt := _world_to_map(float(mc["x"]), float(mc["z"]), sz)
		var p_col := Color(1.0, 0.42, 0.25, 0.9) if is_digital_camp_mode else Color(0.68, 0.16, 0.12, 0.85)
		ctrl.draw_arc(cpt, 15.0, 0.0, TAU, 24, p_col, 2.0)
		if font != null:
			ctrl.draw_string(font, cpt + Vector2(-22, -18), str(mc["label"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, p_col)

	# Draw dropped [RECOVERY PACK] & set-down [CRYO-CASE] on BOTH Paper Map and Digital Map (`22-I`, `O10`)!
	if is_inside_tree():
		for si: Node in get_tree().get_nodes_in_group("sector_interactables"):
			if si is SectorInteractable:
				var s_node := si as SectorInteractable
				if s_node.interactable_type == "death_recovery_pack":
					var rpt := _world_to_map(s_node.global_position.x, s_node.global_position.z, sz)
					ctrl.draw_rect(Rect2(rpt - Vector2(5, 5), Vector2(10, 10)), Color(1.0, 0.58, 0.12), true)
					if font != null:
						ctrl.draw_string(font, rpt + Vector2(8, 4), "[PACK]", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.68, 0.18))
				elif s_node.interactable_type == "dropped_cryo_case":
					var dcpt := _world_to_map(s_node.global_position.x, s_node.global_position.z, sz)
					ctrl.draw_rect(Rect2(dcpt - Vector2(4, 4), Vector2(8, 8)), Color(0.18, 0.85, 0.96), true)
					if font != null:
						ctrl.draw_string(font, dcpt + Vector2(8, 4), "[CASE]", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.24, 0.90, 1.0))

	# DIGITAL BASE CAMP EXCLUSIVE TELEMETRY (`Q6.4` — never shown on field Paper Map!):
	if is_digital_camp_mode:
		# 1) Paranoia Cell Heatmap Overlays
		for p_cell: Vector2i in IslandBlackboard.cell_paranoia.keys():
			var p_val: float = float(IslandBlackboard.cell_paranoia[p_cell])
			if p_val >= 0.15:
				var wx := (float(p_cell.x) + 0.5) * IslandBlackboard.TERRITORY_CELL_SIZE_M
				var wz := (float(p_cell.y) + 0.5) * IslandBlackboard.TERRITORY_CELL_SIZE_M
				var hpt := _world_to_map(wx, wz, sz)
				ctrl.draw_circle(hpt, 28.0, Color(0.98, 0.52, 0.12, clampf(p_val * 0.42, 0.08, 0.38)))

		# 2) Triangulated Unsecured Alpha Territory Zones (de-overlapped cleanly across all 5 sectors!)
		var alpha_label_layout: Dictionary = {
			"siamang": {"tag": "SIAMANG", "off": Vector2(-64, 6)},
			"white_cheeked_gibbon": {"tag": "GIBBON", "off": Vector2(20, 6)},
			"bornean_orangutan": {"tag": "BORNEAN", "off": Vector2(-72, -18)},
			"sumatran_orangutan": {"tag": "SUMATRAN", "off": Vector2(20, -22)},
			"bonobo": {"tag": "BONOBO", "off": Vector2(-64, 24)},
			"common_chimpanzee": {"tag": "CHIMP", "off": Vector2(-56, -22)},
			"western_chimpanzee": {"tag": "W.CHIMP", "off": Vector2(22, -10)},
			"tapanuli_orangutan": {"tag": "TAPANULI", "off": Vector2(22, 16)},
			"western_lowland_gorilla": {"tag": "W.GORILLA", "off": Vector2(-80, -16)},
			"eastern_mountain_gorilla": {"tag": "MT.GORILLA", "off": Vector2(-94, -4)},
		}
		for sp_id: String in DynamicWildlifeDirector.ALPHA_LAIR_ANCHORS.keys():
			if not GameState.has_secured_species_sample(sp_id):
				var lair: Vector3 = DynamicWildlifeDirector.ALPHA_LAIR_ANCHORS[sp_id]
				var lpt := _world_to_map(lair.x, lair.z, sz)
				ctrl.draw_arc(lpt, 18.0, 0.0, TAU, 24, Color(1.0, 0.25, 0.28, 0.85), 1.8)
				if font != null:
					var l_info: Dictionary = alpha_label_layout.get(sp_id, {})
					var l_tag: String = str(l_info.get("tag", sp_id.substr(0, 6).to_upper()))
					var l_off: Vector2 = l_info.get("off", Vector2(14, 4))
					ctrl.draw_string(font, lpt + l_off, l_tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.45, 0.45))

		# 3) Active Parachute Supply Drop Pods
		if is_inside_tree():
			for pod: Node in get_tree().get_nodes_in_group("parachute_supply_pods"):
				if pod is Node3D:
					var ppt := _world_to_map((pod as Node3D).global_position.x, (pod as Node3D).global_position.z, sz)
					ctrl.draw_circle(ppt, 5.5, Color(1.0, 0.58, 0.14))

		# 4) LIVE Player GPS Position Dot!
		if player_ref != null:
			var pl_pt := _world_to_map(player_ref.global_position.x, player_ref.global_position.z, sz)
			ctrl.draw_circle(pl_pt, 6.0, Color(0.22, 0.96, 1.0))
			if font != null:
				ctrl.draw_string(font, pl_pt + Vector2(10, -14), "YOU (GPS)", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.22, 0.96, 1.0))
