extends Control

# ============================================================
# CYBERSHIELD - CREDITS
# ============================================================
#
# This script controls the Credits screen.
#
# I use this screen to display developer information,
# project information, educational information, resources,
# and acknowledgements.
# ============================================================
@onready var back_button: Button = $CreditsPanel/MainContainer/CreditsPanel/BackButton


func _ready() -> void:
	print("===================================")
	print("CYBERSHIELD CREDITS STARTED")
	print("===================================")


func _on_back_button_pressed() -> void:
	print("===================================")
	print("CREDITS BACK BUTTON PRESSED")
	print("===================================")

	# I return the player from the Credits screen
	# to the Main Menu.
	print("Credits -> Main Menu")

	get_tree().change_scene_to_file(
		"res://scenes/menus/main_menu.tscn"
	)
