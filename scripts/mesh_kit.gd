class_name MeshKit
extends RefCounted
## Small helpers for building the low-poly look from simple shapes.
## Every mesh is made "flat shaded": each triangle gets one normal,
## so the faces read as crisp facets instead of smooth blobs.

static var _materials := {}

## A matte colour material. Shared, so every "#c0443a" is the same material.
static func mat(color: String, emission := "", unshaded := false) -> StandardMaterial3D:
	var key := color + "|" + emission + "|" + str(unshaded)
	if _materials.has(key):
		return _materials[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(color)
	m.roughness = 0.85
	if emission != "":
		m.emission_enabled = true
		m.emission = Color(emission)
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_materials[key] = m
	return m

## A glowing, unlit material for lamps and lanterns (it also makes the glow effect bloom).
static func glow(color: String, strength := 2.0) -> StandardMaterial3D:
	var key := "glow|" + color + "|" + str(strength)
	if _materials.has(key):
		return _materials[key]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(color)
	m.emission_enabled = true
	m.emission = Color(color)
	m.emission_energy_multiplier = strength
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_materials[key] = m
	return m

## Turns any mesh into a flat-shaded copy, with every face pointing outward.
static func flat(mesh: Mesh) -> ArrayMesh:
	var arrays := mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	if idx.is_empty():
		for i in verts.size():
			idx.append(i)
	var center := Vector3.ZERO
	for v in verts:
		center += v
	center /= max(1, verts.size())
	return _flat_from(verts, idx, center)

static func _flat_from(verts: PackedVector3Array, idx: PackedInt32Array, center: Vector3) -> ArrayMesh:
	var out_v := PackedVector3Array()
	var out_n := PackedVector3Array()
	var t := 0
	while t + 2 < idx.size():
		var a := verts[idx[t]]
		var b := verts[idx[t + 1]]
		var c := verts[idx[t + 2]]
		t += 3
		var n := (c - a).cross(b - a)
		if n.length_squared() < 1e-12:
			continue
		n = n.normalized()
		if n.dot((a + b + c) / 3.0 - center) < 0.0:
			# this face points inward: flip it
			n = -n
			var tmp := b
			b = c
			c = tmp
		out_v.append_array([a, b, c])
		out_n.append_array([n, n, n])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = out_v
	arr[Mesh.ARRAY_NORMAL] = out_n
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m

## Smooth shapes (the HD look) or crisp facets (the old low-poly look).
static var smooth := true

## A shape placed as a child of parent.
static func add(parent: Node3D, mesh: Mesh, material: Material, pos := Vector3.ZERO, shadow := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh if smooth else flat(mesh)
	mi.material_override = material
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

static func box(parent: Node3D, size: Vector3, material: Material, pos := Vector3.ZERO) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return add(parent, b, material, pos)

static func cylinder(parent: Node3D, top: float, bottom: float, h: float, sides: int, material: Material, pos := Vector3.ZERO) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	c.radial_segments = sides
	c.rings = 1
	return add(parent, c, material, pos)

## A round shape: tree crowns, heads, rocks. Fewer sides = rougher (rocks), more = softer.
static func lump(parent: Node3D, radius: float, material: Material, pos := Vector3.ZERO, sides := 14) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0
	s.radial_segments = sides
	s.rings = maxi(3, sides / 2)
	return add(parent, s, material, pos)

## A 2D outline pushed out into a solid (boat hulls, parol stars). The outline is in x/y; depth goes along z.
static func extrude(outline: PackedVector2Array, depth: float) -> ArrayMesh:
	var verts := PackedVector3Array()
	var idx := PackedInt32Array()
	var tris := Geometry2D.triangulate_polygon(outline)
	var n := outline.size()
	for p in outline:
		verts.append(Vector3(p.x, p.y, depth * 0.5))
	for p in outline:
		verts.append(Vector3(p.x, p.y, -depth * 0.5))
	for k in range(0, tris.size(), 3):
		idx.append_array([tris[k], tris[k + 1], tris[k + 2]])
		idx.append_array([tris[k] + n, tris[k + 2] + n, tris[k + 1] + n])
	for i in n:
		var j := (i + 1) % n
		idx.append_array([i, j, i + n, j, j + n, i + n])
	return _flat_from(verts, idx, Vector3.ZERO)

## Leaves and crowns that sway in the wind.
static func leaves(color: String, sway := 0.06) -> ShaderMaterial:
	var key := "leaves|" + color + "|" + str(sway)
	if _materials.has(key):
		return _materials[key]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/foliage.gdshader")
	m.set_shader_parameter("albedo", Color(color))
	m.set_shader_parameter("sway", sway)
	_materials[key] = m
	return m

## A rough rock: a lumpy, flat-faceted stone (rocks look better with facets even in HD).
static func rock(parent: Node3D, radius: float, material: Material, pos := Vector3.ZERO) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 1.6
	s.radial_segments = 7
	s.rings = 4
	var mi := MeshInstance3D.new()
	mi.mesh = flat(s)
	mi.material_override = material
	mi.position = pos
	parent.add_child(mi)
	return mi

## Kenney's wood colours look pinkish next to the other packs: repaint them a warm brown.
## Any material whose name contains a key of `colors` gets that colour instead.
static func repaint(node: Node, colors: Dictionary) -> void:
	if node is MeshInstance3D and (node as MeshInstance3D).mesh:
		var mi := node as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i)
			if m == null:
				continue
			var n := m.resource_name.to_lower()
			for key in colors:
				if n.contains(key):
					mi.set_surface_override_material(i, mat(colors[key]))
					break
	for c in node.get_children():
		repaint(c, colors)

## Gives every mesh in a model one material (e.g. make Kenney's beige stones grey like the island's rocks).
static func paint_all(node: Node, material: Material) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).material_override = material
	for c in node.get_children():
		paint_all(c, material)

const WOOD_COLORS := {"woodinner": "#d9b98a", "woodbark": "#7a5638", "wood": "#8a6a44"}
