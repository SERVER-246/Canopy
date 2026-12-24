# CANOPY — Master Design & Species Behavior Questionnaire (Pre-Dev-Session 2)

**How to Fill This Out:**  
You can either **edit this file directly** (mark `[x]` on choices or type notes on the `Answer:` line) **or** reply in chat by code (for example: `1.1: B, 1.2: A, 3.1a: C...`)—all at once or section-by-section.  
**Zero implication work will happen:** every answer you give here will be locked into `CANOPY_GAME_PLAN.md` and `DEV_SESSION_2_AUDIT_AND_PLAN.md` before a single line of game code is touched.

---

## Section 0: Already Locked From Our Latest Discussion
- **Dynamic Spawning:** Minecraft-style player-bubble spawning/despawning; despawning (`>210m`) recycles unkilled apes back into the living biome pool, while only actual kills permanently deplete island population.
- **Alpha Spawning:** Zero fixed Alpha spawns at start; Alphas are tracked via dynamic world clues.
- **Silent Raider Trail Encounters:** Lone scouts/small apes startle and bolt into canopy if they cross paths with you; packs (`2+` Chimps) or Gorillas abandon the camp path to ambush/fight you on the spot.
- **Supply Drop Options:** Camp Drop (Base Cost) **+** Near-Player Field Air-Drop (**`+5%` surcharge**, parachute + orange smoke).
- **Gunplay Target:** *Far Cry 3 / 4* snappy survival-action feel.
- **Debug Tool:** `F4` Free-Fly Spectator Camera included.

---

## Section 1: Minecraft-Style Dynamic Spawning, Despawning & Ecosystem Rules

**Q1.1 — Spawn & Despawn Radii Around the Player**
- `[ ] A:` Tight Jungle Ring — Spawn at `45m–110m` (always hidden behind foliage/ridges/canopy out of camera view), despawn at `160m`.
- `[ ] B:` Medium Hunting Ring — Spawn at `65m–165m` (more long-range binocular scouting), despawn at `220m`.
- `[ ] C:` Custom distances: `_______`
- **Answer: Option A is perfect but with the exception of Alphas being a permanent spawn and with time if the player loiters and spends time farming regulars instead of engaging alpha it becomes aggressive and more difficult to handle with increasing health and ferocity**

**Q1.2 — Active Ape Density Cap Around Player at One Time**
- `[ ] A:` Realistic Sparse Hunter (`4–7` ambient apes in bubble during calm exploration; up to `12–14` when gunfire/heat attracts packs).
- `[ ] B:` Busy Jungle (`8–12` ambient apes in bubble; up to `18–22` under high heat).
- `[ ] C:` Custom: `_______`
- **Answer: Ambient population will be 20-25 (spaced out with groups of 5-7 at clumps) and with gunfire/heat it becomes 30-35 also with these numbers not all will directly attack some will be deserters and run away to alert camps also fewe scared and random runners to create most chaos** 

**Q1.3 — Forward Camp Spawn-Exclusion Buffer**
- `[ ] A:` Apes never spawn *inside* `50m` of your active Forward Camp—they must spawn further out in the jungle and physically walk/swing in if attracted by Generator noise/smell.
- `[ ] B:` When Generator is OFF and you sleep/leave camp, curious scavengers can spawn right on the camp edge (`25m`).
- **Answer: Option A is perfect we need a hybrid approach for this one as both oprions provide promising interactions so A + B would be nice but A should be more prominent otherwise it overwhelms the palyer to run back all the time** 

**Q1.4 — Cross-Biome Borders & Inter-Species Interactions**
When you are near the border of two biomes (e.g., Coast & Marsh, or Jungle & Highlands):
- `[ ] A:` Species stay strictly inside their home biome boundaries (except during Sample 9 Siege / displaced migrations).
- `[ ] B:` Border overlap allowed — species can wander slightly across borders AND react to each other naturally (e.g., Chimp packs aggressively chase Gibbons/Bonobos out of fruit trees; smaller apes flee when a Silverback walks through!).
- **Answer: Option B** 

