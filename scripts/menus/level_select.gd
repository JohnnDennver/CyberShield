## Presents the three level choices, lock state, objective text, and start action.
extends Control


# Keep the icon assets and objectives editable from this scene's Inspector.
@export_group("Level Status Icons")
## Icon shown for a level the player has unlocked.
@export var unlocked_icon: Texture2D = preload("res://assets/icons/unlocked_icon.svg")
## Icon shown for a level that is still locked.
@export var locked_icon: Texture2D = preload("res://assets/icons/locked_icon.svg")

@export_group("Level Objectives")
## Objective text displayed when Level 1 is selected.
@export_multiline var level_1_objective: String = "Protect the CPU and survive five malware waves."
## Objective text displayed when Level 2 is selected.
@export_multiline var level_2_objective: String = "Defend the CPU against malware attacking from two routes across five waves."
## Objective text displayed when Level 3 is selected.
@export_multiline var level_3_objective: String = "Defend the CPU against malware attacking from three routes across five waves."

const LEVEL_SCENES: Dictionary = {
	1: "res://scenes/levels/level_1.tscn",
	2: "res://scenes/levels/level_2.tscn",
	3: "res://scenes/levels/level_3.tscn",
}

@onready var level_name_label: Label = $PanelContainer/MainContainer/LevelDetailsPanel/LevelInfoContainer/LevelName
@onready var level_status_label: Label = $PanelContainer/MainContainer/LevelDetailsPanel/LevelInfoContainer/LevelStatus
@onready var level_description_label: Label = $PanelContainer/MainContainer/LevelDetailsPanel/LevelInfoContainer/LevelDescription
@onready var start_button: Button = $PanelContainer/MainContainer/LevelDetailsPanel/LevelInfoContainer/StartButton
@onready var locked_message_label: Label = $PanelContainer/MainContainer/LevelDetailsPanel/LevelInfoContainer/LockedMessage

var selected_level: int = 1
var level_cards: Array[Dictionary] = []


func _ready() -> void:
	level_cards = [
		_make_level_card(1),
		_make_level_card(2),
		_make_level_card(3),
	]
	for card in level_cards:
		var level_number: int = card["number"]
		(card["button"] as Button).pressed.connect(
			_on_level_selected.bind(level_number)
		)

	_update_level_cards()
	_select_level(1)


func _make_level_card(level_number: int) -> Dictionary:
	var card_root := $PanelContainer/MainContainer/LevelButtons
	var button := card_root.get_node("Level%dButton" % level_number) as Button
	var card_content: VBoxContainer
	for child in button.get_children():
		if child is VBoxContainer:
			card_content = child as VBoxContainer
			break

	var card_image: TextureRect
	for child in card_content.get_children():
		if child is TextureRect:
			card_image = child as TextureRect
			break

	return {
		"number": level_number,
		"button": button,
		"image": card_image,
		"icon": card_content.get_node("StatusRow/StatusIcon") as TextureRect,
		"status": card_content.get_node("StatusRow/StatusLabel") as Label,
	}


func _update_level_cards() -> void:
	for card in level_cards:
		var level_number: int = card["number"]
		var unlocked := GameProgress.is_level_unlocked(level_number)
		(card["button"] as Button).disabled = false
		var status_label := card["status"] as Label
		status_label.visible = true
		status_label.text = "UNLOCKED" if unlocked else "LOCKED"
		(card["icon"] as TextureRect).texture = unlocked_icon if unlocked else locked_icon
		(card["image"] as TextureRect).self_modulate = (
			Color.WHITE if unlocked else Color(0.48, 0.48, 0.48, 1.0)
		)


func _on_level_selected(level_number: int) -> void:
	_select_level(level_number)


func _select_level(level_number: int) -> void:
	if not LEVEL_SCENES.has(level_number):
		return

	selected_level = level_number
	var unlocked := GameProgress.is_level_unlocked(selected_level)
	level_name_label.text = "LEVEL %d" % selected_level
	level_status_label.text = "UNLOCKED" if unlocked else "LOCKED"
	level_status_label.add_theme_color_override(
		"font_color",
		Color(0.0, 1.0, 1.0, 1.0) if unlocked else Color(1.0, 0.45, 0.3, 1.0)
	)
	level_description_label.text = _get_level_objective(selected_level)
	start_button.visible = unlocked
	locked_message_label.visible = not unlocked
	if not unlocked:
		locked_message_label.text = "Complete Level %d to unlock this level." % (selected_level - 1)


func _get_level_objective(level_number: int) -> String:
	match level_number:
		1:
			return level_1_objective
		2:
			return level_2_objective
		3:
			return level_3_objective
		_:
			return ""


func _on_start_button_pressed() -> void:
	if not LEVEL_SCENES.has(selected_level):
		return
	if not GameProgress.is_level_unlocked(selected_level):
		_select_level(selected_level)
		return

	LoadingManager.load_level(LEVEL_SCENES[selected_level])


func _on_back_button_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/menus/main_menu.tscn")
