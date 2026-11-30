## Shared tower health, selection, upgrade, purchase, and destruction behavior.
class_name BaseTower
extends Node3D

const TOWER_SELECTION_COLLISION_LAYER: int = 1 << 1

# ============================================================
# TOWER SETTINGS
# ============================================================

var max_health: float = 100.0
var purchase_cost: int = 500
## Current tower upgrade level.
@export var tower_level: int = 1


# ============================================================
# UPGRADE SETTINGS
# ============================================================

var level_2_upgrade_cost: int = 150
var level_3_upgrade_cost: int = 250


# ============================================================
# INFECTION SETTINGS
# ============================================================

# ============================================================
# HEALTH DISPLAY
# ============================================================

@export_category("Health Display")
## Shows the tower's in-world health bar when enabled.
@export var show_health_bar: bool = true


# ============================================================
# SELECTION MARKER
# ============================================================

@export_category("Selection Marker")
## Duration in seconds of one complete selection-marker pulse cycle.
@export_range(0.1, 4.0, 0.1) var selection_marker_pulse_period: float = 0.9
## Minimum scale of the marker during its pulse.
@export_range(0.5, 2.0, 0.05) var selection_marker_pulse_min_scale: float = 1.0
## Maximum scale of the marker during its pulse.
@export_range(0.5, 3.0, 0.05) var selection_marker_pulse_max_scale: float = 1.3


# ============================================================
# SIGNALS
# ============================================================

## Emitted when destroyed so TowerManager can clear slot and tower references.
signal tower_destroyed(tower: Node3D)

## Emitted after an upgrade changes the tower level.
signal tower_upgraded
## Emitted when Virus infection damage is applied.
signal tower_infected


# ============================================================
# RUNTIME STATE
# ============================================================

var current_health: float = 0.0
var is_destroyed: bool = false

var is_infected: bool = false

var tower_slot: Node3D = null
var is_selected: bool = false


# ============================================================
# VISUAL REFERENCES
# ============================================================

@onready var tower_model: Node3D = get_node_or_null(
	"TowerModel"
)
@onready var selection_marker: Sprite3D = get_node_or_null(
	"SelectionMarker"
) as Sprite3D

var selection_marker_base_scale: Vector3 = Vector3.ONE
var selection_marker_tween: Tween

# ============================================================
# HEALTH BAR
# ============================================================

@onready var health_bar_viewport: SubViewport = get_node_or_null(
	"HealthBarAnchor/HealthBarViewport"
) as SubViewport
@onready var health_bar: ProgressBar = get_node_or_null(
	"HealthBarAnchor/HealthBarViewport/HealthBarProgress"
) as ProgressBar
@onready var health_bar_display: Sprite3D = get_node_or_null(
	"HealthBarAnchor/HealthBarDisplay"
) as Sprite3D


# ============================================================
# READY
# ============================================================

func _ready() -> void:
	var gameplay_values := GameplayValueProfile.for_node(self)
	if is_instance_valid(gameplay_values):
		max_health = gameplay_values.tower_max_health
	current_health = max_health
	is_destroyed = false

	is_infected = false
	is_selected = false

	# I register every defensive tower in the towers group
	# so malware abilities can find nearby towers.
	add_to_group("towers")
	_setup_selection_marker()

	_create_health_bar()

	_update_health_bar()

	print("BASE TOWER INITIALIZED")
	print(
		"Tower: ",
		name,
		" | HP: ",
		current_health,
		"/",
		max_health,
		" | Level: ",
		tower_level
	)


# ============================================================
# SELECT TOWER
# ============================================================

## Marks this tower selected and updates its selection visuals.
func select_tower() -> void:
	if is_destroyed:
		return

	var hud := get_tree().current_scene.get_node_or_null(
		"TowerHUD"
	)

	# I deselect another tower before selecting this one.
	if is_instance_valid(hud):
		var previous_tower = hud.get(
			"selected_tower"
		)

		if is_instance_valid(previous_tower):
			if previous_tower != self:
				if previous_tower.has_method(
					"deselect_tower"
				):
					previous_tower.deselect_tower()

	is_selected = true
	_show_selection_marker()

	# I send this tower to TowerHUD so I can see its
	# level, statistics, health, upgrade and remove controls.
	if is_instance_valid(hud):
		if hud.has_method("show_tower_info"):
			hud.show_tower_info(self)

			print(
				"TOWER SELECTED: ",
				name,
				" | LEVEL ",
				tower_level
			)
		else:
			print(
				"ERROR: TowerHUD does not have "
				+ "show_tower_info()."
			)
	else:
		print("ERROR: TowerHUD could not be found.")


