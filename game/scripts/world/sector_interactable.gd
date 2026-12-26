class_name SectorInteractable
extends StaticBody3D

## Modular interactive objective & linear sector transition prop.
## Types:
## - `sector_gate`: Advances to next linear sector (or reopens Sectors 1-3 on Cryo-Cooler break!)
## - `dead_alpha_inspection`: Act III neurotoxin injector reveal inside Heartland Caves
## - `clean_sweep_nest`: Completes Protocol Clean Sweep (Bad Ending path)
## - `extraction_chopper`: Extracts for $5M payout (Ending 1)
## - `satellite_relay`: Uploads raw bodycam + Voice audio + clean primate data (Apex Witness Step 1)
## - `lz_ambush_crates`: Rigs corporate crates/traps so learning apes ambush mercs (Apex Witness Step 2)
## - `burning_atv`: Plants dog tags + tracker & slips into river rapids (Apex Witness Step 3 -> Ending 4!)

@export var interactable_type: String = "sector_gate"
@export var target_sector: int = 2
@export var target_scene_path: String = ""
@export var label_override: String = ""
@export var log_id: String = ""
@export var log_title: String = ""
@export var log_body: String = ""
@export var clue_species_id: String = ""
@export var clue_stage: int = 1
@export var clue_target_pos: Vector3 = Vector3.ZERO
@export var left_behind_has_bedroll: bool = false
@export var left_behind_has_cooler: bool = false
@export var dropped_case_vials: Dictionary = {}
@export var dropped_case_has_cooler: bool = false
@export var recovery_items: Array[String] = []
@export var recovery_ammo: Dictionary = {}
@export var behavior_species_id: String = ""
@export var behavior_clue_note: String = ""

var triggered: bool = false


func _ready() -> void:
	add_to_group("sector_interactables")


