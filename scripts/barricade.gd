class_name Barricade
extends Node3D
## Bakod: sharpened bamboo stakes. Raiders can't walk through; they go around or hack through it.
## With stone = true it is a Pader: a low coral-stone wall, much stronger (unlocked after Night 1).

signal broken(barricade: Barricade)
const MAX_HP := 6.0
const WALL_HP := 20.0
var stone := false
var max_hp := MAX_HP
var hp := MAX_HP

func _ready() -> void:
	if stone:
		max_hp = WALL_HP
		hp = WALL_HP
		var rock := MeshKit.mat("#a89f88")
		var rock2 := MeshKit.mat("#988f7a")
		for row in 3:
			for k in 4:
				var w := 0.78 if (k + row) % 2 == 0 else 0.7
				var blk := MeshKit.box(self, Vector3(w, 0.38, 0.55 - row * 0.06), rock if (k + row) % 2 == 0 else rock2,
					Vector3(-1.2 + k * 0.8 + (0.2 if row % 2 else 0.0), 0.19 + row * 0.38, 0))
				blk.rotation.y = (k * 0.07 + row * 0.05) - 0.1
		return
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
	scale = Vector3.ONE * (0.8 + 0.2 * hp / max_hp)
	if hp <= 0.0:
		broken.emit(self)
		Fx.splash(get_parent(), global_position + Vector3(0, -0.2, 0), 0.4)
		queue_free()
