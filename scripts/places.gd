class_name Places
extends Node3D
## The island's named places, each with a reason to go there:
##   Barangay ruins (the open middle): the abandoned village. Houses to search, journal pages.
##   Kapilya (the west hill): the chapel. Fix its bell, and it rings whenever a ship sets out for the island.
##   Old Spanish fort (the south headland): a ruined stone fort. Repair its cannon, and it fires at ships.
##   Mangroves (the pond): fish for food, and the missing fisherman's banca.
## Everything here is made from simple shapes, plus Kenney "Pirate Kit" stone walls, tower and cannon (CC0).

const P := "res://assets/kenney_pirate/"
const CANNON_RANGE := 32.0
const CANNON_RELOAD := 7.0
const CANNON_COST := {"stone": 3, "scrap": 2, "iron": 1}
const BELL_COST := {"scrap": 2}

var game                       # main.gd
var hf: HeightField
var spots := {}                # name -> Vector3 (centre of each place), for markers and keeping trees away
var clear_areas: Array = []    # [centre Vector3, radius]: no trees or bushes here
var bell_ready := false
var cannon_ready := false
var _cannon: Node3D
var _cannon_cooldown := 0.0
var _bell: Node3D
var _bell_swing := 0.0

# a few shared colours
var _wood := MeshKit.mat("#7a5a3a")
var _wood_dark := MeshKit.mat("#5c432c")
var _nipa := MeshKit.mat("#b0915a")
var _weave := MeshKit.mat("#c2a66e")
var _white := MeshKit.mat("#e6dfcf")
var _stone := MeshKit.mat("#a89f88")    # coral stone, like the old Spanish forts

## Builds all the places. Called once by main.gd before the trees are planted.
func build() -> void:
	_barangay(_flat_spot(Vector2(-8, 9), 1.0, 3.5))
	_mangroves(Vector2(10, -5))
	_kapilya(_flat_spot(Vector2(-36, 12), 2.0, 5.0))
	_fort(_headland(Vector2(8, 31)))

## The flattest spot near `near` between heights lo and hi.
func _flat_spot(near: Vector2, lo: float, hi: float) -> Vector3:
	var best := hf.nearest_spot(near.x, near.y, lo, hi)
	var best_s := hf.slope(best.x, best.z)
	for k in 60:
		var a := k * 2.4
		var r := 0.5 + k * 0.12
		var x := near.x + cos(a) * r
		var z := near.y + sin(a) * r
		var h := hf.at(x, z)
		if h < lo or h > hi:
			continue
		var s := hf.slope(x, z) + hf.slope(x + 2, z) + hf.slope(x - 2, z) + hf.slope(x, z + 2) + hf.slope(x, z - 2)
		if s < best_s:
			best_s = s
			best = Vector3(x, h, z)
	return best

## The highest walkable land near `near` (the tip of the south headland).
func _headland(near: Vector2) -> Vector3:
	var best := hf.nearest_spot(near.x, near.y, 1.5, 6.0)
	for k in 80:
		var x := near.x + (k % 9 - 4) * 1.2
		var z := near.y + (k / 9 - 4) * 1.2
		var h := hf.at(x, z)
		if h > best.y and hf.slope(x, z) < 0.5:
			best = Vector3(x, h, z)
	return best

func _ground(x: float, z: float) -> float:
	return hf.at(x, z)

func _model(path: String, at: Vector3, yaw: float, size: float, parent: Node3D = self) -> Node3D:
	var n: Node3D = load(path).instantiate()
	n.position = at
	n.rotation.y = yaw
	n.scale = Vector3.ONE * size
	parent.add_child(n)
	return n

func _page(at: Vector3, id: String) -> void:
	var p := Page.new()
	p.id = id
	p.position = at
	game.add_interactable(p)

# ---------------------------------------------------------------- the barangay ruins