func interact(player: Node) -> bool:
	match interactable_type:
		"sector_gate":
			if not GameState.can_advance_to_sector(target_sector):
				EventBus.radio_voice_line.emit("SYSTEM", "Sector %d locked. Collect required sector samples (and finish Sample 9 Siege for Sector 5)." % target_sector, 4.5)
				return false
			# Persist player's bought weapons, ammo, backpack, trauma & carried Cryo-Case across sector transition!
			GameState.capture_player_state(player)
			GameState.advance_to_sector(target_sector)
			if not target_scene_path.is_empty() and is_inside_tree():
				get_tree().change_scene_to_file(target_scene_path)
			return true

		"dead_alpha_inspection":
			if not GameState.tier4_arsenal_unlocked:
				return false
			triggered = true
			GameState.discover_extractor_truth()
			EventBus.radio_voice_line.emit("PROTAGONIST", "Wait... this Sample Extractor isn't pulling blood. It's a targeted neurotoxin injector. There was never any virus.", 7.0)
			return true

		"clean_sweep_nest":
			if not GameState.tier4_arsenal_unlocked:
				return false
			# Fixes O14: Cannot click-bypass Act III Sanctuary Cave moral choice while living wounded apes still shelter there!
			var alive_sanctuary := 0
			if is_inside_tree():
				for w: Node in get_tree().get_nodes_in_group("passive_sanctuary_apes"):
					if w is PrimateAgent and (w as PrimateAgent).state != PrimateAgent.AIState.DEAD:
						alive_sanctuary += 1
			if alive_sanctuary > 0:
				EventBus.radio_voice_line.emit("PROTAGONIST", "There are still %d wounded apes bandaging each other inside the Sanctuary Cave. I can't just sign off Clean Sweep over their bodies..." % alive_sanctuary, 5.5)
				return false
			triggered = true
			GameState.clean_sweep_completed = true
			EventBus.radio_voice_line.emit("VOICE", "Protocol Clean Sweep confirmed. Zero heat signatures remaining. Board extraction chopper for payout.", 6.0)
			return true

		"extraction_chopper":
			if GameState.clean_sweep_completed:
				triggered = true
				GameState.extracted_for_payout = true
				GameState.evaluate_ending()
				return true
			EventBus.radio_voice_line.emit("VOICE", "Complete Protocol Clean Sweep before boarding extraction.", 4.0)
			return false

		"satellite_relay":
			if not GameState.extractor_truth_discovered:
				EventBus.radio_voice_line.emit("SYSTEM", "Inspect the dead Alpha & Sample Extractor in the Heartland Caves first.", 4.5)
				return false
			triggered = true
			GameState.satellite_uplink_sent = true
			EventBus.radio_voice_line.emit("SYSTEM", "GLOBAL UPLINK COMPLETE — Raw bodycam, Voice logs & clean primate biometrics transmitted to UN / Press!", 6.5)
			return true

		"lz_ambush_crates":
			if not GameState.satellite_uplink_sent:
				EventBus.radio_voice_line.emit("SYSTEM", "Broadcast the Satellite Relay uplink before springing the Landing Zone ambush.", 4.5)
				return false
			triggered = true
			GameState.lz_ambush_rigged = true
			# Alert Sanitation operatives AND spawn surviving learning apes to physically ambush them at the LZ!
			if is_inside_tree():
				var mercs: Array[SanitationOperative] = []
				for merc: Node in get_tree().get_nodes_in_group("sanitation_squad"):
					if merc is SanitationOperative and not (merc as SanitationOperative).is_dead:
						var m: SanitationOperative = merc
						m.is_ambushed_by_apes = true
						mercs.append(m)
				if not mercs.is_empty() and get_tree().current_scene != null:
					var ambush_species: Array[String] = ["common_chimpanzee", "western_chimpanzee", "western_lowland_gorilla"]
					for i: int in range(ambush_species.size()):
						var ambusher := PrimateAgent.new()
						ambusher.species_id = ambush_species[i]
						ambusher.ambush_merc_target = mercs[i % mercs.size()]
						ambusher.add_to_group("lz_ambush_apes")
						get_tree().current_scene.add_child(ambusher)
						ambusher.global_position = mercs[i % mercs.size()].global_position + Vector3(-9.0 + float(i) * 4.5, 0.0, 10.0)
						ambusher.nest_position = ambusher.global_position
						ambusher.state = PrimateAgent.AIState.COMBAT_TACTICAL
			EventBus.radio_voice_line.emit("PROTAGONIST", "Traps & stolen crates set at the LZ. The surviving apes are hitting Aethelgard's Sanitation Squad right now!", 6.0)
			return true

		"burning_atv":
			if not (GameState.extractor_truth_discovered and GameState.satellite_uplink_sent and GameState.lz_ambush_rigged):
				EventBus.radio_voice_line.emit("SYSTEM", "Complete Uplink and LZ Ambush before faking death at the river rapids.", 4.5)
				return false
			triggered = true
			GameState.death_faked = true
			GameState.evaluate_ending()
			return true

		"field_log":
			if log_id == "log_06_sanctuary_cave" and not GameState.tier4_arsenal_unlocked:
				return false
			triggered = true
			if not log_id.is_empty() and not GameState.read_field_logs.has(log_id):
				GameState.read_field_logs.append(log_id)
				GameState.add_credits(40)
				EventBus.bounty_awarded.emit(40, "INTEL LOG RECOVERED")
				GameState.register_map_circle(global_position, log_id, "log")
			if log_id == "log_06_sanctuary_cave":
				GameState.discover_extractor_truth()
			EventBus.field_log_opened.emit(log_title, log_body)
			return true

		"camp_tracking_terminal":
			# Also compile any 100%-researched Species Containment Profiles (`Q20` Combined Two-Stage Dossier!)
			var newly_compiled := GameState.compile_all_ready_containment_profiles()
			if not newly_compiled.is_empty():
				var nice := ", ".join(newly_compiled).replace("_", " ").capitalize()
				EventBus.radio_voice_line.emit("VOICE", "Containment Profile(s) compiled at Base Terminal (+$%d each): %s — Open [J] Dossier!" % [GameState.RESEARCH_COMPILATION_BOUNTY, nice], 5.5)
			EventBus.digital_tracking_map_requested.emit()
			return true

		"dropped_cryo_case":
			if player == null or not ("loadout" in player):
				return false
			player.loadout.pickup_cryo_case(dropped_case_vials)
			if dropped_case_has_cooler:
				player.loadout.carrying_cooler_unit = true
			EventBus.radio_voice_line.emit("SYSTEM", "Picked Portable Cryo-Case back up (%d Alpha vials)." % player.loadout.cryo_case_vials.size(), 3.0)
			queue_free()
			return true

		"death_recovery_pack":
			if player == null or not ("loadout" in player):
				return false
			var lo: InventoryLoadout = player.loadout
			for item_id: String in recovery_items:
				var mag: int = int(recovery_ammo.get(item_id, -1))
				lo.add_item_with_swap(item_id, mag)
			if left_behind_has_bedroll:
				lo.carrying_bedroll = true
			if left_behind_has_cooler:
				lo.carrying_cooler_unit = true
			if not dropped_case_vials.is_empty():
				lo.pickup_cryo_case(dropped_case_vials)
			EventBus.radio_voice_line.emit("SYSTEM", "Recovered your lost gear, weapons & Alpha vials from [RECOVERY PACK]!", 4.5)
			queue_free()
			return true

		"behavior_clue":
			triggered = true
			if not behavior_species_id.is_empty():
				GameState.add_credits(15)
				EventBus.bounty_awarded.emit(15, "BEHAVIOR ANOMALY LOGGED")
				var pct := GameState.record_species_behavior_observation(behavior_species_id, "field_clue", behavior_clue_note, 35)
				GameState.register_map_circle(global_position, behavior_species_id.to_upper(), "clue")
				EventBus.radio_voice_line.emit("SYSTEM", "Logged %s behavior trace (%d%% Research). Inspect [J] Dossier & compile at Base Camp Terminal!" % [behavior_species_id.replace("_", " ").capitalize(), pct], 5.0)
			queue_free()
			return true

		"left_behind_camp_gear":
			if player == null or not ("loadout" in player):
				return false
			if left_behind_has_bedroll:
				player.loadout.carrying_bedroll = true
			if left_behind_has_cooler:
				player.loadout.carrying_cooler_unit = true
			EventBus.radio_voice_line.emit("SYSTEM", "Packed left-behind Camp Gear onto harness! Hike to your active Forward Camp to install.", 4.5)
			queue_free()
			return true

		"alpha_clue_sign":
			triggered = true
			var prev_stage: int = int(GameState.discovered_alpha_clues.get(clue_species_id, 0))
			var next_stage: int = maxi(prev_stage + 1, clue_stage)
			next_stage = mini(3, next_stage)
			GameState.discovered_alpha_clues[clue_species_id] = next_stage
			GameState.register_map_circle(global_position, clue_species_id.to_upper(), "clue")
			EventBus.alpha_clue_inspected.emit(clue_species_id, next_stage, clue_target_pos)
			queue_free()
			return true

	return false


