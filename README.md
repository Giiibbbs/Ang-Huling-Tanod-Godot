# Ang Huling Tanod (Godot remake)

*"May natitira pa tayo."*

A remake of [Ang Huling Tanod](https://github.com/Giiibbbs/Ang-Huling-Tanod), my 2D Java tower-defense game, rebuilt in
**Godot 4.8** with a cozy, stylized HD look: soft lighting with global illumination, mist that catches the lighthouse
beam, swaying grass and trees, fireflies, and a starry night sky.

## How to play (7 days and nights)

**Day (3:30).** Get ready before dusk.

1. **Take the tools** from the rack by the hut (**F**): the **palakol** (axe) and the **piko** (pickaxe).
2. **Gather** by walking up to things and **holding F** (a bar fills; walking away cancels):

| Where | What you get | Needs |
|---|---|---|
| Any tree in the forest | wood, 2 at a time; the tree falls and leaves a stump | palakol |
| Boulders (mountain foot) | stone | piko |
| The cave on the mountain | iron ore | piko |
| The shipwreck (south-west beach) | scrap | nothing |
| Crates that wash ashore during the day | wood, scrap, sometimes iron | nothing |
| Driftwood on the beaches | wood | nothing |

3. **Carry it home.** You can hold **6 things**. Walk to the **stockpile** in front of the hut to drop them off.
   Building and repairs use what's in the stockpile.
4. **Scout** from the **lighthouse** or the **cairn on the volcano's crater rim** (hold F): you see which beach the ships
   will land on tonight, and a red light marks it.
5. **Build** with **1, 2, 3** (click to place, right-click to cancel):

| Key | Build | Cost | What it does |
|---|---|---|---|
| 1 | **Sulô** (torch) | 1 wood | Lights the area so enemies there can be seen and shot |
| 2 | **Bakod** (bamboo barricade) | 3 wood | Raiders must go around it or hack through it |
| 3 | **Bantayan** (bamboo watchtower) | 5 wood, 2 stone, 1 scrap | Fires at lit enemies nearby by itself |
| F at the lighthouse | **Lamp upgrade** (once) | 3 stone, 2 scrap, 2 iron | A wider, brighter beam |
| F at the radio | **Repair** | 1 scrap | +20 to the radio |

Press **N** to start the night early.

**Night.** Kordan ships sail to tonight's beach. Aim the lighthouse with the mouse; whatever it lights can be shot.
Click a lit enemy (it shows a ring) to fire your crossbow (1 s reload; the circle on the ground is your range).
Raiders who land walk to the **radio** by the hut. If the radio goes silent, the night is lost.
Survive until dawn, seven times. Lose a night and **R** lets you try it again from dusk.

## Status

**v1.11: Nights 6 and 7, the Kapitan, and the rescue. The whole story can now be played from Day 1 to the seventh dawn.**
- **The fire ship (Nights 6 and 7).** A big Kordan ship drops anchor in deep water off the camp. It shoots a flaming
  arrow every 7 seconds at a watchtower, a wooden wall or palisade section, or the radio.
  - **Sunog!** A fire eats away at whatever it's on. Walls lose strength, a watchtower burns down after 25 seconds,
    and the radio takes damage. Walk up and tap F to put it out (fires come first when several things are close).
  - A villager at the camp puts out a fire near them after 8 seconds.
  - The fire ship is lit by its own deck fires, so you can always shoot it. It takes 4 bolts to sink; the fort's
    cannon works on it too. Stone walls (Pader) don't burn.
- **The Kapitan (Night 7).** Halfway through the last night, his flagship sails for the dock. It's too big to sink
  with bolts. He comes ashore with two raiders:
  - He takes 10 hits (a red KAPITAN bar shows under the radio's), smashes walls three times as fast, and ignores
    villagers on his way to the radio.
  - Half beaten, he blows his horn and two more raiders come off his ship.
  - Lapu-Lapu's spirit knocks off half his strength (the last blow is yours). Every other raider falls.
  - When he falls, the rest of the Kordan run for the sea and no more ships come.
- **The seventh dawn.** The coast guard ship sails in to the dock, blue light flashing. The ending depends on how
  many villagers you saved (all five, some, or none), mentions whether the Kapitan fell and how many journal pages
  you found, and closes with the tanod's last logbook line.

**Admin panel (F2).** Testing controls, so you can jump straight to any part of the game: skip to night, win the
night, next day, go to any day (the volcano and the survivors are set up as they'd be by then), game speed x1 to x8,
and cheats (+20 of everything, all tools and upgrades, god mode for the radio and survivors, fix the radio, kill all
raiders, survivors to camp, Lapu-Lapu's 3 offerings, all journal pages). While it's open, T teleports you to the mouse.

**v1.10: Night 5, the eruption.** On Day 5 the ground shakes now and then and Bulkan smokes hard. When Night 5 falls
the volcano erupts:
- Lava pours over the crater rim down four old gullies (the dark channels on the mountain): three run north into the
  sea, one runs east toward the lighthouse. No one can cross a stream while it's molten, and it lights up the
  raiders near it.
- Anything built in a gully burns, and raiders caught by the lava burn too. If the lava reaches you, you jump clear.
- Glowing rocks rain down on the mountain for the first minute and a half. A red ring shows where each will land:
  it burns what's there and knocks you over.
- By Day 6 the lava has cooled into black rock you can walk on, with black volcanic stone to break beside it.
- **Fire bolts** (forge, after Night 5): 2 iron + 2 coconuts (for the oil). Your bolts burst into flame and also
  hit every raider close to the one you shot.
- Losing Night 5 and pressing R puts the volcano back as it was at dusk.

**v1.9: Night 4, the brute.** From Night 4 the last raider off most ships is a **brute** (the big Barbarian):
- He shrugs off the first bolt (he staggers) and falls to the second.
- He walks slower but smashes walls, Bakod and palisade sections **three times faster**, and hits the radio harder.
- **Patibong (key 5)**: a punji spike pit hidden under leaves, 2 wood, from Day 4. The first raider who steps on it
  dies (brutes too). A sprung trap shows bare spikes: tap F to reset it (1 wood).
- **Workbench upgrade 2**: longer crossbow range (18 → 26), 3 wood + 2 iron, from Day 4 (after the reload upgrade).

**v1.8: survivors.** From Day 2, one villager a day is hiding somewhere on the island (a gold ? on the map):
Mang Isko (mangroves), Lito the sacristan (kapilya), Aling Nena (barangay ruins), Jun the carpenter (fort) and
Tess (the shipwreck). Talk to them (F) and they follow you home. Build them a hut inside the palisade (5 wood),
then tap F on them to choose a job:
- **Gatherer**: brings wood and stone from near the camp to the stockpile.
- **Farmer**: plants and harvests the garden and the rice paddies.
- **Builder**: rebuilds broken palisade sections and repairs the radio (from the stockpile).
- **Guard**: stands inside a gate with a torch and shoots raiders that come near.
Each survivor eats one food every morning (hungry survivors work at half speed). Raiders go for survivors who are
close, and can kill them: a lost survivor is gone for good (retrying the night brings them back). The palisade
is bigger now to fit the huts. The dawn summary and the ending count the villagers you saved.

**v1.7: farming and the forge.** Food now comes from all over the island, and a full stomach (busog) makes the
tanod work 40% faster that day (one food is eaten each morning, if the stockpile has any):
- **Kamote and gabi garden** (six plots west of the camp): tap F to plant; kamote is ready in 2 days, gabi in 3.
- **Rice paddies** (four flooded fields): ready in 3 days, 4 rice each.
- **Coconuts**: climb any beach palm (one coconut a day each).
- **Baklad fish traps**: build one off each beach (4 wood); 2 fish wait in it every morning.
- **The forge** at the volcano's iron cave: iron arrowheads (your bolts can hit a second raider), better tools
  (work 35% faster), and bolt tips for the watchtowers (they reload faster).

**v1.6: the camp's last line.**
- **Palisade**: a ring of marked spots around the camp (about 14 sections, two of them gates). Press F at a mark to
  build a section of tall bamboo stakes (2 wood each). Raiders must hack through to reach the radio; broken sections
  can be rebuilt. The tanod walks through freely.
- **Sandbags**: fill sacks with sand at any beach (F, a new resource), then stack 6 around the radio: raiders do half damage to it.
- The stone wall (Pader) is stronger now (30), the palisade 16, the bamboo Bakod 6.

**v1.5: the banca, Lapu-Lapu, the map.**
- **The banca** at the dock: press F to board, row with WASD around the coast, F near land to go ashore.
- **Lapu-Lapu's islet** (south-east, only by banca): leave one offering a day at the altar (anything you carry).
  With three, his spirit rises once on Night 7 when the radio is in danger and drives the Kordan away.
- **Map (M)**: the whole island with every place, today's task, landing beaches, your banca and you.
- **Scouts** from Night 3: one raider in each landing party is a fast scout (Rogue without the hood).
- **Pader (key 4)**: a coral-stone wall, 3 stone + 1 wood, more than three times as strong as the Bakod. Opens after Night 1.
- **Workbench upgrade**: faster crossbow reload (2 iron, 2 scrap), after Night 1.

**v1.4: the island's places.** The empty middle of the island now has a story and a reason to go everywhere:
- **Barangay ruins** (the open middle): abandoned nipa huts to search for wood and scrap, the sari-sari store,
  a basketball hoop, the well, and notes left behind.
- **Kapilya** (the west hill): the whitewashed chapel. Fix its bell (2 scrap) and it rings whenever a ship sets out.
- **Old Spanish fort** (the south headland): repair its cannon (3 stone, 2 scrap, 1 iron) and it fires at ships in range.
- **Mangroves** (the pond): fish (3 a day). A fish from the stockpile at breakfast makes you **busog**: you work faster all day.
- **Morning radio tasks**: each day the Coast Guard gives a task (gold light on the map) with supplies as a reward.
- **The Talaarawan**: 7 journal pages around the island tell what happened to Isla Dulo.
- Ships now steer around islets instead of landing on them. Building tells you why it can't (e.g. a tree is in the way).

**v1.3b: chop the real forest.** Every broadleaf and mountain tree in the forest can be chopped (palakol needed); about
a third of them grow back each morning. Bamboo is now only scenery. Palms stay too.

**v1.3: seven nights.** The whole game structure from `design/game-brief.md`: Day/Night 1 to 7, more ships each
night and two or three landing beaches from Night 3, a dawn summary, the island partly growing back each morning
(some trees and stones, ore, driftwood), retrying a lost night from dusk (R), and the rescue ending at the
seventh dawn. **F1** opens a tweak panel with sliders for day/night length, ships, raider speed and damage, crossbow
and watchtower, and carry limit (saved between games). New enemy types and survivors come next.

**v1.2: the camp.** Models from Kenney's Survival Kit: a workbench by the hut with the axe and pickaxe on it,
a campfire with the tanod's bedroll that lights the camp at night, and a stockpile of real logs, stones and crates
that grows as you bring things home. (Kenney's orange wood is recoloured to the island's warm brown.)

**v1.1: the volcano.** The northern mountain is now a calm, awake volcano: dark jagged rock, a crater with a
glowing lava lake, smoke and embers. Like a real volcanic island it slopes down to the sea on every side, with low
rocky cliffs and black sand at the water (no tall walls). Lava can't be walked on, its glow lights up enemies near
the crater at night, and you scout from the crater rim. Lava flowing down the sides came later, with the Night 5 eruption on a
later night.

**v1.0: the day.** Gathering is now the heart of the day: cut bamboo and trees, break stone, mine iron ore in a
cave on the mountain, search the wreck, open crates that wash ashore. Tools in the hut, a 6-item carry limit and a
stockpile, scouting (the landing beach is different each game), a lighthouse lamp upgrade, and radio repairs.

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
| F | Use: tap to cut, mine, search, scout, repair (hold to keep going) |
| 1 / 2 / 3 | Build a torch / barricade / watchtower |
| N | Start the night early |
| R | Retry a lost night (from dusk) |
| Ctrl+R | New game from Day 1 |
| Enter | Continue at dawn |
| M | Map of the island |
| 4 | Build a Pader (stone wall), after Night 1 |
| 5 | Build a Patibong (spike trap), from Day 4 |
| F1 | Tweak panel (balance the game while playing) |
| F2 | Admin panel for testing: skip to night, win the night, next day, go to any day, speed x1-x8, +20 of everything, all tools and upgrades, god mode, kill all raiders, survivors to camp, Lapu-Lapu's offerings, all pages |
| T | Teleport to the mouse (only while the admin panel is open) |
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
| `scripts/structures.gd`, `torch_post.gd`, `barricade.gd`, `watchtower.gd` | Things you build |
| `scripts/survivor.gd`, `hut_slot.gd` | The villagers (finding, following, jobs, food, danger) and their huts |
| `scripts/farm.gd`, `plot.gd`, `baklad.gd`, `forge.gd` | The garden, rice paddies, coconuts, fish traps and the forge |
| `scripts/palisade_slot.gd` | The marked spots for the camp palisade |
| `scripts/banca.gd`, `lapu_shrine.gd`, `map_screen.gd` | The rowboat, the offerings altar, and the map (M) |
| `scripts/places.gd` | The barangay ruins, kapilya, Spanish fort and mangroves (and the cannon and bell) |
| `scripts/spot.gd`, `page.gd` | Simple "do something here" spots (repair, fish) and the journal pages |
| `scripts/admin_panel.gd` | The admin panel (F2): testing controls |
| `scripts/tweaks.gd`, `tweak_panel.gd` | The numbers that set difficulty, and the F1 panel to change them |
| `design/game-brief.md` | The plan for the whole game |
| `scripts/interactable.gd` | The base for everything F works on (prompt, hold time, tool, result) |
| `scripts/resource_node.gd`, `salvage.gd` | Bamboo, trees, stone, iron ore; driftwood, the wreck, crates |
| `scripts/stockpile.gd`, `tool_rack.gd`, `scout_point.gd` | The stockpile, the tools, and the lookout spots |
| `scripts/character_anims.gd` | Shares the KayKit animations between characters |
| `scripts/fx.gd` | Explosions, splashes, the crossbow bolt and ship wakes |
| `scripts/fire_ship.gd`, `scripts/blaze.gd` | Nights 6-7: the fire ship that shoots flaming arrows, and the fires you put out |
| `scripts/volcano.gd`, `shaders/lava.gdshader` | The volcano's lava, rocks, glow, smoke and embers, and the Night 5 eruption (its shape and lava gullies are in `height_field.gd`) |
| `scripts/vegetation.gd` | Places the trees, palms, plants and rocks from `assets/` |
| `scripts/lighthouse.gd`, `tanod.gd`, `boat.gd`, `camera_rig.gd` | The main pieces |
| `shaders/sky.gdshader` | Night sky with stars and moon, day sky |
| `shaders/foliage.gdshader`, `foliage_textured.gdshader`, `grass.gdshader` | Leaves and grass swaying in the wind |
| `shaders/water.gdshader`, `light_beam.gdshader` | Sea, and the beam on low graphics |
| `shaders/pixel_post.gdshader` | The old pixel look (not used any more) |

## Credits

Built by Gabriel Gabiliño with AI assistance (Claude).

- **Stylized Nature MegaKit** (free version) by [Quaternius](https://quaternius.com), CC0: trees, bushes, ferns, flowers, rocks, pebbles. Textures resized to 1024 px.
- **Nature Kit** by [Kenney](https://kenney.nl), CC0: palm trees, sea stacks, bamboo, stumps and the log pile.
- **Adventurers** by [Kay Lousberg](https://www.kaylousberg.com) (KayKit), CC0: the tanod (Ranger), the raiders (Rogue hooded, and Rogue for scouts), Lapu-Lapu's spirit (Knight), the survivors (Mage, Barbarian, Knight; placeholders), their animations, the crossbow and the axe.
- **Survival Kit** by [Kenney](https://kenney.nl), CC0: workbench, pickaxe, campfire, bedroll, barrel, logs, planks, stones and crates (colours adjusted).
- **Particle Pack** by [Kenney](https://kenney.nl), CC0: fire, smoke, flare and splash images for the effects.
- **Pirate Kit** (also the fort walls, tower and cannon) by [Kenney](https://kenney.nl), CC0: the Kordan ships, the dock, the rowboat, the shipwreck, crates, barrels and a chest.
- Everything else (island, water, sky, lighthouse, hut) is made in code.
