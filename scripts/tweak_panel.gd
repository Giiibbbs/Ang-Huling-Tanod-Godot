class_name TweakPanel
extends PanelContainer
## The tweak panel (F1): a slider for each number in Tweaks, to balance the game while playing.
## Changes apply right away and are saved. "Reset" puts everything back.

var _values := {}      # name -> Label showing the number
var _sliders := {}

func _ready() -> void:
	visible = false
	anchor_left = 1.0
	anchor_right = 1.0
	anchor_top = 0.0
	offset_left = -470
	offset_right = -20
	offset_top = 70
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.05, 0.06, 0.08, 0.86)
	bg.set_corner_radius_all(10)
	bg.content_margin_left = 16
	bg.content_margin_right = 16
	bg.content_margin_top = 12
	bg.content_margin_bottom = 12
	add_theme_stylebox_override("panel", bg)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	add_child(box)
	var title := Label.new()
	title.text = "Tweaks  (F1 to close)"
	title.add_theme_font_size_override("font_size", 22)
	box.add_child(title)
	for s in Tweaks.SLIDERS:
		var row := HBoxContainer.new()
		var name_label := Label.new()
		name_label.text = s[1]
		name_label.custom_minimum_size.x = 230
		name_label.add_theme_font_size_override("font_size", 16)
		row.add_child(name_label)
		var slider := HSlider.new()
		slider.min_value = s[2]
		slider.max_value = s[3]
		slider.step = s[4]
		slider.custom_minimum_size.x = 120
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.value = Tweaks._read(s[0])
		slider.focus_mode = Control.FOCUS_NONE     # so WASD keeps moving the tanod
		row.add_child(slider)
		var value := Label.new()
		value.custom_minimum_size.x = 50
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		value.add_theme_font_size_override("font_size", 16)
		row.add_child(value)
		box.add_child(row)
		_values[s[0]] = value
		_sliders[s[0]] = slider
		var key: String = s[0]
		slider.value_changed.connect(func(v: float) -> void:
			Tweaks.set_value(key, v)
			Tweaks.save()
			_show(key))
		_show(key)
	var reset := Button.new()
	reset.text = "Reset to defaults"
	reset.focus_mode = Control.FOCUS_NONE
	reset.pressed.connect(func() -> void:
		Tweaks.reset()
		for k in _sliders:
			_sliders[k].set_value_no_signal(Tweaks._read(k))
			_show(k))
	box.add_child(reset)
	var note := Label.new()
	note.text = "Day and night length count from the next day / night."
	note.add_theme_font_size_override("font_size", 13)
	note.modulate = Color(1, 1, 1, 0.6)
	box.add_child(note)

func _show(key: String) -> void:
	var v := Tweaks._read(key)
	_values[key].text = str(int(v)) if is_equal_approx(v, roundf(v)) else "%.1f" % v
