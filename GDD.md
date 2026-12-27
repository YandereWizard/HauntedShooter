# Haunted Shooter

A side-view horde defense for one to four players. Defenders stand on the roof of a haunted mansion and shoot downhill. The mansion has one shared health pool. Thirty waves win the night. Zero house health loses it.

The simulation is a plain object the host steps at 1/60. Clients send inputs and draw snapshots. Solo never opens a socket.

## Fantasy

You are the last people on the roof. The dead walk up the lawn from the dark at the bottom of the hill. You do not steer a reticle. You pick the one that has to die first, and you spend what they drop on a better gun and on keeping the house standing.

## The fight

Defenders walk the railed deck on their own and fire at the nearest enemy they can see, unless a click has marked a priority for about a second. Movement and firing stay automatic.

Three pauses can sit on the same match:

- A level-up pauses the hill until every connected player has picked a card.
- A shop pauses the hill after waves 5, 10, 15, 20, and 25 until every connected player is Ready, or until the host timeout (45 seconds) expires.
- The Esc menu pauses the hill for everyone. It can open on top of a level-up or a shop. While it is open, card picks wait and the shop countdown does not move. The fight resumes when nobody still has the menu open.

F2 or Tab toggles 1x and 2x. In co-op only the host can change it. 2x steps the simulation twice per frame, so combat and the shop countdown both run twice as fast. XP orbs, coin flights, muzzle flashes, and the reload bar use the same presentation scale. The menu sets that scale to zero. Network timeouts stay on the wall clock.

Kills credit team XP immediately. The drop on the hill is presentation: small mobs leave one small orb, specials burst two or three medium and small orbs, and elites or the Grave Colossus spill a large cluster. Orb values sum to that kill's XP. They scatter, settle, and magnet to the defender, then the bar banks them.

## Coins

Each player has a wallet. The killer takes the full drop. A bullet that pierces and kills two enemies pays the owner of that bullet for both. There is no split.

| Enemy | Base drop |
| --- | --- |
| Regular zombie | 1 |
| Fast skeleton | 1 |
| Heavy zombie | 3 |
| Banshee | 1 |
| Coffin bearer | 4 |
| Crawler | 1 |
| Ghoul | 2 |
| Grave brute | 4 |
| Troll | 5 |
| Grave Colossus | 12 |

Every eight waves, each drop gains 1. Waves 1–8 pay the base. The coin is credited when the enemy dies. The flight to the HUD is only how that credit is shown to the killer. Other screens see a pop at the corpse.

## The shop

The shop is a match-wide pause, in the same family as the level-up pause. It opens when the cleared wave number is 5, 10, 15, 20, or 25. Wave 30's clear is the win, so the shop does not open.

Each player spends their own coins. Boards, the gate, and window survivors are shared: anyone can buy them, and anyone can repair the boards and the gate. A survivor fills the next empty upper window. The prices rise 55, 70, 85. The neighbour uses the base starter pistol, with none of the buyer's pistol upgrades, and stands in that window for the rest of the match. Nothing damages them. Their bullet pays coins to the defender who bought the window, and it does not fill an ability meter. Each defender carries one gun. The starter pistol begins in hand. Buying or equipping a gun replaces the gun in hand. A gun bought once stays owned, so it can be equipped again for free, and its upgrades stay on that gun. Each owned gun keeps its own magazine. Changing guns in the shop cancels a reload on the gun just put away, so a switch does not refill it.

The next wave starts when every connected player presses Ready. A disconnected defender does not block the group. Rejoining during the shop clears that player's ready flag. If the host countdown hits zero, the host closes the shop for everyone.

The Obituaries is a free newspaper strip across the top of the shop. It lists the new and dangerous enemies in the next five waves from the active stage's 30-wave tables, so Orchard debuts print on that night. NEW and DANGER chips sort ahead of the rest, and each wave can show four short names. Restless Dead mixes those same tables before the strip prints.

