# CANOPY — Dev-Session 4: Pre-Playtest Game-Reviewer Audit & Organic Playthrough Notes

> **Status:** Post-Hotfix / Pre-DS4 Full Fix Pass — **Temp `.avi` videos & `_tmp_organic_playtester.gd` cleaned up; `game/project.godot` restored.**  
> **Code State:** Loop-breaker hotfixes (`RV-01`, `RV-02`, `RV-05`, `RV-08`, `RV-09` despawn guard, `RV-14`/`Q7a-I`, `RV-15`/`Q7b-II`, `ForwardCamp` group, `SaveManager` fixes, and `PlayerController` crouch/slide capsule-height fix) are already applied and passing `454 PASSED | 0 FAILED`. **No new fixes have been applied for `RV-27`–`RV-33` yet** per user instruction — all requirements and regression-safe contracts are locked in below first.  
> **Purpose:** Capture every verified traversal, AI-learning, combat, story-pacing, economy, visual, UI/UX, and audio flaw (`RV-01`–`RV-33`) plus the **Anti-Unpatch / Non-Regression Contracts** (Section 8) before Dev-Session 4 code edits begin.  
> **Design Questions Gate:** `DS4-Q1` through `DS4-Q7` are **LOCKED** (Section 6). New KIA-respawn lore rule is **LOCKED** under `RV-28`.

---

## Summary Index

| Category | IDs | Count | Severity Snapshot |
| :--- | :--- | :---: | :--- |
| 1. Critical Organic-Playthrough Traversal & Core-Loop Hazards | `RV-01`–`RV-06` | 6 | Hard loop-breakers & physics/state hazards on foot |
| 2. AI Learning, Stealth, Acoustics & Onboarding | `RV-07`–`RV-13` | 7 | Broken learning/muffle wiring & misleading training bays |
| 3. Campaign Story Pacing, Act III Climax, Level Design & Economy | `RV-14`–`RV-17` | 4 | Siege skip risk, premature twist reveal, ravine bypass, inflation |
| 4. Visuals, 3D Art Readability, Shaders & Atmosphere | `RV-18`–`RV-21` | 4 | Flat clearings, grey fogged moon, bare-box Act III landmarks |
| 5. UI/UX, Controls, Modal Layering & Audio Polish | `RV-22`–`RV-26` | 5 | Overlapping HUD corners, map `[ESC]` bug, no reload bar, loop click |
| 6. New Bugs Uncovered During Dec 21 Test Recording | `RV-27`–`RV-33` | 7 | Crash, KIA spawn-kill loop, flying apes, decal/blackboard/tutorial issues |
| **Total Verified Findings** | **`RV-01`–`RV-33`** | **33** | **All backed by exact GDScript paths, line numbers & live run logs** |

### Applied Loop-Breaker Hotfixes (Verified `454 PASSED | 0 FAILED`, Do Not Unpatch!)
| ID | File(s) Modified | What Was Applied | Status |
| :--- | :--- | :--- | :--- |
| `RV-01` | [pelagus_island_builder.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/world/pelagus_island_builder.gd), [primate_agent.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/ai/primate_agent.gd) | Replaced detached ramps with connected 4-face wrap-around steel staircase, 5 flush landings, guardrails (kept 28 decorative ladder rungs/rails for `>=45` children test); dead corpse settles onto `Layer 1` decks via raycast; dead `CollisionShape3D` lowered to `y=0.42`. | **Hotfixed (not yet visually walked to summit after Reel 2 stop)** |
| `RV-02` | [cryo_cooler.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/camp/cryo_cooler.gd) | Added `1.6s` `_deposit_lock_sec` after sample deposit + confirmation toast + `camp_relocate` cue; full vial pack now calls `set_installed(false)`. *(Hold-`[E]` UX polish still optional for DS4.)* | **Hotfixed** |
| `RV-05` | [primate_agent.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/ai/primate_agent.gd) | Added `_alpha_fled_once` guard (`hp <= 0.65 * max_hp`), skipped flee on Radio Tower (`bornean_orangutan` within `12m`), clamped `+52m` flee target to `r <= 415m` dry land (`water_depth < 0.45`), spawned 4 crimson trail discs. | **Hotfixed** |
| `RV-08` | [audio_director.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/autoload/audio_director.gd), [island_blackboard.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/autoload/island_blackboard.gd) | Whitelisted `PLAYER_NOISE_HAZARD_CUES` excluding `PrimateBus` & swimming splashes; scaled `base_heat` by distance (`<=185m` from `"forward_camp"`). | **Hotfixed** |
| `RV-09` | [pelagus_island_builder.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/world/pelagus_island_builder.gd), [dynamic_wildlife_director.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/world/dynamic_wildlife_director.gd), [primate_agent.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/ai/primate_agent.gd) | Added `FLEE_AND_REPORT_WITNESS` to hibernation & despawn exception lists; added `8.5s` `_flee_report_elapsed` safety commit. *(Distant audio cue polish still open.)* | **Hotfixed** |
| `RV-14` / `Q7a-I` | [game_state.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/autoload/game_state.gd) | Changed `count == 9` → `count >= 9`; deferred Tier-4 unlock (`_unlock_act3_clean_sweep()`) until `sample_9_siege_completed == true`. | **Hotfixed & Unit-Tested** |
| `RV-15` / `Q7b-II` | [game_state.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/autoload/game_state.gd), [pelagus_island_builder.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/world/pelagus_island_builder.gd) | Added `reveal_eradication_hud()`; holds `eradication_hud_revealed = false` until player enters Heartland Sanctuary Cave (`<=24m` of `(0,50,-475)`) post Tier-4 OR calls `discover_extractor_truth()`. | **Hotfixed & Unit-Tested** |
| `ForwardCamp` / `SaveManager` | [forward_camp.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/camp/forward_camp.gd), [save_manager.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/world/save_manager.gd) | Added `add_to_group("forward_camp")`; fixed `fuel_sec` (was `fuel`), persisted `player_head_pitch`, `tent_reinforced_level`, `floodlights_intact`, `bedroll`/`cryo_cooler` `is_installed`, integer `biome_living_pool` keys, and added `apply_runtime_world_to_scene()`. | **Hotfixed** |
| `RV-32a` (Bay 1 Capsule) | [player_controller.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/player/player_controller.gd) | Duplicated `CapsuleShape3D` in `_ready()`, dynamically resized height (`0.88m` slide / `1.12m` crouch / `1.75m` stand) with `position.y = h * 0.5` and `_is_ceiling_blocking_stand()` ray check. Player cleared Bay 1 beam physically (`z=5.3`). | **Hotfixed** |
| Intro Radio Guard | [pelagus_island_builder.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/world/pelagus_island_builder.gd) | Day-1 Beachhead radio line only plays when `0` samples, clearing `1`, and `read_field_logs.is_empty()`. | **Hotfixed** |

*All remaining flaws (`RV-03`, `RV-04`, `RV-06`, `RV-07`, `RV-10`–`RV-13`, `RV-16`–`RV-33`) remain unfixed pending DS4 execution.*

---

## Section 1: Critical Organic-Playthrough Traversal & Core-Loop Hazards (`RV-01`–`RV-06`)

