class_name PalisadeSlot
extends Interactable
## A marked place in the ring around the camp where a section of the palisade can stand.
## Press F to build it (wood from the stockpile). When raiders break it, the mark is back and you can rebuild.

const COST := {"wood": 2}
var index := 0
var gate := false
var built := false
var _marks := Node3D.new()

func _ready() -> void:
	reach = 2.4
	add_child(_marks)
	# little stakes and a string mark where it goes
	var b := Structures.bamboo()
	for x in [-1.6, 0.0, 1.6]:
		MeshKit.cylinder(_marks, 0.03, 0.03, 0.35, 5, b, Vector3(x, 0.17, 0))
	var string := MeshKit.box(_marks, Vector3(3.2, 0.02, 0.02), MeshKit.mat("#e8dcc0"), Vector3(0, 0.3, 0))
	string.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func set_built(on: bool) -> void:
	built = on
	_marks.visible = not on

func prompt(game) -> String:
	if built:
		return ""
	return "Build the palisade %s here (%s)" % ["gate" if gate else "section", game.cost_text(COST)]

func blocked(game) -> String:
	if not game.can_afford(COST):
		return "Needs %s in the stockpile" % game.cost_text(COST)
	return ""

func work_time(_game) -> float:
	return 1.5

func finish(game) -> void:
	if game.spend(COST):
		game.build_palisade(index)
