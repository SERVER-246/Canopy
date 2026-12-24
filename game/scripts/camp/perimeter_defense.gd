class_name PerimeterDefense
extends StaticBody3D

## Non-Tower-Defense Perimeter Barrier (Bamboo Stakes, Chain-Link Fence, Concertina Wire).
## Strictly NO automated killing turrets! Only buys reaction seconds and channels sightlines.
## Silverbacks tear right through fences (3.5x breach damage).

@export var defense_type: String = "bamboo_stakes" ## bamboo_stakes | chain_link | concertina_wire
@export var max_hp: float = 90.0

var hp: float = 90.0
var is_breached: bool = false
var _stump_root: Node3D = null


func _ready() -> void:
	add_to_group("camp_structures")
	add_to_group("perimeter_defenses")
	add_to_group("vaultable_obstacles")
	match defense_type:
		"bamboo_stakes":
			max_hp = 85.0
		"chain_link":
			max_hp = 160.0
		"concertina_wire":
			max_hp = 120.0
	hp = max_hp


func receive_breach_damage(amount: float, is_gorilla_siege: bool = false) -> bool:
	if is_breached:
		return true
	var mult := 3.5 if is_gorilla_siege else 1.0
	hp = maxf(0.0, hp - amount * mult)
	if hp <= 0.0:
		is_breached = true
		# Fixes Flaw B5: Keep Layer 2 clickable for [E] Repair & swap intact stakes for shattered low stumps + SFX!
		collision_layer = 2
		_show_breached_stumps(true)
		if is_inside_tree() and has_node("/root/AudioDirector"):
			get_node("/root/AudioDirector").play_cue("fence_shatter", global_position, 0.82)
		return true
	return false


func repair() -> void:
	is_breached = false
	hp = max_hp
	collision_layer = 1
	visible = true
	_show_breached_stumps(false)


func _show_breached_stumps(breached: bool) -> void:
	if _stump_root == null:
		_stump_root = Node3D.new()
		_stump_root.name = "ShatteredFenceStumps"
		var stump_mat := StandardMaterial3D.new()
		stump_mat.albedo_color = Color(0.34, 0.25, 0.13)
		stump_mat.roughness = 0.92
		for idx: int in range(-4, 5):
			var smi := MeshInstance3D.new()
			var scyl := CylinderMesh.new()
			scyl.top_radius = 0.03
			scyl.bottom_radius = 0.08
			scyl.height = 0.34 + float(absi(idx) % 2) * 0.14
			scyl.material = stump_mat
			smi.mesh = scyl
			var horiz := absf(position.z) > 1.0
			smi.position = Vector3(float(idx) * 1.15, 0.18, 0.0) if horiz else Vector3(0.0, 0.18, float(idx) * 1.15)
			smi.rotation_degrees = Vector3(float((idx % 3) * 14), 0.0, float(((idx + 1) % 3) * -12))
			_stump_root.add_child(smi)
		add_child(_stump_root)

	for child: Node in get_children():
		if child == _stump_root or child is CollisionShape3D:
			continue
		if child is Node3D:
			(child as Node3D).visible = not breached
	_stump_root.visible = breached


func interact(player: Node) -> void:
	if (is_breached or hp < max_hp) and player.loadout.consume_backpack_item("repair_kit"):
		repair()


func get_interact_prompt() -> String:
	return "[E] Repair %s (%.0f/%.0f HP)" % [defense_type.replace("_", " ").capitalize(), hp, max_hp]
