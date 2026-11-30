## Autoload for saved audio, display, and gameplay settings plus shared sound playback.
extends Node

const CONFIG_PATH := "user://cybershield_settings.cfg"
const SETTINGS_VERSION := 2
const GAME_SPEED_OPTIONS: Array[float] = [1.0, 1.5, 2.0]
const DEFAULTS := {
	"audio": {"master": 100.0, "music": 100.0, "sfx": 100.0},
	"display": {"mode": "windowed", "resolution": Vector2i(960, 540)},
	"gameplay": {"camera_speed_percent": 100.0, "zoom_sensitivity_percent": 100.0, "mouse_drag_enabled": true}
}
const WINDOW_RESOLUTIONS: Array[Vector2i] = [Vector2i(640, 360), Vector2i(800, 450), Vector2i(960, 540), Vector2i(1024, 576), Vector2i(1280, 720), Vector2i(1366, 768), Vector2i(1440, 810), Vector2i(1600, 900), Vector2i(1680, 945), Vector2i(1920, 1080)]

## Reusable UI click sound routed through the SFX bus.
@export var button_click_stream: AudioStream
## Sound played when an Antivirus successfully attacks malware.
@export var antivirus_attack_stream: AudioStream

@onready var _button_player: AudioStreamPlayer = $ButtonPlayer
@onready var _attack_player: AudioStreamPlayer = $AttackPlayer

var _settings: Dictionary = {}
var _last_button_sfx_msec: int = 0
var _last_attack_sfx_msec: int = 0
var _game_speed: float = 1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	reset_game_speed()
	_load_settings()
	_apply_audio_settings()
	_apply_display_settings(false)
	_button_player.stream = button_click_stream
	_attack_player.stream = antivirus_attack_stream
	get_tree().node_added.connect(_on_node_added)
	get_tree().scene_changed.connect(_on_scene_changed)
	call_deferred("_connect_scene_buttons")


## Returns the saved percentage for the named audio bus control.
func get_audio_percent(bus_name: String) -> float:
	var key := bus_name.to_lower()
	return float(_settings.get("audio", {}).get(key, 100.0))


## Updates and persists one audio bus volume percentage.
func set_audio_percent(bus_name: String, value: float) -> void:
	var key := bus_name.to_lower()
	if key not in ["master", "music", "sfx"]:
		return
	_settings["audio"][key] = clampf(value, 0.0, 100.0)
	_apply_audio_bus(key)
	_save_settings()


## Returns one saved gameplay option, falling back to its default.
func get_gameplay_setting(key: String) -> Variant:
	return _settings.get("gameplay", {}).get(key, DEFAULTS["gameplay"].get(key))


## Applies one of the supported gameplay time-scale multipliers.
func set_game_speed(multiplier: float) -> void:
	if not GAME_SPEED_OPTIONS.has(multiplier):
		return
	_game_speed = multiplier
	Engine.time_scale = _game_speed


## Returns the active gameplay time-scale multiplier.
func get_game_speed() -> float:
	return _game_speed


## Restores normal gameplay speed.
func reset_game_speed() -> void:
	_game_speed = 1.0
	Engine.time_scale = _game_speed


## Updates and persists one supported gameplay option.
func set_gameplay_setting(key: String, value: Variant) -> void:
	if not DEFAULTS["gameplay"].has(key):
		return
	if key == "camera_speed_percent":
		value = clampf(float(value), 25.0, 300.0)
	elif key == "zoom_sensitivity_percent":
		value = clampf(float(value), 25.0, 250.0)
	_settings["gameplay"][key] = value
	_save_settings()


## Returns the saved window mode, either `windowed` or `fullscreen`.
func get_display_mode() -> String:
	return str(_settings["display"]["mode"])


## Returns the saved windowed resolution.
func get_windowed_resolution() -> Vector2i:
	var resolution: Vector2i = _settings["display"]["resolution"]
	return resolution


