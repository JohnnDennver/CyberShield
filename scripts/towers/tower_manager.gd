## Handles tower purchases, drag placement, slot assignment, upgrades, and refunds.
extends Node3D


# ============================================================
# TOWER SCENES
# ============================================================

@export_category("Tower Scenes")

## Scene instantiated when the player purchases an Antivirus.
@export var antivirus_scene: PackedScene
## Scene instantiated when the player purchases a Firewall.
@export var firewall_scene: PackedScene
## Scene instantiated when the player purchases an IDS.
@export var ids_scene: PackedScene


# ============================================================
# TOWER SLOTS
# ============================================================

@export_category("Tower Slots")

## Placement slots available to the player on this level.
@export var tower_slots: Array[Node3D] = []


# ============================================================
# SECURITY CREDITS
# ============================================================

var security_credits: int = 1000


# ============================================================
# TOWER COSTS
# ============================================================

var antivirus_cost: int = 100
var firewall_cost: int = 150
var ids_cost: int = 200


# ============================================================
# DRAG PLACEMENT
# ============================================================

@export_category("Drag Placement")

## Maximum world-space distance for snapping a dragged tower to a slot.
@export var placement_snap_distance: float = 3.0
## Minimum cursor movement, in pixels, that turns a tower click into a drag.
@export_range(4.0, 32.0, 1.0) var drag_activation_threshold_pixels: float = 10.0


# ============================================================
# RUNTIME
# ============================================================

var placed_towers: Array[Node3D] = []
var tower_purchase_costs: Dictionary = {}

var is_dragging_tower: bool = false
var selected_tower_type: String = ""
var _drag_start_screen_position: Vector2 = Vector2.ZERO
var _drag_threshold_met: bool = false

var drag_preview: Node3D = null
var highlighted_slot: Node3D = null

# ============================================================
# READY
# ============================================================

func _ready() -> void:
	_apply_gameplay_values()
	print("===================================")
	print("CYBERSHIELD TOWER MANAGER STARTED")
	print("===================================")


func _apply_gameplay_values() -> void:
	var values := GameplayValueProfile.for_node(self)
	if not is_instance_valid(values):
		return
	security_credits = values.starting_credits
	antivirus_cost = values.antivirus_cost
	firewall_cost = values.firewall_cost
	ids_cost = values.ids_cost

	print("Starting Security Credits: ", security_credits)
	print("Tower Slots: ", tower_slots.size())

	print("===================================")


## Adds a malware reward to the player's Security Credits.
func award_malware_credits(amount: int, malware: Node) -> void:
	if amount <= 0:
		return

	security_credits += amount
	print("MALWARE REWARD: +", amount, " SECURITY CREDITS")
	var malware_type := "Malware"
	if is_instance_valid(malware):
		print("Malware: ", malware.name)
		var malware_script := malware.get_script() as Script
		if is_instance_valid(malware_script) and not malware_script.resource_path.is_empty():
			malware_type = malware_script.resource_path.get_file().get_basename().capitalize()
	print("Security Credits: ", security_credits)
	var hud := get_tree().current_scene.find_child("TowerHUD", true, false)
	if is_instance_valid(hud) and hud.has_method("show_malware_reward"):
		hud.call("show_malware_reward", amount, malware_type)


# ============================================================
# PROCESS
# ============================================================

func _process(_delta: float) -> void:
	if not is_dragging_tower:
		return
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_update_drag_activation(get_viewport().get_mouse_position())
		_update_drag_preview()
		return
	if _drag_threshold_met:
		_finish_tower_drag()
	else:
		# A simple click activates the preview but does not purchase a tower.
		_cancel_tower_drag(false)


