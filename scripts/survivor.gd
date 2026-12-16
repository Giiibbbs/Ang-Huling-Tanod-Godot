class_name Survivor
extends Interactable
## A villager who hid on the island. Found by day (F to talk), they follow you to the camp. With a hut of their own,
## give them a job by tapping F on them again (it cycles):
##   Gatherer: walks to the trees and boulders near the camp and brings wood and stone to the stockpile.
##   Farmer:   plants and harvests the garden and the rice paddies; the harvest goes to the stockpile.
##   Builder:  rebuilds broken palisade sections (wood) and repairs the radio (scrap) from the stockpile.
##   Guard:    stands by the camp's gate with a torch and shoots raiders that come near (slower than you).
## Each eats one food every morning; hungry survivors work at half speed. Raiders can kill them at night.
## Models: KayKit "Adventurers" by Kay Lousberg (CC0), placeholders for now.

signal died(s: Survivor)

const JOBS := ["gatherer", "farmer", "builder", "guard"]
const JOB_NAMES := {"": "no job yet", "gatherer": "Gatherer", "farmer": "Farmer", "builder": "Builder", "guard": "Guard"}
const SPEED := 3.6
const MAX_HP := 100.0
const GUARD_RANGE := 10.0
const GUARD_RELOAD := 3.0

var who := ""                  # their name
var story := ""                # what they say when found
var model := "Mage"
var game                       # main.gd
var state := "hiding"          # hiding, following, camp, dead
var job := ""
var home: Node3D               # their hut (a HutSlot) once built
var hp := MAX_HP
var hungry := false
var guard_post := Vector3.ZERO
var _anim: AnimationPlayer
var _label := Label3D.new()
var _doing := ""
var _target := Vector3.INF     # where they're walking to
var _task := Callable()        # what to do when they get there
var _task_time := 0.0
var _carry := {}               # what a gatherer is bringing back
var _cooldown := 0.0
var _torch: OmniLight3D

func _ready() -> void:
	reach = 2.0
	var body: Node3D = load("res://assets/kaykit_adventurers/%s.glb" % model).instantiate()
	body.scale = Vector3.ONE * 0.72
	add_child(body)
	_anim = CharacterAnims.attach(body)
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 40
	_label.outline_size = 8
	_label.pixel_size = 0.01
	_label.position = Vector3(0, 2.0, 0)
	add_child(_label)
	_torch = OmniLight3D.new()
	_torch.light_color = Color("#ffb060")
	_torch.omni_range = 6.0
	_torch.light_energy = 0.0
	_torch.position = Vector3(0.3, 1.4, 0.3)
	add_child(_torch)
	_show_label()
	_play("general/Idle_A")

func _show_label() -> void:
	match state:
		"hiding":
			_label.text = "?"
			_label.modulate = Color("#ffe27a")
		"following":
			_label.text = who
			_label.modulate = Color.WHITE
		"camp":
			var line: String = JOB_NAMES[job] if home else "needs a hut"
			_label.text = "%s\n%s%s" % [who, line, "  (hungry)" if hungry else ""]
			_label.modulate = Color("#c8ffb0") if home and job != "" else Color("#ffe0a0")

func _play(name: String) -> void:
	if _doing != name:
		_doing = name
		_anim.play(name, 0.15)

# ---------------------------------------------------------------- talking (F)

func prompt(_game) -> String:
	match state:
		"hiding":
			return "Talk to the person hiding here"
		"camp":
			if home == null:
				return ""
			return "%s: change job (now %s)" % [who, JOB_NAMES[job]]
	return ""

func work_time(_game) -> float:
	return 0.0

func finish(g) -> void:
	match state:
		"hiding":
			state = "following"
			g.survivor_found(self)
		"camp":
			var i := JOBS.find(job)
			job = JOBS[(i + 1) % JOBS.size()]
			_target = Vector3.INF
			_task = Callable()
			_carry = {}
			if job == "guard":
				guard_post = g.guard_post_for(self)
			g.float_text(global_position + Vector3(0, 2.6, 0), "%s is now a %s" % [who, JOB_NAMES[job].to_lower()], Color("#c8ffb0"))
	_show_label()

# ---------------------------------------------------------------- every frame

func _process(delta: float) -> void:
	if state == "dead" or state == "hiding":
		return
	_torch.light_energy = 1.4 * game.night if job == "guard" else 0.0
	var speed := 0.5 if hungry else 1.0
	if state == "following":
		var t: Vector3 = game.tanod.global_position
		var d := Vector2(t.x - position.x, t.z - position.z)
		if d.length() > 22.0 or game.hf.at(position.x, position.z) < 0.2:
			# fell far behind (a cliff, the water): catches up
			position = Vector3(t.x - d.normalized().x * 2.0, 0, t.z - d.normalized().y * 2.0)
			position.y = game.hf.at(position.x, position.z)
		elif d.length() > 2.0:
			_walk_toward(t, delta, 1.15)
		else:
			_play("general/Idle_A")
		if game.at_camp(global_position) and game.at_camp(t):
			state = "camp"
			game.survivor_arrived(self)
			_show_label()
		return
	# at camp
	if home == null or job == "":
		_idle_near(game.camp_center + Vector3(sin(get_instance_id()) * 2.5, 0, cos(get_instance_id()) * 2.5), delta)
		return
	match job:
		"guard":
			_guard(delta, speed)
		_:
			if _task.is_valid():
				_do_task(delta, speed)
			else:
				_pick_task()
				if not _task.is_valid():
					_idle_near(home.global_position + Vector3(1.2, 0, 1.2), delta)

