extends Node

## Swappable Audio Cue Router, Runtime Procedural Placeholder Synthesizer & PrimateBus Twist Controller.
## Gameplay code ONLY calls `play_cue("cue_name", pos, loudness, bus)`.
## - If a real `.ogg`/`.wav` file exists in `res://assets/audio/`, AudioDirector plays that file automatically!
## - Otherwise, AudioDirector plays a crisp runtime-synthesized placeholder `AudioStreamWAV` routed through
##   the exact same buses (`SFX`, `PrimateBus`) so gunfire, alarms, and the Act I->III distortion twist
##   are immediately audible before final sound design sessions!

const PRIMATE_BUS_NAME := "PrimateBus"
const SYNTH_MIX_RATE: int = 22050
const MAX_CONCURRENT_PLAYERS: int = 24

## Logical cue IDs mapped to optional user-supplied audio file paths in `res://assets/audio/`
var cue_paths: Dictionary = {
	"rifle_shot": "res://assets/audio/rifle_shot.ogg",
	"shotgun_blast": "res://assets/audio/shotgun_blast.ogg",
	"machete_swing": "res://assets/audio/machete_swing.ogg",
	"flare_pop": "res://assets/audio/flare_pop.ogg",
	"wp_ignite": "res://assets/audio/wp_ignite.ogg",
	"grenade_explosion": "res://assets/audio/grenade_explosion.ogg",
	"radio_tripwire_chirp": "res://assets/audio/radio_tripwire_chirp.ogg",
	"generator_hum": "res://assets/audio/generator_hum.ogg",
	"cryo_crack_warning": "res://assets/audio/cryo_crack_warning.ogg",
	"camp_relocate": "res://assets/audio/camp_relocate.ogg",
	"chimp_alarm": "res://assets/audio/chimp_alarm.ogg",
	"siamang_boom": "res://assets/audio/siamang_boom.ogg",
	"gorilla_chest_beat": "res://assets/audio/gorilla_chest_beat.ogg",
	"gorilla_charge": "res://assets/audio/gorilla_charge.ogg",
	"wounded_ape_whimper": "res://assets/audio/wounded_ape_whimper.ogg",
	"supply_pod_boom": "res://assets/audio/supply_pod_boom.ogg",
	"thunderclap": "res://assets/audio/thunderclap.ogg",
	"rain_ambience": "res://assets/audio/rain_ambience.ogg",
	"water_splash": "res://assets/audio/water_splash.ogg",
	"water_swim": "res://assets/audio/water_swim.ogg",
	"siamang_grief_wail": "res://assets/audio/siamang_grief_wail.ogg",
	"gibbon_mimic_voice": "res://assets/audio/gibbon_mimic_voice.ogg",
	"orangutan_long_call": "res://assets/audio/orangutan_long_call.ogg",
	"hornet_buzz": "res://assets/audio/hornet_buzz.ogg",
	"rope_bridge_snap": "res://assets/audio/rope_bridge_snap.ogg",
	"fence_shatter": "res://assets/audio/fence_shatter.ogg",
	"rock_clack": "res://assets/audio/rock_clack.ogg",
	"machete_brush_cut": "res://assets/audio/machete_brush_cut.ogg",
	"corpse_sizzle": "res://assets/audio/corpse_sizzle.ogg",
	"parachute_rustle": "res://assets/audio/parachute_rustle.ogg",
	"player_hurt": "res://assets/audio/player_hurt.ogg",
	"player_heartbeat": "res://assets/audio/player_heartbeat.ogg",
	"stealth_spotted_sting": "res://assets/audio/stealth_spotted_sting.ogg",
	"hit_headshot_crunch": "res://assets/audio/hit_headshot_crunch.ogg",
	"hit_armor_clank": "res://assets/audio/hit_armor_clank.ogg",
	"jungle_ambience_day": "res://assets/audio/jungle_ambience_day.ogg",
	"jungle_ambience_night": "res://assets/audio/jungle_ambience_night.ogg",
}

var current_audio_tier: int = 0
var recent_cue_log: Array[Dictionary] = []
var procedural_fallback_enabled: bool = true
var ambience_ducked_for_danger: bool = false
var _synth_cache: Dictionary = {} ## cue_id -> AudioStreamWAV
var _active_players: Array[AudioStreamPlayer3D] = []
var _ambience_player: AudioStreamPlayer = null
var _ambience_poll_timer: float = 0.0
var _ambience_night_mode: bool = false


