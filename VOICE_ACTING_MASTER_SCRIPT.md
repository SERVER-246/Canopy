# CANOPY — Complete Voice Acting & Audio Direction Master Script

This document contains **every spoken line** in CANOPY across the Pre-Deployment Training Facility, Pelagus Island Campaign (Acts I–III), Dynamic Behavioral Radio Responses, AI Mimicry, and all 4 Narrated Endings.

---

## 1. File Naming, Runtime Delivery Routing & Automatic Drop-In Paths

- **In-Game Radio / Monologue Voice Lines (`RadioVoice` bus):**
  Drop `.ogg` (or `.wav`) files at **`game/assets/audio/voice/<line_id>.ogg`**. `AudioDirector.play_voice_recording(line_id)` loads them automatically with zero code edits and runs them through `RadioVoice` walkie-talkie band-pass EQ (falling back to a subtle radio squelch chirp when no `.ogg` exists yet).
- **Runtime Delivery Routing (`VoiceHandlerDirector` vs. Direct Subtitle Cues):**
  - **Voiceover-Routed (`VoiceHandlerDirector.trigger_voice_line()` -> `AudioDirector.play_voice_recording()` + `EventBus.radio_voice_line`):** Dynamic behavioral VOICE lines in Section 3.2 (`voice_cold_gun_01..03`, `voice_paranoia_01..02`, `voice_sterilize_01..02`, `voice_brush_clear_01`).
  - **Direct Radio Subtitle Cues (`EventBus.radio_voice_line.emit(...)`):** Campaign/Training/Act III/Camp milestone lines in `PelagusIslandBuilder`, `PrimateAgent`, `RaidDirector`, `ParachuteSupplyPod`, `TrainingFacilityBuilder`, `SectorInteractable`, `SanitationOperative`, `ForwardCamp`, `CampGenerator`, `CryoCooler`, and `PlayerController`. Each canonical `<line_id>` below is reserved so these direct subtitle callers can wire directly into `AudioDirector.play_voice_recording(line_id)` with zero filename ambiguity.
- **Backward-Compatible Alias Table (`VOICE_HANDLER_SCRIPT.md` vs. Master Script):**
  Where `VOICE_HANDLER_SCRIPT.md` originally used alternate filenames, **canonical IDs** below are authoritative and both filenames are documented as aliases:
  - `voice_deploy_beachhead` *(alias: `voice_intro_drop`)*
  - `voice_alpha_fury_01` *(alias: `voice_alpha_fury`)*
  - `voice_tier4_drop` *(alias: `voice_act3_cleansweep` — Tier-4 Pod & Clean Sweep order; `voice_clean_sweep_done` is the separate post-sterilization extraction confirmation)*
  - `voice_crate_stolen`, `voice_siege_start`, `voice_siege_captains`, `voice_siege_cleared`, `voice_kia_new_merc_01`, `voice_gen_low_fuel`, `voice_cryo_spoil_warn`, `voice_supply_bundle`, `sanitation_rogue_01` *(canonical across both scripts)*
- **Ending Slide Narrations:**
  Drop `.ogg` files at **`game/assets/audio/ending_<ending_num>_slide_<slide_num>.ogg`** as listed in Section 6 (loaded directly by `EndingController` via `EndingProfile`).
- **Co-op Gibbon Voice Mimicry (`PrimateBus`):**
  Drop ghostly imitated call fragments at `game/assets/audio/gibbon_mimic_voice.ogg`.

