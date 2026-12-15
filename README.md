# HauntedShooter

Milestone 2 is a single-player run. One defender walks the railed rooftop of a haunted mansion and automatically fires a pistol down the hill. Kills fill a shared XP bar. Each level-up pauses the hill and offers three character upgrades; pick one, with one free reroll. Five fixed waves come up the slope. If the mansion's shared health reaches zero, the run is lost. Clearing wave 5 wins. Both screens have Retry and Quit.

The simulation does not know which participant is local. It keeps a list of defenders, and the scene sends mouse clicks in as commands for player 1. That split is there so a later milestone can run the same simulation on a host and replicate snapshots. There is no networking in this build.

## Run

Open this folder in **Godot 4.7** (developed against 4.7.2 stable) and press Play. The project is already set to the GL Compatibility renderer and a 16:9 viewport (1920×1080, stretched with the aspect kept).

From a terminal, if `godot` is on your PATH:

```bash
godot --path .
```

Left-click a monster to make it the priority target for about a second. After that, targeting returns to the nearest monster. Movement and firing are automatic. The pistol holds 8 rounds and reloads in about 1.1 seconds. Reserve ammo does not run out. A reload starts on its own when the magazine is empty, and a partial magazine reloads after about 1.5 seconds with nothing to shoot. The defender does not fire during a reload. One upgrade card shortens that reload, up to four stacks. The defender stays on the rooftop deck. The walk lane is about 500 pixels wide, enough for four defenders later.

A kill releases cyan soul wisps. They rise off the corpse and curve into the XP bar along the bottom of the screen. The match credits that XP immediately, so a save stays exact; the bar itself fills as each wisp lands, chimes, and brightens. When the bar fills, it flashes, wisps swirl around the defender, and then the upgrade cards open.

## Test

The headless smoke test plays the real simulation through all 5 waves for several seeds. On each level-up it takes the strongest of the three cards and does not spend the reroll. It also checks click-priority, a mid-wave snapshot, that monsters who walk onto the house reduce its HP until a loss, that a level-up pauses the match, accepts one pick, allows one reroll, and drops an upgrade once it is maxed, and that an empty magazine reloads before the defender can fire again:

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
| `assets/data/weapons/starter_pistol.tres` | Pistol damage, fire rate, bullet speed, magazine size, and reload time |
| `assets/data/upgrades/*.tres` | Character upgrades: effect, amount per stack, and max stacks |
| `assets/data/progression.tres` | XP required for each level, and the base crit multiplier |
| `assets/data/waves/wave_01.tres` … `wave_05.tres` | Who spawns, how many, and the pause between spawns |
| `assets/data/match_config.tres` | House HP, prep countdown, priority time, rooftop walk lane, house front, and spawn lines |

Waves are loaded from `assets/data/waves/` in filename order. A new `wave_06.tres` is picked up without a code change. Enemy, weapon, and upgrade files in their folders work the same way; the `id` field is the key. Enemy files also set `xp_reward`. Character upgrades are separate from weapons: a later shop can add weapon upgrades without mixing them into this pool.

XP is team-wide. One bar, one set of stacks, shared by every defender when more of them exist. A level-up pauses the whole match until a card is picked. Each upgrade stops appearing once it reaches `max_stacks`.

`match_config.tres` layout values are pixels in the 1920×1080 design: the rooftop the defender walks (`walk_x_min`, `walk_x_max`, `player_feet_y`), the porch line and the side-wall line where monsters bite, the x span they spread across, and where the mansion sits on the hill. An enemy's `attack_range` is how far down the hill it may stop and still hit; 0 means it has to reach that front. Waves 4 and 5 can set `lead_with` so one enemy type starts up the hill ahead of the rest.

## Screenshots

`docs/screenshots/` has captures from a played match: the rooftop before wave 1, combat, soul wisps on their way to the XP bar, a level-up, mixed enemy types, a monster at the house, and the win and defeat screens.
