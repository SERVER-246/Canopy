# CANOPY — Complete Game Design & Production Plan

**Genre:** Open-Island Tactical Survival Horror FPS (Single-Player Core + Drop-In Shared-World Co-op)  
**Engine & Stack:** Godot 4.7.2 (Standard / GDScript) + Built-in Jolt Physics + Forward+ + GodotSteam  
**Visual Direction:** Low-Fi Gritty Retro-Tactical / Bodycam 3D (*Road to Vostok* / *Buckshot Roulette* vibe — Clean greybox foundation ready for solo creator art/audio overlay sessions)  
**Narrative Delivery:** Minimalist In-World Storytelling (Radio Handler, Unreliable HUD, Environmental Observation) + Illustrated Still-Image Slides with Voiceover Narration for Endings (Zero Cutscenes)  
**Core Setting:** A single seamless `~1.2 km × 1.2 km` isolated, UN-protected tropical-to-volcanic island reserve (*Pelagus Sanctuary Island*)  

---

## 1. High-Concept & Core Design Pillars

1. **The Bio-Hazard Lie:** You are told an engineered pathogen (*Strain-09 / "Simian Rage"*) turned the island's primate population into violent carriers. In reality, there is no virus—the primates are healthy, terrified, fiercely territorial animals defending their home while a mining conglomerate uses you to fabricate an ecological disaster.
2. **Seamless Open-World Island + Relocatable Forward Camp (Not Tower Defense):** All **5 Island Biomes** exist on **one continuous `~1.2 km × 1.2 km` rising open-world island** with zero loading screens and zero locked corridor doors. You can hike freely from Day 1—deeper regions naturally deter early entry via waist-deep marsh slow-water, dark caves, mountain crags, `<10m` volcanic sulfur fog, and deadlier primate troops. You pack up and relocate **one active Forward Camp** across 5 natural Clearing Nodes. Base defenses buy time and provide early warning—never passive automated turret farms. You must personally fight, repair, guard power, and repel raids.
3. **Genuine Adaptive Learning AI (Zero Cheese):** Primates use an online, feedback-driven learning system (Contextual Utility / Bandit Policy Weights + Observation Memory). Strategies you overuse lose effectiveness as surviving scouts report back to their troops and shift tactics permanently.
4. **Haphazard Gear Theft:** Apes don't just rush you—they steal dropped weapons, grenades, medkits, fuel, and traps, using them clumsily and unpredictably (spraying stolen rifles wildly, pulling grenade pins with teeth, overdosing on stims).
5. **Solo-First, Drop-In Co-op Ready:** Built around a tight single-player campaign where 1–3 friends can drop directly into your active world, sharing your camp, crates, and aggro.

---

## 2. Complete Storyline & Progression

### Premise & Protagonist
- **Protagonist:** An aging, debt-crushed ex-special operations contractor buried under medical and financial ruin.
- **The Contract:** **Aethelgard Bio-Resources** offers an off-the-books **$5,000,000** payout to land on *Pelagus Sanctuary Island*—an isolated, restricted UN nature reserve where Aethelgard secretly consolidated rare primate species years earlier under "conservation" permits.
- **The Corporate Lie:** Aethelgard handler **"Voice"** claims a clandestine island research post went dark after **Strain-09** leaked into the local primates. Firebombing would supposedly aerosolize the pathogen, so Aethelgard needs a solo (or small-squad) contractor on the ground to:
  1. Collect **10 Alpha Neural Samples** (one per distinct primate species/subspecies) to "synthesize a cure."
  2. Neutralize aggressive carriers threatening perimeter zones.
- **The Hidden Truth:** Pelagus Island sits directly atop one of the richest untapped heavy rare-earth mineral veins on Earth. Because it is a UN-protected ape sanctuary, Aethelgard cannot legally strip-mine it unless an "uncontainable bio-hazard" forces total emergency sterilization. You are there to manufacture a massacre—and because Pelagus is an isolated island, Aethelgard controls extraction and plans to silence you once the job is done.

### Act-by-Act Linear Campaign Flow

#### Act I: Confirmation Bias *(Sectors 1 & 2 — Samples #01 to #05)*
- **Drop-In:** You land on the coast with basic Tier-1 gear: a bolt-action rifle, machete, binoculars, Sample Extractor, canvas tent, portable Cryo-Cooler, and noisy gas generator.
- **Selling the Illusion:** When you watch primates through binoculars from a distance, they groom, forage, and vocalize normally. The moment you cross territorial boundaries, they bare teeth, shake branches, shriek, and bluff-charge. Over the radio, **Voice** frames every natural primate defense as pathology: *"Look at that jaw tremor and blind territoriality—classic Stage 2 Strain-09. Put it down and pull the sample."*
- **The Escalation:** Every kill pays Aethelgard credits to buy better camp gear and weapons. Surviving apes witness the gunfire and bodies, shifting from territorial deterrence to fear, grief, and coordinated harassment—which Voice diagnoses as *"rapid viral mutation."*

#### Act II: Attrition, Silent Raids & The Sample 9 Siege *(Sectors 3 & 4 — Samples #06 to #09)*
- **The Grind Tightens:** Moving inland into dense caves and misty highland crags, the primates begin probing your Forward Camps silently while you're out hunting. If you neglect perimeter sensors or leave the generator humming unguarded, you return to find crates looted, fuel dumped, or stored sample vials smashed.
- **The Sample 9 High-Stakes Siege (~85% Threat Spike):**
  - Securing the **9th Sample** (Western Lowland Gorilla) pushes the island's surviving primate troops past the breaking point.
  - That night triggers the **Sample 9 Siege**: a massive, unscripted-behavior multi-species night coalition assault on Forward Camp 4 (gibbons screaming to mask movement, orangutans dropping stolen fuel/rocks from overhead, chimps rushing gaps with stolen gear, gorillas smashing fences).
  - **High-Stakes Outcome (Not the Final Climax):** Designed so ~85% of unprepared or greedy runs suffer severe setbacks here. If your Cryo-Cooler is destroyed during the siege, up to 3–4 stored vials shatter or spoil, forcing you to re-harvest replacement Alphas at **+1/+2 Learned Awareness** before advancing. If you die completely, you trigger the fail-loop or retry from sector checkpoint (depending on difficulty mode). Barely surviving Sample 9 strips your ammo and breaks your camp—forcing a desperate final ascent.

#### Act III: Sample 10 Climax & "Protocol Clean Sweep" *(Sector 5 — Sample #10 & Finale)*
- **The Sample 10 Climax (The Caldera Juggernaut):**
  - You ascend into the freezing, fog-choked **Volcanic Caldera** for Sample #10: the **220+ kg Eastern Mountain Gorilla** and its silverback coalition.
  - Visibility drops under 10 meters in sulfur mist. Huge gorillas tank standard rounds, use terrain ambushes, and physically ram/ragdoll you through cover. This is the hardest mechanical boss encounter in the game.
