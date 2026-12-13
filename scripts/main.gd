extends Node3D
## Ang Huling Tanod, Godot remake, v0.3: the new big island (traced from the island design picture), in cozy HD.
## Everything is built from code here so it is easy to read top to bottom.
## Controls: WASD / arrows walk, Q / E turn the camera, mouse wheel zooms,
## move the mouse to aim the lighthouse, click a lit boat to shoot it, T switches day and night,
## G switches graphics quality (high / low) for slower PCs.

const WATER_LEVEL := 0.12
const BEACHES := [Vector2(23, 21), Vector2(-20, 24), Vector2(-37, -2.4), Vector2(43, -2.6)]   # the four beaches where boats try to land
const MAX_BOATS := 6
const SHOOT_RANGE := 18.0

var hf: HeightField
var rng := RandomNumberGenerator.new()
var lighthouse: Lighthouse
var tanod: Tanod
var rig: CameraRig
var parols: Array[OmniLight3D] = []
var boats: Array[Boat] = []
var night := 1.0
var night_goal := 1.0
var sunk_count := 0
var landed_count := 0
var _spawn_timer := 2.0
var _time := 0.0
var _env := Environment.new()
var _moon := DirectionalLight3D.new()
var _sun := DirectionalLight3D.new()
var _hud := Label.new()
var _bits: Array = []
var _lapu_crack: StandardMaterial3D
var _sky_mat := ShaderMaterial.new()
var _fireflies: GPUParticles3D
var _high_quality := true
var _grass: MultiMeshInstance3D

func _ready() -> void:
	rng.seed = 7
	_setup_input()
	hf = HeightField.new()
	_build_world_light()
	_build_ground_and_sea()
	_build_lighthouse()
	_build_props()
	_build_tanod_and_camera()
	_build_screen_effects()
	for i in 3:
		_spawn_boat()

# ---------------------------------------------------------------- setup

func _setup_input() -> void:
	var keys := {
		"move_up": [KEY_W, KEY_UP], "move_down": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
		"turn_left": [KEY_Q], "turn_right": [KEY_E], "toggle_day": [KEY_T], "toggle_quality": [KEY_G],
	}
	for action in keys:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for k in keys[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)

func _build_world_light() -> void:
	_sky_mat.shader = load("res://shaders/sky.gdshader")
	var sky := Sky.new()
	sky.sky_material = _sky_mat
	_env.background_mode = Environment.BG_SKY
	_env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	_env.ambient_light_energy = 1.0
	_env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	_env.tonemap_mode = Environment.TONE_MAPPER_AGX
	_env.tonemap_exposure = 1.1
	# soft shadows in corners and under trees
	_env.ssao_enabled = true
	_env.ssao_radius = 1.2
	_env.ssao_intensity = 1.6
	# light bouncing off the ground and walls (global illumination)
	_env.sdfgi_enabled = true
	_env.sdfgi_use_occlusion = true
	_env.sdfgi_cascades = 3
	_env.sdfgi_min_cell_size = 0.25
	# reflections on the water
	_env.ssr_enabled = true
	_env.ssr_max_steps = 48
	# lamps and the beam bloom softly
	_env.glow_enabled = true
	_env.glow_intensity = 0.6
	_env.glow_bloom = 0.08
	_env.glow_hdr_threshold = 1.2
	# night air: thin mist that catches the lighthouse beam and lantern light
	_env.volumetric_fog_enabled = true
	_env.volumetric_fog_density = 0.012
	_env.volumetric_fog_albedo = Color("#8fa3c8")
	_env.volumetric_fog_length = 220.0
	_env.volumetric_fog_ambient_inject = 0.2
	# far things fade into the haze a little
	_env.fog_enabled = true
	_env.fog_light_color = Color("#16224a")
	_env.fog_density = 0.004
	_env.fog_sky_affect = 0.0
	_env.adjustment_enabled = true
	_env.adjustment_saturation = 1.2
	_env.adjustment_contrast = 1.05
	var we := WorldEnvironment.new()
	we.environment = _env
	add_child(we)

	_moon.light_color = Color("#a9bcff")
	_moon.light_energy = 0.35
	_moon.shadow_enabled = true
	_moon.shadow_blur = 2.0
	_moon.directional_shadow_max_distance = 200.0
	_moon.rotation = Vector3(deg_to_rad(-55), deg_to_rad(-140), 0)
	add_child(_moon)

	_sun.light_color = Color("#fff2d6")
	_sun.light_energy = 0.0
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 200.0
	_sun.rotation = Vector3(deg_to_rad(-50), deg_to_rad(-35), 0)
	add_child(_sun)

