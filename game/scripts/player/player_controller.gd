class_name PlayerController
extends CharacterBody3D

## Far Cry 3/4 Agile Tactical First-Person Controller for CANOPY (Dev-Session 2 Overhaul).
## Implements:
## - 3-Stage Water Physics (`B1`, `Q5.3`, `Q3.4a`): Ankle splash (0.1-0.5m), camera-sinking waist wade
##   (0.5-1.3m, washes blood scent/burns/hornets), and buoyant surface swimming (>1.3m, holsters Primary!).
## - 4 Modern Jungle FPS Verbs (`Q5.1`):
##   • `Shift + C` Sprint-to-Crouch Slide into fern cover
##   • `Space` Ledge Mantle / Vault over rocks, ruins, fallen logs & shattered fences
##   • `[F / LMB]` Silent Rear Machete Takedown on unalerted small/medium apes
##   • `[V]` Free Silent Distraction Rock Toss to turn scout facing angles
## - Machete Real Brush Cutting (`Q5.2`), Corpse Drag & Hide (`[E]` — `Q4.2`), and Hybrid `<10%` Stamina
##   Chimp Weapon-Retention Struggle (`Q3.7b`).

const WALK_SPEED: float = 4.6
const SPRINT_SPEED: float = 7.4
const CROUCH_SPEED: float = 2.55
const SLIDE_INITIAL_SPEED: float = 9.2
const JUMP_VELOCITY: float = 4.7
const GRAVITY: float = 14.5
const SAFE_FALL_SPEED: float = 11.5
const MOUSE_SENSITIVITY: float = 0.0022
const TENT_REST_RADIUS_M: float = 5.5

const MAX_STAMINA: float = 100.0
const SPRINT_STAMINA_DRAIN: float = 21.0
const SWIM_STAMINA_DRAIN: float = 5.5
const STAMINA_REGEN_RATE: float = 17.5
const STAMINA_REGEN_DELAY_SEC: float = 1.25

const DEFAULT_FOV: float = 76.0
const ADS_FOV: float = 48.0
const SLIDE_FOV: float = 82.0
const BINOCULAR_FOV: float = 24.0

var stamina: float = MAX_STAMINA
var _stamina_regen_cooldown: float = 0.0
var is_crouching: bool = false
var is_sliding: bool = false
var is_vaulting: bool = false
var is_swimming: bool = false
var is_ads: bool = false
var is_using_binoculars: bool = false
var thermal_active: bool = false
var flashlight_on: bool = false
var flashlight_battery: float = 100.0
var in_deep_water: bool = false
var in_marsh_water: bool = false
var water_depth: float = 0.0
var water_stage: int = 0 ## 0 = dry, 1 = ankle splash, 2 = waist wade, 3 = buoyant swim
var ui_blocks_input: bool = false
var mouse_sensitivity_scale: float = 1.0
var time_since_last_shot_sec: float = 0.0

# Far Cry Slide / Vault / Corpse Drag / Weapon Wrestle runtime states
var _slide_timer: float = 0.0
var _recent_sprint_timer: float = 0.0
var _slide_dir: Vector3 = Vector3.ZERO
var _vault_timer: float = 0.0
var _vault_target: Vector3 = Vector3.ZERO
var _water_sfx_timer: float = 0.0
var _rock_cooldown: float = 0.0
var dragged_corpse: Node3D = null
var weapon_wrestle_remaining_sec: float = 0.0
var _wrestler_ape: Node3D = null
var _e_held_sec: float = 0.0
var _e_hold_handled: bool = false
var _heartbeat_timer: float = 0.0
var _bino_hold_sec: float = 0.0
var _bino_last_target_id: int = -1
var _bino_recorded_behavior: String = ""
var current_bamboo_drag: float = 0.0
var is_in_cover_bonus: bool = false

var _fire_cooldown: float = 0.0
var _reloading: bool = false
var _reloading_weapon_id: String = ""
var _reload_timer: float = 0.0
var _reload_total_sec: float = 1.0
var _was_on_floor: bool = true
var _peak_fall_speed: float = 0.0
var _sway_time: float = 0.0
var _death_processed: bool = false
var respawn_grace_sec: float = 0.0
var _kia_blackout_sec: float = 0.0
var _weapons: Dictionary = {}

@onready var body_col: CollisionShape3D = $CollisionShape3D
@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var flashlight_node: SpotLight3D = $Head/Camera3D/Flashlight
@onready var interact_ray: RayCast3D = $Head/Camera3D/InteractRay
@onready var trauma: HealthTrauma = $HealthTrauma
@onready var loadout: InventoryLoadout = $InventoryLoadout
@onready var downed_drag: DownedDragSystem = $DownedDragSystem

var thermal_optics_ref: ThermalOpticsController = null
var viewmodel: WeaponViewmodel = null
var camp_spawn_pos: Vector3 = Vector3.ZERO
var current_interact_prompt: String = ""
var current_binocular_tag: String = ""


func _ready() -> void:
	add_to_group("player")
	collision_layer = 1
	collision_mask = 1 # Walks smoothly over Layer 2 dead primate corpses & shattered stumps!
	_weapons = WeaponRegistry.build_all()
	camp_spawn_pos = global_position
	if body_col != null and body_col.shape is CapsuleShape3D:
		body_col.shape = (body_col.shape as CapsuleShape3D).duplicate()
	if interact_ray != null:
		interact_ray.collision_mask = 3
	if flashlight_node != null:
		flashlight_node.visible = false
	if camera != null:
		viewmodel = WeaponViewmodel.new()
		camera.add_child(viewmodel)
	if loadout != null:
		loadout.sync_coop_slot_rules()
	if not DisplayServer.get_name().to_lower().contains("headless"):
		call_deferred("_grab_initial_focus")


func _grab_initial_focus() -> void:
	DisplayServer.window_move_to_foreground()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _input(event: InputEvent) -> void:
	if not GameState.active_ending_id.is_empty() or trauma.is_dead or _death_processed or _kia_blackout_sec > 0.0 or ui_blocks_input:
		return
	if is_inside_tree() and get_tree().paused:
		return
	if downed_drag != null and downed_drag.is_downed:
		return

	if event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		if not DisplayServer.get_name().to_lower().contains("headless"):
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			get_viewport().set_input_as_handled()
			return

	if event is InputEventMouseMotion:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or DisplayServer.get_name().to_lower().contains("headless"):
			var sens := MOUSE_SENSITIVITY * mouse_sensitivity_scale
			var y_sign := -1.0 if ProfileManager.invert_y else 1.0
			rotate_y(-event.relative.x * sens)
			head.rotate_x(-event.relative.y * sens * y_sign)
			head.rotation.x = clampf(head.rotation.x, deg_to_rad(-82.0), deg_to_rad(82.0))


func _unhandled_input(event: InputEvent) -> void:
	if not GameState.active_ending_id.is_empty():
		return

	# Solo 15s Chimp Drag Knife Struggle
	if downed_drag != null and downed_drag.is_downed:
		if event.is_action_pressed("interact") or event.is_action_pressed("fire"):
			var has_knife := loadout.has_blade()
			var res := downed_drag.attempt_solo_knife_struggle(has_knife)
			if res == "escaped":
				trauma.is_dead = false
				_death_processed = false
				trauma.hp = 25.0
				EventBus.radio_voice_line.emit("TRAUMA", "Broke free from chimp drag with Machete! (25 HP)", 3.5)
			elif res == "blocked" and not has_knife:
				EventBus.radio_voice_line.emit("TRAUMA", "NO BLADE! You dropped your Machete—cannot knife-struggle free!", 3.0)
		return

	if trauma.is_dead or _death_processed:
		return

	# Hybrid Chimp CQC Weapon-Retention Struggle (`Q3.7b`): press [F / E] in 1.2s to keep your Primary Rifle!
	if weapon_wrestle_remaining_sec > 0.0:
		if (event is InputEventKey and event.pressed and event.physical_keycode in [KEY_F, KEY_E, KEY_V]) or event.is_action_pressed("interact"):
			resolve_weapon_retention_struggle(true)
			get_viewport().set_input_as_handled()
			return

	if event.is_action_pressed("pause_menu"):
		if get_tree().current_scene != null and get_tree().current_scene.get_node_or_null("HUDController") != null:
			return
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED
		return

	if ui_blocks_input or _kia_blackout_sec > 0.0:
		return

	# Dedicated [F] = Silent Rear Machete Takedown / CQC Struggle ONLY (never flips Flashlight! — Q21-A / O7)
	# Dedicated [L] = Flashlight (`project.godot` updated); [Z] = Cycle Throwable; [J] = Field Dossier
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_V:
			throw_distraction_rock()
			return
		if event.physical_keycode == KEY_F and try_silent_rear_takedown():
			return
		if event.physical_keycode == KEY_Z:
			var next_t := loadout.cycle_selected_throwable(1)
			if not next_t.is_empty():
				EventBus.radio_voice_line.emit("SYSTEM", "Selected Throwable/Trap [G]: %s" % next_t.replace("_", " ").capitalize(), 2.0)
			return
		if event.physical_keycode == KEY_J:
			EventBus.dossier_requested.emit()
			return

	if event is InputEventMouseButton and event.pressed:
		var insp := get_tree().get_first_node_in_group("spectator_inspector")
		if insp == null or not bool(insp.get("is_active")):
			if event.button_index == MOUSE_BUTTON_WHEEL_UP:
				loadout.cycle_selected_throwable(-1)
				return
			elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				loadout.cycle_selected_throwable(1)
				return

	if event.is_action_pressed("flashlight"):
		toggle_flashlight()
	elif event.is_action_pressed("cycle_throwable"):
		loadout.cycle_selected_throwable(1)
	elif event.is_action_pressed("dossier"):
		EventBus.dossier_requested.emit()
	elif event.is_action_pressed("binoculars"):
		if loadout.has_binoculars_available():
			is_using_binoculars = not is_using_binoculars
			if is_using_binoculars:
				is_ads = false
		else:
			EventBus.radio_voice_line.emit("SYSTEM", "No Binoculars in squad backpack! (Co-op 1-to-1 gear rule)", 2.5)
	elif event.is_action_pressed("thermal_toggle"):
		if GameState.tier4_arsenal_unlocked:
			thermal_active = not thermal_active
			if thermal_optics_ref != null:
				thermal_optics_ref.set_thermal_enabled(thermal_active, get_tree())
	elif event.is_action_pressed("equip_primary"):
		if is_swimming:
			EventBus.radio_voice_line.emit("SYSTEM", "Cannot shoulder Primary Rifle while swimming in deep water!", 2.5)
			return
		if loadout.carrying_cryo_case:
			set_down_cryo_case_in_world()
		cancel_reload()
		loadout.equip_slot("primary")
	elif event.is_action_pressed("equip_sidearm"):
		cancel_reload()
		loadout.equip_slot("sidearm")
	elif event.is_action_pressed("equip_cryo_case"):
		cancel_reload()
		loadout.equip_slot("cryo_case")
	elif event.is_action_pressed("heal_gauze"):
		try_use_medical_item("gauze")
	elif event.is_action_pressed("heal_splint"):
		try_use_medical_item("splint")
	elif event.is_action_pressed("heal_stim"):
		try_use_medical_item("stim_pack")
	elif event.is_action_pressed("reload"):
		start_reload()
	elif event.is_action_pressed("drop_item"):
		if dragged_corpse != null:
			release_dragged_corpse()
		elif loadout.carrying_cryo_case:
			set_down_cryo_case_in_world()
		else:
			drop_equipped_weapon_to_world()
	elif event.is_action_pressed("interact"):
		if dragged_corpse != null:
			release_dragged_corpse()
		else:
			_e_held_sec = 0.0
			_e_hold_handled = false
			try_interact(false) # Immediate tap prioritizes items/camp props (Hold [E] 0.35s drags corpse! — O7)
	elif event.is_action_released("interact"):
		_e_held_sec = 0.0
		_e_hold_handled = false
	elif event.is_action_pressed("throw_item"):
		try_throw_backpack_item()
	elif event.is_action_pressed("use_extractor"):
		try_use_sample_extractor()
	elif event.is_action_pressed("toggle_rest"):
		try_toggle_tent_rest()


