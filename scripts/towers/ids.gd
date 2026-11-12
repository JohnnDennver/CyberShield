class_name IDS
extends "res://scripts/towers/base_tower.gd"


# ============================================================
# CYBERSHIELD - IDS TOWER
# ============================================================
#
# I use the IDS to detect Trojan malware before my other
# defensive towers are allowed to attack it.
#
# The Trojan is always visible to me as the player.
# However, the Trojan cannot be attacked while it is
# undetected by the IDS.
#
# Once the IDS detects the Trojan:
#   - The Trojan becomes attackable.
#   - Antivirus can damage it.
#   - Firewall can affect it.
#   - The Trojan stays detected for a limited time.
#   - A later scan refreshes detection while it remains in range.
#
# Spawned Trojans are BaseMalware instances and register with
# the malware group when they enter the active scene.
#
# My detection balance comes from the active level profile:
#
# Level 1:
#   - 8 second scan time
#   - 20 detection range
#   - 1 Trojan maximum
#
# Level 2:
#   - 5 second scan time
#   - 25 detection range
#   - 3 Trojan maximum
#
# Level 3:
#   - 3 second scan time
#   - 30 detection range
#   - 5 Trojan maximum
# ============================================================


# ============================================================
# IDS SETTINGS
# ============================================================

var level_1_detection_range: float = 5.0
var level_2_detection_range: float = 6.0
var level_3_detection_range: float = 7.0
var level_1_scan_time: float = 5.0
var level_2_scan_time: float = 3.0
var level_3_scan_time: float = 2.0
var level_1_max_trojans: int = 1
var level_2_max_trojans: int = 3
var level_3_max_trojans: int = 5
var detection_duration: float = 5.0


# ============================================================
# RUNTIME VARIABLES
# ============================================================

var detection_timer: float = 0.0
var radius_effect_refresh_interval: float = 0.1
var _radius_effect_refresh_timer: float = 0.0

@export_category("Debug")
@export var debug_logging: bool = false

var level_1_model_size: float = 18.0
var level_2_model_size: float = 19.0
var level_3_model_size: float = 20.0

@onready var ids_model: Node3D = get_node_or_null("ids")
@onready var radius_effect: Node3D = get_node_or_null("Area3D/Node3D")

var _radius_effect_base_scale: Vector3 = Vector3.ONE


# ============================================================
# READY
# ============================================================

func _ready() -> void:
	var values := GameplayValueProfile.for_node(self)
	if is_instance_valid(values):
		level_1_detection_range = values.ids_level_1_range
		level_2_detection_range = values.ids_level_2_range
		level_3_detection_range = values.ids_level_3_range
		level_1_scan_time = values.ids_level_1_scan_time
		level_2_scan_time = values.ids_level_2_scan_time
		level_3_scan_time = values.ids_level_3_scan_time
		level_1_max_trojans = values.ids_level_1_max_trojans
		level_2_max_trojans = values.ids_level_2_max_trojans
		level_3_max_trojans = values.ids_level_3_max_trojans
		level_1_model_size = values.ids_level_1_model_size
		level_2_model_size = values.ids_level_2_model_size
		level_3_model_size = values.ids_level_3_model_size
		radius_effect_refresh_interval = values.ids_radius_effect_refresh_interval
		detection_duration = values.trojan_detection_duration
		level_2_upgrade_cost = values.ids_level_2_upgrade_cost
		level_3_upgrade_cost = values.ids_level_3_upgrade_cost
	# I initialize the shared tower system first.
	super._ready()
	if is_instance_valid(radius_effect):
		radius_effect.hide()
		_radius_effect_base_scale = radius_effect.scale
	tower_upgraded.connect(_apply_level_visuals)
	_apply_level_visuals()

	# I start the detection timer at zero so I can
	# perform my first scan immediately.
	detection_timer = 0.0

	if debug_logging:
		print("===================================")
		print("IDS INITIALIZED")
		print("===================================")
		print("Tower Level: ", tower_level)
		print("Detection Range: ", get_current_range())
		print("Scan Time: ", get_current_scan_time())
		print("Maximum Trojans: ", get_max_targets())
		print("Detection Duration: ", detection_duration, " seconds")
		print("===================================")


