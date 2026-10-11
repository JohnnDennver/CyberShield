extends Control


# ============================================================
# CYBERSHIELD - TOWER HUD
# ============================================================
#
# I use this HUD to display the current game information
# and the tower information selected by the player.
#
# I assign the HUD references manually through the Inspector
# so I can control exactly which nodes the HUD uses.
#
# I also use a 3D raycast fallback so I can reliably select
# towers even when the HUD overlaps the 3D game viewport.
# ============================================================


# ============================================================
# TOWER SELECTION BUTTONS
# ============================================================

@export_category("Tower Selection Buttons")

@export var antivirus_button: Button
@export var firewall_button: Button
@export var ids_button: Button


# ============================================================
# TOP BAR
# ============================================================

@export_category("Top Bar")

@export var cpu_health_bar: ProgressBar
@export var credits_value: Label
@export var wave_value: Label
@export var timer_value: Label


# ============================================================
# NOTIFICATION
# ============================================================

@export_category("Notification")

@export var notification_label: Label


# ============================================================
# TOWER INFORMATION
# ============================================================

@export_category("Tower Information")

@export var tower_info_container: Control
@export var tower_info_panel: Control

@export var tower_name: Label
@export var tower_level: Label
@export var damage_label: Label
@export var range_label: Label
@export var targets_label: Label

@export var tower_health_label: Label
@export var tower_health_bar: ProgressBar

@export var upgrade_button: Button
@export var remove_button: Button


# ============================================================
# GAME REFERENCES
# ============================================================

@export_category("Game References")

@export var tower_manager: Node
@export var cpu: Node
@export var wave_manager: Node


# ============================================================
# SELECTED TOWER
# ============================================================

@export_category("Selected Tower")

@export var selected_tower: Node = null


# ============================================================
# READY
# ============================================================

func _ready() -> void:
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


# ============================================================
# PROCESS
# ============================================================

func _process(_delta: float) -> void:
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

	# I let normal UI buttons handle their own clicks.
	#
	# _unhandled_input only reaches here when the GUI has
	# not consumed the mouse event.
	var selected := _raycast_for_tower(
		event.position
	)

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
# RAYCAST FOR TOWER
# ============================================================

func _raycast_for_tower(
	mouse_position: Vector2
) -> BaseTower:

	var camera := get_viewport().get_camera_3d()

	if camera == null:
		print("ERROR: No 3D camera found.")
		return null

	var ray_origin := camera.project_ray_origin(
		mouse_position
	)

	var ray_direction := camera.project_ray_normal(
		mouse_position
	)

	var ray_end := (
		ray_origin
		+ ray_direction * 1000.0
	)

	var world_3d := get_viewport().get_world_3d()

	if world_3d == null:
		return null

	var space_state := world_3d.direct_space_state

	if space_state == null:
		return null

	# I check Area3D objects because BaseTower creates
	# a dedicated Area3D for tower selection.
	#
	# I do not check StaticBody3D objects here so the ground
	# does not block my tower selection ray.
	var query := PhysicsRayQueryParameters3D.create(
		ray_origin,
		ray_end
	)

	query.collide_with_areas = true
	query.collide_with_bodies = false
	query.collision_mask = 1

	var result := space_state.intersect_ray(
		query
	)

	if result.is_empty():
		return null

	var collider = result.get("collider")

	if not is_instance_valid(collider):
		return null

	# I move upward through the scene tree until I find
	# the BaseTower that owns the selection area.
	var current_node: Node = collider

	while current_node != null:

		if current_node is BaseTower:
			return current_node as BaseTower

		current_node = current_node.get_parent()

	return null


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
				wave_value.text = (
					str(int(current_wave))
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
			tower_level.text = (
				"LEVEL "
				+ str(int(level))
			)
		else:
			tower_level.text = "LEVEL 1"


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
			targets_label.text = (
				"TARGETS: "
				+ str(int(targets))
			)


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


# ============================================================
# TOWER HEALTH DISPLAY
# ============================================================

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

	if is_instance_valid(tower_health_label):

		tower_health_label.text = (
			"HEALTH: %d / %d"
			% [
				int(current_health_float),
				int(maximum_health_float)
			]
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

func hide_tower_info() -> void:

	selected_tower = null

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

	if tower_name_text.to_lower() == "ids":
		return "IDS"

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
