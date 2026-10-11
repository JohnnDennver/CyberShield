extends Node


# ============================================================
# CYBERSHIELD - WAVE MANAGER
# ============================================================
#
# I use this system to control the five malware waves.
#
# The level follows this gameplay flow:
#
#   Level Start
#       ↓
#   Wave Start
#       ↓
#   Preparation Delay
#       ↓
#   Spawn Malware
#       ↓
#   Player Places Towers
#       ↓
#   Towers Attack Malware
#       ↓
#   Wave Timer Finishes
#       ↓
#   Remaining Malware Cleared
#       ↓
#   Next Wave
#       ↓
#   All Five Waves Completed
#       ↓
#   Level Complete
#
# I do not start the next wave while malware from the
# previous wave are still active.
#
# FINAL MODE
#   - Each wave uses wave_duration.
#
# DEVELOPMENT MODE
#   - Each wave uses development_wave_duration.
#   - I use the Inspector to adjust the presentation speed.
#
# Development Mode changes the pacing only.
# It does not skip waves, victory conditions, defeat conditions,
# malware types, tower mechanics, or level progression.
# ============================================================


# ============================================================
# SIGNALS
# ============================================================

signal wave_started(wave_number: int)
signal wave_finished(wave_number: int)
signal all_waves_completed


# ============================================================
# WAVE SETTINGS
# ============================================================

@export_category("Wave Settings")

# I use this value to define how many waves I must
# survive to complete the level.
@export var total_waves: int = 5

# I use this value for normal gameplay.
@export var wave_duration: float = 120.0


# ============================================================
# DEVELOPMENT / PRESENTATION MODE
# ============================================================

@export_category("Development / Presentation Mode")

# I use this switch to choose between normal gameplay
# and the faster presentation version.
#
# OFF = normal wave duration
# ON  = development wave duration
@export var development_mode: bool = false

# I use this value for a faster presentation run.
# I can change it directly from the Inspector.
@export var development_wave_duration: float = 30.0


# ============================================================
# WAVE PREPARATION
# ============================================================

@export_category("Wave Preparation")

# I use this delay before malware starts spawning.
@export var spawn_start_delay: float = 3.0


# ============================================================
# SPAWN SETTINGS
# ============================================================

@export_category("Spawn Settings")

# I use this interval to control Virus spawning.
@export var virus_spawn_interval: float = 3.0

# I use this interval to control how often a Worm group begins.
@export var worm_group_interval: float = 6.0

# I use this value to define how many Worms appear
# in one Worm group.
@export var worm_group_count: int = 5

# I use this interval between Worms in the same group.
@export var worm_spawn_interval: float = 0.5

# I use this interval to control Trojan spawning.
@export var trojan_spawn_interval: float = 8.0


# ============================================================
# DIFFICULTY
# ============================================================

@export_category("Difficulty")

# I use this multiplier to increase malware spawn pressure
# as the waves become more difficult.
@export var wave_spawn_speed_multiplier: float = 0.90


# ============================================================
# MALWARE REFERENCES
# ============================================================

@export_category("Malware References")

# I use this path as the parent for spawned malware.
@export var malware_path: Node3D

# I use these scenes to create the three malware types.
@export var virus_scene: PackedScene
@export var worm_scene: PackedScene
@export var trojan_scene: PackedScene


# ============================================================
# MALWARE CLEAR CHECK
# ============================================================

@export_category("Malware Clear Check")

# I use this interval so I do not repeatedly check the
# remaining malware every frame.
@export var malware_clear_check_interval: float = 0.25


# ============================================================
# GAME STATE
# ============================================================

# I use this variable to track the current wave.
var current_wave: int = 0

# I use this variable to track the remaining time
# in the current wave.
var wave_time_remaining: float = 0.0

# I use this variable to determine whether a wave
# is currently active.
var wave_active: bool = false

# I use this variable to prevent additional waves
# from starting after the level has ended.
var level_finished: bool = false

# I use this variable to determine whether the current
# wave is waiting for remaining malware to clear.
var waiting_for_malware_clear: bool = false

# I use this timer for the preparation delay.
var spawn_delay_remaining: float = 0.0


# ============================================================
# SPAWN TIMERS
# ============================================================

var virus_timer: float = 0.0
var worm_group_timer: float = 0.0
var trojan_timer: float = 0.0

# I use this variable to prevent overlapping Worm groups.
var worm_group_spawning: bool = false


# ============================================================
# MALWARE CLEAR STATE
# ============================================================

