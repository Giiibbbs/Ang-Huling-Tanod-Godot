class_name Farm
extends Node3D
## Food and the forge, spread over the island:
##   Kamote and gabi garden: six plots just outside the camp's west gate.
##   Rice paddies: four flooded fields in the flat lowlands next to the pond.
##   Coconuts: climb the beach palms (one coconut a day each).
##   Baklad fish traps: build one off each beach; a catch is waiting every morning.
##   The forge: by the volcano's iron cave. Iron arrowheads, better tools, watchtower bolt tips.
## Food (fish, kamote, gabi, rice, coconut) goes to the stockpile; one at breakfast makes the tanod busog.

var game                       # main.gd
var hf: HeightField
var plots: Array = []          # Plot
var baklads: Array = []        # Baklad
var palms: Array = []          # Spot (coconuts)
var forge: Forge
var clear_areas: Array = []    # [centre, radius]: keep trees off the fields

## Everything except the palms (those come after the trees are planted).
func build(camp_center: Vector3, pond: Vector3, ore: Vector3) -> void:
	_garden(camp_center)
	_paddies(pond)
	_baklads()
	_forge(ore)

func _flat(near: Vector2, size: float) -> Vector3:
	# the flattest dry spot near `near` that has room for a field of `size`
	var best := Vector3.INF
	var best_s := INF
	for k in 90:
		var a := k * 2.4
		var r := k * 0.18
		var x := near.x + cos(a) * r
		var z := near.y + sin(a) * r
		var h := hf.at(x, z)
		if h < 0.5 or h > 6.0 or hf.near_lava(x, z) or game._in_place(Vector3(x, h, z)):
			continue
		var s := 0.0
		for d in [Vector2(size, 0), Vector2(-size, 0), Vector2(0, size), Vector2(0, -size)]:
			s += absf(hf.at(x + d.x, z + d.y) - h)
			if hf.at(x + d.x, z + d.y) < 0.4:
				s += 10.0
		if s < best_s:
			best_s = s
			best = Vector3(x, h, z)
	return best

## The highest ground under a square field.
func _top(x: float, z: float, half: float) -> float:
	var h := hf.at(x, z)
	for d in [Vector2(half, half), Vector2(-half, half), Vector2(half, -half), Vector2(-half, -half), Vector2(half, 0), Vector2(-half, 0), Vector2(0, half), Vector2(0, -half)]:
		h = maxf(h, hf.at(x + d.x, z + d.y))
	return h

func _garden(camp: Vector3) -> void:
	var at := _flat(Vector2(camp.x - 13.0, camp.z + 2.0), 3.0)
	clear_areas.append([at, 5.0])
	for k in 6:
		var p := Plot.new()
		p.crop = "kamote" if k < 3 else "gabi"
		var x := at.x - 2.2 + (k % 3) * 2.2
		var z := at.z - 1.1 + (k / 3) * 2.2
		p.position = Vector3(x, _top(x, z, 0.9) - 0.04, z)
		game.add_interactable(p)
		plots.append(p)
	# a little bamboo fence and a scarecrow-ish post with a salakot hat
	var b := Structures.bamboo()
	var post := MeshKit.cylinder(self, 0.05, 0.05, 1.6, 6, b, at + Vector3(4.0, 0.8, 0))
	post.name = "scare"
	var hat := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.4
	cone.height = 0.25
	hat.mesh = cone
	hat.material_override = MeshKit.mat("#c9a96a")
	hat.position = at + Vector3(4.0, 1.7, 0)
	add_child(hat)

func _paddies(pond: Vector3) -> void:
	# the flattest lowland next to the pond, on the side away from the steep banks
	var at := Vector3.INF
	for side in [Vector2(0, 9), Vector2(-9, 4), Vector2(9, 4), Vector2(0, -9)]:
		at = _flat(Vector2(pond.x + side.x, pond.z + side.y), 3.5)
		if at != Vector3.INF:
			break
	clear_areas.append([at, 6.0])
	for k in 4:
		var p := Plot.new()
		p.crop = "rice"
		var x := at.x - 1.6 + (k % 2) * 3.2
		var z := at.z - 1.6 + (k / 2) * 3.2
		p.position = Vector3(x, _top(x, z, 1.5) - 0.02, z)      # level with the highest corner, so no ground pokes through
		game.add_interactable(p)
		plots.append(p)

func _baklads() -> void:
	for beach in game.BEACHES:
		var out: Vector2 = beach.normalized()
		var at := Vector3.INF
		for k in 30:
			var d := 1.0 + k * 0.4
			for s in [0.0, 2.5, -2.5]:
				var x: float = beach.x + out.x * d - out.y * s
				var z: float = beach.y + out.y * d + out.x * s
				var h := hf.at(x, z)
				# shallow water, with dry sand close enough to reach it from
				if h < 0.05 and h > -0.7 and hf.at(x - out.x * 2.0, z - out.y * 2.0) > 0.25:
					at = Vector3(x, game.WATER_LEVEL - 0.2, z)
					break
			if at != Vector3.INF:
				break
		if at == Vector3.INF:
			continue
		var b := Baklad.new()
		b.position = at
		b.rotation.y = atan2(out.x, out.y)
		game.add_interactable(b)
		baklads.append(b)

func _forge(ore: Vector3) -> void:
	# a flat, reachable spot a few steps from the iron cave
	var at := ore
	for k in 60:
		var a := k * 2.4
		var r := 3.0 + k * 0.08
		var x := ore.x + cos(a) * r
		var z := ore.z + sin(a) * r
		var h := hf.at(x, z)
		if h > 0.5 and hf.slope(x, z) < 0.5 and not hf.near_lava(x, z) and game._reachable(game.stockpile.position, Vector3(x, h, z)):
			at = Vector3(x, h, z)
			break
	forge = Forge.new()
	forge.position = at
	forge.rotation.y = 0.0      # its glowing mouth faces south, toward the camera
	clear_areas.append([at, 3.0])
	game.add_interactable(forge)
	# move the volcano's tall rocks out of the way so the forge can be seen
	for rock in game.volcano.get_children():
		if rock is MeshInstance3D and Vector2(rock.position.x - at.x, rock.position.z - at.z).length() < 4.0:
			rock.queue_free()

## Every palm near the beach can be climbed for a coconut (one a day each).
func add_palms(spots: Array) -> void:
	for p in spots:
		var s := Spot.new()
		s.label = "Climb for a coconut"
		s.work = 2.5
		s.gives = {"coconut": 1}
		s.position = p
		s.reach = 1.8
		game.add_interactable(s)
		palms.append(s)

## Morning: crops grow, palms have a new coconut, the traps hold a catch.
func new_day() -> void:
	for p in plots:
		p.grow()
	for s in palms:
		s.refill()
	for b in baklads:
		b.new_day()
