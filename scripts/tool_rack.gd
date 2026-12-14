class_name ToolRack
extends Interactable
## A bamboo rack by the hut with the island's two tools: the palakol (axe) and the piko (pickaxe).
## Take them (F) before going out to cut trees or break stone.
## Axe model: KayKit "Adventurers" by Kay Lousberg (CC0). The pickaxe is made from simple shapes.

const AXE := "res://assets/kaykit_adventurers/axe_1handed.gltf"

var _axe: Node3D
var _pick: Node3D

func _ready() -> void:
	reach = 2.0
	var bamboo := Structures.bamboo()
	for x in [-0.6, 0.6]:
		MeshKit.cylinder(self, 0.05, 0.06, 1.3, 6, bamboo, Vector3(x, 0.65, 0))
	MeshKit.cylinder(self, 0.04, 0.04, 1.4, 6, bamboo, Vector3(0, 1.15, 0)).rotation.z = PI / 2.0
	_axe = load(AXE).instantiate()
	_axe.scale = Vector3.ONE * 0.6
	_axe.position = Vector3(-0.3, 0.75, 0.06)
	add_child(_axe)
	_pick = ToolRack.pickaxe()
	_pick.position = Vector3(0.3, 0.75, 0.06)
	add_child(_pick)

## A simple pickaxe: wooden handle, curved iron head.
static func pickaxe() -> Node3D:
	var p := Node3D.new()
	MeshKit.cylinder(p, 0.03, 0.035, 0.75, 6, MeshKit.mat("#7a5634"), Vector3(0, 0, 0))
	var iron := MeshKit.mat("#6e7278")
	for s in [-1, 1]:
		var head := MeshKit.box(p, Vector3(0.28, 0.06, 0.06), iron, Vector3(s * 0.14, 0.36, 0))
		head.rotation.z = s * -0.25
	return p

func prompt(game) -> String:
	if not game.has_tool("axe"):
		return "Take the palakol (axe)"
	if not game.has_tool("pickaxe"):
		return "Take the piko (pickaxe)"
	return ""

func work_time(_game) -> float:
	return 0.4

func motion() -> String:
	return "general/PickUp"

func finish(game) -> void:
	var tool := "axe" if not game.has_tool("axe") else "pickaxe"
	game.give_tool(tool)
	(_axe if tool == "axe" else _pick).visible = false
