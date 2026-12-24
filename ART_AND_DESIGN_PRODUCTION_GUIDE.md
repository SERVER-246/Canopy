# CANOPY — Art, Rigging, PBR & Audio Replacement Production Guide

This guide explains **exactly** how to replace CANOPY's procedural primitives, procedural rigs, UI chrome, ending slides, and synthesized SFX with final Blender `.glb` models, PBR materials, textures, and studio audio **without breaking any gameplay, AI, Jolt physics hurtboxes, or stealth/cover systems**.

> [!IMPORTANT]
> **Uniform Scale Rule for Godot 4.7.2 Jolt Physics:**
> Keep **all** rigged character roots, bones, and hurtbox parents at uniform scale `(s, s, s)` (for example `1.0`, `1.18` Alpha, `1.36` Mountain Gorilla Titan, `0.90` Wounded Cave Ape). Non-uniform scales like `(0.94, 0.84, 0.94)` emit Jolt `_try_build_shape` errors and skew `PrimateHurtbox` collision accuracy.

---

## 1. The 4-Rig / 10-Species Primate Character Pipeline (`Blender 4.x -> Godot 4.7.2`)

Every species in `game/scripts/resources/species_registry.gd` maps to **one of four shared skeletal rig archetypes**, keeping animation work compact while giving all 10 species distinct fur albedos, facial markings, scars, and scale:

