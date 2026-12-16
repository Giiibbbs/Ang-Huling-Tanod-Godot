extends Node3D
## Ang Huling Tanod, Godot remake, v1.3: seven nights. Keep the radio alive until rescue comes at the 7th dawn.
## (Plan for the whole game: design/game-brief.md. Numbers to balance it: tweaks.gd, or F1 in the game.)
## Day: take the tools from the hut, then cut bamboo and trees (wood), break stone on the mountain (bato),
##   mine iron ore in the cave (bakal), search the wreck and the crates that wash ashore (scrap).
##   You carry 6 things at a time: bring them to the stockpile by the hut. Building uses the stockpile.
##   Scout from the lighthouse or the mountain top to see which beach the ships will land on tonight.
## Night: Kordan ships come to that beach; raiders who land walk to the radio. Protect it until dawn.
##   Repair the radio with scrap (F). Upgrade the lighthouse lamp with stone, scrap and iron.
## Everything is built from code here so it is easy to read top to bottom.
## Controls: WASD walk, Q / E turn the camera, mouse wheel zooms, the mouse aims the lighthouse,
## click a lit enemy to shoot, F use / hold F to work, 1/2/3 build, N start the night early, R restart,
## G graphics quality (Low / Medium / High, saved).

const WATER_LEVEL := 0.12
const BEACHES := [Vector2(23, 21), Vector2(-20, 24), Vector2(-37, -2.4), Vector2(43, -2.6)]   # the four beaches where boats try to land
const BEACH_NAMES := ["south beach", "wreck beach (south-west)", "west beach", "east beach, at the dock"]
const DOCK_BEACH := 3
const SHOOT_RANGE := 18.0                 # the crossbow reaches this far (26 after the range upgrade)
var shoot_range := SHOOT_RANGE
# (crossbow reload: Tweaks.crossbow_reload)

# ---- the night-1 rules
enum Phase { DAY, DUSK, NIGHT, DAWN, LOST }
const DUSK_LENGTH := 4.0
# (day length, night length, raiders per ship: see Tweaks)
const LAST_NIGHT := 7
const ERUPTION_NIGHT := 5
const FIRE_SHIP_NIGHT := 6       # from this night a fire ship shoots flaming arrows at the camp
const CAPTAIN_NIGHT := 7         # the Kapitan comes ashore
const FIRE_RADIUS := 2.2        # a fire bolt also hits raiders this close to where it lands
## Each night: how many ships, and on how many beaches they land at once. New enemy types come in later versions.
const NIGHTS := [
	{"ships": 7, "beaches": 1},
	{"ships": 9, "beaches": 1},
	{"ships": 10, "beaches": 2},
	{"ships": 12, "beaches": 2},
	{"ships": 13, "beaches": 2},
	{"ships": 15, "beaches": 3},
	{"ships": 18, "beaches": 3},
]

# ---- the day: gathering
# (carry limit: Tweaks.carry_limit)
const RESOURCE_KINDS := ["wood", "stone", "scrap", "iron", "sand", "fish", "coconut", "kamote", "gabi", "rice"]
const RESOURCE_NAMES := {"wood": "wood", "stone": "stone", "scrap": "scrap", "iron": "iron", "sand": "sand",
	"fish": "fish", "coconut": "coconut", "kamote": "kamote", "gabi": "gabi", "rice": "rice"}
## Food, in the order it's eaten at breakfast.
const FOOD := ["fish", "coconut", "kamote", "gabi", "rice"]
const SANDBAG_COST := {"sand": 6}
## The villagers hiding on the island: one more can be found each day from Day 2.
const SURVIVORS := [
	{"name": "Mang Isko", "model": "Barbarian", "day": 2, "place": "mangroves",
		"story": "Salamat, tanod! I've hidden in the mangrove roots since the raid. I can fish, farm, anything. Just give me a roof."},
	{"name": "Lito", "model": "Mage", "day": 3, "place": "kapilya",
		"story": "I'm Lito, the sacristan. I stayed to look after the kapilya. Let me help you keep the radio going."},
	{"name": "Aling Nena", "model": "Mage", "day": 4, "place": "barangay",
		"story": "Anak, you came! My store is gone, but I can still carry, count and cook."},
	{"name": "Jun", "model": "Barbarian", "day": 5, "place": "fort",
		"story": "I hid in the old fort's tower. I'm a karpintero: I can build anything you need."},
	{"name": "Tess", "model": "Knight", "day": 6, "place": "wreck",
		"story": "The last banca overturned. I swam to the old wreck and waited. You're the first light I've seen in days."},
]

# ---- the story: the radio each morning gives a task, and journal pages are found around the island
## One task per day. key: what finishes it (a page id, "scout", "cannon", "bell"); place: where its gold marker goes.
const TASKS := [
	{"radio": "This is the Coast Guard. We hear you, Isla Dulo. The storm blocks every boat: hold on for seven nights.",
		"task": "Take your tools, gather, and scout where the Kordan will land.", "key": "scout", "place": "lighthouse", "reward": {}},
	{"radio": "Fishermen on the mainland say Mang Isko never came home. His banca was last seen by the mangroves.",
		"task": "Find Mang Isko's banca at the mangroves.", "key": "isko", "place": "mangroves", "reward": {"fish": 2}},
	{"radio": "There's an old Spanish fort on your south point. Its cannon might still fire.",
		"task": "Repair the cannon at the old Spanish fort.", "key": "cannon", "place": "fort", "reward": {"scrap": 2}},
	{"radio": "If the kapilya bell rings, anyone hiding on the island will know someone is still there.",
		"task": "Fix the bell at the kapilya.", "key": "bell", "place": "kapilya", "reward": {"wood": 4}},
	{"radio": "The barangay hall kept a notice for every family. Find out what happened to your village.",
		"task": "Search the barangay hall in the ruins.", "key": "kagawad", "place": "barangay", "reward": {"iron": 1, "scrap": 2}},
	{"radio": "Years ago a Kordan ship wrecked on your south-west beach. Their captain's log may tell us what they want.",
		"task": "Find the captain's log at the shipwreck.", "key": "captain", "place": "wreck", "reward": {"iron": 2}},
	{"radio": "Last night, Tanod. We are close. Keep the radio on.",
		"task": "Survive the last night.", "key": "", "place": "", "reward": {}},
]
## The Talaarawan: notes left around the island. Find all seven.
const PAGES := {
	"kagawad": ["Notice at the barangay hall", "TO ALL RESIDENTS OF ISLA DULO: a strong storm is coming. Everyone leaves for the mainland\non the morning bancas. Bring only what you can carry. The tanod stays to keep the lighthouse\nand the radio.\n                                                                                    — Kagawad Ramon"],
	"nena": ["Note on the sari-sari store counter", "Utang list closed. Dark sails came at dawn: three, then five. They are not fishermen.\nIf you are reading this, I took the children to the boats. God keep our tanod.\n                                                                                    — Aling Nena"],
	"isko": ["Mang Isko's note, tucked in his banca", "I saw where they anchor: behind the rocks, waiting for nights with no moon. They hate light.\nWhatever happens, keep the lighthouse burning. I'll hide in the roots until the boats come back.\n                                                                                    — Isko"],
	"sacristan": ["Inside the kapilya", "When they landed I rang the bell so the people would run to the boats. They cut the rope.\nThe bell is still good; it only needs a new rope.\nKung may makarinig nito, huwag kang susuko. (If anyone hears this, don't give up.)\n                                                                                    — the sacristan"],
	"plaque": ["Stone plaque at the fort", "BALUARTE DE ISLA DULO, 1789.\nBuilt by the people of the island to watch for raiders from the sea.\nWhen the watchmen lit their fires, the village knew to hide.\nThe island has always had a tanod."],
	"captain": ["Kordan captain's log, water-stained", "Isla Dulo has the only radio between here and the shipping lanes. Silence it and no patrol\ncomes for a week. Then the island, its harbour and its fish are ours.\nThe old man in the lighthouse is alone. It will be easy."],
	"lolo": ["Carved into the cave wall", "Lolo Andoy, tanod, 1974. My grandfather said the stone on the islet is where Lapu-Lapu's\nspirit rests. Bring him offerings, and on the darkest night he will stand with you.\nI never needed him. I hope you do not either."],
}
const CRATE_EVERY := Vector2(18.0, 30.0)  # seconds between crates washing ashore (by day)
const MAX_CRATES := 3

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
## What is in the stockpile (building and repairs use this) and what is in the tanod's hands.
var stock := {"wood": 0, "stone": 0, "scrap": 0, "iron": 0, "sand": 0, "fish": 0, "coconut": 0, "kamote": 0, "gabi": 0, "rice": 0}
var carry := {"wood": 0, "stone": 0, "scrap": 0, "iron": 0, "sand": 0, "fish": 0, "coconut": 0, "kamote": 0, "gabi": 0, "rice": 0}
var farm: Farm
var _ore_pos := Vector3.ZERO
var traps: Array = []                # SpikeTrap
var _palisade_slots: Array = []      # PalisadeSlot, in a ring around the camp
var survivors: Array = []            # Survivor
var hut_slots: Array = []            # HutSlot, inside the palisade
var camp_center := Vector3.ZERO
var _camp_radius := 9.0
var _lost: Array = []                # names of survivors killed
var places: Places
var pages_read: Array = []
var task_done := false
var busog := false                  # ate fish this morning: works faster today
var fishing_spot: Spot
var _task_marker: Node3D
var _task_label := Label.new()
var _page_panel: PanelContainer
var _page_label := Label.new()
var _wreck_spot := Vector3.ZERO
var banca: Banca
var boat_ride: Banca                # the banca he's rowing, or null when on foot
var lapu_shrine: LapuShrine
var _lapu_light: OmniLight3D
var lapu_used := false              # Lapu-Lapu's spirit helps only once
var crossbow_level := 0             # 1 after the workbench upgrade: faster reload
var _map: MapScreen
var tools := {}                     # "axe", "pickaxe" once taken from the hut
var scouted := false                # has he seen where tonight's ships will land?
var day_number := 1                 # which day / night of the seven
var tonight_beaches: Array = []     # indexes into BEACHES where tonight's ships land, picked each day
var _ship_times: Array = []         # when each of tonight's ships sets out (seconds into the night)
var _night_start := {}              # counts at dusk, for the dawn summary
var _snapshot := {}                 # the state at dusk, so a lost night can be retried
var _spawns: Array = []             # where each bamboo / tree / stone / ore started, so they can grow back
var _summary: PanelContainer
var _summary_label := Label.new()
var _summary_button := Button.new()
var _tweak_panel: TweakPanel
var _admin: AdminPanel
var god_mode := false
# ---- nights 6 and 7
var blazes: Array = []             # fires burning on things you built
var captain: Raider = null         # the Kapitan, once ashore
var captain_down := false
var _fire_ship_time := INF
var _captain_time := INF
var _fire_anchor := Vector2.INF
var _boss_box: VBoxContainer
var _boss_bar := ProgressBar.new()
var _rescue_ship: Node3D              # admin: the radio and the survivors can't be hurt
var luck := RandomNumberGenerator.new()   # for things that change each game (the world itself stays the same)
var interactables: Array = []      # everything F can be used on (Interactable)
var stockpile: Stockpile
var _target: Interactable           # what F would use right now
var _work_target: Interactable
var _auto_work: Interactable        # tapped F once: finish this one piece of work without holding F
var _work_progress := 0.0
var _prompt := Label.new()
var _work_bar := ProgressBar.new()
var _crate_timer := 10.0
var _landing_markers: Array = []
var _summit := Vector3.ZERO
var volcano: Volcano
var _camp := Vector3.ZERO
var radio: Radio
var paths: IslandPaths
var raiders: Array[Raider] = []
var raiders_stopped := 0
var torches: Array[TorchPost] = []
var barricades: Array = []
var towers: Array[Watchtower] = []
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
	luck.randomize()
	Tweaks.load_saved()
	_setup_input()
	hf = HeightField.new()
	_build_world_light()
	_build_ground_and_sea()
	_build_lighthouse()
	volcano = Volcano.new()
	volcano.hf = hf
	volcano.game = self
	add_child(volcano)
	_build_props()
	_build_tanod_and_camera()
	_build_screen_effects()
	_load_settings()
	_start_day(1)

# ---------------------------------------------------------------- setup

