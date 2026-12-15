class_name Page
extends Interactable
## A page of the Talaarawan (the island's journal): a note someone left behind. Walk up and press F to read it.
## The texts are in main.gd (PAGES).

var id := ""
var _time := randf() * 5.0
var _paper: MeshInstance3D

func _ready() -> void:
	reach = 1.8
	_paper = MeshKit.box(self, Vector3(0.32, 0.02, 0.42), MeshKit.glow("#fff3d6", 0.9), Vector3(0, 0.08, 0))
	_paper.rotation.y = randf() * TAU
	var l := OmniLight3D.new()
	l.light_color = Color("#ffe6b0")
	l.omni_range = 1.6
	l.light_energy = 0.6
	l.position = Vector3(0, 0.5, 0)
	add_child(l)

func _process(delta: float) -> void:
	_time += delta
	_paper.position.y = 0.1 + sin(_time * 2.0) * 0.04

func prompt(_game) -> String:
	return "Read the page"

func motion() -> String:
	return "general/PickUp"

func finish(game) -> void:
	game.read_page(id)
	queue_free()
