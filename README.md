# HauntedShooter

A 16:9 co-op horde defense on the roof of a haunted mansion. One to four defenders walk the railed deck and fire the gun they have equipped. The only manual aim is a click: that monster stays the priority target for about a second. After waves 5, 10, 15, 20, and 25 the hill stops at a shop. Clearing thirty waves wins. If the mansion's shared health reaches zero, the run is lost.

The main scene is the title screen. From there you can play solo, host a private game, join one, open Weapons, change the master volume and fullscreen, or quit. Weapons lists every gun and every shop rank from the data files, and Back (or the cancel button) returns to the title. Solo never opens a network socket. Co-op is host-authoritative: the host runs the simulation, and clients send inputs and draw snapshots.

## Run

Open this folder in **Godot 4.7** (developed against 4.7.2 stable) and press Play. The project uses the GL Compatibility renderer and a 16:9 viewport (1920×1080, stretched with the aspect kept).

```bash
godot --path .
```

### Solo

Play Solo. Before wave 1, pick one ability and press Ready. Left-click a monster to focus it. Movement and firing are automatic. E, or the west gamepad button, spends a full ability meter. Each defender carries two guns. The pistol starts in slot 1 and slot 2 is empty. Space, or the north gamepad button (Y), swaps them. The swap takes about 0.35 seconds and you cannot fire during it. Esc, or the gear in the corner, opens a pause menu with Resume, Settings, and Main Menu. The hill stays frozen until that menu is closed. A level-up that was already waiting on a card stays waiting, and a shop countdown does not tick while the menu is open. F2 or Tab toggles 1x and 2x test speed, including during a shop. A small 2x badge sits beside the wave counter. While Testing is on, "F2: speed" sits above the XP bar. F3 toggles Testing and flashes "Testing: On" or "Testing: Off". Win or loss opens a stats screen: each defender's kills, shots, accuracy, damage, coins, ability uses, favourite gun, and best streak, plus the team's waves, house, survivor kills, defenses, and match time. Play again and Main menu sit on that screen. Enter, or the gamepad accept button, starts another run while Play again has focus. The best wave reached and the most kills are saved in `user://records.cfg`, and the title screen shows the best wave in small text.

### Host a private game

Host Co-op. The lobby shows your LAN addresses and the port (default **24555**, editable). Friends join with `ip:port` and a name. Anyone can mark Ready. Only the host has Start. Up to four players. Each defender gets a coat color and a spot on the same roof, and they stay spread apart instead of stacking.

There is no public matchmaking. People on your network use one of the addresses on the host screen. Over the internet, forward **UDP 24555** (or whichever port you chose) on the host's router, or put everyone on a VPN such as Tailscale or ZeroTier and join the host's VPN address.

### Join

Join Co-op. Enter your name and an address like `192.168.1.20:24555`, then Connect. The fight starts when the host presses Start. If the host returns to the menu, everyone else is sent back with a message. A dropped player's defender stays on the roof, grey and not shooting, until someone rejoins with the same name.

Connection failures and timeouts show on the join screen.

### Shared fight, private upgrades

Kills fill one XP bar for the whole team. When anyone levels up, the hill pauses until every connected player has picked. Each player gets their own three cards and their own free reroll. The screen names whoever is still choosing. Upgrades apply only to the defender who picked them. Enemy count and health scale with the number of players; count does most of the scaling (`quantity_scale_per_extra_player` and `health_scale_per_extra_player` in `match_config.tres`). Solo is unchanged by that scaling.

In a co-op match, Esc or the gear opens the same pause menu, and the host pauses the simulation for everyone. Anyone else sees a banner with that player's name and a Menu button, so they can open their own menu. The fight resumes only when nobody still has the menu open. If the person who paused disconnects, they leave the pause set and the hill starts again. A shop and a level-up are match-wide pauses of their own. The menu can open on top of either one, and it holds both the card pick and the shop's ready countdown. Only the host can change test speed during a match. Clients show the host's 2x badge and run the same snapshot cadence. 2x steps the simulation twice per frame, so the shop countdown and combat both run at double rate. Animation, wisps, coin flights, the reload bar, and screen shake follow that speed. It does not use `Engine.time_scale`, so the level-up pause, the menu pause, and the network timeouts stay on the wall clock. The menu sets the presentation speed to zero, which freezes those flights.

