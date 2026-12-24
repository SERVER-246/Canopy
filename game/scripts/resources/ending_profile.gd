class_name EndingProfile
extends Resource

## Data-driven definition for CANOPY's 4 Narrated Still-Image Slide Endings (Zero Cutscenes).
## Drop real painted PNGs into `res://assets/textures/` and `.ogg` voiceovers into
## `res://assets/audio/` to overlay cousin's art & narration with zero code changes!

@export var ending_id: String = ""
@export var title: String = ""
@export var subtitle: String = ""
## Each slide dict: {slide_num, image_path, voiceover_path, speaker, narration, visual_note, duration_sec}
@export var slides: Array[Dictionary] = []


static func build_all_endings() -> Dictionary:
	return {
		GameState.ENDING_MERCENARY_PAYOUT: _make_mercenary_payout(),
		GameState.ENDING_LAST_STAND: _make_last_stand(),
		GameState.ENDING_ENDLESS_CYCLE: _make_endless_cycle(),
		GameState.ENDING_APEX_WITNESS: _make_apex_witness(),
	}


static func _make_mercenary_payout() -> EndingProfile:
	var e := EndingProfile.new()
	e.ending_id = GameState.ENDING_MERCENARY_PAYOUT
	e.title = "ENDING 1: THE MERCENARY'S PAYOUT"
	e.subtitle = "Compliant / Bad Ending"
	e.slides = [
		{
			"slide_num": 1,
			"image_path": "res://assets/textures/ending_1_slide_1.png",
			"voiceover_path": "res://assets/audio/ending_1_slide_1.ogg",
			"speaker": "PROTAGONIST",
			"narration": "Ten samples. Zero survivors. Aethelgard cleared my debt before the rotor blades even stopped spinning.",
			"visual_note": "[STILL 1: B&W gunship camera above smoking volcanic cave mouths]",
			"duration_sec": 7.0,
		},
		{
			"slide_num": 2,
			"image_path": "res://assets/textures/ending_1_slide_2.png",
			"voiceover_path": "res://assets/audio/ending_1_slide_2.ogg",
			"speaker": "PROTAGONIST",
			"narration": "I bought a quiet room three borders away. Thought the shaking in my hands would stop once the blood washed off.",
			"visual_note": "[STILL 2: Sunlit glass with melting ice on a coastal balcony table]",
			"duration_sec": 7.0,
		},
		{
			"slide_num": 3,
			"image_path": "res://assets/textures/ending_1_slide_3.png",
			"voiceover_path": "res://assets/audio/ending_1_slide_3.ogg",
			"speaker": "NEWS ANCHOR",
			"narration": "...following leaked footage of a rogue ex-soldier who slaughtered an entire UN-protected primate reserve—emergency mining rights on Pelagus Island have been granted to Aethelgard Bio-Resources...",
			"visual_note": "[STILL 3: Spilled drink on dark tile; gloved figure exiting; glowing TV news broadcast]",
			"duration_sec": 9.0,
		},
	]
	return e


static func _make_last_stand() -> EndingProfile:
	var e := EndingProfile.new()
	e.ending_id = GameState.ENDING_LAST_STAND
	e.title = "ENDING 2: LAST STAND IN THE MUD"
	e.subtitle = "Rebellious / Tragic Ending"
	e.slides = [
		{
			"slide_num": 1,
			"image_path": "res://assets/textures/ending_2_slide_1.png",
			"voiceover_path": "res://assets/audio/ending_2_slide_1.ogg",
			"speaker": "PROTAGONIST",
			"narration": "I couldn't pull the trigger on the caves anymore. So I aimed at the suits stepping off the chopper instead.",
			"visual_note": "[STILL 1: Silhouette firing in pouring rain against laser sights and armored mercs]",
			"duration_sec": 7.0,
		},
		{
			"slide_num": 2,
			"image_path": "res://assets/textures/ending_2_slide_2.png",
			"voiceover_path": "res://assets/audio/ending_2_slide_2.ogg",
			"speaker": "PROTAGONIST",
			"narration": "Turns out five million dollars buys a lot of clean-up crews. My rifle ran dry before the drones did.",
			"visual_note": "[STILL 2: Cracked visor in volcanic mud; a lone surviving chimp watching from an overhanging branch]",
			"duration_sec": 7.5,
		},
		{
			"slide_num": 3,
			"image_path": "res://assets/textures/ending_2_slide_3.png",
			"voiceover_path": "res://assets/audio/ending_2_slide_3.ogg",
			"speaker": "AETHELGARD SPOKESPERSON",
			"narration": "Thanks to swift security action neutralizing the deranged gunman, Aethelgard has secured the island perimeter for emergency geological stabilization.",
			"visual_note": "[STILL 3: Redacted military ID dossier; yellow excavators landing on Pelagus shoreline]",
			"duration_sec": 8.5,
		},
	]
	return e


