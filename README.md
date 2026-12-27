# HauntedShooter

A 16:9 co-op horde defense on a moonlit hill. One to four defenders walk the railed deck and fire the gun they have equipped. The only manual aim is a click: that monster stays the priority target for about a second. After waves 5, 10, 15, 20, and 25 the hill stops at a shop. Clearing thirty waves wins. If the defended building's shared health reaches zero, the run is lost.

Stage Select on the title screen picks the night. Level 1 is Northgate Mansion, the Victorian haunted house. Level 2 is the Moonlit Cemetery Chapel on Old Crypt Hill. Level 3 is The Weeping Orchard, a cider mill under fruit trees. Level 4 is Clocktower Graveyard, a tall gothic clocktower over a crooked cemetery. Levels 1 and 2 share the same shop cadence. The Chapel night keeps that roster and swaps the Grave Colossus for The Choirless Bishop on waves 20 and 30. The orchard night keeps that shop cadence and finale, with crawlers, Rindwalkers, Banshees, and Coffin Bearers arriving earlier. The clocktower night keeps that shop cadence and Grave Colossus finale, opens with skeletons, brings Ghouls, Banshees, and Coffin Bearers on sooner, adds Lantern Wisps on wave 11 and Gargoyle Brutes on wave 13, and sends more bodies up the side gates. The host picks the stage in a co-op lobby, and that choice is synced to everyone else. New stages are `.tres` files in `assets/data/stages/`.

The main scene is the title screen. From there you can play solo, host a private game, join one, pick a stage, open Night Watch, open Weapons, open the Estate Ledger, change the master volume and fullscreen, or quit. Night Watch holds Endless Survival, the date-seeded Daily and Weekly Challenge cards, achievement badges, and unlockable defender palettes. Weapons lists every gun and every shop rank from the data files, and Back (or the cancel button) returns to the title. Solo never opens a network socket. Co-op is host-authoritative: the host runs the simulation, and clients send inputs and draw snapshots.

## Run

Open this folder in **Godot 4.7** (developed against 4.7.2 stable) and press Play. The project uses the GL Compatibility renderer and a 16:9 viewport (1920×1080, stretched with the aspect kept).

```bash
godot --path .
```

### Solo

Play Solo. Before wave 1, pick one ability and press Ready. Left-click a monster to focus it. Movement and firing are automatic. E, or the west gamepad button, spends a full ability meter. Each defender carries one gun. The pistol starts in hand. Buying or equipping another gun in the Armory replaces it. Esc, or the gear in the corner, opens a pause menu with Resume, Settings, and Main Menu. The hill stays frozen until that menu is closed. A level-up that was already waiting on a card stays waiting, and a shop countdown does not tick while the menu is open. F2 or Tab toggles 1x and 2x test speed, including during a shop. A small 2x badge sits beside the wave counter. While Testing is on, "F2: speed" sits above the XP bar. F3 toggles Testing and flashes "Testing: On" or "Testing: Off". Stage Select and the co-op lobby can raise optional Blood Moon mutators before the run. They stay off unless you turn them on, and the classic night is unchanged. Active mutators show as compact pills on the HUD. Win or loss opens a post-run stats card: stage, wave reached, active mutators, kills, headshots/criticals, Rindwalker chain detonations, Banshees and Coffin Bearers stopped, shots and accuracy, coins earned, and abilities cast, plus each defender's breakdown. Play again and Main menu sit on that screen. Enter, or the gamepad accept button, starts another run while Play again has focus. The post-run card also shows a Score from kills, wave reached, crits, and remaining building HP, multiplied by any Blood Moon score bonus. Personal bests for wave, kills, headshots, Rindwalker chains, coins, abilities, and score are saved in `user://records.cfg`, NEW BEST badges mark a record, and the title screen shows the best wave in small text. Defeat titles use the stage building name, so the Orchard card reads "The mill fell". Each finished night also writes Account XP and Gold to `user://meta_profile.json`. Account Level unlocks guns (Pistol and Rifle at Level 1, then SMG, Shotgun, and the later specialty guns, with The Cursed Chandelier, The Graveyard Phonograph, The Gargoyle Toaster-Cannon, The Cuckoo Clock Cannon, and The Haunted Vacuum at Levels 11–15). The Estate Ledger spends that Gold on permanent ranks: Reinforced Foundations, Powder Reserves, Quick Loader, Estate Tithe, Scholar's Lantern, and Starting Coffers. Click a gun on the Weapon Unlocks strip to open its preview card: icon, name, unlock level, blurb, and the 5-rank path, with Rank 3 and Rank 5 called out on the three wacky guns. Sandbox Mode (Unlock All Guns) sits on that same ledger. It opens every gun in the Armory from the wave-5 shop, including The Cursed Chandelier, The Graveyard Phonograph, and The Gargoyle Toaster-Cannon, and it never writes Account Level, XP, Gold, or permanent ranks. Turn it off and the saved unlocks are unchanged. The post-run card tallies Gold, Account XP, level-ups, and any newly unlocked weapons, and Estate Ledger opens from that card.

### Host a private game

Host Co-op. The lobby shows your LAN addresses and the port (default **24555**, editable). Friends join with `ip:port` and a name. Anyone can mark Ready. Only the host has Start. Up to four players. Each defender gets a coat color and a spot on the same roof, and they stay spread apart instead of stacking.

There is no public matchmaking. People on your network use one of the addresses on the host screen. Over the internet, forward **UDP 24555** (or whichever port you chose) on the host's router, or put everyone on a VPN such as Tailscale or ZeroTier and join the host's VPN address.

### Join

Join Co-op. Enter your name and an address like `192.168.1.20:24555`, then Connect. The fight starts when the host presses Start. If the host returns to the menu, everyone else is sent back with a message. A dropped player's defender stays on the roof, grey and not shooting, until someone rejoins with the same name.

Connection failures and timeouts show on the join screen.

### Shared fight, private upgrades

