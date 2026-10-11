class_name BaseTower
extends Node3D


# ============================================================
# CYBERSHIELD - BASE TOWER
# ============================================================
#
# I use this base class for every defensive tower in the game.
#
# It provides:
#   - Tower health
#   - Tower level
#   - Upgrade system
#   - Tower infection
#   - Tower selection
#   - Tower slot tracking
#   - Purchase cost tracking
#   - Selection ring
#   - Clickable tower selection area
#   - Visible tower health information
#   - Visible tower health bar
#   - Tower destruction
#
# Antivirus, Firewall, and IDS inherit these basic mechanics.
# ============================================================


# ============================================================
# TOWER SETTINGS
# ============================================================

@export_category("Tower Settings")

@export var max_health: float = 100.0
@export var purchase_cost: int = 500
@export var tower_level: int = 1


# ============================================================
# UPGRADE SETTINGS
# ============================================================

@export_category("Upgrade Settings")

@export var level_2_upgrade_cost: int = 150
@export var level_3_upgrade_cost: int = 250


# ============================================================
# INFECTION SETTINGS
# ============================================================

@export_category("Virus Infection")

# I keep a default infection damage value for compatibility
# with other systems that may call the infection without
# providing a specific Virus damage value.
@export var infection_damage: float = 15.0


# ============================================================
# HEALTH DISPLAY
# ============================================================

@export_category("Health Display")

@export var show_health_label: bool = true
@export var health_label_height: float = 2.5

# I use this switch to show a health bar only after
# my tower takes damage.
@export var show_health_bar: bool = true

# I use this value to position my health bar above
# my existing health label.
@export var health_bar_height: float = 3.1

# I use this value to control how many segments
# appear in my 3D health bar.
@export var health_bar_segments: int = 10


# ============================================================
# SIGNALS
# ============================================================

# I send the destroyed tower to TowerManager so it can
# release the occupied tower slot.
signal tower_destroyed(tower: Node3D)

signal tower_upgraded
signal tower_infected
signal infection_ended


# ============================================================
# RUNTIME STATE
# ============================================================

var current_health: float = 0.0
var is_destroyed: bool = false

var is_infected: bool = false
var infection_timer: float = 0.0

var tower_slot: Node3D = null
var is_selected: bool = false


# ============================================================
# VISUAL REFERENCES
# ============================================================

@onready var tower_model: Node3D = get_node_or_null(
	"TowerModel"
)

@onready var selection_ring: Node3D = get_node_or_null(
	"SelectionRing"
)


# ============================================================
# SELECTION AREA
# ============================================================

var selection_area: Area3D = null


# ============================================================
# HEALTH LABEL
# ============================================================

var health_label: Label3D = null


# ============================================================
# HEALTH BAR
# ============================================================

var health_bar_background: Label3D = null
var health_bar_fill: Label3D = null


# ============================================================
# READY
# ============================================================

func _ready() -> void:
	current_health = max_health
	is_destroyed = false

	is_infected = false
	infection_timer = 0.0
	is_selected = false

	# I register every defensive tower in the towers group
	# so malware abilities can find nearby towers.
	add_to_group("towers")

	# I keep the selection ring hidden until I select
	# the tower.
	if is_instance_valid(selection_ring):
		selection_ring.visible = false

	_create_selection_area()
	_create_health_label()
	_create_health_bar()

	_update_health_label()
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
# PROCESS
# ============================================================

func _process(delta: float) -> void:
	if is_destroyed:
		return

	_update_infection(delta)


# ============================================================
# CREATE SELECTION AREA
# ============================================================

func _create_selection_area() -> void:
	selection_area = Area3D.new()
	selection_area.name = "TowerSelectionArea"

	# I allow the player to click the tower through
	# the camera's mouse ray.
	selection_area.input_ray_pickable = true
	selection_area.collision_layer = 1
	selection_area.collision_mask = 0

	add_child(selection_area)

	var collision_shape := CollisionShape3D.new()
	collision_shape.name = "CollisionShape3D"

	var sphere_shape := SphereShape3D.new()
	sphere_shape.radius = 2.5

	collision_shape.shape = sphere_shape
	collision_shape.position = Vector3(
		0.0,
		1.0,
		0.0
	)

	selection_area.add_child(collision_shape)

	selection_area.input_event.connect(
		_on_selection_area_input_event
	)


# ============================================================
# SELECTION INPUT
# ============================================================

func _on_selection_area_input_event(
	_camera: Camera3D,
	event: InputEvent,
	_event_position: Vector3,
	_normal: Vector3,
	_shape_idx: int
) -> void:

	if is_destroyed:
		return

	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				select_tower()


# ============================================================
# SELECT TOWER
# ============================================================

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

	if is_instance_valid(selection_ring):
		selection_ring.visible = true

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

func deselect_tower() -> void:
	is_selected = false

	if is_instance_valid(selection_ring):
		selection_ring.visible = false


func is_tower_selected() -> bool:
	return is_selected


# ============================================================
# TOWER HEALTH
# ============================================================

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

	_update_health_label()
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

	_update_health_label()
	_update_health_bar()


func get_health_percent() -> float:
	if max_health <= 0.0:
		return 0.0

	return current_health / max_health


# ============================================================
# HEALTH LABEL
# ============================================================

func _create_health_label() -> void:
	if not show_health_label:
		return

	health_label = Label3D.new()
	health_label.name = "VisibleHealthLabel"

	health_label.position = Vector3(
		0.0,
		health_label_height,
		0.0
	)

	health_label.text = _get_health_text()

	health_label.billboard = (
		BaseMaterial3D.BILLBOARD_ENABLED
	)

	health_label.font_size = 48
	health_label.outline_size = 8
	health_label.modulate = Color.WHITE
	health_label.no_depth_test = true
	health_label.pixel_size = 0.005

	add_child(health_label)


