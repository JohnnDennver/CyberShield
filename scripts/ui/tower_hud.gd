## Updates the gameplay HUD, tower panel, malware information, and player action feedback.
extends Control


# ============================================================
# TOWER SELECTION BUTTONS
# ============================================================

@export_category("Tower Selection Buttons")

## HUD button that starts a drag purchase for Antivirus.
@export var antivirus_button: Button
## HUD button that starts a drag purchase for Firewall.
@export var firewall_button: Button
## HUD button that starts a drag purchase for IDS.
@export var ids_button: Button


# ============================================================
# TOP BAR
# ============================================================

@export_category("Top Bar")

## Progress bar showing current CPU integrity.
@export var cpu_health_bar: ProgressBar
## Label showing the player's current Security Credits.
@export var credits_value: Label
## Label showing the current wave and total wave count.
@export var wave_value: Label
## Label showing the time remaining in the current wave.
@export var timer_value: Label


# ============================================================
# NOTIFICATION
# ============================================================

@export_category("Notification")

## Label used for short gameplay action feedback.
@export var notification_label: Label
## Persistent warning label used during malware introductions.
@export var warning_notification: Label


# ============================================================
# TOWER INFORMATION
# ============================================================

@export_category("Tower Information")

## Container shown while a placed tower is selected.
@export var tower_info_container: Control
## Panel containing the selected tower's detail card.
@export var tower_info_panel: Control

## Selected tower's display name.
@export var tower_name: Label
## Selected tower's current upgrade level.
@export var tower_level: Label
## Selected tower's damage statistic label.
@export var damage_label: Label
## Selected tower's range statistic label.
@export var range_label: Label
## Selected tower's maximum-target or barrier-capacity label.
@export var targets_label: Label
## Scene-authored Antivirus description text.
@export var antivirus_description: RichTextLabel
## Scene-authored Firewall description text.
@export var firewall_description: RichTextLabel
## Scene-authored IDS description text.
@export var ids_description: RichTextLabel

## Optional text health readout associated with the tower health bar.
@export var tower_health_label: Label
## Progress bar showing the selected tower's health.
@export var tower_health_bar: ProgressBar

@onready var antivirus_card: Control = $TowerInfoContainer/TowerInfoPanel/AntivirusTowerInfoContainerTowerDescription
@onready var firewall_card: Control = $TowerInfoContainer/TowerInfoPanel/FirewallTowerInfoContainerTowerDescription
@onready var ids_card: Control = $TowerInfoContainer/TowerInfoPanel/IDSTowerInfoContainerTowerDescription
@onready var firewall_category: HBoxContainer = $TowerInfoContainer/TowerInfoPanel/FirewallTowerInfoContainerTowerDescription/TowerInfoCategory
@onready var firewall_no_barrier_label: Label = $TowerInfoContainer/TowerInfoPanel/FirewallTowerInfoContainerTowerDescription/TowerInfoCategory/NoBarrierLabel
@onready var firewall_barrier_rows: Array[Control] = [
	$TowerInfoContainer/TowerInfoPanel/FirewallTowerInfoContainerTowerDescription/TowerInfoCategory/FrontHBoxBarrierContainer,
	$TowerInfoContainer/TowerInfoPanel/FirewallTowerInfoContainerTowerDescription/TowerInfoCategory/LeftHBoxBarrierContainer2,
	$TowerInfoContainer/TowerInfoPanel/FirewallTowerInfoContainerTowerDescription/TowerInfoCategory/RightHBoxBarrierContainer3,
	$TowerInfoContainer/TowerInfoPanel/FirewallTowerInfoContainerTowerDescription/TowerInfoCategory/BackHBoxBarrierContainer4,
]
const FIREWALL_BARRIER_PANEL_SIDES: Array[String] = ["Front", "Left", "Right", "Back"]
var firewall_barrier_separation: int = 20
var firewall_info_layout_expanded := false
var tower_info_initial_minimum_size := Vector2.ZERO
var tower_info_initial_maximum_size := Vector2.ZERO

## Button used to upgrade the selected tower.
@export var upgrade_button: Button
## Button used to sell/remove the selected tower.
@export var remove_button: Button


# ============================================================
# GAME REFERENCES
# ============================================================

@export_category("Game References")

## TowerManager used for purchases, upgrades, and removals.
@export var tower_manager: Node
## CPU node whose integrity is shown in the HUD.
@export var cpu: Node
## WaveManager used to display wave state and malware availability.
@export var wave_manager: Node


# ============================================================
# SELECTED TOWER
# ============================================================

@export_category("Selected Tower")

## Runtime reference to the tower whose detail card is currently displayed.
@export var selected_tower: Node = null


# ============================================================
# PAUSE MENU
# ============================================================

const PAUSE_SETTINGS_SCENE: PackedScene = preload(
	"res://scenes/ui/pause_settings.tscn"
)
const GAMEPLAY_NOTIFICATION_SCENE: PackedScene = preload(
	"res://scenes/ui/gameplay_notification_overlay.tscn"
)
const MALWARE_WARNING_OVERLAY_SCENE: PackedScene = preload(
	"res://scenes/ui/malware_warning_overlay.tscn"
)
const GAME_SPEED_MULTIPLIERS: Array[float] = [1.0, 1.5, 2.0]
const GAME_SPEED_LABELS: Array[String] = ["1x", "1.5x", "2x"]

@onready var hint_button: Button = $TopBar/TopBarContainer/HintButton
@onready var malware_type_container: Control = $MalwareTypeContainer
@onready var malware_info_container: Control = $MalwareInfoContainer
@onready var malware_type_buttons: Array[BaseButton] = [
	$MalwareTypeContainer/MalwareType/VirusButton,
	$MalwareTypeContainer/MalwareType/WormsButton,
	$MalwareTypeContainer/MalwareType/TrojanButton,
]
@onready var malware_info_panels: Array[Control] = [
	$MalwareInfoContainer/MalwareInfoPanel/VirusInfoContainer,
	$MalwareInfoContainer/MalwareInfoPanel/WormsInfoContainer,
	$MalwareInfoContainer/MalwareInfoPanel/TrojanInfoContainer,
]
@onready var hint_description: Control = $TopBar/TopBarContainer/HintButton/HintDescription
@onready var virus_hint_container: Control = get_node_or_null(
	"TopBar/TopBarContainer/HintButton/HintDescription/VirusHintContainer"
) as Control
@onready var worms_hint_container: Control = get_node_or_null(
	"TopBar/TopBarContainer/HintButton/HintDescription/WormsHintContainer"
) as Control
@onready var trojan_hint_container: Control = get_node_or_null(
	"TopBar/TopBarContainer/HintButton/HintDescription/TrojanHintContainer"
) as Control
var selected_malware_type: String = ""
var malware_type_unselected_offsets: Array[Vector2] = []
var hint_open: bool = false

@export_category("Game Speed Button")
## Icons used for the 1x, 1.5x, and 2x speed states, in order.
@export var speed_icons: Array[Texture2D] = []
## Maximum display width, in pixels, for the selected speed icon.
@export_range(8, 128, 1) var speed_icon_max_width: int = 32

var pause_button: Button
var speed_button: Button
var game_speed_index: int = 0
var pause_settings: Control
var gameplay_notifications: Control
var malware_warning_overlay: Control
var notification_time_remaining: float = 0.0
var ready_notification_wave: int = 0
var warning_time_remaining: float = 0.0
var warning_wave_number: int = 0
var displayed_warning_wave: int = 0
var warning_pulse_tween: Tween

var cpu_health_fill_style: StyleBoxFlat
var cpu_health_background_style: StyleBoxFlat
var cpu_critical_pulse_tween: Tween
var cpu_pulse_state: int = 0
var alert_progress_bars: Array[ProgressBar] = []
var alert_progress_fill_styles: Array[StyleBoxFlat] = []
var alert_progress_pulse_states: Array[int] = []
var alert_progress_colors: Array[Color] = []
var alert_pulse_elapsed: float = 0.0

