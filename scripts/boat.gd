class_name Boat
extends Node3D
## A Kordan boat heading for a beach. When it is lit, a ring shows and the tanod can shoot it.
## If it reaches the beach, it has landed (bad for the island).

signal landed(boat: Boat)
signal sunk(boat: Boat)

const SPEED := 1.2          # units per second
const WATER_Y := 0.12

static var _hull_mesh: ArrayMesh

var hf: HeightField
var heading := Vector2.ZERO
var is_lit := false
var sinking := false
var _phase := randf() * TAU
var _time := 0.0
var _sink_time := 0.0
var _ring: MeshInstance3D
var _ring_mat := StandardMaterial3D.new()

func _ready() -> void:
	if _hull_mesh == null:
		_hull_mesh = MeshKit.extrude(PackedVector2Array([Vector2(-0.9, -0.3), Vector2(0.6, -0.3), Vector2(1.1, 0), Vector2(0.6, 0.3), Vector2(-0.9, 0.3)]), 0.35)
	# The outline is drawn in x/y, so turn it to lie flat: length along x, width along z, height along y.
	var hull := MeshInstance3D.new()
	hull.mesh = _hull_mesh
	hull.material_override = MeshKit.mat("#4a505c")
	hull.rotation.x = PI / 2.0
	hull.position.y = 0.17
	add_child(hull)
	MeshKit.box(self, Vector3(0.6, 0.35, 0.42), MeshKit.mat("#6c7280"), Vector3(-0.2, 0.5, 0))
	MeshKit.box(self, Vector3(0.04, 0.7, 0.04), MeshKit.mat("#2b2b33"), Vector3(-0.25, 0.95, 0))
	MeshKit.lump(self, 0.07, MeshKit.glow("#ff3b30", 4.0), Vector3(-0.85, 0.5, 0), 4)   # red stern lamp

	var torus := TorusMesh.new()
	torus.inner_radius = 1.15
	torus.outer_radius = 1.3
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

## Point the boat at a beach.
func aim_at(target: Vector2) -> void:
	heading = (target - Vector2(position.x, position.z)).normalized()
	rotation.y = -atan2(heading.y, heading.x)

func _process(delta: float) -> void:
	_time += delta
	if sinking:
		_sink_time += delta
		position.y -= 1.2 * delta
		rotation.z += 1.2 * delta
		if _sink_time > 2.0:
			queue_free()
		return
	var next := Vector2(position.x, position.z) + heading * SPEED * delta
	# land just ahead? then the boat has reached the beach
	var ahead := next + heading * 0.5
	if hf.at(ahead.x, ahead.y) > 0.2:
		landed.emit(self)
		queue_free()
		return
	position.x = next.x
	position.z = next.y
	position.y = WATER_Y + sin(_time * 2.0 + _phase) * 0.04
	rotation.z = sin(_time * 1.6 + _phase) * 0.05
	_ring_mat.albedo_color.a = (0.55 + sin(_time * 8.0) * 0.3) if is_lit else 0.0

func hit() -> void:
	if sinking:
		return
	sinking = true
	_ring.visible = false
	sunk.emit(self)
