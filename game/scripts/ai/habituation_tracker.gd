class_name HabituationTracker
extends RefCounted

## Non-Lethal Disruptor Habituation (Diminishing Returns on Spam).
## Repeatedly spamming flare guns, flashlights, flashbangs, or acoustic decoys builds
## a per-species Habituation Meter until primates ignore the tool or home in on its source.

const RAPID_SPAM_WINDOW_SEC: float = 15.0
const BASE_STEP: float = 0.22
const RAPID_SPAM_BONUS: float = 0.13
const COOLDOWN_DELAY_SEC: float = 45.0
const DECAY_PER_SEC: float = 0.012
const IGNORE_THRESHOLD: float = 0.70
const LOCK_ON_SOURCE_THRESHOLD: float = 0.85

## "species_id|tool_id" -> {level: float, last_used_sec: float, uses: int}
var meters: Dictionary = {}


func register_disruptor_use(species_id: String, tool_id: String, current_time_sec: float) -> Dictionary:
	var key := species_id + "|" + tool_id
	if not meters.has(key):
		meters[key] = {
			"level": 0.0,
			"last_used_sec": -999.0,
			"uses": 0,
		}

	var entry: Dictionary = meters[key]
	var prev_time: float = float(entry["last_used_sec"])
	var current_level: float = float(entry["level"])

	# Apply cooldown decay if tool hasn't been used for a while
	var elapsed: float = current_time_sec - prev_time
	if prev_time >= 0.0 and elapsed > COOLDOWN_DELAY_SEC:
		current_level = maxf(0.0, current_level - (elapsed - COOLDOWN_DELAY_SEC) * DECAY_PER_SEC)

	# Compute current response BEFORE incrementing (first use always feels effective!)
	var response := _build_response(current_level)

	# Increment habituation (faster if rapidly spammed)
	var increment: float = BASE_STEP
	if prev_time >= 0.0 and elapsed <= RAPID_SPAM_WINDOW_SEC:
		increment += RAPID_SPAM_BONUS

	entry["level"] = clampf(current_level + increment, 0.0, 1.0)
	entry["last_used_sec"] = current_time_sec
	entry["uses"] = int(entry["uses"]) + 1
	return response


func get_habituation_level(species_id: String, tool_id: String, current_time_sec: float) -> float:
	var key := species_id + "|" + tool_id
	if not meters.has(key):
		return 0.0
	var entry: Dictionary = meters[key]
	var level: float = float(entry["level"])
	var elapsed: float = current_time_sec - float(entry["last_used_sec"])
	if elapsed > COOLDOWN_DELAY_SEC:
		level = maxf(0.0, level - (elapsed - COOLDOWN_DELAY_SEC) * DECAY_PER_SEC)
	return level


func _build_response(level: float) -> Dictionary:
	var ignore_it: bool = level >= IGNORE_THRESHOLD
	var lock_on: bool = level >= LOCK_ON_SOURCE_THRESHOLD
	var effectiveness: float = 0.0 if ignore_it else clampf(1.0 - level * 0.85, 0.15, 1.0)
	return {
		"habituation_level": level,
		"effectiveness": effectiveness,
		"ignore_disruptor": ignore_it,
		"lock_on_source": lock_on,
	}


func to_dict() -> Dictionary:
	return meters.duplicate(true)


func from_dict(data: Dictionary) -> void:
	meters = data.duplicate(true)
