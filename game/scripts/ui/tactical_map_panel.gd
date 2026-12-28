class_name TacticalMapPanel
extends PanelContainer

## Pelagus 2.0 Dual Navigation Map System (`[M]` — Locked Q6.4, Upgraded for 3.0 km Volcanic Archipelago):
## 1) **Hand-Held Fold-Out Tactical Paper Map** (Anywhere out in the jungle):
##    - Warm parchment topological contour map rendering the REAL asymmetric 3.0 km Volcanic Archipelago,
##      Southeast Sandbar Causeway & Offshore Reef Islet, Twin Watershed Rivers & 36m Waterfall,
##      Mt. Pelagus 226m Stratovolcano, all 7 `[C1–C7]` Clearing Nodes, 5 Survey Ziplines, active `[CAMP]` pin,
##      and **hand-drawn pencil circles** around discovered Field Logs & Alpha Clue trails — **NO live GPS dot!**
## 2) **Base Camp Full Digital Tracking System HUD Map** (ONLY at powered Forward Camp `<13.5m` or Camp Terminal):
##    - High-tech Aethelgard satellite telemetry grid showing **LIVE Player GPS arrow**, **live Paranoia & Heat
##      sector overlays**, **active Parachute Supply Drops**, and **triangulated Alpha signal zones**!

const MAP_WORLD_EXTENT: float = 1260.0

var is_digital_camp_mode: bool = false
var player_ref: PlayerController = null
var camp_ref: ForwardCamp = null

var _header_label: Label = null
var _canvas_drawer: _MapCanvasControl = null
var _legend_label: Label = null
var _land_mask_tex_paper: ImageTexture = null
var _land_mask_tex_digital: ImageTexture = null


class _MapCanvasControl extends Control:
	var owner_panel: TacticalMapPanel = null

	func _draw() -> void:
		if owner_panel != null:
			owner_panel._draw_map_contents(self)


func _ready() -> void:
	name = "TacticalMapPanel"
	position = Vector2(240, 62)
	size = Vector2(800, 548)
	custom_minimum_size = Vector2(800, 548)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.09, 0.08, 0.95)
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
	_canvas_drawer.custom_minimum_size = Vector2(440, 440)
	_canvas_drawer.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_canvas_drawer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_canvas_drawer)

	_legend_label = Label.new()
	_legend_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_legend_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_legend_label.custom_minimum_size = Vector2(760, 36)
	_legend_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_legend_label)
	add_child(vbox)


func _ensure_archipelago_topography_textures() -> void:
	if _land_mask_tex_paper != null and _land_mask_tex_digital != null:
		return
	var w := 256
	var h := 256
	var img_p := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var img_d := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for py: int in range(h):
		var v := float(py) / float(h - 1)
		var wz := (v * 2.0 - 1.0) * MAP_WORLD_EXTENT
		for px: int in range(w):
			var u := float(px) / float(w - 1)
			var wx := (u * 2.0 - 1.0) * MAP_WORLD_EXTENT
			var elev := PelagusIslandBuilder.sample_height(wx, wz)
			var lava := PelagusIslandBuilder.get_lava_intensity_at(wx, wz)
			var p_col: Color
			var d_col: Color
			if elev < -3.2:
				p_col = Color(0.68, 0.72, 0.64, 0.96)
				d_col = Color(0.02, 0.06, 0.10, 0.98)
			elif elev < 0.15:
				# Turquoise coral lagoon & wadeable SE sandbar causeway!
				p_col = Color(0.58, 0.74, 0.66, 0.96)
				d_col = Color(0.06, 0.28, 0.32, 0.98)
			elif lava > 0.48:
				p_col = Color(0.72, 0.26, 0.14, 0.98)
				d_col = Color(0.95, 0.36, 0.08, 0.98)
			else:
				var contour := fmod(maxf(0.0, elev), 25.0)
				var is_line := contour < 2.2 and elev > 4.0
				var alt_t := clampf(elev / 210.0, 0.0, 1.0)
				p_col = Color(0.76, 0.70, 0.50).lerp(Color(0.54, 0.44, 0.32), alt_t)
				d_col = Color(0.07, 0.20, 0.18).lerp(Color(0.18, 0.36, 0.32), alt_t)
				if is_line:
					p_col = p_col.darkened(0.18)
					d_col = d_col.lightened(0.14)
			img_p.set_pixel(px, py, p_col)
			img_d.set_pixel(px, py, d_col)
	_land_mask_tex_paper = ImageTexture.create_from_image(img_p)
	_land_mask_tex_digital = ImageTexture.create_from_image(img_d)