### `RV-01` — `MarshRuinedRadioTower` Detached Floating Stair Ramps, Missing Landings & Corpse Floor-Phasing
- **Where:** [pelagus_island_builder.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/world/pelagus_island_builder.gd#L830-L850), [primate_agent.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/ai/primate_agent.gd#L261-L268) (visible in [ds3_05_modern_hud_dossier_and_radio_tower_ladder.png](file:///C:/Users/singh/.gemini/antigravity/brain/88f7ab12-7110-4671-abe5-3779dce9aeb1/playtest_screenshots/ds3_05_modern_hud_dossier_and_radio_tower_ladder.png)).
- **Proof & Impact:**
  - The 4 switchback ramps are placed at `[0.0, 1.8, 3.6]` (`+26°`), `[-1.4, 5.3, 3.2]` (`-26°`), `[0.0, 8.8, 3.4]` (`+26°`), and `[-1.4, 12.2, 3.0]` (`-24°`) with **zero intermediate landing platforms** at `z = +0.6` and `z = +6.0`, creating `0.78m–0.94m` vertical gaps between `x = 0.0` and `x = -1.4`.
  - Flight 4 tilts `-24°` *away* from the `+14.0m` steel deck, ending at `(z = +5.47, y = 13.30m)` — leaving **`2.67m` of empty air** short of the deck edge (`z = +2.8`).
  - The 28 vertical ladder rungs (`lines 832–834`) are visual-only `BoxMesh` strips with no climb trigger or movement state.
  - Conversely, when Sample #03 (`bornean_orangutan` Alpha) dies on the `+14.3m` deck, `PrimateAgent._physics_process()` (`lines 263–266`) bypasses `move_and_slide()` and lerps `global_position.y` straight down to `PelagusIslandBuilder.sample_height(x, z)`, **phasing the corpse right through the solid steel `+14.0m` platform** to the marsh floor.
- **Proposed DS4 Fix:** Connect all 4 switchback flights with flush corner landing pads meeting the `+14.0m` deck edge (and/or add a real climbable ladder volume), and raycast downward against `Layer 1` static floors for dead corpse settling instead of raw heightmap `sample_height()`.

### `RV-02` — `CryoCooler.interact()` Double-`[E]` Accidental Sample Ejection & Phantom Cooler Desync
- **Where:** [cryo_cooler.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/camp/cryo_cooler.gd#L107-L133).
- **Proof & Impact:**
  - Pressing `[E]` while carrying vials silently deposits them into `GameState.stored_samples` with **no audio cue and no radio confirmation toast**.
  - Pressing `[E]` a second time (or pressing `[E]` with empty hands just to inspect stored vials) falls through to `lines 122–132`, immediately **pulling all stored samples back out** into `player.loadout.pickup_cryo_case(moved_vials)` (which locks out the Primary Rifle and exposes vials to the 60s crack-spoilage timer) OR packing the empty Cryo-Cooler onto the player's harness.
  - Worse, `lines 123–128` set `player.loadout.carrying_cooler_unit = true` **without calling `set_installed(false)`**, leaving a visible phantom Cryo-Cooler standing at camp while it is simultaneously strapped to the player.
- **Proposed DS4 Fix:** Play a chill-lock SFX + confirmation toast on `[E]` deposit; require **Hold `[E]` (0.6s)** to pack the Cryo-Cooler / pull stored vials for relocation; always call `set_installed(false)` whenever `carrying_cooler_unit` becomes `true`.

### `RV-03` — Generator `7-Minute` Fuel vs. `24-Minute` Day Cycle & Silent Off-Screen Sample Spoilage
- **Where:** [generator.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/camp/generator.gd#L8-L13), [cryo_cooler.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/camp/cryo_cooler.gd#L9-L10), [cryo_cooler.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/camp/cryo_cooler.gd#L62), [hud_controller.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/ui/hud_controller.gd#L80-L94).
- **Proof & Impact:**
  - `CampGenerator` spawns `ON` with only `420s` (`7 min`) of fuel (`MAX_FUEL_SEC = 600s` = `10 min`), while a single Day/Night cycle is `1,440s` (`24 min`) and an organic cross-island hunt easily runs `40–75 minutes`.
  - `HUDController` **never connects `EventBus.cryo_vial_state_changed`** (or `generator_state_changed`). When fuel runs dry while the player is 300m away, the 9-minute (`540s`) spoilage countdown ticks down completely silently and shatters stored samples without a single HUD alert or radio warning.
- **Proposed DS4 Fix:** Raise generator capacity (`MAX_FUEL_SEC = 1800s`, initial `1200s`) to match the 24m cycle, display live Generator/Cryo status in the HUD, and emit urgent radio alerts at `<15%` fuel and `<180s` spoilage remaining.

### `RV-04` — Blanket `is_in_dense_brush_cover()` Fallback Marks 95% of Bare Open Ground as Stealth Fern Cover
- **Where:** [jungle_foliage_streamer.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/world/jungle_foliage_streamer.gd#L437-L447).
- **Proof & Impact:**
  - Line 445 (`if biome in [1, 2, 3, 4] and not _is_excluded_pad_or_trail(...) and y > 0.35 and ...: return true`) marks **almost the entire island** as dense fern stealth cover.
  - Crouching on completely bare beach sand, open dirt, rocky crags, or mud outside the 5 camp clearings and one 4.4m sine trail triggers `[IN COVER]`, the green leaf vignette, `-55%` fern concealment, and `85%` corpse-hiding messages even with zero bushes within 10m.
- **Proposed DS4 Fix:** Remove the biome-wide `return true` fallback; evaluate actual distance against intact `cuttable_brush` entries and deterministic chunk shrub/fern clump positions.

### `RV-05` — Wounded Lesser Ape & Orangutan Alphas Flee `+65m` Per Hit With Zero Island Boundary Clamp
- **Where:** [primate_agent.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/ai/primate_agent.gd#L1716-L1723).
- **Proof & Impact:**
  - Every non-lethal hit on a `Lesser Ape` or non-Sumatran `Orangutan` Alpha pushes `nest_position` `+65.0m` away from the shooter and enters `FLEE_AND_REPORT_WITNESS`.
  - Because `Bornean` (`261 HP`) and `Tapanuli` (`253.75 HP`) Alphas survive 4–5 Bolt-Rifle hits (even surviving a `252 dmg` Bolt-Rifle headshot!), 3–4 hits chain `nest_position` **`195m–260m` straight off Pelagus Island** into the `>515m` deep-water desertion kill-zone.
  - In addition, **zero physical blood or broken-twig trail props are spawned** despite the radio subtitle claiming the Alpha left a trail.
- **Proposed DS4 Fix:** Trigger Alpha tactical retreat at most once per encounter (e.g., `<50% HP`), clamp flee destinations to dry land (`r <= 435m`, `water_depth < 0.5m`), keep the Bornean Alpha anchored near its tower/marsh zone, and spawn visible blood/broken-twig breadcrumbs along the retreat path.

### `RV-06` — Upright Dead Primate Collision Capsule Misaligned With Rotated Horizontal Corpse Mesh
- **Where:** [primate_agent.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/ai/primate_agent.gd#L198-L206), [primate_agent.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/ai/primate_agent.gd#L1749-L1753), [player.tscn](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scenes/actors/player.tscn#L33-L35).
- **Proof & Impact:**
  - On death, `visual_anchor.rotation_degrees.x = 90.0` lays the visible ape mesh flat on the ground, while the root `CollisionShape3D` (`Layer 2`) stays **vertical and offset**.
  - On small species (`white_cheeked_gibbon`, `siamang`) or sloped terrain, aiming the `3.8m` `InteractRay` directly at the visible dead chest/head can miss the invisible upright capsule, making `[X]` extraction and `[E]` corpse-dragging frustratingly finicky.
- **Proposed DS4 Fix:** Rotate/flatten the `Layer 2` interaction shape (or swap in a horizontal `BoxShape3D` bounds matching the prone body) inside `_transition_to_dead_corpse()`.

---

## Section 2: AI Learning, Stealth, Acoustics & Onboarding Findings (`RV-07`–`RV-13`)

### `RV-07` — Tropical Rainstorm Gunshot Muffle Broken by Group & Method Mismatch
- **Where:** [weather_controller.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/world/weather_controller.gd#L36), [weather_controller.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/world/weather_controller.gd#L157) vs. [island_blackboard.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/autoload/island_blackboard.gd#L189-L191).
- **Proof & Impact:** `WeatherController` joins group `"weather_controller"` and exposes `is_raining()`, whereas `IslandBlackboard.emit_acoustic_stimulus()` queries group `"weather"` and calls `is_rain_or_storm()`. Rainstorms therefore apply **`0%` gunshot attenuation** (`1.0` instead of `0.65`).
- **Proposed DS4 Fix:** Align both group name and method signature (and verify with a unit test).

### `RV-08` — Wild Ape Calls & Player Swimming Spike Camp `base_heat` to `100` in Seconds
- **Where:** [audio_director.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/autoload/audio_director.gd#L192-L193), [island_blackboard.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/autoload/island_blackboard.gd#L288-L289), [player_controller.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/player/player_controller.gd#L397-L400).
- **Proof & Impact:** `AudioDirector.play_cue()` forwards **every** sound with `loudness > 0.25` into `IslandBlackboard.register_world_hazard(..., "noise", loudness)`, which adds `loudness * 8.0` directly to `base_heat`. That includes:
  - Wild primates' own `65s` ambient calls (`siamang_boom` at `0.95` → `+7.6` Camp Heat).
  - Player swimming strokes (`water_swim` at `0.38` every `0.46s` → **`+6.6` Camp Heat/sec**, saturating `base_heat` at `100.0` after just **15 seconds of swimming 300m away from camp**).
- **Proposed DS4 Fix:** Only feed `base_heat` from player-originated loud disturbances within earshot of Forward Camp (`<= 160m`), plus Camp Generator exhaust and Supply Pod drops; exclude wild primate calls, thunder, and distant swimming splashes.

### `RV-09` — Witness Couriers Despawn/Hibernate Before Reaching `nest_position` to Commit `PolicyMatrix` Learning
- **Where:** [primate_agent.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/ai/primate_agent.gd#L1576-L1591), [dynamic_wildlife_director.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/world/dynamic_wildlife_director.gd#L205-L219), [pelagus_island_builder.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/world/pelagus_island_builder.gd#L334-L342).
- **Proof & Impact:** `FLEE_AND_REPORT_WITNESS` is **missing** from the despawn and AI-hibernation exception lists in both `DynamicWildlifeDirector` and `PelagusIslandBuilder`. If the player advances while a wounded witness flees `>160m` toward `nest_position`, the witness is recycled (`queue_free()`) or frozen before committing `report_combat_outcome()`, silently dropping `PolicyMatrix` learning updates. Players also get zero diegetic cue (e.g., distant troop rallying pant-hoot) when a witness successfully reports back.
- **Proposed DS4 Fix:** Add `ape.state == AIState.FLEE_AND_REPORT_WITNESS` to both keep-active lists (with a safety timeout commit/release) and play a subtle distant troop call when a witness reports.

### `RV-10` — Ambient Canopy Species Hover & Walk in Mid-Air Between Trees
- **Where:** [dynamic_wildlife_director.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/world/dynamic_wildlife_director.gd#L367-L370), [primate_agent.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/ai/primate_agent.gd#L342), [primate_agent.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/ai/primate_agent.gd#L413).
- **Proof & Impact:** Ambient `siamang`, `white_cheeked_gibbon`, and `sumatran_orangutan` spawn at arbitrary `clump_center` coordinates at `ground_y + 8.5..14.5m` with `is_on_canopy = true` (gravity disabled) without snapping to `CanopyGraph` tree nodes or `JungleCrownsMM` transforms. As a result, they visibly float and walk across empty sky between groves.
- **Proposed DS4 Fix:** Anchor spawned canopy apes onto the nearest valid `CanopyGraph` node (or hero/MultiMesh tree crown) within the spawn ring, and constrain non-leaping patrols to canopy nodes.

### `RV-11` — Training Bay 4 Stealth Takedown Dummy Rejects Actual `[F]` / Machete Takedowns
- **Where:** [training_facility_builder.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/world/training_facility_builder.gd#L109-L120), [training_facility_builder.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/world/training_facility_builder.gd#L418-L432), [player_controller.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/player/player_controller.gd#L624-L626).
- **Proof & Impact:** `_find_rear_takedown_target()` only inspects `PrimateAgent` nodes in group `"primates"`. Pressing `[F]` or LMB Machete behind `sentry_dummy` (`_TrainingDummyTarget`) fails completely. Bay 4 instead finishes via an invisible `[E]` trigger box (`b4_pad`) that never even checks `sentry_dummy.turned_by_rock`.
- **Proposed DS4 Fix:** Support duck-typed takedown targets (or a shared interface check `has_method("trigger_silent_takedown")`) in `try_silent_rear_takedown()`, gate Bay 4 completion on tossing a pebble `[V]` first, and remove the shortcut `[E]` pad.

### `RV-12` — Training Bay 5 Teaches `[E]` Instead of `[X]` for Extraction & Never Enforces `[Q]` Case Set-Down
- **Where:** [training_facility_builder.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/world/training_facility_builder.gd#L31), [training_facility_builder.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/world/training_facility_builder.gd#L179-L184), [training_facility_builder.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/world/training_facility_builder.gd#L281-L283), [training_facility_builder.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/world/training_facility_builder.gd#L451-L464).
- **Proof & Impact:** Real island Alphas require `[X]` (`use_extractor`), whereas Bay 5's `sample_pod` completes on `[E]` — training conflicting muscle memory. Meanwhile, `_bay5_set_down` is tracked in `_physics_process` but omitted from `_check_bay5_progress()`.
- **Proposed DS4 Fix:** Make Bay 5's synthetic pod expose `extract_alpha_sample()` for `[X]`, and require `_bay5_extracted and _bay5_set_down and _bay5_stored`.

### `RV-13` — Training Facility HUD Leaks Species Spoilers & Exposes Broken Island `[TAB]`/`[M]` Modals
- **Where:** [training_facility_builder.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/world/training_facility_builder.gd#L541-L545), [hud_controller.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/ui/hud_controller.gd#L878-L881), [hud_controller.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/ui/hud_controller.gd#L1038-L1045) (visible in [ds3_02_training_facility_courtyard.png](file:///C:/Users/singh/.gemini/antigravity/brain/88f7ab12-7110-4671-abe5-3779dce9aeb1/playtest_screenshots/ds3_02_training_facility_courtyard.png)).
- **Proof & Impact:** Inside the supposedly spoiler-free mainland Training Bunker, the top-left HUD displays `"STRAIN-09 STAGE 1 | Coast (S1)"` and the top-right HUD explicitly leaks `"COAST TARGETS: #01 Siamang & #02 Gibbon"`. Pressing `[TAB]` opens the Island Radio Shop (where purchases silently do nothing because `camp_ref == null`), and `[M]` opens the Pelagus Island Paper Map.
- **Proposed DS4 Fix:** Pass a `is_training_mode` flag to `HUDController` to swap in `"QUALIFICATION FACILITY"` telemetry, hide island species targets, and show a clean training-mode message for `[TAB]`/`[M]`.

---

## Section 3: Campaign Story Pacing, Act III Climax, Level Design & Economy (`RV-14`–`RV-17`)

### `RV-14` — Depositing Multi-Vial Cryo-Case Across `8 → 10` Completely Skips Sample 9 Coalition Siege
- **Where:** [game_state.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/autoload/game_state.gd#L422-L430), [cryo_cooler.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/camp/cryo_cooler.gd#L111-L112).
- **Proof & Impact:** `store_sample()` computes `count := get_total_secured_sample_count()` (`stored_samples` + `carried_samples`) and triggers the siege **only on exact equality `if count == 9`**. Carrying Samples `#09` and `#10` together into camp makes `count == 10` on both deposit loop iterations, **completely skipping the flagship Sample 9 Night Siege**.
- **Proposed DS4 Fix:** Check `if count >= 9 and not sample_9_siege_completed and not sample_9_siege_active` (and defer `tier4_arsenal_unlocked` / Sample #10 climax until `sample_9_siege_completed` is `true`), pending user confirmation in `DS4-Q7a`.

### `RV-15` — Premature `"ERADICATION %"` HUD Twist Reveal Before Entering Sanctuary Caves
- **Where:** [game_state.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/autoload/game_state.gd#L433-L438), [voice_handler_director.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/world/voice_handler_director.gd#L72-L73).
- **Proof & Impact:** Depositing Sample #10 at Forward Camp immediately flips `eradication_hud_revealed = true`, changing the HUD to `"ERADICATION: XX.X%"` and silencing Voice's Strain-09 gaslighting *before* the player hikes into the Heartland Sanctuary Caves to see the wounded bandaged apes or inspect the neurotoxin Sample Extractor (`dead_alpha_inspection`).
- **Proposed DS4 Fix:** Gate `eradication_hud_revealed` on `dead_alpha_inspection` (or Sanctuary Cave entry), pending user confirmation in `DS4-Q7b`.

### `RV-16` — Sector 4 Highland Ravine Terminates at `x = +58`, Letting Players Walk Around the Rope Bridge
- **Where:** [pelagus_island_builder.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/world/pelagus_island_builder.gd#L100-L105), [pelagus_island_builder.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/world/pelagus_island_builder.gd#L879-L889).
- **Proof & Impact:** Hiking north from Sector 3 (`x = +145, z = -5`) into Sector 4/5 along `x > +58` completely bypasses the ravine (`x in [-180, +58]`) on smooth rolling terrain without ever seeing `HighlandRopeBridge` (`x = -30`). Even if a player falls off the bridge, the ravine's `16.5m` depth over `34m` half-width (`~25°` slope) lets them simply walk back up the grassy bank unscathed.
- **Proposed DS4 Fix:** Extend/steepen the Highland crag wall & ravine ridge so the Rope Bridge is a memorable landmark bottleneck (with an optional steep goat-trail flank), and add cliff rock strata meshes along the gorge walls.

### `RV-17` — Mid/Late-Game Credit Inflation (`~$6,500+` Earned vs. `$640` Top Rifle) & Single-Item Pod Heat Spam
- **Where:** [forward_camp.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/camp/forward_camp.gd#L9), [forward_camp.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/camp/forward_camp.gd#L176), [hud_controller.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/ui/hud_controller.gd#L410-L458).
- **Proof & Impact:** Between `$75` regular bounties, `$350` Alpha bounties, `$150` deposits, `$250` Clean Survival bonuses, `$40` Field Logs, and `$60` Dossier compilations, players surpass `$2,000+` by Sector 3 with nothing left to buy beyond the `$640` Marksman Rifle. Conversely, ordering 3 basic consumables (`ammo_crate`, `gauze`, `fuel_jerrycan`) spawns **3 separate `85m` parachute pods** and spikes **`+54.0` Base Heat** instantly.
- **Proposed DS4 Fix:** Add a small cart/bundle drop mode (1 pod, 1 heat spike, short order cooldown) and rebalance late-game sinks (ammo scarcity, reinforced tent tiers, suppressor/optics/night-vision upgrades).

---

## Section 4: Visuals, 3D Art Readability, Shaders & Atmosphere Nitpicks (`RV-18`–`RV-21`)

### `RV-18` — Flat Pool-Table Camp Clearings, `0.35s` Foliage Pop-In, Sphere-Melon Ferns & Lollipop Trees
- **Where:** [pelagus_island_builder.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/world/pelagus_island_builder.gd#L464-L467), [pelagus_island_builder.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/world/pelagus_island_builder.gd#L655-L660), [jungle_foliage_streamer.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/world/jungle_foliage_streamer.gd#L44-L51), [jungle_foliage_streamer.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/world/jungle_foliage_streamer.gd#L61-L75), [jungle_foliage_streamer.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/world/jungle_foliage_streamer.gd#L206) (visible in `ds3_01`, `ds3_03`, `ds3_04`).
- **Proof & Impact:**
  - `PelagusTerrain` uses pure vertex colors on a `10m` grid with zero procedural micro-noise/detail shader, leaving `15.5m` camp clearings looking like flat green pool tables.
  - `JungleFoliageStreamer` waits `0.35s` after `_ready()` before queuing undergrowth chunks, causing visible foliage pop-in on deployment.
  - `JungleFernsMM` uses `5×3` flattened spheres that read like smooth green boulders next to apes (`ds3_03`), trees lack diverging limbs/branches, and bamboo culms lack node rings and root clumps.
- **Proposed DS4 Fix:** Add a lightweight triplanar micro-noise terrain shader, pre-warm initial undergrowth chunks inside `_ready()`, and swap sphere ferns/lollipop crowns for crossed leaf-frond cards and branched silhouettes (see [ART_AND_DESIGN_PRODUCTION_GUIDE.md](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/ART_AND_DESIGN_PRODUCTION_GUIDE.md)).

### `RV-19` — `IslandMoonMesh` Washed Out Into a Flat Grey Circle by Distance Fog
- **Where:** [pelagus_island_builder.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/world/pelagus_island_builder.gd#L401-L410) (visible in [ds3_04_golden_dusk_and_moon_cycle.png](file:///C:/Users/singh/.gemini/antigravity/brain/88f7ab12-7110-4671-abe5-3779dce9aeb1/playtest_screenshots/ds3_04_golden_dusk_and_moon_cycle.png)).
- **Proof & Impact:** `_moon_mat` sets `SHADING_MODE_UNSHADED` and `emission_enabled = true`, but omits `disable_fog = true` (`BaseMaterial3D.FLAG_DISABLE_FOG`). At `800m` distance (`(-220, 620, -520)`), atmospheric fog washes the Full Silver Moon into a dull mid-grey disc.
- **Proposed DS4 Fix:** Set `_moon_mat.disable_fog = true` and add subtle crater/phase shading or a soft skybox moon halo.

### `RV-20` — Main Menu Backdrop Missing Physical Road-Flare Prop & Polluted by Persistent Test Profile
- **Where:** [main_menu.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/ui/main_menu.gd#L104-L109), [main_menu.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/ui/main_menu.gd#L190-L192) (visible in [ds3_01_main_menu_atmospheric.png](file:///C:/Users/singh/.gemini/antigravity/brain/88f7ab12-7110-4671-abe5-3779dce9aeb1/playtest_screenshots/ds3_01_main_menu_atmospheric.png)).
- **Proof & Impact:**
  - `flare_glow` (`OmniLight3D` at `(3.2, 0.8, -7.5)`) casts an orange pool onto an empty floor plane with no physical burning flare, crate, or distant tent silhouette.
  - Automated test runs write `training_completed = true` and `campaign_completed_once = true` into the real `user://canopy_profile.json`, causing `"DEPLOY TO PELAGUS"` on a fresh launch to **skip the Training Facility** and unlock Hardcore Stealth HUD prematurely.
- **Proposed DS4 Fix:** Place a glowing flare tube, embers, ground ferns, and camp tent silhouette in the menu backdrop; route automated tests to a separate `user://canopy_profile_test.json` path (and add a `"Reset Qualification"` option in Settings).

### `RV-21` — Act III Story Landmarks & `SanitationOperative` Use Plain Unrecognizable Boxes/Capsules
- **Where:** [pelagus_island_builder.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/world/pelagus_island_builder.gd#L930-L955), [sanitation_operative.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/world/sanitation_operative.gd#L27-L42).
- **Proof & Impact:** `dead_alpha_inspection` (red cube), `clean_sweep_nest` (orange box), `extraction_chopper` (`6×2.8×6m` blue box with no tail boom or rotors), `burning_atv` (orange box with no wheels or flame/smoke particles), `lz_ambush_crates` (yellow box), and `SanitationOperative` (plain yellow `CapsuleMesh` with no helmet, visor, or rifle) lack the recognizable multi-part procedural silhouettes given to the Tent, Generator, Supply Pod, and Primates.
- **Proposed DS4 Fix:** Upgrade all Act III landmarks and Sanitation mercenaries into multi-part silhouettes (or swap in final `.glb` assets from the production guide).

---

## Section 5: UI/UX, Controls, Modal Layering & Audio Polish Nitpicks (`RV-22`–`RV-26`)

### `RV-22` — Modal Panels (`[J]` Dossier, `[TAB]` Shop, `[M]` Map, `[ESC]` Pause) Overlap & Clip Corner HUD Text
- **Where:** [hud_controller.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/ui/hud_controller.gd#L873-L975), [hud_controller.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/ui/hud_controller.gd#L1108-L1120) (visible in [ds3_05_modern_hud_dossier_and_radio_tower_ladder.png](file:///C:/Users/singh/.gemini/antigravity/brain/88f7ab12-7110-4671-abe5-3779dce9aeb1/playtest_screenshots/ds3_05_modern_hud_dossier_and_radio_tower_ladder.png)).
- **Proof & Impact:** Proven directly in `ds3_05`: when `[J]` Dossier is open, `_objective_label` clips behind the top-right panel edge, `_hp_bar`/`_stamina_bar`/`_status_label` clip behind the bottom-left edge, `_throwable_label` clips behind the bottom-right edge, and `_radio_label`/`_prompt_label` bleed behind the panel.
- **Proposed DS4 Fix:** Add a single `is_any_modal_open()` helper that hides/dims non-critical combat HUD elements whenever `[J]`, `[TAB]`, `[M]`, or `[ESC]` is visible.

### `RV-23` — `[M]` Tactical Map Ignored by `[ESC]` & Base Camp Digital Terminal Map Fires Rifle on Click
- **Where:** [hud_controller.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/ui/hud_controller.gd#L782-L793), [hud_controller.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/ui/hud_controller.gd#L804-L811), [hud_controller.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/ui/hud_controller.gd#L1006-L1010).
- **Proof & Impact:**
  - Pressing `[ESC]` while `_map_panel.visible == true` opens Pause **on top of** the Map instead of closing the Map.
  - Opening the Digital Satellite Map via `[E]` on `BaseCampTrackingTerminal` never sets `player_ref.ui_blocks_input = true`, so clicking LMB accidentally **discharges the player's rifle inside their Tent** (spiking acoustic attention!).
- **Proposed DS4 Fix:** Handle `_map_panel.visible` at the top of the `[ESC]` stack and unify `ui_blocks_input` across all modals including the Digital Tracking Map.

### `RV-24` — Training Courtyard `Label3D` Billboard Signboards Stack at Distance & Overlap Checklist UI
- **Where:** [training_facility_builder.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/world/training_facility_builder.gd#L648-L655) (visible in [ds3_02_training_facility_courtyard.png](file:///C:/Users/singh/.gemini/antigravity/brain/88f7ab12-7110-4671-abe5-3779dce9aeb1/playtest_screenshots/ds3_02_training_facility_courtyard.png)).
- **Proof & Impact:** All 7 `Label3D` bay signboards render with infinite visibility range (zero distance fade), stacking into tiny aliased white clusters from the bunker exit and drawing directly behind the translucent `QUALIFICATION CHECKLIST` card.
- **Proposed DS4 Fix:** Enable `visibility_range_end = 18.0` with smooth fade and replace floating billboards with mounted station plaques angled toward the approach lane.

### `RV-25` — `EndingController` Has No `Return to Main Menu`, Loops `advance_slide()` at `0s` on Final Slide & Shows Raw `[STILL 1: ...]` Strings
- **Where:** [ending_controller.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/world/ending_controller.gd#L93-L99), [ending_controller.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/world/ending_controller.gd#L118-L119), [ending_controller.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/world/ending_controller.gd#L129-L155).
- **Proof & Impact:** On the final slide, `slide_timer_sec <= 0.0` calls `advance_slide()` every single frame (no-op); clicking/`SPACE` does nothing; there is **no `[M / ESC] Return to Main Menu` button** (only `[R]` direct island restart); missing `.png` slides render bare debug strings like `[STILL 1: ...]` on a plain black background instead of styled storyboard frames.
- **Proposed DS4 Fix:** Clamp `slide_timer_sec` after the last slide, add clean `Return to Main Menu` / `Restart Campaign` buttons on the final slide, and draw framed placeholder storyboard cards until final art PNGs drop in.

### `RV-26` — Missing Reload Progress UI, Missing Camp Fuel/Cryo HUD Telemetry & `2.4s` Ambience Loop Seam Click
- **Where:** [player_controller.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/player/player_controller.gd#L1048-L1062), [audio_director.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/autoload/audio_director.gd#L105-L108), [audio_director.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/autoload/audio_director.gd#L520-L528).
- **Proof & Impact:**
  - `2.8s–4.8s` reloads (especially while hand-mauled or inside bamboo drag) show zero `[RELOADING...]` label or reticle progress arc.
  - Camp Generator Fuel % and Cryo-Cooler spoilage status are invisible on the main HUD.
  - The synthesized `2.40s` `JungleAmbienceLoop` uses `LOOP_FORWARD` with zero boundary crossfade envelope, producing an audible subtle click every `2.4s`.
- **Proposed DS4 Fix:** Add a slim radial/bar reload indicator beneath the crosshair, a compact Camp Status badge (Gen Fuel % / Cooler state), and apply a smooth sinusoidal boundary crossfade to procedural looping `.wav` ambience buffers.

---

## Section 6: Locked Design Decisions (`DS4-Q1`–`DS4-Q7`)

> User verbatim answers: `1. B | 2. A | 3. A | 4. A | 5. A | 6. A | 7. a) I; b) II` (all **LOCKED**).

- **`DS4-Q1 = B`:** Hotfix **only hard traversal/loop-breakers** first (`RV-01`, `RV-02`, `RV-05`, `RV-08`, `RV-09` despawn guard, `RV-14`, `RV-15`, `SaveManager`, Bay 1 crouch/slide capsule height). Leave visual/UI/balance polish raw for DS4 review.
- **`DS4-Q2 = A`:** Target **Ending 1 (*The Mercenary's Payout*)** for the full campaign playthrough.
- **`DS4-Q3 = A`:** Fresh profile → **Full 9-Bay Guided Tutorial** (`NO — Keep Full Guided Training` after Bay 6 → Bays 7–9 → Helipad).
- **`DS4-Q4 = A`:** Exploratory playtester persona (zero teleports, no state cheats; cover witness escape/`PolicyMatrix`, Silverback `3m` bluff stand-down, bamboo cutting, pebble + takedown, corpse hide/burn, Camp & `+5%` Field Supply Drops, `C1→C5` camp relocations, camp raid defense, 1 planned KIA `[RECOVERY PACK]` run, `180s` Sample 9 Siege, Ending 1).
- **`DS4-Q5 = A`:** Seamless multi-reel `.avi` chapters (`1280×720 @ 24 FPS`, each safely `< 1.85 GB`; measured actual encoding rate on RTX 5050 = **`~176 MB/min`** → cap reels at `<= 540s` / `~1.58 GB` max!).
- **`DS4-Q6 = A`:** 100% clean player HUD (`[F3]` / `[F9]` strictly OFF); log internal `PolicyMatrix` & telemetry externally.
- **`DS4-Q7a = I`:** Sample #09 **always forces the Coalition Siege** before Sample #10 / Act III unlocks, even on `8→10` batch deposits. *(Implemented & unit-tested.)*
- **`DS4-Q7b = II`:** Hold `eradication_hud_revealed = true` until player **enters Heartland Sanctuary Cave (`<=24m` of `(0,50,-475)` post Tier-4) OR inspects `dead_alpha_inspection`**. *(Implemented & unit-tested.)*

---

## Section 7: Dec 21 Cancelled Recording Findings & New Bugs (`RV-27`–`RV-33`)

> Both `.avi` files (`Reel01`: `188.85 MB`, `01:36`; cancelled `Reel02`: `644.17 MB`, cut at `05:30`), `handoff_1_to_2.json`, `playtest_telemetry_log.json`, `game/tests/_tmp_organic_playtester.gd`, and the `OrganicPlaytester` autoload entry in `game/project.godot` have been **completely removed/restored**.

### What Happened in the Cancelled Run
- **Reel 1 (`00:00 → 01:36`, complete before cleanup):**
  - Main Menu → Settings → Deploy → Training Facility Bays 2–9 all genuinely passed (`shots=3, head_or_limb=true` in Bay 3; `pebble + takedown` in Bay 4; `extract + [Q] + deposit` in Bay 5; `gauze + flare + dossier` in Bay 6; Bays 7–9 + green Helipad unlock) → Pelagus Island Briefing → Field Dossier #01 (`+$40`, `\$290`).
  - Bay 1 cleared the overhead beam physically (`z=5.3`) after the capsule-height hotfix, though `bay1_slid` remained `false` (see `RV-32`).
- **Reel 2 (`00:00 → 05:30`, stopped by user):**
  - `00:24` — Survey Shack Memo #02 (`+$40`, `\$330`).
  - `00:30` — Distraction pebble `[V]`, binocular-scanned White-Cheeked Gibbon Alpha.
  - `00:36` — Killed White-Cheeked Gibbon Alpha (`+$350`, `\$680`), extracted Sample #02, threw Road Flare, wounded ambient witness (`POLICY_SHIFT: white_cheeked_gibbon | ENCOUNTER_OPEN_FIELD -> CANOPY_BYPASS = 0.720`).
  - `00:48` — Player died at `(19.6, 0.7, 311.5)`, dropping Sample #02 (`1/10 → 0/10`).
  - `00:50` — Siamang Alpha died (`+$350`, `\$1030`) during the `2.5s` blackout window (see `RV-31`).
  - `00:57` — **Runtime Script Crash** (`primate_agent.gd:1492`, see `RV-27`).
  - `00:59 → 05:30` — **Infinite Tent Spawn-Kill Loop (35+ deaths every 2–7s)** at `[C1]` Tent `(0, 3.5, 395)`, driving `white_cheeked_gibbon` `ENCOUNTER_TENT_DOORWAY` weights (`CANOPY_BYPASS` & `CANOPY_DECOY_PAIR`) to `1.000` (see `RV-28`).
  - **User Visual Observation:** Monkeys visibly **flying around through open sky** (see `RV-29`).
- **Process Lesson Learned (Playtesting Methodology):** The cancelled `_tmp_organic_playtester.gd` script did **not** play by visually observing rendered frames — it followed blind coordinates/timers (with a `7.5s` damage fallback when foliage blocked shots) and stayed stuck on step 6 while repeatedly dying at the Tent. Future verification must combine **real bug fixes + clean screenshot inspections** (or actual human playtesting) rather than claiming a blind script is a visual reviewer.

### New Bugs Discovered (`RV-27`–`RV-33`)

#### `RV-27` — **[CRITICAL CRASH]** `WorldItem` Missing `stealable` Property in `_drop_carried_stolen_item()`
- **Where:** [primate_agent.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/ai/primate_agent.gd#L1483-L1494) vs. [world_item.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/items/world_item.gd#L13-L32).
- **Exact Error Logged at `R2 00:57`:**
  `SCRIPT ERROR: Invalid assignment of property or key 'stealable' with value of type 'bool' on a base object of type 'RigidBody3D (WorldItem)'.`
- **Root Cause:** `WorldItem._ready()` marks items stealable via `add_to_group("stealable_items")` (line 32) and exposes `is_stolen_by_ape` — it has **no** `stealable` property! Every time a thieving primate drops stolen gear after backfiring or arm disarm (`O8`), `_drop_carried_stolen_item()` throws a runtime error and **aborts before positioning the dropped item** (leaving it stuck at origin `(0,0,0)`).
- **Fix Needed:** Remove `drop.stealable = true` and instead set `drop.is_stolen_by_ape = false` (it is already added to `"stealable_items"` in `WorldItem._ready()`). Verify `drop.global_position` is clamped above `sample_height(x, z) + 0.35` so dropped stolen gear never falls beneath terrain!

#### `RV-28` — **[CRITICAL LOOP-BREAKER & LORE RULE]** KIA Respawn Allows Instant Tent Spawn-Kill Loop & Carries Over Old-Merc Aggro
- **Where:** [player_controller.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/player/player_controller.gd#L1339-L1398), [game_state.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/autoload/game_state.gd#L527-L543), [island_blackboard.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/autoload/island_blackboard.gd#L66-L83), [primate_agent.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/ai/primate_agent.gd#L369-L373), [primate_agent.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/ai/primate_agent.gd#L1990-L2015).
- **Locked User Lore Rule (Verbatim Design Direction):**
  > *"When killed in action the apes stay wary of the respawned player as story-wise a new mercenary is coming in and the apes do not know about his/her intentions so they stay paranoid."*
- **Root Cause (3 compounding flaws):**
  1. `_on_player_died()` teleports the player to `camp_spawn_pos` with **zero invulnerability grace period**, **zero reset of live hunters' aggro**, and **zero pushback of enemies camping inside/around the Tent**.
  2. `provoked_cells` / `provoked_species` / `COMBAT_TACTICAL` / `mate_grief_active` remain locked onto the new mercenary as if they were the exact same killer — and `primate_agent.gd:2015` keeps reporting `RAID_SUCCESS` / `ENCOUNTER_TENT_DOORWAY` outcomes on every spawn-kill, saturating `PolicyMatrix` to `1.000`.
  3. **Latent Blackboard Bug ([island_blackboard.gd:82](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/autoload/island_blackboard.gd#L82)):** `if not any_cell and not provoked_cells.is_empty(): provoked_species[sp_key] = false` — once the **last** provoked cell decays out (`provoked_cells` becomes empty), `provoked_species[sp_key]` **never resets to `false`!**
- **Fix Needed (Preserving Story & All Learned AI Memory!):**
  1. **New-Mercenary Reset on Respawn (`outcome == "respawned_at_tent"`):**
     - Clear personal vendetta flags (`provoked_cells`, `provoked_cell_timers`, `provoked_species`) when NOT inside `sample_9_siege_active`, **AND** simultaneously **elevate/retain `cell_paranoia`** (set camp cell and death cell paranoia to at least `0.55`, decaying gently with existing `-0.0012/s` rate) so troops stay **wary, suspicious, and defensive** — patrolling cautiously, shortening territorial warning patience, searching brush — instead of blindly rushing to murder a brand-new stranger on sight.
     - **Keep `PolicyMatrix`, `species_awareness_tier`, `observation_queue`, and `habituation` 100% intact!** The apes still remember *how humans fight* (preserving `Q1.5` & all unit tests!).
     - Transition every living non-Siege, non-passive primate in `COMBAT_TACTICAL`, `DRAGGING_PLAYER`, `APPROACHING_STEAL_ITEM`, `STEAL_AND_BACKFIRE`, or `SILENT_RAID_CAMP` back to **`PATROL_NATURAL`** (clearing `_dragged_player`, `bluff_charge_testing`, and `mate_grief_active` chase lock on the *new* merc — **note:** do NOT break `test_dev_session2_complete.gd:130`, which kills a Siamang without killing the player!).
     - Relocate any living non-Siege ape sitting within `< 55m` of `camp_spawn_pos` out to a valid dry-land ring `58–85m` from camp (`CAMP_EXCLUSION_PRIMARY_M = 50m`) facing away or patrolling cautiously — keeping `is_alpha` permanent (never `queue_free()` Alphas!).
     - Add a **diegetic spawn-grace window** on `PlayerController` (e.g., `respawn_grace_sec = 8.0`, cleared early if player fires a weapon or moves `> 18m` from `camp_spawn_pos`): while active, apes may observe/bark/warn cautiously from outside camp but cannot deal melee damage or commit `ENCOUNTER_TENT_DOORWAY` outcomes.
     - Stop `IslandBlackboard.report_combat_outcome` & `PrimateAgent` melee hits when `player.trauma.is_dead` or `respawn_grace_sec > 0.0`.
     - Fix `island_blackboard.gd:82` by removing `and not provoked_cells.is_empty()` so expired species cleanly revert to `false`.

#### `RV-29` — **[CRITICAL VISUAL/PHYSICS]** Monkeys Flying Through Open Sky (Expands `RV-10`)
- **Where:** [dynamic_wildlife_director.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/world/dynamic_wildlife_director.gd#L368-L372), [dynamic_wildlife_director.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/world/dynamic_wildlife_director.gd#L615-L619), [primate_agent.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/ai/primate_agent.gd#L350), [primate_agent.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/ai/primate_agent.gd#L408-L422), [primate_agent.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/ai/primate_agent.gd#L576-L588), [primate_agent.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/ai/primate_agent.gd#L2068-L2116).
- **Root Causes (3 distinct sources proven in code):**
  1. **Unconditional `is_on_canopy = true` on spawn:** `DynamicWildlifeDirector._instantiate_ape()` sets `is_on_canopy = true` on **every** `siamang`, `white_cheeked_gibbon`, and `sumatran_orangutan` spawned at arbitrary `(x, z)` coordinates (`ground_y + 8.5..14.5m`) regardless of whether a tree crown exists beneath them!
  2. **Gravity permanently skipped:** `PrimateAgent._physics_process()` (`line 350`) disables gravity whenever `is_on_canopy or is_strictly_arboreal`, so these apes literally float, chase, turn, and fight in empty air (`_enforce_terrain_floor()` returns early on `line 421–422`!).
  3. **Airborne `CanopyGraph` velocity leaps & sky-hovering Siamang mate:** `_tick_canopy_movement()` (`line 2106`) flies horizontally across empty gaps via `(base_pt - global_position) / delta` even when visual trees don't span the gap, AND `_tick_siamang_bereaved_shadow()` (`lines 576–582`) permanently sets `is_on_canopy = true` and tracks `player.global_position + Vector3(8.0, 12.5, -8.0)` across treeless beachhead skies!
- **Fix Needed:**
  - **Only allow `is_on_canopy = true` when snapped to a real `CanopyGraph` node (within `<= 2.5m` of an actual hero tree crown)** or during an active trunk-to-trunk leap strictly between two adjacent connected `CanopyGraph` edges (`<= 18m` apart).
  - Spawn `siamang` / `white_cheeked_gibbon` / `sumatran_orangutan` at an actual nearby `CanopyGraph` node (with fallback to `ground_y + 0.05` on foot if no valid tree node exists inside the spawn ring — **never floating in empty sky**!).
  - When a canopy ape enters ground combat, drops off a node, or loses `CanopyGraph` support, set `is_on_canopy = false` so normal gravity applies cleanly (preserving `Q3.4a` for `sumatran_orangutan` *only* while near a real canopy node, dropping cleanly on death per `RV-01`!).
  - Constrain bereaved Siamang mate (`Q3.1b` — **keep `mate_grief_active = true` so `test_dev_session2_complete.gd:130` still passes!**) to **hop between the nearest real `CanopyGraph` tree nodes** within `25–55m` of the player (or follow along the treeline at ground level if no trees exist at the Beachhead), **never hovering directly in open sky over the player's head**.

#### `RV-30` — **[MINOR UX]** Field Log Dismissal Key Is `KEY_SPACE` Only (Not `[ESC]` / `[E]`)
- **Where:** [hud_controller.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/ui/hud_controller.gd#L773-L793).
- **Proof:** Closing an open Field Log only responds to `KEY_SPACE`; pressing `[ESC]` opens the **Pause Menu on top of the Field Log** (same modal-stack issue as `RV-23`).
- **Fix Needed:** Handle `_field_log_panel.visible` at the top of the `[ESC]` stack alongside `_map_panel`, `_dossier_panel`, and `_shop_panel`.

#### `RV-31` — **[GAMEPLAY EDGE CASE]** Player Can Trigger Kills/Bounties During `2.5s` KIA Blackout
- **Where:** [player_controller.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/player/player_controller.gd#L291-L295) & [primate_agent.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/ai/primate_agent.gd#L1689-L1701).
- **Proof (Reel 2 log):** Player went KIA at `00:48` (`(19.6, 0.7, 311.5)`), yet Siamang Alpha died at `00:50` (`+$350`, total `\$1030`) before Tent respawn completed at `00:59`. (Partly from queued shot/DoT or test assist, but also highlights zero `trauma.is_dead` guard on incoming non-projectile damage / bounty credit.)
- **Fix Needed:** Pause player combat/weapon inputs strictly while `_death_processed` or `trauma.is_dead` (already in `_input` & `_physics_process`), ensure queued tap releases and melee swings cancel on entering zero HP, and confirm DoT/grenade post-death kills don't lock the player out of respawn cleanly.

#### `RV-32` — **[TUTORIAL UX]** Bay 1 Slide Detection Strict Window vs. Crouching Under Overhead Beam
- **Where:** [training_facility_builder.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/world/training_facility_builder.gd#L165-L171), [player_controller.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/player/player_controller.gd#L446-L458).
- **Proof (Reel 1 log):** After the capsule-height hotfix (`0.88m` slide / `1.12m` crouch / `1.75m` stand), the player cleared the `y=1.155m` overhead bar physically (`z=10.5 → z=5.3`), yet `bay1_slid` stayed `false` because `is_sliding` requires `Input.is_action_just_pressed("crouch")` *strictly while* `horiz_vel_len > WALK_SPEED + 0.7` and `is_sliding` is only polled in `z in (4.0, 12.0)`. A new player who releases `Shift` 1 frame before hitting `C` slides visually short or ducks underneath without getting credit.
- **Fix Needed:** Add a brief `0.25s` sprint-momentum buffer (`_recent_sprint_timer`) so tapping `C` right as you release `Shift` still triggers a crisp sprint-slide, AND keep the Bay 1 signboard clearly stating `"HOLD [Shift] + TAP [C] TO SLIDE"` (optionally credit crouching *past* `z < 6.8` after sprinting through `z > 8.5` only if desired — better yet, make the slide feel forgiving!).

#### `RV-33` — **[CLEANUP / MINOR]** `RV-05` Blood Trail Discs Persist Forever & `test_dev_session3` Should Add Checks for `RV-27`–`RV-29`
- **Where:** [primate_agent.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/ai/primate_agent.gd#L1740-L1755) (new blood-trail discs added in `RV-05` hotfix) and [pelagus_island_builder.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/world/pelagus_island_builder.gd).
- **Proof:** The 4 crimson trail discs spawned during wounded Alpha escape have no auto-cleanup timer (minor leak over long multi-hour sessions).
- **Fix Needed:** Attach a `90s` fade/cleanup `Tween` (`queue_free()`) to each trail disc and add an explicit check that `player_y` clears the Radio Tower landings during headless verification.

---

## Section 8: Regression-Safe Fix Contracts & Anti-Unpatch Matrix (Read Before Editing in DS4!)

> **Purpose:** Every single fix in Dev-Session 4 **must** honor the contracts below so fixing `RV-27`–`RV-33` (and remaining `RV-03`–`RV-26`) **never unpatches** earlier hotfixes or breaks existing unit tests (`454 PASSED | 0 FAILED`).

| System / Fix Area | Mandatory Invariants (Must Stay TRUE) | Existing Tests That Guard This | Known Pitfalls to Avoid |
| :--- | :--- | :--- | :--- |
| **`RV-27` Stolen Item Drop** ([primate_agent.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/ai/primate_agent.gd#L1483)) | `WorldItem` uses group `"stealable_items"` + `is_stolen_by_ape: bool`. Never reference `.stealable`. Dropped items spawn above `sample_height(x,z) + 0.35`. | `TestPlayerAndStolenGear`, `TestDevSession2Complete` | Removing `"stealable_items"` group breaks scavenging; spawning at `y=0` drops items underground. |
| **`RV-28` KIA Respawn = Wary/Paranoid New Merc** ([player_controller.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/player/player_controller.gd#L1339), [island_blackboard.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/autoload/island_blackboard.gd#L66)) | **1)** `PolicyMatrix`, `species_awareness_tier`, `observation_queue`, and `habituation` **MUST persist** across KIA respawn (`Q1.5`). **2)** Non-Siege active hunters disengage to `PATROL_NATURAL`, push out `>=55m` from camp if camping Tent, and **keep `cell_paranoia >= 0.55`** (wary, paranoid, non-spawn-killing). **3)** `Alphas` stay permanent (never `queue_free()` on respawn). **4)** Keep `22-I` Backup Bolt-Rifle `(5/10)` + `[RECOVERY PACK]` on dry shore (`water_depth < 0.45`). **5)** Keep `Sample 9 Siege` active if player dies *during* Siege (use only `respawn_grace_sec`, don't cancel Siege!). **6)** Fix `island_blackboard.gd:82` so empty `provoked_cells` clears `provoked_species`. **7)** Never commit `ENCOUNTER_TENT_DOORWAY` outcomes during `trauma.is_dead` or `respawn_grace_sec > 0`. | `TestCampaignAndSpecies` (`respawned_at_tent`, `ENCOUNTER_TENT_DOORWAY`, Replacement Alpha memory), `TestLearningAI` (weight decay/boost), `TestDevSession3Complete` (`22-I` Recovery Pack) | **Pitfall A:** Calling `blackboard.initialize_island()` on death wipes learned tactics! **Pitfall B:** Setting `cell_paranoia = 0.0` violates the user's lore rule (apes must stay wary/paranoid of the new merc!). **Pitfall C:** Pushing an Alpha into deep ocean (`water_depth >= 0.45`) or past `r = 415m` reopens `RV-05`! |
| **`RV-29` / `RV-10` Grounded Canopy Physics** ([dynamic_wildlife_director.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/world/dynamic_wildlife_director.gd#L368), [primate_agent.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/ai/primate_agent.gd#L350)) | **1)** `is_on_canopy` may **only** be `true` when attached to a valid `CanopyGraph` node (`<= 2.5m` XZ) or actively leaping along a connected `CanopyGraph` edge (`<= 18m`). **2)** If no canopy node is within spawn radius (e.g., coastal beachhead), spawn on ground (`ground_y + 0.05`, `is_on_canopy = false`). **3)** **Preserve `mate_grief_active = true`** when a Siamang's mate dies (`Q3.1b`), routing via real `CanopyGraph` nodes or ground treeline rather than hovering over open sky. **4)** **Preserve `Q3.4a`:** killed `sumatran_orangutan` still plummets cleanly to `Layer 1` floor/ground (`RV-01` corpse raycast). **5)** **Never break `RV-01`:** Bornean Orangutan Alpha stays anchored on `+14.3m` Radio Tower deck (`(-240, 14.3, 55)`) and settles on deck via `Layer 1` raycast when killed. | `TestDevSession2Complete` (`mate_grief_active`, `Q3.4a`), `TestOpenWorldIsland`, `TestDevSession3Complete` | Disabling `is_on_canopy` *blindly* inside `PrimateAgent._ready()` without checking `CanopyGraph` breaks canopy leaps & `sumatran_orangutan` perch tests; leaving `is_on_canopy = true` without a tree node reopens sky-flying apes! |
| **`RV-01` / `RV-02` / `RV-05` / `RV-08` / `RV-09` Hotfix Preservation** | **1)** Keep `MarshRuinedRadioTower` child count `>= 45` (28 decorative rungs/rails + connected 4-face spiral stairs + 5 landings + guardrails). **2)** Keep `CryoCooler._deposit_lock_sec` starting at `0.0` (only set `1.6s` inside deposit branch!) so direct test calls after `store_sample()` pass (`test_bug_fixes_regression.gd:68, 178`). **3)** Keep `ForwardCamp` in group `"forward_camp"`. **4)** Keep `FLEE_AND_REPORT_WITNESS` in both hibernation & despawn exception lists. **5)** Keep `AudioDirector` `PLAYER_NOISE_HAZARD_CUES` whitelist (`bus != PRIMATE_BUS_NAME`). | `TestDevSession3Complete` (`tower.get_child_count() >= 45`), `TestBugFixesRegression`, `TestCampAndRaids` | Touching `CryoCooler.interact()` to add Hold-`[E]` without keeping single-call fallback for unit tests will break `test_bug_fixes_regression.gd`. |
| **`RV-14` (`Q7a-I`) & `RV-15` (`Q7b-II`) Preservation** | `store_sample()` forces Sample 9 Siege on `count >= 9`; `tier4_arsenal_unlocked` waits for `sample_9_siege_completed == true`; `eradication_hud_revealed` waits for `reveal_eradication_hud()` (Cave entry `<=24m` of `(0,50,-475)` post Tier-4 OR `dead_alpha_inspection`). | `TestCampaignAndSpecies`, `TestMilestones5And6`, `TestDevSession3Complete` | Never re-add `eradication_hud_revealed = true` inside `store_sample(10)`. |
| **`RV-22` / `RV-23` / `RV-30` Unified Modal Stack** ([hud_controller.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/ui/hud_controller.gd#L763)) | Single priority order for `[ESC]`: `_field_log_panel` → `_dossier_panel` → `_map_panel` → `_shop_panel` → `_pause_panel`. Unified `ui_blocks_input` including Digital Tracking Terminal Map (`BaseCampTrackingTerminal`). Hide/dim corner combat HUD when any modal is open. | `TestDevSession3Complete` (`[J]` Dossier, `[M]` Map) | Forgetting `Input.mouse_mode` restore on close reintroduces frozen camera look! |
| **`RV-32` Slide Capsule & Bay 1** ([player_controller.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/player/player_controller.gd#L446), [training_facility_builder.gd](file:///c:/Users/singh/Desktop/MISC%20work/Canopy/game/scripts/world/training_facility_builder.gd#L165)) | Keep dynamic `CapsuleShape3D` (`0.88m` slide / `1.12m` crouch / `1.75m` stand) + duplicated shape + `_is_ceiling_blocking_stand()`. Always keep `height >= 2 * radius` (`0.88 >= 0.76`) for Jolt stability! | `TestDevSession2Complete` (`player.is_sliding`), `TestDevSession3Complete` | Sharing the scene `CapsuleShape3D` across instances mutates collision globally; shrinking height below `2 * radius` causes Jolt errors! |
| **Repo & Profile Hygiene (`RV-20`)** | Never modify `CANOPY_GAME_PLAN.pdf`. Route automated tests to `user://canopy_profile_test.json` so real player launches start fresh at the Training Facility. Leave zero `_tmp_*` files in `game/`. | Manual check + `test_runner_scene.tscn` | Tests writing `training_completed = true` into real `canopy_profile.json` silently skip tutorial for new players. |

### Recommended Dev-Session 4 Execution Order (Once Approved)
1. **Batch 1 — Critical Stability & AI Grounding (`RV-27`, `RV-28`, `RV-29`/`RV-10`, `RV-31`, `RV-33`):** Fix `WorldItem.stealable` crash, implement lore-accurate New-Mercenary KIA respawn (paranoid/wary floor, clear vendetta & Tent campers, keep `PolicyMatrix`, `respawn_grace_sec`, fix `island_blackboard.gd:82`), anchor `is_on_canopy` strictly to real `CanopyGraph` trees/edges (plus grounded fallback & treeline Siamang mate), and add `90s` fade cleanup to blood-trail discs.
2. **Batch 2 — Remaining Core Gameplay & Training Fixes (`RV-03`, `RV-04`, `RV-06`, `RV-07`, `RV-11`–`RV-13`, `RV-32`):** Generator `1800s` capacity + HUD alerts, real shrub/fern brush check, horizontal corpse `Layer 2` box, Weather rain-muffle group/method alignment, Training Bay 1 sprint-slide buffer, Bay 4 `[F]` takedown, Bay 5 `[X]` extractor + `[Q]` enforce, spoiler-free Training HUD.
3. **Batch 3 — UI/UX, Pacing, Economy & Visual Polish (`RV-16`–`RV-26`, `RV-30`):** Unified `[ESC]` modal stack (incl. Field Log & Map) + `ui_blocks_input` on Terminal Map, corner HUD dimming, reload arc, Camp status badge, Moon `disable_fog`, foliage pre-warm/cards, ravine extension, bundle supply pod, Act III silhouettes, `EndingController` menu button & final-slide clamp, `2.4s` ambience crossfade, test profile isolation.
4. **Batch 4 — New Unit Tests + Clean Visual Spot-Check:** Add regression tests directly verifying `RV-27`, `RV-28` (wary paranoia preserved, `PolicyMatrix` preserved, zero Tent spawn-kill, empty `provoked_cells` resets `provoked_species`), `RV-29` (no `is_on_canopy` without nearby `CanopyGraph` node), `RV-07` (rain muffle), and `RV-30` (`[ESC]` stack), verify `0 FAILED`, and perform real **screenshot-by-screenshot visual inspection** (plus user playtest) instead of blind waypoint bots.