Settings are shared by the title screen and the in-match menu, and they are saved in `user://settings.cfg`: master, music, and SFX volume, fullscreen, VSync, screen shake, damage numbers (off by default), an FPS counter (off by default), Testing (off by default), and test speed. The last name, port, and join address are saved there too. Testing is the loud debug look. Off, which is the default, hides the accuracy cone and the "F2: speed" hint, and draws thin short tracers with a small bright head, a quick fade, a smaller muzzle flash, and smaller impact sparks. Each defender's tracers pick up a little of that defender's coat color. The Tesla chain stays readable and gets thinner and less glowy. On puts back today's cone, tracers, flashes, and the F2 hint. F3 does the same switch from the title screen or a match.

Everyone starts with the pistol. It hits for 24, so a regular zombie still dies in two shots and a heavy takes four. The close rate, stored as `shots_per_second`, is 2.55 shots per second when a target is at the house. At the far spawn the pistol waits about 1.09 seconds between shots (about 0.92 shots per second): that is the old 2.55 × 0.67 interval, plus half a second. The wait eases between those two intervals with a smoothstep on the distance from the muzzle to the target, and anything closer than the house stays at the fast end. The rifle and the SMG still blend a rate scale, not an added wait. Most shots in a wave happen near the house, so the close rate is the one that matters and the far rate is the slow one. The first shot's cone is ±1.50° up close and ±3.40° at the spawn line, and sustained fire adds up to +1.60° (0.72° a shot, recovering at 1.20°/s when you pause). A close magazine still lands. The pistol tips down the hill toward a far target, and, while Testing is on, a cone on the body shows the spread of the next shot: gold and tight when you have paused, orange and wider after a burst. The magazine is 8 rounds and a reload takes 2.3 seconds. The reload bar fills across that whole interval: a click when it starts, a clack when the magazine seats. Reserve ammo does not run out. Quick Trigger is +6% fire rate a stack and multiplies both ends (five stacks is about 3.32 close and 1.20 far). Slick Mag is −10% reload a stack, max 2, on the 2.3s base. Character Reload Speed is still 12% a stack (four stacks cuts 2.3s to about 1.2s). Pistol upgrades stay percent bonuses on this base. Window survivors use this same base pistol and never take those upgrades.

### Coins

The defender whose bullet killed the enemy takes the whole drop. Pierce that kills two enemies pays that shooter twice. Coins are not split. Each player has their own wallet, and a disconnect keeps that wallet on the defender. A regular zombie and a fast skeleton drop 1, a heavy drops 3, and every eight waves adds 1 more to each drop. The coin pops out of the corpse and flies to that player's coin count. On another machine it pops and fades where the body fell. The credit is already in the simulation when the coin starts flying.

### The shop

The shop opens when wave 5, 10, 15, 20, or 25 is cleared. It does not open after wave 30, because that clear is the win. The hill pauses for everyone, the same way a level-up does. Each player buys from their own coins. The next wave starts when every connected player presses Ready, or when the host's countdown (`shop_timeout_seconds`, 45 seconds) runs out. The panel shows who is still shopping. A player who has disconnected does not block Ready, and a reconnect during the shop starts that player unready. The host is the only one who advances the clock, so the timeout is the same on every client.

