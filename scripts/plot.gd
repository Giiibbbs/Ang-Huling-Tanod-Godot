class_name Plot
extends Interactable
## A garden plot (kamote or gabi, by the camp) or a rice paddy (by the pond).
## Tap F to plant; it grows a little every morning; when it's ripe, F to harvest (into your hands).
##   kamote (sweet potato): 2 days, 2 kamote      gabi (taro): 3 days, 3 gabi      rice: 3 days, 4 rice

const CROPS := {
	"kamote": {"name": "kamote", "days": 2, "gives": 2, "leaf": "#4f8f3a", "ripe": "#8a3d6a"},
	"gabi": {"name": "gabi", "days": 3, "gives": 3, "leaf": "#3f7f4a", "ripe": "#a08a6a"},
	"rice": {"name": "rice", "days": 3, "gives": 4, "leaf": "#7cbf4a", "ripe": "#d8b84a"},
}
var crop := "kamote"
var age := -1               # -1 = empty, 0.. = days since planting
var _plants := Node3D.new()
var _leaf_mat: StandardMaterial3D
var _ripe_mat: StandardMaterial3D

func _ready() -> void:
	reach = 2.0
	var paddy := crop == "rice"
	if paddy:
		# bunds of earth around shallow water (the earth goes down into the ground on slopes)
		MeshKit.box(self, Vector3(2.9, 0.6, 2.9), MeshKit.mat("#6b5238"), Vector3(0, -0.2, 0))
		MeshKit.box(self, Vector3(2.8, 0.06, 2.8), MeshKit.mat("#4f7f86", "", false), Vector3(0, 0.12, 0))
		for s in [-1, 1]:
			MeshKit.box(self, Vector3(3.0, 0.22, 0.22), MeshKit.mat("#6b5238"), Vector3(0, 0.11, s * 1.45))
			MeshKit.box(self, Vector3(0.22, 0.22, 3.0), MeshKit.mat("#6b5238"), Vector3(s * 1.45, 0.11, 0))
	else:
		MeshKit.box(self, Vector3(1.8, 0.5, 1.8), MeshKit.mat("#5a4030"), Vector3(0, -0.15, 0))
		for k in 3:
			MeshKit.box(self, Vector3(1.7, 0.08, 0.22), MeshKit.mat("#4a3426"), Vector3(0, 0.12, -0.55 + k * 0.55))
	_leaf_mat = MeshKit.mat(CROPS[crop].leaf)
	_ripe_mat = MeshKit.mat(CROPS[crop].ripe)
	add_child(_plants)
	var n := 16 if paddy else 9
	for k in n:
		var x := -1.05 + (k % 4) * 0.7 if paddy else -0.55 + (k % 3) * 0.55
		var z := -1.05 + (k / 4) * 0.7 if paddy else -0.55 + (k / 3) * 0.55
		var p := Node3D.new()
		p.position = Vector3(x, 0.12, z)
		_plants.add_child(p)
		if paddy:
			for b in 4:
				var blade := MeshKit.box(p, Vector3(0.03, 0.5, 0.03), _leaf_mat, Vector3(0, 0.25, 0))
				blade.rotation = Vector3(0.25 * cos(b * 1.6), b * 1.6, 0.25 * sin(b * 1.6))
		else:
			for b in 3:
				var leaf := MeshKit.box(p, Vector3(0.24 if crop == "gabi" else 0.16, 0.02, 0.12), _leaf_mat, Vector3(cos(b * 2.1) * 0.08, 0.18, sin(b * 2.1) * 0.08))
				leaf.rotation = Vector3(0.4, b * 2.1, 0)
			MeshKit.box(p, Vector3(0.1, 0.08, 0.1), _ripe_mat, Vector3(0.06, 0.02, 0.04)).name = "crop"
	_show()

func ripe() -> bool:
	return age >= CROPS[crop].days

## Plants grow taller each day; ripe crops change colour.
func _show() -> void:
	_plants.visible = age >= 0
	var g := 0.25 + 0.75 * clampf(float(age) / CROPS[crop].days, 0.0, 1.0)
	for p in _plants.get_children():
		p.scale = Vector3.ONE * g
	if crop == "rice":
		_leaf_mat.albedo_color = Color(CROPS.rice.ripe) if ripe() else Color(CROPS.rice.leaf)

func grow() -> void:
	if age >= 0:
		age += 1
		_show()

func prompt(_game) -> String:
	if age < 0:
		return "Plant %s" % CROPS[crop].name
	if ripe():
		return "Harvest the %s" % CROPS[crop].name
	return ""

func blocked(game) -> String:
	if age >= 0 and ripe() and game.room() < CROPS[crop].gives:
		return "Your hands are full. Drop it off at the stockpile by the hut."
	return ""

func work_time(_game) -> float:
	return 1.5 if age < 0 else 2.0

func motion() -> String:
	return "general/PickUp"

func finish(game) -> void:
	if age < 0:
		age = 0
		game.float_text(global_position + Vector3(0, 1.4, 0), "Planted. Ready in %d days." % CROPS[crop].days, Color("#c8ffb0"))
	elif ripe():
		game.carry_add(crop, CROPS[crop].gives)
		age = -1
	_show()
