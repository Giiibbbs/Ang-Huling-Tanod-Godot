class_name Barricade
extends Node3D
## Bakod: sharpened bamboo stakes. Raiders can't walk through; they go around or hack through it.
## With stone = true it is a Pader: a low coral-stone wall, much stronger (unlocked after Night 1).
## With palisade_slot >= 0 it is a section of the camp palisade: tall bamboo stakes (a gate if `gate`).

signal broken(barricade: Barricade)
const MAX_HP := 6.0
const WALL_HP := 30.0
const PALISADE_HP := 16.0
var stone := false
var palisade_slot := -1     # which section of the camp palisade, or -1
var gate := false
var block_radius := 1.6     # how much ground it closes to raiders' paths
var max_hp := MAX_HP
var hp := MAX_HP

func _ready() -> void:
	if palisade_slot >= 0:
		max_hp = PALISADE_HP
		hp = PALISADE_HP
		block_radius = 1.75
		var b := Structures.bamboo()
		var tie := MeshKit.mat("#8a7240")
		if gate:
			# two thick posts, a beam, and a plank door
			for x in [-1.5, 1.5]:
				MeshKit.cylinder(self, 0.12, 0.13, 2.4, 7, MeshKit.mat("#6b4e32"), Vector3(x, 1.2, 0))
			MeshKit.box(self, Vector3(3.4, 0.2, 0.2), MeshKit.mat("#6b4e32"), Vector3(0, 2.35, 0))
			for k in 6:
				MeshKit.box(self, Vector3(0.44, 1.8, 0.08), MeshKit.mat("#8a6a44" if k % 2 else "#7a5a3a"), Vector3(-1.1 + k * 0.44, 0.95, 0))
			return
		for k in 9:
			var x := -1.6 + k * 0.4
			MeshKit.cylinder(self, 0.0 if k % 2 else 0.02, 0.08, 2.0 + (k % 3) * 0.15, 6, b, Vector3(x, 1.0, 0))
		for y in [0.5, 1.4]:
			var bar := MeshKit.cylinder(self, 0.04, 0.04, 3.5, 6, tie, Vector3(0, y, 0.09))
			bar.rotation.z = PI / 2.0
		return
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
