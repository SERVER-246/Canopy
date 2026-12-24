# CANOPY — "VOICE" (Aethelgard Corporate Radio Handler) Recording Script

**Role:** **"VOICE"** — Senior Operations Handler, Aethelgard Bio-Resources  
**Character Brief:** Calm, clinical, subtly manipulative corporate-military handler speaking to desperate debt-crushed ex-special ops mercenary `Contractor #409` (and replacement `Asset #409-B` after KIA). Never yells cartoonishly in Act I—sounds professional, detached, and coldly persuasive, framing every natural animal behavior (chest-beating bluffs, grief, paranoia) as *"Strain-09 viral pathology."*  
**Technical Magic (Easy Home Mic Setup!):**  
You do **NOT** need to add radio static effects yourself! Record clean dry takes in Audacity/phone/USB mic and save as `.ogg` (or `.wav`) inside:
`game/assets/audio/voice/<filename>.ogg`  
Godot's **`RadioVoice`** bus automatically applies a military walkie-talkie Band-Pass EQ + subtle comms overdrive in real time!

> **Canonical ID Harmony Note:** Every filename below matches the canonical IDs in `VOICE_ACTING_MASTER_SCRIPT.md`. Where earlier drafts used alternate filenames (`voice_intro_drop.ogg`, `voice_alpha_fury.ogg`, `voice_act3_cleansweep.ogg`), the legacy filename is listed as a backward-compatible alias—save under the canonical name first.
> - **Dynamic (`VoiceHandlerDirector`):** Sections 1–3 below play directly via `AudioDirector.play_voice_recording(line_id)`.
> - **Milestone / Radio Subtitle Cues:** Sections 4–6 below match direct `EventBus.radio_voice_line` subtitle triggers and are ready for `play_voice_recording(line_id)`.

---

## 1. Psychological Pressure — Cold Weapon / Refusal to Shoot Peaceful Apes (`Q7.2`)

| File Name to Save | Delivery Tone | Exact Line to Record |
| :--- | :--- | :--- |
| `voice_cold_gun_01.ogg` | Cold, quiet corporate threat | *"Why is your rifle cold, four-oh-nine? St. Jude Medical just flagged another final-notice collection on your file... stop staring at them and pull the trigger."* |
| `voice_cold_gun_02.ogg` | Clinical, reassuringly deceptive | *"Don't let their chest-beating bluff fool you, Contractor. Stage-Two Strain-Nine mimics territorial posture right before a frenzy. Put it down and pull my sample."* |
| `voice_cold_gun_03.ogg` | Impatient, icy | *"Aethelgard isn't paying five million dollars for wildlife photography, four-oh-nine. Chamber a round, or we deploy Contractor four-ten."* |

---

## 2. Paranoia Gaslighting — Framing Stealth Kills as "Viral Brain Rot" (`Q4.1`)

| File Name to Save | Delivery Tone | Exact Line to Record |
| :--- | :--- | :--- |
| `voice_paranoia_01.ogg` | Analytical, gaslighting | *"Telemetry shows elevated agitation across the canopy. See how jumpy and paranoid that troop is? Classic Stage-Three Strain-Nine cortical decay."* |
| `voice_paranoia_02.ogg` | Detached, encouraging | *"They're checking bushes and hooting at shadows because the pathogen is rotting their nervous system, four-oh-nine. Keep sanitizing the sector cleanly."* |

---

## 3. Corpse Disposal ("Vector Sterilization") & Jungle Clearing (`Q4.2` & `Q5.2`)

| File Name to Save | Delivery Tone | Exact Line to Record |
| :--- | :--- | :--- |
| `voice_sterilize_01.ogg` | Approving, pragmatic | *"Smart move torching the carcass, four-oh-nine. Incinerating dead carriers stops spore shedding—twenty-five dollar containment bonus logged. Watch for patrols drawn to the smoke."* |
| `voice_sterilize_02.ogg` | Low, knowing | *"Vector sterilized. Ash leaves zero viral load... and zero ballistic signatures for the rest of the troop to study."* |
| `voice_brush_clear_01.ogg` | Dry tactical observation | *"Hacking clear firing lanes with that machete? Practical, four-oh-nine—just remember the patrols notice freshly cut bamboo, and they won't walk down your funnel twice."* |
| `voice_brush_ambush.ogg` | Sudden alert urgency | *"They spotted the firing lanes you hacked through their brush, four-oh-nine—patrol ambushing!"* |

---

## 4. Campaign Milestones, Sector Entries, Alpha Fury & Replacement Alerts