The Potting Shed sells yard traps. Each defender holds one trap slot. A pack costs 14 for three Grave Snares, 16 for three Salt Jars, 18 for two Scarecrows, or 20 for two Volunteer Gourds. The Gourd and the Pumpkin Keg join the shed from the wave-10 shop. Briar Snare and Holy Water Sprinkler open at the wave-15 shop. Tesla Fence Post opens at the wave-20 shop. Each shop shows three traps. Press T, then click the hill to plant. Buying a second pack of the same trap ranks that trap up, to rank 2. A Grave Snare roots the first body for 2.3 seconds, or an elite for about 1.15 seconds; the Colossus is only slowed. A Salt Jar leaves an 8.5 second patch that slows 30% and marks bodies salted for Purge and for a Lit Rindwalker burst. A Scarecrow lures nearby undead for up to 6.5 seconds. A Volunteer Gourd bursts when shot, and a Rindwalker burst pops it too. If one player plants the gourd and another pops it, the burst is 50% stronger and calls Carved. A Pumpkin Keg is shot the same way, hits a wider pack, and chain-pops a nearby keg. A Briar Snare is a bear-trap jaw in briars: it roots an elite for about 2.05 seconds, then sits snapped for a short cooldown before it leaves the hill. A Holy Water Sprinkler sprays a lane for 9.5 seconds, slowing and chipping bodies on a short pulse cooldown. A Tesla Fence Post arcs to a nearby zombie and chains, then waits out an arc cooldown. Buying a different trap refunds half the unused charges and says so on the card. On the wave-5 shop, a pistol-only wallet that would drop under 46 coins after a trap shows an amber Rifle warning, and the Shed still sells the pack.

The Attic Contraption is one shared House Works card from the wave-15 shop. The team funds one of three machines for 120 coins solo, scaled 1.5 / 2.0 / 2.5, and keeps it for the rest of the run. Falling Chandelier crashes once a wave onto a crowd of three or more at the gate. Greenhouse grows a free Volunteer Gourd on the hill each wave. Moon Mirror sweeps a slow beam that leaves enemies Lit for everyone. Unfinished pledges refund when the shop closes.

The Devil's Bargain is one card above Ready from the wave-10 shop. The table votes to accept one curse for the next five waves: Short Marks halves priority time, Extra Elite walks one extra elite each wave except a wave that already leads with a boss. Skipping is free and is the default. A strict majority must accept. If the stretch is survived, every defender gets an equal share of about 15% of that stretch's coins. After the wave-25 shop the same share repairs the house. A lost stretch pays nothing.

Shop upgrades are separate from level-up cards. They are bought per gun: damage, fire rate, magazine, reload, and accuracy. The rifle can buy one extra pierce. Accuracy is four ranks and tightens the cone, cuts bloom, and speeds recovery. A track's price is its base times one more than the stacks already owned. The Armory also sells the three tiers of the ability that defender has equipped. The title screen's Weapons page reads these same files.

## Abilities

Before wave 1 each defender picks one active ability. The hill waits until every connected player presses Ready, or until 20 seconds pass, in which case anyone who has not chosen gets the Holy Water Flask. The Esc menu holds that countdown the same way it holds the shop.

The meter fills from kills. A regular zombie, a fast skeleton, or a banshee is worth 1. A heavy is worth 2. A coffin bearer is worth 3. Only the killer is credited. The meter caps at one cast. E, or the west gamepad button, spends it. The host applies the cast. A menu pause, a level-up, and the shop all freeze the effect timers, including a flask still in the air.

Switching in the Armory costs 42 coins. The meter clears. Tiers already bought stay on that ability, so coming back does not start the track over. You can only buy tiers for the ability that is equipped.

| Ability | Charge | Base effect | Each of 3 tiers | Tier prices |
| --- | --- | --- | --- | --- |
| Holy Water Flask | 15 | 16 damage, radius 64, 40% slow for 2.2s, Consecrated +22% damage taken for 3.5s, 85px puddle for 3.0s | +8 radius, +5 damage, +0.3s slow, +10 puddle radius, +0.35s puddle, +4% Consecrated, +0.25s Consecrated, -1 charge | 22, 44, 66 |
| Salt Line | 17 | 6.5s barrier, 220 wide, 11 damage per second, snags banshees, amplifies a Lit Rindwalker burst on the line | +0.45s, +18 width, +2 damage per second, -1 charge | 30, 60, 90 |
| Spectral Rounds | 19 | 5.75s, damage ×1.28, +1 pierce, no reload, +0.25s per kill (max +2.0s), rind punch-through | +0.35s, +5% damage, -1 charge. Tier 3 also +1 pierce | 32, 64, 96 |
| Holy Prayer | 15 | 8.0s ward, shield 13% of house max HP, porch knockback, shriek cleanse, stagger when the ward ends | +3% shield, +0.7s, +12% recoil slow, +0.12s stun, +6 held repair, -1 charge | 26, 52, 78 |

