class_name ResourceNode
extends Interactable
## Something on the island to cut or mine by day. Hold F to work it; each time the bar fills,
## you get materials in your hands. After a few times it is used up.
##   bamboo: wood, can be cut by hand (slow) or with the palakol (axe) from the hut (fast)
##   tree:   wood, needs the palakol; falls over on the last chop
##   stone:  bato (stone), needs the piko (pickaxe); boulders on the mountain foot
##   ore:    bakal (iron ore), needs the piko; only in the cave on the mountain
## Models: trees from Quaternius "Stylized Nature MegaKit", bamboo and stumps from Kenney "Nature Kit" (CC0).

const KINDS := {
	"bamboo": {"verb": "Cut bamboo", "gives": "wood", "amount": 1, "uses": 3, "time": 1.4, "hand_time": 3.2,
		"tool": "axe", "needs_tool": false, "chips": "#c9b66a"},
	"tree": {"verb": "Chop the tree", "gives": "wood", "amount": 2, "uses": 2, "time": 2.2, "hand_time": 0.0,
		"tool": "axe", "needs_tool": true, "chips": "#a07850"},
	"stone": {"verb": "Break stone", "gives": "stone", "amount": 1, "uses": 3, "time": 1.8, "hand_time": 0.0,
		"tool": "pickaxe", "needs_tool": true, "chips": "#a8a49a"},
	"ore": {"verb": "Mine iron ore", "gives": "iron", "amount": 1, "uses": 3, "time": 3.0, "hand_time": 0.0,
		"tool": "pickaxe", "needs_tool": true, "chips": "#c0704a"},
}
const TOOL_NAMES := {"axe": "palakol (axe)", "pickaxe": "piko (pickaxe)"}
const TREES := ["res://assets/quaternius_nature/CommonTree_1.gltf", "res://assets/quaternius_nature/CommonTree_2.gltf",
	"res://assets/quaternius_nature/CommonTree_3.gltf", "res://assets/quaternius_nature/CommonTree_4.gltf"]
const BAMBOO := ["res://assets/kenney_nature/crops_bambooStageB.glb", "res://assets/kenney_nature/crops_bambooStageA.glb"]
const STUMP := "res://assets/kenney_nature/stump_round.glb"

var kind := "tree"
var uses := 0
var variant := 0           # which model / shape, picked by whoever places it
var dark := false          # stone: black volcanic rock (from the cooled lava) instead of grey
## Set for a tree that is part of the forest (drawn in a batch by Vegetation) instead of its own model.
var forest_tree := {}
var _body := Node3D.new()
var _parts: Array[Node3D] = []   # bamboo stalks and rocks are removed one by one

func _ready() -> void:
	var k: Dictionary = KINDS[kind]
	uses = k.uses
	reach = 2.4 if kind == "tree" or kind == "ore" else 2.1
	add_child(_body)
	match kind:
		"bamboo":
			# a clump of 3 stalks, one goes per cut
			for i in 3:
				var stalk := Vegetation.single(BAMBOO[(variant + i) % 2], true)
				var a := i * TAU / 3.0 + variant
				stalk.position = Vector3(cos(a) * 0.28, 0, sin(a) * 0.28)
				stalk.scale = Vector3.ONE * (3.2 + 0.4 * ((i + variant) % 3))
				stalk.rotation.y = a * 2.0
				_body.add_child(stalk)
				_parts.append(stalk)
		"tree":
			if forest_tree.is_empty():
				var tree := Vegetation.single(TREES[variant % TREES.size()], true)
				tree.scale = Vector3.ONE * (0.34 + 0.03 * (variant % 3))
				_body.add_child(tree)
		"stone":
			var grey := MeshKit.mat("#3a3431" if dark else "#8f8a80")
			for i in 3:
				var r := MeshKit.rock(_body, 0.75 - i * 0.18, grey, Vector3((i - 1) * 0.45, 0.25 - i * 0.05, (i % 2) * 0.3))
				r.rotation.y = i * 1.3 + variant
				_parts.append(r)
		"ore":
			# rust-red lumps of iron ore with little metal glints
			var ore := MeshKit.mat("#8a4a34")
			var glint := MeshKit.glow("#ffc48a", 1.6)
			for i in 3:
				var r := MeshKit.rock(_body, 0.42 - i * 0.06, ore, Vector3((i - 1) * 0.5, 0.2, (i % 2) * 0.25))
				r.rotation.y = i * 2.1
				for g in 3:
					MeshKit.box(r, Vector3.ONE * 0.06, glint, Vector3(cos(g * 2.0 + i) * 0.25, 0.12 + g * 0.06, sin(g * 2.0 + i) * 0.25))
				_parts.append(r)

func prompt(_game) -> String:
	if uses <= 0:
		return ""
	return KINDS[kind].verb

func blocked(game) -> String:
	var k: Dictionary = KINDS[kind]
	if k.needs_tool and not game.has_tool(k.tool):
		return "Needs the %s — it's at the hut" % TOOL_NAMES[k.tool]
	if game.room() < k.amount:
		return "Your hands are full. Drop it off at the stockpile by the hut."
	return ""

func work_time(game) -> float:
	var k: Dictionary = KINDS[kind]
	if not game.has_tool(k.tool) and k.hand_time > 0.0:
		return k.hand_time
	return k.time

func tool_name(game) -> String:
	var t: String = KINDS[kind].tool
	return t if game.has_tool(t) else ""

func motion() -> String:
	return "general/Throw"       # a swing

func focus() -> Vector3:
	return global_position + Vector3(0, 0.8, 0)

func finish(game) -> void:
	var k: Dictionary = KINDS[kind]
	uses -= 1
	game.carry_add(k.gives, k.amount)
	game.chips(global_position + Vector3(0, 0.9, 0), Color(k.chips))
	if kind == "tree":
		if uses > 0:
			if forest_tree.is_empty():
				_wobble()
		else:
			_fall(game)
		return
	# bamboo and rocks: one piece goes each time
	if not _parts.is_empty():
		var p: Node3D = _parts.pop_back()
		var tw := p.create_tween()
		tw.tween_property(p, "scale", Vector3.ONE * 0.01, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw.tween_callback(p.queue_free)
	if uses <= 0:
		var tw := create_tween()
		tw.tween_interval(0.5)
		tw.tween_callback(queue_free)

func _wobble() -> void:
	var tw := _body.create_tween()
	tw.tween_property(_body, "rotation:z", 0.06, 0.08)
	tw.tween_property(_body, "rotation:z", -0.04, 0.12)
	tw.tween_property(_body, "rotation:z", 0.0, 0.15)

## The tree tips over away from the tanod, then sinks into the ground. A stump stays.
func _fall(game) -> void:
	var away := Vector2(global_position.x - game.tanod.global_position.x, global_position.z - game.tanod.global_position.z)
	var yaw := atan2(away.x, away.y)
	var pivot := Node3D.new()
	add_child(pivot)
	pivot.rotation.y = yaw
	if not forest_tree.is_empty():
		# a forest tree: swap the batched copy for its own model so it can fall
		Vegetation.hide_tree(forest_tree)
		var tree := Vegetation.single(forest_tree.file, false)
		var xf: Transform3D = forest_tree.xf
		tree.transform = Transform3D(xf.basis, Vector3(0, xf.origin.y - global_position.y, 0))
		_body.add_child(tree)
	_body.reparent(pivot)
	var tw := pivot.create_tween()
	tw.tween_property(pivot, "rotation:x", PI / 2.0 - 0.15, 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void: game.chips(global_position + Vector3(away.normalized().x * 3.0, 0.3, away.normalized().y * 3.0), Color("#6b8f3a")))
	tw.tween_interval(1.2)
	tw.tween_property(pivot, "position:y", -1.5, 1.2)
	tw.tween_callback(pivot.queue_free)
	var stump: Node3D = load(STUMP).instantiate()
	stump.scale = Vector3.ONE * 2.2
	MeshKit.repaint(stump, MeshKit.WOOD_COLORS)
	add_child(stump)