func _ready() -> void:
	set_audio_upgrade_tier(0)
	if not DisplayServer.get_name().to_lower().contains("headless"):
		_setup_ambient_loop()


func _exit_tree() -> void:
	if _ambience_player != null and is_instance_valid(_ambience_player):
		_ambience_player.stop()
		_ambience_player.queue_free()
	_ambience_player = null
	for p: AudioStreamPlayer3D in _active_players:
		if is_instance_valid(p):
			p.stop()
			p.queue_free()
	_active_players.clear()
	_synth_cache.clear()


func _setup_ambient_loop() -> void:
	_ambience_player = AudioStreamPlayer.new()
	_ambience_player.name = "JungleAmbienceLoop"
	_ambience_player.bus = "Ambience" if AudioServer.get_bus_index("Ambience") != -1 else "Master"
	_ambience_player.volume_db = -14.0
	add_child(_ambience_player)
	_refresh_ambient_stream()


func _refresh_ambient_stream() -> void:
	if _ambience_player == null:
		return
	var night_now: bool = has_node("/root/GameState") and bool(get_node("/root/GameState").is_night())
	_ambience_night_mode = night_now
	var cue_id := "jungle_ambience_night" if night_now else "jungle_ambience_day"
	var strm: AudioStream = null
	var p_str: String = str(cue_paths.get(cue_id, ""))
	if not p_str.is_empty() and ResourceLoader.exists(p_str):
		strm = ResourceLoader.load(p_str) as AudioStream
	elif procedural_fallback_enabled:
		var wav := _synthesize_placeholder_wav(cue_id)
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = int(wav.data.size() / 2)
		strm = wav
	if strm != null:
		_ambience_player.stream = strm
		_ambience_player.play()


func _physics_process(delta: float) -> void:
	if DisplayServer.get_name().to_lower().contains("headless") or _ambience_player == null:
		return
	_ambience_poll_timer += delta
	if _ambience_poll_timer < 0.45:
		return
	_ambience_poll_timer = 0.0
	var night_now: bool = has_node("/root/GameState") and bool(get_node("/root/GameState").is_night())
	if night_now != _ambience_night_mode:
		_refresh_ambient_stream()

	# DS3-Q4-A & O18: Jungle drops dead-silent within 35m of alerted/hunting primates as diegetic threat cue!
	var danger_close := false
	if is_inside_tree():
		var players := get_tree().get_nodes_in_group("player")
		if not players.is_empty() and players[0] is Node3D:
			var p_pos := (players[0] as Node3D).global_position
			for n: Node in get_tree().get_nodes_in_group("primates"):
				if n is PrimateAgent:
					var ape := n as PrimateAgent
					if ape.state != PrimateAgent.AIState.DEAD and not ape.is_passive_wounded:
						if ape.state in [PrimateAgent.AIState.TERRITORIAL_WARNING, PrimateAgent.AIState.INVESTIGATE_SOUND, PrimateAgent.AIState.COMBAT_TACTICAL, PrimateAgent.AIState.SILENT_RAID_CAMP]:
							if ape.global_position.distance_to(p_pos) <= 35.0:
								danger_close = true
								break
	ambience_ducked_for_danger = danger_close
	var target_db := -40.0 if danger_close else -14.0
	_ambience_player.volume_db = lerpf(_ambience_player.volume_db, target_db, 0.35)


