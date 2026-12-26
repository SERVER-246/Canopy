# CANOPY — Authoritative Visual & Animation Style Sheet

**North Star:** ***Crysis 2 & 3 Remastered*** *(Post-Human Overgrown Rainforest + Brutalist Concrete Decay + Living Tall-Grass/Light/Water Physics)* fused with ***K-Pop Demon Hunters*** *(Expressive Stepped Key-Pose Animation + Zone-Tinted Fresnel Rim Separation + Chunky Readable Volumes + Bold 2D Diegetic Prop Graphics)*.  
**Target Engine:** **Godot 4.7.2 (Standard / GDScript) · Forward+ · Built-in Jolt Physics**.

---

## 1. Macro Color Hierarchy (`60 / 30 / 10` Rule)

| Share | Role | Locked Hex Swatches | Rules & Guardrails |
| :--- | :--- | :--- | :--- |
| **60%** | **Environment Base & Deep Shadow** | Damp Slate `#1E262A` · Moss Charcoal `#1C261E` · Wet Basalt `#24282C` · Cavern Indigo `#131828` | **Anti-Black-Crush Floor:** Playable shadowed terrain/foliage must never crush below `#101417` during gameplay (prevents *Crysis 3* RTX pure-black dead zones). |
| **30%** | **Foliage Midtones, Rust & Valley Mist** | Translucent Tip `#76A844` · Canopy Olive `#3B5434` · Oxidized Rust `#7D4A32` · Misty Sage-Slate `#7E8F94` | Separates foreground cover from midground landmarks and distant ridges. |
| **10%** | **Focal Light, Rim, Hazard Props & Visor** | Sun Shaft `#F2C97D` · Visor Cyan `#4ADBC8` · Threat Amber `#E59A2B` · Alert/Hazard Red `#C8332B` · Sanctuary Rim `#E8A856` | Reserved strictly for volumetric sunbeams, subtle Fresnel rim separation, red jerrycans/warning signs, camp tubes/lamps, and peripheral visor state ticks. |

### Per-Biome Atmospheric Matrix (`1.2 km × 1.2 km` Seamless Island)

| Biome | Dominant Palette | Key Light / Fog Signature | Iconic *Crysis 2/3* Brutalist Landmark |
| :--- | :--- | :--- | :--- |
| **S1 Coastal Bamboo** | Deep emerald, wet mud-brown, bleached sand, rust | Bright dappled canopy shafts, humid sea haze (`fog ~0.0022`) | Overgrown Aethelgard Survey Bunker & Quarantine Pier |
| **S2 Marsh Ruins** | Murky teal-olive, wet slate concrete, moss-amber | Specular water sheen, mist pockets (`fog ~0.0072`) | **Collapsed Concrete Research Viaduct/Dam** + **Rusted Steel Containment Watchtower** |
| **S3 Jungle & Caves** | Charcoal-green, wet limestone, cold cyan-indigo | Tight canopy shadow + harsh flashlight bounce (`fog ~0.0110`) | **Ribbed Brutalist Concrete Tunnel Mouths** swallowed by banyan roots |
| **S4 Highland Crags** | Cool slate-blue, weathered iron, highland sage | Swirling ravine mist, dramatic ridge shafts (`fog ~0.0175`) | Highland Ravine Suspension Anchors & Cliff Relay Pylons |
| **S5 Volcanic Caldera** | Obsidian black, sulfur amber, bruised cold violet | `<10m` freezing sulfur fog (`fog ~0.048`) -> single warm ceiling sunshaft in Sanctuary Cave | **Shattered Geo-Survey Dome & Geothermal Vent Chimneys** |

---

## 2. The 4-Layer *Crysis 3* Flora Stack & Living Tall-Grass Physics

