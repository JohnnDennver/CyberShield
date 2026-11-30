## Tracks one tower placement point and the tower currently occupying it.
extends Node3D


## Emitted when the player selects this slot.
signal slot_pressed(slot: Node3D)


@export_category("Placement")

## Marker defining the world position where a placed tower is snapped.
@export var placement_point: Marker3D


@export_category("Slot State")

# I use this variable to determine whether the slot
# already contains a tower.
var is_occupied: bool = false

# I use this reference to remember which tower
# is currently occupying the slot.
var placed_tower: Node3D = null


func _ready() -> void:
	# I start every tower slot as available.
	is_occupied = false
	placed_tower = null

	print("===================================")
	print("TOWER SLOT INITIALIZED")
	print("===================================")
	print("Slot: ", name)

	if is_instance_valid(placement_point):
		print("Placement Point: ASSIGNED")
	else:
		print("Placement Point: NOT ASSIGNED")

	print("Status: AVAILABLE")


# ============================================================
# SLOT INTERACTION
# ============================================================

func _input_event(
	_camera: Camera3D,
	event: InputEvent,
	_event_position: Vector3,
	_normal: Vector3,
	_shape_idx: int
) -> void:

	# I detect when the player clicks the tower slot.
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:

				print("===================================")
				print("TOWER SLOT CLICKED")
				print("===================================")
				print("Slot: ", name)

				# I notify the Tower Manager or other systems
				# that this slot was clicked.
				slot_pressed.emit(self)


# ============================================================
# CHECK SLOT
# ============================================================

## Returns whether this slot has no placed tower.
func can_place_tower() -> bool:
	# I allow a tower to be placed only when
	# the slot is currently empty.
	return not is_occupied


## Returns the current occupied state of this slot.
func is_slot_occupied() -> bool:
	# I return whether this slot currently contains
	# a defensive tower.
	return is_occupied


# ============================================================
# GET PLACEMENT POSITION
# ============================================================

## Returns the optional marker used as the exact tower placement point.
func get_placement_point() -> Marker3D:
	# I return the Marker3D that defines the exact
	# position where the tower should be placed.
	return placement_point


## Returns the world position at which a tower should be placed.
func get_tower_placement_position() -> Vector3:
	# I use the Marker3D position when it exists.
	if is_instance_valid(placement_point):
		return placement_point.global_position

	# I use the slot itself as a fallback.
	return global_position


## Returns the rotation a placed tower should use at this slot.
func get_tower_placement_rotation() -> Vector3:
	# I use the Marker3D rotation when it exists.
	if is_instance_valid(placement_point):
		return placement_point.global_rotation

	# I use the slot rotation as a fallback.
	return global_rotation


# ============================================================
# PLACE TOWER
# ============================================================

## Assigns [param tower] to this available slot and aligns it to the placement point.
func place_tower(tower: Node3D) -> bool:
	# I prevent another tower from being placed
	# in an occupied slot.
	if is_occupied:
		print("===================================")
		print("TOWER SLOT OCCUPIED")
		print("===================================")
		print("Slot: ", name)

		return false

	# I prevent invalid tower references.
	if not is_instance_valid(tower):
		print("ERROR: Invalid tower.")

		return false

	# I parent each placed tower to its own slot so towers
	# of the same type can keep the same readable node name.
	if tower.get_parent() != self:
		tower.reparent(self, true)

	# I remember the tower occupying this slot.
	placed_tower = tower

	# I mark the slot as occupied.
	is_occupied = true

	# I move the tower to the exact Marker3D position.
	tower.global_position = get_tower_placement_position()

	# I use the Marker3D rotation so the tower
	# follows the intended orientation.
	tower.global_rotation = get_tower_placement_rotation()

	print("===================================")
	print("TOWER PLACED")
	print("===================================")
	print("Slot: ", name)
	print("Tower: ", tower.name)
	print("Placement Position: ", get_tower_placement_position())
	print("===================================")

	return true


# ============================================================
# REMOVE TOWER
# ============================================================

## Clears the slot and returns the tower that was placed there.
func remove_tower() -> Node3D:
	# I prevent removal when the slot is already empty.
	if not is_occupied:
		print("===================================")
		print("TOWER SLOT IS EMPTY")
		print("===================================")
		print("Slot: ", name)

		return null

	# I remember the tower being removed.
	var removed_tower: Node3D = placed_tower

	# I clear the slot.
	placed_tower = null
	is_occupied = false

	print("===================================")
	print("TOWER REMOVED FROM SLOT")
	print("===================================")
	print("Slot: ", name)

	return removed_tower


# ============================================================
# GET PLACED TOWER
# ============================================================

## Returns the tower currently assigned to this slot, if valid.
func get_placed_tower() -> Node3D:
	# I return the tower currently occupying this slot.
	return placed_tower
