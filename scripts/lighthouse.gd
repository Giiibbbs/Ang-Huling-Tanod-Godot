class_name Lighthouse
extends Node3D
## The lighthouse on the rocky point. Its spotlight is the real light of the game:
## boats in the beam can be seen and shot. It follows the mouse, or sweeps on its own.

const BEAM_LENGTH := 80.0
const BEAM_HALF_ANGLE := 0.17      # radians
const UPGRADED_HALF_ANGLE := 0.27  # after the lamp upgrade: a wider beam
const TURN_SPEED := 1.8            # radians per second

var lamp_height := 4.9
var aim := Vector3.ZERO
var has_aim := false
var night := 1.0
## With real mist (volumetric fog) the beam shows up by itself, so the drawn cone is only used on low graphics.
var draw_cone := false
## Has the lamp been upgraded (wider, brighter)?
var upgraded := false
var _half_angle := BEAM_HALF_ANGLE
var _cone: CylinderMesh

var _pivot := Node3D.new()
var _spot := SpotLight3D.new()
var _glow := OmniLight3D.new()
var _beam_mat := ShaderMaterial.new()
var _beam: MeshInstance3D
var _angle := -0.6
var _time := 0.0

func _ready() -> void:
	var red := MeshKit.mat("#c0443a", "#3a0d0a")
	var white := MeshKit.mat("#ece6d6", "#2a2824")
	for i in 5:
		var r1 := 0.72 - i * 0.07
		MeshKit.cylinder(self, r1 - 0.07, r1, 0.9, 20, white if i % 2 else red, Vector3(0, 0.45 + i * 0.9, 0))
	MeshKit.cylinder(self, 0.62, 0.62, 0.12, 20, MeshKit.mat("#8d8a84"), Vector3(0, 4.55, 0))
	MeshKit.cylinder(self, 0.34, 0.34, 0.55, 16, MeshKit.glow("#fff1b0", 3.0), Vector3(0, 4.9, 0))
	MeshKit.cylinder(self, 0.0, 0.48, 0.6, 16, red, Vector3(0, 5.45, 0))
	MeshKit.box(self, Vector3(0.3, 0.5, 0.1), MeshKit.mat("#6b4a2e"), Vector3(0, 0.25, 0.7))

	_pivot.position = Vector3(0, lamp_height, 0)
	add_child(_pivot)
	_spot.light_color = Color("#fff1c4")
	_spot.light_energy = 6.0
	_spot.spot_range = 90.0
	_spot.spot_angle = rad_to_deg(BEAM_HALF_ANGLE) + 2.0
	_spot.spot_angle_attenuation = 0.6
	_spot.light_volumetric_fog_energy = 3.0
	_spot.shadow_enabled = true
	_pivot.add_child(_spot)

	# the visible cone of light: a long, faint, glowing cone
	var cone := CylinderMesh.new()
	_cone = cone
	cone.top_radius = 0.0
	cone.bottom_radius = BEAM_LENGTH * tan(BEAM_HALF_ANGLE)
	cone.height = BEAM_LENGTH
	cone.radial_segments = 20
	cone.cap_top = false
	cone.cap_bottom = false
	_beam_mat.shader = load("res://shaders/light_beam.gdshader")
	var beam := MeshInstance3D.new()
	beam.mesh = cone
	beam.material_override = _beam_mat
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.rotation.x = PI / 2.0
	beam.position = Vector3(0, 0, -BEAM_LENGTH / 2.0)
	_pivot.add_child(beam)
	_beam = beam

	_glow.light_color = Color("#ffe7a0")
	_glow.light_energy = 2.0
	_glow.omni_range = 6.0
	_glow.position = Vector3(0, lamp_height, 0)
	add_child(_glow)

func _process(delta: float) -> void:
	_time += delta
	var lamp := global_position + Vector3(0, lamp_height, 0)
	var want := atan2(aim.z - lamp.z, aim.x - lamp.x) if has_aim else sin(_time * 0.35) * 1.6 - 0.6
	var diff := wrapf(want - _angle, -PI, PI)
	_angle += clampf(diff, -TURN_SPEED * delta, TURN_SPEED * delta)
	var target := Vector3(lamp.x + cos(_angle) * 20.0, 0.0, lamp.z + sin(_angle) * 20.0)
	_pivot.look_at(target, Vector3.UP)
	_spot.light_energy = (13.0 if upgraded else 9.0) * night
	_beam_mat.set_shader_parameter("strength", 0.07 * night)
	_beam.visible = draw_cone

## Is a spot on the sea inside the beam right now?
func lights(x: float, z: float) -> bool:
	if night < 0.5:
		return true
	var lamp := global_position
	var d := Vector2(x - lamp.x, z - lamp.z)
	if d.length() > BEAM_LENGTH:
		return false
	var a := wrapf(atan2(d.y, d.x) - _angle, -PI, PI)
	return absf(a) < _half_angle + 0.03

## The lamp upgrade (stone, scrap and iron from the day): the beam gets wider and brighter.
func upgrade() -> void:
	upgraded = true
	_half_angle = UPGRADED_HALF_ANGLE
	_spot.spot_angle = rad_to_deg(_half_angle) + 2.0
	_cone.bottom_radius = BEAM_LENGTH * tan(_half_angle)
	_glow.light_energy = 3.0