Maxing one track costs 156 to 192 coins, which is most of a run once the guns and the defenses are paid for. The slow stays a slow: flask tiers do not raise the 40%.

Level-up offers reserve one card for the gun in hand when that card is not maxed. Rifle Line adds pierce. SMG Focus tightens the SMG cone by 1.4° a stack. The pistol draws from the shared pool.

## Guns

Close rate is `shots_per_second`, the rate against a target at the house. Guns that keep `range_slowdown` also slow down at the spawn line. `far_rate_scale` is that far rate as a fraction of close. A scale of 0 uses the shared 0.67. The blend is a smoothstep on the distance from the muzzle to the target. Anything closer than the house stays at the close rate. The pistol also adds `far_interval_penalty` (0.5s) to the far gap, so the far wait is about 1.09s (about 0.92 shots per second) instead of the old 0.67-scale gap of about 0.59s (about 1.71 shots per second). The rifle keeps a shallower rate-scale blend (0.85) and no extra wait, because its far cone still lands. The SMG does not slow down: it is the close-range spray gun, and the wide far cone (±12° at the spawn, against ±2.15° at the house) is its range tax. Fire-rate bonuses divide the blended interval, so a percentage applies at both ends. The aim line climbs as the next shot comes due and reaches farther when the target is far.

The cone is `spread_degrees` up close and `spread_far_degrees` at the spawn line, plus bloom. Each shot adds `bloom_per_shot`, clamped to `bloom_max`, and the bloom then recovers at `bloom_recover` degrees per second. The first shot of a burst uses the bloom from before that shot. The roll is deterministic: a seeded aim RNG in the simulation, snapshotted with the rest of the match. The reticle is that same cone drawn on the target.

| Gun | Close | Far rate | Damage | Magazine | Reload | Cone | Bloom |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Pistol | 2.55 | ~0.92 | 24 | 8 | 2.3s | ±1.50° close, ±3.40° far | +0.72° a shot, cap +1.60°, recover 1.20°/s. Range 1500. Far gap about 1.09s. Steady Grip, 4 ranks, base 14. Quick Trigger +6% rate, Slick Mag −10% reload |
| Rifle | 1.40 | ~1.19 | 36 | 5 | 2.35s | ±0.40° close, ±1.55° far | +0.45° a shot, cap +0.55°, recover 3.00°/s. Pierce 1, range 1700. Match Sights, 4 ranks, base 16 |
| SMG | 7.50 | 7.50 | 10 | 28 | 1.8s | ±2.15° close, ±12.00° far | +0.55° a shot, cap +1.70°, recover 2.80°/s. Range 1200. No range slowdown. Most far shots miss. Tighter Bore, 4 ranks, base 16 |
| Tesla coil | 2.00 | 2.00 | 52 | 5 | 3.5s | ±1.15° close, ±2.60° far | +0.40° a shot, cap +1.10°, recover 2.40°/s. Hitscan, chains 2, range 1500. No range slowdown. 100 coins from wave 12. Idle recharge 3.2s |

A regular zombie has 54 health, so the rifle kills one in two shots and the pistol needs three. A heavy has 105, so the rifle kills one in three. Reserve ammo does not run out. Reloading is the limit.

## Defenses

Both are bought once and then repaired. Repair cost is missing health times `repair_per_hp`. A half repair heals half of what is missing.

- Boards, 140 health, 36 coins, 0.06 per missing point. Planks over the windows. A neighbour's window is left open. Empty windows stay fully boarded. Hits land on the boards first. Leftover damage reaches the house. They show intact, cracked, and broken, and a hit throws splinters.
- Gate, 160 health, 48 coins, 0.055 per missing point. A wrought-iron fence that wraps the house, with the center gate across the front steps. While it stands, enemies walk to the fence, including the side wings, and bite it instead of the house. The bite that breaks it does not also damage the house. The next attack goes to the door or the wall. It has its own health bar.

