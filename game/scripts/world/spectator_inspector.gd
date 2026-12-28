class_name SpectatorInspector
extends Node3D

## Developer Free-Fly Spectator Camera & Live 3D World/AI Inspector (`F4` — Locked Q7.3).
## - `DEV_FULL_INSPECTOR = true` (Development Mode — Option A):
##   • `F4`: Toggle Free-Fly Spectator Camera (`WASD` + `Space` Up + `Ctrl/C` Down + `Wheel` fly speed)
##   • `F2`: Toggle atmospheric & volumetric fog ON/OFF for crystal-clear full-island inspection
##   • `F6`: Cycle Weather & Day/Night lighting (`Day Clear -> Mist -> Rainstorm -> Night`)
##   • `F7`: Toggle live 3D wireframe Spawn/Despawn rings (`45m / 110m / 160m`), Camp buffer (`50m`), & Ape `130°` Vision Cones
##   • `F8`: Test-spawn a live primate `12m` ahead of the spectator camera
## - Flipping `DEV_FULL_INSPECTOR = false` switches cleanly to Option B (simple camera + speed wheel + `F2` fog) for final builds!

const DEV_FULL_INSPECTOR: bool = true
const MIN_FLY_SPEED: float = 10.0
const MAX_FLY_SPEED: float = 420.0

var is_active: bool = false
var fly_speed: float = 48.0
var fog_suppressed: bool = false
var show_3d_rings_and_cones: bool = false
var show_hurtbox_wireframes: bool = false

var player_ref: PlayerController = null
var island_ref: Node = null
var weather_ref: WeatherController = null

var fly_cam: Camera3D = null
var _gizmo_mesh_inst: MeshInstance3D = null
var _gizmo_im: ImmediateMesh = null
var _overlay_layer: CanvasLayer = null
var _overlay_label: Label = null
var _yaw: float = 0.0
var _pitch: float = -0.18
var _spawn_species_idx: int = 0


func _ready() -> void:
	name = "SpectatorInspector"
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("spectator_inspector")

	fly_cam = Camera3D.new()
	fly_cam.name = "SpectatorCamera3D"
	fly_cam.fov = 78.0
	fly_cam.far = 11000.0
	fly_cam.current = false
	add_child(fly_cam)

	_gizmo_im = ImmediateMesh.new()
	_gizmo_mesh_inst = MeshInstance3D.new()
	_gizmo_mesh_inst.name = "Inspector3DGizmos"
	_gizmo_mesh_inst.top_level = true
	_gizmo_mesh_inst.mesh = _gizmo_im
	_gizmo_mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var gmat := StandardMaterial3D.new()
	gmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gmat.vertex_color_use_as_albedo = true
	_gizmo_mesh_inst.material_override = gmat
	_gizmo_mesh_inst.visible = false
	add_child(_gizmo_mesh_inst)

	_overlay_layer = CanvasLayer.new()
	_overlay_layer.layer = 18
	_overlay_layer.visible = false
	_overlay_label = Label.new()
	_overlay_label.position = Vector2(16, 86)
	_overlay_label.size = Vector2(680, 96)
	_overlay_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay_label.modulate = Color(0.45, 0.98, 0.85)
	_overlay_layer.add_child(_overlay_label)
	add_child(_overlay_layer)


func toggle_spectator() -> bool:
	set_spectator_active(not is_active)
	return is_active