Kills fill one XP bar for the whole team. Team XP is divided by the enemy-count scale (1 / 1.7 / 2.4 / 3.1), so every team size reaches the same level on the same wave. A kill still credits that XP immediately. The hill then shows the drop: a regular zombie, fast skeleton, or crawler leaves one small pale orb; a ghoul, heavy, banshee, or Rindwalker bursts two or three medium and small orbs; a coffin bearer, brute, troll, or Grave Colossus spills a large radiant cluster. Those orbs scatter, settle, and magnet to the defender. Their values sum to the credited XP, and the bar banks each orb as it lands. The curve has 24 level-ups and never gets cheaper. When anyone levels up, the hill pauses until every connected player has picked. Each player gets a gun-path card for their Focus gun, a tactic or Calling card, and a fundamental stat card. The free reroll changes only the tactic and stat slots. The 5th level-up is a Calling, and the 14th deepens that Calling or adds a second one. Co-op picks time out after 30 seconds and the host takes the first card. Upgrades apply only to the defender who picked them. Enemy count and health scale with the number of players; count does most of the scaling (`quantity_scale_per_extra_player` and `health_scale_per_extra_player` in `match_config.tres`). Solo is unchanged by that scaling. House HP scales from 580 solo to 1,015 at four players.

In a co-op match, Esc or the gear opens the same pause menu, and the host pauses the simulation for everyone. Anyone else sees a banner with that player's name and a Menu button, so they can open their own menu. The fight resumes only when nobody still has the menu open. If the person who paused disconnects, they leave the pause set and the hill starts again. A shop and a level-up are match-wide pauses of their own. The menu can open on top of either one, and it holds both the card pick and the shop's ready countdown. Only the host can change test speed during a match. Clients show the host's 2x badge and run the same snapshot cadence. 2x steps the simulation twice per frame, so the shop countdown and combat both run at double rate. Animation, XP orbs, coin flights, the reload bar, and screen shake follow that speed. It does not use `Engine.time_scale`, so the level-up pause, the menu pause, and the network timeouts stay on the wall clock. The menu sets the presentation speed to zero, which freezes those flights.

Settings are shared by the title screen and the in-match menu, and they are saved in `user://settings.cfg`: master, music, and SFX volume, fullscreen, VSync, screen shake, damage numbers (on by default), an FPS counter (off by default), Testing (off by default), and test speed. The last name, port, and join address are saved there too. Testing is the loud debug look. Off, which is the default, hides the accuracy cone and the "F2: speed" hint, and draws thin short tracers with a small bright head, a quick fade, a smaller muzzle flash, and smaller impact sparks. Each defender's tracers pick up a little of that defender's coat color. The Tesla chain stays readable and gets thinner and less glowy. On puts back today's cone, tracers, flashes, and the F2 hint. F3 does the same switch from the title screen or a match.

A Rank-3 Keystone, and later that path's Masterwork, retints the same shot. The muzzle flash, tracer trail, and hit sparks pick up the path color (sanctified gold, salt silver, arcane violet, and so on), and a short harmonic layers on the gunshot and the hit. The Masterwork look is the brighter, higher-pitched step of that same path. During the inter-wave countdown, and again in the six-second quiet before a boss walks on, a compact strip of special-enemy portraits sits with the wave banner. Regular zombies stay off that strip. The badges come from the next wave's roster on both Northgate Mansion and the Moonlit Cemetery Chapel, so a Rindwalker, or any later enemy id, shows up without a HUD change.

Everyone starts with the pistol. It hits for 24, so a regular zombie takes three shots and a heavy takes five. The close rate, stored as `shots_per_second`, is 2.55 shots per second when a target is at the house. At the far spawn the pistol waits about 1.09 seconds between shots (about 0.92 shots per second): that is the old 2.55 × 0.67 interval, plus half a second. The wait eases between those two intervals with a smoothstep on the distance from the muzzle to the target, and anything closer than the house stays at the fast end. The rifle and the SMG still blend a rate scale, not an added wait. Most shots in a wave happen near the house, so the close rate is the one that matters and the far rate is the slow one. The first shot's cone is ±1.50° up close and ±3.40° at the spawn line, and sustained fire adds up to +1.60° (0.72° a shot, recovering at 1.20°/s when you pause). A close magazine still lands. The pistol tips down the hill toward a far target, and, while Testing is on, a cone on the body shows the spread of the next shot: gold and tight when you have paused, orange and wider after a burst. The magazine is 8 rounds and a reload takes 2.3 seconds. The reload bar fills across that whole interval: a click when it starts, a clack when the magazine seats. Reserve ammo does not run out. Quick Trigger is +6% fire rate a stack and multiplies both ends (five stacks is about 3.32 close and 1.20 far). Slick Mag is −10% reload a stack, max 2, on the 2.3s base. Character Reload Speed is still 12% a stack (four stacks cuts 2.3s to about 1.2s). Pistol upgrades stay percent bonuses on this base. Window survivors use this same base pistol and never take those upgrades.

### Coins

The killer keeps 30% of the drop. The other 70% is split evenly across the team, including the killer. Window-survivor kills are split evenly. Wallets keep hundredths of a coin so a small drop is not lost, and the HUD shows whole coins. A disconnect keeps that wallet on the defender. A regular zombie and a fast skeleton drop 1, a heavy drops 3, and every eight waves adds 1 more to each drop. The coin pops out of the corpse and flies to that player's coin count. On another machine it pops and fades where the body fell. The credit is already in the simulation when the coin starts flying. From wave 26, earned coins also repair the house through the Tithe, up to 100 HP solo.

### The shop

The shop opens when wave 5, 10, 15, 20, or 25 is cleared. It does not open after wave 30, because that clear is the win. The hill pauses for everyone, the same way a level-up does. Each player buys from their own coins. The next wave starts when every connected player presses Ready, or when the host's countdown (`shop_timeout_seconds`, 45 seconds) runs out. The panel shows who is still shopping. A player who has disconnected does not block Ready, and a reconnect during the shop starts that player unready. The host is the only one who advances the clock, so the timeout is the same on every client.