## The hill

Wave 1 is regulars only. A skeleton joins on wave 2, one heavy on wave 3, a crawler on wave 6, a Rindwalker on wave 8, a ghoul on wave 10, a banshee on wave 12, a troll on wave 14, a coffin bearer on wave 16, and a grave brute on wave 18. Each of those first appearances leads the wave, then mixes in from the next. Health stays at 1.00 through wave 11, reaches 1.20 at wave 20, dips to 1.32 on the wave-25 choir, and lands at 1.54 on wave 30. Speed scale stays at 1 through wave 20, then climbs by 0.01 a wave to 1.10. From wave 21 the counts still climb, more slowly than before. Wave 20 is the first Grave Colossus encounter and leads with that boss after a six-second quiet. Wave 21 leaves the brute out. Wave 25 is the choir: three banshees lead the wave and the hill holds 15 at once. Wave 30 is the finale: 47 bodies, a live cap of 13, spawn interval 0.26, and the colossus again. The troll and the grave brute stay on wave 29 and sit the finale out, so the boss is the extra threat on that wave. Clearing it wins. There is no shop after it.

A banshee floats. She has 44 health and moves at 78. Every few seconds she phases out for 0.8 seconds: shots, clicks, and the Tesla chain miss her, and she keeps drifting. When she is close she screams. A ring shows at her mouth and every defender's fire rate drops by 25% for 2 seconds. A second scream refreshes that timer. It does not stack. From the backline she also telegraphs a shriek: a pale pulse, then a wider ring and a synthesized wail. Nearby non-boss undead within 280 pixels climb 22% faster for 3 seconds. A second shriek refreshes that haste. It does not stack. The same shriek dims and flickers the warm porch lights for about 1.35 seconds, so the player can feel her on the hill and snipe her off the backline. She is a spirit, so a gun that cares about spirits can read that flag. Her own bite is 4.

A coffin bearer walks. He has 155 health, moves at 35, and hits the gate or the house with the coffin for 15. If he is killed downrange, the coffin shatters and nothing climbs out. If he reaches the wrought-iron gate or the porch and slams, or if he dies already in that zone, the coffin bursts and spills two fragile bodies at the gate: one crawler and one fast skeleton, each at 58% of spawned health. Those spills are extra bodies in the wave. Crawler spills count as crawler kills, and skeleton spills count as skeleton kills.

A crawler stays low. It has 34 health, moves at 68, and stands 70 pixels tall, so shots have a shorter body to hit. Inside the last 170 pixels of the climb it lunges at 1.45 times that speed. Its bite is 6.

A ghoul is a thin clawed runner. It has 42 health and moves at 76. A hit that does not kill it starts a 1.6 second frenzy at 1.28 speed. Its claws hit for 9, harder than a regular zombie.

A troll is the slow bulk. It has 195 health, moves at 24, stands 184 pixels tall, and wears 18% armor. After 2.2 seconds without a hit it regenerates 3.5 health a second, up to the health it spawned with. Its slam hits for 16.

A grave brute carries a shovel. It has 175 health, moves at 38, stands 150 pixels tall, and wears 20% armor. The shovel hits the gate and the boards for 1.6 times its 14 damage. The house still takes the plain 14.

The Grave Colossus is the boss. It has 700 health, moves at 22, stands 228 pixels tall, and wears 22% armor. Its slam hits the house for 18 and the defenses for 1.45 times that. When it dies it falls into its death frame.

