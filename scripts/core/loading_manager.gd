extends Node


# ============================================================
# CYBERSHIELD - LOADING MANAGER
# ============================================================
#
# I use this manager to prepare the next level before the
# player enters it.
#
# I keep the selected level path here while the Loading Screen
# is being displayed.
# ============================================================


# ============================================================
# LOADING DATA
# ============================================================

var target_scene_path: String = ""


# ============================================================
# OPEN LOADING SCREEN
# ============================================================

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

func get_target_scene_path() -> String:
	return target_scene_path