func _physics_process(delta: float) -> void:
	if not GameState.active_ending_id.is_empty():
		return

	if downed_drag != null and downed_drag.is_downed:
		var drag_state := downed_drag.step_drag(delta, self)
		if drag_state == "escaped":
			trauma.is_dead = false
			_death_processed = false
			trauma.hp = 25.0
		elif drag_state == "expired_fatal":
			_on_player_died(false)
		return

	if trauma.is_dead:
		if not _death_processed:
			_handle_entering_zero_hp()
		return

	time_since_last_shot_sec += delta
	_rock_cooldown = maxf(0.0, _rock_cooldown - delta)
	_kia_blackout_sec = maxf(0.0, _kia_blackout_sec - delta)
	if respawn_grace_sec > 0.0:
		respawn_grace_sec = maxf(0.0, respawn_grace_sec - delta)
		if global_position.distance_to(camp_spawn_pos) > 18.0:
			respawn_grace_sec = 0.0

	# Step Hybrid Chimp CQC Weapon-Wrestle window (`Q3.7b`)
	if weapon_wrestle_remaining_sec > 0.0:
		weapon_wrestle_remaining_sec -= delta
		if weapon_wrestle_remaining_sec <= 0.0:
			resolve_weapon_retention_struggle(false)

	# Sumatran Hornet Swarm (`Q3.4a`) drains stamina until washed in water!
	if trauma.hornet_swarm_remaining > 0.0:
		stamina = maxf(0.0, stamina - 14.0 * delta)

	# Hold [E] >= 0.35s drags nearby dead primate corpse without interfering with quick tap looting (`O7`)!
	if (not ui_blocks_input) and _kia_blackout_sec <= 0.0 and not trauma.is_dead and not _death_processed and dragged_corpse == null and Input.is_action_pressed("interact") and not _e_hold_handled:
		_e_held_sec += delta
		if _e_held_sec >= 0.35:
			_e_hold_handled = true
			if interact_ray != null and interact_ray.is_colliding():
				var obj_e := interact_ray.get_collider()
				if obj_e is PrimateAgent and (obj_e as PrimateAgent).state == PrimateAgent.AIState.DEAD and (obj_e as PrimateAgent).can_player_drag_corpse():
					begin_dragging_corpse(obj_e as PrimateAgent)

	# Low-HP adrenaline heartbeat audio below 30 HP (`P2`)
	if trauma.hp > 0.0 and trauma.hp <= 30.0:
		_heartbeat_timer -= delta
		if _heartbeat_timer <= 0.0:
			_heartbeat_timer = lerpf(0.75, 1.25, trauma.hp / 30.0)
			if is_inside_tree() and has_node("/root/AudioDirector"):
				get_node("/root/AudioDirector").play_cue("player_heartbeat", global_position, 0.22)

	_handle_movement(delta)
	_step_dragged_corpse(delta)
	_handle_combat_and_optics(delta)
	trauma.step_trauma(delta, global_position, GameState.is_resting and GameState.camp_perimeter_calm)
	if loadout.step_cryo_case(delta):
		EventBus.radio_voice_line.emit("SYSTEM", "WARNING: Cracked Cryo-Case vials spoiled!", 4.0)

	if trauma.is_dead and not _death_processed:
		_handle_entering_zero_hp()


func _handle_entering_zero_hp() -> void:
	cancel_reload()
	weapon_wrestle_remaining_sec = 0.0
	_wrestler_ape = null
	_e_held_sec = 0.0
	_e_hold_handled = false
	_fire_cooldown = 0.5
	if dragged_corpse != null:
		release_dragged_corpse()
	var nearby_dragger := _find_nearby_pan_dragger(14.0)
	if downed_drag != null and nearby_dragger != null and not (GameState.attacked_sanitation_squad and not GameState.satellite_uplink_sent):
		nearby_dragger.begin_dragging_player(self)
		downed_drag.begin_downed_drag(nearby_dragger, SessionAuthority.is_coop_session(), nearby_dragger.nest_position)
	else:
		_on_player_died(false)


func _update_water_submersion_state(delta: float) -> float:
	var wy: float = -999.0
	if is_inside_tree() and get_tree().current_scene is PelagusIslandBuilder:
		wy = PelagusIslandBuilder.get_water_surface_y_at(global_position.x, global_position.z)
		water_depth = PelagusIslandBuilder.get_water_depth_at(global_position.x, global_position.z)
	elif is_inside_tree() and get_tree().current_scene != null and get_tree().current_scene.has_method("get_scene_water_depth_at"):
		wy = float(get_tree().current_scene.call("get_scene_water_surface_y_at", global_position.x, global_position.z))
		water_depth = float(get_tree().current_scene.call("get_scene_water_depth_at", global_position.x, global_position.z))
	elif in_deep_water:
		wy = 0.0
		water_depth = 1.65
	elif in_marsh_water:
		wy = global_position.y + 0.85
		water_depth = 0.85
	else:
		water_depth = 0.0

	var prev_swimming := is_swimming
	if water_depth > 1.30:
		water_stage = 3
		is_swimming = true
		in_marsh_water = false
		is_sliding = false
		trauma.wash_in_water()
		# Locked Q5.3: Swimming holsters Primary Rifle (Sidearm/Machete or unarmed only!)
		if loadout.active_slot == "primary":
			cancel_reload()
			loadout.equip_slot("sidearm")
			if not prev_swimming:
				EventBus.radio_voice_line.emit("SYSTEM", "Deep water — Primary Rifle slung! Sidearm/Machete only while swimming.", 3.0)
	elif water_depth >= 0.50:
		water_stage = 2
		is_swimming = false
		in_marsh_water = true
		is_sliding = false
		trauma.wash_in_water()
	elif water_depth >= 0.10:
		water_stage = 1
		is_swimming = false
		in_marsh_water = false
	else:
		water_stage = 0
		is_swimming = false
		in_marsh_water = false

	if water_stage >= 1 and Vector2(velocity.x, velocity.z).length() > 0.6:
		_water_sfx_timer -= delta
		if _water_sfx_timer <= 0.0:
			_water_sfx_timer = 0.46 if is_swimming else 0.58
			var cue := "water_swim" if is_swimming else "water_splash"
			var loud := 0.38 if is_swimming else 0.20
			AudioDirector.play_cue(cue, global_position, loud)
	return wy