### Casting & Microphone Processing Notes
| Character | Vocal Age / Texture | Studio Mic & Performance Direction |
| :--- | :--- | :--- |
| **VOICE** *(Aethelgard Handler)* | 35–48, smooth corporate clinical baritone/alto | Calm, polished, faintly bored, terrifyingly reasonable. Like an HR call wrapped around black-ops extermination. Never raises voice until Sample 9/10 escalation — and even then keeps corporate jargon intact. |
| **CONTRACTOR #409 / #409-B** *(Protagonist)* | 30–40, gravel-dry veteran exhausted by debt | Quiet, grounded, reluctant at first (`Training`/`Act I`), shaken on KIA replacement deployment (`#409-B`), and genuinely angry once the Sample Extractor truth lands in Act III (`heartland_caves`). Speak close-mic as if inside a helmet respirator. |
| **TRAINING INSTRUCTOR** | 38–52, crisp tactical range officer | Clipped, clear, instructional cadence. Professional range safety with a hint of dark cynicism. |
| **SANITATION OPERATIVES** | 25–40, armored bio-cleanup mercenaries | Aggressive tactical helmet comms (`"Movement in the brush!"`, `"Weapons free!"`) breaking into panic when ambushed by intelligent apes (`lz_ambush`). |
| **NEWS ANCHOR / SPOKESPERSON** | Polished broadcast cadence | Clean studio TV broadcast clarity; no walkie-talkie crunch (`Ending 1` / `Ending 2` epilogues). |

---

## 2. Pre-Deployment Training Facility (`TrainingFacilityBuilder`)

> *All Training Facility cues currently emit via `EventBus.radio_voice_line.emit("INSTRUCTOR", ...)` (direct subtitle cues). Line IDs below are reserved for `AudioDirector.play_voice_recording()` integration.*

| Line ID (`assets/audio/voice/<id>.ogg`) | Trigger Condition | Text | Emotional Intent & Delivery |
| :--- | :--- | :--- | :--- |
| `train_welcome_01` | Player enters Bunker (`_ready`) | *"Welcome to Aethelgard Containment Qualification. Complete Bays 1–6 to verify field readiness before Pelagus Island drop."* | Crisp, bureaucratic orientation. No warmth, no species details. |
| `train_bay1_slide_swim` | Entering / clearing Bay 1 Mobility & Water (`RV-32`) | *"Hold [Shift] and tap [C] to slide under the overhead beam, then swim across the immersion pool to verify water transition."* | Brisk range drill direction; crisp pacing. |
| `train_bay2_brush` | Bay 2 Brush & Cover instruction | *"Slice bamboo stalks with your Machete [1], then crouch [C] inside dense fern cover until your concealment indicator engages."* | Controlled field-craft instruction. |
| `train_bay3_acoustic` | First single rifle shot in Bay 3 | *"Acoustic Range: 1 shot = YELLOW Curiosity State (guards walk to sound, NO GPS lock!). Fire 3+ rapid shots to test Red Triangulation."* | Instructional; teach discipline with loud firearms. |
| `train_bay4_pebble_takedown` | Bay 4 Distraction & Takedown (`RV-11`) | *"Toss a distraction pebble [V] to turn the sentry dummy away, then close in behind it and execute a silent Machete takedown [F / LMB]."* | Quiet, deliberate stealth coaching. |
| `train_bay5_extract` | Extracting calibration vial in Bay 5 (`RV-12`) | *"Press [X] with the Sample Extractor to pull the calibration vial, press [Q] to practice setting the Cryo-Case down, then press [E] to deposit it in the Cooler."* | Matter-of-fact gear drill; reinforces `[X]` muscle memory. |
| `train_bay6_drill` | Triggering Bay 6 Trauma pad | *"Bleed active! Apply Gauze [4], Throw Flare [Z/G], and open Dossier [J]."* | Sharp, timed drill pace. |
| `train_bay7_cqc` | Completing Bay 7 CQC retention drill | *"Bay 7 Clear: When stamina < 10% against a rusher, mash [F/E] inside 1.2s to keep your rifle!"* | Urgent tactical reminder. |
| `train_bay8_supply` | Completing Bay 8 Supply Terminal drill | *"Bay 8 Clear: [TAB] opens Supply Drops (Camp Base Price vs +5% Urgent Field Drop). Trail Cams warn if Camp is raided."* | Practical logistics briefing. |
| `train_qual_veteran` | Answering YES to Veteran FPS prompt | *"Veteran fast-track approved. Deployment Helipad is OPEN (Bays 7-9 remain optional practice)."* | Approving nod; respects veteran autonomy. |
| `train_qual_guided` | Answering NO to Veteran FPS prompt | *"Guided course selected. Complete Advanced Bays 7-9 (CQC, Supply/Sensor Terminal, Night Tunnel) to open Helipad."* | Steady, measured training officer guidance. |
| `train_qual_all_clear` | Finishing Bay 9 under guided path | *"All 9 Bays PASSED! Proceed to the Courtyard Helipad and press [E] to deploy to Pelagus Island."* | Final clearance; slight ominous pause before "Pelagus Island". |