Each shop visit draws three guns that defender is not holding. The roll happens once, on the match's seeded offer RNG, and co-op players each get their own. One offer is always the newest unlocked gun that defender does not own. A defender carries exactly one. Buy or Equip puts that gun in hand and keeps the previous gun owned, so a later shop can switch back for free, and its path ranks stay on that gun. Guns bought at the wave-10 or wave-15 shop include path rank 1. Guns bought at the wave-20 or wave-25 shop include ranks 1 and 2. The buyer picks the path at the counter. Layaway holds one offered gun for the next shop. The wave-5 shop tops any wallet below 50 coins up to 50.

Level-ups teach path ranks. The shop sells guns, ability tiers, Masterworks, House Works, and Potting Shed traps. The Obituaries strip across the top of the shop names the new and dangerous enemies in the next five waves. The counter reads "Levels teach your hands. Coins arm the house." A Masterwork can be forged from the wave-15 shop once that gun's path is complete, one per player per shop. A respec costs 25 coins, returns the gun's ranks as pending picks, and refunds half of any Masterwork. Boards, the gate, foundations, window survivors, the Drill Sergeant, and the Bell Lantern are shared House Works. Anyone can pledge coins. An unfinished pledge is refunded when the shop closes. House Works prices and health scale by 1.5 / 2.0 / 2.5 for 2 / 3 / 4 players. From the wave-15 shop the same House Works page sells The Attic Contraption: the team funds one of Falling Chandelier, Greenhouse, or Moon Mirror for 120 coins solo, scaled like the other shared works, and keeps that machine for the rest of the run. From the wave-10 shop The Devil's Bargain sits above Ready. The table votes to accept one curse for the next five waves, or skips for free. Extra Elite skips a wave that already leads with a boss. Surviving pays every defender an equal share of about 15% of that stretch's coins; after the wave-25 shop the same share repairs the house. Repairs stay cheap: missing health times that defense's `repair_per_hp`. Masonry restores 60 house HP, twice per shop. A survivor kill is split across the team and does not charge an ability.

### Guns

`shots_per_second` is the close rate. Guns with `range_slowdown` also fall off at range. `far_rate_scale` is the far rate as a fraction of close, and 0 means the shared 0.67. The blend is a smoothstep from the house to the spawn line. A gun can also set `far_interval_penalty`, extra seconds added to the far gap before that blend; the pistol adds 0.5s, so its far gap is about 1.09s. The rifle keeps a rate-scale blend only (far scale 0.85). The SMG leaves `range_slowdown` off, so it stays at 7.50 everywhere. Character fire-rate stacks and the shop's fire-rate track divide the blended interval, so a percentage applies at both ends.

Every shot is offset inside a cone. The half-angle is the close cone at the house, the far cone at the spawn line, plus bloom from the shots still in the burst. Bloom is added after the shot, so the first round is the tight one, and it decays whenever that defender is not firing. Swapping guns clears it. The offset is rolled on a seeded aim RNG inside the simulation, separate from the spawn RNG, and the view only draws the circle. The cone never goes below 0.15°.

| Gun | Close | Far rate | Damage | Mag | Reload | Close cone | Far cone | Bloom |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Pistol | 2.55 | ~0.92 | 24 | 8 | 2.3s | ±1.50° | ±3.40° | +0.72° / shot, cap +1.60°, recover 1.20°/s. Range 1500. Far gap is the 0.67-scale interval plus 0.5s (about 1.09s). The cone is still the miss tax |
| Rifle | 1.40 | ~1.19 | 36 | 5 | 2.35s | ±0.40° | ±1.55° | +0.45° / shot, cap +0.55°, recover 3.00°/s. Pierce 1, range 1700, far scale 0.85. Keeps a shallow slowdown: the far cone still sits inside a body, so rate is the only range tax |
| SMG | 7.50 | 7.50 | 10 | 28 | 1.8s | ±2.15° | ±12.00° | +0.55° / shot, cap +1.70°, recover 2.80°/s. Range 1200. No range slowdown. The cone opens smoothly down the hill, so a magazine by the house still lands and most shots at the spawn miss. Bloom stacks a little on that cone |
| Tesla coil | 2.00 | 2.00 | 52 | 5 | 3.5s | ±1.15° | ±2.60° | +0.40° / shot, cap +1.10°, recover 2.40°/s. Hitscan, chains 2, range 1500. No range slowdown. 100 coins from wave 12. Idle recharge starts after 3.2s |
| Cursed Chandelier | 0.85 | 0.85 | 18 | 4 | 1.9s | ±1.40° | ±2.20° | Wax-Drop Mortar. Lobs a wax orb that puddles and slows. 85 coins from wave 16. Five-rank Hot Tallow path. |
| Graveyard Phonograph | 1.10 | 1.10 | 14 | 6 | 2.0s | ±1.40° | ±2.20° | Brass Vinyl-Slinger. Spinning record ricochets to the next body. 90 coins from wave 17. Five-rank Vinyl path. |
| Gargoyle Toaster-Cannon | 0.95 | 0.95 | 16 | 4 | 1.9s | ±1.40° | ±2.20° | Hearth-Iron Blundertoaster. Sticky toast-slug DING-pops after 0.6s. 95 coins from wave 18. Five-rank Hearth path. |
| Cuckoo Clock Cannon | 0.92 | 0.92 | 12 | 5 | 2.1s | ±1.40° | ±2.20° | Spits winding brass gears that bounce, then chimes a stagger. 100 coins from wave 19. Five-rank Clockwork path. |
| Haunted Vacuum | 1.05 | 1.05 | 11 | 6 | 2.0s | ±1.40° | ±2.20° | Poltergeist blower that sucks a cone inward, then spits the pack back. 105 coins from wave 20. Five-rank Draft path. |

A regular zombie (54 health) takes two rifle shots. A heavy (105) takes three. Each owned gun keeps its own magazine, so switching in the shop is not a free reload. The rifle and the SMG have their own held sprite, muzzle flash, and shot sound.

### Boards and the gate

