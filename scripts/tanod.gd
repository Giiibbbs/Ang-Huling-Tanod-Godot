class_name Tanod
extends Node3D
## The last tanod: walks the island with a lantern and a crossbow. Can't walk into the sea or up a cliff.
## Model and animations: KayKit "Adventurers" by Kay Lousberg (CC0), the Ranger.

const SPEED := 4.2           # units per second
const MAX_STEP := 0.2        # how much higher the ground may be per small step (blocks cliffs)
const MODEL := "res://assets/kaykit_adventurers/Ranger.glb"
const CROSSBOW := "res://assets/kaykit_adventurers/crossbow_1handed.gltf"
const MODEL_SCALE := 0.75

var hf: HeightField
var facing := 0.0
var _lantern_light := OmniLight3D.new()
var _anim: AnimationPlayer
var _moving := false
var _shooting := 0.0      # seconds left in the shooting motion
var _hand_items := {}     # what he can hold in his right hand: "" (the crossbow), "axe", "pickaxe"
var _work_timer := 0.0
var _working := false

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
	var crossbow: Node3D = load(CROSSBOW).instantiate()
	right.add_child(crossbow)
	_hand_items[""] = crossbow
	# tools, hidden until he works with them
	var axe: Node3D = load(ToolRack.AXE).instantiate()
	right.add_child(axe)
	_hand_items["axe"] = axe
	var pick := ToolRack.pickaxe()
	pick.rotation.x = PI / 2.0
	pick.position = Vector3(0, 0, -0.12)
	right.add_child(pick)
	_hand_items["pickaxe"] = pick
	_show_tool("")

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

func _setup_animations(body: Node3D) -> void:
	_anim = CharacterAnims.attach(body)

## Bend down and pick something up (collecting driftwood or scrap).
func pick_up() -> void:
	_shooting = 0.9
	_moving = false
	if _anim:
		_anim.play("general/PickUp", 0.1)

## Keep working at something (hold F): face it, hold the right tool, repeat the motion.
func work(at: Vector3, tool: String, motion: String, delta: float) -> void:
	_show_tool(tool)
	var d := Vector2(at.x - position.x, at.z - position.z)
	if d.length() > 0.05:
		facing = atan2(d.x, d.y)
		rotation.y = lerp_angle(rotation.y, facing, 0.3)
	position.y = hf.at(position.x, position.z)
	_moving = false
	_working = true
	_work_timer -= delta
	if _work_timer <= 0.0 and _anim:
		_anim.play(motion, 0.1)
		_anim.seek(0.0, true)
		_work_timer = maxf(0.5, _anim.get_animation(motion).length * 0.9)

## Stop working: crossbow back in hand, stand.
func stop_work() -> void:
	if not _working:
		return
	_working = false
	_work_timer = 0.0
	_show_tool("")
	if _anim and _shooting <= 0.0:
		_anim.play("general/Idle_A", 0.2)

func _show_tool(tool: String) -> void:
	for k in _hand_items:
		_hand_items[k].visible = k == tool

## Turn toward a target and do the firing motion.
func shoot_at(target: Vector3) -> void:
	stop_work()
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
	if not hf.is_land(nx, nz) or hf.is_lava(nx, nz):
		return false
	return absf(hf.at(nx, nz) - hf.at(position.x, position.z)) < MAX_STEP

## Lantern shadows look nice but cost a lot; only on High graphics.
func set_shadows(on: bool) -> void:
	_lantern_light.shadow_enabled = on

func set_light(on: float) -> void:
	_lantern_light.light_energy = 1.1 * on
