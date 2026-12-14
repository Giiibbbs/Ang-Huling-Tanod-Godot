class_name Structures
extends RefCounted
## The things the tanod can build by day: Sulô (torch), Bakod (bamboo barricade), Bantayan (watchtower).
## All made from simple shapes in code (bamboo poles, nipa roof), so they look Filipino and need no files.

const KINDS := {
	"torch": {"name": "Sulô", "wood": 1, "scrap": 0, "radius": 0.6, "light": 7.0},
	"barricade": {"name": "Bakod", "wood": 2, "scrap": 0, "radius": 1.6, "light": 0.0},
	"tower": {"name": "Bantayan", "wood": 4, "scrap": 2, "radius": 1.4, "light": 6.0},
}

static func bamboo() -> StandardMaterial3D:
	return MeshKit.mat("#b59a5a")

static func make(kind: String) -> Node3D:
	match kind:
		"torch":
			return TorchPost.new()
		"barricade":
			return Barricade.new()
		"tower":
			return Watchtower.new()
	return null
