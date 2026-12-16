class_name SpikeTrap
extends Interactable
## Patibong: a pit of sharpened bamboo hidden under leaves. The first raider to step on it falls in (a brute is only
## wounded). Then it has to be reset with F (1 wood). Raiders don't see it, so it doesn't change their path.

const RESET_COST := {"wood": 1}
const TRIGGER := 1.0
var game
var armed := true
var _spikes := Node3D.new()
var _cover: MeshInstance3D

func _ready() -> void:
	reach = 2.0
	MeshKit.box(self, Vector3(1.6, 0.04, 1.6), MeshKit.mat("#3a2a1c"), Vector3(0, 0.02, 0))          # the dug pit
	add_child(_spikes)
	var b := Structures.bamboo()
	for k in 9:
		MeshKit.cylinder(_spikes, 0.0, 0.05, 0.55, 5, b, Vector3(-0.5 + (k % 3) * 0.5, 0.0, -0.5 + (k / 3) * 0.5))
	_cover = MeshKit.box(self, Vector3(1.5, 0.05, 1.5), MeshKit.mat("#6b8a3a"), Vector3(0, 0.07, 0))   # leaves on top
	_show()

func _show() -> void:
	_cover.visible = armed
	_spikes.position.y = -0.3 if armed else 0.15

func _process(_delta: float) -> void:
	if not armed or game == null:
		return
	for r in game.raiders:
		if is_instance_valid(r) and not r.dead and Vector2(r.position.x - position.x, r.position.z - position.z).length() < TRIGGER:
			armed = false
			_show()
			r.hit()
			game.float_text(global_position + Vector3(0, 1.6, 0), "Patibong!", Color("#ffd27a"))
			return

func prompt(game_) -> String:
	return "" if armed else "Reset the spike trap (%s)" % game_.cost_text(RESET_COST)

func blocked(game_) -> String:
	if not armed and not game_.can_afford(RESET_COST):
		return "Needs %s in the stockpile" % game_.cost_text(RESET_COST)
	return ""

func work_time(_game) -> float:
	return 1.5

func finish(game_) -> void:
	if game_.spend(RESET_COST):
		armed = true
		_show()
