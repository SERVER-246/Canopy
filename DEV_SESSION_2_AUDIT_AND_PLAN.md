# CANOPY — Full Codebase Naturalism Audit & Dev-Session 2 Master Plan

**Status:** All 37 Pre-Dev-Session 2 Questionnaire Decisions Locked — Ready for Final Sign-Off Before Execution (Zero game code modified yet)  
**Source of Truth:** Synced 1:1 with `CANOPY_MASTER_DESIGN_QUESTIONNAIRE.md` and `CANOPY_GAME_PLAN.md`. (`CANOPY_GAME_PLAN.pdf` left untouched per user rule.)

---

## 1. Complete Locked Design Specification (From 37-Point Questionnaire)

### 1.1 Dynamic Minecraft-Style Spawning, Population Chaos & Ecosystem (`Q1.1–Q1.5`)
- **Tight Jungle Spawn Ring (`Q1.1`):**
  - Ambient primates dynamically spawn at **`45m–110m`** around the player (strictly hidden behind terrain ridges, canopy, or dense brush outside camera sightlines) and despawn cleanly at **`160m`**.
  - Despawning (`>160m`) recycles unkilled apes back into that biome's living population pool; **only actual kills** permanently deplete island population.
  - **Despawn Exceptions:** Active **Silent Raiders**, **Sample 9 Siege** waves, **Mourning-Drag carriers**, and **Alphas**.
- **Permanent Alphas & "Alpha Fury" Loiter/Farming Escalation (`Q1.1`):**
  - Once spawned/tracked in a biome, **Alphas are permanent** (never despawn with distance).
  - If the player loiters in the biome farming regular apes instead of engaging the active Alpha, the Alpha stacks **Alpha Fury** (`+8% Max HP` and `+6% Speed/Ferocity` per regular troop kill or `3-minute` farming window while unengaged, up to `+60% Max HP / +45% Ferocity`), eventually abandoning passive lair behavior to actively hunt the player down.
- **High-Density Clumps & 3-Role Combat Chaos (`Q1.2`):**
  - **Ambient Bubble Cap:** **`20–25` active apes** around the player, grouped naturally into **`3–4` troop clumps of `5–7` apes** spaced through the `45m–110m` ring.
  - **Gunfire / High-Heat Surge Cap:** **`30–35` active apes**.
  - **Dynamic Troop Role Split (Chaos Without Artificial Dogpiles):** When gunfire or combat breaks out, clumps split organically into:
    1. **Direct Combatants / Flankers (`~50%`):** Attack, bluff, flank, or throw projectiles per species profile.
    2. **Deserter Couriers (`~20%`):** Flee the skirmish toward neighboring territory cells / camp routes to escalate local alertness and trigger Silent Camp Raids unless intercepted.
    3. **Panicked / Chaos Runners (`~30%`):** Frightened sub-adults and scatterers sprinting erratically across trails, shaking fern clumps, screeching, and crossing sightlines to create authentic jungle chaos.
- **Hybrid Forward Camp Spawn-Exclusion Buffer (`Q1.3`):**
  - **Primary Rule (`~85%` weight — Option A):** Active Forward Camp enforces a **`50m` spawn-exclusion buffer**; apes spawn deeper in the jungle and must physically walk or brachiate in if drawn by Generator hum/smell.
  - **Secondary Curious Scavenger Rule (`~15%` weight — Option B):** Only when the **Generator is OFF**, the player is `>120m` away or resting, and a `6-minute` cooldown has elapsed, `1–2` non-lethal curious scavengers can spawn at the `25m` camp treeline so camp stays alive without forcing tedious constant backtracking.
- **Cross-Biome Border Overlap & Inter-Species Ecology (`Q1.4`):**
  - `~35m` biome border overlap enabled with live inter-species reactions: Chimp patrols chase Gibbons/Bonobos out of border fruit trees; smaller/medium apes scatter into canopy when a Silverback Gorilla passes; Bornean Orangutans rumble smaller apes off perches.
