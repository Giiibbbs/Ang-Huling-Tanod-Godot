class_name Boat
extends Node3D
## A Kordan ship heading for a beach. When it is lit, a ring shows and the tanod can shoot it.
## If it reaches the beach, it has landed (bad for the island).
## Model: Kenney "Pirate Kit" (CC0), the dark-sailed ships.

signal landed(boat: Boat)
signal sunk(boat: Boat)

const SPEED := 1.2          # units per second
const WATER_Y := 0.12

const MODELS := ["res://assets/kenney_pirate/ship-pirate-small.glb", "res://assets/kenney_pirate/ship-pirate-medium.glb"]
const MODEL_SCALE := 0.3
static var _scenes: Array = []

var hf: HeightField
var heading := Vector2.ZERO
## If set, the ship lands when it reaches this spot (the end of the dock) instead of the sand.
var dock_end := Vector2.INF
var is_lit := false
var model := ""            # another ship model (the fire ship, the Kapitan's flagship)
var model_scale := MODEL_SCALE
var hp := 1                # bolts (or cannonballs) it takes to sink
var unsinkable := false    # the Kapitan's flagship: too big for bolts (it's never a target)
var sinking := false
var targeted := false      # a bolt is already flying at this ship
var _phase := randf() * TAU
var _time := 0.0
var _sink_time := 0.0
var _ring: MeshInstance3D
var _ring_mat := StandardMaterial3D.new()
var _wake: GPUParticles3D

func _ready() -> void:
	if _scenes.is_empty():
		for path in MODELS:
			_scenes.append(load(path))
	# The ship models point their bow along +z; the boat's logic points along +x, so turn the model.
	var ship: Node3D = (load(model) if model != "" else _scenes[randi() % _scenes.size()]).instantiate()
	ship.rotation.y = PI / 2.0
	ship.scale = Vector3.ONE * model_scale
	ship.position.y = -0.3          # sit low in the water
	add_child(ship)
	# a red lamp at the stern, so you can spot ships in the dark
	MeshKit.lump(self, 0.09, MeshKit.glow("#ff3b30", 4.0), Vector3(-1.4, 0.9, 0), 6)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color("#ff4a3a")
	lamp.light_energy = 0.8
	lamp.omni_range = 3.0
	lamp.position = Vector3(-1.5, 1.0, 0)
	add_child(lamp)

	_wake = Fx.wake()
	add_child(_wake)

	var torus := TorusMesh.new()
	torus.inner_radius = 2.0
	torus.outer_radius = 2.2
	torus.rings = 20
	torus.ring_segments = 3
	_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_mat.albedo_color = Color(1.0, 0.91, 0.63, 0.0)
	_ring = MeshInstance3D.new()
	_ring.mesh = torus
	_ring.material_override = _ring_mat
	_ring.scale = Vector3(1, 0.2, 1)
	_ring.position.y = 0.05
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)

## The beach it is heading for. Land anywhere else (like the islets) is steered around.
var goal := Vector2.INF

## Point the boat at a beach.
func aim_at(target: Vector2) -> void:
	goal = target
	heading = (target - Vector2(position.x, position.z)).normalized()
	rotation.y = -atan2(heading.y, heading.x)

func _process(delta: float) -> void:
	_time += delta
	if sinking:
		_sink_time += delta
		if _wake:
			_wake.emitting = false
		position.y -= 1.2 * delta
		rotation.z += 1.2 * delta
		if _sink_time > 2.0:
			queue_free()
		return
	var here := Vector2(position.x, position.z)
	# turn back toward the beach little by little (after going round an islet)
	if goal != Vector2.INF:
		var want := (goal - here).normalized()
		var turned := heading.lerp(want, clampf(delta * 0.8, 0.0, 1.0)).normalized()
		var look := here + turned * 4.0
		if hf.at(look.x, look.y) < 0.15 or goal.distance_to(here) < 12.0:
			heading = turned
	var next := here + heading * SPEED * delta
	# land just ahead? then the boat has reached the beach (or must steer round something)
	var ahead := next + heading * 1.8   # the bow is about 1.5 ahead of the middle
	var at_dock := dock_end != Vector2.INF and ahead.distance_to(dock_end) < 1.2
	if at_dock or hf.at(ahead.x, ahead.y) > 0.2:
		if at_dock or goal == Vector2.INF or ahead.distance_to(goal) < 10.0:
			landed.emit(self)
			queue_free()
			return
		# not our beach (an islet, a headland): turn to whichever side is open water
		var left := heading.rotated(0.5)
		var right := heading.rotated(-0.5)
		var l := here + left * 4.0
		var r := here + right * 4.0
		heading = heading.rotated(1.6 * delta if hf.at(l.x, l.y) < hf.at(r.x, r.y) else -1.6 * delta)
		rotation.y = -atan2(heading.y, heading.x)
		return
	rotation.y = lerp_angle(rotation.y, -atan2(heading.y, heading.x), clampf(delta * 3.0, 0.0, 1.0))
	position.x = next.x
	position.z = next.y
	position.y = WATER_Y + sin(_time * 2.0 + _phase) * 0.04
	rotation.z = sin(_time * 1.6 + _phase) * 0.05
	_ring_mat.albedo_color.a = (0.55 + sin(_time * 8.0) * 0.3) if is_lit else 0.0

func hit() -> void:
	if sinking:
		return
	hp -= 1
	if hp > 0:
		# a big ship takes more than one hit: it rocks and burns a little
		targeted = false
		Fx.chips(get_parent(), global_position + Vector3(0, 1.0, 0), Color("#8a5a3a"))
		var tw := create_tween()
		tw.tween_property(self, "rotation:z", 0.18, 0.1)
		tw.tween_property(self, "rotation:z", 0.0, 0.4)
		return
	sinking = true
	_ring.visible = false
	Fx.sinking(get_parent(), global_position)
	sunk.emit(self)