- **Protocol Clean Sweep (The Moral Inversion):**
  - Uploading Sample #10 clears your contract milestone—and Voice immediately drops a **Tier-4 Heavy Supply Pod** (thermal scope, auto-shotgun, white phosphorus incendiaries, heavy armor) with final orders: execute **"Protocol Clean Sweep"** in the **Sanctuary Heartland Caves** to sterilize all remaining nests before extraction.
  - **The Realization (Zero Cutscenes):** With high-tier audio filters and thermal sights, it isn't a fight anymore—it's a one-sided slaughter. Through thermal optics, you don't see monsters; you see starving, limping apes huddled in caves, mothers shielding infants from white phosphorus, and chimps desperately wrapping stolen medical gauze around wounded troop members.
  - Your HUD's **"Infection Stage"** meter glitches and resets to its true backend telemetry label: **`POPULATION ERADICATION %`**.
  - Inside the final cave, you find the corpse of an Alpha you "sampled" earlier and inspect your **Sample Extractor**—revealing it isn't a blood/tissue sampler at all, but a **targeted neurotoxin injector** designed to assassinate Alphas and falsify pathogen lab tags.

---

## 3. Island Geography & The 5 Seamless Open-World Biomes

Pelagus Island is built as a **single seamless `~1.2 km × 1.2 km` rising landmass** moving **coast-to-peak** with zero loading screens, surrounded by deep ocean containment waters (`PerimeterWaterGuard` + Termination Helicopter):

| Sector | Biome Name | Environmental Hazards & Layout | Target Samples | Primary Camp Threat |
| :--- | :--- | :--- | :--- | :--- |
| **1** | **Coastal Bamboo Lowlands** | Humid coast, tall bamboo thickets, muddy trails, abandoned Aethelgard survey shack. Good sightlines; dense foliage overhead. | **#01 Siamang**<br>**#02 White-Cheeked Gibbon** | Canopy scouts tracking player footprint paths back to camp. |
| **2** | **Strangler-Fig & Marshland Ruins** | Flooded research foundations, waist-deep murky water (slows movement), towering strangler-fig root bridges and 40m canopy highways. | **#03 Bornean Orangutan**<br>**#04 Sumatran Orangutan**<br>**#06 Bonobo** | Trap tampering, aerial drops onto tent roof, walkie-talkie static jamming. |
| **3** | **Deep Jungle Brush & Hollow Caves** | Dark, sun-blocked jungle floor, giant hollow banyan trunks, tight limestone cave tunnels requiring flashlights. | **#07 Common Chimpanzee**<br>**#08 Western Chimpanzee** | Silent camp raids when hunting underground; spear thrusts through canvas tent walls. |
| **4** | **Highland Crags & Bamboo Ridge** | Steep cliff faces, narrow rope bridges, rolling mist/rainstorms, jagged ravines. *Site of the Sample 9 Siege.* | **#05 Tapanuli Orangutan**<br>**#09 Western Lowland Gorilla** | Mud/moss thermal masking; **Sample 9 Multi-Species Night Siege**. |
| **5** | **Volcanic Caldera & Heartland Caves** | Freezing high-altitude volcanic fog (<10m visibility), obsidian boulders, geothermal vents, deep inner sanctuary caverns. | **#10 Eastern Mountain Gorilla** *(Climax)* + Act III Finale | Ramming silverback charges in fog; later, **Aethelgard Sanitation Squad** at the LZ. |

---

## 4. Complete 10-Species Primate Roster & Act III Enemies

Every sample corresponds to one real biological Hominoidea branch housed on the island. Each species exists both as ambient/patrol AI in its biome and as a unique **Alpha Target** (plus replacement Alphas if samples are destroyed).

### Group A: Lesser Apes (Family Hylobatidae — Canopy Scouts)

1. **Siamang (*Symphalangus syndactylus*) — Sample #01** *(Sector 1)*
   - **Profile:** Largest gibbon (~14 kg), jet-black fur, massive inflatable throat sac.
   - **Baseline Behavior:** High-altitude emergent treetops; booms loud 3 km alarm calls when spotting movement.
   - **Alpha Encounter (*"Boomer"*):** Perches at 40–50m treetop crowns; flees rapidly by brachiating up to 55 km/h if missed.
   - **+1/+2 Replacement Adaptation:** Stops calling when hunting you. Silently shadows you overhead, swooping down to snatch keycards, loose mags, or flashlights before vanishing.

2. **Northern White-Cheeked Gibbon (*Nomascus leucogenys*) — Sample #02** *(Sector 1)*
   - **Profile:** Dimorphic—black males with white cheek tufts, golden-buff females; leaps 15m canopy gaps.
   - **Baseline Behavior:** Fast canopy decoys moving in pairs to draw gunfire and spoil aim.
   - **Alpha Encounter (*"Flash"*):** Synchronized pair—when you aim at one, the mate shrieks and shakes vines/foliage to obscure shots.
   - **+1/+2 Replacement Adaptation:** Mimics human squad whistles and incoming grenade/flare whooshes, baiting players to dive out of cover into mud or ambushes.

### Group B: Orangutans (Genus *Pongo* — Arboreal Saboteurs)

3. **Bornean Orangutan (*Pongo pygmaeus*) — Sample #03** *(Sector 2)*
   - **Profile:** Heavy (~90–100 kg), coarse reddish-brown coat, wide cheek flanges on adult males.
   - **Baseline Behavior:** Methodical tool users; test suspicious paths with long branches.
   - **Alpha Encounter (*"The Red Watchman"*):** Nests atop the ruined radio tower; pokes players off ladders with heavy poles and disarms ground traps with sticks.
   - **+1/+2 Replacement Adaptation:** Actively collects disarmed bear traps/tripwires, hauls them into trees, and drops them onto camp entrances and trail choke-points.

4. **Sumatran Orangutan (*Pongo abelii*) — Sample #04** *(Sector 2)*
   - **Profile:** Slender, longer facial hair, strictly arboreal—almost never touches ground.
   - **Baseline Behavior:** Travels through high vine networks; covers trail cameras/lamps with bark and leaves.
   - **Alpha Encounter (*"Canopy Weaver"*):** Hidden in strangler-fig crowns; drops heavy spiky fruit, rocks, and hornet nests onto players below.
   - **+1/+2 Replacement Adaptation:** Recognizes fire/fuel mechanics. Steals red jerrycans or camp propane cylinders, climbs above your Forward Camp, and drops them near campfires/generators.

5. **Tapanuli Orangutan (*Pongo tapanuliensis*) — Sample #05** *(Sector 4)*
   - **Profile:** Frizzier cinnamon coat, deep resonant long-call; dwells on steep highland cliffs.
   - **Baseline Behavior:** Ambush specialist using cliff elevation and Highland mist.
   - **Alpha Encounter (*"The Hermit"*):** Attacks only when players cross narrow rope bridges or cliff ledges—shaking rope anchors and rolling boulders down chutes.
   - **+1/+2 Replacement Adaptation:** Coats its back and nests with thick mats of wet mud and moss, defeating thermal optics in late Act II/III.

### Group C: Pan Genus (Chimpanzees & Bonobos — Pack Tacticians & Thieves)

6. **Bonobo (*Pan paniscus*) — Sample #06** *(Sector 2)*
   - **Profile:** Slender, dark face, pink lips, parted hair; walks bipedally more often than chimps.
   - **Baseline Behavior:** Matriarchal, hyper-cooperative swarm defense around marsh ruins.
   - **Alpha Encounter (*"The Matriarch"*):** Commands 10–15 troop members in flooded ruins while sub-adults blind you with stolen flashlights and spam stolen walkie-talkies to jam radio comms.
   - **+1/+2 Replacement Adaptation:** Institutes body recovery and armor scavenging—drags downed troop members out of sight and strips dead contractor vests/helmets to crudely shield nests and chests.

