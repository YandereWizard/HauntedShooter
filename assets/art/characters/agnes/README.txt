SISTER AGNES - 4-direction GothRig with bare IK arms (Godot 4.7)
================================================================

HauntedShooter keeps this folder at res://assets/art/characters/agnes/.
player_view.gd instances agnes_rig.tscn when the defender skin is p5_agnes.
The same GothRig script drives her, with rig_skin = "agnes", so facing,
walk stride, 2-bone IK, muzzle anchors, and shoot/reload scrubbing match
the goth girl. She is fitted to player_height (112). Scale is 112 / 201.

Sheets
  Body    agnes_body.png  front_/back_/side_ + idle/walk (8 frames each)
          Illustrated from the Gemini armless sheet by tools/import_agnes_gemini.py.
          Every pose is keyed off magenta, despilled, and normalized to goth height 201
          with the sole on y=250.
  Arms    agnes_arm_upper/fore/hand.png  bare skin, rounded joint caps, bone axis left-to-right
  Guns    starter_pistol, revolver, shotgun, smg, and crossbow reuse
          res://assets/art/characters/goth/weapons/. Rifle, blunderbuss,
          tesla, censer, pumpkin, organ, chandelier, phonograph, and
          toaster live in weapons/ with aim / shoot / reload clips.

The goth girl keeps her original attachment set. Guns without a goth
sheet still draw her hold poses. Sister Agnes never falls back to a
static crouch sheet: every catalog gun aims on this IK rig.
