class_name VoiceHandlerDirector
extends Node

## Dynamic Behavioral "Voice" Radio Handler (`Q7.2`, `Q4.1`, `Q4.2`, `Q5.2`).
## - Responds dynamically to how the player behaves on Pelagus Island:
##   1) **Cold Weapon / Refusal to Shoot Peaceful Apes (`Q7.2`)**: Manipulative corporate debt & medical-bill
##      pressure when you observe bluffing apes and walk away without pulling the trigger!
##   2) **High `Troop Paranoia` Gaslighting (`Q4.1`)**: Frames the animals' fear of missing troop mates
##      as *"Stage-3 Strain-09 neurological degeneration."*
##   3) **Corpse Sterilization Approval (`Q4.2`)**: Praises torching dead corpses as *"clearing viral vectors."*
##   4) **Heavy Machete Brush-Clearing Commentary (`Q5.2`)**: Reacts when you hack firing lanes through jungle brush.
##   5) **High-Lethality vs. Pacifist Suspicion**: Shifts tone based on kill count!
## - Automatically routes every `line_id` through `AudioDirector.play_voice_recording(line_id)` on the
##   `RadioVoice` walkie-talkie filter bus so cousin-recorded `.ogg` files drop right in with zero code edits!

const MIN_COOLDOWN_BETWEEN_LINES_SEC: float = 48.0

var player_ref: PlayerController = null
var _cooldown_sec: float = 26.0
var _cold_weapon_near_ape_sec: float = 0.0
var _cold_idx: int = 0
var _paranoia_idx: int = 0
var _sterilize_idx: int = 0
var _played_brush_line: bool = false
var _played_adapt_cues: Dictionary = {}

const ADAPTATION_MICRO_TAUNTS: Dictionary = {
	"MUD_THERMAL_MASK": {
		"id": "voice_adapt_mud_01",
		"text": "Watch your thermal sweep, 409—that Tapanuli coated itself in cold river mud. Instinctive fever cooling... nothing more. Put a round through the silhouette.",
	},
	"DISARM_AND_RELOCATE_TRAP": {
		"id": "voice_adapt_trap_01",
		"text": "Heads up, Contractor—one of the orangutans just pried up your perimeter trap without tripping the spring. Watch your own boots on the trail.",
	},
	"SHIELD_WITH_SCRAP": {
		"id": "voice_adapt_shield_01",
		"text": "It's holding corrugated ruin scrap over its chest to stop light rounds. Flank behind its shoulder or switch to heavy buckshot.",
	},
	"MIMIC_AUDIO_LURE": {
		"id": "voice_adapt_mimic_01",
		"text": "Ignore that distress whistle in the brush, 409—there are no other survivors in your sector. The troop is baiting your sightline.",
	},
}

const COLD_WEAPON_LINES: Array[Dictionary] = [
	{
		"id": "voice_cold_gun_01",
		"text": "Why is your rifle cold, 409? St. Jude Medical just flagged another final-notice collection on your file—stop staring at them and pull the trigger.",
	},
	{
		"id": "voice_cold_gun_02",
		"text": "Don't let their chest-beating bluff fool you, Contractor. Stage-2 Strain-09 mimics territorial posture right before a frenzy. Put it down and pull my sample.",
	},
	{
		"id": "voice_cold_gun_03",
		"text": "Aethelgard isn't paying five million dollars for wildlife photography, 409. Chamber a round or we deploy Contractor #410.",
	},
]

const PARANOIA_GASLIGHT_LINES: Array[Dictionary] = [
	{
		"id": "voice_paranoia_01",
		"text": "Telemetry shows elevated agitation across the canopy—see how jumpy and paranoid that troop is? Classic Stage-3 Strain-09 cortical decay.",
	},
	{
		"id": "voice_paranoia_02",
		"text": "They're checking bushes and hooting at shadows because the pathogen is rotting their nervous system, 409. Keep sanitizing the sector cleanly.",
	},
]

const CORPSE_STERILIZE_LINES: Array[Dictionary] = [
	{
		"id": "voice_sterilize_01",
		"text": "Smart move torching the carcass, 409. Incinerating dead carriers stops spore shedding—+$25 Bio-Containment bonus logged. Watch for patrols drawn to the smoke.",
	},
	{
		"id": "voice_sterilize_02",
		"text": "Vector sterilized. Ash leaves zero viral load—and zero ballistic signatures for the rest of the troop to study.",
	},
]


func _ready() -> void:
	name = "VoiceHandlerDirector"
	EventBus.bounty_awarded.connect(_on_bounty_awarded)
	EventBus.policy_updated.connect(_on_policy_updated_micro_taunt)


func _on_policy_updated_micro_taunt(_species_id: String, _state: String, tactic: String, new_weight: float) -> void:
	## Zero UI Adaptation Pop-Ups (`GEMINI.md` Section 4): Telegraph AI learning strictly via world cues + sparse rate-limited Voice micro-taunts!
	if GameState.eradication_hud_revealed or _cooldown_sec > 0.0 or new_weight < 0.24:
		return
	if ADAPTATION_MICRO_TAUNTS.has(tactic) and not _played_adapt_cues.has(tactic):
		_played_adapt_cues[tactic] = true
		var entry: Dictionary = ADAPTATION_MICRO_TAUNTS[tactic]
		trigger_voice_line(str(entry["id"]), str(entry["text"]), 6.2)


