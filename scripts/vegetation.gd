class_name Vegetation
extends Node3D
## Trees, palms, bushes, flowers and rocks from the free model packs in assets/.
## Each kind of model is drawn as one batch (a MultiMesh), so hundreds of trees stay fast.
## Models: Quaternius "Stylized Nature MegaKit" and Kenney "Nature Kit" (both CC0).

const Q := "res://assets/quaternius_nature/"
const K := "res://assets/kenney_nature/"

var hf: HeightField
var rng: RandomNumberGenerator
var keep_clear: Array = []
var clear_areas: Array = []  # [centre Vector3, radius]: whole places to keep free (ruins, chapel, fort)
var _taken := {}             # rough grid of used spots, so big things don't overlap
const TILE := 28.0           # each kind is split into tiles this big, so off-screen tiles aren't drawn
var small_plants: Array[MultiMeshInstance3D] = []   # flowers, ferns, pebbles: these get a draw distance
## Every forest tree you can chop: {file, xf (its place, turn and size), copies: [[multimesh, index, part offset], ...]}.
## Chopping hides its copies in the batch; growing back shows them again.
var forest: Array = []
## Where each beach palm stands (they can be climbed for coconuts).
var palm_spots: Array = []
const CHOPPABLE := ["trees", "mountain trees"]

## Fills the island. keep_clear: spots (Vector3) to leave empty, like the lighthouse.
func populate(height_field: HeightField, random: RandomNumberGenerator, clear: Array) -> void:
	hf = height_field
	rng = random
	keep_clear = clear
	# kind, model files, how many, size range, rule for where it may grow, spacing
	_scatter("palms", [K + "tree_palmTall.glb", K + "tree_palmBend.glb", K + "tree_palmDetailedTall.glb", K + "tree_palmShort.glb", K + "tree_palmDetailedShort.glb"],
		110, Vector2(2.3, 3.1), _near_shore, 2.2, true)
	_scatter("trees", [Q + "CommonTree_1.gltf", Q + "CommonTree_2.gltf", Q + "CommonTree_3.gltf", Q + "CommonTree_4.gltf", Q + "CommonTree_5.gltf"],
		190, Vector2(0.33, 0.5), _inland, 2.6, true)
	_scatter("mountain trees", [Q + "TwistedTree_1.gltf", Q + "TwistedTree_2.gltf", Q + "TwistedTree_3.gltf"],
		35, Vector2(0.17, 0.24), _mountain_side, 2.6, true)
	_scatter("bamboo", [K + "crops_bambooStageB.glb", K + "crops_bambooStageA.glb"], 40, Vector2(3.0, 3.8), _meadow, 1.6, true)
	_scatter("bushes", [Q + "Bush_Common.gltf", Q + "Bush_Common_Flowers.gltf"], 280, Vector2(0.55, 0.95), _grassy, 1.2, false)
	_scatter("ferns", [Q + "Fern_1.gltf", Q + "Plant_1.gltf", Q + "Plant_7.gltf"], 240, Vector2(0.5, 0.9), _grassy, 0.0, false)
	_scatter("flowers", [Q + "Flower_3_Group.gltf", Q + "Flower_4_Group.gltf", Q + "Clover_1.gltf"], 320, Vector2(0.3, 0.5), _meadow, 0.0, false)
	_scatter("rocks", [Q + "Rock_Medium_1.gltf", Q + "Rock_Medium_2.gltf", Q + "Rock_Medium_3.gltf"], 110, Vector2(0.25, 0.6), _rocky, 0.0, false, true)
	_scatter("pebbles", [Q + "Pebble_Round_1.gltf", Q + "Pebble_Round_2.gltf", Q + "Pebble_Round_3.gltf"], 90, Vector2(0.35, 0.7), _on_beach, 0.0, false, true)
	_scatter("sea stacks", [K + "stone_tallB.glb", K + "stone_tallE.glb", K + "stone_tallH.glb", K + "stone_largeA.glb", K + "stone_largeC.glb"],
		30, Vector2(1.6, 3.2), _off_rocky_coast, 3.0, false, true)

# ---------------------------------------------------------------- where things grow

func _near_shore(x: float, z: float, h: float) -> bool:
	if h < 0.4 or h > 1.8 or hf.slope(x, z) > 0.45:
		return false
	# only within a few steps of the sea
	for d in [Vector2(4, 0), Vector2(-4, 0), Vector2(0, 4), Vector2(0, -4)]:
		if hf.at(x + d.x, z + d.y) < 0.1:
			return true
	return hf.beach_at(x, z) > 0.25

