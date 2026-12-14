class_name TorchPost
extends Node3D
## Sulô: a bamboo torch. Lights the ground and water around it, so enemies there can be seen and shot.

const LIGHT_RADIUS := 7.0
var _light := OmniLight3D.new()
var _time := randf() * 10.0

func _ready() -> void:
	MeshKit.cylinder(self, 0.05, 0.07, 1.8, 8, Structures.bamboo(), Vector3(0, 0.9, 0))
	MeshKit.cylinder(self, 0.12, 0.08, 0.25, 8, MeshKit.mat("#5a4630"), Vector3(0, 1.85, 0))
	var fire := GPUParticles3D.new()
	fire.amount = 14
	fire.lifetime = 0.7
	fire.position = Vector3(0, 2.0, 0)
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = 12
	pm.initial_velocity_min = 0.6
	pm.initial_velocity_max = 1.2
	pm.gravity = Vector3(0, 0.5, 0)
	pm.scale_curve = Fx._shrink_curve(1.0, 0.2)
	pm.color_ramp = Fx._ramp([Color(1, 0.9, 0.6, 1), Color(1, 0.5, 0.1, 0.9), Color(0.6, 0.15, 0.05, 0)])
	fire.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.45, 0.45)
	q.material = Fx._particle_material(4.0, true, Fx.tex("fire_01"))
	fire.draw_pass_1 = q
	fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(fire)
	_light.light_color = Color("#ff9a45")
	_light.light_energy = 1.8
	_light.omni_range = LIGHT_RADIUS
	_light.position = Vector3(0, 2.1, 0)
	add_child(_light)

func _process(delta: float) -> void:
	_time += delta
	_light.light_energy = 1.7 + sin(_time * 11.0) * 0.15 + sin(_time * 27.0) * 0.1
