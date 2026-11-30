## Displays the victory result, unlocks progression, and handles next/retry/menu actions.
extends Control

@onready var victory_label: Label = $Panel/MainContainer/VictoryLabel
@onready var message_label: Label = $Panel/MainContainer/MessageLabel
@onready var waves_label: Label = $Panel/MainContainer/WavesLabel

@onready var next_level_button: Button = $Panel/MainContainer/ButtonsContainer/NextLevelButton
@onready var retry_button: Button = $Panel/MainContainer/ButtonsContainer/RetryButton
@onready var main_menu_button: Button = $Panel/MainContainer/ButtonsContainer/MainMenuButton


func _ready() -> void:
	print("===================================")
	print("VICTORY UI READY")
	print("===================================")

	process_mode = Node.PROCESS_MODE_WHEN_PAUSED

	# I prepare the Victory screen when the level loads.
	# The screen must not unlock a level until the player
	# actually completes all five waves.
	victory_label.text = "VICTORY!"
	message_label.text = "YOUR SYSTEM IS NOW VOID OF MALWARE."

	visible = false


## Displays victory, unlocks the next level, and updates completion details.
func show_victory() -> void:
	# I use this function only after the player completes
	# all five waves and the CPU is still operational.
	_update_waves_completed()
	_unlock_next_level()
	visible = true

	print("===================================")
	print("VICTORY UI SHOWN")
	print("===================================")


func _unlock_next_level() -> void:
	var wave_manager := get_tree().current_scene.get_node_or_null(
		"WaveManager"
	)

	if not is_instance_valid(wave_manager):
		print("ERROR: WaveManager not found.")
		return

	var current_scene_name: String = (
		get_tree().current_scene.scene_file_path.get_file()
	)

	if current_scene_name == "level_1.tscn":
		GameProgress.complete_level(1)
	elif current_scene_name == "level_2.tscn":
		GameProgress.complete_level(2)
	elif current_scene_name == "level_3.tscn":
		GameProgress.complete_level(3)


func _update_waves_completed() -> void:
	var wave_manager := get_tree().current_scene.get_node_or_null(
		"WaveManager"
	)

	if not is_instance_valid(wave_manager):
		waves_label.text = "WAVES COMPLETED: 5 / 5"
		return

	var current_wave = wave_manager.get("current_wave")
	var total_waves = wave_manager.get("total_waves")

	if current_wave == null or total_waves == null:
		waves_label.text = "WAVES COMPLETED: 5 / 5"
		return

	waves_label.text = "WAVES COMPLETED: %d / %d" % [
		int(current_wave),
		int(total_waves)
	]


func _on_next_level_button_pressed() -> void:
	print("===================================")
	print("NEXT LEVEL PRESSED")
	print("===================================")

	get_tree().paused = false

	get_tree().change_scene_to_file(
		"res://scenes/menus/level_select.tscn"
	)


func _on_retry_button_pressed() -> void:
	print("===================================")
	print("VICTORY - RETRY PRESSED")
	print("===================================")

	get_tree().paused = false

	var current_scene_path: String = (
		get_tree().current_scene.scene_file_path
	)

	get_tree().change_scene_to_file(
		current_scene_path
	)


func _on_main_menu_button_pressed() -> void:
	print("===================================")
	print("VICTORY - MAIN MENU PRESSED")
	print("===================================")

	get_tree().paused = false

	get_tree().change_scene_to_file(
		"res://scenes/menus/main_menu.tscn"
	)