func _barangay(c: Vector3) -> void:
	spots["barangay"] = c
	clear_areas.append([c, 11.0])
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	# houses around a small plaza, some still standing, some fallen in
	var houses := [Vector2(-6, -4), Vector2(-1, -7), Vector2(5, -5), Vector2(7, 2), Vector2(-7, 3), Vector2(2, 7)]
	for i in houses.size():
		var o: Vector2 = houses[i]
		var at := Vector3(c.x + o.x, 0, c.z + o.y)
		at.y = _ground(at.x, at.z)
		var face := atan2(-o.x, -o.y)       # doors face the plaza
		_bahay_kubo(at, face, i)
		var s := Salvage.new()
		s.kind = "house"
		s.uses = 1
		s.contents = [{"wood": 2}, {"scrap": 1}, {"wood": 1, "scrap": 1}][i % 3]
		s.position = at + Vector3(cos(face + PI / 2.0) * 1.6, 0, -sin(face + PI / 2.0) * 1.6)
		game.add_interactable(s)
	# the sari-sari store, with its sign
	var store := Vector3(c.x - 2, 0, c.z + 4)
	store.y = _ground(store.x, store.z)
	_sari_sari(store)
	# the basketball court: a hoop at the edge of the plaza
	var hoop := Vector3(c.x + 3.5, 0, c.z - 0.5)
	hoop.y = _ground(hoop.x, hoop.z)
	_hoop(hoop, -PI / 2.0)
	# the well
	var well := Vector3(c.x - 1.0, _ground(c.x - 1.0, c.z - 1.5), c.z - 1.5)
	MeshKit.cylinder(self, 0.7, 0.75, 0.7, 10, _stone, well + Vector3(0, 0.35, 0))
	MeshKit.cylinder(self, 0.55, 0.55, 0.05, 10, MeshKit.mat("#22313a"), well + Vector3(0, 0.6, 0))
	for x in [-0.6, 0.6]:
		MeshKit.box(self, Vector3(0.1, 1.3, 0.1), _wood, well + Vector3(x, 1.0, 0))
	MeshKit.box(self, Vector3(1.4, 0.1, 0.1), _wood, well + Vector3(0, 1.65, 0))
	# two journal pages here: in the store and at the barangay hall (the biggest house)
	_page(store + Vector3(0, 0.95, 0.9), "nena")
	_page(Vector3(c.x + houses[0].x, _ground(c.x + houses[0].x, c.z + houses[0].y) + 1.05, c.z + houses[0].y), "kagawad")

## A nipa hut on stilts. Variant 0, 3: standing; 1, 4: roof half gone; 2, 5: fallen in.
func _bahay_kubo(at: Vector3, yaw: float, variant: int) -> void:
	var h := Node3D.new()
	h.position = at
	h.rotation.y = yaw
	add_child(h)
	var fallen := variant % 3 == 2
	var floor_y := 0.2 if fallen else 0.85
	for x in [-1.2, 1.2]:
		for z in [-1.0, 1.0]:
			if fallen and x > 0:
				continue
			MeshKit.cylinder(h, 0.07, 0.08, floor_y + 0.1, 6, _wood_dark, Vector3(x, (floor_y + 0.1) / 2.0, z))
	var fl := MeshKit.box(h, Vector3(2.7, 0.12, 2.3), _wood, Vector3(0, floor_y, 0))
	if fallen:
		fl.rotation.z = 0.25
	# woven bamboo walls: three sides, one with a doorway
	if not fallen:
		MeshKit.box(h, Vector3(2.6, 1.3, 0.08), _weave, Vector3(0, floor_y + 0.7, -1.1))
		MeshKit.box(h, Vector3(0.08, 1.3, 2.2), _weave, Vector3(-1.3, floor_y + 0.7, 0))
		if variant % 3 == 0:
			MeshKit.box(h, Vector3(0.08, 1.3, 2.2), _weave, Vector3(1.3, floor_y + 0.7, 0))
		MeshKit.box(h, Vector3(0.9, 1.3, 0.08), _weave, Vector3(-0.85, floor_y + 0.7, 1.1))
		MeshKit.box(h, Vector3(0.9, 1.3, 0.08), _weave, Vector3(0.85, floor_y + 0.7, 1.1))
		# the steep nipa roof
		for s in [-1, 1]:
			if variant % 3 == 1 and s > 0:
				continue
			var r := MeshKit.box(h, Vector3(3.1, 0.12, 1.75), _nipa, Vector3(0, floor_y + 1.75, s * 0.62))
			r.rotation.x = s * 0.72
		# stairs up to the door
		var st := MeshKit.box(h, Vector3(0.7, 0.06, 0.9), _wood, Vector3(0, floor_y * 0.5, 1.55))
		st.rotation.x = -0.75
	else:
		# the roof lies on the ground
		var r := MeshKit.box(h, Vector3(3.0, 0.12, 2.0), _nipa, Vector3(0.4, 0.45, 0.2))
		r.rotation = Vector3(0.15, 0.3, -0.35)
		MeshKit.box(h, Vector3(1.6, 0.9, 0.08), _weave, Vector3(-0.5, 0.45, -1.0)).rotation.z = 0.4

