class_name HealthTrauma
extends Node

## Grounded Tactical Player Health & Primate-Specific Trauma System.
## Tracks HP + 4 distinct injuries:
## - Bleeding (drains HP + leaves crimson trail breadcrumbs tracked by chimps)
## - Hand/Arm Maul (aim sway multiplier + 1.6x reload penalty)
## - Tendon Tear (halves sprint speed)
## - Acoustic Stun (temporary directional audio/HUD muffle)

const MAX_HP: float = 100.0
const BLEED_DPS: float = 2.2
const BLOOD_TRAIL_INTERVAL_SEC: float = 2.5
const BLOOD_SCENT_EXPIRY_SEC: float = 90.0

var hp: float = MAX_HP
var bleeding: bool = false
var hand_maul: bool = false
var tendon_tear: bool = false
var acoustic_stun_remaining: float = 0.0
var hornet_swarm_remaining: float = 0.0 ## Sumatran Orangutan hornet nest blur + stamina drain (Q3.4a)
var fire_burn_remaining: float = 0.0    ## Incendiary / flare burn (extinguished by water — Q5.3)
var foliage_blind_remaining: float = 0.0 ## Gibbon mate leaf-cluster screen block (Q3.2a)
var is_dead: bool = false

var blood_trail_points: Array[Vector3] = []
var blood_trail_ages: Array[float] = []
var _blood_timer: float = 0.0


func reset_full() -> void:
	hp = MAX_HP
	bleeding = false
	hand_maul = false
	tendon_tear = false
	acoustic_stun_remaining = 0.0
	hornet_swarm_remaining = 0.0
	fire_burn_remaining = 0.0
	foliage_blind_remaining = 0.0
	is_dead = false
	blood_trail_points.clear()
	blood_trail_ages.clear()
	_blood_timer = 0.0
	_emit_state()


func apply_damage(amount: float, damage_source: String = "melee") -> void:
	if is_dead or amount <= 0.0:
		return
	hp = maxf(0.0, hp - amount)

	match damage_source:
		"chimp_bite":
			bleeding = true
			hand_maul = true
		"gorilla_ram", "fall":
			tendon_tear = true
		"spear_stab":
			bleeding = true
		"gibbon_shriek", "flashbang":
			acoustic_stun_remaining = maxf(acoustic_stun_remaining, 4.0)
		"gibbon_foliage_block":
			foliage_blind_remaining = maxf(foliage_blind_remaining, 2.2)
		"hornet_nest":
			hornet_swarm_remaining = maxf(hornet_swarm_remaining, 6.0)
		"fire_burn":
			fire_burn_remaining = maxf(fire_burn_remaining, 5.0)

	if hp <= 0.0:
		is_dead = true
	_emit_state()


func step_trauma(delta: float, player_pos: Vector3, is_resting_calm: bool = false) -> void:
	if is_dead:
		return
	var changed: bool = false

	if acoustic_stun_remaining > 0.0:
		acoustic_stun_remaining = maxf(0.0, acoustic_stun_remaining - delta)
		changed = true

	if foliage_blind_remaining > 0.0:
		foliage_blind_remaining = maxf(0.0, foliage_blind_remaining - delta)
		changed = true

	if hornet_swarm_remaining > 0.0:
		hornet_swarm_remaining = maxf(0.0, hornet_swarm_remaining - delta)
		changed = true

	if fire_burn_remaining > 0.0:
		fire_burn_remaining = maxf(0.0, fire_burn_remaining - delta)
		hp = maxf(0.0, hp - 4.0 * delta)
		if hp <= 0.0:
			is_dead = true
		changed = true

	# Age out dried blood scent breadcrumbs after 90s (`O5`)
	var aged_pts: Array[Vector3] = []
	var aged_secs: Array[float] = []
	while blood_trail_ages.size() < blood_trail_points.size():
		blood_trail_ages.append(0.0)
	for bi: int in range(blood_trail_points.size()):
		var next_age := blood_trail_ages[bi] + delta
		if next_age < BLOOD_SCENT_EXPIRY_SEC:
			aged_pts.append(blood_trail_points[bi])
			aged_secs.append(next_age)
	blood_trail_points = aged_pts
	blood_trail_ages = aged_secs

	if bleeding:
		hp = maxf(0.0, hp - BLEED_DPS * delta)
		_blood_timer += delta
		if _blood_timer >= BLOOD_TRAIL_INTERVAL_SEC:
			_blood_timer = 0.0
			blood_trail_points.append(player_pos)
			blood_trail_ages.append(0.0)
			if blood_trail_points.size() > 32:
				blood_trail_points.pop_front()
				if not blood_trail_ages.is_empty():
					blood_trail_ages.pop_front()
		if hp <= 0.0:
			is_dead = true
		changed = true
	elif is_resting_calm and hp < MAX_HP:
		hp = minf(MAX_HP, hp + 4.5 * delta)
		changed = true

	if changed:
		_emit_state()


