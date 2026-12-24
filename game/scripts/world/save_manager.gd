class_name SaveManager
extends RefCounted

## Atomic JSON Save/Load for CANOPY (Schema v2: GameState + IslandBlackboard + Live World State).

const DEFAULT_SAVE_PATH := "user://canopy_save.json"


static func save_campaign(game_state: Node, blackboard: Node, path: String = DEFAULT_SAVE_PATH) -> bool:
	var runtime_world: Dictionary = {}
	if game_state != null and game_state.is_inside_tree():
		var tree := game_state.get_tree()
		var players := tree.get_nodes_in_group("player")
		if not players.is_empty() and players[0] is Node3D:
			var p: Node3D = players[0] as Node3D
			if game_state.has_method("capture_player_state"):
				game_state.capture_player_state(p)
			runtime_world["player_world_pos"] = [p.global_position.x, p.global_position.y, p.global_position.z]
			runtime_world["player_yaw"] = p.rotation.y
			var head_node := p.get("head") as Node3D if "head" in p else null
			if head_node != null:
				runtime_world["player_head_pitch"] = head_node.rotation.x
		if game_state != null:
			if "optics_upgraded" in game_state:
				runtime_world["optics_upgraded"] = bool(game_state.optics_upgraded)
			if "suppressor_upgraded" in game_state:
				runtime_world["suppressor_upgraded"] = bool(game_state.suppressor_upgraded)
			if "nv_battery_upgraded" in game_state:
				runtime_world["nv_battery_upgraded"] = bool(game_state.nv_battery_upgraded)
		for camp: Node in tree.get_nodes_in_group("forward_camp"):
			if "tent_hp" in camp:
				runtime_world["camp_hp"] = float(camp.tent_hp)
			if "tent_reinforced_level" in camp:
				runtime_world["tent_reinforced_level"] = int(camp.tent_reinforced_level)
			if "floodlights_intact" in camp:
				runtime_world["floodlights_intact"] = bool(camp.floodlights_intact)
			var gen: Node = camp.get("generator") if "generator" in camp else null
			if gen != null:
				if "fuel_sec" in gen:
					runtime_world["generator_fuel_sec"] = float(gen.fuel_sec)
				if "is_running" in gen:
					runtime_world["generator_running"] = bool(gen.is_running)
			var bed: Node = camp.get("bedroll") if "bedroll" in camp else null
			if bed != null and "is_installed" in bed:
				runtime_world["bedroll_installed"] = bool(bed.is_installed)
			var clr: Node = camp.get("cryo_cooler") if "cryo_cooler" in camp else null
			if clr != null and "is_installed" in clr:
				runtime_world["cooler_installed"] = bool(clr.is_installed)
			break
		for wdir: Node in tree.get_nodes_in_group("wildlife_director"):
			if "biome_living_pool" in wdir:
				var pool_out: Dictionary = {}
				for k: Variant in (wdir.biome_living_pool as Dictionary).keys():
					pool_out[str(k)] = int(wdir.biome_living_pool[k])
				runtime_world["biome_living_pool"] = pool_out
			break

	var payload := {
		"version": 2,
		"game_state": game_state.to_dict(),
		"island_blackboard": blackboard.to_dict(),
		"runtime_world": runtime_world,
	}
	var json_str := JSON.stringify(payload, "\t")
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(json_str)
	f.close()
	return true


static func load_campaign(game_state: Node, blackboard: Node, path: String = DEFAULT_SAVE_PATH) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return false
	var raw := f.get_as_text()
	f.close()

	var parsed: Variant = JSON.parse_string(raw)
	if not (parsed is Dictionary):
		return false
	if parsed.has("game_state") and parsed["game_state"] is Dictionary:
		game_state.from_dict(parsed["game_state"])
	if parsed.has("island_blackboard") and parsed["island_blackboard"] is Dictionary:
		blackboard.from_dict(parsed["island_blackboard"])
	var rw: Variant = parsed.get("runtime_world", {})
	if rw is Dictionary and game_state != null and game_state.is_inside_tree():
		_apply_runtime_world_dict(game_state.get_tree(), rw)
	return true


