## Attacks eligible malware with level-specific damage, range, target count, and projectile effects.
class_name Antivirus
extends "res://scripts/towers/base_tower.gd"


# ============================================================
# ANTIVIRUS SETTINGS
# ============================================================

const GAMEPLAY_VALUE_PROFILE_SCRIPT = preload(
	"res://scripts/core/gameplay_value_profile.gd"
)

var level_1_damage: float = 25.0
var level_2_damage: float = 50.0
var level_1_range: float = 4.0
var level_2_range: float = 5.0
var level_3_range: float = 6.0
var level_1_max_targets: int = 1
var level_2_max_targets: int = 3
var level_3_max_targets: int = 5
var attack_interval: float = 1.0

var level_1_model_size: float = 1.0
var level_2_model_size: float = 1.0
var level_3_model_size: float = 1.0

@onready var antivirus_model: Node3D = get_node_or_null("antivirus")

@export_category("Attack Effects")
@export_group("Projectile Spawn")
## Marker that defines the origin point for spawned attack projectiles.
@export var projectile_spawn_point: Marker3D

@export_group("Level Attack Effects")
## Projectile scene used by a level 1 Antivirus.
@export var level_1_projectile_scene: PackedScene = preload(
	"res://scenes/towers/antivirus_projectile.tscn"
)
## Projectile scene used by a level 2 Antivirus.
@export var level_2_projectile_scene: PackedScene
## Aura effect scene used by a level 3 Antivirus.
@export var level_3_aura_scene: PackedScene


# ============================================================
# PROJECTILE SETTINGS
# ============================================================

var projectile_speed: float = 50.0

# ============================================================
# DEBUG SETTINGS
# ============================================================

@export_category("Debug")

## Enables detailed Antivirus attack messages in the output log.
@export var debug_logging: bool = false


# ============================================================
# RUNTIME
# ============================================================

var attack_timer: float = 0.0
var level_3_aura_instance: Node3D


# ============================================================
# READY
# ============================================================

func _ready() -> void:
	level_2_upgrade_cost = 250
	level_3_upgrade_cost = 350
	var values = GAMEPLAY_VALUE_PROFILE_SCRIPT.for_node(self)
	if is_instance_valid(values):
		level_1_damage = values.antivirus_level_1_damage
		level_2_damage = values.antivirus_level_2_damage
		level_1_range = values.antivirus_level_1_range
		level_2_range = values.antivirus_level_2_range
		level_3_range = values.antivirus_level_3_range
		level_1_max_targets = values.antivirus_level_1_targets
		level_2_max_targets = values.antivirus_level_2_targets
		level_3_max_targets = values.antivirus_level_3_targets
		attack_interval = values.antivirus_attack_interval
		projectile_speed = values.antivirus_projectile_speed
		level_1_model_size = values.antivirus_level_1_model_size
		level_2_model_size = values.antivirus_level_2_model_size
		level_3_model_size = values.antivirus_level_3_model_size
		level_2_upgrade_cost = values.antivirus_level_2_upgrade_cost
		level_3_upgrade_cost = values.antivirus_level_3_upgrade_cost
	super._ready()
	tower_upgraded.connect(_apply_level_visuals)
	_apply_level_visuals()

	attack_timer = 0.0

	print("Antivirus Ready | Level: ", tower_level,
		" | Damage: ", get_current_damage(),
		" | Range: ", get_current_range(),
		" | Targets: ", get_current_max_targets())


func _apply_level_visuals() -> void:
	if not is_instance_valid(antivirus_model):
		return

	var model_size := level_1_model_size
	match tower_level:
		2:
			model_size = level_2_model_size
		3:
			model_size = level_3_model_size

	# Preserve the Antivirus model's mirrored X/Z orientation.
	antivirus_model.scale = Vector3(-model_size, model_size, -model_size)
	_update_level_3_aura()


func _update_level_3_aura() -> void:
	if not is_instance_valid(antivirus_model):
		return

	if tower_level < 3:
		if is_instance_valid(level_3_aura_instance):
			level_3_aura_instance.hide()
		return

	if is_instance_valid(level_3_aura_instance):
		level_3_aura_instance.show()
		return

	if level_3_aura_scene == null:
		return

	var aura := level_3_aura_scene.instantiate()
	if not aura is Node3D:
		push_warning("Antivirus Level 3 aura scene root must be a Node3D.")
		aura.queue_free()
		return

	level_3_aura_instance = aura as Node3D
	antivirus_model.add_child(level_3_aura_instance)


