extends Node3D

# ============================================================
# CYBERSHIELD - TOWER MANAGER
# ============================================================
#
# I use this manager to handle:
#   - Tower placement
#   - Tower removal
#   - Tower destruction cleanup
#   - Tower upgrades
#   - Security Credits
#   - Drag placement
#
# I only allow towers to be placed on available tower slots.
# ============================================================


# ============================================================
# TOWER SCENES
# ============================================================

@export_category("Tower Scenes")

@export var antivirus_scene: PackedScene
@export var firewall_scene: PackedScene
@export var ids_scene: PackedScene


# ============================================================
# TOWER SLOTS
# ============================================================

@export_category("Tower Slots")

@export var tower_slots: Array[Node3D] = []


# ============================================================
# SECURITY CREDITS
# ============================================================

@export_category("Security Credits")

@export var security_credits: int = 3000


# ============================================================
# TOWER COSTS
# ============================================================

@export_category("Tower Costs")

@export var antivirus_cost: int = 500
@export var firewall_cost: int = 500
@export var ids_cost: int = 750


# ============================================================
# DRAG PLACEMENT
# ============================================================

@export_category("Drag Placement")

@export var placement_snap_distance: float = 3.0


# ============================================================
# RUNTIME
# ============================================================

var placed_towers: Array[Node3D] = []
var tower_purchase_costs: Dictionary = {}

var is_dragging_tower: bool = false
var selected_tower_type: String = ""

var drag_preview: Node3D = null
var highlighted_slot: Node3D = null

var previous_mouse_pressed: bool = false


# ============================================================
# READY
# ============================================================

func _ready() -> void:
	print("===================================")
	print("CYBERSHIELD TOWER MANAGER STARTED")
	print("===================================")

	print("Starting Security Credits: ", security_credits)
	print("Tower Slots: ", tower_slots.size())

	# I use the tower slot signals already connected
	# through the Godot editor.
	print("Tower Slot Signals: EDITOR CONNECTED")

	print("===================================")


# ============================================================
# PROCESS
# ============================================================

func _process(_delta: float) -> void:

	# I update the tower preview while I am dragging a tower.
	if is_dragging_tower:
		_update_drag_preview()

	var mouse_pressed := Input.is_mouse_button_pressed(
		MOUSE_BUTTON_LEFT
	)

	# I finish the tower drag when I release
	# the left mouse button.
	if is_dragging_tower:
		if previous_mouse_pressed and not mouse_pressed:
			_finish_tower_drag()

	previous_mouse_pressed = mouse_pressed


