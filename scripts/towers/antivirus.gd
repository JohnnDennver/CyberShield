class_name Antivirus
extends "res://scripts/towers/base_tower.gd"


# ============================================================
# CYBERSHIELD - ANTIVIRUS TOWER
# ============================================================

# I use the Antivirus to detect and damage visible malware.
#
# Level 1:
#   - 25 damage
#   - 1 target
#
# Level 2:
#   - 40 damage
#   - 5 targets
#
# Level 3:
#   - Increased attack range
#
# I cannot attack a hidden Trojan.
# The IDS must detect the Trojan first.
# ============================================================


# ============================================================
# ANTIVIRUS SETTINGS
# ============================================================

@export_category("Antivirus Settings")

@export var level_1_damage: float = 25.0
@export var level_2_damage: float = 40.0

@export var level_1_range: float = 10.0
@export var level_2_range: float = 10.0
@export var level_3_range: float = 15.0

@export var level_1_max_targets: int = 1
@export var level_2_max_targets: int = 5
@export var level_3_max_targets: int = 5

@export var attack_interval: float = 1.0


# ============================================================
# PROJECTILE SETTINGS
# ============================================================

@export_category("Antivirus Projectile")

# I use this value to control how quickly my projectile
# travels toward the malware.
@export var projectile_speed: float = 25.0

# I keep this value for compatibility with the existing
# Antivirus projectile settings.
@export var projectile_size: float = 0.18

# I use this scene as the visual projectile fired by
# the Antivirus tower.
const PROJECTILE_SCENE: PackedScene = preload(
	"res://scenes/towers/antivirus_projectile.tscn"
)


# ============================================================
# DEBUG SETTINGS
# ============================================================

@export_category("Debug")

# I keep detailed Antivirus logs disabled during normal
# gameplay so the console stays easy to read.
@export var debug_logging: bool = false


# ============================================================
# RUNTIME
# ============================================================

var attack_timer: float = 0.0


# ============================================================
# READY
# ============================================================

func _ready() -> void:
	super._ready()

	attack_timer = 0.0

	print("Antivirus Ready | Level: ", tower_level,
		" | Damage: ", get_current_damage(),
		" | Range: ", get_current_range(),
		" | Targets: ", get_current_max_targets())


# ============================================================
# PROCESS
# ============================================================

func _process(delta: float) -> void:

	if is_destroyed:
		return

	super._process(delta)

	attack_timer -= delta

	if attack_timer <= 0.0:
		attack_timer = attack_interval
		_attack_malware()


# ============================================================
# ATTACK MALWARE
# ============================================================

func _attack_malware() -> void:

	var targets: Array[Node] = _get_valid_targets()

	if targets.is_empty():
		return

	var maximum_targets: int = get_current_max_targets()

	var target_count: int = min(
		targets.size(),
		maximum_targets
	)

	for i in range(target_count):

		var target: Node = targets[i]

		if not is_instance_valid(target):
			continue

		var target_3d := target as Node3D

		if target_3d == null:
			continue

		_face_target(target_3d)

		# I immediately apply my damage so the combat system
		# works even if the projectile is only visual.
		_apply_damage(target)

		# I fire the projectile as the visual representation
		# of my Antivirus attack.
		_fire_projectile(target_3d)

		if debug_logging:
			print(
				"Antivirus Attack | ",
				target.name,
				" | Damage: ",
				get_current_damage()
			)


# ============================================================
# FIND VALID MALWARE
# ============================================================

func _get_valid_targets() -> Array[Node]:

	var valid_targets: Array[Node] = []

	var current_scene := get_tree().current_scene

	if not is_instance_valid(current_scene):
		return valid_targets

	_collect_malware_recursive(
		current_scene,
		valid_targets
	)

	var tower_flat := Vector2(
		global_position.x,
		global_position.z
	)

	# I remove malware that is outside my attack range.
	for i in range(valid_targets.size() - 1, -1, -1):

		var malware := valid_targets[i] as Node3D

		if malware == null:
			valid_targets.remove_at(i)
			continue

		var malware_flat := Vector2(
			malware.global_position.x,
			malware.global_position.z
		)

		var distance: float = tower_flat.distance_to(
			malware_flat
		)

		if distance > get_current_range():
			valid_targets.remove_at(i)
			continue

		if debug_logging:
			print(
				"Antivirus Target | ",
				malware.name,
				" | Distance: ",
				("%.2f" % distance)
			)

	# I prioritize the malware closest to the tower.
	valid_targets.sort_custom(
		func(a: Node, b: Node) -> bool:

			if not is_instance_valid(a):
				return false

			if not is_instance_valid(b):
				return true

			var a_3d := a as Node3D
			var b_3d := b as Node3D

			if a_3d == null:
				return false

			if b_3d == null:
				return true

			var tower_position := Vector2(
				global_position.x,
				global_position.z
			)

			var a_position := Vector2(
				a_3d.global_position.x,
				a_3d.global_position.z
			)

			var b_position := Vector2(
				b_3d.global_position.x,
				b_3d.global_position.z
			)

			return (
				tower_position.distance_to(a_position)
				<
				tower_position.distance_to(b_position)
			)
	)

	return valid_targets


