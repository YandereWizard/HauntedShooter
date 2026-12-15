# HauntedShooter

A 16:9 co-op horde defense on the roof of a haunted mansion. One to four defenders walk the railed deck and fire a pistol on their own. The only manual aim is a click: that monster stays the priority target for about a second. Clearing twenty waves wins. If the mansion's shared health reaches zero, the run is lost.

The main scene is the title screen. From there you can play solo, host a private game, join one, change the master volume and fullscreen, or quit. Solo never opens a network socket. Co-op is host-authoritative: the host runs the simulation, and clients send inputs and draw snapshots.

## Run

Open this folder in **Godot 4.7** (developed against 4.7.2 stable) and press Play. The project uses the GL Compatibility renderer and a 16:9 viewport (1920×1080, stretched with the aspect kept).

```bash
godot --path .
```

### Solo

Play Solo. Left-click a monster to focus it. Movement and firing are automatic. Esc, or the gear in the corner, opens a pause menu with Resume, Settings, and Main Menu. The hill stays frozen until that menu is closed, including a level-up that was already waiting on a card. F2 or Tab toggles 1x and 2x test speed. A small 2x badge sits beside the wave counter, and "F2: speed" sits above the XP bar. The win and defeat screens have Retry and Main Menu.

### Host a private game

Host Co-op. The lobby shows your LAN addresses and the port (default **24555**, editable). Friends join with `ip:port` and a name. Anyone can mark Ready. Only the host has Start. Up to four players. Each defender gets a coat color and a spot on the same roof, and they stay spread apart instead of stacking.

There is no public matchmaking. People on your network use one of the addresses on the host screen. Over the internet, forward **UDP 24555** (or whichever port you chose) on the host's router, or put everyone on a VPN such as Tailscale or ZeroTier and join the host's VPN address.

### Join

Join Co-op. Enter your name and an address like `192.168.1.20:24555`, then Connect. The fight starts when the host presses Start. If the host returns to the menu, everyone else is sent back with a message. A dropped player's defender stays on the roof, grey and not shooting, until someone rejoins with the same name.

Connection failures and timeouts show on the join screen.

### Shared fight, private upgrades

Kills fill one XP bar for the whole team. When anyone levels up, the hill pauses until every connected player has picked. Each player gets their own three cards and their own free reroll. The screen names whoever is still choosing. Upgrades apply only to the defender who picked them. Enemy count and health scale with the number of players; count does most of the scaling (`quantity_scale_per_extra_player` and `health_scale_per_extra_player` in `match_config.tres`). Solo is unchanged by that scaling.

In a co-op match, Esc or the gear opens the same pause menu, and the host pauses the simulation for everyone. Anyone else sees a banner with that player's name and a Menu button, so they can open their own menu. The fight resumes only when nobody still has the menu open. If the person who paused disconnects, they leave the pause set and the hill starts again. Only the host can change test speed during a match. Clients show the host's 2x badge and run the same snapshot cadence. 2x steps the simulation twice per frame. Animation, wisps, the reload bar, and screen shake follow that speed. It does not use `Engine.time_scale`, so the level-up pause and the network timeouts stay on the wall clock.

Settings are shared by the title screen and the in-match menu, and they are saved in `user://settings.cfg`: master, music, and SFX volume, fullscreen, VSync, screen shake, damage numbers (off by default), an FPS counter (off by default), and test speed. The last name, port, and join address are saved there too.

The pistol is the only starter weapon. It hits for 28, so a regular zombie dies in two shots. The close rate, stored as `shots_per_second`, is 2.85 shots per second when a target is at the house. A target at the far spawn is 33% slower (2.85 × 0.67, about 1.91). The rate eases between those with a smoothstep on the distance from the muzzle to the target, and anything closer than the house stays at the fast end. Most shots in a wave happen near the house, so the close rate sits next to the old flat 2.75 and the far rate is the slow one. The pistol tips down the hill toward a far target and draws a short faint line while it lines the shot up. The magazine is 8 rounds and a reload takes 1.9 seconds. The reload bar fills across that whole interval: a click when it starts, a clack when the magazine seats. Reserve ammo does not run out. Fire Rate is +6% a stack and multiplies both ends (five stacks is about 3.71 close and 2.48 far). Reload Speed is 12% a stack (four stacks cuts 1.9s to about 1.0s).

## Test

```bash
godot --headless --path . --import
godot --headless --path . -s res://tests/smoke_test.gd
godot --headless --path . -s res://tests/net_test.gd
```

`smoke_test.gd` plays the real solo simulation, at the 1/60 step, through all 20 waves for seeds 1–8. It also checks priority, snapshots, house bites, level-up, reload, the distance-based fire rate, squad spacing, per-defender cards, an inactive defender, the live-enemy cap, the wisp cap, and that 2x wall-clock frames reach the same state as 1x. Every seed should reach at least wave 11, at least six should reach wave 12, and 3 to 5 should clear wave 20. A passing run prints `SMOKE PASS`.

`net_test.gd` runs a host and two clients in one process on localhost. It checks the lobby, ready, match start, synced enemy positions and house HP, a level-up that stays paused until every player picks, a menu pause that freezes every client and clears when that player disconnects, host-only 2x replication, disconnect, reconnect with the same name, a rejected new name, the host leaving, a failed connection message, and that Play Solo actually receives a click.

## Tune

| File | What it changes |
| --- | --- |
| `assets/data/enemies/regular_zombie.tres` | Regular zombie health, speed (82), and bite |
| `assets/data/enemies/heavy_zombie.tres` | Heavy zombie (speed 53, 84 health) |
| `assets/data/enemies/fast_skeleton.tres` | Fast skeleton (speed 116) |
| `assets/data/weapons/starter_pistol.tres` | Pistol damage, close fire rate (far targets are 33% slower), bullet speed, magazine size, and reload time |
| `assets/data/upgrades/*.tres` | Per-defender upgrades: effect, amount per stack, and max stacks |
| `assets/data/progression.tres` | XP required for each level, and the base crit multiplier. The first seven steps are the original curve; later steps keep a defender gaining levels through wave 20 |
| `assets/data/waves/wave_01.tres` … `wave_20.tres` | Who spawns, how many, the pause between spawns, and that wave's health multiplier |
| `assets/data/match_config.tres` | House HP, prep countdown, walk lane, how enemy count and health grow with extra players, and the cap on enemies alive at once |

Waves, enemies, weapons, and upgrades are loaded from their folders in filename order. A new file is picked up without a code change. The `id` field is the key. Each wave's `health_scale` multiplies enemy health before the co-op player-count scale. `max_live_enemies` (16) is how many can be on the hill at once; the rest of the wave waits in the spawn queue. Soul wisps are capped at 24 and merge into an existing wisp when the hill is already full of them.

## Screenshots

`docs/screenshots/` has the title screen, settings, the join form, a host lobby with three players, a match with three coat colors on the deck, a level-up that is waiting on the other players, a greyed defender whose player disconnected, a wave 15 fight, a slower-pace fight (`pace_fight.png`), and a walk-cycle strip (`pace_walk_strip.png`). The pause pass adds a 2x mid-wave (`speed_2x.png`), the pause menu (`pause_menu.png`), the in-match settings (`pause_settings.png`), the "Ada paused the game" banner (`pause_banner.png`), and a far-target aim pose (`aim_far.png`). Older solo captures are in the same folder.
