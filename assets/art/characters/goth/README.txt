GOTH SURVIVOR - 4-direction rig with mouse aiming and IK arms (Godot 4.2+)
========================================================================

HauntedShooter keeps this folder at res://assets/art/characters/goth/.
player_view.gd instances the scene for every gun in GothRig.ATTACHMENTS
(player_controlled stays false). She is fitted to player_height (112) so her
sole lands on the deck with the other balcony defenders. Scale is
112 / 201, about 0.557. The rig's own 0.33 scale would leave the whole figure
about 66px, under the rail; the ~70px read on the roof is the part of a
full-height sprite that shows above the balustrade.
Nearest filtering matches the rest of the pixel art (mipmaps stay off).

Sheets (arsenal id -> catalog id)
  pistol      starter_pistol   Pistol
  revolver    revolver         Silver Revolver
  sawed_off   shotgun          Coffin Shotgun, the sawn-off (mag 2, 7 pellets)
  smg         smg              SMG
  pump        (no catalog gun) selectable on the rig for tests and captures
  crossbow    crossbow         Stake Crossbow

Rifle, Salt Blunderbuss, Tesla coil, censer, pumpkin launcher, and pipe organ
keep their hold sheets. Damage, magazine size, fire rate, spread, and reload
time stay on WeaponData. The arsenal bundle's example STATS are not loaded.

How it works
  Body    goth_body.png  front_/back_/side_ + idle/walk (8 frames each, side flips for left)
  Guns    weapons/<id>.png + <id>_frames.tres   aim / shoot / reload, drawn pointing right
  Arms    goth_arm_upper/fore/hand.png  - two arms built every frame with 2-bone IK:
          from her real shoulders (they move with breathing and walking) to her hands on the gun.
          Elbows flare outward when she faces the camera/house and hang down from the side.
          Reload reaches blend the support hand toward her belt.
  Items   weapons/item_*.png  - mag, shells, speedloader, or stake in the support hand,
          and the mag / shell / brass that drops and fades. Debris is freed with the rig.
  goth_rig_data.gd  per-frame shoulder, hand, held-item, drop, and muzzle positions.

  The GunPivot rotates to the aim. Facing comes from the aim angle:
      cursor below her -> front,  above -> back,  left/right -> side (flipped).
  Facing away puts arms + gun behind her; from the side the far arm goes behind her torso.
  Shoot and reload frames scrub to the simulation clocks. Drawn rounds and the reticle
  leave that gun's muzzle marker. The simulated origin does not move.

Controls (player_controlled = true)
  WASD / arrows walk, mouse aim, left click shoot, R reload. auto_fire = hold to keep firing.
  Turn player_controlled off to drive it yourself: move(dir, delta), aim_at(global_pos),
  fire(), reload(), use_attachment(weapon_id).