func _build_ground_and_sea() -> void:
	var ground := MeshInstance3D.new()
	ground.mesh = TerrainBuilder.build_ground_smooth(hf)
	var gm := StandardMaterial3D.new()
	gm.vertex_color_use_as_albedo = true
	gm.vertex_color_is_srgb = true   # the colours in terrain_builder.gd are normal (sRGB) colours
	gm.roughness = 0.95
	ground.material_override = gm
	add_child(ground)

	var sea := MeshInstance3D.new()
	sea.mesh = TerrainBuilder.build_sea(hf, WATER_LEVEL)
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/water.gdshader")
	sea.material_override = sm
	sea.position.y = WATER_LEVEL
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)

func _build_lighthouse() -> void:
	lighthouse = Lighthouse.new()
	lighthouse.position = hf.nearest_spot(31.3, -24.8, 2.0, 9.0)   # on the north-east cliff
	add_child(lighthouse)

func _build_props() -> void:
	var post := hf.nearest_spot(25.9, 2.7, 0.8, 4.0)          # where the village will be
	var lapu_spot := hf.nearest_spot(37.6, 26.1, 0.3, 4.0)    # the south-east islet
	_build_hut(post)
	_build_lapu_lapu(lapu_spot)
	var keep_clear := [lighthouse.position, post, lapu_spot]
	var placed: Array[Vector3] = []

	# trees: palms low down, round trees on the hills
	var tries := 0
	while placed.size() < 150 and tries < 20000:
		tries += 1
		var x := rng.randf_range(-50, 50)
		var z := rng.randf_range(-40, 38)
		var h := hf.at(x, z)
		if h < 0.45 or h > 7.0 or hf.slope(x, z) > 0.5 or hf.beach_at(x, z) > 0.5:
			continue
		if _too_close(Vector3(x, h, z), placed, 1.9) or _too_close(Vector3(x, h, z), keep_clear, 2.3):
			continue
		placed.append(Vector3(x, h, z))
		if h > 1.6 or (h >= 1.1 and placed.size() % 3 == 0):
			_round_tree(Vector3(x, h, z))
		else:
			_palm(Vector3(x, h, z))

	# rocks on cliffs and reefs
	var rocks := 0
	tries = 0
	while rocks < 80 and tries < 20000:
		tries += 1
		var x := rng.randf_range(-52, 52)
		var z := rng.randf_range(-42, 40)
		var h := hf.at(x, z)
		var on_cliff := hf.slope(x, z) > 0.9 and h > 0.2
		var on_reef := h < 0.05 and h > -0.06
		if not (on_cliff or on_reef) or _too_close(Vector3(x, h, z), placed, 1.2):
			continue
		placed.append(Vector3(x, h, z))
		var r := MeshKit.rock(self, rng.randf_range(0.25, 0.55), MeshKit.mat("#8a8680"), Vector3(x, h + 0.05, z))
		r.rotation = Vector3(rng.randf() * 3.0, rng.randf() * 3.0, 0)
		rocks += 1

	# grass, kept off paths around the buildings
	_grass = TerrainBuilder.build_grass(hf, rng, 60000, keep_clear)
	add_child(_grass)
	_build_fireflies()

	# parols: star lanterns on the beaches
	for p in [Vector2(22, 18), Vector2(-19, 21), Vector2(-34, -2), Vector2(40, -3)]:
		_parol(hf.nearest_spot(p.x, p.y, 0.3, 1.3))

func _too_close(p: Vector3, others: Array, d: float) -> bool:
	for o in others:
		if Vector2(p.x - o.x, p.z - o.z).length() < d:
			return true
	return false

func _palm(at: Vector3) -> void:
	var g := Node3D.new()
	g.position = at
	add_child(g)
	var lean := (IslandShape._hash(at.x, at.z) - 0.5) * 0.6
	var top := Vector3.ZERO
	var bark := MeshKit.mat("#7a5638")
	for i in 5:
		top += Vector3(lean * 0.1, 0.46, 0)
		var seg := MeshKit.cylinder(g, 0.085, 0.11, 0.5, 8, bark, top - Vector3(0, 0.2, 0))
		seg.rotation.z = -lean * 0.35
	MeshKit.lump(g, 0.16, MeshKit.mat("#5a4a2a"), top + Vector3(0, -0.05, 0), 8)   # coconuts
	for k in 8:
		var a := k / 8.0 * TAU + rng.randf() * 0.3
		var frond := Node3D.new()
		frond.position = top + Vector3(0, 0.05, 0)
		frond.rotation = Vector3(0, -a, 0)
		g.add_child(frond)
		# each frond: three pieces that droop more toward the tip
		var colr := "#4f9a3c" if k % 2 else "#3d8431"
		var reach := 0.0
		for p in 3:
			var piece := MeshKit.box(frond, Vector3(0.5, 0.03, 0.26 - p * 0.06), MeshKit.leaves(colr, 0.05), Vector3(reach + 0.25, -0.08 * p * p, 0))
			piece.rotation.z = -0.25 - p * 0.35
			reach += 0.42
	g.rotation.y = rng.randf() * TAU

