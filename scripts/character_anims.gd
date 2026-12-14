class_name CharacterAnims
extends RefCounted
## KayKit characters come without animations; the animations live in two shared files made for the same
## skeleton (Rig_Medium). This copies them onto a character, loading each file only once.

const GENERAL := "res://assets/kaykit_adventurers/Rig_Medium_General.glb"
const MOVE := "res://assets/kaykit_adventurers/Rig_Medium_MovementBasic.glb"
static var _libs := {}

static func _library(path: String) -> AnimationLibrary:
	if not _libs.has(path):
		var src: Node = load(path).instantiate()
		var player: AnimationPlayer = src.find_child("AnimationPlayer", true, false)
		var lib: AnimationLibrary = player.get_animation_library("").duplicate(true)
		for name in lib.get_animation_list():
			if name.begins_with("Walking") or name.begins_with("Running") or name.begins_with("Idle"):
				lib.get_animation(name).loop_mode = Animation.LOOP_LINEAR
		_libs[path] = lib
		src.free()
	return _libs[path]

## Adds an AnimationPlayer with "general/..." (Idle_A, Hit_A, Death_A, Throw, PickUp ...)
## and "move/..." (Walking_A, Running_A ...) to a loaded KayKit character.
static func attach(body: Node3D) -> AnimationPlayer:
	var anim := AnimationPlayer.new()
	body.add_child(anim)
	anim.root_node = anim.get_path_to(body)
	anim.add_animation_library("general", _library(GENERAL))
	anim.add_animation_library("move", _library(MOVE))
	anim.play("general/Idle_A")
	return anim