func _inland(x: float, z: float, h: float) -> bool:
	return h > 1.0 and h < 6.5 and hf.slope(x, z) < 0.5 and hf.beach_at(x, z) < 0.2

func _mountain_side(x: float, z: float, h: float) -> bool:
	return h > 5.0 and h < 8.5 and hf.slope(x, z) < 0.75

func _grassy(x: float, z: float, h: float) -> bool:
	return h > 0.7 and h < 7.5 and hf.slope(x, z) < 0.7 and hf.beach_at(x, z) < 0.3

func _meadow(x: float, z: float, h: float) -> bool:
	return h > 0.8 and h < 4.5 and hf.slope(x, z) < 0.4 and hf.beach_at(x, z) < 0.2

func _rocky(x: float, z: float, h: float) -> bool:
	if Vector2(x, z).distance_to(HeightField.VOLCANO) < 15.0:
		return false      # the volcano has its own dark rocks
	return (hf.slope(x, z) > 0.9 and h > 0.2) or (h > -0.08 and h < 0.06)

func _on_beach(x: float, z: float, h: float) -> bool:
	return hf.beach_at(x, z) > 0.35 and h > 0.15 and h < 0.9

func _off_rocky_coast(x: float, z: float, h: float) -> bool:
	if h > -0.05 or h < -1.8:
		return false
	# only next to cliffs, not off the beaches
	for d in [Vector2(3.5, 0), Vector2(-3.5, 0), Vector2(0, 3.5), Vector2(0, -3.5), Vector2(2.5, 2.5), Vector2(-2.5, -2.5), Vector2(2.5, -2.5), Vector2(-2.5, 2.5)]:
		var x2: float = x + d.x
		var z2: float = z + d.y
		if hf.at(x2, z2) > 0.8 and hf.beach_at(x2, z2) < 0.2:
			return true
	return false

# ---------------------------------------------------------------- placing

func _scatter(label: String, files: Array, count: int, size: Vector2, grows_here: Callable, spacing: float, sways: bool, tilt := false) -> void:
	var variants: Array = []      # each variant is a list of parts: {mesh, offset}
	for f in files:
		var parts := _parts_from(f, sways)
		if not parts.is_empty():
			variants.append(parts)
	if variants.is_empty():
		push_warning("Vegetation: no models loaded for " + label)
		return
	var lists: Array = []
	for v in variants:
		lists.append([])
	var placed := 0
	var tries := 0
	while placed < count and tries < count * 40:
		tries += 1
		var x := rng.randf_range(HeightField.MIN_X + 2, HeightField.MIN_X + HeightField.SIZE_X - 2)
		var z := rng.randf_range(HeightField.MIN_Z + 2, HeightField.MIN_Z + HeightField.SIZE_Z - 2)
		var h := hf.at(x, z)
		if not grows_here.call(x, z, h):
			continue
		if _blocked(x, z) or hf.near_lava(x, z):
			continue
		if spacing > 0.0:
			var key := Vector2i(floori(x / spacing), floori(z / spacing))
			if _taken.has(key):
				continue
			_taken[key] = true
		var s := rng.randf_range(size.x, size.y)
		var basis := Basis(Vector3.UP, rng.randf() * TAU)
		if tilt:
			basis = basis * Basis(Vector3(1, 0, 0), rng.randf_range(-0.3, 0.3))
		var k := rng.randi() % variants.size()
		lists[k].append(Transform3D(basis.scaled(Vector3.ONE * s), Vector3(x, h - 0.05, z)))
		placed += 1
	var small := label in ["ferns", "flowers", "pebbles", "bushes"]
	for k in variants.size():
		# group this model's copies by tile
		var by_tile := {}
		for t: Transform3D in lists[k]:
			var key := Vector2i(floori(t.origin.x / TILE), floori(t.origin.z / TILE))
			if not by_tile.has(key):
				by_tile[key] = []
			by_tile[key].append(t)
		for key in by_tile:
			var list: Array = by_tile[key]
			var entries: Array = []
			if label == "palms":
				for t in list:
					palm_spots.append((t as Transform3D).origin)
			if label in CHOPPABLE:
				for t in list:
					var e := {"file": files[k], "xf": t, "copies": []}
					forest.append(e)
					entries.append(e)
			for part in variants[k]:
				var mm := MultiMesh.new()
				mm.transform_format = MultiMesh.TRANSFORM_3D
				mm.mesh = part.mesh
				mm.instance_count = list.size()
				for n in list.size():
					mm.set_instance_transform(n, list[n] * part.offset)
					if not entries.is_empty():
						entries[n].copies.append([mm, n, part.offset])
				var mmi := MultiMeshInstance3D.new()
				mmi.name = "%s %d" % [label, k + 1]
				mmi.multimesh = mm
				if small:
					mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					small_plants.append(mmi)
				add_child(mmi)