func _apply_level_visuals() -> void:
	if is_instance_valid(ids_model):
		var model_size := level_1_model_size
		match tower_level:
			2:
				model_size = level_2_model_size
			3:
				model_size = level_3_model_size
		ids_model.scale = Vector3.ONE * model_size

	if is_instance_valid(radius_effect) and level_1_detection_range > 0.0:
		var radius_scale := get_current_range() / level_1_detection_range
		radius_effect.scale = _radius_effect_base_scale * radius_scale


# ============================================================
# IDS PROCESS
# ============================================================

func _process(delta: float) -> void:
	# I stop scanning when my tower has been destroyed.
	if is_destroyed:
		if is_instance_valid(radius_effect):
			radius_effect.hide()
		return

	if _radius_effect_refresh_timer <= 0.0:
		_update_radius_effect_visibility()
		_radius_effect_refresh_timer = maxf(radius_effect_refresh_interval, 0.05)
	else:
		_radius_effect_refresh_timer = maxf(
			_radius_effect_refresh_timer - delta,
			0.0
		)

	# I count down until my next detection scan.
	if detection_timer > 0.0:
		detection_timer -= delta
		return

	# I reset my timer using the scan time for my current level.
	detection_timer = get_current_scan_time()

	# I scan for new Trojans and refresh detection on known targets.
	_detect_hidden_malware()


func _update_radius_effect_visibility() -> void:
	if not is_instance_valid(radius_effect):
		return

	var current_scene := get_tree().current_scene
	if not is_instance_valid(current_scene):
		radius_effect.hide()
		return

	var targets := _get_detection_targets(current_scene)

	var tower_xz := Vector2(global_position.x, global_position.z)
	var detection_radius := get_current_range()
	for target in targets:
		if not is_instance_valid(target):
			continue
		if target.get("is_dead") == true:
			continue
		var target_node := target as Node3D
		if not is_instance_valid(target_node):
			continue
		var target_xz := Vector2(
			target_node.global_position.x,
			target_node.global_position.z
		)
		if tower_xz.distance_to(target_xz) <= detection_radius:
			radius_effect.show()
			return

	radius_effect.hide()


# ============================================================
# DETECT TROJAN
# ============================================================

func _detect_hidden_malware() -> void:
	# I search the current level for every eligible Trojan.
	var current_scene := get_tree().current_scene

	if not is_instance_valid(current_scene):
		return

	var malware_list := _get_detection_targets(current_scene)

	if malware_list.is_empty():
		return

	# I only detect as many Trojans as my current IDS level
	# allows.
	var maximum_targets: int = get_max_targets()

	# I calculate my own horizontal position once for
	# the current detection scan.
	var tower_xz := Vector2(
		global_position.x,
		global_position.z
	)

	# I keep only Trojans that are actually inside my range.
	var valid_targets: Array[Node] = []

	for malware in malware_list:

		if not is_instance_valid(malware):
			continue

		if malware == self:
			continue

		if malware.get("is_dead") == true:
			continue

		if not malware.has_method("detect"):
			continue

		if not malware.has_method("is_detected"):
			continue

		if not malware is Node3D:
			continue

		var malware_node := malware as Node3D

		var malware_xz := Vector2(
			malware_node.global_position.x,
			malware_node.global_position.z
		)

		var distance: float = tower_xz.distance_to(
			malware_xz
		)

		if debug_logging:
			print(
				"IDS TARGET: ",
				malware.name,
				" | Distance: ",
				distance,
				" | In Range: ",
				distance <= get_current_range()
			)

		if distance <= get_current_range():
			valid_targets.append(malware)

	# I prioritize the closest Trojans so the detection limit
	# behaves consistently when more than one Trojan is nearby.
	valid_targets.sort_custom(
		func(a: Node, b: Node) -> bool:
			if not is_instance_valid(a):
				return false

			if not is_instance_valid(b):
				return true

			var a_node := a as Node3D
			var b_node := b as Node3D

			if a_node == null:
				return false

			if b_node == null:
				return true

			var a_detected := bool(a.call("is_detected"))
			var b_detected := bool(b.call("is_detected"))
			if a_detected != b_detected:
				return not a_detected

			var a_position := Vector2(
				a_node.global_position.x,
				a_node.global_position.z
			)

			var b_position := Vector2(
				b_node.global_position.x,
				b_node.global_position.z
			)

			return (
				tower_xz.distance_to(a_position)
				<
				tower_xz.distance_to(b_position)
			)
	)

	var target_count: int = min(
		valid_targets.size(),
		maximum_targets
	)

	if target_count <= 0:
		return

	if debug_logging:
		print("===================================")
		print("IDS SCAN")
		print("===================================")
		print("Tower Level: ", tower_level)
		print("Scan Time: ", get_current_scan_time())
		print("Detection Range: ", get_current_range())
		print("Maximum Trojans: ", maximum_targets)
		print("Eligible Trojans: ", valid_targets.size())
		print("Trojans To Detect: ", target_count)

	var detected_count: int = 0

	for i in range(target_count):

		var malware: Node = valid_targets[i]

		if not is_instance_valid(malware):
			continue

		if malware.get("is_dead") == true:
			continue

		if not malware.has_method("detect"):
			continue

		# I reveal a new Trojan or refresh detection on one
		# that is already visible.
		malware.call("detect", detection_duration)

		detected_count += 1

		if debug_logging:
			print("===================================")
			print("TROJAN DETECTED BY IDS")
			print("===================================")
			print("Target: ", malware.name)

			var malware_node := malware as Node3D

			if malware_node != null:
				var malware_xz := Vector2(
					malware_node.global_position.x,
					malware_node.global_position.z
				)

				print(
					"Distance: ",
					tower_xz.distance_to(malware_xz)
				)

			print("Detection Range: ", get_current_range())
			print("Trojan Can Be Attacked: YES")

	if debug_logging and detected_count > 0:
		print("===================================")
		print("IDS DETECTION COMPLETE")
		print("===================================")
		print("Malware Detected: ", detected_count)


