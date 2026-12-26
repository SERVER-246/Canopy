---
description: Authoritative Always-On Canon, Crysis 2/3 x K-Pop Demon Hunters Visual Rules, Gameplay/Economy Guardrails, and Repo Hygiene Contract for CANOPY (Godot 4.7.2).
---

# CANOPY — Always-On Project Rule (`GEMINI.md`)

You are working on **CANOPY**, a seamless `1.2 km × 1.2 km` open-island tactical survival horror FPS in **Godot 4.7.2 (Standard / GDScript, Forward+, Built-in Jolt Physics)** featuring genuine online Policy-Matrix adaptive primate AI, haphazard gear theft, and a corporate bio-hazard conspiracy.

For deep specifications, read the authoritative Bibles on demand (they supersede legacy `CANOPY_GAME_PLAN.md` wherever they differ):
- Story & Endings: `studio/style_sheet/STORY_BIBLE.md`
- Visuals, Shaders & Animation: `studio/style_sheet/VISUAL_STYLE_SHEET.md`
- Clocks, Combat, Heat & Economy: `studio/style_sheet/GAMEPLAY_BALANCE_SHEET.md`

---

## 1. Hard Workspace & Repo Protections (Non-Negotiable)

1. **Never modify, move, or overwrite `CANOPY_GAME_PLAN.pdf`.**
2. **Keep `game/` clean:** Leave zero `_tmp_*` scripts/scenes in `game/` or `user://`, and keep `game/project.godot` pointed cleanly at `res://scenes/ui/main_menu.tscn` when finishing any task.
3. **Copyrighted raw references stay local:** Store any external reference stills/clips strictly inside gitignored `studio/style_reference/local_mood/` or `studio/raw/`—never commit third-party media or `>20 MB` binaries to GitHub (`SERVER-246/Canopy`).
4. **Regression gate:** Run the headless test suite via `.\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe` (`518+` assertions, `0` failed, `0` GDScript errors) after any `game/` code change.
5. **Currently Deferred Scope:** Do **not** expand Voice/Audio recording/DSP or rework the Training Facility Tutorial unless the user explicitly opens those sprints.

---

## 2. Locked Story & Tone Guardrails

- **True Seamless Open-World (`1.2 km × 1.2 km`):** Zero locked sector gates, zero loading screens, zero animated cutscenes.
- **Clause `#409-B` Replacement Canon:** KIA respawn deploys a fresh indebted replacement contractor (`#409-B`, ...) inheriting the `$5,000,000` debt ledger, Tent backup Bolt-Rifle (`5/10`) + Gauze, and `[RECOVERY PACK]`. Surviving primates drop active aggro into wary `Troop Paranoia` (never spawn-camp the Tent). Destroyed Tent / climax failure triggers **Ending 3 (*The Endless Cycle*)**.
- **Two-Layer Mystery (Strict Spoiler Gate):**
  - *Sectors 1–4 (`log_01`–`log_05`):* Subtle anomalies only (peaceful distant apes gaslit by `Voice` as *"Stage-2 Strain-09"*, rare-earth mining charter clause, `#408` audio warning). **Never** reveal *"zero viral load / no virus"* explicitly in Sectors 1–4.
  - *Act III Sanctuary Heartland Caves (`log_06` + Dead Alpha + Sample Extractor):* **Gated strictly to Act III (`tier4_arsenal_unlocked`).** Reveals **Dr. M. Sato's signed PCR dossier + ID photo (`0.00% VIRAL LOAD — NO STRAIN-09`)** and the neurotoxin Sample Extractor *during* Protocol Clean Sweep—too late to undo your kills.
- **Titan-Fall Moral Inversion:** Killing **Sample #10 (Eastern Mountain Gorilla Titan)** shatters the island's hope. Sanctuary Cave apes switch to helpless fleeing, crouching, gauze-clutching, and mother-shielding-infant states while the HUD flips to **`POPULATION ERADICATION %`**.
- **Ending 1 Slide 3:** Keep poisoning strictly a **subtle visual implication** (spilled drink, gloved figure exiting, TV news broadcast blaming a rogue ex-soldier)—never state poisoning explicitly in narration.