func apply_medical_item(item_id: String) -> bool:
	if is_dead:
		return false
	match item_id:
		"gauze":
			if not bleeding and hp >= MAX_HP and not hand_maul:
				return false
			bleeding = false
			hp = minf(MAX_HP, hp + 25.0)
			_emit_state()
			return true
		"splint":
			if not hand_maul and not tendon_tear:
				return false
			hand_maul = false
			tendon_tear = false
			_emit_state()
			return true
		"stim_pack":
			hp = minf(MAX_HP, hp + 40.0)
			acoustic_stun_remaining = 0.0
			_emit_state()
			return true
	return false


func get_reload_speed_multiplier() -> float:
	return 1.6 if hand_maul else 1.0


func get_aim_sway_multiplier() -> float:
	return 2.4 if hand_maul else 1.0


func get_sprint_speed_multiplier() -> float:
	return 0.5 if tendon_tear else 1.0


func get_state_dict() -> Dictionary:
	return {
		"hp": snappedf(hp, 0.1),
		"max_hp": MAX_HP,
		"bleeding": bleeding,
		"hand_maul": hand_maul,
		"tendon_tear": tendon_tear,
		"acoustic_stun": acoustic_stun_remaining > 0.0,
		"hornet_swarm": hornet_swarm_remaining > 0.0,
		"fire_burn": fire_burn_remaining > 0.0,
		"foliage_blind": foliage_blind_remaining > 0.0,
		"is_dead": is_dead,
	}


## Locked Q5.3 & Q3.4a: Entering waist-deep or swimming water washes off active blood trails,
## extinguishes burns, and immediately disperses Sumatran hornet swarms!
func wash_in_water() -> bool:
	var washed := false
	if not blood_trail_points.is_empty():
		blood_trail_points.clear()
		blood_trail_ages.clear()
		washed = true
	if hornet_swarm_remaining > 0.0:
		hornet_swarm_remaining = 0.0
		washed = true
	if fire_burn_remaining > 0.0:
		fire_burn_remaining = 0.0
		washed = true
	if washed:
		_emit_state()
	return washed


func _emit_state() -> void:
	if is_inside_tree() and has_node("/root/EventBus"):
		get_node("/root/EventBus").player_trauma_changed.emit(get_state_dict())


func to_dict() -> Dictionary:
	return {
		"hp": hp,
		"bleeding": bleeding,
		"hand_maul": hand_maul,
		"tendon_tear": tendon_tear,
		"acoustic_stun_remaining": acoustic_stun_remaining,
		"is_dead": is_dead,
	}


func from_dict(data: Dictionary) -> void:
	hp = clampf(float(data.get("hp", MAX_HP)), 0.0, MAX_HP)
	bleeding = bool(data.get("bleeding", false))
	hand_maul = bool(data.get("hand_maul", false))
	tendon_tear = bool(data.get("tendon_tear", false))
	acoustic_stun_remaining = maxf(0.0, float(data.get("acoustic_stun_remaining", 0.0)))
	is_dead = bool(data.get("is_dead", false))
	_emit_state()
