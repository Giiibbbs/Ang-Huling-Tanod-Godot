class_name IslandPaths
extends RefCounted
## Walking routes for raiders. The island is split into 1x1 squares; squares in the sea, on steep
## slopes, or under a barricade are blocked. A* (AStarGrid2D) finds the shortest way around them.

const CELL := 1.0
const MAX_SLOPE := 1.2       # steeper than this is a cliff

var hf: HeightField
var grid := AStarGrid2D.new()
var _deck := {}              # squares that are walkable above the water (the dock), with their height

func _init(height_field: HeightField) -> void:
	hf = height_field
	grid.region = Rect2i(0, 0, ceili(HeightField.SIZE_X / CELL), ceili(HeightField.SIZE_Z / CELL))
	grid.cell_size = Vector2(CELL, CELL)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for j in grid.region.size.y:
		for i in grid.region.size.x:
			var c := Vector2i(i, j)
			var p := cell_center(c)
			var walkable := hf.at(p.x, p.z) > 0.3 and hf.slope(p.x, p.z) < MAX_SLOPE and not hf.is_lava(p.x, p.z)
			grid.set_point_solid(c, not walkable)

func cell_of(p: Vector3) -> Vector2i:
	return Vector2i(floori((p.x - HeightField.MIN_X) / CELL), floori((p.z - HeightField.MIN_Z) / CELL))

func cell_center(c: Vector2i) -> Vector3:
	return Vector3(HeightField.MIN_X + (c.x + 0.5) * CELL, 0.0, HeightField.MIN_Z + (c.y + 0.5) * CELL)

func _inside(c: Vector2i) -> bool:
	return grid.region.has_point(c)

## Ground height for walkers: the dock deck where there is one, else the terrain.
func height_at(x: float, z: float) -> float:
	var c := cell_of(Vector3(x, 0, z))
	if _deck.has(c):
		return _deck[c]
	return hf.at(x, z)

## Makes a straight strip walkable at a fixed height (used for the dock).
func add_deck(from: Vector3, to: Vector3, height: float) -> void:
	var steps := int(from.distance_to(to) / (CELL * 0.5)) + 1
	for k in steps + 1:
		var c := cell_of(from.lerp(to, float(k) / steps))
		if _inside(c):
			_deck[c] = height
			grid.set_point_solid(c, false)

## Blocks (or frees) the squares in a circle, for barricades.
func set_blocked(center: Vector3, radius: float, blocked: bool) -> void:
	var c0 := cell_of(center)
	var r := ceili(radius / CELL)
	for dj in range(-r, r + 1):
		for di in range(-r, r + 1):
			var c := c0 + Vector2i(di, dj)
			if _inside(c) and cell_center(c).distance_to(Vector3(center.x, 0, center.z)) <= radius:
				if blocked:
					grid.set_point_solid(c, true)
				else:
					var p := cell_center(c)
					grid.set_point_solid(c, not (_deck.has(c) or (hf.at(p.x, p.z) > 0.3 and hf.slope(p.x, p.z) < MAX_SLOPE and not hf.is_lava(p.x, p.z))))

## The nearest walkable square to a point.
func _nearest_open(c: Vector2i) -> Vector2i:
	if _inside(c) and not grid.is_point_solid(c):
		return c
	for r in range(1, 12):
		for dj in range(-r, r + 1):
			for di in range(-r, r + 1):
				var n := c + Vector2i(di, dj)
				if _inside(n) and not grid.is_point_solid(n):
					return n
	return c

## A list of points to walk from `from` to `to`. If the way is blocked, it goes as far as it can
## (so raiders end up at the barricade in their way). Returns [] if there is no way at all.
func route(from: Vector3, to: Vector3) -> PackedVector3Array:
	var a := _nearest_open(cell_of(from))
	var b := _nearest_open(cell_of(to))
	var cells := grid.get_id_path(a, b, true)
	var out := PackedVector3Array()
	for c in cells:
		var p := cell_center(c)
		p.y = height_at(p.x, p.z)
		out.append(p)
	return out