# ============================================================
# FIND DETECTION TARGETS
# ============================================================

func _get_detection_targets(current_scene: Node) -> Array[Node]:
	var targets: Array[Node] = []
	if not is_instance_valid(current_scene):
		return targets

	for candidate in get_tree().get_nodes_in_group("malware"):
		if candidate == self or not current_scene.is_ancestor_of(candidate):
			continue
		if not candidate is Node3D:
			continue
		if candidate.has_method("detect") and candidate.has_method("is_detected"):
			targets.append(candidate)

	return targets


# ============================================================
# CURRENT SCAN TIME
# ============================================================

func get_current_scan_time() -> float:

	match tower_level:

		1:
			return level_1_scan_time

		2:
			return level_2_scan_time

		3:
			return level_3_scan_time

		_:
			return level_1_scan_time


# ============================================================
# CURRENT DETECTION RANGE
# ============================================================

func get_current_range() -> float:

	match tower_level:

		1:
			return level_1_detection_range

		2:
			return level_2_detection_range

		3:
			return level_3_detection_range

		_:
			return level_1_detection_range


# ============================================================
# DETECTION DURATION
# ============================================================

func get_detection_duration() -> float:
	return detection_duration


# ============================================================
# IDS DAMAGE
# ============================================================

func get_current_damage() -> float:
	# I use zero damage because the IDS is a detection tower,
	# not a damage-dealing tower.
	return 0.0


# ============================================================
# IDS TARGET LIMIT
# ============================================================

func get_max_targets() -> int:

	match tower_level:

		1:
			return level_1_max_trojans

		2:
			return level_2_max_trojans

		3:
			return level_3_max_trojans

		_:
			return level_1_max_trojans


# ============================================================
# TOWER ROLE
# ============================================================

func get_tower_role() -> String:
	# I identify the IDS as a detection tower.
	return "DETECTION"


# ============================================================
# TOWER DESCRIPTION
# ============================================================

func get_tower_description() -> String:
	# I describe the IDS purpose for my Tower HUD.
	return "Detects hidden malware and allows it to be attacked."


# ============================================================
# LEVEL EFFECT
# ============================================================

func get_level_effect() -> String:

	match tower_level:

		1:
			return "SCAN: 3s | RANGE: 5 | TARGETS: 1"

		2:
			return "SCAN: 2s | RANGE: 7 | TARGETS: 1"

		3:
			return "SCAN: 1s | RANGE: 12 | TARGETS: UNLIMITED"

		_:
			return "SCAN: 3s | RANGE: 5 | TARGETS: 1"
