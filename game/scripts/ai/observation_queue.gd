class_name ObservationQueue
extends RefCounted

## Outcome-Gated, Rate-Limited, Fixed-Tick Ring Buffer for Learning AI observations.
## Protects the Learning AI from raw input spam and CPU spikes:
## 1. Rejects non-causal raw inputs (empty button presses never learn).
## 2. Requires survivor witness OR corpse inspection (`witness_verified == true`).
## 3. Enforces max 1 commit per RATE_LIMIT_WINDOW_SEC (45s) per species|state|tactic.
## 4. Fixed ring buffer capacity (128) flushed every FLUSH_INTERVAL_SEC (1.5s).

const VALID_OUTCOMES: Array[String] = [
	"CASUALTY",
	"INJURY",
	"STUN",
	"TRAP_TRIGGERED",
	"RAID_BLOCKED",
	"RAID_SUCCESS",
]

const MAX_QUEUE_SIZE: int = 128
const RATE_LIMIT_WINDOW_SEC: float = 45.0
const FLUSH_INTERVAL_SEC: float = 1.5

var _queue: Array[Dictionary] = []
var _last_commit_times: Dictionary = {} ## "species|state|tactic" -> float
var _time_since_flush: float = 0.0
var total_rejected_non_causal: int = 0
var total_rejected_unwitnessed: int = 0
var total_collapsed_rate_limit: int = 0
var total_committed: int = 0


func enqueue(observation: Dictionary, current_time_sec: float) -> bool:
	var outcome_type: String = str(observation.get("outcome_type", ""))
	if not VALID_OUTCOMES.has(outcome_type):
		total_rejected_non_causal += 1
		return false

	var witness_verified: bool = bool(observation.get("witness_verified", false))
	if not witness_verified:
		total_rejected_unwitnessed += 1
		return false

	var species_id: String = str(observation.get("species_id", ""))
	var state: String = str(observation.get("state", ""))
	var tactic: String = str(observation.get("tactic", ""))
	if species_id.is_empty() or state.is_empty() or tactic.is_empty():
		total_rejected_non_causal += 1
		return false

	var rate_key := species_id + "|" + state + "|" + tactic
	if _last_commit_times.has(rate_key):
		var elapsed: float = current_time_sec - float(_last_commit_times[rate_key])
		if elapsed < RATE_LIMIT_WINDOW_SEC:
			total_collapsed_rate_limit += 1
			return false

	# Mark rate-limit timestamp immediately so burst spam in the same tick collapses to 1
	_last_commit_times[rate_key] = current_time_sec

	if _queue.size() >= MAX_QUEUE_SIZE:
		_queue.pop_front()

	var record := observation.duplicate(true)
	record["timestamp_sec"] = current_time_sec
	_queue.append(record)
	return true


func step_and_flush(delta_sec: float, current_time_sec: float, commit_callback: Callable) -> int:
	_time_since_flush += delta_sec
	if _time_since_flush < FLUSH_INTERVAL_SEC:
		return 0
	_time_since_flush = 0.0
	return flush_now(current_time_sec, commit_callback)


func flush_now(current_time_sec: float, commit_callback: Callable) -> int:
	var flushed: int = 0
	while not _queue.is_empty():
		var item: Dictionary = _queue.pop_front()
		commit_callback.call(item, current_time_sec)
		total_committed += 1
		flushed += 1
	return flushed


func get_pending_count() -> int:
	return _queue.size()


func clear() -> void:
	_queue.clear()
	_last_commit_times.clear()
	_time_since_flush = 0.0
