## Handles camera switching, map navigation, zooming, and per-view map clamping.
extends Node3D
class_name CameraNavigation

@export_category("Camera View Settings")
## Map bounds, starting framing, and movement/zoom limits for the angled view.
@export var orthogonal_settings: CameraViewSettings = CameraViewSettings.new()
## Map bounds, starting framing, and movement/zoom limits for the overhead view.
@export var top_view_settings: CameraViewSettings = CameraViewSettings.new()
## Vertical world-space distance moved by one mouse-wheel step in TopView.
@export_range(0.1, 5.0, 0.1) var top_view_wheel_pan_world_step: float = 1.2

var _dragging_middle_mouse := false
var _dragging_left_mouse := false
var _left_drag_candidate := false
var _left_drag_start_position := Vector2.ZERO
var _left_drag_threshold := 6.0
var _zoom_target_size: float = 82.0
var _active_settings: CameraViewSettings
var _last_active_camera: Camera3D
var _zoom_anchor_active := false
var _zoom_anchor_screen_position := Vector2.ZERO
var _zoom_anchor_world_position := Vector3.ZERO


func _ready() -> void:
	var orthogonal_camera := get_node_or_null("Orthogonal") as Camera3D
	if is_instance_valid(orthogonal_camera):
		orthogonal_camera.make_current()
		_apply_view_settings(orthogonal_camera)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_button := event as InputEventMouseButton
		if mouse_button.button_index == MOUSE_BUTTON_LEFT:
			if not mouse_button.pressed:
				if _dragging_left_mouse:
					get_viewport().set_input_as_handled()
				_dragging_left_mouse = false
				_left_drag_candidate = false
				return
			_left_drag_start_position = mouse_button.position
			_left_drag_candidate = (
				_is_camera_input_allowed()
				and _mouse_drag_enabled()
				and _is_inside_gameplay(mouse_button.position)
				and not _is_over_hud_control()
			)
			_dragging_left_mouse = false
			if _left_drag_candidate:
				get_viewport().gui_release_focus()
		if mouse_button.button_index == MOUSE_BUTTON_MIDDLE:
			if not mouse_button.pressed:
				if _dragging_middle_mouse:
					get_viewport().set_input_as_handled()
				_dragging_middle_mouse = false
				return
			if _is_camera_input_allowed() and _mouse_drag_enabled() and _is_inside_gameplay(mouse_button.position) and not _is_over_hud_control():
				_dragging_middle_mouse = true
				get_viewport().set_input_as_handled()
				return

		if mouse_button.pressed and _is_camera_input_allowed() and _is_inside_gameplay(mouse_button.position) and not _is_over_hud_control():
			var active_camera := _get_active_camera()
			if not is_instance_valid(active_camera):
				return
			if active_camera.name == "TopView" and mouse_button.button_index == MOUSE_BUTTON_WHEEL_UP:
				_pan_with_wheel(1.0)
				get_viewport().set_input_as_handled()
			elif active_camera.name == "TopView" and mouse_button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				_pan_with_wheel(-1.0)
				get_viewport().set_input_as_handled()
			elif mouse_button.button_index == MOUSE_BUTTON_WHEEL_UP:
				_request_zoom(1.0, mouse_button.position)
				get_viewport().set_input_as_handled()
			elif mouse_button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				_request_zoom(-1.0, mouse_button.position)
				get_viewport().set_input_as_handled()
		return

	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		if _dragging_middle_mouse or _dragging_left_mouse:
			if not _is_camera_input_allowed() or not _mouse_drag_enabled():
				_dragging_middle_mouse = false
				_dragging_left_mouse = false
				return
			_pan_with_drag(motion.position, motion.relative)
			get_viewport().set_input_as_handled()
			return
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and _left_drag_candidate:
			if not _is_camera_input_allowed() or _is_over_hud_control():
				return
			if motion.position.distance_to(_left_drag_start_position) >= _left_drag_threshold:
				_dragging_left_mouse = true
				_pan_with_drag(motion.position, motion.relative)
				get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if _dragging_middle_mouse and not Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE):
		_dragging_middle_mouse = false
	if _dragging_left_mouse and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_dragging_left_mouse = false
	if not _is_camera_input_allowed():
		_dragging_middle_mouse = false
		_dragging_left_mouse = false
		_left_drag_candidate = false
		return

	var camera := _get_active_camera()
	if not is_instance_valid(camera):
		return

	if camera != _last_active_camera:
		_apply_view_settings(camera)
		return
	_zoom_target_size = clampf(_zoom_target_size, _active_settings.minimum_zoom, _active_settings.maximum_zoom)
	_set_camera_zoom(camera, clampf(_get_camera_zoom(camera), _active_settings.minimum_zoom, _active_settings.maximum_zoom))
	_update_smooth_zoom(camera, delta)

	var move_vector := _get_keyboard_move_vector()
	if not move_vector.is_zero_approx() and _keyboard_navigation_allowed():
		_move_in_screen_plane(move_vector.normalized() * _active_settings.keyboard_pan_speed * _camera_speed_multiplier() * delta)

	_clamp_camera_to_map(camera)


