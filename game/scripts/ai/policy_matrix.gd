class_name PolicyMatrix
extends RefCounted

## Genuine Contextual Multi-Armed Bandit / Clamped EMA Learning Policy per primate species.
## Enforces:
## - Strictly clamped weights in [WEIGHT_MIN, WEIGHT_MAX] so instincts never hit 0.0
## - Smooth Exponential Moving Average updates (no unbounded counters)
## - Separate Short-Term Tactical Memory (decays in 120s) vs. Long-Term Species Policy
## - Anti-Cheese counter-tactic boost when the player repeats the exact same counter 3+ times

const WEIGHT_MIN: float = 0.10
const WEIGHT_MAX: float = 1.00
const DEFAULT_WEIGHT: float = 0.50
const LONG_TERM_ALPHA: float = 0.15
const SHORT_TERM_STEP: float = 0.20
const SHORT_TERM_CLAMP: float = 0.35
const SHORT_TERM_DECAY_SEC: float = 120.0
const ANTI_CHEESE_STREAK_THRESHOLD: int = 3
const SOFTMAX_TEMPERATURE: float = 0.28

## Encounter context buckets (bounded size -> O(1) lookup, <1 KB per species)
const STATES: Array[String] = [
	"ENCOUNTER_TENT_DOORWAY",
	"ENCOUNTER_OPEN_FIELD",
	"ENCOUNTER_HIGH_GROUND",
	"ENCOUNTER_NIGHT_CAMP",
	"ENCOUNTER_CANOPY_OVERHEAD",
	"ENCOUNTER_CAVE_CHOKE",
	"ENCOUNTER_CAMP_UNGUARDED",
	"ENCOUNTER_TRAP_CORRIDOR",
]

## Known counter-tactic mappings used when a naive tactic fails repeatedly (anti-cheese)
const COUNTER_MAP: Dictionary = {
	"APPROACH_FRONT_DOOR": ["STAB_THROUGH_CANVAS", "DROP_PROPANE_ON_ROOF", "PIN_AND_FLANK", "SMASH_FLOODLIGHTS"],
	"SWARM_COHESION": ["PIN_AND_FLANK", "CANOPY_BYPASS", "SMASH_FLOODLIGHTS"],
	"CHARGE_AND_RAM": ["SILENT_THUNDER_APPROACH", "SMASH_FLOODLIGHTS", "BAIT_WITH_LOOT"],
	"CANOPY_ALARM_CALL": ["SILENT_SHADOW_TRACK", "STEAL_DROPPED_GEAR"],
}

var species_id: String = ""
var long_term_weights: Dictionary = {} ## state -> {tactic -> float}
var short_term_memory: Dictionary = {} ## "state|tactic" -> {delta: float, last_update_sec: float}
var failure_streaks: Dictionary = {} ## "state|tactic" -> int
var total_updates: int = 0


func _init(p_species_id: String = "", initial_tactics: Array[String] = []) -> void:
	species_id = p_species_id
	for state: String in STATES:
		long_term_weights[state] = {}
		for tactic: String in initial_tactics:
			long_term_weights[state][tactic] = DEFAULT_WEIGHT


func register_tactics(tactics: Array[String]) -> void:
	for state: String in STATES:
		if not long_term_weights.has(state):
			long_term_weights[state] = {}
		var state_dict: Dictionary = long_term_weights[state]
		for tactic: String in tactics:
			if not state_dict.has(tactic):
				state_dict[tactic] = DEFAULT_WEIGHT


func get_long_term_weight(state: String, tactic: String) -> float:
	if not long_term_weights.has(state):
		return DEFAULT_WEIGHT
	return float(long_term_weights[state].get(tactic, DEFAULT_WEIGHT))


func get_short_term_delta(state: String, tactic: String, current_time_sec: float) -> float:
	var key := state + "|" + tactic
	if not short_term_memory.has(key):
		return 0.0
	var entry: Dictionary = short_term_memory[key]
	var elapsed: float = maxf(0.0, current_time_sec - float(entry["last_update_sec"]))
	if elapsed >= SHORT_TERM_DECAY_SEC:
		return 0.0
	var decay_factor: float = 1.0 - (elapsed / SHORT_TERM_DECAY_SEC)
	return float(entry["delta"]) * decay_factor


func get_effective_weight(state: String, tactic: String, current_time_sec: float) -> float:
	var lt := get_long_term_weight(state, tactic)
	var st := get_short_term_delta(state, tactic, current_time_sec)
	return clampf(lt + st, WEIGHT_MIN, WEIGHT_MAX)