func _handle_movement(delta: float) -> void:
	var water_surface_y := _update_water_submersion_state(delta)

	# 1) Active Ledge Vault / Mantle (`Q5.1B`)
	if is_vaulting:
		_vault_timer -= delta
		global_position = global_position.lerp(_vault_target, clampf(delta * 11.5, 0.0, 1.0))
		velocity = Vector3.ZERO
		if _vault_timer <= 0.0 or global_position.distance_to(_vault_target) < 0.18:
			is_vaulting = false
		return

	var input_dir := Vector2.ZERO if ui_blocks_input else Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var move_dir := (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()

	# 2) Buoyant Surface Swimming (`water_stage == 3` > 1.30m — Fixes "walking on water like Jesus"!)
	if is_swimming and water_surface_y > -900.0:
		_peak_fall_speed = 0.0
		is_crouching = false
		is_ads = false
		var swim_spd := WALK_SPEED * 0.72
		if move_dir != Vector3.ZERO:
			velocity.x = move_dir.x * swim_spd
			velocity.z = move_dir.z * swim_spd
			stamina = maxf(0.0, stamina - SWIM_STAMINA_DRAIN * delta)
		else:
			velocity.x = move_toward(velocity.x, 0.0, 8.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 8.0 * delta)

		# Buoyantly float body so eye level sits naturally ~0.35m above water surface!
		var target_body_y := water_surface_y - 1.30 + sin(_sway_time * 1.4) * 0.05
		if Input.is_action_pressed("jump"):
			target_body_y += 0.22
		velocity.y = (target_body_y - global_position.y) * 6.5
		head.position.y = lerpf(head.position.y, 1.65, clampf(10.0 * delta, 0.0, 1.0))
		move_and_slide()
		return

	var crouch_pressed := Input.is_action_pressed("crouch") and not ui_blocks_input
	var horiz_vel_len := Vector2(velocity.x, velocity.z).length()
	var can_sprint := water_stage <= 1 and dragged_corpse == null
	var wants_sprint := (not ui_blocks_input) and can_sprint and Input.is_action_pressed("sprint") and move_dir.length_squared() > 0.01 and not is_crouching and not is_ads and stamina > 1.0
	if wants_sprint or (horiz_vel_len > WALK_SPEED + 0.5 and can_sprint and not is_sliding):
		_recent_sprint_timer = 0.25
	else:
		_recent_sprint_timer = maxf(0.0, _recent_sprint_timer - delta)

	# 3) Sprint-to-Crouch Slide (`Shift + C` — Locked Q5.1A, RV-32 sprint-momentum buffer!)
	if Input.is_action_just_pressed("crouch") and not is_sliding and is_on_floor() and water_stage == 0 and stamina >= 10.0 and (horiz_vel_len > WALK_SPEED + 0.7 or _recent_sprint_timer > 0.0):
		_recent_sprint_timer = 0.0
		begin_tactical_slide(move_dir if move_dir != Vector3.ZERO else (-global_transform.basis.z).normalized())

	if is_sliding:
		var slide_drag := 0.65 if current_bamboo_drag > 0.2 else 1.0
		_slide_timer -= delta * (1.45 if current_bamboo_drag > 0.2 else 1.0)
		is_crouching = true
		var slide_t := clampf(_slide_timer / 0.65, 0.0, 1.0)
		var cur_slide_spd := lerpf(CROUCH_SPEED, SLIDE_INITIAL_SPEED * slide_drag, slide_t)
		velocity.x = _slide_dir.x * cur_slide_spd
		velocity.z = _slide_dir.z * cur_slide_spd
		if _slide_timer <= 0.0 or not crouch_pressed:
			is_sliding = false
	else:
		if not crouch_pressed and is_crouching and _is_ceiling_blocking_stand():
			is_crouching = true
		else:
			is_crouching = crouch_pressed

	is_ads = Input.is_action_pressed("ads") and not is_using_binoculars and not ui_blocks_input and not is_sliding

	if not is_on_floor():
		velocity.y -= GRAVITY * delta
		_peak_fall_speed = maxf(_peak_fall_speed, -velocity.y)
	else:
		if not _was_on_floor and _peak_fall_speed > SAFE_FALL_SPEED:
			var fall_damage := (_peak_fall_speed - SAFE_FALL_SPEED) * 6.5
			trauma.apply_damage(fall_damage, "fall")
		_peak_fall_speed = 0.0
		if Input.is_action_just_pressed("jump") and not ui_blocks_input and water_stage <= 1:
			# Try Ledge Mantle / Vault first (`Q5.1B`), otherwise standard jump!
			if not try_ledge_vault():
				if not is_crouching and stamina >= 12.0:
					velocity.y = JUMP_VELOCITY
					stamina = maxf(0.0, stamina - 12.0)
					_stamina_regen_cooldown = STAMINA_REGEN_DELAY_SEC
	_was_on_floor = is_on_floor()

	if not is_sliding:
		var speed := WALK_SPEED
		if is_crouching:
			speed = CROUCH_SPEED
		elif wants_sprint:
			speed = SPRINT_SPEED * trauma.get_sprint_speed_multiplier()
			stamina = maxf(0.0, stamina - SPRINT_STAMINA_DRAIN * delta)
			_stamina_regen_cooldown = STAMINA_REGEN_DELAY_SEC
		else:
			if _stamina_regen_cooldown > 0.0:
				_stamina_regen_cooldown -= delta
			else:
				stamina = minf(MAX_STAMINA, stamina + STAMINA_REGEN_RATE * delta)

		if is_ads:
			speed *= 0.68
		if dragged_corpse != null:
			speed *= 0.65
		if water_stage == 2:
			speed *= 0.58
		elif water_stage == 1:
			speed *= 0.85

		# Bamboo brush drag (`Q10` User Rule): pushing through heavy bamboo thickets slows movement (-18%)!
		current_bamboo_drag = 0.0
		if is_inside_tree() and get_tree().current_scene != null and "foliage_streamer" in get_tree().current_scene:
			var fs_drag: Variant = get_tree().current_scene.foliage_streamer
			if fs_drag != null and fs_drag.has_method("get_bamboo_drag_at"):
				current_bamboo_drag = float(fs_drag.get_bamboo_drag_at(global_position))
				if current_bamboo_drag > 0.2:
					speed *= 0.82

		# Tilted Rope Bridge speed caution (`Q3.5a`)
		if is_inside_tree() and get_tree().current_scene is PelagusIslandBuilder:
			var rb := (get_tree().current_scene as PelagusIslandBuilder).rope_bridge
			if rb != null and rb.is_rope_snapped and global_position.distance_to(rb.global_position) < 31.0 and not is_crouching:
				speed *= 0.62

		if move_dir != Vector3.ZERO:
			velocity.x = move_dir.x * speed
			velocity.z = move_dir.z * speed
			if GameState.is_resting:
				GameState.stop_rest()
		else:
			velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)

	# Proportional camera height & physical collision capsule: Slide (0.88m) | Crouch (1.12m) | Stand (1.75m)
	var target_y := 0.72 if is_sliding else (1.05 if is_crouching else 1.65)
	if water_stage == 2:
		target_y = clampf(1.65 - (water_depth - 0.35) * 0.65, 0.78, 1.50)
	head.position.y = lerpf(head.position.y, target_y, clampf(14.0 * delta, 0.0, 1.0))
	if body_col != null and body_col.shape is CapsuleShape3D:
		var cap := body_col.shape as CapsuleShape3D
		var target_h := 0.88 if is_sliding else (1.12 if is_crouching else 1.75)
		cap.height = target_h
		body_col.position.y = target_h * 0.5

	if not ui_blocks_input:
		var key_yaw := (1.0 if Input.is_physical_key_pressed(KEY_LEFT) else 0.0) - (1.0 if Input.is_physical_key_pressed(KEY_RIGHT) else 0.0)
		var key_pitch := (1.0 if Input.is_physical_key_pressed(KEY_UP) else 0.0) - (1.0 if Input.is_physical_key_pressed(KEY_DOWN) else 0.0)
		if absf(key_yaw) > 0.01 or absf(key_pitch) > 0.01:
			rotate_y(key_yaw * 1.9 * delta * mouse_sensitivity_scale)
			head.rotate_x(key_pitch * 1.5 * delta * mouse_sensitivity_scale)
			head.rotation.x = clampf(head.rotation.x, deg_to_rad(-82.0), deg_to_rad(82.0))

	move_and_slide()
	if is_inside_tree() and get_tree().current_scene is PelagusIslandBuilder:
		var floor_y := PelagusIslandBuilder.sample_height(global_position.x, global_position.z)
		if global_position.y < floor_y:
			global_position.y = floor_y
			if velocity.y < 0.0:
				velocity.y = 0.0


## Initiates a Far Cry 3/4 Sprint-to-Crouch Slide (`Q5.1A`).
func begin_tactical_slide(slide_direction: Vector3) -> void:
	var flat := Vector3(slide_direction.x, 0.0, slide_direction.z)
	if flat.length_squared() < 0.01:
		flat = Vector3(-global_transform.basis.z.x, 0.0, -global_transform.basis.z.z)
	_slide_dir = flat.normalized()
	is_sliding = true
	is_crouching = true
	_slide_timer = 0.65
	stamina = maxf(0.0, stamina - 10.0)
	_stamina_regen_cooldown = STAMINA_REGEN_DELAY_SEC
	AudioDirector.play_cue("machete_brush_cut", global_position, 0.14)


func _is_ceiling_blocking_stand() -> bool:
	if not is_inside_tree() or get_world_3d() == null or get_world_3d().direct_space_state == null:
		return false
	var q := PhysicsRayQueryParameters3D.create(
		global_position + Vector3(0.0, 0.75, 0.0),
		global_position + Vector3(0.0, 1.78, 0.0),
		1
	)
	q.exclude = [get_rid()]
	return not get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## Checks for a waist/chest-high rock, ruin wall, fallen log, or breached fence ahead & vaults smoothly (`Q5.1B`).
func try_ledge_vault() -> bool:
	if not is_inside_tree() or get_world_3d() == null:
		return false
	var space := get_world_3d().direct_space_state
	var fwd := Vector3(-global_transform.basis.z.x, 0.0, -global_transform.basis.z.z).normalized()
	var low_from := global_position + Vector3(0.0, 0.65, 0.0)
	var low_q := PhysicsRayQueryParameters3D.create(low_from, low_from + fwd * 1.65)
	low_q.exclude = [get_rid()]
	low_q.collision_mask = 3
	var low_hit := space.intersect_ray(low_q)
	if low_hit.is_empty():
		return false
	var hit_obj: Object = low_hit["collider"]
	if hit_obj is PrimateAgent or hit_obj is SanitationOperative:
		return false
	if hit_obj is Node and (hit_obj as Node).name == "PelagusTerrain":
		return false

	# Verify headroom above the obstacle (`y + 1.95m`) is open so we never vault into solid cave walls!
	var high_from := global_position + Vector3(0.0, 1.95, 0.0)
	var high_q := PhysicsRayQueryParameters3D.create(high_from, high_from + fwd * 1.95)
	high_q.exclude = [get_rid()]
	high_q.collision_mask = 1
	if not space.intersect_ray(high_q).is_empty():
		return false

	var land_xz := global_position + fwd * 1.95
	var land_y := global_position.y + 0.95
	if get_tree().current_scene is PelagusIslandBuilder:
		land_y = maxf(PelagusIslandBuilder.sample_height(land_xz.x, land_xz.z) + 0.12, low_hit["position"].y + 0.35)
	_vault_target = Vector3(land_xz.x, land_y, land_xz.z)
	_vault_timer = 0.34
	is_vaulting = true
	stamina = maxf(0.0, stamina - 8.0)
	return true


