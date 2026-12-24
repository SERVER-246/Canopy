class_name SpatialHazardGrid
extends RefCounted

## Anti-Spam 5m x 5m Spatial Hazard Clustering Grid.
## Prevents CPU/AI overload when players dump dozens or thousands of traps/flares/items
## in a single chokepoint by merging them into ONE O(1) hazard cell.

const CELL_SIZE: float = 5.0
const MAX_DANGER_SCORE: float = 1.0
const HAZARD_DECAY_PER_SEC: float = 0.004 # Slowly cools down over ~4 minutes if quiet

## Vector2i -> {danger: float, trap_count: int, flare_count: int, noise_level: float, last_update_sec: float}
var cells: Dictionary = {}


static func world_to_cell(world_pos: Vector3) -> Vector2i:
	return Vector2i(floori(world_pos.x / CELL_SIZE), floori(world_pos.z / CELL_SIZE))


func register_hazard(
	world_pos: Vector3,
	hazard_type: String,
	severity: float,
	current_time_sec: float
) -> Vector2i:
	var cell_key := world_to_cell(world_pos)
	if not cells.has(cell_key):
		cells[cell_key] = {
			"danger": 0.0,
			"trap_count": 0,
			"flare_count": 0,
			"noise_level": 0.0,
			"last_update_sec": current_time_sec,
		}

	var cell: Dictionary = cells[cell_key]
	cell["danger"] = clampf(float(cell["danger"]) + clampf(severity, 0.0, 1.0), 0.0, MAX_DANGER_SCORE)
	cell["last_update_sec"] = current_time_sec

	match hazard_type:
		"trap":
			cell["trap_count"] = int(cell["trap_count"]) + 1
		"flare", "fire":
			cell["flare_count"] = int(cell["flare_count"]) + 1
		"noise", "gunshot", "explosion":
			cell["noise_level"] = clampf(float(cell["noise_level"]) + severity, 0.0, 1.0)
	return cell_key


func get_cell_danger(world_pos: Vector3) -> float:
	var cell_key := world_to_cell(world_pos)
	if not cells.has(cell_key):
		return 0.0
	return float(cells[cell_key]["danger"])


func get_cell_info(cell_key: Vector2i) -> Dictionary:
	return cells.get(cell_key, {})


func get_area_max_danger(world_pos: Vector3, radius_cells: int = 1) -> float:
	var center := world_to_cell(world_pos)
	var max_d: float = 0.0
	for dx: int in range(-radius_cells, radius_cells + 1):
		for dz: int in range(-radius_cells, radius_cells + 1):
			var k := Vector2i(center.x + dx, center.y + dz)
			if cells.has(k):
				max_d = maxf(max_d, float(cells[k]["danger"]))
	return max_d


func decay_all(delta_sec: float) -> void:
	if delta_sec <= 0.0:
		return
	var remove_keys: Array[Vector2i] = []
	for key: Vector2i in cells.keys():
		var cell: Dictionary = cells[key]
		var new_danger: float = float(cell["danger"]) - HAZARD_DECAY_PER_SEC * delta_sec
		var new_noise: float = maxf(0.0, float(cell["noise_level"]) - HAZARD_DECAY_PER_SEC * 3.0 * delta_sec)
		cell["noise_level"] = new_noise
		if new_danger <= 0.01 and new_noise <= 0.01:
			remove_keys.append(key)
		else:
			cell["danger"] = maxf(0.0, new_danger)
	for key: Vector2i in remove_keys:
		cells.erase(key)


func get_active_cell_count() -> int:
	return cells.size()


func clear() -> void:
	cells.clear()
