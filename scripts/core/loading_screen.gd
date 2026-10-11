extends Control


# ============================================================
# CYBERSHIELD - LOADING SCREEN
# ============================================================
#
# I use this screen to show the player that the selected level
# is being prepared instead of making the game appear frozen.
#
# I use Godot's threaded ResourceLoader to load the level while
# the loading screen remains visible.
# ============================================================


# ============================================================
# UI REFERENCES
# ============================================================

@onready var title_label: Label = $MainContainer/LoadingContainer/TitleLabel
@onready var loading_label: Label = $MainContainer/LoadingContainer/LoadingLabel
@onready var progress_bar: ProgressBar = $MainContainer/LoadingContainer/ProgressBar
@onready var status_label: Label = $MainContainer/LoadingContainer/StatusLabel


# ============================================================
# LOADING DATA
# ============================================================

var target_scene_path: String = ""

var loading_started: bool = false
var scene_loaded: bool = false


# ============================================================
# READY
# ============================================================

func _ready() -> void:
	print("===================================")
	print("CYBERSHIELD LOADING SCREEN STARTED")
	print("===================================")

	title_label.text = "CYBERSHIELD"
	loading_label.text = "LOADING..."
	status_label.text = "Preparing Level..."

	progress_bar.min_value = 0.0
	progress_bar.max_value = 100.0
	progress_bar.value = 0.0

	target_scene_path = LoadingManager.get_target_scene_path()

	print("Target Scene: ", target_scene_path)

	if target_scene_path.is_empty():
		print("ERROR: No target level was provided.")
		status_label.text = "Loading Error"
		return

	start_loading(target_scene_path)


# ============================================================
# START LOADING
# ============================================================

func start_loading(scene_path: String) -> void:
	if loading_started:
		return

	if scene_path.is_empty():
		print("ERROR: Loading scene path is empty.")
		status_label.text = "Loading Error"
		return

	target_scene_path = scene_path
	loading_started = true

	print("===================================")
	print("RESOURCE LOADING STARTED")
	print("===================================")
	print("Target Scene: ", target_scene_path)

	status_label.text = "Preparing Level..."

	var result := ResourceLoader.load_threaded_request(
		target_scene_path
	)

	if result != OK:
		print("===================================")
		print("RESOURCE LOADING REQUEST FAILED")
		print("===================================")
		print("Error Code: ", result)

		status_label.text = "Unable to load level."
		loading_started = false

		return

	print("ResourceLoader: REQUEST STARTED")


# ============================================================
# PROCESS
# ============================================================

func _process(_delta: float) -> void:
	if not loading_started:
		return

	if scene_loaded:
		return

	var progress: Array = []

	var status := ResourceLoader.load_threaded_get_status(
		target_scene_path,
		progress
	)

	if progress.size() > 0:
		var percentage := float(progress[0]) * 100.0

		progress_bar.value = percentage

		status_label.text = (
			"Loading Level... "
			+ str(int(percentage))
			+ "%"
		)

	match status:

		ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			loading_label.text = "LOADING..."

		ResourceLoader.THREAD_LOAD_LOADED:
			progress_bar.value = 100.0

			loading_label.text = "LOADING COMPLETE"
			status_label.text = "Starting Level..."

			scene_loaded = true

			print("===================================")
			print("LEVEL RESOURCE LOADED")
			print("===================================")
			print("Target Scene: ", target_scene_path)

			_change_to_loaded_scene()

		ResourceLoader.THREAD_LOAD_FAILED:
			print("===================================")
			print("LEVEL LOADING FAILED")
			print("===================================")

			loading_label.text = "LOADING FAILED"
			status_label.text = "Unable to load level."

			loading_started = false


# ============================================================
# CHANGE TO LOADED SCENE
# ============================================================

func _change_to_loaded_scene() -> void:
	var packed_scene := ResourceLoader.load_threaded_get(
		target_scene_path
	)

	if packed_scene == null:
		print("===================================")
		print("ERROR: LOADED SCENE IS NULL")
		print("===================================")

		loading_label.text = "LOADING FAILED"
		status_label.text = "Level resource is unavailable."

		scene_loaded = false
		loading_started = false

		return

	print("===================================")
	print("STARTING LEVEL")
	print("===================================")
	print("Scene: ", target_scene_path)

	get_tree().change_scene_to_packed(
		packed_scene
	)