## Silent Rear Machete Takedown (`Q5.1C` / `RV-11`) on an unalerted small/medium primate or training dummy from behind!
func try_silent_rear_takedown() -> bool:
	if not loadout.has_blade() or not is_inside_tree():
		return false
	var target := _find_rear_takedown_target()
	if target == null:
		return false
	if target.has_method("trigger_silent_takedown"):
		if "turned_by_rock" in target and not bool(target.get("turned_by_rock")):
			target.trigger_silent_takedown()
			return false
		if viewmodel != null:
			viewmodel.trigger_fire_fx(1.5, true, true)
		AudioDirector.play_cue("machete_swing", global_position, 0.04)
		target.trigger_silent_takedown()
		EventBus.hit_feedback.emit("weakspot_pierce")
		return true
	if viewmodel != null:
		viewmodel.trigger_fire_fx(1.5, true, true)
	AudioDirector.play_cue("machete_swing", global_position, 0.04)
	if target.has_method("perform_silent_takedown_death"):
		target.perform_silent_takedown_death(global_position)
	EventBus.hit_feedback.emit("weakspot_pierce")
	return true


func _find_rear_takedown_target() -> Node3D:
	if not is_inside_tree() or camera == null:
		return null
	var cam_fwd := -camera.global_transform.basis.z
	for n: Node in get_tree().get_nodes_in_group("primates"):
		if n is PrimateAgent:
			var ape: PrimateAgent = n
			if ape.state != PrimateAgent.AIState.PATROL_NATURAL or ape.is_alpha or ape.is_passive_wounded:
				continue
			if ape.profile != null and ape.profile.taxonomic_group in ["Gorilla", "Orangutan"]:
				continue
			var to_ape := ape.global_position - global_position
			var dist := to_ape.length()
			if dist > 0.01 and dist <= 2.85 and cam_fwd.dot(to_ape.normalized()) >= 0.55:
				# Must be behind the ape's facing cone!
				var ape_yaw: float = ape.visual_anchor.global_rotation.y if ape.visual_anchor != null else ape.global_rotation.y
				var ape_fwd := Vector3(-sin(ape_yaw), 0.0, -cos(ape_yaw)).normalized()
				var flat_to_ape := Vector3(to_ape.x, 0.0, to_ape.z).normalized()
				if flat_to_ape.dot(ape_fwd) > 0.15:
					return ape
	for dn: Node in get_tree().get_nodes_in_group("training_dummies"):
		if dn is Node3D and dn.has_method("trigger_silent_takedown") and not bool(dn.get("disabled_down")):
			var dummy := dn as Node3D
			var to_dummy := dummy.global_position - global_position
			var dist := to_dummy.length()
			if dist > 0.01 and dist <= 3.0 and cam_fwd.dot(to_dummy.normalized()) >= 0.50:
				var dummy_fwd := -dummy.global_transform.basis.z
				dummy_fwd.y = 0.0
				var flat_to_dummy := Vector3(to_dummy.x, 0.0, to_dummy.z)
				if dummy_fwd.length_squared() > 0.001 and flat_to_dummy.length_squared() > 0.001:
					if flat_to_dummy.normalized().dot(dummy_fwd.normalized()) > 0.15:
						return dummy
	return null


## Throws a free silent distraction pebble (`[V]` — Locked Q5.1D) that clacks at impact & turns scouts!
func throw_distraction_rock() -> Vector3:
	if _rock_cooldown > 0.0 or camera == null or not is_inside_tree():
		return Vector3.ZERO
	_rock_cooldown = 0.85
	var origin := camera.global_position
	var fwd := -camera.global_transform.basis.z
	var landing := origin + fwd * 16.0
	if get_world_3d() != null:
		var q := PhysicsRayQueryParameters3D.create(origin, origin + (fwd + Vector3(0.0, -0.12, 0.0)).normalized() * 22.0)
		q.exclude = [get_rid()]
		q.collision_mask = 1
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			landing = hit["position"]
	elif get_tree().current_scene is PelagusIslandBuilder:
		landing.y = PelagusIslandBuilder.sample_height(landing.x, landing.z)

	AudioDirector.play_cue("rock_clack", landing, 0.12)
	# Spawn tiny visible pebble bounce for visual feedback
	if not DisplayServer.get_name().to_lower().contains("headless") and get_tree().current_scene != null:
		var peb := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 0.06
		sp.height = 0.12
		peb.mesh = sp
		get_tree().current_scene.add_child(peb)
		peb.global_position = landing + Vector3(0, 0.08, 0)
		var tw := peb.create_tween()
		tw.tween_interval(2.5)
		tw.tween_callback(peb.queue_free)

	# Lure nearby calm/warning primates (`<= 18m`) to turn & inspect `landing` without provoking hostility!
	for n: Node in get_tree().get_nodes_in_group("primates"):
		if n is PrimateAgent:
			var ape: PrimateAgent = n
			if ape.state in [PrimateAgent.AIState.PATROL_NATURAL, PrimateAgent.AIState.TERRITORIAL_WARNING] and ape.global_position.distance_to(landing) <= 18.0:
				ape.on_distraction_pebble_heard(landing)
	return landing


## Stealth Visibility Multiplier (`A4`, `Q7-A`, `Q10`): Crouching in fern/brush cuts visibility by 55%;
## Bamboo thickets add -25% partial concealment; Dawn/Dusk twilight & New Moon shift light exposure.
func get_stealth_visibility_multiplier() -> float:
	var mult := 1.0
	var in_brush := false
	var in_bamboo := current_bamboo_drag > 0.2
	if is_inside_tree() and get_tree().current_scene != null and "foliage_streamer" in get_tree().current_scene:
		var fs_v: Variant = get_tree().current_scene.foliage_streamer
		if fs_v != null:
			in_brush = fs_v.is_in_dense_brush_cover(global_position)
	if is_crouching or is_sliding:
		mult = 0.45 if in_brush else (0.52 if in_bamboo else 0.65)
	elif in_brush:
		mult = 0.78
	elif in_bamboo:
		mult = 0.75
	is_in_cover_bonus = ((is_crouching or is_sliding) and (in_brush or in_bamboo))
	if GameState.get_twilight_factor() >= 0.35:
		mult *= lerpf(1.0, 0.70, GameState.get_twilight_factor()) # Golden Dawn/Dusk -30% visibility (Q7-A!)
	if GameState.is_night() and GameState.get_moon_phase_id() == "NEW_BLACKOUT_MOON" and not flashlight_on:
		mult *= 0.65
	elif GameState.is_night() and GameState.get_moon_phase_id() == "FULL_SILVER_MOON" and not in_brush and not is_crouching:
		mult *= 1.25
	if flashlight_on:
		mult += 0.42
	return clampf(mult, 0.22, 1.65)


func is_in_effective_stealth_cover() -> bool:
	return (is_in_cover_bonus or current_bamboo_drag > 0.2) and not flashlight_on


func get_footstep_noise_radius() -> float:
	var weather_mult := 1.0
	if is_inside_tree() and get_tree().current_scene is PelagusIslandBuilder:
		var wc := (get_tree().current_scene as PelagusIslandBuilder).weather_controller
		if wc != null:
			weather_mult = wc.get_footstep_noise_multiplier()
	var spd := Vector2(velocity.x, velocity.z).length()
	if spd < 0.4:
		return 0.0
	if is_swimming:
		return 15.0 * weather_mult
	if is_crouching and not is_sliding:
		return 2.6 * weather_mult
	if spd > WALK_SPEED + 0.8:
		return 18.0 * weather_mult
	return 8.5 * weather_mult


## Hybrid Chimp CQC Stamina Weapon-Wrestle (`Q3.7b`): ONLY triggers when stamina `< 10%`!
func try_trigger_chimp_weapon_wrestle(chimp_node: Node3D) -> bool:
	if stamina >= 10.0 or weapon_wrestle_remaining_sec > 0.0 or loadout.primary_weapon_id.is_empty():
		return false
	weapon_wrestle_remaining_sec = 1.2
	_wrestler_ape = chimp_node
	EventBus.weapon_retention_struggle_started.emit(1.2)
	EventBus.radio_voice_line.emit("TRAUMA", "CHIMP GRABBING YOUR RIFLE (0 STAMINA)! TAP [F / E] NOW TO KEEP WEAPON!", 2.0)
	return true


func resolve_weapon_retention_struggle(player_won: bool) -> bool:
	weapon_wrestle_remaining_sec = 0.0
	if player_won:
		if _wrestler_ape != null and is_instance_valid(_wrestler_ape) and _wrestler_ape is PrimateAgent:
			(_wrestler_ape as PrimateAgent).apply_hit_stagger((_wrestler_ape.global_position - global_position).normalized() * 5.5, 0.8)
		_wrestler_ape = null
		EventBus.radio_voice_line.emit("TRAUMA", "Shoved chimp off — retained Primary Rifle!", 2.2)
		return true
	_wrestler_ape = null
	var disarmed := loadout.disarm_primary_weapon()
	var wid := str(disarmed["weapon_id"])
	if not wid.is_empty() and is_inside_tree():
		cancel_reload()
		var dropped := _spawn_world_item_ahead(wid, int(disarmed["ammo"]), 2.4)
		if dropped != null:
			EventBus.radio_voice_line.emit("TRAUMA", "PRIMARY RIFLE WRESTLED INTO THE MUD! Draw Sidearm before chimps steal it!", 3.5)
	return false


