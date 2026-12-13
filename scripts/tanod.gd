class_name Tanod
extends Node3D
## The last tanod: walks the island with a lantern. Can't walk into the sea or up a cliff.

const SPEED := 4.2           # units per second
const MAX_STEP := 0.2        # how much higher the ground may be per small step (blocks cliffs)

var hf: HeightField
var facing := 0.0
var _walk_time := 0.0
var _lantern_light := OmniLight3D.new()
var _body := Node3D.new()

func _ready() -> void:
	add_child(_body)
	_body.scale = Vector3.ONE * 1.4
	var skin := MeshKit.mat("#a5734d")
	var pants := MeshKit.mat("#4a4a38")
	MeshKit.box(_body, Vector3(0.14, 0.38, 0.14), pants, Vector3(-0.1, 0.19, 0))
	MeshKit.box(_body, Vector3(0.14, 0.38, 0.14), pants, Vector3(0.1, 0.19, 0))
	MeshKit.box(_body, Vector3(0.42, 0.48, 0.26), MeshKit.mat("#e3772e"), Vector3(0, 0.62, 0))   # orange tanod vest
	MeshKit.box(_body, Vector3(0.1, 0.42, 0.1), skin, Vector3(-0.27, 0.62, 0))
	MeshKit.box(_body, Vector3(0.1, 0.3, 0.1), skin, Vector3(0.27, 0.75, 0))
	MeshKit.lump(_body, 0.19, skin, Vector3(0, 1.03, 0))
	MeshKit.box(_body, Vector3(0.4, 0.07, 0.4), MeshKit.mat("#c0443a"), Vector3(0, 1.1, 0))   # cap brim
	MeshKit.box(_body, Vector3(0.36, 0.1, 0.36), MeshKit.mat("#2b1d14"), Vector3(0, 1.18, 0))
	MeshKit.box(_body, Vector3(0.14, 0.18, 0.14), MeshKit.glow("#ffd37a", 3.0), Vector3(0.32, 0.62, 0.1))   # lantern
	_lantern_light.light_color = Color("#ffb860")
	_lantern_light.light_energy = 1.1
	_lantern_light.omni_range = 5.0
	_lantern_light.shadow_enabled = true
	_lantern_light.position = Vector3(0.45, 0.9, 0.14)
	_body.add_child(_lantern_light)

## Move by a direction on the ground (x, z), already turned to match the camera.
func walk(dir: Vector2, delta: float) -> void:
	if dir.length() < 0.01:
		position.y = lerpf(position.y, hf.at(position.x, position.z), 0.5)
		return
	dir = dir.normalized()
	var step := dir * SPEED * delta
	# try the full move, then sliding along x or z alone, so walls don't feel sticky
	for s in [step, Vector2(step.x, 0), Vector2(0, step.y)]:
		if _can_step(s):
			position.x += s.x
			position.z += s.y
			break
	facing = atan2(dir.x, dir.y)
	_walk_time += delta
	position.y = hf.at(position.x, position.z) + absf(sin(_walk_time * 12.0)) * 0.05
	rotation.y = lerp_angle(rotation.y, facing, 0.25)

func _can_step(s: Vector2) -> bool:
	if s.length() < 0.0001:
		return false
	var nx := position.x + s.x
	var nz := position.z + s.y
	if not hf.is_land(nx, nz):
		return false
	return absf(hf.at(nx, nz) - hf.at(position.x, position.z)) < MAX_STEP

func set_light(on: float) -> void:
	_lantern_light.light_energy = 1.1 * on