# ============================================================
# BEGIN TOWER DRAG
# ============================================================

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

	var available_slot := _find_nearest_available_slot(
		_get_mouse_world_position()
	)

	# I stop the drag when every tower slot is occupied.
	if available_slot == null:
		print("===================================")
		print("NO AVAILABLE TOWER SLOT")
		print("===================================")

		_show_notification(
			"NO AVAILABLE TOWER SLOT"
		)

		return

	is_dragging_tower = true
	selected_tower_type = tower_type

	# I create the actual tower scene that I will
	# use as the drag preview.
	drag_preview = tower_scene.instantiate()

	if drag_preview == null:
		is_dragging_tower = false
		selected_tower_type = ""
		return

	add_child(drag_preview)

	# I disable tower gameplay while I am dragging
	# the tower preview.
	_disable_preview_gameplay(
		drag_preview
	)

	print("===================================")
	print("TOWER DRAG STARTED")
	print("===================================")
	print("Tower: ", tower_type)
	print("Cost: ", cost)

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

	print("===================================")
	print("TOWER DRAG RELEASED")
	print("===================================")

	var released_position := _get_mouse_world_position()

	var nearest_slot := _find_nearest_available_slot(
		released_position
	)

	if nearest_slot == null:
		print("NO AVAILABLE SLOT")
		_cancel_tower_drag()
		return

	var distance_to_slot: float = (
		released_position.distance_to(
			nearest_slot.global_position
		)
	)

	print("Tower: ", selected_tower_type)
	print("Nearest Slot: ", nearest_slot.name)
	print("Distance To Slot: ", distance_to_slot)
	print("Allowed Distance: ", placement_snap_distance)

	if distance_to_slot > placement_snap_distance:
		print("TOWER PLACEMENT CANCELLED")
		_cancel_tower_drag()
		return

	if not nearest_slot.has_method(
		"can_place_tower"
	):
		print("ERROR: Invalid tower slot.")
		_cancel_tower_drag()
		return

	if not nearest_slot.can_place_tower():
		print("ERROR: Tower slot is occupied.")
		_cancel_tower_drag()
		return

	var cost := get_tower_cost(
		selected_tower_type
	)

	# I turn the drag preview into the actual tower.
	var tower := drag_preview

	drag_preview = null

	tower.visible = true

	_enable_tower_gameplay(tower)

	if tower is BaseTower:
		tower.set_purchase_cost(cost)
		tower.set_tower_slot(nearest_slot)

	if not nearest_slot.place_tower(tower):
		print("ERROR: Tower could not be placed.")
		tower.queue_free()

		is_dragging_tower = false
		selected_tower_type = ""
		highlighted_slot = null

		return

	# I connect the tower destruction signal after the tower
	# has been successfully placed.
	if tower.has_signal("tower_destroyed"):
		if not tower.tower_destroyed.is_connected(
			_on_tower_destroyed
		):
			tower.tower_destroyed.connect(
				_on_tower_destroyed
			)

	# I remove the tower cost from my Security Credits.
	security_credits -= cost

	placed_towers.append(tower)

	tower_purchase_costs[tower] = cost

	is_dragging_tower = false
	selected_tower_type = ""
	highlighted_slot = null

	print("===================================")
	print("TOWER PLACED SUCCESSFULLY")
	print("===================================")
	print(
		"Tower: ",
		_get_tower_display_name(tower)
	)
	print("Slot: ", nearest_slot.name)
	print("Cost: ", cost)
	print(
		"Security Credits Remaining: ",
		security_credits
	)

	_show_notification(
		_get_tower_display_name(tower)
		+ " PLACED"
	)


# ============================================================
# CANCEL DRAG
# ============================================================

func _cancel_tower_drag() -> void:
	if is_instance_valid(drag_preview):
		drag_preview.queue_free()

	drag_preview = null
	is_dragging_tower = false
	selected_tower_type = ""
	highlighted_slot = null

	print("TOWER DRAG CANCELLED")


# ============================================================
# REMOVE TOWER
# ============================================================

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


# ============================================================
# TOWER SLOT CLICK
# ============================================================

func _on_tower_slot_pressed(
	slot: Node3D
) -> void:

	if not is_dragging_tower:
		return

	if not is_instance_valid(slot):
		return

	if not slot.has_method("can_place_tower"):
		return

	if not slot.can_place_tower():
		print("TOWER SLOT OCCUPIED")
		return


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
	var camera := get_viewport().get_camera_3d()

	if camera == null:
		return global_position

	var mouse_position := (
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


# ============================================================
# DISABLE PREVIEW GAMEPLAY
# ============================================================

func _disable_preview_gameplay(
	tower: Node
) -> void:

	if tower is BaseTower:
		tower.set_process(false)
		tower.set_physics_process(false)

	for child in tower.get_children():

		if child is CollisionShape3D:
			child.disabled = true

		if child is Area3D:
			child.monitoring = false
			child.monitorable = false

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
			child.monitorable = true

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

	var notification_label := hud.get_node_or_null(
		"NotificationLabel"
	)

	# I use the NotificationLabel to show feedback
	# when I place, remove, or interact with towers.
	if notification_label != null:
		notification_label.text = message
		notification_label.visible = true
