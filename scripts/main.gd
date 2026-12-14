extends Node3D
## Ang Huling Tanod, Godot remake, v0.9: Night 1 is playable.
## Day: collect driftwood and scrap (F), build torches, barricades and a watchtower (1, 2, 3).
## Night: Kordan ships come to the dock; raiders who land walk to the radio. Protect it until dawn.
## Everything is built from code here so it is easy to read top to bottom.
## Controls: WASD walk, Q / E turn the camera, mouse wheel zooms, the mouse aims the lighthouse,
## click a lit enemy to shoot, F collect, 1/2/3 build, N start the night early, R restart,
## G graphics quality (Low / Medium / High, saved).

const WATER_LEVEL := 0.12
const BEACHES := [Vector2(23, 21), Vector2(-20, 24), Vector2(-37, -2.4), Vector2(43, -2.6)]   # the four beaches where boats try to land
const SHOOT_RANGE := 18.0
const RELOAD := 1.0                       # seconds between crossbow shots

# ---- the night-1 rules
enum Phase { DAY, DUSK, NIGHT, DAWN, LOST }
const DAY_LENGTH := 150.0                 # seconds of daylight to prepare
const DUSK_LENGTH := 4.0
const NIGHT_LENGTH := 150.0               # seconds until dawn
const NIGHT1_SHIPS := [6.0, 22.0, 40.0, 58.0, 78.0, 98.0, 118.0]   # when each ship sets out (seconds into the night)
const RAIDERS_PER_SHIP := 3

var hf: HeightField
var rng := RandomNumberGenerator.new()
var lighthouse: Lighthouse
var tanod: Tanod
var rig: CameraRig
var parols: Array[OmniLight3D] = []
var boats: Array[Boat] = []
var night := 0.0
var night_goal := 0.0
var sunk_count := 0
var landed_count := 0
var phase := Phase.DAY
var phase_time := 0.0
var _ships_sent := 0
var wood := 1
var scrap := 0
var radio: Radio
var paths: IslandPaths
var raiders: Array[Raider] = []
var raiders_stopped := 0
var torches: Array[TorchPost] = []
var barricades: Array = []
var towers: Array[Watchtower] = []
var salvage: Array[Salvage] = []
var _reload := 0.0
var _build_kind := ""
var _ghost: Node3D
var _ghost_ring: MeshInstance3D
var _ghost_ok := false
var _range_decal: Decal
var _dock_start := Vector3.ZERO
var _msg := Label.new()
var _msg_time := 0.0
var _radio_bar := ProgressBar.new()
var _res_label := Label.new()
var _build_label := Label.new()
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
	_show_message("DAY 1\nGather driftwood and scrap (F), and build your defences (1, 2, 3).\nThe Kordan come at dusk. Protect the radio.", 7.0)

# ---------------------------------------------------------------- setup

