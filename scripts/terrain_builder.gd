class_name TerrainBuilder
extends RefCounted
## Builds the island ground and the sea as meshes from the height field.

const SAND := Color("#e7cf92")
const WET_SAND := Color("#b59d6a")
const GRASS := Color("#5e9c3c")
const GRASS_DARK := Color("#4a8633")
const GRASS_LIGHT := Color("#77b04a")
const HIGH_GRASS := Color("#3f7a2e")
const ROCK := Color("#736756")
const ROCK_DARK := Color("#5c5245")
const MOUNTAIN_ROCK := Color("#7f776b")
const BASALT := Color("#3e3a37")         # the volcano: dark rock
const BASALT_DARK := Color("#2f2b29")
const ASH := Color("#6d665e")
const LAVA_CRUST := Color("#231d1a")     # cooled lava around the crater
const BLACK_SAND := Color("#4a4642")

const SEA_SHALLOW := Color("#4cc4bb")
const SEA_REEF := Color("#2a8fa6")
const SEA_DEEP := Color("#15406e")

## What colour the ground is at a spot: sand, grass, or bare rock on steep ground.
static func ground_color(hf: HeightField, x: float, z: float, h: float, up: float) -> Color:
	var n := IslandShape.vnoise(x * 0.3 + 40.0, z * 0.3 + 40.0) * 0.75 + IslandShape._hash(roundf(x * 4.0), roundf(z * 4.0)) * 0.25
	var rock := ROCK if n < 0.5 else ROCK_DARK
	if h < 0.0:
		# under the water: sand that darkens into the deep, so nothing odd shows through
		return WET_SAND.lerp(SEA_DEEP.darkened(0.3), clampf(-h / 0.6, 0.0, 1.0))
	if h < 0.16:
		return WET_SAND
	var vd := Vector2(x, z).distance_to(HeightField.VOLCANO)
	if vd < 20.0 and h > 0.16 and hf.sea_dist(x, z) < 2.2 and hf.beach_at(x, z) < 0.4:
		return BLACK_SAND if n < 0.7 else BASALT_DARK      # volcanic shore: black sand and dark rock
	if vd < 17.0 and h > 4.0:
		# the volcano: black crust by the lava, dark basalt up high, grey ash lower down
		if hf.near_lava(x, z) and (hf.is_lava(x, z) or vd < HeightField.RIM_RADIUS + 1.5):
			return LAVA_CRUST
		if h > 8.0 or (up < 0.78 and h > 5.0):
			return BASALT if n < 0.55 else BASALT_DARK
		if h > 5.5:
			return ASH if n < 0.6 else BASALT
	if up < 0.78 and h > 0.3:        # steeper than ~40 degrees: bare rock (cliffs, mountain faces)
		return rock
	if h > 7.5:                      # the mountain top is bare rock, with a few green patches
		return MOUNTAIN_ROCK if n < 0.72 else GRASS_DARK
	if h > 5.5 and n < 0.45:
		return ROCK_DARK
	if h < 0.55 or (hf.beach_at(x, z) > 0.4 and h < 1.3):
		return SAND
	if h > 3.0:
		return HIGH_GRASS if n < 0.6 else GRASS_DARK
	if n < 0.42:
		return GRASS_DARK
	return GRASS if n < 0.7 else GRASS_LIGHT