# ============================================================
# RECURSIVE MALWARE SEARCH
# ============================================================

func _collect_malware_recursive(
	node: Node,
	results: Array[Node]
) -> void:

	if not is_instance_valid(node):
		return

	# I only consider objects that belong to the malware
	# group so I do not accidentally target other towers.
	if node.is_in_group("malware"):

		var malware_3d := node as Node3D

		if malware_3d != null:

			# I ignore destroyed malware.
			if node.get("is_dead") != true:

				# I keep hidden Trojans protected until
				# the IDS detects them.
				if node.has_method("is_detected"):

					if node.is_detected():
						results.append(node)

				else:
					results.append(node)

	# I continue searching through every child in the level.
	for child in node.get_children():

		_collect_malware_recursive(
			child,
			results
		)


# ============================================================
# APPLY DAMAGE
# ============================================================

func _apply_damage(target: Node) -> void:

	if not is_instance_valid(target):
		return

	if target.get("is_dead") == true:
		return

	if not target.has_method("take_damage"):
		return

	var damage_amount: float = get_current_damage()

	target.take_damage(
		damage_amount
	)

	if debug_logging:
		print(
			"Antivirus Damage | ",
			target.name,
			" | -",
			damage_amount
		)


# ============================================================
# FACE TARGET
# ============================================================

func _face_target(target: Node3D) -> void:

	if not is_instance_valid(target):
		return

	var target_position: Vector3 = target.global_position

	target_position.y = global_position.y

	if global_position.distance_to(
		target_position
	) > 0.01:

		look_at(
			target_position,
			Vector3.UP
		)


# ============================================================
# FIRE PROJECTILE
# ============================================================

func _fire_projectile(target: Node3D) -> void:

	if not is_instance_valid(target):
		return

	# I create my actual Antivirus projectile scene.
	var projectile := PROJECTILE_SCENE.instantiate()

	if projectile == null:
		print("ERROR: Antivirus projectile could not be created.")
		return

	# I add the projectile to the current level so it can
	# move independently from the Antivirus tower.
	get_tree().current_scene.add_child(
		projectile
	)

	var projectile_3d := projectile as Node3D

	if projectile_3d == null:
		print("ERROR: Antivirus projectile is not a Node3D.")
		projectile.queue_free()
		return

	# I place the projectile slightly above the Antivirus.
	projectile_3d.global_position = (
		global_position
		+ Vector3(0.0, 0.8, 0.0)
	)

	# I give the projectile its owner, target, and movement speed.
	if projectile.has_method("launch"):

		projectile.launch(
			self,
			target,
			projectile_speed
		)

	else:
		print(
			"ERROR: Antivirus projectile does not have a launch method."
		)
		projectile.queue_free()
		return

	if debug_logging:
		print(
			"Antivirus Projectile -> ",
			target.name
		)


# ============================================================
# CURRENT DAMAGE
# ============================================================

func get_current_damage() -> float:

	match tower_level:

		1:
			return level_1_damage

		2:
			return level_2_damage

		3:
			return level_2_damage

		_:
			return level_1_damage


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
# CURRENT MAXIMUM TARGETS
# ============================================================

func get_current_max_targets() -> int:

	match tower_level:

		1:
			return level_1_max_targets

		2:
			return level_2_max_targets

		3:
			return level_3_max_targets

		_:
			return level_1_max_targets


# ============================================================
# TOWER ROLE
# ============================================================

func get_tower_role() -> String:
	return "DAMAGE"


# ============================================================
# TOWER DESCRIPTION
# ============================================================

func get_tower_description() -> String:
	return "Damages visible malware with projectiles."


# ============================================================
# LEVEL EFFECT
# ============================================================

func get_level_effect() -> String:

	match tower_level:

		1:
			return "DAMAGE: 25 | TARGETS: 1"

		2:
			return "DAMAGE: 40 | TARGETS: 5"

		3:
			return "RANGE: 15"

		_:
			return "DAMAGE: 25 | TARGETS: 1"
