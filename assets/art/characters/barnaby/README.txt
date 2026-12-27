BARNABY WICK - 4-direction GothRig with sleeved IK arms (Godot 4.7)
================================================================

HauntedShooter keeps this folder at res://assets/art/characters/barnaby/.
player_view.gd instances barnaby_rig.tscn when the defender skin is p6_barnaby.
The same GothRig script drives him, with rig_skin = "barnaby", so facing,
walk stride, 2-bone IK, muzzle anchors, and shoot/reload scrubbing match
Sister Agnes. He is fitted to player_height (112). Scale is 112 / 201.

Sheets
  Body    barnaby_body.png  front_/back_/side_ + idle/walk (8 frames each)
          Victorian orchard gravedigger / lamp-keeper: stovepipe hat, long
          moss coat, brass buttons, hip lantern. Armless so the IK sleeves
          meet the coat sockets. Crown on y=50, sole on y=250.
  Arms    barnaby_arm_upper/fore/hand.png  coat sleeves, tapered joints,
          weathered hands, bone axis left-to-right
  Guns    every catalog gun reuses the goth and Agnes arsenal sheets.

Barnaby never falls back to a static crouch sheet: every catalog gun aims
on this IK rig.
