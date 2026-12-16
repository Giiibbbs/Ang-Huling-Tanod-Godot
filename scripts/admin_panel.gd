class_name AdminPanel
extends PanelContainer
## The admin panel (F2): testing controls. Jump between days, skip or win a night, speed time up,
## give yourself everything, keep the radio from breaking. While it's open, T teleports the tanod to the mouse.

var game                      # main.gd
var _status := Label.new()
var _god_button := Button.new()
var _day := SpinBox.new()
var _speed_buttons := {}

func _ready() -> void:
	visible = false
	anchor_left = 1.0
	anchor_right = 1.0
	anchor_top = 0.0
	offset_left = -470
	offset_right = -20
	offset_top = 70
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.1, 0.04, 0.04, 0.9)
	bg.border_color = Color("#e05a3a")
	bg.set_border_width_all(2)
	bg.set_corner_radius_all(10)
	bg.content_margin_left = 16
	bg.content_margin_right = 16
	bg.content_margin_top = 12
	bg.content_margin_bottom = 12
	add_theme_stylebox_override("panel", bg)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	add_child(box)
	var title := Label.new()
	title.text = "Admin  (F2 to close)"
	title.add_theme_font_size_override("font_size", 22)
	box.add_child(title)

	_section(box, "Time")
	var row := _row(box)
	_button(row, "Skip to night", func() -> void: game.admin_skip_to_night())
	_button(row, "Win this night", func() -> void: game.admin_win_night())
	_button(row, "Next day", func() -> void: game.admin_next_day())
	row = _row(box)
	var go := Label.new()
	go.text = "Go to day"
	row.add_child(go)
	_day.min_value = 1
	_day.max_value = 7
	_day.value = 1
	_day.focus_mode = Control.FOCUS_NONE
	_day.get_line_edit().focus_mode = Control.FOCUS_NONE
	row.add_child(_day)
	_button(row, "Go", func() -> void: game.admin_go_to_day(int(_day.value)))
	row = _row(box)
	var sp := Label.new()
	sp.text = "Speed"
	row.add_child(sp)
	for s in [1.0, 2.0, 4.0, 8.0]:
		var speed: float = s
		_speed_buttons[speed] = _button(row, "x%d" % int(speed), func() -> void:
			Engine.time_scale = speed
			_refresh())

	_section(box, "Cheats")
	row = _row(box)
	_button(row, "+20 of everything", func() -> void: game.admin_give(20))
	_button(row, "All tools & upgrades", func() -> void: game.admin_unlock_all())
	row = _row(box)
	_god_button = _button(row, "", func() -> void:
		game.set_god_mode(not game.god_mode)
		_refresh())
	_button(row, "Fix the radio", func() -> void: game.admin_heal())
	row = _row(box)
	_button(row, "Kill all raiders", func() -> void: game.admin_kill_all())
	_button(row, "Survivors to camp", func() -> void: game.admin_survivors_home())
	row = _row(box)
	_button(row, "3 offerings to Lapu-Lapu", func() -> void: game.admin_offerings())
	_button(row, "Read all pages", func() -> void: game.admin_pages())

	var tip := Label.new()
	tip.text = "T: teleport to the mouse (while this panel is open)"
	tip.add_theme_font_size_override("font_size", 15)
	tip.modulate = Color(1, 1, 1, 0.75)
	box.add_child(tip)
	_status.add_theme_font_size_override("font_size", 15)
	_status.modulate = Color("#ffcf9a")
	box.add_child(_status)
	_refresh()

func _section(box: VBoxContainer, text: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 17)
	l.modulate = Color("#ffb08a")
	box.add_child(l)

func _row(box: VBoxContainer) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 6)
	box.add_child(r)
	return r

func _button(row: HBoxContainer, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE        # so WASD and F keep working
	b.add_theme_font_size_override("font_size", 15)
	for state in [["normal", 0.16], ["hover", 0.26], ["pressed", 0.36]]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.55, 0.22, 0.16, state[1] + 0.25)
		sb.set_corner_radius_all(6)
		sb.content_margin_left = 8
		sb.content_margin_right = 8
		sb.content_margin_top = 3
		sb.content_margin_bottom = 3
		b.add_theme_stylebox_override(state[0], sb)
	b.pressed.connect(func() -> void:
		action.call()
		_refresh())
	row.add_child(b)
	return b

func toggle() -> void:
	visible = not visible
	_day.value = mini(game.day_number + 1, 7)
	_refresh()

func _refresh() -> void:
	if game == null:
		return
	_god_button.text = "God mode: ON" if game.god_mode else "God mode: off"
	for s in _speed_buttons:
		(_speed_buttons[s] as Button).modulate = Color("#ffd27a") if is_equal_approx(Engine.time_scale, s) else Color.WHITE
	var phase_name: String = ["Day", "Dusk", "Night", "Dawn", "Lost"][game.phase]
	_status.text = "Now: %s %d     Speed x%d%s" % [phase_name, game.day_number, int(Engine.time_scale), "     God mode" if game.god_mode else ""]

func _process(_delta: float) -> void:
	if visible:
		_refresh()
