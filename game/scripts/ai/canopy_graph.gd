class_name CanopyGraph
extends Node3D

## Lightweight 3D Arboreal Canopy Highway (`AStar3D`) for Gibbons, Orangutans, and Chimps.
## Uses placed Marker3D tree-crown nodes instead of expensive volumetric 3D navmeshes.

var _astar: AStar3D = AStar3D.new()
var _node_positions: Dictionary = {} ## id (int) -> Vector3
var _next_id: int = 1


func _ready() -> void:
	rebuild_from_children()


func rebuild_from_children(auto_connect_radius: float = 16.0) -> int:
	_astar.clear()
	_node_positions.clear()
	_next_id = 1

	for child: Node in get_children():
		if child is Marker3D:
			add_canopy_point(child.global_position)

	if auto_connect_radius > 0.0:
		auto_connect_nearby(auto_connect_radius)
	return _node_positions.size()


func add_canopy_point(world_pos: Vector3) -> int:
	var id := _next_id
	_next_id += 1
	_astar.add_point(id, world_pos)
	_node_positions[id] = world_pos
	return id


func connect_points(id_a: int, id_b: int) -> void:
	if _astar.has_point(id_a) and _astar.has_point(id_b) and id_a != id_b:
		_astar.connect_points(id_a, id_b, true)


func auto_connect_nearby(max_dist: float = 16.0) -> void:
	var ids: Array = _node_positions.keys()
	for i: int in range(ids.size()):
		for j: int in range(i + 1, ids.size()):
			var a: int = int(ids[i])
			var b: int = int(ids[j])
			if _node_positions[a].distance_to(_node_positions[b]) <= max_dist:
				_astar.connect_points(a, b, true)


func find_nearest_point_id(world_pos: Vector3) -> int:
	if _node_positions.is_empty():
		return -1
	return _astar.get_closest_point(world_pos)


func find_nearest_point_within(world_pos: Vector3, max_horiz_dist: float) -> Dictionary:
	if _node_positions.is_empty() or max_horiz_dist < 0.0:
		return {}
	var best_id: int = -1
	var best_pos: Vector3 = Vector3.ZERO
	var best_dist: float = max_horiz_dist
	for raw_id: Variant in _node_positions.keys():
		var id: int = int(raw_id)
		var pos: Vector3 = _node_positions[id]
		var d := Vector2(pos.x - world_pos.x, pos.z - world_pos.z).length()
		if d <= best_dist:
			best_dist = d
			best_id = id
			best_pos = pos
	if best_id == -1:
		return {}
	return {"id": best_id, "pos": best_pos, "dist": best_dist}


func has_support_near(world_pos: Vector3, max_xz: float = 2.5) -> bool:
	return not find_nearest_point_within(world_pos, max_xz).is_empty()


func get_canopy_path(from_pos: Vector3, to_pos: Vector3) -> PackedVector3Array:
	if _node_positions.is_empty():
		return PackedVector3Array()
	var start_id := find_nearest_point_id(from_pos)
	var end_id := find_nearest_point_id(to_pos)
	if start_id == -1 or end_id == -1:
		return PackedVector3Array()
	return _astar.get_point_path(start_id, end_id)
