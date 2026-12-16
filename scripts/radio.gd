class_name Radio
extends Interactable
## The radio: proof to the world that someone is still holding on.
## Raiders try to wreck it. If it goes silent, the night is lost.
## Hold F next to it to repair it with scrap from the stockpile (+20 each).

signal destroyed
const MAX_HP := 100.0
## 1 = full damage; 0.5 once sandbags are stacked around it.
var armor := 1.0
const REPAIR := 20.0
const REPAIR_COST := {"scrap": 1}

var hp := MAX_HP
var invincible := false     # admin god mode
var _light := OmniLight3D.new()
var _bulb: StandardMaterial3D
var _time := 0.0
var _dead := false

func _ready() -> void:
	var wood := MeshKit.mat("#6b4a2e")
	MeshKit.box(self, Vector3(1.0, 0.08, 0.6), wood, Vector3(0, 0.7, 0))            # little table
	for x in [-0.42, 0.42]:
		for z in [-0.24, 0.24]:
			MeshKit.box(self, Vector3(0.07, 0.7, 0.07), wood, Vector3(x, 0.35, z))
	MeshKit.box(self, Vector3(0.6, 0.34, 0.32), MeshKit.mat("#3c4a3a"), Vector3(0, 0.92, 0))   # the radio set
	MeshKit.box(self, Vector3(0.5, 0.12, 0.02), MeshKit.mat("#c9b98a"), Vector3(0, 0.98, 0.17))  # dial
	MeshKit.cylinder(self, 0.015, 0.02, 2.6, 6, MeshKit.mat("#9a9ba1"), Vector3(0.2, 2.2, 0))  # antenna
	_bulb = MeshKit.glow("#ff3b30", 4.0).duplicate()
	MeshKit.lump(self, 0.06, _bulb, Vector3(0.2, 3.52, 0), 6)
	_light.light_color = Color("#ff5a4a")
	_light.light_energy = 0.8
	_light.omni_range = 4.0
	_light.position = Vector3(0.2, 3.5, 0)
	add_child(_light)

func damage(amount: float) -> void:
	if _dead or invincible:
		return
	hp = maxf(0.0, hp - amount * armor)
	if hp <= 0.0:
		_dead = true
		_light.light_energy = 0.0
		_bulb.emission_energy_multiplier = 0.0
		destroyed.emit()

## Back on the air (retrying a lost night).
func revive(to_hp: float) -> void:
	hp = to_hp
	_dead = false

func _process(delta: float) -> void:
	if _dead:
		return
	_time += delta
	# blinks; blinks faster and redder when badly hurt
	var speed := lerpf(1.2, 6.0, 1.0 - hp / MAX_HP)
	var on := 0.5 + 0.5 * sin(_time * TAU * speed)
	_bulb.emission_energy_multiplier = 1.0 + on * 4.0
	_light.light_energy = 0.3 + on * 0.8

func prompt(game) -> String:
	if _dead or hp >= MAX_HP:
		return ""
	return "Repair the radio (%s: +%d)" % [game.cost_text(REPAIR_COST), int(REPAIR)]

func blocked(game) -> String:
	if not game.can_afford(REPAIR_COST):
		return "Repairs need scrap in the stockpile"
	return ""

func work_time(_game) -> float:
	return 2.0

func finish(game) -> void:
	if game.spend(REPAIR_COST):
		hp = minf(MAX_HP, hp + REPAIR)
		game.float_text(global_position + Vector3(0, 2.0, 0), "Radio repaired +%d" % int(REPAIR), Color("#c8ffb0"))

func focus() -> Vector3:
	return global_position + Vector3(0, 0.9, 0)