A Rindwalker is a slow pumpkin escort. It has 80 rind and 70 body, moves at 40, and headbutts for 12 every 2 seconds after a 1 second windup. While the rind is whole, undead within 150 pixels take 15% less damage. Elites and bosses ignore that shelter, and the shelter does not stack. The hit that breaks the rind is fully absorbed. For 6 seconds after the crack the candle lights nearby undead. Killing it in that window bursts for 60 damage in 110 pixels, undead only, scaled with enemy health. A second cracked Rindwalker in range can chain. If one player cracks it and another lands the kill, the burst is 50% stronger; solo, two different guns count. The shelter reads as an amber ground rune and tether, the crack drops that shield with a shatter flash, the Lit fuse rises through the last 1.5 seconds, and a combo or chained burst pops a COMBO or CHAIN callout. After 6 seconds the candle burns out: no shelter, no light, and no burst. A Censer burn can relight that candle for 3 seconds, once. Wave 8 leads with one. Waves 9–19 mix in one. Wave 20 leaves it out. Waves 21–24 field three, waves 25–26 field two, waves 27–29 field three, and wave 30 fields two. Each one replaces two cheaper bodies so the wave still pays about the same. On the finale those two pumpkins replace four heavies, which keeps the eased wave-30 health, spawn interval, and live cap.

## Spawns

Spawns are just off the bottom of the screen: left, right, and the old center band. About half come from the center. They arrive in squads of three or four, with a short gap inside the squad and a longer pause after it. A Grave Colossus waits six seconds after the rest of its wave. They walk up the slope. A body that started at the side eases inward toward a slot in front of the house and reaches that slot as it reaches the attack line. Nothing walks sideways along the roof. The walk animation is tied to distance traveled, and the shadow stays on the ground under the feet. Guns ignore a body whose head is still below the screen, so a spawn is not shot while it is invisible.

## Co-op scaling

Enemy count and health still grow with extra players, from `quantity_scale_per_extra_player` (0.70) and `health_scale_per_extra_player` (0.12). Solo is the unscaled fight. Wallets, gun upgrades, and level-up cards are per defender. The house, the boards, and the gate are shared.

## Solo balance

The smoke campaign plays seeds 1–8 with a buyer that takes the Holy Water Flask, throws it when eight or more enemies are up, and carries one gun. Every seed buys the rifle after wave 5. Odd seeds then replace it with a featured specialty. Even seeds keep the rifle until the wave-15 shop, then can take a horde gun or the coil. The buyer still takes boards when the house is hurting, the gate once the boards are up, repairs when the house is low, and flask tiers from the later shops. It buys a window survivor only when the house is already scratched, at most one window a shop. The band the smoke test locks is 3 to 4 clears of wave 30, every seed to wave 20, every seed to wave 11 or later, and at least six seeds to wave 12. Four of eight clear wave 30 (seeds 3, 5, 7, and 8). All eight reach wave 20. Waves 1–5 keep a 1.0 health scale, with spawn intervals 2.00, 1.80, 1.62, 1.51, and 1.43. Wave 1 is five regulars. Wave 2 adds one skeleton, and wave 3 adds one heavy.

## Blood Moon mutators

Stage Select and the co-op lobby can raise optional mutators before a run. None are on by default, so the classic night and the smoke campaign stay unchanged. Each mutator is a risk with a reward, and the panel shows the combined coin and score multipliers.

| Mutator | Risk | Reward |
| --- | --- | --- |
| Crimson Tide | Faster waves | +15% coins |
| Cursed Porcelain | Lower gate HP | +25% headshot/crit damage |
| Restless Dead | Heavier special and Rindwalker mix | Faster ability charge |
| Endless Fog | Heavier fog, dimmer porch light, shorter gun range | +12% bounty |
| Iron Harvest | Tougher elites | +30% elite coins |

Active mutators appear as compact pills on the HUD and on the post-run stats card.

## Post-run stats

Victory and defeat open a stats card with the stage, the wave reached, any Blood Moon mutators, total kills, headshots/criticals, Rindwalker chain detonations, Banshees and Coffin Bearers stopped, shots fired and accuracy, coins earned, abilities cast, and a run Score. Score is kills, wave reached, crits, and remaining building HP, multiplied by the Blood Moon score multiplier. Defeat titles and the HP line use that stage's building name (House, Chapel, Mill). Personal bests for wave, kills, headshots, chains, coins, abilities, and score save in `user://records.cfg`. A NEW BEST badge marks each record that run beat.

A survivor picks a target the same way every client does. Among enemies inside pistol range whose head is on screen, it shoots the one closest to the house (the smallest feet y). A tie goes to the body nearer that window. Aim spread uses the match's aim RNG, after the players have fired, so a snapshot reproduces it.