func _round_tree(at: Vector3) -> void:
	MeshKit.cylinder(self, 0.1, 0.16, 0.9, 8, MeshKit.mat("#6b4a2e"), at + Vector3(0, 0.45, 0))
	var greens := ["#3f8a34", "#357a2d", "#4b9a3a"]
	var leaf := MeshKit.leaves(greens[rng.randi() % 3], 0.035)
	var size := 0.7 + rng.randf() * 0.35
	# a soft cloud of three or four overlapping balls
	MeshKit.lump(self, size, leaf, at + Vector3(0, 1.25, 0))
	for k in 3:
		var a := rng.randf() * TAU
		MeshKit.lump(self, size * rng.randf_range(0.55, 0.75), leaf, at + Vector3(cos(a) * size * 0.6, 1.0 + rng.randf() * 0.6, sin(a) * size * 0.6))

func _build_hut(at: Vector3) -> void:
	var hut := Node3D.new()
	hut.position = at
	add_child(hut)
	MeshKit.box(hut, Vector3(1.4, 0.8, 1.1), MeshKit.mat("#7a5634"), Vector3(0, 0.4, 0))
	var roof := MeshKit.cylinder(hut, 0.0, 1.15, 0.7, 4, MeshKit.mat("#b48a4a"), Vector3(0, 1.15, 0))
	roof.rotation.y = PI / 4.0
	MeshKit.box(hut, Vector3(0.25, 0.25, 0.02), MeshKit.glow("#ffcf6a", 2.5), Vector3(0.35, 0.45, 0.56))
	var l := OmniLight3D.new()
	l.light_color = Color("#ffcf6a")
	l.light_energy = 1.2
	l.omni_range = 3.0
	l.position = Vector3(0.35, 0.5, 1.0)
	hut.add_child(l)
	parols.append(l)

func _build_lapu_lapu(at: Vector3) -> void:
	# a figure of stone on his beach, facing the islet (no face, no words)
	var g := Node3D.new()
	g.position = at
	g.rotation.y = 1.5
	add_child(g)
	var stone := MeshKit.mat("#9a9ba1")
	MeshKit.box(g, Vector3(0.16, 0.45, 0.16), stone, Vector3(-0.12, 0.22, 0))
	MeshKit.box(g, Vector3(0.16, 0.45, 0.16), stone, Vector3(0.12, 0.22, 0))
	MeshKit.box(g, Vector3(0.5, 0.6, 0.3), stone, Vector3(0, 0.75, 0))
	MeshKit.box(g, Vector3(0.12, 0.5, 0.12), stone, Vector3(-0.33, 0.8, 0))
	MeshKit.lump(g, 0.2, stone, Vector3(0, 1.25, 0))
	MeshKit.box(g, Vector3(0.08, 0.35, 0.08), stone, Vector3(0.3, 0.95, 0))
	var kampilan := MeshKit.box(g, Vector3(0.07, 0.9, 0.05), MeshKit.mat("#c9ced8"), Vector3(0.4, 1.35, 0))
	kampilan.rotation.z = -0.5
	_lapu_crack = MeshKit.glow("#ffc05a", 2.0).duplicate()
	MeshKit.box(g, Vector3(0.06, 0.35, 0.02), _lapu_crack, Vector3(0.02, 0.8, 0.16))
	var l := OmniLight3D.new()
	l.light_color = Color("#ffb050")
	l.light_energy = 0.8
	l.omni_range = 3.0
	l.position = Vector3(0, 0.9, 0.3)
	g.add_child(l)

