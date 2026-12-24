class_name TestPlayerAndStolenGear
extends TestSuiteBase


func run_all() -> void:
	print("[Suite] TestPlayerAndStolenGear")
	_test_strict_tactical_inventory_and_cryo_case()
	_test_trauma_injuries_and_cures()
	_test_weapon_registry_and_stolen_gear_backfires()


func _test_strict_tactical_inventory_and_cryo_case() -> void:
	var inv := InventoryLoadout.new()
	assert_eq(inv.get_active_weapon_id(), "bolt_rifle", "Starts with Bolt-Action Rifle in Primary slot")
	assert_eq(inv.MAX_BACKPACK_SLOTS, 6, "Strict tactical backpack capped at 6 slots")

	# Carrying Portable Cryo-Case MUST occupy Primary hands and lock Primary equip
	inv.add_vial_to_cryo_case(1, "siamang")
	assert_true(inv.carrying_cryo_case, "Adding vial marks Cryo-Case carried")
	assert_false(inv.equip_slot("primary"), "Cannot equip Primary weapon while carrying Portable Cryo-Case")
	assert_eq(inv.get_active_weapon_id(), "machete", "Automatically drops to Sidearm/Tool while carrying Cryo-Case")

	# Heavy impact cracks carried vials -> expires in 60s if unstabilized
	assert_true(inv.on_heavy_impact_while_carrying(), "Heavy gorilla/chimp slam triggers Cryo-Case crack warning")
	assert_false(inv.step_cryo_case(30.0), "Vials survive at 30s remaining")
	assert_true(inv.step_cryo_case(35.0), "Uncooled cracked vials spoil after 60s emergency timer")
	assert_true(inv.cryo_case_vials.is_empty(), "Spoiled vials cleared")

	# Putting down Cryo-Case unlocks Primary again
	inv.put_down_cryo_case()
	assert_true(inv.equip_slot("primary"), "Primary weapon unlocks immediately after putting down Cryo-Case")

	# Enforce 6-slot backpack cap
	inv.backpack_items = ["a", "b", "c", "d", "e", "f"]
	assert_false(inv.add_item("gauze"), "7th backpack item rejected by strict 6-slot tactical cap")
	inv.free()


func _test_trauma_injuries_and_cures() -> void:
	var t := HealthTrauma.new()
	t.apply_damage(20.0, "chimp_bite")
	assert_true(t.bleeding and t.hand_maul, "Chimp bite causes Bleeding + Hand Maul")
	assert_approx(t.get_reload_speed_multiplier(), 1.6, 0.01, "Hand Maul slows reload by 1.6x")
	assert_approx(t.get_aim_sway_multiplier(), 2.4, 0.01, "Hand Maul increases aim sway")

	t.step_trauma(3.0, Vector3(5, 0, 5))
	assert_true(t.hp < 80.0, "Bleeding drains HP over time")
	assert_eq(t.blood_trail_points.size(), 1, "Bleeding drops crimson blood-trail breadcrumbs")

	t.apply_damage(15.0, "gorilla_ram")
	assert_true(t.tendon_tear, "Gorilla ram causes Tendon Tear")
	assert_approx(t.get_sprint_speed_multiplier(), 0.5, 0.01, "Tendon Tear halves sprint speed")

	assert_true(t.apply_medical_item("gauze"), "Gauze treats bleeding")
	assert_false(t.bleeding, "Bleeding cleared by gauze")
	assert_true(t.apply_medical_item("splint"), "Splint heals Hand Maul + Tendon Tear")
	assert_false(t.hand_maul or t.tendon_tear, "Splint restores hand and leg mobility")
	t.free()


func _test_weapon_registry_and_stolen_gear_backfires() -> void:
	var all := WeaponRegistry.build_all()
	assert_true(all.size() >= 25, "Complete Tier 1-4 weapon, trap, throwable & supply registry loaded (%d items)" % all.size())
	var rng := RandomNumberGenerator.new()
	rng.seed = 42

	var shotgun_bf := StolenGearRunner.execute_backfire("pump_shotgun", "common_chimpanzee", Vector3.ZERO, Vector3(0, 0, -5), rng)
	assert_true((shotgun_bf["ape_self_knockback"] as Vector3).length() > 5.0, "Stolen shotgun blasts chimp backward with recoil")
	assert_eq(int(shotgun_bf["wild_shots"]), 7, "Stolen shotgun sprays random buckshot pellets")

	var smg_bf := StolenGearRunner.execute_backfire("carbine_smg", "common_chimpanzee", Vector3.ZERO, Vector3(0, 0, -5), rng)
	assert_true(int(smg_bf["wild_shots"]) >= 18, "Stolen SMG unleashes uncontrolled 360-degree spray")

	var nade_bf := StolenGearRunner.execute_backfire("frag_grenade", "common_chimpanzee", Vector3.ZERO, Vector3(0, 0, -5), rng)
	assert_true(float(nade_bf["explosion_radius_m"]) >= 7.0, "Stolen frag grenade pulls pin with teeth for explosive chaos")

	var stim_bf := StolenGearRunner.execute_backfire("stim_pack", "common_chimpanzee", Vector3.ZERO, Vector3(0, 0, -5), rng)
	assert_true(float(stim_bf["ape_berserk_sec"]) >= 15.0, "Stolen stim-pack overdoses chimp into berserk frenzy")

	var flare_bf := StolenGearRunner.execute_backfire("flare_gun", "sumatran_orangutan", Vector3.ZERO, Vector3(0, 0, -5), rng)
	assert_true(bool(flare_bf["ignites_camp"]), "Stolen flare gun sets camp canvas/bamboo ablaze")

	var trap_bf := StolenGearRunner.execute_backfire("bear_trap", "bornean_orangutan", Vector3.ZERO, Vector3(0, 0, -5), rng)
	assert_true(bool(trap_bf["relocates_trap_near_camp"]), "Bornean Orangutan disarms and relocates traps near camp")

	var gauze_bf := StolenGearRunner.execute_backfire("gauze", "bonobo", Vector3.ZERO, Vector3(0, 0, -5), rng)
	assert_true(bool(gauze_bf["heals_wounded_troop"]), "Stolen medical gauze used to bandage wounded apes")
