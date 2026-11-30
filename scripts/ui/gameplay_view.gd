## Presents the shared 3D level world inside the fixed gameplay display rectangle.
extends Control
class_name GameplayView

@onready var viewport_container: SubViewportContainer = (
	get_node_or_null("Panel/ViewportContainer") as SubViewportContainer
)
@onready var display_panel: Panel = get_node_or_null("Panel") as Panel
@onready var sub_viewport: SubViewport = (
	get_node_or_null("Panel/ViewportContainer/SubViewport") as SubViewport
)

## Render layers included in the gameplay SubViewport's display camera.
@export_flags_3d_render var gameplay_world_cull_mask: int = 0xFFFFF

var display_camera: Camera3D
var display_panel_style: StyleBoxFlat
var integrity_border_tween: Tween
var integrity_status_color: Color = Color(0.0, 0.53, 1.0, 1.0)
var integrity_pulse_state: int = 0

const INTEGRITY_PULSE_BRIGHTNESS: float = 0.35
const INTEGRITY_ORANGE_PULSE_HALF_PERIOD: float = 0.55
const INTEGRITY_RED_PULSE_HALF_PERIOD: float = 0.28


func _ready() -> void:
	_setup_integrity_border()
	if not is_instance_valid(sub_viewport):
		push_error(
			"GameplayView needs Panel/ViewportContainer/SubViewport."
		)
		return

	# Share the active level's 3D world so towers, malware, lights,
	# environment, and physics stay in their existing scene hierarchy.
	sub_viewport.world_3d = get_viewport().get_world_3d()
	_sync_camera()


func _process(_delta: float) -> void:
	_sync_camera()


## Updates the display border color and pulse based on CPU integrity.
func update_cpu_integrity_state(integrity_ratio: float, status_color: Color) -> void:
	if not is_instance_valid(display_panel_style):
		return

	var clamped_ratio := clampf(integrity_ratio, 0.0, 1.0)
	integrity_status_color = status_color
	var pulse_state := 0
	var shadow_size := 0
	var shadow_alpha := 0.0
	var pulse_half_period := INTEGRITY_ORANGE_PULSE_HALF_PERIOD
	if clamped_ratio <= 0.25:
		pulse_state = 2
		shadow_size = 28
		shadow_alpha = 0.95
		pulse_half_period = INTEGRITY_RED_PULSE_HALF_PERIOD
	elif clamped_ratio <= 0.5:
		pulse_state = 1
		shadow_size = 20
		shadow_alpha = 0.8
	display_panel_style.shadow_size = shadow_size
	display_panel_style.shadow_color = Color(
		status_color.r,
		status_color.g,
		status_color.b,
		shadow_alpha
	)

	if pulse_state != integrity_pulse_state:
		integrity_pulse_state = pulse_state
		if pulse_state == 0:
			_stop_integrity_border_pulse()
		else:
			_start_integrity_border_pulse(pulse_half_period)
	if pulse_state == 0:
		display_panel_style.border_color = integrity_status_color


func _setup_integrity_border() -> void:
	if not is_instance_valid(display_panel):
		return

	var source_style: StyleBox = display_panel.get_theme_stylebox("panel")
	if source_style is StyleBoxFlat:
		display_panel_style = (source_style as StyleBoxFlat).duplicate() as StyleBoxFlat
		display_panel.add_theme_stylebox_override("panel", display_panel_style)


func _start_integrity_border_pulse(half_period: float) -> void:
	if not is_instance_valid(display_panel_style):
		return
	if is_instance_valid(integrity_border_tween):
		integrity_border_tween.kill()

	display_panel_style.border_color = integrity_status_color
	integrity_border_tween = create_tween()
	integrity_border_tween.set_loops()
	integrity_border_tween.tween_property(
		display_panel_style,
		"border_color",
		integrity_status_color.lightened(INTEGRITY_PULSE_BRIGHTNESS),
		half_period
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	integrity_border_tween.tween_property(
		display_panel_style,
		"border_color",
		integrity_status_color,
		half_period
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _stop_integrity_border_pulse() -> void:
	if is_instance_valid(integrity_border_tween):
		integrity_border_tween.kill()
	integrity_border_tween = null


## Immediately copies the active level camera transform into the SubViewport camera.
func sync_camera_now() -> void:
	_sync_camera()


func _sync_camera() -> void:
	if not is_instance_valid(sub_viewport):
		return

	var source_camera := get_viewport().get_camera_3d()
	if not is_instance_valid(source_camera):
		return

	if not is_instance_valid(display_camera):
		display_camera = Camera3D.new()
		display_camera.name = "GameplayCamera"
		sub_viewport.add_child(display_camera)
		display_camera.current = true

	display_camera.global_transform = source_camera.global_transform
	display_camera.projection = source_camera.projection
	display_camera.size = source_camera.size
	display_camera.fov = source_camera.fov
	display_camera.keep_aspect = source_camera.keep_aspect
	display_camera.near = source_camera.near
	display_camera.far = source_camera.far
	# The level camera's culling mask is intentionally empty so the
	# main viewport does not draw the 3D world. Keep the gameplay
	# viewport's render layers independent from that source camera.
	display_camera.cull_mask = gameplay_world_cull_mask
	display_camera.h_offset = source_camera.h_offset
	display_camera.v_offset = source_camera.v_offset
	if display_camera.attributes != source_camera.attributes:
		display_camera.attributes = source_camera.attributes
	if display_camera.environment != source_camera.environment:
		display_camera.environment = source_camera.environment
	if not display_camera.current:
		display_camera.make_current()


## Returns whether a main-window point lies within the gameplay display rectangle.
func contains_screen_point(screen_position: Vector2) -> bool:
	return _get_display_rect().has_point(screen_position)


## Converts a main-window screen coordinate into SubViewport coordinates.
func screen_to_viewport_position(screen_position: Vector2) -> Vector2:
	var display_rect := _get_display_rect()
	if display_rect.size.x <= 0.0 or display_rect.size.y <= 0.0:
		return Vector2.ZERO

	var local_position := (screen_position - display_rect.position) / display_rect.size
	var viewport_size := Vector2(sub_viewport.size)
	return Vector2(
		clampf(local_position.x * viewport_size.x, 0.0, viewport_size.x),
		clampf(local_position.y * viewport_size.y, 0.0, viewport_size.y)
	)


## Returns the camera rendering the world into the gameplay SubViewport.
func get_display_camera() -> Camera3D:
	return display_camera


## Returns the gameplay SubViewport's pixel dimensions.
func get_display_viewport_size() -> Vector2:
	if not is_instance_valid(sub_viewport):
		return Vector2.ZERO
	return Vector2(sub_viewport.size)


## Returns the gameplay display's global screen rectangle.
func get_display_rect() -> Rect2:
	return _get_display_rect()


func _get_display_rect() -> Rect2:
	if not is_instance_valid(viewport_container):
		return Rect2()
	return viewport_container.get_global_rect()
