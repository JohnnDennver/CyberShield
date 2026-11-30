## Navigates the scene-authored encyclopedia pages for malware, towers, and game mechanics.
extends Control

const PAGE_CONTAINER_PATH := "MainPanel/MainContainer/ContentPanel/ContentContainer/ContentArea/InformationPanel/InformationScroll/EntryPages"

@onready var malwares_button: Button = $MainPanel/MainContainer/CategoryButtons/MalwaresButton
@onready var towers_button: Button = $MainPanel/MainContainer/CategoryButtons/TowersButton
@onready var mechanics_button: Button = $MainPanel/MainContainer/CategoryButtons/MechanicsButton

@onready var virus_button: Button = $MainPanel/MainContainer/ContentPanel/ContentContainer/ContentArea/ItemList/VirusButton
@onready var worm_button: Button = $MainPanel/MainContainer/ContentPanel/ContentContainer/ContentArea/ItemList/WormButton
@onready var trojan_button: Button = $MainPanel/MainContainer/ContentPanel/ContentContainer/ContentArea/ItemList/TrojanButton
@onready var antivirus_button: Button = $MainPanel/MainContainer/ContentPanel/ContentContainer/ContentArea/ItemList/AntivirusButton
@onready var firewall_button: Button = $MainPanel/MainContainer/ContentPanel/ContentContainer/ContentArea/ItemList/FirewallButton
@onready var ids_button: Button = $MainPanel/MainContainer/ContentPanel/ContentContainer/ContentArea/ItemList/IDSButton
@onready var mechanics_item_button: Button = $MainPanel/MainContainer/ContentPanel/ContentContainer/ContentArea/ItemList/MechanicsButton
@onready var entry_pages: VBoxContainer = get_node(PAGE_CONTAINER_PATH)
@onready var back_button: Button = $MainPanel/MainContainer/BackButton

var current_category: String = "malwares"
## Enables overlay behavior when opened from the gameplay HUD.
@export var in_game_mode: bool = false


func _ready() -> void:
	if in_game_mode:
		process_mode = Node.PROCESS_MODE_ALWAYS
		mouse_filter = Control.MOUSE_FILTER_STOP

	print("===================================")
	print("CYBERSHIELD ENCYCLOPEDIA STARTED")
	print("===================================")
	_show_malware_category()
	print("ENCYCLOPEDIA READY")


func _show_malware_category() -> void:
	current_category = "malwares"
	virus_button.visible = true
	worm_button.visible = true
	trojan_button.visible = true
	antivirus_button.visible = false
	firewall_button.visible = false
	ids_button.visible = false
	mechanics_item_button.visible = false
	_show_entry_page("VirusPage")


func _show_tower_category() -> void:
	current_category = "towers"
	virus_button.visible = false
	worm_button.visible = false
	trojan_button.visible = false
	antivirus_button.visible = true
	firewall_button.visible = true
	ids_button.visible = true
	mechanics_item_button.visible = false
	_show_entry_page("AntivirusPage")


func _show_mechanics_category() -> void:
	current_category = "mechanics"
	virus_button.visible = false
	worm_button.visible = false
	trojan_button.visible = false
	antivirus_button.visible = false
	firewall_button.visible = false
	ids_button.visible = false
	mechanics_item_button.visible = true
	_show_entry_page("MechanicsPage")


func _show_entry_page(page_name: String) -> void:
	for page in entry_pages.get_children():
		page.visible = page.name == page_name


func _on_malwares_button_pressed() -> void:
	_show_malware_category()


func _on_towers_button_pressed() -> void:
	_show_tower_category()


func _on_mechanics_button_pressed() -> void:
	_show_mechanics_category()


func _on_virus_button_pressed() -> void:
	_show_entry_page("VirusPage")


func _on_worm_button_pressed() -> void:
	_show_entry_page("WormPage")


func _on_trojan_button_pressed() -> void:
	_show_entry_page("TrojanPage")


func _on_antivirus_button_pressed() -> void:
	_show_entry_page("AntivirusPage")


func _on_firewall_button_pressed() -> void:
	_show_entry_page("FirewallPage")


func _on_ids_button_pressed() -> void:
	_show_entry_page("IDSPage")


func _on_mechanics_item_button_pressed() -> void:
	_show_entry_page("MechanicsPage")


func _on_back_button_pressed() -> void:
	print("===================================")
	print("ENCYCLOPEDIA BACK BUTTON PRESSED")
	print("===================================")
	if in_game_mode:
		get_tree().paused = false
		queue_free()
		return
	print("Encyclopedia -> Main Menu")
	get_tree().change_scene_to_file("res://scenes/menus/main_menu.tscn")


func _input(event: InputEvent) -> void:
	if not in_game_mode or not event is InputEventKey:
		return
	if event.keycode != KEY_ESCAPE or not event.pressed or event.echo:
		return
	get_tree().paused = false
	queue_free()
	get_viewport().set_input_as_handled()