func _focus_camera_on_start(camera: Camera3D) -> void:
	var forward := -camera.global_basis.z
	if absf(forward.y) < 0.001:
		return
	var distance: float = (_active_settings.ground_plane_y - camera.global_position.y) / forward.y
	var current_focus: Vector3 = camera.global_position + forward * distance
	var desired_focus: Vector3 = Vector3(_active_settings.starting_focus.x, _active_settings.ground_plane_y, _active_settings.starting_focus.y)
	var shift: Vector3 = desired_focus - current_focus
	_translate_camera_rig(Vector3(shift.x, 0.0, shift.z))


func _request_zoom(direction: float, screen_position: Vector2) -> void:
	var camera := _get_active_camera()
	if not is_instance_valid(camera) or not is_instance_valid(_active_settings):
		return
	if not _is_inside_gameplay(screen_position):
		return

	var viewport_position := _screen_to_gameplay_viewport(screen_position)
	_sync_gameplay_camera()
	_zoom_anchor_world_position = _ground_point_at_viewport_position(viewport_position)
	_zoom_anchor_screen_position = screen_position
	_zoom_anchor_active = true
	_zoom_target_size = clampf(_zoom_target_size * pow(_active_settings.zoom_step, direction * _zoom_sensitivity_multiplier()), _active_settings.minimum_zoom, _active_settings.maximum_zoom)


func _camera_speed_multiplier() -> float:
	var manager := get_node_or_null("/root/SettingsManager")
	if is_instance_valid(manager) and manager.has_method("get_gameplay_setting"):
		return maxf(float(manager.call("get_gameplay_setting", "camera_speed_percent")) / 100.0, 0.25)
	return 1.0


func _zoom_sensitivity_multiplier() -> float:
	var manager := get_node_or_null("/root/SettingsManager")
	if is_instance_valid(manager) and manager.has_method("get_gameplay_setting"):
		return maxf(float(manager.call("get_gameplay_setting", "zoom_sensitivity_percent")) / 100.0, 0.25)
	return 1.0


## Returns the persistent gameplay option that enables mouse dragging.
func _mouse_drag_enabled() -> bool:
	var manager := get_node_or_null("/root/SettingsManager")
	if is_instance_valid(manager) and manager.has_method("get_gameplay_setting"):
		return bool(manager.call("get_gameplay_setting", "mouse_drag_enabled"))
	return true