## Returns the largest supported window size within the screen and design limits.
func get_windowed_max_resolution() -> Vector2i:
	var screen_size := _current_screen_size()
	return Vector2i(mini(screen_size.x, 1920), mini(screen_size.y, 1080))


## Returns the smallest supported window size for the current display.
func get_windowed_min_resolution() -> Vector2i:
	var maximum := get_windowed_max_resolution()
	return Vector2i(mini(maximum.x, 640), mini(maximum.y, 360))


## Lists supported window sizes that fit the current display.
func get_available_window_resolutions() -> Array[Vector2i]:
	var maximum := get_windowed_max_resolution()
	var available: Array[Vector2i] = []
	for resolution in WINDOW_RESOLUTIONS:
		if resolution.x <= maximum.x and resolution.y <= maximum.y:
			available.append(resolution)
	var saved := get_windowed_resolution()
	if saved.x > 0 and saved.y > 0 and saved.x <= maximum.x and saved.y <= maximum.y and not available.has(saved):
		available.append(saved)
	if available.is_empty():
		available.append(maximum)
	return available


## Applies, validates, and saves the chosen window mode and windowed resolution.
func apply_display_preferences(mode: String, resolution: Vector2i) -> void:
	var safe_mode := mode if mode in ["windowed", "fullscreen"] else "windowed"
	var safe_resolution := _clamp_windowed_resolution(resolution)
	_settings["display"]["mode"] = safe_mode
	_settings["display"]["resolution"] = safe_resolution
	_apply_display_settings(true)
	_save_settings()


## Restores fresh-install audio, display, and gameplay settings.
func reset_to_defaults() -> void:
	_settings = _make_defaults()
	_apply_audio_settings()
	_apply_display_settings(true)
	_save_settings()


## Plays the reusable UI click sound when the asset is assigned.
func play_button_click() -> void:
	if button_click_stream == null:
		return
	var now := Time.get_ticks_msec()
	if now - _last_button_sfx_msec < 45:
		return
	_last_button_sfx_msec = now
	_button_player.stream = button_click_stream
	_button_player.play()


## Plays the rate-limited Antivirus attack sound when the asset is assigned.
func play_antivirus_attack_sfx() -> void:
	if antivirus_attack_stream == null:
		return
	var now := Time.get_ticks_msec()
	if _attack_player.playing or now - _last_attack_sfx_msec < 160:
		return
	_last_attack_sfx_msec = now
	_attack_player.stream = antivirus_attack_stream
	_attack_player.play()


func _make_defaults() -> Dictionary:
	return {"audio": DEFAULTS["audio"].duplicate(true), "display": DEFAULTS["display"].duplicate(true), "gameplay": DEFAULTS["gameplay"].duplicate(true)}


func _load_settings() -> void:
	_settings = _make_defaults()
	var config := ConfigFile.new()
	if config.load(CONFIG_PATH) != OK:
		return
	var saved_version := int(config.get_value("meta", "version", 0))
	for key in ["master", "music", "sfx"]:
		var loaded_value: Variant = config.get_value("audio", key, _settings["audio"][key])
		if typeof(loaded_value) == TYPE_INT or typeof(loaded_value) == TYPE_FLOAT:
			_settings["audio"][key] = clampf(float(loaded_value), 0.0, 100.0)
	var mode: Variant = config.get_value("display", "mode", "windowed")
	if typeof(mode) == TYPE_STRING and mode in ["windowed", "fullscreen"]:
		_settings["display"]["mode"] = mode
	var resolution: Variant = config.get_value("display", "resolution", Vector2i(960, 540))
	if typeof(resolution) == TYPE_VECTOR2I:
		_settings["display"]["resolution"] = resolution
	for key in ["camera_speed_percent", "zoom_sensitivity_percent"]:
		var value: Variant = config.get_value("gameplay", key, _settings["gameplay"][key])
		if typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT:
			var max_value := 300.0 if key == "camera_speed_percent" else 250.0
			_settings["gameplay"][key] = clampf(float(value), 25.0, max_value)
	var drag_enabled: Variant = config.get_value("gameplay", "mouse_drag_enabled", true)
	if typeof(drag_enabled) == TYPE_BOOL:
		_settings["gameplay"]["mouse_drag_enabled"] = drag_enabled
	# Earlier builds treated 1920x1080 as the default and saved it automatically.
	# Migrate that old default once while preserving other saved window sizes.
	if saved_version < SETTINGS_VERSION and _settings["display"]["mode"] == "windowed" and _settings["display"]["resolution"] == Vector2i(1920, 1080):
		_settings["display"]["resolution"] = Vector2i(960, 540)
	_save_settings()


