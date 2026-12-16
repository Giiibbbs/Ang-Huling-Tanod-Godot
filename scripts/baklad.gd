class_name Baklad
extends Interactable
## A baklad: a bamboo fish trap set in the shallows off a beach. Build it once (wood); every morning there is
## a catch waiting in it. Tap F to take the fish.

const COST := {"wood": 4}
const CATCH := 2
var built := false
var fish := 0
var _trap := Node3D.new()

func _ready() -> void:
	reach = 2.6
	add_child(_trap)
	var b := Structures.bamboo()
	# a V of bamboo stakes opening toward the sea, with a little pen at the point
	for side in [-1, 1]:
		for k in 6:
			var x: float = side * (0.3 + k * 0.35)
			MeshKit.cylinder(_trap, 0.04, 0.05, 1.1, 5, b, Vector3(x, 0.2, 0.3 + k * 0.35))
	for k in 8:
		var a := k * TAU / 8.0
		MeshKit.cylinder(_trap, 0.04, 0.05, 1.1, 5, b, Vector3(cos(a) * 0.45, 0.2, sin(a) * 0.45 - 0.2))
	_trap.visible = false
	var post := MeshKit.cylinder(self, 0.05, 0.05, 0.8, 5, b, Vector3(0, 0.1, 0))
	post.name = "mark"

func new_day() -> void:
	if built:
		fish = CATCH

func prompt(game) -> String:
	if not built:
		return "Build a baklad fish trap here (%s)" % game.cost_text(COST)
	if fish > 0:
		return "Take the catch from the baklad (%d fish)" % fish
	return ""

func blocked(game) -> String:
	if not built and not game.can_afford(COST):
		return "Needs %s in the stockpile" % game.cost_text(COST)
	if built and game.room() < fish:
		return "Your hands are full. Drop it off at the stockpile by the hut."
	return ""

func work_time(_game) -> float:
	return 3.0 if not built else 1.0

func finish(game) -> void:
	if not built:
		if game.spend(COST):
			built = true
			_trap.visible = true
			game.float_text(global_position + Vector3(0, 1.6, 0), "Baklad built: a catch every morning", Color("#c8ffb0"))
		return
	game.carry_add("fish", fish)
	fish = 0
