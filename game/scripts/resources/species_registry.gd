class_name SpeciesRegistry
extends RefCounted

## Central registry for all 10 canon Hominoidea primate species on Pelagus Island.
## Loads `.tres` overrides from `res://resources/species/` when present, with
## deterministic code defaults so tests and headless runs never break.

const SPECIES_DIR := "res://resources/species/"

const CANON_IDS: Array[String] = [
	"siamang",
	"white_cheeked_gibbon",
	"bornean_orangutan",
	"sumatran_orangutan",
	"tapanuli_orangutan",
	"bonobo",
	"common_chimpanzee",
	"western_chimpanzee",
	"western_lowland_gorilla",
	"eastern_mountain_gorilla",
]


static func load_all_profiles() -> Dictionary:
	var profiles: Dictionary = {}
	for species_id: String in CANON_IDS:
		var path := SPECIES_DIR + species_id + ".tres"
		if ResourceLoader.exists(path):
			var loaded := ResourceLoader.load(path)
			if loaded is SpeciesProfile:
				profiles[species_id] = loaded
				continue
		profiles[species_id] = _build_default_profile(species_id)
	return profiles


static func get_by_sample_number(sample_num: int, profiles: Dictionary) -> SpeciesProfile:
	for profile: SpeciesProfile in profiles.values():
		if profile.sample_number == sample_num:
			return profile
	return null


static func get_for_sector(sector: int, profiles: Dictionary) -> Array[SpeciesProfile]:
	var result: Array[SpeciesProfile] = []
	for profile: SpeciesProfile in profiles.values():
		if profile.home_sector == sector:
			result.append(profile)
	return result