func _update_smooth_zoom(camera: Camera3D, delta: float) -> void:
	if is_equal_approx(_get_camera_zoom(camera), _zoom_target_size):
		_zoom_anchor_active = false
		return

	var current_zoom := _get_camera_zoom(camera)
	var blend := 1.0 - exp(-_active_settings.zoom_smoothing * delta)
	current_zoom = lerpf(current_zoom, _zoom_target_size, blend)
	if absf(current_zoom - _zoom_target_size) < 0.02:
		current_zoom = _zoom_target_size
	_set_camera_zoom(camera, current_zoom)

	_sync_gameplay_camera()
	if _zoom_anchor_active:
		var viewport_position := _screen_to_gameplay_viewport(_zoom_anchor_screen_position)
		var point_after_zoom := _ground_point_at_viewport_position(viewport_position)
		var anchor_shift := _zoom_anchor_world_position - point_after_zoom
		_translate_camera_rig(Vector3(anchor_shift.x, 0.0, anchor_shift.z))
		if is_equal_approx(_get_camera_zoom(camera), _zoom_target_size):
			_zoom_anchor_active = false


func _pan_with_drag(screen_position: Vector2, relative: Vector2) -> void:
	if relative.is_zero_approx():
		return
	var camera := _get_active_camera()
	if not is_instance_valid(camera):
		return
	if camera != _last_active_camera:
		_apply_view_settings(camera)
	_sync_gameplay_camera()
	var current_viewport_position := _screen_to_gameplay_viewport(screen_position)
	var prior_screen_position := screen_position - relative
	var prior_viewport_position := _screen_to_gameplay_viewport(prior_screen_position)
	var screen_world_delta := (
		_ground_point_at_viewport_position(current_viewport_position)
		- _ground_point_at_viewport_position(prior_viewport_position)
	)
	var drag_speed := _camera_speed_multiplier()
	_translate_camera_rig(Vector3(-screen_world_delta.x * drag_speed, 0.0, -screen_world_delta.z * drag_speed))
	_clamp_camera_to_map(camera)


func _pan_with_wheel(direction: float) -> void:
	var camera := _get_active_camera()
	if not is_instance_valid(camera) or camera.name != "TopView":
		return
	if camera != _last_active_camera:
		_apply_view_settings(camera)
	_sync_gameplay_camera()
	var viewport_size := _get_gameplay_viewport_size()
	if viewport_size.x <= 1.0 or viewport_size.y <= 1.0:
		return
	var center := viewport_size * 0.5
	var center_ground := _ground_point_at_viewport_position(center)
	var up_ground := _ground_point_at_viewport_position(center + Vector2(0.0, -1.0))
	var up_direction := Vector2(up_ground.x - center_ground.x, up_ground.z - center_ground.z)
	if up_direction.is_zero_approx():
		return
	var world_shift := up_direction.normalized() * direction * top_view_wheel_pan_world_step
	_translate_camera_rig(Vector3(world_shift.x, 0.0, world_shift.y))
	_clamp_camera_to_map(camera)


func _move_in_screen_plane(screen_direction: Vector2) -> void:
	_sync_gameplay_camera()
	var viewport_size := _get_gameplay_viewport_size()
	if viewport_size.x <= 1.0 or viewport_size.y <= 1.0:
		return
	var center := viewport_size * 0.5
	var center_ground := _ground_point_at_viewport_position(center)
	var right_ground := _ground_point_at_viewport_position(center + Vector2(1.0, 0.0))
	var up_ground := _ground_point_at_viewport_position(center + Vector2(0.0, -1.0))
	var right_vector := right_ground - center_ground
	var up_vector := up_ground - center_ground
	var shift := right_vector * screen_direction.x + up_vector * screen_direction.y
	_translate_camera_rig(Vector3(shift.x, 0.0, shift.z))


func _get_keyboard_move_vector() -> Vector2:
	var horizontal := 0.0
	var vertical := 0.0
	if Input.is_action_pressed("keyboard_left") or Input.is_key_pressed(KEY_LEFT):
		horizontal -= 1.0
	if Input.is_action_pressed("keyboard_right") or Input.is_key_pressed(KEY_RIGHT):
		horizontal += 1.0
	if Input.is_action_pressed("keyboard_up") or Input.is_key_pressed(KEY_UP):
		vertical += 1.0
	if Input.is_action_pressed("keyboard_down") or Input.is_key_pressed(KEY_DOWN):
		vertical -= 1.0
	return Vector2(horizontal, vertical)