---

## 3. "VOICE" — Pelagus Island Campaign & Dynamic Handler (`PelagusIslandBuilder`, `VoiceHandlerDirector`, `RaidDirector`)

### 3.1 Deployment, Sector Entry, Logistics, Siege & Escalation Progression

> *Note: Lines in Section 3.1 currently fire via direct `EventBus.radio_voice_line.emit("VOICE", ...)` calls in `PelagusIslandBuilder`, `PrimateAgent`, `RaidDirector`, `ParachuteSupplyPod`, `ForwardCamp`, `CampGenerator`, `CryoCooler`, and `SectorInteractable`. Reserved canonical IDs align 1:1 with `VOICE_HANDLER_SCRIPT.md`.*

| Line ID (`assets/audio/voice/<id>.ogg`) | Runtime Alias / Routing | Trigger Condition | Text | Emotional Intent & Delivery |
| :--- | :--- | :--- | :--- | :--- |
| `voice_deploy_beachhead` | Alias: `voice_intro_drop` | Landing on Beachhead (`0` samples, clearing `1`, empty logs) | *"Welcome to Pelagus Sanctuary Island. Coastal Beachhead established — the entire island stretches north to the Caldera Peak. Track Alpha signatures and relocate your Forward Camp as you push inland."* | Calm command briefing; emphasizes scale and clinical objective. |
| `voice_sector2_marsh` | Direct subtitle | First entry into Sector 2 Marshes | *"Entering Strangler-Fig Marshland Ruins — murky waist-deep water slows movement; watch the ruined radio tower and high canopy."* | Clinical reconnaissance warning. |
| `voice_sector3_caves` | Direct subtitle | First entry into Sector 3 Caves | *"Entering Deep Jungle & Hollow Limestone Caves — dense canopy blocks sunlight. Check flashlight battery before entering the caves."* | Slightly lower tone; claustrophobic caution. |
| `voice_sector4_highland` | Direct subtitle | First entry into Sector 4 Highlands | *"Entering Highland Crags & Bamboo Ridge — steep ravines and suspended rope bridge ahead. Heavy mist limits sightlines."* | Focused, brisk tactical note. |
| `voice_sector5_caldera` | Direct subtitle | First entry into Sector 5 Caldera | *"Entering Volcanic Caldera Basin — sub-10m freezing sulfur fog. Eastern Mountain Gorilla territory and Heartland Sanctuary Caves ahead."* | Serious, taut anticipation — climax territory. |
| `voice_first_contact_warning` | Direct subtitle | Seeing first unprovoked bluff (`TERRITORIAL_WARNING` pre-blood) | *"Target spotted — notice the chest-pounding and jaw baring! Classic Stage-2 Strain-09. Put it down and pull the sample!"* | Urgent manipulation: framing a defensive animal bluff as dangerous disease. |
| `voice_alpha_fury_01` | Alias: `voice_alpha_fury` | Farming regulars (`alpha_fury_stacks == 3`) | *"Careful, 409—slaughtering the troop while ignoring the Alpha is driving the Alpha into a territorial fury!"* | Irritated warning against wasting time/bullets on non-Alpha targets. |
| `voice_replacement_alpha` | Direct subtitle | Alpha carcass lost >24m cycle (`+1/+2` Promotion) | *"You lost the Alpha carcass to the jungle, 409. A new hardened Alpha with elevated awareness has claimed its territory—track it again!"* | Cold annoyance masking unease at how fast the troop adapted. |
| `voice_crate_stolen` | Canonical (`ParachuteSupplyPod`) | Uncollected supply pod pried open after `45s` | *"DAMMIT, 409! You left your Supply Crate smoking in the brush too long — an ape pried open the pod and ran off with your gear!"* | Sharp corporate frustration; blames contractor for lost crate. |
| `voice_supply_bundle` | Direct subtitle (`RV-17`) | Consolidated multi-item bundle drop ordered (`order_supply_bundle`) | *"Consolidated Aethelgard Bundle Pod inbound — multiple requisition items packed in one chute. Claim it before the smoke draws company."* | Crisp logistical confirmation. |
| `voice_gen_low_fuel` | Direct subtitle (`RV-03`) | Camp Generator drops below `15%` fuel (`fuel_sec / MAX_FUEL_SEC < 0.15`) | *"Warning, 409: Forward Camp Generator fuel below fifteen percent. Refuel soon or your Cryo-Cooler loses active chill."* | Clinical status alert; understated urgency. |
| `voice_cryo_spoil_warn` | Direct subtitle (`RV-03`) | Unpowered Cryo-Cooler with samples drops below `180s` spoilage remaining | *"Urgent: Stored Alpha samples thawing — less than three minutes until cellular spoilage! Restore Generator power or pack an Ice Pack now."* | Cold, clipped corporate urgency — protecting the investment. |
| `voice_kia_new_merc_01` | Direct subtitle (`RV-28`) | Replacement contractor `#409-B` wakes in Tent after prior contractor KIA | *"Asset 409-B online. Prior contractor was terminated in the field—surviving troops remain wary and paranoid of any unfamiliar intruder. Recover the dropped pack and resume harvesting."* | Bone-chilling corporate replacement tone; treats death as a shift change. |
| `voice_clean_survival_camp` | Direct subtitle | Relocating Camp inland unbroken (`+$250`) | *"Forward Camp frame pitched. Clean Survival Bonus credited — keep every sample chilled."* | Smooth corporate reward praise. |
| `voice_dossier_compiled` | Direct subtitle | Compiling 100% profiles at Base Terminal (`+$60`) | *"Containment Profile(s) compiled at Base Terminal (+$60 each) — Open [J] Dossier!"* | Detached analyst satisfaction (until Act III exposes lies). |
| `voice_siege_start` | Canonical (`RaidDirector`) | Sample #09 triggers 180s Night Coalition Siege | *"ALERT: Massive coalition moving on Forward Camp! Hold out for 3 minutes until the Raid Captains expose themselves, then take out the Captains!"* | High-tension tactical command. |
| `voice_siege_captains` | Canonical (`RaidDirector`) | Siege timer reaches `180s` and Raid Captains spawn | *"RAID CAPTAINS HAVE ENTERED THE CLEARING! Kill both [RAID CAPTAINS] to stop incoming waves!"* | Urgent focus on breaking the command pair. |
| `voice_siege_cleared` | Canonical (`RaidDirector`) | Both Raid Captains eliminated, unlocking Sector 5 | *"Both Raid Captains down! The coalition is breaking—raider waves halted. Ascend to Sector 5 Caldera for Sample #10!"* | Controlled triumph; pushes contractor north into Caldera. |
| `voice_tier4_drop` | Alias: `voice_act3_cleansweep` | Sample #10 triggers Act III Tier-4 Pod | *"Sample #10 verified! Tier-4 Heavy Arsenal Pod dropped at Forward Camp. Execute Protocol Clean Sweep."* | Cold mask drops completely: mission shifts openly from "samples" to extermination. |
| `voice_clean_sweep_done` | Direct subtitle | All passive Sanctuary apes sterilized (`Ending 1` path) | *"Protocol Clean Sweep confirmed. Zero heat signatures left inside Sanctuary Caves. Board the East LZ chopper for payout."* | Ice-cold satisfaction; "heat signatures" reduces living apes to numbers. |

