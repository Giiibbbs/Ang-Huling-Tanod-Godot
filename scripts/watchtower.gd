class_name Watchtower
extends Node3D
## Bantayan: a bamboo watchtower with a nipa roof. A lookout up top fires at lit enemies nearby by itself.

const RANGE := 12.0
const RELOAD := 3.5
var game: Node                 # main, to ask for targets and fire bolts
var _cooldown := 1.0

func _ready() -> void:
	var b := Structures.bamboo()
	for x in [-0.7, 0.7]:
		for z in [-0.7, 0.7]:
			MeshKit.cylinder(self, 0.07, 0.09, 2.6, 8, b, Vector3(x, 1.3, z))
	MeshKit.box(self, Vector3(1.8, 0.12, 1.8), MeshKit.mat("#8a7240"), Vector3(0, 2.3, 0))      # floor
	for side in [Vector3(0, 2.55, 0.88), Vector3(0, 2.55, -0.88)]:
		MeshKit.box(self, Vector3(1.8, 0.4, 0.06), b, side)
	for side in [Vector3(0.88, 2.55, 0), Vector3(-0.88, 2.55, 0)]:
		MeshKit.box(self, Vector3(0.06, 0.4, 1.8), b, side)
	for x in [-0.8, 0.8]:
		for z in [-0.8, 0.8]:
			MeshKit.cylinder(self, 0.04, 0.04, 1.0, 6, b, Vector3(x, 2.85, z))
	var roof := MeshKit.cylinder(self, 0.0, 1.5, 0.9, 4, MeshKit.mat("#a08048"), Vector3(0, 3.75, 0))   # nipa roof
	roof.rotation.y = PI / 4.0
	MeshKit.box(self, Vector3(0.2, 0.25, 0.2), MeshKit.glow("#ffd37a", 3.0), Vector3(0.6, 3.0, 0.6))
	var l := OmniLight3D.new()
	l.light_color = Color("#ffb860")
	l.light_energy = 1.4
	l.omni_range = 6.0
	l.position = Vector3(0.6, 3.0, 0.6)
	add_child(l)

func _process(delta: float) -> void:
	_cooldown -= delta
	if _cooldown > 0.0 or game == null:
		return
	var target = game.nearest_enemy(global_position, Tweaks.tower_range)
	if target != null:
		_cooldown = Tweaks.tower_reload * (0.7 if game.farm.forge.has("tower_tips") else 1.0)
		game.fire_bolt(global_position + Vector3(0, 2.8, 0), target)