static func apply_runtime_world_to_scene(tree: SceneTree, path: String = DEFAULT_SAVE_PATH) -> bool:
	if tree == null or not FileAccess.file_exists(path):
		return false
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return false
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if not (parsed is Dictionary):
		return false
	var rw: Variant = parsed.get("runtime_world", {})
	if rw is Dictionary:
		_apply_runtime_world_dict(tree, rw)
		return true
	return false


static func _apply_runtime_world_dict(tree: SceneTree, rw: Dictionary) -> void:
	var gs: Node = tree.root.get_node_or_null("GameState") if tree != null and tree.root != null else null
	if gs != null:
		if rw.has("optics_upgraded") and "optics_upgraded" in gs:
			gs.optics_upgraded = bool(rw["optics_upgraded"])
		if rw.has("suppressor_upgraded") and "suppressor_upgraded" in gs:
			gs.suppressor_upgraded = bool(rw["suppressor_upgraded"])
		if rw.has("nv_battery_upgraded") and "nv_battery_upgraded" in gs:
			gs.nv_battery_upgraded = bool(rw["nv_battery_upgraded"])
	var p_arr: Variant = rw.get("player_world_pos", [])
	if p_arr is Array and p_arr.size() >= 3:
		for p: Node in tree.get_nodes_in_group("player"):
			if p is Node3D:
				(p as Node3D).global_position = Vector3(float(p_arr[0]), float(p_arr[1]), float(p_arr[2]))
				if rw.has("player_yaw"):
					(p as Node3D).rotation.y = float(rw["player_yaw"])
				var head_node := p.get("head") as Node3D if "head" in p else null
				if head_node != null and rw.has("player_head_pitch"):
					head_node.rotation.x = float(rw["player_head_pitch"])
	for camp: Node in tree.get_nodes_in_group("forward_camp"):
		if rw.has("camp_hp") and "tent_hp" in camp:
			camp.tent_hp = float(rw["camp_hp"])
		if rw.has("tent_reinforced_level") and "tent_reinforced_level" in camp:
			camp.tent_reinforced_level = int(rw["tent_reinforced_level"])
			if camp.tent_reinforced_level >= 2 and camp.has_method("_apply_tent_tier2_armor_visuals"):
				camp.call("_apply_tent_tier2_armor_visuals")
		if rw.has("floodlights_intact") and "floodlights_intact" in camp:
			camp.floodlights_intact = bool(rw["floodlights_intact"])
		var gen: Node = camp.get("generator") if "generator" in camp else null
		if gen != null:
			if rw.has("generator_fuel_sec") and "fuel_sec" in gen:
				gen.fuel_sec = float(rw["generator_fuel_sec"])
			elif rw.has("generator_fuel") and "fuel_sec" in gen:
				gen.fuel_sec = float(rw["generator_fuel"])
			if rw.has("generator_running") and "is_running" in gen:
				gen.is_running = bool(rw["generator_running"])
		var bed: Node = camp.get("bedroll") if "bedroll" in camp else null
		if bed != null and rw.has("bedroll_installed") and bed.has_method("set_installed"):
			bed.set_installed(bool(rw["bedroll_installed"]))
		var clr: Node = camp.get("cryo_cooler") if "cryo_cooler" in camp else null
		if clr != null and rw.has("cooler_installed") and clr.has_method("set_installed"):
			clr.set_installed(bool(rw["cooler_installed"]))
	for wdir: Node in tree.get_nodes_in_group("wildlife_director"):
		if rw.has("biome_living_pool") and rw["biome_living_pool"] is Dictionary and "biome_living_pool" in wdir:
			for k: Variant in (rw["biome_living_pool"] as Dictionary).keys():
				var ks := str(k)
				if ks.is_valid_int():
					wdir.biome_living_pool[ks.to_int()] = int(rw["biome_living_pool"][k])
				else:
					wdir.biome_living_pool[ks] = int(rw["biome_living_pool"][k])
