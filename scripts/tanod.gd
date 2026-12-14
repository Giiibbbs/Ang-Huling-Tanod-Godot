class_name Tanod
extends Node3D
## The last tanod: walks the island with a lantern and a crossbow. Can't walk into the sea or up a cliff.
## Model and animations: KayKit "Adventurers" by Kay Lousberg (CC0), the Ranger.

const SPEED := 4.2           # units per second
const MAX_STEP := 0.2        # how much higher the ground may be per small step (blocks cliffs)
const MODEL := "res://assets/kaykit_adventurers/Ranger.glb"
const ANIMS_GENERAL := "res://assets/kaykit_adventurers/Rig_Medium_General.glb"
const ANIMS_MOVE := "res://assets/kaykit_adventurers/Rig_Medium_MovementBasic.glb"
const CROSSBOW := "res://assets/kaykit_adventurers/crossbow_1handed.gltf"
const MODEL_SCALE := 0.75

var hf: HeightField
var facing := 0.0
var _lantern_light := OmniLight3D.new()
var _anim: AnimationPlayer
var _moving := false
var _shooting := 0.0      # seconds left in the shooting motion

func _ready() -> void:
	var body: Node3D = load(MODEL).instantiate()
	body.scale = Vector3.ONE * MODEL_SCALE
	add_child(body)
	_setup_animations(body)
	var skeleton: Skeleton3D = body.find_child("Skeleton3D", true, false)

	# crossbow in the right hand
	var right := BoneAttachment3D.new()
	right.bone_name = "handslot.r"
	skeleton.add_child(right)
	right.add_child(load(CROSSBOW).instantiate())

	# a glowing lantern in the left hand
	var left := BoneAttachment3D.new()
	left.bone_name = "handslot.l"
	skeleton.add_child(left)
	MeshKit.box(left, Vector3(0.22, 0.28, 0.22), MeshKit.glow("#ffd37a", 3.0), Vector3(0, -0.25, 0))
	MeshKit.box(left, Vector3(0.26, 0.05, 0.26), MeshKit.mat("#3a3028"), Vector3(0, -0.09, 0))
	MeshKit.box(left, Vector3(0.26, 0.05, 0.26), MeshKit.mat("#3a3028"), Vector3(0, -0.41, 0))
	_lantern_light.light_color = Color("#ffb860")
	_lantern_light.light_energy = 1.1
	_lantern_light.omni_range = 5.0
	_lantern_light.shadow_enabled = true
	_lantern_light.position = Vector3(0, -0.25, 0.25)
	left.add_child(_lantern_light)

## The character file has no animations of its own; they come from two shared animation files
## made for the same skeleton. Copy them in, and make the walk, run and idle loop.
func _setup_animations(body: Node3D) -> void:
	_anim = AnimationPlayer.new()
	body.add_child(_anim)
	_anim.root_node = _anim.get_path_to(body)
	for path in [ANIMS_GENERAL, ANIMS_MOVE]:
		var src: Node = load(path).instantiate()
		var player: AnimationPlayer = src.find_child("AnimationPlayer", true, false)
		var lib: AnimationLibrary = player.get_animation_library("").duplicate(true)
		for name in lib.get_animation_list():
			if name.begins_with("Walking") or name.begins_with("Running") or name.begins_with("Idle"):
				lib.get_animation(name).loop_mode = Animation.LOOP_LINEAR
		_anim.add_animation_library("general" if path == ANIMS_GENERAL else "move", lib)
		src.free()
	_anim.play("general/Idle_A")

## Turn toward a target and do the firing motion.
func shoot_at(target: Vector3) -> void:
	var d := Vector2(target.x - position.x, target.z - position.z)
	facing = atan2(d.x, d.y)
	rotation.y = facing
	_shooting = 0.45
	_moving = false
	if _anim:
		_anim.play("general/Throw", 0.05)

## Move by a direction on the ground (x, z), already turned to match the camera.
func walk(dir: Vector2, delta: float) -> void:
	if _shooting > 0.0:
		_shooting -= delta
		if _shooting <= 0.0 and _anim:
			_anim.play("general/Idle_A", 0.2)
		return
	if dir.length() < 0.01:
		position.y = lerpf(position.y, hf.at(position.x, position.z), 0.5)
		_set_moving(false)
		return
	dir = dir.normalized()
	var step := dir * SPEED * delta
	# try the full move, then sliding along x or z alone, so walls don't feel sticky
	var moved := false
	for s in [step, Vector2(step.x, 0), Vector2(0, step.y)]:
		if _can_step(s):
			position.x += s.x
			position.z += s.y
			moved = true
			break
	facing = atan2(dir.x, dir.y)
	position.y = hf.at(position.x, position.z)
	rotation.y = lerp_angle(rotation.y, facing, 0.25)
	_set_moving(moved)

func _set_moving(on: bool) -> void:
	if on == _moving or _anim == null:
		return
	_moving = on
	# blend 0.15 s between standing and running, so it doesn't snap
	_anim.play("move/Running_A" if on else "general/Idle_A", 0.15)

func _can_step(s: Vector2) -> bool:
	if s.length() < 0.0001:
		return false
	var nx := position.x + s.x
	var nz := position.z + s.y
	if not hf.is_land(nx, nz):
		return false
	return absf(hf.at(nx, nz) - hf.at(position.x, position.z)) < MAX_STEP

## Lantern shadows look nice but cost a lot; only on High graphics.
func set_shadows(on: bool) -> void:
	_lantern_light.shadow_enabled = on

func set_light(on: float) -> void:
	_lantern_light.light_energy = 1.1 * on