- **Corpse Mourning-Drag & 1-Cycle Replacement Alpha (`Q1.5`):**
  - Standard corpses despawn after `5 minutes` unless hidden or burned.
  - Leaving a **dead Alpha unextracted for `>3 minutes` (`180s`)** causes surviving troop mates to drag the Alpha corpse along a visible **flattened-grass / blood drag trail** back to a guarded **Mourning Nest**.
  - Failing to locate and extract the dragged Alpha within **1 full in-game Day/Night cycle (`14 minutes` / `840s`)** expires that corpse and spawns a **new living Replacement Alpha at `+1` / `+2` Learned Awareness & difficulty**.

---

### 1.2 Earned Alpha Tracking, Escapes & True Open-World Progression (`Q2.1–Q2.3`)
- **Dual-Mode Alpha Tracking (`Q2.1` — Option C):**
  - **3-Clue Ground Trail (`[E]`):** Mud knuckle-prints → stripped bamboo/fruit/nest → territorial scratch/scat progressively narrow a compass arc and pencil-circle the region on the Paper Map.
  - **Acoustic + Binocular Hunt (`[B]`):** Periodic `60s–90s` distant directional Alpha calls allow pure audio triangulation and Binocular tagging without mandatory ground prompts.
- **Wounded Alpha Escapes & Tactical Den Retreats (`Q2.2` — Option A + Random C):**
  - Shy/arboreal Alphas (`Siamang`, `Gibbon`, `Orangutans`) rapidly brachiate away across the biome when missed/wounded, leaving broken twigs & blood drops while committing your ambush angle to `PolicyMatrix`.
  - Aggressive Alphas (`Chimps`, `Gorillas`) fight fiercely when engaged, with a **`30%` roll below `25% HP`** to execute **Tactical Den Retreat** into a nearby cave/nest guarded by bodyguards.
- **True Open-World Hunting Order (`Q2.3` — Option A):**
  - All 10 Alphas can be tracked and hunted in **any biome order** from Day 1 if you survive the natural terrain hazards and firepower gap.
  - **Total-Count Story Triggers:** Storing your **9th total sample** triggers the **Sample 9 Multi-Species Night Siege**, and storing your **10th total sample** triggers **Act III: Protocol Clean Sweep** (`SEQUENTIAL_TIER_GATING = false` toggleable constant preserved in `GameState` for future tuning).

---

### 1.3 Complete 10-Species Explicit Behavior Rules (`Q3.1–Q3.10`)
1. **#01 Siamang (*"Boomer"* — `Q3.1a/b`):**
   - Primarily arboreal non-combatant scout & thief (`300m` throat-sac alarm boom, swoops down to snatch loose mags/flashlights/keys), with a **`20%` cornered-on-ground (`<3.5m`) defensive bite/scratch** before climbing away.
   - **Lifelong Mated Pair:** Killing one mate triggers a heartbreaking raw grief wail (piercing slightly through Tier-0 helmet distortion) while the surviving mate shadows you from high crowns, booming your position to nearby predators.
2. **#02 Northern White-Cheeked Gibbon (*"Flash"* — `Q3.2a/b`):**
   - **Synchronized Pair Interference:** Aiming (`RMB`) at the Alpha causes its golden-buff mate to both shake dense leaf clusters across your scope (camera flinch + leaf screen-obscure) AND swoop behind you with an `Acoustic Stun` screech while the Alpha leaps trees.
   - **Mimicry (`Solo` + `Co-op` Exclusive):** Mimics Camp Radio Tripwire static chirps, grenade pin clicks, and *"Over here!"* human lures. **In Co-op:** captures short voice snippets from loud players and plays the mimicked clip **only to the OTHER teammates (never to the player whose voice was recorded)** from the dark canopy.
3. **#03 Bornean Orangutan (*"The Red Watchman"* — `Q3.3a/b`):**
   - **3-Stage Radio Tower Deterrence:** Stage 1 (`12m–16m`): annoyed grunts, resonant Long Call, shaking tower steel → Stage 2 (`6m–12m`): throws loose branches/bolts/debris to deter climbing → Stage 3 (`<5m` top platform): shoves player backward off platform with a long wooden pole (non-lethal warning shove unless fall hurts; turns hostile if shot).
   - **Dual Trap Tampering:** Disarms Bear Traps/Claymores with a stick—if **unseen**, carries the trap underarm to hide it in tall grass/ferns near Camp or trail choke-points (dropping it if shot mid-carry); if **spotted/pressured (`<18m`)**, hurls the heavy trap directly at the player as a projectile.
4. **#04 Sumatran Orangutan (*"Canopy Weaver"* — `Q3.4a/b`):**
   - **100% Strictly Arboreal (`10m–16m`):** Never walks on ground; snaps dead limbs and drops spiky heavy fruit + **hornet nests** (`6s` blurred vision + stamina drain, cured immediately by submerging in water). **Plummets through branches to the ground when killed** so `[X]` sample extraction is reachable.
   - **Time-Progressed Camp Sabotage Meter:** Phase 1 (`0–40%`): packs mud/leaves over Trail Cameras & Floodlights from treetops → Phase 2 (`40–75%`): lowers on vines to steal weapons/gear from camp tables → Phase 3 (`75–100%` / `+1/+2`): hauls fuel jerrycans/propane overhead to drop onto lit Generators.
5. **#05 Tapanuli Orangutan (*"The Hermit"* — `Q3.5a/b`):**
   - **Rope Bridge Snap:** Violently shakes Highland Rope Bridge (`10s` creaking warning + camera sway + rolling cliff boulders), then **snaps one bridge side-rope**, tilting the deck sideways until crouch-crossed carefully or fixed `[E]` with a **Repair Kit**.
   - **Learned Mud Thermal Camouflage:** Coats fur in wet mud/moss only at `+1/+2` Awareness (or after witnessing Thermal/Flares); **heavy rainstorms or fire/WP strip the mud coat off**.
6. **#06 Bonobo (*"The Matriarch"* — `Q3.6a/b`):**
   - **Peaceful `7–10` Troop → Instant Matriarchal Swarm:** Curious and peaceful (waving, peering through stolen binoculars) until **one** Bonobo is harmed—instantly uniting all `7–10` to shriek, blind you with stolen flashlights, swarm from every angle, and drag wounded mates behind cover to bandage them.
   - **Active Radio Comms Jamming:** Spamming stolen walkie-talkies **blocks `[TAB]` Radio Supply Drops** and fills subtitles with chattering static until the jammer ape is silenced/scattered.
7. **#07 Common Chimpanzee (*"Scarface"* — `Q3.7a/b`):**
   - **Pack Rush + Random Pincer Flanks:** Primarily fast aggressive group rushes (`~70%`) + gun theft + ankle-dragging downed players, mixed with **`~30%` Wolf-Pack Pincer Flanks** (1–2 loud barkers in front pinning your aim while 2 silent crouch-stalkers circle through ferns behind you; rate increases with `PolicyMatrix`).
   - **Hybrid CQC Injury & Stamina Weapon-Wrestle:** Normal CQC hits cause `Hand Maul` + `Bleeding`; taking a heavy chimp leap-grapple while **Stamina `<10%`** triggers a **`1.2s` `[F]` Weapon-Retention Struggle**—succeeding shoves the chimp off, while failing knocks your Primary Rifle onto the mud `2m` away for chimps to snatch.
8. **#08 Western Chimpanzee (*"The Spear-Maker"* — `Q3.8a/b`):**
   - **Strict Day/Night Cave Ecology:** Daytime ONLY inside dark Limestone Caves & hollow banyan trunks; emerges at Night to stalk camp perimeters.
   - **Low-Accuracy Lateral Spear Throws & Fair Tent Thrusts:** Thrown spears (`<18m`) have low accuracy (`±12°–18°` scatter), require **strict 3D LOS (zero wall-bang snipes)**, and throwers step laterally onto side perches away from cave mouths first so spear angles never give away cave entrances. Tent-wall spear thrusts happen only at `<1.8m` against unreinforced canvas after an audible fabric-scrape cue.
9. **#09 Western Lowland Gorilla (*"Old Iron"* — `Q3.9a/b`):**
   - **Silverback Bluff-Charge Test:** Unprovoked Silverback roars and thunder-charges stopping **`3m` from your face**—holding fire and standing still / backing away slowly passes the test peacefully; sprinting in panic or shooting triggers a full Ragdoll-Ram.
   - **Muscle Armor + Corrugated Scrap Shield:** `0.25x` frontal light-round resistance; once provoked/adapted, carries torn corrugated metal scrap (`0.10x` frontal damage until staggered by explosives, leg buckshot, or flanking).
10. **#10 Eastern Mountain Gorilla (*"Titan of the Caldera"* — `Q3.10a`):**
    - **Towering `1.35x` Titan Scale + Dual Demeanor:**
      - **Combat Path:** Predator-in-the-Mist hit-and-run with 3 Silverbacks in `<10m` volcanic fog (circling tremors, flank burst-charges, hurled obsidian boulders, retreating into mist between rushes).
      - **Humble / Pacifist Path:** If approached calmly with lowered/cold weapons, the massive Titan displays solemn, protective, non-violent intelligence tending its troop in the geothermal mist unless attacked.

---

### 1.4 Two-Axis Stealth Learning (`Direct Hostility` vs. `Troop Paranoia`) & Corpse Disposal (`Q4.1–Q4.2`)
- **Zero-Witness Kills & The `Troop Paranoia` Matrix (`Q4.1`):**
  - Silently killing an isolated ape with **zero surviving witnesses** and no discovered corpse causes **`0` Direct Provocation** and **`0` Weapon `PolicyMatrix` Learning**.
  - However, missing troop members increment **`Troop Paranoia` (`0.0 → 1.0`)** in local and adjacent cells—expressed through animal body language: frequent head-swivels, tighter clump spacing, nervous unanswered contact hoots, canopy bush-shaking checks, poking tall fern patches, and jumpy startle reactions.
  - **Voice Gaslighting:** Observing paranoid troops triggers **Voice** to diagnose their fear and jumpiness as *"Stage 3 Strain-09 neurological degeneration."*
- **Corpse Dragging, Hiding & "Vector Sterilization" Burning (`Q4.2`):**
  - **`Hold [E]` Drag Corpse:** Drag dead light/medium apes (`0.65x` speed, Sidearm/unarmed; getting spotted mid-drag triggers instant `Direct Provocation`!) into **deep fern brush** (`85%` concealed, though high-Paranoia patrols checking brush may eventually uncover it later!) or **marsh/ocean water** (`90%–100%` scent/body concealment).
  - **Corpse Incineration ("Vector Sterilization"):** Burning a corpse with Flares/Fuel/WP permanently erases weapon wound evidence (`0` `PolicyMatrix` learning) and pays **`+$25` Aethelgard Bio-Containment Bonus**, **BUT** sends up a visible smoke plume & scent (`140m` radius) that attracts nearby patrols to investigate the burn site.

---

### 1.5 *Far Cry 3/4* Movement, Brush Clearing, Water, Camp, Weather & UI (`Q5.1–Q7.3`)
- **4 Modern *Far Cry 3/4* Verbs (`Q5.1`):**
  - `Shift + C` **Sprint-to-Crouch Slide** | `Space` **Ledge Mantle / Vault** | `[F / LMB]` **Silent Rear Machete Takedown** | `[V]` **Distraction Rock Toss**.
