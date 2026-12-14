extends Node3D
## Ang Huling Tanod, Godot remake, v0.5: Kordan ships, the dock and the shipwreck from the Pirate Kit.
## Everything is built from code here so it is easy to read top to bottom.
## Controls: WASD / arrows walk, Q / E turn the camera, mouse wheel zooms,
## move the mouse to aim the lighthouse, click a lit boat to shoot it, T switches day and night,
## G switches graphics quality (Low / Medium / High); the choice is saved.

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
var _fps_label := Label.new()
var _fireflies: GPUParticles3D
## Graphics level: 0 = Low, 1 = Medium, 2 = High. Saved between games.
var quality := 1
const QUALITY_NAMES := ["Low", "Medium", "High"]
const SETTINGS_FILE := "user://settings.cfg"
var _vegetation: Vegetation
var _grass: Node3D
var _bobbers: Array[Node3D] = []      # things floating on the water (the rowboat)
var _dock_end := Vector2.INF           # ships heading for the east beach tie up here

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
	_load_settings()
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
	var dock_start := _build_dock(Vector2(42.9, -2.6))
	var wreck := _build_wreck(Vector2(-20, 24))
	var keep_clear := [lighthouse.position, post, lapu_spot, dock_start, wreck]
	# trees, palms, bushes, flowers and rocks from the model packs in assets/
	_vegetation = Vegetation.new()
	_vegetation.name = "Vegetation"
	add_child(_vegetation)
	_vegetation.populate(hf, rng, keep_clear)

	# grass, kept off paths around the buildings
	_grass = TerrainBuilder.build_grass(hf, rng, 45000, keep_clear)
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

func _build_hut(at: Vector3) -> void:
	var hut := Node3D.new()
	hut.position = at
	add_child(hut)
	MeshKit.box(hut, Vector3(1.4, 0.8, 1.1), MeshKit.mat("#7a5634"), Vector3(0, 0.4, 0))
	var roof := MeshKit.cylinder(hut, 0.0, 1.15, 0.7, 4, MeshKit.mat("#b48a4a"), Vector3(0, 1.15, 0))
	roof.rotation.y = PI / 4.0
	MeshKit.box(hut, Vector3(0.25, 0.25, 0.02), MeshKit.glow("#ffcf6a", 2.5), Vector3(0.35, 0.45, 0.56))
	_place("res://assets/kenney_pirate/barrel.glb", at + Vector3(1.1, 0, 0.5), 0.0, 0.45)
	_place("res://assets/kenney_pirate/crate.glb", at + Vector3(-1.1, 0, 0.6), 0.4, 0.55)
	var l := OmniLight3D.new()
	l.light_color = Color("#ffcf6a")
	l.light_energy = 1.2
	l.omni_range = 3.0
	l.position = Vector3(0.35, 0.5, 1.0)
	hut.add_child(l)
	parols.append(l)

## Places a model file (a .glb) in the world.
func _place(path: String, at: Vector3, yaw := 0.0, size := 1.0) -> Node3D:
	var n: Node3D = load(path).instantiate()
	n.position = at
	n.rotation.y = yaw
	n.scale = Vector3.ONE * size
	add_child(n)
	return n

## Walks from a beach out toward the open sea and returns the first spot where the water starts.
func _water_edge(beach: Vector2) -> Vector2:
	var out := beach.normalized()
	var p := beach
	for i in 80:
		if hf.at(p.x, p.y) < WATER_LEVEL - 0.02:
			return p
		p += out * 0.25
	return p

## A wooden dock running from the east beach into the sea, with the tanod's rowboat tied to it.
## Models: Kenney "Pirate Kit" (CC0).
func _build_dock(beach: Vector2) -> Vector3:
	var edge := _water_edge(beach)
	var out := beach.normalized()
	var yaw := atan2(out.x, out.y)           # the dock pieces run along their own z
	var piece := 2.5 * 0.7                    # one dock piece is 2.5 long; scaled to 0.7
	var start := edge - out * piece * 0.8     # begin a little up the sand
	for k in 4:
		var c := start + out * piece * k
		# deck at a fixed height just above the water; the posts reach down into the sand or sea
		_place("res://assets/kenney_pirate/structure-platform-dock.glb", Vector3(c.x, WATER_LEVEL + 0.55 - 1.31 * 0.7, c.y), yaw, 0.7)
	_dock_end = start + out * piece * 3.5
	var side := Vector2(-out.y, out.x)
	var boat_at := start + out * piece * 2.6 + side * 1.6
	var rowboat := _place("res://assets/kenney_pirate/boat-row-small.glb", Vector3(boat_at.x, WATER_LEVEL - 0.15, boat_at.y), yaw, 0.7)
	_bobbers.append(rowboat)
	var s := hf.nearest_spot(start.x - out.x * 2.0, start.y - out.y * 2.0, 0.2, 1.5)
	_place("res://assets/kenney_pirate/crate.glb", s + Vector3(0.4, 0, 0.6), 0.3, 0.6)
	_place("res://assets/kenney_pirate/barrel.glb", s + Vector3(-0.5, 0, 0.2), 0.0, 0.5)
	return Vector3(start.x, 0, start.y)

## An old shipwreck half-buried at the edge of the south-west beach.
func _build_wreck(beach: Vector2) -> Vector3:
	var edge := _water_edge(beach)
	var out := beach.normalized()
	var at := edge - out * 0.5
	var wreck := _place("res://assets/kenney_pirate/ship-wreck.glb", Vector3(at.x, hf.at(at.x, at.y) - 0.35, at.y), atan2(out.x, out.y) + 1.1, 0.33)
	wreck.rotation.z = 0.25      # lying on its side
	var c := hf.nearest_spot(at.x - out.x * 3.0, at.y - out.y * 3.0, 0.2, 1.2)
	_place("res://assets/kenney_pirate/crate-bottles.glb", c, 0.8, 0.55)
	_place("res://assets/kenney_pirate/chest.glb", c + Vector3(1.0, 0, -0.5), -0.4, 0.5)
	return Vector3(at.x, 0, at.y)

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
	_fps_label.add_theme_font_size_override("font_size", 18)
	_fps_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.7))
	_fps_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	_fps_label.anchor_left = 1.0
	_fps_label.anchor_right = 1.0
	_fps_label.offset_left = -420
	_fps_label.offset_right = -24
	_fps_label.offset_top = 22
	_fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hud_layer.add_child(_fps_label)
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
		set_quality((quality + 1) % 3)
		_save_settings()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			rig.zoom_by(-2.0)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			rig.zoom_by(2.0)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			_shoot(_mouse_on_sea())

func _process(delta: float) -> void:
	_time += delta
	night = move_toward(night, night_goal, delta * 0.3)   # about 3 seconds through sunset or sunrise
	RenderingServer.global_shader_parameter_set("player_pos", tanod.global_position)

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
	for b in boats.duplicate():
		if not is_instance_valid(b):      # a ship that was removed without telling us: forget it
			boats.erase(b)
			continue
		b.is_lit = _is_lit(b.position)

	# lamps flicker
	for i in parols.size():
		var l := parols[i]
		l.light_energy = (1.4 + sin(_time * 9.0 + i * 1.9) * 0.2 + sin(_time * 23.0 + i) * 0.12) * maxf(night, 0.15)
	if _lapu_crack:
		_lapu_crack.emission_energy_multiplier = 1.6 + sin(_time * 2.0) * 0.5

	for b in _bobbers:
		b.position.y = WATER_LEVEL - 0.15 + sin(_time * 1.8) * 0.04
		b.rotation.z = sin(_time * 1.3) * 0.04
	_update_bits(delta)
	_apply_day_night()
	_hud.text = "NIGHT 1     SUNK %d     LANDED %d" % [sunk_count, landed_count]
	_fps_label.text = "%d FPS   ·   Graphics: %s (G)" % [Engine.get_frames_per_second(), QUALITY_NAMES[quality]]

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
	var best_d := 2.4
	for b in boats:
		if b.sinking or b.targeted or not b.is_lit:
			continue
		var d := Vector2(b.position.x - at.x, b.position.z - at.z).length()
		if d < best_d and Vector2(b.position.x - tanod.position.x, b.position.z - tanod.position.z).length() < SHOOT_RANGE:
			best = b
			best_d = d
	if best:
		_fire_at(best)

## The tanod turns, fires his crossbow, and the bolt flies to the ship. The ship blows up when it lands.
func _fire_at(target: Boat) -> void:
	target.targeted = true
	tanod.shoot_at(target.global_position)
	var from := tanod.global_position + Vector3(0, 1.0, 0)
	var to := target.global_position + Vector3(0, 0.8, 0)
	Fx.bolt(self, from, to, func() -> void:
		if is_instance_valid(target) and not target.sinking:
			target.hit())

func _spawn_boat() -> void:
	var beach: Vector2 = BEACHES[rng.randi() % BEACHES.size()]
	var out := atan2(beach.y, beach.x) + rng.randf_range(-0.3, 0.3)   # come in from the open sea
	var b := Boat.new()
	b.hf = hf
	b.position = Vector3(beach.x + cos(out) * 34.0, Boat.WATER_Y, beach.y + sin(out) * 34.0)
	add_child(b)
	if beach == BEACHES[3] and _dock_end != Vector2.INF:
		# the east beach has the dock: sail to its end
		b.position = Vector3(_dock_end.x + cos(out) * 34.0, Boat.WATER_Y, _dock_end.y + sin(out) * 34.0)
		b.dock_end = _dock_end
		b.aim_at(_dock_end)
	else:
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
	Fx.explosion(self, b.position)
	var d := Vector2(b.position.x - tanod.position.x, b.position.z - tanod.position.z).length()
	rig.shake(clampf(1.4 - d / 25.0, 0.3, 1.2))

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
	var dusk := 1.0 - absf(night * 2.0 - 1.0)          # 1 at the middle of a sunset or sunrise
	_sky_mat.set_shader_parameter("night", night)
	_sky_mat.set_shader_parameter("dusk", dusk)
	_env.ambient_light_energy = lerpf(0.45, 0.6, day)
	_env.fog_light_color = Color("#16224a").lerp(Color("#b8d0e6"), day).lerp(Color("#d9825a"), dusk * 0.7)
	_env.volumetric_fog_density = 0.012 * night
	_env.fog_density = lerpf(0.004, 0.0006, day) + dusk * 0.0012
	_env.tonemap_exposure = lerpf(1.1, 0.85, day)
	# the sun sinks toward the horizon and turns orange; the moon rises as it goes
	_sun.rotation.x = deg_to_rad(lerpf(-50.0, -4.0, clampf(night * 1.6, 0.0, 1.0)))
	_sun.light_color = Color("#fff2d6").lerp(Color("#ff8a4a"), clampf(dusk * 1.3, 0.0, 1.0))
	_sun.light_energy = 1.6 * clampf(day * 1.4, 0.0, 1.0)
	_moon.rotation.x = deg_to_rad(lerpf(-55.0, -8.0, clampf(day * 1.6, 0.0, 1.0)))
	_moon.light_energy = 0.35 * clampf(night * 1.4, 0.0, 1.0)
	_moon.visible = night > 0.01
	_sun.visible = day > 0.01
	lighthouse.night = night
	tanod.set_light(maxf(night, 0.0))
	if _fireflies:
		_fireflies.emitting = night > 0.5

## Graphics levels. The expensive effects, most expensive first:
## bounced light (SDFGI), reflections (SSR), mist (volumetric fog), soft shadows (SSAO), blur, grass amount.
## Low also draws the 3D picture at a lower resolution and sharpens it back up (AMD FSR).
func set_quality(level: int) -> void:
	quality = clampi(level, 0, 2)
	var high := quality == 2
	var medium_up := quality >= 1
	_env.sdfgi_enabled = high
	_env.ssr_enabled = high
	_env.volumetric_fog_enabled = medium_up
	_env.ssao_enabled = medium_up
	lighthouse.draw_cone = not medium_up
	rig.tilt_shift = medium_up
	var vp := get_viewport()
	vp.msaa_3d = Viewport.MSAA_2X if high else Viewport.MSAA_DISABLED
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED if high else Viewport.SCREEN_SPACE_AA_FXAA
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR if quality >= 1 else Viewport.SCALING_3D_MODE_FSR
	vp.scaling_3d_scale = [0.67, 1.0, 1.0][quality]
	var shadow_range: float = [60.0, 110.0, 200.0][quality]
	_moon.directional_shadow_max_distance = shadow_range
	_sun.directional_shadow_max_distance = shadow_range
	tanod.set_shadows(high)
	TerrainBuilder.set_grass_quality(_grass, [0.35, 0.7, 1.0][quality], [40.0, 65.0, 0.0][quality])
	_vegetation.set_small_plant_distance([40.0, 70.0, 0.0][quality])

func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_FILE) == OK:
		quality = cfg.get_value("graphics", "quality", 1)
	set_quality(quality)

func _save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("graphics", "quality", quality)
	cfg.save(SETTINGS_FILE)
