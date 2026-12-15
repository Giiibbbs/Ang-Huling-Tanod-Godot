class_name Spot
extends Interactable
## A simple place to do something with F: repair the cannon, fix the bell, fish...
## It can cost things from the stockpile, give things into your hands, and run some code when done.

var label := ""
var cost := {}          # taken from the stockpile
var gives := {}         # put into the tanod's hands
var work := 2.0         # seconds of work
var uses := 1           # how many times it can be done (fishing: per day)
var on_done: Callable
var _max_uses := 1

func _ready() -> void:
	_max_uses = uses

func prompt(_game) -> String:
	return label if uses > 0 else ""

func blocked(game) -> String:
	if not cost.is_empty() and not game.can_afford(cost):
		return "Needs %s in the stockpile" % game.cost_text(cost)
	var n := 0
	for k in gives:
		n += gives[k]
	if game.room() < n:
		return "Your hands are full. Drop it off at the stockpile by the hut."
	return ""

func work_time(_game) -> float:
	return work

func finish(game) -> void:
	if not cost.is_empty() and not game.spend(cost):
		return
	for k in gives:
		game.carry_add(k, gives[k])
	uses -= 1
	if on_done.is_valid():
		on_done.call()

## A new day: can be done again (fishing).
func refill() -> void:
	uses = _max_uses
