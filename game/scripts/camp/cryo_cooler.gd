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
var _vial_meshes: Array[MeshInstance3D] = []
var _vial_mats: Array[StandardMaterial3D] = []
var _vial_flicker_clock: float = 0.0


func build_physical_vial_bay() -> void:
	## Immersion #4: 10 physical glass sample vial tubes (2x5 rack) glowing cyan 1-by-1, flickering amber <15% fuel, or cracked if smashed!
	if not _vial_meshes.is_empty():
		return
	var bay_root := Node3D.new()
	bay_root.name = "PhysicalSampleVialBay"
	add_child(bay_root)
	for i: int in range(10):
		var col_idx: int = i % 5
		var row_idx: int = int(i / 5)
		var vx: float = -0.34 + float(col_idx) * 0.17
		var vz: float = -0.10 + float(row_idx) * 0.18
		var vmi := MeshInstance3D.new()
		var vcyl := CylinderMesh.new()
		vcyl.top_radius = 0.032
		vcyl.bottom_radius = 0.032
		vcyl.height = 0.21
		vcyl.radial_segments = 10
		var vmat := StandardMaterial3D.new()
		vmat.albedo_color = Color(0.08, 0.12, 0.14, 0.85)
		vmat.roughness = 0.14
		vmat.metallic = 0.25
		vmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		vcyl.material = vmat
		vmi.mesh = vcyl
		vmi.position = Vector3(vx, 0.72, vz)
		bay_root.add_child(vmi)
		_vial_meshes.append(vmi)
		_vial_mats.append(vmat)
	_sync_physical_vials(0.0)


func _sync_physical_vials(delta: float) -> void:
	if _vial_mats.is_empty():
		return
	_vial_flicker_clock += delta
	var stored_count := GameState.stored_samples.size()
	var powered := is_powered()
	var low_fuel := (generator_ref != null and (generator_ref.fuel_sec / maxf(1.0, CampGenerator.MAX_FUEL_SEC)) < 0.15)
	var flicker := 0.55 + 0.45 * sin(_vial_flicker_clock * 15.0)

	for i: int in range(_vial_mats.size()):
		var vm := _vial_mats[i]
		var vmi := _vial_meshes[i]
		if is_smashed:
			vmi.rotation_degrees.z = 24.0 if (i % 2 == 0) else -28.0
			vm.albedo_color = Color(0.24, 0.08, 0.08, 0.72)
			vm.emission_enabled = false
		else:
			vmi.rotation_degrees.z = 0.0
			if i < stored_count:
				vm.emission_enabled = true
				if powered and not low_fuel:
					# Locked Visor Cyan #4ADBC8
					vm.albedo_color = Color(0.29, 0.86, 0.78, 0.94)
					vm.emission = Color(0.29, 0.86, 0.78)
					vm.emission_energy_multiplier = 2.4
				else:
					# Low-fuel / unpowered Threat Amber #E59A2B warning flicker!
					vm.albedo_color = Color(0.90, 0.60, 0.17, 0.92)
					vm.emission = Color(0.90, 0.60, 0.17)
					vm.emission_energy_multiplier = 1.8 * flicker
			else:
				vm.albedo_color = Color(0.08, 0.12, 0.14, 0.68)
				vm.emission_enabled = false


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
	_sync_physical_vials(delta)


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
