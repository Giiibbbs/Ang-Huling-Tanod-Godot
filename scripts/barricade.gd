class_name Barricade
extends Node3D
## Bakod: sharpened bamboo stakes. Raiders can't walk through; they go around or hack through it.

signal broken(barricade: Barricade)
const MAX_HP := 6.0
var hp := MAX_HP

func _ready() -> void:
	var b := Structures.bamboo()
	for k in 7:
		var x := -1.35 + k * 0.45
		var stake := MeshKit.cylinder(self, 0.0, 0.07, 1.3 + (k % 2) * 0.2, 6, b, Vector3(x, 0.6, 0))
		stake.rotation.x = -0.35
	for y in [0.35, 0.75]:
		var bar := MeshKit.cylinder(self, 0.05, 0.05, 3.0, 6, MeshKit.mat("#8a7240"), Vector3(0, y, -0.1))
		bar.rotation.z = PI / 2.0

func damage(amount: float) -> void:
	if hp <= 0.0:
		return
	hp -= amount
	scale = Vector3.ONE * (0.8 + 0.2 * hp / MAX_HP)
	if hp <= 0.0:
		broken.emit(self)
		Fx.splash(get_parent(), global_position + Vector3(0, -0.2, 0), 0.4)
		queue_free()
