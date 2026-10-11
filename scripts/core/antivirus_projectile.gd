extends Node3D


# ============================================================
# CYBERSHIELD - ANTIVIRUS PROJECTILE
# ============================================================
#
# I use this projectile as the visual effect of an Antivirus
# attack as it travels toward the malware.
#
# The Antivirus tower applies the actual damage.
# I only use this projectile for visual movement.
# ============================================================


# ============================================================
# PROJECTILE SETTINGS
# ============================================================

@export_category("Projectile Settings")

# I use this value to control how quickly my projectile
# travels toward the malware.
@export var projectile_speed: float = 25.0


# ============================================================
# DEBUG SETTINGS
# ============================================================

@export_category("Debug")

# I keep projectile logging disabled during normal gameplay
# so the console remains easy to read.
@export var debug_logging: bool = false


# ============================================================
# RUNTIME
# ============================================================

# I store the Antivirus tower that created this projectile.
var owner_tower: Node = null

# I store the malware that this projectile is travelling toward.
var target: Node3D = null


# ============================================================
# READY
# ============================================================

func _ready() -> void:

	if debug_logging:
		print("Antivirus Projectile Ready")


# ============================================================
# LAUNCH PROJECTILE
# ============================================================

func launch(
	new_owner: Node,
	new_target: Node3D,
	new_speed: float
) -> void:

	# I remember which Antivirus created this projectile.
	owner_tower = new_owner

	# I remember which malware I am travelling toward.
	target = new_target

	# I use the speed provided by the Antivirus tower.
	projectile_speed = new_speed

	if debug_logging:
		print(
			"Antivirus Projectile Launched -> ",
			target.name if is_instance_valid(target) else "Unknown"
		)


# ============================================================
# PROCESS
# ============================================================

func _process(delta: float) -> void:

	# I remove the projectile if the Antivirus that created it
	# no longer exists.
	if not is_instance_valid(owner_tower):
		queue_free()
		return

	# I remove the projectile if the Antivirus has been destroyed.
	if owner_tower.get("is_destroyed") == true:
		queue_free()
		return

	# I remove the projectile if the target no longer exists.
	if not is_instance_valid(target):
		queue_free()
		return

	# I remove the projectile if the target has already died.
	if target.get("is_dead") == true:
		queue_free()
		return

	# I calculate the distance between the projectile
	# and the malware.
	var distance: float = global_position.distance_to(
		target.global_position
	)

	# I remove the projectile when it reaches the malware.
	# I do not apply damage here because the Antivirus tower
	# already handles the actual attack damage.
	if distance <= 0.35:

		if debug_logging:
			print(
				"Antivirus Projectile Reached Target -> ",
				target.name
			)

		queue_free()
		return

	# I calculate the direction toward the malware.
	var direction: Vector3 = (
		target.global_position
		- global_position
	).normalized()

	# I calculate how far the projectile moves this frame.
	var movement: float = projectile_speed * delta

	# I prevent the projectile from moving past the malware.
	movement = min(movement, distance)

	# I move the projectile toward the malware.
	global_position += direction * movement
