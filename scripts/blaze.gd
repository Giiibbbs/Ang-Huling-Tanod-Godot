class_name Blaze
extends Interactable
## A fire started by a flaming arrow, on a watchtower, a wooden wall or the radio.
## It eats away at what it's on (a watchtower burns down in 25 seconds) until you put it out (F),
## or a villager at the camp gets to it.

const TOWER_BURN := 25.0
const WALL_DAMAGE := 0.5        # per second, to Bakod and palisade sections
const RADIO_DAMAGE := 0.6       # per second
const VILLAGER_TIME := 8.0      # a villager at the camp puts it out after this long

var target: Node3D
var _time := 0.0
var _fire: GPUParticles3D
var _light := OmniLight3D.new()

func _ready() -> void:
	reach = 2.8
	_fire = Fx.fire(1.1, 26)
	_fire.position.y = 2.6 if target is Watchtower else 0.8     # a watchtower burns at the top
	add_child(_fire)
	_light.light_color = Color("#ff7a2a")
	_light.light_energy = 2.5
	_light.omni_range = 6.0
	_light.position.y = _fire.position.y + 0.8
	add_child(_light)

func prompt(_game) -> String:
	return "Put out the fire!"

func work_time(_game) -> float:
	return 0.9

func finish(game) -> void:
	game.put_out(self)

func focus() -> Vector3:
	return global_position + Vector3(0, 1.2, 0)

func _process(delta: float) -> void:
	if not is_instance_valid(target):
		queue_free()
		return
	_time += delta
	global_position = target.global_position
	_light.light_energy = 2.2 + sin(_time * 9.0) * 0.4
	var game = get_parent()
	if target is Barricade:
		(target as Barricade).damage(WALL_DAMAGE * delta)
	elif target is Radio:
		if game.phase == game.Phase.NIGHT:
			(target as Radio).damage(RADIO_DAMAGE * delta)
	elif target is Watchtower and _time > TOWER_BURN:
		game.burn_down(target)
		return
	if _time > VILLAGER_TIME:
		var who = game.villager_near(global_position, 12.0)
		if who != null:
			game.put_out(self, who.who)