# I use this timer to control cleanup checks.
var malware_clear_check_timer: float = 0.0

# I remember the previous reported malware count so
# I do not flood the console with repeated messages.
var last_reported_malware_count: int = -1


# ============================================================
# READY
# ============================================================

func _ready() -> void:
	current_wave = 0
	wave_time_remaining = 0.0
	wave_active = false
	level_finished = false
	waiting_for_malware_clear = false
	spawn_delay_remaining = 0.0
	worm_group_spawning = false

	malware_clear_check_timer = 0.0
	last_reported_malware_count = -1

	print("===================================")
	print("CYBERSHIELD WAVE MANAGER STARTED")
	print("===================================")
	print("Total Waves: ", total_waves)

	if development_mode:
		print("GAME MODE: DEVELOPMENT / PRESENTATION")
		print(
			"Wave Duration: ",
			development_wave_duration
		)
	else:
		print("GAME MODE: FINAL")
		print(
			"Wave Duration: ",
			wave_duration
		)

	print(
		"Spawn Start Delay: ",
		spawn_start_delay,
		" seconds"
	)

	# I wait until the complete level scene has finished
	# initializing before starting the first wave.
	call_deferred("_start_first_wave")


# ============================================================
# START FIRST WAVE
# ============================================================

func _start_first_wave() -> void:
	if level_finished:
		return

	if current_wave > 0:
		return

	if wave_active:
		return

	if waiting_for_malware_clear:
		return

	print("STARTING FIRST WAVE")

	start_next_wave()


# ============================================================
# PROCESS
# ============================================================

func _process(delta: float) -> void:

	if level_finished:
		return


	# --------------------------------------------------------
	# FIRST-WAVE FAILSAFE
	# --------------------------------------------------------

	# I make sure Wave 1 still starts if the deferred call
	# was delayed for any reason.
	if (
		current_wave == 0
		and not wave_active
		and not waiting_for_malware_clear
	):
		_start_first_wave()
		return


	# --------------------------------------------------------
	# MALWARE CLEAR PHASE
	# --------------------------------------------------------

	if waiting_for_malware_clear:

		malware_clear_check_timer -= delta

		if malware_clear_check_timer <= 0.0:

			malware_clear_check_timer = max(
				malware_clear_check_interval,
				0.05
			)

			_check_remaining_malware()

		return


	# --------------------------------------------------------
	# WAVE ACTIVE CHECK
	# --------------------------------------------------------

	if not wave_active:
		return


	# --------------------------------------------------------
	# PREPARATION DELAY
	# --------------------------------------------------------

	if spawn_delay_remaining > 0.0:

		spawn_delay_remaining -= delta

		spawn_delay_remaining = max(
			spawn_delay_remaining,
			0.0
		)

		if spawn_delay_remaining > 0.0:
			return

		print(
			"WAVE ",
			current_wave,
			" SPAWNING STARTED"
		)


	# --------------------------------------------------------
	# WAVE TIMER
	# --------------------------------------------------------

	wave_time_remaining -= delta

	wave_time_remaining = max(
		wave_time_remaining,
		0.0
	)


	# --------------------------------------------------------
	# SPAWNING
	# --------------------------------------------------------

	_update_spawn_timers(delta)


	# --------------------------------------------------------
	# WAVE COMPLETE
	# --------------------------------------------------------

	if wave_time_remaining <= 0.0:
		_finish_current_wave()


# ============================================================
# SPAWN TIMERS
# ============================================================

func _update_spawn_timers(delta: float) -> void:

	if level_finished:
		return

	if not wave_active:
		return

	if waiting_for_malware_clear:
		return

	virus_timer -= delta
	worm_group_timer -= delta
	trojan_timer -= delta


	# --------------------------------------------------------
	# Virus
	# --------------------------------------------------------

	if virus_timer <= 0.0:

		if _wave_has_virus():
			_spawn_virus()

		virus_timer = _get_adjusted_interval(
			virus_spawn_interval
		)


	# --------------------------------------------------------
	# Worm
	# --------------------------------------------------------

	if worm_group_timer <= 0.0:

		if _wave_has_worm():

			if not worm_group_spawning:
				_start_worm_group()

		worm_group_timer = _get_adjusted_interval(
			worm_group_interval
		)


	# --------------------------------------------------------
	# Trojan
	# --------------------------------------------------------

	if trojan_timer <= 0.0:

		if _wave_has_trojan():
			_spawn_trojan()

		trojan_timer = _get_adjusted_interval(
			trojan_spawn_interval
		)