func set_spectator_active(enable: bool) -> void:
	is_active = enable
	_overlay_layer.visible = is_active
	if is_active:
		if player_ref != null and player_ref.camera != null:
			global_position = player_ref.camera.global_position + Vector3(0.0, 2.5, 0.0)
			_yaw = player_ref.rotation.y
			_pitch = player_ref.head.rotation.x
			player_ref.ui_blocks_input = true
		fly_cam.rotation = Vector3(_pitch, _yaw, 0.0)
		fly_cam.current = true
		if not DisplayServer.get_name().to_lower().contains("headless"):
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		fly_cam.current = false
		if player_ref != null:
			if player_ref.camera != null:
				player_ref.camera.current = true
			player_ref.ui_blocks_input = false
		if not show_3d_rings_and_cones:
			_gizmo_mesh_inst.visible = false


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_F4:
			toggle_spectator()
			get_viewport().set_input_as_handled()
			return

		if not is_active:
			return

		if event.physical_keycode == KEY_F2:
			fog_suppressed = not fog_suppressed
			get_viewport().set_input_as_handled()
		elif DEV_FULL_INSPECTOR and event.physical_keycode == KEY_F6:
			_cycle_weather_and_time()
			get_viewport().set_input_as_handled()
		elif DEV_FULL_INSPECTOR and event.physical_keycode == KEY_F7:
			show_3d_rings_and_cones = not show_3d_rings_and_cones
			_gizmo_mesh_inst.visible = show_3d_rings_and_cones or show_hurtbox_wireframes
			get_viewport().set_input_as_handled()
		elif DEV_FULL_INSPECTOR and event.physical_keycode == KEY_F9:
			show_hurtbox_wireframes = not show_hurtbox_wireframes
			_gizmo_mesh_inst.visible = show_3d_rings_and_cones or show_hurtbox_wireframes
			get_viewport().set_input_as_handled()
		elif DEV_FULL_INSPECTOR and event.physical_keycode == KEY_F8:
			if event.shift_pressed:
				_spawn_species_idx = (_spawn_species_idx + 1) % SpeciesRegistry.CANON_IDS.size()
			else:
				_test_spawn_ape_ahead()
			get_viewport().set_input_as_handled()

	if not is_active:
		return

	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			fly_speed = clampf(fly_speed * 1.22, MIN_FLY_SPEED, MAX_FLY_SPEED)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			fly_speed = clampf(fly_speed / 1.22, MIN_FLY_SPEED, MAX_FLY_SPEED)

	if event is InputEventMouseMotion:
		var sens: float = 0.0022 * (GameState.mouse_sensitivity_scale if has_node("/root/GameState") else 1.0)
		_yaw -= event.relative.x * sens
		_pitch = clampf(_pitch - event.relative.y * sens, deg_to_rad(-88.0), deg_to_rad(88.0))
		fly_cam.rotation = Vector3(_pitch, _yaw, 0.0)


func _process(delta: float) -> void:
	if (show_3d_rings_and_cones or show_hurtbox_wireframes) and DEV_FULL_INSPECTOR:
		_rebuild_3d_debug_gizmos()

	if not is_active:
		return

	var fwd := -fly_cam.global_transform.basis.z
	var right := fly_cam.global_transform.basis.x
	var move := Vector3.ZERO
	if Input.is_physical_key_pressed(KEY_W): move += fwd
	if Input.is_physical_key_pressed(KEY_S): move -= fwd
	if Input.is_physical_key_pressed(KEY_D): move += right
	if Input.is_physical_key_pressed(KEY_A): move -= right
	if Input.is_physical_key_pressed(KEY_SPACE) or Input.is_physical_key_pressed(KEY_E): move += Vector3.UP
	if Input.is_physical_key_pressed(KEY_CTRL) or Input.is_physical_key_pressed(KEY_C): move -= Vector3.UP

	var mult: float = 2.4 if Input.is_physical_key_pressed(KEY_SHIFT) else 1.0
	if move.length_squared() > 0.001:
		global_position += move.normalized() * fly_speed * mult * delta

	var biome: int = PelagusIslandBuilder.get_biome_at_position(global_position)
	var ape_count: int = get_tree().get_nodes_in_group("primates").size() if is_inside_tree() else 0
	var sp_name: String = SpeciesRegistry.CANON_IDS[_spawn_species_idx]
	var weather_txt: String = WeatherController.STATE_NAMES[int(weather_ref.current_state)] if weather_ref != null else "CLEAR"
	var dev_keys := " | [F6] Weather/Time | [F7] 3D Rings | [F9] Hurtboxes | [F8/Shift+F8] Spawn (%s)" % sp_name if DEV_FULL_INSPECTOR else ""
	_overlay_label.text = (
		"[F4 FREE-FLY INSPECTOR] Pos: (%.0f, %.1f, %.0f) | Sector %d | Speed: %.0f m/s [Wheel] | Active Apes: %d\n"
		% [global_position.x, global_position.y, global_position.z, biome, fly_speed * mult, ape_count]
		+ "[WASD+Space/Ctrl] Fly | [F2] Fog: %s | Weather: %s%s"
		% ["OFF" if fog_suppressed else "ON", weather_txt, dev_keys]
	)


func _cycle_weather_and_time() -> void:
	if weather_ref != null:
		var next_w := weather_ref.cycle_debug_weather()
		if next_w == "CLEAR" and has_node("/root/GameState"):
			GameState.advance_clock(180.0)


func _test_spawn_ape_ahead() -> PrimateAgent:
	if island_ref == null or not island_ref.has_method("_spawn_primate"):
		return null
	var fwd := -fly_cam.global_transform.basis.z
	var target := global_position + fwd * 12.0
	target.y = PelagusIslandBuilder.sample_height(target.x, target.z) + 0.25
	var sp_id: String = SpeciesRegistry.CANON_IDS[_spawn_species_idx]
	return island_ref._spawn_primate(sp_id, false, target, false)