const WARNING_PULSE_DURATION: float = 3.0
const CPU_HEALTH_CYAN := Color(0.0, 0.82, 1.0, 1.0)
const CPU_HEALTH_ORANGE := Color(1.0, 0.43, 0.05, 1.0)
const CPU_HEALTH_RED := Color(1.0, 0.12, 0.12, 1.0)
const CPU_HEALTH_BORDER_CYAN := Color(0.0, 0.53, 1.0, 1.0)
const CPU_ORANGE_PULSE_HALF_PERIOD: float = 0.55
const CPU_RED_PULSE_HALF_PERIOD: float = 0.28
const ALERT_PROGRESS_CYAN := Color(0.0, 1.0, 1.0, 1.0)
const ALERT_ORANGE_PULSE_PERIOD: float = 1.6
const ALERT_RED_PULSE_PERIOD: float = 0.8


# ============================================================
# READY
# ============================================================

func _ready() -> void:
	# The HUD owns the pause controls, so it must remain responsive
	# while the SceneTree is paused.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_cpu_health_styles()
	_setup_tower_alert_progress_styles()
	_capture_malware_type_unselected_offsets()
	_connect_malware_info_buttons()
	if is_instance_valid(hint_description):
		hint_description.hide()
	_build_pause_controls()
	_build_speed_control()
	_build_gameplay_notifications()

	print("===================================")
	print("CYBERSHIELD TOWER HUD STARTED")
	print("===================================")

	# I allow mouse input to pass through the HUD background
	# so I can still interact with towers in the 3D world.
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	# I automatically find the TowerInfoContainer if the
	# Inspector reference was not assigned correctly.
	if not is_instance_valid(tower_info_container):
		var auto_container := find_child(
			"TowerInfoContainer",
			true,
			false
		)

		if auto_container is Control:
			tower_info_container = auto_container as Control
	if is_instance_valid(tower_info_container) and is_instance_valid(tower_info_panel):
		tower_info_initial_minimum_size = tower_info_container.custom_minimum_size
		tower_info_initial_maximum_size = tower_info_container.custom_maximum_size

	# I automatically find the TowerInfoPanel when possible.
	if not is_instance_valid(tower_info_panel):
		var auto_panel := find_child(
			"TowerInfoPanel",
			true,
			false
		)

		if auto_panel is Control:
			tower_info_panel = auto_panel as Control

	# I keep the tower information hidden until I select
	# an actual tower.
	hide_tower_info()

	# I verify the manually assigned HUD references.
	_print_hud_reference_status()

	# I find gameplay systems automatically only when
	# they have not been assigned manually.
	if not is_instance_valid(tower_manager):
		tower_manager = get_tree().current_scene.get_node_or_null(
			"TowerManager"
		)

	if not is_instance_valid(cpu):
		cpu = get_tree().current_scene.get_node_or_null(
			"CPUModel"
		)

	if not is_instance_valid(cpu):
		cpu = get_tree().current_scene.get_node_or_null(
			"CPU"
		)

	if not is_instance_valid(wave_manager):
		wave_manager = get_tree().current_scene.get_node_or_null(
			"WaveManager"
		)
	if is_instance_valid(wave_manager):
		var display_wave := int(wave_manager.get("current_wave"))
		if wave_manager.get("wave_active") != true:
			display_wave += 1
		_update_malware_type_availability(display_wave)
		_set_malware_information_visible(false)
	else:
		# Keep the panel usable in isolated HUD previews without a WaveManager.
		for button in malware_type_buttons:
			if is_instance_valid(button):
				button.show()
		_select_malware_info("virus")

	if is_instance_valid(wave_manager) and wave_manager.has_signal("wave_preview_requested"):
		var preview_callable := Callable(self, "_on_wave_preview_requested")
		if not wave_manager.is_connected("wave_preview_requested", preview_callable):
			wave_manager.connect("wave_preview_requested", preview_callable)
	if is_instance_valid(wave_manager) and wave_manager.has_signal("wave_started"):
		var wave_started_callable := Callable(self, "_on_wave_started")
		if not wave_manager.is_connected("wave_started", wave_started_callable):
			wave_manager.connect("wave_started", wave_started_callable)
	if is_instance_valid(wave_manager) and wave_manager.has_signal("first_malware_spawned"):
		var first_spawn_callable := Callable(self, "_on_first_malware_spawned")
		if not wave_manager.is_connected("first_malware_spawned", first_spawn_callable):
			wave_manager.connect("first_malware_spawned", first_spawn_callable)
		if wave_manager.has_signal("wave_finished"):
			var wave_finished_callable := Callable(self, "_on_wave_finished")
			if not wave_manager.is_connected("wave_finished", wave_finished_callable):
				wave_manager.connect("wave_finished", wave_finished_callable)

	if is_instance_valid(notification_label):
		notification_label.hide()
	if is_instance_valid(warning_notification):
		warning_notification.focus_mode = Control.FOCUS_NONE
		warning_notification.mouse_filter = Control.MOUSE_FILTER_IGNORE
		warning_notification.hide()

	if is_instance_valid(tower_manager):
		print("TowerManager: FOUND")
	else:
		print("TowerManager: NOT FOUND")

	if is_instance_valid(cpu):
		print("CPU: FOUND")
	else:
		print("CPU: NOT FOUND")

	if is_instance_valid(wave_manager):
		print("WaveManager: FOUND")
	else:
		print("WaveManager: NOT FOUND")

	print("Tower Information Panel: READY")


func _connect_malware_info_buttons() -> void:
	var malware_types: Array[String] = ["virus", "worms", "trojan"]
	for index in range(malware_type_buttons.size()):
		var button := malware_type_buttons[index]
		if is_instance_valid(button):
			var callback := _select_malware_info.bind(malware_types[index])
			if not button.pressed.is_connected(callback):
				button.pressed.connect(callback)
	if is_instance_valid(hint_button) and not hint_button.pressed.is_connected(
		_on_hint_button_pressed
	):
		hint_button.pressed.connect(_on_hint_button_pressed)


func _capture_malware_type_unselected_offsets() -> void:
	malware_type_unselected_offsets.clear()
	for button in malware_type_buttons:
		if is_instance_valid(button):
			button.offset_transform_enabled = true
			malware_type_unselected_offsets.append(button.offset_transform_position)
		else:
			malware_type_unselected_offsets.append(Vector2(0.0, 10.0))


func _on_hint_button_pressed() -> void:
	hint_open = not hint_open
	if is_instance_valid(hint_button):
		hint_button.tooltip_text = "Hide Hint" if hint_open else "Need Help?"
	if not selected_malware_type.is_empty():
		_set_hint_type(selected_malware_type)
	_update_selected_malware_display()


func _set_hint_type(malware_type: String) -> void:
	var normalized_type := malware_type.to_lower()
	if normalized_type == "worm":
		normalized_type = "worms"
	var hint_containers: Array[Control] = [
		virus_hint_container,
		worms_hint_container,
		trojan_hint_container,
	]
	var types: Array[String] = ["virus", "worms", "trojan"]
	var text_names: Array[String] = [
		"VirusHintText",
		"WormsHintText",
		"TrojanHintText",
	]
	for index in range(types.size()):
		var is_selected := types[index] == normalized_type
		var hint_container := hint_containers[index]
		if not is_instance_valid(hint_container):
			continue
		hint_container.visible = is_selected
		var hint_content := hint_container.get_node_or_null(
			"PanelContainer/HintContent"
		)
		if not is_instance_valid(hint_content):
			continue
		for text_index in range(text_names.size()):
			var hint_text := hint_content.get_node_or_null(
				text_names[text_index]
			) as RichTextLabel
			if is_instance_valid(hint_text):
				hint_text.visible = is_selected and text_index == index


