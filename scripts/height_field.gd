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
const VOLCANO := Vector2(1.5, -25.5)     # centre of the crater
const RIM_RADIUS := 3.2                  # the crater's edge
const RIM_HEIGHT := 12.5
const LAVA_LEVEL := 9.3                 # the glowing lake deep inside the crater
const COAST_SLOPE := 1.05                # near the sea the land can't rise faster than this (no giant walls)
## Where lava spills over the crater rim when the volcano erupts (degrees around the crater; 0 = east, 90 = south).
const FLOW_STARTS := [250.0, 188.0, 22.0, 318.0]
const CHANNEL := 3                       # lava[] value for an old lava gully (walkable; lava runs here in an eruption)
const FLOW_STEP := 0.5

var heights := PackedFloat32Array()
var beach := PackedFloat32Array()
## Where lava is: 0 = none, 1 = lava (can't walk there), 2 = close to lava (nothing grows),
## 3 = an old lava gully (walkable, nothing grows; the eruption's lava runs down it).
var lava := PackedByteArray()
## How far each grid point is from the sea (used to slope the volcano down to the shore).
var sea_distance := PackedFloat32Array()
## The eruption's lava streams, worked out once: for each one, "points" (Vector2 every FLOW_STEP down the stream),
## "widths" (half-widths) and "cells" ({grid index: distance down the stream}).
var flows: Array = []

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

## How far a spot is from the sea.
func sea_dist(x: float, z: float) -> float:
	var i := clampi(roundi((x - MIN_X) / SIZE_X * CELLS_X), 0, CELLS_X)
	var j := clampi(roundi((z - MIN_Z) / SIZE_Z * CELLS_Z), 0, CELLS_Z)
	return sea_distance[j * (CELLS_X + 1) + i]

## Is there lava here? (Nobody can walk on it.)
func is_lava(x: float, z: float) -> bool:
	return _lava_cell(x, z) == 1

## Is this on or close to lava? (Nothing grows there.)
func near_lava(x: float, z: float) -> bool:
	return _lava_cell(x, z) >= 1

## Turns the northern mountain into a volcano: a rough cone with a crater on top that slopes down to the sea
## on every side (real volcanic islands have small rocky cliffs and black sand at the water, not tall walls).
## Only land is changed, so the coastline stays where it is.
func _add_volcano() -> void:
	_measure_sea_distance()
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
			if d > 24.0:
				continue
			var cone: float
			if d < RIM_RADIUS:
				cone = LAVA_LEVEL - 0.8 + pow(d / RIM_RADIUS, 4.0) * (RIM_HEIGHT - LAVA_LEVEL + 0.8)   # the crater bowl
			else:
				cone = RIM_HEIGHT - (d - RIM_RADIUS) * 0.55
				# rough rock: ridges running down the slope, plus bumps
				var a := atan2(off.y, off.x)
				var ridges := sin(a * 9.0 + IslandShape.vnoise(x * 0.2, z * 0.2) * 4.0) * 0.4
				var bumps := (IslandShape.vnoise(x * 0.55 + 7.0, z * 0.55 + 3.0) - 0.5) * 1.2
				cone += (ridges + bumps) * IslandShape.sstep(RIM_RADIUS, RIM_RADIUS + 3.0, d)
			var w := IslandShape.sstep(20.0, 11.0, d) * IslandShape.sstep(0.5, 3.0, h)
			var nh := lerpf(h, cone, w)
			# slope down to the shore: near the sea the land may only be so high
			var reach := IslandShape.sstep(24.0, 16.0, d)
			var cap := 0.5 + sea_distance[k] * COAST_SLOPE
			heights[k] = lerpf(nh, minf(nh, cap), reach)
	# the only lava is the lake inside the crater
	lava.resize(heights.size())
	lava.fill(0)
	for j in CELLS_Z + 1:
		for i in CELLS_X + 1:
			var d := Vector2(grid_x(i), grid_z(j)).distance_to(VOLCANO)
			if d < RIM_RADIUS - 0.4:
				lava[j * (CELLS_X + 1) + i] = 1
			elif d < RIM_RADIUS + 1.0:
				lava[j * (CELLS_X + 1) + i] = 2
	for a in FLOW_STARTS:
		_trace_flow(deg_to_rad(a))

## Follows the ground downhill from the crater rim (lava keeps some of its direction, like a river) until it
## reaches the sea or pools in a hollow, and marks the gully it runs down. A shallow channel is cut into the ground.
func _trace_flow(angle: float) -> void:
	var dir := Vector2(cos(angle), sin(angle))
	var p := VOLCANO + dir * (RIM_RADIUS + 0.2)
	var points := PackedVector2Array([p])
	var lowest := at(p.x, p.y)
	var in_sea := 0.0
	while points.size() < 90:
		var g := -Vector2(at(p.x + 0.3, p.y) - at(p.x - 0.3, p.y), at(p.x, p.y + 0.3) - at(p.x, p.y - 0.3))
		if g.length() > 0.02:
			dir = (dir * 2.0 + g.normalized()).normalized()
		p += dir * FLOW_STEP
		points.append(p)
		var h := at(p.x, p.y)
		lowest = minf(lowest, h)
		if h > lowest + 0.5:          # it would have to run uphill: the lava pools here
			break
		if h < 0.0:
			in_sea += FLOW_STEP
			if in_sea > 1.5:          # a little way into the sea, where it hisses and stops
				break
	var widths := PackedFloat32Array()
	for k in points.size():
		widths.append(lerpf(0.8, 1.9, clampf(k * FLOW_STEP / 16.0, 0.0, 1.0)))
	# the grid points under the stream, and how far down the stream each is
	var cells := {}
	var depth := {}
	for k in points.size() - 1:
		var a := points[k]
		var b := points[k + 1]
		var w := widths[k]
		var i0 := floori((minf(a.x, b.x) - w - MIN_X) / SIZE_X * CELLS_X)
		var i1 := ceili((maxf(a.x, b.x) + w - MIN_X) / SIZE_X * CELLS_X)
		var j0 := floori((minf(a.y, b.y) - w - MIN_Z) / SIZE_Z * CELLS_Z)
		var j1 := ceili((maxf(a.y, b.y) + w - MIN_Z) / SIZE_Z * CELLS_Z)
		for j in range(maxi(j0, 0), mini(j1, CELLS_Z) + 1):
			for i in range(maxi(i0, 0), mini(i1, CELLS_X) + 1):
				var q := Vector2(grid_x(i), grid_z(j))
				var t := clampf((q - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
				var dist := q.distance_to(a.lerp(b, t))
				if dist > w:
					continue
				var idx := j * (CELLS_X + 1) + i
				var along := (k + t) * FLOW_STEP
				if not cells.has(idx) or along < cells[idx]:
					cells[idx] = along
				depth[idx] = maxf(depth.get(idx, 0.0), 1.0 - dist / w)
	var order := []
	for idx in cells:
		if lava[idx] == 0:
			lava[idx] = CHANNEL
			order.append(idx)
		if heights[idx] > 0.3 and cells[idx] > 1.5:
			heights[idx] -= 0.22 * depth[idx]
	order.sort_custom(func(x, y): return cells[x] < cells[y])
	flows.append({"points": points, "widths": widths, "cells": cells, "order": order, "hot": 0,
		"length": (points.size() - 1) * FLOW_STEP})

## Lava reaches every part of stream `f` up to `front` metres down it (they can't be walked on any more).
func heat_flow(f: int, front: float) -> void:
	var fl: Dictionary = flows[f]
	var order: Array = fl.order
	while fl.hot < order.size() and fl.cells[order[fl.hot]] <= front:
		var idx: int = order[fl.hot]
		if lava[idx] == CHANNEL:
			lava[idx] = 1
		fl.hot += 1

## The stream has cooled into black rock: walkable again.
func cool_flow(f: int) -> void:
	var fl: Dictionary = flows[f]
	for idx in fl.order:
		if lava[idx] == 1:
			lava[idx] = CHANNEL
	fl.hot = 0

## Is this in one of the old lava gullies?
func in_channel(x: float, z: float) -> bool:
	return _lava_cell(x, z) == CHANNEL

## Distance from every grid point to the nearest sea point (a quick two-pass distance map).
func _measure_sea_distance() -> void:
	var w := CELLS_X + 1
	var hgt := CELLS_Z + 1
	var step := SIZE_X / CELLS_X
	sea_distance.resize(heights.size())
	for k in heights.size():
		sea_distance[k] = 0.0 if heights[k] < 0.12 else 1e9
	var diag := step * 1.4142
	for j in hgt:
		for i in w:
			var k := j * w + i
			var v := sea_distance[k]
			if i > 0:
				v = minf(v, sea_distance[k - 1] + step)
			if j > 0:
				v = minf(v, sea_distance[k - w] + step)
				if i > 0:
					v = minf(v, sea_distance[k - w - 1] + diag)
				if i < w - 1:
					v = minf(v, sea_distance[k - w + 1] + diag)
			sea_distance[k] = v
	for j in range(hgt - 1, -1, -1):
		for i in range(w - 1, -1, -1):
			var k := j * w + i
			var v := sea_distance[k]
			if i < w - 1:
				v = minf(v, sea_distance[k + 1] + step)
			if j < hgt - 1:
				v = minf(v, sea_distance[k + w] + step)
				if i < w - 1:
					v = minf(v, sea_distance[k + w + 1] + diag)
				if i > 0:
					v = minf(v, sea_distance[k + w - 1] + diag)
			sea_distance[k] = v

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
