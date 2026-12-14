class_name HeightField
extends RefCounted
## The island's heights, loaded from data/island_height.png (traced from the island design picture).
## In that picture, red + green hold the height (16 bits) and blue marks beaches.
## The game asks "how high is the ground here?" through at(x, z).

const MAP_PATH := "res://data/island_height.png"
const MIN_X := -55.125
const MIN_Z := -44.1
const SIZE_X := 110.25
const SIZE_Z := 88.2
const CELLS_X := 276
const CELLS_Z := 221
const LOW := -2.5        # height stored as 0
const HIGH := 14.0       # height stored as 65535
const SEA_FLOOR := -2.4

# ---- the volcano: the mountain in the north, reshaped in code (the picture itself is not changed)
const VOLCANO := Vector2(1.5, -29.5)     # centre of the crater
const RIM_RADIUS := 3.4                  # the crater's edge
const RIM_HEIGHT := 15.0
const LAVA_LEVEL := 12.4                 # the lava lake inside the crater
const FLOW_DIR := Vector2(-0.62, 0.78)   # the lava spills down the south-west side (towards the camera)
const FLOW_LENGTH := 13.0

var heights := PackedFloat32Array()
var beach := PackedFloat32Array()
## Where lava is: 0 = none, 1 = lava (can't walk there), 2 = close to lava (nothing grows).
var lava := PackedByteArray()
## The middle line of the lava stream, from the crater rim down the slope.
var lava_path := PackedVector3Array()

func _init() -> void:
	var img: Image = load(MAP_PATH).get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGB8)
	var data := img.get_data()
	var count := (CELLS_X + 1) * (CELLS_Z + 1)
	assert(img.get_width() == CELLS_X + 1 and img.get_height() == CELLS_Z + 1, "island_height.png has the wrong size")
	heights.resize(count)
	beach.resize(count)
	for k in count:
		var q := data[k * 3] * 256 + data[k * 3 + 1]
		heights[k] = LOW + q / 65535.0 * (HIGH - LOW)
		beach[k] = data[k * 3 + 2] / 255.0
	_add_volcano()

func grid_x(i: int) -> float:
	return MIN_X + SIZE_X * i / CELLS_X

func grid_z(j: int) -> float:
	return MIN_Z + SIZE_Z * j / CELLS_Z

func at_cell(i: int, j: int) -> float:
	return heights[j * (CELLS_X + 1) + i]

func beach_cell(i: int, j: int) -> float:
	return beach[j * (CELLS_X + 1) + i]

## Ground height anywhere (smoothly between grid points). Outside the map it is deep sea.
func at(x: float, z: float) -> float:
	var fx := (x - MIN_X) / SIZE_X * CELLS_X
	var fz := (z - MIN_Z) / SIZE_Z * CELLS_Z
	if fx < 0.0 or fz < 0.0 or fx >= CELLS_X or fz >= CELLS_Z:
		return SEA_FLOOR
	var i := int(fx)
	var j := int(fz)
	var tx := fx - i
	var tz := fz - j
	return lerpf(lerpf(at_cell(i, j), at_cell(i + 1, j), tx), lerpf(at_cell(i, j + 1), at_cell(i + 1, j + 1), tx), tz)

## How much a spot is beach sand (0 to 1).
func beach_at(x: float, z: float) -> float:
	var i := clampi(roundi((x - MIN_X) / SIZE_X * CELLS_X), 0, CELLS_X)
	var j := clampi(roundi((z - MIN_Z) / SIZE_Z * CELLS_Z), 0, CELLS_Z)
	return beach_cell(i, j)

func slope(x: float, z: float) -> float:
	return Vector2(at(x + 0.25, z) - at(x - 0.25, z), at(x, z + 0.25) - at(x, z - 0.25)).length() * 2.0

func is_land(x: float, z: float) -> bool:
	return at(x, z) > 0.25

func _lava_cell(x: float, z: float) -> int:
	var i := clampi(roundi((x - MIN_X) / SIZE_X * CELLS_X), 0, CELLS_X)
	var j := clampi(roundi((z - MIN_Z) / SIZE_Z * CELLS_Z), 0, CELLS_Z)
	return lava[j * (CELLS_X + 1) + i]

## Is there lava here? (Nobody can walk on it.)
func is_lava(x: float, z: float) -> bool:
	return _lava_cell(x, z) == 1