func _update_selected_malware_display() -> void:
	if not selected_malware_type.is_empty():
		_set_hint_type(selected_malware_type)
	if is_instance_valid(hint_description):
		hint_description.visible = hint_open
	if is_instance_valid(hint_button):
		hint_button.set_pressed_no_signal(hint_open)


func _select_malware_info(malware_type: String) -> void:
	var normalized_type := malware_type.to_lower()
	if normalized_type == "worm":
		normalized_type = "worms"
	var type_index := ["virus", "worms", "trojan"].find(normalized_type)
	if type_index < 0 or type_index >= malware_type_buttons.size():
		return
	var selected_button := malware_type_buttons[type_index]
	if not is_instance_valid(selected_button) or not selected_button.visible:
		return
	selected_malware_type = normalized_type
	_set_hint_type(normalized_type)
	for index in range(malware_type_buttons.size()):
		var button := malware_type_buttons[index]
		if not is_instance_valid(button):
			continue
		button.set_pressed_no_signal(button == selected_button)
		button.offset_transform_enabled = true
		button.offset_transform_position = (
			Vector2.ZERO
			if button == selected_button
			else malware_type_unselected_offsets[index]
		)
	for index in range(malware_info_panels.size()):
		var info_panel := malware_info_panels[index]
		if is_instance_valid(info_panel):
			info_panel.visible = index == type_index
	if is_instance_valid(malware_info_container):
		malware_info_container.show()
	_update_selected_malware_display()


func _update_malware_type_availability(wave_number: int) -> void:
	var types: Array[String] = ["virus", "worms", "trojan"]
	var buttons := malware_type_buttons
	var first_available_type := ""
	var selected_type_is_available := false
	var available_count := 0

	for index in range(types.size()):
		var button := buttons[index]
		if not is_instance_valid(button):
			continue

		var available := false
		if is_instance_valid(wave_manager) and wave_manager.has_method(
			"is_malware_type_available"
		):
			available = bool(wave_manager.call(
				"is_malware_type_available",
				types[index],
				wave_number
			))
		button.visible = available
		malware_type_buttons[index].disabled = not available
		if available:
			available_count += 1

		if available and first_available_type.is_empty():
			first_available_type = types[index]
		if available and types[index] == selected_malware_type:
			selected_type_is_available = true

	if first_available_type.is_empty():
		selected_malware_type = ""
		hint_open = false
		if is_instance_valid(malware_type_container):
			malware_type_container.hide()
		if is_instance_valid(malware_info_container):
			malware_info_container.hide()
		for info_panel in malware_info_panels:
			if is_instance_valid(info_panel):
				info_panel.hide()
		if is_instance_valid(hint_description):
			hint_description.hide()
		if is_instance_valid(hint_button):
			hint_button.set_pressed_no_signal(false)
		return
	if is_instance_valid(malware_type_container):
		malware_type_container.show()

	if selected_type_is_available:
		_select_malware_info(selected_malware_type)
	else:
		_select_malware_info(first_available_type)


# ============================================================
# PROCESS
# ============================================================

func _process(delta: float) -> void:
	if get_tree().paused:
		_stop_warning_pulse()
		return
	if not _is_gameplay_active():
		if is_instance_valid(notification_label):
			notification_label.hide()
		if is_instance_valid(warning_notification):
			warning_notification.hide()
		warning_time_remaining = 0.0
		_stop_warning_pulse()
		return

	if warning_time_remaining > 0.0:
		if not is_instance_valid(warning_pulse_tween) or not warning_pulse_tween.is_running():
			_start_warning_pulse()
		warning_time_remaining = maxf(warning_time_remaining - delta, 0.0)
		if warning_time_remaining == 0.0:
			_stop_warning_pulse()
			_compact_warning_notification()

	if notification_time_remaining > 0.0:
		notification_time_remaining = maxf(
			notification_time_remaining - delta,
			0.0
		)
		if notification_time_remaining == 0.0 and is_instance_valid(notification_label):
			notification_label.hide()
			if ready_notification_wave > 0:
				ready_notification_wave = 0
				if is_instance_valid(wave_manager) and wave_manager.has_method(
					"confirm_ready_notification_closed"
				):
					wave_manager.call("confirm_ready_notification_closed")

	_update_game_information()
	_update_tower_unlocks()

	# I continuously refresh the selected tower information
	# while the tower still exists.
	if is_instance_valid(selected_tower):
		_update_selected_tower_info()
	else:
		# I clear the selection when the tower no longer exists.
		selected_tower = null
		hide_tower_info()
	_update_alert_progress_pulses(delta)


func _input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return
	if event.keycode != KEY_ESCAPE or not event.pressed or event.echo:
		return
	if not _is_gameplay_active():
		return
	if get_node_or_null("InGameEncyclopedia") != null:
		return

	if is_instance_valid(pause_settings):
		pause_settings.call("toggle_pause_menu")
	get_viewport().set_input_as_handled()


func _build_pause_controls() -> void:
	pause_button = $PauseButton
	pause_button.focus_mode = Control.FOCUS_NONE
	pause_button.mouse_filter = Control.MOUSE_FILTER_STOP
	pause_button.add_theme_font_size_override("font_size", 22)
	var pause_button_style := StyleBoxFlat.new()
	pause_button_style.content_margin_left = 14.0
	pause_button_style.content_margin_right = 14.0
	pause_button_style.bg_color = Color(0.025, 0.09, 0.17, 0.98)
	pause_button_style.border_color = Color(0.0, 0.66, 1.0)
	pause_button_style.set_border_width_all(2)
	pause_button_style.set_corner_radius_all(8)
	pause_button.add_theme_stylebox_override("normal", pause_button_style)
	var pause_button_hover := pause_button_style.duplicate() as StyleBoxFlat
	pause_button_hover.bg_color = Color(0.03, 0.19, 0.3, 1.0)
	pause_button_hover.border_color = Color(0.25, 0.94, 1.0)
	pause_button.add_theme_stylebox_override("hover", pause_button_hover)
	pause_button.add_theme_stylebox_override("pressed", pause_button_hover)
	pause_button.add_theme_color_override("font_color", Color(0.82, 0.96, 1.0))
	pause_button.pressed.connect(_open_pause_menu)

	pause_settings = PAUSE_SETTINGS_SCENE.instantiate() as Control
	pause_settings.name = "PauseSettings"
	add_child(pause_settings)


func _build_gameplay_notifications() -> void:
	gameplay_notifications = GAMEPLAY_NOTIFICATION_SCENE.instantiate()
	gameplay_notifications.name = "GameplayNotificationOverlay"
	add_child(gameplay_notifications)
	gameplay_notifications.connect(
		"wave_preview_finished",
		_on_wave_preview_finished
	)
	malware_warning_overlay = MALWARE_WARNING_OVERLAY_SCENE.instantiate() as Control
	malware_warning_overlay.name = "MalwareWarningOverlay"
	add_child(malware_warning_overlay)
	malware_warning_overlay.closed.connect(_on_malware_warning_overlay_closed)


func _on_first_malware_spawned(wave_number: int) -> void:
	if not is_instance_valid(malware_warning_overlay):
		_set_malware_information_visible(true)
		return
	if get_tree().paused:
		return
	malware_warning_overlay.call("show_wave_malware", wave_number)
	malware_warning_overlay.show()
	get_tree().paused = true


func _on_malware_warning_overlay_closed() -> void:
	if is_instance_valid(malware_warning_overlay):
		malware_warning_overlay.hide()
	_set_malware_information_visible(true)
	var current_scene := get_tree().current_scene
	if is_instance_valid(current_scene) and current_scene.has_method("is_game_over"):
		if current_scene.call("is_game_over"):
			return
	if is_instance_valid(current_scene) and current_scene.has_method("is_victory"):
		if current_scene.call("is_victory"):
			return
	get_tree().paused = false


