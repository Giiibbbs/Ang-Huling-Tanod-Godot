class_name Volcano
extends Node3D
## The volcano in the north: awake but calm. A lava lake glows deep in the crater, smoke rises from the top,
## and embers float up. (No lava flows down the sides yet: that is saved for an eruption on a later night.)
## The shape itself is made in height_field.gd; this adds the lava, rocks, light and smoke.
## Smoke and ember pictures: Kenney "Particle Pack" (CC0).

var hf: HeightField
var _light := OmniLight3D.new()
var _time := 0.0
var _lava_mat := ShaderMaterial.new()

func _ready() -> void:
	_lava_mat.shader = load("res://shaders/lava.gdshader")
	var c := HeightField.VOLCANO
	var top := Vector3(c.x, HeightField.LAVA_LEVEL, c.y)

	# the lava lake in the crater: a flat disc
	var lake := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = HeightField.RIM_RADIUS * 0.82
	disc.bottom_radius = HeightField.RIM_RADIUS * 0.82
	disc.height = 0.05
	disc.radial_segments = 24
	lake.mesh = disc
	var lake_mat: ShaderMaterial = _lava_mat.duplicate()
	lake_mat.set_shader_parameter("flow_speed", 0.04)
	lake.material_override = lake_mat
	lake.position = top
	lake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lake)

	# the crater's glow, lighting the rim and the smoke from below
	_light.light_color = Color("#ff7a2a")
	_light.omni_range = 14.0
	_light.position = top + Vector3(0, 2.0, 0)
	add_child(_light)
	add_child(_smoke(top + Vector3(0, 1.0, 0)))
	add_child(_embers(top + Vector3(0, 0.5, 0), 2.2, 24))
	_rocks()

## Slow grey smoke rising from the crater and drifting with the wind.
func _smoke(at: Vector3) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 22
	p.lifetime = 10.0
	p.preprocess = 10.0
	p.position = at
	p.visibility_aabb = AABB(Vector3(-20, -2, -20), Vector3(40, 30, 40))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 1.5
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 12.0
	pm.initial_velocity_min = 0.8
	pm.initial_velocity_max = 1.4
	pm.gravity = Vector3(0.25, 0.1, 0.15)     # a light wind
	pm.angle_min = 0.0
	pm.angle_max = 360.0
	pm.scale_min = 0.8
	pm.scale_max = 1.3
	pm.scale_curve = Fx._shrink_curve(0.5, 2.6)
	pm.color_ramp = Fx._ramp([Color(0.45, 0.42, 0.4, 0.0), Color(0.5, 0.47, 0.45, 0.45), Color(0.6, 0.58, 0.56, 0.3), Color(0.7, 0.7, 0.7, 0.0)])
	p.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(4.0, 4.0)
	var m := Fx._particle_material(0.0, false, Fx.tex("smoke_04"))
	quad.material = m
	p.draw_pass_1 = quad
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p

## Little glowing sparks floating up.
func _embers(at: Vector3, radius: float, amount: int) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = 2.5
	p.preprocess = 2.5
	p.position = at
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = radius
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 25.0
	pm.initial_velocity_min = 1.0
	pm.initial_velocity_max = 2.5
	pm.gravity = Vector3(0.2, -0.4, 0.0)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.4
	pm.scale_curve = Fx._shrink_curve(1.0, 0.0)
	pm.color_ramp = Fx._ramp([Color(1.0, 0.85, 0.4, 1.0), Color(1.0, 0.45, 0.1, 1.0), Color(1.0, 0.3, 0.05, 0.0)])
	p.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.12, 0.12)
	quad.material = Fx._particle_material(4.0, true, Fx.dot())
	p.draw_pass_1 = quad
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p

## Jagged dark rocks standing out of the volcano's slopes.
func _rocks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var dark := MeshKit.mat("#35312e")
	var dark2 := MeshKit.mat("#45403b")
	var placed := 0
	var tries := 0
	while placed < 20 and tries < 600:
		tries += 1
		var a := rng.randf() * TAU
		var d := rng.randf_range(HeightField.RIM_RADIUS + 0.6, 14.0)
		var x := HeightField.VOLCANO.x + cos(a) * d
		var z := HeightField.VOLCANO.y + sin(a) * d
		var h := hf.at(x, z)
		if h < 5.0 or hf.near_lava(x, z):
			continue
		var big := d < HeightField.RIM_RADIUS + 2.5    # bigger crags around the rim
		var r := rng.randf_range(0.5, 0.9) * (1.4 if big else 1.0)
		var rock := MeshKit.rock(self, r, dark if placed % 2 else dark2, Vector3(x, h - 0.3, z))
		rock.scale = Vector3(rng.randf_range(0.7, 1.0), rng.randf_range(2.2, 3.4), rng.randf_range(0.7, 1.0))   # tall, jagged
		rock.rotation = Vector3(rng.randf_range(-0.2, 0.2), rng.randf() * TAU, rng.randf_range(-0.2, 0.2))
		placed += 1

func _process(delta: float) -> void:
	_time += delta
	var flicker := 0.85 + sin(_time * 3.1) * 0.08 + sin(_time * 7.3) * 0.05
	_light.light_energy = 3.0 * flicker

## Is a spot lit by the lava glow? (Enemies close to the lava can be seen at night.)
func lights(x: float, z: float) -> bool:
	return Vector2(x, z).distance_to(HeightField.VOLCANO) < HeightField.RIM_RADIUS + 4.0