1. **Layer 1 — Ground Floor & Carved Wet-Mud Trails:**
   - World-space triplanar mud/leaf-litter/moss/basalt shader.
   - **Curved wet-mud tactical footpaths** connect `[C1] -> [C5]` and landmarks for organic zero-map navigation (`roughness 0.18–0.32` in wet ruts/puddles vs `0.85` dry soil), while off-trail jungle packs into dense bamboo/fern walls (machete-cuttable for flank shortcuts, leaving pale hacked stumps that spike patrol paranoia).
   - **Physical Tracking Cues:** Wet mud footprints, fern blood droplets, and scarred Alpha bark.
2. **Layer 2 — Seam-Hiding Ground Anchors (`10m` Grid Dressing):**
   - Keep the fast `120 × 120` (`10m` cell) heightmap core, **hiding faceted slopes** along marsh banks, ravine walls, and cave mouths with modular **sculpted basalt cliff-strata caps, gnarled strangler-fig root arches, mossy boulders, and twisted rebar slabs**.
3. **Layer 3 — Eye-Level Tall Grass, Reeds & Shoots (`1.4m–2.0m` Hunting Medium):**
   - **Crouch Submersion:** Crouching (`1.12m`) or sliding (`0.88m`) submerges the camera *inside* `1.4–2.0m` stalks—peering through parting blades inches from the lens.
   - **Root-to-Tip Gradient:** Dark AO roots (`#121F14`) -> rich emerald mid-blade -> luminous chartreuse-emerald tips (`#76A844`).
   - **Two-Frequency Traveling Gust Waves:** World-space directional noise sweeps visible gust bands across the field (paired with fine tip flutter) so players distinguish natural wind rhythm from animal motion.
   - **Entity Stalking Wakes & Shockwaves (`uniform vec4 entity_wakes[8]`):** Active nearby primates + player physically part and shudder a directional wake trail through tall grass (*you see stalks parting before you see the Chimp!*), plus radial flattening impulses from gunshots, grenades, and Supply Pod impacts.