# ============================================================
# PROCESS
# ============================================================

func _process(delta: float) -> void:

	if is_destroyed:
		return

	attack_timer -= delta

	if attack_timer <= 0.0:
		# Preserve any time left over in this frame so the attack
		# cadence stays aligned with scaled gameplay time.
		attack_timer += attack_interval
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

		if not _is_target_eligible(target):
			continue

		var target_3d := target as Node3D

		if target_3d == null:
			continue

		_face_target(target_3d)

		# I apply the shot's damage when its projectile reaches
		# the target, so the visible attack matches the combat.
		if _fire_projectile(target_3d, get_current_damage()):
			var settings_manager := get_node_or_null("/root/SettingsManager")
			if is_instance_valid(settings_manager) and settings_manager.has_method("play_antivirus_attack_sfx"):
				settings_manager.call("play_antivirus_attack_sfx")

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

	# Malware registers itself with this group in BaseMalware._ready().
	# Querying the group avoids recursively walking every level node.
	for malware in get_tree().get_nodes_in_group("malware"):
		if not current_scene.is_ancestor_of(malware):
			continue
		if _is_target_eligible(malware):
			valid_targets.append(malware)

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
		if not _is_target_eligible(malware):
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


func _is_target_eligible(target: Node) -> bool:
	if not is_instance_valid(target) or target.get("is_dead") == true:
		return false
	if target.has_method("is_detected") and not bool(target.call("is_detected")):
		return false
	if not target is Node3D:
		return false
	var target_3d := target as Node3D
	var flat_delta := Vector2(
		target_3d.global_position.x - global_position.x,
		target_3d.global_position.z - global_position.z
	)
	return flat_delta.length() <= get_current_range()


# ============================================================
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

func _fire_projectile(target: Node3D, damage_amount: float) -> bool:

	if not is_instance_valid(target):
		return false

	# Level 3 adds an aura around the tower model and keeps firing
	# the latest configured projectile scene.
	var projectile_scene := level_1_projectile_scene
	if tower_level >= 2 and level_2_projectile_scene != null:
		projectile_scene = level_2_projectile_scene

	if projectile_scene == null:
		push_warning("Antivirus has no projectile scene configured.")
		return false

	var projectile := projectile_scene.instantiate()

	if projectile == null:
		print("ERROR: Antivirus projectile could not be created.")
		return false

	# I add the projectile to the current level so it can
	# move independently from the Antivirus tower.
	get_tree().current_scene.add_child(
		projectile
	)

	var projectile_3d := projectile as Node3D

	if projectile_3d == null:
		print("ERROR: Antivirus projectile is not a Node3D.")
		projectile.queue_free()
		return false

	# The marker is a child of the head so the projectile begins
	# at the visible firing point and follows the tower's facing.
	if is_instance_valid(projectile_spawn_point):
		# Copy position only: inheriting the marker's world basis
		# would also copy the enlarged tower-model scale.
		projectile_3d.global_position = projectile_spawn_point.global_position
	else:
		projectile_3d.global_position = global_position + Vector3(0.0, 0.8, 0.0)

	# I give the projectile its owner, target, speed, and damage.
	if projectile.has_method("launch"):

		projectile.call(
			"launch",
			self,
			target,
			projectile_speed,
			damage_amount
		)

	else:
		print(
			"ERROR: Antivirus projectile does not have a launch method."
		)
		projectile.queue_free()
		return false

	if debug_logging:
		print(
			"Antivirus Projectile -> ",
			target.name
		)
	return true


# ============================================================
# CURRENT DAMAGE
# ============================================================

## Returns damage for the current Antivirus level.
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

## Returns attack range for the current Antivirus level.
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

## Returns the current level's maximum simultaneous target count.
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

## Returns the role identifier used by shared tower systems.
func get_tower_role() -> String:
	return "DAMAGE"


# ============================================================
# TOWER DESCRIPTION
# ============================================================

## Returns the concise player-facing description for this tower.
func get_tower_description() -> String:
	return "Damages visible malware with projectiles."


# ============================================================
# LEVEL EFFECT
# ============================================================

## Returns the current level's player-facing upgrade effect description.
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
