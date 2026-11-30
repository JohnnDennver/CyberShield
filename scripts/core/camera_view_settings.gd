## Per-camera map bounds, starting framing, zoom limits, and navigation speed.
extends Resource
class_name CameraViewSettings

@export_group("Measured Map Bounds")
## Minimum map coordinate in world X/Z space.
@export var map_min: Vector2 = Vector2(-93.0, -93.7)
## Maximum map coordinate in world X/Z space.
@export var map_max: Vector2 = Vector2(95.0, 92.0)
## Y coordinate of the ground plane used when projecting screen positions into the map.
@export var ground_plane_y: float = 0.0

@export_group("Starting View")
## World X/Z coordinate that the camera should center on when this view is selected.
@export var starting_focus: Vector2 = Vector2.ZERO
## Initial orthographic size, or field of view in degrees for a perspective camera.
@export var starting_zoom: float = 66.0

@export_group("Navigation")
## Camera movement speed in world units per second while using keyboard navigation.
@export var keyboard_pan_speed: float = 42.0
## Smallest orthographic size, or smallest field of view, allowed while zooming in.
@export var minimum_zoom: float = 35.0
## Largest orthographic size, or largest field of view, allowed while zooming out.
@export var maximum_zoom: float = 150.0
## Multiplicative zoom change applied by each wheel step; values below 1 zoom in.
@export_range(0.5, 0.99, 0.01) var zoom_step: float = 0.88
## Higher values make the camera approach the requested zoom more quickly.
@export var zoom_smoothing: float = 10.0