## Corpse Dragging & Hiding in Ferns or Water (`Q4.2`).
func begin_dragging_corpse(corpse: Node3D) -> bool:
	if corpse == null or not is_instance_valid(corpse):
		return false
	dragged_corpse = corpse
	if loadout.active_slot == "primary":
		loadout.equip_slot("sidearm")
	EventBus.radio_voice_line.emit("SYSTEM", "Dragging corpse — move into tall ferns or deep water and press [E / Q] to hide body.", 3.5)
	return true


func release_dragged_corpse() -> String:
	if dragged_corpse == null or not is_instance_valid(dragged_corpse):
		dragged_corpse = null
		return "none"
	var c := dragged_corpse
	dragged_corpse = null
	var status := "exposed"
	if c is PrimateAgent:
		var ape_c := c as PrimateAgent
		var c_depth := PelagusIslandBuilder.get_water_depth_at(ape_c.global_position.x, ape_c.global_position.z) if (is_inside_tree() and get_tree().current_scene is PelagusIslandBuilder) else 0.0
		var in_brush := false
		if is_inside_tree() and get_tree().current_scene is PelagusIslandBuilder:
			var fs := (get_tree().current_scene as PelagusIslandBuilder).foliage_streamer
			if fs != null:
				in_brush = fs.is_in_dense_brush_cover(ape_c.global_position)
		if c_depth >= 1.1:
			ape_c.corpse_concealment = 1.0
			status = "water_disposed"
			EventBus.radio_voice_line.emit("SYSTEM", "Corpse sunk in deep water — scent & forensic wound trace washed away.", 3.5)
		elif c_depth >= 0.35:
			ape_c.corpse_concealment = 0.90
			status = "marsh_hidden"
			EventBus.radio_voice_line.emit("SYSTEM", "Corpse hidden in murky marsh water (90% concealed).", 3.0)
		elif in_brush:
			ape_c.corpse_concealment = 0.85
			status = "brush_hidden"
			EventBus.radio_voice_line.emit("SYSTEM", "Corpse hidden in dense fern brush (85% concealed — wary patrols may still search!).", 3.5)
	return status


func _step_dragged_corpse(delta: float) -> void:
	if dragged_corpse == null or not is_instance_valid(dragged_corpse):
		dragged_corpse = null
		return
	var behind := global_transform.basis.z.normalized() * 1.35
	var target := global_position + behind
	if is_inside_tree() and get_tree().current_scene is PelagusIslandBuilder:
		target.y = PelagusIslandBuilder.sample_height(target.x, target.z) + 0.12
	dragged_corpse.global_position = dragged_corpse.global_position.lerp(target, clampf(delta * 12.0, 0.0, 1.0))


func _handle_combat_and_optics(delta: float) -> void:
	_fire_cooldown = maxf(0.0, _fire_cooldown - delta)

	if _reloading:
		if loadout.get_active_weapon_id() != _reloading_weapon_id:
			cancel_reload()
		else:
			_reload_timer -= delta
			if _reload_timer <= 0.0:
				_finish_reload()

	if flashlight_on:
		var drain_rate := 0.275 if GameState.nv_battery_upgraded else 0.55
		flashlight_battery = maxf(0.0, flashlight_battery - drain_rate * delta)
		if flashlight_battery <= 0.0:
			flashlight_on = false
			if flashlight_node != null:
				flashlight_node.visible = false

	if camera != null:
		# Snappy Far Cry 3/4 0.16s ADS FOV transition (`C3`) + live ProfileManager FOV setting!
		var base_fov := ProfileManager.fov if ProfileManager.fov > 60.0 else DEFAULT_FOV
		var target_fov := BINOCULAR_FOV if is_using_binoculars else (ADS_FOV if is_ads else (base_fov + 6.0 if is_sliding else base_fov))
		camera.fov = lerpf(camera.fov, target_fov, clampf(18.5 * delta, 0.0, 1.0))
		_sway_time += delta * 2.2
		var sway_amp := 0.004 * trauma.get_aim_sway_multiplier()
		var slide_tilt := deg_to_rad(4.5) if is_sliding else 0.0
		camera.rotation.z = lerpf(camera.rotation.z, sin(_sway_time) * sway_amp + slide_tilt, clampf(12.0 * delta, 0.0, 1.0))

	var mouse_ready := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or DisplayServer.get_name().to_lower().contains("headless")
	var combat_blocked := ui_blocks_input or trauma.is_dead or _death_processed or (downed_drag != null and downed_drag.is_downed) or _kia_blackout_sec > 0.0
	if (not combat_blocked) and mouse_ready and Input.is_action_pressed("fire") and not is_using_binoculars and not _reloading and _fire_cooldown <= 0.0:
		if Input.is_action_just_pressed("fire") and loadout.get_active_weapon_id() == "machete" and try_silent_rear_takedown():
			pass
		else:
			fire_active_weapon()

	if viewmodel != null:
		var held_id: String = "" if is_swimming and loadout.active_slot == "primary" else ("cryo_case" if (loadout.carrying_cryo_case and loadout.active_slot == "cryo_case") else loadout.get_active_weapon_id())
		viewmodel.set_equipped_item(held_id)
		var horiz_speed := Vector2(velocity.x, velocity.z).length()
		var reload_prog := 1.0 - (_reload_timer / maxf(0.1, _reload_total_sec)) if _reloading else 0.0
		viewmodel.step_viewmodel(delta, is_ads, _reloading, is_using_binoculars, horiz_speed > 0.4, horiz_speed > WALK_SPEED + 0.8 and not is_sliding, reload_prog)

	_update_interact_and_binocular_scan()


func toggle_flashlight() -> void:
	if flashlight_battery <= 0.0:
		flashlight_on = false
	else:
		flashlight_on = not flashlight_on
	if flashlight_node != null:
		flashlight_node.visible = flashlight_on


func try_use_medical_item(item_id: String) -> bool:
	if not loadout.has_backpack_item(item_id):
		EventBus.radio_voice_line.emit("SYSTEM", "No %s in backpack." % item_id.replace("_", " ").capitalize(), 2.5)
		return false
	if not trauma.apply_medical_item(item_id):
		EventBus.radio_voice_line.emit("SYSTEM", "%s not needed right now." % item_id.replace("_", " ").capitalize(), 2.0)
		return false
	loadout.consume_backpack_item(item_id)
	if item_id == "stim_pack":
		stamina = MAX_STAMINA
	EventBus.radio_voice_line.emit("TRAUMA", "Applied %s." % item_id.replace("_", " ").capitalize(), 2.5)
	return true


func try_toggle_tent_rest() -> bool:
	if GameState.is_resting:
		GameState.stop_rest()
		return false
	if global_position.distance_to(camp_spawn_pos) > TENT_REST_RADIUS_M:
		EventBus.radio_voice_line.emit("SYSTEM", "Return inside the Forward Camp Tent to rest.", 3.0)
		return false
	if not GameState.bedroll_installed:
		EventBus.radio_voice_line.emit("SYSTEM", "Cannot rest — your Bedroll is packed or left behind at your previous Clearing!", 3.5)
		return false
	if not GameState.try_start_rest():
		EventBus.radio_voice_line.emit("SYSTEM", "Cannot rest — Tent destroyed or perimeter is under raid!", 3.5)
		return false
	EventBus.radio_voice_line.emit("SYSTEM", "Resting inside Tent (6x time & healing)...", 3.0)
	return true