func _setup_input() -> void:
	var keys := {
		"move_up": [KEY_W, KEY_UP], "move_down": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
		"turn_left": [KEY_Q], "turn_right": [KEY_E], "toggle_quality": [KEY_G], "tweaks": [KEY_F1], "admin": [KEY_F2], "teleport": [KEY_T],
		"collect": [KEY_F], "build_1": [KEY_1], "build_2": [KEY_2], "build_3": [KEY_3], "build_4": [KEY_4], "build_5": [KEY_5], "map": [KEY_M],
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
	interactables.append(radio)
	# the stockpile in front of the hut, and the tool rack beside it
	stockpile = Stockpile.new()
	stockpile.position = hf.nearest_spot(post.x + 0.6, post.z + 3.2, 0.5, 5.0)
	add_child(stockpile)
	var rack := ToolRack.new()
	rack.position = hf.nearest_spot(post.x + 2.3, post.z - 0.4, 0.5, 5.0)
	rack.rotation.y = -0.6
	_add_interactable(rack)
	# walking routes for raiders (also used to check that things are reachable)
	paths = IslandPaths.new(hf)
	paths.add_deck(Vector3(_dock_end.x, 0, _dock_end.y), _dock_start, WATER_LEVEL + 0.55)
	_place_salvage(wreck)
	_plan_palisade([post, radio.position, stockpile.position, rack.position, _camp])
	_plan_huts([post, radio.position, stockpile.position, rack.position, _camp, _camp + Vector3(-1.6, 0, 0.4)])
	_place_sandbags()
	_wreck_spot = wreck
	_add_page(wreck + Vector3(1.8, 0.1, -1.2), "captain")
	places = Places.new()
	places.game = self
	places.hf = hf
	places.name = "Places"
	add_child(places)
	places.build()
	var keep_clear := [lighthouse.position, post, lapu_spot, dock_start, wreck, radio.position, stockpile.position, rack.position, _camp, _camp + Vector3(-1.6, 0, 0.4)]
	for slot in _palisade_slots:
		keep_clear.append(slot.position)
	keep_clear.append_array(_place_scout_points(post))
	keep_clear.append_array(_place_resources(post))
	# trees, palms, bushes, flowers and rocks from the model packs in assets/
	_vegetation = Vegetation.new()
	_vegetation.name = "Vegetation"
	add_child(_vegetation)
	farm = Farm.new()
	farm.game = self
	farm.hf = hf
	farm.name = "Farm"
	add_child(farm)
	farm.build(stockpile.position, places.spots.mangroves, _ore_pos)
	_vegetation.clear_areas = places.clear_areas + farm.clear_areas + [[camp_center, _camp_radius - 0.6]]
	_vegetation.populate(hf, rng, keep_clear)
	farm.add_palms(_vegetation.palm_spots)
	_make_forest_choppable()

	# grass, kept off paths around the buildings
	var bare := [[places.spots.kapilya, 4.2], [places.spots.fort, 4.8]] + farm.clear_areas
	_grass = TerrainBuilder.build_grass(hf, rng, 45000, keep_clear, bare)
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
	_build_campfire(hf.nearest_spot(at.x - 2.6, at.z + 2.4, 0.5, 5.0))
	var l := OmniLight3D.new()
	l.light_color = Color("#ffcf6a")
	l.light_energy = 1.2
	l.omni_range = 3.0
	l.position = Vector3(0.35, 0.5, 1.0)
	hut.add_child(l)
	parols.append(l)

## The tanod's campfire by the hut, with his bedroll and a few supplies. It lights the camp at night.
## Models: Kenney "Survival Kit" (CC0).
func _build_campfire(at: Vector3) -> void:
	_camp = at
	_place("res://assets/kenney_survival/campfire-pit.glb", at, 0.3, 4.0)
	var fire := Fx.fire(0.55, 18)
	fire.position = at + Vector3(0, 0.3, 0)
	add_child(fire)
	var l := OmniLight3D.new()
	l.light_color = Color("#ff9a45")
	l.omni_range = 6.0
	l.position = at + Vector3(0, 0.9, 0)
	add_child(l)
	parols.append(l)     # flickers like the lanterns, and counts as light at night
	var bed := hf.nearest_spot(at.x - 1.6, at.z + 0.4, 0.4, 5.0)
	_place("res://assets/kenney_survival/bedroll.glb", bed, 1.2, 3.0)
	_place("res://assets/kenney_survival/barrel.glb", hf.nearest_spot(at.x + 0.2, at.z + 1.7, 0.4, 5.0), 0.0, 2.2)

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
	var boat_at := start + out * piece * 3.0 + side * 1.8
	banca = Banca.new()
	banca.hf = hf
	banca.water_y = WATER_LEVEL
	banca.position = Vector3(boat_at.x, WATER_LEVEL - 0.15, boat_at.y)
	banca.rotation.y = yaw
	_add_interactable(banca)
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
	_lapu_light = l
	# a small altar at the islet's landing place, by the water (the stone itself stands on the steep top)
	var landing := at
	var best := INF
	for k in 160:
		var a := k * 0.39
		var r := 1.5 + k * 0.04
		var x := at.x + cos(a) * r
		var z := at.z + sin(a) * r
		var h := hf.at(x, z)
		if h > 0.2 and h < 1.6 and hf.slope(x, z) < 1.0 and hf.sea_dist(x, z) < 2.4:
			var d := Vector2(x - at.x, z - at.z).length()
			if d < best:
				best = d
				landing = Vector3(x, h, z)
	lapu_shrine = LapuShrine.new()
	lapu_shrine.position = landing
	_add_interactable(lapu_shrine)
	var altar := MeshKit.mat("#8f8a80")
	MeshKit.box(self, Vector3(0.9, 0.5, 0.6), altar, landing + Vector3(0, 0.25, 0))
	MeshKit.box(self, Vector3(1.1, 0.08, 0.75), altar, landing + Vector3(0, 0.54, 0))
	for sx in [-0.35, 0.35]:
		MeshKit.cylinder(self, 0.04, 0.04, 0.18, 6, MeshKit.mat("#f2ead6"), landing + Vector3(sx, 0.67, 0))
		MeshKit.box(self, Vector3(0.05, 0.08, 0.05), MeshKit.glow("#ffc070", 3.0), landing + Vector3(sx, 0.8, 0))

## Each offering makes the stone's crack glow brighter.
func lapu_glow(n: int) -> void:
	_lapu_light.light_energy = 0.8 + n * 1.2
	_lapu_light.omni_range = 3.0 + n * 1.5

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
	_range_decal.size = Vector3(shoot_range * 2.0, 12.0, shoot_range * 2.0)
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
	# the Kapitan's health, under the radio's
	_boss_box = VBoxContainer.new()
	_boss_box.anchor_left = 0.5
	_boss_box.anchor_right = 0.5
	_boss_box.offset_left = -170
	_boss_box.offset_right = 170
	_boss_box.offset_top = 62
	var boss_title := Label.new()
	boss_title.text = "KAPITAN"
	boss_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_title.add_theme_font_size_override("font_size", 16)
	boss_title.add_theme_color_override("font_color", Color("#ff9a7a"))
	boss_title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	_boss_box.add_child(boss_title)
	_boss_bar.max_value = Raider.CAPTAIN_HP
	_boss_bar.show_percentage = false
	_boss_bar.custom_minimum_size = Vector2(340, 12)
	var bfill := StyleBoxFlat.new()
	bfill.bg_color = Color("#8a1a1a")
	bfill.set_corner_radius_all(5)
	_boss_bar.add_theme_stylebox_override("fill", bfill)
	_boss_bar.add_theme_stylebox_override("background", back)
	_boss_box.add_child(_boss_bar)
	_boss_box.visible = false
	hud_layer.add_child(_boss_box)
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
	# what F does here, bottom middle, above the build bar, with a bar that fills while you work
	_prompt.anchor_left = 0.5
	_prompt.anchor_right = 0.5
	_prompt.anchor_top = 1.0
	_prompt.anchor_bottom = 1.0
	_prompt.offset_left = -500
	_prompt.offset_right = 500
	_prompt.offset_top = -210
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.add_theme_font_size_override("font_size", 26)
	_prompt.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	_prompt.add_theme_constant_override("shadow_offset_x", 2)
	_prompt.add_theme_constant_override("shadow_offset_y", 2)
	_prompt.visible = false
	hud_layer.add_child(_prompt)
	_work_bar.anchor_left = 0.5
	_work_bar.anchor_right = 0.5
	_work_bar.anchor_top = 1.0
	_work_bar.anchor_bottom = 1.0
	_work_bar.offset_left = -140
	_work_bar.offset_right = 140
	_work_bar.offset_top = -132
	_work_bar.offset_bottom = -120
	_work_bar.show_percentage = false
	var wfill := StyleBoxFlat.new()
	wfill.bg_color = Color("#ffd37a")
	wfill.set_corner_radius_all(6)
	var wback := StyleBoxFlat.new()
	wback.bg_color = Color(0, 0, 0, 0.5)
	wback.set_corner_radius_all(6)
	_work_bar.add_theme_stylebox_override("fill", wfill)
	_work_bar.add_theme_stylebox_override("background", wback)
	_work_bar.visible = false
	hud_layer.add_child(_work_bar)
	# the dawn summary: a dark panel in the middle with a button to go on
	_summary = PanelContainer.new()
	_summary.anchor_left = 0.5
	_summary.anchor_right = 0.5
	_summary.anchor_top = 0.5
	_summary.anchor_bottom = 0.5
	_summary.offset_left = -430
	_summary.offset_right = 430
	_summary.offset_top = -190
	_summary.offset_bottom = 190
	var sbg := StyleBoxFlat.new()
	sbg.bg_color = Color(0.04, 0.05, 0.07, 0.85)
	sbg.set_corner_radius_all(14)
	sbg.content_margin_left = 30
	sbg.content_margin_right = 30
	sbg.content_margin_top = 24
	sbg.content_margin_bottom = 24
	_summary.add_theme_stylebox_override("panel", sbg)
	var sbox := VBoxContainer.new()
	sbox.alignment = BoxContainer.ALIGNMENT_CENTER
	sbox.add_theme_constant_override("separation", 18)
	_summary.add_child(sbox)
	_summary_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_summary_label.add_theme_font_size_override("font_size", 24)
	sbox.add_child(_summary_label)
	_summary_button.add_theme_font_size_override("font_size", 22)
	_summary_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_summary_button.focus_mode = Control.FOCUS_NONE
	_summary_button.pressed.connect(_continue)
	sbox.add_child(_summary_button)
	_summary.visible = false
	hud_layer.add_child(_summary)
	# the task line, under the resources
	_task_label.position = Vector2(24, 150)
	_task_label.add_theme_font_size_override("font_size", 19)
	_task_label.add_theme_color_override("font_color", Color("#ffe27a"))
	_task_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	_task_label.add_theme_constant_override("shadow_offset_x", 2)
	_task_label.add_theme_constant_override("shadow_offset_y", 2)
	hud_layer.add_child(_task_label)
	# a journal page, read big
	_page_panel = PanelContainer.new()
	_page_panel.anchor_left = 0.5
	_page_panel.anchor_right = 0.5
	_page_panel.anchor_top = 0.5
	_page_panel.anchor_bottom = 0.5
	_page_panel.offset_left = -470
	_page_panel.offset_right = 470
	_page_panel.offset_top = -170
	_page_panel.offset_bottom = 170
	var pbg := StyleBoxFlat.new()
	pbg.bg_color = Color("#efe3c4")
	pbg.set_corner_radius_all(6)
	pbg.border_color = Color("#a8884f")
	pbg.set_border_width_all(3)
	pbg.content_margin_left = 34
	pbg.content_margin_right = 34
	pbg.content_margin_top = 24
	pbg.content_margin_bottom = 24
	_page_panel.add_theme_stylebox_override("panel", pbg)
	_page_label.add_theme_font_size_override("font_size", 20)
	_page_label.add_theme_color_override("font_color", Color("#3a2a18"))
	_page_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_page_panel.add_child(_page_label)
	_page_panel.visible = false
	hud_layer.add_child(_page_panel)
	_map = MapScreen.new()
	_map.game = self
	hud_layer.add_child(_map)
	_tweak_panel = TweakPanel.new()
	hud_layer.add_child(_tweak_panel)
	_admin = AdminPanel.new()
	_admin.game = self
	hud_layer.add_child(_admin)
	var help := Label.new()
	help.text = "WASD walk    Q/E turn    wheel zoom    click a lit enemy to shoot    F use    M map    G graphics    F1 tweaks"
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
	elif event.is_action_pressed("build_4"):
		_select_build("wall")
	elif event.is_action_pressed("build_5"):
		_select_build("spikes")
	elif event.is_action_pressed("map"):
		_map.toggle()
	elif event.is_action_pressed("build_3"):
		_select_build("tower")
	elif event.is_action_pressed("cancel"):
		_page_panel.visible = false
		_cancel_build()
	elif event.is_action_pressed("collect"):
		if _page_panel.visible:
			_page_panel.visible = false
		else:
			_use()
	elif event.is_action_pressed("start_night"):
		if phase == Phase.DAY:
			_begin_dusk()
	elif event.is_action_pressed("restart"):
		if event is InputEventKey and (event as InputEventKey).ctrl_pressed:
			get_tree().reload_current_scene()      # Ctrl+R: a new game from Day 1
		elif phase == Phase.LOST:
			_retry_night()
	elif event.is_action_pressed("tweaks"):
		_tweak_panel.visible = not _tweak_panel.visible
		_admin.visible = false
	elif event.is_action_pressed("admin"):
		_admin.toggle()
		_tweak_panel.visible = false
	elif event.is_action_pressed("teleport") and _admin.visible:
		admin_teleport()
	elif event.is_action_pressed("ui_accept") and phase == Phase.DAWN and _summary.visible:
		_continue()

func _process(delta: float) -> void:
	_time += delta
	night = move_toward(night, night_goal, delta * 0.3)   # about 3 seconds through sunset or sunrise
	RenderingServer.global_shader_parameter_set("player_pos", tanod.global_position)

	# walk relative to the camera, or keep working while F is held
	var input := Input.get_vector("move_left", "move_right", "move_down", "move_up")
	if boat_ride:
		_target = null
		boat_ride.row(input, rig.ground_axes(), delta)
		tanod.position = boat_ride.seat()
		tanod.rotation.y = boat_ride.heading
	else:
		_target = _find_target()
		if not _work(input, delta):
			var axes := rig.ground_axes()
			tanod.walk(axes[0] * input.y + axes[1] * input.x, delta)
	_drop_off()
	_update_crates(delta)

	# the lighthouse follows the mouse
	var aim = _mouse_ground()
	if aim != null:
		lighthouse.aim = aim
		lighthouse.has_aim = true

	_update_phase(delta)
	_reload = maxf(0.0, _reload - delta)
	if boats.any(func(b) -> bool: return not is_instance_valid(b)):
		# a ship that was removed without telling us: forget it
		boats.assign(boats.filter(func(b) -> bool: return is_instance_valid(b)))
	if raiders.any(func(r) -> bool: return not is_instance_valid(r)):
		raiders.assign(raiders.filter(func(r) -> bool: return is_instance_valid(r)))
	for b in boats:
		b.is_lit = not b.unsinkable and (_is_lit(b.position) or (b is FireShip and b.anchored))
	for r in raiders:
		r.is_lit = _is_lit(r.position)
	_boss_box.visible = is_instance_valid(captain) and not captain.dead
	if _boss_box.visible:
		_boss_bar.value = captain.hits_left()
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
	if volcano.lights(p.x, p.z):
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
		if d < best_d and reach < shoot_range:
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
	_reload = Tweaks.crossbow_reload * (0.55 if crossbow_level > 0 else 1.0)
	tanod.shoot_at(target.global_position)
	fire_bolt(tanod.global_position + Vector3(0, 1.0, 0), target, farm.forge.has("arrowheads"), farm.forge.has("fire_bolts"))

## A bolt from `from` to a target (used by the tanod and the watchtowers). The target is hit when it lands.
## With iron arrowheads (`pierce`), the bolt also hits another raider standing close behind the first.
func fire_bolt(from: Vector3, target: Node3D, pierce := false, fire := false) -> void:
	target.targeted = true
	var to := target.global_position + Vector3(0, 0.8, 0)
	Fx.bolt(self, from, to, func() -> void:
		if is_instance_valid(target):
			to = target.global_position + Vector3(0, 0.8, 0)
			target.hit()
		if fire:
			# a fire bolt bursts where it hits and catches everyone close by
			Fx.chips(self, to, Color("#ff8a2a"))
			var flame := Fx.fire(0.9, 18)
			flame.position = Vector3(to.x, to.y - 0.5, to.z)
			add_child(flame)
			get_tree().create_timer(1.2).timeout.connect(flame.queue_free)
			for r in raiders.duplicate():
				if is_instance_valid(r) and r != target and not r.dead and Vector2(r.position.x - to.x, r.position.z - to.z).length() < FIRE_RADIUS:
					r.hit()
		if pierce:
			for r in raiders:
				if is_instance_valid(r) and r != target and not r.dead and Vector2(r.position.x - to.x, r.position.z - to.z).length() < 2.5:
					r.hit()
					break)

func _on_boat_landed(b: Boat) -> void:
	landed_count += 1
	boats.erase(b)
	# raiders jump off: onto the dock if the ship tied up there, else onto the beach
	var at := b.global_position
	if b.dock_end != Vector2.INF:
		at = Vector3(_dock_end.x, WATER_LEVEL + 0.55, _dock_end.y)
	else:
		at = hf.nearest_spot(at.x, at.z, 0.3, 2.0)
	for k in Tweaks.raiders_per_ship:
		# from Night 3, one in each landing party is a fast scout; from Night 4, one is a brute
		_spawn_raider(at, day_number >= 3 and k == 0, day_number >= 4 and k == Tweaks.raiders_per_ship - 1 and k > 0)
	_show_message("Raiders landed! Stop them before they reach the radio.", 3.0)

func _on_raider_died(r: Raider) -> void:
	raiders_stopped += 1
	raiders.erase(r)
	if r.captain:
		_captain_falls()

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
			if phase_time >= Tweaks.day_length:
				_begin_dusk()
		Phase.DUSK:
			if phase_time >= DUSK_LENGTH:
				phase = Phase.NIGHT
				phase_time = 0.0
				_ships_sent = 0
				_plan_ships()
				var hint := "Aim the lighthouse with the mouse. Shoot what the light finds." if day_number == 1 else "%d ships are coming." % _ship_times.size()
				_show_message("NIGHT %d\n%s" % [day_number, hint], 4.0)
				_clear_markers()
				_plan_specials()
				if day_number == FIRE_SHIP_NIGHT:
					_show_message("NIGHT %d\n%s\nA big ship with fire on its deck is coming. It will shoot flaming arrows at the camp:\nput out fires with F, and sink it (4 hits)." % [day_number, hint], 7.0)
				elif day_number == CAPTAIN_NIGHT:
					_show_message("THE LAST NIGHT\n%s\nThe Kordan's Kapitan himself is coming. Hold the radio until dawn." % hint, 7.0)
				if day_number == ERUPTION_NIGHT:
					volcano.erupt()
					_show_message("NIGHT %d\nBULKAN IS ERUPTING!\nLava is running down the black gullies and rocks are falling on the mountain. %s" % [day_number, hint], 6.0)
		Phase.NIGHT:
			if day_number == LAST_NIGHT and not lapu_used and lapu_shrine.offerings >= LapuShrine.NEEDED and _radio_in_danger():
				_lapu_rises()
			if phase_time >= _fire_ship_time:
				_fire_ship_time = INF
				_spawn_fire_ship()
			if phase_time >= _captain_time:
				_captain_time = INF
				_spawn_flagship()
			while _ships_sent < _ship_times.size() and phase_time >= _ship_times[_ships_sent]:
				_spawn_ship(tonight_beaches[_ships_sent % tonight_beaches.size()])
				_ships_sent += 1
			if phase_time >= Tweaks.night_length and _ships_sent >= _ship_times.size() and _enemies().is_empty():
				_night_survived()
			elif phase_time >= Tweaks.night_length + 40.0 and _ships_sent >= _ship_times.size():
				# full daylight: the last raiders give up and run back to the sea
				for r in raiders:
					if is_instance_valid(r):
						r.retreat()
				raiders.clear()
				for b in boats:
					if is_instance_valid(b) and not b.sinking:
						b.queue_free()
				boats.clear()

## A new day: the island partly grows back, new beaches are picked for tonight, and the day timer starts.
## Everything you built, your stockpile and your tools stay.
func _start_day(n: int) -> void:
	day_number = n
	phase = Phase.DAY
	phase_time = 0.0
	night_goal = 0.0
	scouted = false
	_crate_timer = 10.0
	if n > 1:
		_regrow()
	# tonight's landing beaches, all different
	var pool := range(BEACHES.size())
	tonight_beaches = []
	var count: int = mini(NIGHTS[n - 1].beaches, pool.size())
	for k in count:
		tonight_beaches.append(pool.pop_at(luck.randi() % pool.size()))
	if _summary:
		_summary.visible = false
	# breakfast: a fish from the stockpile makes the tanod work faster all day
	busog = false
	var ate := ""
	if n > 1:
		for k in FOOD:
			if stock[k] > 0:
				stock[k] -= 1
				busog = true
				ate = k
				break
		if farm:
			farm.new_day()
		_feed_survivors()
	_spawn_survivors(n)
	volcano.rumbling = n == ERUPTION_NIGHT
	if n == ERUPTION_NIGHT + 1 and volcano.erupted and not volcano.cooled:
		volcano.cool()
		_add_basalt()
	elif n > ERUPTION_NIGHT + 1 and volcano.erupted:
		volcano.cold()
	if fishing_spot:
		fishing_spot.refill()
	_set_task()
	if n == 1:
		_show_message("DAY 1 OF 7\nRADIO: \"%s\"\nTake the tools from the workbench, gather (F), build (1, 2, 3), and scout. Protect the radio." % TASKS[0].radio, 9.0)
	else:
		var more := "They will land on %d beaches at once tonight." % count if count > 1 else "Scout where they will land."
		var food := ("You ate a %s for breakfast: busog! You work faster today." % ate) if busog else "Nothing to eat this morning. (Fish, coconuts, kamote, gabi or rice in the stockpile: a full stomach makes you work faster.)"
		var someone := ""
		for data in SURVIVORS:
			if data.day == n:
				someone = "\nSomeone was seen hiding near the %s (a gold ? on the map)." % ("old shipwreck" if data.place == "wreck" else str(data.place).replace("barangay", "barangay ruins"))
		if n == ERUPTION_NIGHT:
			someone += "\nThe ground keeps shaking and Bulkan is smoking hard. Stay out of the dark gullies on the mountain tonight."
		elif n == ERUPTION_NIGHT + 1 and volcano.erupted:
			someone += "\nThe lava cooled into black rock overnight. There's volcanic stone to break beside the streams."
		_show_message("DAY %d OF 7\nRADIO: \"%s\"\n%s  %s%s" % [n, TASKS[n - 1].radio, food, more, someone], 10.0)

## When each of tonight's ships sets out: spread over most of the night, a little random.
func _plan_ships() -> void:
	var n := maxi(1, roundi(NIGHTS[day_number - 1].ships * Tweaks.ship_scale))
	var last := Tweaks.night_length * 0.8
	_ship_times = []
	for k in n:
		var t := 6.0 + (last - 6.0) * (float(k) / maxf(1.0, n - 1.0))
		_ship_times.append(maxf(2.0, t + luck.randf_range(-3.0, 3.0)))
	_ship_times.sort()

func _begin_dusk() -> void:
	phase = Phase.DUSK
	phase_time = 0.0
	night_goal = 1.0
	_cancel_build()
	_take_snapshot()
	_night_start = {"sunk": sunk_count, "stopped": raiders_stopped, "landed": landed_count, "lost": _lost.size()}
	if scouted:
		_show_message("Dusk falls.\nThe Kordan are coming to the %s. Protect the radio!" % _beach_list(), 4.0)
	else:
		_show_message("Dusk falls.\nThe Kordan are coming, and you don't know where. Watch the sea!", 4.0)

func _beach_list() -> String:
	var names := []
	for b in tonight_beaches:
		names.append(BEACH_NAMES[b])
	return " and the ".join(names)

## A ship heads for one of tonight's beaches (the ones you can scout by day).
func _spawn_ship(beach_index: int) -> void:
	var goal: Vector2 = _dock_end if beach_index == DOCK_BEACH else BEACHES[beach_index]
	var out := atan2(goal.y, goal.x) + luck.randf_range(-0.35, 0.35)   # come in from the open sea
	var b := Boat.new()
	b.hf = hf
	b.position = Vector3(goal.x + cos(out) * 34.0, Boat.WATER_Y, goal.y + sin(out) * 34.0)
	add_child(b)
	if beach_index == DOCK_BEACH:
		b.dock_end = _dock_end
	b.aim_at(goal)
	b.landed.connect(_on_boat_landed)
	b.sunk.connect(_on_boat_sunk)
	boats.append(b)
	if places.bell_ready:
		places.ring_bell()
		_show_message("The kapilya bell rings: a ship is heading for the %s!" % BEACH_NAMES[beach_index], 3.0)

## Dawn: a summary of the night, then the next day (or, after the 7th night, rescue).
func _night_survived() -> void:
	phase = Phase.DAWN
	night_goal = 0.0
	_msg_time = 0.0
	_msg.modulate.a = 0.0
	var sunk: int = sunk_count - _night_start.get("sunk", 0)
	var stopped: int = raiders_stopped - _night_start.get("stopped", 0)
	var landed: int = landed_count - _night_start.get("landed", 0)
	if day_number >= LAST_NIGHT and _rescue_ship == null:
		_rescue_arrives()
		return
	if day_number >= LAST_NIGHT:
		_summary_label.text = "THE SEVENTH DAWN\n\nA ship's horn across the water: the coast guard is here.\nYou held Isla Dulo for seven nights, and saved %d of %d villagers.\n\nShips sunk: %d     Raiders stopped: %d     Radio: %d%%\n\n\"May natitira pa tayo.\"" % [alive_survivors().size(), SURVIVORS.size(), sunk_count, raiders_stopped, int(radio.hp)]
		_summary_button.text = "New game  (Ctrl+R)"
	else:
		var lost_line := ("\nLost tonight: %s" % ", ".join(_lost.slice(_night_start.get("lost", 0)))) if _lost.size() > _night_start.get("lost", 0) else ""
		var erupted_line := "\nBulkan erupted, and the island will never look the same." if day_number == ERUPTION_NIGHT and volcano.erupted else ""
		_summary_label.text = "NIGHT %d SURVIVED%s\n\nShips sunk: %d     Ships that landed: %d     Raiders stopped: %d\nRadio: %d%%     Survivors safe: %d%s\n\n%d more night%s until rescue." % [day_number, erupted_line, sunk, landed, stopped, int(radio.hp), alive_survivors().size(), lost_line, LAST_NIGHT - day_number, "" if LAST_NIGHT - day_number == 1 else "s"]
		_summary_button.text = "Continue to Day %d  (Enter)" % (day_number + 1)
	_summary.visible = true

func _continue() -> void:
	if day_number >= LAST_NIGHT:
		get_tree().reload_current_scene()
		return
	_start_day(day_number + 1)

# ---- nights 6 and 7: the fire ship, the Kapitan, the rescue

## Tonight's special ships: the fire ship (Nights 6-7) and the Kapitan's flagship (Night 7).
func _plan_specials() -> void:
	_fire_ship_time = Tweaks.night_length * 0.22 if day_number >= FIRE_SHIP_NIGHT else INF
	_captain_time = Tweaks.night_length * 0.5 if day_number >= CAPTAIN_NIGHT else INF

## Where the fire ship drops anchor: in deep water off the shore nearest the camp, with open sea behind it
## (so it can sail straight in).
func _fire_anchor_spot() -> Vector2:
	if _fire_anchor != Vector2.INF:
		return _fire_anchor
	var c := Vector2(camp_center.x, camp_center.z)
	var best := Vector2.INF
	var best_d := INF
	for k in 48:
		var dir := Vector2.from_angle(k * TAU / 48.0)
		var d := 4.0
		while d < 60.0 and hf.at(c.x + dir.x * d, c.y + dir.y * d) > -0.6:
			d += 0.5
		var clear := true
		var e := d + 6.0
		while e < d + 40.0:
			if hf.at(c.x + dir.x * e, c.y + dir.y * e) > -0.5:
				clear = false
				break
			e += 1.0
		if clear and d < best_d:
			best_d = d
			best = c + dir * (d + 6.0)
	_fire_anchor = best
	return best

func _spawn_fire_ship() -> void:
	var anchor := _fire_anchor_spot()
	var out := (anchor - Vector2(camp_center.x, camp_center.z)).normalized()
	var s := FireShip.new()
	s.hf = hf
	s.game = self
	s.anchor = anchor
	var start := anchor + out * 30.0
	s.position = Vector3(start.x, Boat.WATER_Y, start.y)
	add_child(s)
	s.aim_at(anchor)
	s.sunk.connect(_on_boat_sunk)
	s.sunk.connect(func(_b) -> void:
		_show_message("The fire ship is sinking!", 3.0))
	boats.append(s)
	if places.bell_ready:
		places.ring_bell()

func fire_ship_anchored(_s: FireShip) -> void:
	_show_message("The fire ship has dropped anchor off the camp!\nPut out the fires (F) and sink it: it's lit by its own fires.", 5.0)

## What a flaming arrow aims at: a watchtower or wooden wall near the camp, else the radio.
func fire_target(from: Vector3, reach: float) -> Node3D:
	var choices: Array = []
	for t in towers:
		if is_instance_valid(t):
			choices.append(t)
	for b in barricades:
		if is_instance_valid(b) and not b.stone:
			choices.append(b)
	choices = choices.filter(func(t) -> bool:
		return Vector2(t.global_position.x - from.x, t.global_position.z - from.z).length() < reach \
			and not blazes.any(func(f) -> bool: return is_instance_valid(f) and f.target == t))
	var radio_free := not blazes.any(func(f) -> bool: return is_instance_valid(f) and f.target == radio)
	if radio_free and Vector2(radio.position.x - from.x, radio.position.z - from.z).length() < reach and (choices.is_empty() or luck.randf() < 0.3):
		return radio
	if choices.is_empty():
		return null
	return choices[luck.randi() % choices.size()]

func set_on_fire(target: Node3D) -> void:
	if blazes.any(func(f) -> bool: return is_instance_valid(f) and f.target == target):
		return
	var f := Blaze.new()
	f.target = target
	f.position = target.global_position
	_add_interactable(f)
	blazes.append(f)
	float_text(target.global_position + Vector3(0, 2.6, 0), "Sunog!", Color("#ff8a4a"))

## A fire is out (by you, or by a villager: `who`).
func put_out(f: Blaze, who := "") -> void:
	blazes.erase(f)
	Fx.chips(self, f.global_position + Vector3(0, 1.0, 0), Color("#cfd8dc"))
	float_text(f.global_position + Vector3(0, 2.4, 0), ("%s put out the fire" % who) if who != "" else "Fire's out", Color("#cfe8ff"))
	f.queue_free()

## A watchtower that burned too long falls in.
func burn_down(t: Node3D) -> void:
	for f in blazes.duplicate():
		if is_instance_valid(f) and f.target == t:
			blazes.erase(f)
			f.queue_free()
	Fx.chips(self, t.global_position + Vector3(0, 1.5, 0), Color("#3a2a20"))
	float_text(t.global_position + Vector3(0, 3.0, 0), "The tower burned down", Color("#ff8a4a"))
	towers.erase(t)
	t.queue_free()

## A villager at the camp close to `at`, who can help (put out a fire).
func villager_near(at: Vector3, r: float):
	for sv in survivors:
		if sv.state == "camp" and Vector2(sv.position.x - at.x, sv.position.z - at.z).length() < r:
			return sv
	return null

## Night 7: the Kapitan's big ship heads for the dock. Bolts can't sink it.
func _spawn_flagship() -> void:
	var goal := _dock_end
	var out := atan2(goal.y, goal.x)
	var b := Boat.new()
	b.hf = hf
	b.model = "res://assets/kenney_pirate/ship-pirate-large.glb"
	b.model_scale = 0.42
	b.unsinkable = true
	b.position = Vector3(goal.x + cos(out) * 36.0, Boat.WATER_Y, goal.y + sin(out) * 36.0)
	add_child(b)
	b.dock_end = _dock_end
	b.aim_at(goal)
	b.landed.connect(_on_flagship_landed)
	boats.append(b)
	var flag: Node3D = load("res://assets/kenney_pirate/flag-pirate.glb").instantiate()
	flag.scale = Vector3.ONE * 0.6
	flag.position = Vector3(0, 3.2, 0)
	b.add_child(flag)
	_show_message("THE KAPITAN'S SHIP!\nIt's heading for the dock, too big to sink with bolts.\nMeet him when he lands: it takes %d hits to bring him down." % Raider.CAPTAIN_HP, 6.0)
	if places.bell_ready:
		places.ring_bell()

func _on_flagship_landed(b: Boat) -> void:
	landed_count += 1
	boats.erase(b)
	var at := Vector3(_dock_end.x, WATER_LEVEL + 0.55, _dock_end.y)
	captain = _spawn_raider(at, false, false, true)
	for k in 2:
		_spawn_raider(at, k == 0, k == 1)
	_show_message("THE KAPITAN IS ASHORE!\nStop him before he reaches the radio.", 4.0)

## One raider at `at` (a scout, a brute, or the Kapitan).
func _spawn_raider(at: Vector3, is_scout := false, is_brute := false, is_captain := false) -> Raider:
	var r := Raider.new()
	r.scout = is_scout
	r.brute = is_brute
	r.captain = is_captain
	r.paths = paths
	r.radio = radio
	r.barricades = barricades
	r.survivors = survivors
	r.position = at + Vector3(randf_range(-0.7, 0.7), 0, randf_range(-0.7, 0.7))
	r.position.y = paths.height_at(r.position.x, r.position.z)
	add_child(r)
	r.died.connect(_on_raider_died)
	if is_captain:
		r.rallied.connect(_captain_rallies)
	raiders.append(r)
	return r

## Half beaten, the Kapitan blows his horn: two more raiders come off his ship at the dock.
func _captain_rallies(_r: Raider) -> void:
	var at := Vector3(_dock_end.x, WATER_LEVEL + 0.55, _dock_end.y)
	for k in 2:
		_spawn_raider(at, k == 0, false)
	_show_message("The Kapitan blows his horn: more Kordan come off his ship!", 3.0)
	rig.shake(0.3)

## The Kapitan is down: the rest lose heart and run for the sea, and no more ships come.
func _captain_falls() -> void:
	captain_down = true
	_show_message("THE KAPITAN HAS FALLEN!\nThe Kordan lose heart and run for their ships.", 6.0)
	rig.shake(0.6)
	for r in raiders.duplicate():
		if is_instance_valid(r) and not r.dead:
			r.retreat()
	raiders.assign(raiders.filter(func(r) -> bool: return is_instance_valid(r) and not r.dead))
	for b in boats:
		if is_instance_valid(b) and not b.sinking and not (b is FireShip):
			b.queue_free()
	boats.assign(boats.filter(func(b) -> bool: return is_instance_valid(b) and b is FireShip and not b.is_queued_for_deletion()))
	_ships_sent = _ship_times.size()

## The seventh dawn: the coast guard ship sails in to the dock, then the ending.
func _rescue_arrives() -> void:
	for f in blazes:
		if is_instance_valid(f):
			f.queue_free()
	blazes.clear()
	var ship: Node3D = load("res://assets/kenney_pirate/ship-large.glb").instantiate()
	ship.scale = Vector3.ONE * 0.45
	var out := Vector2(_dock_end.x, _dock_end.y).normalized()
	var from := _dock_end + out * 40.0
	var to := _dock_end + out * 5.0
	ship.position = Vector3(from.x, Boat.WATER_Y - 0.3, from.y)
	ship.rotation.y = atan2(-out.x, -out.y)
	add_child(ship)
	_rescue_ship = ship
	# the coast guard's blue light
	var beacon := OmniLight3D.new()
	beacon.light_color = Color("#5ab0ff")
	beacon.omni_range = 12.0
	beacon.position = Vector3(0, 6.0, 0)
	ship.add_child(beacon)
	var lamp := MeshKit.lump(ship, 0.4, MeshKit.glow("#5ab0ff", 5.0), Vector3(0, 8.5, 0), 8)
	lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bt := beacon.create_tween().set_loops()
	bt.tween_property(beacon, "light_energy", 4.0, 0.4)
	bt.tween_property(beacon, "light_energy", 0.5, 0.4)
	var tw := ship.create_tween()
	tw.tween_property(ship, "position", Vector3(to.x, Boat.WATER_Y - 0.3, to.y), 10.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(_show_ending)
	_show_message("THE SEVENTH DAWN\nA ship's horn across the water...\nThe coast guard is here!", 9.0)

## The end: how it went for Isla Dulo depends on how many villagers you saved.
func _show_ending() -> void:
	var saved := alive_survivors().size()
	var total := SURVIVORS.size()
	var story := ""
	if saved == total:
		story = "Every villager of Isla Dulo walks up the gangplank: Mang Isko with his net, Lito with the\nkapilya's little bell, Aling Nena counting heads, Jun and Tess last of all. Nobody was left behind."
	elif saved > 0:
		var lost_names := ", ".join(_lost) if not _lost.is_empty() else "the ones you never found"
		story = "%d of %d villagers walk up the gangplank. The rest stay with the island: %s.\nThey will be remembered at the kapilya." % [saved, total, lost_names]
	else:
		story = "You walk up the gangplank alone. The others are with the island now.\nBut the radio never went silent, and because of that, the world knows what happened here."
	var pages_line := "\nYou found all seven pages of the talaarawan." if pages_read.size() >= PAGES.size() else "\nTalaarawan pages found: %d of %d." % [pages_read.size(), PAGES.size()]
	var kapitan := "The Kapitan fell on the last night." if captain_down else "The Kapitan escaped back to sea."
	_summary_label.text = "THE SEVENTH DAWN\n\n%s\n\n%s     Ships sunk: %d     Raiders stopped: %d     Radio: %d%%%s\n\nFrom the tanod's logbook:\n\"Pitong gabi. Hindi namatay ang ilaw. May natitira pa tayo.\"\n(Seven nights. The light never went out. Some of us are still here.)" % [story, kapitan, sunk_count, raiders_stopped, int(radio.hp), pages_line]
	_summary_button.text = "New game  (Ctrl+R)"
	_summary.visible = true

# ---- admin controls (F2), for testing

func admin_clear_enemies() -> void:
	for r in raiders:
		if is_instance_valid(r):
			r.queue_free()
	raiders.clear()
	for b in boats:
		if is_instance_valid(b):
			b.queue_free()
	boats.clear()

## Day: straight to dusk and the night.
func admin_skip_to_night() -> void:
	if phase == Phase.DAY:
		_begin_dusk()
	if phase == Phase.DUSK:
		phase_time = DUSK_LENGTH
		_update_phase(0.0)

## Ends tonight as if you held: no more ships, everyone gone, the dawn summary.
func admin_win_night() -> void:
	if phase == Phase.DAWN:
		return
	if phase == Phase.LOST:
		_retry_night()
	admin_skip_to_night()
	if phase == Phase.NIGHT:
		admin_clear_enemies()
		_ships_sent = _ship_times.size()
		_msg_time = 0.0
		_night_survived()

## Straight to the next morning (wins tonight if needed). On Day 7 this shows the ending.
func admin_next_day() -> void:
	admin_win_night()
	if day_number >= LAST_NIGHT:
		return
	_summary.visible = false
	_continue()

## Jump to the morning of day `n`. Things you built and your stock stay; the volcano and the survivors
## are set up as they would be by then.
func admin_go_to_day(n: int) -> void:
	admin_clear_enemies()
	for f in blazes:
		if is_instance_valid(f):
			f.queue_free()
	blazes.clear()
	captain = null
	captain_down = false
	if _rescue_ship:
		_rescue_ship.queue_free()
		_rescue_ship = null
	_clear_markers()
	_summary.visible = false
	_msg_time = 0.0
	if radio.hp <= 0.0:
		radio.revive(Radio.MAX_HP)
	if n <= ERUPTION_NIGHT:
		volcano.reset_eruption()
	elif not volcano.erupted:
		volcano.erupt()
		volcano.cool()
		_add_basalt()
	if n > ERUPTION_NIGHT + 1:
		volcano.cold()
	for d in range(1, n):
		_spawn_survivors(d)
	_start_day(n)
	_show_message("ADMIN: Day %d" % n, 2.0)

func admin_give(amount: int) -> void:
	for k in RESOURCE_KINDS:
		stock[k] += amount
	float_text(tanod.global_position + Vector3(0, 2.4, 0), "+%d of everything" % amount, Color("#ffcf9a"))

## Both tools, both crossbow upgrades and every forge upgrade.
func admin_unlock_all() -> void:
	tools = {"axe": true, "pickaxe": true}
	for t in interactables:
		if is_instance_valid(t) and t is ToolRack:
			t._axe.visible = false
			t._pick.visible = false
	crossbow_level = 2
	set_shoot_range(26.0)
	for u in Forge.UPGRADES:
		farm.forge.done[u.key] = true
	float_text(tanod.global_position + Vector3(0, 2.4, 0), "Everything unlocked", Color("#ffcf9a"))

func set_god_mode(on: bool) -> void:
	god_mode = on
	radio.invincible = on

func admin_heal() -> void:
	radio.revive(Radio.MAX_HP)
	for sv in survivors:
		if sv.state != "dead":
			sv.hp = Survivor.MAX_HP

func admin_kill_all() -> void:
	for r in raiders.duplicate():
		if is_instance_valid(r) and not r.dead:
			r.burn()
	for b in boats:
		if is_instance_valid(b) and not b.sinking:
			b.hit()

## Everyone found so far walks into camp (hiding or following).
func admin_survivors_home() -> void:
	for sv in survivors:
		if sv.state == "hiding" or sv.state == "following":
			sv.state = "camp"
			var a := randf() * TAU
			var at := camp_center + Vector3(cos(a), 0, sin(a)) * 2.5
			sv.position = Vector3(at.x, paths.height_at(at.x, at.z), at.z)
			survivor_arrived(sv)
			sv._show_label()

func admin_offerings() -> void:
	lapu_shrine.offerings = LapuShrine.NEEDED
	float_text(tanod.global_position + Vector3(0, 2.4, 0), "Lapu-Lapu has his offerings", Color("#ffcf9a"))

func admin_pages() -> void:
	for id in PAGES:
		if not id in pages_read:
			pages_read.append(id)
			task_progress(id)

## The tanod appears where the mouse points (on land you can stand on).
func admin_teleport() -> void:
	var p = _mouse_ground()
	if p == null or boat_ride:
		return
	var at: Vector3 = p
	if hf.at(at.x, at.z) < 0.2 or paths.grid.is_point_solid(paths.cell_of(at)):
		at = _safe_ground(at)
	tanod.position = Vector3(at.x, paths.height_at(at.x, at.z), at.z)
	for sv in survivors:
		if sv.state == "following":
			sv.position = tanod.position + Vector3(1.5, 0, 0)

# ---- the eruption (Night 5)

## Lava or a lava rock at `at`: whatever was built there burns, and raiders there burn.
func burn_at(at: Vector3, radius: float) -> void:
	for list in [torches, towers, traps]:
		for t in list.duplicate():
			if is_instance_valid(t) and Vector2(t.position.x - at.x, t.position.z - at.z).length() < radius:
				Fx.chips(self, t.position + Vector3(0, 0.6, 0), Color("#ff7a2a"))
				t.queue_free()
				list.erase(t)
	for b in barricades.duplicate():
		if is_instance_valid(b) and Vector2(b.position.x - at.x, b.position.z - at.z).length() < radius + 0.6:
			b.damage(999.0)
	for r in raiders:
		if is_instance_valid(r) and not r.dead and Vector2(r.position.x - at.x, r.position.z - at.z).length() < radius:
			r.burn()

## A lava rock lands: it burns what's there and knocks you (or a survivor) off your feet.
func bomb_hit(at: Vector3) -> void:
	burn_at(at, 1.7)
	var d := Vector2(tanod.position.x - at.x, tanod.position.z - at.z)
	if d.length() < 1.8 and not boat_ride:
		_knock_back(tanod, at)
		float_text(tanod.position + Vector3(0, 2.2, 0), "Aray!", Color("#ff9a5a"))
	for sv in survivors:
		if (sv.state == "following" or sv.state == "camp") and Vector2(sv.position.x - at.x, sv.position.z - at.z).length() < 1.6:
			sv.damage(40.0)
	rig.shake(clampf(1.0 - d.length() / 20.0, 0.0, 0.8))

## Pushes someone a couple of metres away from `from`, onto ground they can stand on.
func _knock_back(who: Node3D, from: Vector3) -> void:
	var away := Vector2(who.position.x - from.x, who.position.z - from.z)
	away = away.normalized() if away.length() > 0.05 else Vector2(1, 0)
	var spot := who.position + Vector3(away.x, 0, away.y) * 2.2
	var c := paths.cell_of(spot)
	if paths.grid.is_point_solid(c):
		spot = paths.cell_center(paths._nearest_open(c))
	who.position = Vector3(spot.x, paths.height_at(spot.x, spot.z), spot.z)

## Anyone standing where the lava has just come gets out of its way (to the nearest safe ground).
func escape_lava() -> void:
	var people: Array = [tanod]
	for sv in survivors:
		if sv.state == "following" or sv.state == "camp" or sv.state == "hiding":
			people.append(sv)
	for who in people:
		if not hf.is_lava(who.position.x, who.position.z):
			continue
		var spot := _safe_ground(who.position)
		who.position = Vector3(spot.x, paths.height_at(spot.x, spot.z), spot.z)
		if who == tanod:
			float_text(tanod.position + Vector3(0, 2.2, 0), "Mainit!", Color("#ff9a5a"))
	for r in raiders:
		if is_instance_valid(r) and not r.dead and hf.is_lava(r.position.x, r.position.z):
			r.burn()

## The closest spot to `p` that isn't lava, sea or a cliff.
func _safe_ground(p: Vector3) -> Vector3:
	var r := 0.6
	while r < 10.0:
		for k in 16:
			var a := k * TAU / 16.0
			var q := p + Vector3(cos(a), 0, sin(a)) * r
			if not hf.near_lava(q.x, q.z) and hf.at(q.x, q.z) > 0.3 and not paths.grid.is_point_solid(paths.cell_of(q)):
				return q
		r += 0.4
	return Vector3(camp_center.x, 0, camp_center.z)

## After the eruption: black volcanic boulders beside the cooled streams, to break for stone.
func _add_basalt() -> void:
	for fl in hf.flows:
		var pts: PackedVector2Array = fl.points
		for frac in [0.3, 0.55, 0.8]:
			var k := int((pts.size() - 1) * frac)
			var ahead := pts[mini(k + 1, pts.size() - 1)] - pts[maxi(k - 1, 0)]
			var side: Vector2 = Vector2(-ahead.y, ahead.x).normalized() * (fl.widths[k] + 0.9) * (1.0 if k % 2 else -1.0)
			var p: Vector2 = pts[k] + side
			var h := hf.at(p.x, p.y)
			if h < 0.5 or hf.slope(p.x, p.y) > 1.1 or not _reachable(stockpile.position, Vector3(p.x, h, p.y)):
				continue
			var r := ResourceNode.new()
			r.kind = "stone"
			r.dark = true
			r.variant = k
			r.position = Vector3(p.x, h, p.y)
			_add_interactable(r)

## The crossbow's reach (the range upgrade at the workbench makes it longer); the ring on the ground follows.
func set_shoot_range(r: float) -> void:
	shoot_range = r
	_range_decal.size = Vector3(r * 2.0, 12.0, r * 2.0)

func _lose() -> void:
	phase = Phase.LOST
	_show_message("THE RADIO WENT SILENT ON NIGHT %d\nThe world no longer hears Isla Dulo.\n\nR: try night %d again (from dusk)     Ctrl+R: new game" % [day_number, day_number], 9999.0)

## Remember how things stood at dusk, so a lost night can be played again from there.
func _take_snapshot() -> void:
	var builds := []
	var palisade := []
	for list in [torches, barricades, towers, traps]:
		for t in list:
			if is_instance_valid(t) and t is Barricade and (t as Barricade).palisade_slot >= 0:
				palisade.append((t as Barricade).palisade_slot)
				continue
			if is_instance_valid(t):
				var kind := "torch" if t is TorchPost else ("tower" if t is Watchtower else ("spikes" if t is SpikeTrap else ("wall" if (t as Barricade).stone else "barricade")))
				builds.append([kind, t.position, t.rotation.y])
	_snapshot = {"stock": stock.duplicate(), "carry": carry.duplicate(), "radio": radio.hp, "builds": builds,
		"tanod": tanod.position, "sunk": sunk_count, "stopped": raiders_stopped, "landed": landed_count,
		"scouted": scouted, "lapu_used": lapu_used, "palisade": palisade,
		"survivors": survivors.map(func(sv: Survivor) -> Array: return [sv, sv.state, sv.position]), "lost": _lost.duplicate()}

## Play the lost night again: ships and raiders go, buildings and stock go back to how they were at dusk.
func _retry_night() -> void:
	if _snapshot.is_empty():
		return
	for b in boats:
		if is_instance_valid(b):
			b.queue_free()
	boats.clear()
	for r in raiders:
		if is_instance_valid(r):
			r.queue_free()
	raiders.clear()
	for t in torches:
		if is_instance_valid(t):
			t.queue_free()
	for b in barricades:
		if is_instance_valid(b):
			paths.set_blocked(b.position, b.block_radius, false)
			b.queue_free()
	for slot in _palisade_slots:
		slot.set_built(false)
	for t in towers:
		if is_instance_valid(t):
			t.queue_free()
	for t in traps:
		if is_instance_valid(t):
			t.queue_free()
	traps.clear()
	torches.clear()
	barricades.clear()
	towers.clear()
	if day_number == ERUPTION_NIGHT:
		volcano.reset_eruption()
	for f in blazes:
		if is_instance_valid(f):
			f.queue_free()
	blazes.clear()
	captain = null
	captain_down = false
	for b in _snapshot.builds:
		_make_structure(b[0], b[1], b[2])
	for i in _snapshot.palisade:
		build_palisade(i)
	for entry in _snapshot.survivors:
		(entry[0] as Survivor).restore(entry[2], entry[1])
	_lost = _snapshot.lost.duplicate()
	stock = _snapshot.stock.duplicate()
	carry = _snapshot.carry.duplicate()
	stockpile.show_stock(stock)
	radio.revive(_snapshot.radio)
	tanod.position = _snapshot.tanod
	sunk_count = _snapshot.sunk
	raiders_stopped = _snapshot.stopped
	landed_count = _snapshot.landed
	scouted = _snapshot.scouted
	lapu_used = _snapshot.lapu_used
	boat_ride = null
	_reload = 0.0
	phase = Phase.DUSK
	phase_time = 0.0
	night_goal = 1.0
	_night_start = {"sunk": sunk_count, "stopped": raiders_stopped, "landed": landed_count}
	_show_message("NIGHT %d, AGAIN\nEverything is as it was at dusk." % day_number, 3.0)

## Morning: bamboo grows back, some trees and stones too, the ore cave gives a little more,
## and new driftwood washes up. (Crates keep coming by day as before.)
func _regrow() -> void:
	var grew := 0
	for sp in _spawns:
		var node = sp.node
		var gone: bool = not is_instance_valid(node) or (node as ResourceNode).uses <= 0
		if not gone:
			if sp.kind == "ore":
				(node as ResourceNode).uses = mini((node as ResourceNode).uses + 1, ResourceNode.KINDS.ore.uses)
			continue
		var chance := 0.35 if sp.kind != "ore" else 1.0
		if luck.randf() > chance:
			continue
		if is_instance_valid(node):
			node.queue_free()
		var r := ResourceNode.new()
		r.kind = sp.kind
		r.position = sp.position
		if sp.has("forest"):
			r.forest_tree = sp.forest
			Vegetation.show_tree(sp.forest)      # the tree is back in the forest
		else:
			r.variant = sp.variant
			r.rotation.y = sp.yaw
		_add_interactable(r)
		sp.node = r
		grew += 1
	for beach in BEACHES:
		var d := Salvage.new()
		d.kind = "wood"
		d.contents = {"wood": 1}
		d.position = hf.nearest_spot(beach.x + luck.randf_range(-5, 5), beach.y + luck.randf_range(-4, 4), 0.25, 1.0)
		d.rotation.y = luck.randf() * TAU
		_add_interactable(d)

func _show_message(text: String, seconds: float) -> void:
	_msg.text = text
	_msg_time = seconds
	_msg.modulate.a = 1.0

func _update_hud() -> void:
	match phase:
		Phase.DAY:
			var land: String = "Landing: scouted (red lights)" if scouted else "Landing: ? (scout it)"
			_hud.text = "DAY %d/7     Dusk in %s     %s" % [day_number, _clock(Tweaks.day_length - phase_time), land]
		Phase.DUSK:
			_hud.text = "DUSK"
		Phase.NIGHT:
			if phase_time < Tweaks.night_length:
				_hud.text = "NIGHT %d/7     Dawn in %s     Ships to come: %d" % [day_number, _clock(Tweaks.night_length - phase_time), _ship_times.size() - _ships_sent]
			else:
				_hud.text = "NIGHT %d/7     Dawn is near: stop the last of them" % day_number
		Phase.DAWN:
			_hud.text = "DAWN"
		Phase.LOST:
			_hud.text = "NIGHT %d/7" % day_number
	var bow := "ready" if _reload <= 0.0 else "reloading"
	var pile := []
	var food := 0
	for k in RESOURCE_KINDS:
		if k in FOOD:
			food += stock[k]
		else:
			pile.append("%s %d" % [str(RESOURCE_NAMES[k]).capitalize(), stock[k]])
	pile.append("Food %d" % food)
	var hands := []
	for k in RESOURCE_KINDS:
		if carry[k] > 0:
			hands.append("%d %s" % [carry[k], RESOURCE_NAMES[k]])
	var tool_list := []
	if has_tool("axe"):
		tool_list.append("palakol")
	if has_tool("pickaxe"):
		tool_list.append("piko")
	var line1 := "Stockpile:  %s" % "    ".join(pile)
	var line2 := "In hands: %s  (%d/%d)     Tools: %s" % [", ".join(hands) if not hands.is_empty() else "nothing", carried(), Tweaks.carry_limit, ", ".join(tool_list) if not tool_list.is_empty() else "none (they're at the hut)"]
	var line3 := "Sunk %d     Raiders stopped %d     Crossbow: %s" % [sunk_count, raiders_stopped, bow]
	_res_label.text = line1 + "\n" + line2 + ("\n" + line3 if phase != Phase.DAY else "")
	var t: Dictionary = TASKS[day_number - 1]
	var task_text: String = ("TASK (done): " if task_done else "TASK: ") + t.task
	var at_camp_n := 0
	var housed := 0
	var hiding := 0
	for sv in survivors:
		if sv.state == "camp":
			at_camp_n += 1
			if sv.home:
				housed += 1
		elif sv.state == "hiding":
			hiding += 1
	var surv := "     Survivors: %d at camp (%d with huts)%s" % [at_camp_n, housed, ("  +%d hiding somewhere!" % hiding) if hiding > 0 else ""]
	_task_label.text = "%s\nTalaarawan pages: %d/7     Offerings to Lapu-Lapu: %d/3%s%s     (M: map)" % [task_text, pages_read.size(), lapu_shrine.offerings, "     Busog: working faster today" if busog else "", surv]
	_update_prompt()
	_radio_bar.value = radio.hp
	if _build_kind != "":
		var k: Dictionary = Structures.KINDS[_build_kind]
		_build_label.text = "Placing %s: click to build, right-click to cancel" % k.name
	else:
		var parts := []
		var n := 1
		for kind in ["torch", "barricade", "tower", "wall", "spikes"]:
			var k: Dictionary = Structures.KINDS[kind]
			if day_number >= k.get("from_day", 1):
				parts.append("[%d] %s  (%s)" % [n, k.name, cost_text(k.cost)])
			n += 1
		_build_label.text = "     ".join(parts) + "     (from the stockpile)"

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

# ---------------------------------------------------------------- the day: gathering, carrying, scouting

func _add_interactable(thing: Interactable) -> void:
	add_child(thing)
	interactables.append(thing)

## The shipwreck (scrap, three searches) and driftwood on every beach (two piles each).
func _place_salvage(wreck_spot: Vector3) -> void:
	var w := Salvage.new()
	w.kind = "scrap"
	w.uses = 3
	w.contents = {"scrap": 1}
	w.position = wreck_spot
	_add_interactable(w)
	for beach in BEACHES:
		for k in 2:
			var d := Salvage.new()
			d.kind = "wood"
			d.contents = {"wood": 1}
			d.position = hf.nearest_spot(beach.x + rng.randf_range(-5, 5), beach.y + rng.randf_range(-4, 4), 0.25, 1.0)
			d.rotation.y = rng.randf() * TAU
			_add_interactable(d)

## Can you walk from `from` to `to`? (Uses the raiders' path finder, which is a little stricter than walking.)
func _reachable(from: Vector3, to: Vector3) -> bool:
	var r := paths.route(from, to)
	if r.is_empty():
		return false
	var end := r[r.size() - 1]
	return Vector2(end.x - to.x, end.z - to.z).length() < 1.6

## Two places to scout from: the lighthouse door, and a cairn on the highest spot you can walk to.
## Returns their spots, so plants don't grow on them.
func _place_scout_points(post: Vector3) -> Array:
	var lh := ScoutPoint.new()
	lh.lighthouse = lighthouse
	lh.position = lighthouse.position
	for k in 12:
		var a := k * TAU / 12.0 + PI / 2.0
		var p := hf.nearest_spot(lighthouse.position.x + cos(a) * 1.6, lighthouse.position.z + sin(a) * 1.6, 0.4, 12.0)
		if hf.slope(p.x, p.z) < 0.9 and _reachable(post, p):
			lh.position = p
			break
	_add_interactable(lh)
	_summit = _find_summit(post)
	var cairn := ScoutPoint.new()
	cairn.position = _summit
	_add_interactable(cairn)
	return [lh.position, _summit]

## The scouting spot on the volcano: on the crater rim, on the side facing the camera if it can be reached.
func _find_summit(post: Vector3) -> Vector3:
	for r: float in [HeightField.RIM_RADIUS + 1.0, HeightField.RIM_RADIUS + 2.0, HeightField.RIM_RADIUS + 3.0]:
		for k in 24:
			# start at the south (towards the camera) and swing out to both sides
			var a := PI / 2.0 + (k / 2 + 1) * 0.26 * (1 if k % 2 == 0 else -1)
			var x := HeightField.VOLCANO.x + cos(a) * r
			var z := HeightField.VOLCANO.y + sin(a) * r
			var p := Vector3(x, hf.at(x, z), z)
			if hf.near_lava(x, z) or hf.slope(x, z) > 1.0:
				continue
			if _reachable(post, p):
				return p
	return post

## Bamboo, trees to chop, boulders to break, and the iron-ore cave. Returns their spots.
func _place_resources(post: Vector3) -> Array:
	var spots: Array = []
	# (trees to chop are the forest's own trees: see _make_forest_choppable)
	_scatter_resources("stone", 10, func(x: float, z: float, h: float) -> bool:
		return h > 2.5 and h < 8.0 and hf.slope(x, z) > 0.25 and hf.slope(x, z) < 0.85, post, spots)
	spots.append(_place_ore_cave(post, spots))
	return spots

func _in_place(p: Vector3) -> bool:
	for a in places.clear_areas:
		if Vector2(p.x - a[0].x, p.z - a[0].z).length() < a[1]:
			return true
	return false

func add_interactable(thing: Interactable) -> void:
	_add_interactable(thing)

func _add_page(at: Vector3, id: String) -> void:
	var pg := Page.new()
	pg.id = id
	pg.position = at
	_add_interactable(pg)

## Every tree in the forest can be chopped with the palakol: each gets an invisible "chop here" spot.
func _make_forest_choppable() -> void:
	for e in _vegetation.forest:
		var r := ResourceNode.new()
		r.kind = "tree"
		r.forest_tree = e
		r.position = (e.xf as Transform3D).origin
		_add_interactable(r)
		_spawns.append({"kind": "tree", "forest": e, "position": r.position, "node": r})

func _scatter_resources(kind: String, count: int, grows_here: Callable, post: Vector3, spots: Array) -> void:
	var placed := 0
	var tries := 0
	var busy := [post, lighthouse.position, radio.position, stockpile.position, _summit]
	while placed < count and tries < count * 80:
		tries += 1
		var x := rng.randf_range(HeightField.MIN_X + 4, HeightField.MIN_X + HeightField.SIZE_X - 4)
		var z := rng.randf_range(HeightField.MIN_Z + 4, HeightField.MIN_Z + HeightField.SIZE_Z - 4)
		var h := hf.at(x, z)
		if not grows_here.call(x, z, h) or hf.near_lava(x, z):
			continue
		var p := Vector3(x, h, z)
		if _too_close(p, spots, 5.0) or _too_close(p, busy, 6.0) or _in_place(p) or not _reachable(post, p):
			continue
		var r := ResourceNode.new()
		r.kind = kind
		r.variant = placed
		r.position = Vector3(x, h - 0.05, z)
		r.rotation.y = rng.randf() * TAU
		_add_interactable(r)
		_spawns.append({"kind": kind, "variant": placed, "position": r.position, "yaw": r.rotation.y, "node": r})
		spots.append(p)
		placed += 1

## A small cave in the mountainside with iron ore (bakal) at its mouth. Needs the pickaxe.
func _place_ore_cave(post: Vector3, spots: Array) -> Vector3:
	var at := Vector3.INF
	for t in 600:
		var x := rng.randf_range(HeightField.MIN_X + 4, HeightField.MIN_X + HeightField.SIZE_X - 4)
		var z := rng.randf_range(HeightField.MIN_Z + 4, HeightField.MIN_Z + HeightField.SIZE_Z - 4)
		var h := hf.at(x, z)
		if h < 4.0 or h > 9.0 or hf.slope(x, z) < 0.35 or hf.slope(x, z) > 0.9 or hf.near_lava(x, z):
			continue
		# on the south side of the mountain, so the default camera (looking north) can see it
		var uphill_z := hf.at(x, z + 1) - hf.at(x, z - 1)
		if uphill_z > -0.4:
			continue
		var p := Vector3(x, h, z)
		if _too_close(p, spots, 5.0) or _too_close(p, [_summit], 6.0) or not _reachable(post, p):
			continue
		at = p
		break
	if at == Vector3.INF:
		at = hf.nearest_spot(_summit.x + 4.0, _summit.z + 4.0, 3.0, 12.0)
	# which way is uphill: the cave goes into the hill, its mouth faces downhill
	var up := Vector2(hf.at(at.x + 1, at.z) - hf.at(at.x - 1, at.z), hf.at(at.x, at.z + 1) - hf.at(at.x, at.z - 1)).normalized()
	var cave := Node3D.new()
	cave.position = Vector3(at.x + up.x * 1.1, hf.at(at.x + up.x * 1.1, at.z + up.y * 1.1) - 0.2, at.z + up.y * 1.1)
	cave.rotation.y = atan2(-up.x, -up.y)
	add_child(cave)
	var dark := MeshKit.mat("#5d5952")
	MeshKit.rock(cave, 1.0, dark, Vector3(-1.1, 0.6, 0)).rotation.y = 0.4
	MeshKit.rock(cave, 0.95, dark, Vector3(1.1, 0.6, 0)).rotation.y = 1.9
	MeshKit.rock(cave, 1.25, dark, Vector3(0, 1.75, -0.2)).rotation.y = 0.9
	MeshKit.rock(cave, 1.5, dark, Vector3(0, 0.9, -1.2))
	MeshKit.box(cave, Vector3(1.0, 1.2, 0.3), MeshKit.mat("#0d0c0b", "", true), Vector3(0, 0.6, -0.15))   # the dark opening
	var ore := ResourceNode.new()
	ore.kind = "ore"
	ore.position = Vector3(at.x - up.x * 0.3, hf.at(at.x - up.x * 0.3, at.z - up.y * 0.3) - 0.05, at.z - up.y * 0.3)
	_add_interactable(ore)
	_ore_pos = ore.position
	_add_page(Vector3(at.x - up.x * 1.2, hf.at(at.x - up.x * 1.2, at.z - up.y * 1.2) + 0.05, at.z - up.y * 1.2) + Vector3(0.8, 0, 0.5), "lolo")
	_spawns.append({"kind": "ore", "variant": 0, "position": ore.position, "yaw": 0.0, "node": ore})
	return at

## What F would use right now: the closest thing in reach that has something to do.
func _find_target() -> Interactable:
	var best: Interactable = null
	var best_d := INF
	if interactables.any(func(t) -> bool: return not is_instance_valid(t)):
		interactables = interactables.filter(func(t) -> bool: return is_instance_valid(t))
	for thing in interactables:
		var d := Vector2(thing.global_position.x - tanod.position.x, thing.global_position.z - tanod.position.z).length()
		if d > thing.reach:
			continue
		if thing is Blaze:
			d -= 2.0          # a fire comes first
		if d >= best_d:
			continue
		if thing.prompt(self) == "":
			continue
		best = thing
		best_d = d
	return best

## F pressed: instant things happen now; for the rest, holding F does the work (see _work).
func _use() -> void:
	if boat_ride:
		_go_ashore()
		return
	if _target == null:
		_float_text(tanod.global_position + Vector3(0, 2.2, 0), "Nothing to use here", Color(1, 1, 1, 0.8))
		return
	var why := _target.blocked(self)
	if why != "":
		_float_text(tanod.global_position + Vector3(0, 2.2, 0), why, Color("#ffb0a0"))
		return
	if _target.work_time(self) <= 0.0:
		tanod.pick_up()
		_target.finish(self)
	else:
		_auto_work = _target      # one tap is enough: he keeps going until this piece of work is done

## Tap F next to something and the bar fills; when it's full the work is done. Keep F held down and he
## goes on to the next piece. Moving cancels. Returns true while working (so the tanod doesn't walk).
func _work(input: Vector2, delta: float) -> bool:
	var t := _target
	if _auto_work != null and (t != _auto_work or input.length() >= 0.1):
		_auto_work = null
	var wants := Input.is_action_pressed("collect") or (_auto_work != null and t == _auto_work)
	var holding := wants and input.length() < 0.1 and t != null and phase != Phase.LOST
	if holding and (t.work_time(self) <= 0.0 or t.blocked(self) != ""):
		holding = false
	if not holding:
		_work_target = null
		_work_progress = 0.0
		tanod.stop_work()
		return false
	if t != _work_target:
		_work_target = t
		_work_progress = 0.0
	_work_progress += delta * (1.4 if busog else 1.0) * (1.35 if farm.forge.has("tools") else 1.0)
	tanod.work(t.focus(), t.tool_name(self), t.motion(), delta)
	if _work_progress >= t.work_time(self):
		_work_progress = 0.0
		t.finish(self)
		if not Input.is_action_pressed("collect"):
			_auto_work = null      # a tap does one piece; holding F keeps going
	return true

## Walking up to the stockpile drops everything in your hands onto it.
func _drop_off() -> void:
	if carried() == 0 or stockpile == null:
		return
	if Vector2(stockpile.position.x - tanod.position.x, stockpile.position.z - tanod.position.z).length() > Stockpile.RADIUS:
		return
	var parts := []
	for k in RESOURCE_KINDS:
		if carry[k] > 0:
			stock[k] += carry[k]
			parts.append("+%d %s" % [carry[k], RESOURCE_NAMES[k]])
			carry[k] = 0
	stockpile.show_stock(stock)
	_float_text(stockpile.global_position + Vector3(0, 1.6, 0), "  ".join(parts) + " stored", Color("#c8ffb0"))

## By day, crates from lost ships float in to a random beach every half minute or so.
func _update_crates(delta: float) -> void:
	if phase != Phase.DAY:
		return
	_crate_timer -= delta
	if _crate_timer > 0.0:
		return
	_crate_timer = luck.randf_range(CRATE_EVERY.x, CRATE_EVERY.y)
	var waiting := 0
	for thing in interactables:
		if is_instance_valid(thing) and thing is Salvage and (thing as Salvage).kind == "crate" and (thing as Salvage).uses > 0:
			waiting += 1
	if waiting >= MAX_CRATES:
		return
	var beach: Vector2 = BEACHES[luck.randi() % BEACHES.size()]
	var out := beach.normalized()
	var along := Vector2(-out.y, out.x) * luck.randf_range(-5.0, 5.0)
	var edge := _water_edge(beach + along)
	var shore := hf.nearest_spot(edge.x - out.x * 0.8, edge.y - out.y * 0.8, 0.15, 0.8)
	var c := Salvage.new()
	c.kind = "crate"
	c.contents = _crate_contents()
	c.shore = shore
	c.position = Vector3(shore.x + out.x * 14.0, WATER_LEVEL - 0.1, shore.z + out.y * 14.0)
	c.rotation.y = luck.randf() * TAU
	_add_interactable(c)

func _crate_contents() -> Dictionary:
	var roll := luck.randf()
	if roll < 0.35:
		return {"wood": 2}
	if roll < 0.65:
		return {"scrap": 1}
	if roll < 0.88:
		return {"scrap": 1, "wood": 1}
	return {"iron": 1}

## The prompt at the bottom of the screen ("[F] Cut bamboo (hold)") and the work bar.
func _update_prompt() -> void:
	if boat_ride:
		_prompt.visible = true
		_work_bar.visible = false
		_prompt.modulate = Color.WHITE
		_prompt.text = "[F] Go ashore" if _shore_spot() != Vector3.INF else "Row with WASD. Get close to land to go ashore."
		return
	if _target == null or _build_kind != "":
		_prompt.visible = false
		_work_bar.visible = false
		return
	_prompt.visible = true
	var why := _target.blocked(self)
	if why != "":
		_prompt.text = "[F] %s\n%s" % [_target.prompt(self), why]
		_prompt.modulate = Color("#ffb0a0")
	else:
		_prompt.text = "[F] %s%s" % [_target.prompt(self), "  (hold F to keep going)" if _target.work_time(self) > 0.0 else ""]
		_prompt.modulate = Color.WHITE
	_work_bar.visible = _work_target != null
	if _work_target:
		_work_bar.value = _work_progress / maxf(0.01, _work_target.work_time(self)) * 100.0

## Seen from the lighthouse or the mountain top: where tonight's ships are gathering.
# ---- the camp's last line: the palisade and the sandbags

## Marks a ring of places around the camp (hut, radio, stockpile, workbench, campfire) for palisade sections.
## Two of them are gates: one toward the island's middle, one toward the dock.
func _plan_palisade(camp_things: Array) -> void:
	var c := Vector3.ZERO
	for p in camp_things:
		c += p
	c /= camp_things.size()
	var r := 10.5         # roomy enough for survivors' huts inside
	for p in camp_things:
		r = maxf(r, Vector2(p.x - c.x, p.z - c.z).length() + 3.2)
	camp_center = c
	_camp_radius = r
	var n := roundi(TAU * r / 3.3)
	var gate_a := atan2(-c.z, -c.x)                       # toward the island's middle
	var gate_b := atan2(_dock_start.z - c.z, _dock_start.x - c.x)
	var best_a := -1
	var best_b := -1
	var slots: Array = []
	for i in n:
		var a := i * TAU / n
		var x := c.x + cos(a) * r
		var z := c.z + sin(a) * r
		var h := hf.at(x, z)
		if h < 0.25 or hf.slope(x, z) > 0.9:
			continue                     # water or a steep bank closes the ring there anyway
		var slot := PalisadeSlot.new()
		slot.index = _palisade_slots.size()
		slot.position = Vector3(x, h, z)
		slot.rotation.y = -a - PI / 2.0      # its length runs along the ring
		slots.append([slot, a])
		_palisade_slots.append(slot)
	for pair in slots:
		var da := absf(angle_difference(pair[1], gate_a))
		var db := absf(angle_difference(pair[1], gate_b))
		if best_a < 0 or da < absf(angle_difference(slots[best_a][1], gate_a)):
			best_a = slots.find(pair)
		if best_b < 0 or db < absf(angle_difference(slots[best_b][1], gate_b)):
			best_b = slots.find(pair)
	if best_a >= 0:
		slots[best_a][0].gate = true
	if best_b >= 0:
		slots[best_b][0].gate = true
	for pair in slots:
		_add_interactable(pair[0])

## A palisade section goes up (from its slot, or when retrying a night).
func build_palisade(i: int) -> void:
	var slot: PalisadeSlot = _palisade_slots[i]
	if slot.built:
		return
	var b := Barricade.new()
	b.palisade_slot = i
	b.gate = slot.gate
	b.position = slot.position
	b.rotation.y = slot.rotation.y
	add_child(b)
	barricades.append(b)
	paths.set_blocked(b.position, b.block_radius, true)
	slot.set_built(true)
	b.broken.connect(func(gone: Barricade) -> void:
		barricades.erase(gone)
		slot.set_built(false)
		paths.set_blocked(gone.position, gone.block_radius, false)
		_reblock())

## After something is knocked down, close again the ground still covered by what's standing nearby.
func _reblock() -> void:
	for b in barricades:
		if is_instance_valid(b):
			paths.set_blocked(b.position, b.block_radius, true)

## The sandbag spot by the radio, and a place to fill sacks on every beach.
func _place_sandbags() -> void:
	var bags := Spot.new()
	bags.label = "Stack sandbags around the radio (%s): raiders do half damage" % cost_text(SANDBAG_COST)
	bags.cost = SANDBAG_COST
	bags.work = 3.0
	bags.reach = 2.6
	bags.position = radio.position + Vector3(1.4, 0, 1.0)
	bags.on_done = func() -> void:
		radio.armor = 0.5
		var sack := MeshKit.mat("#c9b48a")
		for k in 11:
			var a := k * TAU / 12.0 + 0.3
			for row in 2:
				var bag := MeshKit.box(self, Vector3(0.55, 0.22, 0.32), sack, radio.position + Vector3(cos(a) * 1.35, 0.11 + row * 0.22, sin(a) * 1.35))
				bag.rotation.y = -a + (0.1 if row else 0.0)
		_float_text(radio.position + Vector3(0, 2.2, 0), "Sandbags up: raiders do half damage to the radio", Color("#c8ffb0"))
	_add_interactable(bags)
	for beach in BEACHES:
		var at: Vector3 = hf.nearest_spot(beach.x, beach.y, 0.2, 1.0)
		for k in 40:
			var x: float = beach.x + (k % 8 - 4) * 0.9
			var z: float = beach.y + (k / 8 - 2) * 0.9
			if hf.beach_at(x, z) > 0.5 and hf.at(x, z) > 0.2 and hf.at(x, z) < 1.0:
				at = Vector3(x, hf.at(x, z), z)
				break
		var dig := Spot.new()
		dig.label = "Fill a sack with sand"
		dig.work = 1.2
		dig.uses = 9999
		dig.gives = {"sand": 1}
		dig.position = at
		_add_interactable(dig)
		var sack := MeshKit.mat("#c9b48a")
		for k in 3:
			MeshKit.box(self, Vector3(0.5, 0.25, 0.32), sack, at + Vector3(-0.5 + k * 0.5, 0.12, 0.6)).rotation.y = k * 0.4
		var spade := MeshKit.cylinder(self, 0.025, 0.025, 1.0, 5, MeshKit.mat("#7a5634"), at + Vector3(0.7, 0.45, -0.2))
		spade.rotation.z = 0.25
		MeshKit.box(self, Vector3(0.22, 0.28, 0.03), MeshKit.mat("#6e7278"), at + Vector3(0.6, 0.05, -0.2))

# ---- survivors

## Places for survivors' huts inside the palisade, away from the camp's own things.
func _plan_huts(avoid: Array) -> void:
	var rr := _camp_radius - 2.6
	for k in 36:
		if hut_slots.size() >= SURVIVORS.size():
			break
		var a := k * TAU / 36.0 + 0.13
		var p := Vector3(camp_center.x + cos(a) * rr, 0, camp_center.z + sin(a) * rr)
		p.y = hf.at(p.x, p.z)
		if p.y < 0.3 or hf.slope(p.x, p.z) > 0.7 or _too_close(p, avoid, 2.8):
			continue
		var used := false
		for h in hut_slots:
			if h.position.distance_to(p) < 3.0:
				used = true
		if used:
			continue
		var slot := HutSlot.new()
		slot.position = p
		slot.rotation.y = -a + PI / 2.0       # door faces the middle of the camp
		hut_slots.append(slot)
		_add_interactable(slot)

func at_camp(p: Vector3) -> bool:
	return Vector2(p.x - camp_center.x, p.z - camp_center.z).length() < _camp_radius - 0.5

func palisade_slots() -> Array:
	return _palisade_slots

## Today's new survivor (if any) appears hiding at their place.
func _spawn_survivors(day: int) -> void:
	for data in SURVIVORS:
		if data.day != day or survivors.any(func(sv): return sv.who == data.name):
			continue
		var spot: Vector3 = _wreck_spot if data.place == "wreck" else places.spots.get(data.place, camp_center)
		var at := spot
		for k in 80:
			var a := k * 2.4
			var r := 2.0 + k * 0.12
			var x := spot.x + cos(a) * r
			var z := spot.z + sin(a) * r
			var h := hf.at(x, z)
			if h > 0.4 and hf.slope(x, z) < 0.7 and _reachable(stockpile.position, Vector3(x, h, z)):
				at = Vector3(x, h, z)
				break
		var s := Survivor.new()
		s.who = data.name
		s.story = data.story
		s.model = data.model
		s.game = self
		s.position = at
		s.died.connect(_survivor_died)
		survivors.append(s)
		_add_interactable(s)

func survivor_found(s: Survivor) -> void:
	_show_message("%s\n\"%s\"\nLead them back to the camp." % [s.who.to_upper(), s.story], 8.0)

func survivor_arrived(s: Survivor) -> void:
	_house(s)
	if s.home:
		_show_message("%s is safe at the camp and has a hut. Tap F on them to give them a job." % s.who, 5.0)
	else:
		_show_message("%s is safe at the camp, but needs a hut. Build one at the marks inside the palisade (5 wood)." % s.who, 6.0)

func _house(s: Survivor) -> void:
	if s.home:
		return
	for h in hut_slots:
		if h.built and h.owner_name == "":
			h.owner_name = s.who
			s.home = h
			s.refresh()
			return

func hut_built(h: HutSlot) -> void:
	for s in survivors:
		if s.state == "camp" and s.home == null:
			_house(s)
			_float_text(h.global_position + Vector3(0, 2.6, 0), "%s moves in. Tap F on them to give them a job." % s.who, Color("#c8ffb0"))
			return
	_float_text(h.global_position + Vector3(0, 2.6, 0), "Hut ready for the next survivor", Color("#c8ffb0"))

## Guards stand just inside the gates (they take turns).
func guard_post_for(s: Survivor) -> Vector3:
	var gates := _palisade_slots.filter(func(g: PalisadeSlot) -> bool: return g.gate)
	if gates.is_empty():
		return camp_center
	var n := 0
	for o in survivors:
		if o != s and o.job == "guard":
			n += 1
	var g: PalisadeSlot = gates[n % gates.size()]
	var inward := (camp_center - g.position)
	inward.y = 0
	var p := g.position + inward.normalized() * 1.8
	p.y = hf.at(p.x, p.z)
	return p

## The closest bamboo / tree / boulder of the given kinds to a spot (for gatherers).
func nearest_resource(near: Vector3, kinds: Array, radius: float):
	var best = null
	var best_d := radius
	for t in interactables:
		if is_instance_valid(t) and t is ResourceNode and t.kind in kinds and t.uses > 0:
			var d := Vector2(t.position.x - near.x, t.position.z - near.z).length()
			if d < best_d:
				best_d = d
				best = t
	return best

## Each survivor at the camp eats one food in the morning; without food they're hungry (half speed).
func _feed_survivors() -> void:
	for s in survivors:
		if s.state != "camp":
			continue
		var fed := false
		for k in FOOD:
			if stock[k] > 0:
				stock[k] -= 1
				fed = true
				break
		s.set_hungry(not fed)

func _survivor_died(s: Survivor) -> void:
	_lost.append(s.who)
	_show_message("%s was killed by the Kordan." % s.who, 5.0)

func alive_survivors() -> Array:
	return survivors.filter(func(s: Survivor) -> bool: return s.state == "camp" or s.state == "following")

# ---- the banca and Lapu-Lapu

func board(b: Banca) -> void:
	boat_ride = b
	tanod.stop_work()
	_cancel_build()
	_show_message("In the banca. Row with WASD; press F near land to go ashore.", 3.0)

## The nearest bit of land next to the banca where he can step off, or INF.
func _shore_spot() -> Vector3:
	var c := boat_ride.global_position
	for r in [1.6, 2.4, 3.2, 4.0]:
		for k in 16:
			var a := k * TAU / 16.0
			var x: float = c.x + cos(a) * r
			var z: float = c.z + sin(a) * r
			var h := hf.at(x, z)
			if h > 0.15 and h < 4.5 and hf.slope(x, z) < 1.3 and not hf.is_lava(x, z):
				return Vector3(x, h, z)
	return Vector3.INF

func _go_ashore() -> void:
	var at := _shore_spot()
	if at == Vector3.INF:
		_float_text(tanod.global_position + Vector3(0, 2.2, 0), "Too far from land", Color("#ffb0a0"))
		return
	boat_ride = null
	tanod.position = at

func _radio_in_danger() -> bool:
	if radio.hp < 70.0:
		return true
	for r in raiders:
		if is_instance_valid(r) and not r.dead and Vector2(r.position.x - radio.position.x, r.position.z - radio.position.z).length() < 10.0:
			return true
	return false

## Night 7, with three offerings: the spirit of Lapu-Lapu rises at the radio and drives the Kordan off, once.
func _lapu_rises() -> void:
	lapu_used = true
	_show_message("LAPU-LAPU'S SPIRIT STANDS WITH YOU\nThe old hero of the islands drives the Kordan back into the sea.", 6.0)
	var spirit: Node3D = load("res://assets/kaykit_adventurers/Knight.glb").instantiate()
	var glow := MeshKit.glow("#ffd27a", 2.5).duplicate()
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.albedo_color = Color(1.0, 0.82, 0.45, 0.55)
	MeshKit.paint_all(spirit, glow)
	spirit.position = radio.position + Vector3(1.5, 0, 1.5)
	spirit.scale = Vector3.ONE * 0.2
	add_child(spirit)
	var flash := OmniLight3D.new()
	flash.light_color = Color("#ffd27a")
	flash.omni_range = 40.0
	flash.light_energy = 6.0
	flash.position = spirit.position + Vector3(0, 4, 0)
	add_child(flash)
	var tw := spirit.create_tween()
	tw.tween_property(spirit, "scale", Vector3.ONE * 2.4, 1.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(5.0)
	tw.tween_property(spirit, "scale", Vector3.ONE * 0.01, 1.5)
	tw.tween_callback(spirit.queue_free)
	var fl := flash.create_tween()
	fl.tween_property(flash, "light_energy", 0.0, 6.0)
	fl.tween_callback(flash.queue_free)
	rig.shake(1.2)
	for r in raiders.duplicate():
		if is_instance_valid(r) and not r.dead:
			if r.captain:
				r.wound(Raider.CAPTAIN_HP / 2)       # even the Kapitan staggers
			else:
				r._hits_left = 1
				r.hit()
	for b in boats.duplicate():
		if is_instance_valid(b) and not b.sinking:
			b.hit()

# ---- the story: tasks and pages

## The radio's task for today, with a gold light over the place it's about.
func _set_task() -> void:
	task_done = false
	if _task_marker:
		_task_marker.queue_free()
		_task_marker = null
	var t: Dictionary = TASKS[day_number - 1]
	var at := _task_place(t.place)
	if at != Vector3.INF:
		_task_marker = _marker(at, Color("#ffd24a"), "TASK")

func _task_place(place: String) -> Vector3:
	match place:
		"lighthouse":
			return lighthouse.position
		"wreck":
			return _wreck_spot
		"":
			return Vector3.INF
	return places.spots.get(place, Vector3.INF)

## Something happened that might finish today's task (a page read, the cannon fixed...).
func task_progress(key: String) -> void:
	var t: Dictionary = TASKS[day_number - 1]
	if task_done or key != t.key:
		return
	task_done = true
	if _task_marker:
		_task_marker.queue_free()
		_task_marker = null
	var reward: Dictionary = t.reward
	for k in reward:
		stock[k] += reward[k]
	stockpile.show_stock(stock)
	var got := (" The Coast Guard radios: supplies were left for you (%s, in the stockpile)." % cost_text(reward)) if not reward.is_empty() else ""
	_show_message("TASK DONE\n%s%s" % [t.task, got], 6.0)

## Read a journal page: it opens big on the screen (F or click to close).
func read_page(id: String) -> void:
	if not id in pages_read:
		pages_read.append(id)
	var pg: Array = PAGES[id]
	_page_label.text = "%s\n\n%s\n\nTalaarawan: %d of 7 pages found          (F or Esc to close)" % [pg[0], pg[1], pages_read.size()]
	_page_panel.visible = true
	task_progress(id)

## A tall coloured light with a label, seen from anywhere on the island.
func _marker(at: Vector3, color: Color, text: String) -> Node3D:
	var m := Node3D.new()
	m.position = at
	add_child(m)
	var pillar := MeshKit.cylinder(m, 0.12, 0.12, 30.0, 8, MeshKit.glow(color.to_html(false), 2.5), Vector3(0, 15.0, 0))
	pillar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pillar.transparency = 0.55
	var l := Label3D.new()
	l.text = text
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.font_size = 64
	l.outline_size = 12
	l.modulate = color.lightened(0.3)
	l.pixel_size = 0.012
	l.position = Vector3(0, 3.5, 0)
	m.add_child(l)
	return m

func scout() -> void:
	scouted = true
	task_progress("scout")
	var more := "" if tonight_beaches.size() == 1 else " They will split up and land on %d beaches." % tonight_beaches.size()
	_show_message("From up here you see dark sails gathering off the %s.%s\nThat's where they'll land tonight. Build your defences there." % [_beach_list(), more], 7.0)
	_clear_markers()
	for b in tonight_beaches:
		_landing_markers.append(_landing_marker(b))

func _clear_markers() -> void:
	for m in _landing_markers:
		if is_instance_valid(m):
			m.queue_free()
	_landing_markers.clear()

## A tall red light over a landing beach, seen from anywhere on the island.
func _landing_marker(beach_index: int) -> Node3D:
	var goal: Vector2 = _dock_end if beach_index == DOCK_BEACH else BEACHES[beach_index]
	var spot := hf.nearest_spot(goal.x, goal.y, 0.2, 1.5)
	if beach_index == DOCK_BEACH:
		spot = Vector3(_dock_start.x, hf.at(_dock_start.x, _dock_start.z), _dock_start.z)
	var m := Node3D.new()
	m.position = spot
	add_child(m)
	var pillar := MeshKit.cylinder(m, 0.12, 0.12, 30.0, 8, MeshKit.glow("#ff3b30", 2.5), Vector3(0, 15.0, 0))
	pillar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pillar.transparency = 0.55
	var l := Label3D.new()
	l.text = "KORDAN LANDING"
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.font_size = 64
	l.outline_size = 12
	l.modulate = Color("#ff8a7a")
	l.pixel_size = 0.012
	l.position = Vector3(0, 3.0, 0)
	m.add_child(l)
	return m

# ---- small helpers the island's things call (tools, hands, stockpile)

func has_tool(t: String) -> bool:
	return t == "" or tools.has(t)

func give_tool(t: String) -> void:
	tools[t] = true
	_float_text(tanod.global_position + Vector3(0, 2.4, 0), "Got the %s" % ResourceNode.TOOL_NAMES[t], Color("#fff1b0"))

## How many things the tanod is holding.
func carried() -> int:
	var n := 0
	for k in carry:
		n += carry[k]
	return n

## How many more he can hold.
func room() -> int:
	return Tweaks.carry_limit - carried()

func carry_add(kind: String, n: int) -> void:
	carry[kind] += n
	var colors := {"wood": Color("#ffd89a"), "stone": Color("#e6e2da"), "scrap": Color("#cfe3ff"), "iron": Color("#ffb48a"), "fish": Color("#a8e0ff"), "sand": Color("#f2e2b0"),
		"coconut": Color("#e8d2b0"), "kamote": Color("#e0a0d0"), "gabi": Color("#d8c8a8"), "rice": Color("#fff0a0")}
	_float_text(tanod.global_position + Vector3(0, 2.2, 0), "+%d %s" % [n, RESOURCE_NAMES[kind]], colors[kind])
	if room() <= 0:
		_float_text(tanod.global_position + Vector3(0, 3.0, 0), "Hands full: back to the stockpile", Color("#fff1b0"))

func can_afford(cost: Dictionary) -> bool:
	for k in cost:
		if stock.get(k, 0) < cost[k]:
			return false
	return true

## Takes a cost out of the stockpile. Returns false (and takes nothing) if there isn't enough.
func spend(cost: Dictionary) -> bool:
	if not can_afford(cost):
		return false
	for k in cost:
		stock[k] -= cost[k]
	stockpile.show_stock(stock)
	return true

## "4 wood, 1 stone, 1 scrap"
func cost_text(cost: Dictionary) -> String:
	var parts := []
	for k in RESOURCE_KINDS:
		if cost.has(k):
			parts.append("%d %s" % [cost[k], RESOURCE_NAMES[k]])
	return ", ".join(parts)

func float_text(at: Vector3, text: String, color: Color) -> void:
	_float_text(at, text, color)

func chips(at: Vector3, color: Color) -> void:
	Fx.chips(self, at, color)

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
	if boat_ride:
		_float_text(tanod.global_position + Vector3(0, 2.2, 0), "Go ashore first", Color("#ffb0a0"))
		return
	if day_number < k.get("from_day", 1):
		_float_text(tanod.global_position + Vector3(0, 2.2, 0), "%s opens after the first night" % k.name, Color("#ffb0a0"))
		return
	if not can_afford(k.cost):
		_float_text(tanod.global_position + Vector3(0, 2.2, 0), "%s needs %s in the stockpile" % [k.name, cost_text(k.cost)], Color("#ffb0a0"))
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
	return _build_problem(at) == ""

## Why something can't be built here ("" = it can).
func _build_problem(at: Vector3) -> String:
	var k: Dictionary = Structures.KINDS[_build_kind]
	if hf.at(at.x, at.z) < 0.3 or hf.slope(at.x, at.z) > 0.7 or hf.is_lava(at.x, at.z):
		return "Can't build there: too steep, or in the water"
	if Vector2(at.x - tanod.position.x, at.z - tanod.position.z).length() > 10.0:
		return "Too far: walk closer to where you want to build"
	if _in_place(at) and places.spots.values().any(func(c: Vector3) -> bool: return Vector2(at.x - c.x, at.z - c.z).length() < 5.0):
		return "Can't build inside the ruins, the chapel or the fort"
	for o in interactables:
		if not is_instance_valid(o):
			continue
		if o is ResourceNode and (o as ResourceNode).uses <= 0:
			continue          # a stump doesn't get in the way
		var near: float = k.radius + (0.6 if o is ResourceNode else 1.0)
		if Vector2(at.x - o.position.x, at.z - o.position.z).length() < near:
			return "A tree is in the way: chop it first" if o is ResourceNode and (o as ResourceNode).kind == "tree" else "Something is in the way"
	for o in [stockpile] + torches + barricades + towers + traps:
		if is_instance_valid(o) and Vector2(at.x - o.position.x, at.z - o.position.z).length() < k.radius + 1.0:
			return "Too close to something you built"
	return ""

func _place_build() -> void:
	if not _ghost_ok or _ghost == null:
		var why := _build_problem(_ghost.position) if _ghost else "Can't build there"
		_float_text(tanod.global_position + Vector3(0, 2.2, 0), why if why != "" else "Can't build there", Color("#ffb0a0"))
		return
	var kind := _build_kind
	var k: Dictionary = Structures.KINDS[kind]
	if not spend(k.cost):
		_cancel_build()
		return
	var at := _ghost.position
	var turn := _ghost.rotation.y
	_cancel_build()
	_make_structure(kind, at, turn)
	_float_text(at + Vector3(0, 2.0, 0), "%s built" % k.name, Color("#c8ffb0"))

## Puts a torch, barricade or watchtower in the world (used when building, and when retrying a night).
func _make_structure(kind: String, at: Vector3, turn: float) -> void:
	var k: Dictionary = Structures.KINDS[kind]
	var thing: Node3D = Structures.make(kind)
	thing.position = at
	thing.rotation.y = turn
	add_child(thing)
	match kind:
		"torch":
			torches.append(thing as TorchPost)
		"barricade", "wall":
			barricades.append(thing)
			paths.set_blocked(at, k.radius, true)
			(thing as Barricade).broken.connect(func(b: Barricade) -> void:
				barricades.erase(b)
				paths.set_blocked(b.position, b.block_radius, false)
				_reblock())
		"tower":
			(thing as Watchtower).game = self
			towers.append(thing)
		"spikes":
			(thing as SpikeTrap).game = self
			traps.append(thing)
			interactables.append(thing)