func _parol(at: Vector3) -> void:
	MeshKit.cylinder(self, 0.05, 0.06, 1.6, 5, MeshKit.mat("#a6914f"), at + Vector3(0, 0.8, 0))
	var outline := PackedVector2Array()
	for i in 10:
		var a := i / 10.0 * TAU - PI / 2.0
		var r := 0.16 if i % 2 else 0.38
		outline.append(Vector2(cos(a) * r, sin(a) * r))
	var star := MeshInstance3D.new()
	star.mesh = MeshKit.extrude(outline, 0.12)
	star.material_override = MeshKit.glow("#ffb24a", 3.0)
	star.position = at + Vector3(0, 1.8, 0)
	star.rotation.y = rng.randf() * TAU
	add_child(star)
	var l := OmniLight3D.new()
	l.light_color = Color("#ff9a40")
	l.light_energy = 1.5
	l.omni_range = 5.5
	l.position = at + Vector3(0, 1.8, 0)
	add_child(l)
	parols.append(l)

func _build_tanod_and_camera() -> void:
	tanod = Tanod.new()
	tanod.hf = hf
	var start := hf.nearest_spot(24, 7, 0.5, 4.0)
	tanod.position = start
	add_child(tanod)
	rig = CameraRig.new()
	rig.target = tanod
	add_child(rig)

func _build_fireflies() -> void:
	_fireflies = GPUParticles3D.new()
	_fireflies.amount = 140
	_fireflies.lifetime = 8.0
	_fireflies.preprocess = 8.0
	_fireflies.visibility_aabb = AABB(Vector3(-45, -3, -32), Vector3(90, 12, 64))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(36, 1.5, 22)
	pm.gravity = Vector3.ZERO
	pm.initial_velocity_min = 0.1
	pm.initial_velocity_max = 0.4
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 180.0
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.6
	pm.turbulence_noise_scale = 4.0
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0))
	fade.set_color(1, Color(1, 1, 1, 0))
	fade.add_point(0.2, Color(1, 1, 1, 1))
	fade.add_point(0.8, Color(1, 1, 1, 1))
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	pm.color_ramp = ramp
	_fireflies.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.06, 0.06)
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.vertex_color_use_as_albedo = true
	fm.albedo_color = Color(0.75, 1.0, 0.35)
	fm.emission_enabled = true
	fm.emission = Color(0.75, 1.0, 0.35)
	fm.emission_energy_multiplier = 3.0
	quad.material = fm
	_fireflies.draw_pass_1 = quad
	_fireflies.position = Vector3(0, 2.5, 2)
	add_child(_fireflies)

func _build_screen_effects() -> void:
	var hud_layer := CanvasLayer.new()
	hud_layer.layer = 2
	add_child(hud_layer)
	_hud.position = Vector2(24, 18)
	_hud.add_theme_font_size_override("font_size", 26)
	_hud.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	_hud.add_theme_constant_override("shadow_offset_x", 2)
	_hud.add_theme_constant_override("shadow_offset_y", 2)
	hud_layer.add_child(_hud)
	var help := Label.new()
	help.text = "WASD walk    Q/E turn    wheel zoom    click a lit boat    T day/night    G graphics"
	help.add_theme_font_size_override("font_size", 20)
	help.add_theme_color_override("font_color", Color(1, 1, 1, 0.65))
	help.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	help.anchor_top = 1.0
	help.anchor_bottom = 1.0
	help.offset_left = 24
	help.offset_top = -46
	hud_layer.add_child(help)

# ---------------------------------------------------------------- play

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("turn_left"):
		rig.turn(-1)
	elif event.is_action_pressed("turn_right"):
		rig.turn(1)
	elif event.is_action_pressed("toggle_day"):
		night_goal = 0.0 if night_goal > 0.5 else 1.0
	elif event.is_action_pressed("toggle_quality"):
		set_quality(not _high_quality)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			rig.zoom_by(-2.0)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			rig.zoom_by(2.0)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			_shoot(_mouse_on_sea())

func _process(delta: float) -> void:
	_time += delta
	night = move_toward(night, night_goal, delta * 1.5)

	# walk relative to the camera
	var input := Input.get_vector("move_left", "move_right", "move_down", "move_up")
	var axes := rig.ground_axes()
	tanod.walk(axes[0] * input.y + axes[1] * input.x, delta)

	# the lighthouse follows the mouse
	var aim = _mouse_on_sea()
	if aim != null:
		lighthouse.aim = aim
		lighthouse.has_aim = true

	# boats
	_spawn_timer -= delta
	if _spawn_timer <= 0.0:
		_spawn_timer = rng.randf_range(3.5, 7.0)
		if boats.size() < MAX_BOATS:
			_spawn_boat()
	for b in boats:
		b.is_lit = _is_lit(b.position)

	# lamps flicker
	for i in parols.size():
		var l := parols[i]
		l.light_energy = (1.4 + sin(_time * 9.0 + i * 1.9) * 0.2 + sin(_time * 23.0 + i) * 0.12) * maxf(night, 0.15)
	if _lapu_crack:
		_lapu_crack.emission_energy_multiplier = 1.6 + sin(_time * 2.0) * 0.5

	_update_bits(delta)
	_apply_day_night()
	_hud.text = "NIGHT 1     SUNK %d     LANDED %d%s" % [sunk_count, landed_count, "" if _high_quality else "     (low graphics)"]