Boards are planks over the windows. A neighbour's window is left open, and the neighbour is drawn in front of the other planks, so the helper, the muzzle flash, and the shot stay visible. Empty windows stay fully boarded. They have 140 health and cost 36. Damage hits the boards before the house, and anything left over still reaches the house. They draw intact, cracked, and broken, and a hit throws splinters. The house itself shows four damage stages on the ground-floor windows and the front door: intact above 75% health, then at 75%, 50%, and 25%. The rooftop balcony, shutters, chimney, and facade pick up the same tiers: a clean roof while the house is healthy, then chipped rails and cracked shutters, then splinters, boards, dust, and sparks, then urgent cracks, chimney smoke, and a warm warning glow. A repair between waves, or from Masonry, Tithe, or a held prayer, pops a short hammer-dust sparkle and eases the facade back to the healthier tier. Blood Moon mutators, and the wave 20, 25, and 30 climaxes, tint the moon crimson-amber, roll thin yard mist, and throw occasional comic lightning that stays brief and readable. The gate is a wrought-iron fence that wraps the house, with the center gate across the front steps. It has 160 health and costs 48. While it is standing, the horde walks up to the fence, including the side wings, and bites it instead of the house. The bite that breaks it does not also hurt the house. Once the gate is down, attackers on the porch steps climb to the front door; flankers still stop on the wall and shoulders. The next bite is aimed at the house. The gate has its own health bar and the same three damage states.

### Spawns

Enemies appear a little below the screen, at the bottom-left, the bottom-right, or the center band. They arrive in squads of three or four, with a short gap inside the squad and a longer pause after it, and the wave's average spawn interval stays the same. A Grave Colossus waits six seconds after the rest of its wave before it walks on. They still only walk up the hill. A flanker eases inward toward a slot in front of the house while climbing, and arrives at that slot as their feet reach the attack line. With the gate down, a climber on the steps keeps that same approach, then walks up to the front door. They do not walk sideways along the roof. The walk cycle is still driven by distance, so the feet stay planted, and the shadow stays under the soles. A defender does not pick a target whose head is still below the screen.

### Adding a gun's tracer

`ShotStyle` in `scripts/view/shot_style.gd` is the flag. `ShotStyle.testing()` is true only while Testing is on. The simulation never reads it.

Put the loud streak in `ProjectileLayer._look()` under that gun's `flash_style` (the projectile's `kind`). Testing on draws that streak, including an optional `trail` length for a faint fan. Testing off runs `ShotStyle.draw_quiet`, which shortens whatever `_look` returned, fades the tail, and tints it with the shooter's coat (`ShotStyle.coat_for`). A pellet volley should use a loud length of 18 or less, or the kind `pellet`, `bat`, or `buck`, so the quiet pass keeps a short dash and the pellets stay separate. Muzzle flashes and impact sparks in `fx_layer.gd`, and the Tesla chain in `tesla_fx.gd`, branch on the same flag. A new muzzle or spark should do that too, and leave the hit test alone.

## Test

```bash
godot --headless --path . --import
godot --headless --path . -s res://tests/smoke_test.gd
godot --headless --path . -s res://tests/net_test.gd
godot --headless --path . -s res://tests/enemy_roster_test.gd
godot --headless --path . -s res://tests/test_rules.gd
godot --headless --path . -s res://tests/specialization_test.gd
godot --headless --path . -s res://tests/audio_test.gd
godot --headless --path . -s res://tests/house_upgrade_test.gd
godot --headless --path . -s res://tests/survivor_test.gd
godot --headless --path . -s res://tests/goth_rig_test.gd
godot --headless --path . -s res://tests/hold_test.gd
godot --headless --path . -s res://tests/night_sky_test.gd
godot --headless --path . -s res://tests/rindwalker_test.gd
godot --headless --path . -s res://tests/stage_test.gd
godot --headless --path . -s res://tests/build_look_test.gd
godot --headless --path . -s res://tests/disruption_test.gd
godot --headless --path . -s res://tests/shop_additions_test.gd
godot --headless --path . -s res://tests/ability_upgrade_test.gd
godot --headless --path . -s res://tests/blood_moon_test.gd
godot --headless --path . -s res://tests/blood_moon_fx_test.gd
godot --headless --path . -s res://tests/xp_orb_test.gd
godot --headless --path . -s res://tests/new_defenders_test.gd
godot --headless --path . -s res://tests/agnes_rig_test.gd
godot --headless --path . -s res://tests/defenders_rig_test.gd
godot --headless --path . -s res://tests/choirless_bishop_test.gd
godot --headless --path . -s res://tests/single_gun_test.gd
godot --headless --path . -s res://tests/meta_progression_test.gd
godot --headless --path . -s res://tests/wacky_weapons_test.gd
godot --headless --path . -s res://tests/wacky_ui_sandbox_test.gd
godot --headless --path . -s res://tests/main_menu_layout_test.gd
godot --headless --path . -s res://tests/weapon_feel_gallery_test.gd
godot --headless --path . -s res://tests/coop_balance_playtest.gd
godot --headless --path . -s res://tests/progression_test.gd
godot --headless --path . -s res://tests/clocktower_stage_test.gd
godot --headless --path . -s res://tests/yard_traps_test.gd
godot --headless --path . -s res://tests/hud_popups_test.gd
```