## Controls the Unreliable Audio Twist on `PrimateBus`:
## - Tier 0 (Act I): Heavy pitch-drop + distortion + low-pass -> apes sound monstrous
## - Tier 1 (Act II): Mild pitch-drop, distortion disabled -> unsettlingly realistic
## - Tier 2 (Act III): All filters bypassed -> raw, heartbreaking primate screams & cries
func set_audio_upgrade_tier(tier: int) -> Dictionary:
	current_audio_tier = clampi(tier, 0, 2)
	var state := {
		"tier": current_audio_tier,
		"bus_found": false,
		"pitch_enabled": current_audio_tier < 2,
		"distortion_enabled": current_audio_tier == 0,
		"lowpass_enabled": current_audio_tier < 2,
	}

	var bus_idx := AudioServer.get_bus_index(PRIMATE_BUS_NAME)
	if bus_idx == -1:
		return state

	state["bus_found"] = true
	var fx_count := AudioServer.get_bus_effect_count(bus_idx)
	if fx_count >= 1:
		AudioServer.set_bus_effect_enabled(bus_idx, 0, state["pitch_enabled"])
		var pitch_fx := AudioServer.get_bus_effect(bus_idx, 0)
		if pitch_fx is AudioEffectPitchShift:
			pitch_fx.pitch_scale = 0.78 if current_audio_tier == 0 else 0.91
	if fx_count >= 2:
		AudioServer.set_bus_effect_enabled(bus_idx, 1, state["distortion_enabled"])
	if fx_count >= 3:
		AudioServer.set_bus_effect_enabled(bus_idx, 2, state["lowpass_enabled"])
		var lp_fx := AudioServer.get_bus_effect(bus_idx, 2)
		if lp_fx is AudioEffectLowPassFilter:
			lp_fx.cutoff_hz = 2400.0 if current_audio_tier == 0 else 6000.0
	return state


func play_cue(cue_id: String, world_pos: Vector3 = Vector3.ZERO, loudness: float = 0.0, bus: String = "SFX") -> bool:
	recent_cue_log.append({
		"cue_id": cue_id,
		"pos": world_pos,
		"loudness": loudness,
		"bus": bus,
	})
	if recent_cue_log.size() > 64:
		recent_cue_log.pop_front()

	EventBus.audio_cue_requested.emit(cue_id, world_pos, loudness)

	# RV-08: Only loud player-side hazard cues register noise alerts on the IslandBlackboard
	const PLAYER_NOISE_HAZARD_CUES := ["rifle_shot", "shotgun_blast", "flare_pop", "wp_ignite", "grenade_explosion", "supply_pod_boom", "corpse_sizzle"]
	if loudness > 0.25 and bus != PRIMATE_BUS_NAME and PLAYER_NOISE_HAZARD_CUES.has(cue_id) and has_node("/root/IslandBlackboard"):
		get_node("/root/IslandBlackboard").register_world_hazard(world_pos, "noise", clampf(loudness, 0.0, 1.0))

	var stream: AudioStream = get_or_synthesize_stream(cue_id)
	if stream == null:
		return false

	# Headless regression runs verify synthesis & logging without allocating unplayed AudioStreamPlayer3D voices
	if DisplayServer.get_name().to_lower().contains("headless"):
		return true

	_prune_finished_players()
	if _active_players.size() >= MAX_CONCURRENT_PLAYERS:
		var oldest: AudioStreamPlayer3D = _active_players.pop_front()
		if is_instance_valid(oldest):
			oldest.stop()
			oldest.queue_free()

	var player := AudioStreamPlayer3D.new()
	player.stream = stream
	player.bus = bus if AudioServer.get_bus_index(bus) != -1 else "Master"
	player.position = world_pos
	player.max_distance = 180.0 if loudness >= 0.7 else 95.0
	player.unit_size = 12.0 if loudness >= 0.7 else 7.0
	player.volume_db = lerpf(-10.0, 0.0, clampf(loudness, 0.15, 1.0))
	player.finished.connect(func() -> void:
		_active_players.erase(player)
		if is_instance_valid(player):
			player.queue_free()
	)
	add_child(player)
	_active_players.append(player)
	player.play()
	return true


## Plays a cousin-recorded "Voice" radio handler line from `res://assets/audio/voice/<line_id>.ogg` (or `.wav`)
## routed through the `RadioVoice` military band-pass filter bus, falling back to a quiet radio squelch chirp.
func play_voice_recording(line_id: String) -> bool:
	if DisplayServer.get_name().to_lower().contains("headless"):
		return true
	for ext: String in [".ogg", ".wav", ".mp3"]:
		var voice_path := "res://assets/audio/voice/%s%s" % [line_id, ext]
		if ResourceLoader.exists(voice_path):
			var vstream := ResourceLoader.load(voice_path)
			if vstream is AudioStream:
				var vp := AudioStreamPlayer.new()
				vp.stream = vstream as AudioStream
				vp.bus = "RadioVoice" if AudioServer.get_bus_index("RadioVoice") != -1 else "Master"
				vp.finished.connect(vp.queue_free)
				add_child(vp)
				vp.play()
				return true
	# Subtle non-positional comms squelch until `.ogg` file is dropped in
	var fallback := get_or_synthesize_stream("radio_tripwire_chirp")
	if fallback != null:
		var sq := AudioStreamPlayer.new()
		sq.stream = fallback
		sq.volume_db = -14.0
		sq.pitch_scale = 1.25
		sq.bus = "RadioVoice" if AudioServer.get_bus_index("RadioVoice") != -1 else "Master"
		sq.finished.connect(sq.queue_free)
		add_child(sq)
		sq.play()
	return false


