# CANOPY — Dev-Session 3: Full Codebase Audit, Playtest Root-Cause Analysis & Master Questionnaire

> **PRE-EXECUTION DESIGN & AUDIT LOCK (No `game/` code modified yet)**
> Purpose: consolidate all 7 of your hands-on playtest findings (`P1–P7`) with exact GDScript root causes verified across all 45 gameplay scripts, **18 additional overlooked issues (`O1–O18`)** uncovered in a full line-by-line sweep, a 6-milestone Dev-Session 3 roadmap, and a **26-question fill-in questionnaire (`DS3-Q1` to `DS3-Q26`)** so nothing is left to implication.
> **Live In-Game Proof Ledger:** All 25 findings have now been empirically tested inside the running Godot 4.7.2 + Jolt + Forward+ Vulkan (RTX 5050) engine — see [DEV_SESSION_3_IN_GAME_PROOFS_AND_IMPACT.md](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/DEV_SESSION_3_IN_GAME_PROOFS_AND_IMPACT.md) for measured numbers, 6 screenshots, and regression/side-effect safeguards!

---

## 1. Verified Code Root Causes for Your 7 Playtest Findings (`P1–P7`)

### `P1` — Rapid Unreadable Escalation on First Shot ("Dropped Spoon Starts a War")
**(a) What You Felt:** Even one random gunshot immediately escalates the entire surrounding area, giving you zero time to read what is happening or understand your surroundings before a full fight breaks out.

**(b) Exact Verified Root Causes in Code (6 Stacked Escalation Bugs):**
1. **Instant GPS Lock-On + Permanent Territory Provocation (`player_controller.gd:853-855` → `island_blackboard.gd:91-100, 139-151`):** Firing any weapon with `loudness >= 0.45` calls `provoke_nearby_primates(global_position, 42.0)`. That immediately marks a **`480m × 480m` block** (`3×3` grid of `160m` cells in `is_species_provoked_at`) as permanently provoked (`provoked_cells` **never decays**) AND forces every ape within `42m` straight into `enter_combat(players[0])` **with instant GPS lock-on to you even without Line-of-Sight**.
2. **Missed Shots Count as "First Blood" (`island_blackboard.gd:108-109`):** `provoke_species()` calls `GameState.mark_first_blood()` even if you fired harmlessly into the sky or a tree and drew zero blood.
3. **Instant +10 Spawn Surge on Shot #1 (`dynamic_wildlife_director.gd:122-125, 147-152`):** Any sound with `loudness >= 0.72` within `95m` sets `_recent_gunfire_boost_sec = 32.0`, immediately jumping the target ambient population from `22` to `32` (`HEAT_SURGE_TARGET_POP`), spawning `+10` extra apes around you on your very first shot.
4. **`base_heat` Never Decays (`audio_director.gd:116-117` → `island_blackboard.gd:54-64, 217-223`):** Every loud sound cue adds `loudness * 8.0` to `IslandBlackboard.base_heat`, and `step_simulation()` **has zero decay on `base_heat`**. Three loud shots permanently lock `high_heat = true` for the rest of the campaign.
5. **Instant Deserter Couriers (`primate_agent.gd:809-810, 855-866`):** Roughly `20%` of spawned apes roll `deserter_courier`; getting pushed straight into combat on shot #1 makes them bolt away and provoke another `85m–480m` neighbor radius.
6. **Zero Cooldown on Frame-1 Rally Calls (`primate_agent.gd:921-924, 971-974, 1658-1664`):** Siamangs and `CANOPY_ALARM_CALL` apes spawn with `_special_cooldown = 0.0`, so frame 1 of combat immediately runs `_rally_nearby_primates(player, 75.0)`, giving every ape of *every* species within `75m` instant combat lock-on.

**(c) Proposed Dev-Session 3 Architecture — Emergent Belief & Acoustic Propagation (`Noise → Belief → Species Reaction → Audible Call Chain → Confirmed Hunt`):**
- **No GPS lock-on from sound:** Each gunshot or loud action emits an **Acoustic Stimulus** with an `estimated_origin` (`±8m–18m` uncertainty scatter by distance) and an effective radius attenuated by rain (`-35%`), thunder (`-70%`), and cave walls.
- **Per-ape decaying `suspicion_belief` (`0.0..1.0`):** Apes within earshot shift into `INVESTIGATE_SOUND` according to their species: Gibbons/Siamangs climb up to scan; Chimps stalk carefully toward the estimated origin; Orangutans observe silently from high boughs; Gorillas hold ground and chest-beat.
- **Readable foreshadowing before danger:** Ambient jungle birds/insects cut out into eerie silence first; investigating apes exchange audible call-and-answer vocalizations (`1.5s–2.5s` wind-up) before pushing; investigators arrive staggered (`1–3` scouts first), never as an instant dogpile.
- **Evidence required to hunt:** Troops only enter `COMBAT_TACTICAL` on **confirmed visual LOS**, **taking direct damage**, **discovering a dead mate**, or **triangulating repeated close gunfire (`3+` shots)**.
- **Full de-escalation:** Breaking LOS and staying quiet lets `suspicion_belief`, `base_heat`, and local cell alert states cool back down naturally to calm patrol. `first_blood_drawn` only triggers when real damage hits an ape.

---

### `P2` — Zero Indication When the Player Gets Hit
**(a) What You Felt:** You take damage during fights with no visual, directional, or audio feedback telling you that you were hit or from which direction.

**(b) Exact Verified Root Causes in Code:**
- `player_controller.gd:1083-1088` (`receive_primate_attack`) does not even take an `attacker_pos` parameter.
- `health_trauma.gd:44-68` deducts HP silently (`HUDController` does not even subscribe to `EventBus.player_trauma_changed`).
- `AudioDirector` has zero player hurt/flesh-impact SFX, zero directional damage arc, zero pain/blood edge vignette flash, and zero camera flinch punch.

**(c) Proposed Dev-Session 3 Fix:**
- Pass `attacker_world_pos` and damage type on every melee bite/claw, spear stab, thrown rock/boulder, hornet drop, blast, or burn tick.
- Render a **Directional Damage Arc** around screen center pointing toward the damage source + brief crimson edge vignette pulse + proportional camera flinch punch.
- Add distinct hurt/impact SFX per damage source + muffled low-HP heartbeat below `30 HP`.

---

### `P3` — Polished Stealth & Line-of-Sight Detection Indicator ("Is Stealth Actually Working?")
**(a) What You Felt:** No clear, polished way to tell whether crouching in ferns/shadows is actually hiding you, or whether an ape's line of sight is spotting you before it is already attacking.

**(b) Exact Verified Root Causes in Code:**
- `primate_agent.gd:362-401` (`_can_detect_player`) is an instant `0.0s` binary flip (`false → true` on a single physics frame with zero buildup grace window) and emits zero awareness/detection state to `HUDController`.
- Even though `player_controller.gd:610-641` applies real crouch/brush concealment (`0.45x`), night darkness (`0.58x`), and rain footstep muffle (`0.65x`), the HUD shows zero feedback that those stealth bonuses are active.