func _sari_sari(at: Vector3) -> void:
	var s := Node3D.new()
	s.position = at
	add_child(s)
	MeshKit.box(s, Vector3(2.4, 1.6, 1.8), _weave, Vector3(0, 0.8, 0))
	MeshKit.box(s, Vector3(2.0, 0.6, 0.06), MeshKit.mat("#2a2420"), Vector3(0, 1.0, 0.92))      # the open window
	MeshKit.box(s, Vector3(2.2, 0.08, 0.5), _wood, Vector3(0, 0.68, 1.1))                         # the counter
	var roof := MeshKit.box(s, Vector3(2.8, 0.08, 2.4), MeshKit.mat("#8a4a34"), Vector3(0, 1.75, 0.15))   # rusty GI sheet roof
	roof.rotation.x = -0.12
	MeshKit.box(s, Vector3(1.9, 0.42, 0.06), MeshKit.mat("#f2e9d0"), Vector3(0, 2.15, 0.95))
	var sign := Label3D.new()
	sign.text = "SARI-SARI STORE"
	sign.font_size = 40
	sign.pixel_size = 0.006
	sign.modulate = Color("#b8322a")
	sign.outline_size = 0
	sign.position = Vector3(0, 2.15, 0.99)
	s.add_child(sign)

func _hoop(at: Vector3, yaw: float) -> void:
	var b := Node3D.new()
	b.position = at
	b.rotation.y = yaw
	add_child(b)
	MeshKit.cylinder(b, 0.06, 0.07, 3.0, 8, MeshKit.mat("#3c4a52"), Vector3(0, 1.5, 0))
	MeshKit.box(b, Vector3(1.1, 0.75, 0.05), _white, Vector3(0, 3.0, 0.25))
	var ring := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.2
	t.outer_radius = 0.24
	ring.mesh = t
	ring.material_override = MeshKit.mat("#d35a2a")
	ring.position = Vector3(0, 2.75, 0.5)
	b.add_child(ring)

# ---------------------------------------------------------------- the kapilya

