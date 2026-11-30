## Runs wave timers and malware spawn schedules across the level's configured paths.
## The next wave waits until spawning has stopped and no malware remain active.
## Wave pacing and balance come from the level's [GameplayValueProfile].
extends Node


# ============================================================
# SIGNALS
# ============================================================

## Emitted when the current wave begins.
signal wave_started(wave_number: int)
## Emitted before a wave's notification and spawn sequence starts.
signal wave_preview_requested(wave_number: int)
## Emitted after spawning is finished and no active malware remains.
signal wave_finished(wave_number: int)
## Emitted after the level's final wave is cleared.
signal all_waves_completed
## Emitted when the first malware instance of a wave is created.
signal first_malware_spawned(wave_number: int)


# ============================================================
# WAVE SETTINGS
# ============================================================

var total_waves: int = 5
var starting_wave: int = 1
var wave_durations: Array[float] = [
	30.0, 60.0, 90.0, 90.0, 120.0
]
var spawn_start_delay: float = 2.0
var virus_initial_delay: float = 0.0
var virus_spawn_interval: float = 5.0
var worm_group_initial_delay: float = 2.0
var worm_group_interval: float = 10.0
var worm_group_count: int = 5
var worm_spawn_interval: float = 1.0
var trojan_initial_delay: float = 4.0
var trojan_spawn_interval: float = 15.0
var wave_spawn_speed_multiplier: float = 1.0


# ============================================================
# MALWARE REFERENCES
# ============================================================

@export_category("Malware References")

## Paths used as parents for the malware spawned on each route.
@export var malware_paths: Array[Path3D] = []

## Scene instantiated for each Virus spawn.
@export var virus_scene: PackedScene
## Scene instantiated for each Worm spawn.
@export var worm_scene: PackedScene
## Scene instantiated for each Trojan spawn.
@export var trojan_scene: PackedScene


# ============================================================
# MALWARE CLEAR CHECK
# ============================================================

@export_category("Malware Clear Check")

## Seconds between checks for active malware after spawning ends.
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

# I use this flag to report the moment malware spawning is
# actually allowed, after both preparation and READY complete.
var spawning_started: bool = false

# I use this variable to prevent additional waves
# from starting after the level has ended.
var level_finished: bool = false

# I use this variable to determine whether the current
# wave is waiting for remaining malware to clear.
var waiting_for_malware_clear: bool = false

# I use this timer for the preparation delay.
var spawn_delay_remaining: float = 0.0

# I hold malware spawning until the HUD's READY notification
# has finished displaying for the current wave.
var ready_notification_pending: bool = false
var wave_preview_pending: bool = false

# ============================================================
# SPAWN TIMERS
# ============================================================

var virus_timer: float = 0.0
var worm_group_timer: float = 0.0
var trojan_timer: float = 0.0

# I use this variable to prevent overlapping Worm groups.
var worm_group_spawning: bool = false

# I distribute consecutive spawns across the configured routes.
var next_malware_path_index: int = 0
var _malware_intro_shown: Dictionary = {}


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
	_apply_gameplay_values()
	current_wave = starting_wave - 1
	wave_time_remaining = 0.0
	wave_active = false
	spawning_started = false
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
	print("Starting Wave: ", starting_wave)

	print("Wave Durations: ", wave_durations)

	print(
		"Spawn Start Delay: ",
		spawn_start_delay,
		" seconds"
	)

	# I wait until the complete level scene has finished
	# initializing before starting the first wave.
	call_deferred("_start_first_wave")


func _apply_gameplay_values() -> void:
	var values := GameplayValueProfile.for_node(self)
	if not is_instance_valid(values):
		return
	total_waves = values.total_waves
	starting_wave = clampi(values.starting_wave, 1, maxi(total_waves, 1))
	wave_durations = values.wave_durations
	spawn_start_delay = values.spawn_start_delay
	virus_initial_delay = values.virus_initial_delay
	virus_spawn_interval = values.virus_spawn_interval
	worm_group_initial_delay = values.worm_group_initial_delay
	worm_group_interval = values.worm_group_interval
	worm_group_count = values.worm_group_count
	worm_spawn_interval = values.worm_spawn_interval
	trojan_initial_delay = values.trojan_initial_delay
	trojan_spawn_interval = values.trojan_spawn_interval
	wave_spawn_speed_multiplier = values.wave_spawn_speed_multiplier