### 3.2 Dynamic Psychological Behavioral Lines (`VoiceHandlerDirector` -> `play_voice_recording()`)

> *Every line in Section 3.2 is routed automatically through `VoiceHandlerDirector.trigger_voice_line()` -> `AudioDirector.play_voice_recording(line_id)` on the `RadioVoice` bus.*

| Line ID (`assets/audio/voice/<id>.ogg`) | Trigger Condition | Text | Emotional Intent & Delivery |
| :--- | :--- | :--- | :--- |
| **`voice_cold_gun_01`** | Aiming at calm/bluffing apes `>=25s` without shooting | *"Why is your rifle cold, 409? St. Jude Medical just flagged another final-notice collection on your file — stop staring at them and pull the trigger."* | Weaponized empathy & financial extortion. Whispered sharpness on "pull the trigger." |
| **`voice_cold_gun_02`** | 2nd Cold-Gun trigger | *"Don't let their chest-beating bluff fool you, Contractor. Stage-2 Strain-09 mimics territorial posture right before a frenzy. Put it down and pull my sample."* | Patronizing authority; gaslighting natural animal fear. |
| **`voice_cold_gun_03`** | 3rd Cold-Gun trigger | *"Aethelgard isn't paying five million dollars for wildlife photography, 409. Chamber a round or we deploy Contractor #410."* | Quiet, lethal ultimatum. Replaceable cog threat. |
| **`voice_paranoia_01`** | High local `Troop Paranoia >= 0.42` after stealth kills | *"Telemetry shows elevated agitation across the canopy — see how jumpy and paranoid that troop is? Classic Stage-3 Strain-09 cortical decay."* | Smooth corporate lie reframing intelligent grief/fear as brain rot. |
| **`voice_paranoia_02`** | 2nd High-Paranoia trigger | *"They're checking bushes and hooting at shadows because the pathogen is rotting their nervous system, 409. Keep sanitizing the sector cleanly."* | Clinical dehumanization ("sanitizing"). |
| **`voice_sterilize_01`** | Torching a dead ape corpse (`+$25`) | *"Smart move torching the carcass, 409. Incinerating dead carriers stops spore shedding — +$25 Bio-Containment bonus logged. Watch for patrols drawn to the smoke."* | Encouraging complicity; treating erasure of evidence as hygiene. |
| **`voice_sterilize_02`** | 2nd Corpse burn | *"Vector sterilized. Ash leaves zero viral load — and zero ballistic signatures for the rest of the troop to study."* | Slip of the mask ("ballistic signatures for them to study"). |
| **`voice_brush_clear_01`** | Heavy Machete clearing (`disturbance >= 0.75`) | *"Hacking clear firing lanes with that Machete? Practical, 409 — just remember the patrols notice freshly cut bamboo and won't walk down your funnel twice."* | Grudging tactical respect for player's ruthless adaptation. |
| `voice_brush_ambush` | Patrol ambushes cleared Machete funnel | *"They spotted the firing lanes you hacked through their brush, 409 — patrol ambushing!"* | Sudden alert urgency. |