func _input(event: InputEvent) -> void:
	if not is_dragging_tower:
		return
	if event is InputEventMouseMotion:
		var mouse_motion := event as InputEventMouseMotion
		if (mouse_motion.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			_update_drag_activation(mouse_motion.position)
		return
	if not event is InputEventMouseButton:
		return
	var mouse_button := event as InputEventMouseButton
	if mouse_button.button_index == MOUSE_BUTTON_RIGHT and mouse_button.pressed:
		_cancel_tower_drag()
		get_viewport().set_input_as_handled()


func _update_drag_activation(screen_position: Vector2) -> void:
	if _drag_threshold_met:
		return
	_drag_threshold_met = screen_position.distance_to(
		_drag_start_screen_position
	) >= drag_activation_threshold_pixels


# ============================================================
# BEGIN TOWER DRAG
# ============================================================

## Begins a purchase preview for [param tower_type] if the player can afford it.
func begin_tower_drag(tower_type: String) -> void:
	if is_dragging_tower:
		return

	var tower_scene := get_tower_scene(tower_type)

	if tower_scene == null:
		print("ERROR: Tower scene not assigned.")
		return

	var cost := get_tower_cost(tower_type)

	# I prevent myself from purchasing a tower when
	# I do not have enough Security Credits.
	if security_credits < cost:
		print("===================================")
		print("NOT ENOUGH SECURITY CREDITS")
		print("===================================")
		print("Tower: ", tower_type)
		print("Cost: ", cost)
		print("Current Credits: ", security_credits)

		_show_notification(
			"NOT ENOUGH SECURITY CREDITS"
		)

		return

	if not _has_available_slot():
		print("===================================")
		print("NO AVAILABLE TOWER SLOT")
		print("===================================")

		_show_notification(
			"NO AVAILABLE TOWER SLOT"
		)

		return

	selected_tower_type = tower_type
	_drag_start_screen_position = get_viewport().get_mouse_position()
	_drag_threshold_met = false

	print("===================================")
	print("TOWER DRAG PREPARING")
	print("===================================")
	print("Tower: ", tower_type)
	print("Cost: ", cost)

	_show_notification(
		_get_tower_node_name(tower_type).to_upper()
		+ " DRAG TO A SLOT - RIGHT-CLICK TO CANCEL"
	)
	_start_tower_drag()


func _start_tower_drag() -> void:
	if selected_tower_type.is_empty() or is_dragging_tower:
		return
	var tower_scene := get_tower_scene(selected_tower_type)
	if tower_scene == null or not _has_available_slot():
		_cancel_tower_drag()
		return
	drag_preview = tower_scene.instantiate()
	if not is_instance_valid(drag_preview):
		return
	drag_preview.name = _get_tower_node_name(selected_tower_type)
	add_child(drag_preview)
	_disable_preview_gameplay(drag_preview)
	is_dragging_tower = true
	print("TOWER DRAG STARTED: ", selected_tower_type)
	_update_drag_preview()


# ============================================================
# UPDATE DRAG PREVIEW
# ============================================================

func _update_drag_preview() -> void:
	if not is_instance_valid(drag_preview):
		return

	var mouse_position := _get_mouse_world_position()

	var nearest_slot := _find_nearest_available_slot(
		mouse_position
	)

	highlighted_slot = nearest_slot

	# I snap the preview toward the nearest available
	# tower slot so placement is easier.
	if nearest_slot != null:
		drag_preview.global_position = (
			nearest_slot.global_position
		)
	else:
		drag_preview.global_position = mouse_position


# ============================================================
# FINISH TOWER DRAG
# ============================================================

func _finish_tower_drag() -> void:
	if not is_dragging_tower:
		return
	if not _is_mouse_inside_gameplay_view():
		_cancel_tower_drag()
		return

	print("===================================")
	print("TOWER DRAG RELEASED")
	print("===================================")

	# Place into the slot currently driving the visible snap preview.
	# The cursor does not need to be within a second distance threshold
	# when the player releases the drag.
	var snap_slot := highlighted_slot
	if not is_instance_valid(snap_slot):
		print("NO AVAILABLE SLOT")
		_cancel_tower_drag()
		return

	print("Tower: ", selected_tower_type)
	print("Snapped Slot: ", snap_slot.name)

	if not _place_selected_tower_on_slot(snap_slot, drag_preview):
		_cancel_tower_drag()


func _place_selected_tower_on_slot(
	slot: Node3D,
	preview: Node3D
) -> bool:
	if selected_tower_type.is_empty():
		return false
	if not is_instance_valid(slot) or not slot.has_method("can_place_tower"):
		return false
	if not slot.can_place_tower():
		print("TOWER SLOT OCCUPIED")
		_show_notification("TOWER SLOT OCCUPIED - CHOOSE ANOTHER SLOT")
		return false

	var cost := get_tower_cost(selected_tower_type)
	if security_credits < cost:
		_show_notification("NOT ENOUGH SECURITY CREDITS")
		return false

	var tower := preview
	if not is_instance_valid(tower):
		return false
	drag_preview = null

	tower.visible = true
	_enable_tower_gameplay(tower)
	if tower is BaseTower:
		tower.set_purchase_cost(cost)
		tower.set_tower_slot(slot)

	if not slot.place_tower(tower):
		print("ERROR: Tower could not be placed.")
		tower.queue_free()
		return false
	if tower is BaseTower:
		tower.add_to_group("towers")

	if tower.has_signal("tower_destroyed"):
		var destroyed_callable := Callable(self, "_on_tower_destroyed")
		if not tower.is_connected("tower_destroyed", destroyed_callable):
			tower.connect("tower_destroyed", destroyed_callable)

	security_credits -= cost
	placed_towers.append(tower)
	tower_purchase_costs[tower] = cost
	is_dragging_tower = false
	selected_tower_type = ""
	_drag_threshold_met = false
	drag_preview = null
	highlighted_slot = null

	print("===================================")
	print("TOWER PLACED SUCCESSFULLY")
	print("===================================")
	print("Tower: ", _get_tower_display_name(tower))
	print("Slot: ", slot.name)
	print("Cost: ", cost)
	print("Security Credits Remaining: ", security_credits)
	_show_notification(_get_tower_display_name(tower) + " PLACED")
	return true


# ============================================================
# CANCEL DRAG
# ============================================================

func _cancel_tower_drag(show_notification: bool = true) -> void:
	if is_instance_valid(drag_preview):
		drag_preview.queue_free()

	drag_preview = null
	is_dragging_tower = false
	_drag_threshold_met = false
	highlighted_slot = null
	selected_tower_type = ""

	if show_notification:
		print("TOWER PURCHASE CANCELLED")
		_show_notification("TOWER PURCHASE CANCELLED")


# ============================================================
# REMOVE TOWER
# ============================================================

## Removes a placed tower, frees its slot, and updates the player's refund.
func remove_tower(tower: Node3D) -> bool:
	if not is_instance_valid(tower):
		return false

	if not placed_towers.has(tower):
		print(
			"ERROR: Tower is not managed by TowerManager."
		)

		return false

	var purchase_cost: int = 0

	if tower_purchase_costs.has(tower):
		purchase_cost = int(
			tower_purchase_costs[tower]
		)
	elif tower.has_method("get_purchase_cost"):
		purchase_cost = int(
			tower.get_purchase_cost()
		)

	# I return 50% of the original purchase cost
	# when I manually remove a tower.
	var refund: int = int(
		floor(float(purchase_cost) * 0.5)
	)

	security_credits += refund

	var tower_slot: Node3D = null

	if tower is BaseTower:
		tower_slot = tower.get_tower_slot()

	if is_instance_valid(tower_slot):
		if tower_slot.has_method(
			"remove_tower"
		):
			tower_slot.remove_tower()

	placed_towers.erase(tower)
	tower_purchase_costs.erase(tower)

	print("===================================")
	print("TOWER REMOVED")
	print("===================================")
	print(
		"Tower: ",
		_get_tower_display_name(tower)
	)
	print("Original Cost: ", purchase_cost)
	print("Refund: ", refund)
	print(
		"Security Credits: ",
		security_credits
	)

	_show_notification(
		_get_tower_display_name(tower)
		+ " REMOVED  +"
		+ str(refund)
		+ " CREDITS"
	)

	tower.queue_free()

	return true


# ============================================================
# TOWER DESTROYED
# ============================================================

func _on_tower_destroyed(tower: Node3D) -> void:
	# I clean up the tower immediately after it reaches
	# zero health.
	if not is_instance_valid(tower):
		return

	var tower_slot: Node3D = null

	if tower is BaseTower:
		tower_slot = tower.get_tower_slot()

	# I release the occupied slot immediately.
	if is_instance_valid(tower_slot):
		if tower_slot.has_method(
			"remove_tower"
		):
			tower_slot.remove_tower()

	# I remove the destroyed tower from my active tower list.
	placed_towers.erase(tower)

	# I remove its purchase-cost record because the tower
	# no longer exists.
	tower_purchase_costs.erase(tower)

	print("===================================")
	print("DESTROYED TOWER CLEANUP")
	print("===================================")
	print(
		"Tower: ",
		_get_tower_display_name(tower)
	)
	print("Tower Health: 0")
	print("Tower Removed: YES")

	if is_instance_valid(tower_slot):
		print(
			"Slot Available Again: ",
			tower_slot.name
		)

	_show_notification(
		_get_tower_display_name(tower)
		+ " DESTROYED"
	)


func _has_available_slot() -> bool:
	for slot in tower_slots:
		if is_instance_valid(slot) and slot.has_method("can_place_tower"):
			if slot.can_place_tower():
				return true
	return false


# ============================================================
# FIND AVAILABLE SLOT
# ============================================================

func _find_nearest_available_slot(
	world_position: Vector3
) -> Node3D:

	var nearest_slot: Node3D = null
	var nearest_distance: float = INF

	for slot in tower_slots:

		if not is_instance_valid(slot):
			continue

		if not slot.has_method(
			"can_place_tower"
		):
			continue

		if not slot.can_place_tower():
			continue

		var distance: float = (
			world_position.distance_to(
				slot.global_position
			)
		)

		if distance < nearest_distance:
			nearest_distance = distance
			nearest_slot = slot

	return nearest_slot


# ============================================================
# GET TOWER SCENE
# ============================================================

## Returns the configured scene for a tower type, or null if unsupported.
func get_tower_scene(
	tower_type: String
) -> PackedScene:

	match tower_type.to_lower():

		"antivirus":
			return antivirus_scene

		"firewall":
			return firewall_scene

		"ids":
			return ids_scene

	return null


# ============================================================
# GET TOWER COST
# ============================================================

## Returns the configured purchase cost for a tower type.
func get_tower_cost(
	tower_type: String
) -> int:

	match tower_type.to_lower():

		"antivirus":
			return antivirus_cost

		"firewall":
			return firewall_cost

		"ids":
			return ids_cost

	return 0


# ============================================================
# MOUSE WORLD POSITION
# ============================================================

func _get_mouse_world_position() -> Vector3:
	var camera := _get_gameplay_camera()

	if camera == null:
		return global_position

	var mouse_position := _get_gameplay_mouse_position(
		get_viewport().get_mouse_position()
	)

	var ray_origin := (
		camera.project_ray_origin(
			mouse_position
		)
	)

	var ray_direction := (
		camera.project_ray_normal(
			mouse_position
		)
	)

	if abs(ray_direction.y) < 0.001:
		return ray_origin

	var distance := (
		-ray_origin.y
		/ ray_direction.y
	)

	return (
		ray_origin
		+ ray_direction * distance
	)


func _get_gameplay_view() -> Node:
	var current_scene := get_tree().current_scene
	if not is_instance_valid(current_scene):
		return null
	return current_scene.find_child("GameplayView", true, false)


func _get_gameplay_camera() -> Camera3D:
	var gameplay_view := _get_gameplay_view()
	if is_instance_valid(gameplay_view):
		var display_camera := gameplay_view.call("get_display_camera") as Camera3D
		if is_instance_valid(display_camera):
			return display_camera
	return get_viewport().get_camera_3d()


func _get_gameplay_mouse_position(screen_position: Vector2) -> Vector2:
	var gameplay_view := _get_gameplay_view()
	if is_instance_valid(gameplay_view):
		var viewport_position: Vector2 = gameplay_view.call(
			"screen_to_viewport_position",
			screen_position
		)
		return viewport_position
	return screen_position


func _is_mouse_inside_gameplay_view() -> bool:
	var gameplay_view := _get_gameplay_view()
	if not is_instance_valid(gameplay_view):
		return true
	return bool(gameplay_view.call(
		"contains_screen_point",
		get_viewport().get_mouse_position()
	))


# ============================================================
# DISABLE PREVIEW GAMEPLAY
# ============================================================

func _disable_preview_gameplay(
	tower: Node
) -> void:

	if tower is BaseTower:
		tower.set_process(false)
		tower.set_physics_process(false)
		tower.remove_from_group("towers")

	for child in tower.get_children():

		if child is CollisionShape3D:
			child.disabled = true

		if child is Area3D:
			child.monitoring = false
			child.monitorable = false
			if child.name == "TowerSelectionArea":
				child.collision_layer = 0

		if child is StaticBody3D:
			child.process_mode = (
				Node.PROCESS_MODE_DISABLED
			)


# ============================================================
# ENABLE TOWER GAMEPLAY
# ============================================================

func _enable_tower_gameplay(
	tower: Node
) -> void:

	if tower is BaseTower:
		tower.set_process(true)
		tower.set_physics_process(true)

	for child in tower.get_children():

		if child is CollisionShape3D:
			child.disabled = false

		if child is Area3D:
			child.monitoring = child.name != "TowerSelectionArea"
			child.monitorable = true
			if child.name == "TowerSelectionArea":
				child.collision_layer = BaseTower.TOWER_SELECTION_COLLISION_LAYER

		if child is StaticBody3D:
			child.process_mode = (
				Node.PROCESS_MODE_INHERIT
			)


# ============================================================
# DISPLAY NAME
# ============================================================

func _get_tower_display_name(
	tower: Node
) -> String:

	var tower_name: String = tower.name

	tower_name = tower_name.replace(
		"_",
		" "
	)

	if tower_name.to_lower() == "antivirus":
		return "ANTIVIRUS"

	if tower_name.to_lower() == "firewall":
		return "FIREWALL"

	if tower_name.to_lower() == "ids":
		return "IDS"

	return tower_name.to_upper()


func _get_tower_node_name(tower_type: String) -> String:
	match tower_type.to_lower():
		"antivirus":
			return "Antivirus"
		"firewall":
			return "Firewall"
		"ids":
			return "IDS"
	return tower_type.strip_edges()


# ============================================================
# NOTIFICATION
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

	var notification_label := hud.get_node_or_null(
		"NotificationLabel"
	)

	# I use the NotificationLabel to show feedback
	# when I place, remove, or interact with towers.
	if notification_label != null:
		notification_label.text = message
		notification_label.visible = true