7. **Common Chimpanzee (*Pan troglodytes*) — Sample #07** *(Sector 3)*
   - **Profile:** Muscular (50–70 kg), immense fast-twitch strength (~1.35x human lb-for-lb), vicious canine teeth.
   - **Baseline Behavior:** Quiet border patrols; targets hands, face, and isolated players in CQC.
   - **Alpha Encounter (*"Scarface"*):** Leads a 6-chimp hunting party that steals dropped weapons and uses them haphazardly (swinging rifles as clubs or panic-spraying bursts).
   - **+1/+2 Replacement Adaptation:** Recognizes your tent as your lifeline. Splits packs in half—one group pins you 300m from camp in a firefight while the Alpha's squad silently raids camp to smash the Cryo-Cooler and pull pins on stored grenades.

8. **Western Chimpanzee (*Pan troglodytes verus*) — Sample #08** *(Sector 3)*
   - **Profile:** Dark eye mask, pale muzzle; real-world Stone-Age toolmakers (spear crafters).
   - **Baseline Behavior:** Nocturnal subterranean stalkers inside hollow banyans and limestone caves.
   - **Alpha Encounter (*"The Spear-Maker"*):** Crafts hardwood spears sharpened with teeth; ambushes from cave ledges and thrusts spears directly through canvas tent walls at night.
   - **+1/+2 Replacement Adaptation:** Lashes scavenged combat knives/glass shards onto poles and smashes stones against stolen ammo boxes or fuel drums to detonate them near players.

### Group D: Gorillas (Genus *Gorilla* — Heavy Siege & Climax Bosses)

9. **Western Lowland Gorilla (*Gorilla gorilla gorilla*) — Sample #09** *(Sector 4 — Siege Trigger)*
   - **Profile:** 160–200 kg, brownish-grey coat, auburn skull crest, broad silver saddle.
   - **Baseline Behavior:** Family protector; gives loud chest-beating warnings and bluff charges unless cornered.
   - **Alpha Encounter (*"Old Iron"*):** Capturing Sample #09 triggers the **Sample 9 Night Siege**. Rips through chain-link fencing, flips generators, and shields its chest from shotgun blasts with torn-off metal doors/scrap.
   - **+1/+2 Replacement Adaptation:** Never gives chest-beat warnings again. Approaches during thunderclaps in dead silence, pushes over trees onto fences, and hurls boulders at floodlights before charging.

10. **Eastern Mountain Gorilla (*Gorilla beringei beringei*) — Sample #10** *(Sector 5 — Combat Climax)*
    - **Profile:** Largest living primate (220+ kg), thick shaggy jet-black coat, massive jaw and pectoral muscle mass.
    - **Baseline Behavior:** High-altitude volcanic caldera guardian; moves silently through dense geothermal fog.
    - **Alpha Encounter (*"Titan of the Caldera"*):** Protected by a coalition of 3–4 massive silverbacks/blackbacks. Standard 5.56mm rounds suffer heavy damage reduction against thick pectoral/skull crest tissue—players must use heavy calibers, explosives, stuns, or flanking shots while surviving relentless ramming charges in <10m mist.
    - **+1/+2 Replacement Adaptation:** Drags dead contractor gear or supply drops into narrow volcanic passes as bait, dropping from 5m ledges directly onto anyone kneeling to loot.

### Act III Human Antagonists
- **Aethelgard "Sanitation" Operatives:** Deployed via extraction/assault gunships during the endgame if you refuse Protocol Clean Sweep or trigger the *Apex Witness* path. Equipped with ballistic armor, suppressed assault rifles, thermal recon drones, and heavy incinerators.

---

## 5. Core Gameplay Mechanics

### 5.1 Linear Forward Camp System (Non-Tower-Defense)
- Each sector provides 1–2 designated **Clearing Nodes** suitable for deploying your Forward Camp.
- **Core Structures:** Canvas Tent (healing, crafting, storage), Cryo-Cooler (holds up to 10 sample vials chilled), Portable Fuel Generator (powers Cooler + floodlights), perimeter wooden stakes/chain-link barriers, tripwire/radio alarms.
- **No Auto-Kill Turrets:** Automated turrets are **excluded** so the game stays tense and manual. Defenses slow breaches, light up dark angles, and wake/alert you—*you* must defend the perimeter with positioning and gunfire.
- **Advancing Sectors:** Once a sector's sample quota is stored and stabilized, you pack key inventory into your **Portable Cryo-Case** and hike through the sector gate to deploy the next Forward Camp.

### 5.2 Cryo-Cooler, Sample Risk & Silent Raids
- **Generator Dilemma:** The Cryo-Cooler requires power. Leaving the portable generator running keeps vials cold and camp floodlights bright, **but** its hum and exhaust raise **Base Heat**, attracting patrols from farther away. Turning it off hides your camp acoustically, starting a **spoilage countdown** (e.g., 8–10 minutes) before unchilled samples degrade—unless cooled temporarily with finite **Ice Packs**.
- **Portable Cryo-Case (Transport Risk):** Carrying fresh samples back from an Alpha kill site (or moving sectors) requires housing them in your heavy hand-carried/backpack **Cryo-Case**. Taking heavy melee slams or getting dragged by a chimp risks **vial crack warnings**, giving you limited time to reach camp and stabilize them.
- **Silent Raids (No Magic UI Popups):**
  - If you roam far from camp without defending or disguising it, stealthy apes infiltrate silently—especially if a **Siamang** tracked your footprints home.
  - You do **not** get a glowing screen alert ("BASE UNDER ATTACK!").
  - **Counter-Intel:** You only know early if you bought and wired **Radio Tripwires**, **Seismic Sensors**, or **Trail Cameras**—which transmit a realistic burst of walkie-talkie static or chime, forcing you to sprint back through the dark jungle yourself.

### 5.3 Real Adaptive Learning AI Architecture (Zero Cheese)
To genuinely prevent cheap tactics ("camping tent doorways," "mine-spamming paths," "infinite kiting with flashlights") without faking it via 2–3 scripted switches, each primate troop/species runs a **Reinforcement-Scored Utility & Policy Matrix** backed by a persistent **Island Blackboard**:

1. **Line-of-Sight & Survivor Reporting Rule (Fair Learning):**
   - The AI never cheats with psychic knowledge. Learning updates happen **only** when:
     - A primate witnesses a player tactic/weapon/trap and **escapes alive** to its troop nest, OR
     - Patrols discover a dead troop member killed by a specific weapon/trap signature (e.g., claymore blast residue, sniper wound from ridge, electrocution).
2. **Feature-Vector State Tracking (What the AI Records):**
   - **Player Combat Signatures:** `ShotgunDoorwayCamping`, `LongRangeSniperPerch`, `ExplosiveTrapDensity`, `Flashlight/LaserReliance`, `Fire/FlareUsage`, `CampAbandonmentDuration`, `ProximityVoiceNoise` (in co-op).
