class_name AnimationAdapter
extends Node

## Swappable Presentation Bridge between gameplay/AI state and Blender `.glb` rigs (or ProceduralPrimateRig).
## - When a `.glb` model with `AnimationPlayer` is dropped into `VisualAnchor`, real clips play automatically.
## - Otherwise, smoothly drives `ProceduralPrimateRig` limb gait, chest-beating, foraging, and climbing!

var current_action: String = "idle_forage"
var visual_anchor: Node3D = null
var _anim_player: AnimationPlayer = null
var _proc_rig: ProceduralPrimateRig = null


func bind_visual_anchor(anchor: Node3D) -> void:
	visual_anchor = anchor
	_anim_player = _find_animation_player(anchor)
	_proc_rig = _find_proc_rig(anchor)


func play_action(action_name: String) -> void:
	if current_action == action_name:
		return
	current_action = action_name
	if _anim_player != null and _anim_player.has_animation(action_name):
		_anim_player.play(action_name)


func _process(delta: float) -> void:
	if _anim_player == null and _proc_rig != null and not DisplayServer.get_name().to_lower().contains("headless"):
		_proc_rig.animate_procedural(current_action, delta)


func _find_proc_rig(root_node: Node) -> ProceduralPrimateRig:
	if root_node == null:
		return null
	if root_node is ProceduralPrimateRig:
		return root_node as ProceduralPrimateRig
	for child: Node in root_node.get_children():
		var found := _find_proc_rig(child)
		if found != null:
			return found
	return null


func _find_animation_player(root_node: Node) -> AnimationPlayer:
	if root_node == null:
		return null
	if root_node is AnimationPlayer:
		return root_node
	for child: Node in root_node.get_children():
		var found := _find_animation_player(child)
		if found != null:
			return found
	return null