func _setup_input() -> void:
	var keys := {
		"move_up": [KEY_W, KEY_UP], "move_down": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
		"turn_left": [KEY_Q], "turn_right": [KEY_E], "toggle_quality": [KEY_G],
		"collect": [KEY_F], "build_1": [KEY_1], "build_2": [KEY_2], "build_3": [KEY_3],
		"start_night": [KEY_N], "restart": [KEY_R], "cancel": [KEY_ESCAPE],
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
	radio = Radio.new()
	radio.position = hf.nearest_spot(post.x - 2.0, post.z - 1.4, 0.5, 5.0)
	add_child(radio)
	radio.destroyed.connect(_lose)
	_place_salvage(wreck)
	var keep_clear := [lighthouse.position, post, lapu_spot, dock_start, wreck, radio.position]
	# trees, palms, bushes, flowers and rocks from the model packs in assets/
	_vegetation = Vegetation.new()
	_vegetation.name = "Vegetation"
	add_child(_vegetation)
	_vegetation.populate(hf, rng, keep_clear)

	# grass, kept off paths around the buildings
	_grass = TerrainBuilder.build_grass(hf, rng, 45000, keep_clear)
	# walking routes for raiders, including the dock deck
	paths = IslandPaths.new(hf)
	paths.add_deck(Vector3(_dock_end.x, 0, _dock_end.y), _dock_start, WATER_LEVEL + 0.55)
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
	_dock_start = Vector3(start.x - out.x * 1.5, 0, start.y - out.y * 1.5)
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
	return Vector3(c.x, c.y, c.z)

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
	# a faint circle on the ground showing how far the crossbow reaches (shown at night)
	var img := Image.create(256, 256, false, Image.FORMAT_RGBA8)
	for y in 256:
		for x in 256:
			var d := Vector2(x - 127.5, y - 127.5).length() / 127.5
			var a := clampf(1.0 - absf(d - 0.97) / 0.03, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 0.95, 0.8, a))
	_range_decal = Decal.new()
	_range_decal.texture_albedo = ImageTexture.create_from_image(img)
	_range_decal.size = Vector3(SHOOT_RANGE * 2.0, 12.0, SHOOT_RANGE * 2.0)
	_range_decal.cull_mask = 1
	add_child(_range_decal)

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
	# the radio's health, top middle
	var radio_box := VBoxContainer.new()
	radio_box.anchor_left = 0.5
	radio_box.anchor_right = 0.5
	radio_box.offset_left = -170
	radio_box.offset_right = 170
	radio_box.offset_top = 16
	var radio_title := Label.new()
	radio_title.text = "RADIO"
	radio_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	radio_title.add_theme_font_size_override("font_size", 18)
	radio_title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	radio_box.add_child(radio_title)
	_radio_bar.max_value = Radio.MAX_HP
	_radio_bar.value = Radio.MAX_HP
	_radio_bar.show_percentage = false
	_radio_bar.custom_minimum_size = Vector2(340, 16)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("#e0503a")
	fill.set_corner_radius_all(6)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0, 0, 0, 0.45)
	back.set_corner_radius_all(6)
	_radio_bar.add_theme_stylebox_override("fill", fill)
	_radio_bar.add_theme_stylebox_override("background", back)
	radio_box.add_child(_radio_bar)
	hud_layer.add_child(radio_box)
	# resources and score, under the phase line
	_res_label.position = Vector2(24, 58)
	_res_label.add_theme_font_size_override("font_size", 20)
	_res_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	hud_layer.add_child(_res_label)
	# what you can build, bottom middle
	_build_label.anchor_left = 0.5
	_build_label.anchor_right = 0.5
	_build_label.anchor_top = 1.0
	_build_label.anchor_bottom = 1.0
	_build_label.offset_left = -560
	_build_label.offset_right = 560
	_build_label.offset_top = -92
	_build_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_build_label.add_theme_font_size_override("font_size", 20)
	_build_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	hud_layer.add_child(_build_label)
	# big messages in the middle (day start, dusk, win, lose)
	_msg.anchor_left = 0.5
	_msg.anchor_right = 0.5
	_msg.anchor_top = 0.3
	_msg.offset_left = -600
	_msg.offset_right = 600
	_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_msg.add_theme_font_size_override("font_size", 30)
	_msg.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	_msg.add_theme_constant_override("shadow_offset_x", 3)
	_msg.add_theme_constant_override("shadow_offset_y", 3)
	hud_layer.add_child(_msg)
	var help := Label.new()
	help.text = "WASD walk    Q/E turn    wheel zoom    click a lit enemy to shoot    F collect    G graphics"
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
	elif event.is_action_pressed("toggle_quality"):
		set_quality((quality + 1) % 3)
		_save_settings()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			rig.zoom_by(-2.0)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			rig.zoom_by(2.0)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if _build_kind != "":
				_place_build()
			else:
				_shoot(_mouse_ground())
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_cancel_build()
	elif event.is_action_pressed("build_1"):
		_select_build("torch")
	elif event.is_action_pressed("build_2"):
		_select_build("barricade")
	elif event.is_action_pressed("build_3"):
		_select_build("tower")
	elif event.is_action_pressed("cancel"):
		_cancel_build()
	elif event.is_action_pressed("collect"):
		_collect()
	elif event.is_action_pressed("start_night"):
		if phase == Phase.DAY:
			_begin_dusk()
	elif event.is_action_pressed("restart"):
		get_tree().reload_current_scene()

