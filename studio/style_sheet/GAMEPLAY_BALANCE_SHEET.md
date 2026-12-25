# CANOPY — Authoritative Gameplay, Balance & Economy Sheet

**Status:** Locked Weekend Sprint Specification (`Godot 4.7.2` · `518+` Headless Regression Baseline).

---

## 1. Normalized Survival Clocks & Resource Tension

All world, AI, and camp timers anchor to **one unified `24-minute` (`1,440s`) real-time clock** (retiring all legacy `14m` / `840s` references):

| Parameter | Locked Value | Design & Tension Purpose |
| :--- | :--- | :--- |
| **`DAY_DURATION_SEC`** | **`1,080.0s` (`18 min`)** | Smooth continuous Dawn -> Sunlit Day -> Golden Dusk stealth window. |
| **`NIGHT_DURATION_SEC`** | **`360.0s` (`6 min`)** | Tense lunar night across 5 Moon Phases (`Full Silver`, `Waxing`, `Waning`, `New Blackout`, `Blood Eclipse`). |
| **`FULL_CYCLE_SEC`** | **`1,440.0s` (`24 min`)** | Master clock for patrol shifts, moon progression, and `ALPHA_REPLACEMENT_EXPIRY_SEC` (`1,440.0s`). |
| **`CampGenerator.MAX_FUEL_SEC`** | **`1,080.0s` (`18 min`)** | **`0.75` of one full cycle** — guarantees ~1 meaningful refuel decision per day/night loop without tedious micro-chores, keeping Cryo-Cooler spoilage vs generator noise active. |
| **Rest Time Multiplier (`[H]`)** | **`6.0x`** | Accelerates clock safely at Bedroll while consuming real generator fuel and advancing patrol memory. |

---

## 2. Combat, Hitboxes & Open DS4 Architectural Fixes

### 2.1 Deterministic `PrimateHurtbox` Multipliers (`Layer 8 = 128`)
- **Head Zone:** **`3.5x`** damage (rewards deliberate precision marksmanship).
- **Torso / Limbs:** **`1.0x`** baseline + limb trauma/stagger hooks.
- **Rear Flank:** **`1.45x`** damage.
- **Gorilla Sagittal Crest Armor Block:** Projectiles with `armor_pierce < 0.32` deal **`0.30x`** glancing damage against Silverback/Titan frontal skull crests.

### 2.2 KIA Respawn Signal-Order Contract (Fixes Death #1 Stale State Bug)
- On KIA respawn (`outcome == "respawned_at_tent"`), **`IslandBlackboard.on_new_mercenary_respawn(...)` and primate non-siege aggro reset MUST execute BEFORE `EventBus.player_respawned` emits** (or emit only after blackboard reset completes).
- Guarantees HUD, audio/voice handlers, and telemetry listeners immediately observe fresh Clause `#409-B` `camp_paranoia` and cleared `provoked_cells` on Death #1.

### 2.3 Decoupled Camp-Defense vs. Island-Hunting Heat Matrix (Zero Spawn-Pinning, Zero Cheese)
- **`camp_defense_heat` (Local Defensive Ring `<= 40m` from Active Forward Camp):**
  - Triggered **only** when firing inside `<= 40m` of active camp **while at least one hostile/raiding primate is actively threatening or inside the camp perimeter (`<= 55m`)**.
  - Increments local `camp_defense_heat` (fast decay, **capped below continuous multi-cell raid threshold** prior to Sample 9 Siege) and **does NOT** spike global `island_hunting_heat` or pollute global weapon-habituation learning weights.
- **`island_hunting_heat` (Field Hunting & Anti-Porch-Sniping Guardrail):**
  - All gunfire `> 40m` from camp—**OR firing outward from inside camp when zero raid/threat is active near camp**—feeds full `island_hunting_heat`, cellular provocation, and Policy-Matrix weapon learning. Prevents sitting on the tent porch sniping distant patrols for free.

---

## 3. AI Learning Visibility Contract

- **Zero Arcade UI Pop-Ups:** Never display banners/toasts announcing AI adaptations (*"ORANGUTANS LEARNED MUD CAMO"* is strictly forbidden).
- **World + Comms Only:**
  1. **Physical World Read:** Seeing mud-matted fur fail to glow in Thermal, watching an overhead crown shudder and drop a disarmed bear trap, or spotting tall-grass stalking wakes split into a wolf-pack flank.
  2. **Sparse `Voice` Radio Micro-Taunts:** Unsettling diagnostic remarks on comms (rate-limited with cooldowns so they never spam), gaslighting intelligent counter-play as *"Stage-3 viral adaptation"* until Act III.

---

