extends Control


# ============================================================
# CYBERSHIELD - LEVEL SELECT
# ============================================================
#
# I use this screen to let the player choose an unlocked level.
#
# Level 1 is available at the beginning.
# Completing a level unlocks the next level.
#
# I send the selected level to LoadingManager so the player
# can see the loading screen before entering the level.
# ============================================================


@onready var level_1_button: Button = $MainContainer/LevelButtons/Level1Button
@onready var level_2_button: Button = $MainContainer/LevelButtons/Level2Button
@onready var level_3_button: Button = $MainContainer/LevelButtons/Level3Button
@onready var back_button: Button = $MainContainer/BackButton


# ============================================================
# READY
# ============================================================

func _ready() -> void:
	print("===================================")
	print("CYBERSHIELD LEVEL SELECT STARTED")
	print("===================================")

	_update_level_buttons()


# ============================================================
# UPDATE LEVEL BUTTONS
# ============================================================

func _update_level_buttons() -> void:
	level_1_button.disabled = not GameProgress.is_level_unlocked(1)
	level_2_button.disabled = not GameProgress.is_level_unlocked(2)
	level_3_button.disabled = not GameProgress.is_level_unlocked(3)

	if level_1_button.disabled:
		print("Level 1: LOCKED")
	else:
		print("Level 1: UNLOCKED")

	if level_2_button.disabled:
		print("Level 2: LOCKED")
	else:
		print("Level 2: UNLOCKED")

	if level_3_button.disabled:
		print("Level 3: LOCKED")
	else:
		print("Level 3: UNLOCKED")


# ============================================================
# LEVEL 1
# ============================================================

func _on_level_1_button_pressed() -> void:
	print("===================================")
	print("LEVEL 1 SELECTED")
	print("===================================")

	if not GameProgress.is_level_unlocked(1):
		return

	LoadingManager.load_level(
		"res://scenes/levels/level_1.tscn"
	)


# ============================================================
# LEVEL 2
# ============================================================

func _on_level_2_button_pressed() -> void:
	print("===================================")
	print("LEVEL 2 SELECTED")
	print("===================================")

	if not GameProgress.is_level_unlocked(2):
		print("Level 2 is currently locked.")
		return

	LoadingManager.load_level(
		"res://scenes/levels/level_2.tscn"
	)


# ============================================================
# LEVEL 3
# ============================================================

func _on_level_3_button_pressed() -> void:
	print("===================================")
	print("LEVEL 3 SELECTED")
	print("===================================")

	if not GameProgress.is_level_unlocked(3):
		print("Level 3 is currently locked.")
		return

	LoadingManager.load_level(
		"res://scenes/levels/level_3.tscn"
	)


# ============================================================
# BACK
# ============================================================

func _on_back_button_pressed() -> void:
	print("===================================")
	print("BACK BUTTON PRESSED")
	print("===================================")

	get_tree().change_scene_to_file(
		"res://scenes/menus/main_menu.tscn"
	)