func fire_active_weapon() -> bool:
	var weapon_id := loadout.get_active_weapon_id()
	if weapon_id.is_empty():
		return false
	if is_swimming and loadout.active_slot == "primary":
		return false
	var profile: WeaponProfile = _weapons.get(weapon_id, null)
	if profile == null:
		return false

	if profile.category == "firearm":
		var mag := int(loadout.ammo_in_mag.get(weapon_id, 0))
		if mag <= 0:
			start_reload()
			return false
		loadout.ammo_in_mag[weapon_id] = mag - 1
		time_since_last_shot_sec = 0.0

	respawn_grace_sec = 0.0
	_fire_cooldown = profile.fire_cooldown_sec
	head.rotate_x(deg_to_rad(profile.recoil_kick * 0.32))

	# Locked Q5.2: Machete swings cut real bamboo stalks, hanging vines & thick fern bushes!
	if weapon_id == "machete" and is_inside_tree() and get_tree().current_scene != null and "foliage_streamer" in get_tree().current_scene:
		var fs: Variant = get_tree().current_scene.foliage_streamer
		if fs != null and camera != null and fs.has_method("cut_brush_in_cone"):
			fs.cut_brush_in_cone(global_position, -camera.global_transform.basis.z, 3.4)

	if weapon_id == "wp_launcher" or weapon_id == "flare_gun":
		if viewmodel != null:
			viewmodel.trigger_fire_fx(profile.recoil_kick, false, false, false)
		var proj := IncendiaryProjectile.new()
		proj.projectile_kind = "wp_canister" if weapon_id == "wp_launcher" else "signal_flare"
		var world_parent: Node = get_tree().current_scene if get_tree().current_scene != null else get_parent()
		world_parent.add_child(proj)
		var fwd := -camera.global_transform.basis.z
		proj.global_position = camera.global_position + fwd * 1.15
		var launch_spd: float = 26.0 if weapon_id == "wp_launcher" else 32.0
		proj.apply_central_impulse(fwd * launch_spd + Vector3.UP * (3.5 if weapon_id == "wp_launcher" else 5.2))
		AudioDirector.play_cue("wp_ignite" if weapon_id == "wp_launcher" else "flare_pop", global_position, profile.loudness)
		return true

	var cue_name := "machete_swing" if profile.category == "melee" else ("shotgun_blast" if profile.pellets > 1 else "rifle_shot")
	var effective_loudness: float = profile.loudness
	if profile.category == "firearm" and GameState.suppressor_upgraded:
		effective_loudness *= 0.55
	AudioDirector.play_cue(cue_name, global_position, effective_loudness)
	if effective_loudness >= 0.45 and is_inside_tree():
		# Emergent Belief Acoustic Stimulus (Q1-A: 1-2 shots = investigate approximate sound; 3+ rapid close shots = hunt; ZERO instant sky-shot GPS lock-on!)
		var skind := "gunshot" if profile.category == "firearm" else "melee"
		IslandBlackboard.emit_acoustic_stimulus(global_position, effective_loudness, skind, get_tree())
	if viewmodel != null:
		var cycles_bolt := weapon_id in ["bolt_rifle", "pump_shotgun", "marksman_rifle"]
		viewmodel.trigger_fire_fx(profile.recoil_kick, profile.category == "melee", effective_loudness < 0.38, cycles_bolt)

	var space_state := get_world_3d().direct_space_state
	var origin := camera.global_position
	var world_p: Node = get_tree().current_scene if get_tree().current_scene != null else get_parent()
	var ads_spread_mult: float = 0.18 if GameState.optics_upgraded else 0.30
	for _p: int in range(maxi(1, profile.pellets)):
		var spread_rad := deg_to_rad(profile.spread_deg * (ads_spread_mult if is_ads else 1.0))
		var dir := -camera.global_transform.basis.z
		dir = dir.rotated(camera.global_transform.basis.x, randf_range(-spread_rad, spread_rad))
		dir = dir.rotated(camera.global_transform.basis.y, randf_range(-spread_rad, spread_rad))
		var end_pt := origin + dir * profile.effective_range_m

		# Dual-Layer Hit Resolution (`P4`):
		# - Layer 1 (bodies): terrain, walls, solid tree trunks, fallback actors
		# - Layer 8 (`128`, areas): animated full-body `PrimateHurtbox` (Head/Torso/Back/Arms/Legs!)
		var q_world := PhysicsRayQueryParameters3D.create(origin, end_pt)
		q_world.exclude = [get_rid()]
		q_world.collision_mask = 1
		q_world.collide_with_areas = false
		q_world.collide_with_bodies = true
		var hit_world := space_state.intersect_ray(q_world)

		var q_hb := PhysicsRayQueryParameters3D.create(origin, end_pt)
		q_hb.collision_mask = 128
		q_hb.collide_with_areas = true
		q_hb.collide_with_bodies = false
		var hit_hb := space_state.intersect_ray(q_hb)

		var d_world := origin.distance_to(hit_world["position"]) if not hit_world.is_empty() else INF
		var d_hb := origin.distance_to(hit_hb["position"]) if not hit_hb.is_empty() else INF

		# Let hurtbox take priority over ape's own movement capsule, while solid walls/trees strictly block hurtboxes (zero wall-bangs!)
		var use_hurtbox := false
		if not hit_hb.is_empty():
			if hit_world.is_empty() or d_hb <= d_world + 0.35 or (hit_world["collider"] is PrimateAgent):
				use_hurtbox = true

		var tracer_end := end_pt
		if use_hurtbox:
			var hb: Variant = hit_hb["collider"]
			var hit_pos_hb: Vector3 = hit_hb["position"]
			tracer_end = hit_pos_hb
			if viewmodel != null and _p < 2:
				viewmodel.spawn_impact_burst(world_p, hit_pos_hb, true)
			if hb is PrimateHurtbox and (hb as PrimateHurtbox).owner_ape != null:
				var p_hb := hb as PrimateHurtbox
				var resolved_zone := p_hb.hit_zone
				if resolved_zone == "body" and _is_rear_flank_shot(p_hb.owner_ape, dir):
					resolved_zone = "rear"
				p_hb.owner_ape.receive_damage(profile.damage, profile.armor_pierce, weapon_id, global_position, true, resolved_zone)
				if profile.is_non_lethal_disruptor and p_hb.owner_ape.has_method("receive_non_lethal_disruptor"):
					p_hb.owner_ape.receive_non_lethal_disruptor(profile.disruptor_tool_id, global_position)
		elif not hit_world.is_empty():
			var collider: Object = hit_world["collider"]
			var hit_pos: Vector3 = hit_world["position"]
			tracer_end = hit_pos
			var is_flesh := collider is PrimateAgent or collider is SanitationOperative
			if viewmodel != null and _p < 2:
				viewmodel.spawn_impact_burst(world_p, hit_pos, is_flesh)
			if collider != null and collider.has_method("receive_damage"):
				var hit_zone := _compute_hit_zone(collider, hit_pos, dir)
				if collider is PrimateAgent:
					collider.receive_damage(profile.damage, profile.armor_pierce, weapon_id, global_position, true, hit_zone)
				else:
					collider.receive_damage(profile.damage, profile.armor_pierce, weapon_id, global_position)
			if profile.is_non_lethal_disruptor and collider != null and collider.has_method("receive_non_lethal_disruptor"):
				collider.receive_non_lethal_disruptor(profile.disruptor_tool_id, global_position)
		if viewmodel != null and profile.category == "firearm" and _p < 3:
			viewmodel.spawn_bullet_tracer(world_p, tracer_end)
	return true


func _is_rear_flank_shot(ape: Object, shot_dir: Vector3) -> bool:
	if not (ape is PrimateAgent):
		return false
	var pa := ape as PrimateAgent
	var facing_node: Node3D = pa.visual_anchor if pa.visual_anchor != null else pa
	var ape_fwd := -facing_node.global_transform.basis.z
	ape_fwd.y = 0.0
	var shot_flat := Vector3(shot_dir.x, 0.0, shot_dir.z)
	if ape_fwd.length_squared() > 0.01 and shot_flat.length_squared() > 0.01:
		return shot_flat.normalized().dot(ape_fwd.normalized()) > 0.35
	return false


func _compute_hit_zone(collider: Object, hit_pos: Vector3, shot_dir: Vector3) -> String:
	if not (collider is PrimateAgent):
		return "body"
	var ape: PrimateAgent = collider
	var rig_scale: float = ape.proc_rig.scale.y if ape.proc_rig != null else 1.0
	var head_y := ape.global_position.y + (ape.profile.greybox_scale.y * rig_scale * 0.72)
	if hit_pos.y >= head_y:
		return "head"
	if _is_rear_flank_shot(ape, shot_dir):
		return "rear"
	return "body"


func start_reload() -> void:
	var weapon_id := loadout.get_active_weapon_id()
	var profile: WeaponProfile = _weapons.get(weapon_id, null)
	if profile == null or profile.magazine_size <= 0 or _reloading:
		return
	var current_mag := int(loadout.ammo_in_mag.get(weapon_id, 0))
	var reserve := int(loadout.reserve_ammo.get(weapon_id, 0))
	if current_mag >= profile.magazine_size or reserve <= 0:
		return
	_reloading = true
	_reloading_weapon_id = weapon_id
	var bamboo_reload_drag := 1.15 if current_bamboo_drag > 0.2 else 1.0
	_reload_total_sec = profile.reload_duration_sec * trauma.get_reload_speed_multiplier() * bamboo_reload_drag
	_reload_timer = _reload_total_sec


func cancel_reload() -> void:
	_reloading = false
	_reloading_weapon_id = ""
	_reload_timer = 0.0


func _finish_reload() -> void:
	var weapon_id := _reloading_weapon_id
	_reloading = false
	_reloading_weapon_id = ""
	if weapon_id.is_empty() or weapon_id != loadout.get_active_weapon_id():
		return
	var profile: WeaponProfile = _weapons.get(weapon_id, null)
	if profile == null:
		return
	var current_mag := int(loadout.ammo_in_mag.get(weapon_id, 0))
	var needed := profile.magazine_size - current_mag
	var reserve := int(loadout.reserve_ammo.get(weapon_id, 0))
	var loaded := mini(needed, reserve)
	loadout.ammo_in_mag[weapon_id] = current_mag + loaded
	loadout.reserve_ammo[weapon_id] = reserve - loaded


func drop_equipped_weapon_to_world() -> WorldItem:
	cancel_reload()
	var dropped_id := loadout.drop_active_weapon()
	if dropped_id.is_empty():
		return null
	return _spawn_world_item_ahead(dropped_id, int(loadout.ammo_in_mag.get(dropped_id, 0)), 3.5)


func _spawn_world_item_ahead(item_id: String, mag_ammo: int, impulse_strength: float) -> WorldItem:
	var item := WorldItem.new()
	item.item_id = item_id
	item.ammo_in_mag = mag_ammo
	get_tree().current_scene.add_child(item)
	item.global_position = camera.global_position + (-camera.global_transform.basis.z * 1.1)
	item.apply_central_impulse(-camera.global_transform.basis.z * impulse_strength)
	return item


func try_throw_backpack_item() -> bool:
	var candidate := loadout.get_active_selected_throwable()
	if not candidate.is_empty() and loadout.consume_backpack_item(candidate):
		var thrown := WorldItem.new()
		thrown.item_id = candidate
		thrown.is_live_thrown = true
		thrown.is_armed_trap = candidate in ["bear_trap", "claymore"]
		get_tree().current_scene.add_child(thrown)
		thrown.global_position = camera.global_position + (-camera.global_transform.basis.z * 1.0)
		thrown.apply_central_impulse(-camera.global_transform.basis.z * 12.0 + Vector3.UP * 2.5)
		if candidate in ["bear_trap", "claymore"]:
			IslandBlackboard.register_world_hazard(thrown.global_position, "trap", 0.55)
		elif candidate == "road_flare":
			IslandBlackboard.register_world_hazard(thrown.global_position, "flare", 0.45)
		loadout.get_active_selected_throwable() # Auto-advance to next remaining throwable!
		return true
	return false