static func _make_endless_cycle() -> EndingProfile:
	var e := EndingProfile.new()
	e.ending_id = GameState.ENDING_ENDLESS_CYCLE
	e.title = "ENDING 3: THE ENDLESS CYCLE"
	e.subtitle = "Permadeath / Failure Ending"
	e.slides = [
		{
			"slide_num": 1,
			"image_path": "res://assets/textures/ending_3_slide_1.png",
			"voiceover_path": "res://assets/audio/ending_3_slide_1.ogg",
			"speaker": "VOICE",
			"narration": "Asset unresponsive. Contract terminated under Clause 9-B.",
			"visual_note": "[STILL 1: Overgrown wreckage of Forward Camp at dawn; shattered Cryo-Cooler glowing in mud]",
			"duration_sec": 6.5,
		},
		{
			"slide_num": 2,
			"image_path": "res://assets/textures/ending_3_slide_2.png",
			"voiceover_path": "res://assets/audio/ending_3_slide_2.ogg",
			"speaker": "NARRATOR",
			"narration": "Nothing on the island forgot what walked in with metal and fire. They just kept the pieces.",
			"visual_note": "[STILL 2: Adult Common Chimpanzee perched on a branch holding your scratched rifle and cracked helmet]",
			"duration_sec": 7.0,
		},
		{
			"slide_num": 3,
			"image_path": "res://assets/textures/ending_3_slide_3.png",
			"voiceover_path": "res://assets/audio/ending_3_slide_3.ogg",
			"speaker": "VOICE",
			"narration": "Deploying replacement contractor. Briefing Packet: Strain-09 Containment.",
			"visual_note": "[STILL 3: Fresh helicopter skimming the coastline; another contractor holding a $5,000,000 briefcase]",
			"duration_sec": 7.5,
		},
	]
	return e


static func _make_apex_witness() -> EndingProfile:
	var e := EndingProfile.new()
	e.ending_id = GameState.ENDING_APEX_WITNESS
	e.title = "ENDING 4: APEX WITNESS"
	e.subtitle = "True Good Ending"
	e.slides = [
		{
			"slide_num": 1,
			"image_path": "res://assets/textures/ending_4_slide_1.png",
			"voiceover_path": "res://assets/audio/ending_4_slide_1.ogg",
			"speaker": "PROTAGONIST",
			"narration": "I didn't upload their cure data. I sent every unedited frame from my helmet—Voice's orders, the fake Strain-09 diagnostics, and the toxin darts—straight to every open press node off the island.",
			"visual_note": "[STILL 1: Satellite terminal reading 'GLOBAL UPLINK COMPLETE — UN ENV / PRESS MIRRORS ACTIVE']",
			"duration_sec": 9.0,
		},
		{
			"slide_num": 2,
			"image_path": "res://assets/textures/ending_4_slide_2.png",
			"voiceover_path": "res://assets/audio/ending_4_slide_2.ogg",
			"speaker": "PROTAGONIST",
			"narration": "When the Sanitation Squad landed to erase the evidence, they stepped into everything the jungle had learned from me—only this time, the traps weren't aimed at the canopy.",
			"visual_note": "[STILL 2: Chaotic muzzle-lit LZ ambush; primates dropping from branches onto mercs amid rigged crates]",
			"duration_sec": 8.5,
		},
		{
			"slide_num": 3,
			"image_path": "res://assets/textures/ending_4_slide_3.png",
			"voiceover_path": "res://assets/audio/ending_4_slide_3.ogg",
			"speaker": "PROTAGONIST",
			"narration": "My tracker burned with their transport. By sunrise, UN patrol boats locked down the coast and froze Aethelgard's accounts.",
			"visual_note": "[STILL 3: Charred corporate ATV with melted dog tags; empty hazmat suit snagged near coastal rapids]",
			"duration_sec": 7.5,
		},
		{
			"slide_num": 4,
			"image_path": "res://assets/textures/ending_4_slide_4.png",
			"voiceover_path": "res://assets/audio/ending_4_slide_4.ogg",
			"speaker": "PROTAGONIST",
			"narration": "Officially, I died on Pelagus Island.",
			"visual_note": "[STILL 4: Vines reclaiming rusted camp fences in bright morning sun; apes resting undisturbed]",
			"duration_sec": 5.5,
		},
		{
			"slide_num": 5,
			"image_path": "res://assets/textures/ending_4_slide_5.png",
			"voiceover_path": "res://assets/audio/ending_4_slide_5.ogg",
			"speaker": "PROTAGONIST",
			"narration": "I'm still broke. Still running. But for once, I didn't sell out the only living things left that fought fair.",
			"visual_note": "[STILL 5: Rainy mainland port street at dusk; lone silhouette walking freely into the crowd]",
			"duration_sec": 8.0,
		},
	]
	return e
