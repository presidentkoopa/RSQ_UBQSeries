# RSQ Controls: defaults audit (brand-new player, zero setup)

Sources: Controls/CVARINFO.txt, MENUDEF.txt, README.md, design/controls/rsq_standard_controls.ini (the one source of
RSQoopaControls). This mod has no option page and no presets. Its "defaults" are the first-launch question and the button layout
it writes.

**Identity feature (must stay on):** the first-launch offer of RSQoopaControls (with My Own kept to switch back) plus the
one How To Play page (F1).

## A. On screen / in the world all the time
- **The first-launch screen** about 1 s after the title: "Set every button to RSQoopaControls and turn natural crouch on?"
  Yes / No; Back counts as No. Asked once per layout. **KEEP.**
- **A toast** about 5 s into a new game: "HOW TO PLAY: OPTIONS > RADIANT SILVERGUN OPTIONS", once per game. **KEEP.**

## B. Happens to you by itself
- **Natural crouch** (`vr_crouch_use_button=false`) on Yes: you crouch by crouching. That is the comfortable choice for VR. **KEEP.**
- **The snap-turn fix** on Yes: Axis3Plus/Minus are emptied, so a right snap turn no longer presses alt fire (the engine
  default does). **KEEP.** Note that a player who answers **No** keeps that engine bug ("snap turn fires attacks now and then").
  **TEACH**, or apply only that one fix even on No.

## C. Fires from a gesture you might do by accident (binds RSQoopaControls writes)
- **Right stick click = Fire Hook** (`Enter=+rsqgr_hook`). The right stick is the snap-turn stick, and clicking it mid-turn is
  common. A hook that bites **flings you** toward a wall, or flies you to a monster. Lands as: being yanked across the room
  without asking. This is the top comfort risk in the layout. **SOFTEN**: move Fire Hook to modifier + right stick click and the
  Wheel to the plain click (the Wheel freezes time and moves nothing), or **TEACH** hard if the owner keeps it.
- **Left stick click = SlowMo toggle** (`Space=rsqsm_toggle`). It is a habitual "sprint" click on the move stick, and with SlowMo's
  Slow Me Too your own walking slows too. **Double click = taunt** (`brutaltaunt`, which alerts monsters). **TEACH.**
- **Pad B double = Randomize Look** (`Pad_B` double = `netevent rsqgd_randomize`). B single is Recenter Torso, a button
  people press twice when the first press "didn't work". A double press **re-colours the whole world's glow at random**.
  Lands as: "the game just changed colour". **OFF BY DEFAULT** (unbind the double).
- **Pad A double = slot 3** (`Pad_A` double = `slot 3`). Mashing Use at a door swaps your main gun to the shotgun slot.
  **OFF BY DEFAULT** (unbind the double).
- **Right stick up = jump, down = kick** (`MWheelUp=+jump`, `MWheelDown=+zoom`). A diagonal while snap turning can jump. A
  jump is a vertical camera move. **TEACH.**
- **Pad X = ShieldSaw toggle**, **modifier + left click = Crisis Dive** (a SlowMo dive that leaps you along the stick: forced
  movement, but it needs the modifier). **KEEP.**

## D. VR comfort risks
- An accidental grapple (right stick click) moves you without your input. This is the biggest one.
- An accidental jump from the stick.
- A world re-colour from B pressed twice.
- Natural crouch helps comfort. Keep it.

## E. Difficulty / numbers
- None. This mod sets buttons only.
