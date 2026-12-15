# Haunted Shooter

A side-view horde defense for one to four players. Defenders stand on the roof of a haunted mansion and shoot downhill. The mansion has one shared health pool. Twenty waves win the night. Zero house health loses it.

The simulation is a plain object the host steps at 1/60. Clients send inputs and draw snapshots. Solo never opens a socket.

## Fantasy

You are the last people on the roof. The dead walk up the lawn from the dark at the bottom of the hill. You do not steer a reticle. You pick the one that has to die first, and you spend what they drop on a better gun and on keeping the house standing.

## The fight

Defenders walk the railed deck on their own and fire at the nearest enemy they can see, unless a click has marked a priority for about a second. Movement and firing stay automatic.

Three pauses can sit on the same match:

- A level-up pauses the hill until every connected player has picked a card.
- A shop pauses the hill after waves 5, 10, and 15 until every connected player is Ready, or until the host timeout (45 seconds) expires.
- The Esc menu pauses the hill for everyone. It can open on top of a level-up or a shop. While it is open, card picks wait and the shop countdown does not move. The fight resumes when nobody still has the menu open.

F2 or Tab toggles 1x and 2x. In co-op only the host can change it. 2x steps the simulation twice per frame, so combat and the shop countdown both run twice as fast. Wisps, coin flights, muzzle flashes, and the reload bar use the same presentation scale. The menu sets that scale to zero. Network timeouts stay on the wall clock.

## Coins

Each player has a wallet. The killer takes the full drop. A bullet that pierces and kills two enemies pays the owner of that bullet for both. There is no split.

| Enemy | Base drop |
| --- | --- |
| Regular zombie | 1 |
| Fast skeleton | 1 |
| Heavy zombie | 3 |

Every eight waves, each drop gains 1. Waves 1–8 pay the base. The coin is credited when the enemy dies. The flight to the HUD is only how that credit is shown to the killer. Other screens see a pop at the corpse.

## The shop

The shop is a match-wide pause, in the same family as the level-up pause. It opens when the cleared wave number is 5, 10, or 15. Wave 20's clear is the win, so the shop does not open.

Each player spends their own coins. Boards and the gate are shared: anyone can buy them, and anyone can repair them. Buying a gun equips it. Owned guns stay available. Keys 1, 2, and 3 select the pistol, rifle, and SMG. Q cycles what you own. Each gun keeps its own magazine, so a swap does not refill it.

The next wave starts when every connected player presses Ready. A disconnected defender does not block the group. Rejoining during the shop clears that player's ready flag. If the host countdown hits zero, the host closes the shop for everyone.

Shop upgrades are separate from level-up cards. They are bought per gun: damage, fire rate, magazine, and reload. The rifle can buy one extra pierce. The SMG can buy a tighter spread. A track's price is its base times one more than the stacks already owned. The Armory also sells the three tiers of the ability that defender has equipped.

## Abilities

Before wave 1 each defender picks one active ability. The hill waits until every connected player presses Ready, or until 20 seconds pass, in which case anyone who has not chosen gets the Holy Water Flask. The Esc menu holds that countdown the same way it holds the shop.

The meter fills from kills. A regular zombie or a fast skeleton is worth 1. A heavy is worth 2. Only the killer is credited. The meter caps at one cast. E, or the west gamepad button, spends it. The host applies the cast. A menu pause, a level-up, and the shop all freeze the effect timers, including a flask still in the air.

Switching in the Armory costs 42 coins. The meter clears. Tiers already bought stay on that ability, so coming back does not start the track over. You can only buy tiers for the ability that is equipped.