| Canonical File Name (Alias) | Delivery Tone | Exact Line to Record |
| :--- | :--- | :--- |
| `voice_deploy_beachhead.ogg` *(alias: `voice_intro_drop.ogg`)* | Crisp mission briefing | *"Welcome to Pelagus Sanctuary Island. Coastal Beachhead established—the entire island stretches north to the Caldera Peak. Track Alpha signatures and relocate your Forward Camp as you push inland."* |
| `voice_sector2_marsh.ogg` | Clinical recon warning | *"Entering Strangler-Fig Marshland Ruins—murky waist-deep water slows movement; watch the ruined radio tower and high canopy."* |
| `voice_sector3_caves.ogg` | Lower, cautious tone | *"Entering Deep Jungle and Hollow Limestone Caves—dense canopy blocks sunlight. Check flashlight battery before entering the caves."* |
| `voice_sector4_highland.ogg` | Focused, brisk tactical note | *"Entering Highland Crags and Bamboo Ridge—steep ravines and suspended rope bridge ahead. Heavy mist limits sightlines."* |
| `voice_sector5_caldera.ogg` | Serious, taut anticipation | *"Entering Volcanic Caldera Basin—sub-ten-meter freezing sulfur fog. Eastern Mountain Gorilla territory and Heartland Sanctuary Caves ahead."* |
| `voice_first_contact_warning.ogg` | Urgent manipulation | *"Target spotted—notice the chest-pounding and jaw baring! Classic Stage-Two Strain-Nine. Put it down and pull the sample!"* |
| `voice_alpha_fury_01.ogg` *(alias: `voice_alpha_fury.ogg`)* | Urgent tactical warning | *"Careful, four-oh-nine—slaughtering the troop while ignoring the Alpha is driving that Alpha into a territorial fury."* |
| `voice_replacement_alpha.ogg` | Cold annoyance masking unease | *"You lost the Alpha carcass to the jungle, four-oh-nine. A new hardened Alpha with elevated awareness has claimed its territory—track it again!"* |
| `voice_clean_survival_camp.ogg` | Smooth corporate praise | *"Forward Camp frame pitched. Clean Survival Bonus credited—keep every sample chilled."* |
| `voice_dossier_compiled.ogg` | Detached analyst satisfaction | *"Containment Profiles compiled at Base Terminal—plus sixty dollars each. Open your J Dossier to review tactical counters."* |

---

## 5. Camp Logistics, KIA Replacement (`RV-28`) & Spoilage Alerts (`RV-03`, `RV-17`)

| Canonical File Name | Delivery Tone | Exact Line to Record |
| :--- | :--- | :--- |
| `voice_crate_stolen.ogg` | Sharp frustration | *"Dammit, four-oh-nine! You left your Supply Crate smoking in the brush too long—an ape pried open the pod and ran off with your gear!"* |
| `voice_supply_bundle.ogg` | Crisp logistical confirmation | *"Consolidated Aethelgard Bundle Pod inbound—multiple requisition items packed in one chute. Claim it before the smoke draws company."* |
| `voice_gen_low_fuel.ogg` | Clinical status alert | *"Warning, four-oh-nine: Forward Camp Generator fuel below fifteen percent. Refuel soon or your Cryo-Cooler loses active chill."* |
| `voice_cryo_spoil_warn.ogg` | Cold, clipped corporate urgency | *"Urgent: Stored Alpha samples thawing—less than three minutes until cellular spoilage! Restore Generator power or pack an Ice Pack now."* |
| `voice_kia_new_merc_01.ogg` | Bone-chilling corporate detachment | *"Asset four-oh-nine-B online. Prior contractor was terminated in the field—surviving troops remain wary and paranoid of any unfamiliar intruder. Recover the dropped pack and resume harvesting."* |

---

## 6. Sample 9 Night Siege & Act III Betrayal (`Clean Sweep`)

| Canonical File Name (Alias) | Delivery Tone | Exact Line to Record |
| :--- | :--- | :--- |
| `voice_siege_start.ogg` | High-tension command | *"Alert: massive coalition moving on Forward Camp! Hold out for three minutes until the Raid Captains expose themselves, then take out the Captains!"* |
| `voice_siege_captains.ogg` | Urgent target priority | *"Raid Captains have entered the clearing! Kill both Raid Captains to stop incoming waves!"* |
| `voice_siege_cleared.ogg` | Controlled triumph | *"Both Raid Captains down! The coalition is breaking—raider waves halted. Ascend to Sector Five Caldera for Sample Ten!"* |
| `voice_tier4_drop.ogg` *(alias: `voice_act3_cleansweep.ogg`)* | Ice-cold mask-off corporate order | *"Sample Ten verified. Tier-Four Heavy Arsenal Pod dropped at Forward Camp. Execute Protocol Clean Sweep."* |
| `voice_clean_sweep_done.ogg` | Clinical satisfaction | *"Protocol Clean Sweep confirmed. Zero heat signatures left inside Sanctuary Caves. Board the East LZ chopper for payout."* |
| `sanitation_rogue_01.ogg` | Immediate lethal authorization | *"Contractor has gone rogue! Sanitation Squad—liquidate with extreme prejudice!"* |
| `ending_3_slide_1.ogg` *(in `assets/audio/`)* | Flat, zero grief | *"Asset unresponsive. Contract terminated under Clause Nine-B."* |
| `ending_3_slide_3.ogg` *(in `assets/audio/`)* | Cheerfully identical lie | *"Deploying replacement contractor. Briefing Packet: Strain-Nine Containment."* |
