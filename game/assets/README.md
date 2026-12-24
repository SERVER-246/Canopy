# Reserved Asset Drop-In Directory (For Cousin / Visual & Audio Overlay)

Drop finished assets into the matching subfolders without changing gameplay scripts:

- `models/` — `.glb` meshes & the 4 shared primate rigs (`rig_lesser_ape.glb`, `rig_orangutan.glb`, `rig_pan.glb`, `rig_gorilla.glb`), weapons, camp props
- `textures/` — low-fi materials, UI textures, and ending still-image artwork (`ending_1_slide_1.png`, etc.)
- `animations/` — exported `.res` animation libraries mapped via `AnimationAdapter`
- `audio/` — `.ogg` / `.wav` SFX, primate vocalizations (raw realistic audio — `PrimateBus` automatically distorts them in Act I!), radio Voice lines, and ending narration
