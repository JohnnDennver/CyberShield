extends Control

# ============================================================
# CYBERSHIELD - MAIN MENU
# ============================================================
#
# This script controls the CyberShield Main Menu.
#
# I use the Main Menu to let the player:
#   - Start the game
#   - Open the Encyclopedia
#   - Open Settings
#   - Open Credits
#   - Exit the game
#
# Button signals are connected through the Godot editor.
# ============================================================


@onready var start_button: Button = $PanelContainer/CenterContainer/VBoxContainer/StartButton
@onready var encyclopedia_button: Button = $PanelContainer/CenterContainer/VBoxContainer/EncyclopediaButton
@onready var settings_button: Button = $PanelContainer/CenterContainer/VBoxContainer/SettingsButton
@onready var credits_button: Button = $PanelContainer/CenterContainer/VBoxContainer/CreditsButton
@onready var exit_button: Button = $PanelContainer/CenterContainer/VBoxContainer/ExitButton


func _ready() -> void:
	print("===================================")
	print("CYBERSHIELD MAIN MENU STARTED")
	print("===================================")

	# I use signals connected through the Godot editor
	# so the player can interact with the menu buttons.


# ============================================================
# START GAME
# ============================================================

func _on_start_button_pressed() -> void:
	print("===================================")
	print("START GAME PRESSED")
	print("===================================")

	# I take the player from the Main Menu
	# to the Level Select screen.
	print("Main Menu -> Level Select")

	get_tree().change_scene_to_file(
		"res://scenes/menus/level_select.tscn"
	)


# ============================================================
# ENCYCLOPEDIA
# ============================================================

func _on_encyclopedia_button_pressed() -> void:
	print("===================================")
	print("ENCYCLOPEDIA BUTTON PRESSED")
	print("===================================")

	# I open the Encyclopedia so the player can
	# study malware, towers, and game mechanics.
	print("Main Menu -> Encyclopedia")

	get_tree().change_scene_to_file(
		"res://scenes/menus/encyclopedia.tscn"
	)


# ============================================================
# SETTINGS
# ============================================================

func _on_settings_button_pressed() -> void:
	print("===================================")
	print("SETTINGS BUTTON PRESSED")
	print("===================================")

	# I open Settings so the player can adjust
	# background sound and sound effects.
	print("Main Menu -> Settings")

	get_tree().change_scene_to_file(
		"res://scenes/menus/settings.tscn"
	)


# ============================================================
# CREDITS
# ============================================================

func _on_credits_button_pressed() -> void:
	print("===================================")
	print("CREDITS BUTTON PRESSED")
	print("===================================")

	# I open the Credits screen so the player can
	# view the developers and project information.
	print("Main Menu -> Credits")

	get_tree().change_scene_to_file(
		"res://scenes/menus/credits.tscn"
	)


# ============================================================
# EXIT
# ============================================================

func _on_exit_button_pressed() -> void:
	print("===================================")
	print("EXIT GAME PRESSED")
	print("===================================")

	# I close the game when the player chooses Exit.
	print("CyberShield is closing.")

	get_tree().quit()
