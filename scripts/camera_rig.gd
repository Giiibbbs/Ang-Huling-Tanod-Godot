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
var tilt_shift := true          # blur the top and bottom of the screen, like a photo of a tiny model
var _shake := 0.0

func _ready() -> void:
	camera.fov = FOV
	camera.near = 0.3
	camera.far = 700.0
	add_child(camera)
	camera.attributes = CameraAttributesPractical.new()
	if target:
		_follow = target.global_position

## A short camera shake (explosions). Bigger amount = stronger.
func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)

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
	var jolt := Vector3.ZERO
	if _shake > 0.001:
		jolt = (b.x * randf_range(-1, 1) + b.y * randf_range(-1, 1)) * _shake * 0.35
		_shake = move_toward(_shake, 0.0, delta * 2.5)
	camera.global_transform = Transform3D(b, _follow + Vector3(0, 0.6, 0) + b.z * _distance + jolt)
	# keep the tanod's area sharp; blur what is much nearer or farther
	var at: CameraAttributesPractical = camera.attributes
	at.dof_blur_far_enabled = tilt_shift
	at.dof_blur_near_enabled = tilt_shift
	at.dof_blur_far_distance = _distance + _distance * 0.25
	at.dof_blur_far_transition = _distance * 0.6
	at.dof_blur_near_distance = _distance * 0.72
	at.dof_blur_near_transition = _distance * 0.3
	at.dof_blur_amount = 0.07
