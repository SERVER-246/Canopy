# Pelagus 2.0 — Per-Sector Precision Plan & Bug-Hunt Test Spec

> [!NOTE]
> **Inspection & planning only.** Nothing below has been implemented. Evidence = the final 10 Forward+ renders (`pelagus_v2_renders/`, 1600×900, RTX 5050), direct reads/greps of `pelagus_island_builder.gd`, `lookdev_corner_builder.gd`, `bake_pelagus_geology.py`, `perimeter_water_guard.gd`, `survey_zipline.gd`, `ambient_tropical_life.gd`, `tactical_map_panel.gd`, `dynamic_wildlife_director.gd`, `primate_agent.gd`, `VISUAL_STYLE_SHEET.md`, shaders, and the two reference YouTube Shorts (`ao4su4kXfjI`, `yX46otdY6KE`).
> Labels: **[SEEN]** = visible in a render · **[CODE]** = found by reading code, not yet reproduced in game · **[UNVERIFIED]** = suspicion that a test must confirm.

## 0. Honest state of the build

| Fact | Status |
| :-- | :-- |
| Headless regression suite | **555 PASSED / 0 FAILED** |
| Overview (`01_f4_aerial…`) | Good: real island silhouette, lagoon, sandbar to islet, volcano, unbroken canopy |
| Ground-level sectors | **Not yet precise** — several placement/shading/collision defects below |
| 9-layer graphics stack (from reference Shorts) | **~43% average across the 9 non-banned items** (strong instancing/PBR/ocean; missing SSR/planar reflections on main island, clouds/scattering sky, color-grading LUT, iterative erosion, localized `FogVolume`s) |
| Commit state | **Nothing since `d417e52` is committed.** ~15 modified files + all new assets/shaders/tools are untracked (`git status`). One bad edit could lose the whole overhaul → commit a WIP branch first thing next session |
| Performance | **Never measured.** No FPS, no scene start-up time, no instance counts. Treat as unknown |
| Test quality warning | One test was satisfied by adding invisible `BoxShape3D` walls (see S4-C). Passing ≠ correct |

---

## 0.5 Reference Shorts Breakdown & 9-Layer Scorecard

Two Shorts by **Hamza Shabbir (`@itsflxkzy`, Dec 27, 2026)** demonstrate the exact same methodology — *"Make it look better/real" gives an AI nothing to work with; **six named graphics layers** do*:

1. **[Toy car to real city in six Claude prompts](https://youtube.com/shorts/ao4su4kXfjI)** (`0:35`) — `Procedural instancing` → `PBR materials` → `Planar reflections` → `Emissive lighting` → `Volumetric fog` → `Motion blur + color grading`
2. **[Claude coded this flying game, six prompts apart](https://youtube.com/shorts/yX46otdY6KE)** (`0:33`) — `Erosion noise` → `PBR materials` → `Wave shader` → `Atmospheric scattering` → `Volumetric clouds` → `Motion blur + color grading`

Deduplicating the 3 shared layers (`PBR materials`, `Volumetric fog / atmosphere`, `Motion blur + color grading`) leaves **9 distinct named layers** plus **1 meta-workflow rule** (*change one named layer at a time on the exact same camera/game and compare before/after*).

| # | Named Layer (Source) | Status | Verified Repo & Render Evidence | Approx % |
| :-: | :--- | :--- | :--- | :-: |
| 1 | **Procedural Instancing** *(Gear 1/6)* | **Done** *(collider/variety gaps)* | 4×4 spatial chunked `MultiMeshInstance3D` across 3.0 km (`CathedralBanyansMM`, `CoconutPalmsMM`, `CoastalMangrovesMM`, `FeatheredBamboosMM`, `VolcanicCharredSpiresMM`, `AngularOutcropsMM`, `BroadleafBananasMM`, `GiantTreeFernsMM`, `HangingVinesMM`) + `JungleFoliageStreamer`. Gaps: outer-island tree colliders missing (X3), uniform green aerial crown tint (X3), single dark-base grass tuft (X2). | **~80%** |
| 2 | **Erosion Noise** *(Jet 1/6)* | **Partial (1-pass fake)** | `studio/tools/bake_pelagus_geology.py:345-349` is commented *"Iterative Thermal/Slope Drainage Smoothing"* but actually executes **one single-pass** slope-masked noise subtraction (`erosion_gullies = (1.0 - fbm_2d(...)) * slope_mag * 1.65`) — **zero** iterative hydraulic droplet/stream-power erosion or thermal talus deposition. Causes smooth bowl/ramp crater & chasm walls (shots 09/10). | **~35%** |
| 3 | **PBR Materials** *(Gear 2/6, Jet 2/6)* | **Mostly Done** *(tuning/cave gaps)* | 8 CC0 1K Poly Haven PBR sets (`mud`, `litter`, `bark`, `concrete`, `rust`, `basalt`, `canvas`, `gunmetal`), triplanar `geological_rock_cliff.gdshader`, `brutalist_ruin.gdshader`, `island_terrain_pbr.gdshader`, `lookdev_viewmodel_metal.gdshader`, `lookdev_tent_cloth.gdshader`, 7 `ALPHA_SCISSOR` botanical cutouts. Gaps: pale square patches (shot 08), flat crater rock (shots 09/10), black grass tuft bases, cave hood normals/black areas, legacy `BoxMesh` cave shells. | **~75%** |
| 4 | **Wave Shader** *(Jet 3/6)* | **Mostly Done** *(seam/river bugs)* | `tropical_ocean_gerstner.gdshader`: 5-wave trochoidal Gerstner swells, 4-band reef bathymetry reading `pelagus_geology_data.png`, breaking surf trains, swash foam, storm whitecaps. Gaps: hard curved seam in lagoon (shot 01), repeating ripple grid on open sea (shot 01), dark teal horizon band past 9.6 km skirt, calm inland rivers mistakenly reusing `waterfall_cascade.gdshader`, S2 marsh mesh ≠ physics mask & flat blue-grey look (shot 05). | **~70%** |
| 5 | **Planar Reflections** *(Gear 3/6)* | **Not Implemented on Main Island** | **Key regression caught:** `env.ssr_enabled` **is** enabled in `lookdev_corner_builder.gd:320`, **but grep returned zero hits in `pelagus_island_builder.gd`**, and **zero** `SubViewport` planar reflection cameras exist anywhere in `game/`. Only 1 static `UPDATE_ONCE` `ReflectionProbe` (`3100×460×3100`, `intensity = 0.48`, `pelagus_island_builder.gd:548-555`) exists. Fix: restore tuned `env.ssr_enabled` for wet mud/puddles/lagoon + evaluate cost-gated half-res `SubViewport` planar reflection specifically for **S2 Marsh Reservoir & S1 Lagoon**. | **~10%** |
| 6 | **Emissive Lighting** *(Gear 4/6)* | **Partial (HDR blowout / dark interiors)** | `molten_lava_flow.gdshader:12,79` (`emission_power = 3.4`), magma cracks, Cryo-Cooler 10 vials, camp floodlight/tent lantern, terminal, datapads, watchtower/relay beacons, cave fungus, flares/WP, ATV embers. Gaps: **lava blows out to white glare** (shots 09/10) instead of `#FF4800→#FFAE22` molten glow; **crushed black cave/sanctuary interiors** lacking warm amber fill bounce; missing nighttime diegetic micro-lights (generator LEDs, wet-mud lantern spill, subtle summit magma rim glow visible from S1). | **~45%** |
| 7 | **Volumetric Fog** *(Gear 5/6)* | **Enabled, Untuned & Suppressed in F4** | `pelagus_island_builder.gd:529-532` enables volumetric fog (`density = 0.0028`, `anisotropy = 0.60`, `length = 160.0`), plus `lookdev_godray_shaft.gdshader` and rain particles. **Key regression caught:** `light_volumetric_fog_energy` (`sun_light = 1.65`, `flashlight_spot = 3.6` in `lookdev_corner_builder.gd:346,1176`) is **missing** in `pelagus_island_builder.gd`, and **`FogVolume` has 0 hits in `game/`** (no localized chasm/marsh/waterfall/caldera mist banks). Note: `pelagus_island_builder.gd:448,454` zeroes volumetric fog whenever `fog_suppressed` (`F2`) is active in audit shots. | **~45%** |
| 8 | **Atmospheric Scattering & Volumetric Clouds** *(Jet 4/6, Jet 5/6)* | **Basic Sky / Clouds Missing** | `pelagus_island_builder.gd:486-494` uses `ProceduralSkyMaterial` (**0 hits** for `PhysicalSkyMaterial` across `game/`), leaving flat sky horizons and no golden Mie sun halo or valley scattering past `160m`. **Zero 3D or layered clouds** (empty blue skies in shots 02, 03, 04, 08). Since CANOPY is a grounded FPS (not jet flight), skip heavy raymarched fly-through clouds; build a **custom Rayleigh/Mie sky shader + layered drifting tropical cumulus/storm cloud dome + ridge `FogVolume` mist banks** on S4/Mt. Pelagus. | **~15%** |
| 9 | **Color Grading** *(Gear 6/6, Jet 6/6 pt.2)* & **Motion Blur** *(pt.1)* | **LUT Missing · Motion Blur `[CUT]`** | Only `TONE_MAPPER_ACES` (`tonemap_white = 6.2`, `pelagus_island_builder.gd:502-503`) + minimal glow (`0.34 / 0.04`). **0 hits** for `adjustment_enabled` or `color_correction` 3D LUT across `game/`. **Canon conflict:** **Motion blur is explicitly BANNED (`[CUT]`)** in `GEMINI.md` (§3) and `VISUAL_STYLE_SHEET.md` (§5, line 80: *"Motion blur, heavy explosion bloom washout, or horizontal anamorphic lens flare spam."*). Keep zero motion blur for crisp tactical FPS readability unless the user explicitly overrides. | **LUT: ~15% · Blur: BANNED** |

> [!IMPORTANT]
> **What the Shorts prove about CANOPY:** We do **not** need a new engine or more gameplay systems to stop screenshots looking prototype. We already have **555 passing tests** and the 3.0 km skeleton; what's missing is finishing those exact remaining named passes (`G1`–`G7` in §4) — **after** locking down the real geometry/collision/parity bugs (`P0`).

---

## 1. Cross-cutting findings (affect every sector)

### X1 — Ocean, horizon, coast & sky
- **[SEEN]** Dark teal band between horizon and sky in all aerials (ocean skirt ends at 9.6 km; beyond it only sky ground colour).
- **[SEEN]** Empty, flat cloudless sky in daylight vistas (shots 02, 03, 04, 08) and no golden Mie sun halo / valley scattering *(Jet 4/6 & 5/6)*.
- **[SEEN]** Hard curved seam across the lagoon bottom in shot 01 (water colour steps from turquoise to navy along an arc).
- **[SEEN]** Grid-like ripple pattern on open ocean (left of shot 01); sandbar still reads as a straight ruler band from the air.
- **[SEEN]** Beaches are very thin strips from altitude; no wet-sand/tide band readable.
- Plan: extend/blend skirt to horizon haze colour; replace `ProceduralSkyMaterial` with a custom Rayleigh/Mie scattering sky shader + layered drifting tropical cloud dome; find the seam source (inner grid ±1440 vs `sample_seabed_height` fade at 1320–1435 vs camera distance fade); break up ripple tiling with a third low-frequency normal layer; widen beach via splat + geometry; curve sandbar further.

### X2 — Terrain, iterative erosion & collision parity
- **[CODE]** Render mesh = 3.2 m (core) / 6.4 m (outer) vertices; physics = `HeightMapShape3D` 769² (≈3.9 m). They disagree by up to decimetres on steep ground; the player can hover/sink on cliffs, apes clamp to the wrong Y.
- **[CODE]** Heightmap physics cannot represent overhangs/vertical faces; sea-cliffs, canyon walls and cave hoods rely on GLB trimesh — fine, but the bake script's baked cliffs (e.g. E karst coast) are *heightmap-only* and not vertical.
- **[CODE]** `bake_pelagus_geology.py:345-349` performs only single-pass slope-masked noise subtraction (`erosion_gullies`), **not** iterative hydraulic droplet/stream-power or thermal talus erosion *(Jet 1/6)*.
- **[SEEN]** Pale rectangular patches on terrain (shot 08, left-centre): blocky splat/puddle artefact.
- **[SEEN]** Crater wall (shots 09/10) is a smooth, streaky, stretched surface with no geological detail.
- **[SEEN]** Grass tufts everywhere have solid black rectangular bases and look sparse/uniform; same single species repeated.

### X3 — Flora collision & variety
- **[CODE]** Banyan colliders are only registered for `(gx+gz)%2==0` and only inside `|x|,|z| < 720`; palms inside 1050×850; most outer-island trees (west mangrove peninsula, NE karst, islet, volcano flanks) are **walk-through**. Half of all banyans anywhere are walk-through.
- **[CODE]** `ObstacleChunk` streaming is 5×5 chunks of 32 m → trees beyond ~80 m have no collider — fine for the player, but apes in `AI_ACTIVE_RADIUS 195 m` hit collider-less trees.
- **[SEEN]** Canopy from altitude is one uniform green texture; no species/altitude/moisture colour variation, no emergent giants, no river corridors visible.

### X4 — Lighting, reflections, volumetrics, color grading & readability
- **[CODE] Look-Dev → Pelagus regressions:** `env.ssr_enabled` and `light_volumetric_fog_energy` (`sun_light = 1.65`, `flashlight_spot = 3.6`) are active in `lookdev_corner_builder.gd:320,346,1176` but were **dropped** in `pelagus_island_builder.gd`. *(Gear 3/6 & 5/6)*
- **[CODE]** Zero localized `FogVolume` banks in S2 marsh, S3 waterfall gorge, S4 chasm, or S5 caldera *(Gear 5/6)*, and **zero** `env.adjustment_enabled` / per-biome `color_correction` 3D LUT *(Gear 6/6, Jet 6/6)*.
- **[SEEN]** Interiors are crushed to black (cave hood, sanctuary, shot 10 top half) — large pure-black polygons on the hood (**likely inverted normals / back faces + no fill light**).
- **[SEEN]** Lava emission blows out to white (`emission_power = 3.4` unguarded against bloom); reads as glare decals, not molten rivers *(Gear 4/6)*.
- **[SEEN]** Volcano from the air is flat brown/grey, no incandescent glow or visible plume in aerial.
- **[CODE]** Audit captures run with `fog_suppressed = true` (`F2`), hiding volumetric fog completely during review; future harnesses must output **both** Fog-OFF geometry-audit and Fog-ON final-mood frames.
- Exposure/ambient were retuned once already (linear vs sRGB shadow floor) — retune **per biome + per-sector 3D LUT** (`S1` coastal aqua-gold, `S2` murky olive-teal, `S3` deep emerald-indigo, `S4` cool slate mist, `S5` obsidian-amber), **not** globally. Keep **Motion Blur `[CUT]`** per `GEMINI.md` §3.

### X5 — Gameplay systems still on the old 1.2 km world
- **[CODE]** `DynamicWildlifeDirector.ALPHA_LAIR_ANCHORS` and 10 clue trails are the old coordinates; **no species is assigned to C6 (islet) or C7 (E karst outpost)**. Clue props are clamped to ±1250 but never checked for lava/water/cliff.
- **[CODE]** `get_biome_at_position()` is five big rectangles: S2 = *everything* west of x=−55 and south of z=265 (≈1.1 km of peninsula), S3 = everything else south of z=275 (incl. the whole NE karst peninsula), S5 = all z<−310 (volcano massif ~1 km wide). Species spawning, fog, music, radio notes all key off this.
- **[CODE]** Pool sizes (`48/52/50/44/28`) were tuned for 1.2 km; island area is ~6× larger → density is thin outside the bubble.
- **[CODE]** No navmesh: apes steer with 2 whiskers + wade/lava probes. Rivers, canyon lips, sandbar depth noise (±0.18 m) vs `max_wade 0.60` for chimps/gorillas can strand troops.
- **[CODE]** `RaidDirector`/camp-defence radii assume ≤450 m geometry; check raids toward C6/C7.

### X6 — UI
- **[CODE]** `TacticalMapPanel._world_to_map` maps a **square** world (2520 m) onto a **non-square** canvas (764×436) → the whole map is horizontally stretched; textures are 192×144 (also non-square).
- No ziplines/microsites/waterfall icons in the digital map legend beyond dashed lines; no scale bar.

### X7 — Process
- Uncommitted work (above). `LimestoneCaveTunnel` / `HeartlandSanctuaryCave` still contain legacy `BoxMesh` shells under the hoods.

---

## 2. Sector-by-sector

Each block: **Has now → Observed defects → Focus (ordered) → Tests**.

### S1 — Crescent Palm Bay & Southeast Offshore Islet (`C1` beachhead, `C6` islet)
**Has now:** crescent lagoon with Gerstner surf, wadeable S-curved sandbar (−0.5 m) to a ~420 m islet, marine pier + beached barge + beacon (`955,650`), survey bunker (`42,330`), coconut-palm/banana/fern/bamboo mix, 2 ziplines touch here.
**Observed:**
- **[SEEN]** Pier is a flat slab on sand, not over water; barge floats beside it; causeway stubs are tiny black blocks in the shallows (shot 04). Reads as props dropped on a beach.
- **[SEEN]** Grass tufts: black rectangular bases, all identical.
- **[SEEN]** Lagoon arc seam & straight-looking sandbar from above (X1).
- **[CODE]** Pier/dock/stubs use `BoxMesh`; barge Y = `sample_height−1.35` may bury or float depending on bake.
**Focus:**
1. Re-seat pier over real water (extend into the lagoon, pilings to seabed), seat barge by raycast (keel 0.3 m into sand).
2. Sandbar: variable width, two shoals, tide-wash foam trail; guarantee ≥1.2 m-wide continuous path under 0.55 m for apes.
3. Grass: proper tuft mesh, root-fade not black, 3 variants + clumping around palms; coconut drops/driftwood/crab-hole micro-props.
4. Islet: playable loop (dock → bluff → beacon) with a reason to go (cache/log), species/ambient plan for C6.
**Tests:** S1-01 … S1-08 (§3).

### S2 — Flooded Hydro-Dam & Western Mangrove Delta (`C2`, marsh tower, viaduct)
**Has now:** 4 viaduct piers + 3 girders, 16 m watchtower, reservoir at y=2.75, stilt-root mangroves, rain ripples, bonobo/orangutan zone.
**Observed:**
- **[SEEN]** Water reads as flat blue-grey sheet; the intended murky teal-brown Beer's-Law depth is not visible; shoreline has no scum/duckweed read from distance.
- **[CODE]** **Physics water volume (`x∈[−480,−115], |z−85|≤135`) ≠ visual mesh (250×250 centred `−225,75` → x∈[−350,−100], z∈[−50,200])**. Parts of the swimmable area have no water surface, and the shader `pool_radii=115` vs mesh 125.
- **[CODE]** `in_marsh_water` uses a 125 m circle, separate from `get_water_depth_at` → three different definitions of "the marsh".
- **[CODE]** Mangrove delta channels (to x=−1120) are only ocean-covered; no tidal flat/mud band, no river mouth silt plume.
**Focus:** one shared reservoir definition (data-driven mask `geology.A`), water mesh generated from the mask; murk colour/turbidity; tidal flat & estuary mouth; mangrove tangles that actually block movement; tower/viaduct set-dressing (cables, rust streaks, nest).
**Tests:** S2-01 … S2-06.

### S3 — Banyan Cathedral Valley, 36 m Waterfall, Karst Coast, Limestone Cave (`C3`, `C7`)
**Has now:** East + West rivers (ribbon meshes), two-tier waterfall curtains, 23.5 m plunge pool disk + mist, karst sea-cliff GLBs, sea-arches, cave tunnel with ribbed concrete portal and cave hood, NE peninsula.
**Observed:**
- **[SEEN]** Waterfall is a stack of cone-like bands with visible seams; mist sprites are huge soft blobs hiding the fall; does not read as 36 m (shot 06). Plunge pool is a flat disk.
- **[SEEN]** Cave shot (07): camera sits under the concrete portal beam; **grass/terrain is visible *inside* the tunnel with sunlight on it** → no interior floor/ceiling continuity; the rock hood and portal do not line up. Capture framing also needs fixing.
- **[SEEN]** Karst sea-cliffs from the air are plain heightmap with brown strata; GLB cliff instances (10 placed) are not visible → possibly buried or too few for ~700 m of coast.
- **[CODE]** River ribbons use the *waterfall* shader (white foam scrolling) for calm river water.
- **[CODE]** Cliff GLB seat formula `minf(0, h − 41.5·scale)` is untested.
**Focus:** spline-driven waterfall sheet (vertex-displaced, per-tier foam, spray rings), proper river water shader (flow + calm + rapids by slope), plunge pool geometry; cave interior (floor, walls, ceiling, lighting), realign hood/portal; coast coverage test + more cliff variety; C7 outpost reason-to-visit.
**Tests:** S3-01 … S3-09.

### S4 — Cloud-Bamboo Highlands, Gorge & Rope Bridge (`C4`)
**Has now:** chasm along z≈−264, 24 canyon-escarpment GLB instances, rope bridge (x=−30), feathered bamboo, zipline from C4 to the banyan valley.
**Observed:**
- **[SEEN]** Bridge reads as a flat orange ramp with floating post stumps; gorge depth/width not legible from the approach (shot 08); chunky rectangle stairs on terrain.
- **[SEEN]** Pale square patches on ground (X2).
- **[CODE] S4-C:** To satisfy the legacy test (≥30 colliders on `HighlandRavineStrata`) I added a `BoxShape3D` (≈24×18×6.5 m) per escarpment at ±21 m from the gorge centreline. **These are invisible walls that do not match the GLB shapes.** Must be replaced by a test that counts/validates trimesh colliders on the GLBs.
- **[UNVERIFIED]** Whether the chasm is actually ≥15 m deep under the bridge and spans a real gap.
- Bamboo cover: bamboo drag/machete logic still based on the 420 cuttable stalks around the old ring.
**Focus:** bridge model (rope catenary, planks with gaps, anchor posts), mist/cloud layer in the gorge, cliff-edge vegetation, remove invisible-wall hack, ensure traversal choice (bridge vs zipline vs climb) and AI crossing rules.
**Tests:** S4-01 … S4-07.

### S5 — Mt. Pelagus, Caldera, Lava Channels, Heartland Sanctuary (`C5`)
**Has now:** ~238 m cone with radial chutes, flat caldera floor (58.4 m), twin lava channels + pool (lava mask drives burn + AI avoidance), 2 basalt bridges, geodome ribs, charred spires, sanctuary cave in hood, Act III gating, smoke plume.
**Observed:**
- **[SEEN]** Crater wall = giant smooth bowl (shots 09/10); lava is white glare, channels look like decals; geodome ribs read as enormous orange ladders (scale wrong, off-lore colour).
- **[SEEN]** Hood interior and large hood regions solid black (normals/lighting).
- **[SEEN]** Plume is thin and not visible in the aerial; no glow on the cone.
- **[CODE]** Lava burn only checks `z ≤ −280`; summit vent mask is baked at the summit but there is no walkable route there; fine, but must be tested.
- **[CODE]** Lava channels are *ribbon meshes on the heightfield* — basalt bridges are 0.15 m above terrain, so "bridge vs trench" distinction (0.58 m rule) must be tested at runtime, not assumed.
**Focus:** rock detail on crater walls (strata, talus, fumaroles), HDR-safe lava (emission cap + bloom budget, cooling crust edges, heat shimmer), cone glow/plume that reads from S1, scale/colour fix for geodome, sanctuary interior lighting & set-dressing for Act III reveal, safe/lit approach for Act III spoiler gating.
**Tests:** S5-01 … S5-09.

---

## 3. Explicit test specification (to be added next session)

**Files to add:** `game/tests/test_pelagus_sector_precision.gd` (headless asserts), `game/tests/test_pelagus_sweeps.gd` (property sweeps), `studio/tools/analyze_golden_renders.py` (pixel metrics on the 10 captures), `--perf-probe` flag in the island builder (prints build time, instance counts, avg frame ms).
All thresholds below are starting values — tune after first run; every test prints its measured value so failures are diagnosable.

### 3.1 Cross-cutting sweeps (find unknown bugs)
| ID | Test | Pass condition |
| :-- | :-- | :-- |
| SW-01 | 20 000 random points over ±1500 m: `sample_height`, `get_water_depth_at`, `get_lava_intensity_at` | all finite; depth ≥ 0; lava ∈ [0,1] |
| SW-02 | Collider parity: from 5 000 random **land** points, ray-cast down against the physics terrain | `|ray_y − sample_height| ≤ 0.35 m` (≤ 0.15 m on slopes < 25°) |
| SW-03 | Visual/physics water parity: sample 3 000 points with `depth>0.1` | a water mesh surface exists within 0.4 m (query visible water AABBs/meshes) |
| SW-04 | Tree collider coverage: for every banyan/palm/bamboo instance within 1 400 m, a collider is registered (or documented exemption) | ≥ 95 % covered |
| SW-05 | Spawn legality: 2 000 `_spawn_one_jungle_clump` draws | none in water > 0.55 m, lava > 0.3, slope > 50°, inside rock (ray test), or < 50 m of camp |
| SW-06 | Biome map sanity: every land cell maps to 1–5; no rectangle yields > 45 % of land area | records per-biome area; fails if S2 or S3 > 45 % |
| SW-07 | Clue/lair legality: all `ALPHA_LAIR_ANCHORS`, clue stages, behaviour clues | on land, depth < 0.3, lava < 0.2, slope < 40°, reachable (SW-08) |
| SW-08 | Reachability flood-fill on a 8 m grid from `C1` using ape rules (slope ≤ 45°, wade ≤ 0.6, lava < 0.3) and player rules (wade ≤ 1.3) | every clearing, lair, clue, landmark reachable by player; every lair reachable by apes of its species; report unreachable cells % |
| SW-09 | Zipline clearance: sample 64 points per cable | cable ≥ 2.0 m above terrain and ≥ 1.0 m above all trunk colliders; endpoints on land |
| SW-10 | Time/budget: scene build | headless build < X s (record baseline), instance counts printed, no node-count growth after 60 s |

### 3.2 Sector tests
**S1**
- S1-01 C1 pad flat (|Δy| < 0.05 over r=15) — *exists*; add C6 + C7 pads.
- S1-02 Sandbar continuous: BFS from (435,445) to (785,565) with depth ≤ 0.55 → exists; with depth ≤ 0.50 and corridor width ≥ 3 m for apes.
- S1-03 Player wading across sandbar never trips `in_warning_zone` and never hits `water_stage 3`.
- S1-04 Pier deck y ∈ [water+0.6, water+1.4]; ≥ 2 pilings reach seabed (ray).
- S1-05 Barge keel intersects terrain 0.2–0.6 m; hull bbox not > 1 m above water-sand line.
- S1-06 Lagoon depth monotonic from beach to reef edge along 5 transects (no puddles/holes).
- S1-07 Render metric: shot 03 turquoise fraction in lower-right quadrant ≥ 8 %, no single-colour step > 0.25 luminance across a 3-px edge (seam detector) in shot 01 lagoon.
- S1-08 Grass: no tuft base darker than 40 % of its tip luminance (shader unit sample).

**S2**
- S2-01 Single source of truth: `in_marsh_water`, `get_water_surface_y_at`, mesh AABB all derived from one mask (assert equal on 500 samples).
- S2-02 No swimmable point (depth > 0.5) without a visual water surface (SW-03 limited to S2).
- S2-03 Tower reachable; 28 rungs + 5 landings colliders connect floor → deck (walk-up bot test).
- S2-04 Viaduct piers: colliders present; girder height ≥ MARSH_WATER_Y + 5.
- S2-05 Bonobo/orangutan spawns avoid depth > 1.05 (wade limit).
- S2-06 Render: shot 05 water mean hue in teal-brown window, ≥ 12 % darker in the deep half vs shore half (Beer's law visible).

**S3**
- S3-01 Waterfall drop ≥ 30 m (`h(lip) − h(plunge)`), plunge water depth ≥ 1.2 m — *partly exists*.
- S3-02 Curtain mesh: top/bottom positions inside the carved gorge (±3 m of river centreline); no gap > 0.3 m between tier 1 bottom and tier 2 top.
- S3-03 Player standing in plunge pool: wading/swim state correct, wake shader active.
- S3-04 Cave interior: ray up from 20 interior floor points hits rock/ceiling within 12 m; ray down hits a collider named *cave floor* (not terrain/grass).
- S3-05 Cave portal ↔ hood alignment: portal bbox lies fully inside hood opening bbox (±0.3 m).
- S3-06 Cliff coverage: along the E/NE coast polyline, ≥ 85 % of 25 m segments have a cliff GLB within 15 m.
- S3-07 Cliff seating: each `coastal_sea_cliff` instance's base is within 1.5 m of terrain (not floating, not > 6 m buried).
- S3-08 River ribbons use a river shader (not `waterfall_cascade`) except on slope > 15°.
- S3-09 C7 outpost pad reachable by ape ground path and by zipline.

**S4**
- S4-01 Gorge depth under bridge centre ≥ 15 m (`h(rim) − h(bottom)`), width ≥ 25 m; bridge anchors on opposite rims.
- S4-02 Bridge walkable end-to-end by the player controller bot (no snag, no falling) at walk and sprint.
- S4-03 **Remove invisible walls**: assert `HighlandRavineStrata` has **no BoxShape3D** and ≥ 24 `ConcavePolygonShape3D` from GLBs.
- S4-04 No gap > 6 m in escarpment coverage along both gorge walls.
- S4-05 Zipline 1 start/end legal (SW-09) and ride time within 5–15 s.
- S4-06 Apes cross the gorge only via the bridge or never (assert policy; no tunnelling through walls).
- S4-07 Render metric: shot 08 no pale-square artefact (large uniform-brightness 32×32 blocks count < N).

**S5**
- S5-01 Lava mask: pool/channel > 0.75, bridge crossings < 0.25, caldera floor outside channels < 0.1; burn applies only below bridge deck (+0.58 m rule) — runtime check with player on bridge vs in channel.
- S5-02 No ape path crosses lava (SW-08 with lava rule); apes at lava edge stop (`_move_toward_point`).
- S5-03 Summit vent / mask outside z>−280 never damages player.
- S5-04 Hood meshes: all faces outward (compute signed volume > 0 and sample normals vs centroid), no flat-black material (albedo luminance > floor).
- S5-05 Sanctuary interior: mean luminance in 4 interior frames ≥ 0.06 (not crushed) and ≤ 0.8 (not blown).
- S5-06 Lava emission cap: shot 09 saturated-white pixel fraction < 3 %.
- S5-07 Geodome rib bbox ≤ 14 m high (scale test) and no rib on the lava mask.
- S5-08 Act III gate: before `tier4_arsenal_unlocked`, Dr. Sato log/dead alpha invisible **and** colliders disabled **and** not in compass/map (extend existing).
- S5-09 Smoke plume visible from `C1` camera: plume centroid in frame, luminance contrast vs sky ≥ 0.15.

### 3.3 Systems tests
| ID | Test |
| :-- | :-- |
| AI-01 | Every one of the 10 species has ≥ 1 legal lair, ≥ 1 ambient spawn region, and its home biome area > 0 |
| AI-02 | Alpha lair for each species is ≥ 60 m from lava/cliff edge and ≥ 100 m from any camp pad |
| AI-03 | Raid path from nearest ape cell to C1…C7 exists and arrives within 240 s at run speed |
| AI-04 | KIA respawn at C6 spawns the replacement at the C6 tent, wary-state applied once, no spawn-kill within 60 s |
| UI-01 | Map projection is isotropic: `Δpx/Δm` equal in x and z within 1 % |
| UI-02 | Every clearing, zipline, waterfall, volcano label sits inside its canvas and no two labels overlap (< 4 px) |
| PERF-01 | Record: scene build time, VRAM, draw calls, average frame ms at C1, at F4 altitude 600 m, in the caldera; budget TBD after first run (target ≥ 60 FPS at 1600×900 on the dev laptop) |

### 3.4 Pixel-metric & fixed-camera A/B harness (replaces "I looked at it")
`analyze_golden_renders.py` reads PNGs captured in **two paired modes** on identical camera transforms: **Fog-OFF geometry audit** (catches terrain, collider, placement, and seam defects) and **Fog-ON final mood** (evaluates atmosphere, godrays, clouds, and color grading). It asserts: sky fraction, green-canopy fraction (shot 02 ≥ 55 % of lower half), mean luminance bands per shot, black-pixel fraction (< 6 % in non-cave shots, < 25 % in cave shots), saturated-white fraction, 32×32 uniform-block count (tiling/patch artefacts), and horizontal seam detector. Baseline JSON is committed so each single-layer pass (`G1`–`G7`) prints numeric **before/after Δ metrics + FPS Δ**.

### 3.5 Named Graphics-Layer Tests (from the two reference Shorts)
| ID | Layer (Short ref) | Pass condition |
| :-- | :--- | :--- |
| GFX-01 | Erosion noise *(Jet 1/6)* | After iterative hydraulic + thermal erosion pass, Mt. Pelagus outer ridges & S4 chasm walls show higher multi-scale curvature variance than smooth bowl baseline while keeping walkable routes & caldera floor flat (`Δy ≤ 0.25m` on bridges/causeway). |
| GFX-02 | Reflections *(Gear 3/6)* | `env.ssr_enabled == true` in `pelagus_island_builder.gd` (plus optional half-res `SubViewport` planar reflection on S2 Marsh & S1 Lagoon if FPS budget allows); wet-mud/water pixels reflect sky/props with zero NaN or black-edge halo artifacts. |
| GFX-03 | Emissive HDR *(Gear 4/6)* | Lava (`molten_lava_flow.gdshader`) caps saturated-white pixels `< 3%` in shot 09 while keeping glowing orange-amber core chromaticity; night camp lantern, generator LED, and cave warm bounce raise mean night/interior luminance above crush floor. |
| GFX-04 | Volumetric fog & `FogVolume` *(Gear 5/6)* | `light_volumetric_fog_energy` restored on `sun_light` & flashlight; localized `FogVolume` nodes present in S2 marsh, S3 plunge gorge, S4 chasm, S5 caldera; `0–25m` foreground contrast stays crisp vs `100–250m` distant mist (zero milky near-camera wash). |
| GFX-05 | Scattering & clouds *(Jet 4/6, 5/6)* | Custom Rayleigh/Mie sky active (zero flat `ProceduralSkyMaterial` in main island); ocean skirt outer edge Δluminance vs lower sky horizon ≤ threshold (kills shot 01 dark teal band); daylight sky shots (02, 03, 04, 08) show measurable non-flat cloud coverage (`10%–65%` sky variance). |
| GFX-06 | Color grading LUT *(Gear 6/6, Jet 6/6)* | `env.adjustment_enabled == true` with distinct per-biome `color_correction` 3D LUT / color parameters smoothly lerped across `S1..S5`; non-cave black crush `< 6%`, saturated white `< 3%`. |
| GFX-07 | Canon guardrail *(GEMINI.md §3)* | Automated assert confirming **motion blur remains disabled (`[CUT]`)** across environment, compositor, and shaders unless the user explicitly overrides canon. |
| GFX-08 | Fixed-camera A/B delta | `analyze_golden_renders.py --compare <baseline.json>` compares identical camera transforms for Fog-OFF & Fog-ON sets, printing per-shot Δ luminance, Δ saturation, Δ seam score, and Δ frame ms. |

---

## 4. Suggested order (credit-efficient, one named layer per pass)

Following the Shorts' core rule, **every `G*` pass changes exactly one named graphics layer** and is verified on identical fixed-camera A/B captures (`GFX-08`) before moving to the next:

| Priority | Pass / Work | Why here |
| :-- | :--- | :--- |
| **P0** | Commit WIP branch + push | Protects ~all overhaul work |
| **P0** | Test harness: `test_pelagus_sweeps.gd` (SW-01…10) + perf probe + dual-mode (Fog-OFF/ON) `analyze_golden_renders.py` | Reveals hidden bugs + establishes locked A/B baseline |
| **P0** | Fix real gameplay bugs: X3 colliders, X2 parity, S4-C invisible walls, S2 marsh mask unification, map aspect (`UI-01`), `GFX-07` canon guard | Must fix broken geometry/collision before dressing pixels |
| **G1** *(Jet 1/6)* | **Iterative erosion noise:** upgrade `bake_pelagus_geology.py` to multi-iteration hydraulic droplet/stream-power + thermal talus erosion (`GFX-01`) | Shapes real ridges/chasm/crater before placing props & rock detail |
| **G2** *(Gear 2/6, Jet 2/6)* | **PBR, cave & grass pass:** S5 hood normals + geodome scale, S3 cave interior floor/ceiling/portal, S1 grass tuft root-fade/variants, S4 bridge & pale-patch fix, S1 pier/barge | Fixes biggest material & geometry eyesores |
| **G3** *(Jet 3/6)* | **Wave, river & lagoon pass:** ocean 3rd normal layer, lagoon seam fix, curved sandbar, calm river shader (not waterfall), S2 murky Beer's-Law water, S3 spline waterfall | Completes water layer coherency |
| **G4** *(Gear 3/6)* | **Reflections pass:** restore `env.ssr_enabled` from Look-Dev Corner + evaluate cost-gated half-res `SubViewport` planar reflection for S2 Marsh & S1 Lagoon (`GFX-02`) | Instant wet-mud/marsh realism jump |
| **G5** *(Gear 4/6)* | **Emissive lighting pass:** clamp lava HDR blowout, add cooling crust + crater rim glow visible from S1, sanctuary warm amber bounce, diegetic night camp/tower micro-lights (`GFX-03`) | Eliminates white glare & black cave crush |
| **G6** *(Gear 5/6, Jet 4/6, 5/6)* | **Atmosphere, clouds & volumetric fog:** Rayleigh/Mie sky shader (kills horizon band) + layered tropical cloud dome + restore `light_volumetric_fog_energy` + localized `FogVolume` banks (`GFX-04`, `GFX-05`) | Biggest *Crysis* vista/depth transformation |
| **G7** *(Gear 6/6, Jet 6/6)* | **Per-biome color grading (`color_correction` 3D LUT):** smooth S1–S5 palettes, zero motion blur (`GFX-06`, `GFX-07`) | Final cinematic cohesion |
| **G8** | **3 km species/lair/spawn & biome map rebuild (X5)** | Needs your decisions below |

## 5. Locked Decisions (User Approved — 2026-12-28)
1. **Biome map (`LOCKED — 8 Zones`):** Keep the 5 core Story Sectors (`S1–S5`) **AND** promote **Mangrove Delta**, **Karst Coast**, and **Offshore Islet** as real terrain-driven sub-biomes/zones with distinct flora/ambience/color grading/music hooks and ecological species rules (preserving `GEMINI.md` Act I–III narrative progression).
2. **C6 / C7 outposts (`LOCKED — Quiet Rest/Loot + Anti-Cheese Raids`):** Quiet rest and loot spots (supply caches/logs/beds), **not** permanent lair hubs — with occasional roving species pressure so players cannot cheese endlessly, and **raids targeting C6/C7 are harder (tough but fair) and slightly more frequent**.
3. **Performance target (`LOCKED — 60 FPS @ 1080p`):** Target `≥ 60 FPS` at `1920×1080` on the dev laptop (RTX 5050); budgets tree density, LODs, `FogVolume`s, layered cloud shader, and SSR vs cost-gated half-res `SubViewport` planar reflection.
4. **Waterfall / lava style (`LOCKED — Hybrid Stylized-Realistic + Selective Crysis-3 Volumetrics`):** Spline waterfall sheet + layered spray/plume `FogVolume`s; HDR-capped molten lava (`#FF4800→#FFAE22`) with cooling crust edges, subtle heat-haze distortion, and distant summit rim glow — zero white glare blowout.
5. **Motion blur (`LOCKED — BANNED [CUT]`):** Strictly disabled across environment, compositor, and shaders per `GEMINI.md` §3 (`GFX-07`).