func _mouse_on_sea():
	var mouse := get_viewport().get_mouse_position()
	var from := rig.camera.project_ray_origin(mouse)
	var dir := rig.camera.project_ray_normal(mouse)
	return Plane(Vector3.UP, WATER_LEVEL).intersects_ray(from, dir)

func _is_lit(p: Vector3) -> bool:
	if lighthouse.lights(p.x, p.z):
		return true
	for l in parols:
		if Vector2(p.x - l.global_position.x, p.z - l.global_position.z).length() < 4.5:
			return true
	return Vector2(p.x - tanod.position.x, p.z - tanod.position.z).length() < 3.5

func _shoot(at) -> void:
	if at == null:
		return
	var best: Boat = null
	var best_d := 1.6
	for b in boats:
		if b.sinking or not b.is_lit:
			continue
		var d := Vector2(b.position.x - at.x, b.position.z - at.z).length()
		if d < best_d and Vector2(b.position.x - tanod.position.x, b.position.z - tanod.position.z).length() < SHOOT_RANGE:
			best = b
			best_d = d
	if best:
		best.hit()

func _spawn_boat() -> void:
	var beach: Vector2 = BEACHES[rng.randi() % BEACHES.size()]
	var out := atan2(beach.y, beach.x) + rng.randf_range(-0.3, 0.3)   # come in from the open sea
	var b := Boat.new()
	b.hf = hf
	b.position = Vector3(beach.x + cos(out) * 34.0, Boat.WATER_Y, beach.y + sin(out) * 34.0)
	add_child(b)
	b.aim_at(beach)
	b.landed.connect(_on_boat_landed)
	b.sunk.connect(_on_boat_sunk)
	boats.append(b)

func _on_boat_landed(b: Boat) -> void:
	landed_count += 1
	boats.erase(b)

func _on_boat_sunk(b: Boat) -> void:
	sunk_count += 1
	boats.erase(b)
	_burst(b.position)

func _burst(at: Vector3) -> void:
	for i in 26:
		var m := MeshKit.box(self, Vector3.ONE * 0.12, MeshKit.glow("#ff9a3c" if i % 3 else "#fff0b0", 3.0), at + Vector3(0, 0.4, 0))
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_bits.append({"node": m, "vel": Vector3(rng.randf_range(-7, 7), rng.randf_range(7, 19), rng.randf_range(-7, 7)), "life": 1.0})

func _update_bits(delta: float) -> void:
	for bit in _bits:
		bit.vel.y -= 43.0 * delta
		bit.node.position += bit.vel * delta
		bit.life -= delta * 1.2
		bit.node.scale = Vector3.ONE * maxf(0.01, bit.life)
		if bit.life <= 0.0:
			bit.node.queue_free()
	_bits = _bits.filter(func(bit): return bit.life > 0.0)

func _apply_day_night() -> void:
	var day := 1.0 - night
	_sky_mat.set_shader_parameter("night", night)
	_env.ambient_light_energy = lerpf(0.45, 0.6, day)
	_env.fog_light_color = Color("#16224a").lerp(Color("#b8d0e6"), day)
	_env.volumetric_fog_density = 0.012 * night
	_env.fog_density = lerpf(0.004, 0.0006, day)
	_env.tonemap_exposure = lerpf(1.1, 0.85, day)
	_moon.light_energy = 0.35 * night
	_sun.light_energy = 1.6 * day
	_moon.visible = night > 0.01
	_sun.visible = day > 0.01
	lighthouse.night = night
	tanod.set_light(maxf(night, 0.0))
	if _fireflies:
		_fireflies.emitting = night > 0.5

## High: global illumination, mist and reflections. Low: switches those off for slower PCs.
func set_quality(high: bool) -> void:
	_high_quality = high
	_env.sdfgi_enabled = high
	_env.volumetric_fog_enabled = high
	_env.ssr_enabled = high
	lighthouse.draw_cone = not high
	_env.ssao_enabled = high
	get_viewport().msaa_3d = Viewport.MSAA_2X if high else Viewport.MSAA_DISABLED
	# on low graphics, draw a third of the grass
	_grass.multimesh.visible_instance_count = -1 if high else _grass.multimesh.instance_count / 3