func open_map(force_digital_if_powered: bool = false) -> void:
	_ensure_archipelago_topography_textures()
	var at_camp := false
	var camp_powered := false
	if player_ref != null and camp_ref != null:
		at_camp = player_ref.global_position.distance_to(camp_ref.global_position) <= 13.5
		camp_powered = camp_ref.generator != null and camp_ref.generator.is_running and not camp_ref.generator.is_broken

	is_digital_camp_mode = (at_camp or force_digital_if_powered) and camp_powered
	if (at_camp or force_digital_if_powered) and not camp_powered:
		EventBus.radio_voice_line.emit("SYSTEM", "Camp Generator OFFLINE — Digital Tracking System unpowered; unfolding backup Paper Map.", 3.5)

	if is_digital_camp_mode:
		_header_label.text = "AETHELGARD BASE CAMP — DIGITAL SATELLITE TRACKING SYSTEM (3.0 KM ARCHIPELAGO) [M / ESC]"
		_header_label.modulate = Color(0.28, 0.96, 0.86)
		_legend_label.text = "LIVE GPS: Cyan Dot  |  GREEN: Active Camp [C1-C7]  |  DASHED: Ziplines  |  ORANGE: Paranoia & Supply Drops  |  RED: Alpha Zones"
	else:
		_header_label.text = "PELAGUS ARCHIPELAGO (3.0 KM) — FOLD-OUT TOPOLOGICAL PAPER MAP [M / ESC — No Live GPS]"
		_header_label.modulate = Color(0.94, 0.84, 0.58)
		_legend_label.text = "NO GPS IN FIELD — Navigate via Top Compass!  |  [C1-C7] Clearings  |  Teal Band: Wadeable Reef Sandbar -> Offshore Islet"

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
	var u := clampf((wx + MAP_WORLD_EXTENT) / (2.0 * MAP_WORLD_EXTENT), 0.0, 1.0)
	var v := clampf((wz + MAP_WORLD_EXTENT) / (2.0 * MAP_WORLD_EXTENT), 0.0, 1.0)
	return Vector2(u * rect_size.x, v * rect_size.y)