## 4. Story-Driven Economy & Dynamic Corporate Surge

Designed so **Act I & Act II keep the contractor lean, hungry, and rationing supplies**—making Aethelgard's sudden **`$0` free Tier-4 extermination gift** in Act III land with maximum narrative chill.

### 4.1 Locked Payouts & Income Sources

| Source | Locked Credit Value | Notes |
| :--- | :--- | :--- |
| **Starting Credits** | **`$200`** | Covers 1 early emergency consumable/trap drop; forces hunting Alphas for Tier-2 gear. |
| **Standard Primate Kill** | **`$40` (Act I) -> `$30` (Act II+)** | Low "carrier bounty" discourages mindless population farming. |
| **Alpha Neural Sample** | **`$450` (`#01–#08`) · `$600` (`#09 & #10`)** | Primary contract milestone paycheck. |
| **Corpse Sterilization (Fire)** | **`$25`** | Zero weapon learning on burned corpse, at the cost of a `140m` patrol-attracting smoke plume. |
| **Field Intel Log (`log_01–05`)** | **`$40`** | Rewards deep off-trail exploration. |
| **Behavior Anomaly Logged** | **`$15`** | Rewards `[B]` Binocular scouting before shooting. |
| **Research Dossier Compiled** | **`$75`** | Base Camp terminal compilation payout + containment profile unlock. |
| **Clean Sector Survival Bonus** | **`$200`** | Awarded when relocating Forward Camp with zero shattered vials in that sector. |

### 4.2 Upkeep Sinks & Dynamic Corporate Surge (`CHARGED TO CONTRACT #409 LEDGER`)

- **Consumable & Ammo Scarcity Bump (`+15%` to `+25%` over baseline):** Keeps gauze, splints, fuel jerrycans, repair kits, traps, and reserve ammo crates meaningful recurring sinks across Act II raids and the Sample 9 Siege.
- **Dynamic Supply-Pod Delivery Surge:**
  - **Calm Forward Camp Drop:** **`+0%` (Base Price)** — loud beacon flare & landing boom at camp clearing.
  - **Near-Player Field Parachute Drop (`>45s` uncollected = ape crate theft):**
    - **Act I / Low Heat:** **`+5%`** surcharge
    - **Act II / Elevated Island Heat:** **`+12%`** *"Bio-Hazard Escalation Surcharge"*
    - **Night Deployment or Sample 9 Siege Active:** **`+20%`** *"Emergency Orbital Hazard Surge"*
- **Act III *Protocol Clean Sweep* Tier-4 Supply Pod:** **`$0` (100% Free Gift)** — Thermal Heavy Rifle, Auto-Shotgun, and White Phosphorus Launcher delivered free of charge once Sample #10 uploads.
- **Broken-Hope Sanctuary Caves:** Post-Sample #10, surviving Sanctuary apes enter passive fleeing/crouching/infant-shielding states (`is_passive_wounded` / broken-hope behavior), making Clean Sweep mechanically effortless while **`POPULATION ERADICATION %`** climbs on the visor.

---

## 5. World Simulation Validation Checklist (Required Before Full-Island Stamp)

1. **Coast-to-Caldera Traversal:** Unbroken hike across all 5 Clearings and 4 Brutalist Landmarks with zero slope traps, terrain holes, or broken Rope Bridge / Radio Tower anchors.
2. **AI Grounding & Water Boundaries:** Zero subterranean (`y < terrain`) or floating (`y > terrain` when non-arboreal) primate spawns; Chimps & Gorillas halt cleanly at deep water (`> 1.4m`); Bonobos & Orangutans wade `< 1.05m`.
3. **Silhouette & Grass Wake Readability:** Clear primate silhouette contrast at `25m / 60m / 120m` across Day, Rain, Golden Dusk, Night/Moon, and Thermal; active primate wake-parting visible in `1.4–2.0m` tall grass.
4. **Performance & Test Hygiene:** Smooth Forward+ frame-time budget with `MultiMeshInstance3D` canopy + volumetric fog, and **`0` failures** across the full headless test suite (`518+` assertions).

---

## 6. Explicitly Deferred Scope (Do Not Touch in This Sprint)

- **Voice Acting & Audio DSP Mastering** (`PrimateBus` pitch-filter curve polish, `edge-tts` scratch generation, recording passes) -> dedicated Audio Sprint.
- **Training Facility Tutorial Rework** -> deferred until Tier 1 world visuals and rebalanced core loop settle.
- **Blender 4-Rig `.glb` Primate Authoring & 14 Illustrated Ending PNGs** -> Tier 2/3, gated behind the *K-Pop Demon Hunters* fast-fight + *Crysis* Ceph frame study.
