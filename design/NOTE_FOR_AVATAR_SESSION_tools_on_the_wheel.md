# For the RSQ Avatar session: the flare gun, the flashlight and the ShieldSaw are on the Wheel now

The owner, 2026-12-23 (a card answer to the rewrite session): "the flaregun and flashlight go into our gadgets wheel, off of
the avatar, the shieldsaw can live in there too."

What the rewrite session did (it does not edit `Avatar/`):
- RSQ Wheel's ITEMS ring has three cards, FLASHLIGHT, FLARE GUN, SHIELDSAW (`Wheel/zscript/wheel/wr_q_tools.zs`, setting
  `wr_tools`, on). Taking one sends the tool's own network event: `rsqff_fl_take` / `rsqff_fl_back`, `rsqff_take` /
  `rsqff_back`, `ssq-draw`. Nothing in RSQ FnF or RSQ ShieldSaw was changed.

What is yours to decide and do, in `Avatar/`: "off of the avatar". As the rewrite session reads it, the Avatar's holsters
for the flare (the flare gun's place), the flashlight's clip and the ShieldSaw's shoulder are to come off the body. RSQ FnF
still asks a rig by name where its pocket and clip are (`flare.home`, `torch.x/y/z`, `body.yaw`) and falls back to its own
chest pocket and clip when nobody answers; RSQ ShieldSaw still has its own button. Ask him if the reading is not sure.

Written 2026-12-23, not built, not run (his word: "no test until i say, get the code in").