---

## 3. Visual & Animation Guardrails (*Crysis 2/3 Remastered × K-Pop Demon Hunters*)

- **`60 / 30 / 10` Color Discipline & Shadow Floor:**
  - `60%` Damp Slate `#1E262A` / Moss Charcoal `#1C261E` / Wet Basalt `#24282C` (**never crush playable shadow ground below `#101417`**).
  - `30%` Translucent Foliage `#76A844` / Canopy Olive `#3B5434` / Oxidized Rust `#7D4A32` / Misty Sage-Slate `#7E8F94`.
  - `10%` Sun Shaft `#F2C97D` / Visor Cyan `#4ADBC8` / Threat Amber `#E59A2B` / Hazard Red `#C8332B` / Sanctuary Warm Rim `#E8A856`.
- **4-Layer Living Jungle & `+40m` Canopy:**
  1. Triplanar terrain + **carved wet-mud footpaths** (`roughness 0.18–0.32` wet vs `0.85` dry) + mud footprints / blood / hacked bamboo stumps.
  2. Basalt cliff-strata caps, strangler-fig root arches, and mossy boulders hiding `10m` heightmap seams, plus **4 Overgrown Brutalist Landmarks** (Collapsed Marsh Viaduct/Dam, Rusted Containment Watchtower, Concrete Cave Tunnel Mouths, Shattered Caldera Geo-Dome/Vents).
  3. **Eye-Level Tall Grass (`1.4m–2.0m`):** Submerges crouched/sliding camera, root-AO-to-translucent-tip gradient, world-space **traveling wind-gust waves**, and **entity stalking wakes** (`entity_wakes[8]` so stalking apes visibly part stalks + gunshot/blast flattening).
  4. **Overhead `+40m` Canopy Highways:** Buttress trunks + horizontal boughs aligned to `AStar3D` links + **branch-landing crown shudder & falling leaf showers**.
- **Light, Water, Night & Air Physics:**
  - View-angle leaf `BACKLIGHT` sun transmission vs waxy sky-specular top coat; **moving dappled canopy leaf-shadows** across ground *and* FPS weapon; `~0.5s` cave-to-sun **auto-exposure adaptation**; dark-vine foreground framing bright misty apertures + warm amber interior floor bounce.
  - **Zone-tinted subtle Fresnel primate rim** (`0.18–0.32`, warm amber in sun/Sanctuary, cool cyan-slate in marsh/caves) for silhouette separation—**never** arcade outlines.
  - **Murky Water & 3-Band Ruin Weathering:** Beer's-Law depth fade (`0–20cm` clear -> `>60cm` opaque murky teal-brown), shoreline duckweed/scum, rain & wading concentric ripples, and vertical **glossy soaked waterline -> velvety moss -> dry chalky concrete** on ruins.
  - **Living Air & 5-Moon Night:** Sun-shaft pollen/dust motes, post-rain ground steam, falling leaves, Sector 5 ash, soft angled rain streaks, volumetric flashlight cones, Forward Camp fragile lightboat, and **light-gated tapetum eye-glint** (only inside active flashlight/flare/floodlight falloff—never self-glowing in unlit dark).
- **Viewmodel, Ballistics & Visor HUD:**
  - Highest micro-specular fidelity on first-person hands/weapons (coupled to canopy dapple + rain wetness); bullets through brush spawn shredded leaf bursts + stalk jitter.
  - Minimal 4-corner peripheral visor brackets shifting **Cyan -> Amber -> Crimson**, clean `[B]` rangefinder, cold-indigo/warm-core Act III Thermal (`thermal_mask = 0.0` for mud-coated Tapanuli), bold 2D corporate decals on props, zero overlapping `[M]` map labels.
