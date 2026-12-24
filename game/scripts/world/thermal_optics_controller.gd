class_name ThermalOpticsController
extends Node

## Manages Act III Tier-4 Thermal Scope optics cleanly without adding unwanted screen noise
## to the greybox lighting (per locked A1 decision).
## - When Thermal is toggled ON, overrides primate & sanitation visual meshes with thermal heat shaders.
## - Tapanuli Orangutans with `is_mud_masked == true` receive `thermal_mask = 0.0` so they hide from thermal!

const THERMAL_SHADER_PATH := "res://shaders/thermal_optics.gdshader"

var is_thermal_enabled: bool = false
var _thermal_shader: Shader = null
var _saved_materials: Dictionary = {} ## MeshInstance3D instance_id -> Material


func _ready() -> void:
	if ResourceLoader.exists(THERMAL_SHADER_PATH):
		_thermal_shader = ResourceLoader.load(THERMAL_SHADER_PATH) as Shader


func set_thermal_enabled(enabled: bool, tree: SceneTree) -> int:
	if enabled == is_thermal_enabled:
		return _saved_materials.size()
	is_thermal_enabled = enabled
	if tree == null:
		return 0

	if is_thermal_enabled:
		return _apply_thermal_materials(tree)
	else:
		_restore_materials()
		return 0


func _apply_thermal_materials(tree: SceneTree) -> int:
	_saved_materials.clear()
	var updated_count: int = 0
	var targets: Array[Node] = []
	targets.append_array(tree.get_nodes_in_group("primates"))
	targets.append_array(tree.get_nodes_in_group("sanitation_squad"))

	for actor: Node in targets:
		var mud_masked: bool = bool(actor.get("is_mud_masked")) if actor.get("is_mud_masked") != null else false
		var heat_mask: float = 0.0 if mud_masked else 1.0
		var mat := ShaderMaterial.new()
		if _thermal_shader != null:
			mat.shader = _thermal_shader
			mat.set_shader_parameter("thermal_mask", heat_mask)

		for mesh_inst: MeshInstance3D in _find_meshes(actor):
			_saved_materials[mesh_inst] = mesh_inst.material_override
			mesh_inst.material_override = mat
			updated_count += 1
	return updated_count


func _restore_materials() -> void:
	for mesh_inst_var: Variant in _saved_materials.keys():
		if is_instance_valid(mesh_inst_var) and mesh_inst_var is MeshInstance3D:
			var mi: MeshInstance3D = mesh_inst_var
			mi.material_override = _saved_materials[mesh_inst_var]
	_saved_materials.clear()


func _find_meshes(node: Node) -> Array[MeshInstance3D]:
	var found: Array[MeshInstance3D] = []
	if node is MeshInstance3D:
		found.append(node)
	for child: Node in node.get_children():
		found.append_array(_find_meshes(child))
	return found