# ============================================================
# DESELECT TOWER
# ============================================================

## Clears this tower's selection state and visuals.
func deselect_tower() -> void:
	is_selected = false
	_hide_selection_marker()


func _setup_selection_marker() -> void:
	if not is_instance_valid(selection_marker):
		return
	selection_marker_base_scale = selection_marker.scale
	selection_marker.hide()


func _show_selection_marker() -> void:
	if not is_instance_valid(selection_marker):
		return
	selection_marker.show()
	if is_instance_valid(selection_marker_tween) and selection_marker_tween.is_running():
		return
	var pulse_min := maxf(selection_marker_pulse_min_scale, 0.1)
	var pulse_max := maxf(selection_marker_pulse_max_scale, pulse_min)
	var half_period := maxf(selection_marker_pulse_period * 0.5, 0.05)
	selection_marker.scale = selection_marker_base_scale * pulse_min
	selection_marker_tween = create_tween().set_loops()
	selection_marker_tween.tween_property(
		selection_marker,
		"scale",
		selection_marker_base_scale * pulse_max,
		half_period
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	selection_marker_tween.tween_property(
		selection_marker,
		"scale",
		selection_marker_base_scale * pulse_min,
		half_period
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _hide_selection_marker() -> void:
	if is_instance_valid(selection_marker_tween):
		selection_marker_tween.kill()
	selection_marker_tween = null
	if is_instance_valid(selection_marker):
		selection_marker.scale = selection_marker_base_scale
		selection_marker.hide()

## Returns whether this tower is currently selected.
func is_tower_selected() -> bool:
	return is_selected


# ============================================================
# TOWER HEALTH
# ============================================================

## Reduces tower health and destroys the tower if its health reaches zero.
func take_damage(amount: float) -> void:
	if is_destroyed:
		return

	if amount <= 0.0:
		return

	current_health -= amount

	current_health = max(
		current_health,
		0.0
	)

	_update_health_bar()

	print(
		"TOWER DAMAGED: ",
		name,
		" | -",
		amount,
		" HP | ",
		current_health,
		"/",
		max_health
	)

	if current_health <= 0.0:
		_destroy_tower()


## Restores tower health without exceeding its maximum.
func heal(amount: float) -> void:
	if is_destroyed:
		return

	if amount <= 0.0:
		return

	current_health += amount

	current_health = min(
		current_health,
		max_health
	)

	_update_health_bar()


## Returns tower health as a normalized value between 0 and 1.
func get_health_percent() -> float:
	if max_health <= 0.0:
		return 0.0

	return current_health / max_health


# ============================================================
# HEALTH BAR CREATION
# ============================================================

func _create_health_bar() -> void:
	if not show_health_bar:
		var hidden_anchor := get_node_or_null("HealthBarAnchor")
		if is_instance_valid(hidden_anchor):
			hidden_anchor.visible = false
		return

	var health_bar_anchor := get_node_or_null("HealthBarAnchor")
	if not is_instance_valid(health_bar_anchor):
		push_warning("Tower scene is missing HealthBarAnchor: %s" % name)
		return

	if not is_instance_valid(health_bar_viewport):
		push_warning("HealthBarViewport is missing under HealthBarAnchor: %s" % name)
		return
	if not is_instance_valid(health_bar):
		push_warning("HealthBarProgress is missing in HealthBarViewport: %s" % name)
		return
	if not is_instance_valid(health_bar_display):
		push_warning("HealthBarDisplay is missing under HealthBarAnchor: %s" % name)
		return

	health_bar_anchor.visible = true
	health_bar.show_percentage = false
	health_bar_display.texture = health_bar_viewport.get_texture()
	health_bar_display.visible = false
	_update_health_bar()


# ============================================================
# HEALTH BAR UPDATE
# ============================================================

func _update_health_bar() -> void:
	if not show_health_bar:
		return

	if not is_instance_valid(health_bar) or not is_instance_valid(health_bar_display):
		return

	health_bar.min_value = 0.0
	health_bar.max_value = maxf(max_health, 1.0)
	health_bar.value = clampf(current_health, 0.0, max_health)
	health_bar_display.visible = current_health < max_health


# ============================================================
# VIRUS INFECTION
# ============================================================

## Applies Virus infection damage to this tower.
func apply_virus_infection(damage: float) -> void:

	if is_destroyed:
		return
	is_infected = true
	if damage > 0.0:
		take_damage(damage)
	if is_destroyed:
		return
	tower_infected.emit()
	print("TOWER INFECTED: ", name, " | DAMAGE ", damage)


# ============================================================
# UPGRADE
# ============================================================

## Purchases the next tower level through TowerManager when affordable.
func upgrade() -> bool:
	if is_destroyed:
		return false

	if tower_level >= 3:
		_show_notification(
			"TOWER IS MAX LEVEL"
		)

		return false

	var upgrade_cost: int = get_upgrade_cost()

	var manager := get_tree().current_scene.get_node_or_null(
		"TowerManager"
	)

	if not is_instance_valid(manager):
		_show_notification(
			"TOWER MANAGER NOT FOUND"
		)

		return false

	var credits = manager.get(
		"security_credits"
	)

	if credits == null:
		_show_notification(
			"SECURITY CREDITS NOT FOUND"
		)

		return false

	if int(credits) < upgrade_cost:
		_show_notification(
			"NOT ENOUGH SECURITY CREDITS"
		)

		return false

	manager.set(
		"security_credits",
		int(credits) - upgrade_cost
	)

	var previous_level: int = tower_level

	tower_level += 1

	# I restore my health after a successful upgrade.
	current_health = max_health

	_update_health_bar()

	tower_upgraded.emit()

	if tower_level >= 3:
		_show_notification(
			_get_display_name()
			+ " MAX LEVEL"
		)
	else:
		_show_notification(
			_get_display_name()
			+ " UPGRADED TO LEVEL "
			+ str(tower_level)
		)

	print(
		"TOWER UPGRADED: ",
		name,
		" | ",
		previous_level,
		" -> ",
		tower_level,
		" | Cost: ",
		upgrade_cost,
		" | Credits: ",
		manager.get("security_credits")
	)

	return true


## Returns the cost of the next upgrade, or zero at maximum level.
func get_upgrade_cost() -> int:
	match tower_level:

		1:
			return level_2_upgrade_cost

		2:
			return level_3_upgrade_cost

		3:
			return 0

	return 0


# ============================================================
# TOWER SLOT
# ============================================================

## Stores the placement slot that currently owns this tower.
func set_tower_slot(slot: Node3D) -> void:
	tower_slot = slot

	if is_instance_valid(slot):
		print(
			"TOWER SLOT ASSIGNED: ",
			name,
			" -> ",
			slot.name
		)


## Returns the slot currently assigned to this tower, if it is still valid.
func get_tower_slot() -> Node3D:
	return tower_slot


# ============================================================
# PURCHASE COST
# ============================================================

## Stores the original purchase price used when calculating a removal refund.
func set_purchase_cost(cost: int) -> void:
	purchase_cost = max(
		cost,
		0
	)


## Returns the original purchase price stored for this tower.
func get_purchase_cost() -> int:
	return purchase_cost


# ============================================================
# DESTROY TOWER
# ============================================================

func _destroy_tower() -> void:
	if is_destroyed:
		return

	is_destroyed = true
	current_health = 0.0

	_update_health_bar()

	# I remove my selection state when I am destroyed.
	deselect_tower()

	print(
		"TOWER DESTROYED: ",
		name
	)

	# I notify TowerManager before I remove myself so the
	# occupied slot can immediately become available again.
	tower_destroyed.emit(self)

	# I remove the entire tower from the level after
	# TowerManager releases my slot.
	queue_free()


# ============================================================
# DISPLAY NAME
# ============================================================

func _get_display_name() -> String:

	var tower_name_text: String = name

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
# HUD NOTIFICATION
# ============================================================

func _show_notification(
	message: String
) -> void:

	var hud := get_tree().current_scene.find_child(
		"TowerHUD",
		true,
		false
	)

	if hud == null:
		return
	if hud.has_method("show_notification"):
		hud.call("show_notification", message)
		return

	var notification_label = hud.get(
		"notification_label"
	)

	if notification_label != null:

		notification_label.text = message
		notification_label.visible = true