## Is this on or close to lava? (Nothing grows there.)
func near_lava(x: float, z: float) -> bool:
	return _lava_cell(x, z) >= 1

## Turns the northern mountain into a volcano: a steep, rough cone with a crater, a notch in the rim on the
## south-west side, and a groove the lava runs down. Only land is changed, so the coast stays the same.
func _add_volcano() -> void:
	var dir := FLOW_DIR.normalized()
	var side := Vector2(-dir.y, dir.x)
	for j in CELLS_Z + 1:
		for i in CELLS_X + 1:
			var x := grid_x(i)
			var z := grid_z(j)
			var k := j * (CELLS_X + 1) + i
			var h := heights[k]
			if h < 0.5:
				continue
			var off := Vector2(x, z) - VOLCANO
			var d := off.length()
			if d > 20.0:
				continue
			var cone: float
			if d < RIM_RADIUS:
				cone = LAVA_LEVEL - 1.0 + pow(d / RIM_RADIUS, 4.0) * (RIM_HEIGHT - LAVA_LEVEL + 1.0)   # the crater bowl
			else:
				cone = RIM_HEIGHT - (d - RIM_RADIUS) * 0.62
				# rough rock: ridges running down the slope, plus bumps
				var a := atan2(off.y, off.x)
				var ridges := sin(a * 9.0 + IslandShape.vnoise(x * 0.2, z * 0.2) * 4.0) * 0.45
				var bumps := (IslandShape.vnoise(x * 0.55 + 7.0, z * 0.55 + 3.0) - 0.5) * 1.4
				cone += (ridges + bumps) * IslandShape.sstep(RIM_RADIUS, RIM_RADIUS + 3.0, d)
			# the notch and groove where the lava spills over and runs down
			var along := off.dot(dir)
			var across := absf(off.dot(side) - sin(along * 0.45) * 0.8)
			if along > 0.0 and along < RIM_RADIUS + FLOW_LENGTH and across < 1.6:
				var cut := (1.0 - across / 1.6)
				if d < RIM_RADIUS + 1.5:
					cone = minf(cone, LAVA_LEVEL + 0.1 + (1.0 - cut) * 2.0)
				else:
					cone -= cut * 0.5
			var w := IslandShape.sstep(20.0, 11.0, d) * IslandShape.sstep(0.5, 3.0, h)
			heights[k] = lerpf(h, cone, w)
	# the stream's middle line: follows the groove down from the notch
	lava_path = PackedVector3Array()
	var along := RIM_RADIUS - 0.4
	while along < RIM_RADIUS + FLOW_LENGTH:
		var p := VOLCANO + dir * along + side * sin(along * 0.45) * 0.8
		var hp := at(p.x, p.y)
		if hp < 3.0:
			break
		lava_path.append(Vector3(p.x, hp, p.y))
		along += 0.5
	# mark lava cells: the crater lake, and a strip along the stream; "near" cells around them
	lava.resize(heights.size())
	lava.fill(0)
	for j in CELLS_Z + 1:
		for i in CELLS_X + 1:
			var x := grid_x(i)
			var z := grid_z(j)
			var d := Vector2(x, z).distance_to(VOLCANO)
			if d > RIM_RADIUS + FLOW_LENGTH + 4.0:
				continue
			var near := d < RIM_RADIUS + 1.5
			var on := d < RIM_RADIUS - 0.5
			for p in lava_path:
				var e := Vector2(x - p.x, z - p.z).length()
				if e < 0.8:
					on = true
				if e < 2.6:
					near = true
			lava[j * (CELLS_X + 1) + i] = 1 if on else (2 if near else 0)

## The closest flat spot near (tx, tz) whose height is between h_min and h_max.
func nearest_spot(tx: float, tz: float, h_min: float, h_max: float) -> Vector3:
	var best := Vector3(tx, at(tx, tz), tz)
	var best_d := INF
	var x := tx - 8.0
	while x <= tx + 8.0:
		var z := tz - 8.0
		while z <= tz + 8.0:
			var h := at(x, z)
			if h > h_min and h < h_max and slope(x, z) < 0.6:
				var d := Vector2(x - tx, z - tz).length()
				if d < best_d:
					best_d = d
					best = Vector3(x, h, z)
			z += 0.25
		x += 0.25
	return best
