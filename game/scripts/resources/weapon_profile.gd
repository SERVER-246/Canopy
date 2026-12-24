class_name WeaponProfile
extends Resource

## Data-driven definition for every weapon, tool, throwable, trap, and consumable in CANOPY.
## Keeps stats, shop costs, noise footprints, and ape haphazard backfire types modular.

@export var item_id: String = ""
@export var display_name: String = ""
@export_range(1, 4) var tier: int = 1
@export var slot_type: String = "primary" ## primary | sidearm | backpack | camp
@export var category: String = "firearm"  ## firearm | melee | tool | throwable | trap | consumable | camp
@export var shop_cost: int = 0

@export_group("Combat & Ballistics")
@export var damage: float = 35.0
@export var armor_pierce: float = 0.0 ## 0.0 = small arms (reduced vs gorillas), 1.0 = full heavy penetration
@export var fire_cooldown_sec: float = 0.8
@export var magazine_size: int = 5
@export var reload_duration_sec: float = 2.4
@export var effective_range_m: float = 120.0
@export var pellets: int = 1
@export var spread_deg: float = 1.0
@export var recoil_kick: float = 2.5
@export var loudness: float = 0.85 ## Feeds IslandBlackboard noise/heat
@export var is_non_lethal_disruptor: bool = false
@export var disruptor_tool_id: String = ""
@export var reveals_thermal: bool = false

@export_group("Ape Haphazard Backfire")
@export var stealable_by_apes: bool = true
@export var backfire_mode: String = "club_and_panic_shot"
@export var greybox_color: Color = Color(0.25, 0.25, 0.28, 1.0)
@export var greybox_size: Vector3 = Vector3(0.15, 0.18, 0.75)