## Applies a verified combat/raid outcome score in [0.0, 1.0]:
## - 0.0 = total failure / casualty for primate using this tactic
## - 1.0 = total success (damaged player, broke cryo-cooler, stole gear)
func apply_outcome(
	state: String,
	tactic: String,
	outcome_score: float,
	current_time_sec: float,
	available_tactics: Array[String] = []
) -> void:
	var clamped_score: float = clampf(outcome_score, 0.0, 1.0)
	if not long_term_weights.has(state):
		long_term_weights[state] = {}
	var state_dict: Dictionary = long_term_weights[state]
	var old_lt: float = float(state_dict.get(tactic, DEFAULT_WEIGHT))
	var new_lt: float = clampf((1.0 - LONG_TERM_ALPHA) * old_lt + LONG_TERM_ALPHA * clamped_score, WEIGHT_MIN, WEIGHT_MAX)
	state_dict[tactic] = new_lt

	# Update Short-Term Tactical Memory (faster swing, decays in 120s)
	var key := state + "|" + tactic
	var existing_st := get_short_term_delta(state, tactic, current_time_sec)
	var centered_signal: float = (clamped_score - 0.5) * 2.0 # [-1.0, +1.0]
	var new_st: float = clampf(existing_st + centered_signal * SHORT_TERM_STEP, -SHORT_TERM_CLAMP, SHORT_TERM_CLAMP)
	short_term_memory[key] = {
		"delta": new_st,
		"last_update_sec": current_time_sec,
	}

	# Anti-Cheese Decay: track repeated failures of the same tactic
	if clamped_score < 0.35:
		var streak: int = int(failure_streaks.get(key, 0)) + 1
		failure_streaks[key] = streak
		if streak >= ANTI_CHEESE_STREAK_THRESHOLD:
			# Strongly suppress the repeatedly-cheesed tactic (still clamped >= WEIGHT_MIN)
			state_dict[tactic] = clampf(float(state_dict[tactic]) * 0.72, WEIGHT_MIN, WEIGHT_MAX)
			# Reinforce valid counter-tactics available to this species
			var counters: Array = COUNTER_MAP.get(tactic, [])
			for counter_tactic_var: Variant in counters:
				var counter_tactic: String = str(counter_tactic_var)
				if available_tactics.is_empty() or available_tactics.has(counter_tactic) or state_dict.has(counter_tactic):
					var c_old: float = float(state_dict.get(counter_tactic, DEFAULT_WEIGHT))
					state_dict[counter_tactic] = clampf(c_old + 0.14, WEIGHT_MIN, WEIGHT_MAX)
	else:
		failure_streaks[key] = 0

	total_updates += 1


func prune_expired_short_term(current_time_sec: float) -> void:
	var to_remove: Array[String] = []
	for key: String in short_term_memory.keys():
		var entry: Dictionary = short_term_memory[key]
		if current_time_sec - float(entry["last_update_sec"]) >= SHORT_TERM_DECAY_SEC:
			to_remove.append(key)
	for key: String in to_remove:
		short_term_memory.erase(key)


## Softmax action selection with non-zero floor (guaranteed exploration).
func select_tactic(
	state: String,
	candidate_tactics: Array[String],
	current_time_sec: float,
	rng: RandomNumberGenerator
) -> String:
	if candidate_tactics.is_empty():
		return ""
	if candidate_tactics.size() == 1:
		return candidate_tactics[0]

	var exp_scores: Array[float] = []
	var total_exp: float = 0.0
	for tactic: String in candidate_tactics:
		var w := get_effective_weight(state, tactic, current_time_sec)
		var e := exp(w / SOFTMAX_TEMPERATURE)
		exp_scores.append(e)
		total_exp += e

	var roll: float = rng.randf() * total_exp
	var cumulative: float = 0.0
	for i: int in range(candidate_tactics.size()):
		cumulative += exp_scores[i]
		if roll <= cumulative:
			return candidate_tactics[i]
	return candidate_tactics[candidate_tactics.size() - 1]


func get_best_tactic(state: String, candidate_tactics: Array[String], current_time_sec: float) -> String:
	if candidate_tactics.is_empty():
		return ""
	var best: String = candidate_tactics[0]
	var best_w: float = -1.0
	for tactic: String in candidate_tactics:
		var w := get_effective_weight(state, tactic, current_time_sec)
		if w > best_w:
			best_w = w
			best = tactic
	return best


func to_dict() -> Dictionary:
	return {
		"species_id": species_id,
		"long_term_weights": long_term_weights.duplicate(true),
		"failure_streaks": failure_streaks.duplicate(true),
		"total_updates": total_updates,
	}


func from_dict(data: Dictionary) -> void:
	species_id = str(data.get("species_id", species_id))
	var loaded_lt: Variant = data.get("long_term_weights", {})
	if loaded_lt is Dictionary:
		long_term_weights = loaded_lt.duplicate(true)
	var loaded_streaks: Variant = data.get("failure_streaks", {})
	if loaded_streaks is Dictionary:
		failure_streaks = loaded_streaks.duplicate(true)
	total_updates = int(data.get("total_updates", 0))
	short_term_memory.clear()