func _clamp_camera_to_map(camera: Camera3D) -> void:
	if not is_instance_valid(_active_settings):
		return
	_sync_gameplay_camera()
	var footprint := _get_ground_view_bounds(camera)
	if footprint.size.x <= 0.0 or footprint.size.y <= 0.0:
		return

	var map_bounds := Rect2(
		_active_settings.map_min,
		_active_settings.map_max - _active_settings.map_min
	)
	var footprint_center := footprint.get_center()
	var camera_xz := Vector2(camera.global_position.x, camera.global_position.z)
	var allowed_min := map_bounds.position - footprint.position
	var allowed_max := map_bounds.end - footprint.end
	var clamped_position := Vector2.ZERO
	if allowed_min.x > allowed_max.x:
		clamped_position.x = map_bounds.get_center().x - footprint_center.x
	else:
		clamped_position.x = clampf(camera_xz.x, allowed_min.x, allowed_max.x)
	if allowed_min.y > allowed_max.y:
		clamped_position.y = map_bounds.get_center().y - footprint_center.y
	else:
		clamped_position.y = clampf(camera_xz.y, allowed_min.y, allowed_max.y)
	_translate_camera_rig(Vector3(
		clamped_position.x - camera_xz.x,
		0.0,
		clamped_position.y - camera_xz.y
	))


func _translate_camera_rig(shift: Vector3) -> void:
	if shift.is_zero_approx():
		return
	for child in get_children():
		if child is Camera3D:
			(child as Camera3D).global_position += shift


func _get_ground_view_bounds(camera: Camera3D) -> Rect2:
	var size := _get_gameplay_viewport_size()
	if size.x <= 1.0 or size.y <= 1.0:
		return Rect2()
	var corners := [Vector2.ZERO, Vector2(size.x, 0.0), size, Vector2(0.0, size.y)]
	var min_x := INF
	var max_x := -INF
	var min_z := INF
	var max_z := -INF
	for corner in corners:
		var point := _ground_point_at_viewport_position(corner)
		min_x = minf(min_x, point.x - camera.global_position.x)
		max_x = maxf(max_x, point.x - camera.global_position.x)
		min_z = minf(min_z, point.z - camera.global_position.z)
		max_z = maxf(max_z, point.z - camera.global_position.z)
	return Rect2(Vector2(min_x, min_z), Vector2(max_x - min_x, max_z - min_z))


func _ground_point_at_viewport_position(viewport_position: Vector2) -> Vector3:
	var display_camera := _get_display_camera()
	if not is_instance_valid(display_camera):
		var source_camera := _get_active_camera()
		if not is_instance_valid(source_camera):
			return Vector3.ZERO
		display_camera = source_camera
	var origin := display_camera.project_ray_origin(viewport_position)
	var direction := display_camera.project_ray_normal(viewport_position)
	var plane_y: float = _active_settings.ground_plane_y if is_instance_valid(_active_settings) else 0.0
	if absf(direction.y) < 0.001:
		return origin
	return origin + direction * ((plane_y - origin.y) / direction.y)


func _get_active_camera() -> Camera3D:
	return get_viewport().get_camera_3d()


## Makes the named supported camera current; returns false if switching is unavailable.
func select_camera_view(camera_name: String) -> bool:
	if not _is_camera_input_allowed():
		return false
	if camera_name not in ["Orthogonal", "TopView"]:
		return false
	var camera := get_node_or_null(camera_name) as Camera3D
	if not is_instance_valid(camera):
		return false
	camera.make_current()
	return true