## Sets down the carried Portable Cryo-Case temporarily on the trail so you can shoulder Primary Rifle (`O10`).
func set_down_cryo_case_in_world() -> SectorInteractable:
	if not loadout.carrying_cryo_case or not is_inside_tree() or get_tree().current_scene == null:
		return null
	var vials: Dictionary = loadout.put_down_cryo_case()
	var drop_case := SectorInteractable.new()
	drop_case.interactable_type = "dropped_cryo_case"
	drop_case.dropped_case_vials = vials
	drop_case.dropped_case_has_cooler = loadout.carrying_cooler_unit
	loadout.carrying_cooler_unit = false
	var drop_pos := global_position + (-global_transform.basis.z * 1.1)
	if get_tree().current_scene is PelagusIslandBuilder:
		drop_pos.y = PelagusIslandBuilder.sample_height(drop_pos.x, drop_pos.z) + 0.05
	drop_case.position = drop_pos
	var bmi := MeshInstance3D.new()
	var bmesh := BoxMesh.new()
	bmesh.size = Vector3(0.46, 0.24, 0.34)
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.18, 0.65, 0.85)
	bmat.emission_enabled = true
	bmat.emission = Color(0.18, 0.78, 0.96)
	bmesh.material = bmat
	bmi.mesh = bmesh
	bmi.position = Vector3(0, 0.12, 0)
	drop_case.add_child(bmi)
	var bcol := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.65, 0.45, 0.55)
	bcol.shape = bs
	bcol.position = Vector3(0, 0.22, 0)
	drop_case.add_child(bcol)
	get_tree().current_scene.add_child(drop_case)
	EventBus.radio_voice_line.emit("SYSTEM", "Set Cryo-Case down on ground ([CASE] on Compass) — Primary Rifle ready!", 3.2)
	return drop_case


func try_interact(allow_corpse_drag: bool = true) -> void:
	if dragged_corpse != null:
		release_dragged_corpse()
		return
	if interact_ray == null or not interact_ray.is_colliding():
		return
	var obj := interact_ray.get_collider()
	if obj is PrimateAgent:
		var ape_obj := obj as PrimateAgent
		if allow_corpse_drag and ape_obj.state == PrimateAgent.AIState.DEAD and ape_obj.can_player_drag_corpse():
			begin_dragging_corpse(ape_obj)
		return
	if obj is WorldItem:
		if obj.item_id == "ammo_crate":
			loadout.refill_all_reserve_ammo()
			EventBus.radio_voice_line.emit("SYSTEM", "Reserve ammo refilled (+3 magazines).", 2.5)
			obj.queue_free()
			return
		var swap_res := loadout.add_item_with_swap(obj.item_id, obj.ammo_in_mag)
		if bool(swap_res["added"]):
			var replaced_id: String = str(swap_res["replaced_item_id"])
			if not replaced_id.is_empty():
				_spawn_world_item_ahead(replaced_id, int(swap_res["replaced_ammo"]), 1.8)
			obj.queue_free()
	elif obj != null and obj.has_method("interact"):
		obj.interact(self)


func try_use_sample_extractor() -> void:
	if not loadout.has_extractor_available():
		EventBus.radio_voice_line.emit("SYSTEM", "No Sample Extractor in squad backpack! (Co-op 1-to-1 gear rule)", 2.5)
		return
	if interact_ray == null or not interact_ray.is_colliding():
		return
	var obj := interact_ray.get_collider()
	if obj != null and obj.has_method("extract_alpha_sample"):
		var extracted: Dictionary = obj.extract_alpha_sample()
		if not extracted.is_empty():
			loadout.add_vial_to_cryo_case(int(extracted["sample_number"]), str(extracted["species_id"]))
			if GameState.current_act >= 3:
				GameState.discover_extractor_truth()


func _update_interact_and_binocular_scan() -> void:
	current_interact_prompt = ""
	current_binocular_tag = ""

	if weapon_wrestle_remaining_sec > 0.0:
		current_interact_prompt = ">>> TAP [F / E] NOW! CHIMP WRESTLING YOUR RIFLE! (%.1fs) <<<" % weapon_wrestle_remaining_sec
		return
	if dragged_corpse != null:
		current_interact_prompt = "[E / Q] Drop & Hide Dragged Corpse (Tall Ferns = 85% Hidden | Deep Water = 100%)"
		return

	var stealth_target := _find_rear_takedown_target()
	if stealth_target != null and loadout.has_blade():
		if "turned_by_rock" in stealth_target and not bool(stealth_target.get("turned_by_rock")):
			current_interact_prompt = "[V] Toss Distraction Pebble First"
		else:
			var target_name := str(stealth_target.profile.display_name) if ("profile" in stealth_target and stealth_target.profile != null) else "Training Target"
			current_interact_prompt = "[F / LMB] Silent Rear Machete Takedown (%s)" % target_name
	elif interact_ray != null and interact_ray.is_colliding():
		var obj := interact_ray.get_collider()
		if obj != null and obj.has_method("get_interact_prompt"):
			current_interact_prompt = str(obj.get_interact_prompt())

	if is_using_binoculars and camera != null:
		var space_state := get_world_3d().direct_space_state
		var origin := camera.global_position
		var cam_fwd := -camera.global_transform.basis.z
		var query := PhysicsRayQueryParameters3D.create(origin, origin + cam_fwd * 155.0)
		query.exclude = [get_rid()]
		var hit := space_state.intersect_ray(query)
		var scanned_ape: PrimateAgent = null
		if not hit.is_empty():
			var c: Object = hit["collider"]
			if c is PrimateAgent:
				scanned_ape = c as PrimateAgent
			elif c != null and c.has_method("get_binocular_readout"):
				current_binocular_tag = str(c.get_binocular_readout())

		if scanned_ape == null:
			var scan_cone_deg: float = 8.0 if GameState.optics_upgraded else 5.0
			var best_dot: float = cos(deg_to_rad(scan_cone_deg))
			for n: Node in get_tree().get_nodes_in_group("primates"):
				if n is PrimateAgent:
					var ape_n: PrimateAgent = n
					if ape_n.state != PrimateAgent.AIState.DEAD:
						var aim_pt: Vector3 = ape_n.global_position + Vector3(0.0, ape_n.profile.greybox_scale.y * 0.5, 0.0)
						var to_ape: Vector3 = aim_pt - origin
						var dist: float = to_ape.length()
						if dist <= 155.0 and dist > 0.5:
							var dot: float = cam_fwd.dot(to_ape / dist)
							if dot > best_dot:
								var los_q := PhysicsRayQueryParameters3D.create(origin, aim_pt)
								los_q.exclude = [get_rid()]
								var los_hit: Dictionary = space_state.intersect_ray(los_q)
								if los_hit.is_empty() or los_hit["collider"] == ape_n:
									best_dot = dot
									scanned_ape = ape_n
		if scanned_ape != null:
			current_binocular_tag = scanned_ape.get_binocular_readout()
			if scanned_ape.is_alpha:
				GameState.register_map_circle(scanned_ape.global_position, scanned_ape.species_id.to_upper(), "alpha_spotted")
			# Scouting Tag Persistence (`Q15-A`) + Two-Stage Behavior Recording (`Q20`)!
			var dt_step: float = get_physics_process_delta_time()
			if _bino_last_target_id == scanned_ape.get_instance_id():
				_bino_hold_sec += dt_step
			else:
				_bino_last_target_id = scanned_ape.get_instance_id()
				_bino_hold_sec = dt_step
			if _bino_hold_sec >= 0.6:
				scanned_ape.scouted_tag_remaining_sec = 28.0
				scanned_ape.scouted_occluded_sec = 0.0
				GameState.record_species_behavior_observation(scanned_ape.species_id, "binocular_scan", scanned_ape.get_observable_behavior_note(), 40)
	else:
		_bino_hold_sec = 0.0
		_bino_last_target_id = -1


func receive_primate_attack(damage: float, attack_type: String, impulse: Vector3 = Vector3.ZERO, attacker_pos: Vector3 = Vector3.INF) -> void:
	trauma.apply_damage(damage, attack_type)
	if damage > 0.0 or attack_type in ["gibbon_shriek", "flashbang", "hornet_nest", "gibbon_foliage_block"]:
		EventBus.player_damaged.emit(damage, attack_type, attacker_pos)
		if head != null and damage > 0.0:
			head.rotation.x = clampf(head.rotation.x + deg_to_rad(clampf(damage * 0.16, 1.5, 6.5)), deg_to_rad(-82.0), deg_to_rad(82.0))
		if damage > 0.0 and is_inside_tree() and has_node("/root/AudioDirector"):
			get_node("/root/AudioDirector").play_cue("player_hurt", global_position, 0.55)
	if impulse.length_squared() > 0.01:
		velocity += impulse
		loadout.on_heavy_impact_while_carrying()


func terminate_contract_desertion() -> void:
	trauma.hp = 0.0
	trauma.is_dead = true
	_on_player_died(true)


func _find_nearby_pan_dragger(max_dist: float) -> PrimateAgent:
	for node: Node in get_tree().get_nodes_in_group("primates"):
		if node is PrimateAgent and node.state != PrimateAgent.AIState.DEAD:
			if node.profile != null and node.profile.taxonomic_group == "Pan":
				if node.global_position.distance_to(global_position) <= max_dist:
					return node
	return null