3. **Policy Weight Learning (Contextual Multi-Armed Bandit / Q-Update):**
   - For any encounter state `S` (e.g., *Player inside Tent*, *Player on High Ground*, *Night Camp Approach*), each primate class holds learned weights across valid tactical actions `A1..An`:
     - If `ApproachFrontDoor` results in high damage/casualties, its weight `W(S, A_front)` decays sharply via negative reward, while alternative policy weights—such as `StabThroughCanvasWall` (Western Chimp), `DropPropaneOnRoof` (Orangutan), `SmashFloodlightsFirst`, or `PinAndFlank`—gain positive exploration/exploitation weight.
   - **Anti-Cheese Decay:** Repeating the exact same kill method 3+ times causes the species' counter-tactic weight to lock in rapidly, forcing the player to constantly mix stealth, angles, traps, and loadouts.
4. **+1/+2 Replacement Continuity:**
   - If a stored Alpha sample is destroyed in a raid/siege, the replacement Alpha spawns with the **entire learned Policy Matrix** of its species intact—immediately avoiding the ambush spots and traps you used to kill the first Alpha.

#### 5.3.1 Anti-Poisoning, Performance Budgets & Anti-Spam Protections
To prevent players from overwhelming, lagging, or "tricking" the Learning AI by spamming actions (e.g., flicking flashlights 200 times, firing random shots, or dumping 30 mines in one doorway), the AI and gameplay systems enforce three protective layers:

1. **Anti-Poisoning (Filter Out Fake / Spam Inputs):**
   - **Outcome-Gated Learning Only:** The AI **never** updates weights from raw button inputs. Learning updates trigger **only on verified causal combat outcomes** (ape killed, injured, stunned, trap triggered, or raid objective succeeded/failed) combined with survivor witness or corpse inspection. Empty button spam produces zero learning signal.
   - **Encounter-Window Rate Limiting:** Cap observation commits per encounter window (e.g., max **1 update per 30–60 second fight** per tactic category). Dumping 1 trap or 20 traps in the same corridor logs as **one** "high trap risk" event.
   - **Clamped Exponential Moving Average (EMA):** Weights update smoothly (`newWeight = 0.85 * oldWeight + 0.15 * outcomeScore`) and stay clamped inside `[0.10, 1.00]`. Because weights never hit `0.00`, players cannot train apes to permanently forget basic flanking or rush instincts.
   - **Short-Term vs. Long-Term Memory Split:** *Short-Term Tactical Memory* adapts to the current 1–2 minute fight and decays quickly once a tactic stops; *Long-Term Species Policy* shifts gradually across encounters, preventing players from faking spam for 30 seconds right before switching back to their real cheese.
2. **Performance & CPU Overload Protection (Anti-Lag):**
   - **Spatial Grid Clustering:** Merge traps, dropped items, flares, and noise spikes inside 5m × 5m sector grid cells into **one** hazard node so 30 stacked mines evaluate as a single high-danger cell.
   - **Fixed-Tick Batching:** Never run learning math inside per-frame loops; push observation events into a lightweight ring buffer processed every **1–2 seconds** or when a scout regroups.
   - **Tiny Fixed-Size Policy Tables:** Roughly 10 context states × 8 tactics per species takes **under 1 KB of memory** and updates in constant `O(1)` time regardless of spam volume.
3. **In-World Gameplay Limits on Player Spam:**
   - **Habituation (Diminishing Returns):** Just like real animals, apes habituate to non-lethal spam (flare guns, flashlights, flashbangs, acoustic decoys). Repeating them builds a troop **Habituation Meter**—apes progressively ignore decoys, squint/charge straight through flares, or lock onto the exact noise source.
   - **Hard Resource Scarcity:** Finite batteries, scarce ammo, limited carry slots, and expensive Supply Pods physically restrict spam.
   - **Spam = Acoustic Dinner Bell:** Excess gunfire, blasts, and alarms spike local **Base/Zone Heat**, pulling extra patrols directly onto the spammer.

### 5.4 Player Health, Injuries & Unreliable HUD
- **Specific Trauma States:**
  - **Bleeding:** Leaves visible crimson trail on foliage/mud that chimps actively track. Requires gauze/bandages.
  - **Hand/Arm Maul:** Chimp bites prioritize hands/arms—causes aim sway and slower reload until splinted/bandaged.
  - **Tendon Tear:** Gorilla slam or fall—halves sprint speed until treated.
  - **Acoustic Stun:** Close-range gibbon screams or misfired flashbangs muffle directional audio temporarily.
- **Unreliable UI & Audio Filter:**
  - Early game HUD displays **"Strain-09 Aggression Index"** and distorts primate audio slightly deeper/harsher through your tactical comms helmet.
  - Upgrading **Audio Gear / Optics** strips the filter away—revealing terrified screams, infant calls, and mournful hoots.
  - In Act III, the HUD flickers and exposes the real counter: **`POPULATION ERADICATION %`**.

### 5.5 Drop-In Shared-World Co-op (1–4 Players)
- **Architecture:** Single-player is the complete default experience. Players can open their active campaign as a **Drop-In Session** (host-authoritative / Steam P2P) where 1–3 friends spawn directly at the current Forward Camp.
- **Shared Stakes:** Shared camp supplies, Cryo-Cooler capacity, and Aethelgard credits.
- **Primate Counter-Play in Co-op:** Loud proximity voice chat triggers gibbon/chimp triangulation. When a player hits 0 HP (**Downed**), nearby chimps grab their ankles and **drag them screaming into the dark undergrowth**, forcing teammates to track screams/blood trails before they are fatally mauled.

