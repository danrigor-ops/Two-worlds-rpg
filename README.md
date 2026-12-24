# Two Worlds

A whimsical pixel-art RPG set in 1963 Malaysia, built in **Godot 4**.
Spirit kids Reno and Lumi sneak out of Kampung Akar to see a human train.
The first target is the 20 to 30 minute prologue, *The Great Escape*.

The interface, logo, world map and the Prologue's characters, battles and title picture are finished art. Later chapters and the maps are still mostly **generated placeholders** that get replaced one PNG at a time (see [Adding art](#adding-art)).

![Title](docs/screenshots/new-title.png)
![Dialogue](docs/screenshots/new-dialogue.png)
![Battle](docs/screenshots/new-battle.png)
![Map](docs/screenshots/new-map.png)

## Run it

1. Install [Godot 4.4 or newer](https://godotengine.org/download) (the standard build, not .NET).
2. In the Godot Project Manager, click **Import**, pick this folder's `project.godot`, then **Import & Edit**.
3. Press **F5** (or the ▶ Play button at the top right).

### Controls

| Action | Keyboard | Gamepad | Touch |
|---|---|---|---|
| Move | Arrows or WASD | D-pad or left stick | On-screen D-pad |
| Confirm / talk | Z, Enter, Space | A | A |
| Cancel | X, Backspace | B | B |
| Menu (Party, Items, Equipment, Skills, Journal, Map, System) | Esc or M | Start | M |
| Run (hold) | Shift | X or right shoulder | R |
| Swap Reno and Lumi | C or Tab | Y | S |
| Show the touch pad on desktop | F2 | | |

The touch pad shows itself on touch screens. On desktop, press F2 and click its buttons with the mouse.

### What to try

1. **New Game** starts in Reno's Home (KA-02) with the dream and wake-up scene (P00). Reno gets his railway token.
2. Leave through the door at the bottom into Root Square (KA-01).
3. Lumi waits by the plaza. Face her and press Z: scene P01 plays, with a three-way flavour choice, and she joins.
4. Walk around: Lumi follows on the exact path Reno walked. Press C to swap leaders.
5. Take the north path to Elder's Hollow (KA-05) for Nenek Rimba's warning (P02).
6. Take the east path to Root Market (KA-04). Bobo (P03) starts the parcel errand.
7. Press Esc to open the menu. Up and down pick a page, right or A steps into it, left or B steps back. A "!" over someone means they have something new to say.
8. Take the south path to the Training Glade (KA-06). It opens once you've heard Nenek and spoken to Bobo.
9. Walk into the Leafling for the tutorial battle (P04). Press A as the ring closes: on your attacks for a stronger hit, and on the Leafling's Seed Toss to dodge.
10. Bring the parcel back to Bobo for the lantern and two Dewdrop Candies.
11. With the lantern, take the glade's south exit into the Whispering Roots (KA-08):
    - **Leaf Leap** (PZ-001): with Reno leading, face a gold-edged gap and press A. Walk into a gap and you climb back out where you were.
    - **Echo Sight** (PZ-002): with Lumi leading (press C), check the humming stone to reveal stepping stones.
    - **Gate Key** (PZ-003): after the echo, check the mossy stone across the pond.
    - **Root Bridge** (PZ-004): Lumi traces the old bridge at the post, then Reno pulls the roots.
12. Cross the bridge to the Forbidden Gate (KA-07) and face the **Thornkeeper** (P06). It braces with Thorn Guard, then shakes the ground (hits both heroes), and below 30% HP Lumi teaches **Spirit Cyclone**: the Team command uses both heroes' turns and 4 MP each, with three timed presses.
13. Open the gate with the key (PZ-005) and walk through to **Sungai Melor** (P07). The prologue ends, the game autosaves, and the end screen carries on into Chapter 1.

**Chapter 1, part A (Sungai Melor).** Humans can't see or hear Reno and Lumi, so everything you hear from them is overheard.

14. A woman walks straight past you (C00). Talk to villagers: they never turn to look.
15. Enter the kopitiam (west door). Walk in to overhear the train rumour, then talk to **Old Kettle** on the back shelf (C01). Talk again to browse his Dewdrop stall.
16. Next door, the sundry shop is now open. Sort Encik Lim's spilled coins into piles of exactly 50 cents (PZ-101, C02). Too much in a pile just tips it back; you can also tip the whole jar out and start again.
17. Back at the kopitiam, Old Kettle pays you (3 Dewdrops, 2 Kaya Toast) and tells you the bus trick.
18. Take the east road to the bus stop. At the bus door, pick who to follow on (PZ-102). Only the man with two big baskets keeps the door open long enough.
19. Ride the bus on the luggage rack (C03) to Bandar Senja Station. The game autosaves on arrival.
20. Optional: the north lane leads to the jetty, where a fisherman has dropped a postcard (C01-S01). It gets posted in part B.

**Chapter 1, part B (Bandar Senja).**

21. Post the postcard with **Mr Slot**, the post box in the forecourt.
22. In the Station Hall, overhear Pak Darus about his three lost parcels, then talk to **the Clockkeeper** above the ticket window (C04). He also has a Dewdrop stall.
23. **Goods Shed** (west of the forecourt, PZ-103): as Reno, face a crate and press A to Root Grip it one tile toward you. Clear the aisle to Parcel A. The lever by the door resets the crates. Optional: as Lumi, read the 1951 tag on the dead-letter shelf (C01-S02).
24. **Shophouse Row** (east, PZ-105): as Lumi, Memory Touch the smudged note on the board, then find the shop sign that matches the fragments (Parcel C).
25. **Place:** put each parcel on Pak Darus's desk while he looks away. A small glow shows when it's safe. If he's looking, Lumi tells you to wait. There's no timer and no fail state.
26. **Rail Yard** (east door of the hall, PZ-104): set the three signal levers (Lumi's Echo Sight on the old marker shows the route) and shove the handcar to open the moth siding. Then fight the **Paper Moth Monarch** (BOSS-101). Below half HP it calls Ticket Moths, and you pick your target.
27. The win gives Parcel B, the Moth-Wing Charm (Lumi SPD +2) and the team skill **Guardian Bloom**. Return the last parcel, and the Clockkeeper stamps your Veil tickets. Platform 2 opens; the train itself is part C.

**Chapter 1, part C (the Veil train).**

28. Board at Platform 2 (C08). The game autosaves on the platform. Inside the Veil train there's no autosave until the Guard's Van door.
29. Passengers have lost their destinations, and they can dimly see you. Beat the Memory Moths for glowing slips, then offer each slip to the passenger it fits (PZ-107). The chalk slip goes to the teacher, the baby's laugh to the grandmother, and the soft cloth to the man with the batik. A wrong slip just floats back.
30. **Roof** (PZ-106): Leaf Leap two gaps as Reno. Lumi then learns **Gentle Float** and can cross the 4-tile gap, with Reno holding her scarf. Missing a jump puts you back on the last safe tile.
31. Optional (PZ-108, C01-S03): in the Luggage Van, the lantern reveals a Veil keyhole. Beat the Lost Luggage for the Brass Lantern Hook (Lumi MAG +3).
32. **The Forgotten Conductor** (BOSS-102):
    - **Phase 1:** Ticket Punch, plus Where Are You Going?, which fogs a hero's skills.
    - **Phase 2:** the tunnel, which adds Last Call.
    - **Phase 3:** Final Stop, announced a full round ahead, so guard.
    - At 15% HP the fight ends in the story scene. You don't need to land a final blow.
33. **The Veil Halt** (C11), then dawn at Platform 2 and the **Chapter 1 complete** screen.

New battle rules: Slow (SPD x0.7), Shielded (damage x0.7), Memory Fog (Skill sealed for a turn), telegraphed attacks (the Dust Bundle announces Roll Over a turn early), and immunities.

**Chapter 2, part A (the river).** Design: `docs/chapter-02/CHAPTER_02_PRODUCTION.md` (a working proposal).

34. From the Chapter 1 screen, press A, then take the new south road out of the station forecourt to **Senja River Landing** (RV-01). It's night and the river is running backwards. Two fishermen are overheard, and the Kingfisher sisters Kilat and Kilau ask you to find the three verses of the Tide Song (C2-01).
35. Go east into the **Mangrove Walk** (RV-02). Blow the Conductor's Whistle at the first carved post to learn **Tide Call**. Each post switches the tide: low tide shows the mud paths, and high tide floats logs across the deep channel (PZ-201). If the tide rises under you, you're put back on dry land.
36. On the island, **Pak Lumpur** sings the first verse (C2-02). Watch for a Driftnet Tangle (Snare: Slow) and two Silt Wisps (Mud Splash: Soaked).
37. East again to **Kampung Air** (RV-03), the spirit-side stilt village. Talk to **Old Pole** as Lumi (press C) to hear the second verse with Memory Touch. Lumi learns **Ripple Echo** (6 MP, hits every enemy). Mak Siput's stall sells River Rice Cakes and Lotus Tea.

New battle rules: Soaked (DEF x0.7 against physical hits, 2 turns) and the first area skill.

**Chapter 2, part B (the jetty and the crossing).**

38. From Kampung Air's east end, cross to **the Sunken Jetty** (RV-04). The boardwalk is broken, and at low tide the far deck is out of reach (PZ-202). At low tide, Root Grip two crates out of the mud into the gap. Then blow the whistle at the marker: at high tide the crates float and the deck is level. The rope by the entrance resets the crates.
39. In the flooded bell house, fight the **Barnacle Bell** (BOSS-201):
    - **Clang** hits both heroes.
    - **Toll** is announced a round ahead.
    - Below half HP it calls Rust Crabs.
    - Winning gives the third verse and the Soggy Bell Clapper (Reno DEF +3). A skiff by the back wall takes you back to Kampung Air.
40. Back at the landing, talk to the Kingfishers. Lumi sings the **Tide Song** while Reno blows the whistle on the beat (PZ-203), and the **Veil boat** rises at the end of the pier. The game autosaves before you board.
41. **The Undertow** (BOSS-202) waits at the Drowned Crossing:
    - Phase 1 uses Slow and Soaked.
    - Phase 2 adds Flotsam Storm.
    - Phase 3 brings Whirlpool, announced a round ahead.
    - At 15% HP the story takes over.
42. **Nenek Arus** reveals that part of her name was cut from the Book of Names. The trail leads to Bandar Kencana. Then morning on the river and the **Chapter 2 complete** screen.

Optional, **Things the River Kept** (C02-S01): overhear the fisherman at the landing. Then find the toy boat (Mangrove Walk), the bicycle bell (Kampung Air) and the wedding ring (jetty mud). Slip each one into his tackle box while he's looking at the water.

**Chapter 3: The Town That Forgot Its Name.** Design: `docs/chapter-03/CHAPTER_03_PRODUCTION.md`.

43. From the Chapter 2 screen, press A. At the landing, ride the **paper barge** from the end of the pier to **Bandar Kencana** (BK-01). The townsfolk can't remember the town's name.
44. In **Kedai Radio**, a voice in an old radio needs a valve. The spare is in the photo studio's desk. Fit it, and **Elias** joins: the first companion, with Spark Coil and Static Burst.
45. **Photographs** (PZ-301): with Lumi leading, Memory Touch each faded photo and pick the right caption. The town remembers, and a crack opens at the west end of the wharf.
46. **Kencana-in-the-Veil** (BK-04): read each radio mast's plaque and let Elias Tune the right band (PZ-302). KEN, CA, NA.
47. **The Blank Clerk** (BOSS-301) in the Hall of Records:
    - Stamp and Redline in phase 1.
    - Erase and Ink Blots from 60%.
    - Redact, announced a round ahead, from 30%.
48. The name comes back, and the Clerk's ledger points to **Bukit Getah Estate**.

Party rules from Chapter 3: up to three heroes fight; anyone else waits in reserve and still earns XP. Companions join at the party's level and travel along without walking the map.

**Chapter 4: The Rubber Grove at Midnight.** Design: `docs/chapter-04/CHAPTER_04_PRODUCTION.md`.

49. From the Chapter 3 screen, press A. The **estate lorry** on the wharf takes you up to **Bukit Getah** at night.
50. In **the Rubber Grove** (PZ-401), three frightened trees block the lanes. With Reno leading, use **Forest Whisper** and pick what each tree needs to hear. Reno also learns Root Uppercut. Grove Shades can **Poison** (6% of max HP after each action).
51. In the **Smokehouse Clearing** (PZ-402), talk gently with **Titis**, the grove's little keeper. A harsh answer only makes her hide again.
52. Her fear pulls loose as **the Fear-Shadow** (BOSS-401):
    - Loom and Dread in phase 1.
    - From 60% it adds Bitter Rain and splits off Grove Shades.
    - From 30% it uses Nightfall, announced a round ahead.
53. At dawn the tappers find every cup full. Titis says the ink-fingered stranger went looking for a forgetting-flower in **Hutan Seribu Bunga**.

**Chapter 5: A Thousand Flowers, One Promise.** Design: `docs/chapter-05/CHAPTER_05_PRODUCTION.md`.

54. From the Chapter 4 screen, press A. Take the new east path from the estate road into **Hutan Seribu Bunga**.
55. Reno pulls **Maris** free of the dead vines. She's the healer: Bloom Heal heals everyone, plus Thorn Lash, and in the field she can **Regrow** vine bridges. With four in the party, **Menu > Party** marks reserves (R). Press A to move someone to the front. The first three fight.
56. In **the Thousand Flowers**, Regrow the bridges (PZ-501) and let Lumi read three memory blossoms (PZ-502): the Promise, a crying Oathkeeper in 1951, and the stranger planting forgetting seeds.
57. **The Forgetting Bloom** (BOSS-501):
    - Petal Storm and Forget-Me in phase 1.
    - Thorn Sprites from 60%.
    - Wilt, announced a round ahead, from 30%.
58. A carnival ticket stub points to **Pasar Malam Impian**.

**Chapter 6: The Midnight Carnival.** Design: `docs/chapter-06/CHAPTER_06_PRODUCTION.md`.

59. From the Chapter 5 screen, press A. Walk back to the Old Forest Trail and take the new south path to **Pasar Malam Impian**. The humans at the edges only see an ordinary night market.
60. **Taro**, the star performer, says the man is in the Hall of Mirrors. He's lying.
61. In **the Hall of Mirrors** (PZ-601), swap to Lumi and use Echo Sight at the marker by the door: three mirrors are really doorways. Taro is hiding at the back, and joins: Trick Shot, Dazzle (hits every enemy), and **Decoy** in the field.
62. On **the Ghost Train platform** (PZ-602), pull the ride lever while the ticket-taker looks away, or let Taro's Decoy lead him off. Ride the Ghost Train to the Big Top.
63. **The Ringmaster of Maybe** (BOSS-601):
    - Cane Twirl, Now You Don't (Fog) and Confetti Blast in phase 1.
    - Funhouse Doubles from 60%.
    - Grand Finale, announced a round ahead, from 30%.
64. The Ringmaster admits the stranger bought a one-way ticket east, over the sea, to the Oathkeepers' mountain.

**Chapter 7: The Guardian of the Eastern Mountains.** Design: `docs/chapter-07/CHAPTER_07_PRODUCTION.md`. The highlands are fictional and flagged for cultural research.

65. From the Chapter 6 screen, press A. Leave the Big Top and talk to the carnival caravan on the midway to ride east to **Banjaran Awan**.
66. With Reno leading, use Spirit Cyclone on three still mist banks (PZ-701) through the foothills and the Moss Forest.
67. At **the Guardian's Gate**, Galen tests you in a trial fight, yields at half HP, and joins. He's the tank: he draws attacks, counters physical hits, and has Boulder Smash and Stone Rain. In the field he breaks the three **silent stones** (PZ-702).
68. **The Hush** (BOSS-701):
    - Hush (Fog), Stone Drop and Echo Ache in phase 1.
    - A Stone Silencer from 60%.
    - Great Silence, announced a round ahead, from 30%.
69. The Oath Stone plays back the stranger's warning: when the Lantern Moon rises, the worlds will touch, and then he will close every door.

**Chapter 8: The Night the Worlds Touched.** Design: `docs/chapter-08/CHAPTER_08_PRODUCTION.md`.

70. From the Chapter 7 screen, press A. Take the Lantern Path (the moonlit lantern on the summit) to **Bandar Senja** under the Lantern Moon. Three tears have opened.
71. The party splits up. Only the mission team fights and walks, and the Party menu marks the others "(away)".
    - **River tear (west): Lumi, Maris and Elias.** Regrow a bridge, find the knot with Echo Sight, and beat the Riptide Wraith.
    - **Market tear (east): Reno, Taro and Galen.** Taro's paper-cat Decoy leads a human watchman away, Galen breaks the silent stone, and you beat the Lantern Glutton.
72. **Railway tear (north): Reno and Lumi.** It opens once the other two are sealed. It shows 1951: a railway worker with Reno's token, and a guardian spirit Lumi somehow knows. Beat the Echo of 1951.
73. The man in the grey coat names himself **the Keeper of Silence**, names Maya and Seri, and points the duo to the Archive.

**Chapter 9: The Keeper of Forgotten Years.** Design: `docs/chapter-09/CHAPTER_09_PRODUCTION.md`.

74. From the Chapter 8 screen, press A. The railway tear is now a door into **the Archive Between Worlds**.
75. Open three catalogue gates (PZ-901):
    - the Oath Stone Rubbing opens the first;
    - for the second, answer Index: the Promise belongs to "everyone who keeps it";
    - the Ticket to Nowhere opens the third.
76. In **the Reading Room of 1951** (PZ-902), Lumi reads three pages written in light. They reveal the truth: Reno was the spirit child Maya saved, and Lumi is an echo of Seri. A hidden fourth page holds Maya's last words.
77. At **the Keeper's Desk**, the first confrontation (BOSS-901): he breaks off at 40% and flees to the First Crossing.

**Chapter 10: Where Two Worlds Meet.** Design: `docs/chapter-10/CHAPTER_10_PRODUCTION.md`.

78. From the Chapter 9 screen, press A. The golden door at the Keeper's desk opens onto **the First Crossing**.
79. On **the Bridge of Lanterns** (PZ-1001), Elias, Maris, Taro and Galen each relight a Promise lantern, and the wall of silence falls.
80. At **the Heart of the Crossing**, fight the Keeper (BOSS-1001), who breaks at 30%. Then fight **the Great Silence** (BOSS-1002) with the new team skill **Promise Renewed**.
81. Echoes of Maya and Seri say goodbye, the Keeper chooses to help, and the Promise is renewed as a choice: anyone who wants to cross may cross.

**Epilogue: The First Train of Tomorrow.** Design: `docs/epilogue/EPILOGUE_PRODUCTION.md`.

82. From the Chapter 10 screen, press A. Take the train of morning light home to **Bandar Senja Station** on the morning a new line opens.
83. Say goodbye to Elias, Maris, Taro, Galen and the Keeper, now an Oathkeeper again.
84. Reno and Lumi board the first train of tomorrow. THE END.

### Saving

- The game autosaves after every map change and after each battle win.
- Menu → System: save to slots 1 to 3, load any slot, change the timing windows (Normal, Relaxed, Very relaxed), turn diagonal movement off, or quit to the title.
- Title → Continue lists your saves.
- **Export** copies a slot to the `exports` folder in Godot's user data folder (the menu shows the full path). **Import** reads `import.json` from that user data folder into slot 3, only if it's a valid save.
- Every save has a checksum. A damaged or hand-edited file is refused and nothing is overwritten.

### Battle basics

Each round, everyone acts once, fastest first. Commands are Attack, Skill (costs MP), Guard (halves damage until your next turn and gives 2 MP) and Item. Timed presses within 80 ms of the cue are Perfect (1.5x), within 180 ms Good (1.2x). Dodging an enemy cue Perfectly avoids the hit; Good halves it. Losing restarts the battle from just before it began. HP and MP refill after each prologue battle.

## Options

Open **Settings** on the title screen, **System > Options** in the menu, or press Esc while choosing a command in battle. There are settings for music and sound effect volume, text speed, battle speed, wider or automatic timing, screen shake, flashes, controller rumble, the minimap, always running, diagonal movement, fullscreen and window size. They are saved per device, not per save file.

## Run the tests

From this folder, with `godot` meaning your Godot 4.4+ executable:

```
godot --headless --import
godot --headless --fixed-fps 60 --script res://tests/run_tests.gd
```

`--fixed-fps 60` runs game time as fast as the computer can, so the whole suite takes seconds.

The first command only needs running once after cloning. The tests check every map, spawn and door, the game state save format, input mode ownership, the follow trail, and a scripted walk through both maps. It exits with code 0 when everything passes.

## How it's built

| Piece | Where | What it does |
|---|---|---|
| Pixel-perfect screen | `project.godot` | 480x270 screen, scaled up by whole numbers only (4x is 1080p), nearest-neighbour filtering |
| `GameState` | `autoload/game_state.gd` | The one versioned game state: map, position, party, stats, wallet, items, quests, flags. Validates and migrates saves. |
| `InputManager` | `autoload/input_manager.gd` | Keyboard, gamepad and touch share named actions. One mode owns input at a time and each press is consumed once, so closing a message can't also trigger something behind it. |
| `Assets` | `autoload/assets.gd`, `assets/`, `scripts/art/` | Finds finished PNGs by file name. Missing ones get a generated placeholder. |
| `Audio` | `autoload/audio.gd`, `content/audio.json`, `assets/music/`, `assets/sfx/` | Picks the tune for each map, battle and story scene, fades between them, and plays sound effects. |
| `Options` | `autoload/options.gd`, `scripts/ui/options_menu.gd` | Player options, saved per device. |
| UI | `scripts/ui/ui.gd`, `menu_list.gd`, `party_card.gd` | Shared frames, lists, bars and cards, drawn with the UI kit. |
| Maps | `content/maps/*.json`, `scripts/exploration/map_data.gd` | Placeholder ASCII maps with spawns, two-way doors, NPCs and signs. Checked at boot and in tests. |
| Exploration | `scripts/exploration/` | Movement with collision, camera clamped to the map, Lumi following safe prior positions, swapping, doors with fades. |
| Dialogue | `content/dialogue/*.json`, `scripts/ui/dialogue_box.gd` | Scenes as lists of steps: lines with name and portrait, up to three choices, and story steps (flags, items, party joins). NPCs pick a scene by story flags. |
| Quests | `content/quests.json`, `autoload/quests.gd` | Quests move locked → active → completed → rewarded when story flags change. Each reward is granted once. |
| Combat | `scripts/battle/`, `content/enemies.json`, `content/skills.json` | Rules (turn order, tokens, damage, timing windows) kept separate from the battle screen so they can be tested. |
| Saves | `autoload/saves.gd` | Three slots plus autosave, written to a temporary file and then swapped in, with a checksum and full validation on load. |
| Menu | `scripts/ui/pause_menu.gd` | Party, Items, Equipment, Skills, Journal, Map and System pages. |

Content files are marked `PLACEHOLDER` or `WORKING_PROPOSAL`, following the handover's status rules.

## Adding art

Save a PNG under the right name and the game uses it the next time it runs. There is nothing to register, and anything missing keeps its placeholder.

| File | Size | What it is |
|---|---|---|
| `assets/characters/<id>.png` | 128x40 | Four 32x40 frames: down, left, right, up, feet near the bottom. 128x160 adds walking steps, one row per step. |
| `assets/characters/<id>_walk.png`, `<id>_run.png` | 128 x 40 per step | A hero's moving steps, one row per step. `python3 tools/walk_frames.py` draws them for Reno and Lumi from their standing pictures; run it again after replacing `reno.png` or `lumi.png`. |
| `assets/battle/<id>.png` | 96x96, bosses 160x160 | One pose, feet at the bottom centre. Heroes face left, enemies face right. |
| `assets/portraits/<id>.png` | 64x64 | Head for party cards and small dialogue pictures. |
| `assets/busts/<id>.png` | up to 192x160 | Transparent waist-up picture for dialogue. |
| `assets/tiles/<tile name>.png` | 16x16 | One tile, named as in `content/tiles.json`. |
| `assets/maps/<MAP ID>.png` | 16 px per tile | A painting of a whole map. Crates, levers, gates and story changes are still drawn on top. |
| `assets/backdrops/<region>.png` | 480x270 | Battle background. Regions are listed in `scripts/art/backdrop_painter.gd`. |
| `assets/scenes/<name>.png` | 480x270 | `title`, `chapter_01` to `chapter_10`, `epilogue`, `world_map`, `team_<skill>`. |
| `assets/icons/<item id>.png` | 16x16 | Item picture. |
| `assets/ui/<name>.png` | | Interface pieces, made from the UI kit by `tools/import_ui_kit.py`. |

`<id>` is the character id from `content/asset_manifest.json` without `_overworld`. The font is a renamed Jersey 10 (SIL Open Font License, `assets/fonts/OFL.txt`), rescaled so its pixels land exactly at size 19.

## Adding music and sounds

All the music and sound effects are original, made by the scripts in `tools/audio/`. To swap one for your own, save it under the same name and the game uses it. A `.wav` or `.mp3` wins over the built-in `.ogg`, so there's no need to delete anything. Anything missing is simply silent.

| File | What it is |
|---|---|
| `assets/music/<tune>.mp3` | A tune. It loops from the end straight back to the start, so trim any silence. `victory`, `defeat` and `chapter_end` play once. |
| `assets/sfx/<sound>.wav` | A sound effect. |

`content/audio.json` says which tune plays on which map, in which battle and in which story scene, and which sounds open a scene.

| Tune | Where it plays |
|---|---|
| `title` | Title screen (the main theme) |
| `village`, `forest` | Kampung Akar; the glade, roots and gate, and the flower sanctuary |
| `town`, `station`, `veil_train`, `veil` | Sungai Melor and the bus; Bandar Senja; the Veil train; places beyond the Veil |
| `river`, `kencana`, `grove`, `carnival`, `mountain` | Chapters 2, 3, 4, 6 and 7 |
| `lantern_moon`, `archive`, `crossing`, `epilogue` | Chapters 8, 9 and 10, and the epilogue |
| `tender` | Quiet story scenes |
| `battle`, `boss`, `final_boss` | Fights |
| `victory`, `defeat`, `chapter_end` | Short pieces that play once |

To change a built-in tune, edit its notes in `tools/audio/songs.py` and run `python3 tools/audio/build.py <name>`. The instruments come from the FluidR3 sound font (MIT licence).

## Roadmap

1. ✅ Foundation: screen, input, game state, asset manifest, boot and title
2. ✅ Exploration (first pass): Root Square and Reno's Home, follow, swap, doors
3. ✅ Dialogue and quests: P00 to P03, journal, items and party menu
4. ✅ Combat and the Leafling tutorial
5. ✅ Field abilities and Whispering Roots puzzles
6. ✅ Inventory and saving
7. ✅ The rest of the prologue: Thornkeeper, Spirit Cyclone, the gate and Sungai Melor
8. Chapter 1: The Last Train to Bandar Senja (design approved in `docs/chapter-01/`)
   - ✅ Part A: Sungai Melor, Old Kettle, the Coin Jar, the bus (plus level growth, MP items, Dewdrop stalls)
   - ✅ Part B: Bandar Senja, the Clockkeeper's parcels, Paper Moth Monarch, Guardian Bloom
   - ✅ Part C: the Veil train, Gentle Float, the Forgotten Conductor, the Veil Halt
9. Chapter 2: Whispers Along the River (design proposal in `docs/chapter-02/`)
   - ✅ Part A: the river landing, Tide Call and the mangroves, Kampung Air, Soaked, Ripple Echo
   - ✅ Part B: the Sunken Jetty, the Barnacle Bell, the Tide Song, the Undertow, Nenek Arus, Things the River Kept
10. ✅ Chapter 3: The Town That Forgot Its Name (Elias joins, three-hero battles)
11. ✅ Chapter 4: The Rubber Grove at Midnight (Forest Whisper, mediation, Poison)
12. ✅ Chapter 5: A Thousand Flowers, One Promise (Maris joins, healing, formation)
13. ✅ Chapter 6: The Midnight Carnival (Taro joins, false mirrors, Decoy)
14. ✅ Chapter 7: The Guardian of the Eastern Mountains (Galen joins, tank passives, mist and silent stones)
15. ✅ Chapter 8: The Night the Worlds Touched (mission parties, three split-up missions)
16. ✅ Chapter 9: The Keeper of Forgotten Years (the Archive, the truth about 1951)
17. ✅ Chapter 10: Where Two Worlds Meet (two-stage finale, Promise Renewed)
18. ✅ Epilogue: The First Train of Tomorrow (character epilogues, the duo boards another train)
19. ✅ Visual refresh: 480x270 screen, UI kit, new battle screen, hit effects, options
20. ✅ Music and sound effects: 23 original tunes, 59 sound effects, volume settings
