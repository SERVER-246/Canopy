class_name CounterIntelSensor
extends Area3D

## Blind Recon / Counter-Intel Camp Hardware:
## - `radio_tripwire` / `seismic_sensor`: Sends walkie-talkie static burst ONLY (no magic HUD alert!)
## - `trail_camera`: Logs timestamped primate sightings viewable back at camp terminal.

@export var sensor_type: String = "radio_tripwire" ## radio_tripwire | seismic_sensor | trail_camera
@export var cooldown_sec: float = 12.0

var is_active: bool = true
var is_obstructed_by_leaves: bool = false # Sumatran Orangutans cover trail cams with bark/leaves!
var _cooldown_remaining: float = 0.0
var trail_cam_log: Array[String] = []


func _ready() -> void:
	add_to_group("camp_sensors")
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	if _cooldown_remaining > 0.0:
		_cooldown_remaining = maxf(0.0, _cooldown_remaining - delta)


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("primates"):
		var label: String = str(body.get("species_id")) if body.get("species_id") != null else "Unknown Primate"
		trigger_detection(label, body.global_position)


func trigger_detection(species_label: String, detected_pos: Vector3) -> bool:
	if not is_active or is_obstructed_by_leaves or _cooldown_remaining > 0.0:
		return false

	_cooldown_remaining = cooldown_sec
	if sensor_type == "trail_camera":
		var entry := "Day %d [%.0fs] — %s detected near %.0f,%.0f" % [
			GameState.day_count, GameState.cycle_time_sec, species_label, detected_pos.x, detected_pos.z
		]
		trail_cam_log.append(entry)
		if trail_cam_log.size() > 24:
			trail_cam_log.pop_front()
		return true

	# Radio Tripwire or Seismic Sensor -> walkie-talkie static burst!
	var pos := global_position if is_inside_tree() else position
	EventBus.radio_alarm_chirp.emit(sensor_type, pos)
	AudioDirector.play_cue("radio_tripwire_chirp", pos, 0.35, "RadioVoice")
	return true


func obstruct_camera_with_foliage() -> void:
	if sensor_type == "trail_camera":
		is_obstructed_by_leaves = true


func clear_obstruction() -> void:
	is_obstructed_by_leaves = false
