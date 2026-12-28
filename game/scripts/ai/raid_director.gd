class_name RaidDirector
extends Node

## Coordinates Silent Raids and the Locked A9 Sample 9 High-Stakes Night Siege:
## - Sample 9 Siege Phase 1 (0s..180s): Survive 3 minutes of periodic regular raider waves.
## - Sample 9 Siege Phase 2 (180s+): Two Raid Captains spawn (Chimp Captain + Lowland Gorilla Captain).
## - Regular raider spawns continue until ALL Raid Captains are eliminated -> halts spawns & unlocks Sector 5!

const SILENT_RAID_HEAT_THRESHOLD: float = 22.0
const SILENT_RAID_PLAYER_AWAY_DIST_M: float = 35.0
const SILENT_RAID_COOLDOWN_SEC: float = 90.0
const OUTPOST_RAID_COOLDOWN_SEC: float = 62.0
const OUTPOST_CLEARINGS: Array[int] = [6, 7]

const SIEGE_CAPTAIN_UNLOCK_SEC: float = 180.0 # 3 minutes survival before Raid Captains appear!
const SIEGE_RAIDER_INTERVAL_SEC: float = 28.0
const SIEGE_MAX_CONCURRENT_RAIDERS: int = 6

var camp_ref: ForwardCamp = null
var canopy_graph_ref: CanopyGraph = null
var _raid_cooldown: float = 75.0
var _calm_recovery_timer: float = 0.0

# Sample 9 Siege Runtime State
var siege_elapsed_sec: float = 0.0
var siege_captains_spawned: bool = false
var _siege_spawn_timer: float = 0.0
var _siege_raiders: Array[PrimateAgent] = []
var _siege_captains: Array[PrimateAgent] = []


func _ready() -> void:
	EventBus.sample_9_siege_triggered.connect(_on_sample_9_siege_triggered)


func _physics_process(delta: float) -> void:
	step_director(delta)


func step_director(delta: float) -> void:
	if camp_ref == null:
		return

	if GameState.sample_9_siege_active:
		_calm_recovery_timer = 0.0
		step_sample_9_siege(delta)
		return

	# O4: Automatically restore camp_perimeter_calm after 15s with 0 hostile/raiding apes within 55m
	if not GameState.camp_perimeter_calm:
		var threat_near := false
		if is_inside_tree():
			for n: Node in get_tree().get_nodes_in_group("primates"):
				if n is PrimateAgent:
					var ape: PrimateAgent = n
					if ape.state != PrimateAgent.AIState.DEAD and not ape.is_passive_wounded:
						if ape.state in [PrimateAgent.AIState.COMBAT_TACTICAL, PrimateAgent.AIState.SILENT_RAID_CAMP]:
							if ape.global_position.distance_to(camp_ref.global_position) <= 55.0:
								threat_near = true
								break
		if threat_near:
			_calm_recovery_timer = 0.0
		else:
			_calm_recovery_timer += delta
			if _calm_recovery_timer >= 15.0:
				_calm_recovery_timer = 0.0
				GameState.set_camp_perimeter_calm(true)
	else:
		_calm_recovery_timer = 0.0

	# Realistic Escalation: Wild apes NEVER launch unprovoked camp raids before first blood OR when Cryo-Cooler has 0 samples!
	if not GameState.first_blood_drawn or GameState.stored_samples.is_empty():
		return

	_raid_cooldown = maxf(0.0, _raid_cooldown - delta)
	if _raid_cooldown > 0.0:
		return

	var player := _find_player()
	if player == null:
		return

	var dist_from_camp := player.global_position.distance_to(camp_ref.global_position)
	var heat := IslandBlackboard.base_heat
	var is_outpost := GameState.active_camp_clearing in OUTPOST_CLEARINGS
	var effective_threshold := SILENT_RAID_HEAT_THRESHOLD * (0.7 if GameState.is_night() else 1.0) * (0.78 if is_outpost else 1.0)

	if (dist_from_camp >= SILENT_RAID_PLAYER_AWAY_DIST_M or is_outpost) and heat >= effective_threshold:
		launch_silent_raid()


func launch_silent_raid() -> Array[PrimateAgent]:
	var is_outpost := GameState.active_camp_clearing in OUTPOST_CLEARINGS
	_raid_cooldown = OUTPOST_RAID_COOLDOWN_SEC if is_outpost else SILENT_RAID_COOLDOWN_SEC
	GameState.set_camp_perimeter_calm(false)
	var raiders: Array[PrimateAgent] = []
	var max_raiders := 4 if is_outpost else 3

	# Fixes Flaw A1 ("Monkey Radio"): ONLY local provoked/courier-alerted apes within 145m of Forward Camp
	# can raid! C6/C7 offshore/karst outposts draw slightly tougher & more frequent anti-cheese raids (Decision #2).
	var is_open_island := is_inside_tree() and get_tree().current_scene is PelagusIslandBuilder
	for node: Node in get_tree().get_nodes_in_group("primates"):
		if node is PrimateAgent:
			var ape: PrimateAgent = node
			if ape.state != PrimateAgent.AIState.PATROL_NATURAL or ape.is_passive_wounded or ape.is_alpha:
				continue
			if ape.global_position.distance_to(camp_ref.global_position) > (185.0 if is_outpost else 145.0):
				continue
			if is_open_island and not IslandBlackboard.is_species_provoked_at(ape.species_id, ape.global_position) and not ape.alerted_by_courier:
				continue
			ape.begin_silent_camp_raid(camp_ref)
			if is_outpost and raiders.is_empty():
				# One veteran flanker per outpost raid — tense and tough, never impossible!
				ape.max_hp *= 1.22
				ape.current_hp = minf(ape.max_hp, ape.current_hp * 1.22)
			raiders.append(ape)
			if raiders.size() >= max_raiders:
				break

	EventBus.silent_raid_started.emit(GameState.current_sector, raiders)
	return raiders