func _kapilya(c: Vector3) -> void:
	spots["kapilya"] = c
	clear_areas.append([c, 6.0])
	# face the island's middle
	var yaw := atan2(-c.x, -c.z)
	var k := Node3D.new()
	k.position = c + Vector3(0, -0.15, 0)
	k.rotation.y = yaw
	add_child(k)
	MeshKit.box(k, Vector3(3.6, 0.3, 6.2), _stone, Vector3(0, 0.15, 0))                     # stone base
	MeshKit.box(k, Vector3(3.2, 2.6, 5.6), _white, Vector3(0, 1.6, -0.1))                   # whitewashed walls
	for s in [-1, 1]:                                                                         # red GI roof
		var r := MeshKit.box(k, Vector3(2.2, 0.1, 6.0), MeshKit.mat("#9a3b2c"), Vector3(s * 0.95, 3.35, -0.1))
		r.rotation.z = -s * 0.55
	MeshKit.box(k, Vector3(1.0, 1.7, 0.06), MeshKit.mat("#4a3020"), Vector3(0, 1.15, 2.67))  # door
	for z in [-1.5, 0.5]:                                                                     # windows
		for s in [-1, 1]:
			MeshKit.box(k, Vector3(0.06, 0.8, 0.5), MeshKit.mat("#6a8fb0"), Vector3(s * 1.62, 2.0, z))
	# the bell tower in front, with the cross on top
	MeshKit.box(k, Vector3(1.4, 4.6, 1.4), _white, Vector3(0, 2.6, 3.4))
	MeshKit.box(k, Vector3(1.5, 0.12, 1.5), _stone, Vector3(0, 4.95, 3.4))
	var roof := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 1.05
	cone.height = 1.2
	cone.radial_segments = 4
	roof.mesh = cone
	roof.material_override = MeshKit.mat("#9a3b2c")
	roof.position = Vector3(0, 5.6, 3.4)
	roof.rotation.y = PI / 4.0
	k.add_child(roof)
	MeshKit.box(k, Vector3(0.08, 0.9, 0.08), MeshKit.mat("#3a3a3a"), Vector3(0, 6.55, 3.4))
	MeshKit.box(k, Vector3(0.5, 0.08, 0.08), MeshKit.mat("#3a3a3a"), Vector3(0, 6.7, 3.4))
	MeshKit.box(k, Vector3(0.9, 1.0, 1.5), MeshKit.mat("#2a2420"), Vector3(0, 4.25, 3.4))    # the bell opening
	_bell = Node3D.new()
	_bell.position = Vector3(0, 4.6, 3.4)
	k.add_child(_bell)
	MeshKit.cylinder(_bell, 0.18, 0.34, 0.55, 10, MeshKit.mat("#9a7a3a", "", false), Vector3(0, -0.3, 0))
	# candles that glow at night
	var candle := OmniLight3D.new()
	candle.light_color = Color("#ffc070")
	candle.omni_range = 4.0
	candle.light_energy = 0.0
	candle.position = Vector3(0, 1.4, 2.9)
	k.add_child(candle)
	game.parols.append(candle)
	var front := c + Vector3(sin(yaw), 0, cos(yaw)) * 4.6
	var fix := Spot.new()
	fix.label = "Fix the kapilya bell (%s)" % game.cost_text(BELL_COST)
	fix.cost = BELL_COST
	fix.work = 3.0
	fix.position = Vector3(front.x, _ground(front.x, front.z), front.z)
	fix.reach = 3.0
	fix.on_done = func() -> void:
		bell_ready = true
		ring_bell()
		game.float_text(fix.position + Vector3(0, 3, 0), "The bell rings again!", Color("#fff1b0"))
		game.task_progress("bell")
	game.add_interactable(fix)
	_page(c + Vector3(sin(yaw), 0, cos(yaw)) * 2.9 + Vector3(0, 0.1, 0), "sacristan")

## The bell swings and rings (for now silently: sound comes later).
func ring_bell() -> void:
	_bell_swing = 3.0

# ---------------------------------------------------------------- the old Spanish fort

func _fort(c: Vector3) -> void:
	spots["fort"] = c
	clear_areas.append([c, 7.0])
	# the open sea is the way the land falls away; the fort faces it
	var down := Vector2(hf.at(c.x - 2, c.z) - hf.at(c.x + 2, c.z), hf.at(c.x, c.z - 2) - hf.at(c.x, c.z + 2))
	if down.length() < 0.01:
		down = Vector2(c.x, c.z)
	down = down.normalized()
	var yaw := atan2(down.x, down.y)
	var f := Node3D.new()
	f.position = c + Vector3(0, -0.25, 0)
	f.rotation.y = yaw
	add_child(f)
	var walls: Array = []
	# a broken square of stone walls, sea side highest; a gate on the land side
	for i in 5:
		if i == 2:
			continue                                       # a gap where the wall fell
		walls.append(_model(P + "castle-wall.glb", Vector3(-2.4 + i * 1.2, 0, 2.6), 0.0, 0.6, f))
	for i in 3:
		walls.append(_model(P + "castle-wall.glb", Vector3(-3.0, 0, 1.6 - i * 1.2), PI / 2.0, 0.6, f))
		if i != 1:
			walls.append(_model(P + "castle-wall.glb", Vector3(3.0, 0, 1.6 - i * 1.2), PI / 2.0, 0.6, f))
	walls.append(_model(P + "castle-gate.glb", Vector3(0, 0, -1.6), 0.0, 0.6, f))
	var bastion := _model(P + "tower-base.glb", Vector3(0, 0, 1.0), 0.0, 0.9, f)
	walls.append(bastion)
	var aged := MeshKit.mat("#a89f88")
	for w in walls:
		MeshKit.paint_all(w, aged)
	# the old cannon on the bastion, pointing out to sea, rusted until repaired
	_cannon = _model(P + "cannon.glb", Vector3(0, 1.8, 1.0), 0.0, 0.85, f)
	MeshKit.paint_all(_cannon, MeshKit.mat("#6b4a3a"))
	var fix := Spot.new()
	fix.label = "Repair the old cannon (%s)" % game.cost_text(CANNON_COST)
	fix.cost = CANNON_COST
	fix.work = 4.0
	fix.position = c
	fix.reach = 3.2
	fix.on_done = func() -> void:
		cannon_ready = true
		MeshKit.paint_all(_cannon, MeshKit.mat("#2e3236"))
		game.float_text(c + Vector3(0, 3.5, 0), "The cannon is ready. It fires at ships in range.", Color("#fff1b0"))
		game.task_progress("cannon")
	game.add_interactable(fix)
	_page(f.to_global(Vector3(-2.0, 0.35, -0.6)), "plaque")

