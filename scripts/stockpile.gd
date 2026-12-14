class_name Stockpile
extends Node3D
## The pile by the hut. Walk up to it and everything in your hands is dropped here.
## Building and repairs use what's in the stockpile. The pile grows as you bring more.
## Models: Kenney "Survival Kit" (CC0): planks, logs, stones and crates.

const K := "res://assets/kenney_survival/"
const RADIUS := 2.4      # how close you must walk to drop things off

var _piles := {}         # kind -> Array of nodes, shown one by one

func _put(file: String, size: float, at: Vector3, yaw := 0.0) -> Node3D:
	var n: Node3D = load(K + file).instantiate()
	n.scale = Vector3.ONE * size
	n.position = at
	n.rotation.y = yaw
	add_child(n)
	return n

func _ready() -> void:
	_put("resource-planks.glb", 3.0, Vector3(0, 0, 0), PI / 2.0)                       # a plank floor
	_piles["wood"] = [
		_put("resource-wood.glb", 4.5, Vector3(-0.7, 0.28, -0.35)),
		_put("resource-wood.glb", 4.5, Vector3(-0.7, 0.28, 0.1)),
		_put("resource-wood.glb", 4.5, Vector3(-0.7, 0.56, -0.12), 0.1),
		_put("resource-wood.glb", 4.5, Vector3(-0.7, 0.28, 0.55)),
	]
	_piles["stone"] = [
		_put("resource-stone.glb", 4.0, Vector3(0.35, 0.28, -0.5)),
		_put("resource-stone-large.glb", 3.0, Vector3(0.45, 0.28, 0.05), 0.6),
		_put("resource-stone.glb", 4.0, Vector3(0.4, 0.55, -0.2), 1.3),
		_put("resource-stone.glb", 4.0, Vector3(0.6, 0.28, 0.55), 2.0),
	]
	for n in _piles["stone"]:
		MeshKit.paint_all(n, MeshKit.mat("#8f8a80"))    # grey like the island's rocks
	_piles["scrap"] = [
		_put("box.glb", 2.0, Vector3(1.15, 0.0, -0.6), 0.2),
		_put("box-large.glb", 2.0, Vector3(1.2, 0.0, 0.2), -0.1),
		_put("box.glb", 2.0, Vector3(1.15, 0.5, -0.55), 0.6),
	]
	var iron: Array = []
	var ore := MeshKit.mat("#8a4a34")
	for i in 3:
		iron.append(MeshKit.rock(self, 0.15, ore, Vector3(-1.15, 0.15 + i * 0.16, 0.6)))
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