- **Machete Brush Clearing + Gradual Regrowth + Disturbance Ambush (`Q5.2`):**
  - Machete slashes cut down **bamboo stalks, hanging vines, and thick fern bushes** (big trees stay non-destructible), regrowing smoothly on a continuous in-game scale curve (`~12 real-time minutes` from `0.05` to `1.0`).
  - Hacked stumps leave an unnatural **Jungle Disturbance Signature**—passing patrols react with spiked **`Troop Paranoia`** and set up violent flanking/canopy ambushes around cleared lanes.
- **3-Depth Water Physics, Scent Washing & Primate Non-Swimming (`Q5.3–Q5.4`):**
  - Ankle splash (`0.1–0.5m`), camera-sinking waist/chest wading (`0.5–1.3m`), and buoyant swimming (`>1.3m`, holstering Primary Rifle & making splash noise). Submerging (`>0.5m`) **washes off `Bleeding` scent trails** and extinguishes burns/hornet swarms.
  - **Chimps & Gorillas cannot swim** (`>1.4m` deep water halts them on the bank where they hurl rocks/spears or stalk your exit point); **Bonobos & Orangutans wade** `<1.0m` marsh water.
- **Hybrid Camp Relocation (`Q6.1`):**
  - Heavy camp frame/Generator/Floodlights/Fences transfer via `[E] Beacon Redeploy`, **while the player must physically pack (`[E]`) and carry their Bedroll + Cryo-Cooler (`Portable Cryo-Case`)** to install at the new Clearing Node (no active bed respawn while in transit!).
- **Parachute Supply Drops & `45s` Ape Crate Theft (`Q6.2`):**
  - `[TAB]` Radio Shop offers **Camp Drop (Base Cost)** and **Near-Player Field Air-Drop (`+5%` surcharge)** with `85m` parachute + orange smoke. Leaving a landed crate uncollected for **`>45s`** near provoked apes lets Chimps/Orangutans pry it open and steal your newly bought weapons/grenades!
- **Dynamic Tropical Rainstorms & Thunder (`Q6.3`):**
  - Natural weather state machine (`Clear → Mist → Tropical Rainstorm & Thunder → Clearing`): GPU rain streaks, leaf-patter audio, `-35%` footstep stealth muffle, washes Tapanuli mud coat, and lets adapted Gorillas time silent advances to thunderclaps.
- **Dual Map System (`Q6.4`):**
  - **In the Field (`[M]`):** Hand-held **Fold-Out Tactical Paper Map** (topography, 5 clearings, caves/bridges, penciled Field Log & Alpha clue circles—no live GPS dot).
  - **At Active Base Camp Only (`[M]` / Camp Monitor while powered):** **Full Digital Tracking System HUD Map** (live player/camp telemetry, active Radio Tripwire / Seismic / Trail Cam pings, biome Paranoia/Heat overlay, and triangulated Alpha zones).
- **Solo vs. Co-op Inventory & Stacking (`Q7.1`):**
  - **Solo:** `Binoculars` (`[B]`) & `Sample Extractor` (`[X]`) sit on **permanent belt hooks** (freeing all 6 Backpack slots); identical small consumables stack up to **`3` per slot** (firearms & key items never stack).
  - **Co-op:** `1-to-1` slot grid (Binoculars & Extractor occupy real slots to reward squad role-splitting), with identical small consumables still stacking up to **`3` per slot**.
- **Dynamic Behavioral "Voice" Radio Handler (`Q7.2`):**
  - Context-reactive radio commentary routed through `RadioVoice` filter bus responding to **Weapon Hesitation (debt threats)**, **Troop Paranoia gaslighting**, **Corpse Sterilization praise**, **Heavy Brush Clearing**, and **Pacifist vs. Aggressive playstyles**—backed by an exportable voice-acting script (`VOICE_HANDLER_SCRIPT.md`) for real `.ogg` drop-in recording.
- **Dev vs. Final `F4` Spectator Suite (`Q7.3`):**
  - Controlled by `DEV_FULL_INSPECTOR = true` during development (`WASD/Space/Ctrl` + `Mouse Wheel` speed + `F2` fog + `F6` Day/Night/Rain + `F7` 3D Spawn/Despawn rings & Ape Vision Cones + `F8` test-spawn ape), switching cleanly to Option B (`F4` float + speed wheel + `F2` fog) for final builds.

