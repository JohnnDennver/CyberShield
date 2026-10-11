class_name Firewall
extends "res://scripts/towers/base_tower.gd"


# ============================================================
# CYBERSHIELD - FIREWALL TOWER
# ============================================================

# I use the Firewall to slow visible malware inside my area.
# I do not deal direct damage to malware.
# ============================================================


# ============================================================
# FIREWALL SETTINGS
# ============================================================

@export_category("Firewall Settings")

# I use these range values according to the CyberShield
# gameplay balance table.
@export var level_1_range: float = 5.0
@export var level_2_range: float = 5.0
@export var level_3_range: float = 8.0

@export var attack_interval: float = 1.0

# I use these speed multipliers according to the
# CyberShield gameplay balance table.
#
# 0.70 = 30% slowdown
# 0.55 = 45% slowdown
# 0.40 = 60% slowdown
@export var level_1_slow: float = 0.70
@export var level_2_slow: float = 0.55
@export var level_3_slow: float = 0.40

# I keep this duration for the Firewall's existing
# slowing-effect behavior.
@export var slow_duration: float = 1.25


# ============================================================
# RUNTIME VARIABLES
# ============================================================

var attack_timer: float = 0.0


# ============================================================
# READY
# ============================================================

func _ready() -> void:
	super._ready()

	attack_timer = 0.0

	print("===================================")
	print("FIREWALL INITIALIZED")
	print("===================================")
	print("Tower Level: ", tower_level)
	print("Attack Range: ", get_current_range())
	print("Slow Multiplier: ", get_current_slow())
	print(
		"Slowdown: ",
		_get_current_slowdown_percent(),
		"%"
	)
	print("Slow Duration: ", slow_duration)
	print("===================================")


# ============================================================
# PROCESS
# ============================================================

func _process(delta: float) -> void:
	if is_destroyed:
		return

	if attack_timer > 0.0:
		attack_timer -= delta
		return

	attack_timer = attack_interval

	_slow_nearby_malware()


# ============================================================
# FIND AND SLOW MALWARE
# ============================================================

func _slow_nearby_malware() -> void:

	# I search the active level for objects that can receive
	# my slowing effect.
	var damageable_objects: Array[Node] = []

	_collect_damageable_objects(
		get_tree().current_scene,
		damageable_objects
	)

	var affected_count: int = 0

	for malware in damageable_objects:

		if not is_instance_valid(malware):
			continue

		if malware == self:
			continue

		if not malware is Node3D:
			continue

		if malware.get("is_dead") == true:
			continue

		# I only affect a Trojan after it has been detected
		# by an IDS.
		if malware.has_method("is_detected"):
			if not malware.is_detected():
				continue

		# I calculate distance using X and Z because
		# combat happens across the level surface.
		var tower_position_2d := Vector2(
			global_position.x,
			global_position.z
		)

		var malware_position_2d := Vector2(
			malware.global_position.x,
			malware.global_position.z
		)

		var distance: float = (
			tower_position_2d.distance_to(
				malware_position_2d
			)
		)

		if distance > get_current_range():
			continue

		if malware.has_method("set_slow"):
			malware.set_slow(
				get_current_slow(),
				slow_duration
			)

			affected_count += 1

			print("FIREWALL TARGET AFFECTED")
			print("Malware: ", malware.name)
			print("Distance: ", distance)
			print("Slow Multiplier: ", get_current_slow())
			print(
				"Slowdown: ",
				_get_current_slowdown_percent(),
				"%"
			)
			print("Slow Duration: ", slow_duration)

	# I only print the summary when I actually affect malware.
	if affected_count > 0:
		print("===================================")
		print("FIREWALL SLOW APPLIED")
		print("===================================")
		print("Tower Level: ", tower_level)
		print("Malware Affected: ", affected_count)
		print("Slow Multiplier: ", get_current_slow())
		print(
			"Movement Reduced To: ",
			int(get_current_slow() * 100.0),
			"%"
		)
		print(
			"Slowdown: ",
			_get_current_slowdown_percent(),
			"%"
		)
		print("===================================")


# ============================================================
# RECURSIVE MALWARE SEARCH
# ============================================================

func _collect_damageable_objects(
	node: Node,
	results: Array[Node]
) -> void:

	if not is_instance_valid(node):
		return

	# I identify malware by the slow function they provide.
	# This keeps the Firewall independent from a specific
	# Godot group assignment.
	if node != self:
		if node.has_method("set_slow"):
			if node is Node3D:
				results.append(node)

	for child in node.get_children():
		_collect_damageable_objects(
			child,
			results
		)


# ============================================================
# CURRENT SLOW EFFECT
# ============================================================

func get_current_slow() -> float:

	match tower_level:

		1:
			return level_1_slow

		2:
			return level_2_slow

		3:
			return level_3_slow

		_:
			return level_1_slow


# ============================================================
# CURRENT SLOWDOWN PERCENTAGE
# ============================================================

func _get_current_slowdown_percent() -> int:

	match tower_level:

		1:
			return 30

		2:
			return 45

		3:
			return 60

		_:
			return 30


# ============================================================
# CURRENT RANGE
# ============================================================

func get_current_range() -> float:

	match tower_level:

		1:
			return level_1_range

		2:
			return level_2_range

		3:
			return level_3_range

		_:
			return level_1_range


# ============================================================
# MAXIMUM TARGETS
# ============================================================

func get_max_targets() -> int:

	# I allow the Firewall to affect every visible malware
	# inside my active area of effect.
	return 999


# ============================================================
# TOWER ROLE
# ============================================================

func get_tower_role() -> String:

	return "CONTROL"


# ============================================================
# TOWER DESCRIPTION
# ============================================================

func get_tower_description() -> String:

	return "Slows visible malware inside its range."


# ============================================================
# LEVEL EFFECT
# ============================================================

func get_level_effect() -> String:

	match tower_level:

		1:
			return "SLOW: 30%"

		2:
			return "SLOW: 45%"

		3:
			return "SLOW: 60%"

		_:
			return "SLOW: 30%"
