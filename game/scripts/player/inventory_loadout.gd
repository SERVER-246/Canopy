class_name InventoryLoadout
extends Node

## Locked Tactical Inventory System (Updated for Dev-Session 2 — Q6.1 & Q7.1):
## - 1 Primary weapon slot + 1 Sidearm/Tool slot + 6 Backpack slots.
## - Solo Mode (`Q7.1`): `Binoculars` ([B]) & `Sample Extractor` ([X]) sit on permanent belt utility hooks,
##   freeing all 6 Backpack slots!
## - Co-op Mode (`Q7.1`): `1-to-1` slot grid (`Binoculars` & `Sample Extractor` occupy real backpack slots).
## - Small identical consumables (`STACKABLE_ITEMS`) stack up to `3` per slot (firearms & key items never stack).
## - Portable Cryo-Case occupies Primary hands while carried; `carrying_bedroll` & `carrying_cooler_unit`
##   track contractor camp relocation (`Q6.1`).

const MAX_BACKPACK_SLOTS: int = 6
const MAX_STACK_PER_SLOT: int = 3
const CRACK_EMERGENCY_DURATION_SEC: float = 60.0

const STACKABLE_ITEMS: Array[String] = [
	"gauze", "splint", "stim_pack", "road_flare", "frag_grenade", "flashbang", "ice_pack", "acoustic_decoy"
]

var primary_weapon_id: String = "bolt_rifle"
var sidearm_weapon_id: String = "machete"
var belt_binoculars: bool = true
var belt_sample_extractor: bool = true
var backpack_items: Array[String] = ["gauze", "frag_grenade", "road_flare"]
var backpack_slot_counts: Array[int] = [1, 1, 1]

var ammo_in_mag: Dictionary = {"bolt_rifle": 5}
var reserve_ammo: Dictionary = {
	"bolt_rifle": 25, "flare_gun": 4, "pump_shotgun": 18, "suppressed_pistol": 36,
	"carbine_smg": 60, "marksman_rifle": 20, "auto_shotgun": 24, "thermal_rifle": 90, "wp_launcher": 6
}

var active_slot: String = "primary" ## primary | sidearm | cryo_case
var selected_throwable_id: String = ""
var carrying_cryo_case: bool = false
var carrying_bedroll: bool = false
var carrying_cooler_unit: bool = false
var cryo_case_vials: Dictionary = {} ## sample_number -> species_id
var cryo_case_cracked: bool = false
var cryo_case_crack_timer_sec: float = 0.0


func _ensure_slot_counts_synced() -> void:
	while backpack_slot_counts.size() < backpack_items.size():
		backpack_slot_counts.append(1)
	while backpack_slot_counts.size() > backpack_items.size():
		backpack_slot_counts.pop_back()


func is_coop_mode() -> bool:
	if is_inside_tree() and has_node("/root/SessionAuthority"):
		return bool(get_node("/root/SessionAuthority").is_coop_session())
	return false


## Switches cleanly between Solo Belt Hooks and Co-op 1-to-1 Backpack Slots (Locked Q7.1).
func sync_coop_slot_rules(force_coop: bool = false) -> void:
	_ensure_slot_counts_synced()
	var coop := force_coop or is_coop_mode()
	if coop:
		if belt_binoculars:
			belt_binoculars = false
			if not backpack_items.has("binoculars") and backpack_items.size() < MAX_BACKPACK_SLOTS:
				backpack_items.insert(0, "binoculars")
				backpack_slot_counts.insert(0, 1)
		if belt_sample_extractor:
			belt_sample_extractor = false
			if not backpack_items.has("sample_extractor") and backpack_items.size() < MAX_BACKPACK_SLOTS:
				backpack_items.insert(mini(1, backpack_items.size()), "sample_extractor")
				backpack_slot_counts.insert(mini(1, backpack_slot_counts.size()), 1)
	else:
		# Move Binoculars & Sample Extractor onto belt hooks in Solo to free all 6 Backpack slots!
		var b_idx := backpack_items.find("binoculars")
		if b_idx != -1:
			backpack_items.remove_at(b_idx)
			backpack_slot_counts.remove_at(b_idx)
		belt_binoculars = true
		var x_idx := backpack_items.find("sample_extractor")
		if x_idx != -1:
			backpack_items.remove_at(x_idx)
			backpack_slot_counts.remove_at(x_idx)
		belt_sample_extractor = true


func has_binoculars_available() -> bool:
	if is_coop_mode() or not belt_binoculars:
		return backpack_items.has("binoculars")
	return belt_binoculars


