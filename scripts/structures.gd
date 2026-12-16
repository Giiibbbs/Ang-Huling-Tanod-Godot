class_name Structures
extends RefCounted
## The things the tanod can build by day: Sulô (torch), Bakod (bamboo barricade), Bantayan (watchtower).
## All made from simple shapes in code (bamboo poles, nipa roof), so they look Filipino and need no files.

## cost: what is taken from the stockpile.
const KINDS := {
	"torch": {"name": "Sulô", "cost": {"wood": 1}, "radius": 0.6, "light": 7.0},
	"barricade": {"name": "Bakod", "cost": {"wood": 3}, "radius": 1.6, "light": 0.0},
	"tower": {"name": "Bantayan", "cost": {"wood": 5, "stone": 2, "scrap": 1}, "radius": 1.4, "light": 6.0},
	"wall": {"name": "Pader", "cost": {"stone": 3, "wood": 1}, "radius": 1.6, "light": 0.0, "from_day": 2},
	"spikes": {"name": "Patibong", "cost": {"wood": 2}, "radius": 0.8, "light": 0.0, "from_day": 4},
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
		"spikes":
			return SpikeTrap.new()
		"wall":
			var w := Barricade.new()
			w.stone = true
			return w
	return null
