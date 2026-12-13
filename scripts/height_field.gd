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

var heights := PackedFloat32Array()
var beach := PackedFloat32Array()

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