Each shop visit draws three guns that defender is not holding. The roll happens once, on the match's seeded offer RNG, and co-op players each get their own. With the current guns that pool is the rifle (46), the SMG (46), and the Tesla coil (100, from wave 12), minus whatever is already carried. A defender carries exactly two. An empty slot takes the gun you buy. When both slots are full, Buy or Equip opens one "Replace which gun?" choice for that offer, and Cancel spends nothing. A gun bought once stays owned, so an offer can bring it back for free, and its upgrades stay on that gun. Space, or gamepad Y, swaps the two you are carrying. Upgrades in the shop are per gun: damage, fire rate, magazine, reload, and accuracy, plus one extra pierce on the rifle. Accuracy (four ranks) tightens both cones, cuts bloom and its cap, and speeds recovery. The price of a track is its base price times one more than the stacks already bought. Steady Grip is 14, Match Sights and Tighter Bore are 16. Boards and the gate are shared. Anyone can buy them once, and anyone can repair them. A repair quote is the missing health times that defense's `repair_per_hp`. Half repair heals half of what is missing. The Defenses column also sells a window survivor: one neighbour in an upper window, up to three, at 55, then 70, then 85 coins. Anyone can buy the next empty window. The neighbour uses the base pistol only, stands still, and cannot be hurt. A kill pays the defender who bought that window. It does not charge an ability.

Level-up cards still drop for the whole team. One offer slot is held for a card that names the gun in hand, when that card is not already maxed. The pistol has no card of its own, so its offers stay on the shared pool. Rifle Line adds a pierce. SMG Focus tightens the SMG cone by 1.4° a stack (max 2). It does not change bloom.

### Guns

`shots_per_second` is the close rate. Guns with `range_slowdown` also fall off at range. `far_rate_scale` is the far rate as a fraction of close, and 0 means the shared 0.67. The blend is a smoothstep from the house to the spawn line. A gun can also set `far_interval_penalty`, extra seconds added to the far gap before that blend; the pistol adds 0.5s, so its far gap is about 1.09s. The rifle keeps a rate-scale blend only (far scale 0.85). The SMG leaves `range_slowdown` off, so it stays at 7.50 everywhere. Character fire-rate stacks and the shop's fire-rate track divide the blended interval, so a percentage applies at both ends.

Every shot is offset inside a cone. The half-angle is the close cone at the house, the far cone at the spawn line, plus bloom from the shots still in the burst. Bloom is added after the shot, so the first round is the tight one, and it decays whenever that defender is not firing. Swapping guns clears it. The offset is rolled on a seeded aim RNG inside the simulation, separate from the spawn RNG, and the view only draws the circle. The cone never goes below 0.15°.

| Gun | Close | Far rate | Damage | Mag | Reload | Close cone | Far cone | Bloom |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Pistol | 2.55 | ~0.92 | 24 | 8 | 2.3s | ±1.50° | ±3.40° | +0.72° / shot, cap +1.60°, recover 1.20°/s. Range 1500. Far gap is the 0.67-scale interval plus 0.5s (about 1.09s). The cone is still the miss tax |
| Rifle | 1.40 | ~1.19 | 36 | 5 | 2.35s | ±0.40° | ±1.55° | +0.45° / shot, cap +0.55°, recover 3.00°/s. Pierce 1, range 1700, far scale 0.85. Keeps a shallow slowdown: the far cone still sits inside a body, so rate is the only range tax |
| SMG | 7.50 | 7.50 | 10 | 28 | 1.8s | ±2.15° | ±12.00° | +0.55° / shot, cap +1.70°, recover 2.80°/s. Range 1200. No range slowdown. The cone opens smoothly down the hill, so a magazine by the house still lands and most shots at the spawn miss. Bloom stacks a little on that cone |
| Tesla coil | 2.00 | 2.00 | 52 | 5 | 3.5s | ±1.15° | ±2.60° | +0.40° / shot, cap +1.10°, recover 2.40°/s. Hitscan, chains 2, range 1500. No range slowdown. 100 coins from wave 12. Idle recharge starts after 3.2s |