func _set_malware_information_visible(is_visible: bool) -> void:
	if is_instance_valid(malware_type_container):
		malware_type_container.visible = is_visible
	if is_instance_valid(malware_info_container):
		malware_info_container.visible = is_visible


func _build_speed_control() -> void:
	speed_button = $TopBar/TopBarContainer/SpeedButton
	speed_button.focus_mode = Control.FOCUS_NONE
	speed_button.add_theme_constant_override(
		"icon_max_width",
		speed_icon_max_width
	)
	speed_button.pressed.connect(_cycle_game_speed)
	game_speed_index = 0
	SettingsManager.set_game_speed(GAME_SPEED_MULTIPLIERS[game_speed_index])
	_update_speed_button()


func _cycle_game_speed() -> void:
	if get_tree().paused or not _is_gameplay_active():
		return

	game_speed_index = (game_speed_index + 1) % GAME_SPEED_MULTIPLIERS.size()
	SettingsManager.set_game_speed(GAME_SPEED_MULTIPLIERS[game_speed_index])
	_update_speed_button()


func _update_speed_button() -> void:
	if not is_instance_valid(speed_button):
		return

	speed_button.text = GAME_SPEED_LABELS[game_speed_index]
	speed_button.tooltip_text = "Gameplay speed: %s (click to change)" % GAME_SPEED_LABELS[game_speed_index]
	speed_button.icon = null
	if speed_icons.size() > game_speed_index:
		speed_button.icon = speed_icons[game_speed_index]


func _is_gameplay_active() -> bool:
	var current_scene := get_tree().current_scene
	if not is_instance_valid(current_scene):
		return false
	if current_scene.has_method("is_game_over") and current_scene.call("is_game_over"):
		return false
	if current_scene.has_method("is_victory") and current_scene.call("is_victory"):
		return false
	return visible


func _open_pause_menu() -> void:
	if is_instance_valid(pause_settings):
		pause_settings.call("open_pause_menu")


func _on_wave_started(wave_number: int) -> void:
	_update_malware_type_availability(wave_number)
	# Waves 1–3 introduce a new malware type. Keep the malware
	# reference hidden until its spawn-triggered overlay is closed.
	_set_malware_information_visible(wave_number > 3)
	ready_notification_wave = 0
	if is_instance_valid(notification_label):
		notification_label.hide()
	if is_instance_valid(warning_notification):
		warning_notification.hide()


func _on_wave_preview_requested(wave_number: int) -> void:
	_update_malware_type_availability(wave_number)
	_set_malware_information_visible(false)
	if is_instance_valid(gameplay_notifications):
		var incoming_malware: PackedStringArray = []
		if is_instance_valid(wave_manager) and wave_manager.has_method(
			"is_malware_type_available"
		):
			for malware_type in ["Virus", "Worm", "Trojan"]:
				if wave_manager.call(
					"is_malware_type_available",
					malware_type,
					wave_number
				):
					incoming_malware.append(malware_type)
		var malware_summary := ", ".join(incoming_malware)
		if malware_summary.is_empty():
			malware_summary = "Unknown"
		gameplay_notifications.call(
			"show_wave_preview",
			wave_number,
			malware_summary
		)
	else:
		_on_wave_preview_finished(wave_number)


func _on_wave_preview_finished(wave_number: int) -> void:
	if is_instance_valid(wave_manager) and wave_manager.has_method(
		"begin_wave_after_preview"
	):
		wave_manager.call("begin_wave_after_preview", wave_number)


func _compact_warning_notification() -> void:
	if not is_instance_valid(warning_notification):
		return
	warning_notification.set_anchors_preset(Control.PRESET_TOP_LEFT)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(warning_notification, "position", Vector2(100.0, 180.0), 0.45)
	tween.tween_property(warning_notification, "size", Vector2(182.0, 47.0), 0.45)
	tween.tween_property(warning_notification, "scale", Vector2.ONE, 0.45)
	tween.chain()
	tween.tween_callback(func() -> void:
		if is_instance_valid(warning_notification):
			warning_notification.add_theme_font_size_override("font_size", 20)
	)


func _on_wave_finished(_wave_number: int) -> void:
	warning_time_remaining = 0.0
	_stop_warning_pulse()
	if is_instance_valid(warning_notification):
		warning_notification.hide()
	if is_instance_valid(gameplay_notifications):
		gameplay_notifications.call("end_wave")


## Displays a short action notification using the overlay's configured duration.
func show_notification(message: String) -> void:
	if is_instance_valid(gameplay_notifications):
		gameplay_notifications.call("show_action", message)


## Forwards malware reward information to the scene-authored notification overlay.
func show_malware_reward(amount: int, malware_type: String) -> void:
	if is_instance_valid(gameplay_notifications):
		gameplay_notifications.call(
			"show_malware_reward",
			amount,
			malware_type
		)

func _start_warning_pulse() -> void:
	if (
		not is_instance_valid(warning_notification)
		or not warning_notification.visible
		or warning_time_remaining <= 0.0
		or get_tree().paused
	):
		return
	if is_instance_valid(warning_pulse_tween) and warning_pulse_tween.is_running():
		return

	warning_notification.pivot_offset = warning_notification.size * 0.5
	warning_notification.scale = Vector2.ONE
	warning_pulse_tween = create_tween()
	warning_pulse_tween.set_loops()
	warning_pulse_tween.tween_property(
		warning_notification,
		"scale",
		Vector2(1.08, 1.08),
		0.45
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	warning_pulse_tween.tween_property(
		warning_notification,
		"scale",
		Vector2.ONE,
		0.45
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _stop_warning_pulse() -> void:
	if is_instance_valid(warning_pulse_tween):
		warning_pulse_tween.kill()
	warning_pulse_tween = null
	if is_instance_valid(warning_notification):
		warning_notification.scale = Vector2.ONE


# ============================================================
# WORLD TOWER SELECTION
# ============================================================

func _unhandled_input(event: InputEvent) -> void:
	# I only use left mouse clicks for tower selection.
	if not event is InputEventMouseButton:
		return

	if event.button_index != MOUSE_BUTTON_LEFT:
		return

	if not event.pressed:
		return
	if not _is_gameplay_active():
		return

	var active_tower_manager := get_tree().current_scene.get_node_or_null(
		"TowerManager"
	)
	if is_instance_valid(active_tower_manager) and active_tower_manager.get(
		"is_dragging_tower"
	) == true:
		return

	var gameplay_view := get_node_or_null("GameplayView")
	if is_instance_valid(gameplay_view) and not gameplay_view.call(
		"contains_screen_point",
		event.position
	):
		return

	# I let normal UI buttons handle their own clicks.
	#
	# _unhandled_input only reaches here when the GUI has
	# not consumed the mouse event.
	var viewport_position: Vector2 = event.position
	if is_instance_valid(gameplay_view):
		viewport_position = gameplay_view.call(
			"screen_to_viewport_position",
			event.position
		)
	var selected := _get_tower_at_position(viewport_position)

	if is_instance_valid(selected):
		selected.select_tower()

		print("===================================")
		print("3D TOWER CLICK DETECTED")
		print("===================================")
		print("Tower: ", selected.name)

		return

	# I hide the tower information when I click an empty
	# part of the 3D game area.
	hide_tower_info()


# ============================================================
# PICK TOWER MODEL
# ============================================================

func _get_tower_at_position(
	mouse_position: Vector2
) -> BaseTower:

	var gameplay_view := get_node_or_null("GameplayView")
	var camera := (
		gameplay_view.call("get_display_camera") as Camera3D
		if is_instance_valid(gameplay_view)
		else get_viewport().get_camera_3d()
	)

	if camera == null:
		print("ERROR: No 3D camera found.")
		return null

	var ray_origin := camera.project_ray_origin(mouse_position)
	var ray_end := ray_origin + camera.project_ray_normal(mouse_position) * 10000.0
	var query := PhysicsRayQueryParameters3D.create(
		ray_origin,
		ray_end,
		BaseTower.TOWER_SELECTION_COLLISION_LAYER
	)
	query.collide_with_areas = true
	query.collide_with_bodies = false
	query.hit_from_inside = true

	var world := camera.get_world_3d()
	if not is_instance_valid(world):
		return null
	var hit := world.direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return null

	var selection_area := hit.get("collider") as Area3D
	if not is_instance_valid(selection_area):
		return null
	if selection_area.name != "TowerSelectionArea":
		return null

	var tower := selection_area.get_parent() as BaseTower
	if not is_instance_valid(tower):
		return null
	if tower.is_destroyed or not tower.visible:
		return null
	if not is_instance_valid(tower.get_tower_slot()):
		return null
	return tower


# ============================================================
# REFERENCE STATUS
# ============================================================

func _print_hud_reference_status() -> void:
	print("-----------------------------------")
	print("TOWER HUD INSPECTOR REFERENCES")
	print("-----------------------------------")

	if is_instance_valid(antivirus_button):
		print("Antivirus Button: ASSIGNED")
	else:
		print("Antivirus Button: NOT ASSIGNED")

	if is_instance_valid(firewall_button):
		print("Firewall Button: ASSIGNED")
	else:
		print("Firewall Button: NOT ASSIGNED")

	if is_instance_valid(ids_button):
		print("IDS Button: ASSIGNED")
	else:
		print("IDS Button: NOT ASSIGNED")

	if is_instance_valid(cpu_health_bar):
		print("CPU Health Bar: ASSIGNED")
	else:
		print("CPU Health Bar: NOT ASSIGNED")

	if is_instance_valid(credits_value):
		print("Credits Value: ASSIGNED")
	else:
		print("Credits Value: NOT ASSIGNED")

	if is_instance_valid(wave_value):
		print("Wave Value: ASSIGNED")
	else:
		print("Wave Value: NOT ASSIGNED")

	if is_instance_valid(timer_value):
		print("Timer Value: ASSIGNED")
	else:
		print("Timer Value: NOT ASSIGNED")

	if is_instance_valid(notification_label):
		print("Notification Label: ASSIGNED")
	else:
		print("Notification Label: NOT ASSIGNED")

	if is_instance_valid(tower_info_container):
		print("Tower Info Container: ASSIGNED")
	else:
		print("Tower Info Container: NOT ASSIGNED")

	if is_instance_valid(tower_info_panel):
		print("Tower Info Panel: ASSIGNED")
	else:
		print("Tower Info Panel: NOT ASSIGNED")

	if is_instance_valid(tower_name):
		print("Tower Name: ASSIGNED")
	else:
		print("Tower Name: NOT ASSIGNED")

	if is_instance_valid(tower_level):
		print("Tower Level: ASSIGNED")
	else:
		print("Tower Level: NOT ASSIGNED")

	if is_instance_valid(damage_label):
		print("Damage Label: ASSIGNED")
	else:
		print("Damage Label: NOT ASSIGNED")

	if is_instance_valid(range_label):
		print("Range Label: ASSIGNED")
	else:
		print("Range Label: NOT ASSIGNED")

	if is_instance_valid(targets_label):
		print("Targets Label: ASSIGNED")
	else:
		print("Targets Label: NOT ASSIGNED")

	if is_instance_valid(tower_health_label):
		print("Tower Health Label: ASSIGNED")
	else:
		print("Tower Health Label: NOT ASSIGNED")

	if is_instance_valid(tower_health_bar):
		print("Tower Health Bar: ASSIGNED")
	else:
		print("Tower Health Bar: NOT ASSIGNED")

	if is_instance_valid(upgrade_button):
		print("Upgrade Button: ASSIGNED")
	else:
		print("Upgrade Button: NOT ASSIGNED")

	if is_instance_valid(remove_button):
		print("Remove Button: ASSIGNED")
	else:
		print("Remove Button: NOT ASSIGNED")

	print("-----------------------------------")


# ============================================================
# GAME INFORMATION
# ============================================================

func _setup_cpu_health_styles() -> void:
	if not is_instance_valid(cpu_health_bar):
		return

	var source_fill: StyleBox = cpu_health_bar.get_theme_stylebox("fill")
	if source_fill is StyleBoxFlat:
		cpu_health_fill_style = (source_fill as StyleBoxFlat).duplicate() as StyleBoxFlat
		cpu_health_fill_style.bg_color = CPU_HEALTH_CYAN
		cpu_health_fill_style.shadow_size = 0
		cpu_health_fill_style.shadow_color = Color.TRANSPARENT
		cpu_health_bar.add_theme_stylebox_override("fill", cpu_health_fill_style)

	var source_background: StyleBox = cpu_health_bar.get_theme_stylebox("background")
	if source_background is StyleBoxFlat:
		cpu_health_background_style = (source_background as StyleBoxFlat).duplicate() as StyleBoxFlat
		cpu_health_background_style.border_color = CPU_HEALTH_BORDER_CYAN
		cpu_health_background_style.shadow_size = 0
		cpu_health_background_style.shadow_color = Color.TRANSPARENT
		cpu_health_bar.add_theme_stylebox_override("background", cpu_health_background_style)


func _update_cpu_health_style(integrity_ratio: float) -> void:
	if not is_instance_valid(cpu_health_fill_style):
		return

	var integrity_color := _get_cpu_health_color(integrity_ratio)
	cpu_health_fill_style.bg_color = integrity_color
	var pulse_state := 0
	var pulse_half_period := CPU_ORANGE_PULSE_HALF_PERIOD
	var shadow_size := 0
	var shadow_alpha := 0.0
	if integrity_ratio <= 0.25:
		pulse_state = 2
		pulse_half_period = CPU_RED_PULSE_HALF_PERIOD
		shadow_size = 16
		shadow_alpha = 0.95
	elif integrity_ratio <= 0.5:
		pulse_state = 1
		shadow_size = 10
		shadow_alpha = 0.8
	cpu_health_fill_style.shadow_size = shadow_size
	cpu_health_fill_style.shadow_color = Color(
		integrity_color.r,
		integrity_color.g,
		integrity_color.b,
		shadow_alpha
	)

	if not is_instance_valid(cpu_health_background_style):
		return

	cpu_health_background_style.shadow_size = shadow_size
	cpu_health_background_style.shadow_color = Color(
		integrity_color.r,
		integrity_color.g,
		integrity_color.b,
		shadow_alpha
	)
	if pulse_state != cpu_pulse_state:
		cpu_pulse_state = pulse_state
		if pulse_state == 0:
			_stop_cpu_critical_pulse()
		else:
			_start_cpu_integrity_pulse(integrity_color, pulse_half_period)
	if pulse_state == 0:
		cpu_health_background_style.border_color = integrity_color


func _get_cpu_health_color(integrity_ratio: float) -> Color:
	if integrity_ratio <= 0.25:
		return CPU_HEALTH_RED
	if integrity_ratio <= 0.5:
		return CPU_HEALTH_ORANGE
	return CPU_HEALTH_CYAN


func _start_cpu_integrity_pulse(
	pulse_color: Color,
	half_period: float
) -> void:
	if not is_instance_valid(cpu_health_background_style):
		return
	if is_instance_valid(cpu_critical_pulse_tween):
		cpu_critical_pulse_tween.kill()

	cpu_health_background_style.border_color = pulse_color
	cpu_critical_pulse_tween = create_tween()
	cpu_critical_pulse_tween.set_loops()
	cpu_critical_pulse_tween.tween_property(
		cpu_health_background_style,
		"border_color",
		pulse_color.lightened(0.35),
		half_period
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	cpu_critical_pulse_tween.tween_property(
		cpu_health_background_style,
		"border_color",
		pulse_color,
		half_period
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _stop_cpu_critical_pulse() -> void:
	if is_instance_valid(cpu_critical_pulse_tween):
		cpu_critical_pulse_tween.kill()
	cpu_critical_pulse_tween = null

func _update_game_information() -> void:

	# I update the CPU integrity display.
	if is_instance_valid(cpu):

		if is_instance_valid(cpu_health_bar):

			var current_integrity = cpu.get(
				"current_integrity"
			)

			var maximum_integrity = cpu.get(
				"max_integrity"
			)

			if (
				current_integrity != null
				and maximum_integrity != null
			):
				if float(maximum_integrity) > 0.0:

					cpu_health_bar.max_value = (
						float(maximum_integrity)
					)

					cpu_health_bar.value = (
						float(current_integrity)
					)
					var integrity_ratio := clampf(
						float(current_integrity) / float(maximum_integrity),
						0.0,
						1.0
					)
					_update_cpu_health_style(integrity_ratio)
					var gameplay_view := get_node_or_null("GameplayView")
					if (
						is_instance_valid(gameplay_view)
						and gameplay_view.has_method("update_cpu_integrity_state")
					):
						gameplay_view.call(
							"update_cpu_integrity_state",
			integrity_ratio,
			_get_cpu_health_color(integrity_ratio)
						)


	# I update the Security Credits display.
	if is_instance_valid(tower_manager):

		if is_instance_valid(credits_value):

			var credits = tower_manager.get(
				"security_credits"
			)

			if credits != null:
				credits_value.text = str(
					int(credits)
				)


	# I update the wave display.
	if is_instance_valid(wave_manager):

		if is_instance_valid(wave_value):

			var current_wave = wave_manager.get(
				"current_wave"
			)

			var total_waves = wave_manager.get(
				"total_waves"
			)

			if (
				current_wave != null
				and total_waves != null
			):
				var displayed_wave := int(current_wave)
				wave_value.text = (
					str(displayed_wave)
					+ " / "
					+ str(int(total_waves))
				)


		if is_instance_valid(timer_value):

			var time_remaining = wave_manager.get(
				"wave_time_remaining"
			)

			if time_remaining != null:

				var seconds: int = max(
					int(ceil(float(time_remaining))),
					0
				)

				var minutes: int = int(
					float(seconds) / 60.0
				)

				var remaining_seconds: int = (
					seconds % 60
				)

				timer_value.text = "%02d:%02d" % [
					minutes,
					remaining_seconds
				]


# ============================================================
# TOWER UNLOCKS
# ============================================================

func _update_tower_unlocks() -> void:

	if not is_instance_valid(wave_manager):
		return

	var current_wave = wave_manager.get(
		"current_wave"
	)

	if current_wave == null:
		return

	var wave: int = int(current_wave)

	# I make Antivirus available from Wave 1.
	if is_instance_valid(antivirus_button):
		antivirus_button.disabled = wave < 1

	# I unlock Firewall when Wave 2 begins.
	if is_instance_valid(firewall_button):
		firewall_button.disabled = wave < 2

	# I unlock IDS when Wave 3 begins.
	if is_instance_valid(ids_button):
		ids_button.disabled = wave < 3


# ============================================================
# SHOW TOWER INFORMATION
# ============================================================

## Displays the information card for the selected tower.
func show_tower_info(tower: Node) -> void:

	if not is_instance_valid(tower):
		return

	if not tower is BaseTower:
		return

	selected_tower = tower

	# I make both the container and panel visible when
	# a valid tower is selected.
	if is_instance_valid(tower_info_container):
		tower_info_container.visible = true

	if is_instance_valid(tower_info_panel):
		tower_info_panel.visible = true

	_update_selected_tower_info()

	print("===================================")
	print("TOWER HUD - TOWER SELECTED")
	print("===================================")
	print("Tower: ", tower.name)
	print("Level: ", tower.get("tower_level"))


# ============================================================
# UPDATE SELECTED TOWER
# ============================================================

func _update_selected_tower_info() -> void:

	if not is_instance_valid(selected_tower):
		return

	var tower := selected_tower
	_bind_tower_info_card(tower)
	_update_tower_description(tower)


	# --------------------------------------------------------
	# Tower Name
	# --------------------------------------------------------

	if is_instance_valid(tower_name):

		var display_name: String = (
			_get_tower_display_name(tower)
		)

		tower_name.text = display_name


	# --------------------------------------------------------
	# Tower Level
	# --------------------------------------------------------

	if is_instance_valid(tower_level):

		var level = tower.get(
			"tower_level"
		)

		if level != null:
			if tower is Firewall:
				tower_level.text = "LEVEL: %d" % int(level)
			else:
				tower_level.text = "LEVEL " + str(int(level))
		else:
			tower_level.text = "LEVEL: 1" if tower is Firewall else "LEVEL 1"


	# --------------------------------------------------------
	# Damage
	# --------------------------------------------------------

	if is_instance_valid(damage_label):

		var damage = _get_tower_value(
			tower,
			[
				"get_current_damage",
				"get_damage"
			],
			[
				"damage",
				"current_damage"
			],
			0
		)

		damage_label.text = (
			"DAMAGE: "
			+ _format_number(damage)
		)


	# --------------------------------------------------------
	# Range
	# --------------------------------------------------------

	if is_instance_valid(range_label):
		if tower is Firewall:
			range_label.hide()
		else:
			range_label.show()
			var attack_range = _get_tower_value(
				tower,
				[
					"get_current_range",
					"get_attack_range",
					"get_range"
				],
				[
					"attack_range",
					"range"
				],
				0
			)
			range_label.text = (
				"RANGE: "
				+ _format_number(attack_range)
			)


	# --------------------------------------------------------
	# Targets
	# --------------------------------------------------------

	if is_instance_valid(targets_label):
		if tower is Firewall:
			targets_label.hide()
		else:
			targets_label.show()
			var targets = _get_tower_value(
				tower,
				[
					"get_current_max_targets",
					"get_max_targets",
					"get_target_count"
				],
				[
					"max_targets",
					"target_count"
				],
				1
			)
			if targets >= 999:
				targets_label.text = "TARGETS: UNLIMITED"
			else:
				targets_label.text = "TARGETS: " + str(int(targets))

	_update_firewall_barrier_rows(tower)
	_update_ids_info(tower)


	# --------------------------------------------------------
	# Tower Health
	# --------------------------------------------------------

	_update_tower_health_display(tower)


	# --------------------------------------------------------
	# Tower Status
	# --------------------------------------------------------

	_update_tower_status(tower)


	# --------------------------------------------------------
	# Upgrade Button
	# --------------------------------------------------------

	_update_upgrade_button(tower)


func _update_tower_description(tower: Node) -> void:
	if is_instance_valid(antivirus_description):
		antivirus_description.hide()
	if is_instance_valid(firewall_description):
		firewall_description.hide()
	if is_instance_valid(ids_description):
		ids_description.hide()
	antivirus_card.visible = tower is Antivirus
	firewall_card.visible = tower is Firewall
	ids_card.visible = tower is IDS

	if tower is Antivirus and is_instance_valid(antivirus_description):
		antivirus_description.show()
	elif tower is Firewall and is_instance_valid(firewall_description):
		firewall_description.show()
	elif tower is IDS and is_instance_valid(ids_description):
		ids_description.show()


func _bind_tower_info_card(tower: Node) -> void:
	_set_firewall_info_layout(tower is Firewall)
	var card: Control = antivirus_card
	if tower is Firewall:
		card = firewall_card
	elif tower is IDS:
		card = ids_card
	tower_name = card.find_child("TowerName", true, false) as Label
	tower_level = card.find_child("TowerLevel", true, false) as Label
	tower_health_label = card.find_child("TowerHealthLabel", true, false) as Label
	tower_health_bar = card.find_child("TowerHealthBar", true, false) as ProgressBar
	damage_label = card.find_child("DamageLabel", true, false) as Label
	range_label = card.find_child("RangeLabel", true, false) as Label
	targets_label = card.find_child("TargetsLabel", true, false) as Label
	antivirus_description = antivirus_card.find_child("AntivirusDescription", true, false) as RichTextLabel
	firewall_description = firewall_card.find_child("FirewallDescription", true, false) as RichTextLabel
	ids_description = ids_card.find_child("IDSDescription", true, false) as RichTextLabel
	if tower is IDS:
		range_label = card.find_child("RangeLabel", true, false) as Label
		targets_label = card.find_child("TargetsLabel", true, false) as Label
		var scan_time_label := card.find_child("ScanTimeLabel", true, false) as Label
		if is_instance_valid(scan_time_label):
			scan_time_label.text = "SCAN TIME: %s sec" % _format_number(tower.call("get_current_scan_time"))
	if tower is Firewall:
		damage_label = null
		var firewall_effect_label := card.find_child("SlowEffect", true, false) as Label
		if is_instance_valid(firewall_effect_label):
			var slow_percent := int(round(
				(1.0 - (tower as Firewall).get_current_slow_multiplier()) * 100.0
			))
			firewall_effect_label.text = "SLOW EFFECT: %s%%" % str(
				slow_percent
			)
func _set_firewall_info_layout(expand: bool) -> void:
	if firewall_info_layout_expanded == expand:
		return
	if not is_instance_valid(tower_info_container):
		return
	tower_info_container.custom_minimum_size = (
		tower_info_initial_maximum_size
		if expand
		else tower_info_initial_minimum_size
	)
	firewall_info_layout_expanded = expand


func _update_firewall_barrier_rows(tower: Node) -> void:
	if not is_instance_valid(firewall_category):
		return
	var active_sides: Array[String] = []
	var is_firewall := tower is Firewall
	if is_firewall:
		active_sides = (tower as Firewall).get_active_barrier_sides()
	var active_count := active_sides.size()
	var has_active_barrier := is_firewall and active_count > 0
	firewall_category.visible = is_firewall
	if is_instance_valid(firewall_no_barrier_label):
		firewall_no_barrier_label.visible = is_firewall and not has_active_barrier
	var desired_separation := 5 if active_count == 2 else 20
	if firewall_barrier_separation != desired_separation:
		firewall_barrier_separation = desired_separation
		firewall_category.add_theme_constant_override(
			"separation",
			firewall_barrier_separation
		)
	for index in range(firewall_barrier_rows.size()):
		var panel := firewall_barrier_rows[index]
		if not is_instance_valid(panel):
			continue
		var side := FIREWALL_BARRIER_PANEL_SIDES[index]
		var is_active := is_firewall and active_sides.has(side)
		panel.visible = is_active
		var capacity_icon := panel.find_child("CapacityWarningIcon", true, false) as TextureRect
		if not is_active:
			if is_instance_valid(capacity_icon):
				capacity_icon.hide()
			continue
		var firewall := tower as Firewall
		var blocked_count := firewall.get_barrier_blocked_count(side)
		var capacity := firewall.get_current_capacity()
		var health_label := panel.find_child("BarrierLabel", true, false) as Label
		var health_bar := panel.find_child("BarrierHealthBar", true, false) as ProgressBar
		var capacity_title := panel.find_child("BarrierCapacityLabel", true, false) as Label
		var capacity_bar := panel.find_child("CapicityBarrierHealthBar", true, false) as ProgressBar
		var capacity_value := panel.find_child("CapacityLabel", true, false) as Label
		if is_instance_valid(health_label):
			health_label.text = "HEALTH"
		if is_instance_valid(health_bar):
			health_bar.max_value = 100.0
			var health_ratio := firewall.get_barrier_health_percent(side)
			health_bar.value = health_ratio * 100.0
			_set_health_alert_progress_state(health_bar, health_ratio)
		if is_instance_valid(capacity_title):
			capacity_title.text = "BLOCKED"
		if is_instance_valid(capacity_bar):
			capacity_bar.max_value = maxf(float(capacity), 1.0)
			capacity_bar.value = minf(float(blocked_count), capacity_bar.max_value)
			var capacity_ratio := 0.0
			if capacity > 0:
				capacity_ratio = clampf(float(blocked_count) / float(capacity), 0.0, 1.0)
			_set_capacity_alert_progress_state(capacity_bar, capacity_ratio)
		if is_instance_valid(capacity_icon):
			capacity_icon.visible = capacity > 0 and blocked_count >= capacity
		if is_instance_valid(capacity_value):
			capacity_value.text = "%d / %d" % [blocked_count, capacity]


func _update_ids_info(tower: Node) -> void:
	if not (tower is IDS):
		return
	if is_instance_valid(range_label):
		range_label.text = "RANGE: %s" % _format_number(tower.call("get_current_range"))
	if is_instance_valid(targets_label):
		targets_label.text = "SCAN TARGET: %d" % int(tower.call("get_max_targets"))
	var scan_label := ids_card.find_child("ScanTimeLabel", true, false) as Label
	if is_instance_valid(scan_label):
		scan_label.text = "SCAN TIME: %s sec" % _format_number(tower.call("get_current_scan_time"))


# ============================================================
# TOWER HEALTH DISPLAY
# ============================================================

func _setup_tower_alert_progress_styles() -> void:
	_register_alert_progress_bar(
		antivirus_card.find_child("TowerHealthBar", true, false) as ProgressBar
	)
	_register_alert_progress_bar(
		firewall_card.find_child("TowerHealthBar", true, false) as ProgressBar
	)
	_register_alert_progress_bar(
		ids_card.find_child("TowerHealthBar", true, false) as ProgressBar
	)
	for panel in firewall_barrier_rows:
		_register_alert_progress_bar(
			panel.find_child("BarrierHealthBar", true, false) as ProgressBar
		)
		_register_alert_progress_bar(
			panel.find_child("CapicityBarrierHealthBar", true, false) as ProgressBar
		)


func _register_alert_progress_bar(progress_bar: ProgressBar) -> void:
	if not is_instance_valid(progress_bar) or alert_progress_bars.has(progress_bar):
		return
	var source_fill: StyleBox = progress_bar.get_theme_stylebox("fill")
	if not (source_fill is StyleBoxFlat):
		return
	var fill_style: StyleBoxFlat = (source_fill as StyleBoxFlat).duplicate() as StyleBoxFlat
	fill_style.shadow_size = 0
	fill_style.shadow_color = Color.TRANSPARENT
	progress_bar.add_theme_stylebox_override("fill", fill_style)
	alert_progress_bars.append(progress_bar)
	alert_progress_fill_styles.append(fill_style)
	alert_progress_pulse_states.append(0)
	alert_progress_colors.append(fill_style.bg_color)


func _set_health_alert_progress_state(progress_bar: ProgressBar, health_ratio: float) -> void:
	var ratio := clampf(health_ratio, 0.0, 1.0)
	if ratio <= 0.2:
		_set_alert_progress_state(progress_bar, CPU_HEALTH_RED, 2)
	elif ratio <= 0.5:
		_set_alert_progress_state(progress_bar, CPU_HEALTH_ORANGE, 1)
	else:
		_set_alert_progress_state(progress_bar, ALERT_PROGRESS_CYAN, 0)


func _set_capacity_alert_progress_state(progress_bar: ProgressBar, capacity_ratio: float) -> void:
	var ratio := clampf(capacity_ratio, 0.0, 1.0)
	if ratio >= 1.0:
		_set_alert_progress_state(progress_bar, CPU_HEALTH_RED, 2)
	elif ratio >= 0.3:
		_set_alert_progress_state(progress_bar, CPU_HEALTH_ORANGE, 0)
	else:
		_set_alert_progress_state(progress_bar, ALERT_PROGRESS_CYAN, 0)


func _set_alert_progress_state(progress_bar: ProgressBar, color: Color, pulse_state: int) -> void:
	var index := alert_progress_bars.find(progress_bar)
	if index < 0:
		return
	alert_progress_colors[index] = color
	alert_progress_pulse_states[index] = pulse_state
	alert_progress_fill_styles[index].bg_color = color
	if pulse_state == 0:
		alert_progress_fill_styles[index].shadow_size = 0
		alert_progress_fill_styles[index].shadow_color = Color.TRANSPARENT


func _update_alert_progress_pulses(delta: float) -> void:
	alert_pulse_elapsed = fmod(alert_pulse_elapsed + delta, 60.0)
	for index in range(alert_progress_bars.size()):
		var progress_bar := alert_progress_bars[index]
		if not is_instance_valid(progress_bar) or not progress_bar.is_visible_in_tree():
			continue
		var pulse_state := alert_progress_pulse_states[index]
		var fill_style := alert_progress_fill_styles[index]
		if pulse_state == 0:
			fill_style.shadow_size = 0
			fill_style.shadow_color = Color.TRANSPARENT
			continue
		var period := ALERT_ORANGE_PULSE_PERIOD
		var minimum_shadow_size := 3.0
		var maximum_shadow_size := 8.0
		var minimum_alpha := 0.25
		var maximum_alpha := 0.65
		if pulse_state == 2:
			period = ALERT_RED_PULSE_PERIOD
			minimum_shadow_size = 7.0
			maximum_shadow_size = 15.0
			minimum_alpha = 0.45
			maximum_alpha = 0.95
		var wave := (sin(alert_pulse_elapsed * (2.0 * PI / period)) + 1.0) * 0.5
		fill_style.shadow_size = roundi(lerpf(minimum_shadow_size, maximum_shadow_size, wave))
		var glow_color := alert_progress_colors[index]
		glow_color.a = lerpf(minimum_alpha, maximum_alpha, wave)
		fill_style.shadow_color = glow_color

func _update_tower_health_display(
	tower: Node
) -> void:

	if not is_instance_valid(tower):
		return

	var current_health = tower.get(
		"current_health"
	)

	var maximum_health = tower.get(
		"max_health"
	)

	if current_health == null:
		return

	if maximum_health == null:
		maximum_health = current_health

	var maximum_health_float: float = max(
		float(maximum_health),
		0.0
	)

	var current_health_float: float = clamp(
		float(current_health),
		0.0,
		maximum_health_float
	)

	if is_instance_valid(tower_health_bar):

		if maximum_health_float > 0.0:

			tower_health_bar.max_value = (
				maximum_health_float
			)

			tower_health_bar.value = (
				current_health_float
			)
			_set_health_alert_progress_state(
				tower_health_bar,
				current_health_float / maximum_health_float
			)

# ============================================================
# UPGRADE BUTTON
# ============================================================

func _update_upgrade_button(
	tower: Node
) -> void:

	if not is_instance_valid(upgrade_button):
		return

	var level = tower.get(
		"tower_level"
	)

	if level == null:
		level = 1

	var current_level: int = int(level)

	if current_level >= 3:

		upgrade_button.text = "MAX LEVEL"
		upgrade_button.disabled = true

		return

	upgrade_button.disabled = false

	var upgrade_cost: int = 0

	if tower.has_method("get_upgrade_cost"):

		upgrade_cost = int(
			tower.get_upgrade_cost()
		)

	upgrade_button.text = (
		"UPGRADE ("
		+ str(upgrade_cost)
		+ ")"
	)


# ============================================================
# TOWER STATUS
# ============================================================

func _update_tower_status(
	tower: Node
) -> void:

	var destroyed = tower.get(
		"is_destroyed"
	)

	var infected = tower.get(
		"is_infected"
	)

	var status_text: String = "READY"

	if destroyed == true:
		status_text = "DESTROYED"

	elif infected == true:
		status_text = "INFECTED"

	var status_label: Label = null

	if is_instance_valid(tower_info_container):

		status_label = tower_info_container.find_child(
			"TowerStatusLabel",
			true,
			false
		) as Label

	if is_instance_valid(status_label):

		status_label.text = (
			"STATUS: "
			+ status_text
		)


# ============================================================
# HIDE TOWER INFORMATION
# ============================================================

## Hides the selected-tower information card and clears its selection reference.
func hide_tower_info() -> void:
	_set_firewall_info_layout(false)
	if is_instance_valid(selected_tower) and selected_tower.has_method(
		"deselect_tower"
	):
		selected_tower.deselect_tower()

	selected_tower = null
	if is_instance_valid(antivirus_description):
		antivirus_description.hide()
	if is_instance_valid(firewall_description):
		firewall_description.hide()
	if is_instance_valid(ids_description):
		ids_description.hide()

	if is_instance_valid(tower_info_container):
		tower_info_container.visible = false

	if is_instance_valid(tower_info_panel):
		tower_info_panel.visible = false

# ============================================================
# TOWER DISPLAY NAME
# ============================================================

func _get_tower_display_name(
	tower: Node
) -> String:

	var tower_name_text: String = tower.name

	tower_name_text = tower_name_text.replace(
		"_",
		" "
	)

	if tower_name_text.to_lower() == "antivirus":
		return "ANTIVIRUS"

	if tower_name_text.to_lower() == "firewall":
		return "FIREWALL"

	if tower_name_text.to_lower() == "intrusion detection system":
		return "INTRUSION DETECTION SYSTEM"

	return tower_name_text.to_upper()


# ============================================================
# GENERIC TOWER VALUE
# ============================================================

func _get_tower_value(
	tower: Node,
	method_names: Array[String],
	property_names: Array[String],
	default_value
):
	for method_name in method_names:

		if tower.has_method(method_name):
			return tower.call(
				method_name
			)

	for property_name in property_names:

		var value = tower.get(
			property_name
		)

		if value != null:
			return value

	return default_value


# ============================================================
# NUMBER FORMAT
# ============================================================

func _format_number(value) -> String:

	if value is float:

		if is_equal_approx(
			value,
			round(value)
		):
			return str(int(value))

	return str(value)


# ============================================================
# ANTIVIRUS BUTTON
# ============================================================

func _on_antivirus_button_button_down() -> void:

	if is_instance_valid(tower_manager):

		if tower_manager.has_method(
			"begin_tower_drag"
		):

			tower_manager.begin_tower_drag(
				"Antivirus"
			)


# ============================================================
# FIREWALL BUTTON
# ============================================================

func _on_firewall_button_button_down() -> void:

	if is_instance_valid(tower_manager):

		if tower_manager.has_method(
			"begin_tower_drag"
		):

			tower_manager.begin_tower_drag(
				"Firewall"
			)


# ============================================================
# IDS BUTTON
# ============================================================

func _on_ids_button_button_down() -> void:

	if is_instance_valid(tower_manager):

		if tower_manager.has_method(
			"begin_tower_drag"
		):

			tower_manager.begin_tower_drag(
				"IDS"
			)


# ============================================================
# UPGRADE BUTTON
# ============================================================

func _on_upgrade_button_pressed() -> void:

	if not is_instance_valid(selected_tower):
		return

	if selected_tower.has_method("upgrade"):

		var upgrade_successful: bool = (
			selected_tower.upgrade()
		)

		if upgrade_successful:
			print("===================================")
			print("HUD UPGRADE SUCCESS")
			print("===================================")
			print(
				"Tower: ",
				selected_tower.name
			)

		else:
			print("===================================")
			print("HUD UPGRADE FAILED")
			print("===================================")

	_update_selected_tower_info()


# ============================================================
# REMOVE BUTTON
# ============================================================

func _on_remove_button_pressed() -> void:

	if not is_instance_valid(selected_tower):
		return

	if is_instance_valid(tower_manager):

		if tower_manager.has_method(
			"remove_tower"
		):

			tower_manager.remove_tower(
				selected_tower
			)

	hide_tower_info()