func _blocked(x: float, z: float) -> bool:
	for a in clear_areas:
		if Vector2(x - a[0].x, z - a[0].z).length() < a[1]:
			return true
	for p in keep_clear:
		if Vector2(x - p.x, z - p.z).length() < 2.6:
			return true
	return false

## Loads a model file and returns all its meshes (leaves get wind), each with its placement inside the file.
static func _parts_from(path: String, sways: bool) -> Array:
	var scene: PackedScene = load(path)
	if scene == null:
		push_warning("Vegetation: can't load " + path)
		return []
	var root := scene.instantiate()
	var parts: Array = []
	for mi: MeshInstance3D in _all_meshes(root):
		var offset: Transform3D = mi.transform
		var p: Node = mi.get_parent()
		while p != null and p != root and p is Node3D:
			offset = (p as Node3D).transform * offset
			p = p.get_parent()
		var mesh: Mesh = mi.mesh.duplicate()
		for i in mesh.get_surface_count():
			var m: Material = mi.get_active_material(i)
			if m == null:
				continue
			var mat_name := m.resource_name.to_lower()
			if _is_leafy(mat_name):
				mesh.surface_set_material(i, _wind_material(m, 0.06 if sways else 0.02))
			elif mat_name == "stone":
				mesh.surface_set_material(i, MeshKit.mat("#7a746a"))   # Kenney sea stacks: weathered grey stone
			elif mat_name.contains("woodbark"):
				mesh.surface_set_material(i, MeshKit.mat("#7a5638"))   # Kenney palm trunks: warm brown
			else:
				mesh.surface_set_material(i, m)
		parts.append({"mesh": mesh, "offset": offset})
	root.free()
	return parts

static func _all_meshes(n: Node, out: Array = []) -> Array:
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		out.append(n)
	for c in n.get_children():
		_all_meshes(c, out)
	return out

static func _is_leafy(material_name: String) -> bool:
	var n := material_name.to_lower()
	return n.contains("leaf") or n.contains("leaves") or n.contains("flower") or n.contains("grass") or n.contains("fern") or n.contains("plant")

static func _wind_material(original: Material, sway: float) -> Material:
	if original is BaseMaterial3D and (original as BaseMaterial3D).albedo_texture != null:
		var tex: Texture2D = (original as BaseMaterial3D).albedo_texture
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/foliage_textured.gdshader")
		m.set_shader_parameter("albedo_tex", tex)
		m.set_shader_parameter("tint", (original as BaseMaterial3D).albedo_color)
		m.set_shader_parameter("sway", sway)
		# the twisted-tree / bush leaves picture is autumn red: make it green
		m.set_shader_parameter("recolor", tex.resource_path.contains("TwistedTree"))
		return m
	# Kenney palms have plain-coloured leaves: give them a palm green that matches the other trees
	return MeshKit.leaves("#4a8f35", 0.05)

## How far away small plants are still drawn (0 = no limit).
func set_small_plant_distance(distance: float) -> void:
	for mmi in small_plants:
		mmi.visibility_range_end = distance
		mmi.visibility_range_end_margin = 6.0 if distance > 0.0 else 0.0
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF if distance > 0.0 else GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED

## One model as its own node (not batched), with the same wind and colours as the forest.
## Used for trees and bamboo the tanod can cut down.
static func single(path: String, sways := true) -> Node3D:
	var n := Node3D.new()
	for part in _parts_from(path, sways):
		var mi := MeshInstance3D.new()
		mi.mesh = part.mesh
		mi.transform = part.offset
		n.add_child(mi)
	return n

## A forest tree is cut down: hide it in its batch (the falling tree is drawn on its own).
static func hide_tree(e: Dictionary) -> void:
	for c in e.copies:
		(c[0] as MultiMesh).set_instance_transform(c[1], Transform3D(Basis().scaled(Vector3.ONE * 0.0001), (e.xf as Transform3D).origin))

## It grew back.
static func show_tree(e: Dictionary) -> void:
	for c in e.copies:
		(c[0] as MultiMesh).set_instance_transform(c[1], (e.xf as Transform3D) * (c[2] as Transform3D))