func _process(delta: float) -> void:
	_time += delta
	night = move_toward(night, night_goal, delta * 0.3)   # about 3 seconds through sunset or sunrise
	RenderingServer.global_shader_parameter_set("player_pos", tanod.global_position)

	# walk relative to the camera
	var input := Input.get_vector("move_left", "move_right", "move_down", "move_up")
	var axes := rig.ground_axes()
	tanod.walk(axes[0] * input.y + axes[1] * input.x, delta)

	# the lighthouse follows the mouse
	var aim = _mouse_ground()
	if aim != null:
		lighthouse.aim = aim
		lighthouse.has_aim = true

	_update_phase(delta)
	_reload = maxf(0.0, _reload - delta)
	for b in boats.duplicate():
		if not is_instance_valid(b):      # a ship that was removed without telling us: forget it
			boats.erase(b)
			continue
		b.is_lit = _is_lit(b.position)
	for r in raiders.duplicate():
		if not is_instance_valid(r):
			raiders.erase(r)
			continue
		r.is_lit = _is_lit(r.position)
	_update_ghost()
	if _range_decal:
		_range_decal.position = tanod.global_position + Vector3(0, 2, 0)
		_range_decal.visible = phase == Phase.NIGHT or phase == Phase.DUSK
		_range_decal.modulate.a = 0.35 if _reload <= 0.0 else 0.12
	if _msg_time > 0.0:
		_msg_time -= delta
		_msg.modulate.a = clampf(_msg_time, 0.0, 1.0)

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
	_update_hud()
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
	for t in torches:
		if Vector2(p.x - t.position.x, p.z - t.position.z).length() < TorchPost.LIGHT_RADIUS:
			return true
	for t in towers:
		if Vector2(p.x - t.position.x, p.z - t.position.z).length() < 6.0:
			return true
	return Vector2(p.x - tanod.position.x, p.z - tanod.position.z).length() < 5.0

func _shoot(at) -> void:
	if at == null or phase == Phase.LOST:
		return
	if _reload > 0.0:
		return
	var best: Node3D = null
	var best_d := 2.4
	for e in _enemies():
		if e.targeted or not e.is_lit:
			continue
		var d := Vector2(e.position.x - at.x, e.position.z - at.z).length()
		var reach := Vector2(e.position.x - tanod.position.x, e.position.z - tanod.position.z).length()
		if d < best_d and reach < SHOOT_RANGE:
			best = e
			best_d = d
	if best:
		_fire_at(best)

## Ships and raiders that are still in the fight.
func _enemies() -> Array:
	var out: Array = []
	for b in boats:
		if is_instance_valid(b) and not b.sinking:
			out.append(b)
	for r in raiders:
		if is_instance_valid(r) and not r.dead:
			out.append(r)
	return out

## For watchtowers: the closest lit enemy within range, or null.
func nearest_enemy(from: Vector3, reach: float) -> Node3D:
	var best: Node3D = null
	var best_d := reach
	for e in _enemies():
		if e.targeted or not e.is_lit:
			continue
		var d := Vector2(e.position.x - from.x, e.position.z - from.z).length()
		if d < best_d:
			best = e
			best_d = d
	return best

## The tanod turns, fires his crossbow, and the bolt flies to the target.
func _fire_at(target: Node3D) -> void:
	_reload = RELOAD
	tanod.shoot_at(target.global_position)
	fire_bolt(tanod.global_position + Vector3(0, 1.0, 0), target)

