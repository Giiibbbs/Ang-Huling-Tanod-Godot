class_name IslandShape
extends RefCounted
## Noise helpers used for colour variation and small random choices.
## (It also still holds the first island's height formula, from v0.1-v0.2. The island now comes
## from data/island_height.png, see height_field.gd.)

static func _hash(x: float, z: float) -> float:
	var s := sin(x * 127.1 + z * 311.7) * 43758.5453
	return s - floor(s)

static func vnoise(x: float, z: float) -> float:
	var x0 := floorf(x)
	var z0 := floorf(z)
	var fx := x - x0
	var fz := z - z0
	var sx := fx * fx * (3.0 - 2.0 * fx)
	var sz := fz * fz * (3.0 - 2.0 * fz)
	var a := _hash(x0, z0)
	var b := _hash(x0 + 1.0, z0)
	var c := _hash(x0, z0 + 1.0)
	var d := _hash(x0 + 1.0, z0 + 1.0)
	return a + (b - a) * sx + (c - a) * sz + (a - b - c + d) * sx * sz

static func _fbm(x: float, z: float) -> float:
	return vnoise(x * 0.18, z * 0.18) * 0.55 + vnoise(x * 0.4 + 7.0, z * 0.4 + 3.0) * 0.3 + vnoise(x * 0.9 + 2.0, z * 0.9 + 9.0) * 0.15

static func blob(x: float, z: float, cx: float, cz: float, rx: float, rz: float) -> float:
	var dx := (x - cx) / rx
	var dz := (z - cz) / rz
	return exp(-(dx * dx + dz * dz))

static func sstep(a: float, b: float, x: float) -> float:
	var t := clampf((x - a) / (b - a), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)

## Above 0 is land. With bays = false the coves are filled in (used for the sea floor).
static func land_value(x: float, z: float, bays := true) -> float:
	var v := blob(x, z, 0, 0, 16, 9.5) + blob(x, z, -8, 2, 9, 6.5) * 0.55 + blob(x, z, 8, -1, 9, 6) * 0.55
	v += blob(x, z, -15, 7, 6.5, 1.9) * 0.8      # the lighthouse point, reaching south-west
	v += blob(x, z, 15, -5.5, 4.5, 3) * 0.45     # the east shoulder facing the islet
	if bays:
		v -= blob(x, z, -3, 7.4, 4.6, 2.7) * 1.45    # the south bay, the main landing beach
		v -= blob(x, z, -13.2, -1.6, 3, 2.6) * 1.6   # the stone cove in the west
		v -= blob(x, z, 11.5, 6.2, 3.1, 2.4) * 1.4   # the south-east cove
	v += (_fbm(x, z) - 0.5) * 0.32                 # ragged coastline
	v += blob(x, z, 22.5, -11, 3.2, 2.4) * 0.95    # the islet, across a narrow channel
	return v - 0.5

## How much a spot is a gentle beach instead of a cliff (0 to 1).
static func beachness(x: float, z: float) -> float:
	return minf(1.0, blob(x, z, -3, 5.2, 6.5, 3) + blob(x, z, 11.5, 4.6, 4.5, 3) + blob(x, z, 17, -6, 3.8, 3.2) * 1.2 + blob(x, z, 22.5, -11, 4, 3))

## How much a spot belongs to the stone cove (0 to 1).
static func stone_cove(x: float, z: float) -> float:
	return sstep(0.15, 0.6, blob(x, z, -13.2, -1.6, 5, 4.2))

static func height(x: float, z: float) -> float:
	var v := land_value(x, z)
	if v < 0.0:
		# the sea floor ignores the coves, so they stay shallow lagoons
		v = minf(-0.001, maxf(v, land_value(x, z, false) - 0.28))
		# a shallow reef shelf, then a drop to deep water
		var reef := -0.02 + v * 0.4 if v > -0.16 else -0.085 + (v + 0.16) * 5.0
		return maxf(-2.2, reef)
	var b := beachness(x, z)
	var north := sstep(-2, -8, z) * (1.0 - b)          # the north side is cliffs
	var h := 0.2 + v * 2.2 * (1.0 - b * 0.8) + north * sstep(0, 0.06, v) * 1.6
	h += blob(x, z, -3, -3, 5.5, 3.8) * 3.6 + blob(x, z, 7, -3, 4.5, 3.2) * 2.7 + blob(x, z, 2, -4, 9, 4) * 0.8   # two hills
	h += blob(x, z, -19, 7.6, 2, 1.3) * 1.4 + blob(x, z, 22.5, -11, 1.6, 1.2) * 0.7                               # lighthouse rock, islet top
	var sc := stone_cove(x, z)
	if sc > 0.0:
		h += sstep(0, 0.12, v) * sc * 2.6   # rock walls around the stone cove
	return h