A regular zombie (44 health) takes two rifle shots. A heavy (84) takes three. Each gun keeps its own magazine, so a swap is not a free reload. Swapping cancels a reload that was in progress on the gun you put away, clears bloom, and holds the next shot for about 0.35 seconds. The rifle and the SMG have their own held sprite, muzzle flash, and shot sound.

### Boards and the gate

Boards are planks over the windows. A neighbour's window is left open, and the neighbour is drawn in front of the other planks, so the helper, the muzzle flash, and the shot stay visible. Empty windows stay fully boarded. They have 140 health and cost 36. Damage hits the boards before the house, and anything left over still reaches the house. They draw intact, cracked, and broken, and a hit throws splinters. The house itself shows four damage stages on the ground-floor windows and the front door: intact above 75% health, then at 75%, 50%, and 25%. The gate is a wrought-iron fence that wraps the house, with the center gate across the front steps. It has 160 health and costs 48. While it is standing, the horde walks up to the fence, including the side wings, and bites it instead of the house. The bite that breaks it does not also hurt the house. Once the gate is down, attackers on the porch steps climb to the front door; flankers still stop on the wall and shoulders. The next bite is aimed at the house. The gate has its own health bar and the same three damage states.

### Spawns

Enemies appear a little below the screen, at the bottom-left, the bottom-right, or the center band. They still only walk up the hill. A flanker eases inward toward a slot in front of the house while climbing, and arrives at that slot as their feet reach the attack line. With the gate down, a climber on the steps keeps that same approach, then walks up to the front door. They do not walk sideways along the roof. The walk cycle is still driven by distance, so the feet stay planted, and the shadow stays under the soles. A defender does not pick a target whose head is still below the screen.

### Adding a gun's tracer

`ShotStyle` in `scripts/view/shot_style.gd` is the flag. `ShotStyle.testing()` is true only while Testing is on. The simulation never reads it.

Put the loud streak in `ProjectileLayer._look()` under that gun's `flash_style` (the projectile's `kind`). Testing on draws that streak, including an optional `trail` length for a faint fan. Testing off runs `ShotStyle.draw_quiet`, which shortens whatever `_look` returned, fades the tail, and tints it with the shooter's coat (`ShotStyle.coat_for`). A pellet volley should use a loud length of 18 or less, or the kind `pellet`, `bat`, or `buck`, so the quiet pass keeps a short dash and the pellets stay separate. Muzzle flashes and impact sparks in `fx_layer.gd`, and the Tesla chain in `tesla_fx.gd`, branch on the same flag. A new muzzle or spark should do that too, and leave the hit test alone.

## Test

```bash
godot --headless --path . --import
godot --headless --path . -s res://tests/smoke_test.gd
godot --headless --path . -s res://tests/net_test.gd
godot --headless --path . -s res://tests/enemy_roster_test.gd
godot --headless --path . -s res://tests/audio_test.gd
godot --headless --path . -s res://tests/house_upgrade_test.gd
```

`smoke_test.gd` plays the real solo simulation, at the 1/60 step, through all 30 waves for seeds 1–8. The buyer takes the Holy Water Flask, throws it when six or more enemies are up, takes the rifle and the SMG, boards, the gate, and the gun upgrade that helps the gun in hand, and it repairs when the house is hurting. It buys flask tiers only while the house is at least half health. The third tier waits for the shop after wave 20. It buys at most one window survivor per shop, and only after the guns and the boards, when the house is between 12% and 20% health. It also checks the ability picker, charge, each cast, a switch that keeps ranks, priority, snapshots, house bites, level-up, reload, the pistol's far interval, range slowdown on the rifle, the SMG's flat rate, cone bloom and recovery, per-gun accuracy ranks, squad spacing, per-defender cards, an inactive defender, the live-enemy cap, the wisp cap, coins, the shop, defenses, window survivors, side spawns, that shot counters stay at or above hits and that personal kills plus survivor kills match the sim kill count, and that 2x wall-clock frames reach the same state as 1x. Every seed should reach at least wave 11, at least six should reach wave 12, at least five should reach wave 20, and 1 to 4 should clear wave 30. It also checks that a banshee phases out of shots and slows every defender's fire, and that a coffin bearer releases exactly three skeletons. It also checks a two-gun loadout: the swap lock, each gun's magazine, and replacing a full slot. It checks that a shop offers three guns, that those offers leave out the guns in hand and differ per player, that Cancel spends nothing, and that a replace lands in the chosen slot. A passing run prints `SMOKE PASS`.

