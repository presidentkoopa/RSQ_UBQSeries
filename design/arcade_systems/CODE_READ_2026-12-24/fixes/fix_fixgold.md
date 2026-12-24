# FIX REPORT: fixgold (copy /home/claude/L/fixgold, three commits on the detached HEAD, nothing pushed)

## GOLD-1: FIXED (commit fef8be511)
- Files: ArcadeSystems/zscript/rsqas/gadgetmachine.zs:93 (Stock), gunkiosk.zs:87 (Show), toys.zs:478 (the bench's Take).
- Change: each thing put on show now gets `bNoInteraction = true` beside the `bSpecial = false` it already had. Arcade Systems alone; DistanceGrab is not touched.
- Why this mark: Distance Grab refuses NOINTERACTION on every path that takes a thing (policy.zs Decide first test; near.zs:208 the walk-up grip; cone.zs:54, :132, :210 the pull; grab.zs:479 drops a lock already held). RSQ Avatar marks its mirror guns the same way (mirror.zs:299). The engine also takes such an actor out of the block map on its first Tick (p_mobj.cpp:3964-3998), and all of Distance Grab's walks are block map walks.
- What a player may buy and hold is unchanged: the machine hands over by the Gadgets service "give" (by class name), the bench by PendingWeapon, and all three move their goods with SetOrigin, which still works. States and sounds still run.
- Old saves: Again() wipes and lays the goods again, so they get the mark.
- Tried: /home/claude/audit/tmp_fixgold/grab.py (Distance Grab's tests lifted: before, grip and pull both answer "a weapon"; after, both refuse, in the spawn's own tic and after). It also shows these three are the only places in the pack that put a real item on show.
- Not tried: a grip or a pull in the room with Distance Grab loaded (no map is run).

## GOLD-3: FIXED (commit c7744ea5f)
- File: gadgetmachine.zs:148-155 (PayBack).
- Change: the checker's exact change. PayBack reads the bank, adds the price, and spends back what RSQ Score put on top (Rank, and Gun Bonsai's Prospector), as arena.zs Give does. Buy() is not changed (the reader's second half would be a new rule).
- Tried: /home/claude/audit/tmp_fixgold/refund.py (Score's Add and Spend lifted). Six Beacons bought, five paid back: before the fix the bank ends -200 / 0 / +50 / +300 / +800 at Rank 0 / 20 / 25 / 50 / 100; after, -200 at every Rank. 27,216 cases of Rank, top factor, Prospector, carried fraction, price and bank: all exact.
- Left as it is: "gold.earned", "gold.map" and "spent" still count the passing gold, as they do for the arena.

## GOLD-X1: FIXED for the abort and the wrong gun (commit a39c469e4). One part is in a file that is not mine
- File: GunBonsaiOffhandVR/ca.ancilla.bonsai/upgrades/ElementalSynthesis.zsc:1-7 (RSQ PATCH head, as the nine other patched files have), :28-35 (OnDamageDealt), :46 (GetColour).
- Change: the elements are learned from the gun the hit is credited to (`stats.creditingInfo`, either hand; falls back to the old lookup), with null checks, and are looked for again on each hit while fewer than two were found. GetColour answers the table's own "black" where there is no such element. A gun with two elements behaves as before.
- Tried: /home/claude/audit/tmp_fixgold/synth.py. Before: abort with Beam on the off-hand gun and a main gun with no element or one, and after one element was sold; a wrong pair kept when the main gun had two others. After: no abort in any case, and the off-hand gun copies its own pair.
- Not tried: a shot in the game.
- NOT DONE, another file: the checker's last line, in GunBonsaiOffhandVR/rsq/zscript/reroll.zs Take (about :98) and Pick (about :118), before `bag.RsqOvercharge(info.stats, info);`:
  `for (int i = 0; i < bag.upgrades.Size(); i++) { let es = TFLV_Upgrade_ElementalSynthesis(bag.upgrades[i]); if (es) es.elements.Clear(); }`
  Without it nothing aborts, but a gun that already learned two elements keeps that pair after the kiosk sells one and another is taken: it copies the sold element (nothing) and not the new one. A save with a wrong pair of two also keeps it until then.

## GOLD-8 and GOLD-X2: NOT FIXED. NEEDS HIS WORD
- claw.zs is unchanged. The checker's change is about 27 lines in two places, not one or two, and it changes what lies in the bin. Its requests to BD22 VR Reloaded ("guns" free, "roll.gun", "yours" with the hand) cannot be loaded by check.sh, which has no BD22.
- He must decide:
  1. Are the claw's legendary balls only for guns he carries that have no legendary yet, as the Boss kiosk offers? With an older BD22 VR the claw would then hold no legendaries.
  2. When the won legendary cannot be put on a gun: the 300 gold back (or the free grab back without RSQ Score) with the refusal sound, or another prize?
  3. When both hands' guns already have one: replace (which hand) or refuse and pay back?
- If his answer to 2 alone is "gold back", that part is about four lines at claw.zs:287 and is safe with every BD22 VR version read ("give" answers 0 only when nothing was made). It does not cure GOLD-X2.

## Other fixers' files
- gunkiosk.zs: only line 87 added, in Show(). The RouteService at the top is untouched.
- toys.zs: only line 478. gadgetmachine.zs: line 93 and PayBack; Fits(), Buy(), Leaving() and line 219 (GOLD-4, GOLD-11) untouched.
- reroll.zs: the line above, if GOLD-X1's stale pair is to be cured too.

## check.sh
`/home/claude/L/check.sh fixgold ArcadeSystems GunBonsaiOffhandVR`: both built into /home/claude/L/out_fixgold, both loaded from there, **load exit 0**, no script error, no name clash. 30 script warnings in the log, none in a file changed here. words.py printed its four "NOT THE OWNER'S WORDS" lines for MENUDEF.txt:46 and language.rstips:10, 13, 16: none of those files is changed here, and no word a player reads was added.