## Walk in a straight line (the island is mostly open); returns true on arrival.
func _walk_toward(t: Vector3, delta: float, speed_mul := 1.0) -> bool:
	var d := Vector2(t.x - position.x, t.z - position.z)
	if d.length() < 0.6:
		return true
	var step := d.normalized() * SPEED * speed_mul * delta
	var nx := position.x + step.x
	var nz := position.z + step.y
	if game.hf.at(nx, nz) > 0.2 and not game.hf.is_lava(nx, nz):
		position.x = nx
		position.z = nz
	else:
		# water or lava ahead: slip sideways
		var side := Vector2(-step.y, step.x)
		if game.hf.at(position.x + side.x, position.z + side.y) > 0.2:
			position.x += side.x
			position.z += side.y
	position.y = game.hf.at(position.x, position.z)
	rotation.y = lerp_angle(rotation.y, atan2(d.x, d.y), 0.2)
	_play("move/Running_A" if speed_mul > 1.0 else "move/Walking_A")
	return false

func _idle_near(p: Vector3, delta: float) -> void:
	if Vector2(p.x - position.x, p.z - position.z).length() > 1.0:
		_walk_toward(p, delta)
	else:
		_play("general/Idle_A")

## Choose the next piece of work for this job; sets _target and _task.
func _pick_task() -> void:
	match job:
		"gatherer":
			if not _carry.is_empty():
				_target = game.stockpile.global_position
				_task = func() -> void:
					for k in _carry:
						game.stock[k] += _carry[k]
					game.stockpile.show_stock(game.stock)
					game.float_text(global_position + Vector3(0, 2.4, 0), "%s brought %s" % [who, game.cost_text(_carry)], Color("#c8ffb0"))
					_carry = {}
				_task_time = 0.5
				return
			if game.phase != game.Phase.DAY:
				return
			var r = game.nearest_resource(game.camp_center, ["tree", "stone"], 26.0)
			if r == null:
				return
			_target = r.global_position
			_task = func() -> void:
				if is_instance_valid(r) and r.uses > 0:
					var k: String = ResourceNode.KINDS[r.kind].gives
					_carry = {k: ResourceNode.KINDS[r.kind].amount}
					r.uses -= 1
					if r.uses <= 0 and r.kind == "tree":
						r._fall(game)
			_task_time = 4.0
		"farmer":
			if game.phase != game.Phase.DAY:
				return
			for p in game.farm.plots:
				if p.age < 0 or p.ripe():
					_target = p.global_position
					_task = func() -> void:
						if p.age < 0:
							p.age = 0
						elif p.ripe():
							game.stock[p.crop] += Plot.CROPS[p.crop].gives
							game.float_text(p.global_position + Vector3(0, 1.6, 0), "%s harvested %d %s" % [who, Plot.CROPS[p.crop].gives, p.crop], Color("#c8ffb0"))
							p.age = -1
						p._show()
					_task_time = 3.0
					return
		"builder":
			for slot in game.palisade_slots():
				if not slot.built and game.can_afford(PalisadeSlot.COST):
					_target = slot.global_position
					_task = func() -> void:
						if not slot.built and game.spend(PalisadeSlot.COST):
							game.build_palisade(slot.index)
					_task_time = 3.0
					return
			if game.radio.hp < Radio.MAX_HP - 10.0 and game.can_afford(Radio.REPAIR_COST):
				_target = game.radio.global_position + Vector3(1.2, 0, 0.6)
				_task = func() -> void:
					if game.spend(Radio.REPAIR_COST):
						game.radio.hp = minf(Radio.MAX_HP, game.radio.hp + Radio.REPAIR)
						game.float_text(game.radio.global_position + Vector3(0, 2.0, 0), "%s repaired the radio" % who, Color("#c8ffb0"))
				_task_time = 3.0

func _do_task(delta: float, speed: float) -> void:
	if _target != Vector3.INF:
		if not _walk_toward(_target, delta * speed):
			return
		_target = Vector3.INF
	_task_time -= delta * speed
	_play("general/Use_Item")
	if _task_time <= 0.0:
		var t := _task
		_task = Callable()
		t.call()

func _guard(delta: float, speed: float) -> void:
	if not _walk_toward(guard_post, delta):
		return
	_cooldown -= delta * speed
	var e = game.nearest_enemy(global_position, GUARD_RANGE)
	if e and _cooldown <= 0.0 and e is Raider:
		_cooldown = GUARD_RELOAD
		var d := Vector2(e.global_position.x - position.x, e.global_position.z - position.z)
		rotation.y = atan2(d.x, d.y)
		_play("general/Throw")
		_anim.seek(0.0, true)
		game.fire_bolt(global_position + Vector3(0, 1.2, 0), e)
	elif _cooldown < GUARD_RELOAD - 0.8:
		_play("general/Idle_A")

# ---------------------------------------------------------------- danger

## Hit by raiders at night.
func damage(amount: float) -> void:
	if state == "dead" or state == "hiding" or game.god_mode:
		return
	hp -= amount
	if hp <= 0.0:
		state = "dead"
		_label.visible = false
		_torch.light_energy = 0.0
		_play("general/Death_A")
		var tw := create_tween()
		tw.tween_interval(2.0)
		tw.tween_callback(func() -> void: visible = false)
		died.emit(self)

## Retrying a night: back to how they were at dusk.
func restore(at: Vector3, was_state: String) -> void:
	state = was_state
	hp = MAX_HP
	visible = true
	_label.visible = true
	position = at
	_task = Callable()
	_target = Vector3.INF
	_doing = ""
	_play("general/Idle_A")
	_show_label()

func set_hungry(h: bool) -> void:
	hungry = h
	_show_label()

func refresh() -> void:
	_show_label()