func _rebuild_3d_debug_gizmos() -> void:
	_gizmo_im.clear_surfaces()
	if player_ref == null or not is_inside_tree():
		return
	_gizmo_im.surface_begin(Mesh.PRIMITIVE_LINES)
	if show_hurtbox_wireframes:
		_draw_hurtbox_wireframes()
	if not show_3d_rings_and_cones:
		_gizmo_im.surface_end()
		return
	var p_pos := player_ref.global_position
	_draw_ground_ring(p_pos, 45.0, Color(0.25, 0.95, 0.45), 48)  # Min spawn ring (Q1.1)
	_draw_ground_ring(p_pos, 110.0, Color(0.95, 0.85, 0.22), 64) # Max spawn ring (Q1.1)
	_draw_ground_ring(p_pos, 160.0, Color(0.95, 0.28, 0.22), 64) # Despawn recycle ring (Q1.1)

	if island_ref != null and "camp" in island_ref and island_ref.camp != null:
		_draw_ground_ring(island_ref.camp.global_position, 50.0, Color(0.25, 0.82, 0.98), 48) # Camp 50m exclusion (Q1.3)

	# Draw live 130-degree forward Vision Cones for every living primate!
	for n: Node in get_tree().get_nodes_in_group("primates"):
		if n is PrimateAgent:
			var ape: PrimateAgent = n
			if ape.state == PrimateAgent.AIState.DEAD:
				continue
			var eye := ape.global_position + Vector3(0.0, 1.1, 0.0)
			var yaw: float = ape.visual_anchor.global_rotation.y if ape.visual_anchor != null else ape.global_rotation.y
			var fwd := Vector3(-sin(yaw), 0.0, -cos(yaw)).normalized()
			var half_rad := deg_to_rad(65.0) # 130 deg total cone
			var left_d := fwd.rotated(Vector3.UP, half_rad) * 20.0
			var right_d := fwd.rotated(Vector3.UP, -half_rad) * 20.0
			var cone_col := Color(1.0, 0.22, 0.18) if ape.state == PrimateAgent.AIState.COMBAT_TACTICAL else (Color(0.98, 0.78, 0.18) if ape.state == PrimateAgent.AIState.TERRITORIAL_WARNING else Color(0.32, 0.95, 0.52))
			_add_line(eye, eye + left_d, cone_col)
			_add_line(eye, eye + right_d, cone_col)
			_add_line(eye + left_d, eye + fwd * 20.0, cone_col)
			_add_line(eye + fwd * 20.0, eye + right_d, cone_col)
	_gizmo_im.surface_end()


func _draw_ground_ring(center: Vector3, radius: float, col: Color, segments: int) -> void:
	for i: int in range(segments):
		var a0 := (float(i) / float(segments)) * TAU
		var a1 := (float(i + 1) / float(segments)) * TAU
		var x0 := center.x + cos(a0) * radius
		var z0 := center.z + sin(a0) * radius
		var x1 := center.x + cos(a1) * radius
		var z1 := center.z + sin(a1) * radius
		var p0 := Vector3(x0, PelagusIslandBuilder.sample_height(x0, z0) + 1.1, z0)
		var p1 := Vector3(x1, PelagusIslandBuilder.sample_height(x1, z1) + 1.1, z1)
		_add_line(p0, p1, col)


func _add_line(a: Vector3, b: Vector3, col: Color) -> void:
	_gizmo_im.surface_set_color(col)
	_gizmo_im.surface_add_vertex(a)
	_gizmo_im.surface_set_color(col)
	_gizmo_im.surface_add_vertex(b)


func _draw_hurtbox_wireframes() -> void:
	for n: Node in get_tree().get_nodes_in_group("primate_hurtboxes"):
		if not (n is PrimateHurtbox) or not is_instance_valid(n):
			continue
		var hb := n as PrimateHurtbox
		var col := Color(0.25, 0.95, 0.45)
		if hb.hit_zone == "head":
			col = Color(1.0, 0.22, 0.22)
		elif "arm" in hb.hit_zone or "leg" in hb.hit_zone:
			col = Color(0.98, 0.72, 0.18)
		elif hb.hit_zone == "rear":
			col = Color(0.22, 0.88, 0.98)
		var pos := hb.global_position
		var r := 0.26
		for ax: Vector3 in [Vector3(r, 0, 0), Vector3(0, r, 0), Vector3(0, 0, r)]:
			_add_line(pos - ax, pos + ax, col)
		_add_line(pos + Vector3(-r, 0, 0), pos + Vector3(0, r, 0), col)
		_add_line(pos + Vector3(0, r, 0), pos + Vector3(r, 0, 0), col)
		_add_line(pos + Vector3(r, 0, 0), pos + Vector3(0, -r, 0), col)
		_add_line(pos + Vector3(0, -r, 0), pos + Vector3(-r, 0, 0), col)