| Rig Archetype (`rig_archetype`) | Species Covered (`species_id`) | Target Height (`greybox_scale.y`) | Biome & Signature Silhouette Props |
| :--- | :--- | :--- | :--- |
| **`rig_lesser_ape`** | `siamang` (#01), `white_cheeked_gibbon` (#02) | `0.90m` / `0.80m` | Extra-long brachiation arms (`62%` height); **Siamang** inflatable crimson throat sac; **Gibbon** white cheek tufts (`buff` variant fur for alpha mate). |
| **`rig_orangutan`** | `bornean_orangutan` (#03), `sumatran_orangutan` (#04), `tapanuli_orangutan` (#05) | `1.45m` / `1.40m` / `1.42m` | Broad cheek flanges on Bornean & Tapanuli males; vibrant copper-orange shaggy fur; Tapanuli supports dark wet-mud overlay shader/texture (`is_mud_masked`). |
| **`rig_pan`** | `bonobo` (#06), `common_chimpanzee` (#07), `western_chimpanzee` (#08) | `1.15m` / `1.20m` / `1.18m` | Prominent ears; **Western Chimpanzee** grips sharpened hardwood spear in `right_arm_pivot`; Alpha **Common Chimpanzee** carries chest scar. |
| **`rig_gorilla`** | `western_lowland_gorilla` (#09), `eastern_mountain_gorilla` (#10) | `1.75m` / `1.90m` (`1.36x` Titan) | Heavy silverback dorsal saddle; pronounced cranial sagittal crest (`<0.32 AP` bullet deflection); corrugated scrap-metal shield on forearm (`is_shielded_with_scrap`). |

### 1.1 Exact Blender 4.x -> `.glb` Export Settings
1. **World Orientation & Units:** `+Y` Up, `-Z` Forward, Unit Scale `1.0` meters (`1 Blender unit = 1m`). Apply all Transforms (`Ctrl + A -> All Transforms`) before skinning so bone rests and mesh origins sit cleanly at ground `(0, 0, 0)` between feet.
2. **glTF 2.0 Exporter (`File -> Export -> glTF 2.0 (.glb)`):**
   - Format: `glTF Binary (.glb)`
   - Include: `Selected Objects`, `Data -> Mesh -> Apply Modifiers`, `UVs`, `Normals`, `Tangents`, `Vertex Colors`
   - Material: `Materials -> Export` (embedded PBR Metallic-Roughness + Normal + Roughness/AO ORM textures)
   - Animation: `Bake All Objects`, `Always Sample Animations` (`30 fps`), `Group by NLA Track` so every NLA clip exports as an individual named Godot `Animation` inside `AnimationPlayer`.

### 1.2 Exact Animation Clip Names Expected by `AnimationAdapter`
`game/scripts/actors/animation_adapter.gd` (`class_name AnimationAdapter`) automatically searches `VisualAnchor` on `PrimateAgent`:
- If a child `AnimationPlayer` exists inside your `.glb` instance, `AnimationAdapter` drives those real skeletal clips automatically.
- Otherwise it falls back cleanly to `ProceduralPrimateRig`.

Name your Blender NLA actions **identically** to these `AnimationAdapter.play_action(name)` strings:

| Clip Name | Loop? | Used For |
| :--- | :--- | :--- |
| `idle_forage` | Yes | Calm patrolling, roosting, foraging, looking around (`TERRITORIAL_WARNING` idle) |
| `move_ground` | Yes | Quadrupedal knuckle-walk patrol, cautious sound investigation, injured escape |
| `sprint_chase` | Yes | Full-speed combat charge, courier dash, chaos runner darting |
| `climb_canopy` | Yes | Trunk climb & parabolic branch-to-branch canopy leap |
| `territorial_threat` | Yes | Bluff display, chest-beating, baring teeth, holding bank against deep water |
| `attack_melee` | No | Bite, claw swipe, spear stab, tent canvas tear |
| `swing_rifle` | No | Stolen firearm flail / accidental trigger burst |
| `ram_charge` | Yes | Gorilla / Titan head-down charging impact |
| `die` | No | Death collapse onto ground (`state == AIState.DEAD`) |

### 1.3 Preserving Full-Body `PrimateHurtbox` Zones on `.glb` Rigs (`Layer 8 = 128`) & Dead Corpse `Layer 2` Bounds (`RV-06`)
`PrimateAgent` uses `Layer 8` (`collision_layer = 128`) `Area3D` zones via `PrimateHurtbox.attach_zone(parent_piv, ape, zone, shape, local_pos)`:
- **`head`** (`3.5x` crit; Gorilla cranial crest deflects `<0.32 AP` at `0.30x`)
- **`body`** (front chest/torso armor rules)
- **`rear`** (`1.45x` flank/back shot, strips scrap shield)
- **`left_arm` / `right_arm`** (forces instant drop of held shield/gun/trap + `-35%` melee force + `-40%` climb speed)
- **`left_leg` / `right_leg`** (`-42%` persistent limp + cancels Gorilla `ram_charge`)

**Horizontal `Layer 2` Dead Corpse Interaction Alignment (`RV-06`):**
- When `PrimateAgent._transition_to_dead_corpse()` rotates `VisualAnchor` prone (`rotation_degrees.x = 90.0`), the `CharacterBody3D` `CollisionShape3D` (`collision_layer = 2`, `collision_mask = 0`) **must** be updated to a horizontal `BoxShape3D` matching the prone body bounds (`size = Vector3(maxf(0.75, profile.greybox_scale.x * 1.15), 0.52, maxf(1.15, profile.greybox_scale.y * 1.15))`, `position = Vector3(0.0, 0.28, 0.0)`) so the `3.8m` `InteractRay` hits cleanly along the full prone chest, torso, and head across flat terrain, slopes, and the Radio Tower `+14.0m` steel deck (`RV-01`).

**How to wire on a Blender `.glb`:**
1. Attach a `BoneAttachment3D` node for each bone (`Head`, `Spine2/Chest`, `LeftArm`, `RightArm`, `LeftUpLeg`, `RightUpLeg`) to your `Skeleton3D`.
2. Parent `PrimateHurtbox` zones (same 7 `zone` strings above) onto each `BoneAttachment3D` with `owner_ape = primate_agent`, OR leave `ProceduralPrimateRig`'s hurtbox generator enabled on the mirrored pivots.
3. Also keep **3 socket children** on the arm/chest bones (`held_scrap_shield`, `held_stolen_weapon`, `held_disarmed_trap`) so `PrimateAgent._physics_process` toggles visibility when apes pick up gear.

### 1.4 Fur & Skin Readability Standard (`DS3-Q16-A`)
- Do **not** make apes pitch-black `(0.02, 0.02, 0.02)` or use emissive neon glowing furs at night.
- Keep fur albedo reflectance in linear **`0.18–0.38`** (`sRGB ~0.46–0.65`) for dark chimpanzees/gorillas with stronger facial/saddle/chest contrast (`Siamang` crimson throat, `Gibbon` bright cream cheek tufts, `Silverback` `0.62` gray-silver back saddle).
- Enable subtle Fresnel rim lighting on your PBR character `StandardMaterial3D` (`rim_enabled = true`, `rim = 0.34`, `rim_tint = 0.55`) so silhouettes catch sunlight, Golden Dusk, Flashlights, and Full Silver Moon cleanly.

---

## 2. World Flora, Terrain Shaders, Skybox & Solid Obstacles (`pelagus_island_builder.gd` & `jungle_foliage_streamer.gd`)

1. **Procedural World-Space / Triplanar Micro-Noise Terrain Shader (`RV-18`):**
   - `PelagusTerrain` replaces its flat `StandardMaterial3D` with a lightweight procedural world-space / triplanar `ShaderMaterial` that preserves `COLOR.rgb` vertex biome colors (Coast sand, Marsh silt, Deep Jungle loam, Highland slate, Caldera obsidian) while modulating multi-frequency procedural micro-noise albedo and roughness (`0.84–0.96`) so `15.5m` camp clearings and trails read with rich soil/grass micro-detail instead of flat green pool tables.
   - Retain a clean `StandardMaterial3D` fallback in headless runs (`DisplayServer.get_name().to_lower().contains("headless")`).
2. **MultiMesh Environment Meshes, Pre-Warming & Non-Sphere Silhouettes (`RV-18`):**
   - `JungleFoliageStreamer._ready()` immediately invokes `update_chunks_around(_get_focus_world_position(), true)` to pre-warm initial undergrowth chunks on frame 0 (eliminating the `0.35s` pop-in on deployment).
   - Replace smooth flattened `SphereMesh` ferns/shrubs in `JungleFoliageStreamer` and `PelagusIslandBuilder` (`JungleFernsMM`) with crossed multi-frond leaf-card `ArrayMesh`es (`VERTEX.y` / `UV.y` anchored at `0.0` at soil level for `wind_foliage.gdshader`), and replace lollipop `JungleCrownsMM` / hero tree crowns with branched, multi-lobed canopy cluster `ArrayMesh` silhouettes.
   - Save final textured/LOD trees, palms, bamboo culms, broad-leaf ferns, hanging lianas, and mossy boulders into `game/assets/models/environment/` and assign them inside `PelagusIslandBuilder._build_dense_jungle_multimeshes_and_canopy()` and `JungleFoliageStreamer._build_shared_foliage_meshes()`.
   - Keep `JungleFernsMM`, `HangingVinesMM`, `CoastalBambooMM`, `JungleCrownsMM`, and `VolcanicBouldersMM` at `SHADOW_CASTING_SETTING_OFF` and retain `visibility_range_end` (`66–260m`) so Forward+ primitive load stays comfortably under **750k** (`553k` measured on RTX 5050 at `121 FPS`).
3. **Wind Sway Shader Contract (`res://shaders/wind_foliage.gdshader`):**
   - Grounded grass, ferns, shrubs, bamboo, and vines use `res://shaders/wind_foliage.gdshader` with shader parameters `albedo_color`, `wind_strength`, and `wind_speed`.
   - When authoring custom leaf cards in Blender or procedural `ArrayMesh`es, bake **`0.0` at stem base -> `1.0` at leaf tip** in the mesh UV Y / local vertex height (`VERTEX.y`) so stems stay anchored in soil while fronds sway organically.
4. **Solid Trunk & Heavy Bamboo Rule (`DS3-Q10-I`):**
   - Any multi-mesh tree trunk with radius `>= 0.35m` uses `_register_obstacle_collider(...)` (cylinder collider streamed per 32m chunk). Match visual trunk base diameters to your collision radius (`0.35m–0.72m`) so bullets and apes match the bark silhouette accurately.
   - Cuttable brush in `JungleFoliageStreamer` scales down to `0.06` height when sliced by Machete; keep custom bamboo/fern/vine pivots strictly at the **bottom base center `(0, 0, 0)`** so scaling `Y -> 0.06` leaves a clean ground-level stump instead of floating mid-air!
5. **Fog-Free `IslandMoonMesh` & Skybox Halo (`RV-19`):**
   - `IslandMoonMesh` at `(-220.0, 620.0, -520.0)` must set `_moon_mat.disable_fog = true` (`BaseMaterial3D.FLAG_DISABLE_FOG`) so atmospheric/volumetric fog never washes the Full Silver or Blood Moon into a dull grey circle.
   - Pair the lunar sphere with subtle procedural crater/phase shading (or rim-lit lunar shader) plus a soft additive/alpha-blended skybox moon halo `MeshInstance3D` child (also `disable_fog = true` and `SHADOW_CASTING_SETTING_OFF`).
6. **Sector 4 Highland Ravine & Cliff Strata (`RV-16`):**
   - Extend Sector 4's Highland Ravine in `PelagusIslandBuilder.sample_height(x, z)` beyond `x = +58` (across `x in [-210, +135]` with steepened inner gorge walls around `z = -264`) so hiking north from Sector 3 naturally channels toward `HighlandRopeBridge` (`x = -30, z = -264`, allowing at most a narrow steep goat-trail flank), and populate layered cliff rock strata `MeshInstance3D` ledges along both gorge walls.
   - **Mandatory Flatness Invariant:** Keep all 5 `CLEARING_SPECS` (including Clearing 4 at `(-65, 34.0, -210)`) and all 6 `LANDMARK_PADS` 100% flat.

---

## 3. First-Person Viewmodel, Weapons & Late-Game Upgrades (`weapon_viewmodel.gd`, `player_controller.gd`, `forward_camp.gd`)

`game/scripts/player/weapon_viewmodel.gd` attaches directly to `PlayerController.camera`. Replace each weapon box silhouette inside `weapon_viewmodel.gd` with `.glb` meshes placed under `game/assets/models/weapons/`:
- Firearms: `bolt_rifle`, `pump_shotgun`, `auto_shotgun`, `suppressed_pistol`, `tranq_pistol`, `carbine_smg`, `marksman_rifle`, `thermal_rifle`, `wp_launcher`, `flare_gun`.
- Melee & Tools: `machete`, `cryo_case`.
- Align barrel tips forward along `-Z` and keep ADS sight centers aligned with `(0, 0, -Z)` camera center at FOV `48.0°` (`PlayerController.ADS_FOV`).
- **Late-Game Weapon & Helmet Kit Upgrades (`RV-17`):**
  - `upgrade_optics()` (`$380`, `GameState.optics_upgraded`): tighter ADS dispersion (`0.18x` vs `0.30x`) and wider `[B]` binocular scan cone (`cos(8°)`). Author optional rail optic / illuminated scope attachment meshes (`optic_rail_kit.glb`) on rifle viewmodels when unlocked.
  - `upgrade_suppressor_kit()` (`$420`, `GameState.suppressor_upgraded`): `0.55x` acoustic loudness multiplier on non-launcher player firearms. Author optional muzzle suppressor attachment meshes (`suppressor_can.glb`) on firearm muzzles.
  - `upgrade_night_vision_cell()` (`$360`, `GameState.nv_battery_upgraded`): `50%` reduced flashlight battery drain (`0.275/s` vs `0.55/s`) and instant `100%` recharge; represent with a cyan/emerald battery indicator badge or shoulder lamp housing accent.

---

## 4. Forward Camp, Supply Pods, Act III Landmarks, `SanitationOperative` & Training Facility Props

Replace greybox shapes cleanly while keeping `CollisionShape3D` bounds intact:
- **Forward Camp & Tier 2 Scrap Armor (`forward_camp.gd`, `cryo_cooler.gd`, `generator.gd`, `camp_bedroll.gd`):**
  - Tent (`5.5m` rest radius, `TENT_MAX_HP = 180.0` for Tier 0/1; **Tier 2 Reinforced Tent** at `$480`, `tent_reinforced_level = 2`, `TENT_TIER2_MAX_HP = 260.0`, `0.05` spear mitigation — visibly bolt exterior corrugated steel/scrap armor plates along Tent side walls and frame corners), Diesel Generator (`MAX_FUEL_SEC = 1800.0`, initial `1200.0`), Cryo-Cooler (`3` vial glow slots), Sleeping Bedroll, Perimeter Barbed Fence (`PerimeterDefense`), Rain/Heat Trail Cam (`CounterIntelSensor`).
- **Bundle Parachute Supply Pod (`parachute_supply_pod.gd`, `RV-17`):**
  - Supports single-item drops (`item_id`) and consolidated bundle carts (`bundled_item_ids: Array[String]`) inside a single armored Aethelgard drop crate with orange hazard band, billowing parachute canopy, blinking strobe, and `14.5m` orange smoke column (1 pod drop, 1 heat spike, `4.0s` order cooldown).
- **Marsh Ruined Radio Tower (`pelagus_island_builder.gd`):** Replace 4 steel legs (`-2..+2m`), `+14.0m` deck, antenna spire, red beacon, and **4-flight climbable staircase + 28 outer ladder rungs** while keeping collision ramps navigable below `45°` slope (`>= 45` children invariant).
- **Highland Rope Bridge (`rope_bridge_controller.gd`):** Attach plank & cable geometry as children of `deck_pivot` so when Tapanuli Orangutan snaps the right guide cable (`24°` roll), both visual planks and `deck_coll` tilt identically.
- **Act III Multi-Part Landmark Silhouettes / `.glb` Contracts (`pelagus_island_builder.gd`, `RV-21`):**
  Inside `_create_interactable(i_type, pos, sz, col)`, preserve the solid `Layer 1` `CollisionShape3D` (`sz` bounds) for `[E]` `InteractRay` reliability and keep the default box for shared callers (`"camp_tracking_terminal"`, `"left_behind_camp_gear"`), while building distinct multi-part silhouettes (or `.glb` replacements) for all 5 Act III landmarks:
  1. `dead_alpha_inspection`: slumped ape torso/head/limbs silhouette + glowing bio-hazard neurotoxin extractor injector + spilled field sample case.
  2. `clean_sweep_nest`: rocky cave alcove + rolled gauze bandages + wooden medical/supply crates.
  3. `extraction_chopper`: multi-part Aethelgard helicopter fuselage, tinted cockpit glass, landing skids, tail boom + tail rotor, and 4-blade main rotor hub.
  4. `burning_atv`: 4 rugged off-road tires, tubular chassis frame, handlebars, roll-cage, glowing engine ember + rising smoke column.
  5. `lz_ambush_crates`: stacked yellow/olive Aethelgard bio-hazard crates, tripwire stakes, and rigged explosive canister.
- **`SanitationOperative` Multi-Part Character (`sanitation_operative.gd`, `RV-21`):**
  - Replace the plain yellow capsule with a multi-part mercenary silhouette under `VisualAnchor` kept strictly at **uniform `(1, 1, 1)` root scale for Jolt**: olive/hazmat-yellow armored tactical vest, shoulder pads, ballistic helmet with glowing cyan/amber visor slit, rear hazmat canister backpack, and held black tactical rifle, preserving `CollisionShape3D` (`CapsuleShape3D` `r=0.42, h=1.8`).
- **Training Facility & Distance-Faded Station Plaques (`training_facility_builder.gd`, `RV-24`):**
  - Zero real primate species silhouettes or posters! Use concrete firing-range walls, metallic silhouette dummies (Head/Arm/Leg hit plates), painted floor stencil bay markers, and an extraction helipad with green/red beacon light.
  - Replace floating infinite-range `Label3D` billboards with mounted angled wooden/steel station plaques (`visibility_range_end = 18.0`, smooth distance fade `VISIBILITY_RANGE_FADE_SELF` or alpha fade) angled toward the approach lane so bay labels never cluster behind the `QUALIFICATION CHECKLIST` card.
- **Main Menu Atmospheric Backdrop (`main_menu.gd`, `RV-20`):**
  - At `(3.2, 0.0, -7.5)` matching `flare_glow`: place a physical burning road-flare cylinder (`CylinderMesh` + glowing emissive ember tip + spark/ember particles/meshes), a weathered supply crate prop, ground fern clusters, and a distant Forward Camp A-frame tent silhouette in the mist.

---

## 5. UI, Map, Icons & the 14 Ending Slides (`res://assets/textures/`)

### 5.1 HUD, Modals & Training Mode (`MainMenu`, `HUDController`, `TacticalMapPanel`, `EndingController`)
- **Theme Styling:** Override Godot Control styles via a central `Theme` resource (`game/assets/ui/canopy_theme.tres`) with military olive/charcoal panels, stencil display font for headers, and clean legible sans-serif for subtitles and `[J]` Dossier logs.
- **Parchment & Satellite Maps (`RV-23`):** Optionally layer painted island topography PNG under `TacticalMapPanel._MapCanvasControl` (`764x428` canvas mapped linearly across world bounds `[-560..+560]`). Opening either `[M]` or the Base Camp Digital Satellite Tracking Terminal **must** unify `player_ref.ui_blocks_input = true` and `Input.mouse_mode = Input.MOUSE_MODE_VISIBLE` so LMB clicks never fire weapons inside the Tent.
- **Unified `[ESC]` Modal Priority Stack & Corner HUD Dimming (`RV-22`, `RV-23`, `RV-30`):**
  - `HUDController.is_any_modal_open()` checks `_briefing_panel`, `_field_log_panel`, `_dossier_panel`, `_map_panel`, `_shop_panel`, and `_pause_panel`.
  - `[ESC]` resolves strictly in order: `_field_log_panel` -> `_dossier_panel` -> `_map_panel` -> `_shop_panel` -> `_pause_panel`, restoring `player_ref.ui_blocks_input = false` and `Input.mouse_mode = Input.MOUSE_MODE_CAPTURED` when all modals close.
  - Whenever `_dossier_panel`, `_shop_panel`, `_map_panel`, or `_pause_panel` is visible, hide or dim non-modal corner HUD elements (`_objective_label`, `_hp_bar`, `_stamina_bar`, `_battery_bar`, `_status_label`, `_throwable_label`, `_backpack_label`, `_radio_label`, `_prompt_label`, reticles) so panels never clip or overlap HUD text.
- **Bundle Shop Layout (`HUDController._shop_panel`, `RV-17`):** Wrap shop columns inside a `ScrollContainer` inside `1280×720` safe bounds (`position = Vector2(110, 56)`, `size = Vector2(1060, 580)`), adding bundle cart controls, `"DROP BUNDLE"`, Tier 2 Tent (`$480`), and Optics/Suppressor/NV upgrades without panel overflow.
- **Reticle, Reload Progress Arc & Camp Fuel/Cryo Badge (`RV-26`, `RV-03`):**
  - Leave `_ReticleCanvas` vector arcs & vignettes intact (`mouse_filter = Control.MOUSE_FILTER_IGNORE` on all non-modal HUD nodes!).
  - Draw a slim reload progress arc/bar + `[RELOADING...]` label beneath the crosshair inside `_draw_reticle_and_overlays()` whenever `player_ref._reloading` is true.
  - Display a compact Camp Status badge (Generator `ON/OFF` + Fuel %, Cryo-Cooler Powered / Ice Buffer / Spoilage countdown) updated live via `EventBus.generator_state_changed` and `EventBus.cryo_vial_state_changed` (surfacing urgent `<15%` fuel and `<180s` spoilage alerts).
- **Spoiler-Free Training Mode HUD (`is_training_mode = true`, `RV-13`):**
  - Top-left telemetry displays `"QUALIFICATION FACILITY | Bays: %d/9"` (no `STRAIN-09` or `ERADICATION` leaks).
  - Top-right `_objective_label` shows qualification guidance (no `"COAST TARGETS: #01 Siamang & #02 Gibbon"`).
  - `[TAB]` and `[M]` emit a clean `"INSTRUCTOR"` notice (`"Supply Terminal and Pelagus Tactical Map unlock after deployment."`), while `[J]` opens spoiler-free `"QUALIFICATION DOSSIER — FIELD TELEMETRY CALIBRATION"` drill notes.
- **Ending Storyboard Fallback Cards & Final-Slide Controls (`EndingController`, `RV-25`):**
  - Clamp `slide_timer_sec` on the final slide (`current_slide_index == active_profile.slides.size() - 1`) instead of looping `advance_slide()` at `<= 0.0`.
  - When `.png` slide art is missing, render a styled framed placeholder storyboard card (`PanelContainer` border + title + slide index + visual scene brief) instead of bare text on black.
  - Show clickable `Return to Main Menu` (`res://scenes/ui/main_menu.tscn`, unpausing tree & resetting `is_playing`) and `Restart Campaign` buttons on the final slide (`MOUSE_FILTER_STOP` only on those active buttons; background controls stay `MOUSE_FILTER_IGNORE`).

### 5.2 Ending Still-Image Illustrations (`game/assets/textures/`)
`EndingProfile` (`game/scripts/resources/ending_profile.gd`) automatically loads PNG artwork (`1000x440` or `16:9` aspect inside `EndingController._image_rect`) at these exact paths:

| Filename (`res://assets/textures/...`) | Ending Slide Scene Brief |
| :--- | :--- |
| `ending_1_slide_1.png` | B&W gunship FLIR camera hovering above smoking volcanic Sanctuary Cave mouths (`Mercenary's Payout` 1/3) |
| `ending_1_slide_2.png` | Sunlit glass with melting ice on a sterile coastal apartment balcony table (2/3) |
| `ending_1_slide_3.png` | Spilled glass on dark tile, gloved merc boots exiting toward muted glowing TV news broadcast (3/3) |
| `ending_2_slide_1.png` | Lone muddy silhouette firing rifle in pouring caldera rain against armored Sanitation laser sights (`Last Stand` 1/3) |
| `ending_2_slide_2.png` | Cracked tactical visor lying in mud while a scarred Common Chimpanzee watches from an overhanging bough (2/3) |
| `ending_2_slide_3.png` | Redacted Aethelgard contractor file over bright yellow mining excavators landing on Pelagus beach (3/3) |
| `ending_3_slide_1.png` | Overgrown wreckage of Forward Camp at misted dawn; cracked blue Cryo-Cooler glowing faintly (`Endless Cycle` 1/3) |
| `ending_3_slide_2.png` | Adult Common Chimpanzee perched calmly on mossy branch holding your scratched rifle & cracked helmet (2/3) |
| `ending_3_slide_3.png` | Fresh helicopter skimming coastline; another contractor gripping a $5,000,000 steel briefcase (3/3) |
| `ending_4_slide_1.png` | Storm-lashed Satellite Relay screen glowing: `"GLOBAL UPLINK COMPLETE — UN ENV / PRESS MIRRORS"` (`Apex Witness` 1/5) |
| `ending_4_slide_2.png` | Chaotic muzzle-lit LZ night ambush: apes dropping from trees onto Sanitation Squad amid rigged traps (2/5) |
| `ending_4_slide_3.png` | Charred ATV burning with melted dog tags; empty hazmat pack beside coastal river rapids (3/5) |
| `ending_4_slide_4.png` | Vines reclaiming rusted camp perimeter fences in peaceful morning sunlight; apes resting undisturbed (4/5) |
| `ending_4_slide_5.png` | Rainy mainland port street at dusk; anonymous coat silhouette walking freely into evening crowd (5/5) |

---

## 6. Swappable SFX, Primate Calls & Dynamic `Ambience` Audio (`res://assets/audio/`)

`AudioDirector` (`game/autoload/audio_director.gd`) checks `res://assets/audio/<cue_id>.ogg` first and seamlessly replaces its procedural `.wav` synthesizer whenever a real `.ogg` exists.

> [!TIP]
> **Primate Audio Recording Rule (Act I -> III Unreliable Audio Twist):**
> Record and export all 7 primate vocal cues (`chimp_alarm`, `siamang_boom`, `gorilla_chest_beat`, `gorilla_charge`, `wounded_ape_whimper`, `siamang_grief_wail`, `orangutan_long_call`) **100% clean, natural, and DRY (no distortion/pitch plugins baked in)**. `AudioDirector` routes `PrimateBus` through runtime **PitchShift + Distortion + LowPass** in Act I (Tier 0 = monstrous distortion), bypasses Distortion in Act II (Tier 1), and bypasses **all filters** in Act III (Tier 2 = heartbreaking natural primate truth).

Drop `Ogg Vorbis (.ogg, 44.1kHz mono for 3D cues; stereo for ambience loops)` files into `game/assets/audio/`:

- **Weapons & Gear:** `rifle_shot.ogg`, `shotgun_blast.ogg`, `machete_swing.ogg`, `flare_pop.ogg`, `wp_ignite.ogg`, `grenade_explosion.ogg`, `machete_brush_cut.ogg`, `rock_clack.ogg`
- **Camp & Tech:** `radio_tripwire_chirp.ogg`, `generator_hum.ogg`, `cryo_crack_warning.ogg` (also triggered alongside urgent radio/HUD spoilage alerts when `spoilage_remaining_sec < 180.0` or `fuel_sec / MAX_FUEL_SEC < 0.15`, `RV-03`), `camp_relocate.ogg`, `supply_pod_boom.ogg`, `parachute_rustle.ogg`, `corpse_sizzle.ogg`, `rope_bridge_snap.ogg`, `fence_shatter.ogg`
- **Wildlife & Primate (`PrimateBus`):** `chimp_alarm.ogg`, `siamang_boom.ogg` (also played softly as a distant troop rallying call from `nest_position` when a `FLEE_AND_REPORT_WITNESS` courier commits a report, `RV-09`), `gorilla_chest_beat.ogg`, `gorilla_charge.ogg`, `wounded_ape_whimper.ogg`, `siamang_grief_wail.ogg`, `gibbon_mimic_voice.ogg`, `orangutan_long_call.ogg`, `hornet_buzz.ogg`
- **Player Feedback & HUD:** `player_hurt.ogg`, `player_heartbeat.ogg`, `stealth_spotted_sting.ogg`, `hit_headshot_crunch.ogg`, `hit_armor_clank.ogg`
- **Weather & Water:** `thunderclap.ogg`, `rain_ambience.ogg`, `water_splash.ogg`, `water_swim.ogg`
- **Dynamic 2-Layer Jungle Ambience Loops (`Ambience` bus, `RV-26`):** `jungle_ambience_day.ogg` (seamless `2.4s` loop: cicadas/tropical birds/wind — automatically ducks `-26 dB` silent whenever danger approaches `<35m`), `jungle_ambience_night.ogg` (seamless `2.4s` loop: nocturnal tree frogs, owls, humid wind). Procedural fallback `.wav` buffers apply a smooth sinusoidal boundary crossfade (`fade_len = int(0.12 * SYNTH_MIX_RATE)`) between tail and head so `LOOP_FORWARD` has zero `2.4s` seam click; studio `.ogg` replacements must likewise be exported as seamless zero-crossing loops.
