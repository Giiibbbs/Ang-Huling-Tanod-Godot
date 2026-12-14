class_name Salvage
extends Node3D
## Something to collect by day with E: driftwood (wood) on the beaches, or scrap from the shipwreck.

var kind := "wood"         # "wood" or "scrap"
var amount := 2
var uses := 1              # the wreck can be searched a few times

func _ready() -> void:
	if kind == "wood":
		var w := MeshKit.mat("#8b7355")
		for k in 3:
			var log := MeshKit.cylinder(self, 0.09, 0.11, 1.1 - k * 0.15, 7, w, Vector3((k - 1) * 0.18, 0.1 + (k % 2) * 0.12, 0))
			log.rotation = Vector3(0, k * 0.5, PI / 2.0)

## Takes what's here. Returns how much was collected.
func take() -> int:
	if uses <= 0:
		return 0
	uses -= 1
	if uses <= 0 and kind == "wood":
		var tw := create_tween()
		tw.tween_property(self, "scale", Vector3.ONE * 0.01, 0.3)
		tw.tween_callback(queue_free)
	return amount