# ============================================================
# START FIRST WAVE
# ============================================================

func _start_first_wave() -> void:
	if level_finished:
		return

	if current_wave != starting_wave - 1:
		return

	if wave_active:
		return

	if waiting_for_malware_clear:
		return

	if wave_preview_pending:
		return

	print("STARTING INITIAL WAVE")

	_request_wave_preview()


# ============================================================
# PROCESS
# ============================================================

func _process(delta: float) -> void:

	if level_finished:
		return


	# --------------------------------------------------------
	# INITIAL-WAVE FAILSAFE
	# --------------------------------------------------------

	# I make sure the configured starting wave still starts
	# if the deferred call was delayed for any reason.
	if (
		current_wave == starting_wave - 1
		and not wave_active
		and not waiting_for_malware_clear
		and not wave_preview_pending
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
	# The preparation timer starts when the wave starts and may
	# elapse while READY is displayed. The READY gate below still
	# prevents the wave timer and malware spawning from starting
	# until the notification has disappeared.

	if spawn_delay_remaining > 0.0:

		spawn_delay_remaining -= delta

		spawn_delay_remaining = max(
			spawn_delay_remaining,
			0.0
		)

		if spawn_delay_remaining > 0.0:
			return

	# READY is the only notification that delays wave timing/spawning.
	if ready_notification_pending:
		return

	if not spawning_started:
		spawning_started = true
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

## Initializes the next wave and starts its configured spawn schedule.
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
	wave_preview_pending = false

	wave_active = true
	spawning_started = false
	waiting_for_malware_clear = false

	# I select the duration from the current game mode.
	wave_time_remaining = _get_wave_duration()

	# I give myself time to prepare before malware spawns.
	# The pre-wave preview and READY sequence has completed before
	# this method is called, so the active wave can begin immediately.
	spawn_delay_remaining = 0.0
	ready_notification_pending = false

	# I reset spawn timers for the new wave.
	virus_timer = virus_initial_delay
	worm_group_timer = worm_group_initial_delay
	trojan_timer = trojan_initial_delay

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

	print(
		"Duration: ",
		wave_time_remaining,
		" seconds"
	)

	wave_started.emit(
		current_wave
	)


func _request_wave_preview() -> void:
	if level_finished or wave_active or wave_preview_pending:
		return
	if current_wave >= total_waves:
		_complete_all_waves()
		return
	wave_preview_pending = true
	var next_wave := current_wave + 1
	if wave_preview_requested.get_connections().is_empty():
		start_next_wave()
		return
	wave_preview_requested.emit(next_wave)


## Starts [param wave_number] only after its preview sequence has completed.
func begin_wave_after_preview(wave_number: int) -> void:
	if not wave_preview_pending or level_finished:
		return
	if wave_number != current_wave + 1:
		return
	start_next_wave()


## Clears the pending-ready state after the HUD has finished its ready notice.
func confirm_ready_notification_closed() -> void:
	if not ready_notification_pending:
		return
	ready_notification_pending = false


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


	# I wait until both the current worm group has finished
	# spawning and all spawned malware have been cleared.
	if worm_group_spawning or remaining_malware > 0:
		return


	# I allow the next wave to begin.
	waiting_for_malware_clear = false

	print(
		"WAVE ",
		current_wave,
		" CLEARED"
	)

	if current_wave < total_waves:

		_request_wave_preview()

	else:

		_complete_all_waves()


# ============================================================
# COUNT ACTIVE MALWARE
# ============================================================

func _get_active_malware_count() -> int:
	var active_count: int = 0

	for path in _get_malware_paths():
		for child in path.get_children():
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

## Stops future wave progression and malware spawning.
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
				maxf(worm_spawn_interval, 0.01),
				false
			).timeout

	worm_group_spawning = false

	print("WORM GROUP COMPLETE")

	# The wave timer may have ended while I was waiting
	# between worms. Recheck now that no more are pending.
	if waiting_for_malware_clear:
		_check_remaining_malware()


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

	var spawn_path := _get_next_malware_path()
	if not is_instance_valid(spawn_path):
		print("ERROR: Malware Path is not assigned.")
		return

	var virus := virus_scene.instantiate()

	if virus == null:
		print("ERROR: Virus could not be instantiated.")
		return

	spawn_path.add_child(virus)
	_notify_first_malware_spawn("virus", 1)

	if virus is PathFollow3D:
		virus.progress = 0.0

	if virus.has_method("set_target_cpu"):
		virus.set_target_cpu(
			_get_cpu_for_path(spawn_path)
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

	var spawn_path := _get_next_malware_path()
	if not is_instance_valid(spawn_path):
		print("ERROR: Malware Path is not assigned.")
		return

	var worm := worm_scene.instantiate()

	if worm == null:
		print("ERROR: Worm could not be instantiated.")
		return

	spawn_path.add_child(worm)
	_notify_first_malware_spawn("worm", 2)

	if worm is PathFollow3D:
		worm.progress = 0.0

	if worm.has_method("set_target_cpu"):
		worm.set_target_cpu(
			_get_cpu_for_path(spawn_path)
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

	var spawn_path := _get_next_malware_path()
	if not is_instance_valid(spawn_path):
		print("ERROR: Malware Path is not assigned.")
		return

	var trojan := trojan_scene.instantiate()

	if trojan == null:
		print("ERROR: Trojan could not be instantiated.")
		return

	spawn_path.add_child(trojan)
	_notify_first_malware_spawn("trojan", 3)

	if trojan is PathFollow3D:
		trojan.progress = 0.0

	if trojan.has_method("set_target_cpu"):
		trojan.set_target_cpu(
			_get_cpu_for_path(spawn_path)
		)

	print(
		"Trojan Spawned | Wave ",
		current_wave
	)


func _notify_first_malware_spawn(malware_type: String, introduction_wave: int) -> void:
	if current_wave != introduction_wave or _malware_intro_shown.has(malware_type):
		return
	_malware_intro_shown[malware_type] = true
	first_malware_spawned.emit(introduction_wave)


# ============================================================
# CPU
# ============================================================

func _get_malware_paths() -> Array[Path3D]:
	var valid_paths: Array[Path3D] = []
	for path in malware_paths:
		if is_instance_valid(path) and not valid_paths.has(path):
			valid_paths.append(path)

	return valid_paths


func _get_next_malware_path() -> Path3D:
	var paths := _get_malware_paths()
	if paths.is_empty():
		return null

	var path := paths[next_malware_path_index % paths.size()]
	next_malware_path_index = (
		(next_malware_path_index + 1) % paths.size()
	)
	return path


func _get_cpu_for_path(path: Path3D) -> Node3D:
	# Each configured path exports its intended CPU reference.
	var path_cpu := path.get("cpu") as Node3D
	if is_instance_valid(path_cpu):
		return path_cpu

	return _get_cpu()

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

## Returns whether [param malware_type] is scheduled for the selected/current wave.
func is_malware_type_available(
	malware_type: String,
	wave_number: int = -1
) -> bool:
	var checked_wave := current_wave if wave_number < 1 else wave_number
	match malware_type.to_lower():
		"virus":
			return checked_wave >= 1
		"worm", "worms":
			return checked_wave >= 2
		"trojan":
			return checked_wave >= 3
		_:
			return false


func _wave_has_virus() -> bool:
	return is_malware_type_available("virus")


func _wave_has_worm() -> bool:
	return is_malware_type_available("worm")


func _wave_has_trojan() -> bool:
	return is_malware_type_available("trojan")


# ============================================================
# WAVE DURATION
# ============================================================

func _get_wave_duration() -> float:
	if wave_durations.is_empty():
		return 120.0
	var duration_index := clampi(current_wave - 1, 0, wave_durations.size() - 1)
	return maxf(wave_durations[duration_index], 1.0)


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
