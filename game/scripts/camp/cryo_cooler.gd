class_name CryoCooler
extends StaticBody3D

## Forward Camp Cryo-Cooler holding up to 10 Alpha Neural Sample vials.
## - Generator ON -> Vials stay frozen (0 spoilage).
## - Generator OFF -> 9-minute (540s) spoilage countdown unless Ice Pack adds silent chill buffer.
## - Smashed by raiding primates -> shatters up to 4 vials & promotes +1/+2 replacement Alphas!

const UNPOWERED_SPOILAGE_SEC: float = 540.0
const ICE_PACK_BUFFER_SEC: float = 180.0
const MAX_HP: float = 150.0

var hp: float = MAX_HP
var is_smashed: bool = false
var is_installed: bool = true
var spoilage_remaining_sec: float = UNPOWERED_SPOILAGE_SEC
var ice_pack_buffer_sec: float = 0.0
var _deposit_lock_sec: float = 0.0
var generator_ref: CampGenerator = null
var _last_emitted_power_mode: int = -1
var _last_emitted_spoil_sec: int = -1
var _last_emitted_count: int = -1
var _spoil_warned: bool = false


func set_installed(installed: bool) -> void:
	is_installed = installed
	for c: Node in get_children():
		if c is Node3D and not (c is CollisionShape3D):
			(c as Node3D).visible = installed
	if has_node("/root/GameState"):
		get_node("/root/GameState").cooler_installed = installed


func _ready() -> void:
	add_to_group("camp_structures")
	add_to_group("cryo_cooler")


func _physics_process(delta: float) -> void:
	if _deposit_lock_sec > 0.0:
		_deposit_lock_sec = maxf(0.0, _deposit_lock_sec - delta)
	step_cooler(delta)


func is_powered() -> bool:
	return (not is_smashed) and generator_ref != null and generator_ref.is_running and (not generator_ref.is_broken)


func apply_ice_pack() -> void:
	ice_pack_buffer_sec += ICE_PACK_BUFFER_SEC


func step_cooler(delta: float) -> bool:
	## Returns true if unpowered samples spoiled completely on this tick.
	var stored_count := GameState.stored_samples.size()
	if stored_count == 0 or is_smashed:
		if _last_emitted_count != stored_count and _last_emitted_count != -1:
			_last_emitted_count = stored_count
			EventBus.cryo_vial_state_changed.emit(stored_count, spoilage_remaining_sec, is_powered())
		return false

	if is_powered():
		spoilage_remaining_sec = minf(UNPOWERED_SPOILAGE_SEC, spoilage_remaining_sec + delta * 2.0)
		_spoil_warned = false
		var spoil_int := int(ceil(spoilage_remaining_sec))
		if _last_emitted_power_mode != 1 or _last_emitted_count != stored_count:
			_last_emitted_power_mode = 1
			_last_emitted_count = stored_count
			_last_emitted_spoil_sec = spoil_int
			EventBus.cryo_vial_state_changed.emit(stored_count, spoilage_remaining_sec, true)
		return false

	if ice_pack_buffer_sec > 0.0:
		ice_pack_buffer_sec = maxf(0.0, ice_pack_buffer_sec - delta)
		var ice_int := int(ceil(ice_pack_buffer_sec))
		if _last_emitted_power_mode != 2 or _last_emitted_count != stored_count or ice_int != _last_emitted_spoil_sec:
			_last_emitted_power_mode = 2
			_last_emitted_count = stored_count
			_last_emitted_spoil_sec = ice_int
			EventBus.cryo_vial_state_changed.emit(stored_count, spoilage_remaining_sec, false)
		return false

	spoilage_remaining_sec = maxf(0.0, spoilage_remaining_sec - delta)
	if stored_count > 0 and spoilage_remaining_sec < 180.0 and not _spoil_warned:
		_spoil_warned = true
		EventBus.radio_voice_line.emit("SYSTEM", "URGENT: Forward Camp Cryo-Cooler unpowered — %d stored sample(s) spoil in %.0fs!" % [stored_count, spoilage_remaining_sec], 5.5)

	var spoil_sec_int := int(ceil(spoilage_remaining_sec))
	if _last_emitted_power_mode != 0 or _last_emitted_count != stored_count or spoil_sec_int != _last_emitted_spoil_sec or spoilage_remaining_sec <= 0.0:
		_last_emitted_power_mode = 0
		_last_emitted_count = stored_count
		_last_emitted_spoil_sec = spoil_sec_int
		EventBus.cryo_vial_state_changed.emit(stored_count, spoilage_remaining_sec, false)

	if spoilage_remaining_sec <= 0.0:
		GameState.shatter_stored_samples(stored_count, IslandBlackboard)
		spoilage_remaining_sec = UNPOWERED_SPOILAGE_SEC
		_spoil_warned = false
		_last_emitted_count = GameState.stored_samples.size()
		EventBus.cryo_vial_state_changed.emit(_last_emitted_count, spoilage_remaining_sec, false)
		return true
	return false


