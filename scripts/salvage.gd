class_name Salvage
extends Interactable
## Things the sea brings: driftwood on the beaches (wood), the old shipwreck (scrap, searched a few times),
## and crates that wash ashore during the day (a little of anything).
## Crate model: Kenney "Pirate Kit" (CC0).

const CRATE := "res://assets/kenney_pirate/crate.glb"

var kind := "wood"          # "wood" (driftwood), "scrap" (the wreck), "crate", or "house" (a ruined house to search)
var uses := 1
## What you get each time, like {"wood": 1} or {"scrap": 1, "wood": 1}.
var contents := {"wood": 1}
## Crates float in from the sea: where they wash up. Until then they can't be opened.
var shore := Vector3.INF
var _afloat := false
var _time := randf() * 10.0

func _ready() -> void:
	match kind:
		"wood":
			var w := MeshKit.mat("#8b7355")
			for k in 3:
				var log := MeshKit.cylinder(self, 0.09, 0.11, 1.1 - k * 0.15, 7, w, Vector3((k - 1) * 0.18, 0.1 + (k % 2) * 0.12, 0))
				log.rotation = Vector3(0, k * 0.5, PI / 2.0)
		"crate":
			var c: Node3D = load(CRATE).instantiate()
			c.scale = Vector3.ONE * 0.5
			add_child(c)
			# a little light so it can be spotted from afar
			MeshKit.box(self, Vector3(0.08, 0.08, 0.08), MeshKit.glow("#ffe6a0", 3.0), Vector3(0, 0.55, 0))
			if shore != Vector3.INF:
				_afloat = true
				var tw := create_tween()
				tw.tween_property(self, "position", shore, 9.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
				tw.tween_callback(func() -> void: _afloat = false)

func _process(delta: float) -> void:
	if kind == "crate" and _afloat:
		_time += delta
		rotation.z = sin(_time * 1.7) * 0.12
		rotation.x = sin(_time * 1.3) * 0.08
	elif kind == "crate":
		rotation.z = lerpf(rotation.z, 0.0, delta * 3.0)
		rotation.x = lerpf(rotation.x, 0.0, delta * 3.0)

func prompt(_game) -> String:
	if uses <= 0 or _afloat:
		return ""
	match kind:
		"wood":
			return "Pick up driftwood"
		"scrap":
			return "Search the wreck for scrap"
		"house":
			return "Search the ruined house"
	return "Open the crate"

func blocked(game) -> String:
	var n := 0
	for k in contents:
		n += contents[k]
	if game.room() < n:
		return "Your hands are full. Drop it off at the stockpile by the hut."
	return ""

func work_time(_game) -> float:
	match kind:
		"wood":
			return 0.0
		"scrap", "house":
			return 1.6
	return 0.8

func motion() -> String:
	return "general/PickUp"

func finish(game) -> void:
	uses -= 1
	var at := global_position + Vector3(0, 1.0, 0)
	for k in contents:
		game.carry_add(k, contents[k])
	if kind == "scrap" and uses <= 0:
		game.float_text(at + Vector3(0, 0.6, 0), "the wreck is picked clean", Color(1, 1, 1, 0.8))
	if uses <= 0 and kind == "house":
		return       # the house stays; there's just nothing left in it
	if uses <= 0 and kind != "scrap":
		var tw := create_tween()
		tw.tween_property(self, "scale", Vector3.ONE * 0.01, 0.3)
		tw.tween_callback(queue_free)
