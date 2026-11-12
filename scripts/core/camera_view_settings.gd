extends Resource
class_name CameraViewSettings

@export_group("Measured Map Bounds")
@export var map_min: Vector2 = Vector2(-93.0, -93.7)
@export var map_max: Vector2 = Vector2(95.0, 92.0)
@export var ground_plane_y: float = 0.0

@export_group("Starting View")
@export var starting_focus: Vector2 = Vector2.ZERO
## Orthographic size, or field of view in degrees for perspective cameras.
@export var starting_zoom: float = 66.0

@export_group("Navigation")
@export var keyboard_pan_speed: float = 42.0
## Orthographic size, or field of view in degrees for perspective cameras.
@export var minimum_zoom: float = 35.0
## Orthographic size, or field of view in degrees for perspective cameras.
@export var maximum_zoom: float = 150.0
@export_range(0.5, 0.99, 0.01) var zoom_step: float = 0.88
@export var zoom_smoothing: float = 10.0
