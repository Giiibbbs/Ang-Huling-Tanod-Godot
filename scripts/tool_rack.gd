class_name ToolRack
extends Interactable
## A workbench by the hut with the island's two tools on it: the palakol (axe) and the piko (pickaxe).
## Take them (F) before going out to cut trees or break stone.
## Axe model: KayKit "Adventurers" by Kay Lousberg (CC0). Workbench and pickaxe: Kenney "Survival Kit" (CC0).

const AXE := "res://assets/kaykit_adventurers/axe_1handed.gltf"

var _axe: Node3D
var _pick: Node3D

const BENCH := "res://assets/kenney_survival/workbench.glb"
const PICKAXE := "res://assets/kenney_survival/tool-pickaxe.glb"

func _ready() -> void:
	reach = 2.0
	var bench: Node3D = load(BENCH).instantiate()
	bench.scale = Vector3.ONE * 3.4
	add_child(bench)
	# the two tools lie on the bench until taken
	_axe = load(AXE).instantiate()
	_axe.scale = Vector3.ONE * 0.55
	_axe.position = Vector3(-0.22, 1.02, 0.1)
	_axe.rotation = Vector3(PI / 2.0, 0, 0.3)
	add_child(_axe)
	_pick = ToolRack.pickaxe()
	_pick.position = Vector3(0.25, 1.0, -0.25)
	_pick.rotation = Vector3(PI / 2.0, 0, -0.4)
	add_child(_pick)

## The piko (pickaxe). Model: Kenney "Survival Kit" (CC0).
static func pickaxe() -> Node3D:
	var p: Node3D = load(PICKAXE).instantiate()
	p.scale = Vector3.ONE * 3.0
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