func _on_sample_9_siege_triggered(_sector: int) -> void:
	start_sample_9_siege()


func start_sample_9_siege() -> void:
	siege_elapsed_sec = 0.0
	siege_captains_spawned = false
	_siege_spawn_timer = 0.0
	_siege_raiders.clear()
	_siege_captains.clear()
	EventBus.radio_voice_line.emit(
		"VOICE",
		"ALERT: Massive coalition moving on Forward Camp! Hold out for 3 minutes until the Raid Captains expose themselves, then take out the Captains!",
		7.5
	)
	spawn_regular_siege_raiders(3)


func step_sample_9_siege(delta: float) -> void:
	if not GameState.sample_9_siege_active:
		return
	siege_elapsed_sec += delta

	var alive_raiders := _count_alive(_siege_raiders)
	var alive_captains := _count_alive(_siege_captains)

	# At 3:00 (180s), spawn the 2 Raid Captains!
	if not siege_captains_spawned and siege_elapsed_sec >= SIEGE_CAPTAIN_UNLOCK_SEC:
		spawn_raid_captains()
		alive_captains = _count_alive(_siege_captains)

	# Win Condition (Locked A9): Eliminating ALL Raid Captains halts spawns & completes Siege!
	if siege_captains_spawned and alive_captains == 0:
		GameState.complete_sample_9_siege()
		EventBus.sample_9_siege_status_changed.emit(siege_elapsed_sec, true, 0, alive_raiders)
		EventBus.radio_voice_line.emit(
			"VOICE",
			"Both Raid Captains down! The coalition is breaking—raider waves halted. Ascend to Sector 5 Caldera for Sample #10!",
			7.0
		)
		return

	# Keep spawning regular raiders periodically until all Raid Captains are eliminated!
	_siege_spawn_timer += delta
	if _siege_spawn_timer >= SIEGE_RAIDER_INTERVAL_SEC and alive_raiders < SIEGE_MAX_CONCURRENT_RAIDERS:
		_siege_spawn_timer = 0.0
		var slots_left := maxi(0, SIEGE_MAX_CONCURRENT_RAIDERS - alive_raiders)
		spawn_regular_siege_raiders(mini(2, slots_left))
		alive_raiders = _count_alive(_siege_raiders)

	EventBus.sample_9_siege_status_changed.emit(siege_elapsed_sec, siege_captains_spawned, alive_captains, alive_raiders)


func spawn_regular_siege_raiders(count: int = 2) -> Array[PrimateAgent]:
	if camp_ref == null:
		return []
	var parent_node: Node = camp_ref.get_parent() if camp_ref.get_parent() != null else get_tree().current_scene
	if parent_node == null:
		return []
	var pool: Array[String] = ["siamang", "sumatran_orangutan", "common_chimpanzee", "western_chimpanzee"]
	var spawned: Array[PrimateAgent] = []
	for i: int in range(count):
		var ape := PrimateAgent.new()
		ape.species_id = pool[randi() % pool.size()]
		ape.camp_ref = camp_ref
		ape.canopy_graph_ref = canopy_graph_ref
		var angle := randf() * TAU
		var offset := Vector3(cos(angle), 0.0, sin(angle)) * 28.0
		var spawn_pos := camp_ref.global_position + offset
		if parent_node is PelagusIslandBuilder:
			spawn_pos.y = PelagusIslandBuilder.sample_height(spawn_pos.x, spawn_pos.z) + 0.15
		parent_node.add_child(ape)
		ape.global_position = spawn_pos
		ape.nest_position = ape.global_position
		ape.begin_silent_camp_raid(camp_ref)
		_siege_raiders.append(ape)
		spawned.append(ape)
	return spawned


func spawn_raid_captains() -> Array[PrimateAgent]:
	if camp_ref == null or siege_captains_spawned:
		return []
	var parent_node: Node = camp_ref.get_parent() if camp_ref.get_parent() != null else get_tree().current_scene
	if parent_node == null:
		return []
	siege_captains_spawned = true
	var captain_species: Array[String] = ["common_chimpanzee", "western_lowland_gorilla"]
	var spawned: Array[PrimateAgent] = []
	for i: int in range(captain_species.size()):
		var cap := PrimateAgent.new()
		cap.species_id = captain_species[i]
		cap.is_alpha = true
		cap.is_raid_captain = true
		cap.camp_ref = camp_ref
		cap.canopy_graph_ref = canopy_graph_ref
		var offset := Vector3(-24.0 if i == 0 else 24.0, 0.0, -26.0)
		var spawn_pos := camp_ref.global_position + offset
		if parent_node is PelagusIslandBuilder:
			spawn_pos.y = PelagusIslandBuilder.sample_height(spawn_pos.x, spawn_pos.z) + 0.15
		parent_node.add_child(cap)
		cap.global_position = spawn_pos
		cap.nest_position = cap.global_position
		cap.begin_silent_camp_raid(camp_ref)
		_siege_captains.append(cap)
		spawned.append(cap)

	EventBus.radio_voice_line.emit(
		"VOICE",
		"RAID CAPTAINS HAVE ENTERED THE CLEARING! Kill both [RAID CAPTAINS] to stop incoming waves!",
		7.0
	)
	return spawned


func _count_alive(list: Array[PrimateAgent]) -> int:
	var alive: int = 0
	for a: PrimateAgent in list:
		if is_instance_valid(a) and a.state != PrimateAgent.AIState.DEAD:
			alive += 1
	return alive


func _find_player() -> Node3D:
	var players := get_tree().get_nodes_in_group("player")
	return players[0] if not players.is_empty() else null
