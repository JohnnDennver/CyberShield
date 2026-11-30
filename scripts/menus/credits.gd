## Handles navigation away from the scene-authored Credits screen.
extends Control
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
