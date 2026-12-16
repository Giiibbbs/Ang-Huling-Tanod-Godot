class_name FireShip
extends Boat
## Night 6 and 7: a big Kordan ship that doesn't land. It drops anchor off the camp and shoots flaming
## arrows at what you built (and at the radio). Burning things must be put out with F.
## Its deck braziers light it up, so you can always see it. Four bolts (or cannonballs) sink it.
## Model: Kenney "Pirate Kit" (CC0), the large pirate ship.

const RELOAD := 7.0
const ARROW_RANGE := 34.0

var game                         # main.gd
var anchor := Vector2.INF        # where it stops, off the camp
var anchored := false
var _reload := 3.0

func _ready() -> void:
	model = "res://assets/kenney_pirate/ship-pirate-large.glb"
	model_scale = 0.36
	hp = 4
	super._ready()
	for x in [0.6, -0.8]:
		var f := Fx.fire(0.45, 10)
		f.position = Vector3(x, 1.1, 0)
		add_child(f)
	var l := OmniLight3D.new()
	l.light_color = Color("#ff8a3a")
	l.light_energy = 2.0
	l.omni_range = 7.0
	l.position = Vector3(0, 2.0, 0)
	add_child(l)

func _process(delta: float) -> void:
	if sinking or anchored:
		if sinking:
			super._process(delta)
			return
		# rocking at anchor, shooting
		_time += delta
		position.y = WATER_Y + sin(_time * 1.6) * 0.05
		rotation.z = sin(_time * 1.2) * 0.04
		_ring_mat.albedo_color.a = (0.55 + sin(_time * 8.0) * 0.3) if is_lit else 0.0
		if game.phase == game.Phase.NIGHT:
			_reload -= delta
			if _reload <= 0.0:
				_reload = RELOAD
				_shoot()
		return
	var here := Vector2(position.x, position.z)
	var ahead := here + heading * 2.6
	if here.distance_to(anchor) < 2.0 or hf.at(ahead.x, ahead.y) > -0.3:
		# at its spot (or as close in as the water lets it): drop anchor, broadside to the camp
		anchored = true
		game.fire_ship_anchored(self)
		return
	goal = anchor
	super._process(delta)

## A flaming arrow at something built near the camp (or the radio).
func _shoot() -> void:
	var target: Node3D = game.fire_target(global_position, ARROW_RANGE)
	if target == null:
		return
	var from := global_position + Vector3(0, 1.6, 0)
	var to := target.global_position + Vector3(0, 1.0, 0)
	var arrow := MeshKit.box(game, Vector3(0.08, 0.08, 0.7), MeshKit.glow("#ff7a2a", 5.0), from)
	arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var trail := Fx.fire(0.35, 8)
	arrow.add_child(trail)
	var lift := from.distance_to(to) * 0.3
	var tw := arrow.create_tween()
	tw.tween_method(func(t: float) -> void:
		var p := from.lerp(to, t) + Vector3(0, sin(t * PI) * lift, 0)
		var ahead := from.lerp(to, minf(t + 0.05, 1.0)) + Vector3(0, sin(minf(t + 0.05, 1.0) * PI) * lift, 0)
		arrow.position = p
		if ahead.distance_to(p) > 0.001:
			arrow.look_at(ahead, Vector3.UP)
	, 0.0, 1.0, 1.4)
	tw.tween_callback(func() -> void:
		arrow.queue_free()
		if is_instance_valid(target):
			game.set_on_fire(target))
