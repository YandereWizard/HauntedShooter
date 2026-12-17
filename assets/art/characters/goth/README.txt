GOTH SURVIVOR - 4-direction rig with mouse aiming and IK arms (Godot 4.2+)
========================================================================

HauntedShooter keeps this folder at res://assets/art/characters/goth/.
player_view.gd instances the scene when the goth girl has the pistol
(player_controlled stays false). She is fitted to player_height so her sole
lands on the deck with the other balcony defenders. The rig's own 0.33 scale
would leave the whole figure about 66px, under the rail; the ~70px read on
the roof is the part of a full-height sprite that shows above the balustrade.
Nearest filtering matches the rest of the pixel art (linear mipmaps blur it).

Install: delete your old res://goth/ folder, copy this "goth" folder in its place, and drop
goth_rig.tscn into your level (e.g. on the balcony). Scale the node to about 0.33 to match
your screenshot (she's ~70 px tall there).

How it works
  Body    goth_body.png  front_/back_/side_ + idle/walk (8 frames each, side flips for left)
  Gun     goth_gun.png   aim (8) / shoot (10) / reload (23); only the pistol, mag, flash, casing
  Arms    goth_arm_upper/fore/hand.png  - two arms built every frame with 2-bone IK:
          from her real shoulders (they move with breathing and walking) to her hands on the gun.
          Elbows flare outward when she faces the camera/house and hang down from the side.
  goth_rig_data.gd  per-frame shoulder and hand positions generated with the art (don't edit).

  The GunPivot rotates to the mouse. Facing comes from the aim angle:
      cursor below her -> front,  above -> back,  left/right -> side (flipped).
  Facing away puts arms + gun behind her; from the side the far arm goes behind her torso.

Controls (player_controlled = true)
  WASD / arrows walk, mouse aim, left click shoot, R reload. auto_fire = hold to keep firing.
  Turn player_controlled off to drive it yourself: move(dir, delta), aim_at(global_pos), fire(), reload()

Signals
  shot_fired(muzzle_global_pos, direction)  on the muzzle-flash frame -> spawn the bullet
  reload_finished()
  ammo_changed(ammo, mag_size)              for the "Pistol 7 / 8" HUD

Filtering: the root uses Linear + Mipmaps. Select the PNGs > Import > Mipmaps: Generate On > Reimport
for the cleanest look when she's scaled down.