func has_extractor_available() -> bool:
	if is_coop_mode() or not belt_sample_extractor:
		return backpack_items.has("sample_extractor")
	return belt_sample_extractor


func is_item_stackable(item_id: String) -> bool:
	return STACKABLE_ITEMS.has(item_id)


func get_total_item_count(item_id: String) -> int:
	_ensure_slot_counts_synced()
	var total: int = 0
	for i: int in range(backpack_items.size()):
		if backpack_items[i] == item_id:
			total += backpack_slot_counts[i]
	return total


func get_formatted_backpack_slots() -> Array[String]:
	_ensure_slot_counts_synced()
	var out: Array[String] = []
	for i: int in range(backpack_items.size()):
		var cnt: int = backpack_slot_counts[i]
		out.append("%s x%d" % [backpack_items[i], cnt] if cnt > 1 else backpack_items[i])
	return out


func equip_slot(slot_name: String) -> bool:
	match slot_name:
		"primary":
			if carrying_cryo_case:
				return false
			if primary_weapon_id.is_empty():
				return false
			active_slot = "primary"
			return true
		"sidearm":
			if sidearm_weapon_id.is_empty():
				return false
			active_slot = "sidearm"
			return true
		"cryo_case":
			if not carrying_cryo_case:
				return false
			active_slot = "cryo_case"
			return true
	return false


func pickup_cryo_case(vials: Dictionary = {}) -> void:
	carrying_cryo_case = true
	for k: Variant in vials.keys():
		cryo_case_vials[int(k)] = str(vials[k])
	if active_slot == "primary":
		active_slot = "sidearm" if not sidearm_weapon_id.is_empty() else "cryo_case"
	_sync_carried_samples()


func put_down_cryo_case() -> Dictionary:
	carrying_cryo_case = false
	cryo_case_cracked = false
	cryo_case_crack_timer_sec = 0.0
	var carried := cryo_case_vials.duplicate(true)
	cryo_case_vials.clear()
	if active_slot == "cryo_case":
		active_slot = "primary" if not primary_weapon_id.is_empty() else "sidearm"
	_sync_carried_samples()
	return carried


func add_vial_to_cryo_case(sample_number: int, species_id: String) -> void:
	carrying_cryo_case = true
	cryo_case_vials[sample_number] = species_id
	if active_slot == "primary":
		active_slot = "sidearm" if not sidearm_weapon_id.is_empty() else "cryo_case"
	_sync_carried_samples()


func on_heavy_impact_while_carrying() -> bool:
	if not carrying_cryo_case or cryo_case_vials.is_empty():
		return false
	cryo_case_cracked = true
	cryo_case_crack_timer_sec = CRACK_EMERGENCY_DURATION_SEC
	if is_inside_tree() and has_node("/root/AudioDirector"):
		get_node("/root/AudioDirector").play_cue("cryo_crack_warning", Vector3.ZERO, 0.2)
	return true


func step_cryo_case(delta: float) -> bool:
	if not cryo_case_cracked or cryo_case_vials.is_empty():
		return false
	cryo_case_crack_timer_sec -= delta
	if cryo_case_crack_timer_sec <= 0.0:
		cryo_case_vials.clear()
		cryo_case_cracked = false
		cryo_case_crack_timer_sec = 0.0
		_sync_carried_samples()
		return true
	return false


func add_item_with_swap(item_id: String, mag_ammo: int = -1) -> Dictionary:
	_ensure_slot_counts_synced()
	var result := {"added": false, "replaced_item_id": "", "replaced_ammo": 0}
	var all := WeaponRegistry.build_all()
	var prof: WeaponProfile = all.get(item_id, null)
	if prof == null:
		return result

	if prof.slot_type == "primary":
		if not primary_weapon_id.is_empty() and primary_weapon_id != item_id:
			result["replaced_item_id"] = primary_weapon_id
			result["replaced_ammo"] = int(ammo_in_mag.get(primary_weapon_id, 0))
		primary_weapon_id = item_id
		ammo_in_mag[item_id] = prof.magazine_size if mag_ammo < 0 else mag_ammo
		result["added"] = true
		return result
	elif prof.slot_type == "sidearm":
		if not sidearm_weapon_id.is_empty() and sidearm_weapon_id != item_id:
			result["replaced_item_id"] = sidearm_weapon_id
			result["replaced_ammo"] = int(ammo_in_mag.get(sidearm_weapon_id, 0))
		sidearm_weapon_id = item_id
		if prof.magazine_size > 0:
			ammo_in_mag[item_id] = prof.magazine_size if mag_ammo < 0 else mag_ammo
		result["added"] = true
		return result
	else:
		# Belt-hook items in Solo go straight to belt hooks without eating a backpack slot!
		if not is_coop_mode():
			if item_id == "binoculars" and not belt_binoculars:
				belt_binoculars = true
				result["added"] = true
				return result
			if item_id == "sample_extractor" and not belt_sample_extractor:
				belt_sample_extractor = true
				result["added"] = true
				return result

		# Stack identical small consumables up to 3 per slot (never firearms or key items — Locked Q7.1!)
		if is_item_stackable(item_id):
			for idx: int in range(backpack_items.size()):
				if backpack_items[idx] == item_id and backpack_slot_counts[idx] < MAX_STACK_PER_SLOT:
					backpack_slot_counts[idx] += 1
					result["added"] = true
					return result

		if backpack_items.size() >= MAX_BACKPACK_SLOTS:
			return result
		backpack_items.append(item_id)
		backpack_slot_counts.append(1)
		result["added"] = true
		return result