---

## 2. Complete Audit of Codebase Flaws Addressed in Dev-Session 2

| # | Flaw in Dev-Session 1 Code | File & Line | Dev-Session 2 Fix |
| :--- | :--- | :--- | :--- |
| **A1** | Cross-island "Monkey Radio" raid dispatch | `raid_director.gd:66-71` | Restrict raids to provoked/courier-alerted local troops within `140m` of active Forward Camp. |
| **A2** | Silent Raiders ignore player on trail | `primate_agent.gd:643` | Lone scouts startle & flee into canopy (`<24m`); packs (`2+`) or Gorillas break off raid to ambush player on the spot. |
| **A3** | Global hive-mind provocation & learning | `island_blackboard.gd:69-73` | `160m` local territory cells + Deserter Couriers + separate `Direct Hostility` vs. `Troop Paranoia` matrices. |
| **A4** | 360° X-ray proximity detection | `primate_agent.gd:322` | `130°` forward Vision Cone + 3D LOS raycast + crouch fern stealth (`-55%` visibility) + rain footstep muffle. |
| **A5** | 1-frame `150m` trap teleportation | `primate_agent.gd:395` | Bornean Orangutan physically carries disarmed trap to hide in brush or hurls it at player if pressured. |
| **A6** | 1-frame invisible stolen-gear math backfires | `primate_agent.gd:607-633` | `2–4s` visible hand-attached weapon spray / live rolling grenade / `45s` uncollected supply pod theft. |
| **A7** | `58m` straight-line sky floating | `canopy_graph.gd:49` | `14m–18m` dense-grove canopy links with parabolic leap arcs (`+sin(t * PI)`). |
| **A8** | Identical 24/7 primate activity | `primate_agent.gd` | Diurnal canopy roosting at night vs. Western Chimp daytime-cave / nighttime-jungle schedule. |
| **B1** | Walking on top of deep water | `player_controller.gd:236` | 3-stage water physics (splash / sinking wade / buoyant swim + rifle holster + blood wash + ape non-swimming). |
| **B2** | Downed drag clips through hills/walls | `downed_drag_system.gd:79` | Physics `velocity` + `move_and_slide()` + terrain floor clamp + low tilt camera. |
| **B3** | Explosions/flashbangs ignore solid walls | `world_item.gd:159-180` | 3D physics raycast occlusion on all blasts and flashbangs. |
| **B4** | Silent 3D Generator | `generator.gd:27-36` | Looping 3D `AudioStreamPlayer3D` (`generator_hum`) + chassis vibration when running. |
| **B5** | Instant vanishing breached fences | `perimeter_defense.gd:36` | Broken jagged low stumps + wood-splinter `GPUParticles3D` + crash SFX. |
| **B6** | Tiny unlabeled ground drops | `forward_camp.gd:130` | `85m` Parachute Supply Crate + tall orange smoke + strobe + Camp vs. `+5%` Near-Player mode. |
| **C1** | Flat paint sky & flat lighting | `pelagus_island_builder.gd:240` | `ProceduralSkyMaterial` + Sun Disk + `VolumetricFog` shafts + `SSAO` + `ACES` + Dynamic Rainstorms. |
| **C2** | Sparse `1 tree / 820 m²` golf-course lawn | `pelagus_island_builder.gd:419` | `25,000+` chunked wind-swaying grass/ferns/shrubs/vines + destructible bamboo/ferns + tight `4–8m` tree groves. |
| **C3** | Terminator no-flinch apes & slow trigger | `weapon_viewmodel.gd`, `primate_agent.gd` | *Far Cry 3/4* `0.16s` ADS, bolt/mag animations, muzzle/impact particles, ape hit-stagger, slide/vault/takedown/rock toss. |

---

