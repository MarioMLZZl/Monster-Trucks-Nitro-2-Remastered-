# Monster Trucks Nitro Remastered (Godot)

Open this folder with **Godot 4.8** (free, godotengine.org) and press Play.

**Phone:** gas lever at the bottom, turn the phone (or hold the FLIP buttons) to lift or lower the
nose, tap mid-screen to pause. **Keyboard:** W/S gas, A/D nose up/down, R restart, Esc pause.

## Where things are
| | |
|---|---|
| `tracks/*.tscn` | The tracks. Open one to move scenery, nitro bottles, Start or Finish |
| `scripts/truck_specs.gd` | Weight, engine, suspension and grip of each truck |
| `scripts/truck.gd` | Driving physics, ported from the original game |
| `scripts/race_camera.gd` | Race camera |
| `scripts/ui.gd` | Menus and race display |
| `scripts/game_data.gd` | Track list, entry fees and prizes |
| `assets/` | Truck models, textures, sounds, menu art |
| `tools/build_track.gd` | Turns the original levels into Godot tracks (overwrites your edits to that track) |

## Make the APK
Install the Android export templates (*Editor > Manage Export Templates*), then
*Project > Export > Android*. Godot also needs the Android SDK and Java paths in
*Editor Settings > Export > Android*. The test key is `signing/test.keystore`
(user and password `mtntest`). Make your own key before publishing.

## Automatic checks
None of these changes your saved progress. Run them from this folder:

| Command | What it does |
|---|---|
| `godot --path . -- --test` | Plays the first track and all menus with simulated touches |
| `godot --headless --fixed-fps 40 --path . -- --test - res://tools/rules_test.gd` | Fees, prizes, locks and awards |
| `godot --headless --fixed-fps 40 --path . -- --test - res://tools/drive_all.gd 0 1 2` | Races tracks (numbers from 0) and compares with the original times |
| `godot --path . --fixed-fps 40 --resolution 1200x300 -- --test assets/ui res://tools/make_cards.gd` | Remakes the menu pictures of the tracks |

## Credits
Made with Godot Engine (godotengine.org/license). Font: Bebas Neue, SIL Open Font License
(`assets/ui/BebasNeue-OFL.txt`).