# ============================================================
# START NEXT WAVE
# ============================================================

func start_next_wave() -> void:

	if level_finished:
		return

	if wave_active:
		return

	if waiting_for_malware_clear:
		return


	# I complete the level only after the final wave
	# has already been cleared.
	if current_wave >= total_waves:

		_complete_all_waves()

		return


	current_wave += 1

	wave_active = true
	waiting_for_malware_clear = false

	# I select the duration from the current game mode.
	wave_time_remaining = _get_wave_duration()

	# I give myself time to prepare before malware spawns.
	spawn_delay_remaining = max(
		spawn_start_delay,
		0.0
	)

	# I reset spawn timers for the new wave.
	virus_timer = 0.0
	worm_group_timer = 2.0
	trojan_timer = 4.0

	worm_group_spawning = false

	# I reset the cleanup tracking for the new wave.
	malware_clear_check_timer = 0.0
	last_reported_malware_count = -1

	print("===================================")
	print("WAVE STARTED")
	print("===================================")
	print(
		"Wave: ",
		current_wave,
		" / ",
		total_waves
	)

	if development_mode:
		print("Mode: DEVELOPMENT / PRESENTATION")
	else:
		print("Mode: FINAL")

	print(
		"Duration: ",
		wave_time_remaining,
		" seconds"
	)

	wave_started.emit(
		current_wave
	)


# ============================================================
# FINISH CURRENT WAVE
# ============================================================

func _finish_current_wave() -> void:

	if level_finished:
		return

	if not wave_active:
		return

	# I stop new malware from spawning.
	wave_active = false

	# I wait for all malware already spawned by the wave.
	waiting_for_malware_clear = true

	malware_clear_check_timer = 0.0
	last_reported_malware_count = -1

	print("===================================")
	print("WAVE TIMER COMPLETE")
	print("===================================")
	print(
		"Wave: ",
		current_wave
	)
	print("No More Malware Will Spawn")

	wave_finished.emit(
		current_wave
	)

	_check_remaining_malware()


# ============================================================
# CHECK REMAINING MALWARE
# ============================================================

func _check_remaining_malware() -> void:

	if level_finished:
		return

	if not waiting_for_malware_clear:
		return

	var remaining_malware: int = (
		_get_active_malware_count()
	)


	# I only report the count when it changes.
	if (
		remaining_malware
		!= last_reported_malware_count
	):

		last_reported_malware_count = (
			remaining_malware
		)

		print(
			"WAVE ",
			current_wave,
			" | Remaining Malware: ",
			remaining_malware
		)


	# I wait while malware are still active.
	if remaining_malware > 0:
		return


	# I allow the next wave to begin.
	waiting_for_malware_clear = false

	print(
		"WAVE ",
		current_wave,
		" CLEARED"
	)

	if current_wave < total_waves:

		start_next_wave()

	else:

		_complete_all_waves()


# ============================================================
# COUNT ACTIVE MALWARE
# ============================================================

func _get_active_malware_count() -> int:

	if not is_instance_valid(malware_path):
		return 0

	var active_count: int = 0

	for child in malware_path.get_children():

		if not child is BaseMalware:
			continue

		if child.is_dead:
			continue

		active_count += 1

	return active_count


# ============================================================
# COMPLETE ALL WAVES
# ============================================================

func _complete_all_waves() -> void:

	if level_finished:
		return

	if _get_active_malware_count() > 0:

		print(
			"LEVEL COMPLETION WAITING | MALWARE: ",
			_get_active_malware_count()
		)

		return

	level_finished = true
	wave_active = false
	waiting_for_malware_clear = false
	worm_group_spawning = false

	print("===================================")
	print("ALL WAVES COMPLETED")
	print("===================================")
	print(
		"Completed: ",
		current_wave,
		" / ",
		total_waves
	)

	all_waves_completed.emit()


# ============================================================
# STOP WAVES
# ============================================================

func stop_waves() -> void:

	if level_finished:
		return

	level_finished = true
	wave_active = false
	waiting_for_malware_clear = false
	worm_group_spawning = false

	print("WAVE MANAGER STOPPED")


# ============================================================
# WORM GROUP
# ============================================================

func _start_worm_group() -> void:

	if level_finished:
		return

	if not wave_active:
		return

	if waiting_for_malware_clear:
		return

	if worm_group_spawning:
		return

	worm_group_spawning = true

	print(
		"WORM GROUP: ",
		worm_group_count,
		" WORMS"
	)

	for i in range(worm_group_count):

		if level_finished:
			break

		if not wave_active:
			break

		if waiting_for_malware_clear:
			break

		_spawn_worm()

		if i < worm_group_count - 1:

			await get_tree().create_timer(
				max(
					worm_spawn_interval,
					0.01
				)
			).timeout

	worm_group_spawning = false

	print("WORM GROUP COMPLETE")