func _apply_view_settings(camera: Camera3D) -> void:
	if not is_instance_valid(camera):
		return
	match camera.name:
		"Orthogonal":
			_active_settings = orthogonal_settings
		"TopView":
			_active_settings = top_view_settings
		_:
			_active_settings = orthogonal_settings
	if not is_instance_valid(_active_settings):
		return
	_last_active_camera = camera
	_set_camera_zoom(camera, clampf(_active_settings.starting_zoom, _active_settings.minimum_zoom, _active_settings.maximum_zoom))
	_zoom_target_size = _get_camera_zoom(camera)
	_zoom_anchor_active = false
	_focus_camera_on_start(camera)
	_clamp_camera_to_map(camera)

func _get_camera_zoom(camera: Camera3D) -> float:
	return camera.size if camera.projection == Camera3D.PROJECTION_ORTHOGONAL else camera.fov


func _set_camera_zoom(camera: Camera3D, zoom_value: float) -> void:
	if camera.projection == Camera3D.PROJECTION_ORTHOGONAL:
		camera.size = zoom_value
	else:
		camera.fov = zoom_value


func _get_gameplay_view() -> Node:
	var current_scene := get_tree().current_scene
	if not is_instance_valid(current_scene):
		return null
	return current_scene.find_child("GameplayView", true, false)


func _get_display_camera() -> Camera3D:
	var gameplay_view := _get_gameplay_view()
	if not is_instance_valid(gameplay_view):
		return null
	return gameplay_view.call("get_display_camera") as Camera3D


func _sync_gameplay_camera() -> void:
	var gameplay_view := _get_gameplay_view()
	if is_instance_valid(gameplay_view) and gameplay_view.has_method("sync_camera_now"):
		gameplay_view.call("sync_camera_now")


func _screen_to_gameplay_viewport(screen_position: Vector2) -> Vector2:
	var gameplay_view := _get_gameplay_view()
	if not is_instance_valid(gameplay_view):
		return screen_position
	return gameplay_view.call("screen_to_viewport_position", screen_position)


func _get_gameplay_viewport_size() -> Vector2:
	var gameplay_view := _get_gameplay_view()
	if not is_instance_valid(gameplay_view):
		return Vector2.ZERO
	return gameplay_view.call("get_display_viewport_size")


func _is_inside_gameplay(screen_position: Vector2) -> bool:
	var gameplay_view := _get_gameplay_view()
	return is_instance_valid(gameplay_view) and bool(
		gameplay_view.call("contains_screen_point", screen_position)
	)


func _keyboard_navigation_allowed() -> bool:
	if not _is_inside_gameplay(get_viewport().get_mouse_position()):
		return false
	if _is_over_hud_control():
		return false
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		return false
	var focus_owner := get_viewport().gui_get_focus_owner()
	return not is_instance_valid(focus_owner)


func _is_over_hud_control() -> bool:
	var hovered := get_viewport().gui_get_hovered_control()
	var current_scene := get_tree().current_scene
	if not is_instance_valid(current_scene):
		return false
	var hud := current_scene.get_node_or_null("TowerHUD")
	var gameplay_view := _get_gameplay_view()
	if not is_instance_valid(hovered) or not is_instance_valid(hud):
		return false
	return hud.is_ancestor_of(hovered) and (
		not is_instance_valid(gameplay_view) or not gameplay_view.is_ancestor_of(hovered)
	)


func _is_camera_input_allowed() -> bool:
	if get_tree().paused:
		return false
	var current_scene := get_tree().current_scene
	if not is_instance_valid(current_scene):
		return false
	if current_scene.has_method("is_game_over") and current_scene.call("is_game_over"):
		return false
	if current_scene.has_method("is_victory") and current_scene.call("is_victory"):
		return false
	var hud := current_scene.get_node_or_null("TowerHUD")
	if is_instance_valid(hud):
		for modal_name in ["MalwareWarningOverlay", "InGameEncyclopedia"]:
			var modal := hud.get_node_or_null(modal_name) as Control
			if is_instance_valid(modal) and modal.is_visible_in_tree():
				return false
	return true