func add_item(item_id: String, mag_ammo: int = -1) -> bool:
	return bool(add_item_with_swap(item_id, mag_ammo)["added"])


func has_blade() -> bool:
	return sidearm_weapon_id == "machete" or backpack_items.has("machete")


func refill_all_reserve_ammo() -> void:
	var all := WeaponRegistry.build_all()
	for w_id: String in [primary_weapon_id, sidearm_weapon_id]:
		if w_id.is_empty():
			continue
		var prof: WeaponProfile = all.get(w_id, null)
		if prof != null and prof.magazine_size > 0:
			reserve_ammo[w_id] = int(reserve_ammo.get(w_id, 0)) + prof.magazine_size * 3


func consume_backpack_item(item_id: String) -> bool:
	_ensure_slot_counts_synced()
	var idx := backpack_items.find(item_id)
	if idx == -1:
		return false
	if backpack_slot_counts[idx] > 1:
		backpack_slot_counts[idx] -= 1
	else:
		backpack_items.remove_at(idx)
		backpack_slot_counts.remove_at(idx)
	return true


func has_backpack_item(item_id: String) -> bool:
	return backpack_items.has(item_id)


const THROWABLE_PRIORITY_ORDER: Array[String] = [
	"road_flare", "frag_grenade", "flashbang", "acoustic_decoy", "bear_trap", "claymore"
]


func get_available_throwables() -> Array[String]:
	var found: Array[String] = []
	for tid: String in THROWABLE_PRIORITY_ORDER:
		if has_backpack_item(tid):
			found.append(tid)
	return found


func get_active_selected_throwable() -> String:
	var avail := get_available_throwables()
	if avail.is_empty():
		selected_throwable_id = ""
		return ""
	if not selected_throwable_id.is_empty() and avail.has(selected_throwable_id):
		return selected_throwable_id
	selected_throwable_id = avail[0]
	return selected_throwable_id


func cycle_selected_throwable(step: int = 1) -> String:
	var avail := get_available_throwables()
	if avail.is_empty():
		selected_throwable_id = ""
		return ""
	var cur_idx := avail.find(selected_throwable_id)
	if cur_idx == -1:
		selected_throwable_id = avail[0]
	else:
		var next_idx := posmod(cur_idx + step, avail.size())
		selected_throwable_id = avail[next_idx]
	return selected_throwable_id


func get_active_weapon_id() -> String:
	if active_slot == "primary" and not carrying_cryo_case:
		return primary_weapon_id
	if active_slot == "sidearm":
		return sidearm_weapon_id
	return ""


func drop_active_weapon() -> String:
	var dropped := get_active_weapon_id()
	if dropped.is_empty():
		return ""
	if active_slot == "primary":
		primary_weapon_id = ""
		active_slot = "sidearm"
	elif active_slot == "sidearm":
		sidearm_weapon_id = ""
	return dropped


## Used by Hybrid Chimp CQC Weapon-Wrestle (`Q3.7b`) when player fails `<10%` stamina struggle!
func disarm_primary_weapon() -> Dictionary:
	if primary_weapon_id.is_empty():
		return {"weapon_id": "", "ammo": 0}
	var wid := primary_weapon_id
	var mag := int(ammo_in_mag.get(wid, 0))
	primary_weapon_id = ""
	if active_slot == "primary":
		active_slot = "sidearm"
	return {"weapon_id": wid, "ammo": mag}