A solo buyer on the current numbers, seeds 1–8. The pistol hits for 24 at 2.55 shots per second up close and about 0.92 far, and a reload takes 2.3 seconds. Waves 1–5 spawn a little slower than the previous pass (intervals 1.48, 1.33, 1.20, 1.12, 1.06) so that slower pistol still reaches the later shops. Every seed buys the rifle after wave 5, then the SMG, boards, the gate, one Tighter Bore rank, and a pistol reload after wave 10. The rifle fills the empty slot, and the SMG replaces the pistol, so the carried pair is the rifle and the SMG. The SMG stays out until four enemies or two heavies are up, and it comes back once two or fewer remain. Its close magazine still lands (100% in the standing-target check) and the same magazine at the spawn lands about 15%. A seed that lives to the wave-15 shop keeps buying that accuracy track when it can. The Tesla coil comes out for five enemies or two heavies once it is carried. A house still above half health also gets Consecrated Brew. The third tier is the wave-20 shop. The buyer buys a window survivor only while the house is between 12% and 20% health. The coil is offered at the wave-15 shop. The buyer takes it when the house is at least 30% and the coins cover the price plus a small reserve. A coffin bearer counts as two heavies for that choice, and two banshees pull the rifle or the coil. Seeds 4 and 6 buy the coil. A cleared run's kill total counts the three skeletons each coffin releases.

| Seed | Result | Wave | House left | Kills | How it ended |
| --- | --- | --- | --- | --- | --- |
| 1 | Won | 30 | 144 / 664 (22%) | 835 / 835 | Shotgun. The finale left the house at 22% |
| 2 | Lost | 25 | 0 / 636 | 549 / 835 | Crossbow. Died on wave 25 |
| 3 | Lost | 28 | 0 / 636 | 691 / 835 | Crossbow. Died on wave 28 |
| 4 | Lost | 28 | 0 / 608 | 682 / 835 | Tesla coil and censer. Died on wave 28 |
| 5 | Lost | 28 | 0 / 636 | 692 / 835 | Blunderbuss. Died on wave 28 |
| 6 | Lost | 24 | 0 / 608 | 497 / 835 | Organ and Tesla coil. Died on wave 24 |
| 7 | Lost | 24 | 0 / 608 | 502 / 835 | Crossbow. Died on wave 24 |
| 8 | Lost | 23 | 0 / 636 | 461 / 835 | Censer. Died on wave 23 |

One of eight clears wave 30 (seed 1). All eight reach wave 20 and wave 12. The smoke log prints each seed's purchases on the same line.

Bites that reached the house, as a share of that damage. Skeletons released by a coffin are counted with the other skeletons. Banshees barely bite. The scream is the threat, not the 4 damage.

| Seed | Regular | Heavy | Skeleton | Banshee | Coffin | Crawler | Brute |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 11% | 23% | 58% | 1% | 3% | 3% | 0% |
| 2 | 13% | 42% | 43% | 0% | 0% | 1% | 0% |
| 3 | 10% | 43% | 39% | 0% | 0% | 0% | 8% |
| 4 | 8% | 54% | 36% | 0% | 0% | 0% | 2% |
| 5 | 14% | 22% | 55% | 0% | 7% | 0% | 2% |
| 6 | 9% | 52% | 30% | 0% | 4% | 0% | 2% |
| 7 | 19% | 15% | 58% | 1% | 0% | 1% | 6% |
| 8 | 29% | 26% | 17% | 1% | 12% | 0% | 15% |