# ---------------------------------------------------------------- the mangroves and the pond

func _mangroves(near: Vector2) -> void:
	# find the pond: the lowest inland water near `near`
	var pond := Vector3(near.x, hf.at(near.x, near.y), near.y)
	for k in 200:
		var x := near.x + (k % 20 - 10) * 0.6
		var z := near.y + (k / 20 - 5) * 1.0
		if hf.at(x, z) < pond.y:
			pond = Vector3(x, hf.at(x, z), z)
	spots["mangroves"] = pond
	clear_areas.append([pond, 7.0])
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	# mangrove trees on stilt roots along the water's edge
	var placed := 0
	for k in 120:
		if placed >= 14:
			break
		var a := rng.randf() * TAU
		var r := rng.randf_range(2.0, 7.5)
		var x := pond.x + cos(a) * r
		var z := pond.z + sin(a) * r
		var h := hf.at(x, z)
		if h < -0.1 or h > 0.9:
			continue
		_mangrove(Vector3(x, maxf(h, game.WATER_LEVEL - 0.05), z), rng)
		placed += 1
	# lily pads on the water
	var pad := MeshKit.mat("#4f8a3a")
	for k in 26:
		var a := rng.randf() * TAU
		var r := rng.randf_range(0.5, 4.0)
		var x := pond.x + cos(a) * r
		var z := pond.z + sin(a) * r
		if hf.at(x, z) > game.WATER_LEVEL - 0.05:
			continue
		var p := MeshKit.cylinder(self, 0.28, 0.28, 0.02, 8, pad, Vector3(x, game.WATER_LEVEL + 0.02, z))
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# a little fishing platform, and the fishing spot
	var edge := hf.nearest_spot(pond.x + 3.0, pond.z + 2.0, 0.2, 1.2)
	var to_water := Vector2(pond.x - edge.x, pond.z - edge.z).normalized()
	var deck := Node3D.new()
	deck.position = edge + Vector3(to_water.x * 1.0, 0, to_water.y * 1.0)
	deck.position.y = game.WATER_LEVEL + 0.25
	deck.rotation.y = atan2(to_water.x, to_water.y)
	add_child(deck)
	MeshKit.box(deck, Vector3(1.4, 0.08, 2.2), _wood, Vector3.ZERO)
	for x in [-0.6, 0.6]:
		for z in [-0.9, 0.9]:
			MeshKit.cylinder(deck, 0.05, 0.05, 0.9, 6, _wood_dark, Vector3(x, -0.4, z))
	var fish := Spot.new()
	fish.label = "Fish"
	fish.work = 4.0
	fish.uses = 3
	fish.gives = {"fish": 1}
	fish.position = deck.position
	fish.reach = 2.4
	game.add_interactable(fish)
	game.fishing_spot = fish
	# the missing fisherman's banca, half sunk among the roots
	# (pulled up on the bank at the pond's edge, so you can reach it)
	var bank := pond
	for k in 96:
		var a := PI + k * 0.37          # start on the west side, spiral out
		var r := 2.0 + k * 0.08
		var x := pond.x + cos(a) * r
		var z := pond.z + sin(a) * r
		var h := hf.at(x, z)
		if h > 0.15 and h < 2.5 and hf.slope(x, z) < 1.0 and game._reachable(game.stockpile.position, Vector3(x, h, z)):
			bank = Vector3(x, h, z)
			break
	var into := Vector2(pond.x - bank.x, pond.z - bank.z).normalized()
	var banca := _model(P + "boat-row-small.glb", Vector3(bank.x + into.x * 0.9, game.WATER_LEVEL - 0.15, bank.z + into.y * 0.9), atan2(into.x, into.y), 0.75)
	banca.rotation.z = 0.2
	_page(Vector3(bank.x - into.x * 0.4, bank.y + 0.05, bank.z - into.y * 0.4), "isko")