## A bolt from `from` to a target (used by the tanod and the watchtowers). The target is hit when it lands.
func fire_bolt(from: Vector3, target: Node3D) -> void:
	target.targeted = true
	var to := target.global_position + Vector3(0, 0.8, 0)
	Fx.bolt(self, from, to, func() -> void:
		if is_instance_valid(target):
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
	# raiders jump off: onto the dock if the ship tied up there, else onto the beach
	var at := b.global_position
	if b.dock_end != Vector2.INF:
		at = Vector3(_dock_end.x, WATER_LEVEL + 0.55, _dock_end.y)
	else:
		at = hf.nearest_spot(at.x, at.z, 0.3, 2.0)
	for k in RAIDERS_PER_SHIP:
		var r := Raider.new()
		r.paths = paths
		r.radio = radio
		r.barricades = barricades
		r.position = at + Vector3(randf_range(-0.6, 0.6), 0, randf_range(-0.6, 0.6))
		r.position.y = paths.height_at(r.position.x, r.position.z)
		add_child(r)
		r.died.connect(_on_raider_died)
		raiders.append(r)
	_show_message("Raiders landed! Stop them before they reach the radio.", 3.0)

func _on_raider_died(r: Raider) -> void:
	raiders_stopped += 1
	raiders.erase(r)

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

# ---------------------------------------------------------------- night 1: day, dusk, night, dawn

func _update_phase(delta: float) -> void:
	if phase == Phase.DAWN or phase == Phase.LOST:
		return
	phase_time += delta
	match phase:
		Phase.DAY:
			night_goal = 0.0
			if phase_time >= DAY_LENGTH:
				_begin_dusk()
		Phase.DUSK:
			if phase_time >= DUSK_LENGTH:
				phase = Phase.NIGHT
				phase_time = 0.0
				_ships_sent = 0
				_show_message("NIGHT 1\nAim the lighthouse with the mouse. Shoot what the light finds.", 4.0)
		Phase.NIGHT:
			while _ships_sent < NIGHT1_SHIPS.size() and phase_time >= NIGHT1_SHIPS[_ships_sent]:
				_spawn_ship_to_dock()
				_ships_sent += 1
			if phase_time >= NIGHT_LENGTH and _ships_sent >= NIGHT1_SHIPS.size() and _enemies().is_empty():
				_win()

func _begin_dusk() -> void:
	phase = Phase.DUSK
	phase_time = 0.0
	night_goal = 1.0
	_cancel_build()
	_show_message("Dusk falls.\nThe Kordan are coming. Protect the radio!", 4.0)

## Night 1 is the first night: every ship heads for the dock.
func _spawn_ship_to_dock() -> void:
	var out := atan2(_dock_end.y, _dock_end.x) + rng.randf_range(-0.35, 0.35)
	var b := Boat.new()
	b.hf = hf
	b.position = Vector3(_dock_end.x + cos(out) * 34.0, Boat.WATER_Y, _dock_end.y + sin(out) * 34.0)
	add_child(b)
	b.dock_end = _dock_end
	b.aim_at(_dock_end)
	b.landed.connect(_on_boat_landed)
	b.sunk.connect(_on_boat_sunk)
	boats.append(b)

func _win() -> void:
	phase = Phase.DAWN
	night_goal = 0.0
	_show_message("NIGHT 1 SURVIVED\nShips sunk: %d     Raiders stopped: %d     Radio: %d%%\n\n\"May natitira pa tayo.\"\nPress R to play again" % [sunk_count, raiders_stopped, int(radio.hp)], 9999.0)

func _lose() -> void:
	phase = Phase.LOST
	_show_message("THE RADIO WENT SILENT\nThe world no longer hears Isla Dulo.\n\nPress R to try again", 9999.0)

func _show_message(text: String, seconds: float) -> void:
	_msg.text = text
	_msg_time = seconds
	_msg.modulate.a = 1.0

func _update_hud() -> void:
	match phase:
		Phase.DAY:
			_hud.text = "DAY 1     Dusk in %s     (N: start the night now)" % _clock(DAY_LENGTH - phase_time)
		Phase.DUSK:
			_hud.text = "DUSK"
		Phase.NIGHT:
			if phase_time < NIGHT_LENGTH:
				_hud.text = "NIGHT 1     Dawn in %s" % _clock(NIGHT_LENGTH - phase_time)
			else:
				_hud.text = "NIGHT 1     Dawn is near: stop the last of them"
		Phase.DAWN:
			_hud.text = "DAWN"
		Phase.LOST:
			_hud.text = "NIGHT 1"
	var bow := "ready" if _reload <= 0.0 else "reloading"
	_res_label.text = "Wood %d     Scrap %d          Sunk %d     Raiders stopped %d     Crossbow: %s" % [wood, scrap, sunk_count, raiders_stopped, bow]
	_radio_bar.value = radio.hp
	if _build_kind != "":
		var k: Dictionary = Structures.KINDS[_build_kind]
		_build_label.text = "Placing %s: click to build, right-click to cancel" % k.name
	else:
		var parts := []
		var n := 1
		for kind in ["torch", "barricade", "tower"]:
			var k: Dictionary = Structures.KINDS[kind]
			var cost := "%d wood" % k.wood + (", %d scrap" % k.scrap if k.scrap > 0 else "")
			parts.append("[%d] %s  (%s)" % [n, k.name, cost])
			n += 1
		_build_label.text = "     ".join(parts)

func _clock(seconds: float) -> String:
	var s := maxi(0, ceili(seconds))
	return "%d:%02d" % [s / 60, s % 60]

## Where the mouse points on the ground (or on the water), or null.
func _mouse_ground():
	var mouse := get_viewport().get_mouse_position()
	var from := rig.camera.project_ray_origin(mouse)
	var dir := rig.camera.project_ray_normal(mouse)
	var t := 0.0
	for i in 500:
		t += 0.5
		var p := from + dir * t
		var g := maxf(paths.height_at(p.x, p.z) if paths else hf.at(p.x, p.z), WATER_LEVEL)
		if p.y <= g:
			return Vector3(p.x, g, p.z)
	return null

# ---------------------------------------------------------------- collecting

func _place_salvage(wreck_spot: Vector3) -> void:
	var w := Salvage.new()
	w.kind = "scrap"
	w.amount = 2
	w.uses = 2
	w.position = wreck_spot
	add_child(w)
	salvage.append(w)
	# driftwood on every beach (two piles each)
	for beach in BEACHES:
		for k in 2:
			var d := Salvage.new()
			d.kind = "wood"
			d.amount = 1
			d.position = hf.nearest_spot(beach.x + rng.randf_range(-5, 5), beach.y + rng.randf_range(-4, 4), 0.25, 1.0)
			d.rotation.y = rng.randf() * TAU
			add_child(d)
			salvage.append(d)

func _collect() -> void:
	var best: Salvage = null
	var best_d := 2.4
	for sv in salvage:
		if not is_instance_valid(sv) or sv.uses <= 0:
			continue
		var d := Vector2(sv.position.x - tanod.position.x, sv.position.z - tanod.position.z).length()
		if d < best_d:
			best = sv
			best_d = d
	if best == null:
		_float_text(tanod.global_position + Vector3(0, 2.2, 0), "Nothing to collect here", Color(1, 1, 1, 0.8))
		return
	var got := best.take()
	tanod.pick_up()
	if best.kind == "wood":
		wood += got
		_float_text(best.global_position + Vector3(0, 1.2, 0), "+%d wood" % got, Color("#ffd89a"))
	else:
		scrap += got
		_float_text(best.global_position + Vector3(0, 1.2, 0), "+%d scrap%s" % [got, "" if best.uses > 0 else " (the wreck is picked clean)"], Color("#cfe3ff"))

## A little text that floats up and fades (for +2 wood and such).
func _float_text(at: Vector3, text: String, color: Color) -> void:
	var l := Label3D.new()
	l.text = text
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.font_size = 48
	l.outline_size = 10
	l.modulate = color
	l.pixel_size = 0.01
	l.position = at
	add_child(l)
	var tw := l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "position:y", at.y + 1.2, 1.4)
	tw.tween_property(l, "modulate:a", 0.0, 1.4).set_delay(0.5)
	tw.chain().tween_callback(l.queue_free)

