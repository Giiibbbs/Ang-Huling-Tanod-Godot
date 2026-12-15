class_name LapuShrine
extends Interactable
## The stone of Lapu-Lapu on the south-east islet (reach it by banca). Leave one offering a day: anything you carry.
## With three offerings, on the seventh night his spirit rises once to drive the Kordan away.

const NEEDED := 3
var offerings := 0
var offered_day := 0

func _ready() -> void:
	reach = 2.4

func prompt(game) -> String:
	if offerings >= NEEDED:
		return ""
	return "Leave an offering for Lapu-Lapu (%d/%d)" % [offerings, NEEDED]

func blocked(game) -> String:
	if offered_day == game.day_number:
		return "You already left an offering today. Come back tomorrow."
	if game.carried() == 0:
		return "Bring something to offer: carry a fish, wood, anything."
	return ""

func work_time(_game) -> float:
	return 2.0

func finish(game) -> void:
	# a fish if you have one, otherwise the first thing in your hands
	var give := "fish" if game.carry.fish > 0 else ""
	if give == "":
		for k in game.RESOURCE_KINDS:
			if game.carry[k] > 0:
				give = k
				break
	game.carry[give] -= 1
	offerings += 1
	offered_day = game.day_number
	var more := "His spirit will stand with you on the seventh night." if offerings >= NEEDED else "%d more to go." % (NEEDED - offerings)
	game.float_text(global_position + Vector3(0, 2.2, 0), "Offering left (%s). %s" % [give, more], Color("#ffd27a"))
	game.lapu_glow(offerings)
