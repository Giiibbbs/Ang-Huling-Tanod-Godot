class_name ScoutPoint
extends Interactable
## A high place to look out to sea: the lighthouse, and a cairn on the mountain top.
## Scouting (hold F) shows which beach the Kordan ships will land on tonight.
## At the lighthouse you can also upgrade the lamp: a wider, brighter beam.

## Set for the lighthouse; null for the mountain cairn.
var lighthouse: Lighthouse
const UPGRADE_COST := {"stone": 3, "scrap": 2, "iron": 2}

func _ready() -> void:
	reach = 2.6
	if lighthouse == null:
		# a little cairn with a bamboo pole and a red cloth, so you know you can stand here
		var stone := MeshKit.mat("#8f8a80")
		for i in 4:
			MeshKit.rock(self, 0.35 - i * 0.07, stone, Vector3(0, 0.15 + i * 0.22, 0)).rotation.y = i * 1.1
		MeshKit.cylinder(self, 0.03, 0.04, 2.2, 6, Structures.bamboo(), Vector3(0.1, 1.1, 0))
		var cloth := MeshKit.box(self, Vector3(0.5, 0.3, 0.02), MeshKit.mat("#c0443a"), Vector3(0.36, 1.95, 0))
		cloth.rotation.y = 0.3

func prompt(game) -> String:
	if not game.scouted:
		return "Look out to sea (scout where they'll land)"
	if lighthouse and not lighthouse.upgraded:
		return "Upgrade the lighthouse lamp (%s)" % game.cost_text(UPGRADE_COST)
	return ""

func blocked(game) -> String:
	if game.scouted and lighthouse and not game.can_afford(UPGRADE_COST):
		return "The upgrade needs %s in the stockpile" % game.cost_text(UPGRADE_COST)
	return ""

func work_time(game) -> float:
	return 2.0 if not game.scouted else 3.0

func finish(game) -> void:
	if not game.scouted:
		game.scout()
	elif lighthouse and game.spend(UPGRADE_COST):
		lighthouse.upgrade()
		game.float_text(global_position + Vector3(0, 3.0, 0), "Lamp upgraded: wider, brighter beam", Color("#fff1b0"))

func focus() -> Vector3:
	return global_position + Vector3(0, 1.0, 0)
