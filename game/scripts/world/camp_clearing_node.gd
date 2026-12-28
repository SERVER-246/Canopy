class_name CampClearingNode
extends StaticBody3D

## Designated Flat Biome Clearing Node on the Seamless Open-World Pelagus Island.
## Implements Locked Decision A2: Pack up & relocate ONE active Forward Camp to any Clearing Node!

@export_range(1, 7) var clearing_index: int = 1
@export_range(1, 5) var clearing_sector: int = 1
@export var clearing_name: String = "Coastal Bamboo Beachhead"

var is_active_camp: bool = false
var island_ref: Node = null
var _beacon_light: OmniLight3D = null
var _flag_mat: StandardMaterial3D = null


func _ready() -> void:
	add_to_group("camp_clearing_nodes")
	_build_visual_post()
	_refresh_visual()


func _build_visual_post() -> void:
	var post_mi := MeshInstance3D.new()
	var post_mesh := CylinderMesh.new()
	post_mesh.top_radius = 0.08
	post_mesh.bottom_radius = 0.1
	post_mesh.height = 2.6
	var post_mat := StandardMaterial3D.new()
	post_mat.albedo_color = Color(0.32, 0.34, 0.36)
	post_mesh.material = post_mat
	post_mi.mesh = post_mesh
	post_mi.position = Vector3(4.6, 1.3, 3.8)
	add_child(post_mi)

	var flag_mi := MeshInstance3D.new()
	var flag_box := BoxMesh.new()
	flag_box.size = Vector3(0.9, 0.45, 0.08)
	_flag_mat = StandardMaterial3D.new()
	_flag_mat.albedo_color = Color(0.88, 0.65, 0.16)
	_flag_mat.emission_enabled = true
	_flag_mat.emission = Color(0.45, 0.32, 0.06)
	flag_box.material = _flag_mat
	flag_mi.mesh = flag_box
	flag_mi.position = Vector3(5.05, 2.3, 3.8)
	add_child(flag_mi)

	var coll := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.2, 2.6, 1.2)
	coll.shape = box
	coll.position = Vector3(4.6, 1.3, 3.8)
	add_child(coll)

	_beacon_light = OmniLight3D.new()
	_beacon_light.position = Vector3(4.6, 2.8, 3.8)
	_beacon_light.omni_range = 10.0
	_beacon_light.light_energy = 1.6
	_beacon_light.light_color = Color(0.95, 0.72, 0.22)
	add_child(_beacon_light)


func set_active_camp(active: bool) -> void:
	is_active_camp = active
	_refresh_visual()


func _refresh_visual() -> void:
	if _flag_mat != null:
		_flag_mat.albedo_color = Color(0.2, 0.85, 0.42) if is_active_camp else Color(0.88, 0.65, 0.16)
		_flag_mat.emission = Color(0.1, 0.55, 0.22) if is_active_camp else Color(0.45, 0.32, 0.06)
	if _beacon_light != null:
		_beacon_light.light_color = Color(0.25, 0.95, 0.45) if is_active_camp else Color(0.95, 0.72, 0.22)


func interact(player: Node) -> bool:
	if is_active_camp:
		EventBus.radio_voice_line.emit("SYSTEM", "Forward Camp is already pitched at %s." % clearing_name, 3.0)
		return false
	if GameState.sample_9_siege_active:
		EventBus.radio_voice_line.emit("SYSTEM", "Cannot relocate Forward Camp while Sample 9 Siege is active!", 3.5)
		return false
	if island_ref != null and island_ref.has_method("relocate_forward_camp_to"):
		return bool(island_ref.relocate_forward_camp_to(self, player))
	return false


func get_interact_prompt() -> String:
	if is_active_camp:
		return "Active Forward Camp [C%d]: %s (Sector %d)" % [clearing_index, clearing_name, clearing_sector]
	return "[E] Pack Up & Relocate Forward Camp to [C%d] %s (Sector %d)" % [clearing_index, clearing_name, clearing_sector]