# ---------------------------------------------------------------- building

func _select_build(kind: String) -> void:
	if phase == Phase.DAWN or phase == Phase.LOST:
		return
	var k: Dictionary = Structures.KINDS[kind]
	if wood < k.wood or scrap < k.scrap:
		_float_text(tanod.global_position + Vector3(0, 2.2, 0), "%s needs %d wood%s" % [k.name, k.wood, (" and %d scrap" % k.scrap) if k.scrap > 0 else ""], Color("#ffb0a0"))
		return
	_cancel_build()
	_build_kind = kind
	# a see-through preview that follows the mouse
	_ghost = Structures.make(kind)
	_ghost.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(_ghost)
	for n in _ghost.find_children("*", "GeometryInstance3D", true, false):
		(n as GeometryInstance3D).transparency = 0.5
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ghost_ring = MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = k.radius
	t.outer_radius = k.radius + 0.12
	t.rings = 24
	t.ring_segments = 3
	_ghost_ring.mesh = t
	_ghost_ring.scale = Vector3(1, 0.15, 1)
	_ghost_ring.position.y = 0.08
	var rm := StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ghost_ring.material_override = rm
	_ghost.add_child(_ghost_ring)

func _cancel_build() -> void:
	_build_kind = ""
	if _ghost:
		_ghost.queue_free()
		_ghost = null