func get_or_synthesize_stream(cue_id: String) -> AudioStream:
	# 1) Real user-supplied .ogg/.wav files in res://assets/audio/ ALWAYS take priority!
	var path: String = str(cue_paths.get(cue_id, ""))
	if not path.is_empty() and ResourceLoader.exists(path):
		var loaded := ResourceLoader.load(path)
		if loaded is AudioStream:
			return loaded as AudioStream

	# 2) Procedural placeholder AudioStreamWAV fallback (cached in RAM)
	if not procedural_fallback_enabled:
		return null
	if _synth_cache.has(cue_id):
		return _synth_cache[cue_id] as AudioStream

	var wav := _synthesize_placeholder_wav(cue_id)
	if wav != null:
		_synth_cache[cue_id] = wav
	return wav


func _prune_finished_players() -> void:
	var kept: Array[AudioStreamPlayer3D] = []
	for p: AudioStreamPlayer3D in _active_players:
		if is_instance_valid(p) and p.playing:
			kept.append(p)
		elif is_instance_valid(p):
			p.queue_free()
	_active_players = kept


func _synthesize_placeholder_wav(cue_id: String) -> AudioStreamWAV:
	var duration_sec: float = 0.35
	match cue_id:
		"rifle_shot": duration_sec = 0.30
		"shotgun_blast": duration_sec = 0.46
		"machete_swing": duration_sec = 0.18
		"flare_pop": duration_sec = 0.42
		"wp_ignite": duration_sec = 0.65
		"grenade_explosion": duration_sec = 0.75
		"supply_pod_boom": duration_sec = 0.58
		"radio_tripwire_chirp": duration_sec = 0.36
		"generator_hum": duration_sec = 0.42
		"cryo_crack_warning": duration_sec = 0.45
		"camp_relocate": duration_sec = 0.38
		"chimp_alarm": duration_sec = 0.55
		"siamang_boom": duration_sec = 0.70
		"gorilla_chest_beat": duration_sec = 0.60
		"gorilla_charge": duration_sec = 0.62
		"wounded_ape_whimper": duration_sec = 0.72
		"thunderclap": duration_sec = 0.92
		"rain_ambience": duration_sec = 0.85
		"water_splash": duration_sec = 0.34
		"water_swim": duration_sec = 0.45
		"siamang_grief_wail": duration_sec = 0.88
		"gibbon_mimic_voice": duration_sec = 0.56
		"orangutan_long_call": duration_sec = 0.82
		"hornet_buzz": duration_sec = 0.65
		"rope_bridge_snap": duration_sec = 0.52
		"fence_shatter": duration_sec = 0.46
		"rock_clack": duration_sec = 0.16
		"machete_brush_cut": duration_sec = 0.24
		"corpse_sizzle": duration_sec = 0.68
		"parachute_rustle": duration_sec = 0.50
		"player_hurt": duration_sec = 0.24
		"player_heartbeat": duration_sec = 0.32
		"stealth_spotted_sting": duration_sec = 0.42
		"hit_headshot_crunch": duration_sec = 0.14
		"hit_armor_clank": duration_sec = 0.16
		"jungle_ambience_day": duration_sec = 2.40
		"jungle_ambience_night": duration_sec = 2.40
		_: duration_sec = 0.28

	var total_samples: int = maxi(256, int(duration_sec * float(SYNTH_MIX_RATE)))
	var is_ambience_loop: bool = cue_id == "jungle_ambience_day" or cue_id == "jungle_ambience_night"
	var fade_len: int = mini(total_samples / 4, int(0.12 * float(SYNTH_MIX_RATE))) if is_ambience_loop else 0
	var gen_samples: int = total_samples + fade_len
	var data := PackedByteArray()
	data.resize(total_samples * 2)

	var rng := RandomNumberGenerator.new()
	rng.seed = hash(cue_id)
	var phase: float = 0.0
	var phase2: float = 0.0
	var lp_prev: float = 0.0
	var float_buf := PackedFloat32Array()
	if is_ambience_loop:
		float_buf.resize(gen_samples)

	for i: int in range(gen_samples):
		var t: float = float(i) / float(SYNTH_MIX_RATE)
		var u: float = float(i) / float(total_samples)
		var sample: float = 0.0
		var noise: float = rng.randf_range(-1.0, 1.0)

		match cue_id:
			"rifle_shot":
				var env := exp(-t * 15.0)
				var crack := noise * exp(-t * 38.0) * 0.85
				var punch := sin(TAU * (155.0 * exp(-t * 8.0)) * t) * exp(-t * 14.0) * 0.65
				sample = (crack + punch + noise * 0.25 * env) * 0.9

			"shotgun_blast":
				var boom := sin(TAU * (88.0 * exp(-t * 4.5)) * t) * exp(-t * 8.0) * 0.85
				lp_prev = lerpf(lp_prev, noise, 0.35)
				sample = (boom + lp_prev * exp(-t * 9.5) * 0.95) * 0.95

			"machete_swing":
				var env := sin(PI * u)
				lp_prev = lerpf(lp_prev, noise, 0.22 + 0.35 * u)
				sample = lp_prev * env * 0.55

			"flare_pop":
				var pop := sin(TAU * (260.0 * exp(-t * 18.0)) * t) * exp(-t * 25.0) * 0.75
				var hiss := noise * clampf(t * 8.0, 0.0, 1.0) * (1.0 - u) * 0.38
				sample = pop + hiss

			"wp_ignite":
				var burst := sin(TAU * 110.0 * t) * exp(-t * 12.0) * 0.7
				var crackle := (noise if absf(noise) > 0.65 else noise * 0.35) * (1.0 - u * 0.7) * 0.65
				sample = burst + crackle

			"grenade_explosion":
				var sub := sin(TAU * (52.0 * exp(-t * 2.5)) * t) * exp(-t * 4.2) * 0.9
				lp_prev = lerpf(lp_prev, noise, 0.2)
				sample = (sub + lp_prev * exp(-t * 5.0) * 0.85) * 0.95

			"supply_pod_boom":
				var thud := sin(TAU * (75.0 * exp(-t * 6.0)) * t) * exp(-t * 7.0) * 0.8
				var beep := sin(TAU * 1320.0 * t) * (0.3 if (t > 0.22 and t < 0.30) or (t > 0.36 and t < 0.44) else 0.0)
				sample = thud + beep

			"radio_tripwire_chirp":
				var static_env := 0.25 if t < 0.09 else 0.05
				var chirp1 := sin(TAU * 1850.0 * t) * (0.55 if t >= 0.08 and t <= 0.16 else 0.0)
				var chirp2 := sin(TAU * 2420.0 * t) * (0.55 if t >= 0.21 and t <= 0.30 else 0.0)
				sample = noise * static_env + chirp1 + chirp2

			"generator_hum":
				var pulse := 0.6 + 0.4 * sin(TAU * 14.0 * t)
				sample = (sin(TAU * 58.0 * t) * 0.5 + sin(TAU * 116.0 * t) * 0.25 + noise * 0.08) * pulse * sin(PI * u)

			"cryo_crack_warning":
				var crack := noise * exp(-t * 55.0) * 0.85
				var alarm := sin(TAU * 2150.0 * t) * (0.45 if (t > 0.10 and t < 0.20) or (t > 0.26 and t < 0.36) else 0.0)
				sample = crack + alarm

			"camp_relocate":
				var snap := noise * exp(-t * 24.0) * 0.5
				var clack := sin(TAU * 420.0 * t) * exp(-absf(t - 0.18) * 40.0) * 0.5
				sample = snap + clack

			"chimp_alarm":
				# Escalating pant-hoot / shriek harmonic series -> monstrous at Tier 0, raw primate at Tier 2!
				var freq := 480.0 + 960.0 * pow(u, 1.35) + sin(TAU * 24.0 * t) * 65.0
				phase += TAU * freq / float(SYNTH_MIX_RATE)
				phase2 += TAU * (freq * 1.98) / float(SYNTH_MIX_RATE)
				var env := sin(PI * u) * (0.55 + 0.45 * sin(TAU * 11.0 * t))
				sample = (sin(phase) * 0.55 + sin(phase2) * 0.30 + noise * 0.18) * env

			"siamang_boom":
				# Deep resonant inflatable vocal-sac boom rising into treetop call
				var freq := 185.0 + 290.0 * pow(sin(PI * u), 2.0)
				phase += TAU * freq / float(SYNTH_MIX_RATE)
				phase2 += TAU * (freq * 0.5) / float(SYNTH_MIX_RATE)
				var env := sin(PI * u)
				sample = (sin(phase) * 0.55 + sin(phase2) * 0.40) * env

			"gorilla_chest_beat":
				# 4 rapid hollow resonant drum-thumps
				var beat_phase := fmod(t, 0.14)
				var beat_env := exp(-beat_phase * 28.0) * (1.0 - u * 0.35)
				var freq := 115.0 * exp(-beat_phase * 5.0)
				sample = (sin(TAU * freq * beat_phase) * 0.8 + sin(TAU * freq * 2.1 * beat_phase) * 0.25) * beat_env

			"gorilla_charge":
				# Deep guttural silverback roar
				var freq := 130.0 + 75.0 * sin(PI * u) + sin(TAU * 34.0 * t) * 28.0
				phase += TAU * freq / float(SYNTH_MIX_RATE)
				phase2 += TAU * (freq * 2.03) / float(SYNTH_MIX_RATE)
				var env := sin(PI * u)
				lp_prev = lerpf(lp_prev, noise, 0.25)
				sample = (tanh(sin(phase) * 2.2) * 0.55 + sin(phase2) * 0.22 + lp_prev * 0.35) * env

			"wounded_ape_whimper":
				# Soft, trembling descending cry inside Act III Heartland Sanctuary Caves
				var freq := lerpf(760.0, 340.0, u) + sin(TAU * 8.5 * t) * 24.0
				phase += TAU * freq / float(SYNTH_MIX_RATE)
				var env := sin(PI * u) * (0.75 + 0.25 * sin(TAU * 5.0 * t))
				sample = (sin(phase) * 0.55 + sin(phase * 2.0) * 0.14 + noise * 0.05) * env * 0.65

			"thunderclap":
				var crack := noise * exp(-t * 14.0) * 0.85
				lp_prev = lerpf(lp_prev, noise, 0.10)
				var rumble := (sin(TAU * (46.0 + 18.0 * sin(t * 4.0)) * t) * 0.6 + lp_prev * 0.7) * exp(-t * 2.4)
				sample = clampf(crack + rumble, -1.0, 1.0)

			"rain_ambience":
				lp_prev = lerpf(lp_prev, noise, 0.32)
				sample = lp_prev * sin(PI * u) * 0.28

			"water_splash", "water_swim":
				lp_prev = lerpf(lp_prev, noise, 0.24 + 0.2 * sin(TAU * 9.0 * t))
				var bubble := sin(TAU * (240.0 + 180.0 * u) * t) * exp(-t * 9.0) * 0.25
				sample = (lp_prev * exp(-t * 5.5) * 0.65 + bubble)

			"siamang_grief_wail":
				# Piercing heartbreaking high-harmonic wail that cuts even through Tier-0 filter!
				var freq := lerpf(1380.0, 620.0, pow(u, 0.8)) + sin(TAU * 13.0 * t) * 48.0
				phase += TAU * freq / float(SYNTH_MIX_RATE)
				sample = (sin(phase) * 0.65 + sin(phase * 1.5) * 0.28) * sin(PI * u)

			"gibbon_mimic_voice":
				var f1 := 520.0 if t < 0.26 else 740.0
				phase += TAU * (f1 + sin(TAU * 19.0 * t) * 35.0) / float(SYNTH_MIX_RATE)
				sample = (sin(phase) * 0.5 + noise * 0.12) * sin(PI * u)

			"orangutan_long_call":
				var pulse := 0.5 + 0.5 * sin(TAU * 3.8 * t)
				phase += TAU * (142.0 - 32.0 * u) / float(SYNTH_MIX_RATE)
				sample = (tanh(sin(phase) * 2.0) * 0.72 + noise * 0.08) * pulse * sin(PI * u)

			"hornet_buzz":
				phase += TAU * (195.0 + sin(TAU * 28.0 * t) * 22.0) / float(SYNTH_MIX_RATE)
				sample = (tanh(sin(phase) * 3.2) * 0.45 + noise * 0.12) * sin(PI * u)

			"rope_bridge_snap", "fence_shatter":
				var snap := noise * exp(-t * 28.0) * 0.95
				var creak := sin(TAU * (310.0 * exp(-t * 7.0)) * t) * exp(-t * 8.5) * 0.6
				sample = snap + creak

			"rock_clack":
				sample = (sin(TAU * 920.0 * t) * 0.55 + noise * 0.45) * exp(-t * 36.0)

			"machete_brush_cut":
				lp_prev = lerpf(lp_prev, noise, 0.48)
				sample = (lp_prev * 0.7 + sin(TAU * 520.0 * t) * 0.2) * exp(-t * 14.0)

			"corpse_sizzle":
				var crackle := (noise if absf(noise) > 0.55 else noise * 0.2) * sin(PI * u) * 0.65
				sample = crackle

			"parachute_rustle":
				lp_prev = lerpf(lp_prev, noise, 0.18)
				sample = lp_prev * sin(PI * u) * 0.48

			"player_hurt":
				var punch := sin(TAU * (120.0 * exp(-t * 14.0)) * t) * exp(-t * 16.0) * 0.85
				lp_prev = lerpf(lp_prev, noise, 0.30)
				sample = clampf(punch + lp_prev * exp(-t * 18.0) * 0.55, -1.0, 1.0)

			"player_heartbeat":
				var b1 := sin(TAU * 54.0 * t) * exp(-t * 22.0)
				var dt2 := t - 0.15
				var b2 := (sin(TAU * 48.0 * dt2) * exp(-dt2 * 24.0) * 0.82) if dt2 > 0.0 else 0.0
				sample = (b1 + b2) * 0.72

			"stealth_spotted_sting":
				phase += TAU * lerpf(620.0, 290.0, u) / float(SYNTH_MIX_RATE)
				sample = (tanh(sin(phase) * 2.5) * 0.6 + noise * 0.15) * exp(-t * 4.5)

			"hit_headshot_crunch":
				var tick := sin(TAU * 1650.0 * t) * exp(-t * 42.0) * 0.65
				sample = tick + noise * exp(-t * 48.0) * 0.55

			"hit_armor_clank":
				sample = (sin(TAU * 1240.0 * t) * 0.55 + sin(TAU * 1890.0 * t) * 0.35) * exp(-t * 26.0)

			"jungle_ambience_day":
				lp_prev = lerpf(lp_prev, noise, 0.08)
				var cicada := sin(TAU * (3100.0 + sin(TAU * 6.0 * t) * 240.0) * t) * (0.04 + 0.03 * sin(TAU * 1.4 * t))
				sample = clampf(lp_prev * 0.14 + cicada, -0.5, 0.5)

			"jungle_ambience_night":
				lp_prev = lerpf(lp_prev, noise, 0.05)
				var cricket := sin(TAU * 2250.0 * t) * (0.05 if fmod(t, 0.48) < 0.08 else 0.0)
				sample = clampf(lp_prev * 0.12 + cricket, -0.5, 0.5)

			_:
				sample = sin(TAU * 440.0 * t) * exp(-t * 10.0) * 0.4

		if is_ambience_loop:
			float_buf[i] = sample
		else:
			var clamped_i16: int = clampi(int(clampf(sample, -1.0, 1.0) * 32767.0), -32768, 32767)
			data[i * 2] = clamped_i16 & 0xFF
			data[i * 2 + 1] = (clamped_i16 >> 8) & 0xFF

	if is_ambience_loop:
		# Smooth sinusoidal boundary crossfade (RV-26) between continuous tail and head for click-free LOOP_FORWARD
		for k: int in range(fade_len):
			var alpha: float = 0.5 * (1.0 - cos(PI * float(k) / float(maxi(1, fade_len))))
			float_buf[k] = lerpf(float_buf[total_samples + k], float_buf[k], alpha)
		for i: int in range(total_samples):
			var clamped_i16: int = clampi(int(clampf(float_buf[i], -1.0, 1.0) * 32767.0), -32768, 32767)
			data[i * 2] = clamped_i16 & 0xFF
			data[i * 2 + 1] = (clamped_i16 >> 8) & 0xFF

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SYNTH_MIX_RATE
	wav.stereo = false
	wav.data = data
	return wav