### 5.6 Locked Gameplay Rules (Explicit Decisions)
- **Death, Respawn & Ending 3:** Dying while your Forward Camp Tent is intact respawns you at the Tent, leaving your dropped gear and carried items at your death spot for apes to loot. Dying when your Tent has been destroyed (or failing final recovery during Sample 9/10) triggers **Ending 3 (*The Endless Cycle*)**.
- **FPS Feel:** **Grounded Tactical** — stamina-limited sprint, crouch stealth, right-click ADS, deliberate reloads, and fall damage.
- **Day/Night Cycle & Resting:** **14-Minute Real-Time Cycle** (8 minutes Day / 6 minutes Night). Resting inside the Tent speeds healing and time *only* while the camp perimeter is calm and is immediately interrupted by raids.
- **Strict Tactical Inventory:** **1 Primary slot + 1 Sidearm/Tool slot + 6 Backpack slots**. Carrying the **Portable Cryo-Case** occupies your Primary hands (restricting you to Sidearm/Tool or relying on a co-op escort).
- **Sample 9 Replacement Alpha Spawning (Hybrid):** If your Cryo-Cooler breaks during the Sample 9 Siege, **both** mechanics activate: displaced mobile/canopy troops (Chimps, Gibbons, Orangutans) migrate onto Sector 4's perimeter ridges **and** backtracking trails reopen into Sectors 1–3 so biome specialists can also be tracked in their native habitats at `+1/+2` Learned Awareness.
- **Sample 9 Siege Win Condition:** Survive a **3-minute (`180s`) onslaught** of periodic raiders until the **Raid Captains** spawn; regular raider spawns continue until all Raid Captains are eliminated, which ends the siege and unlocks Sector 5.
- **Medical Quick-Heal & Inventory Rules:** Dedicated quick-heal keys (`4` = Gauze, `5` = Splint, `6` = Stim-Pack). Starter **Machete is droppable** (dropping it disables Solo 15s knife struggle); picking up a new Primary or Sidearm automatically drops the old weapon onto the ground for apes to steal.
- **Night Atmosphere & Shaders:** Near **pitch-black night horror** (ambient `0.08`; flashlight, flares, and floodlights essential). Wire **only the functional Act III Thermal Optics shader** (with Tapanuli wet-mud `thermal_mask` stealth) during code milestones; keep greybox visuals clean for art overlay.
- **Sample 10 Caldera Climax & Weakspots:** **1 Apex Eastern Mountain Gorilla Titan + 3 Silverback Escorts**, paired with **Shop Ammo Refills** and **headshot (`2.0x`) / rear-flank (`1.6x`) weakspots carrying a 50% pierce success rate** (50% bypass chest armor; 50% glance off thick crest/shoulder tissue).
- **Camp Shop, Fence Bypass & Island Water Perimeter:** `TAB` Supply Pod radio terminal is accessible **anywhere via radio** (pods still drop loudly at camp). Primates use **species-authentic fence bypass** (Chimps/Orangutans vault or slash after brief slowdown; Gorillas smash fences in 1–2 hits). Every sector is surrounded by **deep island waters**—crossing triggers a 10s Aethelgard containment warning before a **Contract Termination Helicopter** hovers in and eliminates deserters.
- **Co-op Scaling & Downed-and-Dragged Struggle:** Dynamic **`+35%` primate count/HP scaling per additional co-op player**. Chimp down-and-drag triggers in **both co-op** (45-second teammate rescue window) **and solo** (15-second knife struggle escape window if holding a blade, before lethal mauling triggers Tent respawn or Ending 3).
- **Seamless Open-World Island & Relocatable Forward Camp:** All 5 biomes exist seamlessly on **one `~1.2 km × 1.2 km` continuous landmass**, fully open from Day 1 with zero artificial gates (natural terrain hazards, visibility, and primate threat scale organically from beachhead to caldera). You pack up and relocate **one active Forward Camp** across the 5 biome Clearing Nodes so raids, Base Heat, and the Sample 9 Siege remain focused on your active shelter.
- **Minimalist Top Compass, Dual Maps & Procedural Placeholder Audio:** Always-on minimalist top bearing compass (`N / NE / E / SE / S / SW / W / NW` + degree readout + active `[CAMP]` & clearing/Act III landmark markers), paired with a hand-held **Fold-Out Tactical Paper Map (`[M]`)** in the jungle and a **Full Digital Tracking System HUD Map** exclusively at your powered Forward Camp. Runtime synthesized placeholder SFX routed through `PrimateBus` & `RadioVoice` that automatically yields to user/cousin-supplied `.ogg`/`.wav` assets.
- **Dev-Session 2 Master Behavioral & Ecosystem Lock (37-Point Questionnaire):**
  - **Dynamic Bubble Spawning & Chaos Clumps:** Tight jungle ring (`45m–110m` out-of-sight spawn, `160m` recycle-despawn; only kills permanently reduce biome pools). `20–25` ambient apes in `5–7` clumps (`30–35` under gunfire/heat) dynamically split into Combatants (`~50%`), camp-alerting Deserter Couriers (`~20%`), and panicked Chaos Runners (`~30%`). Hybrid `50m` active / rare `25m` generator-off scavenger camp buffer; live cross-biome inter-species reactions.
  - **Earned Permanent Alphas, Alpha Fury & Mourning Drag:** Zero fixed Day-1 Alpha coordinates; hunted via combined **3-Clue Ground Trails + Acoustic/Binocular Triangulation** in **True Open-World order** (`9th` total sample triggers Sample 9 Siege; `10th` total sample triggers Act III). Active Alphas never despawn and stack **Alpha Fury** (`+HP` & `+Ferocity`) if the player loiters farming regular apes. Unextracted dead Alphas (`>3 min`) are dragged by grieving mates to a Mourning Nest; failing to recover within `1` full Day/Night cycle (`14 min`) spawns a `+1/+2` Replacement Alpha.
  - **Two-Axis `Direct Hostility` vs. `Troop Paranoia` & Corpse Disposal:** Zero-witness stealth kills trigger `0` Direct Provocation and `0` weapon learning, but missing apes build **`Troop Paranoia`** (twitchy scanning, tighter clumps, canopy bush-checks, brush-searching, and **Voice** gaslighting it as *"Stage 3 Strain-09"*). Players can **`Hold [E]` to drag/hide corpses** in ferns/water or **incinerate corpses** (`+$25` *"Vector Sterilization"* bonus + `0` weapon learning, at the cost of a `140m` smoke plume drawing patrols).
  - **Explicit 10-Species Signature Rules:** Siamang lifelong pair grief wail & rare cornered bite; Gibbon dual sightline/screech distraction + Co-op teammate voice-exclusion mimicry; Bornean 3-stage Radio Tower shove/throws + trap carry/hide & projectile throw; Sumatran `100%` arboreal hornet-nest drops, ground-crash death fall & progressive camp sabotage bar; Tapanuli Highland Rope Bridge side-rope snap + rain/fire-washable mud thermal coat; Bonobo peaceful `7–10` troop → instant radio-jamming swarm; Common Chimp rushes + random wolf-pack pincers + `<10%` stamina `[F]` weapon-retention struggle; Western Chimp daytime-cave / night-stalk ecology + low-accuracy lateral LOS spear throws; Lowland Gorilla **`3m` Silverback Bluff-Charge Test** + corrugated metal scrap shield; and `1.35x` towering Mountain Gorilla Titan (Predator-in-the-Mist combat vs. solemn humble demeanor on calm/pacifist approach).
  - ***Far Cry 3/4* Verbs, Destructible Brush, Water Biology, Hybrid Camp Move & Weather:** Sprint-Slide (`Shift+C`), Ledge Vault (`Space`), Silent Rear Takedown, Rock Toss (`[V]`); Machete cuts bamboo/vines/ferns (continuous gradual regrowth, but hacked clearings spike patrol Paranoia & violent ambushes); 3-depth water wading/swimming washes blood/burns/hornets while Chimps/Gorillas stop at deep water banks (`>1.4m`); Beacon moves heavy camp frame while player physically packs & hikes **Bedroll + Cryo-Cooler**; Camp Drop vs. **`+5%` Near-Player Parachute Drop** (`>45s` uncollected crate theft by apes); Dynamic Tropical Rainstorms & Thunder; Solo belt-hooks (`[B]`/`[X]`) vs. Co-op `1:1` slots with `3x` consumable stacking; behavioral **Voice** radio pressure lines; and `F4` Dev Inspector Suite (`DEV_FULL_INSPECTOR` switchable to clean spectator for release).

---

## 6. Supplies, Weapons, Camp Gear & Haphazard Backfire Matrix

### 6.1 Weapons & Tools (Progression by Tier)