func collect_all_droppable_gear_on_death() -> Array[String]:
	_ensure_slot_counts_synced()
	var dropped: Array[String] = []
	if not primary_weapon_id.is_empty():
		dropped.append(primary_weapon_id)
		primary_weapon_id = ""
	if not sidearm_weapon_id.is_empty() and sidearm_weapon_id != "machete":
		dropped.append(sidearm_weapon_id)
		sidearm_weapon_id = "machete"
	for i: int in range(backpack_items.size()):
		var item_id: String = backpack_items[i]
		if item_id != "binoculars" and item_id != "sample_extractor":
			for _c: int in range(backpack_slot_counts[i]):
				dropped.append(item_id)
	if is_coop_mode():
		backpack_items = ["binoculars", "sample_extractor"]
		backpack_slot_counts = [1, 1]
	else:
		backpack_items.clear()
		backpack_slot_counts.clear()
		belt_binoculars = true
		belt_sample_extractor = true
	carrying_cryo_case = false
	carrying_bedroll = false
	carrying_cooler_unit = false
	cryo_case_vials.clear()
	cryo_case_cracked = false
	active_slot = "sidearm"
	_sync_carried_samples()
	return dropped


func _sync_carried_samples() -> void:
	if is_inside_tree() and has_node("/root/GameState"):
		get_node("/root/GameState").set_carried_samples(cryo_case_vials)


func to_dict() -> Dictionary:
	_ensure_slot_counts_synced()
	return {
		"primary_weapon_id": primary_weapon_id,
		"sidearm_weapon_id": sidearm_weapon_id,
		"belt_binoculars": belt_binoculars,
		"belt_sample_extractor": belt_sample_extractor,
		"backpack_items": backpack_items.duplicate(),
		"backpack_slot_counts": backpack_slot_counts.duplicate(),
		"ammo_in_mag": ammo_in_mag.duplicate(true),
		"reserve_ammo": reserve_ammo.duplicate(true),
		"active_slot": active_slot,
		"selected_throwable_id": selected_throwable_id,
		"carrying_cryo_case": carrying_cryo_case,
		"carrying_bedroll": carrying_bedroll,
		"carrying_cooler_unit": carrying_cooler_unit,
		"cryo_case_vials": cryo_case_vials.duplicate(true),
		"cryo_case_cracked": cryo_case_cracked,
		"cryo_case_crack_timer_sec": cryo_case_crack_timer_sec,
	}


func from_dict(data: Dictionary) -> void:
	primary_weapon_id = str(data.get("primary_weapon_id", "bolt_rifle"))
	sidearm_weapon_id = str(data.get("sidearm_weapon_id", "machete"))
	belt_binoculars = bool(data.get("belt_binoculars", true))
	belt_sample_extractor = bool(data.get("belt_sample_extractor", true))
	backpack_items.clear()
	var raw_bp: Variant = data.get("backpack_items", [])
	if raw_bp is Array:
		for item: Variant in raw_bp:
			backpack_items.append(str(item))
	backpack_slot_counts.clear()
	var raw_cnts: Variant = data.get("backpack_slot_counts", [])
	if raw_cnts is Array:
		for c: Variant in raw_cnts:
			backpack_slot_counts.append(maxi(1, int(c)))
	_ensure_slot_counts_synced()
	ammo_in_mag.clear()
	var raw_mag: Variant = data.get("ammo_in_mag", {})
	if raw_mag is Dictionary:
		for k: Variant in raw_mag.keys():
			ammo_in_mag[str(k)] = int(raw_mag[k])
	reserve_ammo.clear()
	var raw_res: Variant = data.get("reserve_ammo", {})
	if raw_res is Dictionary:
		for k: Variant in raw_res.keys():
			reserve_ammo[str(k)] = int(raw_res[k])
	active_slot = str(data.get("active_slot", "primary"))
	selected_throwable_id = str(data.get("selected_throwable_id", ""))
	carrying_cryo_case = bool(data.get("carrying_cryo_case", false))
	carrying_bedroll = bool(data.get("carrying_bedroll", false))
	carrying_cooler_unit = bool(data.get("carrying_cooler_unit", false))
	cryo_case_vials.clear()
	var raw_vials: Variant = data.get("cryo_case_vials", {})
	if raw_vials is Dictionary:
		for k: Variant in raw_vials.keys():
			cryo_case_vials[int(k)] = str(raw_vials[k])
	cryo_case_cracked = bool(data.get("cryo_case_cracked", false))
	cryo_case_crack_timer_sec = float(data.get("cryo_case_crack_timer_sec", 0.0))
	_sync_carried_samples()