| Ability | Charge | Base effect | Each of 3 tiers | Tier prices |
| --- | --- | --- | --- | --- |
| Holy Water Flask | 18 | 16 damage, radius 64, 40% slow for 2.2s | +8 radius, +5 damage, +0.3s slow, -1 charge | 28, 56, 84 |
| Salt Line | 20 | 5.0s barrier, 220 wide, 7 damage per second | +0.45s, +18 width, +2 damage per second, -1 charge | 30, 60, 90 |
| Spectral Rounds | 22 | 4.0s, damage ×1.18, +1 pierce, no reload | +0.35s, +5% damage, -1 charge. Tier 3 also +1 pierce | 32, 64, 96 |
| Lantern Flare | 16 | radius 300, stun 1.0s, knockback 70 | +24 radius, +0.1s stun, +8 knockback, -1 charge | 26, 52, 78 |

Maxing one track costs 156 to 192 coins, which is most of a run once the guns and the defenses are paid for. The slow stays a slow: flask tiers do not raise the 40%.

Level-up offers reserve one card for the gun in hand when that card is not maxed. Rifle Line adds pierce. SMG Focus tightens spread. The pistol draws from the shared pool.

## Guns

Close rate is `shots_per_second`, the rate against a target at the house. Far rate is that number times `far_rate_scale`, the rate against a target at the spawn line. A scale of 0 uses the shared 0.67, about a third slower. The blend is a smoothstep on the distance from the muzzle to the target. Anything closer than the house stays at the close rate. Fire-rate bonuses multiply both ends. The aim line climbs as the next shot comes due and reaches farther when the target is far.

| Gun | Close | Far scale | Damage | Magazine | Reload | Notes |
| --- | --- | --- | --- | --- | --- | --- |
| Pistol | 2.55 | 0.67 | 24 | 8 | 1.9s | Starter. Far rate about 1.71. Range 1500 |
| Rifle | 1.40 | 0.85 | 36 | 5 | 2.35s | Pierce 1, so it hits two bodies. Range 1700. Shallower falloff because it is the long gun |
| SMG | 7.50 | 0.62 | 10 | 28 | 1.8s | 3.2° spread. Range 1200. A little more falloff than the pistol |

A regular zombie has 44 health, so the rifle kills one in two shots. A heavy has 84, so the rifle kills one in three. Reserve ammo does not run out. Reloading is the limit.

## Defenses

Both are bought once and then repaired. Repair cost is missing health times `repair_per_hp`. A half repair heals half of what is missing.

- Boards, 140 health, 36 coins, 0.06 per missing point. Planks over the windows. Hits land on the boards first. Leftover damage reaches the house. They show intact, cracked, and broken, and a hit throws splinters.
- Gate, 160 health, 48 coins, 0.055 per missing point. A fence across the front steps. While it stands, enemies walk to it and bite it instead of the house. The bite that breaks it does not also damage the house. The next attack goes to the wall. It has its own health bar.

## Spawns

Spawns are just off the bottom of the screen: left, right, and the old center band. About half come from the center. They walk up the slope. A body that started at the side eases inward toward a slot in front of the house and reaches that slot as it reaches the attack line. Nothing walks sideways along the roof. The walk animation is tied to distance traveled, and the shadow stays on the ground under the feet. Guns ignore a body whose head is still below the screen, so a spawn is not shot while it is invisible.

## Co-op scaling

Enemy count and health still grow with extra players, from `quantity_scale_per_extra_player` (0.70) and `health_scale_per_extra_player` (0.12). Solo is the unscaled fight. Wallets, gun upgrades, and level-up cards are per defender. The house, the boards, and the gate are shared.

## Solo balance

The smoke campaign plays seeds 1–8 with a buyer that takes the Holy Water Flask, throws it when six or more enemies are up, takes the SMG as the everyday gun, the rifle against crowds, boards when the house is hurting, the gate once the boards are up, repairs when the house is low, and buys flask tiers only while the house is at least half health with 18 coins left over. The first tier is available from the wave-10 shop. A second tier waits for the wave-15 shop. It never buys the third. It still takes the best gun upgrade it can afford. The band the smoke test locks is 3 to 5 clears, every seed to wave 11 or later, and at least six seeds to wave 12.
