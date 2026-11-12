extends Control

# ============================================================
# CYBERSHIELD - DEFEAT UI
# ============================================================
#
# I use this screen when the CPU reaches zero integrity.
#
# The player can:
#   - Retry the current level.
#   - Return to the Main Menu.
# ============================================================


# ============================================================
# UI REFERENCES
# ============================================================

@onready var defeat_label: Label = $Panel/MainContainer/DefeatLabel
@onready var message_label: Label = $Panel/MainContainer/MessageLabel
@onready var waves_survived_label: Label = $Panel/MainContainer/WavesSurvivedLabel

@onready var retry_button: Button = $Panel/MainContainer/ButtonsContainer/RetryButton
@onready var main_menu_button: Button = $Panel/MainContainer/ButtonsContainer/MainMenuButton


# ============================================================
# READY
# ============================================================

func _ready() -> void:
	print("===================================")
	print("DEFEAT UI READY")
	print("===================================")

	# I allow the player to interact with this screen
	# while the gameplay scene is paused.
	process_mode = Node.PROCESS_MODE_WHEN_PAUSED

	defeat_label.text = "DEFEAT"
	message_label.text = "YOUR SYSTEM HAS BEEN INFECTED."

	_update_waves_survived()


func show_defeat() -> void:
	# Update the result when defeat happens, not only when the
	# level scene first initializes.
	_update_waves_survived()
	visible = true


# ============================================================
# WAVES SURVIVED
# ============================================================

func _update_waves_survived() -> void:
	var wave_manager := get_tree().current_scene.get_node_or_null(
		"WaveManager"
	)

	if not is_instance_valid(wave_manager):
		waves_survived_label.text = "WAVES SURVIVED: 0"
		return

	var current_wave = wave_manager.get("current_wave")

	if current_wave == null:
		waves_survived_label.text = "WAVES SURVIVED: 0"
		return

	waves_survived_label.text = "WAVES SURVIVED: " + str(
		int(current_wave)
	)


# ============================================================
# RETRY
# ============================================================

func _on_retry_button_pressed() -> void:
	print("===================================")
	print("DEFEAT - RETRY PRESSED")
	print("===================================")

	get_tree().paused = false

	print("GAME RESUMED")
	print("RESTARTING CURRENT LEVEL")

	var current_scene_path: String = (
		get_tree().current_scene.scene_file_path
	)

	get_tree().change_scene_to_file(
		current_scene_path
	)


# ============================================================
# MAIN MENU
# ============================================================

func _on_main_menu_button_pressed() -> void:
	print("===================================")
	print("DEFEAT - MAIN MENU PRESSED")
	print("===================================")

	get_tree().paused = false

	print("GAME RESUMED")
	print("RETURNING TO MAIN MENU")

	get_tree().change_scene_to_file(
		"res://scenes/menus/main_menu.tscn"
	)
