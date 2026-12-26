class_name WeaponRegistry
extends RefCounted

## Complete canon roster of CANOPY Tier 1-4 weapons, tools, throwables, traps & consumables.

static func build_all() -> Dictionary:
	var items: Dictionary = {}
	for item_id: String in [
		# Tier 1 Starter
		"bolt_rifle", "machete", "binoculars", "sample_extractor",
		# Tier 2
		"pump_shotgun", "suppressed_pistol", "flare_gun", "tranq_pistol",
		# Tier 3
		"carbine_smg", "marksman_rifle",
		# Tier 4 (Act III Clean Sweep)
		"auto_shotgun", "thermal_rifle", "wp_launcher",
		# Throwables & Traps
		"frag_grenade", "flashbang", "road_flare", "bear_trap", "claymore", "acoustic_decoy",
		# Medical & Camp Consumables
		"gauze", "splint", "stim_pack", "ice_pack", "fuel_jerrycan", "propane_tank", "repair_kit", "ammo_crate",
	]:
		items[item_id] = _make(item_id)
	return items


static func _make(item_id: String) -> WeaponProfile:
	var w := WeaponProfile.new()
	w.item_id = item_id

	match item_id:
		"bolt_rifle":
			w.display_name = "Bolt-Action Rifle"
			w.tier = 1
			w.slot_type = "primary"
			w.category = "firearm"
			w.shop_cost = 0
			w.damage = 72.0
			w.armor_pierce = 0.35
			w.fire_cooldown_sec = 1.15
			w.magazine_size = 5
			w.reload_duration_sec = 2.8
			w.effective_range_m = 160.0
			w.spread_deg = 0.6
			w.recoil_kick = 4.2
			w.loudness = 0.92
			w.backfire_mode = "club_and_panic_shot"
			w.greybox_color = Color(0.32, 0.24, 0.16, 1.0)
			w.greybox_size = Vector3(0.12, 0.16, 0.95)

		"machete":
			w.display_name = "Machete"
			w.tier = 1
			w.slot_type = "sidearm"
			w.category = "melee"
			w.shop_cost = 0
			w.damage = 38.0
			w.fire_cooldown_sec = 0.65
			w.magazine_size = 0
			w.reload_duration_sec = 0.0
			w.effective_range_m = 2.4
			w.loudness = 0.08
			w.backfire_mode = "lash_blade_spear"
			w.greybox_color = Color(0.65, 0.68, 0.7, 1.0)
			w.greybox_size = Vector3(0.06, 0.1, 0.55)

		"binoculars":
			w.display_name = "Scouting Binoculars"
			w.tier = 1
			w.slot_type = "backpack"
			w.category = "tool"
			w.shop_cost = 0
			w.damage = 0.0
			w.loudness = 0.0
			w.backfire_mode = "mock_observe_or_smash"
			w.greybox_color = Color(0.18, 0.2, 0.18, 1.0)
			w.greybox_size = Vector3(0.2, 0.1, 0.18)

		"sample_extractor":
			w.display_name = "Sample Extractor"
			w.tier = 1
			w.slot_type = "backpack"
			w.category = "tool"
			w.shop_cost = 0
			w.damage = 0.0
			w.loudness = 0.15
			w.stealable_by_apes = false
			w.backfire_mode = "chew_destroy"
			w.greybox_color = Color(0.15, 0.72, 0.62, 1.0)
			w.greybox_size = Vector3(0.1, 0.12, 0.35)

		"pump_shotgun":
			w.display_name = "Pump-Action Shotgun"
			w.tier = 2
			w.slot_type = "primary"
			w.category = "firearm"
			w.shop_cost = 320
			w.damage = 18.0
			w.pellets = 7
			w.armor_pierce = 0.25
			w.fire_cooldown_sec = 0.95
			w.magazine_size = 6
			w.reload_duration_sec = 3.2
			w.effective_range_m = 32.0
			w.spread_deg = 6.5
			w.recoil_kick = 6.5
			w.loudness = 0.98
			w.backfire_mode = "recoil_blast_back_spread"
			w.greybox_color = Color(0.2, 0.2, 0.22, 1.0)
			w.greybox_size = Vector3(0.14, 0.18, 0.88)

		"suppressed_pistol":
			w.display_name = "Suppressed 9mm Pistol"
			w.tier = 2
			w.slot_type = "sidearm"
			w.category = "firearm"
			w.shop_cost = 240
			w.damage = 34.0
			w.armor_pierce = 0.1
			w.fire_cooldown_sec = 0.24
			w.magazine_size = 12
			w.reload_duration_sec = 1.9
			w.effective_range_m = 45.0
			w.spread_deg = 1.8
			w.recoil_kick = 1.8
			w.loudness = 0.22
			w.backfire_mode = "panic_mag_dump"
			w.greybox_color = Color(0.15, 0.15, 0.18, 1.0)
			w.greybox_size = Vector3(0.08, 0.14, 0.34)

		"flare_gun":
			w.display_name = "Signal Flare Gun"
			w.tier = 2
			w.slot_type = "sidearm"
			w.category = "firearm"
			w.shop_cost = 150
			w.damage = 22.0
			w.fire_cooldown_sec = 1.4
			w.magazine_size = 1
			w.reload_duration_sec = 2.0
			w.effective_range_m = 70.0
			w.loudness = 0.72
			w.is_non_lethal_disruptor = true
			w.disruptor_tool_id = "flare_gun"
			w.backfire_mode = "ignite_camp_tent"
			w.greybox_color = Color(0.85, 0.22, 0.12, 1.0)
			w.greybox_size = Vector3(0.08, 0.16, 0.26)

		"tranq_pistol":
			w.display_name = "Tranquilizer / Shock Pistol"
			w.tier = 2
			w.slot_type = "sidearm"
			w.category = "firearm"
			w.shop_cost = 280
			w.damage = 5.0
			w.fire_cooldown_sec = 0.9
			w.magazine_size = 4
			w.reload_duration_sec = 2.2
			w.effective_range_m = 38.0
			w.loudness = 0.18
			w.is_non_lethal_disruptor = true
			w.disruptor_tool_id = "tranq_pistol"
			w.backfire_mode = "self_dart_or_water_shock"
			w.greybox_color = Color(0.22, 0.55, 0.78, 1.0)
			w.greybox_size = Vector3(0.08, 0.15, 0.32)

		"carbine_smg":
			w.display_name = "Semi-Auto Carbine / SMG"
			w.tier = 3
			w.slot_type = "primary"
			w.category = "firearm"
			w.shop_cost = 520
			w.damage = 30.0
			w.armor_pierce = 0.3
			w.fire_cooldown_sec = 0.13
			w.magazine_size = 30
			w.reload_duration_sec = 2.6
			w.effective_range_m = 85.0
			w.spread_deg = 2.5
			w.recoil_kick = 2.0
			w.loudness = 0.88
			w.backfire_mode = "360_treetop_bullet_hose"
			w.greybox_color = Color(0.18, 0.2, 0.22, 1.0)
			w.greybox_size = Vector3(0.12, 0.22, 0.72)

		"marksman_rifle":
			w.display_name = "Suppressed Marksman Rifle"
			w.tier = 3
			w.slot_type = "primary"
			w.category = "firearm"
			w.shop_cost = 640
			w.damage = 115.0
			w.armor_pierce = 0.75
			w.fire_cooldown_sec = 0.85
			w.magazine_size = 8
			w.reload_duration_sec = 3.0
			w.effective_range_m = 240.0
			w.spread_deg = 0.25
			w.recoil_kick = 4.8
			w.loudness = 0.32
			w.backfire_mode = "drag_and_dump_river"
			w.greybox_color = Color(0.22, 0.26, 0.2, 1.0)
			w.greybox_size = Vector3(0.12, 0.18, 1.1)

		"auto_shotgun":
			w.display_name = "Tier-4 Auto-Shotgun"
			w.tier = 4
			w.slot_type = "primary"
			w.category = "firearm"
			w.shop_cost = 0 # Dropped via Act III Protocol Clean Sweep
			w.damage = 24.0
			w.pellets = 8
			w.armor_pierce = 0.75
			w.fire_cooldown_sec = 0.30
			w.magazine_size = 12
			w.reload_duration_sec = 2.9
			w.effective_range_m = 40.0
			w.spread_deg = 5.0
			w.recoil_kick = 4.0
			w.loudness = 0.98
			w.backfire_mode = "too_heavy_drag_away"
			w.greybox_color = Color(0.12, 0.12, 0.14, 1.0)
			w.greybox_size = Vector3(0.15, 0.24, 0.92)

		"thermal_rifle":
			w.display_name = "Tier-4 Heavy Assault Rifle (Thermal)"
			w.tier = 4
			w.slot_type = "primary"
			w.category = "firearm"
			w.shop_cost = 0
			w.damage = 68.0
			w.armor_pierce = 1.0
			w.fire_cooldown_sec = 0.16
			w.magazine_size = 30
			w.reload_duration_sec = 2.5
			w.effective_range_m = 200.0
			w.spread_deg = 1.0
			w.recoil_kick = 2.4
			w.loudness = 0.92
			w.reveals_thermal = true
			w.backfire_mode = "too_heavy_drag_away"
			w.greybox_color = Color(0.16, 0.18, 0.2, 1.0)
			w.greybox_size = Vector3(0.14, 0.24, 0.96)

		"wp_launcher":
			w.display_name = "Tier-4 White Phosphorus Launcher"
			w.tier = 4
			w.slot_type = "primary"
			w.category = "firearm"
			w.shop_cost = 0
			w.damage = 160.0
			w.armor_pierce = 1.0
			w.fire_cooldown_sec = 1.8
			w.magazine_size = 3
			w.reload_duration_sec = 3.6
			w.effective_range_m = 90.0
			w.loudness = 1.0
			w.backfire_mode = "too_heavy_drag_away"
			w.greybox_color = Color(0.75, 0.72, 0.65, 1.0)
			w.greybox_size = Vector3(0.2, 0.24, 0.85)

		"frag_grenade":
			w.display_name = "Frag Grenade"
			w.tier = 1
			w.slot_type = "backpack"
			w.category = "throwable"
			w.shop_cost = 90
			w.damage = 180.0
			w.armor_pierce = 0.9
			w.loudness = 1.0
			w.backfire_mode = "teeth_pin_pull_drop_or_fling"
			w.greybox_color = Color(0.24, 0.34, 0.2, 1.0)
			w.greybox_size = Vector3(0.1, 0.14, 0.1)

		"flashbang":
			w.display_name = "Flashbang"
			w.tier = 2
			w.slot_type = "backpack"
			w.category = "throwable"
			w.shop_cost = 90
			w.damage = 0.0
			w.loudness = 0.95
			w.is_non_lethal_disruptor = true
			w.disruptor_tool_id = "flashbang"
			w.backfire_mode = "blind_crate_both_sides"
			w.greybox_color = Color(0.7, 0.72, 0.75, 1.0)
			w.greybox_size = Vector3(0.08, 0.16, 0.08)

		"road_flare":
			w.display_name = "Road Flare"
			w.tier = 1
			w.slot_type = "backpack"
			w.category = "throwable"
			w.shop_cost = 48
			w.damage = 10.0
			w.loudness = 0.25
			w.is_non_lethal_disruptor = true
			w.disruptor_tool_id = "flare_gun"
			w.backfire_mode = "drop_onto_fuel_or_tent"
			w.greybox_color = Color(0.95, 0.18, 0.14, 1.0)
			w.greybox_size = Vector3(0.06, 0.24, 0.06)

		"bear_trap":
			w.display_name = "Bear Trap"
			w.tier = 1
			w.slot_type = "backpack"
			w.category = "trap"
			w.shop_cost = 130
			w.damage = 75.0
			w.armor_pierce = 0.65
			w.loudness = 0.4
			w.backfire_mode = "disarm_and_relocate_to_tent"
			w.greybox_color = Color(0.35, 0.35, 0.38, 1.0)
			w.greybox_size = Vector3(0.35, 0.08, 0.35)

		"claymore":
			w.display_name = "Directional Claymore"
			w.tier = 2
			w.slot_type = "backpack"
			w.category = "trap"
			w.shop_cost = 210
			w.damage = 210.0
			w.armor_pierce = 0.85
			w.loudness = 1.0
			w.backfire_mode = "disarm_and_relocate_to_tent"
			w.greybox_color = Color(0.28, 0.38, 0.22, 1.0)
			w.greybox_size = Vector3(0.28, 0.16, 0.08)

		"acoustic_decoy":
			w.display_name = "Acoustic Decoy"
			w.tier = 2
			w.slot_type = "backpack"
			w.category = "throwable"
			w.shop_cost = 110
			w.damage = 0.0
			w.loudness = 0.85
			w.is_non_lethal_disruptor = true
			w.disruptor_tool_id = "acoustic_decoy"
			w.backfire_mode = "carry_behind_player_lure"
			w.greybox_color = Color(0.85, 0.65, 0.18, 1.0)
			w.greybox_size = Vector3(0.14, 0.1, 0.14)

		"gauze":
			w.display_name = "Medical Gauze"
			w.tier = 1
			w.slot_type = "backpack"
			w.category = "consumable"
			w.shop_cost = 55
			w.backfire_mode = "bandage_wounded_troop"
			w.greybox_color = Color(0.92, 0.92, 0.94, 1.0)
			w.greybox_size = Vector3(0.14, 0.08, 0.14)

		"splint":
			w.display_name = "Tactical Splint"
			w.tier = 1
			w.slot_type = "backpack"
			w.category = "consumable"
			w.shop_cost = 75
			w.backfire_mode = "chew_destroy"
			w.greybox_color = Color(0.8, 0.78, 0.55, 1.0)
			w.greybox_size = Vector3(0.12, 0.06, 0.34)

		"stim_pack":
			w.display_name = "Adrenaline Stim-Pack"
			w.tier = 2
			w.slot_type = "backpack"
			w.category = "consumable"
			w.shop_cost = 140
			w.backfire_mode = "overdose_berserk_frenzy"
			w.greybox_color = Color(0.18, 0.88, 0.32, 1.0)
			w.greybox_size = Vector3(0.06, 0.18, 0.06)

		"ice_pack":
			w.display_name = "Cryo Ice Pack"
			w.tier = 1
			w.slot_type = "backpack"
			w.category = "consumable"
			w.shop_cost = 70
			w.backfire_mode = "scatter_into_mud"
			w.greybox_color = Color(0.45, 0.82, 0.96, 1.0)
			w.greybox_size = Vector3(0.22, 0.06, 0.16)

		"fuel_jerrycan":
			w.display_name = "Fuel Jerrycan"
			w.tier = 1
			w.slot_type = "backpack"
			w.category = "consumable"
			w.shop_cost = 85
			w.backfire_mode = "aerial_drop_onto_generator"
			w.greybox_color = Color(0.84, 0.14, 0.14, 1.0)
			w.greybox_size = Vector3(0.22, 0.36, 0.3)

		"propane_tank":
			w.display_name = "Propane Cylinder"
			w.tier = 2
			w.slot_type = "backpack"
			w.category = "consumable"
			w.shop_cost = 130
			w.damage = 220.0
			w.loudness = 1.0
			w.backfire_mode = "aerial_drop_onto_generator"
			w.greybox_color = Color(0.88, 0.32, 0.12, 1.0)
			w.greybox_size = Vector3(0.26, 0.44, 0.26)

		"repair_kit":
			w.display_name = "Camp Repair Kit"
			w.tier = 1
			w.slot_type = "backpack"
			w.category = "consumable"
			w.shop_cost = 100
			w.backfire_mode = "scatter_into_mud"
			w.greybox_color = Color(0.42, 0.45, 0.5, 1.0)
			w.greybox_size = Vector3(0.28, 0.14, 0.2)

		"ammo_crate":
			w.display_name = "Reserve Ammo Crate"
			w.tier = 1
			w.slot_type = "backpack"
			w.category = "consumable"
			w.shop_cost = 95
			w.backfire_mode = "detonate_ammo_rock"
			w.greybox_color = Color(0.26, 0.36, 0.22, 1.0)
			w.greybox_size = Vector3(0.36, 0.2, 0.24)

	return w