# ============================================================
# SPAWN VIRUS
# ============================================================

func _spawn_virus() -> void:

	if level_finished:
		return

	if not wave_active:
		return

	if waiting_for_malware_clear:
		return

	if virus_scene == null:
		print("ERROR: Virus Scene is not assigned.")
		return

	if not is_instance_valid(malware_path):
		print("ERROR: Malware Path is not assigned.")
		return

	var virus := virus_scene.instantiate()

	if virus == null:
		print("ERROR: Virus could not be instantiated.")
		return

	malware_path.add_child(virus)

	if virus is PathFollow3D:
		virus.progress = 0.0

	if virus.has_method("set_target_cpu"):
		virus.set_target_cpu(
			_get_cpu()
		)

	print(
		"Virus Spawned | Wave ",
		current_wave
	)


# ============================================================
# SPAWN WORM
# ============================================================

func _spawn_worm() -> void:

	if level_finished:
		return

	if not wave_active:
		return

	if waiting_for_malware_clear:
		return

	if worm_scene == null:
		print("ERROR: Worm Scene is not assigned.")
		return

	if not is_instance_valid(malware_path):
		print("ERROR: Malware Path is not assigned.")
		return

	var worm := worm_scene.instantiate()

	if worm == null:
		print("ERROR: Worm could not be instantiated.")
		return

	malware_path.add_child(worm)

	if worm is PathFollow3D:
		worm.progress = 0.0

	if worm.has_method("set_target_cpu"):
		worm.set_target_cpu(
			_get_cpu()
		)


# ============================================================
# SPAWN TROJAN
# ============================================================

func _spawn_trojan() -> void:

	if level_finished:
		return

	if not wave_active:
		return

	if waiting_for_malware_clear:
		return

	if trojan_scene == null:
		print("ERROR: Trojan Scene is not assigned.")
		return

	if not is_instance_valid(malware_path):
		print("ERROR: Malware Path is not assigned.")
		return

	var trojan := trojan_scene.instantiate()

	if trojan == null:
		print("ERROR: Trojan could not be instantiated.")
		return

	malware_path.add_child(trojan)

	if trojan is PathFollow3D:
		trojan.progress = 0.0

	if trojan.has_method("set_target_cpu"):
		trojan.set_target_cpu(
			_get_cpu()
		)

	print(
		"Trojan Spawned | Wave ",
		current_wave
	)


# ============================================================
# CPU
# ============================================================

func _get_cpu() -> Node3D:

	var cpu_node := get_tree().get_first_node_in_group(
		"cpu"
	)

	if cpu_node is Node3D:
		return cpu_node as Node3D

	var current_scene := get_tree().current_scene

	if is_instance_valid(current_scene):

		var level_cpu := current_scene.get_node_or_null(
			"CPUModel"
		)

		if level_cpu is Node3D:
			return level_cpu as Node3D

		level_cpu = current_scene.get_node_or_null(
			"CPU"
		)

		if level_cpu is Node3D:
			return level_cpu as Node3D

	return null


# ============================================================
# WAVE COMPOSITION
# ============================================================

func _wave_has_virus() -> bool:
	return current_wave >= 1


func _wave_has_worm() -> bool:
	return current_wave >= 2


func _wave_has_trojan() -> bool:
	return current_wave >= 3


# ============================================================
# WAVE DURATION
# ============================================================

func _get_wave_duration() -> float:

	if development_mode:

		return max(
			development_wave_duration,
			1.0
		)

	return max(
		wave_duration,
		1.0
	)


# ============================================================
# SPAWN DIFFICULTY
# ============================================================

func _get_adjusted_interval(
	base_interval: float
) -> float:

	var wave_multiplier: float = pow(
		wave_spawn_speed_multiplier,
		float(
			max(
				current_wave - 1,
				0
			)
		)
	)

	return max(
		base_interval * wave_multiplier,
		0.1
	)


# ============================================================
# WAVE COMPOSITION DISPLAY
# ============================================================

func _print_wave_composition() -> void:

	print("Wave Composition:")

	if _wave_has_virus():
		print("  - Virus")

	if _wave_has_worm():
		print("  - Worm")

	if _wave_has_trojan():
		print("  - Trojan")