`smoke_test.gd` plays the real solo simulation, at the 1/60 step, through all 30 waves for seeds 1–8. The buyer takes the Holy Water Flask, throws it when eight or more enemies are up, takes the rifle, and later shops can replace that one gun. Odd seeds take a featured specialty. Even seeds can take a horde gun or the coil from the wave-15 shop. The buyer still buys boards, the gate, flask tiers, and window survivors. The wave-25 shop can spend leftover coins on masonry when the house is still under 42%. It also checks the ability picker, charge, each cast, a switch that keeps ranks and refunds half the old tiers, priority, snapshots, house bites, level-up, reload, the pistol's far interval, range slowdown on the rifle, the SMG's flat rate, cone bloom and recovery, squad spacing, per-defender cards, an inactive defender, the live-enemy cap, the wisp cap, coins, the shop, defenses, window survivors, side spawns, that shot counters stay at or above hits and that personal kills plus survivor kills match the sim kill count, and that 2x wall-clock frames reach the same state as 1x. Every seed should reach at least wave 11, at least six should reach wave 12, every seed should reach wave 20, and 3 to 4 should clear wave 30. `test_rules.gd` checks the XP curve, co-op XP normalization, the 30/70 coin split, card slots, path gates, Masterworks, and enemy scaling. A passing run prints `RULES PASS`. The smoke suite also checks that a banshee phases out of shots and slows every defender's fire, and that a coffin bearer killed downrange shatters without spilling. It also checks a single-gun loadout: swap commands stay refused, buying replaces the gun in hand, and owned guns can be equipped again in the shop. It checks that a shop offers three guns, that those offers leave out the gun in hand and differ per player, and that a buy replaces the gun in hand. A passing run prints `SMOKE PASS`. `rindwalker_test.gd` checks the rind and body split, the 15% shelter, the 6-second Lit burst, the co-op and gun-swap bonus, the burned-out state, the shield-drop event, the Lit escalation hooks, combo and chain callouts, and the procedural rind audio streams. A passing run prints `RINDWALKER PASS`. `disruption_test.gd` checks the banshee shriek telegraph, the non-stacking haste, the porch-light dim, and the coffin gate spill against an early kill. A passing run prints `DISRUPTION PASS`. `shop_additions_test.gd` checks Potting Shed trap purchases, placement, cooldowns, snare/salt/scarecrow/gourd triggers, the co-op Carved bonus, Rindwalker gourd pops, Salt Jar Lit-burst amplification, Obituaries previews on Northgate, Chapel, and Orchard (including the wave-6 Ghoul NEW chip), stage hills, and trap snapshots. It also checks The Attic Contraption lock, pledge, refund, Falling Chandelier, Greenhouse, Moon Mirror, and snapshots, plus The Devil's Bargain vote, Short Marks, Extra Elite, coin payout, wave-25 house repairs, loss with no payout, and snapshots, with Potting Shed and Obituaries still intact. A passing run prints `SHOP ADDITIONS PASS`. `ability_upgrade_test.gd` checks the Consecrated flask puddle, Holy Prayer knockback, cleanse, and stagger, Salt Line banshee snag and Lit Rindwalker amplification, and Spectral Rounds kill extension and rind punch-through. A passing run prints `ABILITY UPGRADE PASS`.

A solo buyer on the current numbers, seeds 1–8, with `enemy_blend` at 0.30. The pistol hits for 24 at 2.55 shots per second up close and about 0.92 far, and a reload takes 2.3 seconds. Every seed buys the rifle after wave 5. Odd seeds then replace that one gun with a featured specialty. Even seeds keep the rifle until the wave-15 shop, then can take a horde gun or the coil. Boards, the gate, flask tiers, and window survivors come from the same shops. A cleared run's kill total counts any crawler or skeleton a coffin spills at the gate. A coffin killed downrange adds none.

| Seed | Result | Wave | House left | Kills | How it ended |
| --- | --- | --- | --- | --- | --- |
| 1 | Lost | 22 | 0 / 580 | 305 / 320 | Shotgun. Died on wave 22 |
| 2 | Lost | 20 | 0 / 580 | 264 / 274 | Censer. Died on wave 20 |
| 3 | Won | 30 | 377 / 580 (65%) | 615 / 615 | Crossbow. The finale left the house at 65% |
| 4 | Won | 30 | 197 / 580 (34%) | 619 / 619 | Tesla coil. The finale left the house at 34% |
| 5 | Won | 30 | 264 / 580 (45%) | 609 / 609 | Blunderbuss. The finale left the house at 45% |
| 6 | Lost | 23 | 0 / 580 | 330 / 342 | Tesla coil after the pumpkin. Died on wave 23 |
| 7 | Won | 30 | 515 / 580 (89%) | 611 / 611 | Crossbow. The finale left the house at 89% |
| 8 | Lost | 20 | 0 / 580 | 266 / 276 | Censer. Died on wave 20 |

Four of eight clear wave 30 (seeds 3, 4, 5, and 7). All eight reach wave 20 and wave 12. The smoke log prints each seed's purchases on the same line.

Bites that reached the house, as a share of that damage. Coffin spills are counted with the crawlers and skeletons they become. Banshees barely bite. The shriek and the close scream are the threat, not the 4 damage.

| Seed | Regular | Heavy | Skeleton | Banshee | Coffin | Crawler | Ghoul | Troll | Brute | Colossus | Rindwalker | Wisp | Gargoyle |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 0% | 36% | 19% | 1% | 5% | 14% | 0% | 0% | 5% | 0% | 12% | 0% | 8% |
| 2 | 7% | 35% | 25% | 0% | 3% | 6% | 0% | 0% | 12% | 0% | 0% | 0% | 13% |
| 3 | 6% | 20% | 38% | 1% | 4% | 6% | 9% | 0% | 0% | 0% | 3% | 0% | 14% |
| 4 | 0% | 34% | 32% | 1% | 5% | 10% | 3% | 0% | 2% | 0% | 0% | 0% | 13% |
| 5 | 16% | 14% | 21% | 0% | 0% | 20% | 0% | 0% | 21% | 0% | 0% | 8% | 0% |
| 6 | 11% | 10% | 34% | 0% | 3% | 2% | 20% | 0% | 2% | 0% | 8% | 2% | 8% |
| 7 | 5% | 20% | 17% | 0% | 9% | 11% | 0% | 0% | 0% | 0% | 0% | 0% | 37% |
| 8 | 7% | 16% | 32% | 0% | 5% | 4% | 0% | 0% | 10% | 0% | 0% | 0% | 26% |

`audio_test.gd` loads the looping stage ambience beds and `boss_theme.ogg`, including the `AudioStreamOggVorbis.load_from_file` fallback used before Godot writes the import cache. It checks the original five-bus layout plus the `Guns`, `Impacts`, and `Reloads` sub-buses, the 28-voice priority pool, round-robin recorded gun variations, material hit routing, the `tesla` cue, a 1–4 kHz gunshot crack / crest / peak check, per-event cooldowns, the ascending XP pentatonic combo on tiered orb pickups, stage ambience selection, and timer-free ducking. It starts a match, checks that the night bed is playing on the Ambience bus, that pause and the music slider hold it, that a Grave Colossus crossfades the boss theme in and ducks the ambience, and that a kill, a loss, and a restart fade the theme out, restore the bed, and reuse the same two players. A passing run prints `AUDIO PASS`. Rebuild synthesized beds with `python3 tools/generate_audio_assets.py`. Rebuild recorded combat cues from the CC0 sources listed in `assets/audio/CREDITS_CC0.md` with `python3 tools/import_cc0_combat_audio.py`.

