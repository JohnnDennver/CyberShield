## Opens the encyclopedia as an in-game overlay while preserving the current level.
extends Button

const ENCYCLOPEDIA_SCENE: PackedScene = preload(
	"res://scenes/menus/encyclopedia.tscn"
)


func _ready() -> void:
	pressed.connect(_open_encyclopedia)


func _open_encyclopedia() -> void:
	if get_tree().paused:
		return

	var current_scene := get_tree().current_scene
	if not is_instance_valid(current_scene):
		return

	var hud := current_scene.get_node_or_null("TowerHUD")
	if not is_instance_valid(hud):
		return

	var encyclopedia := ENCYCLOPEDIA_SCENE.instantiate() as Control
	if not is_instance_valid(encyclopedia):
		return

	encyclopedia.name = "InGameEncyclopedia"
	encyclopedia.set("in_game_mode", true)
	encyclopedia.process_mode = Node.PROCESS_MODE_ALWAYS
	hud.add_child(encyclopedia)
	get_tree().paused = true
