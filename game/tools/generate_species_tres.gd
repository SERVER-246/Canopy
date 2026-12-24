extends SceneTree

## Headless helper to export all 10 canon SpeciesProfile `.tres` files natively in Godot 4.7.2.

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://resources/species"))
	var saved: int = 0
	for species_id: String in SpeciesRegistry.CANON_IDS:
		var profile: SpeciesProfile = SpeciesRegistry._build_default_profile(species_id)
		var out_path := "res://resources/species/" + species_id + ".tres"
		var err := ResourceSaver.save(profile, out_path)
		if err != OK:
			push_error("Failed saving %s (err=%d)" % [out_path, err])
			quit(1)
			return
		saved += 1
	print("Generated %d native Godot .tres SpeciesProfile resources." % saved)
	quit(0)