4. **Layer 4 — Overhead `+40m` Canopy Highways (*CANOPY*'s Namesake):**
   - Flared buttress roots -> moss-sided bark trunks -> **thick horizontal bough bridges (`12m–35m` high)** visually aligned with `AStar3D` arboreal travel links so looking up reveals Gibbon/Orangutan routes.
   - **Branch-Landing Crown Shudder & Leaf-Drop Tells:** When an arboreal ape lands on or leaps from a crown, vertex impulse jitters the branch and spawns a brief falling shower of detached leaves/twigs.

---

## 3. Light Transport, Water, Night/Lunar Optics & Living Air

- **Sun-Angle Leaf Scattering vs. Waxy Top-Coat:** Looking *toward* the sun ignites thin leaves/reeds with fiery lime-gold transmitted glow (`BACKLIGHT * pow(max(dot(VIEW, -SUN_DIR), 0.0), 3.0)`); looking *away* from the sun shows deep waxy emerald with crisp sky-tinted specular glints.
- **Moving Dappled Canopy Shadows:** Swaying world-space canopy-dapple shadow projection shifts shimmering leaf-light patches across mud, concrete ruins, **and the first-person weapon/hands**.
- **Portal Eye Adaptation (`~0.5s`):** Controlled `CameraAttributesPractical` auto-exposure bloom when exiting dark caves/ruins into bright jungle (and brief shadow weight entering caves).
- **Dark-Frame -> Bright-Aperture & Warm Interior Bounce:** Frame misty arches/clearings through dark overhanging vines or broken concrete doorways; place one warm amber floor bounce inside cold slate caves/ruins.
- **Zone-Tinted Subtle Fresnel Rim (*Crysis 3 × KPDH*):** Primate shader applies subtle Fresnel rim (`pow(1.0 - dot(NORMAL, VIEW), 3.5)`, intensity `0.18–0.32`) tinted by local biome/time light (warm amber in sun/Sanctuary, cool misty cyan-slate in marsh/caves)—readable silhouettes with **zero** cartoon outlines.
- **Murky Swamp Water & 3-Band Capillary Weathering:**
  - **Beer's-Law Depth Absorption:** Clear amber-olive at `0–20cm` edges (pebbles/roots visible) -> opaque murky teal-brown past `60cm`.
  - **Shoreline Scum & Wakes:** Floating duckweed/algae/fallen-leaf edge breakup + concentric normal ripples from rain, player wading, and wading Bonobos/Orangutans.
  - **3-Zone Vertical Ruin Weathering:** `brutalist_ruin.gdshader` blends **(1) dark glossy capillary soaked waterline (`0–0.4m`)** -> **(2) matte velvety green moss (`dot(NORMAL, UP)`)** -> **(3) dry chalky concrete/rust**.
- **Living Air Volume:** Sun-shaft-only drifting pollen/dust motes, post-rain rising ground steam wisps, single falling canopy leaves, marsh gnats, and Sector 5 sulfur ash/embers. Also replace rigid white rain sticks with soft camera-angled motion streaks + ground splash rings.
- **Night, 5 Moon Phases, Flashlights & Fragile Camp Lightboat:**
  - `FULL_SILVER_MOON` (`#7A94B8` silver wet-leaf glints), `NEW_BLACKOUT_MOON` (`#101417` ambient floor), `BLOOD_ECLIPSE_MOON` (`#8C261E` crimson mist/rim).
  - Humid volumetric flashlight cone catching dust/rain + sharp stalk shadows; crimson specular flare pools; blackened foliage + white smoke under White Phosphorus.
  - **Light-Gated Tapetum Eye-Glint:** Brief (`0.5–1.5s`) subtle amber-green eye reflection **only** when a primate faces you inside active flashlight/flare/floodlight falloff (never self-glowing in unlit darkness).
  - **Forward Camp Lightboat:** Warm flickering generator lamps + cool cyan Cryo-Cooler vial glow inside olive canvas surrounded by dark swaying trees.

---

## 4. Viewmodel, Ballistics, Optics & Diegetic Visor HUD

- **World-Coupled Hero Viewmodel:** Highest micro-specular/normal fidelity lives on first-person hands, rifle metal, and Sample Extractor—receiving canopy dapple shadows, `weather_wetness` rain gloss/beading, and marsh-wading sleeve dampening.
- **Ballistic Flora Physicality:** Shots passing through bamboo/ferns spawn detached shredded-leaf bursts + stalk impulse shudder alongside material-true mud/bark/water/concrete impact plumes.
- **Optics:** Clean *Crysis* rangefinder on `[B]` Binoculars; Act III Thermal (`#0E1528` cold indigo world vs warm core-to-limb heat gradient; `thermal_mask = 0.0` hides mud-coated Tapanuli; huddled Sanctuary mothers + infants glow as one fragile warm ember).
- **Minimal Peripheral Visor & Map Discipline:** 4 subtle corner brackets + clean telemetry shifting **Cyan (`#4ADBC8`) -> Amber (`#E59A2B`) -> Crimson (`#C8332B`)**; zero thick corner boxes or noisy hex meshes; zero overlapping labels on `[M]` Satellite Map.
- **Diegetic 2D Prop Branding:** Bold high-contrast Aethelgard hazard/quarantine/ledger decals on crates, jerrycans, dossiers, and gauze packets.

---

## 5. Strict `[CUT / BANNED]` List

- Hardware ray-traced micro-reflections or per-blade CPU grass physics (use SSR/`ReflectionProbe` + GPU vertex wakes).
- Motion blur, heavy explosion bloom washout, or horizontal anamorphic lens flare spam.
- Fine noisy alpha hair/fur cards (use chunky sculpted volumes with stylized roughness breakup).
- Unlit glowing eyes, HUD enemy outlines, or arcade adaptation pop-ups.

---

## 6. Locked Asset & Physics Pipeline ("Tactile Stylized-PBR Midway")

1. **8 Shared CC0 1K Scanned PBR Sets (`game/assets/textures/pbr/`):**
   - `mud` (`brown_mud_02`), `litter` (`forest_leaves_02`), `bark` (`bark_willow_02`), `concrete` (`chipped_concrete`), `rust` (`rusty_metal_02`), `basalt` (`rock_face_03`), `canvas` (`rough_linen`), `gunmetal` (`metal_plate_02`) — mapped via world-space triplanar/UV weathering shaders (**zero custom per-building UV painting debt**).
2. **`ALPHA_SCISSOR` Botanical Cutout Atlases (`game/assets/textures/botanical/`):**
   - `canopy_branch_cluster`, `tropical_fern_frond`, `tall_grass_reed_tuft`, and `hanging_liana_vine` (`1024×1024` RGBA + tangent normal maps, `ALPHA_SCISSOR_THRESHOLD = 0.38–0.42`) casting **true razor-sharp leaf-shaped dappled shadows**.
3. **Continuous Welded Blender `4.5 LTS` `.glb` Kit (`studio/tools/generate_lookdev_glb_kit.py` -> `game/assets/models/`):**
   - Never stitch raw engine `BoxMesh`/`SphereMesh` blocks for hero structures or trees. Use welded `.glb` meshes (seamless 5-fin buttress roots -> boughs, beveled fractured viaduct piers/girders, boolean-carved `0.48m`-thick concrete rooms, catenary-draped thin cloth Tent over tubular poles with open walkable entrance + wind/player-brush cloth flex, planar-faceted basalt boulders, and high-craft `.glb` first-person weapons/gloves).
4. **Depth-Delayed Fog & Crisp `0m–34m` Contrast:**
   - Use `Environment.FOG_MODE_DEPTH` (`fog_depth_begin = 34m` in daylight) + `SSIL` + `SSAO` + `ReflectionProbe` so `0m–34m` stays razor-sharp without milky foreground haze.
5. **100% Solid-vs-Soft Jolt Physics Contract:**
   - **Solid (`StaticBody3D` Layer 1, thickness `>= 0.35m`):** Terrain trimesh, all ruin walls/piers/cliff-strata caps/boulders, tree trunks, `Generator`, `Cryo-Cooler`, and closed Tent sidewalls/rear gable (front Tent doorway stays open and walkable).
   - **Walk-Through + Physical Bend (`entity_wakes`):** Tall grass, fern rosettes, hanging liana vines, open tent entrance flaps.
   - **Primate Trimesh Grounding:** Ground primates move as `CharacterBody3D` (`move_and_slide()`) with multi-ray obstacle steering and **downward physics-trimesh raycast clamping** (eliminating `10m` triangle vs smooth-math height mismatches).

---

## 7. Staged Production Roadmap: Tier 1 -> Tier 2/3 Gate

1. **Stage 1A-v2 (Completed) — `50m × 50m` Tactile Stylized-PBR Look-Dev Corner:** Proven with Blender `4.5.10 LTS`, 8 CC0 PBR sets, 4 `ALPHA_SCISSOR` botanical cutouts, 7 `.glb` assets, walkable draped-cloth Tent, and Jolt `CharacterBody3D` player/primates.
2. **Stage 1B (Next) — Full `1.2 km × 1.2 km` Island Rollout & Simulation Suite:** Roll verified Stage 1A-v2 PBR shaders, `.glb` modular landmarks/trees/tent/boulders, wet-mud trails, and Jolt trimesh-raycast grounding across all 5 biomes (`5` Golden Frame biome screenshots + 60 FPS Forward+ check).
3. **Stage 2/3 Pre-Rigging Gate (Before Blender Character Sculpting/Rigging):**
   - Pull **1 official *K-Pop Demon Hunters* fast fight/action clip** (`ffmpeg` frame sheet) to lock stepped attack timing (`anticipation -> snap -> on-twos hold`) vs soft empathetic Sanctuary idle poses.
   - Pull **frame-wise behavior & locomotion studies of *Crysis 2 / Crysis 3* Ceph Aliens (Stalkers & Grunts)** to capture animalistic weight shifts, erratic tall-grass flanking darts, crouched pounces, and vertical perch leaps across the **4 shared chunky sculpted planar `.glb` primate rigs**.
