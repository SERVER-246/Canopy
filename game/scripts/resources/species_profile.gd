class_name SpeciesProfile
extends Resource

## Data-driven configuration for each of CANOPY's 10 primate species.
## Cousin's art/rig/audio overlays map cleanly onto `rig_archetype` and `audio_prefix`
## without touching gameplay or Learning AI scripts.

@export var species_id: String = ""
@export var display_name: String = ""
@export var scientific_name: String = ""
@export var alpha_codename: String = ""
@export_range(1, 10) var sample_number: int = 1
@export var taxonomic_group: String = "" ## Lesser Ape | Orangutan | Pan | Gorilla
@export var rig_archetype: String = "" ## rig_lesser_ape | rig_orangutan | rig_pan | rig_gorilla
@export var audio_prefix: String = ""

@export_group("Habitat & Migration")
@export_range(1, 5) var home_sector: int = 1
@export var can_migrate_to_sector4: bool = true
@export var canopy_capable: bool = false
@export var thermal_mud_mask_capable: bool = false

@export_group("Combat & Physical Stats")
@export var mass_kg: float = 55.0
@export var base_hp: float = 100.0
@export var small_arms_damage_multiplier: float = 1.0
@export var move_speed: float = 6.0
@export var sprint_speed: float = 9.0
@export var melee_damage: float = 20.0
@export var can_ram_player: bool = false
@export var ram_impulse: float = 0.0

@export_group("AI Tactics & Stolen Gear")
@export var baseline_tactics: Array[String] = []
@export var tier1_tactics: Array[String] = []
@export var tier2_tactics: Array[String] = []
@export var stealable_specialties: Array[String] = []

@export_group("Greybox Visual Placeholder")
@export var greybox_color: Color = Color(0.35, 0.35, 0.35, 1.0)
@export var greybox_scale: Vector3 = Vector3(0.8, 1.2, 0.8)


func get_tactics_for_awareness_tier(awareness_tier: int) -> Array[String]:
	var combined: Array[String] = []
	for t: String in baseline_tactics:
		if not combined.has(t):
			combined.append(t)
	if awareness_tier >= 1:
		for t: String in tier1_tactics:
			if not combined.has(t):
				combined.append(t)
	if awareness_tier >= 2:
		for t: String in tier2_tactics:
			if not combined.has(t):
				combined.append(t)
	return combined
