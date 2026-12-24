# Putting a skin on the player from another mod (the arcade's loot)

RSQ Avatar does the wearing: body, arms, empty hands, the hand on every gun, the hand on the saw. **Do not change RSQ Avatar.** Two settings, asked for by name; nothing links.

**One of the avatar's own outfits.** `rsqav_outfit`, a number: 0 his own, 1 to 29 RSQ Companion's outfits in Companion's order (`RSQCO_Fit.Stem`), 30 On Fire, 31 Lightning, 32 Acid,
33 Berserk, 34 Glitch, 35 Living Gold.

    let c = CVar.FindCVar('rsqav_outfit'); if (c) c.SetInt(17);

**A skin of your own.** Put the pictures in your pack and set `rsqav_skin` to the name. It goes over the outfit; an empty name takes it off, and so does choosing an outfit in the menu.

    let c = CVar.FindCVar('rsqav_skin'); if (c) c.SetString("tiger");

| File (`models/rsqav/fit/`) | What | Size |
|---|---|---|
| `rqf_tiger_m.jpg` | the first marine. **Must be there** | 1024 x 1024 |
| `rqf_tiger_d.jpg` | Doomguy. Without it he wears the first marine's picture, which does not fit him: make it | 2048 x 1536 |
| `rqf_tiger_g.jpg` | Doomguy's gauntlets. Without it his hands take `_m` | 1024 x 1024 |
| `rqf_tiger_m_d1.jpg`, `_m_d2`, `_d_d1`, `_d_d2` | hurt, and badly hurt. Without them it stays clean | as the clean one |

Names: small letters and numbers, no `_`. `tools/fits.py` paints all seven from a painting written the way `Companion/tools/outfits.py` has them, blood included. Shine and the arm looks
(berserk, gold and so on) need second names: `tools/looks.py` writes them; without them that skin just does not shine.

`CVar.FindCVar` gives null when the avatar is not loaded or is older than 2026-12-24. **On branch `avatar-gestures`, not on main yet**: he has not worn it. Run on the rig, not in a headset.