**(c) Proposed Dev-Session 3 Fix (Polished *Far Cry 3/4* + *Metro* Hybrid):**
1. **Smooth Detection Buildup (`0.0 → 1.0` over `0.8s–2.2s` scaled by distance, stance, brush, light & paranoia):** Replaces instant 1-frame spotting so peeking out briefly gives you a split-second tactical window to slide or duck back into ferns.
2. **Curved Directional Awareness Arcs:** Minimal curved arcs around the crosshair perimeter (hidden at `0`, only shown while an ape's awareness `> 0.15`): translucent white/amber fill as an ape catches movement or hears something → sharp crimson pulse + subtle tension audio sting when it reaches `1.0` (spotted).
3. **Diegetic Concealment Cue:** Subtle soft dark-leaf edge vignette (and/or dimming/tightening crosshair stealth brackets) whenever crouched inside valid dense fern/brush cover, opening up if you stand or switch your Flashlight ON (`+42%` visibility).

---

### `P4` — Hitboxes Feel "Jumpy and Off; Can't Tell What I'm Hitting"
**(a) What You Felt:** Shots felt inconsistent and disconnected from the ape meshes, with little clarity on whether bullets landed, grazed, or missed.

**(b) Exact Verified Root Causes in Code (6 Distinct Bugs):**
1. **Visual Mesh vs. Capsule Hitbox Mismatch (`primate_agent.gd:176-183` vs. `procedural_primate_rig.gd:56-105`):** Physics uses one rigid upright `CapsuleShape3D` centered at `(0, h * 0.5, 0)`, whereas `ProceduralPrimateRig` leans forward `25°–32°` in knuckle-walking posture — so the visible head, muzzle, and shoulders stick **`0.35m–0.65m` forward outside the collision capsule**. Shots aimed cleanly at an ape's head pass through empty air!
2. **Unscaled Alpha & Titan Hitboxes (`procedural_primate_rig.gd:78` vs. `primate_agent.gd:179`):** Visual meshes scale up to `1.18x` for Alphas and `1.36x` for the Mountain Gorilla Titan, while `CollisionShape3D` remains unscaled at `1.0x`.
3. **Hidden 50% RNG Headshot Coin-Flip (`primate_agent.gd:1440-1446`):** `if _rng.randf() < 0.50:` literally flips a coin and turns **50% of genuine headshots** into low-damage `"armor_glance"` body hits!
4. **Broken Facing Vector for `"rear"` Hits (`player_controller.gd:901`):** `_compute_hit_zone()` reads `-ape.global_transform.basis.z`, which is *always* `(0, 0, -1)` North because `PrimateAgent` rotates `visual_anchor.rotation.y`, not the root body!
5. **1-Frame Position Teleports & Stagger Snaps (`primate_agent.gd:231, 350, 501, 512`):** Fence vaults teleport `global_position` by `~2.6m` in 1 frame; `apply_hit_stagger()` overwrites horizontal `velocity` instantaneously on every bullet/pellet.
6. **Oversized Square Hero-Tree Colliders & Tracer Parallax (`pelagus_island_builder.gd:521`, `weapon_viewmodel.gd:279`):** Hero trees use `1.4m` wide square `BoxShape3D` boxes around `0.88m` cylindrical trunks, catching shots aimed cleanly past the bark; meanwhile, tracers originate from the offset viewmodel muzzle rather than clearly converging on `hit_pos`.

**(c) LOCKED Dev-Session 3 Architecture — Full-Body Anatomical Hurtboxes With Area-Specific Effects (User Locked!):**
- Attach **real per-part `Area3D` hurtboxes covering the ENTIRE animated ape body** directly as children of `ProceduralPrimateRig`'s animated pivots on dedicated **Hurtbox `Layer 8`** (matching exact `25°–32°` knuckle-walk lean, limb swings, and `1.18x / 1.36x` Alpha/Titan scale):
  - **Head / Face:** High critical/lethal damage + severe head-snap stun (Gorilla thick skull crest still resists `<0.32 AP` light rounds unless hit in unshielded face/neck or with high-caliber rifles).
  - **Left & Right Arms:** Cuts melee/throw damage, **forces the ape to drop held Scrap Shields, Stolen Rifles, Spears, or Carried Traps immediately**, and slows canopy climbing!
  - **Left & Right Legs:** Cripples movement speed (`-40%` limp), **breaks a Gorilla `CHARGE_AND_RAM` mid-charge**, and makes sprinting apes stumble!
  - **Torso / Chest:** Baseline `1.0x` center-mass hit + physical stagger (blocked frontally by Gorilla Scrap Shield).
  - **Back / Rear Flank:** Bypasses frontal Scrap Shield (`1.45x` flank damage) and dislodges armor!
- Remove the `50%` RNG coin-flip so hit zones are 100% deterministic; fix rear facing checks to read `visual_anchor.global_transform.basis.z`; replace 1-frame fence teleports with smooth parabolic arcs; replace square Hero-Tree colliders with fitted `CylinderShape3D` shapes.
- Add crisp crosshair hit-confirm markers (white = body/limb, amber/cripple pulse = limb disarm/limp, gold/red double-tick + crunch SFX = headshot/kill, grey spark + clank = shield/brow glance) and an **`F9` Live Full-Body Hitbox Wireframe overlay** in `SpectatorInspector`.

---

### `P5` — Hard to Spot / Visually Read the Apes in the Jungle
**(a) What You Felt:** Even beyond deliberate stealth/ambushes, apes visually disappear into terrain/foliage and are hard to pick out clearly with your eyes.

**(b) Exact Verified Root Causes in Code (5 Bugs):**
1. **Crushed Dark Albedo Colors (`species_registry.gd:77, 99, 191, 213, 285` + `pelagus_island_builder.gd:337`):** Fur colors sit in `0.08–0.24` RGB (`Siamang`, `Gibbon`, `Bonobo`, `Common Chimp`, `Mountain Gorilla`), melting directly into `0.10, 0.18, 0.09` terrain moss under ACES tonemapping + `1.85` SSAO with zero Fresnel rim separation.
2. **Stacked Double Fog (`pelagus_island_builder.gd:249, 288-292`):** Both `env.fog_enabled` and `1.35x` `env.volumetric_fog_enabled` stack simultaneously, washing out mid-range (`25m–55m`) silhouettes even in clear daytime.
3. **Lesser Apes Crawling Inside `1m` Grass (`dynamic_wildlife_director.gd:361`, `species_registry.gd:78, 100`):** `0.8m–0.9m` tall Gibbons and Siamangs spawn and walk on the ground completely submerged inside `0.92m–1.15m` MultiMesh grass/shrubs instead of up in the canopy.
4. **Zero Scouting Tag Persistence (`player_controller.gd:1046-1081`):** Identifying an ape through `[B]` Binoculars shows one line of text only while holding `[B]` — lowering binoculars leaves zero tracking indicator.
5. **Asymmetric Tree LOS (`O1` below):** Visual foliage obscures your view of the apes while the apes raycast right through 99% of tree trunks.

**(c) Proposed Dev-Session 3 Fix:**
- Give `ProceduralPrimateRig` a natural **Fresnel fur rim-sheen shader / sunlit highlight** + higher-contrast anatomical markings (clearer facial skin, brows, chest, silver saddles, vivid Pongo rust-orange fur, prominent Alpha scars/crest).
- Rebalance daytime fog so `0–55m` stays crisp and readable while far ridges keep atmospheric depth.
- Move Siamangs & Gibbons onto canopy branches during patrol, add optional `[B]` Binocular scouting tags, and pair movement with rustling foliage particles + clearer directional 3D vocal cues.

---

### `P6` — Mandatory Pre-Deployment Tutorial Sandbox ("Aethelgard Training Facility")
**(a) What You Felt:** Dropping a new player directly onto Pelagus Island leaves them figuring out complex controls, stealth, water, corpse disposal, and camp relocation mid-chaos.

**(b) Exact Verified Root Cause in Code:** `project.godot:15` sets `run/main_scene = "res://scenes/world/pelagus_island.tscn"` directly, showing only a static text panel (`HUDController._briefing_panel`) while live AI, fuel drain, and Day 1 time are already running behind it.

**(c) Proposed Dev-Session 3 Architecture:**
- Build a dedicated **`res://scenes/world/training_facility.tscn`** (*Aethelgard Pre-Deployment Training Range*) wired into a clean Main Menu flow.
- Controlled bunker + enclosed outdoor jungle courtyard with zero wild AI escalation, zero fuel/time pressure, and an active station checklist gating the Deployment Chopper/Door until completed:
  1. **Agility & Water Course:** Walk/Sprint, Crouch, `Shift+C` Slide under obstacle, `Space` Ledge Vault, 3-Depth Water Pool (ankle splash → waist blood-wash → deep swim slinging Primary Rifle).
  2. **Firing & Hitbox Range:** Bolt Rifle / Sidearm ADS, reload, deterministic Headshot vs. Armored Scrap-Shield mock targets, Hitmarkers, and safe **Damage Direction Arc** simulation.
  3. **Stealth, Brush & Distraction Bay:** Stationary mock ape showing real `130°` cone & smooth detection arc, crouching inside ferns for concealment cue, `[V]` Rock toss, `[F]` Silent Rear Machete Takedown, Machete bamboo-cutting & paranoia warning.
  4. **Bio-Containment & Medical Bay:** `[E]` Corpse Drag into ferns/water, Road Flare incineration (`+\$25`), simulated Bleeding/Maul + `[4/5/6]` Gauze/Splint/Stim, and safe Weapon-Retention / Downed Knife Struggle practice.
  5. **Camp, Tracking & Economy Bay:** `[B]` Binoculars + `[X]` Extractor on dummy Alpha, Cryo-Case → Cryo-Cooler deposit, Generator toggle/refuel, Bedroll/Cooler packing rule, `[M]` Paper vs. Digital Camp Map, `[TAB]` Camp vs. `+5%` Field Air-Drop.
- Save completion flag to `user://canopy_profile.json` so after graduating once, players can deploy straight to Pelagus Island or replay the Training Range anytime from the Main Menu.

---

### `P7` — Abrupt 1-Frame Day/Night Light-Switch Flip
**(a) What You Felt:** Daytime jumps straight into dark night instantaneously rather than drifting naturally through sunset and dusk.

**(b) Exact Verified Root Cause in Code (`pelagus_island_builder.gd:265-292`):**
`sun_light.light_energy` (`1.45` vs `0.06`), `sun_light.light_color`, `sun_pitch` (`-22°` vs `-42°`), `sky_material` colors (`energy_multiplier` `1.0` vs `0.14`), `env.ambient_light_energy` (`0.62` vs `0.08`), and `env.fog_light_color` are all hardcoded binary `if is_night:` ternaries with **zero smooth blending**. The moment `cycle_time_sec` ticks from `479.99` to `480.0`, the entire world snaps from sunny afternoon to pitch-black night in a single `0.016s` frame!

**(c) Proposed Dev-Session 3 Fix:**
- Drive all sky, sun, moon, fog, ambient light, exposure, and wildlife behavior from one continuous 24-hour astronomical curve (`solar_altitude`, `daylight_factor [0..1]`, `twilight_warmth [0..1]`):
  - **Pre-Dawn Mist → Golden Sunrise → Crisp Daylight → Amber Golden Hour → Long Violet Dusk → Moonlit Jungle Night**.
  - Continuous sun movement across the sky handing off smoothly to a cool silver **Moon `DirectionalLight3D`** and fading night stars.
  - Smooth scaling for ape sight range (`darkness_factor`), diurnal roosting/waking, camp floodlight fade-in, and crossfading daytime birds/cicadas → dusk crickets/frogs.

---

## 2. 18 Additional Overlooked Issues Discovered in Full Codebase Sweep (`O1–O18`)

> A line-by-line audit of all 45 `.gd`, `.tscn`, and `.gdshader` scripts revealed 18 significant bugs, fairness gaps, soft-locks, and FPS bottlenecks you haven't hit yet (or that were distorting your playtest).

### 2.1 AI, Stealth Fairness & World Physics (`O1–O6`)

| ID | Severity | Issue & Exact Location | What Happens in Play | Proposed Fix |
|----|----------|------------------------|----------------------|--------------|
| **`O1`** | **CRITICAL** | **Apes have X-ray vision & walk/shoot straight through 99% of jungle trees** (`pelagus_island_builder.gd:520, 544-608`, `primate_agent.gd:394-398`) | Only the `40` Hero Trees have physics colliders. All `~3,850` MultiMesh trunks, bamboo clumps, and rocks have **zero colliders** — you walk through trees like ghosts, bullets don't hit trunks, and apes spot/spear-throw straight through thick timber that looks like solid cover to you. | Stream lightweight static `CylinderShape3D` / `SphereShape3D` colliders within `~75m` of the player/combatants so tree trunks and boulders physically block movement, bullets, and ape Line-of-Sight. |
| **`O2`** | **HIGH** | **"Climbable 16m Marsh Radio Tower" cannot be climbed** (`pelagus_island_builder.gd:764-783` vs. `primate_agent.gd:650-675`) | The Bornean Orangutan Alpha spawns `14.3m` up on the tower deck and has full 3-stage anti-climb deterrence (`5.2–11.5m` debris throws, `<5.2m` pole shove), **but the tower has zero ladder, stairs, or climbable rungs** — players are stuck at ground level. | Add a real climbable ladder/stairs up the 16m Marsh Radio Tower so you can ascend and experience the vertical Red Watchman fight as designed. |
| **`O3`** | **HIGH** | **Siamangs & Gibbons spawn and patrol on the ground inside `1m` grass** (`dynamic_wildlife_director.gd:361`, `primate_agent.gd:614-623`) | `0.8m–0.9m` tall Lesser Apes walk at ground height completely submerged inside `0.92m–1.15m` MultiMesh grass/shrubs instead of moving through the high canopy (`8m–14m`), making them virtually invisible. | Default Siamangs & Gibbons to canopy perches and `CanopyGraph` branch routes during natural patrol, descending only briefly to grab ground loot. |
| **`O4`** | **HIGH** | **`camp_perimeter_calm` never resets after first Silent Raid — breaking `[H]` Rest forever** (`raid_director.gd:67`, `game_state.gd:161, 289`) | `launch_silent_raid()` sets `camp_perimeter_calm = false`, and `set_camp_perimeter_calm(true)` is **only** called after the Act II Sample 9 Siege! After your very first Act I raid, Tent Rest/Healing is permanently locked out for the rest of the game. | Automatically reset `camp_perimeter_calm = true` once zero hostile/raiding apes remain within `55m` of Forward Camp for `15s`. |
| **`O5`** | **MEDIUM** | **Player Blood Trail is recorded & washed in water, but never tracked by apes** (`health_trauma.gd:98-102, 171`) | `HealthTrauma` records up to `32` `blood_trail_points` when Bleeding and clears them when you wade in water, **but zero scripts ever read `blood_trail_points`**. | Let searching/patrolling Chimps detect unwashed `blood_trail_points` within `16m` and follow the scent trail until washed off in waist-deep water or bandaged. |
| **`O6`** | **MEDIUM** | **Highland Rope Bridge collider doesn't tilt with the snapped visual deck** (`rope_bridge_controller.gd:34-38, 71`) | When the Tapanuli Orangutan snaps the guide-rope, `deck_pivot` tilts `24°`, **but `deck_coll` is parented to `self` (`0°`)**, so players walk on flat invisible air above/below the tilted planks. | Parent `deck_coll` to `deck_pivot` and add gentle sideways slip drift when sprinting upright across a snapped `24°` bridge. |

### 2.2 Controls, Inventory, Combat & Death-Spiral Bugs (`O7–O10`)

| ID | Severity | Issue & Exact Location | What Happens in Play | Proposed Fix |
|----|----------|------------------------|----------------------|--------------|
| **`O7`** | **HIGH** | **Severe `[F]` & `[E]` Keybind Collisions** (`player_controller.gd:162, 181, 184, 984`) | `[F]` is bound to *both* **Flashlight** and **Silent Rear Takedown** — pressing `[F]` slightly out of range (`2.95m`) or on an alerted ape at night flips your bright Flashlight ON (`+42%` visibility!). `[E]` is overloaded across loot, camp objects, corpse drag, CQC struggle, and `F4` fly-up. | Separate Silent Takedown and Flashlight onto non-conflicting keys (e.g., `[F]` Takedown / Finisher & `[L]` Flashlight, or Mouse4/Hold-Tap), and require **Hold `[E]` (`0.35s`)** to drag corpses so tapping `[E]` always loots cleanly. |
| **`O8`** | **CRITICAL** | **Death/Respawn Soft-Lock & Permanent Gear Deletion** (`inventory_loadout.gd:313-342`, `player_controller.gd:1110-1125`) | 1. Dying while carrying a packed **Bedroll**, **Cryo-Cooler**, or **Alpha Vials** wipes `carrying_bedroll`, `carrying_cooler_unit`, and `cryo_case_vials` **without dropping them on the ground or returning them to camp — permanently soft-locking the run!**<br>2. Dying strips your starter `bolt_rifle`; if an ape steals it (`queue_free()`) and you have `< \$240`, `bolt_rifle` isn't in `[TAB]` shop, leaving you soft-locked with only a Machete.<br>3. Respawn cuts instantaneously in 1 frame with zero death message and zero `[DEATH LOOT]` marker on Compass/Map. | Never delete Bedroll, Cryo-Cooler, or Alpha Vials on death (spawn an indestructible blinking `[RECOVERY PACK]` at `death_pos` marked on Compass & Map); stop apes from permanently deleting stolen guns after backfire; keep a Tent backup rifle / cheap surplus Bolt Rifle in `[TAB]`; add a `2.5s` KIA fade transition. |
| **`O9`** | **HIGH** | **`[G]` blindly throws Frag Grenades first + thrown item tunneling** (`player_controller.gd:966-981`, `world_item.gd:2`) | `try_throw_backpack_item()` throws whichever item appears first in hardcoded priority `["frag_grenade", "flashbang", "road_flare", ...]`. Trying to drop a Road Flare onto a corpse throws a live Frag Grenade in your face if you happen to carry one! High-speed throws can also tunnel through thin floors/walls. | Add a `[Z]` (or Mouse Wheel) **Active Throwable/Trap Selector** shown on HUD so `[G]` throws only what you selected, and enable `continuous_cd = true` on thrown `WorldItem`s. |
| **`O10`** | **MEDIUM** | **Carrying the Cryo-Case locks your Primary Rifle with no way to set the Case down** (`inventory_loadout.gd:122, 162`, `player_controller.gd:948`) | Once you extract an Alpha sample, `carrying_cryo_case` locks slot `[1]` until you hike back to camp. Pressing `[Q]` drops your Sidearm/Machete instead of letting you set the Cryo-Case down on the ground to fight an ambush with your rifle. | Pressing `[Q]` (or pressing `[1]` twice) while holding the Cryo-Case sets down a visible glowing `CryoCase` prop on the trail (marked within `40m` on compass) so you can fight with your rifle and pick it back up. |

### 2.3 Save/Load, Open-World Pacing, Supply Drops & Act III Bugs (`O11–O14`)

| ID | Severity | Issue & Exact Location | What Happens in Play | Proposed Fix |
|----|----------|------------------------|----------------------|--------------|
| **`O11`** | **HIGH** | **Save/Load drops player position, local territory cells, paranoia & biome pools — and breaks local isolation** (`save_manager.gd:9-40`, `island_blackboard.gd:92-93, 288-323`) | Loading a save teleports you back to camp, resets camp fuel/tent HP/living pools, and leaves `provoked_cells` empty — which triggers `is_species_provoked_at()` (`line 92`) to fall back to global `provoked_species`, instantly turning one previous Sector 1 skirmish into **100% island-wide hostility across all 5 biomes**! | Persist `provoked_cells`, `cell_paranoia`, `biome_living_pool`, player world transform, camp fuel/HP/spoilage, and left-behind camp bundles cleanly in `canopy_save.json`. |
| **`O12`** | **MEDIUM** | **Walking north prematurely advances Campaign Act & awards `+\$250` with 0 samples** (`pelagus_island_builder.gd:227-230, 1134-1149`) | Crossing `z <= 170` flips `current_act = 2` on Day 1 with zero samples, and relocating Camp `C1 → C2` awards `+\$250` Clean Survival Bonus ("all vials secured unbroken") even when you have collected zero vials! | Gate `current_act` by actual sample progress (`Act II >= 4` samples, `Act III = 10` samples) and require `>= 1` newly chilled sample for the Clean Survival Bonus. |
| **`O13`** | **MEDIUM** | **Field Air-Drops can fall through cave roofs or sink into deep water** (`hud_controller.gd:808-814`, `parachute_supply_pod.gd:44`) | Ordering a `+5%` Near-Player Supply Drop while inside Sector 3/5 caves or swimming drops the crate through solid rock ceilings or deep underwater. | Detect cave roofs and deep water (`> 0.45m`) and either block with a clear radio message or offset the drop onto the nearest open bank/clearing mouth. |
| **`O14`** | **MEDIUM** | **Act III `clean_sweep_nest` box bypasses the Heartland Cave moral choice** (`sector_interactable.gd:53-59` vs. `primate_agent.gd:1538-1545`) | Inside Heartland Sanctuary Cave, interacting with the orange `clean_sweep_nest` box marks Protocol Clean Sweep complete in one click even while all 6 wounded sanctuary apes are still alive beside you. | Remove the shortcut bypass or require resolving the sanctuary survivors/nests properly so Act III's final choice (`Ending 1` vs `Ending 4`) carries weight. |

### 2.4 Performance (`3.43M` Triangle Waste on Mid-Range GPUs), Main Menu, HUD & Audio Ambience (`O15–O18`)

| ID | Severity | Issue & Exact Location | What Happens in Play | Proposed Fix |
|----|----------|------------------------|----------------------|--------------|
| **`O15`** | **MEDIUM** | **`3.43M` triangles/frame geometry waste** *(Live-corrected: RTX 5050 hits `~349 FPS` without screenshot stalls, but `3.43M` tris stresses GTX 1660 / RTX 3050 / Steam Deck GPUs!)* (`jungle_foliage_streamer.gd:61-76, 306-309`, `pelagus_island_builder.gd:604, 719, 1321`) | 1. `72/72` MultiMesh undergrowth nodes render `~18,000` high-poly spheres out to `220m` with zero `visibility_range_end` fade.<br>2. `5,147` distant `JungleCrownsMM` spheres cast real-time directional shadows every frame.<br>3. `_make_colored_box()` creates uncached per-object `StandardMaterial3D` materials (`~300+` extra draw calls). | Add smooth distance fade (`75m` grass, `115m` ferns/shrubs), use lightweight crossed-frond blades for grass/ferns, turn off distant `JungleCrownsMM` shadows (keep Hero Trees & trunks shadowed), and share materials in `_make_colored_box()` — cutting primitives from `3.43M` → `<500k`. |
| **`O16`** | **HIGH** | **No Title / Main Menu Screen & Unreachable Co-op UI** (`project.godot:15`, `session_authority.gd:67-86`) | The game boots directly into the island. Meanwhile `SessionAuthority` already has working ENet LAN Host/Join code, **but zero UI exists anywhere** to choose `Continue`, `New Expedition`, `Training Facility`, `Co-op`, or `Settings` before spawning. | Build a clean atmospheric Title / Main Menu screen (`Continue`, `New Expedition`, `Aethelgard Training Range`, `Settings`, `Quit`, plus optional Co-op tab if enabled in `DS3-Q25`). |
| **`O17`** | **MEDIUM** | **Raw Debug-Style HUD Text, Map Legend Clipping & Missing Audio/Video Settings** (`hud_controller.gd:411-460, 770-782`, `tactical_map_panel.gd:34, 62`) | Bottom-left HUD prints raw internal IDs (`Weapon: bolt_rifle`, `frag_grenade`), `[M]` map's long legend can clip `800px` bounds, and `Esc` Pause Menu lacks FOV, Audio sliders (Master/SFX/Voice), Invert-Y, VSync, and a quick Controls Reference card. | Replace raw IDs with friendly names + sleek graphical HP/Stamina/Battery bars, Trauma icons & Selected Throwable slot; wrap Map legend cleanly; add full Audio/FOV/Invert-Y/VSync controls + Controls tab in `Esc`. |
| **`O18`** | **MEDIUM** | **Dead-Silent Jungle Outside Rainstorms** (`audio_director.gd:103-150`) | Between discrete gunfire/call cues in clear weather, the island produces `0 dB` ambient forest sound. | Add a soft synthesized 3D biome ambience loop (daytime canopy breeze & birds crossfading at dusk to crickets/frogs) — **which drops into dead silence when an Alpha or hunting pack stalks `<35m`**, reinforcing `P1` & `P5`! |

---

## 3. Proposed Dev-Session 3 Engineering Milestones (Draft Roadmap)

| Milestone | Scope | Issues Covered |
|-----------|-------|----------------|
| **3.1 Hitboxes, Gunplay & Damage Feedback** | Rig-attached 3-zone hurtboxes (`Head / Torso / Limbs`) matching lean & Alpha/Titan scale, deterministic headshots, crosshair hitmarkers + distinct impact SFX, directional player damage arcs + crimson vignette + camera flinch + hurt SFX, `[Z]`/`Wheel` throwable selector, `[Q]` set-down Cryo-Case, keybind cleanup, `F9` hitbox wireframe | `P2`, `P4`, `O7`, `O9`, `O10` |
| **3.2 Emergent Belief Escalation & AI Fairness** | Acoustic stimulus model with location scatter, per-ape decaying `suspicion_belief` & species-authentic `INVESTIGATE_SOUND` behaviors, audible call-and-answer chains, `base_heat`/`provoked_cells` decay, chunked tree/boulder colliders blocking movement/bullets/LOS, Chimp blood-scent tracking, `camp_perimeter_calm` auto-reset | `P1`, `O1`, `O4`, `O5` |
| **3.3 Polished Stealth UX & Ape Readability** | Smooth `0.8s–2.2s` detection buildup, curved directional awareness arcs + brush-concealment edge vignette, Fresnel fur rim-sheen + higher-contrast species markings, balanced daytime fog, arboreal Siamangs/Gibbons, optional `[B]` scouting tags, eerie wildlife-silence cue + ambient audio bed | `P3`, `P5`, `O3`, `O18` |
| **3.4 Continuous Day/Night, Landmarks & World Polish** | Continuous 24h solar/lunar lighting curves (Dawn/Day/Golden Hour/Dusk/Moonlit Night), darkness-scaled stealth & roosting, climbable 16m Marsh Radio Tower ladder, tilted Rope Bridge collider + slip drift, cave/water Supply Drop safety guards, `120–180+ FPS` foliage & shared-material pass | `P7`, `O2`, `O6`, `O13`, `O15` |
| **3.5 Main Menu, Death/Save Integrity & HUD Upgrade** | Atmospheric Main Menu, fair Respawn `[RECOVERY PACK]` + compass/map pin + backup rifle protection + KIA transition, full Save/Load serialization, sample-gated Act/Bonus rules, Act III cave choice fix, clean tactical HUD bars + full Audio/FOV/VSync/Controls settings | `O8`, `O11`, `O12`, `O14`, `O16`, `O17` |
| **3.6 Mandatory Pre-Deployment Training Facility & Verification** | Standalone `Aethelgard Training Range` covering every survival/combat/stealth/camp mechanic with live checklist gating first deployment (plus menu replay), full headless regression suite + live `120+ FPS` Forward+ RTX 5050 visual verification | `P6` + All |

---

## 4. Dev-Session 3 Master Design Questionnaire (`DS3-Q1` to `DS3-Q26`)

> Fill in your letter choice (or custom preference) on each **`Your Answer:`** line below. Once complete, hand this back and Dev-Session 3 will implement every decision verbatim with zero guesswork.

### Group A — Emergent Escalation & Primate Belief (`P1`)

**`DS3-Q1` — Noise Alone vs. Sight/Body Evidence to Hunt:** Can apes *ever* transition into an all-out hunt (`COMBAT_TACTICAL`) from gunfire noise alone, or must they always confirm via sight or a dead body first?
- *A (Recommended — Hybrid Corroboration):* `1–2` unsuppressed shots **never** trigger a hunt — nearby apes only investigate the rough sound area cautiously. However, **`3+` repeated loud gunshots/explosions within `25s` at `<45m`** lets aggressive species (Chimps/Gorillas) triangulate your firing position and hunt, while sight or a fresh corpse always confirms immediately.
- *B (Strict Sight/Corpse Only):* Apes **never** enter combat from noise alone no matter how much you shoot; they only converge to investigate and must physically see you or find a corpse to attack.
- *C:* Single close gunshot (`<20m`) immediately triggers combat, distant shots (`>20m`) only investigate.
- **Your Answer:** **A (LOCKED)**

**`DS3-Q2` — Can Alarm Calls Draw in the Biome's Alpha?**
- *A (Recommended):* Only if the Alpha is **already materialized/active within `140m`** AND a troop has **confirmed visual contact or found fresh dead troop mates** (`2+` alarm call chains) — stray unconfirmed noise never pulls an Alpha across the biome.
- *B:* Alphas stay strictly in their lair/territory until *you* track or approach them (`0` alarm-call pull).
- *C:* Any loud alarm call chain in the biome slowly draws the Alpha toward the skirmish even before you track its 3 clues.
- **Your Answer:** **A (LOCKED)**

**`DS3-Q3` — Ape Belief / Alert Memory Duration (De-escalation Window):** Once you break Line-of-Sight and go silent after a skirmish or gunshot, how long should apes actively search/remember before cooling back down to natural patrol?
- *A:* Short (`~45–60 seconds`) — fast tactical reset.
- *B (Recommended):* Medium (`~2 minutes` active search → decays to elevated local `Troop Paranoia` for `5 minutes`, then calm).
- *C:* Long (`~4–5 minutes` active search; provoked territory stays on hair-trigger until nightfall/next day).
- **Your Answer:** **B (LOCKED)**

**`DS3-Q4` — Alarm Call & Escalation Cues (Audio vs. UI):** How should incoming ape investigations and alarm-call chains be communicated to you?
- *A (Recommended — Pure Diegetic Audio + World Cues):* Audio & natural world cues **only** — jungle birds abruptly go dead-silent, followed by directional 3D call-and-answer hoots and rustling brush (zero immersion-breaking HUD warning banners).
- *B:* Audio cues **plus** a subtle compass ripple / directional acoustic wave tick on the Top Compass.
- *C:* Clear HUD text/icon warning whenever an alarm call is answered.
- **Your Answer:** **A (LOCKED)**

---

### Group B — Day / Night Cycle & Darkness (`P7`)

**`DS3-Q5` — Real-Time Full 24-Hour Day/Night Cycle Length:** (Currently `14 minutes`: `8m` day / `6m` night.)
- *A:* Keep `14–16 minutes` (`~10m` day+twilight / `~6m` night).
- *B (Recommended):* **`24 minutes`** (`~14m` daylight, `~4m` combined Dawn + Golden-Hour/Dusk twilight, `~6m` night) — long enough that dawn/sunset feel gradual and meaningful during an expedition.
- *C:* Long immersion cycle (`36–40 minutes` per full 24h day).
- **Your Answer:** **B (LOCKED — 24-minute cycle: `1080s` day/twilight + `360s` night)**

**`DS3-Q6` — Nighttime Darkness Level & Lunar Events:**
- *A (Moonlit & Playable):* Cool silver moonlight + sky ambient lets you navigate trails and spot silhouettes at `15m–25m` without the flashlight (flashlight helps in thick canopy/caves, at `+42%` detection risk).
- *B (True Horror Pitch-Black):* Deep jungle canopy blocks almost all starlight — beyond `4m–6m` is near-black without your Flashlight, Road Flares, Camp Floodlights, or Act III Thermal.
- *C (Recommended — Canopy/Weather-Driven Hybrid):* Open beaches, clearings, and highland ridges are **moonlit and readable (`20m+`)**, while **deep triple-canopy jungle (`Sector 3`), storm cover, and caves drop into near-pitch horror darkness** requiring your Flashlight or Flares.
- **Your Answer:** **6-I (LOCKED — C Hybrid Canopy Darkness + Full 4-Event Lunar Cycle: Quarter Baseline → Full Silver Moon → Waning Crescent → New Blackout Moon, plus Blood Eclipse Moon every 5th night / Act II+)**

**`DS3-Q7` — Should Dusk & Dawn Be the Best Tactical Stealth Windows?**
- *A (Recommended — Yes, Golden Stealth Window):* During **Dawn & Dusk twilight**, low-angle shadows cut diurnal apes' vision range by `-30%` while nocturnal Western Chimps haven't fully emerged yet AND you don't need your giveaway Flashlight — making Dusk/Dawn the ultimate hunter's window.
- *B:* Keep stealth modifiers linear with darkness (midnight is always stealthiest, noon is brightest).
- **Your Answer:** **A (LOCKED)**

---

### Group C — Stealth UX & Line-of-Sight Feedback (`P3`, `O1`)

**`DS3-Q8` — Stealth Detection & Concealment UI Style:** Which combination feels closest to the polished feel you want?
- *A:* Single center/top **Detection Eye Icon** that opens/fills as any ape notices you.
- *B (Recommended — Curved Directional Awareness Arcs + Diegetic Brush Vignette):* Sleek, minimal **curved awareness arcs** around the center screen pointing toward whichever ape is currently filling detection (translucent white = glimpsed/curious → amber = searching → crimson pulse + sting = spotted), **paired with a subtle soft leaf-shadow screen-edge vignette & dimmed crosshair** whenever crouched inside valid fern/brush/shadow cover.
- *C:* Minimalist Concealment Bar/Eye near bottom-left vitals only (no directional arcs showing *where* the looker is).
- *D:* Faint world-space outline/vision shimmer around looking apes when crouched.
- **Your Answer:** **B (LOCKED)**

**`DS3-Q9` — Detection Buildup Grace Time & Settings Toggle:**
- *A (Recommended):* Always on by default (with a **"Hardcore / No Stealth HUD"** toggle in `Esc` Settings), using a **`0.8s–2.2s` distance/cover-scaled buildup** so peeking out briefly doesn't trigger instant psychic spotting.
- *B:* Always forced on for everyone; `0.8s–2.2s` buildup.
- *C:* Near-instant (`<0.3s`) spotting at close range, slow (`2.0s+`) only past `18m`.
- **Your Answer:** **A + B Combined (LOCKED — Always ON during first run; "Hardcore / Hide Stealth HUD" toggle in `Esc` Settings unlocks ONLY after 1st campaign completion)**

**`DS3-Q10` — Physical Tree Trunk Colliders & True Tree-Cover Stealth (`O1`):** Currently `3,850` MultiMesh trees have zero colliders (you walk through them and apes see right through them). How should we handle tree collision?
- *A (Recommended):* Stream **real cylinder/boulder colliders on all nearby trees & rocks (`<=75m`)** so you cannot walk through trunks, bullets spark bark on impact, and leaning behind a thick tree trunk **genuinely blocks ape Line-of-Sight**.
- *B:* Block ape LOS raycasts, bullets, and big tree trunks, while letting players/apes push past thin bamboo culms (`<0.25m` radius) so dense bamboo groves never snag movement.
- **Your Answer:** **10-I + Heavy Bamboo Rule (LOCKED — Thick trunks/boulders `>=0.35m` are 100% solid blocking movement/bullets/spears/LOS; Heavy dense bamboo cluster cores become solid barriers until Machete-cut; bamboo brush slows walk/sprint `-18%`, slows/shortens `Shift+C` slide `-35%` & adds `+15%` reload drag + `-25%` cover; ferns/grass are walk-through stealth cover)**

---

### Group D — Combat Feel, Hitboxes & Player Hit Feedback (`P2`, `P4`)

**`DS3-Q11` — Getting-Hit Feedback Style (`P2`):**
- *A (Minimal-Realistic):* Subtle blood-edge vignette + camera flinch punch + visceral flesh/grunt SFX + low-HP heartbeat/ear-ringing (no directional arc).
- *B (Clear Tactical FPS):* Sharp **red directional damage arc** pointing to the attacker + screen flash + camera punch + distinct SFX per damage type (bite, spear, boulder, hornets, burn).
- *C (Recommended — Grounded Tactical Blend + Toggle):* Organic **crimson directional smear/arc** showing impact direction + camera flinch + distinct impact/pain SFX + low-HP heartbeat (directional arc toggleable in Settings).
- **Your Answer:** **C (LOCKED)**

**`DS3-Q12` — Headshot & Weakspot Damage Philosophy (`P4`):** (Once we replace the upright capsule with rig-attached full-body hurtboxes and remove the `50%` RNG coin-flip!)
- *A (Recommended — Precision Hunter Reward):* **Deterministic `2.5x` Headshot multiplier** (one clean Bolt-Rifle headshot drops small/medium apes instantly; `2–3` precision eye/jaw/rear shots drop Chimp/Orangutan Alphas; Gorillas still resist light pistol rounds on their thick skull crest/scrap shield unless flanked, hit in the face/neck gap, or shot with high-caliber rifles/slugs).
- *B (Extreme Realism / 1-Shot Headshots):* `3.5x–4.0x` Headshot multiplier — a rifle round to *any* unshielded head (except Titan/Gorilla brow plate) is near-lethal.
- *C (Tough Survival Horror):* Modest `1.5x` Headshot bonus so apes always take sustained firepower.
- **Your Answer:** **Full-Body Hurtboxes + A & B Combined (LOCKED — Deterministic `3.5x` unshielded Headshot + Gorilla brow deflection vs `<0.32 AP` light rounds + Arm hits force instant disarm of shields/rifles/traps/spears + Leg hits cause persistent `-42%` limp & cancel Gorilla ram charges + Back/Flank `1.45x` bypasses frontal shields)**

**`DS3-Q13` — Outgoing Hit-Confirm Crosshair Markers (`P2` / `P4`):**
- *A (Recommended):* Crisp minimal **`X` hitmarker ticks** + distinct impact audio: white tick = flesh hit, **red/gold double-tick + sharp crack** = headshot / lethal kill, **grey spark + metallic clank** = Gorilla scrap-shield or brow deflection (toggleable in Settings).
- *B:* No 2D crosshair hitmarker — rely purely on 3D blood mist bursts, physical ape hit-stagger animations, and 3D flesh-impact thuds.
- **Your Answer:** **A (LOCKED — white = torso, amber = arm disarm/leg cripple, red/gold double-tick + crunch = headshot/kill, grey spark + clank = shield/brow glance; toggleable)**

---

### Group E — Ape Visibility, Canopy Positioning & Scouting (`P5`, `O2`, `O3`)

**`DS3-Q14` — Where Was Spotting Apes Hardest During Your Playtest (`P5`)?**
- *A:* Primarily at **mid/far range (`25m–60m`)** through fog and foliage density.
- *B:* Even **close-up (`5m–20m`)** — dark fur colors blended into dark ground/bushes and silhouettes looked muddy.
- *C:* **Both** close-up contrast AND mid-range fog/foliage clutter.
- **Your Answer:** **C (LOCKED)**

**`DS3-Q15` — Binocular `[B]` Scouting Tag Persistence:**
- *A (Recommended — Grounded *Far Cry* Tracker):* Holding `[B]` Binoculars on an ape for `0.6s` **"tracks"** it for **`25–30 seconds`** (subtle clean chevron/marker above it while in or near LOS — fades if you completely lose it, and **zero** cheesy glowing X-ray wallhack through mountains).
- *B (Full Tactical Outline):* Binocular tagging outlines the ape clearly even behind bushes/trees for `30–45 seconds`.
- *C (Pure Naturalism — No Floating Tags):* Zero floating markers; improve visibility strictly via better fur contrast, sunlit Fresnel rim-sheen, reduced daytime fog, branch-shake motion, and 3D audio cues.
- **Your Answer:** **A (LOCKED)**

**`DS3-Q16` — Untagged Ape Visual Separation (Natural Rim Light vs. Highlight):**
- *A (Recommended):* **100% natural art/shader pass** — brighter, species-accurate fur & skin contrast (distinct faces, chests, silver saddles, vibrant orange Orangutans, visible Alpha battle-scars) + subtle realistic **sky/sun Fresnel fur rim-lighting** + toned-down daytime fog (never artificial glowing outlines without tagging).
- *B:* Add a faint automatic predator shimmer/outline whenever an ape attacks or enters `15m`.
- **Your Answer:** **A (LOCKED)**

**`DS3-Q17` — Lesser Apes in Canopy (`O3`) & Climbable 16m Radio Tower (`O2`):**
- *A (Recommended):* Keep **Siamangs & Gibbons up in canopy branches (`8m–14m`)** during normal patrol (shaking leaves & calling above you instead of hiding underwater inside `1m` ground grass) **AND add a real climbable ladder to the 16m Marsh Radio Tower** so you can climb up to confront the Bornean Orangutan Alpha (`"The Red Watchman"`).
- *B:* Keep Gibbons/Siamangs mostly on ground trails, just trim grass height; still add the Radio Tower ladder.
- **Your Answer:** **A (LOCKED)**

---

### Group F — Mandatory Pre-Deployment Tutorial Sandbox (`P6`)

**`DS3-Q18` — Tutorial Gating (All Mechanics vs. Core Stations + Optional Advanced Stations):**
- *A (Strict 100% Completion — Matches Your Request):* **Every single mechanic station** (Agility/Water, Shooting/Hitboxes, Stealth/Brush/Takedown/Rock, Throwables/Corpse Burn & Hide, Medical/Struggle, Camp/Cooler/Bedroll/Maps/Supply Drop) must be checked off before the Deployment Chopper/Door unlocks on a new profile.
- *B:* Require the **6 Core Survival Stations** (~5–7 min), while leaving **Species Mock-Rig Demos** as optional bonus bays in the same facility before boarding.
- **Your Answer:** **Adaptive A+B Combined (LOCKED — 6 Core Survival Bays are strictly required, then prompts "Have you played tactical survival FPS games before?" → Yes makes advanced bays optional; No keeps 100% of all bays strictly mandatory)**

**`DS3-Q19` — Tutorial Pacing & Layout Style:**
- *A:* **Step-by-step guided linear gauntlet** where `"Voice"` unlocks one bay door after another in strict sequence.
- *B (Recommended — Open Aethelgard Compound + Live Checklist):* A cohesive **Indoor Tactical Bunker opening onto an Enclosed Jungle Courtyard Range** where you can walk freely between numbered training bays (with clear signboards + `"Voice"` intercom prompts at each bay) and board the Deployment Chopper as soon as your HUD checklist hits `100%`.
- **Your Answer:** **B (LOCKED)**

**`DS3-Q20` — Species Behavior Demos & Returning-Player Skip Rule:**
- *A (Recommended):* Include a **Containment Observation / Mock-Rig Wing** teaching core primate tells (bluff-charge stand-your-ground rule, armored scrap shields, canopy hornet wash, sound traps) **without spoiling Act III's story twist**; mandatory once on first run (`user://canopy_profile.json`), then **skippable / replayable anytime from the Main Menu** on future runs.
- *B:* Do **not** preview species behaviors in the tutorial (keep all 10 species 100% mystery discoveries on the island); only teach human weapons, stealth, medical, water, and camp mechanics.
- **Your Answer:** **B + Combined Two-Stage `[J]` Containment Dossier (LOCKED — Zero species spoilers in tutorial; record behaviors via `[B]` Binoculars `+40%`, `[E]` Island Clues `+35%`, & First-Hand Encounters `+35%`, inspect raw notes anytime via `[J]`, and compile `100%` profiles at Powered Base Camp Terminal for `+$60` + tactical counters + Act III lie reveal)**

---

### Group G — Controls, Death/Respawn Fairness & Inventory UX (`O7–O10`)

**`DS3-Q21` — Resolving Keybind Conflicts (`[F]` Flashlight/Takedown, `[G]` Throwable Selector, `[Q]` Set Down Cryo-Case):**
- *A (Recommended — Clean Modern FPS Layout):*
  - **`[F]`** = Dedicated Melee / Silent Rear Takedown / Struggle (zero accidental flashlight turn-on!)
  - **`[L]`** = Toggle Flashlight (`[T]` remains Thermal in Act III)
  - **`[Z]` (or Mouse Wheel cycle)** = Cycle Active Throwable/Trap (`Frag` / `Flashbang` / `Road Flare` / `Decoy` / `Bear Trap` / `Claymore`) shown on HUD; **`[G]`** throws the *selected* item!
  - **`[E]`** = Tap to Loot / Interact; **Hold `[E]` (`0.35s`)** to Drag Corpse (never grab a heavy corpse by accident when looting ammo!)
  - **`[Q]`** = Set down carried **Cryo-Case** temporarily on the ground so you can draw your `[1] Primary Rifle` during an ambush!
- *B:* Keep `[F]` on Flashlight and put Silent Takedown on **`[Middle Mouse / V-hold]`**; still add Throwable cycling & Cryo-Case set-down.
- **Your Answer:** **A (LOCKED — plus `[J]` opens Field Dossier)**

**`DS3-Q22` — Death & Respawn Gear Recovery Rule (`O8` — Avoiding Soft-Locks):**
- *A (Recommended — Fair Tactical Corpse-Run):*
  - Packed **Bedroll, Cryo-Cooler, and Alpha Vials are NEVER deleted** — they drop in an indestructible blinking **`[RECOVERY PACK]`** marked on your Compass & Paper Map.
  - You respawn at your Tent after a `2.5s` `"KIA — RESPAWNING AT CAMP"` fade with your **Machete + a worn backup Bolt-Action Rifle (`5` rounds)**, and apes that steal a dropped firearm **drop it back on the ground** after their backfire sequence instead of deleting it!
- *B (Harsh Survival Corpse-Run, Fixed Bugs Only):* Still drop all firearms & backpack items in a Compass-marked `[DEATH PACK]` (respawning with Machete only), **but** add a `$100` Surplus Bolt-Rifle to the `[TAB]` shop and stop apes from `queue_free()`-deleting stolen guns so you can never permanently lose weapons or soft-lock.
- *C (Keep Weapons on Respawn):* Keep your Primary & Sidearm weapons on Tent respawn; only drop backpack consumables and unstored Cryo-Case vials at your `[DEATH PACK]`.
- **Your Answer:** **22-I / A (LOCKED)**

---

### Group H — Camp Loop, Save/Load, UI Polish, Co-op & Performance (`O4, O5, O11–O18`)

**`DS3-Q23` — Automatically Fixing the 7 Newly Discovered Logic Bugs (`O4` Tent Rest lock, `O5` Chimp blood-trail tracking, `O6` tilted Rope Bridge collider, `O11` full Save/Load state, `O12` Sample-gated Acts/Bonuses, `O13` Cave/Water air-drop guard, `O14` Act III cave shortcut):**
- *A (Recommended):* **Yes — fix all 7 bugs** as proposed in Section 2 so resting, blood-washing, saving/loading, air-drops, bonuses, and Act III endings all work cleanly without exploits or state corruption.
- *B:* Fix all except *(specify any rule you want changed)*:
- **Your Answer:** **A (LOCKED)**

**`DS3-Q24` — HUD Redesign (Clean Tactical Visual Bars vs. Current Text Lines — `O17`):**
- *A (Recommended — Sleek *Far Cry* Diegetic Bars):* Replace the bottom-left programmer text lines (`Weapon: bolt_rifle (5/25)...`) with **clean graphical HP, Stamina & Flashlight bars, Trauma status icons, a crisp Weapon + Ammo counter card, and a visual Selected Throwable `[G]` slot**, plus full Audio/FOV/Invert-Y/VSync sliders & a Controls reference card in `Esc` Settings.
- *B:* Keep the minimalist text-readout HUD style, just clean up internal IDs (`Bolt-Action Rifle` instead of `bolt_rifle`) and fix the Map panel overflow.
- **Your Answer:** **A (LOCKED)**

**`DS3-Q25` — Title / Main Menu & Co-op Scope for Dev-Session 3 (`O16`):**
- *A (Recommended — Single-Player Polish First + Clean Main Menu):* Build a polished **Title / Main Menu** (`Continue`, `New Expedition`, `Aethelgard Training Range`, `Settings`, `Quit`) and focus 100% of Dev-Session 3 on perfecting the **Single-Player** feel, AI, stealth, tutorial, and `120+ FPS` optimization first — saving full multiplayer player-replication UI for Dev-Session 4.
- *B:* Include a LAN Host/Join Co-op menu button on the Title Screen in Dev-Session 3 as well.
- **Your Answer:** **A (LOCKED)**

**`DS3-Q26` — Any Additional Notes, Pet Peeves, or Ideas From Your Playtest?**
- **Your Answer:** 

---

## 5. Parking Lot (Add Any Extra Playtest Notes Below)

-
