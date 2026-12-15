class_name Banca
extends Interactable
## The banca (a small rowboat) at the dock. Board it with F, row with WASD along the coast, and press F near land
## to go ashore. It's the only way to reach Lapu-Lapu's islet, and a quick way round the island.
## Model: Kenney "Pirate Kit" rowboat (CC0).

const SPEED := 6.0
var hf: HeightField
var water_y := 0.12
var heading := 0.0          # which way the bow points (radians, like rotation.y)
var _time := 0.0
var _model: Node3D

func _ready() -> void:
	reach = 2.6
	_model = load("res://assets/kenney_pirate/boat-row-small.glb").instantiate()
	_model.scale = Vector3.ONE * 0.7
	add_child(_model)
	heading = rotation.y
	rotation.y = 0.0
	_model.rotation.y = heading

func prompt(game) -> String:
	return "" if game.boat_ride != null else "Board the banca"

func finish(game) -> void:
	game.board(self)

## Rowing: turn and move on the water only. Returns the seat position for the tanod.
func row(input: Vector2, axes: Array, delta: float) -> void:
	var dir: Vector2 = axes[0] * input.y + axes[1] * input.x
	if dir.length() > 0.1:
		var want := atan2(dir.x, dir.y)
		heading = lerp_angle(heading, want, clampf(delta * 3.0, 0.0, 1.0))
		var fwd := Vector2(sin(heading), cos(heading))
		var next := Vector2(position.x, position.z) + fwd * SPEED * delta * clampf(dir.length(), 0.0, 1.0)
		var bow := next + fwd * 1.2
		# keep to water: the bow must not run onto the shore (shallows are fine, or anything deeper than here)
		var here_h := hf.at(position.x, position.z)
		var ok_bow := hf.at(bow.x, bow.y) < 0.05 or hf.at(bow.x, bow.y) < here_h
		if ok_bow and hf.at(next.x, next.y) < 0.08:
			position.x = next.x
			position.z = next.y
	_model.rotation.y = heading

func _process(delta: float) -> void:
	_time += delta
	position.y = water_y - 0.15 + sin(_time * 1.8) * 0.04
	_model.rotation.z = sin(_time * 1.3) * 0.04

## Where the tanod sits.
func seat() -> Vector3:
	return global_position + Vector3(0, 0.25, 0)