- **Tactile Stylized-PBR Midway & Solid-vs-Soft Jolt Physics Contract:**
  - Use the **8 shared CC0 1K Poly Haven PBR sets** (`game/assets/textures/pbr/`) + **`ALPHA_SCISSOR` botanical leaf/fern/grass/vine cutouts** (`game/assets/textures/botanical/`, casting real leaf-shaped shadows) + **welded Blender `4.5 LTS` `.glb` modular meshes** (`studio/tools/generate_lookdev_glb_kit.py` -> `game/assets/models/`)—never stitch raw `BoxMesh`/`SphereMesh` blocks for hero trees, ruins, weapons, or the **catenary-draped walkable cloth Tent**.
  - Keep `0m–34m` razor-sharp via **`FOG_MODE_DEPTH` (`fog_depth_begin >= 30m` in daylight) + `SSIL` + `SSAO` + `ReflectionProbe`** (zero milky near-camera fog wash).
  - Enforce `StaticBody3D` colliders (`>= 0.35m` wall thickness) on all terrain, cliff-strata ledges, boulders, ruins, tree trunks, and closed Tent sidewalls (keeping Tent entrance walkable), while ground primates use `CharacterBody3D` + downward physics-trimesh raycast clamping (zero wall or terrain clipping).
- **Strictly BANNED (`[CUT]`):** Hardware RT micro-reflections, CPU per-blade grass physics, motion blur, heavy explosion bloom, anamorphic flare spam, noisy alpha hair cards, unlit glowing eyes, lollipop sphere trees, or rigid board-box tents.
- **Tier 2/3 Pre-Rigging Gate:** Before replacing `ProceduralPrimateRig` with the **4 shared chunky sculpted planar `.glb` primate rigs**, run frame-sheet studies on **1 official *K-Pop Demon Hunters* fast fight clip** AND ***Crysis 2/3* Ceph Stalker/Grunt animalistic locomotion**.

---

## 4. Gameplay, Balance & Economy Guardrails

- **Unified Clock:** `24 min` (`1,440s`) full cycle (`1,080s` Dawn/Day/Dusk + `360s` Night); `ALPHA_REPLACEMENT_EXPIRY_SEC = 1,440.0s`; `CampGenerator.MAX_FUEL_SEC = 1,080.0s` (`18m` = `0.75` cycle).
- **`PrimateHurtbox` Zones:** Head `3.5x`, Torso/Limb `1.0x`, Rear `1.45x`, Gorilla Sagittal Crest `0.30x` when `armor_pierce < 0.32`.
- **KIA Signal Order:** `IslandBlackboard.on_new_mercenary_respawn()` MUST run **before** `EventBus.player_respawned` emits.
- **Heat Matrix Split:** Firing `<= 40m` from active Forward Camp *while hostiles threaten camp (`<= 55m`)* feeds fast-decaying `camp_defense_heat` (zero `island_hunting_heat` spike, zero weapon-learning pollution). Unprovoked porch-sniping outward feeds `island_hunting_heat` normally.
- **Zero UI Adaptation Pop-Ups:** Telegraph AI learning strictly via physical world cues + sparse `Voice` radio micro-taunts.
- **Locked Economy & Dynamic Corporate Surge (`CHARGED TO CONTRACT #409 LEDGER`):**
  - Start `$200` · Standard kill `$40` (Act I) / `$30` (Act II+) · Alpha `$450` (`#01–08`) / `$600` (`#09–10`) · Sterilize `$25` · Intel `$40` · Anomaly `$15` · Research `$75` · Clean Sector `$200` · Consumables/Ammo `+15–25%` scarcity bump.
  - Camp Drop `+0%` · Near-Player Field Drop **`+5%` (Act I) -> `+12%` (Act II high heat) -> `+20%` (Night / Sample 9 Siege)** · Act III Clean Sweep Tier-4 Drop **`$0` (free gift)**.
