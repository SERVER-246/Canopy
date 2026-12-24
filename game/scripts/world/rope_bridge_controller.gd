class_name RopeBridgeController
extends StaticBody3D

## Interactive Highland Suspended Rope Bridge (Sector 4 — Locked Q3.5a).
## - When Tapanuli Orangutan ("The Hermit") ambushes the bridge:
##   1) Shakes anchor ropes violently for `10.0s` (creaking warning + sway + boulder chutes).
##   2) After `10.0s` of unstopped shaking, SNAPS one side guide-rope (`is_rope_snapped = true`),
##      tilting the plank deck `24°` sideways (slowing non-crouched crossing & threatening slips)
##      until repaired `[E]` with a **Camp Repair Kit**!

const SNAP_WARNING_DURATION_SEC: float = 10.0

var is_being_shaken: bool = false
var shake_Warning_elapsed_sec: float = 0.0
var is_rope_snapped: bool = false
var sway_phase: float = 0.0

var deck_pivot: Node3D = null
var deck_coll: CollisionShape3D = null
var intact_right_rope: MeshInstance3D = null
var snapped_right_rope: MeshInstance3D = null


func setup_visuals(bridge_len: float, wood_col: Color, rope_col: Color) -> void:
	add_to_group("rope_bridges")
	add_to_group("vaultable_obstacles")

	deck_pivot = Node3D.new()
	deck_pivot.name = "BridgeDeckPivot"
	add_child(deck_pivot)

	var deck_mi := _make_box(Vector3(3.6, 0.32, bridge_len), wood_col, Vector3.ZERO)
	deck_pivot.add_child(deck_mi)

	deck_coll = CollisionShape3D.new()
	var dshape := BoxShape3D.new()
	dshape.size = Vector3(3.6, 0.36, bridge_len)
	deck_coll.shape = dshape
	add_child(deck_coll)

	# Left rope (always intact) + Right rope (snaps when Tapanuli severs it!)
	deck_pivot.add_child(_make_box(Vector3(0.14, 0.14, bridge_len), rope_col, Vector3(-1.7, 1.05, 0.0)))
	intact_right_rope = _make_box(Vector3(0.14, 0.14, bridge_len), rope_col, Vector3(1.7, 1.05, 0.0))
	deck_pivot.add_child(intact_right_rope)

	snapped_right_rope = _make_box(Vector3(0.12, 0.12, bridge_len * 0.42), rope_col.darkened(0.25), Vector3(1.75, 0.15, -bridge_len * 0.22))
	snapped_right_rope.rotation_degrees.x = 28.0
	snapped_right_rope.visible = false
	deck_pivot.add_child(snapped_right_rope)

	var half_l := bridge_len * 0.48
	for p_off: Vector3 in [Vector3(-1.75, 1.0, -half_l), Vector3(1.75, 1.0, -half_l), Vector3(-1.75, 1.0, half_l), Vector3(1.75, 1.0, half_l)]:
		add_child(_make_box(Vector3(0.42, 2.8, 0.42), wood_col.darkened(0.2), p_off))


func _physics_process(delta: float) -> void:
	if deck_pivot == null:
		return
	sway_phase += delta * (9.5 if is_being_shaken else 2.2)
	var target_roll_deg: float = 0.0
	if is_rope_snapped:
		target_roll_deg = 24.0 + sin(sway_phase) * 2.5
	elif is_being_shaken:
		target_roll_deg = sin(sway_phase) * 9.5
		shake_Warning_elapsed_sec += delta
		if shake_Warning_elapsed_sec >= SNAP_WARNING_DURATION_SEC:
			snap_side_rope()
	else:
		shake_Warning_elapsed_sec = maxf(0.0, shake_Warning_elapsed_sec - delta * 0.5)
		target_roll_deg = sin(sway_phase) * 0.6

	deck_pivot.rotation_degrees.z = lerpf(deck_pivot.rotation_degrees.z, target_roll_deg, clampf(delta * 6.0, 0.0, 1.0))
	if deck_coll != null:
		deck_coll.rotation_degrees.z = deck_pivot.rotation_degrees.z
	is_being_shaken = false # Refreshed each tick while Tapanuli shakes anchors


func apply_orangutan_shake(delta: float) -> void:
	if is_rope_snapped:
		return
	var prev_sec := int(shake_Warning_elapsed_sec)
	is_being_shaken = true
	shake_Warning_elapsed_sec += delta * 0.5
	if int(shake_Warning_elapsed_sec) != prev_sec and int(shake_Warning_elapsed_sec) in [1, 5, 8]:
		if is_inside_tree() and has_node("/root/AudioDirector"):
			get_node("/root/AudioDirector").play_cue("rope_bridge_snap", global_position, 0.65)
		if int(shake_Warning_elapsed_sec) == 1 and is_inside_tree() and has_node("/root/EventBus"):
			get_node("/root/EventBus").radio_voice_line.emit("SYSTEM", "WARNING: Tapanuli Orangutan is violently fraying the Rope Bridge anchor! Drive it off before the cable snaps!", 4.5)


func snap_side_rope() -> void:
	if is_rope_snapped:
		return
	is_rope_snapped = true
	is_being_shaken = false
	if intact_right_rope != null:
		intact_right_rope.visible = false
	if snapped_right_rope != null:
		snapped_right_rope.visible = true
	if is_inside_tree() and has_node("/root/AudioDirector"):
		get_node("/root/AudioDirector").play_cue("rope_bridge_snap", global_position, 0.95)
	if is_inside_tree() and has_node("/root/EventBus"):
		get_node("/root/EventBus").radio_voice_line.emit("SYSTEM", "ROPE BRIDGE CABLE SNAPPED! Bridge tilted — crouch carefully or repair anchor with [E] Repair Kit!", 5.0)


func repair_bridge() -> void:
	is_rope_snapped = false
	shake_Warning_elapsed_sec = 0.0
	if intact_right_rope != null:
		intact_right_rope.visible = true
	if snapped_right_rope != null:
		snapped_right_rope.visible = false
	if is_inside_tree() and has_node("/root/AudioDirector"):
		get_node("/root/AudioDirector").play_cue("camp_relocate", global_position, 0.45)


func interact(player: Node) -> bool:
	if not is_rope_snapped:
		return false
	if player != null and "loadout" in player and player.loadout.consume_backpack_item("repair_kit"):
		repair_bridge()
		if is_inside_tree() and has_node("/root/EventBus"):
			get_node("/root/EventBus").radio_voice_line.emit("SYSTEM", "Highland Rope Bridge side-cable lashed & repaired.", 3.5)
		return true
	if is_inside_tree() and has_node("/root/EventBus"):
		get_node("/root/EventBus").radio_voice_line.emit("SYSTEM", "Requires a Camp Repair Kit to splice snapped bridge cable!", 3.0)
	return false


func get_interact_prompt() -> String:
	if is_rope_snapped:
		return "[E] Repair Tilted Rope Bridge Cable (Requires Repair Kit)"
	return ""


func _make_box(sz: Vector3, col: Color, offset: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = sz
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.88
	b.material = m
	mi.mesh = b
	mi.position = offset
	return mi
