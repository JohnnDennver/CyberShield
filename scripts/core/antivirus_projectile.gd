extends Node3D


# ============================================================
# CYBERSHIELD - ANTIVIRUS PROJECTILE
# ============================================================
#
# I move toward the selected malware and apply the shot's
# damage when I reach it.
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

# I preserve the damage assigned when this shot was fired.
var damage_amount: float = 0.0

# I prevent one projectile from applying damage more than once.
var impact_resolved: bool = false

# I estimate target velocity so I can aim ahead of moving malware.
var previous_target_position: Vector3 = Vector3.ZERO
var has_target_position_sample: bool = false
var estimated_target_velocity: Vector3 = Vector3.ZERO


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
	new_speed: float,
	new_damage: float
) -> void:

	# I remember which Antivirus created this projectile.
	owner_tower = new_owner

	# I remember which malware I am travelling toward.
	target = new_target
	if is_instance_valid(target):
		previous_target_position = target.global_position
		has_target_position_sample = true

	# I use the speed provided by the Antivirus tower.
	projectile_speed = new_speed
	damage_amount = new_damage

	if debug_logging:
		print(
			"Antivirus Projectile Launched -> ",
			str(target.name) if is_instance_valid(target) else "Unknown",
			" | Speed: ", projectile_speed,
			" | Game Speed: ", Engine.time_scale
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

	var target_position := target.global_position
	if delta > 0.0 and has_target_position_sample:
		estimated_target_velocity = (
			target_position - previous_target_position
		) / delta
	previous_target_position = target_position
	has_target_position_sample = true

	# I lead the moving target by solving for an intercept point.
	# Recalculating each frame lets the projectile adapt when malware
	# changes direction along a curved route.
	var intercept_position := _get_intercept_position(
		target_position,
		estimated_target_velocity
	)
	var direction_to_intercept := intercept_position - global_position
	var distance_to_intercept := direction_to_intercept.length()
	var distance_to_target := global_position.distance_to(target_position)

	# I resolve the hit once the projectile reaches the malware.
	if distance_to_target <= 0.35 and not impact_resolved:
		_resolve_impact()
		return

	if distance_to_intercept <= 0.001:
		return

	var direction := direction_to_intercept / distance_to_intercept
	var movement: float = projectile_speed * delta
	movement = minf(movement, distance_to_intercept)
	var segment_start := global_position
	global_position += direction * movement

	# I test the whole movement segment against the malware so a fast
	# projectile cannot skip over it between frames.
	if _segment_hits_target(segment_start, global_position, target_position):
		_resolve_impact()


func _get_intercept_position(
	target_position: Vector3,
	target_velocity: Vector3
) -> Vector3:
	var relative_position := target_position - global_position
	var speed := maxf(projectile_speed, 0.0)
	if speed <= 0.0:
		return target_position

	var a := target_velocity.length_squared() - speed * speed
	var b := 2.0 * relative_position.dot(target_velocity)
	var c := relative_position.length_squared()
	var intercept_time := -1.0

	if absf(a) < 0.0001:
		if absf(b) > 0.0001:
			var linear_time := -c / b
			if linear_time > 0.0:
				intercept_time = linear_time
	else:
		var discriminant := b * b - 4.0 * a * c
		if discriminant >= 0.0:
			var root := sqrt(discriminant)
			var first_time := (-b - root) / (2.0 * a)
			var second_time := (-b + root) / (2.0 * a)
			if first_time > 0.0:
				intercept_time = first_time
			if second_time > 0.0 and (
				intercept_time < 0.0 or second_time < intercept_time
			):
				intercept_time = second_time

	if intercept_time <= 0.0:
		return target_position

	return target_position + target_velocity * intercept_time


func _segment_hits_target(
	segment_start: Vector3,
	segment_end: Vector3,
	target_position: Vector3
) -> bool:
	var segment := segment_end - segment_start
	var segment_length_squared := segment.length_squared()
	if segment_length_squared <= 0.000001:
		return segment_start.distance_to(target_position) <= 0.35

	var projection := clampf(
		(target_position - segment_start).dot(segment) / segment_length_squared,
		0.0,
		1.0
	)
	var closest_point := segment_start + segment * projection
	return closest_point.distance_to(target_position) <= 0.35


func _resolve_impact() -> void:
	if impact_resolved:
		return
	impact_resolved = true

	if is_instance_valid(target) and _target_is_still_eligible():
		if target.has_method("take_damage"):
			target.call("take_damage", damage_amount)
			if debug_logging:
				print(
					"Antivirus Projectile Hit -> ",
					target.name,
					" | Damage: ",
					damage_amount
				)

	queue_free()


func _target_is_still_eligible() -> bool:
	if not is_instance_valid(target) or target.get("is_dead") == true:
		return false
	if target.has_method("is_detected") and not bool(target.call("is_detected")):
		return false
	return true