func _physics_process(delta: float) -> void:
	if player_ref == null or not is_inside_tree() or not GameState.active_ending_id.is_empty():
		return
	if GameState.eradication_hud_revealed:
		return # Stop corporate Strain-09 gaslighting once Act III exposes the lie!

	_cooldown_sec = maxf(0.0, _cooldown_sec - delta)

	# Track Cold-Weapon Hesitation near peaceful/bluffing primates (`Q7.2`)!
	var near_live_ape := false
	for n: Node in get_tree().get_nodes_in_group("primates"):
		if n is PrimateAgent:
			var ape: PrimateAgent = n
			if ape.state in [PrimateAgent.AIState.PATROL_NATURAL, PrimateAgent.AIState.TERRITORIAL_WARNING] and not ape.is_passive_wounded:
				if ape.global_position.distance_to(player_ref.global_position) <= 36.0:
					near_live_ape = true
					break

	if near_live_ape and player_ref.time_since_last_shot_sec >= 25.0:
		_cold_weapon_near_ape_sec += delta
	else:
		_cold_weapon_near_ape_sec = maxf(0.0, _cold_weapon_near_ape_sec - delta * 0.4)

	if _cooldown_sec > 0.0:
		return

	# Priority 1: Cold Weapon Psychological Debt Pressure (`Q7.2`)
	if _cold_weapon_near_ape_sec >= 32.0:
		_cold_weapon_near_ape_sec = 0.0
		var entry: Dictionary = COLD_WEAPON_LINES[_cold_idx % COLD_WEAPON_LINES.size()]
		_cold_idx += 1
		trigger_voice_line(str(entry["id"]), str(entry["text"]), 6.8)
		return

	# Priority 2: High Troop Paranoia Gaslighting (`Q4.1`)
	var local_paranoia := IslandBlackboard.get_paranoia_at(player_ref.global_position)
	if local_paranoia >= 0.42 and not IslandBlackboard.is_species_provoked_at("common_chimpanzee", player_ref.global_position):
		var p_entry: Dictionary = PARANOIA_GASLIGHT_LINES[_paranoia_idx % PARANOIA_GASLIGHT_LINES.size()]
		_paranoia_idx += 1
		trigger_voice_line(str(p_entry["id"]), str(p_entry["text"]), 6.5)
		return

	# Priority 3: Witnessed Physical Primate Adaptation Micro-Taunts (mud coat, carried trap, scrap buckler — zero UI pop-ups!)
	for n_a: Node in get_tree().get_nodes_in_group("primates"):
		if n_a is PrimateAgent:
			var ape_a := n_a as PrimateAgent
			if ape_a.state == PrimateAgent.AIState.DEAD or ape_a.global_position.distance_to(player_ref.global_position) > 38.0:
				continue
			var cue_key := ""
			if ape_a.is_mud_masked and not _played_adapt_cues.has("MUD_THERMAL_MASK"):
				cue_key = "MUD_THERMAL_MASK"
			elif not ape_a.carried_disarmed_trap_id.is_empty() and not _played_adapt_cues.has("DISARM_AND_RELOCATE_TRAP"):
				cue_key = "DISARM_AND_RELOCATE_TRAP"
			elif ape_a.is_shielded_with_scrap and not _played_adapt_cues.has("SHIELD_WITH_SCRAP"):
				cue_key = "SHIELD_WITH_SCRAP"
			if not cue_key.is_empty():
				_played_adapt_cues[cue_key] = true
				var a_entry: Dictionary = ADAPTATION_MICRO_TAUNTS[cue_key]
				trigger_voice_line(str(a_entry["id"]), str(a_entry["text"]), 6.2)
				return

	# Priority 4: Heavy Machete Brush-Clearing Reaction (`Q5.2`)
	if not _played_brush_line and get_tree().current_scene is PelagusIslandBuilder:
		var fs := (get_tree().current_scene as PelagusIslandBuilder).foliage_streamer
		if fs != null and fs.get_disturbance_at(player_ref.global_position, 24.0) >= 0.75:
			_played_brush_line = true
			trigger_voice_line(
				"voice_brush_clear_01",
				"Hacking clear firing lanes with that Machete? Practical, 409—just remember the patrols notice freshly cut bamboo and won't walk down your funnel twice.",
				6.5
			)


func _on_bounty_awarded(_amount: int, reason: String) -> void:
	if reason == "STRAIN-09 VECTOR STERILIZED" and _cooldown_sec <= 12.0:
		var s_entry: Dictionary = CORPSE_STERILIZE_LINES[_sterilize_idx % CORPSE_STERILIZE_LINES.size()]
		_sterilize_idx += 1
		trigger_voice_line(str(s_entry["id"]), str(s_entry["text"]), 5.8)


func trigger_voice_line(line_id: String, subtitle_text: String, duration_sec: float = 6.0) -> void:
	_cooldown_sec = MIN_COOLDOWN_BETWEEN_LINES_SEC
	if has_node("/root/AudioDirector"):
		get_node("/root/AudioDirector").play_voice_recording(line_id)
	EventBus.radio_voice_line.emit("VOICE", subtitle_text, duration_sec)
