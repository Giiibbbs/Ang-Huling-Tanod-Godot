class_name Raider
extends Node3D
## A Kordan raider: jumps off a landed ship and walks to the radio to wreck it.
## If a barricade is in the way and there's no way around, it hacks through the barricade.
## One crossbow bolt stops it. Model: KayKit "Adventurers", Rogue (hooded) (CC0).

signal died(raider: Raider)
## The Kapitan, hurt badly: he blows his horn and more raiders come ashore.
signal rallied(raider: Raider)

const SPEED := 2.3                  # default; the live value is Tweaks.raider_speed
const ATTACK_RANGE := 1.6
const RADIO_DAMAGE := 4.0          # per second, per raider (default; live value: Tweaks.radio_damage)
const BARRICADE_DAMAGE := 1.0      # per second

var paths: IslandPaths
var radio: Radio
var barricades: Array = []         # the game's list, so raiders can find what blocks them
var is_lit := false
var targeted := false
var dead := false
## A scout: lighter, runs much faster (from Night 3). Model: KayKit Rogue without the hood.
var scout := false
## A brute (from Night 4): big and slow, takes two hits, and smashes walls three times as fast.
var brute := false
var _hits_left := 1
## The Kapitan (Night 7): the boss. Takes CAPTAIN_HP hits, goes straight for the radio, smashes walls,
## and calls more raiders when hurt. Model: KayKit Knight in dark red.
var captain := false
const CAPTAIN_HP := 10

## The villagers at the camp: raiders who come close go for them.
var survivors: Array = []
const SURVIVOR_DAMAGE := 25.0       # per second

var _route := PackedVector3Array()
var _step := 0
var _repath := 0.0
var _anim: AnimationPlayer
var _ring_mat := StandardMaterial3D.new()
var _doing := ""

func _ready() -> void:
	var file := "Knight" if captain else ("Barbarian" if brute else ("Rogue" if scout else "Rogue_Hooded"))
	var body: Node3D = load("res://assets/kaykit_adventurers/%s.glb" % file).instantiate()
	body.scale = Vector3.ONE * (1.05 if captain else (0.9 if brute else (0.64 if scout else 0.72)))
	_hits_left = CAPTAIN_HP if captain else (2 if brute else 1)
	add_child(body)
	if captain:
		# dark red armour, and his title over his head
		var tint := StandardMaterial3D.new()
		tint.albedo_color = Color(0.45, 0.02, 0.02, 0.45)
		tint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		tint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		for mi in body.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_overlay = tint
		var title := Label3D.new()
		title.text = "KAPITAN"
		title.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		title.font_size = 56
		title.outline_size = 12
		title.modulate = Color("#ff7a5a")
		title.pixel_size = 0.01
		title.position = Vector3(0, 2.8, 0)
		title.no_depth_test = true
		add_child(title)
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
	# a villager close by? go for them first (the Kapitan doesn't stop for them)
	var sv = null if captain else _survivor_near(4.0)
	if sv != null:
		var dv := Vector2(sv.position.x - position.x, sv.position.z - position.z)
		_face(dv)
		if dv.length() < 1.3:
			_play("general/Use_Item")
			sv.damage(SURVIVOR_DAMAGE * delta)
		elif _barricade_in_reach() == null:
			var mv := dv.normalized() * Tweaks.raider_speed * _speed_mul() * delta
			position.x += mv.x
			position.z += mv.y
			position.y = paths.height_at(position.x, position.z)
			_play("move/Running_A")
		else:
			var w := _barricade_in_reach()
			_play("general/Use_Item")
			w.damage(BARRICADE_DAMAGE * (3.0 if brute else 1.0) * delta)
		return
	var to_radio := Vector2(radio.global_position.x - position.x, radio.global_position.z - position.z)
	if to_radio.length() < ATTACK_RANGE:
		_face(to_radio)
		_play("general/Use_Item")
		radio.damage(Tweaks.radio_damage * (1.5 if brute else 1.0) * delta)
		return
	# a barricade right in front? hack at it
	var wall := _barricade_in_reach()
	if wall != null:
		_face(Vector2(wall.position.x - position.x, wall.position.z - position.z))
		_play("general/Use_Item")
		wall.damage(BARRICADE_DAMAGE * (3.0 if brute or captain else 1.0) * delta)
		return
	_repath -= delta
	if _repath <= 0.0:
		_find_route()
	var target: Vector3
	if _step >= _route.size():
		# the path ended a little short of the radio: walk straight to it
		target = radio.global_position
	else:
		target = _route[_step]
	var d := Vector2(target.x - position.x, target.z - position.z)
	if d.length() < 0.35:
		_step += 1
		return
	if _step >= _route.size() and paths.height_at(position.x + d.normalized().x * 0.3, position.z + d.normalized().y * 0.3) - position.y > 0.6:
		_play("general/Idle_A")      # something steep in the way: wait for the next path
		return
	var move := d.normalized() * Tweaks.raider_speed * _speed_mul() * delta
	position.x += move.x
	position.z += move.y
	position.y = paths.height_at(position.x, position.z)
	_face(d)
	_play("move/Running_A")

## Dawn has come: run off and vanish (doesn't count as stopped).
func retreat() -> void:
	if dead:
		return
	dead = true
	_play("move/Running_A")
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector3.ONE * 0.01, 1.2)
	tw.tween_callback(queue_free)

func _face(d: Vector2) -> void:
	if d.length() > 0.01:
		rotation.y = lerp_angle(rotation.y, atan2(d.x, d.y), 0.2)

func _speed_mul() -> float:
	return 1.7 if scout else (0.8 if brute else (0.85 if captain else 1.0))

func _survivor_near(r: float):
	for s in survivors:
		if is_instance_valid(s) and (s.state == "camp" or s.state == "following") and Vector2(s.position.x - position.x, s.position.z - position.z).length() < r:
			return s
	return null

func _barricade_in_reach() -> Node3D:
	for b in barricades:
		if is_instance_valid(b) and Vector2(b.position.x - position.x, b.position.z - position.z).length() < 1.9:
			return b
	return null

## How many more hits he can take (the Kapitan's health bar).
func hits_left() -> int:
	return _hits_left

## Several hits at once (Lapu-Lapu's spirit on the Kapitan).
func wound(n: int) -> void:
	for k in n:
		if dead:
			return
		if _hits_left == 1 and k < n - 1:
			return             # leaves him standing: the last blow is yours
		hit()

## Caught by lava or a falling lava rock: even a brute can't shrug that off.
func burn() -> void:
	if dead:
		return
	_hits_left = 1
	var f := Fx.fire(0.5, 12)
	f.position = Vector3(0, 0.7, 0)
	add_child(f)
	hit()

## Hit by a bolt: falls, then fades away.
func hit() -> void:
	if dead:
		return
	_hits_left -= 1
	if captain and _hits_left == CAPTAIN_HP / 2:
		rallied.emit(self)
	if _hits_left > 0:
		# a brute shrugs off the first hit (the Kapitan, many)
		targeted = false
		_anim.play("general/Hit_A", 0.05)
		_doing = "hit"
		var tw := create_tween()
		tw.tween_property(self, "scale", Vector3.ONE * 1.12, 0.08)
		tw.tween_property(self, "scale", Vector3.ONE, 0.15)
		return
	dead = true
	_ring_mat.albedo_color.a = 0.0
	_anim.play("general/Death_A", 0.1)
	died.emit(self)
	var tw := create_tween()
	tw.tween_interval(2.0)
	tw.tween_property(self, "position:y", position.y - 0.8, 1.2)
	tw.tween_callback(queue_free)
