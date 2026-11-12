extends Node3D


# ============================================================
# CYBERSHIELD - CPU
# ============================================================
#
# I use the CPU as the system that I must protect.
#
# I use the CPU's integrity to determine how much damage
# the system can withstand before I lose the level.
#
# The CPU visual remains visible even when its integrity
# reaches zero so I can still see the protected system
# during the defeat screen.
# ============================================================


signal cpu_destroyed


# ============================================================
# CPU SETTINGS
# ============================================================

@export_category("CPU Settings")

# I use this value to define my CPU's maximum integrity.
var max_integrity: float = 100.0


# ============================================================
# HEALTH
# ============================================================

@export_category("Health")

# I use this variable to keep track of my CPU's current
# integrity during gameplay.
var current_integrity: float = 0.0

# I use this variable to make sure CPU destruction
# can only happen once during the level.
var is_destroyed: bool = false


# ============================================================
# CPU VISUAL
# ============================================================

# I store a reference to my custom CPU visual model.
var cpu_model: Node3D = null


# ============================================================
# READY
# ============================================================

func _ready() -> void:
	var values := GameplayValueProfile.for_node(self)
	if is_instance_valid(values):
		max_integrity = values.cpu_max_integrity


	# I find my custom CPU model automatically.
	cpu_model = _find_cpu_visual()

	# I start my CPU at maximum integrity whenever
	# a new level begins.
	current_integrity = max_integrity

	is_destroyed = false

	# I make sure my custom CPU model is visible
	# when the level starts.
	if is_instance_valid(cpu_model):
		cpu_model.visible = true
	else:
		print("WARNING: CPU visual model was not found.")

	print("===================================")
	print("CPU INITIALIZED")
	print("===================================")
	print("Maximum Integrity: ", max_integrity)
	print("Current Integrity: ", current_integrity)

	if is_instance_valid(cpu_model):
		print("CPU Visual: FOUND")
	else:
		print("CPU Visual: NOT FOUND")


# ============================================================
# FIND CPU VISUAL
# ============================================================

func _find_cpu_visual() -> Node3D:

	# I search my children for my custom CPU visual model.
	#
	# My CPU model is expected to be a Node3D child
	# of the CPU root.

	for child in get_children():

		if child is Area3D:
			continue

		if child is CollisionObject3D:
			continue

		if child is Node3D:
			return child as Node3D

	return null


# ============================================================
# TAKE DAMAGE
# ============================================================

func take_damage(amount: float) -> void:

	# I ignore damage after my CPU has already been destroyed.
	if is_destroyed:
		return

	# I prevent invalid damage values from affecting
	# my CPU integrity.
	if amount <= 0.0:
		return

	# I reduce my CPU integrity when malware reaches me.
	current_integrity -= amount

	# I prevent my integrity from going below zero.
	current_integrity = max(
		current_integrity,
		0.0
	)

	print("CPU DAMAGED")
	print("Damage Taken: ", amount)
	print("CPU Integrity: ", current_integrity)

	# I check whether my CPU has been completely destroyed.
	if current_integrity <= 0.0:
		_on_cpu_destroyed()


# ============================================================
# HEAL
# ============================================================

func heal(amount: float) -> void:

	# I prevent healing after my CPU has been destroyed.
	if is_destroyed:
		return

	# I prevent invalid healing values from affecting
	# my CPU integrity.
	if amount <= 0.0:
		return

	# I restore some CPU integrity without allowing it
	# to exceed my maximum value.
	current_integrity += amount

	current_integrity = min(
		current_integrity,
		max_integrity
	)

	print("CPU HEALED")
	print("CPU Integrity: ", current_integrity)


# ============================================================
# GET INTEGRITY
# ============================================================

func get_integrity_percent() -> float:

	# I return my remaining CPU integrity as a value
	# between 0.0 and 1.0.
	if max_integrity <= 0.0:
		return 0.0

	return current_integrity / max_integrity


func is_cpu_destroyed() -> bool:

	# I use this to check whether my CPU has reached
	# zero integrity.
	return is_destroyed


# ============================================================
# CPU DESTRUCTION
# ============================================================

func _on_cpu_destroyed() -> void:

	# I prevent this function from running more than once.
	if is_destroyed:
		return

	is_destroyed = true
	current_integrity = 0.0

	print("===================================")
	print("CPU DESTROYED")
	print("===================================")
	print("CPU Integrity: ", current_integrity)

	# I keep my CPU visual visible after destruction so
	# the player can still see the protected system.
	if is_instance_valid(cpu_model):
		cpu_model.visible = true
		print("CPU MODEL REMAINS VISIBLE")
	else:
		print("WARNING: CPU visual model is missing.")

	# I notify the level that my CPU has been destroyed.
	# The Game Over system uses this signal to pause
	# the game and display the Defeat interface.
	cpu_destroyed.emit()

	print("CPU DESTROYED SIGNAL EMITTED")
