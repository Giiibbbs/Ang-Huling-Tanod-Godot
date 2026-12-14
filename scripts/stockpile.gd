class_name Stockpile
extends Node3D
## The pile by the hut. Walk up to it and everything in your hands is dropped here.
## Building and repairs use what's in the stockpile. The pile grows as you bring more.
## Log model: Kenney "Nature Kit" (CC0).

const LOGS := "res://assets/kenney_nature/log_stack.glb"
const RADIUS := 2.4      # how close you must walk to drop things off

var _piles := {}         # kind -> Array of nodes, shown one by one

func _ready() -> void:
	MeshKit.box(self, Vector3(2.6, 0.08, 1.8), MeshKit.mat("#8a6a44"), Vector3(0, 0.04, 0))   # a low plank floor
	var logs: Array = []
	for i in 4:
		var n: Node3D = load(LOGS).instantiate()
		n.scale = Vector3.ONE * 1.6
		n.position = Vector3(-0.8 + (i % 2) * 0.75, 0.08 + (i / 2) * 0.5, -0.35)
		n.rotation.y = PI / 2.0
		MeshKit.repaint(n, MeshKit.WOOD_COLORS)
		add_child(n)
		logs.append(n)
	_piles["wood"] = logs
	var stones: Array = []
	var grey := MeshKit.mat("#8f8a80")
	for i in 4:
		stones.append(MeshKit.rock(self, 0.22, grey, Vector3(0.45 + (i % 2) * 0.35, 0.2 + (i / 2) * 0.22, 0.45)))
	_piles["stone"] = stones
	var scrap: Array = []
	var metal := MeshKit.mat("#6e7278")
	for i in 3:
		var b := MeshKit.box(self, Vector3(0.35, 0.12, 0.25), metal, Vector3(-0.6 + i * 0.12, 0.14 + i * 0.12, 0.5))
		b.rotation.y = i * 0.7
		scrap.append(b)
	_piles["scrap"] = scrap
	var iron: Array = []
	var ore := MeshKit.mat("#8a4a34")
	for i in 3:
		iron.append(MeshKit.rock(self, 0.15, ore, Vector3(1.05, 0.15 + i * 0.16, -0.4)))
	_piles["iron"] = iron
	show_stock({})

## Shows more logs / stones / scrap as the amounts grow.
func show_stock(stock: Dictionary) -> void:
	var per := {"wood": 3, "stone": 2, "scrap": 1, "iron": 1}
	for kind in _piles:
		var have: int = stock.get(kind, 0)
		var list: Array = _piles[kind]
		for i in list.size():
			list[i].visible = have > i * per[kind]
