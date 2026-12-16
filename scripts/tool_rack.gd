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

const UPGRADE_COST := {"iron": 2, "scrap": 2}
const RANGE_COST := {"iron": 2, "wood": 3}

func prompt(game) -> String:
	if not game.has_tool("axe"):
		return "Take the palakol (axe)"
	if not game.has_tool("pickaxe"):
		return "Take the piko (pickaxe)"
	if game.crossbow_level == 0:
		return "Upgrade the crossbow: faster reload (%s)" % game.cost_text(UPGRADE_COST)
	if game.crossbow_level == 1:
		return "Upgrade the crossbow: longer range (%s)" % game.cost_text(RANGE_COST)
	return ""

func blocked(game) -> String:
	if game.has_tool("axe") and game.has_tool("pickaxe") and game.crossbow_level == 0:
		if game.day_number < 2:
			return "The workbench upgrade opens after the first night"
		if not game.can_afford(UPGRADE_COST):
			return "Needs %s in the stockpile" % game.cost_text(UPGRADE_COST)
	if game.has_tool("axe") and game.has_tool("pickaxe") and game.crossbow_level == 1:
		if game.day_number < 4:
			return "The range upgrade opens after the third night"
		if not game.can_afford(RANGE_COST):
			return "Needs %s in the stockpile" % game.cost_text(RANGE_COST)
	return ""

func work_time(game) -> float:
	return 0.4 if not (game.has_tool("axe") and game.has_tool("pickaxe")) else 3.0

func motion() -> String:
	return "general/PickUp"

func finish(game) -> void:
	if game.has_tool("axe") and game.has_tool("pickaxe"):
		if game.crossbow_level == 0 and game.spend(UPGRADE_COST):
			game.crossbow_level = 1
			game.float_text(global_position + Vector3(0, 2.2, 0), "Crossbow upgraded: reloads much faster", Color("#fff1b0"))
		elif game.crossbow_level == 1 and game.spend(RANGE_COST):
			game.crossbow_level = 2
			game.set_shoot_range(26.0)
			game.float_text(global_position + Vector3(0, 2.2, 0), "Crossbow upgraded: reaches much farther", Color("#fff1b0"))
		return
	var tool := "axe" if not game.has_tool("axe") else "pickaxe"
	game.give_tool(tool)
	(_axe if tool == "axe" else _pick).visible = false
