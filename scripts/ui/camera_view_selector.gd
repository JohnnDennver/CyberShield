## Lets the player switch between the configured Orthogonal and TopView cameras.
extends Control
class_name CameraViewSelector

@export_category("Camera View Icons")
## Texture shown for the angled Orthogonal view.
@export var orthogonal_icon: Texture2D
## Texture shown for the overhead TopView.
@export var top_view_icon: Texture2D

@export_category("Camera Icon Rotations")
## Rotation applied to the Orthogonal camera icon in degrees.
@export_range(-180.0, 180.0, 1.0) var orthogonal_rotation_degrees: float = 45.0
## Rotation applied to the TopView camera icon in degrees.
@export_range(-180.0, 180.0, 1.0) var top_view_rotation_degrees: float = 60.0

@onready var active_view_button: Button = $ActiveViewButton
@onready var active_view_icon: TextureRect = $ActiveViewButton/ActiveViewIcon
@onready var choices_panel: PanelContainer = $ChoicesPanel
@onready var orthogonal_button: Button = $ChoicesPanel/Choices/OrthogonalButton
@onready var orthogonal_icon_rect: TextureRect = $ChoicesPanel/Choices/OrthogonalButton/ChoiceIcon
@onready var top_view_button: Button = $ChoicesPanel/Choices/TopViewButton
@onready var top_view_icon_rect: TextureRect = $ChoicesPanel/Choices/TopViewButton/ChoiceIcon

const CAMERA_NAMES: Array[String] = ["Orthogonal", "TopView"]
const CAMERA_LABELS: Array[String] = ["Orthogonal", "Top View"]
var _icon_textures: Array[Texture2D]
var _choices_open := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_icon_textures = [orthogonal_icon, top_view_icon]
	choices_panel.hide()
	active_view_button.pressed.connect(_toggle_choices)
	orthogonal_button.pressed.connect(_select_view.bind(0))
	top_view_button.pressed.connect(_select_view.bind(1))
	_setup_choice_button(orthogonal_button, orthogonal_icon_rect, 0)
	_setup_choice_button(top_view_button, top_view_icon_rect, 1)
	_update_active_view_button()


func _process(_delta: float) -> void:
	_update_active_view_button()
	if not _camera_selection_allowed():
		_set_choices_open(false)


func _setup_choice_button(
	button: Button,
	icon_rect: TextureRect,
	index: int
) -> void:
	button.icon = null
	button.text = ""
	button.tooltip_text = CAMERA_LABELS[index]
	button.focus_mode = Control.FOCUS_NONE
	icon_rect.texture = _icon_textures[index]
	icon_rect.rotation_degrees = _get_icon_rotation(index)


func _get_icon_rotation(index: int) -> float:
	match index:
		0:
			return orthogonal_rotation_degrees
		1:
			return top_view_rotation_degrees
		_:
			return 0.0


func _toggle_choices() -> void:
	if not _camera_selection_allowed():
		return
	_set_choices_open(not _choices_open)


func _set_choices_open(open: bool) -> void:
	_choices_open = open
	choices_panel.visible = open


func _select_view(index: int) -> void:
	if index < 0 or index >= CAMERA_NAMES.size() or not _camera_selection_allowed():
		return
	var current_scene := get_tree().current_scene
	if not is_instance_valid(current_scene):
		return
	var camera_controller := current_scene.get_node_or_null("Camera")
	if not is_instance_valid(camera_controller):
		return
	if camera_controller.has_method("select_camera_view"):
		if bool(camera_controller.call("select_camera_view", CAMERA_NAMES[index])):
			_set_choices_open(false)
		return
	var camera := current_scene.get_node_or_null(NodePath("Camera/" + CAMERA_NAMES[index])) as Camera3D
	if is_instance_valid(camera):
		camera.make_current()
		_set_choices_open(false)


func _update_active_view_button() -> void:
	if not is_instance_valid(active_view_button):
		return
	var active_camera := get_viewport().get_camera_3d()
	var selected_index := 0
	if is_instance_valid(active_camera):
		var camera_index := CAMERA_NAMES.find(active_camera.name)
		if camera_index >= 0:
			selected_index = camera_index
	active_view_button.icon = null
	active_view_icon.texture = _icon_textures[selected_index]
	active_view_icon.rotation_degrees = _get_icon_rotation(selected_index)
	active_view_button.text = ""
	active_view_button.tooltip_text = "Camera view: %s (click to change)" % CAMERA_LABELS[selected_index]


func _gameplay_is_active() -> bool:
	var current_scene := get_tree().current_scene
	if not is_instance_valid(current_scene):
		return false
	if current_scene.has_method("is_game_over") and current_scene.call("is_game_over"):
		return false
	if current_scene.has_method("is_victory") and current_scene.call("is_victory"):
		return false
	return true


func _camera_selection_allowed() -> bool:
	if get_tree().paused or not _gameplay_is_active():
		return false
	var current_scene := get_tree().current_scene
	var hud: Node = null
	if is_instance_valid(current_scene):
		hud = current_scene.get_node_or_null("TowerHUD")
	if not is_instance_valid(hud):
		return true
	for modal_name in ["MalwareWarningOverlay", "InGameEncyclopedia"]:
		var modal := hud.get_node_or_null(modal_name) as Control
		if is_instance_valid(modal) and modal.is_visible_in_tree():
			return false
	return true
