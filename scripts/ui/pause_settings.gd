## In-game pause overlay for continuing, changing camera view, opening settings, retrying, or exiting.
extends Control

@onready var continue_button: Button = $CenterContainer/PausePanel/Content/ContinueButton
@onready var camera_view_option: OptionButton = $CenterContainer/PausePanel/Content/CameraViewOption
@onready var settings_button: Button = $CenterContainer/PausePanel/Content/SettingsButton
@onready var restart_button: Button = $CenterContainer/PausePanel/Content/RestartButton
@onready var exit_button: Button = $CenterContainer/PausePanel/Content/ExitButton

const CAMERA_NAMES: Array[String] = ["Orthogonal", "TopView"]
const SETTINGS_SCENE: PackedScene = preload("res://scenes/menus/settings.tscn")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_camera_view_options()
	continue_button.pressed.connect(resume_game)
	settings_button.pressed.connect(_open_settings)
	restart_button.pressed.connect(_restart_current_level)
	exit_button.pressed.connect(_return_to_main_menu)
	camera_view_option.item_selected.connect(_on_camera_view_selected)


## Toggles the pause overlay and SceneTree pause state.
func toggle_pause_menu() -> void:
	if not _is_gameplay_active():
		return
	if get_tree().paused:
		resume_game()
	else:
		open_pause_menu()


## Opens the pause overlay while keeping its controls interactive.
func open_pause_menu() -> void:
	if not _is_gameplay_active():
		return
	visible = true
	get_tree().paused = true


## Closes pause/settings overlays and resumes gameplay.
func resume_game() -> void:
	visible = false
	get_tree().paused = false


func _is_gameplay_active() -> bool:
	var current_scene := get_tree().current_scene
	if not is_instance_valid(current_scene):
		return false
	if current_scene.has_method("is_game_over") and current_scene.call("is_game_over"):
		return false
	if current_scene.has_method("is_victory") and current_scene.call("is_victory"):
		return false
	return true


func _open_settings() -> void:
	if not get_tree().paused or not _is_gameplay_active():
		return
	var settings_screen := SETTINGS_SCENE.instantiate() as Control
	settings_screen.set("opened_in_game", true)
	add_child(settings_screen)


func _setup_camera_view_options() -> void:
	camera_view_option.clear()
	for index in range(CAMERA_NAMES.size()):
		camera_view_option.add_item(CAMERA_NAMES[index], index)

	var active_camera := get_viewport().get_camera_3d()
	var selected_index := 0
	for index in range(CAMERA_NAMES.size()):
		if _get_level_camera(CAMERA_NAMES[index]) == active_camera:
			selected_index = index
			break
	camera_view_option.select(selected_index)


func _on_camera_view_selected(index: int) -> void:
	if index < 0 or index >= CAMERA_NAMES.size():
		return
	var camera := _get_level_camera(CAMERA_NAMES[index])
	if is_instance_valid(camera):
		camera.make_current()


func _get_level_camera(camera_name: String) -> Camera3D:
	var current_scene := get_tree().current_scene
	if not is_instance_valid(current_scene):
		return null
	var camera := current_scene.get_node_or_null(
		NodePath("Camera/" + camera_name)
	)
	if camera is Camera3D:
		return camera as Camera3D
	return null


func _restart_current_level() -> void:
	var current_scene := get_tree().current_scene
	if not is_instance_valid(current_scene):
		return
	var scene_path := current_scene.scene_file_path
	if scene_path.is_empty():
		return
	get_tree().paused = false
	get_tree().change_scene_to_file(scene_path)


func _return_to_main_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/menus/main_menu.tscn")
