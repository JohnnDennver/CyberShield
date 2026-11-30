## Loads saved settings into the menu controls and forwards changes to SettingsManager.
extends Control

@onready var master_slider: HSlider = $MainPanel/MainContainer/AudioPanel/AudioContainer/MasterSection/MasterSlider
@onready var music_slider: HSlider = $MainPanel/MainContainer/AudioPanel/AudioContainer/BackgroundSoundSection/BackgroundSoundSlider
@onready var sfx_slider: HSlider = $MainPanel/MainContainer/AudioPanel/AudioContainer/SFXSection/SFXSlider
@onready var master_value: Label = $MainPanel/MainContainer/AudioPanel/AudioContainer/MasterSection/Value
@onready var music_value: Label = $MainPanel/MainContainer/AudioPanel/AudioContainer/BackgroundSoundSection/Value
@onready var sfx_value: Label = $MainPanel/MainContainer/AudioPanel/AudioContainer/SFXSection/Value
@onready var display_mode: OptionButton = $MainPanel/MainContainer/DisplayPanel/DisplayContent/DisplayRow/DisplayMode
@onready var resolution_option: OptionButton = $MainPanel/MainContainer/DisplayPanel/DisplayContent/DisplayRow/Resolution
@onready var camera_speed: HSlider = $MainPanel/MainContainer/GameplayPanel/GameplayContent/CameraSpeedRow/CameraSpeedSlider
@onready var camera_speed_value: Label = $MainPanel/MainContainer/GameplayPanel/GameplayContent/CameraSpeedRow/Value
@onready var zoom_sensitivity: HSlider = $MainPanel/MainContainer/GameplayPanel/GameplayContent/ZoomRow/ZoomSlider
@onready var zoom_value: Label = $MainPanel/MainContainer/GameplayPanel/GameplayContent/ZoomRow/Value
@onready var mouse_drag: CheckBox = $MainPanel/MainContainer/GameplayPanel/GameplayContent/MouseDrag

var _loading_controls := false
var opened_in_game := false


func _ready() -> void:
	master_slider.value_changed.connect(_on_audio_slider_changed.bind("master", master_value))
	music_slider.value_changed.connect(_on_audio_slider_changed.bind("music", music_value))
	sfx_slider.value_changed.connect(_on_audio_slider_changed.bind("sfx", sfx_value))
	camera_speed.value_changed.connect(_on_gameplay_slider_changed.bind("camera_speed_percent", camera_speed_value))
	zoom_sensitivity.value_changed.connect(_on_gameplay_slider_changed.bind("zoom_sensitivity_percent", zoom_value))
	display_mode.item_selected.connect(_on_display_mode_selected)
	mouse_drag.toggled.connect(_on_mouse_drag_toggled)
	_load_controls_from_manager()


func _load_controls_from_manager() -> void:
	_loading_controls = true
	master_slider.value = SettingsManager.get_audio_percent("master")
	music_slider.value = SettingsManager.get_audio_percent("music")
	sfx_slider.value = SettingsManager.get_audio_percent("sfx")
	_update_percent_label(master_value, master_slider.value)
	_update_percent_label(music_value, music_slider.value)
	_update_percent_label(sfx_value, sfx_slider.value)
	camera_speed.value = SettingsManager.get_gameplay_setting("camera_speed_percent")
	zoom_sensitivity.value = SettingsManager.get_gameplay_setting("zoom_sensitivity_percent")
	mouse_drag.button_pressed = SettingsManager.get_gameplay_setting("mouse_drag_enabled")
	_update_percent_label(camera_speed_value, camera_speed.value)
	_update_percent_label(zoom_value, zoom_sensitivity.value)
	_setup_display_options()
	_loading_controls = false


func _setup_display_options() -> void:
	display_mode.clear()
	display_mode.add_item("Windowed", 0)
	display_mode.add_item("Fullscreen", 1)
	display_mode.select(1 if SettingsManager.get_display_mode() == "fullscreen" else 0)
	resolution_option.clear()
	var resolutions: Array[Vector2i] = SettingsManager.get_available_window_resolutions()
	var saved_resolution := SettingsManager.get_windowed_resolution()
	var selected := 0
	for index in range(resolutions.size()):
		var resolution_size := resolutions[index]
		resolution_option.add_item("%d × %d" % [resolution_size.x, resolution_size.y])
		resolution_option.set_item_metadata(index, resolution_size)
		if resolution_size == saved_resolution:
			selected = index
	resolution_option.select(selected)
	_update_resolution_enabled()


func _update_resolution_enabled() -> void:
	resolution_option.disabled = display_mode.get_selected_id() == 1


func _on_audio_slider_changed(value: float, bus_name: String, value_label: Label) -> void:
	_update_percent_label(value_label, value)
	if not _loading_controls:
		SettingsManager.set_audio_percent(bus_name, value)


func _on_gameplay_slider_changed(value: float, key: String, value_label: Label) -> void:
	_update_percent_label(value_label, value)
	if not _loading_controls:
		SettingsManager.set_gameplay_setting(key, value)


func _on_mouse_drag_toggled(enabled: bool) -> void:
	if not _loading_controls:
		SettingsManager.set_gameplay_setting("mouse_drag_enabled", enabled)


func _on_display_mode_selected(_index: int) -> void:
	_update_resolution_enabled()


func _on_apply_display_pressed() -> void:
	var mode := "fullscreen" if display_mode.get_selected_id() == 1 else "windowed"
	var resolution: Vector2i = SettingsManager.get_windowed_resolution()
	if resolution_option.item_count > 0:
		var selected_resolution: Variant = resolution_option.get_item_metadata(resolution_option.selected)
		if typeof(selected_resolution) == TYPE_VECTOR2I:
			resolution = selected_resolution
	SettingsManager.apply_display_preferences(mode, resolution)
	_setup_display_options()


func _on_reset_pressed() -> void:
	SettingsManager.reset_to_defaults()
	_load_controls_from_manager()


func _update_percent_label(label: Label, value: float) -> void:
	label.text = "%d%%" % roundi(value)


func _on_back_button_pressed() -> void:
	if opened_in_game:
		queue_free()
		return
	get_tree().change_scene_to_file("res://scenes/menus/main_menu.tscn")
