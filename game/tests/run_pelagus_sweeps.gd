extends Node

func _ready() -> void:
	call_deferred("_go")


func _go() -> void:
	var suite_script: GDScript = preload("res://tests/test_pelagus_sweeps.gd")
	var suite = suite_script.new()
	add_child(suite)
	await suite.run_all(get_tree(), GameState, IslandBlackboard)
	get_tree().quit(0 if suite.failed == 0 else 1)