## 3. Dev-Session 2 Engineering Milestones (Execution Sequence)

1. **Milestone 2.1 — `F4` Dev Inspector Suite + Godot 4.7 Forward+ Sky, Weather & Dense Destructible Rainforest:**
   - `F4` Spectator Camera (`DEV_FULL_INSPECTOR`: `F2/F6/F7/F8`), `ProceduralSkyMaterial` + `VolumetricFog` + `SSAO` + `ACES`, Dynamic Tropical Rainstorm & Thunder controller, clustered `4–8m` tree groves, `25,000+` chunked wind-swaying ferns/bamboo/vines, and Machete brush-cutting + continuous regrowth + Disturbance markers.
2. **Milestone 2.2 — 3-Depth Water Physics, Hybrid Camp Relocation, Occluded Blasts, Fence Stumps & 3D Generator:**
   - Ankle/wade/swim physics + blood/hornet/burn wash + primate bank-stop water AI, Bedroll + Cryo-Cooler physical pack-and-hike + Beacon heavy-structure transfer, raycast-occluded explosions, shattered fence stumps, physics-driven downed drag, and 3D `generator_hum`.
3. **Milestone 2.3 — Dynamic Player-Bubble Mob Spawner (`20–35` Clumps), Alpha Fury & Dual Tracking System:**
   - `45m–110m` spawn / `160m` recycle-despawn bubble (`20–25` ambient in `5–7` clumps, `30–35` heat surge with Combatant / Deserter Courier / Chaos Runner split), hybrid `50m`/`25m` camp buffer, permanent Alphas with regular-farming **Alpha Fury**, 3-Clue + Acoustic tracking, Mourning-Drag (`3m`) & `14m` `+1/+2` Alpha respawn, and True Open-World total-sample siege/Act III triggers.
4. **Milestone 2.4 — Complete 10-Species Questionnaire AI, `Troop Paranoia` Matrix & Corpse Disposal:**
   - `130°` Vision Cone + LOS + stealth, local territory cells, Two-Axis `Direct Hostility` vs. `Troop Paranoia`, Corpse Drag/Hide (`[E]`) & `+$25` Incineration smoke risk, Inter-Species border interactions, parabolic `16m` canopy leaps, physical trap carry/throw, `2–4s` visible stolen-gear backfires, and every custom behavior across Species `#01` through `#10` (including Co-op Gibbon voice-exclusion mimicry, Sumatran hornet nests & canopy fall + sabotage bar, Tapanuli rope-bridge snap, Bonobo `7–10` radio-jam swarm, Chimp `<10%` stamina weapon-wrestle, Western Chimp day-cave/lateral-spear rules, Silverback `3m` bluff-charge test, and `1.35x` humble/mist-predator Mountain Gorilla Titan).
5. **Milestone 2.5 — *Far Cry 3/4* Gunplay & Stealth Verbs, Parachute Supply Drops (`+5%` Field / `45s` Theft), Dual Maps, Stacking & Dynamic Voice:**
   - Snappy `0.16s` ADS + bolt/mag viewmodel animations + hit-stagger + Slide (`Shift+C`) / Vault (`Space`) / Rear Takedown / Rock Toss (`[V]`), Camp vs. `+5%` Near-Player Parachute Smoke Crates (`45s` ape theft), Field Paper Map (`[M]`) + Powered Base Camp Digital Tracking Map, Solo belt-hooks vs. Co-op `1:1` slots + `3x` consumable stacking, and behavioral **Voice** radio pressure + `VOICE_HANDLER_SCRIPT.md` for cousin recording.
6. **Milestone 2.6 — Headless Import, Full Automated Verification Suite & Live RTX 5050 Visual/FPS Sign-Off:**
   - Add dedicated unit/integration tests covering all Dev-Session 2 systems, verify `0` errors / `0` warnings / `0` leaks, benchmark steady FPS with `25–35` active apes + dense chunked foliage on Forward+, and clean up any temporary verification scripts.
