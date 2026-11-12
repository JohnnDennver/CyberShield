extends Node3D

# ============================================================
# CYBERSHIELD - LEVEL GAME STATE
# ============================================================
#
# I use this system to control the result of the current level.
#
# It handles:
#   - CPU destruction
#   - Defeat
#   - Completion of all five waves
#   - Victory
#   - Result screen display
#   - Hiding the gameplay HUD after the level ends
#   - Stopping the WaveManager
#   - Pausing the game after a result
# ============================================================


@export_category("Result UI")
@export var victory_ui: Control
@export var defeat_ui: Control

@export_group("Master Gameplay Configuration")
@export var gameplay_config: GameplayValueProfile = preload(
	"res://scenes/other/default_gameplay_values.tres"
)


var game_over: bool = false
var victory: bool = false


func get_gameplay_config() -> GameplayValueProfile:
	return gameplay_config


func _ready() -> void:
	print("===================================")
	print("CYBERSHIELD LEVEL GAME STATE STARTED")
	print("===================================")

	# I keep both result screens hidden while I am
	# still playing the level.
	if is_instance_valid(victory_ui):
		victory_ui.visible = false
		print("Victory UI: ASSIGNED")
	else:
		print("Victory UI: NOT ASSIGNED")

	if is_instance_valid(defeat_ui):
		defeat_ui.visible = false
		print("Defeat UI: ASSIGNED")
	else:
		print("Defeat UI: NOT ASSIGNED")


	# I find the CPU used by the current level.
	var cpu := _get_level_cpu()

	if is_instance_valid(cpu):
		if cpu.has_signal("cpu_destroyed"):
			cpu.cpu_destroyed.connect(
				_on_cpu_destroyed
			)

			print("CPU Destruction Signal: CONNECTED")
		else:
			print(
				"ERROR: CPU does not have "
				+ "cpu_destroyed signal."
			)
	else:
		print("CPU: NOT FOUND")


	# I connect to the WaveManager so I know when
	# all five waves have been completed.
	var wave_manager := get_tree().current_scene.get_node_or_null(
		"WaveManager"
	)

	if is_instance_valid(wave_manager):
		if wave_manager.has_signal("all_waves_completed"):
			wave_manager.all_waves_completed.connect(
				_on_all_waves_completed
			)

			print(
				"Wave Completion Signal: CONNECTED"
			)
		else:
			print(
				"ERROR: WaveManager does not have "
				+ "all_waves_completed signal."
			)
	else:
		print("WaveManager: NOT FOUND")


	print("===================================")
	print("LEVEL GAME STATE READY")
	print("===================================")


# ============================================================
# DEFEAT
# ============================================================

func _on_cpu_destroyed() -> void:
	if game_over or victory:
		return

	game_over = true

	print("===================================")
	print("DEFEAT")
	print("===================================")
	print("CPU HAS BEEN DESTROYED")
	print("PLAYER LOST THE LEVEL")

	# I stop all future malware spawning after the CPU
	# has been destroyed.
	_stop_wave_manager()

	# I hide the gameplay HUD so only the Defeat UI
	# remains visible after I lose the level.
	_hide_gameplay_hud()

	if is_instance_valid(defeat_ui):
		if defeat_ui.has_method("show_defeat"):
			defeat_ui.call("show_defeat")
		else:
			defeat_ui.visible = true

		print("DEFEAT UI SHOWN")
	else:
		print(
			"ERROR: Defeat UI is not assigned."
		)

	get_tree().paused = true

	print("GAME PAUSED")


# ============================================================
# VICTORY
# ============================================================

func _on_all_waves_completed() -> void:
	if game_over or victory:
		return

	# I verify that the CPU survived before allowing
	# me to win the level.
	var cpu := _get_level_cpu()
	if not is_instance_valid(cpu):
		print("VICTORY CANCELLED - CPU NOT FOUND")
		return

	var destroyed: Variant = cpu.get("is_destroyed")
	if typeof(destroyed) != TYPE_BOOL:
		print("VICTORY CANCELLED - CPU DESTRUCTION STATE NOT FOUND")
		return
	if destroyed:
		print("VICTORY CANCELLED - CPU IS DESTROYED")
		return

	victory = true

	print("===================================")
	print("VICTORY")
	print("===================================")
	print("ALL FIVE WAVES COMPLETED")
	print("CPU SURVIVED")
	print("PLAYER WON THE LEVEL")

	_stop_wave_manager()

	# I hide the gameplay HUD so only the Victory UI
	# remains visible after I complete the level.
	_hide_gameplay_hud()

	if is_instance_valid(victory_ui):
		# I use the Victory UI function only after I have
		# actually completed all five waves.
		if victory_ui.has_method("show_victory"):
			victory_ui.show_victory()
		else:
			victory_ui.visible = true
			print("VICTORY UI SHOWN")
	else:
		print(
			"ERROR: Victory UI is not assigned."
		)

	get_tree().paused = true

	print("GAME PAUSED")


# ============================================================
# HIDE GAMEPLAY HUD
# ============================================================

func _hide_gameplay_hud() -> void:
	# I hide the normal gameplay HUD when my level ends.
	#
	# This leaves only the Victory or Defeat interface
	# visible to me.

	var tower_hud := get_tree().current_scene.get_node_or_null(
		"TowerHUD"
	)

	if is_instance_valid(tower_hud):
		tower_hud.visible = false
		print("GAMEPLAY HUD HIDDEN")
	else:
		print("TowerHUD: NOT FOUND")


# ============================================================
# STOP WAVE MANAGER
# ============================================================

func _stop_wave_manager() -> void:
	var wave_manager := get_tree().current_scene.get_node_or_null(
		"WaveManager"
	)

	if not is_instance_valid(wave_manager):
		print("WaveManager: NOT FOUND")
		return

	if wave_manager.has_method("stop_waves"):
		wave_manager.stop_waves()

		print("WAVE MANAGER STOPPED")
	else:
		wave_manager.set_process(false)

		print(
			"WAVE MANAGER PROCESS STOPPED"
		)


func _get_level_cpu() -> Node:
	var current_scene := get_tree().current_scene
	if not is_instance_valid(current_scene):
		return null

	var cpu := current_scene.get_node_or_null("CPUModel")
	if not is_instance_valid(cpu):
		cpu = current_scene.get_node_or_null("CPU")
	return cpu


# ============================================================
# GAME STATE CHECKS
# ============================================================

func is_game_over() -> bool:
	return game_over


func is_victory() -> bool:
	return victory