func _mangrove(at: Vector3, rng: RandomNumberGenerator) -> void:
	var m := Node3D.new()
	m.position = at
	m.rotation.y = rng.randf() * TAU
	add_child(m)
	var root := MeshKit.mat("#4e3a2a")
	var lift := rng.randf_range(0.8, 1.1)
	for k in 6:
		var a := k * TAU / 6.0
		var leg := MeshKit.cylinder(m, 0.03, 0.05, lift * 1.3, 5, root, Vector3(cos(a) * 0.35, lift * 0.45, sin(a) * 0.35))
		leg.rotation = Vector3(sin(a) * 0.5, 0, -cos(a) * 0.5)
	MeshKit.cylinder(m, 0.08, 0.1, 1.2, 6, root, Vector3(0, lift + 0.5, 0))
	var crown := Vegetation.single(Vegetation.Q + "CommonTree_3.gltf", true)
	crown.scale = Vector3.ONE * rng.randf_range(0.22, 0.28)
	crown.position = Vector3(0, lift - 0.2, 0)
	m.add_child(crown)

# ---------------------------------------------------------------- every frame: the cannon and the bell

func _process(delta: float) -> void:
	if _bell_swing > 0.0:
		_bell_swing -= delta
		_bell.rotation.x = sin(_bell_swing * 9.0) * 0.5 * clampf(_bell_swing, 0.0, 1.0)
	if not cannon_ready or game.boats.is_empty():
		return
	_cannon_cooldown -= delta
	if _cannon_cooldown > 0.0:
		return
	var from := _cannon.global_position + Vector3(0, 0.5, 0)
	var best: Node3D = null
	var best_d := CANNON_RANGE
	for b in game.boats:
		if is_instance_valid(b) and not b.sinking and not b.targeted and not b.unsinkable:
			var d := Vector2(b.global_position.x - from.x, b.global_position.z - from.z).length()
			if d < best_d:
				best_d = d
				best = b
	if best == null:
		return
	_cannon_cooldown = CANNON_RELOAD
	var aim := Vector2(best.global_position.x - from.x, best.global_position.z - from.z)
	_cannon.global_rotation.y = atan2(aim.x, aim.y)
	_fire(from, best)

## A cannonball arcs out to the ship and sinks it.
func _fire(from: Vector3, ship: Node3D) -> void:
	ship.targeted = true
	var ball: Node3D = load(P + "cannon-ball.glb").instantiate()
	ball.scale = Vector3.ONE * 0.5
	ball.position = from
	get_parent().add_child(ball)
	Fx._burst(get_parent(), from, 10, 0.8, 0.7, Vector2(0.5, 1.5), 40, Vector3(0, 0.5, 0),
		[Color(0.9, 0.9, 0.85, 0.6), Color(0.7, 0.7, 0.7, 0)], Vector2(0.6, 1.6), 0.0, false, 0.2, Fx.tex("smoke_04"))
	var to := ship.global_position + Vector3(0, 0.6, 0)
	var t := 0.0
	var tw := ball.create_tween()
	tw.tween_method(func(k: float) -> void:
		ball.position = from.lerp(to, k) + Vector3(0, sin(k * PI) * 5.0, 0), 0.0, 1.0, 1.2)
	tw.tween_callback(func() -> void:
		ball.queue_free()
		if is_instance_valid(ship) and not ship.sinking:
			ship.hit())