## One flat colour and one normal per triangle, so the hills read as crisp facets.
static func build_ground(hf: HeightField) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	for j in HeightField.CELLS_Z:
		for i in HeightField.CELLS_X:
			var a := Vector3(hf.grid_x(i), hf.at_cell(i, j), hf.grid_z(j))
			var b := Vector3(hf.grid_x(i + 1), hf.at_cell(i + 1, j), hf.grid_z(j))
			var c := Vector3(hf.grid_x(i), hf.at_cell(i, j + 1), hf.grid_z(j + 1))
			var d := Vector3(hf.grid_x(i + 1), hf.at_cell(i + 1, j + 1), hf.grid_z(j + 1))
			for tri in [[a, b, c], [b, d, c]]:
				var p0: Vector3 = tri[0]
				var p1: Vector3 = tri[1]
				var p2: Vector3 = tri[2]
				var n := (p2 - p0).cross(p1 - p0).normalized()
				if n.y < 0.0:
					n = -n
				var mid := (p0 + p1 + p2) / 3.0
				var col := ground_color(hf, mid.x, mid.z, mid.y, n.y)
				verts.append_array([p0, p1, p2])
				normals.append_array([n, n, n])
				colors.append_array([col, col, col])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normals
	arr[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh

## The sea surface. Colour by depth; alpha marks foam right at the shoreline.
static func build_sea(hf: HeightField, water_level: float) -> ArrayMesh:
	var plane := PlaneMesh.new()
	plane.size = Vector2(420, 360)
	plane.subdivide_width = 240
	plane.subdivide_depth = 200
	var arrays := plane.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colors := PackedColorArray()
	colors.resize(verts.size())
	for k in verts.size():
		var v := verts[k]
		verts[k] = v
		var depth := water_level - hf.at(v.x, v.z)
		# colour by depth; alpha says how see-through the water is there (1.0 = foam)
		var c: Color
		if depth < 0.1:
			c = SEA_SHALLOW
			c.a = 1.0
		elif depth < 0.3:
			c = SEA_SHALLOW.lerp(SEA_REEF, (depth - 0.1) / 0.2)
			c.a = 0.82
		else:
			var t := minf(1.0, (depth - 0.3) / 1.2)
			c = SEA_REEF.lerp(SEA_DEEP, t)
			c.a = lerpf(0.86, 0.975, t)
		colors[k] = c
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

## The HD ground: smooth hills, colours that blend softly from sand to grass to rock.
static func build_ground_smooth(hf: HeightField) -> ArrayMesh:
	var nx := HeightField.CELLS_X + 1
	var nz := HeightField.CELLS_Z + 1
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var dx := HeightField.SIZE_X / HeightField.CELLS_X
	var dz := HeightField.SIZE_Z / HeightField.CELLS_Z
	for j in nz:
		for i in nx:
			var x := hf.grid_x(i)
			var z := hf.grid_z(j)
			var h := hf.at_cell(i, j)
			var hl := hf.at_cell(maxi(i - 1, 0), j)
			var hr := hf.at_cell(mini(i + 1, nx - 1), j)
			var hd := hf.at_cell(i, maxi(j - 1, 0))
			var hu := hf.at_cell(i, mini(j + 1, nz - 1))
			var n := Vector3((hl - hr) / (2.0 * dx), 1.0, (hd - hu) / (2.0 * dz)).normalized()
			verts.append(Vector3(x, h, z))
			normals.append(n)
			var c := ground_color(hf, x, z, h, n.y)
			# soft colour noise so big areas aren't one flat colour
			var k := 0.92 + 0.16 * IslandShape.vnoise(x * 0.8 + 11.0, z * 0.8 + 5.0)
			colors.append(Color(c.r * k, c.g * k, c.b * k))
	var idx := PackedInt32Array()
	for j in nz - 1:
		for i in nx - 1:
			var a := j * nx + i
			var b := a + 1
			var c := a + nx
			var d := c + 1
			idx.append_array([a, b, c, b, d, c])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normals
	arr[Mesh.ARRAY_COLOR] = colors
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh

## Grass tufts spread over the green parts of the island.
## Split into square tiles, so Godot only draws the tiles that are on screen and near the camera.
const GRASS_TILE := 14.0

static func build_grass(hf: HeightField, rng: RandomNumberGenerator, count: int, keep_clear: Array, areas: Array = []) -> Node3D:
	var tiles := {}          # Vector2i -> [transforms, tints]
	var placed := 0
	var tries := 0
	while placed < count and tries < count * 6:
		tries += 1
		var x := rng.randf_range(HeightField.MIN_X, HeightField.MIN_X + HeightField.SIZE_X)
		var z := rng.randf_range(HeightField.MIN_Z, HeightField.MIN_Z + HeightField.SIZE_Z)
		var h := hf.at(x, z)
		if h < 0.62 or h > 7.0 or hf.slope(x, z) > 0.75 or hf.beach_at(x, z) > 0.3 or hf.near_lava(x, z):
			continue
		var clear := true
		for a in areas:
			if Vector2(x - a[0].x, z - a[0].z).length() < a[1]:
				clear = false
				break
		for p in keep_clear:
			if Vector2(x - p.x, z - p.z).length() < 1.2:
				clear = false
				break
		if not clear:
			continue
		var key := Vector2i(floori(x / GRASS_TILE), floori(z / GRASS_TILE))
		if not tiles.has(key):
			tiles[key] = [[], []]
		tiles[key][0].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.4)), Vector3(x, h - 0.02, z)))
		var g := rng.randf_range(0.85, 1.12)
		tiles[key][1].append(Color(g * rng.randf_range(0.95, 1.05), g, g * rng.randf_range(0.9, 1.0)))
		placed += 1
	var root := Node3D.new()
	root.name = "Grass"
	var tuft := _tuft_mesh()
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/grass.gdshader")
	for key in tiles:
		var spots: Array = tiles[key][0]
		var tints: Array = tiles[key][1]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = tuft
		mm.instance_count = spots.size()
		for k in spots.size():
			mm.set_instance_transform(k, spots[k])
			mm.set_instance_custom_data(k, tints[k])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = m
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mmi)
	return root

## How much grass to draw (0..1) and how far from the camera (0 = no limit).
static func set_grass_quality(grass: Node3D, density: float, distance: float) -> void:
	for mmi: MultiMeshInstance3D in grass.get_children():
		var n := mmi.multimesh.instance_count
		mmi.multimesh.visible_instance_count = -1 if density >= 1.0 else int(n * density)
		mmi.visibility_range_end = distance
		mmi.visibility_range_end_margin = 6.0 if distance > 0.0 else 0.0
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF if distance > 0.0 else GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED

## Five thin blades leaning outward.
static func _tuft_mesh() -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	for k in 5:
		var a := k / 5.0 * TAU
		var dir := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-dir.z, 0, dir.x) * 0.035
		var lean := dir * 0.12
		var h := 0.3 + 0.1 * (k % 2)
		var base := dir * 0.03
		verts.append_array([base - side, base + side, base + lean + Vector3(0, h, 0)])
		normals.append_array([Vector3.UP, Vector3.UP, Vector3.UP])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh
