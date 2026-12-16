class_name HutSlot
extends Interactable
## A marked place inside the palisade for a survivor's hut. Build it (wood) and the next survivor without a home
## moves in. A small nipa hut on low stilts.

const COST := {"wood": 5}
var built := false
var owner_name := ""
var _hut := Node3D.new()
var _marks := Node3D.new()

func _ready() -> void:
	reach = 2.4
	add_child(_marks)
	for c in [Vector3(-0.9, 0, -0.8), Vector3(0.9, 0, -0.8), Vector3(-0.9, 0, 0.8), Vector3(0.9, 0, 0.8)]:
		MeshKit.cylinder(_marks, 0.03, 0.03, 0.35, 5, Structures.bamboo(), c + Vector3(0, 0.17, 0))
	add_child(_hut)
	_hut.visible = false
	var wood := MeshKit.mat("#7a5a3a")
	for x in [-0.9, 0.9]:
		for z in [-0.8, 0.8]:
			MeshKit.cylinder(_hut, 0.06, 0.07, 0.6, 6, MeshKit.mat("#5c432c"), Vector3(x, 0.3, z))
	MeshKit.box(_hut, Vector3(2.0, 0.1, 1.8), wood, Vector3(0, 0.6, 0))
	var weave := MeshKit.mat("#c2a66e")
	MeshKit.box(_hut, Vector3(1.9, 1.0, 0.06), weave, Vector3(0, 1.15, -0.85))
	MeshKit.box(_hut, Vector3(0.06, 1.0, 1.7), weave, Vector3(-0.95, 1.15, 0))
	MeshKit.box(_hut, Vector3(0.06, 1.0, 1.7), weave, Vector3(0.95, 1.15, 0))
	MeshKit.box(_hut, Vector3(0.6, 1.0, 0.06), weave, Vector3(-0.65, 1.15, 0.85))
	MeshKit.box(_hut, Vector3(0.6, 1.0, 0.06), weave, Vector3(0.65, 1.15, 0.85))
	for s in [-1, 1]:
		var r := MeshKit.box(_hut, Vector3(2.4, 0.1, 1.3), MeshKit.mat("#b0915a"), Vector3(0, 1.95, s * 0.48))
		r.rotation.x = s * 0.7

func prompt(game) -> String:
	if built:
		return ""
	return "Build a survivor hut (%s)" % game.cost_text(COST)

func blocked(game) -> String:
	if not game.can_afford(COST):
		return "Needs %s in the stockpile" % game.cost_text(COST)
	return ""

func work_time(_game) -> float:
	return 3.0

func finish(game) -> void:
	if game.spend(COST):
		built = true
		_hut.visible = true
		_marks.visible = false
		game.hut_built(self)
