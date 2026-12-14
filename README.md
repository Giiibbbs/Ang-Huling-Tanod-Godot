# Ang Huling Tanod (Godot remake)

*"May natitira pa tayo."*

A remake of [Ang Huling Tanod](https://github.com/Giiibbbs/Ang-Huling-Tanod), my 2D Java tower-defense game, rebuilt in
**Godot 4.8** with a cozy, stylized HD look: soft lighting with global illumination, mist that catches the lighthouse
beam, swaying grass and trees, fireflies, and a starry night sky.

## How to play (Night 1)

**Day (2:30).** Walk the beaches and press **F** to collect driftwood (wood) and search the shipwreck (scrap).
Build with **1, 2, 3** (click to place, right-click to cancel):

| Key | Build | Cost | What it does |
|---|---|---|---|
| 1 | **Sulô** (torch) | 1 wood | Lights the area so enemies there can be seen and shot |
| 2 | **Bakod** (bamboo barricade) | 2 wood | Raiders must go around it or hack through it |
| 3 | **Bantayan** (bamboo watchtower) | 4 wood, 2 scrap | Fires at lit enemies nearby by itself |

Press **N** to start the night early.

**Night.** Kordan ships sail to the dock. Aim the lighthouse with the mouse; whatever it lights can be shot.
Click a lit enemy (it shows a ring) to fire your crossbow (1 s reload; the circle on the ground is your range).
Raiders who land walk to the **radio** by the hut. If the radio goes silent, the night is lost.
Survive until dawn. **R** restarts.

## Status

**v0.9: Night 1 is playable.** A timed day to collect and build, dusk, a night of ships and raiders, the radio to
protect, and a win at dawn or a loss if the radio falls. Raiders find their way around cliffs and barricades (A*).

**v0.8: runs faster.** Three graphics levels (G cycles Low / Medium / High, saved between games) with an FPS counter;
grass and plants are split into tiles so off-screen ones aren't drawn; Low renders at a lower resolution with AMD FSR.
Explosions, splashes and wakes now use Kenney's Particle Pack.

**v0.7: effects pass.** Tilt-shift blur (the island looks like a tiny model), sunsets and sunrises when switching
day and night, grass that bends around the tanod, a crossbow bolt and firing motion, explosions (fireball, sparks,
smoke, splash, flash, camera shake), sinking bubbles, and white wakes behind the ships.

**v0.6: a real tanod.** The tanod is now the Ranger from KayKit Adventurers, with idle and running animations, a
crossbow in his right hand and a glowing lantern in his left.

**v0.5: ships, a dock and a shipwreck.** The Kordan ships are dark-sailed ships from Kenney's Pirate Kit. The east
beach has a wooden dock (ships heading there tie up at its end) with the tanod's rowboat; an old shipwreck lies on the
south-west beach.

**v0.4: real trees and plants.** Palms, trees, bushes, ferns, flowers, rocks and sea stacks from free model packs
(see Credits), placed by height and slope and swaying in the wind.

**v0.3: the new island.** The land is traced from the island design picture: a rocky mountain in the north,
cliffs around most of the coast, four beaches where boats land, a pond, and three islets. The heights live in
`data/island_height.png` (red + green = height, blue = beach). No new buildings yet.

**v0.2: cozy HD.** (v0.1 was a pixel-3D look; it was replaced.)

**v0.1: the island at night.** Isla Dulo (coves, the stone cove, cliffs, reefs, hills, the islet), the lighthouse
with a beam that follows the mouse, the tanod with his lantern, parols, Lapu-Lapu's stone figure, and Kordan boats that
try to land on the beaches.

## Controls

| Key | Action |
|---|---|
| WASD / arrows | Walk |
| Q / E | Turn the camera |
| Mouse wheel | Zoom |
| Mouse | Aim the lighthouse beam |
| Left click | Shoot a lit enemy (it shows a ring), or place a building |
| F | Collect (driftwood, shipwreck) |
| 1 / 2 / 3 | Build a torch / barricade / watchtower |
| N | Start the night early |
| R | Restart |
| G | Graphics: Low / Medium / High (saved; Low is for slower PCs) |

## Code map

| File | What it does |
|---|---|
| `scripts/main.gd` | Builds the world and runs the game loop |
| `data/island_height.png` | The island's heights, traced from the design picture |
| `scripts/height_field.gd` | Loads the heights and answers "how high is the ground here?" |
| `scripts/island_shape.gd` | Noise helpers (and the old v0.1 island formula) |
| `scripts/terrain_builder.gd` | Ground and sea meshes, colours by height and slope |
| `scripts/mesh_kit.gd` | Helpers for flat-shaded low-poly shapes |
| `scripts/radio.gd`, `raider.gd`, `island_paths.gd` | The radio, the raiders, and how raiders find their way |
| `scripts/structures.gd`, `torch_post.gd`, `barricade.gd`, `watchtower.gd`, `salvage.gd` | Things you build and collect |
| `scripts/character_anims.gd` | Shares the KayKit animations between characters |
| `scripts/fx.gd` | Explosions, splashes, the crossbow bolt and ship wakes |
| `scripts/vegetation.gd` | Places the trees, palms, plants and rocks from `assets/` |
| `scripts/lighthouse.gd`, `tanod.gd`, `boat.gd`, `camera_rig.gd` | The main pieces |
| `shaders/sky.gdshader` | Night sky with stars and moon, day sky |
| `shaders/foliage.gdshader`, `foliage_textured.gdshader`, `grass.gdshader` | Leaves and grass swaying in the wind |
| `shaders/water.gdshader`, `light_beam.gdshader` | Sea, and the beam on low graphics |
| `shaders/pixel_post.gdshader` | The old pixel look (not used any more) |

## Credits

Built by Gabriel Gabiliño with AI assistance (Claude).

- **Stylized Nature MegaKit** (free version) by [Quaternius](https://quaternius.com), CC0: trees, bushes, ferns, flowers, rocks, pebbles. Textures resized to 1024 px.
- **Nature Kit** by [Kenney](https://kenney.nl), CC0: palm trees and sea stacks.
- **Adventurers** by [Kay Lousberg](https://www.kaylousberg.com) (KayKit), CC0: the tanod (Ranger), the raiders (Rogue, hooded), their animations and the crossbow.
- **Particle Pack** by [Kenney](https://kenney.nl), CC0: fire, smoke, flare and splash images for the effects.
- **Pirate Kit** by [Kenney](https://kenney.nl), CC0: the Kordan ships, the dock, the rowboat, the shipwreck, crates, barrels and a chest.
- Everything else (island, water, sky, lighthouse, hut) is made in code.