---

## 4. Contractor #409 (Protagonist) & Act III Reveals

| Line ID (`assets/audio/voice/<id>.ogg`) | Trigger Condition | Text | Emotional Intent & Delivery |
| :--- | :--- | :--- | :--- |
| `protag_extractor_truth` | `[E]` Inspect Dead Alpha / Injector inside Heartland Caves | *"Wait... this Sample Extractor isn't pulling blood. It's a targeted neurotoxin injector. There was never any virus."* | Hollow disbelief -> sinking stomach dread. Quiet, close-mic breath. |
| `protag_refuse_clean_sweep` | `[E]` Clean Sweep while wounded cave apes still live (`O14`) | *"There are still wounded apes bandaging each other inside the Sanctuary Cave. I can't just sign off Clean Sweep over their bodies..."* | Broken guilt -> hardening moral resolve. |
| `protag_lz_ambush_ready` | `[E]` Rig LZ Crates & Traps after Satellite Uplink | *"Traps and stolen crates set at the LZ. The surviving apes are hitting Aethelgard's Sanitation Squad right now!"* | Grim, breathless defiance as chaos erupts at the LZ. |
| `protag_kia_respawn` | Replacement contractor `#409-B` waking inside Forward Camp Tent after prior contractor KIA (`RV-28`, `22-I`) | *(Sharp breath / chambering backup bolt-rifle)* *"Contractor #409-B boots on canvas. Prior asset's recovery pack is down by the bank — and the canopy already knows someone's here."* | Cold, wary veteran stepping into a hostile clearing. *(Non-verbal breaths/grunts also reusable with `player_hurt.ogg`.)* |

