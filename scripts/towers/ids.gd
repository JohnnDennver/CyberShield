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
#   - The Trojan remains detected until it is destroyed.
#
# I scan the level directly instead of depending on the
# malware group so I can reliably find spawned Trojans.
#
# My detection balance follows the CyberShield gameplay
# statistics:
#
# Level 1:
#   - 3 second scan time
#   - 5 detection range
#   - 1 Trojan maximum
#
# Level 2:
#   - 2 second scan time
#   - 7 detection range
#   - 1 Trojan maximum
#
# Level 3:
#   - 1 second scan time
#   - 12 detection range
#   - Unlimited Trojans
# ============================================================


# ============================================================
# IDS SETTINGS
# ============================================================

@export_category("IDS Settings")

# I use separate detection ranges for each IDS level
# according to the CyberShield gameplay balance table.
@export var level_1_detection_range: float = 5.0
@export var level_2_detection_range: float = 7.0
@export var level_3_detection_range: float = 12.0

# I use the scan-time values from the CyberShield
# gameplay balance table.
#
# Because Trojan detection is permanent in my current
# gameplay implementation, these values control how often
# I perform another detection scan.
@export var level_1_scan_time: float = 3.0
@export var level_2_scan_time: float = 2.0
@export var level_3_scan_time: float = 1.0

# I use these values to control how many undetected
# Trojans I can detect at each level.
@export var level_1_max_trojans: int = 1
@export var level_2_max_trojans: int = 1
@export var level_3_max_trojans: int = 999


# ============================================================
# RUNTIME VARIABLES
# ============================================================

var detection_timer: float = 0.0


# ============================================================
# READY
# ============================================================

func _ready() -> void:
	# I initialize the shared tower system first.
	super._ready()

	# I start the detection timer at zero so I can
	# perform my first scan immediately.
	detection_timer = 0.0

	print("===================================")
	print("IDS INITIALIZED")
	print("===================================")
	print("Tower Level: ", tower_level)
	print("Detection Range: ", get_current_range())
	print("Scan Time: ", get_current_scan_time())
	print("Maximum Trojans: ", get_max_targets())
	print("Detection Mode: PERMANENT")
	print("===================================")


# ============================================================
# IDS PROCESS
# ============================================================

func _process(delta: float) -> void:
	# I stop scanning when my tower has been destroyed.
	if is_destroyed:
		return

	# I count down until my next detection scan.
	if detection_timer > 0.0:
		detection_timer -= delta
		return

	# I reset my timer using the scan time for my current level.
	detection_timer = get_current_scan_time()

	# I scan for undetected Trojans.
	_detect_hidden_malware()


# ============================================================
# DETECT TROJAN
# ============================================================

func _detect_hidden_malware() -> void:
	# I search the current level for every eligible Trojan.
	var current_scene := get_tree().current_scene

	if not is_instance_valid(current_scene):
		return

	var malware_list: Array[Node] = []

	_collect_detection_targets(
		current_scene,
		malware_list
	)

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

		# I do not scan a Trojan that has already been detected.
		if malware.is_detected():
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

		if malware.has_method("is_detected"):
			if malware.is_detected():
				continue

		# I tell the Trojan that my IDS detected it.
		#
		# The Trojan becomes permanently attackable after
		# detection in my current gameplay implementation.
		malware.detect()

		detected_count += 1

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

	if detected_count > 0:
		print("===================================")
		print("IDS DETECTION COMPLETE")
		print("===================================")
		print("Malware Detected: ", detected_count)


# ============================================================
# FIND DETECTION TARGETS
# ============================================================

func _collect_detection_targets(
	node: Node,
	target_list: Array[Node]
) -> void:

	if not is_instance_valid(node):
		return

	# I inspect the current node itself when it provides
	# the detection functions used by my Trojan.
	if node != self:
		if node is Node3D:
			if node.has_method("detect"):
				if node.has_method("is_detected"):
					target_list.append(node)

	# I continue searching through the complete level.
	for child in node.get_children():

		if child == self:
			continue

		_collect_detection_targets(
			child,
			target_list
		)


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
	# I keep this function for compatibility with other
	# systems that may request IDS detection information.
	#
	# Detection itself remains permanent after the Trojan
	# has been detected.
	return 0.0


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
