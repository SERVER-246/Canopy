class_name CampBedroll
extends StaticBody3D

## Physical Forward Camp Bedroll + Base Camp Digital Tracking Terminal (Locked Q6.1 & Q6.4).
## - Moving Forward Camp via Clearing Beacon transfers heavy structures (Tent Frame, Generator, Fences),
##   while packing & moving the **Bedroll** (your Respawn & `[H]` Rest anchor) and **Cryo-Cooler**
##   is the contractor's personal responsibility (`Q6.1`)!
## - When installed inside an active Tent, also provides prompt/access to `[H] Rest` or `[E] Pack Bedroll`.

var is_installed: bool = true
var visual_root: Node3D = null


func _ready() -> void:
	name = "CampBedroll"
	add_to_group("camp_structures")
	add_to_group("camp_bedroll")
	collision_layer = 2 # Non-blocking inside Tent floor, clickable by Layer 1+2 InteractRay!
	collision_mask = 0
	_build_visual()


func _build_visual() -> void:
	visual_root = Node3D.new()
	visual_root.name = "BedrollVisual"
	add_child(visual_root)

	# Olive rolled sleeping mat + canvas pillow inside Tent
	var mat_mi := MeshInstance3D.new()
	var mat_box := BoxMesh.new()
	mat_box.size = Vector3(0.95, 0.12, 1.95)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.28, 0.34, 0.22)
	m.roughness = 0.92
	mat_box.material = m
	mat_mi.mesh = mat_box
	mat_mi.position = Vector3(0.0, 0.06, 0.0)
	visual_root.add_child(mat_mi)

	var pillow_mi := MeshInstance3D.new()
	var pbox := BoxMesh.new()
	pbox.size = Vector3(0.72, 0.14, 0.36)
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color(0.46, 0.44, 0.36)
	pbox.material = pm
	pillow_mi.mesh = pbox
	pillow_mi.position = Vector3(0.0, 0.15, -0.72)
	visual_root.add_child(pillow_mi)

	var coll := CollisionShape3D.new()
	var cbox := BoxShape3D.new()
	cbox.size = Vector3(1.1, 0.35, 2.05)
	coll.shape = cbox
	coll.position = Vector3(0.0, 0.18, 0.0)
	add_child(coll)


func set_installed(installed: bool) -> void:
	is_installed = installed
	if visual_root != null:
		visual_root.visible = installed
	if has_node("/root/GameState"):
		get_node("/root/GameState").bedroll_installed = installed


func interact(player: Node) -> bool:
	if player == null or not ("loadout" in player):
		return false
	if is_installed:
		# Pack Bedroll onto harness for camp relocation (disables Tent respawn until unpacked!)
		set_installed(false)
		player.loadout.carrying_bedroll = true
		if is_inside_tree() and has_node("/root/EventBus"):
			get_node("/root/EventBus").radio_voice_line.emit("SYSTEM", "Bedroll packed onto harness! WARNING: Tent Respawn & Rest disabled until installed at Clearing Tent.", 4.5)
		return true
	elif player.loadout.carrying_bedroll:
		player.loadout.carrying_bedroll = false
		set_installed(true)
		if "camp_spawn_pos" in player:
			player.camp_spawn_pos = global_position + Vector3(0.0, 0.08, 0.3)
		if is_inside_tree() and has_node("/root/EventBus"):
			get_node("/root/EventBus").radio_voice_line.emit("SYSTEM", "Bedroll unrolled inside Tent — Respawn & [H] Rest active!", 3.5)
		return true
	else:
		if is_inside_tree() and has_node("/root/EventBus"):
			get_node("/root/EventBus").radio_voice_line.emit("SYSTEM", "Your Bedroll was left behind at your previous Clearing! Hike back to retrieve it.", 4.0)
		return false


func get_interact_prompt() -> String:
	if is_installed:
		return "[E] Pack Bedroll for Camp Move  |  [H] Rest & Heal"
	return "[E] Unroll & Install Packed Bedroll (Restores Tent Respawn)"