| Tier | Item | Primary Role | What Happens When Stolen / Used by an Ape ("Haphazard Backfire") |
| :--- | :--- | :--- | :--- |
| **T1** | **Bolt-Action Rifle** | Precision starter rifle; high damage, slow cycling. | Chimp swings it by the barrel like a club, or fires single panicked shots at random angles when startled. |
| **T1** | **Machete / Combat Knife** | Silent melee, brush clearing, rope cutting. | Western Chimps lash blades onto sticks to make lethal long-reach spears. |
| **T1** | **Binoculars** | Long-range scouting; tags behaviors (framed by Voice). | Dropped/smashed if stolen; bonobos mimic holding it to eyes to mock/observe camp. |
| **T1** | **Sample Extractor** | Harvests Alpha samples (*secretly a neurotoxin dart*). | Ignored for combat; destroyed if chewed/smashed during crate raids. |
| **T2** | **Pump-Action Shotgun** | Close-quarters stopper vs. charging chimps. | Chimp pulls trigger while flailing—violent recoil blasts the ape backward while spraying random buckshot across your camp. |
| **T2** | **Suppressed 9mm / Revolver** | Quiet sidearm for killing isolated scouts silently. | Chimps rapidly dump entire magazine into canopy/ground when cornered. |
| **T2** | **Flare Gun** | Illuminates canopy; scares baseline Tier-0 apes. | Ape fires flare straight into dry bamboo/canvas tent—setting your own camp ablaze! |
| **T2** | **Tranquilizer / Shock Pistol** | Non-lethal stun for safer positioning or capture/reposition. | Ape accidentally darts itself or a fellow troop member (putting it down) or shocks nearby water puddles. |
| **T3** | **Semi-Auto Carbine / SMG** | High-volume firepower for night sieges & pack flanks. | Chimp holds trigger down continuously until mag empties—360-degree wild bullet hose from treetops. |
| **T3** | **Suppressed Marksman Rifle** | Counter-sniping highland orangutans & gibbons. | Too heavy for small apes to shoulder; dragged away and dumped into rivers/mud to deny player recovery. |
| **T4** | **Auto-Shotgun** *(Act III)* | Shreds armored threats and packed groups effortlessly. | Unusable by smaller apes due to weight unless dragged off dead player; sanitation mercs use it against you. |
| **T4** | **Heavy Assault Rifle (Thermal)** | Pierces Mountain Gorilla bulk; reveals thermal heat signatures. | Reveals the heartbreaking truth in Act III (huddled mothers, wounded chimps, Tapanuli mud-coats). |
| **T4** | **White Phosphorus Launcher** | Area-denial incendiary weapon for "Protocol Clean Sweep." | Ignites entire jungle sections; exposes horror of burning non-combatant nests. |

### 6.2 Throwables, Traps & Stolen Gear Chaos

| Item | Player Use | Ape Haphazard Backfire |
| :--- | :--- | :--- |
| **Frag Grenade** | Clears dense packs / staggers gorillas. | Chimp pulls pin with teeth—either drops it live inside your own tent or flings it erratically into branches above both sides. |
| **Flashbang** | Blinds and scatters charging troops. | Chimp triggers it inside crates, blinding itself *and* any player standing nearby. |
| **Road Flare** | Long-duration perimeter lighting. | Orangutans pick up lit flares and drop them directly onto fuel jerrycans or tent canvas. |
| **Bear Trap / Claymore** | Trail ambush & perimeter denial. | Bornean Orangutans probe with sticks, disarm or relocate traps directly outside your tent flap or onto camp roofs. |
| **Propane Tank / Fuel Jerrycan** | Powers generator; improvisational explosive. | Sumatran Orangutans haul cans 30m into trees and drop them onto campfires or lit generators. |
| **Acoustic Decoy** | Lures troops away from camp or into killzones. | Gibbons/Bonobos grab it, break the speaker or carry it behind you to lure *your* backline into an ambush. |

### 6.3 Camp Structures, Counter-Intel & Consumables
- **Camp Hardware (Bought via Aethelgard Supply Drop Pods):**
  - *Canvas Tent (Upgradeable to Reinforced Frame):* Protects against weather; vulnerable to spear stabs unless upgraded with scrap plating.
  - *Cryo-Cooler & Portable Cryo-Case:* Essential sample preservation.
  - *Portable Fuel Generator & Floodlights:* Visibility vs. acoustic Base Heat trade-off.
  - *Bamboo Stakes / Chain-Link Fence / Concertina Wire:* Buys reaction seconds against chimps; **cannot** stop a charging Silverback indefinitely.
  - *Mechanical Tripwire Flare / Radio Proximity Sensor:* Sends walkie-talkie static chirps when breached (replaces HUD magic alerts).
  - *Trail Camera:* Mountable near camp gates; view stills on hand terminal when returning.
  - *Lockable Steel Gear Locker:* Stops basic chimps from looting spares—until gorillas smash it open or Siamangs steal the key.
- **Medical & Utility Supplies:**
  - *Gauze/Bandages & Splints:* Stops bleeding and fixes hand/leg trauma (apes steal gauze to crudely wrap wounded troop mates in late acts!).
  - *Adrenaline Stim-Pack:* Instant stamina + pain ignore. **Backfire:** If a chimp rips open and chews/stabs itself with a stim-pack, it overdoses into a temporary hyper-aggressive berserk frenzy!
  - *Audio Filter Upgrade / Night Vision / Ice Packs / Generator Repair Kit.*

---

## 7. Economy & Loop Rules

- **Earning Credits:**
  - Standard Primate Kill: Small bounty (intentionally low early on to incentivize harvesting Alphas).
  - Alpha Sample Extraction: Major milestone payout (unlocks next gear tier).
  - Clean Survival Bonus: Bonus pay for finishing a sector with unbroken sample vials.
- **The Supply Pod Catch:** Purchasing gear drops an **Aethelgard Supply Pod** via parachute near your sector clearing. Its loud impact boom and beacon flare temporarily spike local primate aggro—meaning buying heavy gear during a tense night can accidentally invite an attack.

---

## 8. All Four Endings — Completely Framed (Slides + Voiceover Narration)

*All endings are delivered strictly through **illustrated still images / bodycam snapshots / dossier slides paired with voiceover narration**—zero animated cutscenes.*

### Ending 1: *The Mercenary's Payout* (Compliant / Bad Ending)
- **Trigger:** Follow all orders in Act III, complete *Protocol Clean Sweep* in the Sanctuary Heartland Caves, and board the extraction helicopter with Sample #10.
- **Slide & Narration Sequence:**
  1. **Slide 1:** *Black-and-white gunship camera angle looking down at smoking cave mouths in the volcanic basin.*  
     **Narration (Protagonist / Cold):** *"Ten samples. Zero survivors. Aethelgard cleared my debt before the rotor blades even stopped spinning."*
  2. **Slide 2:** *Warm sunlit still of a glass with melting ice on a quiet coastal balcony table; blurred palm trees and ocean.*  
     **Narration:** *"I bought a quiet room three borders away. Thought the shaking in my hands would stop once the blood washed off."*
  3. **Slide 3:** *Dark, tilted frame of a spilled drink on tile floor; a shadowy gloved figure retreating down a hallway; faint glowing TV screen in the corner.*  
     **Narration (News Anchor Audio fading over):** *"...following leaked footage of a rogue, dishonorably discharged contractor who slaughtered an entire UN-protected primate reserve—emergency mining rights on Pelagus Island have been granted to Aethelgard Bio-Resources to remediate the site..."*
  - **Outcome:** You are poisoned 6 months later. Aethelgard takes the rare-earth minerals and pins the genocide on you.

