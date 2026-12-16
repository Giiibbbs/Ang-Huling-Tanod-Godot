class_name MapScreen
extends Control
## The island map (M). Drawn from the height map once; markers are drawn on top each time it opens:
## you (white arrow), the camp, the places, today's task (gold), landing beaches (red, once scouted),
## the banca, Lapu-Lapu's stone, and journal pages you have already read (ticked).

var game                     # main.gd
var _tex: ImageTexture
var _rect := Rect2()
const SCALE := 3.0           # map pixels per height-map cell

func _ready() -> void:
	visible = false
	anchor_right = 1.0
	anchor_bottom = 1.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hf: HeightField = game.hf
	var img := Image.create(HeightField.CELLS_X + 1, HeightField.CELLS_Z + 1, false, Image.FORMAT_RGB8)
	for j in HeightField.CELLS_Z + 1:
		for i in HeightField.CELLS_X + 1:
			var x := hf.grid_x(i)
			var z := hf.grid_z(j)
			var h := hf.at(x, z)
			var c: Color
			if h < 0.12:
				c = Color("#2f7fa6").lerp(Color("#123b5a"), clampf(-h / 2.5, 0.0, 1.0))
			elif hf.is_lava(x, z):
				c = Color("#e2602a")
			elif hf.beach_at(x, z) > 0.4:
				c = Color("#e8d6a0")
			elif Vector2(x, z).distance_to(HeightField.VOLCANO) < 14.0 and h > 5.0:
				c = Color("#4a4440").lerp(Color("#6d665e"), clampf((14.0 - h) / 8.0, 0.0, 1.0))
			else:
				c = Color("#6fa64a").lerp(Color("#3f6b34"), clampf(h / 9.0, 0.0, 1.0))
				if hf.slope(x, z) > 0.8:
					c = c.lerp(Color("#8a8070"), 0.6)
			img.set_pixel(i, j, c)
	_tex = ImageTexture.create_from_image(img)

func toggle() -> void:
	visible = not visible
	queue_redraw()

func _process(_delta: float) -> void:
	if visible:
		queue_redraw()

func _to_map(p: Vector3) -> Vector2:
	var u := (p.x - HeightField.MIN_X) / HeightField.SIZE_X
	var v := (p.z - HeightField.MIN_Z) / HeightField.SIZE_Z
	return _rect.position + Vector2(u * _rect.size.x, v * _rect.size.y)

func _draw() -> void:
	var size := Vector2((HeightField.CELLS_X + 1) * SCALE, (HeightField.CELLS_Z + 1) * SCALE)
	var view := get_viewport_rect().size
	_rect = Rect2((view - size) / 2.0, size)
	draw_rect(Rect2(Vector2.ZERO, view), Color(0, 0, 0, 0.55))
	draw_rect(_rect.grow(10), Color("#efe3c4"))
	draw_texture_rect(_tex, _rect, false)
	var font := ThemeDB.fallback_font
	draw_string(font, _rect.position + Vector2(0, -18), "ISLA DULO          (M to close)", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color.WHITE)
	# places
	var names := {"barangay": "Barangay ruins", "kapilya": "Kapilya", "fort": "Spanish fort", "mangroves": "Mangroves"}
	for k in names:
		_label(game.places.spots[k], names[k], Color("#fff6dc"), font)
	_label(game.stockpile.position, "Camp", Color("#ffd28a"), font)
	_label(game.lighthouse.position, "Lighthouse", Color("#fff1b0"), font)
	_label(Vector3(HeightField.VOLCANO.x, 0, HeightField.VOLCANO.y), "Volcano", Color("#ffb08a"), font)
	_label(game._wreck_spot, "Shipwreck", Color("#d8d0c0"), font)
	_label(game.lapu_shrine.position, "Lapu-Lapu", Color("#ffd27a"), font)
	_label(game.banca.position, "Banca", Color("#cfe3ff"), font)
	# survivors still hiding: a gold question mark
	for sv in game.survivors:
		if sv.state == "hiding":
			var m := _to_map(sv.global_position)
			draw_circle(m, 11, Color("#ffd24a"))
			draw_string(font, m + Vector2(-5, 7), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("#3a2a10"))
	# today's task
	var t: Dictionary = game.TASKS[game.day_number - 1]
	var at: Vector3 = game._task_place(t.place)
	if at != Vector3.INF and not game.task_done:
		var m := _to_map(at)
		draw_circle(m, 12, Color("#ffd24a"))
		draw_string(font, m + Vector2(16, 6), "TASK", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("#ffd24a"))
	# landing beaches, once scouted
	if game.scouted:
		for b in game.tonight_beaches:
			var g: Vector2 = game.BEACHES[b]
			var m := _to_map(Vector3(g.x, 0, g.y))
			draw_circle(m, 11, Color("#ff3b30"))
			draw_string(font, m + Vector2(14, 6), "Landing", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("#ff8a7a"))
	# you
	var me := _to_map(game.tanod.global_position)
	var a: float = game.tanod.rotation.y
	var fwd := Vector2(sin(a), cos(a))
	var side := Vector2(fwd.y, -fwd.x)
	draw_colored_polygon(PackedVector2Array([me + fwd * 14, me - fwd * 8 + side * 8, me - fwd * 8 - side * 8]), Color.WHITE)
	draw_string(font, _rect.position + Vector2(0, size.y + 34),
		"Pages found: %d/7     Offerings to Lapu-Lapu: %d/3" % [game.pages_read.size(), game.lapu_shrine.offerings],
		HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)

func _label(p: Vector3, text: String, color: Color, font: Font) -> void:
	var m := _to_map(p)
	draw_circle(m, 6, color)
	draw_string(font, m + Vector2(10, 6), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, color)
