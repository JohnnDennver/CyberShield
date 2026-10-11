extends Node

# ============================================================
# CYBERSHIELD - GAME PROGRESS
# ============================================================
#
# I use this global system to remember which levels
# the player has unlocked.
#
# Level 1 is available from the beginning.
# Completing a level unlocks the next level.
# ============================================================


# ============================================================
# LEVEL PROGRESS
# ============================================================

var highest_unlocked_level: int = 1


# ============================================================
# READY
# ============================================================

func _ready() -> void:
	print("===================================")
	print("CYBERSHIELD GAME PROGRESS STARTED")
	print("===================================")
	print("Highest Unlocked Level: ", highest_unlocked_level)


# ============================================================
# UNLOCK LEVEL
# ============================================================

func unlock_level(level_number: int) -> void:
	if level_number <= highest_unlocked_level:
		return

	if level_number > 3:
		level_number = 3

	highest_unlocked_level = level_number

	print("===================================")
	print("LEVEL UNLOCKED")
	print("===================================")
	print("Level: ", level_number)
	print("Highest Unlocked Level: ", highest_unlocked_level)


# ============================================================
# COMPLETE LEVEL
# ============================================================

func complete_level(level_number: int) -> void:
	var next_level: int = level_number + 1

	if next_level <= 3:
		unlock_level(next_level)

	print("===================================")
	print("LEVEL COMPLETED")
	print("===================================")
	print("Completed Level: ", level_number)
	print("Highest Unlocked Level: ", highest_unlocked_level)


# ============================================================
# CHECK LEVEL
# ============================================================

func is_level_unlocked(level_number: int) -> bool:
	return level_number <= highest_unlocked_level


# ============================================================
# GET HIGHEST UNLOCKED LEVEL
# ============================================================

func get_highest_unlocked_level() -> int:
	return highest_unlocked_level