`house_upgrade_test.gd` checks the four house damage stages, porch-step climbing to the door, flankers stopping on the wall, and the wrought-iron fence holding both the center gate and the side wings. A passing run prints `HOUSE UPGRADE PASS`.

`stage_test.gd` loads the stage resources, checks that the default night is still Northgate Mansion, switches the view to the Moonlit Cemetery Chapel, The Weeping Orchard, and Clocktower Graveyard, runs short Level 2, Level 3, and Level 4 simulations, checks the orchard shop-cycle moon glide, opens Stage Select with all four cards, and confirms the host lobby can change stages. A passing run prints `STAGE PASS`.

`clocktower_stage_test.gd` loads Clocktower Graveyard, checks the moss path, flank spawn lanes, clocktower sprite, Lantern Wisps on wave 11, Gargoyle Brutes on wave 13, Grave Colossus waves 20 and 30, a short solo night, and 2-player and 3-player starts. A passing run prints `CLOCKTOWER PASS`.

`yard_traps_test.gd` checks the new Potting Shed traps: wave unlocks, pack rank-ups, Briar Snare elite roots and snap cooldown, Pumpkin Keg shoot-to-burst, Holy Water Sprinkler lane slow and chip with pulse cooldown, Tesla Fence Post arcs, chains, and arc cooldown. A passing run prints `YARD TRAPS PASS`.

`build_look_test.gd` checks that a Rank-3 Keystone and a Masterwork resolve distinct combat looks, that path colors stay separate, and that the pre-wave badge strip is built from the wave roster on both stages, including the Rindwalker and a future enemy id. A passing run prints `BUILD LOOK PASS`.

`blood_moon_test.gd` checks that mutators stay off by default, that each Blood Moon mutator changes the promised risk and reward, that Restless Dead reads Orchard debut waves, that post-run stats count headshots, Rindwalker chains, special stops, coins, ability casts, and Score, and that personal bests including best score save and reload from `user://`. A passing run prints `BLOOD MOON PASS`.

`blood_moon_fx_test.gd` checks that Blood Moon mutators and the wave 20 / 25 / 30 climaxes arm the crimson sky, that the atmosphere eases in without snapping the shop-cycle moon glide, and that House HP scar tiers ease in, then restore with a repair sparkle. A passing run prints `BLOOD MOON FX PASS`.

`xp_orb_test.gd` checks that small mobs drop one small orb, that medium and elite kills split into bigger clusters whose values sum to the credited XP, that collecting those orbs banks the same total, and that a kill still opens a level-up and survives a snapshot. A passing run prints `XP ORB PASS`.

`choirless_bishop_test.gd` checks The Choirless Bishop on the Chapel night: spawn, Choir Aura, Organ Chord telegraph and shootable brass notes, Choir Summon, Phase 2 exposed core, Crescendo Volley, Shattered Toll, Belfry Toll stun, Holy Water aura strip, Grave Briar pins, Spectral core bonus, the 2/4/8 XP fountain, 85-110 coins, and snapshot sync. A passing run prints `CHOIRLESS BISHOP PASS`.

`single_gun_test.gd` checks that a defender carries one gun, that mid-wave swap commands stay refused, that a shop buy replaces the gun in hand, and that owned guns can be equipped again. A passing run prints `SINGLE GUN PASS`.

`meta_progression_test.gd` checks Account XP and weapon-unlock milestones, including The Cursed Chandelier, The Graveyard Phonograph, and The Gargoyle Toaster-Cannon at Levels 11–13, run-end Gold, buying permanent ranks, insufficient-gold and max-rank rejection, save/reload from a scratch path, corrupt-file recovery, and that those ranks change House HP, damage, reload, starting coins, and XP/coin multipliers in the simulation. Isolated sims still leave every gun available. A passing run prints `META PROGRESSION PASS`.

`wacky_weapons_test.gd` checks the Cursed Chandelier, Graveyard Phonograph, and Gargoyle Toaster-Cannon Rank 0–5 slow-ramp curves, wax puddles and Grand Ballroom Drop, vinyl ricochets and Haunted LP Finale, toast DING-pops and Burnt Offering, mid-flight snapshots, a single-gun shop swap, and a multi-wave stress fight. A passing run prints `WACKY WEAPONS PASS`.

`wacky_ui_sandbox_test.gd` checks custom Armory icons for those three guns, Estate Ledger weapon-preview selection, and Sandbox Mode (Unlock All Guns): every gun is shop-available at the wave-5 counter while it is on, and `user://meta_profile.json` keeps the real Account Level, XP, Gold, and ranks when it is turned off. A passing run prints `WACKY UI SANDBOX PASS`.

`weapon_feel_gallery_test.gd` checks The Cuckoo Clock Cannon and The Haunted Vacuum in the catalog, pooled muzzle flashes and shell casings, and that the Firing Gallery scene loads, swaps guns, and fires. A passing run prints `WEAPON FEEL GALLERY PASS`. F4 from the title or a match opens that gallery.

`agnes_rig_test.gd` checks that Sister Agnes uses the modular IK rig for every catalog gun, faces and aims from the target, scrubs distinct shoot and reload clips, publishes a muzzle anchor, and leaves the goth girl's rifle on its hold sheet. A passing run prints `AGNES_RIG_TEST_OK`.

`defenders_rig_test.gd` checks that Barnaby Wick uses the same modular IK rig for every catalog gun, that Goth Girl, Sister Agnes, and Barnaby keep shoulder sockets planted, that Agnes and Barnaby elbows hang downward through aim and reload, that Barnaby's walk keeps those sockets and wrists on the gun while the weapon bobs with the stride, that his recoil kicks and recovers, and that each reload clip spawns a falling mag, shell, brass, or thematic spent prop. A passing run prints `DEFENDERS_RIG_TEST_OK`.

