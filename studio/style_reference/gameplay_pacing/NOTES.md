# Gameplay Pacing & Creature Motion Reference Notes

## Steal This
- **Predator-in-the-Grass Tension (`Crysis 3`):** Seeing tall grass part and overhead `+40m` canopy crowns shudder + drop leaves *before* spotting the stalking ape.
- **Normalized Survival Clock:** `24 min` (`1,440s`) Day/Night cycle (`18m` Dawn/Day/Dusk + `6m` Night) paired with an `18 min` (`1,080s`) Generator fuel tank (`0.75` cycle) and Dynamic Corporate Surge (`+5% -> +12% -> +20%`).
- **Sparse `Voice` Adaptation Micro-Taunts:** Unsettling diagnostic radio remarks when primates steal traps, coat in mud, or mimic whistles—zero arcade UI pop-ups.

## Tier 2/3 Pre-Rigging Reference Gate (Before Blender Character Work)
Before rigging the 4 shared `.glb` primate archetypes in Tier 2/3, collect and run frame-by-frame (`ffmpeg` contact sheet) breakdowns on:
1. **1 Official *K-Pop Demon Hunters* Fast Fight / Action Clip:** Measure exact anticipation -> snap -> stepped hold (`on-twos`) frame counts vs empathetic calm idle timing.
2. ***Crysis 2 / Crysis 3* Ceph Aliens (Stalkers / Grunts):** Study frame-wise animalistic weight shifts, crouched erratic pounces, tall-grass flanking darts, and vertical perch leaps.

## Avoid This
- Camp-porch sniping cheese or spawn-pinning `base_heat ~99` raid loops (keep `<= 40m` `camp_defense_heat` decoupled from `island_hunting_heat`).
