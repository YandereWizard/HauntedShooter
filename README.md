# HauntedShooter

Milestone 1 is a single-player prototype. One defender walks the railed rooftop of a haunted mansion and automatically fires a rifle down the hill. Five fixed waves come up the slope. If the mansion's shared health reaches zero, the run is lost. Clearing wave 5 wins. Both screens have Retry and Quit.

The simulation does not know which participant is local. It keeps a list of defenders, and the scene sends mouse clicks in as commands for player 1. That split is there so a later milestone can run the same simulation on a host and replicate snapshots. There is no networking in this build.

## Run

Open this folder in **Godot 4.7** (developed against 4.7.2 stable) and press Play. The project is already set to the GL Compatibility renderer and a 16:9 viewport (1920×1080, stretched with the aspect kept).

From a terminal, if `godot` is on your PATH:

```bash
godot --path .
```

Left-click a monster to make it the priority target for about a second. After that, targeting returns to the nearest monster. Movement and firing are automatic. The defender stays on the rooftop deck. The walk lane is about 500 pixels wide, enough for four defenders later.

## Test

The headless smoke test plays the real simulation through all 5 waves for several seeds, checks click-priority, restores a mid-wave snapshot, and checks that a monster attacking the door can destroy the house:

```bash
godot --headless --path . --import
godot --headless --path . -s res://tests/smoke_test.gd
```

A passing run prints `SMOKE PASS` and exits 0.

## Tune

All of these are resources, so you can edit them in the Godot inspector or as text:

| File | What it changes |
| --- | --- |
| `assets/data/enemies/regular_zombie.tres` | Regular zombie health, speed, and bite |
| `assets/data/enemies/heavy_zombie.tres` | Heavy zombie |
| `assets/data/enemies/fast_skeleton.tres` | Fast skeleton |
| `assets/data/weapons/starter_rifle.tres` | Rifle damage, fire rate, bullet speed |
| `assets/data/waves/wave_01.tres` … `wave_05.tres` | Who spawns, how many, and the pause between spawns |
| `assets/data/match_config.tres` | House HP, prep countdown, priority time, rooftop walk lane, and spawn lines |

Waves are loaded from `assets/data/waves/` in filename order. A new `wave_06.tres` is picked up without a code change. Enemy and weapon files in their folders work the same way; the `id` field is the key the waves and the rifle refer to.

`match_config.tres` layout values are pixels in the 1920×1080 design: the rooftop the defender walks (`walk_x_min`, `walk_x_max`, `player_feet_y`), the line where monsters start biting the house, and where the mansion sits on the hill. Waves 4 and 5 can set `lead_with` so one enemy type starts up the hill ahead of the rest.

## Screenshots

`docs/screenshots/` has captures from a played match: the rooftop before wave 1, combat, mixed enemy types, a monster at the house, and the win and defeat screens.