**Q1.5 — Dead Ape Corpses & Uncollected Alpha Samples**
What happens if you kill an ape (or an **Alpha**) and walk `250m+` away without extracting `[X]` the sample?
- `[ ] A:` Standard corpses despawn after `5 minutes`; **Alpha corpses NEVER despawn** and get a subtle `[DEAD ALPHA]` marker on your compass once killed so you never soft-lock.
- `[ ] B:` Realism twist — if you leave a dead Alpha unextracted for `>3 minutes`, surviving troop mates **drag the Alpha's corpse back to a mourning nest**, forcing you to follow their drag trail to extract it!
- `[ ] C:` Alpha despawns and a new healthy Alpha must be tracked again from scratch.
- **Answer: Option B with the addition if the player fails to find thedragged alpha within 1 full in-game day night cycle new alpha spawns following the +1 and +2 difficulty increase curve as we have planned** 

---

## Section 2: Earned Alpha Hunting & Tracking System

**Q2.1 — How Tracking Clues Work in Each Biome**
- `[ ] A:` **3-Clue Trail (*theHunter* style):** Random roaming **Track Signs** spawn in the biome (1: Mud footprints/knuckle-marks → 2: Fresh stripped bamboo/fruit/nest → 3: Directional territorial vocalization). Examining `[E]` each clue narrows a compass arc until Clue #3 spawns the live Alpha `80m–120m` ahead in cover.
- `[ ] B:` **Acoustic + Binocular Hunt:** Distant Alpha calls echo naturally every `60–90s` from a randomized zone in that biome; triangulating the sound and scanning with `[B]` Binoculars reveals the Alpha without needing ground `[E]` prompts.
- `[ ] C:` **Both combined** (ground tracks AND distant acoustic calls both lead you to the roaming Alpha).
- **Answer: Option C** 

**Q2.2 — Can an Alpha Escape If You Botch the Shot?**
If you find an Alpha, shoot once, and only wound or miss it:
- `[ ] A:` Depending on species—shy/canopy Alphas (Siamang, Gibbon, Orangutans) **flee rapidly across the biome leaving a blood/broken-branch trail** (and immediately learn from how you ambushed them!), while aggressive Alphas (Chimps, Gorillas) charge and fight to the death.
- `[ ] B:` All Alphas stand their ground and fight once engaged.
- `[ ] C:` All wounded Alphas try to retreat to a den/nest with bodyguards if below `25% HP`.
- **Answer: Option A with a random chance of C happening** 

