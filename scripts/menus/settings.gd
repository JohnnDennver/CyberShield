extends Control

# ============================================================
# CYBERSHIELD - SETTINGS
# ============================================================
#
# This script controls the Settings screen.
#
# I use this screen to let the player adjust:
#   - Background sound volume
#   - Sound effect volume
#
# The actual Audio Bus connection will be added later.
# ============================================================


@onready var background_sound_slider: HSlider = $MainContainer/AudioPanel/AudioContainer/BackgroundSoundSection/BackgroundSoundSlider
@onready var sfx_slider: HSlider = $MainContainer/AudioPanel/AudioContainer/SFXSection/SFXSlider


func _ready() -> void:
	print("===================================")
	print("CYBERSHIELD SETTINGS STARTED")
	print("===================================")

	# I start both audio controls at maximum volume
	# for the placeholder Settings screen.
	background_sound_slider.value = 100.0
	sfx_slider.value = 100.0


func _on_back_button_pressed() -> void:
	print("===================================")
	print("SETTINGS BACK BUTTON PRESSED")
	print("===================================")

	# I return the player from Settings
	# to the Main Menu.
	print("Settings -> Main Menu")

	get_tree().change_scene_to_file(
		"res://scenes/menus/main_menu.tscn"
	)
