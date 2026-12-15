# HauntedShooter

A 16:9 co-op horde defense on the roof of a haunted mansion. One to four defenders walk the railed deck and fire a pistol on their own. The only manual aim is a click: that monster stays the priority target for about a second. Clearing twenty waves wins. If the mansion's shared health reaches zero, the run is lost.

The main scene is the title screen. From there you can play solo, host a private game, join one, change the master volume and fullscreen, or quit. Solo never opens a network socket. Co-op is host-authoritative: the host runs the simulation, and clients send inputs and draw snapshots.

## Run

Open this folder in **Godot 4.7** (developed against 4.7.2 stable) and press Play. The project uses the GL Compatibility renderer and a 16:9 viewport (1920×1080, stretched with the aspect kept).

```bash
godot --path .
```

### Solo

Play Solo. Left-click a monster to focus it. Movement and firing are automatic. Esc pauses, with Resume and Main Menu. The win and defeat screens have Retry and Main Menu.

### Host a private game

Host Co-op. The lobby shows your LAN addresses and the port (default **24555**, editable). Friends join with `ip:port` and a name. Anyone can mark Ready. Only the host has Start. Up to four players. Each defender gets a coat color and a spot on the same roof, and they stay spread apart instead of stacking.

There is no public matchmaking. People on your network use one of the addresses on the host screen. Over the internet, forward **UDP 24555** (or whichever port you chose) on the host's router, or put everyone on a VPN such as Tailscale or ZeroTier and join the host's VPN address.

### Join

Join Co-op. Enter your name and an address like `192.168.1.20:24555`, then Connect. The fight starts when the host presses Start. If the host returns to the menu, everyone else is sent back with a message. A dropped player's defender stays on the roof, grey and not shooting, until someone rejoins with the same name.

Connection failures and timeouts show on the join screen.

### Shared fight, private upgrades

Kills fill one XP bar for the whole team. When anyone levels up, the hill pauses until every connected player has picked. Each player gets their own three cards and their own free reroll. The screen names whoever is still choosing. Upgrades apply only to the defender who picked them. Enemy count and health scale with the number of players; count does most of the scaling (`quantity_scale_per_extra_player` and `health_scale_per_extra_player` in `match_config.tres`). Solo is unchanged by that scaling.

Settings (master volume and fullscreen), plus the last name, port, and join address, are saved in `user://settings.cfg`.

The pistol is the only starter weapon. It fires at 2.75 shots per second and hits for 28, so a regular zombie dies in two shots. The magazine is 8 rounds and a reload takes 1.9 seconds. The reload bar fills across that whole interval: a click when it starts, a clack when the magazine seats. Reserve ammo does not run out. Fire Rate is still +6% a stack (five stacks is 2.75 to 3.58 shots/s). Reload Speed is still 12% a stack (four stacks cuts 1.9s to about 1.0s).

## Test

```bash
godot --headless --path . --import
godot --headless --path . -s res://tests/smoke_test.gd
godot --headless --path . -s res://tests/net_test.gd
```

`smoke_test.gd` plays the real solo simulation, at the 1/60 step, through all 20 waves for seeds 1–8. It also checks priority, snapshots, house bites, level-up, reload, squad spacing, per-defender cards, an inactive defender, the live-enemy cap, and the wisp cap. Every seed should reach at least wave 10, at least six should reach wave 12, and 3 to 5 should clear wave 20. A passing run prints `SMOKE PASS`.

`net_test.gd` runs a host and two clients in one process on localhost. It checks the lobby, ready, match start, synced enemy positions and house HP, a level-up that stays paused until every player picks, disconnect, reconnect with the same name, a rejected new name, the host leaving, a failed connection message, and that Play Solo actually receives a click.

## Tune

| File | What it changes |
| --- | --- |
| `assets/data/enemies/regular_zombie.tres` | Regular zombie health, speed (82), and bite |
| `assets/data/enemies/heavy_zombie.tres` | Heavy zombie (speed 53, 84 health) |
| `assets/data/enemies/fast_skeleton.tres` | Fast skeleton (speed 116) |
| `assets/data/weapons/starter_pistol.tres` | Pistol damage, fire rate, bullet speed, magazine size, and reload time |
| `assets/data/upgrades/*.tres` | Per-defender upgrades: effect, amount per stack, and max stacks |
| `assets/data/progression.tres` | XP required for each level, and the base crit multiplier. The first seven steps are the original curve; later steps keep a defender gaining levels through wave 20 |
| `assets/data/waves/wave_01.tres` … `wave_20.tres` | Who spawns, how many, the pause between spawns, and that wave's health multiplier |
| `assets/data/match_config.tres` | House HP, prep countdown, walk lane, how enemy count and health grow with extra players, and the cap on enemies alive at once |

Waves, enemies, weapons, and upgrades are loaded from their folders in filename order. A new file is picked up without a code change. The `id` field is the key. Each wave's `health_scale` multiplies enemy health before the co-op player-count scale. `max_live_enemies` (16) is how many can be on the hill at once; the rest of the wave waits in the spawn queue. Soul wisps are capped at 24 and merge into an existing wisp when the hill is already full of them.

## Screenshots

`docs/screenshots/` has the title screen, settings, the join form, a host lobby with three players, a match with three coat colors on the deck, a level-up that is waiting on the other players, a greyed defender whose player disconnected, a wave 15 fight, a slower-pace fight (`pace_fight.png`), and a walk-cycle strip (`pace_walk_strip.png`). Older solo captures are in the same folder.
