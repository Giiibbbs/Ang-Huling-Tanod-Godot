class_name CameraRig
extends Node3D
## A camera that follows the tanod from above at an angle, like a cozy diorama.
## Q / E turn it in 45-degree steps, the mouse wheel zooms.

const PITCH := deg_to_rad(-48.0)
const FOV := 32.0
const ZOOM_MIN := 22.0      # distance from the tanod
const ZOOM_MAX := 150.0

var target: Node3D
var zoom := 48.0
var _yaw := 0.0
var _yaw_goal := 0.0
var _distance := 48.0
var _follow := Vector3.ZERO
var camera := Camera3D.new()

func _ready() -> void:
	camera.fov = FOV
	camera.near = 0.3
	camera.far = 700.0
	add_child(camera)
	if target:
		_follow = target.global_position

func turn(steps: int) -> void:
	_yaw_goal += steps * PI / 4.0

func zoom_by(amount: float) -> void:
	zoom = clampf(zoom + amount * 2.0, ZOOM_MIN, ZOOM_MAX)

## Which way is "forward" and "right" on the ground for the player right now.
func ground_axes() -> Array:
	var fwd := Vector2(-sin(_yaw), -cos(_yaw))
	var right := Vector2(cos(_yaw), -sin(_yaw))
	return [fwd, right]

func _process(delta: float) -> void:
	_yaw = lerp_angle(_yaw, _yaw_goal, 1.0 - exp(-8.0 * delta))
	_distance = lerpf(_distance, zoom, 1.0 - exp(-8.0 * delta))
	if target:
		_follow = _follow.lerp(target.global_position, 1.0 - exp(-4.0 * delta))
	var b := Basis.from_euler(Vector3(PITCH, _yaw, 0.0))
	camera.global_transform = Transform3D(b, _follow + Vector3(0, 0.6, 0) + b.z * _distance)