static func _build_default_profile(species_id: String) -> SpeciesProfile:
	var p := SpeciesProfile.new()
	p.species_id = species_id
	p.audio_prefix = species_id

	match species_id:
		"siamang":
			p.display_name = "Siamang"
			p.scientific_name = "Symphalangus syndactylus"
			p.alpha_codename = "Boomer"
			p.sample_number = 1
			p.taxonomic_group = "Lesser Ape"
			p.rig_archetype = "rig_lesser_ape"
			p.home_sector = 1
			p.can_migrate_to_sector4 = true
			p.canopy_capable = true
			p.mass_kg = 14.0
			p.base_hp = 55.0
			p.move_speed = 7.5
			p.sprint_speed = 13.0
			p.melee_damage = 10.0
			p.baseline_tactics = ["CANOPY_ALARM_CALL", "CANOPY_BYPASS", "PIN_AND_FLANK"]
			p.tier1_tactics = ["SILENT_SHADOW_TRACK", "STEAL_DROPPED_GEAR"]
			p.tier2_tactics = ["SILENT_CRYO_RAID", "SMASH_FLOODLIGHTS"]
			p.stealable_specialties = ["locker_key", "flashlight", "loose_mag"]
			p.greybox_color = Color(0.18, 0.17, 0.20, 1.0)
			p.greybox_scale = Vector3(0.45, 0.9, 0.45)

		"white_cheeked_gibbon":
			p.display_name = "Northern White-Cheeked Gibbon"
			p.scientific_name = "Nomascus leucogenys"
			p.alpha_codename = "Flash"
			p.sample_number = 2
			p.taxonomic_group = "Lesser Ape"
			p.rig_archetype = "rig_lesser_ape"
			p.home_sector = 1
			p.can_migrate_to_sector4 = true
			p.canopy_capable = true
			p.mass_kg = 9.0
			p.base_hp = 45.0
			p.move_speed = 8.5
			p.sprint_speed = 14.5
			p.melee_damage = 8.0
			p.baseline_tactics = ["CANOPY_DECOY_PAIR", "CANOPY_BYPASS"]
			p.tier1_tactics = ["MIMIC_AUDIO_LURE", "PIN_AND_FLANK"]
			p.tier2_tactics = ["SMASH_FLOODLIGHTS", "STEAL_DROPPED_GEAR"]
			p.stealable_specialties = ["acoustic_decoy", "walkie_talkie"]
			p.greybox_color = Color(0.28, 0.28, 0.33, 1.0)
			p.greybox_scale = Vector3(0.4, 0.8, 0.4)

		"bornean_orangutan":
			p.display_name = "Bornean Orangutan"
			p.scientific_name = "Pongo pygmaeus"
			p.alpha_codename = "The Red Watchman"
			p.sample_number = 3
			p.taxonomic_group = "Orangutan"
			p.rig_archetype = "rig_orangutan"
			p.home_sector = 2
			p.can_migrate_to_sector4 = true
			p.canopy_capable = true
			p.mass_kg = 95.0
			p.base_hp = 180.0
			p.small_arms_damage_multiplier = 0.85
			p.move_speed = 4.5
			p.sprint_speed = 7.0
			p.melee_damage = 32.0
			p.baseline_tactics = ["CANOPY_BYPASS", "DISARM_AND_RELOCATE_TRAP", "APPROACH_FRONT_DOOR"]
			p.tier1_tactics = ["DROP_TRAP_ON_CAMP", "SMASH_FLOODLIGHTS"]
			p.tier2_tactics = ["SILENT_CRYO_RAID", "PIN_AND_FLANK"]
			p.stealable_specialties = ["bear_trap", "claymore", "tripwire"]
			p.greybox_color = Color(0.84, 0.34, 0.14, 1.0)
			p.greybox_scale = Vector3(0.95, 1.45, 0.85)

		"sumatran_orangutan":
			p.display_name = "Sumatran Orangutan"
			p.scientific_name = "Pongo abelii"
			p.alpha_codename = "Canopy Weaver"
			p.sample_number = 4
			p.taxonomic_group = "Orangutan"
			p.rig_archetype = "rig_orangutan"
			p.home_sector = 2
			p.can_migrate_to_sector4 = true
			p.canopy_capable = true
			p.mass_kg = 82.0
			p.base_hp = 160.0
			p.small_arms_damage_multiplier = 0.9
			p.move_speed = 5.0
			p.sprint_speed = 7.8
			p.melee_damage = 28.0
			p.baseline_tactics = ["CANOPY_BYPASS", "AERIAL_OBJECT_DROP", "SMASH_FLOODLIGHTS"]
			p.tier1_tactics = ["DROP_PROPANE_ON_ROOF", "STEAL_DROPPED_GEAR"]
			p.tier2_tactics = ["SILENT_CRYO_RAID", "DROP_TRAP_ON_CAMP"]
			p.stealable_specialties = ["propane_tank", "fuel_jerrycan", "road_flare"]
			p.greybox_color = Color(0.92, 0.48, 0.18, 1.0)
			p.greybox_scale = Vector3(0.88, 1.4, 0.8)

		"tapanuli_orangutan":
			p.display_name = "Tapanuli Orangutan"
			p.scientific_name = "Pongo tapanuliensis"
			p.alpha_codename = "The Hermit"
			p.sample_number = 5
			p.taxonomic_group = "Orangutan"
			p.rig_archetype = "rig_orangutan"
			p.home_sector = 4
			p.can_migrate_to_sector4 = true
			p.canopy_capable = true
			p.thermal_mud_mask_capable = true
			p.mass_kg = 88.0
			p.base_hp = 175.0
			p.small_arms_damage_multiplier = 0.85
			p.move_speed = 4.8
			p.sprint_speed = 7.5
			p.melee_damage = 30.0
			p.baseline_tactics = ["HIGH_GROUND_BOULDER", "CANOPY_BYPASS", "SMASH_FLOODLIGHTS"]
			p.tier1_tactics = ["MUD_THERMAL_MASK", "DROP_PROPANE_ON_ROOF"]
			p.tier2_tactics = ["SILENT_CRYO_RAID", "BAIT_WITH_LOOT"]
			p.stealable_specialties = ["flare_gun", "fuel_jerrycan", "trail_camera"]
			p.greybox_color = Color(0.76, 0.39, 0.20, 1.0)
			p.greybox_scale = Vector3(0.9, 1.42, 0.82)

		"bonobo":
			p.display_name = "Bonobo"
			p.scientific_name = "Pan paniscus"
			p.alpha_codename = "The Matriarch"
			p.sample_number = 6
			p.taxonomic_group = "Pan"
			p.rig_archetype = "rig_pan"
			p.home_sector = 2
			p.can_migrate_to_sector4 = false
			p.canopy_capable = true
			p.mass_kg = 42.0
			p.base_hp = 95.0
			p.move_speed = 6.5
			p.sprint_speed = 9.8
			p.melee_damage = 18.0
			p.baseline_tactics = ["SWARM_COHESION", "PIN_AND_FLANK", "COMMS_JAM_FLASHLIGHT"]
			p.tier1_tactics = ["STEAL_DROPPED_GEAR", "SCAVENGE_ARMOR_RECOVERY"]
			p.tier2_tactics = ["SILENT_CRYO_RAID", "SMASH_FLOODLIGHTS"]
			p.stealable_specialties = ["walkie_talkie", "flashlight", "gauze", "body_armor"]
			p.greybox_color = Color(0.25, 0.21, 0.24, 1.0)
			p.greybox_scale = Vector3(0.62, 1.15, 0.58)

		"common_chimpanzee":
			p.display_name = "Common Chimpanzee"
			p.scientific_name = "Pan troglodytes"
			p.alpha_codename = "Scarface"
			p.sample_number = 7
			p.taxonomic_group = "Pan"
			p.rig_archetype = "rig_pan"
			p.home_sector = 3
			p.can_migrate_to_sector4 = true
			p.canopy_capable = true
			p.mass_kg = 60.0
			p.base_hp = 120.0
			p.move_speed = 6.8
			p.sprint_speed = 10.8
			p.melee_damage = 26.0
			p.baseline_tactics = ["APPROACH_FRONT_DOOR", "PIN_AND_FLANK", "STEAL_DROPPED_GEAR"]
			p.tier1_tactics = ["CANOPY_BYPASS", "SILENT_CRYO_RAID", "SMASH_FLOODLIGHTS"]
			p.tier2_tactics = ["SPLIT_PIN_AND_RAID", "BAIT_WITH_LOOT"]
			p.stealable_specialties = ["bolt_rifle", "pump_shotgun", "carbine_smg", "frag_grenade", "flashbang", "stim_pack"]
			p.greybox_color = Color(0.38, 0.27, 0.20, 1.0)
			p.greybox_scale = Vector3(0.72, 1.2, 0.7)

		"western_chimpanzee":
			p.display_name = "Western Chimpanzee"
			p.scientific_name = "Pan troglodytes verus"
			p.alpha_codename = "The Spear-Maker"
			p.sample_number = 8
			p.taxonomic_group = "Pan"
			p.rig_archetype = "rig_pan"
			p.home_sector = 3
			p.can_migrate_to_sector4 = false
			p.canopy_capable = true
			p.mass_kg = 58.0
			p.base_hp = 125.0
			p.move_speed = 6.6
			p.sprint_speed = 10.5
			p.melee_damage = 30.0
			p.baseline_tactics = ["STAB_THROUGH_CANVAS", "PIN_AND_FLANK", "CAVE_LEDGE_AMBUSH"]
			p.tier1_tactics = ["CRAFT_BLADE_SPEAR", "DETONATE_AMMO_CRATE"]
			p.tier2_tactics = ["SILENT_CRYO_RAID", "SMASH_FLOODLIGHTS"]
			p.stealable_specialties = ["machete", "combat_knife", "ammo_box", "frag_grenade"]
			p.greybox_color = Color(0.45, 0.33, 0.24, 1.0)
			p.greybox_scale = Vector3(0.7, 1.18, 0.68)

		"western_lowland_gorilla":
			p.display_name = "Western Lowland Gorilla"
			p.scientific_name = "Gorilla gorilla gorilla"
			p.alpha_codename = "Old Iron"
			p.sample_number = 9
			p.taxonomic_group = "Gorilla"
			p.rig_archetype = "rig_gorilla"
			p.home_sector = 4
			p.can_migrate_to_sector4 = true
			p.canopy_capable = false
			p.mass_kg = 185.0
			p.base_hp = 480.0
			p.small_arms_damage_multiplier = 0.55
			p.move_speed = 5.4
			p.sprint_speed = 9.5
			p.melee_damage = 55.0
			p.can_ram_player = true
			p.ram_impulse = 18.0
			p.baseline_tactics = ["APPROACH_FRONT_DOOR", "CHARGE_AND_RAM", "SHIELD_WITH_SCRAP"]
			p.tier1_tactics = ["SILENT_THUNDER_APPROACH", "SMASH_FLOODLIGHTS", "UPROOT_PERIMETER"]
			p.tier2_tactics = ["SILENT_CRYO_RAID", "BAIT_WITH_LOOT"]
			p.stealable_specialties = ["metal_door_shield", "generator_flip", "cryo_smash"]
			p.greybox_color = Color(0.42, 0.36, 0.34, 1.0)
			p.greybox_scale = Vector3(1.35, 1.75, 1.25)

		"eastern_mountain_gorilla":
			p.display_name = "Eastern Mountain Gorilla"
			p.scientific_name = "Gorilla beringei beringei"
			p.alpha_codename = "Titan of the Caldera"
			p.sample_number = 10
			p.taxonomic_group = "Gorilla"
			p.rig_archetype = "rig_gorilla"
			p.home_sector = 5
			p.can_migrate_to_sector4 = false
			p.canopy_capable = false
			p.mass_kg = 225.0
			p.base_hp = 720.0
			p.small_arms_damage_multiplier = 0.35
			p.move_speed = 5.6
			p.sprint_speed = 10.2
			p.melee_damage = 70.0
			p.can_ram_player = true
			p.ram_impulse = 24.0
			p.baseline_tactics = ["CHARGE_AND_RAM", "FOG_COALITION_FLANK", "APPROACH_FRONT_DOOR"]
			p.tier1_tactics = ["BAIT_WITH_LOOT", "LEDGE_DROP_CRUSH", "SMASH_FLOODLIGHTS"]
			p.tier2_tactics = ["SILENT_THUNDER_APPROACH", "UPROOT_PERIMETER"]
			p.stealable_specialties = ["crate_bait", "contractor_bait"]
			p.greybox_color = Color(0.26, 0.25, 0.28, 1.0)
			p.greybox_scale = Vector3(1.5, 1.9, 1.4)

	return p
