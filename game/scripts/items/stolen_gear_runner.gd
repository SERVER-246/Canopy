class_name StolenGearRunner
extends RefCounted

## Executes CANOPY's signature "Haphazard Stolen Gear Backfire" Matrix.
## Primates lack formal firearm training—so stolen gear triggers chaotic, dangerous,
## unpredictable outcomes rather than clean human aiming.


static func execute_backfire(
	item_id: String,
	ape_species_id: String,
	ape_pos: Vector3,
	target_pos: Vector3,
	rng: RandomNumberGenerator
) -> Dictionary:
	var all := WeaponRegistry.build_all()
	var profile: WeaponProfile = all.get(item_id, null)
	var mode: String = profile.backfire_mode if profile != null else "club_and_panic_shot"

	var result := {
		"item_id": item_id,
		"species_id": ape_species_id,
		"backfire_mode": mode,
		"ape_self_knockback": Vector3.ZERO,
		"ape_self_stun_sec": 0.0,
		"ape_berserk_sec": 0.0,
		"wild_shots": 0,
		"explosion_radius_m": 0.0,
		"explosion_damage": 0.0,
		"explosion_pos": ape_pos,
		"ignites_camp": false,
		"relocates_trap_near_camp": false,
		"heals_wounded_troop": false,
		"noise_loudness": profile.loudness if profile != null else 0.5,
		"summary": "",
	}

	match mode:
		"club_and_panic_shot":
			var panic_fired: bool = rng.randf() < 0.65
			result["wild_shots"] = 1 if panic_fired else 0
			result["summary"] = "Swings rifle by barrel like a club%s" % (" and panic-fires wildly!" if panic_fired else ".")

		"recoil_blast_back_spread":
			var away := (ape_pos - target_pos).normalized()
			if away.length_squared() < 0.01:
				away = Vector3.BACK
			result["wild_shots"] = 7
			result["ape_self_knockback"] = away * 11.0 + Vector3.UP * 3.0
			result["summary"] = "Fires stolen shotgun flailing—blasted backward by recoil while spraying random buckshot!"

		"panic_mag_dump":
			result["wild_shots"] = rng.randi_range(6, 12)
			result["summary"] = "Cornered ape panic-dumps pistol magazine into brush and canopy!"

		"360_treetop_bullet_hose":
			result["wild_shots"] = rng.randi_range(18, 30)
			result["noise_loudness"] = 0.95
			result["summary"] = "Clenches trigger continuously—uncontrolled 360-degree 30-round spray!"

		"teeth_pin_pull_drop_or_fling":
			var drop_at_feet: bool = rng.randf() < 0.45
			var blast_pos := ape_pos if drop_at_feet else target_pos + Vector3(rng.randf_range(-4.0, 4.0), 0.0, rng.randf_range(-4.0, 4.0))
			result["explosion_pos"] = blast_pos
			result["explosion_radius_m"] = 7.5
			result["explosion_damage"] = 180.0
			result["noise_loudness"] = 1.0
			result["summary"] = "Pulls frag grenade pin with teeth—%s!" % ("drops live grenade on spot" if drop_at_feet else "flings wildly toward camp")

		"blind_crate_both_sides":
			result["ape_self_stun_sec"] = 3.5
			result["explosion_radius_m"] = 9.0
			result["noise_loudness"] = 0.95
			result["summary"] = "Triggers stolen flashbang inside crate—blinding both itself and nearby players!"

		"ignite_camp_tent", "drop_onto_fuel_or_tent":
			result["ignites_camp"] = true
			result["explosion_radius_m"] = 4.5
			result["explosion_damage"] = 35.0
			result["summary"] = "Fires/drops burning flare onto dry canvas/bamboo—igniting camp!"

		"self_dart_or_water_shock":
			result["ape_self_stun_sec"] = 5.0
			result["summary"] = "Accidentally tranquilizes itself or discharges shock dart into water!"

		"disarm_and_relocate_to_tent":
			result["relocates_trap_near_camp"] = true
			result["summary"] = "Probes trap with stick, disarms it, and repositions it outside your tent entrance!"

		"aerial_drop_onto_generator":
			result["ignites_camp"] = true
			result["explosion_pos"] = target_pos
			result["explosion_radius_m"] = 8.5
			result["explosion_damage"] = 210.0
			result["noise_loudness"] = 1.0
			result["summary"] = "Hauls fuel/propane 30m into canopy and drops it straight onto your generator!"

		"overdose_berserk_frenzy":
			result["ape_berserk_sec"] = 18.0
			result["summary"] = "Rips open stolen adrenaline stim-pack—overdoses into hyper-aggressive berserk frenzy!"

		"bandage_wounded_troop":
			result["heals_wounded_troop"] = true
			result["summary"] = "Carries stolen medical gauze back to wrap a wounded troop member."

		"lash_blade_spear":
			result["summary"] = "Lashes stolen blade onto sharpened hardwood branch for long-reach tent thrusts!"

		"carry_behind_player_lure":
			result["noise_loudness"] = 0.85
			result["summary"] = "Carries acoustic decoy behind your position to bait your backline into a flank!"

		"drag_and_dump_river", "too_heavy_drag_away":
			result["summary"] = "Too heavy to shoulder—drags weapon away into deep brush/mud to deny recovery."

		_:
			result["summary"] = "Tears apart or scatters stolen supply item."

	return result