func get_interact_prompt() -> String:
	if not label_override.is_empty():
		return label_override
	match interactable_type:
		"sector_gate":
			var unlocked := GameState.can_advance_to_sector(target_sector)
			return "[E] Advance to Sector %d%s" % [target_sector, "" if unlocked else " (LOCKED)"]
		"dead_alpha_inspection":
			return "[E] Inspect Dead Alpha & Sample Extractor"
		"clean_sweep_nest":
			return "[E] Execute Protocol Clean Sweep (Sterilize Caves)"
		"extraction_chopper":
			return "[E] Board Extraction Chopper ($5,000,000 Payout)"
		"satellite_relay":
			return "[E] Hack Satellite Relay (Upload Raw Evidence to UN)"
		"lz_ambush_crates":
			return "[E] Rig LZ Crates & Traps for Ape Ambush"
		"burning_atv":
			return "[E] Plant Dog Tags on Burning ATV & Escape via Rapids"
		"camp_tracking_terminal":
			return "[E] Open Base Camp Digital Satellite Tracking Map"
		"left_behind_camp_gear":
			return "[E] Pack Left-Behind Bedroll & Cryo-Cooler Unit"
		"dropped_cryo_case":
			return "[E] Pick Up Set-Down Cryo-Case (%d Vials)" % dropped_case_vials.size()
		"death_recovery_pack":
			return "[E] Recover Lost Weapons, Gear & Alpha Vials ([RECOVERY PACK])"
		"behavior_clue":
			return "[E] Inspect Unnatural Primate Behavior Anomaly (+Research)"
		"alpha_clue_sign":
			return "[E] Inspect Fresh Primate Track Sign"
	return "[E] Interact"