---

## 5. Sanitation Squad & Radio Disasters (Act III & Threats)

| Line ID (`assets/audio/voice/<id>.ogg`) | Character / Trigger | Text | Emotional Intent & Delivery |
| :--- | :--- | :--- | :--- |
| `sanitation_deploy_01` | Sanitation Squad / VOICE (`PelagusIslandBuilder`) | *"Aethelgard Sanitation Squad has touched down at the East Caldera LZ to oversee Protocol Clean Sweep."* | Emotionless corporate sweep cadence. |
| `sanitation_rogue_01` | VOICE (`SanitationOperative`) | *"Contractor has gone rogue! Sanitation Squad—liquidate with extreme prejudice!"* | Cold, immediate lethal authorization when player opens fire on Sanitation Squad. |
| `sanitation_ambush_01` | Sanitation Squad (`lz_ambush_crates`) | *"Contact! Contact at LZ! They're using claymores and rigged crates — fall back to the chopper! Who taught them—"* | Panic breaking through cold armor radio comms. |
| `radio_jam_static` | Bonobo troop jams `[TAB]` supply frequencies | *"KSSHHH — Frequencies flooded! Bonobos are jamming supply comms — take out the jammer!"* | Harsh static-clipped urgency. |
| `chopper_desertion_warn` | Swimming outside Pelagus island boundary | *"Warning, Asset 409: Leaving sanctuary perimeter violates Clause 9-B. Return immediately or lethal termination clears!"* | Automated cold gunship PA warning. |

---

## 6. All 14 Ending Slide Voiceovers (`game/assets/audio/ending_<X>_slide_<Y>.ogg`)

Record these **exact lines** (`EndingProfile` durations shown so voice pacing fits smoothly inside each slide):

### Ending 1: *The Mercenary's Payout* (Compliant / Bad Ending)
| Filename | Speaker | Target Max Duration | Script Line | Emotional Intent |
| :--- | :--- | :--- | :--- | :--- |
| `ending_1_slide_1.ogg` | `PROTAGONIST` | `< 6.5s` | *"Ten samples. Zero survivors. Aethelgard cleared my debt before the rotor blades even stopped spinning."* | Dead, hollow numbness over humming helicopter rotors. |
| `ending_1_slide_2.ogg` | `PROTAGONIST` | `< 6.5s` | *"I bought a quiet room three borders away. Thought the shaking in my hands would stop once the blood washed off."* | Quiet confession; haunting regret. |
| `ending_1_slide_3.ogg` | `NEWS ANCHOR` | `< 8.5s` | *"...following leaked footage of a rogue ex-soldier who slaughtered an entire UN-protected primate reserve — emergency mining rights on Pelagus Island have been granted to Aethelgard Bio-Resources..."* | Crisp, clinical TV newsroom inflection — devastating corporate betrayal. |