---

### Ending 2: *Last Stand in the Mud* (Rebellious / Tragic Ending)
- **Trigger:** Refuse to execute *Protocol Clean Sweep* in Act III and open fire directly on the arriving Aethelgard Sanitation Squad without hacking the satellite uplink.
- **Slide & Narration Sequence:**
  1. **Slide 1:** *Freeze-frame silhouette in pouring rain—the player firing from behind a shattered boulder against sweeping laser sights and armored mercs.*  
     **Narration:** *"I couldn't pull the trigger on the caves anymore. So I aimed at the suits stepping off the chopper instead."*
  2. **Slide 2:** *Low-angle mud-soaked first-person view—cracked helmet visor, blood pooling on black volcanic grit, a motionless ape hand nearby, and a single cautious chimp staring down from an overhanging branch.*  
     **Narration:** *"Turns out five million dollars buys a lot of clean-up crews. My rifle ran dry before the drones did."*
  3. **Slide 3:** *Corporate press briefing photo showing your redacted military ID next to staged photos of dead mercenaries; massive yellow excavators offloading onto Pelagus shoreline.*  
     **Narration (Corporate Spokesperson):** *"Thanks to swift security action neutralizing the deranged gunman, Aethelgard has secured the island perimeter for emergency geological stabilization."*
  - **Outcome:** Brave but futile. You die in the mud, and Aethelgard still erases the truth and mines the island.

---

### Ending 3: *The Endless Cycle* (Failure / Permadeath Ending)
- **Trigger:** Fail all recovery attempts / die completely during the Sample 9 Siege or Sample 10 Caldera Climax.
- **Slide & Narration Sequence:**
  1. **Slide 1:** *Overgrown wreckage of Forward Camp 4 at dawn—torn tent canvas, shattered Cryo-Cooler glowing faintly in mud.*  
     **Narration (Voice — flat, clinical):** *"Asset unresponsive. Contract terminated under Clause 9-B."*
  2. **Slide 2:** *Eerie close-up in dim blue canopy light—an adult Common Chimpanzee sitting on a fallen branch clutching your scratched rifle and cracked tactical helmet.*  
     **Narration:** *"Nothing on the island forgot what walked in with metal and fire. They just kept the pieces."*
  3. **Slide 3:** *A fresh helicopter skimming over the same green coastline, another silhouetted contractor checking a $5,000,000 briefcase file.*  
     **Narration (Voice):** *"Deploying replacement contractor. Briefing Packet: Strain-09 Containment."*
  - **Outcome:** You become a warning relic carried by the next generation of apes while Aethelgard simply sends the next desperate soldier.

---

### Ending 4: *Apex Witness* (The True Good Ending)
- **Trigger:** In Act III, inspect the dead Alpha & Sample Extractor in the caves to uncover the neurotoxin truth, **bypass Clean Sweep**, fight/sneak to the **Sector 5 Satellite Relay** to broadcast unedited bodycam footage + Voice's audio + clean biometric scans to the UN Environmental Council, **rig stolen traps/flashbang crates along the Landing Zone path** so the learning apes ambush the arriving Sanitation Squad with you, plant your **dog tags & biometric tracker on a burning corporate ATV**, steal a hazmat suit, and slip into the river rapids.
- **Slide & Narration Sequence:**
  1. **Slide 1:** *Blurry laptop/terminal screenshot showing green "GLOBAL UPLINK COMPLETE — UN ENV / PRESS MIRRORS ACTIVE" alongside raw bodycam thumbnails of healthy, terrified apes.*  
     **Narration:** *"I didn't upload their cure data. I sent every unedited frame from my helmet—Voice's orders, the fake Strain-09 diagnostics, and the toxin darts—straight to every open press node off the island."*
  2. **Slide 2:** *Chaotic night photo lit by muzzle flash and exploding corporate crates at the Landing Zone—armed mercs scrambling blindly as dark primate silhouettes drop from branches and trigger rigged mines.*  
     **Narration:** *"When the Sanitation Squad landed to erase the evidence, they stepped into everything the jungle had learned from me—only this time, the traps weren't aimed at the canopy."*
  3. **Slide 3:** *Charred wreckage of a corporate buggy with melted dog tags in ash; beside a raging whitewater river mouth, an empty torn hazmat suit snagged on driftwood.*  
     **Narration:** *"My tracker burned with their transport. By sunrise, UN patrol boats locked down the coast and froze Aethelgard's accounts."*
  4. **Slide 4:** *Peaceful wide shot—vines creeping over rusted camp fencing under bright morning sun; an orangutan and silverback resting undisturbed on the highland ridge.*  
     **Narration:** *"Officially, I died on Pelagus Island."*
  5. **Slide 5:** *Crowded, rainy mainland port street at dusk—the back of a lone figure in an old jacket blending into pedestrians, debt unpaid, pockets empty, walking away.*  
     **Narration:** *"I'm still broke. Still running. But for once, I didn't sell out the only living things left that fought fair."*

---

## 9. Finalized Engine, Tech Stack, Direction & Solo-Dev Roadmap (Godot 4)

### 9.1 Game Direction (The North Star)
- **Visual Direction:** Gritty, bleak **low-fi retro-tactical / bodycam horror** (inspired by *Road to Vostok* and *Buckshot Roulette*). Dark olive jungle silhouettes, harsh dynamic flashlight beams, thick volumetric fog in higher sectors, subtle screen-space dithering/grain, and tactile mechanical camp props (flickering generator dials, glowing Cryo-Cooler status tubes).
- **Gameplay Direction:** **Tight linear tactical survival**—never an open-world Minecraft sandbox and never an automated tower-defense simulator. Every sector forces a constant cat-and-mouse balance between noisy camp power vs. sample spoilage, scouting safely vs. getting silently raided, and adapting tactics faster than the primates learn them.
- **Narrative Direction:** **Zero cutscenes, zero lore bloat.** Story lives inside short radio lies from "Voice," raw visual behavior through binoculars/thermal scopes, and **illustrated still-image slides with voiceover narration** for the 4 endings.
- **Technical Direction:** **Single-player first, co-op-clean architecture.** All simulation (AI, timers, raids, Cryo-Cooler, physics) runs under a clean host-authoritative manager from Day 1 so drop-in Steam co-op plugs in smoothly later without rewriting core gameplay.

---

### 9.2 Finalized Godot 4 Tech Stack