func receive_siege_damage(amount: float) -> Array[String]:
	if is_smashed:
		return []
	hp = maxf(0.0, hp - amount)
	if hp <= 0.0:
		is_smashed = true
		return GameState.shatter_stored_samples(4, IslandBlackboard)
	return []


func repair() -> void:
	is_smashed = false
	hp = MAX_HP
	spoilage_remaining_sec = UNPOWERED_SPOILAGE_SEC
	_spoil_warned = false
	EventBus.cryo_vial_state_changed.emit(GameState.stored_samples.size(), spoilage_remaining_sec, is_powered())


func interact(player: Node) -> void:
	if not is_installed:
		if player != null and "loadout" in player and (player.loadout.carrying_cooler_unit or player.loadout.carrying_cryo_case):
			player.loadout.carrying_cooler_unit = false
			set_installed(true)
			if player.loadout.carrying_cryo_case and not player.loadout.cryo_case_vials.is_empty():
				var dep_vials: Dictionary = player.loadout.put_down_cryo_case()
				for s_num: Variant in dep_vials.keys():
					GameState.store_sample(int(s_num), str(dep_vials[s_num]))
			EventBus.cryo_vial_state_changed.emit(GameState.stored_samples.size(), spoilage_remaining_sec, is_powered())
			EventBus.radio_voice_line.emit("SYSTEM", "Cryo-Cooler installed & connected at Forward Camp!", 3.5)
		else:
			EventBus.radio_voice_line.emit("SYSTEM", "Cryo-Cooler unit was left behind at your previous Clearing! Hike back to pack & retrieve it.", 4.0)
		return

	if is_smashed:
		if player.loadout.consume_backpack_item("repair_kit"):
			repair()
		return

	# Deposit carried Portable Cryo-Case vials safely into camp Cryo-Cooler
	if player.loadout.carrying_cryo_case and not player.loadout.cryo_case_vials.is_empty():
		var vials: Dictionary = player.loadout.put_down_cryo_case()
		player.loadout.carrying_cooler_unit = false
		for sample_num: Variant in vials.keys():
			GameState.store_sample(int(sample_num), str(vials[sample_num]))
		_deposit_lock_sec = 1.6
		if has_node("/root/AudioDirector"):
			get_node("/root/AudioDirector").play_cue("camp_relocate", global_position, 0.45)
		EventBus.cryo_vial_state_changed.emit(GameState.stored_samples.size(), spoilage_remaining_sec, is_powered())
		EventBus.radio_voice_line.emit("SYSTEM", "Alpha Neural Sample(s) locked into powered Cryo-Cooler!", 3.2)
		return

	# Apply silent Ice Pack buffer if generator is off
	if not is_powered() and player.loadout.consume_backpack_item("ice_pack"):
		apply_ice_pack()
		return

	# Pack vials (or empty Cryo-Cooler unit for camp move — Locked Q6.1!) into Portable Cryo-Case
	if _deposit_lock_sec > 0.0:
		return
	if not player.loadout.carrying_cryo_case:
		if not GameState.stored_samples.is_empty():
			var moved_vials := GameState.stored_samples.duplicate(true)
			GameState.stored_samples.clear()
			player.loadout.pickup_cryo_case(moved_vials)
			player.loadout.carrying_cooler_unit = true
			set_installed(false)
			EventBus.cryo_vial_state_changed.emit(0, spoilage_remaining_sec, is_powered())
		elif not player.loadout.carrying_cooler_unit:
			player.loadout.carrying_cooler_unit = true
			set_installed(false)
			EventBus.radio_voice_line.emit("SYSTEM", "Cryo-Cooler unit packed onto harness for camp relocation!", 3.5)


func get_interact_prompt() -> String:
	if not is_installed:
		return "[E] Install Packed Cryo-Cooler Unit at Camp"
	if is_smashed:
		return "[E] Repair Smashed Cryo-Cooler (Requires Repair Kit)"
	var count := GameState.stored_samples.size()
	var power_txt := "POWERED" if is_powered() else ("ICE BUFFER %.0fs" % ice_pack_buffer_sec if ice_pack_buffer_sec > 0.0 else "SPOIL %.0fs" % spoilage_remaining_sec)
	return "[E] Cryo-Cooler [%d/10 Vials | %s] — Deposit / Pack Unit / Ice" % [count, power_txt]
