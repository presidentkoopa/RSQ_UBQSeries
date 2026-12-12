# RSQ Wheel: defaults audit (brand-new player, zero setup)

Sources: Wheel/CVARINFO.txt, MENUDEF.txt, README.md, zscript/wheel/zscript.zs (bulletTime).
Menu: Options > Radiant Silvergun Options > RSQ Wheel. **No preset rows** in its MENUDEF (no PRESETS block; no
entry in presets.py), though its rsmenu.zs carries the preset row class.

**Identity feature (must stay on):** a ring of gun cards in front of your hand. Point and pull the trigger, and the gun is in
that hand, **with time frozen while the ring is open** (`wr_wheel_mode` 1, `wr_time` 2 Frozen).

Key: Open Wheel is LThumb (the Wheel's own KEYCONF; modifier + A on QuestZDoom). RSQoopaControls moves it to modifier + right stick click.

## A. On screen / in the world all the time
- Nothing while the ring is closed, except:
- **Floor-gun data sheet** (`wr_inspect` On, `wr_inspect_reach` 1.7 m, "Point at a Gun"): point a hand at a weapon on
  the floor within 1.7 m for half a second and a card stands at your hand. In Brutal Doom, dropped guns are everywhere.
  Lands as: helpful, occasionally a pop-up while you aim low. **KEEP** (needs a deliberate half-second point).
- With the ring open: cards with turning gun models (`wr_models` On), a data sheet (`wr_sheet` On), a hover light
  (`wr_light` On), a beam from either hand (`wr_either_hand` On), a flash and 18 sparks on a pick (`wr_flash`, `wr_sparks`
  18), and click sounds (`wr_sound` On). The rest of the motion is already off (stars 0, breathe Off, edge sweep Off, shimmer 0).
  **KEEP.**

## B. Happens to you by itself
- **Time While Open: Frozen** (`wr_time` 2): the world stops (Level.SetFrozen) while the ring is up. It is an arcade pause,
  the head and hands still track, and there is no tint. **KEEP** (identity).
- **Hold Still While Open** (`wr_hold_still` On): your stick walk and turn do nothing while the ring is up. A snap turn is
  handed back the tic it lands, so "a snap can show for a frame". Lands as: safe. One stray frame of turn. **KEEP.**
- **The ring folds** after 4 s with nothing lit, with a 25-tic fade and a tick (`wr_locktics` 140). It **follows you** past 45
  degrees (`wr_follow` 45). **KEEP.**
- **Use, Toss Grenade and Quick Grenade are swallowed** while the ring is up. **KEEP.**
- **Rumble** 1.0 (`wr_haptics`). **KEEP.**

## C. Fires from a gesture you might do by accident
- **Open Wheel double tap** within 10 tics closes it and gives back the previous gun (`wr_doubletap` 10). Harmless. **KEEP.**
- **A trigger on a lit card takes it** and closes the ring. With Either Hand On, a gun hand resting near the ring can take a
  card. That is low risk, because the trigger fires no shot while the ring is up. **KEEP.**
- **Next/previous weapon** steps by slot with ammo (`wr_wheel_mode` 1). **KEEP.**
- No wrist gestures: Wrist Card is Off (`wr_watch`), Open at Level Start is Off (`wr_autoopen`), Wrist Roll Spin is 0. **KEEP OFF.**

## D. VR comfort risks
- Low. A frozen world with head tracking live is comfortable. Hold Still stops stick motion. The only artifact is one frame
  of snap turn.
- If `wr_time` is ever set to 1 Slow, it goes through SlowMo and inherits its Slow Me Too. Frozen avoids that. Keep Frozen.

## E. Difficulty / numbers
- Frozen time makes swapping risk-free. That is generous and arcade. **KEEP.**
