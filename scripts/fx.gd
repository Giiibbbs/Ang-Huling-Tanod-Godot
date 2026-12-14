class_name Fx
extends RefCounted
## One-shot visual effects: explosions, splashes, the crossbow bolt, and the ship wakes.
## Particles use a soft round dot made in code, so no image files are needed.

static var _dot: GradientTexture2D

## A soft round dot (white in the middle, fading out to the edge).
static func dot() -> Texture2D:
	if _dot == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		_dot = GradientTexture2D.new()
		_dot.gradient = g
		_dot.fill = GradientTexture2D.FILL_RADIAL
		_dot.fill_from = Vector2(0.5, 0.5)
		_dot.fill_to = Vector2(1.0, 0.5)
		_dot.width = 64
		_dot.height = 64
	return _dot

static func _ramp(colors: Array) -> GradientTexture1D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array()
	g.colors = PackedColorArray()
	for k in colors.size():
		g.add_point(float(k) / (colors.size() - 1), colors[k])
	var t := GradientTexture1D.new()
	t.gradient = g
	return t

static func _shrink_curve(start: float, end: float) -> CurveTexture:
	var c := Curve.new()
	c.add_point(Vector2(0, start))
	c.add_point(Vector2(1, end))
	var t := CurveTexture.new()
	t.curve = c
	return t

## A billboard material for particles. glow > 0 makes them shine (fire, sparks).
static func _particle_material(glow: float, additive := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = dot()
	if additive:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	if glow > 0.0:
		m.emission_enabled = true
		m.emission_energy_multiplier = glow
		m.emission_texture = dot()
	return m

## Builds a one-shot burst of particles that removes itself when done.
static func _burst(parent: Node, at: Vector3, amount: int, life: float, size: float, speed: Vector2, spread: float,
		gravity: Vector3, colors: Array, grow: Vector2, glow: float, additive := false, box := 0.3) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.one_shot = true
	p.explosiveness = 0.92
	p.position = at
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = box
	pm.direction = Vector3.UP
	pm.spread = spread
	pm.initial_velocity_min = speed.x
	pm.initial_velocity_max = speed.y
	pm.gravity = gravity
	pm.damping_min = 1.0
	pm.damping_max = 3.0
	pm.angle_min = 0
	pm.angle_max = 360
	pm.scale_min = 0.7
	pm.scale_max = 1.3
	pm.scale_curve = _shrink_curve(grow.x, grow.y)
	pm.color_ramp = _ramp(colors)
	p.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size
	quad.material = _particle_material(glow, additive)
	p.draw_pass_1 = quad
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)
	return p

## A ship blowing up: fireball, sparks, rolling smoke, a splash and a flash of light.
static func explosion(parent: Node, at: Vector3) -> void:
	_burst(parent, at + Vector3(0, 0.8, 0), 36, 0.7, 1.1, Vector2(2, 6), 70, Vector3(0, 2, 0),
		[Color(1, 0.95, 0.7, 1), Color(1, 0.6, 0.15, 1), Color(0.8, 0.2, 0.05, 0.7), Color(0.2, 0.1, 0.05, 0)], Vector2(1.0, 0.2), 6.0, true)
	_burst(parent, at + Vector3(0, 0.8, 0), 40, 0.9, 0.12, Vector2(6, 13), 80, Vector3(0, -9, 0),
		[Color(1, 0.9, 0.5, 1), Color(1, 0.5, 0.1, 1), Color(1, 0.3, 0.0, 0)], Vector2(1.0, 0.3), 8.0, true)
	_burst(parent, at + Vector3(0, 1.0, 0), 22, 3.2, 1.8, Vector2(0.6, 2.0), 50, Vector3(0, 0.8, 0),
		[Color(0.25, 0.22, 0.2, 0.0), Color(0.22, 0.2, 0.18, 0.75), Color(0.35, 0.33, 0.32, 0.5), Color(0.5, 0.5, 0.5, 0)], Vector2(0.5, 2.2), 0.0, false, 0.6)
	splash(parent, at, 1.4)
	var flash := OmniLight3D.new()
	flash.light_color = Color(1, 0.6, 0.25)
	flash.light_energy = 9.0
	flash.omni_range = 12.0
	flash.position = at + Vector3(0, 1.5, 0)
	parent.add_child(flash)
	var tw := flash.create_tween()
	tw.tween_property(flash, "light_energy", 0.0, 0.6).set_ease(Tween.EASE_OUT)
	tw.tween_callback(flash.queue_free)

## White water thrown up (a splash).
static func splash(parent: Node, at: Vector3, power := 1.0) -> void:
	_burst(parent, Vector3(at.x, 0.2, at.z), int(30 * power), 1.0, 0.35 * power, Vector2(2.5, 5.5) * power, 25, Vector3(0, -12, 0),
		[Color(1, 1, 1, 0.95), Color(0.85, 0.95, 1, 0.8), Color(0.8, 0.9, 1, 0)], Vector2(1.0, 0.4), 0.0, false, 0.5)

## Bubbles and a little smoke while a ship goes down.
static func sinking(parent: Node, at: Vector3) -> void:
	_burst(parent, Vector3(at.x, 0.15, at.z), 24, 1.8, 0.25, Vector2(0.4, 1.2), 30, Vector3(0, 0.6, 0),
		[Color(1, 1, 1, 0.9), Color(0.85, 0.95, 1, 0.6), Color(1, 1, 1, 0)], Vector2(0.6, 1.0), 0.0, false, 1.0)

## The crossbow bolt: a glowing streak that flies from `from` to `to`, then calls `on_hit`.
static func bolt(parent: Node, from: Vector3, to: Vector3, on_hit: Callable) -> void:
	var b := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = Vector3(0.06, 0.06, 0.8)
	b.mesh = m
	b.material_override = MeshKit.glow("#ffe9a8", 6.0)
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(b)
	b.position = from
	var dist := from.distance_to(to)
	var time := clampf(dist / 45.0, 0.12, 0.45)
	var lift := dist * 0.08            # a small arc
	var tw := b.create_tween()
	tw.tween_method(func(t: float) -> void:
		var p := from.lerp(to, t) + Vector3(0, sin(t * PI) * lift, 0)
		var ahead := from.lerp(to, minf(t + 0.05, 1.0)) + Vector3(0, sin(minf(t + 0.05, 1.0) * PI) * lift, 0)
		b.position = p
		if ahead.distance_to(p) > 0.001:
			b.look_at(ahead, Vector3.UP)
	, 0.0, 1.0, time)
	tw.tween_callback(func() -> void:
		b.queue_free()
		on_hit.call())

## White foam left behind a moving ship. Attach to the ship; it emits in world space so the trail stays behind.
static func wake() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 40
	p.lifetime = 2.6
	p.local_coords = false
	p.position = Vector3(-1.3, 0.35, 0)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(0.2, 0.0, 0.4)
	pm.gravity = Vector3.ZERO
	pm.initial_velocity_min = 0.1
	pm.initial_velocity_max = 0.3
	pm.direction = Vector3(-1, 0, 0)
	pm.spread = 40
	pm.scale_curve = _shrink_curve(0.4, 2.4)
	pm.color_ramp = _ramp([Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.0)])
	p.process_material = pm
	# flat on the water instead of facing the camera
	var quad := QuadMesh.new()
	quad.size = Vector2(0.7, 0.7)
	quad.orientation = PlaneMesh.FACE_Y
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = dot()
	quad.material = m
	p.draw_pass_1 = quad
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p