func _update_health_label() -> void:
	if not is_instance_valid(health_label):
		return

	health_label.text = _get_health_text()


func _get_health_text() -> String:
	return "HP: %d / %d" % [
		int(current_health),
		int(max_health)
	]


# ============================================================
# HEALTH BAR CREATION
# ============================================================

func _create_health_bar() -> void:
	if not show_health_bar:
		return

	# I create a background bar that remains behind
	# my changing health bar.
	health_bar_background = Label3D.new()

	health_bar_background.name = "HealthBarBackground"

	health_bar_background.position = Vector3(
		0.0,
		health_bar_height,
		0.0
	)

	health_bar_background.text = _get_full_health_bar_text()

	health_bar_background.billboard = (
		BaseMaterial3D.BILLBOARD_ENABLED
	)

	health_bar_background.font_size = 48
	health_bar_background.outline_size = 8
	health_bar_background.modulate = Color(
		0.08,
		0.08,
		0.10,
		1.0
	)

	health_bar_background.no_depth_test = true
	health_bar_background.pixel_size = 0.006

	add_child(health_bar_background)

	# I create the visible fill portion of the bar.
	health_bar_fill = Label3D.new()

	health_bar_fill.name = "HealthBarFill"

	health_bar_fill.position = Vector3(
		0.0,
		health_bar_height,
		0.0
	)

	health_bar_fill.billboard = (
		BaseMaterial3D.BILLBOARD_ENABLED
	)

	health_bar_fill.font_size = 48
	health_bar_fill.outline_size = 8

	# I use cyan for the normal tower health display.
	health_bar_fill.modulate = Color(
		0.0,
		0.9,
		1.0,
		1.0
	)

	health_bar_fill.no_depth_test = true
	health_bar_fill.pixel_size = 0.006

	add_child(health_bar_fill)

	_update_health_bar()


# ============================================================
# HEALTH BAR UPDATE
# ============================================================

func _update_health_bar() -> void:
	if not show_health_bar:
		return

	if not is_instance_valid(health_bar_fill):
		return

	if not is_instance_valid(health_bar_background):
		return

	# I keep the bar hidden while my tower is at full health.
	if current_health >= max_health:
		health_bar_fill.visible = false
		health_bar_background.visible = false
		return

	health_bar_fill.visible = true
	health_bar_background.visible = true

	var segments: int = max(
		health_bar_segments,
		1
	)

	var health_ratio: float = get_health_percent()

	var filled_segments: int = int(
		ceil(
			health_ratio
			* float(segments)
		)
	)

	filled_segments = clamp(
		filled_segments,
		0,
		segments
	)

	health_bar_fill.text = _get_health_bar_text(
		filled_segments,
		segments
	)


func _get_full_health_bar_text() -> String:
	var segments: int = max(
		health_bar_segments,
		1
	)

	return _get_health_bar_text(
		segments,
		segments
	)


func _get_health_bar_text(
	filled_segments: int,
	total_segments: int
) -> String:

	var result: String = ""

	for i in range(total_segments):

		if i < filled_segments:
			result += "█"
		else:
			result += " "

	return result


# ============================================================
# VIRUS INFECTION
# ============================================================

func apply_virus_infection(
	duration: float,
	damage: float = -1.0
) -> void:

	if is_destroyed:
		return

	# I use the damage supplied by the Virus when it is provided.
	# This prevents the Virus damage from being replaced by
	# the BaseTower default infection damage.
	var actual_damage: float = damage

	# I only use my default infection damage when no specific
	# damage value was provided.
	if actual_damage < 0.0:
		actual_damage = infection_damage

	is_infected = true

	infection_timer = max(
		duration,
		0.0
	)

	# I apply the Virus damage when my tower becomes infected.
	if actual_damage > 0.0:
		take_damage(actual_damage)

	# I stop processing the infection if the tower
	# was destroyed by the infection damage.
	if is_destroyed:
		return

	# I restore the infection timer after damage so the
	# infection remains active for its intended duration.
	infection_timer = max(
		duration,
		0.0
	)

	tower_infected.emit()

	print(
		"TOWER INFECTED: ",
		name,
		" | DAMAGE ",
		actual_damage,
		" | ",
		infection_timer,
		" sec"
	)


func _update_infection(delta: float) -> void:
	if not is_infected:
		return

	infection_timer -= delta

	if infection_timer <= 0.0:
		infection_timer = 0.0
		is_infected = false

		infection_ended.emit()

		print(
			"TOWER INFECTION ENDED: ",
			name
		)


# ============================================================
# UPGRADE
# ============================================================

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

	_update_health_label()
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

func set_tower_slot(slot: Node3D) -> void:
	tower_slot = slot

	if is_instance_valid(slot):
		print(
			"TOWER SLOT ASSIGNED: ",
			name,
			" -> ",
			slot.name
		)


func get_tower_slot() -> Node3D:
	return tower_slot


# ============================================================
# PURCHASE COST
# ============================================================

func set_purchase_cost(cost: int) -> void:
	purchase_cost = max(
		cost,
		0
	)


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

	_update_health_label()
	_update_health_bar()

	# I remove my selection state when I am destroyed.
	deselect_tower()

	# I disable my clickable area immediately so I cannot
	# be selected after reaching zero health.
	if is_instance_valid(selection_area):

		selection_area.monitoring = false
		selection_area.input_ray_pickable = false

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

	var notification_label = hud.get(
		"notification_label"
	)

	if notification_label != null:

		notification_label.text = message
		notification_label.visible = true
