class_name ProfileManager
extends RefCounted

## Persistent User Profile & Settings for CANOPY (`user://canopy_profile.json`).
## Stored separately from campaign save slots so tutorial graduation, first-completion unlocks
## (Hardcore Stealth HUD toggle — Q9), audio volumes, FOV & display preferences persist across runs!

const PROFILE_PATH := "user://canopy_profile.json"
const TEST_PROFILE_PATH := "user://canopy_profile_test.json"

static var use_test_profile_isolation: bool = false
static var _loaded: bool = false
static var _loaded_path: String = ""
static var training_completed: bool = false
static var veteran_fps_selected: bool = false
static var campaign_completed_once: bool = false

static var master_volume: float = 1.0
static var sfx_volume: float = 1.0
static var voice_volume: float = 1.0
static var fov: float = 76.0
static var invert_y: bool = false
static var vsync_enabled: bool = true
static var show_hitmarkers: bool = true
static var show_damage_arcs: bool = true
static var hardcore_hide_stealth_hud: bool = false


static func set_test_isolation(enabled: bool) -> void:
	use_test_profile_isolation = enabled
	_loaded = false
	_loaded_path = ""


static func get_active_profile_path() -> String:
	if use_test_profile_isolation:
		return TEST_PROFILE_PATH
	for arg: String in OS.get_cmdline_args():
		if "test_runner" in arg:
			return TEST_PROFILE_PATH
	return PROFILE_PATH


static func reset_profile_to_defaults() -> void:
	training_completed = false
	veteran_fps_selected = false
	campaign_completed_once = false
	master_volume = 1.0
	sfx_volume = 1.0
	voice_volume = 1.0
	fov = 76.0
	invert_y = false
	vsync_enabled = true
	show_hitmarkers = true
	show_damage_arcs = true
	hardcore_hide_stealth_hud = false
	_loaded = false
	_loaded_path = ""


static func ensure_loaded(path: String = "") -> void:
	var target_path := get_active_profile_path() if path.is_empty() else path
	if _loaded and _loaded_path == target_path:
		return
	load_profile(target_path)


static func load_profile(path: String = "") -> bool:
	var target_path := get_active_profile_path() if path.is_empty() else path
	_loaded = true
	_loaded_path = target_path
	if not FileAccess.file_exists(target_path):
		return false
	var f := FileAccess.open(target_path, FileAccess.READ)
	if f == null:
		return false
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if not (parsed is Dictionary):
		return false
	var d := parsed as Dictionary
	training_completed = bool(d.get("training_completed", false))
	veteran_fps_selected = bool(d.get("veteran_fps_selected", false))
	campaign_completed_once = bool(d.get("campaign_completed_once", false))
	master_volume = clampf(float(d.get("master_volume", 1.0)), 0.0, 1.0)
	sfx_volume = clampf(float(d.get("sfx_volume", 1.0)), 0.0, 1.0)
	voice_volume = clampf(float(d.get("voice_volume", 1.0)), 0.0, 1.0)
	fov = clampf(float(d.get("fov", 76.0)), 65.0, 105.0)
	invert_y = bool(d.get("invert_y", false))
	vsync_enabled = bool(d.get("vsync_enabled", true))
	show_hitmarkers = bool(d.get("show_hitmarkers", true))
	show_damage_arcs = bool(d.get("show_damage_arcs", true))
	hardcore_hide_stealth_hud = bool(d.get("hardcore_hide_stealth_hud", false)) and campaign_completed_once
	apply_settings()
	return true


static func save_profile(path: String = "") -> bool:
	var target_path := get_active_profile_path() if path.is_empty() else path
	if not campaign_completed_once:
		hardcore_hide_stealth_hud = false
	var payload := {
		"training_completed": training_completed,
		"veteran_fps_selected": veteran_fps_selected,
		"campaign_completed_once": campaign_completed_once,
		"master_volume": master_volume,
		"sfx_volume": sfx_volume,
		"voice_volume": voice_volume,
		"fov": fov,
		"invert_y": invert_y,
		"vsync_enabled": vsync_enabled,
		"show_hitmarkers": show_hitmarkers,
		"show_damage_arcs": show_damage_arcs,
		"hardcore_hide_stealth_hud": hardcore_hide_stealth_hud,
	}
	var f := FileAccess.open(target_path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(payload, "\t"))
	f.close()
	_loaded = true
	_loaded_path = target_path
	apply_settings()
	return true


static func is_stealth_hud_hidden() -> bool:
	ensure_loaded()
	return campaign_completed_once and hardcore_hide_stealth_hud


static func mark_campaign_completed() -> void:
	ensure_loaded()
	campaign_completed_once = true
	save_profile()


static func mark_training_completed(is_veteran: bool) -> void:
	ensure_loaded()
	training_completed = true
	veteran_fps_selected = is_veteran
	save_profile()


static func apply_settings() -> void:
	if DisplayServer.get_name().to_lower().contains("headless"):
		return
	var master_idx := AudioServer.get_bus_index("Master")
	if master_idx != -1:
		AudioServer.set_bus_volume_db(master_idx, linear_to_db(maxf(0.0001, master_volume)))
		AudioServer.set_bus_mute(master_idx, master_volume <= 0.01)
	for sfx_bus: String in ["SFX", "PrimateBus", "Ambience"]:
		var bi := AudioServer.get_bus_index(sfx_bus)
		if bi != -1:
			AudioServer.set_bus_volume_db(bi, linear_to_db(maxf(0.0001, sfx_volume)))
			AudioServer.set_bus_mute(bi, sfx_volume <= 0.01)
	var v_idx := AudioServer.get_bus_index("RadioVoice")
	if v_idx != -1:
		AudioServer.set_bus_volume_db(v_idx, linear_to_db(maxf(0.0001, voice_volume)))
		AudioServer.set_bus_mute(v_idx, voice_volume <= 0.01)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync_enabled else DisplayServer.VSYNC_DISABLED)
