class_name Tweaks
## The numbers that decide how hard and how long the game is. Change them while playing with the tweak panel (F1);
## they are saved to user://tweaks.cfg so they stay the next time. "Reset" goes back to these defaults.

static var day_length := 210.0        # seconds of daylight
static var night_length := 150.0      # seconds until dawn
static var ship_scale := 1.0          # x the ships each night (1 = as planned in NIGHTS)
static var raiders_per_ship := 3
static var raider_speed := 2.3        # walking speed of raiders
static var radio_damage := 4.0        # per second, per raider at the radio
static var crossbow_reload := 1.0     # seconds between your shots
static var tower_range := 12.0        # watchtower reach
static var tower_reload := 3.5        # seconds between watchtower shots
static var carry_limit := 6           # things the tanod can hold

const FILE := "user://tweaks.cfg"
## [name, label, min, max, step] for each slider in the panel.
const SLIDERS := [
	["day_length", "Day length (s)", 60.0, 420.0, 10.0],
	["night_length", "Night length (s)", 60.0, 300.0, 10.0],
	["ship_scale", "Ships per night (x)", 0.3, 2.5, 0.1],
	["raiders_per_ship", "Raiders per ship", 1, 6, 1],
	["raider_speed", "Raider speed", 1.0, 4.5, 0.1],
	["radio_damage", "Raider damage to radio (/s)", 1.0, 12.0, 0.5],
	["crossbow_reload", "Crossbow reload (s)", 0.3, 3.0, 0.1],
	["tower_range", "Watchtower range", 6.0, 20.0, 1.0],
	["tower_reload", "Watchtower reload (s)", 1.0, 8.0, 0.5],
	["carry_limit", "Carry limit", 2, 20, 1],
]
static var _defaults := {}

static func _read(name: String) -> float:
	match name:
		"day_length": return day_length
		"night_length": return night_length
		"ship_scale": return ship_scale
		"raiders_per_ship": return raiders_per_ship
		"raider_speed": return raider_speed
		"radio_damage": return radio_damage
		"crossbow_reload": return crossbow_reload
		"tower_range": return tower_range
		"tower_reload": return tower_reload
		"carry_limit": return carry_limit
	return 0.0

static func set_value(name: String, v: float) -> void:
	match name:
		"day_length": day_length = v
		"night_length": night_length = v
		"ship_scale": ship_scale = v
		"raiders_per_ship": raiders_per_ship = int(v)
		"raider_speed": raider_speed = v
		"radio_damage": radio_damage = v
		"crossbow_reload": crossbow_reload = v
		"tower_range": tower_range = v
		"tower_reload": tower_reload = v
		"carry_limit": carry_limit = int(v)

## Remembers the built-in values (for Reset), then loads the saved ones.
static func load_saved() -> void:
	if _defaults.is_empty():
		for s in SLIDERS:
			_defaults[s[0]] = _read(s[0])
	var cfg := ConfigFile.new()
	if cfg.load(FILE) != OK:
		return
	for s in SLIDERS:
		if cfg.has_section_key("tweaks", s[0]):
			set_value(s[0], float(cfg.get_value("tweaks", s[0])))

static func save() -> void:
	var cfg := ConfigFile.new()
	for s in SLIDERS:
		cfg.set_value("tweaks", s[0], _read(s[0]))
	cfg.save(FILE)

static func reset() -> void:
	for k in _defaults:
		set_value(k, _defaults[k])
	save()
