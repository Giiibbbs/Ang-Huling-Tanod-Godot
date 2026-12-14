class_name Raider
extends Node3D
## A Kordan raider: jumps off a landed ship and walks to the radio to wreck it.
## If a barricade is in the way and there's no way around, it hacks through the barricade.
## One crossbow bolt stops it. Model: KayKit "Adventurers", Rogue (hooded) (CC0).

signal died(raider: Raider)

const SPEED := 2.3
const ATTACK_RANGE := 1.6
const RADIO_DAMAGE := 4.0          # per second, per raider
const BARRICADE_DAMAGE := 1.0      # per second

var paths: IslandPaths
var radio: Radio
var barricades: Array = []         # the game's list, so raiders can find what blocks them
var is_lit := false
var targeted := false
var dead := false

var _route := PackedVector3Array()
var _step := 0
var _repath := 0.0
var _anim: AnimationPlayer
var _ring_mat := StandardMaterial3D.new()
var _doing := ""

func _ready() -> void:
	var body: Node3D = load("res://assets/kaykit_adventurers/Rogue_Hooded.glb").instantiate()
	body.scale = Vector3.ONE * 0.72
	add_child(body)
	_anim = CharacterAnims.attach(body)
	# a ring at the feet when lit, so you know you can shoot it
	var ring := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.55
	t.outer_radius = 0.65
	t.rings = 16
	t.ring_segments = 3
	ring.mesh = t
	ring.scale = Vector3(1, 0.2, 1)
	ring.position.y = 0.05
	_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_mat.albedo_color = Color(1, 0.45, 0.35, 0)
	ring.material_override = _ring_mat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	_find_route()

func _find_route() -> void:
	_route = paths.route(global_position, radio.global_position)
	_step = 0
	_repath = 2.5

func _play(name: String) -> void:
	if _doing != name:
		_doing = name
		_anim.play(name, 0.15)

func _process(delta: float) -> void:
	if dead:
		return
	_ring_mat.albedo_color.a = (0.6 + sin(Time.get_ticks_msec() * 0.012) * 0.3) if is_lit else 0.0
	var to_radio := Vector2(radio.global_position.x - position.x, radio.global_position.z - position.z)
	if to_radio.length() < ATTACK_RANGE:
		_face(to_radio)
		_play("general/Use_Item")
		radio.damage(RADIO_DAMAGE * delta)
		return
	# a barricade right in front? hack at it
	var wall := _barricade_in_reach()
	if wall != null:
		_face(Vector2(wall.position.x - position.x, wall.position.z - position.z))
		_play("general/Use_Item")
		wall.damage(BARRICADE_DAMAGE * delta)
		return
	_repath -= delta
	if _repath <= 0.0:
		_find_route()
	if _step >= _route.size():
		_play("general/Idle_A")
		return
	var target := _route[_step]
	var d := Vector2(target.x - position.x, target.z - position.z)
	if d.length() < 0.35:
		_step += 1
		return
	var move := d.normalized() * SPEED * delta
	position.x += move.x
	position.z += move.y
	position.y = paths.height_at(position.x, position.z)
	_face(d)
	_play("move/Running_A")

func _face(d: Vector2) -> void:
	if d.length() > 0.01:
		rotation.y = lerp_angle(rotation.y, atan2(d.x, d.y), 0.2)

func _barricade_in_reach() -> Node3D:
	for b in barricades:
		if is_instance_valid(b) and Vector2(b.position.x - position.x, b.position.z - position.z).length() < 1.9:
			return b
	return null

## Hit by a bolt: falls, then fades away.
func hit() -> void:
	if dead:
		return
	dead = true
	_ring_mat.albedo_color.a = 0.0
	_anim.play("general/Death_A", 0.1)
	died.emit(self)
	var tw := create_tween()
	tw.tween_interval(2.0)
	tw.tween_property(self, "position:y", position.y - 0.8, 1.2)
	tw.tween_callback(queue_free)