`coop_balance_playtest.gd` runs multi-seed 30-wave nights for 1, 2, and 3 players on Northgate, Orchard, Chapel, and Clocktower Graveyard. It exercises the one-gun loadout, Attic Contraption pledges, Devil's Bargain votes, Choirless Bishop waves 20 and 30, meta Gold/Account XP, wacky-gun Rank 0–5 DPS, and 2p/3p snapshot lockstep. A passing run prints `COOP BALANCE PLAYTEST PASS`.

`progression_test.gd` checks Endless wave scaling and the local leaderboard, deterministic Daily and Weekly seeds, achievement unlock triggers, and defender palette shader application. A passing run prints `PROGRESSION PASS`.

`hud_popups_test.gd` checks the comic in-match HUD plates stay in the corners at 1280×720 and 1920×1080 without covering the rooftop defender, that low house HP and reload arm pulse feedback, that damage numbers and CRIT! popups recycle a fixed label pool, and that Double Kill / Spree / Rampage / Exorcist / Unstoppable! banners appear and expire. A passing run prints `HUD POPUPS PASS`.

`net_test.gd` runs a host and two clients in one process on localhost. It checks the lobby, ready, match start, synced enemy positions and house HP, the ability picker (one Ready does not start the hill; each player's choice survives the snapshot), a holy prayer cast the host applies, including the house shield amount and remaining duration, an ability upgrade that syncs, a level-up that stays paused until every player picks, a menu pause that freezes every client and clears when that player disconnects, host-only 2x replication, a shop purchase and Ready sync, a refused mid-wave swap that leaves the single gun in hand, the shop timeout, disconnect, reconnect with the same name, a rejected new name, the host leaving, a failed connection message, and that Play Solo actually receives a click. A passing run prints `NET PASS`.

## Tune

| File | What it changes |
| --- | --- |
| `assets/data/enemies/regular_zombie.tres` | Regular zombie health, speed (64), and bite |
| `assets/data/enemies/heavy_zombie.tres` | Heavy zombie (speed 45, 105 health) |
| `assets/data/enemies/fast_skeleton.tres` | Fast skeleton (37 health, speed 88) |
| `assets/data/enemies/banshee.tres` | Banshee (44 health, speed 78, floats, phases, scream, backline shriek) |
| `assets/data/enemies/coffin_bearer.tres` | Coffin bearer (155 health, speed 35, gate spill of 2 fragile bodies) |
| `assets/data/enemies/crawler.tres` | Crawler (34 health, speed 68, height 70, lunges the last stretch) |
| `assets/data/enemies/ghoul.tres` | Ghoul (42 health, speed 76, frenzy after a hit) |
| `assets/data/enemies/troll.tres` | Troll (195 health, speed 24, height 184, regenerates) |
| `assets/data/enemies/grave_brute.tres` | Grave brute (175 health, speed 38, height 150, shovel hits defenses harder) |
| `assets/data/enemies/grave_colossus.tres` | Grave Colossus boss (700 health, speed 22) |
| `assets/data/enemies/choirless_bishop.tres` | Chapel boss, The Choirless Bishop (680 health, speed 18, height 324, hover, choir aura, brass notes) |
| `assets/data/enemies/rindwalker.tres` | Rindwalker (80 rind + 70 body, speed 40, shelter and Lit burst) |
| `assets/data/enemies/lantern_wisp.tres` | Lantern Wisp (36 health, speed 76, floats, darts, lantern haste buff) |
| `assets/data/enemies/gargoyle_brute.tres` | Gargoyle Brute (186 health, speed 40, frontal plate 0.46) |
| `assets/data/weapons/starter_pistol.tres` | Pistol damage, close fire rate, far interval penalty, cones, bloom, magazine size, and reload time |
| `assets/data/weapons/rifle.tres` | Rifle damage, close rate, far falloff, cones, bloom, pierce, magazine, reload, and shop price |
| `assets/data/weapons/smg.tres` | SMG damage, flat fire rate (`range_slowdown` off), cones, bloom, magazine, reload, and shop price |
| `assets/data/weapon_upgrades/*.tres` | Shop tracks for one gun: effect, amount, max stacks, and base price |
| `assets/data/defenses/*.tres` | Boards and the gate: health, price, and repair cost per missing point |
| `assets/data/abilities/*.tres` | The four kill-charged abilities: charge cost, damage, radius, duration |
| `assets/data/ability_upgrades/*.tres` | The three-tier Armory track for each ability |
| `assets/data/upgrades/*.tres` | Per-defender level-up cards: effect, amount per stack, and max stacks |
| `assets/data/progression.tres` | Base crit multiplier. Level costs come from the 24-step curve in `scripts/sim/run_rules.gd` |
| `assets/data/waves/wave_01.tres` … `wave_30.tres` | Who spawns, how many, the pause between spawns, and that wave's health and speed multipliers. `xp_mult` and `coin_mult` keep each wave's payout near the old total. `live_cap` and `set_piece` mark the choir and the finale |
| `assets/data/match_config.tres` | House HP, prep countdown, walk lane, how enemy count and health grow with extra players, the cap on enemies alive at once, the shop timeout, and `enemy_blend` |
| `assets/data/stages/stage_01_northgate.tres` | Level 1: Northgate Mansion. Structure art, hill palette, sky, roof, and flavor |
| `assets/data/stages/stage_02_cemetery.tres` | Level 2: Moonlit Cemetery Chapel. Chapel art, cobble path, cemetery props, flavor, and Chapel wave tables |
| `assets/data/waves_cemetery/wave_01.tres` … `wave_30.tres` | Chapel night: same cadence as Northgate, with The Choirless Bishop on waves 20 and 30 |
| `assets/data/stages/stage_03_orchard.tres` | Level 3: The Weeping Orchard. Mill art, leaf track, orchard props, and its own 30-wave tables |
| `assets/data/waves_orchard/wave_01.tres` … `wave_30.tres` | Orchard night: earlier crawlers, Rindwalkers, Banshees, and Coffin Bearers, same shops and finale |
| `assets/data/stages/stage_04_clocktower.tres` | Level 4: Clocktower Graveyard. Clocktower art, moss path, graveyard props, flank lanes, and its own 30-wave tables |
| `assets/data/waves_clocktower/wave_01.tres` … `wave_30.tres` | Clocktower night: earlier skeletons, Ghouls, Banshees, and Coffin Bearers, Lantern Wisps from wave 11, Gargoyle Brutes from wave 13, same shops and Grave Colossus finale |

Waves, enemies, weapons, and upgrades are loaded from their folders in filename order. A new file is picked up without a code change. The `id` field is the key. Spawned health comes from `HEALTH_SCALE` in `scripts/sim/run_rules.gd`: 1.00 through wave 11, 1.20 at wave 20, 1.32 on the wave-25 choir, and 1.54 at wave 30, holding flat on the wave after each shop. `enemy_blend` no longer raises base health; it only adds elite health and late bonus armor. Each wave's `speed_scale` multiplies move speed. Waves 1–20 leave speed at 1, then it climbs by 0.01 a wave to 1.10 at wave 30. `max_live_enemies` (16) is how many can be on the hill at once; a wave's `live_cap` overrides that, and the rest of the wave waits in the spawn queue. Waves 25–27 hold 15, waves 28–29 hold 17, and wave 30 holds 13. A coffin that spills at the gate can step past the cap, because the two fragile bodies appear where it opened. XP orbs are capped at 48 and merge into an existing orb when the hill is already full of them. Wave 1 is regulars only. A skeleton joins on wave 2, one heavy on wave 3, a crawler on wave 6, a Rindwalker on wave 8, a ghoul on wave 10, a Lantern Wisp on wave 11, a banshee on wave 12, a Gargoyle Brute on wave 13, a troll on wave 14, a coffin bearer on wave 16, and a grave brute on wave 18. Each of those first appearances leads the wave. The Lantern Wisp darts across the hill and lantern-buffs nearby climbers, so it is a priority kill. The Gargoyle Brute wears a frontal iron plate that crits and heavy guns punch through. Wave 20 is the first Grave Colossus encounter and leaves the Rindwalker out. Wave 21 leaves the brute out. Wave 25 is the choir: three banshees lead it. Wave 30 is the finale, 50 bodies, spawn interval 0.26, and the colossus leads it. The troll and the grave brute sit that wave out. Hits flash white or amber, shove the body down the hill, and a kill bursts type-specific comic gibs. Choirless Bishop chords and Rindwalker bites show ground rings and wind-up glows before they land.

## Screenshots

`docs/screenshots/` has the title screen, settings, the join form, a host lobby with three players, a match with three coat colors on the deck, the comic HUD with damage numbers, a CRIT! popup, and a kill-streak banner (`hud_and_popups_qa.png`), a level-up that is waiting on the other players, a greyed defender whose player disconnected, a wave 15 fight, a slower-pace fight (`pace_fight.png`), and a walk-cycle strip (`pace_walk_strip.png`). The pause pass adds a 2x mid-wave (`speed_2x.png`), the pause menu (`pause_menu.png`), the in-match settings (`pause_settings.png`), the "Ada paused the game" banner (`pause_banner.png`), and a far-target aim pose (`aim_far.png`). The shop pass adds the armory (`shop.png`, `shop_owned.png`, `armory_offers.png`, `armory_replace_prompt.png`), each gun in hand (`gun_starter_pistol.png`, `gun_rifle.png`, `gun_smg.png`), boards and the gate intact, cracked, and broken, and a flank coming up the hill (`side_spawns.png`). The ability pass adds the picker (`ability_picker.png`, `ability_picker_flask.png`), the meter empty, half full, and ready (`meter_empty.png`, `meter_partial.png`, `meter_ready.png`), each cast (`ability_flask.png`, `ability_salt.png`, `ability_spectral.png`, `ability_prayer.png`), Holy Prayer on the house (`holy_prayer_active.png`, `holy_prayer_hit.png`, `holy_prayer_upgrade.png`), and the Armory ability page (`armory_ability.png`). The accuracy pass adds a tight cone (`reticle_tight.png`), the same cone after a burst (`reticle_bloomed.png`), the Weapons screen on the pistol (`weapons_stats.png`), the SMG upgrade path (`weapons_upgrades.png`), the rifle page (`weapons_rifle.png`), and Steady Grip in the Armory (`shop_accuracy.png`). Window survivors add one neighbour (`survivors_1.png`), all three windows with tracers (`survivors_3.png`), and the Armory card (`shop_survivors.png`). Boards with all three neighbours firing are `boards_survivors.png`, and the same fight with cracked boards is `boards_damaged.png`. The SMG far-spread pass adds the open cone at the bottom of the hill (`smg_far_spread.png`). The Testing switch adds the same busy volley with the cone and loud tracers (`testing_on.png`) and with the quiet tracers (`testing_off.png`), plus the switch in the gear menu (`settings_testing.png`). The thirty-wave pass adds a banshee mid-scream (`banshee.png`), a coffin bearer walking with the coffin bursting into skeletons (`coffin_bearer.png`), the wave 30 horde (`wave30.png`), and the victory stats (`stats_wave30.png`). Blood Moon mutators add the stage-select picker (`blood_moon_stage_select.png`), the host lobby picker (`blood_moon_lobby.png`), and the post-run stats card (`post_run_stats_win.png`, `post_run_stats_loss.png`). The Blood Moon atmosphere still is `blood_moon_atmosphere_qa.png`, and the four House HP scar tiers sit side by side in `house_damage_states_qa.png`. The new roster adds a size lineup (`new_enemies_lineup.png`), the same enemies on their attack frames (`new_enemies_attack.png`), the second walk frame (`new_enemies_walk.png`), and the Grave Colossus death frame beside a regular zombie and a heavy zombie (`grave_colossus_death.png`). Combat juice and the mid-game roster add `enemy_juice_and_new_mobs_qa.png`, and boss wind-ups add `boss_telegraphs_qa.png`. Older solo captures are in the same folder.