func _save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("meta", "version", SETTINGS_VERSION)
	for section in _settings:
		for key in _settings[section]:
			config.set_value(section, key, _settings[section][key])
	config.save(CONFIG_PATH)


func _apply_audio_settings() -> void:
	for key in ["master", "music", "sfx"]:
		_apply_audio_bus(key)


func _apply_audio_bus(bus_name: String) -> void:
	var audio_bus_names := {"master": "Master", "music": "Music", "sfx": "SFX"}
	var index := AudioServer.get_bus_index(audio_bus_names[bus_name])
	if index < 0:
		return
	var percent := float(_settings["audio"][bus_name])
	AudioServer.set_bus_volume_db(index, -80.0 if percent <= 0.0 else linear_to_db(percent / 100.0))


func _apply_display_settings(save_after: bool) -> void:
	var requested: Vector2i = _settings["display"]["resolution"]
	var resolution := _clamp_windowed_resolution(requested)
	if resolution != requested:
		_settings["display"]["resolution"] = resolution
	if str(_settings["display"]["mode"]) == "fullscreen":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		call_deferred("_apply_windowed_geometry", resolution)
	if save_after:
		_save_settings()


func _apply_windowed_geometry(resolution: Vector2i) -> void:
	# Let the window manager finish the mode transition before resizing.
	await get_tree().process_frame
	resolution = _clamp_windowed_resolution(resolution)
	DisplayServer.window_set_size(resolution)
	var screen_size := _current_screen_size()
	var centered_offset := Vector2i(
		floori(float(screen_size.x - resolution.x) / 2.0),
		floori(float(screen_size.y - resolution.y) / 2.0)
	)
	DisplayServer.window_set_position(DisplayServer.screen_get_position(DisplayServer.window_get_current_screen()) + centered_offset)


func _clamp_windowed_resolution(requested: Vector2i) -> Vector2i:
	var maximum := get_windowed_max_resolution()
	var minimum := get_windowed_min_resolution()
	return Vector2i(
		clampi(requested.x, minimum.x, maximum.x),
		clampi(requested.y, minimum.y, maximum.y)
	)


func _current_screen_size() -> Vector2i:
	var screen_index := DisplayServer.window_get_current_screen()
	var screen_size := DisplayServer.screen_get_size(screen_index)
	return screen_size if screen_size.x > 0 and screen_size.y > 0 else Vector2i(1920, 1080)


func _on_node_added(node: Node) -> void:
	if node is BaseButton:
		call_deferred("_connect_button", node)


func _on_scene_changed() -> void:
	reset_game_speed()
	call_deferred("_connect_scene_buttons")


func _connect_scene_buttons() -> void:
	var scene := get_tree().current_scene
	if is_instance_valid(scene):
		_connect_buttons_recursive(scene)


func _connect_buttons_recursive(parent: Node) -> void:
	for child in parent.get_children():
		if child is BaseButton:
			_connect_button(child)
		_connect_buttons_recursive(child)


func _connect_button(button: BaseButton) -> void:
	if not is_instance_valid(button) or button.pressed.is_connected(_on_ui_button_pressed):
		return
	button.pressed.connect(_on_ui_button_pressed)


func _on_ui_button_pressed() -> void:
	play_button_click()