`audio_test.gd` loads `haunted_ambience.ogg` and `boss_theme.ogg` with looping on, including the `AudioStreamOggVorbis.load_from_file` fallback used before Godot writes the import cache. It starts a match, checks that the night bed is playing on the Music bus, that pause and the music slider hold it, that a Grave Colossus crossfades the boss theme in and ducks the ambience, and that a kill, a loss, and a restart fade the theme out, restore the bed, and reuse the same two players. A passing run prints `AUDIO PASS`.

`net_test.gd` runs a host and two clients in one process on localhost. It checks the lobby, ready, match start, synced enemy positions and house HP, the ability picker (one Ready does not start the hill; each player's choice survives the snapshot), a holy prayer cast the host applies, including the house shield amount and remaining duration, an ability upgrade that syncs, a level-up that stays paused until every player picks, a menu pause that freezes every client and clears when that player disconnects, host-only 2x replication, a shop purchase and Ready sync, a loadout swap that keeps the other gun in its slot, the shop timeout, disconnect, reconnect with the same name, a rejected new name, the host leaving, a failed connection message, and that Play Solo actually receives a click. A passing run prints `NET PASS`.

## Tune

| File | What it changes |
| --- | --- |
| `assets/data/enemies/regular_zombie.tres` | Regular zombie health, speed (82), and bite |
| `assets/data/enemies/heavy_zombie.tres` | Heavy zombie (speed 53, 84 health) |
| `assets/data/enemies/fast_skeleton.tres` | Fast skeleton (speed 116) |
| `assets/data/enemies/banshee.tres` | Banshee (36 health, speed 102, floats, phases, scream) |
| `assets/data/enemies/coffin_bearer.tres` | Coffin bearer (118 health, speed 40, releases 3 skeletons) |
| `assets/data/enemies/crawler.tres` | Crawler (28 health, speed 88, height 70, lunges the last stretch) |
| `assets/data/enemies/ghoul.tres` | Ghoul (34 health, speed 100, frenzy after a hit) |
| `assets/data/enemies/troll.tres` | Troll (148 health, speed 26, height 184, regenerates) |
| `assets/data/enemies/grave_brute.tres` | Grave brute (132 health, speed 44, height 150, shovel hits defenses harder) |
| `assets/data/enemies/grave_colossus.tres` | Grave Colossus boss (260 health, speed 24, height 228) |
| `assets/data/weapons/starter_pistol.tres` | Pistol damage, close fire rate, far interval penalty, cones, bloom, magazine size, and reload time |
| `assets/data/weapons/rifle.tres` | Rifle damage, close rate, far falloff, cones, bloom, pierce, magazine, reload, and shop price |
| `assets/data/weapons/smg.tres` | SMG damage, flat fire rate (`range_slowdown` off), cones, bloom, magazine, reload, and shop price |
| `assets/data/weapon_upgrades/*.tres` | Shop tracks for one gun: effect, amount, max stacks, and base price |
| `assets/data/defenses/*.tres` | Boards and the gate: health, price, and repair cost per missing point |
| `assets/data/abilities/*.tres` | The four kill-charged abilities: charge cost, damage, radius, duration |
| `assets/data/ability_upgrades/*.tres` | The three-tier Armory track for each ability |
| `assets/data/upgrades/*.tres` | Per-defender level-up cards: effect, amount per stack, and max stacks |
| `assets/data/progression.tres` | XP required for each level, and the base crit multiplier. The first seven steps are the original curve; later steps keep a defender gaining levels through wave 30 |
| `assets/data/waves/wave_01.tres` … `wave_30.tres` | Who spawns, how many, the pause between spawns, and that wave's health and speed multipliers. `live_cap` and `set_piece` mark the choir and the finale |
| `assets/data/match_config.tres` | House HP, prep countdown, walk lane, how enemy count and health grow with extra players, the cap on enemies alive at once, and the shop timeout |

Waves, enemies, weapons, and upgrades are loaded from their folders in filename order. A new file is picked up without a code change. The `id` field is the key. Each wave's `health_scale` multiplies enemy health before the co-op player-count scale, and `speed_scale` multiplies move speed. Waves 1–20 leave speed at 1. `max_live_enemies` (16) is how many can be on the hill at once; a wave's `live_cap` raises that for a set piece, and the rest of the wave waits in the spawn queue. A coffin that bursts can step past the cap, because the three skeletons appear where it fell. Soul wisps are capped at 24 and merge into an existing wisp when the hill is already full of them. Waves 1–5 stay on the original roster. A crawler joins on wave 6, a ghoul on wave 9, a troll on wave 12, and a grave brute on wave 16. The banshee first shows up on wave 10, one of her, and the coffin bearer on wave 14. Wave 20 is the first Grave Colossus encounter. Wave 25 is the choir. Wave 30 is the finale, and the colossus leads it.

## Screenshots

`docs/screenshots/` has the title screen, settings, the join form, a host lobby with three players, a match with three coat colors on the deck, a level-up that is waiting on the other players, a greyed defender whose player disconnected, a wave 15 fight, a slower-pace fight (`pace_fight.png`), and a walk-cycle strip (`pace_walk_strip.png`). The pause pass adds a 2x mid-wave (`speed_2x.png`), the pause menu (`pause_menu.png`), the in-match settings (`pause_settings.png`), the "Ada paused the game" banner (`pause_banner.png`), and a far-target aim pose (`aim_far.png`). The shop pass adds the armory (`shop.png`, `shop_owned.png`, `armory_offers.png`, `armory_replace_prompt.png`), each gun in hand (`gun_starter_pistol.png`, `gun_rifle.png`, `gun_smg.png`), boards and the gate intact, cracked, and broken, and a flank coming up the hill (`side_spawns.png`). The ability pass adds the picker (`ability_picker.png`, `ability_picker_flask.png`), the meter empty, half full, and ready (`meter_empty.png`, `meter_partial.png`, `meter_ready.png`), each cast (`ability_flask.png`, `ability_salt.png`, `ability_spectral.png`, `ability_prayer.png`), Holy Prayer on the house (`holy_prayer_active.png`, `holy_prayer_hit.png`, `holy_prayer_upgrade.png`), and the Armory ability page (`armory_ability.png`). The accuracy pass adds a tight cone (`reticle_tight.png`), the same cone after a burst (`reticle_bloomed.png`), the Weapons screen on the pistol (`weapons_stats.png`), the SMG upgrade path (`weapons_upgrades.png`), the rifle page (`weapons_rifle.png`), and Steady Grip in the Armory (`shop_accuracy.png`). Window survivors add one neighbour (`survivors_1.png`), all three windows with tracers (`survivors_3.png`), and the Armory card (`shop_survivors.png`). Boards with all three neighbours firing are `boards_survivors.png`, and the same fight with cracked boards is `boards_damaged.png`. The SMG far-spread pass adds the open cone at the bottom of the hill (`smg_far_spread.png`). The Testing switch adds the same busy volley with the cone and loud tracers (`testing_on.png`) and with the quiet tracers (`testing_off.png`), plus the switch in the gear menu (`settings_testing.png`). The thirty-wave pass adds a banshee mid-scream (`banshee.png`), a coffin bearer walking with the coffin bursting into skeletons (`coffin_bearer.png`), the wave 30 horde (`wave30.png`), and the victory stats (`stats_wave30.png`). The new roster adds a size lineup (`new_enemies_lineup.png`), the same enemies on their attack frames (`new_enemies_attack.png`), the second walk frame (`new_enemies_walk.png`), and the Grave Colossus death frame beside a regular zombie and a heavy zombie (`grave_colossus_death.png`). Older solo captures are in the same folder.