func _on_player_died(force_final_failure: bool = false) -> void:
	if _death_processed:
		return
	_death_processed = true
	cancel_reload()
	weapon_wrestle_remaining_sec = 0.0
	_wrestler_ape = null
	_e_held_sec = 0.0
	_e_hold_handled = false
	_fire_cooldown = 0.5
	if dragged_corpse != null:
		release_dragged_corpse()

	# Snapshot packed Bedroll, Cryo-Cooler & Alpha Vials BEFORE resetting loadout (`22-I` / Fixes O8 Soft-Lock!)
	var pack_bedroll := loadout.carrying_bedroll
	var pack_cooler := loadout.carrying_cooler_unit
	var pack_vials := loadout.cryo_case_vials.duplicate(true)
	var pack_mag_ammo: Dictionary = loadout.ammo_in_mag.duplicate(true)
	var dropped := loadout.collect_all_droppable_gear_on_death()

	var outcome := GameState.handle_player_death(global_position, dropped, camp_spawn_pos, force_final_failure)
	if outcome == "respawned_at_tent":
		# Spawn indestructible `[RECOVERY PACK]` on nearest dry bank (`water_depth < 0.45m`) marked on Compass & Map!
		var pack_pos := global_position
		if is_inside_tree() and get_tree().current_scene is PelagusIslandBuilder:
			if PelagusIslandBuilder.get_water_depth_at(pack_pos.x, pack_pos.z) >= 0.45:
				for r_step: float in [12.0, 24.0, 42.0, 68.0]:
					var snapped := false
					for ang_i: int in range(12):
						var ang := (float(ang_i) / 12.0) * TAU
						var cand := Vector3(global_position.x + cos(ang) * r_step, 0.0, global_position.z + sin(ang) * r_step)
						if PelagusIslandBuilder.get_water_depth_at(cand.x, cand.z) < 0.45 and Vector2(cand.x, cand.z).length() <= 450.0:
							cand.y = PelagusIslandBuilder.sample_height(cand.x, cand.z) + 0.1
							pack_pos = cand
							snapped = true
							break
					if snapped:
						break
		if is_inside_tree() and get_tree().current_scene != null and (not dropped.is_empty() or pack_bedroll or pack_cooler or not pack_vials.is_empty()):
			var rec_pack := SectorInteractable.new()
			rec_pack.interactable_type = "death_recovery_pack"
			rec_pack.recovery_items = dropped.duplicate()
			rec_pack.recovery_ammo = pack_mag_ammo
			rec_pack.left_behind_has_bedroll = pack_bedroll
			rec_pack.left_behind_has_cooler = pack_cooler
			rec_pack.dropped_case_vials = pack_vials
			rec_pack.position = pack_pos
			var pmi := MeshInstance3D.new()
			var pbox := BoxMesh.new()
			pbox.size = Vector3(0.75, 0.48, 0.55)
			var pmat := StandardMaterial3D.new()
			pmat.albedo_color = Color(0.95, 0.58, 0.12)
			pmat.emission_enabled = true
			pmat.emission = Color(0.95, 0.45, 0.08)
			pbox.material = pmat
			pmi.mesh = pbox
			pmi.position = Vector3(0, 0.24, 0)
			rec_pack.add_child(pmi)
			var pcol := CollisionShape3D.new()
			var ps := BoxShape3D.new()
			ps.size = Vector3(0.95, 0.7, 0.75)
			pcol.shape = ps
			pcol.position = Vector3(0, 0.35, 0)
			rec_pack.add_child(pcol)
			get_tree().current_scene.add_child(rec_pack)

		# GameState.handle_player_death() already advances clock +2h; equip Tent Backup Bolt-Rifle (5/10) + 1 Gauze (`22-I`)!
		loadout.add_item_with_swap("bolt_rifle", 5)
		loadout.reserve_ammo["bolt_rifle"] = maxi(int(loadout.reserve_ammo.get("bolt_rifle", 0)), 10)
		loadout.add_item("gauze")
		loadout.equip_slot("primary")

		# RV-28 + RV-31: New-mercenary KIA respawn grace, wary paranoia memory, & Tent camper pushback
		respawn_grace_sec = 8.0
		_kia_blackout_sec = 2.5
		IslandBlackboard.on_new_mercenary_respawn(camp_spawn_pos, global_position, GameState.sample_9_siege_active)
		if not GameState.sample_9_siege_active and is_inside_tree():
			for n: Node in get_tree().get_nodes_in_group("primates"):
				if n is PrimateAgent:
					var ape := n as PrimateAgent
					if ape.is_passive_wounded or ape.is_raid_captain or ape.state == PrimateAgent.AIState.DEAD:
						continue
					if ape.state in [
						PrimateAgent.AIState.COMBAT_TACTICAL,
						PrimateAgent.AIState.DRAGGING_PLAYER,
						PrimateAgent.AIState.APPROACHING_STEAL_ITEM,
						PrimateAgent.AIState.STEAL_AND_BACKFIRE,
						PrimateAgent.AIState.SILENT_RAID_CAMP,
					]:
						ape.state = PrimateAgent.AIState.PATROL_NATURAL
					ape._dragged_player = null
					ape.bluff_charge_testing = false
					ape.detection_meter = 0.0
					ape.alerted_by_courier = false
					ape.mate_grief_active = false
					var horiz_d := Vector2(ape.global_position.x - camp_spawn_pos.x, ape.global_position.z - camp_spawn_pos.z).length()
					if horiz_d < 55.0:
						var away_2d := Vector2(ape.global_position.x - camp_spawn_pos.x, ape.global_position.z - camp_spawn_pos.z)
						if away_2d.length_squared() < 0.01:
							var fallback_ang := float(ape.get_instance_id() % 360) * 0.017453
							away_2d = Vector2(cos(fallback_ang), sin(fallback_ang))
						away_2d = away_2d.normalized()
						var reloc_pos := Vector3(camp_spawn_pos.x + away_2d.x * 68.0, camp_spawn_pos.y, camp_spawn_pos.z + away_2d.y * 68.0)
						var found_dry := false
						var base_ang := atan2(away_2d.y, away_2d.x)
						for ring_r: float in [64.0, 74.0, 82.0, 58.0, 85.0]:
							for step_i: int in range(16):
								var ang := base_ang + (float(step_i) / 16.0) * TAU
								var cx := camp_spawn_pos.x + cos(ang) * ring_r
								var cz := camp_spawn_pos.z + sin(ang) * ring_r
								if Vector2(cx, cz).length() > 415.0:
									continue
								if get_tree().current_scene is PelagusIslandBuilder:
									if PelagusIslandBuilder.get_water_depth_at(cx, cz) < 0.45:
										reloc_pos = Vector3(cx, PelagusIslandBuilder.sample_height(cx, cz) + 0.15, cz)
										found_dry = true
										break
								else:
									reloc_pos = Vector3(cx, camp_spawn_pos.y, cz)
									found_dry = true
									break
							if found_dry:
								break
						if not found_dry:
							var flat_c := Vector2(reloc_pos.x, reloc_pos.z)
							if flat_c.length() > 415.0:
								flat_c = flat_c.normalized() * 415.0
							reloc_pos.x = flat_c.x
							reloc_pos.z = flat_c.y
							if get_tree().current_scene is PelagusIslandBuilder:
								reloc_pos.y = PelagusIslandBuilder.sample_height(reloc_pos.x, reloc_pos.z) + 0.15
						ape.global_position = reloc_pos
						ape.velocity = Vector3.ZERO
						ape.is_on_canopy = false
						ape._canopy_climbing_trunk = false
						ape._canopy_path = PackedVector3Array()
						if Vector2(ape.nest_position.x - camp_spawn_pos.x, ape.nest_position.z - camp_spawn_pos.z).length() < 55.0:
							ape.nest_position = reloc_pos
					ape._patrol_target = ape.nest_position

		global_position = camp_spawn_pos
		velocity = Vector3.ZERO
		in_deep_water = false
		is_swimming = false
		water_stage = 0
		trauma.reset_full()
		_death_processed = false
		EventBus.radio_voice_line.emit("SYSTEM", "KIA — Respawned at Forward Camp (+2h) with Backup Bolt-Rifle! Gear & Vials await in [PACK]!", 6.0)
		EventBus.radio_voice_line.emit("VOICE", "Asset 409-B online. Prior contractor was terminated in the field—surviving troops remain wary and paranoid of any unfamiliar intruder. Recover the dropped pack and resume harvesting.", 6.5)
	else:
		# Permadeath -> also drop legacy items cleanly
		for item_id: String in dropped:
			var w := WorldItem.new()
			w.item_id = item_id
			get_tree().current_scene.add_child(w)
			w.global_position = global_position + Vector3(randf_range(-0.6, 0.6), 0.5, randf_range(-0.6, 0.6))


func to_state_dict() -> Dictionary:
	return {
		"loadout": loadout.to_dict(),
		"trauma": trauma.to_dict(),
		"stamina": stamina,
		"flashlight_battery": flashlight_battery,
		"flashlight_on": flashlight_on,
		"thermal_active": thermal_active,
		"mouse_sensitivity_scale": mouse_sensitivity_scale,
	}


func apply_state_dict(data: Dictionary) -> void:
	var raw_loadout: Variant = data.get("loadout", {})
	if raw_loadout is Dictionary and not raw_loadout.is_empty():
		loadout.from_dict(raw_loadout)
	var raw_trauma: Variant = data.get("trauma", {})
	if raw_trauma is Dictionary and not raw_trauma.is_empty():
		trauma.from_dict(raw_trauma)
	stamina = clampf(float(data.get("stamina", MAX_STAMINA)), 0.0, MAX_STAMINA)
	flashlight_battery = clampf(float(data.get("flashlight_battery", 100.0)), 0.0, 100.0)
	flashlight_on = bool(data.get("flashlight_on", false)) and flashlight_battery > 0.0
	if flashlight_node != null:
		flashlight_node.visible = flashlight_on
	thermal_active = bool(data.get("thermal_active", false)) and GameState.tier4_arsenal_unlocked
	if thermal_optics_ref != null:
		thermal_optics_ref.set_thermal_enabled(thermal_active, get_tree())
	mouse_sensitivity_scale = clampf(float(data.get("mouse_sensitivity_scale", 1.0)), 0.3, 3.0)