func _draw_map_contents(ctrl: Control) -> void:
	_ensure_archipelago_topography_textures()
	var sz := ctrl.size
	if sz.x < 10.0 or absf(sz.x - sz.y) > 4.0:
		sz = Vector2(440, 440)
	var font := ThemeDB.fallback_font

	var bg_tex := _land_mask_tex_digital if is_digital_camp_mode else _land_mask_tex_paper
	if bg_tex != null:
		ctrl.draw_texture_rect(bg_tex, Rect2(Vector2.ZERO, sz), false)

	if is_digital_camp_mode:
		for gx: int in range(1, 10):
			var px := (float(gx) / 10.0) * sz.x
			ctrl.draw_line(Vector2(px, 0), Vector2(px, sz.y), Color(0.10, 0.34, 0.38, 0.35), 1.0)
		for gy: int in range(1, 8):
			var py := (float(gy) / 8.0) * sz.y
			ctrl.draw_line(Vector2(0, py), Vector2(sz.x, py), Color(0.10, 0.34, 0.38, 0.35), 1.0)
	else:
		ctrl.draw_line(Vector2(sz.x * 0.5, 0), Vector2(sz.x * 0.5, sz.y), Color(0.46, 0.38, 0.26, 0.42), 1.5)
		ctrl.draw_line(Vector2(0, sz.y * 0.5), Vector2(sz.x, sz.y * 0.5), Color(0.46, 0.38, 0.26, 0.42), 1.5)

	var ink_col := Color(0.35, 0.92, 0.84) if is_digital_camp_mode else Color(0.18, 0.14, 0.10)
	var water_col := Color(0.18, 0.75, 0.86, 0.85) if is_digital_camp_mode else Color(0.22, 0.48, 0.56, 0.85)

	# Draw East Waterfall River & West Gorge River -> Mangrove Delta
	var east_riv := [Vector2(45, -252), Vector2(145, -205), Vector2(285, -96), Vector2(302, -62), Vector2(435, -10), Vector2(520, 2)]
	for ri: int in range(east_riv.size() - 1):
		ctrl.draw_line(_world_to_map(east_riv[ri].x, east_riv[ri].y, sz), _world_to_map(east_riv[ri + 1].x, east_riv[ri + 1].y, sz), water_col, 2.2)
	var west_riv := [Vector2(-145, -262), Vector2(-210, -110), Vector2(-225, 75), Vector2(-520, 130), Vector2(-980, 190)]
	for wi: int in range(west_riv.size() - 1):
		ctrl.draw_line(_world_to_map(west_riv[wi].x, west_riv[wi].y, sz), _world_to_map(west_riv[wi + 1].x, west_riv[wi + 1].y, sz), water_col, 2.2)

	# Draw Highland Rope Bridge & 5 Survey Ziplines
	ctrl.draw_line(_world_to_map(-30.0, -234.0, sz), _world_to_map(-30.0, -294.0, sz), ink_col, 2.5)
	if is_inside_tree():
		var zip_col := Color(0.92, 0.82, 0.35, 0.75) if is_digital_camp_mode else Color(0.36, 0.26, 0.16, 0.75)
		for zn: Node in get_tree().get_nodes_in_group("survey_ziplines"):
			if zn is SurveyZipline:
				var zl := zn as SurveyZipline
				ctrl.draw_dashed_line(_world_to_map(zl.start_ground_pos.x, zl.start_ground_pos.z, sz), _world_to_map(zl.end_ground_pos.x, zl.end_ground_pos.z, sz), zip_col, 1.5, 5.0)

	# Clean non-overlapping Archipelago Region Labels
	if font != null:
		ctrl.draw_string(font, _world_to_map(-145.0, 565.0, sz), "S1 LAGOON", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, ink_col)
		ctrl.draw_string(font, _world_to_map(735.0, 745.0, sz), "S8 ISLET", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, ink_col)
		ctrl.draw_string(font, _world_to_map(-1020.0, 260.0, sz), "S6 MANGROVE", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, ink_col)
		ctrl.draw_string(font, _world_to_map(-420.0, 70.0, sz), "S2 DAM", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, ink_col)
		ctrl.draw_string(font, _world_to_map(185.0, -135.0, sz), "S3 FALLS", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, ink_col)
		ctrl.draw_string(font, _world_to_map(520.0, 120.0, sz), "S7 KARST", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, ink_col)
		ctrl.draw_string(font, _world_to_map(-580.0, -245.0, sz), "S4 GORGE", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, ink_col)
		ctrl.draw_string(font, _world_to_map(-210.0, -765.0, sz), "S5 MT. PELAGUS", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.96, 0.44, 0.22) if is_digital_camp_mode else Color(0.45, 0.16, 0.12))
		# 500m graphic scale bar (exact isotropic projection!)
		var bar_p0 := Vector2(12.0, sz.y - 16.0)
		var bar_len := (500.0 / (2.0 * MAP_WORLD_EXTENT)) * sz.x
		ctrl.draw_line(bar_p0, bar_p0 + Vector2(bar_len, 0.0), ink_col, 2.5)
		ctrl.draw_line(bar_p0 + Vector2(0.0, -4.0), bar_p0 + Vector2(0.0, 4.0), ink_col, 2.0)
		ctrl.draw_line(bar_p0 + Vector2(bar_len, -4.0), bar_p0 + Vector2(bar_len, 4.0), ink_col, 2.0)
		ctrl.draw_string(font, bar_p0 + Vector2(bar_len + 6.0, 4.0), "500m", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, ink_col)

	# Draw all 7 Clearing Nodes [C1-C7] + Active Camp Pin (zero label collisions!)
	var c_offsets: Array[Vector2] = [
		Vector2(9, 12), Vector2(-52, 16), Vector2(9, 4), Vector2(-52, -8),
		Vector2(9, -6), Vector2(9, -6), Vector2(9, 4),
	]
	for idx_c: int in range(PelagusIslandBuilder.CLEARING_SPECS.size()):
		var spec: Dictionary = PelagusIslandBuilder.CLEARING_SPECS[idx_c]
		var cp: Vector3 = spec["pos"]
		var c_id: int = int(spec.get("index", idx_c + 1))
		var mpt := _world_to_map(cp.x, cp.z, sz)
		var is_act := (c_id == GameState.active_camp_clearing)
		var c_col := Color(0.22, 0.96, 0.45) if is_act else (Color(0.95, 0.78, 0.25) if is_digital_camp_mode else Color(0.26, 0.18, 0.10))
		ctrl.draw_circle(mpt, 6.0 if is_act else 4.2, c_col)
		if font != null:
			var off_v := c_offsets[idx_c] if idx_c < c_offsets.size() else Vector2(8, 4)
			ctrl.draw_string(font, mpt + off_v, "[CAMP C%d]" % c_id if is_act else "[C%d]" % c_id, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, c_col)

	# Draw Hand-Penciled Discovery Circles
	for mc: Dictionary in GameState.discovered_map_circles:
		var cpt := _world_to_map(float(mc["x"]), float(mc["z"]), sz)
		var p_col := Color(1.0, 0.42, 0.25, 0.9) if is_digital_camp_mode else Color(0.68, 0.16, 0.12, 0.85)
		ctrl.draw_arc(cpt, 13.0, 0.0, TAU, 24, p_col, 2.0)
		if font != null:
			ctrl.draw_string(font, cpt + Vector2(-20, -15), str(mc["label"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, p_col)

	# Draw dropped [RECOVERY PACK] & set-down [CRYO-CASE]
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

	if is_digital_camp_mode:
		for p_cell: Vector2i in IslandBlackboard.cell_paranoia.keys():
			var p_val: float = float(IslandBlackboard.cell_paranoia[p_cell])
			if p_val >= 0.15:
				var wx := (float(p_cell.x) + 0.5) * IslandBlackboard.TERRITORY_CELL_SIZE_M
				var wz := (float(p_cell.y) + 0.5) * IslandBlackboard.TERRITORY_CELL_SIZE_M
				var hpt := _world_to_map(wx, wz, sz)
				ctrl.draw_circle(hpt, 18.0, Color(0.98, 0.52, 0.12, clampf(p_val * 0.42, 0.08, 0.38)))

		var alpha_label_layout: Dictionary = {
			"siamang": {"tag": "SIAMANG", "off": Vector2(-58, 5)},
			"white_cheeked_gibbon": {"tag": "GIBBON", "off": Vector2(14, 5)},
			"bornean_orangutan": {"tag": "BORNEAN", "off": Vector2(-64, -14)},
			"sumatran_orangutan": {"tag": "SUMATRAN", "off": Vector2(14, -16)},
			"bonobo": {"tag": "BONOBO", "off": Vector2(-56, 18)},
			"common_chimpanzee": {"tag": "CHIMP", "off": Vector2(-48, -16)},
			"western_chimpanzee": {"tag": "W.CHIMP", "off": Vector2(15, -8)},
			"tapanuli_orangutan": {"tag": "TAPANULI", "off": Vector2(15, 14)},
			"western_lowland_gorilla": {"tag": "W.GORILLA", "off": Vector2(-68, -12)},
			"eastern_mountain_gorilla": {"tag": "MT.GORILLA", "off": Vector2(-78, -4)},
		}
		for sp_id: String in DynamicWildlifeDirector.ALPHA_LAIR_ANCHORS.keys():
			if not GameState.has_secured_species_sample(sp_id):
				var lair: Vector3 = DynamicWildlifeDirector.ALPHA_LAIR_ANCHORS[sp_id]
				var lpt := _world_to_map(lair.x, lair.z, sz)
				ctrl.draw_arc(lpt, 12.0, 0.0, TAU, 20, Color(1.0, 0.25, 0.28, 0.85), 1.8)
				if font != null:
					var l_info: Dictionary = alpha_label_layout.get(sp_id, {})
					var l_tag: String = str(l_info.get("tag", sp_id.substr(0, 6).to_upper()))
					var l_off: Vector2 = l_info.get("off", Vector2(12, 4))
					ctrl.draw_string(font, lpt + l_off, l_tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1.0, 0.45, 0.45))

		if is_inside_tree():
			for pod: Node in get_tree().get_nodes_in_group("parachute_supply_pods"):
				if pod is Node3D:
					var ppt := _world_to_map((pod as Node3D).global_position.x, (pod as Node3D).global_position.z, sz)
					ctrl.draw_circle(ppt, 5.0, Color(1.0, 0.58, 0.14))

		if player_ref != null:
			var pl_pt := _world_to_map(player_ref.global_position.x, player_ref.global_position.z, sz)
			ctrl.draw_circle(pl_pt, 5.5, Color(0.22, 0.96, 1.0))
			if font != null:
				ctrl.draw_string(font, pl_pt + Vector2(9, -10), "YOU (GPS)", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.22, 0.96, 1.0))