func _update_ghost() -> void:
	if _ghost == null:
		return
	var at = _mouse_ground()
	if at == null:
		_ghost.visible = false
		_ghost_ok = false
		return
	_ghost.visible = true
	_ghost.position = at
	var away := Vector2(at.x - tanod.position.x, at.z - tanod.position.z)
	if _build_kind == "barricade" and away.length() > 0.1:
		_ghost.rotation.y = atan2(away.x, away.y)     # the stakes face away from you
	_ghost_ok = _can_build_at(at)
	(_ghost_ring.material_override as StandardMaterial3D).albedo_color = Color(0.4, 1, 0.5, 0.8) if _ghost_ok else Color(1, 0.35, 0.3, 0.8)

func _can_build_at(at: Vector3) -> bool:
	var k: Dictionary = Structures.KINDS[_build_kind]
	if hf.at(at.x, at.z) < 0.3 or hf.slope(at.x, at.z) > 0.7:
		return false
	if Vector2(at.x - tanod.position.x, at.z - tanod.position.z).length() > 10.0:
		return false
	var others: Array = [radio] + torches + barricades + towers
	for o in others:
		if is_instance_valid(o) and Vector2(at.x - o.position.x, at.z - o.position.z).length() < k.radius + 1.0:
			return false
	return true

func _place_build() -> void:
	if not _ghost_ok or _ghost == null:
		_float_text(tanod.global_position + Vector3(0, 2.2, 0), "Can't build there", Color("#ffb0a0"))
		return
	var kind := _build_kind
	var k: Dictionary = Structures.KINDS[kind]
	if wood < k.wood or scrap < k.scrap:
		_cancel_build()
		return
	wood -= k.wood
	scrap -= k.scrap
	var at := _ghost.position
	var turn := _ghost.rotation.y
	_cancel_build()
	var thing: Node3D = Structures.make(kind)
	thing.position = at
	thing.rotation.y = turn
	add_child(thing)
	match kind:
		"torch":
			torches.append(thing as TorchPost)
		"barricade":
			barricades.append(thing)
			paths.set_blocked(at, k.radius, true)
			(thing as Barricade).broken.connect(func(b: Barricade) -> void:
				barricades.erase(b)
				paths.set_blocked(b.position, Structures.KINDS["barricade"].radius, false))
		"tower":
			(thing as Watchtower).game = self
			towers.append(thing)
	_float_text(at + Vector3(0, 2.0, 0), "%s built" % k.name, Color("#c8ffb0"))