**Q2.3 — Day-1 Sequence Breaking on the Open Island**
Since the `1.2 km` island has zero locked doors from Day 1, what if a player sprints straight to Sector 5 Volcanic Caldera in the first 5 minutes?
- `[ ] A:` **True Open World:** All 10 Alphas can be hunted in *any* order if you survive the terrain and firepower gap (Sample #09 simply triggers whenever your *9th total* sample is stored, and Sample #10 triggers on your *10th total* sample!).
- `[ ] B:` **Biome Exploration Open, Alpha Clues Sequential:** You can physically explore anywhere on Day 1 (and face brutal ambient Gorillas in the Caldera), **but** Alpha tracking clues for higher tiers only appear once prior tier samples are secured so Sample #10 is guaranteed to be the Eastern Mountain Gorilla Climax.
- **Answer: Option A seems more promising but Option B keeps the story in check can have creative liberty here anf maybe go with A and change on a later time** 

---

## Section 3: Complete Species-by-Species Behavior Matrix (All 10 Canon Species)

### 3.1 — Siamang (*"Boomer"* — Sample #01, Coastal Canopy)
- **Q3.1a (Combat vs. Pure Scout):** Should a Siamang **ever** bite/melee you on the ground, or should it be **100% arboreal non-combatant scout/thief** (booming `300m` throat-sac alarms that summon nearby Chimps, shaking branches, and swooping down only to snatch dropped flashlights/mags before fleeing)?
  - `[ ] A:` 100% canopy scout & thief (never melee rushes; flees if cornered).
  - `[ ] B:` Mostly canopy scout, but bites weakly if cornered on the ground.
  - **Answer: Option A seems good but we can have random occurances of Option B** 
- **Q3.1b (Mated Pair Reaction):** Siamangs mate for life. Should the Siamang Alpha travel with a **mate**, and if you kill one, what does the survivor do?
  - `[ ] A:` Emits a heartbreaking raw wail (even piercing through Tier 0 helmet filter slightly!) and frantically shadows you from treetops, booming your location to every predator nearby.
  - `[ ] B:` Flees permanently out of the area.
  - **Answer: Option A** 

### 3.2 — Northern White-Cheeked Gibbon (*"Flash"* — Sample #02, Coastal Canopy)
- **Q3.2a (Synchronized Pair Distraction):** When you aim (`RMB` ADS) at the Alpha Gibbon, how should its golden-buff mate interfere?
  - `[ ] A:` Swings across your sightline shaking dense leaf clusters/dropping twigs (causing brief camera flinch/foliage screen-block) while the Alpha leaps to a new tree!
  - `[ ] B:` Swoops behind you screeching (`Acoustic Stun` muffle) to make you spin around.
  - `[ ] C:` Both A and B.
  - **Answer: Option C** 
- **Q3.2b (Audio Mimicry — Learned `+1/+2` or Baseline?):** When Gibbons mimic sounds to trick you, what should they mimic?
  - `[ ] A:` Your Camp's **Radio Tripwire static chirp** (tricking you into thinking your camp is being raided!) + incoming grenade pin clicks.
  - `[ ] B:` Human "Hey! Over here!" voice clips (creepy in Solo, deadly confusing in Co-op!).
  - `[ ] C:` Both A and B (Radio chirps in Solo; human teammate calls in Co-op!).
  - **Answer: Option C< in Co-op we can add a function that records random voice lines from the player for confusion with and added trick that the player from whom the line was recorded never hears that increasing the confusion** 

### 3.3 — Bornean Orangutan (*"The Red Watchman"* — Sample #03, Marsh Ruins & Radio Tower)
- **Q3.3a (Solitary Temperament):** Adult male Bornean Orangutans are solitary giants. Before provocation, how should it react if you climb *its* 16m Marsh Radio Tower?
  - `[ ] A:` Gives a deep resonant "Long Call" rumble and shakes the tower framing; if you keep climbing within `5m`, uses a long wooden branch/pole to **shove you backward off the platform** (non-lethal warning shove unless fall hurts you) before turning fully hostile if you shoot!
  - `[ ] B:` Retreats to higher canopy vines immediately unless shot.
  - **Answer: Option A with sounding annoyed as we progress and throws random objects to deter more we can change the climbing range to incorporate more actions** 
- **Q3.3b (Trap Disarm & Physical Carry):** When a Bornean Orangutan probes and disarms your Bear Trap or Claymore with a stick:
  - `[ ] A:` Physically picks it up under one arm, climbs/walks toward your active Forward Camp or nearest trail choke-point, and **places it hidden in tall grass/fern brush** (shooting the Orangutan mid-carry makes it drop the trap on the spot!).
  - `[ ] B:` Throws the disarmed trap directly at you like a heavy projectile.
  - **Answer: Both Options work as and bring more life to the game so we will keep both** 

### 3.4 — Sumatran Orangutan (*"Canopy Weaver"* — Sample #04, Marsh & Fig Canopy)
- **Q3.4a (100% Arboreal Rule):** Real Sumatran Orangutans almost never touch the ground.
  - `[ ] A:` Stays **strictly in the high canopy** (`10m–16m` up)—attacks from overhead by snapping dead branches, dropping heavy spiky fruit/hornet nests (hornets blur vision & drain stamina for 6s unless you jump in marsh water!), and when killed, **plummets out of the canopy crashing through branches to the ground** so you can extract `[X]` its sample!
  - `[ ] B:` Climbs down to ground when below 50% HP.
  - **Answer: Option A** 
- **Q3.4b (Camp Sabotage Specialty):** What should its signature camp interaction be?
  - `[ ] A:` Sneaks over camp via treetops to **stuff mud/leaves over your Trail Cameras & Floodlights** (blinding them without setting off ground tripwires!), and at `+1/+2` Awareness steals fuel jerrycans/propane to drop onto lit generators.
  - `[ ] B:` Steals weapons from camp tables.
  - **Answer: Both with a time progression bar to keep things interesting** 

### 3.5 — Tapanuli Orangutan (*"The Hermit"* — Sample #05, Highland Crags & Rope Bridge)
- **Q3.5a (Rope Bridge Ambush):** When you cross the narrow Highland Rope Bridge while Tapanuli is provoked/active:
  - `[ ] A:` Shakes the bridge anchor ropes violently (swaying bridge + camera roll so you must crouch/hold steady) and **rolls boulders down cliff chutes**—does NOT sever the bridge completely.
  - `[ ] B:` Can actually **untie/snap one bridge rope** after 10 seconds of warning creaks, tilting the bridge sideways until repaired with a Repair Kit!
  - **Answer: Option B** 
- **Q3.5b (Wet Mud Thermal Camouflage):**
  - `[ ] A:` Only coats itself in wet mud/moss at `+1/+2` Learned Awareness (or after seeing you use Thermal/Flares), and heavy rain / fire strips the mud off.
  - `[ ] B:` Always mud-coated in Highland mist from the start so Thermal Optics never spot it easily.
  - **Answer: Option A** 

### 3.6 — Bonobo (*"The Matriarch"* — Sample #06, Flooded Marsh Ruins)
- **Q3.6a (Matriarchal Troop Contrast vs. Chimps):** Real Bonobos are peaceful/cooperative until one member is harmed—then the *entire matriarchal troop* swarms together defensively!
  - `[ ] A:` Largest troop size on the island (`7–10` together in Marsh Ruins). Completely non-aggressive curiosity (even mimicking waving/peering through stolen binoculars!) until you shoot ONE—instantaneously triggering all `7–10` to scream in unison, blind you with stolen flashlights, jam radio comms, and rush from every angle while dragging wounded mates behind cover to bandage them!
  - `[ ] B:` Smaller packs (`3–4`) behaving similar to Chimps.
  - **Answer: OPtion A is perfect and feels more complex given the increased spawn rate and group update I gave in a previous point** 
- **Q3.6b (Radio Comms Jamming):** While Bonobos are spamming stolen walkie-talkies nearby:
  - `[ ] A:` Blocks `[TAB]` Radio Supply Drops & fills radio subtitles with eerie chattering static until you silence/scatter the jammer ape!
  - `[ ] B:` Visual/audio static flavor only (still lets you buy pods).
  - **Answer: Option A** 

### 3.7 — Common Chimpanzee (*"Scarface"* — Sample #07, Deep Jungle & Border Patrols)
- **Q3.7a (Signature Hunting & Pack Behavior):**
  - `[ ] A:` Roams in silent single-file patrols (`3–5` chimps); once provoked, uses **wolf-pack pincer flanking** (1–2 bark loudly in front to hold your aim while 2 crouch-sprint silently through tall ferns behind you!), prioritizes **stealing dropped guns** and **ankle-dragging downed players**.
  - `[ ] B:` Direct fast rush in groups without silent flankers.
  - **Answer: Mostly Option B but with random encounter of option A** 
- **Q3.7b (CQC Injury Priority):** In real life (and our Shark-vs-Chimp inspiration!), chimps viciously target **hands, face, and limbs**:
  - `[ ] A:` Close-range chimp leaps have a chance to **knock/wrestle your Primary Rifle out of your hands onto the mud** if your stamina is `0` (forcing a desperate Machete/Sidearm draw before another chimp snatches your rifle!).
  - `[ ] B:` Stick to `Hand Maul` (slower reload + aim sway) + `Bleeding` only—never disarm held weapon unless player dies or presses `Q`.
  - **Answer: Option A adds realism but can be more difficult and to manage but Option B is way to simple so we can have a hybrid setup** 

### 3.8 — Western Chimpanzee (*"The Spear-Maker"* — Sample #08, Dark Limestone Caves & Night)
- **Q3.8a (Day/Night & Cave Ecology):**
  - `[ ] A:` By **Day**, found ONLY inside dark Limestone Caves & hollow banyan interiors (hiding from sun); at **Night**, emerges into the surrounding jungle to stalk camp perimeters!
  - `[ ] B:` Active outdoors day and night in Sector 3.
  - **Answer: Option A** 
- **Q3.8b (Crafted Hardwood Spears):** How should Western Chimps use their teeth-sharpened spears?
  - `[ ] A:` **Both** silent long-reach melee thrusts (including stabbing through unreinforced Tent canvas if you try to sleep `[H]` during a night stalk!) **AND** throwing spears from dark cave ledges (`18m` range, sticks visibly into trees/shields!).
  - `[ ] B:` Melee & Tent-wall thrusts only (no thrown javelins).
  - **Answer: Option A but the throw has a low accuracy plus it should not lead to easy discovery of the cave by tracking the trajectory also it should not be a wall bang snipe** 

### 3.9 — Western Lowland Gorilla (*"Old Iron"* — Sample #09, Highland Ridge & Siege Trigger)
- **Q3.9a (Realistic Silverback Bluff Charge Test!):** In real wildlife encounters, a Silverback bluff-charges to test if you are a threat—running makes it flatten you, while standing still & lowering eyes/weapon makes it stop short!
  - `[ ] A:` **YES — Include the Bluff-Charge Test!** Before Lowland Gorillas are provoked, if you get close, the Silverback roars and thunder-charges straight at you stopping `3m` from your face: if you **don't shoot and back away slowly**, it lets you live! If you **sprint in panic or fire**, it Ragdoll-Rams you sky-high!
  - `[ ] B:` Simpler stationary chest-beat bluff only.
  - **Answer: Option A is perfect** 
- **Q3.9b (Ballistic Protection & Scrap Shield):**
  - `[ ] A:` Thick brow/pectoral muscle shrugs off light rounds (`0.25x` pistol/SMG frontally), and once provoked/adapted, rips corrugated metal sheets from ruins to hold in front of its chest while advancing (`0.10x` frontal damage until staggered by explosives, shotgun legs, or flanking!).
  - `[ ] B:` Natural muscle resistance only (no carried metal scrap shields).
  - **Answer: Option A** 

### 3.10 — Eastern Mountain Gorilla (*"Titan of the Caldera"* — Sample #10, Volcanic Climax)
- **Q3.10a (Fog Boss Fight Style):** How should the Titan + 3 Silverback Coalition fight inside Sector 5's `<10m` volcanic sulfur mist?
  - `[ ] A:` **Predator-in-the-Mist Hit-and-Run:** You hear ground-shaking footsteps & low rumbles circling in the `<10m` fog; one Silverback burst-charges out of the mist from a flank while another hurls obsidian boulders or drops from caldera ledges—retreating back into the fog between charges so you can't just stand and mag-dump!
  - `[ ] B:` Continuous head-on arena brawl once spotted.
  - **Answer: Option A also this alpha will be a titan so we can have it with increased size and look more threatening but with a humble nature and behaviour that players can find and feel if they take the pacifist path** 

---

## Section 4: Learning AI Senses, Stealth & Witness Elimination

**Q4.1 — Zero-Witness Stealth Kills (Rewarding Clean Tactical Play!)**
If you silently kill an isolated scout or small group (e.g., Suppressed Pistol headshot or stealth Machete takedown) with **ZERO surviving witnesses** AND hide/leave no discovered body:
- `[ ] A:` **Zero AI Learning & Zero Troop Provocation!** Because nobody survived to report back and no patrol found the corpse yet, the species' `PolicyMatrix` and hostility do **NOT** escalate—rewarding true *Far Cry* ghost stealth!
- `[ ] B:` Species still slowly senses missing members and raises caution slightly.
- **Answer: Option A with Option B as having clean kills will not trigger provocation but will make it so like the AI will start to find why troops are going missing not a straight way but in way that can be related to animals and how they move through the jungle, more like a matrix that will represent that the AI knows something is wrong but can not exactly pin it on the player this will give that paranoid sense and weary animals which the company can use to insight the player into saying that these are the effects of the mishap (can be made more detailed and discussion can be done on it hope my answer give the idea and direction)** 

**Q4.2 — Hiding / Disposing of Primate Corpses**
Should players be able to drag dead standard ape bodies into **deep brush or marsh/ocean water** so passing patrols don't discover the corpse and learn which weapon killed it?
- `[ ] A:` Yes (`Hold [E]` to drag light/medium corpses into tall ferns or water!).
- `[ ] B:` No need—keep corpses where they fall (patrols learn if they stumble across them).
- **Answer: Option A is perfect for a true clear silent killing route we can add an incetive by giving that destroying the dead body and framing it as clearing the virus or something, having this function would provide a more inclusive and deeper dive in the game; also since other patrols are also around player can be discovered while in the act this will increase the attention to details and also the paranoia state for the player as well because they will never know if the hidden body will be found and they will be connected to it and burning bodies wil also attract other patrols so it would be constant thing to manage although if a no surviour kill is made and player leaves without being seen near the scene they will not directly be triggering the hostility but will trigger the paranoia for the AI also it would add more character and a unique twist (Can be discussed if needed more)** 

---

## Section 5: Far Cry 3/4 Movement, Stealth & Water Mechanics

**Q5.1 — New *Far Cry 3/4* Movement & Stealth Moves**
Which of these modern FPS verbs do you want added to `PlayerController`? *(Select any combination)*
- `[ ] A:` **Sprint-to-Crouch Slide** (`Shift` sprint + `C` slides low into fern cover!).
- `[ ] B:` **Ledge Mantle / Vault** (`Space` while facing chest-high rocks, ruins, fallen logs, or breached fences climbs smoothly over them!).
- `[ ] C:` **Silent Rear Machete Takedown** (approaching an unalerted small/medium ape crouched from behind lets `[F/LMB]` perform an instant silent kill!).
- `[ ] D:` **Throw Rock / Distraction Pebble** (unlimited free silent rock toss `[V]` to make a scout turn its back so you can sneak past or line up a clean bow/rifle shot!).
- **Answer: All these are the things that I feel will suit the gameplay as it is based in the jungle and covers all the aspects of hunting adn cleaning with the agility and these tricks showing that the player is actually an army veteran not a play pretend story** 

**Q5.2 — Machete Cutting Real Jungle Brush**
- `[ ] A:` Swinging the Machete cuts down **bamboo stalks, hanging vines, and thick fern bushes** in front of you—letting you physically clear firing lanes around your Forward Camp or hack shortcuts through dense brush! *(Cut foliage regrows after 1–2 in-game days.)*
- `[ ] B:` Keep foliage non-destructible.
- **Answer: Option A with the cut foilage slowly growing with in-game time not 1 or 2 days big trees will stay non-destructive but this clearing of foilage will bring in the attention of the patrols, also increasing the chance of random violent ambush due to increasing paranoia and clearing of jungle at an unnatural rate which will lead to a more complex PVE interactions** 

**Q5.3 — Water Gameplay Interactions (Beyond Wading & Swimming)**
- `[ ] A:` Entering waist-deep or swimming water **washes off active blood trails** (stopping Chimps from scent-tracking you!) and extinguishes fire/WP burns, **BUT** swimming (`>1.3m` depth) holsters your Primary Rifle (Sidearm/Machete only or unarmed while swimming) and makes splashing noise!
- `[ ] B:` Simpler wading/swimming movement only without blood-washing or weapon holstering.
- **Answer: Option A** 

**Q5.4 — Can Primates Enter Water?**
- `[ ] A:` **Biologically accurate!** Real Great Apes (Chimps, Gorillas, Orangutans) **cannot swim naturally** (high muscle density—they sink in deep water!), though **Bonobos & Orangutans wade confidently in waist-deep (`<1.0m`) marsh water**. Deep water (`>1.4m` rivers/ponds) stops Chimp/Gorilla chases on the bank—where they hurl rocks/spears at you or wait to ambush where you climb out!
- `[ ] B:` Let all apes wade/swim anywhere.
- **Answer: Option A** 

---

## Section 6: Forward Camp Relocation, Weather & Supply Drops

**Q6.1 — How Forward Camp Relocation Physically Works**
When moving your ONE active Forward Camp from Clearing 1 (`Coast`) to Clearing 2 (`Marsh`):
- `[ ] A:` **Convenient Beacon Redeploy:** Walk to `[C2]` Clearing Beacon anytime and press `[E]`—your Forward Camp packs & transfers cleanly to `[C2]` (with a 3-second setup fade/sound).
- `[ ] B:` **High-Stakes Physical Pack & Hike:** You must first press `[E] Pack Camp` at `[C1]` (leaving you **without a Tent respawn** during the dangerous hike through the jungle!) and physically carry your camp pack to `[C2]` to pitch it!
- **Answer: a combination of A and B as moving the bed and cryo cooler is the player's responsibility for them to manage rest of the structure can be moved via the beacon redeploy** 

**Q6.2 — Can Apes Steal From an Uncollected Supply Drop Crate?**
When your Parachute Supply Crate (`Camp Drop` or `+5%` `Near-Player Drop`) hits the ground trailing orange smoke:
- `[ ] A:` **Yes!** If you take too long (`>45 seconds`) while provoked apes are nearby, Chimps/Orangutans attracted by the smoke can pry open the drop crate and **steal your newly bought weapon/grenades**!
- `[ ] B:` Drop crate stays locked with an Aethelgard biometric seal until *you* open it—apes only ambush around the smoke to jump *you* when you come to claim it!
- **Answer: Option A** 

**Q6.3 — Dynamic Tropical Rainstorms & Weather**
- `[ ] A:` Add dynamic **Tropical Rainstorms & Thunder** (cycles naturally across the 14-min day/night: rain patters on leaves, muffles player footsteps for stealth, reduces visibility slightly, and lets adapted Lowland Gorillas mask their approach with thunderclaps!).
- `[ ] B:` Keep clear/misty dry weather only per biome.
- **Answer: Dynamic weather will be a lot more work and challenging but they feel like a good addition** 

**Q6.4 — Navigation: Compass Only vs. Hand-Drawn Paper Map (`[M]`)**
- `[ ] A:` Keep **Minimalist Top Compass** + add a physical **Fold-Out Tactical Paper Map (`[M]`)** held in your hands (no GPS player arrow—shows island topography, the 5 Clearing Nodes, rivers/caves, and pencil-circles regions where you've found Field Logs or Alpha clues!).
- `[ ] B:` Minimalist Top Compass ONLY (no map screen at all).
- **Answer: Option A with a full hud map and a digital tracking system available at base camp only** 

---

## Section 7: Inventory, Economy & `F4` Developer Inspector

**Q7.1 — Consumable Stacking in the 6-Slot Backpack**
Right now `Binoculars` + `Sample Extractor` take 2 of your 6 slots, leaving only 4 individual slots for Gauze, Splint, Flares, Traps, and Fuel.
- `[ ] A:` Move `Binoculars` & `Sample Extractor` onto **permanent belt utility hooks** (`[B]` and `[X]` always carried, freeing all **6 Backpack slots** for real tactical gear!) AND allow small items (`Gauze`, `Road Flares`, `Frag Grenades`) to stack up to **`2–3` per slot**!
- `[ ] B:` Keep strict 1-item-per-slot with Binoculars/Extractor taking 2 slots.
- **Answer: Option A but in co-op we will chnage it to a 1 to 1 per slot with only same items stacking up to 3 obviously not stacking fire arms or key items** 

**Q7.2 — Voice's Psychological Pressure When You Refuse to Shoot Peaceful Apes**
If you spot an Alpha or troop in Act I, observe their natural bluffing, and walk away without shooting for 1–2 minutes:
- `[ ] A:` **Voice** radios in with manipulative corporate pressure (*"Why is your weapon cold, 409? St. Jude Medical just flagged another overdue notice on your file—pull the trigger and get my sample"*), reinforcing why a desperate contractor caves in.
- `[ ] B:` Keep Voice quiet until combat or biome entry.
- **Answer: Option A with various lines changing according to the gameplay and player behaviour we can add a more immersive experience here( can be discussed and elaborated more upon (Will give my cousin to actually work and record lines so as not to just free load on us)** 

**Q7.3 — What Extra Debug Powers Do You Want Inside `F4` Free-Fly Spectator Mode?**
- `[ ] A:` Full Inspector Suite while in `F4` (`WASD/Space/Ctrl` + `Mouse Wheel` fly speed + `F2` toggle fog + `F6` toggle Day/Night/Rain + `F7` show live 3D wireframe Spawn/Despawn rings & Ape Vision Cones + `F8` test-spawn an ape in front of camera!).
- `[ ] B:` Simple clean floating camera + speed wheel + fog toggle only.
- **Answer: Option A while we are in development but will switch it to option B for final stages** 
