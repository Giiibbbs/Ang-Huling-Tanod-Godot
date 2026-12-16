class_name Forge
extends Interactable
## The forge by the volcano cave: the volcano's heat lets you work iron. Three upgrades, one at a time:
##   Iron arrowheads: each of your bolts can hit a second raider close to the first.
##   Better tools:    gathering and building work is 35% faster.
##   Tower bolt tips: watchtowers reload 30% faster.
##   Fire bolts (after Night 5): bolts dipped in coconut oil burst into flame and catch raiders close by.

const UPGRADES := [
	{"key": "arrowheads", "label": "Forge iron arrowheads: your bolts can hit two raiders", "cost": {"iron": 2, "wood": 1}},
	{"key": "tools", "label": "Forge better tools: work 35% faster", "cost": {"iron": 2, "stone": 1}},
	{"key": "tower_tips", "label": "Forge bolt tips for the watchtowers: they reload faster", "cost": {"iron": 3, "scrap": 1}},
	{"key": "fire_bolts", "label": "Make fire bolts (coconut oil): they burst and burn raiders close by",
		"cost": {"iron": 2, "coconut": 2}, "from_day": 6},
]
var done := {}
var _fire: OmniLight3D

func _ready() -> void:
	reach = 2.6
	var clay := MeshKit.mat("#9a4f36")
	# a red clay furnace with a glowing mouth, an anvil on a stump, under a nipa lean-to roof
	MeshKit.box(self, Vector3(1.3, 0.3, 1.2), MeshKit.mat("#6b6560"), Vector3(-0.8, 0.15, 0))
	MeshKit.box(self, Vector3(1.2, 1.0, 1.1), clay, Vector3(-0.8, 0.8, 0))
	MeshKit.cylinder(self, 0.22, 0.32, 1.1, 8, clay, Vector3(-0.8, 1.85, -0.15))
	MeshKit.box(self, Vector3(0.6, 0.45, 0.05), MeshKit.glow("#ff7a2a", 3.5), Vector3(-0.8, 0.7, 0.56))
	for x in [-1.7, 1.5]:
		for z in [-0.8, 0.9]:
			MeshKit.cylinder(self, 0.06, 0.07, 2.4, 6, MeshKit.mat("#6b4e32"), Vector3(x, 1.2, z))
	var roof := MeshKit.box(self, Vector3(3.6, 0.1, 2.3), MeshKit.mat("#b0915a"), Vector3(-0.1, 2.45, 0.05))
	roof.rotation.x = 0.18
	MeshKit.cylinder(self, 0.28, 0.3, 0.55, 8, MeshKit.mat("#6b4e32"), Vector3(0.7, 0.27, 0.1))
	MeshKit.box(self, Vector3(0.55, 0.18, 0.22), MeshKit.mat("#3a3c40"), Vector3(0.7, 0.64, 0.1))
	MeshKit.box(self, Vector3(0.18, 0.1, 0.16), MeshKit.mat("#3a3c40"), Vector3(1.02, 0.66, 0.1))
	_fire = OmniLight3D.new()
	_fire.light_color = Color("#ff8a3a")
	_fire.omni_range = 4.0
	_fire.light_energy = 1.6
	_fire.position = Vector3(-0.8, 0.8, 1.0)
	add_child(_fire)
	var smoke := Fx.fire(0.35, 8)
	smoke.position = Vector3(-0.8, 2.5, -0.15)
	add_child(smoke)

## The next upgrade to offer: the first one not done that is open today (else the first one not done).
func _next(game = null) -> Dictionary:
	var later := {}
	for u in UPGRADES:
		if done.has(u.key):
			continue
		if game == null or game.day_number >= u.get("from_day", 0):
			return u
		if later.is_empty():
			later = u
	return later

func prompt(game) -> String:
	var u := _next(game)
	if u.is_empty():
		return ""
	return "%s (%s)" % [u.label, game.cost_text(u.cost)]

func blocked(game) -> String:
	var u := _next(game)
	if not u.is_empty() and game.day_number < u.get("from_day", 0):
		return "Opens after Night %d" % (u.from_day - 1)
	if not u.is_empty() and not game.can_afford(u.cost):
		return "Needs %s in the stockpile" % game.cost_text(u.cost)
	return ""

func work_time(_game) -> float:
	return 4.0

func motion() -> String:
	return "general/Throw"

func tool_name(game) -> String:
	return "pickaxe" if game.has_tool("pickaxe") else ""

func finish(game) -> void:
	var u := _next(game)
	if u.is_empty() or not game.spend(u.cost):
		return
	done[u.key] = true
	game.chips(global_position + Vector3(0.7, 0.9, 0.1), Color("#ffb060"))
	game.float_text(global_position + Vector3(0, 2.4, 0), "Forged!", Color("#ffd27a"))

func has(key: String) -> bool:
	return done.has(key)
