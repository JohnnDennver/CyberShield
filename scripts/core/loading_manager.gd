## Autoload that stores the selected level path while the loading screen runs.
extends Node


# ============================================================
# LOADING DATA
# ============================================================

var target_scene_path: String = ""


# ============================================================
# OPEN LOADING SCREEN
# ============================================================

## Opens the loading screen, which later loads the requested level scene.
func load_level(scene_path: String) -> void:
	if scene_path.is_empty():
		print("ERROR: Level scene path is empty.")
		return

	target_scene_path = scene_path

	print("===================================")
	print("LOADING LEVEL")
	print("===================================")
	print("Target Scene: ", target_scene_path)

	get_tree().change_scene_to_file(
		"res://scenes/ui/loading_screen.tscn"
	)


# ============================================================
# GET TARGET LEVEL
# ============================================================

## Returns the scene path most recently passed to [method load_level].
func get_target_scene_path() -> String:
	return target_scene_path