| System Layer | Chosen Tech / Tooling | Role in *CANOPY* |
| :--- | :--- | :--- |
| **Core Engine & Language** | **Godot 4.6 (Standard)** + **GDScript** | Fast solo iteration; first-class compatibility with GDExtensions (`GodotSteam`, `Terrain3D`) without .NET binding friction. |
| **3D Physics** | **Built-in Jolt Physics** *(Default in 4.6)* | Stable gorilla ramming impulses, thrown grenades/props, falling fuel cans, and ragdolls without fence-clipping glitches. |
| **Renderer & Atmosphere** | **Forward+** + **`.gdshader`** | Dynamic flashlight shadows, **Volumetric Fog** (Sector 4–5 mist), low-fi dithering/bodycam filter, and Act III **Thermal Optics** (`thermal_mask` uniform for Tapanuli mud stealth). |
| **Terrain & Dense Foliage** | **Terrain3D** + **`MultiMeshInstance3D`** | GPU clipmap coast-to-caldera island terrain with Jolt colliders, plus high-FPS instanced bamboo, brush, and canopy leaves. |
| **AI Pathfinding & Canopy** | **`NavigationServer3D`** (`NavigationRegion3D` + `NavigationLink3D`) + **Custom `AStar3D` Canopy Graph** | Ground navigation with camp fence rebaking, jump/climb links onto tents/towers, plus a lightweight `Marker3D` branch graph for swinging gibbons & orangutans. |
| **Real Learning AI** | **Pure GDScript `O(1)` Policy Matrix** + **`Resource`/`JSON`** | Outcome-gated Bandit/EMA policy weights (`[0.10, 1.00]`), 5m × 5m spatial hazard grid, fixed-tick ring buffer, and persistent `IslandBlackboard` save data. |
| **Audio Twist & Voice** | **`AudioBusLayout`** (`PrimateBus` DSP) + **`AudioStreamPlayer3D`** | Early-game `PitchShift`/`Distortion`/`LowPass` effects make primate cries monstrous—then smoothly disable as audio gear upgrades. |
| **Drop-In Co-op & Steam** | **GodotSteam** + **`SteamMultiplayerPeer`** + **`SceneMultiplayer`** | `MultiplayerSpawner` / `MultiplayerSynchronizer` / `@rpc` over Steam Datagram Relay (`$0` server cost), plus Steam Voice API piped to `AudioStreamGenerator`. |
| **External Asset Pipeline** | **Blender (`.glb`)**, **Audacity / Reaper**, **Krita / GIMP**, **Git + Git LFS** | Low-poly models, 4 shared primate rigs, SFX/narration editing, ending slide artwork, and clean version control when your brother joins. |

---

### 9.3 How We Will Tackle Development (Execution Strategy)

1. **Greybox Mechanics Before Art (Prove the Fun First):**
   - Build movement, shooting, Cryo-Cooler timers, radio alarms, haphazard gun theft, and the Policy-Matrix AI using simple colored boxes/capsules first. If getting hunted and robbed by greybox chimps is already tense, adding jungle visuals later will feel incredible.
2. **Solve the 10-Species Scope With 4 Shared Blender Rigs:**
   - Do **not** rig and animate 10 separate creatures from scratch. Build **4 reusable `.glb` skeleton archetypes** in Blender and scale proportions, fur/coat shaders, audio pitches, and AI policy profiles per species:
     1. *Lesser Ape Rig* → Siamang & White-Cheeked Gibbon
     2. *Orangutan Rig* → Bornean, Sumatran & Tapanuli Orangutans
     3. *Pan Rig* → Common Chimp, Western Chimp & Bonobo
     4. *Gorilla Rig* → Western Lowland & Eastern Mountain Gorillas
3. **Separate "Player Intent" From "World Simulation" From Week 1:**
   - Keep player input (`look`, `move`, `shoot`, `interact`) strictly decoupled from `WorldAuthority` (AI brains, Cryo-Cooler state, item spawns). In single-player you run both locally; in Phase 4, co-op simply routes friends' inputs over `SteamMultiplayerPeer` to the host.
4. **Build the Learning AI as Modular Data, Not Spaghetti `if/else`:**
   - Define each species' baseline instincts, stolen-item interactions, and counter-tactics in Godot **`.tres` Resource files** (`SpeciesProfile`) rather than hardcoding 10 separate enemy scripts.

---

### 9.4 Where We Start (Step-by-Step Kickoff & 4-Phase Roadmap)

#### Step 0: Project & Workspace Setup *(Starting Point)*
1. Install **Godot 4.6 (Standard)**, **Blender**, and initialize **Git + Git LFS** inside `Canopy/`.
2. Set up the core project architecture:
   - Enable **Jolt Physics (3D)** and **Forward+** renderer.
   - Create clean folders: `scenes/`, `scripts/ai/`, `scripts/player/`, `scripts/camp/`, `scripts/weapons/`, `resources/species/`, `shaders/`, `audio/`.
   - Install **Terrain3D** (test terrain heightmap + collision) and keep **GodotSteam** documented for Phase 4 (test early local multiplayer stubs with `ENet` only when needed).
3. Configure the **`AudioBusLayout`** (`Master`, `SFX`, `RadioVoice`, and `PrimateBus` with toggleable PitchShift/Distortion/LowPass effects).

#### Phase 1: The Vertical Slice *(First Playable Milestone — Single Sector)*
Build **one compact Bamboo Lowlands test sector** with greybox/low-poly props before touching Sectors 2–5:
- **Player Core:** First-person `CharacterBody3D` controller, flashlight, binoculars, **Bolt-Action Rifle**, **Flare Gun**, and **Frag Grenade**.
- **Forward Camp Core:** Tent, **Cryo-Cooler** + noisy **Generator** (with Base Heat + spoilage timer), **Radio Tripwire**, and Supply Drop Pod call-in.
- **Enemy #1 (Common Chimpanzee Troop):**
  - Ground `NavigationAgent3D` + simple `AStar3D` tree branch hopping.
  - Working **Policy-Matrix Learning AI** + **Anti-Spam / Habituation rules** (watches doorway camping, light reliance, and trap density).
  - Working **Haphazard Gear Theft** (stealing dropped rifle/grenade/flare and firing/pulling pin unpredictably).
  - Working **Silent Camp Raid** when player leaves camp unguarded.
- *Exit Gate:* Playtest a 15-minute loop until the AI genuinely adapts to your favorite strategy and forces you to change tactics.

#### Phase 2: Full Linear Campaign & Remaining 9 Species
- Block out all **5 Linear Island Sectors** (Coast → Marsh Ruins → Caves → Highland Crags → Volcanic Caldera) using `Terrain3D` + `MultiMeshInstance3D`.
- Create the **4 shared Blender primate rigs** + variation shaders/scales for all **10 species**, plus `SpeciesProfile` resources and full Tier 1–4 weapons/traps/camp gear.
- Add the **+1/+2 Replacement Alpha** succession logic when samples break.

#### Phase 3: Climax, Moral Twist & Endings
- Build the **Sample 9 Multi-Species Night Siege** and the **Sample 10 Eastern Mountain Gorilla Caldera Climax** (heavy damage armor, fog ramming charges).
- Implement **Act III Tier-4 Thermal Scope**, neurotoxin extractor reveal, **`POPULATION ERADICATION %`** HUD glitch, Aethelgard Sanitation Squad, and all **4 narrated still-image slide endings**.

#### Phase 4: Drop-In Steam Co-op & Final Polish *(Ideal Phase for Your Brother to Join)*
- Integrate **GodotSteam + `SteamMultiplayerPeer`** (`MultiplayerSpawner`, `MultiplayerSynchronizer`, Steam lobbies/invites).
- Add co-op **Downed & Dragged** chimp rescues + proximity voice loudness triangulation.
- Final pass on low-fi bodycam/dither shaders, audio mastering, ending illustrations/voiceovers, and Steam build testing.