### Ending 2: *Last Stand in the Mud* (Rebellious / Tragic Ending)
| Filename | Speaker | Target Max Duration | Script Line | Emotional Intent |
| :--- | :--- | :--- | :--- | :--- |
| `ending_2_slide_1.ogg` | `PROTAGONIST` | `< 6.5s` | *"I couldn't pull the trigger on the caves anymore. So I aimed at the suits stepping off the chopper instead."* | Defiant, soaked with rain and adrenaline. |
| `ending_2_slide_2.ogg` | `PROTAGONIST` | `< 7.0s` | *"Turns out five million dollars buys a lot of clean-up crews. My rifle ran dry before the drones did."* | Weakening breath, bitter dark irony, acceptance. |
| `ending_2_slide_3.ogg` | `AETHELGARD SPOKESPERSON` | `< 8.0s` | *"Thanks to swift security action neutralizing the deranged gunman, Aethelgard has secured the island perimeter for emergency geological stabilization."* | Slick, rehearsed PR press-conference polish. |

### Ending 3: *The Endless Cycle* (Permadeath / Failure Ending)
| Filename | Speaker | Target Max Duration | Script Line | Emotional Intent |
| :--- | :--- | :--- | :--- | :--- |
| `ending_3_slide_1.ogg` | `VOICE` | `< 6.0s` | *"Asset unresponsive. Contract terminated under Clause 9-B."* | Flat, zero grief; flipping a switch off. |
| `ending_3_slide_2.ogg` | `NARRATOR` | `< 6.5s` | *"Nothing on the island forgot what walked in with metal and fire. They just kept the pieces."* | Low, sombre, timeless warning. |
| `ending_3_slide_3.ogg` | `VOICE` | `< 7.0s` | *"Deploying replacement contractor. Briefing Packet: Strain-09 Containment."* | Chillingly identical cheerful briefing tone — repeating the lie on #410. |

### Ending 4: *Apex Witness* (True Good Ending)
| Filename | Speaker | Target Max Duration | Script Line | Emotional Intent |
| :--- | :--- | :--- | :--- | :--- |
| `ending_4_slide_1.ogg` | `PROTAGONIST` | `< 8.5s` | *"I didn't upload their cure data. I sent every unedited frame from my helmet — Voice's orders, the fake Strain-09 diagnostics, and the toxin darts — straight to every open press node off the island."* | Fierce clarity over howling wind and modem telemetry. |
| `ending_4_slide_2.ogg` | `PROTAGONIST` | `< 8.0s` | *"When the Sanitation Squad landed to erase the evidence, they stepped into everything the jungle had learned from me — only this time, the traps weren't aimed at the canopy."* | Gripped by awe & grim poetic justice. |
| `ending_4_slide_3.ogg` | `PROTAGONIST` | `< 7.0s` | *"My tracker burned with their transport. By sunrise, UN patrol boats locked down the coast and froze Aethelgard's accounts."* | Steady exhale; weight finally shifting. |
| `ending_4_slide_4.ogg` | `PROTAGONIST` | `< 5.0s` | *"Officially, I died on Pelagus Island."* | Half-smile, quiet peace. |
| `ending_4_slide_5.ogg` | `PROTAGONIST` | `< 7.5s` | *"I'm still broke. Still running. But for once, I didn't sell out the only living things left that fought fair."* | Grounded warmth; walking free into the rain. |

---

## 7. Non-Verbal Vocalization Pool (`Procedural` Replacement)
- **Gibbon Co-op Voice Mimicry (`gibbon_mimic_voice.ogg`):** Record 3–5 eerie whispered fragments (*"Over here..."*, *"Help..."*, *"Check the ferns..."*) played dry into `PrimateBus` so the Northern White-Cheeked Gibbon uses uncanny distorted echo calls at dusk!
- **Player Exertion (`player_hurt.ogg`):** Short breathy impact grunts (`<0.25s`), kept tight so rapid multi-chimp swipes never overlap awkwardly.
